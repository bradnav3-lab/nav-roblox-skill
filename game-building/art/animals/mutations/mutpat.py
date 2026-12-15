# Skill copy: The mutation textures, worked out per texel from each look's palette.
# From Roll Up Animals (its animal pipeline began in Unbox An Animal, which took it from Steal a Ride).
# Run: imported by mutate.py
# Comments below cite the reference game's own BIBLE.md, CLAUDE.md, docs and build steps; the rules they stand
# for are in this skill's manual/14-models-block.md, 15-models-meshy.md and 16-studs-color-texture.md.
"""Mutation looks: the textures, worked out per texel in numpy (no image editing, no baking). Steal a Ride's
art/mounts/mutations/mutpat.py (read-only over there), changed for the animals here: what changed is at the bottom of this
text.

Every texel of an animal's atlas knows where it sits on the animal (its rest-pose place and normal), which piece it belongs
to (the body, an eye that keeps its own colors, or one of the mutation's add-on pieces) and what the body looked like there
(the old color, the stud shading, how light that color was). A look turns that into a color map, a metalness map, a
roughness map and, for the looks that pulse in the game, a tint mask in the color map's alpha (SurfaceAppearance.AlphaMode =
TintMask: the client tints only those texels). Patterns are computed from the 3D place, so they run on across the seams.

Looks (docs/MUTATIONS.md): Golden (polished engraved gold), Frozen (glossy ice and frost), Lava (basalt and magma cracks,
pulses), Storm (storm cloud and lightning veins, flashes), Rainbow (flowing bands, frames), Galaxy (drifting nebula and
twinkling stars, frames).

Changed here: the animals are much darker or lighter than a pony (a penguin is nearly all black), so `tone` is measured
against the animal's own main color (mutate.py): its main color always comes out as the look's main color, and what was
lighter or darker on it stays lighter or darker. Pink cheeks keep a little of their blush. swatch() paints what has no place
of its own on the atlas (a Meshy animal's eyelids and eye rims)."""
import math
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import palettes  # noqa: E402

# every colour a look paints with, from its palette grid (palettes/<Mu>_palette.json; Roll Up Animals, step 10)
PAL = {mu: [np.array(c, dtype=np.float64) for c in palettes.colors(mu)] for mu in palettes.LOOKS}

# texel material ids (the rasteriser writes one per texel)
BODY, KEEP = 0, 1
ICE, GOLD, GEM_RED, GEM_BLUE, OBSIDIAN, MAGMA, CLOUD, BOLT, PRISM, STARGOLD, HALO, GEM_GREEN, PLANET = range(10, 23)

FRAMES = {}                                 # flipbook frames: none in Roll Up Animals (Unbox: Rainbow and Galaxy 8 each);
                                            # a look is one still set of pictures, its movement the particle effect
FPS = {"Rainbow": 7, "Galaxy": 5}
TINT = {}                                   # TintMask animations: none here (Unbox: Lava pulse, Storm flash)
METAL = ("Golden", "Galaxy")                # the looks that need a metalness map


# ------------------------------------------------------------------ noise

_GRAD = np.array([[1, 1, 0], [-1, 1, 0], [1, -1, 0], [-1, -1, 0], [1, 0, 1], [-1, 0, 1], [1, 0, -1], [-1, 0, -1],
                  [0, 1, 1], [0, -1, 1], [0, 1, -1], [0, -1, -1]], dtype=np.float64)


def _hash(ix, iy, iz, seed):
    # (skill copy) the spatial-hash primes are written in hex; the values are unchanged
    h = (ix.astype(np.int64) * 0x466F45D) ^ (iy.astype(np.int64) * 0x127409F) ^ (iz.astype(np.int64) * 0x4F9FFB7)
    h = h ^ np.int64(seed * 0x9E3779B1 % (1 << 31))
    h = (h ^ (h >> 13)) * 0x4BF19F61
    h = h ^ (h >> 16)
    return h & 0x7FFFFFFF


def hash01(ix, iy, iz, seed=0):
    return (_hash(ix, iy, iz, seed) & 0xFFFFFF) / float(0x1000000)


def perlin(p, seed=0):
    """3D gradient noise, about -1..1. p: (n, 3)."""
    pi = np.floor(p)
    f = p - pi
    pi = pi.astype(np.int64)
    w = f * f * f * (f * (f * 6 - 15) + 10)
    vals = {}
    for dx in (0, 1):
        for dy in (0, 1):
            for dz in (0, 1):
                g = _GRAD[_hash(pi[:, 0] + dx, pi[:, 1] + dy, pi[:, 2] + dz, seed) % 12]
                d = f - np.array([dx, dy, dz], dtype=np.float64)
                vals[(dx, dy, dz)] = np.einsum("ij,ij->i", g, d)
    x00 = vals[0, 0, 0] + w[:, 0] * (vals[1, 0, 0] - vals[0, 0, 0])
    x10 = vals[0, 1, 0] + w[:, 0] * (vals[1, 1, 0] - vals[0, 1, 0])
    x01 = vals[0, 0, 1] + w[:, 0] * (vals[1, 0, 1] - vals[0, 0, 1])
    x11 = vals[0, 1, 1] + w[:, 0] * (vals[1, 1, 1] - vals[0, 1, 1])
    y0 = x00 + w[:, 1] * (x10 - x00)
    y1 = x01 + w[:, 1] * (x11 - x01)
    return (y0 + w[:, 2] * (y1 - y0)) * 1.4


def fbm(p, octaves=4, seed=0, lac=2.03, gain=0.5):
    out = np.zeros(len(p))
    amp, tot = 1.0, 0.0
    q = p
    for o in range(octaves):
        out += amp * perlin(q, seed + o * 17)
        tot += amp
        amp *= gain
        q = q * lac + 3.7
    return out / tot


def voronoi(p, seed=0, jitter=0.85):
    """F1, F2 distances and the nearest cell's random value. p: (n, 3) in cell units."""
    pi = np.floor(p).astype(np.int64)
    n = len(p)
    f1 = np.full(n, 9.0)
    f2 = np.full(n, 9.0)
    cid = np.zeros(n)
    for dx in (-1, 0, 1):
        for dy in (-1, 0, 1):
            for dz in (-1, 0, 1):
                cx, cy, cz = pi[:, 0] + dx, pi[:, 1] + dy, pi[:, 2] + dz
                fx = cx + 0.5 + (hash01(cx, cy, cz, seed) - 0.5) * jitter
                fy = cy + 0.5 + (hash01(cx, cy, cz, seed + 1) - 0.5) * jitter
                fz = cz + 0.5 + (hash01(cx, cy, cz, seed + 2) - 0.5) * jitter
                d = (fx - p[:, 0]) ** 2 + (fy - p[:, 1]) ** 2 + (fz - p[:, 2]) ** 2
                closer = d < f1
                f2 = np.where(closer, f1, np.minimum(f2, d))
                cid = np.where(closer, hash01(cx, cy, cz, seed + 3), cid)
                f1 = np.where(closer, d, f1)
    return np.sqrt(f1), np.sqrt(f2), cid


def sstep(e0, e1, x):
    t = np.clip((x - e0) / (e1 - e0), 0.0, 1.0)
    return t * t * (3 - 2 * t)


def mix(a, b, t):
    """Colors only: a, b are (3,) or (n, 3); t is a scalar, (n,) or (n, 3)."""
    a = np.asarray(a, dtype=np.float64)
    b = np.asarray(b, dtype=np.float64)
    t = np.asarray(t, dtype=np.float64)
    if t.ndim == 1:
        t = t[:, None]
    return a + (b - a) * t


def col(*rgb):
    return np.array(rgb, dtype=np.float64)


def ramp3(t, dark, mid, light):
    t = np.clip(t, 0, 1)[:, None]
    lo = dark + (mid - dark) * np.clip(t / 0.5, 0, 1)
    hi = mid + (light - mid) * np.clip((t - 0.5) / 0.5, 0, 1)
    return np.where(t < 0.5, lo, hi)


def hsv(h, s, v):
    h = (h % 1.0) * 6.0
    i = np.floor(h).astype(int) % 6
    f = h - np.floor(h)
    p = v * (1 - s)
    q = v * (1 - s * f)
    t = v * (1 - s * (1 - f))
    r = np.choose(i, [v, q, p, p, t, v])
    g = np.choose(i, [t, v, v, q, p, p])
    b = np.choose(i, [p, p, t, v, v, q])
    return np.stack([r, g, b], axis=1)


def specks(p, scale, density, seed, radius=0.18):
    """Tiny round specks scattered in 3D (cells of 1/scale studs): 0..1 brightness and each speck's random value."""
    q = p * scale
    qi = np.floor(q).astype(np.int64)
    best = np.zeros(len(p))
    rnd = np.zeros(len(p))
    for dx in (-1, 0, 1):
        for dy in (-1, 0, 1):
            for dz in (-1, 0, 1):
                cx, cy, cz = qi[:, 0] + dx, qi[:, 1] + dy, qi[:, 2] + dz
                on = hash01(cx, cy, cz, seed) < density
                sx = cx + hash01(cx, cy, cz, seed + 1)
                sy = cy + hash01(cx, cy, cz, seed + 2)
                sz = cz + hash01(cx, cy, cz, seed + 3)
                d = np.sqrt((sx - q[:, 0]) ** 2 + (sy - q[:, 1]) ** 2 + (sz - q[:, 2]) ** 2)
                v = np.where(on, sstep(radius, 0.0, d), 0.0)
                take = v > best
                rnd = np.where(take, hash01(cx, cy, cz, seed + 4), rnd)
                best = np.maximum(best, v)
    return best, rnd


# ------------------------------------------------------------------ the looks
# T = dict of per-texel arrays: P (n, 3) place, in studs of an animal the size of Steal a Ride's pony, N (n, 3), mat (n,),
# t (n,) add-on param 0 base .. 1 tip, piece (n,), base (n, 3) old color, detail (n,) stud shading (1 = flat), tone (n,)
# 0..1 how light the old color was against the animal's main one (that one is 0.5), blush (n,) 1 on a pink cheek.
# Each look returns rgb (n, 3), alpha (n,), metal (n,), rough (n,) for frame k of K.

def _studs(rgb, T, strength=1.0):
    d = 1.0 + (np.clip(T["detail"], 0.45, 1.3) - 1.0) * strength
    return np.clip(rgb * d[:, None], 0, 1)


def _blush(rgb, T, c, k):
    b = T.get("blush")
    return mix(rgb, c, b * k) if b is not None and b.any() else rgb


def _near(T):
    """1 right round an eye, fading out: the dark looks are lighter there, so the eyes (which keep their colors) stand out."""
    n = T.get("near")
    return n if n is not None else np.zeros(len(T["P"]))


def _hues(T, raw=False):
    """How red, how green and how blue this place was on the plain animal (0..1 each): a red scarf, green leaves, blue glass
    keep telling themselves apart in a look's own materials."""
    h, s = T.get("hue"), T.get("sat")
    if h is None:
        z = np.zeros(len(T["P"]))
        return z, z, z
    d = lambda c, w: sstep(w, w * 0.35, np.abs((h - c + 0.5) % 1.0 - 0.5)) * s        # noqa: E731
    got = d(0.985, 0.085), d(0.34, 0.13), d(0.62, 0.17)
    if raw or "calm" not in T:
        return got
    return tuple(g * T["calm"][:, i] for i, g in enumerate(got))     # (what most of it is, is the look's own: a red lobster is in plain ice)


def look_golden(T, k=0, K=1):
    P, mat, tone = T["P"], T["mat"], T["tone"]
    n = len(P)
    # (a deeper gold than Blender needs: in Roblox polished metal takes on the blue of the sky and came out lemon)
    base = ramp3(tone, PAL["Golden"][0], PAL["Golden"][1], PAL["Golden"][2])
    red, green, blue = _hues(T)
    lift = (0.78 + 0.44 * np.clip(tone, 0, 1))[:, None]
    base = mix(base, np.clip(PAL["Golden"][3] * lift, 0, 1), red * 0.85)          # rose gold
    base = mix(base, np.clip(PAL["Golden"][4] * lift, 0, 1), green * 0.60)       # yellow gold (a green animal all in green gold was olive)
    base = mix(base, np.clip(PAL["Golden"][5] * lift, 0, 1), blue * 0.75)        # champagne gold (white gold came out stone gray)
    # engraved filigree: contour lines of a slow noise field, plus a finer scroll
    f = fbm(P * 0.55, 3, seed=11)
    lines = sstep(0.07, 0.0, 0.5 - np.abs(((f * 5.0) % 1.0) - 0.5))
    scroll = sstep(0.12, 0.0, np.abs(np.sin(fbm(P * 1.4, 2, seed=5) * 9.0)))
    eng = np.clip(lines + 0.6 * scroll, 0, 1)
    rgb = base * (1.0 - 0.32 * eng)[:, None]
    sp, _ = specks(P, 6.0, 0.07, 41, 0.3)
    rgb = mix(rgb, PAL["Golden"][6], sp * 0.75)
    rgb = _blush(rgb, T, PAL["Golden"][7], 0.55)
    rgb = _studs(rgb, T, 0.9)
    metal = np.full(n, 0.88)
    rough = 0.2 + 0.06 * fbm(P * 2.0, 2, seed=3) + 0.28 * eng - 0.12 * sp
    # add-ons
    g = mat == GOLD
    rgb[g] = mix(PAL["Golden"][8], PAL["Golden"][9], T["t"][g])
    metal[g], rough[g] = 1.0, 0.14
    for m, c in ((GEM_RED, PAL["Golden"][10]), (GEM_BLUE, PAL["Golden"][11]), (GEM_GREEN, PAL["Golden"][12])):
        s = mat == m
        fc = 0.5 + 0.5 * np.clip(T["N"][s] @ np.array([-0.35, -0.5, 0.79]), -1, 1)        # cut faces catch the light
        rgb[s] = mix(c * 0.62, mix(c, PAL["Golden"][13], 0.55), fc ** 1.6)
        metal[s], rough[s] = 0.05, 0.05
    return rgb, np.ones(n), metal, np.clip(rough, 0.04, 1)


def look_frozen(T, k=0, K=1):
    P, mat, tone = T["P"], T["mat"], T["tone"]
    n = len(P)
    base = ramp3(tone, PAL["Frozen"][0], PAL["Frozen"][1], PAL["Frozen"][2])
    red, green, blue = _hues(T)
    base = mix(base, PAL["Frozen"][3], red * 0.55)                                # lilac, sea green and deep blue ice
    base = mix(base, PAL["Frozen"][4], green * 0.50)
    base = mix(base, PAL["Frozen"][5], blue * 0.40)
    deep = fbm(P * 0.6, 3, seed=7)
    rgb = mix(base, base * PAL["Frozen"][6], sstep(0.05, 0.5, deep) * 0.6)
    # frost: crystal cell edges + blooming white patches + fine dendrite noise
    warp = P + 0.35 * np.stack([fbm(P * 0.8, 2, 1), fbm(P * 0.8, 2, 2), fbm(P * 0.8, 2, 3)], axis=1)
    f1, f2, _ = voronoi(warp * 2.1, seed=19)
    edge = sstep(0.09, 0.0, f2 - f1)
    bloom = sstep(0.15, 0.6, fbm(P * 1.1, 4, seed=23))
    dend = sstep(0.55, 0.85, np.abs(perlin(P * 6.0, 31)))
    frost = np.clip(edge * 0.85 + bloom * 0.55 + dend * bloom * 0.4, 0, 1)
    snow = sstep(0.45, 0.85, T["N"][:, 2] + 0.25 * fbm(P * 2.2, 2, seed=27)) * (mat == BODY)
    frost = np.clip(frost + snow * 0.8, 0, 1)
    rgb = mix(rgb, PAL["Frozen"][7], frost * 0.85)
    # deep cracks in the ice
    c1, c2, _ = voronoi(P * 0.65, seed=29)
    crack = sstep(0.035, 0.0, c2 - c1) * (1 - bloom * 0.5)
    rgb = mix(rgb, PAL["Frozen"][8], crack * 0.75)
    sp, _ = specks(P, 6.0, 0.1, 37, 0.3)
    rgb = mix(rgb, PAL["Frozen"][9], sp)
    rgb = _blush(rgb, T, PAL["Frozen"][10], 0.6)
    rgb = _studs(rgb, T, 0.8)
    metal = np.full(n, 0.05)
    rough = 0.07 + 0.5 * frost - 0.05 * sp
    s = mat == ICE
    tt = T["t"][s]
    facet = (hash01(T["piece"][s], (T["N"][s, 0] * 7).astype(np.int64), (T["N"][s, 2] * 7).astype(np.int64), 3) - 0.5)
    rgb[s] = mix(PAL["Frozen"][11], PAL["Frozen"][12], sstep(0.0, 1.0, tt)) * (1.0 + 0.12 * facet)[:, None]
    metal[s], rough[s] = 0.15, 0.04
    return np.clip(rgb, 0, 1), np.ones(n), metal, np.clip(rough, 0.03, 1)


def _magma(P, scale=1.0, seed=0):
    """Crack strength 0..1 of a warped magma crack network (P in studs)."""
    warp = P + 0.45 * np.stack([fbm(P * 0.5, 2, seed + 1), fbm(P * 0.5, 2, seed + 2), fbm(P * 0.5, 2, seed + 3)], axis=1)
    f1, f2, _ = voronoi(warp * 1.05 * scale, seed=seed + 4)
    big = sstep(0.17, 0.015, f2 - f1)
    g1, g2, _ = voronoi(warp * 2.7 * scale, seed=seed + 5)
    fine = sstep(0.07, 0.0, g2 - g1) * 0.75
    return np.clip(np.maximum(big, fine), 0, 1)


def _magma_rgb(c):
    out = mix(PAL["Lava"][0], PAL["Lava"][1], sstep(0.15, 0.55, c))
    return mix(out, PAL["Lava"][2], sstep(0.6, 0.98, c))


MOLTEN = False                              # (Roll Up Animals, step 15f) set by mutate.py from fit.json "molten"


def _crust(P, seed=0):
    """0..1, 1 in the middle of a dark crust plate floating on molten rock (P in studs)."""
    warp = P + 0.35 * np.stack([fbm(P * 0.5, 2, seed + 1), fbm(P * 0.5, 2, seed + 2), fbm(P * 0.5, 2, seed + 3)], axis=1)
    f1, f2, _ = voronoi(warp * 0.7, seed=seed + 4)
    return sstep(0.13, 0.17, f2 - f1)


def look_lava_molten(T):
    """Lava on an animal that is black rock and ember already (the Volcano's herd, fit.json "molten"): turned inside out,
    so it still reads as its own look. The body runs molten, orange to gold, with plates of dark crust floating on it and
    thin cracks of white heat between them; the obsidian spikes and magma drips are the same pieces."""
    P, mat, tone = T["P"], T["mat"], T["tone"]
    n = len(P)
    heat = fbm(P * 0.9, 3, seed=81)
    rgb = _magma_rgb(0.62 + 0.38 * sstep(-0.5, 0.6, heat))
    rgb = mix(rgb, PAL["Lava"][2], np.clip((tone - 0.6) * 1.5, 0, 0.6))          # what was pale runs white-hot
    crust = _crust(P, 90)
    rock = fbm(P * 1.6, 4, seed=51)
    crustc = mix(PAL["Lava"][3], PAL["Lava"][4], sstep(-0.4, 0.6, rock))
    rgb = mix(rgb, PAL["Lava"][2], sstep(0.0, 0.5, crust) * (1 - sstep(0.5, 1.0, crust)) * 0.8)     # a white-hot rim round each plate
    rgb = mix(rgb, crustc, sstep(0.5, 1.0, crust))
    rgb = _blush(rgb, T, PAL["Lava"][9], 0.55)
    rgb = _studs(rgb, T, 1.0)
    alpha = 1.0 - crust
    metal = np.zeros(n)
    rough = 0.3 + 0.55 * crust
    s = mat == OBSIDIAN
    cs = _magma(P[s], 1.6, 70)
    ob = mix(PAL["Lava"][10], PAL["Lava"][11], T["t"][s] * 0.5)
    rgb[s] = mix(ob, _magma_rgb(cs), sstep(0.2, 0.55, cs))
    alpha[s] = sstep(0.2, 0.55, cs)
    rough[s] = 0.12 + 0.18 * alpha[s]
    m = mat == MAGMA
    rgb[m] = _magma_rgb(0.55 + 0.45 * T["t"][m])
    alpha[m], rough[m] = 1.0, 0.25
    return np.clip(rgb, 0, 1), alpha, metal, rough


def look_lava(T, k=0, K=1):
    if MOLTEN:
        return look_lava_molten(T)
    P, mat, tone = T["P"], T["mat"], T["tone"]
    n = len(P)
    rock = fbm(P * 1.6, 4, seed=51)
    base = mix(PAL["Lava"][3], PAL["Lava"][4], sstep(-0.4, 0.6, rock))
    base = mix(base, PAL["Lava"][5] * (0.75 + 0.5 * sstep(-0.4, 0.6, rock))[:, None], np.clip((tone - 0.55) * 1.9, 0, 0.85))     # pale parts glow like embers
    red, green, blue = _hues(T)
    base = mix(base, PAL["Lava"][6], red * 0.60)
    base = mix(base, PAL["Lava"][7], _near(T) * 0.8)
    c = _magma(P, 1.0, 60)
    heat = sstep(0.0, 0.25, c) * (1 - sstep(0.25, 0.5, c))
    rgb = mix(base, PAL["Lava"][8], heat * 0.6)
    rgb = mix(rgb, _magma_rgb(c), sstep(0.18, 0.5, c))
    rgb = _blush(rgb, T, PAL["Lava"][9], 0.55)
    rgb = _studs(rgb, T, 1.0)
    alpha = sstep(0.18, 0.55, c)
    metal = np.zeros(n)
    rough = 0.86 - 0.56 * alpha
    s = mat == OBSIDIAN
    cs = _magma(P[s], 1.6, 70)
    ob = mix(PAL["Lava"][10], PAL["Lava"][11], T["t"][s] * 0.5)
    rgb[s] = mix(ob, _magma_rgb(cs), sstep(0.2, 0.55, cs))
    alpha[s] = sstep(0.2, 0.55, cs)
    rough[s] = 0.12 + 0.18 * alpha[s]
    m = mat == MAGMA
    rgb[m] = _magma_rgb(0.55 + 0.45 * T["t"][m])
    alpha[m], rough[m] = 1.0, 0.25
    return np.clip(rgb, 0, 1), alpha, metal, rough


def look_storm(T, k=0, K=1):
    P, mat, tone = T["P"], T["mat"], T["tone"]
    n = len(P)
    q = P * 0.55
    warp = q + 0.8 * np.stack([fbm(q, 3, 81), fbm(q + 5.2, 3, 82), fbm(q + 9.1, 3, 83)], axis=1)
    cl = fbm(warp, 5, seed=84)
    base = ramp3(sstep(-0.55, 0.65, cl) * 0.85 + (tone - 0.5) * 0.52,
                 PAL["Storm"][0], PAL["Storm"][1], PAL["Storm"][2])
    red, green, blue = _hues(T)
    base = mix(base, base * col(1.18, 0.92, 1.24), red * 0.8)
    base = mix(base, base * col(0.82, 1.08, 1.12), green * 0.8)
    base = mix(base, PAL["Storm"][3], _near(T) * 0.75)
    # lightning: ridges of warped noise, a trunk and thinner branches
    wq = P * 0.42 + 0.5 * np.stack([fbm(P * 0.9, 2, 91), fbm(P * 0.9, 2, 92), fbm(P * 0.9, 2, 93)], axis=1)
    r1 = 1.0 - np.abs(perlin(wq, 95))
    r2 = 1.0 - np.abs(perlin(wq * 2.3 + 1.7, 96))
    core = np.maximum(sstep(0.955, 0.985, r1), sstep(0.965, 0.99, r2) * 0.8)
    glow = np.maximum(sstep(0.86, 0.97, r1), sstep(0.9, 0.98, r2) * 0.6)
    rgb = mix(base, PAL["Storm"][4], glow * 0.75)
    rgb = mix(rgb, PAL["Storm"][5], core)
    rgb = _blush(rgb, T, PAL["Storm"][6], 0.5)
    rgb = _studs(rgb, T, 0.85)
    alpha = np.clip(glow, 0, 1)
    metal = np.zeros(n)
    rough = 0.62 - 0.3 * glow
    s = mat == CLOUD
    pc = fbm(P[s] * 1.3, 3, seed=88)
    rgb[s] = mix(PAL["Storm"][7], PAL["Storm"][8], np.clip(T["t"][s] * 0.8 + pc * 0.3, 0, 1))
    alpha[s], rough[s] = 0.0, 0.92
    b = mat == BOLT
    rgb[b] = np.where(T["t"][b][:, None] < -0.5, PAL["Storm"][9], mix(PAL["Storm"][10], PAL["Storm"][11], np.clip(T["t"][b], 0, 1)))
    alpha[b], rough[b] = 0.28, 0.35          # (a bolt stays yellow between strikes: the tint is blue)
    return np.clip(rgb, 0, 1), alpha, metal, rough


_RDIR = np.array([0.28, -1.0, 0.55]) / np.linalg.norm([0.28, -1.0, 0.55])


def look_rainbow(T, k=0, K=1):
    P, mat, tone = T["P"], T["mat"], T["tone"]
    n = len(P)
    phase = 0.17 * (P @ _RDIR) + 0.1 * fbm(P * 0.35, 3, seed=101)
    red, green, blue = _hues(T)
    hue = phase + k / max(K, 1) + 0.16 * red + 0.30 * green - 0.20 * blue
    sat = 0.72 + 0.12 * fbm(P * 0.8, 2, seed=102) - 0.62 * np.clip(tone - 0.55, 0, 0.45) - 0.10 * _near(T)
    rgb = hsv(hue, np.clip(sat, 0.35, 0.85), np.full(n, 1.0))
    sheen = sstep(0.75, 1.0, np.sin(phase * math.tau * 3.0 + fbm(P, 2, 103) * 2.0))
    rgb = mix(rgb, PAL["Rainbow"][0], sheen * 0.22)
    sp, _ = specks(P, 6.0, 0.08, 107, 0.3)
    rgb = mix(rgb, PAL["Rainbow"][0], sp * 0.9)
    rgb = _blush(rgb, T, PAL["Rainbow"][1], 0.75)
    rgb = _studs(rgb, T, 0.9)
    metal = np.full(n, 0.08)
    rough = np.full(n, 0.2) - 0.1 * sp
    s = mat == PRISM
    tt = T["t"][s]
    prgb = hsv(hue[s] + tt * 0.5, np.full(s.sum(), 0.75), np.full(s.sum(), 1.0))
    edge = sstep(0.8, 1.0, tt)
    rgb[s] = mix(prgb, PAL["Rainbow"][0], edge * 0.6 + 0.12)
    metal[s], rough[s] = 0.2, 0.03
    return np.clip(rgb, 0, 1), np.ones(n), metal, np.clip(rough, 0.03, 1)


_NEB = np.array(palettes.colors("Galaxy", "nebula"))


def _palette(x):
    x = (x % 1.0) * len(_NEB)
    i = np.floor(x).astype(int) % len(_NEB)
    j = (i + 1) % len(_NEB)
    f = (x - np.floor(x))[:, None]
    f = f * f * (3 - 2 * f)
    return _NEB[i] * (1 - f) + _NEB[j] * f


def look_galaxy(T, k=0, K=1):
    P, mat, tone = T["P"], T["mat"], T["tone"]
    n = len(P)
    th = math.tau * k / max(K, 1)
    drift = np.array([math.cos(th), math.sin(th), 0.5 * math.sin(th)]) * 0.42
    q = P * 0.42 + drift
    warp = q + 0.9 * np.stack([fbm(q, 3, 121), fbm(q + 4.3, 3, 122), fbm(q + 8.7, 3, 123)], axis=1)
    dens = sstep(-0.32, 0.5, fbm(warp, 5, seed=124) + 0.50 * np.clip(tone - 0.5, 0, 0.5))      # pale parts lie in the nebula
    core = sstep(0.55, 0.95, dens)
    base = mix(PAL["Galaxy"][0], PAL["Galaxy"][1], sstep(-0.5, 0.5, fbm(P * 0.3, 2, 125)))
    base = mix(base, PAL["Galaxy"][2], _near(T) * 0.8)
    pal = _palette(fbm(P * 0.28 + 7.1, 2, seed=126) * 0.9 + 0.33 * math.sin(th) + 0.05 * tone
                   + 0.28 * _hues(T)[0] - 0.22 * _hues(T)[1] + 0.45 * _hues(T)[2])
    rgb = base + pal * (dens * 0.95)[:, None] + PAL["Galaxy"][3] * (core * 0.3)[:, None]
    # stars: small twinkling ones and a few big ones
    s1, r1 = specks(P, 5.0, 0.22, 131, 0.26)
    tw = 0.45 + 0.55 * np.sin(th + r1 * math.tau) ** 2
    s2, r2 = specks(P, 2.0, 0.09, 137, 0.22)
    halo2, _ = specks(P, 2.0, 0.09, 137, 0.5)
    rgb = rgb + PAL["Galaxy"][4] * (halo2 * 0.35)[:, None]
    tw2 = 0.6 + 0.4 * np.sin(th * 1.0 + r2 * math.tau) ** 2
    starc = mix(PAL["Galaxy"][5], PAL["Galaxy"][6], r1)
    rgb = mix(rgb, starc, (s1 * tw)[:, None] * np.ones((1, 3)))
    rgb = mix(rgb, PAL["Galaxy"][7], np.clip(s2 * tw2 * 1.3, 0, 1))
    rgb = _blush(rgb, T, PAL["Galaxy"][8], 0.5)
    rgb = _studs(rgb, T, 0.75)
    metal = np.full(n, 0.12)
    rough = 0.32 - 0.15 * s2
    s = mat == STARGOLD
    rgb[s] = mix(PAL["Galaxy"][9], PAL["Galaxy"][10], T["t"][s]) * (0.9 + 0.1 * math.sin(th + 1.0))
    metal[s], rough[s] = 0.55, 0.16
    g = mat == PLANET                        # a little gas giant: bands that drift round it
    tb = T["t"][g] + 0.05 * fbm(P[g] * 2.0, 2, seed=141)
    rgb[g] = mix(_palette(tb * 1.6 + 0.2 * math.sin(th)), PAL["Galaxy"][11], 0.22 + 0.22 * np.sin(tb * math.tau * 3.5))
    metal[g], rough[g] = 0.0, 0.45
    h = mat == HALO
    band = 0.5 + 0.5 * np.sin(T["t"][h] * math.tau * 3.0)
    rgb[h] = mix(_palette(T["t"][h] + 0.25 * math.sin(th)) * 0.9, PAL["Galaxy"][12], band * 0.55)
    metal[h], rough[h] = 0.35, 0.18
    return np.clip(rgb, 0, 1), np.ones(n), metal, np.clip(rough, 0.04, 1)


LOOKS = {"Golden": look_golden, "Frozen": look_frozen, "Lava": look_lava, "Storm": look_storm,
         "Rainbow": look_rainbow, "Galaxy": look_galaxy}

# what an eyelid (its light, middle and dark), an eye's rim and the rim's inside are painted: they share one spot of the
# atlas between both eyes, so a pattern has no place to run on
_SWATCH = {mu: tuple(palettes.colors(mu, "swatch")) for mu in palettes.LOOKS if palettes.colors(mu, "swatch")}


def swatch(mu, slot, t, k=0, K=1):
    """The color of a slot of the eyes' strip at t (0 the lid's edge .. 1 its root): "up", "lo", "rim" or "rimin"."""
    if mu == "Rainbow":
        h = np.full_like(t, {"up": 0.62, "lo": 0.80, "rim": 0.14, "rimin": 0.90}[slot] + k / max(K, 1))
        s, v = {"up": (0.55, 1.0), "lo": (0.55, 0.94), "rim": (0.60, 1.0), "rimin": (0.75, 0.62)}[slot]
        return hsv(h + 0.10 * t, np.full_like(t, s), np.full_like(t, v) - 0.14 * t)
    li, mid, dk, rim, rimin = (np.array(c) for c in _SWATCH[mu])
    if mu == "Galaxy":
        li, mid, dk = (mix(c, _palette(np.array([0.15 + 0.12 * math.sin(math.tau * k / max(K, 1))]))[0] * 0.8, 0.3) for c in (li, mid, dk))
    if slot == "rim":
        return np.ones((len(t), 1)) * rim
    if slot == "rimin":
        return np.ones((len(t), 1)) * rimin
    out = np.where((t < 0.5)[:, None], mix(li * np.ones((len(t), 3)), mid, t / 0.5), mix(mid * np.ones((len(t), 3)), dk, (t - 0.5) / 0.5))
    return out * (0.94 if slot == "lo" else 1.0)


SWATCH_METAL = {"Golden": 0.88, "Galaxy": 0.12}
SWATCH_ROUGH = {"Golden": 0.22, "Frozen": 0.16, "Lava": 0.8, "Storm": 0.6, "Rainbow": 0.2, "Galaxy": 0.32}
