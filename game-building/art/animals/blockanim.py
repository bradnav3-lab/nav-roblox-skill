# Skill copy: Clip helpers for a block animal's anims.py (about, circle, wave, bump, hops, level, swing, lift). Clips are taught in ../vfx-sfx-animation.
# From Roll Up Animals (its animal pipeline began in Unbox An Animal, which took it from Steal a Ride).
# Run: exec'd by build_block_pet.py before the animal's anims.py
# Comments below cite the reference game's own BIBLE.md, CLAUDE.md, docs and build steps; the rules they stand
# for are in this skill's manual/14-models-block.md, 15-models-meshy.md and 16-studs-color-texture.md.
"""Helpers every block pet's anims.py can use. The builder runs this file first, in the same namespace as the
animal's clips, so everything here can use q, X, Y, Z, roll, nose_down, yaw, snap, seg, ease, clamp, TAU and math.

Turns, as the builder defines them:  nose_down(d) tips the front (-y) down;  roll(d) tips toward its left (+x);
yaw(d) turns its front toward its left;  q(X, d) on a hanging leg swings the foot BACK for d > 0."""


def wave(ph, k=2.4, late=0.0):
    """A sine that snaps to each side and holds there. ph in turns; late shifts it (follow-through)."""
    return snap(math.sin(TAU * (ph - late)), k)


def bump(f, a, b, sharp=1.0):
    """0 up to 1 and back to 0 between frames a and b."""
    if f <= a or f >= b:
        return 0.0
    return math.sin(math.pi * (f - a) / float(b - a)) ** sharp


def hops(ph, n=1, sharp=1.0):
    """n bounces a cycle: 0 on the ground, 1 at the top."""
    return abs(math.sin(math.pi * n * ph)) ** sharp


def heading(Q):
    """Which way a turned root is facing, in degrees of yaw, however far it is also tipped."""
    f = Q @ Vector((0, -1, 0))
    s = Q @ Vector((1, 0, 0))
    if s.x * s.x + s.y * s.y >= f.x * f.x + f.y * f.y:
        return math.degrees(math.atan2(s.y, s.x))
    return math.degrees(math.atan2(f.x, -f.y))


def level(p, name, extra=None):
    """Keep a part that hangs off the root level while the root tips (feet under a rocking body). It still turns
    with the root: a spinning animal's feet spin with it."""
    inv = p.Q.inverted() @ yaw(heading(p.Q))
    p.r(name, inv @ extra if extra is not None else inv)


def then(p, name, turn):
    """A further turn in the part's own frame, on top of whatever the clip already gave it (a head already
    looking down that then tilts)."""
    p.rel[name] = p.rel.get(name, Quaternion()) @ turn


def swing(p, name, fwd, out=0.0):
    """A leg or arm hanging from its joint: fwd degrees toward the front, out degrees away from the body.
    Parts named ...L are on +x."""
    side = 1.0 if name.endswith("L") else -1.0
    p.r(name, q(Y, -side * out) @ q(X, -fwd))


def lift(p, name, up):
    """A wing, flipper or ear lifted out sideways by up degrees."""
    side = 1.0 if name.endswith("L") else -1.0
    p.r(name, q(Y, -side * up))


def about(p, x=0.0, y=0.0, z=0.0):
    """Turn the whole animal about a point (bricks from the root's joint) instead of about that joint: call it last,
    after p.Q and p.T are set. For a ball that rolls, a flip in the air."""
    v = Vector((x, y, z)) * B
    d = p.Q @ v - v
    p.T = p.T - Vector((d.x, d.y, 0))


def circle(p, deg, r):
    """Walk a circle to its left: deg degrees round it, r studs wide. Sets where it stands and which way it faces."""
    a = math.radians(deg)
    p.T = p.T + Vector((r * (1 - math.cos(a)), -r * math.sin(a), 0))
    p.Q = yaw(deg) @ p.Q
