"""Vital Strike's clips (the styles and ranged overhaul, 2026-11-11; docs/STYLES_RANGED_OVERHAUL.md section 6,
docs/styles/vital_strike.md): the four-hit chain and Z Point Jab, X Nerve Sweep, C Meridian Lock. The style played
the Brawler's clips before; these are its own: straight two-finger and spear-hand strikes from a narrow upright
stance, a low sweeping strike and a held finishing pose. The chain swings (guide 1.6): each strike drives the chest
the way the next one loads (left, right, left, right), and hits 2 and 3 are one take's one-two cut in half.

Surge takes (art/anim/gen.py, guide 1.9: cfg 3.5, n 6; nine prompts, 54 takes) picked by their numbers and sheets and
cut onto the style's existing frame data with lib.baked (guide 1.7): the contact on the spec's hit frame, a slow
kime, the take's own recovery. The frame data does not move. Source times in each note are seconds in the take.

Every right-hand straight Surge made landed behind the head from the camera (guide 1.9), and every left one landed
1.3 to 1.9 studs clear of it. So the Point Jab's right hand is a left jab mirrored (gen.py mirror). The prompt for
both hands thrust out together (Gen_VsC2) came back as six takes standing still.
"""
from lib import baked, hit_markers, spec

# Surge's usual numbers (the head and chest boxes are bigger than the meshes, so a hand by the chin or an arm drawn
# across the chest grazes them; feet pivot as the stance turns under a strike, at up to 3x), plus what each move does
# on purpose.
ALLOW = {
    # the lead hand is drawn up past the head box before it jabs
    "VitalStrike_M1_1": {"arm>head": 0.3, "slide": 0.1},
    # the left arm is thrown back past the head as the right spear hand goes in; the feet turn with the hips (4x)
    "VitalStrike_M1_2": {"arm>head": 0.3, "arm>torso": 0.3, "slide": 0.3},
    # the left arm comes over past the head box on its way down into the low thrust; the hips turn 60 degrees
    "VitalStrike_M1_3": {"arm>head": 0.4, "slide": 0.3},
    # the right hand is drawn back behind the head, then the body drops into the lunge and both feet step
    "VitalStrike_M1_4": {"arm>head": 0.45, "floor": 0.1, "slide": 0.6},
    # the jabbing hand is drawn back beside the head box
    "VitalStrike_Z_PointJab": {"arm>head": 0.3, "slide": 0.1},
    # the arm winds up across the face and the body sinks into a deep crouch, the feet turning under it (2x)
    "VitalStrike_X_NerveSweep": {"arm>head": 0.5, "arm>torso": 0.35, "floor": 0.1, "slide": 0.4},
    # the striking arm passes the head box as the chest turns a quarter turn; the feet pivot with it (2.7x)
    "VitalStrike_C_MeridianLock": {"arm>head": 0.45, "slide": 0.3},
}

KEY = "style:vital_strike:"

# M1 1, the left two-finger jab. "A kung fu fighter stands upright in a narrow stance facing forward and jabs the
# left hand straight ahead at throat height with two fingers extended, a single fast straight strike, holding the arm
# locked out at the target for a moment, keeping the feet planted." (1.3 s). Gen_VsJ_4 of 6: the lead hand is drawn up
# and back beside the head (0.07 to 0.13), then drives straight out to full reach (-1.5, 1.1, -2.4 at 0.33: 1.5 studs
# clear of the head on the left, so the camera behind sees it) as the chest turns 58 degrees right; held to 0.6. Cut:
# the draw and the drive at 1.8x, the contact on the hit frame, held out (the pose the next strike leaves from).
s = spec(KEY + "m1:1")
baked("VitalStrike_M1_1", "Gen_VsJ_4", 0.33,
      [(0, 0.03), (s["hitAt"], 0.33), (s["hitAt"] + 0.1, 0.44), (0.33, 0.50)],
      markers=hit_markers(s), spec_key=KEY + "m1:1", walk="fold",
      note="left two-finger jab: the lead hand is drawn up by the head, then driven straight out wide of it, held")

# M1 2 and 3 are one take's one-two. "A kung fu fighter stands upright in a narrow stance facing forward and thrusts
# the left hand straight ahead and downward at belly height with the fingers held flat together, a single fast
# straight strike, holding the arm out at the target for a moment, keeping the feet planted." (1.3 s). Gen_VsL_5 of
# 6 led with the other hand first: the right spear hand goes in low through the centre (-0.7, 0.2, -2.4 at 0.20) as
# the chest whips 77 degrees left and the left arm is thrown far back behind the body (1.8 studs behind the hips,
# toward the camera), then the whole body unwinds 112 degrees and the left spear hand comes over and drives in low and
# wide (-1.9, 0.2, -2.7 at 0.35: 1.5 studs clear on the left), held to 0.85.
# M1 2, the right spear hand: the take's first 0.2 s, the contact on the hit frame, then held wound up (the left arm
# back behind is the next strike's load).
s = spec(KEY + "m1:2")
baked("VitalStrike_M1_2", "Gen_VsL_5", 0.40,
      [(0, 0.0), (s["hitAt"], 0.195), (s["hitAt"] + 0.1, 0.215), (0.40, 0.235)],
      markers=hit_markers(s), spec_key=KEY + "m1:2", walk="fold",
      note="right spear hand: driven in low through the centre as the chest whips left, the left arm thrown back")
# M1 3, the left spear hand: from the wound pose (0.22), the unwind at the take's own speed, the contact on the hit
# frame, a slow kime, then the take's own hold.
s = spec(KEY + "m1:3")
baked("VitalStrike_M1_3", "Gen_VsL_5", 0.47,
      [(0, 0.215), (s["hitAt"], 0.35), (s["hitAt"] + 0.1, 0.42), (0.47, 0.80)],
      markers=hit_markers(s), spec_key=KEY + "m1:3", walk="fold",
      note="left spear hand: the body unwinds and the left hand comes over and drives in low and wide, held")

# M1 4, the finisher: a lunging right two-finger thrust. "A kung fu fighter stands facing forward, draws the right
# hand back beside the right ear, then steps forward with the left foot into a deep lunge and thrusts the right hand
# straight ahead at head height with two fingers extended, holding the arm locked out at the target for a moment
# with the left hand pulled back to the hip." (1.8 s). Gen_VsF_1 of 6: the left hand reaches out to sight the target
# while the right is drawn up and back behind the head (0.8 studs behind the hips at 0.33) and the chest winds 73
# degrees right; then the body drops 0.6 into a lunge and unwinds 123 degrees in 0.14 s, the right hand driven out
# wide on the right (2.3, 0.8, -2.1 at 0.47: 1.7 studs clear of the head) with the left pulled back to the hip;
# held to 1.2, up by 1.7. It starts at 0.13, the left hand already out and the chest turned 29 degrees right: where
# the third strike leaves the body. Cut: the draw at 1.8x, the lunge at the take's own speed with the contact on the
# hit frame, held low 0.3 s, up at 2.2x.
s = spec(KEY + "m1:4")
baked("VitalStrike_M1_4", "Gen_VsF_1", s["durF"] / 30,
      [(0, 0.13), (0.11, 0.33), (s["hitAt"], 0.48), (s["hitAt"] + 0.1, 0.56), (0.55, 1.22), (s["durF"] / 30, 1.62)],
      markers=hit_markers(s), spec_key=KEY + "m1:4", walk="fold",
      note="finisher: the right hand is drawn back behind the head, then the body drops into a lunge and the "
           "two-finger thrust goes out wide on the right, held low, the left hand pulled back to the hip")

# Z, Point Jab: one right two-finger jab out of a drawn-back hand. Gen_VsJm_2 is Gen_VsJ_2 (the M1 1 prompt, take 2
# of 6) mirrored left to right: a double jab. The cut is its second: the hand is pulled back out wide beside the
# shoulder (2.1, 0.9, -1.1 at 0.47, where the camera behind sees it), then driven out to full reach at shoulder
# height (1.5, 1.2, -2.3 at 0.67: 1.4 studs clear of the head on the right) as the chest turns 44 degrees left, held
# out to 0.8, home by 1.2. Cut: the pull back through the charge (the hand held cocked for a beat), the jab in 0.1 s
# with the contact on the hit frame, held out 0.15 s, home.
s = spec(KEY + "z:1")
baked("VitalStrike_Z_PointJab", "Gen_VsJm_2", s["durF"] / 30,
      [(0, 0.40), (0.19, 0.50), (s["hitAt"], 0.67), (s["hitAt"] + 0.15, 0.78), (s["durF"] / 30, 1.15)],
      markers=hit_markers(s), spec_key=KEY + "z:1", walk="fold",
      note="the right hand is pulled back out wide and held cocked, then jabbed straight out at shoulder height, "
           "held")

# X, Nerve Sweep. "A kung fu fighter stands facing forward, drops into a low crouch and sweeps the right arm low
# across the front from right to left in a wide horizontal knife hand strike at knee height, holding the arm out to
# the left for a moment, keeping the feet planted." (1.8 s). Gen_VsX1_4 of 6 (twelve takes over two prompts; two of
# them spun the body right round): it swept the other way, which reads better from behind: the right arm winds up
# across the body to behind the left shoulder as the chest coils 104 degrees left (0.30), then the body drops into
# a deep crouch (hips down 0.8) and unwinds, the right hand sweeping down and across the whole front a stud above
# the ground, from the left (-1.7 at 0.50) through the centre at full reach (0.1, -2.2, -2.8 at 0.57) out to the
# right (1.1 at 0.80), held low to 0.9, up by 1.6. Cut: the coil at 2.5x, the sweep at the take's own speed passing
# the centre on the hit frame, held low 0.2 s, up at 3x.
s = spec(KEY + "x:1")
baked("VitalStrike_X_NerveSweep", "Gen_VsX1_4", s["durF"] / 30,
      [(0, 0.0), (0.12, 0.30), (s["hitAt"], 0.57), (s["hitAt"] + 0.12, 0.68), (0.60, 0.95),
       (s["durF"] / 30, 1.45)],
      markers=hit_markers(s), spec_key=KEY + "x:1",
      note="the right arm winds up across the body, then the body drops into a deep crouch and the hand sweeps "
           "low across the whole front from left to right, held low")

# C, Meridian Lock. "A kung fu fighter stands upright facing forward, crosses both hands in front of the chest, then
# thrusts the right hand straight ahead at chest height with two fingers extended while pulling the left hand back
# to the hip, and freezes completely still in that pose for a moment, keeping the feet planted." (2.0 s). Gen_VsC1_2
# of 6, the take that commits the whole body: from both hands held up before the chest the body turns a full quarter
# turn (the chest 91 degrees left), the right hand rising to head height and driving out past the left of the head
# (-0.7, 1.8, -2.2 at 1.2) as the left arm is thrown straight back behind (1.6 studs behind the hips, toward the
# camera); then nothing moves to the end of the take. The clip ends in that pose and fades out: the held finish is
# the move. Cut: the hands before the chest through the charge, the turn and thrust in 0.12 s (2.7x) with the
# contact on the hit frame, then held.
s = spec(KEY + "c:1")
baked("VitalStrike_C_MeridianLock", "Gen_VsC1_2", s["durF"] / 30,
      [(0, 0.55), (0.18, 0.80), (s["hitAt"], 1.12), (s["hitAt"] + 0.1, 1.22), (s["durF"] / 30, 1.50)],
      markers=hit_markers(s), spec_key=KEY + "c:1",
      note="both hands before the chest, then the body turns a quarter turn and the right hand drives out at head "
           "height with the left arm thrown straight back, and the pose is held to the end")
