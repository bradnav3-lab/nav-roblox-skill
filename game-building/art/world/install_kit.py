# install_kit.py: prints the Luau that loads every uploaded pack into ReplicatedStorage.GAME_WorldKit (one Model a piece,
# parts dressed with the stud variants, meta as attributes). From Roll Up Animals.
# Run: python3 art/world/install_kit.py [pack ...] > /tmp/k.luau ; python3 tools/studio_mcp.py luau /tmp/k.luau Edit
# Then save the place: the kit is the only part of the world that lives in the place.
# Comments inside cite the reference game's build steps, BIBLE.md sections and CLAUDE.md rule numbers: they are its
# history, kept because they say why, not this game's numbering.
"""Print the Luau that loads the world's uploaded packs into the place as ReplicatedStorage.GAME_WorldKit (build step 6):
one Model per piece, its MeshParts named by their group (Wood_S4, Spin_M4 ...), dressed with the stud variants, each
Model's WorldPivot at the piece's own origin, and the piece's meta (from art/world/build/pieces.json) as attributes:
numbers as numbers, points as Vector3 (a list of points as Name1, Name2 ...). src/server/Game/Systems/World.luau builds
the world from this kit at start. Run in Edit, on the lab place or on the real one:
  python3 art/world/install_kit.py [pack ...] > /tmp/k.luau ; python3 tools/studio_mcp.py luau /tmp/k.luau Edit
Copied in method from Unbox An Animal's art/map/install_pack.py. The ids come from config/world.json, never typed."""
import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
sys.path.insert(0, os.path.join(ROOT, "art", "kit"))
import variants  # noqa: E402

ids = json.load(open(os.path.join(ROOT, "config", "world.json")))["packs"]
info = json.load(open(os.path.join(HERE, "build", "pieces.json")))
only = sys.argv[1:]


def lua_val(v):
    if isinstance(v, bool):
        return "true" if v else "false"
    if isinstance(v, (int, float)):
        return repr(float(v))
    if isinstance(v, str):
        return json.dumps(v)
    if isinstance(v, list) and len(v) in (2, 3) and all(isinstance(x, (int, float)) for x in v):
        x = list(v) + [0] * (3 - len(v))
        return "Vector3.new(%s, %s, %s)" % tuple(repr(float(a)) for a in x)
    return None


def attrs(meta):
    out = []
    for k, v in meta.items():
        key = "".join(w.capitalize() for w in k.split("_"))
        if isinstance(v, list) and v and isinstance(v[0], list):
            for i, pt in enumerate(v):
                out.append((key[:-1] if key.endswith("s") else key) + str(i + 1) + " = " + lua_val(pt))
            out.append(key.rstrip("s") + "Count = " + repr(float(len(v))))
            continue
        lv = lua_val(v)
        if lv is not None:
            out.append(key + " = " + lv)
    return "{ " + ", ".join(out) + " }"


packs = [p for p in ids if (not only or p in only) and ids[p]]  # (a pack still at 0 is not uploaded yet: skipped)
meta_lines = []
for name, v in info.items():
    if v["pack"] not in packs:
        continue
    meta = {k: x for k, x in v.items() if k not in ("boxes", "pack", "tris", "meshes", "zfights")}
    meta["tris"] = v["tris"]
    meta_lines.append("\t[%s] = %s," % (json.dumps(name), attrs(meta)))

print(variants.LUA + """
local IS, RS = game:GetService("InsertService"), game:GetService("ReplicatedStorage")
local kit = RS:FindFirstChild("GAME_WorldKit") or Instance.new("Folder")
kit.Name = "GAME_WorldKit"
kit.Parent = RS
local META = {
%s
}
local PACKS = { %s }
local report = {}
for pack, id in PACKS do
	local src = IS:LoadAsset(id)
	local fresh = {}
	local n = 0
	for _, d in src:GetDescendants() do
		if d:IsA("MeshPart") then
			local piece, group = d.Name:match("^(.-)__(.+)$")
			if piece and META[piece] then
				local m = fresh[piece]
				if not m then
					m = Instance.new("Model")
					m.Name = piece
					fresh[piece] = m
				end
				d.Name = group
				dress(d)
				for _, c in d:GetChildren() do
					if c:IsA("Motor6D") or c:IsA("SurfaceAppearance") then
						c:Destroy()
					end
				end
				d.RenderFidelity = Enum.RenderFidelity.Automatic
				d.CollisionFidelity = Enum.CollisionFidelity.Box
				d.Parent = m
				n += 1
			end
		end
	end
	src:Destroy()
	for piece, m in fresh do
		local old = kit:FindFirstChild(piece)
		if old then
			old:Destroy()
		end
		m.WorldPivot = CFrame.identity
		m:SetAttribute("Pack", pack)
		for k, v in META[piece] do
			m:SetAttribute(k, v)
		end
		m.Parent = kit
	end
	table.insert(report, pack .. " " .. n)
end
local missing = {}
for piece in META do
	if not kit:FindFirstChild(piece) then
		table.insert(missing, piece)
	end
end
return table.concat(report, ", ") .. " | pieces " .. #kit:GetChildren() .. " | missing: " .. table.concat(missing, " ")
""" % ("\n".join(meta_lines), ", ".join("%s = %d" % (p, ids[p]) for p in packs)))
