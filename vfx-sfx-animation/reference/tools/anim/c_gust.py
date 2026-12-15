"""Gust's Z X C V F, the air M1 chain and the air Sky Step (bible Sections 5, 15 and 16): Baguazhang, the way the show's
air Shapers move. Circling: palm changes out of a coil, slices that whip round the body, pivots and full turns, the
weight always moving (Spin). Authored like Flame (art/anim/c_flame.py, docs/ANIM_VFX_GUIDE.md): hands in
HumanoidRootPart space, the hips leading the chest, a coil the other way before each strike and a big unwinding
twist through it, full reach and a stretch on contact. Tornado (V) and the spinning hook kick (M1 4) turn the whole
body round a planted foot, so they keep their own solvers (moved here from c_powers and c_elements).
"""
import math

from lib import K, V, ANKLE_Y, arm, body, clip, grounded, guard, hit_markers, leg, shake, spec, square, stance, with_
from c_powers import GLIDE, LEAD, ST, SQ, body_fn, jolts, move, posts, tremor
from c_elements import S1, S2, S3, S4, register
from c_flame import aim, hip, in_root, ua
import pose as P

A = ANKLE_Y

# The air guard: light on the feet, both hands open and forward (Baguazhang's palms up the centre line), the lead
# palm high, the rear palm by the lead elbow.
AWS = with_(ST, wL=V(-0.45, 0.4, -1.5), pL=V(-0.6, -1, 0.1), hL=V(0.3, 0.8, -0.5),
            wR=V(0.3, 0.2, -1.3), pR=V(0.6, -1, 0.2), hR=V(-0.3, 0.8, -0.5))
AG = in_root(AWS)
BOW = V(-0.5, A, -1.5)
HOOK = V(-0.3, A, -1.15)      # the lead foot stepping in with its toes turned in (kou bu)


def palm(d, side, at, pole, stretch=0.0, up=0.9, reach=0.97):
    return aim(d, side, at, pole, stretch, h=(0, up, -1 + up * 0.6), reach=reach)


# ---------------------------------------------------------------- Z: Air Palm (melee, contact on 9)
# A single palm change: the body coils right on the back leg with the right palm drawn low by the hip, palm up, the
# lead palm guarding high; the lead foot hooks in a step and the right palm circles under at the belt; then the
# whole body unwinds and the palm drives out at chest height on 9, fingers up, the other hand at the elbow.
GZ_COIL = ua(ua(body(AG, rootP=(0, -0.5, 0.18), rootR=(4, -38, 0), waist=(2, -30, 0), neck=(-4, 56, 0)),
                "R", (1.5, -0.55, 0.2), (1, -0.4, 0.6), (0.2, -0.2, -1)), "L", (-0.35, 0.7, -1.5), (-0.6, -1, 0.1), (0.3, 0.8, -0.5))
GZ_CIRCLE = ua(ua(body(AG, rootP=(0, -0.58, -0.05), rootR=(6, -20, 0), waist=(4, -12, 0), neck=(-6, 30, 0)),
                  "R", (0.95, -0.4, -1.1), (1, -0.5, 0.3), (-0.2, 0.3, -1)), "L", (-0.45, 0.6, -1.45), (-0.6, -1, 0.1), (0.3, 0.8, -0.5))
GZ_HIT = ua(palm(body(AG, rootP=(0, -0.6, -0.46), rootR=(10, 16, 0), waist=(8, 34, 14), neck=(-10, -40, -12)),
                 "R", (1.35, 0.95, -6), (0.9, -0.6, 0.1), 0.5), "L", (0.25, 0.15, -1.2), (-0.8, -0.6, 0.3), (0.5, 0.6, -0.6))
GZ_OVER = body(with_(GZ_HIT, strR=V(0.66)), rootP=(0, -0.62, -0.52), rootR=(10, 19, 0), waist=(9, 38, 15))
GZ_SET = with_(GZ_HIT, strR=V(0.3))
GZ_BACK = ua(body(AG, rootP=(0, -0.46, -0.15), rootR=(6, -6, 0), waist=(4, 8, 0)), "R", (0.6, 0.25, -1.35), (0.8, -0.6, 0.2), (-0.2, 0.8, -0.5))
move("Gust_Z_AirPalm", "power:gust:z:1", [
    K(0, AG, "windup"), K(4.5, GZ_COIL, "hold"), K(7, GZ_CIRCLE, "strike"), K(9, GZ_HIT, "strike"), K(10, GZ_OVER, "hold"),
    K(12, GZ_SET, "hold"), K(17, GZ_BACK), K(22, AG, "hold"),
], steps={"L": (LEAD, [(4, 7.5, HOOK), (16, 20, LEAD)], 0.3)},
    lead={"root": 1.0, "waist": 0.5, "neck": -1.0}, hands="root", post=jolts((9, 1.1, 0.08)),
    note="Baguazhang's single palm change: coiled right on the back leg with the palm low by the hip, the lead foot "
         "hooks in and the palm circles under, then the body unwinds and the palm drives out, the other at the elbow")

# ---------------------------------------------------------------- X: Gust Shot (projectile, release on 9)
# A slice: the right arm swings out and back past the shoulder as the chest winds right, comes round out wide on
# the right, then the chest whips left and the hand slices flat across the front on 9, fingers leading, and
# carries on round to the left side.
GX_WIND = ua(ua(body(AG, rootP=(0, -0.42, 0.15), rootR=(2, -30, 0), waist=(-2, -40, 0), neck=(2, 50, 0)),
                "R", (1.9, 0.8, 0.6), (0.3, -1, 0.6), (0.3, 0.2, 0.9)), "L", (-0.75, 0.2, -1.4), (-0.6, -1, 0.1), (0.3, 0.8, -0.5))
GX_OUT = ua(body(AG, rootP=(0, -0.44, 0.06), rootR=(2, -20, 0), waist=(0, -22, 0), neck=(0, 30, 0)), "R", (1.6, 0.55, -1.0), (1, -0.4, 0.3), (0.3, 0.3, -0.9))
GX_ROUND = ua(aim(body(AG, rootP=(0, -0.5, 0.0), rootR=(4, -14, 0), waist=(2, -12, 0), neck=(-2, 24, 0)),
                   "R", (5, 0.4, -3), (0.6, -1, 0.3), h=(0, 0.1, -1), reach=0.96), "L", (-0.95, 0.0, -1.2), (-0.6, -1, 0.1), (0.3, 0.8, -0.5))
GX_HIT = ua(aim(body(AG, rootP=(0, -0.58, -0.4), rootR=(8, 8, 0), waist=(6, 36, 0), neck=(-6, -34, 0)),
                "R", (-2.4, 0.0, -6), (0.6, -0.7, 0.4), 0.45, h=(-1, 0.05, -0.4), reach=0.97),
            "L", (-1.4, 0.3, -0.5), (-1, -0.5, 0.2), (-0.4, 0.6, -0.7))
GX_OVER = ua(body(GX_HIT, waist=(7, 44, 0)), "R", (-1.2, 0.0, -1.35), (0.9, -0.4, 0.3), (-1, 0.0, -0.2))
move("Gust_X_GustShot", "power:gust:x:1", [
    K(0, AG, "windup"), K(2.5, GX_OUT), K(4.5, GX_WIND, "hold"), K(7.5, GX_ROUND, "strike"), K(9, GX_HIT, "strike"), K(11, GX_OVER, "hold"),
    K(16, body(AG, rootP=(0, -0.42, -0.05))), K(22, AG, "hold"),
], steps={"L": (LEAD, [(6, 9, BOW), (15, 20, LEAD)], 0.3)},
    lead={"root": 1.0, "waist": 0.5, "neck": -1.0}, hands="root", post=jolts((9, 1.0, 0.08)),
    note="a slice: the hand swings out and back past the shoulder as the chest winds, comes round wide, then slices "
         "flat across the front fingers first as the chest whips round, and carries on through")

# ---------------------------------------------------------------- C: Air Shield (self, on 9)
# Both hands drop crossed in front of the hips (the air gathered), rise up the centre and part overhead, then
# circle out and down to the sides, ending wide at the shoulders with the palms out as the knees sink: the shield
# wraps the body. Held, then home.
GC_CROSS = ua(ua(body(AG, rootP=(0, -0.62, 0.05), rootR=(10, -10, 0), waist=(10, 0, 0), neck=(-8, 0, 0)),
                 "L", (0.3, -0.9, -1.05), (-1, -0.3, 0.3), (0.4, -0.5, -0.8)), "R", (-0.3, -0.8, -1.15), (1, -0.3, 0.3), (-0.4, -0.5, -0.8))
GC_TOP = aim(aim(body(AG, rootP=(0, -0.35, 0.02), rootR=(-2, -10, 0), waist=(-10, 0, 0), neck=(-10, 0, 0)),
                 "L", (-1.7, 5, -3), (-1, 0.1, 0.3), h=(0.3, 1, 0)), "R", (1.7, 5, -3), (1, 0.1, 0.3), h=(-0.3, 1, 0))
GC_HIT = aim(aim(body(AG, rootP=(0, -0.66, -0.05), rootR=(6, -10, 0), waist=(4, 0, 0), neck=(-6, 0, 0)),
                 "L", (-5, 0.9, -1.4), (-0.4, -1, 0.3), 0.35, h=(-0.4, 1, -0.3)), "R", (5, 0.9, -1.4), (0.4, -1, 0.3), 0.35, h=(0.4, 1, -0.3))
GC_HOLD = body(with_(GC_HIT, strL=V(0.15), strR=V(0.15)), rootP=(0, -0.68, -0.05))
move("Gust_C_AirShield", "power:gust:c:1", [
    K(0, AG, "windup"), K(3.5, GC_CROSS, "hold"), K(6.5, GC_TOP), K(9, GC_HIT, "strike"), K(10.5, GC_HOLD, "hold"),
    K(15, GC_HOLD, "hold"), K(22, AG, "hold"),
], lead={"root": 0.6, "waist": 0.3, "neck": -1.0}, hands="root", post=posts(jolts((9, 0.9, 0.08)), tremor(11, 15, 0.4)),
    note="both hands drop crossed before the hips, rise up the centre and part overhead, then circle out and down to "
         "end wide with the palms out as the knees sink: the shield wraps the body")

# ---------------------------------------------------------------- V: Tornado (ultimate, sent on 30)
def gv(t):
    """Ultimate: a full turn on the lead foot with the arms out (the tornado winds up around the body), a landing
    in a wide stance, both palms thrust out to send it, then the hands circle to steer it."""
    d = P.interp(GVK, t)
    turn = P.curve([(0, 0), (4 / 30, 0), (14 / 30, -180), (24 / 30, -360, "hold"), (95 / 30, -360)], t)
    lift = P.curve([(0, 0), (4 / 30, 0, "hold"), (8 / 30, 1.0), (21 / 30, 1.0), (25 / 30, 0, "hold"), (95 / 30, 0)], t)
    w = P.curve([(0, 0), (4 / 30, 0, "hold"), (7 / 30, 1.0), (20 / 30, 1.0), (23 / 30, 0, "hold"), (95 / 30, 0)], t)
    a = math.radians(turn)
    c, s = math.cos(a), math.sin(a)

    def ry(x, y, z):
        return V(x * c + z * s, y, -x * s + z * c)

    yaw = d["rootR"][1] + turn
    d["rootR"] = V(d["rootR"][0], (yaw + 180) % 360 - 180, d["rootR"][2])
    orbit = V(-0.42, 0, -0.5) - ry(-0.5, 0, 0)
    d["rootP"] = V(d["rootP"][0] * (1 - w) + orbit[0] * w, d["rootP"][1], d["rootP"][2] * (1 - w) + orbit[2] * w)
    if 0 < t < 26 / 30:
        d["aL"] = V(-0.42, ANKLE_Y, -0.62)
        d["ftL"] = V(0, ((ST["ftL"][1] + turn) + 180) % 360 - 180, 0)
        hip = d["rootP"] + V(0, -1, 0) + ry(0.5, 0, 0)
        tuck = hip + ry(0.45, -1.0, 0.6)              # the free foot tucked up, clear of the support knee
        base = ST["aR"]
        hw = max(0.0, (lift - 0.3) / 0.7)              # up before it travels, straight down onto the floor
        d["aR"] = V(base[0] * (1 - hw) + tuck[0] * hw, base[1] * (1 - lift) + tuck[1] * lift, base[2] * (1 - hw) + tuck[2] * hw)
        d["kR"] = ry(0.3, 0.1, -1)
        d["ftR"] = V(24 * (1 - lift) + 30 * lift, ((ST["ftR"][1] + turn) + 180) % 360 - 180, 0)
    if t > 30 / 30:
        # steering: both hands circle in front as the tornado travels
        k = P.smooth(min(1.0, (t - 34 / 30) / 0.2)) * P.smooth(max(0.0, min(1.0, (70 / 30 - t) / 0.3)))
        ph = 2 * math.pi * (t - 34 / 30) / 0.8
        d["wL"] = d["wL"] + V(0.15 * math.cos(ph), 0.15 * math.sin(ph), 0) * k
        d["wR"] = d["wR"] + V(-0.15 * math.cos(ph), 0.15 * math.sin(ph), 0) * k
    return grounded(d)


GV_SPIN = arm(arm(body(ST, rootP=(0, -0.22, 0.0), waist=(0, 0, 0), neck=(0, 0, 0)), "L", (-2.2, 0.55, -0.6), (0, -1, 0.3), (-1, 0.2, -0.2)),
              "R", (2.2, 0.55, -0.6), (0, -1, 0.3), (1, 0.2, -0.2))
GV_LAND = arm(arm(body(ST, rootP=(0, -0.62, 0.1), rootR=(10, -12, 0), waist=(6, -10, 0), neck=(-8, 12, 0)),
                  "L", (0.2, -0.3, -1.1), (-1, -0.4, 0.3), (0.5, 0.4, -0.7)), "R", (1.3, -0.2, 0.2), (1, -0.4, 0.6), (0, 0.4, -0.9))
# the thrust lands wide, both palms either side of the head (from behind a narrow thrust hides behind the body)
GV_THRUST = arm(arm(body(ST, rootP=(0, -0.55, -0.34), rootR=(10, -4, 0), waist=(10, 12, 0), neck=(-12, -6, 0)),
                    "L", (-1.2, 0.75, -1.5), (-0.8, -0.5, 0.1), (0, 1, -0.2)), "R", (1.2, 0.75, -1.5), (0.8, -0.5, 0.1), (0, 1, -0.2))
GV_STEER = arm(arm(body(GV_THRUST, rootP=(0, -0.5, -0.26)), "L", (-1.0, 0.65, -1.45)), "R", (1.0, 0.65, -1.45))
GVK = [K(0, ST, "windup"), K(6, GV_SPIN), K(22, body(GV_SPIN, rootP=(0, -0.26, 0.0)), "hold"), K(26, GV_LAND, "hold"),
       K(28, body(GV_LAND, rootP=(0, -0.74, 0.12)), "strike"), K(30, GV_THRUST, "snap"), K(31, body(GV_THRUST, rootP=(0, -0.57, -0.38)), "hold"),
       K(36, GV_STEER), K(70, GV_STEER, "hold"), K(82, body(ST, rootP=(0, -0.34, 0))), K(95, ST, "hold")]
s = spec("power:gust:v:1")
GV_POST = posts(jolts((30, 2.8, 0.2)), tremor(31, 70, 0.7), jolts((42, 0.9, 0.08), (54, 0.9, 0.08), (66, 0.9, 0.08)))
clip("Gust_V_Tornado", s["durF"], lambda t: grounded(GV_POST(t, gv(t))), priority="Action2", markers=hit_markers(s, {"Land": 26 / 30}), spec_key="power:gust:v:1",
     note="ultimate: a full turn on the lead foot with the arms out winds up the tornado, a landing coiled low, then "
          "both palms thrust out to send it and the hands circle to steer it")

# ---------------------------------------------------------------- F: Updraft (launch on 9, then the glide)
# Down into a deep crouch with both arms swept low and back, the chest bowed; then the updraft throws the body up:
# the arms sweep up and round overhead as the legs drive straight, and it opens out into the glide.
GF_CROUCH = aim(aim(body(ST, rootP=(0, -0.95, 0.15), rootR=(24, -6, 0), waist=(16, 0, 0), neck=(-22, 0, 0)),
                    "L", (-1.4, -2.0, 4), (-1, 0.3, -0.2), h=(-0.2, -0.3, 1), reach=0.95), "R", (1.4, -2.0, 4), (1, 0.3, -0.2), h=(0.2, -0.3, 1), reach=0.95)
GF_OUT = ua(ua(body(ST, rootP=(0, -0.65, 0.1), rootR=(14, -2, 0), waist=(8, 0, 0), neck=(-14, 0, 0)),
               "R", (1.85, -0.5, -0.2), (1, -0.2, 0.6), (0.4, -0.6, 0.6)), "L", (-1.85, -0.5, -0.2), (-1, -0.2, 0.6), (-0.4, -0.6, 0.6))
GF_UP = aim(aim(body(leg(leg(ST, "L", (-0.55, -2.75, -0.15), (-0.3, 0.2, -1), (35, -8, 0)), "R", (0.55, -2.85, 0.1), (0.3, 0.2, -1), (40, 0, 0)),
                     rootP=(0, 0.1, 0.0), rootR=(-6, 0, 0), waist=(-12, 0, 0), neck=(-18, 0, 0)),
                "L", (-1.2, 6, 0.4), (-1, 0.2, 0.3), 0.2, h=(0, 1, 0)), "R", (1.2, 6, 0.4), (1, 0.2, 0.3), 0.2, h=(0, 1, 0))
move("Gust_F_Updraft", "power:gust:f:1", [
    K(0, AG, "windup"), K(2.5, GF_OUT), K(6, GF_CROUCH, "hold"), K(8, body(GF_CROUCH, rootP=(0, -1.0, 0.17)), "strike"), K(9, GF_UP, "snap"),
    K(14, body(GF_UP, rootP=(0, 0.05, 0))), K(19, in_root(GLIDE), "hold"),
], kind="air", lead={"root": 0.6, "neck": -1.0}, hands="root", post=posts(tremor(5, 8, 0.6), jolts((9, 1.2, 0.08))), extra={"Move": 9 / 30},
    note="a deep crouch with the arms swept low and back, then the updraft throws the body high as the arms sweep up "
         "overhead; it opens out into the glide")

# ---------------------------------------------------------------- the air M1 chain (Gust)
# Reworked 2026-11-04 like the fire chain (c_flame.py) for the gameplay camera behind the fighter: full body and
# light on the feet, a quick step on each strike, the striking hand loaded out wide where the camera sees it and
# whipped round on a circle (Baguazhang: the hands circle, the body turns), landing beside or above the head with the
# chest leaning away, the contact held three frames. 1: the lead hand swings out wide behind and slices in, landing
# left of the head. 2: the back of the rear hand whips out off a wound-up chest, landing out right of the head. 3: both
# palms circle up by the shoulders and push up and out, landing high either side of the head. 4: the spinning hook
# kick. The upper-body copy (_U, made by to_rbxmx) plays over the walk.
from c_flame import lunge  # noqa: E402


def m1(t_hit, amp=1.1):
    return lambda t, d: shake(t - t_hit / 30, d, amp, until=0.09) if t > t_hit / 30 else d


LG = {"root": 1.0, "waist": 0.5, "neck": -1.0}
# 1, the slicing palm (left): the lead hand swings out wide and back by the shoulder as the back winds; then the back
# unwinds and the open hand slices in edge first on a circle, landing beside the head; the rear palm at the elbow
A1_LOAD = ua(ua(body(AG, rootP=(0, -0.42, 0.16), rootR=(2, -2, 0), waist=(4, 26, 4), neck=(-4, -22, -2)),
                "L", (-1.85, 0.75, 0.25), (-1, -0.3, 0.4), (-0.6, 0.5, -0.6)),
             "R", (0.5, 0.05, -1.25), (0.6, -1, 0.2), (-0.3, 0.8, -0.5))
A1_ARC = ua(aim(body(AG, rootP=(0, -0.4, -0.12), rootR=(4, -22, 0), waist=(5, -12, -5), neck=(-5, 30, 3)),
                "L", (-2.8, 1.1, -3.8), (-0.8, -0.9, 0.4), 0.15, h=(1, 0.2, -0.5), reach=0.84),
            "R", (0.75, 0.0, -1.3), (0.6, -1, 0.2), (-0.3, 0.8, -0.5))
A1_HIT = ua(aim(body(AG, rootP=(0, -0.38, -0.36), rootR=(6, -34, 0), waist=(6, -30, -14), neck=(-6, 46, 12)),
                "L", (-1.3, 0.95, -6), (-0.6, -1, 0.2), 0.45, h=(1, 0.1, -0.4)),
            "R", (0.6, 0.05, -1.15), (0.6, -1, 0.2), (-0.3, 0.8, -0.5))
A1_OVER = body(with_(A1_HIT, strL=V(0.6)), rootP=(0, -0.39, -0.4), rootR=(6, -37, 0), waist=(7, -33, -15))
A1_KIME = body(with_(A1_HIT, strL=V(0.42)), rootR=(5, -32, 0), waist=(5, -27, -12))
register("air", 1, body_fn([K(0, AG), K(2.5, A1_LOAD, "hold"), K(4, A1_ARC), K(5, A1_HIT), K(6, A1_OVER, "hold"),
                            K(8, A1_KIME, "hold"), K(S1["durF"], AG, "hold")],
                           steps=lunge(2.5, 5, 7, S1["durF"]), post=m1(5), lead=dict(LG, armR=1.0)),
         S1, hands="root",
         note="the slicing palm: the lead hand swings out wide behind as the back winds, then the back unwinds and the "
              "open hand slices in edge first, landing beside the head on a quick step")

# 2, the turning backhand (right): the chest winds hard right with the rear hand across the body by the left hip; then
# the back whips round and the back of the hand flies out on a wide circle, landing out right of the head
A2_LOAD = ua(ua(body(AG, rootP=(0, -0.44, 0.16), rootR=(3, -36, 0), waist=(2, -40, 4), neck=(-2, 50, -4)),
                "R", (-0.35, -0.2, -1.35), (0.6, -0.8, -0.3), (-0.8, 0.3, -0.4)),
             "L", (-0.9, 0.25, -1.2), (-0.6, -1, 0.1), (0.3, 0.8, -0.5))
A2_ARC = ua(aim(body(AG, rootP=(0, -0.44, -0.08), rootR=(5, -10, 0), waist=(4, 8, 6), neck=(-4, 6, -4)),
                "R", (2.2, 0.6, -4.2), (0.6, -0.8, 0.4), 0.15, h=(1, 0.2, -0.3), reach=0.84),
            "L", (-0.8, 0.2, -1.15), (-0.6, -1, 0.2), (0.3, 0.7, -0.6))
A2_HIT = ua(aim(body(AG, rootP=(0, -0.46, -0.4), rootR=(8, 18, 0), waist=(6, 34, 14), neck=(-8, -40, -12)),
                "R", (2.3, 1.05, -5.5), (0.6, -0.6, 0.4), 0.45, h=(1, 0.2, -0.2)),
            "L", (-0.75, 0.2, -1.1), (-0.6, -1, 0.2), (0.3, 0.7, -0.6))
A2_OVER = body(with_(A2_HIT, strR=V(0.6)), rootP=(0, -0.47, -0.44), rootR=(8, 21, 0), waist=(7, 37, 15))
A2_KIME = body(with_(A2_HIT, strR=V(0.42)), rootR=(7, 16, 0), waist=(5, 30, 12))
register("air", 2, body_fn([K(0, AG), K(2.5, A2_LOAD, "hold"), K(4, A2_ARC), K(5, A2_HIT), K(6, A2_OVER, "hold"),
                            K(9, A2_KIME, "hold"), K(S2["durF"], AG, "hold")],
                           steps=lunge(2.5, 5, 8, S2["durF"], dz=-0.4), post=m1(5), lead=dict(LG, armR=1.0)),
         S2, hands="root",
         note="the turning backhand: the chest winds hard right with the rear hand across the body, then the back whips "
              "round and the back of the hand flies out on a wide circle, landing out beside the head")

# 3, the rising gust (both palms): both hands circle down and back up by the shoulders as the chest leans away; then
# both palms push up and out together, landing high either side of the head, fingers up
A3_LOAD = ua(ua(body(AG, rootP=(0, -0.58, 0.18), rootR=(-2, -6, 0), waist=(-12, -4, 0), neck=(6, 4, 0)),
                "L", (-1.9, 0.85, 0.3), (-1, 0.2, 0.4), (0, 1, 0.2)),
             "R", (1.9, 0.85, 0.3), (1, 0.2, 0.4), (0, 1, 0.2))
A3_ARC = palm(palm(body(AG, rootP=(0, -0.5, -0.12), rootR=(4, -8, 0), waist=(2, -4, 0), neck=(-2, 6, 0)),
                   "L", (-2.5, 2.2, -3.4), (-0.9, -0.6, 0.3), 0.15, reach=0.84),
              "R", (2.5, 2.2, -3.4), (0.9, -0.6, 0.3), 0.15, reach=0.84)
A3_HIT = palm(palm(body(AG, rootP=(0, -0.3, -0.38), rootR=(4, -10, 0), waist=(-4, -6, 0), neck=(2, 8, 0)),
                   "L", (-1.45, 3.4, -6), (-0.9, -0.6, 0.1), 0.45),
              "R", (1.45, 3.4, -6), (0.9, -0.6, 0.1), 0.45)
A3_OVER = body(with_(A3_HIT, strL=V(0.6), strR=V(0.6)), rootP=(0, -0.28, -0.42), waist=(-6, -7, 0))
A3_KIME = with_(A3_HIT, strL=V(0.42), strR=V(0.42))
register("air", 3, body_fn([K(0, AG), K(2.5, A3_LOAD, "hold"), K(4, A3_ARC), K(5, A3_HIT), K(6, A3_OVER, "hold"),
                            K(9, A3_KIME, "hold"), K(S3["durF"], AG, "hold")],
                           steps=lunge(2.5, 5, 9, S3["durF"], dz=-0.4), post=m1(5), lead=LG),
         S3, hands="root",
         note="the rising gust: both hands circle up by the shoulders as the chest leans away, then both palms push up "
              "and out together, landing high either side of the head")
AS = stance()


def a4(t):
    """Finisher: a spinning hook kick. The weight shifts onto the lead foot and the body turns a full circle on
    its ball (the left hip kept over it), the head spotting the target ahead of the turn; the rear leg swings out
    straight at head height and hooks through the target three quarters of the way round."""
    d = P.interp(A4K, t)
    turn = P.curve([(0, 0), (3 / 30, -30), (7 / 30, -262), (9 / 30, -320), (12 / 30, -360, "hold"), (S4["durF"] / 30, -360)], t)
    lift = P.curve([(0, 0), (3 / 30, 0.25), (5.5 / 30, 1.0), (9 / 30, 1.0), (12 / 30, 0.3), (15 / 30, 0, "hold"), (S4["durF"] / 30, 0)], t)
    w = P.curve([(0, 0), (3 / 30, 1.0, "hold"), (11 / 30, 1.0), (15 / 30, 0, "hold"), (S4["durF"] / 30, 0)], t)
    a = math.radians(turn)
    c, s = math.cos(a), math.sin(a)

    def ry(x, y, z):
        return V(x * c + z * s, y, -x * s + z * c)

    def wrap(y):
        return (y + 180) % 360 - 180

    yaw = AS["rootR"][1] + turn
    d["rootR"] = V(d["rootR"][0], wrap(yaw), d["rootR"][2])
    pivot = V(-0.42, 0, -0.5)                      # the left hip stays over the ball of the lead foot
    orbit = pivot - ry(-0.5, 0, 0)
    d["rootP"] = V(d["rootP"][0] * (1 - w) + orbit[0] * w, d["rootP"][1], d["rootP"][2] * (1 - w) + orbit[2] * w)
    d["aL"] = V(-0.42, ANKLE_Y, -0.62)              # flat: the R15 foot sits under the ankle, so it turns in place
    d["ftL"] = V(0, wrap(AS["ftL"][1] + turn), 0)
    hip = d["rootP"] + V(0, -1, 0) + ry(0.5, 0, 0)
    kick = hip + ry(0.94, 0.34, 0.0) * 1.86
    hw = max(0.0, (lift - 0.15) / 0.85)            # the foot rises before it travels, and lands straight down
    d["aR"] = V(AS["aR"][0] * (1 - hw) + kick[0] * hw, AS["aR"][1] * (1 - lift) + kick[1] * lift, AS["aR"][2] * (1 - hw) + kick[2] * hw)
    d["kR"] = ry(0.3, 0.1 + 0.9 * lift, -1)
    d["ftR"] = V(24 * (1 - lift), wrap(AS["ftR"][1] + turn), 0)
    spot = -38 * P.smooth(max(0.0, min(1.0, (-turn - 40) / 90))) * (1 - P.smooth(max(0.0, min(1.0, (-turn - 250) / 80))))
    d["neck"] = d["neck"] + V(0, spot, 0)
    return grounded(d)


A4K = [K(0, AS, "windup"), K(5, arm(arm(body(AS, rootP=(0, -0.2, 0.0), waist=(0, 0, 10), neck=(0, 0, -8)), "L", (-1.4, 0.6, -0.6), (-1, -0.5, 0)),
                                   "R", (1.4, 0.6, -0.6), (1, -0.5, 0))),
       K(9, arm(arm(body(AS, rootP=(0, -0.15, 0.0), waist=(-4, 0, 14), neck=(2, 0, -10)), "L", (-1.4, 0.5, -0.7), (-1, -0.5, 0)), "R", (1.3, 0.3, -0.7), (1, -0.5, 0)), "hold"),
       K(15, body(AS, rootP=(0, -0.36, 0.05))), K(S4["durF"], AS, "hold")]
register("air", 4, a4, S4, note="finisher: a spinning hook kick, a full turn on the lead foot")

# ---------------------------------------------------------------- Sky Step (mid-air jumps) for air
# An air Shaper rides a swirl of air up. The first jump: a spin, one full turn about the body's axis with both arms
# out wide and the knees tucked (the swirl winding up under it), then open. The second: a tucked back flip.
SKA_SPIN = arm(arm(body(leg(leg(AWS, "L", (-0.55, A + 1.0, -0.35), (-0.3, 0.3, -1), (25, 0, 0)), "R", (0.55, A + 0.8, -0.2), (0.3, 0.3, -1), (25, 0, 0)),
                        rootP=(0, 0.2, 0), rootR=(4, 0, 0), waist=(0, 0, 0), neck=(-6, 0, 0)),
                   "R", (2.3, 0.75, -0.35), (0, -1, 0.3), (1, 0.2, -0.1)), "L", (-2.3, 0.75, -0.35), (0, -1, 0.3), (-1, 0.2, -0.1))
SKA_TUCK = arm(arm(body(leg(leg(AWS, "L", (-0.58, A + 1.35, -0.45), (-0.3, 0.3, -1), (20, 0, 0)), "R", (0.58, A + 1.3, -0.35), (0.3, 0.3, -1), (25, 0, 0)),
                        rootP=(0, 0.25, 0), rootR=(10, 0, 0), waist=(8, 0, 0), neck=(-12, 0, 0)),
                   "R", (1.4, -0.3, -1.1), (1, -0.4, 0.3), (0.2, -0.4, -1)), "L", (-1.4, -0.3, -1.1), (-1, -0.4, 0.3), (-0.2, -0.4, -1))
SKA_OPEN = arm(arm(body(leg(leg(AWS, "L", (-0.5, A + 0.45, -0.55), (-0.2, 0.1, -1), (15, 0, 0)), "R", (0.5, A + 0.6, 0.4), (0.2, 0.1, -1), (25, 0, 0)),
                        rootP=(0, 0.05, 0), rootR=(4, 0, 0), waist=(2, 0, 0), neck=(-4, 0, 0)),
                   "R", (2.2, 0.4, -0.7), (0.2, -1, 0.3), (1, 0.2, -0.3)), "L", (-2.2, 0.4, -0.7), (-0.2, -1, 0.3), (-1, 0.2, -0.3))
SKA_KEYS = [K(0, SKA_TUCK, "strike"), K(2, SKA_SPIN), K(10, SKA_SPIN, "hold"), K(14, SKA_OPEN, "hold")]


def ska(t):
    d = P.interp(SKA_KEYS, t)
    turn = P.curve([(0, 0), (1 / 30, 0), (10 / 30, 360, "hold"), (14 / 30, 360)], t)
    a = math.radians(turn)
    c, sn = math.cos(a), math.sin(a)

    def ry(v):
        return V(v[0] * c + v[2] * sn, v[1], -v[0] * sn + v[2] * c)

    d["rootR"] = V(d["rootR"][0], (d["rootR"][1] + turn + 180) % 360 - 180, d["rootR"][2])
    for side in ("L", "R"):
        d["a" + side] = ry(d["a" + side])
        d["k" + side] = ry(d["k" + side])
        d["ft" + side] = V(d["ft" + side][0], (d["ft" + side][1] + turn + 180) % 360 - 180, d["ft" + side][2])
    return d


clip("SkyStep_Air", 14, ska, kind="air", hands="ut", markers={"Move": 0.0, "Burst": 1 / 30, "End": 14 / 30},
     note="a spin up a swirl of air: a quick tuck, then one full turn about the body with both arms out wide and the "
          "knees tucked, then open")

# the second air jump: a tucked back flip (one turn backward), hands on the shins
SKA_BALL = arm(arm(body(leg(leg(AWS, "L", (-0.6, A + 1.6, -0.75), (-0.5, 0.3, -1), (30, 0, 0)), "R", (0.6, A + 1.55, -0.6), (0.5, 0.3, -1), (30, 0, 0)),
                        rootP=(0, 0.3, 0), rootR=(18, 0, 0), waist=(20, 0, 0), neck=(-6, 0, 0)),
                   "R", (0.75, -0.75, -1.15), (1, 0, 0.3), (0, -0.5, -0.8)), "L", (-0.75, -0.75, -1.15), (-1, 0, 0.3), (0, -0.5, -0.8))
SKA_FLIP = [body(SKA_BALL, spin=(-a, 0, 0)) for a in (0, 120, 240, 360)]
clip("SkyStep_Air2", 16, body_fn([
    K(0, SKA_TUCK, "strike"), K(2, SKA_FLIP[0], "linear"), K(5.5, SKA_FLIP[1], "linear"), K(9, SKA_FLIP[2], "linear"),
    K(12, SKA_FLIP[3]), K(16, body(SKA_OPEN, spin=(-360, 0, 0)), "hold"),
], lead={"neck": -1.0}), kind="air", hands="ut", markers={"Move": 0.0, "Burst": 1 / 30, "End": 16 / 30},
     note="the second jump: a tucked back flip off a swirl of air, then open")
