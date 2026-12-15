"""Flame's Z X C V F (bible Sections 5 and 16): Northern Shaolin, long and low. Bow-stance punches with the other
fist pulled back to the hip, breath held then burst, long lines (Snap). Reworked 2026-11-03 frame by frame in
Studio (art/anim/review.py, docs/ANIM_VFX_METHOD.md): hands are authored in HumanoidRootPart space ("root") so a
strike aims straight at the target whatever the chest is doing, the hips lead the chest and arms by a frame
(lead=), strikes stretch the arm out on the contact frame (str), and every contact holds two frames.
Frame budgets (30 fps): wind-up 2 to 5x the strike, strike 1 to 2 frames, overshoot one frame, settle 2 to 4.
"""
import numpy as np

from lib import K, V, ANKLE_Y, arm, body, leg, stance, with_
from c_powers import HORSE, HIP_L, HIP_R, LEAD, LEAD_IN, ST, jolts, move, posts, tremor
import pose as P
import rig

A = ANKLE_Y


def in_root(d):
    """A pose whose hands are in UpperTorso space, with the hands moved to HumanoidRootPart space (same pose)."""
    T = {"Root": P.root_T(d), "Waist": rig.m4(P.tilt(d["waist"]))}
    ut = rig.fk(T)["UpperTorso"]
    out = with_(d)
    for s in ("R", "L"):
        out["w" + s] = (ut @ np.append(d["w" + s], 1))[:3]
        out["p" + s] = ut[:3, :3] @ d["p" + s]
        out["h" + s] = ut[:3, :3] @ d["h" + s]
    return out


FG = in_root(ST)            # the guard, hands in root space

