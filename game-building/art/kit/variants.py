# variants.py: the stud MaterialVariants (GAME_Studs, GAME_Studs2, GAME_Studs4, GAME_StudsMetal*) and the dress()
# function as a Luau string every install script prints first. From Roll Up Animals. The only asset ids in it are the
# public stud tile and its normal map, which every game may use.
# Comments inside cite the reference game's build steps, BIBLE.md sections and CLAUDE.md rule numbers: they are its
# history, kept because they say why, not this game's numbering.
"""The shared stud MaterialVariants, as Luau (used by every install script). Copied from Unbox An Animal's
art/kit/variants.py (build step 6, 2026-12-11) and changed: Unbox's own roughness, metalness and glow textures are its
game's assets (CLAUDE.md rule 5), so the variants here use only the public stud tile, the one asset every game shares.
Its crystal and bright looks needed those textures and are left out; a glowing part is Neon (tag N), which bible 8
keeps for what has earned it. Tags, at the end of a mesh's name: S1 S2 S4 studs one, a half or a quarter of a stud
across; M1 M2 M4 the same on metal; N neon; P plain smooth plastic."""
STUD_C, STUD_N = "rbxassetid://10509831729", "rbxassetid://10509831753"  # the public stud tile (CLAUDE.md rule 5)
LUA = f"""
local MS = game:GetService("MaterialService")
local STUD_C, STUD_N = "{STUD_C}", "{STUD_N}" -- the public stud tile
local function variant(name, props)
	local v = MS:FindFirstChild(name) or Instance.new("MaterialVariant")
	v.Name = name
	for k, x in props do (v :: any)[k] = x end
	v.Parent = MS
	return v
end
for n, tile in {{ [""] = 1, ["2"] = 0.5, ["4"] = 0.25 }} do
	variant("GAME_Studs" .. n, {{ BaseMaterial = Enum.Material.Plastic, ColorMap = STUD_C, NormalMap = STUD_N, StudsPerTile = tile }})
	variant("GAME_StudsMetal" .. n, {{ BaseMaterial = Enum.Material.Metal, ColorMap = STUD_C, NormalMap = STUD_N, StudsPerTile = tile }})
end
local LOOK = {{
	S1 = {{ Enum.Material.Plastic, "GAME_Studs" }}, S2 = {{ Enum.Material.Plastic, "GAME_Studs2" }}, S4 = {{ Enum.Material.Plastic, "GAME_Studs4" }},
	M1 = {{ Enum.Material.Metal, "GAME_StudsMetal" }}, M2 = {{ Enum.Material.Metal, "GAME_StudsMetal2" }}, M4 = {{ Enum.Material.Metal, "GAME_StudsMetal4" }},
	N = {{ Enum.Material.Neon, "" }}, P = {{ Enum.Material.SmoothPlastic, "" }},
}}
local function dress(p)
	local tag = p.Name:match("_(%w+)$") or p.Name:match("_(%w+)%.%d+$") or "S4"
	local l = LOOK[tag] or LOOK.S4
	p.Color, p.Material, p.MaterialVariant = Color3.new(1, 1, 1), l[1], l[2]
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.Massless = true, false, false, false, true
	p.CastShadow = tag ~= "N"
end
"""
