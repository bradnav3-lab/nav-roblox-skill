"""Per-frame numbers for a clip: what sinks into what, IK misses, key joint positions (UpperTorso space).

  python3 art/anim/diag.py <Clip> [every]
"""
import sys

import numpy as np

import build
import pose as P
import rig
from lib import CLIPS

name = sys.argv[1]
every = int(sys.argv[2]) if len(sys.argv) > 2 else 1
c = CLIPS[name]
for i, (t, d, T, parts, miss) in enumerate(build.frames_of(c)):
    if i % every:
        continue
    iu = rig.inv(parts["UpperTorso"])

    def ut(p):
        return np.round((iu @ np.append(p, 1))[:3], 2)
    bad = []
    for p in ("LeftLowerArm", "RightLowerArm", "LeftHand", "RightHand", "LeftUpperArm", "RightUpperArm"):
        for q in ("UpperTorso", "LowerTorso", "Head"):
            if p.endswith("UpperArm") and q != "Head":
                continue
            size = np.array(rig.SIZES[q]) + (0.04 if q == "Head" else 0)
            v = build.depth_in(build.box_points(parts[p], rig.SIZES[p]), parts[q], size)
            if v > 0.05:
                bad.append(f"{p}>{q} {v:.2f}")
    el = {s: ut(rig.point(parts, s + "UpperArm", rig.JOINT[s + "Elbow"][3])) for s in ("Left", "Right")}
    wr = {s: ut(rig.point(parts, s + "LowerArm", rig.JOINT[s + "Wrist"][3])) for s in ("Left", "Right")}
    print(f"f{i:2d} miss {miss:.3f} {P.LAST_MISS}  elbowL {el['Left']} wristL {wr['Left']}  elbowR {el['Right']} wristR {wr['Right']}  {' '.join(bad)}")
