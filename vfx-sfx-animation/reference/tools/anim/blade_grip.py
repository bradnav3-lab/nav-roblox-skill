"""Sword-in-hand copies of Surge takes for the one-handed blade classes' skills (straight sword, saber, paired
daggers; the blades overhaul, 2026-11-10, docs/BLADES_OVERHAUL.md section 5). The polearm, staff, greatsword and hook
swords have blade_hold.py (the weapon laid through both hands); this is the same idea for a blade in one fist.

A Surge take's body and arm path are the model's, but the model holds nothing: its fist's own turn leaves the blade
(welded along the hand's -Z, Weapons.luau) pointing wherever the wrist happens to face, sideways out of a lunge or
back through the chest. grip() writes a copy of a take (art/anim/baked/<take>_g.json, 120 fps) in which only the
sword hand's wrist is turned, so the blade lies along a line keyed over the take's own seconds: guide 1.5's grip
mode, on a take. Between two keys the line turns the short way round a great circle, which is a clean arc in one
plane; a cut is two keys (where the blade starts, where it stops) placed on the times the arm swings.

keys: {"Right": [(source s, space, (x, y, z)[, "ease"])], "Left": [...]} with space
  "r"    HumanoidRootPart space (x right, y up, -z forward): cuts and held poses the camera must read;
  "c"    the chest's (UpperTorso's) space: a blade carried with a turning body (a spin);
  "arm"  the forearm's own line, leaned by the vector (root space): a thrust runs the blade on from the arm.
A key marked "ease" is eased into and out of (a settle); without it the turn is even (a cut).
The fist is squared to the blade: its long axis stays as near the forearm's as the blade allows, so the grip never
rolls (build.py's blade check: no flip between frames).

spin: [(source s, degrees)] turns the whole body about the root's upright axis on top of the take (the daggers'
whirl: the model turns once where the move wants two).

lib.baked has no post layer, so the copies are written by running the class file (python3 art/anim/c_blade_<class>.py)
before build.py. tip() gives the blade's tip (root space) of any baked take at a source time, for notes and markers.
"""
import math

import numpy as np

import baked as B
import retarget
import rig

FPS = 120
TIP = np.array([0, -0.15, -4.45, 1.0])     # prop.PROPS["jian"]: the tip on the hand's -Z
GUARD = np.array([0, -0.15, -0.85, 1.0])


def name_of(src):
    return src + "_g"


def _unit(v):
    v = np.asarray(v, float)
    n = np.linalg.norm(v)
    return v / n if n > 1e-9 else v


def _slerp(a, b, k):
    c = float(np.clip(a.dot(b), -1, 1))
    th = math.acos(c)
    if th < 1e-4:
        return a
    if th > math.pi - 1e-3:     # opposite: no plane of its own, go over the top
        mid = _unit(np.cross(np.cross(a, [0, 1.0, 0]), a))
        return _slerp(a, mid, k * 2) if k < 0.5 else _slerp(mid, b, k * 2 - 1)
    return (math.sin((1 - k) * th) * a + math.sin(k * th) * b) / math.sin(th)


def _smooth(x):
    x = min(max(x, 0.0), 1.0)
    return x * x * (3 - 2 * x)


def _world(key, parts, side):
    space, v = key[1], np.asarray(key[2], float)
    if space == "r":
        return _unit(v)
    if space == "c":
        return _unit(parts["UpperTorso"][:3, :3] @ v)
    if space == "arm":
        fore = _unit(parts[side + "Hand"][:3, 3] - parts[side + "LowerArm"][:3, 3])
        return _unit(fore + v)
    raise ValueError(space)


def _line(keys, s, parts, side):
    if s <= keys[0][0]:
        return _world(keys[0], parts, side)
    for a, b in zip(keys, keys[1:]):
        if s <= b[0]:
            k = (s - a[0]) / max(b[0] - a[0], 1e-9)
            if len(b) > 3 and b[3] == "ease":
                k = _smooth(k)
            return _slerp(_world(a, parts, side), _world(b, parts, side), k)
    return _world(keys[-1], parts, side)


def _yaw(spin, s):
    return float(np.interp(s, [k[0] for k in spin], [k[1] for k in spin]))


def grip(src, keys, write=False, *, spin=None):
    """The name of <src>_g, the take with its sword hands' wrists turned onto the keyed blade lines (see the module's
    doc). write=True writes art/anim/baked/<src>_g.json."""
    name = name_of(src)
    if not write:
        return name
    B._cache.pop(src, None)
    d = B.load(src)
    fps, n0 = d["fps"], len(d["frames"])
    n = int(round((n0 - 1) / fps * FPS)) + 1
    out = []
    last = {}
    for i in range(n):
        s = i / FPS
        T = dict(B.transforms(src, s))
        if spin:
            T["Root"] = rig.m4(rig.ry(_yaw(spin, s))) @ T["Root"]
        parts = rig.fk(T)
        for side, ks in keys.items():
            aim = _line(ks, s, parts, side)
            fore = parts[side + "LowerArm"][:3, :3]
            y = fore[:, 1] - aim * float(fore[:, 1].dot(aim))
            if np.linalg.norm(y) < 0.35:      # the blade runs along the forearm: square the fist to the arm's side
                alt = fore[:, 0] - aim * float(fore[:, 0].dot(aim))
                w = np.linalg.norm(y) / 0.35
                y = _unit(y) * w + _unit(alt) * (1 - w)
            y = _unit(y)
            if side in last and y.dot(last[side]) < 0:
                y = y if np.linalg.norm(fore[:, 1] - aim * float(fore[:, 1].dot(aim))) >= 0.35 else -y
            last[side] = y
            z = -aim
            x = _unit(np.cross(y, z))
            hand = np.stack([x, np.cross(z, x), z], 1)
            j = T[side + "Wrist"].copy()
            j[:3, :3] = fore.T @ hand
            T[side + "Wrist"] = j
        out.append(T)
    meta = {**d.get("meta", {}), "grip": {"src": src, "keys": {k: [list(map(str, x)) for x in v] for k, v in keys.items()},
                                          "spin": spin}}
    retarget.write(name, out, FPS, meta)
    B._cache.pop(name, None)
    return name


def tip(take, s, side="Right"):
    """(guard, tip) of the blade in `side` hand at source time s, HumanoidRootPart space."""
    h = rig.fk(B.transforms(take, s))[side + "Hand"]
    return (h @ GUARD)[:3], (h @ TIP)[:3]


def numbers(take, side="Right", every=4):
    d = B.load(take)
    fps = d["fps"]
    prev = None
    print(f"{take} ({side})    t | hips y | hand x    y    z |  tip x     y     z | tip studs/s | blade deg/frame(60)")
    for i, ps in enumerate(d["parts"]):
        h = B.mat(ps[side + "Hand"])
        t = (h @ TIP)[:3]
        ax = -h[:3, 2]
        if i % every == 0:
            sp = 0 if prev is None else np.linalg.norm(t - prev[0]) * fps
            tn = 0 if prev is None else math.degrees(math.acos(float(np.clip(ax.dot(prev[1]), -1, 1)))) * fps / 60
            print(f"{i / fps:5.2f} | {ps['LowerTorso'][1]:5.2f} | {h[0, 3]:5.1f} {h[1, 3]:4.1f} {h[2, 3]:4.1f} |"
                  f" {t[0]:5.1f} {t[1]:5.1f} {t[2]:5.1f} | {sp:5.0f} | {tn:4.0f}")
        prev = (t, ax)


if __name__ == "__main__":
    import sys
    a = sys.argv[1:]
    if not a:
        raise SystemExit("blade_grip.py <take> [Right|Left] [every]")
    numbers(a[0], a[1] if len(a) > 1 else "Right", int(a[2]) if len(a) > 2 else 4)
