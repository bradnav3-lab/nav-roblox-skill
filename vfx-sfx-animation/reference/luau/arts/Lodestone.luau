--!strict
-- Lodestone: magnetism made visible and heavy (the Arts overhaul, 2026-11-10; docs/arts/lodestone.md, brief
-- docs/ARTS_OVERHAUL.md). The owner rejected the old look (PowerFX2b's lodestone: thin blocky arcs and a few metal chips
-- that blinked for 0.3 s) and asked for every Art to be "100X more dramatic ... these affects NEED TO GRAB ATTENTION".
-- Lodestone is the Art of a force nobody can see, drawn so everyone can:
--   * the field: smooth field lines in the shape of a magnet's loops, red at the north pole and blue at the south (the
--     water kit's bendable tube in Neon, bent along the loop every frame), field rings that spin with a thin tail
--     chasing their head, small smooth arcs jumping between pieces of iron;
--   * real iron: gunmetal chunks, curved armour plates, spikes and filings (Metal, DiamondPlate) torn out of the
--     ground, riding the field lines in, clamping together, orbiting, then flung off to clatter and lie there;
--   * hot orange sparks wherever iron strikes iron.
-- Every move pulls in first (attraction), clamps or holds, then repels outward (the polarity flips). Nothing is jagged
-- or burning: the curves are smooth and the colours are the two poles.
-- Draws the five moves, the M1 chain (the earth clips) and the hits the Art lands. Times follow the server (hitAt and
-- the pulses); everything runs on effect time as the caster's.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ArtKit = require(script.Parent.Parent.ArtKit)
local ArtsRegistry = require(script.Parent.Parent.ArtsRegistry)
local FX = require(script.Parent.Parent.FX)
local T = require(script.Parent.Parent.FXTemplates)
local WaterFX = require(script.Parent.Parent.WaterFX)

type Ctx = ArtKit.Ctx
type Spec = ArtKit.Spec
type Handle = FX.Handle
type Ground = FX.Ground

-- ------------------------------------------------------------------ the palette (docs/arts/lodestone.md)

-- Neon is pushed through a steep curve on its way to the screen (the Meteor owner measured it: an input channel under
-- about 45 renders 0, 90 renders 100, 120 renders 212, 160 and up 255), so each Neon colour here is that curve
-- inverted: it renders as the hex in its comment. RAW_* are the hex values themselves (Highlights, lights, tints).
local WHITE = Color3.new(1, 1, 1)
local RED = Color3.fromRGB(175, 64, 69) -- north: magnet red (renders #FF2A36)
local RED_HOT = Color3.fromRGB(175, 101, 103) -- a red line's hot heart (renders #FF8C94)
local CRIMSON = Color3.fromRGB(115, 52, 59) -- red cooling (renders #C0101E)
local BLUE = Color3.fromRGB(64, 93, 175) -- south: magnet blue (renders #2A6EFF)
local BLUE_HOT = Color3.fromRGB(105, 116, 175) -- a blue line's hot heart (renders #9CC4FF)
local COBALT = Color3.fromRGB(57, 73, 115) -- blue cooling (renders #1A3FC0)
local SPARK = Color3.fromRGB(175, 106, 68) -- sparks (renders #FFA032)
local SPARK_HOT = Color3.fromRGB(175, 137, 110) -- white-hot sparks (renders #FFE6B0)
local EMBER = Color3.fromRGB(120, 77, 59) -- cooling sparks, red-hot iron (renders #D2461E)
local RAW_RED = Color3.fromHex("#FF2A36")
local RAW_BLUE = Color3.fromHex("#2A6EFF")
local RAW_SPARK = Color3.fromHex("#FFA032")
local RAW_STEEL = Color3.fromHex("#8FA6D6") -- the body's charge under the shell
local DIM = Color3.fromHex("#8C9BC0") -- the world's tint under the storm: gunmetal blue
local SHOCK = Color3.fromHex("#A9B9DA") -- the storm's glass shock dome

-- iron (lit materials, not Neon: the colours as they are)
local IRON = Color3.fromRGB(62, 67, 76) -- gunmetal
local DARK = Color3.fromRGB(34, 37, 43) -- filings, deep iron
local STEEL = Color3.fromRGB(116, 124, 136) -- plate faces catching the light
local SCORCH = Color3.fromRGB(26, 27, 31) -- ground blasted by the burst
local LODE = Color3.fromRGB(46, 49, 56) -- lodestone itself: dark magnetite rock (Slate)

local NEON = Enum.Material.Neon
local METAL = Enum.Material.Metal
local PLATE = Enum.Material.DiamondPlate
local GLASS = Enum.Material.Glass
local UP = Vector3.yAxis
local ROCKS = { "rock_a", "rock_b", "rock_c" }
local GRAV = 170 -- loose iron falls a little under the world's gravity (big pieces read better hanging)

-- ------------------------------------------------------------------ plumbing

local function oops(err: any)
	warn("[Lodestone] " .. tostring(err))
end

-- fn at `t` seconds into the cast (ArtKit.cue: drawn as the caster's; late casts skip what is long over), guarded.
local function at(c: Ctx, t: number, fn: () -> ())
	ArtKit.cue(c, t, function()
		local ok, err = pcall(fn :: any)
		if not ok then
			oops(err)
		end
	end)
end

-- fn after `dt` seconds of effect time from now (keeps FX.others), guarded.
local function later(dt: number, fn: () -> ())
	FX.after(dt, function()
		local ok, err = pcall(fn :: any)
		if not ok then
			oops(err)
		end
	end)
end

-- A long piece that starts at `t` and lasts `len`: a late cast (someone else's, arriving c.late after it began) joins
-- it part-way through instead of dropping it; fn(skip) gets how far in it starts.
local function join(c: Ctx, t: number, len: number, fn: (skip: number) -> ())
	local skip = c.late - t
	if skip >= len then
		return
	end
	if skip <= 0 then
		at(c, t, function()
			fn(0)
		end)
		return
	end
	local others = not c.mine
	FX.after(0, function()
		local prev = FX.others
		FX.others = others
		local ok, err = pcall(fn :: any, skip)
		FX.others = prev
		if not ok then
			oops(err)
		end
	end)
end

-- A per-frame ticker drawn as the caster's, guarded: an error stops it, never the effect loop.
local function run(c: Ctx, life: number, fn: (e: number) -> ()): FX.TickHandle
	local dead = false
	return ArtKit.tickAs(c, life, function(e)
		if dead then
			return
		end
		local ok, err = pcall(fn :: any, e)
		if not ok then
			dead = true
			oops(err)
		end
	end)
end

-- fn(e) about every `step` seconds for `life` (less often on low graphics), guarded.
local function every(c: Ctx, life: number, step: number, fn: (e: number) -> ()): FX.TickHandle
	local dead = false
	return ArtKit.every(c, life, step, function(e)
		if dead then
			return
		end
		local ok, err = pcall(fn :: any, e)
		if not ok then
			dead = true
			oops(err)
		end
	end)
end

-- ------------------------------------------------------------------ small things

local function rnd(a: number, b: number): number
	return a + (b - a) * math.random()
end

local function unit(v: Vector3, default: Vector3): Vector3
	return if v.Magnitude > 1e-4 then v.Unit else default
end

local function randomDir(): Vector3
	return unit(Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5), UP)
end

local function smooth(x: number): number
	local k = math.clamp(x, 0, 1)
	return k * k * (3 - 2 * k)
end

local function easeOut(x: number): number
	local k = math.clamp(x, 0, 1)
	return 1 - (1 - k) * (1 - k) * (1 - k)
end

local function bezier(p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, u: number): Vector3
	local v = 1 - u
	return p0 * (v * v * v) + p1 * (3 * v * v * u) + p2 * (3 * v * u * u) + p3 * (u * u * u)
end

-- Any unit vector square to `a`.
local function perp(a: Vector3): Vector3
	local s = a:Cross(UP)
	if s.Magnitude < 1e-3 then
		s = a:Cross(Vector3.xAxis)
	end
	return s.Unit
end

-- `v` turned by `ang` radians about the unit axis `ax` (Rodrigues).
local function turn(v: Vector3, ax: Vector3, ang: number): Vector3
	local co, si = math.cos(ang), math.sin(ang)
	return v * co + ax:Cross(v) * si + ax * (ax:Dot(v) * (1 - co))
end

-- From `p` toward this client's camera (rings that face whoever is looking), else `fallback`.
local function toCam(p: Vector3, fallback: Vector3): Vector3
	local cam = workspace.CurrentCamera
	if cam then
		return unit(cam.CFrame.Position - p, fallback)
	end
	return fallback
end

local function randomRot(): CFrame
	return CFrame.Angles(math.random() * 6.283, math.random() * 6.283, math.random() * 6.283)
end

-- An Art kit piece, or the main kit's stand-in while the Art kit is still loading.
local function piece(name: string, fallback: string): string
	return if ArtKit.has(name) then name else fallback
end

local ROCKY: { [Enum.Material]: boolean } = {
	[Enum.Material.Slate] = true,
	[Enum.Material.Rock] = true,
	[Enum.Material.Basalt] = true,
	[Enum.Material.Granite] = true,
	[Enum.Material.Limestone] = true,
	[Enum.Material.Sandstone] = true,
	[Enum.Material.Cobblestone] = true,
	[Enum.Material.Concrete] = true,
	[Enum.Material.Pavement] = true,
	[Enum.Material.Ground] = true,
	[Enum.Material.Mud] = true,
	[Enum.Material.Asphalt] = true,
	[Enum.Material.Brick] = true,
}
local EARTH = Color3.fromRGB(122, 100, 78)

-- The stone torn out of this ground (the ground's own when it is rock; an earthy slate under sand and grass).
local function stone(g: Ground): (Enum.Material, Color3)
	if ROCKY[g.material] then
		return g.material, g.color
	end
	return Enum.Material.Slate, EARTH:Lerp(g.color, 0.15)
end

local function dustOf(g: Ground): Color3
	local _, col = stone(g)
	return col:Lerp(Color3.fromRGB(214, 196, 162), 0.45)
end

-- A few soft sheets of dust low over the ground (the only soft thing Lodestone draws).
local function dust(c: Ctx, p: Vector3, count: number, color: Color3, scale: number)
	ArtKit.sheet(c, p, T.dustSoft, count, color, scale)
end

-- ------------------------------------------------------------------ the field: Neon tubes bent along field lines

-- The water kit's tube (one smooth mesh with a bone at every ring, thin at bone 1, full from 60% of its length) in
-- Neon: each field line is one part bent along its curve every frame, so the lines are smooth and seamless at any
-- length and can grow, writhe, lash and spin. Its own pool and budget (other Arts' water keeps WaterFX's).
local BONES = 24
local MAX_TUBES = 44
type Tube = { part: MeshPart, bones: { Bone } }
local tubePool: { Tube } = {}
local liveTubes = 0

local function takeTube(minor: boolean?): Tube?
	local cap = math.floor(MAX_TUBES * math.max(FX.quality(), 0.45))
	if liveTubes >= (if minor then math.floor(cap * 0.6) else cap) then
		return nil
	end
	local t = table.remove(tubePool)
	if not t then
		local k = ReplicatedStorage:FindFirstChild("EB_VFXKit")
		if not k or k:GetAttribute("EB_WaterReady") ~= true then
			return nil
		end
		local src = k:FindFirstChild("wtube")
		if not (src and src:IsA("MeshPart")) then
			return nil
		end
		local p = src:Clone()
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = false
		p.Massless = true
		p.Material = NEON
		p.Reflectance = 0
		local root = p:FindFirstChild("wroot")
		local bones: { Bone } = {}
		for i = 1, BONES do
			local b = root and root:FindFirstChild(string.format("wb%02d", i))
			if not (b and b:IsA("Bone")) then
				p:Destroy()
				return nil
			end
			bones[i] = b
		end
		t = { part = p, bones = bones }
	end
	liveTubes += 1
	return t
end

local function giveTube(t: Tube)
	liveTubes -= 1
	t.part.Parent = nil
	if #tubePool < 24 then
		table.insert(tubePool, t)
	else
		t.part:Destroy()
	end
end

-- A bone frame at p whose Y runs along `along` (as WaterFX bends its bodies).
local function boneFrame(p: Vector3, along: Vector3): CFrame
	local t = unit(along, UP)
	local side = t:Cross(UP)
	if side.Magnitude < 1e-3 then
		side = t:Cross(Vector3.xAxis)
	end
	side = side.Unit
	return CFrame.fromMatrix(p, side, t, side:Cross(t))
end

type LineOpts = {
	path: (e: number, u: number) -> Vector3, -- u = 0 at the thin end (a pole, a whip's tip), 1 at the full end
	width: (e: number) -> number, -- the tube's thickness in studs
	life: number,
	color: Color3,
	toColor: Color3?,
	t: number?, -- transparency while it lives (default 0)
	fadeAt: number?, -- share of the life when it starts to clear (default 0.65)
	hum: number?, -- a fine fast shiver along it in studs (a line under load)
	update: ((e: number) -> boolean?)?, -- once a frame before the path is read; false ends it now
	minor: boolean?,
	delay: number?,
}

-- A static stand-in for a field line when no tube is free (the kit still loading, the budget full): Neon segments
-- along the curve as it is part-way through its life.
local function lineSegments(o: LineOpts)
	local e = o.life * 0.3
	local w = math.max(o.width(e), 0.1)
	local n = 8
	local prev = o.path(e, 0)
	for i = 1, n do
		local q = o.path(e, i / n)
		local d = q - prev
		if d.Magnitude > 1e-3 then
			FX.mesh("cylinder", {
				cf = ArtKit.alongX((prev + q) / 2, d),
				size = Vector3.new(d.Magnitude + w * 0.5, w, w),
				color = o.color,
				toColor = o.toColor,
				t = o.t or 0,
				toT = 1,
				fadeAt = 0.5,
				life = o.life * 0.7,
				delay = o.delay,
			})
		end
		prev = q
	end
end

-- One field line: a Neon tube along o.path every frame (on effect time), clearing at the end of its life.
local function fieldLine(o: LineOpts): boolean
	local tube = takeTube(o.minor)
	if not tube then
		if not o.minor then
			lineSegments(o)
		end
		return false
	end
	local part, bones = tube.part, tube.bones
	local fade = if FX.others then 1 - FX.settings.otherOpacity else 0
	local t0 = o.t or 0
	local fadeAt = o.fadeAt or 0.65
	local hum = o.hum or 0
	local seed = math.random() * 20
	local delay = o.delay or 0
	local life = o.life
	part.Color = o.color
	local pts: { Vector3 } = table.create(BONES, Vector3.zero)
	local lastW = -1
	local alive = true
	local ticker: FX.TickHandle? = nil
	local function finish()
		if alive then
			alive = false
			giveTube(tube)
			if ticker then
				ticker.stop()
			end
		end
	end
	local function step(e: number)
		local upd = o.update
		if upd and upd(e) == false then
			finish()
			return
		end
		local k = e / life
		local w = math.max(o.width(e), 0.05)
		if math.abs(w - lastW) > 0.02 * lastW + 1e-3 then
			lastW = w
			part.Size = Vector3.new(w, w, part.Size.Z)
		end
		for i = 1, BONES do
			pts[i] = o.path(e, (i - 1) / (BONES - 1))
		end
		part.CFrame = CFrame.new(pts[BONES // 2])
		for i = 1, BONES do
			local a = pts[math.max(1, i - 1)]
			local b = pts[math.min(BONES, i + 1)]
			local p = pts[i]
			local along = b - a
			if hum > 0 and i > 1 and i < BONES and along.Magnitude > 1e-4 then
				local tdir = along.Unit
				local side = perp(tdir)
				local env = math.sin((i - 1) / (BONES - 1) * math.pi)
				p += side * (math.sin(i * 1.7 + e * 47 + seed) * hum * env) + side:Cross(tdir) * (math.sin(
					i * 2.3 - e * 39 + seed
				) * hum * env * 0.7)
			end
			bones[i].WorldCFrame = boneFrame(p, along)
		end
		local toColor = o.toColor
		if toColor then
			part.Color = o.color:Lerp(toColor, math.clamp(k, 0, 1))
		end
		local f = if k <= fadeAt then 0 else (k - fadeAt) / math.max(1 - fadeAt, 1e-3)
		local tr = t0 + (1 - t0) * math.clamp(f, 0, 1)
		part.Transparency = tr + (1 - tr) * fade
		if part.Parent == nil then
			part.Parent = FX.folder()
		end
	end
	ticker = FX.tick(delay + life + 0.3, function(e0)
		if not alive then
			return
		end
		local e = e0 - delay
		if e < 0 then
			return
		end
		if e >= life then
			finish()
			return
		end
		local ok, err = pcall(step :: any, e)
		if not ok then
			oops(err)
			finish()
		end
	end)
	return true
end

-- A point on a magnet's field line: it leaves the north pole at o + ax * h running along the axis, swings out to
-- l studs from the axis along `sd` (unit, square to ax) and comes back into the south pole at o - ax * h. th runs from
-- 0 (north) to pi (south); the loop is widest at pi/2. (A dipole's r = l sin^2 th, its ends pulled apart to the
-- poles, so it has the real field's apple shape.)
local function magnet(
	o: Vector3,
	ax: Vector3,
	sd: Vector3,
	l: number,
	h: number,
	th: number
): Vector3
	local s = math.sin(th)
	local s2 = s * s
	return o + ax * (math.cos(th) * (l * s2 + h)) + sd * (s * l * s2)
end

local TH0 = 0.08 -- how close to the pole a loop's thin end starts

type LoopOpts = {
	center: (e: number) -> Vector3,
	axis: (e: number) -> Vector3, -- toward the north pole (unit)
	side: (e: number) -> Vector3, -- the loop's plane: unit, square to the axis
	l: (e: number) -> number, -- how far it swings out
	h: number?, -- the poles' distance from the centre (default 0.15 l)
	width: (e: number) -> number,
	life: number,
	north: Color3?, -- the north half (default RED)
	south: Color3?, -- the south half (default BLUE)
	toNorth: Color3?,
	toSouth: Color3?,
	t: number?,
	fadeAt: number?,
	minor: boolean?,
	delay: number?,
	hum: number?,
}

-- One field loop of a magnet, red from the north pole and blue into the south: two tubes, each thin at its pole and
-- full where they meet at the loop's widest point.
local function loop(o: LoopOpts): boolean
	local cacheE = -1
	local O, A, D, L, H = Vector3.zero, UP, Vector3.xAxis, 1, 0
	local function at_(e: number)
		if e ~= cacheE then
			cacheE = e
			O = o.center(e)
			A = o.axis(e)
			D = o.side(e)
			L = o.l(e)
			H = o.h or L * 0.15
		end
	end
	local half = math.pi / 2 - TH0
	local okN = fieldLine({
		path = function(e: number, u: number): Vector3
			at_(e)
			return magnet(O, A, D, L, H, TH0 + half * u)
		end,
		width = o.width,
		life = o.life,
		color = o.north or RED,
		toColor = o.toNorth,
		t = o.t,
		fadeAt = o.fadeAt,
		minor = o.minor,
		delay = o.delay,
		hum = o.hum,
	})
	local okS = fieldLine({
		path = function(e: number, u: number): Vector3
			at_(e)
			return magnet(O, A, D, L, H, math.pi - TH0 - half * u)
		end,
		width = o.width,
		life = o.life,
		color = o.south or BLUE,
		toColor = o.toSouth,
		t = o.t,
		fadeAt = o.fadeAt,
		minor = o.minor,
		delay = o.delay,
		hum = o.hum,
	})
	return okN or okS
end

-- A flower of `n` loops round one axis (the field of a magnet seen down its axis: petals all round it).
type FlowerOpts = {
	spin: number?, -- the loops turn round the axis (radians a second)
	h: number?,
	t: number?,
	fadeAt: number?,
	minor: boolean?,
	delay: number?,
	hum: number?,
	a0: number?, -- the first loop's angle round the axis (default random)
}

local function flower(
	n: number,
	center: (e: number) -> Vector3,
	axis: (e: number) -> Vector3,
	l: (e: number) -> number,
	width: (e: number) -> number,
	life: number,
	o: FlowerOpts?
)
	local opts: FlowerOpts = o or {}
	local spin = opts.spin or 0
	local a0 = opts.a0 or math.random() * math.pi * 2
	for k = 1, n do
		local ak = a0 + (k - 1) / n * math.pi * 2
		loop({
			center = center,
			axis = axis,
			side = function(e: number): Vector3
				local ax = axis(e)
				return turn(perp(ax), ax, ak + spin * e)
			end,
			l = l,
			h = opts.h,
			width = width,
			life = life,
			t = opts.t,
			fadeAt = opts.fadeAt,
			minor = opts.minor,
			delay = opts.delay,
			hum = opts.hum,
		})
	end
end

type RingLineOpts = {
	center: (e: number) -> Vector3,
	axis: Vector3?, -- the ring's axis (default up: lying flat)
	r: (e: number) -> number,
	angle: ((e: number) -> number)?, -- where its head is at e (default spin * e)
	spin: number?, -- radians a second (the sign is the way it turns)
	span: number?, -- share of the circle it covers (default 0.88: its thin tail chases its head)
	width: (e: number) -> number,
	life: number,
	color: Color3,
	toColor: Color3?,
	t: number?,
	fadeAt: number?,
	minor: boolean?,
	delay: number?,
	hum: number?,
	update: ((e: number) -> boolean?)?, -- once a frame; false ends it now
}

-- A field ring: a tube bent round a circle, its full head leading the way it spins and its thin tail chasing it (the
-- spin reads at a glance). Its thickness stays the same at any radius (the kit's tori thicken with their size).
local function fieldRing(o: RingLineOpts): boolean
	local ax = o.axis or UP
	local X = perp(ax)
	local Z = ax:Cross(X)
	local a0 = math.random() * math.pi * 2
	local spin = o.spin or 2
	local sgn = if spin >= 0 then 1 else -1
	local span = (o.span or 0.88) * math.pi * 2
	local angle = o.angle
	local cacheE = -1
	local C, R, A = Vector3.zero, 1, 0
	return fieldLine({
		path = function(e: number, u: number): Vector3
			if e ~= cacheE then
				cacheE = e
				C = o.center(e)
				R = o.r(e)
				A = a0 + (if angle then angle(e) else spin * e)
			end
			local a = A + sgn * span * (u - 1)
			return C + (X * math.cos(a) + Z * math.sin(a)) * R
		end,
		width = o.width,
		life = o.life,
		color = o.color,
		toColor = o.toColor,
		t = o.t,
		fadeAt = o.fadeAt,
		minor = o.minor,
		delay = o.delay,
		hum = o.hum,
		update = o.update,
	})
end

-- A constant (for the field shapes' functions of time).
local function const<V>(v: V): (e: number) -> V
	return function(_e: number): V
		return v
	end
end

-- ------------------------------------------------------------------ iron: pieces that fly, cling, orbit and fall

-- Every loose piece of iron is one of these: a kit piece drawn with constant looks (FX.mesh, so it pools) and moved
-- every frame by one shared ticker (meshes step before tickers, so its CFrame here is what is drawn). A piece is in
-- one state at a time: seeking (riding a curve into a moving target: a fist, an armour slot), clinging (riding a body
-- part), orbiting (the storm's own step), flying (gravity, it strikes the ground with sparks, clatters, lies there and
-- sinks) or held still.
type Junk = {
	h: Handle,
	pos: Vector3,
	rot: CFrame,
	spin: Vector3,
	size: Vector3,
	vel: Vector3,
	t0: number,
	dur: number,
	from: Vector3,
	bow: Vector3,
	rot0: CFrame,
	goal: (() -> CFrame)?,
	done: ((j: Junk) -> ())?,
	part: BasePart?,
	offset: CFrame,
	land: number,
	rest: number,
	bounces: number,
	embed: boolean,
	align: boolean,
	clang: boolean,
	params: RaycastParams?,
	onLand: ((j: Junk) -> ())?,
	others: boolean,
	step: (j: Junk, dt: number, now: number) -> boolean,
}

local MAX_JUNK = 150
local junk: { Junk } = {}
local junkTick: FX.TickHandle? = nil

-- (FX steps meshes before tickers and puts each one back where it was spawned every frame, so every state writes
-- its piece's CFrame every frame, held and resting ones included)
local function holdStep(j: Junk, _dt: number, now: number): boolean
	j.h.part.CFrame = CFrame.new(j.pos) * j.rot
	return now - j.t0 < 10
end

local function endStep(_j: Junk, _dt: number, _now: number): boolean
	return false
end

-- Hot sparks: white-hot streaks flying out of `from` round `dir`, cooling orange to ember as they fall. `count` is
-- already scaled by the caller (ArtKit.n).
local function sparks(
	from: Vector3,
	dir: Vector3,
	count: number,
	speed: number,
	spread: number?,
	size: number?,
	life: number?
)
	local d0 = unit(dir, UP)
	local sp = spread or 0.7
	local s = size or 1
	local l = life or 0.42
	for _ = 1, count do
		local v = unit(d0 + randomDir() * sp, d0) * speed * rnd(0.45, 1.15)
		FX.mesh("streak", {
			cf = ArtKit.along(from, v),
			size = Vector3.new(0.17 * s, rnd(0.9, 1.7) * s, 0.17 * s),
			color = if s < 0.8 then SPARK else SPARK_HOT, -- (the small ones already cooler)
			toColor = EMBER,
			t = 0,
			toT = 1,
			fadeAt = 0.45,
			life = l * rnd(0.6, 1.25),
			vel = v,
			grav = 85,
		})
	end
end

-- Iron striking the ground hard: a spray of sparks off the strike (drawn as the piece's owner's).
local function clang(j: Junk, p: Vector3, normal: Vector3, speed: number)
	local prev = FX.others
	FX.others = j.others
	local n = FX.count(if speed > 40 then 5 else 3, FX.detail(p, not j.others), 1)
	sparks(p, normal + randomDir() * 0.3, n, math.min(34, 12 + speed * 0.4), 0.9, 0.75, 0.32)
	FX.others = prev
end

local function flyStep(j: Junk, dt: number, now: number): boolean
	local part = j.h.part
	if j.land >= 0 then
		-- lying on the ground, then sinking into it
		local k = math.max(0, (now - j.land - j.rest) / 0.5)
		if k >= 1 then
			return false
		end
		if k > 0 then
			part.Size = j.size * (1 - 0.4 * k)
		end
		part.CFrame = CFrame.new(j.pos - UP * (math.max(j.size.X, j.size.Y, j.size.Z) * 0.5 * k))
			* j.rot
		return true
	end
	if now - j.t0 > 6 then
		return false
	end
	local nv = j.vel - UP * (GRAV * dt)
	local np = j.pos + (j.vel + nv) * (0.5 * dt)
	local params = j.params
	if dt > 0 and params then
		local hit = workspace:Raycast(j.pos, np - j.pos, params)
		if hit then
			local speed = nv.Magnitude
			local lift = math.min(j.size.X, j.size.Y, j.size.Z) * 0.5
			if j.embed and hit.Material ~= Enum.Material.Water then
				-- a nail: it sticks where it strikes, point first
				local d = unit(nv, -UP)
				np = hit.Position - d * (j.size.Y * 0.22)
				j.land = now
				nv = Vector3.zero
				if j.clang then
					clang(j, hit.Position, hit.Normal, speed)
				end
			elseif hit.Material == Enum.Material.Water then
				np = hit.Position
				j.land = now - j.rest -- iron sinks at once
				nv = Vector3.zero
			elseif j.bounces < 2 and speed > 10 then
				j.bounces += 1
				np = hit.Position + hit.Normal * lift
				nv = (nv - 2 * nv:Dot(hit.Normal) * hit.Normal) * 0.3
				j.spin *= 0.45
				if j.clang and speed > 22 then
					clang(j, hit.Position, hit.Normal, speed)
				end
			else
				np = hit.Position + hit.Normal * lift
				j.land = now
				nv = Vector3.zero
			end
		end
	end
	j.pos = np
	j.vel = nv
	if j.align and nv.Magnitude > 1 then
		j.rot = ArtKit.along(Vector3.zero, nv).Rotation
	elseif j.land < 0 then
		j.rot = j.rot * CFrame.Angles(j.spin.X * dt, j.spin.Y * dt, j.spin.Z * dt)
	end
	part.CFrame = CFrame.new(np) * j.rot
	local onLand = j.onLand
	if j.land >= 0 and onLand then
		-- (after the move: it sees where the piece came to rest)
		j.onLand = nil
		local prev = FX.others
		FX.others = j.others
		onLand(j)
		FX.others = prev
	end
	return true
end

local function seekStep(j: Junk, _dt: number, now: number): boolean
	local goal = j.goal
	if not goal then
		return false
	end
	local k = math.clamp((now - j.t0) / math.max(j.dur, 1e-3), 0, 1)
	local g = goal()
	local u = k * k -- it speeds up as it closes (a magnet's pull grows near)
	local p = bezier(j.from, j.from + j.bow, g.Position + j.bow * 0.3, g.Position, u)
	j.pos = p
	j.rot = j.rot0:Lerp(g.Rotation, smooth(k * 1.15))
	j.h.part.CFrame = CFrame.new(p) * j.rot
	if k >= 1 then
		local done = j.done
		j.done = nil
		j.goal = nil
		j.step = holdStep
		j.t0 = now
		if done then
			local prev = FX.others
			FX.others = j.others
			done(j)
			FX.others = prev
		end
	end
	return true
end

local function attachStep(j: Junk, _dt: number, now: number): boolean
	local part = j.part
	if not part or part.Parent == nil then
		return false
	end
	local cf = part.CFrame * j.offset
	j.pos = cf.Position
	j.rot = cf.Rotation
	j.h.part.CFrame = cf
	return now - j.t0 < 12
end

local function stepJunk(dt: number)
	local now = FX.now()
	local i = 1
	while i <= #junk do
		local j = junk[i]
		local keep = j.h.part.Parent ~= nil and j.step(j, dt, now)
		if keep then
			i += 1
		else
			FX.release(j.h)
			junk[i] = junk[#junk]
			junk[#junk] = nil
		end
	end
end

local function ensureJunkTicker()
	if junkTick then
		return
	end
	local last = 0
	local handle: FX.TickHandle? = nil
	handle = FX.tick(math.huge, function(e)
		local dt = math.clamp(e - last, 0, 0.1)
		last = e
		local prevOthers = FX.others
		local ok, err = pcall(stepJunk :: any, dt)
		FX.others = prevOthers
		if not ok then
			oops(err)
			for _, j in junk do
				FX.release(j.h)
			end
			table.clear(junk)
		end
		if #junk == 0 then
			if junkTick == handle then
				junkTick = nil
			end
			if handle then
				handle.stop()
			end
		end
	end)
	junkTick = handle
end

-- A new piece of iron at `cf` (nil when the budget is full: garnish stops at 60% of it, so hits keep theirs).
local function spawnJunk(
	name: string,
	material: Enum.Material,
	color: Color3,
	size: Vector3,
	cf: CFrame,
	minor: boolean?
): Junk?
	local cap = math.floor(MAX_JUNK * FX.quality())
	if #junk >= (if minor then math.floor(cap * 0.6) else cap) then
		return nil
	end
	local h = FX.mesh(name, {
		cf = cf,
		size = size,
		color = color,
		material = material,
		t = 0,
		toT = 0,
		life = 60,
	})
	local j: Junk = {
		h = h,
		pos = cf.Position,
		rot = cf.Rotation,
		spin = randomDir() * rnd(4, 11),
		size = size,
		vel = Vector3.zero,
		t0 = FX.now(),
		dur = 0,
		from = cf.Position,
		bow = Vector3.zero,
		rot0 = cf.Rotation,
		goal = nil,
		done = nil,
		part = nil,
		offset = CFrame.identity,
		land = -1,
		rest = 1,
		bounces = 0,
		embed = false,
		align = false,
		clang = true,
		params = nil,
		onLand = nil,
		others = FX.others,
		step = holdStep,
	}
	table.insert(junk, j)
	ensureJunkTicker()
	return j
end

-- The piece flies from where it is (gravity; it strikes the ground, clatters, lies `rest` seconds and sinks).
local paramsFor: { [Instance]: RaycastParams } = setmetatable({}, { __mode = "k" }) :: any
local plainParams: RaycastParams? = nil

local function flyParams(ignore: Instance?): RaycastParams
	local cached = if ignore then paramsFor[ignore] else plainParams
	if cached then
		return cached
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = if ignore then { FX.folder(), ignore } else { FX.folder() }
	params.RespectCanCollide = true
	params.IgnoreWater = false
	if ignore then
		paramsFor[ignore] = params
	else
		plainParams = params
	end
	return params
end

local function flyJunk(j: Junk, vel: Vector3, rest: number, ignore: Instance?)
	j.params = flyParams(ignore)
	j.vel = vel
	j.rest = rest
	j.land = -1
	j.bounces = 0
	j.t0 = FX.now()
	j.step = flyStep
end

-- The piece rides a curve (bowed by `bow`) into `goal` over `dur`, speeding up, turning to the goal's orientation;
-- `done` runs on arrival.
local function seekJunk(
	j: Junk,
	goal: () -> CFrame,
	dur: number,
	bow: Vector3,
	done: ((j: Junk) -> ())?
)
	j.from = j.pos
	j.rot0 = j.rot
	j.goal = goal
	j.dur = dur
	j.bow = bow
	j.done = done
	j.t0 = FX.now()
	j.step = seekStep
end

-- The piece clings to `part` at `offset` (in the part's space) until it is told otherwise.
local function attachJunk(j: Junk, part: BasePart, offset: CFrame)
	j.part = part
	j.offset = offset
	j.t0 = FX.now()
	j.step = attachStep
end

local function endJunk(j: Junk)
	j.step = endStep
end

-- ------------------------------------------------------------------ flashes, rings and arcs

-- The flash at the heart of a strike: a white-hot pop that cools to spark orange, between a red lobe and a blue lobe
-- (the two poles, side by side across the view so the camera sees both), lighting the ground.
local function flash(c: Ctx, p: Vector3, size: number, life: number?, lit: boolean?)
	if not ArtKit.seen(c, p) then
		return
	end
	local l = life or 0.3
	FX.mesh("ball", {
		cf = CFrame.new(p),
		size = Vector3.one * size * 0.25,
		toSize = Vector3.one * size,
		color = WHITE,
		toColor = SPARK_HOT,
		t = 0.12,
		toT = 1,
		fadeAt = 0.25,
		life = l * 0.6,
		ease = "expo",
	})
	local across = perp(toCam(p, Vector3.zAxis))
	FX.mesh("ball", {
		cf = CFrame.new(p + across * size * 0.32),
		size = Vector3.one * size * 0.4,
		toSize = Vector3.one * size * 1.25,
		color = RED,
		toColor = CRIMSON,
		t = 0.42,
		toT = 1,
		life = l,
		ease = "out",
	})
	FX.mesh("ball", {
		cf = CFrame.new(p - across * size * 0.32),
		size = Vector3.one * size * 0.4,
		toSize = Vector3.one * size * 1.25,
		color = BLUE,
		toColor = COBALT,
		t = 0.42,
		toT = 1,
		life = l,
		ease = "out",
	})
	if lit ~= false then
		ArtKit.light(p, RAW_SPARK, size * 2.2, 2.2, l * 1.5) -- (brighter bleached the sand white)
	end
end

type TorusOpts = {
	at: Vector3,
	axis: Vector3?, -- default up (lying flat); a ring standing across a line faces along it
	r0: number,
	r1: number,
	life: number,
	color: Color3,
	toColor: Color3?,
	h: number?, -- the band's thickness along its axis
	t0: number?,
	fadeAt: number?,
	delay: number?,
	ease: FX.Ease?,
	spin: number?,
}

-- A small 3D ring (the Art kit's torus: past a radius of about 7 it thickens into a donut, so the big ones are field
-- rings or the flat ring facing the camera).
local function torus(o: TorusOpts)
	local h = o.h or math.max(0.3, o.r1 * 0.07)
	FX.mesh(piece("ak_torus", "ring"), {
		cf = ArtKit.along(o.at, o.axis or UP),
		size = Vector3.new(o.r0 * 2, h, o.r0 * 2),
		toSize = Vector3.new(o.r1 * 2, h * 0.6, o.r1 * 2),
		color = o.color,
		toColor = o.toColor,
		t = o.t0 or 0.05,
		toT = 1,
		fadeAt = o.fadeAt or 0.4,
		life = o.life,
		delay = o.delay,
		ease = o.ease or "expo",
		spin = o.spin,
	})
end

-- A big thin ring standing face-on to this client's camera (the main kit's ring_thin: one-sided, its face is +Y) at
-- `p`, racing from r0 to r1 (or closing in when r1 < r0).
type FaceRingOpts = {
	toColor: Color3?,
	delay: number?,
	t0: number?,
	fadeAt: number?,
	ease: FX.Ease?,
	to: Vector3?, -- it moves here over its life
	face: Vector3?, -- the way its face looks (default: at this client's camera)
}

local function faceRing(
	p: Vector3,
	r0: number,
	r1: number,
	life: number,
	color: Color3,
	o: FaceRingOpts?
)
	local opts: FaceRingOpts = o or {}
	local face = opts.face or toCam(p, UP)
	local cf = ArtKit.along(p, face)
	local to = opts.to
	FX.mesh("ring_thin", {
		cf = cf,
		toCF = if to then ArtKit.along(to, face) else nil,
		size = Vector3.new(r0 * 2, 0.1, r0 * 2),
		toSize = Vector3.new(r1 * 2, 0.1, r1 * 2),
		color = color,
		toColor = opts.toColor,
		t = opts.t0 or 0.02,
		toT = 1,
		fadeAt = opts.fadeAt or 0.45,
		life = life,
		delay = opts.delay,
		ease = opts.ease or "expo",
	})
end

-- A ring racing over the ground: the main kit's thin flat ring lying face up in Neon (crisp: the soft ring decal read
-- as paint on the floor at these sizes, and a torus that wide lying down reads as a white plate), with the soft ring
-- decal under it as a glow when `soft`.
type GroundRingOpts = {
	delay: number?,
	glow: number?,
	ease: FX.Ease?,
	fadeAt: number?,
	t0: number?,
	soft: boolean?,
}

local function groundRing(
	g: Ground,
	r0: number,
	r1: number,
	life: number,
	color: Color3,
	o: GroundRingOpts?
)
	local opts: GroundRingOpts = o or {}
	local cf = FX.onGround(g, math.random() * 6.28) * CFrame.new(0, 0.1, 0)
	FX.mesh("ring_thin", {
		cf = cf,
		size = Vector3.new(r0 * 2, 0.1, r0 * 2),
		toSize = Vector3.new(r1 * 2, 0.1, r1 * 2),
		color = color,
		t = opts.t0 or 0.05,
		toT = 1,
		fadeAt = opts.fadeAt or 0.4,
		life = life,
		ease = opts.ease or "expo",
		delay = opts.delay,
	})
	if opts.soft then
		FX.mesh("decal", {
			tex = "ring",
			cf = cf * CFrame.new(0, -0.04, 0),
			size = Vector3.new(r0 * 2.1, 0.05, r0 * 2.1),
			toSize = Vector3.new(r1 * 2.1, 0.05, r1 * 2.1),
			color = color,
			glow = opts.glow or 1.2,
			t = 0.45,
			toT = 1,
			fadeAt = opts.fadeAt or 0.35,
			life = life,
			ease = opts.ease or "expo",
			delay = opts.delay,
		})
	end
end

type PoleRingOpts = {
	width: number?,
	ease: string?, -- "in": it speeds up as it closes (default out)
	delay: number?,
	fadeAt: number?,
	follow: (() -> Vector3)?, -- its centre follows this (a moving caster)
	minor: boolean?,
}

-- A pole ring: a field ring lying just over the ground round `center`, closing from r0 to r1 (or opening) while it
-- spins, its thin tail chasing its head (crisp at any size, and it reads as the field, not a target on the floor).
local function poleRing(
	center: Vector3,
	r0: number,
	r1: number,
	life: number,
	color: Color3,
	spin: number,
	o: PoleRingOpts?
)
	local opts: PoleRingOpts = o or {}
	local w = opts.width or 0.32
	local follow = opts.follow
	local easeIn = opts.ease == "in"
	fieldRing({
		center = function(_e: number): Vector3
			return if follow then follow() else center
		end,
		r = function(e: number): number
			local k = math.clamp(e / life, 0, 1)
			local u = if easeIn then k * k else easeOut(k)
			return r0 + (r1 - r0) * u
		end,
		spin = spin,
		width = const(w),
		life = life,
		color = color,
		fadeAt = opts.fadeAt or 0.85,
		delay = opts.delay,
		minor = opts.minor,
	})
end

-- A small smooth arc of field jumping from a to b (the Art kit's half-torus arch), bowed `h` studs toward `bow`,
-- `depth` thick. Never a jagged bolt: magnetism is smooth.
local function arch(
	a: Vector3,
	b: Vector3,
	bow: Vector3,
	h: number,
	depth: number,
	color: Color3,
	life: number,
	delay: number?
)
	local d = b - a
	local span = d.Magnitude
	if span < 0.1 then
		return
	end
	local X = d / span
	local Y = unit(bow - X * X:Dot(bow), perp(X))
	local Z = X:Cross(Y)
	if ArtKit.has("ak_arc") then
		local sy = h * 2 -- the arch is 0.5 tall at its natural size
		-- (a MeshPart is centred on its box: the arch's feet sit 0.258 below the box centre at its natural size)
		FX.mesh("ak_arc", {
			cf = CFrame.fromMatrix((a + b) / 2 + Y * (0.258 * sy), X, Y, Z),
			size = Vector3.new(1.1597 * span, 0.6439 * sy, depth),
			color = color,
			t = 0,
			toT = 1,
			fadeAt = 0.5,
			life = life,
			delay = delay,
		})
	else
		local prev = a
		for i = 1, 4 do
			local u = i / 4
			local q = a:Lerp(b, u) + Y * (h * 4 * u * (1 - u))
			local dd = q - prev
			FX.mesh("cylinder", {
				cf = ArtKit.alongX((prev + q) / 2, dd),
				size = Vector3.new(dd.Magnitude + depth * 0.5, depth, depth),
				color = color,
				t = 0,
				toT = 1,
				fadeAt = 0.5,
				life = life,
				delay = delay,
			})
			prev = q
		end
	end
end

type FilingsOpts = {
	curl: number?, -- radians each line curls round the centre from r0 to r1 (a spiral; 0 = straight out)
	delay: number?,
	a0: number?,
	wave: number?, -- seconds the lines take to lay down from r0 to r1
	size: number?,
	out: boolean?, -- tilted up away from the centre instead of toward it (after the burst)
}

-- Iron filings combed into the field's lines on the ground: `lines` lines out of `center` (straight out, or curling
-- round it by `curl` radians from r0 to r1), slivers laid end to end along each and tilted up toward the pole.
local function filings(
	c: Ctx,
	g: Ground,
	center: Vector3,
	r0: number,
	r1: number,
	lines: number,
	per: number,
	life: number,
	o: FilingsOpts?
)
	if not ArtKit.seen(c, center) then
		return
	end
	local opts: FilingsOpts = o or {}
	local curl = opts.curl or 0
	local a0 = opts.a0 or math.random() * 6.283
	local wave = opts.wave or 0.25
	local s = opts.size or 1
	local y = g.pos.Y + 0.08
	local nl = ArtKit.n(c, lines, center, math.min(lines, 4))
	for i = 1, nl do
		local a = a0 + (i - 1) / nl * math.pi * 2 + rnd(-0.12, 0.12)
		for k = 1, per do
			local u = (k - 0.5 + rnd(-0.2, 0.2)) / per
			local r = r0 + (r1 - r0) * u
			local ang = a + curl * u
			local p = Vector3.new(center.X + math.cos(ang) * r, y, center.Z + math.sin(ang) * r)
			-- along the line (its tangent), tilted up toward the pole (filings stand on end near a magnet)
			local rad = Vector3.new(math.cos(ang), 0, math.sin(ang))
			local tan = Vector3.new(-math.sin(ang), 0, math.cos(ang))
			local along = unit(rad + tan * (curl * r / math.max(r1 - r0, 1)), rad)
			local tilt = (1 - u) * 0.7 + 0.1
			local dirv = unit(
				(if opts.out then along else -along) * math.cos(tilt) + UP * math.sin(tilt),
				along
			)
			local len = rnd(0.55, 1.0) * s * (1.25 - 0.5 * u)
			FX.mesh("block", {
				cf = CFrame.lookAt(p + UP * (len * 0.25 * math.sin(tilt)), p + dirv),
				size = Vector3.new(0.13 * s, 0.1 * s, len),
				color = if math.random() < 0.3 then IRON else DARK,
				material = METAL,
				t = 0,
				toT = 1,
				fadeAt = 0.82,
				life = life,
				delay = (opts.delay or 0) + u * wave,
			})
		end
	end
end

-- A nail of iron shot out of `from` along `vel`: it flies point first and sticks in the ground where it strikes,
-- glowing red-hot where it went in, lies there `rest` seconds and sinks. Landed nails go in `into` (arcs jump
-- between them while they lie there).
local function nail(c: Ctx, from: Vector3, vel: Vector3, len: number, rest: number, into: { Junk }?)
	local j = spawnJunk(
		piece("ak_spike", "shard"),
		METAL,
		IRON,
		Vector3.new(len * 0.18, len, len * 0.18),
		ArtKit.along(from, vel)
	)
	if not j then
		return
	end
	j.align = true
	j.embed = true
	j.onLand = function(jj: Junk)
		-- red-hot where it went in (its +Y runs into the ground; 22% of it is buried past the strike)
		local d = jj.rot.UpVector
		FX.mesh("ball", {
			cf = CFrame.new(jj.pos + d * (jj.size.Y * 0.22)),
			size = Vector3.one * len * 0.6,
			toSize = Vector3.one * len * 0.25,
			color = SPARK_HOT,
			toColor = EMBER,
			t = 0.05,
			toT = 1,
			fadeAt = 0.3,
			life = rest * 0.85,
		})
		if into then
			table.insert(into, jj)
		end
	end
	flyJunk(j, vel, rest, c.model)
end

-- The top of a nail that sticks out of the ground (its point is buried along its +Y).
local function nailTop(j: Junk): Vector3
	return j.pos - j.rot.UpVector * (j.size.Y * 0.42)
end

-- Arcs jumping between the nails in `list` (the field still links the iron) every `step` seconds for `life`.
local function nailArcs(c: Ctx, list: { Junk }, life: number, step: number, reach: number)
	local flip = false
	every(c, life, step, function()
		local n = #list
		if n < 2 then
			return
		end
		local a = list[math.random(1, n)]
		local b = list[math.random(1, n)]
		if a == b or a.land < 0 or b.land < 0 then
			return
		end
		local pa, pb = nailTop(a), nailTop(b)
		local dist = (pa - pb).Magnitude
		if dist > reach or dist < 0.8 or not ArtKit.seen(c, pa) then
			return
		end
		flip = not flip
		arch(pa, pb, UP, 0.5 + dist * 0.3, 0.5, if flip then RED_HOT else BLUE_HOT, rnd(0.1, 0.18))
	end)
end

-- ------------------------------------------------------------------ Z: Lodestone Fist

-- The gauntlet's plates round the right fist, in the hand's space (an R15 hand's -Y runs out past the knuckles): a
-- ring of six curved plates, convex faces out, and a knuckle plate over the fist's face.
type Slot = { cf: CFrame, size: Vector3, mat: Enum.Material, color: Color3 }
local GAUNTLET: { Slot } = {}
do
	for k = 0, 5 do
		local a = k / 6 * math.pi * 2
		local rad = Vector3.new(math.cos(a), 0, math.sin(a))
		local p = rad * 0.85 - UP * 0.25
		table.insert(GAUNTLET, {
			cf = CFrame.lookAt(p, p + rad, UP),
			size = Vector3.new(1.5, 1.8, 0.44),
			mat = if k % 2 == 0 then METAL else PLATE,
			color = if k % 2 == 0 then IRON else STEEL,
		})
	end
	local kp = Vector3.new(0, -1.1, 0)
	table.insert(GAUNTLET, {
		cf = CFrame.lookAt(kp, kp - UP, Vector3.zAxis),
		size = Vector3.new(1.75, 1.55, 0.5),
		mat = PLATE,
		color = STEEL,
	})
end

-- The gauntlet's spikes: five out of the knuckles (splayed round the punch) and three out of the back ring.
local SPIKES: { { base: Vector3, dir: Vector3, len: number } } = {}
do
	for k = 0, 4 do
		local a = k / 5 * math.pi * 2 + 0.3
		local rad = Vector3.new(math.cos(a), 0, math.sin(a))
		table.insert(
			SPIKES,
			{ base = -UP * 1.2 + rad * 0.5, dir = (rad * 0.6 - UP).Unit, len = 2.3 }
		)
	end
	for k = 0, 2 do
		local a = k / 3 * math.pi * 2 + 1
		local rad = Vector3.new(math.cos(a), 0, math.sin(a))
		table.insert(
			SPIKES,
			{ base = rad * 1.05 - UP * 0.2, dir = (rad + UP * 0.25).Unit, len = 1.7 }
		)
	end
end

local function fist(c: Ctx)
	local spec = c.spec
	local hitT = spec.hitAt
	local times = ArtKit.pulses(spec)
	local t2 = times[2] or hitT + 0.1
	local breakT = hitT + 0.32 -- the gauntlet comes apart once the clip's hold is over
	local model = c.model
	local fwd, right = ArtKit.basis(c)
	ArtKit.charge(c, { color = RAW_RED, seconds = hitT, strength = 0.55 })
	local plates: { Junk } = {}
	local spikes: { Junk } = {}
	local nails: { Junk } = {}

	-- the ground under the feet magnetises: two pole rings close in on the caster
	at(c, 0, function()
		local r = ArtKit.root(c)
		if not r or not ArtKit.seen(c, r.Position) then
			return
		end
		local g = ArtKit.ground(c, r.Position)
		poleRing(g.pos + UP * 0.2, 8, 2.2, hitT + 0.05, RED, 5, { ease = "in" })
		poleRing(g.pos + UP * 0.2, 10, 2.8, hitT + 0.05, BLUE, -4, { ease = "in", delay = 0.03 })
		filings(c, g, r.Position, 2.5, 7.5, 10, 3, hitT + 0.9, { wave = 0.12 })
	end)

	-- iron torn up out of the ground rides field lines up into the raised fist
	at(c, 0.02, function()
		local hp = ArtKit.part(c, "RightHand")
		local r = ArtKit.root(c)
		if not hp or not r or not ArtKit.seen(c, hp.Position) then
			return
		end
		local g = ArtKit.ground(c, r.Position)
		-- filings stream in (from the right and behind, where the camera sees them pass)
		every(c, math.max(0.05, hitT - 0.1), 0.022, function()
			for _ = 1, 2 do
				local a = math.random() * math.pi * 1.4 - math.pi * 0.2
				local out = right * math.cos(a) - fwd * math.sin(a) * 0.8 + fwd * 0.25
				local from = g.pos + unit(ArtKit.flat(out), right) * rnd(3.5, 7) + UP * 0.2
				local s = rnd(0.35, 0.7)
				local j = spawnJunk(
					if math.random() < 0.6 then "fx_shard" else ROCKS[math.random(1, 3)],
					METAL,
					if math.random() < 0.5 then DARK else IRON,
					Vector3.new(s, s * rnd(1, 1.8), s),
					CFrame.new(from) * randomRot(),
					true
				)
				if j then
					local off = CFrame.new(randomDir() * 0.4)
					seekJunk(
						j,
						function(): CFrame
							return hp.CFrame * off
						end,
						rnd(0.15, 0.22),
						UP * rnd(2, 4) + unit(from - hp.Position, right) * 1.5,
						function(jj: Junk)
							endJunk(jj)
						end
					)
				end
			end
		end)
		-- four field lines race up from the ground into the fist, red and blue in turn
		for i = 0, 3 do
			local a = (i / 4) * math.pi * 1.2 - 0.2
			local out = unit(ArtKit.flat(right * math.cos(a) - fwd * math.sin(a)), right)
			local G = g.pos + out * rnd(4.5, 6.5) + UP * 0.1
			local life = 0.2
			fieldLine({
				path = function(e: number, u: number): Vector3
					local s = easeOut(e / (life * 0.75))
					local lo = math.max(0, s - 0.6)
					local v = lo + (s - lo) * u
					local Hp = hp.Position
					return bezier(G, G + UP * 4 + out * 1.5, Hp + UP * 2.2 + out * 1.6, Hp, v)
				end,
				width = const(0.42),
				life = life,
				color = if i % 2 == 0 then RED_HOT else BLUE_HOT,
				toColor = if i % 2 == 0 then RED else BLUE,
				fadeAt = 0.7,
				delay = i * 0.045,
			})
		end
		-- the magnet's heart glows red in the fist; its south pole glows blue at the wrist
		local life = math.max(0.1, breakT - 0.02)
		FX.mesh("ball", {
			cf = CFrame.new(0, -0.3, 0),
			size = Vector3.one * 0.6,
			toSize = Vector3.one * 1.5,
			color = RED_HOT,
			toColor = RED,
			t = 0.1,
			toT = 1,
			fadeAt = 0.85,
			life = life,
			follow = hp,
			ease = "out",
		})
		FX.mesh("ball", {
			cf = CFrame.new(0, -0.3, 0),
			size = Vector3.one * 1.2,
			toSize = Vector3.one * 2.6,
			color = RED,
			t = 0.82,
			toT = 1,
			fadeAt = 0.8,
			life = life,
			follow = hp,
			ease = "out",
		})
		FX.mesh("ball", {
			cf = CFrame.new(0, 0.9, 0),
			size = Vector3.one * 1,
			toSize = Vector3.one * 2.2,
			color = BLUE,
			t = 0.7,
			toT = 1,
			fadeAt = 0.8,
			life = life,
			follow = hp,
			ease = "out",
		})
	end)

	-- the gauntlet's plates fly in off the ground and clamp on one after another: clack, clack, clack
	join(c, 0.04, breakT - 0.1, function(skip: number)
		local hp = ArtKit.part(c, "RightHand")
		local r = ArtKit.root(c)
		if not hp or not r or not ArtKit.seen(c, hp.Position) then
			return
		end
		local g = ArtKit.ground(c, r.Position)
		for k, slot in GAUNTLET do
			if skip > 0.16 then
				local jl = spawnJunk(
					piece("ak_plate", "slab_a"),
					slot.mat,
					slot.color,
					slot.size,
					hp.CFrame * slot.cf
				)
				if jl then
					table.insert(plates, jl)
					attachJunk(jl, hp, slot.cf)
				end
				continue
			end
			local spawnT = math.max(0, (k - 1) * 0.022 - skip)
			later(spawnT, function()
				local a = rnd(-0.6, 2.2)
				local from = g.pos
					+ unit(ArtKit.flat(right * math.cos(a) - fwd * math.sin(a)), right) * rnd(
						3,
						5.5
					)
					+ UP * 0.4
				local j = spawnJunk(
					piece("ak_plate", "slab_a"),
					slot.mat,
					slot.color,
					slot.size,
					CFrame.new(from) * randomRot()
				)
				if not j then
					return
				end
				table.insert(plates, j)
				local off = slot.cf
				seekJunk(
					j,
					function(): CFrame
						return hp.CFrame * off
					end,
					rnd(0.1, 0.13),
					UP * rnd(2.5, 4),
					function(jj: Junk)
						attachJunk(jj, hp, off)
						if ArtKit.seen(c, jj.pos) then
							sparks(
								jj.pos,
								unit(jj.pos - hp.Position, UP),
								ArtKit.n(c, 4, jj.pos, 2),
								16,
								0.9,
								0.7,
								0.28
							)
						end
					end
				)
			end)
		end
	end)

	-- the field round the fist tightens and brightens toward the hammer blow
	at(c, 0.12, function()
		local hp = ArtKit.part(c, "RightHand")
		if not hp or not ArtKit.seen(c, hp.Position) then
			return
		end
		local life = math.max(0.06, hitT - 0.12 + 0.03)
		flower(2, function(_e: number): Vector3
			return hp.Position
		end, function(_e: number): Vector3
			return unit(-hp.CFrame.UpVector, fwd)
		end, function(e: number): number
			return 1.1 + 1.4 * smooth(e / life)
		end, const(0.3), life, { spin = 6, h = 0.35, fadeAt = 0.8 })
	end)

	-- the spikes shoot out of the gauntlet a moment before the blow
	at(c, hitT - 0.07, function()
		local hp = ArtKit.part(c, "RightHand")
		if not hp or not ArtKit.seen(c, hp.Position) then
			return
		end
		for _, sp in SPIKES do
			local full = ArtKit.along(sp.base + sp.dir * (sp.len * 0.5), sp.dir)
			local tucked = full - sp.dir * (sp.len * 0.8)
			local j = spawnJunk(
				piece("ak_spike", "shard"),
				METAL,
				STEEL,
				Vector3.new(0.42, sp.len, 0.42),
				hp.CFrame * tucked
			)
			if j then
				table.insert(spikes, j)
				attachJunk(j, hp, tucked)
				local born = FX.now()
				j.step = function(jj: Junk, dt: number, now: number): boolean
					jj.offset = tucked:Lerp(full, easeOut((now - born) / 0.06))
					return attachStep(jj, dt, now)
				end
			end
		end
		sparks(hp.Position, -hp.CFrame.UpVector, ArtKit.n(c, 8, hp.Position, 3), 20, 0.8, 0.8, 0.3)
	end)

	-- the hammer blow (0.30): the polarity flips and everything the gauntlet held is blasted out to the right side
	local S = unit(fwd * 0.8 + right * 0.45 - UP * 0.2, fwd)
	local blowAt = Vector3.zero
	at(c, hitT, function()
		local hp = ArtKit.part(c, "RightHand")
		local r = ArtKit.root(c)
		if not hp or not r then
			return
		end
		local H = hp.Position
		blowAt = H
		ArtKit.punch(c, H, "heavy", RAW_RED)
		if not ArtKit.seen(c, H) then
			return
		end
		flash(c, H, 3.8, 0.32)
		faceRing(H + S * 0.6, 0.8, 7.5, 0.38, RED_HOT, { toColor = RED })
		faceRing(H + S * 0.6, 0.8, 10, 0.46, BLUE_HOT, { toColor = BLUE, delay = 0.04 })
		-- the field blossoms: six loops round the line of the blow, red ahead and blue behind, 18 studs across
		local C = H + S * 1.2
		flower(6, const(C), const(S), function(e: number): number
			return 1.5 + 7.5 * easeOut(e / 0.18)
		end, function(e: number): number
			return 0.78 - 0.4 * math.clamp(e / 0.62, 0, 1)
		end, 0.62, { spin = 0.6, h = 0.5, fadeAt = 0.42 })
		-- iron nails and shrapnel fired out along it
		for _ = 1, ArtKit.n(c, 7, H, 3) do
			nail(
				c,
				H + S,
				unit(S + randomDir() * 0.28 - UP * 0.1, S) * rnd(68, 92),
				rnd(2.4, 3.2),
				rnd(1.7, 2.2),
				nails
			)
		end
		WaterFX.chunks({
			at = H + S,
			dir = S + UP * 0.15,
			speed = 42,
			count = ArtKit.n(c, 16, H, 5),
			size = 0.75,
			spread = 0.5,
			color = IRON,
			piece = "fx_shard",
			material = METAL,
			solid = true,
			rest = 1.4,
			ignore = model,
		})
		sparks(H, S + UP * 0.45 + right * 0.3, ArtKit.n(c, 30, H, 10), 46, 0.75, 1.1, 0.5)
		ArtKit.light(H, RAW_RED, 20, 2.6, 0.35)
	end)

	-- the blow lands on the ground out ahead: rings race out, the ground's iron jumps into the field's lines
	at(c, hitT + 0.03, function()
		local r = ArtKit.root(c)
		if not r then
			return
		end
		local from = if blowAt.Magnitude > 0 then blowAt else r.Position
		local g = ArtKit.ground(c, from + S * 8 + UP * 2)
		if not g.hit or not ArtKit.seen(c, g.pos) then
			return
		end
		groundRing(g, 1, 11, 0.5, RED)
		groundRing(g, 1, 14, 0.62, BLUE, { delay = 0.05 })
		local mat, col = stone(g)
		WaterFX.rocks({
			at = g.pos + UP * 0.5,
			dir = UP + S * 0.4,
			speed = 26,
			count = ArtKit.n(c, 10, g.pos, 3),
			size = 0.7,
			spread = 0.8,
			color = col,
			material = mat,
			ignore = model,
		})
		filings(c, g, g.pos, 1.5, 7, 9, 3, 2.6, { out = false })
		-- the ground stays magnetised round where the blow landed
		poleRing(
			g.pos + UP * 0.2,
			3,
			5.5,
			1.6,
			RED,
			2.5,
			{ width = 0.28, fadeAt = 0.7, minor = true }
		)
		poleRing(
			g.pos + UP * 0.2,
			4,
			7,
			1.8,
			BLUE,
			-2,
			{ width = 0.28, fadeAt = 0.7, minor = true, delay = 0.05 }
		)
		dust(c, g.pos + UP * 0.4, 3, dustOf(g), 1.3)
		flower(3, const(g.pos + UP * 0.6), const(UP), function(e: number): number
			return 2 + 3.5 * easeOut(e / 0.2)
		end, function(e: number): number
			return 0.55 - 0.3 * math.clamp(e / 0.5, 0, 1)
		end, 0.5, { h = 0.3, fadeAt = 0.4, minor = true })
	end)

	-- the second strike (0.40): the field snaps back blue and fires the rest of the nails
	at(c, t2, function()
		local hp = ArtKit.part(c, "RightHand")
		if not hp then
			return
		end
		local H = hp.Position
		ArtKit.punch(c, H, "skill", RAW_BLUE)
		if not ArtKit.seen(c, H) then
			return
		end
		flash(c, H, 3.2, 0.28, false)
		faceRing(H + S * 0.5, 0.6, 7, 0.34, BLUE_HOT, { toColor = BLUE })
		faceRing(H + S * 0.5, 0.6, 5, 0.3, RED_HOT, { toColor = RED, delay = 0.03 })
		local S2 = unit(S + right * 0.25, S)
		for _ = 1, ArtKit.n(c, 5, H, 2) do
			nail(
				c,
				H + S2,
				unit(S2 + randomDir() * 0.32 - UP * 0.12, S2) * rnd(62, 86),
				rnd(2.2, 2.9),
				rnd(1.5, 2),
				nails
			)
		end
		sparks(H, S2 + UP * 0.3, ArtKit.n(c, 16, H, 6), 38, 0.8, 0.95, 0.42)
	end)

	-- the fist smoulders: sparks drip off the gauntlet
	at(c, hitT + 0.02, function()
		local hp = ArtKit.part(c, "RightHand")
		if not hp or not ArtKit.seen(c, hp.Position) then
			return
		end
		every(c, breakT - hitT, 0.05, function()
			sparks(hp.Position + randomDir() * 0.6, -UP + randomDir() * 0.4, 1, 7, 0.5, 0.7, 0.5)
		end)
	end)

	-- the gauntlet comes apart: plates and spikes drop off the fist and clatter on the ground
	at(c, breakT, function()
		local hp = ArtKit.part(c, "RightHand")
		local center = if hp then hp.Position else blowAt
		for _, j in plates do
			if j.step ~= flyStep and j.step ~= endStep then
				flyJunk(
					j,
					unit(j.pos - center, UP) * rnd(8, 15) + UP * rnd(6, 11) + S * 3,
					rnd(1, 1.4),
					model
				)
			end
		end
		for _, j in spikes do
			flyJunk(j, unit(j.pos - center, UP) * rnd(6, 12) + UP * rnd(5, 9), rnd(0.8, 1.2), model)
			j.align = false
		end
		if ArtKit.seen(c, center) then
			sparks(center, UP, ArtKit.n(c, 10, center, 4), 18, 1, 0.8, 0.35)
		end
	end)

	-- arcs jump between the nails while they lie in the ground
	at(c, hitT + 0.16, function()
		nailArcs(c, nails, 1.8, 0.06, 8)
	end)
end

-- ------------------------------------------------------------------ X: Magnet Pull

local function pull(c: Ctx)
	local spec = c.spec
	local hitT = spec.hitAt -- 0.30: the grab (the reach lands out right of the head)
	local holdT = hitT + 0.18 -- 0.48: the grab held
	local haulT = hitT + 0.35 -- 0.65: the fist hauled back to the shoulder
	local range = if spec.range > 0 then spec.range else 32
	local halfW = range * math.tan(math.rad((if spec.angle > 0 then spec.angle else 24) / 2))
	local model = c.model
	local fwd, right = ArtKit.basis(c)
	ArtKit.charge(c, { color = RAW_BLUE, seconds = hitT, strength = 0.5 })

	-- the palm charges: a blue magnet core in the right hand, a small field spinning round it, sparks crackling
	at(c, 0, function()
		local hp = ArtKit.part(c, "RightHand")
		if not hp or not ArtKit.seen(c, hp.Position) then
			return
		end
		local life = haulT + 0.1
		FX.mesh("ball", {
			cf = CFrame.identity,
			size = Vector3.one * 0.5,
			toSize = Vector3.one * 1.7,
			color = BLUE_HOT,
			toColor = BLUE,
			t = 0.1,
			toT = 1,
			fadeAt = 0.85,
			life = life,
			follow = hp,
			ease = "out",
		})
		FX.mesh("ball", {
			cf = CFrame.identity,
			size = Vector3.one * 1.2,
			toSize = Vector3.one * 4.2,
			color = BLUE,
			t = 0.8,
			toT = 1,
			fadeAt = 0.8,
			life = life,
			follow = hp,
			ease = "out",
		})
		flower(2, function(_e: number): Vector3
			return hp.Position
		end, function(_e: number): Vector3
			return unit(-hp.CFrame.UpVector, fwd)
		end, function(e: number): number
			return 1.2 + 1.8 * smooth(e / hitT)
		end, const(0.3), hitT + 0.02, { spin = 5, h = 0.3, fadeAt = 0.75 })
		every(c, hitT, 0.05, function()
			sparks(hp.Position, randomDir(), 2, 10, 0.8, 0.6, 0.25)
		end)
	end)

	-- the field reaches down the cone: blue rings light the ground at 8, 16, 24 and 32 studs; filings stand up along
	-- it, pointing back at the caster
	at(c, 0.04, function()
		local r = ArtKit.root(c)
		if not r or not ArtKit.seen(c, r.Position) then
			return
		end
		for i = 1, 4 do
			local d = range * i / 4
			local g = ArtKit.ground(c, r.Position + fwd * d + UP * 2)
			if g.hit then
				groundRing(
					g,
					1,
					halfW * d / range + 1.2,
					0.34,
					BLUE,
					{ delay = (i - 1) * 0.04, fadeAt = 0.6 }
				)
			end
		end
		local g0 = ArtKit.ground(c, r.Position)
		local y = g0.pos.Y + 0.08
		for lane = -2, 2 do
			for k = 1, ArtKit.n(c, 6, r.Position, 3) do
				local d = range * (k - 0.3 + rnd(-0.15, 0.15)) / 6
				local p = r.Position + fwd * d + right * (lane * halfW * 0.38 * d / range)
				p = Vector3.new(p.X, y, p.Z)
				local back = unit(-fwd * 0.8 + UP * 0.5, -fwd)
				FX.mesh("block", {
					cf = CFrame.lookAt(p, p + back),
					size = Vector3.new(0.13, 0.1, rnd(0.6, 1)),
					color = DARK,
					material = METAL,
					t = 0,
					toT = 1,
					fadeAt = 0.8,
					life = 2.6,
					delay = k * 0.025,
				})
			end
		end
	end)

	-- the field reaches down the cone: two lines race along the ground out to its far corners
	at(c, 0.05, function()
		local r = ArtKit.root(c)
		if not r or not ArtKit.seen(c, r.Position) then
			return
		end
		local g0 = ArtKit.ground(c, r.Position)
		local o = Vector3.new(r.Position.X, g0.pos.Y + 0.25, r.Position.Z)
		for k = -1, 1, 2 do
			local A = o + fwd * 1.5 + right * (k * 0.8)
			local B = o + fwd * range + right * (k * halfW)
			fieldLine({
				path = function(e: number, u: number): Vector3
					local s = easeOut(e / 0.2)
					local lo = math.max(0, s - 0.55)
					return A:Lerp(B, lo + (s - lo) * u)
				end,
				width = const(0.32),
				life = 0.28,
				color = BLUE_HOT,
				toColor = BLUE,
				fadeAt = 0.6,
			})
		end
	end)

	-- the lashes: five field lines whip out of the palm down the cone, bowed wide out to the sides and up (a line
	-- thrown straight away from the camera sits on one spot of the screen), hook their tips at the far end, hold, then
	-- drag their hooks back over the ground with the haul (scoring it) and snap back into the palm
	local tips: { [number]: Vector3 } = {}
	local slab: Junk? = nil -- the slab of ground the hooks tear out and drag back
	local clamps: { Junk } = {}
	local reachT = 0.12
	at(c, hitT, function()
		local r = ArtKit.root(c)
		local hp = ArtKit.part(c, "RightHand")
		if not r or not hp then
			return
		end
		local base = r.Position
		local gF = ArtKit.ground(c, base + fwd * range + UP * 2)
		local F = if gF.hit then gF.pos else base + fwd * range - UP * 3
		local gN = ArtKit.ground(c, base + fwd * 10 + UP * 2)
		local N = if gN.hit then gN.pos else base + fwd * 10 - UP * 3
		local hook = 0.14
		for k = -2, 2 do
			local side = if k == 0 then 0 elseif k > 0 then 1 else -1
			local ak = math.abs(k)
			local far = F + right * (k * halfW * 0.42) - fwd * (ak * 1.5) + UP * 1.2
			local near = N + right * (k * halfW * 0.42 * 10 / range) + UP * 0.9
			local bow = right * (side * (if ak == 2 then 5.5 else 3))
				+ UP * (if ak == 0 then 6.5 elseif ak == 1 then 4.5 else 2.5)
			local curl = unit(-UP * 0.7 + right * (side * 0.7) - fwd * 0.3, -UP)
			-- where the hook is at e, and how much of the line is out
			local function state(e: number): (Vector3, number)
				if e < reachT then
					return far, easeOut(e / reachT)
				elseif e < 0.18 then
					return far, 1
				elseif e < 0.35 then
					return far:Lerp(near, smooth((e - 0.18) / 0.17)), 1
				end
				return near, 1 - easeOut((e - 0.35) / 0.1)
			end
			local function curve(H: Vector3, hk: Vector3, v: number): Vector3
				local d = hk - H
				local b = bow * math.clamp(d.Magnitude / range, 0.25, 1)
				-- (bowed widest close to the caster, where the camera sees size, then converging on the far end)
				return bezier(H, H + d * 0.08 + b * 1.25, H + d * 0.45 + b * 0.55, hk, v)
			end
			fieldLine({
				path = function(e: number, u0: number): Vector3
					-- (thin end at the palm, right in front of the camera; full at the hook, 32 studs off)
					local u = 1 - u0
					local hk, sv = state(e)
					local H = hp.Position
					if u >= hook then
						return curve(H, hk, sv * (1 - (u - hook) / (1 - hook)))
					end
					-- the hook: past the tip it curls round, down and out
					local tipP = curve(H, hk, sv)
					local tt = unit(tipP - curve(H, hk, math.max(0, sv - 0.03)), fwd)
					local th = (hook - u) / hook * 2.6
					local rh = 1.3
					return tipP + tt * (math.sin(th) * rh) + curl * ((1 - math.cos(th)) * rh)
				end,
				width = function(e: number): number
					return 0.9
						* (if e < 0.35 then 1 else 1 - 0.7 * math.clamp((e - 0.35) / 0.1, 0, 1))
				end,
				update = function(e: number): boolean?
					local hk, sv = state(e)
					tips[k] = curve(hp.Position, hk, sv)
					return nil
				end,
				life = 0.45,
				color = if k % 2 == 0 then RED else BLUE,
				hum = 0.05,
				fadeAt = 0.9,
			})
		end
		if ArtKit.seen(c, hp.Position) then
			faceRing(hp.Position + fwd * 1.2, 0.6, 5, 0.26, BLUE_HOT, { toColor = BLUE })
			sparks(hp.Position, fwd + UP * 0.2, ArtKit.n(c, 10, hp.Position, 4), 30, 0.6, 0.9, 0.3)
		end
	end)

	-- the hooks bite at the far end: a burst there, the ground's iron and rock torn up and streaming back
	at(c, hitT + reachT, function()
		local r = ArtKit.root(c)
		local hp = ArtKit.part(c, "RightHand")
		if not r or not hp then
			return
		end
		local gF = ArtKit.ground(c, r.Position + fwd * range + UP * 2)
		local F = if gF.hit then gF.pos else r.Position + fwd * range - UP * 3
		ArtKit.punch(c, F, "skill", RAW_BLUE)
		for k = -2, 2 do
			local tp = tips[k]
			if tp and ArtKit.seen(c, tp) then
				sparks(tp, UP - fwd * 0.5, ArtKit.n(c, 5, tp, 2), 20, 0.8, 0.8, 0.3)
				flash(c, tp, 1.8, 0.22, false)
			end
		end
		if not ArtKit.seen(c, F) then
			return
		end
		flash(c, F + UP * 1.5, 5.5, 0.34)
		faceRing(F + UP * 2, 1, 10, 0.35, RED_HOT, { toColor = RED })
		faceRing(F + UP * 2, 1, 14, 0.42, BLUE_HOT, { toColor = BLUE, delay = 0.05 })
		groundRing(gF, 1, 10, 0.5, RED)
		groundRing(gF, 1, 13, 0.6, BLUE, { delay = 0.06 })
		flower(3, const(F + UP * 1.6), const(-fwd), function(e: number): number
			return 1 + 7.5 * easeOut(e / 0.18)
		end, function(e: number): number
			return 0.55 - 0.3 * math.clamp(e / 0.5, 0, 1)
		end, 0.5, { h = 0.4, spin = 1, fadeAt = 0.45 })
		local mat, col = stone(gF)
		WaterFX.rocks({
			at = F + UP * 0.4,
			dir = UP - fwd * 0.3,
			speed = 22,
			count = ArtKit.n(c, 8, F, 3),
			size = 0.6,
			spread = 0.8,
			color = col,
			material = mat,
			ignore = model,
		})
		dust(c, F + UP * 0.5, 3, dustOf(gF), 1.4)
		-- the grab marked from afar: a column of field rings spins up out of the ground at the hook point
		for k = 0, 3 do
			local h0 = 0.4 + k * 2.1
			fieldRing({
				center = function(e: number): Vector3
					return F + UP * (h0 + 1.6 * easeOut(e / 0.3))
				end,
				r = function(e: number): number
					return (3.2 - k * 0.35)
						* easeOut(e / 0.12)
						* (1 - 0.35 * math.clamp((e - 0.3) / 0.25, 0, 1))
				end,
				spin = if k % 2 == 0 then 8 else -8,
				width = const(0.45),
				life = 0.55,
				color = if k % 2 == 0 then RED else BLUE,
				fadeAt = 0.6,
				delay = k * 0.04,
			})
		end
		-- the hooks tear a slab of the ground out, iron plates clamped on it, and it rides the middle hook: lifted out, held,
		-- then dragged back over the ground toward the caster (it grows on screen as it comes)
		do
			local sj = spawnJunk(
				"rock_c",
				Enum.Material.Slate,
				LODE,
				Vector3.new(5.2, 2.8, 4.4),
				CFrame.new(F - UP * 1.4) * CFrame.Angles(0, math.random() * 6.28, 0)
			)
			if sj then
				slab = sj
				local born = FX.now()
				local base = sj.rot
				local dragFor = haulT - (hitT + reachT)
				sj.step = function(jj: Junk, _dt: number, now: number): boolean
					local e = now - born
					local tp = tips[0]
					if e <= dragFor and tp then
						local gg = FX.ground(tp + UP * 2, model, 10)
						local y = (if gg.hit then gg.pos.Y else tp.Y - 1.2) + 1.0
						local lift = easeOut(e / 0.08)
						jj.pos = Vector3.new(tp.X, y - (1 - lift) * 2.4, tp.Z) + fwd * 1.8 -- (the hook grips its near face)
					end
					jj.rot = base
						* CFrame.Angles(math.sin(e * 23) * 0.06, 0, math.sin(e * 17) * 0.06)
					jj.h.part.CFrame = CFrame.new(jj.pos) * jj.rot
					return e < dragFor + 0.4
				end
				for k = 0, 2 do
					local a = k / 3 * math.pi * 2
					local off = CFrame.new(math.cos(a) * 1.3, 1.05, math.sin(a) * 1.1)
						* CFrame.lookAt(
							Vector3.zero,
							Vector3.new(math.cos(a), 0.9, math.sin(a)),
							UP
						)
					local cj = spawnJunk(
						piece("ak_plate", "slab_a"),
						if k == 1 then PLATE else METAL,
						if k == 1 then STEEL else IRON,
						Vector3.new(1.6, 1.3, 0.4),
						sj.h.part.CFrame * off
					)
					if cj then
						table.insert(clamps, cj)
						attachJunk(cj, sj.h.part, off)
					end
				end
			end
		end
		-- loose iron and rock ripped up there: it lifts, hangs a beat, then streams back along the lashes
		for i = 1, ArtKit.n(c, 16, F, 5) do
			local from = ArtKit.inDisc(F, 5) + UP * 0.3
			local isIron = math.random() < 0.6
			local s = rnd(0.8, 1.6)
			local j = spawnJunk(
				if isIron then "fx_shard" else ROCKS[math.random(1, 3)],
				if isIron then METAL else mat,
				if isIron then IRON else col,
				Vector3.new(s, s * rnd(1, 1.6), s),
				CFrame.new(from) * randomRot()
			)
			if j then
				local hover = from + UP * rnd(1.5, 3.5) - fwd * rnd(0, 2)
				local hoverCF = CFrame.new(hover) * randomRot()
				seekJunk(
					j,
					function(): CFrame
						return hoverCF
					end,
					rnd(0.08, 0.14),
					UP * 1,
					function(jj: Junk)
						local wait = (i % 5) * 0.025 + rnd(0, 0.03)
						later(wait, function()
							if jj.step ~= holdStep then
								return
							end
							local off = CFrame.new(randomDir() * 0.6)
							seekJunk(
								jj,
								function(): CFrame
									return hp.CFrame * off
								end,
								rnd(0.22, 0.32),
								UP * rnd(2, 5) + right * rnd(-4, 4),
								function(j3: Junk)
									if math.random() < 0.5 then
										flyJunk(
											j3,
											fwd * rnd(3, 7) + randomDir() * 4 + UP * 3,
											rnd(1.4, 2),
											model
										)
									else
										endJunk(j3)
										if ArtKit.seen(c, j3.pos) then
											sparks(j3.pos, fwd, 2, 14, 0.9, 0.6, 0.25)
										end
									end
								end
							)
						end)
					end
				)
			end
		end
	end)

	-- the pull, made visible: rings race in down the cone from the far end and close on the palm
	at(c, hitT + 0.02, function()
		local hp = ArtKit.part(c, "RightHand")
		local r = ArtKit.root(c)
		if not hp or not r or not ArtKit.seen(c, r.Position) then
			return
		end
		local n = 0
		every(c, holdT - hitT, 0.035, function()
			n += 1
			local d0 = range * rnd(0.82, 0.95)
			local p0 = r.Position + fwd * d0 + UP * 1.5
			faceRing(p0, halfW * d0 / range + 1.8, 1.2, 0.3, if n % 2 == 0 then RED else BLUE, {
				to = hp.Position + fwd * 1.5,
				ease = "in",
				t0 = 0.08,
				fadeAt = 0.75,
			})
		end)
	end)

	-- the haul: the hooks drag the ground back toward the caster, grinding sparks and scoring furrows
	local furrow: { Vector3 } = {}
	at(c, holdT, function()
		local r = ArtKit.root(c)
		if not r or not ArtKit.seen(c, r.Position) then
			return
		end
		local n = 0
		every(c, haulT - holdT, 0.03, function()
			n += 1
			for k = -2, 2 do
				local tp = tips[k]
				if tp then
					local g = ArtKit.ground(c, tp + UP)
					if g.hit and (g.pos - tp).Magnitude < 4 then
						FX.mesh("decal", {
							tex = "scorch",
							cf = CFrame.lookAt(g.pos + UP * 0.05, g.pos + UP * 0.05 + fwd),
							size = Vector3.new(1.8, 0.05, 3.4),
							color = SCORCH,
							t = 0.2,
							toT = 1,
							fadeAt = 0.75,
							life = 2.6,
						})
						table.insert(furrow, g.pos)
						sparks(g.pos + UP * 0.3, UP * 0.7 - fwd * 0.6, 2, 22, 0.6, 0.85, 0.3)
						if k == 0 then
							-- the slab grinds over the ground behind it
							local sj = slab
							if sj and sj.step ~= endStep then
								sparks(
									sj.pos - UP * 0.9 + fwd * 2,
									UP * 0.6 + fwd * 0.5,
									3,
									24,
									0.7,
									1,
									0.32
								)
								if n % 2 == 0 then
									dust(c, sj.pos - UP * 0.6 + fwd * 2.2, 1, dustOf(g), 1.3)
								end
							end
						end
						if n % 3 == 0 then
							dust(c, g.pos + UP * 0.3, 1, dustOf(g), 0.9)
						end
					end
				end
			end
		end)
	end)

	-- the clang (0.65): whatever was caught arrives at the caster's fist
	at(c, haulT, function()
		local hp = ArtKit.part(c, "RightHand")
		local r = ArtKit.root(c)
		if not hp or not r then
			return
		end
		local H = hp.Position
		ArtKit.punch(c, H, "heavy", RAW_BLUE)
		if not ArtKit.seen(c, H) then
			return
		end
		flash(c, H + fwd * 1, 3.6, 0.3)
		faceRing(H + fwd * 2, 0.6, 6, 0.32, BLUE_HOT, { toColor = BLUE })
		faceRing(H + fwd * 2, 0.6, 4.2, 0.28, RED_HOT, { toColor = RED, delay = 0.03 })
		groundRing(ArtKit.ground(c, r.Position), 1, 8, 0.45, BLUE)
		sparks(H, fwd + UP * 0.3, ArtKit.n(c, 18, H, 6), 30, 0.7, 0.9, 0.4)
		-- the slab, dragged in, smashes: rock and iron burst off it, its clamps fly
		local sj = slab
		if sj and sj.step ~= endStep and sj.h.part.Parent ~= nil then
			local p = sj.pos
			endJunk(sj)
			local gs = ArtKit.ground(c, p + UP * 2)
			local smat, scol = stone(gs)
			WaterFX.rocks({
				at = p,
				dir = UP + fwd * 0.3,
				speed = 28,
				count = ArtKit.n(c, 12, p, 4),
				size = 0.95,
				spread = 0.85,
				color = scol,
				material = smat,
				ignore = model,
			})
			WaterFX.chunks({
				at = p + UP * 0.6,
				dir = UP - fwd * 0.4,
				speed = 30,
				count = ArtKit.n(c, 6, p, 2),
				size = 0.7,
				spread = 0.7,
				color = IRON,
				piece = "fx_shard",
				material = METAL,
				solid = true,
				rest = 1.4,
				ignore = model,
			})
			for _, cj in clamps do
				if cj.step ~= flyStep and cj.step ~= endStep then
					flyJunk(
						cj,
						unit(cj.pos - p, UP) * rnd(10, 16) + UP * rnd(6, 10),
						rnd(1.2, 1.6),
						model
					)
				end
			end
			flash(c, p + UP * 0.8, 3.4, 0.28, false)
			if gs.hit then
				groundRing(gs, 1, 7.5, 0.42, RED)
				dust(c, gs.pos + UP * 0.5, 3, dustOf(gs), 1.5)
			end
		end
		-- the furrows' iron: filings line the scores, pointing back at the caster
		local back = unit(-fwd * 0.85 + UP * 0.4, -fwd)
		for i = 1, #furrow, 2 do
			local p = furrow[i] + right * rnd(-0.5, 0.5) + fwd * rnd(-0.4, 0.4)
			FX.mesh("block", {
				cf = CFrame.lookAt(p + UP * 0.1, p + UP * 0.1 + back),
				size = Vector3.new(0.14, 0.1, rnd(0.6, 1.1)),
				color = DARK,
				material = METAL,
				t = 0,
				toT = 1,
				fadeAt = 0.8,
				life = 2.2,
			})
		end
		every(c, 0.5, 0.05, function()
			sparks(hp.Position + randomDir() * 0.4, -UP + randomDir() * 0.4, 1, 6, 0.5, 0.6, 0.45)
		end)
	end)

	-- arcs crawl along the furrows while the ground stays magnetised
	at(c, haulT + 0.05, function()
		local flip = false
		every(c, 1.4, 0.12, function()
			local n = #furrow
			if n < 4 then
				return
			end
			local i = math.random(1, n - 3)
			local a, b = furrow[i], furrow[i + math.random(2, 3)]
			if not ArtKit.seen(c, a) then
				return
			end
			flip = not flip
			arch(
				a + UP * 0.15,
				b + UP * 0.15,
				UP,
				rnd(0.6, 1.2),
				0.34,
				if flip then RED_HOT else BLUE_HOT,
				0.12
			)
		end)
	end)
end

-- ------------------------------------------------------------------ C: Iron Shell

-- Where each plate of the shell locks on, in the space of the body part it rides (R15: X right, Y up, -Z forward), so
-- the armour moves with the stance: a breastplate ring, a flared skirt, pauldrons over the shoulders with a spike on
-- each, and a collar leaning in round the neck.
type ArmourSlot = {
	part: string,
	cf: CFrame,
	size: Vector3,
	mat: Enum.Material,
	color: Color3,
	name: string,
}
local SHELL: { ArmourSlot } = {}
do
	for k = 0, 6 do
		local a = k / 7 * math.pi * 2 + 0.22
		local p = Vector3.new(math.cos(a) * 1.42, 0.15, math.sin(a) * 1.02)
		local out = Vector3.new(math.cos(a) / 1.42, 0, math.sin(a) / 1.02).Unit
		table.insert(SHELL, {
			part = "UpperTorso",
			cf = CFrame.lookAt(p, p + out, UP),
			size = Vector3.new(1.4, 1.65, 0.44),
			mat = if k % 2 == 0 then PLATE else METAL,
			color = if k % 2 == 0 then STEEL else IRON,
			name = "ak_plate",
		})
	end
	for k = 0, 6 do
		local a = k / 7 * math.pi * 2
		local p = Vector3.new(math.cos(a) * 1.36, -0.45, math.sin(a) * 1.06)
		local out = Vector3.new(math.cos(a) / 1.36, 0, math.sin(a) / 1.06).Unit
		table.insert(SHELL, {
			part = "LowerTorso",
			cf = CFrame.lookAt(p, p + out, UP) * CFrame.Angles(0.28, 0, 0),
			size = Vector3.new(1.32, 1.5, 0.42),
			mat = if k % 2 == 0 then METAL else PLATE,
			color = if k % 2 == 0 then IRON else STEEL,
			name = "ak_plate",
		})
	end
	for _, sd in { -1, 1 } do
		local arm = if sd > 0 then "RightUpperArm" else "LeftUpperArm"
		local p = Vector3.new(sd * 0.3, 0.5, 0)
		local out = Vector3.new(sd, 0.65, 0).Unit
		table.insert(SHELL, {
			part = arm,
			cf = CFrame.lookAt(p, p + out, UP),
			size = Vector3.new(1.85, 1.45, 0.56),
			mat = METAL,
			color = IRON,
			name = "ak_plate",
		})
		local sp = p + out * 0.75
		table.insert(SHELL, {
			part = arm,
			cf = ArtKit.along(sp, out),
			size = Vector3.new(0.4, 1.6, 0.4),
			mat = METAL,
			color = DARK,
			name = "ak_spike",
		})
	end
	for k = 0, 3 do
		local a = k / 4 * math.pi * 2 + math.pi / 4
		local p = Vector3.new(math.cos(a) * 0.82, 1.05, math.sin(a) * 0.62)
		local out = Vector3.new(math.cos(a), 0, math.sin(a))
		table.insert(SHELL, {
			part = "UpperTorso",
			cf = CFrame.lookAt(p, p + out, UP) * CFrame.Angles(0.45, 0, 0),
			size = Vector3.new(1.05, 0.8, 0.34),
			mat = PLATE,
			color = STEEL,
			name = "ak_plate",
		})
	end
end

local function shell(c: Ctx)
	local spec = c.spec
	local hitT = spec.hitAt -- 0.30: the plates lock on
	local hold = math.max(ArtKit.ride(spec), 0.5) -- 3 s (the server's damage cut)
	local dropT = hitT + hold -- 3.30: they drop off
	local model = c.model
	ArtKit.charge(c, { color = RAW_STEEL, seconds = hitT, strength = 0.6 })
	local pieces: { Junk } = {}
	local orbiters: { Junk } = {}

	-- the plates rip up out of the ground all round, hang a beat, then slam in along the field and lock on at 0.30
	join(c, 0, dropT - 0.1, function(skip: number)
		local r = ArtKit.root(c)
		if not r or not ArtKit.seen(c, r.Position) then
			return
		end
		local g = ArtKit.ground(c, r.Position)
		if skip < 0.1 then
			poleRing(g.pos + UP * 0.2, 12, 2.2, hitT + 0.02, RED, 4, { ease = "in" })
			poleRing(
				g.pos + UP * 0.2,
				10,
				1.8,
				hitT + 0.02,
				BLUE,
				-3.5,
				{ ease = "in", delay = 0.03 }
			)
		end
		local mat, col = stone(g)
		local start = FX.now() - skip
		local lines = 0
		for i, slot in SHELL do
			if FX.quality() < 0.5 and i % 2 == 0 and slot.name == "ak_plate" then
				continue
			end
			local part = model:FindFirstChild(slot.part)
			if not (part and part:IsA("BasePart")) then
				continue
			end
			local bodyPart: BasePart = part
			if skip >= hitT - 0.12 then
				-- (joined too late to see them fly: they are already locked on)
				local jl = spawnJunk(
					piece(slot.name, "slab_a"),
					slot.mat,
					slot.color,
					slot.size,
					bodyPart.CFrame * slot.cf
				)
				if jl then
					table.insert(pieces, jl)
					attachJunk(jl, bodyPart, slot.cf)
				end
				continue
			end
			local slotWorld = bodyPart.CFrame * slot.cf
			local out = unit(ArtKit.flat(slotWorld.Position - r.Position), Vector3.zAxis)
			out = unit(turn(out, UP, rnd(-0.35, 0.35)), out)
			local G = g.pos + out * rnd(8, 11.5)
			local j = spawnJunk(
				piece(slot.name, "slab_a"),
				slot.mat,
				slot.color,
				slot.size,
				CFrame.new(G - UP * 0.6) * randomRot()
			)
			if not j then
				continue
			end
			table.insert(pieces, j)
			if i % 3 == 0 then
				WaterFX.rocks({
					at = G + UP * 0.3,
					dir = UP,
					speed = 14,
					count = 2,
					size = 0.45,
					spread = 0.9,
					color = col,
					material = mat,
					ignore = model,
					minor = true,
				})
				dust(c, G + UP * 0.3, 1, dustOf(g), 0.9)
			end
			-- up out of the ground to a hover, shaking
			local hover = CFrame.new(G + UP * rnd(2, 4.5) - out * rnd(0, 1.5)) * randomRot()
			local arrive = hitT - (#SHELL - i) * 0.004 -- (the clangs cascade over the last frames)
			local fly = rnd(0.1, 0.13)
			local off = slot.cf
			seekJunk(
				j,
				function(): CFrame
					return hover
				end,
				rnd(0.09, 0.13),
				UP * 1.5,
				function(jj: Junk)
					local wait = math.max(0, start + arrive - fly - FX.now())
					later(wait, function()
						if jj.step ~= holdStep then
							return
						end
						seekJunk(
							jj,
							function(): CFrame
								return bodyPart.CFrame * off
							end,
							fly,
							UP * 2 + out * 1.5,
							function(j3: Junk)
								attachJunk(j3, bodyPart, off)
								if ArtKit.seen(c, j3.pos) then
									sparks(
										j3.pos,
										unit(j3.pos - r.Position, UP) + UP * 0.3,
										3,
										15,
										1,
										0.75,
										0.28
									)
								end
							end
						)
					end)
				end
			)
			-- a field line holds each other plate to the body as it comes in
			if i % 2 == 1 and lines < 8 then
				lines += 1
				local jRef = j
				local red = lines % 2 == 0
				fieldLine({
					path = function(_e: number, u: number): Vector3
						local a = jRef.pos
						local b = (bodyPart.CFrame * off).Position
						local mid = (a + b) / 2 + UP * 2.2
						return bezier(a, a:Lerp(mid, 0.7), b:Lerp(mid, 0.5), b, u)
					end,
					width = const(0.36),
					life = hitT - 0.02,
					color = if red then RED else BLUE,
					fadeAt = 0.82,
					delay = 0.04,
				})
			end
		end
	end)

	-- the lock (0.30): every plate clamps on at once, sparks at every seam, a shock rolls out over the ground
	at(c, hitT, function()
		local r = ArtKit.root(c)
		if not r then
			return
		end
		local chest = ArtKit.chest(c)
		ArtKit.punch(c, chest, "heavy", RAW_BLUE)
		if not ArtKit.seen(c, chest) then
			return
		end
		local g = ArtKit.ground(c, r.Position)
		flash(c, chest, 3, 0.26)
		groundRing(g, 2, 15, 0.55, BLUE, { glow = 1.8 })
		groundRing(g, 2, 11, 0.5, RED, { delay = 0.04 })
		poleRing(r.Position - UP * 0.6, 2, 7, 0.4, BLUE, 9, { width = 0.4, fadeAt = 0.4 })
		poleRing(chest, 2, 6, 0.36, RED, -9, { width = 0.36, fadeAt = 0.4, delay = 0.03 })
		sparks(chest, UP * 0.5, ArtKit.n(c, 26, chest, 8), 30, 1.2, 1, 0.45)
		for k = 1, 3 do
			local a = k / 3 * math.pi * 2
			dust(c, g.pos + Vector3.new(math.cos(a) * 4, 0.4, math.sin(a) * 4), 1, dustOf(g), 1.1)
		end
		ArtKit.light(chest, RAW_BLUE, 18, 2.2, 0.35)
	end)

	-- the hold (0.30 to 3.30): the shell's field loops from the head round to the feet and turns slowly round the
	-- armoured body; arcs jump the seams; filings orbit it
	join(c, hitT, hold - 0.15, function(skip: number)
		local r = ArtKit.root(c)
		if not r or not ArtKit.seen(c, r.Position) then
			return
		end
		local life = hold - skip
		local function body(_e: number): Vector3
			local rr = ArtKit.root(c)
			return (if rr then rr.Position else r.Position) - UP * 0.35
		end
		for k = 1, 4 do
			local ak = k / 4 * math.pi * 2
			loop({
				center = body,
				axis = const(UP),
				side = function(e: number): Vector3
					return Vector3.new(math.cos(ak + e * 0.9), 0, math.sin(ak + e * 0.9))
				end,
				l = function(e: number): number
					local grow = easeOut(e / 0.16)
					local gone = 1 - smooth((e - (life - 0.14)) / 0.12)
					return (0.6 + 3.8 * grow + 0.3 * math.sin(e * 6.5 + k)) * gone + 0.05
				end,
				h = 2.55,
				width = const(0.36),
				life = life,
				fadeAt = 0.96,
				hum = 0.03,
			})
		end
		-- the seams glow between the breastplates
		local ut = ArtKit.part(c, "UpperTorso")
		if ut then
			for k = 0, 6 do
				local a = (k + 0.5) / 7 * math.pi * 2 + 0.22
				local p = Vector3.new(math.cos(a) * 1.5, 0.15, math.sin(a) * 1.1)
				FX.mesh("cylinder", {
					cf = ArtKit.alongX(p, UP),
					size = Vector3.new(1.45, 0.13, 0.13),
					color = if k % 2 == 0 then RED_HOT else BLUE_HOT,
					toColor = if k % 2 == 0 then RED else BLUE,
					t = 0.05,
					toT = 1,
					fadeAt = 0.95,
					life = life,
					follow = ut,
				})
			end
		end
		-- the ground under the feet stays magnetised
		local g = ArtKit.ground(c, r.Position)
		local function feet(): Vector3
			local rr = ArtKit.root(c)
			local gg = if rr then ArtKit.ground(c, rr.Position) else g
			return gg.pos + UP * 0.2
		end
		poleRing(g.pos + UP * 0.2, 3.6, 3.6, life, RED, 1.4, { follow = feet, fadeAt = 0.93 })
		poleRing(g.pos + UP * 0.2, 2.5, 2.5, life, BLUE, -1.8, { follow = feet, fadeAt = 0.93 }) -- filings orbit the armour
		for i = 1, ArtKit.n(c, 14, r.Position, 4) do
			local s = rnd(0.35, 0.6)
			local j = spawnJunk(
				"fx_shard",
				METAL,
				DARK,
				Vector3.new(s, s * 1.8, s),
				CFrame.new(r.Position) * randomRot(),
				true
			)
			if j then
				table.insert(orbiters, j)
				local a = rnd(0, math.pi * 2)
				local y = -1.6 + (i / 14) * 4.2
				local rad = rnd(2.3, 3.2)
				local wspd = rnd(2, 3.2)
				j.step = function(jj: Junk, dt: number, now: number): boolean
					local rr = ArtKit.root(c)
					if not rr then
						return false
					end
					a += wspd * dt
					jj.pos = rr.Position
						+ Vector3.new(
							math.cos(a) * rad,
							y + math.sin(now * 3 + i) * 0.3,
							math.sin(a) * rad
						)
					jj.rot = jj.rot * CFrame.Angles(jj.spin.X * dt, jj.spin.Y * dt, jj.spin.Z * dt)
					jj.h.part.CFrame = CFrame.new(jj.pos) * jj.rot
					return now - jj.t0 < hold + 1
				end
			end
		end
		-- arcs jump between neighbouring plates; sparks crackle at the seams
		local flip = false
		every(c, life - 0.1, 0.09, function()
			local n = #pieces
			if n < 2 then
				return
			end
			local i = math.random(1, n - 1)
			local a, b = pieces[i], pieces[i + 1]
			if a.step ~= attachStep or b.step ~= attachStep then
				return
			end
			local rr = ArtKit.root(c)
			local mid = (a.pos + b.pos) / 2
			local out = if rr then unit(mid - rr.Position, UP) else UP
			flip = not flip
			arch(a.pos, b.pos, out, rnd(0.45, 0.8), 0.3, if flip then RED_HOT else BLUE_HOT, 0.1)
		end)
		every(c, life - 0.1, 0.22, function()
			local n = #pieces
			if n == 0 then
				return
			end
			local j = pieces[math.random(1, n)]
			if j.step == attachStep then
				sparks(j.pos, randomDir() + UP * 0.4, 3, 12, 0.8, 0.6, 0.3)
			end
		end)
	end)

	-- the drop (3.30): the field collapses and the plates fall off, clanging and bouncing on the ground
	at(c, dropT, function()
		local r = ArtKit.root(c)
		local center = if r then r.Position else ArtKit.chest(c)
		for _, j in pieces do
			if j.step ~= flyStep and j.step ~= endStep then
				local out = unit(ArtKit.flat(j.pos - center), Vector3.zAxis)
				flyJunk(j, out * rnd(4, 9) + UP * rnd(3, 7), rnd(1.1, 1.5), model)
			end
		end
		for _, j in orbiters do
			if j.step ~= flyStep and j.step ~= endStep then
				flyJunk(
					j,
					unit(ArtKit.flat(j.pos - center), Vector3.zAxis) * rnd(8, 14) + UP * 4,
					0.8,
					model
				)
			end
		end
		if not ArtKit.seen(c, center) then
			return
		end
		local chest = ArtKit.chest(c)
		flash(c, chest, 2.6, 0.24, false)
		local g = ArtKit.ground(c, center)
		groundRing(g, 1, 9, 0.4, BLUE)
		sparks(chest, UP, ArtKit.n(c, 14, chest, 5), 16, 1.2, 0.8, 0.35)
		dust(c, g.pos + UP * 0.4, 3, dustOf(g), 1.1)
		ArtKit.punch(c, chest, "light")
	end)
end

-- ------------------------------------------------------------------ V: Magnetic Storm

type StormState = {
	omega: number, -- the vortex's turn rate now (radians a second at radius 9)
	squeeze: number, -- how far the orbits have tightened (1 = where they began)
	spinA: number, -- the vortex's angle so far (the rings and loops turn with it)
	kick: number, -- a pulse's jolt, dying away
	dip: number, -- the field's flinch on a pulse, dying away
	burst: boolean,
	foot: Vector3, -- the ground under the caster (rooted: it doesn't move)
	live: { Junk },
}

local function storm(c: Ctx)
	local spec = c.spec
	local hitT = spec.hitAt -- 1.00: the pull begins
	local times = ArtKit.pulses(spec) -- 1.0, 1.2, 1.4, 1.6, 1.8
	local burstT = times[#times] or hitT + 0.8 -- 1.80: the last pulse bursts out
	local R = if spec.radius > 0 then spec.radius else 20
	local model = c.model
	local fwd = ArtKit.basis(c)
	local back = -fwd -- toward the camera behind the caster: big pieces give way to it
	ArtKit.charge(c, { color = RAW_RED, seconds = burstT, strength = 1, bloom = true })
	local S: StormState = {
		omega = 0.9,
		squeeze = 1,
		spinA = 0,
		kick = 0,
		dip = 0,
		burst = false,
		foot = Vector3.zero,
		live = {},
	}
	local nails: { Junk } = {}
	local started = false
	-- (every join that draws round the caster finds the ground under them if the clock's join could not)
	local function footFrom(r: BasePart)
		if not started then
			local g0 = ArtKit.ground(c, r.Position)
			S.foot = if g0.hit then g0.pos else r.Position - UP * 3
			started = true
		end
	end

	at(c, 0, function()
		ArtKit.dim(c, DIM, burstT - 0.05, 0.6)
	end)

	-- the storm's clock: the vortex turns faster and faster and tightens; every pulse jolts it
	join(c, 0, burstT + 0.1, function(skip: number)
		local r = ArtKit.root(c)
		if not r then
			return
		end
		local g = ArtKit.ground(c, r.Position)
		S.foot = if g.hit then g.pos else r.Position - UP * 3
		started = true
		local lastE = 0 -- (S.foot is set: the other joins read it)
		run(c, burstT + 0.15 - skip, function(e: number)
			local dt = math.clamp(e - lastE, 0, 0.1)
			lastE = e
			local ct = e + skip
			local base: number
			local sq: number
			if ct < hitT then
				local k = smooth(ct / hitT)
				base = 0.9 + 1.7 * k
				sq = 1 - 0.15 * k
			else
				local k = math.clamp((ct - hitT) / math.max(burstT - hitT, 0.05), 0, 1)
				base = 2.6 + 3.6 * k ^ 1.3
				sq = 0.85 - 0.3 * k
			end
			S.kick *= 0.9
			S.dip *= 0.86
			S.omega = base + S.kick
			S.squeeze = sq
			S.spinA += S.omega * dt
		end)
	end)

	-- the ground magnetises out to the edge: the storm's rim in red, an inner ring in blue, filings combed into a
	-- spiral by the pull
	join(c, 0.02, burstT, function(skip: number)
		local r = ArtKit.root(c)
		if not r or not ArtKit.seen(c, r.Position) then
			return
		end
		local g = ArtKit.ground(c, r.Position)
		local life = burstT - 0.02 - skip
		groundRing(g, R + 2, R, 0.5, RED, { ease = "out", fadeAt = 0.95 })
		groundRing(
			g,
			R,
			R + 0.3,
			life,
			RED,
			{ t0 = 0.25, fadeAt = 0.94, ease = "linear", glow = 1.5, delay = 0.45 }
		)
		groundRing(
			g,
			R * 0.66,
			R * 0.66 + 0.2,
			life,
			BLUE,
			{ t0 = 0.35, fadeAt = 0.94, ease = "linear", glow = 1.4 }
		)
		filings(
			c,
			g,
			r.Position,
			2.5,
			R,
			14,
			5,
			life + 0.05,
			{ curl = 1.5, wave = 0.5, size = 1.3 }
		)
	end)

	-- the vortex: every loose piece of iron and rock in the radius is torn up and joins the orbit, faster and faster,
	-- tighter and tighter, in a funnel (higher pieces ride wider)
	join(c, 0.05, burstT - 0.15, function(skip: number)
		local r = ArtKit.root(c)
		if not r or not ArtKit.seen(c, r.Position) then
			return
		end
		footFrom(r)
		local g = ArtKit.ground(c, r.Position)
		local mat, col = stone(g)
		local total = ArtKit.n(c, 86, r.Position, 24)
		local made = 0
		local span = burstT - 0.15 - 0.05 - skip
		local want = 0
		local function spawnOne()
			made += 1
			local roll = math.random()
			local name: string, m: Enum.Material, colr: Color3, size: Vector3
			if roll < 0.36 then
				local s = rnd(0.5, 0.95)
				name, m, colr, size =
					"fx_shard",
					METAL,
					if math.random() < 0.5 then IRON else DARK,
					Vector3.new(s, s * rnd(1.2, 2), s)
			elseif roll < 0.56 then
				local s = rnd(0.7, 1.7)
				name, m, colr, size =
					ROCKS[math.random(1, 3)],
					mat,
					col,
					Vector3.new(s, s * rnd(0.7, 1), s * rnd(0.85, 1.15))
			elseif roll < 0.73 then
				name, m, colr, size =
					piece("ak_plate", "slab_a"),
					METAL,
					STEEL,
					Vector3.new(rnd(1.4, 2.4), rnd(1.2, 2), 0.4)
			elseif roll < 0.83 then
				local s = rnd(1.3, 2.2)
				name, m, colr, size =
					piece("ak_crust", "slab_b"), PLATE, STEEL, Vector3.new(s, 0.3, s)
			elseif roll < 0.95 then
				local s = rnd(0.6, 1.1)
				name, m, colr, size = "slab_a", METAL, DARK, Vector3.new(s, s * rnd(1.6, 2.2), s)
			else
				local s = rnd(1.9, 2.6)
				name, m, colr, size = "rock_c", mat, col, Vector3.new(s, s * 0.8, s)
			end
			local isNail = math.random() < 0.2
			if isNail then
				local len = rnd(2.6, 3.6)
				name, m, colr, size =
					piece("ak_spike", "shard"),
					METAL,
					IRON,
					Vector3.new(len * 0.18, len, len * 0.18)
			end
			local a0 = math.random() * math.pi * 2
			local r0 = rnd(6.5, R - 1)
			local from = S.foot + Vector3.new(math.cos(a0) * r0, -0.6, math.sin(a0) * r0)
			local j =
				spawnJunk(name, m, colr, size, CFrame.new(from) * randomRot(), made > total * 0.75)
			if not j then
				return
			end
			if made % 3 == 0 then
				dust(c, from + UP * 0.8, 1, dustOf(g), 1)
			end
			table.insert(S.live, j)
			local rT = rnd(4.5, 9.5)
			local yT = 0.8 + (rT - 4.5) * 0.9 + rnd(-0.5, 1.8)
			local wk = rnd(0.85, 1.2)
			local ph = math.random() * 6.28
			local rad, ang, y = r0, a0, -0.6
			local born = FX.now()
			j.step = function(jj: Junk, dt: number, now: number): boolean
				if S.burst then
					return now - born < 8 -- (the burst flings it; this only ends one it missed)
				end
				local age = now - born
				rad += (rT * S.squeeze - rad) * (1 - math.exp(-1.7 * dt))
				local gy = if age < 0.22
					then -0.6 + (yT * 0.6 + 0.6) * easeOut(age / 0.22)
					else yT * (0.75 + 0.25 * S.squeeze) + math.sin(now * 2.3 + ph) * 0.6
				y += (gy - y) * (1 - math.exp(-(if age < 0.22 then 30 else 3) * dt))
				local w = S.omega * wk * math.sqrt(9 / math.max(rad, 3))
				ang += w * dt
				local out = Vector3.new(math.cos(ang), 0, math.sin(ang))
				local face = math.max(0, out:Dot(back))
				jj.pos = S.foot + out * (rad * (1 - 0.42 * face * face)) + UP * y
				jj.vel = out:Cross(UP) * (w * rad)
				local sp = 0.35 + S.omega * 0.3
				jj.rot = jj.rot
					* CFrame.Angles(jj.spin.X * dt * sp, jj.spin.Y * dt * sp, jj.spin.Z * dt * sp)
				jj.h.part.CFrame = CFrame.new(jj.pos) * jj.rot
				return age < 8
			end
			j.embed = isNail
		end
		every(c, span, 0.016, function(e: number)
			-- (most of them by the hit, the rest through the pull; up to three a tick so it keeps up)
			want = math.floor(total * math.min(1, (e + skip) / 0.95 * 0.8 + 0.08))
			for _ = 1, 3 do
				if made >= want or made >= total then
					return
				end
				spawnOne()
			end
		end)
	end)

	-- the field round the caster: six huge loops from the north pole over the head round to the south pole under
	-- the feet, turning with the vortex, flinching on every pulse
	join(c, 0.1, burstT + 0.42 - 0.1, function(skip: number)
		local r = ArtKit.root(c)
		if not r or not ArtKit.seen(c, r.Position) then
			return
		end
		footFrom(r)
		local life = burstT + 0.42 - 0.1 - skip
		local t0 = 0.1 + skip
		local function L(e: number): number
			local ct = e + t0
			if ct < hitT then
				return 3.5 + 6.5 * smooth((ct - 0.1) / (hitT - 0.1))
			elseif ct < burstT then
				local k = (ct - hitT) / math.max(burstT - hitT, 0.05)
				return 10 * (1 - 0.14 * k) * (1 - 0.2 * S.dip)
			end
			local lb = 10 * 0.86
			return lb + (28 - lb) * easeOut((ct - burstT) / 0.2)
		end
		local function W(e: number): number
			local ct = e + t0
			if ct < hitT then
				return 0.3 + 0.08 * smooth(ct / hitT)
			elseif ct < burstT then
				return 0.4 + 0.16 * S.dip
			end
			return 0.6 - 0.35 * math.clamp((ct - burstT) / 0.35, 0, 1)
		end
		local C = S.foot + UP * 4.4
		local fadeAt = math.clamp((burstT - t0 + 0.06) / life, 0.5, 0.97)
		for k = 1, 6 do
			local ak = k / 6 * math.pi * 2
			local function side(_e: number): Vector3
				local a = ak + S.spinA * 0.32
				return Vector3.new(math.cos(a), 0, math.sin(a))
			end
			loop({
				center = const(C),
				-- every other loop the other way up, so the arches over the head run red, blue, red, blue
				axis = const(if k % 2 == 0 then -UP else UP),
				side = side,
				l = function(e: number): number
					-- a loop swinging round toward the camera gives way to it (it would pass the lens)
					local face = math.max(0, side(e):Dot(back))
					return L(e) * (1 - 0.5 * face * face)
				end,
				h = 2.2,
				width = W,
				life = life,
				fadeAt = fadeAt,
				hum = 0.05,
			})
		end
	end)

	-- red and blue field rings ride the funnel at four heights, spinning with it and pulsing tighter
	join(c, 0.15, burstT + 0.3 - 0.15, function(skip: number)
		local r = ArtKit.root(c)
		if not r or not ArtKit.seen(c, r.Position) then
			return
		end
		footFrom(r)
		local t0 = 0.15 + skip
		local life = burstT + 0.3 - t0
		local H = { 1.0, 3.3, 5.7, 8.0 }
		local RR = { 9.5, 8, 6.5, 5 }
		for k = 1, 4 do
			local hk, rk = H[k], RR[k]
			fieldRing({
				center = function(_e: number): Vector3
					return S.foot + UP * hk
				end,
				r = function(e: number): number
					local ct = e + t0
					local grow = easeOut((ct - 0.15 - k * 0.06) / 0.3)
					if ct >= burstT then
						return rk * 0.7 * (1 - easeOut((ct - burstT) / 0.08)) + 0.3
					end
					return math.max(0.5, rk * grow * (0.6 + 0.4 * S.squeeze) * (1 - 0.15 * S.dip))
				end,
				angle = function(_e: number): number
					return S.spinA * (1.15 + 0.08 * k) + k * 1.3
				end,
				spin = 1,
				width = function(e: number): number
					local ct = e + t0
					return if ct >= burstT
						then 0.6
						else 0.32 + 0.14 * S.dip + 0.08 * math.clamp((ct - hitT) / 0.8, 0, 1)
				end,
				life = life,
				color = if k % 2 == 0 then BLUE else RED,
				fadeAt = math.clamp((burstT - t0 + 0.08) / life, 0.5, 0.97),
			})
		end
	end)

	-- the air crackles: smooth arcs jump between the orbiting pieces and down to the ground; pieces grind and spark
	at(c, 0.3, function()
		local r = ArtKit.root(c)
		if not r or not ArtKit.seen(c, r.Position) then
			return
		end
		footFrom(r)
		local flip = false
		every(c, burstT - 0.3, 0.045, function()
			local n = #S.live
			if n < 3 or S.burst then
				return
			end
			local a = S.live[math.random(1, n)]
			flip = not flip
			local colr = if flip then RED_HOT else BLUE_HOT
			if math.random() < 0.7 then
				local b = S.live[math.random(1, n)]
				local d = (a.pos - b.pos).Magnitude
				if a ~= b and d < 8 and d > 1 then
					arch(
						a.pos,
						b.pos,
						unit(a.pos + b.pos - S.foot * 2, UP),
						d * 0.3 + 0.3,
						0.5,
						colr,
						0.12
					)
				end
			elseif a.pos.Y - S.foot.Y < 5 then
				local gp = Vector3.new(a.pos.X, S.foot.Y + 0.05, a.pos.Z) + randomDir() * 1.2
				gp = Vector3.new(gp.X, S.foot.Y + 0.05, gp.Z)
				arch(
					a.pos,
					gp,
					unit(ArtKit.flat(a.pos - S.foot), UP),
					rnd(0.6, 1.2),
					0.48,
					colr,
					0.12
				)
			end
		end)
		every(c, burstT - 0.3, 0.06, function()
			local n = #S.live
			if n == 0 or S.burst then
				return
			end
			local a = S.live[math.random(1, n)]
			sparks(a.pos, unit(a.vel, UP) + UP * 0.2, 3, 16, 0.6, 0.8, 0.3)
		end)
	end)

	-- pre-flashes: the coiled body throws sparks and the ground ring snaps in
	for _, k in { 0.66, 0.78, 0.88 } do
		at(c, hitT * k, function()
			local r = ArtKit.root(c)
			if not r or not ArtKit.seen(c, r.Position) then
				return
			end
			local chest = ArtKit.chest(c)
			sparks(chest, UP, ArtKit.n(c, 8, chest, 3), 22, 0.9, 0.8, 0.35)
			groundRing(
				ArtKit.ground(c, r.Position),
				8,
				1.5,
				0.16,
				RED_HOT,
				{ ease = "in", fadeAt = 0.8 }
			)
		end)
	end

	-- the pulses (1.0, 1.2, 1.4, 1.6): each pulls in; rings collapse over the ground and round the chest
	for i, tp in times do
		if i == #times then
			break
		end
		at(c, tp, function()
			local r = ArtKit.root(c)
			if not r then
				return
			end
			S.kick += 1.1
			S.dip = 1
			local chest = ArtKit.chest(c)
			ArtKit.punch(c, chest, if i == 1 then "heavy" else "skill", RAW_RED)
			if not ArtKit.seen(c, chest) then
				return
			end
			local g = ArtKit.ground(c, r.Position)
			local colr = if i % 2 == 1 then RED else BLUE
			groundRing(g, R + 1, 2.5, 0.24, colr, { ease = "in", fadeAt = 0.75, glow = 1.8 })
			faceRing(
				chest,
				12,
				1.5,
				0.22,
				if i % 2 == 1 then RED_HOT else BLUE_HOT,
				{ face = UP, ease = "in", fadeAt = 0.7 }
			)
			if i == 1 then
				flash(c, chest, 4, 0.3)
			end
			for _ = 1, ArtKit.n(c, 10, chest, 4) do
				local n = #S.live
				if n > 0 then
					local a = S.live[math.random(1, n)]
					sparks(a.pos, unit(S.foot + UP * 3 - a.pos, UP), 2, 20, 0.6, 0.8, 0.3)
				end
			end
		end)
	end

	-- the strain before the burst: a white-hot heart swells in the coiled body as everything crushes in
	at(c, burstT - 0.18, function()
		local chest = ArtKit.chest(c)
		if not ArtKit.seen(c, chest) then
			return
		end
		local ut = ArtKit.part(c, "UpperTorso")
		local cf = CFrame.identity
		FX.mesh("ball", {
			cf = if ut then cf else CFrame.new(chest),
			size = Vector3.one * 0.6,
			toSize = Vector3.one * 2.6,
			color = WHITE,
			toColor = SPARK_HOT,
			t = 0.05,
			toT = 0.4,
			life = 0.18,
			ease = "in",
			follow = ut,
		})
		FX.mesh("ball", {
			cf = if ut then cf else CFrame.new(chest),
			size = Vector3.one * 1.5,
			toSize = Vector3.one * 5,
			color = RED,
			t = 0.6,
			toT = 0.5,
			life = 0.18,
			ease = "in",
			follow = ut,
		})
	end)

	-- THE BURST (1.80): everything is flung outward in a ring of iron shrapnel; a shock dome blows out over the
	-- ground; the field lines lash out to the rim; the loops snap wide
	at(c, burstT, function()
		S.burst = true
		local r = ArtKit.root(c)
		local foot = S.foot
		if not started and r then
			local g0 = ArtKit.ground(c, r.Position)
			foot = if g0.hit then g0.pos else r.Position - UP * 3
		end
		-- the orbit lets go: every piece flies out the way it was going, and outward
		for _, j in S.live do
			if j.step ~= flyStep and j.step ~= endStep and j.h.part.Parent ~= nil then
				local out = unit(ArtKit.flat(j.pos - foot), Vector3.zAxis)
				local vel = out * rnd(52, 84) + UP * rnd(8, 22) + j.vel * 0.35
				if j.embed then
					j.align = true
					local into = nails
					j.onLand = function(jj: Junk)
						local d = jj.rot.UpVector
						FX.mesh("ball", {
							cf = CFrame.new(jj.pos + d * (jj.size.Y * 0.22)),
							size = Vector3.one * jj.size.Y * 0.55,
							toSize = Vector3.one * jj.size.Y * 0.25,
							color = SPARK_HOT,
							toColor = EMBER,
							t = 0.05,
							toT = 1,
							fadeAt = 0.3,
							life = 2.6,
						})
						table.insert(into, jj)
					end
					vel = out * rnd(46, 70) + UP * rnd(4, 12)
				end
				flyJunk(j, vel, if j.embed then rnd(2.8, 3.4) else rnd(1.8, 2.8), model)
			end
		end
		if not r then
			return
		end
		local chest = ArtKit.chest(c)
		ArtKit.punch(c, chest, "ultimate", RAW_RED)
		local g = ArtKit.ground(c, r.Position)
		if not ArtKit.seen(c, chest) then
			return
		end
		flash(c, chest, 9, 0.4)
		ArtKit.light(chest, RAW_RED, 60, 3, 0.6)
		-- the shock dome: tinted glass blowing out over the ground, its rim a ring racing over the sand
		if ArtKit.has("ak_dome") then
			FX.mesh("ak_dome", {
				cf = CFrame.new(foot),
				size = Vector3.new(4, 2, 4),
				toSize = Vector3.new(18, 8, 18),
				color = SHOCK,
				material = GLASS,
				t = 0.62,
				toT = 1,
				fadeAt = 0.15,
				life = 0.26,
				ease = "expo",
			})
		end
		groundRing(g, 2, R * 1.4, 0.6, WHITE, { glow = 1.8 })
		groundRing(g, 2, R * 1.75, 0.75, RED, { delay = 0.04, glow = 1.9 })
		groundRing(g, 2, R * 2.1, 0.9, BLUE, { delay = 0.09, glow = 1.8 })
		faceRing(chest, 2, 8.5, 0.36, RED_HOT, { toColor = RED })
		faceRing(chest, 2, 11.5, 0.45, BLUE_HOT, { toColor = BLUE, delay = 0.05 }) -- the field lines lash out along the ground to the rim
		for k = 1, 8 do
			local a = k / 8 * math.pi * 2 + rnd(-0.2, 0.2)
			local rim = foot
				+ Vector3.new(math.cos(a), 0, math.sin(a)) * (R * rnd(0.95, 1.1))
				+ UP * 0.3
			local bowUp = UP * rnd(3, 6)
			fieldLine({
				path = function(e: number, u: number): Vector3
					local s = easeOut(e / 0.14)
					local v = s * (1 - u) -- u = 0 at the tip (thin), 1 at the chest (full)
					return bezier(
						chest,
						chest:Lerp(rim, 0.33) + bowUp,
						chest:Lerp(rim, 0.7) + bowUp * 0.6,
						rim,
						v
					)
				end,
				width = function(e: number): number
					return 0.8 - 0.4 * math.clamp(e / 0.45, 0, 1)
				end,
				life = 0.45,
				color = if k % 2 == 0 then RED else BLUE,
				fadeAt = 0.5,
			})
		end
		-- iron shrapnel and the ground's rock thrown out all round
		for k = 1, 6 do
			local a = k / 6 * math.pi * 2
			local out = Vector3.new(math.cos(a), 0, math.sin(a))
			WaterFX.chunks({
				at = chest,
				dir = out + UP * 0.3,
				speed = 62,
				count = ArtKit.n(c, 5, chest, 2),
				size = 0.85,
				spread = 0.45,
				color = IRON,
				piece = "fx_shard",
				material = METAL,
				solid = true,
				rest = 2,
				ignore = model,
			})
			sparks(chest, out + UP * 0.25, ArtKit.n(c, 10, chest, 3), 70, 0.4, 1.4, 0.55)
		end
		local mat, col = stone(g)
		for k = 1, 3 do
			local a = k / 3 * math.pi * 2 + 0.5
			WaterFX.rocks({
				at = foot + UP * 0.6,
				dir = Vector3.new(math.cos(a), 0.6, math.sin(a)),
				speed = 40,
				count = ArtKit.n(c, 6, foot, 2),
				size = 1,
				spread = 0.6,
				color = col,
				material = mat,
				ignore = model,
			})
		end
		-- the ground: blasted dark at the heart, the filings flung into straight lines out from the caster
		FX.mesh("decal", {
			tex = "scorch",
			cf = FX.onGround(g, math.random() * 6),
			size = Vector3.new(R * 0.9, 0.05, R * 0.9),
			color = SCORCH,
			t = 0.15,
			toT = 1,
			fadeAt = 0.7,
			life = 5,
		})
		filings(c, g, foot, 3, R * 1.15, 16, 6, 4.4, { out = true, wave = 0.3, size = 1.35 })
		ArtKit.groundWave(c, g, R * 1.3, dustOf(g), 0.6, T.dustSoft, 0.8)
	end)

	-- the aftermath: the iron lies scattered, the nails stuck in the ground glow and cool, arcs keep jumping between
	-- them, the magnetised rim fades
	at(c, burstT + 0.25, function()
		nailArcs(c, nails, 2.8, 0.05, 10)
		local r = ArtKit.root(c)
		if not r or not ArtKit.seen(c, r.Position) then
			return
		end
		local g = ArtKit.ground(c, r.Position)
		groundRing(g, R, R + 3, 3.4, RED, { t0 = 0.45, fadeAt = 0.25, ease = "linear", glow = 1.4 })
		-- the ground stays magnetised: two pole rings turn slowly round the blast and fade
		poleRing(g.pos + UP * 0.25, 9, 11, 3.2, RED, 0.9, { width = 0.36, fadeAt = 0.55 })
		poleRing(
			g.pos + UP * 0.25,
			13,
			15.5,
			3.4,
			BLUE,
			-0.7,
			{ width = 0.36, fadeAt = 0.55, delay = 0.1 }
		)
		for k = 1, 6 do
			local a = k / 6 * math.pi * 2 + 0.3
			dust(c, g.pos + Vector3.new(math.cos(a) * 12, 0.6, math.sin(a) * 12), 1, dustOf(g), 1.8)
		end
	end)
end

-- ------------------------------------------------------------------ F: Polarity Leap

local function leap(c: Ctx)
	local spec = c.spec
	local hitT = spec.hitAt -- 0.30: the launch (the crouch uncoils into a wide T)
	local raw = spec.raw
	local jump = if type(raw) == "table" and type(raw.jumpStuds) == "number"
		then raw.jumpStuds
		else 36
	local glide = ArtKit.ride(spec)
	local grav = math.max(workspace.Gravity, 1)
	local apex = math.sqrt(2 * grav * jump) / grav
	local rideLife = apex + glide + 0.15
	local model = c.model
	ArtKit.charge(c, { color = RAW_RED, seconds = hitT, strength = 0.45 })
	local disc: Junk? = nil

	-- the launch pad: an iron disc pushes up out of the ground under the feet, its rim glowing red; rings close round
	-- the legs like a coil charging; filings bristle round the pad; arcs snap between the feet and the rim
	at(c, 0, function()
		local r = ArtKit.root(c)
		if not r or not ArtKit.seen(c, r.Position) then
			return
		end
		local g = ArtKit.ground(c, r.Position)
		local base = g.pos
		local d = spawnJunk(
			"cylinder",
			PLATE,
			STEEL,
			Vector3.new(0.55, 5.4, 5.4),
			ArtKit.alongX(base - UP * 0.5, UP)
		)
		if d then
			disc = d
			local up = ArtKit.alongX(base + UP * 0.2, UP)
			seekJunk(d, function(): CFrame
				return up
			end, 0.1, Vector3.zero, nil)
		end
		local life = math.max(0.08, hitT + 0.02)
		FX.mesh(piece("ak_torus", "ring"), {
			cf = CFrame.new(base + UP * 0.45),
			size = Vector3.new(5.7, 0.4, 5.7),
			color = RED,
			t = 0.05,
			toT = 1,
			fadeAt = 0.9,
			life = life,
		})
		for k = 1, 3 do
			poleRing(
				base + UP * (0.5 + k * 0.65),
				4.2 - k * 0.4,
				1.7,
				life,
				if k % 2 == 0 then BLUE else RED,
				if k % 2 == 0 then -8 else 8,
				{ ease = "in", width = 0.3 }
			)
		end
		filings(c, g, base, 2.9, 6.5, 12, 3, hitT + 1.4, { wave = 0.1 })
		local flip = false
		every(c, life, 0.05, function()
			local rr = ArtKit.root(c)
			if not rr then
				return
			end
			flip = not flip
			local foot = ArtKit.hand(c, if flip then "LeftFoot" else "RightFoot")
			local a = math.random() * math.pi * 2
			local rim = base + Vector3.new(math.cos(a) * 2.7, 0.5, math.sin(a) * 2.7)
			arch(
				foot,
				rim,
				unit(ArtKit.flat(rim - rr.Position), UP) + UP,
				rnd(0.6, 1),
				0.32,
				if flip then RED_HOT else BLUE_HOT,
				0.07
			)
			sparks(rim, UP + randomDir() * 0.4, 1, 10, 0.7, 0.6, 0.25)
		end)
	end)

	-- the launch (0.30): the pad repels; the disc is slammed into the ground and the caster fired up through a
	-- column of field rings
	at(c, hitT, function()
		local r = ArtKit.root(c)
		if not r then
			local d0 = disc
			if d0 then
				endJunk(d0)
			end
			return
		end
		local g = ArtKit.ground(c, r.Position)
		local base = g.pos
		local dj = disc
		if dj then
			local from = CFrame.new(dj.pos) * dj.rot
			local born = FX.now()
			dj.step = function(jj: Junk, _dt: number, now: number): boolean
				local k = (now - born) / 0.35
				jj.h.part.CFrame = from - UP * (1.1 * easeOut(k * 1.6))
				return k < 1
			end
		end
		ArtKit.punch(c, base, "skill", RAW_RED)
		if not ArtKit.seen(c, base) then
			return
		end
		flash(c, base + UP * 1, 2.6, 0.26)
		groundRing(g, 1, 12, 0.45, RED)
		groundRing(g, 1, 15, 0.55, BLUE, { delay = 0.05 })
		flower(4, const(base + UP * 1), const(UP), function(e: number): number
			return 1.5 + 4.5 * easeOut(e / 0.15)
		end, function(e: number): number
			return 0.6 - 0.3 * math.clamp(e / 0.45, 0, 1)
		end, 0.45, { h = 0.5, spin = 2, fadeAt = 0.4 })
		-- the repulsion beam: rings fired straight up off the pad one after another
		for k = 0, 5 do
			local top = 14 + k * 2.4
			fieldRing({
				center = function(e: number): Vector3
					return base + UP * (0.6 + top * easeOut(e / 0.42))
				end,
				r = function(e: number): number
					return 2.3 + 1.5 * math.clamp(e / 0.42, 0, 1)
				end,
				spin = if k % 2 == 0 then 9 else -9,
				width = const(0.42),
				life = 0.44,
				color = if k % 2 == 0 then RED else BLUE,
				fadeAt = 0.55,
				delay = k * 0.035,
			})
		end
		local mat, col = stone(g)
		for k = 1, 4 do
			local a = k / 4 * math.pi * 2 + 0.4
			local out = Vector3.new(math.cos(a), 0, math.sin(a))
			WaterFX.chunks({
				at = base + UP * 0.4,
				dir = out + UP * 0.35,
				speed = 30,
				count = ArtKit.n(c, 4, base, 2),
				size = 0.55,
				spread = 0.5,
				color = DARK,
				piece = "fx_shard",
				material = METAL,
				solid = true,
				rest = 1.2,
				ignore = model,
			})
			sparks(base + UP * 0.3, out + UP * 0.2, ArtKit.n(c, 6, base, 2), 34, 0.4, 0.9, 0.35)
			dust(c, base + out * 3 + UP * 0.4, 1, dustOf(g), 1.2)
		end
		WaterFX.rocks({
			at = base + UP * 0.4,
			dir = UP,
			speed = 24,
			count = ArtKit.n(c, 8, base, 3),
			size = 0.6,
			spread = 0.9,
			color = col,
			material = mat,
			ignore = model,
		})
		-- the coilgun: rings left hanging under the rising caster, red and blue in turn
		local n = 0
		every(c, 0.27, 0.03, function()
			local rr = ArtKit.root(c)
			if not rr then
				return
			end
			n += 1
			torus({
				at = rr.Position - UP * 2.8,
				r0 = 1.6,
				r1 = 3.4,
				life = 0.45,
				color = if n % 2 == 0 then BLUE_HOT else RED_HOT,
				toColor = if n % 2 == 0 then BLUE else RED,
				h = 0.42,
				fadeAt = 0.3,
			})
		end)
		-- two field lines twist round the launch column from the pad up to the feet
		for k = 0, 1 do
			fieldLine({
				path = function(e: number, u: number): Vector3
					local rr = ArtKit.root(c)
					local feet = if rr then rr.Position - UP * 2.6 else base + UP * 3
					local p = base:Lerp(feet, u)
					local a = u * math.pi * 5 + e * 14 + k * math.pi
					local rad = 1.3 * (1 - 0.5 * u)
					return p + Vector3.new(math.cos(a) * rad, 0, math.sin(a) * rad)
				end,
				width = const(0.4),
				life = 0.5,
				color = if k == 0 then RED else BLUE,
				fadeAt = 0.45,
			})
		end
	end)

	-- the glide: a maglev pad of two field rings under the feet, a field line holding it off the ground below (rings
	-- pulse on the ground where it pushes), sparks dripping off it; the landing clangs
	join(c, hitT, rideLife - 0.2, function(skip: number)
		local r = ArtKit.root(c)
		if not r or not ArtKit.seen(c, r.Position) then
			return
		end
		local landed = false
		local function feet(): Vector3
			local rr = FX.rootOf(model)
			return if rr then rr.Position - UP * 2.9 else r.Position - UP * 2.9
		end
		local life = rideLife - skip
		for k = 0, 1 do
			fieldRing({
				center = function(_e: number): Vector3
					return feet() - UP * (k * 0.45)
				end,
				r = function(e: number): number
					return (if k == 0 then 2.4 else 1.7) * easeOut(e / 0.15)
						+ 0.1 * math.sin(e * 9 + k)
				end,
				spin = if k == 0 then 6 else -7,
				width = const(0.38),
				life = life,
				color = if k == 0 then RED else BLUE,
				fadeAt = 0.9,
				update = function(_e: number): boolean?
					return if landed then false else nil
				end,
			})
		end
		local ground: Vector3? = nil
		local side = Vector3.xAxis
		fieldLine({
			update = function(e: number): boolean?
				if landed then
					return false
				end
				local rr = FX.rootOf(model)
				if rr then
					local gg = FX.ground(rr.Position, model, 45)
					ground = if gg.hit then gg.pos else nil
				end
				side = Vector3.new(math.cos(e * 2.2), 0, math.sin(e * 2.2))
				return nil
			end,
			path = function(_e: number, u: number): Vector3
				local B = feet()
				local A = ground
				if not A then
					return B
				end
				local hgt = math.max(1, B.Y - A.Y)
				return bezier(
					A,
					A + UP * (hgt * 0.35) + side * 2,
					B - UP * (hgt * 0.35) + side * 1.2,
					B,
					u
				)
			end,
			width = const(0.36),
			life = life,
			color = RED,
			toColor = BLUE,
			fadeAt = 0.92,
		})
		local flip = false
		every(c, life - 0.1, 0.22, function()
			local gp = ground
			if landed or not gp then
				return
			end
			flip = not flip
			local gg = FX.ground(gp + UP, model, 4)
			if gg.hit then
				groundRing(gg, 0.8, 4.2, 0.36, if flip then RED else BLUE, { glow = 1.4 })
			end
		end)
		every(c, life - 0.1, 0.08, function()
			if not landed then
				sparks(feet() + randomDir() * 1.2, -UP, 1, 8, 0.4, 0.6, 0.45)
			end
		end)
		every(c, life - 0.1, 0.2, function()
			if not landed then
				torus({
					at = feet(),
					r0 = 1.6,
					r1 = 2.8,
					life = 0.4,
					color = if flip then RED else BLUE,
					h = 0.3,
					t0 = 0.3,
				})
			end
		end)
		run(c, life + 0.05, function(e: number)
			if landed then
				return
			end
			local rr = FX.rootOf(model)
			if not rr then
				return
			end
			local done = false
			if e + skip > apex + 0.25 and not rr.Anchored then
				local gg = FX.ground(rr.Position, model, 6)
				done = gg.hit
					and rr.AssemblyLinearVelocity.Y > -4
					and (rr.Position - gg.pos).Magnitude < 3.8
			end
			if not done then
				return
			end
			landed = true
			local gg = FX.ground(rr.Position, model, 8)
			if not gg.hit or not ArtKit.seen(c, gg.pos) then
				return
			end
			groundRing(gg, 1, 7, 0.4, RED)
			groundRing(gg, 1, 9, 0.5, BLUE, { delay = 0.04 })
			sparks(gg.pos + UP * 0.3, UP, ArtKit.n(c, 12, gg.pos, 4), 22, 1.1, 0.8, 0.35)
			WaterFX.chunks({
				at = gg.pos + UP * 0.3,
				dir = UP,
				speed = 18,
				count = ArtKit.n(c, 6, gg.pos, 2),
				size = 0.45,
				spread = 0.9,
				color = DARK,
				piece = "fx_shard",
				material = METAL,
				solid = true,
				rest = 0.9,
				ignore = model,
			})
			dust(c, gg.pos + UP * 0.4, 2, dustOf(gg), 1)
			ArtKit.punch(c, gg.pos, "light")
		end)
	end)
end

-- ------------------------------------------------------------------ the M1 chain (Earth_M1_1..4)

-- Each fist is a pole: the left blue (south), the right red (north). A field line trails the fist along its whole
-- swing; on contact the field blossoms round the line of the blow and iron bursts off it.
type M1Def = { hands: { string }, size: number, ground: boolean, finisher: boolean, down: number }
local M1: { M1Def } = {
	{ hands = { "LeftHand" }, size = 1, ground = false, finisher = false, down = 0 }, -- left jab
	{ hands = { "RightHand" }, size = 1.05, ground = false, finisher = false, down = 0 }, -- right cross
	{ hands = { "RightHand" }, size = 1.15, ground = true, finisher = false, down = 0.6 }, -- right hammer
	{ hands = { "LeftHand", "RightHand" }, size = 1.5, ground = true, finisher = true, down = 0.1 }, -- palms and stamp
}

-- A field line drawn along `hp`'s path: its full head on the fist, its thin tail `keep` seconds behind; once the
-- swing is over (dur) the head stops and the tail catches it up.
local function handTrail(hp: BasePart, dur: number, w: number, color: Color3, toColor: Color3)
	local keep = 0.18
	type Sample = { t: number, p: Vector3 }
	local hist: { Sample } = {}
	local t0 = FX.now()
	local function sample(tt: number): Vector3
		local n = #hist
		if n == 0 then
			return hp.Position
		end
		if tt <= hist[1].t then
			return hist[1].p
		end
		if tt >= hist[n].t then
			return hist[n].p
		end
		for i = n - 1, 1, -1 do
			local a = hist[i]
			if a.t <= tt then
				local b = hist[i + 1]
				return a.p:Lerp(b.p, (tt - a.t) / math.max(b.t - a.t, 1e-4))
			end
		end
		return hist[1].p
	end
	fieldLine({
		update = function(e: number): boolean?
			local now = FX.now()
			if e <= dur and hp.Parent ~= nil then
				table.insert(hist, { t = now, p = hp.Position })
			end
			while #hist > 2 and hist[2].t < now - keep - 0.05 do
				table.remove(hist, 1)
			end
			return nil
		end,
		path = function(_e: number, u: number): Vector3
			local now = FX.now()
			local headT = math.min(now, t0 + dur)
			local tailT = math.min(now - keep, headT)
			return sample(tailT + (headT - tailT) * u)
		end,
		width = function(e: number): number
			return w * math.clamp(e / 0.05, 0.3, 1)
		end,
		life = dur + keep,
		color = color,
		toColor = toColor,
		fadeAt = 0.8,
	})
end

local function m1(c: Ctx)
	local spec = c.spec
	local idx = math.clamp(spec.index, 1, 4)
	local def = M1[idx]
	local hitT = spec.hitAt
	local model = c.model
	local fwd, right = ArtKit.basis(c)
	-- the fist magnetises: its pole glows in it and a field line trails it through the swing
	for _, hn in def.hands do
		local red = hn == "RightHand"
		at(c, 0.02, function()
			local hp = ArtKit.part(c, hn)
			if not hp or not ArtKit.seen(c, hp.Position) then
				return
			end
			local life = math.max(0.05, hitT + 0.08)
			FX.mesh("ball", {
				cf = CFrame.identity,
				size = Vector3.one * 0.5,
				toSize = Vector3.one * 1.25,
				color = if red then RED_HOT else BLUE_HOT,
				toColor = if red then RED else BLUE,
				t = 0.12,
				toT = 1,
				fadeAt = 0.8,
				life = life,
				follow = hp,
				ease = "out",
			})
			FX.mesh("ball", {
				cf = CFrame.identity,
				size = Vector3.one * 1.2,
				toSize = Vector3.one * 2 * def.size,
				color = if red then RED else BLUE,
				t = 0.74,
				toT = 1,
				fadeAt = 0.75,
				life = life,
				follow = hp,
				ease = "out",
			})
			-- an iron knuckle: three small plates clamp round the fist for the swing (flung off with the contact)
			for k = 0, 2 do
				local a = k / 3 * math.pi * 2 + 0.5
				local rad = Vector3.new(math.cos(a), 0, math.sin(a))
				local p = rad * 0.45 - UP * 0.25
				FX.mesh(piece("ak_plate", "slab_a"), {
					cf = CFrame.lookAt(p + rad * 0.6, p + rad * 1.6, UP),
					toCF = CFrame.lookAt(p, p + rad, UP),
					size = Vector3.new(0.75, 0.7, 0.22) * def.size,
					color = if k == 1 then STEEL else IRON,
					material = if k == 1 then PLATE else METAL,
					t = 0,
					toT = 1,
					fadeAt = 0.92,
					life = life,
					follow = hp,
					ease = "in",
				})
			end
			handTrail(
				hp,
				math.max(0.05, hitT + 0.03 - 0.02),
				1.0 * def.size,
				if red then RED_HOT else BLUE_HOT,
				if red then RED else BLUE
			)
		end)
	end
	-- contact: the field blossoms round the line of the blow, iron and sparks burst off it
	at(c, hitT, function()
		local r = ArtKit.root(c)
		if not r then
			return
		end
		local P = Vector3.zero
		for _, hn in def.hands do
			P += ArtKit.hand(c, hn)
		end
		P /= #def.hands
		local sideK = if idx == 1 then -0.25 elseif idx == 2 then 0.25 else 0
		local dir = unit(fwd + right * sideK - UP * def.down, fwd)
		local red = def.hands[1] == "RightHand"
		local hot = if def.finisher then WHITE else if red then RED_HOT else BLUE_HOT
		local col = if def.finisher then RED else if red then RED else BLUE
		ArtKit.punch(
			c,
			P,
			if def.finisher then "skill" else "light",
			if red then RAW_RED else RAW_BLUE
		)
		if not ArtKit.seen(c, P) then
			return
		end
		local s = def.size
		local C = P + dir * 2.4 + right * (sideK * 10)
		flash(c, C, 2.6 * s, 0.24, def.finisher)
		faceRing(C + dir * 0.6, 0.5, 3.6 * s, 0.26, hot, { toColor = col })
		if def.finisher then
			faceRing(C + dir * 0.6, 0.5, 5.2 * s, 0.34, BLUE_HOT, { toColor = BLUE, delay = 0.04 })
		end
		flower(if def.finisher then 4 else 2, const(C), const(dir), function(e: number): number
			return 0.8 + 2.8 * s * easeOut(e / 0.12)
		end, function(e: number): number
			return (0.34 - 0.16 * math.clamp(e / 0.32, 0, 1)) * s
		end, 0.32, { h = 0.3, spin = 2, fadeAt = 0.5, minor = not def.finisher })
		WaterFX.chunks({
			at = C,
			dir = dir + UP * 0.2,
			speed = 30,
			count = ArtKit.n(c, if def.finisher then 10 else 5, C, 2),
			size = 0.55 * s,
			spread = 0.55,
			color = IRON,
			piece = "fx_shard",
			material = METAL,
			solid = true,
			rest = 0.8,
			ignore = model,
		})
		sparks(
			C,
			dir + UP * 0.35,
			ArtKit.n(c, if def.finisher then 18 else 10, C, 4),
			30,
			0.75,
			0.85,
			0.35
		)
		if def.ground then
			local g = ArtKit.ground(c, C + dir * 1.5 + UP * 2)
			if g.hit then
				groundRing(g, 1, if def.finisher then 9 else 6.5, 0.4, col)
				if def.finisher then
					groundRing(g, 1, 11, 0.5, BLUE, { delay = 0.04 })
					dust(c, g.pos + UP * 0.4, 2, dustOf(g), 1.1)
					for _ = 1, ArtKit.n(c, 3, g.pos, 2) do
						nail(
							c,
							C + dir,
							unit(dir + randomDir() * 0.25 - UP * 0.35, dir) * rnd(55, 70),
							rnd(2, 2.6),
							rnd(1, 1.3),
							nil
						)
					end
				end
				filings(
					c,
					g,
					g.pos,
					1,
					if def.finisher then 6 else 4,
					if def.finisher then 8 else 6,
					if def.finisher then 3 else 2,
					1.6
				)
				local mat, colr = stone(g)
				WaterFX.rocks({
					at = g.pos + UP * 0.4,
					dir = UP + dir * 0.3,
					speed = 18,
					count = ArtKit.n(c, if def.finisher then 6 else 4, g.pos, 2),
					size = 0.45,
					spread = 0.8,
					color = colr,
					material = mat,
					ignore = model,
					minor = true,
				})
			end
		end
	end)
end

-- ------------------------------------------------------------------ hits on the victim

-- The body hit is magnetised: white-hot at the strike between the poles, sparks, red and blue rings spinning round
-- it, filings snapping onto it and dropping off, and on heavy hits field loops wrapping it head to foot.
type HitLook = {
	flash: number,
	chips: number,
	sparks: number,
	rings: number,
	loops: number,
	hold: number,
}
local HIT: { [string]: HitLook } = {
	light = { flash = 2.2, chips = 3, sparks = 8, rings = 1, loops = 0, hold = 0.45 },
	heavy = { flash = 3.4, chips = 6, sparks = 14, rings = 2, loops = 2, hold = 0.8 },
	finisher = { flash = 3.8, chips = 7, sparks = 16, rings = 2, loops = 2, hold = 0.9 },
	ultimate = { flash = 5.2, chips = 10, sparks = 22, rings = 3, loops = 3, hold = 1.2 },
}
local PAL: ArtKit.Palette = { core = RED_HOT, mid = RED, edge = BLUE }
local lastHit: { [Model]: number } = setmetatable({}, { __mode = "k" }) :: any

local function hit(victim: Model, spec: Spec?, at0: Vector3, mine: boolean, tier: string)
	local h = HIT[tier] or HIT.heavy
	local root = FX.rootOf(victim)
	local pos = if root then root.Position else at0
	local c: Ctx = {
		model = victim,
		spec = (spec or {}) :: any,
		dir = Vector3.new(0, 0, -1),
		point = pos,
		late = 0,
		mine = mine,
		pal = PAL,
	}
	if not ArtKit.seen(c, pos) then
		return
	end
	local prev = FX.others
	FX.others = not mine
	local function burstOn()
		local now = FX.now()
		local last = lastHit[victim]
		local again = last ~= nil and now - last < 0.3
		lastHit[victim] = now
		-- a body hit again while it still rings (the storm's pulses, the fist's two strikes) only gets the flash and
		-- sparks: a full burst per hit per body stacked hundreds of parts on a crowd
		flash(c, at0, if again then h.flash * 0.6 else h.flash, 0.24, not again and tier ~= "light")
		sparks(
			at0,
			toCam(at0, UP) + UP * 0.3,
			ArtKit.n(c, if again then 4 else h.sparks, at0, 2),
			26,
			0.9,
			0.9,
			0.35
		)
		if again then
			return
		end
		for k = 1, h.rings do
			torus({
				at = pos + UP * (1 - k * 0.7),
				r0 = 1.3,
				r1 = 3.2,
				life = 0.5,
				color = if k % 2 == 1 then RED else BLUE,
				h = 0.32,
				spin = if k % 2 == 1 then 7 else -7,
				ease = "out",
			})
		end
		local torso = ArtKit.part(c, "UpperTorso") or root
		if torso then
			local body: BasePart = torso
			local holdFor = h.hold
			for _ = 1, ArtKit.n(c, h.chips, pos, 2) do
				local s = rnd(0.4, 0.7)
				local dir = randomDir()
				local j = spawnJunk(
					"fx_shard",
					METAL,
					DARK,
					Vector3.new(s, s * 1.7, s),
					CFrame.new(pos + dir * 3) * randomRot(),
					true
				)
				if j then
					local off = CFrame.new(dir * rnd(0.55, 0.95)) * randomRot()
					seekJunk(
						j,
						function(): CFrame
							return body.CFrame * off
						end,
						rnd(0.07, 0.12),
						UP * 0.5,
						function(jj: Junk)
							attachJunk(jj, body, off)
							later(holdFor, function()
								if jj.step == attachStep then
									flyJunk(jj, randomDir() * 5 + UP * 3, 0.6, victim)
								end
							end)
						end
					)
				end
			end
		end
		if h.loops > 0 then
			flower(
				h.loops,
				function(_e: number): Vector3
					local rr = FX.rootOf(victim)
					return (if rr then rr.Position else pos) - UP * 0.3
				end,
				const(UP),
				function(e: number): number
					return 1.6 + 2.2 * easeOut(e / 0.14)
				end,
				const(0.36),
				if tier == "ultimate" then 0.8 else 0.55,
				{ h = 2.3, spin = 3, fadeAt = 0.6, minor = true }
			)
		end
		if tier == "ultimate" then
			local g = FX.ground(pos, victim)
			if g.hit then
				groundRing(g, 1, 6, 0.45, RED)
				filings(c, g, g.pos, 1.5, 5, 8, 2, 1.8)
			end
		end
	end
	local ok, err = pcall(burstOn :: any)
	FX.others = prev
	if not ok then
		oops(err)
	end
end

-- ------------------------------------------------------------------ the module

local MOVES: { [string]: (Ctx) -> () } = {
	lodestone_fist = fist,
	magnet_pull = pull,
	iron_shell = shell,
	magnetic_storm = storm,
	polarity_leap = leap,
}

local function cast(c: Ctx)
	local fn = MOVES[c.spec.id]
	if not fn then
		return
	end
	local ok, err = pcall(fn :: any, c)
	if not ok then
		oops(`{c.spec.id}: {err}`)
	end
end

local function m1Safe(c: Ctx)
	local ok, err = pcall(m1 :: any, c)
	if not ok then
		oops(`m1: {err}`)
	end
end

local Lodestone: ArtsRegistry.ArtModule = {
	cast = cast,
	m1 = m1Safe,
	hit = hit,
}

return Lodestone
