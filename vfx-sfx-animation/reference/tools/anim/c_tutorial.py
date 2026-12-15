"""The tutorial's clips (2026-11-11, full build prompt 9; docs/TUTORIAL.md). Surge takes (art/anim/gen.py, guide
1.9), six per prompt, picked by their numbers (how low the hips and the head go, where the hands end, how far the
chest turns, the loop seam) and their contact sheets, cut with lib.baked. They are the cutscenes' (Shared/Cutscenes
tut_*.luau) and the people's of the tutorial (the master sits, the father frets); none is a fighting move, so
there is no frame data to land on, only moments the cutscenes cut on. The owner judges them in play.
"""
import json
import os

from lib import baked

HERE = os.path.dirname(os.path.abspath(__file__))


def length(take):
    return json.load(open(os.path.join(HERE, "baked", take + ".json")))["length"]


# Tut_Sit: "A person sits cross-legged on the floor with a straight back, both hands resting on the knees, breathing
# calmly and staying still." Take 5 of 6: the cleanest seam (0.11), hips 0.3 studs off the floor, the back upright.
# The master on his cushion, the student on the mat, the three on the Cloudhorn's back.
L = length("Gen_TutSit_5")
baked("Tut_Sit", "Gen_TutSit_5", L, [(0, 0), (L, L)], priority="Idle", loop=True, kind="glide",
      note="AI (Surge): sitting cross-legged, hands on the knees")

# Tut_Bound: "A prisoner walks forward slowly with both hands held together behind the back and the head lowered,
# shoulders slumped." Take 6 of 6: the steadiest chest (2 degrees either way) and one of the best seams (0.28).
# Surge kept the hands low in front of the hips rather than behind the back: it reads as wrists tied in front.
L = length("Gen_TutBound_6")
baked("Tut_Bound", "Gen_TutBound_6", L, [(0, 0), (L, L)], priority="Movement", loop=True, kind="glide",
      note="AI (Surge): a prisoner's slumped walk, hands held low, in place")

# Tut_Stumble: "A person is shoved hard from behind, stumbles forward two steps and falls down onto both knees,
# catching themselves with both hands on the ground." Take 5 of 6: the only ones that end on hands and knees (the
# head 1 stud up) are 5 and 6; 5 turns less on the way down. Cut from the shove to the hands landing.
baked("Tut_Stumble", "Gen_TutStumble_5", 1.4, [(0, 0.1), (0.5, 0.95), (1.0, 1.85), (1.4, 2.3)], kind="air",
      markers={"End": 1.4}, note="AI (Surge): shoved, two stumbling steps, down onto hands and knees")

# Tut_Kneel: "A person kneels on both knees on the ground with both hands held behind the back, looking up, staying
# still." Take 1 of 2 (the batch was stopped after two): upright on both knees, the head level, hands down.
L = length("Gen_TutKneel_1")
baked("Tut_Kneel", "Gen_TutKneel_1", L, [(0, 0), (L, L)], priority="Idle", loop=True, kind="glide",
      note="AI (Surge): kneeling upright on both knees")

# Tut_Flee: "A terrified person runs forward fast in a panic with the arms pumping, looking back over the
# shoulder." Take 1 of 6: the fastest (10 studs a second), the arms highest, the smallest seam of the six (still
# loose at 1.5, so the game plays it as a soft loop: Cutscene/Clips.SOFT).
L = length("Gen_TutFlee_1")
baked("Tut_Flee", "Gen_TutFlee_1", L, [(0, 0), (L, L)], priority="Movement", kind="glide", markers={"End": L},
      note="AI (Surge): running in a panic, in place; soft-looped by the game")

# Tut_Land: "A person drops down from a height and lands in a low crouch with one hand on the ground, holds for a
# moment, then stands up tall." Take 4 of 6: the feet touch at 0.27 s, the left hand is planted ahead by 0.40, the
# hips hold 0.9 studs off the ground with the other arm thrown back, and it is the only one that ends facing the way
# it began. Cut from the touch: the fall itself is the cutscene's (a `toss`).
baked("Tut_Land", "Gen_TutLand_4", 1.9, [(0, 0.27), (0.14, 0.52), (0.95, 1.85), (1.5, 2.4), (1.9, 2.7)], kind="air",
      markers={"Land": 0.0, "End": 1.9}, note="AI (Surge): landing out of the sky in a three-point crouch, then rising")

# Tut_Bow: "A person stands facing forward, presses both palms together in front of the chest and bows forward from
# the waist, holds the bow for a moment, then straightens up." Take 5 of 6: the shallowest of six deep bows (the
# head comes down to the hips' height), held from 0.7 to 2.0 s.
baked("Tut_Bow", "Gen_TutBow_5", 2.4, [(0, 0.15), (0.55, 0.75), (1.5, 2.0), (2.1, 2.6), (2.4, 2.9)],
      markers={"End": 2.4}, note="AI (Surge): a bow from the waist, held, and up again")

# Tut_Worry: "A worried man stands wringing his hands in front of his chest, shifting his weight and looking around
# anxiously." Take 3 of 6: the hands stay together at the chest, he looks off to one side and back and ends facing
# forward. Its seam is loose (1.2): a soft loop.
L = length("Gen_TutWorry_3")
baked("Tut_Worry", "Gen_TutWorry_3", L, [(0, 0), (L, L)], priority="Idle", markers={"End": L},
      note="AI (Surge): wringing the hands, looking about; soft-looped by the game")

# Tut_KneelHug: "A person drops down onto one knee and opens both arms wide, then wraps both arms forward in a
# tight hug and holds it." Take 2 of 6: both arms end forward at chest height (the others end with one arm low),
# the chest square.
baked("Tut_KneelHug", "Gen_TutKneelHug_2", 2.2, [(0, 0.1), (0.85, 1.05), (1.4, 1.7), (2.2, 2.9)], kind="air",
      markers={"End": 2.2}, note="AI (Surge): down on one knee, arms opened wide, then closed in a hug")

# Tut_ChildHug: "A person takes two quick steps forward and throws both arms forward at shoulder height to hug
# someone, holding the hug." Take 2 of 6: both hands up and forward the same (1.4 and 1.2 studs up, 1.7 forward),
# the least drift.
baked("Tut_ChildHug", "Gen_TutChildHug_2", 1.5, [(0, 0.25), (0.55, 1.07), (1.5, 2.3)], kind="glide",
      markers={"End": 1.5}, note="AI (Surge): two steps in and both arms thrown up round someone")

# Tut_Caged: "A person sits on the ground hugging the knees to the chest with the head down, rocking slightly."
# Take 6 of 6: the cleanest seam (0.11), the head lowest.
L = length("Gen_TutCaged_6")
baked("Tut_Caged", "Gen_TutCaged_6", L, [(0, 0), (L, L)], priority="Idle", loop=True, kind="glide",
      note="AI (Surge): sitting on the ground hugging the knees, head down")

# Tut_Shove: "A person stands facing forward and shoves someone hard with both hands, pushing straight out from the
# chest, keeping the feet planted." Take 5 of 6: both hands furthest out together (2.6 and 2.5 studs at 0.87 s), the
# chest square (takes 4 and 6 dive after the push). The push lands 0.3 s in.
baked("Tut_Shove", "Gen_TutShove_5", 1.3, [(0, 0.25), (0.3, 0.87), (0.62, 1.12), (1.3, 1.57)],
      markers={"Hit": 0.3, "End": 1.3}, note="AI (Surge): a hard two-handed shove")

# Tut_Offer: "A person stands facing forward and slowly extends the right arm forward with an open palm facing up,
# holding it out in an offering gesture, keeping the feet planted." Take 3 of 6: the hand highest and furthest out
# (all six are quiet: the forearm comes up level and stays).
baked("Tut_Offer", "Gen_TutOffer_3", 2.2, [(0, 0), (2.2, 2.5)], markers={"End": 2.2},
      note="AI (Surge): the right hand held out, palm up")

# Tut_Rise: "A person sitting cross-legged on the floor stands up smoothly to a tall standing position." Take 6 of
# 6: the only one that stands up facing the way it sat (the others end 18 to 50 degrees round).
baked("Tut_Rise", "Gen_TutRise_6", 1.7, [(0, 0.5), (1.2, 1.9), (1.7, 2.5)], kind="air", markers={"End": 1.7},
      note="AI (Surge): up from sitting cross-legged to standing")

# Tut_Blast: "A person is hit by an explosion and thrown backward off their feet, landing flat on the back on the
# ground." Take 4 of 6: off the feet at once, flat on the back by 0.8 s, and it turns least in the air (the others
# spin more than half round).
baked("Tut_Blast", "Gen_TutBlast_4", 1.2, [(0, 0.0), (0.5, 0.8), (1.2, 1.6)], kind="air", markers={"End": 1.2},
      note="AI (Surge): thrown backward off the feet, landing flat")

# Tut_March: "A soldier marches forward in step holding a spear upright in the right hand with a straight back."
# Take 2 of 6: the best seam (0.15), a measured pace (3.3 studs a second).
L = length("Gen_TutMarch_2")
baked("Tut_March", "Gen_TutMarch_2", L, [(0, 0), (L, L)], priority="Movement", loop=True, kind="glide",
      note="AI (Surge): marching in step, in place")
