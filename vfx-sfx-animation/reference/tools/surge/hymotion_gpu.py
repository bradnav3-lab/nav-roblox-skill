"""Surge's model on a Modal GPU, for art/anim/gen.py --model surge (docs/ANIM_VFX_GUIDE.md section 1). Surge is
what NoCapMocap calls Tencent's HY-Motion 1.0; this runs the same open weights ourselves, no subscription.

  MODAL_IMAGE_BUILDER_VERSION=2025.06 MODAL_PROFILE=<your profile> modal deploy tools/hymotion_gpu.py
      once, and again after editing this file
  <modal's python> tools/hymotion_gpu.py call '<json>'   what gen.py runs (writes each take's .npz)

An L40S (48 GB): the 1B motion model plus its Qwen3-8B text reader need about 26 GB. The GPU sleeps when idle; the
first call after a sleep loads the weights (about 20 GB, cached in the "surge-cache" volume, downloaded once from
public Hugging Face repos). Each take is written in the Kimodo npz layout (global joint positions and rotations,
joint names, fps), on HY-Motion's own 52-joint skeleton (the SMPL-H layout, its bundled "wooden" body), so
art/anim/retarget.py maps it to R15 like a Kimodo take.

Licence: Tencent HY-MOTION 1.0 Community License. Its output may not be used or shown in the EU, UK or South Korea;
The owner knows and chose Surge anyway (2026-11-05, the guide's section 1). The code and weights run unmodified.
"""
import base64
import json
import os
import sys

import modal

APP = "elementborn-surge"
HY_COMMIT = "4e426f5a1021cbcf7f375458c37b840ee7225229"   # 2026-07-18
REPO = "/hy"

image = (
    modal.Image.debian_slim(python_version="3.10")
    .apt_install("git", "git-lfs")
    .run_commands(
        f"git clone https://github.com/Tencent-Hunyuan/HY-Motion-1.0.git {REPO}",
        f"cd {REPO} && git checkout {HY_COMMIT} && git lfs install"
        " && git lfs pull --include='scripts/gradio/static/assets/dump_wooden/*,stats/*'",
    )
    .pip_install("torch==2.5.1", "torchvision==0.20.1")
    .pip_install("torchdiffeq==0.2.5", "accelerate==0.30.1", "diffusers==0.26.3", "transformers==4.53.3",
                 "einops==0.8.1", "safetensors==0.5.3", "numpy>=1.24,<2", "scipy>=1.10", "transforms3d==0.4.2",
                 "PyYAML>=6.0.1", "omegaconf==2.3.0", "click==8.1.3", "requests==2.32.4", "openai==1.78.1",
                 "huggingface_hub==0.30.0")
    .env({"HF_HOME": "/cache/hf", "USE_HF_MODELS": "1", "DISABLE_PROMPT_ENGINEERING": "True"})
)
cache = modal.Volume.from_name("surge-cache", create_if_missing=True)
app = modal.App(APP, image=image)


@app.cls(gpu="L40S", volumes={"/cache": cache}, secrets=[modal.Secret.from_name("huggingface")],
         scaledown_window=120, timeout=1800)
class Surge:
    @modal.enter()
    def load(self):
        os.chdir(REPO)   # the body model and stats load from paths relative to the repo
        sys.path.insert(0, REPO)
        from huggingface_hub import snapshot_download
        from hymotion.utils.t2m_runtime import T2MRuntime

        root = os.path.join(snapshot_download("tencent/HY-Motion-1.0", allow_patterns=["HY-Motion-1.0/*"]),
                            "HY-Motion-1.0")
        self.rt = T2MRuntime(os.path.join(root, "config.yml"), ckpt_name=os.path.join(root, "latest.ckpt"),
                             disable_prompt_engineering=True)
        self.pipe = self.rt.pipelines[0]
        cache.commit()

    @modal.method()
    def generate(self, texts, durations, num_samples=4, seed=None, cfg=None, game=False):
        """texts: sentences of one prompt (HY-Motion reads them as one); durations: seconds (summed). game: tag the
        prompt with HY-Motion's "Game" data source. Returns each take as .npz bytes (base64)."""
        import io
        import random

        import numpy as np
        import torch
        from hymotion.utils.geometry import rot6d_to_rotation_matrix

        text = " ".join(texts)
        duration = float(sum(durations))
        base = seed if seed is not None else random.randrange(1 << 20)
        seeds = [base * 100 + i for i in range(num_samples)]
        with torch.no_grad():
            out = self.pipe.generate(text, seeds, duration, cfg_scale=cfg, use_special_game_feat=game)
        rot6d = out["rot6d"]                                     # (B, L, J, 6): the root's turn, then local turns
        b, n, nj = rot6d.shape[:3]
        local = rot6d_to_rotation_matrix(rot6d.reshape(-1, 6)).reshape(b, n, nj, 3, 3).numpy()
        # keypoints3d are the posed joints about the root; the root's own travel is transl (both floored by the
        # same height, so their sum sits a constant off the floor, which retarget.py measures out)
        pos = out["keypoints3d"].numpy() + out["transl"].numpy()[:, :, None, :]
        parents = self.pipe.body_model.parents.cpu().numpy()
        glob = np.empty_like(local)
        for j in range(nj):                                      # parents come before children
            p = int(parents[j])
            glob[:, :, j] = local[:, :, j] if p < 0 else glob[:, :, p] @ local[:, :, j]
        names = np.array(self.pipe.body_model.joint_names)
        meta = json.dumps({"model": "HY-Motion-1.0", "worker": 2, "texts": texts, "durations": durations, "seed": base,
                           "cfg": cfg, "game": game, "skeleton": "smplh"})
        takes = []
        for i in range(b):
            buf = io.BytesIO()
            np.savez(buf, posed_joints=pos[i].astype(np.float32), global_rot_mats=glob[i].astype(np.float32),
                     joint_names=names, fps=np.float32(self.pipe.output_mesh_fps), meta=np.array(meta))
            takes.append(base64.b64encode(buf.getvalue()).decode())
        return takes


def call(req):
    """Run one request on the deployed app and write its takes: req = {texts, durations, out_dir, name, ...}."""
    f = modal.Cls.from_name(APP, "Surge")()
    kw = {k: req[k] for k in ("num_samples", "seed", "cfg", "game") if k in req}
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
