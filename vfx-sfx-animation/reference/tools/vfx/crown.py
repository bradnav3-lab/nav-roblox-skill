"""A crown splash, built in code (the water lab, 2026-11-05), frame by frame, the way a drop hitting water splashes:
a thin wall of water rises round the hole and flares out like a tulip, its rim thickens into a bead that breaks into
fingers, each finger throws a drop, the crown sinks back and a jet rises up the middle and throws a drop of its own.

  python3 art/vfx/crown.py      -> art/vfx/out/splash/frame_NN.obj + splash.json (build_water.py makes them wsplash_NN)

Why not the fluid solver (art/vfx/water_sim.py, kept for reference)? Mantaflow on this Mac only gave a flat spreading
pool at every resolution tried (40 to 170): the crown's wall is thinner than its grid. At 170 a frame was 400,000
triangles, and decimating that to a game budget crushed it into shards. This one is about 1,500 triangles a frame,
smooth, and shaped by hand.

Units: the crown is about 1 across at its widest (the client scales it to the hit), the impact at the origin, the
ground at z = 0, Z up (Blender), so the files drop into build_water.py like the solver's did.
"""
import json
import math
import os
import shutil

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "out", "splash")

FRAMES = 15
FPS = 30
AROUND = 36  # columns round the wall
ROWS = 7  # rows up the wall
FINGERS = 12
SEED = 7


def smooth(e0, e1, x):
    t = min(1.0, max(0.0, (x - e0) / (e1 - e0)))
    return t * t * (3 - 2 * t)


class Mesh:
    def __init__(self):
        self.v = []
        self.f = []

    def vert(self, p):
        self.v.append(tuple(float(c) for c in p))
        return len(self.v)  # OBJ is 1-based

    def quad(self, a, b, c, d):
        self.f.append((a, b, c, d))

    def tri(self, a, b, c):
        self.f.append((a, b, c))

    def sphere(self, c, r, n=8, m=5, stretch=None):
        """A small smooth ball (a drop); stretch = (axis, k) pulls it along its flight."""
        rings = []
        for i in range(1, m):
            ph = math.pi * i / m
            ring = []
            for j in range(n):
                th = 2 * math.pi * j / n
                p = np.array([math.sin(ph) * math.cos(th), math.sin(ph) * math.sin(th), math.cos(ph)]) * r
                if stretch is not None:
                    ax, k = stretch
                    p = p + ax * np.dot(p, ax) * (k - 1)
                ring.append(self.vert(c + p))
            rings.append(ring)
        top = np.array([0, 0, r])
        bot = np.array([0, 0, -r])
        if stretch is not None:
            ax, k = stretch
            top = top + ax * np.dot(top, ax) * (k - 1)
            bot = bot + ax * np.dot(bot, ax) * (k - 1)
        t = self.vert(c + top)
        b = self.vert(c + bot)
        for j in range(n):
            k = (j + 1) % n
            self.tri(t, rings[0][j], rings[0][k])
            self.tri(b, rings[-1][k], rings[-1][j])
        for a, bb in zip(rings, rings[1:]):
            for j in range(n):
                k = (j + 1) % n
                self.quad(a[j], bb[j], bb[k], a[k])

    def tube_up(self, base, height, r0, r1, n=10, rows=5, bulb=0.0):
        """A jet: a tapered column up +Z from base, with a bulb on top."""
        rings = []
        for i in range(rows + 1):
            s = i / rows
            r = r0 + (r1 - r0) * s
            if bulb and s > 0.75:
                r = max(r, bulb * math.sin(math.pi * (s - 0.75) / 0.5 + 0.0) + r1 * 0.2)
            z = height * s
            rings.append([self.vert(base + np.array([r * math.cos(2 * math.pi * j / n), r * math.sin(2 * math.pi * j / n), z]))
                          for j in range(n)])
        top = self.vert(base + np.array([0, 0, height + max(r1, bulb) * 0.6]))
        for a, b in zip(rings, rings[1:]):
            for j in range(n):
                k = (j + 1) % n
                self.quad(a[j], a[k], b[k], b[j])
        for j in range(n):
            self.tri(rings[-1][j], rings[-1][(j + 1) % n], top)

    def write(self, path):
        with open(path, "w") as fh:
            for p in self.v:
                fh.write(f"v {p[0]:.4f} {p[1]:.4f} {p[2]:.4f}\n")
            for f in self.f:
                fh.write("f " + " ".join(str(i) for i in f) + "\n")

    def tris(self):
        return sum(len(f) - 2 for f in self.f)


def frame(t, rng_fingers, drops):
    """The crown at t (0..1 over the splash)."""
    me = Mesh()
    # the wall's height, its foot's spread and its flare
    H = 0.95 * smooth(0.0, 0.32, t) - 0.8 * smooth(0.45, 1.0, t)
    Rb = 0.28 + 0.34 * (1 - (1 - min(t / 0.7, 1)) ** 2)
    Rt = Rb * (1.18 + 0.45 * t)
    fing = 0.32 * smooth(0.12, 0.42, t) * (1 - 0.6 * smooth(0.6, 1.0, t))  # how far the fingers stand up
    alive = H > 0.04
    if alive:
        cols = []
        for j in range(AROUND):
            th = 2 * math.pi * j / AROUND
            radial = np.array([math.cos(th), math.sin(th), 0.0])
            # the rim breaks into fingers: sharp peaks between scallops, each finger its own height
            ph = (FINGERS * th / (2 * math.pi)) % 1.0
            fk = int(FINGERS * th / (2 * math.pi)) % FINGERS
            peak = max(0.0, math.cos(math.pi * (ph - 0.5))) ** 7
            ztop = H * (1 + fing * rng_fingers[fk] * peak) - 0.03 * (1 - peak) * smooth(0.2, 0.5, t)
            outer, inner = [], []
            for i in range(ROWS + 1):
                s = i / ROWS
                r = Rb + (Rt - Rb) * s ** 1.8 + 0.12 * peak * fing * s ** 3
                z = ztop * s
                th_w = (0.07 * (1 - s) + 0.03 * s) * (1 - 0.4 * t)  # the wall thins as it rises
                c = radial * r + np.array([0, 0, z])
                outer.append(me.vert(c + radial * th_w))
                inner.append(me.vert(c - radial * th_w))
            # the bead round the rim: a thicker lip joining the two faces
            lip = 0.045 + 0.03 * peak * smooth(0.15, 0.45, t)
            topc = radial * (Rb + (Rt - Rb) + 0.12 * peak * fing) + np.array([0, 0, ztop])
            bead = []
            for q in range(1, 4):
                a = math.pi * q / 4
                bead.append(me.vert(topc + radial * (lip * math.cos(a)) + np.array([0, 0, lip * math.sin(a) + 0.01])))
            cols.append((outer, inner, bead))
        for j in range(AROUND):
            o0, i0, b0 = cols[j]
            o1, i1, b1 = cols[(j + 1) % AROUND]
            for i in range(ROWS):
                me.quad(o0[i], o1[i], o1[i + 1], o0[i + 1])  # outer face, outward
                me.quad(i0[i + 1], i1[i + 1], i1[i], i0[i])  # inner face, inward
            ring0 = [o0[-1]] + b0 + [i0[-1]]
            ring1 = [o1[-1]] + b1 + [i1[-1]]
            for q in range(len(ring0) - 1):
                me.quad(ring0[q], ring1[q], ring1[q + 1], ring0[q + 1])
    # the drops the fingers throw (each finger's own, once it's high enough)
    for d in drops:
        if t < d["t0"]:
            if alive and t > d["t0"] - 0.2:
                # the bead swelling at the finger's tip before it lets go
                grow = smooth(d["t0"] - 0.2, d["t0"], t)
                th = d["th"]
                radial = np.array([math.cos(th), math.sin(th), 0.0])
                tip = radial * (Rt + 0.12 * fing) + np.array([0, 0, H * (1 + fing * d["h"])])
                me.sphere(tip, d["r"] * (0.5 + 0.5 * grow), n=6, m=4)
            continue
        dt = t - d["t0"]
        p = d["p0"] + d["v"] * dt + np.array([0, 0, -0.5 * 5.5 * dt * dt])
        if p[2] < 0.02:
            continue
        v = d["v"] + np.array([0, 0, -5.5 * dt])
        sp = np.linalg.norm(v)
        me.sphere(p, d["r"], n=6, m=4, stretch=(v / sp, 1 + min(sp * 0.25, 0.9)) if sp > 1e-3 else None)
    # the jet up the middle as the crown sinks, and the drop it throws
    if t > 0.5:
        j = smooth(0.5, 0.85, t)
        jh = 0.95 * j * (1 - 0.35 * smooth(0.9, 1.0, t))
        if jh > 0.03:
            me.tube_up(np.zeros(3), jh, 0.11, 0.05, n=10, rows=6, bulb=0.085 * (1 - smooth(0.86, 0.93, t)))
        if t > 0.9:
            dt = t - 0.9
            me.sphere(np.array([0, 0, 0.95 * 0.98 + 1.4 * dt - 2.75 * dt * dt + 0.08]), 0.075, n=8, m=5,
                      stretch=(np.array([0, 0, 1.0]), 1.4))
    return me


def main():
    rng = np.random.default_rng(SEED)
    shutil.rmtree(OUT, ignore_errors=True)
    os.makedirs(OUT, exist_ok=True)
    heights = rng.uniform(0.45, 1.0, FINGERS)
    drops = []
    for k in range(FINGERS):
        if rng.random() < 0.8:
            th = 2 * math.pi * (k + 0.5) / FINGERS
            radial = np.array([math.cos(th), math.sin(th), 0.0])
            t0 = rng.uniform(0.3, 0.55)
            # where the finger's tip is when it lets go (matches frame()'s shape at t0)
            H = 0.95 * smooth(0.0, 0.32, t0) - 0.8 * smooth(0.45, 1.0, t0)
            Rb = 0.28 + 0.34 * (1 - (1 - min(t0 / 0.7, 1)) ** 2)
            Rt = Rb * (1.18 + 0.45 * t0)
            fing = 0.32 * smooth(0.12, 0.42, t0)
            p0 = radial * (Rt + 0.12 * fing) + np.array([0, 0, H * (1 + fing * heights[k]) + 0.04])
            v = radial * rng.uniform(0.9, 1.6) + np.array([0, 0, rng.uniform(1.0, 2.0)])
            drops.append({"t0": t0, "th": th, "h": heights[k], "p0": p0, "v": v, "r": rng.uniform(0.035, 0.06)})
    frames = []
    for k in range(FRAMES):
        t = (k + 0.5) / FRAMES
        me = frame(t, heights, drops)
        me.write(os.path.join(OUT, f"frame_{k:02d}.obj"))
        zs = [p[2] for p in me.v] or [0]
        frames.append({"frame": k, "tris": me.tris(), "height": round(max(zs), 3)})
        print(f"frame {k}: {me.tris()} tris, height {max(zs):.2f}")
    json.dump({"fps": FPS, "frames": frames, "source": "crown.py"}, open(os.path.join(OUT, "splash.json"), "w"), indent=1)


main()
