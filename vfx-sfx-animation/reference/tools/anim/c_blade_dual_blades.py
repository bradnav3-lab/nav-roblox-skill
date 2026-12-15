"""The dual blades class's skill clips (the blades overhaul, 2026-11-10, docs/BLADES_OVERHAUL.md section 5): Whirling
Pair (Z, an area round the fighter, 3 hits) and Crossing Dash (X, a 16-stud dash, 2 hits). One clip tier, registered
on the Twin Daggers (the class has no Rare blade yet; StandIns.clipKey hands these to any that comes).

Surge takes (art/anim/gen.py, guide 1.9: cfg 3.5, n 6) picked by their numbers, a dagger put in each hand by
blade_grip.grip (the body and arm paths are the model's; both wrists are turned so each blade lies on a keyed line),
then cut onto the frame data with lib.baked. The paired daggers are fast, spinning and low.

After changing a GRIP entry, write the copies again before build.py:  python3 art/anim/c_blade_dual_blades.py
"""
import baked as B
from blade_grip import grip
from lib import baked, hit_markers, spec

GRIP = {}
SPIN = {}

ALLOW = {
    # a two-turn whirl: the arms wrap the chest box as the body winds, the legs cross stepping round
    "Daggers_Z_WhirlingPair": {"arm>head": 0.6, "arm>torso": 0.7, "floor": 0.3, "leg>leg": 0.5},
    # the arms cross over the chest box before the cut
    "Daggers_X_CrossingDash": {"arm>head": 0.6, "arm>torso": 0.7, "leg>leg": 0.3},
}

# Whirling Pair (blade:twin_daggers:z:1, hits round the fighter on 0.30, 0.50 and 0.70). "A person facing forward
# holding a dagger in each hand crouches low with both arms stretched out to the sides and spins around quickly two
# full turns in place with the arms out, then stops in a low stance facing forward." (2.0 s). Gen_BlDualZ1_6 of 6:
# sinks (hips -1.6 at 0.20), then steps round one full turn to the right (0.27 to 1.0), the arms carried round with
# it, and settles in a low stance facing forward (hips -1.5) from 1.1. Every take turned once where the prompt asked
# for two, so blade_grip's spin adds a second turn about the root's upright axis across the take's own (0.27 to
# 0.93): two turns in 0.5 s of the clip. Blades: each carried out level from its own side of the chest (the right a
# little up, the left a little down), so the pair sweeps two rings round the body, then brought up into a guard
# before the chest. Cut: the sink at 1.25x, the whirl from 0.22 to 0.73 (each hit catches a blade coming through the
# front), the settle at 1.3x. Full body always (kind="glide": the feet turn under the whirl by design, and an
# upper-body copy of a spin is nothing).
s = spec("blade:twin_daggers:z:1")
SRC = "Gen_BlDualZ1_6"
GRIP[SRC] = {"Right": [(0.0, "c", (0.5, 0.5, -0.7)), (0.25, "c", (1, 0.15, -0.2), "ease"),
                       (0.95, "c", (1, 0.15, -0.2)), (1.2, "c", (0.45, 0.6, -0.65), "ease")],
             "Left": [(0.0, "c", (-0.5, 0.5, -0.7)), (0.25, "c", (-1, -0.1, 0.2), "ease"),
                      (0.95, "c", (-1, -0.1, 0.2)), (1.2, "c", (-0.45, 0.6, -0.65), "ease")]}
SPIN[SRC] = [(0.0, 0), (0.27, 0), (0.93, -360), (3.0, -360)]
CUT = [(0, 0.0), (0.2, 0.25), (s["hitAt"], 0.375), (0.7, 0.895), (0.8, 1.05), (1.1, 1.45)]
baked("Daggers_Z_WhirlingPair", grip(SRC, GRIP[SRC]), 1.1, CUT, kind="glide", prop="jian",
      spec_key="blade:twin_daggers:z:1",
      markers={**hit_markers(s, {"Hit2": 0.5, "Hit3": 0.7}),
               "Swing": round(B.clip_time(CUT, 0.27), 3), "SwingEnd": round(B.clip_time(CUT, 0.93), 3)},
      note="sinks, then whirls two full turns low with a dagger carried out level on each side, the pair sweeping "
           "two rings round the body, and settles in a low guard")

# Crossing Dash (blade:twin_daggers:x:1, a 16-stud dash from 0.30 to 0.55, 2 hits). "A person facing forward holding
# a dagger in each hand crosses both arms in front of the chest, then dashes forward slashing both arms outward to
# the sides, ending in a low lunge with both arms spread wide and back." (1.6 s). Gen_BlDualX1_2 of 6: both hands
# cross up before the chest (0.20 to 0.37) as the chest turns 32 degrees, then tear apart at once (0.40 to 0.53):
# the right out wide to the right (3.0, 0.3, -0.8), the left out forward and left (-1.6, 0.7, -2.5), the body
# stepping through into a low stance (hips -1.4), held open to 1.0, then back. Blades: crossed in an X over the
# chest, tips up over the opposite shoulders, then each cut out and down through the front to its own side, the two
# paths crossing (the X cut), held out wide. Cut: the cross at 1.65x, the cut with both blades through the front on
# the hit, open 0.05 s later, held 0.27 s, back at 1.2x.
s = spec("blade:twin_daggers:x:1")
SRC = "Gen_BlDualX1_2"
GRIP[SRC] = {"Right": [(0.0, "r", (0.3, 0.8, -0.5)), (0.27, "r", (-0.7, 0.7, -0.2), "ease"),
                       (0.40, "r", (-0.7, 0.7, -0.2)), (0.48, "r", (0.3, 0.2, -0.93)),
                       (0.56, "r", (1, 0.05, 0.25)), (1.0, "r", (1, 0.05, 0.25)), (1.4, "r", (0.3, 0.8, -0.5), "ease")],
             "Left": [(0.0, "r", (-0.3, 0.8, -0.5)), (0.27, "r", (0.7, 0.7, -0.2), "ease"),
                      (0.40, "r", (0.7, 0.7, -0.2)), (0.48, "r", (-0.3, 0.2, -0.93)),
                      (0.56, "r", (-1, 0.05, 0.25)), (1.0, "r", (-1, 0.05, 0.25)),
                      (1.4, "r", (-0.3, 0.8, -0.5), "ease")]}
CUT = [(0, 0.0), (0.2, 0.33), (s["hitAt"], 0.48), (0.35, 0.57), (0.62, 1.0), (0.95, 1.4)]
baked("Daggers_X_CrossingDash", grip(SRC, GRIP[SRC]), 0.95, CUT, kind="air", prop="jian",
      spec_key="blade:twin_daggers:x:1",
      markers={**hit_markers(s, {"DashStart": 0.3, "DashEnd": 0.55}),
               "Swing": round(B.clip_time(CUT, 0.40), 3), "SwingEnd": round(B.clip_time(CUT, 0.57), 3)},
      note="the daggers crossed in an X over the chest, then both cut out and down through the front to their own "
           "sides as the body drives through, held out wide")


if __name__ == "__main__":
    for src, keys in GRIP.items():
        print(src, "->", grip(src, keys, write=True, spin=SPIN.get(src)))
