"""AI-made motion onto the R15 rig. A Kimodo motion on the SOMA skeleton (art/anim/gen/<name>/<take>.npz, made by
art/anim/gen.py on the Modal GPU) becomes a baked clip (art/anim/baked/<name>.json): the same per-joint samples
baked.py pulls from the owner's hand-made clips, so lib.baked cuts and retimes it and build, sketch, review and upload
treat it like any other clip.

  python3 art/anim/retarget.py <motion.npz> <name> [--travel] [--lock-turn] [--loop MIN MAX]

How it maps:
- Kimodo is y up, facing +Z, in metres; Roblox is y up, facing -Z, in studs. Every position and rotation turns a
  half turn about Y.
- Both skeletons rest in a T-pose (Kimodo's zero pose; the R15 rest with the arms raised to the sides). Each R15
  part takes the global rotation of one SOMA joint relative to that shared T-pose: hips, chest, head, the arm and
  leg bones, the hands and feet. Twist, lean and style come through as made.
- Proportions differ (R15 hips are twice as wide, its arms long and blocky), so positions are scaled by leg length
  and each leg is solved by IK onto the source's hip-to-ankle line, knee toward the source knee. While a heel is
  down (Kimodo's foot contacts) its ankle is held where it landed, so planted feet don't slide.
- In place by default: the hips' smoothed path is taken off, leaving the bob and sway (bible Section 16: no root
  motion; the Humanoid moves the character). --travel keeps the path (for looking at it, never for the game).
- --lock-turn takes the slow turn off as well (a walk that drifts round); spins and sharp turns stay.
- --loop MIN MAX cuts the best seamless loop between MIN and MAX seconds and blends its seam.
"""
import json
import math
import os
import sys

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import rig  # noqa: E402

OUT = os.path.join(HERE, "baked")

SOMA30 = ["Hips", "Spine1", "Spine2", "Chest", "Neck1", "Neck2", "Head", "Jaw", "LeftEye", "RightEye",
          "LeftShoulder", "LeftArm", "LeftForeArm", "LeftHand", "LeftHandThumbEnd", "LeftHandMiddleEnd",
          "RightShoulder", "RightArm", "RightForeArm", "RightHand", "RightHandThumbEnd", "RightHandMiddleEnd",
          "LeftLeg", "LeftShin", "LeftFoot", "LeftToeBase", "RightLeg", "RightShin", "RightFoot", "RightToeBase"]
_FINGERS = ["Thumb1", "Thumb2", "Thumb3", "ThumbEnd"] + [f"{f}{k}" for f in ("Index", "Middle", "Ring", "Pinky")
                                                         for k in ("1", "2", "3", "4", "End")]
SOMA77 = (["Hips", "Spine1", "Spine2", "Chest", "Neck1", "Neck2", "Head", "HeadEnd", "Jaw", "LeftEye", "RightEye"]
          + [p for s in ("Left", "Right") for p in [f"{s}Shoulder", f"{s}Arm", f"{s}ForeArm", f"{s}Hand"]
             + [f"{s}Hand{f}" for f in _FINGERS]]
          + [f"{s}{p}" for s in ("Left", "Right") for p in ("Leg", "Shin", "Foot", "ToeBase", "ToeEnd")])
assert len(SOMA77) == 77

M = np.diag([-1.0, 1.0, -1.0])   # Kimodo -> Roblox: a half turn about Y
I3 = np.eye(3)
ARM_L, ARM_R = rig.rz(-90), rig.rz(90)   # the R15 arms raised to the T-pose (left to -X, right to +X), palms down
# Kimodo holds a level gaze with the head about 8 degrees back from SOMA's rest (its plain walks average -7 to -9;
# its two neck bones lean forward to make up for it). R15's neck is part of the chest, so the head copies the
# skull's turn nose-down by that much: level eyes stay level, a "confident" chin-up still shows (2026-11-04).
HEAD_LEVEL = rig.rx(-8)   # about +X with the face to -Z: negative tips the nose down
# R15 part <- (SOMA joint, the part's orientation in the shared T-pose)
DRIVE = {
    "LowerTorso": ("Hips", I3), "UpperTorso": ("Chest", I3), "Head": ("Head", HEAD_LEVEL),
    "LeftUpperArm": ("LeftArm", ARM_L), "LeftLowerArm": ("LeftForeArm", ARM_L), "LeftHand": ("LeftHand", ARM_L),
    "RightUpperArm": ("RightArm", ARM_R), "RightLowerArm": ("RightForeArm", ARM_R), "RightHand": ("RightHand", ARM_R),
    "LeftUpperLeg": ("LeftLeg", I3), "LeftLowerLeg": ("LeftShin", I3), "LeftFoot": ("LeftFoot", I3),
    "RightUpperLeg": ("RightLeg", I3), "RightLowerLeg": ("RightShin", I3), "RightFoot": ("RightFoot", I3),
}
# side -> (SOMA hip, knee, ankle joints; the R15 IK limb, foot part, and hip, knee, ankle joints)
LEGS = {s: (f"{n}Leg", f"{n}Shin", f"{n}Foot", f"{n}Leg", f"{n}Foot", f"{n}Hip", f"{n}Knee", f"{n}Ankle")
        for s, n in (("L", "Left"), ("R", "Right"))}
HEEL = {"L": 0, "R": 2}   # foot_contacts columns: left heel, left toe, right heel, right toe


# SOMA joint -> the SMPL-H joint that carries the same bone (Surge takes)
SMPLH = {"Hips": "Pelvis", "Chest": "Spine3", "Head": "Head",
         "LeftArm": "L_Shoulder", "LeftForeArm": "L_Elbow", "LeftHand": "L_Wrist",
         "RightArm": "R_Shoulder", "RightForeArm": "R_Elbow", "RightHand": "R_Wrist",
         "LeftLeg": "L_Hip", "LeftShin": "L_Knee", "LeftFoot": "L_Ankle",
         "RightLeg": "R_Hip", "RightShin": "R_Knee", "RightFoot": "R_Ankle"}
HAND_CLEAR = 0.25   # a Surge hand's centre stays this far above the floor (studs): R15 arms are long for the body
ARMS = {"L": ("LeftShoulder", "LeftUpperArm", "LeftLowerArm", "LeftHand", "LeftElbow", "LeftWrist"),
        "R": ("RightShoulder", "RightUpperArm", "RightLowerArm", "RightHand", "RightElbow", "RightWrist")}


def _joint_world(parts, joint):
    """A joint's pivot (world, HRP space) on its parent part."""
    _, parent, _, a0, _ = rig.JOINT[joint]
    return rig.point(parts, parent, a0)


def _lowest(m, part):
    """The lowest corner of a part's box (world y)."""
    s = np.asarray(rig.SIZES[part]) / 2
    return min((m @ np.array([x * s[0], y * s[1], z * s[2], 1.0]))[1] for x in (-1, 1) for y in (-1, 1) for z in (-1, 1))


NECK_MAX = 60.0   # degrees between the head and the chest (a real neck tilts about 45 and turns about 80)
STANCE = 0.5   # the least sideways distance of each ankle from the pelvis's centre line (studs): under its hip
lower_of = {"L": "LeftLowerLeg", "R": "RightLowerLeg"}
R15_LEG = (np.linalg.norm(_joint_world(rig.REST, "LeftHip") - _joint_world(rig.REST, "LeftKnee"))
           + np.linalg.norm(_joint_world(rig.REST, "LeftKnee") - _joint_world(rig.REST, "LeftAnkle")))
R15_ANKLE_Y = _joint_world(rig.REST, "LeftAnkle")[1]
LT_REST = rig.REST["LowerTorso"][:3, 3]


def load(path):
    d = np.load(path, allow_pickle=False)
    P = d["posed_joints"].astype(float)
    G = d["global_rot_mats"].astype(float)
    names = [str(n) for n in d["joint_names"]] if "joint_names" in d.files else {30: SOMA30, 77: SOMA77}[P.shape[1]]
    fps = float(d["fps"]) if "fps" in d.files else 30.0
    contacts = d["foot_contacts"].astype(bool) if "foot_contacts" in d.files else None
    if contacts is not None and contacts.shape[1] == 6:   # somaskel77: [L heel, L toe, L toe end, R heel, R toe, R toe end]
        contacts = contacts[:, [0, 1, 3, 4]]
    meta = json.loads(str(d["meta"])) if "meta" in d.files else {}
    J = {n: i for i, n in enumerate(names)}
    if "Pelvis" in J and "Hips" not in J:
        # (2026-12-04, put back: the recovered copy only knew SOMA) Surge's takes are on HY-Motion's 52-joint SMPL-H
        # skeleton (tools/hymotion_gpu.py): the same T-pose rest, y up, facing +Z, in metres. Each SOMA joint the
        # mapping reads is the SMPL-H joint that carries the same bone.
        meta.setdefault("skeleton", "smplh")
        for soma, smpl in SMPLH.items():
            J[soma] = J[smpl]
    return J, P, G, fps, contacts, meta


def _smooth(x, n):
    """Moving average over n frames along axis 0, edges held."""
    if n <= 1:
        return x.copy()
    pad = n // 2
    xp = np.concatenate([np.repeat(x[:1], pad, 0), x, np.repeat(x[-1:], pad, 0)], 0)
    k = np.ones(n) / n
    return np.stack([np.convolve(xp[:, i], k, mode="valid")[:len(x)] for i in range(x.shape[1])], 1)


def _ss(k):
    k = min(max(k, 0.0), 1.0)
    return k * k * (3 - 2 * k)


def retarget(path, travel=False, lock_turn=False):
    """-> (fps, [ {joint: 4x4 Transform} per frame ], meta)"""
    J, P, G, fps, contacts, meta = load(path)
    nf = len(P)
    P = P @ M                                   # Roblox axes, metres
    G = M[None, None] @ G @ M[None, None]

    def bone(j, c):   # a bone's rest vector (identical every frame: posed_joints is FK of the rest offsets)
        return G[0, J[j]].T @ (P[0, J[c]] - P[0, J[j]])
    src_leg = np.mean([np.linalg.norm(bone(s + "Leg", s + "Shin")) + np.linalg.norm(bone(s + "Shin", s + "Foot"))
                       for s in ("Left", "Right")])
    scale = R15_LEG / src_leg                   # studs per metre

    # standing height: the ankle's height while its heel is down, plus the rest leg's drop from the hips
    ank_y = np.concatenate([P[:, J["LeftFoot"], 1], P[:, J["RightFoot"], 1]])
    if contacts is not None and (contacts[:, 0].any() or contacts[:, 2].any()):
        down = np.concatenate([contacts[:, 0], contacts[:, 2]])
        stand_ankle = float(np.median(ank_y[down]))
    else:
        stand_ankle = float(np.percentile(ank_y, 10))
    drop = -(bone("Hips", "LeftLeg")[1] + bone("LeftLeg", "LeftShin")[1] + bone("LeftShin", "LeftFoot")[1])
    stand_hips = stand_ankle + drop

    # the ground track the clip is taken relative to: the hips' smoothed path (in place) or where they start
    hips = P[:, J["Hips"]]
    track = _smooth(hips[:, [0, 2]], max(1, int(fps))) if not travel else np.repeat(hips[:1, [0, 2]], nf, 0)
    track = np.stack([track[:, 0], np.zeros(nf), track[:, 1]], 1)

    # the turn taken off with --lock-turn: the hips' smoothed heading, relative to facing -Z
    if lock_turn:
        fwd = -G[:, J["Hips"], :, 2]
        yaw = np.unwrap(np.arctan2(-fwd[:, 0], -fwd[:, 2]))
        yaw = _smooth(yaw[:, None], max(1, int(fps * 1.5)))[:, 0]
        unturn = [rig.ry(-math.degrees(a)) for a in yaw]
    else:
        unturn = [I3] * nf

    def place(t, p):   # a source point -> HRP space (studs)
        return LT_REST + scale * (unturn[t] @ (p - track[t] - np.array([0, stand_hips, 0])))

    surge = meta.get("skeleton") == "smplh"
    drive = dict(DRIVE)
    if surge:
        drive["Head"] = ("Head", I3)   # SMPL-H's skull sits level at rest: nothing to take off
    rig.reset_ik()
    out = []
    lock = {"L": None, "R": None}   # (target at touch-down, its source displacement then) while a heel is down
    fade = {"L": None, "R": None}   # (offset, frame) easing a lock back to the plain mapping after lift-off
    for t in range(nf):
        R = {part: unturn[t] @ G[t, J[j]] @ q for part, (j, q) in drive.items()}
        # SOMA spreads a head turn over two neck bones; R15 has one pivot on top of the chest, where a whiplash of
        # 85 degrees (Gen_HitFront) puts the head beside the shoulder. Past NECK_MAX the head is eased back.
        rel = R["UpperTorso"].T @ R["Head"]
        bend = math.degrees(math.acos(min(1.0, max(-1.0, (np.trace(rel) - 1) / 2))))
        if bend > NECK_MAX:
            R["Head"] = R["UpperTorso"] @ rig.slerp(I3, rel, NECK_MAX / bend)
        T = {}
        lt = rig.m4(R["LowerTorso"], place(t, hips[t]))
        _, _, _, a0, a1 = rig.JOINT["Root"]
        root = rig.inv(rig.tr(a0)) @ lt @ rig.tr(np.asarray(a1, float))
        T["Root"] = root
        for name, parent, child, _, _ in rig.JOINTS[1:]:
            T[name] = rig.m4(R[parent].T @ R[child])
        parts = rig.fk(T)
        if surge:
            # hands stay above the floor: a palm the take puts on the ground would sink the long R15 arm into it,
            # so the whole arm swings up about its shoulder (the elbow's bend kept) until the hand clears
            for sh, upper, lower, hand, el, wr in ARMS.values():
                for _ in range(10):
                    hy = parts[hand][1, 3]
                    if hy >= rig.GROUND + HAND_CLEAR:
                        break
                    pivot = _joint_world(parts, sh)
                    reach = parts[hand][:3, 3] - pivot
                    axis = np.cross(reach, np.array([0.0, 1.0, 0.0]))
                    if np.linalg.norm(axis) < 1e-6:
                        break
                    axis /= np.linalg.norm(axis)
                    horiz = max(0.2, float(np.linalg.norm(reach[[0, 2]])))
                    ang = min(0.35, max(0.03, (rig.GROUND + HAND_CLEAR - hy) / horiz))
                    K = np.array([[0, -axis[2], axis[1]], [axis[2], 0, -axis[0]], [-axis[1], axis[0], 0]])
                    Q = I3 + math.sin(ang) * K + (1 - math.cos(ang)) * (K @ K)
                    for part in (upper, lower, hand):
                        R[part] = Q @ R[part]
                    T[sh] = rig.m4(R["UpperTorso"].T @ R[upper])
                    T[el] = rig.m4(R[upper].T @ R[lower])
                    T[wr] = rig.m4(R[lower].T @ R[hand])
                    parts = rig.fk(T)
        for s, (hip, knee, ank, limb, foot, j_hip, j_knee, j_ank) in LEGS.items():
            hip_w = _joint_world(parts, j_hip)
            disp = place(t, P[t, J[ank]])
            base = hip_w + scale * (unturn[t] @ (P[t, J[ank]] - P[t, J[hip]]))
            down = contacts is not None and bool(contacts[t, HEEL[s]])
            if down:
                if lock[s] is None:
                    lock[s] = (base.copy(), disp.copy())
                    fade[s] = None
                target = lock[s][0] + (disp - lock[s][1])
            else:
                if lock[s] is not None:
                    prev = lock[s][0] + (place(t - 1, P[t - 1, J[ank]]) - lock[s][1])
                    fade[s] = (prev - base, t)
                    lock[s] = None
                target = base
                if fade[s] is not None:
                    off, t0 = fade[s]
                    target = base + off * (1 - _ss((t - t0) / max(1.0, fps * 0.2)))
            # R15 legs are a stud thick with the hips a stud apart (the boxes touch at rest): an ankle stepping
            # in toward the midline, as Kimodo's walks do, would put one leg inside the other
            local = rig.inv(parts["LowerTorso"]) @ np.append(target, 1.0)
            side = -1.0 if s == "L" else 1.0
            if local[0] * side < STANCE:
                local[0] = side * STANCE
                target = (parts["LowerTorso"] @ local)[:3]
            target[1] = max(target[1], R15_ANKLE_Y - 0.02)
            # the knee follows the source knee, but never points in across the body (the thick shin would cross
            # the other thigh mid-stride)
            pole = scale * (unturn[t] @ (P[t, J[knee]] - P[t, J[hip]]))
            pl = parts["LowerTorso"][:3, :3].T @ pole
            pl[0] = side * max(pl[0] * side, 0.0)
            pole = parts["LowerTorso"][:3, :3] @ pl
            for _ in range(3):   # the long foot box rolled onto its toes digs in: lift the ankle until it clears
                t1, t2, _, lo, _ = rig.limb_ik(parts["LowerTorso"], limb, target, pole, key="ret" + s)
                T[j_hip], T[j_knee] = t1, t2
                T[j_ank] = rig.m4(lo[:3, :3].T @ R[foot])
                parts = rig.fk(T)
                dip = max(rig.GROUND - _lowest(parts[p], p) for p in (foot, lower_of[s]))
                if dip <= 0.005:
                    break
                target[1] += dip
        out.append(T)
    # how fast the source travels (studs/s along its smoothed path): a walk's playback speed is matched to this
    path = _smooth(hips[:, [0, 2]], max(1, int(fps)))
    speed = float(np.linalg.norm(np.diff(path, axis=0), axis=1).mean() * fps * scale) if nf > 1 else 0.0
    meta = {**meta, "scale": round(float(scale), 4), "src_fps": fps, "travel_speed": round(speed, 2)}
    return fps, out, meta


# ------------------------------------------------------------------ loops

def _features(frames):
    f = []
    for T in frames:
        v = [T[j][:3, :3].reshape(-1) for j, *_ in rig.JOINTS]
        v.append(T["Root"][:3, 3] * 0.5)
        f.append(np.concatenate(v))
    return np.array(f)


def loop(frames, fps, lo, hi, blend=0.3):
    """The best seamless loop lasting lo..hi seconds: frames [a, b) where frame b matches frame a in pose and in
    motion; the last `blend` seconds ease into the frames just before a, so the clip's end runs into its start."""
    F = _features(frames)
    V = np.diff(F, axis=0)
    n = int(round(blend * fps))
    best = None
    for a in range(n, len(F) - 1):
        for b in range(a + int(lo * fps), min(len(F) - 2, a + int(hi * fps)) + 1):
            c = np.linalg.norm(F[a] - F[b]) + 2.0 * np.linalg.norm(V[a] - V[b])
            if best is None or c < best[0]:
                best = (c, a, b)
    if best is None:
        raise SystemExit(f"no loop of {lo}-{hi} s fits in {len(F) / fps:.2f} s of motion")
    _, a, b = best
    out = [dict(T) for T in frames[a:b]]
    for i in range(n):
        k = _ss((i + 1) / n)
        src, dst = frames[b - n + i], frames[a - n + i]   # the end eases onto the frames that lead into a
        out[len(out) - n + i] = {j: rig.cf_lerp(src[j], dst[j], k) for j in src}
    out.append(dict(frames[a]))   # the last key is the first pose: Roblox loops land on it exactly
    return out, (a / fps, b / fps, round(float(best[0]), 3))


# ------------------------------------------------------------------ the baked clip

def cf(m):
    return [round(float(x), 5) for x in (*m[:3, 3], *m[:3, :3].reshape(-1))]


def write(name, frames, fps, meta, looped=False, priority="Action"):
    d = {"name": name, "asset": 0, "source": "surge" if meta.get("skeleton") == "smplh" else "kimodo", "rig": "R15", "length": round((len(frames) - 1) / fps, 6),
         "loop": looped, "priority": priority, "fps": fps, "meta": meta,
         "frames": [{j: cf(T[j]) for j in T} for T in frames],
         "parts": [{p: cf(m) for p, m in rig.fk(T).items() if p != "HumanoidRootPart"} for T in frames]}
    os.makedirs(OUT, exist_ok=True)
    path = os.path.join(OUT, name + ".json")
    json.dump(d, open(path, "w"))
    return path


def main():
    a = sys.argv[1:]
    src, name = a[0], a[1]
    fps, frames, meta = retarget(src, travel="--travel" in a, lock_turn="--lock-turn" in a)
    looped = False
    if "--loop" in a:
        i = a.index("--loop")
        frames, (s0, s1, cost) = loop(frames, fps, float(a[i + 1]), float(a[i + 2]))
        meta["loop_window"] = [round(s0, 3), round(s1, 3), cost]
        looped = True
    path = write(name, frames, fps, meta, looped)
    print(f"{name}: {len(frames)} frames at {fps:g} fps ({(len(frames) - 1) / fps:.2f} s), scale {meta['scale']}"
          + (f", loop {meta['loop_window']}" if looped else "") + f" -> {os.path.relpath(path, os.getcwd())}")


if __name__ == "__main__":
    main()
