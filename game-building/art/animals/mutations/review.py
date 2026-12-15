# Skill copy: Puts an animal's six looks on one review picture (front row, back row).
# From Roll Up Animals (its animal pipeline began in Unbox An Animal, which took it from Steal a Ride).
# Run: /usr/bin/python3 art/animals/mutations/review.py <id>
# Comments below cite the reference game's own BIBLE.md, CLAUDE.md, docs and build steps; the rules they stand
# for are in this skill's manual/14-models-block.md, 15-models-meshy.md and 16-studs-color-texture.md.
"""One small picture of an animal to check all six looks by: front row, back row, the plain animal first.
  /usr/bin/python3 art/animals/mutations/review.py <id> [views]     -> art/animals/mutations/review/<id>.png  (then the renders are deleted)"""
import os
import sys

from PIL import Image, ImageDraw, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
PET = sys.argv[1]
VIEWS = sys.argv[2].split(",") if len(sys.argv) > 2 else ["3q", "3qb"]
D = os.path.join(os.path.dirname(HERE), PET, "mutations")
MUS = ("Normal", "Golden", "Frozen", "Lava", "Storm", "Rainbow", "Galaxy")
rows = []
for v in VIEWS:
    rows.append([Image.open(os.path.join(D, "render_%s_%s.png" % (m, v))).convert("RGB") for m in MUS])
w, h = rows[0][0].size
sheet = Image.new("RGB", (len(MUS) * w, len(VIEWS) * h + 18), (24, 24, 30))
dr = ImageDraw.Draw(sheet)
font = ImageFont.truetype("/System/Library/Fonts/Supplemental/Arial Bold.ttf", 14)
for i, m in enumerate(MUS):
    dr.text((i * w + 4, 1), PET if i == 0 else m, fill=(255, 255, 255), font=font)
    for j, r in enumerate(rows):
        sheet.paste(r[i], (i * w, 18 + j * h))
os.makedirs(os.path.join(HERE, "review"), exist_ok=True)
sheet.save(os.path.join(HERE, "review", PET + ".png"))
for v in VIEWS:
    for m in MUS:
        os.remove(os.path.join(D, "render_%s_%s.png" % (m, v)))
print(PET, "review", sheet.size)
