# Skill copy: Reads an uploaded model's bones out of the animal lab into roblox/rest.json.
# From Roll Up Animals (its animal pipeline began in Unbox An Animal, which took it from Steal a Ride).
# Run: python3 art/animals/roblox/rest.py <id> [Edit|Server]   (hold tools/studio_lock.sh; needs tools/studio_mcp.py)
# Comments below cite the reference game's own BIBLE.md, CLAUDE.md, docs and build steps; the rules they stand
# for are in this skill's manual/14-models-block.md, 15-models-meshy.md and 16-studs-color-texture.md.
"""Read an uploaded animal's rest bones out of Studio (what art/animals/roblox/to_roblox_pet.py converts the clips
against). Steal a Ride's tools/dump_rest.py, pointed at the animal lab (art/lab/animal_lab.rbxlx), never the real place.

  python3 art/animals/roblox/rest.py <id> [Edit|Server]

Loads art/animals/<id>/roblox/model_id with InsertService:LoadAsset, prints the model's tree, writes
art/animals/<id>/roblox/rest.json and destroys the loaded copy. Pass Server while the lab is in a playtest."""
import json
import os
import sys

HERE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ROOT = os.path.dirname(os.path.dirname(HERE))
sys.path.insert(0, os.path.join(ROOT, "tools"))
import studio_mcp  # noqa: E402

LUAU = r'''
local HttpService = game:GetService("HttpService")
local m = game:GetService("InsertService"):LoadAsset(%d)
local out = { "PlaceId " .. game.PlaceId }
local function walk(i, d)
	for _, c in i:GetChildren() do
		local extra = ""
		if c:IsA("BasePart") then extra = " size=" .. tostring(c.Size) end
		if c:IsA("SurfaceAppearance") then extra = " color=" .. c.ColorMap .. " normal=" .. c.NormalMap end
		if not c:IsA("Bone") and not c:IsA("CFrameValue") then
			table.insert(out, string.rep("  ", d) .. c.ClassName .. " " .. c.Name .. extra)
		end
		walk(c, d + 1)
	end
end
walk(m, 0)
local part = m:FindFirstChildWhichIsA("MeshPart", true)
local function cf(c) return { c:GetComponents() } end
local bones = {}
for _, b in part:GetDescendants() do
	if b:IsA("Bone") then
		table.insert(bones, { name = b.Name, parent = b.Parent.Name, cf = cf(b.CFrame),
			obj = cf(part.CFrame:ToObjectSpace(b.WorldCFrame)) })
	end
end
local size = { part.Size.X, part.Size.Y, part.Size.Z }
m:Destroy()
return table.concat(out, "\n") .. "\nNBONES " .. #bones .. "\nJSON "
	.. HttpService:JSONEncode({ part = part.Name, size = size, partcf = cf(CFrame.new()), bones = bones })
'''


def lab_id(c):
    for st in json.loads(c.call("list_roblox_studios", {}))["studios"]:
        if str(st.get("name", "")).startswith("animal_lab"):
            return st["id"]
    # READ_IN_PLACE=1 (2026-12-05: the lab would not open): the copy is loaded and destroyed without ever being parented, so it
    # never enters the place; only then is the real place's Studio used, and only for this read
    if os.environ.get("READ_IN_PLACE") == "1":
        return studio_mcp.studio_id(c)
    raise SystemExit("the animal lab is not open (art/lab/animal_lab.rbxlx)")


if __name__ == "__main__":
    pet = sys.argv[1]
    dm = sys.argv[2] if len(sys.argv) > 2 else "Edit"
    d = os.path.join(HERE, pet, "roblox")
    c = studio_mcp.Client()
    res = c.call("execute_luau", {"code": LUAU % int(open(os.path.join(d, "model_id")).read().strip()),
                                  "datamodel_type": dm, "studio_id": lab_id(c)})
    c.p.terminate()
    if "JSON " not in res:
        raise SystemExit(res)
    head, js = res.split("JSON ", 1)
    print(head.strip())
    data = json.JSONDecoder().raw_decode(js.strip())[0]
    json.dump(data, open(os.path.join(d, "rest.json"), "w"))
    print("wrote rest.json:", len(data["bones"]), "bones, part", data["part"], "size", [round(v, 2) for v in data["size"]])
