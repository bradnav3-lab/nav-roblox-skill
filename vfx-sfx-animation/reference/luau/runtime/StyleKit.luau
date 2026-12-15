--!strict
-- The fighting styles' shared pieces (the styles and ranged overhaul, 2026-11-11; docs/STYLES_RANGED_OVERHAUL.md):
-- which look and drama tier a style has, and the context a style module (src/client/Styles/<Style>.luau) draws its
-- punches and moves with. The screen grammar (cues, punches, rings, charge glow) is ArtKit's: a style Ctx is an
-- ArtKit.Ctx with more fields. Deliberately small: each style's shapes live in its own module, never here.

local ArtKit = require(script.Parent.ArtKit)
local FX = require(script.Parent.FX)
local StyleLooks = require(script.Parent.StyleLooks)

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local CombatRules = require(Shared.CombatRules)

export type Look = StyleLooks.Look

-- A style move's context: ArtKit's (model, spec, dir, point, late, mine, pal = the style's palette) plus the style.
-- spec.move is "m1" (spec.index 1 to 4, spec.finisher on the last) or "z" / "x" / "c" (spec.id names the move).
export type Ctx = ArtKit.Ctx & {
	style: string, -- the style id
	tier: number, -- its drama tier: 1 Common, 2 Uncommon, 3 Rare, 4 Legendary, 5 Mythical
	look: Look,
}

local StyleKit = {}

StyleKit.look = StyleLooks.of

function StyleKit.tier(style: string?): number
	return StyleLooks.of(style).tier
end

-- The context a style module draws a punch or a move with.
function StyleKit.ctx(
	model: Model,
	spec: CombatRules.Spec,
	aim: Vector3,
	point: Vector3,
	late: number
): Ctx
	local look = StyleLooks.of(spec.item)
	return {
		model = model,
		spec = spec,
		dir = ArtKit.flat(aim),
		point = point,
		late = late,
		mine = FX.isMine(model),
		pal = look.pal,
		style = spec.item,
		tier = look.tier,
		look = look,
	}
end

-- A value per drama tier: StyleKit.by(c.tier, common, uncommon, rare, legendary). Mythical reads the last.
function StyleKit.by<V>(tier: number, ...: V): V
	local n = select("#", ...)
	return (select(math.clamp(tier, 1, n), ...))
end

-- The striking limb (a body part by name: "RightHand", "LeftFoot", "RightLowerArm"...), or nil.
function StyleKit.limb(c: Ctx, name: string): BasePart?
	return FX.partOf(c.model, name)
end

-- The style move `id` as this client's spec (a victim's screen only knows the move's id), or nil.
function StyleKit.specOf(style: string, id: string?): CombatRules.Spec?
	if not id or id == "" or id == "m1" then
		return nil
	end
	for _, letter in { "z", "x", "c", "v" } do
		local s = CombatRules.spec("style", style, letter, 1)
		if s and s.id == id then
			return s
		end
	end
	return nil
end

return StyleKit
