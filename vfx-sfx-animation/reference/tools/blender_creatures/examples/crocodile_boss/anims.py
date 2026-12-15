"""Crocodile clips. Parts: Body (root), Head, Jaw (lower jaw), Lily (the lily pad on its back), LegFL LegFR LegBL LegBR,
Tail, Tail2. 30 frames a second.

The shared clips are art/pets/bossclips.py's, except Rest: it sleeps flat on its belly, legs splayed, chin on the
ground. A lost fight leaves it flipped belly-up (ko "over"). Its attacks, each wind-up long enough to read (the only
warning: no red circles), then fast. The hit frames are what the server times its hits by (config/economy.json
bosses.crocodile; keep them in step):

  Chomp     crouches, jaws gaping (0-14), lunges (15-24: the server's leap) and snaps shut on 24
  DeathRoll crouches (0-12), rolls over twice (12-36): hits on 20 and 30
  TailSlam  lifts its tail high (0-18) and slams it down on 22: a ring of mud runs out (jump it)
  Geysers   rears its head, jaws wide (0-14), slams its chin into the mud on 20: mud bombs come down"""
exec(open("art/pets/bossclips.py").read(), globals())

BODY = dict(kind="quad", legs=("LegFL", "LegFR", "LegBL", "LegBR"), arms=(), head="Head", jaw="Jaw", tail="Tail",
            tail2="Tail2", floppy=("Lily",), ko="over", ko_tuck={"Lily": (0, 0, -1.25)})
LEGS = BODY["legs"]


def splay(p, k):
    """The legs spread out flat to the sides by k (lying on its belly)."""
    for n in LEGS:
        side = 1.0 if n.endswith("L") else -1.0
        level(p, n, q(Y, -side * 70 * k))


def rest(p, f, T=96):
    ph = f / T
    br = math.sin(TAU * ph)
    p.shut = 1.0
    p.free = set(LEGS)
    splay(p, 1.0)
    p.Q = nose_down(1.0 * br)
    p.r("Head", nose_down(4 + 1.5 * br))
    jaw_open(p, BODY, 0)
    tail_sway(p, BODY, 18 + 2 * br, 2)
    p.r("Lily", roll(2 * math.sin(TAU * ph + 0.6)))


def chomp(p, f, T=48):
    crouch = seg(f, [(0, 0), (12, 1), (15, 1), (18, 0)])
    gape = seg(f, [(0, 0), (12, 1), (22, 1), (24, 0)])
    lunge = bump(f, 14, 28)
    shake = math.sin((f - 26) * 1.2) * bump(f, 26, 44)
    p.Q = nose_down(8 * crouch - 6 * lunge) @ roll(4 * shake)
    p.T = Vector((0, 0.6 * crouch, 0))
    p.hop = 0.5 * bump(f, 15, 26)
    legs_swing(p, BODY, 0.25 * lunge, 34 * lunge)
    p.r("Head", nose_down(-26 * gape + 6 * crouch) @ yaw(14 * shake))
    jaw_open(p, BODY, 46 * gape)
    tail_sway(p, BODY, 16 * shake, -10 * crouch)
    p.r("Lily", roll(8 * shake) @ nose_down(10 * lunge))


def deathroll(p, f, T=56):
    crouch = seg(f, [(0, 0), (10, 1), (13, 0)])
    turn = seg(f, [(12, 0), (36, 720)])
    settle = bump(f, 36, 50)
    p.Q = roll(turn) @ nose_down(6 * crouch)
    p.hop = 0.3 * bump(f, 12, 36)
    for n in LEGS:
        swing(p, n, 0, 30 * bump(f, 12, 36))
    p.r("Head", nose_down(-10 * crouch + 8 * settle))
    jaw_open(p, BODY, 30 * crouch + 20 * bump(f, 14, 34) + 26 * settle)
    tail_sway(p, BODY, 20 * math.sin(f * 0.5) * bump(f, 12, 40))
    p.r("Lily", roll(-10 * settle))


def tailslam(p, f, T=50):
    lift_ = seg(f, [(0, 0), (16, 1), (19, 1), (23, 0)])
    hit = bump(f, 21, 34)
    p.Q = nose_down(10 * lift_ - 8 * hit)
    p.hop = 0.4 * bump(f, 20, 30)
    legs_rest(p, BODY)
    p.r("Tail", q(X, 55 * lift_ - 12 * hit))
    p.r("Tail2", q(X, 35 * lift_ - 20 * hit))
    p.r("Head", nose_down(-12 * lift_ + 10 * hit))
    jaw_open(p, BODY, 20 * lift_ + 30 * hit)
    p.r("Lily", nose_down(-12 * hit) @ roll(6 * math.sin(f * 0.9) * hit))


def geysers(p, f, T=54):
    rear = seg(f, [(0, 0), (14, 1), (17, 1), (20, 0)])
    slam = bump(f, 19, 34)
    tremble = math.sin(f * 1.1) * bump(f, 6, 18)
    p.Q = nose_down(-10 * rear + 10 * slam) @ roll(2 * tremble)
    p.hop = 0.2 * bump(f, 19, 28)
    legs_rest(p, BODY)
    p.r("Head", nose_down(-32 * rear + 16 * slam) @ yaw(4 * tremble))
    jaw_open(p, BODY, 44 * rear + 10 * slam)
    tail_sway(p, BODY, 10 * tremble, -14 * rear + 12 * slam)
    p.r("Lily", roll(8 * tremble) @ nose_down(-10 * slam))


CLIPS = [c for c in shared_clips(BODY) if c[0] != "Rest"] + [
    ("Rest", 96, rest),
    ("Chomp", 48, chomp),
    ("DeathRoll", 56, deathroll),
    ("TailSlam", 50, tailslam),
    ("Geysers", 54, geysers),
]
