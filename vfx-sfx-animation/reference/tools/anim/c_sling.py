"""Slingshot (bible Section 7: the thrown class): the fork in the left hand held out at eye level (Weapons.luau
welds it to the LeftHand), the right hand draws the pouch back to the cheek and lets go. Upper-body clips, so
the legs keep moving. M1 one shot, Z Rapid Volley (3 shots), X Bouncing Shot (a big draw)."""
from lib import K, arm, body, clip, guard, hit_markers, spec, timeline

# aim: the left arm out straight at eye height, fork up; the right hand at the pouch in front of it
AIM = arm(arm(guard(waist=(2, 22, 0), neck=(-2, -20, 0)),
              "L", (-0.45, 0.85, -1.6), (-0.6, -1, 0.1), (0, 1, -0.15)),
          "R", (0.15, 0.85, -1.35), (0.9, -0.4, 0.2), (-0.3, 0.2, -1))
DRAW = body(arm(AIM, "R", (0.62, 0.92, -0.85), (1, -0.2, 0.5), (-0.6, 0.2, -0.7)), waist=(0, 26, 0), neck=(0, -24, 0))
FULL = body(arm(AIM, "R", (0.95, 0.95, -0.55), (1, -0.2, 0.6), (-0.8, 0.2, -0.5)), waist=(-2, 32, 0), neck=(2, -30, 0))
LOOSE = body(arm(AIM, "R", (0.85, 0.75, -0.9), (1, -0.6, 0.3), (0.3, -0.6, -0.7)), waist=(2, 24, 0))

s = spec("ranged:slingshot:m1:1")
clip("Sling_M1", s["durF"], timeline([
    K(0, AIM, "windup"), K(3, DRAW, "hold"), K(s["hitF"], LOOSE, "snap"), K(8, LOOSE, "hold"), K(s["durF"], AIM, "hold"),
]), keyed="upper", markers=hit_markers(s, {"Release": s["hitF"] / 30}), spec_key="ranged:slingshot:m1:1",
    note="draw to the cheek, let go: the hand springs open past the ear")

s = spec("ranged:slingshot:z:1")
SHOTS = [s["hitF"] + i * 0.12 * 30 for i in range(3)]
keys = [K(0, AIM, "windup"), K(SHOTS[0] - 2, DRAW, "hold")]
for i, f in enumerate(SHOTS):
    keys.append(K(f, LOOSE, "snap"))
    if i < 2:
        keys.append(K(f + 1.8, DRAW, "snap"))
keys += [K(SHOTS[-1] + 3, LOOSE, "hold"), K(s["durF"], AIM, "hold")]
clip("Sling_Z_RapidVolley", s["durF"], timeline(keys), keyed="upper",
     markers=hit_markers(s, {"Shot1": SHOTS[0] / 30, "Shot2": SHOTS[1] / 30, "Shot3": SHOTS[2] / 30}),
     spec_key="ranged:slingshot:z:1", note="three quick short draws and releases")

s = spec("ranged:slingshot:x:1")
clip("Sling_X_BouncingShot", s["durF"], timeline([
    K(0, AIM, "windup"), K(5, FULL, "hold"), K(7, body(FULL, waist=(-3, 35, 0)), "hold"), K(s["hitF"], LOOSE, "snap"),
    K(12, body(LOOSE, waist=(4, 16, 0)), "hold"), K(s["durF"], AIM, "hold"),
]), keyed="upper", markers=hit_markers(s, {"Release": s["hitF"] / 30}), spec_key="ranged:slingshot:x:1",
    note="a long full draw past the ear with the chest turned in, a beat, then let fly")
