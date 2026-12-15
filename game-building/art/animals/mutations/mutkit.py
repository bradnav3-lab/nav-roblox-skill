# Skill copy: The mutation add-on pieces (icicles, crystals, spikes, clouds, bolts, crown, stars, ring) and where they go.
# From Roll Up Animals (its animal pipeline began in Unbox An Animal, which took it from Steal a Ride).
# Run: imported by mutate.py
# Comments below cite the reference game's own BIBLE.md, CLAUDE.md, docs and build steps; the rules they stand
# for are in this skill's manual/14-models-block.md, 15-models-meshy.md and 16-studs-color-texture.md.
"""Mutation add-on pieces: procedural geometry (icicles, crystals, obsidian spikes, storm clouds, lightning bolts, a crown,
cuffs, a medallion, stars, a planet ring, prisms) and where they go on an animal. Steal a Ride's art/mounts/mutations/mutkit.py
(read-only over there) with the placing rewritten. Pure Python, numpy and mathutils (runs inside headless Blender).

Why the placing is new: Steal a Ride found its places from one family of skeletons (spine, neck, shin, forearm bones with a
head and a tail). The eighty animals here have about a hundred different bone names, bones that are only joints, hats, horns,
beach balls and wings, and stand on two legs, four, eight or none. So everything is found on the body itself: which skin
belongs to which bone (klass), rays from above, behind, in front and below, and slices through limbs.

Units are studs of the model as it is uploaded, rest pose: Z up, the animal faces -Y, +X is its left. A piece is a dict:
  verts [(x, y, z)], faces [(i, j, k, ...)], t [0..1 a vertex: base..tip, for gradients], mat (mutpat id), anchor (the spot of
  skin it stands on), smooth. A piece is rigid: all of it is held exactly as the skin at its anchor is held, so it rides every
  clip with that skin and never bends or drifts."""
import math
import random
import re

import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree
from mathutils.interpolate import poly_3d_calc

import mutpat as MP

UP = Vector((0, 0, 1))
AROUND = [Vector((math.cos(math.tau * i / 8), math.sin(math.tau * i / 8), 0)) for i in range(8)]
BACK = Vector((0, 1, 0))
FRONT = Vector((0, -1, 0))


# ------------------------------------------------------------------ small geometry

def _basis(axis):
    a = Vector(axis).normalized()
    ref = Vector((0, 0, 1)) if abs(a.z) < 0.9 else Vector((1, 0, 0))
    u = a.cross(ref).normalized()
    v = a.cross(u).normalized()
    return a, u, v


def _ring(c, axis, r, sides, rot=0.0, squash=1.0):
    a, u, v = _basis(axis)
    return [c + u * (math.cos(rot + math.tau * i / sides) * r) + v * (math.sin(rot + math.tau * i / sides) * r * squash)
            for i in range(sides)]


def _piece(mat, anchor, what, smooth=False):
    return {"verts": [], "faces": [], "t": [], "mat": mat, "anchor": tuple(anchor), "what": what, "smooth": smooth}


def _add_loft(p, rings, ts, tip=None, tip_t=1.0, cap_base=True):
    """rings: equal-length vertex rings (base first); tip: an apex after the last ring."""
    base_i, sides = len(p["verts"]), len(rings[0])
    for ring, t in zip(rings, ts):
        for q in ring:
            p["verts"].append(tuple(q))
            p["t"].append(t)
    for r in range(len(rings) - 1):
        a0, b0 = base_i + r * sides, base_i + (r + 1) * sides
        for i in range(sides):
            j = (i + 1) % sides
            p["faces"].append((a0 + i, a0 + j, b0 + j, b0 + i))
    last = base_i + (len(rings) - 1) * sides
    if tip is not None:
        ti = len(p["verts"])
        p["verts"].append(tuple(tip))
        p["t"].append(tip_t)
        for i in range(sides):
            p["faces"].append((last + i, last + (i + 1) % sides, ti))
    else:
        p["faces"].append(tuple(last + i for i in range(sides)))
    if cap_base:
        p["faces"].append(tuple(base_i + i for i in reversed(range(sides))))


def crystal(mat, base, axis, length, r, sides=6, rot=0.0, mid=0.64, base_k=0.80, sink=0.16):
    """A quartz-like crystal: a prism that ends in a point. Its foot sits a little inside the body."""
    a = Vector(axis).normalized()
    b = Vector(base) - a * (sink * length)
    p = _piece(mat, base, "crystal")
    _, u, v = _basis(a)
    tip = b + a * (length * (1 + sink)) + (u * math.cos(rot * 3) + v * math.sin(rot * 3)) * (0.16 * r)
    _add_loft(p, [_ring(b, a, r * base_k, sides, rot), _ring(b + a * (mid * length), a, r, sides, rot)], [0.0, 0.62], tip=tip)
    return p


def icicle(mat, base, length, r, sides=5, rot=0.0, lean=(0, 0)):
    """An icicle hanging from base: a short bulge, then a long taper to a sharp tip."""
    a = Vector((lean[0], lean[1], -1.0)).normalized()
    b = Vector(base) + Vector((0, 0, 0.35 * r))
    p = _piece(mat, base, "icicle")
    rings = [_ring(b, a, r * 0.92, sides, rot), _ring(b + a * (0.22 * length), a, r * 0.98, sides, rot + 0.2),
             _ring(b + a * (0.55 * length), a, r * 0.55, sides, rot + 0.4)]
    _add_loft(p, rings, [0.0, 0.2, 0.55], tip=b + a * (length + 0.35 * r))
    return p


def rock_spike(mat, base, axis, length, r, rng, sides=5):
    a = Vector(axis).normalized()
    b = Vector(base) - a * (0.18 * length)
    p = _piece(mat, base, "spike")
    rings = []
    rot = rng.uniform(0, 1.2)
    for h, rr in ((0.0, 1.0), (0.42, 0.78), (0.76, 0.40)):
        ring = _ring(b + a * (h * length * 1.18), a, r * rr, sides, rot + h * 0.7)
        rings.append([q + Vector((rng.uniform(-1, 1), rng.uniform(-1, 1), rng.uniform(-1, 1))) * (0.13 * r) for q in ring])
    tip = b + a * length * 1.18 + Vector((rng.uniform(-1, 1), rng.uniform(-1, 1), 0)) * (0.10 * r)
    _add_loft(p, rings, [0.0, 0.42, 0.76], tip=tip)
    return p


_ICO = None


def _ico():
    global _ICO
    if _ICO is None:
        t = (1 + 5 ** 0.5) / 2
        vs = [(-1, t, 0), (1, t, 0), (-1, -t, 0), (1, -t, 0), (0, -1, t), (0, 1, t), (0, -1, -t), (0, 1, -t),
              (t, 0, -1), (t, 0, 1), (-t, 0, -1), (-t, 0, 1)]
        vs = [Vector(v).normalized() for v in vs]
        fs = [(0, 11, 5), (0, 5, 1), (0, 1, 7), (0, 7, 10), (0, 10, 11), (1, 5, 9), (5, 11, 4), (11, 10, 2), (10, 7, 6),
              (7, 1, 8), (3, 9, 4), (3, 4, 2), (3, 2, 6), (3, 6, 8), (3, 8, 9), (4, 9, 5), (2, 4, 11), (6, 2, 10),
              (8, 6, 7), (9, 8, 1)]
        low = (list(vs), list(fs))
        cache = {}

        def mid(i, j):
            key = (min(i, j), max(i, j))
            if key not in cache:
                vs.append(((vs[i] + vs[j]) / 2).normalized())
                cache[key] = len(vs) - 1
            return cache[key]
        nf = []
        for a, b, c in fs:
            ab, bc, ca = mid(a, b), mid(b, c), mid(c, a)
            nf += [(a, ab, ca), (b, bc, ab), (c, ca, bc), (ab, bc, ca)]
        _ICO = (low, (vs, nf))
    return _ICO


def blob(mat, center, radius, anchor, squash=(1, 1, 1), low=False, smooth=True, what="blob", spin=0.0):
    vs, fs = _ico()[0 if low else 1]
    p = _piece(mat, anchor, what, smooth)
    c = Vector(center)
    cs, sn = math.cos(spin), math.sin(spin)
    for v in vs:
        q = c + Vector(((v.x * cs - v.y * sn) * squash[0], (v.x * sn + v.y * cs) * squash[1], v.z * squash[2])) * radius
        p["verts"].append(tuple(q))
        p["t"].append(0.5 + 0.5 * v.z)
    p["faces"] = [tuple(f) for f in fs]
    return p


def gem(mat, center, radius, axis, anchor, sides=6, deep=0.55):
    """A cut gem: a flat table, a wide girdle, and a point behind that sits in its setting."""
    a = Vector(axis).normalized()
    c = Vector(center)
    p = _piece(mat, anchor, "gem")
    rings = [_ring(c - a * (radius * deep), a, radius * 0.45, sides), _ring(c, a, radius, sides),
             _ring(c + a * (radius * 0.50), a, radius * 0.58, sides)]
    _add_loft(p, rings, [0.0, 0.5, 1.0])
    return p


def pearl(mat, center, radius, anchor):
    return blob(mat, center, radius, anchor, low=True, smooth=True, what="pearl")


BOLT = [(-0.15, 0.0), (0.12, 0.0), (0.19, 0.40), (0.40, 0.40), (0.07, 0.84), (0.23, 0.84), (-0.15, 1.36), (-0.08, 0.96),
        (-0.26, 0.96), (0.05, 0.56), (-0.14, 0.56)]


def bolt(mat, base, up, side, size, thick, anchor=None):
    """A chunky lightning bolt standing on base, pointing along up, flat in the (up, side) plane. Its edges are a deeper
    yellow than its face (t below 0), so the zigzag reads from far off."""
    up = Vector(up).normalized()
    side = Vector(side)
    side = (side - up * side.dot(up)).normalized()
    nrm = up.cross(side).normalized()
    b = Vector(base) - up * (0.12 * size)
    p = _piece(mat, anchor or base, "bolt")
    n = len(BOLT)
    for s in (-1, 1):
        for x, y in BOLT:
            p["verts"].append(tuple(b + side * (x * size) + up * (y * size) + nrm * (s * thick / 2)))
            p["t"].append(min(1.0, y / 1.36))
    p["faces"].append(tuple(range(n)))
    p["faces"].append(tuple(n + i for i in reversed(range(n))))
    for i in range(n):
        j = (i + 1) % n
        p["faces"].append((i, n + i, n + j, j))
    p["edge"] = set(range(2, 2 + n))         # these faces are the bolt's edges
    return p


def star(mat, center, normal, up, r_out, r_in, thick, anchor, points=5):
    nrm = Vector(normal).normalized()
    up = Vector(up)
    up = (up - nrm * up.dot(nrm)).normalized()
    side = up.cross(nrm).normalized()
    c = Vector(center)
    p = _piece(mat, anchor, "star")
    outline = []
    for i in range(points * 2):
        ang = math.pi / 2 + math.pi * i / points
        r = r_out if i % 2 == 0 else r_in
        outline.append((math.cos(ang) * r, math.sin(ang) * r))
    n = len(outline)
    for x, y in outline:                     # a thin rim: the star is two low pyramids back to back
        p["verts"].append(tuple(c + side * x + up * y))
        p["t"].append(math.hypot(x, y) / r_out)
    p["verts"] += [tuple(c + nrm * thick), tuple(c - nrm * thick)]
    p["t"] += [0.0, 0.0]
    for i in range(n):
        j = (i + 1) % n
        p["faces"] += [(i, j, n), (j, i, n + 1)]
    return p


def torus(mat, center, axis, R, r, anchor, seg=28, sides=6, flat=1.0, what="torus", smooth=True):
    a, u, v = _basis(axis)
    c = Vector(center)
    p = _piece(mat, anchor, what, smooth)
    for i in range(seg):
        ang = math.tau * i / seg
        d = u * math.cos(ang) + v * math.sin(ang)
        for j in range(sides):
            b = math.tau * (j + 0.5) / sides
            p["verts"].append(tuple(c + d * (R + math.cos(b) * r) + a * (math.sin(b) * r * flat)))
            p["t"].append(i / seg)
    for i in range(seg):
        i2 = (i + 1) % seg
        for j in range(sides):
            j2 = (j + 1) % sides
            p["faces"].append((i * sides + j, i2 * sides + j, i2 * sides + j2, i * sides + j2))
    return p


def loop_band(mat, loop_lo, loop_hi, loop_in_hi, loop_in_lo, anchor, what="band"):
    """A closed band from four loops of the same length: the outer wall's foot and top, the inner wall's top and foot."""
    p = _piece(mat, anchor, what)
    rings = [loop_lo, loop_hi, loop_in_hi, loop_in_lo]
    n = len(loop_lo)
    for k, ring in enumerate(rings):
        for q in ring:
            p["verts"].append(tuple(q))
            p["t"].append(0.0 if k in (0, 3) else 1.0)
    for k in range(4):
        k2 = (k + 1) % 4
        for i in range(n):
            j = (i + 1) % n
            p["faces"].append((k * n + i, k * n + j, k2 * n + j, k2 * n + i))
    return p


def disc(mat, center, axis, r, thick, anchor, sides=12, dome=0.0):
    a = Vector(axis).normalized()
    c = Vector(center)
    p = _piece(mat, anchor, "disc")
    rings = [_ring(c - a * (thick * 0.6), a, r, sides), _ring(c + a * (thick * 0.4), a, r, sides)]
    if dome:
        rings.append(_ring(c + a * (thick * (0.4 + dome)), a, r * 0.82, sides))
    _add_loft(p, rings, [0.0, 0.8, 1.0][:len(rings)])
    return p


def crown(center, up, fwd, r, height, anchor, points=6, foot=None):
    """A gold crown in one piece: a flared band whose top edge runs up and down in points, a pearl on every point, jewels
    round the band. foot: how far the band reaches below center (it stands on a rounded head)."""
    up = Vector(up).normalized()
    fwd = (Vector(fwd) - up * Vector(fwd).dot(up)).normalized()
    side = fwd.cross(up).normalized()
    c = Vector(center)
    n = points * 2
    foot = height * 0.12 if foot is None else foot
    thick = r * 0.14

    def ring(h_of, rr):
        out = []
        for i in range(n):
            ang = math.tau * i / n
            d = fwd * math.cos(ang) + side * math.sin(ang)
            h = h_of(i)
            out.append(c + up * h + d * (rr * (1.0 + 0.20 * max(h, 0.0) / height)))
        return out

    def top(i):
        return height if i % 2 == 0 else height * 0.50
    p = _piece(MP.GOLD, anchor, "crown")
    rings = [ring(lambda i: -foot, r + thick), ring(lambda i: height * 0.30, r + thick), ring(top, r + thick * 0.75),
             ring(top, r - thick * 0.1), ring(lambda i: -foot, r)]
    for k, rg in enumerate(rings):
        for q in rg:
            p["verts"].append(tuple(q))
            p["t"].append((0.0, 0.45, 1.0, 1.0, 0.0)[k])
    m = len(rings)
    for k in range(m):
        k2 = (k + 1) % m
        for i in range(n):
            j = (i + 1) % n
            p["faces"].append((k * n + i, k * n + j, k2 * n + j, k2 * n + i))
    out = [p]
    for i in range(0, n, 2):
        ang = math.tau * i / n
        d = fwd * math.cos(ang) + side * math.sin(ang)
        out.append(pearl(MP.GOLD, c + up * (height * 1.07) + d * ((r + thick * 0.4) * 1.21), r * 0.15, anchor))
        out.append(gem(MP.GEM_RED if i % 4 == 0 else MP.GEM_BLUE, c + up * (height * 0.20) + d * (r + thick * 1.08),
                       r * (0.22 if i == 0 else 0.15), d, anchor, sides=6 if i == 0 else 5))
    return out


# ------------------------------------------------------------------ 2D hulls, for bands that fit a limb's own outline

def hull2(pts):
    pts = sorted(set((round(float(x), 5), round(float(y), 5)) for x, y in pts))
    if len(pts) < 3:
        return pts

    def half(ps):
        out = []
        for p in ps:
            while len(out) >= 2 and (out[-1][0] - out[-2][0]) * (p[1] - out[-2][1]) - (out[-1][1] - out[-2][1]) * (p[0] - out[-2][0]) <= 1e-9:
                out.pop()
            out.append(p)
        return out
    lo, hi = half(pts), half(pts[::-1])
    return lo[:-1] + hi[:-1]


def area2(h):
    return 0.5 * abs(sum(h[i][0] * h[(i + 1) % len(h)][1] - h[(i + 1) % len(h)][0] * h[i][1] for i in range(len(h))))


def around(h):
    return sum(math.hypot(h[i][0] - h[(i + 1) % len(h)][0], h[i][1] - h[(i + 1) % len(h)][1]) for i in range(len(h)))


def offset2(h, d, bevel):
    """The hull moved out by d, every corner cut by bevel: counter-clockwise points."""
    n = len(h)
    if sum(h[i][0] * h[(i + 1) % n][1] - h[(i + 1) % n][0] * h[i][1] for i in range(n)) < 0:
        h = h[::-1]
    lines = []
    for i in range(n):
        (x0, y0), (x1, y1) = h[i], h[(i + 1) % n]
        ln = max(math.hypot(x1 - x0, y1 - y0), 1e-9)
        nx, ny = (y1 - y0) / ln, -(x1 - x0) / ln
        lines.append((nx, ny, nx * x0 + ny * y0 + d))
    out = []
    for i in range(n):
        a, b = lines[i - 1], lines[i]
        det = a[0] * b[1] - a[1] * b[0]
        if abs(det) < 1e-6:
            out.append((h[i][0] + b[0] * d, h[i][1] + b[1] * d))
            continue
        x, y = (a[2] * b[1] - b[2] * a[1]) / det, (a[0] * b[2] - b[0] * a[2]) / det
        turn = math.acos(max(-1.0, min(1.0, a[0] * b[0] + a[1] * b[1])))
        if turn > 0.6 and bevel > 0:
            ta, tb = (-a[1], a[0]), (-b[1], b[0])                 # along each edge
            k = min(bevel, 0.4 * math.hypot(h[i][0] - h[i - 1][0], h[i][1] - h[i - 1][1]),
                    0.4 * math.hypot(h[(i + 1) % n][0] - h[i][0], h[(i + 1) % n][1] - h[i][1]))
            out.append((x - ta[0] * k, y - ta[1] * k))
            out.append((x + tb[0] * k, y + tb[1] * k))
        else:
            out.append((x, y))
    return out


def thin(h, most):
    """Fewer corners: drop the corner that cuts off least until there are no more than `most`."""
    h = list(h)
    while len(h) > most:
        k = min(range(len(h)), key=lambda i: abs((h[i][0] - h[i - 1][0]) * (h[(i + 1) % len(h)][1] - h[i - 1][1])
                                                 - (h[i][1] - h[i - 1][1]) * (h[(i + 1) % len(h)][0] - h[i - 1][0])))
        h.pop(k)
    return h


# ------------------------------------------------------------------ the animal

KLASS = (("eye", r"^(Lid|Eye)"), ("head", r"^(Head|Crab)$"), ("face", r"^(Jaw|Tongue|Trunk|TrunkTip|Nod)"),
         ("ear", r"^(Ear|Ant|Crest|Fringe|Spike)"), ("horn", r"^Horn"),
         ("hat", r"^(Hat|Cap|CapTip|CapH|Pail|Bobble|Glasses|Flame|Chip|Bird|Snow|Fish|MittL|MittR)$"),
         ("limb", r"^(Leg|Shin|Foot|Arm|Fore|Claw|Pin|Flipper|Ten)"), ("wing", r"^(Wing|Wingl|Tip[LR]|Fan[LRC]$)"),
         ("tail", r"^(Tail|Fluke|Fan$|Rattle)"), ("fin", r"^(Fin|Back)"),
         ("torso", r"^(Root|Body|Chest|Neck\d?|Coil|Ring|Can)$"))


def klass(name):
    for k, rx in KLASS:
        if re.match(rx, name):
            return k
    return "prop"                            # a parasol, a bell, a beach ball, a cape ...


class Spot:
    """A place on the skin: p, n (its way out), k (its class), room (how wide a foot it can carry)."""
    __slots__ = ("p", "n", "k", "i", "room", "s")

    def __init__(self, p, n, k, i):
        self.p, self.n, self.k, self.i, self.room, self.s = Vector(p), Vector(n), k, i, 0.0, 0.0


class Body:
    def __init__(self, V, polys, weights, joints, eyes=(), fit=None):
        """V (n, 3) studs; polys: the skin's faces (eyelids and eyeballs left out); weights: {bone: share} a vertex; joints:
        bone -> Vector; eyes: [(middle, way out, half width, half height)]; fit: this animal's own corrections."""
        self.V, self.polys, self.weights, self.joints, self.eyes = V, polys, weights, joints, list(eyes)
        self.fit = dict(fit or {})
        self.dom = [max(w, key=w.get) if w else "" for w in weights]
        self.bvh = BVHTree.FromPolygons([tuple(v) for v in V], polys)
        self.pk = []                         # each face's class and bone
        self.pb = []
        for f in polys:
            acc = {}
            for vi in f:
                for b, w in weights[vi].items():
                    acc[b] = acc.get(b, 0.0) + w
            b = max(acc, key=acc.get)
            self.pb.append(b)
            self.pk.append(klass(b))
        if "head" not in self.pk:            # the pufferfish: its body is its head
            pass
        used = np.unique(np.concatenate([np.array(f) for f in polys]))
        P = V[used]
        self.lo, self.hi = Vector(P.min(0)), Vector(P.max(0))
        self.H = self.hi.z - self.lo.z
        k_of = np.array([klass(self.dom[i]) for i in used])
        core = P[np.isin(k_of, ("torso", "head", "face"))]
        if len(core) < 8:
            core = P
        a, b = np.percentile(core, 1, axis=0), np.percentile(core, 99, axis=0)
        self.clo, self.chi = Vector(a), Vector(b)
        d = np.maximum(b - a, 1e-3)
        self.U = float(np.prod(d) ** (1 / 3.0)) / 3.4 * float(self.fit.get("scale", 1.0))     # 1 on Steal a Ride's pony
        self.upright = bool(self.fit.get("upright", d[2] > 1.22 * d[1]))
        tor = P[k_of == "torso"] if (k_of == "torso").any() else core
        self.tlo, self.thi = Vector(np.percentile(tor, 1, axis=0)), Vector(np.percentile(tor, 99, axis=0))
        hd = P[k_of == "head"]
        if len(hd) < 4:
            hd = core[core[:, 2] > a[2] + 0.5 * d[2]]
        self.hlo, self.hhi = Vector(np.percentile(hd, 1, axis=0)), Vector(np.percentile(hd, 99, axis=0))
        ar, cx = 0.0, 0.0                    # the middle of the body from left to right, by skin (a prop on one side must not pull it)
        for f, k in zip(polys, self.pk):
            if k in ("torso", "head"):
                q = V[list(f)]
                a_ = sum(np.linalg.norm(np.cross(q[i] - q[0], q[i + 1] - q[0])) for i in range(1, len(f) - 1))
                ar, cx = ar + a_, cx + a_ * q[:, 0].mean()
        cx = cx / ar if ar else 0.0
        self.mid_x = 0.0 if abs(cx) < 0.10 * (self.chi.x - self.clo.x) else cx
        self.floor = self.lo.z
        self.HEAD = ("head",) if "head" in self.pk else ("torso",)
        self.hat = bool(self.fit.get("hat"))  # (the reference game's designer, 2026-11-30: "No head pieces on hats")
        self.eye_top = max((c[2] + hh for c, _, _, hh in self.eyes), default=self.hlo.z)

    # ---------------------------------------------------------------- rays
    def cast(self, o, d, dist=400.0):
        p, n, i, _ = self.bvh.ray_cast(Vector(o), Vector(d).normalized(), dist)
        return Spot(p, n, self.pk[i], i) if p is not None else None

    def casts(self, o, d, most=8):
        out, o, d = [], Vector(o), Vector(d).normalized()
        for _ in range(most):
            h = self.cast(o, d)
            if h is None:
                break
            out.append(h)
            o = h.p + d * 1e-3 * self.U
        return out

    def top(self, x, y):
        return self.cast((x, y, self.hi.z + 5), (0, 0, -1))

    def skin(self, p):
        """How the skin at p is held: {bone: share}. A brick animal's faces are each held by one bone only."""
        loc, _, i, _ = self.bvh.find_nearest(Vector(p))
        f = self.polys[i]
        w = poly_3d_calc([Vector(self.V[v]) for v in f], loc)
        acc = {}
        for vi, k in zip(f, w):
            for b, x in self.weights[vi].items():
                acc[b] = acc.get(b, 0.0) + x * k
        acc = {b: x for b, x in acc.items() if klass(b) != "eye" and x > 0.02}
        top4 = sorted(acc, key=acc.get)[-4:]
        s = sum(acc[b] for b in top4) or 1.0
        return {b: acc[b] / s for b in top4}

    def inside(self, p):
        """Signed distance to the skin: under 0 is inside."""
        loc, n, i, dist = self.bvh.find_nearest(Vector(p))
        return dist if (Vector(p) - loc).dot(n) >= 0 else -dist

    def width(self, s, most=0.6):
        """How wide a foot the skin at spot s can carry: the biggest circle round it whose rim still has skin under it."""
        n, u, v = _basis(s.n)
        best = 0.0
        for k in range(1, 9):
            r = most * self.U * k / 8.0
            ok = 0
            for d in (u, -u, v, -v, (u + v) * 0.707, (u - v) * 0.707, (v - u) * 0.707, -(u + v) * 0.707):
                o = s.p + d * r + n * r * 0.8
                h = self.cast(o, -n, r * 1.6)
                ok += h is not None
            if ok < 7:
                break
            best = r
        s.room = best
        return best

    def covers_eye(self, pts, grow=1.0):
        """Does any of these points stand in front of an eye?"""
        for c, n, hw, hh in self.eyes:
            c, n = Vector(c), Vector(n).normalized()
            up = (UP - n * UP.dot(n)).normalized()
            side = up.cross(n)
            for q in pts:
                d = Vector(q) - c
                if d.dot(n) < -0.6 * max(hw, hh):
                    continue
                if abs(d.dot(side)) < hw * 1.35 * grow and -hh * 1.35 * grow < d.dot(up) < hh * 1.5 * grow and d.dot(n) < 14 * hh:
                    return True
        return False

    # ---------------------------------------------------------------- places
    def ridge(self, step, first=0.0):
        """Spots along its back, from the head to the tail: over the top of a four-legged animal; over the top of the head and
        down the back of one that stands upright. step: studs between two."""
        path = []
        x = self.mid_x
        zmin = self.floor + 0.22 * self.H
        ok = ("torso", "head", "tail", "face")
        y0, y1 = self.lo.y, self.hi.y
        last = None
        for i in range(121):
            y = y0 + (y1 - y0) * i / 120
            row = []
            for k in range(41):
                h = self.top(self.lo.x + (self.hi.x - self.lo.x) * k / 40, y)
                if h and h.k in ok and h.n.z > 0.30:
                    row.append(h)
            if not row:
                continue
            high = max(h.p.z for h in row)
            crest = [h for h in row if h.p.z > high - 0.22 * self.U]
            xc = sum(h.p.x for h in crest) / len(crest)
            if abs(xc - x) < 0.16 * (self.chi.x - self.clo.x):
                xc = x                       # a straight animal's pieces stand on its middle line exactly
            if last is not None:             # one line, without jumps from side to side
                xc = last + max(-0.30 * self.U, min(0.30 * self.U, xc - last))
            h = self.top(xc, y)
            if not h or h.k not in ok or h.n.z < 0.42 or h.p.z < zmin:
                continue
            last = xc
            if self.upright and h.p.z < self.clo.z + 0.55 * (self.chi.z - self.clo.z):
                continue
            path.append(h)
        if self.upright:
            tail = []
            for i in range(121):
                z = self.hi.z - (self.hi.z - zmin) * i / 120
                h = self.cast((x, self.hi.y + 5, z), (0, -1, 0))
                if h and h.n.y > 0.45 and h.k in ("torso", "head"):
                    tail.append(h)
            path += tail
        brow = self.hlo.y + 0.40 * (self.hhi.y - self.hlo.y)
        for c, n, _, _ in self.eyes:         # nothing on the face in front of its eyes (a toucan's beak is most of its head)
            brow = max(brow, c[1] + (0.35 if abs(n[1]) > 0.5 else 0.10) * self.U)
        path = [h for h in path if not (h.k in (("head", "face") if "head" in self.pk else ("torso", "head", "face")) and h.p.y < brow and h.n.z > 0.4)]
        if not path:                         # (the brow and the nose stay clear)
            return []
        for h in path:
            self.width(h)
        arc = [0.0]
        for x, y in zip(path, path[1:]):
            arc.append(arc[-1] + min((x.p - y.p).length, 0.5 * step))
        n = max(1, int(round(arc[-1] / step)))
        out = []
        for k in range(n):
            want, win = (k + 0.5) / n * arc[-1], 0.34 * arc[-1] / n
            near = [(min(h.room, 0.30 * self.U) - 0.10 * abs(t - want), h) for h, t in zip(path, arc) if abs(t - want) <= win]
            if near:
                h = max(near, key=lambda q: q[0])[1]
                if h.room > 0.07 * self.U and all((h.p - o.p).length > 0.55 * step for o in out):
                    out.append(h)
        if self.hat:
            out = [h for h in out if h.k not in ("head", "face")]
        for q in self.fit.get("spots", []):  # more of them, where this animal's own file says
            loc, n, i, _ = self.bvh.find_nearest(Vector(q))
            h = Spot(loc, n, self.pk[i], i)
            self.width(h)
            h.room = max(h.room, 0.10 * self.U)
            out.append(h)
        if self.fit.get("ridge") is False:
            out = out[len(out) - len(self.fit.get("spots", [])):]
        for k, h in enumerate(out):
            h.s = k / max(len(out) - 1, 1)
        return out

    def shoulders(self):
        """One spot high on each side: for an animal that wears nothing on its head."""
        out = []
        y = (self.tlo.y + self.thi.y) / 2
        for sg in (1, -1):
            for t in (0.80, 0.70, 0.60, 0.88):
                h = self.cast((self.mid_x + sg * (self.hi.x - self.lo.x), y, self.tlo.z + (self.thi.z - self.tlo.z) * t), (-sg, 0, 0))
                if h and h.k in (("torso", "limb", "wing") if self.hat else ("torso", "limb")) and abs(h.n.x) > 0.5:
                    self.width(h)
                    if h.room > 0.10 * self.U:
                        h.s = 0.4
                        out.append(h)
                        break
        return out

    def waist(self):
        """A ring round the body of an upright animal with nothing over its head: (middle, axis, radius, where it is held) or
        None. Below the face, at the height where the body is narrowest."""
        far = (self.hi - self.lo).length
        eye_low = min((c[2] - hh for c, _, _, hh in self.eyes), default=self.thi.z)
        best = None
        own = self.fit.get("ring")           # this animal's own height for it
        own = own if isinstance(own, (int, float)) and not isinstance(own, bool) else None
        for t in (0.25, 0.4, 0.55, 0.7, 0.85, 1.0):
            z = self.tlo.z + (self.thi.z - self.tlo.z) * t
            if own is not None:
                z = own
            elif z > eye_low - 0.45 * self.U and best:
                break
            c = Vector((self.mid_x, (self.tlo.y + self.thi.y) / 2, z))
            for ax in ((0.30, -0.22, 1.0), (0.22, 0.30, 1.0), (-0.28, 0.12, 1.0)):
                a, u, v = _basis(ax)
                r = 0.0
                for i in range(48):
                    d = u * math.cos(math.tau * i / 48) + v * math.sin(math.tau * i / 48)
                    h = self.cast(c + d * far, -d, far)
                    if h and h.k not in ("prop", "wing"):
                        r = max(r, (h.p - c).length)
                R = r * 1.05 + 0.14 * self.U
                low = c.z - R * math.sqrt(max(0.0, 1 - a.z * a.z))
                s = R + 3.0 * max(0.0, self.floor + 0.12 * self.U - low)
                if best is None or s < best[0]:
                    best = (s, c, a, R)
        if best is None:
            return None
        loc, _, _, _ = self.bvh.find_nearest(best[1])
        return best[1], best[2], best[3], loc

    def seat(self):
        """Where a crown sits: (center Spot, radius, how far the skin falls away under its rim), or None."""
        if self.hat:
            return None
        if "seat" in self.fit:
            f = self.fit["seat"]
            if f is False:
                return None
            h = self.top(f[0], f[1])
            return h, f[2] * self.U, (f[3] if len(f) > 3 else 0.12) * self.U
        hx0, hx1, hy0, hy1 = self.hlo.x, self.hhi.x, self.hlo.y, self.hhi.y
        hw = max(hx1 - hx0, 1e-3) / 2
        ok = self.HEAD + ("hat",)
        best, bs = None, -1e9
        cx = (hx0 + hx1) / 2
        ztop = max((h.p.z for h in (self.top(cx + dx * hw, hy0 + (hy1 - hy0) * k / 12) for k in range(13) for dx in (-0.3, 0, 0.3))
                    if h and h.k in ok), default=self.hhi.z)
        for k in range(1, 16):
            y = hy0 + (hy1 - hy0) * k / 16
            c = self.top(cx, y)
            if not c or c.k not in ok:
                continue
            for rk in (0.56, 0.50, 0.44, 0.38, 0.32, 0.26, 0.20):
                r = rk * hw
                zs = []
                for i in range(12):
                    a = math.tau * i / 12
                    h = self.top(cx + math.cos(a) * r, y + math.sin(a) * r)
                    if h and h.k in ok and h.n.z > 0.25:
                        zs.append(h.p.z)
                if len(zs) < 11:
                    continue
                fall = max(zs) - min(zs)
                if fall > 0.75 * r:
                    continue
                mz = sum(zs) / len(zs)
                s = (1.55 * r - 0.7 * fall - 0.62 * max(0.0, ztop - mz) - 0.14 * abs(y - (hy0 + 0.55 * (hy1 - hy0)))
                     + 0.35 * min(max(0.0, c.p.z - mz), 0.6 * r))
                if s > bs:
                    ctr = Spot((cx, y, sum(zs) / len(zs)), (0, 0, 1), c.k, c.i)
                    ctr.s = c.p.z            # how high it stands inside the rim (a tuft, a stem)
                    best, bs = (ctr, r, fall), s
        return best

    def crest(self, n, spread):
        """Spots across the top of the head, left to right."""
        out = []
        if self.hat or self.fit.get("crest") is False:
            return out
        s = self.seat()
        y = s[0].p.y if s else self.hlo.y + 0.6 * (self.hhi.y - self.hlo.y)
        if "crest" in self.fit:              # this animal's own line across the top of its head
            y = float(self.fit["crest"])
        cx = (self.hlo.x + self.hhi.x) / 2
        hw = (self.hhi.x - self.hlo.x) / 2
        for i in range(n):
            x = (i - (n - 1) / 2) / max((n - 1) / 2, 1) * spread * hw
            h = self.top(cx + x, y)
            if h and h.k in self.HEAD + ("hat",) and h.n.z > 0.3 and h.p.z > self.hlo.z + 0.45 * (self.hhi.z - self.hlo.z):
                self.width(h)
                h.s = x / max(hw, 1e-3)
                out.append(h)
        return out

    def eaves(self, n, gap, seed=3):
        """Spots on its underside where something can hang free: the chin, the rim of a scarf, the belly, wings, ears. The ones
        near an edge, where they are seen, come first."""
        if self.fit.get("eaves") is False:
            return []
        rng = random.Random(seed)
        g = 0.14 * self.U
        low = self.floor + max(0.13 * self.H, 0.34 * self.U)
        hits = {}
        nx, ny = int((self.hi.x - self.lo.x) / g) + 2, int((self.hi.y - self.lo.y) / g) + 2
        for i in range(nx):
            for j in range(ny):
                h = self.cast((self.lo.x + (i + 0.5) * g, self.lo.y + (j + 0.5) * g, self.lo.z - 5), UP)
                if h:
                    hits[(i, j)] = h
        cand = []
        for (i, j), h in hits.items():
            if h.n.z > -0.55 or h.p.z < low or h.k == "eye":
                continue
            if self.hat and (h.k == "hat" or (h.k in ("head", "ear", "horn") and h.p.z > self.eye_top - 0.15 * self.U)):
                continue
            if any(self.cast(h.p - UP * (0.22 * self.U), w, 0.20 * self.U) for w in AROUND):
                continue                     # a ledge on a flat face (a wing's frame): what hung here would lie on the face
            edge = 0
            for di in (-1, 0, 1):
                for dj in (-1, 0, 1):
                    o = hits.get((i + di, j + dj))
                    edge += o is None or abs(o.p.z - h.p.z) > 0.5 * self.U
            front = (self.hi.y - h.p.y) / max(self.hi.y - self.lo.y, 1e-3)
            out_ = max(abs(h.p.x - self.mid_x) / max(self.hi.x - self.lo.x, 1e-3), 0.0)
            cand.append((min(edge, 4) * 0.6 + front * 0.7 + out_ * 0.8 + rng.random() * 0.9, h))
        cand.sort(key=lambda c: -c[0])
        out = []
        for _, h in cand:
            if len(out) >= n:
                break
            if all((h.p - o.p).length > gap for o in out):
                h.s = (h.p.z - self.floor) / max(self.H, 1e-3)
                out.append(h)
        return out

    def chest(self):
        """The middle of its front, for a medallion: (Spot) or None."""
        if "chest" in self.fit:
            if self.fit["chest"] is False:
                return None
            x, z = self.fit["chest"]
            hs = [h for h in self.casts((x, self.lo.y - 5, z), BACK) if h.k in ("torso", "head") and h.n.y < -0.3]
            return hs[0] if hs else None
        best, bs = None, -1e9
        z0, z1 = self.tlo.z, self.thi.z
        for k in range(4, 19):
            z = z0 + (z1 - z0) * k / 20
            for x in (0.0, 0.12, -0.12):
                hs = self.casts((self.mid_x + x * self.U, self.lo.y - 5, z), BACK)
                if not hs or hs[0].k != "torso" or hs[0].n.y > -0.45:
                    continue
                h = hs[0]
                self.width(h, 0.5)
                s = min(h.room, 0.28 * self.U) / self.U * 4 - abs(k / 20 - 0.62) * 1.4 - abs(x) * 1.5 - 0.35 * (h.p.y - self.lo.y) / max(self.hi.y - self.lo.y, 1e-3)
                if s > bs:
                    best, bs = h, s
        return best if best is not None and best.room > 0.10 * self.U else None

    def slices(self, bones):
        """The narrow place of a limb (one bone and what hangs on it): (middle, axis, (u, v), hull) or None."""
        fs = [i for i, b in enumerate(self.pb) if b in bones]
        if len(fs) < 4:
            return None
        vs = np.array(sorted({v for i in fs for v in self.polys[i] if self.dom[v] in bones}))
        if len(vs) < 6:
            return None
        P = self.V[vs]
        j = np.array(self.joints[bones[0]])
        far = P[np.argsort(-np.linalg.norm(P - j, axis=1))[:max(4, len(P) // 4)]].mean(0)
        ax = far - j
        L = float(np.linalg.norm(ax))
        if L < 0.35 * self.U:
            return None
        ax /= L
        if abs(ax[2]) > 0.86:                # an upright leg is cut level
            ax = np.array([0, 0, math.copysign(1.0, ax[2])])
            L = float(((P - j) @ ax).max())
        a, u, v = _basis(ax)
        un, vn = np.array(u), np.array(v)
        tris = []
        for i in fs:
            f = self.polys[i]
            tris += [(f[0], f[k], f[k + 1]) for k in range(1, len(f) - 1)]
        best = None
        for k in range(5, 12):
            t = k / 18.0 * L
            c = j + ax * t
            d = (self.V - c) @ ax
            pts = []
            for tr in tris:
                for x, y in ((tr[0], tr[1]), (tr[1], tr[2]), (tr[2], tr[0])):
                    if (d[x] > 0) != (d[y] > 0):
                        q = self.V[x] + (self.V[y] - self.V[x]) * (d[x] / (d[x] - d[y]))
                        pts.append(((q - c) @ un, (q - c) @ vn))
            if len(pts) < 6:
                continue
            h = hull2(pts)
            if len(h) < 3:
                continue
            ar = area2(h)
            s = ar * (1.0 + 0.5 * abs(k / 18.0 - 0.52))
            if ar > 1e-4 and (best is None or s < best[0]):
                best = (s, Vector(c), Vector(ax), (u, v), h)
        return best[1:] if best else None

    def tall(self, bone):
        """How high the skin of one bone is, from its lowest to its highest corner."""
        z = [self.V[i][2] for i, d in enumerate(self.dom) if d == bone]
        return float(max(z) - min(z)) if z else 0.0

    def limbs(self, kinds):
        return [b for b in sorted(set(self.pb)) if klass(b) in kinds]


# ------------------------------------------------------------------ what each mutation adds

def fit_band(body, bones, mat, height, thick):
    """A band that fits a limb's own outline -> (piece, middle of the cut, (u, v), its outline, axis), or None."""
    got = body.slices(bones)
    if got is None:
        return None
    c, ax, (u, v), h = got
    if around(h) > 4.6 * body.U or around(h) < 0.35 * body.U:
        return None
    h = thin(h, 12)

    def ring(d, up):
        return [c + u * x + v * y + ax * up for x, y in offset2(h, d, 0.09 * body.U)]
    lo, hi = ring(0.012 * body.U + thick, -height / 2), ring(0.012 * body.U + thick, height / 2)
    ihi, ilo = ring(-0.55 * thick, height / 2), ring(-0.55 * thick, -height / 2)
    if len(lo) != len(ilo):
        return None
    mid = c + u * (sum(x for x, _ in h) / len(h)) + v * (sum(y for _, y in h) / len(h))
    far = max(h, key=lambda q: (u * q[0] + v * q[1]).length)
    return loop_band(mat, lo, hi, ihi, ilo, tuple(c + u * far[0] + v * far[1])), c, (u, v), h, ax


def rim_point(c, u, v, h, way):
    """The point of hull h in the direction `way`, from its middle."""
    mx, my = sum(x for x, _ in h) / len(h), sum(y for _, y in h) / len(h)
    d = Vector(way)
    dx, dy = d.dot(u), d.dot(v)
    ln = math.hypot(dx, dy)
    if ln < 1e-6:
        return None, None
    dx, dy = dx / ln, dy / ln
    best = 0.0
    for i in range(len(h)):
        (x0, y0), (x1, y1) = h[i], h[(i + 1) % len(h)]
        ex, ey = x1 - x0, y1 - y0
        det = dx * -ey + ex * dy
        if abs(det) < 1e-9:
            continue
        t = ((x0 - mx) * -ey + ex * (y0 - my)) / det
        s = (dx * (y0 - my) - dy * (x0 - mx)) / det
        if t > 0 and -1e-6 <= s <= 1 + 1e-6:
            best = max(best, t)
    w = u * dx + v * dy
    return c + u * mx + v * my + w * best, w


def plan(mu, body, seed=7):
    """The add-on pieces of mutation mu for this animal."""
    rng = random.Random(seed + sum(map(ord, mu)))
    U = body.U
    out = []

    def put(p, guard=True):
        if guard and body.covers_eye(p["verts"]):
            return False
        out.append(p)
        return True

    def lean(s, k=0.62):
        """Which way a piece on spot s points: out of the skin, and up (back a little on an upright animal's back)."""
        return (s.n * k + UP * (1 - k) + BACK * 0.12).normalized()

    def cluster(mat, s, n, length, r, sides=6, mid=0.64):
        """A bunch of crystals on spot s: one in the middle, smaller ones leaning out round it."""
        r = min(r, 0.80 * s.room) if s.room else r
        d0 = lean(s)
        a, u, v = _basis(s.n)
        rot = rng.uniform(0, 6)
        put(crystal(mat, s.p, d0, length, r, sides, rot, mid=mid))
        for i in range(n - 1):
            ang = rot + math.tau * i / max(n - 1, 1)
            w = u * math.cos(ang) + v * math.sin(ang)
            q = s.p + w * (r * 1.20)
            h = body.cast(q + s.n * 0.6 * U, -s.n, 1.2 * U)
            if h is None or (h.p - q).length > 0.4 * U:
                continue
            put(crystal(mat, h.p, (d0 + w * 0.55).normalized(), length * rng.uniform(0.50, 0.70), r * 0.74, sides, rng.uniform(0, 6), mid=mid))

    hw = (body.hhi.x - body.hlo.x) / 2
    UH = max(0.85 * U, min(1.45 * U, 0.5 * U + 0.45 * hw))      # the head's own scale: a big head wears big pieces
    seat = body.seat()

    def crowned(s, k=1.3):
        """Is this spot where the head piece stands?"""
        return seat is not None and s.k in ("head", "face", "hat") and s.n.z > 0.5 and (s.p - seat[0].p).length < k * seat[1]

    ridge = body.ridge(0.74 * U)
    back = [s for s in ridge if not crowned(s)]

    def swell(s):
        """Biggest over the shoulders, smaller toward the tail."""
        return 0.66 + 0.34 * math.sin(math.pi * min(1.0, 0.25 + 0.72 * s.s))
    bare_head = seat is None                 # a hat, or no room between horns: its shoulders wear something instead
    sides = body.shoulders() if bare_head and mu in ("Frozen", "Lava", "Rainbow", "Galaxy") else []
    if bare_head:                            # and what it does wear is bigger, closer together, and it has an emblem on its chest
        back = [s for s in body.ridge(0.60 * U) if not crowned(s)]
    kb = 1.28 if bare_head else 1.0

    def emblem():
        """The middle of its front, for an animal with nothing on its head: the look's own sign, as Golden has its medallion."""
        c = body.chest() if bare_head else None
        if c is None:
            return
        d = (c.n + FRONT * 0.5).normalized()
        r = min(0.34 * U, 1.1 * c.room)
        up = (UP - d * UP.dot(d)).normalized()
        across = up.cross(d)
        ways = [up * math.cos(math.tau * i / 6) + across * math.sin(math.tau * i / 6) for i in range(6)]
        if mu == "Frozen":                   # a snowflake of ice
            put(gem(MP.ICE, c.p + d * (0.05 * U), r * 0.46, d, c.p, sides=6))
            for w in ways:
                put(crystal(MP.ICE, c.p + d * (0.04 * U) + w * (r * 0.30), (w + d * 0.22).normalized(), r * 0.95, r * 0.20, 4, 0.785))
        elif mu == "Lava":                   # a coal of magma in a ring of obsidian
            put(gem(MP.MAGMA, c.p + d * (0.10 * U), r * 0.62, d, c.p, sides=7))
            for w in ways:
                put(rock_spike(MP.OBSIDIAN, c.p + w * (r * 0.62), (w + d * 0.75).normalized(), r * 0.75, r * 0.26, rng, 4))
        elif mu == "Storm":                  # a lightning bolt
            put(bolt(MP.BOLT, c.p - up * (0.46 * U) + d * (0.05 * U), up, across, 0.74 * U, 0.16 * U, c.p))
        elif mu == "Rainbow":                # a prism
            put(gem(MP.PRISM, c.p + d * (0.11 * U), r * 0.60, d, c.p, sides=6))
            for w in ways[::2]:
                put(crystal(MP.PRISM, c.p + d * (0.03 * U) + w * (r * 0.40), (w + d * 0.30).normalized(), r * 0.80, r * 0.24, 4, 0.785, mid=0.5))
        elif mu == "Galaxy":                 # a star
            put(star(MP.STARGOLD, c.p + d * (0.05 * U), d, up, r * 1.05, r * 0.46, 0.15 * U, c.p))

    emblem()

    # ---------------------------------------------------------------- Golden
    if mu == "Golden":
        if seat:
            c, r, fall = seat
            r = max(0.30 * U, min(r, 0.70 * UH))
            for x_, y_, r_ in body.fit.get("crowns", []):        # more than one: on each of a frog's eyes
                h_ = body.top(x_, y_)
                for p in crown(h_.p, UP, FRONT, r_ * U, 1.02 * r_ * U, h_.p, points=6, foot=0.10 * r_ * U):
                    put(p, guard=False)
            if body.fit.get("crown") is not False and not body.fit.get("crowns"):
                for p in crown(c.p, UP + BACK * 0.03, FRONT, r, 1.02 * r, c.p, points=6, foot=fall * 0.6 + 0.10 * r):
                    put(p, guard=False)
        cuffs = 0
        bare = body.fit.get("cuffs") is False
        for b in () if bare else body.limbs(("limb",)):
            if b.startswith(("Pin", "Ten", "Fore", "Shin")) or (b.startswith("Foot") and body.tall(b) < 0.5 * U):
                continue
            fam = [b] + [x for x in sorted(set(body.pb)) if x.startswith(("Fore", "Shin")) and x[4:] == b[3:]]
            got = fit_band(body, fam, MP.GOLD, 0.25 * U, 0.06 * U)
            if got is None:
                continue
            p, c, (u, v), h, ax = got
            put(p)
            cuffs += 1
            q, w = rim_point(c, u, v, h, FRONT)
            if q is not None:
                put(gem(MP.GEM_BLUE, q + w * (0.085 * U), 0.09 * U, w, p["anchor"]))
        for b in () if bare else body.limbs(("wing",)):      # a bird's short wing wears a bracelet; a real wing does not
            got = fit_band(body, [b], MP.GOLD, 0.22 * U, 0.055 * U)
            if got and around(got[3]) < 3.4 * U:
                p, c, (u, v), h, ax = got
                put(p)
                cuffs += 1
                q, w = rim_point(c, u, v, h, Vector((math.copysign(1, c.x - body.mid_x), 0, 0)))
                if q is not None:
                    put(gem(MP.GEM_BLUE, q + w * (0.08 * U), 0.095 * U, w, p["anchor"]))
        for b in body.limbs(("tail",)):
            if b in ("Tail", "Tail1", "Tail2"):
                got = fit_band(body, [b], MP.GOLD, 0.20 * U, 0.05 * U)
                if got and around(got[3]) < 3.0 * U:
                    put(got[0])
                    break
        c = body.chest()
        if c is not None:
            r = min(0.31 * U, 0.95 * c.room)
            d = (c.n + FRONT * 0.5).normalized()
            put(disc(MP.GOLD, c.p + d * (0.02 * U), d, r, 0.10 * U, c.p, sides=12))
            put(torus(MP.GOLD, c.p + d * (0.05 * U), d, r * 0.96, 0.18 * r, c.p, seg=14, sides=4, what="rim", smooth=False))
            put(gem(MP.GEM_RED, c.p + d * (0.10 * U), r * 0.60, d, c.p, sides=8))
        if cuffs < 4 or not seat:            # little to wear a cuff on, or no crown: gold studs and jewels down the back instead
            for k, s in enumerate(body.ridge(0.60 * U)):
                r = min(0.19 * U, 0.8 * s.room)
                if crowned(s, 1.5):
                    continue
                put(crystal(MP.GOLD, s.p, s.n, 0.17 * U, r, sides=4, rot=0.785, mid=0.35, base_k=1.0, sink=0.3))
                put(gem((MP.GEM_RED, MP.GEM_GREEN, MP.GEM_BLUE)[k % 3], s.p + s.n * (0.13 * U), r * 0.66, s.n, s.p, sides=6))

    # ---------------------------------------------------------------- Frozen
    elif mu == "Frozen":
        for s in body.crest(5, 0.74):
            k = 1 - 0.42 * abs(s.s) / 0.74
            d = (UP + Vector((s.s * 0.80, 0.10, 0))).normalized()
            put(crystal(MP.ICE, s.p, d, 0.92 * UH * k, 0.20 * UH * k, 6, rng.uniform(0, 6)))
        for k, s in enumerate(back):
            cluster(MP.ICE, s, 4 if k % 2 == 0 else 3, (0.92 if k % 2 == 0 else 0.72) * U * kb * swell(s), 0.18 * U * kb)
        for s in sides:
            cluster(MP.ICE, s, 3, 0.80 * U, 0.17 * U)
        for s in body.eaves(11, 0.50 * U):
            r = rng.uniform(0.10, 0.155) * U
            ln = min(rng.uniform(0.46, 0.92) * U, 0.62 * (s.p.z - body.floor))
            put(icicle(MP.ICE, s.p, ln, min(r, 0.30 * ln), rot=rng.uniform(0, 1), lean=(rng.uniform(-0.06, 0.06), rng.uniform(-0.06, 0.06))))

    # ---------------------------------------------------------------- Lava
    elif mu == "Lava":
        for s in body.crest(2, 0.52):
            put(rock_spike(MP.OBSIDIAN, s.p, (math.copysign(0.46, s.s), 0.26, 1.0), 1.15 * UH, min(0.27 * UH, 1.2 * max(s.room, 0.16 * U)), rng))
        for s in body.crest(3, 0.20)[1:2]:
            put(rock_spike(MP.OBSIDIAN, s.p, (0, 0.14, 1.0), 0.74 * UH, min(0.20 * UH, 1.2 * max(s.room, 0.14 * U)), rng))
        for k, s in enumerate(back):
            r = min(0.27 * U * kb * swell(s), 0.95 * s.room)
            put(rock_spike(MP.OBSIDIAN, s.p, lean(s, 0.58) + BACK * 0.15, 1.10 * U * kb * swell(s), r, rng))
            a, u, v = _basis(s.n)
            side = u if abs(u.x) > abs(v.x) else v
            for sg in (1, -1):
                h = body.cast(s.p + side * (sg * 0.36 * U) + s.n * 0.6 * U, -s.n, 1.3 * U)
                if h and h.k in ("torso", "head", "tail") and k % 2 == 0:
                    put(rock_spike(MP.OBSIDIAN, h.p, (lean(s, 0.6) + side * (sg * 0.55)).normalized(), 0.62 * U * swell(s), min(0.17 * U, 0.85 * s.room), rng, 4))
        for s in sides:
            put(rock_spike(MP.OBSIDIAN, s.p, lean(s, 0.6), 1.0 * U, min(0.26 * U, 0.95 * s.room), rng))
        for s in body.eaves(8, 0.62 * U, seed=11):
            ln = min(rng.uniform(0.26, 0.46) * U, 0.5 * (s.p.z - body.floor))
            r = min(rng.uniform(0.10, 0.135) * U, 0.45 * ln)
            if put(icicle(MP.MAGMA, s.p, ln, r, rot=rng.uniform(0, 1))):
                put(blob(MP.MAGMA, s.p + Vector((0, 0, -ln - 0.10 * r)), r * 0.66, s.p, squash=(1, 1, 1.25), low=True, what="drop"))

    # ---------------------------------------------------------------- Storm
    elif mu == "Storm":
        def cloud(s, size, bolts):
            up = lean(s, 0.5)
            a, u, v = _basis(up)
            if abs(v.x) > abs(u.x):
                u, v = v, u
            u = u if u.x > 0 else -u         # across
            c0 = s.p + up * (0.10 * size)
            rot = rng.uniform(-0.25, 0.25)
            puffs = [(c0 + up * (0.16 * size), 0.36 * size, (1.18, 1.10, 0.84))]
            for i in range(5 if bolts > 2 else 4):
                ang = rot + math.tau * i / (5 if bolts > 2 else 4)
                w = u * math.cos(ang) + v * (math.sin(ang) * 0.82)
                puffs.append((c0 + w * (0.38 * size) + up * (rng.uniform(-0.05, 0.07) * size), rng.uniform(0.23, 0.29) * size, (1.14, 1.08, 0.85)))
            for q, r_, sq in puffs:
                b_ = blob(MP.CLOUD, q, r_, s.p, sq, what="cloud", smooth=False, spin=rng.uniform(0, 6))
                b_["within"] = [(o, o_r) for o, o_r, _ in puffs if o is not q]       # what is inside another puff is not drawn
                put(b_)
            for w, k in (((0, 1.0),) if bolts == 1 else ((-1, 0.86), (1, 0.86)) if bolts == 2 else ((0, 1.0), (-1, 0.80), (1, 0.80))):
                d = (up + u * (0.78 * w)).normalized()
                f = (u if w <= 0 else -u) + v * (0.22 if w == 0 else 0.42)     # each turned a little: one of them reads from any side
                put(bolt(MP.BOLT, c0 + u * (0.33 * size * w) + up * ((0.50 if w == 0 else 0.30) * size), d, f, 0.68 * size * k, 0.14 * size, s.p))
        if seat:
            c, r, fall = seat
            s = Spot(c.p - UP * (fall * 0.5), UP, c.k, c.i)
            s.room = r
            cloud(s, 1.18 * UH, 3)
        if back and bare_head:               # no cloud on its head: three along its back
            n = len(back)
            for k, s in enumerate([back[0], back[n // 2], back[-1]] if n > 2 else back):
                cloud(s, (1.15 if k == 0 else 1.0) * U * swell(s), 3 if k == 0 else 2)
        elif back:
            n = len(back)
            for s in ([back[n // 4], back[-1 - n // 4]] if n > 3 else back[:1]):
                cloud(s, 0.95 * U * swell(s), 2)

    # ---------------------------------------------------------------- Rainbow
    elif mu == "Rainbow":
        for s in body.crest(5, 0.74):
            k = 1 - 0.42 * abs(s.s) / 0.74
            d = (UP + Vector((s.s * 0.85, 0.06, 0))).normalized()
            put(crystal(MP.PRISM, s.p, d, 0.94 * UH * k, 0.22 * UH * k, 4, rng.uniform(0, 6), mid=0.5))
        for k, s in enumerate(back):
            cluster(MP.PRISM, s, 4 if k % 2 == 0 else 3, (0.90 if k % 2 == 0 else 0.70) * U * kb * swell(s), 0.19 * U * kb, sides=4, mid=0.5)
        for s in sides:
            cluster(MP.PRISM, s, 3, 0.80 * U, 0.18 * U, sides=4, mid=0.5)

    # ---------------------------------------------------------------- Galaxy
    elif mu == "Galaxy":
        # (Roll Up Animals, step 10: BIBLE.md 9, "nothing floats over the head", so never Unbox's halo above the head;
        # an animal with a seat for one gets the ring round its waist, or the ringed planet on its back)
        if seat and body.fit.get("halo_over_head"):
            c, r, fall = seat
            R = max(0.50 * U, min(1.05 * UH, hw * 0.86))
            top = max(c.p.z, c.s or c.p.z)
            ctr = Vector((c.p.x, c.p.y + 0.04 * U, top + 0.40 * UH))
            if "halo" in body.fit:           # this animal's own place for it: x, y, z, radius
                ctr, R = Vector(body.fit["halo"][:3]), body.fit["halo"][3]
            ax = Vector((0.30, -0.22, 1.0)).normalized()
            put(torus(MP.HALO, ctr, ax, R, 0.12 * UH, c.p, seg=30, sides=6, flat=0.5, what="halo"), guard=False)
            a_, u_, v_ = _basis(ax)
            for ang, k in ((4.2, 1.0), (0.2, 0.76), (2.3, 0.88)):
                w = u_ * math.cos(ang) + v_ * math.sin(ang)
                put(star(MP.STARGOLD, ctr + w * R, (w * 0.5 + FRONT * 0.8), UP, 0.30 * UH * k, 0.14 * UH * k, 0.11 * UH * k, c.p), guard=False)
        elif body.fit.get("ring") is not False and body.upright:
            got = body.waist()
            if got:
                ctr, ax, R, hold = got
                put(torus(MP.HALO, ctr, ax, R, 0.12 * U, hold, seg=36, sides=6, flat=0.5, what="halo"), guard=False)
                a_, u_, v_ = _basis(ax)
                for ang, k in ((4.2, 1.0), (0.2, 0.76), (2.3, 0.88), (5.4, 0.7)):
                    w = u_ * math.cos(ang) + v_ * math.sin(ang)
                    put(star(MP.STARGOLD, ctr + w * R, w, UP, 0.34 * U * k, 0.16 * U * k, 0.12 * U * k, hold), guard=False)
        elif body.fit.get("ring") is not False and back:     # on all fours: a little ringed planet stands on its back
            s = max(back[:max(1, (len(back) + 1) // 2)], key=lambda q: min(q.room, 0.45 * U))
            r = 0.46 * U
            ctr = s.p + s.n * (0.80 * r) + UP * (0.12 * r)
            ax = Vector((0.42, -0.12, 1.0)).normalized()
            put(blob(MP.PLANET, ctr, r, s.p, what="planet", smooth=True))
            put(torus(MP.HALO, ctr, ax, 1.62 * r, 0.20 * r, s.p, seg=26, sides=6, flat=0.28, what="halo"))
            back = [q for q in back if (q.p - s.p).length > 1.1 * r]
        for s in sides:
            put(star(MP.STARGOLD, s.p + s.n * (0.06 * U), s.n, UP, 0.30 * U, 0.14 * U, 0.12 * U, s.p))
        for k, s in enumerate(back):
            sz = (0.40 if k % 2 == 0 else 0.30) * U * kb * swell(s)
            a, u, v = _basis(s.n)
            side = u if abs(u.x) > abs(v.x) else v
            put(star(MP.STARGOLD, s.p + s.n * (sz * 0.60), side, s.n + BACK * 0.1, sz, sz * 0.48, 0.38 * sz, s.p))

    for r_ in body.fit.get("drop", []):      # pieces this animal is better without: {"mu": a look or "*", "box": where they stand}
        if r_.get("mu", "*") in ("*", mu) and r_.get("what", "*") in [None] + [p["what"] for p in out] + ["*"]:
            lo_, hi_ = r_["box"]
            out = [p for p in out if not (r_.get("what", "*") in ("*", p["what"]) and all(lo_[i] <= p["anchor"][i] <= hi_[i] for i in range(3)))]
    # nothing under the floor the animal stands on
    for p in out:
        p["verts"] = [(x, y, max(z, body.floor + 0.02 * U)) for x, y, z in p["verts"]]
    return out


def audit(body, pieces):
    """What is wrong with a plan: pieces that touch nothing, and pieces nobody can see. -> list of lines."""
    bad = []
    groups = {}
    for i, p in enumerate(pieces):
        d = [body.inside(v) for v in p["verts"]]
        p["deep"] = sum(1 for x in d if x < 0) / len(d)
        p["gap"] = min(d)
    tree = [(min(v[0] for v in p["verts"]), min(v[1] for v in p["verts"]), min(v[2] for v in p["verts"]),
             max(v[0] for v in p["verts"]), max(v[1] for v in p["verts"]), max(v[2] for v in p["verts"])) for p in pieces]
    for i, p in enumerate(pieces):
        if p["deep"] > 0.9:
            bad.append("BURIED %s at %s" % (p["what"], tuple(round(x, 2) for x in p["anchor"])))
        elif p["gap"] > 0.01 * body.U and p["what"] not in ("halo",):
            a = tree[i]                       # held up by another piece that does touch?
            near = [j for j, b in enumerate(tree) if j != i and pieces[j]["anchor"] == p["anchor"]
                    and all(a[k] <= b[k + 3] + 0.02 * body.U and b[k] <= a[k + 3] + 0.02 * body.U for k in range(3))]
            if not near:
                bad.append("FLOATING %s %.2f off at %s" % (p["what"], p["gap"], tuple(round(x, 2) for x in p["anchor"])))
    return bad
