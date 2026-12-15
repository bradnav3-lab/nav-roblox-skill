"""The badges' pictures, as files only. No badge is created here: badges are public, so the list waits for your
user's yes, and the badge ids in src/shared/BadgeIds.luau stay 0 until then.

From Roll Up Animals. How to run, from the project root (Python 3 with Pillow):

  python3 tools/badge_art.py        -> art/gui/out/badges/<BadgeId>.png (512 x 512) and art/gui/out/badges/sheet.png

Each is one of Codex's pictures (art/gui/out/icons/badge_*.png, or an animal's portrait) on a round plate in a
colour family, drawn here. Roblox shows a badge as a circle, so everything stays inside the round. A number
(Rebirth 1, 3, 6 and 12) is set here in Montserrat Black (art/store/Montserrat-Black.ttf), never drawn by Codex.
A badge whose picture is not drawn yet is skipped and named. badges() below is Roll Up Animals' list, kept as the
example: write your own game's list there (it reads config/animals.json for the alphas' species names).
"""
import json
import os

from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
OUT = os.path.join(ROOT, "art", "gui", "out")
DST = os.path.join(OUT, "badges")
FONT = os.path.join(ROOT, "art", "store", "Montserrat-Black.ttf")
S = 512

# plate colours: (top, bottom, rim) from docs/UI.md's families
SUN = ("#FFE45C", "#FFB300", "#B86A00")
HOT = ("#FF6B5C", "#E0201A", "#8A0F0B")
GOLD = ("#FFF07A", "#F5B800", "#9A6A00")
PINK = ("#FF8FC8", "#F21F6E", "#8E0B3E")
TEAL = ("#7CF5E4", "#14B8A6", "#0B5E57")
VIOLET = ("#C99BFF", "#7B3BFF", "#3E1590")
EMBER = ("#FFB26B", "#FF3A1C", "#A81F08")

# EXAMPLE from Roll Up Animals: the eight zones' alphas, each a badge with its own portrait
ALPHAS = ["big_cluck", "big_stomp", "big_thump", "big_tusk", "big_pinch", "big_chomp", "big_huff", "big_rumble"]


def badges():
    sp = {v["id"]: k for k, v in json.load(open(os.path.join(ROOT, "config", "animals.json")))["animals"].items()}
    out = [("FirstPop", "icons/badge_first_pop", SUN, None)]
    out += [(sp[a], "animals/" + a, HOT, None) for a in ALPHAS if a in sp]
    out += [("FirstLegendary", "icons/badge_legendary", GOLD, None), ("FirstMythic", "icons/badge_mythic", PINK, None),
            ("FirstAncient", "icons/badge_ancient", TEAL, None), ("Sunroller", "icons/badge_sunroller", SUN, None)]
    out += [("Rebirth%d" % n, "icons/badge_rebirth", VIOLET, str(n)) for n in (1, 3, 6, 12)]
    out += [("OG", "icons/badge_og", EMBER, None)]
    return out


def hexrgb(h):
    return tuple(int(h[i:i + 2], 16) for i in (1, 3, 5))


def plate(top, bot, rim):
    im = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.ellipse((6, 6, S - 6, S - 6), fill=(13, 13, 18, 255))
    d.ellipse((22, 22, S - 22, S - 22), fill=hexrgb(rim) + (255,))
    t, b = hexrgb(top), hexrgb(bot)
    grad = Image.new("RGBA", (S, S))
    for y in range(S):
        f = y / S
        grad.paste(tuple(round(t[k] + (b[k] - t[k]) * f) for k in range(3)) + (255,), (0, y, S, y + 1))
    mask = Image.new("L", (S, S), 0)
    ImageDraw.Draw(mask).ellipse((40, 34, S - 40, S - 46), fill=255)
    im.paste(grad, (0, 0), mask)
    shine = Image.new("L", (S, S), 0)
    ImageDraw.Draw(shine).ellipse((96, 58, S - 150, 150), fill=70)
    im.paste((255, 255, 255, 255), (0, 0), shine)
    return im


def number(im, text):
    d = ImageDraw.Draw(im)
    f = ImageFont.truetype(FONT, 150)
    w = d.textbbox((0, 0), text, font=f)
    x, y = (S - (w[2] - w[0])) // 2 - w[0], S - 210 - w[1]
    d.text((x, y), text, font=f, fill=(255, 255, 255, 255), stroke_width=14, stroke_fill=(13, 13, 18, 255))


def main():
    os.makedirs(DST, exist_ok=True)
    made, missing = [], []
    for bid, pic, fam, num in badges():
        src = os.path.join(OUT, pic + ".png")
        if not os.path.exists(src):
            missing.append(bid)
            continue
        im = plate(*fam)
        art = Image.open(src).convert("RGBA")
        art = art.crop(art.getbbox())
        box = 300 if num else 340
        f = box / max(art.size)
        art = art.resize((round(art.width * f), round(art.height * f)), Image.LANCZOS)
        y = (S - art.height) // 2 - (40 if num else 6)
        im.alpha_composite(art, ((S - art.width) // 2, y))
        if num:
            number(im, num)
        im.save(os.path.join(DST, bid + ".png"))
        made.append(bid)
    if made:
        cols = 6
        rows = (len(made) + cols - 1) // cols
        sheet = Image.new("RGB", (cols * 180, rows * 180), (40, 40, 46))
        for i, bid in enumerate(made):
            t = Image.open(os.path.join(DST, bid + ".png")).resize((170, 170), Image.LANCZOS)
            sheet.paste(t, ((i % cols) * 180 + 5, (i // cols) * 180 + 5), t)
        sheet.save(os.path.join(DST, "sheet.png"))
    print("badges made (%d): %s" % (len(made), ", ".join(made)))
    if missing:
        print("waiting on pictures (%d): %s" % (len(missing), ", ".join(missing)))


if __name__ == "__main__":
    main()
