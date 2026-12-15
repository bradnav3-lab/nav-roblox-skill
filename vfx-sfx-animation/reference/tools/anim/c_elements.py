"""Each element's M1 strike chain (bible Section 6: a power's M1 is an element strike; Section 16: martial arts by
element). M1 1-3 are upper-body clips over the legs' walk or idle; the finisher is full body. The same chain
serves every power of that element (Tide and Ice are Water: Ice flows, then locks).
  Water  Aikido + Wing Chun: open palms on curved paths, wrists leading, redirects (Flow)
  Earth  Sumo + Judo: heavy palm thrusts and a hammer fist from a low square base (Root)
  Fire   Muay Thai + Karate: snapping straight lines, the elbow, a round kick (Snap)
  Air    Capoeira + Taekwondo: open-hand swipes, a spinning backhand, a spinning hook kick (Spin)"""
import math

from lib import K, V, ANKLE_Y, arm, body, clip, grounded, guard, hit_markers, leg, shake, spec, square, stance, timeline, with_
import pose as P

POWERS = {"water": ["tide", "ice"], "earth": ["stone"], "fire": ["flame"], "air": ["gust"]}


def specs_for(element, i):
    return [f"power:{p}:m1:{i}" for p in POWERS[element]]


def register(element, i, fn, s, **k):
    clip(f"{element.capitalize()}_M1_{i}", s["durF"], fn, markers=hit_markers(s), spec_key=specs_for(element, i)[0], **k)
    EXTRA_SPECS[f"{element.capitalize()}_M1_{i}"] = specs_for(element, i)


EXTRA_SPECS = {}    # clip -> every spec it plays for (one element chain serves several powers)
S1, S2, S3, S4 = (spec(f"power:tide:m1:{i}") for i in (1, 2, 3, 4))   # every power shares the M1 frame data

# ================================================================ WATER: flowing palms
WG = guard(waist=(2, -10, 0), neck=(-2, 10, 0), hL=(0.1, 1, -0.3), hR=(-0.1, 1, -0.3))   # open hands, fingers up
W1_LOAD = arm(body(WG, waist=(2, 8, 0)), "L", (-0.85, 0.3, -1.38), (-0.6, -1, 0.2), (0.4, 0.6, -0.7))
W1_HIT = arm(body(WG, waist=(6, -26, -2), neck=(-6, 25, 2)), "L", (-0.5, 0.62, -1.62), (-0.7, -0.6, 0.1), (0.05, 1, -0.25))
register("water", 1, timeline([K(0, WG, "windup"), K(3, W1_LOAD, "snap"), K(5, W1_HIT), K(6.5, body(W1_HIT, waist=(7, -29, -2)), "hold"),
                               K(S1["durF"], WG, "hold")]), S1, keyed="upper",
         note="the lead hand circles low and rises into a vertical palm, the wrist leading")
W2_LOAD = arm(body(WG, waist=(2, -22, 1)), "R", (1.3, 0.45, -1.0), (1, -0.7, 0.3), (0.3, 0.9, -0.4))
W2_HIT = arm(arm(body(WG, waist=(7, 30, 2), neck=(-7, -28, -2)), "R", (0.3, 0.62, -1.62), (0.7, -0.6, 0.1), (-0.05, 1, -0.25)),
             "L", (-0.45, 0.5, -1.4), (-0.6, -1, 0.1), (0.1, 1, -0.3))
register("water", 2, timeline([K(0, WG, "windup"), K(3, W2_LOAD, "snap"), K(5, W2_HIT), K(7, body(W2_HIT, waist=(8, 34, 2)), "hold"),
                               K(S2["durF"], WG, "hold")]), S2, keyed="upper",
         note="the rear palm swings out wide and curls in to the centre line")
W3_LOAD = arm(arm(body(WG, waist=(2, 28, 0), neck=(-2, -26, 0)), "L", (-1.2, 0.6, -1.15), (-1, -0.6, 0.2), (-0.2, 1, -0.3)),
              "R", (-0.25, 0.4, -1.5), (0.4, -1, -0.2), (-0.3, 0.9, -0.4))
W3_HIT = arm(arm(body(WG, waist=(6, -30, 0), neck=(-6, 28, 0)), "L", (0.2, 0.6, -1.55), (-0.8, -0.6, -0.1), (0.6, 0.7, -0.4)),
             "R", (1.15, 0.55, -1.2), (1, -0.6, 0.1), (0.6, 0.6, -0.5))
register("water", 3, timeline([K(0, WG, "windup"), K(3, W3_LOAD, "snap"), K(5, W3_HIT), K(7.5, body(W3_HIT, waist=(7, -34, 0)), "hold"),
                               K(10, body(W3_HIT, waist=(4, -20, 0))), K(S3["durF"], WG, "hold")]), S3, keyed="upper",
         note="both palms sweep together across the front, a redirect that turns into a strike")
WS = with_(stance(), hL=V(0.1, 1, -0.3), hR=V(-0.1, 1, -0.3))
W4_LOAD = arm(arm(body(WS, rootP=(0, -0.42, 0.25), rootR=(0, -10, 0), waist=(-2, -10, 0)),
                  "L", (-0.7, 0.15, -1.35), (-0.6, -1, 0.2), (0.2, 0.9, -0.4)), "R", (0.7, 0.1, -1.35), (0.6, -1, 0.2), (-0.2, 0.9, -0.4))
W4_HIT = arm(arm(body(leg(WS, "L", (-0.42, ANKLE_Y, -1.2), (-0.15, 0.1, -1), (0, -6, 0)), rootP=(0, -0.55, -0.45), rootR=(14, 0, 0), waist=(8, 0, 0), neck=(-14, 0, 0)),
                 "L", (-0.42, 0.55, -1.62), (-0.8, -0.5, 0.1), (0, 1, -0.2)), "R", (0.42, 0.55, -1.62), (0.8, -0.5, 0.1), (0, 1, -0.2))


def w4(t):
    d = P.interp(W4K, t)
    d["aL"] = step(t, WS["aL"], [(1, 5, W4_HIT["aL"]), (14, 18, WS["aL"])], 0.3)
    return shake(t - 7 / 30, grounded(d), 1.2, until=0.12) if t > 7 / 30 else grounded(d)


from lib import step  # noqa: E402
W4K = [K(0, WS, "windup"), K(4, W4_LOAD, "snap"), K(7, W4_HIT), K(10, body(W4_HIT, rootP=(0, -0.58, -0.5)), "hold"),
       K(16, body(WS, rootP=(0, -0.36, 0.0))), K(S4["durF"], WS, "hold")]
register("water", 4, w4, S4, note="finisher: a step in behind both palms, the whole body pushing through them")

# ================================================================ EARTH: heavy palm thrusts from a low base
EG = guard(waist=(6, 0, 0), neck=(-6, 0, 0), wL=(-0.5, 0.45, -1.42), wR=(0.5, 0.45, -1.42),
           hL=(0.2, 1, -0.2), hR=(-0.2, 1, -0.2))
E1_LOAD = arm(body(EG, waist=(4, -18, 0)), "R", (1.15, 0.65, -0.9), (1, -0.5, 0.6), (0, 1, 0.1))
E1_HIT = arm(body(EG, waist=(10, 24, 0), neck=(-10, -22, 0)), "R", (0.42, 0.5, -1.62), (0.8, -0.6, 0.2), (0, 1, -0.15))
register("earth", 1, timeline([K(0, EG, "windup"), K(3, E1_LOAD, "snap"), K(5, E1_HIT), K(7, body(E1_HIT, waist=(12, 27, 0)), "hold"),
                               K(S1["durF"], EG, "hold")], post=lambda t, d: shake(t - 5 / 30, d, 1.0, until=0.1) if t > 5 / 30 else d), S1,
         keyed="upper", note="a sumo thrust: the palm driven straight from the shoulder, the chest leaning into it")
E2_LOAD = arm(body(EG, waist=(4, 18, 0)), "L", (-1.15, 0.65, -0.9), (-1, -0.5, 0.6), (0, 1, 0.1))
E2_HIT = arm(body(EG, waist=(10, -24, 0), neck=(-10, 22, 0)), "L", (-0.42, 0.5, -1.62), (-0.8, -0.6, 0.2), (0, 1, -0.15))
register("earth", 2, timeline([K(0, EG, "windup"), K(3, E2_LOAD, "snap"), K(5, E2_HIT), K(7, body(E2_HIT, waist=(12, -27, 0)), "hold"),
                               K(S2["durF"], EG, "hold")], post=lambda t, d: shake(t - 5 / 30, d, 1.0, until=0.1) if t > 5 / 30 else d), S2,
         keyed="upper", note="the other hand: the thrusts alternate like a sumo barrage")
E3_LOAD = arm(body(EG, waist=(-6, -12, 0), neck=(4, 10, 0)), "R", (0.75, 1.25, -1.0), (1, 0.3, 0.4), (0, 1, 0.2))
E3_HIT = arm(body(EG, waist=(18, 16, 0), neck=(-14, -14, 0)), "R", (0.35, -0.05, -1.55), (1, -0.2, 0.2), (0, -0.4, -0.9))
register("earth", 3, timeline([K(0, EG, "windup"), K(3, E3_LOAD, "snap"), K(5, E3_HIT), K(7.5, body(E3_HIT, waist=(20, 18, 0)), "hold"),
                               K(S3["durF"], EG, "hold")], post=lambda t, d: shake(t - 5 / 30, d, 1.4, until=0.12) if t > 5 / 30 else d), S3,
         keyed="upper", note="a hammer fist raised high and dropped like a rock")
ES = square()
E4_LIFT = leg(body(ES, rootP=(0.15, -0.3, 0.05), rootR=(2, 0, -10), waist=(0, 0, 6)), "L", (-1.0, -1.55, -0.1), (-1, 0.4, -0.3), (10, 20, 0))
E4_LIFT = arm(arm(E4_LIFT, "L", (-1.55, 0.25, -0.3), (-1, -1, 0), (0, -1, 0)), "R", (1.55, 0.25, -0.3), (1, -1, 0), (0, -1, 0))
E4_HIT = arm(arm(body(ES, rootP=(0, -0.72, -0.1), rootR=(14, 0, 0), waist=(8, 0, 0), neck=(-12, 0, 0)),
                 "L", (-0.45, 0.3, -1.6), (-0.8, -0.6, 0.1), (0, 1, -0.2)), "R", (0.45, 0.3, -1.6), (0.8, -0.6, 0.1), (0, 1, -0.2))
register("earth", 4, lambda t: (lambda d: shake(t - 7 / 30, d, 2.0, until=0.18) if t > 7 / 30 else d)(grounded(P.interp([
    K(0, ES, "windup"), K(4, E4_LIFT, "hold"), K(6, leg(E4_LIFT, "L", (-1.0, ANKLE_Y + 0.3, -0.05), (-0.8, 0.2, -1), (0, 20, 0)), "snap"),
    K(7, E4_HIT), K(10, body(E4_HIT, rootP=(0, -0.76, -0.12)), "hold"), K(16, body(ES, rootP=(0, -0.6, 0.02))), K(S4["durF"], ES, "hold"),
], t))), S4, note="finisher: a sumo stomp, the lifted knee slammed down as both palms drive forward")

# ================================================================ FIRE: snapping straight lines
FG = guard(waist=(4, -14, 0), neck=(-4, 14, 0))
F1_HIT = arm(arm(body(FG, waist=(7, -30, -2), neck=(-7, 29, 2)), "L", (-0.58, 0.72, -1.63), (-0.75, -0.5, 0.1), (0, 0.1, -1)),
             "R", (0.95, -0.4, -1.05), (0.8, -1, 0.4), (0, 0.5, -0.8))
register("fire", 1, timeline([K(0, FG, "windup"), K(2.5, arm(FG, "L", (-0.36, 0.68, -1.32)), "snap"), K(5, F1_HIT, "hold"),
                              K(6.5, F1_HIT), K(S1["durF"], FG, "hold")]), S1, keyed="upper",
         note="a snapped lead punch, the rear fist pulled back to the hip (hikite)")
F2_LOAD = arm(body(FG, waist=(2, -24, 0)), "R", (1.0, 0.85, -0.95), (1, 0.2, 0.2), (-0.5, 0.4, -0.7))
F2_HIT = arm(body(FG, waist=(8, 40, 0), neck=(-6, -38, 0)), "R", (-0.25, 0.8, -1.4), (0.9, 0.3, -0.8), (-0.9, 0.3, -0.2))
register("fire", 2, timeline([K(0, FG, "windup"), K(3, F2_LOAD, "snap"), K(5, F2_HIT), K(7, body(F2_HIT, waist=(9, 45, 0)), "hold"),
                              K(S2["durF"], FG, "hold")], post=lambda t, d: shake(t - 5 / 30, d, 1.2, until=0.1) if t > 5 / 30 else d), S2,
         keyed="upper", note="a horizontal rear elbow, the torso whipping through it")
F3_LOAD = arm(body(FG, waist=(10, 10, 0)), "L", (-1.0, 0.1, -1.1), (-0.8, -0.6, 0.4), (0.2, 0.6, -0.7))
F3_HIT = arm(body(FG, waist=(-6, -28, 0), neck=(6, 26, 0)), "L", (-0.32, 1.32, -1.38), (-0.9, -0.3, 0.1), (0, 0.95, -0.3))
register("fire", 3, timeline([K(0, FG, "windup"), K(3, F3_LOAD, "snap"), K(5, F3_HIT), K(7, body(F3_HIT, waist=(-7, -31, 0)), "hold"),
                              K(S3["durF"], FG, "hold")]), S3, keyed="upper",
         note="a rising lead uppercut out of a dip")
FS = stance()
F4_CH = arm(arm(body(leg(leg(FS, "R", (0.4, -1.6, -0.5), (1, 0.7, -0.6), (30, 20, 0)), "L", (-0.42, ANKLE_Y, -0.62), (-0.2, 0.1, -1), (0, -40, 0)),
                     rootP=(0, -0.18, -0.05), rootR=(0, 30, 10), waist=(-2, 8, 2), neck=(0, -26, -6)),
                "L", (-0.45, 0.8, -1.4), (-0.5, -1, 0.2), (0.05, 0.75, -0.66)), "R", (1.3, 0.25, -0.8), (1, -0.4, 0.2), (0.2, 0.3, -0.9))
F4_HIT = arm(arm(body(leg(leg(FS, "R", (0.0, -0.95, -1.75), (1, 0.9, 0.3), (60, 75, -10)), "L", (-0.42, ANKLE_Y, -0.62), (-0.3, 0.1, -1), (0, -78, 0)),
                      rootP=(0, -0.12, 0.0), rootR=(-6, 64, 16), waist=(-6, 10, 6), neck=(4, -60, -12)),
                 "L", (-0.6, 0.85, -1.35), (-0.5, -1, 0.3), (0.05, 0.75, -0.66)), "R", (1.45, -0.6, 0.35), (1, -0.4, 0.2), (0.3, -0.8, 0.5))
register("fire", 4, lambda t: (lambda d: shake(t - 7 / 30, d, 1.6, until=0.15) if t > 7 / 30 else d)(grounded(with_(P.interp([
    K(0, FS, "windup"), K(1.5, leg(FS, "R", (0.62, ANKLE_Y + 0.45, 0.45), (0.6, 0.4, -1), (20, -30, 0))),
    K(4, F4_CH, "snap"), K(7, F4_HIT), K(8.5, body(F4_HIT, rootR=(-7, 70, 17)), "hold"), K(10, F4_HIT),
    K(13, body(leg(F4_CH, "R", (0.62, -1.75, -0.3), (1, 0.6, -0.4), (25, 30, 0)), rootR=(2, 34, 8))),
    K(16, leg(FS, "R", (0.62, ANKLE_Y + 0.5, 0.5), (0.6, 0.4, -1), (20, -36, 0)), "hold"), K(18.5, FS, "hold"), K(S4["durF"], FS, "hold"),
], t), aL=V(-0.42, ANKLE_Y, -0.62)))), S4, note="finisher: a Muay Thai round kick, the shin swung through high, the rear arm thrown down")

# ================================================================ AIR: swipes, spins, open hands
AG = guard(waist=(0, -8, 0), neck=(0, 8, 0), wL=(-0.55, 0.55, -1.42), wR=(0.55, 0.45, -1.38), hL=(0.4, 0.8, -0.4), hR=(-0.4, 0.8, -0.4))
A1_LOAD = arm(body(AG, waist=(2, 24, 0)), "L", (-1.45, 0.65, -0.75), (-1, -0.3, 0.3), (-0.5, 0.6, -0.6))
A1_HIT = arm(body(AG, waist=(4, -32, 0), neck=(-4, 30, 0)), "L", (0.1, 0.65, -1.6), (-0.8, -0.4, -0.2), (0.9, 0.1, -0.4))
register("air", 1, timeline([K(0, AG, "windup"), K(3, A1_LOAD, "snap"), K(5, A1_HIT), K(7, body(A1_HIT, waist=(4, -38, 0)), "hold"),
                             K(S1["durF"], AG, "hold")]), S1, keyed="upper",
         note="a wide open-hand swipe from out on the left across the centre")
A2_LOAD = arm(body(AG, waist=(0, -48, 0), neck=(0, 40, 0)), "R", (-0.2, 0.6, -1.5), (0.6, -0.8, -0.4), (-0.9, 0.2, -0.3))
A2_HIT = arm(body(AG, waist=(4, 22, 0), neck=(-4, -20, 0)), "R", (1.35, 0.7, -0.95), (1, -0.4, 0.2), (0.9, 0.2, -0.3))
register("air", 2, timeline([K(0, AG, "windup"), K(3, A2_LOAD, "snap"), K(5, A2_HIT), K(7, body(A2_HIT, waist=(4, 28, 0)), "hold"),
                             K(S2["durF"], AG, "hold")]), S2, keyed="upper",
         note="a spinning backhand: the chest wound right, the back of the hand whipped out")
A3_LOAD = arm(arm(body(AG, waist=(-8, 0, 0)), "L", (-0.7, 1.35, -1.0), (-1, 0.2, 0.2), (0, 1, 0)), "R", (0.7, 1.35, -1.0), (1, 0.2, 0.2), (0, 1, 0))
A3_HIT = arm(arm(body(AG, waist=(8, 0, 0), neck=(-8, 0, 0)), "L", (-0.32, 0.55, -1.62), (-0.8, -0.5, 0.1), (0, 1, -0.2)),
             "R", (0.32, 0.55, -1.62), (0.8, -0.5, 0.1), (0, 1, -0.2))
register("air", 3, timeline([K(0, AG, "windup"), K(3, A3_LOAD, "snap"), K(5, A3_HIT), K(7.5, body(A3_HIT, waist=(9, 0, 0)), "hold"),
                             K(S3["durF"], AG, "hold")]), S3, keyed="upper",
         note="both hands circle up and push out together, a gust from the palms")
AS = stance()


def a4(t):
    """Finisher: a spinning hook kick. The hips turn a full circle on the lead foot; the rear leg swings out
    straight at head height and hooks through the target on the way round."""
    d = P.interp(A4K, t)
    turn = P.curve([(0, 0), (3 / 30, -40), (7 / 30, -250), (9 / 30, -330), (12 / 30, -360, "hold"), (S4["durF"] / 30, -360)], t)
    lift = P.curve([(0, 0), (3 / 30, 0.3), (5 / 30, 1.0), (9 / 30, 1.0), (12 / 30, 0.3), (15 / 30, 0, "hold"), (S4["durF"] / 30, 0)], t)
    d["rootR"] = V(d["rootR"][0], (turn % 360) - (360 if turn % 360 > 180 else 0), d["rootR"][2])
    a = math.radians(turn)
    out = V(0.55 + 1.3 * lift, -2.0 + 0.8 * lift, 0.4 - 0.4 * lift)
    c, s = math.cos(a), math.sin(a)
    d["aR"] = V(out[0] * c + out[2] * s, out[1], -out[0] * s + out[2] * c) if lift > 0.05 else AS["aR"]
    d["aL"] = V(-0.42, ANKLE_Y, -0.62)
    d["ftL"] = V(0, d["rootR"][1], 0)
    return grounded(d)


A4K = [K(0, AS, "windup"), K(5, arm(arm(body(AS, rootP=(0, -0.2, 0.0), waist=(0, 0, 10), neck=(0, 0, -8)), "L", (-1.4, 0.6, -0.6), (-1, -0.5, 0)),
                                   "R", (1.4, 0.6, -0.6), (1, -0.5, 0))),
       K(9, arm(arm(body(AS, rootP=(0, -0.15, 0.0), waist=(-4, 0, 14), neck=(2, 0, -10)), "L", (-1.4, 0.5, -0.7), (-1, -0.5, 0)), "R", (1.3, 0.3, -0.7), (1, -0.5, 0)), "hold"),
       K(15, body(AS, rootP=(0, -0.36, 0.05))), K(S4["durF"], AS, "hold")]
register("air", 4, a4, S4, note="finisher: a spinning hook kick, a full turn on the lead foot")
