"""Upload Elementborn's packed UI art and generate src/shared/UIImages.luau (adapted from Steal a Ride).

  python3 tools/upload_ui_sheets.py            upload changed files, resolve image ids, write the luau
  python3 tools/upload_ui_sheets.py --luau     only rewrite UIImages.luau from the cache

1. Every file in art/gui/sheets/sheets.json (the sheets and the single images) whose content hash
   changed since its last upload goes up as a Decal named "Elementborn UI <name>" through
   tools/opencloud.py (your own Open Cloud key: env ROBLOX_OPEN_CLOUD_KEY, else ~/.config/roblox/opencloud_key, else Keychain "Roblox Open Cloud"; see game-building/manual/01-setup-and-keys.md;
   universe/creator from the game's config/roblox.json). Unchanged
   files are never re-uploaded, so a Codex delivery only re-uploads the sheets/images it touched.
2. A Decal id does not work as an Image (Eat or Be Eaten's lesson): the image id behind each new
   Decal is read in Studio through the Studio MCP (tools/studio_mcp.py): InsertService:LoadAsset
   (decalId) and the Decal's Texture. Studio is taken with `tools/studio_lock.sh acquire Art` and
   given back right after.
3. src/shared/UIImages.luau is written (generated: do not edit by hand).

Cache: art/gui/sheets/uploaded.json {file: {"sha": sha1, "decal": id, "image": id}}.
"""
import hashlib
import json
import os
import re
import subprocess
import sys
import time

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import opencloud as oc  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DST = os.path.join(ROOT, "art", "gui", "sheets")
CACHE = os.path.join(DST, "uploaded.json")
LUAU = os.path.join(ROOT, "src", "shared", "UIImages.luau")
LOCK = os.path.join(ROOT, "tools", "studio_lock.sh")


def sha(path):
    return hashlib.sha1(open(path, "rb").read()).hexdigest()


def load_cache():
    return json.load(open(CACHE)) if os.path.exists(CACHE) else {}


def save_cache(c):
    with open(CACHE, "w") as f:
        json.dump(c, f, indent=1, sort_keys=True)


RESOLVE = r"""
local InsertService = game:GetService("InsertService")
local ids = {%s}
local out = {}
for _, id in ids do
	local ok, model = pcall(function() return InsertService:LoadAsset(id) end)
	if ok and model then
		local d = model:FindFirstChildWhichIsA("Decal", true)
		if d then
			out[tostring(id)] = string.match(d.Texture, "%%d+$") or ""
		end
		model:Destroy()
	else
		out[tostring(id)] = "ERR " .. tostring(model)
	end
end
return "UIIDS" .. game:GetService("HttpService"):JSONEncode(out)
"""

def studio_run(code):
    from studio_mcp import Client, studio_id
    c = Client()
    try:
        res = c.call("execute_luau", {"code": code, "datamodel_type": "Edit", "studio_id": studio_id(c)})
    finally:
        c.p.terminate()
    m = re.search(r"UIIDS(\{.*?\})", res, re.S)
    if not m:
        raise SystemExit("Studio returned no ids: " + res[:500])
    return json.loads(m.group(1))


def in_studio(*codes):
    """Run luau snippets in Studio (Edit) holding the Studio lock once; merged results."""
    subprocess.run([LOCK, "acquire", "Art"], check=True, stdout=subprocess.DEVNULL)
    try:
        got = {}
        for code in codes:
            got.update(studio_run(code))
        return got
    finally:
        subprocess.run([LOCK, "release", "Art"], check=False, stdout=subprocess.DEVNULL)


def upload_decal(path, name, desc):
    """One Decal upload; waits and retries when Open Cloud rate-limits (429) or hiccups (5xx)."""
    for attempt in range(6):
        try:
            return oc.upload_asset(path, "Decal", name, desc)
        except oc.OpenCloudError as err:
            msg = str(err)
            if any(c in msg for c in ("HTTP 401", "HTTP 403")):
                raise SystemExit("Open Cloud refused the Decal upload: " + msg)
            if attempt == 5 or not any(c in msg for c in ("HTTP 429", "HTTP 5", "timed out")):
                raise
            print("  retrying after:", msg[:120])
            time.sleep(15 * (attempt + 1))


def upload(meta, cache):
    files = list(meta["sheets"].values()) + list(meta["images"].values())
    for rel in sorted(files):
        path = os.path.join(DST, rel)
        h = sha(path)
        e = cache.get(rel)
        if e and e.get("sha") == h and e.get("decal"):
            continue
        name = "Elementborn UI " + os.path.basename(rel)[:-4]
        decal = upload_decal(path, name, "Elementborn UI art " + rel)
        cache[rel] = {"sha": h, "decal": decal, "image": None}
        save_cache(cache)
        print("decal", rel, decal)
    need = {rel: e["decal"] for rel, e in cache.items() if rel in files and not e.get("image")}
    ids = list(need.values())
    codes = [RESOLVE % ", ".join(str(d) for d in ids[i:i + 20]) for i in range(0, len(ids), 20)]
    if not codes:
        return cache
    print("resolving", len(need), "image ids in Studio ...")
    got = in_studio(*codes)
    bad = []
    for rel, decal in need.items():
        img = got.get(str(decal), "")
        if img.isdigit():
            cache[rel]["image"] = int(img)
        else:
            bad.append((rel, decal, img))
    save_cache(cache)
    if bad:
        for b in bad:
            print("  could not read the image id:", b)
        raise SystemExit("some image ids are missing (rerun later: Decals can take a minute)")
    return cache


def q(s):
    return '"' + s.replace("\\", "\\\\").replace('"', '\\"') + '"'


def write_luau(meta, cache):
    files = list(meta["sheets"].values()) + list(meta["images"].values())
    gaps = [rel for rel in files if not (cache.get(rel) or {}).get("image")]
    if gaps:
        raise SystemExit("no image id yet for: " + ", ".join(gaps) + " (run without --luau)")
    L = [
        "--!strict",
        "-- GENERATED by tools/upload_ui_sheets.py (tools/refresh_ui_art.sh): do not edit by hand.",
        "-- Elementborn's 2D art: art/gui/out (else art/gui/placeholder) packed by tools/make_ui_sheets.py,",
        "-- uploaded as Decals through Open Cloud, image ids read in Studio.",
        "-- UIImages.get(name) -> image, rectOffset, rectSize (sheet sprites and single images alike;",
        '-- unknown names give "" and zero rects). UIImages.set(img, name). UIImages.has(name).',
        "-- Name = the art file name in art/gui/ASSETS.md without .png/.jpg (glyph_menu, power_tide,",
        "-- skill_fireball, frame_legendary, fx_ring, screen_loading ...).",
        "",
        "local UIImages = {}",
        "",
        "UIImages.sheets = {",
    ]
    for s, rel in sorted(meta["sheets"].items()):
        L.append(f'\t{s} = "rbxassetid://{cache[rel]["image"]}",')
    L += ["} :: { [string]: string }", "",
          "-- single images (frames, particles, flipbooks, decals, screens): whole-image ids",
          "UIImages.images = {"]
    for n, rel in sorted(meta["images"].items()):
        L.append(f'\t[{q(n)}] = "rbxassetid://{cache[rel]["image"]}",')
    L += ["} :: { [string]: string }", "",
          "-- name = { sheet, x, y, w, h }",
          "UIImages.sprites = {"]
    for n, (s, x, y, w, h) in sorted(meta["sprites"].items()):
        L.append(f'\t[{q(n)}] = {{ "{s}", {x}, {y}, {w}, {h} }},')
    L += ["} :: { [string]: { any } }", "",
          "-- which sprites are still placeholders (true) until Codex delivers the final art",
          "UIImages.placeholder = {"]
    for n, tag in sorted(meta["from"].items()):
        if tag == "placeholder":
            L.append(f"\t[{q(n)}] = true,")
    L += ["} :: { [string]: boolean }", "", r"""function UIImages.has(name: string): boolean
	return UIImages.sprites[name] ~= nil or UIImages.images[name] ~= nil
end

function UIImages.get(name: string): (string, Vector2, Vector2)
	local s = UIImages.sprites[name]
	if s then
		return UIImages.sheets[s[1]] or "", Vector2.new(s[2], s[3]), Vector2.new(s[4], s[5])
	end
	return UIImages.images[name] or "", Vector2.zero, Vector2.zero
end

-- set an ImageLabel/ImageButton to a sprite or a single image
function UIImages.set(img: ImageLabel | ImageButton, name: string)
	local id, off, size = UIImages.get(name)
	local target = img :: any -- both classes have these properties (a union property write does not type-check)
	target.Image = id
	target.ImageRectOffset = off
	target.ImageRectSize = size
end

return UIImages
"""]
    with open(LUAU, "w") as f:
        f.write("\n".join(L))
    print("wrote", os.path.relpath(LUAU, ROOT), len(meta["sprites"]), "sprites,", len(meta["images"]), "images")


def main():
    meta = json.load(open(os.path.join(DST, "sheets.json")))
    cache = load_cache()
    if "--luau" not in sys.argv:
        cache = upload(meta, cache)
    write_luau(meta, cache)


if __name__ == "__main__":
    main()
