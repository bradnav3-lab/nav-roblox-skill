--!strict
-- Every blade's own look (the blades overhaul, 2026-11-10; docs/BLADES_OVERHAUL.md). The owner: the regular hits keep
-- their clips, "but have like a different color gleam or a little vfx coming off of it for the different swords".
-- pal tints the blade's trail and its hit (core = the flash, mid = the gleam, edge = the shadowed end); garnish names
-- the little real-3D thing the swing sheds and the hit throws (BladeKit draws each kind). Class modules
-- (src/client/Blades) build their moves' bigger looks from the same palette and garnish, so a sword reads as itself
-- from its M1 to its Z.

local T = require(script.Parent.FXTemplates)

export type Garnish =
	"glint" -- clean steel: a white glint off the tip (the Iron Jian, as approved)
	| "rust" -- rust flakes and dull orange sparks
	| "splinter" -- wood splinters and salt spray
	| "leaf" -- thin green bamboo slivers
	| "twin" -- quick paired silver sparks
	| "coral" -- coral flecks and small bubbles
	| "bronze" -- warm bronze sparks
	| "wind" -- slivers of air
	| "dust" -- a blunt puff of dust (the staff doesn't cut)
	| "rings" -- small gold rings that spin off and ring
	| "drops" -- real sea-water drops
	| "frost" -- clear ice chips and cold mist
	| "lantern" -- warm motes of lantern light
	| "arcs" -- small blue-white electric arcs
	| "moon" -- pale motes of moonlight that hang
	| "spray" -- heavy sea spray and drops

export type Look = {
	pal: T.Palette,
	garnish: Garnish,
	-- the colour of the blade's Neon pieces in its moves, at the half brightness Neon needs (docs/arts/meteor.md)
	neon: Color3,
}

local function look(core: string, mid: string, edge: string, garnish: Garnish, neon: string): Look
	return {
		pal = {
			core = Color3.fromHex(core),
			mid = Color3.fromHex(mid),
			edge = Color3.fromHex(edge),
		},
		garnish = garnish,
		neon = Color3.fromHex(neon),
	}
end

local BladeLooks = {}

BladeLooks.default = look("#FFFFFF", "#D6E2F0", "#7D8CA3", "glint", "#6E7887")

local LOOKS: { [string]: Look } = {
	-- Common
	iron_jian = BladeLooks.default,
	rusty_dao = look("#FFE9D2", "#E08A4A", "#7A3B1C", "rust", "#7A4420"),
	driftwood_machete = look("#F2FFF6", "#A9D8C0", "#5C7A68", "splinter", "#4F6E5E"),
	bamboo_spear = look("#F6FFD9", "#B4D96A", "#5E8A2E", "leaf", "#56702A"),
	twin_daggers = look("#FFFFFF", "#CFC8F2", "#6E63A8", "twin", "#655E82"),
	-- Uncommon
	coral_rapier = look("#FFF1EE", "#FF8E86", "#C24A5E", "coral", "#8A3F3C"),
	hook_swords = look("#FFF3D6", "#E0A64E", "#8A5A1E", "bronze", "#7A561F"),
	glaive = look("#F0FFFC", "#8FD9CF", "#3E8A86", "wind", "#3F716C"),
	bo_staff = look("#FFF4E0", "#D9A866", "#8A5E2E", "dust", "#70542E"),
	nine_ring_saber = look("#FFF8D6", "#FFCF4A", "#B07A14", "rings", "#8A6A1C"),
	-- Rare
	coral_cutlass = look("#EFFFFF", "#3FD9D0", "#FF7E7A", "drops", "#1E7A76"),
	frostfang = look("#FFFFFF", "#8FD4FF", "#3E78C8", "frost", "#3F6E8A"),
	lighthouse_halberd = look("#FFFBE6", "#FFD36A", "#D9822E", "lantern", "#8A6E2E"),
	storm_pike = look("#FFFFFF", "#7FB6FF", "#5A4EE0", "arcs", "#3A5A8F"),
	frost_sickle = look("#FFFFFF", "#B6F0FF", "#5AA6D9", "frost", "#56808A"),
	-- Legendary
	moonsteel_blade = look("#F4F2FF", "#AEB6FF", "#6A6FF0", "moon", "#5058B8"),
	tidebreaker = look("#F2FBFF", "#3E9BE8", "#1B4E9E", "spray", "#1F4E7A"),
}

function BladeLooks.of(item: string?): Look
	return if item then LOOKS[item] or BladeLooks.default else BladeLooks.default
end

return BladeLooks
