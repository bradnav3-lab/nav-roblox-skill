--!strict
-- Flame (fire, the starter Art): its own module, rebuilt to the Arts' bar on 2026-12-04 (the user: "overhaul the four
-- starter fire, earth, water, and wind powers ... follow the same overhaul method"). The concept and every move's
-- beats are in docs/arts/flame.md. Before this, Flame was drawn by PowerFX's `flame` (2026-11-04: painted strips,
-- sprite bursts and a sigil, over in under a second).
--
-- Clean, hungry fire. Nothing here is rock, smoke-first, spectral or winged: it is flame that catches, licks upward,
-- roars and leaves the ground burning.
--   tongues    the Art kit's flame meshes in Neon, three deep (a dark red body, an orange middle, a white-yellow heart)
--              that leap up off their base, stretch, thin and die: the shape everything is built from
--   bodies     VolumeFX fire (half see-through Neon, white-hot cooling through yellow, orange and red) for the mass
--              of a blast, a jet or a column, and embers that arc and fall
--   the ground scorched black, small fires left burning on it for seconds, glowing cracks under the pillar
--   soft       soot smoke only (the soft sheets), after the fire
-- Motion: catch, roar, lick upward, burn down. White-hot for a frame or two, then the yellow and orange.
--
-- Drawn as the caster's (cue, tickers), on effect time only, far casts skipped (ArtKit.seen/n), garnish `minor`.

local ArtKit = require(script.Parent.Parent.ArtKit)
local ArtTools = require(script.Parent.Parent.ArtTools)
local ArtsRegistry = require(script.Parent.Parent.ArtsRegistry)
local FX = require(script.Parent.Parent.FX)
local T = require(script.Parent.Parent.FXTemplates)
local VolumeFX = require(script.Parent.Parent.VolumeFX)
local WaterFX = require(script.Parent.Parent.WaterFX)

type Ctx = ArtKit.Ctx
type Spec = ArtKit.Spec

-- ------------------------------------------------------------------ Flame's palette

local WHITE_HOT = Color3.fromHex("#FFF7DC") -- a flash's first frames, the heart of a tongue
local YELLOW = Color3.fromHex("#FFD53D")
local ORANGE = Color3.fromHex("#FF7B14")
local RED = Color3.fromHex("#E5360F")
local DEEP = Color3.fromHex("#7C1708") -- the dark red a flame dies through
local SOOT = Color3.fromRGB(70, 60, 58)
local ASH = Color3.fromRGB(120, 110, 106)
local CHAR = Color3.fromRGB(34, 26, 24) -- burnt rock
local DIM = Color3.fromRGB(255, 120, 60) -- the ultimate's charge tints the world toward this

local PAL: ArtKit.Palette = { core = YELLOW, mid = ORANGE, edge = RED }

local NEON = Enum.Material.Neon
local GLASS = Enum.Material.Glass
local UP = Vector3.yAxis
local TAU = math.pi * 2

local rnd = ArtTools.rnd
local kit = ArtTools.kit("Flame")
local guard, cue, tick, every = kit.guard, kit.cue, kit.tick, kit.every
local groundAt = ArtTools.groundAt

local FIRE = { YELLOW, ORANGE, ORANGE, RED, DEEP }
local FIRE_A = { 0.38, 0.42, 0.5, 0.75, 1 }
local WARM = { YELLOW, ORANGE, RED, DEEP }
local WARM_A = { 0.2, 0.35, 0.65, 1 }

-- ------------------------------------------------------------------ pieces

local FLAMES = { "ak_flame_a", "ak_flame_b", "ak_flame_c" }

local function flamePiece(): string
	local name = FLAMES[math.random(1, #FLAMES)]
	return if ArtKit.has(name) then name else "flame"
end

-- A frame whose +Y runs along `dir`, turned `yaw` about it, centred `half` along it from `base`.
local function standing(base: Vector3, dir: Vector3, half: number, yaw: number): CFrame
	return ArtKit.along(base + dir * half, dir) * CFrame.Angles(0, yaw, 0)
end

type TongueOpts = {
	layers: number?, -- 3 (default): body, middle, heart; 2 drops the body; 1 is the middle alone
	delay: number?,
	quick: boolean?, -- leap and die (no burn stage): crowds and garnish
	hot: boolean?, -- its heart starts white-hot
}

local LAYER = {
	{ s = 1, from = RED, to = DEEP, t = 0.38 },
	{ s = 0.8, from = ORANGE, to = RED, t = 0.22 },
	{ s = 0.5, from = YELLOW, to = ORANGE, t = 0 },
}

-- A tongue of flame standing on `base` along `dir`: it leaps up to `h` tall and `w` across, stretches as it burns
-- and thins away upward. Its base stays planted while its height changes.
local function tongue(
	c: Ctx,
	base: Vector3,
	dir: Vector3,
	h: number,
	w: number,
	life: number,
	o: TongueOpts?
)
	if not ArtKit.seen(c, base) then
		return
	end
	local opts: TongueOpts = o or {}
	local layers = opts.layers or 3
	local first = if layers >= 3 then 1 else 2
	local last = if layers == 1 then 2 else 3
	local name = flamePiece()
	local yaw = rnd(0, TAU)
	local spin = rnd(-2.6, 2.6)
	-- (the first look, 2026-12-04: every tongue the same orange read as one flat sheet) one in three burns redder
	local cool = math.random() < 0.33
	for k = first, last do
		local L = LAYER[k]
		local hh, ww = h * L.s, w * L.s
		local from, to = L.from, L.to
		if cool and k == 2 then
			from, to = RED, DEEP
		elseif cool and k == 3 then
			from, to = ORANGE, RED
		end
		if k == 3 and opts.hot then
			from = WHITE_HOT
		end
		local stages: { ArtTools.Stage }
		if opts.quick then
			stages = {
				{
					life = life * 0.35,
					toCF = standing(base, dir, hh / 2, yaw),
					toSize = Vector3.new(ww, hh, ww),
					toColor = L.from,
					t = L.t,
					toT = L.t,
					ease = "back",
				},
				{
					life = life * 0.65,
					toCF = standing(base, dir, hh * 0.6, yaw),
					toSize = Vector3.new(ww * 0.3, hh * 1.2, ww * 0.3),
					toColor = to,
					t = L.t,
					toT = 1,
					fadeAt = 0.2,
					ease = "linear",
				},
			}
		else
			stages = {
				{
					life = life * 0.2,
					toCF = standing(base, dir, hh / 2, yaw),
					toSize = Vector3.new(ww, hh, ww),
					t = L.t,
					toT = L.t,
					ease = "back",
				},
				{
					life = life * 0.45,
					toCF = standing(base, dir, hh * 0.57, yaw),
					toSize = Vector3.new(ww * 0.86, hh * 1.14, ww * 0.86),
					toColor = from:Lerp(to, 0.4),
					t = L.t,
					toT = L.t + 0.08,
					ease = "sine",
				},
				{
					life = life * 0.35,
					toCF = standing(base, dir, hh * 0.62, yaw),
					toSize = Vector3.new(ww * 0.24, hh * 1.24, ww * 0.24),
					toColor = to,
					toT = 1,
					ease = "in",
				},
			}
		end
		ArtTools.staged(name, {
			cf = standing(base, dir, hh * 0.12, yaw),
			size = Vector3.new(ww * 0.6, hh * 0.24, ww * 0.6),
			color = from,
			material = NEON,
			spin = spin,
			delay = opts.delay,
			stages = stages,
		})
	end
end

-- A body of fire: one glowing volume that swells, rises and cools (the mass of a blast or a jet).
local function body(
	at: Vector3,
	vel: Vector3,
	size: number,
	grow: number,
	life: number,
	rise: number?,
	drag: number?,
	minor: boolean?
): boolean
	-- (the first look: bodies that swelled as they cooled hung in the air as red balloons) it is born at its full
	-- size (size x grow) and shrinks away as it cools, the way a flame does
	return VolumeFX.puff({
		at = at,
		vel = vel,
		size = size * math.max(grow, 1),
		toSize = size * 0.3,
		life = life,
		colors = FIRE,
		alpha = FIRE_A,
		rise = rise or 12,
		drag = drag or 2,
		flicker = 0.22,
		minor = minor,
	})
end

-- The same body's heart: smaller, hotter, gone sooner (laid inside a body so it glows from within).
local function heart(at: Vector3, vel: Vector3, size: number, life: number, drag: number?)
	VolumeFX.puff({
		at = at,
		vel = vel,
		size = size * 0.8,
		toSize = size * 0.3,
		life = life,
		colors = { WHITE_HOT, YELLOW, ORANGE },
		alpha = { 0.2, 0.3, 0.9 },
		rise = 10,
		drag = drag or 2,
		flicker = 0.15,
	})
end

-- An ember: a small bright fleck thrown out that arcs, falls and dies.
local function ember(at: Vector3, vel: Vector3, size: number?, life: number?)
	VolumeFX.puff({
		at = at,
		vel = vel,
		size = size or rnd(0.28, 0.5),
		toSize = 0.08,
		life = life or rnd(0.7, 1.3),
		colors = { YELLOW, ORANGE, RED },
		alpha = { 0, 0.1, 0.9 },
		rise = -22,
		drag = 0.8,
		minor = true,
	})
end

-- Embers drifting up off burning ground (they rise instead of falling).
local function mote(at: Vector3)
	VolumeFX.puff({
		at = at,
		vel = Vector3.new(rnd(-1.5, 1.5), rnd(4, 9), rnd(-1.5, 1.5)),
		size = rnd(0.22, 0.4),
		toSize = 0.06,
		life = rnd(0.9, 1.6),
		colors = { YELLOW, ORANGE, RED },
		alpha = { 0.05, 0.2, 1 },
		rise = 3,
		drag = 0.6,
		minor = true,
	})
end

local function smoke(c: Ctx, at: Vector3, count: number, scale: number, color: Color3?)
	ArtKit.sheet(c, at, T.fireSmoke, count, color or SOOT, scale)
end

-- Rock burnt black, thrown out of a blast (real chunks that clatter and lie there).
local function charred(
	c: Ctx,
	at: Vector3,
	dir: Vector3,
	speed: number,
	count: number,
	size: number
)
	if not WaterFX.earthOn() then
		return
	end
	WaterFX.rocks({
		at = at,
		dir = dir,
		speed = speed,
		count = ArtKit.n(c, count, at, 2),
		size = size,
		spread = 0.8,
		color = CHAR,
		material = Enum.Material.Basalt,
		ignore = c.model,
		rest = 1.4,
	})
end

-- The ground burnt black at g.
local function scorch(g: FX.Ground, r: number, life: number, delay: number?)
	FX.mesh("decal", {
		tex = "scorch",
		cf = FX.onGround(g, rnd(0, TAU)),
		size = Vector3.new(r * 2.4, 0.05, r * 2.4),
		color = Color3.fromRGB(26, 20, 18),
		t = 0.08,
		toT = 1,
		fadeAt = 0.75,
		life = life,
		delay = delay,
	})
end

-- A ring of fire racing out flat from `at`: a bright band, a dark red one chasing it, and the air bent behind them.
local function fireRing(
	c: Ctx,
	at: Vector3,
	r0: number,
	r1: number,
	life: number,
	up: Vector3?,
	thin: boolean?
)
	ArtKit.ring(c, {
		at = at,
		up = up,
		r0 = r0,
		r1 = r1,
		life = life,
		color = YELLOW,
		toColor = ORANGE,
		height = if thin then math.max(0.35, r1 * 0.035) else math.max(0.5, r1 * 0.07),
		-- (a big one lies on the ground as a wide flat band: a wash of light, not a painted ring)
		t0 = if r1 > 6 then 0.45 else 0.1,
	})
	ArtKit.ring(c, {
		at = at,
		up = up,
		r0 = r0,
		r1 = r1 * 1.25,
		life = life * 1.1,
		color = Color3.fromRGB(255, 214, 170),
		material = GLASS,
		height = math.max(0.8, r1 * 0.12),
		t0 = 0.6,
	})
end

type BlastOpts = {
	dir: Vector3?, -- the way it bursts (default up)
	tongues: number?, -- flames thrown out of it (default by size)
	ring: boolean?, -- a fire ring across the burst (default true)
	smoke: boolean?, -- soot after it (default true)
	quiet: boolean?, -- no flare or light (many small ones together)
	crown: boolean?, -- its flames stand in a ring round it, leaning out (a blast on the ground)
}

-- An explosion of fire at `at`, about `r` studs in radius: a white-hot flare, bodies of fire rolling out and up,
-- tongues leaping out of it, a ring, embers arcing away, soot after.
local function blast(c: Ctx, at: Vector3, r: number, o: BlastOpts?)
	if not ArtKit.seen(c, at) then
		return
	end
	local opts: BlastOpts = o or {}
	local dir = opts.dir or UP
	if not opts.quiet then
		ArtKit.flare(c, at, r * 0.6, ORANGE, 0.16)
	end
	local bodies = ArtKit.n(c, math.floor(6 + r * 1.2), at, 4)
	for i = 1, bodies do
		local d = (VolumeFX.dir(0.25) + dir * 0.55).Unit
		local size = r * rnd(0.5, 0.8)
		local v = d * r * rnd(2.2, 4.6)
		local life = rnd(0.4, 0.62) + r * 0.01
		body(at + d * r * 0.15, v, size, 1, life, 10 + r, 3)
		if i % 2 == 0 then
			heart(at + d * r * 0.15, v, size * 0.5, life * 0.6, 3)
		end
	end
	local tongues = ArtKit.n(c, opts.tongues or math.floor(5 + r * 0.9), at, 3)
	local off = rnd(0, TAU)
	for i = 1, tongues do
		local d: Vector3
		local from = at
		if opts.crown then
			local a = off + i / tongues * TAU
			local out = Vector3.new(math.cos(a), 0, math.sin(a))
			d = (UP + out * rnd(0.35, 0.75)).Unit
			from = at + out * r * 0.35
		else
			d = (VolumeFX.dir(0.5) + dir * 0.5).Unit
			from = at + d * r * 0.2
		end
		tongue(c, from, d, r * rnd(1.1, 1.8), r * rnd(0.32, 0.5), rnd(0.38, 0.6), {
			layers = if r >= 4 then 3 else 2,
			quick = true,
			hot = true,
		})
	end
	if opts.ring ~= false then
		fireRing(c, at, r * 0.3, r * 1.7, 0.32, if opts.dir then dir else nil, opts.dir ~= nil)
	end
	for _ = 1, ArtKit.n(c, math.floor(8 + r * 1.6), at, 4) do
		local d = (VolumeFX.dir(0.6) + dir * 0.3).Unit
		ember(at + d * r * 0.3, d * rnd(14, 30) + UP * rnd(4, 12))
	end
	if opts.smoke ~= false then
		FX.after(0.28, function()
			smoke(c, at + UP * r * 0.5, math.max(1, math.floor(r * 0.35)), 0.5 + r * 0.16)
		end)
		FX.after(0.6, function()
			smoke(c, at + UP * r * 1.1, math.max(1, math.floor(r * 0.25)), 0.6 + r * 0.2, ASH)
		end)
	end
end

-- Fire left burning on the ground round g for `life` seconds: the ground scorched, small flames leaping at random
-- spots across the disc, embers drifting up, a wisp of soot now and then; it thins out and dies.
local function groundFire(c: Ctx, g: FX.Ground, r: number, life: number, size: number?)
	if not ArtKit.seen(c, g.pos) or ArtTools.isWater(g) then
		return
	end
	local s = size or 1
	scorch(g, r * 1.05, life + 1.5)
	local step = math.clamp(0.36 / math.max(r, 1), 0.035, 0.12)
	every(c, life, step, function(e)
		local left = 1 - e / life
		if math.random() > 0.25 + 0.75 * left then
			return
		end
		local p = ArtKit.inDisc(g.pos, r) + UP * 0.1
		local h = rnd(1.6, 3.4) * s * (0.5 + 0.5 * left)
		tongue(c, p, (UP + VolumeFX.dir() * 0.18).Unit, h, h * rnd(0.3, 0.42), rnd(0.4, 0.7), {
			layers = 2,
			quick = true,
		})
		if math.random() < 0.5 then
			mote(p + UP * h * 0.6)
		end
		if math.random() < 0.06 then
			smoke(c, p + UP * (h + 1), 1, 0.7 * s)
		end
	end)
end

-- A jet of fire from `from` along `dir`, `len` studs long and `w` wide at its far end: bodies racing down the line
-- (bigger as they go), long tongues laid along it, embers thrown with it.
local function jet(c: Ctx, from: Vector3, dir: Vector3, len: number, w: number)
	if not ArtKit.seen(c, from) then
		return
	end
	local drag = 4.5
	local count = ArtKit.n(c, math.floor(6 + len * 0.7), from, 4)
	for i = 1, count do
		local u = i / count
		FX.after(u * 0.07, function()
			local reach = len * (0.35 + 0.65 * u)
			local v = dir * reach * drag + VolumeFX.dir() * w * 0.8
			local size = w * (0.3 + 0.5 * u)
			body(from + dir * 0.4, v, size, 1.5, 0.42 + 0.2 * u, 6, drag)
			if i % 2 == 1 then
				heart(from + dir * 0.4, v, size * 0.5, 0.26 + 0.1 * u, drag)
			end
		end)
	end
	for k = 1, ArtKit.n(c, 4, from, 2) do
		local d = (dir + VolumeFX.dir() * 0.12).Unit
		tongue(c, from + dir * 0.3, d, len * rnd(0.6, 1.0), w * rnd(0.28, 0.42), rnd(0.3, 0.45), {
			quick = true,
			hot = true,
			delay = (k - 1) * 0.02,
		})
	end
	for _ = 1, ArtKit.n(c, 8, from, 3) do
		ember(from + dir, (dir + VolumeFX.dir() * 0.45).Unit * rnd(18, 34) + UP * rnd(2, 8))
	end
end

-- A part of the fighter alight for `life`: flame licks up off it (bodies that rise where the part was), a hot ball
-- of light on it, embers shaken off.
local function alight(c: Ctx, partName: string, size: number, life: number, grow: number?)
	local part = ArtKit.part(c, partName)
	if not part or not ArtKit.seen(c, part.Position) then
		return
	end
	local g = grow or 0.08
	ArtTools.staged("ball", {
		cf = CFrame.identity,
		size = Vector3.one * size * 0.3,
		color = WHITE_HOT,
		material = NEON,
		follow = part,
		stages = {
			{ life = g, toSize = Vector3.one * size * 0.62, toColor = YELLOW, t = 0.1, toT = 0.1 },
			{ life = math.max(0.05, life - g), toColor = ORANGE, t = 0.1, toT = 1, fadeAt = 0.75 },
		},
	})
	ArtTools.staged("ball", {
		cf = CFrame.identity,
		size = Vector3.one * size * 0.5,
		color = ORANGE,
		material = NEON,
		follow = part,
		stages = {
			{ life = g, toSize = Vector3.one * size, toColor = ORANGE, t = 0.6, toT = 0.55 },
			{ life = math.max(0.05, life - g), toColor = RED, t = 0.55, toT = 1, fadeAt = 0.7 },
		},
	})
	every(c, life, 0.028, function(e)
		local p = ArtKit.part(c, partName)
		if not p then
			return
		end
		local k = math.min(1, e / math.max(g, 0.01))
		local at = p.Position + VolumeFX.dir() * size * 0.25
		VolumeFX.puff({
			at = at,
			vel = Vector3.new(rnd(-1, 1), rnd(5, 9), rnd(-1, 1)),
			size = size * rnd(0.45, 0.7) * (0.5 + 0.5 * k),
			toSize = size * 0.12,
			life = rnd(0.24, 0.4),
			colors = WARM,
			alpha = WARM_A,
			rise = 16,
			drag = 1.5,
			flicker = 0.3,
			minor = true,
		})
		if math.random() < 0.18 then
			ember(at, VolumeFX.dir(0.6) * rnd(6, 12), rnd(0.2, 0.32), rnd(0.4, 0.7))
		end
	end)
end

-- A burning trail along a part's swing: fire laid down along the path it moves, rising and dying behind it.
local function trail(c: Ctx, partName: string, life: number, width: number)
	ArtTools.along(kit, c, partName, life, width * 0.42, function(at)
		VolumeFX.puff({
			at = at,
			vel = Vector3.new(0, 3, 0),
			size = width,
			toSize = width * 0.3,
			life = 0.34,
			colors = WARM,
			alpha = { 0.12, 0.3, 0.6, 1 },
			rise = 12,
			drag = 2,
			flicker = 0.2,
		})
		VolumeFX.puff({
			at = at,
			vel = Vector3.new(0, 3, 0),
			size = width * 0.45,
			toSize = width * 0.12,
			life = 0.2,
			colors = { WHITE_HOT, YELLOW },
			alpha = { 0, 0.6 },
			rise = 12,
			drag = 2,
			minor = true,
		})
	end)
end

-- Fire drawn in toward `to` from a ring round it: bodies that fly inward and shrink into it (a gather).
local function drawIn(c: Ctx, to: () -> Vector3, r: number, life: number, rate: number)
	every(c, life, rate, function()
		local target = to()
		if not ArtKit.seen(c, target) then
			return
		end
		local from = target + VolumeFX.dir(0.1) * r * rnd(0.7, 1.1)
		local t = rnd(0.16, 0.26)
		VolumeFX.puff({
			at = from,
			vel = (target - from) / t,
			size = rnd(0.7, 1.2),
			toSize = 0.2,
			life = t,
			colors = { RED, ORANGE, YELLOW },
			alpha = { 0.5, 0.25, 0.05 },
			minor = true,
		})
	end)
end

-- ------------------------------------------------------------------ Z: Fire Fist

-- The jab catches and snaps a short blast; the big punch throws a roaring lance of fire down the line that bursts at
-- its far end, with rings of fire standing across it; the line it ran is left burning.
local function fireFist(c: Ctx)
	local spec = c.spec
	local times = ArtKit.pulses(spec)
	local t1 = times[1] or spec.hitAt
	local t2 = times[2] or (t1 + 0.1)
	local reach = math.max(spec.range, 8) + 2
	ArtKit.charge(c, { color = ORANGE, seconds = t1, strength = 0.6 })
	cue(c, 0, function()
		alight(c, "RightHand", 2.6, t1 + 0.3, t1 * 0.8)
		alight(c, "LeftHand", 1.5, t1 + 0.2, 0.1)
		drawIn(c, function()
			return ArtKit.hand(c, "RightHand")
		end, 4.5, t1 - 0.04, 0.02)
		local r = ArtKit.root(c)
		if r then
			local g = groundAt(c, r.Position)
			for _ = 1, ArtKit.n(c, 7, g.pos, 2) do
				tongue(
					c,
					ArtKit.inDisc(g.pos, 3.4),
					UP,
					rnd(1.8, 3.2),
					rnd(0.7, 1),
					rnd(0.3, 0.5),
					{
						layers = 2,
						quick = true,
						delay = rnd(0, t1 * 0.7),
					}
				)
			end
		end
	end)
	cue(c, 0.03, function()
		trail(c, "RightHand", t1 + 0.06, 1.3)
	end)
	-- the punch lands (the clip is one great punch, 2026-12-04): the lance leaves the fist on the first hit
	cue(c, t1, function()
		local r = ArtKit.root(c)
		if not r then
			return
		end
		local fwd, right = ArtKit.basis(c)
		local hand = ArtKit.hand(c, "RightHand")
		local d = (fwd + UP * 0.05).Unit
		local from = hand + d * 0.6
		if not ArtKit.seen(c, from) then
			return
		end
		ArtKit.flare(c, from, 2.6, ORANGE, 0.16)
		jet(c, from, d, reach, 5)
		-- great tongues of fire fanned out down the line (wide of it, where the camera behind sees them)
		for k, off in { right * 1.6, -right * 1.6, UP * 1.6, right * 0.6 + UP, -right * 0.6 + UP } do
			tongue(
				c,
				from + off * 0.5,
				(d + off * 0.3).Unit,
				reach * rnd(0.95, 1.25),
				rnd(2.4, 3.2),
				0.5,
				{
					hot = true,
					delay = (k - 1) * 0.012,
				}
			)
		end
		-- thin rings of fire standing across the line
		for i = 1, 2 do
			local at = from + d * reach * (0.25 + 0.3 * i)
			FX.after(0.04 * i, function()
				fireRing(c, at, 1, 3.4 + i * 1.6, 0.3, d, true)
			end)
		end
		-- the far end: fire bursting where the lance ends
		local tip = from + d * reach
		FX.after(0.07, function()
			guard("tip", function()
				blast(c, tip, 5, { dir = (d + UP * 0.6).Unit, ring = false })
				ArtKit.punch(c, tip, "skill", ORANGE)
			end)
		end)
		-- the ground under the lance burns
		local feet = groundAt(c, r.Position).pos
		for i = 1, 4 do
			local gp = groundAt(c, feet + fwd * (reach * i / 4))
			FX.after(0.05 * i, function()
				groundFire(c, gp, 2 + i * 0.4, 1.8 + i * 0.25, 1)
			end)
		end
		ArtKit.punch(c, from + d * 3, "skill", ORANGE)
	end)
	-- the second hit: a crown of fire thrown up off the ground at the far end, standing tall past the fighter
	-- (from the camera behind the lance is seen end on: this is what reads)
	cue(c, t2, function()
		local r = ArtKit.root(c)
		if not r then
			return
		end
		local fwd = ArtKit.basis(c)
		local hand = ArtKit.hand(c, "RightHand")
		local tip = hand + (fwd + UP * 0.05).Unit * (reach + 0.6)
		local gt = groundAt(c, tip)
		local low = if gt.hit and tip.Y - gt.pos.Y < 6 then gt.pos + UP * 0.6 else tip
		if not ArtKit.seen(c, low) then
			return
		end
		local count = ArtKit.n(c, 9, low, 5)
		local off = rnd(0, TAU)
		for i = 1, count do
			local a = off + i / count * TAU
			local out = Vector3.new(math.cos(a), 0, math.sin(a))
			tongue(
				c,
				low + out * 2.4,
				(UP + out * rnd(0.25, 0.6)).Unit,
				rnd(10, 16),
				rnd(3, 4.4),
				rnd(0.5, 0.75),
				{
					hot = true,
				}
			)
		end
		jet(c, low, UP, 15, 4.5)
		ArtKit.flare(c, low + UP * 3, 5, ORANGE, 0.2)
		fireRing(c, low + UP * 0.2, 1.5, 11, 0.4)
		charred(c, low, (fwd + UP).Unit, 34, 7, 0.9)
		ArtKit.punch(c, low, "heavy", ORANGE)
	end)
	cue(c, t2 + 0.5, function()
		local p = ArtKit.hand(c, "RightHand")
		smoke(c, p + UP * 0.6, 1, 0.7)
	end)
end

-- ------------------------------------------------------------------ X: Fireball

-- The charge: a ball of fire spun up between the hands; the throw's kick. (The flight and the explosion are
-- Flame.flight: CombatFX flies the shot.)
local function fireball(c: Ctx)
	local hitT = c.spec.hitAt
	ArtKit.charge(c, { color = ORANGE, seconds = hitT, strength = 0.6 })
	cue(c, 0, function()
		local at = ArtKit.hands(c)
		if not ArtKit.seen(c, at) then
			return
		end
		drawIn(c, function()
			return ArtKit.hands(c)
		end, 5, hitT - 0.03, 0.016)
		local hand = ArtKit.part(c, "RightHand")
		if hand then
			-- the ball swelling in the hands: heart, body, shell
			for k, L in
				{
					{ s = 0.5, from = WHITE_HOT, to = YELLOW, t = 0 },
					{ s = 0.8, from = YELLOW, to = ORANGE, t = 0.3 },
					{ s = 1.1, from = ORANGE, to = RED, t = 0.6 },
				}
			do
				ArtTools.staged("ball", {
					cf = CFrame.new(0, -0.6, -0.9),
					size = Vector3.one * 0.6 * L.s,
					color = L.from,
					material = NEON,
					follow = hand,
					stages = {
						{
							life = hitT,
							toSize = Vector3.one * 4.2 * L.s,
							toColor = L.to,
							t = L.t,
							toT = L.t,
							ease = "in",
						},
						{ life = 0.06, toSize = Vector3.one * 5 * L.s, toT = 1 },
					},
					delay = (k - 1) * 0.01,
				})
			end
		end
		every(c, hitT, 0.035, function(e)
			local p = ArtKit.hands(c)
			local k = e / hitT
			local d = VolumeFX.dir(0.3)
			tongue(
				c,
				p + d * (0.4 + k),
				d,
				1.4 + 2.2 * k,
				0.5 + 0.5 * k,
				0.22,
				{ layers = 2, quick = true }
			)
		end)
	end)
	cue(c, hitT, function()
		local fwd = ArtKit.basis(c)
		local p = ArtKit.hands(c) + fwd * 1.2
		if not ArtKit.seen(c, p) then
			return
		end
		ArtKit.flare(c, p, 2.4, ORANGE, 0.14)
		fireRing(c, p, 0.8, 4.5, 0.28, fwd, true)
		for _ = 1, ArtKit.n(c, 10, p, 4) do
			ember(p, (-fwd + VolumeFX.dir() * 0.9).Unit * rnd(8, 20) + UP * rnd(2, 8))
		end
		local r = ArtKit.root(c)
		if r then
			local g = groundAt(c, r.Position + fwd * 2)
			ArtKit.groundWave(c, g, 4, ASH, 0.25, T.dustSoft, 0.5)
		end
		ArtKit.punch(c, p, "skill", ORANGE)
	end)
end

-- The fireball in flight (CombatFX moves `p`, its -Z along the flight) and where it lands.
local function fireballFlight(
	_move: string,
	d: number,
	p: BasePart,
	_pal: ArtKit.Palette,
	mine: boolean,
	others: boolean
): ((Vector3, boolean?, number?) -> (), () -> ())
	local size = math.clamp(d * 0.42, 3.6, 5.5)
	local c = ArtTools.fakeCtx(nil, mine, p.Position, PAL)
	local handles: { FX.Handle } = {}
	local prev = FX.others
	FX.others = others
	local function shell(s: number, color: Color3, t: number)
		table.insert(
			handles,
			FX.mesh("ball", {
				cf = CFrame.identity,
				size = Vector3.one * size * s * 0.4,
				toSize = Vector3.one * size * s,
				color = color,
				material = NEON,
				t = t,
				toT = t,
				life = 30,
				sizeEase = "out",
				follow = p,
			})
		)
	end
	shell(0.5, WHITE_HOT, 0)
	shell(0.82, YELLOW, 0.35)
	shell(1.12, ORANGE, 0.62)
	-- the tail: flames laid back along the flight, rolling round it
	for k = 1, 3 do
		local len = size * (1.8 + 0.7 * k)
		table.insert(
			handles,
			FX.mesh(flamePiece(), {
				cf = CFrame.new(0, 0, size * 0.2 + len / 2) * CFrame.Angles(math.pi / 2, 0, 0),
				size = Vector3.new(size * 0.5, len * 0.3, size * 0.5),
				toSize = Vector3.new(size * (1.05 - 0.15 * k), len, size * (1.05 - 0.15 * k)),
				color = if k == 1 then ORANGE elseif k == 2 then RED else YELLOW,
				material = NEON,
				t = if k == 3 then 0.1 else 0.3,
				toT = if k == 3 then 0.1 else 0.3,
				life = 30,
				sizeEase = "out",
				spin = if k % 2 == 0 then 9 else -7,
				follow = p,
			})
		)
	end
	FX.others = prev
	local last = p.Position
	local travelled = 0
	local sinceSmoke = 0
	local stopped = false
	local ticker = FX.tick(math.huge, function()
		if stopped or p.Parent == nil then
			return
		end
		local now = p.Position
		local step = (now - last).Magnitude
		if step < 2.2 then
			return
		end
		if FX.detail(now, mine) <= 0 then
			last = now
			return
		end
		local was = FX.others
		FX.others = others
		local back = (last - now).Unit
		travelled += step
		sinceSmoke += step
		-- (the trail grows in over the first studs: at full size from the hand it swallowed the thrower)
		local grown = math.clamp(travelled / 14, 0.35, 1)
		local n = math.min(2, math.floor(step / 2.2))
		for i = 1, n do
			local at = last:Lerp(now, i / n) + VolumeFX.dir() * size * 0.2
			VolumeFX.puff({
				at = at,
				vel = back * -18 + VolumeFX.dir() * 3,
				size = size * rnd(0.4, 0.6) * grown,
				toSize = size * 0.12,
				life = rnd(0.26, 0.4),
				-- (a row of big yellow bodies behind the ball read as a string of balloons: the tail is its flames;
				-- these are only the fire it sheds)
				colors = { ORANGE, RED, DEEP },
				alpha = { 0.45, 0.6, 1 },
				rise = 9,
				drag = 3,
				flicker = 0.25,
			})
		end
		if math.random() < 0.6 then
			ember(now, back * rnd(6, 16) + VolumeFX.dir(0.4) * 8)
		end
		if sinceSmoke > 9 then
			sinceSmoke = 0
			FX.emit(
				CFrame.new(last + UP),
				T.fireSmoke,
				{ count = 1, color = SOOT, scale = 0.9 * grown }
			)
		end
		last = now
		FX.others = was
	end)
	local function stop()
		if stopped then
			return
		end
		stopped = true
		ticker.stop()
		for _, h in handles do
			FX.release(h)
		end
	end
	local function impact(at: Vector3)
		stop()
		guard("fireball impact", function()
			local ic = ArtTools.fakeCtx(nil, mine, at, PAL)
			local g = FX.ground(at + UP * 2, nil, 30)
			local onGround = g.hit and at.Y - g.pos.Y < 7
			local r = 9
			blast(ic, at, r, { tongues = 12 })
			-- the mushroom: a column of fire punching up out of the blast and rolling over at the top
			for i = 1, ArtKit.n(ic, 9, at, 4) do
				FX.after(0.03 * i, function()
					body(
						at + UP * i * 0.6 + VolumeFX.dir() * 1.5,
						UP * rnd(26, 40) + VolumeFX.dir() * 6,
						rnd(4, 6),
						1.5,
						rnd(0.6, 0.9),
						14,
						2.2
					)
				end)
			end
			FX.after(0.22, function()
				for _ = 1, ArtKit.n(ic, 8, at, 3) do
					local a = rnd(0, TAU)
					body(
						at + UP * 11,
						Vector3.new(math.cos(a), 0.15, math.sin(a)) * rnd(16, 24),
						rnd(4, 5.5),
						1.4,
						rnd(0.55, 0.8),
						6,
						2.5
					)
				end
			end)
			ArtKit.dome(ic, {
				at = if onGround then g.pos else at,
				r0 = 2,
				r1 = r * 1.5,
				life = 0.3,
				color = Color3.fromRGB(255, 206, 150),
				t0 = 0.5,
			})
			charred(ic, at, UP, 42, 12, 1.0)
			if onGround then
				ArtKit.crater(ic, g, r * 0.6, { glow = ORANGE, life = 4.5, rocks = 9 })
				ArtKit.groundWave(ic, g, r * 1.5, ASH, 0.45, T.dustSoft, 1.1)
				groundFire(ic, g, r * 0.75, 2.8, 1.2)
				fireRing(ic, g.pos + UP * 0.4, 2, r * 1.9, 0.45)
			end
			FX.after(0.45, function()
				smoke(ic, at + UP * 9, 3, 2.4)
			end)
			FX.after(0.9, function()
				smoke(ic, at + UP * 14, 3, 2.8, ASH)
			end)
			ArtKit.punch(ic, at, "heavy", ORANGE)
		end)
	end
	c.point = p.Position
	return impact, stop
end

-- ------------------------------------------------------------------ C: Flame Ring

-- Fire is drawn in round the feet, then a wall of flame bursts out from the caster to the move's radius; the second
-- pulse throws the outer ring up tall; a ring of fire is left burning on the ground.
local function flameRing(c: Ctx)
	local spec = c.spec
	local times = ArtKit.pulses(spec)
	local t1 = times[1] or spec.hitAt
	local t2 = times[2] or (t1 + 0.2)
	local R = math.max(spec.radius or 12, 8)
	ArtKit.charge(c, { color = ORANGE, seconds = t1, strength = 0.7 })
	cue(c, 0, function()
		local r = ArtKit.root(c)
		if not r then
			return
		end
		local g = groundAt(c, r.Position)
		if not ArtKit.seen(c, g.pos) then
			return
		end
		alight(c, "RightHand", 1.6, t1 + 0.3, 0.1)
		alight(c, "LeftHand", 1.6, t1 + 0.3, 0.1)
		-- a ring of small flames closing in on the feet, spinning as it tightens
		every(c, t1, 0.022, function(e)
			local k = e / t1
			local rr = 6.5 * (1 - k) + 1.6
			local a = e * 16 + rnd(0, 0.4)
			for s = 0, 1 do
				local p = ArtKit.onCircle(g.pos, rr, a + s * math.pi)
				tongue(c, p, UP, 1.4 + 2.6 * k, 0.6 + 0.5 * k, 0.22, { layers = 2, quick = true })
			end
			if math.random() < 0.4 then
				mote(ArtKit.inDisc(g.pos, rr))
			end
		end)
		scorch(g, 3.5, t1 + 3)
	end)
	cue(c, t1, function()
		local r = ArtKit.root(c)
		if not r then
			return
		end
		local g = groundAt(c, r.Position)
		if not ArtKit.seen(c, g.pos) then
			return
		end
		ArtKit.flare(c, g.pos + UP * 2.5, 4, ORANGE, 0.16)
		-- the wall: rings of flames, each further out and a little taller, a hair after the last. They are kept
		-- man-high: the camera rides inside this ring, and taller flames were a red sheet across the whole screen.
		local steps = 4
		for s = 1, steps do
			local rr = R * (0.28 + 0.72 * s / steps)
			FX.after((s - 1) * 0.045, function()
				guard("wall", function()
					local count = ArtKit.n(c, math.floor(8 + rr * 1.7), g.pos, 6)
					local off = rnd(0, TAU)
					for i = 1, count do
						local a = off + i / count * TAU
						local out = Vector3.new(math.cos(a), 0, math.sin(a))
						local gp = g.pos + out * rr
						local h = rnd(2.6, 3.6) + rr * 0.2
						tongue(
							c,
							gp,
							(UP + out * 0.3).Unit,
							h,
							h * rnd(0.36, 0.48),
							rnd(0.36, 0.52),
							{
								layers = 2,
								quick = true,
								hot = true,
							}
						)
						if i % 4 == 0 then
							body(
								gp + UP * 1.2,
								out * rnd(8, 14) + UP * 5,
								rnd(1.6, 2.4),
								1,
								0.4,
								12,
								2.4
							)
						end
					end
				end)
			end)
		end
		fireRing(c, g.pos + UP * 0.6, 1.5, R * 1.1, 0.34)
		ArtKit.dome(c, {
			at = g.pos,
			r0 = 2,
			r1 = R,
			life = 0.3,
			color = Color3.fromRGB(255, 200, 140),
			t0 = 0.6,
			squash = 0.5,
		})
		ArtKit.groundWave(c, g, R * 1.1, ASH, 0.4, T.dustSoft, 0.9)
		for _ = 1, ArtKit.n(c, 26, g.pos, 8) do
			local a = rnd(0, TAU)
			ember(
				g.pos + UP * 1.5,
				Vector3.new(math.cos(a), 0, math.sin(a)) * rnd(20, 40) + UP * rnd(8, 20)
			)
		end
		ArtKit.punch(c, g.pos, "heavy", ORANGE)
	end)
	-- the second pulse: the outer ring flares up, twice a man's height
	cue(c, t2, function()
		local r = ArtKit.root(c)
		if not r then
			return
		end
		local g = groundAt(c, r.Position)
		if not ArtKit.seen(c, g.pos) then
			return
		end
		local count = ArtKit.n(c, 30, g.pos, 10)
		local off = rnd(0, TAU)
		for i = 1, count do
			local a = off + i / count * TAU
			local out = Vector3.new(math.cos(a), 0, math.sin(a))
			local gp = g.pos + out * (R + rnd(-0.6, 0.6))
			tongue(c, gp, (UP + out * 0.15).Unit, rnd(5.5, 8.5), rnd(1.7, 2.4), rnd(0.5, 0.75), {
				hot = true,
				layers = 2,
			})
		end
		fireRing(c, g.pos + UP * 0.6, R * 0.7, R * 1.5, 0.36)
		charred(c, g.pos + UP, UP, 38, 10, 0.8)
		ArtKit.punch(c, g.pos, "heavy", ORANGE)
		-- what is left: a ring of fire burning where the wall stood, and the ground inside it black
		scorch(g, R, 5)
		local life = 2.8
		every(c, life, 0.03, function(e)
			local left = 1 - e / life
			if math.random() > 0.3 + 0.7 * left then
				return
			end
			local a = rnd(0, TAU)
			local p = ArtKit.onCircle(g.pos, R + rnd(-0.8, 0.8), a)
			local h = rnd(2, 4.2) * (0.5 + 0.5 * left)
			tongue(c, p, UP, h, h * 0.38, rnd(0.4, 0.65), { layers = 2, quick = true })
			if math.random() < 0.4 then
				mote(p + UP * h * 0.5)
			end
		end)
		FX.after(0.5, function()
			for k = 0, 5 do
				smoke(c, ArtKit.onCircle(g.pos, R, k / 6 * TAU) + UP * 4, 1, 1.6)
			end
		end)
	end)
end

-- ------------------------------------------------------------------ V: Inferno Pillar

-- The column itself: three shells of fire one inside the other, each a ridged funnel turning its own way, with
-- ribbons of white fire winding up round them. It stands for `hold` seconds, then thins and goes dark.
local function column(base: Vector3, h: number, r: number, hold: number)
	-- (the first look: a smooth yellow funnel alone read as a light pillar, thin at its foot) the funnels are only
	-- the glow inside and the swirl outside; the fire is the tiers of great tongues the pillar is built from
	local funnel = if ArtKit.has("ak_funnel") then "ak_funnel" else "pillar"
	local SHELLS = {
		{ d = 1.1, h = 1, from = WHITE_HOT, mid = YELLOW, t = 0.45, spin = 7 },
		{ d = 2.6, h = 0.8, from = ORANGE, mid = RED, t = 0.72, spin = -4 },
	}
	for k, s in SHELLS do
		local d, hh = r * 2 * s.d, h * s.h
		ArtTools.staged(funnel, {
			cf = CFrame.new(base + UP * hh * 0.06),
			size = Vector3.new(d * 0.5, hh * 0.12, d * 0.5),
			color = s.from,
			material = NEON,
			spin = s.spin,
			delay = (k - 1) * 0.03,
			stages = {
				{
					life = 0.16,
					toCF = CFrame.new(base + UP * hh / 2),
					toSize = Vector3.new(d, hh, d),
					toColor = s.mid,
					t = s.t,
					toT = s.t,
					ease = "expo",
				},
				{
					life = hold,
					toSize = Vector3.new(d * 1.12, hh * 1.05, d * 1.12),
					t = s.t,
					toT = s.t + 0.05,
					ease = "sine",
				},
				{
					life = 0.7,
					toCF = CFrame.new(base + UP * hh * 0.62),
					toSize = Vector3.new(d * 0.3, hh * 1.2, d * 0.3),
					toColor = DEEP,
					toT = 1,
					ease = "in",
				},
			},
		})
	end
	if ArtKit.has("ak_helix") then
		for k = 0, 1 do
			local d = r * 2 * (1.5 + 0.4 * k)
			ArtTools.staged("ak_helix", {
				cf = CFrame.new(base + UP * h * 0.05) * CFrame.Angles(0, k * math.pi, 0),
				size = Vector3.new(d * 0.6, h * 0.1, d * 0.6),
				color = YELLOW,
				material = NEON,
				spin = 10 - k * 3,
				delay = 0.04 + k * 0.03,
				stages = {
					{
						life = 0.2,
						toCF = CFrame.new(base + UP * h * 0.42) * CFrame.Angles(0, k * math.pi, 0),
						toSize = Vector3.new(d, h * 0.84, d),
						toColor = ORANGE,
						t = 0.2,
						toT = 0.2,
						ease = "expo",
					},
					{ life = hold - 0.1, toColor = RED, t = 0.2, toT = 0.35 },
					{
						life = 0.5,
						toSize = Vector3.new(d * 1.5, h, d * 1.5),
						toColor = RED,
						toT = 1,
						ease = "out",
					},
				},
			})
		end
	end
end

local function infernoPillar(c: Ctx)
	local spec = c.spec
	local times = ArtKit.pulses(spec)
	local t0 = times[1] or spec.hitAt
	local tEnd = times[#times] or (t0 + 0.8)
	local R = math.max(spec.radius or 10, 8)
	local H = 56
	local hold = math.max(1.2, tEnd - t0 + 0.5)
	local center = ArtKit.center(c)
	ArtKit.charge(c, { color = ORANGE, seconds = t0, strength = 1, dim = DIM })
	-- the caster: both hands burn, flames climb round the feet, embers rise
	cue(c, 0, function()
		alight(c, "RightHand", 2.4, t0 + 0.5, 0.3)
		alight(c, "LeftHand", 2.4, t0 + 0.5, 0.3)
		local r = ArtKit.root(c)
		if r then
			local feet = groundAt(c, r.Position)
			every(c, t0, 0.04, function(e)
				local k = e / t0
				local a = e * 11
				local p = ArtKit.onCircle(feet.pos, 3.2 - 1.2 * k, a)
				tongue(c, p, UP, 1.6 + 3 * k, 0.7 + 0.5 * k, 0.3, { layers = 2, quick = true })
				mote(ArtKit.inDisc(feet.pos, 4))
			end)
		end
	end)
	-- the target: the ground cracks and glows, flames ring it and close in, rings of heat fall inward, embers pour
	-- upward faster and faster
	cue(c, 0, function()
		local g = groundAt(c, center)
		if not ArtKit.seen(c, g.pos) then
			return
		end
		if ArtKit.has("ak_crack") then
			ArtTools.staged("ak_crack", {
				cf = FX.onGround(g, rnd(0, TAU)) + g.normal * 0.08,
				size = Vector3.new(R * 0.5, 0.14, R * 0.5),
				color = RED,
				material = NEON,
				stages = {
					{
						life = t0,
						toSize = Vector3.new(R * 2.5, 0.14, R * 2.5),
						toColor = YELLOW,
						t = 0.3,
						toT = 0,
						ease = "in",
					},
					{
						life = hold + 3.5,
						toColor = DEEP,
						t = 0,
						toT = 1,
						fadeAt = 0.5,
						ease = "linear",
					},
				},
			})
		end
		scorch(g, R * 0.8, t0 + 8)
		for i = 0, 3 do
			FX.after(i * t0 / 4.4, function()
				ArtKit.ring(c, {
					at = g.pos + UP * 0.5,
					r0 = R * 1.9,
					r1 = R * 0.3,
					life = t0 / 3.2,
					color = RED,
					toColor = YELLOW,
					height = 0.6,
					t0 = 0.25,
					ease = "in",
				})
			end)
		end
		every(c, t0, 0.02, function(e)
			local k = e / t0
			local a = e * 9 + rnd(0, 0.6)
			local rr = R * (1.15 - 0.35 * k)
			for s = 0, 2 do
				local p = ArtKit.onCircle(g.pos, rr, a + s * TAU / 3)
				tongue(c, p, UP, 2.4 + 7 * k, 1 + 1.6 * k, 0.28, { layers = 2, quick = true })
			end
			if math.random() < 0.3 + 0.6 * k then
				local p = ArtKit.inDisc(g.pos, R * 0.8)
				VolumeFX.puff({
					at = p,
					vel = UP * (10 + 40 * k),
					size = rnd(0.5, 0.9),
					toSize = 0.1,
					life = rnd(0.5, 0.9),
					colors = { YELLOW, ORANGE, RED },
					alpha = { 0, 0.2, 1 },
					minor = true,
				})
			end
		end)
	end)
	-- small spurts before the boom
	for i, at in { t0 - 0.34, t0 - 0.22, t0 - 0.1 } do
		cue(c, at, function()
			local g = groundAt(c, center)
			local p = ArtKit.inDisc(g.pos, R * 0.5)
			jet(c, p, UP, 8 + i * 5, 2.4 + i * 0.7)
			fireRing(c, p + UP * 0.4, 0.6, 3 + i, 0.24)
			ArtKit.punch(c, p, "light", ORANGE)
		end)
	end
	-- the eruption
	cue(c, t0, function()
		local g = groundAt(c, center)
		if not ArtKit.seen(c, g.pos) then
			return
		end
		ArtKit.flare(c, g.pos + UP * 4, R * 1.2, YELLOW, 0.2)
		column(g.pos, H, R * 0.5, hold)
		-- the pillar itself: tier on tier of great tongues of fire, each standing on the one below, coming again and
		-- again for as long as it stands
		local TIERS = {
			{ y = 0, h0 = 20, h1 = 30, w0 = 5.5, w1 = 8, r = 0.62 },
			{ y = 14, h0 = 18, h1 = 26, w0 = 5, w1 = 7, r = 0.5 },
			{ y = 28, h0 = 16, h1 = 24, w0 = 4.5, w1 = 6.5, r = 0.45 },
		}
		local function tierTongue(i: number, delay: number?)
			local tr = TIERS[i]
			local a = rnd(0, TAU)
			local out = Vector3.new(math.cos(a), 0, math.sin(a))
			tongue(
				c,
				g.pos + UP * tr.y + out * R * tr.r * rnd(0.5, 1),
				(UP + out * rnd(0.05, 0.22)).Unit,
				rnd(tr.h0, tr.h1),
				rnd(tr.w0, tr.w1),
				rnd(0.5, 0.75),
				{ hot = true, delay = delay }
			)
		end
		for i = 1, 3 do
			for _ = 1, ArtKit.n(c, 6, g.pos, 3) do
				tierTongue(i, (i - 1) * 0.05 + rnd(0, 0.06))
			end
		end
		local turn = 0
		every(c, hold, 0.04, function()
			turn += 1
			tierTongue(turn % 3 + 1)
		end)
		-- the fire inside it: bodies racing up the column
		every(c, hold, 0.05, function()
			local p = ArtKit.inDisc(g.pos, R * 0.4)
			local size = rnd(5, 7)
			if body(p + UP * 2, UP * rnd(70, 105), size, 1, rnd(0.45, 0.6), 0, 0.3) then
				heart(p + UP * 2, UP * rnd(80, 110), size * 0.5, 0.35, 0.3)
			end
		end)
		-- flames round its foot, leaning out
		every(c, hold, 0.06, function()
			local a = rnd(0, TAU)
			local out = Vector3.new(math.cos(a), 0, math.sin(a))
			tongue(
				c,
				g.pos + out * R * rnd(0.8, 1.15),
				(UP + out * 0.45).Unit,
				rnd(7, 12),
				rnd(2.4, 3.6),
				rnd(0.4, 0.6),
				{ hot = true, layers = 2, quick = true }
			)
		end)
		-- rings of fire climbing it
		local rings = 0
		every(c, hold, 0.11, function()
			rings += 1
			local y = 4 + ((rings * 7) % (H - 8))
			fireRing(c, g.pos + UP * y, R * 0.6, R * 1.3, 0.34, nil, true)
		end)
		-- the cap: fire rolling out sideways at the top
		FX.after(0.2, function()
			guard("cap", function()
				local top = g.pos + UP * (H - 6)
				if not ArtKit.seen(c, top) then
					return
				end
				for _ = 1, ArtKit.n(c, 14, top, 6) do
					local a = rnd(0, TAU)
					body(
						top + VolumeFX.dir() * 3,
						Vector3.new(math.cos(a), rnd(-0.1, 0.3), math.sin(a)) * rnd(28, 46),
						rnd(9, 13),
						1,
						rnd(0.7, 1),
						4,
						2
					)
				end
				fireRing(c, top, R * 0.5, R * 2.6, 0.6)
			end)
		end)
		blast(
			c,
			g.pos + UP * 0.6,
			R * 0.9,
			{ crown = true, tongues = 12, quiet = true, smoke = false }
		)
		ArtKit.dome(c, {
			at = g.pos,
			r0 = 3,
			r1 = R * 2.2,
			life = 0.4,
			color = Color3.fromRGB(255, 196, 130),
			t0 = 0.55,
		})
		-- kept inside the blast: at R * 2.2 it rolled over a caster 20 studs off and stood as a brown wall in the camera
		ArtKit.groundWave(c, g, R * 1.25, ASH, 0.4, T.dustSoft, 0.8)
		ArtKit.punch(c, g.pos, "ultimate", ORANGE)
	end)
	-- every pulse: the foot of the column blows out again
	for i, at in times do
		cue(c, at, function()
			local g = groundAt(c, center)
			if not ArtKit.seen(c, g.pos) then
				return
			end
			fireRing(c, g.pos + UP * 0.5, R * 0.4, R * (1.5 + 0.12 * i), 0.36)
			charred(c, g.pos + UP, UP, 46, 7, 1.1)
			for _ = 1, ArtKit.n(c, 14, g.pos, 5) do
				local a = rnd(0, TAU)
				ember(
					g.pos + UP * 2,
					Vector3.new(math.cos(a), 0, math.sin(a)) * rnd(22, 44) + UP * rnd(14, 34),
					rnd(0.4, 0.7),
					rnd(1, 1.8)
				)
			end
			ArtKit.light(g.pos + UP * 6, ORANGE, 60, 4, 0.3)
			if i > 1 then
				ArtKit.punch(c, g.pos, "heavy", ORANGE)
			end
		end)
	end
	-- the aftermath: the column goes to smoke, the crater glows, the ground burns for seconds
	cue(c, t0 + hold, function()
		local g = groundAt(c, center)
		if not ArtKit.seen(c, g.pos) then
			return
		end
		ArtKit.crater(c, g, R * 0.9, { glow = ORANGE, life = 6, rocks = 12 })
		groundFire(c, g, R * 1.15, 5, 1.6)
		local col = 3.4
		every(c, col, 0.1, function(e)
			local left = 1 - e / col
			local y = rnd(2, H * (0.35 + 0.5 * e / col))
			smoke(
				c,
				g.pos + UP * y + VolumeFX.dir() * 3,
				1,
				2.2 + 1.4 * left,
				if math.random() < 0.5 then SOOT else ASH
			)
			if math.random() < 0.6 * left then
				tongue(
					c,
					g.pos + UP * rnd(0, 10) + VolumeFX.dir() * R * 0.4,
					UP,
					rnd(6, 11),
					rnd(2, 3),
					rnd(0.5, 0.8),
					{ layers = 2, quick = true }
				)
			end
		end)
		every(c, 4.5, 0.06, function()
			mote(ArtKit.inDisc(g.pos, R * 1.3) + UP * rnd(0, 3))
		end)
	end)
end

-- ------------------------------------------------------------------ F: Flame Jet

-- The dash rides a jet: fire blasts back off the hands and feet for as long as the dash lasts, the ground it crosses
-- is left burning in a line, and it lands in a burst.
local function flameJet(c: Ctx)
	local spec = c.spec
	local hitT = spec.hitAt
	local dash = math.max(spec.activeFor, 0.2)
	ArtKit.charge(c, { color = ORANGE, seconds = hitT, strength = 0.5 })
	cue(c, 0, function()
		alight(c, "RightFoot", 1.5, hitT + dash + 0.2, 0.12)
		alight(c, "LeftFoot", 1.5, hitT + dash + 0.2, 0.12)
		alight(c, "RightHand", 1.4, hitT + dash + 0.2, 0.12)
		alight(c, "LeftHand", 1.4, hitT + dash + 0.2, 0.12)
	end)
	cue(c, hitT, function()
		local r = ArtKit.root(c)
		if not r then
			return
		end
		local fwd = ArtKit.basis(c)
		local g = groundAt(c, r.Position)
		if not ArtKit.seen(c, g.pos) then
			return
		end
		-- the launch
		blast(c, g.pos + UP * 1.2 - fwd * 1.5, 5, { dir = (-fwd + UP * 0.4).Unit })
		fireRing(c, r.Position, 1, 7, 0.3, fwd)
		ArtKit.groundWave(c, g, 7, ASH, 0.35, T.dustSoft, 0.9)
		groundFire(c, g, 3, 1.6)
		ArtKit.punch(c, g.pos, "skill", ORANGE)
		-- the ride: the jet and the burning line
		local lastFire = r.Position
		tick(c, dash + 0.05, function()
			local root = ArtKit.root(c)
			if not root then
				return
			end
			local p = root.Position
			for _ = 1, 3 do
				local at = p - fwd * 1.2 + VolumeFX.dir() * 1.2
				body(
					at,
					-fwd * rnd(30, 50) + VolumeFX.dir() * 5,
					rnd(2.2, 3.4),
					1.5,
					rnd(0.3, 0.45),
					8,
					3.5
				)
			end
			heart(p - fwd * 1.5, -fwd * 40, 1.6, 0.22, 3.5)
			if math.random() < 0.7 then
				ember(p, (-fwd + VolumeFX.dir() * 0.6).Unit * rnd(14, 28) + UP * rnd(3, 9))
			end
			if (p - lastFire).Magnitude > 3.2 then
				lastFire = p
				local gp = groundAt(c, p)
				groundFire(c, gp, 2.2, 1.5, 1.1)
				tongue(c, gp.pos, UP, rnd(4, 6.5), rnd(1.6, 2.2), 0.5, { hot = true })
				fireRing(c, p, 0.8, 3.6, 0.24, fwd)
			end
		end)
	end)
	cue(c, hitT + dash, function()
		local r = ArtKit.root(c)
		if not r then
			return
		end
		local fwd = ArtKit.basis(c)
		local g = groundAt(c, r.Position + fwd * 2)
		if not ArtKit.seen(c, g.pos) then
			return
		end
		blast(c, g.pos + UP * 2, 6.5, { dir = (fwd + UP * 0.6).Unit })
		fireRing(c, g.pos + UP * 0.5, 1.2, 9, 0.36)
		groundFire(c, g, 4, 2.2, 1.2)
		charred(c, g.pos + UP, (fwd + UP).Unit, 32, 6, 0.8)
		ArtKit.punch(c, g.pos, "heavy", ORANGE)
	end)
end

-- ------------------------------------------------------------------ the M1 chain (the fire clips Fire_M1_1..4)

type M1Strike = { part: string, base: string, big: boolean }

local M1: { M1Strike } = {
	{ part = "LeftHand", base = "LeftUpperArm", big = false }, -- the straight
	{ part = "RightHand", base = "RightUpperArm", big = false }, -- the cross
	{ part = "LeftHand", base = "LeftUpperArm", big = false }, -- the uppercut
	{ part = "RightFoot", base = "RightUpperLeg", big = true }, -- the finisher kick
}

local function m1(c: Ctx)
	local spec = c.spec
	local idx = math.clamp(spec.index, 1, #M1)
	local m = M1[idx]
	local hitT = spec.hitAt
	local s = if m.big then 1.4 else 1 + (idx - 1) * 0.08
	cue(c, 0, function()
		alight(c, m.part, 1.5 * s, hitT + 0.28, math.max(0.05, hitT * 0.6))
	end)
	cue(c, 0.02, function()
		trail(c, m.part, hitT + 0.06, 1.15 * s)
	end)
	cue(c, hitT, function()
		local r = ArtKit.root(c)
		local part = ArtKit.part(c, m.part)
		if not r or not part then
			return
		end
		local p = part.Position
		if not ArtKit.seen(c, p) then
			return
		end
		local fwd, right = ArtKit.basis(c)
		local base = ArtKit.part(c, m.base)
		local d = if base and (p - base.Position).Magnitude > 0.1
			then (p - base.Position).Unit
			else fwd
		if m.big or d:Dot(fwd) < 0.2 then
			d = (fwd + UP * 0.12).Unit
		end
		if idx == 3 then
			d = (fwd * 0.6 + UP).Unit -- the uppercut throws its fire up past the head
		end
		jet(c, p + d * 0.3, d, 5.5 * s, 2.6 * s)
		FX.after(0.04, function()
			blast(c, p + d * 4 * s, 2.7 * s, { dir = d, smoke = m.big, ring = true, tongues = 5 })
		end)
		if m.big then
			-- the finisher: a wide crescent of fire swept across the front, the ground under it left burning
			if ArtKit.has("ak_slash") then
				for k = 0, 1 do
					FX.mesh("ak_slash", {
						cf = CFrame.lookAt(
							r.Position + fwd * 2 + UP * 0.4,
							r.Position + fwd * 8 + UP * 3.4
						),
						size = Vector3.new(7, 0.5, 4) * (1 - 0.35 * k),
						toSize = Vector3.new(15, 0.9, 9) * (1 - 0.35 * k),
						color = if k == 0 then ORANGE else YELLOW,
						toColor = if k == 0 then RED else ORANGE,
						material = NEON,
						t = if k == 0 then 0.12 else 0,
						toT = 1,
						fadeAt = 0.35,
						life = 0.3 + 0.08 * k,
						ease = "expo",
					})
				end
			end
			for k = -2, 2 do
				local dir = (fwd + right * k * 0.38).Unit
				tongue(
					c,
					r.Position + dir * 5 - UP * 2.4,
					(UP + dir * 0.35).Unit,
					rnd(5, 7.5),
					rnd(1.8, 2.6),
					0.5,
					{
						hot = true,
						delay = math.abs(k) * 0.02,
					}
				)
			end
			local g = groundAt(c, r.Position + fwd * 5)
			groundFire(c, g, 3.4, 1.8, 1.1)
			fireRing(c, g.pos + UP * 0.5, 1, 7.5, 0.32)
			charred(c, g.pos + UP * 0.5, (fwd + UP).Unit, 28, 5, 0.7)
			ArtKit.punch(c, p, "skill", ORANGE)
		else
			ArtKit.punch(c, p, "light", ORANGE)
		end
	end)
end

-- ------------------------------------------------------------------ hits

-- Every hit Flame lands: the fire bursts on the body and catches (flames lick up off it for a moment, embers shake
-- off, soot curls away); heavy hits and up leave the ground under the victim burning.
local function hit(victim: Model, _spec: Spec?, pos: Vector3, mine: boolean, tier: string)
	guard("hit", function()
		local root = FX.rootOf(victim)
		local p = if root then root.Position else pos
		if FX.detail(p, mine) <= 0 then
			return
		end
		local s = ArtTools.TIER_SIZE[tier] or 1.2
		local c = ArtTools.fakeCtx(victim, mine, p, PAL)
		local prev = FX.others
		FX.others = not mine
		local torso = FX.partOf(victim, "UpperTorso")
		local chest = if torso then torso.Position else p + UP * 0.8
		blast(
			c,
			chest,
			2.2 * s,
			{ smoke = s >= 1.5, ring = s >= 1.3, tongues = math.floor(3 + 2 * s) }
		)
		-- the body is alight
		local burn = 0.7 + 0.3 * s
		every(c, burn, 0.04, function(e)
			local part = FX.partOf(victim, ArtTools.BODY[math.random(1, #ArtTools.BODY)])
			if not part then
				return
			end
			local left = 1 - e / burn
			VolumeFX.puff({
				at = part.Position + VolumeFX.dir() * 0.6,
				vel = Vector3.new(rnd(-1, 1), rnd(5, 9), rnd(-1, 1)),
				size = rnd(0.9, 1.5) * math.sqrt(s) * (0.4 + 0.6 * left),
				toSize = 0.2,
				life = rnd(0.3, 0.5),
				colors = WARM,
				alpha = WARM_A,
				rise = 16,
				drag = 1.5,
				flicker = 0.3,
				minor = true,
			})
			if math.random() < 0.25 then
				ember(part.Position, VolumeFX.dir(0.7) * rnd(6, 14))
			end
		end)
		for _ = 1, ArtKit.n(c, math.floor(2 + s * 1.5), p, 2) do
			local part = FX.partOf(victim, ArtTools.BODY[math.random(1, #ArtTools.BODY)])
			if part then
				tongue(
					c,
					part.Position,
					(UP + VolumeFX.dir() * 0.3).Unit,
					rnd(2.2, 3.4) * math.sqrt(s),
					rnd(0.8, 1.2) * math.sqrt(s),
					rnd(0.4, 0.6),
					{
						layers = 2,
						quick = true,
						hot = true,
						delay = rnd(0, 0.15),
					}
				)
			end
		end
		if s >= 1.5 then
			local g = FX.ground(p, victim)
			groundFire(c, g, 1.8 * s, 1.6 + 0.4 * s, 1)
			fireRing(c, g.pos + UP * 0.4, 0.8, 3.2 * s, 0.3)
		end
		ArtTools.bodyFlash(kit, c, victim, ORANGE, YELLOW, 0.4, 0.2)
		if FX.isMine(victim) then
			FX.shake(0.3 * s)
			FX.flash(ORANGE, 0.06 * s, 0.3)
		end
		FX.others = prev
	end)
end

-- ------------------------------------------------------------------ the module

local MOVES: { [string]: (Ctx) -> () } = {
	fire_fist = fireFist,
	fireball = fireball,
	flame_ring = flameRing,
	inferno_pillar = infernoPillar,
	flame_jet = flameJet,
}

local Flame: ArtsRegistry.ArtModule = {
	cast = function(c: Ctx)
		local fn = MOVES[c.spec.id]
		if fn then
			guard(`cast {c.spec.id}`, function()
				fn(c)
			end)
		end
	end,
	m1 = function(c: Ctx)
		guard("m1", function()
			m1(c)
		end)
	end,
	flies = { fireball = true },
	flight = fireballFlight,
	hit = hit,
}

return Flame
