"""Roblox Open Cloud helper: upload models, clips, pictures and sounds as this game's own assets, poll their
operations, read the ids a new project needs, and make passes and products. Standard library only.

From Roll Up Animals' tools/opencloud.py (which came from Unbox An Animal's), rewritten for the key contract in the
skill folder's manual/01-setup-and-keys.md. No id and no key is written in this file.

THE KEY is your user's own Open Cloud API key. It is read at run time, in this order, and never printed or logged:
  1. the environment variable ROBLOX_OPEN_CLOUD_KEY;
  2. the file ~/.config/roblox/opencloud_key (outside every project, mode 600);
  3. the macOS Keychain item whose service is "Roblox Open Cloud"
     (security add-generic-password -s "Roblox Open Cloud" -a roblox -w   prompts for it).

THE IDS come from config/roblox.json (universe_id, place_id, owner_user_id, and creator_group_id when a community owns
the game). Every call that names a universe refuses while they are 0, so nothing can land in another game.
GAME_UNIVERSE_ID in the environment overrides the universe for one run.

Usage (from the game project's root):
  python3 tools/opencloud.py check                        is the key found, does it reach this game, which scopes work
  python3 tools/opencloud.py ids <placeId>                read a place's universe and owner (public, no key needed)
  python3 tools/opencloud.py upload <file> <Model|Animation|Decal|Audio|Image> <name> [description]
                                                          prints the new asset id
  python3 tools/opencloud.py operation <operationId>      finish waiting for an upload that timed out
  python3 tools/opencloud.py product-image <passOrProductId> <png>
  python3 tools/opencloud.py server-size <n>

In Python:  import opencloud; asset_id = opencloud.upload_asset(path, "Audio", "My Game sound pack_pop")
"""

import json
import mimetypes
import os
import stat
import subprocess
import sys
import time
import urllib.error
import urllib.request
import uuid

BASE = "https://apis.roblox.com"
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
_IDS_FILE = os.path.join(ROOT, "config", "roblox.json")
try:
    with open(_IDS_FILE) as _f:
        _IDS = json.load(_f)
except (OSError, ValueError):
    _IDS = {}
UNIVERSE_ID = int(os.environ.get("GAME_UNIVERSE_ID") or _IDS.get("universe_id") or 0)
PLACE_ID = int(_IDS.get("place_id") or 0)
OWNER_USER_ID = int(_IDS.get("owner_user_id") or 0)
CREATOR_GROUP_ID = int(_IDS.get("creator_group_id") or 0)

KEY_ENV = "ROBLOX_OPEN_CLOUD_KEY"
KEY_FILE = os.path.expanduser("~/.config/roblox/opencloud_key")
KEYCHAIN_SERVICE = "Roblox Open Cloud"

CONTENT_TYPES = {
    ".fbx": "model/fbx",
    ".gltf": "model/gltf+json",
    ".glb": "model/gltf-binary",
    ".rbxm": "model/x-rbxm",
    ".rbxmx": "model/x-rbxm",
    ".png": "image/png",
    ".jpg": "image/jpeg",
    ".jpeg": "image/jpeg",
    ".bmp": "image/bmp",
    ".tga": "image/tga",
    ".mp3": "audio/mpeg",
    ".ogg": "audio/ogg",
    ".wav": "audio/wav",
    ".flac": "audio/flac",
}


class OpenCloudError(Exception):
    pass


def need_ids():
    """Stop before any call that would use a universe or place id that is not set yet."""
    if not UNIVERSE_ID or not PLACE_ID:
        raise OpenCloudError(
            "config/roblox.json has no universe_id / place_id yet: fill them in "
            "(python3 tools/opencloud.py ids <placeId> reads them). Nothing was sent."
        )


_key_cache = None
_key_source = None


def api_key():
    """The key, from the environment, the private file or the Keychain. Never printed."""
    global _key_cache, _key_source
    if _key_cache:
        return _key_cache
    key = os.environ.get(KEY_ENV, "").strip()
    source = "the environment (" + KEY_ENV + ")"
    if not key and os.path.isfile(KEY_FILE):
        mode = stat.S_IMODE(os.stat(KEY_FILE).st_mode)
        if mode & 0o077:
            print("warning: %s can be read by other users of this Mac; run: chmod 600 %s" % (KEY_FILE, KEY_FILE),
                  file=sys.stderr)
        with open(KEY_FILE) as f:
            key = f.read().strip()
        source = "the file " + KEY_FILE
    if not key:
        try:
            key = subprocess.run(
                ["security", "find-generic-password", "-s", KEYCHAIN_SERVICE, "-w"],
                capture_output=True, text=True, check=True,
            ).stdout.strip()
            source = 'the Keychain ("%s")' % KEYCHAIN_SERVICE
        except (subprocess.CalledProcessError, FileNotFoundError):
            key = ""
    if not key:
        raise OpenCloudError(
            "No Open Cloud key. Put your own key in %s (chmod 600), or set %s, or add a Keychain item: "
            'security add-generic-password -s "%s" -a roblox -w   (manual/01-setup-and-keys.md)'
            % (KEY_FILE, KEY_ENV, KEYCHAIN_SERVICE)
        )
    _key_cache, _key_source = key, source
    return key


def _multipart(fields, files):
    boundary = uuid.uuid4().hex
    out = bytearray()
    for name, value in fields.items():
        out += f"--{boundary}\r\nContent-Disposition: form-data; name=\"{name}\"\r\n\r\n".encode()
        out += str(value).encode() + b"\r\n"
    for name, (filename, content_type, data) in files.items():
        out += (
            f"--{boundary}\r\nContent-Disposition: form-data; name=\"{name}\"; "
            f"filename=\"{filename}\"\r\nContent-Type: {content_type}\r\n\r\n"
        ).encode()
        out += data + b"\r\n"
    out += f"--{boundary}--\r\n".encode()
    return bytes(out), f"multipart/form-data; boundary={boundary}"


def _hint(code, detail):
    """What a 401 or 403 means, in words a person can act on."""
    if code == 401:
        return (" (401: the key itself was refused: wrong, expired, auto-expired after 60 days unused, disabled or"
                " regenerated. Check its status on create.roblox.com > Open Cloud > API Keys)")
    if "unauthorized to create" in detail.lower() or " as group" in detail.lower() or " as user" in detail.lower():
        return (" (403: the key's account may not create this asset for that creator. More scopes will not fix it:"
                " the account needs the group role that allows it, or the creator in config/roblox.json is wrong)")
    return (" (403: the key lacks the scope this call needs, or this experience is not added to the key."
            " manual/01-setup-and-keys.md lists the scope for each call)")


def request(method, path, body=None, content_type=None, timeout=120):
    if "/universes/" in path:
        need_ids()
    req = urllib.request.Request(BASE + path, data=body, method=method)
    req.add_header("x-api-key", api_key())
    if content_type:
        req.add_header("Content-Type", content_type)
    try:
        with urllib.request.urlopen(req, timeout=timeout) as resp:
            raw = resp.read()
    except urllib.error.HTTPError as err:
        detail = err.read().decode(errors="replace")[:500]
        hint = _hint(err.code, detail) if err.code in (401, 403) else ""
        raise OpenCloudError(f"{method} {path} -> HTTP {err.code}{hint}: {detail}") from None
    return json.loads(raw) if raw else {}


def creator():
    """The asset creator: {"groupId": "..."} when a community owns the game, else {"userId": "..."}.
    Env ROBLOX_CREATOR_GROUP_ID / ROBLOX_CREATOR_USER_ID override for one run; else config/roblox.json; else the
    owner of this universe, looked up without the key."""
    if os.environ.get("ROBLOX_CREATOR_GROUP_ID"):
        return {"groupId": os.environ["ROBLOX_CREATOR_GROUP_ID"]}
    if os.environ.get("ROBLOX_CREATOR_USER_ID"):
        return {"userId": os.environ["ROBLOX_CREATOR_USER_ID"]}
    if CREATOR_GROUP_ID:  # the game belongs to the community: its assets must too
        return {"groupId": str(CREATOR_GROUP_ID)}
    if OWNER_USER_ID:
        return {"userId": str(OWNER_USER_ID)}
    need_ids()
    universe = universe_owner(UNIVERSE_ID)
    if universe["creatorType"] == "Group":
        return {"groupId": str(universe["creatorTargetId"])}
    return {"userId": str(universe["creatorTargetId"])}


def upload_asset(path, asset_type, name, description=""):
    """Upload one file as asset_type ("Model", "Animation", "Audio", "Decal" or "Image") and return its asset id as an
    int. Waits for the operation. A timeout raises with the operation id: poll it, never upload the file again."""
    need_ids()  # nothing is uploaded for a game whose ids are not set yet
    ext = os.path.splitext(path)[1].lower()
    content_type = CONTENT_TYPES.get(ext) or mimetypes.guess_type(path)[0]
    if not content_type:
        raise OpenCloudError(f"unknown content type for {path}")
    meta = {
        "assetType": asset_type,
        "displayName": name[:50],
        "description": (description or name)[:1000],
        "creationContext": {"creator": creator()},
    }
    with open(path, "rb") as f:
        data = f.read()
    if len(data) > 20 * 1024 * 1024:
        raise OpenCloudError(f"{path} is over Open Cloud's 20 MB a call. Nothing was sent.")
    body, ctype = _multipart(
        {"request": json.dumps(meta)},
        {"fileContent": (os.path.basename(path), content_type, data)},
    )
    op = request("POST", "/assets/v1/assets", body, ctype)
    return wait_operation(op)


def wait_operation(op, timeout=180):
    """Poll an upload's operation until it is done; return the asset id."""
    deadline = time.time() + timeout
    op_id = op.get("operationId") or (op.get("path") or "").split("/")[-1]
    while not op.get("done"):
        if time.time() > deadline:
            raise OpenCloudError(
                f"operation {op_id} is still running after {timeout} s. The upload was accepted: do NOT send the file"
                f" again (that makes a second asset). Wait, then: python3 tools/opencloud.py operation {op_id}"
            )
        time.sleep(2)
        op = request("GET", f"/assets/v1/operations/{op_id}")
    if "error" in op:
        raise OpenCloudError(f"upload failed: {op['error']}")
    resp = op.get("response") or {}
    state = ((resp.get("moderationResult") or {}).get("moderationState") or "")
    if state and state not in ("Approved",):
        print(f"note: asset {resp.get('assetId')} is {state} by moderation; it may not load until approved",
              file=sys.stderr)
    return int(resp["assetId"])


def universe_of(place_id):
    """A place's universe id (public endpoint, no key)."""
    url = f"https://apis.roblox.com/universes/v1/places/{int(place_id)}/universe"
    with urllib.request.urlopen(url, timeout=30) as resp:
        return int(json.loads(resp.read())["universeId"])


def universe_owner(universe_id):
    """A universe's owner and root place (develop.roblox.com answers for private universes too; no key)."""
    url = f"https://develop.roblox.com/v1/universes/{int(universe_id)}"
    with urllib.request.urlopen(url, timeout=30) as resp:
        return json.loads(resp.read())


def list_game_passes():
    """Scope game-pass:read."""
    out, token = [], ""
    while True:
        q = "?pageSize=100" + (f"&pageToken={token}" if token else "")
        page = request("GET", f"/game-passes/v1/universes/{UNIVERSE_ID}/game-passes/creator{q}")
        out += page.get("gamePasses", [])
        token = page.get("nextPageToken")
        if not token:
            return out


def create_game_pass(name, price, description="", image=None):
    """Scope game-pass:write. Only after the user said yes to the list and the price (manual/09-monetization.md)."""
    files = {}
    if image:
        with open(image, "rb") as f:
            files["imageFile"] = (os.path.basename(image), "image/png", f.read())
    body, ctype = _multipart(
        {"name": name, "description": description, "isForSale": "true", "price": price}, files
    )
    return request("POST", f"/game-passes/v1/universes/{UNIVERSE_ID}/game-passes", body, ctype)


def list_developer_products():
    """Scope developer-product:read."""
    out, token = [], ""
    while True:
        q = "?pageSize=100" + (f"&pageToken={token}" if token else "")
        page = request(
            "GET", f"/developer-products/v2/universes/{UNIVERSE_ID}/developer-products/creator{q}"
        )
        out += page.get("developerProducts", [])
        token = page.get("nextPageToken")
        if not token:
            return out


def create_developer_product(name, price, description=""):
    """Scope developer-product:write. Only after the user said yes to the list and the price."""
    body, ctype = _multipart(
        {"name": name, "description": description, "isForSale": "true", "price": price}, {}
    )
    return request(
        "POST", f"/developer-products/v2/universes/{UNIVERSE_ID}/developer-products", body, ctype
    )


def _product_kind(item_id):
    """"pass" or "product" for an id in config/products.json (tools/create_products.py writes it), else None."""
    path = os.path.join(ROOT, "config", "products.json")
    try:
        with open(path) as f:
            ids = json.load(f)
    except (OSError, ValueError):
        return None
    if int(item_id) in [int(v) for v in (ids.get("passes") or {}).values()]:
        return "pass"
    if int(item_id) in [int(v) for v in (ids.get("products") or {}).values()]:
        return "product"
    return None


def set_product_image(item_id, png):
    """Attach an icon to a game pass or developer product (PATCH, multipart imageFile).
    Scopes game-pass:write / developer-product:write."""
    with open(png, "rb") as f:
        files = {"imageFile": (os.path.basename(png), "image/png", f.read())}
    body, ctype = _multipart({}, files)
    kind = _product_kind(item_id)
    pass_path = f"/game-passes/v1/universes/{UNIVERSE_ID}/game-passes/{int(item_id)}"
    product_path = f"/developer-products/v2/universes/{UNIVERSE_ID}/developer-products/{int(item_id)}"
    if kind == "pass":
        return request("PATCH", pass_path, body, ctype)
    if kind == "product":
        return request("PATCH", product_path, body, ctype)
    try:
        return request("PATCH", pass_path, body, ctype)
    except OpenCloudError as err:
        if " 404" not in str(err) and " 400" not in str(err):
            raise
        return request("PATCH", product_path, body, ctype)


def publish_place(place_file, place_id=None, version_type="Published"):
    """Save ("Saved") or publish ("Published") a place file. Scope universe-places:write. ONLY after the user said yes
    to this publish in chat. Never a Rojo build: it holds only the scripts, not the map or anything installed in Studio.
    The reference games published from Studio instead (manual/20-testing-and-release.md)."""
    with open(place_file, "rb") as f:
        data = f.read()
    ctype = "application/xml" if place_file.lower().endswith(".rbxlx") else "application/octet-stream"
    return request(
        "POST",
        f"/universes/v1/{UNIVERSE_ID}/places/{place_id or PLACE_ID}/versions?versionType={version_type}",
        data,
        ctype,
        timeout=600,
    )


def get_place_info(place_id=None, universe_id=None):
    """A place's name, description and server size (read only; Roblox lists no scope for it, but the key must reach
    the experience)."""
    return request("GET", f"/cloud/v2/universes/{universe_id or UNIVERSE_ID}/places/{place_id or PLACE_ID}")


def set_server_size(n):
    """Max players per server. Scope universe.place:write. Answers 409 while the place is open in Team Create."""
    body = json.dumps({"serverSize": int(n)}).encode()
    return request("PATCH", f"/cloud/v2/universes/{UNIVERSE_ID}/places/{PLACE_ID}?updateMask=serverSize", body,
                   "application/json")


def set_place_info(name=None, description=None, place_id=None, universe_id=None):
    """Rename a place and/or replace its description. The root place's name is the experience's public title, so
    this changes the store listing at once: ONLY after the user approved the words in chat. Scope
    universe.place:write. Answers 409 while the place is open in Team Create."""
    body, mask = {}, []
    if name is not None:
        body["displayName"] = name
        mask.append("displayName")
    if description is not None:
        body["description"] = description
        mask.append("description")
    if not mask:
        raise ValueError("nothing to set")
    return request(
        "PATCH",
        f"/cloud/v2/universes/{universe_id or UNIVERSE_ID}/places/{place_id or PLACE_ID}?updateMask={','.join(mask)}",
        json.dumps(body).encode(),
        "application/json",
    )


def check():
    """Probe what the pipeline needs without creating anything. Returns [(label, result)]."""
    rows = []
    rows.append(("config/roblox.json", "universe %s, place %s, owner %s%s" % (
        UNIVERSE_ID or "NOT SET", PLACE_ID or "NOT SET", OWNER_USER_ID or "not set",
        (", community %s" % CREATOR_GROUP_ID) if CREATOR_GROUP_ID else "")))
    try:
        api_key()
        rows.append(("key", "found in " + _key_source))
    except OpenCloudError as err:
        rows.append(("key", str(err)))
        return rows
    if not UNIVERSE_ID or not PLACE_ID:
        rows.append(("universe calls", "skipped: no ids yet"))
        return rows
    try:
        owner = universe_owner(UNIVERSE_ID)
        rows.append(("owner (public)", "%s, a %s's game, root place %s" % (
            owner.get("name"), owner.get("creatorType"), owner.get("rootPlaceId"))))
        if int(owner.get("rootPlaceId") or 0) != PLACE_ID:
            rows.append(("WARNING", "place_id is not this universe's root place: check config/roblox.json"))
        if owner.get("creatorType") == "Group" and not CREATOR_GROUP_ID:
            rows.append(("WARNING", "a community owns this game: set creator_group_id, or uploads go up as the user"
                                    " and will not load in it"))
    except Exception as err:  # noqa: BLE001 (a public read; report and go on)
        rows.append(("owner (public)", "could not read: %s" % str(err)[:120]))
    try:
        info = get_place_info()
        rows.append(("key reaches the place", "ok: %s" % info.get("displayName")))
    except OpenCloudError as err:
        rows.append(("key reaches the place", str(err)[:240]))
    for label, fn in (("game-pass:read", list_game_passes), ("developer-product:read", list_developer_products)):
        try:
            fn()
            rows.append((label, "ok"))
        except OpenCloudError as err:
            rows.append((label, str(err)[:240]))
    rows.append(("asset:write", "not probed (only a real upload proves it); uploads go up as %s" % json.dumps(creator())))
    return rows


def main(args):
    if args[:1] == ["check"]:
        for label, result in check():
            print(f"{label}: {result}")
    elif args[:1] == ["ids"] and len(args) == 2:
        u = universe_of(args[1])
        owner = universe_owner(u)
        print(json.dumps({
            "universe_id": u,
            "place_id": int(owner.get("rootPlaceId") or args[1]),
            ("creator_group_id" if owner.get("creatorType") == "Group" else "owner_user_id"):
                int(owner.get("creatorTargetId") or 0),
            "_name": owner.get("name"),
            "_creatorType": owner.get("creatorType"),
            "_privacy": owner.get("privacyType"),
        }, indent=1))
        if owner.get("creatorType") == "Group":
            print("A community owns it: owner_user_id is the account that holds the key (read it from your profile URL).")
    elif args[:1] == ["upload"] and len(args) >= 4:
        print(upload_asset(args[1], args[2], args[3], args[4] if len(args) > 4 else ""))
    elif args[:1] == ["operation"] and len(args) == 2:
        print(wait_operation({"operationId": args[1], "done": False}, timeout=600))
    elif args[:1] == ["server-size"] and len(args) == 2:
        print(set_server_size(args[1]))
    elif args[:1] == ["product-image"] and len(args) == 3:
        set_product_image(args[1], args[2])
        print(f"image set on {args[1]}")
    else:
        print(__doc__)
        sys.exit(2)


if __name__ == "__main__":
    try:
        main(sys.argv[1:])
    except OpenCloudError as err:
        print(f"error: {err}", file=sys.stderr)
        sys.exit(1)
