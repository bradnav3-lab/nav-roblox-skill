"""Iron Jian (bible Section 7: the straight-sword class), rebuilt 2026-11-04 from the owner's reference clip of a
top-tier Roblox sword chain: the whole body turns with every cut while the arm does the cutting, each cut is a fast
clean arc in one plane, each ends in a clear pose that is held, and each ends where the next one starts, so the
chain flows instead of snapping back to a guard. The left arm hangs loose for balance (the owner's call over the
bible's raised sword-finger). At rest the sword is held upright at the side (Jian_Rest, the right arm only).

The blade lies along the right hand's -Z (Weapons.luau welds it there). Every pose holds it in grip mode: bR is the
blade tip's target (UpperTorso space, like the hands), and pose.solve squares the fist to it, so the blade can
never flip. The arms are keyed on their own track (arc waypoints a frame or less apart, so the tip runs on an arc)
over the body's keys, which carry the turn.
M1 1 to 3 cut on frame 5, the finisher on 7. Z Piercing Thrust (a 14-stud lunge), X Flowing Parry (a 0.4 s
counter stance) and the counter it fires keep their moves."""
import math

from lib import K, V, ANKLE_Y, arm, body, clip, hit_markers, leg, spec, timeline, with_
from c_powers import body_fn
import pose as P
from prop import REACH

A = ANKLE_Y
ARM = ("wR", "pR", "hR", "bR", "wL", "pL", "hL")


def grip(wR, dR, pR, wL, pL, hL=(0.1, -1, 0.2), hR=(0, -1, -0.3)):
    """Both arms, UpperTorso space: the sword hand at wR with the blade pointing along dR (its tip REACH out), the
    elbow toward pR; the loose left hand at wL, elbow toward pL. hR only steers the fist when the blade lies along
    the forearm."""
    w = V(*wR)
    return {"wR": w, "bR": w + P.unit(V(*dR)) * REACH, "pR": P.unit(V(*pR)), "hR": P.unit(V(*hR)),
            "wL": V(*wL), "pL": P.unit(V(*pL)), "hL": P.unit(V(*hL))}


def drift(g, dw=(0.02, -0.02, 0.03)):
    """A held pose a hair on (no dead holds)."""
    return {**g, "wR": g["wR"] + V(*dw), "bR": g["bR"] + V(*dw) * 1.5}


def sword_fn(body_keys, arm_keys, *, lead=None, steps=None, post=None):
    """fn(t): the body through its keys (with overlap and footwork), the arms through theirs."""
    base = body_fn(body_keys, steps=steps, lead=lead)

    def fn(t):
        d = base(t)
        a = P.interp(arm_keys, t)
        for k in ARM:
            d[k] = a[k]
        return post(t, d) if post else d
    return fn


# the sword stance: feet a shoulder width apart, the right a little forward, knees soft, upright
SW = P.pose(rootP=(0, -0.18, 0), rootR=(3, 0, 0), waist=(2, 0, 0), neck=(-2, 0, 0),
            aL=(-0.58, A, 0.12), kL=(-0.3, 0.1, -1), ftL=(0, 10, 0),
            aR=(0.58, A, -0.22), kR=(0.3, 0.1, -1), ftR=(0, -10, 0))


def turn(yaw, waist=0.0, pitch=3.0, y=-0.18, roll=0.0, neck=None, legs=0.5):
    """The stance turned: the hips by yaw (+ left), the chest a further `waist`, the head back toward the target
    (or `neck`). The knees follow the hips by `legs` (the feet stay planted); legs=1 turns the feet too (a spin)."""
    n = -(yaw + waist) * 0.7 if neck is None else neck
    d = body(SW, rootP=(0, y, 0), rootR=(pitch, yaw, 0), waist=(2, waist, roll), neck=(-2, n, 0))
    r = P.rig.ry(yaw * legs)
    for s in ("L", "R"):
        d["k" + s] = r @ SW["k" + s]
        if legs >= 1:
            d["ft" + s] = SW["ft" + s] + V(0, yaw, 0)
    return d


LEAD = {"root": 0.5, "waist": 0.25, "neck": -1.0}   # the hips half a frame ahead, the head a frame behind

# at rest: the fist at the right hip, forearm forward, the blade upright beside the body; the left arm hangs
REST = grip((1.25, -0.6, -0.75), (0.05, 1, -0.12), (0.4, -0.2, 1), (-1.5, -0.85, -0.1), (-0.3, 0, 1))

clip("Jian_Rest", 60, timeline([K(0, with_(SW, **REST)), K(30, with_(SW, **drift(REST, (0, 0.03, 0)))),
                                K(60, with_(SW, **REST))], loop=2.0),
     loop=True, priority="Idle", keyed="rarm", prop="jian",
     note="the sword held upright at the right side over the idle and walk (the right arm only)")


# ---------------------------------------------------------------- M1 1: diagonal down-cut (10 f, cut on 5)
# The fist rises beside the head, the blade up and back, the hips coiled right; then the hips whip left and the
# blade cuts down across the front from high right to low left, finishing by the left hip, held.
s1 = spec("blade:iron_jian:m1:1")
C1_END = grip((-0.8, -0.6, -0.95), (-0.6, -0.8, -0.05), (0.8, -0.5, 0.2), (-1.6, -0.35, 0.55), (-0.3, -1, 0.3))
C1_ARM = [
    K(0, REST),
    K(2.5, grip((1.0, 1.2, -0.25), (0.15, 1, 0.55), (1, -0.5, 0.3), (-1.45, -0.55, -0.6), (-0.6, -0.4, 1)), "hold"),
    K(3.5, grip((0.9, 1.3, -0.9), (0.3, 0.9, -0.4), (1, -0.6, 0.2), (-1.5, -0.5, -0.3), (-0.6, -0.5, 1))),
    K(4.25, grip((0.65, 0.95, -1.35), (0.3, 0.55, -1), (1, -0.6, 0.2), (-1.55, -0.45, 0.0), (-0.5, -0.7, 0.8))),
    K(5, grip((0.3, 0.45, -1.5), (0.15, 0.05, -1), (1, -0.6, 0.1), (-1.55, -0.4, 0.35), (-0.4, -0.9, 0.5))),
    K(5.75, grip((-0.3, -0.05, -1.4), (-0.45, -0.4, -0.85), (0.9, -0.6, 0.1), (-1.6, -0.38, 0.5), (-0.3, -1, 0.3))),
    K(6.5, C1_END, "hold"),
    K(s1["durF"], drift(C1_END), "hold"),
]
C1_BODY = [K(0, SW), K(2.5, turn(-14, -10, 2, -0.16), "hold"), K(4, turn(-4, -4, 4, -0.2)), K(5, turn(12, 8, 7, -0.25)),
           K(6.5, turn(32, 22, 9, -0.3), "hold"), K(s1["durF"], turn(30, 20, 9, -0.29), "hold")]
clip("Jian_M1_1", s1["durF"], sword_fn(C1_BODY, C1_ARM, lead=LEAD),
     markers=hit_markers(s1, {"Swing": 2.5 / 30, "SwingEnd": 6.5 / 30}), spec_key="blade:iron_jian:m1:1",
     prop="jian", walk="fold",
     note="the fist rises beside the head; the hips whip left and the blade cuts down from high right to low left")

# ---------------------------------------------------------------- M1 2: rising backhand (12 f, cut on 5)
# From the low left: the fist rises to the left shoulder with the blade hanging behind, the body wound further
# left; then the hips whip right and the blade cuts up across the front, finishing high on the right, held.
s2 = spec("blade:iron_jian:m1:2")
C2_END = grip((0.95, 1.15, -0.7), (0.55, 0.8, 0.2), (1, -0.4, 0.4), (-1.55, -0.6, -0.5), (-0.5, -0.3, 1))
C2_ARM = [
    K(0, C1_END),
    K(2.5, grip((-0.7, 0.35, -0.9), (-0.55, -0.7, 0.45), (0.3, -1, -0.6), (-1.55, -0.5, 0.45), (-0.3, -1, 0.3)), "hold"),
    K(3.5, grip((-0.55, 0.15, -1.25), (-0.85, -0.45, -0.3), (0.4, -1, -0.4), (-1.55, -0.5, 0.25), (-0.4, -0.8, 0.6))),
    K(4.25, grip((-0.25, 0.25, -1.45), (-0.55, -0.15, -0.85), (0.6, -1, -0.2), (-1.55, -0.55, 0.0), (-0.5, -0.6, 0.8))),
    K(5, grip((0.15, 0.45, -1.5), (0.0, 0.2, -1), (0.9, -0.8, 0.0), (-1.55, -0.58, -0.25), (-0.5, -0.4, 1))),
    K(5.75, grip((0.6, 0.85, -1.25), (0.45, 0.65, -0.65), (1, -0.6, 0.2), (-1.55, -0.6, -0.4), (-0.5, -0.3, 1))),
    K(6.5, C2_END, "hold"),
    K(s2["durF"], drift(C2_END, (0.02, 0.02, 0.03)), "hold"),
]
C2_BODY = [K(0, turn(30, 20, 9, -0.29)), K(2.5, turn(36, 24, 6, -0.27), "hold"), K(4, turn(20, 12, 4, -0.24)),
           K(5, turn(4, 0, 2, -0.22)), K(6.5, turn(-22, -14, -2, -0.18), "hold"),
           K(s2["durF"], turn(-20, -13, -2, -0.19), "hold")]
clip("Jian_M1_2", s2["durF"], sword_fn(C2_BODY, C2_ARM, lead=LEAD),
     markers=hit_markers(s2, {"Swing": 2.5 / 30, "SwingEnd": 6.5 / 30}), spec_key="blade:iron_jian:m1:2",
     prop="jian", walk="fold",
     note="from the low left the fist rises to the left shoulder; the hips whip right and the blade cuts up across the "
          "front to the high right")

# ---------------------------------------------------------------- M1 3: overhead wrap into a flat sweep (14 f, cut on 5)
# The blade swings over the head as the body winds left, the fist by the left shoulder and the blade laid back over
# it; then the hips whip right and the blade sweeps flat at chest height from left to right, the arm finishing out
# wide on the right with the blade level, held.
s3 = spec("blade:iron_jian:m1:3")
C3_END = grip((2.15, 0.55, -0.85), (1, 0.05, 0.1), (0.4, -1, 0.3), (-1.4, -0.55, -0.8), (-0.6, -0.4, 1))
C3_ARM = [
    K(0, C2_END),
    K(1.25, grip((0.15, 1.35, -0.75), (-0.3, 0.95, 0.1), (1, -0.4, 0.2), (-1.55, -0.6, -0.2), (-0.5, -0.5, 1))),
    K(2.5, grip((-0.65, 0.75, -0.75), (-0.5, 0.2, 0.85), (0.3, -1, -0.3), (-1.55, -0.5, 0.4), (-0.3, -1, 0.4)), "hold"),
    K(3.5, grip((-0.55, 0.65, -1.15), (-1, 0.15, 0.15), (0.3, -1, -0.3), (-1.55, -0.5, 0.3), (-0.4, -0.9, 0.5))),
    K(4.25, grip((-0.25, 0.6, -1.45), (-0.75, 0.1, -0.65), (0.5, -1, -0.1), (-1.55, -0.52, 0.05), (-0.5, -0.7, 0.7))),
    K(5, grip((0.25, 0.6, -1.55), (0.0, 0.05, -1), (0.6, -1, 0.0), (-1.5, -0.54, -0.3), (-0.6, -0.5, 1))),
    K(5.75, grip((1.0, 0.6, -1.3), (0.7, 0.05, -0.7), (0.5, -1, 0.2), (-1.45, -0.55, -0.6), (-0.6, -0.4, 1))),
    K(6.5, C3_END, "hold"),
    K(s3["durF"], drift(C3_END, (-0.02, -0.02, 0.02)), "hold"),
]
C3_BODY = [K(0, turn(-20, -13, -2, -0.19)), K(2.5, turn(18, 14, 3, -0.22), "hold"), K(4, turn(6, 4, 4, -0.24)),
           K(5, turn(-6, -4, 5, -0.26)), K(6.5, turn(-34, -20, 6, -0.3), "hold"),
           K(s3["durF"], turn(-32, -19, 6, -0.29), "hold")]
clip("Jian_M1_3", s3["durF"], sword_fn(C3_BODY, C3_ARM, lead=LEAD),
     markers=hit_markers(s3, {"Swing": 2.5 / 30, "SwingEnd": 6.5 / 30}), spec_key="blade:iron_jian:m1:3",
     prop="jian", walk="fold",
     note="the blade swings over the head as the body winds left; the hips whip right and it sweeps flat at chest "
          "height, the arm finishing out wide on the right")

# ---------------------------------------------------------------- M1 4, the finisher: overhead cut into a spin (22 f, cut on 7)
# The blade is raised high overhead, held a beat; it chops down the front on 7 and on round to the low right as the
# whole body spins right, the feet stepping round, the arm flung out wide with the blade level, low and long; held,
# then a turn back to rest.
s4 = spec("blade:iron_jian:m1:4")
C4_LOAD = grip((0.2, 1.75, -0.45), (-0.35, 0.75, 0.6), (1, -0.3, 0.3), (-1.5, -0.4, -0.7), (-0.6, -0.4, 1))
C4_END = grip((2.1, 0.05, -0.55), (1, -0.12, 0.2), (0.3, -1, 0.5), (-1.45, -0.2, 0.75), (-0.3, -1, 0.3))
C4_ARM = [
    K(0, C3_END),
    K(2, grip((1.2, 1.4, -0.7), (0.45, 0.9, 0.0), (1, -0.4, 0.3), (-1.45, -0.5, -0.75), (-0.6, -0.4, 1))),
    K(3.5, C4_LOAD, "hold"),
    K(4.5, drift(C4_LOAD, (-0.03, 0.04, 0.03)), "hold"),
    K(5.5, grip((0.25, 1.6, -1.0), (-0.15, 0.95, -0.25), (1, -0.4, 0.2), (-1.5, -0.45, -0.5), (-0.6, -0.4, 1))),
    K(6.25, grip((0.3, 1.1, -1.45), (0.05, 0.45, -1), (1, -0.6, 0.1), (-1.5, -0.45, -0.2), (-0.5, -0.6, 0.9))),
    K(7, grip((0.35, 0.35, -1.55), (0.2, -0.35, -1), (1, -0.7, 0.0), (-1.5, -0.4, 0.15), (-0.4, -0.9, 0.5))),
    K(7.75, grip((0.6, -0.25, -1.3), (0.55, -0.65, -0.55), (0.8, -0.8, 0.1), (-1.5, -0.35, 0.4), (-0.3, -1, 0.4))),
    K(8.5, grip((1.2, -0.3, -1.0), (0.85, -0.35, -0.15), (0.5, -1, 0.3), (-1.5, -0.3, 0.6), (-0.3, -1, 0.3))),
    K(10.5, grip((2.0, 0.0, -0.6), (0.95, -0.15, 0.25), (0.3, -1, 0.5), (-1.45, -0.22, 0.72), (-0.3, -1, 0.3))),
    K(12, C4_END, "hold"),
    K(17, drift(C4_END, (-0.03, 0.02, 0.02)), "hold"),
    K(19.5, grip((1.5, -0.3, -0.75), (0.4, 0.9, -0.1), (0.4, -0.6, 1), (-1.5, -0.6, 0.3), (-0.3, -0.5, 1))),
    K(s4["durF"], REST, "hold"),
]
C4_BODY = [K(0, turn(-32, -19, 6, -0.29)), K(3.5, turn(4, 6, -3, -0.2), "hold"), K(5, turn(2, 4, 1, -0.24)),
           K(7, turn(-12, -6, 10, -0.36)), K(8.5, turn(-40, -14, 10, -0.42, neck=26, legs=1)),
           K(10.5, turn(-95, -25, 9, -0.5, neck=40, legs=1)), K(12, turn(-108, -27, 9, -0.52, neck=42, legs=1), "hold"),
           K(17, turn(-104, -26, 8, -0.5, neck=40, legs=1), "hold"), K(20, turn(-30, -8, 4, -0.26, legs=1)),
           K(s4["durF"], SW, "hold")]


def spun(a, deg, about=(0.0, -0.05)):
    """A foot target turned `deg` (+ left) about a point on the floor between the feet (HRP space x, z)."""
    r = P.rig.ry(deg)
    c = V(about[0], 0, about[1])
    return c + r @ (V(*a) - c)


C4_STEPS = {"R": (SW["aR"], [(8, 11, spun(SW["aR"], -108)), (17, 21, SW["aR"])], 0.35),
            "L": (SW["aL"], [(9, 12, spun(SW["aL"], -108)), (18, 22, SW["aL"])], 0.35)}
clip("Jian_M1_4", s4["durF"], sword_fn(C4_BODY, C4_ARM, lead=LEAD, steps=C4_STEPS),
     markers=hit_markers(s4, {"Swing": 4.5 / 30, "SwingEnd": 12 / 30}), spec_key="blade:iron_jian:m1:4",
     prop="jian", walk="fold",
     note="finisher: the blade raised high, a chop down the front on 7 carried on round into a spin to the right, "
          "the arm flung out wide and low, held, then a turn back to rest")


# ---------------------------------------------------------------- Z, X and the counter (moves kept, grip mode)
def jarm(d, w, t, p=(0.8, -1, 0.2), h=None, waist=None, neck=None):
    """The sword arm (UpperTorso space): the wrist at w with the blade pointing along t."""
    d = arm(d, "R", w, p, h if h is not None else (0, -1, -0.3))
    d["bR"] = V(*w) + P.unit(V(*t)) * REACH
    if waist is not None or neck is not None:
        d = body(d, waist=waist, neck=neck)
    return d


# the stance at rest, the right foot leading (Z and X start and end here, as the M1s do)
JS = with_(P.mirror_pose(P.pose(**{k: tuple(v) for k, v in SW.items()})), waist=V(2, 10, 0), neck=V(-3, -10, 0), **REST)
for _k in ("aR", "kR", "ftR", "aL", "kL", "ftL"):
    JS[_k] = SW[_k].copy()

# ---------------------------------------------------------------- Z: Piercing Thrust (27 f, hit on 9)
s = spec("blade:iron_jian:z:1")
PT_COIL = jarm(body(JS, rootP=(0, -0.6, 0.35), rootR=(10, 16, 0)), (0.85, 0.35, -0.75), (0.05, 0.05, -1),
               (0.8, -0.6, 0.6), waist=(0, 22, 0), neck=(-8, -20, 0))
PT_COIL = arm(PT_COIL, "L", (-1.3, 0.7, 0.55), (-0.5, -1, 0.4), (0.1, 0.9, 0.3))
PT_DASH = jarm(body(JS, rootP=(0, -0.62, -0.5), rootR=(24, 6, 0)), (0.3, 0.42, -1.64), (0, -0.05, -1),
               (0.9, -0.4, 0.2), waist=(8, 8, 0), neck=(-20, -8, 0))
PT_DASH = arm(PT_DASH, "L", (-1.4, 0.35, 0.9), (-0.5, -1, 0.4), (-0.2, -0.3, 0.9))
PT_DASH = leg(leg(PT_DASH, "R", (0.5, -2.55, -1.3), (0.2, 0.2, -1), (-15, 6, 0)), "L", (-0.55, -2.7, 1.2), (-0.2, -0.3, -1), (35, 30, 0))


def pt_fn(t):
    from lib import grounded
    return grounded(P.interp(PT_KEYS, t))


PT_KEYS = [K(0, JS, "windup"), K(7, PT_COIL, "snap"), K(9, PT_DASH), K(16.5, with_(PT_DASH, rootP=V(0, -0.6, -0.55)), "hold"),
           K(20, body(PT_COIL, rootP=(0, -0.5, 0.0), rootR=(8, 12, 0))), K(s["durF"], JS, "hold")]
clip("Jian_Z_PiercingThrust", s["durF"], pt_fn, markers=hit_markers(s, {"DashStart": 9 / 30, "DashEnd": 16.5 / 30}),
     spec_key="blade:iron_jian:z:1", kind="air", prop="jian",
     note="coiled back over the rear leg, then the whole body flies behind a straight thrust through the lunge")

# ---------------------------------------------------------------- X: Flowing Parry (31 f, window 9..21)
s = spec("blade:iron_jian:x:1")
FP_SET = jarm(body(JS, rootP=(0, -0.5, 0.15), rootR=(6, 18, 0)), (0.35, 0.65, -1.4), (-0.15, 0.95, -0.25),
              (0.9, -0.6, 0.2), waist=(4, 18, 0), neck=(-6, -16, 0))
FP_SET = arm(FP_SET, "L", (-0.35, 0.55, -1.45), (-0.6, -1, 0.0), (0.1, 0.9, -0.4))
FP_HOLD = body(FP_SET, rootP=(0, -0.54, 0.18))
clip("Jian_X_FlowingParry", s["durF"], timeline([
    K(0, JS, "windup"), K(6, FP_SET, "snap"), K(9, FP_HOLD, "hold"), K(21, FP_HOLD, "hold"),
    K(26, jarm(body(JS, rootP=(0, -0.38, 0.1)), (0.6, 0.45, -1.45), (0.05, 0.75, -0.66), (0.8, -1, 0.2), waist=(3, 14, 0))),
    K(s["durF"], JS, "hold"),
], post=lambda t, d: d), markers=hit_markers(s, {"WindowStart": 9 / 30, "WindowEnd": 21 / 30}),
    spec_key="blade:iron_jian:x:1", prop="jian",
    note="the blade turned upright before the face, the left palm on the flat behind it, weight sunk back")

# the counter Flowing Parry fires when a hit lands in its window (12 f)
JC_HIT = jarm(body(JS, rootP=(0, -0.5, -0.3), rootR=(10, -10, 0)), (0.9, 0.5, -1.35), (1, 0.0, -0.4),
              (0.9, -0.8, 0.3), waist=(8, -30, 0), neck=(-8, 26, 0))
clip("Jian_Counter", 12, timeline([
    K(0, FP_HOLD), K(2, jarm(FP_HOLD, (-0.3, 0.7, -1.5), (-1, 0.3, -0.2), (0.4, -1, -0.3), waist=(4, 30, 0)), "snap"),
    K(4, JC_HIT), K(6, JC_HIT, "hold"), K(12, JS, "hold"),
]), priority="Action2", markers={"Hit": 4 / 30, "End": 12 / 30}, prop="jian",
    note="out of the parry: the blade turns the attack aside and cuts straight back across")
