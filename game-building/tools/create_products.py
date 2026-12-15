"""Create a game's passes and developer products on Roblox through Open Cloud, with their icons, and write their ids
into src/shared/ProductIds.luau (and config/products.json). From Roll Up Animals (Unbox An Animal's tool, first written
for Steal a Ride), changed only to take the universe from the command line and config/roblox.json.

RUN IT ONLY AFTER THE GAME'S OWNER HAS SEEN EVERY PRODUCT AND EVERY PRICE AND SAID YES, in chat, to that list
(manual 09-monetization.md). Until then ProductIds stays all 0 and the shop says SOON. Without --create the tool only
lists; --create also needs --universe <id> equal to config/roblox.json universe_id.

  python3 tools/create_products.py                                  only print what would be made (the same as --list)
  python3 tools/create_products.py --create --universe <id>         create what is missing (by name); nothing twice
  python3 tools/create_products.py --create --universe <id> --images   also attach every icon again
  python3 tools/create_products.py --create --universe <id> --prices   also set every price and description again
  python3 tools/create_products.py --create --universe <id> --off      only take what Products.luau marks `off` off sale

It reads src/shared/Products.luau line by line (each pass(...) and product(...) on ONE line, no comment inside an
entry) and the icons from art/gui/out/icons/<icon>.png (pass_<key>.png for a pass). A product marked hidden is not
made. It needs tools/opencloud.py beside it (OpenCloudError, need_ids, request, _multipart, UNIVERSE_ID,
list_game_passes, list_developer_products), which reads the Open Cloud key (ROBLOX_OPEN_CLOUD_KEY, else
~/.config/roblox/opencloud_key, else the macOS Keychain service "Roblox Open Cloud") and never prints it.
The key needs the game-pass and developer-product read and write scopes for this universe. A 401 or 403 stops the
run and says which scope.
"""
import json
import os
import re
import sys
import time

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import opencloud as oc  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(ROOT, "src", "shared", "Products.luau")
OUT = os.path.join(ROOT, "src", "shared", "ProductIds.luau")
JSON = os.path.join(ROOT, "config", "products.json")
ICONS = os.path.join(ROOT, "art", "gui", "out", "icons")


def read():
    t = open(SRC).read()
    # off: not for sale any more (its id is kept)
    passes = [dict(key=k, price=int(p), name=n, desc=d, icon="pass_" + k, off=bool(o)) for k, p, n, d, o in re.findall(r'\n\tpass\("(\w+)", (\d+), "([^"]+)", "([^"]+)"(, true)?\)', t)]
    # (a product the list marks hidden is a look not built yet: it is not made until its art is in the game)
    products = [dict(key=k, price=int(p), name=n, desc=d, icon=i, off="off = true" in o) for k, p, n, d, i, o in re.findall(r'\n\tproduct\("(\w+)", (\d+), "([^"]+)", "([^"]+)", "(\w+)"([^\n]*)', t) if "hidden = true" not in o]
    # each pass's gift (Products.luau makes them in a loop, the same way)
    for p in passes:
        products.append(dict(key="gift_" + p["key"], price=p["price"], name=p["name"] + " (Gift)", desc="A gift for a friend: " + p["desc"], icon=p["icon"], off=p["off"]))
    return passes, products


def pid(item):
    return int(item.get("gamePassId") or item.get("productId") or item.get("id"))


def url(kind, i=None):
    base = f"/game-passes/v1/universes/{oc.UNIVERSE_ID}/game-passes" if kind == "pass" else f"/developer-products/v2/universes/{oc.UNIVERSE_ID}/developer-products"
    return base if i is None else f"{base}/{i}"


def send(method, path, fields, files=None):
    for attempt in range(4):
        try:
            body, ctype = oc._multipart(fields, files or {})
            return oc.request(method, path, body, ctype)
        except oc.OpenCloudError as err:
            s = str(err)
            if " 401" in s or " 403" in s:
                raise SystemExit(f"STOPPED, the key is missing a scope for {path}: {s[:300]}")
            if attempt == 3:
                raise
            print("  retry", attempt + 1, s[:120])
            time.sleep(3 * (attempt + 1))


def image(icon):
    p = os.path.join(ICONS, icon + ".png")
    if not os.path.isfile(p):
        print("  no icon", icon)
        return {}
    return {"imageFile": (icon + ".png", "image/png", open(p, "rb").read())}




def sure_of_universe():
    """--create names the universe it may write to, and that must be config/roblox.json's (not 0, not an override).
    So a copied project, or a stray GAME_UNIVERSE_ID in the environment, can never make products in another game."""
    named = None
    for i, a in enumerate(sys.argv):
        if a == "--universe" and i + 1 < len(sys.argv):
            named = sys.argv[i + 1]
        elif a.startswith("--universe="):
            named = a.split("=", 1)[1]
    try:
        named = int(named or 0)
    except ValueError:
        named = 0
    config = int(json.load(open(os.path.join(ROOT, "config", "roblox.json"))).get("universe_id") or 0)
    if not named or not config or named != config or oc.UNIVERSE_ID != config:
        raise SystemExit(
            f"STOPPED: --create needs --universe <id> equal to config/roblox.json universe_id (named {named}, "
            f"config {config}, in use {oc.UNIVERSE_ID})")


def main():
    passes, products = read()
    if "--create" not in sys.argv or "--list" in sys.argv:
        for kind, items in (("pass", passes), ("product", products)):
            for it in items:
                print(kind, it["key"], it["price"], it["name"], "|", it["desc"], "|", it["icon"], "" if os.path.isfile(os.path.join(ICONS, it["icon"] + ".png")) else "NO ICON")
        print(len(passes), "passes,", len(products), "products")
        return
    oc.need_ids()
    sure_of_universe()
    if "--off" in sys.argv:
        ids = json.load(open(JSON))
        for kind, items, key in (("pass", passes, "passes"), ("product", products, "products")):
            for it in items:
                if it.get("off"):
                    send("PATCH", url(kind, ids[key][it["key"]]), {"isForSale": "false"})
                    print(kind, it["key"], ids[key][it["key"]], "off sale", flush=True)
        return
    have = {"pass": {p["name"]: pid(p) for p in oc.list_game_passes()}, "product": {p["name"]: pid(p) for p in oc.list_developer_products()}}
    ids = {"passes": {}, "products": {}}
    for kind, items, key in (("pass", passes, "passes"), ("product", products, "products")):
        for it in items:
            i = have[kind].get(it["name"])
            fields = {"name": it["name"], "description": it["desc"], "isForSale": "false" if it.get("off") else "true", "price": it["price"]}
            if i is None:
                i = pid(send("POST", url(kind), fields, image(it["icon"])))
                print(kind, it["key"], i, "new", flush=True)
                time.sleep(0.4)
            else:
                if "--prices" in sys.argv:
                    send("PATCH", url(kind, i), fields)
                if "--images" in sys.argv:
                    send("PATCH", url(kind, i), {}, image(it["icon"]))
                print(kind, it["key"], i, "there", flush=True)
            ids[key][it["key"]] = i
            json.dump(ids, open(JSON, "w"), indent=1)
    L = ["--!strict", "-- GENERATED by tools/create_products.py: do not edit by hand. 0 = not made on Roblox yet.",
         "-- Every id stays 0 until the game's owner has seen every product and price and said yes; then",
         "-- tools/create_products.py makes them and writes this file again. A 0 shows \"SOON\" and can never be prompted.",
         "local ProductIds = {"]
    for key in ("passes", "products"):
        L.append(f"\t{key} = {{")
        L += [f'\t\t["{k}"] = {v},' for k, v in ids[key].items()]
        L.append("\t} :: { [string]: number },")
    L += ["}", "return ProductIds", ""]
    open(OUT, "w").write("\n".join(L))
    print(len(ids["passes"]), "passes,", len(ids["products"]), "products -> src/shared/ProductIds.luau")


if __name__ == "__main__":
    main()
