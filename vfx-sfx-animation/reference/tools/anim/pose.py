"""Pose solving for Elementborn's R15 clips (from Steal a Ride's art/player/clips.py, riding and bench parts
removed). Plain Python + numpy, Roblox space: y up, the character faces -Z, +X is its right, studs, the
HumanoidRootPart at the origin, the floor at rig.GROUND.

A pose is a dict of numpy vectors:
  rootP / rootR   the Root joint: translation, and tilt (pitch + = lean forward, yaw + = turn left, roll + = left)
  spin            an extra rotation about SPIN_C (flips, tumbles)
  waist / neck    tilts like rootR
  wR pR hR        right wrist target, elbow pole, fingertip direction (in the clip's hand space: "ut" =
                  UpperTorso, "root" = HumanoidRootPart). tR = a held prop's axis (blades).
  aR kR ftR       right ankle target, knee pole, foot tilt (always HRP space; pitch + = toes down). FR = a full
                  foot rotation matrix instead of ftR. Left keys end in L.
  rest / restArms 0..1: blend every joint / the arms to the identity pose.
"""
import math

import numpy as np

import rig
from rig import axang, eul, m4, tr, unit

FPS = 30
ANKLE_Y = rig.REST["RightFoot"][1, 3] + 0.106      # ankle height (HRP space) with the foot flat on the floor
REACH = 1.9                                          # hip to ankle with the knee all but straight (1.93)
STAND_Y = -rig.GROUND                                # HRP height above the floor when standing
SPIN_C = np.array([0, -0.45, 0])                     # the body's middle: the pivot of flips and tumbles


def V(*a):
    return np.array(a, dtype=float)


def mir(v):
    """Mirror a point or direction to the other side (x -> -x)."""
    return np.array([-v[0], v[1], v[2]], dtype=float)


def mir_tilt(e):
    """Mirror a tilt (pitch, yaw, roll): yaw and roll flip."""
    return np.array([e[0], -e[1], -e[2]], dtype=float)


def smooth(x):
    x = min(1.0, max(0.0, x))
    return x * x * (3 - 2 * x)


def ease_out(x):
    x = min(1.0, max(0.0, x))
    return 1 - (1 - x) ** 3


def ease_in(x):
    x = min(1.0, max(0.0, x))
    return x ** 3


def interp(keys, t, loop=None):
    """Cubic Hermite through (time, pose[, mode]) keys with finite-difference tangents.
    mode 'hold' = zero tangent (the pose settles into and out of the key), 'linear' = straight to the next key.
    loop = the period (the first and last keys are the same pose)."""
    n = len(keys)
    if loop:
        t = t % loop
    if t <= keys[0][0]:
        return {k: v.copy() for k, v in keys[0][1].items()}
    if t >= keys[-1][0]:
        return {k: v.copy() for k, v in keys[-1][1].items()}
    i = max(j for j in range(n - 1) if keys[j][0] <= t)
    t0, p0 = keys[i][0], keys[i][1]
    t1, p1 = keys[i + 1][0], keys[i + 1][1]
    s = (t - t0) / (t1 - t0)
    mode = keys[i][2] if len(keys[i]) > 2 else None
    if mode == "linear":
        return {k: p0[k] + (p1[k] - p0[k]) * s for k in p0}
    if mode == "snap":
        # fast in, a soft landing: the strike (most of the distance in the first half)
        k = ease_out(s)
        return {k2: p0[k2] + (p1[k2] - p0[k2]) * k for k2 in p0}
    if mode == "windup":
        # slow start, then a quicker finish into the key: the anticipation
        k = smooth(s) ** 1.3
        return {k2: p0[k2] + (p1[k2] - p0[k2]) * k for k2 in p0}

    def tangent(j):
        if len(keys[j]) > 2 and keys[j][2] == "hold":
            return None
        if loop and (j == 0 or j == n - 1):
            return keys[n - 2][1], keys[1][1], keys[1][0] + loop - keys[n - 2][0]
        if j == 0 or j == n - 1:
            return None
        return keys[j - 1][1], keys[j + 1][1], keys[j + 1][0] - keys[j - 1][0]

    h = t1 - t0
    h00, h10, h01, h11 = 2 * s ** 3 - 3 * s ** 2 + 1, s ** 3 - 2 * s ** 2 + s, -2 * s ** 3 + 3 * s ** 2, s ** 3 - s ** 2
    ta, tb = tangent(i), tangent(i + 1)
    out = {}
    for k in p0:
        m0 = (ta[1][k] - ta[0][k]) / ta[2] * h if ta else 0
        m1 = (tb[1][k] - tb[0][k]) / tb[2] * h if tb else 0
        out[k] = h00 * p0[k] + h10 * m0 + h01 * p1[k] + h11 * m1
    return out


def curve(keys, t, loop=None):
    """interp() for (time, value[, mode]) keys of plain numbers or vectors."""
    k2 = [(k[0], {"v": np.atleast_1d(np.asarray(k[1], float))}) + tuple(k[2:]) for k in keys]
    v = interp(k2, t, loop)["v"]
    return float(v[0]) if v.size == 1 else v


def tilt(e):
    """Pose eul for parts that point up or forward (torso, head, feet): + pitch = lean forward / nod / toes
    down."""
    return eul(-e[0], e[1], e[2])


# ------------------------------------------------------------------ building poses

ARM_KEYS = ("wR", "pR", "hR", "wL", "pL", "hL")
LEG_KEYS = ("aR", "kR", "ftR", "aL", "kL", "ftL")


def pose(**k):
    d = {"rootP": V(0, 0, 0), "rootR": V(0, 0, 0), "spin": V(0, 0, 0), "waist": V(0, 0, 0), "neck": V(0, 0, 0),
         "rest": V(0), "restArms": V(0)}
    d.update({"aR": V(0.5, ANKLE_Y, 0), "kR": V(0.15, 0, -1), "ftR": V(0, 0, 0),
              "aL": V(-0.5, ANKLE_Y, 0), "kL": V(-0.15, 0, -1), "ftL": V(0, 0, 0)})
    d.update({"wR": V(1.4721, -0.9833, 0.0), "pR": V(0.15, 0, 1), "hR": V(0, -1, 0),
              "wL": V(-1.4721, -0.9833, 0.0), "pL": V(-0.15, 0, 1), "hL": V(0, -1, 0)})
    for a, v in k.items():
        d[a] = v if isinstance(v, np.ndarray) else V(*v)
    return d


def with_(base, **k):
    d = {a: v.copy() for a, v in base.items()}
    for a, v in k.items():
        d[a] = v if isinstance(v, np.ndarray) else V(*v)
    return d


def mirror_pose(d):
    """The same pose done with the other side (left-handed version)."""
    out = {}
    for k, v in d.items():
        if k in ("rootP", "rootR", "spin", "waist", "neck"):
            out[k] = mir(v) if k == "rootP" else mir_tilt(v)
        elif k in ("rest", "restArms"):
            out[k] = v.copy()
        elif len(k) == 2 and k[1] in "RL":
            other = k[0] + ("L" if k[1] == "R" else "R")
            if k[0] == "f" or k.startswith("ft"):
                continue
            out[other] = mir(v)
        elif k in ("ftR", "ftL"):
            pass
        else:
            out[k] = v.copy()
    out["ftR"], out["ftL"] = mir_tilt(d["ftL"]), mir_tilt(d["ftR"])
    for k in ("tR", "tL"):
        if k in d:
            out["t" + ("L" if k[1] == "R" else "R")] = mir(d[k])
    return out


def blend(a, b, k):
    return {key: a[key] + (b[key] - a[key]) * k for key in a}


def root_T(d):
    T = tr(d["rootP"]) @ m4(tilt(d["rootR"]))
    if np.any(d["spin"] != 0):
        a0 = np.asarray(rig.JOINT["Root"][3], float)
        M = tr(SPIN_C) @ m4(tilt(d["spin"])) @ tr(-SPIN_C)
        T = tr(-a0) @ M @ tr(a0) @ T
    return T


# ------------------------------------------------------------------ solving

def minrot(a, b):
    a, b = unit(a), unit(b)
    c = np.cross(a, b)
    s = np.linalg.norm(c)
    if s < 1e-9:
        return np.eye(3)
    return axang(c, math.atan2(s, a.dot(b)))


LAST_MISS = {}
SWIVEL = [math.radians(a) for a in range(-120, 121, 10)]
_swivel = {}


def box_pts(m, size, n=3):
    s = np.asarray(size) / 2
    g = np.linspace(-1, 1, n)
    pts = [(a, b, c) for a in g for b in g for c in g if abs(a) == 1 or abs(b) == 1 or abs(c) == 1]
    loc = np.array(pts) * s
    return (m[:3, :3] @ loc.T).T + m[:3, 3]


def depth_box(pts, m, size):
    loc = (pts - m[:3, 3]) @ m[:3, :3]
    pen = np.asarray(size) / 2 - np.abs(loc)
    inside = (pen > 0).all(axis=1)
    return float(pen[inside].min(axis=1).max()) if inside.any() else 0.0


def _arm_cost(w, parts):
    hs = np.asarray(rig.SIZES["Head"]) + 0.08
    c = 0.0
    for p, m in parts.items():
        pts = box_pts(m, rig.SIZES[p])
        c += 3 * depth_box(pts, w["Head"], hs)
        if not p.endswith("UpperArm"):
            c += depth_box(pts, w["UpperTorso"], rig.SIZES["UpperTorso"]) + depth_box(pts, w["LowerTorso"], rig.SIZES["LowerTorso"])
    return c


def swivel_arm(T, side, tag):
    """Turn the solved arm about its shoulder-to-wrist line (the hand stays on its target) to the angle that
    keeps the blocky arm out of the head and torso, preferring last frame's angle."""
    sh = side + "Shoulder"
    _, par, up_p, a0, a1 = rig.JOINT[sh]
    w = rig.fk(T)
    J = w["UpperTorso"] @ rig.tr(a0)
    P = J[:3, 3]
    W = rig.point(w, side + "LowerArm", rig.JOINT[side + "Wrist"][3])
    axis = unit(W - P)
    axl = J[:3, :3].T @ axis
    prev = _swivel.get(tag, 0.0)
    best = None
    for phi in SWIVEL:
        T1 = m4(axang(axl, phi)) @ T[sh]
        Tt = dict(T)
        Tt[sh] = T1
        ww = rig.fk(Tt)
        parts = {side + "UpperArm": ww[side + "UpperArm"], side + "LowerArm": ww[side + "LowerArm"],
                 side + "Hand": ww[side + "Hand"]}
        c = _arm_cost(ww, parts) + 0.1 * abs(phi - prev) + 0.01 * abs(phi)
        if best is None or c < best[0] - 1e-9:
            best = (c, phi, T1)
    _swivel[tag] = best[1]
    T[sh] = best[2]
    return T


def solve(d, tag, hands="ut", with_legs=True, toes=True):
    """Joint Transforms for a pose: Root/Waist/Neck from the tilts, arms and legs by IK. Returns (T, parts,
    worst IK miss)."""
    LAST_MISS.clear()
    T = {}
    T["Root"] = root_T(d) if with_legs else np.eye(4)
    T["Waist"] = m4(tilt(d["waist"]))
    T["Neck"] = m4(tilt(d["neck"]))
    w = rig.fk(T)
    ut = w["UpperTorso"]
    F = ut if hands == "ut" else np.eye(4)
    miss = 0.0
    for s, side in (("R", "Right"), ("L", "Left")):
        target = (F @ np.append(d["w" + s], 1))[:3]
        pole = F[:3, :3] @ d["p" + s]
        t1, t2, up, lo, m = rig.limb_ik(ut, side + "Arm", target, pole, key=tag + s + "arm")
        miss = max(miss, m)
        LAST_MISS[side + "Arm"] = m
        T[side + "Shoulder"], T[side + "Elbow"] = t1, t2
        T[side + "Wrist"] = np.eye(4)
        swivel_arm(T, side, tag + s + "sw")
        want = F[:3, :3] @ unit(d["h" + s])
        fw = rig.fk(T)
        fore = fw[side + "LowerArm"][:3, :3]
        if "b" + s in d:
            # a held blade (grip mode, 2026-11-04): the blade points from the wrist at its tip target b, and the fist
            # turns square to it with the knuckles following the forearm. Aiming the fingers along the blade instead
            # left its roll undefined, and the blade flipped up to 146 degrees between frames.
            wrist = rig.point(fw, side + "LowerArm", rig.JOINT[side + "Wrist"][3])
            tw = unit((F @ np.append(d["b" + s], 1))[:3] - wrist)
            fd = fore @ V(0, -1, 0)
            perp = fd - tw * fd.dot(tw)
            if np.linalg.norm(perp) < 0.2:      # blade along the forearm: fall back on the authored fingers
                perp = want - tw * want.dot(tw)
            hand = minrot(fd, unit(perp)) @ fore
            cur = hand @ V(0, 0, -1)
            ang = math.atan2(np.cross(cur, tw).dot(unit(perp)), cur.dot(tw))
            hand = axang(unit(perp), ang) @ hand
        else:
            hand = minrot(fore @ V(0, -1, 0), want) @ fore
        if "t" + s in d and "b" + s not in d:
            # a held prop's axis: turn the hand about its fingertip line so its -Z (the thumb side, where a
            # fist's handle comes out) points along t as near as it can
            tip = hand @ V(0, -1, 0)
            tw = F[:3, :3] @ unit(d["t" + s])
            tw = tw - tip * tw.dot(tip)
            if np.linalg.norm(tw) > 1e-6:
                cur = hand @ V(0, 0, -1)
                ang = math.atan2(np.cross(cur, unit(tw)).dot(tip), cur.dot(unit(tw)))
                hand = axang(tip, ang) @ hand
        T[side + "Wrist"] = m4(fore.T @ hand)
    if with_legs:
        w = rig.fk(T)
        lt = w["LowerTorso"]
        for s, side in (("R", "Right"), ("L", "Left")):
            a = d["a" + s].copy()
            foot = d["F" + s] if "F" + s in d else tilt(d["ft" + s])
            if toes and "F" + s not in d:
                # up on the toes when the hips rise past the legs' reach (the heel lifts, the toes stay down)
                hip = (lt @ tr(rig.JOINT[side + "Hip"][3]))[:3, 3]
                if np.linalg.norm(a - hip) > REACH and a[1] < ANKLE_Y + 0.3:
                    h2 = REACH ** 2 - (a[0] - hip[0]) ** 2 - (a[2] - hip[2]) ** 2
                    rise = (hip[1] - math.sqrt(max(h2, 0.0))) - a[1] if h2 > 0 else hip[1] - a[1]
                    a[1] += rise
                    foot = foot @ rig.rx(-math.degrees(math.asin(min(1.0, rise / 0.55))))
            t1, t2, up, lo, m = rig.limb_ik(lt, side + "Leg", a, d["k" + s], key=tag + s + "leg")
            miss = max(miss, m)
            LAST_MISS[side + "Leg"] = m
            T[side + "Hip"], T[side + "Knee"] = t1, t2
            T[side + "Ankle"] = m4(lo[:3, :3].T @ foot)
    k = float(d["rest"][0])
    ka = max(k, float(d["restArms"][0]))
    for j in T:
        kk = ka if ("Shoulder" in j or "Elbow" in j or "Wrist" in j) else k
        if kk > 0:
            T[j] = rig.cf_lerp(T[j], np.eye(4), kk)
    return T, rig.fk(T), miss


def reset():
    rig.reset_ik()
    _swivel.clear()
