"""The saber class's skill clips (the blades overhaul, 2026-11-10, docs/BLADES_OVERHAUL.md section 5): Crescent Cut
(Z, a 12-stud dash cut) and Rising Arc (X, a launcher), in two clip tiers. The plain takes are registered on the
Rusty Dao (every Common and Uncommon saber plays them through StandIns.clipKey), the dramatic takes on the Coral
Cutlass (Rare and up).

Surge takes (art/anim/gen.py, guide 1.9: cfg 3.5, n 6) picked by their numbers and sheets, the saber put in the hand
by blade_grip.grip (the body and arm path are the model's; the wrist is turned so the blade lies on a keyed line),
then cut onto the frame data with lib.baked. The saber is wide and circular, driven by the hips: every cut is a big
arc with the whole body turning under it.

After changing a GRIP entry, write the copies again before build.py:  python3 art/anim/c_blade_saber.py
"""
import baked as B
from blade_grip import grip
from lib import baked, hit_markers, spec

REST = (0.05, 1, -0.12)
GRIP = {}

# Surge's usual numbers (oversized head and chest boxes, a planted shin's box under the floor with the heel up, feet
# skating into a stance at 2x), plus what each move does on purpose.
ALLOW = {
    # the wind-up wraps the sword arm round the chest box to behind the left shoulder
    "Dao_Z_CrescentCut": {"arm>head": 0.6, "arm>torso": 0.6, "leg>leg": 0.3},
    # a full spin: the arm crosses the chest box winding up and passes the head box coming over
    "Cutlass_Z_CrescentCut": {"arm>head": 0.6, "arm>torso": 0.6, "leg>leg": 0.4},
    # the arm rises past the head box
    "Dao_X_RisingArc": {"arm>head": 0.6, "arm>torso": 0.4, "floor": 0.15, "slide": 0.4},
    # the deep crouch folds the sword arm across the chest box and dips a shin; the spring lifts the heels
    "Cutlass_X_RisingArc": {"arm>head": 0.6, "arm>torso": 0.7, "floor": 0.4, "leg>leg": 0.3, "slide": 0.6},
}


def swing(marks, cut, a, b):
    marks["Swing"] = round(B.clip_time(cut, a), 3)
    marks["SwingEnd"] = round(B.clip_time(cut, b), 3)
    return marks


# Crescent Cut, plain (blade:rusty_dao:z:1, a 12-stud dash from 0.30 to 0.55). "A person facing forward holding a
# curved sword in the right hand winds the sword back over the left shoulder, then steps forward with a wide
# horizontal slash from left to right across the body, ending with the right arm out to the right side." (1.6 s).
# Gen_BlSabZ1_5 of 6: the hips turn 100 degrees and the chest 136 as the sword hand wraps round behind the left side
# (held coiled 0.27 to 0.57, sinking to hips -1.6), then the whole body unwinds 170 degrees in 0.2 s and the hand
# sweeps flat across the front (86 studs/s) to lock out on the right at shoulder height (3.0, 0.9, 0.3), held to 1.0,
# then back to the side. Blade: laid back over the left shoulder in the coil, then one flat crescent, rising a little,
# from the left across the front to the right, 180 degrees, held out on the right. Cut: the coil at 2x and held
# (3x), the cut at 1.6x with the blade pointing at the target on the hit, done 0.045 s later, held 0.25 s, back at 1.1x.
s = spec("blade:rusty_dao:z:1")
SRC = "Gen_BlSabZ1_5"
GRIP[SRC] = {"Right": [(0.0, "r", REST), (0.20, "r", (-0.6, 0.5, 0.6), "ease"), (0.57, "r", (-0.6, 0.5, 0.6)),
                       (0.63, "r", (-1, 0.0, 0.1)), (0.70, "r", (0, 0.12, -1)), (0.78, "r", (1, 0.3, 0.2)),
                       (1.0, "r", (1, 0.3, 0.25)), (1.35, "r", REST, "ease")]}
CUT = [(0, 0.0), (0.1, 0.2), (0.22, 0.57), (s["hitAt"], 0.70), (0.345, 0.79), (0.6, 1.0), (0.95, 1.4)]
baked("Dao_Z_CrescentCut", grip(SRC, GRIP[SRC]), 0.95, CUT, kind="air", prop="jian",
      spec_key="blade:rusty_dao:z:1",
      markers=swing(hit_markers(s, {"DashStart": 0.3, "DashEnd": 0.55}), CUT, 0.61, 0.79),
      note="the body winds round with the blade laid back over the left shoulder, then unwinds into one flat "
           "crescent from the left across the front, the blade held out on the right")

# Crescent Cut, dramatic (blade:coral_cutlass:z:1). "A person facing forward holding a curved sword in the right hand
# turns the hips and winds the sword far back behind the left shoulder in a low crouch, then leaps forward with a
# huge wide horizontal slash from left to right, landing in a low wide stance holding the sword out to the right
# side." (2.0 s). Gen_BlSabZ2_5 of 6, which spins instead: the sword hand sweeps far out behind the left (-3.7 studs)
# as the body sinks (hips -1.8) and turns away 150 degrees, the body rises spinning on round with the hand coming
# over the top (2.0 above the hips at 0.47), and the cut comes down round the right side into the front as the turn
# completes (360 degrees in all), the body dropping into a deep crouch (hips -1.9) with the hand low before it, held
# to 1.1, then up. Blade: trailing out behind the left through the wind-up, up and back over the head at the top of
# the spin, then a 270-degree descending crescent: out to the right, through the front, and on round to the left,
# where it is held out level and low in the crouch. Cut: the wind-up and half the spin at 2x, the top of the spin to
# the hit at 2.4x (the blade through the front on the hit), the rest of the crescent in 0.06 s, the crouch held 0.54 s
# (0.6x), up at 1.6x.
s = spec("blade:coral_cutlass:z:1")
SRC = "Gen_BlSabZ2_5"
GRIP[SRC] = {"Right": [(0.0, "r", REST), (0.13, "r", (-0.8, 0.1, 0.6)), (0.27, "r", (-0.85, 0.1, 0.5)),
                       (0.40, "r", (-0.6, 0.7, 0.3)), (0.47, "r", (-0.2, 0.8, 0.6)), (0.53, "r", (1, 0.4, 0.2)),
                       (0.60, "r", (0.5, -0.1, -0.9)), (0.67, "r", (-0.6, -0.1, -0.8)),
                       (0.74, "r", (-1, 0.15, -0.15), "ease"), (1.1, "r", (-1, 0.15, -0.1)),
                       (1.7, "r", REST, "ease")]}
CUT = [(0, 0.0), (0.14, 0.27), (0.25, 0.50), (s["hitAt"], 0.62), (0.36, 0.75), (0.9, 1.07), (1.3, 1.7)]
baked("Cutlass_Z_CrescentCut", grip(SRC, GRIP[SRC]), 1.3, CUT, kind="air", prop="jian",
      spec_key="blade:coral_cutlass:z:1",
      markers=swing(hit_markers(s, {"DashStart": 0.3, "DashEnd": 0.55, "HoldEnd": 0.9}), CUT, 0.47, 0.75),
      note="a full spin: the blade trails out behind as the body sinks and turns away, comes over the top and "
           "carves a huge descending crescent round the right and through the front, held out low in a deep crouch")

# Rising Arc, plain (blade:rusty_dao:x:1, the launcher on 0.233). "A kung fu fighter stands facing forward holding a
# curved sword in the right hand, drops the sword low beside the right leg, then slashes it straight upward in a big
# rising arc to above the head, holding the sword high for a moment, keeping the feet planted." (1.6 s).
# Gen_BlSabX1_2 of 6: the sword hand swings back behind the right hip (0.27) as the hips turn 25 degrees, then
# drives forward and up the right side to above the head on the right (1.5, 2.2, -0.8 at 0.60: beside the head from
# behind), the chest turning back through 45 degrees, held high to the end, feet planted. Blade: dropped back and
# down behind the hip, then a rising fan up the right side, tilted half toward the camera: low behind, out forward
# and right, up over the head, carried a little on behind. Cut: the drop at 2.5x, the rise at 2x with the blade
# coming up through the target on the hit, over the top 0.06 s later, held high; the take stays there, so the clip
# ends with the blade up and fades out.
s = spec("blade:rusty_dao:x:1")
SRC = "Gen_BlSabX1_2"
GRIP[SRC] = {"Right": [(0.0, "r", REST), (0.27, "r", (0.3, -0.75, 0.6), "ease"), (0.40, "r", (0.45, -0.85, 0.2)),
                       (0.50, "r", (0.75, 0.0, -0.65)), (0.60, "r", (0.1, 1, -0.15)),
                       (0.70, "r", (-0.1, 0.9, 0.45), "ease"), (1.0, "r", (-0.1, 0.9, 0.45)),
                       (1.25, "r", REST, "ease")]}
CUT = [(0, 0.0), (0.12, 0.30), (s["hitAt"], 0.52), (0.29, 0.63), (0.5, 0.9), (0.75, 1.25)]
baked("Dao_X_RisingArc", grip(SRC, GRIP[SRC]), 0.75, CUT, prop="jian", walk="fold",
      spec_key="blade:rusty_dao:x:1", markers=swing(hit_markers(s), CUT, 0.38, 0.64),
      note="the blade dropped back behind the right hip, then driven up the right side in a rising fan to above "
           "the head, held high")

# Rising Arc, dramatic (blade:coral_cutlass:x:1). "A kung fu fighter stands facing forward holding a curved sword in
# the right hand, crouches low with the sword drawn back low behind the right hip, then springs up slashing the sword
# upward in a huge rising arc from the ground to high above the head, the left arm thrown back, holding the sword
# high in the air." (2.0 s). Gen_BlSabX2_4 of 6: a deep crouch (hips -1.9) wound 90 degrees to the right, the sword
# hand down by the floor before the left foot, held to 0.60; then the body springs up 0.8 studs in 0.13 s and the
# hand rips up 4.4 studs to above the head (0.0, 2.4, -0.2), carried on back over it, the left arm thrown down and
# back behind (-1.2, -1.8, 2.6), held like that from 0.80 to 1.30, then down to the side by 1.8. The take opens in
# the crouch, so the clip drops into it through the fade-in. Blade: laid out flat to the left and back in the crouch
# (it shows low on the left from behind), then ripped forward through the target and up over the head, carried over
# to the right and back, held high. Cut: 0.13 s in the crouch, the spring at the take's own speed with the blade
# coming up through the target on the hit, over the top 0.06 s later, held high 0.4 s, down at 1.7x.
s = spec("blade:coral_cutlass:x:1")
SRC = "Gen_BlSabX2_4"
GRIP[SRC] = {"Right": [(0.0, "r", (-0.8, 0.05, 0.6)), (0.60, "r", (-0.8, 0.05, 0.6)),
                       (0.66, "r", (-0.75, -0.05, -0.65)), (0.70, "r", (-0.45, 0.6, -0.65)),
                       (0.74, "r", (0.0, 1, -0.1)), (0.82, "r", (0.35, 0.85, 0.4), "ease"),
                       (1.3, "r", (0.35, 0.85, 0.4)), (1.8, "r", REST, "ease")]}
CUT = [(0, 0.30), (0.13, 0.58), (s["hitAt"], 0.68), (0.29, 0.79), (0.7, 1.25), (1.05, 1.85)]
baked("Cutlass_X_RisingArc", grip(SRC, GRIP[SRC]), 1.05, CUT, prop="jian", walk="fold",
      spec_key="blade:coral_cutlass:x:1", markers=swing(hit_markers(s, {"HoldEnd": 0.7}), CUT, 0.60, 0.80),
      note="a deep wound crouch with the blade laid out low to the left, then the whole body springs up and the "
           "blade rips up through the target to high over the head, the left arm thrown back, held")


if __name__ == "__main__":
    for src, keys in GRIP.items():
        print(src, "->", grip(src, keys, write=True))
