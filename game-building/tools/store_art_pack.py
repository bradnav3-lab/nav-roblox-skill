"""Turn Codex's raw store art (art/store/raw) into files ready for your user to look at. FILES ONLY: nothing is
uploaded or switched on (your user's call, every time).

From Roll Up Animals (cut down from Unbox An Animal's packer). How to run, from the project root (Python 3 with
Pillow; on a Mac whose Homebrew python3 has no Pillow, use /usr/bin/python3):

  python3 tools/store_art_pack.py

- art/store/thumbnails/<id>.jpg         1920 x 1080, cropped to 16:9 (Roblox stretches anything else), no words
- art/store/thumbnails/<id>__words.jpg  the same with its name and one true number, so words-against-none is a fair test
- art/store/icons/icon.png              512 x 512
- art/store/sheet_dark.png, sheet_light.png  every thumbnail at the size a Home card is really seen (about 200 px wide)

Words are set here in Montserrat Black (art/store/Montserrat-Black.ttf), never by Codex. Every number is read from
config/economy.json, never typed in. WORDS below is Roll Up Animals' (its keys must match the ids in
tools/codex_thumbnails.py); write your own, each number computed from your config. The name on a picture is the
working title until your user names the game.
"""
import json
import os

from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
STORE = os.path.join(ROOT, "art", "store")
RAW = os.path.join(STORE, "raw")
THUMBS = os.path.join(STORE, "thumbnails")
ICONS = os.path.join(STORE, "icons")
FONT = os.path.join(STORE, "Montserrat-Black.ttf")
E = json.load(open(os.path.join(ROOT, "config", "economy.json")))


def short(n):
    for v, s in ((1e12, "T"), (1e9, "B"), (1e6, "M"), (1e3, "K")):
        if n >= v:
            x = n / v
            return ("%d" % x if x == int(x) else "%.1f" % x) + s
    return "%d" % n


def golden_one_in():
    m = next(m for m in E["mutations"] if m["id"] == "Golden")
    return "1 IN %d" % round(1 / m["chance"])


# EXAMPLE from Roll Up Animals. id -> (corner tl / tr, widest share of the picture, [(words, colour)]).
# Colours: "white", "green" or "rainbow" (one smooth left-to-right gradient, never stripes).
WORDS = {
    "t1_cluck_chase": ("tr", 0.46, [("ROLL UP ANIMALS", "white"), ("ALPHA EVERY %d MIN" % (E["alphas"]["every_s"] // 60), "rainbow")]),
    "t2_bigger_ball": ("tl", 0.46, [("BIGGER & BIGGER", "white"), ("%d BALL SIZES" % len(E["ball"]["sizes"]), "rainbow")]),
    "t3_golden_pop": ("tl", 0.42, [("GOLDEN COW", "white"), (golden_one_in(), "rainbow")]),
    "t4_wheel_train": ("tr", 0.42, [("TRAIN & ROLL", "white"), ("+%s A LAP" % short(E["wheels"]["list"][-1]["rp"]), "green")]),
    "t5_rare_stampede": ("tl", 0.46, [("AURORA FOX", "white"), ("STAMPEDE x%d CASH" % E["stampede"]["pay_mult"], "rainbow")]),
}
RAINBOW = [(255, 70, 70), (255, 160, 40), (255, 230, 60), (90, 230, 90), (60, 190, 255), (170, 100, 255)]


def fill_rainbow(size):
    w, h = size
    g = Image.new("RGB", (w, h))
    d = ImageDraw.Draw(g)
    for x in range(w):
        f = x / max(1, w - 1) * (len(RAINBOW) - 1)
        i = min(int(f), len(RAINBOW) - 2)
        t = f - i
        c = tuple(round(RAINBOW[i][k] + (RAINBOW[i + 1][k] - RAINBOW[i][k]) * t) for k in range(3))
        d.line([(x, 0), (x, h)], fill=c)
    return g


def words(im, corner, share, lines):
    W, H = im.size
    d = ImageDraw.Draw(im)
    y = 70
    for text, col in lines:
        size = 140
        while True:
            f = ImageFont.truetype(FONT, size)
            b = d.textbbox((0, 0), text, font=f, stroke_width=max(6, size // 9))
            if b[2] - b[0] <= W * share or size <= 30:
                break
            size -= 4
        sw = max(6, size // 9)
        tw, th = b[2] - b[0], b[3] - b[1]
        x = 60 if corner == "tl" else W - 60 - tw
        mask = Image.new("L", im.size, 0)
        ImageDraw.Draw(mask).text((x - b[0], y - b[1]), text, font=f, fill=255)
        d.text((x - b[0], y - b[1]), text, font=f, fill=(13, 13, 18), stroke_width=sw, stroke_fill=(13, 13, 18))
        if col == "rainbow":
            im.paste(fill_rainbow(im.size), (0, 0), mask)
        else:
            im.paste({"white": (255, 255, 255), "green": (88, 240, 96)}[col], (0, 0), mask)
        y += th + 24
    return im


def crop169(im):
    w, h = im.size
    th = round(w * 9 / 16)
    top = max(0, round((h - th) * 70 / 160))
    return im.crop((0, top, w, top + th)).resize((1920, 1080), Image.LANCZOS)


def sheet(paths, bg, out):
    cell_w, cell_h = 220, 124
    s = Image.new("RGB", (len(paths) * (cell_w + 20) + 20, cell_h + 40), bg)
    for i, p in enumerate(paths):
        t = Image.open(p).convert("RGB").resize((cell_w, cell_h), Image.LANCZOS)
        s.paste(t, (20 + i * (cell_w + 20), 20))
    s.save(out)


def main():
    os.makedirs(THUMBS, exist_ok=True)
    os.makedirs(ICONS, exist_ok=True)
    made = []
    for tid, (corner, share, lines) in WORDS.items():
        p = os.path.join(RAW, tid + ".png")
        if not os.path.exists(p):
            print("not drawn yet:", tid)
            continue
        im = crop169(Image.open(p).convert("RGB"))
        im.save(os.path.join(THUMBS, tid + ".jpg"), quality=90)
        words(im.copy(), corner, share, lines).save(os.path.join(THUMBS, tid + "__words.jpg"), quality=90)
        made.append(tid)
    p = os.path.join(RAW, "icon.png")
    if os.path.exists(p):
        Image.open(p).convert("RGB").resize((512, 512), Image.LANCZOS).save(os.path.join(ICONS, "icon.png"))
        print("icon: art/store/icons/icon.png")
    if made:
        paths = [os.path.join(THUMBS, t + "__words.jpg") for t in made]
        sheet(paths, (25, 27, 31), os.path.join(STORE, "sheet_dark.png"))
        sheet(paths, (242, 244, 245), os.path.join(STORE, "sheet_light.png"))
    print("thumbnails:", made)
    for t in made:
        print("  %s: %s" % (t, " / ".join(w for w, _ in WORDS[t][2])))


if __name__ == "__main__":
    main()
