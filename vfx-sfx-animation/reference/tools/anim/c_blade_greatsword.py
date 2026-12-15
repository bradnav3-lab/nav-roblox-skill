"""The greatsword class's skill clips (the blades overhaul, 2026-11-10; docs/BLADES_OVERHAUL.md section 5): Z Cleave,
X Ground Rend and the Tidebreaker's signature, C Breaker Tide. The class's only blade is the Legendary Tidebreaker, so
there is one take of each, the dramatic one, registered on it. Until now Cleave played the Iron Jian's thrust, and
Ground Rend and Breaker Tide borrowed power clips (StandIns LINE_CLIPS: Stone's slam, Abyss's sweep); with
blade:tidebreaker:x:1 and :c:1 uploaded, those stand-ins are no longer reached.

Surge takes (HY-Motion on our Modal GPU, art/anim/gen.py, guide 1.9, cfg 3.5, 6 takes a prompt) picked by the blade's
numbers (blade_hold.py) and cut onto the frame data with lib.baked (guide 1.7), used through their held copies
(blade_hold.hold "hilt", written by running this file: python3 art/anim/c_blade_greatsword.py): the right wrist is
turned so the 5.4-stud blade runs on from the left hand through the right fist (the hands are 1.5 to 2 studs apart in
every take: a long two-handed grip), the left hand is moved onto the grip under the right, and the point is kept on
or above the ground. The body drags the blade in all three: a wind-up behind the shoulder or hip, the cut pulling
the chest round 150 to 260 degrees, a low held end. Cleave and Ground Rend end in a pose the take never leaves, so
their recoveries are the take's own motion played back (joined() of c_art_sound.py). Each entry names its take, its
prompt and what the numbers said.
"""
from blade_hold import hold
from c_art_sound import joined
from c_blade_polearm import marks
from lib import baked, spec

HILT = ("hilt", dict(near=0.6, floor="great", left_at=-0.75, clear=0.95))
HELD = {"Gen_BlGreatZ1_5": HILT, "Gen_BlGreatX1_4": HILT, "Gen_BlGreatC1_2": HILT}
# joined take -> [(take, from s, to s)]: written when this file is run, after the held copies
JOIN = {
    # the cut to its held low end (1.25), then back along its own path: up over the shoulder and down to the guard
    "Bl_GreatCleave": [("Gen_BlGreatZ1_5_h", 0.0, 1.25), ("Gen_BlGreatZ1_5_h", 1.25, 0.0)],
    # the raise and the drive into the ground to the held kneel (1.60), then the take's own drop played back: up
    # off the knee with the blade raised, and down to the guard
    "Bl_GreatRend": [("Gen_BlGreatX1_4_h", 0.45, 1.60), ("Gen_BlGreatX1_4_h", 1.30, 0.45)],
}


def held(take):
    return hold(take, HELD[take][0])


# ---------------------------------------------------------------- Z: Cleave (a guard-breaking heavy cut, hit 0.30)
# blade:tidebreaker:z:1: "A kung fu fighter stands facing forward holding a huge heavy sword with both hands, heaves
# it up over the right shoulder, then chops it down hard diagonally across the front to the lower left, the weight
# pulling the body round, keeping the feet planted." (Gen_BlGreatZ1, take 5: the fastest clean cut, 154 studs/s dead
# ahead; take 6 is its twin with a lower wind-up, 1 to 4 cut once to the side or twice.) The blade swings back
# behind the right shoulder as the chest turns 67 degrees right (the point 5.6 studs straight behind at 0.20), is
# hefted up over the shoulder (the point 4.4 up at 0.50), then the cut: down the diagonal through the front (0.60 to
# 0.70, the point passing 6.6 studs out, from above the head to the ground) as the hips drop 0.7 and the weight pulls
# the chest 216 degrees round to the left, the point ending on the ground out to the left (x -6.3 at 0.80), held
# there wound round and low (to 1.25). Cut: the wind-up at 2.2x, the blade through the front on the hit (0.30),
# down by 0.38, the low end held to 0.72, then back up over the shoulder and down to the guard (the cut's own path
# played back) by 1.30.
s = spec("blade:tidebreaker:z:1")
A = [(0, 0.0), (s["hitAt"], 0.665), (0.38, 0.80), (0.72, 1.22), (1.05, 1.90), (1.30, 2.50)]
baked("Great_Z_Cleave", "Bl_GreatCleave", 1.30, A, spec_key="blade:tidebreaker:z:1",
      markers=marks(s, A, (0.55, 0.80)), walk="fold",
      note="the greatsword swung back behind the right shoulder and hefted up, then cut down the diagonal through "
           "the front, the weight pulling the body round to a low held end with the point on the ground out left")

# ---------------------------------------------------------------- X: Ground Rend (a 40-stud line, hit 0.30)
# blade:tidebreaker:x:1 (the line runs 0.30 to 0.97): "A kung fu fighter stands facing forward holding a huge heavy
# sword with both hands, raises it high above the head with the point down, then drives the point straight down into
# the ground in front, dropping to one knee and holding it there." (Gen_BlGreatX1, take 4: the only one that drives
# the blade down dead ahead, x 0; 1, 3 and 6 came down out to the right, 2 and 5 half way.) The blade lifts from the
# right side up over the head (the hands 2.2 up, the point 3.3 up and ahead, 0.70 to 0.90), then the whole body drops
# behind it: the hands drive down to the ground and the hips fall 1.3 onto the right knee (1.00 to 1.20), the blade
# along the ground straight ahead, its point 6 studs out, held there on one knee (the take never rises). No take
# held the blade point-down over the head: it is raised edge-up and driven down flat. Cut: the raise at 2.3x, the
# blade into the ground on the hit (0.30), the kneel held while the line tears away (to 1.00), then up off the knee
# with the blade raised (the drop played back) and down to the guard by 1.55.
s = spec("blade:tidebreaker:x:1")
A = [(0, 0.0), (s["hitAt"], 0.68), (0.42, 0.80), (1.00, 1.25), (1.30, 1.60), (1.55, 2.00)]
baked("Great_X_GroundRend", "Bl_GreatRend", 1.55, A, spec_key="blade:tidebreaker:x:1",
      markers=marks(s, A, (0.50, 0.72), {"Rise": 1.00}),
      note="the greatsword lifted over the head, then driven down into the ground dead ahead as the body drops onto "
           "one knee behind it, held kneeling while the line tears away, then up and back to the guard")

# ---------------------------------------------------------------- C: Breaker Tide (signature: a 45-stud line, 4 hits)
# blade:tidebreaker:c:1 (the wave thrown on 0.30, running to 1.20): "A kung fu fighter stands facing forward holding
# a huge heavy sword with both hands, draws it far back behind the right hip while turning the body to the right,
# then swings it in one huge flat horizontal slash all the way across the front to the left, and holds the
# follow-through with the sword out to the left." (Gen_BlGreatC1, take 2; take 5 is as big but cuts from the
# shoulder, 1, 3, 4 and 6 skipped the draw.) The blade is drawn back low behind the right hip as the chest turns 75
# degrees right (the point 6.2 studs straight behind, on the ground, 0.20 to 0.30), comes round the right side
# (0.40) and through the front in one flat two-handed swing at 135 studs/s (0.50 to 0.60, rising to waist height
# dead ahead, then down) as the chest turns 260 degrees through to the left, ending with the point low out to the
# left (x -6.9 at 0.70) and the body wound right round, held (0.70 to 1.30), then the take's own turn back to the
# guard. Cut: the draw at 1.8x, the blade dead ahead on the hit (0.30), out left by 0.38, the follow-through held
# while the wave runs (to 0.95), back to the guard by 1.53. Plays full body (no walking copy).
s = spec("blade:tidebreaker:c:1")
A = [(0, 0.0), (0.17, 0.28), (s["hitAt"], 0.55), (0.38, 0.70), (0.95, 1.30), (1.53, 2.30)]
baked("Great_C_BreakerTide", held("Gen_BlGreatC1_2"), 1.53, A, spec_key="blade:tidebreaker:c:1", priority="Action2",
      markers=marks(s, A, (0.38, 0.68)),
      note="signature: the greatsword drawn back low behind the right hip, then one huge flat two-handed swing "
           "round the right side and across the whole front, the body wound right round, the follow-through held "
           "low out to the left")

# Allowances (merged into clips.ALLOW): filled in from build.py's report, with the reason for each.
ALLOW = {}

if __name__ == "__main__":
    for take, (mode, opt) in HELD.items():
        print(hold(take, mode, True, **opt))
    for name, parts in JOIN.items():
        print(joined(name, parts, write=True))
