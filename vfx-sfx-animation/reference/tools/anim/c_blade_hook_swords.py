"""The hook swords class's skill clips (the blades overhaul, 2026-11-10; docs/BLADES_OVERHAUL.md section 5): Z Hook
Pull and X Chain Spin, each in two takes. The plain take is registered on the Hook Swords, the dramatic take on the
Frost Sickle (StandIns.clipKey hands a class's clip to its other blades by clip tier). A pair: one in each hand.
Until now the class played the Iron Jian's thrust and parry stance.

Surge takes (HY-Motion on our Modal GPU, art/anim/gen.py, guide 1.9, cfg 3.5, 6 takes a prompt) picked by their
numbers (takes.py probe: the hands' reach, the hips' turn) and cut onto the frame data with lib.baked (guide 1.7),
used through their held copies (blade_hold.hold "arm", written by running this file: python3
art/anim/c_blade_hook_swords.py): each wrist is turned so its blade leans 0.7 of the way from the fist's own facing
toward the forearm's line, so a thrown-out arm carries its hook out past the hand instead of across it. Each entry
names its take, its prompt and what the numbers said.
"""
import baked as B
from blade_hold import hold
from c_blade_polearm import marks
from lib import baked, hit_markers, spec

ARM = ("arm", dict(k=0.7))
HELD = {"Gen_BlHookZD1_5": ARM, "Gen_BlHookZD1_3": ARM, "Gen_BlHookX1_6": ARM, "Gen_BlHookXD1_6": ARM}


def held(take):
    return hold(take, HELD[take][0])


# ---------------------------------------------------------------- Z: Hook Pull (a narrow cone; drags the target in 8)
# The hooks catch on the hit (0.30) and the yank starts there (Pull): the server drags the target in on the hit.
# Plain (blade:hook_swords:z:1). Two prompts asked for one arm ("reaches the right arm far out forward at head height,
# then yanks it hard back to the right hip leaning the whole body backward", Gen_BlHookZ1: the arm rose instead of
# reaching; "throws a long right hook punch forward ..., then pulls the fist sharply back", Gen_BlHookZ2: every hook
# crossed behind the head, 0.1 to 0.3 studs off it). The kept take is from the two-armed prompt below (Gen_BlHookZD1,
# take 5), the smaller of its two good takes: both hooks thrust out ahead at waist height (3.2 studs out at 0.20, the
# right outside the body's line), then drawn back and torn apart: the left hand hauls back past the hip (z 0.8 at
# 0.90) as the right pulls out to the side, the hips sinking, held. Cut: a short set, the hooks out on the hit
# (0.30), a beat on the catch, the haul back by 0.58 (2.2x), held; the take stays in its pulled stance.
s = spec("blade:hook_swords:z:1")
A = [(0, 0.0), (0.16, 0.04), (s["hitAt"], 0.20), (0.36, 0.42), (0.58, 0.92), (0.90, 1.25)]
baked("Hook_Z_HookPull", held("Gen_BlHookZD1_5"), 0.90, A, spec_key="blade:hook_swords:z:1",
      markers=marks(s, A, (0.08, 0.22), {"Pull": 0.36}), walk="fold",
      note="both hooks thrust out ahead at waist height, a beat on the catch, then hauled back and torn apart, the "
           "left hand past the hip, the hips sinking")

# Dramatic (blade:frost_sickle:z:1): "A kung fu fighter stands facing forward, throws both arms far out forward at
# head height in a long lunge, then heaves both arms hard back past the hips, leaning the whole body far backward
# into a low wide stance and holding the pose." (Gen_BlHookZD1, take 3; takes 1, 2, 4 and 6 kept one hand at the
# face.) Both hooks cocked up by the ears (0.10 to 0.20), thrown out and down ahead in a lunge as the hips drop 0.4
# (3.2 studs out at 0.30, held on the catch to 0.50), heaved up and back to the chest (0.80), then flung wide apart
# and behind (both hands 2.7 out to the sides and behind the hips at 1.00 to 1.30), the body low, held open. Cut:
# the cock and throw at the take's speed, the hooks out on the hit (0.30), the catch to 0.34, the heave and the
# fling by 0.56 (2.7x: the whole body yanks), the open pose held to 0.80, then closing at 1.5x.
s = spec("blade:frost_sickle:z:1")
A = [(0, 0.03), (s["hitAt"], 0.30), (0.34, 0.42), (0.56, 1.02), (0.80, 1.30), (1.05, 1.62)]
baked("Hook_Z_HookPull_D", held("Gen_BlHookZD1_3"), 1.05, A, spec_key="blade:frost_sickle:z:1",
      markers=marks(s, A, (0.18, 0.31), {"Pull": 0.34}), walk="fold",
      note="dramatic: both hooks cocked by the ears and thrown out ahead in a lunge, a beat on the catch, then "
           "heaved back to the chest and flung wide apart behind the hips, held low and open")

# ---------------------------------------------------------------- X: Chain Spin (round self, hits 0.30, 0.50, 0.70)
def spin_marks(s, windows, extra=None):
    """Hit / Hit2 / Hit3 on the server's three pulses, a Swing window round each."""
    m = hit_markers(s, extra)
    for i, (a, b) in enumerate(windows):
        tag = "" if i == 0 else str(i + 1)
        m["Swing" + tag], m["SwingEnd" + tag] = a, b
        if i:
            m["Hit" + tag] = round(s["hitAt"] + 0.2 * i, 4)      # combat.pulseSpacing
    return m


# Plain (blade:hook_swords:x:1): "A kung fu fighter stands facing forward with both arms stretched out wide to the
# sides, and spins around quickly in place two full turns with the arms held out wide, then stops facing forward."
# (Gen_BlHookX1, take 6: the only one of the six to turn twice, 739 degrees; the others turned once.) Both arms out
# wide (the hands 5 studs apart all through), two full turns to the right on the spot (the first done by 0.53, the
# second by 1.33), the hands at chest height, then it settles facing forward. Cut at 2x: the first turn through the
# first hit (0.30), the second across the second and third (0.50, 0.70), stopped by 0.80, settled by 1.05.
s = spec("blade:hook_swords:x:1")
A = [(0, 0.0), (s["hitAt"], 0.42), (0.50, 0.85), (0.70, 1.25), (0.80, 1.42), (1.05, 1.80)]
baked("Hook_X_ChainSpin", held("Gen_BlHookX1_6"), 1.05, A, spec_key="blade:hook_swords:x:1",
      markers=spin_marks(s, [(0.12, 0.38), (0.40, 0.58), (0.60, 0.78)]),
      note="both arms out wide with a hook in each hand, two fast full turns on the spot, then settling to the front")

# Dramatic (blade:frost_sickle:x:1): "A kung fu fighter stands facing forward, crouches low and coils both arms
# across the body, then spins around fast in place three full turns with both arms flung out wide, and stops in a low
# wide stance with both arms stretched out to the sides, holding the pose." (Gen_BlHookXD1, take 6; take 4 also
# turned three times but upright, 2, 3 and 5 unwound again.) A drop into a crouch (hips -1.95 at 0.10) and two low
# whirling turns (to 0.60), then the third turn leaves the ground: a spinning jump (the hips up 1.4, the feet off
# the floor, 0.70 to 1.20) that lands in a deep wide stance (hips -2.27 at 1.40) with both arms flung out to the
# sides, held low and open (1.40 to 2.30). Cut at 1.8x: the low turns through the first hit (0.30), the jump across
# the second and third (0.50, 0.70), landing by 0.78, the open stance held to 1.05, a slow rise after.
s = spec("blade:frost_sickle:x:1")
A = [(0, 0.0), (s["hitAt"], 0.50), (0.50, 0.90), (0.70, 1.25), (0.78, 1.40), (1.05, 1.80), (1.30, 2.30)]
baked("Hook_X_ChainSpin_D", held("Gen_BlHookXD1_6"), 1.30, A, spec_key="blade:frost_sickle:x:1", kind="air",
      markers=spin_marks(s, [(0.10, 0.38), (0.40, 0.58), (0.60, 0.80)], {"Land": 0.78}),
      note="dramatic: a drop into a crouch and two low whirling turns, a third turn as a spinning jump, landing in "
           "a deep wide stance with both arms and hooks flung out to the sides, held")

# Allowances (merged into clips.ALLOW): filled in from build.py's report, with the reason for each.
ALLOW = {}

if __name__ == "__main__":
    for take, (mode, opt) in HELD.items():
        print(hold(take, mode, True, **opt))
