--!strict
-- Abyss: the crushing deep (the Arts overhaul, 2026-11-08; docs/arts/abyss.md, brief docs/ARTS_OVERHAUL.md).
-- the owner rejected the old look (PowerFX2b's abyss: Tide's water recoloured, 0.3 s blinks of it) and asked for every
-- Art to be "100X more dramatic ... these affects NEED TO GRAB ATTENTION". Abyss is the bottom of the ocean coming up:
--   * black water (WaterFX bodies in INK glass that fall and splash for real) lit only from inside by bioluminescence
--     (3D Neon veins, cut scars, eyes, fangs, photophores, specks);
--   * every move pulls in first (specks spiral in, rings collapse, pressure domes contract), holds, then surges out;
--   * things rise from below (tentacles, a leviathan, geysers) and sink back;
--   * every hit closes like a bite, from the M1's snap of glowing fangs to the leviathan's jaw down the line.
-- Draws the five moves, the M1 chain (the water clips), the Pressure Orb's flight, Deep Dive's hide, and the hits the
-- Art lands. Times follow the server (hitAt, the pulses); everything runs on effect time as the caster's.

local Players = game:GetService("Players")

local ArtKit = require(script.Parent.Parent.ArtKit)
local ArtsRegistry = require(script.Parent.Parent.ArtsRegistry)
local FX = require(script.Parent.Parent.FX)
local T = require(script.Parent.Parent.FXTemplates)
local VolumeFX = require(script.Parent.Parent.VolumeFX)
local WaterFX = require(script.Parent.Parent.WaterFX)

type Ctx = ArtKit.Ctx
type Palette = ArtKit.Palette

-- the palette (docs/arts/abyss.md): black water, light from inside it
local INK = Color3.fromRGB(3, 8, 15) -- the black water
local DEEP = Color3.fromRGB(7, 30, 54) -- dark glass
local TRENCH = Color3.fromRGB(13, 63, 107) -- pressure glass
local BIOLUME = Color3.fromRGB(41, 240, 255) -- the bioluminescence (the Art's hot colour)
local GLINT = Color3.fromRGB(230, 255, 255) -- white-hot, a frame or two
local LURE = Color3.fromRGB(123, 92, 255) -- photophore violet: rift edges, afterglow
local MURK = Color3.fromRGB(10, 22, 38) -- the ink murk after a hit
local DIM = Color3.fromRGB(58, 95, 168) -- the ultimate's deep-sea dark
local PALE = BIOLUME:Lerp(GLINT, 0.45) -- a hot core that is already the Art's colour
local SPLASH = Color3.fromRGB(16, 66, 110)
local HOOP = BIOLUME:Lerp(GLINT, 0.2) -- the hoops' light (PALE read as white wire) -- splashes (a crown in INK read as a black pot: this one still catches light)

local NEON = Enum.Material.Neon
local GLASS = Enum.Material.Glass
local UP = Vector3.yAxis
local INK_T = 0.1 -- the black water's transparency (Glass: lower reads blacker)

-- ------------------------------------------------------------------ safety and small things

-- A ticker or a deferred function that errors would break FX's frame loop for everyone: run it guarded, and once it
-- fails, never again (one warning).
local warned = false
local function report(where: string, err: any)
	if not warned then
		warned = true
		warn(`[Abyss] {where}: {err}`)
	end
end

local function guard(fn: (number) -> ()): (number) -> ()
	local dead = false
	local function failed(err: any)
		report("tick", err)
	end
	return function(e: number)
		if dead then
			return
		end
		if not xpcall(fn, failed, e) then
			dead = true
		end
	end
end

local function every(c: Ctx, life: number, step: number, fn: (number) -> ()): FX.TickHandle
	return ArtKit.every(c, life, step, guard(fn))
end

local function tickAs(c: Ctx, life: number, fn: (number) -> ()): FX.TickHandle
	return ArtKit.tickAs(c, life, guard(fn))
end

local function has(piece: string, fallback: string): string
	return if ArtKit.has(piece) then piece else fallback
end

local function unit(v: Vector3, default: Vector3): Vector3
	return if v.Magnitude > 1e-4 then v.Unit else default
end

-- The way from `at` back toward this client's camera (rings and bites stand face-on to it).
local function toCam(at: Vector3, default: Vector3): Vector3
	local cam = workspace.CurrentCamera
	if not cam then
		return default
	end
	return unit(cam.CFrame.Position - at, default)
end

local function carrier(): Part
	local p = Instance.new("Part")
	p.Name = "EB_AbyssCarrier"
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Transparency = 1
	p.Size = Vector3.one * 0.2
	p.Parent = FX.folder()
	return p
end

local function bezier(p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, u: number): Vector3
	local v = 1 - u
	return p0 * (v * v * v) + p1 * (3 * v * v * u) + p2 * (3 * v * u * u) + p3 * (u * u * u)
end

local function smooth(k: number): number
	local x = math.clamp(k, 0, 1)
	return x * x * (3 - 2 * x)
end

-- ------------------------------------------------------------------ the Art's pieces

-- One glowing 3D segment (a Neon cylinder) from p to q, w thick, cooling from `color` to `toColor`.
local function seg(
	p: Vector3,
	q: Vector3,
	w: number,
	color: Color3,
	toColor: Color3,
	t: number,
	life: number,
	delay: number,
	fadeAt: number
)
	local d = q - p
	local len = d.Magnitude
	if len < 1e-3 then
		return
	end
	FX.mesh("cylinder", {
		cf = ArtKit.alongX((p + q) / 2, d),
		size = Vector3.new(len + w * 0.6, w, w),
		color = color,
		toColor = toColor,
		material = NEON,
		t = t,
		toT = 1,
		fadeAt = fadeAt,
		life = life,
		delay = if delay > 0 then delay else nil,
	})
end

type LineOpts = {
	core: number, -- the hot core's thickness (0 for none)
	sheath: number?, -- the BIOLUME sheath round it
	halo: number?, -- a faint wide glow round every other segment
	life: number,
	fadeAt: number?,
	delay: ((i: number) -> number)?, -- draws it progressively (segment i appears then)
	hot: Color3?, -- the core at birth (PALE)
	color: Color3?, -- BIOLUME
	cool: Color3?, -- what it cools to (LURE)
	t: number?, -- the sheath's transparency
}

-- A chain of glowing segments through pts: a cut left hanging in the air, a tear in the ground, a vein.
local function glowLine(pts: { Vector3 }, o: LineOpts)
	local hot = o.hot or PALE
	local col = o.color or BIOLUME
	local cool = o.cool or LURE
	local fadeAt = o.fadeAt or 0.5
	for i = 1, #pts - 1 do
		local a, b = pts[i], pts[i + 1]
		local d = if o.delay then o.delay(i) else 0
		if o.core > 0 then
			seg(a, b, o.core, hot, col, 0, o.life, d, fadeAt)
		end
		local sh = o.sheath
		if sh then
			seg(a, b, sh, col, cool, o.t or 0.45, o.life, d, fadeAt)
		end
		local halo = o.halo
		if halo and i % 2 == 1 then
			seg(a, b, halo, col, cool, 0.84, o.life * 0.6, d, 0.2)
		end
	end
end

-- Points from a to b with sideways jitter (a tear in the earth): n steps, `jag` studs at most, the ends held.
local function jagged(a: Vector3, b: Vector3, n: number, jag: number): { Vector3 }
	local d = b - a
	local side = unit(d:Cross(UP), Vector3.xAxis)
	local pts = { a }
	for i = 1, n - 1 do
		local k = i / n
		table.insert(
			pts,
			a + d * k + side * ((math.random() - 0.5) * 2 * jag * math.sin(math.pi * k))
		)
	end
	table.insert(pts, b)
	return pts
end

type RingOpts = {
	at: Vector3,
	up: Vector3?, -- the ring's axis (default up: lying flat); standing rings face the camera (axis back at it)
	r0: number,
	r1: number,
	life: number,
	color: Color3,
	toColor: Color3?,
	h: number?, -- the band's thickness along its axis
	t0: number?,
	fadeAt: number?,
	spin: number?,
	delay: number?,
	ease: FX.Ease?,
	fat: boolean?,
}

-- A 3D ring racing out (or collapsing in: r1 < r0): the Art kit's torus, or the main kit's flat ring.
local function ring(o: RingOpts)
	local piece = if o.fat then has("ak_torus_fat", "ring") else has("ak_torus", "ring")
	local h = o.h or math.max(0.35, o.r1 * 0.05)
	FX.mesh(piece, {
		cf = ArtKit.along(o.at, o.up or UP),
		size = Vector3.new(o.r0 * 2, h, o.r0 * 2),
		toSize = Vector3.new(o.r1 * 2, h * 0.6, o.r1 * 2),
		color = o.color,
		toColor = o.toColor,
		material = NEON,
		t = o.t0 or 0.05,
		toT = 1,
		fadeAt = o.fadeAt or 0.4,
		life = o.life,
		ease = o.ease or "expo",
		spin = o.spin,
		delay = o.delay,
	})
end

-- A ring decal racing over the ground (the wide shockwaves: a mesh band that wide reads as a floor).
local function groundRing(
	g: FX.Ground,
	r0: number,
	r1: number,
	life: number,
	color: Color3,
	delay: number?
)
	FX.mesh("decal", {
		tex = "ring",
		cf = FX.onGround(g, math.random() * 6.28) * CFrame.new(0, 0.08, 0),
		size = Vector3.new(r0 * 2, 0.05, r0 * 2),
		toSize = Vector3.new(r1 * 2, 0.05, r1 * 2),
		color = color,
		glow = 1.7,
		t = 0.05,
		toT = 1,
		fadeAt = 0.35,
		life = life,
		ease = "expo",
		delay = delay,
	})
end

-- The flash at the heart of a hit: white-hot for a frame, cooling to BIOLUME inside a LURE glow, lighting the ground.
local function flare(at: Vector3, size: number, life: number?, lit: boolean?)
	local l = life or 0.32
	FX.mesh("ball", {
		cf = CFrame.new(at),
		size = Vector3.one * size * 0.25,
		toSize = Vector3.one * size,
		color = GLINT,
		toColor = BIOLUME,
		t = 0,
		toT = 1,
		fadeAt = 0.3,
		life = l,
		ease = "expo",
	})
	FX.mesh("ball", {
		cf = CFrame.new(at),
		size = Vector3.one * size * 0.5,
		toSize = Vector3.one * size * 1.8,
		color = BIOLUME,
		toColor = LURE,
		t = 0.62,
		toT = 1,
		life = l * 1.5,
		ease = "out",
	})
	if lit ~= false then
		ArtKit.light(at, BIOLUME, size * 2.2, 2.6, l * 2) -- (brighter bleached the sand white)
	end
end

-- A sphere of pressure: TRENCH glass that bends the world behind it, swelling (or crushing in: s1 < s0).
local function pressure(
	at: Vector3,
	s0: number,
	s1: number,
	life: number,
	t0: number?,
	ease: FX.Ease?
)
	FX.mesh("ball", {
		cf = CFrame.new(at),
		size = Vector3.one * s0,
		toSize = Vector3.one * s1,
		color = TRENCH,
		material = GLASS,
		t = t0 or 0.74,
		toT = 1,
		fadeAt = 0.25,
		life = life,
		ease = ease or "expo",
	})
end

-- A dome of pressure sitting on the ground at `at` (it stays on the ground as it grows or closes in).
local function dome(
	at: Vector3,
	r0: number,
	r1: number,
	life: number,
	t0: number,
	toT: number,
	ease: FX.Ease?,
	fadeAt: number?
)
	FX.mesh(has("ak_dome", "dome"), {
		cf = CFrame.new(at + UP * (r0 * 0.5)),
		toCF = CFrame.new(at + UP * (r1 * 0.5)),
		size = Vector3.new(r0 * 2, r0, r0 * 2),
		toSize = Vector3.new(r1 * 2, r1, r1 * 2),
		color = TRENCH,
		material = GLASS,
		t = t0,
		toT = toT,
		fadeAt = fadeAt or 0,
		life = life,
		ease = ease or "expo",
	})
end

-- Bioluminescent specks: tiny lights that drift and wink out (garnish).
local function specks(
	at: Vector3,
	count: number,
	spread: number,
	vel: Vector3?,
	life: number?,
	size: number?
)
	for _ = 1, count do
		local d = VolumeFX.dir()
		VolumeFX.puff({
			at = at + d * spread * math.random(),
			vel = (vel or Vector3.zero) + d * (1.5 + math.random() * 2.5),
			size = (size or 0.45) * (0.7 + 0.6 * math.random()),
			toSize = 0.08,
			life = (life or 1.2) * (0.7 + 0.6 * math.random()),
			colors = { GLINT, BIOLUME, BIOLUME, LURE },
			alpha = { 0, 0.08, 0.3, 1 },
			drag = 1.6,
			minor = true,
		})
	end
end

-- Specks drawn in to `to` from about `r` studs round it (the deep pulling in).
local function suck(to: Vector3, count: number, r: number)
	for _ = 1, count do
		local from = to + VolumeFX.dir() * r * (0.75 + 0.25 * math.random())
		local life = 0.24 + 0.08 * math.random()
		VolumeFX.puff({
			at = from,
			vel = (to - from) / life,
			size = 0.5,
			toSize = 0.12,
			life = life,
			colors = { BIOLUME, GLINT },
			alpha = { 0.55, 0.05 },
			minor = true,
		})
	end
end

-- The ink murk that hangs where the deep burst (the Art's one soft sheet).
local function murk(at: Vector3, count: number, scale: number)
	if count > 0 then
		FX.emit(CFrame.new(at), T.fireSmoke, { count = count, color = MURK, scale = scale })
	end
end

-- Black drops thrown from `at` (real drops: arcs, stretch, wet spots where they land).
local function drops(
	at: Vector3 | { Vector3 },
	dir: Vector3,
	speed: number,
	count: number,
	size: number,
	spread: number,
	ignore: Instance?
)
	if count <= 0 then
		return
	end
	WaterFX.drops({
		at = at,
		dir = dir,
		speed = speed,
		count = count,
		size = size,
		spread = spread,
		color = INK,
		ignore = ignore,
	})
end

-- A crown splash of black water.
local function splash(at: Vector3, up: Vector3, scale: number, frames: number?)
	WaterFX.crown(at, up, scale, SPLASH, 1.2, frames)
end

type HoopOpts = {
	at: Vector3,
	axis: Vector3, -- the hoop's axis (standing hoops face the camera: axis back toward it)
	r0: number,
	r1: number,
	life: number,
	w: number, -- the tube's thickness
	color: Color3?,
	toColor: Color3?,
	t0: number?,
	delay: number?,
	ease: FX.Ease?,
	n: number?, -- segments (default 16)
	fadeAt: number?,
}

-- A ring of light drawn as a real 3D tube (a hoop of glowing segments): crisp from any side, racing out from r0 to
-- r1, or collapsing in (r1 < r0, ease "in"). The hero shockwaves; the kit's flat ring is for small, many rings.
local function hoop(o: HoopOpts)
	local up = unit(o.axis, UP)
	local a = unit(up:Cross(if math.abs(up.Y) > 0.9 then Vector3.xAxis else UP), Vector3.xAxis)
	local b = up:Cross(a)
	local count = o.n or 18
	for k = 0, count - 1 do
		local th0, th1 = k / count * math.pi * 2, (k + 1) / count * math.pi * 2
		local d0 = a * math.cos(th0) + b * math.sin(th0)
		local d1 = a * math.cos(th1) + b * math.sin(th1)
		local mid = (d0 + d1) * 0.5
		local chord = d1 - d0
		local len = chord.Magnitude
		FX.mesh("cylinder", {
			cf = ArtKit.alongX(o.at + mid * o.r0, chord),
			toCF = ArtKit.alongX(o.at + mid * o.r1, chord),
			size = Vector3.new(len * o.r0 + o.w * 0.5, o.w, o.w),
			toSize = Vector3.new(len * o.r1 + o.w * 0.5, o.w * 0.7, o.w * 0.7),
			color = o.color or HOOP,
			toColor = o.toColor or LURE,
			material = NEON,
			t = o.t0 or 0.03,
			toT = 1,
			fadeAt = o.fadeAt or 0.45,
			life = o.life,
			ease = o.ease or "expo",
			delay = o.delay,
		})
	end
end

type DeepOpts = {
	path: (e: number, u: number) -> Vector3,
	width: (e: number) -> number,
	life: number,
	thin: ("far" | "near")?,
	fall: boolean?,
	update: ((e: number) -> ())?,
	ripple: number?,
	ignore: Instance?,
	full: boolean?,
	t: number?,
	plain: boolean?, -- no bioluminescent sheen (jets and small spouts: fast, and the sheen is 8 beams a body)
}

-- A body of black water (WaterFX.body: real water bent along `path` that falls and splashes when it ends), its
-- bioluminescent sheen streaming along it.
local function deep(o: DeepOpts): WaterFX.Body
	return WaterFX.body({
		path = o.path,
		width = o.width,
		life = o.life,
		color = INK,
		highlight = if o.plain then nil else BIOLUME,
		thin = o.thin,
		ripple = o.ripple or 0.45,
		t = o.t or INK_T,
		fall = o.fall,
		update = o.update,
		ignore = o.ignore,
		full = o.full,
	})
end

-- A geyser of black water thrown up out of the ground at g: `h` tall, `w` thick, falling back for real.
local function geyser(
	g: FX.Ground,
	h: number,
	w: number,
	life: number,
	ignore: Instance?,
	full: boolean?,
	plain: boolean?
)
	local base, up = g.pos, g.normal
	local rise = life * 0.4
	local seed = math.random() * 10
	deep({
		path = function(e, u)
			local k = math.clamp(e / rise, 0, 1)
			local hh = h * (1 - (1 - k) ^ 3)
			local sway = math.sin(u * 4 + e * 11 + seed) * 0.35 * u * w
			return base + up * (0.2 + u * hh) + Vector3.new(sway, 0, sway * 0.6)
		end,
		width = function(e)
			return w * (0.55 + 0.45 * math.clamp(e / 0.08, 0, 1))
		end,
		life = life,
		thin = "near", -- narrow out of the ground, its head fat
		ignore = ignore,
		full = full,
		plain = plain,
	})
end

-- Jets of black water bursting out of `at` in all directions (the pressure letting go): each shoots out `len` studs,
-- arcs over and falls for real. Dark shapes against the flash behind them.
local function jets(
	at: Vector3,
	n: number,
	len: number,
	w: number,
	life: number,
	ignore: Instance?,
	full: boolean?,
	rise: number?
)
	for _ = 1, n do
		local d = VolumeFX.dir(rise or 0.45)
		local out = unit(d, UP)
		local shoot = life * 0.45
		deep({
			path = function(e, u)
				local k = math.clamp(e / shoot, 0, 1)
				local head = len * (1 - (1 - k) ^ 2)
				local s = head * (1 - 0.75 * u)
				return at + out * s - UP * (4 * e * e * (1 - u * 0.5))
			end,
			width = function(e)
				return w * math.clamp(e / 0.05, 0.4, 1)
			end,
			life = life,
			thin = "far",
			ripple = 0.3,
			ignore = ignore,
			full = full,
			plain = true,
		})
	end
end

-- A ring of black water racing out over the ground (the sea shoved out by the blast), or drawn in (r1 < r0): an
-- open loop that rolls as it goes and falls and splashes at the end.
local function waterRing(
	g: FX.Ground,
	r0: number,
	r1: number,
	life: number,
	w: number,
	ignore: Instance?,
	full: boolean?
)
	local base = g.pos
	local spin = math.random() * 6.28
	deep({
		path = function(e, u)
			local k = 1 - (1 - math.clamp(e / life, 0, 1)) ^ 2
			local rr = r0 + (r1 - r0) * k
			local a = spin + u * math.pi * 1.8 + e * 2.5
			local lift = w * 0.45 + 0.5 * math.sin(u * math.pi * 6 + e * 9) * (1 - 0.5 * k)
			return base + Vector3.new(math.cos(a) * rr, lift, math.sin(a) * rr)
		end,
		width = function(e)
			return w * (1 - 0.35 * math.clamp(e / life, 0, 1))
		end,
		life = life,
		thin = "far",
		ripple = 0.5,
		ignore = ignore,
		full = full,
	})
end

-- Glowing cracks across the ground (the earth splitting under the pressure): the Art kit's crack, else jagged lines.
local function cracks(g: FX.Ground, r: number, life: number, count: number)
	if ArtKit.has("ak_crack") then
		FX.mesh("ak_crack", {
			cf = FX.onGround(g, math.random() * 6.28) * CFrame.new(0, 0.07, 0),
			size = Vector3.new(r * 0.5, 0.12, r * 0.5),
			toSize = Vector3.new(r * 2, 0.12, r * 2),
			color = PALE,
			toColor = LURE,
			t = 0,
			toT = 1,
			fadeAt = 0.55,
			life = life,
			sizeEase = "expo",
		})
		return
	end
	local cf = FX.onGround(g, math.random() * 6.28)
	local lift = g.normal * 0.12
	for i = 1, count do
		local a = (i / count + math.random() * 0.06) * math.pi * 2
		local dir = cf.RightVector * math.cos(a) + cf.LookVector * math.sin(a)
		local side = cf.RightVector * -math.sin(a) + cf.LookVector * math.cos(a)
		local pts = { g.pos + lift + dir * r * 0.12 }
		for s = 1, 3 do
			table.insert(
				pts,
				g.pos
					+ lift
					+ dir * r * (0.12 + 0.88 * s / 3)
					+ side * (math.random() - 0.5) * r * 0.2
			)
		end
		glowLine(pts, {
			core = math.max(0.28, r * 0.025),
			sheath = if i % 2 == 0 then math.max(0.7, r * 0.06) else nil,
			life = life,
			fadeAt = 0.5,
			delay = function(k)
				return k * 0.035
			end,
		})
	end
end

-- A dark pool in the ground: black water with a turning BIOLUME rim, light winking up out of it.
local function pool(c: Ctx, g: FX.Ground, r: number, life: number)
	if not ArtKit.seen(c, g.pos) then
		return
	end
	FX.mesh("decal", {
		tex = "wet",
		cf = FX.onGround(g, math.random() * 6.28) * CFrame.new(0, 0.05, 0),
		size = Vector3.new(r * 0.5, 0.05, r * 0.5),
		toSize = Vector3.new(r * 2.1, 0.05, r * 2.1),
		color = INK,
		t = 0.04,
		toT = 1,
		fadeAt = 0.7,
		life = life,
		ease = "expo",
	})
	ring({
		at = g.pos + g.normal * 0.12,
		up = g.normal,
		r0 = r * 0.6,
		r1 = r,
		life = life * 0.9,
		color = BIOLUME,
		toColor = LURE,
		h = 0.3,
		t0 = 0.15,
		fadeAt = 0.6,
		spin = 0.9,
		ease = "out",
	})
	local pos, normal = g.pos, g.normal
	every(c, life * 0.75, 0.1, function()
		VolumeFX.puff({
			at = ArtKit.inDisc(pos, r * 0.85) + normal * 0.2,
			vel = normal * (1.5 + math.random() * 2),
			size = 0.42,
			toSize = 0.1,
			life = 1.1,
			colors = { BIOLUME, BIOLUME, LURE },
			alpha = { 0.7, 0.05, 1 },
			drag = 0.4,
			minor = true,
		})
	end)
end

-- A bite: an upper and a lower row of glowing fangs snap shut on `at` (the Art's signature), standing face-on to
-- `face`, `size` studs across. It closes in `close` seconds, holds, and cools away.
local function bite(at: Vector3, face: Vector3, size: number, hold: number?, close: number?)
	local f = unit(face, Vector3.zAxis)
	local side = unit(UP:Cross(f), Vector3.xAxis)
	local up = f:Cross(side)
	local frame = CFrame.fromMatrix(at, side, up)
	local closeT = close or 0.07
	local holdT = hold or 0.26
	local life = closeT + holdT + 0.2
	local open = size * 0.34
	local bow = size * 0.2
	local w = math.max(0.32, size * 0.065)
	local fadeAt = (closeT + holdT) / life
	local fang = has("ak_fang", "shard")
	local rows = { carrier(), carrier() } -- upper, lower
	for i, cr in rows do
		local sgn = if i == 1 then 1 else -1
		cr.CFrame = frame * CFrame.new(0, sgn * open, 0)
		local n = 4
		for k = 0, n - 1 do
			local s0, s1 = -1 + 2 * k / n, -1 + 2 * (k + 1) / n
			local a = Vector3.new(s0 * size * 0.5, sgn * bow * (1 - s0 * s0), 0)
			local b = Vector3.new(s1 * size * 0.5, sgn * bow * (1 - s1 * s1), 0)
			local d = b - a
			local len = d.Magnitude
			for layer = 1, 2 do
				local ww = if layer == 1 then w else w * 2.5
				FX.mesh("cylinder", {
					cf = ArtKit.alongX((a + b) / 2, d),
					size = Vector3.new(len + ww * 0.5, ww, ww),
					color = if layer == 1 then GLINT else BIOLUME,
					toColor = if layer == 1 then BIOLUME else LURE,
					material = NEON,
					t = if layer == 1 then 0 else 0.45,
					toT = 1,
					fadeAt = fadeAt,
					life = life,
					follow = cr,
				})
			end
		end
		for _, s in { -0.55, 0, 0.55 } do
			local p = Vector3.new(s * size * 0.5, sgn * (bow * (1 - s * s) - size * 0.09), 0)
			FX.mesh(fang, {
				cf = CFrame.new(p)
					* (if sgn > 0 then CFrame.Angles(math.pi, 0, 0) else CFrame.identity),
				size = Vector3.new(w * 1.5, size * 0.2, w * 1.5),
				color = GLINT,
				toColor = BIOLUME,
				material = NEON,
				t = 0,
				toT = 1,
				fadeAt = fadeAt,
				life = life,
				follow = cr,
			})
		end
	end
	local upper, lower = rows[1], rows[2]
	FX.tick(
		life + 0.1,
		guard(function(e)
			local k = math.clamp(e / closeT, 0, 1)
			local lift = open * (1 - k * k) + size * 0.03
			upper.CFrame = frame * CFrame.new(0, lift, 0)
			lower.CFrame = frame * CFrame.new(0, -lift, 0)
		end)
	)
	FX.after(life + 0.15, function()
		upper:Destroy()
		lower:Destroy()
	end)
end

-- Black water wrapping round a body (the deep grabbing it): n streams spiral up round its root.
local function wrap(model: Model, n: number, life: number, width: number)
	local r = FX.rootOf(model)
	if not r then
		return
	end
	local center = r.Position
	for k = 1, n do
		local a0 = k * math.pi * 2 / n + math.random()
		deep({
			update = function()
				if r.Parent then
					center = r.Position
				end
			end,
			path = function(e, u)
				local q = math.clamp(e / life, 0, 1)
				local a = a0 + e * 9 + u * 4.2
				local rr = 1.7 + 0.5 * u
				local y = -2.6 + (1 - u) * 5.4 * math.min(1, q * 2.2) + u * 0.3
				return center + Vector3.new(math.cos(a) * rr, y, math.sin(a) * rr)
			end,
			width = function(e)
				return width * math.clamp(e / 0.06, 0.3, 1)
			end,
			life = life,
			thin = "far",
			ignore = model,
		})
	end
end

-- The crush before a burst: an INK glass sphere and a BIOLUME ring collapse onto `at`.
local function implode(at: Vector3, size: number, life: number, face: Vector3)
	FX.mesh("ball", {
		cf = CFrame.new(at),
		size = Vector3.one * size,
		toSize = Vector3.one * size * 0.18,
		color = INK,
		material = GLASS,
		t = 0.2,
		toT = 0.5,
		life = life,
		ease = "in",
	})
	ring({
		at = at,
		up = face,
		r0 = size * 0.65,
		r1 = size * 0.07,
		life = life,
		color = BIOLUME,
		toColor = GLINT,
		h = math.max(0.35, size * 0.05),
		t0 = 0.1,
		fadeAt = 0.9,
		ease = "in",
	})
end

-- A stand-in Ctx for pieces drawn outside a cast (a flight's impact, a hit): this client's own, or someone else's.
local function ctxFor(mine: boolean, at: Vector3, dir: Vector3): Ctx
	local me = Players.LocalPlayer.Character
	return {
		model = if mine and me then me else Instance.new("Model"),
		spec = {} :: any,
		dir = dir,
		point = at,
		late = 0,
		mine = mine,
		pal = T.PALETTES.abyss :: Palette,
	}
end

-- ------------------------------------------------------------------ Z: Abyssal Slash

-- Each hit's blade: which hand, which side it starts from (+1 right), the roll of its plane (degrees).
local BLADES = {
	{ hand = "RightHand", from = 1, roll = -35 },
	{ hand = "LeftHand", from = -1, roll = 35 },
}

local function slash(c: Ctx)
	local spec = c.spec
	local hitAt = spec.hitAt
	local times = ArtKit.pulses(spec)
	ArtKit.charge(c, { color = BIOLUME, seconds = hitAt, strength = 0.5 })
	-- anticipation: black water coils round each striking forearm, specks spiral into the hand, a pool spreads under
	-- the feet and a ring collapses over it (the pressure drawing in), a pressure sphere swells in the first hand
	for i, b in BLADES do
		local due = (times[i] or hitAt) - 0.02
		local from = math.max(0, due - 0.3)
		ArtKit.cue(c, from, function()
			local hand = ArtKit.part(c, b.hand)
			local elbow =
				ArtKit.part(c, if b.hand == "RightHand" then "RightLowerArm" else "LeftLowerArm")
			if not hand or not ArtKit.seen(c, hand.Position) then
				return
			end
			local life = math.max(0.1, due - from)
			local hp, ep = hand.Position, if elbow then elbow.Position else hand.Position - UP
			deep({
				update = function()
					if hand.Parent then
						hp = hand.Position
					end
					if elbow and elbow.Parent then
						ep = elbow.Position
					end
				end,
				path = function(e, u)
					local axis = unit(ep - hp, UP)
					local s1 = unit(axis:Cross(UP), Vector3.xAxis)
					local s2 = axis:Cross(s1)
					local a = u * math.pi * 4 + e * 20
					local rr = 0.75 + 0.25 * u
					return hp:Lerp(ep + axis * 0.6, u)
						+ s1 * (math.cos(a) * rr)
						+ s2 * (math.sin(a) * rr)
				end,
				width = function(e)
					return 0.8 * math.clamp(e / 0.08, 0.3, 1)
				end,
				life = life,
				thin = "far",
				fall = false,
				ignore = c.model,
				full = c.mine,
			})
			every(c, life - 0.02, 0.03, function()
				if hand.Parent then
					suck(hand.Position, 2, 3.6)
				end
			end)
		end)
	end
	ArtKit.cue(c, 0.04, function()
		local r = ArtKit.root(c)
		if not r or not ArtKit.seen(c, r.Position) then
			return
		end
		local g = ArtKit.ground(c, r.Position)
		FX.mesh("decal", {
			tex = "wet",
			cf = FX.onGround(g, math.random() * 6.28) * CFrame.new(0, 0.05, 0),
			size = Vector3.new(2, 0.05, 2),
			toSize = Vector3.new(12, 0.05, 12),
			color = INK,
			t = 0.1,
			toT = 1,
			fadeAt = 0.65,
			life = 2.4,
			ease = "expo",
		})
		ring({
			at = g.pos + g.normal * 0.15,
			up = g.normal,
			r0 = 7.5,
			r1 = 1.8,
			life = 0.26,
			color = BIOLUME,
			toColor = BIOLUME,
			h = 0.4,
			t0 = 0.2,
			fadeAt = 0.85,
			ease = "in",
		})
	end)
	ArtKit.cue(c, math.max(0, hitAt - 0.13), function()
		local hand = ArtKit.part(c, BLADES[1].hand)
		if not hand or not ArtKit.seen(c, hand.Position) then
			return
		end
		FX.mesh("ball", {
			cf = CFrame.identity,
			size = Vector3.one,
			toSize = Vector3.one * 2.4,
			color = TRENCH,
			material = GLASS,
			t = 0.35,
			toT = 0.6,
			life = 0.13,
			ease = "out",
			follow = hand,
		})
		FX.mesh("ball", {
			cf = CFrame.identity,
			size = Vector3.one * 0.6,
			toSize = Vector3.one * 1.6,
			color = BIOLUME,
			toColor = GLINT,
			t = 0.2,
			toT = 0.1,
			life = 0.13,
			ease = "out",
			follow = hand,
		})
	end)

	-- the blades: each a crescent of black water sweeping across the front, the cut drawn into the air behind it
	local cuts: { { Vector3 } } = {}
	local cross: Vector3? = nil
	for i, b in BLADES do
		local t = times[i] or hitAt
		ArtKit.cue(c, t - 0.02, function()
			local r = ArtKit.root(c)
			if not r then
				return
			end
			local fwd, right = ArtKit.basis(c)
			local chest = ArtKit.chest(c)
			if not ArtKit.seen(c, chest) then
				return
			end
			local roll = math.rad(b.roll)
			local pitch = math.rad(10)
			local rightP = right * math.cos(roll) + UP * math.sin(roll)
			local fwdP = (fwd * math.cos(pitch) + UP * math.sin(pitch)).Unit
			local center = chest + fwd * 1.2 - UP * 0.3
			local a0 = math.rad(82) * b.from
			local a1 = -math.rad(84) * b.from
			local dirSign = if a1 > a0 then 1 else -1
			local sweep = 0.13
			local life = 0.44
			local trail = math.rad(118)
			local function headAngle(e: number): number
				local k = math.clamp(e / sweep, 0, 1)
				return a0 + (a1 - a0) * (1 - (1 - k) ^ 2)
			end
			local function radius(e: number): number
				return 6 + 5 * math.clamp(e / sweep, 0, 1)
			end
			local function point(angle: number, rad: number): Vector3
				return center + fwdP * (math.cos(angle) * rad) + rightP * (math.sin(angle) * rad)
			end
			cross = center + fwdP * 7.6
			deep({
				path = function(e, u)
					local h = headAngle(e)
					local over = math.max(0, e - sweep)
					local span = trail
						* math.clamp(e / 0.05, 0.2, 1)
						* (1 - math.min(1, over / (life - sweep)) * 0.7)
					local ang = h - dirSign * span * u
					return point(ang, radius(e) * (1 - 0.12 * u)) - UP * (1.6 * over * over)
				end,
				width = function(e)
					return 2.6 * math.clamp(e / 0.04, 0.45, 1)
				end,
				life = life,
				thin = "far",
				ignore = c.model,
				full = ArtKit.seen(c, chest) and (c.mine or FX.detail(chest, false) >= 0.5),
			})
			-- the cut: drawn along the blade's edge as its head passes, hanging there glowing, then cooling
			local pts: { Vector3 } = {}
			local steps = 12
			for k = 0, steps do
				local e = sweep * k / steps
				local h = headAngle(e)
				table.insert(pts, point(h, radius(e) + 1.1))
			end
			cuts[i] = pts
			glowLine(pts, {
				core = 0.55,
				sheath = 1.4,
				halo = 2.2,
				life = 1.25,
				fadeAt = 0.55,
				delay = function(k)
					return sweep * k / steps
				end,
			})
			-- drops flung off its head, specks shed along it
			FX.after(sweep * 0.5, function()
				local h = headAngle(sweep * 0.5)
				local p = point(h, radius(sweep * 0.5))
				local tangent = (point(h + dirSign * 0.1, radius(sweep * 0.5)) - p).Unit
				drops(
					p,
					tangent + (p - center).Unit * 0.6,
					26,
					ArtKit.n(c, 9, p, 3),
					0.6,
					0.45,
					c.model
				)
			end)
			FX.after(sweep, function()
				local p = point(a1, radius(sweep))
				drops(p, (p - center).Unit + UP * 0.3, 22, ArtKit.n(c, 7, p, 2), 0.55, 0.5, c.model)
			end)
			every(c, sweep, 0.015, function(e)
				specks(point(headAngle(e), radius(e) + 0.6), 2, 0.6, nil, 0.7)
			end)
			-- the cut flies on: a crescent of black water edged in light races out to the move's reach and bursts, off
			-- toward the side its blade swept to (straight ahead it flew behind the body, unseen from behind)
			if ArtKit.has("ak_blade") then
				local phi = a1 * 0.45
				local dirW = fwdP * math.cos(phi) + rightP * math.sin(phi)
				-- it stands face-on to the camera behind (laid flat along its flight it read as a blue slab): its
				-- face back along the flight, its arc bulging up and tipped the way the blade's plane rolls
				local face = unit(-dirW, -fwd)
				local up0 = unit(UP - face * UP:Dot(face), UP)
				local bulge = up0 * math.cos(roll) + face:Cross(up0) * math.sin(roll)
				local zAxis = -bulge
				local frame = CFrame.fromMatrix(Vector3.zero, face:Cross(zAxis), face)
				local reach = math.max(spec.range, 10)
				local from = center + dirW * 6
				local to = center + dirW * (reach + 1.5)
				local fly = 0.26
				FX.mesh("ak_blade", {
					cf = frame + from,
					toCF = frame + to,
					size = Vector3.new(13, 1.3, 6.5),
					toSize = Vector3.new(18, 1.1, 9),
					color = INK,
					material = GLASS,
					t = 0.05,
					toT = 1,
					fadeAt = 0.7,
					life = fly,
					ease = "out",
					delay = sweep * 0.7,
				})
				FX.mesh(has("ak_slash", "ak_blade"), {
					cf = frame + from - dirW * 0.4,
					toCF = frame + to - dirW * 0.4,
					size = Vector3.new(14, 0.7, 7.2),
					toSize = Vector3.new(19.5, 0.5, 9.8),
					color = PALE,
					toColor = LURE,
					t = 0.15,
					toT = 1,
					fadeAt = 0.55,
					life = fly,
					ease = "out",
					delay = sweep * 0.7,
				})
				FX.after(sweep * 0.7 + fly * 0.85, function()
					local g = ArtKit.ground(c, to)
					splash(g.pos, g.normal, 3.6)
					drops(to, dirW + UP * 0.5, 22, ArtKit.n(c, 10, to, 3), 0.6, 0.7, c.model)
					hoop({
						at = to,
						axis = toCam(to, -fwd),
						r0 = 1,
						r1 = 7,
						life = 0.34,
						w = 0.45,
						n = 14,
					})
				end)
			end
			ArtKit.punch(c, center + fwdP * 7, "skill", BIOLUME)
		end)
	end

	-- impact: the X's crossing bursts with pressure
	local last = times[#times] or hitAt
	ArtKit.cue(c, last + 0.03, function()
		local p = cross
		if not p or not ArtKit.seen(c, p) then
			return
		end
		local fwd = ArtKit.basis(c)
		local face = -fwd
		flare(p, 7.5, 0.38)
		pressure(p, 1, 11, 0.42)
		bite(p, toCam(p, face), 9, 0.34)
		hoop({ at = p, axis = face, r0 = 1.5, r1 = 11, life = 0.45, w = 0.6 })
		hoop({
			at = p,
			axis = face,
			r0 = 1,
			r1 = 7,
			life = 0.42,
			w = 0.4,
			color = LURE,
			toColor = INK,
			delay = 0.06,
		})
		drops(p, fwd + UP * 0.4, 30, ArtKit.n(c, 24, p, 8), 0.65, 0.85, c.model)
		specks(p, ArtKit.n(c, 14, p, 4), 2.5, nil, 1.1, 0.5)
		local g = ArtKit.ground(c, p)
		splash(g.pos, g.normal, 4.6)
		ArtKit.punch(c, p, "heavy", BIOLUME)
	end)

	-- aftermath: the X hangs and bleeds black water as it cools; specks glow on the ground; the ink murk hangs
	ArtKit.cue(c, last + 0.12, function()
		local p = cross
		if not p or not ArtKit.seen(c, p) then
			return
		end
		every(c, 0.95, 0.06, function()
			local list = cuts[math.random(1, 2)]
			if list and #list > 1 then
				local q = list[math.random(1, #list)]
				drops(q, -UP, 3, 2, 0.4, 0.25, c.model)
			end
		end)
		local g = ArtKit.ground(c, p)
		murk(p - UP * 1.5, ArtKit.n(c, 4, p, 1), 1.7)
		ring({
			at = g.pos + g.normal * 0.15,
			up = g.normal,
			r0 = 2,
			r1 = 9,
			life = 1.4,
			color = BIOLUME,
			toColor = LURE,
			h = 0.3,
			t0 = 0.45,
			fadeAt = 0.3,
			ease = "out",
		})
		for _, list in cuts do
			for k = 1, #list, 2 do
				local gq = ArtKit.ground(c, list[k])
				if (gq.pos - list[k]).Magnitude < 12 then
					VolumeFX.puff({
						at = gq.pos + gq.normal * 0.25,
						size = 0.5,
						toSize = 0.2,
						life = 2.0 + math.random() * 0.6,
						colors = { BIOLUME, BIOLUME, LURE },
						alpha = { 0.1, 0.25, 0.55, 1 },
						minor = true,
					})
				end
			end
		end
	end)
end

-- ------------------------------------------------------------------ X: Pressure Orb (the cast; the flight is below)

local function orbCast(c: Ctx)
	local spec = c.spec
	local hitAt = spec.hitAt
	ArtKit.charge(c, { color = BIOLUME, seconds = hitAt, strength = 0.55 })
	-- three black streams spiral in from round the caster and pour into the hand; the orb grows there
	ArtKit.cue(c, 0, function()
		local hand = ArtKit.part(c, "RightHand")
		local r = ArtKit.root(c)
		if not hand or not r or not ArtKit.seen(c, r.Position) then
			return
		end
		local life = math.max(0.1, hitAt - 0.02)
		local hp = hand.Position
		local g = ArtKit.ground(c, r.Position)
		for k = 1, 3 do
			local a = k * math.pi * 2 / 3 + 0.4
			local start = g.pos + Vector3.new(math.cos(a) * 7, 0.2, math.sin(a) * 7)
			deep({
				update = function()
					if hand.Parent then
						hp = hand.Position
					end
				end,
				path = function(e, u)
					local q = math.clamp(e / life, 0, 1)
					local head = math.min(1, q * 1.25)
					local s = math.clamp(head - u * 0.5, 0, 1)
					local base = start:Lerp(hp, s)
					local spin = a + s * 5 + e * 6
					local rr = (1 - s) * 2.4
					return base
						+ Vector3.new(
							math.cos(spin) * rr,
							math.sin(s * math.pi) * 2.5,
							math.sin(spin) * rr
						)
				end,
				width = function(e)
					return 1.15 * math.clamp(e / 0.06, 0.3, 1)
				end,
				life = life,
				thin = "far",
				fall = false,
				ignore = c.model,
				full = c.mine,
			})
		end
		local grow = math.max(0.1, hitAt - 0.02)
		FX.mesh("ball", {
			cf = CFrame.identity,
			size = Vector3.one * 0.5,
			toSize = Vector3.one * 3.4,
			color = DEEP,
			material = GLASS,
			t = 0.08,
			toT = 0.08,
			life = grow,
			ease = "out",
			follow = hand,
		})
		FX.mesh("ball", {
			cf = CFrame.identity,
			size = Vector3.one * 0.2,
			toSize = Vector3.one * 1.45,
			color = BIOLUME,
			t = 0.05,
			toT = 0.05,
			life = grow,
			ease = "out",
			follow = hand,
		})
		FX.mesh("ball", {
			cf = CFrame.identity,
			size = Vector3.one * 0.1,
			toSize = Vector3.one * 0.7,
			color = GLINT,
			t = 0,
			toT = 0,
			life = grow,
			ease = "out",
			follow = hand,
		})
		for k = 0, 1 do
			FX.mesh(has("ak_torus", "ring"), {
				cf = if k == 0 then CFrame.Angles(0.7, 0, 0) else CFrame.Angles(-0.6, 0, 1.2),
				size = Vector3.new(0.6, 0.25, 0.6),
				toSize = Vector3.new(4.4, 0.25, 4.4),
				color = if k == 0 then BIOLUME else PALE,
				t = 0.1,
				toT = 0.1,
				life = grow,
				ease = "out",
				spin = if k == 0 then 11 else -8,
				follow = hand,
			})
		end
		every(c, grow - 0.02, 0.03, function()
			if hand.Parent then
				suck(hand.Position, 2, 4.2)
			end
		end)
		FX.mesh("decal", {
			tex = "wet",
			cf = FX.onGround(g, math.random() * 6.28) * CFrame.new(0, 0.05, 0),
			size = Vector3.new(2, 0.05, 2),
			toSize = Vector3.new(10, 0.05, 10),
			color = INK,
			t = 0.12,
			toT = 1,
			fadeAt = 0.6,
			life = 1.8,
			ease = "expo",
		})
	end)
	-- the pressure building: rings collapse onto the orb three times
	for k = 1, 3 do
		ArtKit.cue(c, hitAt * k / 3.75, function()
			local hand = ArtKit.part(c, "RightHand")
			if not hand or not ArtKit.seen(c, hand.Position) then
				return
			end
			hoop({
				at = hand.Position,
				axis = toCam(hand.Position, -ArtKit.basis(c)),
				r0 = 5.2,
				r1 = 0.5,
				life = 0.1,
				w = 0.32,
				color = BIOLUME,
				toColor = GLINT,
				fadeAt = 0.9,
				ease = "in",
				n = 12,
			})
		end)
	end
	-- release: the recoil at the palm as the orb leaves (the flight is Abyss.flight)
	ArtKit.cue(c, hitAt, function()
		local hand = ArtKit.part(c, "RightHand")
		local fwd = ArtKit.basis(c)
		local at = if hand then hand.Position else ArtKit.chest(c) + fwd * 1.5
		if not ArtKit.seen(c, at) then
			return
		end
		flare(at + fwd * 0.8, 4.2, 0.26, false)
		hoop({ at = at + fwd * 1.2, axis = -fwd, r0 = 1, r1 = 7.5, life = 0.36, w = 0.45 })
		drops(at + fwd, fwd, 30, ArtKit.n(c, 10, at, 3), 0.55, 0.45, c.model)
		ArtKit.punch(c, at, "skill", BIOLUME)
	end)
end

-- The Pressure Orb's flight on its carrier `p` (CombatFX moves it; its LookVector is the flight) and its impact:
-- it implodes, then detonates.
local function orbFlight(
	d: number,
	p: BasePart,
	mine: boolean,
	others: boolean
): ((Vector3, boolean?, number?) -> (), () -> ())
	local alive = true
	local s = math.clamp(d * 0.42, 3.6, 4.6)
	local function visible(): boolean
		return FX.detail(p.Position, mine) > 0
	end
	local handles: { FX.Handle } = {}
	local bodies: { WaterFX.Body } = {}
	if visible() then
		table.insert(
			handles,
			FX.mesh("ball", {
				cf = CFrame.identity,
				size = Vector3.one * s,
				color = DEEP,
				material = GLASS,
				t = 0.06,
				toT = 0.06,
				life = 30,
				follow = p,
			})
		)
		table.insert(
			handles,
			FX.mesh("ball", {
				cf = CFrame.identity,
				size = Vector3.one * s * 0.46,
				color = BIOLUME,
				t = 0.05,
				toT = 0.05,
				life = 30,
				follow = p,
			})
		)
		table.insert(
			handles,
			FX.mesh("ball", {
				cf = CFrame.identity,
				size = Vector3.one * s * 0.22,
				color = GLINT,
				t = 0,
				toT = 0,
				life = 30,
				follow = p,
			})
		)
		-- gyro rings spinning round it on crossed axes
		for k = 0, 1 do
			table.insert(
				handles,
				FX.mesh(has("ak_torus", "ring"), {
					cf = if k == 0
						then CFrame.Angles(math.pi / 2, 0, 0)
						else CFrame.Angles(0.5, 0, 1.1),
					size = Vector3.new(s * (1.7 + 0.4 * k), 0.4, s * (1.7 + 0.4 * k)),
					color = if k == 0 then BIOLUME else PALE,
					t = 0.1 + 0.1 * k,
					toT = 0.1 + 0.1 * k,
					life = 30,
					spin = if k == 0 then 9 else -7,
					follow = p,
				})
			)
		end
		-- two black streams coiling round its path behind it (grown in, so they never smear over the thrower)
		for k = 0, 1 do
			table.insert(
				bodies,
				deep({
					path = function(e, u)
						local cf = p.CFrame
						local a = e * 13 + k * math.pi + u * 2.6
						local grow = math.clamp((e - 0.03) / 0.15, 0, 1)
						local rad = s * 0.62 * (1 + 0.3 * u)
						return cf:PointToWorldSpace(
							Vector3.new(
								math.cos(a) * rad,
								math.sin(a) * rad,
								s * 0.3 + u * 7.5 * grow
							)
						)
					end,
					width = function()
						return 1.3
					end,
					life = 30,
					thin = "far",
					full = mine,
				})
			)
		end
	end
	local nextRing, nextPulse, nextSpeck = 0.08, 0, 0
	local ticker = FX.tick(
		30,
		guard(function(e)
			if not alive or not visible() then
				return
			end
			local prev = FX.others
			FX.others = others
			local look = p.CFrame.LookVector
			if e >= nextPulse then
				nextPulse = e + 0.09
				FX.mesh("ball", {
					cf = CFrame.identity,
					size = Vector3.one * s * 1.1,
					toSize = Vector3.one * s * 1.95,
					color = TRENCH,
					material = GLASS,
					t = 0.7,
					toT = 1,
					life = 0.2,
					ease = "out",
					follow = p,
				})
			end
			if e >= nextRing then
				nextRing = e + 0.07 / math.max(FX.quality(), 0.5)
				if ArtKit.has("ak_torus") then
					-- (the Art kit's torus: one part a ring, a real 3D band)
					ring({
						at = p.Position,
						up = -look,
						r0 = s * 0.7,
						r1 = s * 1.75,
						life = 0.3,
						color = BIOLUME,
						toColor = LURE,
						h = 0.4,
						t0 = 0.1,
						ease = "out",
					})
				else
					hoop({
						at = p.Position,
						axis = -look,
						r0 = s * 0.7,
						r1 = s * 1.75,
						life = 0.3,
						w = 0.32,
						color = BIOLUME,
						toColor = LURE,
						t0 = 0.15,
						ease = "out",
						n = 10,
					})
				end
			end
			if e >= nextSpeck then
				nextSpeck = e + 0.04 / math.max(FX.quality(), 0.35)
				specks(p.Position, 1, s * 0.6, -look * 4, 0.6)
			end
			FX.others = prev
		end)
	)
	local function stop()
		if not alive then
			return
		end
		alive = false
		ticker.stop()
		for _, h in handles do
			FX.release(h)
		end
		for _, b in bodies do
			b.stop(true)
		end
	end
	local function land(at: Vector3, detail: number)
		local look = unit(ArtKit.flat(p.CFrame.LookVector), -Vector3.zAxis)
		local c = ctxFor(mine, at, look)
		local face = toCam(at, -look)
		-- the implosion: everything is crushed in for a tenth of a second
		implode(at, 8, 0.1, face)
		suck(at, FX.count(12, detail, 4), 6)
		-- then it detonates
		FX.after(0.1, function()
			local g = FX.ground(at + UP * 2, nil)
			local full = mine or detail >= 0.5
			flare(at, 10.5, 0.42)
			pressure(at, 2, 14, 0.45)
			hoop({ at = at, axis = face, r0 = 2, r1 = 16, life = 0.55, w = 0.85 })
			hoop({
				at = at,
				axis = face,
				r0 = 1.5,
				r1 = 8.5,
				life = 0.45,
				w = 0.45,
				color = LURE,
				toColor = INK,
				delay = 0.07,
			})
			groundRing(g, 1, 19, 0.65, BIOLUME)
			groundRing(g, 1, 12, 0.75, LURE, 0.07)
			geyser(g, 16, 4, 1, nil, full)
			waterRing(g, 2, 16, 0.6, 1.9, nil, full)
			jets(at, if full then 7 else 3, 12, 1.9, 0.7, nil, full)
			drops(at + UP, UP + look * 0.3, 34, FX.count(30, detail, 8), 0.7, 0.9)
			splash(g.pos, g.normal, 6.2)
			cracks(g, 7.5, 2.6, 6)
			specks(at, FX.count(16, detail, 4), 3, nil, 1.3, 0.5)
			ArtKit.punch(c, at, "heavy", BIOLUME)
			-- aftermath: a dark pool with a turning rim and light rising out of it, an echo ring, the ink murk
			pool(c, g, 7, 2.6)
			ring({
				at = g.pos + g.normal * 0.2,
				up = g.normal,
				r0 = 2,
				r1 = 10.5,
				life = 0.9,
				color = BIOLUME,
				toColor = LURE,
				h = 0.35,
				t0 = 0.5,
				delay = 0.5,
				ease = "out",
			})
			murk(g.pos + g.normal * 2, FX.count(5, detail, 1), 2)
		end)
	end
	-- the impact runs as the shot's owner's (PowerFX calls it from the network's ended event: guarded, never throws)
	local function impact(at: Vector3, _onFighter: boolean?, _hold: number?)
		stop()
		local detail = FX.detail(at, mine)
		if detail <= 0 then
			return
		end
		local prev = FX.others
		FX.others = others
		xpcall(land, function(err)
			report("impact", err)
		end, at, detail)
		FX.others = prev
	end
	return impact, stop
end

-- ------------------------------------------------------------------ C: Undertow Lock

type Key = { t: number, p: Vector3, ease: string? }

-- Where a keyed path is at e (smoothstep between keys; "in" accelerates into the key: a slam).
local function sampleKeys(keys: { Key }, e: number): Vector3
	if e <= keys[1].t then
		return keys[1].p
	end
	for i = 1, #keys - 1 do
		local a, b = keys[i], keys[i + 1]
		if e <= b.t then
			local k = math.clamp((e - a.t) / math.max(b.t - a.t, 1e-3), 0, 1)
			if b.ease == "in" then
				k = k * k * k
			elseif b.ease == "out" then
				k = 1 - (1 - k) ^ 3
			else
				k = smooth(k)
			end
			return a.p:Lerp(b.p, k)
		end
	end
	return keys[#keys].p
end

-- A tentacle of black water bursting up out of the ground at `foot`: it rises tall, sways, curls over and slams its
-- tip into `center` at each time in `slams` (seconds after it bursts), then lies there until it falls. A
-- bioluminescent bulb on its tip and glowing suckers along its inner side.
local function tentacle(
	c: Ctx,
	foot: Vector3,
	center: Vector3,
	slams: { number },
	life: number,
	h: number
)
	local inward = unit(ArtKit.flat(center - foot), Vector3.zAxis)
	local side = inward:Cross(UP)
	local sway = (math.random() - 0.5) * 3
	local keys: { Key } = {
		{ t = 0, p = foot - UP * 1.5 },
		{ t = 0.13, p = foot + UP * h - inward * 1.8 + side * sway, ease = "out" },
		{ t = 0.18, p = foot + UP * (h * 0.94) + inward * 2.2 - side * sway * 0.5 },
	}
	local s1 = slams[1] or 0.2
	table.insert(keys, { t = s1, p = center - inward * 1.4 + UP * 0.7, ease = "in" })
	local s2 = slams[2]
	if s2 then
		table.insert(
			keys,
			{ t = s1 + (s2 - s1) * 0.6, p = foot + UP * (h * 0.78) + inward * 3.5, ease = "out" }
		)
		table.insert(keys, { t = s2, p = center - inward * 0.8 + UP * 0.6, ease = "in" })
	end
	local lastT = keys[#keys].t
	table.insert(keys, { t = lastT + 0.15, p = center - inward * 0.4 + UP * 1.3 })
	local p0 = foot - UP * 1.6
	local p1 = foot + UP * (h * 0.55) - inward * 1.2
	local w0 = 3.2
	local wig = math.random() * 6
	-- the curve at e: its tip from the keys, the last control point above it (so the tip hooks down), and a writhe
	-- running up it
	local function shape(e: number): (Vector3, Vector3)
		local t = sampleKeys(keys, e)
		return t, t + UP * (h * 0.4) + side * 1.3
	end
	local function curve(e: number, u: number, t: Vector3, c2: Vector3): Vector3
		return bezier(p0, p1, c2, t, u) + side * (math.sin(u * 7 - e * 15 + wig) * 0.7 * u)
	end
	local bulb = carrier()
	local suckers = { carrier(), carrier(), carrier() }
	bulb.CFrame = CFrame.new(keys[1].p)
	-- two bodies, a thick base and a thinner whip on top of it (one tube tapers only over its last 40%: alone, at
	-- one width, a tentacle read as a black post)
	local tipA, c2A = keys[1].p, keys[1].p
	deep({
		update = function(e)
			tipA, c2A = shape(e)
			bulb.CFrame = CFrame.new(curve(e, 1, tipA, c2A))
			for k, sc in suckers do
				local u = 0.36 + 0.18 * k
				local here = curve(e, u, tipA, c2A)
				local ahead = curve(e, math.min(1, u + 0.05), tipA, c2A)
				local along = unit(ahead - here, UP)
				local toward = unit(center - here - along * along:Dot(center - here), inward)
				sc.CFrame = CFrame.new(here + toward * (w0 * (1 - 0.62 * u) * 0.46))
			end
		end,
		path = function(e, u)
			return curve(e, u * 0.6, tipA, c2A)
		end,
		width = function(e)
			return w0 * math.clamp(e / 0.06, 0.4, 1)
		end,
		life = life,
		thin = "far",
		ripple = 0.3,
		ignore = c.model,
		full = c.mine,
	})
	local tipB, c2B = keys[1].p, keys[1].p
	deep({
		update = function(e)
			tipB, c2B = shape(e)
		end,
		path = function(e, u)
			return curve(e, 0.52 + 0.48 * u, tipB, c2B)
		end,
		width = function(e)
			return w0 * 0.44 * math.clamp(e / 0.06, 0.4, 1)
		end,
		life = life,
		thin = "far",
		ripple = 0.4,
		ignore = c.model,
		full = c.mine,
	})
	FX.mesh("ball", {
		cf = CFrame.identity,
		size = Vector3.one * 1.3,
		color = PALE,
		toColor = LURE,
		t = 0,
		toT = 0.5,
		life = life,
		follow = bulb,
	})
	FX.mesh("ball", {
		cf = CFrame.identity,
		size = Vector3.one * 3,
		color = BIOLUME,
		t = 0.72,
		toT = 1,
		life = life,
		follow = bulb,
	})
	for _, sc in suckers do
		FX.mesh("ball", {
			cf = CFrame.identity,
			size = Vector3.one * 0.8,
			color = BIOLUME,
			toColor = LURE,
			t = 0.05,
			toT = 0.6,
			life = life,
			follow = sc,
		})
	end
	FX.after(life + 0.2, function()
		bulb:Destroy()
		for _, sc in suckers do
			sc:Destroy()
		end
	end)
	splash(foot, UP, 2.8, 9)
	drops(foot + UP, UP - inward * 0.4, 22, ArtKit.n(c, 8, foot, 2), 0.6, 0.45, c.model)
	hoop({ at = foot + UP * 0.25, axis = UP, r0 = 1, r1 = 4, life = 0.4, w = 0.35, n = 10 })
end

local function undertow(c: Ctx)
	local spec = c.spec
	local hitAt = spec.hitAt
	local times = ArtKit.pulses(spec)
	local R = if spec.radius > 0 then spec.radius else 12
	local at = ArtKit.center(c)
	local g = ArtKit.ground(c, at + UP * 2)
	local center = g.pos
	local n = g.normal
	ArtKit.charge(c, { color = BIOLUME, seconds = hitAt, strength = 0.5 })
	-- anticipation: the ground at the aim opens: a dark disc, a turning rim, glowing cracks, light rising out of it,
	-- black water spurting up through it
	ArtKit.cue(c, 0, function()
		if not ArtKit.seen(c, center) then
			return
		end
		FX.mesh("decal", {
			tex = "wet",
			cf = FX.onGround(g, math.random() * 6.28) * CFrame.new(0, 0.05, 0),
			size = Vector3.new(2, 0.05, 2),
			toSize = Vector3.new(R * 2.25, 0.05, R * 2.25),
			color = INK,
			t = 0.04,
			toT = 1,
			fadeAt = 0.78,
			life = 3.4,
			ease = "expo",
		})
		ring({
			at = center + n * 0.15,
			up = n,
			r0 = R * 0.55,
			r1 = R,
			life = 3.0,
			color = BIOLUME,
			toColor = LURE,
			h = 0.5,
			t0 = 0.12,
			fadeAt = 0.65,
			spin = 1.3,
			ease = "out",
		})
		cracks(g, R * 0.9, 2.9, 6)
		every(c, hitAt, 0.035, function()
			specks(ArtKit.inDisc(center, R * 0.8) + n * 0.3, 1, 0.2, n * 5, 0.9)
		end)
	end)
	for k, t in { 0.15, 0.22, 0.27 } do
		ArtKit.cue(c, t * hitAt / 0.3, function()
			if not ArtKit.seen(c, center) then
				return
			end
			local p = ArtKit.inDisc(center, R * 0.5)
			splash(p, n, 1.6 + k * 0.5, 9)
			drops(p + n * 0.5, n, 16 + k * 4, ArtKit.n(c, 6, p, 2), 0.55, 0.4)
		end)
	end
	-- release (pulse 1): the whirlpool: black streams swirl down into the eye from a raised rim, a funnel spins down
	-- into the ground, the eye opens, five tentacles burst up out of the rim
	local first = times[1] or hitAt
	local lastPulse = times[#times] or hitAt
	ArtKit.cue(c, first, function()
		if not ArtKit.seen(c, center) then
			return
		end
		local life = (lastPulse - first) + 0.75
		for k = 1, 4 do
			deep({
				path = function(e, u)
					local q = math.clamp(e / life, 0, 1)
					local a = e * 6.5 + k * math.pi / 2 + u * 2.6
					local rr = R * (0.98 - 0.78 * u) * (1 - 0.2 * q)
					local sink = math.max(0, (e - (life - 0.3)) / 0.3)
					local y = 1.6 * (1 - u) - 1.3 * u - sink * 3
					return center + Vector3.new(math.cos(a) * rr, y, math.sin(a) * rr)
				end,
				width = function(e)
					return 3 * math.clamp(e / 0.08, 0.35, 1)
				end,
				life = life,
				thin = "far",
				fall = false,
				ignore = c.model,
				full = c.mine,
			})
		end
		if ArtKit.has("ak_funnel") then
			FX.mesh("ak_funnel", {
				cf = CFrame.new(center - n * 2.6),
				size = Vector3.new(R * 1.6, 6, R * 1.6),
				toSize = Vector3.new(R * 1.9, 6.5, R * 1.9),
				color = INK,
				material = GLASS,
				t = 0.12,
				toT = 1,
				fadeAt = 0.7,
				life = life + 0.2,
				spin = 5,
				ease = "out",
			})
		end
		FX.mesh("spiral", {
			cf = CFrame.new(center - n * 1.2) * CFrame.Angles(math.pi, 0, 0),
			size = Vector3.new(R * 0.6, 3, R * 0.6),
			toSize = Vector3.new(R * 1.8, 3.6, R * 1.8),
			color = BIOLUME,
			toColor = LURE,
			t = 0.25,
			toT = 1,
			fadeAt = 0.6,
			life = life + 0.2,
			spin = -6,
			ease = "out",
		})
		-- bioluminescent plankton swirling down the drain with it
		every(c, life - 0.1, 0.035, function()
			local a = math.random() * math.pi * 2
			local rr = R * (0.7 + 0.3 * math.random())
			local from = center
				+ Vector3.new(math.cos(a) * rr, 0.6 + math.random() * 1.5, math.sin(a) * rr)
			local tang = Vector3.new(-math.sin(a), 0, math.cos(a))
			VolumeFX.puff({
				at = from,
				vel = tang * 16 + (center - from).Unit * 9 - UP * 1.5,
				size = 0.5,
				toSize = 0.1,
				life = 0.55,
				colors = { BIOLUME, PALE },
				alpha = { 0.3, 0.05, 1 },
				drag = 0.5,
				minor = true,
			})
		end)
		-- the eye of the abyss at the centre
		local eyeAt = center + n * 1.1
		FX.mesh("ball", {
			cf = CFrame.new(eyeAt),
			size = Vector3.one,
			toSize = Vector3.one * 4.2,
			color = BIOLUME,
			t = 0.1,
			toT = 1,
			fadeAt = 0.75,
			life = life + 0.3,
			ease = "out",
		})
		FX.mesh("ball", {
			cf = CFrame.new(eyeAt),
			size = Vector3.one * 0.5,
			toSize = Vector3.one * 1.8,
			color = GLINT,
			toColor = BIOLUME,
			t = 0,
			toT = 1,
			fadeAt = 0.75,
			life = life + 0.3,
			ease = "out",
		})
		FX.mesh("ball", {
			cf = CFrame.new(eyeAt),
			size = Vector3.one * 2,
			toSize = Vector3.one * 8,
			color = LURE,
			t = 0.72,
			toT = 1,
			fadeAt = 0.6,
			life = life + 0.3,
			ease = "out",
		})
		-- the tentacles
		local slams: { number } = {}
		for i = 2, #times do
			table.insert(slams, times[i] - first)
		end
		local count = if FX.quality() < 0.5 then 3 else 5
		for k = 1, count do
			local a = (k / count) * math.pi * 2 + 0.6
			local foot = center + Vector3.new(math.cos(a), 0, math.sin(a)) * (R * 0.86)
			local gf = ArtKit.ground(c, foot + UP * 3)
			tentacle(c, gf.pos, center, slams, (lastPulse - first) + 0.34, 14 + (k % 2) * 2.5)
		end
		hoop({
			at = center + n * 0.4,
			axis = n,
			r0 = R + 1,
			r1 = 2.5,
			life = 0.2,
			w = 0.55,
			ease = "in",
			fadeAt = 0.85,
		})
		flare(eyeAt, 5.5, 0.3)
		ArtKit.punch(c, center, "skill", BIOLUME)
	end)
	-- the slams (pulses 2..): the tips smash into the eye, a ring collapses inward (the pull)
	for i = 2, #times do
		local t = times[i]
		ArtKit.cue(c, t, function()
			if not ArtKit.seen(c, center) then
				return
			end
			splash(center, n, 5.2 + (i - 2) * 0.7)
			hoop({
				at = center + n * 0.4,
				axis = n,
				r0 = R + 1.5,
				r1 = 2,
				life = 0.2,
				w = 0.7,
				color = BIOLUME,
				toColor = GLINT,
				ease = "in",
				fadeAt = 0.85,
			})
			flare(center + n * 1.4, 6, 0.3, i ~= #times)
			drops(center + n, n, 26, ArtKit.n(c, 14, center, 4), 0.65, 0.6)
			ArtKit.punch(c, center, "skill", BIOLUME)
			if i == #times then
				-- the pressure over the whole area crushes in
				hoop({
					at = center + n * 0.5,
					axis = n,
					r0 = R + 2,
					r1 = 1.5,
					life = 0.13,
					w = 0.7,
					color = BIOLUME,
					toColor = GLINT,
					ease = "in",
					fadeAt = 0.9,
				})
				hoop({
					at = center + n * 3.5,
					axis = n,
					r0 = R + 1,
					r1 = 1.5,
					life = 0.13,
					w = 0.55,
					color = PALE,
					toColor = GLINT,
					ease = "in",
					fadeAt = 0.9,
				})
			end
		end)
	end
	-- impact: the whole pool erupts: a black geyser out of the eye, smaller ones round it, jets flung out
	ArtKit.cue(c, lastPulse + 0.12, function()
		if not ArtKit.seen(c, center) then
			return
		end
		local full = c.mine or FX.detail(center, false) >= 0.5
		geyser(g, 22, 5, 1.0, c.model, full)
		waterRing(g, 2.5, R + 5, 0.6, 2, c.model, full)
		for k = 1, if full and FX.quality() >= 0.6 then 3 else 0 do
			local a = k * math.pi * 2 / 3 + 0.3
			local gp = ArtKit.ground(
				c,
				center + Vector3.new(math.cos(a), 0, math.sin(a)) * (R * 0.5) + UP * 3
			)
			geyser(gp, 8 + math.random() * 3, 2, 0.7, c.model, false, true)
		end
		jets(center + n * 2.5, if full then 6 else 3, 12, 1.6, 0.7, c.model, full)
		splash(center, n, 7.5)
		flare(center + n * 2.5, 11, 0.45)
		pressure(center + n * 2, 2, 13, 0.42)
		hoop({ at = center + n * 0.5, axis = n, r0 = 2, r1 = 18, life = 0.55, w = 0.8 })
		groundRing(g, 2, 18, 0.7, BIOLUME)
		groundRing(g, 2, 12, 0.75, LURE, 0.07)
		drops(center + n * 3, n, 36, ArtKit.n(c, 30, center, 8), 0.75, 0.5)
		FX.after(0.32, function()
			drops(
				center + n * 18,
				n + Vector3.new(0.01, 0, 0),
				16,
				ArtKit.n(c, 12, center, 3),
				0.75,
				0.9
			)
		end)
		ArtKit.punch(c, center, "heavy", BIOLUME)
	end)
	-- aftermath: the rim shrinks and cools, light drifts up off the pool, the ink murk round the rim
	ArtKit.cue(c, lastPulse + 0.3, function()
		if not ArtKit.seen(c, center) then
			return
		end
		ring({
			at = center + n * 0.2,
			up = n,
			r0 = R,
			r1 = 4,
			life = 1.9,
			color = BIOLUME,
			toColor = LURE,
			h = 0.4,
			t0 = 0.3,
			fadeAt = 0.4,
			ease = "out",
		})
		every(c, 2.2, 0.1, function()
			specks(ArtKit.inDisc(center, R * 0.75) + n * 0.4, 1, 0.3, n * 2.5, 1.4)
		end)
		for k = 1, 6 do
			local a = k * math.pi / 3
			murk(
				center + Vector3.new(math.cos(a), 0, math.sin(a)) * R * 0.85 + n * 1.5,
				ArtKit.n(c, 1, center, 0),
				1.8
			)
		end
	end)
end

-- ------------------------------------------------------------------ V: Leviathan's Maw

-- An eye: a BIOLUME almond that opens over its first fifth, a slit pupil, a LURE corona. cf faces it (-Z along its
-- look); with `follow` cf is an offset from that part.
local function eye(cf: CFrame, w: number, life: number, follow: BasePart?)
	local fadeAt = math.max(0, 1 - 0.12 / math.max(life, 0.2))
	if ArtKit.has("ak_eye") then
		FX.mesh("ak_eye", {
			cf = cf,
			size = Vector3.new(w, w * 0.06, w * 0.4),
			toSize = Vector3.new(w, w * 0.45, w * 0.4),
			color = BIOLUME,
			toColor = PALE,
			t = 0,
			toT = 1,
			fadeAt = fadeAt,
			life = life,
			ease = "out",
			follow = follow,
		})
	else
		FX.mesh("ball", {
			cf = cf,
			size = Vector3.new(w, w * 0.06, w * 0.5),
			toSize = Vector3.new(w, w * 0.42, w * 0.5),
			color = BIOLUME,
			toColor = PALE,
			t = 0,
			toT = 1,
			fadeAt = fadeAt,
			life = life,
			ease = "out",
			follow = follow,
		})
	end
	FX.mesh("block", {
		cf = cf * CFrame.new(0, 0, -w * 0.18),
		size = Vector3.new(w * 0.11, w * 0.05, w * 0.12),
		toSize = Vector3.new(w * 0.11, w * 0.36, w * 0.12),
		color = INK,
		material = Enum.Material.SmoothPlastic,
		t = 0,
		toT = 1,
		fadeAt = fadeAt,
		life = life,
		ease = "out",
		follow = follow,
	})
	FX.mesh("ball", {
		cf = cf,
		size = Vector3.one * w * 1.1,
		toSize = Vector3.one * w * 1.65,
		color = LURE,
		t = 0.6,
		toT = 1,
		fadeAt = fadeAt,
		life = life,
		ease = "out",
		follow = follow,
	})
end

local function maw(c: Ctx)
	local spec = c.spec
	local hitAt = spec.hitAt
	local speed = if spec.speed > 0 then spec.speed else 45
	local range = if spec.range > 0 then spec.range else 55
	local travel = range / speed
	local times = ArtKit.pulses(spec)
	local W = (if spec.width > 0 then spec.width else 18) + 2 -- the jaw's span
	local D = W * 0.8 -- its depth
	local r0 = ArtKit.root(c)
	if not r0 then
		return
	end
	local fwd, right = ArtKit.basis(c)
	local g0 = ArtKit.ground(c, r0.Position)
	local base = g0.pos
	local OUT = 11 -- the rift it surges out of is this far out (nearer, its jaw swallowed the camera behind)
	local S = base + fwd * OUT
	local dE = range - OUT -- how far the head runs from S: it reaches the line's end on the last hit
	local headSpeed = dE / travel
	local gE = ArtKit.ground(c, base + fwd * range + UP * 6)
	local E = gE.pos
	local mine = c.mine

	-- the ground's height along the line (sampled once: the leviathan swims over slopes)
	local heights: { number } = {}
	for i = 0, 11 do
		local gp = ArtKit.ground(c, base + fwd * (range * i / 11) + UP * 8)
		heights[i + 1] = gp.pos.Y - base.Y
	end
	local function gy(dist: number): number
		local x = math.clamp(dist / range * 11, 0, 11)
		local i = math.floor(x)
		local f = x - i
		local a = heights[i + 1] or 0
		local b = heights[math.min(i + 2, 12)] or a
		return a + (b - a) * f
	end

	-- the leviathan's motion (e = seconds after the release): it surges up out of the rift, swims the line bobbing
	-- and swaying, rears up at the end and dives into the ground
	local rearStart = travel - 0.1
	local crashE = travel + 0.15
	local function height(e: number): number
		if e < 0.2 then
			local k = e / 0.2
			return -6 + 14 * (1 - (1 - k) ^ 3)
		end
		local cruise = 8 + 1.3 * math.sin((e - 0.2) * 8.5)
		if e < rearStart then
			return cruise
		end
		local k = e - rearStart
		if k < 0.13 then
			local q = k / 0.13
			return cruise + (16 - cruise) * (1 - (1 - q) ^ 2)
		end
		local q = math.clamp((k - 0.13) / 0.15, 0, 1)
		return 16 - 28 * q * q
	end
	local function dist(e: number): number
		return math.clamp(headSpeed * e, 0, dE)
	end
	local function headPos(e: number): Vector3
		local d = dist(e)
		local sway = math.sin(e * 6.5) * 1.2
		return S + fwd * d + right * sway + UP * (gy(d + OUT) + height(e))
	end
	local function headDir(e: number): Vector3
		local hs = if headSpeed * e < dE then headSpeed else 0
		local v = (height(e + 0.02) - height(e)) / 0.02
		return (fwd * math.max(hs, 18) + UP * math.clamp(v, -60, 60)).Unit
	end
	local maxOpen = math.rad(46)
	local function openAt(e: number): number
		local t = hitAt + e
		local prev = hitAt
		for _, pt in times do
			if t <= pt then
				local phase = (t - prev) / math.max(pt - prev, 1e-3)
				if phase < 0.72 then
					return maxOpen * (1 - (1 - phase / 0.72) ^ 2)
				end
				local q = (phase - 0.72) / 0.28
				return maxOpen * (1 - q * q * q)
			end
			prev = pt
		end
		local k = t - prev
		return maxOpen * 1.2 * math.sin(math.clamp(k / 0.22, 0, 1) * math.pi)
	end

	-- the charge: the lights go out
	ArtKit.charge(c, { color = BIOLUME, seconds = hitAt, strength = 1 })
	if hitAt - c.late > 0.05 then
		ArtKit.dim(c, DIM, hitAt - c.late, 0.85)
	end
	ArtKit.cue(c, 0.05, function()
		local r = ArtKit.root(c)
		if not r or not ArtKit.seen(c, r.Position) then
			return
		end
		local life = math.max(0.2, hitAt - 0.05)
		-- black water spirals up round the caster
		for k = 1, 3 do
			deep({
				path = function(e, u)
					local q = math.clamp(e / life, 0, 1)
					local a = e * 5.5 + k * math.pi * 2 / 3 + u * 2.4
					local rr = 4.2 - 1.2 * q + u * 0.8
					local y = -1 + (1 - u) * (1 + 5 * q) + u * 0.3
					return base + Vector3.new(math.cos(a) * rr, y, math.sin(a) * rr)
				end,
				width = function(e)
					return 1.6 * math.clamp(e / 0.2, 0.3, 1)
				end,
				life = life,
				thin = "far",
				ignore = c.model,
				full = mine,
			})
		end
		-- specks swirl in from all round
		every(c, life - 0.05, 0.035, function()
			local rr = ArtKit.root(c)
			if not rr then
				return
			end
			local a = math.random() * math.pi * 2
			local from = rr.Position
				+ Vector3.new(math.cos(a) * 8.5, -2 + math.random() * 6.5, math.sin(a) * 8.5)
			local tang = Vector3.new(-math.sin(a), 0, math.cos(a))
			VolumeFX.puff({
				at = from,
				vel = (rr.Position - from).Unit * 10 + tang * 7,
				size = 0.55,
				toSize = 0.12,
				life = 0.65,
				colors = { BIOLUME, GLINT },
				alpha = { 0.6, 0.05, 0.5 },
				drag = 0.4,
				minor = true,
			})
		end)
		-- the pressure closes in round the caster: rings of light collapse onto them, faster each time
		for k = 1, 3 do
			hoop({
				at = base + UP * (1.5 + k * 0.6),
				axis = UP,
				r0 = 10 - k,
				r1 = 2.2,
				life = 0.26 - k * 0.04,
				w = 0.45,
				color = BIOLUME,
				toColor = PALE,
				ease = "in",
				fadeAt = 0.85,
				delay = life * (0.12 + 0.3 * (k - 1)),
			})
		end
		-- the rift tears open ahead, out past the caster's body (nearer, the body hid it from the camera): two jagged
		-- glowing edges with black water between them, and light escaping up out of it in shafts
		local riftFrom = base + fwd * 5
		local riftTo = base + fwd * 24
		local spine = jagged(riftFrom, riftTo, 12, 1.4)
		local riftLife = (hitAt + 2.4) - 0.05
		for sgn = -1, 1, 2 do
			local edge: { Vector3 } = {}
			for i, p in spine do
				local k = (i - 1) / (#spine - 1)
				local open = 0.4 + 1.5 * math.sin(math.pi * k)
				local q = p + right * (sgn * open)
				edge[i] = Vector3.new(q.X, base.Y + gy((q - base):Dot(fwd)) + 0.15, q.Z)
			end
			glowLine(edge, {
				core = 0.5,
				sheath = 1.4,
				halo = 3.2,
				life = riftLife,
				fadeAt = 0.6,
				delay = function(i)
					return 0.4 * i / #edge
				end,
			})
		end
		for k = 1, #spine, 2 do
			local p = spine[k]
			local gp: FX.Ground = {
				pos = Vector3.new(p.X, base.Y + gy((p - base):Dot(fwd)), p.Z),
				normal = UP,
				material = Enum.Material.Slate,
				color = INK,
				hit = true,
			}
			FX.mesh("decal", {
				tex = "wet",
				cf = FX.onGround(gp, math.random() * 6.28) * CFrame.new(0, 0.05, 0),
				size = Vector3.new(1.5, 0.05, 1.5),
				toSize = Vector3.new(5 + math.random() * 2, 0.05, 5 + math.random() * 2),
				color = INK,
				t = 0.04,
				toT = 1,
				fadeAt = 0.7,
				life = riftLife,
				ease = "expo",
				delay = 0.4 * k / #spine,
			})
		end
		-- shafts of light escape up out of the rift, more and taller toward the release
		every(c, life - 0.12, 0.05, function(e)
			local q = math.clamp(e / life, 0, 1)
			local p = spine[math.random(2, #spine - 1)] + right * ((math.random() - 0.5) * 2)
			local h = 6 + 14 * q + math.random() * 4
			local y = base.Y + gy((p - base):Dot(fwd))
			local foot = Vector3.new(p.X, y, p.Z)
			FX.mesh("cylinder", {
				cf = ArtKit.alongX(foot + UP * (h * 0.25), UP),
				toCF = ArtKit.alongX(foot + UP * (h * 0.5), UP),
				size = Vector3.new(h * 0.5, 1 + q * 1.2, 1 + q * 1.2),
				toSize = Vector3.new(h, 0.35, 0.35),
				color = PALE,
				toColor = BIOLUME,
				t = 0.25,
				toT = 1,
				fadeAt = 0.3,
				life = 0.32,
				ease = "out",
			})
		end)
		ArtKit.light(base + fwd * 15 + UP * 2, BIOLUME, 32, 2.2, life)
	end)
	-- the top of a head surfaces in the rift, two eyes open on it and look at the caster: something is down there
	-- (raised clear of the ground: on it, 17 studs out, they sat behind the caster's body from the camera behind)
	ArtKit.cue(c, 0.3 * hitAt, function()
		local eyeAt = base + fwd * 17 + UP * gy(17)
		if not ArtKit.seen(c, eyeAt) then
			return
		end
		local life = hitAt * 0.7 + 0.06
		local skull = carrier()
		local facing = CFrame.lookAt(Vector3.zero, fwd) -- its local -Z along the line, +Z back at the caster
		skull.CFrame = facing + (eyeAt - UP * 6)
		tickAs(c, life, function(e)
			local k = math.clamp(e / (life * 0.8), 0, 1)
			skull.CFrame = facing + (eyeAt + UP * (-6 + 6.6 * (1 - (1 - k) ^ 2)))
		end)
		FX.mesh("ball", {
			cf = CFrame.identity,
			size = Vector3.new(16, 8, 13),
			color = INK,
			material = GLASS,
			t = 0.05,
			toT = 1,
			fadeAt = 0.9,
			life = life,
			follow = skull,
		})
		FX.mesh("ball", {
			cf = CFrame.identity,
			size = Vector3.new(16.8, 8.6, 13.8),
			color = BIOLUME,
			toColor = LURE,
			t = 0.82,
			toT = 1,
			fadeAt = 0.9,
			life = life,
			follow = skull,
		})
		local toward = Vector3.new(0, 0.35, 1).Unit
		for sgn = -1, 1, 2 do
			local p = Vector3.new(sgn * 4.4, 2.6, 5.4)
			eye(CFrame.lookAt(p, p + toward), 5.2, life, skull)
		end
		FX.after(life + 0.2, function()
			skull:Destroy()
		end)
	end)
	-- pre-spurts out of the rift
	for k, t in { 0.7, 0.82, 0.92 } do
		ArtKit.cue(c, t * hitAt, function()
			local p = base + fwd * (8 + k * 4) + right * ((math.random() - 0.5) * 3)
			if not ArtKit.seen(c, p) then
				return
			end
			local gp = ArtKit.ground(c, p + UP * 4)
			splash(gp.pos, gp.normal, 2.2 + k * 0.5, 9)
			drops(gp.pos + UP * 0.5, UP, 18 + k * 4, ArtKit.n(c, 6, p, 2), 0.6, 0.35, c.model)
		end)
	end

	-- the release: the rift erupts and the leviathan surges out of it
	local laid: { Vector3 } = {}
	ArtKit.cue(c, hitAt, function()
		local gS = ArtKit.ground(c, S + UP * 4)
		local visibleS = ArtKit.seen(c, S)
		if visibleS then
			-- the rift bursts open: a flash, a crown, jets, and a wall of black water erupting either side of the
			-- leviathan as it comes up between them (a column in the middle hid it from the camera)
			flare(gS.pos + UP * 3, 14, 0.5)
			splash(gS.pos, gS.normal, 8.2)
			drops(gS.pos + UP * 2, UP + fwd * 0.4, 42, ArtKit.n(c, 40, S, 10), 0.85, 0.6, c.model)
			jets(gS.pos + UP * 2, ArtKit.n(c, 6, S, 3), 13, 1.8, 0.7, c.model, true)
			for sgn = -1, 1, 2 do
				local gp = ArtKit.ground(c, S + right * (sgn * W * 0.62) + fwd * 2 + UP * 4)
				geyser(gp, 20, 5, 0.95, c.model, true)
				splash(gp.pos, gp.normal, 5.5)
			end
			hoop({ at = gS.pos + UP * 4, axis = -fwd, r0 = 3, r1 = 22, life = 0.6, w = 1 })
		end
		ArtKit.punch(c, gS.pos + UP * 4, "ultimate", BIOLUME)
		-- the dark holds (lighter) through the run
		local cam = workspace.CurrentCamera
		if mine or (cam and (cam.CFrame.Position - base).Magnitude < 90) then
			FX.dim(DIM, 0.6, 0.2, travel + 0.3, 1.4)
		end
		if not (ArtKit.seen(c, S) or ArtKit.seen(c, E)) then
			return
		end
		local life = crashE + 0.35
		local upperC, lowerC = carrier(), carrier()
		local photo: { Part } = {}
		for _ = 1, 5 do
			table.insert(photo, carrier())
		end
		local hz = D * 0.42
		local L = 27
		local function bodyAt(e: number, u: number): Vector3
			local d = headSpeed * e - u * L - D * 0.25
			local hh = height(e)
			local y = hh * (1 - u) ^ 1.3
				+ 3.4 * math.sin(math.pi * u) * (1 - 0.3 * u)
				- 10 * u ^ 2.4
			if d > dE then
				-- past the end: it pours down into the hole it dived into
				y -= (d - dE) * 1.1
				d = dE
			end
			if d < 0 then
				y += d * 0.6 - 3
				d = 0
			end
			local sway = math.sin(u * 5 - e * 8) * 1.4 * u + math.sin(e * 6.5) * 1.2 * (1 - u)
			return S + fwd * d + right * sway + UP * (gy(d + OUT) + y)
		end
		local function place(e: number)
			local hp = headPos(e)
			local look = headDir(e)
			local headCF = CFrame.lookAt(hp, hp + look)
			local open = openAt(e)
			upperC.CFrame = headCF
				* CFrame.new(0, 0, hz)
				* CFrame.Angles(open, 0, 0)
				* CFrame.new(0, 0, -hz)
			lowerC.CFrame = headCF
				* CFrame.new(0, -0.6, hz)
				* CFrame.Angles(-open * 0.45, 0, 0)
				* CFrame.new(0, 0, -hz)
			for k, pc in photo do
				pc.CFrame = CFrame.new(bodyAt(e, 0.1 + 0.12 * k) + UP * 3.1)
			end
		end
		place(0)
		tickAs(c, life, place)
		-- the jaws: the Art kit's jaw (black glass, a BIOLUME rim), else horseshoes of black water
		local fadeAt = 1 - 0.18 / life
		if ArtKit.has("ak_jaw") then
			for k = 0, 1 do
				local cr = if k == 0 then upperC else lowerC
				local cf = if k == 0
					then CFrame.new(0, 2.3, 0) * CFrame.Angles(0, 0, math.pi)
					else CFrame.new(0, -2.3, 0)
				FX.mesh("ak_jaw", {
					cf = cf,
					size = Vector3.new(W, 5.5, D),
					color = INK,
					material = GLASS,
					t = 0.04,
					toT = 1,
					fadeAt = fadeAt,
					life = life,
					follow = cr,
				})
				FX.mesh("ak_jaw", {
					cf = cf,
					size = Vector3.new(W * 1.07, 6, D * 1.07),
					color = BIOLUME,
					toColor = LURE,
					t = 0.55,
					toT = 1,
					fadeAt = fadeAt,
					life = life,
					follow = cr,
				})
			end
		else
			for k = 0, 1 do
				local cr = if k == 0 then upperC else lowerC
				deep({
					path = function(_, u)
						local x = (u - 0.5) * W
						local back = (1 - math.sin(math.pi * u)) * D * 0.55 - D * 0.3
						local lip = math.sin(math.pi * u) * (if k == 0 then -1.2 else 1.4)
						return cr.CFrame:PointToWorldSpace(
							Vector3.new(x, lip + (if k == 0 then 1.6 else -1.2), back)
						)
					end,
					width = function()
						return 4.8
					end,
					life = life,
					thin = "far",
					ripple = 0.25,
					ignore = c.model,
					full = true,
				})
			end
		end
		-- a glowing gum line along the inside of each jaw (it moves with the jaw)
		for k = 0, 1 do
			local cr = if k == 0 then upperC else lowerC
			local pts: { Vector3 } = {}
			for j = 0, 8 do
				local u = 0.06 + 0.88 * j / 8
				local back = (1 - math.sin(math.pi * u)) * D * 0.5 - D * 0.33
				table.insert(
					pts,
					Vector3.new((u - 0.5) * W * 0.9, if k == 0 then 0.5 else -0.5, back)
				)
			end
			for j = 1, #pts - 1 do
				local a, b = pts[j], pts[j + 1]
				local d = b - a
				for layer = 1, 2 do
					local ww = if layer == 1 then 0.5 else 1.4
					FX.mesh("cylinder", {
						cf = ArtKit.alongX((a + b) / 2, d),
						size = Vector3.new(d.Magnitude + ww * 0.5, ww, ww),
						color = if layer == 1 then PALE else BIOLUME,
						toColor = if layer == 1 then BIOLUME else LURE,
						t = if layer == 1 then 0 else 0.5,
						toT = 1,
						fadeAt = fadeAt,
						life = life,
						follow = cr,
					})
				end
			end
		end
		-- glowing fangs round both jaws
		local fang = has("ak_fang", "shard")
		local teeth = if FX.quality() < 0.5 then 5 else 7
		for k = 0, 1 do
			local cr = if k == 0 then upperC else lowerC
			for j = 1, teeth do
				local phi = math.rad(-72 + 144 * (j - 1) / (teeth - 1))
				local x = math.sin(phi) * W * 0.42
				local z = -math.cos(phi) * D * 0.4
				local long = if j == 1 or j == teeth then 3 else 4.4
				FX.mesh(fang, {
					cf = if k == 0
						then CFrame.new(x, 0.2, z) * CFrame.Angles(math.pi, 0, 0)
						else CFrame.new(x, -0.2, z),
					size = Vector3.new(1.4, long, 1.4),
					color = GLINT,
					toColor = BIOLUME,
					t = 0,
					toT = 1,
					fadeAt = fadeAt,
					life = life,
					follow = cr,
				})
			end
		end
		-- the skull: a mass of black glass over the upper jaw (the jaws alone floated), and the eyes on its flanks
		-- looking out to the sides (from behind they glow either side of it)
		FX.mesh("ball", {
			cf = CFrame.new(0, 3.6, D * 0.12),
			size = Vector3.new(W * 0.6, 6, D * 0.86),
			color = INK,
			material = GLASS,
			t = 0.04,
			toT = 1,
			fadeAt = fadeAt,
			life = life,
			follow = upperC,
		})
		FX.mesh("ball", {
			cf = CFrame.new(0, 3.6, D * 0.12),
			size = Vector3.new(W * 0.64, 6.5, D * 0.9),
			color = BIOLUME,
			toColor = LURE,
			t = 0.8,
			toT = 1,
			fadeAt = fadeAt,
			life = life,
			follow = upperC,
		})
		for sgn = -1, 1, 2 do
			local p = Vector3.new(sgn * (W * 0.32 + 0.6), 3.4, -D * 0.04)
			eye(CFrame.lookAt(p, p + Vector3.new(sgn * 0.9, 0.5, -0.7)), 4.6, life, upperC)
		end
		-- photophores along its back, a glowing spine rising out of each (they read from behind)
		local spine = has("ak_horn", "shard")
		local lean = (UP - fwd * 0.6).Unit
		for k, pc in photo do
			FX.mesh(spine, {
				cf = ArtKit.along(Vector3.new(0, 1.6, 0), lean),
				size = Vector3.new(1.3, 4.6 - math.abs(k - 2.5) * 0.5, 1.3),
				color = PALE,
				toColor = BIOLUME,
				t = 0.05,
				toT = 1,
				fadeAt = fadeAt,
				life = life,
				follow = pc,
			})
			FX.mesh("ball", {
				cf = CFrame.identity,
				size = Vector3.one * 1.5,
				color = BIOLUME,
				t = 0.05,
				toT = 1,
				fadeAt = fadeAt,
				life = life,
				follow = pc,
			})
			FX.mesh("ball", {
				cf = CFrame.identity,
				size = Vector3.one * 3.4,
				color = LURE,
				t = 0.7,
				toT = 1,
				fadeAt = fadeAt,
				life = life,
				follow = pc,
			})
		end
		-- the body: black water arching out of the ground behind the head and diving back under it
		deep({
			path = bodyAt,
			width = function(e)
				return 6.8 * math.clamp(e / 0.12, 0.4, 1)
			end,
			life = life,
			thin = "far",
			ripple = 0.3,
			ignore = c.model,
			full = true,
		})
		-- the wake: spray off both sides, walls of black water peeling away, the trench torn behind it
		table.insert(laid, S)
		local lastLaid = S
		local laidDist = 0
		local wallSide = 1
		local nextWall = 0.05
		every(c, travel, 0.05, function(e)
			local d = dist(e)
			local hp = headPos(e)
			if not ArtKit.seen(c, hp) then
				return
			end
			local ground = S + fwd * d
			local pc = photo[math.random(1, #photo)]
			if pc.Parent then
				specks(pc.Position, 1, 1, -fwd * 10 + UP * 2, 0.8, 0.55)
			end
			for sgn = -1, 1, 2 do
				drops(
					ground + right * (sgn * W * 0.45) + UP * (gy(d + OUT) + 1.5),
					right * sgn + UP * 1.3,
					24,
					ArtKit.n(c, 2, hp, 1),
					0.7,
					0.35,
					c.model
				)
			end
			if e >= nextWall then
				nextWall = e + 0.17
				wallSide = -wallSide
				local sgn = wallSide
				local root = ground + UP * gy(d + OUT)
				deep({
					path = function(e2, u)
						local q = math.clamp(e2 / 0.45, 0, 1)
						local x = sgn * (W * 0.42 + u * 5 + q * 4)
						local y = 6.5 * math.sin(math.pi * (u * 0.85 + 0.08)) * (1 - 0.4 * q)
						return root + right * x + UP * y - fwd * (u * 2 + q * 1.5)
					end,
					width = function(e2)
						return 2.1 * math.clamp(e2 / 0.06, 0.4, 1)
					end,
					life = 0.45,
					thin = "far",
					ignore = c.model,
					full = mine,
					plain = true,
				})
			end
			if d - laidDist > 3.2 then
				local side = right * ((math.random() - 0.5) * 2.2)
				local p = S + fwd * d + side
				p = Vector3.new(p.X, base.Y + gy(d + OUT) + 0.14, p.Z)
				local remain = math.max(1, (hitAt + 4.6) - (hitAt + e))
				seg(lastLaid, p, 0.6, PALE, BIOLUME, 0, remain, 0, 0.62)
				seg(lastLaid, p, 1.8, BIOLUME, LURE, 0.45, remain, 0, 0.62)
				seg(lastLaid, p, 4, LURE, INK, 0.82, remain * 0.8, 0, 0.4)
				local gp = ArtKit.ground(c, p + UP * 3)
				FX.mesh("decal", {
					tex = "wet",
					cf = FX.onGround(gp, math.random() * 6.28) * CFrame.new(0, 0.05, 0),
					size = Vector3.new(3, 0.05, 3),
					toSize = Vector3.new(7, 0.05, 7),
					color = INK,
					t = 0.06,
					toT = 1,
					fadeAt = 0.7,
					life = remain + 0.6,
					ease = "expo",
				})
				table.insert(laid, p)
				lastLaid, laidDist = p, d
			end
		end)
		FX.after(life + 0.3, function()
			upperC:Destroy()
			lowerC:Destroy()
			for _, pc in photo do
				pc:Destroy()
			end
		end)
	end)
	-- the snaps: the jaw slams shut on every pulse
	for i, t in times do
		ArtKit.cue(c, t, function()
			local e = t - hitAt
			local hp = headPos(e)
			if not ArtKit.seen(c, hp) then
				return
			end
			local mouth = hp + headDir(e) * D * 0.38
			flare(mouth, 9, 0.36, i % 2 == 1)
			hoop({ at = mouth, axis = -fwd, r0 = 3, r1 = 17, life = 0.45, w = 0.95 })
			hoop({
				at = mouth,
				axis = -fwd,
				r0 = 2,
				r1 = 11,
				life = 0.4,
				w = 0.5,
				color = LURE,
				toColor = INK,
				delay = 0.05,
			})
			local gs = ArtKit.ground(c, hp + right * (if i % 2 == 0 then 6 else -6) + UP * 4)
			splash(gs.pos, gs.normal, 6.5)
			drops(mouth, fwd + UP * 0.8, 28, ArtKit.n(c, 16, mouth, 5), 0.7, 0.7, c.model)
			specks(mouth, ArtKit.n(c, 8, mouth, 2), 3, nil, 1, 0.55)
			ArtKit.punch(c, mouth, "heavy", BIOLUME)
		end)
	end
	-- the finale: it rears up at the end of the line and dives into the earth in a mountain of black water
	ArtKit.cue(c, hitAt + crashE, function()
		if not ArtKit.seen(c, E) then
			return
		end
		local full = mine or FX.detail(E, false) >= 0.5
		flare(E + UP * 3.5, 18, 0.55)
		geyser(gE, 40, 10, 1.35, c.model, full)
		waterRing(gE, 4, 30, 0.8, 3.2, c.model, full)
		for sgn = -1, 1, 2 do
			local gp = ArtKit.ground(c, E + right * (sgn * 9) - fwd * 3 + UP * 6)
			geyser(gp, 22, 5, 1.1, c.model, false)
		end
		jets(E + UP * 3, if full then 10 else 5, 18, 2.4, 0.85, c.model, full)
		splash(E, gE.normal, 11.5)
		drops(E + UP * 3, UP, 48, ArtKit.n(c, 50, E, 12), 0.9, 0.6, c.model)
		dome(E, 3, 30, 0.75, 0.88, 1, "expo", 0.1)
		groundRing(gE, 2, 37, 0.95, BIOLUME)
		groundRing(gE, 2, 26, 1.0, LURE, 0.08)
		hoop({ at = E + UP * 6, axis = -fwd, r0 = 4, r1 = 28, life = 0.7, w = 1.3, n = 18 })
		hoop({ at = E + UP * 0.6, axis = UP, r0 = 3, r1 = 34, life = 0.8, w = 1.1, n = 18 })
		cracks(gE, 16, 4.6, 7)
		specks(E + UP * 4, ArtKit.n(c, 24, E, 6), 6, nil, 1.6, 0.6)
		ArtKit.punch(c, E, "ultimate", BIOLUME)
	end)
	-- aftermath: black rain falls back over the end; the trench glows and cools; light drifts up off it; a dark pool;
	-- the ink murk; then a pulse of light runs back along the trench (something is still moving down there)
	ArtKit.cue(c, hitAt + crashE + 0.12, function()
		if not (ArtKit.seen(c, E) or ArtKit.seen(c, S)) then
			return
		end
		every(c, 1.7, 0.07, function()
			local p = ArtKit.inDisc(E, 15) + UP * (24 + math.random() * 10)
			drops(p, -UP, 8, 2, 0.8, 0.1)
		end)
		every(c, 3.4, 0.1, function()
			-- light drifting up off the trench (the points it was torn through)
			if #laid >= 2 then
				local i = math.random(1, #laid - 1)
				local p = laid[i]:Lerp(laid[i + 1], math.random())
				specks(p + UP * 0.3, 1, 0.4, UP * 2.5, 1.5)
			end
		end)
		pool(c, gE, 12, 4.6)
		for k = 1, 7 do
			local p = S:Lerp(E, k / 7)
			murk(p + UP * 1.2, ArtKit.n(c, 1, p, 0), 2.2)
		end
		murk(E + UP * 2, ArtKit.n(c, 4, E, 1), 2.8)
	end)
	ArtKit.cue(c, hitAt + crashE + 1.25, function()
		if not ArtKit.seen(c, S) then
			return
		end
		local from = E + UP * 0.8
		local to = S + UP * (gy(OUT) + 0.8)
		FX.mesh("ball", {
			cf = CFrame.new(from),
			toCF = CFrame.new(to),
			size = Vector3.one * 2.4,
			color = BIOLUME,
			toColor = LURE,
			t = 0.05,
			toT = 1,
			fadeAt = 0.7,
			life = 0.8,
			ease = "inout",
		})
		FX.mesh("ball", {
			cf = CFrame.new(from),
			toCF = CFrame.new(to),
			size = Vector3.one * 5,
			color = LURE,
			t = 0.72,
			toT = 1,
			fadeAt = 0.6,
			life = 0.8,
			ease = "inout",
		})
		for k = 1, 4 do
			local p = E:Lerp(S, k / 5)
			ring({
				at = Vector3.new(p.X, base.Y + gy((p - base):Dot(fwd)) + 0.2, p.Z),
				r0 = 1,
				r1 = 5,
				life = 0.5,
				color = BIOLUME,
				toColor = LURE,
				h = 0.3,
				t0 = 0.3,
				delay = 0.8 * k / 5,
				ease = "out",
			})
		end
	end)
end

-- ------------------------------------------------------------------ F: Deep Dive

local function dive(c: Ctx)
	local spec = c.spec
	local hitAt = spec.hitAt
	local studs = if spec.dashStuds > 0 then spec.dashStuds else 36
	local plunge = math.max(0.05, hitAt - 0.13)
	local surface = hitAt + 0.12
	local reveal = surface + 0.02
	local mine = c.mine
	-- the body is hidden on every client from the plunge until it surfaces (a late cast hides what is left)
	local hideFrom = plunge - c.late
	local hideTo = reveal - c.late
	if hideTo > 0.02 then
		if hideFrom <= 0 then
			ArtKit.hide(c.model, hideTo)
		else
			FX.after(hideFrom, function()
				ArtKit.hide(c.model, hideTo - hideFrom)
			end)
		end
	end
	-- where it goes: the blink's own rule (MovementController.blink: along the aim, 2 short of a wall)
	local fwd = ArtKit.basis(c)
	local from: Vector3? = nil
	local to: Vector3? = nil
	local function route(): (Vector3?, Vector3?)
		local r = ArtKit.root(c)
		if not r then
			return nil, nil
		end
		if from and to then
			return from, to
		end
		local p = r.Position
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		params.FilterDescendantsInstances = { c.model }
		params.RespectCanCollide = true
		local wall = workspace:Raycast(p, fwd * studs, params)
		local q = p + fwd * (if wall then math.max(0, wall.Distance - 2) else studs)
		from, to = p, q
		return p, q
	end
	-- anticipation: a black pool opens under the feet, water climbs the body, specks swirl in
	ArtKit.cue(c, 0, function()
		local a, _ = route()
		if not a or not ArtKit.seen(c, a) then
			return
		end
		local g = ArtKit.ground(c, a)
		pool(c, g, 5, 2.4)
		every(c, plunge, 0.03, function()
			suck(g.pos + UP * 1.5, 1, 4)
		end)
		local life = math.max(0.1, plunge - 0.02)
		for k = 0, 1 do
			deep({
				path = function(e, u)
					local q = math.clamp(e / life, 0, 1)
					local ang = u * math.pi * 3 + e * 14 + k * math.pi
					local rr = 1.4 + 0.3 * u
					local y = -0.2 + (1 - u) * 5.2 * q
					return g.pos + Vector3.new(math.cos(ang) * rr, y, math.sin(ang) * rr)
				end,
				width = function(e)
					return 1.0 * math.clamp(e / 0.05, 0.3, 1)
				end,
				life = life,
				thin = "far",
				fall = false,
				ignore = c.model,
				full = mine,
			})
		end
	end)
	-- the plunge
	ArtKit.cue(c, plunge, function()
		local a, _ = route()
		if not a or not ArtKit.seen(c, a) then
			return
		end
		local g = ArtKit.ground(c, a)
		waterRing(g, 6, 0.6, 0.2, 1.3, c.model, mine)
		jets(g.pos + UP * 0.5, ArtKit.n(c, 3, a, 1), 5, 0.9, 0.4, c.model, mine)
		drops(g.pos + UP, UP, 24, ArtKit.n(c, 14, a, 4), 0.6, 0.55, c.model)
		ring({
			at = g.pos + g.normal * 0.2,
			up = g.normal,
			r0 = 1,
			r1 = 6.5,
			life = 0.36,
			color = BIOLUME,
			toColor = LURE,
			h = 0.4,
		})
		flare(g.pos + UP * 0.8, 3.2, 0.25, false)
		ArtKit.punch(c, a, "light")
	end)
	-- the streak under the ground: a black body racing the route with its back breaking the surface, a glowing wake
	ArtKit.cue(c, hitAt - 0.01, function()
		local a, b = route()
		if not a or not b or not (ArtKit.seen(c, a) or ArtKit.seen(c, b)) then
			return
		end
		local ga = ArtKit.ground(c, a)
		local gb = ArtKit.ground(c, b)
		local p0 = ga.pos
		local p1 = gb.pos
		local span = p1 - p0
		local len = span.Magnitude
		local dir = unit(Vector3.new(span.X, 0, span.Z), fwd)
		local run = 0.12
		-- a glowing fin slicing along the ground over it, like something huge swimming just under the surface
		local fin = carrier()
		fin.CFrame = CFrame.new(p0)
		deep({
			update = function(e)
				local head = math.clamp(e / run, 0, 1) * len
				fin.CFrame = CFrame.new(p0 + dir * head + UP * 1.1)
			end,
			path = function(e, u)
				local head = math.clamp(e / run, 0, 1) * len
				local s = head - u * 11
				local k = math.clamp(s / math.max(len, 1), 0, 1)
				local under = if s <= 0 or s >= len then -1.8 else 0
				local hump = math.sin(math.pi * math.clamp(1 - u, 0, 1)) * 1.5
				return p0:Lerp(p1, k) + UP * (0.2 + hump + under)
			end,
			width = function(e)
				return 3 * math.clamp(e / 0.03, 0.5, 1)
			end,
			life = run + 0.1,
			thin = "far",
			fall = false,
			ignore = c.model,
			full = mine,
		})
		FX.mesh(has("ak_horn", "shard"), {
			cf = ArtKit.along(Vector3.new(0, 1.2, 0), (UP - dir * 0.7).Unit),
			size = Vector3.new(1.4, 3.6, 1.4),
			color = PALE,
			toColor = BIOLUME,
			t = 0,
			toT = 1,
			fadeAt = 0.75,
			life = run + 0.08,
			follow = fin,
		})
		FX.mesh("ball", {
			cf = CFrame.identity,
			size = Vector3.one * 3.2,
			color = BIOLUME,
			t = 0.7,
			toT = 1,
			fadeAt = 0.75,
			life = run + 0.08,
			follow = fin,
		})
		FX.after(run + 0.3, function()
			fin:Destroy()
		end)
		local steps = math.max(3, math.floor(len / 4))
		local pts = jagged(p0 + UP * 0.12, p1 + UP * 0.12, steps, 0.7)
		glowLine(pts, {
			core = 0.45,
			sheath = 1.25,
			life = 1.4,
			fadeAt = 0.5,
			delay = function(i)
				return run * i / #pts
			end,
		})
		local rings = math.max(2, math.floor(len / 6))
		for k = 1, rings do
			local p = p0 + dir * (len * k / (rings + 1))
			ring({
				at = p + UP * 0.2,
				r0 = 0.8,
				r1 = 4.2,
				life = 0.45,
				color = BIOLUME,
				toColor = LURE,
				h = 0.3,
				t0 = 0.2,
				delay = run * k / (rings + 1),
				ease = "out",
			})
			FX.after(run * k / (rings + 1), function()
				WaterFX.wet(p, UP, 3.5, 3)
				drops(p + UP * 0.5, UP + dir * 0.5, 14, ArtKit.n(c, 3, p, 1), 0.5, 0.5, c.model)
			end)
		end
	end)
	-- the surfacing: a geyser bursts out where it lands
	ArtKit.cue(c, surface, function()
		local _, b = route()
		if not b or not ArtKit.seen(c, b) then
			return
		end
		local g = ArtKit.ground(c, b)
		local full = mine or FX.detail(b, false) >= 0.5
		geyser(g, 14, 3.8, 0.75, c.model, full)
		waterRing(g, 1.5, 10, 0.5, 1.4, c.model, full)
		jets(g.pos + UP * 1.5, ArtKit.n(c, 4, b, 2), 8, 1.2, 0.55, c.model, full)
		splash(g.pos, g.normal, 5.4)
		drops(g.pos + UP * 1.5, UP, 34, ArtKit.n(c, 24, b, 6), 0.65, 0.5, c.model)
		flare(g.pos + UP * 2.2, 7, 0.34)
		hoop({ at = g.pos + g.normal * 0.4, axis = g.normal, r0 = 1, r1 = 11, life = 0.5, w = 0.6 })
		groundRing(g, 1, 12, 0.55, BIOLUME)
		specks(g.pos + UP * 2, ArtKit.n(c, 12, b, 3), 2.5, nil, 1.2, 0.5)
		ArtKit.punch(c, b, "skill", BIOLUME)
		pool(c, g, 5.5, 2.2)
		murk(g.pos + UP * 1.5, ArtKit.n(c, 3, b, 1), 1.6)
	end)
end

-- ------------------------------------------------------------------ the M1 chain (the water clips)

-- side: where the bite lands across the view (-1 left of the head, +1 right: from behind, a hit straight ahead hides
-- behind the body)
type M1Def = { parts: { string }, from: number, w: number, size: number, side: number }
local M1: { M1Def } = {
	{ parts = { "LeftHand" }, from = 1 / 30, w = 1.0, size = 6, side = -1 },
	{ parts = { "RightHand" }, from = 1 / 30, w = 1.05, size = 6.2, side = 1 },
	{ parts = { "RightHand" }, from = 1 / 30, w = 1.05, size = 6.5, side = -1 },
	{ parts = { "LeftHand", "RightHand" }, from = 3 / 30, w = 1.05, size = 10, side = 0 },
}

-- Black water pouring off the striking hand along its whole swing, specks shed off it.
local function handTrail(c: Ctx, partName: string, from: number, to: number, w: number)
	local part = ArtKit.part(c, partName)
	if not part then
		return
	end
	local start = math.max(from, c.late)
	if start >= to then
		return
	end
	ArtKit.cue(c, start, function()
		if FX.detail(part.Position, c.mine) < 0.5 then
			return
		end
		local tr = FX.track(part, nil, 0.5)
		local span = to - start
		local len, linger = 0.16, 0.16
		deep({
			update = function(e)
				if e <= span then
					tr.record()
				end
			end,
			path = function(e, u)
				local over = math.max(0, e - span)
				local k = math.min(1, over / linger)
				return tr.at(over + u * math.min(len, e) * (1 - 0.6 * k))
			end,
			width = function(e)
				return w * math.clamp(e / 0.04, 0.35, 1)
			end,
			life = span + linger * 0.6,
			thin = "far",
			ignore = c.model,
			full = c.mine,
		})
		every(c, span, 0.025, function()
			if part.Parent then
				specks(part.Position, 1, 0.3, nil, 0.45, 0.34)
			end
		end)
	end)
end

local function m1(c: Ctx)
	local spec = c.spec
	local idx = math.clamp(spec.index, 1, #M1)
	local m = M1[idx]
	local hit = spec.hitAt
	local big = idx == #M1
	for _, name in m.parts do
		handTrail(c, name, m.from, hit + 0.05, m.w)
	end
	-- a whip of black water flung from the shoulder out to where the bite lands, bowing out to the side (from behind,
	-- the hand's own trail is mostly hidden by the body; this arc is what reads as the swing)
	if idx ~= 3 then
		ArtKit.cue(c, math.max(0, hit - 0.08), function()
			local r = ArtKit.root(c)
			if not r then
				return
			end
			local fwd, right = ArtKit.basis(c)
			local chest = ArtKit.chest(c)
			if not ArtKit.seen(c, chest) or FX.detail(chest, c.mine) < 0.5 then
				return
			end
			local sides: { number } = if m.side == 0 then { -1, 1 } else { m.side }
			for _, sd in sides do
				local dst = if m.side == 0
					then chest + fwd * 7 + UP * 1.7 + right * (sd * 1.5)
					else chest + fwd * 5.4 + right * (if sd < 0 then -4 else 2.4) + UP
				local a = chest + right * (sd * 1.1) + UP * 0.5
				local b = a + right * (sd * 2.6) + fwd * 1.2 + UP * 0.6
				local cc = dst + right * (sd * 2) - fwd * 0.8
				deep({
					path = function(e, u)
						local k = math.clamp(e / 0.08, 0, 1)
						local t = math.clamp(k - u * 0.65, 0, 1)
						return bezier(a, b, cc, dst, t) - UP * (2 * math.max(0, e - 0.08) ^ 2)
					end,
					width = function(e)
						return 1.1 * math.clamp(e / 0.03, 0.4, 1)
					end,
					life = 0.24,
					thin = "far",
					ignore = c.model,
					full = c.mine,
				})
			end
		end)
	end
	ArtKit.cue(c, hit, function()
		local r = ArtKit.root(c)
		if not r then
			return
		end
		local fwd = ArtKit.basis(c)
		local chest = ArtKit.chest(c)
		if not ArtKit.seen(c, chest) then
			return
		end
		-- where it lands: out past the striking hand, beside the head where the camera behind sees it (both palms:
		-- further out and up, past the body's outline)
		local _, right = ArtKit.basis(c)
		-- (the camera sits behind and to the right: a point 1.8 left of the line projected right onto the head, so the
		-- left hand's bite goes 4 out to the left and the right hand's 2.4 to the right)
		local contact = if big
			then chest + fwd * 7 + UP * 1.7
			else chest + fwd * 5.4 + right * (if m.side < 0 then -4 else 2.4) + UP * 1
		local face = toCam(contact, -fwd)
		if idx == 3 then
			-- the palm's sweep flings a sheet of black water across the front, right to left
			local center = chest + fwd * 0.8
			local sweep = 0.14
			local basis = CFrame.lookAt(center, center + fwd)
			local function at(e: number, u: number): Vector3
				local k = math.clamp(e / sweep, 0, 1)
				local head = 70 - 155 * (1 - (1 - k) ^ 2)
				local tail = head + 70 * math.clamp(e / 0.07, 0.15, 1)
				local a = math.rad(head + (tail - head) * u)
				local rad = (3 + 4 * k) * (1 - 0.25 * u)
				return basis:PointToWorldSpace(
					Vector3.new(math.sin(a) * rad, -1.5 * e * e, -math.cos(a) * rad)
				)
			end
			deep({
				path = at,
				width = function(e)
					return 1.9 * math.clamp(e / 0.04, 0.4, 1)
				end,
				life = 0.22,
				thin = "far",
				ignore = c.model,
				full = c.mine,
			})
			local pts: { Vector3 } = {}
			for k = 0, 8 do
				table.insert(pts, at(sweep * k / 8, 0) + UP * 0.4)
			end
			glowLine(pts, {
				core = 0.4,
				sheath = 1.1,
				life = 0.5,
				fadeAt = 0.45,
				delay = function(k)
					return sweep * k / 8
				end,
			})
			contact = at(sweep, 0)
		end
		bite(contact, face, m.size, if big then 0.32 else 0.24)
		flare(contact, if big then 5 else 3.2, if big then 0.32 else 0.24, big)
		if big then
			splash(contact - UP * 0.5, unit(fwd * 0.6 + UP, UP), 3.4, 9)
		end
		hoop({
			at = contact,
			axis = face,
			r0 = 0.8,
			r1 = if big then 7 else 3.8,
			life = if big then 0.34 else 0.26,
			w = if big then 0.5 else 0.32,
			n = if big then 16 else 10,
		})
		drops(
			contact,
			fwd + UP * 0.35,
			22,
			ArtKit.n(c, if big then 16 else 8, contact, 3),
			0.5,
			0.6,
			c.model
		)
		if big then
			implode(contact, 5.5, 0.06, face)
			FX.after(0.06, function()
				pressure(contact, 1, 8, 0.32)
				jets(contact, ArtKit.n(c, 3, contact, 1), 6, 0.9, 0.45, c.model, c.mine)
				specks(contact, ArtKit.n(c, 10, contact, 3), 2, nil, 0.9, 0.48)
				local g = ArtKit.ground(c, contact)
				splash(g.pos, g.normal, 3.5)
				murk(contact - UP, ArtKit.n(c, 2, contact, 1), 1.3)
			end)
			ArtKit.punch(c, contact, "skill", BIOLUME)
		else
			ArtKit.punch(c, contact, "light")
		end
	end)
end

-- ------------------------------------------------------------------ hits, effects, the module

local SCALE: { [string]: number } = { light = 1, heavy = 1.5, finisher = 1.7, ultimate = 2.3 }

-- A hit Abyss landed on `victim`: a bite snaps shut on the body, black water bursts off it; heavier hits wrap it in
-- black water (the deep grabbing it); the ultimate's throw a hoop of light and ink round it.
local function hit(victim: Model, _spec: ArtKit.Spec?, at: Vector3, mine: boolean, tier: string)
	local me = Players.LocalPlayer.Character
	local own = mine or victim == me
	local detail = FX.detail(at, own)
	if detail <= 0 then
		return
	end
	local prev = FX.others
	local ok, err = pcall(function()
		FX.others = not own
		local k = SCALE[tier] or 1.4
		local face = toCam(at, UP)
		local flatFace = unit(ArtKit.flat(face), Vector3.zAxis)
		bite(at, flatFace, 2.8 * k, 0.2 + 0.05 * k)
		flare(at, 2.3 * k, 0.28, k >= 2)
		jets(
			at,
			if k >= 2 then 4 elseif k >= 1.5 then 3 else 2,
			3 + 1.6 * k,
			0.45 + 0.25 * k,
			0.4,
			victim,
			own,
			0.6
		)
		drops(
			at,
			UP + flatFace * 0.3,
			18 + 4 * k,
			FX.count(math.floor(6 * k), detail, 2),
			0.5,
			0.8,
			victim
		)
		ring({
			at = at - UP * 0.4,
			r0 = 0.8,
			r1 = 2.6 * k,
			life = 0.3,
			color = BIOLUME,
			toColor = LURE,
			h = 0.35,
			t0 = 0.1,
		})
		if k >= 1.5 then
			wrap(victim, if k >= 2 then 3 else 2, 0.45, 0.75 + 0.15 * k)
			specks(at, FX.count(math.floor(6 * k), detail, 2), 1.5, nil, 1, 0.45)
			local g = FX.ground(at, victim)
			WaterFX.wet(g.pos, g.normal, 2.5 * k, 3)
		end
		if k >= 2 then
			-- (a pressure sphere here read as the victim trapped in a bubble)
			hoop({ at = at, axis = face, r0 = 1, r1 = 7, life = 0.36, w = 0.45, n = 14 })
			murk(at, FX.count(2, detail, 1), 1.4)
		end
	end)
	FX.others = prev
	if not ok then
		report("hit", err)
	end
end

-- The server's effects for Abyss: Deep Dive's blink is drawn by the cast on every client (the dive, the hide, the
-- surfacing), so it only claims it here (the generic burst would draw over it).
local function effect(id: string, _at: Vector3, _target: Instance?): boolean
	return id == "blink"
end

local function cast(c: Ctx)
	local ok, err = pcall(function()
		local id = c.spec.id
		if id == "abyssal_slash" then
			slash(c)
		elseif id == "pressure_orb" then
			orbCast(c)
		elseif id == "undertow_lock" then
			undertow(c)
		elseif id == "leviathans_maw" then
			maw(c)
		elseif id == "deep_dive" then
			dive(c)
		end
	end)
	if not ok then
		report("cast", err)
	end
end

local function strike(c: Ctx)
	xpcall(m1, function(err)
		report("m1", err)
	end, c)
end

local function flight(
	move: string,
	d: number,
	p: BasePart,
	_pal: Palette,
	mine: boolean,
	others: boolean
): ((Vector3, boolean?, number?) -> (), () -> ())
	if move == "pressure_orb" then
		local ok, impact, stop = pcall(orbFlight, d, p, mine, others)
		if ok then
			return impact, stop
		end
		report("flight", impact)
	end
	return function() end, function() end
end

local Abyss: ArtsRegistry.ArtModule = {
	cast = cast,
	m1 = strike,
	flies = { pressure_orb = true },
	flight = flight,
	effect = effect,
	hit = hit,
}

return Abyss
