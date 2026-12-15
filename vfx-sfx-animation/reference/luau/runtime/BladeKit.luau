--!strict
-- The blades' shared pieces (the blades overhaul, 2026-11-10; docs/BLADES_OVERHAUL.md): which look and rarity tier a
-- held blade has, the little twist every regular hit gets (the blade's own gleam colour and a small real-3D garnish
-- off the swing and the hit), and the context a class module (src/client/Blades/<Class>.luau) draws its moves with.
-- The screen grammar (cues, punches, rings, charge glow) is ArtKit's: a blade Ctx is an ArtKit.Ctx with more fields.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ArtKit = require(script.Parent.ArtKit)
local BladeLooks = require(script.Parent.BladeLooks)
local FX = require(script.Parent.FX)
local VolumeFX = require(script.Parent.VolumeFX)
local WaterFX = require(script.Parent.WaterFX)

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CombatRules = require(Shared.CombatRules)
local EconomyConfig = require(Shared.EconomyConfig)
local WeaponAssets = require(Shared.WeaponAssets)

export type Look = BladeLooks.Look

-- A blade move's context: ArtKit's (model, spec, dir, point, late, mine, pal = the blade's palette) plus the blade.
export type Ctx = ArtKit.Ctx & {
	item: string, -- the blade id
	class: string, -- its weapon class
	tier: number, -- 1 Common, 2 Uncommon, 3 Rare, 4 Legendary, 5 Mythical
	look: Look,
	blade: BasePart?, -- the right hand's blade (its line runs along its -Z: guard at +1.7, tip at -1.8)
	offBlade: BasePart?, -- the left hand's, for dual classes
}

local BladeKit = {}

BladeKit.GUARD = Vector3.new(0, 0, 1.7)
BladeKit.TIP = Vector3.new(0, 0, -1.8)

local WHITE = Color3.new(1, 1, 1)

-- ------------------------------------------------------------------ which blade

-- The blade id a fighter holds ("" when none): the server names it on the held model.
function BladeKit.item(model: Instance?): string
	local held = model and model:FindFirstChild("EB_Weapon")
	local item = held and held:GetAttribute("EB_Item")
	return if type(item) == "string" then item else ""
end

function BladeKit.class(item: string): string
	local w = (EconomyConfig.blades :: any)[item]
	return if type(w) == "table" and type(w.class) == "string" then w.class else ""
end

-- 1 Common to 5 Mythical (1 for anything unknown).
function BladeKit.tier(item: string): number
	local w = (EconomyConfig.blades :: any)[item]
	local rarity = if type(w) == "table" then w.rarity else nil
	local at = table.find(EconomyConfig.rarities.order :: { string }, rarity)
	return at or 1
end

BladeKit.look = BladeLooks.of

-- The held blade parts: the right hand's, then the left's for dual classes.
function BladeKit.parts(model: Instance): (BasePart?, BasePart?)
	local held = model:FindFirstChild("EB_Weapon")
	if not held then
		return nil, nil
	end
	local main: BasePart? = nil
	local off: BasePart? = nil
	for _, ch in held:GetChildren() do
		if ch.Name == "Blade" and ch:IsA("BasePart") then
			if not main then
				main = ch
			elseif not off then
				off = ch
			end
		end
	end
	return main, off
end

-- The context a class module draws a move with.
function BladeKit.ctx(
	model: Model,
	spec: CombatRules.Spec,
	aim: Vector3,
	point: Vector3,
	late: number
): Ctx
	local item = spec.item
	local look = BladeLooks.of(item)
	local main, off = BladeKit.parts(model)
	return {
		model = model,
		spec = spec,
		dir = ArtKit.flat(aim),
		point = point,
		late = late,
		mine = FX.isMine(model),
		pal = look.pal,
		item = item,
		class = BladeKit.class(item),
		tier = BladeKit.tier(item),
		look = look,
		blade = main,
		offBlade = off,
	}
end

-- A value per rarity tier: BladeKit.by(c.tier, common, uncommon, rare, legendary). Mythical reads the last.
function BladeKit.by<V>(tier: number, ...: V): V
	local n = select("#", ...)
	return (select(math.clamp(tier, 1, n), ...))
end

-- Where the held weapon's cutting length really lies, in the Blade part's space: (guard end, far end). The Blade
-- part is a 3.6-stud sword's line (Weapons.luau welds it 2.65 ahead of the hand); a spear's head is 2.5 studs past
-- its end and a dagger stops short of it, so the ends are read from the held mesh's baked size (WeaponAssets). At
-- most the outer 3.5 studs trail: a pole trails at its head, not from the fist.
local HAND_TO_BLADE = 2.65
local endsOf: { [string]: { Vector3 } } = {}
function BladeKit.ends(blade: BasePart?): (Vector3, Vector3)
	local held = blade and blade.Parent
	if not held then
		return BladeKit.GUARD, BladeKit.TIP
	end
	for _, ch in held:GetChildren() do
		local id = string.match(ch.Name, "^Weapon_(.+)$")
		if id then
			local cached = endsOf[id]
			if not cached then
				local info = WeaponAssets.weapons[id]
				if not info then
					break
				end
				local far = info.center[3] - info.size[3] / 2 + HAND_TO_BLADE
				local near = info.center[3] + info.size[3] / 2 + HAND_TO_BLADE
				cached = { Vector3.new(0, 0, math.min(far + 3.5, near)), Vector3.new(0, 0, far) }
				endsOf[id] = cached
			end
			return cached[1], cached[2]
		end
	end
	return BladeKit.GUARD, BladeKit.TIP
end

-- The blade's far end in the world now (nil without a blade).
function BladeKit.tip(blade: BasePart?): Vector3?
	if not (blade and blade.Parent) then
		return nil
	end
	local _, tip = BladeKit.ends(blade)
	return blade.CFrame:PointToWorldSpace(tip)
end

-- ------------------------------------------------------------------ the garnish (small, real 3D, cheap)

-- One small shed of the blade's garnish at `p`, thrown along `v` (studs/s). n = how many pieces; big = a hit's
-- burst instead of a swing's shed. Everything here is `minor`: it gives way to real hits when budgets fill.
local function shed(look: Look, p: Vector3, v: Vector3, n: number, big: boolean)
	local pal = look.pal
	local g = look.garnish
	local dir = if v.Magnitude > 0.1 then v.Unit else Vector3.yAxis
	local speed = math.max(v.Magnitude, 6)
	local s = if big then 1.5 else 1
	local function sparks(color: Color3, size: number, life: number, rise: number)
		for _ = 1, n do
			VolumeFX.puff({
				at = p,
				vel = (dir + VolumeFX.dir(0.2) * 0.8) * speed * (0.5 + math.random() * 0.6),
				size = size * s,
				toSize = size * 0.2,
				life = life * (0.8 + math.random() * 0.4),
				colors = { WHITE, color, color },
				alpha = { 0, 0.1, 1 },
				rise = rise,
				drag = 3,
				minor = true,
			})
		end
	end
	local function chips(color: Color3, material: Enum.Material, size: number, solid: boolean)
		WaterFX.chunks({
			at = p,
			dir = dir,
			speed = speed * 0.7,
			count = n,
			size = size * s,
			spread = 0.6,
			color = color,
			material = material,
			rest = 0.5,
			solid = solid,
			minor = true,
		})
	end
	local function drops(color: Color3, size: number)
		WaterFX.drops({
			at = p,
			dir = dir,
			speed = speed * 0.8,
			count = n,
			size = size * s,
			spread = 0.5,
			color = color,
			life = 0.9,
			quiet = true,
		})
	end
	if g == "glint" then
		sparks(look.neon, 0.22, 0.14, 0)
	elseif g == "rust" then
		chips(pal.edge, Enum.Material.CorrodedMetal, 0.22, true)
		sparks(look.neon, 0.2, 0.2, -30)
	elseif g == "splinter" then
		chips(Color3.fromHex("#B89A6E"), Enum.Material.Wood, 0.3, true)
		drops(pal.mid, 0.25)
	elseif g == "leaf" then
		chips(pal.mid, Enum.Material.SmoothPlastic, 0.3, true)
	elseif g == "twin" then
		sparks(look.neon, 0.18, 0.12, 0)
		sparks(look.neon, 0.18, 0.12, 0)
	elseif g == "coral" then
		chips(pal.mid, Enum.Material.SmoothPlastic, 0.2, true)
		drops(pal.core, 0.22)
	elseif g == "bronze" then
		sparks(look.neon, 0.24, 0.22, -40)
	elseif g == "wind" then
		-- thin quick slivers of pale air torn off the edge (glass puffs read as soap bubbles: the first look)
		for _ = 1, n do
			local d = (dir + VolumeFX.dir(0.1) * 0.35).Unit
			FX.mesh("fx_shard", {
				cf = CFrame.lookAt(p, p + d) * CFrame.Angles(-math.pi / 2, 0, 0),
				toCF = CFrame.lookAt(p + d * speed * 0.12, p + d * (speed * 0.12 + 1))
					* CFrame.Angles(-math.pi / 2, 0, 0),
				size = Vector3.new(0.07, 1.1, 0.07) * s,
				toSize = Vector3.new(0.03, 2.2, 0.03) * s,
				color = pal.core,
				material = Enum.Material.Neon,
				t = 0.35,
				life = 0.14,
				ease = "out",
			})
		end
	elseif g == "dust" then
		-- grit and wood dust knocked loose that falls (hanging puffs read as grey balloons: the first look)
		chips(pal.edge, Enum.Material.Sand, 0.16, true)
		chips(pal.mid, Enum.Material.Wood, 0.14, true)
	elseif g == "rings" then
		for _ = 1, math.max(1, n // 2) do
			FX.mesh("fx_ring", {
				cf = CFrame.new(p)
					* CFrame.Angles(math.random() * math.pi, math.random() * math.pi, 0),
				size = Vector3.new(0.5, 0.08, 0.5) * s,
				toSize = Vector3.new(0.7, 0.08, 0.7) * s,
				color = pal.mid,
				material = Enum.Material.Metal,
				reflectance = 0.4,
				t = 0,
				fadeAt = 0.7,
				life = 0.45,
				vel = (dir + VolumeFX.dir(0.5)) * speed * 0.45,
				grav = 60,
				tumble = Vector3.new(14, 9, 0),
			})
		end
		sparks(look.neon, 0.18, 0.15, 0)
	elseif g == "drops" then
		drops(pal.mid, 0.34)
	elseif g == "frost" then
		chips(pal.mid, Enum.Material.Glass, 0.3, false)
		sparks(look.neon, 0.16, 0.25, 4)
	elseif g == "lantern" then
		sparks(look.neon, 0.26, 0.45, 14)
	elseif g == "arcs" then
		sparks(look.neon, 0.2, 0.1, 0)
		if big then
			-- a short jagged run of sparks leaping off the hit
			local q = p
			for _ = 1, 4 do
				q += (dir + VolumeFX.dir(0.2) * 1.4) * 0.6
				VolumeFX.puff({
					at = q,
					size = 0.34,
					toSize = 0.1,
					life = 0.12,
					colors = { WHITE, look.neon },
					alpha = { 0, 1 },
					minor = true,
				})
			end
		end
	elseif g == "moon" then
		for _ = 1, n do
			VolumeFX.puff({
				at = p + VolumeFX.dir(0.5) * 0.4,
				vel = dir * speed * 0.08,
				size = 0.2 * s,
				toSize = 0.08,
				life = 0.7 + math.random() * 0.4,
				colors = { WHITE, look.neon },
				alpha = { 0, 0.2, 1 },
				drag = 2,
				minor = true,
			})
		end
	elseif g == "spray" then
		drops(pal.mid, 0.42)
		drops(pal.core, 0.25)
	end
end

BladeKit.shed = shed

-- ------------------------------------------------------------------ the regular hit's twist

-- The swing: the trail takes the blade's gleam, and the tip sheds its garnish through the cut. Called where the
-- old steel trail was (CombatFX.bladeCut) for each cut's window; `life` is the trail's ribbon life.
function BladeKit.swing(
	blade: BasePart,
	item: string,
	seconds: number,
	life: number,
	finisher: boolean,
	detail: number
)
	local look = BladeLooks.of(item)
	local tier = BladeKit.tier(item)
	-- the gleam is drawn richer than the palette's mid (the trail is half see-through and fades to white at its
	-- head, so a pale mid read as the same steel fan on every blade: the first Studio look, 2026-11-10)
	local h, sat, v = look.pal.mid:ToHSV()
	local gleam = if look.garnish == "glint"
		then look.pal.mid
		else Color3.fromHSV(h, math.min(1, sat * 1.4 + 0.15), math.max(v, 0.9))
	local guardEnd, tipEnd = BladeKit.ends(blade)
	FX.bladeTrail(
		blade,
		guardEnd,
		tipEnd,
		gleam,
		seconds,
		life + 0.01 * (tier - 1),
		look.garnish ~= "glint"
	)
	if detail <= 0 then
		return
	end
	local last = blade.CFrame:PointToWorldSpace(tipEnd)
	local every = if finisher then 0.02 else 0.03
	local due = 0
	local others = FX.others
	FX.tick(seconds, function(e: number)
		if blade.Parent == nil then
			return
		end
		local tip = blade.CFrame:PointToWorldSpace(tipEnd)
		if e >= due then
			due = e + every
			local prev = FX.others
			FX.others = others
			-- thrown along the tip's own motion, so it leaves the cut the way the blade is going
			shed(
				look,
				tip,
				(tip - last) * 30,
				FX.count(if finisher then 3 else 2, detail, 1),
				false
			)
			FX.others = prev
		end
		last = tip
	end)
end

-- The hit: the blade's garnish bursts off the target, thrown the way the cut was going (`dir`).
function BladeKit.hit(at: Vector3, dir: Vector3, item: string, heavy: boolean, detail: number)
	if detail <= 0 then
		return
	end
	local look = BladeLooks.of(item)
	local tier = BladeKit.tier(item)
	local n = FX.count((if heavy then 6 else 3) + tier, detail, 2)
	shed(look, at, (dir + Vector3.new(0, 0.5, 0)) * (if heavy then 22 else 15), n, true)
end

return BladeKit
