--!strict
-- Every ranged weapon's own look (the styles and ranged overhaul, 2026-11-11; docs/STYLES_RANGED_OVERHAUL.md).
-- the owner: every ranged weapon gets a different animation and effect for its regular shots, "and the rarer the
-- weapon the more dramatic looking vfx". pal tints the weapon's release, its shot's trail and its hit (core = the
-- flash, mid = the body, edge = the shadowed end); shot names what really flies (each class module builds that
-- body in real 3D); garnish names the little real-3D thing the release sheds and the hit throws. Class modules
-- (src/client/Ranged) build the moves' bigger looks from the same palette and garnish, so a weapon reads as itself
-- from its regular shot to its X.

local T = require(script.Parent.FXTemplates)

export type Shot =
	"stone" -- a slingshot's round stone
	| "knife" -- a thrown knife, spinning end over end, that sticks where it lands
	| "boomerang" -- a wooden boomerang, spinning flat on a curving path
	| "chakram" -- a steel ring, spinning flat and ringing
	| "arrow" -- a fletched arrow that sticks and quivers
	| "bolt" -- a short heavy crossbow bolt
	| "rocket" -- a firework rocket with a spark trail that bursts

export type Garnish =
	"grit" -- stone chips and dust
	| "steel" -- small bright steel sparks
	| "wood" -- wood chips and a whirl of air
	| "ring" -- a thin gold ring of light that sings off the steel
	| "fletch" -- loose feather barbs and a snap of air off the string
	| "iron" -- hot iron sparks and a kick of smoke off the stock
	| "firework" -- coloured sparks, glitter and smoke

export type Look = {
	pal: T.Palette,
	shot: Shot,
	garnish: Garnish,
	-- the colour of the weapon's Neon pieces, at the half brightness Neon needs (docs/arts/meteor.md)
	neon: Color3,
}

local function look(
	core: string,
	mid: string,
	edge: string,
	shot: Shot,
	garnish: Garnish,
	neon: string
): Look
	return {
		pal = {
			core = Color3.fromHex(core),
			mid = Color3.fromHex(mid),
			edge = Color3.fromHex(edge),
		},
		shot = shot,
		garnish = garnish,
		neon = Color3.fromHex(neon),
	}
end

local RangedLooks = {}

RangedLooks.default = look("#FFFFFF", "#EBE4D2", "#96806A", "stone", "grit", "#7A7264")

local LOOKS: { [string]: Look } = {
	-- Common
	slingshot = RangedLooks.default,
	throwing_knives = look("#FFFFFF", "#D2DCEC", "#6E7C96", "knife", "steel", "#6A7486"),
	-- Uncommon
	hunting_bow = look("#FBFFE8", "#B9D97A", "#5F7A34", "arrow", "fletch", "#5C7038"),
	boomerang = look("#FFF4DC", "#E0A85A", "#8A5524", "boomerang", "wood", "#75552A"),
	chakram = look("#FFFBE0", "#FFD45A", "#B8801E", "chakram", "ring", "#8A6C22"),
	-- Rare
	repeater_crossbow = look("#FFF1E0", "#FF9A4A", "#9A3A1E", "bolt", "iron", "#8A4A20"),
	firework_launcher = look("#FFFFFF", "#FF5AA0", "#5A6AFF", "rocket", "firework", "#8A3A6A"),
}

function RangedLooks.of(item: string?): Look
	return if item then LOOKS[item] or RangedLooks.default else RangedLooks.default
end

return RangedLooks
