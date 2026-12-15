--!strict
-- Ghostfire (fire, legendary): the Spectral Fire Art, the Arts overhaul's Ghostfire module (2026-11-09;
-- docs/ARTS_OVERHAUL.md; the look and every beat are in docs/arts/ghostfire.md). Ghost fire is cold fire that remembers
-- being alive, and every move moves the same way:
--   gather  wisps of light with faint faces (two dark eye holes, nothing more) spiral in to the hands;
--   drift   the fire burns the wrong way: tongues lean, curl sideways and droop, turn round their own roots, pour down
--           off a crest like a willow; nothing climbs the way flame should, and its motes sink like snow;
--   linger  a cold light tints the ground and stays, ghost flames burn on with no fuel, wisps wander off.
-- Translucent cyan-green and white with violet in the shadows (every heart has a violet shell). The signature is the
-- Ghost Serpent: a serpent of ghost flame 14 studs wide that coils up round the caster, strikes down the 55-stud line
-- biting six times, leaves a trail of ghost fire and bursts into a storm of wisps. The fire is real 3D (VolumeFX puffs
-- and translucent Neon kit meshes: ak_wisp, ak_flame_a/b/c, ak_head, ak_eye, ak_slash, ak_arc); only the low ghost
-- mist is a soft sheet. Everything runs on effect time through ArtKit (hitstop and the review's slow motion hold it).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ArtKit = require(script.Parent.Parent.ArtKit)
local FX = require(script.Parent.Parent.FX)
local T = require(script.Parent.Parent.FXTemplates)
local VolumeFX = require(script.Parent.Parent.VolumeFX)

type Ctx = ArtKit.Ctx
type Spec = ArtKit.Spec

local Ghostfire = {}

-- ------------------------------------------------------------------ the look

local SPIRIT = Color3.fromHex("#F2FFF9") -- white flame: flare frames and the smallest hearts only
local PALE = Color3.fromHex("#A8FFE6") -- the heart of every ghost flame and wisp
local GHOST = Color3.fromHex("#1CF5AE") -- spectral cyan-green: the body of the fire (the Art's hot colour)
local JADE = Color3.fromHex("#0FB58F") -- deeper teal: flame bodies cooling, the cold light on the ground
local SHADE = Color3.fromHex("#8248FF") -- violet: the shadows in the fire, every shell and rim
local DUSK = Color3.fromHex("#3B1F8C") -- deep violet: the cold end of every ramp
local HOLLOW = Color3.fromHex("#120826") -- near-black violet: the wisps' eye holes
local MIST = Color3.fromHex("#B4E8DE") -- the low ghost mist (the only soft sheet)
local DIM = Color3.fromHex("#352A66") -- the ultimate's tint: the world drops into a dark violet dusk
local DIM_RUN = Color3.fromHex("#262B3D") -- a light neutral dusk through the serpent's run (violet muddied its cyan)
-- the heart colour of tongues, wisps and crescents (round 1: PALE hearts washed out to white against a bright sky
-- while the violet shells read loudest; the hearts are mint now, the shells a thinner fringe)
local CORE = GHOST:Lerp(PALE, 0.4)
local UP = Vector3.yAxis

-- VolumeFX ramps (ghost fire is translucent: half see-through puffs layer into a glow)
local FIRE = { PALE, GHOST, JADE, SHADE, DUSK }
local FIRE_A = { 0.45, 0.5, 0.62, 0.8, 1 }
local HEART = { SPIRIT, PALE, GHOST }
local HEART_A = { 0.15, 0.3, 1 }
local GLOW = { GHOST, JADE, SHADE }
local GLOW_A = { 0.72, 0.82, 1 }
local MOTE = { PALE, SHADE, DUSK }
local MOTE_A = { 0.05, 0.35, 1 }

-- ------------------------------------------------------------------ plumbing

local tryCall: (fn: () -> ()) -> (boolean, any) = pcall :: any

local reported: { [string]: boolean } = {}
local function report(where: string, err: any)
	local key = where .. tostring(err)
	if not reported[key] then
		reported[key] = true
		warn("[Ghostfire] " .. where .. ": " .. tostring(err))
	end
end

-- fn at `t` seconds into the cast (a late cast skips what is long over), drawn as the caster's.
local function cue(c: Ctx, t: number, fn: () -> ())
	ArtKit.cue(c, t, function()
		local ok, err = tryCall(fn)
		if not ok then
			report("cue", err)
		end
	end)
end

-- fn right away (a cue at 0 is skipped by a late cast; the pieces a whole move rides on must not be), as the caster's.
local function now(c: Ctx, fn: () -> ())
	local prev = FX.others
	FX.others = not c.mine
	local ok, err = tryCall(fn)
	FX.others = prev
	if not ok then
		report("cast", err)
	end
end

-- fn `dt` seconds of effect time from now (inside a cue: a nested cue would count from the cast's start).
local function after(dt: number, fn: () -> ())
	FX.after(math.max(0, dt), function()
		local ok, err = tryCall(fn)
		if not ok then
			report("after", err)
		end
	end)
end

-- An Art kit piece that hasn't arrived yet is drawn with a main-kit stand-in.
local STAND_IN: { [string]: string } = {
	ak_wisp = "flame",
	ak_flame_a = "flame",
	ak_flame_b = "flame",
	ak_flame_c = "flame",
	ak_head = "orb",
	ak_eye = "orb",
	ak_slash = "crescent",
	ak_arc = "crescent",
	ak_torus = "ring",
}

local function piece(name: string): string?
	if string.sub(name, 1, 3) ~= "ak_" or ArtKit.has(name) then
		return name
	end
	return STAND_IN[name]
end

local function kmesh(name: string, o: FX.MeshOpts): FX.Handle?
	local real = piece(name)
	if not real then
		return nil
	end
	return FX.mesh(real, o)
end

-- A piece this module moves itself every frame (see drive): hidden until its driver places it. Its life must outlast
-- the driver (the driver hands it back to the pool when it ends).
type Piece = { h: FX.Handle }

local function dmesh(name: string, at: Vector3, color: Color3, life: number): Piece?
	local real = piece(name)
	if not real then
		return nil
	end
	return {
		h = FX.mesh(real, {
			cf = CFrame.new(at),
			size = Vector3.one * 0.1,
			color = color,
			t = 1,
			toT = 1,
			life = life,
		}),
	}
end

-- Someone else's effect fades by the viewer's opacity setting (FX.mesh does this for what it animates itself).
local function seenT(t: number): number
	if FX.others and FX.settings.otherOpacity < 1 then
		return t + (1 - t) * (1 - FX.settings.otherOpacity)
	end
	return t
end

local function place(p: Piece?, cf: CFrame, size: Vector3, t: number, color: Color3?)
	if not p then
		return
	end
	local part = p.h.part
	part.CFrame = cf
	part.Size = size
	part.Transparency = seenT(math.clamp(t, 0, 1))
	if color then
		part.Color = color
	end
end

local function hide(p: Piece?)
	if p then
		p.h.part.Transparency = 1
	end
end

-- fn(e) every frame for `life` seconds, drawn as the caster's; then the pieces go back to the pool. fn returns false to
-- end early. A runtime error ends this driver, never the frame.
local function drive(c: Ctx, life: number, pieces: { Piece }, fn: (e: number) -> boolean?)
	local done = false
	local function finish()
		if done then
			return
		end
		done = true
		for _, q in pieces do
			FX.release(q.h)
		end
	end
	ArtKit.tickAs(c, life + 0.15, function(e)
		if done then
			return
		end
		if e >= life then
			finish()
			return
		end
		local ok, res = pcall(fn, e)
		if not ok then
			report("driver", res)
			finish()
		elseif res == false then
			finish()
		end
	end)
end

-- fn(e) about every `step` seconds of effect time for `life` (guarded the same way).
local function every(c: Ctx, life: number, step: number, fn: (e: number) -> boolean?)
	local done = false
	ArtKit.every(c, life, step, function(e)
		if done then
			return
		end
		local ok, res = pcall(fn, e)
		if not ok then
			report("every", res)
			done = true
		elseif res == false then
			done = true
		end
	end)
end

-- ------------------------------------------------------------------ small maths

local function rnd(a: number, b: number): number
	return a + (b - a) * math.random()
end

local function clamp01(x: number): number
	return math.clamp(x, 0, 1)
end

local function easeOut(k: number): number
	local a = clamp01(k)
	return 1 - (1 - a) * (1 - a)
end

local function smooth(k: number): number
	local a = clamp01(k)
	return a * a * (3 - 2 * a)
end

local function easeBack(k: number): number
	local c1 = 1.7
	local a = clamp01(k)
	return 1 + (c1 + 1) * (a - 1) ^ 3 + c1 * (a - 1) ^ 2
end

local function unitOr(v: Vector3, fallback: Vector3): Vector3
	return if v.Magnitude > 1e-4 then v.Unit else fallback
end

-- A unit vector square to d (level when it can be).
local function square(d: Vector3): Vector3
	local a = d:Cross(UP)
	if a.Magnitude < 1e-3 then
		a = d:Cross(Vector3.xAxis)
	end
	return a.Unit
end

local function bezier(a: Vector3, b: Vector3, q: Vector3, k: number): Vector3
	local u = 1 - k
	return a * (u * u) + b * (2 * u * k) + q * (k * k)
end

local function flatUnit(v: Vector3, fallback: Vector3): Vector3
	return unitOr(Vector3.new(v.X, 0, v.Z), fallback)
end

-- A frame at p looking along d (up held level unless d is near vertical, then `upHint`).
local function lookAlong(p: Vector3, d: Vector3, upHint: Vector3): CFrame
	local u = if math.abs(unitOr(d, UP):Dot(UP)) > 0.97 then upHint else UP
	return CFrame.lookAt(p, p + d, u)
end

-- ------------------------------------------------------------------ the camera

-- Toward the camera behind the caster, tilted up (what "facing the camera" means for a caster's piece).
local function backFace(c: Ctx, tilt: number?): Vector3
	local fwd = ArtKit.basis(c)
	return (-fwd + UP * (tilt or 0.45)).Unit
end

-- Toward this viewer's own camera (faces, hit marks and bursts read for whoever is looking).
local function toCam(at: Vector3, fallback: Vector3): Vector3
	local cam = workspace.CurrentCamera
	if cam then
		local d = cam.CFrame.Position - at
		if d.Magnitude > 1e-3 then
			return d.Unit
		end
	end
	return fallback
end

-- How far `at` sits on this viewer's side of `center` (0 behind or beside, 1 straight between): what rings the caster
-- is drawn fainter there, so the fighter stays a dark silhouette and the far side blazes behind them.
local function nearSide(at: Vector3, center: Vector3): number
	local cam = workspace.CurrentCamera
	if not cam then
		return 0
	end
	local a = Vector3.new(at.X - center.X, 0, at.Z - center.Z)
	local b = Vector3.new(cam.CFrame.Position.X - center.X, 0, cam.CFrame.Position.Z - center.Z)
	if a.Magnitude < 1e-3 or b.Magnitude < 1e-3 then
		return 0
	end
	return clamp01((a.Unit:Dot(b.Unit) - 0.25) / 0.75)
end

-- ------------------------------------------------------------------ the ground

local function groundAt(c: Ctx, p: Vector3): FX.Ground
	return ArtKit.ground(c, p + UP * 2)
end

-- Points on a circle round `center`, each dropped to the ground under it.
local function circle(c: Ctx, center: Vector3, r: number, n: number): { Vector3 }
	local out = {}
	local count = ArtKit.n(c, n, center, math.min(n, 3))
	local off = math.random() * math.pi * 2
	for i = 1, count do
		local a = off + (i / count) * math.pi * 2 + rnd(-0.2, 0.2)
		table.insert(out, groundAt(c, ArtKit.onCircle(center, r * rnd(0.85, 1.1), a) + UP).pos)
	end
	return out
end

-- ------------------------------------------------------------------ ghost fire

-- A puff of ghost fire: white heart cooling through cyan-green and teal to violet, half see-through. It drifts where it
-- is thrown and barely climbs (rise near zero or below: ghost fire doesn't rise like flame).
local function ghostPuff(
	at: Vector3,
	vel: Vector3,
	size: number,
	toSize: number,
	life: number,
	minor: boolean?,
	rise: number?
)
	VolumeFX.puff({
		at = at,
		vel = vel,
		size = size,
		toSize = toSize,
		life = life,
		colors = FIRE,
		alpha = FIRE_A,
		rise = rise or 0,
		drag = 2.4,
		flicker = 0.3,
		minor = minor,
	})
end

-- A white-hot heart puff (the core of a stream or a flare).
local function heartPuff(
	at: Vector3,
	vel: Vector3,
	size: number,
	toSize: number,
	life: number,
	minor: boolean?
)
	VolumeFX.puff({
		at = at,
		vel = vel,
		size = size,
		toSize = toSize,
		life = life,
		colors = HEART,
		alpha = HEART_A,
		drag = 3,
		flicker = 0.2,
		minor = minor,
	})
end

-- The glow round ghost fire: big, faint, cyan-green to violet.
local function glowPuff(at: Vector3, vel: Vector3, size: number, toSize: number, life: number)
	VolumeFX.puff({
		at = at,
		vel = vel,
		size = size,
		toSize = toSize,
		life = life,
		colors = GLOW,
		alpha = GLOW_A,
		rise = -1,
		drag = 2,
		minor = true,
	})
end

-- A cold mote: a fleck of pale light that drifts and sinks as it goes violet (ghost fire's embers fall like snow).
local function mote(at: Vector3, vel: Vector3?, size: number?)
	VolumeFX.puff({
		at = at,
		vel = vel or Vector3.new(rnd(-3, 3), rnd(-1, 2), rnd(-3, 3)),
		size = size or rnd(0.22, 0.4),
		toSize = 0.05,
		life = rnd(0.8, 1.4),
		colors = MOTE,
		alpha = MOTE_A,
		rise = -3.5,
		drag = 1.4,
		flicker = 0.4,
		minor = true,
	})
end

-- A burst of ghost fire at `at` (biased along `dir`): puffs flung every way that drift on, a glow, falling motes.
local function burst(c: Ctx, at: Vector3, size: number, n: number, dir: Vector3?, speed: number?)
	if not ArtKit.seen(c, at) then
		return
	end
	local sp = speed or 13
	local count = ArtKit.n(c, n, at, 3)
	for i = 1, count do
		local d = VolumeFX.dir()
		if dir and dir.Magnitude > 1e-3 then
			d = (d + dir.Unit * 1.2).Unit
		end
		local s = size * rnd(0.5, 1)
		ghostPuff(
			at + d * size * 0.25,
			d * sp * rnd(0.45, 1.1),
			s * 0.6,
			s * 1.3,
			rnd(0.45, 0.85),
			i > count * 0.6,
			rnd(-3, 1)
		)
	end
	for _ = 1, math.max(1, math.floor(count / 3)) do
		glowPuff(
			at + VolumeFX.dir() * size * 0.3,
			VolumeFX.dir() * sp * 0.25,
			size * 0.9,
			size * 2,
			rnd(0.55, 0.85)
		)
	end
	for _ = 1, ArtKit.n(c, math.floor(n * 0.4), at, 2) do
		local d = VolumeFX.dir()
		mote(at + d * size * 0.3, d * rnd(6, 14))
	end
end

-- The heart of an impact: a white flash cooling to cyan-green in a teal glow with a violet rim, and a cold light on
-- the ground round it.
local function flare(c: Ctx, at: Vector3, size: number, life: number?)
	if not ArtKit.seen(c, at) then
		return
	end
	local l = life or 0.42
	FX.mesh("ball", {
		cf = CFrame.new(at),
		size = Vector3.one * size * 0.2,
		toSize = Vector3.one * size * 0.75,
		color = SPIRIT,
		toColor = GHOST,
		t = 0.05,
		toT = 1,
		fadeAt = 0.15,
		life = l * 0.6,
		ease = "expo",
	})
	FX.mesh("ball", {
		cf = CFrame.new(at),
		size = Vector3.one * size * 0.4,
		toSize = Vector3.one * size * 1.35,
		color = GHOST,
		toColor = JADE,
		t = 0.55,
		toT = 1,
		fadeAt = 0.1,
		life = l,
		ease = "out",
	})
	FX.mesh("ball", {
		cf = CFrame.new(at),
		size = Vector3.one * size * 0.5,
		toSize = Vector3.one * size * 1.5,
		color = SHADE,
		toColor = DUSK,
		t = 0.85,
		toT = 1,
		life = l * 1.3,
		ease = "out",
	})
	ArtKit.light(at, GHOST, size * 2.6, 4.5, l * 2.2)
end

-- ------------------------------------------------------------------ rings and the cold light

-- A 3D ring racing out (a band of pale light cooling to cyan-green, a violet one just behind it).
local function ghostRing(
	c: Ctx,
	at: Vector3,
	up: Vector3,
	r0: number,
	r1: number,
	life: number,
	delay: number?
)
	ArtKit.ring(c, {
		at = at,
		up = up,
		r0 = r0,
		r1 = r1,
		life = life,
		color = CORE,
		toColor = GHOST,
		height = math.max(0.45, r1 * 0.05),
		t0 = 0.12,
		delay = delay,
		spin = 2,
	})
	ArtKit.ring(c, {
		at = at,
		up = up,
		r0 = r0 * 0.8,
		r1 = r1 * 1.2,
		life = life * 1.3,
		color = SHADE,
		toColor = DUSK,
		height = math.max(0.35, r1 * 0.035),
		t0 = 0.4,
		delay = (delay or 0) + 0.04,
	})
end

-- A shockwave over the ground (or closing in, r0 > r1): the glowing ring decal, pale cyan-green, a violet one behind.
local function groundRing(
	c: Ctx,
	g: FX.Ground,
	r0: number,
	r1: number,
	life: number,
	delay: number?
)
	if not ArtKit.seen(c, g.pos) then
		return
	end
	local cf = FX.onGround(g, math.random() * 6) + g.normal * 0.1
	FX.mesh("decal", {
		tex = "ring",
		cf = cf,
		size = Vector3.new(r0 * 2, 0.05, r0 * 2),
		toSize = Vector3.new(r1 * 2, 0.05, r1 * 2),
		color = PALE,
		toColor = GHOST,
		glow = 2,
		t = 0.05,
		toT = 1,
		fadeAt = 0.3,
		life = life,
		delay = delay,
		ease = "expo",
	})
	FX.mesh("decal", {
		tex = "ring",
		cf = cf + g.normal * 0.02,
		size = Vector3.new(r0 * 1.6, 0.05, r0 * 1.6),
		toSize = Vector3.new(r1 * 2.3, 0.05, r1 * 2.3),
		color = SHADE,
		toColor = DUSK,
		glow = 1.5,
		t = 0.3,
		toT = 1,
		fadeAt = 0.2,
		life = life * 1.3,
		delay = (delay or 0) + 0.05,
		ease = "expo",
	})
end

-- The cold light ghost fire throws on the ground: a soft cyan-green pool (the glow sheet) on a wider violet fringe,
-- swelling from r0 to r1 and holding, fading over the last part of its life. It stays as the aftermath.
local function coldPool(
	c: Ctx,
	g: FX.Ground,
	r0: number,
	r1: number,
	life: number,
	strength: number?,
	delay: number?
)
	if not ArtKit.seen(c, g.pos) then
		return
	end
	local s = strength or 1
	local cf = FX.onGround(g, math.random() * 6) + g.normal * 0.06
	FX.mesh("decal", {
		tex = "glow",
		cf = cf,
		size = Vector3.new(r0 * 2.6, 0.05, r0 * 2.6),
		toSize = Vector3.new(r1 * 2.7, 0.05, r1 * 2.7),
		color = SHADE,
		toColor = DUSK,
		glow = 1.1 * s,
		t = 0.5,
		toT = 1,
		fadeAt = 0.45,
		life = life * 0.9,
		delay = delay,
		ease = "expo",
	})
	FX.mesh("decal", {
		tex = "glow",
		cf = cf + g.normal * 0.02,
		size = Vector3.new(r0 * 2, 0.05, r0 * 2),
		toSize = Vector3.new(r1 * 2, 0.05, r1 * 2),
		color = GHOST,
		toColor = JADE,
		glow = 2.1 * s,
		t = 0.25,
		toT = 1,
		fadeAt = 0.55,
		life = life,
		delay = delay,
		ease = "expo",
	})
end

-- ------------------------------------------------------------------ wisps

-- ak_wisp at scale 1 (art/vfx/out/art_kit.json): its head at the bottom (y = 0), the tail rising and curling toward
-- +X. The head's centre from the box centre (the anchor at the bottom of the head is box centre - (min + size / 2);
-- the head's middle sits about its radius above that) and its radius, per stud of scale.
local WISP_SIZE = Vector3.new(1, 0.91, 0.5284)
local WISP_HEAD = Vector3.new(-0.247, -0.255, -0.056)
local WISP_R = 0.2

-- The frame of a wisp of scale s whose head is at `head`, its tail streaming along `tail`, turned round that line by
-- `angle` (turning it is what makes it curl).
local function wispFrame(head: Vector3, tail: Vector3, angle: number, s: number): CFrame
	local y = unitOr(tail, UP)
	local ref = if math.abs(y.Y) < 0.95 then UP else Vector3.xAxis
	local x0 = ref:Cross(y).Unit
	local z0 = x0:Cross(y)
	local x = x0 * math.cos(angle) + z0 * math.sin(angle)
	local rot = CFrame.fromMatrix(Vector3.zero, x, y)
	return rot + (head - rot:VectorToWorldSpace(WISP_HEAD * s))
end

-- Two dark eye holes on a wisp's head, turned to this viewer: its whole face.
local function eyesOn(
	eyeL: Piece?,
	eyeR: Piece?,
	head: Vector3,
	s: number,
	t: number,
	fallback: Vector3
)
	if not eyeL or not eyeR then
		return
	end
	local face = toCam(head, fallback)
	local side = unitOr(face:Cross(UP), Vector3.xAxis)
	local lift = side:Cross(face)
	local r = WISP_R * s
	local mid = head + face * (r * 0.8) + lift * (r * 0.14)
	local es = Vector3.one * math.max(0.12, r * 0.36)
	place(eyeL, CFrame.new(mid - side * r * 0.37), es, t)
	place(eyeR, CFrame.new(mid + side * r * 0.37), es, t)
end

-- A wisp peeling off and drifting away along `vel`, curling round its tail line as it fades (two pieces FX animates
-- itself, no driver: cheap garnish).
local function looseWisp(at: Vector3, vel: Vector3, s: number, life: number)
	local tail = -unitOr(vel, UP)
	local a = math.random() * math.pi * 2
	local to = at + vel * life
	local spin = rnd(3, 6) * (if math.random() < 0.5 then -1 else 1)
	kmesh("ak_wisp", {
		cf = wispFrame(at, tail, a, s),
		toCF = wispFrame(to, tail, a, s * 0.65),
		size = WISP_SIZE * s,
		toSize = WISP_SIZE * s * 0.65,
		color = CORE,
		toColor = SHADE,
		t = 0.18,
		toT = 1,
		fadeAt = 0.35,
		life = life,
		ease = "out",
		spin = spin,
	})
	kmesh("ak_wisp", {
		cf = wispFrame(at, tail, a, s * 1.35),
		toCF = wispFrame(to, tail, a, s * 0.9),
		size = WISP_SIZE * s * 1.35,
		toSize = WISP_SIZE * s * 0.9,
		color = GHOST,
		toColor = DUSK,
		t = 0.66,
		toT = 1,
		fadeAt = 0.25,
		life = life,
		ease = "out",
		spin = spin,
	})
end

type WispSpec = {
	path: (e: number) -> Vector3?, -- the head's position e seconds into the flock (nil: gone)
	t0: number?,
	t1: number,
	s: number, -- scale (studs across)
	face: boolean?, -- two dark eye holes turned to the viewer
	spin: number?, -- radians a second it curls round its tail line
	still: Vector3?, -- the tail's way while it barely moves (default down: a wisp hovering head-up)
}

type WispLive = {
	o: WispSpec,
	heart: Piece?,
	shell: Piece?,
	eyeL: Piece?,
	eyeR: Piece?,
	dir: Vector3,
	last: Vector3?,
	seed: number,
	hidden: boolean,
}

-- A flock of wisps, each on its own path, driven together: a white heart in a cyan-green shell, its tail trailing its
-- motion and curling; faces on the big ones that ask for them.
local function flock(c: Ctx, list: { WispSpec }, at: Vector3)
	if #list == 0 or not ArtKit.seen(c, at) then
		return
	end
	local life = 0
	for _, o in list do
		life = math.max(life, o.t1)
	end
	local pieces: { Piece } = {}
	local live: { WispLive } = {}
	for _, o in list do
		local w: WispLive = {
			o = o,
			heart = dmesh("ak_wisp", at, PALE, life + 1),
			shell = dmesh("ak_wisp", at, GHOST, life + 1),
			eyeL = nil,
			eyeR = nil,
			dir = UP,
			last = nil,
			seed = math.random() * math.pi * 2,
			hidden = true,
		}
		if o.face and o.s >= 1.8 then
			w.eyeL = dmesh("ball", at, HOLLOW, life + 1)
			w.eyeR = dmesh("ball", at, HOLLOW, life + 1)
		end
		for _, q in { w.heart, w.shell, w.eyeL, w.eyeR } do
			if q then
				table.insert(pieces, q)
			end
		end
		table.insert(live, w)
	end
	drive(c, life + 0.05, pieces, function(e)
		for _, w in live do
			local o = w.o
			local t0 = o.t0 or 0
			local got = if e >= t0 and e <= o.t1 then o.path(e) else nil
			if not got then
				if not w.hidden then
					w.hidden = true
					hide(w.heart)
					hide(w.shell)
					hide(w.eyeL)
					hide(w.eyeR)
				end
				continue
			end
			local pos: Vector3 = got
			local last = w.last
			if last then
				local v = pos - last
				if v.Magnitude > 0.03 then
					w.dir = unitOr(w.dir * 0.5 + v.Unit, v.Unit)
				end
			else
				local ahead = o.path(math.min(e + 0.03, o.t1))
				if ahead and (ahead - pos).Magnitude > 0.03 then
					w.dir = (ahead - pos).Unit
				else
					w.dir = -(o.still or Vector3.new(0, -1, 0))
				end
			end
			w.last = pos
			w.hidden = false
			local k = (e - t0) / math.max(o.t1 - t0, 1e-3)
			local grow = math.min(1, (e - t0) / 0.1)
			local fade = if k > 0.72 then (k - 0.72) / 0.28 else 0
			local s = o.s * (0.5 + 0.5 * grow) * (1 - 0.3 * fade)
			local ang = (o.spin or 4) * e + w.seed
			local tail = -w.dir
			place(
				w.heart,
				wispFrame(pos, tail, ang, s),
				WISP_SIZE * s,
				0.14 + 0.86 * fade * fade,
				CORE:Lerp(GHOST, k * 0.7):Lerp(SHADE, fade * 0.8)
			)
			local s2 = s * 1.4
			place(
				w.shell,
				wispFrame(pos, tail, ang, s2),
				WISP_SIZE * s2,
				0.7 + 0.3 * fade,
				GHOST:Lerp(SHADE, 0.35 + 0.55 * k)
			)
			eyesOn(w.eyeL, w.eyeR, pos, s, 0.08 + 0.92 * fade, w.dir)
		end
		return
	end)
end

-- ---- wisp paths

-- A spiral in to a moving target: from `from`, winding `turns` times round it as it closes in over t0..t1.
local function spiralTo(
	from: Vector3,
	target: () -> Vector3?,
	t0: number,
	t1: number,
	turns: number
): (e: number) -> Vector3?
	local start = target() or from
	local rel = from - start
	local r0 = Vector3.new(rel.X, 0, rel.Z).Magnitude
	local a0 = math.atan2(rel.Z, rel.X)
	local y0 = rel.Y
	return function(e: number): Vector3?
		local tp = target()
		if not tp then
			return nil
		end
		local k = clamp01((e - t0) / math.max(t1 - t0, 1e-3))
		local q = k ^ 1.3
		local a = a0 + turns * math.pi * 2 * k
		local r = r0 * (1 - q)
		return tp
			+ Vector3.new(
				math.cos(a) * r,
				y0 * (1 - q) + math.sin(k * math.pi) * 1.1,
				math.sin(a) * r
			)
	end
end

-- Flung out from `at` along `dir` to `dist` in `dur`, then drifting on along `drift` (sideways and down: ghost fire
-- sinks) in a lazy spiral.
local function flingPath(
	at: Vector3,
	dir: Vector3,
	dist: number,
	dur: number,
	drift: Vector3
): (e: number) -> Vector3?
	local side = square(dir)
	local lift = side:Cross(dir)
	local ph = math.random() * math.pi * 2
	return function(e: number): Vector3?
		local k = easeOut(e / dur)
		local swirl = (side * math.cos(e * 5 + ph) + lift * math.sin(e * 5 + ph))
			* (0.7 * math.min(1, e / dur))
		return at + dir * dist * k + drift * math.max(0, e - dur * 0.5) + swirl
	end
end

-- Round `center()` on a circle of radius r(e) in the plane square to `axis`, `w` radians a second.
local function orbitPath(
	center: () -> Vector3?,
	axis: Vector3,
	r: (e: number) -> number,
	w: number,
	a0: number,
	lift: ((e: number) -> number)?
): (e: number) -> Vector3?
	local u = square(axis)
	local v = axis:Cross(u)
	return function(e: number): Vector3?
		local p = center()
		if not p then
			return nil
		end
		local a = a0 + w * e
		local off = (u * math.cos(a) + v * math.sin(a)) * r(e)
		return p + off + axis * (if lift then lift(e) else 0)
	end
end

-- A halo of wisps chasing each other round `at` in the plane square to `up`, swelling from r0 to r1 (Ghostfire's ring:
-- ghosts circling, not a band).
local function wispHalo(
	c: Ctx,
	at: Vector3,
	up: Vector3,
	r0: number,
	r1: number,
	life: number,
	n: number,
	s: number,
	face: boolean?
)
	if not ArtKit.seen(c, at) then
		return
	end
	local list: { WispSpec } = {}
	local count = ArtKit.n(c, n, at, 3)
	local w = 7 * (if math.random() < 0.5 then 1 else -1)
	for i = 1, count do
		table.insert(list, {
			path = orbitPath(
				function(): Vector3?
					return at
				end,
				up,
				function(e: number): number
					return r0 + (r1 - r0) * easeOut(e / (life * 0.6))
				end,
				w,
				(i / count) * math.pi * 2
			),
			t1 = life * rnd(0.9, 1.05),
			s = s,
			face = face == true and i % 2 == 0,
			spin = 6,
		})
	end
	flock(c, list, at)
end

-- Wisps rising off `base` in a helix to `height` over `life` (a spirit going up), some with faces.
local function ascension(c: Ctx, base: Vector3, height: number, life: number, n: number, r: number?)
	if not ArtKit.seen(c, base) then
		return
	end
	local list: { WispSpec } = {}
	local count = ArtKit.n(c, n, base, 3)
	local rr0 = r or 3.2
	for i = 1, count do
		local a0 = (i / count) * math.pi * 2
		local t0 = (i - 1) * 0.06
		table.insert(list, {
			path = function(e: number): Vector3?
				local k = clamp01((e - t0) / (life * 0.85))
				local a = a0 + e * 4
				local rr = rr0 * (1 - 0.5 * k)
				return base
					+ Vector3.new(math.cos(a) * rr, 1 + height * easeOut(k), math.sin(a) * rr)
			end,
			t0 = t0,
			t1 = t0 + life,
			s = rnd(2, 2.6),
			face = i % 3 == 0,
			spin = 4,
		})
	end
	flock(c, list, base)
end

-- n wisps spiralling in to a body part from about r studs round it over `dur` (the gather before a release).
local function converge(c: Ctx, partName: string, n: number, dur: number, r: number)
	local p0 = ArtKit.hand(c, partName)
	if not ArtKit.seen(c, p0) or dur <= 0.05 then
		return
	end
	local list: { WispSpec } = {}
	local count = ArtKit.n(c, n, p0, 2)
	for i = 1, count do
		local a = (i / count) * math.pi * 2 + rnd(-0.3, 0.3)
		local from = p0 + Vector3.new(math.cos(a) * r, rnd(-2.2, 1.5), math.sin(a) * r)
		local t0 = rnd(0, dur * 0.25)
		table.insert(list, {
			path = spiralTo(from, function(): Vector3?
				return ArtKit.hand(c, partName)
			end, t0, dur, rnd(0.6, 0.9)),
			t0 = t0,
			t1 = dur,
			s = rnd(1.1, 1.5),
			spin = 7,
		})
	end
	flock(c, list, p0)
end

-- A spirit ring: n wisps circling a body for `life` (the victim of a heavy hit, ghosts round it).
local function spiritRing(c: Ctx, root: BasePart, n: number, life: number)
	local list: { WispSpec } = {}
	local w = 6 * (if math.random() < 0.5 then 1 else -1)
	local count = ArtKit.n(c, n, root.Position, 2)
	for i = 1, count do
		table.insert(list, {
			path = orbitPath(
				function(): Vector3?
					return if root.Parent then root.Position else nil
				end,
				UP,
				function(e: number): number
					return 2 + 1.2 * easeOut(e / 0.3)
				end,
				w,
				(i / count) * math.pi * 2,
				function(e: number): number
					return 0.6 * math.sin(e * 5 + i)
				end
			),
			t1 = life * rnd(0.9, 1.05),
			s = rnd(2, 2.4),
			face = i == 1,
			spin = 6,
		})
	end
	flock(c, list, root.Position)
end

-- ------------------------------------------------------------------ ghost flame tongues

local FLAMES = { "ak_flame_a", "ak_flame_b", "ak_flame_c" }
-- each tongue's natural size and its base (the anchor) from its box centre (art/vfx/out/art_kit.json)
local FLAME_N: { [string]: Vector3 } = {
	ak_flame_a = Vector3.new(0.3868, 1, 0.3462),
	ak_flame_b = Vector3.new(0.6348, 1, 0.5981),
	ak_flame_c = Vector3.new(0.9911, 1, 0.4877),
}
local FLAME_BASE: { [string]: Vector3 } = {
	ak_flame_a = Vector3.new(-0.0466, -0.5, -0.0327),
	ak_flame_b = Vector3.new(-0.0072, -0.5, -0.0124),
	ak_flame_c = Vector3.new(-0.2336, -0.5, 0.0067),
}

-- A tongue's size at height h, `wide` times its own width.
local function tongueSize(name: string, h: number, wide: number): Vector3
	local n = FLAME_N[name] or Vector3.new(0.45, 1, 0.45)
	return Vector3.new(n.X * h * wide, h, n.Z * h * wide)
end

-- The frame that stands a tongue of `size` on `root`: its base there, its tip along root's +Y.
local function tongueCF(name: string, root: CFrame, size: Vector3): CFrame
	local n = FLAME_N[name] or Vector3.one
	local b = FLAME_BASE[name] or Vector3.new(0, -0.5, 0)
	return root * CFrame.new(-b.X * size.X / n.X, -b.Y * size.Y / n.Y, -b.Z * size.Z / n.Z)
end

type FlameOpts = {
	h: number, -- height (each tongue 0.7 to 1.3 of it)
	life: number, -- how long each burns (from its own start)
	lean: number?, -- radians off upright (default 0.45)
	turn: number?, -- radians a second each lean turns round its root: the tips circle (default 1.2)
	droop: boolean?, -- about a third swing past level now and then, tips curling down
	wisps: boolean?, -- each lets go of a wisp as it gutters out
	center: Vector3?, -- tongues on this viewer's side of it are smaller and fainter
	delays: { number }?, -- per spot: seconds before it springs up
	lives: { number }?, -- per spot: its own life (overrides `life`)
	wide: number?,
}

type Tongue = {
	name: string,
	heart: Piece?,
	shell: Piece?,
	at: Vector3,
	h: number,
	lean: number,
	swing: number,
	yaw: number,
	turn: number,
	seed: number,
	t0: number,
	t1: number,
	near: number,
	gone: boolean,
}

-- Ghost flames standing on the ground: each springs up, leans and turns round its root (the tips circle: fire curling
-- the wrong way), some swinging past level, flickering, then gutters out; a white heart in a violet shell; cold motes
-- sink off them.
local function ghostFlames(c: Ctx, spots: { Vector3 }, o: FlameOpts)
	if #spots == 0 or not ArtKit.seen(c, spots[1]) then
		return
	end
	local list: { Tongue } = {}
	local pieces: { Piece } = {}
	local total = 0
	for i, at in spots do
		local d = if o.delays then o.delays[i] or 0 else 0
		local lifeI = if o.lives and o.lives[i] then o.lives[i] else o.life * rnd(0.82, 1.08)
		local name = FLAMES[(i % 3) + 1]
		local tg: Tongue = {
			name = name,
			heart = dmesh(name, at, PALE, d + lifeI + 1),
			shell = dmesh(name, at, SHADE, d + lifeI + 1),
			at = at,
			h = o.h * rnd(0.7, 1.3),
			lean = (o.lean or 0.45) * rnd(0.7, 1.3),
			swing = if o.droop and math.random() < 0.34 then rnd(0.7, 1) else rnd(0.08, 0.22),
			yaw = math.random() * math.pi * 2,
			turn = (o.turn or 1.2) * rnd(0.6, 1.3) * (if math.random() < 0.5 then -1 else 1),
			seed = math.random() * 50,
			t0 = d,
			t1 = d + lifeI,
			near = if o.center then nearSide(at, o.center :: Vector3) else 0,
			gone = false,
		}
		if tg.heart then
			table.insert(pieces, tg.heart :: Piece)
		end
		if tg.shell then
			table.insert(pieces, tg.shell :: Piece)
		end
		table.insert(list, tg)
		total = math.max(total, tg.t1)
	end
	local wide = o.wide or 1
	local nextMote = 0
	drive(c, total + 0.05, pieces, function(e)
		for _, tg in list do
			if tg.gone or e < tg.t0 then
				continue
			end
			local k = (e - tg.t0) / (tg.t1 - tg.t0)
			if k >= 1 then
				tg.gone = true
				hide(tg.heart)
				hide(tg.shell)
				if o.wisps and FX.quality() > 0.45 then
					looseWisp(
						tg.at + UP * tg.h * 0.6,
						Vector3.new(rnd(-2, 2), rnd(2.5, 5), rnd(-2, 2)),
						rnd(1.4, 2),
						rnd(0.9, 1.3)
					)
				end
				continue
			end
			local rise = easeBack((e - tg.t0) / 0.22)
			local down = if k > 0.6 then 1 - (k - 0.6) / 0.4 else 1
			local flick = 1 + 0.26 * math.noise(tg.seed, e * 8)
			local hh = math.max(0.05, tg.h * rise * down * flick * (1 - 0.4 * tg.near))
			local size =
				tongueSize(tg.name, hh, wide * (0.85 + 0.3 * math.noise(tg.seed + 5, e * 6)))
			local lean = tg.lean + tg.swing * 1.5 * (0.5 + 0.5 * math.sin(e * 2.1 + tg.seed))
			local root = CFrame.new(tg.at)
				* CFrame.Angles(0, tg.yaw + tg.turn * e, 0)
				* CFrame.Angles(0, 0, -lean)
			local col = CORE:Lerp(GHOST, math.min(1, k * 1.8))
				:Lerp(SHADE, math.max(0, k - 0.65) * 1.5)
			local gone = (1 - down) ^ 2
			place(
				tg.heart,
				tongueCF(tg.name, root, size),
				size,
				0.2 + 0.8 * gone + 0.3 * tg.near,
				col
			)
			local shell = size * Vector3.new(1.5, 1.14, 1.5)
			place(
				tg.shell,
				tongueCF(tg.name, root, shell),
				shell,
				0.74 + 0.26 * gone + 0.15 * tg.near,
				SHADE:Lerp(DUSK, k)
			)
		end
		if e >= nextMote then
			nextMote = e + 0.12 / math.max(FX.quality(), 0.35)
			local tg = list[math.random(1, #list)]
			if not tg.gone and e >= tg.t0 then
				mote(tg.at + UP * tg.h * rnd(0.6, 1.1) + VolumeFX.dir() * 0.4)
			end
		end
		return
	end)
end

-- A knot of ghost fire riding a point (a hand, between the palms) for `life`: a white heart in a cyan-green glow and two
-- small tongues licking sideways off it, turning round it.
local function knot(c: Ctx, at: () -> Vector3, life: number, size: number)
	local p0 = at()
	if not ArtKit.seen(c, p0) or life <= 0.05 then
		return
	end
	local keep = life + 1
	local heart = dmesh("ball", p0, PALE, keep)
	local glow = dmesh("ball", p0, GHOST, keep)
	local tA = dmesh("ak_flame_c", p0, PALE, keep)
	local tB = dmesh("ak_flame_a", p0, GHOST, keep)
	local pieces: { Piece } = {}
	for _, q in { heart, glow, tA, tB } do
		if q then
			table.insert(pieces, q)
		end
	end
	drive(c, life, pieces, function(e)
		local p = at()
		local k = e / life
		local grow = easeOut(e / 0.15)
		local fade = if k > 0.75 then (k - 0.75) / 0.25 else 0
		local pulse = 1 + 0.15 * math.sin(e * 23)
		place(heart, CFrame.new(p), Vector3.one * size * 0.55 * grow * pulse, 0.2 + 0.8 * fade)
		place(glow, CFrame.new(p), Vector3.one * size * 1.5 * grow * pulse, 0.62 + 0.38 * fade)
		local hA =
			math.max(0.05, size * 1.6 * grow * (1 + 0.25 * math.noise(3, e * 9)) * (1 - fade))
		local sA = tongueSize("ak_flame_c", hA, 1.2)
		local rA = CFrame.new(p) * CFrame.Angles(0, e * 9, 0) * CFrame.Angles(0, 0, -1.25)
		place(tA, tongueCF("ak_flame_c", rA, sA), sA, 0.25 + 0.75 * fade)
		local hB =
			math.max(0.05, size * 1.3 * grow * (1 + 0.25 * math.noise(9, e * 9)) * (1 - fade))
		local sB = tongueSize("ak_flame_a", hB, 1.2)
		local rB = CFrame.new(p) * CFrame.Angles(0, -e * 8 + 3, 0) * CFrame.Angles(0, 0, -1.4)
		place(tB, tongueCF("ak_flame_a", rB, sB), sB, 0.35 + 0.65 * fade)
		return
	end)
end

-- ------------------------------------------------------------------ strike shapes

-- A crescent of ghost flame swept through a strike, facing `face` and bulging toward `bulge`, swept by `sweep` radians
-- in its own plane over its life (the Art kit's slash: a translucent white-to-cyan heart in a violet shell).
local function crescent(
	c: Ctx,
	at: Vector3,
	face: Vector3,
	bulge: Vector3,
	size: number,
	sweep: number,
	life: number
)
	if not ArtKit.seen(c, at) then
		return
	end
	local y = face.Unit
	local b = bulge - y * y:Dot(bulge)
	local z = -unitOr(b, square(y))
	local x = y:Cross(z)
	local cf = CFrame.fromMatrix(at, x, y, z)
	local cf1 = cf * CFrame.Angles(0, sweep * 0.5, 0)
	kmesh("ak_slash", {
		cf = cf * CFrame.Angles(0, -sweep * 0.5, 0),
		toCF = cf1,
		size = Vector3.new(size, 0.35, size * 0.67),
		toSize = Vector3.new(size * 1.08, 0.3, size * 0.72),
		color = CORE,
		toColor = GHOST,
		t = 0.08,
		toT = 1,
		fadeAt = 0.3,
		life = life,
		ease = "out",
	})
	kmesh("ak_slash", {
		cf = (cf - y * 0.15) * CFrame.Angles(0, -sweep * 0.6, 0),
		toCF = cf1 - y * 0.15,
		size = Vector3.new(size * 1.18, 0.3, size * 0.82),
		toSize = Vector3.new(size * 1.28, 0.25, size * 0.9),
		color = SHADE,
		toColor = DUSK,
		t = 0.62,
		toT = 1,
		fadeAt = 0.2,
		life = life * 1.15,
		ease = "out",
	})
end

-- A flower of ghost flame bursting open in the plane facing `face`: n tongues thrown out tip first, curling as they go.
local function soulFlower(c: Ctx, at: Vector3, face: Vector3, n: number, len: number, life: number)
	if not ArtKit.seen(c, at) then
		return
	end
	local side = unitOr(face:Cross(UP), Vector3.xAxis)
	local lift = side:Cross(face)
	local count = ArtKit.n(c, n, at, 4)
	for i = 1, count do
		local a = (i / count) * math.pi * 2 + rnd(-0.15, 0.15)
		local out = side * math.cos(a) + lift * math.sin(a)
		local name = FLAMES[(i % 3) + 1]
		local s0 = tongueSize(name, len * 0.35, 1.2)
		local s1 = tongueSize(name, len, 1.1)
		local r0 = ArtKit.along(at + out * 0.4, out)
		local r1 = ArtKit.along(at + out * 1.6, (out + face * 0.25).Unit) * CFrame.Angles(0, 1.2, 0)
		kmesh(name, {
			cf = tongueCF(name, r0, s0),
			toCF = tongueCF(name, r1, s1),
			size = s0,
			toSize = s1,
			color = CORE,
			toColor = SHADE,
			t = 0.12,
			toT = 1,
			fadeAt = 0.4,
			life = life * rnd(0.9, 1.1),
			ease = "out",
		})
	end
end

-- The fighters near `at` (players' characters and enemies), not `skip`: where wildfire leaps.
local function foesNear(at: Vector3, r: number, skip: { Instance }): { BasePart }
	local out: { BasePart } = {}
	local function skipped(m: Instance): boolean
		for _, s in skip do
			if m == s then
				return true
			end
		end
		return false
	end
	for _, pl in Players:GetPlayers() do
		local ch = pl.Character
		if ch and not skipped(ch) then
			local root = ch:FindFirstChild("HumanoidRootPart")
			if root and root:IsA("BasePart") and (root.Position - at).Magnitude < r then
				table.insert(out, root)
			end
		end
	end
	local enemies = workspace:FindFirstChild("EB_Enemies")
	if enemies then
		for _, m in enemies:GetChildren() do
			if #out >= 8 then
				break
			end
			if m:IsA("Model") and not skipped(m) then
				local root = m.PrimaryPart or m:FindFirstChild("HumanoidRootPart")
				if root and root:IsA("BasePart") and (root.Position - at).Magnitude < r then
					table.insert(out, root)
				end
			end
		end
	end
	return out
end

-- Ghost fire leaping from a to b in an arc `h` high over `dur`: an arch of ghost flame rising between them (the Art
-- kit's arc), a wisp with a face racing along it with a trail of ghost fire; onLand when it lands.
local function leap(c: Ctx, a: Vector3, b: Vector3, h: number, dur: number, onLand: (() -> ())?)
	local span = b - a
	local len = span.Magnitude
	if len < 1 or not ArtKit.seen(c, a) then
		if onLand then
			after(dur, onLand)
		end
		return
	end
	local x = span / len
	local yv = unitOr(UP - x * x:Dot(UP), UP)
	local rot = CFrame.fromMatrix(Vector3.zero, x, yv)
	local mid = (a + b) / 2
	-- the arch: feet at x = +-0.5, top at y = 0.5 and its box centre 0.258 above its feet, per unit of scale
	local sy0, sy1 = h * 0.6, h * 2
	kmesh("ak_arc", {
		cf = rot + (mid + yv * 0.258 * sy0),
		toCF = rot + (mid + yv * 0.258 * sy1),
		size = Vector3.new(1.16 * len, 0.644 * sy0, 2.4),
		toSize = Vector3.new(1.16 * len, 0.644 * sy1, 2.4),
		color = CORE,
		toColor = GHOST,
		t = 0.12,
		toT = 1,
		fadeAt = 0.4,
		life = dur + 0.32,
		ease = "out",
	})
	kmesh("ak_arc", {
		cf = rot + (mid + yv * 0.258 * sy0 * 1.06),
		toCF = rot + (mid + yv * 0.258 * sy1 * 1.06),
		size = Vector3.new(1.2 * len, 0.644 * sy0 * 1.08, 4.4),
		toSize = Vector3.new(1.2 * len, 0.644 * sy1 * 1.08, 4.4),
		color = SHADE,
		toColor = DUSK,
		t = 0.68,
		toT = 1,
		fadeAt = 0.3,
		life = dur + 0.4,
		ease = "out",
	})
	local function along(k: number): Vector3
		return a:Lerp(b, k) + yv * 4 * h * k * (1 - k)
	end
	flock(c, {
		{
			path = function(e: number): Vector3?
				return along(clamp01(e / dur))
			end,
			t1 = dur + 0.05,
			s = 3,
			face = true,
			spin = 8,
		},
	}, a)
	every(c, dur, 0.028, function(e)
		local p = along(clamp01(e / dur))
		ghostPuff(p, VolumeFX.dir() * 2, rnd(1.6, 2.4), rnd(0.5, 0.9), rnd(0.32, 0.48), true, -2)
		return
	end)
	if onLand then
		after(dur, onLand)
	end
end

-- ------------------------------------------------------------------ Z: Ghost Fist

-- The geyser's body: one great tongue of ghost flame shooting up out of the ground to `h`, twisting as it goes (a mint
-- heart in a violet shell), then thinning out.
local function pillarTongue(c: Ctx, G: Vector3, h: number, life: number)
	if not ArtKit.seen(c, G) then
		return
	end
	local name = "ak_flame_b"
	for k = 0, 1 do
		local s0 =
			tongueSize(name, h * (if k == 0 then 0.25 else 0.27), if k == 0 then 1.1 else 1.45)
		local s1 = tongueSize(name, h * (if k == 0 then 1 else 1.08), if k == 0 then 0.75 else 1.02)
		kmesh(name, {
			cf = tongueCF(name, CFrame.new(G), s0),
			toCF = tongueCF(name, CFrame.new(G), s1),
			size = s0,
			toSize = s1,
			color = if k == 0 then CORE else SHADE,
			toColor = if k == 0 then GHOST else DUSK,
			t = if k == 0 then 0.2 else 0.72,
			toT = 1,
			fadeAt = 0.45,
			life = life,
			ease = "out",
			spin = if k == 0 then 5 else -4,
		})
	end
end

-- The geyser's helix: tongues of ghost flame spiralling up a column `crest` tall at G, leaning round it as they climb.
local function geyserHelix(c: Ctx, G: Vector3, crest: number, life: number)
	if not ArtKit.seen(c, G) then
		return
	end
	type Coil =
		{ heart: Piece?, shell: Piece?, a0: number, lag: number, name: string, seed: number }
	local n = ArtKit.n(c, 7, G, 4)
	local pieces: { Piece } = {}
	local list: { Coil } = {}
	for i = 1, n do
		local name = if i % 2 == 0 then "ak_flame_a" else "ak_flame_c"
		local co: Coil = {
			heart = dmesh(name, G, PALE, life + 1),
			shell = dmesh(name, G, SHADE, life + 1),
			a0 = (i / n) * math.pi * 2,
			lag = (i - 1) * 0.035,
			name = name,
			seed = math.random() * 40,
		}
		for _, q in { co.heart, co.shell } do
			if q then
				table.insert(pieces, q)
			end
		end
		table.insert(list, co)
	end
	drive(c, life, pieces, function(e)
		for _, co in list do
			if e < co.lag then
				continue
			end
			local k = clamp01((e - co.lag) / 0.36)
			local a = co.a0 + e * 8
			local rr = 1.4 + 1.0 * k
			local p = G + Vector3.new(math.cos(a) * rr, crest * easeOut(k), math.sin(a) * rr)
			local tang = Vector3.new(-math.sin(a), 0, math.cos(a))
			local fade = clamp01((e - 0.45) / 0.3)
			local h = 5 * (0.6 + 0.4 * k) * (1 + 0.2 * math.noise(co.seed, e * 8))
			local sz = tongueSize(co.name, h, 1.2)
			local root = ArtKit.along(p, (UP * 0.8 + tang * 0.7).Unit)
			place(
				co.heart,
				tongueCF(co.name, root, sz),
				sz,
				0.18 + 0.82 * fade,
				CORE:Lerp(GHOST, k)
			)
			local sz2 = sz * Vector3.new(1.5, 1.12, 1.5)
			place(co.shell, tongueCF(co.name, root, sz2), sz2, 0.72 + 0.28 * fade, SHADE)
		end
		return
	end)
end

-- A wisp's path up the geyser and out over its crest: it climbs the column in a helix, then pours out and sinks.
local function willowPath(G: Vector3, crest: number, a0: number): (e: number) -> Vector3?
	local climb = 0.34
	return function(e: number): Vector3?
		if e < climb then
			local k = e / climb
			local a = a0 + e * 11
			local rr = 1.6 + 0.8 * k
			return G + Vector3.new(math.cos(a) * rr, crest * easeOut(k), math.sin(a) * rr)
		end
		local q = e - climb
		local a = a0 + climb * 11 + q * 2.4
		local rr = 2.4 + 5.2 * easeOut(q / 0.7)
		return G
			+ Vector3.new(math.cos(a) * rr, crest + 0.8 - 5.5 * (q / 1.4) ^ 1.2, math.sin(a) * rr)
	end
end

-- Ghost fire pouring down off a crest like a willow: tongues turned tip-down, thrown out round it and sinking slowly,
-- turning as they go (fire that burns downward).
local function willow(c: Ctx, C: Vector3, n: number, life: number)
	if not ArtKit.seen(c, C) then
		return
	end
	type Hang = {
		heart: Piece?,
		shell: Piece?,
		name: string,
		out: Vector3,
		reach: number,
		h: number,
		yaw: number,
		spin: number,
		seed: number,
	}
	local count = ArtKit.n(c, n, C, 4)
	local pieces: { Piece } = {}
	local list: { Hang } = {}
	for i = 1, count do
		local name = FLAMES[(i % 3) + 1]
		local a = (i / count) * math.pi * 2 + rnd(-0.2, 0.2)
		local hg: Hang = {
			heart = dmesh(name, C, PALE, life + 1),
			shell = dmesh(name, C, SHADE, life + 1),
			name = name,
			out = Vector3.new(math.cos(a), 0, math.sin(a)),
			reach = rnd(5, 7.5),
			h = rnd(3.5, 5),
			yaw = math.random() * math.pi * 2,
			spin = rnd(1, 2) * (if math.random() < 0.5 then -1 else 1),
			seed = math.random() * 40,
		}
		for _, q in { hg.heart, hg.shell } do
			if q then
				table.insert(pieces, q)
			end
		end
		table.insert(list, hg)
	end
	drive(c, life, pieces, function(e)
		local k = e / life
		local fade = clamp01((k - 0.5) / 0.5)
		for _, hg in list do
			local p = C + hg.out * hg.reach * easeOut(e / 0.45) - UP * 6.5 * k ^ 1.25
			local h = hg.h * (1 - 0.45 * k) * (1 + 0.18 * math.noise(hg.seed, e * 7))
			local sz = tongueSize(hg.name, h, 1.15)
			-- hanging tip-down, leaning out a little, turning about the vertical as it sinks
			local root = CFrame.new(p)
				* CFrame.Angles(0, hg.yaw + hg.spin * e, 0)
				* CFrame.Angles(0, 0, math.pi - 0.4)
			place(
				hg.heart,
				tongueCF(hg.name, root, sz),
				sz,
				0.18 + 0.82 * fade,
				CORE:Lerp(GHOST, math.min(1, k * 1.5)):Lerp(SHADE, fade)
			)
			local sz2 = sz * Vector3.new(1.5, 1.12, 1.5)
			place(
				hg.shell,
				tongueCF(hg.name, root, sz2),
				sz2,
				0.74 + 0.26 * fade,
				SHADE:Lerp(DUSK, k)
			)
		end
		return
	end)
end

-- Z: the left palm rises past the head (hit 1, 0.30) to its peak (hit 2, 0.40). Ahead and to the left a geyser of
-- ghost fire erupts out of the ground, spirals up 12 studs, and on the second hit its crest bursts and pours down like
-- a willow, wisps with faces drifting off it; ghost flames burn on round its foot in a pool of cold light.
local function ghostFist(c: Ctx)
	local spec = c.spec
	local times = ArtKit.pulses(spec)
	local t1 = times[1] or spec.hitAt
	local t2 = times[2] or (t1 + 0.1)
	local r0 = ArtKit.root(c)
	if not r0 then
		return
	end
	local fwd, right = ArtKit.basis(c)
	local base = groundAt(c, r0.Position).pos
	-- (ahead and left, under the rising left palm; round 1: 2.8 to the left it stood straight behind the body from the
	-- camera behind, which sits to the right, so it goes 4.6 out)
	local gG = groundAt(c, base + fwd * 8 - right * 4.6)
	local G = gG.pos
	local CREST = 12.5
	local C = G + UP * CREST
	local face = backFace(c, 0.35)

	ArtKit.charge(c, { color = GHOST, seconds = t1, strength = 0.65 })
	now(c, function()
		knot(c, function(): Vector3
			return ArtKit.hand(c, "LeftHand")
		end, t2 + 0.7, 1.15)
		converge(c, "LeftHand", 5, t1 - 0.03, 4.6)
		coldPool(c, gG, 1.2, 6, t2 + 2.6, 0.9)
	end)
	cue(c, 0.08, function()
		-- the ground ahead stirs: small ghost flames flicker up sideways where it will erupt, motes sink into it
		ghostFlames(c, circle(c, G, 1.3, 3), { h = 1.7, life = t1 - 0.02, lean = 0.8, turn = 2.2 })
		for _ = 1, ArtKit.n(c, 6, G, 2) do
			local from = G + Vector3.new(rnd(-3, 3), rnd(3, 6), rnd(-3, 3))
			mote(from, (G - from) * 2.6, rnd(0.3, 0.45))
		end
	end)
	cue(c, t1, function()
		local r = ArtKit.root(c)
		if not r then
			return
		end
		-- the palm's path from the hip up past the head, facing the camera
		crescent(
			c,
			r.Position + UP * 1.6 + fwd * 1.8 - right * 1.5,
			face,
			UP * 0.85 - right * 0.5,
			9.5,
			0.75,
			0.34
		)
		-- the eruption
		flare(c, G + UP * 1.4, 5.5, 0.42)
		groundRing(c, gG, 1, 9, 0.6)
		for i = 1, ArtKit.n(c, 14, G, 6) do
			local a = math.random() * math.pi * 2
			local out = Vector3.new(math.cos(a), 0, math.sin(a))
			local tang = Vector3.new(-math.sin(a), 0, math.cos(a))
			ghostPuff(
				G + out * rnd(0.3, 1.2) + UP * rnd(0, 2),
				UP * rnd(26, 42) + tang * rnd(6, 10) + out * rnd(1, 3),
				rnd(3, 4.5),
				rnd(1.2, 2),
				rnd(0.45, 0.68),
				i > 9,
				-8
			)
		end
		for _ = 1, ArtKit.n(c, 4, G, 2) do
			heartPuff(G + UP * 0.8, UP * rnd(34, 48), rnd(1.6, 2.4), 0.5, rnd(0.32, 0.45))
		end
		pillarTongue(c, G, CREST + 1, 0.62)
		geyserHelix(c, G, CREST, 0.85)
		local list: { WispSpec } = {}
		local nw = ArtKit.n(c, 5, G, 3)
		for i = 1, nw do
			table.insert(list, {
				path = willowPath(G, CREST, (i / nw) * math.pi * 2),
				t1 = rnd(1.5, 1.9),
				s = rnd(2.2, 2.8),
				face = i % 2 == 1,
				spin = 5,
			})
		end
		flock(c, list, G)
		-- a line of ghost flame springs up along the ground from the caster toward it
		local spots = {}
		for k = 1, 3 do
			table.insert(
				spots,
				groundAt(c, base:Lerp(G, 0.25 + 0.2 * k) + right * rnd(-0.6, 0.6)).pos
			)
		end
		ghostFlames(
			c,
			spots,
			{ h = 2.6, life = 0.9, lean = 0.6, turn = 1.8, delays = { 0, 0.03, 0.06 } }
		)
		ArtKit.punch(c, G, "skill", GHOST)
	end)
	cue(c, t2, function()
		-- the crest bursts and pours down (round 1: a 6.5 flare and a ring there read as a pale bubble; a halo of wisps
		-- circling the crest instead)
		flare(c, C, 4.5, 0.4)
		wispHalo(c, C, UP, 1.5, 7, 1.1, 7, 2.4, true)
		willow(c, C, 10, 1.6)
		local list: { WispSpec } = {}
		local count = ArtKit.n(c, 6, C, 3)
		local side = unitOr(face:Cross(UP), right)
		local lift = side:Cross(face)
		for i = 1, count do
			local a = (i / count) * math.pi * 2 + rnd(-0.2, 0.2)
			local d = (side * math.cos(a) + lift * math.sin(a) * 0.8 + UP * 0.25).Unit
			table.insert(list, {
				path = flingPath(
					C,
					d,
					rnd(6, 8.5),
					0.4,
					Vector3.new(rnd(-1.5, 1.5), -2.6, rnd(-1.5, 1.5))
				),
				t1 = rnd(1.3, 1.8),
				s = rnd(2, 2.6),
				face = i % 2 == 0,
				spin = 4,
			})
		end
		flock(c, list, C)
		burst(c, C, 2.6, 10)
		for _ = 1, ArtKit.n(c, 8, C, 3) do
			mote(C + VolumeFX.dir() * 1.5, VolumeFX.dir() * rnd(4, 10))
		end
		ArtKit.punch(c, C, "heavy", GHOST)
	end)
	cue(c, t2 + 0.12, function()
		-- the aftermath: ghost flames burning on round its foot, wisps wandering off
		ghostFlames(
			c,
			circle(c, G, 2, 6),
			{ h = 5.5, life = 2.6, lean = 0.55, turn = 1.4, droop = true, wisps = true }
		)
		local list: { WispSpec } = {}
		for i = 1, ArtKit.n(c, 3, G, 1) do
			local from = G + Vector3.new(rnd(-1.5, 1.5), rnd(2, 4), rnd(-1.5, 1.5))
			local drift = Vector3.new(rnd(-2.5, 2.5), rnd(0.6, 1.6), rnd(-2.5, 2.5))
			local ph = math.random() * math.pi * 2
			table.insert(list, {
				path = function(e: number): Vector3?
					return from
						+ drift * e
						+ Vector3.new(math.cos(e * 2 + ph), 0, math.sin(e * 2 + ph)) * 1.2
				end,
				t0 = rnd(0.2, 0.8),
				t1 = rnd(2, 2.6),
				s = rnd(1.6, 2.1),
				face = i == 1,
				spin = 3,
			})
		end
		flock(c, list, G)
	end)
	cue(c, t2 + 0.3, function()
		ArtKit.sheet(c, G + UP * 0.5, T.dustSoft, 4, MIST, 1.4)
	end)
end

-- ------------------------------------------------------------------ X: Wisp Comet

local THROW_HAND = "RightHand"

-- The spirit lantern in the throwing hand: a ball of ghost fire swelling through the wind-up with three wisps circling
-- it, the wisps going with the throw.
local function lantern(c: Ctx, partName: string, hitAt: number)
	local p0 = ArtKit.hand(c, partName)
	if not ArtKit.seen(c, p0) or hitAt <= 0.05 then
		return
	end
	local life = hitAt + 0.12
	local heart = dmesh("ball", p0, PALE, life + 1)
	local glow = dmesh("ball", p0, GHOST, life + 1)
	local halo = dmesh("ball", p0, SHADE, life + 1)
	local pieces: { Piece } = {}
	for _, q in { heart, glow, halo } do
		if q then
			table.insert(pieces, q)
		end
	end
	drive(c, life, pieces, function(e)
		local p = ArtKit.hand(c, partName)
		local k = clamp01(e / hitAt)
		local s = if e < hitAt then 0.5 + 1.8 * easeOut(k) else 2.3 * (1 - (e - hitAt) / 0.12)
		local pulse = 1 + 0.12 * math.sin(e * (14 + 20 * k))
		place(heart, CFrame.new(p), Vector3.one * math.max(0.05, s * 0.45 * pulse), 0.12)
		place(glow, CFrame.new(p), Vector3.one * math.max(0.05, s * pulse), 0.55)
		place(halo, CFrame.new(p), Vector3.one * math.max(0.05, s * 1.45), 0.8)
		return
	end)
	local fwd = ArtKit.basis(c)
	local tilt = (UP + fwd * 0.4).Unit
	local list: { WispSpec } = {}
	for i = 1, 3 do
		local orbit = orbitPath(
			function(): Vector3?
				return ArtKit.hand(c, partName)
			end,
			tilt,
			function(_e: number): number
				return 1.5
			end,
			9,
			i * 2.09
		)
		local thrownFrom: Vector3? = nil
		table.insert(list, {
			path = function(e: number): Vector3?
				if e < hitAt then
					return orbit(e)
				end
				if not thrownFrom then
					thrownFrom = orbit(hitAt)
				end
				local tf = thrownFrom
				return if tf then tf + fwd * 60 * (e - hitAt) else nil
			end,
			t1 = hitAt + 0.1,
			s = 1.3,
			spin = 8,
		})
	end
	flock(c, list, p0)
end

-- X: the right hand cocks back with a spirit lantern in it, wisps spiralling in and rings of cold light closing on it;
-- on 0.30 the overhand throw lets the comet go (the flight is `Ghostfire.flight`).
local function wispComet(c: Ctx)
	local spec = c.spec
	local hitAt = spec.hitAt
	local fwd = ArtKit.basis(c)
	ArtKit.charge(c, { color = GHOST, seconds = hitAt, strength = 0.6 })
	now(c, function()
		lantern(c, THROW_HAND, hitAt)
		converge(c, THROW_HAND, 5, hitAt - 0.03, 4.8)
	end)
	for _, t in { 0.08, 0.18 } do
		cue(c, t, function()
			ArtKit.ring(c, {
				at = ArtKit.hand(c, THROW_HAND),
				up = backFace(c, 0.3),
				r0 = 3.4,
				r1 = 0.6,
				life = 0.14,
				color = GHOST,
				toColor = SHADE,
				height = 0.35,
				t0 = 0.3,
				ease = "in",
			})
		end)
	end
	cue(c, hitAt, function()
		local p = ArtKit.hand(c, THROW_HAND)
		flare(c, p + fwd * 1.2, 4.5, 0.35)
		burst(c, p + fwd * 1.5, 1.6, 8, fwd, 16)
		ghostRing(c, p + fwd * 2, fwd, 0.8, 5, 0.3)
		for i = 1, ArtKit.n(c, 8, p, 3) do
			local d = (fwd * 1.4 + VolumeFX.dir()).Unit
			ghostPuff(
				p + d * 0.5,
				d * rnd(10, 18),
				rnd(0.9, 1.5),
				rnd(0.3, 0.6),
				rnd(0.3, 0.45),
				i > 4,
				-2
			)
		end
		ArtKit.punch(c, p, "light", GHOST)
	end)
	cue(c, hitAt + 0.04, function()
		-- the hand smoulders after the throw
		knot(c, function(): Vector3
			return ArtKit.hand(c, THROW_HAND)
		end, 0.6, 0.7)
	end)
end

-- Where the comet strikes: a flare, its wisps break loose and whirl round the spot before drifting off, a burst of
-- ghost fire, a ring, the ground lit cold with ghost flames burning on it.
local function soulBurst(c: Ctx, at: Vector3, d: number)
	flare(c, at, math.max(9, d * 0.9), 0.5)
	local face = toCam(at, UP)
	local list: { WispSpec } = {}
	local count = ArtKit.n(c, 14, at, 6)
	local spinW = 4.5 * (if math.random() < 0.5 then 1 else -1)
	for i = 1, count do
		local a0 = (i / count) * math.pi * 2
		local rmax = rnd(9, 12)
		local h0 = rnd(-0.5, 2.5)
		table.insert(list, {
			path = function(e: number): Vector3?
				local a = a0 + spinW * 2 * (1 - math.exp(-e * 1.6)) / 1.6
				local rr = rmax * easeOut(e / 0.28) * (1 - 0.3 * clamp01((e - 0.3) / 1.2))
				local y = h0 + 2.2 * easeOut(e / 0.5) - 1.8 * clamp01((e - 0.5) / 1.1)
				return at + Vector3.new(math.cos(a) * rr, y, math.sin(a) * rr)
			end,
			t1 = rnd(1.4, 1.9),
			s = rnd(2.8, 3.6),
			face = i % 2 == 0,
			spin = 5,
		})
	end
	flock(c, list, at)
	burst(c, at, 2.8, 20)
	ghostRing(c, at, face, 1, 9, 0.55)
	soulFlower(c, at, face, 8, 6, 0.6)
	local g = groundAt(c, at)
	if g.hit and (at - g.pos).Magnitude < 9 then
		groundRing(c, g, 1, 14, 0.6)
		coldPool(c, g, 2, 8, 3, 1)
		ghostFlames(
			c,
			circle(c, g.pos, 2.2, 6),
			{ h = 4.5, life = 2.4, lean = 0.6, turn = 1.5, droop = true, wisps = true }
		)
		pillarTongue(c, g.pos, 14, 0.85)
		ascension(c, g.pos, 18, 1.5, 8, 2.6)
	end
	ArtKit.punch(c, at, "skill", GHOST)
end

-- ------------------------------------------------------------------ C: Wildfire

-- C: palms together (a knot of ghost fire between them) while the ground at the aim lights cold and wisps circle over
-- it; on 0.30 the arms fling out, ghost fire is thrown off both hands and a field of ghost flames springs up over the
-- 12-stud disc; on each later pulse the fire leaps in arcs from flame to flame (and from foe to foe), spreading out to
-- the spread radius; the field burns on and gutters into wisps.
local function wildfire(c: Ctx)
	local spec = c.spec
	local times = ArtKit.pulses(spec)
	local hitAt = spec.hitAt
	local gP = groundAt(c, ArtKit.center(c) + UP * 2)
	local P = gP.pos
	local R = if spec.radius > 0 then spec.radius else 12
	local raw: any = spec.raw
	local spreadR = if type(raw) == "table" and type(raw.spreadRadius) == "number"
		then raw.spreadRadius
		else 10
	local fwd, right = ArtKit.basis(c)
	local ENDT = (times[#times] or hitAt) + 2.5
	local spots: { Vector3 } = {}

	ArtKit.charge(c, { color = GHOST, seconds = hitAt, strength = 0.6 })
	now(c, function()
		knot(c, function(): Vector3
			return ArtKit.hands(c)
		end, hitAt + 0.05, 1.1)
		coldPool(c, gP, 3, R + 1, ENDT + 0.2, 0.75)
		groundRing(c, gP, R + 3, R * 0.4, hitAt)
		-- three wisps circle over the aim, then dive into the ground on the release
		local list: { WispSpec } = {}
		for i = 1, 3 do
			local orbit = orbitPath(
				function(): Vector3?
					return P + UP * 4.5
				end,
				UP,
				function(_e: number): number
					return 7
				end,
				3.2,
				i * 2.09
			)
			local diveFrom: Vector3? = nil
			table.insert(list, {
				path = function(e: number): Vector3?
					if e < hitAt then
						return orbit(e)
					end
					if not diveFrom then
						diveFrom = orbit(hitAt)
					end
					local df = diveFrom
					return if df then df:Lerp(P, clamp01((e - hitAt) / 0.1)) else nil
				end,
				t1 = hitAt + 0.1,
				s = 2.8,
				face = i == 1,
				spin = 5,
			})
		end
		flock(c, list, P)
	end)
	cue(c, 0.06, function()
		ghostFlames(
			c,
			circle(c, P, R * 0.5, 4),
			{ h = 1.6, life = hitAt - 0.04, lean = 0.8, turn = 2 }
		)
	end)
	cue(c, hitAt, function()
		-- the arms fling out: ghost fire thrown off both hands, curling back
		for _, side in { -1, 1 } do
			local hp = ArtKit.hand(c, if side < 0 then "LeftHand" else "RightHand")
			local out = right * side
			for _ = 1, 2 do
				looseWisp(
					hp,
					out * rnd(9, 13) + UP * rnd(-1, 2) + fwd * rnd(-2, 2),
					rnd(1.6, 2.1),
					rnd(0.45, 0.6)
				)
			end
			for k = 1, ArtKit.n(c, 4, hp, 2) do
				ghostPuff(
					hp,
					out * rnd(8, 15) + VolumeFX.dir() * 3,
					rnd(1, 1.6),
					rnd(0.4, 0.8),
					rnd(0.35, 0.5),
					k > 2,
					-2
				)
			end
		end
		-- the field erupts, springing up from the middle outward
		flare(c, P + UP * 1.5, 8, 0.45)
		groundRing(c, gP, 2, R + 2, 0.6)
		burst(c, P + UP, 3, 12, UP, 12)
		local delays = {}
		local count = ArtKit.n(c, 10, P, 5)
		for i = 1, count do
			local a = (i / count) * math.pi * 2 + rnd(-0.25, 0.25)
			local d = R * math.sqrt(rnd(0.05, 0.95))
			table.insert(spots, groundAt(c, ArtKit.onCircle(P, d, a) + UP).pos)
			table.insert(delays, d / R * 0.12)
		end
		ghostFlames(c, spots, {
			h = 8,
			life = ENDT - hitAt,
			lean = 0.5,
			turn = 1.3,
			droop = true,
			wisps = true,
			delays = delays,
		})
		ghostFlames(
			c,
			circle(c, P, 1.8, 3),
			{ h = 11.5, life = ENDT - hitAt - 0.3, lean = 0.3, turn = 1, wide = 1.15 }
		)
		ascension(c, P, 20, 1.6, 7, 3)
		-- wisps rising off the field and wandering
		local list: { WispSpec } = {}
		for i = 1, ArtKit.n(c, 4, P, 2) do
			local from = ArtKit.inDisc(P, R * 0.7) + UP * 2
			local drift = Vector3.new(rnd(-3, 3), rnd(1.5, 3), rnd(-3, 3))
			local ph = math.random() * math.pi * 2
			table.insert(list, {
				path = function(e: number): Vector3?
					return from
						+ drift * e
						+ Vector3.new(math.cos(e * 2.4 + ph), 0, math.sin(e * 2.4 + ph)) * 1.4
				end,
				t0 = rnd(0, 0.5),
				t1 = rnd(1.8, 2.6),
				s = rnd(2, 2.6),
				face = i % 2 == 0,
				spin = 3,
			})
		end
		flock(c, list, P)
		ArtKit.punch(c, P, "skill", GHOST)
	end)
	-- each later pulse: the fire leaps (landing on the pulse)
	for i = 2, #times do
		local t = times[i]
		local LEAP = 0.17
		cue(c, t - LEAP, function()
			local skip: { Instance } = { c.model }
			local foes = foesNear(P, R + spreadR, skip)
			table.sort(foes, function(a: BasePart, b: BasePart): boolean
				return (a.Position - P).Magnitude < (b.Position - P).Magnitude
			end)
			local n = 0
			local from = P + UP * 0.5
			for _, f in foes do
				if n >= 3 then
					break
				end
				local to = f.Position
				leap(c, from, to, rnd(6, 9), LEAP, function()
					flare(c, to, 3.4, 0.3)
					local gf = groundAt(c, to)
					ghostFlames(
						c,
						{ gf.pos },
						{ h = 5, life = math.max(0.6, ENDT - t), lean = 0.5, turn = 1.4 }
					)
				end)
				from = to
				n += 1
			end
			for k = 1, math.max(1, 3 - n) do
				local a = if #spots > 0 then spots[math.random(1, #spots)] else P
				local outDir = flatUnit(a - P, Vector3.new(math.cos(k * 2.1), 0, math.sin(k * 2.1)))
				local dir = CFrame.Angles(0, rnd(-0.9, 0.9), 0):VectorToWorldSpace(outDir)
				local dist = R * 0.5
					+ (R + spreadR * 0.75 - R * 0.5)
						* ((i - 1) / math.max(#times - 1, 1))
						* rnd(0.75, 1.1)
				local b = groundAt(c, P + dir * dist + UP).pos
				leap(c, a + UP * 0.5, b, rnd(6, 9), LEAP, function()
					flare(c, b + UP * 1.2, 3.2, 0.3)
					groundRing(c, groundAt(c, b), 0.6, 4.5, 0.4)
					ghostFlames(c, { b }, {
						h = rnd(5, 7),
						life = math.max(0.6, ENDT - t),
						lean = 0.5,
						turn = 1.4,
						droop = true,
						wisps = true,
					})
				end)
				table.insert(spots, b)
			end
		end)
		cue(c, t, function()
			ArtKit.punch(c, P, "light", GHOST)
		end)
	end
	for _, t in { hitAt + 0.5, hitAt + 1.4 } do
		cue(c, t, function()
			ArtKit.sheet(c, P + UP * 0.6, T.dustSoft, 6, MIST, 2.2)
		end)
	end
end

-- ------------------------------------------------------------------ V: Ghost Serpent

-- The water kit's tube (WaterFX's body: one smooth mesh with a bone at every ring, thin at bone 1, full from 60% of its
-- length) cloned as a glowing Neon tube: the Ghost Serpent's body on its run. nil when the kit isn't loaded.
type Tube = { part: MeshPart, bones: { Bone } }
local TUBE_BONES = 24

local function newTube(color: Color3): Tube?
	local k = ReplicatedStorage:FindFirstChild("EB_VFXKit")
	local src = k and k:FindFirstChild("wtube")
	if not (src and src:IsA("MeshPart")) then
		return nil
	end
	local p = src:Clone()
	local root = p:FindFirstChild("wroot")
	local bones: { Bone } = {}
	for i = 1, TUBE_BONES do
		local b = root and root:FindFirstChild(string.format("wb%02d", i))
		if not (b and b:IsA("Bone")) then
			p:Destroy()
			return nil
		end
		bones[i] = b
	end
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Massless = true
	p.Material = Enum.Material.Neon
	p.Color = color
	p.Transparency = 1
	p.Parent = FX.folder()
	return { part = p, bones = bones }
end

-- A bone's frame at p with its Y along the tube (WaterFX's boneFrame).
local function boneFrame(p: Vector3, along: Vector3): CFrame
	local t = unitOr(along, UP)
	local side = t:Cross(UP)
	if side.Magnitude < 1e-3 then
		side = t:Cross(Vector3.xAxis)
	end
	side = side.Unit
	return CFrame.fromMatrix(p, side, t, side:Cross(t))
end

-- Bend a tube through `pts` (bone 1 first), `w` thick, at transparency t.
local function bendTube(tube: Tube?, pts: { Vector3 }, w: number, t: number)
	if not tube then
		return
	end
	local part = tube.part
	part.Size = Vector3.new(w, w, part.Size.Z)
	part.CFrame = CFrame.new(pts[TUBE_BONES // 2])
	part.Transparency = seenT(math.clamp(t, 0, 1))
	for i = 1, TUBE_BONES do
		local a = pts[math.max(1, i - 1)]
		local b = pts[math.min(TUBE_BONES, i + 1)]
		tube.bones[i].WorldCFrame = boneFrame(pts[i], b - a)
	end
end

-- ak_head's eye sockets from its box centre at natural size (VFXAssets.artEyes) and its natural size.
local HEAD_N = Vector3.new(0.559, 0.5612, 1.2344)
local HEAD_EYES = { Vector3.new(0.1811, -0.0236, -0.0626), Vector3.new(-0.1811, -0.0236, -0.0626) }

-- Wisps drawn into a mouth from round the head (the serpent devouring what it bites).
local function devour(c: Ctx, mouth: () -> Vector3?, hc: CFrame, n: number, reach: number)
	local m0 = mouth()
	if not m0 or not ArtKit.seen(c, m0) then
		return
	end
	local list: { WispSpec } = {}
	for i = 1, ArtKit.n(c, n, m0, 3) do
		local side = if i % 2 == 0 then 1 else -1
		local from = m0
			+ hc.RightVector * side * rnd(reach * 0.6, reach)
			+ hc.UpVector * rnd(-2, 4)
			+ hc.LookVector * rnd(2, 8)
		table.insert(list, {
			path = spiralTo(from, mouth, 0, rnd(0.16, 0.24), rnd(0.2, 0.45)),
			t1 = 0.24,
			s = rnd(1.8, 2.4),
			face = i <= 2,
			spin = 9,
		})
	end
	flock(c, list, m0)
end

-- The serpent's ghost lingering at the end of the line: a faint head forming, looking back, its eyes glinting once
-- before it dissolves.
local function lingerHead(c: Ctx, at: Vector3, look: Vector3, life: number, size: number)
	if not ArtKit.seen(c, at) then
		return
	end
	local keep = life + 1
	local heart = dmesh("ak_head", at, PALE, keep)
	local shell = dmesh("ak_head", at, SHADE, keep)
	local eyes = { dmesh("ak_eye", at, SPIRIT, keep), dmesh("ak_eye", at, SPIRIT, keep) }
	local pieces: { Piece } = {}
	for _, q in { heart, shell, eyes[1], eyes[2] } do
		if q then
			table.insert(pieces, q)
		end
	end
	local hs = HEAD_N * size
	drive(c, life, pieces, function(e)
		local k = e / life
		local vis = math.sin(math.pi * k)
		local p = at + UP * (0.8 * k)
		local cf = lookAlong(p, look, -UP)
		place(heart, cf, hs, 1 - 0.3 * vis, PALE:Lerp(GHOST, 0.5))
		place(shell, cf, hs * 1.12, 1 - 0.16 * vis, SHADE)
		local glint = math.exp(-((k - 0.45) / 0.09) ^ 2)
		for i = 1, 2 do
			local ex = HEAD_EYES[i]
			local ep = cf:PointToWorldSpace(ex * size)
			local sideV = cf.RightVector * (if ex.X > 0 then 1 else -1)
			local ecf = CFrame.lookAt(ep, ep + (sideV * 0.8 + cf.LookVector * 0.6), cf.UpVector)
			local ew = hs.X * 0.27
			place(eyes[i], ecf, Vector3.new(ew, ew * 0.44, ew * 0.2), 1 - (0.3 + 0.7 * glint) * vis)
		end
		return
	end)
end

-- V: the world drops into a violet dusk. A serpent of ghost flame coils up out of the ground ahead of the caster (the
-- camera behind sees the caster dark against it), wisps rising into it from all round; its head (a dragon-like head of
-- translucent flame, no skull, a mane of ghost fire) hangs over the coil looking back at the caster and its eyes open.
-- It rears up and on 1.00 strikes: it loops up and over and dives to the line, then surges the full 55 studs, weaving,
-- 14 studs wide, biting on each of the six hits (wisps drawn into its mouth), its body pouring off the coil after it and
-- a trail of ghost fire springing up behind. At the end it climbs a spiral 30 studs into the sky and bursts into a storm
-- of wisps raining down, a ring of ghost flames erupting under it. The trail burns cold for seconds; then its ghost
-- looks back once.
local function ghostSerpent(c: Ctx)
	local spec = c.spec
	local hitAt = spec.hitAt
	local range = if spec.range > 0 then spec.range else 55
	local speed = if spec.speed > 0 then spec.speed else 45
	local width = if spec.width > 0 then spec.width else 14
	local travel = range / speed
	local times = ArtKit.pulses(spec)
	local r0 = ArtKit.root(c)
	if not r0 then
		return
	end
	local fwd, right = ArtKit.basis(c)
	local gBase = groundAt(c, r0.Position)
	local base = gBase.pos
	-- the ground's height along the line (sampled once: the serpent swims over slopes)
	local heights: { number } = {}
	for i = 0, 11 do
		heights[i + 1] =
			math.clamp(groundAt(c, base + fwd * (range * i / 11) + UP * 8).pos.Y - base.Y, -6, 6)
	end
	local function gy(dist: number): number
		local x = math.clamp(dist / range * 11, 0, 11)
		local i = math.floor(x)
		local a = heights[i + 1] or 0
		local b = heights[math.min(i + 2, 12)] or a
		return a + (b - a) * (x - i)
	end

	local HEAD = Vector3.new(width * 0.86, width * 0.7, width * 1.3) -- the head's box (12 x 9.8 x 18.2 at 14 wide)
	local NSEG = 20
	local LEN = 32 -- (round 10: at 46 its tail stayed by the camera the whole run, so it never seemed to race away)
	local SPACING = LEN / (NSEG - 1)
	local NECK = HEAD.Z * 0.36
	local CRUISE = 10 -- the head rides high over its body, above the horizon from the camera behind
	local STRIKE = 0.17 -- the looping strike: up, over and down to the line
	local D0 = 16 -- where the strike meets the line
	local tEnd = hitAt + travel
	local CLIMB = 0.42 -- at the end of the line it climbs a spiral into the sky
	local tBurst = tEnd + CLIMB
	local AFTER = tEnd + 4.2 -- the trail of ghost fire burns until about here

	-- the rift it rises out of: a pool of ghost fire on the ground ahead of the caster (round 1: a coil round the caster
	-- engulfed the camera; round 2: a coil ahead piled into one cyan mass with the head lost in it)
	local E0 = groundAt(c, base + fwd * 11 + right * 1.5).pos
	-- the head rises out of it in an S, curving back toward the caster, and perches over it looking back at the
	-- caster (the camera sees its face); it rears up before the strike, loops up and over and dives to the line
	local dirBack = (-fwd * math.cos(0.38) - UP * math.sin(0.38)).Unit
	local dirRear = (-fwd * 0.35 + UP * 0.94).Unit
	local H0 = base + fwd * 7.5 + right * 0.5 + UP * 8.5
	local rearPos = H0 + fwd * 1.6 + UP * 1.8
	local D = base + fwd * D0 + UP * (gy(D0) + CRUISE)
	-- (round 9: a big loop up and over left half the body coiled in a heap in front of the camera through the run; a
	-- low arc forward over the rift instead)
	local overCtrl = rearPos + UP * 2.5 + fwd * 5
	local RISE0, PERCH = 0.12, 0.56 -- the head breaks out of the rift, and perches

	-- the body's path: straight down under the rift (hidden), the rise, then wherever the head goes (its last point
	-- follows the perched head until the strike, so the neck bends as it sways and rears)
	local pts: { Vector3 } = {}
	local acc: { number } = {}
	local function push(p: Vector3)
		local n = #pts
		acc[n + 1] = if n > 0 then acc[n] + (p - pts[n]).Magnitude else 0
		pts[n + 1] = p
	end
	push(E0 - UP * (LEN + NECK + 4))
	push(E0)
	local accE0 = acc[2]
	local c1 = E0 + UP * 6 + right * 2.5
	local c2 = H0 + fwd * 4 + UP * 1.5 - right * 1
	for i = 1, 20 do
		local u = i / 20
		local v = 1 - u
		push(E0 * (v * v * v) + c1 * (3 * v * v * u) + c2 * (3 * v * u * u) + H0 * (u * u * u))
	end
	local riseLen = acc[#pts] - accE0
	-- a point (and the way the path runs there) at arc length `arc` along the path
	local function pointAt(arc: number): (Vector3, Vector3)
		local n = #pts
		if arc <= 0 then
			return pts[1], UP
		end
		if arc >= acc[n] then
			return pts[n], unitOr(pts[n] - pts[n - 1], fwd)
		end
		local lo, hi = 1, n
		while hi - lo > 1 do
			local mid = (lo + hi) // 2
			if acc[mid] <= arc then
				lo = mid
			else
				hi = mid
			end
		end
		local a, b = pts[lo], pts[hi]
		return a:Lerp(b, (arc - acc[lo]) / math.max(acc[hi] - acc[lo], 1e-4)), unitOr(b - a, fwd)
	end
	local function riseArc(t: number): number
		return accE0 + riseLen * easeOut((t - RISE0) / (PERCH - RISE0))
	end

	-- the run weaves a wide S, one wave to a body length, so its curves show from behind (round 6: a near-straight
	-- run hid the body behind its own head)
	local function weaveAt(d: number): number
		return 9 * math.sin((math.max(d, D0) - D0) / 46 * math.pi * 2)
	end
	local function cruise(d: number, t: number): Vector3
		return base + fwd * d + right * weaveAt(d) + UP * (gy(d) + CRUISE + 0.9 * math.sin(t * 8.5))
	end
	local pE = cruise(range, tEnd)
	local Ec = base + fwd * (range - 1.5)
	local relE = pE - Ec
	local aE = math.atan2(relE.Z, relE.X)
	local rE = Vector3.new(relE.X, 0, relE.Z).Magnitude
	local function headAt(t: number): Vector3
		if t < PERCH then
			return (pointAt(riseArc(t)))
		end
		if t < hitAt then
			local rear = smooth((t - 0.8) / 0.17)
			local sway = right * math.sin(t * 2.3) * 0.6 + UP * math.sin(t * 3.4) * 0.4
			return H0:Lerp(rearPos, rear) + sway * (1 - rear)
		end
		if t < hitAt + STRIKE then
			return bezier(rearPos, overCtrl, D, easeOut((t - hitAt) / STRIKE))
		end
		if t <= tEnd then
			return cruise(D0 + (range - D0) * ((t - hitAt - STRIKE) / (travel - STRIKE)), t)
		end
		local k = clamp01((t - tEnd) / CLIMB)
		local a = aE + k * 1.3 * math.pi * 2
		local rr = rE + (6 - rE) * smooth(k * 1.5)
		return Vector3.new(Ec.X + math.cos(a) * rr, pE.Y + 30 * k ^ 0.85, Ec.Z + math.sin(a) * rr)
	end
	local function headDirAt(t: number): Vector3
		if t < hitAt then
			local back = dirBack:Lerp(dirRear, smooth((t - 0.8) / 0.17)).Unit
			if t >= PERCH then
				return back
			end
			-- rising out of the rift it faces the way it climbs, turning to the caster as it perches
			local climb = unitOr(headAt(t + 0.025) - headAt(t), UP)
			return climb:Lerp(back, smooth((t - (PERCH - 0.16)) / 0.16)).Unit
		end
		return unitOr(headAt(t + 0.025) - headAt(t), fwd)
	end
	-- the bite: a snap forward on each hit
	local function biteK(t: number): number
		local best = 0
		for _, bt in times do
			local x = t - bt
			if x > -0.06 and x < 0.16 then
				best = math.max(best, if x < 0 then 1 + x / 0.06 else 1 - x / 0.16)
			end
		end
		return best
	end

	type State = { head: CFrame, mouth: Vector3, segs: { Vector3 } }
	local state: State = { head = lookAlong(H0, dirBack, fwd), mouth = H0, segs = {} }

	ArtKit.charge(c, { color = GHOST, seconds = hitAt, strength = 1, dim = DIM })

	now(c, function()
		if not ArtKit.seen(c, base) then
			return
		end
		local LIFE = tBurst + 0.05 - c.late
		if LIFE <= 0.1 then
			return
		end
		local keep = LIFE + 1
		local pieces: { Piece } = {}
		local function add(q: Piece?): Piece?
			if q then
				table.insert(pieces, q)
			end
			return q
		end
		local headHeart = add(dmesh("ak_head", E0, CORE, keep))
		local headShell = add(dmesh("ak_head", H0, SHADE, keep))
		-- (round 3: in the dim the translucent head blended into its body; a glowing outline draws its horned
		-- silhouette)
		local outline: Highlight? = nil
		if headHeart then
			local hl = Instance.new("Highlight")
			hl.Adornee = headHeart.h.part
			hl.FillColor = GHOST
			hl.FillTransparency = 1
			hl.OutlineColor = PALE
			hl.OutlineTransparency = 1
			hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
			hl.Parent = FX.folder()
			outline = hl
		end
		local function dropOutline()
			local hl = outline
			if hl then
				outline = nil
				hl:Destroy()
			end
		end
		FX.after(LIFE + 0.05, dropOutline)
		local eyes =
			{ add(dmesh("ak_eye", H0, SPIRIT, keep)), add(dmesh("ak_eye", H0, SPIRIT, keep)) }
		local eyeGlow = { add(dmesh("ball", H0, GHOST, keep)), add(dmesh("ball", H0, GHOST, keep)) }
		local mouthGlow = add(dmesh("ball", H0, PALE, keep))
		local mane: { Piece? } = {}
		for i = 1, 6 do
			mane[i] = add(dmesh(if i % 2 == 0 then "ak_flame_a" else "ak_flame_c", H0, CORE, keep))
		end
		-- the body: a translucent cyan tube round a white spine line, and a mane of ghost flames (mint hearts, violet
		-- shells) splaying left and right off its back (round 1: a body of glowing balls read as a heap of bubbles;
		-- round 3: a chain of flame tongues alone read as a cloud)
		local hearts: { Piece? } = {}
		local shells: { Piece? } = {}
		local tubes: { Piece? } = {}
		local cores: { Piece? } = {}
		local names: { string } = {}
		for j = 1, NSEG do
			local name = if j <= NSEG * 0.45 then "ak_flame_b" else "ak_flame_c"
			names[j] = name
			hearts[j] = add(dmesh(name, E0, CORE, keep))
			shells[j] = add(dmesh(name, E0, SHADE, keep))
			tubes[j] = if j < NSEG then add(dmesh("cylinder", E0, GHOST, keep)) else nil
			cores[j] = if j < NSEG then add(dmesh("cylinder", E0, SPIRIT, keep)) else nil
		end
		-- the body on the run (round 6: overlapping translucent tongues read as a murky heap from behind): one smooth
		-- cyan tube, a darker violet one under it for its belly and edge, a white-hot spine along its back, and a mane
		-- of crisp thin tongues standing along the spine; it takes over from the charge's body during the strike
		local bodyT = newTube(GHOST:Lerp(CORE, 0.25))
		local bellyT = newTube(DUSK:Lerp(SHADE, 0.35))
		local spineT = newTube(SPIRIT)
		local running = bodyT ~= nil and bellyT ~= nil and spineT ~= nil
		local MANE = 10
		local mane2: { Piece? } = {}
		if running then
			for k = 1, MANE do
				mane2[k] = add(dmesh("ak_flame_a", E0, CORE, keep))
			end
		end
		local function dropTubes()
			for _, tb in { bodyT, bellyT, spineT } do
				if tb and tb.part.Parent then
					tb.part:Destroy()
				end
			end
		end
		FX.after(LIFE + 0.05, dropTubes)
		local bodyP: { Vector3 } = table.create(TUBE_BONES, E0)
		local bellyP: { Vector3 } = table.create(TUBE_BONES, E0)
		local spineP: { Vector3 } = table.create(TUBE_BONES, E0)
		local formedA: { number } = {}
		local widthA: { number } = {}
		local nextPuff, nextShed = 0, 0.1
		drive(c, LIFE, pieces, function(e)
			local t = e + c.late
			if t >= tBurst - 0.02 then
				dropOutline()
				dropTubes()
				return false
			end
			local hp = headAt(t)
			local n = #pts
			local headArc: number
			if t < PERCH then
				headArc = riseArc(t)
			elseif t < hitAt then
				pts[n] = hp
				acc[n] = acc[n - 1] + (hp - pts[n - 1]).Magnitude
				headArc = acc[n]
			else
				if (hp - pts[n]).Magnitude > 0.45 then
					push(hp)
				end
				headArc = acc[#pts]
			end
			local dir = headDirAt(t)
			local bk = biteK(t)
			local appear = if t < hitAt then easeBack((t - RISE0) / 0.3) else 1
			local shown = clamp01(appear)
			-- (it swells to 1.15 on the run, so the head reads leading from behind)
			local scaleH = (if t < hitAt then 0.8 else 0.8 + 0.35 * smooth((t - hitAt) / 0.25))
				* (1 + 0.12 * bk)
				* math.max(appear, 0.02)
			local pos = hp + dir * 2.4 * bk - UP * 1.0 * bk
			local hcf = lookAlong(pos, dir, -fwd)
			state.head = hcf
			local hl = outline
			if hl then
				hl.OutlineTransparency = seenT(0.2 + 0.8 * (1 - shown))
				hl.FillTransparency = seenT(0.8 + 0.2 * (1 - shown))
			end
			local hs = HEAD * scaleH
			-- the head: translucent mint flame in a violet shell, glowing eyes, a mane of ghost fire
			place(
				headHeart,
				hcf,
				hs,
				0.15 + 0.85 * (1 - shown),
				CORE:Lerp(GHOST, 0.2 + 0.2 * math.sin(t * 5))
			)
			place(
				headShell,
				hcf * CFrame.new(0, 0, hs.Z * 0.03),
				hs * 1.12,
				0.7 + 0.3 * (1 - shown),
				SHADE
			)
			local open = if t < 0.6 then 0.08 else smooth((t - 0.6) / 0.08)
			for i = 1, 2 do
				local ex = HEAD_EYES[i]
				local ep = hcf:PointToWorldSpace(
					Vector3.new(
						ex.X * hs.X / HEAD_N.X,
						ex.Y * hs.Y / HEAD_N.Y,
						ex.Z * hs.Z / HEAD_N.Z
					)
				)
				local sideV = hcf.RightVector * (if ex.X > 0 then 1 else -1)
				-- (round 5: in the sockets the eyes sank inside the translucent head; they sit proud of it now)
				ep += sideV * hs.X * 0.07 + hcf.LookVector * hs.Z * 0.06 + hcf.UpVector * hs.Y * 0.04
				local ecf =
					CFrame.lookAt(ep, ep + (sideV * 0.6 + hcf.LookVector * 0.8), hcf.UpVector)
				local ew = hs.X * 0.4
				place(
					eyes[i],
					ecf,
					Vector3.new(ew, ew * 0.44 * math.max(open, 0.06), ew * 0.2),
					if shown > 0.3 then 0 else 1,
					SPIRIT
				)
				place(
					eyeGlow[i],
					CFrame.new(ep + sideV * 0.3 + hcf.LookVector * 0.4),
					-- (brighter on the run, where the camera behind sees them glowing at the head's flanks)
					Vector3.one
						* ew
						* (0.85 - 0.3 * smooth((t - hitAt) / 0.3)) -- (round 12: large and white they read as discs)
						* (0.35 + 0.65 * open)
						* (1 + 0.3 * bk),
					0.42 - 0.26 * smooth((t - hitAt) / 0.3) + 0.45 * (1 - open) + 0.5 * (1 - shown),
					GHOST:Lerp(SPIRIT, smooth((t - hitAt) / 0.3))
				)
			end
			local mp = hcf:PointToWorldSpace(Vector3.new(0, -hs.Y * 0.18, -hs.Z * 0.42))
			state.mouth = mp
			place(
				mouthGlow,
				CFrame.new(mp),
				Vector3.one * (1.6 + 2.2 * bk) * scaleH,
				0.45 - 0.3 * bk + 0.55 * (1 - shown) + 0.35 * smooth((t - hitAt) / 0.3) * (1 - bk)
			)
			for i = 1, 6 do
				local name = if i % 2 == 0 then "ak_flame_a" else "ak_flame_c"
				local sideK = ((i - 1) % 3) - 1
				local row = math.floor((i - 1) / 3)
				local rootP = hcf:PointToWorldSpace(
					Vector3.new(
						sideK * hs.X * 0.28,
						hs.Y * (0.32 - 0.06 * row),
						hs.Z * (0.05 + 0.22 * row)
					)
				)
				local back = (
					-hcf.LookVector * 0.85
					+ hcf.UpVector * 0.55
					+ hcf.RightVector * sideK * 0.35
				).Unit
				local h = hs.Y * (0.5 + 0.12 * math.noise(i * 3.1, t * 7)) * (1 - 0.15 * row)
				local sz = tongueSize(name, math.max(0.05, h), 1.25)
				local rcf = ArtKit.along(rootP, back)
					* CFrame.Angles(0, t * 3 * (if i % 2 == 0 then 1 else -1), 0)
				place(
					mane[i],
					tongueCF(name, rcf, sz),
					sz,
					0.25 + 0.75 * (1 - shown),
					CORE:Lerp(GHOST, 0.5)
				)
			end
			-- the body, found back along its path from the head; what is still under the rift is hidden (it pours out
			-- of it); on the run the head rides high and the body drops low behind it
			local widthMul = if t < hitAt then 0.45 else 0.45 + 0.55 * smooth((t - hitAt) / 0.3)
			local runK = smooth((t - hitAt - STRIKE) / 0.35)
			local runMix = if running then smooth((t - hitAt) / STRIKE) else 0
			local segs = state.segs
			for j = 1, NSEG do
				local sj = (j - 1) / (NSEG - 1)
				local target = headArc - NECK * math.max(scaleH, 0.5) - (j - 1) * SPACING
				local p, tan = pointAt(target)
				tan = unitOr(tan, dir)
				p += square(tan) * math.sin(t * 6.5 - j * 0.55) * 0.6 * (1 - sj * 0.3)
				-- (a little narrower than the line so the head stands out; the violet shells span the 14)
				local w = width
					* 0.8
					* widthMul
					* (1 - 0.72 * sj ^ 1.2)
					* (1 + 0.07 * math.noise(j * 1.7, t * 5))
				if runK > 0 then
					local floor = base.Y + gy((p - base):Dot(fwd)) + w * 0.28
					p = Vector3.new(p.X, math.max(floor, p.Y - 6 * smooth((j - 1) / 6) * runK), p.Z)
				end
				segs[j] = p
				widthA[j] = w
				-- (out of the rift: hidden below it, swelling as it comes up through it)
				local out = clamp01((target - accE0 + 0.5) / 2.5)
				local formed = out * (if t < hitAt then clamp01(appear) else 1)
				formedA[j] = formed
				local gone = math.max(1 - formed, runMix)
				local name = names[j]
				local side = square(tan) * (if j % 2 == 0 then 1 else -1)
				local L = w * 0.9 * (1 + 0.15 * math.noise(j * 2.9, t * 6)) * (0.35 + 0.65 * out)
				local lean = 0.5 + 0.12 * math.sin(t * 7 - j * 0.6)
				local rcf = ArtKit.along(
					p + UP * w * 0.12,
					(UP * 0.85 + side * lean - tan * 0.45).Unit
				) * CFrame.Angles(0, j * 0.8 + t * 2.5, 0)
				local sz = tongueSize(name, L, 1.15)
				place(
					hearts[j],
					tongueCF(name, rcf, sz),
					sz,
					0.34 + 0.66 * gone + 0.08 * sj,
					CORE:Lerp(GHOST, 0.25 + 0.5 * sj)
				)
				local sz2 = tongueSize(name, L * 1.1, 1.5)
				place(
					shells[j],
					tongueCF(name, rcf, sz2),
					sz2,
					0.82 + 0.18 * gone,
					SHADE:Lerp(DUSK, sj)
				)
			end
			-- the tube and its white spine line, segment to segment
			for j = 1, NSEG - 1 do
				local p, q = segs[j], segs[j + 1]
				local d = q - p
				local len = d.Magnitude
				if len > 0.1 then
					local gone =
						math.max(1 - math.min(formedA[j] or 1, formedA[j + 1] or 1), runMix)
					local sj = (j - 1) / (NSEG - 1)
					local tw = math.max(1, (widthA[j] or width) * 0.5)
					local cf = ArtKit.alongX((p + q) / 2, d)
					place(
						tubes[j],
						cf,
						Vector3.new(len + tw * 0.4, tw, tw),
						0.45 + 0.55 * gone,
						GHOST:Lerp(JADE, sj)
					)
					local cw = math.max(0.5, tw * 0.32)
					place(
						cores[j],
						cf,
						Vector3.new(len + cw, cw, cw),
						0.1 + 0.9 * gone,
						SPIRIT:Lerp(GHOST, 0.55 * sj)
					)
				end
			end
			-- the run body: the tubes bent through the path from the tail (bone 1) to the neck (bone 24), the head
			-- riding high and the body low behind it, the white spine on top and the violet belly under it
			if runMix > 0 then
				local bw = 6.5 * (0.6 + 0.4 * smooth((t - hitAt) / 0.3))
				local neckArc = headArc - NECK * math.max(scaleH, 0.5)
				for i = 1, TUBE_BONES do
					local k = (i - 1) / (TUBE_BONES - 1)
					local back = (1 - k) * LEN
					local p = pointAt(neckArc - back)
					if runK > 0 then
						local floor = base.Y + gy((p - base):Dot(fwd)) + bw * 0.45
						p = Vector3.new(
							p.X,
							math.max(floor, p.Y - 6 * smooth(back / (6 * SPACING)) * runK),
							p.Z
						)
					end
					local taper = 0.3 + 0.7 * math.min(1, k / 0.6)
					bodyP[i] = p
					bellyP[i] = p - UP * bw * 0.17 * taper
					spineP[i] = p + UP * bw * 0.5 * taper -- (on the top surface: inside the tube it was hidden)
				end
				local veil = 1 - runMix
				bendTube(bodyT, bodyP, bw, 0.22 + 0.78 * veil)
				bendTube(bellyT, bellyP, bw * 1.12, 0.2 + 0.8 * veil)
				bendTube(spineT, spineP, math.max(0.9, bw * 0.17), veil)
				-- the mane: crisp tongues standing along the spine, leaning back, turning a little
				for m = 1, MANE do
					local i = TUBE_BONES - 1 - (m - 1) * 2
					local k = (i - 1) / (TUBE_BONES - 1)
					local taper = 0.3 + 0.7 * math.min(1, k / 0.6)
					local tan = unitOr(spineP[i + 1] - spineP[i - 1], dir)
					local sideV = square(tan) * (if m % 2 == 0 then 0.22 else -0.22)
					local h = 4.4 * taper * (1 + 0.15 * math.noise(m * 1.9, t * 6))
					local sz = tongueSize("ak_flame_a", h, 1.05)
					local rcf = ArtKit.along(spineP[i], (UP * 0.85 - tan * 0.5 + sideV).Unit)
						* CFrame.Angles(0, t * 2 + m, 0)
					place(
						mane2[m],
						tongueCF("ak_flame_a", rcf, sz),
						sz,
						0.12 + 0.88 * veil,
						CORE:Lerp(GHOST, 0.3 * (1 - k))
					)
				end
			else
				for _, tb in { bodyT, bellyT, spineT } do
					if tb then
						tb.part.Transparency = 1
					end
				end
			end
			-- it burns: puffs of ghost fire shed off the body, drifting sideways (fewer on the run: clean shapes)
			if e >= nextPuff then
				nextPuff = e + (if runMix > 0.5 then 0.07 else 0.025) / math.max(FX.quality(), 0.35)
				local j = math.random(1, NSEG)
				local p = segs[j]
				if p and (formedA[j] or 0) > 0.5 then
					local w = widthA[j] or width
					ghostPuff(
						p + VolumeFX.dir() * w * 0.3,
						square(dir) * rnd(-9, 9) + UP * rnd(-2, 3) - dir * rnd(2, 6),
						w * rnd(0.2, 0.28),
						w * rnd(0.3, 0.4),
						rnd(0.35, 0.5),
						true,
						-2
					)
				end
			end
			if t >= hitAt and e >= nextShed then
				nextShed = e + 0.2 / math.max(FX.quality(), 0.35)
				local sideV = hcf.RightVector * (if math.random() < 0.5 then 1 else -1)
				looseWisp(
					pos + sideV * hs.X * 0.45,
					sideV * rnd(5, 9) - dir * rnd(6, 10) + UP * rnd(-2, 2),
					rnd(2, 2.6),
					rnd(0.6, 0.8)
				)
			end
			return
		end)
		-- the rift: a pool of ghost fire (the kit's ripple disc turning, cold light round it), ghost flames ringing it
		local gE0 = groundAt(c, E0)
		coldPool(c, gE0, 2, 9, tEnd + 1, 1)
		kmesh("ak_ripple", {
			cf = FX.onGround(gE0, 0) + gE0.normal * 0.15,
			size = Vector3.new(2, 0.3, 2),
			toSize = Vector3.new(12, 0.5, 12),
			color = GHOST,
			toColor = SHADE,
			t = 0.35,
			toT = 1,
			fadeAt = 0.6,
			life = hitAt + 0.7,
			ease = "out",
			spin = 1.5,
		})
		ghostFlames(c, circle(c, E0, 4, 7), {
			h = 4.5,
			life = hitAt + 0.25,
			lean = 0.6,
			turn = 1.6,
			droop = true,
			wisps = true,
			delays = { 0.05, 0.08, 0.11, 0.14, 0.17, 0.2, 0.23 },
		})
		-- wisps rising from all round into it
		local list: { WispSpec } = {}
		local nw = ArtKit.n(c, 12, base, 5)
		local aFwd = math.atan2(fwd.Z, fwd.X)
		for i = 1, nw do
			-- (from the far side and the flanks only: behind the caster they would brush the camera)
			local a = aFwd + ((i - 0.5) / nw - 0.5) * math.pi * 1.5 + rnd(-0.15, 0.15)
			local from = E0 + Vector3.new(math.cos(a), 0, math.sin(a)) * rnd(9, 13) + UP * 0.6
			local t0 = math.max(0, rnd(0.05, 0.6) - c.late)
			table.insert(list, {
				path = spiralTo(from, function(): Vector3?
					return H0
				end, t0, t0 + 0.42, rnd(0.6, 0.9)),
				t0 = t0,
				t1 = t0 + 0.42,
				s = rnd(2.2, 2.8),
				face = i % 3 == 0,
				spin = 6,
			})
		end
		flock(c, list, E0)
	end)
	-- the pull: rings of cold light closing in on the rift
	for _, t in { 0.25, 0.6 } do
		cue(c, t, function()
			groundRing(c, groundAt(c, E0), 16, 5, 0.4)
		end)
	end
	-- the head breaks out of the rift in a burst of ghost fire, and perches; its eyes open on the caster
	cue(c, RISE0, function()
		flare(c, E0 + UP * 1.5, 7, 0.4)
		burst(c, E0 + UP, 3, 14, UP, 16)
		ArtKit.punch(c, E0, "skill", GHOST)
	end)
	cue(c, PERCH - 0.06, function()
		burst(c, H0, 2.2, 8)
	end)
	cue(c, 0.6, function()
		local hc = state.head
		for i = 1, 2 do
			local ex = HEAD_EYES[i]
			flare(
				c,
				hc:PointToWorldSpace(
					Vector3.new(ex.X / HEAD_N.X * HEAD.X * 0.8, 0, ex.Z / HEAD_N.Z * HEAD.Z * 0.8)
				),
				3,
				0.3
			)
		end
		ArtKit.bloom(0.6, 0.04, 0.1, 0.4)
	end)
	-- small spurts out of the mouth before the strike
	for _, t in { 0.7, 0.82, 0.92 } do
		cue(c, t, function()
			burst(c, state.mouth, 1.8, 6, state.head.LookVector)
			flare(c, state.mouth, 3, 0.25)
		end)
	end
	-- the strike
	cue(c, hitAt, function()
		flare(c, rearPos, 5, 0.35)
		ArtKit.punch(c, D, "ultimate", GHOST)
		ArtKit.dim(c, DIM_RUN, travel + CLIMB + 0.3, 0.25)
	end)
	cue(c, hitAt + STRIKE, function()
		local gD = groundAt(c, D)
		flare(c, D + UP * 0.5, 14, 0.55)
		groundRing(c, gD, 3, 16, 0.8)
		ghostRing(c, D + UP * 4, fwd, 3, 8, 0.4)
		burst(c, D, 3.2, 20)
		ghostFlames(
			c,
			circle(c, gD.pos, 3.5, 6),
			{ h = 3.5, life = 1, lean = 0.5, turn = 1.3, droop = true, wisps = true }
		)
		ArtKit.punch(c, D, "heavy", GHOST)
		-- the trail of ghost fire springing up behind it as it passes, and the cold light along the line
		local spots: { Vector3 } = {}
		local delays: { number } = {}
		local lives: { number } = {}
		local side = 1
		local d = D0 + 4
		while d <= range - 1 do
			local pass = math.max(0, (d - D0) / (range - D0) * (travel - STRIKE))
			table.insert(
				spots,
				groundAt(c, base + fwd * d + right * (weaveAt(d) + side * rnd(2.5, 4.5))).pos
			)
			table.insert(delays, pass)
			table.insert(lives, math.max(1, AFTER - (hitAt + STRIKE + pass)) * rnd(0.85, 1.05))
			side = -side
			d += rnd(3.6, 4.6)
		end
		ghostFlames(c, spots, {
			h = 4.5,
			life = 3,
			lean = 0.45,
			turn = 1.2,
			droop = true,
			wisps = true,
			delays = delays,
			lives = lives,
		})
		for k = 0, 4 do
			local dd = D0 + k * (range - D0) / 4
			local pass = (dd - D0) / (range - D0) * (travel - STRIKE)
			coldPool(
				c,
				groundAt(c, base + fwd * dd + right * weaveAt(dd)),
				2,
				8,
				math.max(1, AFTER + 0.4 - (hitAt + STRIKE + pass)),
				1,
				pass
			)
		end
	end)
	-- each bite
	for i, bt in times do
		cue(c, bt, function()
			local m = state.mouth
			local hc = state.head
			local last = i == #times
			flare(c, m, if last then 12 else 9, 0.35)
			-- (round 3: a 15-stud hoop on every bite stacked into a target over the serpent)
			ghostRing(c, m, hc.LookVector, 2.5, if last then 12 else 8, 0.4)
			devour(c, function(): Vector3?
				return state.mouth
			end, hc, 6, 9)
			local g = groundAt(c, hc.Position)
			local rv = flatUnit(hc.RightVector, right)
			burst(c, g.pos + rv * 6 + UP, 2, 7)
			burst(c, g.pos - rv * 6 + UP, 2, 7)
			ArtKit.punch(c, m, "heavy", GHOST)
		end)
	end
	-- the end: high over the end of the line it bursts into a storm of wisps raining down, ghost flames erupting under it
	cue(c, tBurst, function()
		local hp = state.head.Position
		local gE = groundAt(c, base + fwd * range)
		flare(c, hp, 22, 0.6)
		pillarTongue(c, gE.pos, 30, 1.3)
		local list: { WispSpec } = {}
		local count = ArtKit.n(c, 30, hp, 10)
		local segs = state.segs
		for i = 1, count do
			local src = if i <= 10 or #segs == 0
				then hp
				else segs[math.random(1, math.min(#segs, 12))]
			local d = (VolumeFX.dir() + UP * 0.25).Unit
			table.insert(list, {
				path = flingPath(
					src,
					d,
					rnd(10, 20),
					0.5,
					Vector3.new(rnd(-2.5, 2.5), -3.5, rnd(-2.5, 2.5))
				),
				t1 = rnd(2.6, 3.4),
				s = rnd(3, 4),
				face = i % 2 == 0,
				spin = rnd(3, 5),
			})
		end
		flock(c, list, hp)
		for j = 1, #segs do
			local p = segs[j]
			for _ = 1, 2 do
				ghostPuff(
					p,
					VolumeFX.dir() * rnd(5, 11),
					rnd(2.5, 3.6),
					rnd(1.4, 2.4),
					rnd(0.7, 1.1),
					true,
					-3
				)
			end
		end
		burst(c, hp, 4, 24)
		ghostRing(c, hp, backFace(c, 0.5), 4, 24, 0.7)
		ghostRing(c, hp, UP, 3, 20, 0.7, 0.06)
		groundRing(c, gE, 4, 34, 0.9)
		coldPool(c, gE, 4, 15, 4.2, 1)
		ghostFlames(c, circle(c, gE.pos, 7, 8), {
			h = 12,
			life = 2.8,
			lean = 0.35,
			turn = 1,
			droop = true,
			wisps = true,
			delays = { 0, 0.03, 0.06, 0.09, 0.12, 0.15, 0.18, 0.21 },
		})
		ascension(c, gE.pos, 30, 1.8, 8, 4)
		ArtKit.punch(c, hp, "ultimate", GHOST)
	end)
	-- the aftermath: mist rolls along the line; at the end the serpent's ghost looks back once
	for _, t in { tBurst + 0.3, tBurst + 1.3 } do
		cue(c, t, function()
			for k = 1, 3 do
				ArtKit.sheet(c, base + fwd * (range * k / 3.2) + UP * 0.6, T.dustSoft, 4, MIST, 2.2)
			end
		end)
	end
	cue(c, tBurst + 1.9, function()
		local gE = groundAt(c, base + fwd * range)
		lingerHead(c, gE.pos + UP * 11, -fwd, 1.5, 16 / HEAD_N.X)
	end)
end

-- ------------------------------------------------------------------ F: Wisp Jet

-- The flight: ghost fire streaming back off the feet like a jet, three wisps braiding round the path just behind the
-- body, wings of ghost flame along both arms, wisps peeling off; following the root for `rideT`.
local function jetRide(c: Ctx, rideT: number)
	local r0 = ArtKit.root(c)
	if not r0 then
		return
	end
	local keep = rideT + 1
	local pieces: { Piece } = {}
	local function add(q: Piece?): Piece?
		if q then
			table.insert(pieces, q)
		end
		return q
	end
	type Braid = { heart: Piece?, shell: Piece?, eyeL: Piece?, eyeR: Piece?, a0: number }
	local braid: { Braid } = {}
	for i = 1, 3 do
		local b: Braid = {
			heart = add(dmesh("ak_wisp", r0.Position, PALE, keep)),
			shell = add(dmesh("ak_wisp", r0.Position, GHOST, keep)),
			eyeL = nil,
			eyeR = nil,
			a0 = i * 2.09,
		}
		if i == 1 then
			b.eyeL = add(dmesh("ball", r0.Position, HOLLOW, keep))
			b.eyeR = add(dmesh("ball", r0.Position, HOLLOW, keep))
		end
		table.insert(braid, b)
	end
	local wings: { Piece? } = {}
	local wingShells: { Piece? } = {}
	for i = 1, 6 do
		local name = if i % 3 == 0 then "ak_flame_a" else "ak_flame_c"
		wings[i] = add(dmesh(name, r0.Position, PALE, keep))
		wingShells[i] = add(dmesh(name, r0.Position, SHADE, keep))
	end
	type Past = { t: number, p: Vector3 }
	local hist: { Past } = {}
	local nextPuff, nextShed, nextHeart = 0, 0.1, 0
	drive(c, rideT, pieces, function(e)
		local r = ArtKit.root(c)
		if not r or r.Parent == nil then
			return false
		end
		local rp = r.Position
		local look = r.CFrame.LookVector
		table.insert(hist, { t = e, p = rp })
		while #hist > 40 do
			table.remove(hist, 1)
		end
		local function pastAt(dt: number): Vector3
			local want = e - dt
			for i = #hist, 1, -1 do
				local h = hist[i]
				if h.t <= want then
					local nx = hist[i + 1]
					if nx then
						return h.p:Lerp(nx.p, clamp01((want - h.t) / math.max(nx.t - h.t, 1e-3)))
					end
					return h.p
				end
			end
			return hist[1].p
		end
		local fade = if e > rideT - 0.3 then clamp01((e - (rideT - 0.3)) / 0.3) else 0
		local grow = easeOut(e / 0.25)
		local tan = unitOr(rp - pastAt(0.1), look)
		local u = square(tan)
		local v = tan:Cross(u)
		for i, b in braid do
			local a = b.a0 + e * 9
			-- (round 2: just behind the body the braid covered the flyer from the camera behind; it circles the body
			-- now, wide, a step behind along the path)
			local head = pastAt(0.03 * i)
				- look * 0.4
				+ (u * math.cos(a) + v * math.sin(a)) * 3 * grow
			-- (faint on this viewer's side of the body, so the flyer stays clear)
			local s = 1.6 * grow * (1 - 0.4 * fade) * (1 - 0.35 * nearSide(head, rp))
			if s > 0.05 then
				place(
					b.heart,
					wispFrame(head, -tan, e * 6 + b.a0, s),
					WISP_SIZE * s,
					0.14 + 0.86 * fade,
					CORE
				)
				place(
					b.shell,
					wispFrame(head, -tan, e * 6 + b.a0, s * 1.4),
					WISP_SIZE * s * 1.4,
					0.7 + 0.3 * fade,
					SHADE:Lerp(GHOST, 0.4)
				)
				eyesOn(b.eyeL, b.eyeR, head, s, 0.08 + 0.92 * fade, tan)
			end
		end
		for side = 1, 2 do
			local sh = ArtKit.hand(c, if side == 1 then "LeftUpperArm" else "RightUpperArm")
			local hd = ArtKit.hand(c, if side == 1 then "LeftHand" else "RightHand")
			local sideV = flatUnit(hd - sh, r.CFrame.RightVector * (if side == 1 then -1 else 1))
			for k = 1, 3 do
				local idx = (side - 1) * 3 + k
				local name = if k == 3 then "ak_flame_a" else "ak_flame_c"
				local q = sh:Lerp(hd, 0.3 + 0.33 * (k - 1))
				local back = (-look * 0.8 + UP * 0.45 + sideV * 0.3).Unit
				local h = (2.2 + 0.5 * k)
					* grow
					* (1 + 0.22 * math.noise(idx * 3.3, e * 8))
					* (1 - fade)
				local sz = tongueSize(name, math.max(0.05, h), 1.25)
				local rcf = ArtKit.along(q, back)
					* CFrame.Angles(0, e * 4 * (if side == 1 then 1 else -1), 0)
				place(
					wings[idx],
					tongueCF(name, rcf, sz),
					sz,
					0.25 + 0.75 * fade,
					PALE:Lerp(GHOST, 0.3 * k)
				)
				local sz2 = sz * Vector3.new(1.5, 1.12, 1.5)
				place(wingShells[idx], tongueCF(name, rcf, sz2), sz2, 0.64 + 0.36 * fade, SHADE)
			end
		end
		if not ArtKit.seen(c, rp) or fade > 0.9 then
			return
		end
		if e >= nextPuff then
			nextPuff = e + 0.03 / math.max(FX.quality(), 0.35)
			local feet = (ArtKit.hand(c, "LeftFoot") + ArtKit.hand(c, "RightFoot")) / 2
			local swirl = (u * math.cos(e * 11) + v * math.sin(e * 11)) * 4
			ghostPuff(
				feet + VolumeFX.dir() * 0.4,
				-look * rnd(6, 10) + swirl * 0.6 + VolumeFX.dir() * 1.5 - UP * rnd(7, 10),
				rnd(0.9, 1.2) * grow,
				rnd(1.3, 1.7),
				rnd(0.4, 0.55),
				true,
				-2
			)
		end
		if e >= nextHeart then
			nextHeart = e + 0.07 / math.max(FX.quality(), 0.35)
			heartPuff(rp - look * 1.2 - UP * 1.2, -look * 6 - UP * 4, 0.9, 0.3, 0.2, true)
		end
		if e >= nextShed then
			nextShed = e + 0.25 / math.max(FX.quality(), 0.35)
			local sideV = r.CFrame.RightVector * (if math.random() < 0.5 then 1 else -1)
			looseWisp(
				rp + sideV * 1.2,
				sideV * rnd(3, 6) - look * rnd(4, 8) + UP * rnd(-3, 1),
				rnd(1.4, 1.9),
				rnd(0.6, 0.8)
			)
			if math.random() < 0.5 then
				mote(rp - look * 1.5 + VolumeFX.dir() * 0.8)
			end
		end
		return
	end)
end

-- F: wisps spiral up round the legs out of a pool of cold light; on the take-off (0.30) ghost fire bursts over the
-- ground, a spiral of it rises under the body and the flight begins (`jetRide`); where it ends, the wisps scatter.
local function wispJet(c: Ctx)
	local spec = c.spec
	local liftAt = spec.hitAt
	local rideT = ArtKit.ride(spec)
	local r0 = ArtKit.root(c)
	if not r0 then
		return
	end
	local g0 = groundAt(c, r0.Position)
	ArtKit.charge(c, { color = GHOST, seconds = liftAt, strength = 0.5 })
	now(c, function()
		coldPool(c, g0, 1.5, 5, liftAt + 2.4, 0.9)
		local list: { WispSpec } = {}
		local nw = ArtKit.n(c, 6, g0.pos, 3)
		for i = 1, nw do
			local a = (i / nw) * math.pi * 2
			local from = g0.pos + Vector3.new(math.cos(a) * 3.6, 0.3, math.sin(a) * 3.6)
			local t0 = rnd(0, 0.08)
			table.insert(list, {
				path = spiralTo(from, function(): Vector3?
					local r = ArtKit.root(c)
					return if r then r.Position else nil
				end, t0, liftAt, 0.9),
				t0 = t0,
				t1 = liftAt,
				s = rnd(1.3, 1.7),
				spin = 7,
			})
		end
		flock(c, list, g0.pos)
		ghostFlames(
			c,
			circle(c, g0.pos, 1.4, 3),
			{ h = 2, life = liftAt + 0.1, lean = 0.6, turn = 2.4 }
		)
	end)
	cue(c, liftAt, function()
		flare(c, g0.pos + UP * 0.8, 5, 0.4)
		groundRing(c, g0, 1, 8, 0.55)
		local list: { WispSpec } = {}
		local nw = ArtKit.n(c, 8, g0.pos, 4)
		for i = 1, nw do
			local a = (i / nw) * math.pi * 2
			local d = Vector3.new(math.cos(a), 0.15, math.sin(a)).Unit
			table.insert(list, {
				path = flingPath(g0.pos + UP * 0.6, d, rnd(6, 9), 0.35, Vector3.new(0, 2.2, 0)),
				t1 = rnd(0.9, 1.2),
				s = rnd(1.8, 2.3),
				face = i % 3 == 0,
				spin = 5,
			})
		end
		flock(c, list, g0.pos)
		for i = 1, ArtKit.n(c, 14, g0.pos, 6) do
			local a = i * 0.9
			local tang = Vector3.new(-math.sin(a), 0, math.cos(a))
			ghostPuff(
				g0.pos + Vector3.new(math.cos(a), 0, math.sin(a)) * 1.2 + UP * (i * 0.25),
				UP * rnd(14, 22) + tang * rnd(6, 10),
				rnd(1.6, 2.4),
				rnd(0.6, 1),
				rnd(0.4, 0.55),
				i > 8,
				-4
			)
		end
		ghostFlames(
			c,
			circle(c, g0.pos, 1.5, 4),
			{ h = 2.8, life = 2.2, lean = 0.6, turn = 1.6, wisps = true }
		)
		ArtKit.punch(c, g0.pos, "skill", GHOST)
		jetRide(c, rideT)
	end)
	cue(c, liftAt + rideT, function()
		local r = ArtKit.root(c)
		if not r then
			return
		end
		flare(c, r.Position, 3.5, 0.32)
		for _ = 1, ArtKit.n(c, 6, r.Position, 3) do
			local d = VolumeFX.dir()
			looseWisp(r.Position + d, d * rnd(6, 10), rnd(1.6, 2.1), rnd(0.6, 0.85))
		end
	end)
end

-- ------------------------------------------------------------------ M1: Wisp Strikes (Fire_M1_1..4)

-- left hook, right cross, left uppercut, right kick (the fire chain's clips; contact at spec.hitAt)
local M1 = {
	{ part = "LeftHand", from = 1 / 30 },
	{ part = "RightHand", from = 1 / 30 },
	{ part = "LeftHand", from = 2 / 30 },
	{ part = "RightFoot", from = 3 / 30 },
}

-- A trail of wisps along a body part's swing: every frame or two a wisp laid at it with its tail streaming back along
-- the path it came, curling as it fades, and a puff of ghost fire drifting off sideways.
local function handTrail(c: Ctx, partName: string, from: number, to: number, w: number)
	cue(c, from, function()
		local last: Vector3? = nil
		every(c, math.max(0.05, to - from), 0.022, function()
			local p = ArtKit.hand(c, partName)
			local prev = last
			last = p
			if not prev or (p - prev).Magnitude < 0.12 or not ArtKit.seen(c, p) then
				return
			end
			local back = (prev - p).Unit
			local s = 1.8 * w
			local a = math.random() * math.pi * 2
			kmesh("ak_wisp", {
				cf = wispFrame(p, back, a, s),
				toCF = wispFrame(p + back * 0.6, back, a + 1.2, s * 0.5),
				size = WISP_SIZE * s,
				toSize = WISP_SIZE * s * 0.5,
				color = CORE,
				toColor = SHADE,
				t = 0.15,
				toT = 1,
				fadeAt = 0.25,
				life = 0.24,
				ease = "out",
			})
			kmesh("ak_wisp", {
				cf = wispFrame(p, back, a, s * 1.4),
				toCF = wispFrame(p + back * 0.6, back, a + 1.2, s * 0.7),
				size = WISP_SIZE * s * 1.4,
				toSize = WISP_SIZE * s * 0.7,
				color = GHOST,
				toColor = DUSK,
				t = 0.62,
				toT = 1,
				fadeAt = 0.2,
				life = 0.26,
				ease = "out",
			})
			ghostPuff(
				p,
				square(back) * rnd(-4, 4) + UP * rnd(-2, 1),
				0.9 * w,
				0.35,
				rnd(0.25, 0.35),
				true,
				-2
			)
			return
		end)
	end)
end

function Ghostfire.m1(c: Ctx)
	local spec = c.spec
	local idx = math.clamp(spec.index, 1, 4)
	local m = M1[idx]
	local hit = spec.hitAt
	local big = idx == 4
	now(c, function()
		knot(c, function(): Vector3
			return ArtKit.hand(c, m.part)
		end, hit + 0.1, if big then 1 else 0.8)
	end)
	handTrail(c, m.part, m.from, hit + 0.05, if big then 1.2 else 1)
	cue(c, hit, function()
		local r = ArtKit.root(c)
		if not r then
			return
		end
		local fwd, right = ArtKit.basis(c)
		local p = ArtKit.hand(c, m.part)
		if not ArtKit.seen(c, p) then
			return
		end
		local face = backFace(c, 0.6)
		local mid: Vector3
		-- (beside the head, where the camera behind sees it: the hook lands left, the cross right, the uppercut above)
		if idx == 1 then
			mid = p + fwd * 1.3 - right * 0.8 + UP * 0.25
			crescent(
				c,
				r.Position + UP * 1.3 + fwd * 2.2,
				face,
				-right * 0.6 + UP * 0.4,
				7.5,
				0.7,
				0.3
			)
		elseif idx == 2 then
			mid = p + fwd * 1.3 + right * 0.8 + UP * 0.25
			crescent(
				c,
				r.Position + UP * 1.3 + fwd * 2.2,
				face,
				right * 0.6 + UP * 0.4,
				7.5,
				-0.7,
				0.3
			)
		elseif idx == 3 then
			mid = p + fwd * 1.2 + UP * 1
			crescent(
				c,
				r.Position + UP * 2 + fwd * 1.8 - right * 1.1,
				face,
				UP - right * 0.3,
				7.5,
				0.7,
				0.32
			)
		else
			mid = p + fwd * 1.6 + UP * 0.6
			crescent(
				c,
				r.Position + fwd * 2 + UP * 0.6,
				(face + UP * 0.4).Unit,
				fwd + right * 0.3,
				11,
				0.9,
				0.36
			)
		end
		flare(c, mid, if big then 4.2 else 3, if big then 0.45 else 0.32)
		local flung = if idx == 1
			then -right
			elseif idx == 2 then right
			elseif idx == 3 then UP
			else fwd
		for _ = 1, ArtKit.n(c, if big then 6 else 4, mid, 2) do
			looseWisp(
				mid,
				flung * rnd(6, 10) + VolumeFX.dir() * 4 + fwd * 2,
				rnd(1.5, 2.1),
				rnd(0.45, 0.65)
			)
		end
		burst(c, mid, if big then 1.8 else 1.3, if big then 9 else 6, fwd, 11)
		if big then
			ghostRing(c, mid, fwd, 1, 7, 0.42)
			wispHalo(c, mid, face, 1, 4.5, 0.6, 6, 1.8, true)
			soulFlower(c, mid, face, 8, 4.2, 0.55)
			ArtKit.punch(c, mid, "skill", GHOST)
		else
			ghostRing(c, mid, face, 0.8, 3.6, 0.32)
			ArtKit.punch(c, mid, "light", GHOST)
		end
	end)
end

-- ------------------------------------------------------------------ the module's entry points

function Ghostfire.cast(c: Ctx)
	local id = c.spec.id
	local ok, err = tryCall(function()
		if id == "ghost_fist" then
			ghostFist(c)
		elseif id == "wisp_comet" then
			wispComet(c)
		elseif id == "wildfire" then
			wildfire(c)
		elseif id == "ghost_serpent" then
			ghostSerpent(c)
		elseif id == "wisp_jet" then
			wispJet(c)
		end
	end)
	if not ok then
		report(tostring(id), err)
	end
end

-- A context for drawing outside a cast (a flight, a hit): drawn as `model`'s owner's.
local function loose(model: Instance?, at: Vector3, mine: boolean): Ctx
	return {
		model = (model or workspace) :: any,
		spec = {} :: any,
		dir = Vector3.new(0, 0, -1),
		point = at,
		late = 0,
		mine = mine,
		pal = T.PALETTES.ghostfire,
	}
end

Ghostfire.flies = { wisp_comet = true }

-- Wisp Comet's shot on its carrier `p` (CombatFX moves it, its -Z along the flight): a white heart in a cyan-green ball
-- with a violet halo, five wisps braided round it (their tails streaming back, two with faces turned to the viewer), a
-- tail of ghost fire drifting off sideways and down that grows in after the throw, wisps peeling off as it wails along.
-- It bursts into a whirl of wisps where it lands (soulBurst).
function Ghostfire.flight(
	move: string,
	d: number,
	p: BasePart,
	_pal: T.Palette,
	mine: boolean,
	_others: boolean
): ((Vector3, boolean?, number?) -> (), () -> ())
	local c = loose(p, p.Position, mine)
	local alive = true
	local R = math.clamp(d * 0.34, 2.6, 3.6)
	local core = math.clamp(d * 0.36, 2.8, 4)
	local pieces: { Piece } = {}
	local function add(q: Piece?): Piece?
		if q then
			table.insert(pieces, q)
		end
		return q
	end
	local heart = add(dmesh("ball", p.Position, SPIRIT, 30))
	local body = add(dmesh("ball", p.Position, GHOST, 30))
	local halo = add(dmesh("ball", p.Position, SHADE, 30))
	type Braid = { heart: Piece?, shell: Piece?, eyeL: Piece?, eyeR: Piece?, a0: number }
	local braid: { Braid } = {}
	for i = 1, 5 do
		local b: Braid = {
			heart = add(dmesh("ak_wisp", p.Position, PALE, 30)),
			shell = add(dmesh("ak_wisp", p.Position, GHOST, 30)),
			eyeL = nil,
			eyeR = nil,
			a0 = (i / 5) * math.pi * 2,
		}
		if i % 2 == 1 and i < 5 then
			b.eyeL = add(dmesh("ball", p.Position, HOLLOW, 30))
			b.eyeR = add(dmesh("ball", p.Position, HOLLOW, 30))
		end
		table.insert(braid, b)
	end
	local released = false
	local function release()
		if released then
			return
		end
		released = true
		for _, q in pieces do
			FX.release(q.h)
		end
	end
	local nextPuff, nextHeart, nextShed = 0, 0, 0.06
	local ticker = ArtKit.tickAs(c, 30, function(e)
		if not alive or released then
			return
		end
		if p.Parent == nil then
			release()
			return
		end
		local ok, err = tryCall(function()
			local cf = p.CFrame
			local look = cf.LookVector
			local pos = cf.Position
			local grow = 0.35 + 0.65 * math.min(1, e / 0.08)
			local pulse = 1 + 0.12 * math.sin(e * 30)
			place(heart, CFrame.new(pos), Vector3.one * core * 0.5 * grow * pulse, 0.08)
			place(body, CFrame.new(pos), Vector3.one * core * grow, 0.55)
			place(halo, CFrame.new(pos - look * 0.6), Vector3.one * core * 1.7 * grow, 0.8)
			local u, v = cf.RightVector, cf.UpVector
			for i, b in braid do
				local a = b.a0 + e * 13
				local rr = R * grow * (1 + 0.12 * math.sin(e * 9 + i))
				local hp = pos
					+ (u * math.cos(a) + v * math.sin(a)) * rr
					- look * (0.6 + 0.4 * (i % 2))
				local s = 3 * grow
				place(b.heart, wispFrame(hp, -look, a, s), WISP_SIZE * s, 0.1, CORE)
				place(
					b.shell,
					wispFrame(hp, -look, a, s * 1.4),
					WISP_SIZE * s * 1.4,
					0.7,
					SHADE:Lerp(GHOST, 0.4)
				)
				eyesOn(b.eyeL, b.eyeR, hp, s, 0.08, -look)
				-- (round 1: the comet shrank to a speck from behind; the wisps' wakes wind into spiral strands that do read)
				if i % 2 == 1 and e > 0.06 then
					ghostPuff(
						hp - look * 0.8,
						-look * 2 + (hp - pos) * 0.6,
						1.3,
						0.35,
						0.32,
						true,
						-1
					)
				end
			end
			if FX.detail(pos, mine) <= 0 then
				return
			end
			local q = math.max(FX.quality(), 0.35)
			local grown = clamp01((e - 0.05) / 0.12)
			if e >= nextPuff and grown > 0 then
				nextPuff = e + 0.016 / q
				local side = u * rnd(-1, 1) + v * rnd(-1, 0.5)
				ghostPuff(
					pos - look * 1.2 + VolumeFX.dir() * 0.6,
					-look * rnd(5, 12) + side * rnd(4, 9),
					rnd(1.8, 2.8) * grown,
					rnd(0.4, 0.7),
					rnd(0.38, 0.55),
					true,
					-3
				)
			end
			if e >= nextHeart then
				nextHeart = e + 0.03 / q
				heartPuff(pos - look * 0.6, -look * 4, core * 0.55, 0.25, 0.18, true)
			end
			if e >= nextShed and grown > 0 then
				nextShed = e + 0.075 / q
				local b = braid[math.random(1, #braid)]
				local a = b.a0 + e * 13
				local out = u * math.cos(a) + v * math.sin(a)
				looseWisp(
					pos + out * R,
					out * rnd(5, 9) - look * rnd(3, 7) + UP * rnd(-3, 1),
					rnd(1.4, 1.9),
					rnd(0.5, 0.7)
				)
			end
		end)
		if not ok then
			report("flight", err)
			release()
		end
	end)
	local function stop()
		alive = false
		ticker.stop()
		release()
	end
	return function(at: Vector3, _onFighter: boolean?, _hold: number?)
		stop()
		if FX.detail(at, mine) <= 0 then
			return
		end
		local prev = FX.others
		FX.others = not mine
		local ok, err = tryCall(function()
			soulBurst(c, at, d)
		end)
		FX.others = prev
		if not ok then
			report(move .. " impact", err)
		end
	end,
		stop
end

-- Ghostfire has no server effects of its own (no blink, phase, heal or shield): the generic ones draw.
function Ghostfire.effect(_id: string, _at: Vector3, _target: Instance?): boolean
	return false
end

-- A hit a Ghostfire move landed on `victim`: ghost fire catches on the body, sized by the tier. Its flames lick off
-- sideways (never up), wisps are knocked loose and spiral away; heavier hits set ghosts circling the body and ghost
-- flame riding it; Wildfire's hits leap on to the foes standing near (the server spreads the burn).
function Ghostfire.hit(victim: Model, spec: Spec?, at: Vector3, mine: boolean, tier: string)
	if FX.detail(at, mine) <= 0 then
		return
	end
	local c = loose(victim, at, mine)
	local prev = FX.others
	FX.others = not mine
	local ok, err = tryCall(function()
		local heavy = tier == "heavy" or tier == "finisher" or tier == "ultimate"
		local size = if tier == "ultimate"
			then 8.5
			elseif tier == "finisher" then 6.5
			elseif heavy then 5.2
			else 3.4
		flare(c, at, size, if heavy then 0.45 else 0.32)
		local face = toCam(at, UP)
		local side = unitOr(face:Cross(UP), Vector3.xAxis)
		for i = 1, ArtKit.n(c, if heavy then 6 else 4, at, 2) do
			local d = (side * (if i % 2 == 0 then 1 else -1) + VolumeFX.dir() * 0.6 + UP * 0.2).Unit
			looseWisp(at + d * 0.6, d * rnd(5, 9), rnd(2.2, 2.8), rnd(0.6, 0.85))
		end
		for k = 1, ArtKit.n(c, if heavy then 7 else 4, at, 2) do
			local d = side * (if k % 2 == 0 then 1 else -1)
			ghostPuff(
				at + VolumeFX.dir() * 0.5,
				d * rnd(6, 11) + VolumeFX.dir() * 2,
				rnd(1.2, 1.8),
				rnd(0.5, 0.9),
				rnd(0.4, 0.6),
				k > 4,
				-3
			)
		end
		if heavy then
			ghostRing(c, at, UP, 1.5, 7, 0.45)
			local root = FX.rootOf(victim)
			if root then
				local life = if tier == "ultimate" then 2 else 1.2
				spiritRing(c, root, if tier == "ultimate" then 4 else 3, life)
				for k = 1, 3 do
					local name = FLAMES[k]
					local off = CFrame.new(rnd(-0.6, 0.6), rnd(-1.2, 0.8), rnd(-0.4, 0.4))
						* CFrame.Angles(0, rnd(0, 6.28), 0)
						* CFrame.Angles(0, 0, rnd(0.6, 1.1))
					kmesh(name, {
						cf = off,
						toCF = off * CFrame.new(0, 0.4, 0),
						size = tongueSize(name, 0.9, 1.2),
						toSize = tongueSize(name, 2.3, 1.2),
						color = CORE,
						toColor = SHADE,
						t = 0.15,
						toT = 1,
						fadeAt = 0.5,
						life = life * rnd(0.8, 1.1),
						ease = "out",
						follow = root,
						spin = rnd(2, 4),
					})
				end
			end
		end
		if tier == "finisher" or tier == "ultimate" then
			for _ = 1, ArtKit.n(c, if tier == "ultimate" then 8 else 5, at, 3) do
				local d = (VolumeFX.dir() + UP * 0.3).Unit
				looseWisp(at + d, d * rnd(7, 12), rnd(2, 2.6), rnd(0.8, 1.1))
			end
			local g = groundAt(c, at)
			if g.hit and (at - g.pos).Magnitude < 8 then
				coldPool(c, g, 1.5, if tier == "ultimate" then 6 else 4, 2.2, 0.8)
				if tier == "ultimate" then
					groundRing(c, g, 2, 11, 0.55)
				end
			end
			if tier == "ultimate" then
				ascension(c, at - UP * 2, 10, 1.2, 5, 1.8)
			end
		end
		-- Wildfire: the fire leaps on from the one it caught to the foes standing near
		if mine and spec and spec.id == "wildfire" then
			local raw: any = spec.raw
			local reach = if type(raw) == "table" and type(raw.spreadRadius) == "number"
				then raw.spreadRadius
				else 10
			local skip: { Instance } = { victim }
			local me = Players.LocalPlayer.Character
			if me then
				table.insert(skip, me)
			end
			local n = 0
			for _, f in foesNear(at, reach, skip) do
				if n >= 3 then
					break
				end
				n += 1
				local to = f.Position
				leap(c, at, to, rnd(3.5, 5), 0.16, function()
					flare(c, to, 3, 0.3)
					burst(c, to, 1.4, 6)
				end)
			end
		end
		if mine and heavy then
			FX.shake(if tier == "ultimate" then 0.8 elseif tier == "finisher" then 0.55 else 0.35)
		end
	end)
	FX.others = prev
	if not ok then
		report("hit", err)
	end
end

return Ghostfire
