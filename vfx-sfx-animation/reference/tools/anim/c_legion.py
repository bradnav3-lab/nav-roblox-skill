"""The Cinder Legion's and the outlaws' clips (2026-11-11, full build prompt 7): Surge takes (art/anim/gen.py,
guide 1.9), six per prompt, picked by their numbers (takes.py peaks and probe: where each hand is on every frame)
and cut with lib.baked. An attack lands its Hit at the end of its telegraph (config enemies; EnemyController plays
it by attack id); the idles are what a soldier does on a post until someone comes (EB_Act). The other attacks of
these enemies reuse the Phase 2a Surge clips (c_2a_npc.py; EnemyController.ATTACK_CLIPS), retimed to their own
telegraphs. The owner judges them in play.
"""
import json
import os

from lib import baked

HERE = os.path.dirname(os.path.abspath(__file__))


def length(take):
    return json.load(open(os.path.join(HERE, "baked", take + ".json")))["length"]


# Legion_SpearThrust (legion_conscript.spear_thrust, telegraph 0.55 s): "A kung fu fighter stands facing forward
# holding a long spear in both hands, draws it back beside the hip, then thrusts it straight forward at chest
# height, holding it out at the target for a moment, keeping the feet planted." Take 4 of 6: the lead hand reaches
# 3.0 studs forward at 0.80 s and stays out half a second (the longest hold with the chest turning into it, 64).
baked("Legion_SpearThrust", "Gen_LgSpear_4", 1.15,
      [(0, 0.1), (0.55, 0.8), (0.7, 0.9), (1.15, 1.5)],
      markers={"Windup": 0.0, "Hit": 0.55, "End": 1.15},
      note="Surge take Gen_LgSpear_4, the thrust on the telegraph's end")

# Legion_OverheadChop (legion_soldier.overhead_chop, telegraph 0.8 s): "... holding a sword in the right hand,
# raises it high above the head, then chops it straight down in front, holding it low for a moment ...". Take 3 of
# 6: the only one that lifts the blade right over the head first (hand 2.2 studs up from 0.2 to 0.4 s), then cuts
# down to the floor by 0.6 s with the whole chest behind it. The raise is slowed into the wind-up.
baked("Legion_OverheadChop", "Gen_LgChop_3", 1.45,
      [(0, 0.02), (0.5, 0.38), (0.8, 0.6), (0.98, 0.85), (1.45, 1.65)],
      markers={"Windup": 0.0, "Hit": 0.8, "End": 1.45},
      note="Surge take Gen_LgChop_3, the blade held high through the wind-up, the cut on the telegraph's end")

# Legion_BowShot (legion_archer.arrow_shot, telegraph 1.0 s): "A person stands facing forward holding a bow out in
# front with the left hand, pulls the string back to the cheek with the right hand, holds the aim for a moment,
# then lets the arrow go, keeping the feet planted." Every take stands side-on the way an archer does, the bow arm
# straight out to its left, so EnemyController turns the body a quarter turn for this attack (ATTACK_YAW). Take 4
# of 6: the only one that draws (the string hand comes up from the hip to the cheek over the first 0.4 s).
baked("Legion_BowShot", "Gen_LgBow_4", 1.4,
      [(0, 0.0), (0.45, 0.42), (1.0, 1.2), (1.4, 1.9)],
      markers={"Windup": 0.0, "Hit": 1.0, "End": 1.4},
      note="Surge take Gen_LgBow_4, side-on with the bow arm out to the left: drawn, held, loosed on the telegraph's end")

# Legion_Fireball (legion_fire_shaper.fireball, telegraph 0.9 s): "A kung fu fighter stands facing forward, draws
# the right fist back to the hip, then thrusts the open right palm straight forward at chest height, holding the
# arm out at the target for a moment, keeping the feet planted." Take 4 of 6: one clean thrust (the others pump
# two or three times), the palm 2.5 studs out from 0.65 to 1.2 s.
baked("Legion_Fireball", "Gen_LgFireball_4", 1.4,
      [(0, 0.0), (0.9, 0.66), (1.1, 1.2), (1.4, 1.55)],
      markers={"Windup": 0.0, "Hit": 0.9, "End": 1.4},
      note="Surge take Gen_LgFireball_4, the palm out on the telegraph's end")

# Legion_FlameWave (legion_fire_shaper.flame_wave, telegraph 1.1 s): "... raises both hands above the head, then
# sweeps both arms down and pushes both open palms out in front, holding them out for a moment ...". Take 5 of 6:
# both hands over the head from 0.27 to 0.53 s (the longest raise: the tell), then down and out by 0.8 s.
baked("Legion_FlameWave", "Gen_LgFlameWave_5", 1.6,
      [(0, 0.04), (0.75, 0.5), (1.1, 0.8), (1.3, 1.15), (1.6, 1.72)],
      markers={"Windup": 0.0, "Hit": 1.1, "End": 1.6},
      note="Surge take Gen_LgFlameWave_5, hands held high through the wind-up, the push on the telegraph's end")

# Legion_DaggerSlash (legion_scout.dagger_slash, telegraph 0.45 s): "... holding a dagger in each hand, slashes
# across the front with the right hand and then with the left hand quickly ...". Take 2 of 6: the right hand cuts
# across at 0.5 s and comes back through as a stab at 1.0 s (2.8 studs out), the body dropping into it.
baked("Legion_DaggerSlash", "Gen_LgDagger_2", 1.05,
      [(0, 0.12), (0.45, 0.5), (0.85, 1.0), (1.05, 1.3)],
      markers={"Windup": 0.0, "Hit": 0.45, "End": 1.05},
      note="Surge take Gen_LgDagger_2, the first cut on the telegraph's end, the return stab as its follow-through")

# Legion_AlarmCall (legion_scout.alarm_call, telegraph 0.9 s): "A person stands facing forward, lifts a horn to the
# mouth with the right hand, leans back and blows it for a long moment, keeping the feet planted." Take 1 of 6: the
# hand at the mouth the whole time and the furthest lean back (the hand goes a stud back with the head).
baked("Legion_AlarmCall", "Gen_LgHorn_1", 1.6,
      [(0, 0.0), (0.9, 0.9), (1.6, 1.9)],
      markers={"Windup": 0.0, "Hit": 0.9, "End": 1.6},
      note="Surge take Gen_LgHorn_1: a hand to the mouth, leaning back into the call")

# Legion_Alert (played when an enemy first sees a player): "A person standing relaxed is suddenly startled, looks
# sharply forward and drops into a fighting stance with both fists raised, keeping the feet planted." Take 3 of 6:
# the deepest drop (hips 0.3 studs) with both hands coming up in front and no turn of the body. Cut from 0.4 s,
# where the start begins.
baked("Legion_Alert", "Gen_LgAlert_3", 0.7,
      [(0, 0.4), (0.45, 0.93), (0.7, 1.17)],
      markers={"End": 0.7},
      note="Surge take Gen_LgAlert_3: startled into a stance")

# Legion_GuardIdle (EB_Act guard, watch): "A soldier stands guard upright and still, slowly looking to the left
# and then to the right, keeping the feet planted." Take 1 of 6: the cleanest seam (0.23) and the longest loop.
L = length("Gen_LgGuardIdle_1")
baked("Legion_GuardIdle", "Gen_LgGuardIdle_1", L, [(0, 0), (L, L)], priority="Idle", loop=True,
      note="Surge take Gen_LgGuardIdle_1: on guard, looking about")

# Legion_Warm (EB_Act warm): "A person stands holding both open hands out low in front to warm them over a
# campfire, rubbing the hands together now and then, keeping the feet planted." Take 5 of 6: both hands held out
# low and level a stud in front the whole loop, the best seam (0.42).
L = length("Gen_LgWarm_5")
baked("Legion_Warm", "Gen_LgWarm_5", L, [(0, 0), (L, L)], priority="Idle", loop=True,
      note="Surge take Gen_LgWarm_5: hands out over a fire")

# Legion_Drill (EB_Act drill; played again and again with a pause, never as an engine loop: its ends are a stud
# apart): "A kung fu fighter practises with a sword in the right hand, slashing down and then across in front and
# returning to a guard stance, keeping the feet planted." Take 2 of 6: one big cut round and a second across, back
# in its low guard by 2.3 s.
baked("Legion_Drill", "Gen_LgDrill_2", 2.7,
      [(0, 0.0), (2.7, 2.7)],
      markers={"End": 2.7},
      note="Surge take Gen_LgDrill_2: two practice cuts and back to guard")

# Legion_ShieldGuard (the shieldbearer while its guard is up): "A fighter stands facing forward in a low guard
# stance holding a shield up in front of the chest with the left arm and a short sword low in the right hand,
# shifting the weight slightly, keeping the feet planted." Take 5 of 6: the shield arm steady out in front, the
# best seam (0.18).
L = length("Gen_LgShield_5")
baked("Legion_ShieldGuard", "Gen_LgShield_5", L, [(0, 0), (L, L)], priority="Idle", loop=True,
      note="Surge take Gen_LgShield_5: behind the shield")
