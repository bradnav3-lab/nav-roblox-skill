"""The staff class's skill clips (the blades overhaul, 2026-11-10; docs/BLADES_OVERHAUL.md section 5): Z Spinning
Wall and X Pole Launcher, registered on the Bo Staff (the class's only blade: one clip tier). Until now the staff
played the Iron Jian's thrust and parry stance.

Surge takes (HY-Motion on our Modal GPU, art/anim/gen.py, guide 1.9, cfg 3.5, 6 takes a prompt) cut onto the frame
data with lib.baked (guide 1.7), used through their held copies (blade_hold.hold, written by running this file:
python3 art/anim/c_blade_staff.py): the model holds nothing, so only the right wrist is turned to put the 6-stud staff
where the move needs it. Each entry names its take, its prompt and what the numbers said.
"""
from blade_hold import hold
from c_blade_polearm import marks
from lib import baked, spec

# take -> (mode, options): the held copies this file writes when run
HELD = {
    # the staff spun as a wheel across the front: 3.3 turns between source 0.3 and 1.65 (3.5 turns a second as cut)
    "Gen_BlStaffZ1_6": ("spin", dict(spin=[(0, 0.1), (0.3, 0.4), (1.65, 3.65), (1.97, 3.9)], floor="staff",
                                     smooth=1)),
    # the staff along the line of both forearms, a little back over the head when raised
    "Gen_BlStaffX3_3": ("fore", dict(k=0.65, back=0.5, floor="staff", clear=1.8)),
}


def held(take):
    return hold(take, HELD[take][0])


# ---------------------------------------------------------------- Z: Spinning Wall (a 0.8 s guard that stops shots)
# blade:bo_staff:z:1 (the guard up on 0.30, to 1.10): "A kung fu fighter stands facing forward and spins a long staff
# rapidly in front of the body with both hands in fast figure eight circles, keeping the feet planted." (Gen_BlStaffZ1,
# take 6: the hands travel furthest, 40 studs in 2 s, and the shaft never nears the body; a second prompt,
# Gen_BlStaffZ2 "twirls a baton", kept the hands almost still.) Both hands sweep across the front from side to side
# at chest to head height in a figure eight (right hand x 1.2, -1.8, 1.5, -1.5, 0.6 at 0.0, 0.4, 0.8, 1.2, 1.4), the
# chest turning 90 degrees with each pass. No take's hands turn a staff fast enough to read as a wall (the best
# turned it 626 degrees in 2 s), so the wheel itself is added in the held copy: the staff turns in the right fist in
# the upright plane across the front, 3.5 turns a second, while the take's arms carry it through the figure eight.
# Cut at 1.5x: spinning up from the start, at full speed before the guard is up (0.30), through the guard's 0.8 s,
# slowing as the hands come back to the middle. Swing / SwingEnd bracket the guard (the staff's trail);
# GuardStart / GuardEnd are the server's window.
s = spec("blade:bo_staff:z:1")
A = [(0, 0.0), (s["hitAt"], 0.45), (1.10, 1.65), (1.30, 1.93)]
baked("Staff_Z_SpinningWall", held("Gen_BlStaffZ1_6"), 1.30, A, spec_key="blade:bo_staff:z:1",
      markers=marks(s, A, (0.25, 1.65), {"GuardStart": 0.30, "GuardEnd": 1.10}), walk="fold",
      note="the staff spun as a fast wheel across the front while both hands carry it from side to side in a figure "
           "eight, the chest turning with each pass")

# ---------------------------------------------------------------- X: Pole Launcher (a launcher, hit 0.233)
# blade:bo_staff:x:1: "A kung fu fighter stands facing forward holding a long stick low with both hands, and swings
# it steeply upward like a golf swing, finishing with the stick high over the left shoulder, keeping the feet
# planted." (Gen_BlStaffX3, take 3; Gen_BlStaffX1 "swings the end of the staff sharply upward" and Gen_BlStaffX2 "a
# big rising uppercut" both stayed under 25 studs/s.) Both hands low at the right hip with the staff's end on the
# ground ahead (to 0.30), then one blunt rising strike: the end comes up the front at 79 studs/s (0.40 to 0.50, from
# the ground to 8 studs up, 4 to 7 studs out) as the hands drive up past the left of the head, and the staff ends
# held high over the head (0.60 to 1.10), then lowers. Cut: the low set at 1.6x, the end rising through chest
# height on the hit (0.233), the staff high by 0.30, held up to 0.50 (the launch), then lowered at 1.4x.
s = spec("blade:bo_staff:x:1")
A = [(0, 0.10), (s["hitAt"], 0.47), (0.30, 0.60), (0.50, 0.85), (0.85, 1.35)]
baked("Staff_X_PoleLauncher", held("Gen_BlStaffX3_3"), 0.85, A, spec_key="blade:bo_staff:x:1",
      markers=marks(s, A, (0.36, 0.60)), walk="fold",
      note="both hands low at the right hip with the staff's end on the ground ahead, then a blunt rising strike up "
           "the front, the staff ending held high over the head")

# Allowances (merged into clips.ALLOW): filled in from build.py's report, with the reason for each.
ALLOW = {}

if __name__ == "__main__":
    for take, (mode, opt) in HELD.items():
        print(hold(take, mode, True, **opt))
