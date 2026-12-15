"""Duckling clips. Parts: Body (root), Head, Pail (the beach pail it wears), WingL / WingR, FootL / FootR, Tail.

  Idle    a springy bob from foot to foot, wings fluttering, tail wagging, the pail rocking a beat behind its head
  Idle 2  looks left, looks right, then stretches up on its toes and flaps as fast as it can, beak in the air
  Walk    a hurried waddle, rolling wide, with the tail swinging the other way
  Reveal  its gag (docs/BIOMES.md: "the pail drops over its eyes"), three beats: a proud hop, and the pail falls down
          over its eyes; it runs a blind circle flapping; a toss of the head throws the pail up, it turns over in the
          air and lands back on its head, ta-da"""


def feet(p, l=0.0, r=0.0):
    level(p, "FootL", q(X, -l))
    level(p, "FootR", q(X, -r))


def wings(p, up):
    lift(p, "WingL", up)
    lift(p, "WingR", up)


def pail(p, up=0.0, tip=0.0, turn=0.0, fwd=0.0):
    p.t("Pail", z=up, y=-fwd)
    p.r("Pail", yaw(turn) @ roll(tip))


def idle(p, f, T=32):
    ph = f / T
    b = hops(ph, 2, 3)
    s = wave(ph, 2.6)
    p.Q = roll(5 * s)
    p.hop = 0.1 * b
    feet(p)
    p.r("Head", roll(-12 * wave(ph, 2.6, 0.08)) @ nose_down(-5 * b))
    wings(p, 8 + 30 * b)
    p.r("Tail", yaw(22 * math.sin(2 * TAU * ph)))
    pail(p, 0.05 * hops(ph - 0.12, 2, 2), 7 * wave(ph, 2.0, 0.2))


def idle2(p, f, T=80):
    look = seg(f, [(0, 0), (5, 1), (14, 1), (18, -1), (28, -1), (32, 0)])
    up = seg(f, [(34, 0), (40, 1), (64, 1), (70, 0)])
    fl = up * abs(math.sin(f * 0.8))
    p.Q = nose_down(-9 * up)
    p.hop = 0.28 * fl
    feet(p, -14 * up, -14 * up)
    p.r("Head", yaw(40 * look) @ roll(8 * look) @ nose_down(-22 * up))
    wings(p, 8 + 86 * fl)
    p.r("Tail", yaw(20 * look) @ nose_down(-14 * up))
    pail(p, 0.07 * fl, 5 * look)


def walk(p, f, T=14):
    ph = f / T
    s = math.sin(TAU * ph)
    p.Q = roll(10 * snap(s, 1.8)) @ yaw(-7 * s)
    p.hop = 0.09 * abs(s) ** 1.5
    feet(p, 32 * max(0.0, -s), 32 * max(0.0, s))
    p.r("Head", roll(-8 * s) @ yaw(6 * s))
    wings(p, 12 + 16 * abs(s))
    p.r("Tail", yaw(-26 * math.sin(TAU * (ph - 0.2))))
    pail(p, 0.03 * abs(s), 6 * math.sin(TAU * (ph - 0.15)))


def reveal(p, f, T=100):
    hop1 = bump(f, 3, 15)
    drop = seg(f, [(13, 0), (17, 1), (58, 1), (62, 0)])
    blind = seg(f, [(18, 0), (22, 1), (54, 1), (58, 0)])
    run = seg(f, [(22, 0), (56, 1)])
    toss = bump(f, 56, 70)
    air = bump(f, 59, 82)
    proud = seg(f, [(78, 0), (83, 1), (94, 1), (100, 0)])
    step = blind * math.sin(f * 0.9)
    p.Q = nose_down(-8 * hop1 + 8 * blind - 6 * toss - 6 * proud) @ roll(7 * step)
    circle(p, 360 * run, 0.75)
    p.hop = 0.6 * hop1 + 0.1 * blind * abs(step) + 0.25 * toss + 0.3 * bump(f, 80, 90)
    feet(p, 36 * max(0.0, step), 36 * max(0.0, -step))
    p.r("Head", nose_down(-10 * hop1 + 10 * blind - 40 * toss - 10 * proud) @ roll(9 * blind * math.sin(f * 0.45)))
    wings(p, 10 + 60 * hop1 + blind * (30 + 44 * abs(math.sin(f * 0.9))) + 70 * toss + 92 * proud)
    p.r("Tail", yaw(20 * step) @ nose_down(-16 * proud))
    pail(p, -1.0 * drop + 2.2 * air, 14 * air * math.sin(f * 0.5), 360 * seg(f, [(60, 0), (80, 1)]), 0.2 * drop)


CLIPS = [("Idle", 32, idle), ("Idle 2", 80, idle2), ("Walk", 14, walk), ("Reveal", 100, reveal)]
