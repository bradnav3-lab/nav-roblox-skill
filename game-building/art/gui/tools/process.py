"""Turn Codex's raw pictures (an object on one flat key colour) into clean transparent PNGs.
From Roll Up Animals (from Unbox An Animal; banner from Fight for Animals). Codex runs these itself inside a job
(its prompt tells it to), from art/gui/, so the paths below are relative to art/gui/. Python 3 with numpy and Pillow.

  python3 tools/process.py icon  raw/icons/x.png  out/icons/x.png  [size=512]
  python3 tools/process.py pair  raw/animals/x.png raw/animals/x_silly.png out/animals/x  [size=512]
  python3 tools/process.py glyph raw/glyphs/x.png out/glyphs/x.png [size=256]     (white shape on black -> white on clear)
  python3 tools/process.py check out/icons/x.png      (prints what is wrong with a finished file, or "ok")
  python3 tools/process.py banner raw/biomes/x.png out/biomes/x.png   (a wide scene -> 1020 x 250, its middle band;
                                                   copied from Fight for Animals' process.py)

icon:  the key colour is read from the corners, removed with a soft edge, its spill taken out of the edge pixels,
       stray specks dropped, the object trimmed, centred on a square with a 4% margin and resized.
pair:  both pictures are keyed the same way, then the silly one is scaled and placed so its outline sits exactly on
       the normal one's (same height, same feet, same middle): the game swaps one for the other in place.
"""
import sys

import numpy as np
from PIL import Image, ImageFilter

MARGIN = 0.04


def key_color(a):
    h, w, _ = a.shape
    k = max(4, min(h, w) // 40)
    corners = np.concatenate([a[:k, :k].reshape(-1, 3), a[:k, -k:].reshape(-1, 3),
                              a[-k:, :k].reshape(-1, 3), a[-k:, -k:].reshape(-1, 3)])
    return np.median(corners, axis=0)


def despeck(alpha):
    """Drop islands far smaller than the main shape (works on a small copy; cheap and plain)."""
    h, w = alpha.shape
    s = max(1, max(h, w) // 256)
    small = alpha[::s, ::s] > 40
    sh, sw = small.shape
    lab = np.zeros((sh, sw), np.int32)
    sizes = [0]
    n = 0
    for y in range(sh):
        for x in range(sw):
            if small[y, x] and not lab[y, x]:
                n += 1
                stack = [(y, x)]
                lab[y, x] = n
                c = 0
                while stack:
                    cy, cx = stack.pop()
                    c += 1
                    for ny, nx in ((cy + 1, cx), (cy - 1, cx), (cy, cx + 1), (cy, cx - 1)):
                        if 0 <= ny < sh and 0 <= nx < sw and small[ny, nx] and not lab[ny, nx]:
                            lab[ny, nx] = n
                            stack.append((ny, nx))
                sizes.append(c)
    if n <= 1:
        return alpha
    big = max(sizes)
    keep = np.array([sz >= big * 0.004 for sz in sizes])
    keep[0] = False
    mask = keep[lab]
    mask = np.repeat(np.repeat(mask, s, axis=0), s, axis=1)[:h, :w]
    if mask.shape != alpha.shape:
        full = np.zeros_like(alpha, bool)
        full[:mask.shape[0], :mask.shape[1]] = mask
        mask = full
    # grow the keep mask a little so soft edges of kept shapes survive
    m = Image.fromarray((mask * 255).astype(np.uint8)).filter(ImageFilter.MaxFilter(2 * s + 3))
    return np.where(np.asarray(m) > 0, alpha, 0).astype(alpha.dtype)


def key(path):
    im = Image.open(path).convert("RGB")
    a = np.asarray(im).astype(np.float32)
    bg = key_color(a)
    d = np.sqrt(((a - bg) ** 2).sum(axis=2))
    # Every object has a thick near-black outline, so its edge is a blend of black and the key colour. A pixel on
    # that blend line (p = t * key) near the background gets alpha 1 - t and the outline's colour; a pixel of the
    # key colour itself is clear; everything else is the object and stays solid.
    is_bg = d < 70
    t = np.clip((a * bg).sum(axis=2) / max(float((bg * bg).sum()), 1.0), 0, 1)
    resid = np.sqrt(((a - t[..., None] * bg) ** 2).sum(axis=2))
    rad = max(2, a.shape[0] // 150)
    near = np.asarray(Image.fromarray((is_bg * 255).astype(np.uint8)).filter(ImageFilter.MaxFilter(2 * rad + 1))) > 0
    on_line = near & (resid < 55) & ~is_bg
    alpha = np.ones(d.shape, np.float32)
    alpha[is_bg] = 0
    alpha[on_line] = np.clip((1 - t[on_line] - 0.06) / 0.86, 0, 1)
    rgb = a.copy()
    rgb[on_line] = (13, 13, 18)
    rgb[is_bg] = (13, 13, 18)
    alpha8 = despeck((alpha * 255).astype(np.uint8))
    out = np.dstack([rgb.astype(np.uint8), alpha8])
    return Image.fromarray(out, "RGBA")


def bbox(im):
    a = np.asarray(im)[..., 3]
    ys, xs = np.where(a > 24)
    if len(xs) == 0:
        raise SystemExit("nothing left after keying: is the background one flat colour?")
    return int(xs.min()), int(ys.min()), int(xs.max()) + 1, int(ys.max()) + 1


def fit_square(im, size):
    im = im.crop(bbox(im))
    w, h = im.size
    inner = int(round(size * (1 - 2 * MARGIN)))
    s = inner / max(w, h)
    im = im.resize((max(1, round(w * s)), max(1, round(h * s))), Image.LANCZOS)
    canvas = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    canvas.alpha_composite(im, ((size - im.width) // 2, (size - im.height) // 2))
    return canvas


def cmd_icon(src, dst, size=512):
    fit_square(key(src), size).save(dst)
    print("ok", dst)


def cmd_pair(src_a, src_b, dst_base, size=512):
    a = key(src_a)
    b = key(src_b)
    a = a.crop(bbox(a))
    b = b.crop(bbox(b))
    # the silly one takes the normal one's height; both stand on the same line, centred on the same middle
    s = a.height / b.height
    b = b.resize((max(1, round(b.width * s)), a.height), Image.LANCZOS)
    w = max(a.width, b.width)
    h = a.height
    inner = int(round(size * (1 - 2 * MARGIN)))
    k = inner / max(w, h)
    out = []
    for im in (a, b):
        im = im.resize((max(1, round(im.width * k)), max(1, round(im.height * k))), Image.LANCZOS)
        canvas = Image.new("RGBA", (size, size), (0, 0, 0, 0))
        top = (size - round(h * k)) // 2
        canvas.alpha_composite(im, ((size - im.width) // 2, top))
        out.append(canvas)
    out[0].save(dst_base + ".png")
    out[1].save(dst_base + "_silly.png")
    print("ok", dst_base + ".png", dst_base + "_silly.png")


def cmd_glyph(src, dst, size=256):
    im = Image.open(src).convert("L")
    a = np.asarray(im).astype(np.float32)
    alpha = np.clip((a - 40) / 150, 0, 1)
    alpha8 = despeck((alpha * 255).astype(np.uint8))
    out = np.dstack([np.full(a.shape, 255, np.uint8)] * 3 + [alpha8])
    fit_square(Image.fromarray(out, "RGBA"), size).save(dst)
    print("ok", dst)


def cmd_banner(src, dst, w=1020, h=250):
    """A page's banner in the index: the picture scaled to the banner's width, its middle band kept at its height."""
    im = Image.open(src).convert("RGB")
    scale = max(w / im.width, h / im.height)
    im = im.resize((round(im.width * scale), round(im.height * scale)), Image.LANCZOS)
    x0 = (im.width - w) // 2
    y0 = (im.height - h) // 2
    im.crop((x0, y0, x0 + w, y0 + h)).save(dst)
    print("banner", dst, w, h)


def cmd_check(path):
    im = Image.open(path).convert("RGBA")
    a = np.asarray(im)
    al = a[..., 3]
    problems = []
    if al[0, 0] or al[0, -1] or al[-1, 0] or al[-1, -1]:
        problems.append("corners are not clear")
    cover = (al > 24).mean()
    if cover < 0.12:
        problems.append("the object is tiny (%.0f%% of the picture)" % (cover * 100))
    edge = (al > 30) & (al < 220)
    if edge.any():
        e = a[edge][:, :3].astype(int)
        mag = ((e[:, 0] > e[:, 1] + 70) & (e[:, 2] > e[:, 1] + 70)).mean()
        grn = ((e[:, 1] > e[:, 0] + 70) & (e[:, 1] > e[:, 2] + 70)).mean()
        if mag > 0.08:
            problems.append("magenta fringe on %.0f%% of the edge" % (mag * 100))
        if grn > 0.08:
            problems.append("green fringe on %.0f%% of the edge" % (grn * 100))
    print("; ".join(problems) if problems else "ok")
    return not problems


if __name__ == "__main__":
    args = sys.argv[1:]
    if args[:1] == ["icon"]:
        cmd_icon(args[1], args[2], int(args[3]) if len(args) > 3 else 512)
    elif args[:1] == ["pair"]:
        cmd_pair(args[1], args[2], args[3], int(args[4]) if len(args) > 4 else 512)
    elif args[:1] == ["glyph"]:
        cmd_glyph(args[1], args[2], int(args[3]) if len(args) > 3 else 256)
    elif args[:1] == ["check"]:
        sys.exit(0 if cmd_check(args[1]) else 1)
    elif args[:1] == ["banner"]:
        cmd_banner(args[1], args[2])
    else:
        print(__doc__)
        sys.exit(2)
