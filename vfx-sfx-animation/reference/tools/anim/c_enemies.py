"""Humanoid enemies (bible Sections 9 and 16): Deckhand, Harbor Thug and the Bandit Chief share the R15 rig, so they
use the shared reactions; these are their locomotion loops and attacks. Every attack's wind-up lasts exactly its
telegraph (config/economy.json enemies.<id>.attacks[].telegraph): the strike lands on the frame the server's hit
does, then a recovery. Hand-keyed holds before every strike (Section 16: telegraphs 0.5 to 0.8 s for normal
attacks, 0.9 to 1.4 s for heavies) so players can read them.
  EnemyIdle, EnemyWalk, EnemyRun       loops (the client scales walk and run to the real ground speed)
  Deckhand: jab, rope swing            Harbor Thug: club swing, shove
  Bandit Chief: cutlass combo, lunge, ground slam, whistle (summons), spinning blades (unblockable)"""
import json
import math
import os

from lib import K, V, ANKLE_Y, arm, body, clip, grounded, guard, leg, shake, stance, step, timeline, with_, breath
import pose as P

HERE = os.path.dirname(os.path.abspath(__file__))
ECON = json.load(open(os.path.join(HERE, "..", "..", "config", "economy.json")))["enemies"]


def tel(enemy, attack):
    for a in ECON[enemy]["attacks"]:
        if a["id"] == attack:
            return round(a["telegraph"] * 30)
    raise KeyError(f"{enemy}.{attack}")


def jolts(*events):
    def post(t, d):
        for f, amp, until in events:
            if t > f / 30:
                d = shake(t - f / 30, d, amp, until=until)
        return d
    return post


def attack(name, frames, keys, markers, *, steps=None, post=None, kind="foot", note=""):
    def fn(t):
        d = P.interp(keys, t)
        for side, (start, plan, h) in (steps or {}).items():
            d["a" + side] = step(t, start, plan, h)
        d = grounded(d)
        return grounded(post(t, d)) if post else d
    clip(name, frames, fn, markers={"Windup": 0.0, **{k: v / 30 for k, v in markers.items()}, "End": frames / 30},
         kind=kind, note=note)


ST = stance()
READY = with_(ST, rootP=V(0, -0.22, 0.05), wL=V(-0.55, 0.3, -1.25), wR=V(0.6, 0.25, -1.2), hL=V(0.1, 0.3, -0.9), hR=V(-0.1, 0.3, -0.9))

# ================================================================ locomotion
REST = P.pose(rootP=V(0, -0.12, 0), aL=V(-0.5, ANKLE_Y, 0), aR=V(0.5, ANKLE_Y, 0), kL=V(-0.05, 0, -1), kR=V(0.05, 0, -1),
              wL=V(-1.47, -0.95, 0.05), wR=V(1.47, -0.95, 0.05), pL=V(-0.15, 0, 1), pR=V(0.15, 0, 1))


def idle(t):
    """A watchful idle: weight shifting from foot to foot, fists loose and low, a slow breath."""
    a = 2 * math.pi * t / (60 / 30)
    d = with_(READY)
    d["rootP"] = d["rootP"] + V(0.06 * math.sin(a), -0.03 * math.sin(2 * a), 0)
    d["rootR"] = d["rootR"] + V(0, 2 * math.sin(a), -1.5 * math.sin(a))
    d = breath(t, d, 1.0, 2.0)
    return grounded(d)


clip("EnemyIdle", 60, idle, loop=True, priority="Idle", note="a watchful idle, the guard loose and low")


def cycle(frames, stride, lift, bob, lean, swing, wide=0.5):
    """A walk or run cycle in place: each foot plants ahead, slides back under the body through its stance
    half, lifts and swings forward; arms swing against the legs; the body bobs twice per cycle."""
    period = frames / 30

    def fn(t):
        ph0 = (t / period) % 1.0
        d = with_(REST)
        for side, off, x in (("L", 0.0, -wide), ("R", 0.5, wide)):
            ph = (ph0 + off) % 1.0
            if ph < 0.5:
                k = ph / 0.5
                z = -stride / 2 + stride * k
                y = ANKLE_Y
                pitch = 0.0 if k < 0.75 else 28 * (k - 0.75) / 0.25   # heel rises into the push-off
            else:
                k = (ph - 0.5) / 0.5
                z = stride / 2 - stride * P.smooth(k)
                y = ANKLE_Y + lift * math.sin(math.pi * k) + (0.1 if k < 0.3 else 0)
                pitch = 28 * (1 - k) - 14 * math.sin(math.pi * k) * (1 if k > 0.6 else 0)
            d["a" + side] = V(x, y, z)
            d["ft" + side] = V(pitch, 0, 0)
            d["k" + side] = V(x * 0.1, 0.1, -1)
        a = 2 * math.pi * ph0
        d["rootP"] = V(0, -0.12 - bob * (0.5 + 0.5 * math.cos(2 * a)), 0)
        d["rootR"] = V(lean, 6 * math.sin(a), 2 * math.sin(a))
        d["waist"] = V(2, -9 * math.sin(a), 0)
        d["neck"] = V(-lean * 0.6, 3 * math.sin(a), 0)
        # arms swing opposite their legs (the left arm forward with the right foot)
        for side, sgn in (("L", 1), ("R", -1)):
            s = math.sin(a) * sgn
            x = -1.47 if side == "L" else 1.47
            bend = 0.35 + 0.25 * max(0.0, -s)
            d["w" + side] = V(x * 0.98, -0.95 + bend * 0.6 + swing * 0.15 * abs(s), swing * s)
            d["p" + side] = V(0.15 * (1 if side == "R" else -1), -0.2, 1)
            d["h" + side] = V(0, -1, -0.3 * s)
        return grounded(d)
    return fn


clip("EnemyWalk", 30, cycle(30, 1.5, 0.28, 0.05, 3, 0.55), loop=True, priority="Movement", kind="glide",
     note="a walk, 1.5-stud strides (natural at about 3 studs/s; the client scales it to the real speed)")
clip("EnemyRun", 20, cycle(20, 2.3, 0.55, 0.12, 12, 0.9), loop=True, priority="Movement", kind="glide",
     note="a run, leaning in, 2.3-stud strides (natural at about 7 studs/s)")

# ================================================================ Deckhand
w = tel("deckhand", "jab")
JAB_LOAD = arm(arm(body(ST, rootP=(0, -0.3, 0.2), rootR=(-2, -24, 0), waist=(-4, -26, 0), neck=(4, 30, 0)),
                   "R", (1.45, 0.35, 0.3), (0.3, -0.5, 1), (0, 0.3, -1)), "L", (-0.45, 0.6, -1.4), (-0.6, -1, 0.1), (0.1, 0.7, -0.7))
JAB_HOLD = body(JAB_LOAD, rootP=(0, -0.33, 0.24), waist=(-5, -29, 0))
JAB_HIT = arm(arm(body(ST, rootP=(0, -0.4, -0.25), rootR=(8, -6, 0), waist=(8, 30, 0), neck=(-8, -26, 0)),
                  "R", (0.45, 0.62, -1.56), (0.8, -0.6, 0.2), (0, 0.1, -1)), "L", (-1.45, -0.3, 0.2), (-0.3, -0.3, 1), (0, 0.3, -1))
attack("Deckhand_Jab", w + 12, [K(0, READY), K(5, JAB_LOAD), K(w - 1, JAB_HOLD, "hold"), K(w, JAB_HIT, "snap"), K(w + 3, body(JAB_HIT, rootP=(0, -0.42, -0.28)), "hold"),
                                K(w + 12, READY, "hold")], {"Hit": w}, post=jolts((w, 1.0, 0.1)),
       note="a sailor's haymaker jab: the fist cocked back and held through the telegraph, then thrown")

w = tel("deckhand", "rope_swing")


def rope(t):
    """The rope whirled overhead through the telegraph (the client draws the rope), then lashed forward."""
    d = P.interp(ROPE_K, t)
    if t < w / 30:
        a = 2 * math.pi * t / 0.35
        d["wR"] = V(1.0 + 0.45 * math.cos(a), 1.75, -0.35 + 0.45 * math.sin(a))
    return grounded(jolts((w, 0.9, 0.1))(t, grounded(d)))


ROPE_UP = arm(body(ST, rootP=(0, -0.26, 0.1), waist=(-4, -12, 0), neck=(-4, 14, 0)), "R", (1.0, 1.75, -0.35), (1, 0.2, 0.3), (0, 1, 0))
ROPE_HIT = arm(arm(body(ST, rootP=(0, -0.4, -0.2), rootR=(8, -6, 0), waist=(10, 24, 0), neck=(-8, -20, 0)),
                   "R", (0.4, 0.2, -1.5), (1, -0.2, -0.2), (0, -0.5, -0.9)), "L", (-1.3, 0.2, -0.8), (-1, -0.5, 0.2))
ROPE_K = [K(0, READY), K(5, ROPE_UP), K(w, ROPE_UP, "hold"), K(w + 3, ROPE_HIT, "snap"), K(w + 6, ROPE_HIT, "hold"), K(w + 16, READY, "hold")]
clip("Deckhand_RopeSwing", w + 16, rope, markers={"Windup": 0.0, "Hit": (w + 2) / 30, "End": (w + 16) / 30},
     note="the rope whirled overhead through the telegraph, then lashed down at the target")

# ================================================================ Harbor Thug
w = tel("harbor_thug", "club_swing")
CLUB_UP = arm(arm(body(ST, rootP=(0, -0.2, 0.18), rootR=(-6, -18, 0), waist=(-10, -14, 0), neck=(6, 16, 0)),
                  "R", (1.5, 1.55, 0.35), (1, -0.2, 0.6), (0, 1, 0.2), (0, 1, 0.3)), "L", (-0.6, 0.6, -1.35), (-0.6, -1, 0.1))
CLUB_HOLD = body(CLUB_UP, rootP=(0, -0.22, 0.22), waist=(-12, -16, 0))
CLUB_HIT = arm(arm(body(ST, rootP=(0, -0.55, -0.3), rootR=(14, -6, 0), waist=(18, 14, 0), neck=(-14, -12, 0)),
                   "R", (0.55, -0.1, -1.5), (1, 0.1, -0.3), (0, -0.6, -0.8), (0, -0.6, -0.8)), "L", (-1.4, 0.1, -0.6), (-1, -0.5, 0.2))
attack("HarborThug_ClubSwing", w + 14, [K(0, READY), K(6, CLUB_UP), K(w - 1, CLUB_HOLD, "hold"), K(w, CLUB_HIT, "snap"), K(w + 4, body(CLUB_HIT, rootP=(0, -0.58, -0.32)), "hold"),
                                       K(w + 14, READY, "hold")], {"Hit": w}, post=jolts((w, 1.6, 0.14)),
       note="the club raised high behind the head and held, then smashed down two-handed into the ground in front")

w = tel("harbor_thug", "shove")
SHOVE_LOAD = arm(arm(body(ST, rootP=(0, -0.5, 0.25), rootR=(10, -10, 0), waist=(8, 0, 0)), "L", (-1.4, -0.1, 0.25), (-0.3, -0.4, 1), (0, 0.6, -0.7)),
                 "R", (1.4, -0.1, 0.25), (0.3, -0.4, 1), (0, 0.6, -0.7))
SHOVE_HIT = arm(arm(body(leg(ST, "L", (-0.42, ANKLE_Y, -1.0)), rootP=(0, -0.48, -0.4), rootR=(14, -4, 0), waist=(12, 0, 0), neck=(-14, 0, 0)),
                    "L", (-0.45, 0.45, -1.58), (-0.8, -0.5, 0.1), (0, 1, -0.2)), "R", (0.45, 0.45, -1.58), (0.8, -0.5, 0.1), (0, 1, -0.2))
attack("HarborThug_Shove", w + 14, [K(0, READY), K(8, SHOVE_LOAD), K(w - 1, SHOVE_LOAD, "hold"), K(w, SHOVE_HIT, "snap"), K(w + 4, SHOVE_HIT, "hold"),
                                   K(w + 14, READY, "hold")], {"Hit": w},
       steps={"L": (ST["aL"], [(w - 4, w, (-0.42, ANKLE_Y, -1.0)), (w + 7, w + 12, ST["aL"])], 0.22)}, post=jolts((w, 1.2, 0.12)),
       note="a crouch with both hands drawn back, held, then a stepping two-handed shove")

# ================================================================ Bandit Chief (two cutlasses: each blade along its hand's -Z)
CS = with_(ST, wL=V(-0.75, 0.45, -1.35), wR=V(0.8, 0.5, -1.3), hL=V(0.2, -0.2, -1), hR=V(-0.2, -0.2, -1))
CS["tL"], CS["tR"] = P.unit(V(-0.2, 0.6, -0.8)), P.unit(V(0.2, 0.6, -0.8))


def cut(d, side, w, t, p=None):
    x = 1 if side == "R" else -1
    return arm(d, side, w, p or (0.8 * x, -1, 0.2), t, t)


w = tel("bandit_chief", "cutlass_combo")
CC_LOAD = cut(cut(body(CS, rootP=(0, -0.3, 0.15), waist=(0, -22, 0), neck=(0, 22, 0)), "R", (1.35, 1.2, -0.4), (0.2, 1, 0.3)), "L", (-1.2, 0.3, -0.9), (-0.3, 0.5, -0.8))
CC1 = cut(cut(body(CS, rootP=(0, -0.38, -0.15), waist=(8, 26, 0), neck=(-6, -22, 0)), "R", (-0.2, 0.15, -1.45), (-0.7, -0.4, -0.6)), "L", (-1.3, 0.6, -0.7), (-0.4, 0.8, -0.4))
CC2 = cut(cut(body(CS, rootP=(0, -0.4, -0.25), waist=(8, -24, 0), neck=(-6, 22, 0)), "L", (0.2, 0.3, -1.45), (0.8, -0.2, -0.5)), "R", (1.3, 0.5, -0.9), (0.6, 0.6, -0.5))
CC3 = cut(cut(body(CS, rootP=(0, -0.5, -0.35), rootR=(10, 0, 0), waist=(14, 0, 0), neck=(-10, 0, 0)), "R", (0.55, 0.1, -1.5), (0.1, -0.4, -0.9)), "L", (-0.55, 0.1, -1.5), (-0.1, -0.4, -0.9))
attack("BanditChief_CutlassCombo", w + 30, [K(0, CS), K(6, CC_LOAD), K(w - 1, CC_LOAD, "hold"), K(w, CC1, "snap"), K(w + 3, CC1, "hold"),
                                           K(w + 7, CC2, "snap"), K(w + 10, CC2, "hold"), K(w + 14, CC3, "snap"), K(w + 18, CC3, "hold"),
                                           K(w + 30, CS, "hold")], {"Hit": w, "Hit2": w + 7, "Hit3": w + 14},
       post=jolts((w, 1.0, 0.1), (w + 7, 1.0, 0.1), (w + 14, 1.4, 0.12)),
       note="a held high guard, then three cuts: a forehand, the other blade's backhand, both blades driven down together")

w = tel("bandit_chief", "lunge")
LG_LOAD = cut(cut(body(ST, rootP=(0, -0.7, 0.3), rootR=(18, -12, 0), waist=(10, -14, 0), neck=(-16, 14, 0)), "R", (1.45, 0.1, 0.4), (0.2, 0.6, -0.8)), "L", (-0.8, 0.4, -1.3), (-0.3, 0.5, -0.8))
LG_HIT = cut(cut(body(leg(ST, "L", (-0.42, ANKLE_Y, -1.1)), rootP=(0, -0.62, -0.5), rootR=(16, -4, 0), waist=(10, 20, 0), neck=(-12, -18, 0)),
                 "R", (0.42, 0.55, -1.58), (0, 0, -1), (0.8, -0.5, 0.1)), "L", (-1.4, 0.2, 0.4), (-0.2, 0.2, 1))
attack("BanditChief_Lunge", w + 18, [K(0, CS), K(8, LG_LOAD), K(w - 1, LG_LOAD, "hold"), K(w, LG_HIT, "snap"), K(w + 8, LG_HIT, "hold"), K(w + 18, CS, "hold")],
       {"Hit": w, "Move": w}, steps={"L": (ST["aL"], [(w - 3, w, (-0.42, ANKLE_Y, -1.1)), (w + 10, w + 15, ST["aL"])], 0.25)}, kind="glide",
       note="a low crouch with the blade drawn back and held, then a long lunge (the server carries the body 18 studs)")

w = tel("bandit_chief", "ground_slam")
GS_CROUCH = cut(cut(body(ST, rootP=(0, -0.8, 0.1), rootR=(14, -10, 0), waist=(10, 0, 0)), "R", (1.45, -0.2, 0.3), (0.2, 0.5, -0.8)), "L", (-1.45, -0.2, 0.3), (-0.2, 0.5, -0.8))
GS_AIR = cut(cut(body(leg(leg(ST, "L", (-0.45, ANKLE_Y + 1.1, -0.4)), "R", (0.55, ANKLE_Y + 1.0, 0.3)), rootP=(0, 0.9, 0.0), rootR=(-8, -10, 0), waist=(-12, 0, 0), neck=(-10, 0, 0)),
                 "R", (1.2, 2.0, -0.2), (0.1, 1, 0.1)), "L", (-1.2, 2.0, -0.2), (-0.1, 1, 0.1))
GS_HIT = cut(cut(body(ST, rootP=(0, -0.95, -0.2), rootR=(24, -10, 0), waist=(18, 0, 0), neck=(-20, 0, 0)), "R", (0.6, -0.55, -1.4), (0.1, -0.9, -0.4)), "L", (-0.6, -0.55, -1.4), (-0.1, -0.9, -0.4))
attack("BanditChief_GroundSlam", w + 20, [K(0, CS), K(8, GS_CROUCH, "hold"), K(w - 10, GS_CROUCH, "hold"), K(w - 6, GS_AIR, "snap"), K(w - 2, GS_AIR, "hold"),
                                         K(w, GS_HIT, "snap"), K(w + 6, GS_HIT, "hold"), K(w + 20, CS, "hold")], {"Hit": w, "Jump": w - 6},
       kind="air", post=jolts((w, 2.4, 0.2)),
       note="a deep crouch held through most of the telegraph, a leap with both blades raised overhead, then a slam into the ground")

w = tel("bandit_chief", "bandit_whistle")
WH = arm(arm(body(ST, rootP=(0, -0.2, 0.05), waist=(-8, -10, 0), neck=(-10, 12, 0)), "R", (0.35, 1.35, -0.75), (1, -0.6, 0.2), (0, 1, -0.2)), "L", (-1.55, 1.3, -0.3), (-1, -0.4, 0.2), (0, 1, 0))
WH_BLOW = body(WH, rootP=(0, -0.12, 0.08), waist=(-12, -10, 0), neck=(-16, 12, 0))
attack("BanditChief_Whistle", w + 14, [K(0, CS), K(8, WH), K(w - 4, WH, "hold"), K(w, WH_BLOW, "snap"), K(w + 6, WH_BLOW, "hold"), K(w + 14, CS, "hold")],
       {"Hit": w}, note="two fingers to the mouth, the other arm raised to call the crew; a sharp whistle at the end of the telegraph")

w = tel("bandit_chief", "spinning_blades")
SPIN_LOAD = cut(cut(body(ST, rootP=(0, -0.6, 0.0), rootR=(6, -40, 0), waist=(0, -50, 0), neck=(0, 50, 0)), "R", (2.2, 0.35, -0.2), (0, -1, 0.3), (1, 0, -0.1)), "L", (-2.2, 0.35, -0.2), (0, -1, 0.3), (-1, 0, -0.1))
SPIN_OUT = cut(cut(body(ST, rootP=(0, -0.45, 0.0), waist=(0, 0, 0), neck=(0, 0, 0)), "R", (2.25, 0.4, -0.2), (0, -1, 0.3), (1, 0, -0.1)), "L", (-2.25, 0.4, -0.2), (0, -1, 0.3), (-1, 0, -0.1))
SPIN_F = w + 22


def spin(t):
    """Unblockable: wound up and held through the telegraph, then two full turns with both blades out."""
    d = P.interp(SPIN_K, t)
    turn = P.curve([(0, 0), (w / 30, 0, "hold"), (SPIN_F / 30, -720, "hold"), ((SPIN_F + 14) / 30, -720)], t)
    yaw = d["rootR"][1] + turn
    d["rootR"] = V(d["rootR"][0], (yaw + 180) % 360 - 180, d["rootR"][2])
    a = math.radians(turn)
    c, s = math.cos(a), math.sin(a)
    if w / 30 < t < SPIN_F / 30:
        for side, x in (("L", -0.5), ("R", 0.5)):
            d["a" + side] = V(x * c, ANKLE_Y + 0.12, -x * s)
            d["ft" + side] = V(15, (turn + 180) % 360 - 180, 0)
    return grounded(d)


SPIN_K = [K(0, CS), K(10, SPIN_LOAD), K(w, SPIN_LOAD, "hold"), K(w + 3, SPIN_OUT), K(SPIN_F, SPIN_OUT, "hold"), K(SPIN_F + 14, CS, "hold")]
clip("BanditChief_SpinningBlades", SPIN_F + 14, spin, kind="air",
     markers={"Windup": 0.0, "Hit": w / 30, "SpinEnd": SPIN_F / 30, "End": (SPIN_F + 14) / 30},
     note="unblockable: the body wound up with both blades out and held, then two full turns, blades level")
