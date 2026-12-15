"""Brawler (bible Section 7: plain punches and kicks; Section 16: street fighting). Orthodox stance, left foot
forward. M1 1-3 are upper-body clips (the legs keep walking or idling under them): lead jab, rear cross, lead
hook. The finisher is a full-body rear roundhouse kick. Z Haymaker, X Shoulder Rush, C Uppercut (launcher)."""
from lib import (K, V, ANKLE_Y, arm, body, clip, guard, hit_markers, leg, spec, stance, step, timeline,
                 with_, shake)
import pose as P

G = guard()

# ---------------------------------------------------------------- M1 1: lead jab (10 f, hit on 5)
s = spec("style:brawler:m1:1")
JAB_LOAD = arm(body(G, waist=(3, -6, 0), neck=(-3, 8, 0)), "L", (-0.36, 0.66, -1.08), (-0.5, -1, 0.2), (0, 0.8, -0.6))
JAB_HIT = arm(body(G, waist=(6, -28, -2), neck=(-6, 27, 2)), "L", (-0.6, 0.74, -1.62), (-0.75, -0.55, 0.1), (0, 0.12, -1))
JAB_OVER = arm(body(G, waist=(7, -31, -2), neck=(-7, 29, 2)), "L", (-0.62, 0.75, -1.64), (-0.75, -0.55, 0.1), (0, 0.1, -1))
JAB_BACK = arm(body(G, waist=(4, -16, -1), neck=(-4, 16, 1)), "L", (-0.42, 0.72, -1.3), (-0.5, -1, 0.2), (0, 0.7, -0.7))
clip("Brawler_M1_1", s["durF"], timeline([
    K(0, G, "windup"), K(3, JAB_LOAD, "snap"), K(5, JAB_HIT), K(6, JAB_OVER, "hold"), K(7, JAB_HIT),
    K(8.5, JAB_BACK), K(s["durF"], G, "hold"),
]), keyed="upper", markers=hit_markers(s), spec_key="style:brawler:m1:1",
    note="lead jab: a small load, snapped out with the shoulder, eyes held on the target, back to the chin")

# ---------------------------------------------------------------- M1 2: rear cross (12 f, hit on 5)
s = spec("style:brawler:m1:2")
CROSS_LOAD = arm(body(G, waist=(2, -18, 1), neck=(-2, 18, -1)), "R", (0.52, 0.58, -0.95), (0.6, -1, 0.3), (0, 0.8, -0.6))
CROSS_HIT = arm(arm(body(G, waist=(8, 34, 3), neck=(-8, -32, -3)), "R", (0.6, 0.72, -1.62), (0.75, -0.5, 0.1), (0, 0.1, -1)),
                "L", (-0.3, 0.72, -1.12), (-0.5, -1, 0.3), (0.1, 0.8, -0.6))
CROSS_OVER = body(CROSS_HIT, waist=(9, 38, 3), neck=(-9, -35, -3))
CROSS_BACK = arm(body(G, waist=(4, 12, 1), neck=(-4, -10, -1)), "R", (0.5, 0.68, -1.25), (0.55, -1, 0.25), (0, 0.7, -0.7))
clip("Brawler_M1_2", s["durF"], timeline([
    K(0, G, "windup"), K(3, CROSS_LOAD, "snap"), K(5, CROSS_HIT), K(6, CROSS_OVER, "hold"), K(7.5, CROSS_HIT),
    K(9, CROSS_BACK), K(s["durF"], G, "hold"),
]), keyed="upper", markers=hit_markers(s), spec_key="style:brawler:m1:2",
    note="rear cross: hips and chest turn through the punch, the lead hand stays home")

# ---------------------------------------------------------------- M1 3: lead hook (14 f, hit on 5)
s = spec("style:brawler:m1:3")
HOOK_LOAD = arm(body(G, waist=(2, 22, 2), neck=(-2, -14, -2)), "L", (-1.12, 0.74, -0.78), (-0.4, 0.7, 0.5), (0.3, 0.6, -0.7))
HOOK_HIT = arm(body(G, waist=(6, -34, -4), neck=(-6, 30, 3)), "L", (-0.02, 0.78, -1.32), (-0.8, 0.55, 0.2), (0.9, 0.1, -0.45))
HOOK_OVER = arm(body(G, waist=(7, -40, -4), neck=(-7, 34, 3)), "L", (0.12, 0.78, -1.28), (-0.8, 0.55, 0.2), (0.95, 0.1, -0.3))
HOOK_BACK = arm(body(G, waist=(4, -20, -2), neck=(-4, 18, 2)), "L", (-0.4, 0.72, -1.25), (-0.5, -1, 0.2), (0.1, 0.75, -0.66))
clip("Brawler_M1_3", s["durF"], timeline([
    K(0, G, "windup"), K(3, HOOK_LOAD, "snap"), K(5, HOOK_HIT), K(6.5, HOOK_OVER, "hold"), K(8, HOOK_HIT),
    K(10.5, HOOK_BACK), K(s["durF"], G, "hold"),
]), keyed="upper", markers=hit_markers(s), spec_key="style:brawler:m1:3",
    note="lead hook: the elbow comes up level, the torso whips right, a held follow-through")

# ---------------------------------------------------------------- M1 4: rear roundhouse kick (22 f, hit on 7)
s = spec("style:brawler:m1:4")
ST = stance()
KICK_CHAMBER = body(
    leg(leg(ST, "R", (0.42, -1.75, -0.55), (1, 0.6, -0.6), (25, 20, 0)), "L", (-0.42, ANKLE_Y, -0.62), (-0.2, 0.1, -1), (0, -40, 0)),
    rootP=(0, -0.2, -0.05), rootR=(2, 30, 8), waist=(-2, 8, 2), neck=(0, -26, -6))
KICK_CHAMBER = arm(arm(KICK_CHAMBER, "L", (-0.45, 0.8, -1.15), (-0.5, -1, 0.2), (0.05, 0.75, -0.66)),
                   "R", (0.95, 0.2, -0.3), (0.6, -1, 0.4), (0, -0.4, -0.9))
KICK_HIT = body(
    leg(leg(ST, "R", (-0.25, -1.25, -1.78), (1, 0.9, 0.3), (60, 75, -10)), "L", (-0.42, ANKLE_Y, -0.62), (-0.3, 0.1, -1), (0, -75, 0)),
    rootP=(0, -0.15, 0.0), rootR=(-4, 62, 14), waist=(-6, 10, 6), neck=(4, -58, -12))
KICK_HIT = arm(arm(KICK_HIT, "L", (-0.55, 0.8, -1.05), (-0.5, -1, 0.3), (0.05, 0.75, -0.66)),
               "R", (1.05, -0.35, 0.55), (0.5, -1, 0.3), (0.2, -0.6, 0.8))
KICK_OVER = body(KICK_HIT, rootR=(-5, 68, 15), neck=(5, -62, -12))
KICK_RETRACT = body(leg(KICK_CHAMBER, "R", (0.3, -1.85, -0.35), (1, 0.6, -0.4), (25, 30, 0)), rootR=(2, 34, 8), neck=(0, -30, -6))


def kick_fn(t):
    d = P.interp(KICK_KEYS, t)
    # the support foot pivots on its ball: planted the whole time
    d["aL"] = V(-0.42, ANKLE_Y, -0.62)
    return shake(t - 7 / 30, d, 1.5, until=0.15) if t > 7 / 30 else d


KICK_KEYS = [K(0, ST, "windup"), K(4, KICK_CHAMBER, "snap"), K(7, KICK_HIT), K(8, KICK_OVER, "hold"),
             K(10, KICK_HIT), K(13, KICK_RETRACT), K(17, with_(ST, rootP=V(0, -0.34, 0.08))), K(s["durF"], ST, "hold")]
clip("Brawler_M1_4", s["durF"], kick_fn, markers=hit_markers(s), spec_key="style:brawler:m1:4",
     note="finisher: chamber the rear knee, pivot on the lead foot, the shin snaps through at waist height, "
          "held, re-chambered and set down")

# ---------------------------------------------------------------- Z: Haymaker (22 f, hit on 9)
s = spec("style:brawler:z:1")
HAY_WIND = arm(arm(body(ST, rootP=(0, -0.42, 0.28), rootR=(-2, -36, -4), waist=(-6, -30, 4), neck=(4, 52, -2)),
                   "R", (1.0, 1.05, 0.55), (0.6, -0.4, 1), (0.2, 0.9, 0.3)),
               "L", (-0.15, 0.75, -1.35), (-0.5, -1, 0.1), (0.2, 0.5, -0.8))
HAY_HIT = arm(arm(body(ST, rootP=(0, -0.36, -0.32), rootR=(14, 30, 6), waist=(14, 34, 6), neck=(-14, -46, -6)),
                  "R", (0.3, 0.5, -1.62), (0.8, 0.3, 0.2), (0.15, -0.2, -1)),
              "L", (-0.75, 0.45, -0.75), (-0.6, -1, 0.4), (0, -0.2, -1))
HAY_OVER = body(HAY_HIT, rootR=(16, 36, 7), waist=(16, 40, 6), rootP=(0, -0.38, -0.36))
HAY_RECOVER = arm(body(ST, rootP=(0, -0.34, -0.1), rootR=(8, 8, 2), waist=(6, 14, 2), neck=(-6, -8, -2)),
                  "R", (0.6, 0.55, -1.2), (0.6, -1, 0.3), (0, 0.6, -0.8))
clip("Brawler_Z_Haymaker", s["durF"], timeline([
    K(0, ST, "windup"), K(6, HAY_WIND, "hold"), K(7.5, with_(HAY_WIND, rootP=V(0, -0.44, 0.3)), "snap"), K(9, HAY_HIT),
    K(10.5, HAY_OVER, "hold"), K(13, HAY_HIT), K(17, HAY_RECOVER), K(s["durF"], ST, "hold"),
]), markers=hit_markers(s), spec_key="style:brawler:z:1",
    note="a big telegraphed overhand: weight back and the fist cocked high behind the head, a beat, then the "
         "whole body falls into it")

# ---------------------------------------------------------------- X: Shoulder Rush (27 f, hit on 9, 7.5 f dash)
s = spec("style:brawler:x:1")
RUSH_COIL = arm(arm(body(ST, rootP=(0, -0.75, 0.25), rootR=(22, -28, 0), waist=(10, -30, 0), neck=(-24, 40, 0)),
                    "L", (-0.15, 0.45, -1.05), (-1, -0.2, 0), (1, 0.1, -0.3)),
                "R", (0.55, 0.3, -0.9), (0.6, -1, 0.2), (-0.3, 0.6, -0.7))
RUSH_COIL = leg(leg(RUSH_COIL, "L", (-0.45, ANKLE_Y, -0.9), (-0.1, 0.1, -1), (0, -10, 0)), "R", (0.6, ANKLE_Y, 0.85), (0.2, 0.1, -1), (0, -30, 0))
RUSH = arm(arm(body(ST, rootP=(0, -0.62, -0.35), rootR=(30, -40, -4), waist=(12, -34, -2), neck=(-30, 54, 4)),
               "L", (-0.1, 0.42, -1.1), (-1, -0.1, 0), (1, 0.1, -0.2)),
           "R", (0.5, 0.25, -0.85), (0.6, -1, 0.2), (-0.3, 0.6, -0.7))
RUSH = leg(leg(RUSH, "L", (-0.4, -2.55, -1.25), (-0.1, 0.2, -1), (-15, -10, 0)), "R", (0.55, -2.75, 1.35), (0.2, -0.3, -1), (35, -25, 0))


def rush_fn(t):
    d = P.interp(RUSH_KEYS, t)
    # running in place while the dash carries the body: a quick 2-step stride over the active frames
    if 9 / 30 <= t <= 17 / 30:
        ph = (t - 9 / 30) / (8 / 30)
        k = P.math.sin(ph * P.math.pi * 2)
        d["aL"] = d["aL"] + V(0, max(0, k) * 0.35, -0.25 * k)
        d["aR"] = d["aR"] + V(0, max(0, -k) * 0.35, 0.25 * k)
    return d


RUSH_KEYS = [K(0, ST, "windup"), K(7, RUSH_COIL, "snap"), K(9, RUSH), K(16.5, with_(RUSH, rootP=V(0, -0.6, -0.42)), "hold"),
             K(20, body(RUSH_COIL, rootP=(0, -0.55, 0.05), rootR=(10, -20, 0))), K(s["durF"], ST, "hold")]
clip("Brawler_X_ShoulderRush", s["durF"], rush_fn, markers=hit_markers(s, {"DashStart": 9 / 30, "DashEnd": 16.5 / 30}),
     spec_key="style:brawler:x:1", kind="air",
     note="coiled low behind the lead shoulder, then driven forward through the dash with the shoulder leading")

# ---------------------------------------------------------------- C: Uppercut (19 f, hit on 7, launcher)
s = spec("style:brawler:c:1")
UP_DIP = arm(arm(body(ST, rootP=(0, -0.85, 0.05), rootR=(14, -20, -4), waist=(10, -24, -2), neck=(-12, 30, 2)),
                 "R", (0.45, -0.32, -0.75), (0.7, -0.6, 0.6), (0, 0.6, -0.8)),
             "L", (-0.35, 0.65, -1.2), (-0.5, -1, 0.2), (0.05, 0.75, -0.66))
UP_HIT = arm(arm(body(ST, rootP=(0, 0.02, -0.12), rootR=(-12, 26, 6), waist=(-8, 30, 4), neck=(10, -30, -4)),
                 "R", (0.32, 1.48, -1.05), (0.9, -0.3, 0.1), (0, 0.95, -0.3)),
             "L", (-0.45, 0.6, -1.0), (-0.6, -1, 0.3), (0, 0.5, -0.8))
UP_OVER = body(UP_HIT, rootP=(0, 0.06, -0.14), rootR=(-14, 30, 6))
clip("Brawler_C_Uppercut", s["durF"], timeline([
    K(0, ST, "windup"), K(5, UP_DIP, "snap"), K(7, UP_HIT), K(8, UP_OVER, "hold"), K(10, UP_HIT),
    K(14, body(ST, rootP=(0, -0.38, 0.0))), K(s["durF"], ST, "hold"),
]), markers=hit_markers(s), spec_key="style:brawler:c:1",
    note="dip low, then rise up onto the toes driving the rear fist straight up through the chin")
