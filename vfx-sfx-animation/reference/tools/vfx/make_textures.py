"""Procedural VFX textures (bible Section 15, docs/ANIM_VFX_METHOD.md): grayscale with alpha, painted in code so one
sheet serves every palette (the client tints it). Anime look: hard-edged value bands (core, mid, edge), no soft
gradients except glows. Flipbooks loop seamlessly (the noise is periodic in time). Plain numpy + Pillow.

  python3 art/vfx/make_textures.py [name ...]   -> art/vfx/out/tex/<name>.png and out/tex/_preview.png

Sheets (Roblox: square power-of-two, 1024 px max, frames padded so mipmaps don't bleed):
  flame      8x8 Loop, 128 px frames: a flame tongue licking upward (StartRandom, 20 to 30 fps)
  burst      4x4 OneShot, 256 px frames: a fire burst that blooms, breaks into tongues and burns away
  smoke      4x4 OneShot: a dark billow that swells and thins out
  spark      a hard round spark (Squash it for streaks)
  streak     a thin tapered line (VelocityParallel embers and sparks)
  star       a four-point twinkle
  glow       a soft round glow (the only soft one: cores and light spikes)
  impact     an anime impact burst: sharp uneven rays from a hot center (contact frames)
  ring       a flat ring for decals and flat particles: bright inner edge, broken outer edge
  scorch     a soot blotch with cracks (ground, normal blend)
  sigil      a fire ground sigil: rings, flame marks, a star (the ultimate's ground signature)
  strip_ring a ring mesh's strip (U around, tiles; V inner -> outer): bright inner edge burning out
  strip_tornado  a fire shell's strip (U around, tiles; V up): rising flame streaks, fading top and bottom
  strip_slash    a crescent's strip (U tail -> head; V inner -> outer): a burning arc, hot at the head
  strip_beam     a beam's strip (U along, tiles; V across): a flame streak for jets and swirl ribbons
"""
import math
import os
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "out", "tex")

# value bands (gray levels) of the anime look: the client's color does the hue
CORE, MID, EDGE = 1.0, 0.72, 0.44


# ------------------------------------------------------------------ noise

def fft_noise(shape, beta, seed):
    """Periodic noise in every axis (seamless tiles and loops): random phases on a 1/f^beta spectrum."""
    rng = np.random.default_rng(seed)
    freqs = np.meshgrid(*[np.fft.fftfreq(n) * n for n in shape], indexing="ij")
    k = np.sqrt(sum(f ** 2 for f in freqs))
    amp = np.zeros_like(k)
    amp[k > 0] = 1.0 / k[k > 0] ** beta
    spec = amp * np.exp(2j * np.pi * rng.random(shape))
    n = np.real(np.fft.ifftn(spec))
    return n / (np.abs(n).max() + 1e-9)


def sample(grid, *coords):
    """Periodic multilinear lookup: coords in grid periods (1.0 = the whole axis), any shape."""
    dims = grid.shape
    idx = []
    for c, n in zip(coords, dims):
        x = np.asarray(c, float) * n
        i0 = np.floor(x).astype(int)
        idx.append((i0 % n, (i0 + 1) % n, x - np.floor(x)))
    out = 0.0
    for corner in range(2 ** len(dims)):
        w = 1.0
        ii = []
        for a, (i0, i1, f) in enumerate(idx):
            bit = (corner >> a) & 1
            ii.append(i1 if bit else i0)
            w = w * (f if bit else 1 - f)
        out = out + grid[tuple(ii)] * w
    return out


def smoothstep(e0, e1, x):
    t = np.clip((x - e0) / (e1 - e0), 0, 1)
    return t * t * (3 - 2 * t)


def bands(f, cut, aa, levels=((0.0, EDGE), (0.3, MID), (0.6, CORE))):
    """Hard anime value bands of a field f (higher = hotter): alpha where f > cut, steps of gray above it."""
    alpha = smoothstep(cut - aa, cut + aa, f)
    val = np.zeros_like(f)
    for at, v in levels:
        val = np.where(f > cut + at, v, val)
    # anti-alias the band edges a little
    return val, alpha


def rgba(val, alpha):
    v = np.clip(val, 0, 1)
    a = np.clip(alpha, 0, 1)
    img = np.stack([v, v, v, a], axis=-1)
    img[..., :3] *= (a > 0.001)[..., None]
    return Image.fromarray((img * 255 + 0.5).astype(np.uint8), "RGBA")


def grid_xy(n, x0=-1, x1=1, y0=0, y1=1):
    """Pixel centers: x left->right, y bottom->top (image rows flipped on output)."""
    xs = np.linspace(x0, x1, n, endpoint=False) + (x1 - x0) / (2 * n)
    ys = np.linspace(y1, y0, n, endpoint=False) - (y1 - y0) / (2 * n)
    return np.meshgrid(xs, ys)


def pack(frames, cols, size, pad):
    """Frames (PIL, size - 2*pad each) into a square sheet with transparent padding round every frame."""
    sheet = Image.new("RGBA", (cols * size, cols * size), (0, 0, 0, 0))
    inner = size - 2 * pad
    for i, f in enumerate(frames):
        f = f.resize((inner, inner), Image.LANCZOS)
        sheet.paste(f, ((i % cols) * size + pad, (i // cols) * size + pad))
    return sheet


# ------------------------------------------------------------------ flipbooks

def flame():
    """8x8 Loop: one flame tongue. The shape is a teardrop whose sides are pushed by rising noise; the tip breaks
    off in licks. 64 frames, noise periodic over the loop (scrolls two noise periods upward per loop)."""
    N, R = 64, 256
    big = fft_noise((32, 32, 32), 1.6, 3)      # (t, y, x)
    fine = fft_noise((32, 64, 64), 1.25, 4)
    x, y = grid_xy(R, -1, 1, 0, 1.18)
    frames = []
    for j in range(N):
        t = j / N
        n1 = sample(big, t, y * 0.55 - t * 2, x * 0.35 + 0.5)
        n2 = sample(fine, t, y * 1.1 - t * 4, x * 0.7)
        h = np.clip(y, 0, None)
        xx = x + 0.32 * h ** 1.1 * n1 + 0.05 * n2
        r = 0.6 * np.clip(1 - h / 1.05, 0, 1) ** 0.85 * np.clip(h / 0.16, 0, 1) ** 0.45 + 1e-4
        f = 1 - np.abs(xx) / r
        f = f + 0.42 * h * n2 - 0.25 * h ** 2 + 0.1 * (1 - h)
        f = np.where(y < 0, -1, f)
        val, a = bands(f, 0.08, 0.025, ((0.0, EDGE), (0.26, MID), (0.55, CORE)))
        frames.append(rgba(val, a))
    return pack(frames, 8, 128, 3)


def burst():
    """4x4 OneShot: a fire burst. Blooms out fast, the edge breaks into tongues that lean upward, then it burns
    away from the outside in (the erosion threshold rises)."""
    N, R = 16, 384
    big = fft_noise((48, 48), 1.7, 11)
    fine = fft_noise((96, 96), 1.3, 12)
    x, y = grid_xy(R, -1, 1, -1, 1)
    frames = []
    for j in range(N):
        t = j / (N - 1)
        grow = 1 - (1 - min(1.0, t / 0.45)) ** 3
        rad = 0.22 + 0.62 * grow
        cy = -0.08 + 0.2 * t
        yy = (y - cy) * (1 - 0.18 * t)
        d = np.sqrt(x ** 2 + yy ** 2)
        ang = np.arctan2(yy, x)
        n1 = sample(big, d * 0.35 - t * 0.5, ang / (2 * np.pi))
        n2 = sample(fine, x * 0.45 + 0.5, y * 0.45 - t * 0.6)
        up = np.clip(yy, 0, None) * (0.4 + 0.6 * t)        # tongues stretch upward as it rises
        f = 1 - d / rad + 0.55 * n1 * (0.3 + 0.7 * grow) + 0.25 * n2 + up * 0.5
        cut = 0.04 + 0.95 * max(0.0, t - 0.25) ** 1.25
        core_at = 0.55 - 0.25 * t
        val, a = bands(f, cut, 0.02, ((0.0, EDGE), (0.22, MID), (core_at, CORE)))
        frames.append(rgba(val, a))
    return pack(frames, 4, 256, 4)


def smoke():
    """4x4 OneShot: a billow. Swells, the edge stays lumpy, thins out and breaks up; two soft-edged tones."""
    N, R = 16, 384
    big = fft_noise((48, 48), 1.9, 21)
    fine = fft_noise((96, 96), 1.4, 22)
    x, y = grid_xy(R, -1, 1, -1, 1)
    frames = []
    for j in range(N):
        t = j / (N - 1)
        rad = 0.35 + 0.5 * (1 - (1 - t) ** 2)
        d = np.sqrt(x ** 2 + (y + 0.1 - 0.15 * t) ** 2)
        n1 = sample(big, x * 0.4 + 0.5 + t * 0.1, y * 0.4 - t * 0.3)
        n2 = sample(fine, x * 0.6 - t * 0.2, y * 0.6 + 0.3)
        f = 1 - d / rad + 0.45 * n1 + 0.18 * n2
        cut = 0.05 + 0.85 * t ** 1.6
        a = smoothstep(cut - 0.06, cut + 0.1, f) * (1 - 0.35 * t)
        val = np.where(f > cut + 0.3 + 0.1 * n2, 0.62, 0.42)
        frames.append(rgba(val, a))
    return pack(frames, 4, 256, 4)


# ------------------------------------------------------------------ sprites

def ss(n, k=4):
    """A supersampled canvas: draw at k times, call done() to downsample."""
    return n * k


def spark():
    x, y = grid_xy(256, -1, 1, -1, 1)
    d = np.sqrt(x ** 2 + y ** 2)
    val = np.where(d < 0.32, CORE, MID)
    a = smoothstep(0.62, 0.5, d)
    return rgba(val, a).resize((128, 128), Image.LANCZOS)


def streak():
    x, y = grid_xy(512, -1, 1, -1, 1)
    w = 0.085 * np.clip(1 - np.abs(y) / 0.96, 0, 1) ** 0.7
    f = 1 - np.abs(x) / (w + 1e-4)
    val = np.where(f > 0.5, CORE, MID)
    a = smoothstep(0.0, 0.12, f)
    return rgba(val, a).resize((128, 128), Image.LANCZOS)


def star():
    x, y = grid_xy(512, -1, 1, -1, 1)
    ax, ay = np.abs(x), np.abs(y)
    # four thin rays (a concave diamond) plus a small hot center
    rays = np.minimum(ax * 9 + ay, ay * 9 + ax)
    f = 1 - rays / 0.95
    d = np.sqrt(x ** 2 + y ** 2)
    f = np.maximum(f, 1 - d / 0.2)
    val = np.where(d < 0.14, CORE, np.where(f > 0.45, CORE, MID))
    a = smoothstep(0.0, 0.08, f)
    return rgba(val, a).resize((256, 256), Image.LANCZOS)


def glow():
    x, y = grid_xy(256, -1, 1, -1, 1)
    d = np.sqrt(x ** 2 + y ** 2)
    a = np.clip(1 - d, 0, 1) ** 2.2
    return rgba(np.ones_like(d), a)


def impact():
    """Sharp uneven rays out of a hot center, the anime contact flash (drawn as polygons, supersampled)."""
    K = 4
    n = 512 * K
    rng = np.random.default_rng(31)
    im = Image.new("L", (n, n), 0)
    al = Image.new("L", (n, n), 0)
    dv, da = ImageDraw.Draw(im), ImageDraw.Draw(al)
    c = n / 2
    m = 22
    for i in range(m):
        th = 2 * math.pi * (i + rng.uniform(-0.3, 0.3)) / m
        length = c * rng.uniform(0.55, 0.98) * (1.0 if i % 2 == 0 else 0.7)
        half = rng.uniform(0.045, 0.09)
        base = c * 0.16
        pts = [(c + base * math.cos(th - half * 3), c + base * math.sin(th - half * 3)),
               (c + length * math.cos(th), c + length * math.sin(th)),
               (c + base * math.cos(th + half * 3), c + base * math.sin(th + half * 3))]
        da.polygon(pts, fill=255)
        dv.polygon(pts, fill=int(255 * MID))
        inner = [(c + (p[0] - c) * 0.55, c + (p[1] - c) * 0.55) for p in pts]
        dv.polygon(inner, fill=255)
    r = c * 0.3
    da.ellipse((c - r, c - r, c + r, c + r), fill=255)
    dv.ellipse((c - r, c - r, c + r, c + r), fill=255)
    out = Image.merge("RGBA", (im, im, im, al))
    return out.resize((512, 512), Image.LANCZOS)


def ring():
    x, y = grid_xy(1024, -1, 1, -1, 1)
    d = np.sqrt(x ** 2 + y ** 2)
    ang = np.arctan2(y, x) / (2 * np.pi)
    nz = fft_noise((128,), 1.2, 41)
    n = sample(nz, ang * 6)
    inner, outer = 0.62, 0.9 + 0.07 * n
    f = np.minimum((d - inner) / 0.02, (outer - d) / (outer - inner))
    val = np.where(d < inner + 0.06, CORE, np.where(d < inner + 0.15, MID, EDGE))
    a = smoothstep(0.0, 0.06, f)
    return rgba(val, a).resize((512, 512), Image.LANCZOS)


def scorch():
    x, y = grid_xy(1024, -1, 1, -1, 1)
    d = np.sqrt(x ** 2 + y ** 2)
    nz = fft_noise((128, 128), 1.5, 51)
    n = sample(nz, x * 0.5 + 0.5, y * 0.5 + 0.5)
    f = 1 - d / 0.82 + 0.3 * n
    a = smoothstep(0.0, 0.35, f) * 0.92
    # radial cracks: dark lines along a few angles, broken by noise
    ang = np.arctan2(y, x)
    cracks = np.zeros_like(d)
    rng = np.random.default_rng(52)
    for th in rng.uniform(-math.pi, math.pi, 9):
        dth = np.angle(np.exp(1j * (ang - th)))
        wob = 0.03 * sample(nz, d * 2, th)
        cracks = np.maximum(cracks, smoothstep(0.02, 0.0, np.abs(dth - wob) * d) * (d < rng.uniform(0.6, 0.95)))
    val = 0.16 + 0.12 * (n > 0.15) - 0.1 * cracks
    a = np.maximum(a, cracks * smoothstep(0.98, 0.7, d))
    return rgba(val, a).resize((512, 512), Image.LANCZOS)


def sigil():
    """The fire ground sigil (Inferno Pillar's ground signature): two rings, eight flame marks pointing out, an
    eight-point star, dots. White on clear, drawn supersampled."""
    K = 3
    n = 1024 * K
    al = Image.new("L", (n, n), 0)
    d = ImageDraw.Draw(al)
    c = n / 2

    def circle(r, w):
        d.ellipse((c - r, c - r, c + r, c + r), outline=255, width=int(w))

    circle(c * 0.97, 14 * K)
    circle(c * 0.86, 6 * K)
    circle(c * 0.48, 8 * K)
    circle(c * 0.40, 4 * K)
    for i in range(8):
        th = 2 * math.pi * i / 8
        # a flame mark: a teardrop pointing outward between the two outer rings
        base, tip = c * 0.55, c * 0.84
        pts = []
        for k in range(21):
            s = k / 20
            r = base + (tip - base) * s
            half = 0.11 * math.sin(math.pi * min(1.0, s * 1.25)) ** 0.8 * (1 - s) ** 0.6
            pts.append((c + r * math.cos(th + half), c + r * math.sin(th + half)))
        for k in range(20, -1, -1):
            s = k / 20
            r = base + (tip - base) * s
            half = 0.11 * math.sin(math.pi * min(1.0, s * 1.25)) ** 0.8 * (1 - s) ** 0.6
            pts.append((c + r * math.cos(th - half), c + r * math.sin(th - half)))
        d.polygon(pts, fill=255)
        # a dot between marks
        th2 = th + math.pi / 8
        rr = c * 0.035
        px, py = c + c * 0.915 * math.cos(th2), c + c * 0.915 * math.sin(th2)
        d.ellipse((px - rr, py - rr, px + rr, py + rr), fill=255)
    # an eight-point star from two squares
    for rot in (0, math.pi / 4):
        pts = [(c + c * 0.38 * math.cos(rot + k * math.pi / 2), c + c * 0.38 * math.sin(rot + k * math.pi / 2)) for k in range(4)]
        d.polygon(pts, outline=255, width=int(6 * K))
    circle(c * 0.08, 10 * K)
    al = al.resize((1024, 1024), Image.LANCZOS)
    v = Image.new("L", al.size, 255)
    return Image.merge("RGBA", (v, v, v, al))


# ------------------------------------------------------------------ mesh strips

def strip_ring():
    """U around (tiles), V inner (0) -> outer (1): a hot inner edge that burns out into licks."""
    W, H = 1024, 256
    nz = fft_noise((64, 16), 1.4, 61)
    u = (np.arange(W) + 0.5) / W
    v = (np.arange(H)[::-1] + 0.5) / H
    U, Vv = np.meshgrid(u, v)
    n = sample(nz, U * 1.0, Vv * 0.5)
    f = 1 - Vv / (0.75 + 0.25 * n)
    val = np.where(Vv < 0.12, CORE, np.where(f > 0.35, MID, EDGE))
    a = smoothstep(0.0, 0.06, f) * smoothstep(0.0, 0.04, Vv)
    return rgba(val, a)


def strip_tornado():
    """U around (tiles), V bottom (0) -> top (1): rising flame streaks, broken and banded, fading out at both
    ends (Roblox meshes have no vertex alpha, so the fade lives in the texture)."""
    W, H = 512, 1024
    nz = fft_noise((32, 128), 1.5, 71)     # (y, x): streaks are long in V, narrow in U
    u = (np.arange(W) + 0.5) / W
    v = (np.arange(H)[::-1] + 0.5) / H
    U, Vv = np.meshgrid(u, v)
    n = sample(nz, Vv * 0.5, U * 1.0)
    n2 = sample(nz, Vv * 1.5 + 0.3, U * 2.0 + 0.5)
    f = 0.5 + 0.55 * n + 0.25 * n2
    ends = smoothstep(0.0, 0.18, Vv) * smoothstep(1.0, 0.7, Vv)
    f = f * ends
    val, a = bands(f, 0.32, 0.02, ((0.0, EDGE), (0.18, MID), (0.36, CORE)))
    return rgba(val, a)


def strip_slash():
    """U tail (0) -> head (1), V inner (0) -> outer (1): a burning arc. Hot and full at the head, thinning to the
    tail; the outer edge licks, the inner edge is clean."""
    W, H = 1024, 256
    nz = fft_noise((32, 64), 1.4, 81)
    u = (np.arange(W) + 0.5) / W
    v = (np.arange(H)[::-1] + 0.5) / H
    U, Vv = np.meshgrid(u, v)
    n = sample(nz, Vv * 0.5, U * 1.0)
    width = 0.15 + 0.85 * U ** 0.8
    f = 1 - (Vv / (width * (0.85 + 0.2 * n)))
    f = np.minimum(f, (1 - U) * 25)
    val = np.where(f > 0.65, CORE, np.where(f > 0.3, MID, EDGE))
    a = smoothstep(0.0, 0.05, f) * smoothstep(0.0, 0.02, Vv)
    return rgba(val, a)


def strip_beam():
    """U along the beam (tiles), V across: a flame streak with a hot center line and licking edges."""
    W, H = 512, 128
    nz = fft_noise((16, 64), 1.3, 91)
    u = (np.arange(W) + 0.5) / W
    v = (np.arange(H)[::-1] + 0.5) / H
    U, Vv = np.meshgrid(u, v)
    n = sample(nz, Vv * 0.5, U * 1.0)
    d = np.abs(Vv - 0.5) * 2
    f = 1 - d / (0.7 + 0.3 * n)
    val = np.where(f > 0.6, CORE, np.where(f > 0.3, MID, EDGE))
    a = smoothstep(0.0, 0.08, f)
    return rgba(val, a)


MAKERS = {"flame": flame, "burst": burst, "smoke": smoke, "spark": spark, "streak": streak, "star": star,
          "glow": glow, "impact": impact, "ring": ring, "scorch": scorch, "sigil": sigil,
          "strip_ring": strip_ring, "strip_tornado": strip_tornado, "strip_slash": strip_slash,
          "strip_beam": strip_beam}


def preview(names):
    """All textures on a dark-red ground so values and alpha read (for review)."""
    tiles = []
    for nm in names:
        im = Image.open(os.path.join(OUT, nm + ".png"))
        im.thumbnail((384, 384))
        bg = Image.new("RGBA", (392, 392), (40, 16, 12, 255))
        bg.alpha_composite(im, ((392 - im.width) // 2, (392 - im.height) // 2))
        ImageDraw.Draw(bg).text((4, 4), nm, fill=(255, 255, 255, 255))
        tiles.append(bg)
    cols = 5
    rows = (len(tiles) + cols - 1) // cols
    out = Image.new("RGBA", (cols * 394, rows * 394), (0, 0, 0, 255))
    for i, t in enumerate(tiles):
        out.paste(t, ((i % cols) * 394, (i // cols) * 394))
    out.convert("RGB").save(os.path.join(OUT, "_preview.png"))


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    names = sys.argv[1:] or list(MAKERS)
    for nm in names:
        MAKERS[nm]().save(os.path.join(OUT, nm + ".png"))
        print("wrote", nm)
    preview([n for n in MAKERS if os.path.exists(os.path.join(OUT, n + ".png"))])
