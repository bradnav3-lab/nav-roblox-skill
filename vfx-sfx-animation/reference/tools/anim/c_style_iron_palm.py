"""Iron Palm's remade clips (the styles and ranged overhaul, 2026-11-12; docs/STYLES_RANGED_OVERHAUL.md section 6,
docs/styles/iron_palm.md). The style's seven Phase 2a clips (c_2a_npc.py) were read again by their numbers
(takes.py peaks and probe) next to the new styles' clips. Three stay where they are: the left palm (M1 1), the
rising left palm (M1 3) and the Rooted Wall (C). Four were weak and are cut again here:

  * M1 2 landed its hit frame on a small dip of the LEFT hand (the same hand as M1 1) and threw its right palm 0.2 s
    after the hit; it is the right palm now, on the frame, so the chain swings left, right, left, right.
  * M1 4, the finisher, moved both hands one stud with the chest turning 6 degrees: nothing to see from behind.
  * Z put the hit frame on the palm being drawn BACK; the push came 0.27 s late and behind the body.
  * X's rake crossed the front after the three hits had landed; it crosses through them now.

Surge takes (art/anim/gen.py, guide 1.9: cfg 3.5, n 6) picked by their numbers and sheets and cut onto the style's
existing frame data with lib.baked (guide 1.7): the contact on the spec's hit frame, a slow kime, the take's own
recovery. The frame data and the markers do not move. Source times in each note are seconds in the take.
"""
from lib import baked, hit_markers, spec

# Surge's usual numbers (the head and chest boxes are bigger than the meshes, so a palm passing the chin or an arm
# folded across the chest grazes them; feet pivot as the stance turns under a strike), plus what each move does on
# purpose.
ALLOW = {
    # the right palm crosses in front of the face as the chest whips 80 degrees; the rear foot draws in under it
    "IronPalm_M1_2": {"arm>head": 0.3, "arm>torso": 0.2, "floor": 0.08, "slide": 0.2},
    # the raised arm passes the head box on its way up and down
    "IronPalm_M1_4": {"arm>head": 0.4, "arm>torso": 0.2, "floor": 0.06, "slide": 0.1},
    # both hands drawn back beside the chest; the body leans far over the front foot
    "IronPalm_Z_IronPush": {"arm>head": 0.3, "arm>torso": 0.3, "floor": 0.08, "slide": 0.15},
    # the raking arm swings round behind the body and across the front (2.7x through the hits)
    "IronPalm_X_TigerRake": {"arm>head": 0.42, "arm>torso": 0.2, "floor": 0.09, "slide": 0.25},
}

KEY = "style:iron_palm:"

# M1 2, the right palm. "A kung fu fighter stands facing forward in a low rooted stance and strikes forward with a
# heavy right open palm at chest height, holding the palm out at the target, keeping the feet planted." (1.3 s, the
# Phase 2a batch.) Gen_IpM2_3 of 6: the weight sinks 0.6 studs (hips -0.95 to -1.55 by 0.33) with the right palm
# loaded low at the right hip, then the chest whips 80 degrees left and the palm drives across and out to 2.5 studs
# in front (-1.4, 0.5, -2.4 at 0.47, lifting to chest height by 0.53) while the left hand is thrown back behind;
# held to 0.6, home by 1.2. Cut: from the sink (0.17) at 2x, the palm at full reach on the hit frame, a slow kime.
s = spec(KEY + "m1:2")
baked("IronPalm_M1_2", "Gen_IpM2_3", 0.52,
      [(0, 0.17), (0.05, 0.27), (s["hitAt"], 0.50), (s["hitAt"] + 0.1, 0.56), (0.52, 0.95)],
      markers=hit_markers(s), spec_key=KEY + "m1:2", walk="fold",
      note="right palm: the weight sinks, the chest whips left and the rear palm drives across and out, held")

# M1 4, the finisher. "A kung fu fighter stands facing forward, raises the right open hand high above the head, then
# slams the right palm down and forward onto the target in front at chest height, holding the arm out for a moment,
# keeping the feet planted." (1.6 s). Gen_IpFb_5 of 6: the right hand lifts to 1.9 studs over the root beside the
# head (0.27 to 0.47) while the left is drawn back by the hip, then swings out round the right side and crashes
# forward and down to 2.5 studs in front (0.5, 0.9, -2.5 at 0.73) as the chest turns 45 degrees; it rebounds up
# and comes home by 1.5. Cut: the lift at 2.5x, a beat held high, the slam on the hit frame, a slow kime, the
# rebound and the walk home at the take's own speed.
s = spec(KEY + "m1:4")
baked("IronPalm_M1_4", "Gen_IpFb_5", 0.853,
      [(0, 0.10), (0.08, 0.30), (0.13, 0.50), (s["hitAt"], 0.72), (s["hitAt"] + 0.1, 0.76), (0.6, 1.1),
       (0.853, 1.5)],
      markers=hit_markers(s), spec_key=KEY + "m1:4", walk="fold",
      note="finisher, right palm: lifted high beside the head, then slammed forward and down, held, rebounding")

# Z, Iron Push. "A kung fu fighter stands facing forward, sinks low and pulls both open hands back beside the chest,
# then shoves both palms straight forward with full force at chest height, arms locked out, holding the pose for a
# moment, keeping the feet planted." (1.6 s). Gen_IpPa_6 of 6: both hands draw back 1.4 studs to beside the ribs as
# the hips sink half a stud (to 0.47), then the legs drive up and both palms shove out to 2.4 studs in front at
# shoulder height, one each side of the head (-1.5 and 1.0 across, 0.67 to 0.73), the whole body leaning in behind
# them; held to 1.3. Cut: the draw and the sink through the wind-up, the shove in the last tenth of a second before
# the hit frame (2.5x), a slow kime, then the take's own long hold (it never stands back up: the clip ends braced
# and fades out).
s = spec(KEY + "z:1")
baked("IronPalm_Z_IronPush", "Gen_IpPa_6", 0.853,
      [(0, 0.0), (0.2, 0.45), (s["hitAt"], 0.70), (s["hitAt"] + 0.1, 0.76), (0.853, 1.55)],
      markers=hit_markers(s), spec_key=KEY + "z:1",
      note="both hands drawn back as the weight sinks, then both palms shoved out with the legs behind them, held")

# X, Tiger Rake (three hits, 0.30, 0.35 and 0.40). The Phase 2a take, cut again: "A kung fu fighter stands facing
# forward and rakes the right hand like a claw across the front three times quickly from right to left, keeping the
# feet planted." (1.6 s). Gen_IpX_2 of 6: the right hand swings back behind the body (1.7 studs behind at 0.33) as
# the chest winds 30 degrees right, comes round wide on the right (3 studs out at 0.47), then rakes across the
# front at 3 studs' reach from the right shoulder to the left hip (0.53 to 0.87) as the chest turns 100 degrees;
# it sweeps back across to the right (to 1.2) and comes home. Cut: the swing behind through the wind-up, the hand
# arriving wide on the right on the hit frame, the rake across the whole front through the three hits (2.7x), a
# short kime at its end, the sweep back.
s = spec(KEY + "x:1")
baked("IronPalm_X_TigerRake", "Gen_IpX_2", 0.853,
      [(0, 0.0), (0.2, 0.42), (s["hitAt"], 0.55), (s["hitAt"] + 0.1, 0.82), (0.5, 0.90), (0.853, 1.45)],
      markers=hit_markers(s), spec_key=KEY + "x:1",
      note="the claw swings round behind, then rakes across the whole front through the three hits and sweeps back")
