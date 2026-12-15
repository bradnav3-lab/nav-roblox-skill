"""The polearm class's skill clips (the blades overhaul, 2026-11-10; docs/BLADES_OVERHAUL.md section 5): Z Sweeping
Arc and X Vault Strike, each in two takes. The plain take is registered on the Bamboo Spear (the Glaive borrows it),
the dramatic take on the Lighthouse Halberd (the Storm Pike borrows it): StandIns.clipKey hands a class's clip to its
other blades by clip tier. Until now every polearm played the Iron Jian's thrust and parry stance.

Surge takes (HY-Motion on our Modal GPU, art/anim/gen.py, guide 1.9, cfg 3.5, 6 takes a prompt), picked by the
weapon's numbers (blade_hold.py: where the pole's head is, how fast, how near the shaft passes the body) and cut onto
the frame data with lib.baked (guide 1.7): the hit on the spec's hitAt, a held end pose, the take's own recovery.
The model holds nothing, so each kept take is used through its held copy (blade_hold.hold, written by running this
file: python3 art/anim/c_blade_polearm.py): only the wrists turn, so the 7-stud pole lies along the line of the two
hands (head beyond the right fist, the left hand moved onto the shaft behind it), or, for the overhead slam, along
the raised forearms and laid back over the head. Swing / SwingEnd bracket the stretch where the head runs fastest
(the blade's trail, CombatFX.swingWindows). Each entry names its take, its prompt and what the numbers said.
"""
import baked as B
from blade_hold import hold
from lib import baked, hit_markers, spec

# take -> (mode, options): the held copies this file writes when run
SWEEP = dict(sign=-1, left_at=-1.4, floor="pole")
SLAM = dict(k=0.65, left_at=0.9, floor="pole", back=0.8)
HELD = {
    "Gen_BlPoleZ1_5": ("two", SWEEP), "Gen_BlPoleZD1_4": ("two", SWEEP),
    "Gen_BlPoleX1_2": ("fore", SLAM), "Gen_BlPoleXD1_6": ("fore", SLAM),
}


def held(take):
    return hold(take, HELD[take][0])


def marks(s, anchors, swing, extra=None):
    """The move's markers: Windup, Hit (the spec's), End, and Swing / SwingEnd at the clip times of the source
    stretch `swing` (from s, to s) where the weapon's head runs fastest."""
    m = hit_markers(s, extra)
    m["Swing"] = B.clip_time(anchors, swing[0])
    m["SwingEnd"] = B.clip_time(anchors, swing[1])
    return m


# ---------------------------------------------------------------- Z: Sweeping Arc (a 180 degree cone, 12 studs)
# Plain (blade:bamboo_spear:z:1, hit 0.30): "A kung fu fighter stands facing forward holding a long spear in both
# hands, and swings it in a wide flat horizontal sweep from the right side across the front to the left side at waist
# height, keeping the feet planted." (Gen_BlPoleZ1, take 5; takes 1 and 2 swept under 80 degrees, 3, 4 and 6 at 100 to
# 150 studs/s but stopped in front.) The spear held out to the right, shoulder high (head at x 6.7), coils a little
# further back (0.13), then one flat sweep: the head leaves the right at 0.27, crosses dead ahead at 161 studs/s
# (0.33, 7.1 studs out, a stud above the waist) and stops out to the left (x -6.7 at 0.47) as the chest turns 137
# degrees with it: a clean 180 degree arc in one plane, 7 studs wide, beside the body all the way. Held there (0.47 to
# 0.53), then the take's own sweep back to the guard. Cut at the take's own speed: the head dead ahead on the hit
# (0.30), out left by 0.37, held to 0.50, back to the guard at 1.9x.
s = spec("blade:bamboo_spear:z:1")
A = [(0, 0.0), (s["hitAt"], 0.335), (0.37, 0.47), (0.50, 0.55), (0.90, 1.30)]
baked("Pole_Z_SweepingArc", held("Gen_BlPoleZ1_5"), 0.90, A, spec_key="blade:bamboo_spear:z:1",
      markers=marks(s, A, (0.25, 0.45)), walk="fold",
      note="the spear held out to the right, then one flat sweep across the whole front to the far left as the chest "
           "turns with it, held out left, and swept back to the guard")

# Dramatic (blade:lighthouse_halberd:z:1): "A kung fu fighter stands facing forward holding a long halberd in both
# hands, pulls it far back behind the right shoulder while sinking into a low wide stance, then swings it in a huge
# flat horizontal sweep all the way across the front to the left, and holds the end pose low with the weapon out to
# the left." (Gen_BlPoleZD1, take 4; take 3 kept the halberd at its side through the wind-up, take 6 swung twice, 1,
# 2 and 5 never crossed the front.) The whole body winds up: the chest turns 97 degrees right and the halberd goes
# round behind the back (the head 6.9 studs straight behind at 0.50), then everything is thrown in: the head comes
# round the right side and through the front at 161 studs/s (0.70) as the hips drop 0.7 into a deep wide stance and
# the chest turns 270 degrees through to the left, the head ending low out to the left on the ground (0.80), held
# there with the body wound round (0.80 to 1.30), then unwinding. Cut: the wind-up at 2.5x, the head through the
# front on the hit (0.30), down left by 0.36, the low pose held to 0.66 (drifting, never frozen), the unwind at 1.8x.
s = spec("blade:lighthouse_halberd:z:1")
A = [(0, 0.0), (0.24, 0.60), (s["hitAt"], 0.70), (0.36, 0.80), (0.66, 1.30), (1.05, 2.00)]
baked("Pole_Z_SweepingArc_D", held("Gen_BlPoleZD1_4"), 1.05, A, spec_key="blade:lighthouse_halberd:z:1",
      markers=marks(s, A, (0.57, 0.82)), walk="fold",
      note="dramatic: the halberd wound round behind the back as the chest turns right, then the whole body thrown "
           "into a huge sweep through the front, dropping into a deep wide stance with the head low out to the left, "
           "held")

# ---------------------------------------------------------------- X: Vault Strike (a 14-stud dash, a launcher)
# The server dashes the root from 0.30 to 0.55 (DashStart, DashEnd); the clip leaves the ground on the first and
# lands on the second, and the pole comes down on Land.
# Plain (blade:bamboo_spear:x:1): "A person facing forward holding a long spear plants it on the ground, jumps
# forward and slams the spear down overhead with both hands, landing in a crouch." (Gen_BlPoleX1, take 2; take 5
# jumped highest, 3.6 studs, but like 1, 3, 4 and 6 brought the pole down out to the right side, x 8.) A short dip
# with the spear's point on the ground ahead (0.13), then the jump: the hips rise 2.3 studs (apex 0.63) as the spear
# goes up over the head and lies back (the head 7.5 studs up, behind), and it comes down ahead and to the right as
# the feet land (0.93), the point on the ground by 1.07 in a crouch, held, then up to the guard. Cut: the dip at the
# take's speed, off the ground on the hit (0.30), the flight at 2.4x, landing on DashEnd (0.55), the spear down by
# 0.62 (Land), the crouch held to 0.80, the stand at 1.4x.
s = spec("blade:bamboo_spear:x:1")
A = [(0, 0.0), (s["hitAt"], 0.33), (0.55, 0.93), (0.62, 1.07), (0.80, 1.30), (1.10, 1.73)]
baked("Pole_X_VaultStrike", held("Gen_BlPoleX1_2"), 1.10, A, spec_key="blade:bamboo_spear:x:1", kind="air",
      markers=marks(s, A, (0.88, 1.07), {"DashStart": 0.30, "DashEnd": 0.55, "Land": 0.62}),
      note="a dip with the spear's point on the ground, a jump with the spear raised back over the head, and the "
           "spear brought down ahead on landing in a crouch")

# Dramatic (blade:lighthouse_halberd:x:1): "A person facing forward holding a long halberd in both hands crouches
# low, leaps high into the air raising the halberd far above the head, and slams it down hard to the ground in front
# with both hands, landing in a deep low wide stance and holding it." (Gen_BlPoleXD1, take 6; take 2 leapt as high
# but landed side-on, 1 and 5 spun in the air, 3 and 4 opened with a wild swing.) A deep crouch over the halberd held
# low ahead (to 0.20), then a leap 6 studs up (the hips at 4.4 at 0.70) with the halberd straight up over the head,
# its head 12.7 studs above the ground and tipping back, the knees tucked; the whole body comes down behind it: the
# head whips over at 97 studs/s (1.00) and lands dead ahead, 8 studs out, as the feet hit in a deep stance (hips
# -1.9, 1.10), held low over the halberd (1.10 to 1.40), then the halberd lowers and the body rises. Cut: the crouch
# at the take's speed, off the ground on the hit (0.30), the flight at 2.7x, landing on DashEnd (0.55), the halberd
# down by 0.60 (Land), the low pose held to 0.90, the rise at 1.9x.
s = spec("blade:lighthouse_halberd:x:1")
A = [(0, 0.0), (s["hitAt"], 0.32), (0.55, 1.00), (0.60, 1.10), (0.90, 1.42), (1.25, 2.10)]
baked("Pole_X_VaultStrike_D", held("Gen_BlPoleXD1_6"), 1.25, A, spec_key="blade:lighthouse_halberd:x:1", kind="air",
      markers=marks(s, A, (0.82, 1.10), {"DashStart": 0.30, "DashEnd": 0.55, "Land": 0.60}),
      note="dramatic: a deep crouch, a leap 6 studs up with the halberd straight up over the head and the knees "
           "tucked, then the whole body comes down behind it into a deep stance, the head slammed down dead ahead, "
           "held")

# Allowances (merged into clips.ALLOW): filled in from build.py's report, with the reason for each.
ALLOW = {}

if __name__ == "__main__":
    for take, (mode, opt) in HELD.items():
        print(hold(take, mode, True, **opt))
