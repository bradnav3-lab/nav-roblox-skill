"""Held-weapon copies of Surge takes for the blade classes' skills (the blades overhaul, 2026-11-10;
docs/BLADES_OVERHAUL.md section 5). A take's body is the model's, but the model holds nothing: the fist's own turn
leaves a 7-stud pole pointing wherever the wrist happens to face, 1 to 2.5 studs off the other hand and often through
the chest. hold() writes a copy of a take (art/anim/baked/<take>_h.json) with only the weapon hands' wrists turned, so
the weapon (welded along the hand's -Z, WeaponKit) lies where a fighter would hold it:

  "two"   a polearm or staff: the shaft runs from the right fist through the left hand (sign 1: the head beyond the
          left hand; -1: the butt toward it), so both hands are on the shaft all through the move;
  "hilt"  a greatsword: the left hand sits under the right on the grip, so the blade runs on from the left hand
          through the right fist; while the hands are too close to tell (under `near` studs apart) the blade keeps to
          the forearms' line (the take's own two-handed swing);
  "arm"   a hook sword in each hand: each blade leans `k` of the way from the fist's own facing toward its forearm's
          line, so a flung-out arm carries its blade out past the hand.

Every wrist takes the smallest turn that puts its -Z on the wanted line (the fist's roll is kept), the line is smoothed
over `smooth` frames so close hands can't make it flicker, and `mix` (a number, or [(source s, weight)] keys) fades
between the take's own wrist (0) and the held line (1), for a stretch where a hand lets go.

lib.baked has no post layer, so the copies are written by running the class file (python3 art/anim/c_blade_<class>.py)
before build.py, the way c_art_sound.py writes its derived takes. numbers() prints what takes.py can't: where the
weapon's tip is, how fast, how far the other hand is off the shaft, how near the shaft passes the body.
"""
import math

import numpy as np

import baked as B
import retarget
import rig

# class -> (butt z, tip z) on the hand's -Z line, studs (art/weapons/build_weapons.py: where each is held)
WEAPON = {"pole": (1.8, -5.2), "staff": (1.8, -4.2), "great": (0.95, -4.45), "hook": (-0.3, -4.0)}
GRIP_Y = -0.15


def name_of(src):
    return src + "_h"


def _unit(v):
    n = np.linalg.norm(v)
    return v / n if n > 1e-9 else v


def _turn(a, b):
    """The smallest rotation taking unit a onto unit b."""
    ax = np.cross(a, b)
    s, c = np.linalg.norm(ax), float(a.dot(b))
    if s < 1e-6:
        if c > 0:
            return np.eye(3)
        ax = np.cross(a, [1.0, 0, 0])
        if np.linalg.norm(ax) < 1e-3:
            ax = np.cross(a, [0, 1.0, 0])
        return rig.axang(ax, math.pi)
    return rig.axang(ax / s, math.atan2(s, c))


def _smooth(vs, n):
    if n <= 1:
        return vs
    k = np.hanning(n + 2)[1:-1]
    k /= k.sum()
    pad = n // 2
    a = np.vstack([np.repeat(vs[:1], pad, 0), vs, np.repeat(vs[-1:], pad, 0)])
    out = np.stack([np.convolve(a[:, i], k, mode="valid") for i in range(3)], 1)[:len(vs)]
    return np.array([_unit(v) for v in out])


def _weight(mix, s):
    if isinstance(mix, (int, float)):
        return float(mix)
    xs, ys = [m[0] for m in mix], [m[1] for m in mix]
    return float(np.interp(s, xs, ys))


def _lines(mode, parts, sign, near, k):
    """Per frame, {hand: wanted world direction of its -Z}."""
    out = []
    last = None
    for ps in parts:
        rh, lh = ps["RightHand"][:3, 3], ps["LeftHand"][:3, 3]
        own = {s: -ps[s + "Hand"][:3, 2] for s in ("Right", "Left")}
        fore = {s: _unit(ps[s + "Hand"][:3, 3] - ps[s + "LowerArm"][:3, 3]) for s in ("Right", "Left")}
        if mode == "two":
            d = lh - rh
            out.append({"Right": sign * _unit(d) if np.linalg.norm(d) > 0.3 else (last or own)["Right"]})
        elif mode == "hilt":
            d = rh - lh
            gap = np.linalg.norm(d)
            both = _unit(fore["Right"] + fore["Left"])
            w = min(max((gap - near) / near, 0.0), 1.0)          # 0 at `near`, 1 at twice it
            out.append({"Right": _unit(_unit(d) * w + both * (1 - w)) if gap > 1e-3 else both})
        elif mode == "arm":
            out.append({s: _unit(own[s] * (1 - k) + fore[s] * k) for s in ("Right", "Left")})
        else:
            raise ValueError(mode)
        last = out[-1]
    return out


def hold(src, mode, write=False, *, sign=1, near=0.5, k=0.6, smooth=3, mix=1.0):
    """The name of <src>_h, the take with its weapon hands' wrists turned onto the held line (see the module's doc).
    write=True writes art/anim/baked/<src>_h.json."""
    name = name_of(src)
    if not write:
        return name
    B._cache.pop(src, None)
    d = B.load(src)
    fps = d["fps"]
    frames = [{j: B.mat(v) for j, v in fr.items()} for fr in d["frames"]]
    parts = [rig.fk(T) for T in frames]
    want = _lines(mode, parts, sign, near, k)
    for hand in want[0]:
        line = _smooth(np.array([w[hand] for w in want]), smooth)
        for i, (T, ps) in enumerate(zip(frames, parts)):
            w = _weight(mix, i / fps)
            if w <= 0:
                continue
            h = ps[hand + "Hand"][:3, :3]
            own = -h[:, 2]
            aim = _unit(own * (1 - w) + line[i] * w) if w < 1 else line[i]
            new = _turn(own, aim) @ h
            j = T[hand + "Wrist"].copy()
            j[:3, :3] = ps[hand + "LowerArm"][:3, :3].T @ new
            T[hand + "Wrist"] = j
    retarget.write(name, frames, fps, {**d.get("meta", {}), "held": {"src": src, "mode": mode, "sign": sign}})
    B._cache.pop(name, None)
    return name


# ------------------------------------------------------------------ numbers

def _seg(a, b, p):
    ab = b - a
    t = float(np.clip((p - a).dot(ab) / ab.dot(ab), 0, 1))
    return float(np.linalg.norm(a + ab * t - p))


def rows(take, weapon, hand="Right"):
    """Per frame of a baked take: the tip and butt of the weapon in `hand` (HumanoidRootPart space), the tip's speed
    (studs/s), the other hand's distance off the shaft, the shaft's nearest pass to the chest, hips or head, the
    shaft's angle off the forearm, the hips' height and the chest's turn."""
    d = B.load(take)
    fps = d["fps"]
    bz, tz = WEAPON[weapon]
    other = "Left" if hand == "Right" else "Right"
    out = []
    for ps in d["parts"]:
        m = {p: B.mat(v) for p, v in ps.items()}
        h = m[hand + "Hand"]
        tip = (h @ np.array([0, GRIP_Y, tz, 1]))[:3]
        butt = (h @ np.array([0, GRIP_Y, bz, 1]))[:3]
        fore = _unit(h[:3, 3] - m[hand + "LowerArm"][:3, 3])
        out.append({"tip": tip, "butt": butt, "hand": h[:3, 3], "off": _seg(butt, tip, m[other + "Hand"][:3, 3]),
                    "body": min(_seg(butt, tip, m[p][:3, 3]) for p in ("UpperTorso", "LowerTorso", "Head")),
                    "wrist": math.degrees(math.acos(max(-1, min(1, float(fore.dot(-h[:3, 2])))))),
                    "hips": m["LowerTorso"][1, 3], "head": m["Head"][:3, 3],
                    "chest": math.degrees(math.atan2(-m["UpperTorso"][0, 2], m["UpperTorso"][2, 2])),
                    "feet": (m["LeftFoot"][1, 3], m["RightFoot"][1, 3])})
    for i, r in enumerate(out):
        r["t"] = i / fps
        r["speed"] = 0.0 if i == 0 else float(np.linalg.norm(r["tip"] - out[i - 1]["tip"]) * fps)
    ch = np.degrees(np.unwrap(np.radians([r["chest"] for r in out])))
    for r, c in zip(out, ch):
        r["chest"] = float(c)
    return out


def numbers(take, weapon, hand="Right", every=2):
    rs = rows(take, weapon, hand)
    print(f"{take} ({weapon}, {hand})   t hips |  hand x    y    z |  tip x    y     z | spd | off body wrist | chest | feet y")
    for i, r in enumerate(rs):
        if i % every:
            continue
        h, t = r["hand"], r["tip"]
        print(f"{i:3d} {r['t']:4.2f} {r['hips']:5.2f} | {h[0]:5.1f} {h[1]:4.1f} {h[2]:4.1f} | {t[0]:5.1f} {t[1]:4.1f} {t[2]:5.1f} |"
              f" {r['speed']:3.0f} | {r['off']:3.1f} {r['body']:4.1f} {r['wrist']:5.0f} | {r['chest']:5.0f} |"
              f" {r['feet'][0]:4.1f} {r['feet'][1]:4.1f}")


def summary(take, weapon, hand="Right"):
    rs = rows(take, weapon, hand)
    sp = [r["speed"] for r in rs]
    pk = [j for j in range(1, len(sp) - 1) if sp[j] > 30 and sp[j] >= sp[j - 1] and sp[j] >= sp[j + 1]]
    ch = [r["chest"] for r in rs]
    print(f"{take}: chest {min(ch):.0f}..{max(ch):.0f} hips {min(r['hips'] for r in rs):.1f}..{max(r['hips'] for r in rs):.1f}"
          f" off {np.median([r['off'] for r in rs]):.1f} body<0.6 {sum(r['body'] < 0.6 for r in rs)}/{len(rs)} |",
          " ".join(f"{rs[j]['t']:.2f}s {sp[j]:.0f} ({rs[j]['tip'][0]:.1f},{rs[j]['tip'][1]:.1f},{rs[j]['tip'][2]:.1f})"
                   for j in pk))


if __name__ == "__main__":
    import sys
    a = sys.argv[1:]
    if len(a) < 2:
        raise SystemExit("blade_hold.py <take> <pole|staff|great|hook> [Right|Left] [every]   (0 = a summary line)")
    every = int(a[3]) if len(a) > 3 else 2
    (numbers(a[0], a[1], a[2] if len(a) > 2 else "Right", every) if every
     else summary(a[0], a[1], a[2] if len(a) > 2 else "Right"))
