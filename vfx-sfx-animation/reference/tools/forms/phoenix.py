"""The Phoenix form (build_forms.py builds it): a majestic fire bird, wingspan about 29 studs.

A sleek body and long neck (gold breast, orange back, crimson toward the tail) fused smooth by a voxel remesh, a
crested head (five swept plumes) with a hooked golden beak (the lower beak hinged), two great wings (arm bones
shoulder, elbow, wrist, plus a fan bone for the inner primaries; nine primaries, nine secondaries, tertials and two
rows of coverts on each), six long tail plumes ending in flame eyes (each a three-bone chain) over a fan of coverts,
and gold-scaled legs tucked under with dark talons. The glow mesh (Neon in game) carries the eyes, the burning edges of
the flight feathers, the flame eyes of the tail plumes and the crest's tips.

Bones (all children of root; rest axes = the world's): body, neck1..3, head, beak, crest1..2, wL1..4 / wR1..4
(shoulder, elbow, wrist, inner-primary fan), tail, tp1_1..tp6_3 (tail plumes, three each), legL1..2 / legR1..2.
"""
import math

import bmesh
from mathutils import Vector

import formlib as L
from formlib import Geo

V3 = Vector
PR = {"body": 0, "beak": 1, "feather": 2, "leg": 3, "claw": 4, "mouth": 5}

NECK = [V3((0, -1.1, 0.45)), V3((0, -1.75, 0.95)), V3((0, -2.35, 1.6)), V3((0, -2.85, 2.2)), V3((0, -3.25, 2.55))]
NECK_BONES = ["body", "neck1", "neck2", "neck3", "head"]


def wing_pts(side):
    """Shoulder, elbow, wrist, hand tip (the wing's leading edge), and the fan bone's pivot."""
    sh = V3((side * 1.0, -0.75, 0.62))
    el = V3((side * 4.4, -0.3, 0.7))
    wr = V3((side * 8.1, -0.9, 0.74))
    tip = V3((side * 11.3, -0.25, 0.76))
    fan = V3((side * 7.85, -0.7, 0.73))
    return sh, el, wr, tip, fan


def bones_list():
    b = [("root", V3((0, 0, 0))), ("body", V3((0, 0, 0)))]
    b += [("neck1", NECK[1]), ("neck2", NECK[2]), ("neck3", NECK[3]), ("head", NECK[4])]
    b += [("beak", V3((0, -3.95, 2.42))), ("crest1", V3((0, -3.15, 3.0))), ("crest2", V3((0, -2.35, 3.65)))]
    for side, tag in ((1, "L"), (-1, "R")):
        sh, el, wr, tip, fan = wing_pts(side)
        b += [(f"w{tag}1", sh), (f"w{tag}2", el), (f"w{tag}3", wr), (f"w{tag}4", fan)]
    b.append(("tail", V3((0, 2.0, 0.2))))
    for k, (x, plume) in enumerate(plumes()):
        pts = plume_path(k)
        s = L.arclen(pts)
        for j in range(3):
            target = s[-1] * j / 3
            i = min(range(len(s)), key=lambda q: abs(s[q] - target))
            b.append((f"tp{k + 1}_{j + 1}", pts[i]))
    for side, tag in ((1, "L"), (-1, "R")):
        b += [(f"leg{tag}1", V3((side * 0.55, 0.55, -0.75))), (f"leg{tag}2", V3((side * 0.62, 1.55, -1.3)))]
    return b


def plumes():
    """(yaw degrees, length) of the six tail plumes, fanned."""
    return [(-30, 10.5), (-17, 12.0), (-6, 13.2), (6, 13.2), (17, 12.0), (30, 10.5)]


def plume_path(k):
    yaw, ln = plumes()[k]
    a = math.radians(yaw)
    base = V3((math.sin(a) * 0.25, 2.35, 0.18))
    d = V3((math.sin(a), math.cos(a), -0.06))
    side = V3((math.cos(a), -math.sin(a), 0))
    return L.bezier([base, base + d * ln * 0.33 + V3((0, 0, -0.35)), base + d * ln * 0.66 + side * math.sin(a) * 0.6
                     + V3((0, 0, -0.55)), base + d * ln + side * math.sin(a) * 1.3 + V3((0, 0, -0.3))], 9)


# ------------------------------------------------------------------ the body (fused)

def neck_w(p):
    """Weights along the neck polyline (the nearest point's bracketing bones)."""
    best = None
    for i in range(len(NECK) - 1):
        a, b = NECK[i], NECK[i + 1]
        ab = b - a
        t = max(0.0, min(1.0, (p - a).dot(ab) / ab.length_squared))
        d = (a + ab * t - p).length
        if best is None or d < best[0]:
            best = (d, i, t)
    _, i, t = best
    return {NECK_BONES[i]: 1 - t, NECK_BONES[i + 1]: t}


def body_w(p):
    ax = abs(p.x)
    if p.y < -1.0 and p.z > 0.35:
        return neck_w(p)
    if ax > 0.75 and p.y < 0.2 and p.z > 0.0:
        k = L.smooth((ax - 0.75) / 0.55)
        return {"body": 1 - k, ("wL1" if p.x > 0 else "wR1"): k}
    if p.z < -0.35 and ax > 0.2 and p.y > -0.2 and p.y < 1.4:
        k = L.smooth((-0.35 - p.z) / 0.5)
        return {"body": 1 - k, ("legL1" if p.x > 0 else "legR1"): k}
    if p.y > 1.6:
        k = L.smooth((p.y - 1.6) / 0.9)
        return {"body": 1 - k, "tail": k}
    return {"body": 1.0}


def body_shapes():
    bm = bmesh.new()
    L.bm_ellipsoid(bm, (0, -0.65, 0.05), (1.25, 1.6, 1.2))
    L.bm_ellipsoid(bm, (0, 0.7, 0.0), (1.05, 1.6, 0.95))
    L.bm_ellipsoid(bm, (0, 2.05, 0.15), (0.62, 0.95, 0.42))
    L.bm_tube_solid(bm, L.bezier([V3((0, -0.9, 0.3)), NECK[1], NECK[2], NECK[3], V3((0, -3.15, 2.45))], 9),
                    lambda t: 0.78 - 0.35 * t, sides=12)
    L.bm_ellipsoid(bm, (0, -3.42, 2.56), (0.6, 0.8, 0.58))
    for side in (1, -1):
        L.bm_ellipsoid(bm, (side * 0.36, -3.62, 2.42), (0.3, 0.44, 0.3))
        L.bm_ellipsoid(bm, (side * 0.95, -0.72, 0.55), (0.58, 0.72, 0.46))
        L.bm_ellipsoid(bm, (side * 0.5, 0.45, -0.62), (0.44, 0.58, 0.46))
        # a brow ridge over each eye: the bird's fierce look
        L.bm_ellipsoid(bm, (side * 0.38, -3.72, 2.86), (0.2, 0.42, 0.12), rot=(math.radians(-14), 0, math.radians(side * 18)))
    return L.fuse(bm, 0.05, 1350, smooth_iter=5, smooth_factor=0.5, name="p_body")


def beak(g):
    """A hooked golden beak: the upper (head) curving down to a point, the lower (beak bone) shorter."""
    for part, y0, y1, z0, hook, hw, hh, bone in [("upper", -3.92, -5.0, 2.56, -0.5, 0.3, 0.3, "head"),
                                                 ("lower", -3.9, -4.62, 2.3, -0.12, 0.24, 0.14, "beak")]:
        bm = bmesh.new()
        secs = []
        n = 7
        for k in range(n):
            t = k / (n - 1)
            y = y0 + (y1 - y0) * t
            z = z0 + hook * t * t
            w = hw * (1 - t) ** 0.8 + 0.02
            h = hh * (1 - t) ** 0.7 + 0.02
            secs.append((V3((0, y, z)), w, h, 0.0, 0.7 if part == "upper" else 1.0))
        L.bm_loft(bm, secs, 10)
        bmesh.ops.triangulate(bm, faces=bm.faces)
        bm.verts.index_update()
        bm.verts.ensure_lookup_table()
        verts = [vv.co.copy() for vv in bm.verts]
        tris = [tuple(vv.index for vv in f.verts) for f in bm.faces]
        bm.free()
        y_0, y_1 = y0, y1
        L.add_fused(g, verts, tris, lambda c, nn: PR["beak"], lambda p, bone=bone: {bone: 1.0},
                    param_fn=lambda p, y_0=y_0, y_1=y_1: (((p.y - y_0) / (y_1 - y_0), 0.0), (0.0, 0.0)))


# ------------------------------------------------------------------ feathers

def feather(g, gg, base, along, side, length, width, w, hue, kind=1.0, n=4, curl=0.0, droop=0.0, twist=0.0,
            glow_from=None, shape=None):
    """A feather blade; hue (0 gold at the body .. 1 crimson at the tips) and kind go to the painter in P2. With
    glow_from, its outer rim from that t to the tip burns (a fringe on the glow mesh)."""
    wfn = shape or (lambda t: width * (0.35 + 0.65 * math.sin(min(t, 0.999) * math.pi) ** 0.6) * (1 - t ** 4))
    ctr = L.blade(g, V3(base), V3(along), V3(side), length, wfn, 0.045, PR["feather"],
                  lambda t, p: w(t) if callable(w) else w, n=n, curl=curl, droop=droop, twist=twist, p2=(hue, kind))
    if glow_from is not None and gg is not None:
        fringe(gg, ctr, V3(side), wfn, glow_from, w)
    return ctr


def fringe(gg, ctr, side, wfn, t0, w):
    """A burning fringe just outside a feather's rim on both faces, from t0 to the tip (both rims)."""
    n = len(ctr) - 1
    for rim in (1, -1):
        pts = []
        for i, (p, d) in enumerate(ctr):
            t = i / n
            if t < t0 - 1e-6:
                continue
            sd = (side - d * side.dot(d)).normalized()
            fc = d.cross(sd)
            hw = wfn(t)
            edge = p + sd * hw * rim
            out = edge + sd * rim * (0.16 * (1 - 0.5 * t) + 0.04)
            ww = w(t) if callable(w) else w
            pts.append((gg.vert(edge + fc * 0.05, ww), gg.vert(out, ww), gg.vert(edge - fc * 0.05, ww)))
        for k in range(len(pts) - 1):
            (a0, o0, b0), (a1, o1, b1) = pts[k], pts[k + 1]
            if rim > 0:
                gg.quad(a0, a1, o1, o0, 0)
                gg.quad(o0, o1, b1, b0, 0)
            else:
                gg.quad(o0, o1, a1, a0, 0)
                gg.quad(b0, b1, o1, o0, 0)


def wing(g, gg, side, tag):
    sh, el, wr, tip, fan = wing_pts(side)
    b1, b2, b3, b4 = (f"w{tag}{k}" for k in (1, 2, 3, 4))
    back = V3((0, 1, 0))
    up = V3((0, 0, 1))
    # the arm: a flattened tube along the leading edge
    pts = L.bezier([sh + V3((-side * 0.5, 0, 0)), sh, el, wr, tip], 14)

    def aw(i, s, p):
        x = abs(p.x)
        if x < abs(sh.x) + 0.4:
            k = L.smooth((x - abs(sh.x) + 0.6) / 1.0)
            return {"body": 1 - k, b1: k}
        if x < abs(el.x) - 0.3:
            return {b1: 1.0}
        if x < abs(el.x) + 0.3:
            k = (x - abs(el.x) + 0.3) / 0.6
            return {b1: 1 - k, b2: k}
        if x < abs(wr.x) - 0.3:
            return {b2: 1.0}
        if x < abs(wr.x) + 0.3:
            k = (x - abs(wr.x) + 0.3) / 0.6
            return {b2: 1 - k, b3: k}
        return {b3: 1.0}

    radii = [0.62, 0.6, 0.55, 0.5, 0.46, 0.42, 0.38, 0.35, 0.32, 0.28, 0.24, 0.2, 0.15, 0.1]
    L.tube(g, pts, lambda i, s: radii[i], 8, PR["feather"], aw, section=lambda i, a: (1.0, 0.55),
           param=lambda i, s, a: ((0.2, 0.0), (0.05 + 0.25 * i / 13, 3.0)), cap0=False, cap1=True)
    # primaries: nine, fanning from along the hand (outermost, longest) to back (innermost)
    hand = (tip - wr)
    for k in range(9):
        f = k / 8  # 0 outermost .. 1 innermost
        base = tip.lerp(wr, 0.12 + 0.88 * f) + V3((0, 0.15, 0))
        ang = math.radians(8 + 78 * f)
        out = hand.normalized()
        d = (out * math.cos(ang) + back * math.sin(ang)).normalized()
        d.z -= 0.04
        ln = 6.2 - 1.6 * f
        bone = b3 if k < 5 else b4
        feather(g, gg, base + up * (0.04 * k), d, (up.cross(d) * side), ln, 0.48 - 0.04 * f, {bone: 1.0},
                0.75 + 0.25 * (1 - f), n=4, curl=math.radians(-6), twist=math.radians(side * 8), glow_from=0.35)
    # secondaries along the forearm, pointing back
    for k in range(9):
        f = k / 8  # 0 at the wrist .. 1 at the elbow
        base = wr.lerp(el, 0.06 + 0.9 * f) + V3((0, 0.2, -0.02))
        d = (back + V3((side * (0.18 - 0.2 * f), 0, -0.05))).normalized()
        wgt = {b2: 0.6 + 0.4 * f, b3: 0.4 - 0.4 * f} if f < 0.3 else {b2: 1.0}
        feather(g, gg, base, d, up.cross(d) * side, 4.7 - 0.5 * f, 0.5, wgt, 0.55 + 0.15 * (1 - f), n=4,
                curl=math.radians(-5), glow_from=0.55)
    # tertials by the body
    for k in range(4):
        f = k / 3
        base = el.lerp(sh, 0.15 + 0.75 * f) + V3((0, 0.25, 0))
        d = (back + V3((side * 0.1, 0, -0.05))).normalized()
        feather(g, gg, base, d, up.cross(d) * side, 3.8 - 0.5 * f, 0.5, {b1: 1.0}, 0.3 + 0.1 * (1 - f), n=3)
    # coverts: two rows over the feather roots, on top
    for row, (count, ln, lift, wdt, t0, t1) in enumerate([(9, 2.4, 0.22, 0.42, 0.03, 0.95), (8, 1.5, 0.34, 0.36, 0.1, 0.9)]):
        for k in range(count):
            f = t0 + (t1 - t0) * k / (count - 1)
            # along the arm from the hand tip (f 0) to the shoulder (f 1)
            if f < 0.33:
                p = tip.lerp(wr, f / 0.33)
                wgt = {b3: 1.0}
            elif f < 0.7:
                q = (f - 0.33) / 0.37
                p = wr.lerp(el, q)
                wgt = {b2: 1.0} if q > 0.15 else {b2: 0.5, b3: 0.5}
            else:
                q = (f - 0.7) / 0.3
                p = el.lerp(sh, q)
                wgt = {b1: 1.0} if q > 0.15 else {b1: 0.5, b2: 0.5}
            d = (back + V3((side * 0.25 * (1 - f), 0, -0.1))).normalized()
            feather(g, None, p + up * lift + back * 0.1, d, up.cross(d) * side, ln * (0.8 + 0.3 * (1 - abs(f - 0.5) * 2)),
                    wdt, wgt, 0.15 + 0.25 * (1 - f) + 0.05 * row, n=2, curl=math.radians(-10))


def tail(g, gg):
    for k, (yaw, ln) in enumerate(plumes()):
        pts = plume_path(k)
        s = L.arclen(pts)
        tot = s[-1]
        names = [f"tp{k + 1}_{j}" for j in (1, 2, 3)]

        def pw(t, names=names):
            f = t * 3
            j = min(int(f), 2)
            x = f - j
            if j >= 2:
                return {names[2]: 1.0}
            return {names[j]: 1 - x, names[j + 1]: x}

        # a ribbon down the plume's path: a narrow shaft widening into a flame eye near the end
        def wfn(t):
            eye = math.exp(-((t - 0.84) / 0.09) ** 2)
            return 0.16 + 0.1 * t + 0.62 * eye * (1 if t < 0.97 else (1 - t) / 0.03)

        n = len(pts) - 1
        rows = []
        for i, p in enumerate(pts):
            t = i / n
            d = (pts[min(i + 1, n)] - pts[max(i - 1, 0)]).normalized()
            sd = V3((0, 0, 1)).cross(d).normalized()
            fc = d.cross(sd)
            hw = wfn(t)
            th = 0.05
            w = pw(t)
            rows.append((g.vert(p - sd * hw, w), g.vert(p + fc * th, w), g.vert(p + sd * hw, w), g.vert(p - fc * th, w), t))
        for i in range(n):
            l0, t0_, r0, b0, ta = rows[i]
            l1, t1_, r1, b1, tb = rows[i + 1]
            P = lambda t, x: (t, x)
            Q = ((0.9, 2.0),) * 4
            g.quad(l0, l1, t1_, t0_, PR["feather"], [P(ta, -1), P(tb, -1), P(tb, 0), P(ta, 0)], Q)
            g.quad(t0_, t1_, r1, r0, PR["feather"], [P(ta, 0), P(tb, 0), P(tb, 1), P(ta, 1)], Q)
            g.quad(r0, r1, b1, b0, PR["feather"], [P(ta, 1), P(tb, 1), P(tb, 0), P(ta, 0)], Q)
            g.quad(b0, b1, l1, l0, PR["feather"], [P(ta, 0), P(tb, 0), P(tb, -1), P(ta, -1)], Q)
        # the flame eye glows on both faces
        for face in (1, -1):
            ring = []
            ce = None
            for i, p in enumerate(pts):
                t = i / n
                if 0.72 <= t <= 0.97:
                    d = (pts[min(i + 1, n)] - pts[max(i - 1, 0)]).normalized()
                    sd = V3((0, 0, 1)).cross(d).normalized()
                    fc = d.cross(sd)
                    hw = wfn(t) * 0.62
                    ring.append((p + fc * face * 0.07, sd, hw, pw(t)))
            if len(ring) >= 2:
                vs = []
                for (c, sd, hw, w) in ring:
                    vs.append((gg.vert(c - sd * hw, w), gg.vert(c + sd * hw, w)))
                for q in range(len(vs) - 1):
                    a0, b0 = vs[q]
                    a1, b1 = vs[q + 1]
                    if face > 0:
                        gg.quad(a0, b0, b1, a1, 0)
                    else:
                        gg.quad(a0, a1, b1, b0, 0)
    # coverts: a short fan over the plumes' roots
    for k in range(7):
        a = math.radians(-36 + 72 * k / 6)
        d = V3((math.sin(a), math.cos(a), 0.05))
        feather(g, None, V3((math.sin(a) * 0.3, 2.2, 0.3)), d, V3((0, 0, 1)).cross(d), 3.4 - 0.6 * abs(k - 3) / 3, 0.5,
                {"tail": 1.0}, 0.6, n=3, curl=math.radians(-8))


def crest(g, gg):
    for k, (x, ln, rise) in enumerate([(0.0, 3.9, 0.55), (0.2, 3.3, 0.45), (-0.2, 3.3, 0.45), (0.36, 2.6, 0.3),
                                       (-0.36, 2.6, 0.3)]):
        base = V3((x, -3.3, 2.98))
        d = V3((x * 0.5, 1.0, rise)).normalized()

        def cw(t):
            if t < 0.4:
                return {"head": 1 - t / 0.4, "crest1": t / 0.4}
            return {"crest1": 1 - (t - 0.4) / 0.6, "crest2": (t - 0.4) / 0.6}

        feather(g, gg, base, d, V3((1, 0, 0)), ln, 0.26, cw, 0.5, kind=3.0, n=3, curl=math.radians(20),
                glow_from=0.5, shape=lambda t: 0.26 * (0.4 + 0.8 * t * (1 - t) * 2) * (1 - t ** 3))


def legs(g):
    for side, tag in ((1, "L"), (-1, "R")):
        hip = V3((side * 0.55, 0.55, -0.75))
        ank = V3((side * 0.62, 1.55, -1.3))
        foot = ank + V3((side * 0.05, 0.9, -0.25))
        pts = L.bezier([hip, ank, foot], 5)
        L.tube(g, pts, lambda i, s: [0.28, 0.22, 0.18, 0.16, 0.13][i], 6, PR["leg"],
               lambda i, s, p, tag=tag: {f"leg{tag}1": 1.0} if i < 1 else {f"leg{tag}2": 1.0},
               param=lambda i, s, a: ((i / 4, a / (2 * math.pi)), (0, 0)), cap0=True, cap1=True)
        for k, spread in enumerate((-0.35, 0.0, 0.35)):
            d = V3((spread * side, 1.0, -0.35)).normalized()
            L.cone(g, foot, foot + d * 0.75, 0.1, 4, PR["claw"], {f"leg{tag}2": 1.0}, bend=(0, -0.1, -0.5), rings=2)
        L.cone(g, foot, foot + V3((0, -0.55, -0.2)), 0.09, 4, PR["claw"], {f"leg{tag}2": 1.0}, bend=(0, 0, -0.4), rings=1)


def eyes(gg):
    for side in (1, -1):
        bm = bmesh.new()
        L.bm_ellipsoid(bm, (side * 0.44, -3.82, 2.7), (0.13, 0.24, 0.085), rot=(math.radians(-12), 0, math.radians(side * 22)),
                       seg=8, rings=5)
        bmesh.ops.triangulate(bm, faces=bm.faces)
        bm.verts.index_update()
        bm.verts.ensure_lookup_table()
        verts = [vv.co.copy() for vv in bm.verts]
        tris = [tuple(vv.index for vv in f.verts) for f in bm.faces]
        bm.free()
        L.add_fused(gg, verts, tris, lambda c, n: 0, lambda p: {"head": 1.0})


def build():
    g = Geo()
    gg = Geo()
    bones = bones_list()
    bv, bt = body_shapes()

    def breg(c, n):
        return PR["body"]

    L.add_fused(g, bv, bt, breg, body_w)
    beak(g)
    crest(g, gg)
    for side, tag in ((1, "L"), (-1, "R")):
        wing(g, gg, side, tag)
    tail(g, gg)
    legs(g)
    eyes(gg)
    anchors = {
        "eyeL": V3((0.44, -3.82, 2.7)), "eyeR": V3((-0.44, -3.82, 2.7)),
        "beak": V3((0, -5.05, 2.05)),
        "talonL": V3((0.67, 2.5, -1.6)), "talonR": V3((-0.67, 2.5, -1.6)),
        "wingL": wing_pts(1)[2], "wingR": wing_pts(-1)[2],
        "tipL": wing_pts(1)[3], "tipR": wing_pts(-1)[3],
        "chest": V3((0, -1.4, 0.0)),
    }
    return g, gg, bones, anchors


# ------------------------------------------------------------------ the colour map

def paint(filled, R, P1, P2, POS, NRM):
    import numpy as np
    H_, W_ = R.shape
    img = np.zeros((H_, W_, 3), np.float32)
    fine = L.vnoise3(POS, 5.0, seed=5)
    big = L.vnoise3(POS, 0.8, seed=8)

    m = R == PR["body"]
    if m.any():
        p = POS[m]
        n = NRM[m]
        F1, F2, ID = L.cells3(p, 3.0, jitter=0.7, seed=4)
        edge = F2 - F1
        # gold breast and throat, orange back and wings' roots, crimson toward the tail; the head gold-orange
        under = np.clip(0.5 - n[:, 2] * 0.5, 0, 1)
        along = np.clip((p[:, 1] + 3.6) / 6.0, 0, 1)  # 0 the head .. 1 the tail root
        t = np.clip(0.15 + 0.6 * along - 0.35 * under, 0, 1)
        base = L.ramp(t, [(0.0, "#ffd659"), (0.25, "#ffb43a"), (0.5, "#ff8a1f"), (0.75, "#e2481a"), (1.0, "#a81c14")])
        # a white-gold mask round the eyes and a red crown
        for ex in (0.44, -0.44):
            d = np.sqrt(((p[:, 0] - ex) / 0.38) ** 2 + ((p[:, 1] + 3.8) / 0.5) ** 2 + ((p[:, 2] - 2.66) / 0.32) ** 2)
            k = L.sstep(1.2, 0.6, d)
            base = base * (1 - 0.8 * k)[:, None] + L.hexc("#fff1c4") * (0.8 * k)[:, None]
            k2 = L.sstep(0.9, 0.55, d)
            base = base * (1 - k2)[:, None] + L.hexc("#3a0d06") * k2[:, None]
        crown = L.sstep(2.85, 3.1, p[:, 2]) * (p[:, 1] < -2.8)
        base = base * (1 - 0.6 * crown)[:, None] + L.hexc("#c8281c") * (0.6 * crown)[:, None]
        # soft feather scallops: each cell lighter at its middle, a darker seam
        col = base * (1.0 - 0.28 * L.sstep(0.12, 0.0, edge))[:, None]
        col *= (0.92 + 0.14 * ID)[:, None] * (0.9 + 0.2 * big[m])[:, None] * (0.94 + 0.1 * fine[m])[:, None]
        img[m] = col

    m = R == PR["beak"]
    if m.any():
        t = np.clip(P1[..., 0][m], 0, 1)
        img[m] = L.ramp(t, [(0.0, "#c98a22"), (0.35, "#f0bd45"), (0.7, "#e6a53a"), (0.9, "#6b3a10"), (1.0, "#2a1406")])

    m = R == PR["feather"]
    if m.any():
        t = np.clip(P1[..., 0][m], 0, 1)
        across = P1[..., 1][m]
        hue = P2[..., 0][m]
        kind = P2[..., 1][m]
        # flight feathers: the wing's gradient (gold at the body, orange, red, crimson at the tips), each feather
        # lighter at its root, darker toward its tip, a gold shaft, barbs, a bright edge (the glow mesh burns past it)
        h2 = np.clip(hue + 0.25 * t, 0, 1)
        base = L.ramp(h2, [(0.0, "#ffe07a"), (0.25, "#ffb43a"), (0.5, "#ff7a1a"), (0.72, "#e8361a"), (0.9, "#b31812"),
                           (1.0, "#7a0c0c")])
        shaft = np.exp(-(across / 0.06) ** 2) * (1 - t) * 0.8
        barbs = 0.08 * np.cos((np.abs(across) * 7 - t * 16) * math.pi) ** 4
        edgek = L.sstep(0.7, 1.0, np.abs(across)) * 0.55 + L.sstep(0.85, 1.0, t) * 0.3
        col = base * (1 - barbs)[:, None]
        col = col * (1 - shaft)[:, None] + L.hexc("#ffe7a0") * shaft[:, None]
        col = col * (1 - edgek)[:, None] + L.hexc("#ffd36a") * edgek[:, None]
        # the arm tube (kind 3 from the arm: P2 = (hue, 3)): plain gradient
        arm = kind > 2.5
        armc = L.ramp(np.clip(hue, 0, 1), [(0.0, "#ffd659"), (0.15, "#ffa733"), (0.35, "#ff7a1a")])
        col[arm] = armc[arm] * (0.92 + 0.12 * fine[m][arm])[:, None]
        # tail plumes (kind 2): a gold shaft out to a flame eye (crimson rim, orange, gold, a white heart)
        pl = (kind > 1.5) & (kind < 2.5)
        if pl.any():
            tp = t[pl]
            ac = np.abs(across[pl])
            ecc = np.sqrt(((tp - 0.84) / 0.11) ** 2 + (ac / 1.0) ** 2)
            eye = L.ramp(np.clip(ecc, 0, 1), [(0.0, "#fffbe8"), (0.22, "#ffe07a"), (0.45, "#ff9a26"), (0.7, "#e2301a"),
                                               (0.9, "#8e1010"), (1.0, "#5a0808")])
            shaftc = L.ramp(tp, [(0.0, "#ff9a26"), (0.4, "#ff7a1a"), (0.7, "#d9361a")])
            shaftc = shaftc * (1 - 0.5 * np.exp(-(ac / 0.15) ** 2))[:, None] + L.hexc("#ffd36a") * (0.5 * np.exp(-(ac / 0.15) ** 2))[:, None]
            inside = (ecc < 1.0)
            pc = np.where(inside[:, None], eye, shaftc)
            col[pl] = pc
        # crest plumes (kind 3 from crest(): P2 = (0.5, 3)): gold to red tips
        cr = (kind > 2.5) & (hue < 0.6) & (hue > 0.4) & (t > 0.0)
        img[m] = col * (0.95 + 0.1 * fine[m])[:, None]

    m = R == PR["leg"]
    if m.any():
        p = POS[m]
        F1, F2, ID = L.cells3(p, 6.0, seed=9)
        base = L.ramp(np.clip(P1[..., 0][m], 0, 1), [(0.0, "#d98b26"), (1.0, "#f0b845")])
        img[m] = base * (1 - 0.45 * L.sstep(0.08, 0.0, F2 - F1))[:, None]
    m = R == PR["claw"]
    if m.any():
        t = np.clip(P1[..., 0][m], 0, 1)
        img[m] = L.ramp(t, [(0.0, "#1e120c"), (0.6, "#3a281c"), (1.0, "#d9cbb0")])
    return L.dilate(img, filled, 12)
