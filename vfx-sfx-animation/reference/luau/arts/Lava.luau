--!strict
-- Lava (fire, Phase Art): its own module for the Arts overhaul (docs/ARTS_OVERHAUL.md). The concept, every move's
-- beats and the captures are in docs/arts/lava.md.
--
-- The ground itself melts. Everything Lava does cracks the floor, pulls molten rock up out of it, throws it in heavy
-- arcs that fall back under real gravity and leaves the ground changed: glowing flows, seething pools, crust plates,
-- basalt rubble, smoke. Then it cools, yellow-white to orange to red to a black crust, over seconds.
--   molten     Neon: lumpy lobes (squashed ellipsoids, half sunk) that spread and cool, blobs (a white-hot heart in a
--              half see-through orange glow), fountains of blobs; white-hot only for a flash
--   crusted    CrackedLava rock (bombs, the boulder, the fist, crust rafts and margins, the volcano, the surf board)
--   solid      Basalt (plates, shrapnel, rubble, the island under the caster); WaterFX rocks and chunks clatter
--   soft       ash smoke, dust and steam only (the soft sheets)
-- Shape language: blobs that droop, swell and burst; jagged plates that heave, tilt and sink; flows; parabolic arcs;
-- fountains that gush up and slump back. Motion: swell, burst, slump, crust. (The first quick check, 2026-11-08:
-- big translucent flash balls and domes, flat discs and painted rings on the ground, yellow cracks and smooth glowing
-- cylinders all read as flat images or light pillars, so none of those carry anything here.)
--
-- Drawn as the caster's (cue, tickers), on effect time only, far casts skipped (ArtKit.seen/n), garnish `minor`.
-- Every ticker and cue body runs under pcall: a runtime error in an Art must never break casting or FX's frame loop.

local ArtKit = require(script.Parent.Parent.ArtKit)
local ArtsRegistry = require(script.Parent.Parent.ArtsRegistry)
local FX = require(script.Parent.Parent.FX)
local T = require(script.Parent.Parent.FXTemplates)
local VolumeFX = require(script.Parent.Parent.VolumeFX)
local WaterFX = require(script.Parent.Parent.WaterFX)

type Ctx = ArtKit.Ctx
type Spec = ArtKit.Spec

-- ------------------------------------------------------------------ Lava's own palette (FXTemplates' is Meteor's)

local WHITE_HOT = Color3.fromHex("#FFF8E1") -- a flash's first frame or two only
local HEAT = Color3.fromHex("#FFD447") -- yellow-white: the heart of anything molten
local MOLTEN = Color3.fromHex("#FF5E0A") -- molten orange: flowing lava, glow shells, droplets
local EMBER = Color3.fromHex("#D2300A") -- red: cooling surfaces, edges
local CRUST = Color3.fromHex("#4C0E05") -- black-red: the last glow before black
local BASALT = Color3.fromHex("#1D1614") -- black rock
local CRAG = Color3.fromRGB(120, 34, 14) -- CrackedLava tinted this: dark crust with glowing seams
local ASH = Color3.fromRGB(118, 106, 100) -- big ash clouds (the smoke sheet darkens any tint)
local SOOT = Color3.fromRGB(92, 78, 72) -- small smoke wisps
local STEAM = Color3.fromHex("#EEEAE6") -- lava meeting water
local SCORCH = Color3.fromRGB(30, 22, 19)
local DIM = Color3.fromRGB(255, 104, 52) -- the ultimate's charge tints the world toward this

local PAL: ArtKit.Palette = { core = HEAT, mid = MOLTEN, edge = EMBER }

local NEON = Enum.Material.Neon
local LAVA = Enum.Material.CrackedLava
local ROCK = Enum.Material.Basalt

local UP = Vector3.yAxis
local HANDOFF = 0.004 -- a staged mesh's next stage is made this long before the last ends (no gap frame)
local FLAT = CFrame.Angles(0, 0, math.pi / 2) -- a cylinder (axis X) turned so its axis is the frame's Y
local STAND = CFrame.Angles(math.pi / 2, 0, 0) -- a flat plate (thin along Y) stood on edge
local TAU = math.pi * 2

-- ------------------------------------------------------------------ small helpers

local function rnd(a: number, b: number): number
	return a + (b - a) * math.random()
end

local function guard(where: string, fn: () -> ...any)
	local ok, err = pcall(fn)
	if not ok then
		warn(`[Lava] {where}: {err}`)
	end
end

-- fn at `t` into the cast (ArtKit.cue: late casts skip what is long over), under pcall.
local function cue(c: Ctx, t: number, fn: () -> ())
	ArtKit.cue(c, t, function()
		guard("cue", fn)
	end)
end

-- A per-frame ticker drawn as the caster's; an error stops it (FX runs tickers inside its frame loop).
local function tick(c: Ctx, life: number, fn: (e: number) -> ()): FX.TickHandle
	local handle: FX.TickHandle? = nil
	handle = ArtKit.tickAs(c, life, function(e)
		local ok, err = pcall(fn :: (number) -> ...any, e)
		if not ok then
			warn(`[Lava] ticker: {err}`)
			if handle then
				handle.stop()
			end
		end
	end)
	return handle :: FX.TickHandle
end

-- fn(e) about every `step` seconds of effect time for `life` (less often on low graphics; slow motion safe).
local function every(c: Ctx, life: number, step: number, fn: (e: number) -> ()): FX.TickHandle
	local nextAt = 0
	return tick(c, life, function(e)
		if e < nextAt then
			return
		end
		nextAt = e + step / math.max(FX.quality(), 0.35)
		fn(e)
	end)
end

local function piece(name: string, fallback: string): string
	return if ArtKit.has(name) then name else fallback
end

local ROCKS = { "rock_a", "rock_b", "rock_c" }

-- A crag of rock: the Art kit's craggy rock when it is loaded, else the main kit's.
local function rockPiece(): string
	if math.random() < 0.7 and ArtKit.has("ak_meteor") then
		return "ak_meteor"
	end
	return ROCKS[math.random(1, 3)]
end

local function rockPieces(): { string }
	if ArtKit.has("ak_meteor") then
		return { "ak_meteor", "ak_meteor", "rock_c", "rock_a" }
	end
	return ROCKS
end

-- A jagged plate lying flat (thin along Y): crust, flagstones of basalt.
local function platePiece(): string
	if ArtKit.has("ak_crust") then
		return "ak_crust"
	end
	return if math.random() < 0.5 then "slab_a" else "slab_b"
end

local function spinCF(): CFrame
	return CFrame.Angles(rnd(0, TAU), rnd(0, TAU), rnd(0, TAU))
end

local function inDisc(p: Vector3, r: number): Vector3
	return ArtKit.inDisc(p, r)
end

local function groundAt(c: Ctx, p: Vector3): FX.Ground
	return FX.ground(p + Vector3.new(0, 3, 0), c.model, 60)
end

-- A point as a Ground (a vent high on a cone, where a raycast would find the cone's foot).
local function groundPoint(p: Vector3): FX.Ground
	return { pos = p, normal = UP, material = LAVA, color = MOLTEN, hit = true }
end

-- Terrain water comes back from FX.ground as Glass.
local function isWet(g: FX.Ground): boolean
	return g.material == Enum.Material.Glass or g.material == Enum.Material.Water
end

-- Seconds for something thrown up at `vy` from `h` above the ground to land, under `grav`.
local function landTime(vy: number, h: number, grav: number): number
	return (vy + math.sqrt(math.max(0, vy * vy + 2 * grav * math.max(h, 0)))) / grav
end

-- The launch velocity that carries a lob from `from` to `to` in `flight` seconds under `grav`.
local function lobVel(from: Vector3, to: Vector3, flight: number, grav: number): Vector3
	local d = to - from
	return Vector3.new(d.X / flight, d.Y / flight + 0.5 * grav * flight, d.Z / flight)
end

local function fakeCtx(model: Model, mine: boolean, at: Vector3): Ctx
	return {
		model = model,
		spec = {} :: any,
		dir = Vector3.zero,
		point = at,
		late = 0,
		mine = mine,
		pal = PAL,
	}
end

-- An invisible anchored part a stream rides on (a bomb's smoke trail), destroyed after `seconds`.
local function carrier(at: Vector3, seconds: number): Part
	local p = Instance.new("Part")
	p.Name = "EB_LavaCarrier"
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Transparency = 1
	p.Size = Vector3.one * 0.4
	p.CFrame = CFrame.new(at)
	p.Parent = FX.folder()
	FX.after(seconds, function()
		p:Destroy()
	end)
	return p
end

-- ------------------------------------------------------------------ staged meshes (rise, hold, sink; cooling)

type Stage = {
	life: number,
	toCF: CFrame?, -- where this stage ends (it starts where the last ended)
	toSize: Vector3?,
	toColor: Color3?,
	t: number?, -- transparency at the stage's start (default: where the last ended)
	toT: number?, -- at its end (default: its start)
	fadeAt: number?,
	ease: FX.Ease?,
}

type StagedOpts = {
	cf: CFrame,
	size: Vector3,
	color: Color3,
	material: Enum.Material?,
	follow: BasePart?,
	delay: number?,
	stages: { Stage },
}

-- One mesh played through stages, each an FX.mesh made at the hand-off of the one before (so a rise can hold and
-- then sink, or a pool cool through its colours, without one long mesh whose easing runs over its whole life).
local function staged(name: string, o: StagedOpts)
	local function run(i: number, cf: CFrame, size: Vector3, color: Color3, tr: number)
		local s = o.stages[i]
		if not s then
			return
		end
		local cf1 = s.toCF or cf
		local size1 = s.toSize or size
		local color1 = s.toColor or color
		local t0 = if s.t ~= nil then s.t else tr
		local t1 = if s.toT ~= nil then s.toT else t0
		FX.mesh(name, {
			cf = cf,
			toCF = cf1,
			size = size,
			toSize = size1,
			color = color,
			toColor = color1,
			material = o.material or NEON,
			t = t0,
			toT = t1,
			fadeAt = s.fadeAt or 0,
			life = s.life,
			ease = s.ease or "out",
			follow = o.follow,
		})
		if o.stages[i + 1] then
			FX.after(math.max(0, s.life - HANDOFF), function()
				guard("stage", function()
					run(i + 1, cf1, size1, color1, t1)
				end)
			end)
		end
	end
	if o.delay and o.delay > 0 then
		FX.after(o.delay, function()
			guard("stage", function()
				run(1, o.cf, o.size, o.color, 0)
			end)
		end)
	else
		run(1, o.cf, o.size, o.color, 0)
	end
end

-- Molten rock spreading over `grow` to `toSize`, then cooling yellow-white, orange, red, black crust over `life`
-- (three colour stages: a straight blend from yellow to dark red runs through a dull brown).
local function cooling(grow: number, life: number, toSize: Vector3, fadeAt: number?): { Stage }
	local rest = math.max(0.3, life - grow)
	return {
		{ life = grow, toSize = toSize, toColor = HEAT, t = 0, toT = 0, ease = "out" },
		{ life = rest * 0.24, toColor = MOLTEN, t = 0, toT = 0, ease = "linear" },
		{ life = rest * 0.34, toColor = EMBER, t = 0, toT = 0.04, ease = "linear" },
		{
			life = rest * 0.42,
			toColor = CRUST,
			t = 0.04,
			toT = 1,
			fadeAt = fadeAt or 0.45,
			ease = "linear",
		},
	}
end

-- A lobe of lava lying on the ground from a to b: a squashed Neon ellipsoid half sunk into the ground (a low
-- glowing mound with a rounded edge), spreading out white-hot and cooling to crust over `life`.
local function lobe(a: Vector3, b: Vector3, w: number, h: number, life: number, delay: number?)
	local d = b - a
	local len = d.Magnitude
	local mid = (a + b) / 2
	local cf = if len > 0.05
		then CFrame.lookAt(mid, b)
		else CFrame.new(mid) * CFrame.Angles(0, rnd(0, TAU), 0)
	local size = Vector3.new(w, h, len + w * 0.7)
	staged("ball", {
		cf = cf,
		size = size * 0.3,
		color = WHITE_HOT,
		delay = delay,
		stages = cooling(0.14, life, size),
	})
end

-- A flow of lava along points: a chain of lobes laid one after another over `travel` seconds (a crusted blob
-- pushing at the front when `front`), each cooling where it lies.
local function flow(
	pts: { Vector3 },
	w0: number,
	w1: number,
	h: number,
	life: number,
	travel: number,
	front: boolean?
)
	local n = #pts - 1
	for i = 1, n do
		local delay = travel * (i - 1) / math.max(n, 1)
		local w = w0 + (w1 - w0) * (i - 1) / math.max(1, n - 1)
		lobe(pts[i], pts[i + 1], w, h, math.max(0.6, life - delay), delay)
		if front then
			FX.mesh("ball", {
				cf = CFrame.new(pts[i] + UP * h * 0.35),
				toCF = CFrame.new(pts[i + 1] + UP * h * 0.35),
				size = Vector3.new(w * 1.05, h * 1.25, w * 1.05),
				color = MOLTEN,
				material = LAVA,
				t = 0,
				toT = 0,
				life = math.max(0.03, travel / math.max(n, 1)),
				delay = delay,
				ease = "linear",
			})
		end
	end
end

-- ------------------------------------------------------------------ molten pieces

-- A white-hot flash cooling to `color`: the heart of a burst for a frame or two (small and short: big translucent
-- balls read as flat discs), with a light for the big ones.
local function flash(
	c: Ctx,
	at: Vector3,
	size: number,
	color: Color3,
	life: number?,
	light: boolean?
)
	if not ArtKit.seen(c, at) then
		return
	end
	local l = life or 0.16
	FX.mesh("ball", {
		cf = CFrame.new(at),
		size = Vector3.one * size * 0.35,
		toSize = Vector3.one * size * 0.9,
		color = WHITE_HOT,
		toColor = HEAT,
		t = 0,
		toT = 1,
		fadeAt = 0.25,
		life = l,
		ease = "expo",
	})
	FX.mesh("ball", {
		cf = CFrame.new(at),
		size = Vector3.one * size * 0.5,
		toSize = Vector3.one * size * 1.25,
		color = color,
		toColor = EMBER,
		t = 0.55,
		toT = 1,
		life = l * 1.3,
		ease = "out",
	})
	if light then
		FX.light(at, MOLTEN, math.min(40, size * 3), 2, 0.5, true)
	end
end

-- A molten droplet: a glowing ball cooling yellow-white, orange, red, crust as it flies, falling under `grav`.
local function drop(
	at: Vector3,
	vel: Vector3,
	size: number,
	life: number,
	grav: number?,
	minor: boolean?,
	drag: number?
)
	VolumeFX.puff({
		at = at,
		vel = vel,
		size = size,
		toSize = size * 0.5,
		life = life,
		colors = { HEAT, MOLTEN, EMBER, CRUST },
		alpha = { 0, 0.08, 0.3, 1 },
		rise = -(grav or 60),
		drag = drag or 0.25,
		flicker = 0.1,
		minor = minor,
	})
end

-- A big molten blob: one glowing Neon ball, white-hot or orange at birth, cooling through red to crust as it flies
-- (a yellow heart inside an orange glow read as a bullseye); with `crust` it is a ball of crusted molten rock instead
-- (CrackedLava, so it is textured and shaded: a gush of flat glowing balls alone read as a ball pit).
local function blob(
	at: Vector3,
	vel: Vector3,
	size: number,
	life: number,
	grav: number?,
	drag: number?,
	minor: boolean?,
	crust: boolean?
)
	if crust then
		VolumeFX.puff({
			at = at,
			vel = vel,
			size = size * 1.1,
			toSize = size * 0.7,
			life = life,
			colors = { MOLTEN, MOLTEN, CRAG, BASALT },
			alpha = { 0, 0, 0.1, 1 },
			material = LAVA,
			rise = -(grav or 60),
			drag = drag or 0.25,
			minor = minor,
		})
		return
	end
	VolumeFX.puff({
		at = at,
		vel = vel,
		size = size,
		toSize = size * 0.55,
		life = life,
		colors = if math.random() < 0.5
			then { HEAT, MOLTEN, EMBER, CRUST }
			else { MOLTEN, MOLTEN, EMBER, CRUST },
		alpha = { 0.12, 0.16, 0.35, 1 },
		rise = -(grav or 60),
		drag = drag or 0.25,
		flicker = 0.14,
		minor = minor,
	})
end

-- A blast's swelling body: a lumpy cluster of molten balls (one of them crusted rock) that grow as they drag to a
-- stop (v0 / drag studs).
local function mass(
	at: Vector3,
	vel: Vector3,
	size: number,
	toSize: number,
	life: number,
	drag: number
)
	for k = 1, 3 do
		local off = VolumeFX.dir() * size * 0.35
		VolumeFX.puff({
			at = at + off,
			vel = vel * rnd(0.85, 1.1) + off * 4,
			size = size * rnd(0.6, 0.9),
			toSize = toSize * (if k == 3 then rnd(0.4, 0.55) else rnd(0.55, 0.85)),
			life = life * rnd(0.9, 1.1),
			colors = if k == 1
				then { WHITE_HOT, HEAT, MOLTEN, EMBER }
				elseif k == 2 then { HEAT, MOLTEN, EMBER, CRUST }
				else { MOLTEN, MOLTEN, CRAG, BASALT },
			alpha = if k == 3 then { 0, 0, 0.15, 1 } else { 0, 0.05, 0.3, 1 },
			material = if k == 3 then LAVA else nil,
			rise = -6,
			drag = drag,
			flicker = if k == 3 then 0 else 0.1,
			minor = k > 1,
		})
	end
end

-- A spark of heat drifting up.
local function ember(at: Vector3)
	VolumeFX.puff({
		at = at,
		vel = Vector3.new(rnd(-2, 2), rnd(5, 11), rnd(-2, 2)),
		size = rnd(0.25, 0.45),
		toSize = 0.05,
		life = rnd(0.6, 1.1),
		colors = { HEAT, MOLTEN, EMBER },
		alpha = { 0, 0.1, 1 },
		rise = 3,
		drag = 1.2,
		flicker = 0.3,
		minor = true,
	})
end

-- A crusted lava chunk (CrackedLava rock) flying a ballistic arc, tumbling, in a glow when `glow`.
local function crustRock(
	at: Vector3,
	vel: Vector3,
	size: number,
	life: number,
	grav: number,
	glow: boolean?
)
	FX.mesh(rockPiece(), {
		cf = CFrame.new(at) * spinCF(),
		size = Vector3.new(rnd(0.8, 1.2), rnd(0.7, 1.05), rnd(0.8, 1.2)) * size,
		color = MOLTEN,
		toColor = EMBER,
		material = LAVA,
		t = 0,
		toT = 1,
		fadeAt = 0.92,
		life = life,
		vel = vel,
		grav = grav,
		tumble = Vector3.new(rnd(-5, 5), rnd(-5, 5), rnd(-5, 5)),
	})
	if glow then
		FX.mesh("ball", {
			cf = CFrame.new(at),
			size = Vector3.one * size * 1.6,
			toSize = Vector3.one * size * 1.2,
			color = MOLTEN,
			toColor = EMBER,
			t = 0.6,
			toT = 1,
			fadeAt = 0.6,
			life = life,
			vel = vel,
			grav = grav,
		})
	end
end

local function smoke(c: Ctx, at: Vector3, count: number, scale: number, color: Color3?)
	ArtKit.sheet(c, at, T.fireSmoke, count, color or SOOT, scale)
end

local function steam(c: Ctx, at: Vector3, count: number, scale: number)
	ArtKit.sheet(c, at, T.fireSmoke, count, STEAM, scale)
end

-- Real basalt rocks thrown out of `at` (they clatter, lie there and sink).
local function basalt(
	c: Ctx,
	at: Vector3,
	dir: Vector3,
	speed: number,
	count: number,
	size: number,
	minor: boolean?
)
	if not ArtKit.seen(c, at) then
		return
	end
	WaterFX.rocks({
		at = at,
		dir = dir,
		speed = speed,
		count = ArtKit.n(c, count, at, 1),
		size = size,
		spread = 0.75,
		color = BASALT,
		material = ROCK,
		ignore = c.model,
		minor = minor,
	})
end

-- Glowing chunks of crusted lava thrown out of `at`.
local function hotRocks(
	c: Ctx,
	at: Vector3,
	dir: Vector3,
	speed: number,
	count: number,
	size: number,
	minor: boolean?
)
	if not ArtKit.seen(c, at) then
		return
	end
	WaterFX.chunks({
		at = at,
		dir = dir,
		speed = speed,
		count = ArtKit.n(c, count, at, 1),
		size = size,
		spread = 0.8,
		color = MOLTEN,
		material = LAVA,
		ignore = c.model,
		pieces = rockPieces(),
		round = true,
		solid = true,
		grav = 150,
		rest = 0.8,
		minor = minor,
	})
end

-- ------------------------------------------------------------------ the ground

local function scorch(g: FX.Ground, r: number, life: number, delay: number?)
	FX.mesh("decal", {
		tex = "scorch",
		cf = FX.onGround(g, math.random() * 6) + g.normal * 0.03,
		size = Vector3.new(r * 2.3, 0.05, r * 2.3),
		color = SCORCH,
		t = 0.15,
		toT = 1,
		fadeAt = 0.6,
		life = life,
		delay = delay,
	})
end

-- Glowing cracks over the ground (the Art kit's radial crack in red-orange, never yellow: yellow read as
-- lightning), growing r0 to r1.
local function cracks(
	g: FX.Ground,
	r0: number,
	r1: number,
	life: number,
	color: Color3,
	delay: number?,
	t0: number?
)
	if ArtKit.has("ak_crack") then
		FX.mesh("ak_crack", {
			cf = FX.onGround(g, math.random() * 6) + g.normal * 0.08,
			size = Vector3.new(r0 * 2, 0.2, r0 * 2),
			toSize = Vector3.new(r1 * 2, 0.35, r1 * 2),
			color = MOLTEN,
			toColor = color,
			t = t0 or 0.15,
			toT = 1,
			fadeAt = 0.55,
			life = life,
			delay = delay,
			ease = "out",
		})
	else
		FX.mesh("decal", {
			tex = "crack",
			cf = FX.onGround(g, math.random() * 6) + g.normal * 0.05,
			size = Vector3.new(r0 * 2, 0.05, r0 * 2),
			toSize = Vector3.new(r1 * 2, 0.05, r1 * 2),
			color = MOLTEN,
			toColor = color,
			glow = 1.6,
			t = t0 or 0.15,
			toT = 1,
			fadeAt = 0.55,
			life = life,
			delay = delay,
			ease = "out",
		})
	end
end

-- A shockwave racing out over the ground: a ring of molten lumps racing out along their own lines (a torus lying
-- flat read as a flat donut in the quick check, and a big one as a coloured floor), about one lump every 2.2 lump
-- lengths round the ring.
local function shockRing(
	c: Ctx,
	g: FX.Ground,
	r0: number,
	r1: number,
	life: number,
	size: number,
	color: Color3,
	delay: number?
)
	if not ArtKit.seen(c, g.pos) then
		return
	end
	local count = ArtKit.n(c, math.clamp(math.floor(TAU * r1 / (size * 2.6)), 8, 40), g.pos, 6)
	local spin = rnd(0, TAU)
	for i = 1, count do
		local a = spin + i / count * TAU + rnd(-0.08, 0.08)
		local dir = Vector3.new(math.cos(a), 0, math.sin(a))
		local tangent = dir:Cross(UP)
		local p0 = g.pos + dir * r0
		local p1 = g.pos + dir * r1 * rnd(0.9, 1.06)
		local s = size * rnd(0.8, 1.2)
		FX.mesh("ball", {
			cf = CFrame.lookAt(p0, p0 + tangent) + UP * s * 0.3,
			toCF = CFrame.lookAt(p1, p1 + tangent) + UP * s * 0.12,
			size = Vector3.new(s * 0.9, s * 0.8, s * 1.4),
			toSize = Vector3.new(s * 0.45, s * 0.35, s * 2),
			color = if math.random() < 0.5 then color else MOLTEN,
			toColor = EMBER,
			t = 0.05,
			toT = 1,
			fadeAt = 0.4,
			life = life * rnd(0.85, 1.1),
			ease = "out",
			delay = delay,
		})
	end
end

-- A molten bubble swelling on a surface and popping into a few drops and a ripple.
local function bubble(c: Ctx, at: Vector3, size: number)
	if not ArtKit.seen(c, at) then
		return
	end
	local swell = rnd(0.14, 0.24)
	FX.mesh("ball", {
		cf = CFrame.new(at),
		toCF = CFrame.new(at + UP * size * 0.22),
		size = Vector3.new(size * 0.3, size * 0.15, size * 0.3),
		toSize = Vector3.new(size, size * 0.7, size),
		color = HEAT,
		toColor = MOLTEN,
		t = 0.1,
		toT = 0.1,
		life = swell,
		ease = "out",
	})
	FX.after(swell, function()
		guard("bubble", function()
			for _ = 1, 3 do
				drop(
					at + UP * size * 0.35,
					Vector3.new(rnd(-3, 3), rnd(7, 12), rnd(-3, 3)),
					size * rnd(0.22, 0.34),
					rnd(0.35, 0.5),
					55,
					true
				)
			end
			FX.mesh(piece("ak_ripple", "ring_thin"), {
				cf = CFrame.new(at + UP * 0.05) * CFrame.Angles(0, rnd(0, TAU), 0),
				size = Vector3.new(size * 0.5, 0.2, size * 0.5),
				toSize = Vector3.new(size * 1.8, 0.1, size * 1.8),
				color = MOLTEN,
				toColor = EMBER,
				t = 0.1,
				toT = 1,
				life = 0.32,
				ease = "out",
			})
		end)
	end)
end

type PoolOpts = {
	life: number,
	grow: number?, -- seconds it takes to spread to full size
	rafts: number?, -- crust rafts riding it
	bubbles: number?, -- a bubble about every this many seconds (nil: none)
	smoke: number?, -- a smoke wisp about every this many seconds (nil: none)
	light: boolean?,
	scorch: boolean?,
}

-- How tall a pool of radius r stands (its lobes are half sunk, so it rises half this above the ground).
local function poolHeight(r: number): number
	return math.clamp(r * 0.14, 0.45, 1.7)
end

-- A pool of lava: a body of crusted molten rock (a squashed CrackedLava ellipsoid tinted bright, so glowing seams
-- between dark plates, half sunk into the ground) that darkens as it cools, molten Neon hot spots glowing through it
-- (cooling yellow, orange, red and gone), a dark crust margin round it, crust rafts riding its surface that grow and
-- darken, bubbles and a little smoke. On water it hisses into steam and hardens into basalt rafts that sink.
local function pool(c: Ctx, g: FX.Ground, r: number, o: PoolOpts)
	if not ArtKit.seen(c, g.pos) then
		return
	end
	local life = math.max(o.life, 0.6)
	local grow = math.min(o.grow or 0.22, life * 0.4)
	if isWet(g) then
		steam(c, g.pos + UP * 1.5, math.clamp(math.floor(r), 3, 10), 1.5 + r * 0.25)
		for _ = 1, ArtKit.n(c, math.clamp(math.floor(r * 0.6), 2, 8), g.pos, 1) do
			local p = inDisc(g.pos, r * 0.8) + UP * 0.1
			local s = rnd(1, 2.2) * math.clamp(r * 0.2, 0.6, 2)
			local cf = CFrame.new(p) * CFrame.Angles(0, rnd(0, TAU), 0)
			staged(platePiece(), {
				cf = cf,
				size = Vector3.new(s, 0.4, s),
				color = MOLTEN,
				material = LAVA,
				stages = {
					{ life = 0.6, toColor = BASALT, t = 0, toT = 0 },
					{
						life = life,
						toCF = cf - UP * 1.2,
						t = 0,
						toT = 1,
						fadeAt = 0.5,
						ease = "in",
					},
				},
			})
		end
		return
	end
	local h = poolHeight(r)
	local base = FX.onGround(g, rnd(0, TAU))
	local rest = math.max(0.3, life - grow)
	-- the dark crust margin round the flow
	FX.mesh("ball", {
		cf = base,
		size = Vector3.new(r * 0.6, h * 0.35, r * 0.6),
		toSize = Vector3.new(r * 2.3, h * 0.7, r * 2.15),
		color = CRAG,
		toColor = BASALT,
		material = LAVA,
		t = 0,
		toT = 1,
		fadeAt = 0.82,
		life = life,
		ease = "expo",
	})
	-- the body: crusted molten rock, bright while fresh, darkening as it cools
	local body = Vector3.new(r * 1.8, h * 0.88, r * 1.7)
	staged("ball", {
		cf = base * CFrame.Angles(0, rnd(0, TAU), 0),
		size = body * 0.25,
		color = HEAT,
		material = LAVA,
		stages = {
			{ life = grow, toSize = body, toColor = MOLTEN, t = 0, toT = 0, ease = "out" },
			{ life = rest * 0.45, toColor = EMBER, t = 0, toT = 0, ease = "linear" },
			{ life = rest * 0.55, toColor = BASALT, t = 0, toT = 1, fadeAt = 0.7, ease = "linear" },
		},
	})
	-- hot spots: molten Neon lobes glowing through the crust
	local hot = life * 0.62
	local lobes = math.clamp(math.floor(r * 0.35) + 1, 1, 5)
	for i = 1, lobes do
		local off = if i == 1 then inDisc(Vector3.zero, r * 0.15) else inDisc(Vector3.zero, r * 0.5)
		local dia = if i == 1 then r * rnd(0.9, 1.15) else r * rnd(0.45, 0.8)
		local size = Vector3.new(dia, h * 1.05, dia * rnd(0.6, 1))
		staged("ball", {
			cf = (base + off) * CFrame.Angles(0, rnd(0, TAU), 0),
			size = size * 0.25,
			color = WHITE_HOT,
			stages = cooling(grow * rnd(0.8, 1.25), hot * rnd(0.8, 1), size),
		})
	end
	-- crust rafts riding the surface, growing and darkening as it cools
	local rafts = o.rafts or math.floor(r * 0.7)
	if rafts > 0 then
		for _ = 1, ArtKit.n(c, rafts, g.pos, 1) do
			local a = rnd(0, TAU)
			local k = math.sqrt(math.random()) * 0.78
			local dist = k * r
			local y = h * 0.53 * math.sqrt(math.max(0, 1 - k * k)) * 0.9 + 0.05
			local p = g.pos + Vector3.new(math.cos(a) * dist, y, math.sin(a) * dist)
			local s = math.clamp(rnd(0.2, 0.34) * r, 0.7, 4.5)
			local drift = Vector3.new(rnd(-1, 1), 0, rnd(-1, 1)) * r * 0.07
			local tilt = CFrame.Angles(rnd(-0.12, 0.12), rnd(0, TAU), rnd(-0.12, 0.12))
			FX.mesh(platePiece(), {
				cf = CFrame.new(p) * tilt,
				toCF = CFrame.new(p + drift) * tilt,
				size = Vector3.new(s, 0.4, s * rnd(0.7, 1.1)),
				toSize = Vector3.new(s * 1.5, 0.45, s * 1.4),
				color = MOLTEN,
				toColor = BASALT,
				material = LAVA,
				t = 0,
				toT = 1,
				fadeAt = 0.8,
				life = life - grow * 0.6,
				delay = grow * 0.6,
				ease = "linear",
			})
		end
	end
	if o.light then
		FX.light(g.pos + UP * 2, MOLTEN, math.min(60, r * 3), 2.5, math.min(life * 0.6, 2.6), true)
	end
	local bstep = o.bubbles
	if bstep then
		local span = hot * 0.9
		every(c, span, bstep, function(e)
			if math.random() < (e / span) * 0.7 then
				return -- the bubbling slows as it cools
			end
			local p = inDisc(g.pos, r * 0.7)
			bubble(c, p + UP * h * 0.45, rnd(0.7, 1.4) * math.clamp(r * 0.14, 0.8, 1.9))
		end)
	end
	if r >= 4 then
		-- sparks of heat drifting up off a big pool while it is hot
		every(c, hot, 0.06, function()
			ember(inDisc(g.pos, r * 0.8) + UP * h * 0.5)
		end)
	end
	local sstep = o.smoke
	if sstep then
		every(c, life * 0.9, math.max(sstep, 0.2), function()
			smoke(c, inDisc(g.pos, r * 0.7) + UP * 1.5, 1, math.clamp(r * 0.07, 0.6, 1.3))
		end)
	end
	if o.scorch ~= false then
		scorch(g, r, 3, life * 0.7)
	end
end

-- A splat of lava where something molten lands: a small flash, a few drops thrown low, a little pool that crusts
-- over (steam and a sinking basalt clot on water).
local function splat(c: Ctx, g: FX.Ground, r: number, big: boolean?)
	if not ArtKit.seen(c, g.pos) then
		return
	end
	local at = g.pos + g.normal * 0.4
	if isWet(g) then
		steam(c, at + UP, if big then 5 else 2, 1.4 + r * 0.3)
		FX.mesh(rockPiece(), {
			cf = CFrame.new(g.pos) * spinCF(),
			toCF = CFrame.new(g.pos - UP * r) * spinCF(),
			size = Vector3.one * r * 0.8,
			color = BASALT,
			material = ROCK,
			t = 0,
			toT = 1,
			fadeAt = 0.7,
			life = 1.6,
			ease = "in",
		})
		return
	end
	flash(c, at, r * 1.3, MOLTEN, 0.12, big)
	for _ = 1, ArtKit.n(c, if big then 6 else 3, at, 1) do
		local a = rnd(0, TAU)
		local s = rnd(6, 12)
		drop(
			at,
			Vector3.new(math.cos(a) * s, rnd(8, 15), math.sin(a) * s),
			rnd(0.35, 0.6) * math.max(r * 0.6, 1),
			0.45,
			70,
			true
		)
	end
	pool(
		c,
		g,
		r,
		{ life = rnd(1.9, 2.7), grow = 0.12, rafts = if r > 1.5 then 1 else 0, scorch = big }
	)
	if big then
		basalt(c, at, UP, 16, 3, 0.55, true)
	end
end

type FissureOpts = {
	width: number,
	life: number,
	travel: number, -- seconds for the crack to race from one end to the other
	segs: number?,
	jag: number?,
	lips: boolean?, -- basalt plates tilting up along both sides
}

-- The ground splitting open from `a` to `b`: lava welling up along a zigzag (a flow of thin lobes racing along it,
-- cooling to crust) with basalt lips heaving up beside it. Returns its points (for a surge along it).
local function fissure(c: Ctx, a: Vector3, b: Vector3, o: FissureOpts): { Vector3 }
	local n = math.max(2, o.segs or 6)
	local jag = o.jag or 1
	local side = ArtKit.flat(b - a):Cross(UP)
	local pts: { Vector3 } = {}
	for i = 0, n do
		local p = a:Lerp(b, i / n)
		if i > 0 and i < n then
			p += side * rnd(-1, 1) * jag
		end
		pts[i + 1] = groundAt(c, p).pos
	end
	if not (ArtKit.seen(c, a) or ArtKit.seen(c, b)) then
		return pts
	end
	flow(pts, o.width, o.width * 0.65, math.max(0.35, o.width * 0.4), o.life, o.travel, false)
	if o.lips then
		for i = 1, n do
			local pa, pb = pts[i], pts[i + 1]
			local seg = pb - pa
			local len = seg.Magnitude
			if len > 0.05 then
				local dir = seg / len
				local sideV = dir:Cross(UP)
				local mid = (pa + pb) / 2
				local delay = o.travel * (i - 1) / n
				for s = -1, 1, 2 do
					local p = mid + sideV * s * (o.width * 0.5 + 0.95)
					local base = CFrame.lookAt(p, p + dir)
						* CFrame.Angles(0, 0, s * rnd(0.25, 0.45))
					staged(platePiece(), {
						cf = base - UP * 0.7,
						size = Vector3.new(rnd(0.9, 1.3), 0.4, len * rnd(0.7, 0.95)),
						color = BASALT,
						material = ROCK,
						delay = delay,
						stages = {
							{ life = 0.14, toCF = base - UP * 0.05, t = 0, toT = 0, ease = "back" },
							{
								life = math.max(0.3, o.life - delay - 0.14),
								t = 0,
								toT = 1,
								fadeAt = 0.75,
							},
						},
					})
				end
			end
		end
	end
	return pts
end

-- A ring of crust plates bursting up round a point, leaning outward (a splash of rock), then sinking back.
local function crustCrown(
	c: Ctx,
	g: FX.Ground,
	count: number,
	rIn: number,
	height: number,
	width: number?
)
	if not ArtKit.seen(c, g.pos) then
		return
	end
	local w0 = width or 2.3
	for i = 1, ArtKit.n(c, count, g.pos, 3) do
		local a = i / count * TAU + rnd(-0.2, 0.2)
		local dir = Vector3.new(math.cos(a), 0, math.sin(a))
		local p = g.pos + dir * rnd(rIn, rIn + height * 0.35)
		local look = CFrame.lookAt(p, p + dir)
		local lean = look
			* CFrame.new(0, height * 0.4, 0)
			* CFrame.Angles(-math.rad(rnd(25, 48)), 0, 0)
		staged(platePiece(), {
			cf = (look - UP * height) * STAND,
			size = Vector3.new(w0 * rnd(0.8, 1.2), 0.5, height * rnd(0.8, 1.1)),
			color = MOLTEN,
			material = LAVA,
			stages = {
				{ life = 0.12, toCF = lean * STAND, t = 0, toT = 0, ease = "back" },
				{ life = 0.35, toColor = CRAG, t = 0, toT = 0 },
				{
					life = 0.8,
					toCF = (lean - UP * height * 1.1) * STAND,
					toColor = BASALT,
					t = 0,
					toT = 1,
					fadeAt = 0.5,
					ease = "in",
				},
			},
		})
	end
end

type FountainOpts = {
	h: number, -- how high it throws
	w: number, -- its throat's width
	life: number?, -- seconds it gushes
	rate: number?, -- blobs a second
	clots: number?,
	splats: number?,
	collar: boolean?,
	ripple: number?, -- the ripple's reach
}

-- A lava fountain: molten blobs gushing up out of the vent for `life` seconds (a double burst at the start) and
-- falling back round it, so the column is made of lava (a smooth white-hot jet read as a flat yellow bar), a glowing
-- swell at the vent, dark crust clots thrown up in it, spatter splatting down, a collar of crust leaning out round the
-- vent and a molten ripple racing out.
local function fountain(c: Ctx, g: FX.Ground, o: FountainOpts)
	local base = g.pos
	if not ArtKit.seen(c, base) then
		return
	end
	local h, w = o.h, o.w
	local life = o.life or 0.6
	local grav = 70
	local v0 = math.sqrt(2 * grav * h)
	if isWet(g) then
		steam(c, base + UP * 2, 5, 1.8 + w * 0.5)
	end
	local rate = o.rate or 45
	local n = 0
	every(c, life, 1 / rate, function(e)
		local k = math.clamp(e / life, 0, 1)
		for _ = 1, if e < 0.08 then 2 else 1 do
			n += 1
			local up = v0 * (1 - 0.3 * k) * rnd(0.8, 1.05)
			local v = Vector3.new(rnd(-1, 1) * v0 * 0.13, up, rnd(-1, 1) * v0 * 0.13)
			local size = rnd(1.0, 1.8) * (0.5 + w * 0.3)
			blob(
				base + UP * 0.5 + VolumeFX.dir() * w * 0.25,
				v,
				size,
				landTime(v.Y, 0.5, grav),
				grav,
				0,
				n > 8,
				math.random() < 0.55
			)
		end
	end)
	FX.mesh("ball", {
		cf = CFrame.new(base),
		size = Vector3.new(w * 0.8, w * 0.3, w * 0.8),
		toSize = Vector3.new(w * 1.9, w * 0.95, w * 1.9),
		color = HEAT,
		toColor = MOLTEN,
		t = 0,
		toT = 1,
		fadeAt = 0.6,
		life = life + 0.4,
		ease = "out",
	})
	for _ = 1, ArtKit.n(c, o.clots or 3, base, 1) do
		local v = Vector3.new(rnd(-6, 6), v0 * rnd(0.6, 0.95), rnd(-6, 6))
		crustRock(base + UP, v, w * rnd(0.35, 0.55), landTime(v.Y, 1, 60), 60, false)
	end
	for _ = 1, ArtKit.n(c, o.splats or 3, base, 1) do
		local a = rnd(0, TAU)
		local d = rnd(w * 1.2, math.max(w * 1.5, h * 0.45))
		local landAt = base + Vector3.new(math.cos(a) * d, 0, math.sin(a) * d)
		FX.after(rnd(0.5, 1.0), function()
			guard("spatter", function()
				splat(c, groundAt(c, landAt), rnd(0.7, 1.1))
			end)
		end)
	end
	if o.collar ~= false then
		crustCrown(c, g, 5, w * 0.5, w * 0.9, w * 0.75)
	end
	local reach = o.ripple or w * 3
	FX.mesh(piece("ak_ripple", "ring_thin"), {
		cf = FX.onGround(g, rnd(0, TAU)) + g.normal * 0.15,
		size = Vector3.new(w, 0.3, w),
		toSize = Vector3.new(reach * 2, 0.45, reach * 2),
		color = MOLTEN,
		toColor = EMBER,
		t = 0.3,
		toT = 1,
		life = 0.5,
		ease = "out",
	})
	flash(c, base + UP * 0.8, w * 1.2, MOLTEN, 0.14)
end

-- ------------------------------------------------------------------ bombs

type BombSpec = {
	from: Vector3,
	to: Vector3,
	flight: number,
	size: number,
	grav: number?,
	quiet: boolean?,
}
type Shot = {
	from: Vector3,
	vel: Vector3,
	grav: number,
	flight: number,
	size: number,
	nextShed: number,
	trail: Part?,
}

-- Lava bombs: crusted molten boulders (real CrackedLava rocks in a glow) on ballistic arcs, tumbling, shedding molten
-- drops (and the big ones a smoke trail), each splatting into a pool where its arc lands.
local function bombs(c: Ctx, list: { BombSpec })
	local shots: { Shot } = {}
	local longest = 0
	for _, b in list do
		local grav = b.grav or 70
		local vel = lobVel(b.from, b.to, b.flight, grav)
		crustRock(b.from, vel, b.size, b.flight, grav, true)
		local trail: Part? = nil
		if b.size >= 1.8 and ArtKit.seen(c, b.from) then
			trail = carrier(b.from, b.flight + 1.8)
			local s = FX.stream(trail :: Part, T.fireSmoke, 18, SOOT, b.flight)
			s.emitter.Size = FX.scaledSeq(T.fireSmoke.size, 0.35 + b.size * 0.18)
		end
		table.insert(shots, {
			from = b.from,
			vel = vel,
			grav = grav,
			flight = b.flight,
			size = b.size,
			nextShed = 0.04,
			trail = trail,
		})
		longest = math.max(longest, b.flight)
		local land = groundAt(c, b.to)
		local size = b.size
		local quiet = b.quiet == true
		FX.after(b.flight, function()
			guard("bomb", function()
				if quiet then
					-- a splash and drops, no pool (a rain of bombs would pave the ground in pools)
					local p = land.pos + land.normal * 0.4
					flash(c, p, size * 1.2, MOLTEN, 0.12)
					for _ = 1, ArtKit.n(c, 4, p, 1) do
						local a = rnd(0, TAU)
						drop(
							p,
							Vector3.new(math.cos(a) * 9, rnd(8, 14), math.sin(a) * 9),
							rnd(0.4, 0.7),
							0.45,
							70,
							true
						)
					end
				else
					splat(c, land, size * 0.85 + 0.5, size > 2.2)
				end
			end)
		end)
	end
	tick(c, longest + 0.05, function(e)
		local q = math.max(FX.quality(), 0.35)
		for _, s in shots do
			if e < s.flight then
				local p = s.from + s.vel * e - Vector3.new(0, 0.5 * s.grav * e * e, 0)
				local tr = s.trail
				if tr then
					tr.CFrame = CFrame.new(p)
				end
				if e >= s.nextShed then
					s.nextShed = e + 0.05 / q
					drop(
						p + VolumeFX.dir() * s.size * 0.3,
						-s.vel * 0.04 + VolumeFX.dir() * 2,
						s.size * rnd(0.3, 0.45),
						0.4,
						25,
						true
					)
				end
			end
		end
	end)
end

-- ------------------------------------------------------------------ the body

-- A part of the fighter caked in crusted magma: a dark CrackedLava crag round it (glowing seams, dark against its
-- glow) that grows over `grow` and holds to `life`, a thin glow round that, molten drops falling off it, sparks.
local function gauntlet(
	c: Ctx,
	partName: string,
	size: number,
	grow: number,
	life: number,
	drips: number?
)
	local part = ArtKit.part(c, partName)
	if not part or not ArtKit.seen(c, part.Position) then
		return
	end
	local hold = math.max(0.05, life - grow)
	staged(rockPiece(), {
		cf = spinCF(),
		size = Vector3.one * size * 0.3,
		color = EMBER,
		material = LAVA,
		follow = part,
		stages = {
			{
				life = grow,
				toSize = Vector3.one * size,
				toColor = CRAG,
				t = 0,
				toT = 0,
				ease = "out",
			},
			{ life = hold, toColor = CRUST, t = 0, toT = 1, fadeAt = 0.85 },
		},
	})
	staged("ball", {
		cf = CFrame.identity,
		size = Vector3.one * size * 0.6,
		color = HEAT,
		follow = part,
		stages = {
			{
				life = grow,
				toSize = Vector3.one * size * 1.18,
				toColor = MOLTEN,
				t = 0.8,
				toT = 0.66,
				ease = "out",
			},
			{ life = hold, toColor = EMBER, t = 0.66, toT = 1, fadeAt = 0.7 },
		},
	})
	every(c, life, drips or 0.04, function()
		local p = ArtKit.part(c, partName)
		if not p then
			return
		end
		drop(
			p.Position + VolumeFX.dir() * size * 0.45,
			Vector3.new(rnd(-1.5, 1.5), rnd(-4, -1), rnd(-1.5, 1.5)),
			rnd(0.35, 0.6) * math.max(1, size * 0.45),
			rnd(0.35, 0.55),
			55,
			true
		)
		if math.random() < 0.35 then
			ember(p.Position + VolumeFX.dir() * size * 0.5)
		end
	end)
end

-- A crust pebble torn up out of the ground at `from` and pulled into a moving body part over `t`.
local function pebbleTo(c: Ctx, from: Vector3, partName: string, t: number, size: number)
	local part = ArtKit.part(c, partName)
	if not part then
		return
	end
	staged(rockPiece(), {
		cf = part.CFrame:ToObjectSpace(CFrame.new(from) * spinCF()),
		size = Vector3.one * size,
		color = EMBER,
		material = LAVA,
		follow = part,
		stages = {
			{
				life = t,
				toCF = CFrame.Angles(rnd(0, TAU), rnd(0, TAU), 0),
				toSize = Vector3.one * size * 0.45,
				toColor = HEAT,
				t = 0,
				toT = 0.3,
				ease = "in",
			},
		},
	})
end

-- A molten smear along a body part's swing: glowing drops laid along the path it moves (every ~0.45 width
-- studs, so it reads the same at any frame rate or in slow motion) that sag and drip as they cool.
local function smear(c: Ctx, partName: string, life: number, width: number)
	local part = ArtKit.part(c, partName)
	if not part or not ArtKit.seen(c, part.Position) then
		return
	end
	local last = part.Position
	local spacing = width * 0.45
	tick(c, life, function()
		local p = ArtKit.part(c, partName)
		if not p then
			return
		end
		local now = p.Position
		local d = now - last
		local steps = math.floor(d.Magnitude / spacing)
		if steps < 1 then
			return
		end
		steps = math.min(steps, 10)
		for k = 1, steps do
			local q = last:Lerp(now, k / steps)
			VolumeFX.puff({
				at = q,
				vel = Vector3.new(0, -1.5, 0),
				size = width,
				toSize = width * 0.35,
				life = 0.36,
				colors = { MOLTEN, EMBER, CRUST },
				alpha = { 0.15, 0.35, 1 },
				rise = -30,
				drag = 2,
				flicker = 0.1,
			})
			VolumeFX.puff({
				at = q,
				vel = Vector3.new(0, -1.5, 0),
				size = width * 0.42,
				toSize = width * 0.15,
				life = 0.2,
				colors = { HEAT, MOLTEN },
				alpha = { 0, 0.5 },
				rise = -30,
				drag = 2,
				minor = true,
			})
		end
		last = now
	end)
end

-- ------------------------------------------------------------------ Z: Lava Fist

local function lavaFist(c: Ctx)
	local spec = c.spec
	local hitT = spec.hitAt
	local times = ArtKit.pulses(spec)
	local t1 = times[1] or hitT
	local t2 = times[2] or (t1 + 0.1)
	local reach = math.max(spec.range, 6)
	-- the trident: the fissure straight down the line and one either side (big pieces off the line read from behind)
	local PRONGS = {
		{ a = 0, len = 1, h = 16, w = 3.2 },
		{ a = -0.7, len = 0.9, h = 12, w = 2.5 },
		{ a = 0.7, len = 0.9, h = 12, w = 2.5 },
	}
	ArtKit.charge(c, { color = MOLTEN, seconds = t1, strength = 0.6 })
	-- the magma gather: crust torn up out of the ground round the feet flies into the right fist
	cue(c, 0, function()
		local r = ArtKit.root(c)
		if not r then
			return
		end
		local g = groundAt(c, r.Position)
		if not ArtKit.seen(c, g.pos) then
			return
		end
		local count = ArtKit.n(c, 9, g.pos, 3)
		for i = 1, count do
			local a = i / count * TAU + rnd(-0.2, 0.2)
			pebbleTo(
				c,
				ArtKit.onCircle(g.pos, rnd(3, 4.5), a) + UP * 0.4,
				"RightHand",
				rnd(0.18, 0.27),
				rnd(0.55, 0.85)
			)
		end
		cracks(g, 0.8, 4.5, t1 + 0.6, CRUST, nil, 0.35)
		every(c, t1, 0.03, function()
			ember(inDisc(g.pos, 3.5) + UP * 0.3)
		end)
	end)
	-- both fists cake in crust; the right one becomes the gauntlet
	cue(c, 0.02, function()
		gauntlet(c, "RightHand", 2.6, t1 - 0.04, t1 + 0.05, 0.03)
		gauntlet(c, "LeftHand", 1.2, 0.12, t1 + 0.1, 0.07)
	end)
	-- the jab flicks a splat off the left fist
	cue(c, 0.15, function()
		local p = ArtKit.hand(c, "LeftHand")
		if not ArtKit.seen(c, p) then
			return
		end
		local fwd = ArtKit.basis(c)
		flash(c, p + fwd * 0.6, 2, MOLTEN, 0.12)
		for _ = 1, ArtKit.n(c, 7, p, 2) do
			drop(
				p,
				(fwd + VolumeFX.dir() * 0.5 + UP * 0.3).Unit * rnd(12, 18),
				rnd(0.6, 0.9),
				0.5,
				60,
				true
			)
		end
	end)
	-- the punch: the fist detonates down the arm's line, molten rock fans out wide and the ground splits in three
	cue(c, t1, function()
		local r = ArtKit.root(c)
		if not r then
			return
		end
		local fwd, right = ArtKit.basis(c)
		local hand = ArtKit.hand(c, "RightHand")
		local line = (fwd + UP * 0.06).Unit
		local origin = hand + line * 0.6
		if not ArtKit.seen(c, origin) then
			return
		end
		flash(c, origin, 4, MOLTEN, 0.14, true)
		-- the magma cannon: four molten masses racing out to the move's reach, crust thrown with them
		for i, d in { 0.25, 0.5, 0.75, 1 } do
			FX.after((i - 1) * 0.025, function()
				guard("cannon", function()
					local drag = 5
					local dist = reach * d
					mass(
						origin + line * 0.4,
						line * dist * drag + right * rnd(-2, 2) + UP * rnd(0, 3),
						1.6 + i * 0.5,
						4 + i * 1.1,
						0.55 + i * 0.07,
						drag
					)
					crustRock(
						origin + line * 0.6,
						line * dist * drag * 0.55 + UP * rnd(5, 9) + right * rnd(-4, 4),
						rnd(1.2, 1.9),
						0.8,
						60,
						true
					)
				end)
			end)
		end
		-- the fan: molten droplets and blobs flung out wide to both sides, landing in splats
		local g0 = groundAt(c, origin)
		local h0 = origin.Y - g0.pos.Y
		local splats = ArtKit.n(c, 8, origin, 3)
		for i = 1, ArtKit.n(c, 28, origin, 8) do
			local yaw = rnd(-1.1, 1.1)
			local dir = fwd * math.cos(yaw) + right * math.sin(yaw)
			local v = (dir + UP * rnd(0.3, 0.8)).Unit * rnd(16, 28)
			local life = landTime(v.Y, h0, 60)
			if i % 3 == 0 then
				blob(origin, v, rnd(1.4, 2.2), life, 60, 0, true, math.random() < 0.5)
			else
				drop(origin, v, rnd(0.8, 1.4), life, 60, i > splats, 0)
			end
			if i <= splats then
				local landAt = origin + Vector3.new(v.X, 0, v.Z) * life
				FX.after(life, function()
					guard("splat", function()
						splat(c, groundAt(c, landAt), rnd(1.0, 1.5))
					end)
				end)
			end
		end
		basalt(c, origin, line + UP * 0.4, 34, 9, 0.8)
		hotRocks(c, origin, line + UP * 0.5, 30, 6, 1.0)
		-- the ground splits in a trident from the feet, basalt lips heaving up along every prong
		local feet = groundAt(c, r.Position).pos
		for _, pr in PRONGS do
			local dir = fwd * math.cos(pr.a) + right * math.sin(pr.a)
			fissure(c, feet + dir * 1.2, feet + dir * (reach * pr.len + 1.5), {
				width = pr.w * 0.6,
				life = 3.0,
				travel = 0.1,
				segs = 5,
				jag = 0.8,
				lips = true,
			})
		end
		every(c, 2.4, 0.12, function(e)
			local pr = PRONGS[math.random(1, #PRONGS)]
			local dir = fwd * math.cos(pr.a) + right * math.sin(pr.a)
			local p = feet + dir * rnd(1.5, reach * pr.len + 1)
			if e < 1.6 and math.random() < 0.6 then
				bubble(c, p + UP * 0.35, rnd(0.7, 1.2))
			else
				smoke(c, p + UP * 1, 1, 0.8)
			end
		end)
		ArtKit.punch(c, origin + line * 4, "skill", MOLTEN)
	end)
	-- the second hit: the three prongs' ends erupt in fountains of lava, the middle one tallest
	cue(c, t2, function()
		local r = ArtKit.root(c)
		if not r then
			return
		end
		local fwd, right = ArtKit.basis(c)
		local mid = groundAt(c, r.Position + fwd * (reach - 0.5))
		if not ArtKit.seen(c, mid.pos) then
			return
		end
		for k, pr in PRONGS do
			local dir = fwd * math.cos(pr.a) + right * math.sin(pr.a)
			local g = if k == 1 then mid else groundAt(c, r.Position + dir * (reach * pr.len))
			fountain(c, g, {
				h = pr.h,
				w = pr.w,
				life = if k == 1 then 0.85 else 0.6,
				rate = if k == 1 then 50 else 34,
				clots = 3,
				splats = 3,
				ripple = pr.w * 2.4,
			})
			pool(c, g, pr.w * 1.15, { life = 3.0, rafts = 2, bubbles = 0.15, smoke = 0.35 })
		end
		local list: { BombSpec } = {}
		for _ = 1, ArtKit.n(c, 6, mid.pos, 3) do
			table.insert(list, {
				from = mid.pos + UP * rnd(4, 8),
				to = ArtKit.inDisc(mid.pos, 8),
				flight = rnd(0.7, 1.1),
				size = rnd(1.0, 1.7),
			})
		end
		bombs(c, list)
		shockRing(c, mid, 1.5, 9, 0.5, 1.4, HEAT)
		smoke(c, mid.pos + UP * 9, 3, 2.2, ASH)
		basalt(c, mid.pos + UP * 0.6, UP, 26, 6, 0.75)
		ArtKit.punch(c, mid.pos, "heavy", MOLTEN)
	end)
	-- the fist keeps dripping after the punch
	cue(c, t1 + 0.04, function()
		gauntlet(c, "RightHand", 1.3, 0.05, 0.7, 0.05)
	end)
end

-- ------------------------------------------------------------------ X: Magma Spit

-- A bubble swells on the pool for `swell` seconds and bursts: a fountain, bombs flung toward the rim.
local function burp(
	c: Ctx,
	g: FX.Ground,
	swell: number,
	big: boolean,
	center: Vector3,
	radius: number
)
	local p = g.pos
	if not ArtKit.seen(c, p) then
		return
	end
	local s = if big then 4.6 else 3.6
	local top = p + UP * poolHeight(radius) * 0.4
	FX.mesh("ball", {
		cf = CFrame.new(top),
		toCF = CFrame.new(top + UP * s * 0.25),
		size = Vector3.new(0.6, 0.3, 0.6),
		toSize = Vector3.new(s, s * 0.75, s),
		color = HEAT,
		toColor = MOLTEN,
		t = 0.05,
		toT = 0.12,
		life = swell,
		ease = "in",
	})
	FX.after(swell, function()
		guard("burp", function()
			fountain(c, groundPoint(top), {
				h = if big then rnd(10, 12) else rnd(7, 9),
				w = if big then 2.7 else 2.2,
				life = if big then 0.6 else 0.45,
				rate = if big then 40 else 32,
				clots = 2,
				splats = 2,
				collar = false,
				ripple = radius * 0.5,
			})
			local list: { BombSpec } = {}
			for _ = 1, ArtKit.n(c, if big then 5 else 4, p, 2) do
				table.insert(list, {
					from = top + UP * rnd(2, 4),
					to = ArtKit.onCircle(center, radius * rnd(0.75, 1.15), rnd(0, TAU)),
					flight = rnd(0.5, 0.8),
					size = rnd(0.8, 1.4),
				})
			end
			bombs(c, list)
		end)
	end)
end

local function magmaSpit(c: Ctx)
	local spec = c.spec
	local hitT = spec.hitAt
	local times = ArtKit.pulses(spec)
	local land = times[1] or (hitT + spec.delay)
	local lastT = times[#times] or land
	local radius = math.max(spec.radius, 4)
	local center = ArtKit.center(c)
	local gCache: FX.Ground? = nil
	local function G(): FX.Ground
		if not gCache then
			gCache = groundAt(c, center)
		end
		return gCache :: FX.Ground
	end
	ArtKit.charge(c, { color = MOLTEN, seconds = hitT, strength = 0.6 })
	-- magma wells up out of a crack beside the caster and streams up into the palm
	cue(c, 0, function()
		local r = ArtKit.root(c)
		if not r then
			return
		end
		local fwd, right = ArtKit.basis(c)
		local g = groundAt(c, r.Position + right * 2.2 - fwd * 0.6)
		if not ArtKit.seen(c, g.pos) then
			return
		end
		cracks(g, 0.6, 2.4, hitT + 0.9, CRUST)
		pool(c, g, 1.5, { life = hitT + 1.6, grow = hitT * 0.8, rafts = 1 })
		every(c, hitT - 0.02, 0.02, function()
			local hand = ArtKit.hand(c, "RightHand")
			local from = g.pos + UP * 0.5 + VolumeFX.dir() * 0.4
			drop(from, (hand - from) / 0.16, rnd(0.5, 0.9), 0.16, 0, true, 0)
		end)
	end)
	-- the bomb forms in the hand
	cue(c, 0.04, function()
		gauntlet(c, "RightHand", 3.6, math.max(0.1, hitT - 0.06), hitT - 0.03, 0.03)
	end)
	-- the landing point warns the foe: dull red cracks glow in under rising smoke until the bomb lands
	cue(c, 0.02, function()
		local g = G()
		if not ArtKit.seen(c, g.pos) then
			return
		end
		local tl = math.max(0.1, land - 0.02 - c.late)
		cracks(g, radius * 0.3, radius * 0.9, tl + 0.1, CRUST, nil, 0.45)
		smoke(c, g.pos + UP, 2, 1.4)
		every(c, tl, 0.08, function()
			ember(inDisc(g.pos, radius * 0.8) + UP * 0.3)
		end)
	end)
	-- the lob: a high arc onto the aim
	cue(c, hitT, function()
		if not ArtKit.root(c) then
			return
		end
		local from = ArtKit.hand(c, "RightHand")
		local g = G()
		local to = g.pos + UP * 1.2
		if not (ArtKit.seen(c, from) or ArtKit.seen(c, to)) then
			return
		end
		local flight = math.max(0.15, land - hitT)
		local dist = (to - from).Magnitude
		local apex = 6 + dist * 0.16
		local grav = 8 * apex / (flight * flight)
		local vel = lobVel(from, to, flight, grav)
		FX.mesh(rockPiece(), {
			cf = CFrame.new(from) * spinCF(),
			size = Vector3.new(4.4, 3.9, 4.4),
			color = MOLTEN,
			material = LAVA,
			t = 0,
			toT = 0,
			life = flight,
			vel = vel,
			grav = grav,
			tumble = Vector3.new(8, 3, 5),
		})
		FX.mesh("ball", {
			cf = CFrame.new(from),
			size = Vector3.one * 5.2,
			color = MOLTEN,
			toColor = EMBER,
			t = 0.68,
			toT = 0.6,
			life = flight,
			vel = vel,
			grav = grav,
		})
		local trail = carrier(from, flight + 1.8)
		local st = FX.stream(trail, T.fireSmoke, 60, SOOT, flight)
		st.emitter.Size = FX.scaledSeq(T.fireSmoke.size, 0.8)
		every(c, flight, 0.012, function(e)
			local p = from + vel * e - Vector3.new(0, 0.5 * grav * e * e, 0)
			trail.CFrame = CFrame.new(p)
			if e < 0.05 then
				return -- the trail grows in after the throw (never over the thrower)
			end
			for _ = 1, 2 do
				drop(
					p + VolumeFX.dir() * 1.3,
					-vel * 0.06 + VolumeFX.dir() * 3,
					rnd(1.1, 1.8),
					0.5,
					40,
					true
				)
			end
			if math.random() < 0.25 then
				crustRock(p, VolumeFX.dir() * 5 - UP * 2, rnd(0.4, 0.7), 0.6, 60, false)
			end
		end)
		flash(c, from, 2.6, MOLTEN, 0.14)
		for _ = 1, ArtKit.n(c, 8, from, 3) do
			drop(
				from,
				(vel.Unit + VolumeFX.dir() * 0.7).Unit * rnd(10, 18),
				rnd(0.45, 0.75),
				0.5,
				60,
				true
			)
		end
		ArtKit.punch(c, from, "light", MOLTEN)
	end)
	-- the impact: the bomb bursts as a giant glob that splashes up a crown of molten rock and slumps into a pool
	cue(c, land, function()
		local g = G()
		if not ArtKit.seen(c, g.pos) then
			return
		end
		local p = g.pos + UP * 0.8
		flash(c, p, 7, MOLTEN, 0.2, true)
		-- the glob: squashes on the ground, then slumps and spreads into the pool, cooling as it goes
		local h = poolHeight(radius)
		staged("ball", {
			cf = CFrame.new(g.pos + UP * 1.5),
			size = Vector3.new(5, 6, 5),
			color = WHITE_HOT,
			stages = {
				{
					life = 0.1,
					toCF = CFrame.new(g.pos + UP * 0.6),
					toSize = Vector3.new(11, 3.6, 11),
					toColor = HEAT,
					t = 0,
					toT = 0,
					ease = "out",
				},
				{
					life = 0.5,
					toCF = CFrame.new(g.pos),
					toSize = Vector3.new(radius * 1.25, h * 1.1, radius * 1.25),
					toColor = MOLTEN,
					t = 0,
					toT = 0.1,
					ease = "out",
				},
				{ life = 0.6, toColor = EMBER, t = 0.1, toT = 1, fadeAt = 0.3, ease = "linear" },
			},
		})
		-- a splash column out of the middle and a crown of molten blobs thrown up and out, splatting where they land
		fountain(c, g, {
			h = 16,
			w = 3.8,
			life = 0.38,
			rate = 70,
			clots = 5,
			splats = 4,
			collar = false,
			ripple = radius,
		})
		for i = 1, ArtKit.n(c, 34, p, 10) do
			local a = rnd(0, TAU)
			local elev = rnd(0.55, 1.2)
			local dir = Vector3.new(math.cos(a), 0, math.sin(a))
			local v = (dir * math.cos(elev) + UP * math.sin(elev)) * rnd(26, 46)
			local life = landTime(v.Y, 0.8, 70)
			if i % 2 == 0 then
				blob(p, v, rnd(1.6, 2.8), life, 70, 0, true, math.random() < 0.55)
			else
				drop(p, v, rnd(0.9, 1.7), life, 70, true, 0)
			end
			if i <= 10 then
				local landAt = p + Vector3.new(v.X, 0, v.Z) * life
				FX.after(life, function()
					guard("splat", function()
						splat(c, groundAt(c, landAt), rnd(1.0, 1.5))
					end)
				end)
			end
		end
		crustCrown(c, g, 12, 2.8, 5.5, 2.6)
		shockRing(c, g, 2, radius * 2, 0.6, 2.4, HEAT)
		shockRing(c, g, 2, radius * 1.3, 0.5, 1.6, MOLTEN, 0.05)
		basalt(c, p, UP, 36, 10, 0.9)
		hotRocks(c, p, UP, 32, 7, 1.1)
		smoke(c, p + UP * 7, 4, 2.6, ASH)
		pool(c, g, radius, {
			life = lastT - land + 3.4,
			grow = 0.45,
			rafts = 10,
			bubbles = 0.09,
			smoke = 0.3,
			light = true,
		})
		ArtKit.punch(c, p, "heavy", MOLTEN)
	end)

	-- the burps: a bubble swells ahead of each pulse and bursts on it
	for i = 2, #times do
		local t = times[i]
		cue(c, t - 0.13, function()
			local g = G()
			local big = i == #times
			for _ = 1, if big then 3 else 1 do
				local gg = groundAt(c, inDisc(g.pos, radius * 0.55))
				burp(c, gg, 0.13, big, g.pos, radius)
			end
		end)
	end
end

-- ------------------------------------------------------------------ C: Lava Floor

local function lavaFloor(c: Ctx)
	local spec = c.spec
	local hitT = spec.hitAt
	local times = ArtKit.pulses(spec)
	local radius = math.max(spec.radius, 6)
	local height = math.max(spec.height, 4)
	local life = (times[#times] or hitT) - hitT + 2.9
	local gCache: FX.Ground? = nil
	local function G(): FX.Ground
		if not gCache then
			local r = ArtKit.root(c)
			gCache = groundAt(c, if r then r.Position else c.point)
		end
		return gCache :: FX.Ground
	end
	ArtKit.charge(c, { color = MOLTEN, seconds = hitT, strength = 0.7 })
	-- the ground under the feet heats and cracks; the raised foot and both palms glow
	cue(c, 0, function()
		local g = G()
		if not ArtKit.seen(c, g.pos) then
			return
		end
		cracks(g, 1, 6.5, hitT + 0.5, CRUST)
		pool(c, g, 2.5, { life = hitT + 0.6, grow = hitT * 0.9, rafts = 0, scorch = false })
		gauntlet(c, "RightFoot", 1.5, math.max(0.1, hitT - 0.05), hitT + 0.12, 0.05)
		gauntlet(c, "LeftHand", 1.1, math.max(0.1, hitT - 0.05), hitT + 0.1, 0.08)
		gauntlet(c, "RightHand", 1.1, math.max(0.1, hitT - 0.05), hitT + 0.1, 0.08)
		every(c, hitT, 0.025, function()
			ember(inDisc(g.pos, 6) + UP * 0.3)
		end)
		every(c, hitT, 0.07, function()
			basalt(c, inDisc(g.pos, 6) + UP * 0.4, UP, 9, 1, 0.45, true)
		end)
	end)
	-- the stamp: the floor shatters and melts into a lake
	cue(c, hitT, function()
		local g = G()
		if not ArtKit.seen(c, g.pos) then
			return
		end
		flash(c, g.pos + UP * 0.6, 4, MOLTEN, 0.16, true)
		shockRing(c, g, 1, 12, 0.45, 1.6, HEAT)
		shockRing(c, g, 2, radius * 1.45, 0.65, 2.2, MOLTEN, 0.05)
		-- fissures racing out from the feet, lava welling up along them
		local count = ArtKit.n(c, 10, g.pos, 6)
		for i = 1, count do
			local a = i / count * TAU + rnd(-0.2, 0.2)
			local dir = Vector3.new(math.cos(a), 0, math.sin(a))
			fissure(c, g.pos + dir * 2, g.pos + dir * (radius + 1.5), {
				width = 1.4,
				life = life + 0.2,
				travel = 0.25,
				segs = 4,
				jag = 1.1,
			})
		end
		-- basalt plates heave up between them, tilt and sink into the lake
		local plates = ArtKit.n(c, 12, g.pos, 6)
		for i = 1, plates do
			local a = (i + 0.5) / plates * TAU + rnd(-0.15, 0.15)
			local d = rnd(4.5, radius - 2)
			local p = g.pos + Vector3.new(math.cos(a) * d, 0, math.sin(a) * d)
			local s = rnd(2.8, 4.6)
			local yaw = rnd(0, TAU)
			local cf0 = CFrame.new(p - UP * 0.4) * CFrame.Angles(0, yaw, 0)
			local cf1 = CFrame.new(p + UP * rnd(0.8, 1.6))
				* CFrame.Angles(rnd(-0.5, 0.5), yaw, rnd(-0.5, 0.5))
			staged(platePiece(), {
				cf = cf0,
				size = Vector3.new(s, 0.9, s * rnd(0.7, 1)),
				color = BASALT,
				material = ROCK,
				stages = {
					{ life = 0.14, toCF = cf1, t = 0, toT = 0, ease = "back" },
					{ life = rnd(0.4, 0.9), t = 0, toT = 0 },
					{
						life = rnd(0.8, 1.4),
						toCF = cf1 - UP * 2.4,
						t = 0,
						toT = 1,
						fadeAt = 0.55,
						ease = "in",
					},
				},
			})
		end
		pool(c, g, radius, {
			life = life,
			grow = 0.35,
			rafts = 10,
			bubbles = 0.05,
			smoke = 0.12,
			light = true,
		})
		-- the caster stands on an island of basalt
		FX.mesh("ball", {
			cf = FX.onGround(g, rnd(0, TAU)),
			size = Vector3.new(6, 2.3, 5.4),
			color = BASALT,
			material = ROCK,
			t = 0,
			toT = 1,
			fadeAt = 0.85,
			life = life,
		})
		basalt(c, g.pos + UP * 0.5, UP, 26, 12, 0.85)
		ArtKit.punch(c, g.pos, "heavy", MOLTEN)
	end)
	-- rings of fountains on every pulse, alternating near and far, across the front and sides (never between the
	-- camera behind and the caster); the last pulse fires them all at once
	for i, t in times do
		cue(c, t, function()
			local g = G()
			if not ArtKit.seen(c, g.pos) then
				return
			end
			local fwd, right = ArtKit.basis(c)
			local top = poolHeight(radius) * 0.4
			local last = i == #times
			local n = if last then ArtKit.n(c, 8, g.pos, 4) else ArtKit.n(c, 4, g.pos, 2)
			local rr = if last
				then radius * 0.62
				elseif i % 2 == 1 then radius * 0.45
				else radius * 0.75
			local jitter = if i % 2 == 1 then 0 else 0.22
			for k = 1, n do
				local a = -1.5
					+ 3.0 * (k - 1) / math.max(1, n - 1)
					+ jitter * (if k % 2 == 0 then 1 else -1)
				local dir = fwd * math.cos(a) + right * math.sin(a)
				local gg = groundAt(c, g.pos + dir * rr)
				fountain(c, groundPoint(gg.pos + UP * top), {
					h = height * (if last then rnd(1.6, 1.9) else rnd(1.15, 1.5)),
					w = if last then 2.5 else 2.1,
					life = if last then 0.6 else 0.42,
					rate = if last then 32 else 28,
					clots = if last then 2 else 1,
					splats = 1,
					collar = false,
				})
			end
			if last then
				flash(c, g.pos + UP * 0.6, 3.5, MOLTEN, 0.14, true)
				shockRing(c, g, 2, radius * 1.4, 0.55, 2.2, HEAT)
				ArtKit.punch(c, g.pos, "skill", MOLTEN)
			else
				ArtKit.punch(c, g.pos, "light", MOLTEN)
			end
		end)
	end
end

-- ------------------------------------------------------------------ V: Eruption

-- A lava column gushing up from `base`: a white-hot core twisted round with a helix of molten rock, blobs gushing up
-- its whole height in two spirals and a spray, crust clots flung up it, its head spraying out; it holds, then slumps.
local function column(c: Ctx, base: Vector3, h: number, w: number, hold: number)
	if not ArtKit.seen(c, base) then
		return
	end
	local rise = 0.22
	staged("cylinder", {
		cf = CFrame.new(base + UP * 0.5) * FLAT,
		size = Vector3.new(1, w * 0.5, w * 0.5),
		color = WHITE_HOT,
		stages = {
			{
				life = rise,
				toCF = CFrame.new(base + UP * (h * 0.5)) * FLAT,
				toSize = Vector3.new(h, w * 0.4, w * 0.4),
				toColor = HEAT,
				t = 0.05,
				toT = 0.05,
				ease = "out",
			},
			{
				life = hold,
				toColor = MOLTEN,
				toSize = Vector3.new(h, w * 0.34, w * 0.34),
				t = 0.05,
				toT = 0.15,
			},
			{
				life = 0.7,
				toCF = CFrame.new(base + UP * (h * 0.12)) * FLAT,
				toSize = Vector3.new(h * 0.24, w * 0.4, w * 0.4),
				toColor = EMBER,
				toT = 1,
				fadeAt = 0.2,
				ease = "in",
			},
		},
	})
	if ArtKit.has("ak_helix") then
		FX.mesh("ak_helix", {
			cf = CFrame.new(base + UP * h * 0.05),
			toCF = CFrame.new(base + UP * h * 0.5),
			size = Vector3.new(w * 1.5, h * 0.1, w * 1.5),
			toSize = Vector3.new(w * 1.7, h, w * 1.7),
			color = HEAT,
			toColor = EMBER,
			t = 0.1,
			toT = 1,
			fadeAt = 0.7,
			life = rise + hold + 0.3,
			ease = "expo",
			spin = 7,
		})
	end
	local live = rise + hold * 0.85
	local speed = math.sqrt(2 * 40 * h) * 1.05
	every(c, live, 0.025, function(e)
		for k = 0, 1 do
			local a = e * 9 + k * math.pi
			local p = base + Vector3.new(math.cos(a) * w * 0.8, 1, math.sin(a) * w * 0.8)
			VolumeFX.puff({
				at = p,
				vel = Vector3.new(0, speed, 0),
				size = w * 0.42,
				toSize = w * 0.22,
				life = landTime(speed, 0, 40) * 0.45,
				colors = { HEAT, MOLTEN, EMBER },
				alpha = { 0.05, 0.2, 1 },
				rise = -40,
				drag = 0,
				minor = true,
			})
		end
		local v = Vector3.new(rnd(-1, 1) * w * 1.2, speed * rnd(0.6, 1), rnd(-1, 1) * w * 1.2)
		blob(
			base + VolumeFX.dir() * w * 0.3,
			v,
			rnd(1.4, 2.4) * math.clamp(w * 0.22, 0.6, 1.5),
			landTime(v.Y, 0, 40),
			40,
			0,
			true,
			math.random() < 0.5
		)
	end)
	every(c, rise + hold * 0.7, 0.11, function()
		crustRock(
			base + Vector3.new(rnd(-1, 1), 0, rnd(-1, 1)) * w * 0.4,
			Vector3.new(rnd(-9, 9), rnd(h * 1.0, h * 1.5), rnd(-9, 9)),
			rnd(1, 2.2) * math.clamp(w * 0.2, 0.6, 1.4),
			rnd(1.4, 2.2),
			45,
			w >= 5
		)
	end)
	every(c, rise + hold * 0.8, 0.04, function()
		local top = base + UP * h
		local v = Vector3.new(rnd(-1, 1), rnd(0.15, 0.7), rnd(-1, 1)).Unit * rnd(14, 26)
		blob(
			top,
			v,
			rnd(1.2, 2.2) * math.clamp(w * 0.2, 0.6, 1.5),
			rnd(1, 1.5),
			40,
			0.3,
			true,
			math.random() < 0.45
		)
	end)
end

-- A mushroom of ash billowing out round a column's head, lit orange from below (soft smoke sheets).
local function ashCloud(c: Ctx, top: Vector3, size: number, life: number)
	every(c, life, 0.12, function(e)
		local k = e / life
		local rr = size * (0.3 + 0.7 * math.min(1, k * 2))
		for _ = 1, 2 do
			local a = rnd(0, TAU)
			smoke(
				c,
				top + Vector3.new(math.cos(a) * rr, rnd(-2, 3) + k * 8, math.sin(a) * rr),
				1,
				size * 0.3,
				ASH
			)
		end
		if math.random() < 0.6 then
			smoke(
				c,
				top + Vector3.new(rnd(-1, 1) * rr * 0.5, -4, rnd(-1, 1) * rr * 0.5),
				1,
				size * 0.22,
				EMBER
			)
		end
	end)
end

-- Rivers of lava pouring out from a cone's foot across the ground: flows of lumpy lobes racing out (a crusted blob
-- pushing at each front) that cool to crust where they lie.
local function rivers(c: Ctx, g: FX.Ground, count: number, r0: number, reach: number, life: number)
	if not ArtKit.seen(c, g.pos) then
		return
	end
	local n = ArtKit.n(c, count, g.pos, 3)
	for i = 1, n do
		local a = i / n * TAU + rnd(-0.3, 0.3)
		local dir = Vector3.new(math.cos(a), 0, math.sin(a))
		local side = dir:Cross(UP)
		local len = rnd(reach * 0.9, reach * 1.35)
		local segs = math.max(3, math.floor((len - r0) / 3.4))
		local pts: { Vector3 } = { groundAt(c, g.pos + dir * r0).pos }
		local wob = 0
		for k = 1, segs do
			wob += rnd(-1, 1)
			table.insert(
				pts,
				groundAt(c, g.pos + dir * (r0 + (len - r0) * k / segs) + side * wob).pos
			)
		end
		flow(pts, 3.2, 1.8, 1.0, life, segs * 0.11, true)
	end
end

-- The surge: a glowing bulge racing along a fissure's points in `travel` seconds, rings at its front, the flow
-- flaring white-hot as it passes.
local function surge(c: Ctx, pts: { Vector3 }, travel: number)
	local total = 0
	local cum: { number } = { 0 }
	for i = 2, #pts do
		total += (pts[i] - pts[i - 1]).Magnitude
		cum[i] = total
	end
	if total < 1 then
		return
	end
	local function pointAt(dist: number): Vector3
		for i = 2, #pts do
			if cum[i] >= dist then
				local seg = cum[i] - cum[i - 1]
				local k = if seg > 1e-3 then (dist - cum[i - 1]) / seg else 0
				return pts[i - 1]:Lerp(pts[i], k)
			end
		end
		return pts[#pts]
	end
	local nextRing = 0
	every(c, travel, 0.016, function(e)
		local p = pointAt(total * math.clamp(e / travel, 0, 1)) + UP * 0.6
		blob(p, Vector3.new(0, 6, 0), 2.6, 0.3, 0, 2, true)
		if e >= nextRing then
			nextRing = e + 0.07
			shockRing(c, groundPoint(p - UP * 0.5), 0.6, 3.8, 0.32, 0.9, HEAT)
			drop(p, Vector3.new(rnd(-4, 4), rnd(10, 16), rnd(-4, 4)), rnd(0.6, 1), 0.6, 60, true)
		end
	end)
	for i = 2, #pts do
		local pa, pb = pts[i - 1], pts[i]
		if (pb - pa).Magnitude > 0.05 then
			local mid = (pa + pb) / 2
			FX.mesh("ball", {
				cf = CFrame.lookAt(mid, pb),
				size = Vector3.new(3, 1.2, (pb - pa).Magnitude + 2.4),
				toSize = Vector3.new(1.6, 0.6, (pb - pa).Magnitude + 1.2),
				color = WHITE_HOT,
				toColor = MOLTEN,
				t = 0.05,
				toT = 1,
				life = 0.45,
				delay = travel * cum[i - 1] / total,
			})
		end
	end
end

local function eruption(c: Ctx)
	local spec = c.spec
	local hitT = spec.hitAt
	local times = ArtKit.pulses(spec)
	local land = times[1] or (hitT + spec.delay)
	local lastT = times[#times] or land
	local radius = math.max(spec.radius, 8)
	local center = ArtKit.center(c)
	local H = 13 -- the volcano's height
	local CR = 13 -- its foot's radius
	local CRATER = CR * 0.24
	local gCache: FX.Ground? = nil
	local function G(): FX.Ground
		if not gCache then
			gCache = groundAt(c, center)
		end
		return gCache :: FX.Ground
	end
	-- how far the volcano stands from the caster, along the ground
	local function toCaster(): number
		local r = ArtKit.root(c)
		if not r then
			return radius * 2
		end
		local d = G().pos - r.Position
		return Vector3.new(d.X, 0, d.Z).Magnitude
	end
	-- the cone's surface height at a radius from its axis (a straight cone from the crater rim to the foot)
	local function coneY(r: number): number
		return H * math.clamp((CR - r) / (CR - CRATER), 0, 1)
	end
	local path: { Vector3 }? = nil
	ArtKit.charge(c, { color = MOLTEN, seconds = hitT, strength = 1 })
	ArtKit.dim(c, DIM, math.max(0.2, land - c.late))
	-- the caster: fists burning at the hips, the ground under them cracking, heat streaming up round the body
	cue(c, 0.02, function()
		gauntlet(c, "LeftHand", 1.6, 0.5, hitT + 0.15, 0.06)
		gauntlet(c, "RightHand", 1.6, 0.5, hitT + 0.15, 0.06)
		local r = ArtKit.root(c)
		if not r then
			return
		end
		local g = groundAt(c, r.Position)
		cracks(g, 1, 6, hitT + 1.4, CRUST, nil, 0.3)
		every(c, hitT, 0.035, function()
			local rr = ArtKit.root(c)
			if not rr then
				return
			end
			VolumeFX.puff({
				at = rr.Position + Vector3.new(rnd(-2.6, 2.6), -2.8, rnd(-2.6, 2.6)),
				vel = Vector3.new(0, rnd(10, 18), 0),
				size = rnd(0.35, 0.65),
				toSize = 0.1,
				life = rnd(0.5, 0.85),
				colors = { HEAT, MOLTEN, EMBER },
				alpha = { 0, 0.1, 1 },
				rise = 4,
				drag = 0.6,
				flicker = 0.3,
				minor = true,
			})
		end)
	end)
	-- a fissure races from the caster's feet to the volcano's foot
	cue(c, 0.15, function()
		local r = ArtKit.root(c)
		if not r then
			return
		end
		local fwd = ArtKit.flat(center - r.Position)
		local from = groundAt(c, r.Position + fwd * 1.5).pos
		local to = G().pos - fwd * (CR * 0.92)
		local span = (to - from).Magnitude
		if span < 4 or (to - from):Dot(fwd) < 0 then
			return
		end
		path = fissure(c, from, to, {
			width = 1.8,
			life = lastT + 3.6 - 0.15,
			travel = 0.75,
			segs = math.clamp(math.floor(span / 3.5), 3, 16),
			jag = 1.3,
			lips = true,
		})
		every(c, lastT, 0.15, function()
			local p = path
			if p then
				smoke(c, p[math.random(1, #p)] + UP * 0.8, 1, 1.1)
			end
		end)
	end)
	-- the volcano: the ground heaves and a cone of crusted rock pushes up out of it through the charge
	cue(c, 0.15, function()
		local g = G()
		if not ArtKit.seen(c, g.pos) then
			return
		end
		local riseT = math.max(0.3, land - 0.15 - 0.05)
		local holdT = lastT - land + 0.15
		local sinkT = 2.4
		cracks(g, 3, radius * 1.15, riseT + holdT + 2, CRUST, nil, 0.3)
		every(c, riseT, 0.16, function()
			basalt(c, inDisc(g.pos, radius) + UP * 0.5, UP, 11, 2, 0.6, true)
		end)
		local down = UP * (H + 2)
		-- the cone: the Art kit's open funnel turned over (its narrow end the crater), else a dome
		local cone = piece("ak_funnel", "dome")
		local coneCF = if cone == "ak_funnel"
			then CFrame.new(g.pos + UP * (H * 0.5)) * CFrame.Angles(math.pi, 0, 0)
			else CFrame.new(g.pos + UP * (H * 0.5))
		staged(cone, {
			cf = coneCF - down,
			size = Vector3.new(CR * 2, H, CR * 2),
			color = CRAG,
			material = LAVA,
			stages = {
				{ life = riseT, toCF = coneCF, t = 0, toT = 0, ease = "out" },
				{ life = holdT, t = 0, toT = 0 },
				{
					life = sinkT,
					toCF = coneCF - down,
					toColor = CRUST,
					t = 0,
					toT = 1,
					fadeAt = 0.4,
					ease = "in",
				},
			},
		})
		-- jagged crags on its flanks and round the crater (dark against the glow)
		local crags = ArtKit.n(c, 12, g.pos, 6)
		for i = 1, crags do
			local a = i / crags * TAU + rnd(-0.25, 0.25)
			local rim = i % 3 == 0
			local rr = if rim then CRATER * rnd(1.05, 1.35) else CR * rnd(0.45, 0.88)
			local s = if rim then rnd(2.2, 3.4) else rnd(3.4, 6)
			local p = g.pos + Vector3.new(math.cos(a) * rr, coneY(rr) - s * 0.15, math.sin(a) * rr)
			local cf1 = CFrame.new(p) * spinCF()
			local basaltCrag = i % 2 == 0
			staged(rockPiece(), {
				cf = cf1 - down,
				size = Vector3.new(s, s * 0.8, s),
				color = if basaltCrag then BASALT else CRAG,
				material = if basaltCrag then ROCK else LAVA,
				stages = {
					{ life = riseT, toCF = cf1, t = 0, toT = 0, ease = "out" },
					{ life = holdT, t = 0, toT = 0 },
					{ life = sinkT, toCF = cf1 - down, t = 0, toT = 1, fadeAt = 0.4, ease = "in" },
				},
			})
		end
		-- lava seeping down its flanks, brightening as the charge builds (lumps riding up with the cone)
		local seams = ArtKit.n(c, 5, g.pos, 3)
		for i = 1, seams do
			local a = i / seams * TAU + rnd(-0.3, 0.3)
			local dir = Vector3.new(math.cos(a), 0, math.sin(a))
			for k = 0, 2 do
				local r0 = CRATER + (CR - CRATER) * k / 3
				local r1 = CRATER + (CR - CRATER) * (k + 1) / 3
				local pa = g.pos + dir * r0 + UP * (coneY(r0) + 0.2)
				local pb = g.pos + dir * r1 + UP * (coneY(r1) + 0.2)
				local cf1 = CFrame.lookAt((pa + pb) / 2, pb)
				local w = 1.8 - k * 0.3
				staged("ball", {
					cf = cf1 - down,
					size = Vector3.new(w, 0.9, (pb - pa).Magnitude + w),
					color = EMBER,
					stages = {
						{
							life = riseT,
							toCF = cf1,
							toColor = HEAT,
							t = 0.85,
							toT = 0.05,
							ease = "out",
						},
						{ life = holdT, toColor = MOLTEN, t = 0.05, toT = 0.1 },
						{
							life = sinkT * 0.6,
							toCF = cf1 - down * 0.6,
							toColor = CRUST,
							t = 0.1,
							toT = 1,
							ease = "in",
						},
					},
				})
			end
		end
		-- the crater glows brighter and brighter and vents smoke
		local craterCF = CFrame.new(g.pos + UP * (H - 0.8))
		staged("ball", {
			cf = craterCF - down,
			size = Vector3.new(CRATER * 1.6, 2, CRATER * 1.6),
			color = MOLTEN,
			stages = {
				{
					life = riseT,
					toCF = craterCF,
					toSize = Vector3.new(CRATER * 2.1, 3, CRATER * 2.1),
					toColor = HEAT,
					t = 0.6,
					toT = 0.05,
					ease = "out",
				},
				{ life = holdT, t = 0.05, toT = 0.2 },
				{ life = 1, toColor = EMBER, toT = 1 },
			},
		})
		every(c, riseT, 0.1, function(e)
			local k = math.clamp(e / riseT, 0, 1)
			local y = g.pos.Y - (H + 2) + (H + 2) * (1 - (1 - k) * (1 - k)) + H
			smoke(c, Vector3.new(g.pos.X, y + 1.5, g.pos.Z), 1, 1.6 + k * 1.6, ASH)
		end)
	end)
	-- pre-blasts: spurts out of the crater before the boom
	for _, t in { 1.1, 1.25, 1.38, 1.5 } do
		if t < land - 0.05 then
			cue(c, t, function()
				local g = G()
				fountain(c, groundPoint(g.pos + UP * (H - 0.5)), {
					h = rnd(8, 12),
					w = 2.2,
					life = 0.18,
					rate = 40,
					clots = 1,
					splats = 0,
					collar = false,
				})
				ArtKit.punch(c, g.pos, "light", MOLTEN)
			end)
		end
	end
	-- the release: the palms thrust up and a surge of magma races underground to the volcano
	cue(c, hitT, function()
		local r = ArtKit.root(c)
		if not r then
			return
		end
		local top = ArtKit.hands(c) + UP * 1.5
		flash(c, top, 3, EMBER, 0.14)
		for _ = 1, ArtKit.n(c, 16, top, 6) do
			drop(
				top,
				Vector3.new(rnd(-6, 6), rnd(28, 46), rnd(-6, 6)),
				rnd(0.7, 1.3),
				rnd(0.9, 1.3),
				60,
				true
			)
		end
		shockRing(c, groundAt(c, r.Position), 1, 9, 0.4, 1.2, HEAT)
		ArtKit.punch(c, top, "skill", MOLTEN)
		local p = path
		if p and #p >= 2 then
			surge(c, p, math.max(0.15, land - hitT))
		end
	end)
	-- the eruption
	cue(c, land, function()
		local g = G()
		if not ArtKit.seen(c, g.pos) then
			return
		end
		local top = g.pos + UP * (H - 0.5)
		flash(c, top, 10, MOLTEN, 0.25, true)
		column(c, top, 55, 7, lastT - land + 0.6)
		ashCloud(c, top + UP * 55, 20, lastT - land + 2.4)
		-- a ring of molten lumps blasted out flat from the crater rim, and ash billowing up round the column
		shockRing(c, groundPoint(top), CRATER, radius * 1.5, 0.6, 2.6, HEAT)
		every(c, lastT - land + 1.2, 0.09, function(e)
			local a = rnd(0, TAU)
			local rr = rnd(5, 9) + e * 3
			smoke(
				c,
				top + Vector3.new(math.cos(a) * rr, rnd(4, 26), math.sin(a) * rr),
				1,
				rnd(3, 4.5),
				ASH
			)
		end)
		local list: { BombSpec } = {}
		for i = 1, ArtKit.n(c, 18, top, 8) do
			local a = rnd(0, TAU)
			local d = rnd(CR * 0.8, radius * 1.6)
			table.insert(list, {
				from = top + UP * rnd(2, 8),
				to = g.pos + Vector3.new(math.cos(a) * d, 0, math.sin(a) * d),
				flight = rnd(0.9, 2.0),
				size = rnd(1.4, 3.2),
				quiet = i % 2 == 0,
			})
		end
		bombs(c, list)
		-- lava pouring down the flanks, then rivers out across the ground
		local pours = ArtKit.n(c, 7, g.pos, 3)
		for i = 1, pours do
			local a = i / pours * TAU + rnd(-0.2, 0.2)
			local dir = Vector3.new(math.cos(a), 0, math.sin(a))
			local pts: { Vector3 } = {}
			for k = 0, 3 do
				local rr = CRATER + (CR - CRATER) * k / 3
				table.insert(pts, g.pos + dir * rr + UP * (coneY(rr) + 0.35))
			end
			flow(pts, 2.6, 2.2, 1.1, lastT - land + 2.4, 0.3, false)
		end
		rivers(c, g, 6, CR * 0.95, radius * 1.3, lastT - land + 4.6)
		local reach = math.min(radius * 2.4, toCaster() + 3)
		shockRing(c, g, CR * 0.6, reach, 0.9, 2.4, HEAT)
		shockRing(c, g, CR * 0.4, reach * 0.75, 1.1, 2, MOLTEN, 0.1)
		hotRocks(c, top, UP, 60, 12, 1.6)
		ArtKit.punch(c, top, "ultimate", MOLTEN)
	end)
	-- secondary vents blow on the flanks
	for i = 2, #times - 1 do
		cue(c, times[i], function()
			local g = G()
			if not ArtKit.seen(c, g.pos) then
				return
			end
			local a = (i - 2) * 2.1 + 0.6
			local rr = CR * 0.6
			local vent = g.pos + Vector3.new(math.cos(a) * rr, coneY(rr), math.sin(a) * rr)
			flash(c, vent, 7, MOLTEN, 0.2, i == 2)
			column(c, vent, rnd(22, 30), 3, 0.35)
			shockRing(c, groundPoint(vent), 1.5, 12, 0.45, 1.6, HEAT)
			local list: { BombSpec } = {}
			for k = 1, ArtKit.n(c, 4, vent, 2) do
				local b = rnd(0, TAU)
				local d = rnd(CR * 0.9, radius * 1.4)
				table.insert(list, {
					from = vent + UP * 3,
					to = g.pos + Vector3.new(math.cos(b) * d, 0, math.sin(b) * d),
					flight = rnd(0.8, 1.4),
					size = rnd(1.3, 2.4),
					quiet = k % 2 == 0,
				})
			end
			bombs(c, list)
			smoke(c, vent + UP * 6, 6, 3, ASH)
			ArtKit.punch(c, vent, "heavy", MOLTEN)
		end)
	end
	-- the last pulse: the cone blows apart
	cue(c, lastT, function()
		local g = G()
		if not ArtKit.seen(c, g.pos) then
			return
		end
		local top = g.pos + UP * (H - 0.5)
		flash(c, top, 11, HEAT, 0.25, true)
		column(c, top, 70, 10, 0.9)
		hotRocks(c, g.pos + UP * (H * 0.6), UP, 70, 16, 2.4)
		basalt(c, g.pos + UP * 2, UP, 55, 14, 1.6)
		shockRing(c, g, CR, math.min(radius * 2.8, toCaster() + 3), 1.0, 2.6, HEAT)
		local list: { BombSpec } = {}
		for i = 1, ArtKit.n(c, 10, top, 5) do
			local a = rnd(0, TAU)
			local d = rnd(CR, radius * 1.7)
			table.insert(list, {
				from = top + UP * rnd(3, 9),
				to = g.pos + Vector3.new(math.cos(a) * d, 0, math.sin(a) * d),
				flight = rnd(1.0, 1.9),
				size = rnd(1.6, 3.4),
				quiet = i % 2 == 0,
			})
		end
		bombs(c, list)
		ArtKit.punch(c, top, "ultimate", HEAT)
	end)
	-- the aftermath: a caldera of lava stays, bubbling and smoking, ash and embers drifting down over it all
	cue(c, lastT + 0.1, function()
		local g = G()
		if not ArtKit.seen(c, g.pos) then
			return
		end
		pool(
			c,
			g,
			CR * 1.05,
			{ life = 5.2, grow = 0.6, rafts = 12, bubbles = 0.07, smoke = 0.18, light = true }
		)
		ArtKit.crater(c, g, CR, { rocks = 12, life = 6 })
		every(c, 4.5, 0.2, function(e)
			smoke(
				c,
				inDisc(g.pos, CR * 0.7) + UP * rnd(2, 6),
				1,
				math.max(1.2, 3.4 - e * 0.45),
				ASH
			)
		end)
		every(c, 3.6, 0.05, function()
			local p = inDisc(g.pos, radius * 1.6) + UP * rnd(14, 30)
			VolumeFX.puff({
				at = p,
				vel = Vector3.new(rnd(-2, 2), rnd(-7, -3), rnd(-2, 2)),
				size = rnd(0.25, 0.5),
				toSize = 0.08,
				life = rnd(1.5, 2.6),
				colors = { HEAT, MOLTEN, EMBER, CRUST },
				alpha = { 0.1, 0.2, 0.5, 1 },
				drag = 0.4,
				flicker = 0.35,
				minor = true,
			})
		end)
	end)
end

-- ------------------------------------------------------------------ F: Lava Surf

local function lavaSurf(c: Ctx)
	local spec = c.spec
	local start = spec.hitAt
	local life = ArtKit.ride(spec)
	ArtKit.charge(c, { color = MOLTEN, seconds = start, strength = 0.4 })
	-- the ground under the feet glows, cracks and swells into a molten mound
	cue(c, 0, function()
		local r = ArtKit.root(c)
		if not r then
			return
		end
		local g = groundAt(c, r.Position)
		if not ArtKit.seen(c, g.pos) then
			return
		end
		cracks(g, 0.8, 3.6, start + 0.5, CRUST)
		pool(c, g, 2.2, { life = start + 0.4, grow = start * 0.8, rafts = 0, scorch = false })
		every(c, start, 0.03, function()
			ember(inDisc(g.pos, 2.5) + UP * 0.3)
		end)
	end)
	-- the mound bursts and the board rides out of it on a swell of lava
	cue(c, start, function()
		local r = ArtKit.root(c)
		if not r then
			return
		end
		local g = groundAt(c, r.Position)
		if not ArtKit.seen(c, g.pos) then
			return
		end
		flash(c, g.pos + UP * 0.6, 3, MOLTEN, 0.14, true)
		for _ = 1, ArtKit.n(c, 18, g.pos, 6) do
			drop(
				g.pos + UP * 0.5,
				Vector3.new(rnd(-10, 10), rnd(14, 26), rnd(-10, 10)),
				rnd(0.6, 1.2),
				rnd(0.8, 1.1),
				60,
				true
			)
		end
		crustCrown(c, g, 7, 1.5, 3, 1.8)
		shockRing(c, g, 1, 8, 0.4, 1.2, HEAT)
		basalt(c, g.pos + UP * 0.5, UP, 22, 6, 0.6)
		pool(c, g, 3, { life = 2.5, rafts = 2 })
		local hold = math.max(0.3, life - math.max(0, c.late - start))
		FX.mesh(platePiece(), {
			cf = CFrame.new(0, -3.05, 0.1),
			size = Vector3.new(3.6, 0.75, 6.6),
			color = MOLTEN,
			material = LAVA,
			t = 0,
			toT = 0,
			fadeAt = 0.97,
			life = hold,
			follow = r,
		})
		FX.mesh("ball", {
			cf = CFrame.new(0, -3.45, 0.1),
			size = Vector3.new(4.2, 0.6, 7.2),
			color = HEAT,
			t = 0.15,
			toT = 0.15,
			life = hold,
			follow = r,
		})
		FX.mesh("ball", {
			cf = CFrame.new(0, -3.5, 0.9),
			size = Vector3.new(6, 2.2, 9.5),
			color = CRAG,
			material = LAVA,
			t = 0,
			toT = 0,
			life = hold,
			follow = r,
		})
		FX.mesh("ball", {
			cf = CFrame.new(0, -3.35, 0.9),
			size = Vector3.new(7.2, 2.8, 10.5),
			color = MOLTEN,
			t = 0.6,
			toT = 0.6,
			life = hold,
			follow = r,
		})
	end)
	-- the ride: spray off both sides, embers off the swell, a river of lava laid behind that cools and crusts
	cue(c, start, function()
		local nextSeg = 0
		local side = 1
		local lastBack: Vector3? = nil
		every(c, life, 0.03, function(e)
			local r = ArtKit.root(c)
			if not r or not ArtKit.seen(c, r.Position) then
				return
			end
			local look = ArtKit.flat(r.CFrame.LookVector)
			local right = look:Cross(UP)
			local base = r.Position - UP * 3.2
			side = -side
			blob(
				base + right * side * 2.3 + look * rnd(-1, 1.5),
				right * side * rnd(10, 16) + UP * rnd(8, 14) - look * rnd(2, 6),
				rnd(0.8, 1.3),
				rnd(0.5, 0.7),
				60,
				0.2,
				true,
				math.random() < 0.4
			)
			if math.random() < 0.4 then
				ember(base + VolumeFX.dir() * 2)
			end
			if e >= nextSeg then
				nextSeg = e + 0.09
				local back = base - look * 3.8
				local g = groundAt(c, back + UP * 2)
				if (g.pos - back).Magnitude < 7 then
					if isWet(g) then
						steam(c, g.pos + UP, 2, 1.8)
						FX.mesh(platePiece(), {
							cf = CFrame.new(g.pos + UP * 0.1) * CFrame.Angles(0, rnd(0, TAU), 0),
							size = Vector3.new(3, 0.5, 2.6),
							color = EMBER,
							toColor = BASALT,
							material = LAVA,
							t = 0,
							toT = 1,
							fadeAt = 0.75,
							life = 2.4,
						})
						lastBack = nil
					else
						local from = lastBack or (g.pos + look * 1.5)
						lobe(from, g.pos, 3.2, 0.9, 2.6)
						FX.mesh(platePiece(), {
							cf = CFrame.new(g.pos + UP * 0.35 + right * rnd(-0.7, 0.7))
								* CFrame.Angles(0, rnd(0, TAU), 0),
							size = Vector3.new(1.4, 0.3, 1.2),
							toSize = Vector3.new(2.6, 0.32, 2.2),
							color = MOLTEN,
							toColor = BASALT,
							material = LAVA,
							t = 0,
							toT = 1,
							fadeAt = 0.75,
							life = 2.3,
							delay = 0.4,
						})
						if math.random() < 0.3 then
							smoke(c, g.pos + UP * 0.6, 1, 0.9)
						end
						lastBack = g.pos
					end
				else
					lastBack = nil
				end
			end
		end)
	end)
	-- the end: the board breaks up into basalt and the swell slumps into a pool
	cue(c, start + life, function()
		local r = ArtKit.root(c)
		if not r then
			return
		end
		local g = groundAt(c, r.Position)
		if not ArtKit.seen(c, g.pos) then
			return
		end
		local look = ArtKit.flat(r.CFrame.LookVector)
		flash(c, g.pos + UP * 0.6, 2.4, MOLTEN, 0.12)
		basalt(c, r.Position - UP * 2.6, (UP + look * 0.6).Unit, 16, 8, 0.7)
		for _ = 1, ArtKit.n(c, 12, g.pos, 4) do
			drop(
				g.pos + UP * 0.6,
				Vector3.new(rnd(-8, 8), rnd(10, 18), rnd(-8, 8)) + look * 6,
				rnd(0.5, 1),
				rnd(0.7, 1),
				60,
				true
			)
		end
		shockRing(c, g, 1, 6.5, 0.35, 1, MOLTEN)
		pool(c, g, 3.2, { life = 2.4, rafts = 2 })
	end)
end

-- ------------------------------------------------------------------ the M1 chain (the fire clips Fire_M1_1..4)

type M1Strike = { part: string, base: string, big: boolean }

local M1: { M1Strike } = {
	{ part = "LeftHand", base = "LeftUpperArm", big = false }, -- the jab
	{ part = "RightHand", base = "RightUpperArm", big = false }, -- the cross
	{ part = "LeftHand", base = "LeftUpperArm", big = false }, -- the uppercut
	{ part = "RightFoot", base = "RightUpperLeg", big = true }, -- the finisher kick
}

local function m1(c: Ctx)
	local spec = c.spec
	local idx = math.clamp(spec.index, 1, #M1)
	local m = M1[idx]
	local hitT = spec.hitAt
	local s = if m.big then 1.35 else 1 + (idx - 1) * 0.08
	-- the striking part cakes in crust and drips; a molten smear follows its whole swing
	cue(c, 0, function()
		gauntlet(c, m.part, 1.3 * s, math.max(0.06, hitT - 0.03), hitT + 0.3, 0.045)
	end)
	cue(c, 0.02, function()
		smear(c, m.part, math.max(0.05, hitT + 0.05 - 0.02), 1.2 * s)
	end)
	-- contact: a splash of molten rock bursting down the arm's line to about 5 studs, spray, a crust chunk, and the
	-- drips splatting on the ground ahead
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
			d = (fwd + UP * 0.15).Unit
		end
		flash(c, p + d * 0.5, 2.4 * s, MOLTEN, 0.12)
		mass(p + d * 0.8, d * 20 + UP * 2, 1.8 * s, 4.4 * s, 0.45, 5)
		mass(p + d * 1.8, d * 28 + UP * 3, 1.3 * s, 3.4 * s, 0.4, 6)
		for _ = 1, ArtKit.n(c, if m.big then 16 else 12, p, 4) do
			local v = (d + right * rnd(-0.8, 0.8) + UP * rnd(0.1, 0.7)).Unit * rnd(14, 26)
			if math.random() < 0.3 then
				blob(
					p + d * 0.6,
					v,
					rnd(1.0, 1.5) * s,
					rnd(0.5, 0.7),
					60,
					0.2,
					true,
					math.random() < 0.5
				)
			else
				drop(p + d * 0.6, v, rnd(0.55, 0.95), rnd(0.45, 0.65), 60, true)
			end
		end
		crustRock(p + d * 0.8, d * 16 + UP * 7, 1.1 * s, 0.65, 60, true)
		local g = groundAt(c, p + d * 3.5)
		splat(c, g, 1.1 * s)
		if m.big then
			-- the finisher: a low sweep of molten spray across the front, a pool that crusts, bombs and basalt
			for k = 0, 12 do
				local a = math.rad(-80 + 13.3 * k)
				local dir = fwd * math.cos(a) + right * math.sin(a)
				blob(
					r.Position + dir * 3.5 - UP * 1.2,
					dir * rnd(10, 16) + UP * rnd(6, 11),
					rnd(1.3, 2),
					rnd(0.55, 0.75),
					60,
					0.2,
					true,
					k % 2 == 0
				)
			end
			local gp = groundAt(c, r.Position + fwd * 4.5)
			pool(c, gp, 3.2, { life = 2.2, rafts = 2, bubbles = 0.15 })
			shockRing(c, gp, 1, 8, 0.45, 1.3, HEAT)
			local list: { BombSpec } = {}
			for _ = 1, ArtKit.n(c, 4, p, 1) do
				table.insert(list, {
					from = p + d,
					to = ArtKit.inDisc(r.Position + fwd * 6.5, 3),
					flight = rnd(0.45, 0.7),
					size = rnd(0.9, 1.3),
				})
			end
			bombs(c, list)
			basalt(c, p, d + UP * 0.4, 22, 6, 0.6)
			ArtKit.punch(c, p, "skill", MOLTEN)
		else
			ArtKit.punch(c, p, "light", MOLTEN)
		end
	end)
end

-- ------------------------------------------------------------------ hits and server effects

local TIER_SIZE: { [string]: number } = {
	light = 1,
	skill = 1.3,
	heavy = 1.5,
	finisher = 1.6,
	ultimate = 2.2,
}

local BODY = {
	"UpperTorso",
	"LowerTorso",
	"LeftUpperArm",
	"RightUpperArm",
	"Head",
	"LeftUpperLeg",
	"RightUpperLeg",
}

-- A molten flash over a body (a Highlight fading out over `life`).
local function bodyFlash(c: Ctx, model: Model, life: number, t0: number)
	local h = Instance.new("Highlight")
	h.FillColor = MOLTEN
	h.OutlineColor = HEAT
	h.FillTransparency = t0
	h.OutlineTransparency = math.min(1, t0 + 0.2)
	h.DepthMode = Enum.HighlightDepthMode.Occluded
	h.Adornee = model
	h.Parent = FX.folder()
	local gone = false
	local function finish()
		if not gone then
			gone = true
			h:Destroy()
		end
	end
	tick(c, life + 0.1, function(e)
		if gone then
			return
		end
		local k = math.clamp(e / life, 0, 1)
		h.FillTransparency = t0 + (1 - t0) * k
		h.OutlineTransparency = math.min(1, t0 + 0.2 + (0.8 - t0) * k)
		if k >= 1 then
			finish()
		end
	end)
	FX.after(life + 0.3, finish)
end

-- Every hit Lava lands: molten rock splashes onto the victim and sticks (glowing crust clumps clinging to the body
-- that cool to black and fall away), a crown of molten spatter thrown up off the body, drips, smoke curling off, a
-- molten flash over the body; heavy and up add lumps racing out round the feet and a pool under them.
local function hit(victim: Model, _spec: Spec?, pos: Vector3, mine: boolean, tier: string)
	guard("hit", function()
		local root = FX.rootOf(victim)
		local p = if root then root.Position else pos
		if FX.detail(p, mine) <= 0 then
			return
		end
		local s = TIER_SIZE[tier] or 1.2
		local c = fakeCtx(victim, mine, p)
		local prev = FX.others
		FX.others = not mine
		local torso = FX.partOf(victim, "UpperTorso")
		local chest = if torso then torso.Position else p + UP * 0.8
		flash(c, chest, 2.4 * s, MOLTEN, 0.14, s >= 2)
		mass(chest, UP * 4, 1.6 * s, 3.4 * s, 0.4, 4)
		-- glowing crust clumps clinging to the body
		local stuck = math.clamp(math.floor(2 + s * 1.8), 3, 7)
		for _ = 1, ArtKit.n(c, stuck, p, 2) do
			local part = FX.partOf(victim, BODY[math.random(1, #BODY)])
			if part then
				local size = rnd(0.7, 1.1) * math.sqrt(s)
				local life = rnd(1.1, 1.8)
				local off = CFrame.new(VolumeFX.dir() * part.Size.Magnitude * 0.32) * spinCF()
				staged(rockPiece(), {
					cf = off,
					size = Vector3.one * size,
					color = MOLTEN,
					material = LAVA,
					follow = part,
					stages = {
						{ life = life * 0.4, toColor = CRAG, t = 0, toT = 0, ease = "linear" },
						{
							life = life * 0.6,
							toColor = BASALT,
							t = 0,
							toT = 1,
							fadeAt = 0.6,
							ease = "linear",
						},
					},
				})
				FX.mesh("ball", {
					cf = off,
					size = Vector3.one * size * 1.7,
					toSize = Vector3.one * size * 1.1,
					color = HEAT,
					toColor = EMBER,
					t = 0.35,
					toT = 1,
					life = life * 0.5,
					follow = part,
				})
			end
		end
		-- a crown of molten spatter thrown up and out off the body
		for _ = 1, ArtKit.n(c, math.floor(10 * s), p, 4) do
			local a = rnd(0, TAU)
			local v = Vector3.new(math.cos(a) * rnd(6, 14), rnd(12, 22), math.sin(a) * rnd(6, 14))
				* math.sqrt(s)
			if math.random() < 0.35 then
				blob(
					chest,
					v,
					rnd(0.9, 1.4) * math.sqrt(s),
					rnd(0.7, 1),
					60,
					0.2,
					true,
					math.random() < 0.5
				)
			else
				drop(chest, v, rnd(0.5, 0.85) * math.sqrt(s), rnd(0.6, 0.9), 60, true)
			end
		end
		every(c, 1.0, 0.06, function()
			local part = FX.partOf(victim, BODY[math.random(1, #BODY)])
			if part then
				drop(
					part.Position + VolumeFX.dir() * 0.5,
					Vector3.new(0, -2, 0),
					rnd(0.35, 0.55),
					0.5,
					55,
					true
				)
			end
		end)
		smoke(c, chest + UP * 1.2, 1, 1 * s)
		FX.after(0.35, function()
			smoke(c, chest + UP * 1.6, 1, 1.1 * s)
		end)
		if s >= 1.5 then
			local g = FX.ground(p, victim)
			shockRing(c, g, 0.8, 3 * s, 0.4, 0.9 * s, HEAT)
			pool(c, g, 1.4 * s, { life = 2.2, rafts = 2 })
		end
		bodyFlash(c, victim, 0.4, 0.15)
		if FX.isMine(victim) then
			FX.shake(0.3 * s)
			FX.flash(EMBER, 0.06 * s, 0.3)
		end
		FX.others = prev
	end)
end

-- The server's effects for a Lava fighter: "phase" (a hit passed through the user's molten body).
local function effect(id: string, pos: Vector3, target: Instance?): boolean
	if id ~= "phase" then
		return false
	end
	local model: Model? = if target and target:IsA("Model") then target else nil
	guard("phase", function()
		local mine = FX.isMine(model)
		if FX.detail(pos, mine) <= 0 then
			return
		end
		local prev = FX.others
		FX.others = not mine
		local c = fakeCtx(model or (workspace :: any), mine, pos)
		local torso = if model then FX.partOf(model, "UpperTorso") else nil
		local chest = if torso then torso.Position else pos + UP * 0.8
		flash(c, chest, 2.4, MOLTEN, 0.14)
		-- the blow splashes through molten rock: drops and blobs burst out sideways and land
		for _ = 1, ArtKit.n(c, 16, pos, 5) do
			local a = rnd(0, TAU)
			local v = Vector3.new(math.cos(a) * rnd(12, 20), rnd(6, 13), math.sin(a) * rnd(12, 20))
			if math.random() < 0.3 then
				blob(chest, v, rnd(1, 1.5), rnd(0.55, 0.8), 60, 0.2, true, math.random() < 0.5)
			else
				drop(chest, v, rnd(0.55, 0.9), rnd(0.5, 0.75), 60, true)
			end
		end
		shockRing(c, groundPoint(chest - UP * 0.5), 0.8, 4.5, 0.32, 1, HEAT)
		steam(c, chest + UP * 0.5, 3, 1.4)
		local g = FX.ground(pos, model)
		pool(c, g, 2.4, { life = 1.8, rafts = 2 })
		if model then
			bodyFlash(c, model, 0.55, 0.05)
			every(c, 0.6, 0.05, function()
				local part = FX.partOf(model, BODY[math.random(1, #BODY)])
				if part then
					drop(
						part.Position + VolumeFX.dir() * 0.5,
						Vector3.new(0, -2, 0),
						rnd(0.4, 0.6),
						0.5,
						55,
						true
					)
				end
			end)
		end
		FX.others = prev
	end)
	return true
end

-- ------------------------------------------------------------------ the module

local MOVES: { [string]: (Ctx) -> () } = {
	lava_fist = lavaFist,
	magma_spit = magmaSpit,
	lava_floor = lavaFloor,
	eruption = eruption,
	lava_surf = lavaSurf,
}

local Lava: ArtsRegistry.ArtModule = {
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
	effect = effect,
	hit = hit,
}

return Lava
