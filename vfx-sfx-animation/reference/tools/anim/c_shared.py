"""The shared base set every fighter uses (bible Section 16, Production budget): block, block hit, parry, guard
break, reactions from four directions, stagger, launch and tumble, knockdown, get-up, four dashes, Sky Step,
Flash Step, glide and death. Timed to the server's numbers (config/economy.json: m1Hitstun 0.5 s, skill
hitstun 0.6 s, guard break 1.2 s, dash 0.2 s). Reactions are Action3 so they beat casts; death is Action4."""
import math

from lib import K, V, ANKLE_Y, arm, body, clip, grounded, leg, shake, stance, step, timeline, with_, breath
from c_powers import GLIDE, jolts, posts
import pose as P

ST = stance()

# ================================================================ block (upper body: the legs keep walking)
BLOCK = arm(arm(P.pose(waist=V(4, -8, 0), neck=V(6, 8, 0)),
                "L", (-0.5, 1.0, -1.45), (-0.4, -1, 0.1), (0.1, 1, -0.1)), "R", (0.5, 1.05, -1.42), (0.4, -1, 0.1), (-0.1, 1, -0.1))
clip("Block", 40, lambda t: breath(t, BLOCK, 0.8, 40 / 30), loop=True, keyed="upper",
     note="both forearms raised in a tight shield in front of the face, chin tucked; a slow breath behind it")
BLOCK_JOLT = arm(arm(body(BLOCK, waist=(-6, -10, 0), neck=(-4, 10, 0)), "L", (-0.52, 1.08, -1.3)), "R", (0.52, 1.12, -1.28))
clip("BlockHit", 9, timeline([K(0, BLOCK), K(2, BLOCK_JOLT, "hold"), K(9, BLOCK, "hold")], post=jolts((1.5, 1.2, 0.12))),
     keyed="upper", priority="Action3", markers={"Hit": 1.5 / 30, "End": 9 / 30},
     note="a hit on the guard: the shield is driven back toward the face and the chest rocks, then settles")
PARRY_OUT = arm(arm(body(BLOCK, waist=(2, 22, 0), neck=(-2, -18, 0)), "L", (-1.55, 1.1, -0.95), (-0.6, -1, 0.3), (-0.6, 0.8, -0.1)),
                "R", (0.6, 0.55, -1.45), (0.6, -1, 0.2), (0, 0.6, -0.8))
clip("Parry", 12, timeline([K(0, BLOCK), K(2.5, PARRY_OUT, "snap"), K(5, PARRY_OUT, "hold"), K(12, BLOCK, "hold")], post=jolts((2.5, 0.8, 0.08))),
     keyed="upper", priority="Action3", markers={"Hit": 2.5 / 30, "End": 12 / 30},
     note="the lead forearm sweeps the attack out wide and the chest turns with it, the other hand ready low")

# ================================================================ reactions (full body)


def react(name, peak, note):
    """A hit reaction: a 2-frame snap into the impact pose, held a beat, a loose recovery to the stance by 15
    (m1 hitstun is 0.5 s)."""
    keys = [K(0, ST), K(2, peak, "hold"), K(5, body(peak, rootP=tuple(peak["rootP"] * 0.9))), K(15, ST, "hold")]
    clip(name, 15, timeline(keys, post=jolts((1, 1.4, 0.12))), priority="Action3", markers={"Hit": 1 / 30, "End": 15 / 30}, note=note)


ARMS_LOOSE = {"wL": V(-1.0, 0.25, -1.1), "wR": V(1.0, 0.2, -1.05), "hL": V(0.2, -0.3, -0.9), "hR": V(-0.2, -0.3, -0.9)}
react("HitFront", with_(ST, rootP=V(0, -0.42, 0.28), rootR=V(-6, -16, 0), waist=V(-14, 4, 0), neck=V(-20, 12, 0), **ARMS_LOOSE),
      "struck from the front: chest and head snap back, the weight rocks onto the heels, the guard drops open")
react("HitBack", with_(ST, rootP=V(0, -0.45, -0.26), rootR=V(12, -16, 0), waist=V(16, 4, 0), neck=V(16, 12, 0),
                       wL=V(-1.55, 0.2, 0.5), wR=V(1.55, 0.15, 0.5), hL=V(0, -0.5, 0.8), hR=V(0, -0.5, 0.8)),
      "struck from behind: the body lurches forward, head thrown down, arms flung back")
react("HitLeft", with_(ST, rootP=V(0.25, -0.4, 0.05), rootR=V(2, -26, -8), waist=V(2, -22, -12), neck=V(-6, -10, -14), **ARMS_LOOSE),
      "struck from the left: the chest twists away to the right and tilts, the head whips with it")
react("HitRight", with_(ST, rootP=V(-0.25, -0.4, 0.05), rootR=V(2, -4, 8), waist=V(2, 18, 12), neck=V(-6, 28, 14), **ARMS_LOOSE),
      "struck from the right: the chest twists away to the left and tilts, the head whips with it")

STAG = with_(ST, rootP=V(0, -0.5, 0.12), rootR=V(4, -10, 0), waist=V(10, 0, 0), neck=V(14, 6, 0),
             wL=V(-1.2, -0.3, -0.75), wR=V(1.25, -0.35, -0.7), hL=V(0, -1, -0.3), hR=V(0, -1, -0.3), pL=V(-1, -0.4, 0.4), pR=V(1, -0.4, 0.4))


def stagger(t):
    """Dazed: knees soft, arms hanging, the head lolling in a slow figure eight, the body swaying over the feet."""
    a = 2 * math.pi * t / (40 / 30)
    d = with_(STAG)
    d["rootP"] = d["rootP"] + V(0.12 * math.sin(a), 0.04 * math.sin(2 * a), 0)
    d["rootR"] = d["rootR"] + V(2 * math.sin(2 * a), 0, -5 * math.sin(a))
    d["waist"] = d["waist"] + V(3 * math.sin(2 * a + 0.5), 4 * math.sin(a), 3 * math.sin(a + 0.4))
    d["neck"] = d["neck"] + V(5 * math.sin(2 * a + 1.0), 8 * math.sin(a + 0.8), 6 * math.sin(a + 1.2))
    d["wL"] = d["wL"] + V(0.06 * math.sin(a + 1.5), 0, 0.1 * math.sin(a + 1.5))
    d["wR"] = d["wR"] + V(0.06 * math.sin(a + 1.8), 0, 0.1 * math.sin(a + 1.8))
    return grounded(d)


clip("Stagger", 40, stagger, loop=True, priority="Action3", note="stunned or guard broken: the dazed sway, held as long as the stun")

GB_OPEN = with_(ST, rootP=V(0, -0.3, 0.32), rootR=V(-10, -16, 0), waist=V(-16, 0, 0), neck=V(-22, 0, 0),
                wL=V(-1.6, 1.55, -0.6), wR=V(1.6, 1.6, -0.55), hL=V(-0.3, 1, 0.2), hR=V(0.3, 1, 0.2), pL=V(-1, -0.3, 0.3), pR=V(1, -0.3, 0.3))
GB_BACK = with_(GB_OPEN, aR=V(0.62, ANKLE_Y, 1.05), rootP=V(0, -0.46, 0.55), rootR=V(-4, -16, 0))
clip("GuardBreak", 24, lambda t: grounded(posts(jolts((1, 2.2, 0.18)))(t, with_(P.interp(
    [K(0, BLOCK_FULL := with_(ST, **{k: BLOCK[k] for k in ("wL", "wR", "hL", "hR", "pL", "pR")})), K(2.5, GB_OPEN, "hold"),
     K(9, GB_BACK), K(24, STAG, "hold")], t), aR=step(t, ST["aR"], [(4, 10, (0.62, ANKLE_Y, 1.05))], 0.2)))),
     priority="Action3", markers={"Hit": 1 / 30, "End": 24 / 30},
     note="the guard is smashed open: both arms thrown up and apart, head back, a stumbling step back into the daze (Stagger follows)")

# ================================================================ launch, tumble, knockdown, get-up
LAUNCH_UP = with_(P.pose(), rootP=V(0, 0.1, 0.1), rootR=V(-24, 0, 0), waist=V(-14, 0, 0), neck=V(-22, 0, 0),
                  aL=V(-0.55, -2.55, -0.6), kL=V(-0.2, 0.3, -1), ftL=V(30, 0, 0), aR=V(0.55, -2.75, -0.3), kR=V(0.2, 0.3, -1), ftR=V(35, 0, 0),
                  wL=V(-1.75, 1.6, -0.3), wR=V(1.75, 1.55, -0.2), hL=V(-0.2, 1, 0.3), hR=V(0.2, 1, 0.3), pL=V(-1, -0.4, 0.3), pR=V(1, -0.4, 0.3))
TUMBLE = with_(P.pose(), rootP=V(0, 0.0, 0.0), rootR=V(-12, 0, 0), waist=V(8, 0, 0), neck=V(6, 0, 0),
               aL=V(-0.55, -2.1, -0.85), kL=V(-0.2, 0.5, -1), ftL=V(20, 0, 0), aR=V(0.55, -2.35, -0.6), kR=V(0.2, 0.5, -1), ftR=V(25, 0, 0),
               wL=V(-1.6, 0.4, -0.9), wR=V(1.6, 0.3, -0.85), hL=V(0, -0.2, -1), hR=V(0, -0.2, -1), pL=V(-1, -0.4, 0.3), pR=V(1, -0.4, 0.3))
clip("Launch", 12, timeline([K(0, ST), K(2, LAUNCH_UP, "hold"), K(12, TUMBLE, "hold")], post=jolts((1, 1.6, 0.14))),
     priority="Action3", kind="air", markers={"Hit": 1 / 30, "End": 12 / 30},
     note="launched: the body arches back, arms thrown up, legs kicked out, then curls up in the air (Tumble follows)")


def tumble(t):
    a = 2 * math.pi * t / (30 / 30)
    d = with_(TUMBLE)
    d["rootR"] = d["rootR"] + V(4 * math.sin(a), 0, 5 * math.sin(a + 0.7))
    d["wL"] = d["wL"] + V(0, 0.2 * math.sin(a), 0.15 * math.cos(a))
    d["wR"] = d["wR"] + V(0, 0.2 * math.sin(a + 2.0), 0.15 * math.cos(a + 2.0))
    d["aL"] = d["aL"] + V(0, 0.12 * math.sin(a + 1.0), 0.1 * math.cos(a + 1.0))
    d["aR"] = d["aR"] + V(0, 0.12 * math.sin(a + 3.0), 0.1 * math.cos(a + 3.0))
    return d


clip("Tumble", 30, tumble, loop=True, priority="Action3", kind="air", note="airborne after a launch or a heavy knockback: limbs flailing")

# lying on the back: the root rolled back 80 degrees, the torso's back on the floor, knees up
DOWN = with_(P.pose(), rootP=V(0, -1.72, 0.25), rootR=V(-80, -6, 0), waist=V(2, 0, 0), neck=V(14, 10, 0),
             aL=V(-0.6, ANKLE_Y, -1.6), kL=V(-0.2, 1, 0.1), ftL=V(0, 10, 0), aR=V(0.65, ANKLE_Y + 0.05, -1.9), kR=V(0.3, 1, 0.2), ftR=V(0, -8, 0),
             wL=V(-1.8, -0.45, -0.25), wR=V(1.8, -0.4, -0.2), hL=V(-0.3, -1, 0), hR=V(0.3, -1, 0), pL=V(-0.3, 0, 1), pR=V(0.3, 0, 1))
FALLING = with_(P.pose(), rootP=V(0, -0.9, 0.35), rootR=V(-40, -6, 0), waist=V(-6, 0, 0), neck=V(-10, 6, 0),
                aL=V(-0.55, ANKLE_Y + 0.35, -1.0), kL=V(-0.2, 0.5, -1), ftL=V(10, 0, 0), aR=V(0.6, ANKLE_Y + 0.6, -1.2), kR=V(0.2, 0.5, -1), ftR=V(10, 0, 0),
                wL=V(-1.7, 0.6, -0.3), wR=V(1.7, 0.55, -0.25), hL=V(-0.2, 1, 0), hR=V(0.2, 1, 0), pL=V(-1, -0.4, 0.3), pR=V(1, -0.4, 0.3))
clip("Knockdown", 18, timeline([K(0, ST), K(3, with_(FALLING, rootP=V(0, -0.6, 0.25), rootR=V(-22, -10, 0)), "hold"), K(9, FALLING),
                                K(13, DOWN, "snap"), K(15, with_(DOWN, rootP=V(0, -1.66, 0.25), neck=V(6, 10, 0))), K(18, DOWN, "hold")],
                               post=jolts((1, 1.6, 0.12), (13, 2.2, 0.15))),
     priority="Action3", kind="air", markers={"Hit": 1 / 30, "Land": 13 / 30, "End": 18 / 30},
     note="knocked off the feet: the legs go out, the body falls back and slams flat, the head bouncing up (holds the last frame)")

SIT = with_(DOWN, rootP=V(0, -1.62, 0.15), rootR=V(-28, -6, 0), waist=V(14, 0, 0), neck=V(-4, 6, 0),
            wL=V(-1.5, -0.9, 0.6), wR=V(1.5, -0.95, 0.65), hL=V(0, -1, 0.3), hR=V(0, -1, 0.3), pL=V(-0.6, 0.2, 1), pR=V(0.6, 0.2, 1))
KNEEL = with_(ST, rootP=V(0, -1.05, 0.05), rootR=V(22, -10, 0), waist=V(14, 0, 0), neck=V(-14, 6, 0),
              aL=V(-0.5, ANKLE_Y, -0.75), kL=V(-0.2, 0.3, -1), aR=V(0.6, ANKLE_Y + 0.2, 0.35), kR=V(0.3, -0.3, -1), ftR=V(40, -30, 0),
              wL=V(-1.2, -0.4, -0.9), wR=V(1.3, -0.6, -0.5), hL=V(0, -1, -0.3), hR=V(0, -1, -0.2))
clip("GetUp", 18, timeline([K(0, DOWN), K(5, SIT), K(11, KNEEL), K(18, ST, "hold")]), priority="Action3",
     markers={"End": 18 / 30}, note="sits up with a push off both hands, rolls onto a knee, rises into the stance")

# ================================================================ dashes (0.2 s, the body leans into the move)


def dash(name, lean, arms, feet, note):
    """lean: (rootP, rootR, waist, neck); arms: wL, wR; feet: aL, aR in flight. 12 frames: a 2-frame push,
    the flight to 7, the feet plant and the body settles into the stance."""
    rootP, rootR, waist, neck = lean
    fly = with_(ST, rootP=V(*rootP), rootR=V(*rootR), waist=V(*waist), neck=V(*neck), wL=V(*arms[0]), wR=V(*arms[1]),
                aL=V(*feet[0]), aR=V(*feet[1]), ftL=V(20, -8, 0), ftR=V(20, -38, 0))
    push = with_(ST, rootP=V(rootP[0] * 0.5, -0.52, rootP[2] * 0.5), rootR=V(*(V(*rootR) * 0.6 + V(4, -16, 0) * 0.4)))
    land = with_(ST, rootP=V(-rootP[0] * 0.4, -0.55, -rootP[2] * 0.4), rootR=V(*(-V(*rootR) * 0.3 + V(4, -16, 0))))
    clip(name, 12, timeline([K(0, ST), K(2, push, "snap"), K(4, fly), K(7, fly, "hold"), K(9, land, "snap"), K(12, ST, "hold")],
                            post=jolts((9, 0.8, 0.08))),
         kind="glide", markers={"Move": 2 / 30, "Land": 9 / 30, "End": 12 / 30}, note=note)


dash("DashF", ((0, -0.4, -0.2), (24, -6, 0), (10, 0, 0), (-26, 4, 0)), ((-1.45, -0.25, 0.75), (1.45, -0.3, 0.8)),
     ((-0.5, ANKLE_Y + 0.25, -0.4), (0.55, ANKLE_Y + 0.4, 0.75)), "forward: low and leaning in, arms swept back, the rear foot trailing")
dash("DashB", ((0, -0.45, 0.25), (-14, -16, 0), (-6, 0, 0), (12, 8, 0)), ((-0.5, 0.75, -1.45), (0.5, 0.7, -1.42)),
     ((-0.45, ANKLE_Y + 0.35, -0.85), (0.6, ANKLE_Y + 0.2, 0.55)), "back: the weight thrown back, guard up in front, the lead foot lifted")
dash("DashL", ((-0.3, -0.45, 0), (2, -10, 14), (4, 6, 6), (-4, 4, -6)), ((-1.55, 0.3, -0.7), (0.45, 0.68, -1.45)),
     ((-0.75, ANKLE_Y + 0.15, -0.5), (0.35, ANKLE_Y + 0.45, 0.4)), "left: leaning into a side skip, the lead arm out for balance")
dash("DashR", ((0.3, -0.45, 0), (2, -22, -14), (4, -6, -6), (-4, 18, 6)), ((-0.45, 0.68, -1.47), (1.55, 0.25, -0.65)),
     ((-0.25, ANKLE_Y + 0.45, -0.55), (0.85, ANKLE_Y + 0.15, 0.4)), "right: leaning into a side skip, the rear arm out for balance")

# ================================================================ Sky Step, Flash Step, glide
SKY_TUCK = with_(P.pose(), rootP=V(0, 0.3, 0), rootR=V(10, 0, 0), waist=V(6, 0, 0), neck=V(-10, 0, 0),
                 aL=V(-0.45, -1.75, -0.5), kL=V(-0.2, 0.3, -1), ftL=V(20, 0, 0), aR=V(0.5, -1.95, -0.2), kR=V(0.2, 0.3, -1), ftR=V(25, 0, 0),
                 wL=V(-1.5, 1.6, -0.6), wR=V(1.5, 1.6, -0.55), hL=V(0, 1, 0), hR=V(0, 1, 0), pL=V(-1, -0.3, 0.3), pR=V(1, -0.3, 0.3))
SKY_OPEN = with_(SKY_TUCK, rootP=V(0, 0.05, 0), rootR=V(4, 0, 0), aL=V(-0.5, -2.75, -0.2), aR=V(0.55, -2.85, 0.15),
                 wL=V(-2.2, 0.55, -0.4), wR=V(2.2, 0.5, -0.35), hL=V(-1, 0, 0), hR=V(1, 0, 0), pL=V(0, -1, 0.3), pR=V(0, -1, 0.3))
clip("SkyStep", 14, timeline([K(0, SKY_OPEN), K(3, SKY_TUCK, "snap"), K(7, SKY_TUCK, "hold"), K(14, SKY_OPEN, "hold")]),
     kind="air", markers={"Move": 1 / 30, "End": 14 / 30}, note="a jump off the air: knees tucked to the chest, arms swept up, then opening out")
FLASH = with_(ST, rootP=V(0, -0.85, -0.05), rootR=V(26, -12, 0), waist=V(10, 0, 0), neck=V(-26, 6, 0),
              aL=V(-0.6, ANKLE_Y, -0.75), kL=V(-0.3, 0.3, -1), aR=V(0.7, ANKLE_Y + 0.2, 0.55), ftR=V(40, -30, 0),
              wL=V(-0.75, -0.7, -1.2), wR=V(1.55, -0.2, 0.55), hL=V(0, -1, -0.2), hR=V(0.2, -0.6, 0.8))
clip("FlashStep", 14, timeline([K(0, FLASH, "hold"), K(6, FLASH, "hold"), K(14, ST, "hold")], post=jolts((0, 1.2, 0.1))),
     markers={"Land": 0.0, "End": 14 / 30}, note="the arrival from a blink: low on one knee bent, a hand near the floor, the rear arm back, then up")


def glide(t):
    """Gliding: arms out like wings feathering the air, the body banking from side to side, legs trailing."""
    a = 2 * math.pi * t / (48 / 30)
    d = with_(GLIDE)
    d["rootR"] = d["rootR"] + V(2 * math.sin(2 * a), 3 * math.sin(a + 0.5), 7 * math.sin(a))
    d["waist"] = d["waist"] + V(0, 0, -3 * math.sin(a))
    d["wL"] = d["wL"] + V(0, 0.18 * math.sin(a) + 0.06 * math.sin(3 * a), 0)
    d["wR"] = d["wR"] + V(0, -0.18 * math.sin(a) + 0.06 * math.sin(3 * a + 1), 0)
    d["aL"] = d["aL"] + V(0, 0.05 * math.sin(2 * a), 0.06 * math.sin(a))
    d["aR"] = d["aR"] + V(0, 0.05 * math.sin(2 * a + 1), -0.06 * math.sin(a))
    return d


clip("Glide", 48, glide, loop=True, priority="Movement", kind="air", note="the Updraft glide (and any capped fall)")

# ================================================================ death
SLUMP = with_(ST, rootP=V(0, -1.2, 0.0), rootR=V(18, -10, 0), waist=V(20, 0, 0), neck=V(26, 0, 0),
              aL=V(-0.5, ANKLE_Y, -0.7), kL=V(-0.2, 0.2, -1), aR=V(0.6, ANKLE_Y + 0.25, 0.45), kR=V(0.3, -0.4, -1), ftR=V(45, -30, 0),
              wL=V(-1.4, -0.9, -0.5), wR=V(1.45, -0.95, -0.4), hL=V(0, -1, 0), hR=V(0, -1, 0))
FACE = with_(P.pose(), rootP=V(0.0, -1.72, -0.35), rootR=V(84, -10, 4), waist=V(4, 0, 0), neck=V(-12, 30, 0),
             aL=V(-0.6, ANKLE_Y + 0.05, 1.55), kL=V(-0.2, -1, 0.2), ftL=V(-80, 0, 0), aR=V(0.7, ANKLE_Y + 0.05, 1.8), kR=V(0.2, -1, 0.2), ftR=V(-80, 0, 0),
             wL=V(-1.75, -0.2, -0.6), wR=V(1.8, 0.2, -0.5), hL=V(-0.3, 0, -1), hR=V(0.3, 0, -1), pL=V(-0.3, 1, 0.2), pR=V(0.3, 1, 0.2))
clip("Death", 40, timeline([K(0, ST), K(4, with_(ST, rootP=V(0, -0.36, 0.2), waist=V(-12, 0, 0), neck=V(-18, 0, 0))), K(12, SLUMP),
                            K(22, with_(SLUMP, rootP=V(0, -1.3, -0.4), rootR=V(48, -10, 2)), "snap"), K(28, FACE, "snap"),
                            K(31, with_(FACE, rootP=V(0, -1.66, -0.35))), K(40, FACE, "hold")], post=jolts((28, 1.4, 0.12))),
     priority="Action4", kind="air", markers={"Land": 28 / 30, "End": 40 / 30},
     note="the last hit rocks the head back, the knees buckle to one knee, then the body pitches forward flat onto the floor (holds)")
