--!strict
-- Every fighting style's own look (the styles and ranged overhaul, 2026-11-11; docs/STYLES_RANGED_OVERHAUL.md).
-- the owner: "I need all the styles to have different animations and vfx for the regular punches", and "the rarer the
-- style the more dramatic the special moves". Styles have no rarity (all six are the bible's Base tier), so `tier`
-- is the drama ladder he approved, by how hard the style is to get: Brawler 1 (Common), Iron Palm and Crane Wing 2
-- (Uncommon), Ember Fist and River Fist 3 (Rare), Vital Strike 4 (Legendary). The Sea 2 upgrades and the final styles
-- go above that when they are built. pal tints the style's trail and its hit (core = the flash, mid = the body,
-- edge = the shadowed end); garnish names the real-3D thing its strikes throw. Style modules (src/client/Styles)
-- build every punch and every move from the same palette and garnish, so a style reads as itself from its jab to
-- its C.

local T = require(script.Parent.FXTemplates)

export type Garnish =
	"air" -- raw displaced air and street dust (the Brawler)
	| "dust" -- heavy palm shockwaves, dust and grit off the ground (Iron Palm)
	| "feather" -- light crescents of air and pale down that drifts (Crane Wing)
	| "ember" -- sparks and real licks of flame (Ember Fist)
	| "water" -- real water thrown off the hands (River Fist)
	| "needle" -- thin precise flashes and pressure-point marks (Vital Strike)

export type Look = {
	pal: T.Palette,
	garnish: Garnish,
	-- the colour of the style's Neon pieces, at the half brightness Neon needs (docs/arts/meteor.md)
	neon: Color3,
	tier: number, -- the drama ladder: 1 Common to 5 Mythical
}

local function look(
	tier: number,
	core: string,
	mid: string,
	edge: string,
	garnish: Garnish,
	neon: string
): Look
	return {
		pal = {
			core = Color3.fromHex(core),
			mid = Color3.fromHex(mid),
			edge = Color3.fromHex(edge),
		},
		garnish = garnish,
		neon = Color3.fromHex(neon),
		tier = tier,
	}
end

local StyleLooks = {}

StyleLooks.default = look(1, "#FFFFFF", "#F2E6CF", "#B89F7A", "air", "#7F7566")

local LOOKS: { [string]: Look } = {
	brawler = StyleLooks.default,
	iron_palm = look(2, "#FFF6E0", "#D9B36A", "#7A5A2A", "dust", "#75602F"),
	crane_wing = look(2, "#FFFFFF", "#CFEAFF", "#7FA8D9", "feather", "#5F7E99"),
	ember_fist = look(3, "#FFF3D0", "#FF8A2E", "#C2321A", "ember", "#8A4318"),
	river_fist = look(3, "#F0FCFF", "#4EC3E8", "#1E6FB0", "water", "#22657F"),
	vital_strike = look(4, "#FFFFFF", "#C9A6FF", "#6A3FD0", "needle", "#5B46A0"),
}

function StyleLooks.of(style: string?): Look
	return if style then LOOKS[style] or StyleLooks.default else StyleLooks.default
end

return StyleLooks
