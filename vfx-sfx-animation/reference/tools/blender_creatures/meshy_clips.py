"""The four clips every Legendary-or-rarer animal has (run by art/pets/build_meshy_pet.py, which supplies the Pose and
the helpers). One set serves every animal: p.r(bone, turn) is ignored on an animal without that bone.

The rules (the user, 2026-11-30: "make the animations subtle and not too much so that there is no weird stretching";
of a version that only rocked the whole model: "rocking like a solid piece looks bad"; and of the one after it, seen in
the game: "animated a tiny bit more they look too stiff in the game just barely more"):
  - the BONES do the moving: the head turns and nods, the chest breathes, the legs step, ears, wings and arms follow late,
    the tail sways. The body as a whole only rises and settles a hair
  - every turn is small: head 13 degrees at most, a leg 11, the tail 12, ears and wings 9, the chest 2. The skin bends
    over a wide band, and the builder measures every edge on every frame and says so if one stretches
  - slow, and nothing snaps, except an eyelid: a blink is two frames down, one shut, three up
  - the face is never still for long: it blinks, glances before it turns its head, narrows its eyes when it is happy

  Idle    two slow breaths; a blink; the eyes glance off to one side and come back with a blink; a soft happy squint
  Idle 2  looks round: the eyes go first, then the head; holds; the other side; back, a big warm smile of the eyes
  Walk    the legs step in turn (opposite corners together on four legs), a light bob, a small nod, the tail swings;
          one blink every other stride
  Reveal  one of four, chosen in the animal's pet.json ("reveal"): eyes squeezed shut, then wide with surprise, then
          delighted; each ends with the head tipped to one side and a wink
            spin   one hop with a slow full turn in the air, lands, lifts its head
            bow    lowers its head in a slow bow, lifts it, one small hop
            sway   its head sways slowly to one side and the other, one small hop
            hops   three small hops, each a little higher, looking to one side then the other
The game moves the animal along the ground during Walk; the clips all stay on the spot."""

ORDER4 = (("LegFL", 0.0), ("LegBR", 0.0), ("LegFR", 0.5), ("LegBL", 0.5))
ORDER2 = (("LegL", 0.0), ("LegR", 0.5))
BLINK = (0.55, 1.0, 1.0, 0.72, 0.36, 0.12)   # frame by frame: down fast, up slower
LIVE = float(CFG.get("live", 1.0))           # a whole animal's movement, up or down (a heavy one: 0.8)


# ---------------------------------------------------------------------------------------------- the face
def blinks(p, f, *starts):
    for s in starts:
        i = int(f - s)
        if 0 <= i < len(BLINK):
            p.blink(BLINK[i])


def happy(p, k):
    """Eyes narrowed by a smile: the lower lids ride up, the upper ones come down a little."""
    p.face(up=0.30 * k, lo=0.62 * k, meet=-2.0)


def squeeze(p, k):
    """Screwed up tight, arched."""
    p.face(up=k, lo=k, meet=6.0)


def wide(p, k):
    p.face(up=-0.34 * k, lo=-0.22 * k)


def sleepy(p, k):
    p.face(up=0.52 * k, lo=0.10 * k)


def angry(p, k):
    p.face(up=0.30 * k, lo=0.18 * k, tilt=15.0 * k)


def worried(p, k):
    p.face(up=0.16 * k, lo=0.0, tilt=-14.0 * k)


def wink(p, k, side="L"):
    p.face(up=k, lo=k, meet=4.0, side=side)


def _shut(p):
    p.blink(1.0)


FACES = [                                    # for render_face_sheet.py, to look at every face of every animal
    ("rest", lambda p: None), ("half", lambda p: p.blink(0.55)), ("shut", _shut), ("happy", lambda p: happy(p, 1)),
    ("squeeze", lambda p: squeeze(p, 1)), ("wide", lambda p: wide(p, 1)), ("sleepy", lambda p: sleepy(p, 1)),
    ("angry", lambda p: angry(p, 1)), ("worried", lambda p: worried(p, 1)), ("wink", lambda p: (happy(p, 0.7), wink(p, 1))),
    ("look left", lambda p: p.face(look=(9, 0))), ("look right up", lambda p: p.face(look=(-9, 5))),
]


# ---------------------------------------------------------------------------------------------- the body
def breathe(p, ph, n=2, a=0.5):
    b = 0.5 - 0.5 * math.cos(TAU * n * ph)
    p.up = a * b * LIVE
    p.r("Chest", nose_down(-1.0 * b * LIVE))
    p.r("Head", nose_down(0.7 * b * LIVE))


def soft(p, ph, n=1, k=1.0, late=0.12):
    """Whatever hangs off it, a beat late: ears, wings, arms, a trunk, a flame."""
    s = math.sin(TAU * (n * ph - late)) * LIVE * k
    c = math.sin(TAU * (n * ph - late - 0.22)) * LIVE * k
    for side, sg in (("L", 1.0), ("R", -1.0)):
        p.r("Ear" + side, roll(sg * 4.0 * s))
        p.r("Wing" + side, roll(-sg * (3.5 + 3.5 * s)))
        p.r("Arm" + side, q(X, 4.0 * c) @ roll(-sg * (1.5 + 2.0 * s)))
        p.r("Ant" + side, roll(sg * 5.0 * s) @ nose_down(4.0 * c))
    p.r("Trunk", nose_down(4.0 * c) @ roll(3.0 * s))
    p.r("Lantern", nose_down(5.0 * c) @ roll(6.0 * s))
    f_ = 3.0 * n                             # a flame is quicker than anything else
    p.r("Flame", roll(6.0 * math.sin(TAU * f_ * ph)) @ nose_down(5.0 * math.sin(TAU * f_ * ph + 1.3)))
    p.r("Nod", nose_down(3.0 * c) @ yaw(4.0 * s))
    for i in range(6):                       # whatever hangs or stands on it and wobbles by itself: bottles, gongs, tassels
        w = math.sin(TAU * (n * ph - late - 0.17 * i)) * LIVE * k
        p.r("Bob%d" % i, roll(5.0 * w) @ nose_down(3.5 * math.sin(TAU * (n * ph - 0.11 - 0.23 * i)) * LIVE * k))
    for side, sg in (("L", 1.0), ("R", -1.0)):   # a tail of fans opens and closes a little
        p.r("Fan" + side, roll(sg * (1.5 + 3.0 * s)))
    p.r("FanC", nose_down(1.6 * c))
    p.r("Crest", nose_down(3.0 * c) @ roll(2.0 * s))
    p.r("Body1", roll(1.6 * s) @ yaw(1.5 * c))
    p.r("Body2", roll(-2.0 * c) @ yaw(2.0 * s))


def step(p, ph, a=float(CFG.get("step", 11.0))):
    """The legs swing a degrees forward and back, in turn. Without legs the whole animal bobs a little more."""
    for name, late in (ORDER4 if len(LEGS) == 4 else ORDER2):
        p.r(name, q(X, -a * LIVE * math.sin(TAU * (ph + late))))


def specs(p, k):
    """The Polar Bear's sunglasses tipped down his nose (they turn about his ears), so his eyes look over the top."""
    p.r("Glasses", nose_down(13.0 * k))


def idle(p, f, T=180):
    ph = f / T
    breathe(p, ph, 4)
    specs(p, seg(f, [(40, 0), (48, 1), (146, 1), (156, 0)]))
    look = seg(f, [(44, 0), (50, 1), (84, 1), (90, 0)])
    p.r("Head", yaw(4.2 * LIVE * math.sin(TAU * 2 * ph) + 2.5 * seg(f, [(46, 0), (60, 1), (84, 1), (100, 0)]))
        @ nose_down(2.2 * LIVE * math.sin(TAU * 4 * ph + 0.5)) @ roll(1.6 * LIVE * math.sin(TAU * 2 * ph - 0.7)))
    p.r("Chest", roll(0.9 * LIVE * math.sin(TAU * 2 * ph - 0.3)))
    p.r("Tail", yaw(8.0 * LIVE * math.sin(TAU * 2 * ph - 0.6)) @ nose_down(2.0 * math.sin(TAU * 4 * ph)))
    soft(p, ph, 2, 0.9)
    happy(p, 0.62 * seg(f, [(112, 0), (122, 1), (146, 1), (158, 0)]))
    p.face(look=(7.0 * look, 1.5 * look))
    blinks(p, f, 20, 88, 160, 168)


def idle2(p, f, T=150):
    LOOK = [(0, 0), (26, 1), (52, 1), (82, -1), (106, -1), (134, 0)]
    EYE_ = [(2, 0), (8, 1), (50, 1), (56, 0), (60, -1), (104, -1), (112, 0)]
    look = seg(f, LOOK)
    breathe(p, f / T, 3, 0.45)
    specs(p, seg(f, [(4, 0), (12, 1), (128, 1), (140, 0)]))
    p.r("Chest", yaw(1.8 * LIVE * seg(f - 3, LOOK)))
    p.r("Head", yaw(12.0 * LIVE * look) @ roll(-4.0 * LIVE * look) @ nose_down(-2.5 * abs(look)))
    p.r("Tail", yaw(-8.0 * LIVE * seg(f - 7, LOOK)))
    soft(p, f / T, 2, 0.8)
    for side, sg in (("L", 1.0), ("R", -1.0)):   # the ear on the side it listens to pricks up
        p.r("Ear" + side, roll(-sg * 5.0 * LIVE * max(0.0, sg * seg(f - 4, LOOK))))
    wide(p, 0.45 * bump(f, 28, 48) + 0.35 * bump(f, 84, 102))
    if f > 112:
        happy(p, seg(f, [(112, 0), (122, 1), (136, 1), (148, 0)]))
    p.face(look=(8.5 * seg(f, EYE_), 2.0 * abs(seg(f, EYE_))))
    blinks(p, f, 10, 58, 108)


def walk(p, f, T=60):
    ph = f / (T / 2.0)                       # two strides in the loop, so there is room for one blink
    step(p, ph)
    s = math.sin(TAU * ph)
    p.up = (0.9 if LEGS else 1.6) * LIVE * abs(s) ** 1.3
    p.r("Chest", roll(1.3 * LIVE * s) @ nose_down(0.8 * LIVE * math.sin(2 * TAU * ph)))
    p.r("Head", nose_down(3.2 * LIVE * math.sin(2 * TAU * ph - 0.5)) @ roll(-1.8 * LIVE * s))
    p.r("Tail", yaw(9.0 * LIVE * math.sin(TAU * ph - 0.9)))
    soft(p, f / T, 2, 1.1, 0.16)
    for side, sg in (("L", 1.0), ("R", -1.0)):
        p.r("Arm" + side, q(X, 6.0 * LIVE * sg * s))
    blinks(p, f, 22)


def tilt(f, a, b, deg=9.0):
    """The head tipped to one side and back: how every Reveal ends."""
    return roll(deg * seg(f, [(a, 0), (a + 8, 1), (b - 8, 1), (b, 0)]))


def wag(p, f, a, b, deg=11.0):
    p.r("Tail", yaw(deg * LIVE * math.sin((f - a) * 0.42) * seg(f, [(a, 0), (a + 6, 1), (b - 6, 1), (b, 0)])))


def flutter(p, f, a, b, k=1.0):
    """Ears, wings and arms thrown up once and shaken out."""
    up = seg(f, [(a, 0), (a + 7, 1), (b - 10, 0.35), (b, 0)]) * k
    s = math.sin((f - a) * 0.55) * up
    for side, sg in (("L", 1.0), ("R", -1.0)):
        p.r("Ear" + side, roll(sg * (-5.0 * up + 3.0 * s)))
        p.r("Wing" + side, roll(-sg * (6.0 * up + 4.0 * s)))
        p.r("Arm" + side, roll(-sg * (6.0 * up + 2.5 * s)))
        p.r("Ant" + side, roll(sg * (4.0 * s)) @ nose_down(-6.0 * up))
    p.r("Trunk", nose_down(-7.0 * up + 2.0 * s))
    p.r("Crest", nose_down(-4.0 * up))
    for side, sg in (("L", 1.0), ("R", -1.0)):
        p.r("Fan" + side, roll(sg * (5.0 * up + 2.0 * s)))
    for i in range(6):
        p.r("Bob%d" % i, roll(5.0 * math.sin((f - a) * 0.5 + i) * up))


def arrive(p, f, pop, end=96):
    """The face of a Reveal: screwed shut in the crate, wide at `pop`, delighted, a wink at the end."""
    if f < pop + 4:
        squeeze(p, 1 - seg(f, [(pop - 2, 0), (pop + 3, 1)]))
    elif f < pop + 22:
        wide(p, seg(f, [(pop + 3, 0), (pop + 6, 1), (pop + 16, 1), (pop + 22, 0)]))
    else:
        happy(p, 0.9 * seg(f, [(pop + 22, 0), (pop + 30, 1), (end - 12, 1), (end, 0)]))
        k = seg(f, [(end - 26, 0), (end - 23, 1), (end - 14, 1), (end - 9, 0)])
        if k > 0:
            p.blink(k, "L")
    blinks(p, f, pop + 20)
    specs(p, seg(f, [(pop, 0), (pop + 6, 1), (end - 10, 1), (end, 0)]))


def reveal_spin(p, f):
    p.up = hop(f, 8, 40, 7.0)
    p.spin = 360 * seg(f, [(8, 0), (40, 1)])
    p.r("Chest", nose_down(1.6 * bump(f, 0, 12) - 1.6 * bump(f, 14, 36) + 1.8 * bump(f, 38, 56)))
    p.r("Head", nose_down(5.0 * bump(f, 0, 12) - 8.0 * bump(f, 40, 62)) @ tilt(f, 62, 92))
    wag(p, f, 44, 90)
    flutter(p, f, 10, 52)
    flutter(p, f, 58, 92, 0.6)
    arrive(p, f, 10)


def reveal_bow(p, f):
    p.r("Chest", nose_down(1.8 * seg(f, [(4, 0), (24, 1), (36, 1), (50, 0)])))
    p.r("Head", nose_down(12.0 * seg(f, [(4, 0), (22, 1), (34, 1), (48, 0)])) @ tilt(f, 66, 94))
    p.up = hop(f, 48, 64, 4.0)
    wag(p, f, 50, 92)
    flutter(p, f, 44, 78)
    arrive(p, f, 36)


def reveal_sway(p, f):
    s = math.sin(TAU * f / 48.0) * seg(f, [(0, 0), (6, 1), (42, 1), (48, 0)])
    p.r("Chest", roll(1.8 * s))
    p.r("Head", roll(9.0 * s) @ tilt(f, 68, 94))
    p.up = hop(f, 50, 66, 4.0)
    wag(p, f, 4, 60)
    flutter(p, f, 46, 84)
    arrive(p, f, 12)


def reveal_hops(p, f):
    p.up = hop(f, 6, 22, 2.6) + hop(f, 24, 42, 3.6) + hop(f, 44, 64, 4.8)
    look = seg(f, [(6, 0), (22, 1), (42, -1), (64, 0)])
    p.r("Chest", yaw(1.6 * look))
    p.r("Head", yaw(11.0 * look) @ tilt(f, 66, 94))
    wag(p, f, 6, 70)
    flutter(p, f, 8, 40)
    flutter(p, f, 44, 78)
    arrive(p, f, 10)
    if 14 <= f <= 64:
        p.face(look=(7.0 * look, 0))


REVEALS = {"spin": reveal_spin, "bow": reveal_bow, "sway": reveal_sway, "hops": reveal_hops}
CLIPS = [("Idle", 180, idle), ("Idle 2", 150, idle2), ("Walk", 60, walk), ("Reveal", 96, REVEALS[REVEAL])]
