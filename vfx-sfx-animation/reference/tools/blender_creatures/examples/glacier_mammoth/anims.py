"""Glacier Mammoth clips (a block giant: slower and heavier than the small ones, the same snap). Parts: Body (root), Head
(with the tusks), Trunk, TrunkTip, EarL / EarR, LegFL / LegFR, LegBL / LegBR, Tail.

  Idle    a great slow sway, the head swinging its tusks from side to side, the trunk following, ears fanning
  Idle 2  swings its trunk up to sniff the wind, one way, the other, curls the tip, and lets it fall
  Walk    rolls along, one corner at a time, the trunk swinging
  Reveal  three beats: lowers its tusks and sweeps them left and right; stamps, one foot, the other, and both, so that
          everything on it jumps; then head up, trunk up, ears out, and trumpets, shaking"""

LEGS = ("LegFL", "LegFR", "LegBL", "LegBR")


def legs(p, fl=0.0, fr=0.0, bl=0.0, br=0.0):
    for n, a in zip(LEGS, (fl, fr, bl, br)):
        level(p, n, q(X, -a))


def trunk(p, up=0.0, side=0.0, curl=0.0):
    p.r("Trunk", q(X, -up) @ q(Y, side))
    p.r("TrunkTip", q(X, -curl) @ q(Y, side * 0.8))


def ears(p, l, r=None):
    p.r("EarL", yaw(l))
    p.r("EarR", yaw(-(l if r is None else r)))


def idle(p, f, T=64):
    ph = f / T
    s = wave(ph, 1.6)
    b = hops(ph, 2, 2)
    p.Q = roll(2 * s)
    p.hop = 0.04 * b
    legs(p)
    p.r("Head", roll(-5 * wave(ph, 1.6, 0.08)) @ yaw(8 * s) @ nose_down(-2.5 * b))
    trunk(p, 6 + 6 * math.sin(2 * TAU * ph), 14 * math.sin(TAU * (ph - 0.15)), 14 + 12 * math.sin(2 * TAU * (ph - 0.12)))
    ears(p, 26 * bump(f, 4, 22), 26 * bump(f, 34, 52))
    p.r("Tail", q(Y, 20 * math.sin(2 * TAU * (ph - 0.1))))


def idle2(p, f, T=112):
    up = seg(f, [(4, 0), (18, 1), (78, 1), (96, 0)])
    look = seg(f, [(20, 0), (30, 1), (42, 1), (54, -1), (66, -1), (76, 0)])
    sniff = up * (0.5 + 0.5 * math.sin(f * 0.5)) * bump(f, 18, 80, 0.3)
    p.Q = nose_down(-3 * up) @ roll(1.5 * look)
    p.hop = 0.0
    legs(p)
    p.r("Head", nose_down(-9 * up) @ yaw(16 * look))
    trunk(p, 62 * up, 12 * look, 46 * up + 14 * sniff)
    ears(p, 16 * up + 10 * sniff)
    p.r("Tail", q(Y, 14 * look))


def walk(p, f, T=32):
    ph = f / T
    s = math.sin(TAU * ph)
    p.Q = roll(3.5 * s) @ nose_down(1.2 * math.sin(2 * TAU * ph))
    p.hop = 0.06 * abs(s)
    legs(p, 24 * s, -24 * s, -24 * s, 24 * s)
    p.r("Head", nose_down(3 * math.sin(2 * TAU * (ph - 0.08))) @ roll(-3 * s) @ yaw(3 * s))
    trunk(p, 8 + 4 * math.sin(2 * TAU * ph), 14 * math.sin(TAU * (ph - 0.15)), 12)
    ears(p, 10 * abs(s))
    p.r("Tail", q(Y, -18 * math.sin(TAU * (ph - 0.15))))


def reveal(p, f, T=150):
    low = seg(f, [(0, 0), (12, 1), (46, 1), (54, 0)])
    sweep = low * math.sin((f - 10) / 24.0 * TAU)
    a, c, d = bump(f, 52, 64), bump(f, 64, 76), bump(f, 76, 92)
    thud = bump(f, 63, 70) + bump(f, 75, 82) + 1.4 * bump(f, 91, 102)
    call = seg(f, [(94, 0), (104, 1), (134, 1), (146, 0)])
    sh = call * math.sin(f * 0.8)
    p.Q = nose_down(5 * low - 9 * d - 8 * call) @ roll(3 * sweep + 4 * a - 4 * c + 1.2 * sh) @ yaw(5 * sweep)
    p.hop = 0.18 * thud + 0.5 * d
    legs(p, 46 * a + 34 * d, 46 * c + 34 * d, -16 * d, -16 * d)
    p.r("Head", nose_down(16 * low + 6 * thud - 14 * d - 22 * call) @ yaw(22 * sweep) @ roll(5 * sweep + 2 * sh))
    trunk(p, -8 * low + 20 * d + 96 * call + 4 * sh, 12 * sweep, 10 + 10 * thud + 52 * call + 8 * sh)
    ears(p, 12 * low + 24 * d + 44 * call + 6 * sh)
    p.r("Tail", q(Y, 18 * sweep + 14 * sh) @ q(X, 24 * d + 20 * call))


CLIPS = [("Idle", 64, idle), ("Idle 2", 112, idle2), ("Walk", 32, walk), ("Reveal", 150, reveal)]
