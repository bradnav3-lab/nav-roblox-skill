"""Ember Fist's clips (the styles and ranged overhaul, 2026-11-11; docs/STYLES_RANGED_OVERHAUL.md section 6,
docs/styles/ember_fist.md): the four-hit chain and Z Jab Flurry, X Burning Knee, C Elbow Burst. The style played the
Brawler's clips before; these are its own: short fast punches, an elbow and a knee, thrown off a turning chest
(the chain swings: each strike drives the chest the way the next one loads, guide 1.6).

Surge takes (art/anim/gen.py, guide 1.9: cfg 3.5, n 6) picked by their numbers and sheets and cut onto the style's
existing frame data with lib.baked (guide 1.7): the contact on the spec's hit frame, a slow kime, the take's own
recovery. The frame data does not move. Source times in each note are seconds in the take.

Prompts that asked for "a boxing guard" came back tight and small (fists that never left the chin); the jab, the
cross and the flurry were prompted again without it.
"""
from lib import baked, hit_markers, spec

# Surge's usual numbers (the head and chest boxes are bigger than the meshes, so a fist by the chin or an elbow
# folded across the chest grazes them; feet pivot as the stance turns under a strike, at up to 3x), plus what each
# move does on purpose.
ALLOW = {
    "EmberFist_M1_1": {},
    "EmberFist_M1_2": {},
    "EmberFist_M1_3": {},
    "EmberFist_M1_4": {},
    "EmberFist_Z_JabFlurry": {},
    "EmberFist_X_BurningKnee": {},
    "EmberFist_C_ElbowBurst": {},
}

KEY = "style:ember_fist:"

# M1 1, the jab. "A kung fu fighter stands facing forward and throws a single fast left straight punch straight
# ahead at head height, holding the arm locked out at the target for a moment, keeping the feet planted." (1.3 s).
# Gen_EfJ_3 of 6: the chest winds 60 degrees left with the left fist drawn back behind the hip (0.27), then whips 91
# degrees round and the fist drives out wide of the head on the left (-2.5, 1.0, -2.0 at 0.57: 2.0 studs off the
# head, so the camera behind sees it), held to 0.63, home by 1.0. Cut: from the wind (0.17), the swing at 2.5x, the
# contact on the hit frame, a slow kime, back at 1.5x.
s = spec(KEY + "m1:1")
baked("EmberFist_M1_1", "Gen_EfJ_3", 0.45,
      [(0, 0.17), (0.05, 0.28), (s["hitAt"], 0.57), (s["hitAt"] + 0.1, 0.63), (0.45, 0.90)],
      markers=hit_markers(s), spec_key=KEY + "m1:1", walk="fold",
      note="left jab: the chest winds left, then whips round and the lead fist drives out wide of the head, held")

# M1 2, the cross. "A kung fu fighter stands facing forward and throws a single fast right straight punch straight
# ahead at chest height, holding the arm locked out at the target for a moment, keeping the feet planted." (1.3 s).
# Gen_EfK_1 of 6: from the chest turned 14 degrees right (where the jab leaves it) the right fist drops to the hip
# and drives up across to head height on the left (-1.4, 1.6, -2.0 at 0.47) as the chest whips 104 degrees left
# (to -90 at 0.57), the left fist thrown back behind; held to 0.60, home by 1.1. Every right straight Surge made
# crossed the centre (guide 1.9); this one has the biggest turn, which is what reads from behind. Cut: from the
# load (0.22) at 1.6x, the contact on the hit frame, the chest carrying on round through the kime.
s = spec(KEY + "m1:2")
baked("EmberFist_M1_2", "Gen_EfK_1", 0.52,
      [(0, 0.22), (0.05, 0.31), (s["hitAt"], 0.48), (s["hitAt"] + 0.1, 0.57), (0.52, 0.93)],
      markers=hit_markers(s), spec_key=KEY + "m1:2", walk="fold",
      note="right cross: the rear fist drives up and across as the chest whips a quarter turn left, held")

# M1 3, the elbow. "A kung fu fighter stands facing forward in a boxing guard and swings the left elbow horizontally
# across in front of the face in a short sharp elbow strike, holding the elbow out in front for a moment, keeping
# the feet planted." (1.5 s). Gen_EfM3_1 of 6: the left arm drops back at the left side as the chest winds 36
# degrees left (0.33), then the folded arm comes up and across at head height, the elbow sweeping from the left
# shoulder to the centre (-0.4, 1.4, -1.6 at 0.60) as the chest whips 96 degrees right; held to 0.73, home by 1.2.
# Cut: from the wind (0.30) at 1.8x, the elbow across the front on the hit frame, a slow kime.
s = spec(KEY + "m1:3")
baked("EmberFist_M1_3", "Gen_EfM3_1", 0.59,
      [(0, 0.30), (0.05, 0.41), (s["hitAt"], 0.60), (s["hitAt"] + 0.1, 0.67), (0.59, 1.13)],
      markers=hit_markers(s), spec_key=KEY + "m1:3", walk="fold",
      note="left elbow: the folded arm swings up and across at head height as the chest whips right, held")

# M1 4, the finisher: the knee. "A kung fu fighter stands facing forward in a boxing guard, pulls both arms down
# hard past the right hip while driving the right knee up very high to chest height, rising onto the toes of the
# left foot, holding the knee up for a moment, then sets the foot back down." (1.8 s). Gen_EfXb_4 of 6: the chest
# winds 40 degrees left (0.27), then the hips turn 110 degrees and the right knee rips up and across the body
# (the shin 3 studs up in 0.13 s, 38 studs/s) to hip height at 0.50, the standing leg rising 0.3; held up to
# 0.70, set down by 1.5. Cut: the wind at 1.8x, the knee coming up through the target on the hit frame, held, down.
s = spec(KEY + "m1:4")
baked("EmberFist_M1_4", "Gen_EfXb_4", 0.853,
      [(0, 0.12), (0.09, 0.28), (s["hitAt"], 0.50), (s["hitAt"] + 0.1, 0.60), (0.56, 0.93), (0.853, 1.55)],
      markers=hit_markers(s), spec_key=KEY + "m1:4", walk="fold",
      note="finisher, right knee: the hips turn hard and the knee rips up and across the body, held, set down")

# Z, Jab Flurry (six hits from 0.30 to 0.40). "A kung fu fighter stands facing forward and punches straight ahead
# very fast again and again with alternating fists, left, right, left, right, left, right, keeping the feet planted."
# (2.0 s). Gen_EfZ2_1 of 6: five clean alternating straights, each fist drawn back past the hip as the other goes
# out and the chest swinging 100 degrees between them: left 0.22, right 0.55, left 0.85, right 1.13, left 1.42 (the
# lefts land 1.5 studs left of the head, the rights in front of the chest). Cut: a beat in the guard while the
# fists kindle, the first jab landing on the hit frame, then a jab every 0.085 s (3.5x: a blur of fists, which is
# the move); the server's six hits land through the first two.
s = spec(KEY + "z:1")
baked("EmberFist_Z_JabFlurry", "Gen_EfZ2_1", 0.95,
      [(0, 0.0), (0.2, 0.05), (s["hitAt"], 0.22), (0.385, 0.55), (0.47, 0.85), (0.555, 1.13), (0.64, 1.42),
       (0.95, 1.80)],
      markers=hit_markers(s), spec_key=KEY + "z:1",
      note="a beat in the guard, then five alternating straights in a third of a second, the chest swinging")

# X, Burning Knee. "A person facing forward crouches a little, then jumps up driving the right knee high into the
# target in front in a flying knee strike with both arms pulled down, and lands on both feet." (1.8 s). Gen_EfX_5
# of 6, the only real leap: a crouch (hips down 0.3 by 0.27), then the body springs 1.5 studs into the air with the
# hips turning 100 degrees and the right knee driven up 4 studs to chest height (0.40 to 0.53), hangs to 0.67,
# lands at 0.9 and stands by 1.3. Cut: the crouch through the kindle, the knee rising through the target on the
# hit frame (the body still climbing), the hang held, the landing at the take's own speed.
s = spec(KEY + "x:1")
baked("EmberFist_X_BurningKnee", "Gen_EfX_5", 0.95,
      [(0, 0.05), (0.15, 0.27), (s["hitAt"], 0.49), (s["hitAt"] + 0.1, 0.66), (0.62, 1.0), (0.95, 1.45)],
      markers=hit_markers(s), spec_key=KEY + "x:1",
      note="a crouch, then a leaping right knee driven up through the target, a hang in the air, the landing")

# C, Elbow Burst (two hits, 0.30 and 0.40). "A kung fu fighter stands facing forward in a boxing guard, swings the
# right elbow horizontally across in front of the face, then immediately swings the left elbow upward under the chin
# of the target in front, holding the left elbow up high for a moment, keeping the feet planted." (1.8 s).
# Gen_EfC_4 of 6: the right elbow cuts across from the right shoulder to the left (0.50 to 0.63) as the chest whips
# 75 degrees left and the left arm is thrown back behind; then the whole body unwinds 115 degrees the other way and
# the left elbow comes round and up into the front (0.83 to 0.97), held to 1.1. (The second elbow came back level,
# not rising; the take with both elbows landing is this one.) Cut: a beat sinking into the stance, the first elbow
# on the hit frame, the unwind and second elbow in the tenth of a second the frame data gives it (3.5x), held.
s = spec(KEY + "c:1")
baked("EmberFist_C_ElbowBurst", "Gen_EfC_4", 0.9,
      [(0, 0.36), (0.19, 0.48), (s["hitAt"], 0.60), (s["hitAt"] + 0.1, 0.95), (0.52, 1.04), (0.9, 1.47)],
      markers=hit_markers(s, {"Hit2": round(s["hitAt"] + 0.1, 4)}), spec_key=KEY + "c:1",
      note="the right elbow cuts across, the body unwinds and the left elbow comes round into the front, held")
