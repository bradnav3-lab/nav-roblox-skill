--!strict
-- Hook Swords: the class's moves (the blades overhaul, 2026-11-10; docs/blades/hook_swords.md, brief
-- docs/BLADES_OVERHAUL.md section 4). The owner asked for the swords' skills to look "way more dramatic depending on the
-- rarity of the sword ... almost as dramatic as the arts in an anime way". A pair of hook swords doesn't cut, it
-- CATCHES: every shape here is a hook, a link or a line pulled tight.
--   * Z Hook Pull: both hooks throw a claw (a thick 3D crescent with an edge of the blade's light) out on a chain of
--     real links; the claws close on each other at the far end of the cone exactly on the hit, the chains snap taut
--     (the line of force), and the catch is hauled back the move's real pull, gouging the ground under it.
--   * X Chain Spin: the hooks' cuts link up into a chain of crescents whirling round the body on a tilted, wobbling
--     ring that steps outward with each of the three hits and flies apart after the last.
-- One move, four sizes: the same shapes at every rarity, bigger and with more layers as it climbs (tier 1 the clean
-- technique, 2 the blade's garnish as a second body and a ground mark, 3 the blade's element, 4 a body charge, white
-- hearts, afterimages, 3D shockwaves and the ground reacting). Colours come from the blade's look only; what the
-- element is made of comes from its garnish (frost = clear ice, sea = real water, arcs, light, and warm metal sparks
-- for everything else), so a blade added later just works. Times follow the server (hitAt, the pulses) and the
-- clips' own markers (Swing, Pull, Land); everything runs on effect time as the caster's.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ArtKit = require(script.Parent.Parent.ArtKit)
local BladeKit = require(script.Parent.Parent.BladeKit)
local BladesRegistry = require(script.Parent.Parent.BladesRegistry)
local FX = require(script.Parent.Parent.FX)
local T = require(script.Parent.Parent.FXTemplates)
local VolumeFX = require(script.Parent.Parent.VolumeFX)
local WaterFX = require(script.Parent.Parent.WaterFX)

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AnimIds = require(Shared.AnimIds)
local StandIns = require(Shared.StandIns)

type Ctx = BladeKit.Ctx

-- what the blade's element is made of (from its garnish; anything not listed is warm metal)
type Element = "ice" | "water" | "arc" | "light" | "metal"
local ELEMENT: { [string]: Element } = {
	frost = "ice",
	drops = "water",
	spray = "water",
	coral = "water",
	arcs = "arc",
	lantern = "light",
	moon = "light",
}

-- a cast's look, worked out once
type Kit = {
	tier: number, -- 1..4 (Mythical reads Legendary)
	look: BladeKit.Look,
	el: Element,
	neon: Color3, -- the blade's light
	mid: Color3,
	edge: Color3,
	body: Color3, -- the claws' and links' own colour
	bodyMat: Enum.Material,
	bodyT: number,
}

-- a held hook: the mesh part and its blade's two ends in the part's space
type Held = { part: BasePart, base: Vector3, tip: Vector3 }

local UP = Vector3.yAxis
local WHITE = Color3.new(1, 1, 1)
local NEON = Enum.Material.Neon
local GLASS = Enum.Material.Glass
local METAL = Enum.Material.Metal
local DUST = Color3.fromRGB(214, 196, 162)
local HANDOFF = 0.004

-- ------------------------------------------------------------------ small things

local function unit(v: Vector3, default: Vector3): Vector3
	return if v.Magnitude > 1e-4 then v.Unit else default
end

local function smooth(x: number): number
	local k = math.clamp(x, 0, 1)
	return k * k * (3 - 2 * k)
end

local function outEase(x: number): number
	local k = math.clamp(x, 0, 1)
	return 1 - (1 - k) * (1 - k)
end

local function piece(name: string, fallback: string): string
	return if ArtKit.has(name) then name else fallback
end

local function kitOf(c: Ctx): Kit
	local look = c.look
	local pal = look.pal
	local tier = math.clamp(c.tier, 1, 4)
	local el: Element = ELEMENT[look.garnish] or "metal"
	local icy = el == "ice" and tier >= 3
	return {
		tier = tier,
		look = look,
		el = el,
		neon = look.neon,
		mid = pal.mid,
		edge = pal.edge,
		body = pal.mid:Lerp(pal.edge, if icy then 0.4 else 0.25),
		bodyMat = if icy then GLASS else METAL,
		bodyT = if icy then 0.18 else 0,
	}
end

-- The clip's markers for this cast (seconds), empty when it has none.
local function markers(c: Ctx): { [string]: number }
	local spec = c.spec
	local name = StandIns.clip(spec.slot, spec.item, spec.move, spec.index)
	local clip = if name then (AnimIds.clips :: any)[name] else nil
	return if clip and type(clip.markers) == "table" then clip.markers else {}
end

-- The pair as it is really held: the kit meshes welded to each hand (the weapon runs along the part's -Z, its far
-- end at half its length); the server's invisible blade box stands in until the kit is in.
local function heldOf(c: Ctx): (Held?, Held?)
	local right: Held? = nil
	local left: Held? = nil
	local held = c.model:FindFirstChild("EB_Weapon")
	if held then
		for _, ch in held:GetChildren() do
			if ch:IsA("MeshPart") then
				local weld = ch:FindFirstChildOfClass("Weld")
				local hand = weld and weld.Part0
				local half = ch.Size.Z / 2
				local h: Held = {
					part = ch,
					base = Vector3.new(0, 0, half - ch.Size.Z * 0.23),
					tip = Vector3.new(0, 0, -half),
				}
				if hand and hand.Name == "LeftHand" then
					left = left or h
				else
					right = right or h
				end
			end
		end
	end
	if not right and c.blade and c.blade.Parent then
		right = { part = c.blade, base = BladeKit.GUARD, tip = BladeKit.TIP }
	end
	if not left and c.offBlade and c.offBlade.Parent then
		left = { part = c.offBlade, base = BladeKit.GUARD, tip = BladeKit.TIP }
	end
	return right, left
end

local function tipOf(c: Ctx, h: Held?, hand: string): Vector3
	if h and h.part.Parent then
		return h.part.CFrame:PointToWorldSpace(h.tip)
	end
	return ArtKit.hand(c, hand)
end

-- An invisible part a ticker moves; kit meshes ride it (FX.mesh `follow`) and go when it does.
local function carrier(at: Vector3): Part
	local p = Instance.new("Part")
	p.Name = "EB_HookCarrier"
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Transparency = 1
	p.Size = Vector3.one * 0.2
	p.CFrame = CFrame.new(at)
	p.Parent = FX.folder()
	return p
end

local function dustOf(g: FX.Ground): Color3
	return g.color:Lerp(DUST, 0.45)
end

-- ------------------------------------------------------------------ the class's pieces

-- Trails run on real time while everything else runs on effect time: how much slower effect time is running than
-- real time now (1 in play; a slowed review stretches a trail's lifetime by this so its shape still shows).
local castAt: { fx: number, real: number } = { fx = 0, real = 0 }
local function stretch(): number
	local real = os.clock() - castAt.real
	local fx = FX.now() - castAt.fx
	if real < 0.05 or fx <= 0 then
		return 1
	end
	return math.clamp(real / fx, 1, 20)
end

-- The blade's own trail through a cut: ribbons laid in the blade's plane from its base to its tip in the blade's
-- gleam under a hard white edge (the Iron Jian's approved trail, on the real mesh, without the white flash: a
-- textured kit sword turned to Neon reads as a glowing bar).
local function edgeTrail(c: Ctx, k: Kit, h: Held?, seconds: number, life: number)
	if not h or h.part.Parent == nil or seconds <= 0.01 then
		return
	end
	local opacity = if c.mine then 1 else FX.settings.otherOpacity
	if opacity <= 0.02 or not ArtKit.seen(c, h.part.Position) then
		return
	end
	local part = h.part
	local made: { Instance } = {}
	local trails: { Trail } = {}
	local tint = ColorSequence.new(WHITE:Lerp(k.mid, 0.4), k.mid:Lerp(k.edge, 0.4))
	local function band(from: number, to: number, t: number, light: number, col: ColorSequence)
		local a0 = Instance.new("Attachment")
		a0.Position = h.base:Lerp(h.tip, from)
		a0.Parent = part
		local a1 = Instance.new("Attachment")
		a1.Position = h.base:Lerp(h.tip, to)
		a1.Parent = part
		local tr = Instance.new("Trail")
		tr.Attachment0, tr.Attachment1 = a0, a1
		tr.FaceCamera = false
		tr.LightInfluence = 0
		tr.MinLength = 0.05
		tr.Color = col
		local t0 = 1 - (1 - t) * opacity
		tr.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, t0),
			NumberSequenceKeypoint.new(0.5, t0 + (1 - t0) * 0.35),
			NumberSequenceKeypoint.new(1, 1),
		})
		tr.LightEmission = light
		tr.Lifetime = life * stretch()
		tr.Parent = part
		table.insert(made, a0)
		table.insert(made, a1)
		table.insert(made, tr)
		table.insert(trails, tr)
	end
	band(0, 1, 0.62, 0.5, tint)
	band(0.45, 1, 0.45, 0.7, tint)
	band(0.92, 1, 0, 1, ColorSequence.new(WHITE))
	FX.after(seconds, function()
		for _, tr in trails do
			tr.Enabled = false
		end
		FX.after(life + 0.1, function()
			for _, inst in made do
				inst:Destroy()
			end
		end)
	end)
end

-- The blade's garnish shed off both hooks' tips through a cut (minor: it gives way when budgets fill).
local function shedTips(c: Ctx, k: Kit, right: Held?, left: Held?, seconds: number)
	local list: { Held } = {}
	if right then
		table.insert(list, right)
	end
	if left then
		table.insert(list, left)
	end
	if #list == 0 or seconds <= 0.02 then
		return
	end
	local last: { Vector3 } = {}
	for i, h in list do
		last[i] = h.part.CFrame:PointToWorldSpace(h.tip)
	end
	ArtKit.every(c, seconds, 0.04, function()
		for i, h in list do
			if h.part.Parent then
				local p = h.part.CFrame:PointToWorldSpace(h.tip)
				if ArtKit.seen(c, p) then
					BladeKit.shed(k.look, p, (p - last[i]) * 18, 1, false)
				end
				last[i] = p
			end
		end
	end)
end

-- Hot sparks that fly and fall (the metal's own burst).
local function sparks(
	at: Vector3,
	dir: Vector3,
	speed: number,
	count: number,
	color: Color3,
	size: number,
	life: number,
	minor: boolean?
)
	for _ = 1, count do
		VolumeFX.puff({
			at = at,
			vel = unit(dir + VolumeFX.dir(0.15) * 0.9, UP) * speed * (0.5 + math.random() * 0.7),
			size = size,
			toSize = size * 0.2,
			life = life * (0.7 + 0.6 * math.random()),
			colors = { WHITE, color, color },
			alpha = { 0, 0.1, 1 },
			rise = -38,
			drag = 2.2,
			minor = minor,
		})
	end
end

-- A gleam gathering at a hook's tip through the wind-up.
local function gleam(c: Ctx, k: Kit, h: Held?, life: number)
	if not h or h.part.Parent == nil or life <= 0.03 or not ArtKit.seen(c, h.part.Position) then
		return
	end
	local s = BladeKit.by(k.tier, 0.75, 0.9, 1.15, 1.5)
	FX.mesh("ball", {
		cf = CFrame.new(h.tip),
		size = Vector3.one * 0.15,
		toSize = Vector3.one * s,
		color = WHITE,
		toColor = k.neon,
		t = 0.05,
		toT = 0.35,
		life = life,
		ease = "in",
		follow = h.part,
	})
	FX.mesh("ball", {
		cf = CFrame.new(h.tip),
		size = Vector3.one * 0.3,
		toSize = Vector3.one * s * 2.1,
		color = k.neon,
		t = 0.8,
		toT = 0.62,
		life = life,
		ease = "in",
		follow = h.part,
	})
end

-- (Rare and up) the blade charges: a sheath of its light swells along the hook and its element is drawn to it.
local function sheath(c: Ctx, k: Kit, h: Held?, life: number)
	if not h or h.part.Parent == nil or life <= 0.05 or not ArtKit.seen(c, h.part.Position) then
		return
	end
	local len = (h.tip - h.base).Magnitude
	local w = BladeKit.by(k.tier, 0.5, 0.5, 0.7, 0.95)
	FX.mesh("cylinder", {
		cf = CFrame.new((h.base + h.tip) / 2) * CFrame.Angles(0, math.pi / 2, 0),
		size = Vector3.new(len * 0.9, 0.2, 0.2),
		toSize = Vector3.new(len * 1.08, w, w),
		color = k.neon,
		toColor = WHITE:Lerp(k.neon, 0.5),
		t = 0.85,
		toT = 0.42,
		life = life,
		ease = "in",
		follow = h.part,
	})
	local part, base, tip = h.part, h.base, h.tip
	ArtKit.every(c, life - 0.02, 0.035, function()
		if not part:IsDescendantOf(workspace) then
			return
		end
		local to = part.CFrame:PointToWorldSpace(base:Lerp(tip, 0.3 + 0.7 * math.random()))
		local from = to + VolumeFX.dir(0.3) * (2 + math.random() * 1.6)
		if k.el == "water" then
			WaterFX.drops({
				at = from,
				dir = to - from,
				speed = 14,
				count = 1,
				size = 0.3,
				spread = 0.1,
				color = k.mid,
				life = 0.16,
				quiet = true,
			})
		else
			VolumeFX.puff({
				at = from,
				vel = (to - from) * 7,
				size = if k.el == "ice" then 0.34 else 0.26,
				toSize = 0.08,
				life = 0.15,
				colors = { k.neon, WHITE },
				alpha = { 0.5, 0 },
				material = if k.el == "ice" then GLASS else NEON,
				minor = true,
			})
		end
	end)
end

-- The blade's element bursting off `at` along `dir` (Rare and up; power about 1 for a beat, 2 for the big one).
local function burst(c: Ctx, k: Kit, at: Vector3, dir: Vector3, power: number)
	if not ArtKit.seen(c, at) then
		return
	end
	local el = k.el
	if el == "ice" then
		WaterFX.chunks({
			at = at,
			dir = dir,
			speed = 15 + 6 * power,
			count = ArtKit.n(c, 5 * power, at, 2),
			size = 0.45 + 0.14 * power,
			spread = 0.75,
			color = k.mid:Lerp(k.edge, 0.4),
			material = GLASS,
			rest = 0.9,
			ignore = c.model,
		})
		ArtKit.sheet(c, at, T.frostMist, 2, k.mid:Lerp(WHITE, 0.5), 0.6 + 0.25 * power)
	elseif el == "water" then
		WaterFX.drops({
			at = at,
			dir = dir,
			speed = 13 + 5 * power,
			count = ArtKit.n(c, 7 * power, at, 3),
			size = 0.5,
			spread = 0.7,
			color = k.mid:Lerp(k.edge, 0.3),
			ignore = c.model,
		})
	elseif el == "arc" then
		for _ = 1, ArtKit.n(c, 2 * power, at, 1) do
			local to = at + unit(dir + VolumeFX.dir(0.2) * 1.3, UP) * (2.5 + 1.5 * power)
			ArtKit.bolt(c, at, to, { width = 0.3, color = k.neon, life = 0.2, flicker = 2 })
		end
	elseif el == "light" then
		for _ = 1, ArtKit.n(c, 6 * power, at, 2) do
			VolumeFX.puff({
				at = at + VolumeFX.dir(0.3) * 0.6,
				vel = unit(dir + VolumeFX.dir(0.6), UP) * (3 + 3 * math.random()),
				size = 0.42,
				toSize = 0.12,
				life = 0.8 + 0.5 * math.random(),
				colors = { WHITE, k.neon, k.neon },
				alpha = { 0, 0.15, 1 },
				rise = 6,
				drag = 1.6,
			})
		end
	else
		sparks(at, dir, 16 + 6 * power, ArtKit.n(c, 7 * power, at, 3), k.neon, 0.34, 0.4)
		WaterFX.chunks({
			at = at,
			dir = dir,
			speed = 13 + 4 * power,
			count = ArtKit.n(c, 2 * power, at, 1),
			size = 0.3,
			spread = 0.7,
			color = k.body,
			material = METAL,
			rest = 0.6,
			solid = true,
			ignore = c.model,
		})
	end
end

-- A spike of ice (or of the blade's light) driven up out of `base` along `dir`: it stabs up, stands for `hold`,
-- then shatters into chunks that fall.
local function spike(c: Ctx, k: Kit, base: Vector3, dir: Vector3, len: number, hold: number)
	if not ArtKit.seen(c, base) then
		return
	end
	local d = unit(dir, UP)
	local w = len * 0.3
	local name = piece("ak_spike", "shard")
	local color = k.mid:Lerp(k.edge, 0.4)
	local up = ArtKit.along(base + d * (len * 0.5 - 0.15), d)
	local size = Vector3.new(w, len, w)
	local rise = 0.1
	FX.mesh(name, {
		cf = ArtKit.along(base - d * (len * 0.4), d),
		toCF = up,
		size = size,
		color = WHITE,
		toColor = color,
		material = GLASS,
		t = 0.1,
		toT = 0.1,
		life = rise,
		ease = "back",
	})
	FX.after(rise - HANDOFF, function()
		FX.mesh(name, {
			cf = up,
			size = size,
			color = color,
			material = GLASS,
			t = 0.1,
			toT = 0.1,
			life = hold + HANDOFF,
		})
		FX.after(hold, function()
			WaterFX.chunks({
				at = base + d * (len * 0.5),
				dir = d + UP * 0.5,
				speed = 9,
				count = ArtKit.n(c, 3, base, 1),
				size = math.clamp(len * 0.22, 0.35, 0.8),
				spread = 0.9,
				color = color,
				material = GLASS,
				rest = 0.7,
				ignore = c.model,
			})
		end)
	end)
end

-- What the element leaves on the ground at `g` for `life` (Rare and up): frost and standing ice, wet ground, arcs
-- crawling, motes rising, a scorched scuff with embers.
local function stay(c: Ctx, k: Kit, g: FX.Ground, r: number, life: number)
	if not g.hit or not ArtKit.seen(c, g.pos) then
		return
	end
	local el = k.el
	if el == "ice" then
		FX.mesh("decal", {
			tex = "frost",
			cf = FX.onGround(g, math.random() * 6.28) * CFrame.new(0, 0.05, 0),
			size = Vector3.new(r * 1.2, 0.05, r * 1.2),
			toSize = Vector3.new(r * 2.2, 0.05, r * 2.2),
			color = k.mid:Lerp(WHITE, 0.55),
			t = 0.08,
			toT = 1,
			fadeAt = 0.7,
			life = life,
			ease = "expo",
		})
		for _ = 1, ArtKit.n(c, 2, g.pos, 1) do
			local at = ArtKit.inDisc(g.pos, r * 0.7)
			spike(
				c,
				k,
				at,
				UP + VolumeFX.dir(0) * 0.35,
				1.2 + math.random() * r * 0.5,
				life * (0.5 + 0.2 * math.random())
			)
		end
	elseif el == "water" then
		if g.material ~= GLASS then
			WaterFX.wet(g.pos, g.normal, r * 2.2, life * 2)
		end
	elseif el == "arc" then
		ArtKit.every(c, life * 0.6, 0.14, function()
			local a = ArtKit.inDisc(g.pos, r) + UP * 0.25
			local b = ArtKit.inDisc(g.pos, r) + UP * 0.25
			ArtKit.bolt(c, a, b, { width = 0.2, color = k.neon, life = 0.12, glow = false })
		end)
	elseif el == "light" then
		ArtKit.every(c, life * 0.7, 0.1, function()
			VolumeFX.puff({
				at = ArtKit.inDisc(g.pos, r) + UP * 0.2,
				size = 0.3,
				toSize = 0.08,
				life = 0.9,
				colors = { WHITE, k.neon },
				alpha = { 0.1, 1 },
				rise = 5,
				minor = true,
			})
		end)
	else
		FX.mesh("decal", {
			tex = "scorch",
			cf = FX.onGround(g, math.random() * 6.28) * CFrame.new(0, 0.05, 0),
			size = Vector3.new(r * 1.6, 0.05, r * 1.6),
			color = k.edge:Lerp(Color3.new(), 0.6),
			t = 0.4,
			toT = 1,
			fadeAt = 0.6,
			life = life,
		})
		sparks(g.pos + UP * 0.3, UP, 7, ArtKit.n(c, 4, g.pos, 1), k.neon, 0.24, 0.7, true)
	end
end

-- The white-hot heart of a catch: white for a frame or two, then the blade's light inside its own glow.
local function heart(c: Ctx, k: Kit, at: Vector3, size: number, lit: boolean)
	if not ArtKit.seen(c, at) then
		return
	end
	FX.mesh("ball", {
		cf = CFrame.new(at),
		size = Vector3.one * size * 0.3,
		toSize = Vector3.one * size,
		color = WHITE,
		toColor = k.neon,
		t = 0,
		toT = 1,
		fadeAt = 0.3,
		life = 0.26,
		ease = "expo",
	})
	FX.mesh("ball", {
		cf = CFrame.new(at),
		size = Vector3.one * size * 0.5,
		toSize = Vector3.one * size * 1.7,
		color = k.neon,
		toColor = k.edge,
		t = 0.6,
		toT = 1,
		life = 0.38,
		ease = "out",
	})
	if lit then
		ArtKit.light(at, k.mid, size * 2.4, 2.4, 0.4)
	end
end

-- A gouge torn in the ground from a to b: the dark split, dust off it, and at Uncommon and up the mark stays.
local function gouge(c: Ctx, k: Kit, a: Vector3, b: Vector3, w: number, life: number)
	local mid = (a + b) / 2
	local g = ArtKit.ground(c, mid + UP * 2)
	if not g.hit or g.material == GLASS or not ArtKit.seen(c, g.pos) then
		return
	end
	local d = b - a
	local len = d.Magnitude
	if len < 0.2 then
		return
	end
	local fwd = unit(d - g.normal * d:Dot(g.normal), Vector3.xAxis)
	local cf = CFrame.fromMatrix(g.pos + g.normal * 0.06, fwd:Cross(g.normal), g.normal, -fwd)
	FX.mesh("block", {
		cf = cf,
		size = Vector3.new(w * 0.5, 0.1, len * 1.15),
		toSize = Vector3.new(w, 0.1, len * 1.15),
		color = g.color:Lerp(Color3.new(), 0.72),
		material = Enum.Material.Slate,
		t = 0,
		toT = 1,
		fadeAt = 0.7,
		life = life,
		ease = "expo",
	})
	if k.tier >= 3 then
		-- the blade's light left in the split, cooling
		FX.mesh("block", {
			cf = cf * CFrame.new(0, 0.04, 0),
			size = Vector3.new(w * 0.32, 0.12, len * 1.1),
			toSize = Vector3.new(w * 0.1, 0.12, len * 1.1),
			color = WHITE,
			toColor = k.neon,
			t = 0.05,
			toT = 1,
			fadeAt = 0.2,
			life = life * 0.55,
		})
	end
	ArtKit.sheet(c, g.pos + UP * 0.4, T.dustSoft, 1, dustOf(g), 0.5 + w * 0.25)
end

-- ------------------------------------------------------------------ Z: Hook Pull

-- One hook's claw: thrown from the hook's tip on its chain, it swings out wide, closes on its twin at `catch`
-- exactly on the hit, strains against the taut chain, and is hauled back `pull` studs toward the caster.
type Claw = {
	side: number, -- +1 the right hook's, -1 the left's
	held: Held?,
	hand: string,
	car: Part,
	links: { Part },
	at: Vector3, -- where its carrier is now
}

local function hookPull(c: Ctx, k: Kit)
	local spec = c.spec
	local H = spec.hitAt
	local m = markers(c)
	local tier = k.tier
	local by = BladeKit.by
	local swing0 = math.clamp(m.Swing or (H - 0.085), 0.02, H - 0.03)
	local pullAt = math.max(m.Pull or (H + 0.06), H + 0.03)
	local range = if spec.range > 0 then spec.range else 10
	local pull = math.min(if spec.pull > 0 then spec.pull else range * 0.8, range * 0.93 - 3)
	local head = by(tier, 4.4, 5.6, 7, 9.2) -- a claw, horn to horn
	local thick = by(tier, 0.5, 0.62, 0.8, 1.1)
	local haul = by(tier, 0.16, 0.18, 0.2, 0.24) -- how long the haul takes
	local linkS = by(tier, 1.05, 1.2, 1.4, 1.75)
	local after = by(tier, 0.6, 1.1, 2.2, 2.8)
	local right, left = heldOf(c)
	local throwAt = H - 0.09
	local outFor, shutFor = 0.065, 0.025
	local letGo = pullAt + haul
	local clawLife = letGo + 0.12 - throwAt

	-- anticipation: a gleam gathers on each hook's tip; a rarer blade charges, a Legendary charges the body too
	ArtKit.cue(c, 0.03, function()
		gleam(c, k, right, swing0 + 0.03)
		gleam(c, k, left, swing0 + 0.03)
		if tier >= 3 then
			sheath(c, k, right, H - 0.05)
			sheath(c, k, left, H - 0.05)
		end
	end)
	if tier >= 4 then
		ArtKit.charge(c, { color = k.neon, seconds = H, strength = 0.7 })
		ArtKit.cue(c, 0.04, function()
			local r = ArtKit.root(c)
			if not r then
				return
			end
			local g = ArtKit.ground(c, r.Position)
			ArtKit.ring(c, {
				at = g.pos + g.normal * 0.2,
				up = g.normal,
				r0 = 7,
				r1 = 1.4,
				life = H - 0.06,
				color = k.neon,
				height = 0.5,
				t0 = 0.3,
				ease = "in",
			})
			ArtKit.sheet(c, g.pos + UP * 0.4, T.dustSoft, 3, dustOf(g), 0.9)
		end)
	end

	-- the hooks' own trails: the thrust out, and again as they heave back
	ArtKit.cue(c, swing0, function()
		local seconds = letGo - swing0
		local life = 0.12 + 0.012 * tier
		edgeTrail(c, k, right, seconds, life)
		edgeTrail(c, k, left, seconds, life)
		shedTips(c, k, right, left, seconds)
	end)

	-- the throw, the catch and the haul
	ArtKit.cue(c, throwAt, function()
		local root = ArtKit.root(c)
		if not root or not ArtKit.seen(c, root.Position) then
			return
		end
		local fwd, rightV = ArtKit.basis(c)
		local origin = root.Position
		-- the claws close above the line so the camera behind sees them past the fighter's head
		local catch = origin + fwd * (range * 0.93) + UP * (2.2 + head * 0.22)
		local face = unit(-fwd + UP * 0.3, UP) -- the claws stand face-on to a camera behind
		local rise = face:Cross(rightV) -- up, in the claws' plane
		local openGap, shutGap = head * 0.85, head * 0.3

		local claws: { Claw } = {}
		for _, side in { 1, -1 } do
			local h = if side > 0 then right else left
			local hand = if side > 0 then "RightHand" else "LeftHand"
			local from = tipOf(c, h, hand)
			local car = carrier(from)
			local claw: Claw =
				{ side = side, held = h, hand = hand, car = car, links = {}, at = from }
			table.insert(claws, claw)
			-- the claw: a thick crescent body (bronze, or clear ice on a frost blade) under an edge of light
			FX.mesh(piece("ak_blade", "crescent"), {
				cf = CFrame.identity,
				size = Vector3.new(head * 0.3, thick * 0.5, head * 0.14),
				toSize = Vector3.new(head, thick, head * 0.46),
				color = k.body,
				material = k.bodyMat,
				reflectance = if k.bodyMat == METAL then 0.35 else 0,
				t = k.bodyT,
				toT = 1,
				fadeAt = 0.88,
				life = clawLife,
				sizeEase = "expo",
				follow = car,
			})
			FX.mesh(piece("ak_slash", "crescent"), {
				cf = CFrame.new(0, 0, -head * 0.03),
				size = Vector3.new(head * 0.3, thick * 0.3, head * 0.2),
				toSize = Vector3.new(head * 1.1, thick * 0.34, head * 0.72),
				color = WHITE,
				toColor = k.neon,
				t = 0,
				toT = 1,
				fadeAt = 0.8,
				life = clawLife,
				sizeEase = "expo",
				follow = car,
			})
			-- the chain: real links from the hook to the claw, every other one turned a quarter
			local n = math.max(3, ArtKit.n(c, by(tier, 6, 7, 8, 10), origin, 3))
			for i = 1, n do
				local lc = carrier(from)
				table.insert(claw.links, lc)
				local glow = tier >= 2 and i % 3 == 0
				FX.mesh(piece("ak_torus_fat", "ring"), {
					cf = CFrame.Angles((i % 2) * math.pi / 2, 0, 0),
					size = Vector3.new(1.55, 0.4, 0.95) * linkS,
					color = if glow then k.neon else k.body,
					material = if glow then NEON else k.bodyMat,
					reflectance = if glow or k.bodyMat ~= METAL then 0 else 0.3,
					t = if glow then 0.05 else k.bodyT,
					toT = 1,
					fadeAt = 0.9,
					life = clawLife - 0.05,
					follow = lc,
				})
			end
		end

		-- where a claw is at e seconds after the throw (its pose, and how taut its chain is)
		local hOut, hShut = outFor, outFor + shutFor
		local hPull = pullAt - throwAt
		local function pose(claw: Claw, e: number): (CFrame, number)
			local s = claw.side
			local tip = tipOf(c, claw.held, claw.hand)
			local gap: number
			local back = 0
			local tremor = Vector3.zero
			-- open, the claws bulge out to the sides; shut, they turn up and cross like a pair of hooked horns
			local tilt = math.rad(18)
			if e < hOut then
				gap = openGap
			elseif e < hShut then
				local q = ((e - hOut) / shutFor) ^ 2
				gap = openGap + (shutGap - openGap) * q
				tilt = math.rad(18 + 44 * q)
			elseif e < hPull then
				gap = shutGap
				tilt = math.rad(62)
				-- straining against the chain
				local q = (e - hShut) / math.max(hPull - hShut, 0.01)
				tremor = rightV * (math.sin(e * 190) * 0.09 * (1 - q)) - fwd * (0.5 * q)
			else
				gap = shutGap
				local q = smooth((e - hPull) / haul)
				back = 0.5 + (pull - 0.5) * q
				tilt = math.rad(62 - 50 * math.clamp((e - hPull - haul) / 0.12, 0, 1))
				gap += head * 0.5 * math.clamp((e - hPull - haul) / 0.12, 0, 1) -- let go: they open
			end
			local spot = catch
				+ rightV * (s * gap)
				+ face * (s * thick * 0.55)
				- fwd * back
				+ tremor
			local p: Vector3
			if e < hOut then
				local q = outEase(e / hOut)
				p = tip:Lerp(spot, q) + rightV * (s * head * 0.9 * math.sin(math.pi * q) * 0.6)
			else
				p = spot
			end
			-- the crescent bulges outward and a little up; its plane faces the camera behind
			local bulge = (rightV * (s * math.cos(tilt)) + rise * math.sin(tilt)).Unit
			local cf = CFrame.fromMatrix(p, face:Cross(-bulge), face, -bulge)
			local taut = if e < hOut
				then 0.35
				elseif e < hPull then 1
				else 1 - 0.75 * smooth((e - hPull) / haul)
			return cf, taut
		end

		local lastDust = 0
		local lastGouge: Vector3? = nil
		local total = clawLife
		ArtKit.tickAs(c, total + 0.1, function(e)
			if e >= total then
				for _, claw in claws do
					claw.car:Destroy()
					for _, lc in claw.links do
						lc:Destroy()
					end
				end
				table.clear(claws)
				return
			end
			for _, claw in claws do
				local cf, taut = pose(claw, e)
				claw.car.CFrame = cf
				claw.at = cf.Position
				-- the chain runs from the hook's tip to the claw's lower horn, sagging when it isn't taut
				local a = tipOf(c, claw.held, claw.hand)
				local b = cf:PointToWorldSpace(Vector3.new(claw.side * head * 0.42, 0, head * 0.2))
				local d = b - a
				local n = #claw.links
				local sag = (1 - taut) * math.min(d.Magnitude * 0.16, 1.6)
				for i, lc in claw.links do
					local u = (i - 0.5) / n
					local p = a + d * u - UP * (sag * math.sin(math.pi * u))
					lc.CFrame = ArtKit.alongX(p, d)
				end
				-- the line of force: while the chain is taut a hard line of the blade's light runs down it
				if e >= hShut and e < hPull + haul and d.Magnitude > 0.5 then
					local hot = e - hShut < 0.05 or (e >= hPull and e - hPull < 0.05)
					local w = by(tier, 0.3, 0.36, 0.46, 0.62)
					FX.mesh("cylinder", {
						cf = ArtKit.alongX((a + b) / 2, d),
						size = Vector3.new(d.Magnitude, w, w),
						toSize = Vector3.new(d.Magnitude, w * 0.3, w * 0.3),
						color = if hot then WHITE else k.neon,
						toColor = k.neon,
						t = if hot then 0 else 0.3,
						toT = 1,
						life = 0.07,
					})
					FX.mesh("cylinder", {
						cf = ArtKit.alongX((a + b) / 2, d),
						size = Vector3.new(d.Magnitude, w * 2.4, w * 2.4),
						color = k.neon,
						t = 0.74,
						toT = 1,
						life = 0.06,
					})
				end
			end
			-- the haul gouges the ground under the catch
			if e >= hPull and e < hPull + haul and #claws > 0 then
				local under = (claws[1].at + claws[#claws].at) / 2
				local prev = lastGouge
				if not prev then
					lastGouge = under
				elseif (under - prev).Magnitude >= 1.6 then
					gouge(c, k, prev, under, by(tier, 0.7, 0.9, 1.2, 1.6), after)
					lastGouge = under
					if tier >= 4 then
						local g = ArtKit.ground(c, under + UP * 2)
						if g.hit and g.material ~= GLASS then
							for _, s in { 1, -1 } do
								WaterFX.rocks({
									at = g.pos + UP * 0.3,
									dir = rightV * s + UP * 1.1,
									speed = 15,
									count = ArtKit.n(c, 2, g.pos, 1),
									size = 0.5,
									spread = 0.5,
									color = g.color,
									ignore = c.model,
									minor = true,
								})
							end
						end
					end
				end
				if e - lastDust > 0.05 and tier >= 2 then
					lastDust = e
					for _, claw in claws do
						BladeKit.shed(k.look, claw.at, fwd * -14 + UP * 5, 1, false)
					end
				end
			end
		end)

		-- afterimages of the claws' flight (Rare one, Legendary three): the swing out drawn in light
		if tier >= 3 then
			for _, side in { 1, -1 } do
				local from = tipOf(c, if side > 0 then right else left, "RightHand")
				local ghosts = if tier >= 4 then 3 else 1
				for i = 1, ghosts do
					local q = i / (ghosts + 1)
					local spot = catch + rightV * (side * openGap)
					local p = from:Lerp(spot, q)
						+ rightV * (side * head * 0.54 * math.sin(math.pi * q))
					local bulge = (rightV * (side * math.cos(0.42)) + rise * math.sin(0.42)).Unit
					FX.mesh(piece("ak_slash", "crescent"), {
						cf = CFrame.fromMatrix(p, face:Cross(-bulge), face, -bulge),
						size = Vector3.new(
							head * (0.4 + 0.5 * q),
							0.2,
							head * 0.6 * (0.4 + 0.5 * q)
						),
						color = k.neon,
						toColor = k.edge,
						t = 0.45,
						toT = 1,
						life = 0.2 + 0.04 * i,
						delay = outFor * q,
					})
				end
			end
		end
	end)

	-- the catch, exactly on the hit: the claws lock, the heart flares, the chains snap taut
	ArtKit.cue(c, H, function()
		local root = ArtKit.root(c)
		if not root then
			return
		end
		local fwd = ArtKit.basis(c)
		local catch = root.Position + fwd * (range * 0.93) + UP * (2.2 + head * 0.22)
		local face = unit(-fwd + UP * 0.3, UP)
		ArtKit.punch(c, catch, by(tier, "light", "skill", "heavy", "heavy"), k.mid)
		if not ArtKit.seen(c, catch) then
			return
		end
		heart(c, k, catch, by(tier, 2.4, 3.1, 4.2, 6), tier >= 3)
		BladeKit.shed(k.look, catch, -fwd * 12 + UP * 6, ArtKit.n(c, 3 + tier, catch, 2), true)
		sparks(catch, -fwd + UP * 0.6, 15, ArtKit.n(c, 4 + 2 * tier, catch, 3), k.neon, 0.3, 0.35)
		if tier >= 2 then
			-- a ring thrown off the lock, standing across the line
			ArtKit.ring(c, {
				at = catch,
				up = face,
				r0 = head * 0.3,
				r1 = head * by(tier, 0.9, 1, 1.1, 1.3),
				life = 0.24,
				color = k.neon,
				height = 0.4,
				t0 = 0.5,
			})
		end
		if tier >= 3 then
			burst(c, k, catch, -fwd + UP * 0.5, if tier >= 4 then 2 else 1.2)
		end
		if tier >= 4 then
			ArtKit.ring(c, {
				at = catch,
				up = face,
				r0 = head * 0.4,
				r1 = head * 1.9,
				life = 0.4,
				color = k.mid:Lerp(WHITE, 0.5),
				toColor = k.neon,
				height = 0.6,
				t0 = 0.4,
				delay = 0.04,
			})
			local g = ArtKit.ground(c, catch)
			if g.hit then
				ArtKit.ring(c, {
					at = g.pos + g.normal * 0.2,
					up = g.normal,
					r0 = 1,
					r1 = 9,
					life = 0.42,
					color = k.neon,
					height = 0.6,
					t0 = 0.25,
				})
				ArtKit.groundWave(c, g, 7, dustOf(g), 0.3, nil, 0.4)
			end
		end
	end)

	-- the haul begins: a second beat, and dust torn up where the catch was standing
	ArtKit.cue(c, pullAt, function()
		local root = ArtKit.root(c)
		if not root then
			return
		end
		local fwd = ArtKit.basis(c)
		local far = root.Position + fwd * (range * 0.93)
		if tier >= 3 then
			ArtKit.punch(c, far, "skill", k.mid)
		end
		local g = ArtKit.ground(c, far + UP * 2)
		if g.hit and g.material ~= GLASS and ArtKit.seen(c, g.pos) then
			ArtKit.sheet(c, g.pos + UP * 0.5, T.dustSoft, 2 + tier, dustOf(g), 0.8 + 0.15 * tier)
			if tier >= 3 then
				stay(c, k, g, 2.2 + 0.5 * tier, after)
			end
		end
	end)

	-- the haul ends at the caster: the chains burst, and on rarer blades the pulled line goes off behind them
	ArtKit.cue(c, letGo, function()
		local root = ArtKit.root(c)
		if not root then
			return
		end
		local fwd, rightV = ArtKit.basis(c)
		local lift = UP * (2.2 + head * 0.22)
		local near = root.Position + fwd * (range * 0.93 - pull) + lift
		local far = root.Position + fwd * (range * 0.93) + lift
		if not ArtKit.seen(c, near) then
			return
		end
		heart(c, k, near, by(tier, 1.5, 2, 2.8, 3.8), false)
		for _, s in { 1, -1 } do
			BladeKit.shed(
				k.look,
				near + rightV * (s * head * 0.3),
				rightV * (s * 12) + UP * 7,
				ArtKit.n(c, 2 + tier, near, 1),
				true
			)
		end
		if tier >= 3 then
			-- the element bursts where the line was, from the caster's end back out to the catch (a delayed burst)
			local steps = if tier >= 4 then 5 else 3
			for i = 1, steps do
				FX.after(0.05 + 0.045 * i, function()
					local p = near:Lerp(far, i / steps)
					burst(c, k, p, UP + rightV * (if i % 2 == 0 then 0.6 else -0.6), 1)
					if tier >= 4 then
						heart(c, k, p, 2.6, false)
						local g = ArtKit.ground(c, p)
						if g.hit and i % 2 == 1 then
							stay(c, k, g, 2.4, after)
						end
					end
				end)
			end
		end
		if tier >= 4 then
			local g = ArtKit.ground(c, near)
			if g.hit then
				ArtKit.groundWave(c, g, 6, dustOf(g), 0.3, nil, 0.4)
			end
			ArtKit.light(near, k.mid, 14, 2.2, 0.4)
		end
	end)
end

-- ------------------------------------------------------------------ X: Chain Spin

local function chainSpin(c: Ctx, k: Kit)
	local spec = c.spec
	local m = markers(c)
	local tier = k.tier
	local by = BladeKit.by
	local times = ArtKit.pulses(spec)
	local first, last = times[1], times[#times]
	local R = if spec.radius > 0 then spec.radius else 10
	local t0 = math.clamp(m.Swing or (first - 0.18), 0.03, first - 0.05)
	local out = by(tier, 0.28, 0.34, 0.42, 0.55) -- how long the chain flies on after the last hit
	local reach = by(tier, 0.6, 0.7, 0.88, 1.0) * R -- the chain's ring on the last hit
	local thick = by(tier, 0.5, 0.62, 0.82, 1.12)
	local after = by(tier, 0.6, 1.1, 2.2, 2.8)
	local omega = by(tier, 19, 20, 22, 24)
	local right, left = heldOf(c)
	local life = last + out - t0

	-- anticipation
	ArtKit.cue(c, 0.02, function()
		gleam(c, k, right, t0 + 0.04)
		gleam(c, k, left, t0 + 0.04)
		if tier >= 3 then
			sheath(c, k, right, first - 0.03)
			sheath(c, k, left, first - 0.03)
		end
		local r = ArtKit.root(c)
		if r then
			local g = ArtKit.ground(c, r.Position)
			if g.hit and g.material ~= GLASS then
				ArtKit.sheet(c, g.pos + UP * 0.4, T.dustSoft, 2, dustOf(g), 0.7)
			end
		end
	end)
	if tier >= 4 then
		ArtKit.charge(c, { color = k.neon, seconds = first, strength = 0.7 })
	end

	-- the hooks' own trails through each of the three turns
	for i = 1, #times do
		local tag = if i == 1 then "" else tostring(i)
		local a = m["Swing" .. tag] or (times[i] - 0.1)
		local b = m["SwingEnd" .. tag] or (times[i] + 0.07)
		ArtKit.cue(c, a, function()
			edgeTrail(c, k, right, b - a, 0.13 + 0.012 * tier)
			edgeTrail(c, k, left, b - a, 0.13 + 0.012 * tier)
			if tier >= 2 then
				shedTips(c, k, right, left, b - a)
			end
		end)
	end

	-- the chain: crescents linked nose to tail on a ring round the body
	local ringNow: ((angle: number, rr: number) -> Vector3)? = nil -- a point on the ring as it stands this frame
	local radiusNow = 3
	ArtKit.cue(c, t0, function()
		local root = ArtKit.root(c)
		if not root or not ArtKit.seen(c, root.Position) then
			return
		end
		local n = math.max(4, ArtKit.n(c, by(tier, 5, 6, 7, 8), root.Position, 4))
		local chord = 2 * reach * math.sin(math.pi / n) * 0.9
		local cars: { Part } = {}
		local linkCars: { Part } = {}
		local ghostCars: { Part } = {}
		for i = 1, n do
			local car = carrier(root.Position)
			cars[i] = car
			FX.mesh(piece("ak_blade", "crescent"), {
				cf = CFrame.identity,
				size = Vector3.new(chord * 0.35, thick * 0.6, chord * 0.15),
				toSize = Vector3.new(chord, thick, chord * 0.42),
				color = k.body,
				material = k.bodyMat,
				reflectance = if k.bodyMat == METAL then 0.35 else 0,
				t = k.bodyT,
				toT = 1,
				fadeAt = 0.86,
				life = life,
				sizeEase = "expo",
				follow = car,
			})
			FX.mesh(piece("ak_slash", "crescent"), {
				cf = CFrame.new(0, 0, -chord * 0.03),
				size = Vector3.new(chord * 0.35, thick * 0.3, chord * 0.22),
				toSize = Vector3.new(chord * 1.08, thick * 0.32, chord * 0.7),
				color = WHITE,
				toColor = k.neon,
				t = 0.05,
				toT = 1,
				fadeAt = 0.8,
				life = life,
				sizeEase = "expo",
				follow = car,
			})
			local lc = carrier(root.Position)
			linkCars[i] = lc
			local ls = by(tier, 0.9, 1.0, 1.2, 1.5)
			FX.mesh(piece("ak_torus_fat", "ring"), {
				cf = CFrame.identity,
				size = Vector3.new(1.9, 0.45, 1.15) * ls,
				color = if tier >= 2 then k.neon else k.body,
				material = if tier >= 2 then NEON else k.bodyMat,
				t = if tier >= 2 then 0.1 else k.bodyT,
				toT = 1,
				fadeAt = 0.86,
				life = life,
				follow = lc,
			})
			if tier >= 3 and (k.el == "ice" or k.el == "light" or k.el == "metal") then
				-- the element rides the chain: a spike off every link, pointing out
				local len = by(tier, 2, 2, 2.6, 3.4)
				FX.mesh(piece("ak_spike", "shard"), {
					cf = CFrame.new(0, 0, -(len * 0.5 + 0.5)) * CFrame.Angles(-math.pi / 2, 0, 0),
					size = Vector3.new(len * 0.3, len * 0.4, len * 0.3),
					toSize = Vector3.new(len * 0.3, len, len * 0.3),
					color = if k.el == "ice" then k.mid:Lerp(k.edge, 0.4) else k.neon,
					material = if k.el == "ice" then GLASS else NEON,
					t = 0.12,
					toT = 1,
					fadeAt = 0.86,
					life = life,
					sizeEase = "expo",
					follow = lc,
				})
			end
			if tier >= 4 then
				-- an afterimage of every crescent, a step behind and a step wider
				local gc = carrier(root.Position)
				ghostCars[i] = gc
				FX.mesh(piece("ak_slash", "crescent"), {
					cf = CFrame.identity,
					size = Vector3.new(chord * 0.4, 0.2, chord * 0.26),
					toSize = Vector3.new(chord * 1.2, 0.2, chord * 0.8),
					color = k.neon,
					toColor = k.edge,
					t = 0.5,
					toT = 1,
					fadeAt = 0.75,
					life = life,
					sizeEase = "expo",
					follow = gc,
				})
			end
		end

		-- which way the body turns: read off the right hook's tip over the first frames
		local sign = 1
		local signSet = false
		local lastTip = tipOf(c, right, "RightHand") - root.Position
		local center = root.Position + UP * 0.4
		local function radiusAt(tc: number): number
			local r: number
			if tc <= first then
				r = 2.6 + (reach * 0.66 - 2.6) * outEase((tc - t0) / (first - t0))
			elseif tc <= last then
				local q = (tc - first) / math.max(last - first, 0.01)
				r = reach * (0.66 + 0.34 * smooth(q))
			else
				r = reach * (1 + by(tier, 0.2, 0.28, 0.38, 0.55) * outEase((tc - last) / out))
			end
			-- every hit kicks the ring out and lets it settle
			for _, th in times do
				if tc >= th then
					r += reach * 0.12 * math.exp(-(tc - th) * 13)
				end
			end
			return r
		end
		local angle = 0
		local lastE = 0
		local water: WaterFX.Body? = nil
		if tier >= 3 and k.el == "water" then
			-- sea water whirled round on the chain: one body trailing the ring, let go to fall when the chain goes
			water = WaterFX.body({
				path = function(_e, u)
					local f = ringNow
					return if f then f(angle - sign * u * 4.4, radiusNow) else center
				end,
				width = function(e)
					return by(tier, 1, 1, 1.3, 1.7) * math.clamp(e / 0.12, 0.3, 1)
				end,
				life = last + 0.08 - t0,
				color = k.mid:Lerp(k.edge, 0.35),
				highlight = k.look.pal.core,
				thin = "far",
				ignore = c.model,
				full = c.mine,
			})
		end
		ArtKit.tickAs(c, life + 0.1, function(e)
			if e >= life then
				for _, list in { cars, linkCars, ghostCars } do
					for _, p in list do
						p:Destroy()
					end
				end
				table.clear(cars)
				table.clear(linkCars)
				table.clear(ghostCars)
				ringNow = nil
				return
			end
			local dt = e - lastE
			lastE = e
			local tc = t0 + e
			if root.Parent then
				center = root.Position + UP * 0.4
				if not signSet and e > 0.03 then
					local tip = tipOf(c, right, "RightHand") - root.Position
					local turn = lastTip:Cross(tip).Y
					if math.abs(turn) > 0.02 then
						sign = if turn > 0 then 1 else -1
						signSet = true
					end
					lastTip = tip
				end
			end
			-- it spins up, holds, and winds down as it flies apart
			local speed = omega
				* math.clamp(e / 0.1, 0.3, 1)
				* (if tc > last then 1 - 0.6 * outEase((tc - last) / out) else 1)
			angle += sign * speed * dt
			local r = radiusAt(tc)
			radiusNow = r
			-- the ring's plane: tipped so the camera behind sees its face, and wobbling as it whirls
			local wob = math.rad(by(tier, 9, 11, 13, 15))
			local pre = e * 5.2
			local fwd = ArtKit.basis(c)
			local nrm = unit(
				UP
					- fwd * math.sin(math.rad(12))
					+ Vector3.new(math.cos(pre), 0, math.sin(pre)) * math.sin(wob),
				UP
			)
			local u = unit(nrm:Cross(Vector3.xAxis), Vector3.zAxis)
			local v = nrm:Cross(u)
			local function at(a: number, rr: number): Vector3
				return center + (u * math.cos(a) + v * math.sin(a)) * rr
			end
			ringNow = at
			local function frame(a: number, rr: number): CFrame
				local radial = u * math.cos(a) + v * math.sin(a)
				local tangent = v * math.cos(a) - u * math.sin(a)
				return CFrame.fromMatrix(center + radial * rr, -tangent, nrm, -radial)
			end
			local stepA = math.pi * 2 / n
			for i = 1, n do
				local a = angle + stepA * i
				cars[i].CFrame = frame(a, r)
				linkCars[i].CFrame = frame(a + stepA * 0.5, r * 0.97)
				local gc = ghostCars[i]
				if gc then
					gc.CFrame = frame(a - sign * 0.34, r * 1.14)
				end
			end
		end)
		if water then
			local body = water
			FX.after(last + 0.06 - t0, function()
				body.stop(true)
			end)
		end
	end)

	-- the three hits: the chain flashes white, a ring races out to the move's real radius, the ground answers
	for i, th in times do
		local final = i == #times
		ArtKit.cue(c, th, function()
			local root = ArtKit.root(c)
			if not root then
				return
			end
			local at = root.Position
			local tierName = if final
				then by(tier, "light", "skill", "heavy", "heavy")
				else by(tier, "light", "light", "skill", "skill")
			ArtKit.punch(c, at, tierName, k.mid)
			if not ArtKit.seen(c, at) then
				return
			end
			local g = ArtKit.ground(c, at)
			local f = ringNow
			local rr = radiusNow
			local n = by(tier, 5, 6, 7, 8)
			-- the white-hot flash of the chain (a frame or two, then the blade's colour)
			if f then
				for j = 1, n do
					local a = (j / n + math.random() * 0.1) * math.pi * 2
					local p = f(a, rr)
					local radial = unit(p - at, Vector3.xAxis)
					radial = unit(Vector3.new(radial.X, 0, radial.Z), Vector3.xAxis)
					local tangent = radial:Cross(UP)
					heart(c, k, p, by(tier, 1.1, 1.4, 1.8, 2.5) * (if final then 1.3 else 1), false)
					if tier >= 2 or final then
						BladeKit.shed(
							k.look,
							p,
							tangent * 14 + radial * 8 + UP * 3,
							ArtKit.n(c, 1 + tier // 2, p, 1),
							final
						)
					end
					if tier >= 3 and (final or j % 2 == 0) then
						burst(c, k, p, radial + UP * 0.6, if final then 1.3 else 0.7)
					end
				end
			end
			-- the shock ring, out to the hit's real radius
			ArtKit.ring(c, {
				at = g.pos + g.normal * (0.3 + 0.25 * i),
				up = g.normal,
				r0 = 2,
				r1 = R,
				life = by(tier, 0.26, 0.3, 0.34, 0.4),
				color = if final then k.mid:Lerp(WHITE, 0.6) else k.neon,
				toColor = k.neon,
				height = by(tier, 0.45, 0.5, 0.62, 0.85) * (if final then 1.25 else 1),
				t0 = if final then 0.2 else 0.35,
			})
			if g.hit and g.material ~= GLASS then
				if final then
					ArtKit.groundWave(c, g, R * 0.85, dustOf(g), 0.3, nil, 0.3)
				end
				if tier >= 2 and final then
					-- the scuffed circle the whirl leaves
					FX.mesh("decal", {
						tex = "ring",
						cf = FX.onGround(g, math.random() * 6.28) * CFrame.new(0, 0.06, 0),
						size = Vector3.new(reach * 1.2, 0.05, reach * 1.2),
						toSize = Vector3.new(reach * 2, 0.05, reach * 2),
						color = g.color:Lerp(Color3.new(), 0.6),
						t = 0.25,
						toT = 1,
						fadeAt = 0.6,
						life = after,
						ease = "expo",
					})
				end
				if tier >= 3 then
					-- the element comes up out of the ground on the ring: more of it, further out, each hit
					local rad = reach * (0.5 + 0.22 * i)
					local pts = ArtKit.n(c, 3 + i, g.pos, 2)
					for j = 1, pts do
						local p =
							ArtKit.onCircle(g.pos, rad, (j / pts + math.random() * 0.12) * 6.283)
						local gg = ArtKit.ground(c, p + UP * 2)
						if gg.hit then
							local outward = unit(p - g.pos, Vector3.xAxis)
							if k.el == "ice" then
								spike(
									c,
									k,
									gg.pos,
									UP + outward * 0.55,
									by(tier, 2, 2, 2.6, 3.6) + 0.5 * i,
									(last - th) + 0.35 + 0.2 * math.random()
								)
							elseif k.el == "water" then
								WaterFX.crown(gg.pos, gg.normal, 1.6 + 0.3 * i, k.mid, 1.3, 9)
							else
								burst(c, k, gg.pos + UP * 0.4, UP + outward * 0.4, 0.8)
							end
							if final and j % 2 == 0 then
								stay(c, k, gg, 2.4, after)
							end
						end
					end
				end
				if tier >= 4 and final then
					-- the ground gives round the body: glowing cracks and stones thrown out
					for j = 1, 4 do
						local p = ArtKit.onCircle(g.pos, R * 0.55, j * 1.571 + 0.6)
						local gg = ArtKit.ground(c, p + UP * 2)
						if gg.hit then
							FX.mesh(piece("ak_crack", "ring_thin"), {
								cf = FX.onGround(gg, math.random() * 6.28) * CFrame.new(0, 0.06, 0),
								size = Vector3.new(3, 0.14, 3),
								toSize = Vector3.new(7.5, 0.14, 7.5),
								color = WHITE,
								toColor = k.neon,
								t = 0,
								toT = 1,
								fadeAt = 0.5,
								life = after * 0.8,
								sizeEase = "expo",
							})
							WaterFX.rocks({
								at = gg.pos + UP * 0.3,
								dir = unit(p - g.pos, Vector3.xAxis) + UP * 1.2,
								speed = 17,
								count = ArtKit.n(c, 3, gg.pos, 1),
								size = 0.55,
								spread = 0.6,
								color = gg.color,
								ignore = c.model,
							})
						end
					end
					ArtKit.ring(c, {
						at = at + UP * 1.2,
						up = unit(UP - ArtKit.basis(c) * 0.25, UP),
						r0 = 3,
						r1 = R * 1.25,
						life = 0.5,
						color = k.neon,
						toColor = k.edge,
						height = 0.7,
						t0 = 0.45,
						delay = 0.05,
					})
					ArtKit.light(at + UP * 2, k.mid, 26, 2.6, 0.5)
				end
			end
		end)
	end

	-- the dramatic take ends in a spinning jump: the landing stamps a last ring out (Rare and up)
	local land = m.Land
	if land and tier >= 3 then
		ArtKit.cue(c, land, function()
			local root = ArtKit.root(c)
			if not root or not ArtKit.seen(c, root.Position) then
				return
			end
			local g = ArtKit.ground(c, root.Position)
			if not g.hit then
				return
			end
			ArtKit.ring(c, {
				at = g.pos + g.normal * 0.25,
				up = g.normal,
				r0 = 1,
				r1 = R * 0.6,
				life = 0.3,
				color = k.neon,
				height = 0.55,
				t0 = 0.25,
			})
			if g.material ~= GLASS then
				ArtKit.sheet(c, g.pos + UP * 0.5, T.dustSoft, 4, dustOf(g), 1.1)
				stay(c, k, g, 3, after)
			end
		end)
	end
end

-- ------------------------------------------------------------------ hits

-- The fighter holding `item` nearest `at` (the attacker, on a screen that wasn't told who it is).
local function holderNear(at: Vector3, item: string, mine: boolean, victim: Model): Model?
	if mine then
		return Players.LocalPlayer.Character
	end
	local best: Model? = nil
	local bestD = 70
	local function try(m: Instance?)
		if m and m:IsA("Model") and m ~= victim and BladeKit.item(m) == item then
			local r = FX.rootOf(m)
			local d = if r then (r.Position - at).Magnitude else math.huge
			if d < bestD then
				best, bestD = m, d
			end
		end
	end
	for _, p in Players:GetPlayers() do
		try(p.Character)
	end
	local enemies = workspace:FindFirstChild("EB_Enemies")
	if enemies then
		for _, e in enemies:GetChildren() do
			try(e)
		end
	end
	return best
end

-- Which of the class's moves `attacker` is in: the spec says on the caster's screen; a victim's screen reads the
-- clip the attacker is playing.
local function moveOf(attacker: Model?, item: string, spec: any): string
	if type(spec) == "table" and type(spec.move) == "string" then
		return spec.move
	end
	local hum = attacker and attacker:FindFirstChildOfClass("Humanoid")
	local animator = hum and hum:FindFirstChildOfClass("Animator")
	if animator then
		local playing: { [string]: boolean } = {}
		for _, tr in animator:GetPlayingAnimationTracks() do
			local a = tr.Animation
			if a then
				playing[a.AnimationId] = true
			end
		end
		for _, mv in { "x", "z" } do
			local name = StandIns.clip("blade", item, mv, 1)
			local clip = if name then (AnimIds.clips :: any)[name] else nil
			local upper = if name then (AnimIds.walking :: any)[name] else nil
			local upperClip = if upper then (AnimIds.clips :: any)[upper] else nil
			if (clip and playing[clip.id]) or (upperClip and playing[upperClip.id]) then
				return mv
			end
		end
	end
	return "z"
end

local function hitCtx(victim: Model, item: string, at: Vector3, dir: Vector3, mine: boolean): Ctx
	local look = BladeKit.look(item)
	return {
		model = victim,
		spec = {} :: any,
		dir = dir,
		point = at,
		late = 0,
		mine = mine,
		pal = look.pal,
		item = item,
		class = "hook_swords",
		tier = BladeKit.tier(item),
		look = look,
		blade = nil,
		offBlade = nil,
	}
end

-- A skill's hit on the victim. Hook Pull: the hooks close round the body, a line snaps tight back to the attacker
-- and the body is dragged down it with dust off its heels. Chain Spin: a link of the chain rakes across it.
local function hit(
	victim: Model,
	spec: any,
	at: Vector3,
	mine: boolean,
	tierName: string,
	item: string
)
	local root = FX.rootOf(victim)
	if not root then
		return
	end
	local me = victim == Players.LocalPlayer.Character
	local attacker = holderNear(at, item, mine, victim)
	local from = FX.rootOf(attacker)
	local away = if from then root.Position - from.Position else root.CFrame.LookVector
	away = unit(Vector3.new(away.X, 0, away.Z), Vector3.new(0, 0, -1))
	local c = hitCtx(victim, item, at, away, mine or me)
	if not ArtKit.seen(c, at) then
		return
	end
	local k = kitOf(c)
	local tier = k.tier
	local by = BladeKit.by
	local side = away:Cross(UP)
	local move = moveOf(attacker, item, spec)
	local prev = FX.others
	FX.others = not (mine or me)
	if move == "x" then
		-- raked across: a crescent of the chain's light through the body, the garnish thrown along the turn
		local w = by(tier, 3.6, 4.4, 5.4, 7)
		local face = unit(-away + UP * 0.3, UP)
		local bulge = unit(side * 0.4 + UP, UP)
		FX.mesh(piece("ak_slash", "crescent"), {
			cf = CFrame.fromMatrix(at - side * w * 0.3, face:Cross(-bulge), face, -bulge),
			toCF = CFrame.fromMatrix(at + side * w * 0.3, face:Cross(-bulge), face, -bulge),
			size = Vector3.new(w * 0.6, 0.3, w * 0.4),
			toSize = Vector3.new(w, 0.3, w * 0.66),
			color = WHITE,
			toColor = k.neon,
			t = 0,
			toT = 1,
			fadeAt = 0.35,
			life = 0.22,
			ease = "out",
		})
		sparks(at, side + UP * 0.4, 14, ArtKit.n(c, 3 + tier, at, 2), k.neon, 0.28, 0.3)
		if tier >= 3 then
			burst(c, k, at, side + UP * 0.5, 0.8)
		end
		if tier >= 4 then
			heart(c, k, at, 3, false)
		end
		FX.others = prev
		return
	end
	-- Hook Pull: two hooks close on the body from either side
	local w = by(tier, 3, 3.6, 4.4, 5.6)
	local face = unit(away + UP * 0.25, UP) -- seen by the attacker's camera
	for _, s in { 1, -1 } do
		local bulge = unit(side * s + UP * 0.35, UP)
		local open = CFrame.fromMatrix(at + side * (s * w * 0.9), face:Cross(-bulge), face, -bulge)
		local shut = CFrame.fromMatrix(at + side * (s * w * 0.22), face:Cross(-bulge), face, -bulge)
		FX.mesh(piece("ak_blade", "crescent"), {
			cf = open,
			toCF = shut,
			size = Vector3.new(w, 0.5 + 0.12 * tier, w * 0.44),
			color = k.body,
			material = k.bodyMat,
			reflectance = if k.bodyMat == METAL then 0.35 else 0,
			t = k.bodyT,
			toT = 1,
			fadeAt = 0.6,
			life = 0.3,
			ease = "back",
		})
		FX.mesh(piece("ak_slash", "crescent"), {
			cf = open,
			toCF = shut,
			size = Vector3.new(w * 1.1, 0.24, w * 0.7),
			color = WHITE,
			toColor = k.neon,
			t = 0,
			toT = 1,
			fadeAt = 0.4,
			life = 0.26,
			ease = "back",
		})
	end
	heart(c, k, at, by(tier, 1.8, 2.2, 3, 4), false)
	BladeKit.shed(k.look, at, -away * 14 + UP * 5, ArtKit.n(c, 3 + tier, at, 2), true)
	if tier >= 3 then
		burst(c, k, at, -away + UP * 0.6, 1)
	end
	if tier >= 4 then
		ArtKit.ring(c, {
			at = at,
			up = face,
			r0 = 0.6,
			r1 = w * 1.2,
			life = 0.28,
			color = k.neon,
			height = 0.55,
			t0 = 0.15,
		})
	end
	-- the yank: a taut line back to the attacker for as long as the body is dragged, speed lines off its back and
	-- dust off its heels
	local dragFor = 0.24
	local lineW = by(tier, 0.3, 0.36, 0.46, 0.6)
	local lastDust = -1
	local others = not (mine or me)
	FX.tick(dragFor, function(e)
		if root.Parent == nil then
			return
		end
		local was = FX.others
		FX.others = others
		local p = root.Position + UP * 0.5
		local to = if from and from.Parent then from.Position + UP * 0.8 else p - away * 8
		local d = to - p
		if d.Magnitude > 1 then
			FX.mesh("cylinder", {
				cf = ArtKit.alongX((p + to) / 2, d),
				size = Vector3.new(d.Magnitude, lineW, lineW),
				toSize = Vector3.new(d.Magnitude, lineW * 0.3, lineW * 0.3),
				color = if e < 0.05 then WHITE else k.neon,
				toColor = k.neon,
				t = if e < 0.05 then 0 else 0.3,
				toT = 1,
				life = 0.07,
			})
		end
		if e - lastDust > 0.045 then
			lastDust = e
			local back = unit(Vector3.new(-d.X, 0, -d.Z), away)
			FX.mesh("streak", {
				cf = ArtKit.along(p + back * 1.2 + VolumeFX.dir(0) * 1.1, back),
				size = Vector3.new(0.3, 2.4 + tier * 0.5, 0.3),
				toSize = Vector3.new(0.1, 4 + tier * 0.6, 0.1),
				color = WHITE,
				toColor = k.neon,
				t = 0.2,
				toT = 1,
				life = 0.14,
			})
			local g = FX.ground(root.Position, victim)
			if g.hit and g.material ~= GLASS then
				FX.emit(
					CFrame.new(g.pos + UP * 0.4),
					T.dustSoft,
					{ count = 1, color = dustOf(g), scale = 0.55 }
				)
			end
		end
		FX.others = was
	end)
	FX.others = prev
	if (mine or me) and tierName ~= "light" then
		FX.shake(0.35)
	end
end

-- ------------------------------------------------------------------ the module

local function cast(c: Ctx)
	local k = kitOf(c)
	castAt = { fx = FX.now() - c.late, real = os.clock() - c.late }
	if c.spec.move == "x" then
		chainSpin(c, k)
	else
		hookPull(c, k)
	end
end

local HookSwords: BladesRegistry.BladeModule = {
	cast = cast,
	hit = hit,
}

return HookSwords
