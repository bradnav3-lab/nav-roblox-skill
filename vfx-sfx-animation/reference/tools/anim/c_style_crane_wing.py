"""Crane Wing's remade clips (the styles and ranged overhaul, 2026-11-12; docs/STYLES_RANGED_OVERHAUL.md section 6,
docs/styles/crane_wing.md). The style's seven clips are Phase 2a Surge takes (c_2a_npc.py). Three stay as they are
(M1 1, M1 3 and Z Crane Kick: each kick arrives on its hit frame). Four were weak and are cut again here, onto the
same frame data and markers:

  * M1 2 and M1 4 had the contact anchored AFTER the kick: the roundhouse was already on its way back on the hit
    frame, and the finisher's spin kick had swept through a tenth of a second before it (the leg hung still on the
    hit). Both are the same takes, cut so the foot is sweeping through at full reach on the hit frame.
  * X Flying Kick pulled its leg back through the dash (the contact was the take's end of the kick). The same take,
    cut so the kick snaps out on the hit frame and is held out for the whole flight.
  * C Feather Hop was one still pose (no hop, no kick). A new take: a real hop with both arms spread like wings, a
    left kick in the air, a light landing and a right snap kick out of it.

Surge takes (art/anim/gen.py, guide 1.9: cfg 3.5, n 6), cut with lib.baked (guide 1.7). Source times in each note
are seconds in the take; positions are studs in the root's space (x right, y up, -z forward). A batch made for
M1 3 (Gen_CwM3b, a high left crescent kick) is not used: every take's foot finished behind the leaning head.
"""
from lib import baked, hit_markers, spec

# Surge's usual numbers (the head and chest boxes are bigger than the meshes; feet pivot as the stance turns under a
# kick), plus what each move does on purpose.
ALLOW = {
    # the standing foot pivots a stud as the hips turn the roundhouse through; the guard hand passes the face
    "CraneWing_M1_2": {"arm>head": 0.3, "arm>torso": 0.15, "floor": 0.08, "slide": 1.1},
    # a jump: the arms wrap the chest through the spin
    "CraneWing_M1_4": {"arm>head": 0.4, "arm>torso": 0.1},
    # a leap: the step back before it, the feet off the floor through the flight, the knees passing
    "CraneWing_X_FlyingKick": {"arm>head": 0.25, "arm>torso": 0.2, "floor": 0.7, "leg>leg": 0.12, "slide": 0.7},
    # a hop: the crouch presses the feet under the floor (nothing is planted in an air take), the knees pass
    "CraneWing_C_FeatherHop": {"arm>head": 0.2, "arm>torso": 0.15, "floor": 0.7, "leg>leg": 0.2, "slide": 0.6},
}

KEY = "style:crane_wing:"

# M1 2, the roundhouse. "A fighter stands facing forward and throws a fast right roundhouse kick at chest height,
# then sets the foot back down." Gen_CwM2_6 of 6: the right foot lifts behind (1.6, -2.6, 0.4 at 0.17), whips round
# through the right side (1.4, -1.9, -0.5 at 0.20; 0.8, -1.3, -1.7 at 0.23) and across the front (-0.3, -0.4, -2.6
# at 0.27) to chest height out on the left (-1.5, 0.6, -2.4 at 0.33), held to 0.40, as the chest turns 80 degrees.
# Cut: the lift, the foot sweeping through its last stud on the hit frame, held out on the left, set down.
s = spec(KEY + "m1:2")
baked("CraneWing_M1_2", "Gen_CwM2_6", 0.52,
      [(0, 0.03), (0.06, 0.17), (s["hitAt"], 0.32), (s["hitAt"] + 0.1, 0.40), (0.52, 0.83)],
      markers=hit_markers(s), spec_key=KEY + "m1:2", walk="fold",
      note="right roundhouse: round through the right side and across the front to chest height on the left")

# M1 4, the finisher. "A fighter stands facing forward jumps and throws a spinning right kick in the air, then lands
# facing forward." Gen_CwM4_1 of 6: the right foot is drawn back and up behind (0.7, -2.2, 1.6 at 0.13), whips out
# round the right side (1.7, -0.4, -0.8 at 0.23) and across the front above chest height (0.9, 0.6, -2.2 at 0.27;
# -0.3, 0.9, -2.5 at 0.30) to the left (-0.8, 0.8, -2.4 at 0.33) with the body off the ground, hangs out in front to
# 0.63 and comes down by 1.10. Cut: the draw back, the foot crossing the middle at full speed on the hit frame, the
# hang, the landing.
s = spec(KEY + "m1:4")
baked("CraneWing_M1_4", "Gen_CwM4_1", 0.853,
      [(0, 0.05), (0.1, 0.17), (s["hitAt"], 0.31), (s["hitAt"] + 0.1, 0.40), (0.6, 0.80), (0.853, 1.30)],
      markers=hit_markers(s), spec_key=KEY + "m1:4", walk="fold", kind="air",
      note="finisher: a jumping spin kick, the right foot whipped round the right side and across above the chest")

# X, Flying Kick (an 18-stud dash from the hit frame, 0.30, to 0.55). "A person facing forward takes one quick step
# and leaps forward into a flying kick with the right leg extended, then lands." Gen_CwX2_3 of 6: a step back and a
# crouch (to 0.20), the leap (0.23 to 0.43), the right foot snapped out high in front (0.5, 1.4, -2.5 at 0.50; 0.1,
# 1.7, -2.3 at 0.53) and held out to 0.67 with the left arm thrown back, then down (0.77) and the landing (1.0 on).
# Cut: the step and leap through the wind-up, the kick snapping out on the hit frame, held out for the whole dash,
# down and landed after it.
s = spec(KEY + "x:1")
baked("CraneWing_X_FlyingKick", "Gen_CwX2_3", 1.003,
      [(0, 0.0), (s["hitAt"], 0.50), (s["hitAt"] + 0.25, 0.66), (0.75, 0.95), (1.003, 1.467)],
      markers=hit_markers(s), spec_key=KEY + "x:1",
      note="a step and a leap, the right foot snapped out high on the hit frame and held out through the flight")

# C, Feather Hop (a 14-stud dash through the air from the hit frame, 0.30, to 0.55). "A person facing forward jumps
# into the air with both arms spread wide like wings and kicks forward twice in mid-air, first with the left foot
# and then with the right foot, then lands softly." (2.0 s, --air). Gen_CwC3_2 of 6 (the only take with two kicks;
# no take threw both in the air): both arms spread 2.8 studs out to the sides the whole way; a crouch (the hips
# down 0.65 at 0.20), the hop (the hips 0.85 over standing at 0.50) with the left foot kicked out in front at hip
# height in the air (-0.1, -0.2, -2.7 at 0.47), the landing (0.87), and a right snap kick out of it (0.5, -1.0, -1.9
# at 1.10), then the arms settle. Cut: the crouch through the wind-up, the feet leaving the ground on the hit frame,
# the left kick at its top a third of the way through the dash, the landing as the dash ends, the right kick 0.13
# after it, held, settled.
s = spec(KEY + "c:1")
baked("CraneWing_C_FeatherHop", "Gen_CwC3_2", 1.003,
      [(0, 0.08), (s["hitAt"], 0.34), (s["hitAt"] + 0.09, 0.46), (s["hitAt"] + 0.25, 0.86), (0.68, 1.10),
       (0.78, 1.20), (1.003, 1.62)],
      markers=hit_markers(s, {"Kick1": s["hitAt"] + 0.09, "Land": s["hitAt"] + 0.25, "Kick2": 0.68}),
      spec_key=KEY + "c:1", kind="air",
      note="arms spread like wings: a crouch, a hop with a left kick in the air, a light landing, a right snap kick")
