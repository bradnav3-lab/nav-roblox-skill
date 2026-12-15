--!strict
-- Meteor: the mythical earth Art (the Arts overhaul, 2026-11-08; docs/ARTS_OVERHAUL.md, design in docs/arts/meteor.md).
-- The only Art whose power comes from above the world. The sky takes part: it dims toward a violet night, stars come
-- out, a rift tears open in it, and space rock comes through on fire: white-hot leading faces, long straight tails
-- cooling from gold through orange to an ionised violet, smoke lines left hanging in the sky, craters that glow and
-- cool where it lands. Its other half is gravity: rocks that orbit, inward spirals, a black hole with an accretion
-- disc and light bent round it.
--   Z Comet Fist    the fist becomes a meteor and is thrown down the line: a plasma lance, bow-shock rings across the
--                   line, a blast, a crater and a glowing furrow
--   X Meteor Rain   a rift opens over the aim; six meteors (and a dozen small ones) fall out of it onto the pulses
--   C Gravity Well  a black hole over the aim: horizon, photon ring, an accretion disc of rocks it drags in, jets, a
--                   lens; it eats what it pulls in and bursts
--   V Starfall      night falls, stars come out, a giant meteor comes through a far rift and down a long slope (in
--                   frame the whole way) into a crater, then a mushroom cloud
--   F Orbit Rock    rides a burning meteor with rocks in orbit round it
--   M1 / hit        meteor fists with 3D plasma trails; the plasma catching on whoever is hit
-- Everything runs on effect time (ArtKit.cue / tickAs), drawn as the caster's; far-off work is skipped; every ticker
-- and cue is guarded (an error stops that piece, never the effect loop or anyone's casting).

local ArtKit = require(script.Parent.Parent.ArtKit)
local ArtsRegistry = require(script.Parent.Parent.ArtsRegistry)
local FX = require(script.Parent.Parent.FX)
local VolumeFX = require(script.Parent.Parent.VolumeFX)
local WaterFX = require(script.Parent.Parent.WaterFX)

type Ctx = ArtKit.Ctx
type Spec = ArtKit.Spec
type Handle = FX.Handle
type Ground = FX.Ground

-- ------------------------------------------------------------------ the look (docs/arts/meteor.md section 1)

-- Neon (and VolumeFX's Neon puffs) is pushed through a steep curve on the way to the screen: measured from a swatch
-- in the review (art/vfx/out/review/meteor_swatch_game.png, 2026-11-08), an input channel under about 45 renders
-- 0, 90 renders 100, 120 renders 212 and 160 and up 255, so the hex palette set straight drew every violet magenta
-- and every orange yellow. The Neon colours below are that curve inverted: each renders as its hex
-- (docs/arts/meteor.md). RAW_* are the hex values themselves, for what isn't Neon (Highlights, lights, screen tints).
local WHITE = Color3.new(1, 1, 1)
local BLACK = Color3.new(0, 0, 0)
local VOID = Color3.fromRGB(40, 20, 50) -- inside a rift (renders black)
local NIGHT = Color3.fromRGB(67, 55, 87) -- shadowed violet (renders #2A0F5C)
local VIOLET = Color3.fromRGB(92, 72, 175) -- the Art's electric violet (renders #7A35FF)
local LILAC = Color3.fromRGB(117, 106, 175) -- stardust, hot rims, jets (renders #C7A4FF)
local STAR = Color3.fromRGB(175, 151, 121) -- white-hot plasma (renders #FFF4D6)
local GOLD = Color3.fromRGB(175, 117, 86) -- hot plasma (renders #FFC85A)
local ORANGE = Color3.fromRGB(175, 91, 61) -- burning plasma (renders #FF6F1E)
local EMBER = Color3.fromRGB(117, 73, 59) -- cooling (renders #C8361A)
local RAW_GOLD = Color3.fromHex("#FFC85A")
local RAW_ORANGE = Color3.fromHex("#FF6F1E")
local RAW_VIOLET = Color3.fromHex("#7A35FF")
local RAW_LILAC = Color3.fromHex("#C7A4FF")
-- solids and soft smoke (lit normally)
local ROCK = Color3.fromHex("#2E2538") -- space rock (Basalt)
local ASH = Color3.fromHex("#4A4152") -- smoke
local SCORCH = Color3.fromHex("#19121C") -- blasted ground
local SMOKE_HOT = Color3.fromHex("#7A3A22") -- smoke lit from below by the fire
local SMOKE_DEEP = Color3.fromHex("#2A1F3A") -- smoke's violet shadow
local DIM = Color3.fromHex("#9C7CFF") -- the world's tint under Starfall (a ColorCorrection tint, not Neon)

local PAL: ArtKit.Palette = { core = STAR, mid = ORANGE, edge = EMBER }

local UP = Vector3.yAxis
local BASALT = Enum.Material.Basalt
local ROCKS = { "rock_a", "rock_b", "rock_c" }

-- Soft smoke is the one soft thing here: smoke lines hanging in the sky, crater smoke, the mushroom cap.
local SMOKE_RAMP = ColorSequence.new({
	ColorSequenceKeypoint.new(0, SMOKE_HOT),
	ColorSequenceKeypoint.new(0.3, ASH),
	ColorSequenceKeypoint.new(1, SMOKE_DEEP),
})

local ONESHOT = Enum.ParticleFlipbookMode.OneShot

local SMOKE: FX.Template = {
	texture = FX.tex("smoke"),
	flip = { grid = 4, mode = ONESHOT },
	life = NumberRange.new(1.3, 1.9),
	speed = NumberRange.new(1.5, 4),
	size = FX.curve({ 0, 2.2 }, { 1, 6.5 }),
	transparency = FX.curve({ 0, 0.4 }, { 0.5, 0.55 }, { 1, 1 }),
	spread = Vector2.new(35, 35),
	accel = Vector3.new(0, 4, 0),
	drag = 1.2,
	rotation = NumberRange.new(0, 360),
	rotSpeed = NumberRange.new(-25, 25),
	light = 0,
	zOffset = -1.5,
}

-- the line of smoke a meteor leaves hanging in the sky
local CONTRAIL: FX.Template = {
	texture = FX.tex("smoke"),
	flip = { grid = 4, mode = ONESHOT },
	life = NumberRange.new(1.6, 2.3),
	speed = NumberRange.new(0.3, 1.2),
	size = FX.curve({ 0, 2 }, { 0.3, 3.6 }, { 1, 5.2 }),
	transparency = FX.curve({ 0, 0.3 }, { 0.5, 0.5 }, { 1, 1 }),
	accel = Vector3.new(0, 0.6, 0),
	drag = 1,
	rotation = NumberRange.new(0, 360),
	rotSpeed = NumberRange.new(-12, 12),
	light = 0,
	zOffset = -1,
}

-- Starfall's smoke line, which stays across the sky well after the impact
local CONTRAIL_LONG: FX.Template = {
	texture = FX.tex("smoke"),
	flip = { grid = 4, mode = ONESHOT },
	life = NumberRange.new(3.4, 4.4),
	speed = NumberRange.new(0.3, 1.2),
	size = FX.curve({ 0, 2 }, { 0.3, 3.8 }, { 1, 6 }),
	transparency = FX.curve({ 0, 0.25 }, { 0.6, 0.5 }, { 1, 1 }),
	accel = Vector3.new(0, 0.4, 0),
	drag = 1,
	rotation = NumberRange.new(0, 360),
	rotSpeed = NumberRange.new(-8, 8),
	light = 0,
	zOffset = -1,
}

-- the mushroom cloud's cap: big slow billows
local CAP: FX.Template = {
	texture = FX.tex("smoke"),
	flip = { grid = 4, mode = ONESHOT },
	life = NumberRange.new(4.2, 5.4),
	speed = NumberRange.new(1, 3),
	size = FX.curve({ 0, 5 }, { 1, 12 }),
	transparency = FX.curve({ 0, 0.5 }, { 0.15, 0.25 }, { 0.7, 0.45 }, { 1, 1 }),
	accel = Vector3.new(0, 2.2, 0),
	drag = 0.6,
	rotation = NumberRange.new(0, 360),
	rotSpeed = NumberRange.new(-8, 8),
	light = 0,
	zOffset = -2,
}

-- dust dragged inward along the ground (the well)
local DUST_IN: FX.Template = {
	texture = FX.tex("dust"),
	flip = { grid = 4, mode = ONESHOT },
	life = NumberRange.new(0.7, 1.0),
	speed = NumberRange.new(9, 15),
	size = FX.curve({ 0, 2 }, { 1, 4.5 }),
	transparency = FX.curve({ 0, 0.75 }, { 0.25, 0.45 }, { 1, 1 }),
	spread = Vector2.new(12, 12),
	drag = 0.4,
	rotation = NumberRange.new(-20, 20),
	rotSpeed = NumberRange.new(-30, 30),
	light = 0,
	zOffset = -1,
}

-- dust thrown out low round a landing (light and quick: the kit's ground wave at these sizes buried every crater in a
-- brown cloud in the first quick check)
local DUST_OUT: FX.Template = {
	texture = FX.tex("dust"),
	flip = { grid = 4, mode = ONESHOT },
	life = NumberRange.new(0.55, 0.85),
	speed = NumberRange.new(8, 14),
	size = FX.curve({ 0, 1.8 }, { 1, 5 }),
	transparency = FX.curve({ 0, 0.75 }, { 0.25, 0.55 }, { 1, 1 }),
	spread = Vector2.new(20, 20),
	drag = 3,
	accel = Vector3.new(0, 1, 0),
	rotation = NumberRange.new(-20, 20),
	rotSpeed = NumberRange.new(-20, 20),
	light = 0,
	zOffset = -1,
}

-- the ground's own stone for rocks blasted out of it (sand, grass and wood give earth's dirt and slate)
local ROCKY: { [Enum.Material]: boolean } = {
	[Enum.Material.Rock] = true,
	[Enum.Material.Slate] = true,
	[Enum.Material.Basalt] = true,
	[Enum.Material.Sandstone] = true,
	[Enum.Material.Limestone] = true,
	[Enum.Material.Ground] = true,
	[Enum.Material.Mud] = true,
	[Enum.Material.Sand] = true,
	[Enum.Material.Cobblestone] = true,
	[Enum.Material.Concrete] = true,
	[Enum.Material.Pavement] = true,
	[Enum.Material.Granite] = true,
	[Enum.Material.Brick] = true,
	[Enum.Material.CrackedLava] = true,
	[Enum.Material.Salt] = true,
}
local EARTH = Color3.fromRGB(128, 100, 74)

-- ------------------------------------------------------------------ plumbing

local function oops(err: any)
	warn("[Meteor] " .. tostring(err))
end

-- fn at `t` seconds into the cast (ArtKit.cue: drawn as the caster's, late casts skip what is long over), guarded.
-- Only called while a move is being set up: inside a cue, later() schedules relative to now.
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

-- A per-frame ticker drawn as the caster's (ArtKit.tickAs), guarded: an error stops it, never the effect loop.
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

-- Transparency for a piece driven by hand (someone else's effects fade by their opacity setting).
local function vis(t: number): number
	local o = FX.settings.otherOpacity
	if FX.others and o < 1 then
		return t + (1 - t) * (1 - o)
	end
	return t
end

-- An Art kit piece, or the main kit's stand-in while the Art kit is still loading.
local function piece(name: string, fallback: string): string
	return if ArtKit.has(name) then name else fallback
end

local function rnd(a: number, b: number): number
	return a + (b - a) * math.random()
end

local function randomRot(): CFrame
	return CFrame.Angles(math.random() * 6.283, math.random() * 6.283, math.random() * 6.283)
end

local function backOut(a: number): number
	local x = a - 1
	return 1 + 2.70158 * x * x * x + 1.70158 * x * x
end

-- A held piece: drawn with constant looks, then driven every frame by a ticker (meshes step before tickers, so what
-- the ticker writes is what's drawn). Give it a little more life than its ticker and release it when done.
local function hold(
	name: string,
	cf: CFrame,
	size: Vector3,
	color: Color3,
	t: number,
	life: number,
	material: Enum.Material?
): Handle
	return FX.mesh(name, {
		cf = cf,
		size = size,
		color = color,
		t = t,
		toT = t,
		life = life,
		material = material,
	})
end

-- Places a held piece (and optionally recolours it and sets its transparency).
local function put(h: Handle, cf: CFrame, size: Vector3, color: Color3?, t: number?)
	local p = h.part
	p.CFrame = cf
	p.Size = size
	if color then
		p.Color = color
	end
	if t then
		p.Transparency = vis(t)
	end
end

local function release(list: { Handle })
	for _, h in list do
		FX.release(h)
	end
end

-- The kit's streak (a tapering spike, thickest near -Y, its point at +Y) with its thick end at `head` and its point
-- `len` back along `back`: every plasma tail, jet and lance.
local function streakCF(head: Vector3, back: Vector3, len: number): CFrame
	return ArtKit.along(head + back * (len * 0.5), back)
end

-- From `p` toward this client's camera (rings that face whoever is looking), else `fallback`.
local function toCam(p: Vector3, fallback: Vector3): Vector3
	local cam = workspace.CurrentCamera
	if cam then
		local d = cam.CFrame.Position - p
		if d.Magnitude > 1e-3 then
			return d.Unit
		end
	end
	return fallback
end

local function stone(g: Ground): (Enum.Material, Color3)
	if ROCKY[g.material] then
		return g.material, g.color
	end
	return Enum.Material.Slate, EARTH:Lerp(g.color, 0.08)
end

local function dustOf(g: Ground): Color3
	local _, col = stone(g)
	return col:Lerp(Color3.fromRGB(214, 196, 162), 0.45)
end

-- A few soft sheets of dust rolling out low from a landing out to about `r`.
local function dust(c: Ctx, g: Ground, r: number, life: number, count: number?)
	if not ArtKit.seen(c, g.pos) then
		return
	end
	local col = dustOf(g)
	local n = ArtKit.n(c, count or math.clamp(math.floor(3 + r * 0.22), 3, 9), g.pos, 2)
	local scale = 0.7 + r * 0.035
	for i = 1, n do
		local a = i / n * math.pi * 2 + math.random() * 0.5
		local out = Vector3.new(math.cos(a), 0.25, math.sin(a))
		local p = ArtKit.onCircle(g.pos, r * (0.25 + 0.4 * math.random()), a) + UP * 0.6
		FX.after(math.random() * life * 0.4, function()
			FX.emit(
				CFrame.lookAt(p, p + out) * CFrame.Angles(-math.pi / 2, 0, 0),
				DUST_OUT,
				{ count = 1, color = col, scale = scale }
			)
		end)
	end
end

-- ------------------------------------------------------------------ building blocks

-- A starburst: spikes of white-gold light shooting out of `p` and thinning away (the star in a meteor's flash: 3D
-- spikes, not a camera-facing star).
local function starburst(
	c: Ctx,
	p: Vector3,
	count: number,
	len: number,
	width: number,
	life: number,
	flat: boolean?
)
	if not ArtKit.seen(c, p) then
		return
	end
	local name = piece("ak_spike", "shard")
	local n = ArtKit.n(c, count, p, 3)
	for i = 1, n do
		local d: Vector3
		if flat then
			local a = i / n * math.pi * 2 + rnd(-0.2, 0.2)
			d = Vector3.new(math.cos(a), rnd(0.05, 0.35), math.sin(a)).Unit
		else
			d = VolumeFX.dir(0.25)
		end
		local L = len * rnd(0.6, 1.2)
		FX.mesh(name, {
			cf = ArtKit.along(p + d * (L * 0.15), d),
			toCF = ArtKit.along(p + d * (L * 0.55), d),
			size = Vector3.new(width, L * 0.3, width),
			toSize = Vector3.new(width * 0.35, L, width * 0.35),
			color = WHITE,
			toColor = if i % 2 == 0 then GOLD else STAR,
			t = 0,
			toT = 1,
			fadeAt = 0.25,
			life = life * rnd(0.8, 1.15),
			ease = "expo",
		})
	end
end

-- An explosion of plasma: a white-hot core that pops for a few frames, a starburst of light spikes, and a ball of
-- fire puffs bursting out and cooling gold -> orange -> ember (many overlapping volumes, never one big see-through
-- sphere: the first quick check read those as soap bubbles).
local function flare(
	c: Ctx,
	p: Vector3,
	size: number,
	life: number?,
	rim: Color3?,
	violet: boolean?
)
	if not ArtKit.seen(c, p) then
		return
	end
	local l = life or 0.35
	local burn = if violet
		then { WHITE, LILAC, VIOLET, NIGHT }
		else { STAR, GOLD, ORANGE, rim or EMBER }
	local alpha = if violet then { 0.25, 0.45, 0.7, 1 } else { 0, 0.15, 0.4, 1 }
	FX.mesh("ball", {
		cf = CFrame.new(p),
		size = Vector3.one * size * 0.18,
		toSize = Vector3.one * size * 0.5,
		color = WHITE,
		toColor = STAR,
		t = 0,
		toT = 1,
		fadeAt = 0.35,
		life = math.min(0.16, l * 0.5),
		ease = "expo",
	})
	starburst(
		c,
		p,
		math.clamp(math.floor(4 + size * 0.6), 5, 14),
		size * 0.9,
		math.max(0.25, size * 0.07),
		l * 0.7
	)
	local n = ArtKit.n(c, math.clamp(math.floor(6 + size * 1.1), 6, 30), p, 4)
	for _ = 1, n do
		local d = VolumeFX.dir(0.2)
		VolumeFX.puff({
			at = p + d * size * 0.12,
			vel = d * size * rnd(2.2, 3.6),
			size = size * rnd(0.18, 0.3),
			toSize = size * rnd(0.32, 0.5),
			life = l * rnd(1, 1.6),
			colors = burn,
			alpha = alpha,
			drag = 4.5,
			rise = 3,
			flicker = 0.15,
		})
	end
end

-- Stardust: points of white and lilac light that drift and twinkle (garnish).
local function motes(
	c: Ctx,
	p: Vector3,
	count: number,
	spread: number,
	speed: number,
	life: number,
	up: number?
)
	if not ArtKit.seen(c, p) then
		return
	end
	for _ = 1, ArtKit.n(c, count, p, 1) do
		local d = VolumeFX.dir(up or 0.45)
		VolumeFX.puff({
			at = p + d * spread * math.random(),
			vel = d * speed * rnd(0.35, 1),
			size = rnd(0.32, 0.62),
			toSize = 0.06,
			life = life * rnd(0.7, 1.25),
			colors = { WHITE, STAR, LILAC, VIOLET },
			alpha = { 0, 0.08, 0.25, 1 },
			rise = 1.5,
			drag = 2.2,
			flicker = 0.65,
			minor = true,
		})
	end
end

-- One puff of plasma: white-hot through gold and orange to violet.
local function plasma(
	p: Vector3,
	vel: Vector3,
	size: number,
	life: number,
	minor: boolean?,
	toSize: number?
)
	VolumeFX.puff({
		at = p,
		vel = vel,
		size = size,
		toSize = toSize or size * 0.25,
		life = life,
		colors = { STAR, GOLD, ORANGE, VIOLET },
		alpha = { 0.15, 0.3, 0.5, 1 },
		drag = 3,
		rise = 3,
		flicker = 0.2,
		minor = minor,
	})
end

local function smoke(c: Ctx, p: Vector3, count: number, scale: number, tpl: FX.Template?)
	if not ArtKit.seen(c, p) then
		return
	end
	local n = ArtKit.n(c, count, p, 1)
	if n > 0 then
		FX.emit(CFrame.new(p), tpl or SMOKE, { count = n, color = SMOKE_RAMP, scale = scale })
	end
end

-- A chip of burning rock thrown off something (no tail: garnish).
local function chip(p: Vector3, vel: Vector3, size: number, life: number, grav: number?)
	local g = grav or 90
	FX.mesh(ROCKS[math.random(1, 3)], {
		cf = CFrame.new(p) * randomRot(),
		size = Vector3.one * size,
		color = ROCK,
		material = BASALT,
		t = 0,
		toT = 1,
		fadeAt = 0.8,
		life = life,
		vel = vel,
		grav = g,
		tumble = VolumeFX.dir() * 9,
	})
	FX.mesh("ball", {
		cf = CFrame.new(p),
		size = Vector3.one * size * 1.7,
		toSize = Vector3.one * size * 0.6,
		color = GOLD,
		toColor = EMBER,
		t = 0.35,
		toT = 1,
		fadeAt = 0.4,
		life = life,
		vel = vel,
		grav = g,
	})
end

type FragOpts = {
	size: number,
	speed: number,
	dir: Vector3?,
	spread: number?,
	up: number?,
	grav: number?,
	burn: number?, -- seconds a landed fragment keeps burning (0: it lands and sinks)
	minor: boolean?,
}

type Frag = {
	p0: Vector3,
	v: Vector3,
	s: number,
	land: number,
	tail: Handle,
	landed: boolean,
	spot: Vector3,
	burnTo: number,
	nextPuff: number,
}

-- Burning fragments of space rock flung out of `from` in arcs: a Basalt rock in a gold glow with a plasma streak
-- stretched behind it along its flight; where it lands it scorches the ground, lies there sinking and (burn) keeps
-- burning for a while.
local function fragments(c: Ctx, from: Vector3, count: number, o: FragOpts)
	if not ArtKit.seen(c, from) then
		return
	end
	local n = ArtKit.n(c, count, from, 1)
	if n <= 0 then
		return
	end
	local grav = o.grav or 110
	local floor = ArtKit.ground(c, from).pos.Y
	local burn = o.burn or 0
	local list: { Frag } = {}
	local longest = 0
	for _ = 1, n do
		local d = (o.dir or UP) + VolumeFX.dir() * (o.spread or 0.8) + UP * (o.up or 0.4)
		d = if d.Magnitude > 1e-3 then d.Unit else UP
		local v = d * o.speed * rnd(0.55, 1.15)
		local s = o.size * rnd(0.6, 1.3)
		local drop = math.max(0, from.Y - floor)
		local tl = math.clamp(
			(v.Y + math.sqrt(math.max(0, v.Y * v.Y + 2 * grav * drop))) / grav,
			0.12,
			2.6
		)
		FX.mesh(ROCKS[math.random(1, 3)], {
			cf = CFrame.new(from) * randomRot(),
			size = Vector3.one * s,
			color = ROCK,
			material = BASALT,
			t = 0,
			toT = 0,
			life = tl,
			vel = v,
			grav = grav,
			tumble = VolumeFX.dir() * rnd(4, 10),
		})
		FX.mesh("ball", {
			cf = CFrame.new(from),
			size = Vector3.one * s * 1.75,
			toSize = Vector3.one * s * 1.1,
			color = GOLD,
			toColor = ORANGE,
			t = 0.45,
			toT = 0.78,
			life = tl,
			vel = v,
			grav = grav,
		})
		local landAt = from + v * tl - Vector3.new(0, 0.5 * grav * tl * tl, 0)
		table.insert(list, {
			p0 = from,
			v = v,
			s = s,
			land = tl,
			tail = hold("streak", CFrame.new(from), Vector3.one * 0.1, GOLD, 1, tl + 0.2),
			landed = false,
			spot = Vector3.new(landAt.X, floor, landAt.Z),
			burnTo = tl + burn * rnd(0.7, 1.1),
			nextPuff = 0,
		})
		longest = math.max(longest, tl + burn * 1.1)
	end
	run(c, longest + 0.15, function(e)
		local q = math.max(FX.quality(), 0.35)
		for _, f in list do
			if not f.landed then
				if e >= f.land then
					f.landed = true
					FX.release(f.tail)
					local rest = f.spot + UP * (f.s * 0.3)
					local rot = randomRot()
					local lie = math.max(1.2, burn + 0.8)
					FX.mesh(ROCKS[math.random(1, 3)], {
						cf = CFrame.new(rest) * rot,
						toCF = CFrame.new(rest - UP * (f.s * 0.8)) * rot,
						size = Vector3.one * f.s,
						color = ROCK,
						material = BASALT,
						t = 0,
						toT = 0.3,
						fadeAt = 0.8,
						life = lie,
						ease = "in",
					})
					if burn > 0 then
						FX.mesh("ball", {
							cf = CFrame.new(rest),
							size = Vector3.one * f.s * 1.5,
							toSize = Vector3.one * f.s * 0.5,
							color = ORANGE,
							toColor = EMBER,
							t = 0.5,
							toT = 1,
							life = burn + 0.3,
						})
					end
					FX.mesh("decal", {
						tex = "scorch",
						cf = CFrame.new(f.spot + UP * 0.06)
							* CFrame.Angles(0, math.random() * 6, 0),
						size = Vector3.new(f.s * 3.2, 0.05, f.s * 3.2),
						color = SCORCH,
						t = 0.25,
						toT = 1,
						fadeAt = 0.6,
						life = lie + 1,
					})
				else
					local vel = f.v - Vector3.new(0, grav * e, 0)
					local pos = f.p0 + f.v * e - Vector3.new(0, 0.5 * grav * e * e, 0)
					local sp = vel.Magnitude
					if sp > 1e-3 then
						local k = e / f.land
						local len = math.clamp(sp * 0.06, f.s * 1.3, f.s * 7)
						put(
							f.tail,
							streakCF(pos, -vel / sp, len),
							Vector3.new(f.s * 1.05, len, f.s * 1.05),
							GOLD:Lerp(ORANGE, k),
							0.22 + 0.35 * k
						)
					end
				end
			elseif e < f.burnTo and e >= f.nextPuff then
				f.nextPuff = e + 0.11 / q
				VolumeFX.puff({
					at = f.spot + UP * (f.s * 0.5) + VolumeFX.dir() * (f.s * 0.3),
					vel = UP * rnd(2, 5),
					size = f.s * rnd(0.9, 1.4),
					toSize = f.s * 0.2,
					life = rnd(0.35, 0.55),
					colors = { GOLD, ORANGE, EMBER, NIGHT },
					alpha = { 0.25, 0.35, 0.6, 1 },
					rise = 4,
					drag = 1.5,
					flicker = 0.3,
					minor = true,
				})
			end
		end
	end)
end

-- Rocks of the ground's own stone blasted out of it (they fly, clatter, lie there and sink: WaterFX.rocks).
local function groundRocks(
	c: Ctx,
	g: Ground,
	p: Vector3,
	dir: Vector3,
	speed: number,
	count: number,
	size: number,
	spread: number?,
	minor: boolean?
)
	if not ArtKit.seen(c, p) then
		return
	end
	local n = ArtKit.n(c, count, p, 1)
	if n <= 0 then
		return
	end
	local mat, col = stone(g)
	WaterFX.rocks({
		at = p,
		dir = dir,
		speed = speed,
		count = n,
		size = size,
		spread = spread or 0.7,
		color = col,
		material = mat,
		ignore = c.model,
		minor = minor,
	})
end

-- Struck ground that cools white-hot -> gold -> orange -> into violet starlight -> gone over `life` (a crater's
-- floor, a furrow): Meteor's ground cools violet, not to a black crust like Lava's.
local function cooling(c: Ctx, cf: CFrame, size: Vector3, life: number, startT: number?)
	if not ArtKit.seen(c, cf.Position) then
		return
	end
	local h = hold("orb", cf, size, STAR, startT or 0.05, life + 0.25)
	local ramp = { STAR, GOLD, ORANGE, VIOLET, NIGHT }
	local t0 = startT or 0.05
	local done = false
	run(c, life + 0.1, function(e)
		if done then
			return
		end
		if e >= life then
			done = true
			FX.release(h)
			return
		end
		local k = e / life
		local x = math.clamp(k * 1.25, 0, 0.999) * (#ramp - 1)
		local i = math.floor(x)
		local col = ramp[i + 1]:Lerp(ramp[i + 2], x - i)
		h.part.Color = col
		h.part.Transparency = vis(t0 + (1 - t0) * k ^ 1.6)
	end)
	later(life + 0.2, function()
		FX.release(h)
	end)
end

-- A plasma lance from `from` to `from + dir * len`: three tapering streaks (white-hot core, orange sheath, violet
-- outer) with their thick ends at the far end, snapping out from the hand and thinning away.
local function lance(c: Ctx, from: Vector3, dir: Vector3, len: number, width: number, life: number)
	if not ArtKit.seen(c, from) then
		return
	end
	local layers = {
		{ w = width, col = STAR, to = GOLD, t = 0, l = 1 },
		{ w = width * 2.2, col = ORANGE, to = EMBER, t = 0.28, l = 1.06 },
		{ w = width * 3.4, col = VIOLET, to = NIGHT, t = 0.6, l = 0.92 },
	}
	for _, ly in layers do
		local L = len * ly.l
		FX.mesh("streak", {
			cf = streakCF(from + dir * (L * 0.25), -dir, L * 0.25),
			toCF = streakCF(from + dir * L, -dir, L),
			size = Vector3.new(ly.w * 0.6, L * 0.25, ly.w * 0.6),
			toSize = Vector3.new(ly.w, L, ly.w),
			color = ly.col,
			toColor = ly.to,
			t = ly.t,
			toT = 1,
			fadeAt = 0.35,
			life = life,
			ease = "expo",
		})
	end
end

type Gatherer = {
	rock: Handle,
	tail: Handle,
	a: number,
	w: number,
	tilt: CFrame,
	r: number,
	s: number,
	h: number,
}

-- Rocks and motes spiralling in onto a moving point over `span` (gravity gathering): each starts on a tilted orbit
-- `r0` out and winds in faster as it closes, a gold streak behind it, gone into the point at the end.
local function gather(
	c: Ctx,
	where: () -> Vector3?,
	span: number,
	count: number,
	r0: number,
	size: number,
	low: number?
)
	local p0 = where()
	if not p0 or not ArtKit.seen(c, p0) or span < 0.04 then
		return
	end
	local list: { Gatherer } = {}
	local L = span + 0.2
	for i = 1, ArtKit.n(c, count, p0, 2) do
		local mote = i % 3 == 0
		local s = if mote then rnd(0.25, 0.4) else size * rnd(0.7, 1.3)
		table.insert(list, {
			rock = if mote
				then hold("ball", CFrame.new(p0), Vector3.one * s, STAR, 0, L)
				else hold(
					ROCKS[math.random(1, 3)],
					CFrame.new(p0),
					Vector3.one * s,
					ROCK,
					0,
					L,
					BASALT
				),
			tail = hold("streak", CFrame.new(p0), Vector3.one * 0.1, GOLD, 1, L),
			a = math.random() * math.pi * 2,
			w = rnd(7, 11),
			tilt = CFrame.Angles(rnd(-0.6, 0.6), 0, rnd(-0.6, 0.6)),
			r = r0 * rnd(0.75, 1.15),
			s = s,
			h = if low then -low * rnd(0.85, 1.15) else rnd(-1, 1),
		})
	end
	local done = false
	local lastP = p0
	run(c, span + 0.1, function(e)
		if done then
			return
		end
		if e >= span then
			done = true
			for _, g in list do
				FX.release(g.rock)
				FX.release(g.tail)
			end
			return
		end
		local p = where() or lastP
		lastP = p
		local k = e / span
		local shrink = (1 - k) ^ 1.6
		for _, g in list do
			local rr = g.r * shrink
			local a = g.a + g.w * k * (1 + 2 * k)
			local pos = p + g.tilt * Vector3.new(math.cos(a) * rr, g.h * shrink, math.sin(a) * rr)
			put(
				g.rock,
				CFrame.new(pos) * CFrame.Angles(a, a * 0.7, 0),
				Vector3.one * g.s * (0.6 + 0.4 * shrink)
			)
			local tan = g.tilt * Vector3.new(-math.sin(a), 0, math.cos(a))
			local len = math.clamp(rr * 0.9, 0.3, 2.4)
			put(
				g.tail,
				streakCF(pos, -tan, len),
				Vector3.new(g.s * 0.8, len, g.s * 0.8),
				GOLD:Lerp(LILAC, k),
				0.35
			)
		end
	end)
end

type RiftOpts = {
	at: Vector3,
	normal: Vector3, -- the side it faces (toward whoever cast it)
	radius: number,
	life: number, -- seconds from when it starts opening to when it is shut
	openFor: number?,
	closeFor: number?,
	arcs: number?, -- seconds between violet arcs crackling round the rim (0: none)
}

type RiftStar = { h: Handle, x: number, z: number, s: number, seed: number }

type RiftArm = { h: Handle, a: number, r: number, w: number }

-- A tear in the sky: a black-violet void that wobbles at its edges, ringed by a violet rim with a white-hot inner
-- edge, streaks of light spiralling into it, stars twinkling inside, a soft violet glow boiling off its rim and
-- violet arcs crackling round it. It opens (back-eased), holds and snaps shut. (No big flat glow disc behind it:
-- the first quick check read that as a magenta bullseye.)
local function rift(c: Ctx, o: RiftOpts)
	if not ArtKit.seen(c, o.at) then
		return
	end
	local r = o.radius
	local life = o.life
	local L = life + 0.25
	local openFor = o.openFor or 0.35
	local closeFor = o.closeFor or 0.3
	local base = ArtKit.along(o.at, o.normal)
	local void = hold("orb", base, Vector3.one, VOID, 0, L)
	local rim = hold(piece("ak_torus_fat", "ring"), base, Vector3.one, VIOLET, 0.12, L)
	local hot = hold(piece("ak_torus", "ring_thin"), base, Vector3.one, LILAC, 0.02, L)
	local all = { void, rim, hot }
	local arms: { RiftArm } = {}
	for i = 1, ArtKit.n(c, 12, o.at, 5) do
		local arm: RiftArm = {
			h = hold(
				"streak",
				base,
				Vector3.one * 0.1,
				if i % 3 == 0 then STAR else LILAC,
				0.15,
				L
			),
			a = math.random() * math.pi * 2,
			r = rnd(0.3, 0.92),
			w = rnd(1.6, 2.6),
		}
		table.insert(arms, arm)
		table.insert(all, arm.h)
	end
	local stars: { RiftStar } = {}
	for i = 1, ArtKit.n(c, 9, o.at, 3) do
		local a = math.random() * math.pi * 2
		local d = math.sqrt(math.random()) * 0.78
		local st: RiftStar = {
			h = hold("ball", base, Vector3.one * 0.1, if i % 3 == 0 then LILAC else WHITE, 0, L),
			x = math.cos(a) * d,
			z = math.sin(a) * d,
			s = rnd(0.03, 0.06),
			seed = math.random() * 100,
		}
		table.insert(stars, st)
		table.insert(all, st.h)
	end
	local arcs = o.arcs or 0
	local nextArc, nextGlow = 0.1, 0
	local lastE = 0
	local done = false
	run(c, life + 0.1, function(e)
		if done then
			return
		end
		if e >= life then
			done = true
			release(all)
			return
		end
		local dt = math.max(0, e - lastE)
		lastE = e
		local k: number
		if e < openFor then
			k = backOut(e / openFor)
		elseif e > life - closeFor then
			k = math.max(0, (life - e) / closeFor) ^ 1.5
		else
			k = 1
		end
		k = math.max(k, 0.02)
		local rr = r * k
		local wx = 1 + 0.07 * math.sin(e * 5.3)
		local wz = 1 + 0.07 * math.sin(e * 4.1 + 1.7)
		put(
			void,
			base * CFrame.Angles(0, e * 0.3, 0),
			Vector3.new(rr * 1.9 * wx, math.max(0.3, rr * 0.05), rr * 1.9 * wz)
		)
		put(
			rim,
			base * CFrame.Angles(0, e * 1.6, 0),
			Vector3.new(rr * 2.06 * wx, rr * 0.12, rr * 2.06 * wz)
		)
		put(
			hot,
			base * CFrame.new(0, 0.3, 0) * CFrame.Angles(0, -e * 2.4, 0),
			Vector3.new(rr * 1.9 * wx, rr * 0.05, rr * 1.9 * wz),
			LILAC:Lerp(WHITE, 0.55 + 0.45 * math.sin(e * 13))
		)
		for _, arm in arms do
			-- matter spiralling in: faster as it closes, drawn in front of the void
			arm.a += arm.w * dt * (1.6 - arm.r)
			arm.r -= dt * 0.18
			if arm.r < 0.12 then
				arm.r = rnd(0.75, 0.95)
			end
			local ar = arm.r * rr * 0.95
			local lp = Vector3.new(math.cos(arm.a) * ar, 0.5, math.sin(arm.a) * ar)
			local tan = Vector3.new(-math.sin(arm.a), 0, math.cos(arm.a))
			local len = rr * 0.42 * arm.r
			put(
				arm.h,
				base * CFrame.new(lp) * ArtKit.along(Vector3.zero, -tan),
				Vector3.new(rr * 0.045, len, rr * 0.045)
			)
		end
		for _, st in stars do
			local tw = 0.55 + 0.45 * math.noise(st.seed, e * 5)
			put(
				st.h,
				base * CFrame.new(st.x * rr, 0.7, st.z * rr),
				Vector3.one * math.max(0.05, r * st.s * k * (0.6 + tw))
			)
		end
		local q = math.max(FX.quality(), 0.35)
		if e >= nextGlow and k > 0.4 then
			-- a soft violet glow boiling off the rim
			nextGlow = e + 0.06 / q
			local a = math.random() * math.pi * 2
			local p = (base * CFrame.new(math.cos(a) * rr, 0, math.sin(a) * rr)).Position
			local outward = (p - o.at).Unit
			VolumeFX.puff({
				at = p,
				vel = outward * rr * 0.35 + o.normal * rr * 0.1,
				size = rr * rnd(0.22, 0.32),
				toSize = rr * rnd(0.4, 0.55),
				life = rnd(0.5, 0.8),
				colors = { LILAC, VIOLET, NIGHT },
				alpha = { 0.45, 0.65, 1 },
				drag = 1.5,
				flicker = 0.1,
				minor = true,
			})
		end
		if arcs > 0 and e >= nextArc and k > 0.6 then
			nextArc = e + arcs / q
			local a0 = math.random() * math.pi * 2
			local a1 = a0 + rnd(0.5, 1.2) * (if math.random() < 0.5 then -1 else 1)
			local p0 = (base * CFrame.new(math.cos(a0) * rr * 1.02, 0.4, math.sin(a0) * rr * 1.02)).Position
			local p1 = (base * CFrame.new(math.cos(a1) * rr * 1.3, 0.4, math.sin(a1) * rr * 1.3)).Position
			ArtKit.bolt(c, p0, p1, {
				width = math.max(0.25, r * 0.045),
				color = VIOLET,
				core = WHITE,
				life = 0.2,
				jag = 0.22,
				flicker = 2,
				branches = 1,
				glow = false,
			})
		end
	end)
	later(life + 0.2, function()
		release(all)
	end)
end

type MeteorOpts = {
	from: Vector3,
	to: Vector3,
	travel: number,
	size: number,
	tail: number?, -- tail length multiplier (default 1)
	puffs: number?, -- seconds between plasma puffs (default 0.035; 0: none)
	smoke: number?, -- seconds between smoke sheets (default 0.07; 0: none)
	frags: number?, -- seconds between chips breaking off (default none)
	big: boolean?, -- the giant one: a violet glow, a smoke line that stays, puffs that aren't garnish
	accel: number?, -- share of the fall that accelerates (default 0.7)
}

-- A meteor falling from `from` to `to` over `travel` (accelerating), `skip` seconds in: a dark craggy Basalt rock
-- tumbling inside a corona of plasma streaming back off its rim (seen head-on it is a burning ring round a dark rock;
-- a white-hot cap over its whole face read as a white ball in the first quick check), a hot spot on its leading
-- face, a tail of three tapering streaks (white-hot core, orange, ionised violet) that never reaches back past where
-- it came from, plasma boiling off it and a line of smoke left hanging in the sky. The caller draws the landing (on
-- the server's pulse).
local function meteor(c: Ctx, o: MeteorOpts, skip: number)
	local path = o.to - o.from
	local dist = path.Magnitude
	if dist < 0.1 then
		return
	end
	if not (ArtKit.seen(c, o.from) or ArtKit.seen(c, o.to)) then
		return
	end
	local D = path / dist
	local s = o.size
	local travel = math.max(o.travel, 0.05)
	local life = travel - skip
	if life <= 0.02 then
		return
	end
	local accel = o.accel or 0.7
	local tailK = o.tail or 1
	local big = o.big == true
	local L = life + 0.25
	local rot = randomRot()
	local spin = VolumeFX.dir() * (if big then 0.5 else 2.2)
	local here = CFrame.new(o.from)
	local rock = hold(piece("ak_meteor", "rock_c"), here, Vector3.one * s, ROCK, 0, L, BASALT)
	local hot = hold("ball", here, Vector3.one * s * 0.3, STAR, 0.25, L)
	local halo = hold("ball", here, Vector3.one * s, ORANGE, 0.84, L)
	local core = hold("streak", here, Vector3.one, STAR, 0.02, L)
	local sheath = hold("streak", here, Vector3.one, ORANGE, 0.22, L)
	local outer = hold("streak", here, Vector3.one, VIOLET, 0.5, L)
	local all = { rock, hot, halo, core, sheath, outer }
	-- the corona: flames of plasma streaming back off the rock's rim
	local ring = if big then 8 else 6
	local corona: { Handle } = {}
	for i = 1, ring do
		local h = hold("streak", here, Vector3.one, if i % 2 == 0 then GOLD else ORANGE, 0.12, L)
		table.insert(corona, h)
		table.insert(all, h)
	end
	-- a frame across the flight for placing the corona
	local side = D:Cross(UP)
	side = if side.Magnitude > 1e-3 then side.Unit else D:Cross(Vector3.xAxis).Unit
	local lift = side:Cross(D).Unit
	local puffEvery = o.puffs or 0.035
	local smokeEvery = o.smoke or 0.07
	local fragEvery = o.frags or 0
	local nextPuff, nextSmoke, nextFrag = 0, 0, 0
	local done = false
	local function finish()
		if not done then
			done = true
			release(all)
		end
	end
	run(c, life + 0.15, function(e)
		if done then
			return
		end
		local te = e + skip
		if te >= travel then
			finish()
			return
		end
		local k = te / travel
		local f = (1 - accel) * k + accel * k * k
		local P = o.from + path * f
		local speed = dist * ((1 - accel) + 2 * accel * k) / travel
		local flick = 1 + 0.07 * math.sin(te * 37) + 0.05 * math.sin(te * 61)
		local gone = (P - o.from).Magnitude + s * 0.6
		put(
			rock,
			CFrame.new(P) * rot * CFrame.Angles(spin.X * te, spin.Y * te, spin.Z * te),
			Vector3.one * s
		)
		put(
			hot,
			CFrame.new(P + D * (s * 0.42)),
			Vector3.one * s * 0.26 * flick,
			GOLD:Lerp(STAR, 0.5 + 0.5 * math.sin(te * 29))
		)
		put(halo, CFrame.new(P), Vector3.one * s * 1.55 * flick)
		local lc = math.min(s * 3.2 * tailK, gone)
		local ls = math.min(s * 5 * tailK, gone)
		local lo = math.min(s * 7.5 * tailK, gone)
		local head = P + D * (s * 0.2)
		put(core, streakCF(head, -D, lc), Vector3.new(s * 0.62, lc, s * 0.62))
		put(sheath, streakCF(head, -D, ls), Vector3.new(s * 1.05 * flick, ls, s * 1.05 * flick))
		put(outer, streakCF(head - D * (s * 0.2), -D, lo), Vector3.new(s * 1.45, lo, s * 1.45))
		local cl = math.min(s * 1.7, gone) * flick
		for i, h in corona do
			local a = i / ring * math.pi * 2 + te * 3
			local rim = (side * math.cos(a) + lift * math.sin(a)) * (s * 0.44)
			local out = (-D + rim.Unit * 0.35).Unit
			local len = cl * (0.8 + 0.35 * math.sin(te * 19 + i * 2.1))
			put(
				h,
				streakCF(P + rim + D * (s * 0.12), out, len),
				Vector3.new(s * 0.32, len, s * 0.32)
			)
		end
		local q = math.max(FX.quality(), 0.35)
		if puffEvery > 0 and te >= nextPuff then
			nextPuff = te + puffEvery / q
			VolumeFX.puff({
				at = P - D * (s * 0.3) + VolumeFX.dir() * (s * 0.35),
				vel = -D * speed * 0.05 + VolumeFX.dir() * (s * 0.9),
				size = s * rnd(0.5, 0.7),
				toSize = s * rnd(1.0, 1.4),
				life = if big then rnd(0.7, 1.0) else rnd(0.45, 0.7),
				colors = { GOLD, ORANGE, EMBER, VIOLET },
				alpha = { 0.12, 0.3, 0.55, 1 },
				drag = 2.5,
				flicker = 0.12,
				minor = not big,
			})
		end
		if smokeEvery > 0 and te >= nextSmoke then
			nextSmoke = te + smokeEvery / q
			FX.emit(
				CFrame.new(P - D * (s * 0.8)),
				if big then CONTRAIL_LONG else CONTRAIL,
				{ count = 1, color = SMOKE_RAMP, scale = s * 0.3 }
			)
		end
		if fragEvery > 0 and te >= nextFrag then
			nextFrag = te + fragEvery / q
			local off = VolumeFX.dir() - D * 0.4
			off = if off.Magnitude > 1e-3 then off.Unit else UP
			chip(
				P + off * (s * 0.5),
				off * rnd(20, 40) + D * speed * 0.3,
				s * rnd(0.06, 0.12),
				rnd(0.8, 1.3),
				60
			)
		end
	end)
	later(life + 0.2, finish)
end

-- A shaft of light shooting up out of an impact: a white-hot tapering spike (thick at the ground) in a gold sheath,
-- thinning away.
local function shaft(c: Ctx, base: Vector3, height: number, width: number, life: number)
	if not ArtKit.seen(c, base) then
		return
	end
	FX.mesh("streak", {
		cf = streakCF(base, UP, height * 0.4),
		toCF = streakCF(base, UP, height),
		size = Vector3.new(width, height * 0.4, width),
		toSize = Vector3.new(width * 0.35, height, width * 0.35),
		color = WHITE,
		toColor = GOLD,
		t = 0,
		toT = 1,
		fadeAt = 0.3,
		life = life,
		ease = "expo",
	})
	FX.mesh("streak", {
		cf = streakCF(base, UP, height * 0.3),
		toCF = streakCF(base, UP, height * 0.85),
		size = Vector3.new(width * 2, height * 0.3, width * 2),
		toSize = Vector3.new(width * 0.9, height * 0.85, width * 0.9),
		color = GOLD,
		toColor = VIOLET,
		t = 0.45,
		toT = 1,
		fadeAt = 0.2,
		life = life * 1.2,
		ease = "expo",
	})
end

-- Violet arcs crackling over the ground round `p` out to radius `r` for `life` (cosmic discharge off a big impact).
local function crackle(c: Ctx, p: Vector3, r: number, life: number, every: number, width: number)
	if not ArtKit.seen(c, p) then
		return
	end
	local nextAt = 0
	run(c, life, function(e)
		if e < nextAt then
			return
		end
		nextAt = e + every / math.max(FX.quality(), 0.35)
		local a = math.random() * math.pi * 2
		local p0 = ArtKit.onCircle(p, r * rnd(0, 0.35), a) + UP * rnd(0.5, 2)
		local p1 = ArtKit.onCircle(p, r * rnd(0.6, 1.05), a + rnd(-0.6, 0.6)) + UP * rnd(0.3, 3)
		ArtKit.bolt(c, p0, p1, {
			width = width * rnd(0.7, 1.2),
			color = VIOLET,
			core = WHITE,
			life = 0.22,
			jag = 0.2,
			flicker = 2,
			branches = 1,
			glow = false,
		})
	end)
end

type Sample = { pos: Vector3, t: number }

-- A 3D plasma tube following a hand through its swing from `from` to `to`: a gold core and a violet glow, each a
-- chain of short cylinders through the hand's recent path (sampled on effect time), tapering and cooling toward
-- the tail, which slides off and fades after the swing.
local function tubeTrail(c: Ctx, partName: string, from: number, to: number, w: number)
	at(c, from, function()
		local p = ArtKit.part(c, partName)
		if not p or not ArtKit.seen(c, p.Position) then
			return
		end
		local N = 8
		local keep = 0.12
		local stopAt = math.max(0.02, to - from - math.max(0, c.late - from))
		local life = stopAt + keep + 0.05
		local L = life + 0.2
		local coreList: { Handle } = {}
		local glowList: { Handle } = {}
		for i = 1, N do
			coreList[i] = hold("cylinder", p.CFrame, Vector3.one * 0.1, GOLD, 1, L)
			glowList[i] = hold("cylinder", p.CFrame, Vector3.one * 0.1, VIOLET, 1, L)
		end
		local hist: { Sample } = {}
		local done = false
		run(c, life + 0.1, function(e)
			if done then
				return
			end
			if e >= life then
				done = true
				release(coreList)
				release(glowList)
				return
			end
			local live = e <= stopAt and p.Parent ~= nil
			if live and (#hist == 0 or e - hist[1].t >= 1 / 60) then
				table.insert(hist, 1, { pos = p.Position, t = e })
				if #hist > N + 1 then
					table.remove(hist)
				end
			end
			while #hist > 0 and hist[#hist].t < e - keep do
				table.remove(hist)
			end
			local headPos = if live
				then p.Position
				else (if hist[1] then hist[1].pos else p.Position)
			for i = 1, N do
				local a = if i == 1 then headPos else (if hist[i - 1] then hist[i - 1].pos else nil)
				local b = hist[i]
				local ch, gh = coreList[i], glowList[i]
				if a and b then
					local d = a - b.pos
					local len = d.Magnitude
					if len > 0.03 then
						local k = (i - 1) / N
						local width = w * (1 - 0.65 * k)
						local mid = (a + b.pos) / 2
						local cf = ArtKit.alongX(mid, d)
						put(
							ch,
							cf,
							Vector3.new(len + width * 0.5, width, width),
							GOLD:Lerp(ORANGE, k),
							0.05 + 0.55 * k
						)
						put(
							gh,
							cf,
							Vector3.new(len + width * 1.1, width * 2.3, width * 2.3),
							VIOLET:Lerp(NIGHT, k),
							0.62 + 0.3 * k
						)
					else
						ch.part.Transparency = 1
						gh.part.Transparency = 1
					end
				else
					ch.part.Transparency = 1
					gh.part.Transparency = 1
				end
			end
		end)
		later(life + 0.2, function()
			release(coreList)
			release(glowList)
		end)
	end)
end

-- ------------------------------------------------------------------ Z: Comet Fist

local function cometFist(c: Ctx)
	local spec = c.spec
	local hitT = spec.hitAt
	ArtKit.charge(c, { color = RAW_GOLD, seconds = hitT, strength = 0.6 })
	tubeTrail(c, "RightHand", math.max(0.02, hitT - 0.2), hitT + 0.05, 1.4)
	-- the fist gathers a meteor: pebbles and stardust spiral in onto it, a craggy rock forms over it under a gold shell
	-- that goes white-hot, a violet glow round it, plasma shedding off it; gravity tightens a ring at the feet
	at(c, 0, function()
		local hp = ArtKit.part(c, "RightHand")
		local r = ArtKit.root(c)
		if not (hp and r) or not ArtKit.seen(c, hp.Position) then
			return
		end
		local span = math.max(0.05, hitT - c.late)
		gather(c, function()
			return if hp.Parent then hp.Position else nil
		end, span * 0.85, 9, 4, 0.45)
		local g = ArtKit.ground(c, r.Position)
		ArtKit.ring(c, {
			at = g.pos + UP * 0.2,
			r0 = 5,
			r1 = 1,
			life = span,
			color = VIOLET,
			toColor = LILAC,
			height = 0.5,
			t0 = 0.3,
			ease = "in",
		})
		local grow = math.max(0.04, span - 0.06)
		local name = piece("ak_meteor", "rock_c")
		FX.mesh(name, {
			follow = hp,
			cf = CFrame.new(0, -0.2, 0) * CFrame.Angles(0.4, 0.3, 0),
			size = Vector3.one * 0.5,
			toSize = Vector3.one * 1.9,
			color = ROCK,
			material = BASALT,
			t = 0,
			toT = 0,
			life = grow + 0.03,
			ease = "out",
		})
		FX.mesh(name, {
			follow = hp,
			cf = CFrame.new(0, -0.2, 0) * CFrame.Angles(0.4, 0.3, 0),
			size = Vector3.one * 0.6,
			toSize = Vector3.one * 2.25,
			color = GOLD,
			toColor = STAR,
			t = 0.6,
			toT = 0.15,
			life = grow + 0.03,
			ease = "out",
		})
		FX.mesh("ball", {
			follow = hp,
			cf = CFrame.new(0, -0.2, 0),
			size = Vector3.one * 1,
			toSize = Vector3.one * 3.4,
			color = ORANGE,
			toColor = VIOLET,
			t = 0.8,
			toT = 0.7,
			life = grow + 0.03,
			ease = "out",
		})
		local nextAt = span * 0.3
		run(c, span, function(e)
			if e < nextAt or not hp.Parent then
				return
			end
			nextAt = e + 0.03 / math.max(FX.quality(), 0.35)
			local d = VolumeFX.dir(0.3)
			plasma(hp.Position + d * 0.7, d * 2.5 + UP * 2, rnd(0.6, 0.95), 0.3, true)
		end)
	end)
	-- the throw: the fist's meteor is driven down the line into the ground at the far end in a plasma lance, a
	-- shock cone flaring off it, and erupts there out of a crater, with a furrow scorched along the ground behind it
	-- (a blast at chest height straight ahead hid behind the fighter and read as a white blob in the quick check;
	-- a strike into the ground throws everything up where the camera behind sees it)
	at(c, hitT, function()
		local r = ArtKit.root(c)
		if not r then
			return
		end
		local fwd = ArtKit.basis(c)
		local right = fwd:Cross(UP)
		local hp = ArtKit.part(c, "RightHand")
		local fist = (if hp then hp.Position else ArtKit.chest(c)) + fwd * 0.4
		local reach = spec.range * 1.3
		local gt = ArtKit.ground(c, fist + fwd * reach)
		local hitPos = gt.pos + UP * 0.6
		local path = hitPos - fist
		local dist = path.Magnitude
		if dist < 1 or not (ArtKit.seen(c, fist) or ArtKit.seen(c, hitPos)) then
			return
		end
		local dir = path / dist
		ArtKit.punch(c, hitPos, "heavy", RAW_ORANGE)
		lance(c, fist, dir, dist, 1.4, 0.45)
		meteor(c, {
			from = fist + dir * 0.6,
			to = hitPos,
			travel = 0.05,
			size = 2.6,
			tail = 0.9,
			puffs = 0.01,
			smoke = 0,
			accel = 0,
		}, 0)
		flare(c, fist + fwd * 0.8, 3.5, 0.22)
		for i = 1, 8 do
			local a = i / 8 * math.pi * 2
			local out = (right * math.cos(a) + UP * math.sin(a)).Unit
			local cone = (-dir + out * 0.55).Unit
			local from = fist + dir * 2.2
			FX.mesh("streak", {
				cf = streakCF(from, cone, 1.5),
				toCF = streakCF(from + dir * 3, cone, 6.5),
				size = Vector3.new(0.5, 1.5, 0.5),
				toSize = Vector3.new(0.18, 6.5, 0.18),
				color = STAR,
				toColor = ORANGE,
				t = 0,
				toT = 1,
				fadeAt = 0.3,
				life = 0.26,
				ease = "expo",
			})
		end
		for i, d in { 0.3, 0.62 } do
			ArtKit.ring(c, {
				at = fist + path * d,
				up = -dir,
				r0 = 1,
				r1 = 3 + i * 1.6,
				life = 0.45,
				color = GOLD,
				toColor = ORANGE,
				height = 0.45,
				t0 = 0.1,
				delay = (i - 1) * 0.03,
			})
		end
		later(0.05, function()
			local base = gt.pos
			flare(c, hitPos + UP * 1.2, 9, 0.45)
			shaft(c, base, 16, 1.3, 0.28)
			starburst(c, base + UP * 0.8, 9, 8, 0.6, 0.4, true)
			-- the eruption: fire thrown up out of the crater
			for _ = 1, ArtKit.n(c, 12, base, 5) do
				local d = Vector3.new(rnd(-0.45, 0.45), 1, rnd(-0.45, 0.45)).Unit
				VolumeFX.puff({
					at = base + UP * 1 + d * 0.8,
					vel = d * rnd(18, 34) + fwd * rnd(2, 6),
					size = rnd(1.8, 2.8),
					toSize = rnd(3.8, 5.5),
					life = rnd(0.5, 0.8),
					colors = { STAR, GOLD, ORANGE, EMBER },
					alpha = { 0, 0.18, 0.4, 1 },
					drag = 2.8,
					rise = 6,
					flicker = 0.15,
				})
			end
			ArtKit.ring(c, {
				at = base + UP * 0.3,
				r0 = 1,
				r1 = 10,
				life = 0.55,
				color = STAR,
				toColor = ORANGE,
				height = 0.9,
				t0 = 0.05,
				fat = true,
			})
			ArtKit.ring(c, {
				at = base + UP * 0.2,
				r0 = 1,
				r1 = 14,
				life = 0.8,
				color = VIOLET,
				toColor = NIGHT,
				height = 0.6,
				t0 = 0.1,
				delay = 0.05,
			})
			fragments(
				c,
				base + UP * 1,
				10,
				{ size = 0.9, speed = 32, dir = fwd, spread = 0.9, up = 1.1, burn = 1.4 }
			)
			groundRocks(c, gt, base + UP * 0.8, (UP + fwd * 0.3).Unit, 28, 12, 0.8, 0.85)
			ArtKit.crater(c, gt, 4.5, { glow = ORANGE, scorch = SCORCH, rocks = 8, life = 3 })
			cooling(c, FX.onGround(gt) + gt.normal * 0.1, Vector3.new(5.5, 0.4, 5.5), 2.2, 0.08)
			dust(c, gt, 9, 0.5)
			motes(c, hitPos + UP * 1, 16, 1.5, 12, 1.6, 0.7)
			ArtKit.light(hitPos + UP * 2, RAW_GOLD, 28, 5, 0.5)
			-- the furrow the meteor scorched along the ground, glowing and cooling
			local g0 = ArtKit.ground(c, fist)
			local a0 = Vector3.new(fist.X, g0.pos.Y, fist.Z) + fwd * 2
			local len = (Vector3.new(base.X, 0, base.Z) - Vector3.new(a0.X, 0, a0.Z)).Magnitude
			if len > 1 then
				local mid = (a0 + Vector3.new(base.X, a0.Y, base.Z)) / 2
				local along = CFrame.lookAt(mid, mid + fwd)
				FX.mesh("decal", {
					tex = "scorch",
					cf = along + UP * 0.05,
					size = Vector3.new(3, 0.05, len),
					color = SCORCH,
					t = 0.15,
					toT = 1,
					fadeAt = 0.6,
					life = 3,
				})
				cooling(c, along + UP * 0.12, Vector3.new(1.4, 0.3, len), 2.2, 0.08)
			end
		end)
	end)
	-- the aftermath: smoke curls up off the crater and the furrow, the fist smoulders
	at(c, hitT + 0.35, function()
		local fwd = ArtKit.basis(c)
		local r = ArtKit.root(c)
		if not r then
			return
		end
		local tip = r.Position + fwd * (spec.range * 1.3)
		local hp = ArtKit.part(c, "RightHand")
		local nextAt = 0
		run(c, 1.6, function(e)
			if e < nextAt then
				return
			end
			nextAt = e + 0.22 / math.max(FX.quality(), 0.35)
			smoke(c, tip - UP * 2 + Vector3.new(rnd(-2, 2), 0, rnd(-2, 2)), 1, 1.3)
			if hp and hp.Parent and e < 0.8 then
				plasma(hp.Position, UP * 3, 0.5, 0.35, true)
			end
		end)
	end)
end

-- ------------------------------------------------------------------ X: Meteor Rain

-- A meteor landing in the rain: a flash, a gold ring racing out and a violet one behind it, a dome front, burning
-- fragments, rocks of the ground, a glowing crater, dust, stardust, smoke.
local function rainImpact(c: Ctx, p: Vector3, big: boolean)
	local g = ArtKit.ground(c, p + UP * 3)
	local at0 = g.pos
	if not ArtKit.seen(c, at0) then
		return
	end
	local tier: ArtKit.Tier = if big then "heavy" else "skill"
	ArtKit.punch(c, at0, tier, RAW_ORANGE)
	flare(c, at0 + UP * 1.8, 9, 0.42)
	shaft(c, at0, if big then 30 else 20, if big then 2 else 1.4, 0.3)
	ArtKit.ring(c, {
		at = at0 + UP * 0.35,
		r0 = 2,
		r1 = 12,
		life = 0.55,
		color = GOLD,
		toColor = ORANGE,
		height = 1.4,
		t0 = 0.05,
		fat = true,
	})
	ArtKit.ring(c, {
		at = at0 + UP * 0.25,
		r0 = 1,
		r1 = 16,
		life = 0.85,
		color = VIOLET,
		toColor = NIGHT,
		height = 0.8,
		t0 = 0.08,
		delay = 0.05,
	})
	fragments(c, at0 + UP * 1, 5, { size = 0.85, speed = 34, up = 1, spread = 0.9, burn = 1.6 })
	groundRocks(c, g, at0 + UP * 0.6, UP, 30, 8, 0.75, 0.85)
	ArtKit.crater(c, g, 3.5, { glow = ORANGE, scorch = SCORCH, rocks = 6, life = 3.5 })
	cooling(c, FX.onGround(g) + g.normal * 0.1, Vector3.new(4.4, 0.4, 4.4), 2.6, 0.08)
	dust(c, g, 7, 0.5)
	motes(c, at0 + UP * 1.5, 8, 1.5, 10, 1.4, 0.7)
	if big then
		ArtKit.light(at0 + UP * 3, RAW_GOLD, 30, 5, 0.5)
	end
	later(0.18, function()
		smoke(c, at0 + UP * 1.5, 2, 1.6)
	end)
	later(0.7, function()
		smoke(c, at0 + UP * 1, 1, 1.4)
	end)
end

-- A small meteor's landing (the garnish ones between the six).
local function miniImpact(c: Ctx, p: Vector3)
	local g = ArtKit.ground(c, p + UP * 3)
	if not ArtKit.seen(c, g.pos) then
		return
	end
	flare(c, g.pos + UP * 1, 4.2, 0.3)
	ArtKit.ring(c, {
		at = g.pos + UP * 0.25,
		r0 = 1,
		r1 = 6,
		life = 0.4,
		color = GOLD,
		toColor = VIOLET,
		height = 0.6,
		t0 = 0.1,
	})
	groundRocks(c, g, g.pos + UP * 0.4, UP, 20, 3, 0.5, 0.8, true)
	ArtKit.crater(c, g, 1.6, { glow = ORANGE, scorch = SCORCH, rocks = 0, life = 2.2 })
	motes(c, g.pos + UP, 3, 1, 6, 1)
end

local function meteorRain(c: Ctx)
	local spec = c.spec
	local hitT = spec.hitAt
	local delay = math.max(spec.delay, 0.2)
	local pulses = ArtKit.pulses(spec)
	local fwd, right = ArtKit.basis(c)
	local g = ArtKit.ground(c, ArtKit.center(c) + UP * 3)
	local base = g.pos
	local R = spec.radius
	local root = ArtKit.root(c)
	local from = if root then root.Position else c.point
	-- the rift: beyond and above the aim, so the camera behind sees it and the meteors come down toward it
	local riftAt = base + fwd * 42 + UP * 28
	local eye = from - fwd * 12 + UP * 4
	local normal = (eye - riftAt).Unit
	local u = normal:Cross(UP)
	u = if u.Magnitude > 1e-3 then u.Unit else right
	local w = u:Cross(normal).Unit
	local lastLand = pulses[#pulses]
	local lands: { Vector3 } = {}
	for i = 1, #pulses do
		local p = if i == 1 then base else ArtKit.inDisc(base, R * 0.85)
		lands[i] = if i == 1 then base else ArtKit.ground(c, p + UP * 4).pos
	end
	local function inRift(k: number): Vector3
		local a = math.random() * math.pi * 2
		local d = math.sqrt(math.random()) * k
		return riftAt + (u * math.cos(a) + w * math.sin(a)) * d + normal * 1
	end
	ArtKit.charge(c, { color = RAW_VIOLET, seconds = hitT, strength = 0.5 })
	join(c, 0.02, lastLand + 0.3, function(skip)
		rift(c, {
			at = riftAt,
			normal = normal,
			radius = 15,
			life = lastLand + 0.3 - skip,
			openFor = 0.35,
			closeFor = 0.3,
			arcs = 0.22,
		})
	end)
	-- motes stream up off the raised hand into the sky
	at(c, 0.02, function()
		local hp = ArtKit.part(c, "RightHand")
		if not hp or not ArtKit.seen(c, hp.Position) then
			return
		end
		local span = math.max(0.05, hitT - c.late)
		local nextAt = 0
		run(c, span, function(e)
			if e < nextAt or not hp.Parent then
				return
			end
			nextAt = e + 0.03 / math.max(FX.quality(), 0.35)
			local toSky = (riftAt - hp.Position).Unit
			VolumeFX.puff({
				at = hp.Position + VolumeFX.dir() * 0.4,
				vel = toSky * rnd(40, 60) + VolumeFX.dir() * 3,
				size = rnd(0.35, 0.6),
				toSize = 0.1,
				life = 0.45,
				colors = { WHITE, LILAC, VIOLET },
				alpha = { 0, 0.2, 1 },
				drag = 1,
				flicker = 0.5,
				minor = true,
			})
		end)
		FX.mesh("ball", {
			follow = hp,
			cf = CFrame.new(),
			size = Vector3.one * 0.6,
			toSize = Vector3.one * 2.4,
			color = LILAC,
			toColor = VIOLET,
			t = 0.35,
			toT = 0.6,
			life = span,
			ease = "out",
		})
	end)
	-- the strike zone lights up on the ground: a violet ring and a gold ring where each of the six will land
	at(c, 0.1, function()
		if not ArtKit.seen(c, base) then
			return
		end
		local life = lastLand + 0.4 - 0.1
		FX.mesh(piece("ak_torus", "ring"), {
			cf = FX.onGround(g) + UP * 0.2,
			size = Vector3.new(R * 2, 0.5, R * 2),
			color = VIOLET,
			toColor = LILAC,
			t = 0.75,
			toT = 1,
			fadeAt = 0.85,
			life = life,
			spin = 0.4,
		})
		for i, p in lands do
			local until_ = pulses[i] - 0.1
			FX.mesh(piece("ak_torus", "ring"), {
				cf = CFrame.new(p + UP * 0.2),
				size = Vector3.new(4.5, 0.35, 4.5),
				toSize = Vector3.new(2.6, 0.35, 2.6),
				color = GOLD,
				toColor = WHITE,
				t = 0.8,
				toT = 0.2,
				life = math.max(0.1, until_ - 0.1),
				ease = "in",
			})
		end
	end)
	-- the six meteors: each leaves the rift `delay` before its pulse and lands on it
	for i, t in pulses do
		local land = lands[i]
		local start = inRift(15 * 0.55)
		join(c, t - delay, delay, function(skip)
			meteor(c, {
				from = start,
				to = land + UP * 1.4,
				travel = delay,
				size = rnd(4.4, 5.2),
				tail = 1,
				puffs = 0.03,
				smoke = 0.06,
				frags = 0.12,
			}, skip)
		end)
		at(c, t, function()
			rainImpact(c, land, i == 1 or i == #pulses)
		end)
	end
	-- a dozen smaller ones falling between them so it reads as a rain
	local smalls = ArtKit.n(c, 12, base, 4)
	for _ = 1, smalls do
		local t0 = rnd(hitT, lastLand - 0.25)
		local travel = rnd(0.42, 0.58)
		local land = ArtKit.inDisc(base, R * 1.3)
		local start = inRift(15 * 0.7)
		join(c, t0, travel, function(skip)
			meteor(c, {
				from = start,
				to = land,
				travel = travel,
				size = rnd(1.6, 2.8),
				tail = 0.9,
				puffs = 0.06,
				smoke = 0.12,
			}, skip)
		end)
		at(c, t0 + travel, function()
			miniImpact(c, land)
		end)
	end
	-- the rift flares as it lets go of the first one
	at(c, hitT, function()
		ArtKit.ring(c, {
			at = riftAt + normal * 0.5,
			up = normal,
			r0 = 15,
			r1 = 24,
			life = 0.4,
			color = LILAC,
			toColor = VIOLET,
			height = 1,
			t0 = 0.12,
		})
		starburst(c, riftAt + normal * 1.5, 12, 18, 1, 0.35)
	end)
	-- the rift shuts with a lilac flash; motes drift over the craters
	at(c, lastLand + 0.25, function()
		starburst(c, riftAt + normal * 1.5, 10, 14, 0.8, 0.3)
		local nextAt = 0
		run(c, 1.8, function(e)
			if e < nextAt then
				return
			end
			nextAt = e + 0.12 / math.max(FX.quality(), 0.35)
			motes(c, ArtKit.inDisc(base, R) + UP * 1, 1, 0.5, 3, 2, 0.9)
		end)
	end)
end

-- ------------------------------------------------------------------ C: Gravity Well

type Seed = { a: number, r0: number, s: number, name: string }

type Orbiter = {
	rock: Handle,
	tail: Handle,
	a: number,
	r0: number,
	w0: number,
	born: number,
	fall: number,
	h0: number,
	s: number,
	done: boolean,
}

local function gravityWell(c: Ctx)
	local spec = c.spec
	local hitT = spec.hitAt
	local pulses = ArtKit.pulses(spec)
	local fwd, right = ArtKit.basis(c)
	local g = ArtKit.ground(c, ArtKit.center(c) + UP * 3)
	local base = g.pos
	local lift = 5
	local H = base + UP * lift
	local R = spec.radius
	-- the disc tilts toward the caster's camera so it reads as an ellipse from behind
	local normal = (UP - fwd * 0.38).Unit
	local du = right
	local dw = normal:Cross(du).Unit
	local burstT = pulses[#pulses] + 0.85
	local well = burstT - hitT
	-- the loose rocks that tremble up during the charge are the first the hole drags in (where they hang is the
	-- first point of their spiral)
	local seeds: { Seed } = {}
	for i = 1, ArtKit.n(c, 6, base, 2) do
		table.insert(seeds, {
			a = i / 6 * math.pi * 2 + rnd(0, 0.6),
			r0 = rnd(8, 15),
			s = rnd(0.8, 1.5),
			name = ROCKS[(i % 3) + 1],
		})
	end
	local seedLift = 2 - lift
	local function seedAt(sd: Seed): Vector3
		return H + (du * math.cos(sd.a) + dw * math.sin(sd.a)) * sd.r0 + UP * seedLift
	end
	ArtKit.charge(c, { color = RAW_VIOLET, seconds = hitT, strength = 0.55 })
	-- a tiny black singularity with a lilac ring spinning in the open palm
	at(c, 0, function()
		local hp = ArtKit.part(c, "RightHand")
		if not hp or not ArtKit.seen(c, hp.Position) then
			return
		end
		local span = math.max(0.05, hitT - c.late + 0.08)
		local L = span + 0.2
		local ball = hold("ball", hp.CFrame, Vector3.one * 0.2, BLACK, 0, L)
		local ring = hold(piece("ak_torus", "ring"), hp.CFrame, Vector3.one * 0.2, LILAC, 0.05, L)
		local glow = hold("ball", hp.CFrame, Vector3.one * 0.5, VIOLET, 0.75, L)
		local done = false
		run(c, span + 0.1, function(e)
			if done then
				return
			end
			if e >= span or not hp.Parent then
				done = true
				release({ ball, ring, glow })
				return
			end
			local k = e / span
			local p = hp.Position + fwd * 0.7
			put(ball, CFrame.new(p), Vector3.one * (0.3 + 0.6 * k))
			put(
				ring,
				ArtKit.along(p, toCam(p, -fwd)) * CFrame.Angles(0, e * 9, 0),
				Vector3.new(1.4 + 1.4 * k, 0.14, 1.4 + 1.4 * k)
			)
			put(glow, CFrame.new(p), Vector3.one * (1.2 + 2.6 * k))
		end)
	end)
	-- over the aim space starts to warp: a violet ripple spreads on the ground (it stays until the burst), motes
	-- begin circling, loose rocks tremble up out of the ground
	join(c, 0.02, burstT + 1.6, function(skip)
		if not ArtKit.seen(c, base) then
			return
		end
		local life = burstT + 1.6 - 0.02 - skip
		local ripple = hold(
			piece("ak_ripple", "ring_thin"),
			FX.onGround(g),
			Vector3.one,
			VIOLET,
			0.6,
			life + 0.25
		)
		local done = false
		run(c, life + 0.1, function(e)
			if done then
				return
			end
			if e >= life then
				done = true
				FX.release(ripple)
				return
			end
			local te = e + skip + 0.02
			local rr = R * math.clamp(0.25 + te / 0.3 * 0.75, 0.25, 1)
			local pulse = 0
			for _, pt in pulses do
				local d = te - pt
				if d >= 0 and d < 0.25 then
					pulse = math.max(pulse, 1 - d / 0.25)
				end
			end
			local fade = math.clamp((te - burstT) / 1.6, 0, 1)
			rr *= 1 - 0.12 * pulse
			put(
				ripple,
				FX.onGround(g) * CFrame.new(0, 0.15, 0) * CFrame.Angles(0, -te * 0.9, 0),
				Vector3.new(rr * 2, 0.4, rr * 2),
				VIOLET:Lerp(LILAC, pulse),
				0.86 - 0.12 * pulse + 0.14 * fade
			)
		end)
	end)
	at(c, 0.05, function()
		if not ArtKit.seen(c, base) then
			return
		end
		motes(c, H, 10, 7, 4, 0.9, 0.2)
		local mat, col = stone(g)
		for _, sd in seeds do
			local top = seedAt(sd)
			local gg = ArtKit.ground(c, top + UP * 3)
			local s = sd.s
			local rot = randomRot()
			FX.mesh(sd.name, {
				cf = CFrame.new(gg.pos - UP * (s * 0.4)) * rot,
				toCF = CFrame.new(top) * rot * CFrame.Angles(0.6, 0.4, 0),
				size = Vector3.one * s,
				color = col,
				material = mat,
				t = 0,
				toT = 0,
				life = math.max(0.06, hitT - 0.05 - c.late),
				ease = "out",
			})
		end
	end)
	-- the hole opens on the hit frame and holds until the burst
	join(c, hitT, well, function(skip)
		if not ArtKit.seen(c, H) then
			return
		end
		local life = well - skip
		local L = life + 0.25
		local horizon = hold("ball", CFrame.new(H), Vector3.one * 0.1, BLACK, 0, L)
		local photon =
			hold(piece("ak_torus", "ring"), CFrame.new(H), Vector3.one * 0.1, WHITE, 0, L)
		local halo =
			hold(piece("ak_torus", "ring"), CFrame.new(H), Vector3.one * 0.1, ORANGE, 0.25, L)
		local disc = {
			hold(piece("ak_torus_fat", "ring"), CFrame.new(H), Vector3.one * 0.1, STAR, 0, L),
			hold(piece("ak_torus_fat", "ring"), CFrame.new(H), Vector3.one * 0.1, ORANGE, 0.12, L),
			hold(piece("ak_torus_fat", "ring"), CFrame.new(H), Vector3.one * 0.1, VIOLET, 0.4, L),
		}
		local jetUp = hold("streak", CFrame.new(H), Vector3.one * 0.1, WHITE, 0, L)
		local jetUpGlow = hold("streak", CFrame.new(H), Vector3.one * 0.1, LILAC, 0.45, L)
		local jetDown = hold("streak", CFrame.new(H), Vector3.one * 0.1, WHITE, 0, L)
		local jetDownGlow = hold("streak", CFrame.new(H), Vector3.one * 0.1, LILAC, 0.45, L)
		local lens = hold(
			piece("ak_torus_fat", "ring"),
			CFrame.new(H),
			Vector3.one * 0.1,
			LILAC,
			0.5,
			L,
			Enum.Material.Glass
		)
		local aura = hold("orb", CFrame.new(H), Vector3.one * 0.1, VIOLET, 0.94, L)
		-- light swallowed round the hole: two see-through black discs facing the viewer behind the whole disc
		-- (darkness behind it, not glow; spheres round it would dim the photon ring and disc too)
		local shade = {
			hold(
				"orb",
				CFrame.new(H),
				Vector3.one * 0.1,
				BLACK,
				0.55,
				L,
				Enum.Material.SmoothPlastic
			),
			hold(
				"orb",
				CFrame.new(H),
				Vector3.one * 0.1,
				BLACK,
				0.8,
				L,
				Enum.Material.SmoothPlastic
			),
		}
		-- streams of plasma spiralling in through the disc, faster as they close
		local streams: { RiftArm } = {}
		for i = 1, ArtKit.n(c, 14, H, 6) do
			table.insert(streams, {
				h = hold(
					"streak",
					CFrame.new(H),
					Vector3.one * 0.1,
					if i % 3 == 0 then STAR else GOLD,
					0.1,
					L
				),
				a = math.random() * math.pi * 2,
				r = rnd(4, 11),
				w = rnd(1.5, 2.5),
			})
		end
		local all = {
			horizon,
			photon,
			halo,
			disc[1],
			disc[2],
			disc[3],
			jetUp,
			jetUpGlow,
			jetDown,
			jetDownGlow,
			lens,
			aura,
			shade[1],
			shade[2],
		}
		for _, st in streams do
			table.insert(all, st.h)
		end
		local funnel: Handle? = nil
		if ArtKit.has("ak_funnel") then
			local fh = hold("ak_funnel", CFrame.new(H), Vector3.one * 0.1, VIOLET, 0.78, L)
			funnel = fh
			table.insert(all, fh)
		end
		local arcs: { Handle } = {}
		if ArtKit.has("ak_arc") then
			for _ = 1, 2 do
				local ah = hold("ak_arc", CFrame.new(H), Vector3.one * 0.1, GOLD, 0.1, L)
				table.insert(arcs, ah)
				table.insert(all, ah)
			end
		end
		ArtKit.light(H, RAW_VIOLET, 34, 3, life)
		if c.mine then
			ArtKit.bloom(0.55, 0.15, math.max(0, life - 0.4), 0.4)
		end
		local orbs: { Orbiter } = {}
		local mat, col = stone(g)
		local nextSpawn, nextDust, nextArc, nextPull = 0, 0, 0.12, 0.1
		local lastE = 0
		local seeded = false
		local done = false
		local function finish()
			if done then
				return
			end
			done = true
			release(all)
			for _, o in orbs do
				if not o.done then
					o.done = true
					FX.release(o.rock)
					FX.release(o.tail)
				end
			end
		end
		run(c, life + 0.1, function(e)
			if done then
				return
			end
			if e >= life then
				finish()
				return
			end
			local dt = math.max(0, e - lastE)
			lastE = e
			local te = e + skip
			local q = math.max(FX.quality(), 0.35)
			-- opens back-eased, swells on each pulse, sucked down to a third in its last 0.14 s
			local scale = backOut(math.clamp(te / 0.14, 0, 1))
			local toEnd = well - te
			if toEnd < 0.14 then
				scale *= 0.3 + 0.7 * math.max(0, toEnd / 0.14) ^ 2
			end
			local pulse = 0
			for _, pt in pulses do
				local d = (hitT + te) - pt
				if d >= 0 and d < 0.22 then
					pulse = math.max(pulse, 1 - d / 0.22)
				end
			end
			local view = toCam(H, -fwd)
			local hs = 5.6 * scale * (1 + 0.08 * pulse)
			put(horizon, CFrame.new(H), Vector3.one * math.max(0.1, hs))
			local face = ArtKit.along(H, view)
			put(
				photon,
				face,
				Vector3.new(hs * 1.22, 0.55 * scale, hs * 1.22),
				WHITE:Lerp(GOLD, 0.3 + 0.25 * math.sin(te * 20))
			)
			put(
				halo,
				face * CFrame.Angles(0, te * 2, 0),
				Vector3.new(hs * 1.85, 0.4 * scale, hs * 1.85),
				ORANGE:Lerp(VIOLET, 0.35),
				0.25 - 0.2 * pulse
			)
			local dcf = ArtKit.along(H, normal)
			local radii = { 4.6, 7, 10.5 }
			local heights = { 1.1, 0.9, 0.7 }
			local spins = { 3.4, 2.1, 1.2 }
			for i, h in disc do
				local d = radii[i] * 2 * scale * (1 + 0.1 * pulse)
				put(
					h,
					dcf * CFrame.Angles(0, te * spins[i], 0),
					Vector3.new(d, heights[i] * scale, d)
				)
			end
			local jl = 16 * scale * (0.9 + 0.12 * math.noise(te * 6, 1.3))
			local head = H + normal * (hs * 0.42)
			put(jetUp, streakCF(head, normal, jl), Vector3.new(0.9 * scale, jl, 0.9 * scale))
			put(
				jetUpGlow,
				streakCF(head, normal, jl * 1.1),
				Vector3.new(2.6 * scale, jl * 1.1, 2.6 * scale)
			)
			local down = math.min(jl, lift + 0.5)
			local headDown = H - normal * (hs * 0.42)
			put(
				jetDown,
				streakCF(headDown, -normal, down),
				Vector3.new(0.9 * scale, down, 0.9 * scale)
			)
			put(
				jetDownGlow,
				streakCF(headDown, -normal, down),
				Vector3.new(2.6 * scale, down, 2.6 * scale)
			)
			put(
				lens,
				face * CFrame.Angles(0, -te * 0.7, 0),
				Vector3.new(12 * scale, 2.6 * scale, 12 * scale)
			)
			put(aura, CFrame.new(H), Vector3.one * 13 * scale * (1 + 0.05 * pulse))
			local behind = ArtKit.along(H - view * 12, view)
			put(shade[1], behind, Vector3.new(hs * 4.8, 0.4, hs * 4.8))
			put(shade[2], behind * CFrame.new(0, -0.5, 0), Vector3.new(hs * 6.8, 0.4, hs * 6.8))
			for _, st in streams do
				st.a += st.w * dt * (14 / math.max(st.r, 2))
				st.r -= dt * 6
				if st.r < hs * 0.55 then
					st.r = rnd(8, 11.5)
				end
				local radial = du * math.cos(st.a) + dw * math.sin(st.a)
				local tan = -du * math.sin(st.a) + dw * math.cos(st.a)
				local len = math.clamp(st.w * 14 / math.max(st.r, 2) * 1.2, 1.2, 5.5) * scale
				put(
					st.h,
					streakCF(H + radial * (st.r * scale), -tan, len),
					Vector3.new(0.55 * scale, len, 0.55 * scale),
					GOLD:Lerp(STAR, math.clamp(1 - st.r / 11, 0, 1))
				)
			end
			if funnel then
				put(
					funnel,
					CFrame.new(base + UP * (lift * 0.5)) * CFrame.Angles(math.pi, te * 2, 0),
					Vector3.new(R * 1.6 * scale, lift, R * 1.6 * scale)
				)
			end
			for i, ah in arcs do
				local sign = if i == 1 then 1 else -1
				local camUp = (UP - view * view:Dot(UP))
				camUp = if camUp.Magnitude > 1e-3 then camUp.Unit else UP
				local w = hs * 2.6
				local hgt = hs * 1.15
				local center = H + camUp * (sign * hgt * 0.5)
				local cf = CFrame.lookAt(center, center + view, camUp)
				if sign < 0 then
					cf *= CFrame.Angles(0, 0, math.pi)
				end
				put(
					ah,
					cf,
					Vector3.new(w, hgt, 0.9 * scale),
					GOLD:Lerp(ORANGE, 0.3 + 0.3 * math.sin(te * 9))
				)
			end
			-- rocks torn off the ground spiral in faster and faster, rise into the disc, heat up and are eaten (the
			-- ones that trembled up during the charge first)
			if not seeded then
				seeded = true
				if skip < 0.1 then
					for _, sd in seeds do
						table.insert(orbs, {
							rock = hold(
								sd.name,
								CFrame.new(seedAt(sd)),
								Vector3.one * sd.s,
								col,
								0,
								1.6,
								mat
							),
							tail = hold("streak", CFrame.new(H), Vector3.one * 0.1, GOLD, 1, 1.6),
							a = sd.a,
							r0 = sd.r0,
							w0 = rnd(1.2, 1.8),
							born = te,
							fall = rnd(0.5, 0.75),
							h0 = seedLift,
							s = sd.s,
							done = false,
						})
					end
				end
			end
			if te >= nextSpawn and toEnd > 0.3 then
				nextSpawn = te + 0.045 / q
				local s = rnd(0.6, 1.5)
				local o: Orbiter = {
					rock = hold(
						ROCKS[math.random(1, 3)],
						CFrame.new(H),
						Vector3.one * s,
						col,
						0,
						1.6,
						mat
					),
					tail = hold("streak", CFrame.new(H), Vector3.one * 0.1, GOLD, 1, 1.6),
					a = math.random() * math.pi * 2,
					r0 = rnd(12, 18),
					w0 = rnd(1.0, 1.8),
					born = te,
					fall = rnd(0.55, 0.85),
					h0 = -(lift - 0.5),
					s = s,
					done = false,
				}
				table.insert(orbs, o)
			end
			for _, o in orbs do
				if not o.done then
					local age = te - o.born
					local k = math.clamp(age / o.fall, 0, 1)
					local rr = o.r0 * (1 - k) ^ 1.25
					local omega = math.min(14, o.w0 * (o.r0 / math.max(rr, 1.5)) ^ 0.9)
					o.a += omega * dt
					local hgt = o.h0 * (1 - k) ^ 2
					local radial = du * math.cos(o.a) + dw * math.sin(o.a)
					local pos = H + radial * rr + UP * hgt
					if rr < hs * 0.52 or k >= 1 then
						o.done = true
						FX.release(o.rock)
						FX.release(o.tail)
						FX.mesh("ball", {
							cf = CFrame.new(pos),
							size = Vector3.one * 1.8,
							toSize = Vector3.one * 0.3,
							color = WHITE,
							toColor = GOLD,
							t = 0,
							toT = 1,
							life = 0.12,
						})
					else
						put(
							o.rock,
							CFrame.new(pos) * CFrame.Angles(age * 5, age * 3, 0),
							Vector3.one * o.s
						)
						if rr < 9 then
							local tan = -du * math.sin(o.a) + dw * math.cos(o.a)
							local len = math.clamp(omega * rr * 0.07, 0.6, 6)
							put(
								o.tail,
								streakCF(pos, -tan, len),
								Vector3.new(o.s * 0.9, len, o.s * 0.9),
								GOLD:Lerp(ORANGE, rr / 9),
								0.25
							)
						end
					end
				end
			end
			-- space itself is dragged in: thin violet rings keep closing on the hole over the ground
			if te >= nextPull and toEnd > 0.25 then
				nextPull = te + 0.16 / q
				ArtKit.ring(c, {
					at = base + UP * 0.25,
					r0 = R,
					r1 = 2.5,
					life = 0.42,
					color = VIOLET,
					toColor = LILAC,
					height = 0.35,
					t0 = 0.35,
					ease = "in",
				})
			end
			-- dust streams in along the ground
			if te >= nextDust and toEnd > 0.2 then
				nextDust = te + 0.08 / q
				local p = ArtKit.onCircle(base, rnd(14, 18), math.random() * math.pi * 2) + UP * 0.6
				local inward = Vector3.new(base.X - p.X, 0, base.Z - p.Z)
				if inward.Magnitude > 1e-3 then
					FX.emit(
						CFrame.lookAt(p, p + inward.Unit) * CFrame.Angles(-math.pi / 2, 0, 0),
						DUST_IN,
						{ count = 1, color = dustOf(g), scale = 1.2 }
					)
				end
			end
			-- violet arcs crackle round the photon ring
			if te >= nextArc and toEnd > 0.15 then
				nextArc = te + 0.16 / q
				local a0 = math.random() * math.pi * 2
				local side = face.RightVector * math.cos(a0) + face.LookVector * math.sin(a0)
				local p0 = H + side * (hs * 0.62)
				local p1 = H + (side + VolumeFX.dir() * 0.5).Unit * (hs * rnd(1.3, 1.9))
				ArtKit.bolt(c, p0, p1, {
					width = 0.26,
					color = VIOLET,
					core = LILAC,
					life = 0.16,
					jag = 0.25,
					flicker = 2,
				})
			end
		end)
		later(life + 0.2, finish)
	end)
	-- each pulse: rings collapse inward on the ground and round the hole, the core flashes, arcs crack off it
	for i, t in pulses do
		at(c, t, function()
			if not ArtKit.seen(c, H) then
				return
			end
			if i == 1 then
				ArtKit.punch(c, H, "heavy", RAW_VIOLET)
			else
				ArtKit.punch(c, H, "skill", RAW_VIOLET)
			end
			ArtKit.ring(c, {
				at = base + UP * 0.3,
				r0 = R + 2,
				r1 = 2,
				life = 0.34,
				color = VIOLET,
				toColor = LILAC,
				height = 0.9,
				t0 = 0.12,
				ease = "in",
				fat = true,
			})
			ArtKit.ring(c, {
				at = H,
				up = toCam(H, -fwd),
				r0 = 7,
				r1 = 2.5,
				life = 0.3,
				color = VIOLET,
				toColor = LILAC,
				height = 0.5,
				t0 = 0.05,
				ease = "in",
			})
			FX.mesh("ball", {
				cf = CFrame.new(H),
				size = Vector3.one * 2,
				toSize = Vector3.one * 6,
				color = WHITE,
				toColor = LILAC,
				t = 0.2,
				toT = 1,
				life = 0.14,
				ease = "expo",
			})
			for _ = 1, 3 do
				local d = VolumeFX.dir()
				ArtKit.bolt(c, H + d * 3, H + d * rnd(8, 12), {
					width = 0.34,
					color = VIOLET,
					core = WHITE,
					life = 0.2,
					jag = 0.25,
					flicker = 2,
					glow = false,
				})
			end
		end)
	end
	-- the burst: what it ate is spat back out
	at(c, burstT, function()
		if not ArtKit.seen(c, H) then
			return
		end
		ArtKit.punch(c, H, "skill", RAW_VIOLET)
		flare(c, H, 12, 0.45, nil, true)
		ArtKit.ring(c, {
			at = base + UP * 0.3,
			r0 = 2,
			r1 = 24,
			life = 0.7,
			color = VIOLET,
			toColor = LILAC,
			height = 1.4,
			t0 = 0.05,
			fat = true,
		})
		ArtKit.ring(c, {
			at = H,
			up = toCam(H, -fwd),
			r0 = 2,
			r1 = 11,
			life = 0.45,
			color = LILAC,
			toColor = VIOLET,
			height = 0.7,
			t0 = 0.02,
		})
		starburst(c, H, 10, 12, 0.8, 0.4)
		fragments(c, H, 8, { size = 0.9, speed = 32, up = 0.3, spread = 1.2, burn = 1.2 })
		groundRocks(c, g, H, UP, 26, 10, 0.8, 1.1)
		motes(c, H, 30, 3, 16, 1.8, 0.5)
		ArtKit.crater(c, g, 6, { glow = VIOLET, scorch = SCORCH, rocks = 8, life = 3 })
		ArtKit.light(H, RAW_LILAC, 36, 5, 0.5)
		dust(c, g, 12, 0.5)
	end)
	-- the aftermath: stardust floats up off the dented ground and twinkles
	at(c, burstT + 0.15, function()
		local nextAt = 0
		run(c, 2, function(e)
			if e < nextAt then
				return
			end
			nextAt = e + 0.1 / math.max(FX.quality(), 0.35)
			motes(c, ArtKit.inDisc(base, R * 0.8) + UP * 0.6, 1, 0.5, 2.5, 2.2, 0.95)
		end)
	end)
end

-- ------------------------------------------------------------------ V: Starfall

type SkyStar = { h: Handle, p: Vector3, s: number, on: number, off: number, seed: number }

-- Stars come out across the sky ahead of the caster and twinkle until `life`.
local function starField(c: Ctx, eye: Vector3, fwd: Vector3, right: Vector3, life: number)
	local n = ArtKit.n(c, 46, eye, 10)
	if n <= 0 then
		return
	end
	local L = life + 0.25
	local list: { SkyStar } = {}
	for _ = 1, n do
		local yaw = math.rad(rnd(-55, 55))
		local pitch = math.rad(rnd(5, 27))
		local dir = (fwd * math.cos(yaw) + right * math.sin(yaw)) * math.cos(pitch)
			+ UP * math.sin(pitch)
		local dist = rnd(150, 260)
		local p = eye + dir * dist
		local roll = math.random()
		local col = if roll < 0.3 then LILAC elseif roll < 0.6 then WHITE else STAR
		table.insert(list, {
			h = hold("ball", CFrame.new(p), Vector3.one * 0.1, col, 1, L),
			p = p,
			s = dist * rnd(0.0055, 0.011),
			on = rnd(0, 0.6),
			off = life - rnd(0.1, 0.8),
			seed = math.random() * 100,
		})
	end
	local done = false
	run(c, life + 0.1, function(e)
		if done then
			return
		end
		if e >= life then
			done = true
			for _, st in list do
				FX.release(st.h)
			end
			return
		end
		for _, st in list do
			local a = math.clamp((e - st.on) / 0.35, 0, 1) * math.clamp((st.off - e) / 0.5, 0, 1)
			local tw = 0.55 + 0.45 * math.noise(st.seed, e * 4)
			put(
				st.h,
				CFrame.new(st.p),
				Vector3.one * math.max(0.05, st.s * (0.5 + 0.7 * tw) * a),
				nil,
				1 - a * 0.95
			)
		end
	end)
end

-- Starfall's landing: the biggest blast in the game.
local function starImpact(c: Ctx, g: Ground, fwd: Vector3)
	local G = g.pos
	ArtKit.punch(c, G, "ultimate", RAW_ORANGE)
	if not ArtKit.seen(c, G) then
		return
	end
	flare(c, G + UP * 8, 44, 0.6)
	shaft(c, G, 120, 7, 0.45)
	starburst(c, G + UP * 3, 12, 34, 2.2, 0.5, true)
	crackle(c, G, 24, 1.4, 0.15, 0.9)
	-- the fireball: a hemisphere of fire boiling up and out of the crater (volumes, not a see-through dome)
	for _ = 1, ArtKit.n(c, 26, G, 10) do
		local d = VolumeFX.dir(0.55)
		VolumeFX.puff({
			at = G + UP * 3 + d * 4,
			vel = d * rnd(30, 52),
			size = rnd(7, 11),
			toSize = rnd(15, 21),
			life = rnd(0.8, 1.2),
			colors = { STAR, GOLD, ORANGE, EMBER, NIGHT },
			alpha = { 0, 0.15, 0.32, 0.6, 1 },
			drag = 2.6,
			rise = 8,
			flicker = 0.12,
		})
	end
	ArtKit.ring(c, {
		at = G + UP * 0.5,
		r0 = 4,
		r1 = 50,
		life = 0.75,
		color = WHITE,
		toColor = GOLD,
		height = 3,
		t0 = 0.02,
		fat = true,
	})
	ArtKit.ring(c, {
		at = G + UP * 0.4,
		r0 = 3,
		r1 = 38,
		life = 0.95,
		color = ORANGE,
		toColor = EMBER,
		height = 2.4,
		t0 = 0.1,
		delay = 0.08,
		fat = true,
	})
	ArtKit.ring(c, {
		at = G + UP * 0.3,
		r0 = 2,
		r1 = 64,
		life = 1.3,
		color = VIOLET,
		toColor = NIGHT,
		height = 1.8,
		t0 = 0.1,
		delay = 0.15,
		fat = true,
	})
	ArtKit.ring(c, {
		at = G + UP * 10,
		up = toCam(G, -fwd),
		r0 = 6,
		r1 = 40,
		life = 0.7,
		color = GOLD,
		toColor = VIOLET,
		height = 2.2,
		t0 = 0.15,
		fat = true,
	})
	-- a ring of fire racing out across the ground
	local steps = 8
	for k = 1, steps do
		later((k - 1) * 0.06, function()
			local rr = 6 + 30 * (k / steps)
			local n = ArtKit.n(c, 3, G, 1)
			for _ = 1, n do
				local a = math.random() * math.pi * 2
				local radial = Vector3.new(math.cos(a), 0, math.sin(a))
				VolumeFX.puff({
					at = G + radial * rr + UP * 2,
					vel = radial * 14 + UP * rnd(6, 12),
					size = rnd(5, 7),
					toSize = rnd(8, 10),
					life = rnd(0.6, 0.9),
					colors = { STAR, GOLD, ORANGE, EMBER },
					alpha = { 0.1, 0.3, 0.55, 1 },
					rise = 5,
					drag = 2,
					flicker = 0.15,
				})
			end
		end)
	end
	fragments(
		c,
		G + UP * 4,
		18,
		{ size = 2.4, speed = 70, up = 1.4, spread = 0.9, grav = 120, burn = 2.5 }
	)
	groundRocks(c, g, G + UP * 1.5, UP, 55, 30, 1.8, 0.95)
	-- crust plates heaved up round the rim
	local mat, col = stone(g)
	local plate = piece("ak_crust", "slab_a")
	for i = 1, ArtKit.n(c, 8, G, 4) do
		local a = i / 8 * math.pi * 2 + rnd(0, 0.4)
		local p = ArtKit.onCircle(G, rnd(18, 22), a)
		local gg = ArtKit.ground(c, p + UP * 4)
		local out = Vector3.new(math.cos(a), 0, math.sin(a))
		local size = Vector3.new(rnd(5, 7), rnd(1.2, 1.8), rnd(4, 6))
		local tilt = CFrame.lookAt(gg.pos, gg.pos + out)
			* CFrame.Angles(math.rad(rnd(25, 45)), 0, rnd(-0.3, 0.3))
		local up = tilt + UP * (size.Y * 0.8)
		local down = tilt - UP * (size.Y * 1.6)
		FX.mesh(plate, {
			cf = down,
			toCF = up,
			size = size,
			color = col,
			material = mat,
			t = 0,
			toT = 0,
			life = 0.16,
			ease = "back",
		})
		later(0.14, function()
			FX.mesh(plate, {
				cf = up,
				toCF = down,
				size = size,
				color = col,
				material = mat,
				t = 0,
				toT = 0.2,
				fadeAt = 0.85,
				life = 5.5,
				ease = "in",
			})
		end)
	end
	ArtKit.crater(c, g, 20, { glow = ORANGE, scorch = SCORCH, rocks = 16, life = 7 })
	cooling(c, FX.onGround(g) + g.normal * 0.15, Vector3.new(18, 0.7, 18), 6.5, 0)
	-- the meteorite itself, half buried in the crater, cooling
	local rockName = piece("ak_meteor", "rock_c")
	local rot = CFrame.Angles(rnd(-0.4, 0.4), rnd(0, 6.28), rnd(-0.4, 0.4))
	local rest = CFrame.new(G + UP * 2) * rot
	FX.mesh(rockName, {
		cf = rest,
		size = Vector3.one * 13,
		color = ROCK,
		material = BASALT,
		t = 0,
		toT = 0,
		life = 6.4,
	})
	later(6.35, function()
		FX.mesh(rockName, {
			cf = rest,
			toCF = rest - UP * 9,
			size = Vector3.one * 13,
			color = ROCK,
			material = BASALT,
			t = 0,
			toT = 0.4,
			fadeAt = 0.6,
			life = 1,
			ease = "in",
		})
	end)
	FX.mesh(rockName, {
		cf = rest,
		size = Vector3.one * 13.6,
		color = GOLD,
		toColor = VIOLET,
		t = 0.3,
		toT = 1,
		fadeAt = 0.1,
		life = 5,
	})
	dust(c, g, 40, 0.7)
	motes(c, G + UP * 6, 40, 10, 22, 2.2, 0.6)
	ArtKit.light(G + UP * 10, RAW_GOLD, 60, 8, 1.4)
	smoke(c, G + UP * 4, 6, 4.5, CAP)
end

-- The second hit: a mushroom cloud boils up out of the crater.
local function mushroom(c: Ctx, g: Ground)
	local G = g.pos
	ArtKit.punch(c, G, "heavy", RAW_ORANGE)
	if not ArtKit.seen(c, G) then
		return
	end
	local nextAt = 0
	run(c, 0.5, function(e)
		if e < nextAt then
			return
		end
		nextAt = e + 0.022 / math.max(FX.quality(), 0.35)
		local p = ArtKit.inDisc(G, 4.5) + UP * 3
		local radial = Vector3.new(p.X - G.X, 0, p.Z - G.Z)
		radial = if radial.Magnitude > 1e-3 then radial.Unit else Vector3.zero
		VolumeFX.puff({
			at = p,
			vel = UP * rnd(58, 78) + radial * rnd(2, 5),
			size = rnd(7, 10),
			toSize = rnd(13, 17),
			life = rnd(1.25, 1.65),
			colors = { STAR, GOLD, ORANGE, EMBER, NIGHT },
			alpha = { 0.1, 0.25, 0.4, 0.7, 1 },
			drag = 1.55,
			flicker = 0.15,
		})
	end)
	later(0.35, function()
		local n = ArtKit.n(c, 14, G, 5)
		for i = 1, n do
			local a = i / n * math.pi * 2 + rnd(0, 0.4)
			local radial = Vector3.new(math.cos(a), 0, math.sin(a))
			local p = G + UP * rnd(40, 48) + radial * rnd(8, 15)
			VolumeFX.puff({
				at = p,
				vel = radial * rnd(4, 8) + UP * rnd(2, 5),
				size = rnd(10, 13),
				toSize = rnd(18, 23),
				life = rnd(2.4, 3.2),
				colors = { GOLD, ORANGE, EMBER, NIGHT },
				alpha = { 0.2, 0.35, 0.6, 1 },
				drag = 0.7,
				flicker = 0.1,
			})
		end
		for i = 1, ArtKit.n(c, 16, G, 6) do
			local a = i / 16 * math.pi * 2
			local p = G + UP * rnd(42, 52) + Vector3.new(math.cos(a), 0, math.sin(a)) * rnd(6, 18)
			FX.emit(CFrame.new(p), CAP, { count = 1, color = SMOKE_RAMP, scale = 2.6 })
		end
		for _, hgt in { 12, 22, 32 } do
			smoke(c, G + UP * hgt, 2, 2.4, CAP)
		end
	end)
	ArtKit.ring(c, {
		at = G + UP * 24,
		r0 = 6,
		r1 = 26,
		life = 1.3,
		color = WHITE,
		toColor = LILAC,
		height = 1.4,
		t0 = 0.4,
	})
	ArtKit.ring(c, {
		at = G + UP * 0.6,
		r0 = 4,
		r1 = 80,
		life = 1.7,
		color = VIOLET,
		toColor = LILAC,
		height = 2.2,
		t0 = 0.3,
		fat = true,
	})
end

local function starfall(c: Ctx)
	local spec = c.spec
	local hitT = spec.hitAt
	local delay = math.max(spec.delay, 0.3)
	local pulses = ArtKit.pulses(spec)
	local landT = pulses[1] or (hitT + delay)
	local secondT = pulses[2] or (landT + 0.2)
	local fwd, right = ArtKit.basis(c)
	local g = ArtKit.ground(c, ArtKit.center(c) + UP * 3)
	local G = g.pos
	local root = ArtKit.root(c)
	local from = if root then root.Position else c.point
	local eye = from - fwd * 12 + UP * 4
	-- far beyond the aim, off to the right and high: from the camera behind it sits in the upper sky and comes down
	-- the whole way in frame (the old one fell from straight above, in view only its last 0.2 s)
	local S = G + fwd * 190 + right * 50 + UP * 75
	local normal = (eye - S).Unit
	local SIZE = 26
	local D = (G - S).Unit
	ArtKit.charge(c, { color = RAW_VIOLET, seconds = hitT, strength = 1 })
	at(c, 0, function()
		ArtKit.dim(c, DIM, landT - 0.15, 0.55)
	end)
	join(c, 0.05, 3.4, function(skip)
		starField(c, eye, fwd, right, 3.4 - skip)
	end)
	join(c, 0.1, 2.9, function(skip)
		rift(c, {
			at = S,
			normal = normal,
			radius = 30,
			life = 2.9 - skip,
			openFor = 0.7,
			closeFor = 0.5,
			arcs = 0.12,
		})
	end)
	-- the meteor's dark shape swells in the rift, its leading face beginning to glow
	join(c, 0.35, hitT - 0.35, function(skip)
		if not ArtKit.seen(c, S) then
			return
		end
		local span = hitT - 0.35
		local life = span - skip
		local L = life + 0.2
		local name = piece("ak_meteor", "rock_c")
		local rot = randomRot()
		local rock = hold(name, CFrame.new(S), Vector3.one, ROCK, 0, L, BASALT)
		local cap = hold("ball", CFrame.new(S), Vector3.one, GOLD, 0.9, L)
		local done = false
		run(c, life + 0.1, function(e)
			if done then
				return
			end
			if e >= life then
				done = true
				release({ rock, cap })
				return
			end
			local k = (e + skip) / span
			local s = 6 + (SIZE - 6) * k ^ 1.3
			local p = S + normal * (1 + s * 0.1)
			put(rock, CFrame.new(p) * rot * CFrame.Angles(0, e * 0.4, 0), Vector3.one * s)
			put(
				cap,
				CFrame.new(p + D * (s * 0.42)),
				Vector3.one * s * 0.26,
				GOLD:Lerp(STAR, k),
				0.92 - 0.65 * k * k
			)
		end)
	end)
	-- a white-hot orb gathers between the raised hands, motes orbiting it
	join(c, 0.1, hitT - 0.1, function(skip)
		local p0 = ArtKit.hands(c)
		if not ArtKit.seen(c, p0) then
			return
		end
		local span = hitT - 0.1
		local life = span - skip
		local L = life + 0.2
		local orb = hold("ball", CFrame.new(p0), Vector3.one * 0.5, WHITE, 0.05, L)
		local halo = hold("ball", CFrame.new(p0), Vector3.one, VIOLET, 0.75, L)
		local ring = hold(piece("ak_torus", "ring"), CFrame.new(p0), Vector3.one, LILAC, 0.1, L)
		local done = false
		run(c, life + 0.1, function(e)
			if done then
				return
			end
			if e >= life then
				done = true
				release({ orb, halo, ring })
				return
			end
			local k = (e + skip) / span
			local p = ArtKit.hands(c) + UP * 0.8
			local s = 0.6 + 2.2 * k
			put(orb, CFrame.new(p), Vector3.one * s * (1 + 0.08 * math.sin(e * 40)))
			put(halo, CFrame.new(p), Vector3.one * s * 2.4)
			put(
				ring,
				ArtKit.along(p, toCam(p, -fwd)) * CFrame.Angles(0, e * 6, 0),
				Vector3.new(s * 2.2, 0.2 + 0.1 * k, s * 2.2)
			)
		end)
		gather(c, function()
			return ArtKit.hands(c) + UP * 0.8
		end, life, 8, 5, 0.4)
	end)
	-- the impact site lights up as it comes: a gold ring, an inner ring, a glowing crack pattern, the ground lit orange
	at(c, 0.15, function()
		if not ArtKit.seen(c, G) then
			return
		end
		local life = math.max(0.1, landT - 0.15 - math.max(0, c.late - 0.15))
		local onG = FX.onGround(g)
		FX.mesh(piece("ak_torus", "ring"), {
			cf = onG + UP * 0.25,
			size = Vector3.new(44, 0.5, 44),
			color = GOLD,
			toColor = ORANGE,
			t = 0.85,
			toT = 0.2,
			life = life,
			spin = 0.5,
		})
		FX.mesh(piece("ak_torus", "ring"), {
			cf = onG + UP * 0.3,
			size = Vector3.new(22, 0.6, 22),
			color = ORANGE,
			toColor = GOLD,
			t = 0.9,
			toT = 0.35,
			life = life,
			spin = -0.8,
		})
		FX.mesh("orb", {
			cf = onG,
			size = Vector3.new(24, 0.5, 24),
			toSize = Vector3.new(42, 0.5, 42),
			color = ORANGE,
			toColor = GOLD,
			t = 0.95,
			toT = 0.5,
			life = life,
			ease = "in",
		})
		if ArtKit.has("ak_crack") then
			FX.mesh("ak_crack", {
				cf = onG + UP * 0.08,
				size = Vector3.new(34, 0.12, 34),
				color = ORANGE,
				toColor = STAR,
				t = 0.92,
				toT = 0.2,
				life = life,
			})
		else
			FX.mesh("decal", {
				tex = "crack",
				cf = onG,
				size = Vector3.new(34, 0.05, 34),
				color = ORANGE,
				toColor = STAR,
				glow = 2,
				t = 0.92,
				toT = 0.2,
				life = life,
			})
		end
	end)
	-- rocks round the site lift off the ground and hang there, then shoot up as the meteor arrives
	type Lifted = { p: Vector3, rot: CFrame, s: number, name: string }
	local lifted: { Lifted } = {}
	at(c, 0.2, function()
		if not ArtKit.seen(c, G) then
			return
		end
		local mat, col = stone(g)
		local life = math.max(0.1, landT - 0.3 - math.max(0, c.late - 0.2) - 0.2)
		for i = 1, ArtKit.n(c, 10, G, 4) do
			local p = ArtKit.onCircle(G, rnd(7, 21), i / 10 * math.pi * 2 + rnd(0, 0.5))
			local gg = ArtKit.ground(c, p + UP * 4)
			local s = rnd(0.9, 2.2)
			local rot = randomRot()
			local top = gg.pos + UP * rnd(1.5, 4)
			local name = ROCKS[(i % 3) + 1]
			FX.mesh(name, {
				cf = CFrame.new(gg.pos - UP * (s * 0.5)) * rot,
				toCF = CFrame.new(top) * rot * CFrame.Angles(rnd(-1, 1), rnd(-1, 1), 0),
				size = Vector3.one * s,
				color = col,
				material = mat,
				t = 0,
				toT = 0,
				life = life,
				ease = "out",
			})
			table.insert(lifted, { p = top, rot = rot, s = s, name = name })
		end
	end)
	at(c, landT - 0.3, function()
		local mat, col = stone(g)
		for _, lf in lifted do
			FX.mesh(lf.name, {
				cf = CFrame.new(lf.p) * lf.rot,
				size = Vector3.one * lf.s,
				color = col,
				material = mat,
				t = 0,
				toT = 1,
				fadeAt = 0.8,
				life = 1.3,
				vel = UP * rnd(26, 44) + VolumeFX.dir() * 6,
				grav = 110,
				tumble = VolumeFX.dir() * 6,
			})
		end
		dust(c, g, 26, 0.3)
	end)
	-- pre-flashes in the rift
	for _, t in { 0.66, 0.78, 0.88 } do
		at(c, t, function()
			ArtKit.ring(c, {
				at = S + normal * 0.5,
				up = normal,
				r0 = 28,
				r1 = 38,
				life = 0.22,
				color = LILAC,
				toColor = VIOLET,
				height = 2.5,
				t0 = 0.15,
			})
		end)
	end
	-- the release: the orb shoots up into the rift, the rift flashes and the meteor bursts through
	at(c, hitT, function()
		ArtKit.punch(c, from, "heavy", RAW_VIOLET)
		local hands = ArtKit.hands(c) + UP * 0.8
		local d = S - hands
		local len = math.min(60, d.Magnitude)
		if d.Magnitude > 1 then
			local dir = d.Unit
			FX.mesh("streak", {
				cf = streakCF(hands + dir * len, -dir, len),
				toCF = streakCF(S, -dir, len),
				size = Vector3.new(1.8, len, 1.8),
				color = WHITE,
				toColor = LILAC,
				t = 0,
				toT = 0.3,
				life = 0.16,
				ease = "in",
			})
			FX.mesh("streak", {
				cf = streakCF(hands + dir * len, -dir, len),
				toCF = streakCF(S, -dir, len),
				size = Vector3.new(4.5, len, 4.5),
				color = VIOLET,
				t = 0.5,
				toT = 0.7,
				life = 0.16,
				ease = "in",
			})
		end
		later(0.12, function()
			ArtKit.ring(c, {
				at = S + normal * 1,
				up = normal,
				r0 = 30,
				r1 = 50,
				life = 0.5,
				color = WHITE,
				toColor = LILAC,
				height = 3,
				t0 = 0.05,
				fat = true,
			})
			flare(c, S + normal * 2, 30, 0.4, LILAC)
		end)
	end)
	-- the fall: in frame the whole way
	join(c, hitT, delay, function(skip)
		meteor(c, {
			from = S,
			to = G + UP * (SIZE * 0.3),
			travel = delay,
			size = SIZE,
			tail = 1,
			puffs = 0.025,
			smoke = 0.05,
			frags = 0.08,
			big = true,
			accel = 0.7,
		}, skip)
	end)
	-- while it comes, stars fall all over the sky ahead, streaking down to the horizon and flashing where they land
	for _ = 1, ArtKit.n(c, 8, G, 3) do
		local t0 = rnd(0.45, landT - 0.3)
		local travel = rnd(0.5, 0.8)
		local start = S + right * rnd(-95, 95) + UP * rnd(-12, 28) + fwd * rnd(-40, 40)
		local far = G + fwd * rnd(45, 150) + right * rnd(-120, 120)
		local land = ArtKit.ground(c, far + UP * 30).pos
		join(c, t0, travel, function(skip)
			meteor(c, {
				from = start,
				to = land,
				travel = travel,
				size = rnd(2.5, 4),
				tail = 1.4,
				puffs = 0,
				smoke = 0.1,
			}, skip)
		end)
		at(c, t0 + travel, function()
			flare(c, land + UP * 2, 9, 0.45)
		end)
	end
	at(c, landT, function()
		starImpact(c, g, fwd)
	end)
	at(c, secondT, function()
		mushroom(c, g)
	end)
	-- the aftermath: smoke curls off the crater, stardust drifts over it
	at(c, secondT + 0.2, function()
		local nextSmoke, nextMote = 0, 0
		run(c, 4, function(e)
			local q = math.max(FX.quality(), 0.35)
			if e >= nextSmoke then
				nextSmoke = e + 0.3 / q
				smoke(c, ArtKit.inDisc(G, 7) + UP * 2, 1, 2.6)
			end
			if e >= nextMote and e < 2.6 then
				nextMote = e + 0.12 / q
				motes(c, ArtKit.inDisc(G, 18) + UP * 1, 1, 0.5, 3, 2.2, 0.9)
			end
		end)
	end)
end

-- ------------------------------------------------------------------ F: Orbit Rock

type Moon =
	{ rock: Handle, tail: Handle, tilt: CFrame, a: number, w: number, rad: number, s: number }

local function orbitRock(c: Ctx)
	local spec = c.spec
	local liftT = spec.hitAt
	local ride = ArtKit.ride(spec)
	-- rocks are pulled up out of the ground round the feet and wind in onto them; gravity tightens a ring there
	at(c, 0, function()
		local r = ArtKit.root(c)
		if not r or not ArtKit.seen(c, r.Position) then
			return
		end
		local g = ArtKit.ground(c, r.Position)
		local span = math.max(0.06, liftT - c.late)
		ArtKit.ring(c, {
			at = g.pos + UP * 0.2,
			r0 = 6.5,
			r1 = 1,
			life = span,
			color = VIOLET,
			toColor = LILAC,
			height = 0.6,
			t0 = 0.3,
			ease = "in",
		})
		gather(c, function()
			local rr = ArtKit.root(c)
			return if rr then rr.Position - UP * 3.2 else nil
		end, span, 9, 5, 0.75, 0.6)
		dust(c, g, 6, span)
	end)
	join(c, liftT, ride, function(skip)
		local r = ArtKit.root(c)
		if not r then
			return
		end
		local life = ride - skip
		local L = life + 0.3
		local rockName = piece("ak_meteor", "rock_c")
		local SIZE = Vector3.new(6.5, 2.6, 7.5)
		local OFF = -3.75
		local rockH = hold(rockName, r.CFrame, SIZE, ROCK, 0, L, BASALT)
		local belly = hold(rockName, r.CFrame, SIZE * 1.07, ORANGE, 0.35, L)
		local halo = hold(piece("ak_torus", "ring"), r.CFrame, Vector3.one, VIOLET, 0.45, L)
		local core = hold("streak", r.CFrame, Vector3.one, GOLD, 0.08, L)
		local sheath = hold("streak", r.CFrame, Vector3.one, VIOLET, 0.5, L)
		local all = { rockH, belly, halo, core, sheath }
		local moons: { Moon } = {}
		for i = 1, 3 do
			local m: Moon = {
				rock = hold(ROCKS[i], r.CFrame, Vector3.one, ROCK, 0, L, BASALT),
				tail = hold("streak", r.CFrame, Vector3.one, GOLD, 0.12, L),
				tilt = CFrame.Angles(rnd(-0.6, 0.6), rnd(0, 6.28), rnd(-0.6, 0.6)),
				a = i / 3 * math.pi * 2,
				w = rnd(2.2, 3) * (if i == 2 then -1 else 1),
				rad = rnd(5.6, 6.6),
				s = rnd(1.1, 1.5),
			}
			table.insert(moons, m)
			table.insert(all, m.rock)
			table.insert(all, m.tail)
		end
		-- lift-off: a burst on the ground
		if skip < 0.1 then
			local g = ArtKit.ground(c, r.Position)
			ArtKit.punch(c, r.Position, "skill", RAW_ORANGE)
			flare(c, g.pos + UP * 1.5, 7, 0.4)
			ArtKit.ring(c, {
				at = g.pos + UP * 0.3,
				r0 = 1.5,
				r1 = 8,
				life = 0.5,
				color = GOLD,
				toColor = ORANGE,
				height = 0.7,
				t0 = 0.08,
			})
			groundRocks(c, g, g.pos + UP * 0.5, UP, 24, 8, 0.6, 0.9)
			dust(c, g, 8, 0.45)
			motes(c, g.pos + UP * 1.5, 10, 2, 9, 1.2)
		end
		local prev = r.Position
		local vel = Vector3.zero
		local lastE = 0
		local sawFlight = false
		local nextPuff, nextSmoke, nextMote = 0, 0, 0
		local center = r.Position + UP * OFF
		local done = false
		local function finish(burst: boolean)
			if done then
				return
			end
			done = true
			release(all)
			if not burst then
				return
			end
			-- the rock cracks apart into burning fragments, the moons fly off
			flare(c, center, 7, 0.35)
			ArtKit.ring(c, {
				at = center,
				r0 = 2,
				r1 = 10,
				life = 0.45,
				color = GOLD,
				toColor = VIOLET,
				height = 0.8,
				t0 = 0.1,
			})
			fragments(c, center, 6, { size = 1.1, speed = 22, up = 0.3, spread = 1, burn = 1.2 })
			motes(c, center, 12, 2, 10, 1.2)
			for _, m in moons do
				chip(center + VolumeFX.dir() * 3, VolumeFX.dir(0.3) * 30, m.s, 1.2)
			end
		end
		run(c, life + 0.1, function(e)
			if done then
				return
			end
			local rr = ArtKit.root(c)
			if not rr or rr.Parent == nil then
				finish(false)
				return
			end
			if c.mine then
				-- on the caster's screen the ride ends with the flight (a stun, a root or a knockback ends it early)
				if rr:FindFirstChild("EB_Flight") then
					sawFlight = true
				elseif sawFlight and e > 0.2 then
					finish(true)
					return
				end
			end
			if e >= life then
				finish(true)
				return
			end
			local dt = math.max(e - lastE, 1e-3)
			lastE = e
			local pos = rr.Position
			local v = (pos - prev) / dt
			prev = pos
			if v.Magnitude > 250 then
				v = Vector3.zero
			end
			vel = vel:Lerp(v, math.min(1, dt * 8))
			local look = ArtKit.flat(rr.CFrame.LookVector)
			local side = look:Cross(UP)
			local bank = math.clamp(-vel:Dot(side) * 0.012, -0.35, 0.35)
			local bob = math.sin(e * 3.1) * 0.12
			center = pos + UP * (OFF + bob)
			local cf = CFrame.lookAt(center, center + look) * CFrame.Angles(math.rad(-6), 0, bank)
			put(rockH, cf, SIZE)
			put(
				belly,
				cf * CFrame.new(0, -0.22, 0),
				SIZE * 1.07,
				ORANGE:Lerp(GOLD, 0.5 + 0.5 * math.sin(e * 9))
			)
			put(
				halo,
				CFrame.new(center - UP * 1.6) * CFrame.Angles(0, e * 2.5, 0),
				Vector3.new(8.5, 0.4, 8.5)
			)
			-- plasma streams off the back along the flight, or straight down while it hovers
			local sp = vel.Magnitude
			-- (hovering, it streams back and down behind the rider, where the camera sees it, not straight down under
			-- the rock)
			local back = if sp > 4
				then (-vel / sp - UP * 0.35).Unit
				else (-look * 0.8 - UP * 0.6).Unit
			local tl = 5 + math.min(sp, 40) * 0.22
			local head = center + back * 2.2
			put(core, streakCF(head, back, tl), Vector3.new(2.2, tl, 2.2))
			put(sheath, streakCF(head, back, tl * 1.4), Vector3.new(3.6, tl * 1.4, 3.6))
			for _, m in moons do
				local a = m.a + m.w * e
				local lp = m.tilt * Vector3.new(math.cos(a) * m.rad, 0, math.sin(a) * m.rad)
				local p = center + lp
				local tan = m.tilt
					* Vector3.new(-math.sin(a), 0, math.cos(a))
					* (if m.w > 0 then 1 else -1)
				put(m.rock, CFrame.new(p) * CFrame.Angles(e * 4, e * 3, 0), Vector3.one * m.s)
				put(m.tail, streakCF(p, -tan, 4), Vector3.new(m.s * 0.95, 4, m.s * 0.95))
			end
			local q = math.max(FX.quality(), 0.35)
			if e >= nextPuff then
				nextPuff = e + 0.04 / q
				plasma(
					center + back * 2.6 + VolumeFX.dir() * 1.2,
					back * rnd(6, 10) + VolumeFX.dir() * 2,
					rnd(1.6, 2.4),
					rnd(0.35, 0.5),
					true,
					rnd(2.6, 3.4)
				)
			end
			if e >= nextSmoke then
				nextSmoke = e + 0.12 / q
				FX.emit(
					CFrame.new(center + back * 4),
					CONTRAIL,
					{ count = 1, color = SMOKE_RAMP, scale = 0.9 }
				)
			end
			if e >= nextMote then
				nextMote = e + 0.2 / q
				motes(c, center, 1, 3, 4, 1)
			end
		end)
		later(life + 0.25, function()
			finish(false)
		end)
	end)
end

-- ------------------------------------------------------------------ M1: meteor fists

type HitLook = { part: string, base: string, w: number, len: number, slam: boolean }

local M1: { HitLook } = {
	{ part = "LeftHand", base = "LeftUpperArm", w = 0.85, len = 5.5, slam = false },
	{ part = "RightHand", base = "RightUpperArm", w = 0.95, len = 6, slam = false },
	{ part = "RightHand", base = "RightUpperArm", w = 1, len = 4.5, slam = true },
}

-- The striking hand becomes a burning rock under a gold shell through the swing.
local function fistRock(c: Ctx, partName: string, from: number, to: number)
	at(c, from, function()
		local hp = ArtKit.part(c, partName)
		if not hp or not ArtKit.seen(c, hp.Position) then
			return
		end
		local span = to - math.max(from, c.late)
		if span < 0.03 then
			return
		end
		local name = piece("ak_meteor", "rock_c")
		local off = CFrame.new(0, -0.25, 0) * CFrame.Angles(0.4, 0.3, 0)
		FX.mesh(name, {
			follow = hp,
			cf = off,
			size = Vector3.one * 0.45,
			toSize = Vector3.one * 1.25,
			color = ROCK,
			material = BASALT,
			t = 0,
			toT = 0,
			life = span + 0.04,
			ease = "out",
		})
		FX.mesh(name, {
			follow = hp,
			cf = off,
			size = Vector3.one * 0.5,
			toSize = Vector3.one * 1.5,
			color = GOLD,
			toColor = STAR,
			t = 0.55,
			toT = 0.2,
			life = span + 0.04,
			ease = "out",
		})
		FX.mesh("ball", {
			follow = hp,
			cf = CFrame.new(0, -0.25, 0),
			size = Vector3.one * 0.8,
			toSize = Vector3.one * 2.4,
			color = ORANGE,
			toColor = VIOLET,
			t = 0.78,
			toT = 0.8,
			life = span + 0.06,
			ease = "out",
		})
	end)
end

local function m1(c: Ctx)
	local spec = c.spec
	local idx = spec.index
	local hitT = spec.hitAt
	local look = M1[idx]
	if look then
		fistRock(c, look.part, 0.03, hitT)
		tubeTrail(c, look.part, 0.02, hitT + 0.06, look.w)
	else
		fistRock(c, "LeftHand", 0.05, hitT)
		fistRock(c, "RightHand", 0.05, hitT)
		tubeTrail(c, "LeftHand", 0.04, hitT + 0.06, 0.85)
		tubeTrail(c, "RightHand", 0.04, hitT + 0.06, 0.85)
	end
	at(c, hitT, function()
		local r = ArtKit.root(c)
		if not r then
			return
		end
		local fwd = ArtKit.basis(c)
		local g = ArtKit.ground(c, r.Position)
		if look then
			local hp = ArtKit.part(c, look.part)
			local arm = ArtKit.part(c, look.base)
			local p = if hp then hp.Position else ArtKit.chest(c) + fwd * 2
			if not ArtKit.seen(c, p) then
				return
			end
			local d = if hp
					and arm
					and (p - arm.Position).Magnitude > 0.1
				then (p - arm.Position).Unit
				else fwd
			if d:Dot(fwd) < 0.2 then
				d = (d + fwd).Unit
			end
			ArtKit.punch(c, p, "light", RAW_ORANGE)
			lance(c, p + d * 0.2, d, look.len, look.w * 1.35, 0.3)
			flare(c, p + d * 1.5, 3.4, 0.28)
			ArtKit.ring(c, {
				at = p + d * 1.8,
				up = -d,
				r0 = 0.7,
				r1 = 3.4,
				life = 0.32,
				color = GOLD,
				toColor = VIOLET,
				height = 0.4,
				t0 = 0.05,
			})
			fragments(
				c,
				p + d * 1.2,
				3,
				{ size = 0.32, speed = 20, dir = d, spread = 0.6, up = 0.3, minor = true }
			)
			groundRocks(c, g, p + d * 1.5, (d + UP * 0.5).Unit, 16, 3, 0.4, 0.6, true)
			motes(c, p + d * 1.5, 6, 0.8, 8, 0.9)
			later(0.08, function()
				smoke(c, p + d * 1.6, 1, 0.9)
			end)
			if look.slam then
				-- the hammer lands: the ground cracks and glows where it points
				local gg = ArtKit.ground(c, Vector3.new(p.X, r.Position.Y, p.Z) + fwd * 1.6)
				ArtKit.crater(c, gg, 2.5, { glow = ORANGE, scorch = SCORCH, rocks = 5, life = 1.8 })
				ArtKit.ring(c, {
					at = gg.pos + UP * 0.25,
					r0 = 1,
					r1 = 7,
					life = 0.45,
					color = GOLD,
					toColor = VIOLET,
					height = 0.7,
					t0 = 0.05,
					fat = true,
				})
				groundRocks(c, gg, gg.pos + UP * 0.4, UP, 20, 6, 0.55, 0.8)
				dust(c, gg, 4, 0.35)
			end
		else
			-- the finisher: both palms throw a chunk of meteor down the line while the stamp cracks the ground
			local hands = ArtKit.hands(c)
			if not ArtKit.seen(c, hands) then
				return
			end
			ArtKit.punch(c, hands, "skill", RAW_ORANGE)
			lance(c, hands, fwd, 9, 2, 0.4)
			flare(c, hands + fwd * 2, 5, 0.35)
			ArtKit.ring(c, {
				at = hands + fwd * 2.4,
				up = -fwd,
				r0 = 1,
				r1 = 4.5,
				life = 0.36,
				color = GOLD,
				toColor = ORANGE,
				height = 0.45,
				t0 = 0.08,
			})
			local far = hands + fwd * 13 - UP * 2
			meteor(c, {
				from = hands + fwd * 1.5,
				to = far,
				travel = 0.15,
				size = 2.2,
				tail = 0.7,
				puffs = 0.02,
				smoke = 0,
			}, 0)
			later(0.15, function()
				flare(c, far, 6, 0.38)
				ArtKit.ring(c, {
					at = far,
					up = -fwd,
					r0 = 2,
					r1 = 9,
					life = 0.45,
					color = GOLD,
					toColor = VIOLET,
					height = 0.8,
					t0 = 0.05,
				})
				fragments(
					c,
					far,
					6,
					{ size = 0.6, speed = 26, dir = fwd, spread = 0.9, up = 0.6, burn = 1 }
				)
				local gf = ArtKit.ground(c, far)
				groundRocks(c, gf, gf.pos + UP * 0.6, UP, 22, 6, 0.6, 0.8)
				ArtKit.crater(c, gf, 3, { glow = ORANGE, scorch = SCORCH, rocks = 5, life = 2.2 })
				motes(c, far, 10, 1.2, 10, 1.3)
			end)
			ArtKit.crater(c, g, 4, { glow = ORANGE, scorch = SCORCH, rocks = 7, life = 2.2 })
			ArtKit.ring(c, {
				at = g.pos + UP * 0.3 + fwd * 2,
				r0 = 1.5,
				r1 = 7,
				life = 0.45,
				color = GOLD,
				toColor = ORANGE,
				height = 0.6,
				t0 = 0.08,
			})
			groundRocks(c, g, g.pos + UP * 0.5, UP, 22, 8, 0.6, 0.9)
			dust(c, g, 7, 0.4)
			motes(c, hands + fwd * 2, 14, 1.5, 10, 1.4)
			later(0.12, function()
				smoke(c, g.pos + UP * 1.5, 2, 1.4)
			end)
		end
	end)
end

-- ------------------------------------------------------------------ hits on the victim

local TIER_SCALE: { [string]: number } = { light = 1, heavy = 1.6, finisher = 1.6, ultimate = 2.4 }

-- A crowd caught in the rain takes many hits a second: one victim shows the full catch at most every 0.45 s (a
-- light one between, nothing closer than 0.15 s), and at most six catches start in any 0.25 s window.
local lastHit: { [Model]: number } = setmetatable({}, { __mode = "k" }) :: any
local windowAt, windowCount = 0, 0

local function hitOn(victim: Model, at0: Vector3, mine: boolean, tier: string)
	local now = os.clock()
	local last = lastHit[victim]
	if last and now - last < 0.15 then
		return
	end
	if now - windowAt > 0.25 then
		windowAt, windowCount = now, 0
	end
	if windowCount >= 6 then
		return
	end
	windowCount += 1
	local soon = last ~= nil and now - last < 0.45 and tier ~= "ultimate"
	lastHit[victim] = now
	local c: Ctx = {
		model = victim,
		spec = {} :: any,
		dir = Vector3.zero,
		point = at0,
		late = 0,
		mine = mine,
		pal = PAL,
	}
	if not ArtKit.seen(c, at0) then
		return
	end
	local k = if soon then 1 else TIER_SCALE[tier] or 1.6
	local chest = at0 + UP * 0.8
	flare(c, chest, 2.6 * k, 0.3 + 0.08 * k)
	ArtKit.ring(c, {
		at = at0 - UP * 0.3,
		r0 = 0.8 * k,
		r1 = 3.3 * k,
		life = 0.4,
		color = GOLD,
		toColor = VIOLET,
		height = 0.35 * k,
		t0 = 0.05,
	})
	if k > 1 then
		ArtKit.ring(c, {
			at = chest,
			up = toCam(chest, UP),
			r0 = 1,
			r1 = 3.4 * k,
			life = 0.32,
			color = STAR,
			toColor = ORANGE,
			height = 0.28 * k,
			t0 = 0.02,
		})
	end
	local chips = if k >= 2.4 then 10 elseif k > 1 then 6 else 3
	fragments(c, chest, chips, {
		size = 0.3 * k,
		speed = 14 + 6 * k,
		up = 0.7,
		spread = 0.9,
		burn = if k >= 2.4 then 1.2 else 0,
		minor = k < 1.5,
	})
	motes(c, chest, math.floor(4 * k), 1, 7, 1)
	smoke(c, chest, 1, 0.9 + 0.4 * k)
	-- embers cling to the body and drip off it
	local span = if k >= 2.4 then 1.6 elseif k > 1 then 0.9 else 0.5
	local nextAt = 0
	run(c, span, function(e)
		if e < nextAt then
			return
		end
		nextAt = e + 0.05 / math.max(FX.quality(), 0.35)
		local r = FX.rootOf(victim)
		if not r then
			return
		end
		plasma(
			r.Position + VolumeFX.dir() * 1.1,
			UP * 3 + VolumeFX.dir() * 1.5,
			rnd(0.45, 0.7),
			0.35,
			true
		)
	end)
	if k > 1 then
		-- the body flushes orange for a moment
		local hl = Instance.new("Highlight")
		hl.FillColor = RAW_ORANGE
		hl.OutlineColor = RAW_GOLD
		hl.FillTransparency = 1
		hl.OutlineTransparency = 1
		hl.DepthMode = Enum.HighlightDepthMode.Occluded
		hl.Adornee = victim
		hl.Parent = FX.folder()
		local fade = 0.35 + 0.1 * k
		run(c, fade, function(e)
			local f = math.clamp(e / fade, 0, 1)
			hl.FillTransparency = vis(0.4 + 0.6 * f)
			hl.OutlineTransparency = vis(0.15 + 0.85 * f)
		end)
		later(fade + 0.1, function()
			hl:Destroy()
		end)
	end
	if k >= 2.4 then
		ArtKit.crater(
			c,
			ArtKit.ground(c, at0),
			3,
			{ glow = ORANGE, scorch = SCORCH, rocks = 5, life = 2.4 }
		)
	end
end

-- ------------------------------------------------------------------ the module

local BY_ID: { [string]: (Ctx) -> () } = {
	comet_fist = cometFist,
	meteor_rain = meteorRain,
	gravity_well = gravityWell,
	starfall = starfall,
	orbit_rock = orbitRock,
}
local BY_KEY: { [string]: (Ctx) -> () } = {
	z = cometFist,
	x = meteorRain,
	c = gravityWell,
	v = starfall,
	f = orbitRock,
}

local function cast(c: Ctx)
	local fn = BY_ID[c.spec.id] or BY_KEY[c.spec.move]
	if fn then
		fn(c)
	end
end

local Meteor: ArtsRegistry.ArtModule = {
	cast = function(c: Ctx)
		local ok, err = pcall(cast :: any, c)
		if not ok then
			oops(err)
		end
	end,
	m1 = function(c: Ctx)
		local ok, err = pcall(m1 :: any, c)
		if not ok then
			oops(err)
		end
	end,
	-- Meteor gets none of the server's effects (no blink, phase, shield, heal or form): CombatFX draws its defaults
	effect = function(_id: string, _at: Vector3, _target: Instance?): boolean
		return false
	end,
	hit = function(victim: Model, _spec: Spec?, at0: Vector3, mine: boolean, tier: string)
		local prev = FX.others
		FX.others = not mine
		local ok, err = pcall(hitOn :: any, victim, at0, mine, tier)
		FX.others = prev
		if not ok then
			oops(err)
		end
	end,
}

return Meteor
