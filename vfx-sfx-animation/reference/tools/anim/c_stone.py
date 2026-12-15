"""Stone's Z X C V F, its rock surf ride, the earth M1 chain and the earth Sky Step (bible Sections 5, 15 and 16):
Hung Gar, the way the show's earth Shapers move. Low and rooted: the knee lifts and the foot stamps before the
earth answers, horse-stance punches and double palms, a heavy load and a sharp settle (Root). Authored like Flame
(art/anim/c_flame.py, docs/ANIM_VFX_GUIDE.md): hands in HumanoidRootPart space, the hips leading the chest, the
chest coiling the other way before each strike and whipping through it, full reach and a stretch on contact, a
hard jolt where the foot lands.
"""
import math

from lib import K, V, ANKLE_Y, arm, body, clip, grounded, guard, hit_markers, leg, shake, spec, square, stance, with_
from c_powers import LEAD, ST, body_fn, jolts, move, posts, tremor
from c_elements import S1, S2, S3, S4, register
from c_flame import aim, hip, in_root, ua
import pose as P

A = ANKLE_Y

# The earth guard: the orthodox stance a little lower, both fists up in front of the chest (bridge hands), the
# lead forearm forward.
SG = in_root(with_(stance(rootP=(0, -0.42, 0.05)), wL=V(-0.4, 0.4, -1.45), pL=V(-0.7, -1, 0.1), hL=V(0.1, 0.5, -0.9),
                   wR=V(0.45, 0.25, -1.25), pR=V(0.7, -1, 0.2), hR=V(-0.1, 0.5, -0.9)))
HORSE_L, HORSE_R = V(-1.05, A, -0.1), V(1.05, A, 0.12)
STAMP_L = V(-0.62, A, -1.35)    # the lead foot stamped down a long step in
BOW = V(-0.5, A, -1.55)


def horse(d, rootP=(0, -0.82, 0.05), rootR=(8, 0, 0)):
    """d's upper body over a wide, low horse stance (knees out)."""
    return body(leg(leg(d, "L", HORSE_L, (-1, 0.1, -0.5), (0, 22, 0)), "R", HORSE_R, (1, 0.1, -0.5), (0, -22, 0)),
                rootP=rootP, rootR=rootR)


# ---------------------------------------------------------------- Z: Rock Punch (melee, contact on 9)
# The lead knee lifts high as the chest coils right (rear fist chambered at the hip, the lead forearm up): the
# load. The foot stamps down a long step in on 7 (the earth answers: a rock bursts up), the body drops low, then
# the chest whips round and the rear fist drives straight through it on 9 as the lead fist pulls to the hip.
RZ_LIFT = hip(ua(body(leg(SG, "L", (-0.45, A + 1.2, -0.75), (-0.2, 0.5, -1), (10, -10, 0)),
                      rootP=(0, -0.1, 0.18), rootR=(-2, -30, 0), waist=(0, -26, 0), neck=(0, 50, 0)),
                 "L", (-0.35, 0.65, -1.3), (-0.7, -1, 0.1), (0.1, 0.6, -0.8)), "R")
RZ_STAMP = hip(ua(body(SG, rootP=(0, -0.82, -0.3), rootR=(10, -24, 0), waist=(6, -28, 0), neck=(-8, 46, 0)),
                  "L", (-0.45, 0.45, -1.45), (-0.7, -1, 0.1), (0.1, 0.6, -0.8)), "R")
RZ_HIT = hip(aim(body(SG, rootP=(0, -0.84, -0.5), rootR=(12, 6, 0), waist=(8, 34, 0), neck=(-10, -34, 0)),
                 "R", (0.05, 0.0, -6), (0.6, -1, 0.1), 0.5), "L")
RZ_OVER = body(with_(RZ_HIT, strR=V(0.6)), rootP=(0, -0.86, -0.54), waist=(9, 38, 0))
RZ_SET = with_(RZ_HIT, strR=V(0.35))
RZ_BACK = ua(ua(body(SG, rootP=(0, -0.6, -0.2), rootR=(8, -6, 0), waist=(4, 8, 0), neck=(-6, 4, 0)),
                "R", (0.6, 0.3, -1.3), (0.7, -1, 0.2), (-0.1, 0.5, -0.9)), "L", (-0.45, 0.4, -1.35), (-0.7, -1, 0.1), (0.1, 0.5, -0.9))
move("Stone_Z_RockPunch", "power:stone:z:1", [
    K(0, SG, "windup"), K(4, RZ_LIFT, "hold"), K(7, RZ_STAMP, "strike"), K(9, RZ_HIT, "strike"), K(10, RZ_OVER, "hold"),
    K(12, RZ_SET, "hold"), K(16, RZ_BACK), K(22, SG, "hold"),
], steps={"L": (LEAD, [(4, 7, STAMP_L), (15, 20, LEAD)], 0.05)},
    lead={"root": 1.0, "waist": 0.5, "neck": -1.0}, hands="root",
    post=jolts((7, 1.8, 0.12), (9, 1.4, 0.1)), extra={"Stomp": 7 / 30},
    note="Hung Gar: the lead knee lifts high as the chest coils (the rear fist at the hip), the foot stamps down a "
         "long step in and the body drops, then the chest whips round and the rear fist drives straight through")

# ---------------------------------------------------------------- X: Boulder Toss (projectile, release on 9)
# Down into a deep horse stance with both palms scooping low under the ground (the boulder heaves up on 4),
# lift it up to the chest on the palms as the legs drive, draw it in tight against the chest (the load), then
# step into the bow stance and shove it out with both palms on 9.
RX_SCOOP = ua(ua(horse(SG, (0, -1.0, 0.1), (20, 0, 0)), "L", (-0.6, -1.3, -1.1), (-1, -0.3, 0.3), (0.2, -0.3, -0.9)),
              "R", (0.6, -1.3, -1.1), (1, -0.3, 0.3), (-0.2, -0.3, -0.9))
RX_SCOOP = body(RX_SCOOP, waist=(20, 0, 0), neck=(-16, 0, 0))
RX_LIFT = ua(ua(horse(SG, (0, -0.62, 0.12), (2, 0, 0)), "L", (-0.65, 0.35, -1.45), (-1, -0.4, 0.2), (0.2, 1, -0.2)),
             "R", (0.65, 0.35, -1.45), (1, -0.4, 0.2), (-0.2, 1, -0.2))
RX_LIFT = body(RX_LIFT, waist=(-6, 0, 0), neck=(-4, 0, 0))
RX_DRAW = ua(ua(horse(SG, (0, -0.7, 0.2), (0, -8, 0)), "L", (-0.75, 0.25, -1.1), (-1, -0.6, 0.2), (0.2, 1, -0.3)),
             "R", (0.75, 0.25, -1.1), (1, -0.6, 0.2), (-0.2, 1, -0.3))
RX_DRAW = body(RX_DRAW, waist=(-8, -6, 0), neck=(-2, 8, 0))
RX_HIT = aim(aim(body(SG, rootP=(0, -0.8, -0.55), rootR=(14, 0, 0), waist=(12, 0, 0), neck=(-16, 0, 0)),
                 "L", (-0.65, 0.35, -6), (-0.9, -0.6, 0.1), 0.5, h=(0, 1, -0.3)), "R", (0.65, 0.35, -6), (0.9, -0.6, 0.1), 0.5, h=(0, 1, -0.3))
RX_OVER = body(with_(RX_HIT, strL=V(0.6), strR=V(0.6)), rootP=(0, -0.82, -0.6), waist=(14, 0, 0))
RX_SET = with_(RX_HIT, strL=V(0.3), strR=V(0.3))
move("Stone_X_BoulderToss", "power:stone:x:1", [
    K(0, SG, "windup"), K(4, RX_SCOOP, "hold"), K(6.5, RX_LIFT), K(8, RX_DRAW, "strike"), K(9, RX_HIT), K(10, RX_OVER, "hold"),
    K(12, RX_SET, "hold"), K(17, body(RX_SET, rootP=(0, -0.55, -0.2))), K(22, SG, "hold"),
], steps={"L": (LEAD, [(1, 4, HORSE_L), (7, 9, BOW), (16, 20, LEAD)], 0.3), "R": (ST["aR"], [(1, 4, HORSE_R), (16, 21, ST["aR"])], 0.3)},
    lead={"root": 1.0, "waist": 0.5, "neck": -1.0}, hands="root",
    post=jolts((4, 1.0, 0.08), (9, 1.8, 0.14)), extra={"Lift": 4 / 30},
    note="double palms: down into a deep horse stance to scoop the boulder up out of the ground, lift it to the chest "
         "on the palms, draw it in tight, then step and shove it out with both hands")

# ---------------------------------------------------------------- C: Stone Wall (self, the wall on 9)
# The right knee lifts as both palms press down low over the ground and the chest bows (the load); the foot stamps
# into the horse stance on 8, and both palms heave up explosively to the shoulders, palms up, as the chest lifts:
# the wall comes up out of the ground in front. Held braced, then back.
RC_PRESS = ua(ua(body(leg(SG, "R", (0.85, A + 1.15, 0.0), (1, 0.4, -0.6), (10, -22, 0)), rootP=(-0.15, -0.35, 0.05), rootR=(10, 0, 6),
                      waist=(14, 0, -4), neck=(-12, 0, 0)),
                 "L", (-0.75, -1.1, -1.0), (-1, -0.2, 0.3), (0, -0.6, -0.8)), "R", (0.75, -1.1, -1.0), (1, -0.2, 0.3), (0, -0.6, -0.8))
RC_STAMP = ua(ua(horse(SG, (0, -0.95, 0.06), (16, 0, 0)), "L", (-0.8, -1.2, -1.05), (-1, -0.2, 0.3), (0, -0.6, -0.8)),
              "R", (0.8, -1.2, -1.05), (1, -0.2, 0.3), (0, -0.6, -0.8))
RC_STAMP = body(RC_STAMP, waist=(16, 0, 0), neck=(-14, 0, 0))
RC_HEAVE = aim(aim(horse(SG, (0, -0.7, 0.0), (-2, 0, 0)), "L", (-1.6, 4, -4), (-1, -0.4, 0.2), 0.3, h=(0, 1, 0.2)),
               "R", (1.6, 4, -4), (1, -0.4, 0.2), 0.3, h=(0, 1, 0.2))
RC_HEAVE = body(RC_HEAVE, waist=(-12, 0, 0), neck=(-10, 0, 0))
RC_HOLD = body(with_(RC_HEAVE, strL=V(0.2), strR=V(0.2)), rootP=(0, -0.74, 0.0), waist=(-10, 0, 0))
move("Stone_C_StoneWall", "power:stone:c:1", [
    K(0, SG, "windup"), K(5, RC_PRESS, "hold"), K(8, RC_STAMP, "strike"), K(9, RC_HEAVE, "snap"), K(10.5, RC_HOLD, "hold"),
    K(15, RC_HOLD, "hold"), K(22, SG, "hold"),
], steps={"R": (ST["aR"], [(5, 8, HORSE_R), (17, 21, ST["aR"])], 0.0), "L": (LEAD, [(6, 8, HORSE_L), (16, 20, LEAD)], 0.3)},
    lead={"root": 0.6, "waist": 0.3, "neck": -1.0}, hands="root",
    post=posts(jolts((8, 2.2, 0.15), (9, 1.0, 0.08)), tremor(11, 15, 0.6)), extra={"Stomp": 8 / 30},
    note="the right knee lifts as both palms press down low, the foot stamps into the horse stance and both palms heave "
         "up to the shoulders: the wall comes up out of the ground")

# ---------------------------------------------------------------- V: Pillar Barrage (ultimate, punches from 30)
# The right knee lifts high with both arms spread wide (balanced on the left leg, the chest open), held with a
# live tremor while the ground rumbles; the foot stamps into the horse stance on 26 (both fists to the hips),
# then six alternating horse-stance punches drive the pillars out along the line, each with the chest twisting
# into it and the other fist snapping back to the hip.
RV_KNEE = aim(aim(body(leg(SG, "R", (0.95, A + 1.55, -0.2), (1, 0.5, -0.4), (10, -24, 0)), rootP=(-0.18, -0.25, 0.05), rootR=(2, 0, 10),
                       waist=(-4, 0, -6), neck=(-6, 0, 4)),
                  "L", (-5, 0.9, -0.6), (0, -1, 0.3), h=(-1, 0.2, -0.2)), "R", (5, 0.9, -0.6), (0, -1, 0.3), h=(1, 0.2, -0.2))
RV_KNEE2 = body(RV_KNEE, rootP=(-0.18, -0.2, 0.05), waist=(-6, 0, -6))
RV_SET = hip(hip(horse(SG, (0, -0.92, 0.04), (10, 0, 0)), "L"), "R")
RV_SET = body(RV_SET, waist=(8, 0, 0), neck=(-8, 0, 0))
PUNCH = [30 + i * 3.6 for i in range(6)]


def rv_punch(side, f):
    """One horse-stance punch landing on frame f: the chest twists into it a frame ahead, the fist lands at full
    reach, the other fist snaps back to the hip; halfway the punching fist passes out beside the chest."""
    other = "L" if side == "R" else "R"
    x = 1 if side == "R" else -1
    mid = ua(hip(body(RV_SET, waist=(6, 6 * x, 0), neck=(-6, -6 * x, 0)), other), side, (0.95 * x, 0.2, -1.3), (0.8 * x, -0.6, 0.4), (0, 0.2, -1))
    p = hip(aim(body(RV_SET, rootP=(0, -0.93, -0.1), waist=(8, 20 * x, 0), neck=(-8, -18 * x, 0)), side, (0.2 * x, 0.15, -6), (0.7 * x, -1, 0.1), 0.45), other)
    return [K(f - 1.8, mid), K(f, p, "strike")]


rv_keys = [K(0, SG, "windup"), K(12, RV_KNEE, "hold"), K(22, RV_KNEE2, "hold"), K(26, RV_SET, "strike"), K(28, RV_SET, "hold")]
for i, f in enumerate(PUNCH):
    rv_keys += rv_punch("R" if i % 2 == 0 else "L", f)
rv_keys += [K(PUNCH[-1] + 2, body(RV_SET, rootP=(0, -0.92, -0.08)), "hold"), K(56, RV_SET, "hold"), K(68, SG, "hold")]
move("Stone_V_PillarBarrage", "power:stone:v:1", rv_keys,
     steps={"R": (ST["aR"], [(1, 12, (0.95, A + 1.55, -0.2)), (22, 26, HORSE_R), (60, 65, ST["aR"])], 0.0),
            "L": (LEAD, [(3, 8, HORSE_L), (59, 64, LEAD)], 0.3)},
     lead={"root": 1.0, "waist": 0.5, "neck": -1.0}, hands="root", priority="Action2",
     post=posts(tremor(12, 25, 0.8), jolts((26, 2.6, 0.22), *[(f, 1.2, 0.08) for f in PUNCH])),
     extra={"Stomp": 26 / 30, **{f"Punch{i + 1}": f / 30 for i, f in enumerate(PUNCH)}},
     note="ultimate: the knee lifts high with the arms spread, held while the ground rumbles, the stamp into the horse "
          "stance shakes the ground, then six alternating punches drive the pillars out along the line")

# ---------------------------------------------------------------- F: Rock Surf (ride from 9)
# A stamp raises the slab under the feet: the right knee lifts with the arms out, the foot stamps on 8, and the
# body drops into the rock-surf crouch, both palms down pushing the earth along (Stone_RockSurfLoop carries on).
SQ = square()
ROCK = arm(arm(body(SQ, rootP=(0, -0.72, 0.05), rootR=(14, 0, 0), waist=(10, 0, 0), neck=(-16, 0, 0)),
               "L", (-1.2, -0.5, -0.7), (-1, -0.4, 0.3), (0, -0.6, -0.8)), "R", (1.2, -0.5, -0.7), (1, -0.4, 0.3), (0, -0.6, -0.8))
RF_LIFT = arm(arm(body(leg(SQ, "R", (0.95, A + 1.0, -0.1), (1, 0.4, -0.5), (0, -22, 0)), rootP=(-0.14, -0.3, 0.05), rootR=(2, 0, 8)),
                  "L", (-1.8, 0.6, -0.6), (-1, -0.6, 0.2), (-0.6, 0.2, -0.6)), "R", (1.8, 0.6, -0.6), (1, -0.6, 0.2), (0.6, 0.2, -0.6))
RF_STAMP = arm(arm(body(SQ, rootP=(0, -0.85, 0.05), rootR=(16, 0, 0), waist=(12, 0, 0), neck=(-16, 0, 0)),
                   "L", (-1.1, -0.85, -0.6), (-1, -0.3, 0.3), (0, -0.7, -0.6)), "R", (1.1, -0.85, -0.6), (1, -0.3, 0.3), (0, -0.7, -0.6))
move("Stone_F_RockSurf", "power:stone:f:1", [
    K(0, SQ, "windup"), K(5, RF_LIFT, "hold"), K(8, RF_STAMP, "strike"), K(10, with_(RF_STAMP, rootP=V(0, -0.9, 0.05)), "hold"),
    K(14, body(ROCK, rootP=(0, -0.62, 0.05))), K(19, ROCK, "hold"),
], steps={"R": (SQ["aR"], [(1, 5, (0.95, A + 1.0, -0.1)), (5, 8, SQ["aR"])], 0.0)}, post=jolts((8, 2.0, 0.14)),
    extra={"Ride": 9 / 30, "Stomp": 8 / 30},
    note="the right knee lifts with the arms out and stamps: the slab rises under the feet; down into the rock-surf "
         "crouch (Stone_RockSurfLoop carries on)")


def rock_loop(t):
    """Riding the slab: a wide crouch, both palms pushing the earth along in turns, a heavy bob on each push."""
    a = 2 * math.pi * t / 0.9
    d = with_(ROCK)
    d["rootP"] = d["rootP"] + V(0, -0.07 * (1 + math.sin(2 * a)) / 2, 0)
    d["waist"] = d["waist"] + V(3 * math.sin(2 * a), 8 * math.sin(a), 0)
    d["wL"] = d["wL"] + V(0, -0.25 * math.sin(a), 0.4 * math.sin(a))
    d["wR"] = d["wR"] + V(0, 0.25 * math.sin(a), -0.4 * math.sin(a))
    return grounded(d)


clip("Stone_RockSurfLoop", 27, rock_loop, loop=True, priority="Movement", note="riding the slab (plays while the rock surf lasts)")

# ---------------------------------------------------------------- the earth M1 chain (Stone)
# Upper body over the legs' own walk or idle; the chest does all the turning (big twists). A lead tiger-claw palm
# (1), the rear straight from the hip (2), an overhead hammer fist dropped like a rock (3); the finisher (4) lifts
# the knee and stamps into the horse stance behind a double palm.
UG = in_root(guard(waist=(6, -10, 0), neck=(-6, 10, 0), wL=(-0.4, 0.4, -1.45), pL=(-0.7, -1, 0.1), hL=(0.1, 0.5, -0.9),
                   wR=(0.45, 0.25, -1.25), pR=(0.7, -1, 0.2), hR=(-0.1, 0.5, -0.9)))


def m1(t_hit, amp=1.2):
    return lambda t, d: shake(t - t_hit / 30, d, amp, until=0.1) if t > t_hit / 30 else d


E1_LOAD = hip(ua(body(UG, waist=(10, 18, 0), neck=(-8, -16, 0)), "L", (-1.1, 0.75, -0.55), (-0.9, -0.6, 0.4), (0.2, 0.7, -0.6)), "R")
E1_HIT = hip(aim(body(UG, waist=(12, -40, 0), neck=(-10, 38, 0)), "L", (-0.05, 0.35, -6), (-0.7, -1, 0.1), 0.5, h=(0, 0.8, -0.6)), "R")
E1_OVER = body(with_(E1_HIT, strL=V(0.6)), waist=(14, -44, 0))
register("earth", 1, body_fn([K(0, UG, "windup"), K(3, E1_LOAD, "strike"), K(5, E1_HIT), K(6, E1_OVER, "hold"), K(8, E1_HIT, "hold"),
                              K(S1["durF"], UG, "hold")], post=m1(5), lead={"waist": 1.0, "neck": -1.0}),
         S1, keyed="upper", hands="root",
         note="a tiger-claw palm: the lead hand drawn back by the shoulder as the chest coils, then the chest whips round "
              "and the palm drives out at full reach, the rear fist at the hip")
E2_LOAD = ua(hip(body(UG, waist=(8, -40, 0), neck=(-6, 38, 0)), "R"), "L", (-0.4, 0.5, -1.6), (-0.7, -1, 0.1), (0.1, 0.5, -0.9))
E2_HIT = hip(aim(body(UG, waist=(12, 46, 0), neck=(-10, -44, 0)), "R", (0.0, 0.25, -6), (0.6, -1, 0.1), 0.55), "L")
E2_OVER = body(with_(E2_HIT, strR=V(0.62)), waist=(14, 50, 0))
register("earth", 2, body_fn([K(0, UG, "windup"), K(3, E2_LOAD, "strike"), K(5, E2_HIT), K(6, E2_OVER, "hold"), K(8, E2_HIT, "hold"),
                              K(S2["durF"], UG, "hold")], post=m1(5), lead={"waist": 1.0, "neck": -1.0}),
         S2, keyed="upper", hands="root",
         note="the arrow punch: the chest coils right with the rear fist at the hip and the lead hand out, then whips round "
              "and the rear fist drives straight through as the lead pulls to the hip")
E3_UP = hip(ua(body(UG, waist=(-14, -22, 0), neck=(10, 20, 0)), "R", (1.0, 1.75, 0.25), (1, 0.2, 0.5), (0, 1, 0.3)), "L")
E3_HIT = hip(aim(body(UG, waist=(26, 22, 0), neck=(-20, -20, 0)), "R", (0.2, -1.4, -5), (0.8, 0.2, 0.4), 0.4, h=(0, -0.6, -1)), "L")
E3_OVER = body(with_(E3_HIT, strR=V(0.5)), waist=(29, 24, 0))
register("earth", 3, body_fn([K(0, UG, "windup"), K(3, E3_UP, "strike"), K(5, E3_HIT), K(6, E3_OVER, "hold"), K(8.5, E3_HIT, "hold"),
                              K(S3["durF"], UG, "hold")], post=m1(5, 1.6), lead={"waist": 1.0, "neck": -1.0}),
         S3, keyed="upper", hands="root",
         note="a hammer fist: raised high over the shoulder as the chest leans back and coils, then dropped like a rock as "
              "the chest bows and twists down into it")
ES = in_root(with_(square(rootP=(0, -0.55, 0.05)), wL=V(-0.45, 0.35, -1.3), pL=V(-0.7, -1, 0.1), hL=V(0.1, 0.5, -0.9),
                   wR=V(0.45, 0.35, -1.3), pR=V(0.7, -1, 0.1), hR=V(-0.1, 0.5, -0.9)))
E4_LIFT = ua(ua(body(leg(ES, "L", (-0.95, A + 1.25, -0.15), (-1, 0.4, -0.4), (10, 20, 0)), rootP=(0.15, -0.3, 0.05), rootR=(2, 6, -10), waist=(0, 8, 6), neck=(0, -10, 0)),
                "L", (-1.3, 0.3, -0.7), (-1, -0.5, 0.3), (0, 0.7, -0.7)), "R", (1.3, 0.3, -0.7), (1, -0.5, 0.3), (0, 0.7, -0.7))
E4_DRAW = ua(ua(horse(ES, (0, -0.85, 0.08), (8, 0, 0)), "L", (-0.8, 0.1, -0.9), (-1, -0.6, 0.2), (0.2, 1, -0.3)), "R", (0.8, 0.1, -0.9), (1, -0.6, 0.2), (-0.2, 1, -0.3))
E4_HIT = aim(aim(horse(ES, (0, -0.9, -0.2), (14, 0, 0)), "L", (-0.65, 0.2, -6), (-0.9, -0.6, 0.1), 0.5, h=(0, 1, -0.3)),
             "R", (0.65, 0.2, -6), (0.9, -0.6, 0.1), 0.5, h=(0, 1, -0.3))
E4_HIT = body(E4_HIT, waist=(10, 0, 0), neck=(-14, 0, 0))
E4_OVER = body(with_(E4_HIT, strL=V(0.62), strR=V(0.62)), rootP=(0, -0.92, -0.24), waist=(12, 0, 0))
register("earth", 4, body_fn([
    K(0, ES, "windup"), K(4, E4_LIFT, "hold"), K(6, E4_DRAW, "strike"), K(7, E4_HIT, "strike"), K(8, E4_OVER, "hold"), K(10, E4_HIT, "hold"),
    K(16, body(ES, rootP=(0, -0.62, 0.02))), K(S4["durF"], ES, "hold"),
], steps={"L": (ES["aL"], [(1, 4, (-0.95, A + 1.25, -0.15)), (4, 6, HORSE_L), (15, 19, ES["aL"])], 0.0),
          "R": (ES["aR"], [(5, 6.5, HORSE_R), (16, 20, ES["aR"])], 0.3)},
    post=lambda t, d: shake(t - 6 / 30, d, 2.2, until=0.18) if t > 6 / 30 else d, lead={"root": 1.0, "waist": 0.5, "neck": -1.0}),
    S4, hands="root",
    note="finisher: the knee lifts high with the arms spread, stamps down into the horse stance and both palms drive "
         "out together behind it")

# ---------------------------------------------------------------- Sky Step (mid-air jumps) for earth
# An earth Shaper calls a slab up under the feet and stamps off it. The first jump: a quick tuck, then the right
# leg stamps straight down hard onto the slab with both fists punched down at the sides, the left knee up; it
# rises and opens. The second: a tuck into a ball (fists at the chest), then both feet stamp down together off a
# boulder as both arms drive down, and open.
SKE_TUCK = aim(aim(body(leg(leg(SG, "L", (-0.55, A + 1.35, -0.5), (-0.3, 0.3, -1), (20, 0, 0)), "R", (0.55, A + 1.3, -0.35), (0.3, 0.3, -1), (25, 0, 0)),
                        rootP=(0, 0.25, 0), rootR=(12, 0, 0), waist=(10, 0, 0), neck=(-12, 0, 0)),
                   "R", (1.5, -0.4, -2.5), (1, -0.4, 0.3), h=(0, -0.3, -1), reach=0.75), "L", (-1.5, -0.4, -2.5), (-1, -0.4, 0.3), h=(0, -0.3, -1), reach=0.75)
SKE_STAMP = aim(aim(body(leg(leg(SG, "R", (0.48, A - 0.45, 0.15), (0.25, 0.1, -1), (40, 0, 0)), "L", (-0.52, A + 1.45, -0.6), (-0.3, 0.3, -1), (20, 0, 0)),
                         rootP=(0, 0.0, 0.0), rootR=(4, 0, -4), waist=(6, 0, 0), neck=(-12, 0, 0)),
                    "R", (2.2, -5, 0.2), (1, 0.3, 0.3), 0.2, h=(0.2, -1, 0), reach=0.97),
                "L", (-2.2, -5, 0.2), (-1, 0.3, 0.3), 0.2, h=(-0.2, -1, 0), reach=0.97)
SKE_RISE = body(with_(SKE_STAMP, strR=V(0.1), strL=V(0.1)), rootP=(0, 0.0, 0.02), waist=(4, 0, 0))
SKE_KNEES = aim(aim(body(leg(leg(SG, "L", (-0.6, A + 1.15, -0.5), (-0.4, 0.3, -1), (25, 0, 0)), "R", (0.6, A + 0.95, -0.35), (0.4, 0.3, -1), (25, 0, 0)),
                         rootP=(0, 0.2, 0), rootR=(8, 0, 0), waist=(4, 0, 0), neck=(-8, 0, 0)),
                    "R", (3, -1.5, -2), (1, -0.6, 0.3), h=(0.4, -0.5, -0.8), reach=0.85), "L", (-3, -1.5, -2), (-1, -0.6, 0.3), h=(-0.4, -0.5, -0.8), reach=0.85)
SKE_OPEN = aim(aim(body(leg(leg(SG, "L", (-0.55, A + 0.45, -0.55), (-0.2, 0.1, -1), (15, 0, 0)), "R", (0.55, A + 0.6, 0.4), (0.2, 0.1, -1), (25, 0, 0)),
                        rootP=(0, 0.05, 0), rootR=(4, 0, 0), waist=(2, 0, 0), neck=(-4, 0, 0)),
                   "R", (3.5, -1.0, -1.5), (0.4, -1, 0.3), h=(1, -0.2, -0.3), reach=0.9), "L", (-3.5, -1.0, -1.5), (-0.4, -1, 0.3), h=(-1, -0.2, -0.3), reach=0.9)
clip("SkyStep_Earth", 14, body_fn([
    K(0, SKE_TUCK, "strike"), K(2, SKE_STAMP), K(3, SKE_RISE, "hold"), K(5, SKE_RISE), K(9, SKE_KNEES), K(14, SKE_OPEN, "hold"),
], lead={"root": 0.5, "neck": -1.0}), kind="air", hands="root", markers={"Move": 0.0, "Burst": 1 / 30, "End": 14 / 30},
     note="a stamp off a slab of earth called up under the feet: a quick tuck, the right leg stamps straight down with "
          "both fists punched down at the sides, the left knee up; then it rises and opens")
SKE_BALL = ua(ua(body(leg(leg(SG, "L", (-0.6, A + 1.6, -0.75), (-0.5, 0.3, -1), (30, 0, 0)), "R", (0.6, A + 1.55, -0.6), (0.5, 0.3, -1), (30, 0, 0)),
                      rootP=(0, 0.3, 0), rootR=(16, 0, 0), waist=(18, 0, 0), neck=(-8, 0, 0)),
                 "R", (0.7, 0.0, -1.3), (1, -0.4, 0.3), (-0.2, 0.4, -0.9)), "L", (-0.7, 0.0, -1.3), (-1, -0.4, 0.3), (0.2, 0.4, -0.9))
SKE_BALL2 = body(SKE_BALL, rootP=(0, 0.32, 0), rootR=(24, 0, 0), waist=(22, 0, 0))
SKE_DOUBLE = aim(aim(body(leg(leg(SG, "L", (-0.52, A - 0.4, 0.05), (-0.2, 0.1, -1), (45, 0, 0)), "R", (0.52, A - 0.4, 0.1), (0.2, 0.1, -1), (45, 0, 0)),
                          rootP=(0, 0.05, 0.0), rootR=(6, 0, 0), waist=(10, 0, 0), neck=(-14, 0, 0)),
                     "R", (1.6, -5, -1.2), (1, 0.3, 0.3), 0.25, h=(0.1, -1, -0.2), reach=0.97),
                 "L", (-1.6, -5, -1.2), (-1, 0.3, 0.3), 0.25, h=(-0.1, -1, -0.2), reach=0.97)
clip("SkyStep_Earth2", 16, body_fn([
    K(0, SKE_TUCK, "strike"), K(3, SKE_BALL), K(5.5, SKE_BALL2, "strike"), K(7, SKE_DOUBLE), K(8, body(SKE_DOUBLE, rootP=(0, 0.03, 0)), "hold"),
    K(11, SKE_KNEES), K(16, SKE_OPEN, "hold"),
], lead={"root": 0.5, "neck": -1.0}), kind="air", hands="root", markers={"Move": 0.0, "Burst": 7 / 30, "End": 16 / 30},
     note="the second jump: a tuck into a ball, then both feet stamp down together off a boulder as both arms drive "
          "down, and open")
