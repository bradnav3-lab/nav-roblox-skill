# Skill copy: Each mutation look's palette grid; the .json files are the authority, the .png files are drawn from them.
# From Roll Up Animals (its animal pipeline began in Unbox An Animal, which took it from Steal a Ride).
# Run: python3 art/animals/mutations/palettes.py
# Comments below cite the reference game's own BIBLE.md, CLAUDE.md, docs and build steps; the rules they stand
# for are in this skill's manual/14-models-block.md, 15-models-meshy.md and 16-studs-color-texture.md.
"""Each mutation look's palette grid (BIBLE.md 9: "a mutation's palette is the start of its repaint"; the reference game's designer,
2026-12-11, on colour by palette grid). Roll Up Animals, build step 10.

One palette a look, art/animals/mutations/palettes/<Mu>_palette.json, is the authority for every colour mutpat.py paints
with: the look's ramps (its dark, middle and light), what a red, green or blue part becomes, the cracks, frost, sparks,
the add-on pieces' colours, the eyelid and rim swatches of a Meshy animal and Galaxy's nebula. mutpat.py reads them as
PAL[<Mu>][i] (a strip's index), so changing a strip's "rgb" and building again recolours that look on every animal.
Rainbow's bands are the hue wheel itself (mutpat.look_rainbow), so its palette holds only its white sheen and blush.

The picture beside each (<Mu>_palette.png) is drawn in the layout of art/animals/palette.py, the animals' own palette
grid: 256 pixels, 8 strips a row of 32 pixels, every strip inset 4 pixels, so it can be opened beside an animal's
palette or in the add-on. Its colours are the look's own, as mutpat.py paints them (no gamma: they are written as they
are to the look's pictures).

  python3 art/animals/mutations/palettes.py            writes every <Mu>_palette.png from its .json
"""
import json
import os
import struct
import zlib

HERE = os.path.dirname(os.path.abspath(__file__))
DIR = os.path.join(HERE, "palettes")
LOOKS = ("Golden", "Frozen", "Lava", "Storm", "Rainbow", "Galaxy")
SIZE, CELL, COLS, INSET = 256, 32, 8, 4


def load(mu):
    return json.load(open(os.path.join(DIR, mu + "_palette.json")))


def strips(mu, group=None):
    """The look's strips in order (a group: only those, e.g. "swatch" or "nebula")."""
    return [s for s in load(mu)["strips"] if group is None or s.get("group") == group]


def colors(mu, group=None):
    return [tuple(s["rgb"]) for s in strips(mu, group)]


def _png(path, rows):
    raw = b"".join(b"\x00" + bytes(r) for r in rows)

    def chunk(t, d):
        return struct.pack(">I", len(d)) + t + d + struct.pack(">I", zlib.crc32(t + d) & 0xFFFFFFFF)
    with open(path, "wb") as f:
        f.write(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", SIZE, SIZE, 8, 2, 0, 0, 0))
                + chunk(b"IDAT", zlib.compress(raw, 9)) + chunk(b"IEND", b""))


def draw(mu):
    st = strips(mu)
    assert len(st) <= (SIZE // CELL) * COLS, mu + ": too many strips for one palette"
    px = [[24, 24, 30] * SIZE for _ in range(SIZE)]
    for i, s in enumerate(st):
        x0, y0 = (i % COLS) * CELL, (i // COLS) * CELL
        c = [int(round(max(0.0, min(1.0, v)) * 255)) for v in s["rgb"]]
        for y in range(y0 + INSET, y0 + CELL - INSET):
            for x in range(x0 + INSET, x0 + CELL - INSET):
                px[y][3 * x:3 * x + 3] = c
        s["rect_px"] = [x0, y0, x0 + CELL, y0 + CELL]
        s["index"] = i
        s["hex"] = "#%02X%02X%02X" % tuple(c)
    _png(os.path.join(DIR, mu + "_palette.png"), px)
    d = load(mu)
    d["strips"] = st
    json.dump(d, open(os.path.join(DIR, mu + "_palette.json"), "w"), indent=1)


if __name__ == "__main__":
    for mu in LOOKS:
        draw(mu)
        print(mu, len(strips(mu)), "strips")
