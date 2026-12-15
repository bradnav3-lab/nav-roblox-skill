--!strict
-- The ranged weapons' shared pieces (the styles and ranged overhaul, 2026-11-11;
-- docs/STYLES_RANGED_OVERHAUL.md): which look and rarity tier a held ranged weapon has, and the contexts a class
-- module (src/client/Ranged/<Class>.luau) draws its shots and moves with. The screen grammar (cues, punches, rings,
-- charge glow) is ArtKit's: a ranged Ctx is an ArtKit.Ctx with more fields. Deliberately small: each class's shapes
-- live in its own module, never here.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ArtKit = require(script.Parent.ArtKit)
local FX = require(script.Parent.FX)
local RangedLooks = require(script.Parent.RangedLooks)

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CombatRules = require(Shared.CombatRules)
local EconomyConfig = require(Shared.EconomyConfig)

export type Look = RangedLooks.Look

-- A ranged move's context: ArtKit's (model, spec, dir, point, late, mine, pal = the weapon's palette) plus the
-- weapon. spec.move is "m1" (the regular shot) or "z" / "x" (spec.id names the move); spec.projectile carries a
-- shot's speed, radius, shots and spacing (a volley's shots leave at spec.hitAt + (i - 1) * spacing).
export type Ctx = ArtKit.Ctx & {
	item: string, -- the weapon id
	class: string, -- its weapon class: thrown, bow, crossbow, launcher
	tier: number, -- 1 Common, 2 Uncommon, 3 Rare, 4 Legendary, 5 Mythical
	look: Look,
	held: Model?, -- the held weapon's model (welded to the LEFT hand; nil for a fighter holding nothing)
}

-- A shot in flight (PowerFX.projectile hands it to the class module's `flight`): CombatFX moves `part` every frame,
-- its -Z along the flight; the module hangs the shot's real body and trail on it.
export type Flight = {
	move: string, -- "m1" or the skill's move id ("rapid_volley", "charged_shot", "rocket"...)
	item: string,
	class: string,
	tier: number,
	look: Look,
	d: number, -- the hit radius x 2: draw the shot's body about this big (never smaller than it reads)
	part: BasePart,
	owner: Instance?, -- the shooter
	mine: boolean, -- this player's own shot (always drawn in full)
	others: boolean, -- someone else's: FX.others is already set while flight runs; set it again in later callbacks
}

local RangedKit = {}

-- The ranged weapon id a fighter holds ("" when none or when it is a blade): the server names it on the held model.
function RangedKit.item(model: Instance?): string
	local held = model and model:FindFirstChild("EB_Weapon")
	local item = held and held:GetAttribute("EB_Item")
	if type(item) == "string" and type((EconomyConfig.ranged :: any)[item]) == "table" then
		return item
	end
	return ""
end

function RangedKit.class(item: string): string
	local w = (EconomyConfig.ranged :: any)[item]
	return if type(w) == "table" and type(w.class) == "string" then w.class else ""
end

-- 1 Common to 5 Mythical (1 for anything unknown).
function RangedKit.tier(item: string): number
	local w = (EconomyConfig.ranged :: any)[item]
	local rarity = if type(w) == "table" then w.rarity else nil
	local at = table.find(EconomyConfig.rarities.order :: { string }, rarity)
	return at or 1
end

RangedKit.look = RangedLooks.of

function RangedKit.held(model: Instance?): Model?
	local held = model and model:FindFirstChild("EB_Weapon")
	return if held and held:IsA("Model") then held else nil
end

-- The context a class module draws a shot's release or a move with.
function RangedKit.ctx(
	model: Model,
	spec: CombatRules.Spec,
	aim: Vector3,
	point: Vector3,
	late: number
): Ctx
	local item = if spec.item ~= "" then spec.item else RangedKit.item(model)
	local look = RangedLooks.of(item)
	return {
		model = model,
		spec = spec,
		dir = ArtKit.flat(aim),
		point = point,
		late = late,
		mine = FX.isMine(model),
		pal = look.pal,
		item = item,
		class = RangedKit.class(item),
		tier = RangedKit.tier(item),
		look = look,
		held = RangedKit.held(model),
	}
end

-- A value per rarity tier: RangedKit.by(c.tier, common, uncommon, rare, legendary). Mythical reads the last.
function RangedKit.by<V>(tier: number, ...: V): V
	local n = select("#", ...)
	return (select(math.clamp(tier, 1, n), ...))
end

-- Where the held weapon is right now (the middle of its model), else the left hand, else the chest: where a
-- release is drawn from. Read it inside the cue, on the release frame, never at the cast's start.
function RangedKit.muzzle(c: Ctx): Vector3
	local held = c.held
	if held and held.Parent then
		local cf = held:GetBoundingBox()
		return cf.Position
	end
	local hand = FX.partOf(c.model, "LeftHand")
	return if hand then hand.Position else ArtKit.chest(c)
end

-- Where the server starts a shot: 1.2 studs over the root, 2 ahead (Combat's projectile origin). A release drawn
-- at the muzzle should send its air toward here so it meets the flight.
function RangedKit.origin(c: Ctx): Vector3
	local r = ArtKit.root(c)
	local at = if r then r.Position else c.point
	return at + Vector3.new(0, 1.2, 0) + c.dir * 2
end

-- The ranged move `id` as this client's spec for `item` (a victim's screen only knows the move's id), or nil.
function RangedKit.specOf(item: string, id: string?): CombatRules.Spec?
	if not id or id == "" then
		return nil
	end
	if id == "m1" then
		return CombatRules.spec("ranged", item, "m1", 1)
	end
	for _, letter in { "z", "x", "c" } do
		local s = CombatRules.spec("ranged", item, letter, 1)
		if s and s.id == id then
			return s
		end
	end
	return nil
end

return RangedKit
