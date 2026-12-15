"""Solve every frame of every clip and check it (no Studio).

  python3 art/anim/build.py [Clip ...]   -> art/anim/out/anims.json, and a check table (exit 1 on a FAIL)

Checks per clip (worst over all frames; FAIL above the limit):
  ik         worst IK miss (studs)                 arm>head   an arm or hand inside the head
  arm>torso  a forearm or hand inside the torso    leg>leg    one leg inside the other (full-body clips)
  floor      any part below the floor (full-body)  slide      a planted foot moving (studs per frame)
  seam       loops: the joint jump across the loop point vs the largest frame-to-frame step (ratio)
Known residuals are allowed per clip in clips.ALLOW with the reason.
"""
import json
import math
import os
import sys

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import pose as P  # noqa: E402
import rig  # noqa: E402
from lib import CLIPS, KEYED, FPS  # noqa: E402
import clips  # noqa: E402,F401  (registers every clip)

LIMITS = {"ik": 0.03, "arm>head": 0.1, "arm>torso": 0.22, "leg>leg": 0.12, "floor": 0.05, "slide": 0.015,
          "seam": 1.6}
FLOOR = rig.GROUND


def box_points(m, size, n=5):
    s = np.asarray(size) / 2
    g = np.linspace(-1, 1, n)
    pts = []
    for a in g:
        for b in g:
            for c in (-1, 1):
                for q in ((a, b, c), (a, c, b), (c, a, b)):
                    pts.append((m @ np.array([*(np.array(q) * s), 1]))[:3])
    return np.array(pts)


def depth_in(points, m, size):
    loc = (np.linalg.inv(m) @ np.c_[points, np.ones(len(points))].T).T[:, :3]
    pen = np.asarray(size) / 2 - np.abs(loc)
    inside = (pen > 0).all(axis=1)
    return float(pen[inside].min(axis=1).max()) if inside.any() else 0.0


def ang(r0, r1):
    c = (np.trace(r0.T @ r1) - 1) / 2
    return math.degrees(math.acos(max(-1.0, min(1.0, c))))


def frames_of(c):
    """Solve every frame (0..frames inclusive). Loops get one silent cycle first so frame 0 is solved warm."""
    P.reset()
    keyed = c["keyed"]
    with_legs = keyed == "all"
    if c["loop"]:
        for i in range(c["frames"]):
            P.solve(c["fn"](i / FPS), c["name"], hands=c["hands"], with_legs=with_legs)
    out = []
    for i in range(c["frames"] + 1):
        t = i / FPS
        d = c["fn"](t)
        T, parts, miss = P.solve(d, c["name"], hands=c["hands"], with_legs=with_legs)
        out.append((t, d, T, parts, miss))
    return out


def check(c, frames):
    worst, at = {}, {}

    def put(k, v, t):
        if v > worst.get(k, 0):
            worst[k], at[k] = v, round(t * FPS)

    prev_feet = None
    Ts = []
    full = c["keyed"] == "all"
    for t, d, T, parts, miss in frames:
        Ts.append(T)
        put("ik", miss, t)
        hs = np.array(rig.SIZES["Head"]) + 0.04
        put("arm>head", max(depth_in(box_points(parts[p], rig.SIZES[p]), parts["Head"], hs)
                            for p in ("LeftLowerArm", "RightLowerArm", "LeftHand", "RightHand", "LeftUpperArm", "RightUpperArm")), t)
        put("arm>torso", max(depth_in(box_points(parts[p], rig.SIZES[p]), parts[q], rig.SIZES[q])
                             for p in ("LeftLowerArm", "RightLowerArm", "LeftHand", "RightHand")
                             for q in ("UpperTorso", "LowerTorso")), t)
        if full:
            ll = max(depth_in(box_points(parts[a + p], rig.SIZES[a + p]), parts[b + q], rig.SIZES[b + q])
                     for a, b in (("Left", "Right"), ("Right", "Left"))
                     for p in ("LowerLeg", "Foot") for q in ("UpperLeg", "LowerLeg", "Foot"))
            put("leg>leg", ll, t)
            if c["kind"] == "foot":
                low = 0.0
                for p, m in parts.items():
                    if p == "HumanoidRootPart":
                        continue
                    pts = box_points(m, rig.SIZES[p], 3)
                    low = max(low, FLOOR - pts[:, 1].min())
                put("floor", low, t)
                feet = {}
                for f in ("LeftFoot", "RightFoot"):
                    pts = box_points(parts[f], rig.SIZES[f], 3)
                    feet[f] = (parts[f][:3, 3].copy(), pts[:, 1].min() < FLOOR + 0.06)
                if prev_feet:
                    for f, (pos, planted) in feet.items():
                        if planted and prev_feet[f][1]:
                            put("slide", float(np.linalg.norm((pos - prev_feet[f][0])[[0, 2]])), t)
                prev_feet = feet
    if c["loop"] and len(Ts) > 2:
        steps = [max(ang(Ts[i][j][:3, :3], Ts[i + 1][j][:3, :3]) for j in Ts[0]) for i in range(len(Ts) - 2)]
        seam = max(ang(Ts[-1][j][:3, :3], Ts[0][j][:3, :3]) for j in Ts[0])
        put("seam", seam / max(max(steps), 1e-6), 0)
    return worst, at


def build(only=None):
    data = {}
    report = []
    allow = getattr(clips, "ALLOW", {})
    for name, c in CLIPS.items():
        if only and name not in only:
            continue
        frames = frames_of(c)
        jk, passing = KEYED[c["keyed"]]
        worst, at = check(c, frames)
        data[name] = {
            "fps": FPS, "loop": c["loop"], "priority": c["priority"], "length": round(c["frames"] / FPS, 4),
            "keyed": jk, "pass": passing, "markers": c["markers"], "spec": c["spec"],
            "frames": [{j: [float(x) for x in (*T[j][:3, 3], *T[j][:3, :3].reshape(-1))] for j in jk}
                       for _, _, T, _, _ in frames],
        }
        fails = []
        for k, v in worst.items():
            lim = allow.get(name, {}).get(k, LIMITS[k])
            if v > lim:
                fails.append(f"{k} {v:.3f}@{at[k]}")
        report.append((name, worst, fails))
    return data, report


if __name__ == "__main__":
    only = set(sys.argv[1:])
    data, report = build(only)
    path = os.path.join(HERE, "out", "anims.json")
    if only and os.path.exists(path):
        old = json.load(open(path))
        old.update(data)
        data = {k: old[k] for k in CLIPS if k in old}
    with open(path, "w") as f:
        json.dump(data, f)
    bad = 0
    for name, worst, fails in report:
        line = " ".join(f"{k} {v:.3f}" for k, v in sorted(worst.items()))
        print(f"{'FAIL' if fails else 'ok  '} {name:24s} {line}" + (f"   <- {', '.join(fails)}" if fails else ""))
        bad += bool(fails)
    print(f"{len(report)} clips, {bad} failing")
    sys.exit(1 if bad else 0)
