# Skill copy: Modelled eyes: a ball, two hinged lids, a rim and a painted iris, and the face expressions.
# From Roll Up Animals (its animal pipeline began in Unbox An Animal, which took it from Steal a Ride).
# Run: imported by build_meshy_pet.py, clean_texture.py and mutations/mutate.py
# Comments below cite the reference game's own BIBLE.md, CLAUDE.md, docs and build steps; the rules they stand
# for are in this skill's manual/14-models-block.md, 15-models-meshy.md and 16-studs-color-texture.md.
"""Modeled eyes with real eyelids for the Meshy animals (the reference game's designer, 2026-11-30: "add eye lids too find a way to add
perfect looking eye lids like amazing and add facial and blinking expressions ... very polished"; asked, they chose new
3D eyes over keeping Meshy's painted ones). art/animals/build_meshy_pet.py imports this; everything here is plain numpy.

An eye is four small meshes standing on one flat spot of the head:
  ball   a dome: the front of an ellipsoid whose middle is sunk behind the skin. Its picture (white, iris, pupil, two
         shines) is painted by paint_eye(), crisp and without studs. Its own bone turns it a little, to look about
  upper  an orange-peel slice of a slightly bigger ellipsoid, hinged at the eye's two corners like a doll's lid. Open, it
  lower  has turned back inside the head and only its edge shows; closed, the two slices meet over the ball. A dark lash
         line runs along each edge, and the edge has thickness
  rim    a soft raised ring round the opening, that the lids slide out from under
The slices turn about the line through the corners (x here), and an ellipsoid of revolution about x turns into itself,
so a lid can never cut into the ball or gape, at any angle: that is why it looks right half closed, squinting or shut.

Local axes of an eye: x = to the viewer's right, y = up, z = out of the face. a = half the height of the opening."""
import math

import numpy as np

S_LID = 1.065                               # a lid's ellipsoid, against the ball's
BAND = 0.16                                 # the strip along the top of the texture that belongs to the eyes
DEG = math.pi / 180.0
OPEN_UP, OPEN_LO, MEET = 36.0, -46.0, -18.0  # where the lid edges rest (degrees up from straight ahead), and where they meet


def basis(n, roll=0.0):
    """(x, y, z) of an eye that faces n: x to the viewer's right, y up, turned by roll degrees (+ = counter-clockwise)."""
    n = np.array(n, dtype=float)
    n /= np.linalg.norm(n)
    up = np.array([0.0, 0.0, 1.0])
    y = up - n * (up @ n)
    y /= np.linalg.norm(y)
    x = np.cross(y, n)
    c, s = math.cos(roll * DEG), math.sin(roll * DEG)
    return x * c + y * s, -x * s + y * c, n


class Eye:
    """One eye. side "L" or "R"; c the point on the skin, n its way out, a the half height, w half width / half height."""

    def __init__(self, side, c, n, a, w=0.9, roll=0.0, bulge=1.25, open_up=None, open_lo=None, lash=9.0, flicks=0):
        self.side, self.a, self.w = side, float(a), float(w)
        self.lash, self.flicks = float(lash), int(flicks)
        self.x, self.y, self.z = basis(n, roll)
        self.c = np.array(c, dtype=float)
        self.R = self.a * bulge
        self.Rx = self.R * self.w
        self.d = math.sqrt(max(self.R ** 2 - self.a ** 2, 1e-9))
        self.O = self.c - self.z * self.d    # the middle of the ellipsoid: every bone of the eye turns about it
        self.open_up = OPEN_UP if open_up is None else float(open_up)
        self.open_lo = OPEN_LO if open_lo is None else float(open_lo)
        self.gaze = (0.0, 0.0)               # where its iris is (aim below)

    def world(self, p):
        p = np.asarray(p, dtype=float)
        return self.c + p[..., 0:1] * self.x + p[..., 1:2] * self.y + p[..., 2:3] * self.z

    def local(self, p):
        q = np.asarray(p, dtype=float) - self.c
        return np.stack([q @ self.x, q @ self.y, q @ self.z], -1)

    # ---------------------------------------------------------------- the four meshes: (verts, faces, uvs a corner, smooth)
    def ball(self, seg=12, rings=(17.0, 35.0, 53.0, 68.0)):
        V, F, UV = [(0, 0, self.R - self.d)], [], []
        for r in rings:
            s, c = math.sin(r * DEG), math.cos(r * DEG)
            for i in range(seg):
                t = 2 * math.pi * (i + 0.5) / seg
                V.append((self.Rx * s * math.cos(t), self.R * s * math.sin(t), self.R * c - self.d))

        def uv(v):
            return (0.5 + v[0] / (2.4 * self.w * self.a), 0.5 + v[1] / (2.4 * self.a))
        for i in range(seg):
            F.append((0, 1 + i, 1 + (i + 1) % seg))
        for k in range(len(rings) - 1):
            a0, b0 = 1 + k * seg, 1 + (k + 1) * seg
            for i in range(seg):
                j = (i + 1) % seg
                F.append((a0 + i, b0 + i, b0 + j, a0 + j))
        for f in F:
            UV.append([uv(V[v]) for v in f])
        return np.array(V, float), F, UV, True

    def _lid(self, edge, rows, sign, cols, where):
        """A slice from angle `edge` away from the opening (sign +1 up, -1 down). rows: degrees from the edge."""
        sR, sRx = self.R * S_LID, self.Rx * S_LID
        al = [math.pi * (0.055 + 0.89 * i / (cols - 1)) for i in range(cols)]

        def pt(alpha, th, k=1.0):
            return (sRx * k * math.cos(alpha), sR * k * math.sin(alpha) * math.sin(th * DEG),
                    sR * k * math.sin(alpha) * math.cos(th * DEG) - self.d)
        V, F, UV = [], [], []
        inner = 1.012 / S_LID
        V += [pt(x, edge - sign * 1.0, inner) for x in al]             # the edge's thickness, down to the ball
        for r in rows:
            V += [pt(x, edge + sign * r) for x in al]
        for k in range(len(rows)):
            a0, b0 = k * cols, (k + 1) * cols
            for i in range(cols - 1):
                q = (a0 + i, a0 + i + 1, b0 + i + 1, b0 + i)           # along the edge is toward -x as alpha grows
                F.append(q if sign < 0 else q[::-1])
                if k < 2:                                              # the thickness and the lash line
                    UV.append([where("lash", 0.5, 0.5)] * 4)
                else:
                    v0, v1 = (rows[k - 1] - rows[1]) / (rows[-1] - rows[1]), (rows[k] - rows[1]) / (rows[-1] - rows[1])
                    uv = [where("up" if sign > 0 else "lo", (i + j) / (cols - 1.0), v) for j, v in ((0, v0), (1, v0), (1, v1), (0, v1))]
                    UV.append(uv if sign < 0 else uv[::-1])
        return np.array(V, float), F, UV, True

    def upper(self, where, cols=11):
        V, F, UV, sm = self._lid(self.open_up, (0.0, self.lash, 34.0, 60.0, 84.0), 1, cols, where)
        if self.flicks:                      # lashes: flat spikes off the outer end of the edge, seen from both sides
            V = list(map(tuple, V))
            sg = 1.0 if self.side == "L" else -1.0
            sR, sRx = self.R * S_LID * 1.01, self.Rx * S_LID * 1.01

            def pt(alpha, th, k=1.0):
                return np.array((sRx * k * math.cos(alpha), sR * k * math.sin(alpha) * math.sin(th * DEG),
                                 sR * k * math.sin(alpha) * math.cos(th * DEG) - self.d))
            for i in range(self.flicks):
                al = (0.30 + 0.17 * i) * math.pi if sg > 0 else (0.70 - 0.17 * i) * math.pi
                half = 0.045 * math.pi
                p0, p1 = pt(al - half, self.open_up + 1.0), pt(al + half, self.open_up + 1.0)
                tip = (p0 + p1) / 2 + np.array((sg * (0.34 - 0.10 * i), 0.10 + 0.13 * i, 0.16)) * self.a
                b = len(V)
                V += [tuple(p0), tuple(p1), tuple(tip)] * 2
                F += [(b, b + 2, b + 1), (b + 3, b + 4, b + 5)]
                UV += [[where("lash", 0.5, 0.5)] * 3] * 2
            V = np.array(V, float)
        return V, F, UV, sm

    def lower(self, where, cols=11):
        return self._lid(self.open_lo, (0.0, 0.62 * self.lash, 32.0, 56.0, 78.0), -1, cols, where)

    def rim(self, where, seg=18, size=1.0):
        ay = math.sqrt((self.R * S_LID) ** 2 - self.d ** 2)
        ax = ay * self.w
        rows = ((1.02, -0.04), (1.08, 0.11), (1.0 + 0.40 * size, -0.06))
        V, F, UV = [], [], []
        for k, z in rows:
            grow = (k - 1.0) * ay
            for i in range(seg):
                t = 2 * math.pi * (i + 0.5) / seg
                V.append(((ax + grow) * math.cos(t), (ay + grow) * math.sin(t), z * self.a))
        for k in range(len(rows) - 1):
            for i in range(seg):
                j = (i + 1) % seg
                F.append((k * seg + i, (k + 1) * seg + i, (k + 1) * seg + j, k * seg + j))
                UV.append([where("rimin" if k == 0 else "rim", 0.5, 0.5)] * 4)
        return np.array(V, float), F, UV, True


# -------------------------------------------------------------------- the strip of the texture the eyes live in
# In texture coordinates (v up): the strip is v in [1 - BAND, 1]; the left eye's picture, the right eye's, then swatches.
PAD = 0.006


def _rect(slot):
    """(u0, v0, u1, v1) of a slot of the strip."""
    b = BAND
    if slot in ("L", "R"):
        u0 = 0.0 if slot == "L" else b
        return u0 + PAD, 1 - b + PAD, u0 + b - PAD, 1 - PAD
    n = {"up": 0, "lo": 1, "lash": 2, "rim": 3, "rimin": 4, "x1": 5, "x2": 6}[slot]
    w = 0.07
    u0 = 2 * b + n * w
    return u0 + PAD, 1 - b + PAD, u0 + w - PAD, 1 - PAD


def where(slot, s, t):
    u0, v0, u1, v1 = _rect(slot)
    m = 0.12                                 # keep clear of the slot's edges
    s, t = m + s * (1 - 2 * m), m + t * (1 - 2 * m)
    return (u0 + (u1 - u0) * s, v0 + (v1 - v0) * t)


def ball_uv(side, u, v):
    u0, v0, u1, v1 = _rect(side)
    return (u0 + (u1 - u0) * min(1, max(0, u)), v0 + (v1 - v0) * min(1, max(0, v)))


def rgb(h):
    if not isinstance(h, str):
        return np.array(h, dtype=float)
    h = h.lstrip("#")
    return np.array([int(h[i:i + 2], 16) / 255.0 for i in (0, 2, 4)])


def mixc(a, b, t):
    return a + (b - a) * np.clip(t, 0, 1)[..., None]


def shade(c, k):
    """k > 0 lighter, < 0 darker."""
    c = rgb(c)
    return c + (1 - c) * k if k > 0 else c * (1 + k)


def paint_eye(size, w, spec, side, ss=4, gaze=(0.0, 0.0), bulge=1.25):
    """One eye's picture, (size, size, 3), row 0 at the BOTTOM, as seen from straight in front of it. Everything is
    drawn on the ball's own round surface, so an iris that looks to one side is still a circle when you stand where it
    looks. gaze: (degrees to the viewer's right, degrees up) from straight out of the eye: where the iris is."""
    N = size * ss
    g = (np.arange(N) + 0.5) / N * 2 - 1
    X, Y = np.meshgrid(g * 1.2, g * 1.2)     # in half heights of the opening (x is already squeezed by w in the texture)
    sx, sy = X / bulge, Y / bulge
    rr = np.sqrt(np.minimum(sx ** 2 + sy ** 2, 0.9999))
    D = np.stack([sx, sy, np.sqrt(1 - rr ** 2)], -1)
    D /= np.linalg.norm(D, axis=-1, keepdims=True)
    gy, gp = gaze[0] * DEG, gaze[1] * DEG
    G = np.array([math.sin(gy) * math.cos(gp), math.sin(gp), math.cos(gy) * math.cos(gp)])
    ux = np.array([math.cos(gy), 0.0, -math.sin(gy)])
    uy = np.cross(G, ux)
    ang = np.arccos(np.clip(D @ G, -1, 1))
    dx, dy = D @ ux, D @ uy
    ln = np.maximum(np.sqrt(dx ** 2 + dy ** 2), 1e-9)
    U, Vv = ang * dx / ln * bulge, ang * dy / ln * bulge      # flat map round the middle of the iris, in half heights
    white, iris, deep = rgb(spec.get("white", "#FFFFFF")), rgb(spec["iris"]), rgb(spec.get("iris_deep", "#000000"))
    if "iris_deep" not in spec:
        deep = iris * 0.42
    pupil = rgb(spec.get("pupil", "#160C08"))
    ring = rgb(spec.get("ring", "#1A0E0A"))
    r = float(spec.get("iris_size", 0.98))
    pr = float(spec.get("pupil_size", 0.50)) * r
    aa = 2.4 / N * 1.2

    def disc(cx, cy, rx, ry=None):
        ry = rx if ry is None else ry
        q = np.sqrt(((U - cx) / rx) ** 2 + ((Vv - cy) / ry) ** 2)
        return np.clip((1 - q) * min(rx, ry) / aa + 0.5, 0, 1)
    img = np.ones((N, N, 3)) * white
    img = mixc(img, white * np.array([0.80, 0.85, 0.94]), np.clip((Y - 0.30) / 0.75, 0, 1) * 0.9)     # under the upper lid
    img = mixc(img, ring, disc(0, 0, r + 0.055))
    body = mixc(np.ones((N, N, 3)) * iris, deep, np.clip((Vv + 0.05) / (r * 1.0), 0, 1) ** 0.9)
    body = mixc(body, iris + (1 - iris) * 0.50, disc(0, -0.46 * r, 0.62 * r, 0.40 * r) * 0.85)   # light gathered low
    img = mixc(img, body, disc(0, 0, r - 0.015))
    shape = spec.get("pupil_shape", "round")
    if shape == "slit":
        img = mixc(img, pupil, disc(0, 0, pr * 0.46, pr * 1.42))
    elif shape == "wide":
        img = mixc(img, pupil, disc(0, 0, pr * 1.22, pr * 0.78))
    elif shape == "oval":
        img = mixc(img, pupil, disc(0, 0.02, pr * 0.86, pr * 1.12))
    else:
        img = mixc(img, pupil, disc(0, 0, pr))
    hx = -0.30 * r
    img = mixc(img, np.ones(3), disc(hx, 0.36 * r, 0.285 * r, 0.31 * r))
    img = mixc(img, np.ones(3), disc(-hx * 0.95, -0.34 * r, 0.135 * r))
    img = img.reshape(size, ss, size, ss, 3).mean((1, 3))
    return np.clip(img, 0, 1)


def aim(eyes, far=5.0, most=32.0, share=1.0, up=0.0):
    """Both eyes look at one point in front of the face, not each along its own way out (the reference game's designer, 2026-11-30, of the
    first animal: "a little like lazy eye and it looks like it is not looking at anything"). far: how far off that
    point is, in gaps between the eyes; most: an eye on the side of the head turns at most this far; share: how much of
    the way. Sets e.gaze = (degrees to the viewer's right, degrees up) on each."""
    way = sum(e.z for e in eyes)
    way = way / np.linalg.norm(way)
    mid = sum(e.c for e in eyes) / len(eyes)
    gap = max(np.linalg.norm(a.c - b.c) for a in eyes for b in eyes) if len(eyes) > 1 else eyes[0].a * 6
    flat = np.array([way[0], way[1], 0.35 * way[2]])
    flat /= np.linalg.norm(flat)
    target = mid + flat * far * max(gap, 6 * eyes[0].a)
    for e in eyes:
        g = target - e.O
        g /= np.linalg.norm(g)
        yaw_, pit_ = math.degrees(math.atan2(g @ e.x, g @ e.z)), math.degrees(math.asin(np.clip(g @ e.y, -1, 1)))
        yaw_, pit_ = yaw_ * share, pit_ * share + up
        k = math.hypot(yaw_, pit_)
        if k > most:
            yaw_, pit_ = yaw_ * most / k, pit_ * most / k
        e.gaze = (yaw_, pit_)


def paint_strip(res, eyes, spec, lid, rim):
    """{slot: (x0, y0, array)} in pixels of a res x res image whose row 0 is at the bottom (Blender's order)."""
    out = {}

    def box(slot):
        u0, v0, u1, v1 = _rect(slot)
        p = PAD * 0.8
        x0, y0, x1, y1 = (u0 - p) * res, (v0 - p) * res, (u1 + p) * res, (v1 + p) * res
        return int(round(x0)), int(round(y0)), int(round(x1)), int(round(y1))
    for e in eyes:
        u0, v0, u1, v1 = _rect(e.side)
        x0, y0 = int(round(u0 * res)), int(round(v0 * res))
        n = int(round((u1 - u0) * res))
        pic = paint_eye(n, e.w, spec, e.side, gaze=e.gaze, bulge=e.R / e.a)
        m = max(1, int(PAD * res * 0.8))
        out[e.side] = (x0 - m, y0 - m, np.pad(pic, ((m, m), (m, m), (0, 0)), mode="edge"))
    lid = rgb(lid)
    for slot, ramp in (("up", (shade(lid, 0.10), lid, shade(lid, -0.20))), ("lo", (shade(lid, 0.04), shade(lid, -0.05), shade(lid, -0.22)))):
        x0, y0, x1, y1 = box(slot)
        t = np.linspace(0, 1, y1 - y0)[:, None]
        col = np.where(t < 0.5, ramp[0] + (ramp[1] - ramp[0]) * (t / 0.5), ramp[1] + (ramp[2] - ramp[1]) * ((t - 0.5) / 0.5))
        out[slot] = (x0, y0, np.repeat(col[:, None, :], x1 - x0, 1))
    for slot, c in (("lash", rgb(spec.get("lash", "#1A0E0A"))), ("rim", rgb(rim)), ("rimin", shade(rim, -0.30))):
        x0, y0, x1, y1 = box(slot)
        out[slot] = (x0, y0, np.ones((y1 - y0, x1 - x0, 3)) * c)
    return out
