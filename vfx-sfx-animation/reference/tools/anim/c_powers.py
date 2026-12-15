"""Power casts, Z X C V F for the five Phase 1 powers, and the ride loops (bible Sections 6 and 16). Each is full
body, timed to its spec: anticipation into the hit frame, the contact held, a settle. Ultimates (V) hold a
long charge and a long release with a live tremor so nothing freezes dead. While a caster walks, the client
plays the clip's upper-body copy over the legs (to_rbxmx writes both).
  Tide   Tai Chi: holding the ball, roll back, push; arcs that never stop (Flow)
  Stone  Hung Gar: the horse stance, stomps, double palms, a punching barrage (Root)
  Flame  Northern Shaolin: bow-stance punches, long lines, a breath-held burst (Snap)
  Gust   Baguazhang: palm changes, pivots and a full turn, circling hands (Spin)
  Ice    Tai Chi into hard angular holds (Flow, then lock)"""
import math

from lib import K, V, ANKLE_Y, arm, body, clip, grounded, hit_markers, leg, shake, spec, square, stance, step, with_
import pose as P

ST = stance()
SQ = square()
HORSE = body(leg(leg(SQ, "L", (-1.0, ANKLE_Y, -0.05), (-1, 0.1, -0.45), (0, 24, 0)), "R", (1.0, ANKLE_Y, -0.05), (1, 0.1, -0.45), (0, -24, 0)),
             rootP=(0, -0.66, 0.05))


def jolts(*events):
    """A decaying impact shake from each (frame, amplitude, seconds)."""
    def post(t, d):
        for f, amp, until in events:
            if t > f / 30:
                d = shake(t - f / 30, d, amp, until=until)
        return d
    return post


def tremor(f0, f1, amp):
    """A live tension tremor through a long hold (eased in and out), so an ultimate's hold never freezes."""
    def post(t, d):
        a, b = f0 / 30, f1 / 30
        if a < t < b:
            k = P.smooth(min(1.0, (t - a) / 0.15)) * P.smooth(min(1.0, (b - t) / 0.2))
            d = with_(d)
            d["waist"] = d["waist"] + V(amp * k * math.sin(t * 33), amp * 0.6 * k * math.sin(t * 27 + 1.3), 0)
            d["neck"] = d["neck"] + V(-amp * 0.5 * k * math.sin(t * 33), 0, 0)
        return d
    return post


def posts(*fns):
    def post(t, d):
        for f in fns:
            d = f(t, d)
        return d
    return post


def body_fn(keys, steps=None, post=None, pin=None):
    """fn(t) through key poses. steps: {"L"/"R": (start, [(f0, f1, to)], height)} moves a foot only while lifted.
    pin: {"L"/"R": ankle} keeps a foot exactly planted."""
    def fn(t):
        d = P.interp(keys, t)
        for side, (start, plan, h) in (steps or {}).items():
            d["a" + side] = step(t, start, plan, h)
        for side, a in (pin or {}).items():
            d["a" + side] = V(*a)
        d = grounded(d)
        return grounded(post(t, d)) if post else d
    return fn


def move(name, key, keys, *, steps=None, post=None, pin=None, extra=None, note="", kind="foot", priority="Action"):
    s = spec(key)
    clip(name, s["durF"], body_fn(keys, steps, post, pin), markers=hit_markers(s, extra), spec_key=key, note=note,
         kind=kind, priority=priority)
    return s


LEAD = ST["aL"]
LEAD_IN = V(-0.42, ANKLE_Y, -0.98)      # the lead foot a step forward (a bow stance)

# ================================================================ TIDE (Tai Chi)
TZ_LOAD = arm(arm(body(ST, rootP=(0, -0.36, 0.12), rootR=(4, -24, 0), waist=(2, -26, 0), neck=(-2, 32, 0)),
                  "R", (1.3, -0.3, 0.5), (1, -0.3, 0.6), (0.3, -1, 0.2)), "L", (-0.5, 0.62, -1.45), (-0.6, -1, 0.1), (0.1, 0.9, -0.4))
TZ_UP = arm(body(TZ_LOAD, waist=(-4, -12, 0), neck=(-2, 18, 0)), "R", (1.5, 1.45, -0.5), (1, 0.1, 0.3), (0.2, 1, -0.3))
TZ_HIT = arm(arm(body(ST, rootP=(0, -0.42, -0.16), rootR=(6, -8, 0), waist=(10, 28, 0), neck=(-8, -24, 0)),
                 "R", (0.45, 0.3, -1.45), (1, 0, -0.3), (0, -0.3, -1)), "L", (-1.2, 0.3, -0.7), (-1, -0.5, 0.2), (0, -0.5, -0.8))
TZ_FOLLOW = arm(body(TZ_HIT, waist=(12, 33, 0)), "R", (0.35, -0.25, -1.3), (1, -0.2, -0.2), (-0.2, -0.6, -0.8))
move("Tide_Z_WaterWhip", "power:tide:z:1", [
    K(0, ST, "windup"), K(4, TZ_LOAD), K(6.5, TZ_UP, "snap"), K(9, TZ_HIT), K(12, TZ_FOLLOW, "hold"),
    K(17, body(ST, rootP=(0, -0.34, 0.0))), K(22, ST, "hold"),
], post=jolts((9, 1.0, 0.1)), note="the right hand draws the water low behind the hip, swings it up and over and lashes it down across the front, wrist leading")

TX_BALL = arm(arm(body(ST, rootP=(0, -0.4, 0.1), rootR=(4, -22, 0), waist=(4, -24, 0), neck=(-4, 28, 0)),
                  "R", (1.15, -0.25, -0.6), (1, -0.6, 0.4), (-0.2, 0.3, -0.9)), "L", (0.55, 0.3, -1.3), (-0.6, -0.8, 0.2), (0.6, -0.2, -0.8))
TX_HIT = arm(arm(body(ST, rootP=(0, -0.42, -0.22), rootR=(6, -6, 0), waist=(8, 22, 0), neck=(-8, -18, 0)),
                 "R", (0.45, 0.55, -1.55), (0.9, -0.5, 0.2), (0, 1, -0.2)), "L", (-1.25, 0.2, -0.6), (-1, -0.6, 0.3), (0.2, 0.6, -0.8))
move("Tide_X_TideBolt", "power:tide:x:1", [
    K(0, ST, "windup"), K(5, TX_BALL, "hold"), K(9, TX_HIT), K(11, body(TX_HIT, rootP=(0, -0.43, -0.25), waist=(9, 24, 0)), "hold"),
    K(16, body(ST, rootP=(0, -0.34, 0.0))), K(22, ST, "hold"),
], post=jolts((9, 0.8, 0.08)), note="holding the ball: the water gathered at the right hip between both palms, then one palm pushes it out with the weight")

TC_REACH = arm(arm(body(ST, rootP=(0, -0.36, -0.22), rootR=(10, -10, 0), waist=(10, 6, 0), neck=(-12, 4, 0)),
                   "L", (-0.42, 0.5, -1.55), (-0.7, -0.6, 0.1), (0, -0.2, -1)), "R", (0.42, 0.45, -1.55), (0.7, -0.6, 0.1), (0, -0.2, -1))
TC_PULL = arm(arm(body(ST, rootP=(0, -0.44, 0.3), rootR=(-6, -20, 0), waist=(-8, -10, 0), neck=(8, 12, 0)),
                  "L", (-1.3, -0.3, 0.2), (-1, -0.4, 0.6), (0, -0.3, -1)), "R", (1.3, -0.35, 0.3), (1, -0.4, 0.6), (0, -0.3, -1))
move("Tide_C_Undertow", "power:tide:c:1", [
    K(0, ST, "windup"), K(5, TC_REACH, "hold"), K(9, TC_PULL), K(12, body(TC_PULL, rootP=(0, -0.45, 0.33)), "hold"), K(19, ST, "hold"),
], post=jolts((9, 1.2, 0.1)), note="roll back: both hands reach out and take hold, then the whole body sits back and yanks them in")

TV_SINK = arm(arm(body(HORSE, rootP=(0, -0.72, 0.1), rootR=(12, 0, 0), waist=(14, 0, 0), neck=(-6, 0, 0)),
                  "L", (-1.4, -0.55, 0.45), (-1, -0.4, 0.6), (0, -1, 0.3)), "R", (1.4, -0.55, 0.45), (1, -0.4, 0.6), (0, -1, 0.3))
TV_RISE = arm(arm(body(HORSE, rootP=(0, -0.42, 0.0), rootR=(-4, 0, 0), waist=(-12, 0, 0), neck=(-14, 0, 0)),
                  "L", (-1.45, 1.9, -0.45), (-1, 0.2, 0.3), (0, 1, 0.1)), "R", (1.45, 1.9, -0.45), (1, 0.2, 0.3), (0, 1, 0.1))
TV_PEAK = arm(arm(body(TV_RISE, rootP=(0, -0.38, 0.05), waist=(-15, 0, 0)), "L", (-1.4, 1.95, -0.3)), "R", (1.4, 1.95, -0.3))
TV_CRASH = arm(arm(body(HORSE, rootP=(0, -0.74, -0.18), rootR=(14, 0, 0), waist=(18, 0, 0), neck=(-16, 0, 0)),
                   "L", (-0.48, 0.35, -1.55), (-0.8, -0.5, 0.1), (0, 1, -0.2)), "R", (0.48, 0.35, -1.55), (0.8, -0.5, 0.1), (0, 1, -0.2))
TV_PRESS = arm(arm(body(TV_CRASH, rootP=(0, -0.7, -0.22), waist=(16, 0, 0)), "L", (-0.5, 0.42, -1.58)), "R", (0.5, 0.42, -1.58))
move("Tide_V_RogueWave", "power:tide:v:1", [
    K(0, HORSE, "windup"), K(8, TV_SINK, "hold"), K(20, TV_RISE), K(26, TV_PEAK, "hold"), K(30, TV_CRASH),
    K(40, TV_PRESS), K(55, TV_CRASH, "hold"), K(64, body(HORSE, rootP=(0, -0.6, 0.05))), K(75, HORSE, "hold"),
], post=posts(jolts((30, 2.4, 0.2)), tremor(31, 58, 0.7)), priority="Action2",
    note="ultimate: sink low and sweep the arms down and back, rise with them overhead raising the sea, then crash both palms forward and hold the wave on its way")

SURF = arm(arm(body(leg(leg(P.pose(), "L", (-0.25, ANKLE_Y, -0.8), (-0.5, 0.1, -1), (0, 62, 0)), "R", (0.25, ANKLE_Y, 0.8), (0.5, 0.1, -1), (0, 62, 0)),
                    rootP=(0, -0.55, 0.0), rootR=(6, 62, 0), waist=(4, -18, 0), neck=(-4, -40, 0)),
               "L", (-1.75, 0.55, -0.9), (-0.6, -1, 0.2), (-0.3, 0.2, -1)), "R", (1.85, 0.45, 0.55), (0.6, -1, 0.1), (0.4, 0.2, 0.9))
TF_CROUCH = arm(arm(body(ST, rootP=(0, -0.7, 0.05), rootR=(16, -10, 0), waist=(14, 0, 0)),
                    "L", (-1.2, -0.4, -0.7), (-1, -0.4, 0.4), (0, -1, -0.2)), "R", (1.2, -0.4, -0.5), (1, -0.4, 0.4), (0, -1, -0.2))
TF_HOP = body(with_(SURF, aL=V(-0.25, ANKLE_Y + 0.45, -0.8), aR=V(0.25, ANKLE_Y + 0.45, 0.8)), rootP=(0, -0.05, 0.0))
move("Tide_F_Surf", "power:tide:f:1", [
    K(0, ST, "windup"), K(5, TF_CROUCH, "hold"), K(9, TF_HOP, "snap"), K(13, with_(SURF, rootP=V(0, -0.68, 0)), "hold"), K(19, SURF, "hold"),
], post=jolts((13, 0.8, 0.1)), extra={"Ride": 9 / 30}, note="a crouch and a hop sideways onto the rising wave; lands in the surf stance (Tide_SurfLoop carries on)")


def surf_loop(t):
    """Riding the wave: side-on, knees soft, arms out; a slow bob and roll with the swell."""
    a = 2 * math.pi * t / 1.2
    d = with_(SURF)
    d["rootP"] = d["rootP"] + V(0, 0.08 * math.sin(a), 0.03 * math.sin(a + 1))
    d["rootR"] = d["rootR"] + V(2 * math.sin(a + 0.6), 0, 3 * math.sin(a))
    d["waist"] = d["waist"] + V(-2 * math.sin(a + 0.6), 3 * math.sin(a * 0.5), -2 * math.sin(a))
    d["wL"] = d["wL"] + V(0, 0.12 * math.sin(a + 1.2), 0)
    d["wR"] = d["wR"] + V(0, -0.12 * math.sin(a + 1.2), 0)
    return grounded(d)


clip("Tide_SurfLoop", 36, surf_loop, loop=True, priority="Movement", note="riding the wave (plays while the surf lasts)")

# ================================================================ STONE (Hung Gar)
SZ_LIFT = arm(arm(body(leg(ST, "L", (-0.42, ANKLE_Y + 0.55, -0.55), (-0.2, 0.4, -1), (0, -8, 0)), rootP=(0, -0.2, 0.15), rootR=(-2, -26, 0), waist=(0, -30, 0), neck=(0, 34, 0)),
                  "R", (1.3, -0.15, 0.35), (1, -0.5, 0.6), (0, 0.3, -1)), "L", (-0.5, 0.75, -1.45), (-0.6, -1, 0.1), (0.1, 0.8, -0.6))
SZ_HIT = arm(arm(body(leg(ST, "L", LEAD_IN, (-0.15, 0.1, -1), (0, -8, 0)), rootP=(0, -0.55, -0.32), rootR=(8, -4, 0), waist=(10, 30, 0), neck=(-10, -26, 0)),
                 "R", (0.45, 0.6, -1.55), (0.8, -0.6, 0.2), (0, 0.1, -1)), "L", (-1.25, -0.25, 0.3), (-1, -0.5, 0.6), (0, 0.3, -1))
move("Stone_Z_RockPunch", "power:stone:z:1", [
    K(0, ST, "windup"), K(5, SZ_LIFT, "hold"), K(9, SZ_HIT, "snap"), K(12, body(SZ_HIT, rootP=(0, -0.58, -0.34)), "hold"),
    K(17, body(with_(ST, aL=LEAD_IN), rootP=(0, -0.4, -0.1))), K(22, ST, "hold"),
], steps={"L": (LEAD, [(1, 5, (-0.42, ANKLE_Y + 0.55, -0.55)), (5, 8, LEAD_IN), (16, 21, LEAD)], 0.2)},
    post=jolts((8, 1.6, 0.12), (9, 1.2, 0.1)), extra={"Stomp": 8 / 30},
    note="the lead knee lifts and stamps a step in; the rear fist drives straight out on the landing")

SX_SCOOP = arm(arm(body(HORSE, rootP=(0, -0.78, 0.1), rootR=(14, 0, 0), waist=(18, 0, 0), neck=(-12, 0, 0)),
                   "L", (-0.6, -0.45, -1.1), (-1, -0.2, 0.2), (0.2, -0.3, -0.9)), "R", (0.6, -0.45, -1.1), (1, -0.2, 0.2), (-0.2, -0.3, -0.9))
SX_LIFT = arm(arm(body(HORSE, rootP=(0, -0.55, 0.12), rootR=(2, 0, 0), waist=(-4, 0, 0)),
                  "L", (-0.55, 0.6, -1.35), (-1, -0.4, 0.2), (0.2, 1, -0.1)), "R", (0.55, 0.6, -1.35), (1, -0.4, 0.2), (-0.2, 1, -0.1))
SX_HIT = arm(arm(body(HORSE, rootP=(0, -0.68, -0.22), rootR=(12, 0, 0), waist=(12, 0, 0), neck=(-12, 0, 0)),
                 "L", (-0.42, 0.75, -1.56), (-0.8, -0.5, 0.2), (0, 1, -0.2)), "R", (0.42, 0.75, -1.56), (0.8, -0.5, 0.2), (0, 1, -0.2))
move("Stone_X_BoulderToss", "power:stone:x:1", [
    K(0, HORSE, "windup"), K(4, SX_SCOOP, "hold"), K(7, SX_LIFT), K(9, SX_HIT, "snap"), K(12, body(SX_HIT, rootP=(0, -0.7, -0.24)), "hold"),
    K(22, HORSE, "hold"),
], post=jolts((4, 0.8, 0.08), (9, 1.8, 0.14)), extra={"Lift": 4 / 30},
    note="double palms: a deep scoop under the boulder, lift it to the chest, then shove it out with both hands")

SC_LOW = arm(arm(body(HORSE, rootP=(0, -0.62, 0.08), rootR=(8, 0, 0), waist=(8, 0, 0)),
                 "L", (-0.8, -0.5, -0.9), (-1, -0.3, 0.3), (0, 0.4, -0.9)), "R", (0.8, -0.5, -0.9), (1, -0.3, 0.3), (0, 0.4, -0.9))
SC_UP = arm(arm(body(HORSE, rootP=(0, -0.7, -0.05), rootR=(-2, 0, 0), waist=(-8, 0, 0), neck=(-6, 0, 0)),
                "L", (-0.7, 1.35, -1.15), (-1, -0.3, 0.2), (0, 0.3, -1)), "R", (0.7, 1.35, -1.15), (1, -0.3, 0.2), (0, 0.3, -1))
move("Stone_C_StoneWall", "power:stone:c:1", [
    K(0, HORSE, "windup"), K(5, SC_LOW, "hold"), K(9, SC_UP, "snap"), K(13, body(SC_UP, rootP=(0, -0.72, -0.06)), "hold"), K(22, HORSE, "hold"),
], steps={"R": (HORSE["aR"], [(2, 8, HORSE["aR"])], 0.55)}, post=jolts((8, 2.0, 0.15)), extra={"Stomp": 8 / 30},
    note="the right foot stamps as both palms heave up from low: the wall comes up out of the ground")

SV_KNEE = arm(arm(body(leg(HORSE, "R", (1.0, -1.6, -0.15), (1, 0.4, -0.3), (10, -24, 0)), rootP=(-0.15, -0.3, 0.05), rootR=(2, 0, 10), waist=(0, 0, -6)),
                  "L", (-2.3, 0.35, -0.45), (0, -1, 0.3), (-1, 0, -0.2)), "R", (2.3, 0.35, -0.45), (0, -1, 0.3), (1, 0, -0.2))
SV_SET = arm(arm(body(HORSE, rootP=(0, -0.72, 0.02)), "L", (-1.25, -0.3, 0.3), (-1, -0.5, 0.6), (0, 0.3, -1)), "R", (1.25, -0.3, 0.3), (1, -0.5, 0.6), (0, 0.3, -1))
PUNCH = [30 + i * 3.6 for i in range(6)]


def sv_punch(side, f):
    lead, back = ("R", "L") if side == "R" else ("L", "R")
    x = 1 if side == "R" else -1
    p = arm(arm(body(SV_SET, rootP=(0, -0.72, -0.08), waist=(6, 14 * x, 0), neck=(-6, -12 * x, 0)),
                lead, (0.42 * x, 0.45, -1.56), (0.8 * x, -0.6, 0.2), (0, 0.1, -1)), back, (-1.25 * x, -0.3, 0.3), (-x, -0.5, 0.6), (0, 0.3, -1))
    return K(f, p, "snap")


keys = [K(0, HORSE, "windup"), K(14, SV_KNEE, "hold"), K(22, body(SV_KNEE, rootP=(-0.16, -0.26, 0.05)), "hold"), K(26, SV_SET)]
for i, f in enumerate(PUNCH):
    keys.append(sv_punch("R" if i % 2 == 0 else "L", f))
keys += [K(PUNCH[-1] + 6, body(SV_SET, rootP=(0, -0.7, -0.04)), "hold"), K(68, HORSE, "hold")]
move("Stone_V_PillarBarrage", "power:stone:v:1", keys,
     steps={"R": (HORSE["aR"], [(2, 14, (1.0, -1.6, -0.15)), (22, 26, HORSE["aR"])], 0.0)},
     post=posts(jolts((26, 2.6, 0.22), *[(f, 1.1, 0.08) for f in PUNCH]), tremor(22, 26, 0.6)), priority="Action2",
     extra={"Stomp": 26 / 30, **{f"Punch{i + 1}": f / 30 for i, f in enumerate(PUNCH)}},
     note="ultimate: the knee lifts high with the arms spread, the stomp shakes the ground, then six alternating punches drive the pillars out in a line")

ROCK = arm(arm(body(SQ, rootP=(0, -0.68, 0.05), rootR=(12, 0, 0), waist=(10, 0, 0), neck=(-14, 0, 0)),
               "L", (-1.15, -0.35, -0.7), (-1, -0.4, 0.3), (0, -0.6, -0.8)), "R", (1.15, -0.35, -0.7), (1, -0.4, 0.3), (0, -0.6, -0.8))
RF_STOMP = arm(arm(body(leg(SQ, "R", (0.95, ANKLE_Y + 0.6, -0.1), (1, 0.4, -0.5), (0, -22, 0)), rootP=(-0.12, -0.35, 0.05), rootR=(2, 0, 8)),
                   "L", (-1.6, 0.5, -0.6), (-1, -0.6, 0.2)), "R", (1.6, 0.5, -0.6), (1, -0.6, 0.2))
move("Stone_F_RockSurf", "power:stone:f:1", [
    K(0, SQ, "windup"), K(5, RF_STOMP, "hold"), K(8, with_(SQ, rootP=V(0, -0.7, 0.05)), "snap"), K(12, body(ROCK, rootP=(0, -0.5, 0.05))),
    K(19, ROCK, "hold"),
], steps={"R": (SQ["aR"], [(1, 5, (0.95, ANKLE_Y + 0.6, -0.1)), (5, 8, SQ["aR"])], 0.0)}, post=jolts((8, 1.8, 0.14)),
    extra={"Ride": 9 / 30, "Stomp": 8 / 30}, note="a stamp raises the slab under the feet; drop into the rock-surf crouch (Stone_RockSurfLoop carries on)")


def rock_loop(t):
    """Riding the slab: a wide crouch, both arms pushing the earth along in turns, a heavy bob on each push."""
    a = 2 * math.pi * t / 0.9
    d = with_(ROCK)
    d["rootP"] = d["rootP"] + V(0, -0.06 * (1 + math.sin(2 * a)) / 2, 0)
    d["waist"] = d["waist"] + V(2 * math.sin(2 * a), 6 * math.sin(a), 0)
    d["wL"] = d["wL"] + V(0, -0.22 * math.sin(a), 0.35 * math.sin(a))
    d["wR"] = d["wR"] + V(0, 0.22 * math.sin(a), -0.35 * math.sin(a))
    return grounded(d)


clip("Stone_RockSurfLoop", 27, rock_loop, loop=True, priority="Movement", note="riding the slab (plays while the rock surf lasts)")

# ================================================================ FLAME (Northern Shaolin)
FZ_JAB = arm(body(ST, rootP=(0, -0.34, -0.06), waist=(6, -28, 0), neck=(-6, 28, 0)), "L", (-0.55, 0.72, -1.6), (-0.75, -0.5, 0.1), (0, 0.1, -1))
FZ_HIT = arm(arm(body(ST, rootP=(0, -0.4, -0.2), rootR=(6, -6, 0), waist=(8, 30, 0), neck=(-8, -26, 0)),
                 "R", (0.5, 0.68, -1.56), (0.8, -0.5, 0.2), (0, 0.1, -1)), "L", (-1.25, -0.3, 0.25), (-1, -0.5, 0.6), (0, 0.3, -1))
move("Flame_Z_FireFist", "power:flame:z:1", [
    K(0, ST, "windup"), K(3, arm(body(ST, rootP=(0, -0.36, 0.06), waist=(2, -8, 0)), "L", (-0.4, 0.62, -1.3)), "hold"), K(6, FZ_JAB, "snap"),
    K(9, FZ_HIT, "snap"), K(12, body(FZ_HIT, waist=(9, 33, 0)), "hold"), K(17, body(ST, rootP=(0, -0.32, 0))), K(22, ST, "hold"),
], post=jolts((6, 0.7, 0.07), (9, 1.2, 0.1)), extra={"Hit1": 6 / 30}, note="a long one-two: the lead fist snaps out, the rear fist follows through it as the lead pulls back to the hip")

FX_CH = arm(arm(body(ST, rootP=(0, -0.42, 0.12), rootR=(2, -22, 0), waist=(2, -28, 0), neck=(-2, 32, 0)),
                "R", (1.25, -0.35, 0.3), (1, -0.5, 0.6), (0, 0.3, -1)), "L", (-0.42, 0.62, -1.56), (-0.7, -0.6, 0.1), (0, 1, -0.2))
FX_HIT = arm(arm(body(leg(ST, "L", LEAD_IN), rootP=(0, -0.55, -0.34), rootR=(8, -6, 0), waist=(8, 32, 0), neck=(-8, -28, 0)),
                 "R", (0.45, 0.62, -1.56), (0.8, -0.6, 0.2), (0, 0.1, -1)), "L", (-1.25, -0.35, 0.3), (-1, -0.5, 0.6), (0, 0.3, -1))
move("Flame_X_Fireball", "power:flame:x:1", [
    K(0, ST, "windup"), K(4, FX_CH, "hold"), K(9, FX_HIT, "snap"), K(12, body(FX_HIT, rootP=(0, -0.57, -0.36)), "hold"),
    K(17, body(with_(ST, aL=LEAD_IN), rootP=(0, -0.4, -0.12))), K(22, ST, "hold"),
], steps={"L": (LEAD, [(3, 8, LEAD_IN), (15, 20, LEAD)], 0.22)}, post=jolts((9, 1.3, 0.1)),
    note="a bow-stance punch: the lead hand sights the target, the rear fist chambered at the hip drives out as the lead foot steps in")

FC_CROSS = arm(arm(body(ST, rootP=(0, -0.66, 0.05), rootR=(14, -10, 0), waist=(16, 0, 0), neck=(-10, 4, 0)),
                   "L", (0.32, 0.72, -1.42), (-0.8, -0.6, 0.2), (0.6, 0.6, -0.5)), "R", (-0.32, 0.88, -1.56), (0.8, -0.6, 0.2), (-0.6, 0.6, -0.5))
FC_BURST = arm(arm(body(ST, rootP=(0, -0.2, 0.0), rootR=(-4, -8, 0), waist=(-10, 0, 0), neck=(-8, 0, 0)),
                   "L", (-2.25, 0.1, -0.5), (0, -1, 0.3), (-1, 0.2, 0)), "R", (2.25, 0.1, -0.5), (0, -1, 0.3), (1, 0.2, 0))
move("Flame_C_FlameRing", "power:flame:c:1", [
    K(0, ST, "windup"), K(5, FC_CROSS, "hold"), K(9, FC_BURST, "snap"), K(13, body(FC_BURST, rootP=(0, -0.24, 0.0), waist=(-12, 0, 0)), "hold"),
    K(16, body(FC_BURST, rootP=(0, -0.3, 0.02))), K(25, ST, "hold"),
], post=jolts((9, 1.6, 0.12), (15, 0.8, 0.08)), extra={"Hit2": 15 / 30},
    note="breath held: the arms cross tight in a crouch, then the body bursts open, arms flung wide, and the ring goes out")

FV_SIDE = arm(arm(body(HORSE, rootP=(0, -0.6, 0.05)), "L", (-2.1, 0.25, -0.6), (0, -1, 0.3), (-1, 0, -0.2)), "R", (2.1, 0.25, -0.6), (0, -1, 0.3), (1, 0, -0.2))
FV_UP = arm(arm(body(HORSE, rootP=(0, -0.44, 0.02), rootR=(-2, 0, 0), waist=(-12, 0, 0), neck=(-12, 0, 0)),
                "L", (-1.45, 1.9, -0.4), (-1, 0.2, 0.3), (0, 1, 0)), "R", (1.45, 1.9, -0.4), (1, 0.2, 0.3), (0, 1, 0))
FV_CH = arm(arm(body(HORSE, rootP=(0, -0.76, 0.12), rootR=(12, 0, 0), waist=(12, 0, 0), neck=(-10, 0, 0)),
                "L", (-1.25, -0.3, 0.25), (-1, -0.5, 0.6), (0, 0.3, -1)), "R", (1.25, -0.3, 0.25), (1, -0.5, 0.6), (0, 0.3, -1))
FV_HIT = arm(arm(body(HORSE, rootP=(0, -0.7, -0.24), rootR=(14, 0, 0), waist=(14, 0, 0), neck=(-16, 0, 0)),
                 "L", (-0.42, 0.25, -1.56), (-0.8, -0.5, 0.2), (0, 1, -0.3)), "R", (0.42, 0.25, -1.56), (0.8, -0.5, 0.2), (0, 1, -0.3))
move("Flame_V_InfernoPillar", "power:flame:v:1", [
    K(0, HORSE, "windup"), K(8, FV_SIDE), K(16, FV_UP, "hold"), K(24, FV_CH, "hold"), K(30, FV_HIT, "snap"),
    K(42, body(FV_HIT, rootP=(0, -0.72, -0.27))), K(56, FV_HIT, "hold"), K(64, body(HORSE, rootP=(0, -0.62, 0.04))), K(74, HORSE, "hold"),
], post=posts(jolts((30, 2.4, 0.2)), tremor(31, 58, 0.8)), priority="Action2",
    note="ultimate: the arms circle out and up drawing in heat, both fists sink to the hips, then both palms drive down at the target and hold the pillar burning")

FF_CROUCH = arm(arm(body(ST, rootP=(0, -0.74, 0.12), rootR=(26, -8, 0), waist=(18, 0, 0), neck=(-24, 0, 0)),
                    "L", (-1.3, -0.6, 0.6), (-1, 0.3, 0.6), (0, -0.8, 0.5)), "R", (1.3, -0.6, 0.6), (1, 0.3, 0.6), (0, -0.8, 0.5))
FF_JET = arm(arm(body(leg(leg(ST, "L", (-0.42, -2.6, 0.75), (-0.2, -0.6, -1), (40, 0, 0)), "R", (0.42, -2.7, 1.0), (0.2, -0.6, -1), (45, 0, 0)),
                      rootP=(0, -0.1, 0.0), rootR=(38, 0, 0), waist=(6, 0, 0), neck=(-34, 0, 0)),
                 "L", (-1.3, -0.9, 0.8), (-1, 0.4, 0.4), (0, -0.7, 0.7)), "R", (1.3, -0.9, 0.8), (1, 0.4, 0.4), (0, -0.7, 0.7))
FF_LAND = body(with_(ST, aL=V(-0.5, ANKLE_Y, -0.5), aR=V(0.55, ANKLE_Y + 0.15, 0.45)), rootP=(0, -0.62, 0.0), rootR=(14, -12, 0))
move("Flame_F_FlameJet", "power:flame:f:1", [
    K(0, ST, "windup"), K(6, FF_CROUCH, "hold"), K(9, FF_JET, "snap"), K(17, body(FF_JET, rootR=(32, 0, 0))), K(20, FF_LAND, "snap"),
    K(26, ST, "hold"),
], post=jolts((9, 1.0, 0.08), (20, 1.4, 0.12)), kind="air", extra={"Move": 9 / 30, "Land": 20 / 30},
    note="a deep crouch with the arms swept back, then the fire jets fire and the body shoots forward low, legs trailing; a hard landing")

# ================================================================ GUST (Baguazhang)
GZ_WIND = arm(arm(body(ST, rootP=(0, -0.4, 0.12), rootR=(4, -30, 0), waist=(2, -36, 0), neck=(-2, 40, 0)),
                  "R", (1.35, -0.2, 0.2), (1, -0.5, 0.6), (0.2, 0.9, -0.3)), "L", (-0.42, 0.7, -1.5), (-0.6, -0.8, 0.1), (0.1, 1, -0.2))
GZ_HIT = arm(arm(body(leg(ST, "L", LEAD_IN), rootP=(0, -0.48, -0.3), rootR=(8, 0, 0), waist=(8, 26, 0), neck=(-8, -22, 0)),
                 "R", (0.45, 0.58, -1.56), (0.8, -0.6, 0.2), (0, 1, -0.25)), "L", (0.05, 0.25, -1.4), (-0.8, -0.6, 0.1), (0.3, 0.8, -0.4))
move("Gust_Z_AirPalm", "power:gust:z:1", [
    K(0, ST, "windup"), K(5, GZ_WIND, "hold"), K(9, GZ_HIT, "snap"), K(12, body(GZ_HIT, rootP=(0, -0.5, -0.32)), "hold"),
    K(17, body(with_(ST, aL=LEAD_IN), rootP=(0, -0.38, -0.1))), K(22, ST, "hold"),
], steps={"L": (LEAD, [(4, 8, LEAD_IN), (15, 20, LEAD)], 0.22)}, post=jolts((9, 1.1, 0.1)),
    note="a palm change: the body coils right with the palm low by the hip, then unwinds into a step and the palm shoots out, the other hand at the elbow")

GX_BACK = arm(arm(body(ST, rootP=(0, -0.38, 0.1), rootR=(2, -26, 0), waist=(-2, -40, 0), neck=(2, 42, 0)),
                  "R", (1.55, 0.95, 0.25), (1, -0.2, 0.6), (0.3, 0.2, 0.9)), "L", (-0.6, 0.6, -1.45), (-0.6, -0.8, 0.1), (0.2, 0.9, -0.4))
GX_HIT = arm(arm(body(ST, rootP=(0, -0.42, -0.2), rootR=(6, -4, 0), waist=(6, 30, 0), neck=(-6, -26, 0)),
                 "R", (0.5, 0.66, -1.55), (0.9, 0.1, 0.1), (-0.6, 0.0, -0.8)), "L", (-1.3, 0.35, -0.5), (-1, -0.5, 0.2), (-0.4, 0.6, -0.7))
GX_OVER = arm(body(GX_HIT, waist=(8, 38, 0)), "R", (0.25, 0.5, -1.45), (0.9, 0.1, 0.1), (-0.9, 0.0, -0.4))
move("Gust_X_GustShot", "power:gust:x:1", [
    K(0, ST, "windup"), K(5, GX_BACK, "hold"), K(9, GX_HIT, "snap"), K(11, GX_OVER, "hold"), K(16, body(ST, rootP=(0, -0.34, 0))), K(22, ST, "hold"),
], post=jolts((9, 1.0, 0.08)), note="the hand winds out and back past the shoulder, then slices flat across the front, fingers leading: the air goes with it")

GC_LOW = arm(arm(body(SQ, rootP=(0, -0.62, 0.05), rootR=(8, 0, 0), waist=(8, 0, 0)),
                 "L", (0.2, -0.4, -1.15), (-1, -0.3, 0.2), (0.3, -0.3, -0.9)), "R", (-0.2, -0.3, -1.3), (1, -0.3, 0.2), (-0.3, -0.3, -0.9))
GC_TOP = arm(arm(body(SQ, rootP=(0, -0.4, 0.02), rootR=(-2, 0, 0), waist=(-8, 0, 0), neck=(-8, 0, 0)),
                 "L", (-1.45, 1.85, -0.45), (-1, 0.2, 0.3), (0, 1, -0.2)), "R", (1.45, 1.85, -0.45), (1, 0.2, 0.3), (0, 1, -0.2))
GC_HIT = arm(arm(body(SQ, rootP=(0, -0.5, -0.05), rootR=(4, 0, 0), waist=(2, 0, 0), neck=(-4, 0, 0)),
                 "L", (-1.75, 0.85, -0.95), (-0.6, -1, 0.2), (-0.4, 0.8, -0.4)), "R", (1.75, 0.85, -0.95), (0.6, -1, 0.2), (0.4, 0.8, -0.4))
move("Gust_C_AirShield", "power:gust:c:1", [
    K(0, SQ, "windup"), K(3, GC_LOW), K(6.5, GC_TOP), K(9, GC_HIT, "snap"), K(13, body(GC_HIT, rootP=(0, -0.52, -0.06)), "hold"), K(22, SQ, "hold"),
], post=jolts((9, 0.8, 0.08)), note="both hands circle up from low and round outward, ending wide with the palms out: the shield wraps the body")


def gv(t):
    """Ultimate: a full turn on the lead foot with the arms out (the tornado winds up around the body), a landing
    in a wide stance, both palms thrust out to send it, then the hands circle to steer it."""
    d = P.interp(GVK, t)
    turn = P.curve([(0, 0), (4 / 30, 0), (14 / 30, -180), (24 / 30, -360, "hold"), (95 / 30, -360)], t)
    lift = P.curve([(0, 0), (4 / 30, 0, "hold"), (8 / 30, 1.0), (21 / 30, 1.0), (25 / 30, 0, "hold"), (95 / 30, 0)], t)
    w = P.curve([(0, 0), (4 / 30, 0, "hold"), (7 / 30, 1.0), (22 / 30, 1.0), (26 / 30, 0, "hold"), (95 / 30, 0)], t)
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
        tuck = hip + ry(0.15, -1.05, 0.55)            # the free foot tucked up behind the support knee
        base = ST["aR"]
        hw = max(0.0, (lift - 0.2) / 0.8)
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
GV_THRUST = arm(arm(body(ST, rootP=(0, -0.45, -0.24), rootR=(8, -10, 0), waist=(8, 4, 0), neck=(-10, 4, 0)),
                    "L", (-0.45, 0.55, -1.56), (-0.8, -0.5, 0.1), (0, 1, -0.2)), "R", (0.45, 0.55, -1.56), (0.8, -0.5, 0.1), (0, 1, -0.2))
GV_STEER = arm(arm(body(GV_THRUST, rootP=(0, -0.42, -0.18)), "L", (-0.5, 0.5, -1.45)), "R", (0.5, 0.5, -1.45))
GVK = [K(0, ST, "windup"), K(6, GV_SPIN), K(22, body(GV_SPIN, rootP=(0, -0.26, 0.0)), "hold"), K(26, body(ST, rootP=(0, -0.42, 0.08)), "hold"),
       K(30, GV_THRUST, "snap"), K(36, GV_STEER), K(70, GV_STEER, "hold"), K(82, body(ST, rootP=(0, -0.34, 0))), K(95, ST, "hold")]
s = spec("power:gust:v:1")
clip("Gust_V_Tornado", s["durF"], gv, priority="Action2", markers=hit_markers(s, {"Land": 26 / 30}), spec_key="power:gust:v:1",
     note="ultimate: a full turn on the lead foot with the arms out winds up the tornado, then both palms send it and the hands circle to steer it")

GF_CROUCH = arm(arm(body(ST, rootP=(0, -0.78, 0.1), rootR=(18, -8, 0), waist=(14, 0, 0), neck=(-14, 0, 0)),
                    "L", (-1.25, -0.65, -0.3), (-1, 0.2, 0.4), (0, -1, 0)), "R", (1.25, -0.65, -0.3), (1, 0.2, 0.4), (0, -1, 0))
GF_UP = arm(arm(body(leg(leg(ST, "L", (-0.35, -2.75, -0.15), (-0.2, 0.2, -1), (35, -8, 0)), "R", (0.35, -2.85, 0.1), (0.2, 0.2, -1), (40, 0, 0)),
                     rootP=(0, 0.1, 0.0), rootR=(-6, 0, 0), waist=(-10, 0, 0), neck=(-16, 0, 0)),
                "L", (-1.45, 1.95, -0.3), (-1, 0.2, 0.3), (0, 1, 0)), "R", (1.45, 1.95, -0.3), (1, 0.2, 0.3), (0, 1, 0))
GLIDE = arm(arm(body(leg(leg(P.pose(), "L", (-0.4, -2.75, 0.35), (-0.1, -0.3, -1), (30, 0, 0)), "R", (0.4, -2.65, 0.55), (0.1, -0.3, -1), (35, 0, 0)),
                     rootP=(0, 0.0, 0.0), rootR=(18, 0, 0), waist=(-6, 0, 0), neck=(-16, 0, 0)),
                "L", (-2.3, 0.6, 0.0), (0, -1, 0.4), (-1, 0, 0)), "R", (2.3, 0.6, 0.0), (0, -1, 0.4), (1, 0, 0))
move("Gust_F_Updraft", "power:gust:f:1", [
    K(0, ST, "windup"), K(6, GF_CROUCH, "hold"), K(9, GF_UP, "snap"), K(14, body(GF_UP, rootP=(0, 0.05, 0))), K(19, GLIDE, "hold"),
], kind="air", extra={"Move": 9 / 30}, note="a deep crouch, then the arms sweep up as the updraft throws the body high; it opens out into the glide")

# ================================================================ ICE (Tai Chi, then lock)
IZ_SCOOP = arm(arm(body(ST, rootP=(0, -0.5, 0.12), rootR=(8, -24, 0), waist=(8, -26, 0), neck=(-6, 30, 0)),
                   "L", (0.45, -0.3, -1.25), (-1, -0.3, 0.2), (0.5, -0.4, -0.8)), "R", (1.3, -0.35, -0.3), (1, -0.4, 0.4), (0.2, -0.6, -0.8))
IZ_FAN = arm(arm(body(ST, rootP=(0, -0.42, -0.2), rootR=(6, -6, 0), waist=(6, 14, 0), neck=(-6, -12, 0)),
                 "L", (-1.0, 0.5, -1.35), (-0.8, -0.6, 0.1), (-0.3, 0, -1)), "R", (1.0, 0.5, -1.35), (0.8, -0.6, 0.1), (0.3, 0, -1))
FLICK = [14, 19, 24]


def iz_flick(side, f):
    x = 1 if side == "R" else -1
    other = "L" if side == "R" else "R"
    cock = arm(arm(body(IZ_FAN, waist=(4, -10 * x, 0), neck=(-4, 8 * x, 0)), side, (1.2 * x, 0.75, -0.9), (x, -0.4, 0.3), (0, 0.6, -0.8)),
               other, (-0.85 * x, 0.5, -1.35))
    hit = arm(arm(body(IZ_FAN, waist=(6, 16 * x, 0), neck=(-6, -14 * x, 0)), side, (0.42 * x, 0.62, -1.56), (0.8 * x, -0.5, 0.1), (0, 0.2, -1)),
              other, (-1.1 * x, 0.4, -1.0))
    return [K(f - 2.5, cock), K(f, hit, "snap")]


keys = [K(0, ST, "windup"), K(5, IZ_SCOOP, "hold"), K(9, IZ_FAN, "snap")]
for i, f in enumerate(FLICK):
    keys += iz_flick("L" if i % 2 == 0 else "R", f)
keys += [K(28, body(IZ_FAN, rootP=(0, -0.44, -0.18)), "hold"), K(37, ST, "hold")]
move("Ice_Z_IceShards", "power:ice:z:1", keys, post=jolts((9, 1.0, 0.08), *[(f, 0.6, 0.06) for f in FLICK]),
     extra={f"Shot{i + 1}": f / 30 for i, f in enumerate([9] + FLICK)},
     note="a low scoop sweeps up into a flat fan of both hands, then three snapped throws, hand after hand, each one a hard stop")

IX_DRAW = arm(arm(body(ST, rootP=(0, -0.38, 0.16), rootR=(2, -30, 0), waist=(-4, -40, 0), neck=(4, 42, 0)),
                  "R", (1.35, 1.15, 0.55), (1, -0.2, 0.6), (0, 0.4, -0.9), (0, 0, -1)), "L", (-0.45, 0.75, -1.55), (-0.6, -0.8, 0.1), (0, 0.2, -1))
IX_HIT = arm(arm(body(leg(ST, "L", LEAD_IN), rootP=(0, -0.5, -0.3), rootR=(8, -4, 0), waist=(10, 34, 0), neck=(-10, -30, 0)),
                 "R", (0.45, 0.55, -1.55), (0.9, -0.3, 0.1), (0, -0.1, -1), (0, -0.2, -1)), "L", (-1.25, -0.3, 0.2), (-1, -0.5, 0.5), (0, -0.6, -0.8))
IX_LOCK = arm(body(IX_HIT, waist=(12, 36, 0)), "R", (0.5, 0.2, -1.45), (0.9, -0.3, 0.1), (0, -0.4, -0.9))
move("Ice_X_FrostSpear", "power:ice:x:1", [
    K(0, ST, "windup"), K(5, IX_DRAW, "hold"), K(9, IX_HIT, "snap"), K(10.5, IX_LOCK, "hold"), K(14, IX_LOCK, "hold"),
    K(18, body(with_(ST, aL=LEAD_IN), rootP=(0, -0.38, -0.1))), K(22, ST, "hold"),
], steps={"L": (LEAD, [(3, 8, LEAD_IN), (16, 21, LEAD)], 0.22)}, post=jolts((9, 1.3, 0.1)),
    note="a javelin throw: the spear drawn back above the shoulder, the lead hand sighting, then a stepping throw that stops dead and holds")

IC_UP = arm(arm(body(ST, rootP=(0, -0.24, 0.05), rootR=(-2, -10, 0), waist=(-6, 0, 0), neck=(-6, 0, 0)),
                "L", (-0.55, 0.85, -1.38), (-1, -0.4, 0.2), (0, -0.2, -1)), "R", (0.55, 0.85, -1.38), (1, -0.4, 0.2), (0, -0.2, -1))
IC_HIT = arm(arm(body(ST, rootP=(0, -0.8, 0.0), rootR=(22, -10, 0), waist=(22, 0, 0), neck=(-24, 0, 0)),
                 "L", (-0.7, -0.6, -1.1), (-1, 0.2, 0.3), (0, -0.4, -0.9)), "R", (0.7, -0.6, -1.1), (1, 0.2, 0.3), (0, -0.4, -0.9))
move("Ice_C_GlacierFloor", "power:ice:c:1", [
    K(0, ST, "windup"), K(5, IC_UP, "hold"), K(9, IC_HIT, "snap"), K(13, body(IC_HIT, rootP=(0, -0.82, 0.0)), "hold"), K(19, ST, "hold"),
], post=jolts((9, 1.8, 0.14)), note="the hands rise to the chest palms down, then the body drops and both palms slam flat toward the ground: the floor freezes out from them")

IV_UP = arm(arm(body(SQ, rootP=(0, -0.36, 0.02), rootR=(-2, 0, 0), waist=(-12, 0, 0), neck=(-16, 0, 0)),
                "L", (-1.45, 1.9, -0.35), (-1, 0.2, 0.3), (0, 1, 0)), "R", (1.45, 1.9, -0.35), (1, 0.2, 0.3), (0, 1, 0))
IV_MID = arm(arm(body(SQ, rootP=(0, -0.46, 0.04), waist=(-4, 0, 0)), "L", (-2.1, 0.9, -0.5), (0, -1, 0.3), (-1, 0.3, 0)), "R", (2.1, 0.9, -0.5), (0, -1, 0.3), (1, 0.3, 0))
IV_HIT = arm(arm(body(HORSE, rootP=(0, -0.8, -0.04), rootR=(16, 0, 0), waist=(20, 0, 0), neck=(-20, 0, 0)),
                 "L", (-2.05, -0.45, -0.6), (0, -1, 0.3), (-0.8, -0.6, 0)), "R", (2.05, -0.45, -0.6), (0, -1, 0.3), (0.8, -0.6, 0))
move("Ice_V_AvalancheCrown", "power:ice:v:1", [
    K(0, SQ, "windup"), K(10, IV_MID), K(20, IV_UP), K(26, body(IV_UP, rootP=(0, -0.32, 0.02), waist=(-14, 0, 0)), "hold"),
    K(30, IV_HIT, "snap"), K(48, body(IV_HIT, rootP=(0, -0.78, -0.03)), "hold"), K(54, body(IV_HIT, rootP=(0, -0.76, -0.02))),
    K(62, SQ, "hold"),
], post=posts(jolts((30, 2.4, 0.2), (36, 1.2, 0.1), (42, 1.2, 0.1)), tremor(20, 29, 0.5), tremor(31, 50, 0.5)), priority="Action2",
    extra={"Hit2": 36 / 30, "Hit3": 42 / 30},
    note="ultimate: the arms lift slowly out and overhead and the crown of ice forms above; they crash down to the sides and the spikes erupt in three rings")

SKATE = body(with_(ST, aL=V(-0.45, ANKLE_Y, -0.2), aR=V(0.5, ANKLE_Y, 0.25), ftL=V(0, 10, 0), ftR=V(0, -30, 0)),
             rootP=(0, -0.62, 0.0), rootR=(20, 0, 0), waist=(4, 0, 0), neck=(-22, 0, 0))
SKATE = arm(arm(SKATE, "L", (-1.0, -0.2, -1.2), (-1, -0.3, 0.3), (0, -0.4, -0.9)), "R", (1.3, -0.4, 0.5), (1, -0.3, 0.4), (0, -0.8, 0.5))
IF_CROUCH = body(SKATE, rootP=(0, -0.72, 0.05))
move("Ice_F_IcePath", "power:ice:f:1", [
    K(0, ST, "windup"), K(5, arm(IF_CROUCH, "R", (1.2, -0.5, -0.5)), "hold"), K(9, SKATE, "snap"), K(19, SKATE, "hold"),
], steps={"R": (ST["aR"], [(2, 6, (0.5, ANKLE_Y, 0.25))], 0.2), "L": (LEAD, [(5, 9, (-0.45, ANKLE_Y, -0.2))], 0.18)},
    post=jolts((9, 0.8, 0.08)), extra={"Ride": 9 / 30}, kind="glide",
    note="ice spreads under the feet: a crouch and a push into the skate (Ice_SkateLoop carries on)")


def skate_loop(t):
    """Skating: long side pushes from each leg in turn, the other foot gliding under the body, the arms swinging
    across against the push, the chest low and forward."""
    a = 2 * math.pi * t / (32 / 30)
    d = with_(SKATE)
    # each foot pushes out to its own side and back while on the ice, lifts and swings back in under the body
    for side, ph, x0 in (("R", 0.0, 0.5), ("L", math.pi, -0.45)):
        u = math.sin(a + ph)
        out = max(0.0, u)
        lift = max(0.0, -math.sin(a + ph + 0.6)) * 0.18
        sgn = 1 if side == "R" else -1
        d["a" + side] = V(x0 + sgn * 0.55 * out, ANKLE_Y + lift, 0.05 + 0.5 * out - 0.25 * (1 - out))
        d["ft" + side] = V(0, -30 * sgn * out + (10 if side == "L" else -10), 0)
    d["rootP"] = V(0.18 * math.sin(a + math.pi / 2), -0.62 - 0.04 * math.cos(2 * a), 0.0)
    d["rootR"] = V(20, 8 * math.sin(a), -4 * math.sin(a + math.pi / 2))
    d["waist"] = V(4, -10 * math.sin(a), 0)
    d["wL"] = V(-0.95 + 0.5 * math.sin(a), -0.2, -1.1 + 0.5 * math.sin(a))
    d["wR"] = V(0.95 + 0.5 * math.sin(a), -0.2, -0.3 - 0.8 * math.sin(a))
    return grounded(d)


clip("Ice_SkateLoop", 32, skate_loop, loop=True, priority="Movement", kind="glide", note="skating on the ice path (plays while it lasts)")
