# Skill copy: Puts an animal's look renders on one labelled picture.
# From Roll Up Animals (its animal pipeline began in Unbox An Animal, which took it from Steal a Ride).
# Run: python3 art/animals/mutations/sheet.py <id> [view] [--frames]
# Comments below cite the reference game's own BIBLE.md, CLAUDE.md, docs and build steps; the rules they stand
# for are in this skill's manual/14-models-block.md, 15-models-meshy.md and 16-studs-color-texture.md.
"""Put an animal's renders on one labelled picture, the plain animal first: art/animals/<id>/mutations/sheet_<view>.png
  python3 art/animals/mutations/sheet.py <id> [view] [--frames]      --frames: how the looks that move change"""
import os
import sys

from PIL import Image, ImageDraw, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
args = [a for a in sys.argv[1:] if not a.startswith("--")]
PET, view = args[0], args[1] if len(args) > 1 else "3q"
D = os.path.join(os.path.dirname(HERE), PET, "mutations")
tiles = []
if "--frames" in sys.argv:
    for mu in ("Rainbow", "Galaxy"):
        for k in (1, 3, 5, 7):
            p = os.path.join(D, "render_%s_%s%s.png" % (mu, view, "" if k == 1 else "_f%d" % k))
            if os.path.exists(p):
                tiles.append(("%s, frame %d of 8" % (mu, k), Image.open(p).convert("RGB")))
else:
    for mu in ("Normal", "Golden", "Frozen", "Lava", "Storm", "Rainbow", "Galaxy"):
        p = os.path.join(D, "render_%s_%s.png" % (mu, view))
        if os.path.exists(p):
            tiles.append((mu, Image.open(p).convert("RGB")))
w, h = tiles[0][1].size
cols = 4
rows = (len(tiles) + cols - 1) // cols
sheet = Image.new("RGB", (cols * w, rows * (h + 34)), (24, 24, 30))
dr = ImageDraw.Draw(sheet)
try:
    font = ImageFont.truetype("/System/Library/Fonts/Supplemental/Arial Bold.ttf", 24)
except Exception:
    font = ImageFont.load_default()
for i, (name, im) in enumerate(tiles):
    x, y = (i % cols) * w, (i // cols) * (h + 34)
    dr.text((x + 10, y + 4), name, fill=(255, 255, 255), font=font)
    sheet.paste(im, (x, y + 34))
out = os.path.join(D, "sheet_%s%s.png" % (view, "_frames" if "--frames" in sys.argv else ""))
sheet.save(out)
print(out, sheet.size)
