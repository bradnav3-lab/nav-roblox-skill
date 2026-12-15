--!strict
-- Greatsword: the class's moves (the blades overhaul, 2026-11-10; docs/blades/greatsword.md, brief
-- docs/BLADES_OVERHAUL.md section 4). The owner asked for the swords' skills to look "way more dramatic depending on the
-- rarity of the sword ... almost as dramatic as the arts in an anime way". A greatsword is WEIGHT: every shape here is
-- slow, thick and heavy, and the cut goes on through the ground after the blade has stopped.
--   * Z Cleave: the swing is drawn as a thick fan of the blade's light laid frame by frame where the blade really
--     passes; where the point comes down the ground is cleaved, slabs heaved up either side of a split that runs on.
--   * X Ground Rend: the blade is driven into the ground and the cut runs the move's real line at the server's
--     speed: a fin of the blade's light ploughing along, the earth thrown up in slabs either side behind it.
--   * C Breaker Tide (the Tidebreaker's signature): the sea drawn into the blade under a dimmed sky, then one flat
--     swing throws a colossal curling wave of real water that runs the whole line, hits four times and crashes at
--     its far end; the ground is left wet and streaming.
-- One move, four sizes: the same shapes at every rarity, bigger and with more layers as it climbs. Colours come from
-- the blade's look only; what its element is made of comes from its garnish (the sea = real water, frost = clear
-- ice, arcs, light, and plain rock and sparks for everything else), so a greatsword added later just works. Times
-- follow the server (hitAt, a line's sweep over activeFor, its pulses) and the clips' markers; everything runs on
-- effect time as the caster's.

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

-- what the blade's element is made of (from its garnish; anything not listed is rock and sparks)
type Element = "water" | "ice" | "arc" | "light" | "stone"
local ELEMENT: { [string]: Element } = {
	spray = "water",
	drops = "water",
	coral = "water",
	frost = "ice",
	arcs = "arc",
	lantern = "light",
	moon = "light",
}

type Kit = {
	tier: number, -- 1..4 (Mythical reads Legendary)
	look: BladeKit.Look,
	el: Element,
	neon: Color3, -- the blade's light
	core: Color3,
	mid: Color3,
	edge: Color3,
	sea: Color3, -- a body of the blade's water (glass)
}

-- the held sword: the mesh part and its blade's two ends in the part's space
type Held = { part: BasePart, base: Vector3, tip: Vector3 }

local UP = Vector3.yAxis
local WHITE = Color3.new(1, 1, 1)
local NEON = Enum.Material.Neon
local GLASS = Enum.Material.Glass
local DUST = Color3.fromRGB(214, 196, 162)
local EARTH = Color3.fromRGB(128, 100, 74)
local HANDOFF = 0.004
local ROCKY: { [Enum.Material]: boolean } = {
	[Enum.Material.Slate] = true,
	[Enum.Material.Rock] = true,
	[Enum.Material.Basalt] = true,
	[Enum.Material.Sandstone] = true,
	[Enum.Material.Limestone] = true,
	[Enum.Material.Sand] = true,
	[Enum.Material.Ground] = true,
	[Enum.Material.Concrete] = true,
	[Enum.Material.Cobblestone] = true,
	[Enum.Material.Granite] = true,
	[Enum.Material.Mud] = true,
	[Enum.Material.Salt] = true,
}

-- ------------------------------------------------------------------ small things

local function unit(v: Vector3, default: Vector3): Vector3
	return if v.Magnitude > 1e-4 then v.Unit else default
end

local function outEase(x: number): number
	local q = math.clamp(x, 0, 1)
	return 1 - (1 - q) * (1 - q)
end

local function piece(name: string, fallback: string): string
	return if ArtKit.has(name) then name else fallback
end

local function kitOf(c: Ctx): Kit
	local look = c.look
	local pal = look.pal
	return {
		tier = math.clamp(c.tier, 1, 4),
		look = look,
		el = ELEMENT[look.garnish] or "stone",
		neon = look.neon,
		core = pal.core,
		mid = pal.mid,
		edge = pal.edge,
		sea = pal.mid:Lerp(pal.edge, 0.42),
	}
end

local function markers(c: Ctx): { [string]: number }
	local spec = c.spec
	local name = StandIns.clip(spec.slot, spec.item, spec.move, spec.index)
	local clip = if name then (AnimIds.clips :: any)[name] else nil
	return if clip and type(clip.markers) == "table" then clip.markers else {}
end

-- The sword as it is really held: the kit mesh welded to the right hand (it runs along the part's -Z: the pommel at
-- +half its length, the point at -half; the long two-hand grip takes the first third). The server's invisible
-- blade box stands in until the kit is in.
local function heldOf(c: Ctx): Held?
	local held = c.model:FindFirstChild("EB_Weapon")
	if held then
		for _, ch in held:GetChildren() do
			if ch:IsA("MeshPart") then
				local half = ch.Size.Z / 2
				local h: Held = {
					part = ch,
					base = Vector3.new(0, 0, half - ch.Size.Z * 0.31),
					tip = Vector3.new(0, 0, -half),
				}
				return h
			end
		end
	end
	if c.blade and c.blade.Parent then
		return { part = c.blade, base = BladeKit.GUARD, tip = BladeKit.TIP }
	end
	return nil
end

-- The blade's base and point in the world now (a stand-in ahead of the chest when nothing is held).
local function edgeNow(c: Ctx, h: Held?): (Vector3, Vector3)
	if h and h.part:IsDescendantOf(workspace) then
		local cf = h.part.CFrame
		return cf:PointToWorldSpace(h.base), cf:PointToWorldSpace(h.tip)
	end
	local fwd = ArtKit.basis(c)
	local hand = ArtKit.hand(c, "RightHand")
	return hand, hand + fwd * 3.8
end

local function carrier(at: Vector3): Part
	local p = Instance.new("Part")
	p.Name = "EB_GreatCarrier"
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

-- The earth under g as it comes up: rocky ground keeps its own stone; grass, wood and floors give up packed earth.
local function soil(g: FX.Ground): (Color3, Enum.Material)
	if ROCKY[g.material] then
		return g.color, g.material
	end
	return EARTH:Lerp(g.color, 0.08), Enum.Material.Slate
end

local function dustOf(g: FX.Ground): Color3
	local col = soil(g)
	return col:Lerp(DUST, 0.45)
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

-- The blade's own trail through a cut (the Iron Jian's approved ribbons, in this blade's gleam, on the real mesh
-- from the top of the grip to the point; no white flash on the textured sword).
local function edgeTrail(c: Ctx, k: Kit, h: Held?, seconds: number, life: number)
	if not h or not h.part:IsDescendantOf(workspace) or seconds <= 0.01 then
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
	band(0, 1, 0.6, 0.5, tint)
	band(0.45, 1, 0.42, 0.7, tint)
	band(0.93, 1, 0, 1, ColorSequence.new(WHITE))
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

-- Rocks of the ground's own stone thrown out of `at`.
local function rocks(
	c: Ctx,
	g: FX.Ground,
	at: Vector3,
	dir: Vector3,
	speed: number,
	count: number,
	size: number,
	minor: boolean?
)
	if count <= 0 then
		return
	end
	local col, mat = soil(g)
	WaterFX.rocks({
		at = at,
		dir = dir,
		speed = speed,
		count = count,
		size = size,
		spread = 0.6,
		color = col,
		material = mat,
		ignore = c.model,
		rest = 1.1,
		minor = minor,
	})
end

-- The white-hot heart of an impact: white for a frame or two, then the blade's light inside its own glow.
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
		life = 0.28,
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
		life = 0.4,
		ease = "out",
	})
	if lit then
		ArtKit.light(at, k.mid, size * 2.4, 2.4, 0.45)
	end
end

-- A gleam that runs the edge from the grip to the point while the blade is held up (the wind-up's tell).
local function gleam(c: Ctx, k: Kit, h: Held?, life: number)
	if not h or not h.part:IsDescendantOf(workspace) or life <= 0.04 then
		return
	end
	if not ArtKit.seen(c, h.part.Position) then
		return
	end
	local s = BladeKit.by(k.tier, 0.9, 1.05, 1.3, 1.7)
	local look = CFrame.Angles(0, math.pi / 2, 0) -- (a ball stretched along the blade)
	FX.mesh("ball", {
		cf = CFrame.new(h.base) * look,
		toCF = CFrame.new(h.tip) * look,
		size = Vector3.new(s * 1.8, s * 0.5, s * 0.5),
		toSize = Vector3.new(s * 2.6, s, s),
		color = WHITE,
		toColor = k.neon,
		t = 0.05,
		toT = 0.3,
		life = life,
		ease = "inout",
		follow = h.part,
	})
	FX.mesh("ball", {
		cf = CFrame.new(h.tip),
		size = Vector3.one * 0.3,
		toSize = Vector3.one * s * 2.2,
		color = k.neon,
		t = 0.85,
		toT = 0.6,
		life = life,
		ease = "in",
		follow = h.part,
	})
end

-- (Rare and up) the blade charges: a sheath of its light swells along it and its element is drawn in; a water
-- blade is wrapped in a coil of real water that rides it until the cut.
local function sheath(c: Ctx, k: Kit, h: Held?, life: number)
	if not h or not h.part:IsDescendantOf(workspace) or life <= 0.06 then
		return
	end
	if not ArtKit.seen(c, h.part.Position) then
		return
	end
	local part, base, tip = h.part, h.base, h.tip
	local len = (tip - base).Magnitude
	local w = BladeKit.by(k.tier, 0.7, 0.7, 0.95, 1.3)
	FX.mesh("cylinder", {
		cf = CFrame.new((base + tip) / 2) * CFrame.Angles(0, math.pi / 2, 0),
		size = Vector3.new(len * 0.9, 0.25, 0.25),
		toSize = Vector3.new(len * 1.1, w, w),
		color = k.neon,
		toColor = WHITE:Lerp(k.neon, 0.5),
		t = 0.85,
		toT = 0.45,
		life = life,
		ease = "in",
		follow = part,
	})
	if k.el == "water" then
		local a, b = edgeNow(c, h)
		WaterFX.body({
			update = function()
				if part:IsDescendantOf(workspace) then
					a, b = part.CFrame:PointToWorldSpace(base), part.CFrame:PointToWorldSpace(tip)
				end
			end,
			path = function(e, u)
				local axis = unit(b - a, UP)
				local s1 = unit(axis:Cross(UP), Vector3.xAxis)
				local s2 = axis:Cross(s1)
				local ang = u * math.pi * 5 - e * 22
				local rr = 0.32 + 0.14 * math.sin(u * math.pi)
				return a:Lerp(b, u) + s1 * (math.cos(ang) * rr) + s2 * (math.sin(ang) * rr)
			end,
			width = function(e)
				return w * 0.45 * math.clamp(e / 0.1, 0.3, 1)
			end,
			life = life,
			color = k.sea,
			highlight = k.core,
			thin = "far",
			fall = true,
			ignore = c.model,
			full = c.mine,
		})
		return
	end
	ArtKit.every(c, life - 0.02, 0.035, function()
		if not part:IsDescendantOf(workspace) then
			return
		end
		local to = part.CFrame:PointToWorldSpace(base:Lerp(tip, 0.2 + 0.8 * math.random()))
		local from = to + VolumeFX.dir(0.3) * (2.2 + math.random() * 1.8)
		VolumeFX.puff({
			at = from,
			vel = (to - from) * 7,
			size = if k.el == "ice" then 0.4 else 0.3,
			toSize = 0.08,
			life = 0.15,
			colors = { k.neon, WHITE },
			alpha = { 0.5, 0 },
			material = if k.el == "ice" then GLASS else NEON,
			minor = true,
		})
	end)
end

-- A slab of the ground heaved up at pos (w wide, h tall), leaning `tilt` degrees toward `lean`; it stands for
-- `hold`, then sinks back. Stones shed off its top as it breaks through, dust off its foot.
local function slab(
	c: Ctx,
	g: FX.Ground,
	pos: Vector3,
	w: number,
	h: number,
	lean: Vector3,
	tilt: number,
	hold: number
)
	if not ArtKit.seen(c, pos) then
		return
	end
	local col, mat = soil(g)
	local dir = ArtKit.flat(lean)
	local base = CFrame.lookAt(pos, pos + dir)
		* CFrame.Angles(math.rad(-tilt), 0, 0)
		* CFrame.Angles(0, math.random() * 0.5 - 0.25, 0)
	local up = base * CFrame.new(0, h * 0.5 - 0.3, 0)
	local down = base * CFrame.new(0, -h * 0.55, 0)
	local size = Vector3.new(w, h, w * 0.8)
	local name = if math.random() < 0.5 then "slab_a" else "slab_b"
	local rise = 0.12
	FX.mesh(name, {
		cf = down,
		toCF = up,
		size = size,
		color = col,
		material = mat,
		t = 0,
		toT = 0,
		life = rise,
		ease = "back",
	})
	FX.after(rise * 0.7, function()
		local top = (base * CFrame.new(0, h - 0.3, 0)).Position
		rocks(
			c,
			g,
			top,
			UP + dir * 0.8,
			9 + h,
			ArtKit.n(c, math.clamp(w, 1, 3), top, 1),
			math.clamp(w * 0.22, 0.35, 0.8),
			true
		)
	end)
	FX.after(rise - HANDOFF, function()
		FX.mesh(name, {
			cf = up,
			size = size,
			color = col,
			material = mat,
			t = 0,
			toT = 0,
			life = hold + HANDOFF,
		})
		FX.after(hold, function()
			FX.mesh(name, {
				cf = up,
				toCF = down,
				size = size,
				color = col,
				material = mat,
				t = 0,
				toT = 0,
				life = 0.45,
				ease = "in",
			})
		end)
	end)
end

-- One stretch of the split from a to b: the dark tear, and from Rare up the blade's light left burning in it.
local function tear(c: Ctx, k: Kit, a: Vector3, b: Vector3, w: number, life: number)
	local d = b - a
	local len = d.Magnitude
	if len < 0.2 then
		return
	end
	local g = ArtKit.ground(c, (a + b) / 2 + UP * 2)
	if not g.hit or g.material == GLASS or not ArtKit.seen(c, g.pos) then
		return
	end
	local fwd = unit(d - g.normal * d:Dot(g.normal), Vector3.xAxis)
	local cf = CFrame.fromMatrix(g.pos + g.normal * 0.07, fwd:Cross(g.normal), g.normal, -fwd)
		* CFrame.Angles(0, (math.random() - 0.5) * 0.3, 0)
	local col = soil(g)
	FX.mesh("block", {
		cf = cf,
		size = Vector3.new(w * 0.4, 0.12, len * 1.2),
		toSize = Vector3.new(w, 0.12, len * 1.2),
		color = col:Lerp(Color3.new(), 0.78),
		material = Enum.Material.Slate,
		t = 0,
		toT = 1,
		fadeAt = 0.75,
		life = life,
		ease = "expo",
	})
	if k.tier >= 3 then
		FX.mesh("block", {
			cf = cf * CFrame.new(0, 0.05, 0),
			size = Vector3.new(w * 0.45, 0.14, len * 1.15),
			toSize = Vector3.new(w * 0.12, 0.14, len * 1.15),
			color = WHITE,
			toColor = k.neon,
			t = 0.05,
			toT = 1,
			fadeAt = 0.25,
			life = life * (if k.tier >= 4 then 0.75 else 0.5),
		})
	end
end

-- A spike of clear ice driven up out of `base`: it stands for `hold`, then shatters and falls.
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
	FX.mesh(name, {
		cf = ArtKit.along(base - d * (len * 0.4), d),
		toCF = up,
		size = size,
		color = WHITE,
		toColor = color,
		material = GLASS,
		t = 0.1,
		toT = 0.1,
		life = 0.1,
		ease = "back",
	})
	FX.after(0.1 - HANDOFF, function()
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
				size = math.clamp(len * 0.2, 0.35, 0.9),
				spread = 0.9,
				color = color,
				material = GLASS,
				rest = 0.8,
				ignore = c.model,
			})
		end)
	end)
end

-- A jet of real water out of the ground at g: narrow at the foot, fat at the head, `h` tall, leaning along `lean`;
-- it falls back and splashes.
local function spout(c: Ctx, k: Kit, g: FX.Ground, h: number, lean: Vector3, w: number)
	if not ArtKit.seen(c, g.pos) then
		return
	end
	local foot = g.pos
	local life = 0.3 + h * 0.022
	WaterFX.body({
		path = function(e, u)
			local grow = outEase(e / (life * 0.55))
			local y = h * grow * u
			return foot + UP * y + lean * (u * u * h * 0.14 * grow)
		end,
		width = function(e)
			return w * math.clamp(e / 0.08, 0.35, 1)
		end,
		life = life,
		color = k.sea,
		highlight = k.core,
		thin = "near",
		ripple = 0.8,
		ignore = c.model,
		full = c.mine,
	})
	WaterFX.crown(foot, g.normal, math.clamp(w * 1.3, 1.6, 5), k.sea, 1.3, 9)
end

-- The blade's element coming up out of the ground at g (Rare and up; power about 1, 2 for the big ones).
local function erupt(c: Ctx, k: Kit, g: FX.Ground, lean: Vector3, power: number, hold: number)
	if not g.hit or not ArtKit.seen(c, g.pos) then
		return
	end
	local el = k.el
	local at = g.pos + UP * 0.4
	if el == "water" then
		if g.material == GLASS then
			WaterFX.crown(g.pos, g.normal, 2 + power, k.sea, 1.3, 9)
		else
			spout(c, k, g, 3.5 + 3 * power, lean, 0.9 + 0.45 * power)
			WaterFX.wet(g.pos, g.normal, 3 + 2 * power, hold * 2.2)
		end
		WaterFX.drops({
			at = at,
			dir = UP + lean * 0.5,
			speed = 15 + 5 * power,
			count = ArtKit.n(c, 4 * power, at, 2),
			size = 0.55,
			spread = 0.5,
			color = k.mid,
			ignore = c.model,
		})
	elseif el == "ice" then
		for i = 1, ArtKit.n(c, 1 + power, at, 1) do
			spike(
				c,
				k,
				g.pos + VolumeFX.dir(0) * (0.5 * i),
				UP + lean * 0.5 + VolumeFX.dir(0) * 0.3,
				2 + 1.6 * power + math.random(),
				hold * (0.5 + 0.3 * math.random())
			)
		end
		FX.mesh("decal", {
			tex = "frost",
			cf = FX.onGround(g, math.random() * 6.28) * CFrame.new(0, 0.05, 0),
			size = Vector3.new(3, 0.05, 3),
			toSize = Vector3.new(4 + 3 * power, 0.05, 4 + 3 * power),
			color = k.mid:Lerp(WHITE, 0.55),
			t = 0.08,
			toT = 1,
			fadeAt = 0.7,
			life = hold,
			ease = "expo",
		})
		ArtKit.sheet(c, at, T.frostMist, 2, k.mid:Lerp(WHITE, 0.5), 0.7 + 0.2 * power)
	elseif el == "arc" then
		for _ = 1, ArtKit.n(c, 1 + power, at, 1) do
			local to = at + unit(UP + lean * 0.4 + VolumeFX.dir(0) * 0.7, UP) * (4 + 3 * power)
			ArtKit.bolt(c, at, to, {
				width = 0.34,
				color = k.neon,
				life = 0.24,
				flicker = 2,
				branches = 1,
			})
		end
	elseif el == "light" then
		for _ = 1, ArtKit.n(c, 5 * power, at, 2) do
			VolumeFX.puff({
				at = at + VolumeFX.dir(0) * 0.8,
				vel = unit(UP + VolumeFX.dir(0.2) * 0.5, UP) * (5 + 5 * math.random()),
				size = 0.5,
				toSize = 0.12,
				life = 0.9 + 0.6 * math.random(),
				colors = { WHITE, k.neon, k.neon },
				alpha = { 0, 0.15, 1 },
				rise = 5,
				drag = 1.4,
			})
		end
	else
		sparks(
			at,
			UP + lean * 0.4,
			18 + 5 * power,
			ArtKit.n(c, 6 * power, at, 3),
			k.neon,
			0.36,
			0.5
		)
		rocks(c, g, at, UP + lean * 0.5, 17 + 4 * power, ArtKit.n(c, 2 * power, at, 1), 0.6)
	end
end

-- ------------------------------------------------------------------ the heavy arc

type FanOpts = {
	from: number, -- the swing's window, seconds into the cast
	to: number,
	ext: number, -- how far past the point the arc reaches (a share of the blade's length)
	thick: number,
	life: number,
	echo: boolean?, -- a second, wider arc of light a beat behind (Legendary)
	wet: boolean?, -- sea water rides the arc and is thrown off it (a water blade, Rare and up)
}

-- The swing drawn as a thick fan: ribbons laid in the blade's own plane from the top of the grip out past the point
-- (the Iron Jian's trail grown to a greatsword's weight), stacked across the blade's thickness so the arc has a body,
-- with a white-hot rim that cools to the blade's light. It is exactly the arc the sword cut.
local function fan(c: Ctx, k: Kit, h: Held?, o: FanOpts)
	ArtKit.cue(c, o.from, function()
		if not h or not h.part:IsDescendantOf(workspace) then
			return
		end
		local part = h.part
		local opacity = if c.mine then 1 else FX.settings.otherOpacity
		if opacity <= 0.02 or not ArtKit.seen(c, part.Position) then
			return
		end
		local span = o.to - o.from
		local base = h.base
		local outer = h.base + (h.tip - h.base) * (1 + o.ext)
		local made: { Instance } = {}
		local trails: { Trail } = {}
		local slow = math.clamp(FX.quality(), 0.5, 1)
		local function band(
			u0: number,
			u1: number,
			x: number,
			t: number,
			light: number,
			col: ColorSequence,
			life: number
		)
			local a0 = Instance.new("Attachment")
			a0.Position = base:Lerp(outer, u0) + Vector3.new(x, 0, 0)
			a0.Parent = part
			local a1 = Instance.new("Attachment")
			a1.Position = base:Lerp(outer, u1) + Vector3.new(x, 0, 0)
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
				NumberSequenceKeypoint.new(0.6, t0 + (1 - t0) * 0.45),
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
		local body = ColorSequence.new({
			ColorSequenceKeypoint.new(0, k.mid:Lerp(WHITE, 0.45)),
			ColorSequenceKeypoint.new(0.25, k.mid),
			ColorSequenceKeypoint.new(1, k.edge),
		})
		local rim = ColorSequence.new({
			ColorSequenceKeypoint.new(0, WHITE),
			ColorSequenceKeypoint.new(0.3, k.mid:Lerp(WHITE, 0.5)),
			ColorSequenceKeypoint.new(1, k.mid),
		})
		-- the slab's two faces and its middle, then the cutting rim on each
		local half = o.thick / 2
		local layers: { number } = if slow >= 0.7 then { -half, 0, half } else { -half, half }
		for _, x in layers do
			band(0, 1, x, 0.5, 0.35, body, o.life)
			band(0.74, 1, x, 0.08, 0.9, rim, o.life * 0.8)
		end
		band(0.96, 1, 0, 0, 1, ColorSequence.new(WHITE), o.life * 0.7)
		FX.after(span, function()
			for _, tr in trails do
				tr.Enabled = false
			end
			FX.after(o.life + 0.1, function()
				for _, inst in made do
					inst:Destroy()
				end
			end)
		end)

		-- what the arc throws off its outer edge, and (Legendary) the path it took, for the echo
		local path: { Vector3 } = {}
		local last = part.CFrame:PointToWorldSpace(outer)
		local track = if o.wet then FX.track(part, base:Lerp(outer, 0.9), 0.5) else nil
		if track then
			-- sea water rides the arc: a body streaming back along the point's own path, let go to fall
			local tr = track
			WaterFX.body({
				update = function()
					tr.record()
				end,
				path = function(_e, u)
					return tr.at(u * 0.13)
				end,
				width = function(e)
					return (0.8 + o.thick * 0.7) * math.clamp(e / 0.05, 0.3, 1)
				end,
				life = span + 0.06,
				color = k.sea,
				highlight = k.core,
				thin = "far",
				ignore = c.model,
				full = c.mine,
			})
		end
		local lastShed = 0
		ArtKit.tickAs(c, span + 0.02, function(e)
			if not part:IsDescendantOf(workspace) then
				return
			end
			local p = part.CFrame:PointToWorldSpace(outer)
			local motion = p - last
			if motion.Magnitude < 0.3 then
				return
			end
			last = p
			if o.echo then
				table.insert(path, p)
			end
			if e - lastShed < 0.025 then
				return
			end
			lastShed = e
			if o.wet then
				WaterFX.drops({
					at = p,
					dir = motion + UP * 1.5,
					speed = 15,
					count = ArtKit.n(c, 2, p, 1),
					size = 0.55,
					spread = 0.35,
					color = k.mid,
					ignore = c.model,
				})
			elseif k.tier >= 2 then
				BladeKit.shed(k.look, p, motion * 14, 1, false)
			end
		end)
		if o.echo then
			-- the echo cut: the same arc again as a line of light, wider and further out, after the blade has passed
			local fwd = ArtKit.basis(c)
			FX.after(span + 0.07, function()
				local r = ArtKit.root(c)
				local pivot = if r then r.Position else last
				local prev: Vector3? = nil
				for i, p in path do
					local q = pivot + (p - pivot) * 1.22 + fwd * 1.2
					local from = prev
					prev = q
					if from then
						local d = q - from
						local w = 0.55 * math.sin(math.pi * (i - 1) / math.max(#path - 1, 1)) + 0.2
						FX.mesh("cylinder", {
							cf = ArtKit.alongX((from + q) / 2, d),
							size = Vector3.new(d.Magnitude * 1.15, w, w),
							toSize = Vector3.new(d.Magnitude * 1.15, w * 0.3, w * 0.3),
							color = WHITE,
							toColor = k.mid,
							t = 0.05,
							toT = 1,
							fadeAt = 0.25,
							life = 0.3,
							delay = 0.008 * i,
						})
						FX.mesh("cylinder", {
							cf = ArtKit.alongX((from + q) / 2, d),
							size = Vector3.new(d.Magnitude * 1.15, w * 3, w * 3),
							color = k.mid,
							t = 0.75,
							toT = 1,
							life = 0.24,
							delay = 0.008 * i,
						})
					end
				end
			end)
		end
	end)
end

-- ------------------------------------------------------------------ the cut through the ground

type RendOpts = {
	from: number, -- studs ahead of the caster where the split starts
	to: number, -- and ends
	run: number, -- seconds it takes (a line: the server's sweep)
	step: number, -- studs between tears
	width: number, -- how far out the slabs stand either side
	tearW: number,
	slab0: number, -- the slabs' height at the start (0 = none)
	slab1: number, -- and at the end
	both: boolean, -- slabs on both sides of every tear (else alternate)
	fin: number, -- the fin's height (0 = none)
	life: number, -- the aftermath
	eruptEvery: number, -- the element comes up at every nth tear (0 = never)
	power: number,
	-- a chevron wake (a line that runs away from the camera): by the end of the line the slabs stand this many studs
	-- further out either side, lean outward, and throw their stones sideways; spires stand outside them from Rare
	wake: number?,
	flanks: boolean?, -- the element comes up on both flanks of the split in turn (else out of the split, one side)
}

-- The cut going on through the ground: from `from` to `to` studs ahead along d, over `run`. A fin of the blade's
-- light ploughs along at its head; behind it the ground tears, slabs are heaved up either side, stones and dust fly,
-- and on rarer blades the element comes up out of the split a beat later.
local function rend(c: Ctx, k: Kit, origin: Vector3, d: Vector3, o: RendOpts)
	local side = d:Cross(UP)
	local tier = k.tier
	local steps = math.max(1, math.floor((o.to - o.from) / o.step + 0.5))
	local prevAt = origin + d * o.from
	for i = 1, steps do
		FX.after(o.run * i / steps, function()
			local q = i / steps
			local dist = o.from + (o.to - o.from) * q
			local p = origin + d * dist + side * ((math.random() - 0.5) * o.tearW * 0.6)
			local a = prevAt
			prevAt = p
			local g = ArtKit.ground(c, p + UP * 3)
			if not g.hit or not ArtKit.seen(c, g.pos) then
				return
			end
			if g.material == GLASS then
				-- over water the cut throws a wall of spray instead of tearing ground
				WaterFX.crown(g.pos, g.normal, 1.6 + o.width * 0.25, k.sea, 1.3, 9)
				return
			end
			tear(c, k, a, p, o.tearW * (0.7 + 0.5 * q), o.life)
			local h = o.slab0 + (o.slab1 - o.slab0) * q
			local wake = o.wake or 0
			-- how far out the wake stands here: it widens down the line into a chevron
			local out = o.width + wake * q
			if h > 0.4 then
				local signs: { number } = if o.both
					then { 1, -1 }
					else { if i % 2 == 0 then 1 else -1 }
				local hold = math.min(o.life * 0.45, 0.5 + 0.25 * tier)
				for _, s in signs do
					local at = g.pos + side * (s * out * (0.85 + 0.25 * math.random()))
					local gs = if wake > 0 then ArtKit.ground(c, at + UP * 3) else g
					if gs.hit and gs.material ~= GLASS then
						slab(
							c,
							gs,
							Vector3.new(at.X, gs.pos.Y, at.Z),
							h * (0.55 + 0.2 * math.random()),
							h * (0.85 + 0.3 * math.random()),
							if wake > 0 then side * s + d * 0.2 else side * s + d * 0.35,
							(if wake > 0 then 24 else 16) + 10 * math.random(),
							hold
						)
						if wake > 0 then
							-- thrown out sideways and up, clear of the fighter's silhouette
							rocks(
								c,
								gs,
								gs.pos + UP * 0.5,
								side * (s * 1.2) + UP,
								17 + 2 * tier,
								if tier >= 4 then 2 else 1,
								0.45 + 0.1 * tier,
								true
							)
							if tier >= 3 and i % 2 == 0 then
								-- a spire outside the slab: taller, thinner, leaning further out
								local sp = g.pos + side * (s * out * 1.5)
								local gp = ArtKit.ground(c, sp + UP * 3)
								if gp.hit and gp.material ~= GLASS then
									slab(
										c,
										gp,
										gp.pos,
										h * 0.38,
										h * 1.7,
										side * s + d * 0.1,
										30,
										hold
									)
								end
							end
						end
					end
				end
				if wake > 0 and tier >= 2 and i % 3 == 0 then
					local s = if (i // 3) % 2 == 0 then 1 else -1
					ArtKit.sheet(
						c,
						g.pos + side * (s * out * 1.2) + UP * 0.6,
						T.dustSoft,
						1,
						dustOf(g),
						0.4 + 0.05 * tier
					)
				end
			end
			if wake <= 0 then
				rocks(
					c,
					g,
					g.pos + UP * 0.3,
					UP + d * 0.4,
					14 + 2 * tier,
					1,
					0.45 + 0.1 * tier,
					true
				)
			end
			if tier >= 2 then
				BladeKit.shed(k.look, g.pos + UP * 0.6, UP * 12 + d * 6, 2, true)
			end
			if o.eruptEvery > 0 and i % o.eruptEvery == 0 then
				local s = if (i // o.eruptEvery) % 2 == 0 then 1 else -1
				if o.flanks then
					-- both flanks of the split in turn, between the split and the slabs
					for n, sd in { s, -s } do
						FX.after(0.08 + 0.12 * (n - 1), function()
							local gf = ArtKit.ground(c, g.pos + side * (sd * out * 0.55) + UP * 3)
							erupt(
								c,
								k,
								gf,
								side * sd * 0.7 + d * 0.2,
								o.power * (0.75 + 0.9 * q),
								o.life
							)
						end)
					end
				else
					FX.after(0.1, function()
						erupt(c, k, g, side * s * 0.6 + d * 0.3, o.power * (0.75 + 0.9 * q), o.life)
					end)
				end
			end
		end)
	end

	-- the fin: the cut itself, standing out of the ground at the head of the split
	if o.fin <= 0 or not ArtKit.seen(c, origin) then
		return
	end
	local H = o.fin
	local L = H * 1.5
	local thick = BladeKit.by(tier, 0.5, 0.62, 0.85, 1.2)
	local start = origin + d * o.from
	local car = carrier(start)
	local finLife = o.run + 0.14
	-- a long run's fin grows as it goes, so it holds its size on screen as it runs away from the camera behind
	local grow = 1 + math.clamp((o.to - o.from) / 40, 0, 1) * 0.9
	local footY = start.Y - 3
	FX.mesh(piece("ak_blade", "crescent"), {
		cf = CFrame.identity,
		size = Vector3.new(L * 0.5, thick, H * 0.5),
		toSize = Vector3.new(L * grow, thick * grow, H * grow),
		color = k.mid,
		toColor = k.neon,
		t = 0.12,
		toT = 1,
		fadeAt = 0.86,
		life = finLife,
		sizeEase = "out",
		follow = car,
	})
	-- its white-hot heart, and the glow round it
	FX.mesh(piece("ak_blade", "crescent"), {
		cf = CFrame.new(0, 0, H * 0.08),
		size = Vector3.new(L * 0.36, thick * 1.15, H * 0.34),
		toSize = Vector3.new(L * 0.78 * grow, thick * 1.15 * grow, H * 0.72 * grow),
		color = WHITE,
		toColor = WHITE:Lerp(k.neon, 0.5),
		t = 0,
		toT = 1,
		fadeAt = 0.86,
		life = finLife,
		sizeEase = "out",
		follow = car,
	})
	FX.mesh(piece("ak_slash", "crescent"), {
		cf = CFrame.new(0, 0, -H * 0.1),
		size = Vector3.new(L * 0.6, thick * 2.4, H * 0.7),
		toSize = Vector3.new(L * 1.3 * grow, thick * 2.4 * grow, H * 1.5 * grow),
		color = k.mid,
		t = 0.72,
		toT = 1,
		fadeAt = 0.8,
		life = finLife,
		sizeEase = "out",
		follow = car,
	})
	if k.el == "water" and tier >= 3 then
		FX.mesh(piece("ak_blade", "crescent"), {
			cf = CFrame.new(-L * 0.12, 0, H * 0.05),
			size = Vector3.new(L * 0.6, thick * 1.8, H * 0.45),
			toSize = Vector3.new(L * 1.2 * grow, thick * 1.8 * grow, H * 0.9 * grow),
			color = k.sea,
			material = GLASS,
			t = 0.3,
			toT = 1,
			fadeAt = 0.86,
			life = finLife,
			sizeEase = "out",
			follow = car,
		})
	end
	local lastGhost = 0
	ArtKit.tickAs(c, finLife + 0.1, function(e)
		if e >= finLife then
			car:Destroy()
			return
		end
		local q = math.clamp(e / o.run, 0, 1)
		local p = origin + d * (o.from + (o.to - o.from) * q)
		local g = ArtKit.ground(c, Vector3.new(p.X, footY + 4, p.Z))
		if g.hit then
			footY = g.pos.Y
		end
		-- it sinks back into the ground as the cut runs out
		local sink = math.clamp((e - o.run) / 0.14, 0, 1)
		local foot = Vector3.new(p.X, footY + H * (1 + (grow - 1) * q) * (0.42 - 0.7 * sink), p.Z)
		-- standing in the cut's own plane, its sharp edge up, leaning into its run
		car.CFrame = CFrame.fromMatrix(foot, d, side, -UP) * CFrame.Angles(0, math.rad(-12), 0)
		if tier >= 3 and e - lastGhost > 0.07 and sink <= 0 then
			lastGhost = e
			-- afterimages of the fin left standing in its wake
			FX.mesh(piece("ak_slash", "crescent"), {
				cf = car.CFrame,
				size = Vector3.new(L * 0.9, thick * 0.6, H * 0.85),
				toSize = Vector3.new(L * 0.7, thick * 0.2, H * 1.15),
				color = k.neon,
				toColor = k.edge,
				t = 0.45,
				toT = 1,
				life = 0.26,
			})
			sparks(foot, UP - d * 0.6, 15, ArtKit.n(c, 2, foot, 1), k.neon, 0.3, 0.4, true)
		end
	end)
end

-- Where the blade comes down: a white heart, a 3D shock ring across the ground, stones and dust, and on rarer
-- blades the element's own burst.
local function slam(c: Ctx, k: Kit, g: FX.Ground, d: Vector3, size: number, punch: string)
	local tier = k.tier
	local at = g.pos + UP * 0.6
	ArtKit.punch(c, at, punch, k.mid)
	if not ArtKit.seen(c, at) then
		return
	end
	heart(c, k, at + UP * 0.5, size * 0.5, tier >= 3)
	ArtKit.ring(c, {
		at = g.pos + g.normal * 0.3,
		up = g.normal,
		r0 = 1,
		r1 = size,
		life = 0.3 + 0.03 * tier,
		color = if tier >= 4 then k.core:Lerp(k.mid, 0.4) else k.neon,
		toColor = k.neon,
		height = BladeKit.by(tier, 0.45, 0.5, 0.6, 0.75),
		t0 = 0.3,
	})
	if g.hit and g.material ~= GLASS then
		rocks(c, g, at, UP + d * 0.5, 20, ArtKit.n(c, 3 + 2 * tier, at, 2), 0.5 + 0.08 * tier)
		ArtKit.groundWave(c, g, size * 0.7, dustOf(g), 0.3, nil, 0.3 + 0.05 * tier)
		if tier >= 2 then
			FX.mesh("decal", {
				tex = "crack",
				cf = FX.onGround(g, math.random() * 6.28) * CFrame.new(0, 0.05, 0),
				size = Vector3.new(size * 0.6, 0.05, size * 0.6),
				toSize = Vector3.new(size * 1.1, 0.05, size * 1.1),
				color = (soil(g)):Lerp(Color3.new(), 0.6),
				t = 0,
				toT = 1,
				fadeAt = 0.7,
				life = BladeKit.by(tier, 0.6, 1.1, 2.2, 2.8),
				ease = "expo",
			})
		end
	elseif g.hit then
		WaterFX.crown(g.pos, g.normal, size * 0.5, k.sea, 1.2)
	end
	BladeKit.shed(k.look, at, UP * 14 + d * 8, ArtKit.n(c, 3 + tier, at, 2), true)
	if tier >= 3 then
		erupt(c, k, g, d, if tier >= 4 then 2 else 1.3, BladeKit.by(tier, 0.6, 1.1, 2.2, 2.8))
	end
end

-- The wind-up every greatsword move shares: the gleam down the edge, dust off the planted feet, the charge.
local function windup(c: Ctx, k: Kit, h: Held?, H: number, swing0: number)
	local tier = k.tier
	ArtKit.cue(c, 0.03, function()
		gleam(c, k, h, swing0 + 0.02)
		if tier >= 3 then
			sheath(c, k, h, H - 0.04)
		end
		local r = ArtKit.root(c)
		if not r or not ArtKit.seen(c, r.Position) then
			return
		end
		local g = ArtKit.ground(c, r.Position)
		if g.hit and g.material ~= GLASS then
			ArtKit.sheet(
				c,
				g.pos + UP * 0.4,
				T.dustSoft,
				1 + tier // 2,
				dustOf(g),
				0.7 + 0.1 * tier
			)
		end
		if tier >= 4 then
			-- the ground feels the weight gather: a ring closes on the feet and stones lift off the floor
			ArtKit.ring(c, {
				at = g.pos + g.normal * 0.2,
				up = g.normal,
				r0 = 8,
				r1 = 1.5,
				life = H - 0.06,
				color = k.mid,
				height = 0.4,
				t0 = 0.6,
				ease = "in",
			})
			if g.hit and g.material ~= GLASS then
				local col, mat = soil(g)
				for _ = 1, ArtKit.n(c, 7, g.pos, 3) do
					local p = ArtKit.inDisc(g.pos, 5.5) + UP * 0.2
					local s = 0.35 + math.random() * 0.4
					FX.mesh("rock_a", {
						cf = CFrame.new(p) * CFrame.Angles(math.random() * 6, math.random() * 6, 0),
						toCF = CFrame.new(p + UP * (1.5 + math.random() * 2.2)),
						size = Vector3.one * s,
						color = col,
						material = mat,
						t = 0,
						toT = 1,
						fadeAt = 0.8,
						life = H + 0.1,
						ease = "out",
					})
				end
			end
		end
	end)
	if tier >= 4 then
		ArtKit.charge(c, { color = k.neon, seconds = H, strength = 0.75 })
	end
end

-- ------------------------------------------------------------------ Z: Cleave

local function cleave(c: Ctx, k: Kit)
	local spec = c.spec
	local H = spec.hitAt
	local m = markers(c)
	local tier = k.tier
	local by = BladeKit.by
	local swing0 = math.clamp(m.Swing or (H - 0.06), 0.03, H - 0.02)
	local swing1 = math.max(m.SwingEnd or (H + 0.08), H + 0.03)
	local reach = if spec.range > 0 then spec.range else 9
	local after = by(tier, 0.6, 1.1, 2.2, 2.8)
	local h = heldOf(c)

	windup(c, k, h, H, swing0)
	ArtKit.cue(c, swing0, function()
		edgeTrail(c, k, h, swing1 - swing0, 0.14 + 0.015 * tier)
	end)
	fan(c, k, h, {
		from = swing0,
		to = swing1,
		ext = by(tier, 0.2, 0.34, 0.5, 0.64),
		thick = by(tier, 0.5, 0.65, 0.85, 1.2),
		life = by(tier, 0.24, 0.3, 0.38, 0.5),
		echo = tier >= 4,
		wet = k.el == "water" and tier >= 3,
	})

	-- the point comes down: the ground is cleaved, and the cut runs on through it
	ArtKit.cue(c, H, function()
		local r = ArtKit.root(c)
		if not r then
			return
		end
		local fwd = ArtKit.basis(c)
		local origin = r.Position
		local b, p = edgeNow(c, h)
		local tip = b + (p - b) * 1.3
		local out = math.clamp((tip - origin):Dot(fwd), 4.5, reach - 1)
		local g = ArtKit.ground(c, origin + fwd * out + UP * 2)
		slam(c, k, g, fwd, by(tier, 5, 6.5, 8, 11), by(tier, "light", "skill", "heavy", "finisher"))
		-- the split runs on from the point: full weight inside the move's real reach, thinning past it
		local split = by(tier, reach, reach + 1.5, reach + 4, reach + 8)
		rend(c, k, origin, fwd, {
			from = out,
			to = split,
			run = by(tier, 0.1, 0.13, 0.18, 0.24),
			step = by(tier, 2.2, 2.2, 2.4, 2.6),
			width = by(tier, 1.5, 1.9, 2.4, 3.1),
			tearW = by(tier, 0.8, 1, 1.3, 1.8),
			slab0 = by(tier, 1.5, 2.2, 3.2, 5.5),
			slab1 = by(tier, 1, 1.6, 2.4, 4),
			both = tier >= 3,
			fin = if tier >= 3 then by(tier, 0, 0, 3.2, 5) else 0,
			life = after,
			eruptEvery = if tier >= 3 then 2 else 0,
			power = if tier >= 4 then 1.5 else 1,
		})
		if tier >= 4 then
			-- a second shock stands up across the cut, and the far end of the split goes off a beat later
			ArtKit.ring(c, {
				at = g.pos + UP * 2,
				up = fwd,
				r0 = 1.5,
				r1 = 9,
				life = 0.4,
				color = k.core:Lerp(k.mid, 0.5),
				toColor = k.neon,
				height = 0.6,
				t0 = 0.4,
				delay = 0.05,
			})
			FX.after(0.34, function()
				local ge = ArtKit.ground(c, origin + fwd * split + UP * 2)
				if ge.hit then
					heart(c, k, ge.pos + UP, 4.5, true)
					erupt(c, k, ge, fwd, 2, after)
				end
			end)
		end
	end)
end

-- ------------------------------------------------------------------ X: Ground Rend

local function groundRend(c: Ctx, k: Kit)
	local spec = c.spec
	local H = spec.hitAt
	local m = markers(c)
	local tier = k.tier
	local by = BladeKit.by
	local swing0 = math.clamp(m.Swing or (H - 0.1), 0.03, H - 0.02)
	local swing1 = math.max(m.SwingEnd or (H + 0.04), H + 0.02)
	local range = if spec.range > 0 then spec.range else 40
	local W = if spec.width > 0 then spec.width else 8
	local run = math.max(spec.activeFor, 0.05)
	local after = by(tier, 0.6, 1.1, 2.2, 2.8)
	local h = heldOf(c)

	windup(c, k, h, H, swing0)
	ArtKit.cue(c, swing0, function()
		edgeTrail(c, k, h, swing1 - swing0, 0.14 + 0.015 * tier)
	end)
	fan(c, k, h, {
		from = swing0,
		to = swing1,
		ext = by(tier, 0.12, 0.2, 0.3, 0.4),
		thick = by(tier, 0.5, 0.6, 0.8, 1.1),
		life = by(tier, 0.2, 0.24, 0.3, 0.4),
		wet = k.el == "water" and tier >= 3,
	})

	ArtKit.cue(c, H, function()
		local r = ArtKit.root(c)
		if not r then
			return
		end
		local fwd, rightV = ArtKit.basis(c)
		local origin = r.Position
		local _, p = edgeNow(c, h)
		local out = math.clamp((p - origin):Dot(fwd), 3, 7)
		local g0 = ArtKit.ground(c, origin + fwd * out + UP * 2)
		slam(
			c,
			k,
			g0,
			fwd,
			by(tier, 4.5, 5.5, 7, 9.5),
			by(tier, "light", "skill", "heavy", "heavy")
		)
		-- the cut runs the real line at the server's own speed; the slabs grow as it goes so each shows past the
		-- last from behind
		rend(c, k, origin, fwd, {
			from = out,
			to = range,
			run = run,
			step = by(tier, 4, 3.4, 3, 2.7),
			width = W * by(tier, 0.22, 0.27, 0.33, 0.4),
			tearW = by(tier, 0.8, 1, 1.4, 2),
			slab0 = by(tier, 1.8, 2.2, 2.6, 3.2),
			slab1 = by(tier, 4.4, 5.6, 7.5, 11),
			both = true,
			fin = by(tier, 3, 4, 6, 9),
			life = after,
			eruptEvery = if tier >= 3 then (if tier >= 4 then 2 else 3) else 0,
			power = if tier >= 4 then 1.6 else 1,
			-- the wake opens into a chevron past the hit's 8-stud width (visuals only: the hit stays the line)
			wake = by(tier, 3.4, 4.4, 6, 8),
			flanks = tier >= 3,
		})

		-- the end of the line: the cut breaks out of the ground
		FX.after(run, function()
			local at = origin + fwd * range
			local g = ArtKit.ground(c, at + UP * 3)
			if not g.hit or not ArtKit.seen(c, g.pos) then
				return
			end
			ArtKit.punch(c, g.pos, by(tier, "light", "light", "skill", "heavy"), k.mid)
			heart(c, k, g.pos + UP * 1.2, by(tier, 3, 4, 6, 9), tier >= 3)
			ArtKit.ring(c, {
				at = g.pos + g.normal * 0.3,
				up = g.normal,
				r0 = 1,
				r1 = W * by(tier, 0.6, 0.7, 0.9, 1.2),
				life = 0.34,
				color = k.neon,
				height = by(tier, 0.45, 0.5, 0.65, 0.9),
				t0 = 0.12,
				fat = tier >= 4,
			})
			if g.material == GLASS then
				WaterFX.crown(g.pos, g.normal, W * 0.5, k.sea, 1.2)
				return
			end
			-- a tall break-out: a spire up the middle that stands well over head height from the camera behind, a V
			-- of slabs leaning out either side of it, stones thrown out sideways
			local sh = by(tier, 5, 7.5, 11, 17)
			local hold = 0.6 + 0.2 * tier
			slab(c, g, g.pos + fwd * 1.5, sh * 0.34, sh * 1.25, fwd, 8, hold)
			for _, sd in { 1, -1 } do
				local gs = ArtKit.ground(c, g.pos + rightV * (sd * W * 0.45) + UP * 3)
				if gs.hit and gs.material ~= GLASS then
					slab(c, gs, gs.pos, sh * 0.45, sh * 0.85, rightV * sd + fwd * 0.3, 26, hold)
					rocks(
						c,
						gs,
						gs.pos + UP * 0.6,
						rightV * (sd * 1.1) + UP,
						24,
						ArtKit.n(c, 2 + tier, gs.pos, 1),
						0.7
					)
				end
				if tier >= 3 then
					local go = ArtKit.ground(c, g.pos + rightV * (sd * W * 0.95) - fwd * 2 + UP * 3)
					if go.hit and go.material ~= GLASS then
						slab(c, go, go.pos, sh * 0.3, sh * 0.7, rightV * sd, 32, hold)
					end
					-- the element goes up either side of the spire, one flank then the other
					FX.after(0.1 + 0.07 * (sd + 1), function()
						local ge = ArtKit.ground(c, g.pos + rightV * (sd * W * 0.7) + UP * 3)
						erupt(c, k, ge, rightV * sd * 0.6, if tier >= 4 then 3.4 else 2, after)
					end)
				end
			end
			if tier >= 3 then
				erupt(c, k, g, fwd * 0.4, if tier >= 4 then 5 else 3, after)
			end
			ArtKit.groundWave(c, g, W * 0.7, dustOf(g), 0.35, nil, 0.4)
		end)

		if tier >= 4 then
			-- the echo: after the cut has passed, the split goes off again down its whole length
			local bursts = 7
			for i = 1, bursts do
				FX.after(0.3 + run * i / bursts, function()
					local q = (i - 0.5) / bursts
					local at = origin + fwd * (out + (range - out) * q)
					local g = ArtKit.ground(c, at + UP * 3)
					if g.hit and ArtKit.seen(c, g.pos) then
						heart(c, k, g.pos + UP * 0.8, 3 + 3 * q, false)
						-- on the flanks, left then right, opening out with the wake
						local sd = if i % 2 == 0 then 1 else -1
						local gf = ArtKit.ground(c, at + rightV * (sd * (2.5 + 5 * q)) + UP * 3)
						erupt(c, k, gf, rightV * sd * 0.6, 1.4 + 2 * q, after)
					end
				end)
			end
		end
	end)
end

-- ------------------------------------------------------------------ C: Breaker Tide

local function breakerTide(c: Ctx, k: Kit)
	local spec = c.spec
	local H = spec.hitAt
	local m = markers(c)
	local by = BladeKit.by
	local tier = k.tier
	local swing0 = math.clamp(m.Swing or (H - 0.08), 0.03, H - 0.02)
	local swing1 = math.max(m.SwingEnd or (H + 0.07), H + 0.03)
	local range = if spec.range > 0 then spec.range else 45
	local W = if spec.width > 0 then spec.width else 16
	local run = math.max(spec.activeFor, 0.1)
	local h = heldOf(c)
	local deep = k.edge:Lerp(Color3.new(), 0.25) -- the dim's colour: the blade's own deep

	-- the charge: the world dims toward the blade's deep colour, the body fills with its light, and the sea is
	-- drawn up out of the ground into the blade
	ArtKit.charge(c, { color = k.neon, seconds = H, strength = 1 })
	ArtKit.cue(c, 0.01, function()
		local r = ArtKit.root(c)
		if not r then
			return
		end
		local cam = workspace.CurrentCamera
		if c.mine or (cam and (cam.CFrame.Position - r.Position).Magnitude < 90) then
			FX.dim(deep, 0.6, 0.14, math.max(0, H - 0.12), 0.5)
		end
		if c.mine then
			FX.fovPull(-7, 0.16, math.max(0, H - 0.22), 0.1)
		end
		if not ArtKit.seen(c, r.Position) then
			return
		end
		gleam(c, k, h, swing0)
		sheath(c, k, h, H - 0.02)
		local g = ArtKit.ground(c, r.Position)
		if g.hit and g.material ~= GLASS then
			WaterFX.wet(g.pos, g.normal, 11, 7)
		end
		-- a ring of the blade's light closes on the feet, and water climbs to the blade from all round
		ArtKit.ring(c, {
			at = g.pos + g.normal * 0.25,
			up = g.normal,
			r0 = 13,
			r1 = 1.5,
			life = H - 0.03,
			color = k.mid,
			toColor = k.core,
			height = 0.45,
			t0 = 0.55,
			ease = "in",
		})
		local streams = math.max(2, ArtKit.n(c, 4, r.Position, 2))
		for i = 1, streams do
			local a0 = (i / streams) * math.pi * 2 + 0.7
			local foot = ArtKit.onCircle(g.pos, 7.5, a0)
			local b, p = edgeNow(c, h)
			local lifeS = H - 0.03
			WaterFX.body({
				update = function()
					b, p = edgeNow(c, h)
				end,
				path = function(e, u)
					-- it climbs out of the ground and winds in to the blade
					local grow = outEase(e / (lifeS * 0.7))
					local to = b:Lerp(p, 0.6)
					local q = u * grow
					local ang = a0 + q * 2.6
					local rr = 7.5 * (1 - q) ^ 1.4
					local swirl = Vector3.new(math.cos(ang) * rr, 0, math.sin(ang) * rr)
					return Vector3.new(g.pos.X, foot.Y, g.pos.Z):Lerp(to, q ^ 1.5)
						+ swirl
						+ UP * (math.sin(q * math.pi) * 2.2)
				end,
				width = function(e)
					return 1.1 * math.clamp(e / 0.08, 0.3, 1)
				end,
				life = lifeS,
				color = k.sea,
				highlight = k.core,
				thin = "far",
				fall = false,
				ignore = c.model,
				full = c.mine,
			})
			WaterFX.crown(foot, g.normal, 2, k.sea, 1.5, 9)
		end
	end)
	-- small spurts before the boom
	for i = 1, 3 do
		ArtKit.cue(c, H - 0.24 + 0.07 * i, function()
			local r = ArtKit.root(c)
			if not r then
				return
			end
			local g = ArtKit.ground(c, ArtKit.inDisc(r.Position, 5))
			if g.hit and ArtKit.seen(c, g.pos) then
				WaterFX.drops({
					at = g.pos + UP * 0.3,
					dir = UP,
					speed = 20 + 4 * i,
					count = ArtKit.n(c, 5, g.pos, 2),
					size = 0.55,
					spread = 0.25,
					color = k.mid,
					ignore = c.model,
				})
			end
		end)
	end

	-- the swing: the blade's own trail, the heavy fan, and a great arc of water flung across the front
	ArtKit.cue(c, swing0, function()
		edgeTrail(c, k, h, swing1 - swing0, 0.2)
	end)
	fan(c, k, h, {
		from = swing0,
		to = swing1,
		ext = 0.7,
		thick = 1.3,
		life = 0.5,
		echo = true,
		wet = true,
	})
	ArtKit.cue(c, swing0, function()
		local r = ArtKit.root(c)
		if not r or not ArtKit.seen(c, r.Position) then
			return
		end
		local fwd, rightV = ArtKit.basis(c)
		local chest = ArtKit.chest(c)
		local sweep = swing1 - swing0
		-- right to left across the front, like the blade; the tail lags round behind the head
		local function point(a: number, rr: number): Vector3
			return chest + (fwd * math.cos(a) + rightV * math.sin(a)) * rr + UP * 0.3
		end
		WaterFX.body({
			path = function(e, u)
				local q = outEase(e / sweep)
				local head = math.rad(100) - math.rad(200) * q
				local a = head + u * math.rad(120) * math.min(1, e / (sweep * 0.5))
				return point(math.min(a, math.rad(105)), 7 + 6 * q)
			end,
			width = function(e)
				return 2.6 * math.clamp(e / 0.06, 0.3, 1)
			end,
			life = sweep + 0.16,
			color = k.sea,
			highlight = k.core,
			thin = "far",
			ignore = c.model,
			full = c.mine,
		})
	end)

	-- the release, exactly on the hit: impact frames, a white heart, and the wave is thrown
	ArtKit.cue(c, H, function()
		local r = ArtKit.root(c)
		if not r then
			return
		end
		local d, rightV = ArtKit.basis(c)
		local origin = r.Position
		local front = origin + d * 6 + UP * 1.5
		ArtKit.punch(c, front, "ultimate", k.mid)
		local full = FX.detail(origin, c.mine) >= 0.5
		if not ArtKit.seen(c, origin) then
			return
		end
		heart(c, k, front, 4.5, true)
		local g0 = ArtKit.ground(c, origin + d * 4 + UP * 2)
		ArtKit.ring(c, {
			at = g0.pos + g0.normal * 0.3,
			up = g0.normal,
			r0 = 2,
			r1 = W * 0.9,
			life = 0.45,
			color = k.mid,
			height = 0.5,
			t0 = 0.5,
		})
		if g0.hit then
			WaterFX.crown(g0.pos, g0.normal, 5.5, k.sea, 1.2)
		end

		local start = 3
		local travel = range - start
		local crash = 0.5
		local total = run + crash
		local pulses = ArtKit.pulses(spec)

		if not WaterFX.waveOn() then
			-- (the wave mesh isn't in yet) walls of water burst up down the line as the wave would pass
			for i = 1, 9 do
				FX.after(run * i / 9, function()
					for _, s in { -1, 0, 1 } do
						local g = ArtKit.ground(
							c,
							origin + d * (start + travel * i / 9) + rightV * (s * W * 0.33) + UP * 3
						)
						if g.hit then
							spout(c, k, g, 9 + 3 * math.random(), d, 2)
						end
					end
				end)
			end
		else
			local rise = 0.14
			local H0 = math.clamp(W * 1.0, 10, 18)
			local Wd = W * 1.2
			-- (height, curl, distance run) at e: it climbs as it starts to run, runs the line in the sweep's own
			-- time so it reaches each foe as the hit does, then pitches over and comes down
			local function shape(e: number, scale: number): (number, number, number)
				if e <= run then
					local go = e / run
					local up = outEase(e / rise)
					return H0 * scale * (0.15 + 0.85 * up) * (1 + 0.35 * go),
						0.12 + 0.6 * go,
						travel * go
				end
				local q = math.clamp((e - run) / crash, 0, 1)
				return H0 * scale * 1.35 * (1 - 0.8 * q * q), 0.72 + 0.95 * q, travel + 3.5 * q
			end
			-- one wave: the sheet bent to a plunging curl (leaning back at the foot, thrown over at the crest)
			local function wave(scale: number, lag: number, t0: number)
				local cacheE = -1
				local samples: { Vector2 } = table.create(9, Vector2.zero)
				local function profile(e: number, s: number): Vector2
					if e ~= cacheE then
						cacheE = e
						local Hn, curl = shape(e, scale)
						for q = 0, 8 do
							local sq = q / 8
							local ds = Hn * 1.1 * sq / 6
							local f, u = 0, 0
							for j = 1, 6 do
								local phi = math.rad(-16 + 215 * curl * (sq * (j - 0.5) / 6) ^ 2.4)
								f += math.sin(phi) * ds
								u += math.cos(phi) * ds
							end
							samples[q + 1] = Vector2.new(f, u)
						end
					end
					local x = math.clamp(s, 0, 1) * 8
					local i = math.min(math.floor(x), 7)
					return samples[i + 1]:Lerp(samples[i + 2], x - i)
				end
				local baseE, baseCF = -1, CFrame.new(origin)
				local footY = origin.Y - 3
				local function baseAt(e: number): CFrame
					if e ~= baseE then
						baseE = e
						local _, _, fw = shape(e, scale)
						local p = origin + d * (start + fw - lag)
						local g = ArtKit.ground(c, p + UP * 3)
						if g.hit then
							footY = g.pos.Y
						end
						local foot = Vector3.new(p.X, footY, p.Z)
						baseCF = CFrame.lookAt(foot, foot + d)
					end
					return baseCF
				end
				WaterFX.sheet({
					base = baseAt,
					profile = profile,
					width = function(e)
						return Wd
							* scale ^ 0.5
							* (0.5 + 0.5 * math.clamp(e / (rise * 1.6), 0, 1))
							* (1 + 0.25 * math.clamp(e / run, 0, 1))
					end,
					thick = function(e)
						local Hn = shape(e, scale)
						return math.max(1.4, Hn * 0.26)
					end,
					life = total,
					color = k.sea,
					t = function(e)
						return t0
							+ (1 - t0)
								* math.clamp((e - run - crash * 0.45) / (crash * 0.55), 0, 1)
					end,
				})
				return profile, baseAt
			end
			local profile, baseAt = wave(1, 0, 0.26)
			-- the echo: a second, lower wave riding in behind the first
			FX.after(0.16, function()
				if full and FX.quality() >= 0.5 then
					wave(0.55, 0, 0.42)
				end
			end)
			-- the foam roll along the crest, following it down the tapered sides
			WaterFX.body({
				path = function(e, u)
					local x = (u * 2 - 1) * 0.86
					local pr = profile(e, 0.9 * (0.1 + 0.9 * (1 - math.abs(x) ^ 3.5)))
					return baseAt(e):PointToWorldSpace(Vector3.new(x * Wd * 0.5, pr.Y + 0.3, -pr.X))
				end,
				width = function(e)
					return 1.8 + 0.9 * math.clamp(e / run, 0, 1)
				end,
				life = run + crash * 0.3,
				color = k.core,
				thin = "far",
				ripple = 0.9,
				t = 0.1,
				ignore = c.model,
				full = full,
			})
			-- as it runs: churn at its foot, spray torn off its crest, jets thrown up at its shoulders, and the
			-- ground left wet behind it
			local lastChurn, lastSpray, lastJet, lastWet = 0, 0, 0, 0
			local jetSide = 1
			ArtKit.tickAs(c, run, function(e)
				local base = baseAt(e)
				if e - lastChurn >= 0.07 then
					lastChurn = e
					local foot = base:PointToWorldSpace(
						Vector3.new((math.random() - 0.5) * Wd * 0.8, 0, -1.5)
					)
					local gg = ArtKit.ground(c, foot + UP * 3)
					if gg.hit then
						WaterFX.crown(gg.pos, gg.normal, 2.6, k.sea, 1.3, 9)
					end
				end
				if e - lastSpray >= 0.06 then
					lastSpray = e
					local pr = profile(e, 0.95)
					local at = base:PointToWorldSpace(
						Vector3.new((math.random() - 0.5) * Wd * 0.8, pr.Y, -pr.X)
					)
					WaterFX.drops({
						at = at,
						dir = d + UP * 0.9,
						speed = 16,
						count = ArtKit.n(c, 3, at, 1),
						size = 0.7,
						spread = 0.7,
						color = k.mid:Lerp(k.core, 0.4),
						ignore = c.model,
					})
				end
				if e - lastJet >= 0.11 and full then
					lastJet = e
					jetSide = -jetSide
					local at = base:PointToWorldSpace(Vector3.new(jetSide * Wd * 0.52, 0, 2))
					local gg = ArtKit.ground(c, at + UP * 3)
					if gg.hit and gg.material ~= GLASS then
						spout(
							c,
							k,
							gg,
							6 + 4 * math.random(),
							base.RightVector * jetSide * 0.8 - d * 0.3,
							1.5
						)
					end
				end
				if e - lastWet >= 0.09 then
					lastWet = e
					local gg = ArtKit.ground(c, base.Position + d * -2 + UP * 3)
					if gg.hit and gg.material ~= GLASS then
						WaterFX.wet(gg.pos, gg.normal, Wd * 0.8, 9)
					end
				end
			end)
		end

		-- the four hits: each one a shock ring standing across the line where the wave is
		for i, tp in pulses do
			FX.after(math.max(0, tp - H), function()
				local q = math.clamp((tp - H) / run, 0, 1)
				local at = origin + d * (start + travel * q) + UP * 3
				if not ArtKit.seen(c, at) then
					return
				end
				if i < #pulses then
					ArtKit.punch(c, at, "skill", k.mid)
				end
				-- the wave surges: water thrown up off both its shoulders and a heart of light inside it
				for _, sd in { -1, 1 } do
					local gp = ArtKit.ground(c, at + rightV * (sd * W * 0.5))
					if gp.hit and gp.material ~= GLASS then
						spout(c, k, gp, 9 + 6 * q, rightV * sd * 0.7 + d * 0.5, 2 + q)
					elseif gp.hit then
						WaterFX.crown(gp.pos, gp.normal, 4, k.sea, 1.2, 9)
					end
				end
				ArtKit.light(at + UP * 3, k.mid, 30, 2, 0.3)
			end)
		end

		-- the crash: the wave comes down on the far end of the line and fills it
		FX.after(run, function()
			local at = origin + d * (range + 1)
			local g = ArtKit.ground(c, at + UP * 4)
			if not g.hit then
				return
			end
			ArtKit.punch(c, g.pos, "heavy", k.mid)
			if not ArtKit.seen(c, g.pos) then
				return
			end
			local side = d:Cross(UP)
			heart(c, k, g.pos + UP * 4, 12, true)
			WaterFX.crown(g.pos, g.normal, W * 0.62, k.sea, 0.9)
			for _, s in { -1, 1 } do
				local gs = ArtKit.ground(c, g.pos + side * (s * W * 0.42) + UP * 3)
				if gs.hit then
					WaterFX.crown(gs.pos, gs.normal, W * 0.36, k.sea, 1.1)
				end
			end
			-- a wall of jets across the whole width, the tallest in the middle
			local jets = math.max(3, ArtKit.n(c, 7, g.pos, 3))
			for j = 1, jets do
				local x = (j - (jets + 1) / 2) / (jets / 2)
				FX.after(0.03 + 0.05 * math.abs(x) + 0.04 * math.random(), function()
					local gj = ArtKit.ground(
						c,
						g.pos + side * (x * W * 0.55) + d * (math.random() * 3) + UP * 3
					)
					if gj.hit then
						spout(
							c,
							k,
							gj,
							(24 - 9 * math.abs(x)) * (0.85 + 0.3 * math.random()),
							d * 0.8 + side * (x * 0.5),
							3.6 - 1 * math.abs(x)
						)
					end
				end)
			end
			WaterFX.drops({
				at = g.pos + UP * 2,
				dir = UP + d * 0.4,
				speed = 34,
				count = ArtKit.n(c, 30, g.pos, 8),
				size = 0.8,
				spread = 0.8,
				color = k.mid:Lerp(k.core, 0.3),
				ignore = c.model,
				life = 2.2,
			})
			ArtKit.ring(c, {
				at = g.pos + g.normal * 0.35,
				up = g.normal,
				r0 = 3,
				r1 = W * 1.25,
				life = 0.55,
				color = k.core,
				toColor = k.mid,
				height = 0.9,
				t0 = 0.3,
			})
			ArtKit.groundWave(c, g, W * 1.1, k.core, 0.4, T.mist, 1.5)
			if g.material ~= GLASS then
				WaterFX.wet(g.pos, g.normal, W * 1.6, 11)
				rocks(c, g, g.pos + UP * 0.5, UP, 22, ArtKit.n(c, 6, g.pos, 2), 0.7)
			end
			ArtKit.light(g.pos + UP * 4, k.mid, 40, 2.6, 0.6)
			-- what it threw up comes down as rain over the far end
			ArtKit.every(c, 1.7, 0.07, function(e)
				local p = ArtKit.inDisc(g.pos, W * 0.8) + UP * (13 + 5 * math.random())
				WaterFX.drops({
					at = p,
					dir = -UP + d * 0.15,
					speed = 20,
					count = if e < 0.9 then 2 else 1,
					size = 0.5,
					spread = 0.15,
					color = k.mid,
					ignore = c.model,
					life = 1.6,
					quiet = e > 1.2,
				})
			end)
		end)

		-- the aftermath: the line it ran is left streaming, water still running and dripping for seconds
		local streamFor = by(tier, 3, 3, 3.4, 4)
		FX.after(run * 0.5, function()
			ArtKit.every(c, streamFor, 0.16, function(e)
				local q = math.random()
				local p = origin
					+ d * (start + travel * q)
					+ rightV * ((math.random() - 0.5) * W * 0.9)
				local g = ArtKit.ground(c, p + UP * 3)
				if not g.hit or not ArtKit.seen(c, g.pos) then
					return
				end
				if g.material == GLASS then
					return
				end
				if e < streamFor * 0.5 and math.random() < 0.5 then
					WaterFX.crown(g.pos, g.normal, 1.1 + math.random() * 0.8, k.sea, 1.6, 9)
				end
				-- a rivulet running on down the line
				WaterFX.drops({
					at = g.pos + UP * 0.25,
					dir = d + UP * 0.25,
					speed = 7 + 5 * math.random(),
					count = 2,
					size = 0.45,
					spread = 0.2,
					color = k.mid,
					ignore = c.model,
					life = 0.8,
					quiet = true,
				})
			end)
		end)
	end)
end

-- ------------------------------------------------------------------ hits

local function holderNear(at: Vector3, item: string, mine: boolean, victim: Model): Model?
	if mine then
		return Players.LocalPlayer.Character
	end
	local best: Model? = nil
	local bestD = 90
	local function try(mdl: Instance?)
		if mdl and mdl:IsA("Model") and mdl ~= victim and BladeKit.item(mdl) == item then
			local r = FX.rootOf(mdl)
			local dist = if r then (r.Position - at).Magnitude else math.huge
			if dist < bestD then
				best, bestD = mdl, dist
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
		for _, mv in { "c", "x", "z" } do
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
		class = "greatsword",
		tier = BladeKit.tier(item),
		look = look,
		blade = nil,
		offBlade = nil,
	}
end

-- A skill's hit on the victim. Cleave: the guard shatters (a pane of the blade's light bursting into shards) and
-- the weight goes through into the ground under it. Ground Rend: the ground comes up under its feet. Breaker Tide:
-- the wave breaks on the body and leaves it streaming.
local function hit(
	victim: Model,
	spec: any,
	at: Vector3,
	mine: boolean,
	_tierName: string,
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
	local g = FX.ground(root.Position, victim)
	local prev = FX.others
	FX.others = not (mine or me)
	if move == "c" then
		-- the wave breaks on the body: a crown facing back up the line, heavy drops, then it drips
		WaterFX.crown(at, -away, by(tier, 3.2, 3.6, 4.2, 5), k.sea, 1.2, 9)
		WaterFX.drops({
			at = at,
			dir = away + UP * 0.9,
			speed = 20,
			count = ArtKit.n(c, 9, at, 3),
			size = 0.7,
			spread = 0.6,
			color = k.mid,
			ignore = victim,
		})
		ArtKit.ring(c, {
			at = at,
			up = away,
			r0 = 0.8,
			r1 = 5.5,
			life = 0.3,
			color = k.core,
			toColor = k.neon,
			height = 0.6,
			t0 = 0.15,
		})
		if g.hit and g.material ~= GLASS then
			WaterFX.wet(g.pos, g.normal, 6, 8)
		end
		ArtKit.every(c, 1.4, 0.12, function()
			if root.Parent then
				WaterFX.drops({
					at = root.Position + VolumeFX.dir(0.4) * 1.1,
					dir = -UP,
					speed = 3,
					count = 1,
					size = 0.4,
					spread = 0.4,
					color = k.mid,
					ignore = victim,
					life = 1,
					quiet = true,
				})
			end
		end)
	elseif move == "x" then
		-- the cut comes up under the feet
		heart(c, k, at - UP * 1.5, by(tier, 2.2, 2.8, 3.6, 4.8), false)
		if g.hit and g.material ~= GLASS then
			local sh = by(tier, 1.6, 2.2, 3, 4)
			slab(c, g, g.pos + side * 1.3, sh * 0.6, sh, side + away * 0.5, 22, 0.5)
			slab(c, g, g.pos - side * 1.3, sh * 0.55, sh * 0.9, away * 0.5 - side, 22, 0.5)
			rocks(c, g, g.pos + UP * 0.4, UP + away * 0.4, 20, ArtKit.n(c, 3 + tier, at, 2), 0.55)
		end
		BladeKit.shed(k.look, at, away * 10 + UP * 12, ArtKit.n(c, 3 + tier, at, 2), true)
		if tier >= 3 then
			erupt(c, k, g, away * 0.5, 1, 1.5)
		end
	else
		-- Cleave: the guard breaks. A pane of light stands in front of the body for a frame, then bursts into
		-- shards thrown past it, with a split crack of light through the middle.
		local w = by(tier, 4, 4.6, 5.4, 6.6)
		local pane = at - away * 0.9
		local face = CFrame.lookAt(pane, pane - away)
		FX.mesh("block", {
			cf = face,
			size = Vector3.new(w, w * 1.15, 0.2),
			toSize = Vector3.new(w * 1.25, w * 1.4, 0.2),
			color = k.core,
			material = GLASS,
			t = 0.35,
			toT = 1,
			life = 0.12,
		})
		for _, roll in { 0.5, -0.9 } do
			FX.mesh("block", {
				cf = face * CFrame.Angles(0, 0, roll) * CFrame.new(0, 0, -0.15),
				size = Vector3.new(0.5, w * 1.5, 0.3),
				toSize = Vector3.new(0.12, w * 2.1, 0.3),
				color = WHITE,
				toColor = k.neon,
				t = 0,
				toT = 1,
				fadeAt = 0.3,
				life = 0.26,
			})
		end
		WaterFX.chunks({
			at = pane,
			dir = away + UP * 0.35,
			speed = 24,
			count = ArtKit.n(c, 8 + 2 * tier, pane, 4),
			size = 0.75,
			spread = 0.75,
			color = k.mid:Lerp(k.core, 0.5),
			material = GLASS,
			rest = 0.8,
			ignore = victim,
		})
		heart(c, k, at, by(tier, 2.4, 3, 3.8, 5), tier >= 3)
		ArtKit.ring(c, {
			at = pane,
			up = away,
			r0 = 0.8,
			r1 = w * 1.1,
			life = 0.28,
			color = k.core:Lerp(k.mid, 0.5),
			toColor = k.neon,
			height = by(tier, 0.4, 0.45, 0.5, 0.6),
			t0 = 0.4,
		})
		BladeKit.shed(k.look, at, away * 16 + UP * 6, ArtKit.n(c, 4 + tier, at, 2), true)
		if g.hit and g.material ~= GLASS then
			rocks(c, g, g.pos + UP * 0.4, UP + away * 0.6, 16, ArtKit.n(c, 2 + tier, at, 1), 0.5)
			ArtKit.sheet(c, g.pos + UP * 0.5, T.dustSoft, 2, dustOf(g), 0.8)
		end
		if tier >= 3 then
			erupt(c, k, g, away * 0.6, 1, 1.5)
		end
	end
	FX.others = prev
end

-- ------------------------------------------------------------------ the module

local function cast(c: Ctx)
	local k = kitOf(c)
	castAt = { fx = FX.now() - c.late, real = os.clock() - c.late }
	local spec = c.spec
	if spec.move == "c" then
		if spec.id == "breaker_tide" or k.el == "water" then
			breakerTide(c, k)
		else
			groundRend(c, k) -- (a signature line this module doesn't know yet: the cut through the ground)
		end
	elseif spec.kind == "line" then
		groundRend(c, k)
	else
		cleave(c, k)
	end
end

local Greatsword: BladesRegistry.BladeModule = {
	cast = cast,
	hit = hit,
}

return Greatsword
