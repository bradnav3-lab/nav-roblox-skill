"""River Fist's clips (the styles and ranged overhaul, 2026-11-12; docs/STYLES_RANGED_OVERHAUL.md section 6,
docs/styles/river_fist.md): the four-hit chain and Z Push Hands, X Redirect Throw, C Current Palm. The style played
the Brawler's clips before; these are its own: open hands moving in circles, the weight going from one foot to the
other, every strike's follow-through the next one's load (the chain swings, guide 1.6).

Surge takes (art/anim/gen.py, guide 1.9: cfg 3.5, n 6) picked by their numbers and sheets and cut onto the style's
existing frame data with lib.baked (guide 1.7): the contact on the spec's hit frame, the take's own follow-through
(a circling palm flows on through its contact, it does not lock out), the take's own recovery. The frame data does
not move. Source times in each note are seconds in the take; positions are studs in the root's space (x right, y up,
-z forward).

Prompts in the slow words of the style ("a tai chi fighter slowly circles both hands") came back as small careful
motions; every clip here was prompted for size (big wide circles, far out, a deep lunge).
"""
from lib import baked, hit_markers, spec

# Surge's usual numbers (the head and chest boxes are bigger than the meshes, so a hand passing the face or an arm
# folded across the chest grazes them; feet pivot as the stance turns under a strike), plus what each move does on
# purpose.
ALLOW = {}

KEY = "style:river_fist:"

# M1 1, the palm across. "A kung fu fighter stands facing forward and swings the left open hand in a big wide circle
# from far out at the left side round and across in front of the face in a palm strike, holding the left palm out in
# front at the target for a moment, keeping the feet planted." (1.4 s). Gen_RfM1_1 of 6: the left hand goes out wide
# and back on the left (-2.2, 1.4, -0.5 at 0.27), then sweeps flat across the whole front, 4 studs from one side to
# the other in a fifth of a second (-1.3, 0.9, -2.4 at 0.40; 0.7, 0.8, -2.5 at 0.47; 1.9, 0.6, -1.2 at 0.53) as the
# chest turns 100 degrees right (-17 to 85), and the right hand is left drawn back behind the right hip (2.4, 0.1,
# 0.5): the next strike's load. Cut: from the hand out wide (0.20), the palm crossing the middle on the hit frame,
# the sweep carrying on round at the take's own speed.
s = spec(KEY + "m1:1")
baked("RiverFist_M1_1", "Gen_RfM1_1", 0.45,
      [(0, 0.20), (0.05, 0.30), (s["hitAt"], 0.44), (s["hitAt"] + 0.1, 0.54), (0.45, 0.72)],
      markers=hit_markers(s), spec_key=KEY + "m1:1", walk="fold",
      note="left palm: out wide on the left, then swept flat across the whole front as the chest turns right")

# M1 2, the rising palm. "A kung fu fighter stands facing forward and swings the right open hand in a big wide circle
# from far behind the right hip up and round to strike with the palm in front at head height, holding the right palm
# out at the target for a moment, keeping the feet planted." (1.4 s). Gen_RfM2_3 of 6: the weight sinks 0.3 and the
# right hand drops low outside the right hip (1.7, -1.3, -1.2 at 0.20), scoops forward and up across the front
# (0.6, -1.1, -2.4 at 0.27; -1.0, 1.2, -2.5 at 0.33) and finishes high over the left shoulder (-1.1, 2.4, -0.7 at
# 0.40) as the chest turns 118 degrees left (20 to -98) and the left hand is thrown back behind the left hip. Cut:
# from the hand dropping (0.12), the palm rising through chest height left of the middle on the hit frame, on up over
# the head.
s = spec(KEY + "m1:2")
baked("RiverFist_M1_2", "Gen_RfM2_3", 0.52,
      [(0, 0.12), (0.06, 0.20), (s["hitAt"], 0.33), (s["hitAt"] + 0.1, 0.42), (0.52, 0.72)],
      markers=hit_markers(s), spec_key=KEY + "m1:2", walk="fold",
      note="right palm: dropped low by the hip, scooped forward and up across the front to over the left shoulder")

# M1 3, the round palm. "A kung fu fighter stands facing forward and sweeps the left arm in a big backhand circle
# from the right hip up and out to the left side at head height, striking with the back of the open left hand,
# holding the arm out for a moment, keeping the feet planted." (1.4 s). Gen_RfM3_3 of 6 (no take made the backhand;
# this one is a wide round palm): the chest winds 69 degrees left with the left hand low behind the left hip (-1.8,
# -0.9, 0.8 at 0.33), then the hand swings out wide of the body (-2.6, 0.6, -0.9 at 0.53) and round to the front at
# chest height on the left (-1.4, 1.0, -2.5 at 0.80: 1.2 studs off the head, so the camera behind sees it) as the
# chest turns 99 degrees right; held to 0.93. Cut: from the wind (0.30) at 2.6x, the palm arriving on the hit frame,
# held.
s = spec(KEY + "m1:3")
baked("RiverFist_M1_3", "Gen_RfM3_3", 0.59,
      [(0, 0.30), (0.05, 0.45), (s["hitAt"], 0.76), (s["hitAt"] + 0.1, 0.84), (0.59, 1.12)],
      markers=hit_markers(s), spec_key=KEY + "m1:3", walk="fold",
      note="left palm: from low behind the hip, swung out wide of the body and round to the front, held")

# M1 4, the finisher: both palms. "A kung fu fighter stands facing forward, draws both open hands far back to the
# right hip, then lunges forward onto the left leg and thrusts both palms straight ahead very hard at chest height
# with both arms fully extended, holding both arms locked out at the target for a moment." (1.6 s). Gen_RfM4b_4 of 6
# (the first prompt, "circles both open hands round ... then pushes both palms", came back as a slow small push with
# no turn): the body winds 120 degrees right with both hands gathered at the right side (chest 88 at 0.47), then the
# hips drop 0.6 into a lunge and both palms drive out 3 studs ahead at waist height (left -1.6, 0.0, -2.6; right
# 0.4, -0.2, -3.1 at 0.60) as the chest whips back 120 degrees; held low to 0.9. Cut: the gather, the palms landing on
# the hit frame, the lunge held, up.
s = spec(KEY + "m1:4")
baked("RiverFist_M1_4", "Gen_RfM4b_4", 0.853,
      [(0, 0.34), (0.1, 0.47), (s["hitAt"], 0.60), (s["hitAt"] + 0.1, 0.66), (0.56, 1.0), (0.853, 1.5)],
      markers=hit_markers(s), spec_key=KEY + "m1:4", walk="fold",
      note="finisher: both hands gathered at the right side, then a lunge and both palms driven through, held low")

# X, Redirect Throw. "A kung fu fighter stands facing forward, catches an incoming punch with both open hands at the
# left side, turns the waist and swings both arms round in a big circle to throw the opponent away to the front
# right, holding both arms out at the end, keeping the feet planted." (2.0 s). Gen_RfX_5 of 6 (four of the six spun
# the whole body a full turn): the stance sinks 0.3 and both hands reach far out to the left (the left -3.1, -0.4,
# -0.9 at 0.27: the catch), swing through the front rising (-1.1, 0.5, -2.7 at 0.47; -0.4, 1.3, -2.5 at 0.53), on up
# over the head (1.4, 2.3, -0.7 at 0.67) and down behind on the right (2.7, 0.7, 0.7 at 0.80) as the body turns 147
# degrees right, then unwinds. Cut: the reach and catch through the wind-up, the hands coming up through the front on
# the hit frame, the circle carried on over the head, the unwind at 1.6x.
s = spec(KEY + "x:1")
baked("RiverFist_X_RedirectThrow", "Gen_RfX_5", 0.95,
      [(0, 0.05), (0.17, 0.27), (s["hitAt"], 0.50), (s["hitAt"] + 0.1, 0.62), (0.6, 0.90), (0.95, 1.45)],
      markers=hit_markers(s), spec_key=KEY + "x:1",
      note="both hands catch far out on the left, swing up through the front and over the head as the body turns")
