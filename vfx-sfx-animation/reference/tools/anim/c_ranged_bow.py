"""The bow class's clips (the styles and ranged overhaul, 2026-11-11, docs/STYLES_RANGED_OVERHAUL.md section 6;
docs/ranged/bow.md): the Hunting Bow's regular shot, Charged Shot (Z) and Arrow Rain (X), registered on the Hunting
Bow (every bow plays them through StandIns.clipKey).

Surge takes (art/anim/gen.py, guide 1.9: cfg 3.5, n 6) picked by their numbers and sheets and cut onto the frame data
with lib.baked. Two things every bow take needs first, written into a copy (art/anim/baked/<take>_bw.json) by
bowed():

  * Surge stands an archer the way an archer stands: side-on, the bow arm straight out to the body's LEFT and the
    string drawn along the shoulders. The game's fighter faces its target, so the whole body is turned about the
    root (`yaw`, degrees) until the take's own arrow line (string hand to bow hand, at the source time `at`) points
    straight ahead: the left shoulder leads, the chest is open to the right and the draw comes back toward the
    camera behind.
  * The model holds nothing, so its bow fist faces wherever the wrist happens to. The bow is welded upright along
    the left hand's Y with its belly on -Z and its string on +Z (Combat/Weapons.show, art/weapons/build_weapons.py),
    so only the left wrist is turned: the hand's -Z onto the aim line keyed over the take's seconds (root space, x
    right, y up, -z forward) and its -Y as near straight up as that allows. The bow then stands in the upright
    plane through the aim, whatever the arm does (blade_grip.grip does the same for a sword's line).

lib.baked has no post layer, so the copies are written by running this file before build.py:
    python3 art/anim/c_ranged_bow.py
"""
import math

import numpy as np

import baked as B
import retarget
import rig
from lib import baked, hit_markers, spec

FPS = 120
AHEAD = (0, 0, -1)
BOW = {}

# Surge's usual numbers (the head and chest boxes are bigger than the meshes; the string hand is drawn to the cheek,
# inside the head's box, and the bow arm crosses the chest's as the body stands side-on; a foot settles as the
# stance turns).
ALLOW = {
    "Bow_M1": {},
    "Bow_Z_ChargedShot": {},
    "Bow_X_ArrowRain": {},
}


def name_of(src):
    return src + "_bw"


def _unit(v):
    v = np.asarray(v, float)
    n = np.linalg.norm(v)
    return v / n if n > 1e-9 else v


def _slerp(a, b, k):
    th = math.acos(float(np.clip(a.dot(b), -1, 1)))
    if th < 1e-4:
        return a
    return (math.sin((1 - k) * th) * a + math.sin(k * th) * b) / math.sin(th)


def _aim(keys, s):
    """The bow's aim line at source time s: [(source s, (x, y, z))], turned the short way between keys, eased."""
    if s <= keys[0][0]:
        return _unit(keys[0][1])
    for a, b in zip(keys, keys[1:]):
        if s <= b[0]:
            k = (s - a[0]) / max(b[0] - a[0], 1e-9)
            k = k * k * (3 - 2 * k)
            return _unit(_slerp(_unit(a[1]), _unit(b[1]), k))
    return _unit(keys[-1][1])


def line_yaw(src, at):
    """The take's own arrow line (string hand to bow hand) at source time `at`, as degrees left (-) or right (+) of
    straight ahead: the yaw that turns the body until the arrow points forward is the same number."""
    parts = rig.fk(B.transforms(src, at))
    d = parts["LeftHand"][:3, 3] - parts["RightHand"][:3, 3]
    return math.degrees(math.atan2(d[0], -d[2]))


def bowed(src, cfg, write=False):
    """The name of <src>_bw: the take turned to face its target with the bow upright on the keyed aim line (see the
    module's doc). cfg: {"at": source s of the full draw, "aim": [(source s, (x, y, z))]}. write=True writes it."""
    name = name_of(src)
    if not write:
        return name
    B._cache.pop(src, None)
    d = B.load(src)
    fps, n0 = d["fps"], len(d["frames"])
    yaw = line_yaw(src, cfg["at"])
    turn = rig.m4(rig.ry(yaw))
    n = int(round((n0 - 1) / fps * FPS)) + 1
    out = []
    for i in range(n):
        s = i / FPS
        T = dict(B.transforms(src, s))
        T["Root"] = turn @ T["Root"]
        parts = rig.fk(T)
        aim = _aim(cfg["aim"], s)
        fore = parts["LeftLowerArm"][:3, :3]
        z = -aim
        up = np.array([0.0, 1.0, 0.0])
        y = -_unit(up - aim * float(up.dot(aim)))    # the bow's top limb is on the hand's -Y
        x = _unit(np.cross(y, z))
        hand = np.stack([x, np.cross(z, x), z], 1)
        j = T["LeftWrist"].copy()
        j[:3, :3] = fore.T @ hand
        T["LeftWrist"] = j
        out.append(T)
    meta = {**d.get("meta", {}), "bow": {"src": src, "yaw": round(yaw, 1), "at": cfg["at"],
                                         "aim": [[k[0], list(k[1])] for k in cfg["aim"]]}}
    retarget.write(name, out, FPS, meta)
    B._cache.pop(name, None)
    return name


def numbers(take, every=12):
    """The bow hand, the string hand and how far the string is drawn, root space, for notes and anchors."""
    d = B.load(take)
    fps = d["fps"]
    print(f"{take}    t | bow hand x    y    z | string hand x    y    z | draw | arrow az  el | hips chest")
    for i in range(0, len(d["parts"]), every):
        ps = d["parts"][i]
        lh, rh = np.array(ps["LeftHand"][:3]), np.array(ps["RightHand"][:3])
        a = _unit(lh - rh)
        print(f"  {i / fps:5.2f} | {lh[0]:6.1f} {lh[1]:4.1f} {lh[2]:4.1f} | {rh[0]:9.1f} {rh[1]:4.1f} {rh[2]:4.1f} |"
              f" {np.linalg.norm(lh - rh):4.2f} | {math.degrees(math.atan2(a[0], -a[2])):5.0f} "
              f"{math.degrees(math.asin(a[1])):4.0f} | {B.yaw_of(B.mat(ps['LowerTorso'])[:3, :3]):4.0f} "
              f"{B.yaw_of(B.mat(ps['UpperTorso'])[:3, :3]):5.0f}")


# The regular shot (ranged:hunting_bow:m1:1: the arrow leaves on 0.167, the next shot may start at 0.6). "A person
# stands facing forward holding a bow out in front with the left hand, quickly pulls the string back to the cheek
# with the right hand and lets the arrow go, the right hand flying back past the ear, keeping the feet planted."
# (1.6 s). Gen_BowM1_2 of 6: the only take with a whole draw in it. The string hand reaches forward to the string
# (0.20, the hands 2.4 studs apart), then draws straight back along the arrow's line to the cheek and on past it
# (0.77, 4.0 apart: 1.5 studs of travel), the chest opening 30 degrees with it, and stays anchored there, the way
# a clean release does; takes 1 and 6 open already drawn and throw the string hand forward at the bow, takes 3 to 5
# only twitch. Cut: the reach is skipped (the clip opens on the hand at the string), the draw at 3x onto the
# release, the anchored hold as the kime (0.08 s of the take over 0.13), then the take's own hold while the game
# fades the clip out.
s = spec("ranged:hunting_bow:m1:1")
SRC = "Gen_BowM1_2"
BOW[SRC] = {"at": 0.77, "aim": [(0.0, AHEAD)]}
CUT = [(0, 0.27), (s["hitAt"], 0.77), (0.3, 0.85), (0.6, 1.2)]
baked("Bow_M1", bowed(SRC, BOW[SRC]), 0.6, CUT, walk="fold", spec_key="ranged:hunting_bow:m1:1",
      markers=hit_markers(s, {"Release": round(s["hitAt"], 4)}),
      note="side-on, the bow arm straight at the target: the string hand draws from the bow back past the cheek "
           "and lets go on the release, anchored there")

# Charged Shot (ranged:hunting_bow:z:1: aimed while the key is held, then the clip: the arrow leaves on 0.30, done by
# 0.733). "A person stands facing forward holding a bow out in front with the left hand with the string pulled all
# the way back to the cheek, pulls it a little further, then lets the arrow go and the right arm snaps far back
# behind the shoulder as the body rocks back from the recoil, keeping the feet planted." (1.6 s). Gen_BowR_2 of 6:
# it opens at full draw and leans into it (the hands 3.3 to 3.5 apart over 0.0 to 0.6, the chest winding 9 to 31
# degrees, the bow arm climbing from shoulder to head height), the shot kicks the bow up and the string arm back and
# down behind the shoulder (0.6 to 0.7), and then the whole body lets go: the bow drops to the hip and the chest
# swings 60 degrees back through the front (0.8 to 1.2). Take 1 kicks as hard but climbs back to the aim; takes 3
# to 6 only lower the bow. The long draw itself is the hold before the clip (the move is aimed while its key is
# held), so the clip opens drawn. Cut: the lean into the draw at 1.5x up to the release, the kick in 0.07 s, held
# 0.1 s (the kime), then the body's let-go at 1.3x.
s = spec("ranged:hunting_bow:z:1")
SRC = "Gen_BowR_2"
BOW[SRC] = {"at": 0.45, "aim": [(0.0, AHEAD), (0.5, AHEAD), (0.7, (0, 0.32, -1)), (0.85, (0, 0.2, -1)),
                                (1.2, (0, -0.25, -1))]}
CUT = [(0, 0.0), (s["hitAt"], 0.5), (0.37, 0.68), (0.47, 0.74), (0.7333, 1.2)]
baked("Bow_Z_ChargedShot", bowed(SRC, BOW[SRC]), 0.7333, CUT, walk="fold", spec_key="ranged:hunting_bow:z:1",
      markers=hit_markers(s, {"Release": round(s["hitAt"], 4), "Recoil": 0.37}),
      note="at full draw, leaning into it as the chest winds; the loose kicks the bow up and throws the string arm "
           "back behind the shoulder, then the whole body lets go and the bow drops")

# Arrow Rain (ranged:hunting_bow:x:1: the volley leaves on 0.30, the arrows land from 0.70 to 1.50, done by 1.433).
# "A person stands facing forward holding a bow in the left hand, leans back and raises the bow high above the head
# pointing up at the sky with the left arm straight, pulls the string down to the chin with the right hand, holds,
# then lets the arrow go up into the sky, keeping the feet planted." (2.0 s). Gen_BowX2_1 of 6: from the level aim
# the bow arm sweeps up to straight overhead (2.8 studs over the hips by 0.6) as the string hand is dragged down and
# back behind the right hip (1.2, 1.0, 1.1) and the chest opens to 28 degrees, a long diagonal from the low string
# hand to the high bow; it is held to 0.8, then the bow comes down through 1.9 back to the level aim. Take 6 does
# the same with the bow arm falling behind the head (it reads as a stretch); the first batch (Gen_BowX: no bow in the
# prompt's hand) only spread its arms. Cut: the sweep up at 1.8x onto the release, the high pose held 0.25 s, then
# the bow lowered at the take's own speed while the arrows come down.
s = spec("ranged:hunting_bow:x:1")
SRC = "Gen_BowX2_1"
UPWARD = (0, 0.9, -0.5)
BOW[SRC] = {"at": 0.1, "aim": [(0.0, AHEAD), (0.1, AHEAD), (0.5, UPWARD), (0.8, UPWARD), (1.6, AHEAD)]}
CUT = [(0, 0.08), (s["hitAt"], 0.62), (0.55, 0.78), (1.4333, 1.75)]
baked("Bow_X_ArrowRain", bowed(SRC, BOW[SRC]), 1.4333, CUT, walk="fold", spec_key="ranged:hunting_bow:x:1",
      markers=hit_markers(s, {"Release": round(s["hitAt"], 4), "Land": round(s["hitAt"] + 0.4, 4)}),
      note="the bow swept up to the sky as the string hand is dragged down behind the hip, loosed at the top and "
           "held, then lowered while the arrows fall")


if __name__ == "__main__":
    for src, cfg in BOW.items():
        print(src, "->", bowed(src, cfg, write=True), f"(yaw {line_yaw(src, cfg['at']):.0f})")
        numbers(name_of(src))
