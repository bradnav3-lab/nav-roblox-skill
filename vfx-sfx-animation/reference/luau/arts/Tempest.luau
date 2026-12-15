--!strict
-- Tempest: the storm at sea (the Arts overhaul, 2026-11-08). The brief is docs/ARTS_OVERHAUL.md; this Art's design,
-- the beats for the sound lead and the captures are in docs/arts/tempest.md. The owner rejected the old look
-- (PowerFX2b's tempest: Tide's clear tubes recoloured, Cloud's smoke cloud, Lightning's bolts, each move a 0.3 s blink).
--
-- Tempest is a weather system, not a spell. Every move runs four beats:
--   rumble  the light dims slate-green, foam wind arcs whip round the caster, spray spirals in, static crackles, a
--           storm cloud forms over the target and flickers inside
--   flash   lightning falls out of Tempest's own clouds (stepped leaders with branches and twigs, restriking: this
--           file's own path code, cold blue-white), the ground lit for a moment
--   crash   dark storm sea (WaterFX glass, never candy blue) led by glowing white foam: blades, waterspouts, an
--           eyewall, a typhoon funnel; everything turns counter-clockwise seen from above
--   rain    the storm stays: rain slanting in on the wind with ripples on the soaked ground, "spider" lightning
--           crawling across the wet patches, mist, the cloud drifting apart
-- Its pieces: near-black 3D cumulus (ak_cloud in SmoothPlastic, lit from inside by flashing to Neon), storm-sea glass
-- (WaterFX bodies and crowns, ak_blade, ak_funnel), foam (ak_slash, ak_torus, ak_helix in white Neon), lightning
-- (Neon cylinders), rain (Neon streaks). Everything is on effect time, drawn as the caster's, scaled by distance and
-- quality. Tickers and water paths never error (an error there would stop every effect in FX), and each move is
-- pcalled so a bad cast can't break casting.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ArtKit = require(script.Parent.Parent.ArtKit)
local ArtsRegistry = require(script.Parent.Parent.ArtsRegistry)
local FX = require(script.Parent.Parent.FX)
local T = require(script.Parent.Parent.FXTemplates)
local WaterFX = require(script.Parent.Parent.WaterFX)

type Ctx = ArtKit.Ctx
type Spec = ArtKit.Spec
type Ground = FX.Ground

-- ------------------------------------------------------------------ the palette (docs/arts/tempest.md 1)

local WHITE = Color3.new(1, 1, 1)
local BOLT = Color3.fromHex("#A8E4FF") -- lightning's sheath: cold electric blue-white
local BOLT_GLOW = Color3.fromHex("#4C9DFF") -- the halo, the light inside clouds, the body charge
local SEA = Color3.fromHex("#2F6E7C") -- storm water: dark green-grey slate
local SEA_DEEP = Color3.fromHex("#173840") -- troughs, the inner funnel
local FOAM = Color3.fromHex("#E4F2EE") -- foam crests and spume
local SPRAY = Color3.fromHex("#BFD6DA") -- flying spray, curtains, mist
local RAIN = Color3.fromHex("#9DB8C6") -- rain streaks
local CLOUD = Color3.fromHex("#2A333B") -- storm cloud bodies
local CLOUD_LIT = Color3.fromHex("#5E7486") -- cloud wisps
local DIM = Color3.fromHex("#6F8C99") -- the world's tint under the storm
local EYE = Color3.fromHex("#DDEBFF") -- the light through the eye

local NEON = Enum.Material.Neon
local GLASS = Enum.Material.Glass
local PLASTIC = Enum.Material.SmoothPlastic
local UP = Vector3.yAxis
local TAU = math.pi * 2

-- ------------------------------------------------------------------ small helpers

-- an Art kit piece when it's loaded, else a main-kit stand-in (never the Neon ball placeholder)
local function kit(name: string, fallback: string): string
	return if ArtKit.has(name) then name else fallback
end

local function n(c: Ctx, count: number, at: Vector3, min: number?): number
	return ArtKit.n(c, count, at, min)
end

local function seen(c: Ctx, at: Vector3): boolean
	return ArtKit.seen(c, at)
end

local function rnd(a: number, b: number): number
	return a + (b - a) * math.random()
end

local function randomUnit(): Vector3
	local v = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5)
	return if v.Magnitude > 1e-3 then v.Unit else UP
end

local function randomFlat(): Vector3
	local a = math.random() * TAU
	return Vector3.new(math.cos(a), 0, math.sin(a))
end

-- a point at angle a (radians, counter-clockwise seen from above: the way Tempest's storms turn) on the circle of
-- radius r round p
local function around(p: Vector3, r: number, a: number): Vector3
	return p + Vector3.new(math.cos(a) * r, 0, -math.sin(a) * r)
end

-- a CFrame at p with +X along d (Roblox cylinders run along X), never quite vertical (lookAt can't face straight up)
local function alongX(p: Vector3, d: Vector3): CFrame
	local u = if d.Magnitude > 1e-4 then d.Unit else Vector3.xAxis
	if math.abs(u.Y) > 0.998 then
		u = (u + Vector3.new(0.03, 0, 0.02)).Unit
	end
	return CFrame.lookAt(p, p + u) * CFrame.Angles(0, math.pi / 2, 0)
end

-- A per-frame ticker drawn as the caster's that can never take FX down: an error stops it (and is warned) instead
-- of erroring every frame inside FX's step.
local function tick(c: Ctx, life: number, fn: (e: number) -> ()): FX.TickHandle
	local box: { h: FX.TickHandle?, dead: boolean } = { h = nil, dead = false }
	local h = ArtKit.tickAs(c, life, function(e)
		if box.dead then
			return
		end
		local ok, err = pcall(fn :: any, e)
		if not ok then
			box.dead = true
			warn(`[Tempest] {err}`)
			local hh = box.h
			if hh then
				hh.stop()
			end
		end
	end)
	box.h = h
	return h
end

-- fn(e) about every `step` seconds for `life` (less often on low graphics)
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

-- Like ArtKit.cue, for long-lived pieces (a wall, a funnel, a ride): a cast that arrives late (someone else's) still
-- gets what's left of them. fn gets how much of the piece's life is already over.
local function hold(c: Ctx, t: number, life: number, fn: (skip: number) -> ())
	local due = t - c.late
	if due + life <= 0.1 then
		return
	end
	local others = not c.mine
	FX.after(math.max(0, due), function()
		local prev = FX.others
		FX.others = others
		fn(math.max(0, -due))
		FX.others = prev
	end)
end

-- An invisible anchored part kit pieces can follow (FX.mesh follow): turning it turns everything on it (a storm
-- wheel, the eyewall's foam). Gone after `life`.
local function carrier(cf: CFrame, life: number): BasePart
	local p = Instance.new("Part")
	p.Name = "EB_StormCarrier"
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Transparency = 1
	p.Size = Vector3.new(0.2, 0.2, 0.2)
	p.CFrame = cf
	p.Parent = FX.folder()
	FX.after(life, function()
		p:Destroy()
	end)
	return p
end

-- ------------------------------------------------------------------ the screen

-- how strongly this client feels a beat at `at`: the caster fully, anyone else less with the camera's distance
local function feel(c: Ctx, at: Vector3, reach: number): number
	if c.mine then
		return 1
	end
	local cam = workspace.CurrentCamera
	if not cam then
		return 0
	end
	local d = (cam.CFrame.Position - at).Magnitude
	return math.clamp(1 - (d - 25) / math.max(reach - 25, 1), 0, 1)
end

-- A lightning flash: the ground lit cold blue-white for a moment, and for anyone close the screen flashes and the
-- bloom flares (k 0..1).
local function thunder(c: Ctx, at: Vector3, k: number, range: number?)
	if not seen(c, at) then
		return
	end
	ArtKit.light(at, BOLT, math.min(range or 28, 30), 1.4 + 0.9 * k, 0.12 + 0.1 * k)
	-- (no bloom of its own: the punch raises it, and more washed sunlit sand out to cream in the first check)
	local f = feel(c, at, 100) * k
	if f > 0.05 then
		FX.flash(EYE, 0.24 * f, 0.18)
	end
end

-- a white-hot flash core cooling to the bolt's blue with a soft halo (no light: thunder owns the few lights)
local function core(c: Ctx, at: Vector3, size: number, life: number?)
	if not seen(c, at) then
		return
	end
	local l = life or 0.22
	FX.mesh("ball", {
		cf = CFrame.new(at),
		size = Vector3.one * size * 0.3,
		toSize = Vector3.one * size,
		color = WHITE,
		toColor = BOLT,
		t = 0,
		toT = 1,
		fadeAt = 0.25,
		life = l,
		ease = "expo",
	})
	FX.mesh("ball", {
		cf = CFrame.new(at),
		size = Vector3.one * size * 0.6,
		toSize = Vector3.one * size * 1.8,
		color = BOLT_GLOW,
		t = 0.62,
		toT = 1,
		life = l * 1.5,
		ease = "out",
	})
end

-- The light goes slate-green under Tempest's storms (every move: the bolts and foam pop against it). ArtKit.dim
-- pulls the caster's view too, which only an ultimate wants, so the skills dim the world here (the caster and anyone
-- close, like ArtKit.dim).
local function storm(c: Ctx, strength: number, secs: number)
	local cam = workspace.CurrentCamera
	local r = ArtKit.root(c)
	if c.mine or (cam and r and (cam.CFrame.Position - r.Position).Magnitude < 90) then
		FX.dim(DIM, strength, 0.3, math.max(0, secs), 0.9)
	end
end

-- ------------------------------------------------------------------ lightning (Tempest's own: it falls from the sky)

-- A stepped leader from a to b: a random walk sideways along the straight line pinned at both ends (a Brownian
-- bridge), so it kinks at every step and still lands where it aims; now and then a hard kink.
local function leader(a: Vector3, b: Vector3, steps: number, jag: number): { Vector3 }
	local d = b - a
	local len = d.Magnitude
	if len < 1e-3 or steps < 2 then
		return { a, b }
	end
	local dir = d / len
	local side = dir:Cross(UP)
	if side.Magnitude < 1e-3 then
		side = dir:Cross(Vector3.xAxis)
	end
	side = side.Unit
	local lift = dir:Cross(side).Unit
	local walk: { Vector2 } = table.create(steps + 1, Vector2.zero)
	local acc = Vector2.zero
	local step = len / steps
	for i = 2, steps + 1 do
		local kick = jag * step * (if math.random() < 0.22 then 2.3 else 1)
		acc += Vector2.new((math.random() * 2 - 1) * kick, (math.random() * 2 - 1) * kick * 0.75)
		walk[i] = acc
	end
	local last = walk[steps + 1]
	local pts: { Vector3 } = table.create(steps + 1, a)
	for i = 0, steps do
		local jitter = if i > 0 and i < steps then (math.random() - 0.5) * 0.45 else 0
		local u = (i + jitter) / steps
		local o = walk[i + 1] - last * (i / steps)
		pts[i + 1] = a + d * u + side * o.X + lift * o.Y
	end
	return pts
end

-- one straight piece of a bolt: a Neon cylinder that fades over its life
local function seg(
	p: Vector3,
	q: Vector3,
	w: number,
	color: Color3,
	t0: number,
	life: number,
	delay: number
)
	local d = q - p
	local len = d.Magnitude
	if len < 1e-3 then
		return
	end
	FX.mesh("cylinder", {
		cf = alongX((p + q) / 2, d),
		size = Vector3.new(len + w * 0.7, w, w),
		color = color,
		material = NEON,
		t = t0,
		toT = 1,
		fadeAt = 0.35,
		life = life,
		delay = if delay > 0 then delay else nil,
	})
end

-- the main channel: a white core in a blue sheath and a wide soft halo (the first quick check: with a faint sheath
-- they read as thin white sticks)
local function channel(pts: { Vector3 }, w: number, life: number, delay: number, glow: boolean)
	for i = 1, #pts - 1 do
		local p, q = pts[i], pts[i + 1]
		seg(p, q, w, WHITE, 0, life, delay)
		seg(p, q, w * 2.3, BOLT, 0.22, life, delay)
		if glow then
			seg(p, q, w * 4.8, BOLT_GLOW, 0.6, life * 0.85, delay)
		end
	end
end

-- a branch off the channel, thinning out, sometimes forking again (a twig)
local function fork(
	from: Vector3,
	dir: Vector3,
	len: number,
	w: number,
	life: number,
	delay: number,
	depth: number
)
	local pts = leader(from, from + dir * len, math.clamp(math.floor(len / 2.2), 3, 6), 0.42)
	local count = #pts - 1
	for i = 1, count do
		local taper = 1 - 0.55 * (i - 1) / math.max(count, 1)
		seg(pts[i], pts[i + 1], w * taper, WHITE, 0.08, life, delay)
		seg(pts[i], pts[i + 1], w * 2.3 * taper, BOLT, 0.5, life * 0.9, delay)
	end
	if depth > 0 and count > 2 and math.random() < 0.55 then
		local i = math.random(2, count)
		fork(
			pts[i],
			(dir + randomUnit() * 0.9).Unit,
			len * 0.45,
			w * 0.6,
			life * 0.85,
			delay,
			depth - 1
		)
	end
end

type BoltOpts = {
	w: number, -- the white core's thickness (the sheath is 2.5x, the halo 5.5x)
	life: number?, -- default 0.26
	flick: number?, -- strikes over the life, each down a new path (default 2: lightning restrikes)
	branches: number?, -- forks off the main channel on the first strike (half on the restrikes)
	glow: boolean?, -- the wide halo (big bolts)
	jag: number?, -- sideways kink as a share of each step (default 0.34)
	delay: number?,
	steps: number?,
}

-- Lightning from a to b.
local function bolt(c: Ctx, a: Vector3, b: Vector3, o: BoltOpts)
	if not (seen(c, a) or seen(c, b)) then
		return
	end
	local flick = math.max(1, o.flick or 2)
	local life = o.life or 0.26
	local each = life / flick
	local len = (b - a).Magnitude
	local steps = o.steps or math.clamp(math.floor(len / 2.8), 4, 13)
	local main = if len > 1e-3 then (b - a) / len else -UP
	local det = FX.detail(b, c.mine)
	for k = 0, flick - 1 do
		local delay = (o.delay or 0) + each * k * 0.85
		local pts = leader(a, b, steps, o.jag or 0.34)
		local w = o.w * (if k == 0 then 1 else 0.8)
		local glow = if o.glow == nil then o.w >= 0.3 else o.glow
		channel(pts, w, each * 1.45, delay, glow and (k == 0 or det >= 1))
		local nb = o.branches or 0
		if k > 0 then
			nb = math.floor(nb / 2)
		end
		if nb > 0 then
			nb = FX.count(nb, det, 1)
		end
		for _ = 1, nb do
			local i = math.random(2, math.max(2, #pts - 2))
			local out = (main + randomUnit() * 1.15).Unit
			fork(pts[i], out, len * rnd(0.16, 0.36), w * 0.5, each * 1.25, delay, 1)
		end
	end
end

-- Lightning crawling across wet ground from p (on a surface with normal `nrm`): a few jagged steps along the ground,
-- drawn one after another so it runs out, thinning as it goes.
local function crawl(
	p: Vector3,
	nrm: Vector3,
	dir: Vector3,
	len: number,
	w: number,
	life: number,
	delay: number
)
	local heading = dir - nrm * nrm:Dot(dir)
	if heading.Magnitude < 1e-3 then
		heading = nrm:Cross(Vector3.xAxis)
	end
	heading = heading.Unit
	local steps = math.clamp(math.floor(len / 1.1), 3, 7)
	local stepLen = len / steps
	local cur = p + nrm * 0.2
	for i = 1, steps do
		local side = heading:Cross(nrm).Unit
		heading = (heading + side * (math.random() * 2 - 1) * 0.85).Unit
		heading = heading - nrm * nrm:Dot(heading)
		heading = if heading.Magnitude > 1e-3 then heading.Unit else side
		local q = cur + heading * stepLen * rnd(0.7, 1.3) + nrm * (math.random() * 0.25)
		q = Vector3.new(q.X, math.max(q.Y, p.Y + 0.12), q.Z)
		local dl = delay + (i - 1) * 0.016
		local taper = 1 - 0.5 * (i - 1) / steps
		seg(cur, q, w * taper, WHITE, 0.05, life, dl)
		seg(cur, q, w * 2.6 * taper, BOLT, 0.48, life * 0.9, dl)
		cur = q
	end
end

-- "spider" lightning: arcs racing out across the wet ground in every direction from g
local function spider(
	c: Ctx,
	g: Ground,
	count: number,
	reach: number,
	w: number,
	life: number,
	delay: number?
)
	if not seen(c, g.pos) then
		return
	end
	local k = n(c, count, g.pos, 2)
	local a0 = math.random() * TAU
	for i = 1, k do
		local a = a0 + (i / k) * TAU + (math.random() - 0.5) * 0.6
		crawl(
			g.pos,
			g.normal,
			Vector3.new(math.cos(a), 0, math.sin(a)),
			reach * rnd(0.55, 1),
			w,
			life,
			(delay or 0) + math.random() * 0.05
		)
	end
end

-- where lightning lands: a pool of blue light on the ground that sinks back to the wet dark, the white-hot flash at
-- its foot, spider arcs racing out
local function strike(c: Ctx, g: Ground, size: number)
	if not seen(c, g.pos) then
		return
	end
	FX.mesh(kit("ak_ripple", "ring"), {
		cf = FX.onGround(g, math.random() * 6) * CFrame.new(0, 0.12, 0),
		size = Vector3.new(size * 0.35, 0.12, size * 0.35),
		toSize = Vector3.new(size, 0.08, size),
		color = BOLT,
		toColor = BOLT_GLOW,
		material = NEON,
		t = 0.08,
		toT = 1,
		fadeAt = 0.25,
		life = 0.4,
		ease = "expo",
	})
	core(c, g.pos + g.normal * 0.8, size * 0.42, 0.24)
	spider(c, g, math.clamp(math.floor(size * 0.55), 3, 7), size * 0.7, 0.16 + size * 0.006, 0.24)
end

-- static: short arcs snapping off a point (a charged hand)
local function crackle(c: Ctx, at: Vector3, r: number, count: number, w: number, life: number)
	if not seen(c, at) then
		return
	end
	for _ = 1, n(c, count, at, 1) do
		local a = at + randomUnit() * r * 0.25
		local pts = leader(a, a + randomUnit() * r, 3, 0.55)
		for i = 1, #pts - 1 do
			seg(pts[i], pts[i + 1], w, WHITE, 0.05, life, 0)
			seg(pts[i], pts[i + 1], w * 2.4, BOLT, 0.5, life, 0)
		end
	end
end

local BODY = {
	"Head",
	"UpperTorso",
	"LowerTorso",
	"LeftHand",
	"RightHand",
	"LeftLowerArm",
	"RightLowerArm",
	"LeftUpperLeg",
	"RightUpperLeg",
	"LeftFoot",
	"RightFoot",
}

-- static crawling over a body: arcs from one part to another (a fighter soaked and shocked)
local function bodyArcs(c: Ctx, model: Model, count: number, w: number, life: number)
	local r = FX.rootOf(model)
	if not r or not seen(c, r.Position) then
		return
	end
	for _ = 1, count do
		local pa = FX.partOf(model, BODY[math.random(#BODY)])
		local pb = FX.partOf(model, BODY[math.random(#BODY)])
		if pa and pb and pa ~= pb then
			local pts =
				leader(pa.Position + randomUnit() * 0.3, pb.Position + randomUnit() * 0.3, 4, 0.5)
			for i = 1, #pts - 1 do
				seg(pts[i], pts[i + 1], w, WHITE, 0.05, life, 0)
				seg(pts[i], pts[i + 1], w * 2.4, BOLT, 0.45, life, 0)
			end
		end
	end
end

-- ------------------------------------------------------------------ storm water

type SeaOpts = {
	path: (e: number, u: number) -> Vector3,
	width: (e: number) -> number,
	life: number,
	thin: ("far" | "near")?,
	t: number?,
	fall: boolean?,
	update: ((e: number) -> ())?,
	ripple: number?,
	color: Color3?,
}

-- a body of storm sea (WaterFX's bent glass tube): dark slate water with a white foam highlight; it falls and
-- splashes when it ends
local function sea(c: Ctx, o: SeaOpts): WaterFX.Body
	return WaterFX.body({
		path = o.path,
		width = o.width,
		life = o.life,
		color = o.color or SEA,
		highlight = FOAM,
		thin = o.thin,
		t = o.t or 0.2,
		fall = o.fall,
		update = o.update,
		ripple = o.ripple or 0.75,
		ignore = c.model,
		full = c.mine,
	})
end

-- spray: real drops thrown from `at` (one point or several)
local function spray(
	c: Ctx,
	at: Vector3 | { Vector3 },
	dir: Vector3,
	speed: number,
	count: number,
	size: number?,
	spread: number?,
	color: Color3?
)
	local p: Vector3 = if typeof(at) == "Vector3" then at else (at :: { Vector3 })[1]
	if not p or not seen(c, p) then
		return
	end
	WaterFX.drops({
		at = at,
		dir = dir,
		speed = speed,
		count = n(c, count, p, 1),
		size = size or 0.5,
		spread = spread or 0.5,
		color = color or SPRAY,
		ignore = c.model,
	})
end

local function crown(
	c: Ctx,
	at: Vector3,
	up: Vector3,
	scale: number,
	speed: number?,
	frames: number?
)
	if seen(c, at) then
		WaterFX.crown(at, up, scale, SEA, speed, frames)
	end
end

type RingStyle = {
	up: Vector3?,
	height: number?,
	t0: number?,
	fat: boolean?,
	delay: number?,
	color: Color3?,
	spin: number?,
	material: Enum.Material?,
}

-- a ring of foam racing out (or standing across a line with `up`)
local function foamRing(c: Ctx, at: Vector3, r0: number, r1: number, life: number, s: RingStyle?)
	local o: RingStyle = s or {}
	ArtKit.ring(c, {
		at = at,
		up = o.up,
		r0 = r0,
		r1 = r1,
		life = life,
		color = o.color or FOAM,
		toColor = SPRAY,
		height = o.height,
		t0 = o.t0 or 0.1,
		fat = o.fat,
		delay = o.delay,
		spin = o.spin,
		material = o.material,
		ease = "expo",
	})
end

-- A ring racing out over the ground: the ring decal (a bright inner edge fading outward), not a 3D ring: a flat ring
-- past about 20 studs reads as a solid floor (guide 1.1), and the kit's tori read as white plates on the ground in the
-- third check. r is its outer edge.
local function groundRing(
	c: Ctx,
	at: Vector3,
	r0: number,
	r1: number,
	life: number,
	color: Color3?,
	t0: number?,
	glow: number?
)
	if not seen(c, at) then
		return
	end
	FX.mesh("decal", {
		tex = "ring",
		cf = CFrame.new(at + UP * 0.07) * CFrame.Angles(0, math.random() * 6.28, 0),
		size = Vector3.new(r0 * 2.15, 0.05, r0 * 2.15),
		toSize = Vector3.new(r1 * 2.15, 0.05, r1 * 2.15),
		color = color or FOAM,
		toColor = SPRAY,
		glow = glow or 1.15,
		t = t0 or 0.05,
		toT = 1,
		fadeAt = 0.35,
		life = life,
		ease = "expo",
	})
end

-- A waterspout out of the ground at g: a twisting column of storm sea, fat at its head (thin at the top read as a
-- bottle), a spray funnel spinning round it, foam boiling at its foot, drops thrown off its head; it stands `life`
-- and then the water falls back down.
local function spout(c: Ctx, g: Ground, h: number, w: number, life: number, splash: boolean)
	local base, up = g.pos, g.normal
	if not seen(c, base) then
		return
	end
	local a0 = math.random() * TAU
	local rise = 0.2
	sea(c, {
		path = function(e, u)
			local k = math.clamp(e / rise, 0, 1)
			local hh = h * (1 - (1 - k) ^ 3)
			local a = a0 + e * 8 + u * 5
			local r = (0.2 + 0.8 * u) * w * 0.3
			return base + up * (0.15 + u * hh) + Vector3.new(math.cos(a) * r, 0, -math.sin(a) * r)
		end,
		width = function(e)
			return w * (0.5 + 0.5 * math.clamp(e / 0.12, 0, 1))
		end,
		life = life,
		thin = "near",
		ripple = 0.9,
	})
	local fun = kit("ak_funnel", "fx_shell")
	FX.mesh(fun, {
		cf = CFrame.new(base + up * h * 0.08),
		toCF = CFrame.new(base + up * h * 0.52),
		size = Vector3.new(w * 1.2, h * 0.16, w * 1.2),
		toSize = Vector3.new(w * 2.4, h * 1.05, w * 2.4),
		color = SPRAY,
		material = GLASS,
		t = 0.45,
		toT = 1,
		fadeAt = 0.55,
		life = life * 1.05,
		ease = "out",
		spin = 9,
	})
	groundRing(c, base, w * 0.4, w * 2.1, 0.7)
	if splash then
		crown(c, base, up, w * 0.8, 1.2, 10)
	end
	FX.after(rise, function()
		spray(c, base + up * h, up, 12, 9, w * 0.2, 0.95)
	end)
end

-- ------------------------------------------------------------------ crescents (blades of sea, foam edges, wind arcs)

-- The crescent pieces' shapes (art/vfx/build_vfx.py, build_artkit.py), all lying flat with their thickness along Y,
-- for an arc of outer radius 1: depth is the bounding box along the bulge, width across it (tip to tip), offset how
-- far the box's centre (a MeshPart's origin) sits from the arc's centre toward the bulge. The Art kit's pieces bulge
-- toward -Z with their tips along X; the main kit's crescent bulges toward -X with its tips along Z.
type CrescentShape = { depth: number, width: number, offset: number, zBulge: boolean }
local CRESCENTS: { [string]: CrescentShape } = {
	crescent = { depth = 1.174, width = 1.97, offset = 0.413, zBulge = false }, -- 200 degrees, one-sided
	ak_blade = { depth = 0.827, width = 1.97, offset = 0.587, zBulge = true }, -- 160 degrees, thick, a sharp edge
	ak_slash = { depth = 1.342, width = 2.0, offset = 0.329, zBulge = true }, -- 220 degrees, thin, two-sided
}

-- A crescent of arc radius r centred on `center`, bulging toward `bulge`, its face's normal `normal`: the CFrame and
-- Size to draw `name` with (thickness `thick`).
local function arc(
	name: string,
	center: Vector3,
	bulge: Vector3,
	normal: Vector3,
	r: number,
	thick: number
): (CFrame, Vector3)
	local g = CRESCENTS[name] or CRESCENTS.crescent
	local nrm = if normal.Magnitude > 1e-3 then normal.Unit else UP
	local b = bulge - nrm * nrm:Dot(bulge)
	b = if b.Magnitude > 1e-3 then b.Unit else nrm:Cross(Vector3.xAxis).Unit
	local at = center + b * g.offset * r
	if g.zBulge then
		local z = -b
		return CFrame.fromMatrix(at, nrm:Cross(z), nrm, z),
			Vector3.new(g.width * r, thick, g.depth * r)
	end
	local x = -b
	return CFrame.fromMatrix(at, x, nrm, x:Cross(nrm)), Vector3.new(g.depth * r, thick, g.width * r)
end

-- A blade of storm sea: a crescent (ak_blade, dark glass) flying from arc centre c0 to c1, its bulge swinging from b0
-- to b1 (the sweep), led by a glowing foam edge, an electric sheath flashing over it, a ghost of spray behind it.
local function blade(
	c: Ctx,
	c0: Vector3,
	c1: Vector3,
	b0: Vector3,
	b1: Vector3,
	normal: Vector3,
	r0: number,
	r1: number,
	life: number
)
	if not (seen(c, c0) or seen(c, c1)) then
		return
	end
	local body = kit("ak_blade", "crescent")
	local edge = kit("ak_slash", "crescent")
	local f0, s0 = arc(body, c0, b0, normal, r0, 1.4)
	local f1, s1 = arc(body, c1, b1, normal, r1, 1.1)
	FX.mesh(body, {
		cf = f0,
		toCF = f1,
		size = s0,
		toSize = s1,
		color = SEA,
		material = GLASS,
		t = 0.1,
		toT = 1,
		fadeAt = 0.5,
		life = life,
		ease = "expo",
	})
	local e0, es0 = arc(edge, c0, b0, normal, r0 * 1.07, 0.55)
	local e1, es1 = arc(edge, c1, b1, normal, r1 * 1.07, 0.4)
	FX.mesh(edge, {
		cf = e0,
		toCF = e1,
		size = es0,
		toSize = es1,
		color = FOAM,
		material = NEON,
		t = 0.1,
		toT = 1,
		fadeAt = 0.42,
		life = life * 0.85,
		ease = "expo",
	})
	local g0, gs0 = arc(edge, c0, b0, normal, r0 * 1.13, 0.6)
	local g1, gs1 = arc(edge, c1, b1, normal, r1 * 1.13, 0.5)
	FX.mesh(edge, {
		cf = g0,
		toCF = g1,
		size = gs0,
		toSize = gs1,
		color = BOLT,
		material = NEON,
		t = 0.4,
		toT = 1,
		life = life * 0.45,
		ease = "expo",
	})
	FX.mesh(edge, {
		cf = e0,
		toCF = e1,
		size = es0,
		toSize = es1,
		color = SPRAY,
		material = GLASS,
		t = 0.4,
		toT = 1,
		fadeAt = 0.3,
		life = life * 0.9,
		delay = 0.035,
		ease = "expo",
	})
end

-- lightning running along a blade's edge (its arc: centre, bulge, normal, radius)
local function edgeArc(
	c: Ctx,
	center: Vector3,
	bulge: Vector3,
	normal: Vector3,
	r: number,
	w: number
)
	if not seen(c, center) then
		return
	end
	local b = bulge.Unit
	local side = normal:Cross(b)
	side = if side.Magnitude > 1e-3 then side.Unit else Vector3.xAxis
	local pts: { Vector3 } = {}
	for i = 0, 6 do
		local th = math.rad(-75 + 150 * i / 6)
		table.insert(
			pts,
			center + (b * math.cos(th) + side * math.sin(th)) * r + randomUnit() * 0.35
		)
	end
	for i = 1, #pts - 1 do
		local sub = leader(pts[i], pts[i + 1], 2, 0.4)
		for j = 1, #sub - 1 do
			seg(sub[j], sub[j + 1], w, WHITE, 0.05, 0.13, 0.01 * i)
			seg(sub[j], sub[j + 1], w * 2.5, BOLT, 0.45, 0.13, 0.01 * i)
		end
	end
end

-- a thin streak flying from `from` to `to` (spray drawn in, wind)
local function streak(
	from: Vector3,
	to: Vector3,
	w: number,
	len: number,
	color: Color3,
	life: number,
	delay: number?
)
	local d = to - from
	if d.Magnitude < 1e-3 then
		return
	end
	FX.mesh("cylinder", {
		cf = alongX(from, d),
		toCF = alongX(to, d),
		size = Vector3.new(len, w, w),
		toSize = Vector3.new(len * 0.4, w * 0.6, w * 0.6),
		color = color,
		material = NEON,
		t = 0.3,
		toT = 1,
		fadeAt = 0.55,
		life = life,
		ease = "in",
		delay = delay,
	})
end

-- Foam wind arcs whipping round the caster: crescents on a carrier that follows the root and turns faster and
-- faster, each closing from radius r0 to r1 and climbing from h0 to h1 over `life`.
local function windArcs(
	c: Ctx,
	count: number,
	r0: number,
	r1: number,
	h0: number,
	h1: number,
	life: number,
	spin: number
)
	local r = ArtKit.root(c)
	if not r or not seen(c, r.Position) then
		return
	end
	local root = carrier(CFrame.new(r.Position), life + 0.2)
	local state = { a = math.random() * TAU, last = 0 }
	tick(c, life, function(e)
		local dt = math.clamp(e - state.last, 0, 0.1)
		state.last = e
		state.a += dt * spin * (0.6 + 1.2 * e / life)
		local rr = ArtKit.root(c)
		local p = if rr then rr.Position - UP * 2.2 else root.Position
		root.CFrame = CFrame.new(p) * CFrame.Angles(0, state.a, 0)
	end)
	local name = kit("ak_slash", "crescent")
	for i = 1, count do
		local ang = i / count * TAU
		local lift = (i - 1) * 0.7
		local out0 = Vector3.new(math.cos(ang), 0, -math.sin(ang))
		local out1 = Vector3.new(math.cos(ang + 0.5), 0, -math.sin(ang + 0.5))
		local tilt = Vector3.new(0, 1, 0) + out0 * 0.25
		local f0, s0 = arc(name, UP * (h0 + lift), out0, tilt, r0, 0.45)
		local f1, s1 = arc(name, UP * (h1 + lift), out1, tilt, r1, 0.35)
		FX.mesh(name, {
			follow = root,
			cf = f0,
			toCF = f1,
			size = s0,
			toSize = s1,
			color = FOAM,
			material = NEON,
			t = 0.3,
			toT = 1,
			fadeAt = 0.62,
			life = life,
			ease = "inout",
		})
	end
end

-- ------------------------------------------------------------------ clouds (near-black cumulus, lit from inside)

local CLOUD_SHEET: FX.Template = {
	texture = FX.tex("smoke"),
	flip = { grid = 4, mode = Enum.ParticleFlipbookMode.OneShot },
	life = NumberRange.new(1.4, 2.1),
	speed = NumberRange.new(0.4, 1.4),
	size = FX.curve({ 0, 5 }, { 1, 11 }),
	transparency = FX.curve({ 0, 0.7 }, { 0.3, 0.3 }, { 0.75, 0.4 }, { 1, 1 }),
	spread = Vector2.new(60, 60),
	rotation = NumberRange.new(0, 360),
	rotSpeed = NumberRange.new(-8, 8),
	drag = 1,
	light = 0,
	zOffset = -1,
}

type CloudSpot = { r: number, a: number, h: number, s: number }
type CloudOpts = {
	at: () -> Vector3, -- the cloud's centre each frame (it may follow something)
	layout: { CloudSpot }, -- each piece: radius and angle round the centre, height over it, size
	life: number,
	grow: number, -- seconds to billow in
	fade: number, -- seconds to thin out at the end (drifting outward and up)
	spin: number, -- radians per second, counter-clockwise
	spinUp: number?, -- more spin reached by the end of the grow (a storm winding up)
	flicker: number?, -- flashes per second inside it
}
type Cloud = { flash: (count: number) -> (), spot: () -> Vector3 }
type Piece = {
	part: BasePart,
	spot: CloudSpot,
	size: Vector3,
	flash: number,
	phase: number,
	pos: Vector3,
	shade: Color3,
}

-- a cloud piece made by hand (the cloud's own ticker places it every frame: turning, billowing, flashing)
local function cloudPart(): BasePart?
	local k = ReplicatedStorage:FindFirstChild("EB_VFXKit")
	local src = k and k:FindFirstChild("ak_cloud")
	if not (src and src:IsA("BasePart")) then
		return nil
	end
	local p = src:Clone()
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Massless = true
	p.Material = PLASTIC
	p.Color = CLOUD
	p.Transparency = 1
	return p
end

-- A storm cloud: dark 3D cumulus pieces that billow in, turn round their centre, light up from inside (a piece
-- flashes to Neon blue and dies back) and drift apart at the end. Soft cloud sheets stand in when the kit's cloud
-- isn't loaded.
local function stormCloud(c: Ctx, o: CloudOpts): Cloud
	local pieces: { Piece } = {}
	local fadeOther = if c.mine then 0 else 1 - FX.settings.otherOpacity
	local center0 = o.at()
	local visible = seen(c, center0)
	if visible and ArtKit.has("ak_cloud") then
		for _, s in o.layout do
			local p = cloudPart()
			if p then
				p.Parent = FX.folder()
				local shade = CLOUD:Lerp(CLOUD_LIT, math.random() * 0.3)
				p.Color = shade
				table.insert(pieces, {
					part = p,
					spot = s,
					size = Vector3.new(s.s, s.s * 0.62, s.s),
					flash = -1,
					phase = math.random() * TAU,
					pos = center0,
					shade = shade,
				})
			end
		end
	end
	local state = { angle = math.random() * TAU, last = 0, now = 0, alive = true, sheetAt = 0 }
	local function cleanup()
		if not state.alive then
			return
		end
		state.alive = false
		for _, pc in pieces do
			pc.part:Destroy()
		end
	end
	local function spotPos(s: CloudSpot, center: Vector3, fadeK: number): Vector3
		local rr = s.r * (1 + 0.4 * fadeK)
		return around(center, rr, s.a + state.angle) + UP * (s.h + 4 * fadeK)
	end
	if visible then
		tick(c, o.life + 0.15, function(e)
			if not state.alive then
				return
			end
			if e >= o.life then
				cleanup()
				return
			end
			local dt = math.clamp(e - state.last, 0, 0.1)
			state.last = e
			state.now = e
			local g = math.clamp(e / math.max(o.grow, 0.05), 0, 1)
			state.angle += dt * (o.spin + (o.spinUp or 0) * g)
			local fadeK = math.clamp((e - (o.life - o.fade)) / math.max(o.fade, 0.05), 0, 1)
			local center = o.at()
			local grow = 1 - (1 - g) ^ 3
			for _, pc in pieces do
				local pos = spotPos(pc.spot, center, fadeK)
				pc.pos = pos
				local boil = 1 + 0.06 * math.sin(e * 1.9 + pc.phase)
				pc.part.Size = pc.size * (0.3 + 0.7 * grow) * boil
				pc.part.CFrame = CFrame.new(pos) * CFrame.Angles(0, pc.phase + state.angle * 0.4, 0)
				if pc.flash >= 0 then
					local f = e - pc.flash
					if f < 0.04 then
						pc.part.Material = NEON
						pc.part.Color = EYE
					elseif f < 0.2 then
						pc.part.Material = PLASTIC
						pc.part.Color = EYE:Lerp(pc.shade, (f - 0.04) / 0.16)
					else
						pc.part.Material = PLASTIC
						pc.part.Color = pc.shade
						pc.flash = -1
					end
				end
				local tr = 0.03 + 0.97 * fadeK * fadeK
				pc.part.Transparency = tr + (1 - tr) * fadeOther
			end
			-- lit from inside now and then
			if o.flicker and #pieces > 0 and math.random() < o.flicker * dt then
				pieces[math.random(#pieces)].flash = e
			end
			-- soft wisps round its edges, softening the hard 3D silhouettes (and the whole cloud when the kit's cloud
			-- isn't in); a big storm gets more of them
			if e >= state.sheetAt and fadeK < 0.7 then
				state.sheetAt = e + (if #pieces > 0 then 0.3 else 0.25)
				local tries = if #o.layout >= 10 then 2 else 1
				for _ = 1, tries do
					local s = o.layout[math.random(#o.layout)]
					local p = spotPos(s, center, fadeK) + randomFlat() * s.s * 0.35 - UP * s.s * 0.1
					FX.emit(CFrame.new(p), CLOUD_SHEET, {
						count = if #pieces > 0 then 1 else 2,
						color = if #pieces > 0 then CLOUD:Lerp(CLOUD_LIT, 0.45) else CLOUD,
						scale = s.s * (if #pieces > 0 then 0.17 else 0.2),
					})
				end
			end
		end)
		FX.after(o.life + 0.6, cleanup)
	end
	return {
		flash = function(count: number)
			for _ = 1, count do
				if #pieces > 0 then
					pieces[math.random(#pieces)].flash = state.now
				end
			end
		end,
		-- where a bolt leaves the cloud: under a random piece (or under the centre)
		spot = function(): Vector3
			if #pieces > 0 then
				local pc = pieces[math.random(#pieces)]
				return pc.pos - UP * pc.size.Y * 0.3
			end
			local s = o.layout[math.random(#o.layout)]
			return spotPos(s, o.at(), 0)
		end,
	}
end

-- a cloud layout: `count` pieces round a centre (the first at the middle), radius r, height h, sizes s0 to s1
local function puffs(count: number, r: number, h: number, s0: number, s1: number): { CloudSpot }
	local out: { CloudSpot } = {}
	for i = 1, count do
		table.insert(out, {
			r = if i == 1 then 0 else r * rnd(0.55, 1),
			a = i / count * TAU + rnd(-0.3, 0.3),
			h = h + rnd(-0.6, 0.8),
			s = rnd(s0, s1),
		})
	end
	return out
end

-- ------------------------------------------------------------------ rain (driven by the wind, rippling the ground)

type RainOpts = {
	center: () -> Vector3?, -- the ground point it falls round (read each frame: it may follow something)
	radius: number,
	inner: number?, -- no rain inside this radius (the calm eye)
	top: number, -- the cloud base's height over that ground
	life: number,
	rate: number, -- streaks a second at full detail and quality
	wind: Vector3?, -- the drift (studs/s)
	ramp: number?, -- seconds to come in and to die away
}

local FALL = 95

local function rain(c: Ctx, o: RainOpts)
	local wind = o.wind or Vector3.new(15, 0, -7)
	local ramp = o.ramp or 0.4
	local ring = kit("ak_torus", "ring_thin")
	local state = { acc = 0, last = 0 }
	local vel = Vector3.new(0, -FALL, 0) + wind
	local dur = o.top / FALL
	local inner = o.inner or 0
	tick(c, o.life, function(e)
		local dt = math.clamp(e - state.last, 0, 0.1)
		state.last = e
		local center = o.center()
		if not center then
			return
		end
		local det = FX.detail(center, c.mine)
		if det <= 0 then
			return
		end
		local k = math.clamp(math.min(e / ramp, (o.life - e) / ramp), 0, 1)
		state.acc += dt * o.rate * det * FX.quality() * k
		local made = 0
		while state.acc >= 1 and made < 14 do
			state.acc -= 1
			made += 1
			local rr =
				math.sqrt(inner * inner + math.random() * (o.radius * o.radius - inner * inner))
			local land = around(center, rr, math.random() * TAU)
			local start = land - vel * dur - vel.Unit * 2.1
			FX.mesh("cylinder", {
				cf = alongX(start, vel),
				size = Vector3.new(4.2, 0.17, 0.17),
				color = RAIN,
				material = NEON,
				t = 0.5,
				toT = 0.7,
				life = dur,
				vel = vel,
			})
			if math.random() < 0.6 then
				FX.mesh(ring, {
					cf = CFrame.new(land + UP * 0.08),
					size = Vector3.new(0.3, 0.06, 0.3),
					toSize = Vector3.new(2.3, 0.04, 2.3),
					color = FOAM,
					t = 0.3,
					toT = 1,
					life = 0.34,
					delay = dur,
					ease = "out",
				})
			end
		end
	end)
end

-- lightning crawling over a wet patch now and then for `life` (the aftermath of every move)
local function wetArcs(c: Ctx, g: Ground, r: number, life: number, step: number)
	if not seen(c, g.pos) then
		return
	end
	every(c, life, step, function()
		local p = ArtKit.inDisc(g.pos, r)
		crawl(p, g.normal, randomFlat(), rnd(2.4, 4.4), 0.12, 0.15, 0)
	end)
end

-- lightning crawling across a cloud's underside from one piece to another ("anvil crawlers"), the cloud lit
local function skyCrawl(c: Ctx, cl: Cloud, w: number)
	local a, b = cl.spot(), cl.spot()
	if (b - a).Magnitude < 8 then
		b = a + randomFlat() * rnd(10, 18)
	end
	bolt(c, a, b, { w = w, life = 0.3, flick = 2, branches = 3, jag = 0.42 })
	cl.flash(2)
end

-- low mist over the ground after a crash: a thin spray haze that rolls out low and clears (dustSoft at full strength
-- piled into a grey wash over the whole typhoon in the first check)
local MIST: FX.Template = {
	texture = FX.tex("dust"),
	flip = { grid = 4, mode = Enum.ParticleFlipbookMode.OneShot },
	life = NumberRange.new(0.9, 1.4),
	speed = NumberRange.new(3, 7),
	size = FX.curve({ 0, 2 }, { 1, 7 }),
	transparency = FX.curve({ 0, 0.9 }, { 0.2, 0.62 }, { 0.6, 0.72 }, { 1, 1 }),
	spread = Vector2.new(80, 20),
	rotation = NumberRange.new(-20, 20),
	rotSpeed = NumberRange.new(-10, 10),
	drag = 3,
	accel = Vector3.new(0, 0.4, 0),
	light = 0,
	zOffset = -1,
}

local function mist(c: Ctx, at: Vector3, count: number, scale: number)
	ArtKit.sheet(c, at + UP * 0.6, MIST, count, SPRAY, scale)
end

-- mist rolling out in a ring to radius r (a few sheets, not ArtKit.groundWave's dozens)
local function mistRing(c: Ctx, at: Vector3, r: number, count: number, scale: number)
	if not seen(c, at) then
		return
	end
	local k = n(c, count, at, 3)
	for i = 1, k do
		local p = around(at, r * rnd(0.4, 1), i / k * TAU + rnd(-0.3, 0.3))
		FX.emit(CFrame.new(p + UP * 0.6), MIST, { count = 1, color = SPRAY, scale = scale })
	end
end

-- ------------------------------------------------------------------ Z: Squall Blade

type BladeShape = {
	c0: Vector3, -- arc centres (right, up, forward from the chest)
	c1: Vector3,
	b0: Vector3, -- the bulge at the start and end (the sweep)
	b1: Vector3,
	nrm: Vector3, -- the face's normal (tipped toward the camera)
	r0: number,
	r1: number,
}

local BLADES: { BladeShape } = {
	-- right to left, the face tipped up toward the camera, its right end high
	{
		c0 = Vector3.new(1.8, 0, 1.4),
		c1 = Vector3.new(-1.2, 0.4, 7.8),
		b0 = Vector3.new(1, 0, 1),
		b1 = Vector3.new(-0.55, 0, 1),
		nrm = Vector3.new(0.18, 0.8, -0.55),
		r0 = 3.4,
		r1 = 7.6,
	},
	-- left to right, lower, its left end high
	{
		c0 = Vector3.new(-1.8, -0.4, 1.4),
		c1 = Vector3.new(1.2, -0.3, 7.8),
		b0 = Vector3.new(-1, 0, 1),
		b1 = Vector3.new(0.55, 0, 1),
		nrm = Vector3.new(-0.18, 0.8, -0.55),
		r0 = 3.6,
		r1 = 7.9,
	},
	-- rising from low left to high right, stood up across the view
	{
		c0 = Vector3.new(-0.5, -1.0, 1.8),
		c1 = Vector3.new(0.5, 1.6, 8.6),
		b0 = Vector3.new(0.9, 0.45, 0),
		b1 = Vector3.new(0.3, 0.95, 0),
		nrm = Vector3.new(-0.2, 0.15, -0.92),
		r0 = 3.8,
		r1 = 8.8,
	},
}

-- a crescent of real storm water riding a blade's edge (the same flight), let go at the end so it falls and splashes
local function arcBody(
	c: Ctx,
	c0: Vector3,
	c1: Vector3,
	b0: Vector3,
	b1: Vector3,
	nrm: Vector3,
	r0: number,
	r1: number,
	life: number,
	width: number
)
	sea(c, {
		path = function(e, u)
			local k = 1 - 2 ^ (-10 * math.min(1, e / life))
			local centre = c0:Lerp(c1, k)
			local b = b0:Lerp(b1, k)
			b = b - nrm * nrm:Dot(b)
			b = if b.Magnitude > 1e-3 then b.Unit else b1
			local side = nrm:Cross(b)
			side = if side.Magnitude > 1e-3 then side.Unit else Vector3.xAxis
			local rr = (r0 + (r1 - r0) * k) * 0.94
			local th = math.rad(-82 + 164 * u)
			return centre + (b * math.cos(th) + side * math.sin(th)) * rr
		end,
		width = function(e)
			return width * math.min(1, 0.35 + e / 0.07)
		end,
		life = life,
		t = 0.14,
		ripple = 0.5,
	})
end

local function squall(c: Ctx)
	local spec = c.spec
	local r0 = ArtKit.root(c)
	if not r0 then
		return
	end
	local hit = spec.hitAt
	local times = ArtKit.pulses(spec)
	local fwd, right = ArtKit.basis(c)
	local function w(v: Vector3): Vector3
		return right * v.X + UP * v.Y + fwd * v.Z
	end
	-- the squall cloud hangs over the target; its lightning answers the third blade
	local cloudAt = r0.Position + fwd * 9 + UP * 8.5
	local strikeG = ArtKit.ground(c, r0.Position + fwd * 10)
	local box: { cloud: Cloud? } = { cloud = nil }

	-- rumble: the light goes slate, the body charges, wind whips round, the squall cloud billows in over the target,
	-- static on both hands, spray dragged in to the striking palm
	ArtKit.cue(c, 0, function()
		storm(c, 0.4, 1.3)
		ArtKit.charge(c, { color = BOLT_GLOW, seconds = hit, strength = 0.5 })
		windArcs(c, 2, 3.6, 2.6, 0.2, 1.8, hit + 0.12, 7)
	end)
	ArtKit.cue(c, 0.02, function()
		box.cloud = stormCloud(c, {
			at = function()
				return cloudAt
			end,
			layout = puffs(7, 4.2, 0, 4.5, 7),
			life = 2.2,
			grow = 0.25,
			fade = 0.7,
			spin = 0.6,
			flicker = 3,
		})
	end)
	for _, t in { 0.12, 0.22 } do
		ArtKit.cue(c, t, function()
			local cl = box.cloud
			if cl then
				cl.flash(2)
			end
		end)
	end
	for _, t in { 0.06, 0.14, 0.22 } do
		ArtKit.cue(c, t, function()
			crackle(c, ArtKit.hand(c, "LeftHand"), 1.5, 2, 0.1, 0.07)
			crackle(c, ArtKit.hand(c, "RightHand"), 1.5, 2, 0.1, 0.07)
		end)
	end
	ArtKit.cue(c, 0.03, function()
		every(c, math.max(0.05, hit - 0.1), 0.03, function()
			local hp = ArtKit.hand(c, "RightHand")
			local from = hp + (randomUnit() + fwd * 0.4 + UP * 0.3).Unit * rnd(3.5, 6)
			streak(from, hp, 0.15, 2.6, SPRAY, 0.13)
		end)
	end)

	-- release: three blades of storm sea, each 0.06 before its hit, a crescent of real water riding each edge
	for i, t in times do
		local s = BLADES[math.min(i, #BLADES)]
		ArtKit.cue(c, t - 0.06, function()
			local r = ArtKit.root(c)
			if not r then
				return
			end
			local chest = r.Position + UP * 0.9
			local c0, c1 = chest + w(s.c0), chest + w(s.c1)
			local nrm = w(s.nrm).Unit
			local b0, b1 = w(s.b0).Unit, w(s.b1).Unit
			blade(c, c0, c1, b0, b1, nrm, s.r0, s.r1, 0.5)
			arcBody(c, c0, c1, b0, b1, nrm, s.r0, s.r1, 0.3, if i == 3 then 1.5 else 1.2)
			FX.after(0.06, function()
				local side = nrm:Cross(b1)
				side = if side.Magnitude > 1e-3 then side.Unit else right
				spray(
					c,
					{ c1 + side * s.r1 * 0.95, c1 - side * s.r1 * 0.95 },
					fwd + UP * 0.35,
					26,
					12,
					0.55,
					0.6
				)
				edgeArc(c, c1, b1, nrm, s.r1 * 1.05, 0.18)
			end)
			FX.after(0.32, function()
				-- it breaks up into spray at the end of its flight
				spray(c, c1 + b1 * s.r1, fwd + UP * 0.25, 18, 10, 0.55, 0.7)
				mist(c, c1 + b1 * s.r1 * 0.8 - UP * 2, 2, 1.2)
			end)
			if i == 1 then
				ArtKit.punch(c, c1, "skill", BOLT)
			end
		end)
	end

	-- impact: the squall cloud answers the third blade with lightning, three strikes across the target
	local last = times[#times]
	for k, dt in { 0, 0.07, 0.16 } do
		ArtKit.cue(c, last + dt, function()
			local g = if k == 1
				then strikeG
				else ArtKit.ground(
					c,
					strikeG.pos + right * (if k == 2 then -4.5 else 4) + fwd * rnd(-1.5, 2) + UP * 3
				)
			local cl = box.cloud
			local from = if cl then cl.spot() else cloudAt - UP * 1.2
			if cl then
				cl.flash(1)
			end
			bolt(c, from, g.pos + UP * 0.2, {
				w = if k == 1 then 0.75 else 0.5,
				life = if k == 1 then 0.36 else 0.26,
				flick = if k == 1 then 4 else 3,
				branches = if k == 1 then 3 else 2,
			})
			strike(c, g, if k == 1 then 8 else 5.5)
			crown(c, g.pos, g.normal, if k == 1 then 4.2 else 2.6, 1.2)
			spray(c, g.pos + UP * 0.5, UP, 24, if k == 1 then 16 else 8, 0.6, 0.8)
			thunder(c, g.pos + UP * 2, if k == 1 then 1 else 0.6)
			if k == 1 then
				groundRing(c, g.pos, 1, 10, 0.75)
				ArtKit.punch(c, g.pos, "heavy", BOLT)
			end
		end)
	end

	-- aftermath: a downpour out of the squall cloud, the ground soaked, arcs crawling over it, mist
	ArtKit.cue(c, last + 0.05, function()
		local g = strikeG
		WaterFX.wet(g.pos, g.normal, 13, 5)
		rain(c, {
			center = function()
				return g.pos
			end,
			radius = 7,
			top = 10,
			life = 1.5,
			rate = 85,
			ramp = 0.25,
		})
		wetArcs(c, g, 5, 1.6, 0.16)
		mist(c, g.pos, 5, 1.6)
	end)
end

-- ------------------------------------------------------------------ X: Waterspout Lance

-- the row of waterspouts down the line: distance, height, thickness (taller with distance, so each shows past the
-- last from behind, and well off the line: the forward lance itself is seen end-on)
local SPOUTS = {
	{ 12, 13, 3.4 },
	{ 22, 16, 3.8 },
	{ 33, 20, 4.2 },
	{ 45, 24, 4.6 },
	{ 58, 28, 5.0 },
	{ 64, 30, 5.2 },
}

local function lance(c: Ctx)
	local spec = c.spec
	local hit = spec.hitAt
	local L = math.max(spec.range, 10)
	local r0 = ArtKit.root(c)
	if not r0 then
		return
	end
	local fwd, right = ArtKit.basis(c)
	local line: { from: Vector3 } = { from = r0.Position + fwd * 1.5 }

	-- rumble: the light goes slate, spray spirals in to the palm along a cone, storm water whirls round it, static runs
	-- up the arm, foam spreads under the feet
	ArtKit.cue(c, 0, function()
		storm(c, 0.4, 1.4)
		ArtKit.charge(c, { color = BOLT_GLOW, seconds = hit, strength = 0.55 })
		local r = ArtKit.root(c)
		if r then
			local g = ArtKit.ground(c, r.Position)
			groundRing(c, g.pos, 1, 7, 0.6)
		end
	end)
	ArtKit.cue(c, 0.02, function()
		local st = { a = 0 }
		every(c, math.max(0.05, hit - 0.05), 0.025, function(e)
			st.a += 0.9
			local hp = ArtKit.hand(c, "RightHand")
			local rad = math.max(5.5 - e * 13, 1.2)
			local from = hp
				+ fwd * (2 + rad * 0.5)
				+ (right * math.cos(st.a) + UP * math.sin(st.a)) * rad
			streak(from, hp, 0.16, 2.4, if math.random() < 0.3 then FOAM else SPRAY, 0.12)
		end)
	end)
	ArtKit.cue(c, 0.05, function()
		local hand = ArtKit.part(c, "RightHand")
		if not hand then
			return
		end
		sea(c, {
			path = function(e, u)
				local hp = hand.Position
				local a = u * 5.5 + e * 16
				local rad = (0.6 + 0.8 * math.min(1, e / 0.15)) * (0.7 + 0.3 * u)
				return hp + fwd * (0.4 + u * 0.5) + (right * math.cos(a) + UP * math.sin(a)) * rad
			end,
			width = function(e)
				return 0.6 + 0.5 * math.min(1, e / 0.15)
			end,
			life = math.max(0.05, hit - 0.05),
			fall = false,
		})
	end)
	for _, t in { 0.1, 0.17, 0.24 } do
		ArtKit.cue(c, t, function()
			crackle(c, ArtKit.hand(c, "RightHand"), 1.8, 2, 0.11, 0.07)
			crackle(c, ArtKit.hand(c, "RightLowerArm"), 1.4, 1, 0.08, 0.06)
		end)
	end

	-- release: the drilling waterspout, lightning through its core, rings racing out, the sea thrown aside along the
	-- line, waterspouts erupting either side of it, the biggest where the player aimed
	ArtKit.cue(c, hit, function()
		local r = ArtKit.root(c)
		if not r then
			return
		end
		local from = ArtKit.hand(c, "RightHand") + fwd * 0.6
		line.from = from
		local to = from + fwd * L
		for k = 1, 4 do
			local phase = k * TAU / 4
			local white = k == 4
			sea(c, {
				path = function(e, u)
					local reveal = math.min(1, e / 0.12)
					local p = from + fwd * (u * L * reveal)
					local a = phase + u * 13 + e * 20
					local rad = (2.8 + 2.4 * u) * math.min(1, 0.35 + e / 0.08)
					return p + (right * math.cos(a) + UP * math.sin(a)) * rad
				end,
				width = function(e)
					return (if white then 1.7 else 2.6) * math.min(1, 0.5 + e / 0.06)
				end,
				life = 0.55,
				t = if white then 0.3 else 0.16,
				color = if white then FOAM else SEA,
			})
		end
		local mid = from + fwd * (L * 0.5)
		FX.mesh(kit("ak_funnel", "fx_shell"), {
			cf = ArtKit.along(from + fwd * 4, fwd),
			toCF = ArtKit.along(mid, fwd),
			size = Vector3.new(3, 8, 3),
			toSize = Vector3.new(12, L, 12),
			color = SPRAY,
			material = GLASS,
			t = 0.5,
			toT = 1,
			fadeAt = 0.45,
			life = 0.65,
			ease = "out",
			spin = 12,
		})
		FX.mesh(kit("ak_helix", "spiral"), {
			cf = ArtKit.along(from + fwd * 4, fwd),
			toCF = ArtKit.along(mid, fwd),
			size = Vector3.new(3, 8, 3),
			toSize = Vector3.new(9, L, 9),
			color = FOAM,
			material = NEON,
			t = 0.25,
			toT = 1,
			fadeAt = 0.4,
			life = 0.55,
			ease = "out",
			spin = -15,
		})
		bolt(
			c,
			from,
			to,
			{ w = 0.45, life = 0.32, flick = 3, branches = 5, jag = 0.14, steps = 13 }
		)
		for _, d in { 5, 11, 18, 26, 36, 48, 62 } do
			FX.after(d / 280, function()
				local p = from + fwd * math.min(d, L)
				foamRing(
					c,
					p,
					1.5 + d * 0.02,
					3.5 + d * 0.09,
					0.5,
					{ up = fwd, height = 0.45, t0 = 0.2 }
				)
			end)
		end
		for _, d in { 8, 22, 40 } do
			FX.after(d / 280, function()
				local p = from + fwd * math.min(d, L)
				foamRing(
					c,
					p,
					1.5,
					7 + d * 0.12,
					0.35,
					{ up = fwd, height = 0.4, t0 = 0.2, color = BOLT, material = NEON }
				)
			end)
		end
		-- the sea thrown aside all along the line
		local d0 = 6
		while d0 <= L do
			local d = d0
			FX.after(d / 260, function()
				local p = ArtKit.ground(c, from + fwd * d).pos + UP * 0.5
				spray(c, p + right * 2.5, right + UP * 0.9, 26, 3, 0.65, 0.35)
				spray(c, p - right * 2.5, -right + UP * 0.9, 26, 3, 0.65, 0.35)
			end)
			d0 += 7
		end
		-- the row of spouts, each struck by lightning as it rises
		local aimD = math.clamp((c.point - from):Dot(fwd), 10, L)
		local made = 0
		for _, sp in SPOUTS do
			local d, h, wd = sp[1], sp[2], sp[3]
			if d <= L and math.abs(d - aimD) > 7 then
				made += 1
				local odd = made % 2 == 1
				local side = if odd then 1 else -1
				FX.after(d / 200, function()
					local g = ArtKit.ground(c, from + fwd * d + right * side * 7.5 + UP * 2)
					spout(c, g, h, wd, 0.9, odd)
					if odd then
						FX.after(0.12, function()
							local top = g.pos + UP * h
							bolt(
								c,
								top + UP * 12 + randomFlat() * 3,
								top,
								{ w = 0.32, life = 0.2, flick = 2, branches = 1 }
							)
						end)
					end
				end)
			end
		end
		-- the hero spout where the player aimed, reaching up into a cloud that forms over it, struck by lightning
		FX.after(aimD / 260, function()
			local g = ArtKit.ground(c, from + fwd * aimD + UP * 2)
			spout(c, g, 20, 5.2, 1.15, true)
			local top = g.pos + UP * 19.5
			local cl = stormCloud(c, {
				at = function()
					return top
				end,
				layout = puffs(6, 4.5, 0, 5, 7.5),
				life = 2.4,
				grow = 0.15,
				fade = 0.8,
				spin = 0.8,
				flicker = 3,
			})
			FX.after(0.05, function()
				cl.flash(3)
				bolt(
					c,
					cl.spot(),
					g.pos + UP * 0.3,
					{ w = 0.7, life = 0.4, flick = 4, branches = 3 }
				)
				strike(c, g, 9)
				thunder(c, g.pos + UP * 4, 1, 50)
			end)
			FX.after(0.3, function()
				rain(c, {
					center = function()
						return g.pos
					end,
					radius = 6.5,
					top = 19,
					life = 1.5,
					rate = 60,
					ramp = 0.3,
				})
			end)
		end)
		-- the far end bursts
		FX.after(L / 280, function()
			local g = ArtKit.ground(c, to + UP * 2)
			groundRing(c, g.pos, 2, 13, 0.8)
			spray(c, g.pos + UP * 0.6, UP, 24, 16, 0.7, 0.8)
			crown(c, g.pos, g.normal, 4.5, 1.2)
		end)
		ArtKit.punch(c, from + fwd * 10, "heavy", BOLT)
		thunder(c, from + fwd * 6, 0.8)
	end)

	-- aftermath: the line is soaked, lightning crawls along it, mist lies over it
	ArtKit.cue(c, hit + 0.45, function()
		local from = line.from
		local d = 6
		while d <= L do
			local g = ArtKit.ground(c, from + fwd * d + UP * 2)
			WaterFX.wet(g.pos, g.normal, 8, 5)
			if d % 12 == 6 then
				mist(c, g.pos, 2, 1.6)
			end
			d += 8
		end
		every(c, 2, 0.1, function()
			local g = ArtKit.ground(c, from + fwd * rnd(4, L) + right * rnd(-3, 3) + UP * 2)
			crawl(g.pos, g.normal, randomFlat(), rnd(3, 5.5), 0.15, 0.16, 0)
		end)
	end)
end

-- ------------------------------------------------------------------ C: Eye of the Storm

local function eye(c: Ctx)
	local spec = c.spec
	local hit = spec.hitAt
	local R = if spec.radius > 0 then spec.radius else 16
	local raw: any = spec.raw
	local shield = if type(raw) == "table" and type(raw.shieldSeconds) == "number"
		then raw.shieldSeconds
		else 3
	local wallEnd = hit + shield
	local r0 = ArtKit.root(c)
	if not r0 then
		return
	end
	local g0 = ArtKit.ground(c, r0.Position)
	local drop = r0.Position.Y - g0.pos.Y
	local life = wallEnd + 1.7
	-- the storm's centre follows the caster (the shield goes with them) and the whole storm turns
	local rig = carrier(CFrame.new(g0.pos), life + 0.4)
	local st = { at = g0.pos, angle = 0, last = 0 }
	tick(c, life, function(e)
		local dt = math.clamp(e - st.last, 0, 0.1)
		st.last = e
		local rr = ArtKit.root(c)
		if rr then
			st.at = st.at:Lerp(rr.Position - UP * drop, math.min(1, dt * 10))
		end
		st.angle += dt * (if e + c.late < hit then 0.9 else 1.7)
		rig.CFrame = CFrame.new(st.at) * CFrame.Angles(0, st.angle, 0)
	end)
	local function centre(): Vector3
		return st.at
	end
	local box: { cloud: Cloud? } = { cloud = nil }

	-- rumble: the light goes slate, wind spirals in, spray spirals up, static over the body, the cloud ring starts to
	-- form overhead
	ArtKit.cue(c, 0, function()
		storm(c, 0.45, wallEnd)
		ArtKit.charge(c, { color = BOLT_GLOW, seconds = hit, strength = 0.55 })
		windArcs(c, 3, 6, 2.8, 0.3, 3, hit + 0.15, 6)
		groundRing(c, st.at, 1, 6, 0.5)
	end)
	for _, t in { 0.04, 0.14 } do
		ArtKit.cue(c, t, function()
			local pts: { Vector3 } = {}
			for i = 1, 6 do
				table.insert(pts, around(st.at, 3, i / 6 * TAU) + UP * 0.3)
			end
			spray(c, pts, UP + randomFlat() * 0.3, 16, 10, 0.4, 0.4)
		end)
	end
	for _, t in { 0.1, 0.2 } do
		ArtKit.cue(c, t, function()
			bodyArcs(c, c.model, 2, 0.08, 0.08)
		end)
	end
	hold(c, 0.04, life - 0.04, function(skip)
		-- a continuous ring of cloud over the wall (separate lumps read as floating rocks in the first check)
		local layout: { CloudSpot } = {}
		for i = 1, 16 do
			table.insert(layout, {
				r = rnd(15.5, 21),
				a = i / 16 * TAU + rnd(-0.12, 0.12),
				h = rnd(13, 16),
				s = rnd(9.5, 13.5),
			})
		end
		box.cloud = stormCloud(c, {
			at = centre,
			layout = layout,
			life = life - 0.04 - skip,
			grow = 0.6,
			fade = 1.4,
			spin = 0.5,
			flicker = 5,
		})
	end)

	-- release: the eyewall erupts at the real radius and holds for the shield's seconds
	hold(c, hit, shield + 1.4, function(skip)
		local wallLife = math.max(0.3, shield - skip)
		local base = st.at
		-- a ring of storm water bursts up all round, drops thrown up, crowns at four points
		FX.mesh(kit("ak_torus", "ring"), {
			cf = CFrame.new(base + UP * 0.6),
			size = Vector3.new(R * 2.2, 1.2, R * 2.2),
			toSize = Vector3.new(R * 2.3, 5, R * 2.3),
			color = SEA,
			material = GLASS,
			t = 0.15,
			toT = 1,
			fadeAt = 0.3,
			life = 0.6,
			ease = "out",
		})
		local pts: { Vector3 } = {}
		for i = 1, 16 do
			table.insert(pts, around(base, R, i / 16 * TAU) + UP * 0.4)
		end
		spray(c, pts, UP, 28, 30, 0.6, 0.45)
		for i = 1, 4 do
			crown(c, around(base, R, i / 4 * TAU + 0.4), UP, 3.4, 1.1, 10)
		end
		-- the wall: columns of sea twisting up round the circle (white water between them), turning with the storm
		-- (long spirals swept past the camera as pipes in the first check: columns pass it one at a time)
		for k = 1, 8 do
			local a0 = k * TAU / 8 + rnd(-0.15, 0.15)
			local white = k % 4 == 0
			local tall = rnd(14, 17)
			sea(c, {
				path = function(e, u)
					local g = 1 - (1 - math.min(1, e / 0.3)) ^ 3
					local a = a0 + st.angle + u * 0.55 + math.sin(e * 3 + k) * 0.1
					return around(st.at, R - 0.6 * u + math.sin(u * 7 + e * 6) * 0.35, a)
						+ UP * (0.2 + u * tall * g)
				end,
				width = function(e)
					return (if white then 1.1 else 2) * math.min(1, 0.45 + e / 0.15)
				end,
				life = wallLife,
				thin = "far",
				t = if white then 0.42 else 0.18,
				color = if white then FOAM else SEA,
				ripple = 0.9,
			})
		end
		-- a churning foam ring at the base and foam crests racing round it (on the storm, so they turn with it)
		FX.mesh("decal", {
			tex = "ring",
			follow = rig,
			cf = CFrame.new(0, 0.07, 0),
			size = Vector3.new(R * 2, 0.05, R * 2),
			toSize = Vector3.new((R + 1.5) * 2.15, 0.05, (R + 1.5) * 2.15),
			color = FOAM,
			glow = 1.1,
			t = 0.1,
			toT = 1,
			fadeAt = 0.88,
			life = wallLife + 0.2,
			ease = "expo",
		})
		local crest = kit("ak_slash", "crescent")
		for i = 1, 7 do
			local a = i / 7 * TAU
			local out = Vector3.new(math.cos(a), 0, -math.sin(a))
			local f, s = arc(crest, out * (R - 1.6), out, UP + out * 0.35, 2.4, 0.5)
			FX.mesh(crest, {
				follow = rig,
				cf = f + UP * 0.9,
				size = s,
				color = FOAM,
				material = NEON,
				t = 0.15,
				toT = 1,
				fadeAt = 0.85,
				life = wallLife,
			})
		end
		-- the eye: a shaft of pale light through the cloud ring onto the caster, a soft glow on the ground
		FX.mesh("cylinder", {
			follow = rig,
			cf = CFrame.new(0, 10, 0) * CFrame.Angles(0, 0, math.pi / 2),
			size = Vector3.new(20, 5.5, 5.5),
			color = EYE,
			material = NEON,
			t = 0.9,
			toT = 1,
			fadeAt = 0.85,
			life = wallLife,
		})
		FX.mesh(kit("ak_ripple", "ring"), {
			follow = rig,
			cf = CFrame.new(0, 0.12, 0),
			size = Vector3.new(4, 0.1, 4),
			toSize = Vector3.new(8, 0.1, 8),
			color = EYE,
			material = NEON,
			t = 0.55,
			toT = 1,
			fadeAt = 0.8,
			life = wallLife,
			ease = "expo",
		})
		-- lightning slams down onto the wall from the cloud ring as it rises
		local cl = box.cloud
		for i = 1, 3 do
			local a = i / 3 * TAU + st.angle
			local target = around(st.at, R, a) + UP * rnd(3, 9)
			local from = if cl then cl.spot() else target + UP * 14
			bolt(
				c,
				from,
				target,
				{ w = if i == 1 then 0.6 else 0.45, life = 0.26, flick = 2, branches = 2 }
			)
		end
		if cl then
			cl.flash(4)
		end
		thunder(c, base + UP * 6, 1, 55)
		ArtKit.punch(c, base, "heavy", BOLT)

		-- the hold: arcs racing round the wall, bolts from the clouds, spray off the wall, spray climbing it, rain
		every(c, wallLife, 0.1, function()
			local a = math.random() * TAU + st.angle
			local h = rnd(2, 12)
			local p = around(st.at, R - 0.4, a) + UP * h
			local q = around(st.at, R - 0.4, a + rnd(0.35, 0.7)) + UP * (h + rnd(-2.5, 2.5))
			local path = leader(p, q, 5, 0.4)
			for i = 1, #path - 1 do
				seg(path[i], path[i + 1], 0.15, WHITE, 0.05, 0.13, 0)
				seg(path[i], path[i + 1], 0.38, BOLT, 0.45, 0.13, 0)
			end
		end)
		every(c, wallLife, 0.5, function()
			local cc = box.cloud
			local target = around(st.at, R, math.random() * TAU) + UP * rnd(2, 8)
			local from = if cc then cc.spot() else target + UP * 12
			bolt(c, from, target, { w = 0.4, life = 0.22, flick = 2, branches = 2 })
			if cc then
				cc.flash(1)
			end
		end)
		every(c, wallLife, 0.1, function()
			local a = math.random() * TAU
			local out = Vector3.new(math.cos(a), 0, -math.sin(a))
			local tangent = Vector3.new(-math.sin(a), 0, -math.cos(a))
			spray(
				c,
				around(st.at, R, a) + UP * rnd(1, 10),
				out + tangent * 0.8 + UP * 0.4,
				22,
				3,
				0.45,
				0.4
			)
		end)
		every(c, wallLife, 0.035, function()
			for _ = 1, 2 do
				local a = math.random() * TAU + st.angle
				local h = rnd(0, 12)
				local p = around(st.at, R + rnd(-1.2, 1.2), a) + UP * h
				local q = around(st.at, R + rnd(-1.2, 1.2), a + 0.45) + UP * (h + rnd(2.5, 4.5))
				streak(p, q, 0.18, 3.4, if math.random() < 0.3 then FOAM else SPRAY, 0.24)
			end
		end)
		every(c, wallLife, 0.4, function()
			local cc = box.cloud
			if cc then
				skyCrawl(c, cc, 0.22)
			end
		end)
		rain(c, {
			center = centre,
			radius = R + 3,
			inner = R - 4.5,
			top = 15,
			life = wallLife,
			rate = 90,
			ramp = 0.3,
		})
	end)

	-- the hits: the sea dragged inward from the wall, a bolt snapping down inside
	for _, t in ArtKit.pulses(spec) do
		ArtKit.cue(c, t, function()
			local base = st.at
			local a1 = math.random() * TAU
			for k = 1, 4 do
				local a0 = a1 + k * TAU / 4
				sea(c, {
					path = function(e, u)
						local kk = math.min(1, e / 0.32)
						local rr = R - (R - 7) * kk * kk
						return around(st.at, rr, a0 + (u - 0.5) * 1.1 * (1 - 0.2 * kk))
							+ UP * (0.4 + math.sin(u * math.pi) * 1.3)
					end,
					width = function()
						return 1.6
					end,
					life = 0.32,
					t = 0.18,
				})
			end
			FX.mesh("decal", {
				tex = "ring",
				cf = CFrame.new(base + UP * 0.08),
				size = Vector3.new(R * 2.2, 0.05, R * 2.2),
				toSize = Vector3.new(9, 0.05, 9),
				color = FOAM,
				glow = 1.1,
				t = 0.1,
				toT = 0.8,
				life = 0.32,
				ease = "in",
			})
			local a = math.random() * TAU
			local land = ArtKit.ground(c, around(base, rnd(5, 10), a) + UP * 2)
			local cc = box.cloud
			bolt(
				c,
				if cc then cc.spot() else around(base, R, a + 0.3) + UP * 13,
				land.pos + UP * 0.2,
				{ w = 0.5, life = 0.22, flick = 2, branches = 2 }
			)
			strike(c, land, 6)
		end)
	end

	-- collapse: the wall crashes down (the bodies fall), spray bursts out, foam spreads, a last shower; the ground is
	-- soaked with lightning crawling over it, mist low
	hold(c, wallEnd, 2.2, function()
		local base = st.at
		local pts: { Vector3 } = {}
		for i = 1, 12 do
			table.insert(pts, around(base, R, i / 12 * TAU) + UP * rnd(2, 9))
		end
		spray(c, pts, UP * 0.6 + randomFlat() * 0.4, 30, 30, 0.6, 0.6)
		groundRing(c, base, R, R + 8, 0.9, nil, 0.15)
		rain(c, {
			center = function()
				return base
			end,
			radius = R + 2,
			top = 14,
			life = 1.3,
			rate = 70,
			ramp = 0.3,
		})
		local g = ArtKit.ground(c, base)
		WaterFX.wet(g.pos, g.normal, R * 2.1, 7)
		wetArcs(c, g, R - 2, 1.8, 0.16)
		mistRing(c, g.pos, R + 2, 8, 1.3)
	end)
end

-- ------------------------------------------------------------------ V: Typhoon

local function typhoon(c: Ctx)
	local spec = c.spec
	local hit = spec.hitAt
	local R = if spec.radius > 0 then spec.radius else 22
	local r0 = ArtKit.root(c)
	if not r0 then
		return
	end
	local g = ArtKit.ground(c, ArtKit.center(c) + UP * 2)
	local base = g.pos
	local TOP = 19 -- the cloud base over the target (the camera behind sees about 20 up at the aim's distance)
	local times = ArtKit.pulses(spec)
	local endT = times[#times]
	local collapse = endT + 0.12
	local box: { cloud: Cloud? } = { cloud = nil }
	local function cloudSpot(): Vector3
		local cl = box.cloud
		return if cl then cl.spot() else base + UP * TOP + randomFlat() * 8
	end

	-- rumble
	ArtKit.cue(c, 0, function()
		ArtKit.charge(c, { color = BOLT_GLOW, seconds = hit, strength = 1 })
		ArtKit.dim(c, DIM, collapse)
		windArcs(c, 3, 4.2, 2.4, 0, 4.2, hit, 5)
	end)
	ArtKit.cue(c, 0.02, function()
		every(c, math.max(0.05, hit - 0.06), 0.045, function()
			local hp = ArtKit.hand(c, if math.random() < 0.5 then "LeftHand" else "RightHand")
			local from = hp + (randomUnit() + UP * 0.8).Unit * rnd(5, 8)
			streak(from, hp, 0.15, 2.6, SPRAY, 0.15)
		end)
		every(c, math.max(0.05, hit - 0.1), 0.09, function()
			crackle(c, ArtKit.hand(c, "LeftHand"), 1.4, 1, 0.08, 0.07)
			crackle(c, ArtKit.hand(c, "RightHand"), 1.4, 1, 0.08, 0.07)
		end)
	end)
	-- the storm wheel over the target: it billows in, winds up, lights up from inside, and drifts apart at the end
	hold(c, 0.05, 5.6, function(skip)
		local layout: { CloudSpot } = {}
		for i = 1, 6 do
			table.insert(layout, {
				r = rnd(9, 13),
				a = i / 6 * TAU + rnd(-0.25, 0.25),
				h = rnd(0, 1.5),
				s = rnd(8, 11),
			})
		end
		for i = 1, 7 do
			table.insert(layout, {
				r = rnd(17, 23),
				a = i / 7 * TAU + rnd(-0.2, 0.2),
				h = rnd(1, 3),
				s = rnd(10, 14),
			})
		end
		for i = 1, 5 do
			table.insert(layout, {
				r = rnd(28, 34),
				a = i / 5 * TAU + rnd(-0.3, 0.3),
				h = rnd(2, 4),
				s = rnd(12, 15),
			})
		end
		box.cloud = stormCloud(c, {
			at = function()
				return base + UP * TOP
			end,
			layout = layout,
			life = 5.6 - skip,
			grow = 0.7,
			fade = 2.2,
			spin = 0.35,
			spinUp = 0.6,
			flicker = 6,
		})
	end)
	-- the area marked: a foam ring closing and turning, spray swirling inward across the ground
	ArtKit.cue(c, 0.3, function()
		FX.mesh("decal", {
			tex = "ring",
			cf = CFrame.new(base + UP * 0.08),
			size = Vector3.new(R * 2.15, 0.05, R * 2.15),
			toSize = Vector3.new(R * 1.75, 0.05, R * 1.75),
			color = FOAM,
			glow = 1.1,
			t = 0.15,
			toT = 1,
			fadeAt = 0.75,
			life = hit - 0.25,
			ease = "inout",
			spin = 1.2,
		})
		every(c, hit - 0.32, 0.06, function()
			local a = math.random() * TAU
			local p = around(base, rnd(13, R), a) + UP * 0.3
			local inward = (base - p).Unit
			local tangent = Vector3.new(-math.sin(a), 0, -math.cos(a))
			spray(c, p, inward + tangent + UP * 0.3, 20, 3, 0.45, 0.3)
		end)
		mist(c, base, 4, 1.6)
	end)
	-- rain from 0.4 to 5.5
	hold(c, 0.4, 5.1, function(skip)
		rain(c, {
			center = function()
				return base
			end,
			radius = R + 5,
			top = TOP,
			life = 5.1 - skip,
			rate = 190,
			ramp = 0.6,
		})
	end)
	-- the storm answers: a bolt out of the sky onto the caster's raised hand, static crawling over them after
	ArtKit.cue(c, 0.5, function()
		local hp = ArtKit.hand(c, "RightHand")
		bolt(
			c,
			hp + UP * 38 + randomFlat() * 6,
			hp,
			{ w = 0.36, life = 0.3, flick = 3, branches = 4, jag = 0.48 }
		)
		core(c, hp, 3.4, 0.28)
		thunder(c, hp + UP * 3, 1, 45)
		every(c, math.max(0.05, hit - 0.52), 0.06, function()
			bodyArcs(c, c.model, 2, 0.09, 0.08)
		end)
	end)
	-- pre-strikes into the area
	for i, t in { 0.62, 0.76, 0.88 } do
		ArtKit.cue(c, t, function()
			local land = ArtKit.ground(c, around(base, rnd(4, 16), math.random() * TAU) + UP * 3)
			bolt(
				c,
				cloudSpot(),
				land.pos + UP * 0.2,
				{ w = 0.3, life = 0.2, flick = 2, branches = 1 }
			)
			core(c, land.pos + UP * 0.8, 2.6, 0.2)
			spider(c, land, 3, 4, 0.13, 0.18)
			if i == 3 then
				thunder(c, land.pos + UP * 3, 0.6)
			end
		end)
	end
	-- the funnel's tip reaches down out of the cloud
	ArtKit.cue(c, hit - 0.1, function()
		FX.mesh(kit("ak_funnel", "fx_shell"), {
			cf = CFrame.new(base + UP * (TOP - 1.5)),
			toCF = CFrame.new(base + UP * (TOP - 6)),
			size = Vector3.new(16, 3, 16),
			toSize = Vector3.new(22, 12, 22),
			color = SEA_DEEP,
			material = GLASS,
			t = 0.3,
			toT = 0.45,
			life = 0.12,
			ease = "in",
			spin = 2.5,
		})
	end)

	-- release: the colossal bolt, the funnel touches down, the shockwave
	ArtKit.cue(c, hit, function()
		local cl = box.cloud
		if cl then
			cl.flash(6)
		end
		thunder(c, base + UP * 8, 1, 60)
		ArtKit.punch(c, base, "ultimate", BOLT)
		bolt(
			c,
			base + UP * TOP,
			base + UP * 0.2,
			{ w = 1.1, life = 0.48, flick = 5, branches = 6, glow = true, steps = 12 }
		)
		strike(c, g, 16)
		core(c, base + UP * 2, 9, 0.42)
		groundRing(c, base, 3, R * 2.1, 1, nil, 0.02, 1.3)
		groundRing(c, base, 2, R * 1.5, 0.6, BOLT, 0.1, 1.6)
		foamRing(c, base + UP * 0.5, 2, 12, 0.55, { height = 1.4, t0 = 0.12 })
		crown(c, base, g.normal, 8, 1)
		local pts: { Vector3 } = {}
		for i = 1, 10 do
			table.insert(pts, around(base, 3, i / 10 * TAU) + UP * 0.5)
		end
		spray(c, pts, UP * 0.5 + randomFlat() * 0.2, 40, 34, 0.75, 0.9)
		mistRing(c, base, R * 1.1, 7, 1.4)
		WaterFX.wet(base, g.normal, R * 2, 7)
	end)
	hold(c, hit, collapse - hit + 0.6, function(skip)
		local standLife = math.max(0.2, collapse - hit - skip)
		local fun = kit("ak_funnel", "fx_shell")
		local mid = base + UP * (TOP * 0.5)
		-- the outer funnel drops into place, then stands spinning; an inner one counter-spins inside it
		FX.mesh(fun, {
			cf = CFrame.new(base + UP * (TOP - 6)),
			toCF = CFrame.new(mid),
			size = Vector3.new(22, 12, 22),
			toSize = Vector3.new(28, TOP, 28),
			color = SEA,
			material = GLASS,
			t = 0.32,
			toT = 0.28,
			life = 0.16,
			ease = "out",
			spin = 3.4,
		})
		FX.after(0.15, function()
			FX.mesh(fun, {
				cf = CFrame.new(mid),
				size = Vector3.new(28, TOP, 28),
				color = SEA,
				material = GLASS,
				t = 0.28,
				toT = 0.5,
				fadeAt = 0.9,
				life = standLife,
				spin = 3.4,
			})
			FX.mesh(fun, {
				cf = CFrame.new(mid - UP * 1),
				size = Vector3.new(17, TOP - 1.5, 17),
				color = SEA_DEEP,
				material = GLASS,
				t = 0.45,
				toT = 0.7,
				fadeAt = 0.9,
				life = standLife,
				spin = -5,
			})
		end)
		-- six bodies of sea spiralling up round it, narrow at the ground and wide at the cloud (two of them white
		-- water: spume torn off the sea)
		for k = 1, 6 do
			local a0 = k * TAU / 6
			sea(c, {
				path = function(e, u)
					local gr = 1 - (1 - math.min(1, e / 0.3)) ^ 3
					local a = a0 + e * 3.4 + u * 7
					local rr = 3.2 + u * 11
					return around(base, rr, a) + UP * (0.5 + u * (TOP - 1.5) * gr)
				end,
				width = function(e)
					return 2.9 * math.min(1, 0.5 + e / 0.2)
				end,
				life = standLife + 0.05,
				thin = "near",
				t = if k % 3 == 2 then 0.3 else 0.2,
				color = if k % 3 == 2 then FOAM else SEA,
			})
		end
		-- the funnel lifts back up into the cloud as it breaks
		FX.after(standLife, function()
			FX.mesh(fun, {
				cf = CFrame.new(mid),
				toCF = CFrame.new(base + UP * (TOP + 2)),
				size = Vector3.new(28, TOP, 28),
				toSize = Vector3.new(22, 4, 22),
				color = SEA,
				material = GLASS,
				t = 0.5,
				toT = 1,
				life = 0.5,
				ease = "in",
				spin = 3,
			})
		end)
	end)

	-- lightning crawling across the underside of the wheel the whole time it's there
	ArtKit.cue(c, 0.25, function()
		every(c, 4.6, 0.3, function()
			local cl = box.cloud
			if cl then
				skyCrawl(c, cl, 0.26)
			end
		end)
	end)
	-- spume torn off the sea and whirled round the funnel while it stands
	ArtKit.cue(c, hit, function()
		every(c, collapse - hit, 0.03, function()
			for _ = 1, 2 do
				local a = math.random() * TAU
				local rr = rnd(5, R - 2)
				local h = rnd(0.4, 11)
				local p = around(base, rr, a) + UP * h
				local q = around(base, rr * 0.92, a + 5.5 / rr) + UP * (h + rnd(1, 2.5))
				streak(p, q, 0.2, 4, if math.random() < 0.5 then FOAM else SPRAY, 0.22)
			end
		end)
	end)

	-- the seven hits: lightning hammering the area (one of every pair running down the funnel itself, lighting it up
	-- from inside), each dragging the sea in toward the funnel
	for i, t in times do
		ArtKit.cue(c, t, function()
			local p = if i == 1 then base else around(base, rnd(6, R - 2), math.random() * TAU)
			local land = ArtKit.ground(c, p + UP * 3)
			local big = i == 1 or i == #times
			if i > 1 then
				bolt(c, cloudSpot(), land.pos + UP * 0.2, {
					w = if big then 0.95 else 0.7,
					life = 0.26,
					flick = 2,
					branches = 3,
				})
				strike(c, land, if big then 11 else 8)
				crown(c, land.pos, land.normal, 3.5, 1.2, 10)
				spray(c, land.pos + UP * 0.5, UP, 22, 6, 0.55, 0.8)
				thunder(c, land.pos + UP * 3, if big then 1 else 0.7, 45)
				ArtKit.punch(c, land.pos, "heavy", BOLT)
			end
			if i % 2 == 0 then
				local a = math.random() * TAU
				bolt(
					c,
					around(base, 13, a) + UP * (TOP - 1),
					around(base, 3.5, a + 1.2) + UP * 0.5,
					{
						w = 0.45,
						life = 0.22,
						flick = 2,
						branches = 2,
						jag = 0.28,
					}
				)
			end
			FX.mesh(kit("ak_funnel", "fx_shell"), {
				cf = CFrame.new(base + UP * (TOP * 0.5)),
				size = Vector3.new(29, TOP + 0.5, 29),
				color = BOLT,
				toColor = BOLT_GLOW,
				material = NEON,
				t = 0.72,
				toT = 1,
				life = 0.16,
				spin = 3.4,
			})
			local cl = box.cloud
			if cl then
				cl.flash(2)
			end
			FX.mesh("decal", {
				tex = "ring",
				cf = CFrame.new(base + UP * 0.09),
				size = Vector3.new(R * 2.2, 0.05, R * 2.2),
				toSize = Vector3.new(12, 0.05, 12),
				color = FOAM,
				glow = 1.1,
				t = 0.15,
				toT = 1,
				life = 0.36,
				ease = "in",
			})
			local pts: { Vector3 } = {}
			for k = 1, 4 do
				table.insert(pts, around(base, 6, k / 4 * TAU + math.random()) + UP * 0.4)
			end
			spray(c, pts, UP + randomFlat() * 0.3, 26, 6, 0.5, 0.4)
		end)
	end

	-- collapse: the water crashes down, a crown at the centre, a ring wave of sea races out with foam, mist
	ArtKit.cue(c, collapse + 0.15, function()
		crown(c, base, g.normal, 9, 0.9)
		for k = 1, 6 do
			local a0 = k * TAU / 6 + rnd(-0.1, 0.1)
			sea(c, {
				path = function(e, u)
					local kk = 1 - (1 - math.min(1, e / 0.75)) ^ 2
					local rr = 6 + 26 * kk
					local a = a0 + (u - 0.5) * (1.15 + 0.1 * kk)
					return around(base, rr, a)
						+ UP * (0.6 + math.sin(u * math.pi) * 1.6 * (1 - kk * 0.6))
				end,
				width = function(e)
					return 2.4 * math.min(1, 0.4 + e / 0.1)
				end,
				life = 0.75,
				t = 0.16,
				ripple = 0.9,
			})
		end
		groundRing(c, base, 7, 37, 1, nil, 0.08)
		local pts: { Vector3 } = {}
		for i = 1, 12 do
			table.insert(pts, around(base, 7, i / 12 * TAU) + UP * 0.6)
		end
		spray(c, pts, UP * 0.4 + randomFlat() * 0.2, 34, 30, 0.7, 0.8)
		mistRing(c, base, R * 1.2, 8, 1.6)
		ArtKit.punch(c, base, "heavy", BOLT)
	end)

	-- aftermath: lightning crawling over the soaked ground, the last bolts flickering inside the cloud
	hold(c, collapse + 0.1, 3, function(skip)
		wetArcs(c, g, R - 2, 3 - skip, 0.3)
		for k = 1, 4 do
			WaterFX.wet(around(base, 16, k / 4 * TAU + 0.5), g.normal, 14, 6)
		end
	end)
	for _, t in { 3.2, 4.1 } do
		ArtKit.cue(c, t, function()
			local cl = box.cloud
			if cl then
				cl.flash(3)
				bolt(c, cl.spot(), cl.spot(), { w = 0.28, life = 0.2, flick = 2 })
			end
		end)
	end
end

-- ------------------------------------------------------------------ F: Wave Ride

local function waveRide(c: Ctx)
	local spec = c.spec
	local hit = spec.hitAt
	local life = ArtKit.ride(spec)
	local r0 = ArtKit.root(c)
	if not r0 then
		return
	end
	local drop = r0.Position.Y - ArtKit.ground(c, r0.Position).pos.Y
	local function feet(): Vector3
		local r = ArtKit.root(c)
		return if r then r.Position - UP * drop else r0.Position - UP * drop
	end

	-- rumble: water swirls up round the feet, foam spreads, static
	ArtKit.cue(c, 0, function()
		groundRing(c, feet(), 1, 6, 0.5)
		every(c, math.max(0.05, hit - 0.02), 0.05, function(e)
			local p = feet()
			local pts: { Vector3 } = {}
			for i = 1, 3 do
				table.insert(pts, around(p, 1.6, i / 3 * TAU + e * 9) + UP * 0.2)
			end
			spray(c, pts, UP + randomFlat() * 0.3, 14, 4, 0.4, 0.3)
		end)
	end)
	for _, t in { 0.1, 0.2 } do
		ArtKit.cue(c, t, function()
			crackle(c, feet() + UP * 0.5, 1.4, 2, 0.08, 0.07)
		end)
	end

	-- release: water erupts under the caster, struck by lightning
	ArtKit.cue(c, hit, function()
		local p = feet()
		crown(c, p, UP, 3, 1.1)
		spray(c, p + UP * 0.5, UP, 20, 16, 0.55, 0.7)
		groundRing(c, p, 2, 10, 0.65)
		bolt(
			c,
			p + UP * 24 + randomFlat() * 3,
			p + UP * 0.3,
			{ w = 0.4, life = 0.24, flick = 2, branches = 2, glow = true }
		)
		core(c, p + UP * 1.2, 3.4, 0.24)
		thunder(c, p + UP * 3, 0.8)
		ArtKit.punch(c, p, "skill", BOLT)
		WaterFX.wet(p, UP, 8, 5)
	end)

	-- the ride: a board of storm water underfoot with a V of white-capped wake spreading behind it and a foam crest at
	-- its nose, foam left on the ground, spray off the sides, wind rushing past, a soaked trail, and a squall cloud
	-- following overhead, raining and striking the wake
	hold(c, hit, life, function(skip)
		local rideLife = math.max(0.2, life - skip)
		local r = ArtKit.root(c)
		if not r then
			return
		end
		local track = FX.track(r, Vector3.new(0, -drop + 0.2, 0), 0.8)
		sea(c, {
			update = function()
				track.record()
			end,
			path = function(e, u)
				return track.at(u * 0.45) + UP * (math.sin(e * 9 + u * 7) * 0.3 + u * 0.5)
			end,
			width = function()
				return 2.6
			end,
			life = rideLife,
			t = 0.18,
		})
		-- the wake: two arms of white-capped sea spreading back from the board in a V, low on the ground (a wave sheet
		-- behind the rider stood between the camera and the rider like a slab in two checks)
		for _, sgn in { 1, -1 } do
			sea(c, {
				path = function(e, u)
					local rr = ArtKit.root(c)
					local cf = if rr then rr.CFrame else r0.CFrame
					local f = ArtKit.flat(cf.LookVector)
					local side = f:Cross(UP)
					local back = track.at(u * 0.32)
					return back
						+ side * sgn * (0.6 + u * 3.8)
						+ UP * (0.25 + math.sin(e * 8 + u * 6) * 0.15)
						- f * u * 0.6
				end,
				width = function()
					return 1.3
				end,
				life = rideLife,
				thin = "far",
				t = 0.22,
				color = if sgn > 0 then SEA else SEA:Lerp(FOAM, 0.25),
			})
		end
		-- a crest of foam curling at the board's nose
		local crest = kit("ak_slash", "crescent")
		local cf0, cs0 =
			arc(crest, Vector3.new(0, -drop + 0.4, -1.2), Vector3.new(0, 0.2, -1), UP, 2.2, 0.45)
		FX.mesh(crest, {
			follow = r,
			cf = cf0,
			size = cs0,
			color = FOAM,
			material = NEON,
			t = 0.2,
			toT = 1,
			fadeAt = 0.92,
			life = rideLife,
		})
		-- the squall cloud follows with a lag
		local function over(): Vector3
			local rr = ArtKit.root(c)
			local f = if rr then ArtKit.flat(rr.CFrame.LookVector) else Vector3.zero
			return feet() + UP * 9 + f * 2.5
		end
		local st = { at = over(), last = 0 }
		tick(c, rideLife + 1.2, function(e)
			local dt = math.clamp(e - st.last, 0, 0.1)
			st.last = e
			if e < rideLife then
				st.at = st.at:Lerp(over(), math.min(1, dt * 2.5))
			end
		end)
		local cl = stormCloud(c, {
			at = function()
				return st.at
			end,
			layout = puffs(4, 3, 0, 4, 6),
			life = rideLife + 1.1,
			grow = 0.4,
			fade = 1,
			spin = 0.7,
			flicker = 2,
		})
		rain(c, {
			center = function()
				return st.at - UP * 9
			end,
			radius = 5,
			top = 9,
			life = rideLife + 0.4,
			rate = 50,
			ramp = 0.4,
		})
		local wake = kit("ak_slash", "crescent")
		local acc = { wet = 0 }
		every(c, rideLife, 0.07, function(e)
			local rr = ArtKit.root(c)
			if not rr then
				return
			end
			local f = ArtKit.flat(rr.CFrame.LookVector)
			local side = f:Cross(UP)
			local p = rr.Position - UP * drop
			-- spray off both sides, and wind rushing back past
			spray(
				c,
				{ p - f * 1.5 + side * 1.5, p - f * 1.5 - side * 1.5 },
				UP - f * 0.6,
				16,
				4,
				0.4,
				0.45
			)
			local q = p + side * rnd(-4, 4) + UP * rnd(0.5, 4) + f * 3
			FX.mesh("cylinder", {
				cf = alongX(q, f),
				size = Vector3.new(5, 0.1, 0.1),
				color = FOAM,
				material = NEON,
				t = 0.45,
				toT = 1,
				life = 0.2,
				vel = -f * 55,
			})
			-- the foam wake left in a V on the ground
			for _, s in { 1, -1 } do
				local at = p - f * 2.2 + side * s * 1.4 + UP * 0.12
				local fc, fs = arc(wake, at, (side * s - f * 0.6).Unit, UP, 1.6, 0.3)
				FX.mesh(wake, {
					cf = fc,
					size = fs,
					color = FOAM,
					material = NEON,
					t = 0.3,
					toT = 1,
					life = 0.6,
				})
			end
			if e >= acc.wet then
				acc.wet = e + 0.35
				WaterFX.wet(p, UP, 5, 4)
			end
		end)
		-- lightning flicks into the wake
		for _, t in { 0.9, 1.8, 2.7, 3.6 } do
			if t < rideLife then
				FX.after(t, function()
					local rr = ArtKit.root(c)
					if not rr then
						return
					end
					local f = ArtKit.flat(rr.CFrame.LookVector)
					local land =
						ArtKit.ground(c, rr.Position - f * rnd(4, 6.5) + randomFlat() * 1.5)
					bolt(
						c,
						cl.spot(),
						land.pos + UP * 0.2,
						{ w = 0.32, life = 0.2, flick = 2, branches = 1 }
					)
					cl.flash(2)
					spider(c, land, 4, 4, 0.13, 0.2)
					thunder(c, land.pos + UP * 2, 0.5)
				end)
			end
		end
		-- the end: the wave crashes forward
		FX.after(rideLife, function()
			local rr = ArtKit.root(c)
			if not rr then
				return
			end
			local f = ArtKit.flat(rr.CFrame.LookVector)
			local p = rr.Position - UP * drop + f * 2
			crown(c, p, UP, 3.5, 1.1)
			spray(c, p + UP * 0.5, f + UP * 0.8, 22, 18, 0.55, 0.6)
			groundRing(c, p, 2, 10, 0.75)
			local g = ArtKit.ground(c, p)
			wetArcs(c, g, 3, 1.2, 0.25)
		end)
	end)
end

-- ------------------------------------------------------------------ M1 (Water_M1_1 to 4)

type M1Shape = { parts: { string }, side: number, sweep: boolean?, finisher: boolean? }
local M1: { M1Shape } = {
	{ parts = { "LeftHand" }, side = -1 },
	{ parts = { "RightHand" }, side = 1 },
	{ parts = { "RightHand" }, side = 0, sweep = true },
	{ parts = { "LeftHand", "RightHand" }, side = 0, finisher = true },
}

-- a rope of storm water dragged off the striking palm along its whole swing; after the strike its tail runs in to
-- where the palm stopped and it falls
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
		local keep, linger = 0.15, 0.14
		sea(c, {
			update = function(e)
				if e <= span then
					tr.record()
				end
			end,
			path = function(e, u)
				local over = math.max(0, e - span)
				local k = math.min(1, over / linger)
				return tr.at(over + u * math.min(keep, e) * (1 - 0.6 * k))
			end,
			width = function(e)
				return w * math.clamp(e / 0.04, 0.3, 1)
			end,
			life = span + linger * 0.6,
		})
	end)
end

local function m1(c: Ctx)
	local spec = c.spec
	local idx = math.clamp(spec.index, 1, #M1)
	local m = M1[idx]
	local hit = spec.hitAt
	for _, name in m.parts do
		handTrail(c, name, 0.03, hit + 0.06, if m.finisher then 0.95 else 0.8)
	end
	ArtKit.cue(c, 0.06, function()
		for _, name in m.parts do
			crackle(c, ArtKit.hand(c, name), 0.9, 2, 0.07, 0.06)
		end
	end)
	ArtKit.cue(c, hit, function()
		local r = ArtKit.root(c)
		if not r then
			return
		end
		local fwd, right = ArtKit.basis(c)
		local chest = r.Position + UP * 0.9
		if not seen(c, chest) then
			return
		end
		local body = kit("ak_blade", "crescent")
		local edge = kit("ak_slash", "crescent")
		if m.sweep then
			-- the palm's flat sweep: a blade of storm water across the front, right to left
			local c0 = chest + fwd * 0.8 + right * 1.2
			local c1 = chest + fwd * 3 - right * 0.4
			local nrm = (UP * 0.85 - fwd * 0.45).Unit
			local b0, b1 = (fwd + right).Unit, (fwd - right * 0.6).Unit
			blade(c, c0, c1, b0, b1, nrm, 1.8, 4.2, 0.32)
			arcBody(c, c0, c1, b0, b1, nrm, 1.8, 4.2, 0.2, 0.9)
			FX.after(0.06, function()
				spray(c, c1 - right * 3.6, fwd - right * 0.8 + UP * 0.3, 22, 9, 0.5, 0.5)
				crown(c, c1 + fwd * 3, -fwd, 1.8, 1.6, 8)
				edgeArc(c, c1, b1, nrm, 4.4, 0.13)
			end)
			ArtKit.punch(c, c1, "light", BOLT)
			return
		end
		if m.finisher then
			-- both palms throw storm water forward, a blade faces the camera, and a bolt drops onto the target
			for _, name in m.parts do
				local hp = ArtKit.hand(c, name)
				sea(c, {
					path = function(e, u)
						local reach = 5 * math.min(1, e / 0.1)
						return hp + fwd * (u * reach) + UP * (math.sin(u * math.pi) * 0.4)
					end,
					width = function()
						return 1.3
					end,
					life = 0.26,
				})
			end
			local cc = chest + fwd * 2.2
			blade(
				c,
				cc - fwd * 0.6,
				cc + fwd * 1.2,
				UP + right * 0.2,
				UP - right * 0.2,
				(-fwd + UP * 0.4).Unit,
				2.4,
				4.2,
				0.34
			)
			local g = ArtKit.ground(c, r.Position + fwd * 5)
			FX.after(0.02, function()
				bolt(
					c,
					g.pos + UP * 14 + randomFlat() * 2,
					g.pos + UP * 0.2,
					{ w = 0.55, life = 0.24, flick = 2, branches = 3 }
				)
				strike(c, g, 7)
				crown(c, g.pos, g.normal, 3, 1.2)
				groundRing(c, g.pos, 1, 7, 0.55)
				spider(c, g, 5, 4.5, 0.14, 0.2)
				spray(c, g.pos + UP * 0.5, UP, 18, 10, 0.5, 0.7)
				thunder(c, g.pos + UP * 2, 0.7)
				WaterFX.wet(g.pos, g.normal, 7, 4)
				wetArcs(c, g, 2.5, 0.8, 0.15)
			end)
			ArtKit.punch(c, g.pos, "skill", BOLT)
			return
		end
		-- palms 1 and 2: a foam crescent stood up across the view (left of the head, then right), a dark blade under
		-- it, a static snap from the palm, drops, a small crown
		local side = m.side
		local hp = ArtKit.hand(c, m.parts[1])
		local cc = chest + fwd * 1.8 + right * side * 0.5
		local nrm = (-fwd + UP * 0.4).Unit
		local b = (UP * 0.6 + right * side * 0.8).Unit
		local f0, s0 = arc(body, cc, b, nrm, 1.8, 1.1)
		local f1, s1 = arc(body, cc + fwd * 2, b, nrm, 3.2, 0.9)
		FX.mesh(body, {
			cf = f0,
			toCF = f1,
			size = s0,
			toSize = s1,
			color = SEA,
			material = GLASS,
			t = 0.15,
			toT = 1,
			fadeAt = 0.4,
			life = 0.26,
			ease = "expo",
		})
		local e0, es0 = arc(edge, cc, b, nrm, 1.95, 0.4)
		local e1, es1 = arc(edge, cc + fwd * 2, b, nrm, 3.45, 0.3)
		FX.mesh(edge, {
			cf = e0,
			toCF = e1,
			size = es0,
			toSize = es1,
			color = FOAM,
			material = NEON,
			t = 0.1,
			toT = 1,
			fadeAt = 0.35,
			life = 0.24,
			ease = "expo",
		})
		local contact = hp + fwd * 2.2
		-- the palm's water gushes on along the arm's line past the body (it bursts at its head)
		sea(c, {
			path = function(e, u)
				local reach = 5.5 * (1 - (1 - math.min(1, e / 0.1)) ^ 2)
				return hp
					+ fwd * (0.3 + u * reach)
					+ right * side * u * 0.6
					+ UP * (math.sin(u * math.pi) * 0.3)
			end,
			width = function(e)
				return 1.25 * math.min(1, 0.5 + e / 0.05)
			end,
			life = 0.2,
			thin = "near",
		})
		core(c, contact, 2.6, 0.16)
		bolt(
			c,
			hp,
			contact + randomUnit() * 0.4,
			{ w = 0.18, life = 0.14, flick = 2, jag = 0.5, steps = 4, branches = 1 }
		)
		spray(c, contact, fwd + UP * 0.25, 24, 10, 0.5, 0.45)
		crown(c, contact + fwd * 0.6, -fwd, 1.6, 1.6, 8)
		ArtKit.punch(c, contact, "light", BOLT)
	end)
end

-- ------------------------------------------------------------------ hits on a fighter

local TIER_LEVEL: { [string]: number } =
	{ light = 1, heavy = 2, skill = 2, finisher = 3, ultimate = 4 }

-- The storm catches on a fighter Tempest hits: storm water bursts off the body and static crawls over it, sized by
-- tier (the finisher and the ultimate call a bolt down onto them).
local function hit(victim: Model, spec: Spec?, at: Vector3, mine: boolean, tier: string)
	local r = FX.rootOf(victim)
	local centre = if r then r.Position else at
	if FX.detail(centre, true) <= 0 then
		return
	end
	local level = TIER_LEVEL[tier] or 2
	-- the caster's own hits know where the blow came from; the victim's screen doesn't
	local away = UP
	local me = game:GetService("Players").LocalPlayer.Character
	if mine and me and me ~= victim then
		local mr = FX.rootOf(me)
		if mr then
			away = ArtKit.flat(centre - mr.Position)
		end
	end
	local prev = FX.others
	FX.others = false
	local chest = centre + UP * 0.8
	local c: Ctx = {
		model = victim,
		spec = (spec or {}) :: any,
		dir = away,
		point = centre,
		late = 0,
		mine = true,
		pal = T.PALETTES.tempest,
	}
	local g = ArtKit.ground(c, centre)
	-- storm water bursts off the body: drops, a crown blown out the far side, a foam crescent stood across the blow
	spray(c, chest, away + UP * 0.6, 18 + level * 3, 5 + level * 3, 0.5, 0.6)
	if seen(c, chest) then
		WaterFX.crown(chest + away * 0.6, away, 1.6 + level * 0.45, SEA, 1.5, 8)
	end
	local slash = kit("ak_slash", "crescent")
	local sideways = if away.Y > 0.9 then Vector3.xAxis else away:Cross(UP).Unit
	local f0, s0 =
		arc(slash, chest, UP * 0.6 + sideways * 0.4, -away + UP * 0.2, 1.8 + level * 0.3, 0.4)
	local f1, s1 = arc(
		slash,
		chest + away * 0.8,
		UP * 0.6 + sideways * 0.4,
		-away + UP * 0.2,
		2.8 + level * 0.45,
		0.3
	)
	FX.mesh(slash, {
		cf = f0,
		toCF = f1,
		size = s0,
		toSize = s1,
		color = FOAM,
		material = NEON,
		t = 0.1,
		toT = 1,
		fadeAt = 0.35,
		life = 0.26,
		ease = "expo",
	})
	core(c, chest, 1.8 + level * 0.6, 0.18)
	-- static crawls over the soaked body (re-struck on the heavier tiers)
	bodyArcs(c, victim, 2 + level, 0.1 + level * 0.02, 0.1)
	if level >= 2 then
		for k = 1, 2 do
			FX.after(k * 0.09, function()
				bodyArcs(c, victim, 2 + level, 0.1, 0.09)
			end)
		end
		foamRing(c, chest, 1, 3 + level, 0.32, { up = away, height = 0.5 })
		WaterFX.wet(g.pos, g.normal, 4 + level * 1.5, 4)
	end
	-- the storm answers: lightning down onto the fighter (heavier tiers from higher, thicker)
	if level >= 2 then
		local tall = ({ 0, 9, 14, 24 })[level] or 9
		bolt(c, centre + UP * tall + randomFlat() * 2, chest + UP * 0.6, {
			w = ({ 0, 0.3, 0.45, 0.65 })[level] or 0.3,
			life = 0.22,
			flick = 2,
			branches = level - 1,
		})
		strike(c, g, 3 + level * 1.8)
		if level >= 3 then
			groundRing(c, g.pos, 0.8, 3.5 + level, 0.45)
			thunder(c, chest, if level >= 4 then 0.7 else 0.4, 30)
		end
	end
	FX.others = prev
end

-- ------------------------------------------------------------------ the server's effects

-- deflect: a shot bounced off Eye of the Storm's wall. The wall's lightning swats it: a bolt from the storm wall in
-- the shot's direction onto the point, a flash, a foam ring stood up facing out, spray thrown back out.
local function effect(id: string, at: Vector3, target: Instance?): boolean
	if id ~= "deflect" then
		return false
	end
	local model = if target and target:IsA("Model") then target else nil
	if not model then
		return false
	end
	local mine = FX.isMine(model)
	if FX.detail(at, mine) <= 0 then
		return true
	end
	local r = FX.rootOf(model)
	local out = if r then ArtKit.flat(at - r.Position) else UP
	local c: Ctx = {
		model = model,
		spec = {} :: any,
		dir = out,
		point = at,
		late = 0,
		mine = mine,
		pal = T.PALETTES.tempest,
	}
	local prev = FX.others
	FX.others = not mine
	local wall = (if r then r.Position else at) + out * 15 + UP * 5
	bolt(c, wall, at, { w = 0.3, life = 0.2, flick = 2, branches = 1 })
	core(c, at, 3, 0.2)
	foamRing(c, at, 0.8, 4.5, 0.3, { up = out, height = 0.5 })
	spray(c, at, out + UP * 0.3, 24, 10, 0.45, 0.5)
	crown(c, at, out, 1.4, 1.6, 8)
	thunder(c, at, 0.5, 30)
	FX.others = prev
	return true
end

-- ------------------------------------------------------------------ the module

local MOVES: { [string]: (c: Ctx) -> () } = {
	squall_blade = squall,
	waterspout_lance = lance,
	eye_of_the_storm = eye,
	typhoon = typhoon,
	wave_ride = waveRide,
}

local function cast(c: Ctx)
	local fn = MOVES[c.spec.id]
	if not fn then
		return
	end
	local ok, err = pcall(fn :: any, c)
	if not ok then
		warn(`[Tempest] {c.spec.id}: {err}`)
	end
end

local function chain(c: Ctx)
	local ok, err = pcall(m1 :: any, c)
	if not ok then
		warn(`[Tempest] m1: {err}`)
	end
end

local function onHit(victim: Model, spec: Spec?, at: Vector3, mine: boolean, tier: string)
	local ok, err = pcall(hit :: any, victim, spec, at, mine, tier)
	if not ok then
		warn(`[Tempest] hit: {err}`)
	end
end

local function onEffect(id: string, at: Vector3, target: Instance?): boolean
	local ok, res = pcall(effect, id, at, target)
	if not ok then
		warn(`[Tempest] effect: {res}`)
		return false
	end
	return res == true
end

local Tempest: ArtsRegistry.ArtModule = {
	cast = cast,
	m1 = chain,
	effect = onEffect,
	hit = onHit,
}

return Tempest
