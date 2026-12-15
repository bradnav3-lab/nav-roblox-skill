"""Contact sheets of the interface's pictures, to look at every picture at once and to show your user.
From Roll Up Animals. How to run, from the project root (Python 3 with Pillow; the font is art/store/Montserrat-Black.ttf):

  python3 tools/contact_sheet.py   -> docs/shots/pictures/contact_glyphs.png, contact_icons.png, contact_items.png,
                                      contact_portraits.png, contact_silly.png, contact_badges.png, contact_mutations.png
                                      (whatever exists), each on the game's warm grey (#66615D), names under each"""
import os

from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
OUT = os.path.join(ROOT, "art", "gui", "out")
DST = os.path.join(ROOT, "docs", "shots", "pictures")
FONT = os.path.join(ROOT, "art", "store", "Montserrat-Black.ttf")


def sheet(items, out, cell=150, cols=10, dark=False):
    if not items:
        return
    rows = (len(items) + cols - 1) // cols
    s = Image.new("RGB", (cols * cell, rows * (cell + 22)), (102, 97, 93))
    d = ImageDraw.Draw(s)
    f = ImageFont.truetype(FONT, 12)
    for i, (name, path) in enumerate(items):
        x, y = (i % cols) * cell, (i // cols) * (cell + 22)
        if dark:
            d.ellipse((x + 20, y + 20, x + cell - 20, y + cell - 20), fill=(18, 18, 21))
        im = Image.open(path).convert("RGBA")
        k = (cell - 50) if dark else (cell - 10)
        im.thumbnail((k, k), Image.LANCZOS)
        s.paste(im, (x + (cell - im.width) // 2, y + (cell - im.height) // 2), im)
        d.text((x + cell // 2, y + cell + 10), name, font=f, fill=(255, 255, 255), anchor="mm")
    s.save(out)
    print(os.path.relpath(out, ROOT), len(items))


def files(sub, pick=lambda n: True):
    d = os.path.join(OUT, sub)
    if not os.path.isdir(d):
        return []
    return [(f[:-4], os.path.join(d, f)) for f in sorted(os.listdir(d)) if f.endswith(".png") and pick(f[:-4])]


def main():
    os.makedirs(DST, exist_ok=True)
    sheet(files("glyphs"), os.path.join(DST, "contact_glyphs.png"), cols=3, dark=True)
    sheet(files("icons", lambda n: not n.startswith(("wheel_", "ball_", "badge_"))), os.path.join(DST, "contact_icons.png"))
    sheet(files("icons", lambda n: n.startswith(("wheel_", "ball_"))), os.path.join(DST, "contact_items.png"), cols=11)
    sheet(files("animals", lambda n: not n.endswith("_silly")), os.path.join(DST, "contact_portraits.png"))
    sheet(files("animals", lambda n: n.endswith("_silly")), os.path.join(DST, "contact_silly.png"))
    sheet(files("badges", lambda n: n != "sheet"), os.path.join(DST, "contact_badges.png"), cols=6)
    sheet(files("animals_mut"), os.path.join(DST, "contact_mutations.png"), cell=120, cols=12)


if __name__ == "__main__":
    main()
