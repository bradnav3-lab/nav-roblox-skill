"""Make R15 clips from a sentence: Kimodo (NVIDIA's motion model) on the Modal GPU writes takes, retarget.py puts
each on the R15 rig, and a contact sheet of every take shows which one to keep (docs/ANIM_VFX_GUIDE.md 1.8).

  python3 art/anim/gen.py make <name> "<prompt>" [--dur 3] [--n 4] [--seed 1] [--steps 100] [--cfg 2 2]
                                                  [--keys keys.json] [--loop MIN MAX] [--lock-turn] [--travel]
      -> art/anim/gen/<name>/<name>_<k>.npz (the raw takes), art/anim/baked/<name>_<k>.json (on R15),
         art/anim/out/review/<name>_<k>_take.png (contact sheets)
  python3 art/anim/gen.py redo <name>_<k> [--loop MIN MAX] [--lock-turn] [--travel]    map a take again
  python3 art/anim/gen.py sheet <baked name> [--views game,side,front] [--every 3]     sheet any baked clip

A prompt with several sentences ("A person ... . A person ...") and --dur "2 3" plays them back to back. Prompts
start "A person ..." and describe one or two actions at medium detail (Kimodo's best practices). --keys passes
Kimodo constraints (key poses, hand or foot targets, a root path) as its JSON. A kept take is registered in
c_gen.py with lib.baked (cut, retimed and given markers) and then shipped like any clip.
"""
import json
import math
import os
import re
import shutil
import subprocess
import sys

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.normpath(os.path.join(HERE, "..", ".."))
sys.path.insert(0, HERE)
import retarget  # noqa: E402
import rig  # noqa: E402

GEN = os.path.join(HERE, "gen")
REVIEW = os.path.join(HERE, "out", "review")
PROFILE = os.environ.get("MODAL_PROFILE", "default")   # YOUR Modal profile in ~/.modal.toml (`modal token new --profile <name>`); never commit a token


def modal_python():
    """The Python that Modal's CLI runs in (its own uv tool environment, which has the modal package)."""
    exe = shutil.which("modal") or os.path.expanduser("~/.local/bin/modal")
    with open(exe) as fh:
        line = fh.readline()
    if not line.startswith("#!"):
        raise SystemExit(f"can't find the Python behind {exe}")
    return line[2:].strip()


def args_of(a, flag, n=1, default=None):
    if flag not in a:
        return default
    i = a.index(flag)
    return a[i + 1] if n == 1 else a[i + 1:i + 1 + n]


def options(a):
    lp = args_of(a, "--loop", 2)
    return {"travel": "--travel" in a, "lock_turn": "--lock-turn" in a,
            "loop": (float(lp[0]), float(lp[1])) if lp else None}


def bake(npz, name, opt):
    fps, frames, meta = retarget.retarget(npz, travel=opt["travel"], lock_turn=opt["lock_turn"])
    if opt["loop"]:
        frames, (s0, s1, cost) = retarget.loop(frames, fps, *opt["loop"])
        meta["loop_window"] = [round(s0, 3), round(s1, 3), cost]
    meta["options"] = {k: v for k, v in opt.items() if v}
    retarget.write(name, frames, fps, meta, looped=bool(opt["loop"]))
    return fps, frames, meta


def sheet(name, views=("game", "side", "front"), every=None, title=None):
    """A contact sheet of a baked clip: rows are cameras, columns frames (about 10 across the clip)."""
    if "clips" not in sys.modules:
        # sketch imports build, which imports `clips` (every Elementborn clip, needing every Elementborn spec: the
        # recovered registry no longer loads). A sheet of a take needs none of them: an empty registry stands in.
        import types
        stub = types.ModuleType("clips")
        stub.ALLOW = {}
        sys.modules["clips"] = stub
    import sketch
    from PIL import Image, ImageDraw

    d = json.load(open(os.path.join(retarget.OUT, name + ".json")))
    fps = d["fps"]
    frames = [{j: rig.m4(np.array(v[3:], float).reshape(3, 3), v[:3]) for j, v in fr.items()} for fr in d["frames"]]
    n = len(frames)
    step = every or max(1, math.ceil((n - 1) / 9))
    pick = list(range(0, n, step))
    if pick[-1] != n - 1:
        pick.append(n - 1)
    head = 22
    W = sketch.W
    out = Image.new("RGB", (len(pick) * (W + 2), head + len(views) * (W + 2)), (10, 10, 12))
    ImageDraw.Draw(out).text((6, 5), title or f"{name}  {d['length']:.2f} s", fill=(255, 255, 255))
    for r, v in enumerate(views):
        for c, i in enumerate(pick):
            im = sketch.draw(rig.fk(frames[i]), sketch.VIEWS[v], f"{i / fps:.2f}s {v}")
            out.paste(im, (c * (W + 2), head + r * (W + 2)))
    os.makedirs(REVIEW, exist_ok=True)
    path = os.path.join(REVIEW, f"{name}_take.png")
    out.save(path)
    return path


def lexicon_hits(text):
    """Words from tools/lexicon.json in a prompt, inflections included ("bends"). CLAUDE.md: never in prompts."""
    words = json.load(open(os.path.join(ROOT, "tools", "lexicon.json")))
    banned = words["banned"] + words.get("bannedEventWords", [])
    return [w for w in banned if re.search(r"\b" + re.escape(w) + r"(s|es|ed|ing|er|ers)?\b", text, re.I)]


def make(a):
    name, prompt = a[1], a[2]
    hits = lexicon_hits(prompt)
    if hits:
        raise SystemExit(f"the prompt uses lexicon words ({', '.join(hits)}): reword it (e.g. 'crouches', 'leans')")
    texts = [s.strip().rstrip(".") + "." for s in prompt.split(". ") if s.strip()]
    durs = [float(x) for x in str(args_of(a, "--dur", default="3")).split()]
    if len(durs) == 1 and len(texts) > 1:
        durs = durs * len(texts)
    assert len(durs) == len(texts), "one --dur per sentence"
    assert all(0.5 <= x <= 12 for x in durs), "0.5 to 10 s per prompt"
    req = {"name": name, "texts": texts, "durations": durs, "out_dir": os.path.join(GEN, name),
           "num_samples": int(args_of(a, "--n", default=4)), "steps": int(args_of(a, "--steps", default=100))}
    if "--seed" in a:
        req["seed"] = int(args_of(a, "--seed"))
    if "--cfg" in a and args_of(a, "--model", default="surge") == "kimodo":
        req["cfg"] = [float(x) for x in args_of(a, "--cfg", 2)]
    if "--keys" in a:
        req["constraints"] = json.load(open(args_of(a, "--keys")))
    env = {**os.environ, "MODAL_PROFILE": os.environ.get("MODAL_PROFILE", PROFILE)}
    # (2026-12-04, put back: the recovered copy of this file only knew Kimodo) Surge (HY-Motion on our own GPU,
    # tools/hymotion_gpu.py) is the default, as docs/ANIM_VFX_GUIDE.md 1.9 says; --model kimodo is the backup.
    # Surge reads one prompt of one length and takes a single cfg (3.5: the default 5 overacts).
    model = args_of(a, "--model", default="surge")
    tool = "motion_gpu.py" if model == "kimodo" else "hymotion_gpu.py"
    if model != "kimodo":
        assert all(0.5 <= x <= 12 for x in durs)
        req.pop("steps", None)
        req.pop("constraints", None)
        req["cfg"] = float(args_of(a, "--cfg", default="3.5"))
        if "--game" in a:
            req["game"] = True
    print(f"generating {req['num_samples']} takes of {sum(durs):.1f} s on Modal ({model}): {' | '.join(texts)}")
    r = subprocess.run([modal_python(), os.path.join(ROOT, "tools", tool), "call", json.dumps(req)],
                       env=env, capture_output=True, text=True)
    if r.returncode != 0:
        raise SystemExit(r.stderr[-3000:])
    paths = json.loads(r.stdout.strip().splitlines()[-1])
    opt = options(a)
    for p in paths:
        take = os.path.splitext(os.path.basename(p))[0]
        fps, frames, meta = bake(p, take, opt)
        print(f"{take}: {(len(frames) - 1) / fps:.2f} s, natural pace {meta['travel_speed']} studs/s"
              + (f", loop seam {meta['loop_window'][2]}" if "loop_window" in meta else ""))
        print(sheet(take, title=f"{take}: {' '.join(texts)}"))


def redo(a):
    take = a[1]
    npz = os.path.join(GEN, take.rsplit("_", 1)[0], take + ".npz")
    _, frames, meta = bake(npz, take, options(a))
    print(f"{take}: {len(frames)} frames" + (f", loop {meta['loop_window']}" if "loop_window" in meta else ""))
    print(sheet(take))


def main():
    a = sys.argv[1:]
    if not a or a[0] not in ("make", "redo", "sheet"):
        raise SystemExit(__doc__)
    if a[0] == "make":
        make(a)
    elif a[0] == "redo":
        redo(a)
    else:
        views = args_of(a, "--views", default="game,side,front").split(",")
        every = args_of(a, "--every")
        print(sheet(a[1], views, int(every) if every else None))


if __name__ == "__main__":
    main()
