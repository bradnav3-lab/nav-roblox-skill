"""Ice's Z X C V F, its skate ride and the ice Sky Step (bible Sections 5, 15 and 16): Tai Chi that flows, then
locks, the way the show's water Shapers freeze what they move. The arms travel in soft arcs and stop dead in hard,
angular holds the instant the ice forms (Flow, then lock). Authored like Flame (art/anim/c_flame.py,
docs/ANIM_VFX_GUIDE.md): hands in HumanoidRootPart space, the hips leading, the chest coiling before each throw and
twisting through it, full reach, a stretch and a hard stop on contact. Ice shares the water M1 chain (c_tide).
"""
import math

from lib import K, V, ANKLE_Y, arm, body, clip, grounded, hit_markers, leg, spec, square, with_
from c_powers import HORSE, LEAD, ST, SQ, body_fn, jolts, move, posts, tremor
from c_flame import aim, hip, in_root, ua
from c_tide import TG, WS
import pose as P

A = ANKLE_Y
IG = TG                         # the water guard (open palms)
BOW = V(-0.5, A, -1.5)
HORSE_L, HORSE_R = V(-1.05, A, -0.1), V(1.05, A, 0.12)


def horse(d, rootP=(0, -0.85, 0.05), rootR=(10, 0, 0)):
    return body(leg(leg(d, "L", HORSE_L, (-1, 0.1, -0.5), (0, 22, 0)), "R", HORSE_R, (1, 0.1, -0.5), (0, -22, 0)),
                rootP=rootP, rootR=rootR)


# ---------------------------------------------------------------- Z: Ice Shards (cone, volleys on 9 15 21 27)
# A low scoop draws the water up off the ground at the right as the chest coils; it rises into a flat fan of both
# hands thrust out at chest height that stops dead on 9 (the first volley freezes into shards); then three throws,
# hand after hand on the server's pulses: each cocked back by the ear and snapped out with the chest turning into
# it, locking hard.
IZ_SCOOP = ua(ua(body(IG, rootP=(0, -0.72, 0.15), rootR=(14, -26, 0), waist=(14, -24, 0), neck=(-10, 40, 0)),
                 "L", (0.3, -1.2, -1.0), (-1, -0.3, 0.2), (0.5, -0.5, -0.7)), "R", (1.35, -1.15, -0.3), (1, -0.3, 0.4), (0.2, -0.6, -0.8))
IZ_FAN = aim(aim(body(IG, rootP=(0, -0.5, -0.3), rootR=(8, -4, 0), waist=(6, 10, 0), neck=(-8, -8, 0)),
                 "L", (-1.6, 0.4, -6), (-0.8, -0.6, 0.1), 0.45, h=(-0.3, 0.1, -1)), "R", (1.6, 0.4, -6), (0.8, -0.6, 0.1), 0.45, h=(0.3, 0.1, -1))
IZ_FAN2 = body(with_(IZ_FAN, strL=V(0.55), strR=V(0.55)), rootP=(0, -0.52, -0.33))
THROW = [15, 21, 27]


def iz_throw(side, f):
    """One throw landing on frame f: the hand cocked back by the ear as the chest coils, then snapped out at full
    reach with the chest twisting into it, the other hand drawn back to the chest; a hard stop."""
    x = 1 if side == "R" else -1
    other = "L" if side == "R" else "R"
    cock = ua(ua(body(IG, rootP=(0, -0.52, -0.2), rootR=(6, -6 * x, 0), waist=(4, -22 * x, 0), neck=(-4, 22 * x, 0)),
                 side, (1.3 * x, 0.9, 0.2), (x, -0.4, 0.5), (0, 0.6, -0.8)), other, (-0.6 * x, 0.3, -1.4), (-x, -0.6, 0.2), (0.3 * x, 0.5, -0.8))
    # (2026-11-04) each throw lands on its own side of the head, the chest leaning away, so it shows from behind
    hit = ua(aim(body(IG, rootP=(0, -0.56, -0.36), rootR=(8, 8 * x, 0), waist=(6, 30 * x, 12 * x), neck=(-6, -32 * x, -10 * x)),
                 side, (1.25 * x, 0.9, -6), (0.8 * x, -0.6, 0.2), 0.5, h=(0, 0.2, -1)),
             other, (-1.1 * x, 0.15, -0.9), (-x, -0.6, 0.3), (0.3 * x, 0.4, -0.8))
    lock = with_(hit, **{"str" + side: V(0.3)})
    return [K(f - 2.5, cock, "windup"), K(f, hit, "strike"), K(f + 1, with_(hit, **{"str" + side: V(0.6)}), "hold"), K(f + 3, lock, "hold")]


keys = [K(0, IG, "windup"), K(5, IZ_SCOOP, "hold"), K(9, IZ_FAN, "strike"), K(10, IZ_FAN2, "hold"), K(11.5, IZ_FAN, "hold")]
for i, f in enumerate(THROW):
    keys += iz_throw("L" if i % 2 == 0 else "R", f)
keys += [K(33, body(IG, rootP=(0, -0.46, -0.12)), "hold"), K(37, IG, "hold")]
move("Ice_Z_IceShards", "power:ice:z:1", keys,
     steps={"L": (LEAD, [(6, 9, BOW), (31, 35, LEAD)], 0.3)}, lead={"root": 1.0, "waist": 0.5, "neck": -1.0}, hands="root",
     post=jolts((9, 1.2, 0.08), *[(f, 0.9, 0.06) for f in THROW]),
     extra={f"Shot{i + 1}": f / 30 for i, f in enumerate([9] + THROW)},
     note="Tai Chi, then lock: a low scoop draws the water up and rises into a flat fan of both hands that stops dead "
          "(the first volley), then three throws hand after hand, each cocked by the ear and snapped out to a hard stop")

# ---------------------------------------------------------------- X: Frost Spear (projectile, release on 9)
# A javelin: the spear drawn back high over the right shoulder, the lead arm out sighting, the chest wound away;
# the lead foot steps in and the chest whips round as the arm throws it, locking straight at the target on 9 and
# holding there; then it lets go.
IX_DRAW = ua(ua(body(IG, rootP=(0, -0.42, 0.18), rootR=(2, -34, 0), waist=(-6, -40, 0), neck=(4, 50, 0)),
                "R", (1.55, 1.35, 0.8), (1, -0.2, 0.6), (0, 0.4, -0.9)), "L", (-0.4, 0.6, -1.6), (-0.6, -0.8, 0.1), (0, 0.3, -1))
IX_ARC = ua(body(IG, rootP=(0, -0.52, -0.2), rootR=(6, -6, 0), waist=(4, 8, 0), neck=(-4, -4, 0)),
            "R", (1.55, 1.15, -0.75), (1, -0.2, 0.4), (0, 0.6, -0.8))
IX_HIT = hip(aim(body(IG, rootP=(0, -0.6, -0.46), rootR=(10, 12, 0), waist=(10, 38, 14), neck=(-10, -40, -12)),
                 "R", (1.3, 0.85, -6), (0.9, -0.3, 0.1), 0.5, h=(0, -0.1, -1)), "L")
IX_LOCK = body(with_(IX_HIT, strR=V(0.64)), rootP=(0, -0.62, -0.52), rootR=(10, 15, 0), waist=(12, 41, 15))
move("Ice_X_FrostSpear", "power:ice:x:1", [
    K(0, IG, "windup"), K(5, IX_DRAW, "hold"), K(7, body(IX_DRAW, rootP=(0, -0.48, 0.1), waist=(-2, -30, 0)), "windup"), K(8.2, IX_ARC, "strike"), K(9, IX_HIT, "strike"),
    K(10, IX_LOCK, "hold"), K(14, IX_LOCK, "hold"), K(18, body(IG, rootP=(0, -0.42, -0.12))), K(22, IG, "hold"),
], steps={"L": (LEAD, [(4, 8, BOW), (16, 21, LEAD)], 0.3)}, lead={"root": 1.0, "waist": 0.5, "neck": -1.0}, hands="root",
    post=posts(jolts((9, 1.4, 0.1)), tremor(10, 14, 0.4)),
    note="a javelin throw: the spear drawn back high over the shoulder with the lead hand sighting, then a stepping "
         "throw that stops dead and holds, locked straight at the target")

# ---------------------------------------------------------------- C: Glacier Floor (area, on 9)
# The hands float up to the chest palms down as the body rises onto the toes (drawing the cold up); then the body
# drops into a deep horse stance and both palms slam flat down toward the ground on 9 and lock there: the floor
# freezes out from them.
IC_UP = ua(ua(body(IG, rootP=(0, -0.2, 0.05), rootR=(-2, -8, 0), waist=(-8, 0, 0), neck=(-6, 0, 0)),
              "L", (-0.65, 0.75, -1.25), (-1, -0.4, 0.2), (0, -0.2, -1)), "R", (0.65, 0.75, -1.25), (1, -0.4, 0.2), (0, -0.2, -1))
IC_HIT = aim(aim(horse(IG, (0, -1.05, 0.05), (14, 0, 0)), "L", (-1.2, -5, -2.6), (-1, 0.2, 0.3), 0.3, h=(0, -0.3, -1)),
             "R", (1.2, -5, -2.6), (1, 0.2, 0.3), 0.3, h=(0, -0.3, -1))
IC_HIT = body(IC_HIT, waist=(14, 0, 0), neck=(-16, 0, 0))
IC_LOCK = body(with_(IC_HIT, strL=V(0.45), strR=V(0.45)), rootP=(0, -1.03, 0.0))
move("Ice_C_GlacierFloor", "power:ice:c:1", [
    K(0, IG, "windup"), K(5, IC_UP, "hold"), K(7.5, body(IC_UP, rootP=(0, -0.3, 0.05)), "windup"), K(9, IC_HIT, "strike"), K(10, IC_LOCK, "hold"),
    K(13, IC_LOCK, "hold"), K(19, IG, "hold"),
], steps={"L": (LEAD, [(6, 9, HORSE_L), (13, 16, LEAD)], 0.3), "R": (ST["aR"], [(6, 9, HORSE_R), (16, 19, ST["aR"])], 0.3)},
    lead={"root": 0.8, "waist": 0.4, "armL": 1.0, "armR": 1.0, "neck": -1.0}, hands="root", post=posts(jolts((9, 2.0, 0.14)), tremor(10, 13, 0.4)),
    note="the hands float up to the chest palms down as the body rises, then it drops into a deep horse stance and both "
         "palms slam flat down and lock: the floor freezes out from them")

# ---------------------------------------------------------------- V: Avalanche Crown (ultimate, on 30 36 42)
# The arms float out to the sides and rise slowly overhead as the crown of ice forms above (held with a live tremor);
# then they crash down and out to the sides, palms down and angular, into a deep horse stance on 30 and lock there
# as the spikes erupt in three rings (30, 36, 42).
IV_OUT = aim(aim(body(SQ, rootP=(0, -0.45, 0.04), rootR=(2, 0, 0), waist=(-4, 0, 0), neck=(-4, 0, 0)),
                 "L", (-5, 0.6, -0.8), (-0.1, -1, 0.3), h=(-1, 0.2, -0.1)), "R", (5, 0.6, -0.8), (0.1, -1, 0.3), h=(1, 0.2, -0.1))
IV_UP = aim(aim(body(SQ, rootP=(0, -0.32, 0.02), rootR=(-2, 0, 0), waist=(-14, 0, 0), neck=(-18, 0, 0)),
                "L", (-1.6, 6, -0.3), (-1, 0.2, 0.3), h=(0.2, 1, 0)), "R", (1.6, 6, -0.3), (1, 0.2, 0.3), h=(-0.2, 1, 0))
IV_UP2 = body(IV_UP, rootP=(0, -0.29, 0.02), waist=(-16, 0, 0))
# the cold drawn in: a snap down into a crouch with both fists pulled to the hips, 2 frames before the crash
IV_CH = hip(hip(body(SQ, rootP=(0, -0.74, 0.1), rootR=(12, 0, 0), waist=(14, 0, 0), neck=(-10, 0, 0)), "R"), "L")
IV_HIT = aim(aim(horse(SQ, (0, -0.98, 0.0), (10, 0, 0)), "L", (-5, -3.2, -0.6), (0, -1, 0.3), 0.35, h=(-0.7, -0.7, 0)),
             "R", (5, -3.2, -0.6), (0, -1, 0.3), 0.35, h=(0.7, -0.7, 0))
IV_HIT = body(IV_HIT, waist=(10, 0, 0), neck=(-12, 0, 0))
IV_LOCK = body(with_(IV_HIT, strL=V(0.45), strR=V(0.45)), rootP=(0, -0.98, -0.04))
move("Ice_V_AvalancheCrown", "power:ice:v:1", [
    K(0, SQ, "windup"), K(9, IV_OUT), K(17, IV_UP), K(25.5, IV_UP2, "hold"), K(28, IV_CH, "strike"),
    K(30, IV_HIT), K(31, IV_LOCK, "hold"), K(48, IV_LOCK, "hold"), K(54, body(IV_HIT, rootP=(0, -0.8, -0.02))),
    K(62, SQ, "hold"),
], steps={"L": (SQ["aL"], [(27, 30, HORSE_L), (54, 58, SQ["aL"])], 0.3), "R": (SQ["aR"], [(27, 30, HORSE_R), (55, 59, SQ["aR"])], 0.3)},
    lead={"root": 1.0, "waist": 0.5, "neck": -1.0}, hands="root", priority="Action2",
    post=posts(tremor(17, 26.5, 1.4), jolts((30, 2.8, 0.2), (36, 1.4, 0.1), (42, 1.4, 0.1)), tremor(32, 50, 0.7)),
    extra={"Hit2": 36 / 30, "Hit3": 42 / 30},
    note="ultimate: the arms float out and rise slowly overhead as the crown of ice forms, held; then they crash down "
         "and out, palms down and angular, into a deep horse stance and lock as the spikes erupt in three rings")

# ---------------------------------------------------------------- F: Ice Path (ride from 9)
# Ice spreads under the feet: a crouch with the rear hand swept back, then a push off into the skate (Ice_SkateLoop
# carries on).
SKATE = body(with_(ST, aL=V(-0.62, ANKLE_Y, -0.2), aR=V(0.66, ANKLE_Y, -0.2), kL=V(-0.45, 0.1, -1), kR=V(0.45, 0.1, -1), ftL=V(0, 10, 0), ftR=V(0, -10, 0)),
             rootP=(0, -0.62, 0.0), rootR=(20, 0, 0), waist=(4, 0, 0), neck=(-22, 0, 0))
SKATE = arm(arm(SKATE, "L", (-1.0, -0.2, -1.2), (-1, -0.3, 0.3), (0, -0.4, -0.9)), "R", (1.3, -0.4, 0.5), (1, -0.3, 0.4), (0, -0.8, 0.5))
IF_CROUCH = in_root(body(SKATE, rootP=(0, -0.7, 0.05), rootR=(22, 0, 0)))
SKATE_R = in_root(SKATE)
IF_PUSH = in_root(body(with_(SKATE, aR=V(1.05, ANKLE_Y, 0.45)), rootP=(-0.12, -0.66, 0.0), rootR=(22, 6, 4)))
move("Ice_F_IcePath", "power:ice:f:1", [
    K(0, IG, "windup"), K(5, ua(IF_CROUCH, "R", (1.5, -0.6, 0.75), (1, -0.3, 0.4), (0, -0.8, 0.5)), "hold"), K(8, IF_PUSH, "strike"),
    K(10, SKATE_R, "hold"), K(19, SKATE_R, "hold"),
], steps={"R": (ST["aR"], [(2, 6, (0.66, ANKLE_Y, -0.2)), (6, 8, (1.05, ANKLE_Y, 0.45)), (8, 10, (0.66, ANKLE_Y, -0.2))], 0.2),
          "L": (LEAD, [(5, 9, (-0.62, ANKLE_Y, -0.2))], 0.18)},
    lead={"root": 0.6, "neck": -1.0}, hands="root", post=jolts((9, 0.8, 0.08)), extra={"Ride": 9 / 30}, kind="glide",
    note="ice spreads under the feet: a crouch with the rear hand swept back, then a push off into the skate "
         "(Ice_SkateLoop carries on)")


def skate_loop(t):
    """Skating: long side pushes from each leg in turn, the other foot gliding under the body, the arms swinging
    across against the push, the chest low and forward."""
    a = 2 * math.pi * t / (32 / 30)
    d = with_(SKATE)
    # each foot pushes out to its own side and back while on the ice, lifts and swings back in under the body
    for side, ph, x0 in (("R", 0.0, 0.66), ("L", math.pi, -0.62)):
        u = math.sin(a + ph)
        out = max(0.0, u)
        lift = max(0.0, -math.sin(a + ph + 0.6)) * 0.18
        sgn = 1 if side == "R" else -1
        d["a" + side] = V(x0 + sgn * 0.55 * out, ANKLE_Y + lift, 0.05 + 0.5 * out - 0.25 * (1 - out))
        d["ft" + side] = V(0, -30 * sgn * out + (10 if side == "L" else -10), 0)
    # the weight rides over the gliding foot; the arms swing across the front against each push
    d["rootP"] = V(-0.18 * math.sin(a), -0.62 - 0.04 * math.cos(2 * a), 0.0)
    d["rootR"] = V(20, 8 * math.sin(a), 4 * math.sin(a))
    d["waist"] = V(4, -10 * math.sin(a), 0)
    # each hand stays out past the side of the chest until it is well in front (round the chest's corner)
    fl = min(1.0, max(0.0, (math.sin(a) - 0.5) / 0.5))
    fr = min(1.0, max(0.0, (-math.sin(a) - 0.5) / 0.5))
    d["wL"] = V(-1.5 + 1.15 * fl, -0.2 + 0.1 * math.sin(a), -0.45 - 0.95 * math.sin(a))
    d["wR"] = V(1.5 - 1.15 * fr, -0.2 - 0.1 * math.sin(a), -0.45 + 0.95 * math.sin(a))
    return grounded(d)


clip("Ice_SkateLoop", 32, skate_loop, loop=True, priority="Movement", kind="glide", note="skating on the ice path (plays while it lasts)")


# ---------------------------------------------------------------- Sky Step (mid-air jumps) for ice
# An ice Shaper freezes a step out of the air and locks onto it. The first jump: a quick tuck, then the legs snap
# straight down together, toes pointed, as both arms snap out and down at an angle (a hard crystal shape), held,
# then open. The second: a corkscrew locked straight, one arm up and one down.
SKI_TUCK = aim(aim(body(leg(leg(IG, "L", (-0.55, A + 1.35, -0.45), (-0.3, 0.3, -1), (20, 0, 0)), "R", (0.55, A + 1.3, -0.35), (0.3, 0.3, -1), (25, 0, 0)),
                        rootP=(0, 0.25, 0), rootR=(10, 0, 0), waist=(8, 0, 0), neck=(-12, 0, 0)),
                   "R", (1.5, -0.4, -2.4), (1, -0.4, 0.3), h=(0.2, -0.4, -1), reach=0.78), "L", (-1.5, -0.4, -2.4), (-1, -0.4, 0.3), h=(-0.2, -0.4, -1), reach=0.78)
SKI_LOCK = aim(aim(body(leg(leg(IG, "L", (-0.5, A - 0.45, 0.02), (-0.2, 0.1, -1), (50, 0, 0)), "R", (0.5, A - 0.45, 0.05), (0.2, 0.1, -1), (50, 0, 0)),
                        rootP=(0, 0.05, 0.0), rootR=(0, 0, 0), waist=(-4, 0, 0), neck=(-8, 0, 0)),
                   "R", (4, -3.5, -0.4), (0.3, -1, 0.3), 0.25, h=(0.7, -0.7, 0), reach=0.97),
               "L", (-4, -3.5, -0.4), (-0.3, -1, 0.3), 0.25, h=(-0.7, -0.7, 0), reach=0.97)
SKI_KNEES = aim(aim(body(leg(leg(IG, "L", (-0.6, A + 1.1, -0.5), (-0.4, 0.3, -1), (25, 0, 0)), "R", (0.6, A + 0.9, -0.35), (0.4, 0.3, -1), (25, 0, 0)),
                         rootP=(0, 0.2, 0), rootR=(6, 0, 0), waist=(4, 0, 0), neck=(-8, 0, 0)),
                    "R", (3.5, -1.0, -2), (0.4, -1, 0.3), h=(1, -0.3, -0.3), reach=0.88), "L", (-3.5, -1.0, -2), (-0.4, -1, 0.3), h=(-1, -0.3, -0.3), reach=0.88)
SKI_OPEN = aim(aim(body(leg(leg(IG, "L", (-0.5, A + 0.45, -0.55), (-0.2, 0.1, -1), (15, 0, 0)), "R", (0.5, A + 0.6, 0.4), (0.2, 0.1, -1), (25, 0, 0)),
                        rootP=(0, 0.05, 0), rootR=(4, 0, 0), waist=(2, 0, 0), neck=(-4, 0, 0)),
                   "R", (4, -0.6, -1.4), (0.2, -1, 0.3), h=(1, 0.1, -0.2), reach=0.92), "L", (-4, -0.6, -1.4), (-0.2, -1, 0.3), h=(-1, 0.1, -0.2), reach=0.92)
clip("SkyStep_Ice", 14, body_fn([
    K(0, SKI_TUCK, "strike"), K(2, SKI_LOCK), K(3, body(SKI_LOCK, rootP=(0, 0.04, 0)), "hold"), K(6, SKI_LOCK, "hold"), K(10, SKI_KNEES),
    K(14, SKI_OPEN, "hold"),
], lead={"root": 0.5, "neck": -1.0}), kind="air", hands="root", markers={"Move": 0.0, "Burst": 1 / 30, "End": 14 / 30},
     note="a step frozen out of the air: a quick tuck, then the legs snap straight down together as both arms snap out "
          "and down at an angle, held locked, then open")
SKI_SCREW = arm(arm(body(leg(leg(WS, "L", (-0.6, A + 0.3, -0.05), (-0.3, 0.1, -1), (40, 0, 0)), "R", (0.6, A + 0.2, 0.1), (0.3, 0.1, -1), (40, 0, 0)),
                         rootP=(0, 0.15, 0), waist=(-4, 0, 0), neck=(-6, 0, 0)),
                    "R", (1.1, 2.1, -0.3), (1, 0, 0.3), (0.3, 1, 0)), "L", (-1.6, -0.7, -0.4), (-1, -0.3, 0.3), (-0.6, -0.8, 0))
SKI_TUCK_U = arm(arm(body(leg(leg(WS, "L", (-0.58, A + 1.35, -0.45), (-0.3, 0.3, -1), (20, 0, 0)), "R", (0.58, A + 1.3, -0.35), (0.3, 0.3, -1), (25, 0, 0)),
                          rootP=(0, 0.25, 0), rootR=(10, 0, 0), waist=(8, 0, 0), neck=(-12, 0, 0)),
                     "R", (1.45, -0.3, -1.1), (1, -0.4, 0.3), (0.2, -0.4, -1)), "L", (-1.45, -0.3, -1.1), (-1, -0.4, 0.3), (-0.2, -0.4, -1))
SKI_OPEN_U = arm(arm(body(leg(leg(WS, "L", (-0.5, A + 0.45, -0.55), (-0.2, 0.1, -1), (15, 0, 0)), "R", (0.5, A + 0.6, 0.4), (0.2, 0.1, -1), (25, 0, 0)),
                          rootP=(0, 0.05, 0), rootR=(4, 0, 0), waist=(2, 0, 0), neck=(-4, 0, 0)),
                     "R", (2.3, 0.0, -0.5), (0.2, -1, 0.3), (1, -0.2, -0.2)), "L", (-2.3, 0.0, -0.5), (-0.2, -1, 0.3), (-1, -0.2, -0.2))
SKI_KEYS = [K(0, SKI_TUCK_U, "strike"), K(2, SKI_SCREW), K(10, SKI_SCREW, "hold"), K(16, SKI_OPEN_U, "hold")]


def ski2(t):
    d = P.interp(SKI_KEYS, t)
    turn = P.curve([(0, 0), (2 / 30, 0), (10 / 30, -360, "hold"), (16 / 30, -360)], t)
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


clip("SkyStep_Ice2", 16, ski2, kind="air", hands="ut", markers={"Move": 0.0, "Burst": 1 / 30, "End": 16 / 30},
     note="the second jump: a corkscrew locked straight, one arm up and one down, the ice crystallising round it, then "
          "open")
