"""The hand-thrown weapons' clips (the styles and ranged overhaul, 2026-11-11; docs/STYLES_RANGED_OVERHAUL.md section
6, docs/ranged/thrown.md): one regular throw per weapon, each its own motion, and the class's Z and X thrown by hand.

  ranged:throwing_knives:m1:1   an overhand flick: the hand cocked back by the hip, snapped out over the shoulder
  ranged:boomerang:m1:1         a sidearm sling: the arm wound far back behind the head, slung round wide and flat
  ranged:chakram:m1:1           a backhand: the hand drawn across the body to the right hip, swept out across the front
  ranged:throwing_knives:z:1    Rapid Volley: three flicks of the same arm, in, out and in (Shot1, Shot2, Shot3)
  ranged:throwing_knives:x:1    Bouncing Shot: a deep wound crouch and a low skimming hurl across the front

The Z and X are registered on the Throwing Knives; the Boomerang and the Chakram play them through StandIns.clipKey
(a hand-thrown weapon borrows from another before the Slingshot). The Slingshot keeps its own three clips
(c_sling.py, hand-keyed: a slingshot is drawn, not thrown).

Every weapon of the class is welded to the LEFT hand (Combat/Weapons.show), so every throw is the left arm's. Surge
takes (art/anim/gen.py, guide 1.9: cfg 3.5, n 6) picked by their numbers (takes.py peaks, probe) and their sheets,
cut onto the existing frame data with lib.baked: the release on the spec's hitAt, the volley's later shots 0.12 s
apart (combat.shotSpacing), the markers the sound recipes time on (Release; Shot1 to Shot3) written the way
c_sling.py writes them. Full-body clips: to_rbxmx writes each an upper-body copy (<Clip>_U) for a walking thrower.
"""
from lib import baked, hit_markers, spec

# Surge's usual numbers (the head and chest boxes are bigger than the meshes; feet settle into a stance), plus what
# each throw does on purpose.
ALLOW = {
    # the hand is cocked back past the oversized head box and snaps out over the shoulder
    "Knife_M1": {"arm>head": 0.6, "arm>torso": 0.4, "slide": 0.3},
    # the arm winds up behind the head
    "Boomerang_M1": {"arm>head": 0.6, "arm>torso": 0.4, "slide": 0.3},
    # the arm is drawn across the chest box to the right side
    "Chakram_M1": {"arm>head": 0.6, "arm>torso": 0.5, "slide": 0.3},
    "Knife_Z_RapidVolley": {"arm>head": 0.6, "arm>torso": 0.4, "slide": 0.3},
    # a deep crouch that turns the whole body through the throw: the feet pivot and the back shin dips
    "Knife_X_BouncingShot": {"arm>head": 0.6, "arm>torso": 0.5, "floor": 0.4, "leg>leg": 0.3, "slide": 0.9},
}

# The knives' regular throw (hit on 0.167, 0.45 s). "A kung fu fighter stands facing forward, raises the left hand up
# beside the left ear and throws a knife straight ahead with a single fast overhand throw of the left arm, holding
# the left arm out at the target for a moment, keeping the feet planted." (1.5 s). Gen_ThKnife_5 of 6: the only take
# whose throwing hand lands clear of the head from behind (1.2 studs to its left; the others 0.2 to 0.9). The chest
# coils 44 degrees away as the hand drops back beside the hip (0.30), then turns 80 degrees through the throw and the
# hand snaps up and out over the left shoulder to (-1.3, 1.5, -2.4) by 0.50, held there to 0.7. Cut: the coil at
# 1.7x, the throw at 2.2x with the hand passing the shoulder on the release, the arm held out 0.1 s, back at 2x.
s = spec("ranged:throwing_knives:m1:1")
baked("Knife_M1", "Gen_ThKnife_5", 0.45,
      [(0, 0.15), (0.09, 0.30), (s["hitAt"], 0.47), (0.2, 0.53), (0.32, 0.66), (0.45, 0.95)],
      walk="fold", spec_key="ranged:throwing_knives:m1:1", markers=hit_markers(s, {"Release": s["hitAt"]}),
      note="an overhand flick: the hand cocked back by the hip as the chest coils, snapped out over the left "
           "shoulder, the arm held out at the target")

# The boomerang's regular throw. "A kung fu fighter stands facing forward, draws the left arm far out to the left
# side at shoulder height and throws a boomerang forward with a wide flat sidearm throw of the left arm, holding the
# left arm out at the target for a moment, keeping the feet planted." (1.6 s). Gen_ThBoom_1 of 6: the widest of the
# six (the hand ends 1.6 studs left of the head). The chest winds 73 degrees away and the hand goes up and back
# behind the head (-1.1, 1.8, 0.9 at 0.30), swings out wide to the left (0.40) and round flat at shoulder height to
# (-1.4, 1.5, -2.3) by 0.60, the chest coming through 110 degrees, then carries on down and out to the left (0.8).
# Cut: from the wind-up already under way, the sling at 2.3x with the hand coming past the shoulder on the release,
# the follow-through out to the left at 1.5x, back at 2.5x.
s = spec("ranged:boomerang:m1:1")
baked("Boomerang_M1", "Gen_ThBoom_1", 0.45,
      [(0, 0.2), (0.07, 0.30), (s["hitAt"], 0.52), (0.2, 0.60), (0.33, 0.80), (0.45, 1.1)],
      walk="fold", spec_key="ranged:boomerang:m1:1", markers=hit_markers(s, {"Release": s["hitAt"]}),
      note="a sidearm sling: the arm wound up behind the head, slung round wide and flat at shoulder height, "
           "carried on out to the left")

# The chakram's regular throw. "A kung fu fighter stands facing forward, brings the left hand across the chest to the
# right shoulder, then throws a disc forward with a backhand throw, the left arm sweeping out across the body,
# holding the left arm out at the target for a moment, keeping the feet planted." (1.6 s). Gen_ThChak_4 of 6: the one
# take that really draws the hand across first (to the right side, (1.3, 0.7, -1.0) at 0.60, the chest turned 50
# degrees with it) and then sweeps it flat across the front (through (-0.7, 1.2, -2.5) at 0.90) and on out to the
# left ((-2.1, 0.4, -1.8) at 1.10), 1.2 studs clear of the head. Cut: from the hand already crossing (the fade-in
# carries it there), the draw held a beat, the sweep at 2.4x with the hand before the body on the release, out to the
# left 0.04 s later and held, back at 2x.
s = spec("ranged:chakram:m1:1")
baked("Chakram_M1", "Gen_ThChak_4", 0.45,
      [(0, 0.5), (0.05, 0.62), (s["hitAt"], 0.90), (0.21, 1.02), (0.32, 1.14), (0.45, 1.42)],
      walk="fold", spec_key="ranged:chakram:m1:1", markers=hit_markers(s, {"Release": s["hitAt"]}),
      note="a backhand: the hand drawn across the body to the right side, swept flat across the front and out "
           "to the left")

# Rapid Volley (Z: shots on 0.30, 0.42 and 0.54; 0.873 s). "A kung fu fighter stands facing forward and quickly
# throws three knives straight ahead with three fast overhand throws of the left arm, keeping the feet planted."
# (2.0 s). Gen_ThVolleyB_1 of 6: the only take with three separate throws of the one arm close together (0.63, 0.87,
# 1.03; the alternating-hands prompt gave one or two slow pushes). The hand drops back by the hip as the body sinks
# (0.33), flicks in and up across the front (0.53 to 0.67), back out to the left (0.80 to 0.93) and in again, low
# (1.07): a fan of three, the chest turned 40 degrees into it. The take then throws the arm up over the head; the
# clip stops before that, holding the third throw's reach. Cut: the wind-up at 1.6x, the three flicks at 1.5x to 2.2x
# with each one's reach on its shot, then held.
s = spec("ranged:throwing_knives:z:1")
SHOT = [s["hitAt"], s["hitAt"] + 0.12, s["hitAt"] + 0.24]
baked("Knife_Z_RapidVolley", "Gen_ThVolleyB_1", s["duration"],
      [(0, 0.12), (0.2, 0.45), (SHOT[0], 0.60), (SHOT[1], 0.87), (SHOT[2], 1.05), (0.64, 1.12),
       (s["duration"], 1.16)],
      walk="fold", spec_key="ranged:throwing_knives:z:1",
      markers=hit_markers(s, {"Shot1": SHOT[0], "Shot2": SHOT[1], "Shot3": SHOT[2]}),
      note="three flicks of the left arm, in, out and in: a fan of three, the last reach held")

# Bouncing Shot (X: the release on 0.30; 0.733 s). "A kung fu fighter stands facing forward, winds the left arm far
# back behind the body while sinking low, then hurls a knife forward with a huge powerful throw of the left arm, the
# whole body driving into it, holding the left arm out at the target for a moment, keeping the feet planted."
# (1.8 s). Gen_ThBounce_3 of 6: the body drops into a deep crouch (hips -1.6) wound 103 degrees away with the hand
# far back behind it (-0.8, 0.9, 2.2 at 0.27), then unwinds 230 degrees in 0.2 s and the hand skims low across the
# front, a stud above the knee ((-0.9, -1.0, -3.5) at 0.43: the furthest reach of any take, 1.6 studs clear of the
# head) and on round to the right, held there in the crouch to 0.87 before rising. A throw at the ground: what a
# shot thrown to skip needs. Cut: the wind-up at 1.6x, the hurl at the take's own speed with the hand at full reach
# on the release, the crouch held 0.16 s, up at 2.5x.
s = spec("ranged:throwing_knives:x:1")
baked("Knife_X_BouncingShot", "Gen_ThBounce_3", s["duration"],
      [(0, 0.0), (0.2, 0.32), (s["hitAt"], 0.44), (0.34, 0.53), (0.5, 0.75), (s["duration"], 1.33)],
      walk="fold", spec_key="ranged:throwing_knives:x:1", markers=hit_markers(s, {"Release": s["hitAt"]}),
      note="a deep wound crouch, then the whole body unwinds and the hand skims low across the front: a throw "
           "at the ground, held in the crouch")
