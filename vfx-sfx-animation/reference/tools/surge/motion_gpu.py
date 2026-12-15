"""Kimodo, NVIDIA's text-to-motion model, on a Modal GPU, for art/anim/gen.py (docs/ANIM_VFX_GUIDE.md 1.8).

  MODAL_IMAGE_BUILDER_VERSION=2025.06 MODAL_PROFILE=<your profile> modal deploy tools/motion_gpu.py
      once, and again after editing this file (the builder version is pinned because the workspace's default,
      2026.10, is newer than the Modal client on the owner's Mac)
  <modal's python> tools/motion_gpu.py call '<json>'          what gen.py runs (writes each take's .npz)

The GPU (an L4) sleeps when idle, so it costs nothing between batches; the first call after a sleep loads the model
(a minute or two). The weights live in the "kimodo-cache" volume and download once (about 17 GB). The text encoder
is Meta's Llama 3 8B: the "huggingface" Modal secret holds HF_TOKEN from an account granted access to
meta-llama/Meta-Llama-3-8B-Instruct. It runs on your own Modal login (your profile in ~/.modal.toml).

Licences: Kimodo's code is Apache-2.0; its weights are under the NVIDIA Open Model License (commercial use, no
region limits, NVIDIA claims no rights in the motions); Llama 3 under Meta's community licence. Not HY-Motion: its
licence bars showing its output in the EU, UK and South Korea.
"""
import base64
import json
import os
import sys

import modal

APP = "elementborn-motion"
MODEL = "Kimodo-SOMA-RP-v1.2"
KIMODO_COMMIT = "e1c219c99b4b94ba48be1fb6a1cbc64ecee4c954"   # 2026-10-15, the v1.2 models

image = (
    modal.Image.debian_slim(python_version="3.10")
    .apt_install("git", "cmake", "build-essential")
    .pip_install("torch==2.7.1")
    .pip_install(f"kimodo @ git+https://github.com/nv-tlabs/kimodo.git@{KIMODO_COMMIT}")
    .env({"HF_HOME": "/cache/hf", "TEXT_ENCODER_MODE": "local", "LOCAL_CACHE": "true"})
)
cache = modal.Volume.from_name("kimodo-cache", create_if_missing=True)
app = modal.App(APP, image=image)


@app.cls(gpu="L4", volumes={"/cache": cache}, secrets=[modal.Secret.from_name("huggingface")],
         scaledown_window=300, timeout=1200)
class Kimodo:
    @modal.enter()
    def load(self):
        from kimodo import load_model

        self.model = load_model(MODEL, device="cuda")
        cache.commit()

    @modal.method()
    def generate(self, texts, durations, num_samples=4, seed=None, steps=100, cfg=None, constraints=None,
                 postprocess=True, transition_frames=5):
        """texts/durations: one prompt, or a sequence played back to back. cfg: [text weight, constraint weight].
        constraints: Kimodo's constraints JSON (a list), e.g. full-body key poses. Returns each take as .npz bytes
        (base64) with the joint names, fps and the request in it."""
        import io

        import numpy as np
        from kimodo.constraints import load_constraints_lst
        from kimodo.tools import seed_everything

        m = self.model
        frames = [int(round(d * m.fps)) for d in durations]
        cons = load_constraints_lst(constraints, m.skeleton) if constraints else []
        if seed is not None:
            seed_everything(seed)
        kw = {"cfg_type": "separated", "cfg_weight": list(cfg)} if cfg else {}
        out = m(texts, frames, constraint_lst=cons, num_denoising_steps=steps, num_samples=num_samples,
                multi_prompt=True, num_transition_frames=transition_frames, post_processing=postprocess,
                return_numpy=True, **kw)
        n, _, nj = out["posed_joints"].shape[:3]
        skels = [m.skeleton] + ([m.skeleton.somaskel77] if hasattr(m.skeleton, "somaskel77") else [])
        names = next(np.array([b[0] for b in s.bone_order_names_with_parents]) for s in skels
                     if len(s.bone_order_names_with_parents) == nj)
        meta = json.dumps({"model": MODEL, "texts": texts, "durations": durations, "seed": seed, "steps": steps,
                           "cfg": cfg, "constraints": bool(constraints), "postprocess": postprocess})
        takes = []
        for i in range(n):
            one = {k: (v[i] if hasattr(v, "shape") and len(v.shape) > 0 and v.shape[0] == n else v)
                   for k, v in out.items()}
            one = {k: np.asarray(v) for k, v in one.items() if hasattr(v, "shape") or isinstance(v, (int, float))}
            buf = io.BytesIO()
            np.savez(buf, joint_names=names, fps=np.float32(m.fps), meta=np.array(meta), **one)
            takes.append(base64.b64encode(buf.getvalue()).decode())
        return takes


def call(req):
    """Run one request on the deployed app and write its takes: req = {texts, durations, out_dir, name, ...}."""
    f = modal.Cls.from_name(APP, "Kimodo")()
    kw = {k: req[k] for k in ("num_samples", "seed", "steps", "cfg", "constraints", "postprocess") if k in req}
    takes = f.generate.remote(req["texts"], req["durations"], **kw)
    os.makedirs(req["out_dir"], exist_ok=True)
    paths = []
    for i, b in enumerate(takes):
        p = os.path.join(req["out_dir"], f"{req['name']}_{i + 1}.npz")
        with open(p, "wb") as fh:
            fh.write(base64.b64decode(b))
        paths.append(p)
    print(json.dumps(paths))


if __name__ == "__main__" and sys.argv[1:2] == ["call"]:
    call(json.loads(sys.argv[2]))
