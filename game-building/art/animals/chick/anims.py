# Skill copy: EXAMPLE: the Chick's clips (Idle, Idle 2, Walk, Stuck, Reveal). Clips are taught in ../vfx-sfx-animation.
# From Roll Up Animals (its animal pipeline began in Unbox An Animal, which took it from Steal a Ride).
# Run: exec'd by build_block_pet.py
# Comments below cite the reference game's own BIBLE.md, CLAUDE.md, docs and build steps; the rules they stand
# for are in this skill's manual/14-models-block.md, 15-models-meshy.md and 16-studs-color-texture.md.
"""Chick clips (run by art/animals/build_block_pet.py, which supplies Pose and the helpers in blockanim.py).
Parts: Body (root), Head, Shell (the eggshell cap, on the head), WingL / WingR, FootL / FootR, Tail.

  Idle    a springy bob from foot to foot, head tilting a beat late, the shell rocking later still, wings fluttering
  Idle 2  leans in and pecks the ground three times, then looks left and right
  Walk    a hurried little waddle, tail swinging the other way
  Stuck   on a ball: feet paddling, wings flapping, head looking about (BIBLE.md 8: it keeps wriggling there)
  Reveal  its special move, the flutter-hop: a crouch, a jump, it flaps so hard it hangs in the air, then plops down
          and bounces, with a happy tilt of the head"""


def feet(p, l=0.0, r=0.0):
    level(p, "FootL", q(X, -l))
    level(p, "FootR", q(X, -r))


def wings(p, left, right=None):
    lift(p, "WingL", left)
    lift(p, "WingR", left if right is None else right)


def shell(p, tip=0.0, nod=0.0, up=0.0):
    p.r("Shell", roll(tip) @ nose_down(nod))
    if up:
        p.t("Shell", z=up)


def tail(p, wag=0.0):
    level(p, "Tail", roll(wag))


def idle(p, f, T=32):
    ph = f / T
    s = wave(ph, 2.6)
    b = hops(ph, 2, 3)
    p.Q = roll(6 * s)
    p.hop = 0.06 * b
    feet(p)
    p.r("Head", roll(-10 * wave(ph, 2.6, 0.08)) @ nose_down(4 * b))
    shell(p, tip=-8 * wave(ph, 2.6, 0.16))
    wings(p, 8 + 26 * b)
    tail(p, 14 * wave(2 * ph, 2.0, 0.2))


def idle2(p, f, T=64):
    bend = seg(f, [(0, 0), (4, 1), (30, 1), (36, 0), (64, 0)])
    peck = sum(bump(f, a, a + 7, 0.8) for a in (6, 14, 22))
    look = seg(f, [(36, 0), (40, 1), (47, 1), (51, -1), (58, -1), (62, 0)])
    p.Q = nose_down(12 * bend + 6 * peck)
    p.hop = 0.05 * abs(look)
    feet(p)
    p.r("Head", yaw(30 * look) @ nose_down(10 * bend + 20 * peck))
    shell(p, nod=-10 * peck)
    wings(p, 8 + 16 * bend - 6 * peck)
    tail(p, 10 * look)


def walk(p, f, T=12):
    ph = f / T
    s = math.sin(TAU * ph)
    b = hops(ph, 2, 1.5)
    p.Q = roll(8 * snap(s, 1.8)) @ yaw(-6 * s)
    p.hop = 0.08 * b
    feet(p, 28 * max(0.0, -s), 28 * max(0.0, s))
    p.r("Head", roll(-7 * snap(math.sin(TAU * (ph - 0.1)), 1.8)) @ nose_down(3 * math.sin(2 * TAU * ph)))
    shell(p, tip=-7 * math.sin(TAU * (ph - 0.2)))
    wings(p, 12 + 16 * b)
    tail(p, -14 * s)


def stuck(p, f, T=24):
    ph = f / T
    kick = math.sin(2 * TAU * ph)
    p.Q = roll(4 * math.sin(TAU * ph))
    feet(p, 30 * max(0.0, kick) + 6, 30 * max(0.0, -kick) + 6)     # toes up: nothing pokes into the ball
    wings(p, 22 + 44 * abs(math.sin(3 * TAU * ph)), 22 + 44 * abs(math.sin(3 * TAU * (ph - 0.08))))
    p.r("Head", yaw(18 * wave(ph, 2.0)) @ roll(8 * math.sin(TAU * (ph - 0.1))))
    shell(p, tip=-6 * math.sin(TAU * (ph - 0.2)))
    tail(p, 14 * math.sin(2 * TAU * (ph - 0.15)))


def reveal(p, f, T=60):
    crouch = seg(f, [(0, 0), (6, 1), (9, 0)])
    air = seg(f, [(8, 0), (14, 1), (36, 1), (44, 0)])           # 1 = hanging in the air
    flutter = math.sin((f - 8) / 2.0 * TAU)
    land = bump(f, 44, 50)
    bounce = bump(f, 50, 56)
    tilt = seg(f, [(50, 0), (54, 1), (58, 1), (60, 0)])
    p.Q = nose_down(-8 * crouch + 5 * land) @ roll(3 * air * flutter)
    p.hop = 1.05 * air + 0.05 * air * flutter + 0.18 * bounce
    dangle = 12 * air * math.sin((f - 8) / 5.0 * TAU)
    feet(p, 10 * crouch + 8 * air + dangle, 8 * air - dangle)
    p.r("Head", nose_down(6 * crouch - 10 * air + 6 * land) @ roll(14 * tilt))
    shell(p, tip=8 * air * math.sin((f - 10) / 6.0 * TAU), up=0.06 * bump(f, 8, 20) + 0.04 * land)
    flap = air * (40 + 38 * abs(flutter))
    wings(p, 8 + 30 * crouch + flap + 30 * tilt)
    tail(p, 20 * air * math.sin((f - 8) / 3.0 * TAU))


CLIPS = [("Idle", 32, idle), ("Idle 2", 64, idle2), ("Walk", 12, walk), ("Stuck", 24, stuck), ("Reveal", 60, reveal)]
