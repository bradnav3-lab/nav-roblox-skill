"""The crossbow class's clips (the styles and ranged overhaul, 2026-11-11, docs/STYLES_RANGED_OVERHAUL.md section 6;
docs/ranged/crossbow.md): the Repeater Crossbow's regular shot, Bolt Burst (Z) and Pinning Bolt (X), registered on
the Repeater Crossbow (every crossbow plays them through StandIns.clipKey).

  ranged:repeater_crossbow:m1:1   shouldered and fired: the kick throws both arms up and back and rocks the chest
  ranged:repeater_crossbow:z:1    Bolt Burst: braced low, three shots (Shot1, Shot2, Shot3) on a sink, a rise and a
                                  sink of the whole body, the right hand shoving the lever forward between them
  ranged:repeater_crossbow:x:1    Pinning Bolt: a still aim and a breath, then one heavy shot whose recoil throws the
                                  arms up, the head a stud and a half back and the left foot a step behind

Surge takes (art/anim/gen.py, guide 1.9: cfg 3.5, n 6) picked by their numbers and sheets and cut onto the frame data
with lib.baked. The model holds nothing, and the crossbow is welded to the LEFT hand lying along the hand's -Z, its
prod across the hand's X, hanging under the fist (Combat/Weapons.show, art/weapons/build_weapons.py): with the arm
down it points ahead, with the arm raised it would point at the sky. So every take is first written into a copy
(art/anim/baked/<take>_cb.json) by aimed():

  * only the left wrist is turned: the hand's -Z onto the aim line, keyed over the take's seconds (root space, x
    right, y up, -z forward), and its +Y as near straight up as that allows, so the crossbow lies level under the
    fist and points where the keys say whatever the arm does. The muzzle's jump after each shot is those keys;
  * the whole body is turned a few degrees about the root (`yaw`) so the left hand, and the crossbow under it, sits
    left of the head from the camera behind instead of behind the shooter's own back (guide 1.1).

lib.baked has no post layer, so the copies are written by running this file before build.py:
    python3 art/anim/c_ranged_crossbow.py
"""
import math

import numpy as np

import baked as B
import retarget
import rig
from lib import baked, hit_markers, spec

FPS = 120
AHEAD = (0, 0, -1)
AIMED = {}

# Surge's usual numbers (the head and chest boxes are bigger than the meshes; feet settle as the stance takes the
# recoil), plus what each shot does on purpose.
ALLOW = {}


def name_of(src):
    return src + "_cb"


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
    """The crossbow's aim line at source time s: [(source s, (x, y, z))], turned the short way between keys, eased."""
    if s <= keys[0][0]:
        return _unit(keys[0][1])
    for a, b in zip(keys, keys[1:]):
        if s <= b[0]:
            k = (s - a[0]) / max(b[0] - a[0], 1e-9)
            k = k * k * (3 - 2 * k)
            return _unit(_slerp(_unit(a[1]), _unit(b[1]), k))
    return _unit(keys[-1][1])


def aimed(src, cfg, write=False):
    """The name of <src>_cb: the take turned `yaw` degrees about the root with the crossbow level on the keyed aim
    line (see the module's doc). cfg: {"yaw": degrees, "aim": [(source s, (x, y, z))]}. write=True writes it."""
    name = name_of(src)
    if not write:
        return name
    B._cache.pop(src, None)
    d = B.load(src)
    fps, n0 = d["fps"], len(d["frames"])
    turn = rig.m4(rig.ry(cfg["yaw"]))
    n = int(round((n0 - 1) / fps * FPS)) + 1
    up = np.array([0.0, 1.0, 0.0])
    out = []
    for i in range(n):
        s = i / FPS
        T = dict(B.transforms(src, s))
        T["Root"] = turn @ T["Root"]
        parts = rig.fk(T)
        aim = _aim(cfg["aim"], s)
        fore = parts["LeftLowerArm"][:3, :3]
        z = -aim                                          # the muzzle is the hand's -Z
        y = _unit(up - aim * float(up.dot(aim)))          # the crossbow hangs upright under the fist
        x = _unit(np.cross(y, z))
        hand = np.stack([x, np.cross(z, x), z], 1)
        j = T["LeftWrist"].copy()
        j[:3, :3] = fore.T @ hand
        T["LeftWrist"] = j
        out.append(T)
    meta = {**d.get("meta", {}), "crossbow": {"src": src, "yaw": cfg["yaw"],
                                              "aim": [[k[0], list(k[1])] for k in cfg["aim"]]}}
    retarget.write(name, out, FPS, meta)
    B._cache.pop(name, None)
    return name


def numbers(take, every=12):
    """Both hands, the muzzle's line (the left hand's -Z), the head and the hips, root space, for notes and anchors."""
    d = B.load(take)
    fps = d["fps"]
    print(f"{take}    t | left hand x    y    z | right hand x    y    z | muzzle az  el | head z | hips y    z | chest")
    for i in range(0, len(d["parts"]), every):
        ps = d["parts"][i]
        lh, rh = np.array(ps["LeftHand"][:3]), np.array(ps["RightHand"][:3])
        m = -B.mat(ps["LeftHand"])[:3, 2]
        print(f"  {i / fps:5.2f} | {lh[0]:6.1f} {lh[1]:4.1f} {lh[2]:4.1f} | {rh[0]:7.1f} {rh[1]:4.1f} {rh[2]:4.1f} |"
              f" {math.degrees(math.atan2(m[0], -m[2])):6.0f} {math.degrees(math.asin(max(-1, min(1, m[1])))):4.0f} |"
              f" {ps['Head'][2]:6.2f} | {ps['LowerTorso'][1]:5.2f} {ps['LowerTorso'][2]:5.2f} |"
              f" {B.yaw_of(B.mat(ps['UpperTorso'])[:3, :3]):5.0f}")


# The regular shot (ranged:repeater_crossbow:m1:1: the bolt leaves on 0.167, the next shot may start at 0.5). "A
# person stands facing forward with both arms stretched straight out in front at shoulder height holding a pistol,
# fires one shot and the strong recoil snaps the arms up and jolts the shoulders and upper body backward, keeping
# the feet planted." (1.5 s). Gen_CbM1b_6 of 6: both arms out in front, the left hand 1.4 studs ahead and 0.8 left of
# the root at chin height (the crossbow under it, its butt in the left shoulder), still to 0.40; then the kick: the
# hands go up half a stud and 0.8 back (0.80), the head half a stud back with them and the chest 10 degrees round,
# and it settles forward again by 1.4. Take 5 kicks twice as far (the arms end over the head: too much for a shot
# fired twice a second), take 3 only leans back, takes 1, 2 and 4 hold still; the first batch (Gen_CbM1: "aiming a
# rifle held at the shoulder") stood hunched and barely moved. Cut: the aim (the fade-in brings the crossbow up from
# the hip), the release on the last still frame, the kick at 3x with the muzzle thrown 20 degrees up, back at 2.5x.
s = spec("ranged:repeater_crossbow:m1:1")
SRC = "Gen_CbM1b_6"
AIMED[SRC] = {"yaw": 8, "aim": [(0.0, AHEAD), (0.42, AHEAD), (0.58, (0, 0.36, -1)), (0.85, (0, 0.24, -1)),
                               (1.25, AHEAD)]}
CUT = [(0, 0.24), (s["hitAt"], 0.42), (0.26, 0.72), (0.34, 0.86), (0.5, 1.3)]
baked("Crossbow_M1", aimed(SRC, AIMED[SRC]), 0.5, CUT, walk="fold", spec_key="ranged:repeater_crossbow:m1:1",
      markers=hit_markers(s, {"Release": round(s["hitAt"], 4)}),
      note="shouldered, both arms out along the stock: the shot kicks the hands up and back and rocks the chest "
           "and head with them, then it settles back on the aim")

# Bolt Burst (ranged:repeater_crossbow:z:1: shots on 0.30, 0.42 and 0.54, done by 0.873). "A person stands facing
# forward with both arms stretched out in front holding a heavy machine gun, fires a burst of three shots and the
# body shakes and jolts backward three times from the recoil, keeping the feet planted." (2.0 s). Gen_CbZc_1 of 6:
# the only take whose whole body pumps: from the aim it sinks a quarter stud into a brace (0.40 to 0.60, the hips
# at -1.18), drives up and forward as the right hand shoves 0.6 ahead and across like a lever thrown (0.80, the hips
# at -0.78, the chest through 13 degrees), sinks again (1.13) and stands back up to the aim by 1.6. Takes 2 to 6
# only tremble; the first batch (Gen_CbZ: "three fast shots, pulling a lever") stood still, and the one-armed
# prompt (Gen_CbZb) held the left arm out sideways with the right at the hip. Cut: the sink at the take's own pace
# as the wind-up, then a shot on each turn of the pump (down, up, down) at 2.5x with the muzzle jumping after each,
# and the stand back up at 1.8x.
s = spec("ranged:repeater_crossbow:z:1")
SHOT = [s["hitAt"], s["hitAt"] + 0.12, s["hitAt"] + 0.24]
SRC = "Gen_CbZc_1"
KICK = (0, 0.26, -1)
AIMED[SRC] = {"yaw": -18, "aim": [(0.0, AHEAD), (0.52, AHEAD), (0.62, KICK), (0.76, AHEAD), (0.82, AHEAD),
                                 (0.92, KICK), (1.06, AHEAD), (1.12, AHEAD), (1.25, (0, 0.42, -1)),
                                 (1.6, (0, -0.1, -1)), (1.9, AHEAD)]}
CUT = [(0, 0.2), (SHOT[0], 0.52), (SHOT[1], 0.82), (SHOT[2], 1.12), (0.64, 1.3), (s["duration"], 1.7)]
baked("Crossbow_Z_BoltBurst", aimed(SRC, AIMED[SRC]), s["duration"], CUT, walk="fold",
      spec_key="ranged:repeater_crossbow:z:1",
      markers=hit_markers(s, {"Shot1": round(SHOT[0], 4), "Shot2": round(SHOT[1], 4), "Shot3": round(SHOT[2], 4)}),
      note="braced low: a shot on the sink, the right hand throws the lever as the body drives up into the "
           "second, a third on the next sink, the muzzle jumping after each")

# Pinning Bolt (ranged:repeater_crossbow:x:1: aimed while the key is held, then the clip: the bolt leaves on 0.30,
# done by 0.733). "A person stands facing forward with both arms stretched out in front aiming a heavy gun, stays
# completely still, then fires one huge shot and the massive recoil throws both arms up and the whole body backward,
# taking a big step back with the right foot." (1.8 s). Gen_CbXb_6 of 6: dead still on the aim to 0.60 but for a
# slow lean into it (the hips 0.1 forward: the breath), then the biggest recoil of any take: by 1.00 the hands are
# thrown 1.3 studs back to the chest, the head 1.7 back, the hips 0.3 back and the left foot a full step behind
# (z -0.4 to +0.8); it walks back onto the aim by 1.6. Take 1 does the same at half the size, take 5 steps without
# the lean, take 3 spins away and never comes back, takes 2 and 4 rock in place; the first batch (Gen_CbX) leaned
# back and then lurched forward past the aim. The long aim itself is the hold before the clip (the move is aimed
# while its key is held), so the clip opens on the aim. Cut: the lean in at the take's own pace up to the release,
# the recoil at 2.7x with the muzzle thrown 30 degrees up, held 0.1 s, then back onto the aim at 2x.
s = spec("ranged:repeater_crossbow:x:1")
SRC = "Gen_CbXb_6"
AIMED[SRC] = {"yaw": 8, "aim": [(0.0, AHEAD), (0.62, AHEAD), (0.78, (0, 0.6, -1)), (1.05, (0, 0.45, -1)),
                               (1.45, (0, 0.05, -1)), (1.65, AHEAD)]}
CUT = [(0, 0.3), (s["hitAt"], 0.62), (0.42, 0.95), (0.52, 1.06), (s["duration"], 1.5)]
baked("Crossbow_X_PinningBolt", aimed(SRC, AIMED[SRC]), s["duration"], CUT, walk="fold",
      spec_key="ranged:repeater_crossbow:x:1",
      markers=hit_markers(s, {"Release": round(s["hitAt"], 4), "Recoil": 0.42}),
      note="a still aim, leaning into it; the shot throws the arms up and the head and chest far back and puts the "
           "left foot a step behind, then the shooter walks back onto the aim")


if __name__ == "__main__":
    for src, cfg in AIMED.items():
        print(src, "->", aimed(src, cfg, write=True), f"(yaw {cfg['yaw']})")
        numbers(name_of(src))
