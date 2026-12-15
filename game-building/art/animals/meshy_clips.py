# Skill copy: The clips every Meshy animal shares (Idle, Idle 2, Walk, Stuck, Reveal, Flee and the alphas' moves). Clips are taught in ../vfx-sfx-animation.
# From Roll Up Animals (its animal pipeline began in Unbox An Animal, which took it from Steal a Ride).
# Run: exec'd by build_meshy_pet.py
# Comments below cite the reference game's own BIBLE.md, CLAUDE.md, docs and build steps; the rules they stand
# for are in this skill's manual/14-models-block.md, 15-models-meshy.md and 16-studs-color-texture.md.
"""The clips every Meshy giant has (run by art/animals/build_meshy_pet.py, which supplies the Pose and the helpers).
Copied from Unbox An Animal's art/pets/meshy_clips.py (2026-12-11, build step 5b) and changed for Roll Up Animals:
  - the turns are BIBLE.md 9's: head 10 degrees at most, a leg 8, the tail 8 (Unbox allowed 13, 11 and 12). The
    builder measures every bone's turn on every frame and fails the build past them, and measures the stretch
  - a Stuck clip (riding on a ball: a size-5 ball rolls up a giant, BIBLE.md 5.1)
  - for an alpha (pet.json "alpha": true) Wake, Warn, Kick and Flee (BIBLE.md 5.6), the kick chosen by pet.json "kick"
  - a two-legged bird's walk pumps its head (pet.json "bird": true)
One set serves every giant: p.r(bone, turn) is ignored on an animal without that bone.

The rules (Unbox's, the reference game's designer, 2026-11-30: "make the animations subtle and not too much so that there is no weird
stretching"; "rocking like a solid piece looks bad"; "animated a tiny bit more they look too stiff in the game"):
  - the BONES do the moving: the head turns and nods, the chest breathes, the legs step, wings follow late, the tail
    sways. The body as a whole leans a few degrees at most, and only where the move needs it (a peck, a rear, a run)
  - slow, and nothing snaps, except an eyelid and the one blow of a kick; nothing shakes faster than sin(f * 0.9)
  - the face is never still for long: it blinks, glances before it turns its head, narrows its eyes when it is happy

  Idle    two slow breaths; a blink; the eyes glance off to one side and come back; a cocky half-lidded squint
  Idle 2  looks round: the eyes go first, then the head; holds; the other side; back
  Walk    the legs step in turn, a light bob, the head pumps (a bird) or nods, the tail swings; a blink
  Stuck   on a ball: legs paddle, wings flap, the head shakes, the eyes worried and wide by turns (loops)
  Reveal  pet.json "reveal": spin, bow, sway, hops (Unbox's), shimmer (16b), forge (16c), horns and ember (16d), crow (a rooster's: chest out, head back,
          eyes squeezed, a flap and a hop, then a wink)
  Wake    (alpha) asleep in its den on frame 0 (the game may hold that frame while it sleeps), the eyes flicker open,
          the head comes up, a stretch of the wings, a shake, and it settles into Idle's first pose with a scowl
  Warn    (alpha) it rears back, the eyes flash wide then narrow, it stomps twice (left, right): BIBLE.md 5.6's warning
  Kick    (alpha) pet.json "kick": peck_boot (Big Cluck: two pecks, then a boot)
  Flee    (an alpha, and a Legendary or rarer visitor: step 16b) it yelps (eyes wide) and runs: fast steps, leaning forward, wings flapping, head low (loops)
The game moves the animal along the ground during Walk and Flee; the clips all stay on the spot."""

ORDER4 = (("LegFL", 0.0), ("LegBR", 0.0), ("LegFR", 0.5), ("LegBL", 0.5))
ORDER2 = (("LegL", 0.0), ("LegR", 0.5))
BLINK = (0.55, 1.0, 1.0, 0.72, 0.36, 0.12)   # frame by frame: down fast, up slower
LIVE = float(CFG.get("live", 1.0))           # a whole animal's movement, up or down (a heavy one: 0.8)
BIRD = bool(CFG.get("bird", False))
HEAD, LEG, TAIL = 9.6, 7.8, 7.8              # the most each turns, just inside BIBLE.md 9's 10, 8 and 8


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


def cocky(p, k):
    """A bully's half-lidded look: the upper lids low and level, a slight frown."""
    p.face(up=0.42 * k, lo=0.12 * k, tilt=7.0 * k)


def worried(p, k):
    p.face(up=0.16 * k, lo=0.0, tilt=-14.0 * k)


def wink(p, k, side="L"):
    p.face(up=k, lo=k, meet=4.0, side=side)


def _shut(p):
    p.blink(1.0)


FACES = [                                    # for render_face_sheet.py, to look at every face of every animal
    ("rest", lambda p: None), ("half", lambda p: p.blink(0.55)), ("shut", _shut), ("happy", lambda p: happy(p, 1)),
    ("squeeze", lambda p: squeeze(p, 1)), ("wide", lambda p: wide(p, 1)), ("sleepy", lambda p: sleepy(p, 1)),
    ("angry", lambda p: angry(p, 1)), ("worried", lambda p: worried(p, 1)), ("cocky", lambda p: cocky(p, 1)),
    ("wink", lambda p: (happy(p, 0.7), wink(p, 1))),
    ("look left", lambda p: p.face(look=(9, 0))), ("look right up", lambda p: p.face(look=(-9, 5))),
]


# ---------------------------------------------------------------------------------------------- the body
def breathe(p, ph, n=2, a=0.5):
    b = 0.5 - 0.5 * math.cos(TAU * n * ph)
    p.up = a * b * LIVE
    p.r("Chest", nose_down(-1.2 * b * LIVE))
    p.r("Head", nose_down(0.7 * b * LIVE))


def soft(p, ph, n=1, k=1.0, late=0.12):
    """Whatever hangs off it, a beat late: ears, wings, a comb, the tail feathers."""
    s = math.sin(TAU * (n * ph - late)) * LIVE * k
    c = math.sin(TAU * (n * ph - late - 0.22)) * LIVE * k
    for side, sg in (("L", 1.0), ("R", -1.0)):
        p.r("Ear" + side, roll(sg * 4.0 * s))
        p.r("Wing" + side, roll(-sg * (2.0 + 2.5 * s)))
        p.r("Arm" + side, q(X, 4.0 * c) @ roll(-sg * (1.5 + 2.0 * s)))
    p.r("Crest", nose_down(2.5 * c) @ roll(2.5 * s))
    p.r("Wattle", nose_down(-3.0 * c) @ roll(3.0 * s))


def step(p, ph, a=LEG):
    """The legs swing a degrees forward and back, in turn."""
    for name, late in (ORDER4 if len(LEGS) == 4 else ORDER2):
        p.r(name, q(X, -a * LIVE * math.sin(TAU * (ph + late))))


def wings(p, k, flap=0.0):
    """Both wings out from the body by k (0 folded, 1 as far as they go), plus a flap of +-flap."""
    # 0.72: a wing is its own shell lying on the body, and past about 7 degrees its lower edge stands off the body by
    # more than piece_check allows (2 of 100), so every wing move is scaled down to stay under that
    for side, sg in (("L", 1.0), ("R", -1.0)):
        p.r("Wing" + side, roll(-sg * 0.72 * (9.0 * k + flap)))


def tail(p, deg_yaw, deg_up=0.0):
    p.r("Tail", yaw(deg_yaw) @ nose_down(deg_up))


def idle(p, f, T=180):
    ph = f / T
    breathe(p, ph, 4)
    look = seg(f, [(44, 0), (50, 1), (84, 1), (90, 0)])
    p.r("Head", yaw(3.6 * LIVE * math.sin(TAU * 2 * ph) + 2.4 * seg(f, [(46, 0), (60, 1), (84, 1), (100, 0)]))
        @ nose_down(2.0 * LIVE * math.sin(TAU * 4 * ph + 0.5)) @ roll(1.4 * LIVE * math.sin(TAU * 2 * ph - 0.7)))
    p.r("Chest", roll(0.9 * LIVE * math.sin(TAU * 2 * ph - 0.3)))
    tail(p, 6.0 * LIVE * math.sin(TAU * 2 * ph - 0.6), 1.5 * math.sin(TAU * 4 * ph))
    soft(p, ph, 2, 0.9)
    (cocky if CFG.get("alpha") else happy)(p, 0.62 * seg(f, [(112, 0), (122, 1), (146, 1), (158, 0)]))
    p.face(look=(7.0 * look, 1.5 * look))
    blinks(p, f, 20, 88, 160, 168)


def idle2(p, f, T=150):
    LOOK = [(0, 0), (26, 1), (52, 1), (82, -1), (106, -1), (134, 0)]
    EYE_ = [(2, 0), (8, 1), (50, 1), (56, 0), (60, -1), (104, -1), (112, 0)]
    look = seg(f, LOOK)
    breathe(p, f / T, 3, 0.45)
    p.r("Chest", yaw(1.8 * LIVE * seg(f - 3, LOOK)))
    p.r("Head", yaw(8.2 * LIVE * look) @ roll(-3.0 * LIVE * look) @ nose_down(-2.0 * abs(look)))
    tail(p, -6.0 * LIVE * seg(f - 7, LOOK))
    soft(p, f / T, 2, 0.8)
    wide(p, 0.45 * bump(f, 28, 48) + 0.35 * bump(f, 84, 102))
    if f > 112:
        (cocky if CFG.get("alpha") else happy)(p, seg(f, [(112, 0), (122, 1), (136, 1), (148, 0)]))
    p.face(look=(8.5 * seg(f, EYE_), 2.0 * abs(seg(f, EYE_))))
    blinks(p, f, 10, 58, 108)


def walk(p, f, T=60):
    ph = f / (T / 2.0)                       # two strides in the loop, so there is room for one blink
    step(p, ph)
    s = math.sin(TAU * ph)
    p.up = (0.9 if LEGS else 1.6) * LIVE * abs(s) ** 1.3
    p.r("Chest", roll(1.3 * LIVE * s) @ nose_down(0.8 * LIVE * math.sin(2 * TAU * ph)))
    if BIRD:                                 # a bird's head pumps once a step: forward and down, then back
        p.r("Head", nose_down(5.5 * LIVE * math.sin(2 * TAU * ph - 0.9)) @ roll(-1.8 * LIVE * s))
    else:
        p.r("Head", nose_down(3.2 * LIVE * math.sin(2 * TAU * ph - 0.5)) @ roll(-1.8 * LIVE * s))
    tail(p, 6.5 * LIVE * math.sin(TAU * ph - 0.9))
    soft(p, f / T, 2, 1.1, 0.16)
    for side, sg in (("L", 1.0), ("R", -1.0)):
        p.r("Arm" + side, q(X, 6.0 * LIVE * sg * s))
    blinks(p, f, 22)


def stuck(p, f, T=60):
    """Rolled up on a ball: it paddles and flaps to get free. The ball wriggles it too, so this stays small."""
    ph = f / T
    for name, late in (ORDER4 if len(LEGS) == 4 else ORDER2):
        p.r(name, q(X, -LEG * math.sin(TAU * (3 * ph + late))))
    p.r("Head", yaw(7.0 * math.sin(TAU * 2 * ph)) @ nose_down(-3.0 + 2.5 * math.sin(TAU * 4 * ph + 0.6)))
    p.r("Chest", roll(1.6 * math.sin(TAU * 2 * ph - 0.4)))
    wings(p, 0.55, 4.0 * math.sin(TAU * 6 * ph))
    tail(p, 6.0 * math.sin(TAU * 3 * ph - 0.5), -3.0)
    p.r("Crest", roll(4.0 * math.sin(TAU * 2 * ph - 0.8)))
    k = 0.5 + 0.5 * math.sin(TAU * ph)
    worried(p, 0.4 + 0.6 * k)
    wide(p, 0.6 * (1 - k))
    blinks(p, f, 14, 44)


# ---------------------------------------------------------------------------------------------- reveals
def tilt(f, a, b, deg=8.0):
    """The head tipped to one side and back: how every Reveal ends."""
    return roll(deg * seg(f, [(a, 0), (a + 8, 1), (b - 8, 1), (b, 0)]))


def wag(p, f, a, b, deg=7.5):
    p.r("Tail", yaw(deg * LIVE * math.sin((f - a) * 0.42) * seg(f, [(a, 0), (a + 6, 1), (b - 6, 1), (b, 0)])))


def flutter(p, f, a, b, k=1.0):
    """Ears and wings thrown up once and shaken out."""
    up = seg(f, [(a, 0), (a + 7, 1), (b - 10, 0.35), (b, 0)]) * k
    s = math.sin((f - a) * 0.55) * up
    for side, sg in (("L", 1.0), ("R", -1.0)):
        p.r("Ear" + side, roll(sg * (-5.0 * up + 3.0 * s)))
        p.r("Wing" + side, roll(-sg * (8.0 * up + 4.0 * s)))
    p.r("Crest", nose_down(-4.0 * up))


def arrive(p, f, pop, end=96):
    """The face of a Reveal: screwed shut, wide at `pop`, delighted, a wink at the end."""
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
    p.r("Head", nose_down(9.5 * seg(f, [(4, 0), (22, 1), (34, 1), (48, 0)])) @ tilt(f, 66, 94))
    p.up = hop(f, 48, 64, 4.0)
    wag(p, f, 50, 92)
    flutter(p, f, 44, 78)
    arrive(p, f, 36)


def reveal_sway(p, f):
    s = math.sin(TAU * f / 48.0) * seg(f, [(0, 0), (6, 1), (42, 1), (48, 0)])
    p.r("Chest", roll(1.8 * s))
    p.r("Head", roll(8.0 * s) @ tilt(f, 68, 94))
    p.up = hop(f, 50, 66, 4.0)
    wag(p, f, 4, 60)
    flutter(p, f, 46, 84)
    arrive(p, f, 12)


def reveal_hops(p, f):
    p.up = hop(f, 6, 22, 2.6) + hop(f, 24, 42, 3.6) + hop(f, 44, 64, 4.8)
    look = seg(f, [(6, 0), (22, 1), (42, -1), (64, 0)])
    p.r("Chest", yaw(1.6 * look))
    p.r("Head", yaw(8.0 * look) @ tilt(f, 66, 94))
    wag(p, f, 6, 70)
    flutter(p, f, 8, 40)
    flutter(p, f, 44, 78)
    arrive(p, f, 10)
    if 14 <= f <= 64:
        p.face(look=(7.0 * look, 0))


def reveal_shimmer(p, f):
    """(Roll Up Animals, step 16b: the Mirage Jackal) a heat-haze ripple: quick small sways run from the chest to the
    head like air shimmering, it spins once round on the spot, and it ends with a sly head tilt and a wink."""
    s = math.sin(TAU * f / 16.0) * seg(f, [(0, 0), (6, 1), (30, 1), (36, 0)])
    s2 = math.sin(TAU * (f / 16.0 - 0.2)) * seg(f, [(0, 0), (6, 1), (30, 1), (36, 0)])
    p.r("Chest", roll(1.6 * s))
    p.r("Head", roll(7.0 * s2) @ nose_down(-4.0 * bump(f, 36, 48) + 4.0 * bump(f, 66, 80)) @ tilt(f, 70, 94))
    p.up = hop(f, 36, 64, 5.0)
    p.spin = 360 * seg(f, [(38, 0), (62, 1)])
    wag(p, f, 4, 40)
    wag(p, f, 62, 90)
    flutter(p, f, 4, 34, 0.7)
    flutter(p, f, 60, 90)
    arrive(p, f, 6)


def reveal_crow(p, f):
    """A rooster's: it puffs its chest, throws its head back and crows with its eyes squeezed shut, flaps once and
    hops, then a wide look, a cocky squint and a wink."""
    puff = seg(f, [(2, 0), (14, 1), (40, 1), (50, 0)])
    p.Q = nose_down(-4.0 * puff)             # the whole body leans back a little into the crow
    p.r("Chest", nose_down(-5.0 * puff))
    shake = math.sin((f - 18) * 0.8) * bump(f, 18, 40)
    p.r("Head", nose_down(-8.2 * puff + 1.2 * shake) @ tilt(f, 66, 94))
    wings(p, puff * 0.9, 5.0 * math.sin((f - 46) * 0.55) * bump(f, 46, 66))
    tail(p, 0.0, -6.0 * puff)
    p.up = hop(f, 50, 64, 3.5)
    p.r("Crest", roll(4.0 * shake))
    p.r("Wattle", roll(6.0 * shake))
    if f < 44:
        squeeze(p, seg(f, [(8, 0), (14, 1), (38, 1), (44, 0)]))
    elif f < 62:
        wide(p, seg(f, [(44, 0), (48, 1), (56, 1), (62, 0)]))
    else:
        cocky(p, seg(f, [(62, 0), (70, 1), (86, 1), (96, 0)]))
        k = seg(f, [(72, 0), (75, 1), (82, 1), (87, 0)])
        if k > 0:
            p.blink(k, "L")
    blinks(p, f, 60)


# ---------------------------------------------------------------------------------------------- an alpha (5.6)
def wake(p, f, T=96):
    """Asleep on frame 0 (eyes shut, head down, slow breath); then awake, a stretch, a shake, and Idle's first pose."""
    sleep_ = seg(f, [(26, 1), (40, 0)])
    b = 0.5 - 0.5 * math.cos(TAU * f / 26.0) if f < 30 else 0.0
    p.up = 0.4 * b
    p.r("Chest", nose_down(5.0 * sleep_ - 1.0 * b))
    p.r("Head", nose_down(8.5 * sleep_ - 6.0 * bump(f, 38, 60)) @ yaw(6.0 * math.sin((f - 60) * 0.7) * bump(f, 60, 80)))
    tail(p, 0.0, 5.0 * sleep_)
    wings(p, 0.6 * bump(f, 40, 64), 1.0 * math.sin((f - 40) * 0.6) * bump(f, 44, 62))
    p.r("Crest", roll(4.0 * math.sin((f - 60) * 0.7) * bump(f, 60, 80)))
    p.r("Wattle", roll(5.0 * math.sin((f - 60) * 0.7 - 0.5) * bump(f, 60, 82)))
    if f < 22:
        p.blink(1.0)
    elif f < 30:                             # the eyes flicker open: half, shut, open
        p.blink((0.55, 0.7, 1.0, 1.0, 0.6, 0.3, 0.15, 0.0)[f - 22])
    elif f < 56:
        wide(p, seg(f, [(30, 0), (34, 1), (48, 1), (56, 0)]))
    else:
        angry(p, 0.55 * seg(f, [(66, 0), (76, 1), (88, 1), (96, 0)]))
        sleepy(p, 0.4 * bump(f, 56, 68))
    blinks(p, f, 62)


def warn(p, f, T=60):
    """It rears back, its eyes flash, and it stomps twice: the warning that a kick is coming (no red circle)."""
    rear = seg(f, [(0, 0), (8, 1), (16, 1), (24, 0.25), (52, 0.25), (60, 0)])
    p.Q = nose_down(-5.0 * rear)
    p.r("Chest", nose_down(-4.0 * rear))
    p.r("Head", nose_down(-7.0 * rear + 4.0 * (bump(f, 26, 34) + bump(f, 38, 46))))
    wings(p, 0.8 * rear, 3.0 * math.sin(f * 0.8) * bump(f, 4, 20))
    tail(p, 0.0, -5.0 * rear)
    # two stomps: one leg lifts and slams down, then the other; the body drops on each
    for name, a, b_ in (("LegL", 22, 34), ("LegR", 34, 46), ("LegFL", 22, 34), ("LegFR", 34, 46)):
        p.r(name, q(X, LEG * seg(f, [(a, 0), (a + 6, 1), (a + 9, -0.3), (b_, 0)])))
    p.up = -0.0 + 0.8 * (bump(f, 24, 30) + bump(f, 36, 42))
    p.r("Crest", roll(4.0 * (bump(f, 30, 36) - bump(f, 42, 48))))
    if f < 8:
        wide(p, seg(f, [(0, 0), (3, 1)]))
    elif f < 14:
        wide(p, 1.0 - 0.3 * bump(f, 8, 14))
    else:
        angry(p, seg(f, [(10, 0), (16, 1), (50, 1), (60, 0)]))
    blinks(p, f, 50)


def kick_peck_boot(p, f, T=72):
    """Big Cluck: two pecks (head and body down hard, and back), then a boot: the weight goes back, one leg swings
    back and drives forward, the body thrusts after it. The game launches the ball at frame 52 (meta "hit")."""
    pk = bump(f, 4, 16, 0.7) + bump(f, 20, 32, 0.7)
    lean = 6.0 * pk + seg(f, [(34, 0), (42, -1), (50, -1), (53, 0.8), (60, 0.8), (72, 0)]) * 5.0
    p.Q = nose_down(lean)
    p.r("Chest", nose_down(4.5 * pk))
    p.r("Head", nose_down(9.5 * pk - 3.0 * bump(f, 36, 52)))
    p.r("LegR", q(X, LEG * seg(f, [(34, 0), (44, 1), (50, 1), (53, -1), (60, -1), (72, 0)])))
    p.r("LegL", q(X, -2.5 * seg(f, [(34, 0), (44, 1), (53, 0)])))
    wings(p, 0.7 * seg(f, [(36, 0), (46, 1), (60, 1), (70, 0)]) + 0.3 * pk, 2.0 * math.sin((f - 52) * 0.8) * bump(f, 52, 68))
    tail(p, 0.0, 4.0 * pk - 5.0 * bump(f, 40, 60))
    p.r("Crest", roll(3.5 * math.sin(f * 0.7) * pk))
    p.r("Wattle", nose_down(-4.0 * pk))
    angry(p, 1.0 - 0.4 * bump(f, 54, 72))
    wide(p, 0.5 * bump(f, 50, 58))
    blinks(p, f, 66)


def flee(p, f, T=24):
    """It yelps and runs for its den: quick steps, leaning forward, wings flapping, head low; loops every T frames."""
    ph = f / (T / 2.0)
    for name, late in (ORDER4 if len(LEGS) == 4 else ORDER2):
        p.r(name, q(X, -LEG * math.sin(TAU * (ph + late))))
    s = math.sin(TAU * ph)
    p.Q = nose_down(5.0)
    p.up = 1.6 * abs(s) ** 1.2
    p.r("Chest", roll(1.6 * s) @ nose_down(2.0))
    p.r("Head", nose_down(3.0 + 3.5 * math.sin(2 * TAU * ph - 0.9)) @ yaw(2.5 * math.sin(TAU * f / T)))
    wings(p, 0.6, 4.0 * math.sin(2 * TAU * f / T * 2))
    tail(p, 5.0 * math.sin(TAU * ph - 0.9), 3.0)
    p.r("Crest", nose_down(-3.0) @ roll(3.0 * s))
    wide(p, 0.8)
    worried(p, 0.6)
    blinks(p, f, 10)


def reveal_forge(p, f):
    """(Roll Up Animals, step 16c: the Forge Lion) the blacksmith's stamp: it rears its chest, stamps its anvil paws
    left, right, left like a hammer on an anvil, shakes out its ember mane with its eyes squeezed, then lifts its head
    proudly, a hop, and a wink."""
    rear = seg(f, [(0, 0), (8, 1), (40, 1), (48, 0)])
    p.r("Chest", nose_down(-2.0 * rear + 1.6 * bump(f, 48, 60)))
    for name, a in (("LegFL", 10), ("LegFR", 22), ("LegFL", 34)):
        p.r(name, q(X, LEG * bump(f, a, a + 10)))
    p.up = hop(f, 10, 18, 0.8) + hop(f, 22, 30, 0.8) + hop(f, 34, 42, 0.8) + hop(f, 60, 74, 4.0)
    shake = math.sin((f - 44) * 0.8) * bump(f, 44, 62)
    p.r("Head", nose_down(-4.0 * rear + 5.0 * bump(f, 10, 18) + 5.0 * bump(f, 22, 30) + 5.0 * bump(f, 34, 42)
                          - 6.0 * bump(f, 60, 80)) @ roll(8.0 * shake) @ tilt(f, 72, 94))
    wag(p, f, 40, 92)
    if f < 44:
        angry(p, 0.6 * rear)
    elif f < 58:
        squeeze(p, bump(f, 42, 62))
    else:
        arrive(p, f, 62)


def reveal_horns(p, f):
    """(Roll Up Animals, step 16d: the Amber Ancient) the old horned giant shows its horns: it lowers its head and
    sweeps its three glowing horns slowly left, then right, stamps one forefoot and the other like a heavy drum, lifts
    its head high and proud, and ends with a calm head tilt and a wink."""
    low = seg(f, [(2, 0), (12, 1), (40, 1), (48, 0)])
    sweep = seg(f, [(10, 0), (22, 1), (36, -1), (46, 0)])
    proud = seg(f, [(56, 0), (64, 1), (70, 1), (78, 0)])
    p.r("Chest", nose_down(1.4 * low - 1.6 * proud) @ yaw(1.4 * sweep))
    p.r("Head", nose_down(5.5 * low - 8.0 * proud + 3.0 * bump(f, 48, 54) + 3.0 * bump(f, 54, 60))
        @ yaw(7.0 * sweep) @ tilt(f, 78, 96))
    for name, a in (("LegFL", 46), ("LegFR", 52)):
        p.r(name, q(X, LEG * bump(f, a, a + 8)))
    p.up = hop(f, 46, 54, 0.8) + hop(f, 52, 60, 0.8) + hop(f, 60, 74, 3.0)
    wag(p, f, 30, 92)
    if f < 46:
        cocky(p, 0.7 * low)
        p.face(look=(7.0 * sweep, 0))
    else:
        arrive(p, f, 50)


def reveal_ember(p, f):
    """(Roll Up Animals, step 16d: the Ember Ancient) the old rock bear wakes: it starts drowsy with its head low, takes
    a slow deep breath that heaves its chest, stretches its forelegs out one then the other, gives a big shake from
    the shoulders to the head, plants itself with one heavy stomp, and looks up delighted with a wink."""
    sleepy_ = seg(f, [(0, 1), (24, 1), (34, 0)])
    breath = bump(f, 4, 30)
    shake = math.sin((f - 40) * 0.85) * bump(f, 40, 58)
    p.r("Chest", nose_down(1.4 * sleepy_ - 2.0 * breath + 1.6 * bump(f, 62, 70)) @ roll(1.4 * shake))
    p.r("Head", nose_down(7.0 * sleepy_ - 5.0 * breath - 5.0 * bump(f, 64, 80)) @ roll(8.0 * shake) @ tilt(f, 80, 96))
    for name, a in (("LegFL", 24), ("LegFR", 32)):
        p.r(name, q(X, -LEG * bump(f, a, a + 10)))
    p.up = hop(f, 58, 68, 2.5)
    wag(p, f, 40, 90, 6.0)
    if f < 34:
        sleepy(p, 0.9 * sleepy_)
    elif f < 58:
        squeeze(p, bump(f, 38, 60))
    else:
        arrive(p, f, 62)


REVEALS = {"horns": reveal_horns, "ember": reveal_ember, "forge": reveal_forge, "shimmer": reveal_shimmer, "spin": reveal_spin, "bow": reveal_bow, "sway": reveal_sway, "hops": reveal_hops, "crow": reveal_crow}
KICKS = {"peck_boot": kick_peck_boot}


# ---------------------------------------------------------------------------------------------- round four's reveals
# (Roll Up Animals, round four, 2026-12-14: the rare four's Meshy animals.) Added below; nothing above is changed.
def reveal_headbutt(p, f):
    """(round four: the Goat) a playful goat's butt: it rears back with its front feet reaching, drops its horns and
    butts forward twice with a little hop each, shakes its head out with its eyes squeezed, then a proud hop, a head
    tilt and a wink."""
    rear = seg(f, [(2, 0), (12, 1), (16, 1), (22, 0)])
    b1, b2 = bump(f, 18, 32), bump(f, 34, 48)
    p.Q = nose_down(-3.0 * rear + 2.5 * (b1 + b2))
    p.r("Chest", nose_down(-1.8 * rear + 1.4 * (b1 + b2)))
    for name in ("LegFL", "LegFR"):
        p.r(name, q(X, -0.7 * LEG * rear))
    shake = math.sin((f - 50) * 0.8) * bump(f, 50, 66)
    p.r("Head", nose_down(-5.0 * rear + 9.0 * (b1 + b2) - 5.0 * bump(f, 66, 84)) @ roll(7.0 * shake) @ tilt(f, 80, 96))
    p.up = hop(f, 4, 18, 1.6) + hop(f, 20, 32, 1.4) + hop(f, 36, 48, 1.4) + hop(f, 66, 80, 3.6)
    wag(p, f, 50, 92)
    flutter(p, f, 52, 80, 0.7)
    if f < 18:
        wide(p, rear)
    elif f < 50:
        angry(p, 0.7 * seg(f, [(16, 0), (20, 1), (44, 1), (50, 0)]))
    else:
        arrive(p, f, 62)


def reveal_fan(p, f):
    """(round four: the Peacock) the fan shimmy: it puffs up proud and rattles its raised fan (quick small shivers of
    the Fan bone alone, the crest shivering with it) while its body sways side to side in time and its head counters,
    then a slow proud sweep of the fan, a little hop, a head tilt and a wink. Only the Fan bone moves the fan."""
    puff = seg(f, [(2, 0), (10, 1), (52, 1), (60, 0)])
    rattle = math.sin((f - 10) * 0.85) * bump(f, 10, 50)
    sway = math.sin(TAU * (f - 10) / 20.0) * seg(f, [(10, 0), (16, 1), (44, 1), (50, 0)])
    sweep = seg(f, [(48, 0), (55, -1), (63, 1), (70, 0)])
    p.r("Fan", roll(2.6 * rattle + 4.2 * sweep) @ nose_down(2.5 * puff))
    p.r("Chest", nose_down(-1.5 * puff) @ roll(1.6 * sway))
    p.r("Head", nose_down(-3.0 * puff) @ roll(-5.0 * sway) @ tilt(f, 72, 94))
    p.r("Crest", roll(3.5 * rattle + 2.5 * sweep))
    wings(p, 0.5 * puff, 1.5 * rattle)
    p.up = hop(f, 62, 76, 3.5)
    if f < 50:
        cocky(p, 0.8 * seg(f, [(4, 0), (12, 1), (44, 1), (50, 0)]))
        p.face(look=(-6.0 * sway, 0))
    else:
        arrive(p, f, 60)


def reveal_giggle(p, f):
    """(round four: the Hyena) a fit of the giggles: it ducks its head with its eyes squeezed shut in glee and giggles
    in quick small hitches (the chest heaves, the head bobs, the mane ridge shivers, the tail wags), then throws its
    head back in one big laugh with a little hop, and settles with a head tilt and a cheeky wink."""
    fit = seg(f, [(6, 0), (12, 1), (50, 1), (56, 0)])
    hitch = math.sin((f - 12) * 0.9) * fit
    duck = seg(f, [(0, 0), (8, 1), (48, 1), (56, 0)])
    big = bump(f, 54, 74)
    p.Q = nose_down(1.2 * duck - 2.0 * big)
    p.r("Chest", nose_down(-1.0 * hitch - 1.2 * big))
    p.r("Head", nose_down(4.0 * duck + 3.0 * hitch - 5.0 * big)
        @ roll(2.5 * math.sin((f - 12) * 0.3) * fit) @ tilt(f, 74, 96))
    p.r("Mane", roll(2.5 * hitch) @ nose_down(-1.5 * big))
    p.up = 0.4 * abs(hitch) + hop(f, 56, 72, 3.0)
    wag(p, f, 10, 70)
    if f < 50:
        squeeze(p, seg(f, [(2, 0), (8, 1)]))
    else:
        arrive(p, f, 60)


def reveal_pounce(p, f):
    """(round four: the Cheetah; the Snow Leopard's and the Caracal's too) a cat's pounce: it crouches with its head low
    and its eyes fixed ahead, wiggles its hips while its tail tip twitches, springs up in a pounce with its forelegs
    reaching, lands with a bounce, and stands proud with its tail curled up high, a head tilt and a wink. TailTip and
    TailEnd (pet.json extras on the tail, if it has them) curl the tail's end."""
    crouch = seg(f, [(0, 0), (8, 1), (28, 1), (34, 0)])
    wiggle = math.sin((f - 12) * 0.8) * seg(f, [(12, 0), (16, 1), (26, 1), (30, 0)])
    twitch = math.sin((f - 6) * 0.6) * seg(f, [(4, 0), (10, 1), (26, 1), (32, 0)])
    reach = seg(f, [(30, 0), (36, 1), (44, 1), (52, 0)])
    land = bump(f, 50, 60)
    proud = seg(f, [(58, 0), (66, 1), (84, 1), (94, 0)])
    p.Q = nose_down(2.5 * crouch - 3.5 * seg(f, [(30, 0), (36, 1), (42, 0)]) + 3.0 * seg(f, [(40, 0), (48, 1), (54, 0)]))
    p.r("Chest", nose_down(1.5 * crouch + 1.2 * land - 1.5 * proud) @ yaw(1.5 * wiggle))
    p.r("Head", nose_down(5.0 * crouch - 3.0 * reach + 3.0 * land - 4.5 * proud) @ tilt(f, 76, 96))
    for name in ("LegFL", "LegFR"):
        p.r(name, q(X, -LEG * reach))
    for name in ("LegBL", "LegBR"):
        p.r(name, q(X, 0.8 * LEG * reach))
    p.up = hop(f, 32, 52, 6.0)
    tail(p, 6.0 * wiggle, -3.0 * crouch + 2.0 * reach + 5.0 * proud)
    p.r("TailTip", q(X, 4.0 * twitch + 3.0 * reach + 7.0 * proud))
    p.r("TailEnd", q(X, 6.0 * twitch + 7.0 * proud))
    if f < 30:
        cocky(p, 0.6 * crouch)
    else:
        arrive(p, f, 38)


def reveal_wiggle(p, f):
    """(round four: the Hippo) a happy belly bounce: it bounces on the spot three times, each a little higher, its head
    bobbing a beat late, its ears wiggling and its little tail wagging; then one big happy hop with its ears flicked
    up, and a head tilt and a wink. (Its mouth is a painted smile on a closed head, so it does not open.)"""
    on = seg(f, [(4, 0), (8, 1), (38, 1), (44, 0)])
    bob = math.sin((f - 7) * TAU / 12.0) * on
    wiggle = math.sin((f - 4) * 0.7) * seg(f, [(4, 0), (10, 1), (60, 1), (68, 0)])
    p.up = hop(f, 4, 16, 1.4) + hop(f, 16, 28, 1.8) + hop(f, 28, 40, 2.2) + hop(f, 50, 68, 4.5)
    p.Q = nose_down(1.0 * bob)
    p.r("Head", nose_down(-3.5 * bob - 5.0 * bump(f, 48, 72)) @ roll(3.5 * math.sin((f - 6) * 0.26) * on)
        @ tilt(f, 74, 96))
    p.r("EarL", roll(4.0 * wiggle))
    p.r("EarR", roll(4.0 * wiggle))
    flutter(p, f, 48, 80, 0.6)
    wag(p, f, 4, 84)
    if f < 46:
        happy(p, seg(f, [(2, 0), (8, 1)]))
    else:
        arrive(p, f, 56)


def reveal_roar(p, f):
    """(round four: the Tiger, and the Sabertooth and Spinosaurus after it) a friendly storybook roar with the mouth
    shut: it gathers itself, rears back on its hind legs with its chest out and its head thrown up, eyes screwed shut,
    shaking its head while its tail lashes; drops back onto its forefeet with a thump, and looks up proud and cocky,
    with a head tilt and a wink."""
    crouch = seg(f, [(0, 0), (8, 1), (12, 1), (16, 0)])
    rear = seg(f, [(10, 0), (20, 1), (40, 1), (48, 0)])
    shake = math.sin((f - 22) * 0.8) * seg(f, [(22, 0), (26, 1), (36, 1), (42, 0)])
    lash = math.sin((f - 14) * 0.5) * seg(f, [(14, 0), (20, 1), (54, 1), (62, 0)])
    land = bump(f, 46, 58)
    proud = seg(f, [(58, 0), (66, 1), (80, 1), (90, 0)])
    p.Q = nose_down(1.0 * crouch - 3.0 * rear + 1.5 * land)
    p.r("Chest", nose_down(-2.0 * rear + 1.2 * land - 1.2 * proud))
    p.r("Head", nose_down(4.0 * crouch - 7.0 * rear + 3.0 * land - 4.0 * proud) @ roll(5.0 * shake) @ tilt(f, 76, 96))
    for name in ("LegFL", "LegFR"):
        p.r(name, q(X, -0.8 * LEG * rear))
    for name in ("LegBL", "LegBR"):
        p.r(name, q(X, 0.4 * LEG * rear))
    p.up = hop(f, 12, 48, 2.5) + hop(f, 48, 58, 0.8)
    tail(p, 6.0 * lash, 4.0 * rear + 3.0 * proud)
    p.r("TailTip", q(X, 3.0 * lash + 4.0 * rear + 5.0 * proud))
    p.r("TailEnd", q(X, 4.0 * rear + 6.0 * proud))
    if f < 12:
        cocky(p, 0.6 * crouch)
    elif f < 48:
        squeeze(p, rear)
    else:
        arrive(p, f, 52)


def reveal_tailswing(p, f):
    """(round four: the Stegosaurus) shows off its spiky tail: it plants its feet and looks back over its shoulder at
    the tail, swings it wide to one side and the other (the end a beat behind) while its body leans against the swing,
    ends with a stomp of both forefeet, and looks up proud, with a head tilt and a wink."""
    look = seg(f, [(2, 0), (10, 1), (16, 1), (24, 0)])
    env = seg(f, [(12, 0), (20, 1), (44, 1), (52, 0)])
    sw = math.sin((f - 12) * 0.3) * env
    sw2 = math.sin((f - 16) * 0.3) * env
    stomp = bump(f, 50, 58)
    proud = seg(f, [(58, 0), (66, 1), (80, 1), (90, 0)])
    p.Q = yaw(-1.2 * sw)
    p.r("Chest", yaw(-1.5 * sw) @ nose_down(1.0 * stomp - 1.2 * proud))
    p.r("Head", yaw(7.0 * look - 3.0 * sw) @ nose_down(2.0 * look + 3.0 * stomp - 5.0 * proud) @ tilt(f, 76, 96))
    tail(p, 6.0 * sw + 2.5 * look, 1.5 * env + 3.0 * proud)
    p.r("TailTip", yaw(6.5 * sw2) @ nose_down(1.5 * env))
    p.r("TailEnd", yaw(5.0 * sw2))
    for name in ("LegFL", "LegFR"):
        p.r(name, q(X, -0.5 * LEG * bump(f, 44, 52)))
    p.up = hop(f, 44, 56, 1.2)
    if f < 12:
        cocky(p, 0.5 * look)
        p.face(look=(9.0 * look, 0))
    elif f < 50:
        happy(p, 0.7 * env)
    else:
        arrive(p, f, 54)


REVEALS.update({"headbutt": reveal_headbutt, "fan": reveal_fan, "giggle": reveal_giggle, "pounce": reveal_pounce,
                "wiggle": reveal_wiggle, "roar": reveal_roar, "tailswing": reveal_tailswing})
CLIPS = [("Idle", 180, idle), ("Idle 2", 150, idle2), ("Walk", 60, walk), ("Stuck", 60, stuck),
         ("Reveal", 96, REVEALS[REVEAL])]
if CFG.get("alpha"):
    CLIPS += [("Wake", 96, wake), ("Warn", 60, warn), ("Kick", 72, KICKS[CFG.get("kick", "peck_boot")]), ("Flee", 24, flee)]
elif CFG.get("rarity") in ("Legendary", "Mythic", "Secret", "Divine"):
    CLIPS += [("Flee", 24, flee)]          # (step 16b) a visitor or a leader runs from a big ball (BIBLE.md 5.7, 5.8)
