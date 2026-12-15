"""Read AI takes as numbers, to pick one and place its contacts (docs/ANIM_VFX_GUIDE.md 1.9). Positions are in
HumanoidRootPart space, studs: x right, y up, -z forward (the floor is y -3). Turns are degrees, 0 facing forward.

  python3 art/anim/takes.py probe <take> [every]        per frame: the hips' height, both hands (x y z), the feet's
                                                         height and z, the hips' and chest's turn
  python3 art/anim/takes.py peaks <take or name> [parts] every forward strike of each take: when a part (default
                                                         both hands) peaks forward, where, how long it stays out, the
                                                         chest's turn, and how far it lands from the head sideways
                                                         (under about 1.1 studs it hides behind the head from the
                                                         camera behind; guide 1.1)

`peaks Gen_FM1e` reads every take of a batch (Gen_FM1e_1 ... _6). A chest range over about 200 degrees means the
model spun the body round (HY-Motion does that to punches it's told to whip or twist).
"""
import glob
import json
import math
import os
import sys

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))


def _p(c):
    return np.array(c[:3])


def _yaw(c):
    return math.degrees(math.atan2(-c[5], c[11]))


def _load(name):
    return json.load(open(os.path.join(HERE, "baked", name + ".json")))


def probe(name, every=1):
    d = _load(name)
    fps = d["fps"]
    print(f"{name} {d['length']:.2f}s   t  hipsY |  LH x    y    z |  RH x    y    z | LFy  RFy  LFz  RFz | hips chest")
    for i, ps in enumerate(d["parts"]):
        if i % every:
            continue
        lh, rh, lf, rf = (_p(ps[k]) for k in ("LeftHand", "RightHand", "LeftFoot", "RightFoot"))
        print(f"{i:3d} {i / fps:4.2f} {_p(ps['LowerTorso'])[1]:5.2f} | {lh[0]:5.1f} {lh[1]:4.1f} {lh[2]:4.1f} |"
              f" {rh[0]:5.1f} {rh[1]:4.1f} {rh[2]:4.1f} | {lf[1]:4.1f} {rf[1]:4.1f} {lf[2]:4.1f} {rf[2]:4.1f} |"
              f" {_yaw(ps['LowerTorso']):4.0f} {_yaw(ps['UpperTorso']):5.0f}")


def peaks(name, parts=("LeftHand", "RightHand")):
    files = sorted(glob.glob(os.path.join(HERE, "baked", f"{name}_[0-9]*.json"))) or [
        os.path.join(HERE, "baked", name + ".json")]
    for f in files:
        d = json.load(open(f))
        fps, ps = d["fps"], d["parts"]
        chest = np.degrees(np.unwrap(np.radians([_yaw(p["UpperTorso"]) for p in ps])))
        found = []
        for part in parts:
            z = np.array([_p(p[part])[2] for p in ps])
            for i in range(1, len(z) - 1):
                if z[i] < -1.9 and z[i] <= z[i - 1] and z[i] < z[i + 1]:
                    h, head = _p(ps[i][part]), _p(ps[i]["Head"])
                    out = np.sum(np.abs(z - z[i]) < 0.3) / fps
                    found.append((i, f"{part.replace('Hand', '').replace('Foot', 'F')} {i / fps:.2f}s "
                                     f"({h[0]:.1f},{h[1]:.1f},{h[2]:.1f}) out {out:.2f}s chest {chest[i]:.0f} "
                                     f"off head {abs(h[0] - head[0]):.1f}"))
        found.sort()
        print(f"{os.path.basename(f)[:-5]:13s} chest {chest.min():.0f}..{chest.max():.0f} | "
              + " | ".join(s for _, s in found))


if __name__ == "__main__":
    a = sys.argv[1:]
    if len(a) < 2 or a[0] not in ("probe", "peaks"):
        raise SystemExit(__doc__)
    if a[0] == "probe":
        probe(a[1], int(a[2]) if len(a) > 2 else 1)
    else:
        peaks(a[1], a[2].split(",") if len(a) > 2 else ("LeftHand", "RightHand"))
