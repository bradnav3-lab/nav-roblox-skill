"""The R15 player rig, its forward kinematics and limb IK, in Roblox space (y up, the character faces -Z,
+X is its right, studs). Plain Python + numpy: runs in Blender and in python3.

Rig data: the default R15 avatar (Players:CreateHumanoidModelFromDescription, 2026-10-26). Its joints are
AnimationConstraints whose attachments have no rotation, so a joint's Transform (= the Pose CFrame in a
KeyframeSequence) is a rotation in the parent part's axes about the joint:
    child = parent * A0 * Transform * A1:Inverse()
"""
import math

import numpy as np

SIZES = {
    "HumanoidRootPart": (2, 2, 1),
    "LowerTorso": (1.9914, 0.4007, 1.0040), "UpperTorso": (1.9432, 1.6980, 1.0040), "Head": (1.1590, 1.1820, 1.1606),
    "LeftUpperArm": (1.0011, 1.2416, 1.0019), "LeftLowerArm": (1.0011, 1.1175, 1.0019), "LeftHand": (0.9843, 0.3158, 1.0283),
    "RightUpperArm": (1.0011, 1.2416, 1.0019), "RightLowerArm": (1.0011, 1.1175, 1.0019), "RightHand": (0.9843, 0.3158, 1.0283),
    "LeftUpperLeg": (0.9928, 1.3629, 0.9727), "LeftLowerLeg": (0.9928, 1.3007, 0.9728), "LeftFoot": (1.0089, 0.3120, 1.0011),
    "RightUpperLeg": (0.9928, 1.3629, 0.9727), "RightLowerLeg": (0.9928, 1.3007, 0.9728), "RightFoot": (1.0089, 0.3120, 1.0011),
}
# (joint, parent part, child part, A0 on the parent, A1 on the child), parents before children
JOINTS = [
    ("Root", "HumanoidRootPart", "LowerTorso", (0, -1, 0), (0, -0.2, 0)),
    ("Waist", "LowerTorso", "UpperTorso", (0, 0.2, 0), (0, -0.849, 0)),
    ("Neck", "UpperTorso", "Head", (0, 0.849, 0), (0, -0.5758, 0)),
    ("LeftShoulder", "UpperTorso", "LeftUpperArm", (-0.9716, 0.5975, 0), (0.5005, 0.4189, 0)),
    ("LeftElbow", "LeftUpperArm", "LeftLowerArm", (0, -0.3549, 0), (0, 0.2748, 0)),
    ("LeftWrist", "LeftLowerArm", "LeftHand", (0, -0.5322, 0), (0, 0.1316, 0)),
    ("RightShoulder", "UpperTorso", "RightUpperArm", (0.9716, 0.5975, 0), (-0.5005, 0.4189, 0)),
    ("RightElbow", "RightUpperArm", "RightLowerArm", (0, -0.355, 0), (0, 0.2747, 0)),
    ("RightWrist", "RightLowerArm", "RightHand", (0, -0.5322, 0), (0, 0.1316, 0)),
    ("LeftHip", "LowerTorso", "LeftUpperLeg", (-0.5, -0.2, 0), (0, 0.4714, 0)),
    ("LeftKnee", "LeftUpperLeg", "LeftLowerLeg", (0, -0.4493, 0), (0, 0.4132, 0)),
    ("LeftAnkle", "LeftLowerLeg", "LeftFoot", (0, -0.5965, 0), (0, 0.106, 0)),
    ("RightHip", "LowerTorso", "RightUpperLeg", (0.5, -0.2, 0), (0, 0.4714, 0)),
    ("RightKnee", "RightUpperLeg", "RightLowerLeg", (0, -0.4492, 0), (0, 0.4134, 0)),
    ("RightAnkle", "RightLowerLeg", "RightFoot", (0, -0.5965, 0), (0, 0.106, 0)),
]
JOINT = {j[0]: j for j in JOINTS}
CHILD_JOINT = {j[2]: j[0] for j in JOINTS}
PARENT = {j[2]: j[1] for j in JOINTS}
HIP_HEIGHT = 2.1924
GROUND = -(1 + HIP_HEIGHT)   # the floor, in HumanoidRootPart space
I4 = np.eye(4)


# ------------------------------------------------------------------ matrices

def tr(p):
    m = np.eye(4)
    m[:3, 3] = p
    return m


def m4(r, p=(0, 0, 0)):
    m = np.eye(4)
    m[:3, :3] = r
    m[:3, 3] = p
    return m


def axang(axis, a):
    """Rotation by a radians about axis (right-hand rule, like Roblox)."""
    x, y, z = np.asarray(axis, float) / np.linalg.norm(axis)
    c, s, C = math.cos(a), math.sin(a), 1 - math.cos(a)
    return np.array([[c + x * x * C, x * y * C - z * s, x * z * C + y * s],
                     [y * x * C + z * s, c + y * y * C, y * z * C - x * s],
                     [z * x * C - y * s, z * y * C + x * s, c + z * z * C]])


def rx(d): return axang((1, 0, 0), math.radians(d))
def ry(d): return axang((0, 1, 0), math.radians(d))
def rz(d): return axang((0, 0, 1), math.radians(d))


def eul(pitch=0.0, yaw=0.0, roll=0.0):
    """Degrees: yaw about Y, then pitch about X (+ = nose down / a hanging limb swings forward), then roll
    about Z (+ = top toward -X, the character's left)."""
    return ry(yaw) @ rx(pitch) @ rz(roll)


def rotvec(v):
    a = float(np.linalg.norm(v))
    return np.eye(3) if a < 1e-12 else axang(v, a)


def frame(down=None, fwd=None, up=None):
    """A rotation from wanted axes: `down` = where its -Y points, `fwd` = where its -Z points (made
    perpendicular). Or `up` (+Y) with `fwd`."""
    y = -np.asarray(down, float) if down is not None else np.asarray(up, float)
    y = y / np.linalg.norm(y)
    z = -np.asarray(fwd, float)
    z = z - y * z.dot(y)
    z /= np.linalg.norm(z)
    x = np.cross(y, z)
    return np.column_stack([x, y, z])


def unit(v):
    v = np.asarray(v, float)
    return v / np.linalg.norm(v)


def quat(r):
    """3x3 -> (w, x, y, z)."""
    t = np.trace(r)
    if t > 0:
        s = math.sqrt(t + 1) * 2
        q = [0.25 * s, (r[2, 1] - r[1, 2]) / s, (r[0, 2] - r[2, 0]) / s, (r[1, 0] - r[0, 1]) / s]
    elif r[0, 0] > r[1, 1] and r[0, 0] > r[2, 2]:
        s = math.sqrt(1 + r[0, 0] - r[1, 1] - r[2, 2]) * 2
        q = [(r[2, 1] - r[1, 2]) / s, 0.25 * s, (r[0, 1] + r[1, 0]) / s, (r[0, 2] + r[2, 0]) / s]
    elif r[1, 1] > r[2, 2]:
        s = math.sqrt(1 + r[1, 1] - r[0, 0] - r[2, 2]) * 2
        q = [(r[0, 2] - r[2, 0]) / s, (r[0, 1] + r[1, 0]) / s, 0.25 * s, (r[1, 2] + r[2, 1]) / s]
    else:
        s = math.sqrt(1 + r[2, 2] - r[0, 0] - r[1, 1]) * 2
        q = [(r[1, 0] - r[0, 1]) / s, (r[0, 2] + r[2, 0]) / s, (r[1, 2] + r[2, 1]) / s, 0.25 * s]
    q = np.array(q)
    return q / np.linalg.norm(q)


def qmat(q):
    w, x, y, z = q / np.linalg.norm(q)
    return np.array([[1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)],
                     [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)],
                     [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]])


def slerp(r0, r1, k):
    q0, q1 = quat(r0), quat(r1)
    if q0.dot(q1) < 0:
        q1 = -q1
    d = min(1.0, q0.dot(q1))
    if d > 0.9995:
        return qmat(q0 + (q1 - q0) * k)
    a = math.acos(d)
    return qmat((math.sin((1 - k) * a) * q0 + math.sin(k * a) * q1) / math.sin(a))


def cf_lerp(a, b, k):
    return m4(slerp(a[:3, :3], b[:3, :3], k), a[:3, 3] + (b[:3, 3] - a[:3, 3]) * k)


def inv(m):
    r = m[:3, :3].T
    return m4(r, -r @ m[:3, 3])


# ------------------------------------------------------------------ forward kinematics

def fk(T):
    """T: {joint: 4x4 Transform} (missing = identity) -> {part: world 4x4}, HumanoidRootPart at the origin."""
    w = {"HumanoidRootPart": I4}
    for name, p, c, a0, a1 in JOINTS:
        w[c] = w[p] @ tr(a0) @ T.get(name, I4) @ tr(-np.asarray(a1, float))
    return w


REST = fk({})


def point(parts, part, local):
    return (parts[part] @ np.append(np.asarray(local, float), 1))[:3]


# ------------------------------------------------------------------ limb IK

LIMBS = {   # (upper joint, hinge joint, end joint, hinge limits)
    "LeftArm": ("LeftShoulder", "LeftElbow", "LeftWrist", (0.03, 2.6)),
    "RightArm": ("RightShoulder", "RightElbow", "RightWrist", (0.03, 2.6)),
    "LeftLeg": ("LeftHip", "LeftKnee", "LeftAnkle", (-2.6, -0.03)),
    "RightLeg": ("RightHip", "RightKnee", "RightAnkle", (-2.6, -0.03)),
}
_last = {}


def _limb(parent_w, limb, x):
    j1, j2, j3, _ = LIMBS[limb]
    _, _, _, a01, a11 = JOINT[j1]
    _, _, _, a02, a12 = JOINT[j2]
    a03 = JOINT[j3][3]
    t1 = m4(rotvec(x[:3]))
    t2 = m4(rx(math.degrees(x[3])))
    up = parent_w @ tr(a01) @ t1 @ tr(-np.asarray(a11, float))
    lo = up @ tr(a02) @ t2 @ tr(-np.asarray(a12, float))
    # the limb's own axis at the joint: R15 shoulders sit on the arm box's top-inner corner, so measuring the
    # elbow's bend direction from the joint itself would make the IK twist straight arms to aim that offset
    root = (up @ np.array([0, a11[1], 0, 1.0]))[:3]
    mid = (up @ tr(a02))[:3, 3]
    end = (lo @ tr(a03))[:3, 3]
    return t1, t2, up, lo, root, mid, end


REG = 0.04   # a weak pull toward the least rotation from rest: R15 shoulders/hips sit off the limb's axis, so
             # the IK's free twist would otherwise swing the arm box around (into the torso) at random


def _resid(parent_w, limb, x, target, pole, wp):
    *_, root, mid, end = _limb(parent_w, limb, x)
    r = list(end - target) + list(REG * np.asarray(x[:3]))
    u = target - root
    n = np.linalg.norm(u)
    u = u / n if n > 1e-9 else np.array([0, -1.0, 0])
    e = mid - root
    e = e - u * e.dot(u)
    p = np.asarray(pole, float) - u * np.dot(pole, u)
    ne, np_ = np.linalg.norm(e), np.linalg.norm(p)
    if ne > 1e-6 and np_ > 1e-6:
        r += list(wp * (e / ne - p / np_))
    else:
        r += [0, 0, 0]
    return np.array(r)


def _lm(parent_w, limb, x0, target, pole, wp, prev=None, wc=0.0, iters=60):
    """Levenberg-Marquardt on _resid (+ a pull of weight wc toward `prev`). Returns (x, cost)."""
    lo_lim, hi_lim = LIMBS[limb][3]

    def res(x):
        r = _resid(parent_w, limb, x, target, pole, wp)
        return np.concatenate([r, wc * (x - prev)]) if prev is not None and wc > 0 else r
    x = np.array(x0, float)
    lam = 1e-2
    r = res(x)
    c = r.dot(r)
    for _ in range(iters):
        J = np.zeros((len(r), 4))
        for i in range(4):
            d = np.zeros(4)
            d[i] = 1e-5
            J[:, i] = (res(x + d) - res(x - d)) / 2e-5
        A = J.T @ J
        g = J.T @ r
        step = -np.linalg.solve(A + lam * np.diag(np.diag(A) + 1e-9), g)
        xn = x + step
        xn[3] = min(hi_lim, max(lo_lim, xn[3]))
        rn = res(xn)
        cn = rn.dot(rn)
        if cn < c:
            done = c - cn < 1e-11
            x, r, c = xn, rn, cn
            lam = max(1e-6, lam * 0.3)
            if c < 1e-12 or done:
                break
        else:
            lam *= 10
            if lam > 1e8:
                break
    return x, c


def limb_ik(parent_w, limb, target, pole, key=None, wp=0.35):
    """Shoulder/hip (3 dof) + elbow/knee hinge (1 dof) reaching the wrist/ankle joint to `target` (world),
    the elbow/knee toward `pole` (a world direction). Cold: Levenberg-Marquardt from many seeds, best kept.
    Warm (the last solution of `key`): first held near that solution (no jumping to another branch of the
    limb's solutions between frames), then polished without the hold. Returns (T_upper, T_hinge, upper world,
    lower world, miss)."""
    lo_lim, hi_lim = LIMBS[limb][3]
    target = np.asarray(target, float)
    warm = None
    if key and key in _last:
        prev = _last[key]
        x, _ = _lm(parent_w, limb, prev, target, pole, wp, prev=prev, wc=0.2)
        x, _ = _lm(parent_w, limb, x, target, pole, wp, iters=12)
        warm = x
        *_, e = _limb(parent_w, limb, x)
        if np.linalg.norm(e - target) < 0.03:
            _last[key] = x
            t1, t2, up, lo, root, mid, end = _limb(parent_w, limb, x)
            return t1, t2, up, lo, float(np.linalg.norm(end - target))
    if True:   # cold (or the warm branch can't reach): many seeds, best kept
        best = None
        for a in (0.4, 1.2, 2.0):
            for v in ((0, 0, 0), (0.6, 0, 0), (-0.6, 0, 0), (0, 0, 0.6), (0, 0, -0.6), (1.6, 0, 0), (0, 0, 1.6), (0, 0, -1.6)):
                x, c = _lm(parent_w, limb, np.array([*v, a if hi_lim > 0 else -a]), target, pole, wp)
                if best is None or c < best[1]:
                    best = (x, c)
        x = best[0]
        if warm is not None:
            *_, e1 = _limb(parent_w, limb, warm)
            *_, e2 = _limb(parent_w, limb, x)
            if np.linalg.norm(e1 - target) <= np.linalg.norm(e2 - target) + 0.01:
                x = warm
    *_, e = _limb(parent_w, limb, x)
    if np.linalg.norm(e - target) > 0.02:
        # the pole is a preference and the target is not: where they fight, reach the target and let the
        # elbow/knee give way
        x2, _ = _lm(parent_w, limb, x, target, pole, 0.02, iters=30)
        *_, e2 = _limb(parent_w, limb, x2)
        if np.linalg.norm(e2 - target) < np.linalg.norm(e - target):
            x = x2
    if key:
        _last[key] = x
    t1, t2, up, lo, root, mid, end = _limb(parent_w, limb, x)
    return t1, t2, up, lo, float(np.linalg.norm(end - target))


def reset_ik():
    _last.clear()
