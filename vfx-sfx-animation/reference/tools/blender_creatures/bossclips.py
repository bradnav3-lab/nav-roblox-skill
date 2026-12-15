"""The clips every boss shares (Fight Bosses for Eggs; the user, 2026-12-02: every boss is built with the block pipeline
"so that the animations are all cleaner and the fighting is great"). A boss's anims.py runs this file into its own
namespace (after blockanim.py, so q, roll, nose_down, yaw, seg, snap, bump, wave, hops, level, swing, lift, about are
here), sets BODY, and then writes only its attacks:

    exec(open("art/pets/bossclips.py").read(), globals())
    BODY = dict(kind="biped", legs=("LegL", "LegR"), arms=("WingL", "WingR"), head="Head", jaw="Jaw", tail="Tail",
                floppy=("Comb", "Wattle"), ko="side", bears=("WingR",), ko_fold=0.0, ko_top=25.0)
    CLIPS = shared_clips(BODY) + [("Peck", 40, peck), ...]

kind: "biped" (two legs: birds, the gorilla, the kangaroo), "quad" (four legs: LegFL LegFR LegBL LegBR), "flier" (it
hovers; its legs dangle) or "spider" (eight legs Leg1L..Leg4L, Leg1R..Leg4R). arms: wings, flippers or arms (each
...L / ...R). floppy: parts that follow through a beat late (combs, ears, scarves, antennae). ko: how it lies when it
is beaten ("back", "over", "side", "belly": see "knocked out" below).

How every clip feels (BUILD_PROMPT.md 2.3, the Penguin's rules, at boss weight): a bounce with a squash on landing, big
angles that read from 60 studs, snap (move fast, hold, move fast), follow-through on every floppy part, solid toy parts
that never bend. Rest is asleep (eyes shut); Wake springs up into the fight; Hit is a flinch; Defeated goes down and
lies there, ON the ground (it ends on the pose Dizzy loops and ShakeOff starts from); Roar is the summon and the enrage."""


def _pair(name):
    return name.endswith("L")


def body_parts(B_):
    legs = list(B_.get("legs", ()))
    arms = list(B_.get("arms", ()))
    return legs, arms


def legs_rest(p, B_):
    for n in B_.get("legs", ()):
        level(p, n)


def legs_swing(p, B_, ph, amp=30.0):
    """The legs stepping: two legs in turn, four in diagonal pairs, eight in alternating sets of four."""
    kind = B_["kind"]
    legs = B_.get("legs", ())
    s = math.sin(TAU * ph)
    if kind == "biped":
        level(p, legs[0], q(X, -amp * s))
        level(p, legs[1], q(X, amp * s))
    elif kind == "quad":
        for n in legs:
            front = "F" in n
            left = n.endswith("L")
            sign = 1 if (front == left) else -1
            level(p, n, q(X, -amp * s * sign))
    elif kind == "spider":
        for n in legs:
            i = int(n[3])
            left = n.endswith("L")
            sign = 1 if ((i % 2 == 0) == left) else -1
            lift_up = max(0.0, s * sign)
            level(p, n, q(X, -amp * 0.6 * s * sign) @ q(Y, (12 if left else -12) * lift_up))
    else:  # flier: the legs dangle and trail
        for n in legs:
            level(p, n, q(X, 18 + 6 * s))


def arms_flap(p, B_, up, fwd=0.0, r=None):
    arms = B_.get("arms", ())
    if not arms:
        return
    for n in arms:
        side = 1.0 if n.endswith("L") else -1.0
        u = up if (r is None or n.endswith("L")) else r
        p.r(n, q(Y, -side * u) @ q(X, -fwd))


def floppy(p, B_, ph, amp=8.0, late=0.15):
    for i, n in enumerate(B_.get("floppy", ())):
        p.r(n, roll(amp * wave(ph, 1.8, late + 0.05 * i)) @ nose_down(-amp * 0.6 * wave(ph, 1.8, late + 0.1)))


def jaw_open(p, B_, deg):
    j = B_.get("jaw")
    if j:
        p.r(j, nose_down(deg))


def tail_sway(p, B_, deg, deg2=0.0):
    t = B_.get("tail")
    if t:
        p.r(t, q(Z, deg) @ q(X, deg2))
    t2 = B_.get("tail2")
    if t2:
        p.r(t2, q(Z, deg * 0.8))


# ------------------------------------------------------------------ the shared clips

def make_idle(B_):
    def idle(p, f, T=40):
        """The fight stance: rocking foot to foot with two little bounces, the head's glare, arms ready."""
        ph = f / T
        s = wave(ph, 1.8)
        b = hops(ph, 2, 3)
        hover = B_.get("hover", 0.0)
        p.Q = roll(4 * s) @ nose_down(2 * b)
        p.hop = 0.12 * b + hover + (0.35 * math.sin(TAU * ph) if hover else 0.0)
        legs_swing(p, B_, ph * 0.0) if B_["kind"] == "flier" else legs_rest(p, B_)
        look = snap(math.sin(TAU * ph + 1.0), 3.0)
        jerk = snap(math.sin(TAU * 2 * (ph - 0.1)), 4.0)
        p.r(B_["head"], nose_down(5 * jerk) @ roll(-5 * wave(ph, 1.8, 0.1)) @ yaw(12 * look))
        if B_["kind"] == "flier":
            beat = math.sin(TAU * 2 * ph)
            arms_flap(p, B_, 30 + 40 * beat, fwd=10 * beat)
        else:
            arms_flap(p, B_, 10 + 8 * b, fwd=6 * s)
        floppy(p, B_, ph)
        tail_sway(p, B_, 10 * wave(ph, 1.8, 0.15), -4 * b)
    return idle


def make_rest(B_):
    def rest(p, f, T=96):
        """Asleep at home: lying down (fliers sit), head tucked, slow breaths, eyes shut."""
        ph = f / T
        br = math.sin(TAU * ph)
        p.free = set(B_.get("legs", ()))
        p.shut = 1.0
        if B_["kind"] == "spider":
            p.Q = nose_down(1.5 * br)
            for n in B_.get("legs", ()):
                left = n.endswith("L")
                level(p, n, q(Y, (-30 if left else 30)))
        else:
            p.Q = nose_down(3 + 1.5 * br)
            legs_rest(p, B_)
        p.r(B_["head"], nose_down(16 + 2 * br) @ yaw(-12) @ roll(-6))
        arms_flap(p, B_, 2 + 2 * br)
        jaw_open(p, B_, 0)
        tail_sway(p, B_, 6, 8)
        for n in B_.get("floppy", ()):
            p.r(n, roll(-12 + 2 * br))
    return rest


def make_wake(B_):
    def wake(p, f, T=45):
        """Woken: eyes snap open, it springs up with a roar, looks round, glares into the fight."""
        up = seg(f, [(4, 0), (9, 1)])
        rise = seg(f, [(6, 0), (14, 1)])
        jump = bump(f, 12, 26)
        roar = bump(f, 8, 30)
        settle = seg(f, [(30, 0), (40, 1)])
        look = seg(f, [(8, 0), (14, 1), (20, -1), (26, 0)])
        standing = f >= 16
        hover = B_.get("hover", 0.0)
        p.free = set() if standing else set(B_.get("legs", ()))
        p.shut = 1.0 - up
        p.Q = nose_down((2 - 12 * jump) * (1 - settle) + 3 * settle)
        p.hop = (0.0 if standing else 1.5 * rise) + 1.2 * jump + hover * rise
        legs_rest(p, B_)
        p.r(B_["head"], nose_down(16 * (1 - up) - 14 * roar + 4 * settle) @ yaw(-12 * (1 - up) + 25 * look))
        jaw_open(p, B_, 34 * roar)
        beat = math.sin((f - 10) * 0.85) if 10 < f < 34 else 0.0
        arms_flap(p, B_, 2 + 60 * roar * (0.5 + 0.5 * beat))
        for n in B_.get("floppy", ()):
            p.r(n, roll(-12 * (1 - up) + 12 * beat * roar))
        tail_sway(p, B_, 14 * beat * roar, -16 * jump)
    return wake


def make_walk(B_):
    def walk(p, f, T=20):
        """A heavy stride (fliers: wings beating, body tipped into the flight)."""
        ph = f / T
        s = math.sin(TAU * ph)
        c = math.cos(TAU * ph)
        hover = B_.get("hover", 0.0)
        if B_["kind"] == "flier":
            p.Q = nose_down(10) @ roll(4 * s)
            p.hop = hover + 0.4 * s
            beat = math.sin(TAU * 2 * ph)
            arms_flap(p, B_, 30 + 45 * beat, fwd=12 * beat)
            legs_swing(p, B_, ph)
        else:
            p.Q = roll(6 * s) @ nose_down(3 + 2 * abs(s))
            p.hop = 0.16 * c * c
            legs_swing(p, B_, ph, 32 if B_["kind"] != "spider" else 26)
            arms_flap(p, B_, 10 + 8 * abs(s), fwd=-12 * s)
        thrust = snap(math.sin(TAU * 2 * ph - 0.6), 3.0)
        p.r(B_["head"], nose_down(-4 * thrust) @ roll(-5 * s))
        floppy(p, B_, ph, 10, 0.2)
        tail_sway(p, B_, -12 * math.sin(TAU * ph - 0.5))
    return walk


def make_hit(B_):
    def hit(p, f, T=16):
        """A flinch: the head snaps back, the jaw pops open, everything wobbles back."""
        k = seg(f, [(0, 0), (2, 1), (5, 1), (15, 0)])
        wob = math.sin(f * 0.85) * bump(f, 2, 15)
        p.Q = nose_down(-10 * k) @ roll(5 * wob)
        p.T = Vector((0, 0.35 * k, 0))
        p.hop = B_.get("hover", 0.0)
        legs_rest(p, B_)
        p.r(B_["head"], nose_down(-22 * k) @ yaw(10 * wob))
        jaw_open(p, B_, 25 * k)
        arms_flap(p, B_, 36 * k)
        for n in B_.get("floppy", ()):
            p.r(n, nose_down(20 * k) @ roll(-10 * wob))
        tail_sway(p, B_, 0, 18 * k)
    return hit


# ------------------------------------------------------------------ knocked out
# The user, 2026-12-04: "after a boss fight alot of them either float look weird lying on the floor and the chicken
# glitches gets back up and then back down again ... fix them all so that they all just lay down fully knocked out
# correctly". They used to roll onto one side with a wing or an arm still half spread: that limb's box held the whole
# body in the air, and as the feet twitched in Dizzy the body rode up and down on it. Now BODY["ko"] says how each one
# lies, every limb is laid down until it touches the ground (settle), the three clips are put down on the parts' real
# corners (p.exact), and nothing that touches the ground moves in Dizzy. art/pets/check_clips.py holds it to that.
#
#   ko = "back"   falls over backward and lies face up (the upright ones: birds, the gorilla, the kangaroo)
#        "over"   rolls right over onto its back, legs in the air (the low four-legged: armadillo, crocodile)
#        "side"   rolls onto its right side (the rhino; the bees, whose heads and abdomens are wider than their bodies)
#        "belly"  its legs give way and it drops flat on its belly (the spiders: there are crystals on their backs)
#   bears       other parts it rests on beside its root part (a bee's Head and Abdomen)
#   ko_wings    "plate": wings that hang at its sides (laid out flat); "span": wings that stand out sideways (turned flat)
#   ko_legs     "up": legs left in the air to twitch (birds); otherwise they are laid on the ground
#   ko_leg_up   degrees each "up" leg is kicked up; ko_arm_out: degrees the arms are spread
#   ko_fold     degrees a side-lying one's wings are lifted (a bee's fold up along its back: 80; a wing that hangs at
#               its side stays there, under it: 0); ko_top: the same for the wing on top, when it differs
#   ko_tuck     {part: (x, y, z)}: parts pushed into the body so they are not under it (the crocodile's lily)

def _side(name):
    return 1.0 if name.endswith("L") else -1.0


def ko_style(B_):
    return B_.get("ko") or {"biped": "back", "quad": "over", "spider": "belly", "flier": "side"}[B_["kind"]]


def ko_turn(B_, k):
    """The root's turn, k of the way from standing to lying."""
    style = ko_style(B_)
    if style == "back":
        return nose_down(-90 * k)
    if style == "over":
        return roll(180 * k)
    if style == "side":
        return roll(-90 * k)
    return Quaternion()


def make_fallen(B_):
    style = ko_style(B_)
    bears = tuple(B_.get("bears", ()))
    legs = tuple(B_.get("legs", ()))
    arms = tuple(B_.get("arms", ()))
    head, jaw, tail, tail2 = B_["head"], B_.get("jaw"), B_.get("tail"), B_.get("tail2")
    flops = tuple(B_.get("floppy", ()))
    still = {}

    def lay_back(s):
        for n in flops:
            s.r(n, roll(-12))
        jaw_open(s, B_, 26)
        if head not in bears:
            s.r(head, roll(-10))
            settle(s, head, nose_down, 45, -75, bears)
        out = B_.get("ko_arm_out", 55.0)
        for n in arms:
            sd = _side(n)
            if B_.get("ko_wings") == "plate":
                s.r(n, q(Y, -sd * out) @ yaw(sd * 90))
            elif B_.get("ko_wings") == "span":
                s.r(n, q(X, -90))
            else:
                s.r(n, q(Y, -sd * out))
            settle(s, n, lambda a, sd=sd: yaw(sd * a), -40, 88, bears)
        ups = B_.get("ko_leg_up", (55.0, 35.0))
        for i, n in enumerate(legs):
            if B_.get("ko_legs") == "up":
                s.r(n, q(X, -ups[i % 2]))
            else:
                s.r(n, q(Y, -_side(n) * 10))
                settle(s, n, lambda a: q(X, a), -40, 75, bears)
        if tail and tail not in bears:
            settle(s, tail, lambda a: q(X, a), -175, -55, bears)

    def lay_over(s):
        for n in flops:
            s.r(n, roll(-12))
        jaw_open(s, B_, 26)
        for i, n in enumerate(legs):
            swing(s, n, 20 if i % 2 == 0 else -10, B_.get("ko_leg_out", 12.0))
        if head not in bears:
            settle(s, head, nose_down, 70, -30, bears)
        if tail and tail not in bears:
            settle(s, tail, lambda a: q(X, a), -60, 45, bears)
        if tail2:
            settle(s, tail2, lambda a: q(X, a), -50, 45, bears)

    def lay_side(s):
        jaw_open(s, B_, 26)
        if head not in bears:
            settle(s, head, yaw, 30, -50, bears)
        for n in flops:
            settle(s, n, roll, 70, -12, bears)
        droop = B_.get("ko_leg_droop", 18.0)
        for i, n in enumerate(legs):
            fwd = q(X, -12 if i % 2 == 0 else 10)
            if _side(n) > 0:                       # the legs on top hang down a little
                s.r(n, q(Y, droop) @ fwd)
            else:                                  # the legs underneath lie on the ground
                s.r(n, fwd)
                settle(s, n, lambda a: q(Y, a), -30, 30, bears)
        fold = B_.get("ko_fold", 80.0)
        for n in arms:
            if _side(n) > 0:
                lift(s, n, B_.get("ko_top", fold))
            else:                                  # the one underneath: folded as far as the ground lets it
                settle(s, n, lambda a: q(Y, a), 140, fold, bears)
        if tail and tail not in bears:
            settle(s, tail, yaw, 30, -30, bears)

    def lay_belly(s):
        jaw_open(s, B_, 16)
        if head not in bears:
            settle(s, head, nose_down, -40, 14, bears)
        for n in legs:
            sd = _side(n)
            i = int(n[3]) if B_["kind"] == "spider" else 0
            s.r(n, yaw(sd * (i - 2.5) * 20))
            settle(s, n, lambda a, sd=sd: q(Y, -sd * a), 110, 0, bears)

    def lay(p):
        if not still:
            s = Pose()
            s.Q = ko_turn(B_, 1.0)
            for n, (x, y, z) in B_.get("ko_tuck", {}).items():
                s.t(n, x, y, z)
            {"back": lay_back, "over": lay_over, "side": lay_side, "belly": lay_belly}[style](s)
            still["rel"], still["off"] = s.rel, s.off
            deep = {n: round(under(s, [n], bears), 2) for n in PARTS if under(s, [n], bears) > 0.01}
            print("KO %s lies on its %s%s" % (ROOTP, style, "; IN THE GROUND (studs): %s" % deep if deep else ""))
        p.Q = ko_turn(B_, 1.0)
        p.rel = {n: r.copy() for n, r in still["rel"].items()}
        p.off = {n: v.copy() for n, v in still["off"].items()}
        p.shut = 1.0
        p.exact = True

    def fallen(p, w=0.0, lw=0.0, rw=0.0):
        """Lying knocked out. w, lw, rw (-1..1) are Dizzy's: only what is in the air moves (a leg kicking, the jaw
        snoring, a bee's top wing), so the body lies dead still."""
        lay(p)
        for i, n in enumerate(legs):
            k = lw if (i % 2 == 0) else rw
            if style == "back" and B_.get("ko_legs") == "up":
                then(p, n, q(X, -10 * k))
            elif style == "back":
                then(p, n, q(X, -7 * max(0.0, k)))
            elif style == "over":
                then(p, n, q(X, 10 * k))
            elif style == "side" and _side(n) > 0:
                then(p, n, q(X, 10 * k))
            elif style == "belly":
                then(p, n, q(Y, -_side(n) * 5 * max(0.0, k if int(n[3]) % 2 else -k)))
        if jaw and style != "belly":
            then(p, jaw, nose_down(5 + 5 * w))
        if style == "side":
            for n in arms:
                if _side(n) > 0:
                    then(p, n, q(Y, -6 * max(0.0, lw)))
    return fallen


def make_defeated(B_):
    fallen = make_fallen(B_)

    def defeated(p, f, T=60):
        """Beaten: reels, wobbles, goes down (fliers drop out of the air first), bounces, and lies there."""
        if f >= 44:
            fallen(p)
            return
        reel = seg(f, [(0, 0), (8, 1)])
        fall = seg(f, [(18, 0), (30, 1)])
        wob = math.sin(f * 0.7) * (1 - seg(f, [(16, 0), (22, 1)]))
        bounce = 0.5 * bump(f, 30, 38) + 0.2 * bump(f, 38, 44)
        drop = B_.get("hover", 0.0) * (1 - seg(f, [(6, 0), (20, 1)]))
        a = Pose()                               # still on its feet, reeling
        a.Q = roll(8 * wob) @ nose_down(-10 * reel) @ yaw(10 * wob)
        a.hop = 0.15 * reel + drop
        legs_rest(a, B_)
        a.r(B_["head"], nose_down(-12 * reel) @ yaw(20 * wob))
        jaw_open(a, B_, 12 * reel)
        arms_flap(a, B_, 60 * reel)
        for n in B_.get("floppy", ()):
            a.r(n, roll(12 * wob))
        b = Pose()                               # lying
        fallen(b)
        mix(p, a, b, fall)
        p.Q = ko_turn(B_, fall) @ Quaternion().slerp(a.Q, 1 - fall)
        p.hop += 0.25 * bounce
        p.shut = seg(f, [(20, 0), (24, 1)])
        p.exact = True
    return defeated


def make_dizzy(B_):
    fallen = make_fallen(B_)

    def dizzy(p, f, T=48):
        """Lying knocked out (until the eggs are taken): a foot kicking, the jaw snoring. The body does not move."""
        ph = f / T
        fallen(p, math.sin(TAU * ph), math.sin(TAU * 2 * ph), -0.8 * math.sin(TAU * 2 * ph))
    return dizzy


def make_shakeoff(B_):
    fallen = make_fallen(B_)

    def shakeoff(p, f, T=74):
        """Gets back up with a hop, shakes itself off like a wet dog (floppy parts a beat behind), and squares up."""
        up = seg(f, [(0, 0), (14, 1)])
        hopup = 0.6 * bump(f, 8, 18)
        shake = bump(f, 20, 54, 0.5)
        sh = math.sin((f - 20) * 0.85) * shake if f >= 20 else 0.0
        fluff = bump(f, 54, 66)
        a = Pose()                               # on its feet, shaking
        a.Q = roll(12 * sh) @ yaw(-8 * sh) @ nose_down(4 * fluff)
        legs_rest(a, B_)
        a.r(B_["head"], yaw(-18 * sh) @ roll(10 * sh))
        jaw_open(a, B_, 14 * fluff)
        flutter = 0.5 + 0.5 * math.sin(f * 0.85)
        arms_flap(a, B_, 25 * shake * flutter + 40 * fluff, r=25 * shake * (1 - flutter) + 40 * fluff)
        for i, n in enumerate(B_.get("floppy", ())):
            a.r(n, roll(-24 * math.sin((f - 23 - i) * 0.85) * shake))
        tail_sway(a, B_, 20 * sh, 0)
        b = Pose()
        fallen(b)
        mix(p, b, a, up)
        p.Q = ko_turn(B_, 1 - up) @ a.Q
        p.hop = hopup + 0.12 * abs(sh) + 0.1 * fluff + B_.get("hover", 0.0) * seg(f, [(54, 0), (70, 1)])
        p.shut = 1.0 - seg(f, [(4, 0), (8, 1)])
        p.exact = True
    return shakeoff


def make_roar(B_):
    def roar(p, f, T=50):
        """Rears up and roars (the summon, the enrage): the wind-up the minions come on."""
        rear = seg(f, [(0, 0), (12, 1), (32, 1), (42, 0)])
        shout = bump(f, 12, 36)
        tremble = math.sin(f * 0.85) * shout
        p.Q = nose_down(-14 * rear) @ roll(2 * tremble)
        p.hop = 0.3 * rear + B_.get("hover", 0.0)
        legs_rest(p, B_)
        p.r(B_["head"], nose_down(-24 * rear + 6 * tremble))
        jaw_open(p, B_, 40 * shout)
        arms_flap(p, B_, 20 + 70 * rear, fwd=-20 * rear)
        for n in B_.get("floppy", ()):
            p.r(n, roll(14 * tremble) @ nose_down(-20 * rear))
        tail_sway(p, B_, 16 * tremble, -20 * rear)
    return roar


def make_spawn(B_):
    def spawn(p, f, T=30):
        """A minion called in: it pops up out of the ground spinning (a flier drops in from above), lands, squares up."""
        k = seg(f, [(0, 0), (12, 1)])
        hover = B_.get("hover", 0.0)
        p.Q = yaw(360 * (1 - k)) @ nose_down(-10 * bump(f, 8, 20))
        if B_["kind"] == "flier":
            p.hop = hover + 4.0 * (1 - k) + 0.4 * bump(f, 12, 24)
        else:
            p.hop = -4.0 * (1 - k) + 0.8 * bump(f, 10, 22)
        legs_rest(p, B_)
        beat = math.sin(f * 0.85)
        arms_flap(p, B_, 20 + 40 * bump(f, 6, 26) * (0.5 + 0.5 * beat))
        p.r(B_["head"], nose_down(-14 * bump(f, 12, 26)))
        jaw_open(p, B_, 24 * bump(f, 12, 26))
        tail_sway(p, B_, 12 * beat * bump(f, 10, 28))
    return spawn


def minion_clips(B_, attack_frames, attack):
    """A minion's clips: Idle, Walk, Hit and Defeated shared with the bosses, a Wake that pops it in, and its Attack."""
    keep = ("Idle", "Walk", "Hit", "Defeated")
    return [c for c in shared_clips(B_) if c[0] in keep] + [("Wake", 30, make_spawn(B_)), ("Attack", attack_frames, attack)]


def shared_clips(B_):
    """The clips every boss has, in the builder's CLIPS form."""
    return [
        ("Idle", 40, make_idle(B_)),
        ("Rest", 96, make_rest(B_)),
        ("Wake", 45, make_wake(B_)),
        ("Walk", 20, make_walk(B_)),
        ("Hit", 16, make_hit(B_)),
        ("Defeated", 60, make_defeated(B_)),
        ("Dizzy", 48, make_dizzy(B_)),
        ("ShakeOff", 74, make_shakeoff(B_)),
        ("Roar", 50, make_roar(B_)),
    ]
