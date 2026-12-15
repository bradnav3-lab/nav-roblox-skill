"""The straight sword class's skill clips beyond the Iron Jian's plain takes (the blades overhaul, 2026-11-10,
docs/BLADES_OVERHAUL.md section 5): the dramatic takes of Piercing Thrust and Flowing Parry, registered on Frostfang
(StandIns.clipKey hands them to every Rare and better straight sword), and the Moonsteel Blade's signature, Moonrise
Draw. The plain takes are in c_jian.py (registered on the Iron Jian, names kept).

Surge takes (art/anim/gen.py, guide 1.9: cfg 3.5, n 6) picked by their numbers and sheets, the sword put in the hand
by blade_grip.grip (the model holds nothing: its body and arm path are kept, the wrist is turned so the blade lies on
a keyed line; guide 1.5's grip mode), then cut onto the frame data with lib.baked. The straight sword is precise and
linear: a coil, one line, a held point.

After changing a GRIP entry, write the copies again before build.py:  python3 art/anim/c_blade_straight_sword.py
"""
import baked as B
from blade_grip import grip
from lib import baked, hit_markers, spec

REST = (0.05, 1, -0.12)      # the blade upright at the side (Jian_Rest): every clip starts from it
GRIP = {}                    # take -> blade keys: the copies this file writes when run

# Surge's usual numbers (the head and chest boxes are bigger than the blocky meshes; a planted shin's box dips under
# the floor with the heel up; feet skate into a stance played 2x or more), plus the blade's turn through an instant cut.
ALLOW = {
    # the deep crouched coil folds the arms over the chest box and the knees close; the blade whips level in 4 frames
    "Frostfang_Z_PiercingThrust": {"arm>head": 0.6, "arm>torso": 0.6, "leg>leg": 0.4},
    # both arms sweep up past the head box into the circle; the feet spread into the low stance at 2.2x
    "Frostfang_X_FlowingParry": {"arm>head": 0.6, "arm>torso": 0.5, "floor": 0.2, "slide": 0.8},
    # the iaido crouch folds the sword arm across the chest box to the left hip; the draw is one instant flat cut
    "Moonsteel_C_MoonriseDraw": {"arm>head": 0.6, "arm>torso": 0.7, "floor": 0.3, "leg>leg": 0.4, "blade": 130},
}


def swing(marks, cut, a, b, tag=""):
    """Swing/SwingEnd markers (the blade's trail, CombatFX.swingWindows) on the source seconds a to b."""
    marks["Swing" + tag] = round(B.clip_time(cut, a), 3)
    marks["SwingEnd" + tag] = round(B.clip_time(cut, b), 3)
    return marks


# Piercing Thrust, dramatic (blade:frostfang:z:1, a 14-stud lunge from 0.30 to 0.55). "A person facing forward holding
# a sword in the right hand coils far back over the rear leg in a low crouch with the sword drawn back beside the
# head, then explodes forward into a very deep long lunge thrusting the sword straight ahead with the right arm locked
# out and the left arm thrown out behind, holding the low lunge still." (2.0 s). Gen_BlJianZ2_2 of 6: the whole body
# winds 170 degrees round over the rear leg into a deep crouch (hips -1.8 by 0.20, held to 0.47) with the sword hand
# drawn back behind the left hip, then drives out in 0.13 s into a very deep side-on lunge (hips -1.5, the chest
# turned 60 degrees, the left arm thrown back), the sword arm locked out low on the right of the body (3.1, -1.0, -3.2),
# held dead still to 1.5, then up. Blade: raised up and back over the crouch (the charge: it shows above the body
# from behind), whipped level into the thrust, pointing a little in toward the aim line and a little up, held.
# Cut: the coil at 2.3x, a beat in the crouch, the lunge at 2.9x arriving on the hit (the dash starts there), held
# 0.5 s, up at 1.1x.
s = spec("blade:frostfang:z:1")
SRC = "Gen_BlJianZ2_2"
GRIP[SRC] = {"Right": [(0.0, "r", REST), (0.27, "r", (-0.3, 0.85, 0.45), "ease"), (0.50, "r", (-0.3, 0.8, 0.5)),
                       (0.68, "r", (-0.2, 0.2, -1)), (1.5, "r", (-0.2, 0.2, -1)), (1.9, "r", REST, "ease")]}
CUT = [(0, 0.0), (0.12, 0.27), (0.22, 0.47), (s["hitAt"], 0.70), (0.36, 0.75), (0.85, 1.5), (1.25, 1.93)]
baked("Frostfang_Z_PiercingThrust", grip(SRC, GRIP[SRC]), 1.25, CUT, kind="air", prop="jian",
      spec_key="blade:frostfang:z:1",
      markers=swing(hit_markers(s, {"DashStart": 0.3, "DashEnd": 0.55, "HoldEnd": 0.85}), CUT, 0.50, 0.72),
      note="winds right round into a deep crouch with the blade raised behind, then explodes into a very deep "
           "side-on lunge, the blade driven level on the right of the body and held, the left arm thrown back")

# Flowing Parry, dramatic (blade:frostfang:x:1, the counter window 0.30 to 0.70). "A kung fu fighter stands facing
# forward holding a sword in the right hand, sweeps the sword in a big circle over the head and drops into a low wide
# stance with the sword held across in front of the face in a guard, the left hand braced behind it, holding the guard
# still, keeping the feet planted." (2.0 s). Gen_BlJianX2_2 of 6: both arms sweep up over the head (0.13 to 0.33, the
# left hand 2.4 up), come down in front as the body drops into a low wide stance (hips -1.8 by 0.60), the sword hand
# before the chest and the left palm pushed out forward under it, held dead still to the end. Blade: one full circle
# over the head (right, back, left) landing as a diagonal guard across the face, the tip up over the left shoulder
# (in plain view from behind). Cut: the circle and the drop at 2.2x, set on the window's start, held through the
# window and on to 0.75 (1.2x), the guard easing upright to the end. The take never leaves the guard: the clip ends
# in it and fades out.
s = spec("blade:frostfang:x:1")
SRC = "Gen_BlJianX2_2"
GRIP[SRC] = {"Right": [(0.0, "r", REST), (0.13, "r", (0.6, 0.6, -0.5)), (0.27, "r", (0.3, 0.5, 0.8)),
                       (0.40, "r", (-0.7, 0.6, 0.4)), (0.50, "r", (-0.9, 0.3, -0.3)),
                       (0.62, "r", (-0.8, 0.58, -0.15), "ease"), (1.3, "r", (-0.8, 0.58, -0.15)),
                       (1.9, "r", (-0.2, 1, -0.15), "ease")]}
CUT = [(0, 0.0), (s["hitAt"], 0.66), (0.75, 1.2), (1.2, 1.9)]
baked("Frostfang_X_FlowingParry", grip(SRC, GRIP[SRC]), 1.2, CUT, prop="jian", walk="fold",
      spec_key="blade:frostfang:x:1",
      markers=swing(hit_markers(s, {"WindowStart": 0.3, "WindowEnd": 0.7}), CUT, 0.13, 0.62),
      note="the blade swept in a full circle over the head as the body drops into a low wide stance, landing as a "
           "diagonal guard across the face with the left palm pushed out under it, held")

# Moonrise Draw (blade:moonsteel_blade:c:1, the signature: an instant 40-stud line on 0.30, 3 hits). "A swordsman
# stands facing forward, sinks into a low wide stance with the right hand gripping a sword hilt at the left hip, holds
# still, then draws the sword in one very fast horizontal slash across the body from left to right, holding the right
# arm stretched out to the right side for a long moment, then slowly straightens up." (2.6 s). Gen_BlMoonC1_5 of 6:
# the sword arm swings back and the body drops into a deep folded crouch (hips -2.0 at 0.53), the chest turned 107
# degrees with the sword hand down at the left hip (-2.0, -1.6, -1.5), held to 0.80; the draw runs flat across the
# front (the hand 4.5 studs in 0.2 s, at shoulder height from 1.00) and locks out on the right (2.8, 0.3, -1.6) in a
# low stance (hips -1.5), held dead still from 1.13 to 1.90, then the body straightens by 2.3. Blade: carried back
# to the hip and laid back and down behind it (sheathed, the held breath), then one flat cut round from behind the
# left, across the front to the right, 250 degrees in a plane, held out level on the right. Cut: the sink at 3.3x,
# the breath 0.065 s, the draw 5x so the blade is across the front, pointing at the target, on the hit; the lock-out
# 0.06 s later, held 0.8 s (0.9x), then the slow rise. The clip runs on past the spec's 0.66 s like the Arts' (the
# next input takes over). Full body always (kind="glide": no walking copy; the stance is the move).
s = spec("blade:moonsteel_blade:c:1")
SRC = "Gen_BlMoonC1_5"
GRIP[SRC] = {"Right": [(0.0, "r", REST), (0.30, "r", (0.3, 0.6, 0.7)), (0.53, "r", (-0.25, -0.2, 1), "ease"),
                       (0.80, "r", (-0.25, -0.2, 1)), (0.86, "r", (-0.6, -0.1, 0.8)), (0.97, "r", (-1, 0.02, -0.1)),
                       (1.07, "r", (-0.1, 0.05, -1)), (1.13, "r", (0.95, 0.1, -0.3)),
                       (1.18, "r", (1, 0.1, 0.25), "ease"), (1.9, "r", (1, 0.1, 0.25)), (2.3, "r", REST, "ease")]}
CUT = [(0, 0.0), (0.17, 0.56), (0.235, 0.72), (s["hitAt"], 1.07), (0.36, 1.16), (1.15, 1.85), (1.7, 2.4)]
baked("Moonsteel_C_MoonriseDraw", grip(SRC, GRIP[SRC]), 1.7, CUT, kind="glide", prop="jian",
      spec_key="blade:moonsteel_blade:c:1",
      markers=swing(hit_markers(s, {"Set": 0.17, "HoldEnd": 1.15}), CUT, 0.84, 1.17),
      note="signature: sinks into a deep crouch with the blade laid back at the left hip, a held breath, one instant "
           "flat cut across the front on the hit, the blade held out level on the right in a low stance, a slow rise")


if __name__ == "__main__":
    for src, keys in GRIP.items():
        print(src, "->", grip(src, keys, write=True))
