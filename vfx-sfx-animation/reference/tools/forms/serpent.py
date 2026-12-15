"""The River Serpent form (build_forms.py builds it): an eastern water dragon about 41 studs nose to tail.

A long sinuous body on 30 spine bones (near-black teal back with chevrons, teal flanks of overlapping scales, a
pearl-white plated belly), swept-back dorsal spines on a fin membrane, a big menacing head (heavy scowling brows over
glowing eyes, flared nostrils, a hinged jaw full of teeth, fangs over the lip, spikes off the cheeks and jaw corners),
huge swept-back gold antlers, long whiskers, a layered mane of fin tufts, four clawed legs folded along the body and a
fanned tail fin. The glow mesh (Neon cyan in game) carries the eyes, the pearl under the chin, the whisker tips, two
rows of photophores down each flank and the bright leading edges of the spines.

Bones (all children of root; rest axes = the world's): head, jaw, sp01..sp30 (neck to tail tip, every 1.17 studs),
wkL1..3 / wkR1..3 (whiskers), legFL/FR/RL/RR _1 shoulder, _2 elbow, _3 ankle.
"""
import math

import bmesh
from mathutils import Vector

import formlib as L
from formlib import Geo, spline

V3 = Vector

S_LEN = 34.0          # neck (sp01, y 0) to tail tip (sp30)
S_BONES = 30
HS = 1.38             # the head (and everything on it) is built in head units and scaled up about the neck
S_RAD = [(-1.6, 1.46), (0.0, 1.42), (2.5, 1.48), (6.0, 1.62), (11.0, 1.64), (16.0, 1.54), (20.0, 1.34),
         (24.0, 1.04), (28.0, 0.74), (31.0, 0.47), (33.2, 0.22), (34.2, 0.08)]
SR = {"body": 0, "head": 1, "jaw": 2, "fin": 3, "horn": 4, "claw": 5, "tooth": 6, "mouth": 7, "whisker": 8, "leg": 9}


def s_rad(s):
    return spline(S_RAD, s)


def s_bone_y(i):
    return (i - 1) * S_LEN / (S_BONES - 1)


def H(p):
    """Head units -> studs (scaled about the neck junction)."""
    return V3(p) * HS


def spine_w(s):
    """Weights for a point at arc length s down the body (the head bone in front of the neck)."""
    if s <= -0.75:
        return {"head": 1.0}
    if s < 0.0:
        k = (s + 0.75) / 0.75
        return {"head": 1 - k, "sp01": k}
    step = S_LEN / (S_BONES - 1)
    f = min(s / step, S_BONES - 1 - 1e-6)
    i = int(f)
    k = f - i
    return {f"sp{i + 1:02d}": 1 - k, f"sp{i + 2:02d}": k}


# ------------------------------------------------------------------ body

def body(g):
    """The body tube from inside the head to the tail tip, the belly a little flat. P1 = (s, angle 0..1 from the top
    round the +X side), P2 = (radius here, 0)."""
    n = 58
    ys = [-1.6 + (S_LEN + 1.8) * k / (n - 1) for k in range(n)]
    path = [V3((0, y, 0)) for y in ys]

    def section(i, a):
        return 1.0, (0.97 if math.cos(a) >= 0 else 0.80)

    L.tube(g, path, lambda i, s: s_rad(ys[i]), 16, SR["body"], lambda i, s, p: spine_w(ys[i]),
           param=lambda i, s, a: ((ys[i], a / (2 * math.pi)), (s_rad(ys[i]), 0.0)),
           section=section, cap0=False, cap1=True, up=V3((0, 0, 1)))


def surface(s, a, lift=0.0):
    """A point on the body's surface at arc length s and angle a (0 = top, +X side first), and its normal."""
    r = s_rad(s)
    sz = 0.97 if math.cos(a) >= 0 else 0.80
    n = V3((math.sin(a), 0, math.cos(a) * sz)).normalized()
    return V3((math.sin(a) * r, s, math.cos(a) * r * sz)) + n * lift, n


# ------------------------------------------------------------------ dorsal spines on a fin membrane

def spine_h(s):
    return spline([(0.6, 0.9), (2.5, 1.8), (6.0, 2.25), (11.0, 2.2), (17.0, 1.85), (23.0, 1.35), (28.0, 0.85),
                   (31.0, 0.4)], s)


def crest_profile():
    """Columns (s, edge height, top z, lean) of the crest: per spine a membrane foot, a mid rise, the tip leaning
    back, a steep drop."""
    step = S_LEN / (S_BONES - 1)
    cols = []
    s = 0.9
    while s < 30.5:
        h = spine_h(s)
        memb = 0.30 * h
        tip_s = s + 0.62 * step
        cols.append((s - 0.45 * step, memb, False))
        cols.append((s + 0.12 * step, 0.55 * h, False))
        cols.append((tip_s, h, True))
        cols.append((tip_s + 0.10 * step, 0.32 * h, False))
        s += step
    return cols


def crest(g, gg):
    """Swept-back spines (each a shark-fin shape) joined by a low membrane. P1 = (s, height 0..1), P2 = (spine
    index, 0). The glow mesh gets the bright leading edge of each spine."""
    cols = crest_profile()
    base_l, base_r, tip = [], [], []
    for (s, h, _) in cols:
        r = s_rad(s)
        top = r * 0.97 - 0.14
        th = 0.10 + 0.05 * r
        w = spine_w(s)
        x = 0.10 * math.sin(s * 0.8)
        base_l.append(g.vert((th, s, top), w))
        base_r.append(g.vert((-th, s, top), w))
        tip.append(g.vert((x, s, top + h), spine_w(s)))
    for c in range(len(cols) - 1):
        sa, ha, _ = cols[c]
        sb, hb, _ = cols[c + 1]
        hn = spine_h(sa)
        pa = [(sa, 0), (sb, 0), (sb, hb / max(spine_h(sb), 0.1)), (sa, ha / max(hn, 0.1))]
        q = [(float(c // 4), 0)] * 4
        g.quad(base_l[c], base_l[c + 1], tip[c + 1], tip[c], SR["fin"], pa, q)
        g.quad(base_r[c + 1], base_r[c], tip[c], tip[c + 1], SR["fin"], [pa[1], pa[0], pa[3], pa[2]], q)
    # glow: the leading edge of each spine, from its mid rise to its tip, both faces
    for c in range(1, len(cols) - 1, 4):
        s0, h0, _ = cols[c]
        s1, h1, _ = cols[c + 1]
        for side in (1, -1):
            pts = []
            for k in range(4):
                f = k / 3
                ss = s0 + (s1 - s0) * f
                hh = h0 + (h1 - h0) * f
                r = s_rad(ss)
                top = r * 0.97 - 0.14
                th = (0.10 + 0.05 * r) * (1 - hh / max(h1, 0.1)) + 0.025
                pts.append((V3((side * th, ss, top + hh)), V3((side * th, ss + 0.16 * (1 - f) + 0.04, top + hh - 0.22 * (1 - 0.6 * f)))))
            idx = [(gg.vert(a, spine_w(a.y)), gg.vert(b, spine_w(b.y))) for a, b in pts]
            for k in range(3):
                a0, b0 = idx[k]
                a1, b1 = idx[k + 1]
                if side > 0:
                    gg.quad(a0, a1, b1, b0, 0)
                else:
                    gg.quad(a1, a0, b0, b1, 0)


# ------------------------------------------------------------------ fins, mane, tail

def tuft(g, base, along, side, length, width, w, curl=0.4, droop=0.0, n=3, ray=0.0, reg=None):
    L.blade(g, V3(base), V3(along), V3(side), length,
            lambda t: width * (1 - t) ** 0.75 * (0.55 + 0.9 * t * (1 - t)), 0.05,
            SR["fin"] if reg is None else reg, lambda t, p: w if isinstance(w, dict) else w(t, p), n=n,
            curl=curl, droop=droop, p2=(ray, 1.0))


def tailfin(g, gg):
    """A fan of five ray-blades from the tail tip spreading back, like a flowing fish tail; glowing rims."""
    base = V3((0, 32.4, 0.05))
    for k, (ang, ln, wd) in enumerate([(-40, 3.8, 0.62), (-18, 4.8, 0.70), (0, 5.4, 0.74), (20, 4.9, 0.70),
                                       (42, 4.0, 0.62)]):
        a = math.radians(ang)
        along = V3((0, math.cos(a), math.sin(a)))
        side = V3((0, -math.sin(a), math.cos(a)))
        wfn = (lambda t, wd=wd: wd * (0.35 + 1.4 * t * (1 - t) + 0.25 * t) * (1 - t ** 3))
        weight = (lambda t, p: {"sp30": 0.55 + 0.45 * t, "sp29": 0.45 - 0.45 * t})
        ctr = L.blade(g, base, along, side, ln, wfn, 0.07, SR["fin"], weight, n=4,
                      curl=math.radians(-10 if ang < 0 else 10), p2=(float(k), 1.0))
        # the glowing tip: the last stretch of the blade's spine
        p0, d0 = ctr[2]
        p1, d1 = ctr[4]
        sd = V3((1, 0, 0))
        a0 = gg.vert(p0 + sd * 0.03, weight(0.5, p0))
        a1 = gg.vert(p1 + sd * 0.03, weight(1.0, p1))
        b0 = gg.vert(p0 - sd * 0.03, weight(0.5, p0))
        b1 = gg.vert(p1 - sd * 0.03, weight(1.0, p1))
        up0 = gg.vert(p0 + side * 0.12, weight(0.5, p0))
        up1 = gg.vert(p1 + side * 0.04, weight(1.0, p1))
        gg.quad(a0, a1, up1, up0, 0)
        gg.quad(b1, b0, up0, up1, 0)


def mane(g):
    """A layered mane of fin tufts: round the back of the skull and the jaw corners, down the neck, between the
    horns, a beard under the chin, frills off the cheeks."""
    for side in (1, -1):
        # the back of the skull and the jaw corners (head units, then scaled), sweeping back along the neck
        for k, (p, d, ln, wd) in enumerate([
            ((0.95, 0.05, 0.85), (0.35, 1.0, 0.35), 4.6, 0.75),
            ((1.15, -0.2, 0.25), (0.55, 1.0, 0.1), 4.9, 0.8),
            ((1.05, -0.4, -0.35), (0.6, 1.0, -0.25), 4.4, 0.72),
            ((0.85, -0.9, -0.75), (0.55, 1.0, -0.5), 3.6, 0.62),
            ((0.6, 0.15, 1.15), (0.2, 1.0, 0.6), 4.2, 0.7),
        ]):
            pp = H((side * p[0], p[1], p[2]))
            dd = V3((side * d[0], d[1], d[2]))
            tuft(g, pp, dd, V3((0, 0, 1)), ln, wd, {"head": 0.55, "sp01": 0.45}, curl=0.32 * side, droop=0.04,
                 ray=float(k))
        # down the neck
        for k, (s, th, ln) in enumerate([(1.0, 62, 4.0), (2.2, 90, 3.6), (3.4, 70, 3.1), (4.6, 100, 2.6)]):
            a = math.radians(th)
            pos, nrm = surface(s, side * a, -0.1)
            out = V3((side * math.sin(a) * 0.5, 1.0, math.cos(a) * 0.3 + 0.2))
            tuft(g, pos, out, V3((0, 0, 1)), ln, 0.62, spine_w(s), curl=0.3 * side, droop=0.04, ray=float(k + 5))
        # cheek frills: three rays fanning back off the cheekbone
        for k, (ang, ln) in enumerate([(-28, 2.4), (0, 3.0), (28, 2.3)]):
            a = math.radians(ang)
            p = H((side * 1.28, -1.85, 0.05 + 0.18 * (k - 1)))
            out = V3((side * 0.8, 1.0, math.sin(a) * 0.9))
            tuft(g, p, out, V3((0, 0, 1)), ln, 0.5, {"head": 1.0}, curl=0.25 * side, ray=float(k))
    # beard under the chin and along the jaw (on the jaw)
    for k, (x, y, ln) in enumerate([(0.0, -5.6, 2.2), (0.36, -4.7, 1.7), (-0.36, -4.7, 1.7)]):
        tuft(g, H((x, y, -0.95)), (x * 0.4, 0.7, -1.0), (1, 0, 0), ln, 0.42, {"jaw": 1.0}, curl=0.4, ray=float(k))


# ------------------------------------------------------------------ the head

def snout_w(y):
    return spline([(-1.4, 1.02), (-2.6, 0.95), (-3.8, 0.86), (-5.0, 0.80), (-5.9, 0.80), (-6.45, 0.62)], y)


def head_shapes():
    """The upper head and the lower jaw, each closed shapes fused by a voxel remesh (head units)."""
    bm = bmesh.new()
    L.bm_ellipsoid(bm, (0, -1.2, 0.34), (1.24, 1.58, 1.04))
    secs = []
    for y, hw, hh, cz, bulge in [(-1.4, 1.02, 0.86, 0.24, 0.05), (-2.6, 0.95, 0.74, 0.18, 0.06),
                                 (-3.8, 0.86, 0.64, 0.14, 0.05), (-5.0, 0.80, 0.60, 0.16, 0.08),
                                 (-5.9, 0.82, 0.63, 0.24, 0.10), (-6.45, 0.64, 0.52, 0.24, 0.0),
                                 (-6.78, 0.34, 0.31, 0.22, 0.0)]:
        secs.append((V3((0, y, cz)), hw, hh, bulge, 0.62))
    L.bm_loft(bm, secs, 20)
    for side in (1, -1):
        # brow ridges: heavy, overhanging the eyes, angled down and in toward the front (the scowl)
        L.bm_ellipsoid(bm, (side * 0.78, -2.6, 0.9), (0.5, 1.28, 0.34),
                       rot=(math.radians(-16), 0, math.radians(side * 16)))
        L.bm_ellipsoid(bm, (side * 0.9, -1.5, 0.98), (0.44, 0.75, 0.32), rot=(math.radians(12), 0, 0))
        # cheekbones flaring out
        L.bm_ellipsoid(bm, (side * 1.16, -1.8, 0.02), (0.52, 1.1, 0.5), rot=(0, 0, math.radians(side * 10)))
        # flared nostrils
        L.bm_ellipsoid(bm, (side * 0.4, -6.12, 0.62), (0.33, 0.46, 0.29))
        # the lip line
        L.bm_ellipsoid(bm, (side * 0.75, -3.9, -0.22), (0.21, 2.15, 0.23), rot=(0, 0, math.radians(side * 4)))
    # forehead between the brows and the ridge down the snout
    L.bm_ellipsoid(bm, (0, -2.05, 1.06), (0.52, 0.95, 0.32))
    L.bm_ellipsoid(bm, (0, -3.5, 0.8), (0.27, 1.25, 0.21))
    L.bm_ellipsoid(bm, (0, -5.0, 0.77), (0.23, 0.85, 0.17))
    bmesh.ops.scale(bm, vec=(HS, HS, HS), verts=bm.verts)
    upper = L.fuse(bm, 0.05, 1000, smooth_iter=5, smooth_factor=0.5, name="s_upper")

    bm = bmesh.new()
    secs = []
    for y, hw, hh, cz in [(-1.35, 1.0, 0.6, -0.62), (-2.4, 0.92, 0.52, -0.66), (-3.6, 0.82, 0.46, -0.67),
                          (-4.8, 0.72, 0.42, -0.67), (-5.8, 0.58, 0.37, -0.66), (-6.38, 0.38, 0.28, -0.64)]:
        secs.append((V3((0, y, cz)), hw, hh, -0.15, 1.0))
    L.bm_loft(bm, secs, 18)
    for side in (1, -1):
        L.bm_ellipsoid(bm, (side * 0.88, -1.55, -0.55), (0.4, 0.74, 0.5))
    L.bm_ellipsoid(bm, (0, -5.95, -0.95), (0.42, 0.44, 0.28))
    bmesh.ops.scale(bm, vec=(HS, HS, HS), verts=bm.verts)
    jaw = L.fuse(bm, 0.05, 420, smooth_iter=4, smooth_factor=0.5, name="s_jaw")
    return upper, jaw


def head_region(c, n):
    q = c / HS
    if q.y < -1.6 and n.z < -0.45 and q.z < 0.05 and abs(q.x) < snout_w(q.y) * 0.8:
        return SR["mouth"]
    return SR["head"]


def jaw_region(c, n):
    q = c / HS
    if q.y < -1.5 and n.z > 0.45 and q.z > -0.5 and abs(q.x) < snout_w(q.y) * 0.72:
        return SR["mouth"]
    return SR["jaw"]


def teeth(g):
    for side in (1, -1):
        for k, y in enumerate([-2.3, -2.9, -3.5, -4.1, -4.65, -5.15, -5.6]):
            x = side * snout_w(y) * 0.78
            fang = k == 5
            ln = 0.68 if fang else 0.3 + 0.02 * k
            r = 0.11 if fang else 0.075
            L.cone(g, H((x, y, -0.28)), H((x * 1.04, y - 0.05, -0.28 - ln)), r * HS, 4, SR["tooth"], {"head": 1.0},
                   bend=(side * 0.05, -0.12, 0.0) if fang else None, rings=1 if fang else 0)
        for k, y in enumerate([-2.6, -3.3, -4.0, -4.7, -5.4]):
            x = side * snout_w(y) * 0.70
            ln = 0.46 if k == 4 else 0.26
            L.cone(g, H((x, y, -0.36)), H((x, y - 0.04, -0.36 + ln)), 0.07 * HS, 4, SR["tooth"], {"jaw": 1.0},
                   rings=0)
    for x in (0.18, -0.18):
        L.cone(g, H((x, -6.25, -0.3)), H((x, -6.3, -0.64)), 0.07 * HS, 4, SR["tooth"], {"head": 1.0}, rings=0)


def spikes(g):
    """Horn-coloured spikes off the cheekbones and the jaw corners, sweeping back, and two small nose spikes."""
    for side in (1, -1):
        for base, tip, r, bone in [((1.45, -1.5, 0.1), (2.1, 0.5, 0.25), 0.15, "head"),
                                   ((1.25, -1.0, -0.45), (1.75, 0.8, -0.8), 0.13, "jaw"),
                                   ((1.1, -2.3, 0.55), (1.6, -1.1, 0.9), 0.1, "head")]:
            L.cone(g, H((side * base[0], base[1], base[2])), H((side * tip[0], tip[1], tip[2])), r * HS, 5,
                   SR["horn"], {bone: 1.0}, bend=(0, 0.1, 0.25), rings=1, p2=(0.0, 0.0))
    for y, h in ((-3.6, 0.42), (-4.6, 0.3)):
        L.cone(g, H((0, y, 0.92)), H((0, y + 0.35, 0.92 + h)), 0.1 * HS, 5, SR["horn"], {"head": 1.0}, rings=0)


def horns(g):
    """Huge swept-back antlers: a main beam curving back and up with three tines. P1 = (t along 0..1, around)."""
    for side in (1, -1):
        b = H((side * 0.62, -1.05, 1.12))
        beam = L.bezier([b, b + V3((side * 0.45, 1.2, 1.1)), b + V3((side * 0.95, 3.0, 1.85)),
                         b + V3((side * 1.3, 5.0, 2.05)), b + V3((side * 1.5, 6.9, 1.7))], 12)
        L.tube(g, beam, lambda i, s: 0.42 * (1 - i / 11) ** 0.85 + 0.04, 8, SR["horn"], lambda i, s, p: {"head": 1.0},
               param=lambda i, s, a: ((i / 11, a / (2 * math.pi)), (0, 0)), cap0=True, cap1=True)
        for t0, d, ln, r0 in [(0.27, V3((side * 0.45, 0.1, 1.0)), 1.9, 0.2), (0.52, V3((side * 0.4, 0.4, 1.0)), 1.55, 0.16),
                              (0.74, V3((side * 0.6, 0.5, 0.75)), 1.15, 0.12)]:
            p0 = beam[int(round(t0 * 11))]
            dn = d.normalized()
            pts = L.bezier([p0, p0 + dn * ln * 0.5 + V3((0, -0.15, 0)), p0 + dn * ln + V3((0, 0.2, 0))], 5)
            L.tube(g, pts, lambda i, s, r0=r0: r0 * (1 - i / 4) + 0.025, 6, SR["horn"], lambda i, s, p: {"head": 1.0},
                   param=lambda i, s, a, t0=t0: ((t0 + 0.45 * i / 4, a / (2 * math.pi)), (0, 0)), cap0=False,
                   cap1=True)


def whisker_path(side):
    b = H((side * 0.64, -5.6, 0.02))
    return L.bezier([b, b + V3((side * 1.1, 1.0, -0.15)), b + V3((side * 2.3, 2.9, -0.6)),
                     b + V3((side * 3.0, 5.1, -1.25)), b + V3((side * 3.3, 7.4, -1.9))], 12)


def whiskers(g, bones):
    for side, tag in ((1, "L"), (-1, "R")):
        pts = whisker_path(side)
        s = L.arclen(pts)
        tot = s[-1]
        names = [f"wk{tag}{k}" for k in (1, 2, 3)]
        for k, nm in enumerate(names):
            target = tot * k / 3
            i = min(range(len(s)), key=lambda q: abs(s[q] - target))
            bones.append((nm, pts[i]))

        def ww(i, s_, p, s=s, tot=tot, names=names):
            f = s[i] / tot * 3
            k = min(int(f), 2)
            x = f - k
            if k >= 2:
                return {names[2]: 1.0}
            return {names[k]: 1 - x, names[k + 1]: x}

        L.tube(g, pts, lambda i, s_: 0.15 * (1 - i / 11) ** 0.7 + 0.035, 6, SR["whisker"], ww,
               param=lambda i, s_, a: ((i / 11, a / (2 * math.pi)), (0, 0)), cap0=True, cap1=True)


def tongue(g):
    bm = bmesh.new()
    L.bm_ellipsoid(bm, (0, -3.7, -0.48), (0.48, 1.9, 0.11), seg=10, rings=6)
    L.bm_ellipsoid(bm, (0, -5.4, -0.48), (0.22, 0.5, 0.08), seg=8, rings=5)
    bmesh.ops.scale(bm, vec=(HS, HS, HS), verts=bm.verts)
    bmesh.ops.triangulate(bm, faces=bm.faces)
    bm.verts.index_update()
    bm.verts.ensure_lookup_table()
    verts = [vv.co.copy() for vv in bm.verts]
    tris = [tuple(vv.index for vv in f.verts) for f in bm.faces]
    bm.free()
    L.add_fused(g, verts, tris, lambda c, n: SR["mouth"], lambda p: {"jaw": 1.0})


# ------------------------------------------------------------------ legs

def legs(g, bones):
    """Four clawed legs folded back along the body (legXX_1 shoulder, _2 elbow, _3 ankle)."""
    for tag, s, side in (("FL", 5.6, 1), ("FR", 5.6, -1), ("RL", 18.4, 1), ("RR", 18.4, -1)):
        r = s_rad(s)
        hip = V3((side * r * 0.70, s, -r * 0.52))
        knee = hip + V3((side * 0.95, 1.2, -1.25))
        ankle = knee + V3((side * 0.25, 1.4, -0.55))
        toe = ankle + V3((side * 0.05, 0.6, -0.28))
        b1, b2, b3 = f"leg{tag}_1", f"leg{tag}_2", f"leg{tag}_3"
        bones += [(b1, hip), (b2, knee), (b3, ankle)]
        sw = spine_w(s)
        start = hip + V3((-side * 0.6, -0.1, 0.55))
        pts = L.bezier([start, hip, knee, ankle, toe], 9)

        def lw(i, s_, p, sw=sw, b1=b1, b2=b2, b3=b3):
            t = i / 8
            if t < 0.2:
                k = t / 0.2
                return {**{b: x * (1 - k) for b, x in sw.items()}, b1: k}
            if t < 0.45:
                return {b1: 1.0}
            if t < 0.62:
                k = (t - 0.45) / 0.17
                return {b1: 1 - k, b2: k}
            if t < 0.85:
                return {b2: 1.0}
            return {b3: 1.0}

        radii = [0.86, 0.8, 0.72, 0.62, 0.55, 0.48, 0.42, 0.36, 0.3]
        L.tube(g, pts, lambda i, s_: radii[i], 7, SR["leg"], lw,
               param=lambda i, s_, a: ((i / 8, a / (2 * math.pi)), (0, 0)), cap0=False, cap1=True)
        d = (toe - ankle).normalized()
        sx = V3((1, 0, 0))
        for k, spread in enumerate((-0.55, -0.18, 0.18, 0.55)):
            base = toe + sx * spread * side * 0.26
            tip = toe + d * 0.75 + sx * spread * side * 0.75 + V3((0, 0, -0.22))
            L.cone(g, base, tip, 0.14, 4, SR["claw"], {b3: 1.0}, bend=(0, 0.1, -0.5), rings=2)
        p = knee.lerp(hip, 0.2)
        tuft(g, p + V3((side * 0.3, 0, 0.1)), V3((side * 0.35, 1.0, 0.3)), V3((0, 0, 1)), 1.9, 0.4,
             {b1: 0.6, b2: 0.4}, curl=0.3 * side, ray=0.0)


# ------------------------------------------------------------------ glow (Neon in game)

def glow_ball(gg, center, radii, w, seg=10, rings=6):
    bm = bmesh.new()
    L.bm_ellipsoid(bm, center, radii, seg=seg, rings=rings)
    bmesh.ops.triangulate(bm, faces=bm.faces)
    bm.verts.index_update()
    bm.verts.ensure_lookup_table()
    verts = [vv.co.copy() for vv in bm.verts]
    tris = [tuple(vv.index for vv in f.verts) for f in bm.faces]
    bm.free()
    L.add_fused(gg, verts, tris, lambda c, n: 0, lambda p: w)


def photophores(gg):
    """Two rows of glowing spots down each flank (bioluminescent): dashes along the upper flank, dots lower."""
    for side in (1, -1):
        for row, (ang, every, ln, wd, s0, s1) in enumerate([(66, 1.17, 0.55, 0.17, 1.2, 29.5),
                                                            (112, 1.75, 0.3, 0.13, 2.0, 25.0)]):
            s = s0
            while s < s1:
                a = side * math.radians(ang)
                k = 1 - 0.55 * (s / S_LEN)
                pts = []
                for (ds, da) in ((-ln * k, 0), (-ln * 0.5 * k, wd), (ln * 0.5 * k, wd), (ln * k, 0),
                                 (ln * 0.5 * k, -wd), (-ln * 0.5 * k, -wd)):
                    r = s_rad(s + ds)
                    p, n = surface(s + ds, a + da / max(r, 0.3) * side, 0.035)
                    pts.append(gg.vert(p, spine_w(s + ds)))
                c, _ = surface(s, a, 0.045)
                ci = gg.vert(c, spine_w(s))
                for j in range(6):
                    q = (j + 1) % 6
                    if side > 0:
                        gg.tri((pts[j], pts[q], ci), 0)
                    else:
                        gg.tri((pts[q], pts[j], ci), 0)
                s += every


def glow(gg, anchors):
    for nm in ("eyeL", "eyeR"):
        glow_ball(gg, anchors[nm], (0.30 * HS, 0.40 * HS, 0.21 * HS), {"head": 1.0})
    glow_ball(gg, anchors["pearl"], (0.5, 0.5, 0.5), {"jaw": 1.0}, seg=12, rings=8)
    glow_ball(gg, anchors["whiskerL"], (0.2, 0.2, 0.2), {"wkL3": 1.0}, seg=8, rings=5)
    glow_ball(gg, anchors["whiskerR"], (0.2, 0.2, 0.2), {"wkR3": 1.0}, seg=8, rings=5)
    photophores(gg)


# ------------------------------------------------------------------ the build

def build():
    g = Geo()
    gg = Geo()
    bones = [("root", V3((0, 0, 0))), ("head", H((0, -0.55, 0.22))), ("jaw", H((0, -1.55, -0.32)))]
    for i in range(1, S_BONES + 1):
        bones.append((f"sp{i:02d}", V3((0, s_bone_y(i), 0))))
    upper, jaw = head_shapes()
    L.add_fused(g, upper[0], upper[1], head_region, lambda p: {"head": 1.0})
    L.add_fused(g, jaw[0], jaw[1], jaw_region, lambda p: {"jaw": 1.0})
    tongue(g)
    teeth(g)
    spikes(g)
    horns(g)
    whiskers(g, bones)
    body(g)
    crest(g, gg)
    tailfin(g, gg)
    mane(g)
    legs(g, bones)
    anchors = {
        "eyeL": H((0.92, -2.62, 0.55)), "eyeR": H((-0.92, -2.62, 0.55)),
        "pearl": H((0.0, -4.9, -1.45)), "mouth": H((0.0, -6.7, -0.35)),
        "whiskerL": whisker_path(1)[-1], "whiskerR": whisker_path(-1)[-1],
        "nostrilL": H((0.4, -6.4, 0.66)), "nostrilR": H((-0.4, -6.4, 0.66)),
        "hinge": H((0, -1.55, -0.32)),
    }
    glow(gg, anchors)
    return g, gg, bones, anchors
