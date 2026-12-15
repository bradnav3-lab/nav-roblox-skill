"""Cut Codex's two sheets of an animal's six mutation looks into twelve clean transparent portraits.
From Roll Up Animals (from Unbox An Animal). Run from art/gui/ (tools/codex_mutation_portraits.py runs it after each
job; Codex may run it too). Needs process.py beside it, numpy and Pillow.

  python3 tools/process_mut.py raw/animals_mut/<id>.png raw/animals_mut/<id>_silly.png <id>

A sheet is the animal six times on one flat key color, 3 x 2: golden frozen lava / storm rainbow galaxy. Writes
out/animals_mut/<id>_<look>.png and <id>_<look>_silly.png (512, the silly one lined up on the normal one) and
review/mut/<id>.png (all twelve), and prints ok or what is wrong. Only the key color that touches the sheet's edge,
or a hole of it, is taken out: a green band on a rainbow stays.
"""
import os
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from process import MARGIN, bbox, cmd_check, key_color  # noqa: E402

LOOKS = ("golden", "frozen", "lava", "storm", "rainbow", "galaxy")
SIZE = 512
# boxes of the Rainbow's place (parts of it: left, top, right, bottom) that are the animal whatever their color
KEEP = {}  # e.g. {"wolf": [(0.625, 0.36, 0.72, 0.465)]}: a crystal painted in exactly the key colour, kept by hand
HERE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def flood(open_, seeds):
    """Everything in open_ reachable from seeds (both bool), by growing with MaxFilter until it stops."""
    cur = np.asarray(seeds & open_)
    while True:
        im = Image.fromarray((cur * 255).astype(np.uint8)).filter(ImageFilter.MaxFilter(3))
        nxt = (np.asarray(im) > 0) & open_
        if (nxt == cur).all():
            return cur
        cur = nxt


def body_mask(aid, a, is_bg):
    """Where the Rainbow in its place is the animal itself, a little shrunk: no green of its own is ever taken for a
    hole there. From the guide sheet (refs/animals_mut/<id>/guide.png), slid to where Codex really put that copy (it may
    move a row a little). None without a guide, or when the two do not fit on each other."""
    p = os.path.join(HERE, "refs", "animals_mut", aid, "guide.png")
    if not os.path.exists(p):
        return None
    h, w = is_bg.shape
    g = np.asarray(Image.open(p).convert("RGB").resize((w, h), Image.LANCZOS)).astype(np.float32)
    solid = np.sqrt(((g - np.array([0, 255, 0], np.float32)) ** 2).sum(axis=2)) > 90
    y0, y1, x0, x1 = h // 2, h, w // 3, w * 2 // 3
    s = 4
    m = solid[y0:y1, x0:x1][::s, ::s]
    here = ~is_bg[y0:y1, x0:x1][::s, ::s]
    n = max(1, int(m.sum()))
    best = (-1, 0, 0)
    for dy in range(-30, 31):
        for dx in range(-30, 31):
            sh = np.roll(np.roll(m, dy, axis=0), dx, axis=1)
            k = int((sh & here).sum())
            if k > best[0]:
                best = (k, dy, dx)
    if best[0] / n < 0.93:
        return None
    cell = np.roll(np.roll(solid[y0:y1, x0:x1], best[1] * s, axis=0), best[2] * s, axis=1)
    cell = np.asarray(Image.fromarray((cell * 255).astype(np.uint8)).filter(ImageFilter.MinFilter(17))) > 0
    out = np.zeros_like(is_bg)
    out[y0:y1, x0:x1] = cell
    for fx0, fy0, fx1, fy1 in KEEP.get(aid, []):  # a crystal painted in exactly the key color, found by eye
        ch, cw = y1 - y0, x1 - x0
        out[y0 + int(fy0 * ch):y0 + int(fy1 * ch), x0 + int(fx0 * cw):x0 + int(fx1 * cw)] = True
    return out


def background(a, bg, body=None):
    d = np.sqrt(((a - bg) ** 2).sum(axis=2))
    cand = d < 90
    h, w = cand.shape
    s = 2
    small = cand[::s, ::s]
    seeds = np.zeros_like(small)
    seeds[0, :] = seeds[-1, :] = seeds[:, 0] = seeds[:, -1] = True
    reach = flood(small, seeds)
    # holes: the exact key color where the edge cannot reach (between legs, inside a ring). In the Rainbow's place only
    # what is truly flat key color: a green facet of a crystal is 35 to 65 from it, and must stay.
    yy, xx = np.mgrid[0:h, 0:w]
    rainbow = (yy >= h // 2) & (xx >= w // 3) & (xx < w * 2 // 3)
    dmax = np.asarray(Image.fromarray(np.clip(d, 0, 255).astype(np.uint8)).filter(ImageFilter.MaxFilter(3)))
    near_key = np.where(rainbow, dmax < 20, d < 60)
    if body is not None:
        near_key = near_key & ~body
        cand = cand & (~body | (d < 45))  # inside the body only what is truly the background, and joined to the edge
        small = cand[::s, ::s]
    strict = near_key[::s, ::s] & ~reach
    strict = np.asarray(Image.fromarray((strict * 255).astype(np.uint8)).filter(ImageFilter.MinFilter(3))) > 0
    # a hole goes on as far as the key color itself does (a narrow gap between two tails), never into a green facet
    strict = flood((d < np.where(rainbow, 30, 60))[::s, ::s] & small, strict)
    reach = reach & small
    rim = np.asarray(Image.fromarray((strict * 255).astype(np.uint8)).filter(ImageFilter.MaxFilter(7))) > 0
    reach = reach | (rim & small)
    full = np.repeat(np.repeat(reach, s, axis=0), s, axis=1)[:h, :w]
    if full.shape != cand.shape:
        f = np.zeros_like(cand)
        f[: full.shape[0], : full.shape[1]] = full
        full = f
    full = full | near_key
    return (np.asarray(Image.fromarray((full * 255).astype(np.uint8)).filter(ImageFilter.MaxFilter(3))) > 0) & cand


def key_sheet(path, aid):
    a = np.asarray(Image.open(path).convert("RGB")).astype(np.float32)
    bg = key_color(a)
    is_bg = background(a, bg)
    body = body_mask(aid, a, is_bg)
    if body is not None:
        is_bg = background(a, bg, body)
    t = np.clip((a * bg).sum(axis=2) / max(float((bg * bg).sum()), 1.0), 0, 1)
    resid = np.sqrt(((a - t[..., None] * bg) ** 2).sum(axis=2))
    near = np.asarray(Image.fromarray((is_bg * 255).astype(np.uint8)).filter(ImageFilter.MaxFilter(13))) > 0
    on_line = near & (resid < 60) & ~is_bg
    if body is not None:
        on_line &= ~body
    alpha = np.ones(is_bg.shape, np.float32)
    alpha[is_bg] = 0
    alpha[on_line] = np.clip((1 - t[on_line] - 0.06) / 0.86, 0, 1)
    rgb = a.copy()
    rgb[on_line | is_bg] = (13, 13, 18)
    # the last slivers of pure key color between two lines of a Rainbow are painted as line
    h, w = is_bg.shape
    cell = np.zeros_like(is_bg)
    cell[h // 2:, w // 3:w * 2 // 3] = True
    d = np.sqrt(((a - bg) ** 2).sum(axis=2))
    sliver = cell & (d < 26) & ~is_bg
    if body is not None:
        sliver &= ~body
    rgb[sliver] = (13, 13, 18)
    # whatever green is left in the ring of pixels beside the background is spill
    edge = near & ~is_bg
    if body is not None:
        edge &= ~body
    g_over = np.clip(rgb[..., 1] - np.maximum(rgb[..., 0], rgb[..., 2]), 0, None)
    tight = np.asarray(Image.fromarray((is_bg * 255).astype(np.uint8)).filter(ImageFilter.MaxFilter(7))) > 0
    rgb[..., 1] = np.where(edge & tight, rgb[..., 1] - g_over, rgb[..., 1])
    return rgb.astype(np.uint8), (alpha * 255).astype(np.uint8)


def pieces(alpha):
    """Connected shapes of the sheet, on a copy 1/4 the size: (area, x0, y0, x1, y1, mask label)."""
    s = 4
    small = alpha[::s, ::s] > 60
    h, w = small.shape
    lab = np.zeros((h, w), np.int32)
    out = []
    for y in range(h):
        for x in range(w):
            if small[y, x] and not lab[y, x]:
                n = len(out) + 1
                lab[y, x] = n
                st = [(y, x)]
                c, x0, x1, y0, y1, sx, sy = 0, x, x, y, y, 0, 0
                while st:
                    cy, cx = st.pop()
                    c += 1
                    sx += cx
                    sy += cy
                    x0, x1, y0, y1 = min(x0, cx), max(x1, cx), min(y0, cy), max(y1, cy)
                    for ny in (cy - 1, cy, cy + 1):
                        for nx in (cx - 1, cx, cx + 1):
                            if 0 <= ny < h and 0 <= nx < w and small[ny, nx] and not lab[ny, nx]:
                                lab[ny, nx] = n
                                st.append((ny, nx))
                out.append((c, sx / c / w, sy / c / h, (x1 - x0) / w, (y1 - y0) / h))
    return lab, out, s


def cells(path, problems, tag, aid):
    rgb, alpha = key_sheet(path, aid)
    h, w = alpha.shape
    lab, ps, s = pieces(alpha)
    if not ps:
        problems.append(tag + ": the sheet is empty")
        return None
    big = max(p[0] for p in ps)
    owner = np.zeros(len(ps) + 1, np.int32) - 1
    for i, (c, cx, cy, pw, ph) in enumerate(ps):
        if c < big * 0.003:
            continue
        if pw > 0.42 or ph > 0.62:
            problems.append(tag + ": two copies touch, or one is far bigger than its place")
            return None
        owner[i + 1] = min(2, int(cx * 3)) + 3 * min(1, int(cy * 2))
    out = []
    for k in range(6):
        m = (owner[lab] == k).astype(np.uint8) * 255
        if not m.any():
            problems.append("%s: nothing in the %s place" % (tag, LOOKS[k]))
            return None
        m = np.asarray(Image.fromarray(m).filter(ImageFilter.MaxFilter(5)).resize((w, h), Image.NEAREST)) > 0
        other = (owner[lab] >= 0) & (owner[lab] != k)
        other = np.asarray(Image.fromarray(other.astype(np.uint8) * 255).resize((w, h), Image.NEAREST)) > 0
        al = np.where(m & ~other, alpha, 0).astype(np.uint8)
        im = Image.fromarray(np.dstack([rgb, al]))
        b = bbox(im)
        if b[0] <= 1 or b[1] <= 1 or b[2] >= w - 1 or b[3] >= h - 1:
            problems.append("%s: %s is cut off by the edge" % (tag, LOOKS[k]))
        im = im.crop(b)
        if (np.asarray(im)[..., 3] > 24).mean() < 0.15:
            problems.append("%s: %s is mostly empty" % (tag, LOOKS[k]))
        out.append(im)
    return out


def main(src_a, src_b, aid):
    problems = []
    A = cells(src_a, problems, "normal", aid)
    B = cells(src_b, problems, "silly", aid)
    if A and B:
        od = os.path.join(HERE, "out", "animals_mut")
        os.makedirs(od, exist_ok=True)
        os.makedirs(os.path.join(HERE, "review", "mut"), exist_ok=True)
        t = 256
        sheet = Image.new("RGB", (6 * t, 2 * t), (118, 150, 178))
        for k, look in enumerate(LOOKS):
            a, b = A[k], B[k]
            if abs(a.height / b.height - 1) > 0.12 or abs((a.width / a.height) / (b.width / b.height) - 1) > 0.15:
                problems.append("%s: the silly one is not the same shape as the normal one" % look)
            b = b.resize((max(1, round(b.width * a.height / b.height)), a.height), Image.LANCZOS)
            w, h = max(a.width, b.width), a.height
            f = int(round(SIZE * (1 - 2 * MARGIN))) / max(w, h)
            for j, im in enumerate((a, b)):
                im = im.resize((max(1, round(im.width * f)), max(1, round(im.height * f))), Image.LANCZOS)
                canvas = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
                canvas.alpha_composite(im, ((SIZE - im.width) // 2, (SIZE - round(h * f)) // 2))
                p = os.path.join(od, "%s_%s%s.png" % (aid, look, "_silly" if j else ""))
                canvas.save(p)
                sm = canvas.resize((t, t), Image.LANCZOS)
                sheet.paste(sm, (k * t, j * t), sm)
        ImageDraw.Draw(sheet).text((4, 4), aid, fill=(0, 0, 0))
        sheet.save(os.path.join(HERE, "review", "mut", aid + ".png"))
        bad = [look for k, look in enumerate(LOOKS)
               if not cmd_check(os.path.join(od, "%s_%s.png" % (aid, look)))]
        if bad:
            problems.append("see the lines above: " + ", ".join(bad))
    print("; ".join(problems) if problems else "ok " + aid)
    return not problems


if __name__ == "__main__":
    if len(sys.argv) != 4:
        print(__doc__)
        sys.exit(2)
    sys.exit(0 if main(*sys.argv[1:]) else 1)
