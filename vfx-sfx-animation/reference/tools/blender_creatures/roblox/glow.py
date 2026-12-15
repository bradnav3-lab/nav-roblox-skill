"""Upload an animal's emissive mask (art/pets/<id>/out/<id>_glow.png, half size) as a Decal through tools/opencloud.py,
read its image id in the map lab, and keep both in art/pets/<id>/roblox/glow.json {sha, decal, image}. Skipped when the
mask has not changed.   python3 art/pets/roblox/glow.py <id>"""
import hashlib
import json
import os
import re
import sys
import time

from PIL import Image

HERE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(HERE, "..", "..", "tools"))
import opencloud  # noqa: E402
import studio_mcp  # noqa: E402

pet = sys.argv[1]
d = os.path.join(HERE, pet, "roblox")
src = os.path.join(HERE, pet, "out", pet + "_glow.png")
im = Image.open(src).convert("L")
im = im.resize((512, 512), Image.LANCZOS).convert("RGB")
small = os.path.join(d, pet + "_glow_512.png")
im.save(small)
sha = hashlib.sha1(open(small, "rb").read()).hexdigest()
rec = os.path.join(d, "glow.json")
old = json.load(open(rec)) if os.path.exists(rec) else {}
if old.get("sha") == sha and old.get("image"):
    print("same glow", old["image"])
    raise SystemExit
for attempt in range(4):
    try:
        decal = opencloud.upload_asset(small, "Decal", pet + " glow", "Fight Bosses for Eggs: what shines on " + pet)
        break
    except Exception as e:
        print("retry", str(e)[:160])
        time.sleep(6 * (attempt + 1))
else:
    raise SystemExit("glow upload failed")
c = studio_mcp.Client()
sid = studio_mcp.studio_id(c)
dm = "Server" if "Mode: Play" in c.call("get_studio_state", {"studio_id": sid}) else "Edit"
res = c.call("execute_luau", {"code": """local m = game:GetService("InsertService"):LoadAsset(%s)
local d = m:FindFirstChildWhichIsA("Decal", true)
local t = d and d.Texture or ""
m:Destroy()
return "TEX " .. t""" % decal, "datamodel_type": dm, "studio_id": sid})
c.p.terminate()
image = re.search(r"TEX \D*(\d+)", res)
if not image:
    raise SystemExit("no image id: " + res[:200])
json.dump({"sha": sha, "decal": int(decal), "image": int(image.group(1))}, open(rec, "w"), indent=1)
print("glow", decal, "image", image.group(1))
