"""Draw the interface's five shared textures: white (and, on the stud, black) on clear, so one image works on every
colour family. The only 2D images in the game that Codex does not make (the reference game's designer chose
script-drawn textures so every surface matches exactly).

From Roll Up Animals (copied unchanged from Unbox An Animal). How to run, from the project root (needs Python 3 with
numpy and Pillow):

  python3 tools/gen_ui_textures.py      -> art/gui/out/textures/{stud_tile,shine,glow,halftone,sunburst}.png

stud_tile  128 px, tiles seamlessly: a 2 x 2 checker of studs, one popped out, the next pressed in (the designer:
           "inverted exverted one by one instead of all popped out"), soft. Laid over a fill with ScaleType = Tile.
shine      256 px: one soft white bar tilted 20 degrees. Tinted and faded per use.
glow       128 px, 9-slice (corners 48 px): a soft white rounded halo, half strength 20 px in from the edge.
halftone   256 px: white dots that grow toward the bottom-right corner and fade to nothing before the middle.
sunburst   512 px: twelve soft white rays fading toward the rim.

Then `python3 tools/ui_art_pack.py upload` sends them as Decals (tex_<name>.png) with the rest.
"""
import math
import os

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DST = os.path.join(ROOT, "art", "gui", "out", "textures")
SS = 4  # supersampling


def save(arr_rgba, name, size):
    im = Image.fromarray(arr_rgba, "RGBA").resize((size, size), Image.LANCZOS)
    im.save(os.path.join(DST, name + ".png"))
    print(name, im.size)


def stud_tile(size=128):
    """The reference video's own tile (refs/ui_style/v1_recipe_stud_tile.jpg): a 2 x 2 checker of square studs, one
    popped out (a light face, a soft shadow along its left and bottom edges), the next pressed in (a darker face,
    the shadow along its top and right edges), everything soft."""
    n = size * SS
    cell = n // 2
    stud = int(cell * 0.52)
    t = max(2, int(stud * 0.15))     # shadow thickness
    r = int(stud * 0.16)
    white = Image.new("L", (n, n), 0)
    black = Image.new("L", (n, n), 0)
    dw, db = ImageDraw.Draw(white), ImageDraw.Draw(black)
    for j in range(2):
        for i in range(2):
            x0 = i * cell + (cell - stud) // 2
            y0 = j * cell + (cell - stud) // 2
            x1, y1 = x0 + stud, y0 + stud
            dw.rounded_rectangle([x0, y0, x1, y1], r, fill=46)                  # the light square under both kinds
            if (i + j) % 2 == 0:
                # popped out: an L of shadow on the left and bottom edges
                db.rounded_rectangle([x0, y0, x0 + t, y1], t // 2, fill=96)
                db.rounded_rectangle([x0, y1 - t, x1, y1], t // 2, fill=96)
            else:
                # pressed in: a darker face, the shadow on the top and right edges
                db.rounded_rectangle([x0 + t, y0, x1, y1 - t], r, fill=40)
                db.rounded_rectangle([x0 + t, y0, x1, y0 + t], t // 2, fill=100)
                db.rounded_rectangle([x1 - t, y0, x1, y1 - t], t // 2, fill=100)
    blur = n * 0.011
    wa = np.asarray(white.filter(ImageFilter.GaussianBlur(blur))).astype(np.float32) / 255
    ba = np.asarray(black.filter(ImageFilter.GaussianBlur(blur))).astype(np.float32) / 255
    alpha = ba + wa * (1 - ba)
    lum = np.where(alpha > 1e-4, wa * (1 - ba) / np.maximum(alpha, 1e-4), 0)
    rgb = (np.clip(lum, 0, 1) * 255).astype(np.uint8)
    save(np.dstack([rgb, rgb, rgb, (np.clip(alpha, 0, 1) * 255).astype(np.uint8)]), "stud_tile", size)


def shine(size=256):
    n = size * SS
    im = Image.new("L", (n, n), 0)
    d = ImageDraw.Draw(im)
    k = math.tan(math.radians(20))
    w = n * 0.34
    x0 = n * 0.33
    d.polygon([(x0 + k * n * 0.5, 0), (x0 + w + k * n * 0.5, 0), (x0 + w - k * n * 0.5, n), (x0 - k * n * 0.5, n)], fill=255)
    im = im.filter(ImageFilter.GaussianBlur(n * 0.035))
    a = np.asarray(im)
    w3 = np.full(a.shape, 255, np.uint8)
    save(np.dstack([w3, w3, w3, a]), "shine", size)


def glow(size=128):
    n = size * SS
    im = Image.new("L", (n, n), 0)
    d = ImageDraw.Draw(im)
    m = int(n * 0.156)
    d.rounded_rectangle([m, m, n - m, n - m], int(n * 0.10), fill=255)
    im = im.filter(ImageFilter.GaussianBlur(n * 0.07))
    a = np.asarray(im)
    w3 = np.full(a.shape, 255, np.uint8)
    save(np.dstack([w3, w3, w3, a]), "glow", size)


def halftone(size=256):
    n = size * SS
    im = Image.new("L", (n, n), 0)
    d = ImageDraw.Draw(im)
    step = n / 16
    row = 0
    y = step / 2
    while y < n:
        x = step / 2 + (step / 2 if row % 2 else 0)
        while x < n:
            # 0 at the top-left half, 1 at the bottom-right corner
            g = (x / n + y / n) - 1.0
            if g > 0:
                rad = step * 0.46 * min(1.0, g * 1.5) ** 0.8
                if rad > step * 0.04:
                    d.ellipse([x - rad, y - rad, x + rad, y + rad], fill=255)
            x += step
        y += step * 0.866
        row += 1
    a = np.asarray(im)
    w3 = np.full(a.shape, 255, np.uint8)
    save(np.dstack([w3, w3, w3, a]), "halftone", size)


def sunburst(size=512, rays=12):
    n = size * 2
    yy, xx = np.mgrid[0:n, 0:n].astype(np.float32)
    cx = cy = (n - 1) / 2
    ang = np.arctan2(yy - cy, xx - cx)
    rad = np.sqrt((xx - cx) ** 2 + (yy - cy) ** 2) / (n / 2)
    wave = np.cos(ang * rays)
    # soft-edged rays: full inside a ray, clear between, a thin soft edge
    edge = 0.06 / np.maximum(rad, 0.05)
    ray = np.clip((wave) / np.maximum(edge * rays * 0.5, 1e-3) * 0.5 + 0.5, 0, 1)
    fade = np.clip(1 - rad, 0, 1) ** 0.9 * np.clip(rad / 0.08, 0, 1)
    a = (ray * fade * 255).astype(np.uint8)
    w3 = np.full(a.shape, 255, np.uint8)
    save(np.dstack([w3, w3, w3, a]), "sunburst", size)


if __name__ == "__main__":
    os.makedirs(DST, exist_ok=True)
    stud_tile()
    shine()
    glow()
    halftone()
    sunburst()
