"""Pack the interface's 2D art into sprite sheets, upload what changed through Open Cloud, and write
src/shared/UIImages.luau, the one file the kit (src/shared/UIKit.luau) reads every picture from.
From Roll Up Animals (which took it from Unbox An Animal). Run from the project root.

  python3 tools/ui_art_pack.py pack      art/gui/out/** -> art/gui/sheets/*.png + sheets.json (nothing is uploaded)
  python3 tools/ui_art_pack.py upload    pack, upload changed files as Decals, read the image ids in Studio, write the luau
  python3 tools/ui_art_pack.py luau      only rewrite UIImages.luau from the cache
  python3 tools/ui_art_pack.py check     exit 1 if UIImages.luau is not what the cache and sheets.json would write

Sheets are at most 1024 px a side (Roblox's limit):
  hud        the HUD's icons, the windows' corner icons, the Settings tabs and the top-bar glyphs (tier 1 in
             codex_ui_art.py; preloaded first: one download)                                         200 px cells
  items      the shops' ten wheels and twelve balls (wheel_N, ball_N)                                 200 px cells
  animals_N  portraits (portrait_<Species>, the save's species name, e.g. portrait_Chick)             252 px cells
  silly_N    the silly portraits (silly_<Species>)                                                    252 px cells
  biomes_N   the INDEX's page banners (biome_<ZoneId>, biome_Rare), four to a sheet, one under the other
             (art/gui/out/biomes; the way Fight for Animals packs its area banners)                  1020 x 250
  mut_<Species>_<Look>  one mutation look of one animal, normal and silly side by side   512 x 256 (252 px cells)
             (art/gui/out/animals_mut, tools/codex_mutation_portraits.py; sprites portrait_<Species>_<Look> and
             silly_<Species>_<Look>). Never preloaded (UIImages.all leaves them out).
Single images (a tile or a 9-slice must be a whole image): art/gui/out/textures/*.png (tools/gen_ui_textures.py).
Not packed, never uploaded here: art/gui/out/badges (files only until your user says yes to badges), art/store (the
thumbnails and the game icon: files only until your user says to upload).
New sprites go after the old ones (sorted by name inside a group), so a picture added later may move others on its
sheet: the luau is always written whole from the cache, so that is fine.

Needs, beside this file: tools/opencloud.py (upload_asset(path, "Decal", name, description) -> int; it reads your
user's own Open Cloud key from ROBLOX_OPEN_CLOUD_KEY, else ~/.config/roblox/opencloud_key, else the macOS Keychain,
and refuses while config/roblox.json's ids are 0), tools/studio_mcp.py (Client, studio_id) and tools/studio_lock.sh,
all described in manual/02 and manual/03; tools/codex_ui_art.py (which pictures are the HUD's). Python 3 with Pillow.
Uploads go only through tools/opencloud.py, as this game's owner. A Decal id is not an image id, so each new
Decal's Texture is read in Studio (InsertService:LoadAsset) through tools/studio_mcp.py, under tools/studio_lock.sh.
The ids live in config/ui_art.json {file: {"sha", "decal", "image"}}, an upload cache this tool writes (never by
hand). A 401 or 403 stops the run and says why.
"""
import hashlib
import json
import os
import re
import subprocess
import sys
import time

from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import opencloud as oc  # noqa: E402
from codex_ui_art import ICONS, GLYPHS  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "art", "gui", "out")
DST = os.path.join(ROOT, "art", "gui", "sheets")
CACHE = os.path.join(ROOT, "config", "ui_art.json")
META = os.path.join(DST, "sheets.json")
LUAU = os.path.join(ROOT, "src", "shared", "UIImages.luau")
LOCK = os.path.join(ROOT, "tools", "studio_lock.sh")
LIMIT = 1024
GUTTER = 4
HUD = {name for tier, name, _, _ in ICONS if tier == 1} | {name for _, name, _ in GLYPHS}
MUT_LOOKS = ("golden", "frozen", "lava", "storm", "rainbow", "galaxy")
CHECKED = os.path.join(ROOT, "art", "gui", "review", "mut", "CHECKED.txt")  # one animal id a line
NAME_PREFIX = "UI "  # each Decal's name on Roblox: "UI hud", "UI animals_1", ...
DESCRIPTION = "Interface art"
OC_ERROR = getattr(oc, "OpenCloudError", RuntimeError)  # the uploader's error class (it says "HTTP 401" etc.)


def species():
    """snake id (art folders) -> the save's species name (config/animals.json's keys)"""
    a = json.load(open(os.path.join(ROOT, "config", "animals.json")))["animals"]
    return {v["id"]: k for k, v in a.items()}


def names_in(folder):
    d = os.path.join(OUT, folder)
    return sorted(f[:-4] for f in os.listdir(d) if f.endswith(".png")) if os.path.isdir(d) else []


def build_sheets(group, entries, cell):
    """entries: [(name, path)] -> {sheet: Image}, {name: [sheet, x, y, w, h]}"""
    per_row = LIMIT // (cell + GUTTER)
    per_sheet = per_row * per_row
    sheets, sprites = {}, {}
    for i, (name, path) in enumerate(entries):
        n, k = divmod(i, per_sheet)
        sheet = group if (len(entries) <= per_sheet and not group.endswith("_")) else "%s%d" % (group, n + 1)
        if sheet not in sheets:
            count = min(per_sheet, len(entries) - n * per_sheet)
            rows = (count + per_row - 1) // per_row
            cols = min(per_row, count)
            sheets[sheet] = Image.new("RGBA", (cols * (cell + GUTTER), rows * (cell + GUTTER)), (0, 0, 0, 0))
        im = Image.open(path).convert("RGBA").resize((cell, cell), Image.LANCZOS)
        x, y = (k % per_row) * (cell + GUTTER) + GUTTER // 2, (k // per_row) * (cell + GUTTER) + GUTTER // 2
        sheets[sheet].alpha_composite(im, (x, y))
        sprites[name] = [sheet, x, y, cell, cell]
    return sheets, sprites


def build_banners(entries, w=1020, h=250):
    """The index's wide page banners: four to a sheet, one under the other (Fight for Animals' build_banners)."""
    sheets, sprites = {}, {}
    for i, (name, path) in enumerate(entries):
        n, k = divmod(i, 4)
        sheet = "biomes_%d" % (n + 1)
        if sheet not in sheets:
            sheets[sheet] = Image.new("RGBA", (w + GUTTER, min(4, len(entries) - n * 4) * (h + GUTTER)), (0, 0, 0, 0))
        im = Image.open(path).convert("RGBA")
        assert im.size == (w, h), "%s is %s" % (path, im.size)
        x, y = GUTTER // 2, k * (h + GUTTER) + GUTTER // 2
        # its own edge carried on into the gutter, so nothing dark bleeds in when it is drawn smaller
        for dx in (-1, 1):
            for dy in (-1, 1):
                sheets[sheet].paste(im, (x + dx, y + dy))
        sheets[sheet].paste(im, (x, y))
        sprites[name] = [sheet, x, y, w, h]
    return sheets, sprites


def mutation_entries(sp):
    """{sheet name: its two pictures}, only of animals someone has looked at (CHECKED.txt): never a picture Codex is
    still painting."""
    d = os.path.join(OUT, "animals_mut")
    got = set(names_in("animals_mut"))
    ids = open(CHECKED).read().split() if os.path.exists(CHECKED) else []
    out = {}
    for aid in sorted(set(ids)):
        if aid not in sp:
            continue
        for look in MUT_LOOKS:
            n = aid + "_" + look
            if n in got and n + "_silly" in got:
                tag = "%s_%s" % (sp[aid], look.capitalize())
                out["mut_" + tag] = [("portrait_" + tag, os.path.join(d, n + ".png")),
                                     ("silly_" + tag, os.path.join(d, n + "_silly.png"))]
    return out


def pack():
    os.makedirs(DST, exist_ok=True)
    sp = species()
    icons = [(n, os.path.join(OUT, "icons", n + ".png")) for n in names_in("icons")]
    glyphs = [(n, os.path.join(OUT, "glyphs", n + ".png")) for n in names_in("glyphs")]
    pics = names_in("animals")
    portraits = [("portrait_" + sp[n], os.path.join(OUT, "animals", n + ".png")) for n in pics
                 if n in sp and n + "_silly" in pics]
    silly = [("silly_" + sp[n], os.path.join(OUT, "animals", n + "_silly.png")) for n in pics
             if n in sp and n + "_silly" in pics]
    groups = [
        ("hud", [e for e in icons if e[0] in HUD] + glyphs, 200),
        ("items", [e for e in icons if e[0].startswith(("wheel_", "ball_"))], 200),
        ("icons_", [e for e in icons if e[0] not in HUD and not e[0].startswith(("wheel_", "ball_", "badge_"))], 200),
        ("animals_", portraits, 252),
        ("silly_", silly, 252),
    ]
    meta = {"sheets": {}, "sprites": {}, "images": {}}
    for group, entries, cell in groups:
        if not entries:
            continue
        sheets, sprites = build_sheets(group, entries, cell)
        for s, im in sheets.items():
            im.save(os.path.join(DST, s + ".png"))
            meta["sheets"][s] = s + ".png"
        meta["sprites"].update(sprites)
    for group, entries in mutation_entries(sp).items():
        sheets, sprites = build_sheets(group, entries, 252)
        for sh, im in sheets.items():
            im.save(os.path.join(DST, sh + ".png"))
            meta["sheets"][sh] = sh + ".png"
        meta["sprites"].update(sprites)
    # (the banners in the order of codex_ui_art.BANNERS, so one added later goes after the others)
    from codex_ui_art import BANNERS  # noqa: E402
    banners = [("biome_" + b, os.path.join(OUT, "biomes", b + ".png")) for b, _ in BANNERS
               if os.path.exists(os.path.join(OUT, "biomes", b + ".png"))]
    if banners:
        sheets, sprites = build_banners(banners)
        for sh, im in sheets.items():
            im.save(os.path.join(DST, sh + ".png"))
            meta["sheets"][sh] = sh + ".png"
        meta["sprites"].update(sprites)
    for n in names_in("textures"):
        im = Image.open(os.path.join(OUT, "textures", n + ".png")).convert("RGBA")
        im.save(os.path.join(DST, "tex_" + n + ".png"))
        meta["images"][n] = "tex_" + n + ".png"
    meta["singles"] = []
    json.dump(meta, open(META, "w"), indent=1, sort_keys=True)
    print("packed %d sprites into %d sheets, %d single images" % (len(meta["sprites"]), len(meta["sheets"]), len(meta["images"])))
    return meta


def sha(path):
    return hashlib.sha1(open(path, "rb").read()).hexdigest()


RESOLVE = r"""
local InsertService = game:GetService("InsertService")
local ids = {%s}
local out = {}
for _, id in ids do
	local ok, model = pcall(function() return InsertService:LoadAsset(id) end)
	if ok and model then
		local d = model:FindFirstChildWhichIsA("Decal", true)
		if d then out[tostring(id)] = string.match(d.Texture, "%%d+$") or "" end
		model:Destroy()
	else
		out[tostring(id)] = "ERR " .. tostring(model)
	end
end
return "UIIDS" .. game:GetService("HttpService"):JSONEncode(out)
"""


def in_studio(code):
    from studio_mcp import Client, studio_id
    subprocess.run([LOCK, "acquire", "UIArt"], check=False, stdout=subprocess.DEVNULL)
    try:
        c = Client()
        try:
            res = c.call("execute_luau", {"code": code, "datamodel_type": "Edit", "studio_id": studio_id(c)})
        finally:
            c.p.terminate()
    finally:
        subprocess.run([LOCK, "release", "UIArt"], check=False, stdout=subprocess.DEVNULL)
    m = re.search(r"UIIDS(\{.*\})", res, re.S)
    if not m:
        raise SystemExit("Studio returned no ids: " + res[:400])
    return json.loads(m.group(1))


def upload_decal(path, name):
    for attempt in range(6):
        try:
            return oc.upload_asset(path, "Decal", name, DESCRIPTION)
        except OC_ERROR as err:
            msg = str(err)
            if "HTTP 401" in msg or "HTTP 403" in msg:
                raise SystemExit("Open Cloud refused the upload (the key is missing the asset write scope, or the "
                                 "creator): " + msg)
            if attempt == 5 or not any(c in msg for c in ("HTTP 429", "HTTP 5", "timed out")):
                raise
            print("  waiting, then trying the same upload again after:", msg[:120])
            time.sleep(15 * (attempt + 1))


def upload(meta):
    cache = json.load(open(CACHE)) if os.path.exists(CACHE) else {}
    files = sorted(list(meta["sheets"].values()) + list(meta["images"].values()))
    for rel in files:
        path = os.path.join(DST, rel)
        h = sha(path)
        e = cache.get(rel)
        if e and e.get("sha") == h and e.get("decal"):
            continue
        decal = upload_decal(path, NAME_PREFIX + rel[:-4])
        cache[rel] = {"sha": h, "decal": decal, "image": None}
        json.dump(cache, open(CACHE, "w"), indent=1, sort_keys=True)
        print("decal", rel, decal)
    need = {rel: e["decal"] for rel, e in cache.items() if rel in files and not e.get("image")}
    for attempt in range(4):
        if not need:
            break
        got = {}
        todo = list(need.values())
        for k in range(0, len(todo), 30):  # a few at a time: one call loading hundreds of decals runs too long
            got.update(in_studio(RESOLVE % ", ".join(str(d) for d in todo[k:k + 30])))
        for rel, decal in list(need.items()):
            img = got.get(str(decal), "")
            if img.isdigit():
                cache[rel]["image"] = int(img)
                del need[rel]
        json.dump(cache, open(CACHE, "w"), indent=1, sort_keys=True)
        if need:
            print("  %d image ids not readable yet (moderation can take a minute); waiting" % len(need))
            time.sleep(20)
    if need:
        raise SystemExit("no image id yet for: " + ", ".join(need) + " (run `upload` again in a minute)")
    return cache


def write_luau(meta):
    cache = json.load(open(CACHE)) if os.path.exists(CACHE) else {}
    files = list(meta["sheets"].values()) + list(meta["images"].values())
    gaps = [rel for rel in files if not (cache.get(rel) or {}).get("image")]
    if gaps:
        raise SystemExit("no image id yet for: " + ", ".join(gaps))
    L = ["--!strict",
         "-- GENERATED by tools/ui_art_pack.py from config/ui_art.json and art/gui/sheets/sheets.json: do not edit by hand.",
         "-- The interface's 2D art: Codex's icons and portraits (art/gui/out) packed into sheets, and the five shared",
         "-- textures drawn by tools/gen_ui_textures.py; uploaded as Decals through Open Cloud, image ids read in Studio.",
         "-- UIImages.get(name) -> image, rectOffset, rectSize. UIImages.set(img, name). UIImages.has(name).",
         "",
         "local UIImages = {}",
         "",
         "UIImages.sheets = {"]
    for s, rel in sorted(meta["sheets"].items()):
        L.append('\t%s = "rbxassetid://%d",' % (s, cache[rel]["image"]))
    L += ["} :: { [string]: string }", "", "-- whole images: the shared textures", "UIImages.images = {"]
    for n, rel in sorted(meta["images"].items()):
        L.append('\t%s = "rbxassetid://%d",' % (n, cache[rel]["image"]))
    L += ["} :: { [string]: string }", "", "-- big pictures of their own: whoever shows one fetches it (they are not in UIImages.all)", "UIImages.singles = {"]
    for n in sorted(meta.get("singles", [])):
        L.append("\t%s = true," % n)
    L += ["} :: { [string]: boolean }", "", "-- name = { sheet, x, y, w, h }", "UIImages.sprites = {"]
    for n, (s, x, y, w, h) in sorted(meta["sprites"].items()):
        L.append('\t%s = { "%s", %d, %d, %d, %d },' % (n, s, x, y, w, h))
    L += ["} :: { [string]: { any } }", "", r"""function UIImages.has(name: string): boolean
	return UIImages.sprites[name] ~= nil or UIImages.images[name] ~= nil
end

function UIImages.get(name: string): (string, Vector2, Vector2)
	local s = UIImages.sprites[name]
	if s then
		return UIImages.sheets[s[1]] or "", Vector2.new(s[2], s[3]), Vector2.new(s[4], s[5])
	end
	return UIImages.images[name] or "", Vector2.zero, Vector2.zero
end

-- Point an ImageLabel or ImageButton at a sprite or a whole image. An unknown name leaves it empty (the surface's
-- own color shows: docs/UI.md section 11.4).
function UIImages.set(img: ImageLabel | ImageButton, name: string)
	local id, off, size = UIImages.get(name)
	local target = img :: any
	target.Image = id
	target.ImageRectOffset = off
	target.ImageRectSize = size
end

-- Every image id, the HUD's sheet and the textures first (for ContentProvider:PreloadAsync), but not the mutation
-- sheets (mut_<animal>): those load the first time a window shows that animal mutated.
function UIImages.all(): { string }
	local list: { string } = {}
	for name, id in UIImages.images do
		if not UIImages.singles[name] then
			table.insert(list, id)
		end
	end
	if UIImages.sheets.hud then
		table.insert(list, UIImages.sheets.hud)
	end
	for name, id in UIImages.sheets do
		if name ~= "hud" and string.sub(name, 1, 4) ~= "mut_" then
			table.insert(list, id)
		end
	end
	return list
end

return UIImages
"""]
    open(LUAU, "w").write("\n".join(L))
    print("wrote", os.path.relpath(LUAU, ROOT))


def luau_text(meta):
    write_luau(meta)
    return open(LUAU).read()


if __name__ == "__main__":
    cmd = sys.argv[1:2]
    if cmd == ["pack"]:
        pack()
    elif cmd == ["upload"]:
        m = pack()
        upload(m)
        write_luau(m)
    elif cmd == ["luau"]:
        write_luau(json.load(open(META)))
    elif cmd == ["check"]:
        before = open(LUAU).read()
        write_luau(json.load(open(META)))
        after = open(LUAU).read()
        if before != after:
            open(LUAU, "w").write(before)
            print("UIImages.luau is out of date: run `python3 tools/ui_art_pack.py luau`")
            sys.exit(1)
        print("UIImages.luau up to date")
    else:
        print(__doc__)
        sys.exit(2)
