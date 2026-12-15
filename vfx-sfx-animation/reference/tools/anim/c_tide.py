"""Tide's Z X C V F, its surf ride, the water M1 chain and the water Sky Step (bible Sections 5, 15 and 16): Tai
Chi, the way the show's water Shapers move. Continuous arcs with the wrists leading, the weight shifting from the
back leg to the front as the telegraph, never a dead stop: every strike is the end of a circle that keeps going
(Flow). Authored like Flame (art/anim/c_flame.py, docs/ANIM_VFX_GUIDE.md): hands in HumanoidRootPart space,
the hips leading the chest by a frame, a coil the other way before each strike and a big chest twist through
it, full reach and a stretch on the contact frame, open palms instead of fists.
"""
import math

from lib import K, V, ANKLE_Y, arm, body, clip, grounded, guard, leg, shake, stance, with_
from c_powers import LEAD, ST, body_fn, jolts, move, posts, tremor
from c_elements import S1, S2, S3, S4, register
from c_flame import aim, in_root, ua
import pose as P

A = ANKLE_Y

# The water guard: open hands, the lead palm out at chest height with the fingers up, the rear palm low by the
# belly (Tai Chi's ward-off), elbows soft and dropped.
WS = with_(ST, wL=V(-0.42, 0.42, -1.5), pL=V(-0.6, -1, 0.1), hL=V(0.15, 1, -0.4),
           wR=V(0.5, -0.12, -1.25), pR=V(0.6, -1, 0.3), hR=V(-0.25, 0.7, -0.7))
TG = in_root(WS)
BOW = V(-0.5, A, -1.55)      # the lead foot a long step forward: the bow stance
HORSE_L, HORSE_R = V(-1.0, A, -0.12), V(1.0, A, 0.12)


def palm(d, side, at, pole, stretch=0.0, up=0.9, reach=0.97):
    """An open-palm strike at `at`: the arm at full reach on the line from its shoulder, the fingers up and a
    little forward (the heel of the palm leads)."""
    return aim(d, side, at, pole, stretch, h=(0, up, -1 + up * 0.6), reach=reach)


# ---------------------------------------------------------------- Z: Water Whip (3 lashes from 9)
# The right hand draws the water out low behind the hip as the weight sinks onto the back leg and the chest coils
# right (the wrist leading), then circles it up and over behind the shoulder; the hips drive forward into the bow
# stance, the chest whips round and the arm lashes down across the front at full reach on 9 (the first crack),
# snaps back across on 10.5 and cracks again on 12 as it carries through down past the left hip, then circles
# back up into the guard without stopping.
TZ_SINK = ua(arm(body(TG, rootP=(0, -0.5, 0.2), rootR=(2, -30, 0), waist=(4, -22, 0), neck=(-4, 44, 0)),
                 "L", (-0.2, 0.25, -1.55), (-0.6, -1, 0.1), (0.3, 0.9, -0.4)),
            "R", (1.3, -0.85, 0.45), (1, -0.3, 0.4), (0.2, -0.8, 0.6))
TZ_RISE = ua(body(TZ_SINK, rootP=(0, -0.44, 0.16), rootR=(2, -28, 0), waist=(-4, -26, 0), neck=(-2, 46, 0)),
             "R", (1.5, 0.4, 0.75), (1, -0.6, 0.6), (0.2, 0.6, 0.8))
TZ_COCK = ua(arm(body(TG, rootP=(0, -0.4, 0.1), rootR=(0, -24, 0), waist=(-8, -32, 0), neck=(0, 50, 0)),
                 "L", (-0.45, 0.35, -1.55), (-0.6, -1, 0.1), (0.3, 0.9, -0.4)),
             "R", (1.1, 1.55, 0.3), (1, 0.1, 0.6), (-0.2, 1, 0.3))
TZ_HIT = aim(arm(body(TG, rootP=(0, -0.62, -0.42), rootR=(10, 6, 0), waist=(10, 34, 0), neck=(-10, -32, 0)),
                 "L", (-1.2, -0.25, -0.5), (-0.6, -1, 0.4), (0.3, -0.4, -0.8)),
             "R", (-0.3, -0.1, -6), (1, -0.4, 0.2), 0.45, h=(-0.25, -0.3, -1), reach=0.97)
TZ_SNAP = aim(body(TZ_HIT, rootP=(0, -0.6, -0.4), waist=(8, 22, 0), neck=(-8, -22, 0)),
              "R", (1.6, 0.4, -6), (1, -0.6, 0.1), 0.3, h=(0.3, 0.2, -1), reach=0.95)
TZ_CRACK = aim(body(TZ_HIT, rootP=(0, -0.64, -0.45), waist=(12, 40, 0), neck=(-12, -36, 0)),
               "R", (-1.2, -0.6, -6), (1, -0.2, 0.3), 0.4, h=(-0.4, -0.5, -0.8), reach=0.96)
TZ_THRU = ua(body(TZ_CRACK, rootP=(0, -0.56, -0.32), waist=(8, 36, 0), neck=(-8, -32, 0)),
             "R", (-0.55, -0.9, -0.95), (1, -0.4, 0.2), (-0.6, -0.6, -0.5))
TZ_CIRCLE = ua(arm(body(TG, rootP=(0, -0.42, -0.12), rootR=(6, -6, 0), waist=(4, 12, 0), neck=(-4, -6, 0)),
                   "L", (-0.6, 0.2, -1.4), (-0.6, -1, 0.1), (0.2, 0.9, -0.4)),
               "R", (1.35, -0.3, -0.85), (1, -0.6, 0.3), (0.3, 0.2, -0.9))
move("Tide_Z_WaterWhip", "power:tide:z:1", [
    K(0, TG), K(3, TZ_SINK), K(5.5, TZ_RISE), K(7, TZ_COCK, "strike"), K(9, TZ_HIT), K(10.5, TZ_SNAP, "strike"),
    K(12, TZ_CRACK), K(14, TZ_THRU, "hold"), K(17, TZ_CIRCLE), K(22, TG, "hold"),
], steps={"L": (LEAD, [(6, 9, BOW), (16, 20, LEAD)], 0.25)},
    lead={"root": 1.0, "waist": 0.5, "armR": -0.5, "neck": -1.0}, hands="root",
    post=jolts((9, 1.1, 0.08), (12, 0.9, 0.08)), extra={"Crack2": 10.5 / 30, "Crack3": 12 / 30},
    note="Tai Chi: the right hand draws the water out low behind the hip on the back leg and circles it up over the "
         "shoulder; then a step into the bow stance, the chest whips round and the arm lashes down across the front, "
         "snaps back and cracks again, carrying through and circling home")

# ---------------------------------------------------------------- X: Tide Bolt (projectile, release on 9)
# Holding the ball: the weight sits back and the chest turns right as both hands hold a ball of water at the right
# side of the chest (right palm down on top, left palm up under it); the ball rolls (the hands turn over each
# other) as the weight starts forward; then the step into the bow stance and the right palm pushes it straight out
# at chest height, fingers up, the left hand drawn back to the right elbow. The palm carries on a little and the
# hands circle home.
TX_HOLD = ua(ua(body(TG, rootP=(0, -0.5, 0.2), rootR=(2, -32, 0), waist=(2, -26, 0), neck=(-4, 50, 0)),
                "R", (1.0, 0.45, -1.0), (1, -0.6, 0.4), (-0.6, 0.0, -0.8)),
             "L", (0.85, -0.45, -1.15), (-0.8, -0.6, 0.3), (0.6, 0.0, -0.8))
TX_ROLL = ua(ua(body(TG, rootP=(0, -0.54, 0.1), rootR=(4, -30, 0), waist=(4, -20, 0), neck=(-6, 46, 0)),
                "R", (0.95, -0.35, -1.15), (1, -0.6, 0.4), (-0.5, 0.2, -0.8)),
             "L", (0.7, 0.4, -1.1), (-0.8, -0.6, 0.3), (0.6, -0.1, -0.8))
TX_DRIVE = ua(ua(body(TG, rootP=(0, -0.6, -0.15), rootR=(6, -12, 0), waist=(4, 6, 0), neck=(-6, 18, 0)),
                 "R", (0.75, 0.0, -1.45), (1, -0.6, 0.3), (0, 0.8, -0.6)),
              "L", (0.35, 0.45, -1.2), (-0.8, -0.6, 0.3), (0.5, 0.3, -0.8))
TX_PUSH = ua(palm(body(TG, rootP=(0, -0.66, -0.48), rootR=(10, 6, 0), waist=(8, 30, 0), neck=(-10, -28, 0)),
                  "R", (0.1, 0.45, -6), (1, -0.6, 0.2), 0.45),
             "L", (0.25, -0.05, -1.25), (-0.8, -0.6, 0.3), (0.3, 0.7, -0.6))
TX_OVER = body(with_(TX_PUSH, strR=V(0.55)), rootP=(0, -0.67, -0.52), waist=(9, 33, 0))
TX_SET = with_(TX_PUSH, strR=V(0.3))
TX_HOME = ua(ua(body(TG, rootP=(0, -0.44, -0.12), rootR=(6, -8, 0), waist=(4, 8, 0), neck=(-4, 4, 0)),
                "R", (0.9, 0.15, -1.35), (1, -0.6, 0.3), (-0.2, 0.8, -0.6)),
             "L", (-0.7, 0.1, -1.35), (-0.8, -0.6, 0.3), (0.3, 0.8, -0.5))
move("Tide_X_TideBolt", "power:tide:x:1", [
    K(0, TG), K(4, TX_HOLD, "windup"), K(6.5, TX_ROLL), K(8, TX_DRIVE, "strike"), K(9, TX_PUSH), K(10, TX_OVER, "hold"),
    K(12, TX_SET, "hold"), K(16, TX_HOME), K(22, TG, "hold"),
], steps={"L": (LEAD, [(6, 9, BOW), (15, 20, LEAD)], 0.25)},
    lead={"root": 0.8, "waist": 0.4, "armL": 0.5, "neck": -1.0}, hands="root", post=jolts((9, 1.0, 0.08)),
    note="holding the ball: the water held at the right of the chest between both palms, rolled over as the weight "
         "comes forward, then a step and the right palm pushes it straight out, the left hand at the elbow")

# ---------------------------------------------------------------- C: Undertow (cone pull, on 9)
# Roll back: both hands reach out long and high toward the target with the weight forward (ward-off: they take
# hold of the water round the foes), then the waist turns right and the body sits right back onto the rear leg as
# both hands draw down and back past the right hip in one arc, dragging the water in. Held with the pull, then
# it flows forward into the guard.
TC_REACH = palm(palm(body(TG, rootP=(0, -0.52, -0.4), rootR=(10, 4, 0), waist=(8, 8, 0), neck=(-12, -4, 0)),
                     "L", (-0.5, 1.2, -6), (-0.8, -0.6, 0.1), 0.2, up=0.6),
                "R", (0.6, 1.0, -6), (0.8, -0.6, 0.1), 0.2, up=0.6)
TC_TAKE = with_(TC_REACH, strL=V(0.35), strR=V(0.35))
TC_TAKE = body(TC_TAKE, rootP=(0, -0.54, -0.44), waist=(10, 10, 0))
TC_DRAW = ua(ua(body(TG, rootP=(0, -0.62, 0.0), rootR=(2, -20, 0), waist=(-2, -16, 0), neck=(-2, 30, 0)),
                "L", (0.1, 0.05, -1.4), (-0.8, -0.6, 0.2), (0.4, 0.5, -0.8)),
             "R", (1.05, -0.2, -1.05), (1, -0.6, 0.3), (0.3, 0.4, -0.85))
TC_PULL = ua(ua(body(TG, rootP=(0, -0.7, 0.36), rootR=(-6, -34, 0), waist=(-8, -28, 0), neck=(6, 50, 0)),
                "L", (0.55, -0.7, -0.75), (-0.6, -0.6, 0.4), (0.5, -0.3, -0.8)),
             "R", (1.45, -0.75, 0.35), (1, -0.4, 0.6), (0.2, -0.5, 0.8))
TC_SETTLE = body(TC_PULL, rootP=(0, -0.72, 0.4), waist=(-9, -30, 0))
move("Tide_C_Undertow", "power:tide:c:1", [
    K(0, TG), K(4, TC_REACH, "snap"), K(5.5, TC_TAKE, "hold"), K(7.5, TC_DRAW, "strike"), K(9, TC_PULL), K(11, TC_SETTLE, "hold"),
    K(15, body(TG, rootP=(0, -0.46, 0.08)), "hold"), K(19, TG, "hold"),
], steps={"L": (LEAD, [(1, 4, BOW), (7, 10, LEAD)], 0.25)},
    lead={"root": 1.0, "waist": 0.5, "neck": -1.0}, hands="root", post=jolts((5.5, 0.7, 0.06), (9, 1.3, 0.1)),
    extra={"Take": 5.5 / 30},
    note="roll back: both hands reach out long and take hold of the water round the foes, then the waist turns and "
         "the body sits right back on the rear leg, both hands drawing down past the right hip to drag it in")

# ---------------------------------------------------------------- V: Rogue Wave (ultimate, the wave on 30)
# Sink into a wide horse stance with both palms sweeping down and out low over the ground (gathering the sea);
# rise as the arms circle out and up overhead, chest open, head back (the wave climbs behind the hands); a held
# breath at the top with a live tremor; then step into the bow stance and both palms crash down and push out at
# chest height on 30 (the wave breaks forward), and push on with slow circling hands while it travels; recover.
TV_SET = body(leg(leg(TG, "L", HORSE_L, (-1, 0.1, -0.5), (0, 22, 0)), "R", HORSE_R, (1, 0.1, -0.5), (0, -22, 0)),
              rootP=(0, -0.72, 0.04), rootR=(8, 0, 0), waist=(4, 0, 0), neck=(-6, 0, 0))
TV_LOW = ua(ua(body(TV_SET, rootP=(0, -0.95, 0.12), rootR=(16, 0, 0), waist=(16, 0, 0), neck=(-12, 0, 0)),
               "L", (-1.2, -1.2, -0.55), (-1, -0.3, 0.3), (-0.3, -0.6, -0.7)),
            "R", (1.2, -1.2, -0.55), (1, -0.3, 0.3), (0.3, -0.6, -0.7))
TV_OUT = aim(aim(body(TV_SET, rootP=(0, -0.75, 0.06), rootR=(4, 0, 0), waist=(-2, 0, 0), neck=(-6, 0, 0)),
                 "L", (-5, 0.0, -0.4), (-0.1, -1, 0.4), h=(-1, 0.5, 0)), "R", (5, 0.0, -0.4), (0.1, -1, 0.4), h=(1, 0.5, 0))
TV_UP = aim(aim(body(TV_SET, rootP=(0, -0.5, 0.08), rootR=(-4, 0, 0), waist=(-16, 0, 0), neck=(-22, 0, 0)),
                "L", (-1.3, 6, 0.3), (-1, 0.1, 0.3), h=(0.2, 1, 0.2)), "R", (1.3, 6, 0.3), (1, 0.1, 0.3), h=(-0.2, 1, 0.2))
TV_PEAK = body(TV_UP, rootP=(0, -0.47, 0.1), waist=(-19, 0, 0), neck=(-24, 0, 0))
TV_TOP = aim(aim(body(TV_SET, rootP=(0, -0.58, 0.02), rootR=(2, 0, 0), waist=(-6, 0, 0), neck=(-12, 0, 0)),
                 "L", (-0.7, 4, -3.5), (-1, 0.1, 0.3), h=(0, 0.6, -1)), "R", (0.7, 4, -3.5), (1, 0.1, 0.3), h=(0, 0.6, -1))
TV_HIT = palm(palm(body(TG, rootP=(0, -0.82, -0.5), rootR=(14, 0, 0), waist=(10, 0, 0), neck=(-16, 0, 0)),
                   "L", (-0.55, 0.3, -6), (-0.9, -0.6, 0.1), 0.4), "R", (0.55, 0.3, -6), (0.9, -0.6, 0.1), 0.4)
TV_HIT2 = body(with_(TV_HIT, strL=V(0.55), strR=V(0.55)), rootP=(0, -0.85, -0.56), waist=(12, 0, 0))
TV_PRESS = with_(TV_HIT, strL=V(0.3), strR=V(0.3))
BOW_WIDE = V(-0.75, A, -1.5)


def tv(t):
    d = TV_FN(t)
    if 33 / 30 < t < 60 / 30:
        # pushing the wave on: both palms circle slowly forward and back, the weight rocking with them
        k = P.smooth(min(1.0, (t - 33 / 30) / 0.25)) * P.smooth(min(1.0, (60 / 30 - t) / 0.3))
        ph = 2 * math.pi * (t - 33 / 30) / 0.9
        d = with_(d)
        for s, x in (("L", -1), ("R", 1)):
            d["w" + s] = d["w" + s] + V(0.12 * x * math.sin(ph), 0.18 * math.sin(ph + 1.2), -0.16 * (1 - math.cos(ph))) * k
        d["rootP"] = d["rootP"] + V(0, 0, -0.06 * (1 - math.cos(ph))) * k
    return grounded(d)


TV_FN = body_fn([
    K(0, TG), K(8, TV_LOW, "hold"), K(14, TV_OUT), K(20, TV_UP), K(24, TV_PEAK, "hold"), K(26.5, TV_TOP, "strike"),
    K(30, TV_HIT), K(31, TV_HIT2, "hold"), K(34, TV_PRESS, "hold"), K(58, TV_PRESS, "hold"),
    K(64, body(TV_SET, rootP=(0, -0.62, 0.0))), K(75, TG, "hold"),
], steps={"L": (LEAD, [(1, 6, HORSE_L), (27, 30, BOW_WIDE), (60, 64, HORSE_L), (66, 71, LEAD)], 0.35),
          "R": (ST["aR"], [(2, 7, HORSE_R), (68, 73, ST["aR"])], 0.35)},
    post=posts(tremor(20, 26, 0.8), jolts((30, 2.4, 0.2), (55, 1.2, 0.1)), tremor(34, 58, 0.5)),
    lead={"root": 1.0, "waist": 0.5, "neck": -1.5})
from lib import hit_markers, spec  # noqa: E402

_s = spec("power:tide:v:1")
clip("Tide_V_RogueWave", _s["durF"], tv, priority="Action2", hands="root", markers=hit_markers(_s, {"Hit2": 55 / 30}),
     spec_key="power:tide:v:1",
     note="ultimate: sink into a horse stance and sweep the palms low over the ground, rise with the arms circling up "
          "overhead as the wave climbs, a held breath, then step and crash both palms forward to send it, pushing it "
          "on with circling hands")

# ---------------------------------------------------------------- F: Surf (ride from 9)
# Down into a crouch with the arms swept low and back, then a hop and a quarter turn onto the water rising under
# the feet; land side-on in the surf stance (Tide_SurfLoop carries on).
SURF = arm(arm(body(leg(leg(P.pose(), "L", (-0.25, A, -0.8), (0.8, 0.1, -0.6), (0, -70, 0)), "R", (0.25, A, 0.8), (0.8, 0.1, -0.6), (0, -70, 0)),
                    rootP=(0, -0.55, 0.0), rootR=(6, -62, 0), waist=(4, 18, 0), neck=(-4, 32, 0)),
               "L", (-1.75, 0.55, -0.9), (-0.6, -1, 0.2), (-0.3, 0.2, -1)), "R", (1.75, 0.15, 0.7), (0.4, -1, 0.3), (0.4, -0.2, 0.9))
TF_CROUCH = ua(ua(body(TG, rootP=(0, -0.85, 0.1), rootR=(18, -10, 0), waist=(14, 0, 0), neck=(-16, 0, 0)),
                  "L", (-1.25, -0.9, 0.2), (-1, -0.2, 0.4), (-0.2, -0.8, 0.5)), "R", (1.25, -0.9, 0.3), (1, -0.2, 0.4), (0.2, -0.8, 0.5))
TF_HOP = in_root(body(with_(SURF, aL=V(-0.25, A + 0.55, -0.8), aR=V(0.25, A + 0.55, 0.8)), rootP=(0, -0.1, 0.0), rootR=(2, -40, 0)))
TF_HOP = aim(aim(TF_HOP, "L", (-4, 2.5, -2), (-0.6, -1, 0.2), h=(-0.4, 0.6, -0.6)), "R", (4, 1.5, 1.5), (0.6, -1, 0.2), h=(0.4, 0.4, 0.6))
TF_LAND = in_root(with_(SURF, rootP=V(0, -0.72, 0)))
SURF_R = in_root(SURF)
move("Tide_F_Surf", "power:tide:f:1", [
    K(0, TG), K(5, TF_CROUCH, "hold"), K(9, TF_HOP, "snap"), K(13, TF_LAND, "hold"), K(19, SURF_R, "hold"),
], steps={"L": (LEAD, [(6, 12, SURF["aL"])], 0.55), "R": (ST["aR"], [(6, 12, SURF["aR"])], 0.55)},
    lead={"root": 0.5, "neck": -1.0}, hands="root", post=jolts((13, 0.8, 0.1)), extra={"Ride": 9 / 30},
    note="down into a crouch with the arms swept low, a hop and a quarter turn onto the rising water, landing side-on "
         "in the surf stance (Tide_SurfLoop carries on)")


def surf_loop(t):
    """Riding the wave: side-on, knees soft, arms out; a slow bob and roll with the swell, the lead hand steering
    the water in a slow circle."""
    a = 2 * math.pi * t / 1.2
    d = with_(SURF)
    d["rootP"] = d["rootP"] + V(0, 0.08 * math.sin(a), 0.03 * math.sin(a + 1))
    d["rootR"] = d["rootR"] + V(2 * math.sin(a + 0.6), 0, 3 * math.sin(a))
    d["waist"] = d["waist"] + V(-2 * math.sin(a + 0.6), 3 * math.sin(a * 0.5), -2 * math.sin(a))
    d["wL"] = d["wL"] + V(0.1 * math.cos(a), 0.14 * math.sin(a + 1.2), 0.08 * math.sin(a))
    d["wR"] = d["wR"] + V(0, -0.08 * math.sin(a + 1.2), 0)
    return grounded(d)


clip("Tide_SurfLoop", 36, surf_loop, loop=True, priority="Movement", note="riding the wave (plays while the surf lasts)")

# ---------------------------------------------------------------- the water M1 chain (Tide and Ice)
# Upper body over the legs' own walk or idle. Tai Chi palms: each strike is the end of a circle. The lead palm
# circles in and strikes out (1), the rear palm sweeps round in a wide flat arc (2), both palms rise from low and
# push up and out (3), and the finisher steps in behind a double palm push (4). Each loads the other way first and
# whips through with the chest; the other hand never dangles (it guards or draws back to the hip).
UG = in_root(guard(waist=(4, -12, 0), neck=(-4, 12, 0), wL=(-0.42, 0.42, -1.5), pL=(-0.6, -1, 0.1), hL=(0.15, 1, -0.4),
                   wR=(0.5, -0.12, -1.25), pR=(0.6, -1, 0.3), hR=(-0.25, 0.7, -0.7)))


def m1(t_hit, amp=1.0):
    return lambda t, d: shake(t - t_hit / 30, d, amp, until=0.08) if t > t_hit / 30 else d


W1_LOAD = ua(ua(body(UG, waist=(10, 16, 0), neck=(-8, -14, 0)), "L", (-0.95, -0.35, -0.85), (-0.8, -0.6, 0.3), (0.4, 0.4, -0.8)),
             "R", (0.55, 0.1, -1.35), (0.6, -1, 0.3), (-0.2, 0.9, -0.5))
W1_HIT = ua(palm(body(UG, waist=(8, -40, 0), neck=(-8, 38, 0)), "L", (-0.1, 0.5, -6), (-0.8, -0.6, 0.1), 0.45),
            "R", (0.75, -0.4, -1.0), (0.6, -1, 0.3), (-0.3, 0.5, -0.8))
W1_OVER = body(with_(W1_HIT, strL=V(0.55)), waist=(9, -44, 0))
W1_FLOW = ua(body(UG, waist=(5, -24, 0), neck=(-5, 22, 0)), "L", (-0.65, 0.15, -1.45), (-0.8, -0.6, 0.1), (0.3, 0.8, -0.5))
register("water", 1, body_fn([K(0, UG, "windup"), K(3, W1_LOAD, "strike"), K(5, W1_HIT), K(6, W1_OVER, "hold"), K(8, W1_FLOW),
                              K(S1["durF"], UG, "hold")], post=m1(5), lead={"waist": 1.0, "neck": -1.0}),
         S1, keyed="upper", hands="root",
         note="the lead palm circles in low as the chest coils left, then the chest whips right and the palm strikes "
              "out at full reach, fingers up, the wrist leading")
W2_LOAD = ua(ua(body(UG, waist=(6, -36, 0), neck=(-6, 34, 0)), "R", (1.65, 0.55, 0.15), (1, -0.6, 0.6), (0.4, 0.6, 0.6)),
             "L", (-0.35, 0.45, -1.5), (-0.6, -1, 0.1), (0.2, 0.9, -0.4))
W2_MID = ua(body(UG, waist=(8, 4, 0), neck=(-6, -2, 0)), "R", (1.55, 0.55, -1.0), (1, -0.6, 0.3), (0.4, 0.4, -0.9))
W2_HIT = ua(aim(body(UG, waist=(10, 44, 0), neck=(-10, -42, 0)), "R", (-0.6, 0.5, -6), (1, -0.4, 0.3), 0.45, h=(-0.6, 0.6, -0.6), reach=0.97),
            "L", (-0.9, -0.2, -1.0), (-0.6, -1, 0.3), (0.3, 0.6, -0.7))
W2_OVER = body(with_(W2_HIT, strR=V(0.55)), waist=(11, 49, 0))
register("water", 2, body_fn([K(0, UG, "windup"), K(2.5, W2_LOAD, "strike"), K(4, W2_MID, "strike"), K(5, W2_HIT), K(6, W2_OVER, "hold"),
                              K(8, W2_HIT, "hold"), K(S2["durF"], UG, "hold")], post=m1(5), lead={"waist": 1.0, "neck": -1.0}),
         S2, keyed="upper", hands="root",
         note="the rear palm swings out and back past the shoulder as the chest coils right, then sweeps round flat across "
              "the front in a wide arc as the chest whips left")
W3_DIP = ua(ua(body(UG, waist=(24, -16, 0), neck=(-20, 14, 0)), "L", (-0.55, -1.1, -1.0), (-0.8, -0.4, 0.3), (0.2, -0.5, -0.8)),
            "R", (0.55, -1.1, -1.0), (0.8, -0.4, 0.3), (-0.2, -0.5, -0.8))
W3_HIT = palm(palm(body(UG, waist=(-14, 20, 0), neck=(10, -18, 0)), "L", (-0.5, 2.6, -5), (-0.8, -0.5, 0.2), 0.35, up=1.2),
              "R", (0.5, 2.6, -5), (0.8, -0.5, 0.2), 0.35, up=1.2)
W3_OVER = body(with_(W3_HIT, strL=V(0.45), strR=V(0.45)), waist=(-16, 22, 0))
register("water", 3, body_fn([K(0, UG, "windup"), K(3, W3_DIP, "strike"), K(5, W3_HIT), K(6, W3_OVER, "hold"), K(8, W3_HIT, "hold"),
                              K(S3["durF"], UG, "hold")], post=m1(5), lead={"waist": 1.0, "neck": -1.0}),
         S3, keyed="upper", hands="root",
         note="both palms sink low as the chest bows and coils, then rise together and push up and out, the chest "
              "opening and turning through it")
WS4 = in_root(WS)
W4_COIL = ua(ua(body(WS4, rootP=(0, -0.5, 0.25), rootR=(0, -26, 0), waist=(0, -20, 0), neck=(0, 40, 0)),
                "L", (0.2, 0.0, -1.2), (-0.8, -0.6, 0.3), (0.4, 0.6, -0.7)), "R", (1.2, -0.2, -0.9), (1, -0.6, 0.3), (-0.2, 0.7, -0.7))
W4_DRIVE = ua(ua(body(WS4, rootP=(0, -0.58, -0.2), rootR=(8, -6, 0), waist=(4, 0, 0), neck=(-8, 8, 0)),
                 "L", (-0.45, 0.15, -1.45), (-0.8, -0.6, 0.3), (0.2, 0.8, -0.6)), "R", (0.55, 0.15, -1.45), (0.8, -0.6, 0.3), (-0.2, 0.8, -0.6))
W4_HIT = palm(palm(body(WS4, rootP=(0, -0.66, -0.55), rootR=(14, 4, 0), waist=(10, 8, 0), neck=(-16, -6, 0)),
                   "L", (-0.45, 0.35, -6), (-0.9, -0.6, 0.1), 0.45), "R", (0.45, 0.35, -6), (0.9, -0.6, 0.1), 0.45)
W4_OVER = body(with_(W4_HIT, strL=V(0.58), strR=V(0.58)), rootP=(0, -0.68, -0.6), waist=(12, 10, 0))
W4_SET = with_(W4_HIT, strL=V(0.3), strR=V(0.3))
register("water", 4, body_fn([
    K(0, WS4, "windup"), K(4, W4_COIL, "windup"), K(6, W4_DRIVE, "strike"), K(7, W4_HIT), K(8, W4_OVER, "hold"), K(10, W4_SET, "hold"),
    K(15, ua(ua(body(WS4, rootP=(0, -0.42, -0.1)), "L", (-0.6, 0.3, -1.45)), "R", (0.6, 0.1, -1.35))), K(S4["durF"], WS4, "hold"),
], steps={"L": (LEAD, [(3, 6.5, BOW), (14, 19, LEAD)], 0.28)}, post=m1(7, 1.4), lead={"root": 1.0, "waist": 0.5, "neck": -1.0}),
    S4, hands="root",
    note="finisher: the weight sits back and coils right with both palms drawn in, then a step into the bow stance "
         "and both palms drive out together at chest height (Tai Chi's push)")

# ---------------------------------------------------------------- Sky Step (mid-air jumps) for water
# A water Shaper jumps off a spout of water. The first air jump: a quick tuck, then both legs drive straight down
# together onto the water bursting up under them while the arms sweep up and round in a big circle (Tai Chi's
# arcs) and open out. The second: a corkscrew, one full turn about the body's own axis with the arms drawn in,
# the water spiralling round it, then open.
SKW_TUCK = aim(aim(body(leg(leg(TG, "L", (-0.42, A + 1.35, -0.45), (-0.2, 0.3, -1), (20, 0, 0)), "R", (0.42, A + 1.3, -0.35), (0.2, 0.3, -1), (25, 0, 0)),
                        rootP=(0, 0.25, 0), rootR=(10, 0, 0), waist=(8, 0, 0), neck=(-12, 0, 0)),
                   "R", (1.6, -0.6, -2.5), (1, -0.4, 0.3), h=(0.2, -0.4, -1), reach=0.8), "L", (-1.6, -0.6, -2.5), (-1, -0.4, 0.3), h=(-0.2, -0.4, -1), reach=0.8)
SKW_PUSH = aim(aim(body(leg(leg(TG, "L", (-0.35, A - 0.35, 0.05), (-0.2, 0.1, -1), (45, 0, 0)), "R", (0.35, A - 0.35, 0.1), (0.2, 0.1, -1), (45, 0, 0)),
                        rootP=(0, 0.05, 0.0), rootR=(-4, 0, 0), waist=(-8, 0, 0), neck=(-12, 0, 0)),
                   "R", (2.5, 2.6, 0.2), (1, -0.3, 0.2), 0.2, h=(0.6, 0.8, 0), reach=0.97),
               "L", (-2.5, 2.6, 0.2), (-1, -0.3, 0.2), 0.2, h=(-0.6, 0.8, 0), reach=0.97)
SKW_RISE = body(with_(SKW_PUSH, strR=V(0.1), strL=V(0.1)), rootP=(0, 0.05, 0.02), waist=(-10, 0, 0))
SKW_KNEES = aim(aim(body(leg(leg(TG, "L", (-0.55, A + 1.15, -0.5), (-0.4, 0.3, -1), (25, 0, 0)), "R", (0.55, A + 0.95, -0.35), (0.4, 0.3, -1), (25, 0, 0)),
                         rootP=(0, 0.2, 0), rootR=(6, 0, 0), waist=(4, 0, 0), neck=(-8, 0, 0)),
                    "R", (4, 0.8, -1.5), (0.4, -1, 0.3), h=(1, 0.3, -0.3), reach=0.9), "L", (-4, 0.8, -1.5), (-0.4, -1, 0.3), h=(-1, 0.3, -0.3), reach=0.9)
SKW_OPEN = aim(aim(body(leg(leg(TG, "L", (-0.5, A + 0.45, -0.55), (-0.2, 0.1, -1), (15, 0, 0)), "R", (0.5, A + 0.6, 0.4), (0.2, 0.1, -1), (25, 0, 0)),
                        rootP=(0, 0.05, 0), rootR=(4, 0, 0), waist=(2, 0, 0), neck=(-4, 0, 0)),
                   "R", (4, -0.4, -1.2), (0.2, -1, 0.3), h=(1, 0.1, -0.2), reach=0.92), "L", (-4, -0.4, -1.2), (-0.2, -1, 0.3), h=(-1, 0.1, -0.2), reach=0.92)
clip("SkyStep_Water", 14, body_fn([
    K(0, SKW_TUCK, "strike"), K(2, SKW_PUSH), K(3, SKW_RISE, "hold"), K(5, SKW_RISE), K(9, SKW_KNEES), K(14, SKW_OPEN, "hold"),
], lead={"root": 0.5, "neck": -1.0}), kind="air", hands="root", markers={"Move": 0.0, "Burst": 1 / 30, "End": 14 / 30},
     note="a jump off a spout of water: a quick tuck, both legs drive down together onto it as the arms sweep up and "
          "round in a circle; knees up as it rises, then open")

# the second air jump: a corkscrew (one turn about the body's own axis), arms drawn in close
SKW_SCREW = ua(ua(body(leg(leg(TG, "L", (-0.2, A + 0.4, -0.1), (-0.3, 0.1, -1), (30, 0, 0)), "R", (0.2, A + 0.15, 0.15), (0.3, 0.1, -1), (35, 0, 0)),
                       rootP=(0, 0.15, 0), rootR=(0, 0, 0), waist=(0, 0, 0), neck=(-6, 0, 0)),
                  "R", (0.55, 0.55, -0.95), (1, -0.4, 0.3), (-0.6, 0.6, -0.4)), "L", (-0.55, 0.45, -0.95), (-1, -0.4, 0.3), (0.6, 0.6, -0.4))
SKW_SPIN = [body(SKW_SCREW, rootR=(0, a, 0)) for a in (0, -120, -240, -360)]
clip("SkyStep_Water2", 16, body_fn([
    K(0, SKW_TUCK, "strike"), K(2, SKW_SPIN[0], "linear"), K(5, SKW_SPIN[1], "linear"), K(8, SKW_SPIN[2], "linear"),
    K(11, SKW_SPIN[3]), K(16, body(SKW_OPEN, rootR=(4, -360, 0)), "hold"),
], lead={"neck": -1.0}), kind="air", hands="root", markers={"Move": 0.0, "Burst": 1 / 30, "End": 16 / 30},
     note="the second jump: a corkscrew, one full turn about the body with the arms drawn in as the water spirals "
          "round it, then open")
