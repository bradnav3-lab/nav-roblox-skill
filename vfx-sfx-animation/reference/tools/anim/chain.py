"""Preview an M1 chain the way the game plays it: each clip starts when the one before allows the next hit (its
spec's duration, a player mashing), crossfading in over FADE seconds like AnimController (the outgoing clip keeps
playing under the fade; a clip that ran out holds its last frame). The chained clip goes through review.py.

  python3 art/anim/chain.py <Clip> <Clip> ... [--fade 0.1] [--views back,game] [--every 2] [--workshop]
"""
import json
import os
import subprocess
import sys

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import rig  # noqa: E402

SPECS = json.load(open(os.path.join(HERE, "out", "specs.json")))


def mat(v):
    return rig.m4(np.array(v[3:], float).reshape(3, 3), v[:3])


def flat(m):
    return [float(x) for x in (*m[:3, 3], *m[:3, :3].reshape(-1))]


def main():
    args = sys.argv[1:]
    fade = float(args[args.index("--fade") + 1]) if "--fade" in args else 0.05
    names = [a for a in args if not a.startswith("--") and a[0].isupper()]
    data = json.load(open(os.path.join(HERE, "out", "anims.json")))
    clips = [data[n] for n in names]
    fps = clips[0]["fps"]
    starts, t = [], 0.0
    for d in clips:
        starts.append(t)
        t += SPECS[d["spec"]]["duration"]
    end = starts[-1] + clips[-1]["length"]
    joints = clips[0]["keyed"]

    def at(k, tau):
        fr = clips[k]["frames"]
        return fr[min(len(fr) - 1, max(0, int(round((tau - starts[k]) * fps))))]

    frames, markers = [], {}
    for i in range(int(round(end * fps)) + 1):
        tau = i / fps
        k = max(j for j, s in enumerate(starts) if s <= tau + 1e-9)
        w = 1.0 if k == 0 else min(1.0, (tau - starts[k]) / fade)
        cur = at(k, tau)
        if w < 1:
            prev = at(k - 1, tau)
            cur = {j: flat(rig.cf_lerp(mat(prev[j]), mat(cur[j]), w)) for j in joints}
        frames.append(cur)
    for k, d in enumerate(clips):
        for m, v in d["markers"].items():
            if m.startswith("Hit"):
                markers[f"{m}{k + 1}"] = starts[k] + v
    out = {"_Chain": {**clips[0], "frames": frames, "markers": markers, "length": end}}
    path = os.path.join(HERE, "out", "review", "_chain.json")
    os.makedirs(os.path.dirname(path), exist_ok=True)
    json.dump(out, open(path, "w"))
    rest = [a for a in args if a.startswith("--") or a.replace(",", "").replace(".", "").isalnum() and not a[0].isupper()]
    rest = [a for i, a in enumerate(args) if a not in names and not (i > 0 and args[i - 1] == "--fade") and a != "--fade"]
    print("chain", " -> ".join(f"{n}@{s:.3f}" for n, s in zip(names, starts)), f"end {end:.3f} fade {fade}")
    subprocess.run([sys.executable, os.path.join(HERE, "review.py"), "_Chain", "--json", path, *rest], check=True)


if __name__ == "__main__":
    main()
