"""Held props for the clip tools (sketch.py draws them, build.py checks them, review.py welds them on the Studio
dummy). The geometry matches the placeholder models in src/server/Combat/Weapons.luau: a part's offset is from the
hand it is welded to, in the hand's space.

The Iron Jian lies along the right hand's -Z (the thumb side of the fist): grip, guard, then a 3.6-stud blade whose
tip is 4.45 studs out. Clips hold it in grip mode (pose channel bR, the blade tip's target; pose.solve)."""
import math

import numpy as np

import rig

PROPS = {
    "jian": {"hand": "RightHand", "parts": [
        ("Grip", (0, -0.15, -0.3), (0.25, 0.25, 0.9)),
        ("Guard", (0, -0.15, -0.8), (0.9, 0.15, 0.2)),
        ("Blade", (0, -0.15, -2.65), (0.12, 0.3, 3.6)),
    ], "hilt": (0, -0.15, -0.85), "tip": (0, -0.15, -4.45)},
}
REACH = 4.3     # wrist to blade tip (studs): a grip-mode tip target this far out puts the blade where it is drawn


def parts_of(parts, prop):
    """{name: (4x4 world matrix, size)} of a prop's parts for one solved frame."""
    p = PROPS[prop]
    h = parts[p["hand"]]
    return {name: (h @ rig.tr(off), size) for name, off, size in p["parts"]}


def blade(parts, prop):
    """(hilt, tip, axis) in world space for one solved frame."""
    p = PROPS[prop]
    h = parts[p["hand"]]
    hilt = (h @ np.append(p["hilt"], 1))[:3]
    tip = (h @ np.append(p["tip"], 1))[:3]
    return hilt, tip, rig.unit(tip - hilt)


def turns(frames, prop):
    """Degrees the blade turns from each frame to the next."""
    out = []
    prev = None
    for f in frames:
        axis = blade(f[3], prop)[2]
        if prev is not None:
            out.append(math.degrees(math.acos(max(-1.0, min(1.0, float(axis.dot(prev)))))))
        prev = axis
    return out
