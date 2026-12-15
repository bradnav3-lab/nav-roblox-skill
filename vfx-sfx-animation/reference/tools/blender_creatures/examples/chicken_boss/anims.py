"""Chicken (the first boss) clips. Parts: Body (root), Head, Comb, Jaw (opens), Wattle, WingL / WingR, LegL / LegR,
Tail. 30 frames a second. The game moves the boss; Walk steps on the spot.

How every clip must feel (BUILD_PROMPT.md 2.3, the Penguin's rules, at boss weight): bounce with a squash on landing,
big angles that read from 60 studs, snap (move fast, hold 4 to 8 frames, move fast), follow-through on the comb, the
wattle, the wings and the tail, each on its own delay, solid toy parts that never bend.

The user (2026-12-02): no red warning circles. So every attack's WIND-UP is the warning, held long enough to read and
dodge (0.4 to 0.6 s at this first, easy boss), then a fast strike. The hit frames below are what the server times its
hits by (art/pets/chicken_boss/clips.json, written by the boss build; keep them in step):

  Peck      rears back (0 to 12), holds and trembles (12 to 18), drives its beak down: hit on 21 (0.70 s)
  Peck3     three quick pecks, left, right, centre: hits on 14, 24, 34 (0.47, 0.80, 1.13 s)
  Flap      wings up high and leans back (0 to 19), then three big flaps forward: gusts on 22, 30, 38
  Stomp     crouches (0 to 17), leaps 4 studs, slams down: hit on 34 (1.13 s)

Rest is asleep, sitting on its legs (they sink under the floor), eyes shut; Wake jumps it up squawking into the fight;
Defeated rolls it onto its side and Dizzy lies there, on the ground; ShakeOff gets it back up and shakes like a wet
dog."""

LEGS = ("LegL", "LegR")


def legs(p, l=0.0, r=0.0):
    """Legs kept upright under a tipping body, then swung (positive: the foot forward)."""
    level(p, "LegL", q(X, -l))
    level(p, "LegR", q(X, -r))


def legs_blend(p, k, l_body, r_body):
    """From legs swung l_body / r_body in the body's own frame (lying down) to upright legs (k = 1)."""
    inv = p.Q.inverted() @ yaw(heading(p.Q))
    for n, a in (("LegL", l_body), ("LegR", r_body)):
        p.r(n, q(X, -a).slerp(inv, k))


def wings(p, l, r=None, fwd=0.0):
    """Wings lifted out sideways by l (and r) degrees, swept forward by fwd."""
    for n, up in (("WingL", l), ("WingR", l if r is None else r)):
        side = 1.0 if n.endswith("L") else -1.0
        p.r(n, q(Y, -side * up) @ q(X, -fwd))


def idle(p, f, T=36):
    """The fight stance: rocking foot to foot with two little bounces, the chicken's head jerk, wings ready."""
    ph = f / T
    s = wave(ph, 1.8)
    b = hops(ph, 2, 3)
    p.Q = roll(4 * s) @ nose_down(2 * b)
    p.hop = 0.10 * b
    legs(p, 0, 0)
    jerk = snap(math.sin(TAU * 2 * (ph - 0.1)), 4.0)
    look = snap(math.sin(TAU * ph + 1.0), 3.0)
    p.t("Head", 0, -0.35 * jerk, 0)
    p.r("Head", nose_down(6 * jerk) @ roll(-5 * wave(ph, 1.8, 0.1)) @ yaw(12 * look))
    p.r("Comb", roll(-8 * wave(ph, 1.8, 0.2)))
    p.r("Wattle", nose_down(-10 * jerk) @ roll(6 * s))
    flick = bump(f, 20, 28)
    wings(p, 8 + 6 * b + 18 * flick)
    p.r("Tail", q(Z, 10 * wave(ph, 1.8, 0.15)) @ q(X, -6 * b))


def rest(p, f, T=96):
    """Asleep at its resting spot: sitting on its legs, head tucked and turned, slow breaths, eyes shut."""
    ph = f / T
    br = math.sin(TAU * ph)
    p.free = set(LEGS)
    p.shut = 1.0
    p.Q = nose_down(2 + 1.5 * br)
    p.hop = 0.0
    legs(p, 0, 0)
    p.t("Head", 0, 0.2, -0.3)
    p.r("Head", nose_down(18 + 2 * br) @ yaw(-14) @ roll(-6))
    p.r("Comb", roll(-14 + 2 * br))
    p.r("Wattle", nose_down(-8))
    wings(p, 2 + 2 * br)
    p.r("Tail", q(X, 8))


def wake(p, f, T=45):
    """Woken: eyes snap open, it springs up squawking with its wings flapping, looks round, glares into the fight."""
    up = seg(f, [(4, 0), (9, 1)])
    rise = seg(f, [(6, 0), (14, 1)])
    jump = bump(f, 12, 26)
    flap = bump(f, 10, 34)
    beat = math.sin((f - 10) * 0.85) if 10 < f < 34 else 0.0
    settle = seg(f, [(30, 0), (40, 1)])
    look = seg(f, [(8, 0), (14, 1), (20, -1), (26, 0)])
    standing = f >= 16
    p.free = set() if standing else set(LEGS)
    p.shut = 1.0 - up
    p.Q = nose_down((2 - 12 * jump) * (1 - settle) + 4 * settle) @ roll(3 * beat * flap)
    p.hop = (0.0 if standing else 2.25 * rise) + 1.2 * jump
    legs(p, 10 * jump, 10 * jump)
    p.r("Head", nose_down(18 * (1 - up) - 10 * jump + 6 * settle) @ yaw(-14 * (1 - up) + 25 * look))
    p.r("Jaw", nose_down(30 * bump(f, 8, 22)))
    p.r("Comb", roll(-14 * (1 - up) + 10 * beat * flap))
    p.r("Wattle", nose_down(-15 * jump) @ roll(8 * beat * flap))
    wings(p, 2 + 70 * flap * (0.5 + 0.5 * beat))
    p.r("Tail", q(X, 8 * (1 - up) - 16 * jump))


def walk(p, f, T=20):
    """A heavy waddle: big swings from leg to leg, the body rolling, the head thrusting forward on every step."""
    ph = f / T
    s = math.sin(TAU * ph)
    c = math.cos(TAU * ph)
    p.Q = roll(7 * s) @ nose_down(3 + 2 * abs(s))
    p.hop = 0.18 * c * c
    legs(p, 34 * s, -34 * s)
    thrust = snap(math.sin(TAU * 2 * ph - 0.6), 3.0)
    p.t("Head", 0, -0.45 * thrust, 0)
    p.r("Head", nose_down(-4 * thrust) @ roll(-6 * s))
    p.r("Comb", roll(-10 * math.sin(TAU * ph - 0.8)))
    p.r("Wattle", roll(9 * math.sin(TAU * ph - 0.9)) @ nose_down(-8 * thrust))
    wings(p, 10 + 8 * abs(s))
    p.r("Tail", q(Z, -12 * math.sin(TAU * ph - 0.5)))


def peck(p, f, T=40):
    """Rears back and holds, trembling (the warning), then drives its beak down into the ground: hit on 21."""
    back = seg(f, [(0, 0), (12, 1), (18, 1), (20, 0)])
    strike = seg(f, [(18, 0), (21, 1), (25, 1), (36, 0)])
    shake = math.sin(f * 0.85) * bump(f, 10, 19)
    p.Q = nose_down(-16 * back + 30 * strike) @ roll(2 * shake)
    p.T = Vector((0, 0.5 * back - 1.4 * strike, 0))
    legs(p, -10 * back + 18 * strike, -6 * back + 10 * strike)
    p.t("Head", 0, 0.5 * back - 0.8 * strike, 0.3 * back)
    p.r("Head", nose_down(-28 * back + 42 * strike) @ yaw(4 * shake))
    p.r("Jaw", nose_down(22 * bump(f, 15, 24)))
    p.r("Comb", nose_down(14 * back - 24 * strike))
    p.r("Wattle", nose_down(18 * back - 30 * strike))
    wings(p, 28 * back + 10 * strike, fwd=-20 * back + 25 * strike)
    p.r("Tail", q(X, -18 * back + 20 * strike))


def peck3(p, f, T=62):
    """Three quick pecks, left, right and centre: hits on 14, 24 and 34."""
    back = seg(f, [(0, 0), (8, 1), (11, 1), (13, 0)])
    strike = 0.0
    for h in (14, 24, 34):
        if h - 3 <= f <= h + 6:
            strike = max(strike, seg(f, [(h - 3, 0), (h, 1), (h + 2, 1), (h + 6, 0)]))
    aim = seg(f, [(8, 0), (12, -12), (17, -12), (20, 12), (27, 12), (30, 0)])
    end = seg(f, [(40, 0), (56, 1)])
    p.Q = nose_down(-12 * back + 24 * strike) @ yaw(aim * (1 - end))
    p.T = Vector((0, 0.4 * back - 1.0 * strike, 0))
    legs(p, -6 * back + 14 * strike, -4 * back + 8 * strike)
    p.t("Head", 0, 0.4 * back - 0.7 * strike, 0)
    p.r("Head", nose_down(-24 * back + 38 * strike) @ yaw(0.6 * aim))
    p.r("Jaw", nose_down(18 * strike))
    p.r("Comb", nose_down(10 * back - 20 * strike))
    p.r("Wattle", nose_down(14 * back - 26 * strike))
    wings(p, 20 * back + 12 * strike)
    p.r("Tail", q(X, -14 * back + 16 * strike))


def flap(p, f, T=58):
    """Wings thrown up and the body lifting and leaning back (the warning), then three huge flaps forward that each
    blow a gust: the down-strokes land on 22, 30 and 38."""
    lean = seg(f, [(0, 0), (14, -1), (19, -1), (22, 1), (43, 1), (52, 0)])
    rise = seg(f, [(0, 0), (14, 1), (19, 1), (22, 0.6), (43, 0.6), (52, 0)])
    beating = 19 <= f <= 43
    cyc = math.cos((f - 19) / 8.0 * TAU) if beating else 1.0
    if f < 19:
        up = 85 * seg(f, [(0, 0), (14, 1)])
    elif beating:
        up = 42 + 43 * cyc
    else:
        up = seg(f, [(43, 85), (52, 8)])
    p.Q = nose_down(12 * lean)
    p.hop = 0.5 * rise + (0.14 * max(0.0, -cyc) if beating else 0.0)
    legs(p, 8 * lean, 8 * lean)
    p.r("Head", nose_down(-20 * max(0.0, -lean) + 8 * max(0.0, lean)))
    p.r("Jaw", nose_down(26 * bump(f, 8, 46, 0.5)))
    wings(p, up, fwd=22 * max(0.0, lean))
    p.r("Comb", roll(6 * math.sin(f * 0.8) * rise) @ nose_down(-10 * lean))
    p.r("Wattle", nose_down(-14 * lean))
    p.r("Tail", q(X, -20 * rise))


def stomp(p, f, T=64):
    """Crouches with its wings up (the warning), leaps 4 studs, hangs, and slams down with its wings flung out: 34."""
    crouch = seg(f, [(0, 0), (12, 1), (17, 1), (20, 0)])
    if f < 18:
        h = 0.0
    elif f < 27:
        h = ease((f - 18) / 9.0)
    elif f < 30:
        h = 1.0
    elif f < 34:
        h = 1.0 - ((f - 30) / 4.0) ** 2        # falling faster and faster into the slam
    else:
        h = 0.0
    slam = bump(f, 33, 44, 0.6)
    p.Q = nose_down(14 * crouch - 12 * h + 10 * slam)
    p.hop = 4.0 * h
    legs(p, -30 * crouch + 25 * h - 10 * slam, -30 * crouch + 25 * h - 10 * slam)
    p.r("Head", nose_down(20 * crouch - 18 * h + 22 * slam))
    p.r("Jaw", nose_down(24 * bump(f, 20, 40, 0.7)))
    wings(p, 30 * crouch + 65 * h + 45 * slam)
    p.r("Comb", nose_down(-20 * h + 26 * slam))
    p.r("Wattle", nose_down(-26 * h + 30 * slam))
    p.r("Tail", q(X, -14 * crouch + 22 * h - 18 * slam))


def hit(p, f, T=16):
    """A flinch: the head snaps back, the beak pops open, feathers flare, everything wobbles back."""
    k = seg(f, [(0, 0), (2, 1), (5, 1), (15, 0)])
    wob = math.sin(f * 0.85) * bump(f, 2, 15)
    p.Q = nose_down(-10 * k) @ roll(5 * wob)
    p.T = Vector((0, 0.35 * k, 0))
    legs(p, -6 * k, 4 * k)
    p.r("Head", nose_down(-24 * k) @ yaw(10 * wob))
    p.r("Jaw", nose_down(25 * k))
    p.r("Comb", nose_down(20 * k) @ roll(-10 * wob))
    p.r("Wattle", nose_down(26 * k))
    wings(p, 40 * k)
    p.r("Tail", q(X, 18 * k))


# Beaten, it rolls onto its right side, on its folded wing, head and feet laid on the ground: the knockout every boss
# shares (art/pets/bossclips.py, "knocked out"), so it lies ON the ground and its body keeps still (the user,
# 2026-12-04). (On its back its round body hid everything: on its side it reads as a chicken.)
exec(open("art/pets/bossclips.py").read(), globals())
BODY = dict(kind="biped", legs=LEGS, arms=("WingL", "WingR"), head="Head", jaw="Jaw", tail="Tail",
            floppy=("Comb", "Wattle"), ko="side", bears=("WingR",), ko_fold=0.0, ko_top=25.0)
defeated, dizzy, shakeoff = make_defeated(BODY), make_dizzy(BODY), make_shakeoff(BODY)


CLIPS = [
    ("Idle", 36, idle),
    ("Rest", 96, rest),
    ("Wake", 45, wake),
    ("Walk", 20, walk),
    ("Peck", 40, peck),
    ("Peck3", 62, peck3),
    ("Flap", 58, flap),
    ("Stomp", 64, stomp),
    ("Hit", 16, hit),
    ("Defeated", 60, defeated),
    ("Dizzy", 48, dizzy),
    ("ShakeOff", 74, shakeoff),
]
