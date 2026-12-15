# Skill copy: EXAMPLE: a block giant's clips, with the alpha's Wake, Warn, Kick and Flee. Clips are taught in ../vfx-sfx-animation.
# From Roll Up Animals (its animal pipeline began in Unbox An Animal, which took it from Steal a Ride).
# Run: exec'd by build_block_pet.py
# Comments below cite the reference game's own BIBLE.md, CLAUDE.md, docs and build steps; the rules they stand
# for are in this skill's manual/14-models-block.md, 15-models-meshy.md and 16-studs-color-texture.md.
"""Big Stomp clips (a block giant, the Savanna's alpha). Parts: Body (root), Head, EarL / EarR (huge, out to the
sides: they flap about a hinge at the head), Trunk1 / Trunk2 / Trunk3 (the trunk, three jointed pieces, the last with
its curl), LegFL / LegFR / LegBL / LegBR, Tail. The alpha's clips keep Big Cluck's timing (config alphas.clips: Wake
3.2 s, Warn 2.0 s with its stomps on frames 28 and 40 as Client/Game/AlphaView shakes the ground, Kick 2.4 s with the
hit at 1.73 s, frame 52).

  Idle    weight from foot to foot, ears fanning slowly, the trunk swaying a beat behind, tail swishing
  Idle 2  lifts his trunk high and waves it, ears out wide, then lowers it and gives his head a shake
  Walk    a heavy, swaggering stomp, ears flapping with each step, the trunk swinging
  Stuck   on a ball: legs paddling, trunk flailing, ears flapping, head looking about
  Reveal  his special move, the trumpet stomp: rears up on his back legs with his trunk high, lands with a stomp and
          shakes his ears
  Wake    asleep on his belly, legs out, eyes shut, trunk curled; his eyes open, he heaves himself up, shakes his head
  Warn    rears with his trunk up and ears spread, comes down in a stomp (frame 28), again (frame 40), and glares
  Kick    the trunk swing: he draws his trunk back round to his right, then swings it across to his left in a great
          sweep, the hit on frame 52, and follows through
  Flee    runs for it, ears flat back, trunk up in a panic, looking back over his shoulder"""


def legs(p, fl, fr, bl, br):
    level(p, "LegFL", q(X, -fl))
    level(p, "LegFR", q(X, -fr))
    level(p, "LegBL", q(X, -bl))
    level(p, "LegBR", q(X, -br))


def ears(p, l, r=None):
    """Degrees each ear is swept back about its hinge (negative fans it forward)."""
    p.r("EarL", yaw(l))
    p.r("EarR", yaw(-(l if r is None else r)))


def trunk(p, up1=0.0, up2=0.0, up3=0.0, side=0.0, lag=0.6):
    """up: degrees each piece swings forward and up from hanging; side: degrees the whole trunk swings toward his
    right (negative: his left), the lower pieces a little more (a whip)."""
    p.r("Trunk1", roll(side) @ nose_down(-up1))
    p.r("Trunk2", roll(side * lag * 0.5) @ nose_down(-up2))
    p.r("Trunk3", roll(side * lag * 0.35) @ nose_down(-up3))


def tail(p, swish=0.0, up=0.0):
    p.r("Tail", yaw(swish) @ nose_down(up))


def idle(p, f, T=66):
    ph = f / T
    s = math.sin(TAU * ph)
    b = hops(ph, 2, 3)
    p.Q = roll(1.5 * s) @ nose_down(0.8 * b)
    p.hop = 0.03 * b
    legs(p, 0, 0, 0, 0)
    p.r("Head", nose_down(2 * b) @ roll(-2 * math.sin(TAU * (ph - 0.1))))
    ears(p, 8 + 8 * math.sin(2 * TAU * (ph - 0.15)))
    trunk(p, 8 + 4 * math.sin(TAU * (ph - 0.2)), 4, 6 + 4 * math.sin(TAU * (ph - 0.3)), 8 * math.sin(TAU * (ph - 0.25)))
    tail(p, 18 * wave(ph, 1.8, 0.3))


def idle2(p, f, T=90):
    up = seg(f, [(0, 0), (12, 1), (50, 1), (62, 0), (90, 0)])
    w = math.sin((f - 12) / 10.0 * TAU) * bump(f, 12, 56)
    shake = bump(f, 64, 82)
    sh = math.sin((f - 64) / 3.0 * TAU) * shake
    p.Q = nose_down(-4 * up)
    p.hop = 0.04 * shake
    legs(p, 0, 0, 0, 0)
    p.r("Head", nose_down(-8 * up) @ roll(8 * sh))
    ears(p, -24 * up + 22 * sh, -24 * up - 22 * sh)
    trunk(p, 70 * up, 40 * up, 30 * up + 10 * w, 14 * w + 10 * sh)
    tail(p, 20 * math.sin(f / 18.0 * TAU), 10 * up)


def walk(p, f, T=24):
    ph = f / T
    s = math.sin(TAU * ph)
    c = math.sin(TAU * (ph - 0.25))
    b = hops(ph, 2, 1.5)
    p.Q = nose_down(1.5 * math.sin(2 * TAU * ph)) @ roll(3 * s)
    p.hop = 0.12 * b
    legs(p, 20 * s, -20 * s, -20 * c, 20 * c)
    p.r("Head", nose_down(-2 + 3 * math.sin(2 * TAU * (ph - 0.1))) @ yaw(4 * s))
    ears(p, 10 + 12 * math.sin(2 * TAU * (ph - 0.2)))
    trunk(p, 10 + 6 * math.sin(2 * TAU * (ph - 0.25)), 6, 8, 12 * math.sin(TAU * (ph - 0.3)))
    tail(p, 16 * math.sin(TAU * (ph - 0.3)))


def stuck(p, f, T=32):
    ph = f / T
    k = math.sin(2 * TAU * ph)
    p.Q = roll(2.5 * math.sin(TAU * ph))
    legs(p, 22 * k, -22 * k, -22 * k, 22 * k)
    p.r("Head", yaw(16 * wave(ph, 2.0)) @ nose_down(-6 * abs(math.sin(TAU * ph))))
    ears(p, 6 + 22 * math.sin(2 * TAU * (ph - 0.1)), 6 + 22 * math.sin(2 * TAU * (ph - 0.2)))
    trunk(p, 40 + 20 * math.sin(2 * TAU * ph), 20, 20 + 15 * math.sin(2 * TAU * (ph - 0.2)), 18 * math.sin(TAU * (ph - 0.1)))
    tail(p, 24 * math.sin(2 * TAU * (ph - 0.15)), 10)


def reveal(p, f, T=96):
    rear = seg(f, [(0, 0), (6, -0.15), (16, 1), (38, 1), (46, 0)])
    land = bump(f, 46, 54)
    shake = bump(f, 52, 76)
    sh = math.sin((f - 52) / 3.0 * TAU) * shake
    happy = bump(f, 76, 94)
    toot = math.sin((f - 16) / 5.0 * TAU) * bump(f, 16, 40)
    p.Q = nose_down(-24 * rear + 3 * land) @ roll(4 * happy * math.sin((f - 76) / 9.0 * TAU))
    p.hop = 0.12 * land + 0.08 * happy
    legs(p, 26 * rear, 26 * rear, -18 * rear, -18 * rear)
    p.r("Head", nose_down(-6 * rear + 4 * land) @ roll(8 * sh))
    ears(p, -26 * rear + 26 * sh, -26 * rear - 26 * sh)
    trunk(p, 60 * rear, 50 * rear, 40 * rear + 8 * toot, 6 * toot + 8 * sh)
    tail(p, 26 * sh, 20 * rear)


def wake(p, f, T=96):
    sleep = seg(f, [(0, 1), (24, 1), (60, 0)])
    eyes = seg(f, [(0, 1), (14, 1), (18, 0.6), (22, 1), (28, 0)])          # a heavy blink, then open
    shake = bump(f, 62, 84)
    sh = math.sin((f - 62) / 3.0 * TAU) * shake
    stretch = bump(f, 40, 62)
    p.shut = eyes
    p.Q = nose_down(6 * sleep - 4 * stretch)
    p.hop = 0.04 * shake
    legs(p, 80 * sleep, 80 * sleep, -80 * sleep, -80 * sleep)
    p.r("Head", nose_down(12 * sleep - 8 * stretch) @ roll(10 * sh))
    ears(p, 30 * sleep + 24 * sh, 30 * sleep - 24 * sh)
    trunk(p, 64 * sleep + 30 * stretch, 30 * sleep + 20 * stretch, 50 * sleep + 30 * stretch, 6 * sh)
    tail(p, 14 * sh, -10 * sleep)


def warn(p, f, T=60):
    rear = seg(f, [(0, 0), (10, 1), (24, 1), (28, 0), (31, 0), (35, 0.6), (40, 0), (60, 0)])
    stomp = bump(f, 28, 32) + bump(f, 40, 44)
    glare = seg(f, [(40, 0), (46, 1), (60, 1)])
    toot = math.sin(f / 4.0 * TAU) * bump(f, 8, 26)
    p.Q = nose_down(-18 * rear + 4 * glare)
    p.hop = 0.1 * stomp
    legs(p, 30 * rear, 30 * rear, -10 * rear, -10 * rear)
    p.r("Head", nose_down(-8 * rear + 6 * glare) @ roll(4 * toot))
    ears(p, -30 * rear - 20 * glare + 20 * stomp)
    trunk(p, 70 * rear + 20 * glare, 50 * rear + 10 * glare, 40 * rear + 8 * toot, 4 * toot)
    tail(p, 20 * stomp, 30 * rear)


def kick(p, f, T=72):
    aim = seg(f, [(0, 0), (8, 1), (60, 1), (72, 0)])
    wind = seg(f, [(8, 0), (36, 1), (42, 1), (52, -1), (58, -1.15), (64, -0.6), (72, 0)])
    lunge = seg(f, [(38, 0), (52, 1), (60, 1), (72, 0)])
    up = seg(f, [(8, 0), (30, 1), (60, 1), (72, 0)])
    p.Q = yaw(-10 * wind) @ nose_down(3 * aim - 2 * up)
    p.T = Vector((0, -1.2 * lunge, 0))
    p.hop = 0.05 * bump(f, 50, 56)
    legs(p, 10 * lunge, 10 * lunge, -6 * lunge, -6 * lunge)
    p.r("Head", yaw(-14 * wind) @ nose_down(-6 * up))
    ears(p, -16 * aim + 20 * max(0.0, -wind), -16 * aim + 20 * max(0.0, wind))
    trunk(p, 30 + 40 * up, 24 * up, 20 * up, 55 * wind, 0.9)
    tail(p, 24 * wind, 16 * aim)


def flee(p, f, T=18):
    ph = f / T
    s = math.sin(TAU * ph)
    b = hops(ph, 2, 1.4)
    p.Q = nose_down(4) @ roll(3 * s)
    p.hop = 0.3 * b
    legs(p, 34 * s, -34 * s, -34 * s, 34 * s)
    p.r("Head", yaw(22) @ nose_down(-6))                        # looking back over his shoulder
    ears(p, 34 + 10 * math.sin(2 * TAU * ph))                   # flat back
    trunk(p, 60 + 15 * math.sin(2 * TAU * ph), 30, 30 + 20 * math.sin(2 * TAU * (ph - 0.2)), 16 * s)
    tail(p, 20 * s, 30)


CLIPS = [("Idle", 66, idle), ("Idle 2", 90, idle2), ("Walk", 24, walk), ("Stuck", 32, stuck), ("Reveal", 96, reveal),
         ("Wake", 96, wake), ("Warn", 60, warn), ("Kick", 72, kick), ("Flee", 18, flee)]
