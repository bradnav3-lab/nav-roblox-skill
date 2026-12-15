"""The launcher class's clips (the styles and ranged overhaul, 2026-11-12, docs/STYLES_RANGED_OVERHAUL.md section 6;
docs/ranged/launcher.md): the Firework Launcher's regular shot, Rocket (Z) and Cluster Barrage (X), registered on the
Firework Launcher (every launcher plays them through StandIns.clipKey).

Surge takes (art/anim/gen.py, guide 1.9: cfg 3.5, n 6) picked by their numbers and sheets and cut onto the frame data
with lib.baked. Two things every launcher take needs first, written into a copy (art/anim/baked/<take>_ln.json) by
shouldered(), the way c_ranged_bow.py turns an archer:

  * Surge stands someone shouldering a tube the way they really stand: side-on, the rear hand (the LEFT, the tube
    is on the left shoulder) at the collar and the front hand reaching out along the tube, well off to one side of
    straight ahead. The game's fighter faces its target, so the whole body is turned about the root until the
    take's own tube line (rear hand to front hand, at the source time `at`) points ahead, OPEN degrees short of it:
    dead on it the front hand would sit in the line of fire, a little open it rests beside the muzzle.
  * The model holds nothing, so its fist faces wherever the wrist happens to. The launcher is welded to the left
    hand with its tube along the hand's Z, the muzzle on -Z, lying on the hand's -Y side of the fist
    (art/weapons/build_weapons.py), so only the left wrist is turned: the hand's -Z onto the aim line keyed over the
    take's seconds (root space, x right, y up, -z forward) and its -Y up, rolled `roll` degrees outward (to the
    body's left) so the tube lies over the shoulder beside the head, not through it. The recoil's kick is keyed in
    the aim: the tube jumps up as the body rocks back.

lib.baked has no post layer, so the copies are written by running this file before build.py:
    python3 art/anim/c_ranged_launcher.py
"""
import math

import numpy as np

import baked as B
import retarget
import rig
from lib import baked, hit_markers, spec

FPS = 120
AHEAD = (0, 0, -1)
# The body is turned this many degrees short of the tube's line: the front hand then rests to the right of the
# muzzle, and the tube shows to the left of the head from the camera behind (guide 1.1).
OPEN = 12
TUBES = {}

# Surge's usual numbers (the head and chest boxes are bigger than the meshes; the rear hand holds the tube at the
# collar beside the jaw, inside the head's box, and the front arm reaches across the chest's as the body stands
# side-on; a foot settles as the body rocks back).
ALLOW = {}


def name_of(src):
    return src + "_ln"


def _unit(v):
    v = np.asarray(v, float)
    n = np.linalg.norm(v)
    return v / n if n > 1e-9 else v


def _slerp(a, b, k):
    th = math.acos(float(np.clip(a.dot(b), -1, 1)))
    if th < 1e-4:
        return a
    return (math.sin((1 - k) * th) * a + math.sin(k * th) * b) / math.sin(th)


def _ease(keys, s):
    """(a, b, k): the two keys round source time s and the eased share between them."""
    if s <= keys[0][0]:
        return keys[0][1], keys[0][1], 0.0
    for a, b in zip(keys, keys[1:]):
        if s <= b[0]:
            k = (s - a[0]) / max(b[0] - a[0], 1e-9)
            return a[1], b[1], k * k * (3 - 2 * k)
    return keys[-1][1], keys[-1][1], 0.0


def _aim(keys, s):
    """The tube's aim line at source time s: [(source s, (x, y, z))], turned the short way between keys, eased."""
    a, b, k = _ease(keys, s)
    return _unit(_slerp(_unit(a), _unit(b), k))


def _roll(keys, s):
    a, b, k = _ease(keys, s)
    return a + (b - a) * k


def line_yaw(src, at):
    """The take's own tube line (rear hand to front hand: left to right) at source time `at`, as degrees left (-) or
    right (+) of straight ahead: turning the body by the same number points it forward."""
    parts = rig.fk(B.transforms(src, at))
    d = parts["RightHand"][:3, 3] - parts["LeftHand"][:3, 3]
    return math.degrees(math.atan2(d[0], -d[2]))


def shouldered(src, cfg, write=False):
    """The name of <src>_ln: the take turned to face its target with the tube on the keyed aim line over the left
    shoulder (see the module's doc). cfg: {"at": source s the tube line is read at, "aim": [(source s, (x, y, z))],
    "roll": [(source s, degrees)], "open": degrees (default OPEN)}. write=True writes it."""
    name = name_of(src)
    if not write:
        return name
    B._cache.pop(src, None)
    d = B.load(src)
    fps, n0 = d["fps"], len(d["frames"])
    yaw = line_yaw(src, cfg["at"]) - cfg.get("open", OPEN)
    turn = rig.m4(rig.ry(yaw))
    n = int(round((n0 - 1) / fps * FPS)) + 1
    up = np.array([0.0, 1.0, 0.0])
    out = []
    for i in range(n):
        s = i / FPS
        T = dict(B.transforms(src, s))
        T["Root"] = turn @ T["Root"]
        parts = rig.fk(T)
        aim = _aim(cfg["aim"], s)
        r = math.radians(_roll(cfg["roll"], s))
        fore = parts["LeftLowerArm"][:3, :3]
        z = -aim
        top = _unit(up - aim * float(up.dot(aim)))          # straight up, square to the aim
        left = np.cross(top, aim)
        y = -(top * math.cos(r) + left * math.sin(r))       # the tube is on the hand's -Y
        x = _unit(np.cross(y, z))
        hand = np.stack([x, np.cross(z, x), z], 1)
        j = T["LeftWrist"].copy()
        j[:3, :3] = fore.T @ hand
        T["LeftWrist"] = j
        out.append(T)
    meta = {**d.get("meta", {}), "launcher": {"src": src, "yaw": round(yaw, 1), "at": cfg["at"],
                                              "aim": [[k[0], list(k[1])] for k in cfg["aim"]],
                                              "roll": [list(k) for k in cfg["roll"]]}}
    retarget.write(name, out, FPS, meta)
    B._cache.pop(name, None)
    return name


def numbers(take, every=12):
    """The rear (left) hand, the front hand, the head and where the tube lies against the head, root space, for
    notes and anchors. gap: how far the tube's side clears the head's left side (+ = clear)."""
    d = B.load(take)
    fps = d["fps"]
    print(f"{take}    t | rear hand x    y    z | front hand x    y    z | head x    y    z | tube x    y | gap |"
          f" hips chest")
    for i in range(0, len(d["parts"]), every):
        ps = d["parts"][i]
        lh, rh, hd = (np.array(ps[k][:3]) for k in ("LeftHand", "RightHand", "Head"))
        hand = B.mat(ps["LeftHand"])
        tube = (hand @ np.array([0, -0.51, -0.25, 1]))[:3]   # the tube's middle (WeaponAssets: centre and size)
        gap = (hd[0] - 0.58) - (tube[0] + 0.345)
        print(f"  {i / fps:5.2f} | {lh[0]:6.1f} {lh[1]:4.1f} {lh[2]:4.1f} | {rh[0]:9.1f} {rh[1]:4.1f} {rh[2]:4.1f} |"
              f" {hd[0]:5.1f} {hd[1]:4.1f} {hd[2]:4.1f} | {tube[0]:5.2f} {tube[1]:4.2f} | {gap:+.2f} |"
              f" {B.yaw_of(B.mat(ps['LowerTorso'])[:3, :3]):4.0f} {B.yaw_of(B.mat(ps['UpperTorso'])[:3, :3]):5.0f}")


# The regular shot (ranged:firework_launcher:m1:1: the rocket leaves on 0.167, the next shot may start at 0.8). "A
# soldier stands facing forward aiming a bazooka resting on the left shoulder, fires it straight ahead and jerks back
# from the kick, keeping the feet planted." (1.6 s). Gen_LnM1b_6 of 6: the only take of the batch that moves (1 to 5
# hold the aim dead still). It stands braced with the rear hand at the left collar and the front hand out along the
# tube at head height (0.0 to 0.4); the shot rocks the whole body back and round (0.4 to 0.8: the rear hand driven
# 0.6 studs back and down, the head 0.45 back, the chest turned 20 degrees, the front hand thrown up a stud over the
# head), and it settles back onto the aim by 1.4. The first batch (Gen_LnM1: "a heavy rocket launcher tube") came
# back as overarm throws. Cut: braced still up to the release, the rock back at 3x straight off it, the thrown-back
# pose held 0.1 s (the kime), then the take's own settle.
s = spec("ranged:firework_launcher:m1:1")
SRC = "Gen_LnM1b_6"
KICK = (0, 0.34, -1)
TUBES[SRC] = {"at": 0.2,
              "aim": [(0.0, AHEAD), (0.42, AHEAD), (0.62, KICK), (0.85, KICK), (1.4, AHEAD)],
              "roll": [(0.0, 35), (0.42, 35), (0.7, 55), (0.9, 55), (1.4, 35)]}
CUT = [(0, 0.3), (s["hitAt"], 0.42), (0.3, 0.8), (0.4, 0.86), (0.8, 1.45)]
baked("Launcher_M1", shouldered(SRC, TUBES[SRC]), 0.8, CUT, walk="fold", spec_key="ranged:firework_launcher:m1:1",
      markers=hit_markers(s, {"Release": round(s["hitAt"], 4)}),
      note="the tube braced over the left shoulder, the front hand out along it: the shot rocks the body back and "
           "kicks the muzzle up, then it settles back onto the aim")

# Rocket (ranged:firework_launcher:z:1: the rocket leaves on 0.30, done by 0.733). "A soldier stands facing forward
# in a wide stance aiming a bazooka resting on the left shoulder, holds the aim steady, then fires and the strong
# kick knocks the upper body backward and the soldier takes one step back." (2.0 s). Gen_LnZb_4 of 6: braced dead
# still on the aim for 0.6 s (the held brace: the fuse fizzes through it), then the biggest clean recoil of the
# batch: the chest is thrown 25 degrees further back and 20 round (0.6 to 1.0), the head a stud back and half a stud
# down, the rear hand 0.9 back, the front hand flung up over the head; it hangs there to 1.2 and comes back onto the
# aim by 1.7. Takes 2 and 3 fold over backwards (the head to hip height) and then bow to the floor; 1 and 5 barely
# move. Nobody steps: the recoil is the rock back. Cut: the brace held to the release, the recoil at 3x straight
# off it, held 0.1 s thrown back (the kime), then the recovery at 2.4x.
s = spec("ranged:firework_launcher:z:1")
SRC = "Gen_LnZb_4"
BIG = (0, 0.5, -1)
TUBES[SRC] = {"at": 0.3,
              "aim": [(0.0, AHEAD), (0.62, AHEAD), (0.85, BIG), (1.15, BIG), (1.65, AHEAD)],
              "roll": [(0.0, 35), (0.62, 35), (0.9, 58), (1.2, 58), (1.65, 35)]}
CUT = [(0, 0.2), (s["hitAt"], 0.62), (0.42, 1.0), (0.52, 1.1), (0.7333, 1.62)]
baked("Launcher_Z_Rocket", shouldered(SRC, TUBES[SRC]), 0.7333, CUT, walk="fold",
      spec_key="ranged:firework_launcher:z:1",
      markers=hit_markers(s, {"Release": round(s["hitAt"], 4), "Recoil": 0.42}),
      note="braced still on the aim through the fuse; the launch throws the chest back and round and the muzzle up "
           "over the head, held, then back onto the aim")


if __name__ == "__main__":
    for src, cfg in TUBES.items():
        print(src, "->", shouldered(src, cfg, write=True),
              f"(yaw {line_yaw(src, cfg['at']) - cfg.get('open', OPEN):.0f})")
        numbers(name_of(src))
