--!strict
-- Sound: sound made visible (the Arts overhaul, 2026-11-09). The brief is docs/ARTS_OVERHAUL.md; this Art's design,
-- the beats for the sound lead and the captures are in docs/arts/sound.md. The owner rejected the old look (PowerFX2b's
-- sound: faint glass bands and hairline rings that blinked for 0.3 s, most of them facing away from the camera).
--
-- Sound is the one Art that keeps time. Everything it draws is round and concentric and comes in beats, the way a
-- shockwave or a speaker cone looks in slow motion:
--   fronts   a pressure front is a crisp white-hot Neon ring with a magenta ring just inside it (the rarefaction behind
--            the wave), turned to face whoever is looking, sent out in trains a wavelength apart; on the ground it is
--            the ring decal racing out (flat 3D rings on the ground read as white plates)
--   lenses   smooth glass bulging and quivering with a white rim: the air bent by pressure (it refracts on PC)
--   ground   the ground's own material swells in rings that race out like ripples on water, pebbles hop on every
--            beat (sand on a drum skin), dust is thrown out low, the resonance cracks it in concentric rings
--   echoes   every big sound repeats two or three times, weaker and smaller each time, then rings down
-- Nothing is jagged (Lightning) or flowing (water, fire, smoke): white, magenta and violet circles in rhythm. Everything
-- is on effect time, drawn as the caster's, scaled by distance and quality; every move, ticker and hit is guarded.

local ArtKit = require(script.Parent.Parent.ArtKit)
local ArtsRegistry = require(script.Parent.Parent.ArtsRegistry)
local FX = require(script.Parent.Parent.FX)
local T = require(script.Parent.Parent.FXTemplates)
local WaterFX = require(script.Parent.Parent.WaterFX)

type Ctx = ArtKit.Ctx
type Spec = ArtKit.Spec
type Ground = FX.Ground
type Handle = FX.Handle

-- ------------------------------------------------------------------ the palette (docs/arts/sound.md, Concept)

local WHITE = Color3.new(1, 1, 1)
-- Neon renders about twice as bright as its Color, clipped (the Meteor owner measured the curve): each Neon colour is
-- set at the value that renders the look in the doc, given in the comment.
local PEARL = Color3.fromRGB(151, 141, 175) -- #F4EAFF: a front's edge once its white frames are over
local LILAC = Color3.fromRGB(117, 107, 175) -- #C9A8FF: cooling edges, contour rings, echoes
local VIOLET = Color3.fromRGB(99, 78, 175) -- #8F45FF: bands, ripple glow
local MAGENTA = Color3.fromRGB(175, 73, 120) -- #FF38D2: the ring inside every edge, the mine's heart, the cracks
local HOT = Color3.fromRGB(175, 97, 137) -- #FF8AE6: a flash cooling
local DEEP = Color3.fromRGB(81, 61, 107) -- #4E1FA8: the faint outer glow, cooled cracks
-- these draw as they are (not Neon)
local DECAL_MAGENTA = Color3.fromHex("#FF4FD8") -- the ring decal's magenta (a texture: drawn as it is, times its glow)
local DECAL_LILAC = Color3.fromHex("#CDB0FF")
local LENS = Color3.fromHex("#D6C2FF") -- tinted glass: lenses, pressure spheres and domes
local VAPOUR = Color3.fromHex("#F7F3FF") -- the vapour cone and its wisps
local FLOOD = Color3.fromHex("#F2E4FF") -- the light a boom throws on the ground (pale and weak: it washed the sand)
local DIM = Color3.fromHex("#C29AFF") -- the world's tint under the ultimate's charge
local CHARGE = Color3.fromHex("#D97CFF") -- the body's charge glow (a Highlight)
local GROOVE = Color3.fromHex("#24172F") -- ground cracked by the resonance
local TINT = Color3.fromHex("#FFA6F0") -- the screen's tint on a punch

local NEON = Enum.Material.Neon
local GLASS = Enum.Material.Glass
local PLASTIC = Enum.Material.SmoothPlastic
local UP = Vector3.yAxis
local TAU = math.pi * 2
local PAL: ArtKit.Palette = T.PALETTES.sound
local HANDOFF = 0.004 -- a held mesh is made this long before its rise ends (it takes the rise's own pooled part)

-- ------------------------------------------------------------------ soft sheets (only dust and vapour are soft)

local ONESHOT = Enum.ParticleFlipbookMode.OneShot

-- dust thrown out low by a pressure front (quick: dust piled into a haze in other Arts' first checks)
local DUST_OUT: FX.Template = {
	texture = FX.tex("dust"),
	flip = { grid = 4, mode = ONESHOT },
	life = NumberRange.new(0.6, 0.95),
	speed = NumberRange.new(9, 16),
	size = FX.curve({ 0, 1.6 }, { 1, 5.2 }),
	transparency = FX.curve({ 0, 0.7 }, { 0.2, 0.45 }, { 1, 1 }),
	spread = Vector2.new(18, 18),
	drag = 3.2,
	accel = Vector3.new(0, 1.2, 0),
	rotation = NumberRange.new(-20, 20),
	rotSpeed = NumberRange.new(-25, 25),
	light = 0,
	zOffset = -1,
}

-- dust left hanging over the ground after a blast (slow, long)
local DUST_HANG: FX.Template = {
	texture = FX.tex("dust"),
	flip = { grid = 4, mode = ONESHOT },
	life = NumberRange.new(1.4, 2.0),
	speed = NumberRange.new(1, 3),
	size = FX.curve({ 0, 3 }, { 1, 7.5 }),
	transparency = FX.curve({ 0, 0.8 }, { 0.25, 0.55 }, { 1, 1 }),
	spread = Vector2.new(40, 40),
	drag = 1.2,
	accel = Vector3.new(0, 0.8, 0),
	rotation = NumberRange.new(0, 360),
	rotSpeed = NumberRange.new(-10, 10),
	light = 0,
	zOffset = -1.5,
}

-- dust drawn in along the ground toward the caster (the resonance breathing in, the dash's crouch)
local DUST_IN: FX.Template = {
	texture = FX.tex("dust"),
	flip = { grid = 4, mode = ONESHOT },
	life = NumberRange.new(0.6, 0.9),
	speed = NumberRange.new(9, 15),
	size = FX.curve({ 0, 2 }, { 1, 4.2 }),
	transparency = FX.curve({ 0, 0.78 }, { 0.3, 0.5 }, { 1, 1 }),
	spread = Vector2.new(10, 10),
	drag = 0.5,
	rotation = NumberRange.new(-20, 20),
	rotSpeed = NumberRange.new(-30, 30),
	light = 0,
	zOffset = -1,
}

-- vapour: the dash's condensation hanging along its path
local WISP: FX.Template = {
	texture = FX.tex("dust"),
	flip = { grid = 4, mode = ONESHOT },
	life = NumberRange.new(1.0, 1.5),
	speed = NumberRange.new(0.5, 2),
	size = FX.curve({ 0, 1.8 }, { 1, 5 }),
	transparency = FX.curve({ 0, 0.55 }, { 0.4, 0.65 }, { 1, 1 }),
	spread = Vector2.new(60, 60),
	drag = 1.5,
	accel = Vector3.new(0, 0.6, 0),
	rotation = NumberRange.new(0, 360),
	rotSpeed = NumberRange.new(-15, 15),
	light = 0,
	zOffset = -1,
}

-- ------------------------------------------------------------------ time (all on effect time, guarded)

local function oops(err: any)
	warn("[Sound] " .. tostring(err))
end

-- fn at `t` seconds into the cast (ArtKit.cue: drawn as the caster's; a late cast skips what is long over)
local function at(c: Ctx, t: number, fn: () -> ())
	ArtKit.cue(c, t, function()
		local ok, err = pcall(fn :: any)
		if not ok then
			oops(err)
		end
	end)
end

-- fn after `dt` seconds of effect time from now (keeps FX.others)
local function later(dt: number, fn: () -> ())
	FX.after(math.max(0, dt), function()
		local ok, err = pcall(fn :: any)
		if not ok then
			oops(err)
		end
	end)
end

-- a per-frame ticker drawn as the caster's that an error stops (never the effect loop)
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

-- fn(e) about every `step` seconds for `life` (less often on low graphics)
local function every(c: Ctx, life: number, step: number, fn: (e: number) -> ()): FX.TickHandle
	local nextAt = 0
	return run(c, life, function(e)
		if e < nextAt then
			return
		end
		nextAt = e + step / math.max(FX.quality(), 0.35)
		fn(e)
	end)
end

-- A long piece that starts at `t` and lasts `len`: a late cast (someone else's) joins it part-way through instead of
-- dropping it; fn gets how far in it starts.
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

-- ------------------------------------------------------------------ small helpers

local function rnd(a: number, b: number): number
	return a + (b - a) * math.random()
end

-- an Art kit piece, or the main kit's stand-in while the Art kit is still loading
local function piece(name: string, fallback: string): string
	return if ArtKit.has(name) then name else fallback
end

-- transparency for a piece driven by hand (someone else's effects fade by their opacity setting)
local function vis(t: number): number
	local o = FX.settings.otherOpacity
	if FX.others and o < 1 then
		return t + (1 - t) * (1 - o)
	end
	return t
end

-- from `p` toward this client's camera (rings and lenses that face whoever is looking), else `fallback`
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

local function camDist(p: Vector3): number
	local cam = workspace.CurrentCamera
	return if cam then (cam.CFrame.Position - p).Magnitude else math.huge
end

-- the strongest of the beats that already struck, decaying `rate` per second (1 on a beat, falling to 0)
local function envelope(times: { number }, t: number, rate: number): number
	local v = 0
	for _, b in times do
		if t >= b then
			v = math.max(v, math.exp(-(t - b) * rate))
		end
	end
	return v
end

-- how strongly this client takes a beat at `p`: the caster fully, anyone else less with the camera's distance
local function near(c: Ctx, p: Vector3, reach: number): number
	if c.mine then
		return 1
	end
	return math.clamp(1 - (camDist(p) - 20) / math.max(reach - 20, 1), 0, 1) * 0.5
end

-- The air shudders: a short shake on a beat.
local function shudder(c: Ctx, p: Vector3, strength: number)
	local k = near(c, p, 70)
	if k > 0.02 then
		FX.shake(strength * k)
	end
end

-- The rings glow: the bloom held up through a move's loud part (ArtKit.punch lifts it for a beat only; kept moderate,
-- a full boost washes sunlit sand white).
local function glow(c: Ctx, p: Vector3, peak: number, hold: number)
	local k = near(c, p, 90)
	if k > 0.05 then
		later(0.17, function()
			ArtKit.bloom(peak * k, 0.05, hold, 0.5)
		end)
	end
end

-- ------------------------------------------------------------------ the ground

-- the ground's own stone for pebbles and rocks (sand stays sand; grass and wood give earth's slate)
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
local SANDY = Color3.fromRGB(214, 196, 162)

local function isWater(g: Ground): boolean
	return g.material == GLASS
end

local function stone(g: Ground): (Enum.Material, Color3)
	if ROCKY[g.material] then
		return g.material, g.color
	end
	return Enum.Material.Slate, EARTH:Lerp(g.color, 0.15)
end

local function dustOf(g: Ground): Color3
	local _, col = stone(g)
	return col:Lerp(SANDY, 0.4)
end

-- ------------------------------------------------------------------ held pieces (driven every frame)

-- A held piece: constant looks from FX.mesh, placed every frame by a ticker (meshes step before tickers, so what the
-- ticker writes is what's drawn). Its life must outlast the ticker that drives it: a pooled part is reused once its
-- mesh ends.
local function held(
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

local function put(h: Handle, cf: CFrame, size: Vector3, color: Color3?, t: number?)
	local p = h.part
	p.CFrame = cf
	p.Size = size
	if color then
		p.Color = color
	end
	if t then
		p.Transparency = vis(math.clamp(t, 0, 1))
	end
end

-- Pieces driven by fn(e, hs) every frame for `life` (fn returns false to end early), released when done. Make the
-- pieces with `held` and a life of at least life + 0.6.
local function drive(
	c: Ctx,
	life: number,
	hs: { Handle },
	fn: (e: number, hs: { Handle }) -> boolean?
)
	local alive = true
	local function finish()
		if alive then
			alive = false
			for _, h in hs do
				FX.release(h)
			end
		end
	end
	run(c, life + 0.3, function(e)
		if not alive then
			return
		end
		if e >= life then
			finish()
			return
		end
		if fn(e, hs) == false then
			finish()
		end
	end)
	later(life + 0.35, finish)
end

-- The axis of a flat ring turned toward this client's camera (the kit's thin ring is one-sided: +Y is its face).
local function facingAxis(p: Vector3, axis: Vector3): Vector3
	return if axis:Dot(toCam(p, axis)) < 0 then -axis else axis
end

-- ------------------------------------------------------------------ the pieces

export type FrontOpts = {
	at: Vector3,
	toAt: Vector3?, -- travels while it grows (a front marching out)
	axis: Vector3?, -- the ring's axis (default up: lying flat)
	r0: number,
	r1: number,
	life: number,
	h: number?, -- a 3D ring's thickness along the axis (default max(0.3, r1 * 0.04))
	squash: number?, -- its height across the axis as a share of its width (an ellipse; default 1)
	edge: Color3?, -- the edge's colour at birth (default white-hot)
	toEdge: Color3?, -- ... as it fades (default LILAC)
	t0: number?, -- transparency at birth (default 0: opaque, so it still reads through glass)
	glow: Color3?, -- the ring just inside the edge (default MAGENTA)
	noGlow: boolean?,
	glass: boolean?, -- a band of tinted glass under the edge (it bends the world behind it)
	delay: number?,
	ease: FX.Ease?,
	fade: number?, -- when the fade starts (share of the life, default 0.3)
	fat: boolean?, -- always the 3D torus (small rings and rings seen edge-on use it anyway)
	spin: number?,
}

-- A pressure front: Sound's ring. Seen face-on and big it is crisp: the kit's thin flat ring (8% of its radius wide)
-- in white-hot Neon cooling to lilac, a magenta one just inside it, both turned to face this client's camera; small or
-- seen edge-on it is the Art kit's torus (a flat ring edge-on is invisible). Big ones can carry a glass band.
local function front(c: Ctx, o: FrontOpts)
	if not ArtKit.seen(c, o.at) then
		return
	end
	local axis = if o.axis and o.axis.Magnitude > 1e-3 then o.axis.Unit else UP
	local sq = o.squash or 1
	local ease: FX.Ease = o.ease or "out"
	local fade = o.fade or 0.3
	local delay = o.delay or 0
	local t0 = o.t0 or 0
	-- (judged where it ends up: a rising ring spends its life above the camera; a big torus sweeping past the camera
	-- turns into a fat bar across the view, so rings that pass close to it are always the thin ones)
	local centre = o.toAt or o.at
	local facing = axis:Dot(toCam(centre, axis))
	local close = camDist(centre) < o.r1 * 1.3
	if
		not o.fat
		and o.r1 >= 4.5
		and (math.abs(facing) > 0.35 or close)
		and ArtKit.has("ring_thin")
	then
		local a = if facing < 0 then -axis else axis
		local cf0 = ArtKit.along(o.at, a)
		local cf1 = if o.toAt then ArtKit.along(o.toAt, a) else nil
		FX.mesh("ring_thin", {
			cf = cf0,
			toCF = cf1,
			size = Vector3.new(o.r0 * 2, 0.1, o.r0 * 2 * sq),
			toSize = Vector3.new(o.r1 * 2, 0.1, o.r1 * 2 * sq),
			color = o.edge or WHITE,
			toColor = o.toEdge or LILAC,
			t = t0,
			toT = 1,
			fadeAt = fade,
			life = o.life,
			delay = delay,
			ease = ease,
			spin = o.spin,
		})
		if not o.noGlow then
			local k = 0.86
			FX.mesh("ring_thin", {
				cf = cf0,
				toCF = cf1,
				size = Vector3.new(o.r0 * 2 * k, 0.1, o.r0 * 2 * k * sq),
				toSize = Vector3.new(o.r1 * 2 * k, 0.1, o.r1 * 2 * k * sq),
				color = o.glow or MAGENTA,
				toColor = DEEP,
				t = t0,
				toT = 1,
				fadeAt = fade * 0.8,
				life = o.life * 1.1,
				delay = delay + 0.025,
				ease = ease,
			})
		end
	else
		local h = o.h or math.max(0.3, o.r1 * 0.04)
		local torus = piece(if o.fat then "ak_torus_fat" else "ak_torus", "ring")
		local cf0 = ArtKit.along(o.at, axis)
		local cf1 = if o.toAt then ArtKit.along(o.toAt, axis) else nil
		FX.mesh(torus, {
			cf = cf0,
			toCF = cf1,
			size = Vector3.new(o.r0 * 2, h, o.r0 * 2 * sq),
			toSize = Vector3.new(o.r1 * 2, h * 0.45, o.r1 * 2 * sq),
			color = o.edge or WHITE,
			toColor = o.toEdge or LILAC,
			t = t0,
			toT = 1,
			fadeAt = fade,
			life = o.life,
			delay = delay,
			ease = ease,
			spin = o.spin,
		})
		if not o.noGlow then
			local k = 0.8
			FX.mesh(piece("ak_torus", "ring"), {
				cf = cf0,
				toCF = cf1,
				size = Vector3.new(o.r0 * 2 * k, h * 0.6, o.r0 * 2 * k * sq),
				toSize = Vector3.new(o.r1 * 2 * k, h * 0.3, o.r1 * 2 * k * sq),
				color = o.glow or MAGENTA,
				toColor = DEEP,
				t = math.max(t0, 0.2),
				toT = 1,
				fadeAt = fade * 0.8,
				life = o.life * 1.1,
				delay = delay + 0.025,
				ease = ease,
			})
		end
	end
	if o.glass then
		local k = 0.95
		FX.mesh(piece("ak_torus", "ring"), {
			cf = ArtKit.along(o.at, axis),
			toCF = if o.toAt then ArtKit.along(o.toAt, axis) else nil,
			size = Vector3.new(o.r0 * 2 * k, 0.6, o.r0 * 2 * k * sq),
			toSize = Vector3.new(o.r1 * 2 * k, 0.4, o.r1 * 2 * k * sq),
			color = LENS,
			material = GLASS,
			reflectance = 0.05,
			t = 0.3,
			toT = 1,
			fadeAt = 0.2,
			life = o.life * 0.85,
			delay = delay,
			ease = ease,
		})
	end
end

export type ShockOpts = {
	color: Color3?, -- default white
	toColor: Color3?,
	glow: number?, -- the decal's brightness (above 1 blooms; default 1.5)
	t0: number?,
	delay: number?,
	ease: FX.Ease?, -- default expo (out); "in" for a ring closing in
	fade: number?,
	noGlow: boolean?, -- no magenta ring inside it
}

-- A ring racing over the ground: the ring decal (a bright inner edge fading outward), white-hot with a magenta ring
-- just inside it. A flat 3D ring on the ground past about 20 studs reads as a solid floor and the kit's tori read as
-- white plates there (guide 1.1; Tempest's third check), so every ground ring is this decal.
local function shock(c: Ctx, p: Vector3, r0: number, r1: number, life: number, o: ShockOpts?)
	if not ArtKit.seen(c, p) then
		return
	end
	local opts: ShockOpts = o or {}
	local ease: FX.Ease = opts.ease or "expo"
	local t0 = opts.t0 or 0.05
	FX.mesh("decal", {
		tex = "ring",
		cf = CFrame.new(p + UP * 0.07) * CFrame.Angles(0, math.random() * TAU, 0),
		size = Vector3.new(r0 * 2.15, 0.05, r0 * 2.15),
		toSize = Vector3.new(r1 * 2.15, 0.05, r1 * 2.15),
		color = opts.color or WHITE,
		toColor = opts.toColor or DECAL_LILAC,
		glow = opts.glow or 1.4,
		t = t0,
		toT = 1,
		fadeAt = opts.fade or 0.35,
		life = life,
		delay = opts.delay,
		ease = ease,
	})
	if not opts.noGlow then
		FX.mesh("decal", {
			tex = "ring",
			cf = CFrame.new(p + UP * 0.09) * CFrame.Angles(0, math.random() * TAU, 0),
			size = Vector3.new(r0 * 1.9, 0.05, r0 * 1.9),
			toSize = Vector3.new(r1 * 1.9, 0.05, r1 * 1.9),
			color = DECAL_MAGENTA,
			glow = 0.95,
			t = math.max(t0 + 0.2, 0.4),
			toT = 1,
			fadeAt = (opts.fade or 0.35) * 0.8,
			life = life * 1.1,
			delay = (opts.delay or 0) + 0.03,
			ease = ease,
		})
	end
end

export type LensOpts = {
	at: Vector3,
	toAt: Vector3?,
	face: Vector3, -- the lens's axis (it is flattened along it)
	r0: number,
	r1: number,
	life: number,
	depth: number?, -- thickness along the axis as a share of the width (default 0.32; 1 = a sphere)
	t0: number?, -- default 0.45
	rim: boolean?, -- a white rim round it (default true: clear glass alone read as a soap bubble)
	delay: number?,
	ease: FX.Ease?,
}

-- A lens: smooth tinted glass bulging and clearing (the air bent by pressure; it refracts the world behind it on PC),
-- with a white Neon rim so it reads on any graphics.
local function lens(c: Ctx, o: LensOpts)
	if not ArtKit.seen(c, o.at) then
		return
	end
	local depth = o.depth or 0.32
	local face = if o.face.Magnitude > 1e-3 then o.face.Unit else UP
	local ease: FX.Ease = o.ease or "out"
	FX.mesh(piece("wball", "orb"), {
		cf = ArtKit.along(o.at, face),
		toCF = if o.toAt then ArtKit.along(o.toAt, face) else nil,
		size = Vector3.new(o.r0 * 2, o.r0 * 2 * depth, o.r0 * 2),
		toSize = Vector3.new(o.r1 * 2, o.r1 * 2 * depth, o.r1 * 2),
		color = LENS,
		material = GLASS,
		reflectance = 0.06,
		t = o.t0 or 0.45,
		toT = 1,
		fadeAt = 0.35,
		life = o.life,
		delay = o.delay,
		ease = ease,
	})
	if o.rim ~= false then
		front(c, {
			at = o.at,
			toAt = o.toAt,
			axis = face,
			r0 = o.r0 * 1.04,
			r1 = o.r1 * 1.04,
			life = o.life,
			h = math.max(0.18, o.r1 * 0.05),
			noGlow = true,
			delay = o.delay,
			ease = ease,
		})
	end
end

-- The heart of a boom: a white-hot core popping for a frame or two and cooling to hot pink, a magenta glow round it,
-- and (big ones) a pale, weak light on the ground.
local function flash(c: Ctx, p: Vector3, size: number, life: number?, light: number?)
	if not ArtKit.seen(c, p) then
		return
	end
	local l = life or 0.16
	FX.mesh("ball", {
		cf = CFrame.new(p),
		size = Vector3.one * size * 0.3,
		toSize = Vector3.one * size,
		color = WHITE,
		toColor = HOT,
		t = 0,
		toT = 1,
		fadeAt = 0.12,
		life = l,
		ease = "expo",
	})
	FX.mesh("ball", {
		cf = CFrame.new(p),
		size = Vector3.one * size * 0.5,
		toSize = Vector3.one * size * 1.6,
		color = MAGENTA,
		toColor = VIOLET,
		t = 0.7,
		toT = 1,
		life = l * 1.4,
		ease = "out",
	})
	if light then
		ArtKit.light(p, FLOOD, math.min(light, 22), 1.3, l * 1.6)
	end
end

export type DomeOpts = {
	squash: number?, -- height as a share of the radius (default 1: a hemisphere)
	t0: number?, -- the glass's transparency at birth (default 0.55)
	contours: number?, -- rings riding the shell (0 to 3, default 2)
	rimR: number?, -- how far the rim races over the ground (default r1 * 1.1)
	delay: number?,
	glass: boolean?, -- default true
}

-- cos and sin of the contour rings' latitudes (25, 50 and 72 degrees)
local CONTOURS = { { 0.906, 0.423 }, { 0.643, 0.766 }, { 0.309, 0.951 } }

-- A pressure dome blowing out over the ground from `base`: a shell of smooth tinted glass (it clears before it reaches
-- this client's camera: a shell round the camera tints the whole view), its rim racing over the ground (the ring
-- decal), and opaque contour rings riding just outside the shell, which draw the dome on any graphics (glass hides
-- see-through things behind it, never opaque ones).
local function dome(c: Ctx, base: Vector3, r0: number, r1: number, life: number, o: DomeOpts?)
	if not ArtKit.seen(c, base) then
		return
	end
	local opts: DomeOpts = o or {}
	local sq = opts.squash or 1
	if opts.glass ~= false then
		local rg = math.clamp(camDist(base) - 3, math.min(r1, r0 + 2), r1)
		FX.mesh(piece("ak_dome", "dome"), {
			cf = CFrame.new(base + UP * (r0 * sq * 0.5)),
			toCF = CFrame.new(base + UP * (rg * sq * 0.5)),
			size = Vector3.new(r0 * 2, r0 * sq, r0 * 2),
			toSize = Vector3.new(rg * 2, rg * sq, rg * 2),
			color = LENS,
			material = GLASS,
			reflectance = 0.05,
			t = opts.t0 or 0.55,
			toT = 1,
			fadeAt = 0.2,
			life = life,
			delay = opts.delay,
			ease = "expo",
		})
	end
	shock(c, base, r0, opts.rimR or r1 * 1.1, life * 1.1, { delay = opts.delay, glow = 1.7 })
	for i = 1, math.min(opts.contours or 2, #CONTOURS) do
		local cs = CONTOURS[i]
		local k = cs[1] * 1.04
		front(c, {
			at = base + UP * (r0 * cs[2] * sq),
			toAt = base + UP * (r1 * cs[2] * sq),
			r0 = r0 * k,
			r1 = r1 * k,
			life = life * (1 - i * 0.08),
			h = math.max(0.3, r1 * 0.025),
			ease = "expo",
			edge = if i == 1 then WHITE else PEARL,
			toEdge = VIOLET,
			noGlow = i > 1,
			delay = opts.delay,
		})
	end
end

-- A column of rings rising out of the ground at `base` to `height`, each opening as it climbs (a geyser of sound);
-- `fat` for one seen from far off (thin rings edge-on at 60 studs were hairlines in the second check).
local function column(
	c: Ctx,
	base: Vector3,
	n: number,
	height: number,
	r0: number,
	r1: number,
	life: number,
	fat: boolean?
)
	if not ArtKit.seen(c, base) then
		return
	end
	for k = 0, n - 1 do
		front(c, {
			at = base + UP * 0.6,
			toAt = base + UP * (height * (0.7 + 0.3 * k / math.max(n - 1, 1))),
			r0 = r0,
			r1 = r1 * (0.75 + 0.25 * k / math.max(n - 1, 1)),
			life = life,
			delay = k * 0.05,
			h = if fat then 1.3 else 0.55,
			fat = fat,
			edge = if k % 2 == 0 then WHITE else PEARL,
			noGlow = k % 2 == 1,
		})
	end
end

-- The ground itself swelling in a ring that races out like a ripple on water (the ground's own material and colour, half
-- sunk, flattening as it spreads; on water it is a glass swell). h1 sets the end height (inward swells grow).
local function swell(
	c: Ctx,
	g: Ground,
	r0: number,
	r1: number,
	life: number,
	h: number,
	delay: number?,
	h1: number?,
	ease: FX.Ease?
)
	if not g.hit or not ArtKit.seen(c, g.pos) then
		return
	end
	FX.mesh(piece("ak_torus", "ring"), {
		cf = CFrame.new(g.pos + g.normal * (h * 0.08)),
		size = Vector3.new(r0 * 2, h, r0 * 2),
		toSize = Vector3.new(r1 * 2, h1 or h * 0.28, r1 * 2),
		color = g.color,
		material = g.material,
		t = 0,
		toT = 1,
		fadeAt = 0.5,
		life = life,
		delay = delay,
		ease = ease or "out",
	})
end

-- A faint glowing ripple disc spreading over the ground (the kit's disc of concentric ripples, turning slowly; strong
-- it read as a pink floor patch).
local function ripple(
	c: Ctx,
	g: Ground,
	r0: number,
	r1: number,
	life: number,
	color: Color3,
	t0: number,
	delay: number?
)
	if not g.hit or not ArtKit.seen(c, g.pos) or not ArtKit.has("ak_ripple") then
		return
	end
	FX.mesh("ak_ripple", {
		cf = FX.onGround(g, math.random() * TAU) + g.normal * 0.08,
		size = Vector3.new(r0 * 2, 0.3, r0 * 2),
		toSize = Vector3.new(r1 * 2, 0.45, r1 * 2),
		color = color,
		toColor = DEEP,
		t = math.max(t0, 0.74),
		toT = 1,
		fadeAt = 0.3,
		life = life,
		delay = delay,
		ease = "out",
		spin = 0.8,
	})
end

-- Ripple marks left pressed into the ground where a pressure wave passed (the ripple disc in the ground's own
-- material, a little darker), staying a few seconds.
local function marks(c: Ctx, g: Ground, r: number, life: number)
	if not g.hit or isWater(g) or not ArtKit.seen(c, g.pos) or not ArtKit.has("ak_ripple") then
		return
	end
	FX.mesh("ak_ripple", {
		cf = FX.onGround(g, math.random() * TAU) + g.normal * 0.03,
		size = Vector3.new(r * 1.6, 0.3, r * 1.6),
		toSize = Vector3.new(r * 2, 0.35, r * 2),
		color = g.color:Lerp(GROOVE, 0.35),
		material = g.material,
		t = 0.1,
		toT = 1,
		fadeAt = 0.75,
		life = life,
		sizeEase = "expo",
	})
end

-- A half ring lying on the ground in front of `g` (the kit's arch laid flat, its circle's centre at g): a front's
-- footprint racing forward (the clap's 90 degrees; a full ring would run back under the camera).
local function fan(
	c: Ctx,
	g: Ground,
	fwd: Vector3,
	r0: number,
	r1: number,
	life: number,
	h: number,
	material: Enum.Material,
	color: Color3,
	toColor: Color3?,
	t0: number,
	delay: number?
)
	if not g.hit or not ArtKit.seen(c, g.pos) or not ArtKit.has("ak_arc") then
		return
	end
	local right = fwd:Cross(UP).Unit
	local function cf(r: number): CFrame
		-- X across, Y forward (the arch's rise), Z up (its thickness)
		return CFrame.fromMatrix(g.pos + fwd * (r * 0.5) + UP * (h * 0.1), right, fwd)
	end
	FX.mesh("ak_arc", {
		cf = cf(r0),
		toCF = cf(r1),
		size = Vector3.new(r0 * 2, r0 * 1.11, h),
		toSize = Vector3.new(r1 * 2, r1 * 1.11, h * 0.35),
		color = color,
		toColor = toColor,
		material = material,
		t = t0,
		toT = 1,
		fadeAt = 0.45,
		life = life,
		delay = delay,
		ease = "out",
	})
end

-- One puff of dust thrown along `dir` from `p`.
local function dustOut(
	c: Ctx,
	p: Vector3,
	dir: Vector3,
	col: Color3,
	scale: number,
	tpl: FX.Template?
)
	if not ArtKit.seen(c, p) then
		return
	end
	local d = if dir.Magnitude > 1e-3 then dir.Unit else UP
	FX.emit(ArtKit.along(p, d), tpl or DUST_OUT, { count = 1, color = col, scale = scale })
end

-- Dust thrown out low all round a circle of radius r on the ground.
local function dustRing(c: Ctx, g: Ground, r: number, count: number, scale: number?)
	if not g.hit or isWater(g) or not ArtKit.seen(c, g.pos) then
		return
	end
	local col = dustOf(g)
	local n = ArtKit.n(c, count, g.pos, 3)
	local off = math.random() * TAU
	for i = 1, n do
		local a = off + i / n * TAU
		dustOut(
			c,
			ArtKit.onCircle(g.pos, r, a) + UP * 0.5,
			Vector3.new(math.cos(a), 0.3, math.sin(a)),
			col,
			scale or 1.2
		)
	end
end

-- Pebbles of the ground's own stone hopping up off these points (sand on a drum skin), then clattering down.
local function hopAt(
	c: Ctx,
	g: Ground,
	pts: { Vector3 },
	count: number,
	speed: number,
	size: number?,
	minor: boolean?
)
	if not g.hit or isWater(g) or #pts == 0 or not ArtKit.seen(c, g.pos) then
		return
	end
	local mat, col = stone(g)
	WaterFX.rocks({
		at = pts,
		dir = UP,
		speed = speed,
		count = ArtKit.n(c, count, g.pos, 1),
		size = size or 0.4,
		spread = 0.32,
		color = col,
		material = mat,
		ignore = c.model,
		rest = 0.35,
		minor = minor,
	})
end

-- ... from random points in a disc of radius r round g.
local function hop(
	c: Ctx,
	g: Ground,
	r: number,
	count: number,
	speed: number,
	size: number?,
	minor: boolean?
)
	local pts = {}
	for i = 1, 8 do
		pts[i] = ArtKit.inDisc(g.pos, r) + UP * 0.25
	end
	hopAt(c, g, pts, count, speed, size, minor)
end

-- Rocks blasted up out of the ground along a circle (bigger than pebbles, thrown out as well as up).
local function rocksRing(c: Ctx, g: Ground, r: number, count: number, speed: number, size: number)
	if not g.hit or isWater(g) or not ArtKit.seen(c, g.pos) then
		return
	end
	local mat, col = stone(g)
	local n = ArtKit.n(c, count, g.pos, 2)
	for i = 1, n do
		local a = i / n * TAU + rnd(-0.3, 0.3)
		local out = Vector3.new(math.cos(a), 0, math.sin(a))
		WaterFX.rocks({
			at = ArtKit.onCircle(g.pos, r, a) + UP * 0.3,
			dir = (UP * 1.6 + out).Unit,
			speed = speed * rnd(0.8, 1.15),
			count = 1,
			size = size * rnd(0.8, 1.25),
			spread = 0.3,
			color = col,
			material = mat,
			ignore = c.model,
			rest = 0.9,
		})
	end
end

-- Quivering lenses hanging in the air where a sound passed (the air itself distorting), drifting up and clearing, each
-- with a faint white rim.
local function shimmer(c: Ctx, spots: { Vector3 }, life: number, size: number)
	if #spots == 0 or not ArtKit.seen(c, spots[1]) then
		return
	end
	local ball = piece("wball", "orb")
	local torus = piece("ak_torus", "ring")
	local hs: { Handle } = {}
	for _, s in spots do
		table.insert(hs, held(ball, CFrame.new(s), Vector3.one * 0.2, LENS, 1, life + 0.8, GLASS))
		table.insert(hs, held(torus, CFrame.new(s), Vector3.one * 0.2, PEARL, 1, life + 0.8))
	end
	local sizes: { number } = {}
	for i = 1, #spots do
		sizes[i] = size * rnd(0.75, 1.25)
	end
	drive(c, life, hs, function(e, list)
		local k = e / life
		local fadeIn = math.min(1, e / 0.15)
		local fadeOut = math.clamp((1 - k) / 0.35, 0, 1)
		for i, s in spots do
			local r = sizes[i] * (0.7 + 0.3 * fadeIn) * (1 + 0.08 * math.sin(e * 47 + i * 2.1))
			local q = s + UP * (e * 0.9)
			local cf = ArtKit.along(q, toCam(q, UP))
			put(
				list[i * 2 - 1],
				cf,
				Vector3.new(r * 2, r * 0.5, r * 2),
				nil,
				1 - 0.38 * fadeIn * fadeOut
			)
			put(
				list[i * 2],
				cf,
				Vector3.new(r * 2.1, 0.15, r * 2.1),
				nil,
				1 - 0.5 * fadeIn * fadeOut
			)
		end
		return true
	end)
end

-- Tuning lenses in the hands: a quivering ball of glass with a magenta heart in each, rings ticking off them faster
-- and faster until `life` (the clap's load).
local function tuning(c: Ctx, parts: { string }, life: number, size: number)
	local ball = piece("wball", "orb")
	local hs: { Handle } = {}
	for _, name in parts do
		local p = ArtKit.hand(c, name)
		table.insert(
			hs,
			held(ball, CFrame.new(p), Vector3.one * size * 0.6, LENS, 0.4, life + 0.8, GLASS)
		)
		table.insert(
			hs,
			held("ball", CFrame.new(p), Vector3.one * size * 0.2, MAGENTA, 0, life + 0.8)
		)
	end
	local nextTick = 0
	drive(c, life, hs, function(e, list)
		local k = math.clamp(e / life, 0, 1)
		local q = 1 + (0.06 + 0.1 * k) * math.sin(e * (36 + 70 * k))
		local s = size * (0.6 + 0.4 * math.min(1, e / 0.12)) * q
		for i, name in parts do
			local p = ArtKit.hand(c, name)
			put(list[i * 2 - 1], CFrame.new(p), Vector3.one * s, nil, 0.4)
			put(list[i * 2], CFrame.new(p), Vector3.one * s * (0.3 + 0.14 * k), nil, 0)
		end
		if e >= nextTick then
			nextTick = e + (0.075 - 0.045 * k) / math.max(FX.quality(), 0.5)
			for _, name in parts do
				local p = ArtKit.hand(c, name)
				front(c, {
					at = p,
					axis = toCam(p, UP),
					r0 = size * 0.4,
					r1 = size * (1.5 + 1.2 * k),
					life = 0.16,
					h = 0.18,
					noGlow = true,
					toEdge = MAGENTA,
				})
			end
		end
		return true
	end)
end

-- Rings closing in on a point (the air drawn in before a sound): `n` of them, from r0 down to r1.
local function inhale(
	c: Ctx,
	p: Vector3,
	axis: Vector3,
	r0: number,
	r1: number,
	n: number,
	life: number
)
	for k = 0, n - 1 do
		front(c, {
			at = p,
			axis = axis,
			r0 = r0 * (1 - k * 0.18),
			r1 = r1,
			life = life,
			h = 0.35,
			edge = LILAC,
			toEdge = WHITE,
			t0 = 0.3,
			noGlow = true,
			ease = "in",
			delay = k * 0.025,
		})
	end
end

-- ------------------------------------------------------------------ walls (the wave goes through them)

local wallParams = RaycastParams.new()
wallParams.FilterType = Enum.RaycastFilterType.Exclude
wallParams.RespectCanCollide = true
wallParams.IgnoreWater = true

local backParams = RaycastParams.new()
backParams.FilterType = Enum.RaycastFilterType.Include

type Wall = {
	d: number, -- how far along the line the wave meets it
	pos: Vector3,
	normal: Vector3,
	exitD: number, -- how far along the line it comes out the far side
	material: Enum.Material,
	color: Color3,
}

local function bodyOf(inst: Instance): Model?
	local m = inst:FindFirstAncestorOfClass("Model")
	if m and m:FindFirstChildOfClass("Humanoid") then
		return m
	end
	return nil
end

-- Everything solid the line passes through (bodies don't count: the wave rolls through fighters), at most three.
local function wallsAlong(c: Ctx, from: Vector3, dir: Vector3, len: number): { Wall }
	local out: { Wall } = {}
	local ignore: { Instance } = { c.model, FX.folder() }
	for _ = 1, 8 do
		if #out >= 3 then
			break
		end
		wallParams.FilterDescendantsInstances = ignore
		local hit = workspace:Raycast(from, dir * len, wallParams)
		if not hit then
			break
		end
		local inst = hit.Instance
		local body = bodyOf(inst)
		if body then
			table.insert(ignore, body)
		else
			local d = hit.Distance
			-- its far face: back along the line onto this part alone
			local beyond = math.min(len + 30, d + 30)
			backParams.FilterDescendantsInstances = { inst }
			local back =
				workspace:Raycast(from + dir * beyond, -dir * (beyond - d + 0.05), backParams)
			local exitD = if back then beyond - back.Distance else d + 1
			local color = if inst:IsA("BasePart") then inst.Color else Color3.fromRGB(120, 110, 100)
			table.insert(out, {
				d = d,
				pos = hit.Position,
				normal = hit.Normal,
				exitD = math.max(exitD, d + 0.1),
				material = hit.Material,
				color = color,
			})
			table.insert(ignore, inst)
		end
	end
	return out
end

-- ------------------------------------------------------------------ Z: Sonic Clap (cone 14, 90 degrees, hit 0.30)

-- where the closing hands will meet (just over the head top), for the squeeze before the clap
local function squeezePoint(c: Ctx): Vector3
	local head = ArtKit.part(c, "Head")
	if head then
		return head.Position + UP * 0.95
	end
	return ArtKit.hands(c) + UP * 0.3
end

type TrainOpts = { t0: number?, edge: Color3?, glow: Color3?, glass: boolean? }

-- A train of fronts marching out of `p` across a cone toward `far`, each wider as it goes (radius rf at the far end),
-- `count` of them a wavelength apart: a speaker cone seen from behind. The ground cuts the big ones into arches.
local function coneTrain(
	c: Ctx,
	p: Vector3,
	far: Vector3,
	fwd: Vector3,
	rf: number,
	count: number,
	life: number,
	o: TrainOpts?
)
	local opts: TrainOpts = o or {}
	for k = 0, count - 1 do
		front(c, {
			at = p + fwd,
			toAt = far,
			axis = fwd,
			r0 = 0.9,
			r1 = rf * (1 - k * 0.025),
			squash = 0.92,
			life = life + k * 0.012,
			delay = k * 0.035,
			edge = opts.edge or (if k % 2 == 0 then WHITE else PEARL),
			glow = opts.glow,
			noGlow = k % 3 == 2,
			t0 = opts.t0,
			glass = opts.glass == true and k == 0,
		})
	end
end

local function clap(c: Ctx)
	local spec = c.spec
	local hitAt = spec.hitAt
	local reach = if spec.range > 0 then spec.range else 14
	local half = math.rad(if spec.angle > 0 then spec.angle else 90) * 0.5
	local clapAt: Vector3? = nil
	-- the body charges; a tuning lens quivers in each hand, rings ticking off them faster and faster
	at(c, 0, function()
		ArtKit.charge(c, { color = CHARGE, seconds = hitAt, strength = 0.65 })
		tuning(c, { "LeftHand", "RightHand" }, hitAt, 1)
	end)
	-- the air squeezed between the closing hands: rings close in on where they'll meet; the ground under the feet answers
	at(c, hitAt * 0.45, function()
		local life = hitAt * 0.55 - 0.02
		every(c, life, 0.028, function(e)
			local p = squeezePoint(c)
			local k = e / life
			front(c, {
				at = p,
				axis = toCam(p, UP),
				r0 = 3.8 - 1.8 * k,
				r1 = 0.35,
				life = 0.11,
				h = 0.25,
				edge = LILAC,
				toEdge = WHITE,
				t0 = 0.4 - 0.3 * k,
				noGlow = true,
				ease = "in",
			})
		end)
		local root = ArtKit.root(c)
		if root then
			local g = ArtKit.ground(c, root.Position)
			swell(c, g, 0.6, 4.5, 0.45, 0.7)
			shock(c, g.pos, 0.5, 4.5, 0.4, { t0 = 0.3, noGlow = true })
		end
	end)
	-- THE CLAP: a white-hot pop and a sphere of pressure where the hands meet, rings bursting out of the hands facing the
	-- viewer, a train of fronts marching out across the cone, the ground in front swelling in half rings as the wave
	-- runs over it, throwing up pebbles and dust
	at(c, hitAt, function()
		local root = ArtKit.root(c)
		if not root then
			return
		end
		local fwd, right = ArtKit.basis(c)
		local p = ArtKit.hands(c) + UP * 0.3
		clapAt = p
		if not ArtKit.seen(c, p) then
			return
		end
		local g = ArtKit.ground(c, root.Position)
		local face = toCam(p, -fwd)
		flash(c, p, 3, 0.15, 18)
		lens(c, {
			at = p,
			face = face,
			r0 = 0.8,
			r1 = 5.5,
			life = 0.26,
			depth = 1,
			t0 = 0.5,
			rim = false,
		})
		for k = 0, 2 do
			front(c, {
				at = p,
				axis = face,
				r0 = 0.8,
				r1 = 5.5 + k * 2.4,
				life = 0.34 + k * 0.04,
				delay = k * 0.04,
				edge = if k == 0 then WHITE else PEARL,
				noGlow = k == 2,
			})
		end
		-- the cone: fronts keeping to the 90 degrees, cut by the ground into arches as they grow
		local dist = reach + 1.5
		local floorY = if g.hit then g.pos.Y else root.Position.Y - 3
		local far = Vector3.new(p.X, floorY + 4.2, p.Z) + fwd * dist
		local rf = math.min(dist * math.tan(half) * 0.8, 12)
		coneTrain(c, p, far, fwd, rf, ArtKit.n(c, 7, p, 5), 0.38, { glass = true })
		-- the ground: a ring races out under the caster, the ground itself swells in two half rings a wavelength apart
		shock(c, g.pos, 1, reach + 2, 0.5)
		fan(c, g, fwd, 1, reach + 2, 0.6, 1.7, g.material, g.color, nil, 0)
		fan(c, g, fwd, 0.6, reach - 1, 0.6, 1.2, g.material, g.color, nil, 0, 0.09)
		fan(c, g, fwd, 0.8, reach + 1, 0.5, 0.3, NEON, MAGENTA, DEEP, 0.82)
		ripple(c, g, 1.5, 5.5, 0.7, MAGENTA, 0.66, 0.06)
		later(0.12, function()
			for _, d in { 5.5, 10 } do
				local q = g.pos + fwd * d
				marks(c, {
					pos = q,
					normal = g.normal,
					material = g.material,
					color = g.color,
					hit = g.hit,
				}, 3.5 + d * 0.2, 3)
			end
		end)
		-- as the wave runs over the ground: pebbles hop and dust is thrown up along arcs across the cone
		local dcol = dustOf(g)
		for _, d in { 3.5, 6.5, 9.5, 12.5 } do
			later(d / 48, function()
				local pts: { Vector3 } = {}
				for j = 0, 4 do
					local a = -half + 2 * half * j / 4
					table.insert(
						pts,
						g.pos + (fwd * math.cos(a) + right * math.sin(a)) * d + UP * 0.25
					)
				end
				hopAt(c, g, pts, 5, 15 - d * 0.45, 0.45)
				if g.hit and not isWater(g) then
					for j = 2, 4, 2 do
						local q = pts[j]
						dustOut(c, q + UP * 0.4, (q - g.pos) + UP * 2, dcol, 1 + d * 0.05)
					end
				end
			end)
		end
		later(0.18, function()
			-- lenses popping in the air at the far end of the cone
			for _ = 1, 2 do
				local a = rnd(-half * 0.7, half * 0.7)
				local s = g.pos
					+ (fwd * math.cos(a) + right * math.sin(a)) * rnd(8, 12)
					+ UP * rnd(2, 3.8)
				lens(c, {
					at = s,
					face = toCam(s, -fwd),
					r0 = 0.6,
					r1 = rnd(2.8, 3.8),
					life = 0.32,
					depth = 0.4,
				})
			end
		end)
		ArtKit.punch(c, p, "heavy", TINT)
		glow(c, p, 0.5, 0.3)
		-- the hands keep ringing for a moment
		every(c, 0.6, 0.09, function(e)
			for _, name in { "LeftHand", "RightHand" } do
				local hp = ArtKit.hand(c, name)
				front(c, {
					at = hp,
					axis = toCam(hp, UP),
					r0 = 0.3,
					r1 = 1.4,
					life = 0.16,
					h = 0.15,
					t0 = 0.35 + e * 0.9,
					noGlow = true,
				})
			end
		end)
		-- the air over the cone keeps shimmering; dust hangs at its far edge
		later(0.25, function()
			local spots: { Vector3 } = {}
			for i = 1, 3 do
				local a = (i - 2) * half * 0.6
				table.insert(
					spots,
					g.pos
						+ (fwd * math.cos(a) + right * math.sin(a)) * rnd(5, 10)
						+ UP * rnd(1.8, 3.6)
				)
			end
			shimmer(c, spots, 1.3, 1.1)
			if g.hit and not isWater(g) then
				for j = 1, 3 do
					local a = (j - 2) * half * 0.7
					local q = g.pos + (fwd * math.cos(a) + right * math.sin(a)) * 11 + UP * 0.8
					dustOut(c, q, UP + fwd * 0.3, dcol, 1.1, DUST_HANG)
				end
			end
		end)
	end)
	-- echoes: the clap comes back twice, each time weaker and smaller
	for i, dt in { 0.34, 0.7 } do
		at(c, hitAt + dt, function()
			local p = clapAt
			local root = ArtKit.root(c)
			if not p or not root then
				return
			end
			local fwd = ArtKit.basis(c)
			local g = ArtKit.ground(c, root.Position)
			local floorY = if g.hit then g.pos.Y else root.Position.Y - 3
			local far = Vector3.new(p.X, floorY + 4, p.Z) + fwd * (reach + 1.5) * (0.85 - 0.15 * i)
			coneTrain(c, p, far, fwd, 12 * (0.75 - 0.2 * i), 4 - i, 0.42, {
				t0 = 0.15 + 0.2 * i,
				edge = LILAC,
				glow = DEEP,
			})
			for k = 0, 1 do
				front(c, {
					at = p,
					axis = toCam(p, -fwd),
					r0 = 0.8,
					r1 = (6 - 1.5 * i) + k * 2,
					life = 0.4,
					delay = k * 0.05,
					edge = LILAC,
					glow = DEEP,
					t0 = 0.2 + 0.2 * i,
				})
			end
			shock(c, g.pos, 1, 13 - 3 * i, 0.5, { t0 = 0.3 + 0.2 * i, noGlow = true })
			hop(c, g, 6, 5 - i, 8 - i, 0.36, true)
			shudder(c, p, 0.2 - 0.06 * i)
		end)
	end
end

-- ------------------------------------------------------------------ X: Sound Wave (line 60 x 10 at 90/s through walls)

-- where the push leaves the palms
local function pushPoint(c: Ctx, fwd: Vector3): Vector3
	return ArtKit.hands(c) + fwd * 1.2
end

-- The loading palms: rings close in on each palm and a lens swells and quivers between them.
local function palmLoad(c: Ctx, life: number)
	local fwd = ArtKit.basis(c)
	local mid = pushPoint(c, fwd)
	local hs: { Handle } = {
		held(
			piece("wball", "orb"),
			ArtKit.along(mid, fwd),
			Vector3.one * 0.4,
			LENS,
			0.45,
			life + 0.8,
			GLASS
		),
		held(
			piece("ak_torus", "ring"),
			ArtKit.along(mid, fwd),
			Vector3.one * 0.4,
			WHITE,
			0.3,
			life + 0.8
		),
	}
	local nextRing = 0
	drive(c, life, hs, function(e, list)
		local f = ArtKit.basis(c)
		local k = math.clamp(e / life, 0, 1)
		local p = pushPoint(c, f)
		local r = (0.4 + 1.9 * k) * (1 + (0.04 + 0.08 * k) * math.sin(e * (30 + 60 * k)))
		local cf = ArtKit.along(p, f)
		put(list[1], cf, Vector3.new(r * 2, r * 0.6, r * 2), nil, 0.45)
		put(list[2], cf, Vector3.new(r * 2.1, 0.25, r * 2.1), nil, 0.35 - 0.25 * k)
		if e >= nextRing then
			nextRing = e + 0.05 / math.max(FX.quality(), 0.5)
			for _, name in { "LeftHand", "RightHand" } do
				local hp = ArtKit.hand(c, name)
				front(c, {
					at = hp,
					axis = toCam(hp, UP),
					r0 = 2.6,
					r1 = 0.35,
					life = 0.14,
					h = 0.2,
					edge = LILAC,
					toEdge = WHITE,
					t0 = 0.35 - 0.25 * k,
					noGlow = true,
					ease = "in",
				})
			end
		end
		return true
	end)
end

-- The ground under the travelling front: a ripple disc spreads, ripple marks are pressed into it, dust is ploughed out
-- to both sides, pebbles hop.
local function groundUnder(c: Ctx, f: Vector3, right: Vector3, rr: number)
	local g = FX.ground(f, c.model)
	if not g.hit or f.Y - g.pos.Y > rr + 3 then
		return
	end
	ripple(c, g, 2, rr + 1, 0.6, VIOLET, 0.62)
	if isWater(g) then
		return
	end
	marks(c, g, rr * 0.8, 2.4)
	local col = dustOf(g)
	for _, sgn in { -1, 1 } do
		dustOut(c, g.pos + right * (sgn * rr * 0.75) + UP * 0.5, right * sgn + UP * 0.35, col, 1.2)
	end
	hopAt(c, g, {
		g.pos + right * rnd(-rr * 0.7, rr * 0.7) + UP * 0.25,
		g.pos + right * rnd(-rr * 0.7, rr * 0.7) + UP * 0.25,
	}, 3, 11, 0.4, true)
end

-- The wall of sound: crisp concentric rings (white, magenta, lilac) round a magenta glow and a lens of glass, rolling out
-- along the line at the move's speed, breathing out on every hit and leaving a tunnel of rings behind it; the ground
-- throws dust and pebbles as it passes.
local function travelFront(
	c: Ctx,
	s: Vector3,
	fwd: Vector3,
	right: Vector3,
	radius: number,
	sq: number,
	range: number,
	speed: number,
	times: { number },
	hitAt: number
)
	local travel = range / speed
	local thin = piece("ring_thin", "ring")
	local face = facingAxis(s, fwd)
	local cf0 = ArtKit.along(s, face)
	local hs: { Handle } = {
		held(thin, cf0, Vector3.one, WHITE, 0, travel + 0.8),
		held(thin, cf0, Vector3.one, MAGENTA, 0, travel + 0.8),
		held(thin, cf0, Vector3.one, LILAC, 0.1, travel + 0.8),
		held(piece("ak_torus", "ring"), cf0, Vector3.one, MAGENTA, 0.55, travel + 0.8),
		held(piece("wball", "orb"), cf0, Vector3.one, LENS, 0.5, travel + 0.8, GLASS),
	}
	local lastWake = -1
	local lastGround = -1
	local wakeN = 0
	drive(c, travel, hs, function(e, list)
		local d = math.min(range, speed * e)
		local f = s + fwd * d
		local grow = 1 - (1 - math.min(1, e / 0.09)) ^ 2
		local bump = envelope(times, hitAt + e, 12) * 0.2
		local rr = (1.3 + (radius - 1.3) * grow) * (1 + bump + 0.025 * math.sin(e * 80))
		local cf = ArtKit.along(f, face)
		put(
			list[1],
			cf,
			Vector3.new(rr * 2, 0.1, rr * 2 * sq),
			WHITE:Lerp(PEARL, math.min(1, e / 0.12)),
			0
		)
		put(list[2], cf, Vector3.new(rr * 1.7, 0.1, rr * 1.7 * sq), nil, 0)
		put(list[3], cf, Vector3.new(rr * 1.3, 0.1, rr * 1.3 * sq), nil, 0.1)
		put(list[4], cf, Vector3.new(rr * 1.9, 0.5, rr * 1.9 * sq), nil, 0.6)
		put(list[5], cf, Vector3.new(rr * 1.6, 1.1, rr * 1.6 * sq), nil, 0.5)
		-- the tunnel: a ring left behind every few studs, holding while it spreads and fades
		if e - lastWake >= 0.034 / math.max(FX.quality(), 0.5) then
			lastWake = e
			wakeN += 1
			front(c, {
				at = f,
				axis = fwd,
				r0 = rr * 0.95,
				r1 = rr * 1.45,
				squash = sq,
				life = 1.0,
				edge = PEARL,
				toEdge = VIOLET,
				t0 = 0.12,
				noGlow = wakeN % 2 == 1,
				fade = 0.2,
			})
		end
		if e - lastGround >= 0.07 then
			lastGround = e
			groundUnder(c, f, right, rr)
		end
		return true
	end)
end

-- The wave meets a wall: the wall rings like a bell (ripples spread over its face, rings stand on it, its face bulges
-- and grit shakes off it).
local function passIn(c: Ctx, w: Wall)
	local n = w.normal
	local p = w.pos + n * 0.1
	if not ArtKit.seen(c, p) then
		return
	end
	if ArtKit.has("ak_ripple") then
		FX.mesh("ak_ripple", {
			cf = ArtKit.along(p, n),
			size = Vector3.new(3, 0.25, 3),
			toSize = Vector3.new(20, 0.4, 20),
			color = MAGENTA,
			toColor = DEEP,
			t = 0.3,
			toT = 1,
			fadeAt = 0.3,
			life = 0.8,
			ease = "out",
			spin = 1.2,
		})
	end
	for k = 0, 2 do
		front(c, {
			at = p + n * 0.15,
			axis = n,
			r0 = 1,
			r1 = 6 + k * 3,
			life = 0.45 + k * 0.05,
			delay = k * 0.05,
		})
	end
	lens(c, { at = p, face = n, r0 = 1, r1 = 5, life = 0.32, depth = 0.4 })
	flash(c, p, 3, 0.16)
	WaterFX.rocks({
		at = p,
		dir = (n - UP * 0.4).Unit,
		speed = 9,
		count = ArtKit.n(c, 8, p, 2),
		size = 0.4,
		spread = 0.6,
		color = w.color,
		material = w.material,
		ignore = c.model,
		rest = 0.5,
	})
	shudder(c, p, 0.3)
end

-- ... and comes out of its far side whole.
local function passOut(c: Ctx, at0: Vector3, fwd: Vector3, radius: number, sq: number)
	if not ArtKit.seen(c, at0) then
		return
	end
	front(c, {
		at = at0,
		axis = fwd,
		r0 = radius * 0.5,
		r1 = radius * 1.6,
		squash = sq,
		life = 0.42,
		glass = true,
	})
	if ArtKit.has("ak_ripple") then
		FX.mesh("ak_ripple", {
			cf = ArtKit.along(at0 - fwd * 0.1, fwd),
			size = Vector3.new(3, 0.25, 3),
			toSize = Vector3.new(15, 0.4, 15),
			color = VIOLET,
			toColor = DEEP,
			t = 0.35,
			toT = 1,
			fadeAt = 0.3,
			life = 0.6,
			ease = "out",
			spin = -1.2,
		})
	end
end

local function wave(c: Ctx)
	local spec = c.spec
	local hitAt = spec.hitAt
	local range = if spec.range > 0 then spec.range else 60
	local speed = if spec.speed > 0 then spec.speed else 90
	local travel = range / speed
	local width = if spec.width > 0 then spec.width else 10
	local radius = width * 0.5 + 1.8
	local times = ArtKit.pulses(spec)
	local route: { s: Vector3?, fwd: Vector3?, sq: number } = { s = nil, fwd = nil, sq = 0.8 }
	-- the palms load at the shoulders: the body charges, rings close in on each palm, a lens swells between them; the
	-- ground ripples under the feet
	at(c, 0, function()
		ArtKit.charge(c, { color = CHARGE, seconds = hitAt, strength = 0.7 })
		palmLoad(c, hitAt)
	end)
	for _, t in { 0.08, 0.18 } do
		at(c, t, function()
			local root = ArtKit.root(c)
			if root then
				local g = ArtKit.ground(c, root.Position)
				swell(c, g, 0.5, 3.8, 0.4, 0.55)
				shock(c, g.pos, 0.5, 3.8, 0.35, { t0 = 0.35, noGlow = true })
			end
		end)
	end
	-- the drawn breath: two big rings close in on the push point
	at(c, hitAt - 0.07, function()
		local fwd = ArtKit.basis(c)
		inhale(c, pushPoint(c, fwd), fwd, 7, 1, 2, 0.07)
	end)
	-- THE PUSH: a pop and speaker rings out of the palms, then the wall of sound rolls out along the line
	at(c, hitAt, function()
		local root = ArtKit.root(c)
		if not root then
			return
		end
		local fwd, right = ArtKit.basis(c)
		local s = pushPoint(c, fwd)
		local g0 = ArtKit.ground(c, root.Position)
		local floorY = if g0.hit then g0.pos.Y else root.Position.Y - 3
		local sq = math.clamp((s.Y - floorY + 0.6) / radius, 0.62, 1)
		route.s, route.fwd, route.sq = s, fwd, sq
		flash(c, s, 3, 0.15, 20)
		for k = 0, 2 do
			front(c, {
				at = s + fwd * (k * 1.4),
				axis = fwd,
				r0 = 1,
				r1 = 5 + k * 1.8,
				squash = sq,
				life = 0.3,
				delay = k * 0.03,
				glass = k == 0,
			})
		end
		lens(
			c,
			{ at = s, face = fwd, r0 = 1, r1 = 5, life = 0.24, depth = 0.3, t0 = 0.5, rim = false }
		)
		shock(c, g0.pos, 1, 7, 0.4, { glow = 1.2 })
		ArtKit.punch(c, s, "heavy", TINT)
		glow(c, s, 0.45, travel)
		travelFront(c, s, fwd, right, radius, sq, range, speed, times, hitAt)
		-- it goes straight through walls: each one rings as the wave meets it, and the wave comes out the far side
		for _, w in wallsAlong(c, s, fwd, range) do
			later(w.d / speed, function()
				passIn(c, w)
			end)
			later(w.exitD / speed, function()
				passOut(c, s + fwd * (w.exitD + 0.2), fwd, radius, sq)
			end)
		end
	end)
	-- every hit: the front flares out with a beat
	for _, t in times do
		at(c, t, function()
			local s, fwd = route.s, route.fwd
			if not s or not fwd then
				return
			end
			local q = s + fwd * math.min(range, (t - hitAt) * speed)
			front(c, {
				at = q,
				axis = fwd,
				r0 = radius * 0.9,
				r1 = radius * 1.7,
				squash = route.sq,
				life = 0.32,
			})
			flash(c, q, 2, 0.12)
			shudder(c, q, 0.18)
		end)
	end
	-- the far end: the wall of sound breaks in a burst of rings, a geyser of rings, a pressure dome, the ground thrown up
	at(c, hitAt + travel, function()
		local s, fwd = route.s, route.fwd
		if not s or not fwd then
			return
		end
		local e = s + fwd * range
		if not ArtKit.seen(c, e) then
			return
		end
		flash(c, e, 5, 0.2, 22)
		for k = 0, 2 do
			front(c, {
				at = e,
				axis = fwd,
				r0 = radius * 0.8,
				r1 = radius * (2 + k * 0.6),
				squash = route.sq,
				life = 0.55 + k * 0.08,
				delay = k * 0.06,
				glass = k == 0,
			})
		end
		local g = FX.ground(e, c.model)
		if g.hit and e.Y - g.pos.Y < 10 then
			column(c, g.pos, 7, 30, 4, 12, 0.85, true)
			dome(c, g.pos, 2, 14, 0.65, { squash = 0.8, contours = 2, rimR = 20 })
			swell(c, g, 1.5, 17, 0.8, 1.6)
			ripple(c, g, 2, 15, 0.9, MAGENTA, 0.62)
			dustRing(c, g, 6, 10)
			hop(c, g, 7, 14, 22, 0.55)
		end
		ArtKit.punch(c, e, "skill", TINT)
	end)
	-- the echo: a faint front comes back down the line toward the caster, fading as it goes; the far end rings down
	at(c, hitAt + travel + 0.28, function()
		local s, fwd = route.s, route.fwd
		if not s or not fwd then
			return
		end
		local sq = route.sq
		local thin = piece("ring_thin", "ring")
		local e0 = s + fwd * range
		local face = facingAxis(e0, fwd)
		local hs: { Handle } = {
			held(thin, ArtKit.along(e0, face), Vector3.one, LILAC, 0.5, travel + 0.8),
			held(thin, ArtKit.along(e0, face), Vector3.one, DEEP, 0.6, travel + 0.8),
		}
		drive(c, travel, hs, function(t, list)
			local d = range - speed * t
			if d < 3 then
				return false
			end
			local k = t / travel
			local cf = ArtKit.along(s + fwd * d, face)
			local rr = radius * (0.9 - 0.25 * k)
			put(list[1], cf, Vector3.new(rr * 2, 0.1, rr * 2 * sq), nil, 0.45 + 0.5 * k)
			put(list[2], cf, Vector3.new(rr * 1.7, 0.1, rr * 1.7 * sq), nil, 0.55 + 0.43 * k)
			return true
		end)
		for i, dt in { 0.15, 0.55 } do
			later(dt, function()
				front(c, {
					at = e0,
					axis = fwd,
					r0 = radius * 0.6,
					r1 = radius * 1.5,
					squash = sq,
					life = 0.5,
					edge = LILAC,
					glow = DEEP,
					t0 = 0.3 + 0.2 * i,
				})
			end)
		end
	end)
	-- the air along the line keeps shimmering; dust hangs at the far end
	at(c, hitAt + travel + 0.1, function()
		local s, fwd = route.s, route.fwd
		if not s or not fwd then
			return
		end
		local right = fwd:Cross(UP).Unit
		local spots: { Vector3 } = {}
		for _, d in { 14, 30, 46 } do
			table.insert(
				spots,
				s + fwd * (d + rnd(-3, 3)) + right * rnd(-3, 3) + UP * rnd(-0.5, 1.5)
			)
		end
		shimmer(c, spots, 1.3, 1.8)
		local g = FX.ground(s + fwd * range, c.model)
		if g.hit and not isWater(g) then
			local col = dustOf(g)
			for _ = 1, 3 do
				dustOut(c, ArtKit.inDisc(g.pos, 6) + UP * 0.8, UP, col, 1.3, DUST_HANG)
			end
		end
	end)
end

-- ------------------------------------------------------------------ C: Echo Mine (area r10 at the aim, delay 1.2)

-- the countdown: when the mine ticks, as shares of the time between landing and the boom (ever faster)
local TICKS = { 0.07, 0.37, 0.6, 0.76, 0.87, 0.94 }

-- The mine from the cast to the boom: a ball of smooth glass with a magenta heart and two gyro rings, cupped in the right
-- hand, lobbed onto the aim (dropping a trail of rings), then hovering there and ticking: every tick it swells, its
-- heart flashes white and its rings spin faster, while a circle on the ground marks the radius it will hit.
local function mineRig(
	c: Ctx,
	skip: number,
	hitAt: number,
	land: number,
	boom: number,
	home: Vector3,
	floor: Vector3,
	ticks: { number },
	radius: number
)
	local life = boom - skip
	if life <= 0.05 then
		return
	end
	local torus = piece("ak_torus", "ring")
	local hs: { Handle } = {
		held(piece("wball", "orb"), CFrame.new(home), Vector3.one, LENS, 0.3, life + 0.8, GLASS),
		held("ball", CFrame.new(home), Vector3.one, MAGENTA, 0, life + 0.8),
		held(torus, CFrame.new(home), Vector3.one, PEARL, 0, life + 0.8),
		held(torus, CFrame.new(home), Vector3.one, MAGENTA, 0, life + 0.8),
		held(
			piece("ring_thin", "ring"),
			CFrame.new(floor),
			Vector3.new(radius * 2, 0.1, radius * 2),
			MAGENTA,
			1,
			life + 0.8
		),
		held(
			piece("ak_ripple", "ring"),
			CFrame.new(floor),
			Vector3.new(radius * 2, 0.3, radius * 2),
			DEEP,
			1,
			life + 0.8
		),
	}
	local from: Vector3? = nil
	local last = home
	local lastTrail = -1
	drive(c, life, hs, function(e, list)
		local t = e + skip
		local pos: Vector3
		local s: number
		local spin = 3
		local heart = MAGENTA
		local zone = 1
		if t < hitAt then
			pos = ArtKit.hand(c, "RightHand") + UP * 0.3
			s = 1 + 0.7 * (t / hitAt)
			spin = 4 + 6 * t / hitAt
		elseif t < land then
			local a = from or ArtKit.hand(c, "RightHand") + UP * 0.3
			from = a
			local u = (t - hitAt) / math.max(land - hitAt, 1e-3)
			pos = a:Lerp(home, u) + UP * (4 * u * (1 - u) * 3.2)
			s = 1.7 + 0.9 * u
			spin = 10
			local v = pos - last
			if e - lastTrail >= 0.024 and v.Magnitude > 0.05 then
				lastTrail = e
				front(c, {
					at = pos,
					axis = v.Unit,
					r0 = 0.6,
					r1 = 2,
					life = 0.28,
					h = 0.22,
					edge = PEARL,
					toEdge = VIOLET,
					t0 = 0.1,
					noGlow = true,
				})
			end
		else
			local done = 0
			local lastT = land
			for i, tk in ticks do
				if t >= tk then
					done = i
					lastT = tk
				end
			end
			local base = 2.6 + 0.45 * done
			local bump = if done > 0 then 0.45 * math.exp(-(t - lastT) * 14) else 0
			s = base * (1 + bump)
			pos = home + UP * (0.15 * math.sin(t * 7))
			spin = 4 + 3.4 * done
			if done > 0 then
				heart = WHITE:Lerp(MAGENTA, math.clamp((t - lastT) / 0.12, 0, 1))
			end
			local k = (t - land) / math.max(boom - land, 1e-3)
			zone = 0.6 - 0.3 * k - 0.3 * bump
		end
		last = pos
		local q = 1 + 0.05 * math.sin(t * 55)
		put(list[1], CFrame.new(pos), Vector3.one * s * q, nil, 0.3)
		put(list[2], CFrame.new(pos), Vector3.one * s * 0.45, heart, 0)
		put(
			list[3],
			CFrame.new(pos) * CFrame.Angles(t * spin, 0, 0.5),
			Vector3.new(s * 1.8, s * 0.14, s * 1.8),
			nil,
			0
		)
		put(
			list[4],
			CFrame.new(pos) * CFrame.Angles(0.9, t * spin * 1.3, t * spin * 0.7),
			Vector3.new(s * 1.55, s * 0.12, s * 1.55),
			nil,
			0
		)
		-- the circle it will hit, brighter with every tick
		local wob = 1 + 0.012 * math.sin(t * 40)
		put(
			list[5],
			CFrame.new(floor + UP * 0.1),
			Vector3.new(radius * 2 * wob, 0.1, radius * 2 * wob),
			nil,
			zone
		)
		put(
			list[6],
			CFrame.new(floor + UP * 0.05),
			Vector3.new(radius * 2, 0.3, radius * 2),
			nil,
			0.65 + zone * 0.35
		)
		return true
	end)
end

-- The boom: a huge spherical pressure dome with opaque contour rings and its rim racing out past the radius, rings
-- standing up facing the viewer, a geyser of rings climbing out of the top, the ground swelling in three rings and
-- thrown up in rocks and pebbles, ripple marks pressed into it.
local function detonate(c: Ctx, g: Ground, home: Vector3, radius: number)
	if not ArtKit.seen(c, home) then
		return
	end
	flash(c, home, 5.5, 0.18, 20)
	FX.mesh("ball", {
		cf = CFrame.new(home),
		size = Vector3.one * 2.5,
		toSize = Vector3.one * 8,
		color = MAGENTA,
		toColor = VIOLET,
		t = 0.25,
		toT = 1,
		fadeAt = 0.2,
		life = 0.2,
		ease = "expo",
	})
	-- a sphere of pressure round the orb a moment before the dome takes over
	lens(c, {
		at = home,
		face = toCam(home, UP),
		r0 = 1,
		r1 = 9,
		life = 0.28,
		depth = 1,
		t0 = 0.5,
		rim = false,
	})
	dome(
		c,
		g.pos,
		1.5,
		radius * 1.8,
		0.65,
		{ squash = 1, contours = 3, rimR = radius * 2.3, t0 = 0.5 }
	)
	for k = 0, 1 do
		front(c, {
			at = home + UP * 2.5,
			axis = toCam(home, UP),
			r0 = 1.5,
			r1 = radius * (1.3 + 0.35 * k),
			life = 0.45 + 0.05 * k,
			delay = k * 0.05,
			glass = k == 0,
		})
	end
	column(c, g.pos, 6, radius * 2.6, 2, radius, 0.8, true)
	for k = 0, 2 do
		swell(c, g, 1 + k * 0.5, radius * (2 - k * 0.35), 0.75 + k * 0.1, 1.8 - k * 0.3, k * 0.06)
	end
	ripple(c, g, 2, radius * 1.8, 0.85, MAGENTA, 0.6)
	dustRing(c, g, radius * 0.6, 12, 1.4)
	if g.hit and not isWater(g) then
		local mat, col = stone(g)
		WaterFX.rocks({
			at = g.pos + UP * 0.4,
			dir = UP,
			speed = 28,
			count = ArtKit.n(c, 16, g.pos, 4),
			size = 0.6,
			spread = 0.85,
			color = col,
			material = mat,
			ignore = c.model,
			rest = 0.8,
		})
		marks(c, g, radius, 4)
	end
	hop(c, g, radius, 12, 16, 0.42)
	ArtKit.punch(c, home, "heavy", TINT)
	glow(c, home, 0.5, 0.35)
end

local function echoMine(c: Ctx)
	local spec = c.spec
	local hitAt = spec.hitAt
	local delay = if spec.delay > 0 then spec.delay else 1.2
	local boom = ArtKit.pulses(spec)[1] or (hitAt + delay)
	local radius = if spec.radius > 0 then spec.radius else 10
	local fly = math.min(0.28, delay * 0.3)
	local land = hitAt + fly
	local ticks: { number } = {}
	for _, f in TICKS do
		table.insert(ticks, land + (boom - land) * f)
	end
	local g = FX.ground(ArtKit.center(c) + UP * 3, c.model)
	local floor = g.pos
	local home = floor + UP * 2.2
	at(c, 0, function()
		ArtKit.charge(c, { color = CHARGE, seconds = hitAt, strength = 0.6 })
	end)
	join(c, 0, boom, function(skip)
		mineRig(c, skip, hitAt, land, boom, home, floor, ticks, radius)
	end)
	-- the throw
	at(c, hitAt, function()
		local p = ArtKit.hand(c, "RightHand")
		flash(c, p, 2.4, 0.14)
		front(c, { at = p, axis = toCam(p, UP), r0 = 0.6, r1 = 3.6, life = 0.22, h = 0.3 })
		ArtKit.punch(c, p, "light")
	end)
	-- it lands: a ring snaps out over the ground, the ground swells, a puff of dust
	at(c, land, function()
		shock(c, floor, 0.6, 6, 0.35)
		swell(c, g, 0.5, 5, 0.4, 0.7)
		dustRing(c, g, 1.5, 5, 0.9)
		hop(c, g, 2.5, 5, 9, 0.38)
	end)
	-- the ticks: a ring races out over the ground to the radius, another stands round the orb, pebbles hop
	for i, t in ticks do
		at(c, t, function()
			local k = i / #ticks
			shock(
				c,
				floor,
				1.2,
				radius,
				0.32 + 0.04 * (1 - k),
				{ t0 = 0.12 - 0.1 * k, glow = 1.4 + 0.4 * k }
			)
			front(c, {
				at = home,
				axis = toCam(home, UP),
				r0 = 1.8 + k,
				r1 = 5 + 3 * k,
				life = 0.24,
				noGlow = k < 0.5,
			})
			hop(c, g, radius * 0.8, 2 + i, 6 + 4 * k, 0.38, true)
			shudder(c, home, 0.1 + 0.15 * k)
			if i == #ticks then
				ArtKit.light(home, FLOOD, 16, 1.2, 0.2)
			end
		end)
	end
	at(c, boom, function()
		detonate(c, g, home, radius)
	end)
	-- the echoes: two more domes, each weaker and smaller (boom... boom... boom)
	for i, dt in { 0.3, 0.62 } do
		at(c, boom + dt, function()
			local sc = 0.68 - 0.24 * (i - 1)
			flash(c, home, 3 - i * 0.6, 0.14)
			dome(c, floor, 1, radius * 1.8 * sc, 0.5, {
				squash = 1,
				contours = 1,
				rimR = radius * 2.2 * sc,
				t0 = 0.62 + 0.12 * i,
			})
			front(c, {
				at = home + UP * 2,
				axis = toCam(home, UP),
				r0 = 1,
				r1 = radius * 1.3 * sc,
				life = 0.4,
				edge = PEARL,
				t0 = 0.15 * i,
			})
			ripple(c, g, 2, radius * 1.4 * sc, 0.6, VIOLET, 0.65)
			hop(c, g, radius * 0.8, 7 - 2 * i, 10 - 2 * i, 0.36, true)
			shudder(c, home, 0.25 - 0.08 * i)
		end)
	end
	-- it rings down: faint rings off the centre, ever slower; lenses rise off the blast; dust hangs
	for i, dt in { 1.0, 1.5, 2.1 } do
		at(c, boom + dt, function()
			shock(c, floor, 1, 9 - i, 0.6, { t0 = 0.35 + 0.15 * i, noGlow = true })
			front(c, {
				at = home,
				axis = toCam(home, UP),
				r0 = 1,
				r1 = 5.5 - i,
				life = 0.5,
				edge = LILAC,
				glow = DEEP,
				t0 = 0.4 + 0.13 * i,
			})
		end)
	end
	at(c, boom + 0.15, function()
		local spots: { Vector3 } = {}
		for _ = 1, 3 do
			table.insert(spots, ArtKit.inDisc(floor, radius * 0.6) + UP * rnd(2, 5))
		end
		shimmer(c, spots, 1.5, 1.8)
		if g.hit and not isWater(g) then
			local col = dustOf(g)
			for _ = 1, 5 do
				dustOut(c, ArtKit.inDisc(floor, radius * 0.9) + UP * 0.8, UP, col, 1.4, DUST_HANG)
			end
		end
	end)
end

-- ------------------------------------------------------------------ V: Resonance Burst (area r20 round the caster)

-- the charge's beats, as shares of the time to the release: a drum roll building
local BEATS = { 0.1, 0.3, 0.46, 0.59, 0.7, 0.79, 0.86, 0.92, 0.96 }

-- The resonance chamber through the charge: five rings stacked round the body vibrating ever faster, four small lenses
-- with magenta hearts orbiting it, a magenta node swelling between the pressed palms, the circle it will hit glowing on
-- the ground. All pulse on the beats and snap in at the release.
local function chamber(c: Ctx, skip: number, hitAt: number, beats: { number }, radius: number)
	local life = hitAt + 0.04 - skip
	local root = ArtKit.root(c)
	if life <= 0.05 or not root then
		return
	end
	local g = ArtKit.ground(c, root.Position)
	local floorY = if g.hit then g.pos.Y else root.Position.Y - 3
	local torus = piece("ak_torus", "ring")
	local ball = piece("wball", "orb")
	local c0 = CFrame.new(root.Position)
	local hs: { Handle } = {}
	for i = 1, 5 do
		table.insert(
			hs,
			held(torus, c0, Vector3.one, if i % 2 == 1 then PEARL else MAGENTA, 0.4, life + 0.8)
		)
	end
	for _ = 1, 4 do
		table.insert(hs, held(ball, c0, Vector3.one, LENS, 0.45, life + 0.8, GLASS))
		table.insert(hs, held("ball", c0, Vector3.one, MAGENTA, 0, life + 0.8))
	end
	table.insert(hs, held("ball", c0, Vector3.one, MAGENTA, 0, life + 0.8))
	table.insert(hs, held(ball, c0, Vector3.one, LENS, 0.45, life + 0.8, GLASS))
	table.insert(hs, held(piece("ring_thin", "ring"), c0, Vector3.one, MAGENTA, 1, life + 0.8))
	drive(c, life, hs, function(e, list)
		local t = e + skip
		local r = ArtKit.root(c)
		if not r then
			return false
		end
		local k = math.clamp(t / hitAt, 0, 1)
		local gp = Vector3.new(r.Position.X, floorY, r.Position.Z)
		local env = envelope(beats, t, 10)
		local w = 10 + 40 * k
		local amp = 0.05 + 0.16 * k
		local snap = if t > hitAt - 0.06 then math.clamp((t - (hitAt - 0.06)) / 0.06, 0, 1) else 0
		for i = 1, 5 do
			local rr = 2.5 * (1 + amp * math.sin(t * w + i * 1.3) + 0.18 * env) * (1 - 0.6 * snap)
			put(
				list[i],
				CFrame.new(gp + UP * (0.4 + (i - 1) * 1.25)),
				Vector3.new(rr * 2, 0.3 + 0.2 * k, rr * 2),
				nil,
				0.45 - 0.35 * k
			)
		end
		for j = 1, 4 do
			local a = t * (1 + 4 * k) + j * TAU / 4
			local q = gp
				+ Vector3.new(math.cos(a) * 4.6, 2.6 + 0.8 * math.sin(t * 3 + j), math.sin(a) * 4.6)
			local s = (0.9 + 0.5 * k) * (1 + 0.08 * math.sin(t * 50 + j))
			put(list[4 + j * 2], CFrame.new(q), Vector3.one * s * 2, nil, 0.45)
			put(
				list[5 + j * 2],
				CFrame.new(q),
				Vector3.one * s * (0.5 + 0.4 * env),
				if env > 0.6 then WHITE else MAGENTA,
				0
			)
		end
		local hp = ArtKit.hands(c)
		local ns = 0.4 + 1.2 * k + 0.4 * env
		put(list[14], CFrame.new(hp), Vector3.one * ns, if env > 0.6 then WHITE else MAGENTA, 0)
		put(list[15], CFrame.new(hp), Vector3.one * ns * 2.1, nil, 0.45)
		put(
			list[16],
			CFrame.new(gp + UP * 0.12),
			Vector3.new(radius * 2, 0.1, radius * 2),
			nil,
			0.8 - 0.45 * k - 0.25 * env
		)
		return true
	end)
end

-- The resonator: at the release the chamber blows out into a column of seven rings stacked round the caster (4.4 out,
-- to 12.5 up), vibrating and swelling out on every pulse, then fading as it rings down. (At 7 out its near side swept
-- past the camera as fat plates in the second check.)
local function resonator(c: Ctx, skip: number, life: number, pulses: { number }, start: number)
	local root = ArtKit.root(c)
	local run0 = life - skip
	if run0 <= 0.05 or not root then
		return
	end
	local g = ArtKit.ground(c, root.Position)
	local floorY = if g.hit then g.pos.Y else root.Position.Y - 3
	local torus = piece("ak_torus", "ring")
	local c0 = CFrame.new(root.Position)
	local hs: { Handle } = {}
	for i = 1, 7 do
		table.insert(
			hs,
			held(torus, c0, Vector3.one, if i % 2 == 1 then WHITE else MAGENTA, 1, run0 + 0.8)
		)
	end
	drive(c, run0, hs, function(e, list)
		local t = e + skip
		local r = ArtKit.root(c)
		if not r then
			return false
		end
		local gp = Vector3.new(r.Position.X, floorY, r.Position.Z)
		local env = envelope(pulses, start + t, 7)
		local grow = 1 - (1 - math.min(1, t / 0.12)) ^ 3
		local fade = math.clamp((life - t) / 0.5, 0, 1)
		for i = 1, 7 do
			local hgt = 0.5 + (i - 1) * 2
			local rr = (2.5 + 1.9 * grow)
				* (1 + 0.25 * env + 0.035 * math.sin(t * 46 + i * 1.1))
				* (1 - 0.025 * i)
			put(
				list[i],
				CFrame.new(gp + UP * (hgt * (0.5 + 0.5 * grow))),
				Vector3.new(rr * 2, 0.25 + 0.2 * env, rr * 2),
				nil,
				1 - (0.85 - 0.04 * i) * fade
			)
		end
		return true
	end)
end

-- A beat of the charge: a ring closes in over the ground from past the edge to the feet, pebbles hop, the ground
-- swells inward on every other beat, dust is drawn in, the air shudders.
local function beat(c: Ctx, i: number, n: number, radius: number)
	local root = ArtKit.root(c)
	if not root then
		return
	end
	local g = ArtKit.ground(c, root.Position)
	local k = i / n
	shock(c, g.pos, radius + 3, 1.5, 0.26, {
		ease = "in",
		color = DECAL_LILAC,
		toColor = WHITE,
		t0 = 0.45 - 0.3 * k,
		glow = 1.1 + 0.4 * k,
		fade = 0.8,
		noGlow = true,
	})
	hop(c, g, radius * 0.9, 3 + math.floor(7 * k), 6 + 8 * k, 0.36, true)
	shudder(c, root.Position, 0.12 + 0.3 * k)
	if i % 2 == 1 then
		swell(c, g, radius, 1.5, 0.3, 0.3, nil, 0.3 + 0.8 * k, "in")
	end
	if i % 3 == 0 and g.hit and not isWater(g) then
		local col = dustOf(g)
		for _ = 1, 3 do
			local a = math.random() * TAU
			local p = ArtKit.onCircle(g.pos, rnd(radius * 0.6, radius * 0.9), a) + UP * 0.6
			dustOut(c, p, Vector3.new(-math.cos(a), 0.1, -math.sin(a)), col, 1.2, DUST_IN)
		end
	end
end

-- A small burst off the node in the last moments of the charge (the boom's spurts).
local function prePulse(c: Ctx)
	local hp = ArtKit.hands(c)
	if not ArtKit.seen(c, hp) then
		return
	end
	flash(c, hp, 1.8, 0.12)
	lens(
		c,
		{ at = hp, face = toCam(hp, UP), r0 = 0.5, r1 = 3.4, life = 0.22, depth = 1, rim = false }
	)
	front(c, { at = hp, axis = toCam(hp, UP), r0 = 0.5, r1 = 5, life = 0.24 })
	local root = ArtKit.root(c)
	if root then
		local g = ArtKit.ground(c, root.Position)
		shock(c, g.pos, 1, 7, 0.3, { t0 = 0.15 })
	end
end

-- A crack in the ground in a ring of radius r: a dark groove under a magenta glow that cools to violet and dark.
local function groove(c: Ctx, g: Ground, r: number, life: number)
	if not g.hit or isWater(g) or not ArtKit.seen(c, g.pos) then
		return
	end
	local thin = piece("ring_thin", "ring")
	FX.mesh(thin, {
		cf = CFrame.new(g.pos + g.normal * 0.04),
		size = Vector3.new(r * 1.9, 0.1, r * 1.9),
		toSize = Vector3.new(r * 2, 0.1, r * 2),
		color = GROOVE,
		material = PLASTIC,
		t = 0.15,
		toT = 1,
		fadeAt = 0.8,
		life = life,
		ease = "expo",
	})
	FX.mesh(thin, {
		cf = CFrame.new(g.pos + g.normal * 0.08),
		size = Vector3.new(r * 1.9, 0.1, r * 1.9),
		toSize = Vector3.new(r * 2, 0.1, r * 2),
		color = MAGENTA,
		toColor = DEEP,
		t = 0,
		toT = 1,
		fadeAt = 0.3,
		life = life * 0.8,
		ease = "expo",
	})
end

-- Slabs of the ground heaved up along a ring crack, tilted, settling and sinking back over `life`.
local function plates(c: Ctx, g: Ground, r: number, count: number, life: number)
	if not g.hit or isWater(g) or not ArtKit.seen(c, g.pos) or not ArtKit.has("ak_crust") then
		return
	end
	local n = ArtKit.n(c, count, g.pos, 3)
	for i = 1, n do
		local a = i / n * TAU + rnd(-0.25, 0.25)
		local out = Vector3.new(math.cos(a), 0, math.sin(a))
		local tangent = Vector3.new(-math.sin(a), 0, math.cos(a))
		local base = g.pos + out * (r + rnd(-0.6, 0.6))
		local tilt = math.rad(rnd(16, 32))
		local size = Vector3.new(2.4, 0.6, 1.9) * rnd(0.8, 1.3)
		local flat = CFrame.fromMatrix(base, tangent, UP)
		local up = flat * CFrame.Angles(tilt, 0, 0) + UP * 0.15
		FX.mesh("ak_crust", {
			cf = flat - UP * 0.5,
			toCF = up,
			size = size,
			color = g.color,
			material = g.material,
			t = 0,
			toT = 0,
			life = 0.12,
			ease = "back",
		})
		later(0.12 - HANDOFF, function()
			FX.mesh("ak_crust", {
				cf = up,
				toCF = up - UP * 0.45,
				size = size,
				color = g.color,
				material = g.material,
				t = 0,
				toT = 1,
				fadeAt = 0.82,
				life = life,
				ease = "in",
			})
		end)
	end
end

-- A pulse of the resonance: a colossal dome of glass pressure blowing out with contour rings and a rim racing past the
-- radius, a wave front standing across the view, rings rising off the body into a horn's bell, the ground swelling and
-- cracking in rings, pebbles and rocks jumping, dust rolling out.
local function burst(c: Ctx, i: number, n: number, radius: number, endAt: number)
	local root = ArtKit.root(c)
	if not root then
		return
	end
	local g = ArtKit.ground(c, root.Position)
	local chest = ArtKit.chest(c)
	local first, last = i == 1, i == n
	local scale = if last then 1.35 elseif first then 1.15 else 1
	if first then
		-- (no screen tint: a pink flash on top of the bloom washed the whole view out in the first check)
		ArtKit.punch(c, chest, "ultimate")
		glow(c, chest, 0.6, 0.6)
	elseif last then
		ArtKit.punch(c, chest, "heavy")
	else
		ArtKit.punch(c, chest, "skill")
	end
	flash(c, chest, if first or last then 4.5 else 3, 0.16, if first or last then 22 else nil)
	dome(c, g.pos, 2, radius * 1.3 * scale, 0.6 + 0.1 * (scale - 1), {
		squash = if last then 0.6 else 0.65,
		contours = if first or last then 3 else 2,
		rimR = radius * 1.45 * scale,
		t0 = 0.62,
	})
	front(c, {
		at = chest,
		axis = toCam(chest, UP),
		r0 = 1,
		r1 = radius * 1.05 * scale,
		life = 0.45,
	})
	-- the bell: rings rising off the body and opening upward like a horn's
	for k = 0, (if last then 4 else 3) - 1 do
		front(c, {
			at = chest + UP,
			toAt = chest + UP * (13 + 3 * scale),
			r0 = 1.4,
			r1 = 11 * scale + k,
			life = 0.62,
			delay = k * 0.06,
			edge = if k % 2 == 0 then WHITE else PEARL,
			noGlow = k % 2 == 1,
		})
	end
	-- the ground swells, glows and cracks in rings
	swell(c, g, 2, radius * 1.3 * scale, 0.8, 1.8)
	if first or last then
		swell(c, g, 1, radius * scale, 0.7, 1.2, 0.08)
	end
	ripple(c, g, 2, radius * 1.25 * scale, 0.75, MAGENTA, 0.62)
	local left = math.max(1, endAt - FX.now())
	if first then
		groove(c, g, radius * 0.2, left)
		groove(c, g, radius * 0.4, left)
	else
		groove(c, g, radius * (0.4 + 0.2 * (i - 1)), left)
		plates(c, g, radius * (0.2 + 0.2 * (i - 1)), 5 + i, left - 0.3)
	end
	if last then
		plates(c, g, radius, 12, left - 0.4)
		if g.hit and not isWater(g) and ArtKit.has("ak_crack") then
			FX.mesh("ak_crack", {
				cf = FX.onGround(g, math.random() * TAU) + g.normal * 0.07,
				size = Vector3.new(radius * 0.4, 0.12, radius * 0.4),
				toSize = Vector3.new(radius * 2.3, 0.12, radius * 2.3),
				color = HOT,
				toColor = DEEP,
				t = 0.05,
				toT = 1,
				fadeAt = 0.45,
				life = left * 0.85,
				sizeEase = "expo",
			})
			FX.mesh("ak_crack", {
				cf = FX.onGround(g, math.random() * TAU) + g.normal * 0.04,
				size = Vector3.new(radius * 2.2, 0.1, radius * 2.2),
				color = GROOVE,
				material = PLASTIC,
				t = 0.25,
				toT = 1,
				fadeAt = 0.75,
				life = left,
			})
		end
	end
	hop(c, g, radius, if last then 16 else 10, 16 + 4 * scale, 0.42)
	rocksRing(
		c,
		g,
		radius * (0.4 + 0.15 * i),
		if last then 10 else 5,
		18 + 6 * scale,
		if last then 0.85 else 0.6
	)
	local dustAt: { number } = if first or last then { 6, 14, 22 } else { 14 }
	for _, rr in dustAt do
		later(rr / 60, function()
			dustRing(c, g, rr * scale, 8, 1.3 + rr * 0.02)
		end)
	end
	shudder(c, chest, if first or last then 0.5 else 0.3)
end

-- The resonance dying away after the last pulse: a faint dome, a ring on the ground, pebbles twitching, the body still
-- humming.
local function ringDown(c: Ctx, i: number, radius: number)
	local root = ArtKit.root(c)
	if not root then
		return
	end
	local g = ArtKit.ground(c, root.Position)
	dome(c, g.pos, 2, radius * (0.75 - 0.12 * i), 0.55, {
		squash = 0.65,
		contours = 1,
		t0 = 0.75 + 0.05 * i,
		rimR = radius * (0.95 - 0.15 * i),
	})
	hop(c, g, radius * 0.8, 7 - i, 8 - i, 0.36, true)
	shudder(c, g.pos, 0.3 - 0.06 * i)
	for h = 1, 2 do
		front(c, {
			at = g.pos + UP * (1 + h * 1.6),
			r0 = 2.8,
			r1 = 3.6,
			life = 0.4,
			h = 0.3,
			edge = PEARL,
			glow = DEEP,
			t0 = 0.3 + 0.15 * i,
		})
	end
	if i == 1 and g.hit and not isWater(g) then
		local col = dustOf(g)
		for _ = 1, 6 do
			dustOut(c, ArtKit.inDisc(g.pos, radius) + UP * 0.8, UP, col, 1.5, DUST_HANG)
		end
	end
end

local function resonance(c: Ctx)
	local spec = c.spec
	local hitAt = spec.hitAt
	local radius = if spec.radius > 0 then spec.radius else 20
	local times = ArtKit.pulses(spec)
	local lastPulse = times[#times] or (hitAt + 0.6)
	local beats: { number } = {}
	for _, b in BEATS do
		table.insert(beats, b * hitAt)
	end
	-- the world dims violet and the view narrows; the body charges
	at(c, 0, function()
		ArtKit.charge(c, { color = CHARGE, seconds = hitAt, strength = 1 })
		ArtKit.dim(c, DIM, hitAt, 0.6)
	end)
	join(c, 0.02, hitAt + 0.02, function(skip)
		chamber(c, skip, hitAt, beats, radius)
	end)
	for i, b in beats do
		at(c, b, function()
			beat(c, i, #beats, radius)
		end)
	end
	for _, f in { 0.7, 0.82, 0.92 } do
		at(c, hitAt * f, function()
			prePulse(c)
		end)
	end
	-- the chamber blows out into the resonator, which swells on every pulse and rings down after the last
	join(c, hitAt, lastPulse - hitAt + 0.75, function(skip)
		resonator(c, skip, lastPulse - hitAt + 0.75, times, hitAt)
	end)
	-- the pulses (the cracks and slabs last until the aftermath ends)
	local endAt = lastPulse + 4.4
	for i, t in times do
		at(c, t, function()
			burst(c, i, #times, radius, FX.now() + (endAt - t))
		end)
	end
	-- the resonance rings down
	for i, dt in { 0.5, 1.1, 1.8, 2.6 } do
		at(c, lastPulse + dt, function()
			ringDown(c, i, radius)
		end)
	end
end

-- ------------------------------------------------------------------ F: Sonic Dash (34 studs in 0.25 s)

local function routeHit(c: Ctx, from: Vector3, dir: Vector3, len: number): number
	local ignore: { Instance } = { c.model, FX.folder() }
	for _ = 1, 5 do
		wallParams.FilterDescendantsInstances = ignore
		local hit = workspace:Raycast(from, dir * len, wallParams)
		if not hit then
			return len
		end
		local body = bodyOf(hit.Instance)
		if not body then
			return math.max(2, hit.Distance - 1.5)
		end
		table.insert(ignore, body)
	end
	return len
end

-- where the body is along the dash: its root once it is moving (in play), else where the dash puts it
local function bodyAt(c: Ctx, from: Vector3, fwd: Vector3, dist: number, k: number): Vector3
	local pred = from + fwd * dist * k
	local r = ArtKit.root(c)
	if r and k > 0.05 and (r.Position - from).Magnitude > 0.5 * dist * k then
		return r.Position
	end
	return pred
end

-- The sound barrier breaks: a boom ring standing across the path, a disc of glass, the ground swelling round the spot.
local function boom(c: Ctx, p: Vector3, fwd: Vector3, big: boolean)
	if not ArtKit.seen(c, p) then
		return
	end
	flash(c, p, if big then 3.6 else 3, 0.15, 20)
	front(c, { at = p, axis = fwd, r0 = 1, r1 = 13, life = 0.42 })
	front(c, {
		at = p - fwd * 0.6,
		axis = fwd,
		r0 = 0.8,
		r1 = 8.5,
		life = 0.36,
		delay = 0.05,
		edge = PEARL,
	})
	lens(
		c,
		{ at = p, face = fwd, r0 = 1, r1 = 7, life = 0.26, depth = 0.22, t0 = 0.55, rim = false }
	)
	if big then
		front(c, { at = p, axis = toCam(p, -fwd), r0 = 1, r1 = 11, life = 0.42 })
	end
	local g = FX.ground(p, c.model)
	if g.hit and p.Y - g.pos.Y < 8 then
		swell(c, g, 1, 12, 0.6, 1.4)
		shock(c, g.pos, 1, 13, 0.5)
		ripple(c, g, 1, 9, 0.6, MAGENTA, 0.66)
		dustRing(c, g, 2.5, 9, 1.1)
		hop(c, g, 5, 10, 14, 0.42)
		if big then
			dome(c, g.pos, 1, 8, 0.5, { squash = 0.8, contours = 2 })
		end
	end
	ArtKit.punch(c, p, "skill", TINT)
	glow(c, p, 0.4, 0.2)
end

-- The vapour cone round the body while it is supersonic: a shell of white glass, its point just ahead of the chest,
-- opening back past the feet, a white rim where it opens; it blows open and clears on arrival.
local function vapourCone(c: Ctx, from: Vector3, fwd: Vector3, dist: number, travel: number)
	local len0, rb0 = 7, 2.8
	local funnel = piece("ak_funnel", "fx_cone")
	local torus = piece("ak_torus", "ring")
	local cf0 = ArtKit.along(from, -fwd)
	local life = travel + 0.14
	local hs: { Handle } = {
		held(funnel, cf0, Vector3.one, VAPOUR, 1, life + 0.8, GLASS),
		held(torus, cf0, Vector3.one, WHITE, 1, life + 0.8),
	}
	drive(c, life, hs, function(e, list)
		local k = math.min(1, e / travel)
		local pos = bodyAt(c, from, fwd, dist, k)
		local apex = pos + UP * 0.5 + fwd * 1.4
		local grow = math.min(1, e / 0.05)
		local open = math.max(0, (e - travel) / 0.14)
		local len = len0 * (0.5 + 0.5 * grow) * (1 + 0.6 * open)
		local rb = rb0 * (0.5 + 0.5 * grow) * (1 + 1.2 * open)
		put(
			list[1],
			ArtKit.along(apex - fwd * len * 0.5, -fwd),
			Vector3.new(rb * 2, len, rb * 2),
			nil,
			0.35 + 0.6 * open
		)
		put(
			list[2],
			ArtKit.along(apex - fwd * len, -fwd),
			Vector3.new(rb * 2.05, 0.3, rb * 2.05),
			nil,
			0.3 + 0.65 * open
		)
		return true
	end)
end

local function dash(c: Ctx)
	local spec = c.spec
	local hitAt = spec.hitAt
	local studs = if spec.dashStuds > 0 then spec.dashStuds else 34
	local travel = if spec.activeFor > 0 then spec.activeFor else 0.25
	local route: { from: Vector3?, fwd: Vector3?, dist: number } =
		{ from = nil, fwd = nil, dist = studs }
	-- the body leans in and the air compresses in front of it: rings close in ahead of the chest, a lens swells there,
	-- dust is drawn in at the feet
	at(c, 0, function()
		ArtKit.charge(c, { color = CHARGE, seconds = hitAt, strength = 0.7 })
		local fwd = ArtKit.basis(c)
		local hs: { Handle } = {
			held(
				piece("wball", "orb"),
				CFrame.new(ArtKit.chest(c)),
				Vector3.one * 0.5,
				LENS,
				0.45,
				hitAt + 0.8,
				GLASS
			),
		}
		local nextRing = 0
		drive(c, hitAt, hs, function(e, list)
			local k = math.clamp(e / hitAt, 0, 1)
			local p = ArtKit.chest(c) + fwd * 2
			local r = (0.4 + 1.7 * k) * (1 + 0.07 * math.sin(e * 60))
			put(list[1], ArtKit.along(p, fwd), Vector3.new(r * 2, r * 0.5, r * 2), nil, 0.45)
			if e >= nextRing then
				nextRing = e + 0.045 / math.max(FX.quality(), 0.5)
				front(c, {
					at = p + fwd * 0.8,
					axis = fwd,
					r0 = 2.6 - k,
					r1 = 0.7,
					life = 0.12,
					h = 0.3,
					edge = LILAC,
					toEdge = WHITE,
					t0 = 0.35 - 0.25 * k,
					noGlow = true,
					ease = "in",
				})
			end
			return true
		end)
		local root = ArtKit.root(c)
		if root then
			local g = ArtKit.ground(c, root.Position)
			swell(c, g, 3.5, 0.6, 0.3, 0.3, nil, 0.7, "in")
			if g.hit and not isWater(g) then
				local col = dustOf(g)
				for j = 1, 4 do
					local a = j / 4 * TAU
					dustOut(
						c,
						ArtKit.onCircle(g.pos, 3.5, a) + UP * 0.5,
						Vector3.new(-math.cos(a), 0.1, -math.sin(a)),
						col,
						1,
						DUST_IN
					)
				end
			end
		end
	end)
	-- BOOM: the barrier breaks where it starts; the vapour cone forms round the body, Mach rings hang along the path
	-- as it passes (shock diamonds), the ground is peeled up in a V behind it
	at(c, hitAt, function()
		local root = ArtKit.root(c)
		if not root then
			return
		end
		local fwd, right = ArtKit.basis(c)
		local from = root.Position
		local dist = routeHit(c, from + UP * 0.5, fwd, studs)
		route.from, route.fwd, route.dist = from, fwd, dist
		boom(c, from + UP * 0.6 + fwd * 1.2, fwd, false)
		vapourCone(c, from, fwd, dist, travel)
		local count = math.max(1, math.floor((dist - 1) / 3.4))
		for i = 1, count do
			local d = i * 3.4
			later(travel * d / dist, function()
				local q = from + UP * 0.5 + fwd * d
				front(c, {
					at = q,
					axis = fwd,
					r0 = 1.2,
					r1 = 2.6,
					life = 0.95,
					h = 0.4,
					fade = 0.35,
					toEdge = MAGENTA,
					noGlow = true,
				})
				if ArtKit.seen(c, q) then
					FX.mesh("orb", {
						cf = ArtKit.along(q, fwd),
						size = Vector3.new(1.2, 0.4, 1.2),
						toSize = Vector3.new(2.8, 0.5, 2.8),
						color = MAGENTA,
						toColor = VIOLET,
						t = 0.2,
						toT = 1,
						fadeAt = 0.25,
						life = 0.8,
					})
				end
			end)
		end
		for d = 3, dist - 1, 4 do
			later(travel * d / dist, function()
				local g = FX.ground(from + fwd * d, c.model)
				if not g.hit or isWater(g) then
					return
				end
				local col = dustOf(g)
				for _, sgn in { -1, 1 } do
					dustOut(
						c,
						g.pos + right * (sgn * 1.2) + UP * 0.4,
						right * sgn - fwd * 0.4 + UP * 0.3,
						col,
						1
					)
				end
				hopAt(c, g, { g.pos + right * rnd(-1.5, 1.5) + UP * 0.25 }, 2, 10, 0.36, true)
				dustOut(c, from + fwd * d + UP * 0.6, UP, VAPOUR, 0.9, WISP)
			end)
		end
	end)
	-- the second boom where it stops
	at(c, hitAt + travel, function()
		local from, fwd = route.from, route.fwd
		if not from or not fwd then
			return
		end
		local to = from + fwd * route.dist
		boom(c, to + UP * 0.6, fwd, true)
		for _ = 1, 3 do
			dustOut(
				c,
				to + UP * 0.6 + Vector3.new(rnd(-2, 2), rnd(0, 1.5), rnd(-2, 2)),
				UP,
				VAPOUR,
				1.1,
				WISP
			)
		end
	end)
	-- the booms echo back, faint
	for i, dt in { 0.3, 0.6 } do
		at(c, hitAt + travel + dt, function()
			local from, fwd = route.from, route.fwd
			if not from or not fwd then
				return
			end
			local p = (if i == 1 then from else from + fwd * route.dist) + UP * 0.6
			front(c, {
				at = p,
				axis = fwd,
				r0 = 1,
				r1 = 8 - i,
				life = 0.45,
				edge = LILAC,
				glow = DEEP,
				t0 = 0.3 + 0.15 * i,
			})
			local g = FX.ground(p, c.model)
			if g.hit then
				shock(c, g.pos, 1, 9 - i, 0.45, { t0 = 0.4 + 0.15 * i, noGlow = true })
			end
		end)
	end
end

-- ------------------------------------------------------------------ M1 (Air_M1_1..4: left, right, both hands, kick)

local M1 = {
	{ parts = { "LeftHand" }, from = 1 / 30, side = -1, up = 1.6 },
	{ parts = { "RightHand" }, from = 1 / 30, side = 1, up = 1.6 },
	{ parts = { "LeftHand", "RightHand" }, from = 1.5 / 30, side = 0.45, up = 1.5 },
	{ parts = { "RightFoot" }, from = 3 / 30, side = 1, up = 0.6 },
}

-- A ringing trail on a striking limb: rings dropped along its path, each facing the way it moves, and a little lens of
-- glass riding it.
local function swingRings(c: Ctx, part: BasePart, life: number, size: number)
	local last = part.Position
	local n = 0
	every(c, life, 0.02, function(_e)
		if not part.Parent then
			return
		end
		local p = part.Position
		local v = p - last
		last = p
		if v.Magnitude < 0.05 then
			return
		end
		n += 1
		front(c, {
			at = p,
			axis = v.Unit,
			r0 = size * 0.35,
			r1 = size,
			life = 0.2,
			h = 0.2,
			noGlow = n % 2 == 1,
			fade = 0.2,
		})
	end)
	local hs: { Handle } = {
		held(piece("wball", "orb"), part.CFrame, Vector3.one * 0.6, LENS, 0.45, life + 0.8, GLASS),
	}
	drive(c, life, hs, function(e, list)
		if not part.Parent then
			return false
		end
		local s = size * 0.75 * (1 + 0.08 * math.sin(e * 60))
		put(list[1], CFrame.new(part.Position), Vector3.one * s, nil, 0.45)
		return true
	end)
end

local function m1(c: Ctx)
	local spec = c.spec
	local idx = math.clamp(spec.index, 1, #M1)
	local m = M1[idx]
	local hitAt = spec.hitAt
	local big = idx == #M1 or spec.finisher
	for _, name in m.parts do
		at(c, m.from, function()
			local p = ArtKit.part(c, name)
			if p then
				swingRings(c, p, math.max(0.08, hitAt + 0.04 - m.from), if big then 1.8 else 1.5)
			end
		end)
	end
	-- the contact, beside the head on the striking side: a white-hot pop, a train of rings facing the camera, a lens,
	-- small fronts marching on along the blow, a ring over the ground under it
	at(c, hitAt, function()
		local r = ArtKit.root(c)
		if not r then
			return
		end
		local fwd, right = ArtKit.basis(c)
		local p = r.Position + fwd * 4.2 + right * (m.side * 2.2) + UP * m.up
		if not ArtKit.seen(c, p) then
			return
		end
		local face = toCam(p, -fwd)
		flash(c, p, if big then 3.4 else 2.8, 0.14)
		local rings = if big then 5 elseif idx == 3 then 4 else 3
		for k = 0, rings - 1 do
			front(c, {
				at = p,
				axis = face,
				r0 = 0.5,
				r1 = 3.4 + k * 1.5,
				life = 0.26 + k * 0.025,
				delay = k * 0.03,
				h = 0.3,
				edge = if k == 0 then WHITE else PEARL,
				noGlow = k > 1,
			})
		end
		-- the punch carries on past the contact: three small fronts marching out of it along the blow
		local from = ArtKit.hand(c, m.parts[1])
		coneTrain(c, from, p + fwd * 3, fwd, if big then 4 else 3.2, 3, 0.24)
		local g0 = FX.ground(p, c.model)
		if g0.hit and p.Y - g0.pos.Y < 6 then
			shock(c, g0.pos, 0.8, if big then 6 else 4.5, 0.3, { t0 = 0.3, noGlow = true })
		end
		lens(c, {
			at = p,
			face = face,
			r0 = 0.4,
			r1 = if big then 3 else 2.4,
			life = 0.2,
			depth = 1,
			rim = false,
		})
		if not big then
			ArtKit.punch(c, p, "light")
			return
		end
		-- the finisher kick: the ground swells and glows under it, pebbles hop, a small dome
		local g = FX.ground(p, c.model)
		if g.hit and p.Y - g.pos.Y < 6 then
			swell(c, g, 1, 9, 0.55, 1.2)
			shock(c, g.pos, 1, 10, 0.45)
			ripple(c, g, 1, 7, 0.6, MAGENTA, 0.66)
			dome(c, g.pos, 1, 4.5, 0.4, { squash = 0.8, contours = 1 })
			dustRing(c, g, 2, 6, 1)
			hop(c, g, 3.5, 8, 12, 0.4)
		end
		ArtKit.punch(c, p, "skill", TINT)
	end)
end

-- ------------------------------------------------------------------ hits (every hit this Art lands)

type HitLook = {
	rings: number,
	r: number,
	life: number,
	lens: number,
	flash: number,
	stun: number,
	ground: number,
}

local HIT: { [string]: HitLook } = {
	light = { rings = 2, r = 2.0, life = 0.4, lens = 2.4, flash = 1.8, stun = 0, ground = 0 },
	heavy = { rings = 3, r = 2.6, life = 0.6, lens = 3.4, flash = 2.4, stun = 0.6, ground = 0 },
	finisher = { rings = 4, r = 3.0, life = 0.75, lens = 4, flash = 2.8, stun = 0.6, ground = 9 },
	ultimate = { rings = 5, r = 3.4, life = 0.95, lens = 4.8, flash = 3.2, stun = 0.8, ground = 13 },
}

type Rattle = { alive: boolean, untilT: number, stunUntil: number, kick: number }
local rattling: { [Model]: Rattle } = setmetatable({}, { __mode = "k" }) :: any

-- The body rattles inside its own sound: rings clamp round it from feet to head and shudder, riding it through the
-- knockback; while it is stunned two little rings circle the head (its ears ringing). One rattle a body: a hit on a
-- body already rattling only extends it.
local function rattle(c: Ctx, victim: Model, h: HitLook, stun: number)
	local now = FX.now()
	local cur = rattling[victim]
	if cur and cur.alive then
		cur.untilT = math.max(cur.untilT, now + h.life)
		cur.stunUntil = math.max(cur.stunUntil, now + stun)
		cur.kick = now
		return
	end
	local root = FX.rootOf(victim)
	if not root then
		return
	end
	local state: Rattle =
		{ alive = true, untilT = now + h.life, stunUntil = now + stun, kick = now }
	rattling[victim] = state
	local torus = piece("ak_torus", "ring")
	local maxLife = 3
	local hs: { Handle } = {}
	for i = 1, h.rings do
		table.insert(
			hs,
			held(
				torus,
				root.CFrame,
				Vector3.one,
				if i % 2 == 1 then WHITE else MAGENTA,
				1,
				maxLife + 0.8
			)
		)
	end
	for _ = 1, 2 do
		table.insert(hs, held(torus, root.CFrame, Vector3.one, WHITE, 1, maxLife + 0.8))
	end
	drive(c, maxLife, hs, function(_e, list)
		local t = FX.now()
		local r = FX.rootOf(victim)
		if not r or (t > state.untilT and t > state.stunUntil) then
			state.alive = false
			return false
		end
		local base = r.Position
		local clamp = 1 - math.exp(-(t - state.kick) * 22)
		local fadeR = math.clamp((state.untilT - t) / 0.2, 0, 1)
		local n = h.rings
		for i = 1, n do
			local hgt = -2.4 + (i - 1) * (4.3 / math.max(n - 1, 1))
			local rr = (h.r - (h.r - 1.25) * clamp) * (1 + 0.1 * math.sin(t * 64 + i * 1.7))
			put(
				list[i],
				CFrame.new(base + UP * hgt)
					* CFrame.Angles(0.15 * math.sin(t * 31 + i), 0, 0.15 * math.cos(t * 27 + i)),
				Vector3.new(rr * 2, 0.25, rr * 2),
				nil,
				if fadeR <= 0 then 1 else 0.1 + 0.85 * (1 - fadeR)
			)
		end
		local dazed = t < state.stunUntil
		for j = 1, 2 do
			local a = t * 5 + j * math.pi
			local q = base
				+ Vector3.new(math.cos(a), 2.85 + 0.15 * math.sin(t * 7 + j), math.sin(a))
			put(
				list[n + j],
				CFrame.new(q) * CFrame.Angles(t * 6, a, 0.5),
				Vector3.new(0.7, 0.14, 0.7),
				nil,
				if dazed then 0.05 else 1
			)
		end
		return true
	end)
end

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
		local stun = if spec and spec.stun > 0 then spec.stun else h.stun
		-- a body hit again while its rings still rattle (an ultimate's pulses, a wave's six hits) only gets a ring and a
		-- longer rattle: a full burst per hit per body stacked hundreds of parts on a crowd
		local cur = rattling[victim]
		local again = cur ~= nil and cur.alive and FX.now() - cur.kick < 0.35
		rattle(c, victim, h, if h.stun > 0 then stun else 0)
		local face = toCam(at0, UP)
		if again then
			front(c, {
				at = at0,
				axis = face,
				r0 = 0.6,
				r1 = h.lens * 1.2,
				life = 0.22,
				h = 0.25,
				noGlow = true,
			})
			return
		end
		flash(c, at0, h.flash, 0.14, if h.ground > 0 then 18 else nil)
		lens(
			c,
			{ at = at0, face = face, r0 = 0.5, r1 = h.lens, life = 0.24, depth = 1, rim = false }
		)
		for k = 0, 2 do
			front(c, {
				at = at0,
				axis = face,
				r0 = 0.6,
				r1 = h.lens * (1.1 + 0.45 * k),
				life = 0.26 + 0.03 * k,
				delay = k * 0.04,
				h = 0.28,
				noGlow = k > 0,
			})
		end
		if h.ground > 0 then
			local g = FX.ground(pos, victim)
			swell(c, g, 1, h.ground, 0.55, 1.2)
			shock(c, g.pos, 1, h.ground, 0.5)
			hop(c, g, h.ground * 0.5, 8, 12, 0.4, true)
			if tier == "ultimate" then
				dome(c, g.pos, 1, 6, 0.45, { squash = 0.8, contours = 1, t0 = 0.6 })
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
	sonic_clap = clap,
	sound_wave = wave,
	echo_mine = echoMine,
	resonance_burst = resonance,
	sonic_dash = dash,
}

local function cast(c: Ctx)
	local fn = MOVES[c.spec.id]
	if not fn then
		return
	end
	local ok, err = pcall(fn :: any, c)
	if not ok then
		warn(`[Sound] {c.spec.id}: {err}`)
	end
end

local function m1Safe(c: Ctx)
	local ok, err = pcall(m1 :: any, c)
	if not ok then
		warn(`[Sound] m1: {err}`)
	end
end

local Sound: ArtsRegistry.ArtModule = {
	cast = cast,
	m1 = m1Safe,
	hit = hit,
}

return Sound
