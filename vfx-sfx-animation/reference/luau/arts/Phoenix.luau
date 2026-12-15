--!strict
-- Phoenix (fire, Pact, legendary): the Sunfire Art, the Arts overhaul's Phoenix module (2026-11-08;
-- docs/ARTS_OVERHAUL.md; the look and every beat are in docs/arts/phoenix.md). A phoenix is a sun that dies and is
-- reborn, and every move moves the same way:
--   unfurl  fire fans open from one point the way a wing or a tail opens: feathers splay in arcs, a sun disc swells,
--           talons slide out of the fingers;
--   blaze   one white-hot frame, then solar gold in a crimson glow, the fighter dark against it;
--   rise    nothing Phoenix makes falls: feathers, embers and ash drift up and burn out.
-- The signature beat is the Sun Crest: a gold disc ringed by feather rays swelling through the charge, the move tearing
-- out of it on the release. The fire is real 3D (VolumeFX puffs and Neon kit meshes in half-see-through shells); only
-- the ash is a soft sheet. Everything runs on effect time through ArtKit (hitstop and the review's slow motion hold
-- it). The V is the Pact form: PactForms draws the transformation and the creature.

local ArtKit = require(script.Parent.Parent.ArtKit)
local FX = require(script.Parent.Parent.FX)
local T = require(script.Parent.Parent.FXTemplates)
local VolumeFX = require(script.Parent.Parent.VolumeFX)

type Ctx = ArtKit.Ctx
type Spec = ArtKit.Spec

local Phoenix = {}

-- ------------------------------------------------------------------ the look

local SUN = Color3.fromHex("#FFF4D6") -- the flare frame and the smallest hearts only
local GOLD = Color3.fromHex("#FFC83A") -- spines, thin rings, ray tips, talons
local AMBER = Color3.fromHex("#FF9A1F") -- the heart of every big feather, wing and flame
local ORANGE = Color3.fromHex("#FF6A14") -- the body of the fire
local CRIMSON = Color3.fromHex("#D8152C") -- glow shells, vanes, scars
local SCARLET = Color3.fromHex("#A30F26") -- the dark rim round the bright (the reference shots' outlines)
local BLOOD = Color3.fromHex("#5C0A16") -- dark cores and cooled scars
local ASH = Color3.fromHex("#C2B2A8") -- the ash that rises at the end (light: the smoke sheet is dark-banded)
local SCORCH = Color3.fromRGB(34, 18, 16)
local UP = Vector3.yAxis

-- (the quick check: puffs born near-opaque drew as flat yellow discs; half see-through they layer into a glow)
local FIRE = { GOLD, AMBER, ORANGE, CRIMSON, BLOOD }
local FIRE_A = { 0.32, 0.4, 0.52, 0.72, 1 }
local GLOW = { AMBER, ORANGE, CRIMSON }
local GLOW_A = { 0.62, 0.74, 1 }
local EMBER = { GOLD, AMBER, CRIMSON }
local EMBER_A = { 0, 0.15, 1 }

-- ------------------------------------------------------------------ kit pieces

-- This module draws each piece in its own frame: feathers tip +Y, face +Z; wings span +X, leading edge +Y, upper side
-- +Z; flames, spirals and funnels up +Y; blades tip to tip along X, bulging +Y, face +Z; rings round +Y. FIX turns that
-- frame into the uploaded mesh's own (art/vfx/build_artkit.py PIECES: the blade, slash and wing lie flat in XZ, bulging
-- or leading toward -Z, their face +Y; the rest already match). An Art kit piece that hasn't arrived yet is drawn with a
-- main-kit stand-in (wings and blades are built from other pieces instead, below).
local FLAT_UP = CFrame.fromMatrix(Vector3.zero, Vector3.xAxis, Vector3.zAxis, -Vector3.yAxis)
local FIX: { [string]: CFrame } = { ak_blade = FLAT_UP, ak_slash = FLAT_UP, ak_wing = FLAT_UP }
local STAND_IN: { [string]: string } = {
	ak_feather = "shard",
	ak_flame_a = "flame",
	ak_flame_b = "flame",
	ak_flame_c = "flame",
	ak_horn = "streak",
	ak_spike = "streak",
	ak_helix = "spiral",
	ak_funnel = "fx_shell",
	ak_torus = "ring",
	ak_torus_fat = "ring",
	ak_dome = "dome",
}
-- Art kit pieces whose frame is known (an unknown blade or wing is built from segments and feathers instead)
local CHECKED: { [string]: boolean } = { ak_blade = true, ak_slash = true, ak_wing = true }

local function piece(name: string): (string?, CFrame)
	if string.sub(name, 1, 3) ~= "ak_" or ArtKit.has(name) then
		return name, FIX[name] or CFrame.identity
	end
	local s = STAND_IN[name]
	if s then
		return s, FIX[s] or CFrame.identity
	end
	return nil, CFrame.identity
end

local function has(name: string): boolean
	return ArtKit.has(name) and CHECKED[name] == true
end

local function absdot(v: Vector3, s: Vector3): number
	return math.abs(v.X) * s.X + math.abs(v.Y) * s.Y + math.abs(v.Z) * s.Z
end

-- A size in this module's frame for a piece, as the mesh's own size.
local function fit(fix: CFrame, s: Vector3): Vector3
	return Vector3.new(absdot(fix.XVector, s), absdot(fix.YVector, s), absdot(fix.ZVector, s))
end

local function turned(name: string, o: FX.MeshOpts): (string?, FX.MeshOpts, CFrame)
	local real, fix = piece(name)
	if real and fix ~= CFrame.identity then
		o.cf = o.cf * fix
		if o.toCF then
			o.toCF = (o.toCF :: CFrame) * fix
		end
		o.size = fit(fix, o.size)
		if o.toSize then
			o.toSize = fit(fix, o.toSize :: Vector3)
		end
	end
	return real, o, fix
end

-- A kit piece animated by FX in this module's frame for it.
local function kmesh(name: string, o: FX.MeshOpts): FX.Handle?
	local real, opts = turned(name, o)
	if not real then
		return nil
	end
	return FX.mesh(real, opts)
end

-- A piece this module moves itself every frame (see drive): it outlives its driver, which hands it back.
type Piece = { h: FX.Handle, fix: CFrame }

local function dmesh(name: string, o: FX.MeshOpts): Piece?
	-- hidden until its driver places it (the driver runs on the next frame)
	o.t = 1
	o.toT = 1
	local real, opts, fix = turned(name, o)
	if not real then
		return nil
	end
	return { h = FX.mesh(real, opts), fix = fix }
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
	part.CFrame = cf * p.fix
	part.Size = fit(p.fix, size)
	part.Transparency = seenT(math.clamp(t, 0, 1))
	if color then
		part.Color = color
	end
end

-- fn(e) every frame for `life` seconds, drawn as the caster's; then the pieces go back to the pool. fn returns false to
-- end early (the body it rides is gone). A runtime error ends the driver instead of every effect's frame.
local function drive(c: Ctx, life: number, pieces: { Piece }, fn: (e: number) -> boolean?)
	local done = false
	local function finish()
		if done then
			return
		end
		done = true
		for _, p in pieces do
			FX.release(p.h)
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
			warn("[Phoenix] " .. tostring(res))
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
			warn("[Phoenix] " .. tostring(res))
			done = true
		elseif res == false then
			done = true
		end
	end)
end

-- pcall for closures that return nothing (typed so the error slot is there)
local tryCall: (fn: () -> ()) -> (boolean, any) = pcall :: any

local function cue(c: Ctx, t: number, fn: () -> ())
	ArtKit.cue(c, t, function()
		local ok, err = tryCall(fn)
		if not ok then
			warn("[Phoenix] " .. tostring(err))
		end
	end)
end

-- ------------------------------------------------------------------ small maths

local function rnd(a: number, b: number): number
	return a + (b - a) * math.random()
end

local function tumble(k: number): CFrame
	return CFrame.Angles(rnd(-k, k), rnd(-k, k), rnd(-k, k))
end

-- A unit vector square to d (level when it can be).
local function square(d: Vector3): Vector3
	local a = d:Cross(UP)
	if a.Magnitude < 1e-3 then
		a = d:Cross(Vector3.xAxis)
	end
	return a.Unit
end

local function rot(cf: CFrame): CFrame
	return cf - cf.Position
end

local function easeBack(k: number): number
	local c1 = 1.7
	local a = math.clamp(k, 0, 1)
	return 1 + (c1 + 1) * (a - 1) ^ 3 + c1 * (a - 1) ^ 2
end

local function easeOut(k: number): number
	local a = math.clamp(k, 0, 1)
	return 1 - (1 - a) * (1 - a)
end

-- Toward the camera behind the caster, tilted up by `tilt` (what "facing the camera" means for a caster's piece).
local function backFace(c: Ctx, tilt: number?): Vector3
	local fwd = ArtKit.basis(c)
	return (-fwd + UP * (tilt or 0.45)).Unit
end

-- Toward this viewer's own camera (hit marks and bursts read for whoever is looking).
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

-- How far `at` sits on this viewer's side of `center` (0 behind or beside, 1 straight between): pieces ringing the
-- caster are drawn fainter there, so the fighter stays a dark silhouette and the far side blazes behind them.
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
	return math.clamp((a.Unit:Dot(b.Unit) - 0.25) / 0.75, 0, 1)
end

-- Is the caster in a Pact form? Then the rider is hidden inside a 29-stud bird (PactForms): no wings, tail, talons or
-- fan on the rider, effects come off the creature (ArtKit.hand points at its wings, talons and beak), and the big pieces
-- sit further out and grow by `formScale`.
local function formed(c: Ctx): boolean
	local f = c.model:GetAttribute("EB_Form")
	return type(f) == "string" and f ~= ""
end

local function formScale(c: Ctx): number
	return if formed(c) then 1.7 else 1
end

-- A ground point under `p` (falls back to 3 below it).
local function groundAt(c: Ctx, p: Vector3): FX.Ground
	return ArtKit.ground(c, p + UP * 2)
end

-- ------------------------------------------------------------------ fire

-- A tongue of fire: a half-see-through Neon puff, gold cooling through orange and crimson, rising.
local function puff(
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
		rise = rise or 9,
		drag = 3,
		flicker = 0.25,
		minor = minor,
	})
end

-- The glow round fire: bigger, fainter, crimson to rose.
local function glowPuff(at: Vector3, vel: Vector3, size: number, toSize: number, life: number)
	VolumeFX.puff({
		at = at,
		vel = vel,
		size = size,
		toSize = toSize,
		life = life,
		colors = GLOW,
		alpha = GLOW_A,
		rise = 5,
		drag = 2.5,
		minor = true,
	})
end

-- A spark climbing as it cools.
local function ember(at: Vector3, vel: Vector3?, size: number?)
	VolumeFX.puff({
		at = at,
		vel = vel or Vector3.new(rnd(-2.5, 2.5), rnd(6, 13), rnd(-2.5, 2.5)),
		size = size or rnd(0.22, 0.4),
		toSize = 0.05,
		life = rnd(0.6, 1.2),
		colors = EMBER,
		alpha = EMBER_A,
		rise = 5,
		drag = 1.2,
		flicker = 0.35,
		minor = true,
	})
end

-- A burst of fire at `at` (biased along `dir`), its glow and sparks.
local function burst(c: Ctx, at: Vector3, size: number, n: number, dir: Vector3?, speed: number?)
	if not ArtKit.seen(c, at) then
		return
	end
	local sp = speed or 14
	local count = ArtKit.n(c, n, at, 3)
	for _ = 1, count do
		local d = VolumeFX.dir(0.25)
		if dir and dir.Magnitude > 1e-3 then
			d = (d + dir.Unit * 1.3).Unit
		end
		local s = size * rnd(0.45, 1)
		puff(
			at + d * size * 0.25,
			d * sp * rnd(0.45, 1.1),
			s * 0.6,
			s * 1.25,
			rnd(0.45, 0.8),
			nil,
			10
		)
	end
	for _ = 1, math.max(1, math.floor(count / 3)) do
		glowPuff(
			at + VolumeFX.dir() * size * 0.3,
			VolumeFX.dir(0.4) * sp * 0.3,
			size * 0.9,
			size * 1.9,
			rnd(0.55, 0.8)
		)
	end
	for _ = 1, ArtKit.n(c, math.floor(n * 0.45), at, 2) do
		local d = VolumeFX.dir(0.5)
		ember(at + d * size * 0.3, d * rnd(10, 22) + UP * 4)
	end
end

-- The white-hot heart of an impact cooling to gold, its orange and crimson glow, a rose rim, a light on the ground.
local function flare(c: Ctx, at: Vector3, size: number, life: number?)
	if not ArtKit.seen(c, at) then
		return
	end
	local l = life or 0.42
	local cf = CFrame.new(at)
	FX.mesh("ball", {
		cf = cf,
		size = Vector3.one * size * 0.18,
		toSize = Vector3.one * size * 0.55,
		color = SUN,
		toColor = GOLD,
		t = 0,
		toT = 1,
		fadeAt = 0.35,
		life = 0.12,
		ease = "expo",
	})
	FX.mesh("ball", {
		cf = cf,
		size = Vector3.one * size * 0.3,
		toSize = Vector3.one * size * 0.8,
		color = GOLD,
		toColor = ORANGE,
		t = 0.38,
		toT = 1,
		life = l * 0.7,
		ease = "expo",
	})
	FX.mesh("ball", {
		cf = cf,
		size = Vector3.one * size * 0.5,
		toSize = Vector3.one * size * 1.35,
		color = AMBER,
		toColor = CRIMSON,
		t = 0.66,
		toT = 1,
		life = l,
		ease = "out",
	})
	FX.mesh("ball", {
		cf = cf,
		size = Vector3.one * size * 0.8,
		toSize = Vector3.one * size * 1.9,
		color = CRIMSON,
		toColor = BLOOD,
		t = 0.84,
		toT = 1,
		life = l * 1.3,
		ease = "out",
	})
	ArtKit.light(at, ORANGE, size * 3, 4, l * 2.2)
end

-- ------------------------------------------------------------------ feathers

type FeatherOpts = {
	cf: CFrame, -- tip +Y, face +Z
	toCF: CFrame?,
	len: number,
	w: number,
	life: number,
	grow: number?, -- born at this share of its size
	shrink: number?, -- ends at this share
	delay: number?,
	ease: FX.Ease?,
	hot: boolean?, -- a fresh feather starts white-gold
	sheath: boolean?, -- the crimson glow round it (hero feathers)
	t: number?,
	fadeAt: number?,
	follow: BasePart?,
}

-- A burning feather: a gold heart cooling through orange to crimson, and on hero feathers a crimson shell behind it.
local function feather(o: FeatherOpts)
	local s0, s1 = o.grow or 1, o.shrink or 1
	local size = Vector3.new(o.w, o.len, o.w * 0.16)
	kmesh("ak_feather", {
		cf = o.cf,
		toCF = o.toCF,
		size = size * s0,
		toSize = size * s1,
		color = if o.hot then GOLD:Lerp(SUN, 0.35) else AMBER,
		toColor = CRIMSON,
		t = o.t or 0.04,
		toT = 1,
		fadeAt = o.fadeAt or 0.5,
		life = o.life,
		delay = o.delay,
		ease = o.ease or "out",
		follow = o.follow,
	})
	if o.sheath then
		local back = CFrame.new(0, 0, -0.12)
		local sz = Vector3.new(o.w * 1.55, o.len * 1.16, o.w * 0.12)
		kmesh("ak_feather", {
			cf = o.cf * back,
			toCF = if o.toCF then (o.toCF :: CFrame) * back else nil,
			size = sz * s0,
			toSize = sz * s1,
			color = CRIMSON,
			toColor = BLOOD,
			t = 0.45,
			toT = 1,
			fadeAt = 0.35,
			life = o.life,
			delay = o.delay,
			ease = o.ease or "out",
			follow = o.follow,
		})
	end
end

-- A burning feather thrown off `at` along `dir`: it slows, turns over and climbs `dist` out as it burns away.
local function fling(
	at: Vector3,
	dir: Vector3,
	dist: number,
	len: number,
	life: number,
	face: Vector3?,
	sheath: boolean?
)
	local d = if dir.Magnitude > 1e-3 then dir.Unit else UP
	local f = face or square(d)
	local start = ArtKit.blade(at + d * len * 0.5, d, f)
	local finish = CFrame.new(at + d * (dist + len * 0.5) + UP * (dist * 0.3 + rnd(1, 2.5)))
		* rot(start)
		* tumble(1.1)
	feather({
		cf = start,
		toCF = finish,
		len = len,
		w = len * 0.3,
		life = life,
		grow = 0.5,
		shrink = 0.2,
		ease = "out",
		hot = true,
		fadeAt = 0.45,
		sheath = sheath,
	})
end

-- A sunburst of feathers bursting out of `at` in the plane facing `face`, each flying from r0 to r1, then turning and
-- climbing as it burns out.
local function featherBurst(
	c: Ctx,
	at: Vector3,
	face: Vector3,
	n: number,
	r0: number,
	r1: number,
	len: number,
	life: number
)
	if not ArtKit.seen(c, at) then
		return
	end
	local f = face.Unit
	local a = square(f)
	local b = a:Cross(f).Unit
	if b.Y < 0 then
		b = -b
	end
	local count = ArtKit.n(c, n, at, math.min(4, n))
	local off = math.random() * math.pi * 2
	for i = 1, count do
		local ang = off + (i / count) * math.pi * 2
		local d = a * math.cos(ang) + b * math.sin(ang)
		local start = ArtKit.blade(at + d * (r0 + len * 0.5), d, f)
		local finish = CFrame.new(at + d * (r1 + len * 0.5) + UP * rnd(1, 2.8))
			* rot(start)
			* tumble(0.9)
		feather({
			cf = start,
			toCF = finish,
			len = len,
			w = len * 0.3,
			life = life * rnd(0.85, 1.15),
			grow = 0.4,
			shrink = 0.2,
			ease = "out",
			hot = true,
			fadeAt = 0.45,
			sheath = len >= 2.5 and i % 2 == 0,
		})
	end
end

-- ------------------------------------------------------------------ talons and claws

type ClawOpts = {
	mid: Vector3, -- the claw's middle
	along: Vector3, -- tip to tip, the way it was raked
	bulge: Vector3, -- its convex side
	face: Vector3?, -- toward the viewer (its glow shell sits behind it)
	len: number,
	thick: number,
	life: number,
	delay: number?,
	segs: number?,
}

-- One burning claw mark: a curved blade, thick in the middle and sharp at both tips, a gold heart in a crimson glow,
-- drawn from tip to tip in a flick (a white-hot core for its first frames), then cooling and fading from the tail.
local function claw(c: Ctx, o: ClawOpts)
	if not ArtKit.seen(c, o.mid) then
		return
	end
	local along = o.along.Unit
	local bulge = o.bulge - along * along:Dot(o.bulge)
	bulge = if bulge.Magnitude > 1e-3 then bulge.Unit else square(along)
	local delay = o.delay or 0
	if has("ak_blade") then
		-- the Art kit's 3D crescent, swept through the last part of its rake as it lands
		local face = along:Cross(bulge)
		local cf = CFrame.fromMatrix(o.mid, along, bulge, face)
		local from = cf * CFrame.Angles(0, 0, 0.45) * CFrame.new(-o.len * 0.12, 0, 0)
		local behind = -(o.face or face).Unit * 0.15
		-- two fading echoes along the end of the swing, so the rake reads as a slash and not a sticker
		for k, a in (if o.len > 6 then { 0.24 } else {}) :: { number } do
			kmesh("ak_blade", {
				cf = cf * CFrame.Angles(0, 0, a) * CFrame.new(-o.len * a * 0.5, 0, 0) + behind * 2,
				size = Vector3.new(o.len, o.len * 0.24, o.thick) * (1 - a * 0.6),
				color = ORANGE,
				toColor = CRIMSON,
				t = 0.35 + k * 0.15,
				toT = 1,
				life = 0.16,
				delay = delay + 0.02,
			})
		end
		local size = Vector3.new(o.len, o.len * 0.24, o.thick)
		kmesh("ak_blade", {
			cf = from,
			toCF = cf,
			size = size * 0.7,
			toSize = size,
			color = GOLD,
			toColor = CRIMSON,
			t = 0,
			toT = 1,
			fadeAt = 0.4,
			life = o.life,
			delay = delay,
			ease = "expo",
		})
		kmesh("ak_blade", {
			cf = from + behind,
			toCF = cf + behind,
			size = size * Vector3.new(0.75, 0.9, 1.6),
			toSize = size * Vector3.new(1.1, 1.35, 1.6),
			color = CRIMSON,
			toColor = BLOOD,
			t = 0.5,
			toT = 1,
			fadeAt = 0.3,
			life = o.life * 0.9,
			delay = delay,
			ease = "expo",
		})
		if o.len > 6 then
			-- the white-hot edge for its first frames, just in front of the gold
			kmesh("ak_blade", {
				cf = from - behind,
				toCF = cf - behind,
				size = size * Vector3.new(0.66, 0.6, 0.5),
				toSize = size * Vector3.new(0.92, 0.75, 0.5),
				color = SUN,
				toColor = GOLD,
				t = 0,
				toT = 1,
				fadeAt = 0.3,
				life = 0.13,
				delay = delay,
				ease = "expo",
			})
		end
		return
	end
	local n = o.segs or 6
	local h = o.len * 0.2
	local function on(s: number): Vector3
		local u = 2 * s - 1
		return o.mid + along * (u * o.len * 0.5) + bulge * h * (0.5 - u * u)
	end
	local step = 0.012
	for i = 1, n do
		local s0, s1 = (i - 1) / n, i / n
		local p, q = on(s0), on(s1)
		local w = math.max(0.14, o.thick * math.sin(math.pi * (s0 + s1) / 2) ^ 0.7)
		local d = q - p
		local cf = ArtKit.alongX((p + q) / 2, d)
		local len = d.Magnitude + w * 0.55
		local dl = delay + (i - 1) * step
		FX.mesh("cylinder", {
			cf = cf,
			size = Vector3.new(len, w, w),
			color = GOLD,
			toColor = CRIMSON,
			t = 0,
			toT = 1,
			fadeAt = 0.35,
			life = o.life - (i - 1) * step,
			delay = dl,
		})
		if i > 1 and i < n then
			FX.mesh("cylinder", {
				cf = cf,
				size = Vector3.new(len, w * 0.45, w * 0.45),
				color = SUN,
				t = 0,
				toT = 1,
				fadeAt = 0.3,
				life = 0.09,
				delay = dl,
			})
			FX.mesh("cylinder", {
				cf = cf,
				size = Vector3.new(len * 1.05, w * 2.4, w * 2.4),
				color = CRIMSON,
				toColor = BLOOD,
				t = 0.58,
				toT = 1,
				fadeAt = 0.3,
				life = o.life * 0.9,
				delay = dl,
			})
		end
	end
end

-- Three claw marks raked side by side through `mid` along `along`, their faces turned toward `face`.
local function rake(
	c: Ctx,
	mid: Vector3,
	along: Vector3,
	face: Vector3,
	len: number,
	thick: number,
	gap: number,
	life: number,
	segs: number?
)
	if not ArtKit.seen(c, mid) then
		return
	end
	local al = along.Unit
	local f = face - al * al:Dot(face)
	f = if f.Magnitude > 1e-3 then f.Unit else square(al)
	local side = f:Cross(al).Unit
	if side.Y < 0 then
		side = -side
	end
	for k = -1, 1 do
		claw(c, {
			mid = mid + side * (k * gap) + al * (k * gap * 0.3),
			along = al,
			bulge = side,
			face = f,
			len = len * (1 - 0.1 * math.abs(k)),
			thick = thick,
			life = life,
			delay = (k + 1) * 0.012,
			segs = segs,
		})
	end
	-- sparks shed off the claws as they cool, climbing
	if len > 6 then
		FX.after(life * 0.35, function()
			for _ = 1, ArtKit.n(c, 5, mid, 2) do
				local at = mid + al * (rnd(-0.5, 0.5) * len) + side * (rnd(-1, 1) * gap)
				ember(
					at,
					Vector3.new(rnd(-2, 2), rnd(5, 11), rnd(-2, 2)) + al * rnd(-3, 3),
					rnd(0.25, 0.45)
				)
			end
		end)
	end
end

-- A swoosh: the Art kit's wide crescent band swept through a strike along `along`, its face turned toward `face` (the
-- camera behind) and bulging toward `bulge`, a gold band in an orange glow cooling to crimson as it fades.
local function swoosh(
	c: Ctx,
	mid: Vector3,
	along: Vector3,
	bulge: Vector3,
	face: Vector3,
	len: number,
	life: number
)
	if not ArtKit.seen(c, mid) then
		return
	end
	local al = along.Unit
	local f = face - al * al:Dot(face)
	f = if f.Magnitude > 1e-3 then f.Unit else square(al)
	local b = bulge - al * al:Dot(bulge) - f * f:Dot(bulge)
	b = if b.Magnitude > 1e-3 then b.Unit else f:Cross(al).Unit
	local cf = CFrame.fromMatrix(mid, al, b, al:Cross(b))
	local size = Vector3.new(len, len * 0.5, 0.06)
	if has("ak_slash") then
		kmesh("ak_slash", {
			cf = cf * CFrame.Angles(0, 0, 0.7) * CFrame.new(-len * 0.15, 0, 0),
			toCF = cf,
			size = size * 0.6,
			toSize = size * 1.05,
			color = GOLD,
			toColor = CRIMSON,
			t = 0.08,
			toT = 1,
			fadeAt = 0.3,
			life = life,
			ease = "expo",
		})
		kmesh("ak_slash", {
			cf = cf * CFrame.Angles(0, 0, 0.75) * CFrame.new(-len * 0.15, 0, 0) - f * 0.12,
			toCF = cf - f * 0.12,
			size = size * Vector3.new(0.66, 0.8, 1),
			toSize = size * Vector3.new(1.18, 1.45, 1),
			color = ORANGE,
			toColor = BLOOD,
			t = 0.5,
			toT = 1,
			fadeAt = 0.25,
			life = life * 1.2,
			ease = "expo",
		})
	else
		claw(c, {
			mid = mid,
			along = al,
			bulge = b,
			face = f,
			len = len,
			thick = 0.5,
			life = life,
			segs = 5,
		})
	end
end

-- Three gold talons sliding out of a hand (or a foot) and riding it for `life`, the hand glowing round them.
local function talons(c: Ctx, partName: string, life: number, len: number)
	local part = ArtKit.part(c, partName)
	if formed(c) or not part or not ArtKit.seen(c, part.Position) then
		return
	end
	-- the fingers run down a hand's -Y; the toes along a foot's -Z
	local point = if string.find(partName, "Foot")
		then CFrame.Angles(-math.pi / 2, 0, 0)
		else CFrame.Angles(math.pi, 0, 0)
	for k = -1, 1 do
		local base = CFrame.new(k * 0.2, 0, 0) * point * CFrame.Angles(0, 0, k * 0.2)
		kmesh("ak_horn", {
			cf = base * CFrame.new(0, len * 0.15 + 0.3, 0),
			toCF = base * CFrame.new(0, len * 0.5 + 0.3, 0),
			size = Vector3.new(0.2, len * 0.3, 0.2),
			toSize = Vector3.new(0.32, len, len * 0.32),
			color = SUN:Lerp(GOLD, 0.5),
			toColor = ORANGE,
			t = 0,
			toT = 1,
			fadeAt = 0.82,
			life = life,
			ease = "back",
			follow = part,
		})
	end
	FX.mesh("ball", {
		cf = CFrame.identity,
		size = Vector3.one * 0.6,
		toSize = Vector3.one * 1.4,
		color = GOLD,
		toColor = ORANGE,
		t = 0.3,
		toT = 1,
		fadeAt = 0.75,
		life = life,
		ease = "out",
		follow = part,
	})
	FX.mesh("ball", {
		cf = CFrame.identity,
		size = Vector3.one * 1.2,
		toSize = Vector3.one * 2.6,
		color = CRIMSON,
		toColor = SCARLET,
		t = 0.72,
		toT = 1,
		fadeAt = 0.7,
		life = life,
		ease = "out",
		follow = part,
	})
end

-- A trail of burning plumes laid along a striking part's path from `from` to `to`, each pointing back along the swing
-- (at least `w` wide), with a glow puff at each.
local function plumes(c: Ctx, partName: string, from: number, to: number, w: number)
	cue(c, from, function()
		local last = ArtKit.hand(c, partName)
		if not ArtKit.seen(c, last) then
			return
		end
		local face = backFace(c, 0.5)
		every(c, math.max(0.05, to - from), 0.022, function()
			if c.model.Parent == nil then
				return false
			end
			local p = ArtKit.hand(c, partName)
			local v = p - last
			last = p
			if v.Magnitude < 0.06 then
				return
			end
			local back = -v.Unit
			local len = math.clamp(v.Magnitude * 3.4, 1.8, 3)
			feather({
				cf = ArtKit.blade(p + back * len * 0.42, back, face),
				len = len,
				w = w,
				life = 0.24,
				shrink = 0.3,
				hot = true,
				fadeAt = 0.25,
			})
			VolumeFX.puff({
				at = p,
				vel = back * 3,
				size = w * 1.6,
				toSize = w * 0.4,
				life = 0.26,
				colors = GLOW,
				alpha = { 0.4, 0.62, 1 },
				drag = 4,
				minor = true,
			})
			return
		end)
	end)
end

-- ------------------------------------------------------------------ rings, the sun, the ground

-- A ring racing out: a gold band cooling to crimson, a fainter crimson one just behind it. (Thin rings: the fat
-- torus grows its band with its radius, so a big fat ring was a flat donut over half the screen.)
local function ringOut(c: Ctx, at: Vector3, up: Vector3, r0: number, r1: number, life: number)
	ArtKit.ring(c, {
		at = at,
		up = up,
		r0 = r0,
		r1 = r1,
		life = life,
		color = GOLD,
		toColor = CRIMSON,
		height = math.max(0.5, r1 * 0.06),
		t0 = 0.08,
	})
	ArtKit.ring(c, {
		at = at,
		up = up,
		r0 = r0 * 0.8,
		r1 = r1 * 1.15,
		life = life * 1.25,
		color = SCARLET,
		toColor = BLOOD,
		height = math.max(0.35, r1 * 0.035),
		t0 = 0.25,
		delay = 0.04,
	})
end

-- A shockwave racing out over the ground (or closing in, r0 > r1): the ring decal glowing gold to crimson with a
-- fainter orange one just behind it. (Ground rings as tori read as flat donuts; guide 1.1: decals for ground rings.)
local function groundRing(
	c: Ctx,
	g: FX.Ground,
	r0: number,
	r1: number,
	life: number,
	ease: FX.Ease?,
	delay: number?
)
	if not ArtKit.seen(c, g.pos) then
		return
	end
	local cf = FX.onGround(g, math.random() * 6) + g.normal * 0.08
	FX.mesh("decal", {
		tex = "ring",
		cf = cf,
		size = Vector3.new(r0 * 2, 0.05, r0 * 2),
		toSize = Vector3.new(r1 * 2, 0.05, r1 * 2),
		color = GOLD,
		toColor = CRIMSON,
		glow = 2.2,
		t = 0.02,
		toT = 1,
		fadeAt = 0.3,
		life = life,
		delay = delay,
		ease = ease or "expo",
	})
	FX.mesh("decal", {
		tex = "ring",
		cf = cf + g.normal * 0.02,
		size = Vector3.new(r0 * 1.7, 0.05, r0 * 1.7),
		toSize = Vector3.new(r1 * 2.3, 0.05, r1 * 2.3),
		color = ORANGE,
		toColor = BLOOD,
		glow = 1.4,
		t = 0.3,
		toT = 1,
		fadeAt = 0.2,
		life = life * 1.3,
		delay = (delay or 0) + 0.05,
		ease = ease or "expo",
	})
end

type SunOpts = {
	at: () -> Vector3?, -- its centre each frame (nil: the body is gone)
	face: Vector3, -- its face, toward the viewer behind
	r0: number,
	r1: number,
	grow: number, -- seconds from r0 to r1
	life: number,
	rays: number,
	disc: boolean, -- the blazing heart disc (the fighter is a silhouette against it)
	flashAt: number?, -- seconds in when it flashes white
	burstAt: number?, -- seconds in when it shatters: the rays fly out, the disc collapses
	spin: number?,
	strength: number?, -- 0..1 how solid it is (a faint crest behind a glide)
}

-- The Sun Crest: a gold sun swelling, a fat gold halo and a rose ring round it, a crest of feather rays turning round
-- the rim; it flashes white before the release and can shatter into the move.
local function sun(c: Ctx, o: SunOpts)
	local p0 = o.at()
	if not p0 or not ArtKit.seen(c, p0) then
		return
	end
	local face = o.face.Unit
	local upv = UP - face * face:Dot(UP)
	upv = if upv.Magnitude > 1e-3 then upv.Unit else square(face)
	local right = upv:Cross(face).Unit
	local life = o.life
	local keep = life + 1
	local solid = o.strength or 1
	local pieces: { Piece } = {}
	local function add(p: Piece?): Piece?
		if p then
			table.insert(pieces, p)
		end
		return p
	end
	local start = CFrame.new(p0)
	local disc = if o.disc
		then add(
			dmesh(
				"cylinder",
				{ cf = start, size = Vector3.one, color = SUN, t = 0.05, toT = 0.05, life = keep }
			)
		)
		else nil
	local discGlow = if o.disc
		then add(dmesh("cylinder", {
			cf = start,
			size = Vector3.one,
			color = ORANGE,
			t = 0.55,
			toT = 0.55,
			life = keep,
		}))
		else nil
	-- (thin tori: the fat one at this size drew as a flat yellow donut)
	local rim =
		add(dmesh("ak_torus", { cf = start, size = Vector3.one, color = GOLD, life = keep }))
	local outer =
		add(dmesh("ak_torus", { cf = start, size = Vector3.one, color = SCARLET, life = keep }))
	local rays: { Piece } = {}
	local nRays = ArtKit.n(c, o.rays, p0, math.min(6, o.rays))
	for _ = 1, nRays do
		local r = add(
			dmesh(
				"ak_feather",
				{ cf = start, size = Vector3.one, color = GOLD, t = 0.05, toT = 0.05, life = keep }
			)
		)
		if r then
			table.insert(rays, r)
		end
	end
	local spin = o.spin or 0.9
	drive(c, life, pieces, function(e)
		local p = o.at()
		if not p then
			return false
		end
		local k = math.clamp(e / math.max(o.grow, 0.01), 0, 1)
		local r = o.r0 + (o.r1 - o.r0) * easeBack(k)
		local fade = math.clamp((e - (life - 0.3)) / 0.3, 0, 1)
		local flash = 0
		if o.flashAt and e >= o.flashAt then
			flash = math.clamp(1 - (e - o.flashAt) / 0.12, 0, 1)
		end
		local shatter, gone = 0, 0
		if o.burstAt and e >= o.burstAt then
			shatter = math.clamp((e - o.burstAt) / 0.28, 0, 1)
			-- the disc goes at once, so it never hides the move tearing out of it
			gone = math.clamp((e - o.burstAt) / 0.08, 0, 1)
		end
		local pulse = 1 + 0.06 * math.sin(e * 18)
		local base = 1 - solid
		-- the heart disc: a flat cylinder facing the camera; it collapses when the sun shatters
		local dr = r * pulse * (1 - gone * 0.7)
		-- (half see-through: opaque, the gold disc read as a flat yellow plate)
		place(
			disc,
			ArtKit.alongX(p, face),
			Vector3.new(0.25, dr * 1.5 + 0.01, dr * 1.5 + 0.01),
			base + 0.32 - 0.25 * flash + 0.68 * math.max(fade, gone),
			GOLD:Lerp(SUN, 0.35 + 0.65 * flash)
		)
		place(
			discGlow,
			ArtKit.alongX(p - face * 0.2, face),
			Vector3.new(0.15, dr * 2.3 + 0.01, dr * 2.3 + 0.01),
			base + 0.68 + 0.32 * math.max(fade, gone),
			ORANGE:Lerp(AMBER, flash)
		)
		local ring = CFrame.fromMatrix(p, right, face, -upv) -- the torus's axis (+Y) along the face
		local rr = r * (1 + shatter * 1.6)
		place(
			rim,
			ring * CFrame.Angles(0, e * spin * 1.5, 0),
			Vector3.new(rr * 2.1, math.max(0.3, r * 0.14), rr * 2.1),
			base + 0.08 + 0.92 * math.max(fade, shatter),
			GOLD:Lerp(SUN, flash)
		)
		local ro = r * 1.3 * (1 + shatter * 2.2)
		place(
			outer,
			ring * CFrame.Angles(0, -e * spin, 0),
			Vector3.new(ro * 2, math.max(0.25, r * 0.1), ro * 2),
			base + 0.18 + 0.82 * math.max(fade, shatter),
			SCARLET:Lerp(ORANGE, flash)
		)
		-- the crest: feather rays round the rim, turning, breathing, thrown outward when it shatters
		local count = #rays
		for i, ray in rays do
			local a = e * spin + (i / count) * math.pi * 2
			local d = right * math.cos(a) + upv * math.sin(a)
			local len = r * (0.85 + 0.15 * math.sin(e * 9 + i)) * (1 + shatter * 0.5)
			local dist = r * 1.12 + len * 0.5 + shatter * r * 3
			place(
				ray,
				ArtKit.blade(p + d * dist, d, face),
				Vector3.new(len * 0.3, len, len * 0.05),
				base + 0.05 + 0.95 * math.max(fade, shatter),
				AMBER:Lerp(SUN, flash):Lerp(CRIMSON, shatter)
			)
		end
		return
	end)
end

-- A glowing claw scar burnt into the ground from a to b: a tapered rod half sunk in the ground, gold cooling to blood
-- ember, a crimson glow round its middle.
local function scar(c: Ctx, a: Vector3, b: Vector3, w: number, life: number)
	if not ArtKit.seen(c, a) then
		return
	end
	local ga, gb = groundAt(c, a), groundAt(c, b)
	local pa, pb = ga.pos + UP * (w * 0.18), gb.pos + UP * (w * 0.18)
	local widths = { 0.5, 1, 0.65 }
	for i = 1, 3 do
		local p, q = pa:Lerp(pb, (i - 1) / 3), pa:Lerp(pb, i / 3)
		local d = q - p
		local ww = w * widths[i]
		FX.mesh("cylinder", {
			cf = ArtKit.alongX((p + q) / 2, d),
			size = Vector3.new(d.Magnitude + ww * 0.5, ww * 0.5, ww * 0.5),
			toSize = Vector3.new(d.Magnitude + ww * 0.5, ww, ww),
			color = GOLD,
			toColor = BLOOD,
			t = 0.02,
			toT = 1,
			fadeAt = 0.55,
			life = life,
			delay = (i - 1) * 0.03,
			ease = "expo",
		})
		if i == 2 then
			FX.mesh("cylinder", {
				cf = ArtKit.alongX((p + q) / 2, d),
				size = Vector3.new(d.Magnitude * 1.4, ww * 2.8, ww * 2.8),
				color = CRIMSON,
				toColor = BLOOD,
				t = 0.62,
				toT = 1,
				fadeAt = 0.4,
				life = life * 0.7,
				delay = 0.03,
			})
		end
	end
end

-- Burnt ground: a scorch, and glowing cracks cooling out of it when `glow`.
local function scorch(c: Ctx, g: FX.Ground, r: number, life: number, glow: boolean?)
	if not ArtKit.seen(c, g.pos) then
		return
	end
	FX.mesh("decal", {
		tex = "scorch",
		cf = FX.onGround(g, math.random() * 6) + g.normal * 0.03,
		size = Vector3.new(r * 2.4, 0.05, r * 2.4),
		color = SCORCH,
		t = 0.12,
		toT = 1,
		fadeAt = 0.7,
		life = life,
	})
	if glow then
		if ArtKit.has("ak_crack") then
			FX.mesh("ak_crack", {
				cf = FX.onGround(g, math.random() * 6) + g.normal * 0.06,
				size = Vector3.new(r * 1.2, 0.12, r * 1.2),
				toSize = Vector3.new(r * 2.1, 0.12, r * 2.1),
				color = GOLD,
				toColor = BLOOD,
				t = 0.02,
				toT = 1,
				fadeAt = 0.45,
				life = life * 0.8,
				ease = "expo",
			})
		else
			FX.mesh("decal", {
				tex = "crack",
				cf = FX.onGround(g, math.random() * 6) + g.normal * 0.05,
				size = Vector3.new(r * 2, 0.05, r * 2),
				color = ORANGE,
				toColor = CRIMSON,
				glow = 2,
				t = 0,
				toT = 1,
				fadeAt = 0.45,
				life = life * 0.8,
			})
		end
	end
end

-- Ash rising (the only soft sheet Phoenix draws).
local function ash(c: Ctx, at: Vector3, n: number, scale: number)
	ArtKit.sheet(c, at, T.fireSmoke, n, ASH, scale)
end

type Burner = {
	name: string,
	heart: Piece?,
	glow: Piece?,
	at: Vector3,
	h: number,
	seed: number,
	yaw: number,
}

local FLAMES = { "ak_flame_a", "ak_flame_b", "ak_flame_c" }
-- each tongue's width (X) and depth (Z) per stud of height (art/vfx/out/art_kit.json), so it keeps its own shape
local FLAME_W: { [string]: Vector2 } = {
	ak_flame_a = Vector2.new(0.39, 0.35),
	ak_flame_b = Vector2.new(0.63, 0.6),
	ak_flame_c = Vector2.new(0.99, 0.49),
}

-- A flame tongue's size at height h, `wide` times its own width.
local function flameSize(name: string, h: number, wide: number): Vector3
	local w = FLAME_W[name] or Vector2.new(0.45, 0.45)
	return Vector3.new(w.X * h * wide, h, w.Y * h * wide)
end

-- Flame tongues standing on the ground at `spots`: each leaps up, flickers and sways, and burns down over `life`,
-- sparks climbing off them. Tongues on this viewer's near side of `center` are drawn fainter.
local function burners(c: Ctx, spots: { Vector3 }, h: number, life: number, center: Vector3?)
	if #spots == 0 or not ArtKit.seen(c, spots[1]) then
		return
	end
	local list: { Burner } = {}
	local pieces: { Piece } = {}
	local keep = life + 1
	for i, at in spots do
		local name = FLAMES[(i % 3) + 1]
		local hh = h * rnd(0.7, 1.3)
		local start = CFrame.new(at)
		local b: Burner = {
			name = name,
			heart = dmesh(name, {
				cf = start,
				size = Vector3.one * 0.1,
				color = GOLD,
				t = 0.08,
				toT = 0.08,
				life = keep,
			}),
			glow = dmesh(name, {
				cf = start,
				size = Vector3.one * 0.1,
				color = CRIMSON,
				t = 0.6,
				toT = 0.6,
				life = keep,
			}),
			at = at,
			h = hh,
			seed = math.random() * 50,
			yaw = math.random() * math.pi * 2,
		}
		if center then
			local near = nearSide(at, center)
			b.h *= 1 - 0.45 * near
		end
		if b.heart then
			table.insert(pieces, b.heart :: Piece)
		end
		if b.glow then
			table.insert(pieces, b.glow :: Piece)
		end
		table.insert(list, b)
	end
	local nextEmber = 0
	drive(c, life, pieces, function(e)
		local k = e / life
		local rise = easeBack(e / 0.2)
		local down = if k > 0.55 then math.max(0, 1 - (k - 0.55) / 0.45) else 1
		for _, b in list do
			local flick = 1 + 0.24 * math.noise(b.seed, e * 9)
			local hh = math.max(0.05, b.h * rise * down * flick)
			local wide = 1.15 * (0.8 + 0.2 * rise) * (1 + 0.12 * math.noise(b.seed + 7, e * 7))
			local size = flameSize(b.name, hh, wide)
			local sway = 0.12 * math.noise(b.seed + 3, e * 3)
			local cf = CFrame.new(b.at + UP * hh * 0.5)
				* CFrame.Angles(sway, b.yaw + e * 0.7, -sway)
			local col = GOLD:Lerp(ORANGE, math.min(1, k * 1.6))
				:Lerp(CRIMSON, math.max(0, k - 0.55) * 1.8)
			place(b.heart, cf, size, 0.08 + 0.92 * (1 - down) ^ 2, col)
			place(
				b.glow,
				cf * CFrame.new(0, hh * 0.08, 0),
				size * Vector3.new(1.7, 1.18, 1.7),
				0.6 + 0.4 * (1 - down),
				CRIMSON:Lerp(BLOOD, k)
			)
		end
		if e >= nextEmber and down > 0.2 then
			nextEmber = e + 0.09 / math.max(FX.quality(), 0.35)
			local b = list[math.random(1, #list)]
			ember(b.at + UP * b.h * rnd(0.5, 1.1) + VolumeFX.dir() * 0.3)
		end
		return
	end)
end

-- A ring of fire racing out over the ground: flame tongues born round `center` at r0 that rush out to r1, leaning out
-- as they go, flaring up and burning down (the reference shots' ground rings of fire). Fainter on this viewer's side.
local function flameRing(
	c: Ctx,
	center: Vector3,
	r0: number,
	r1: number,
	n: number,
	h: number,
	life: number
)
	if not ArtKit.seen(c, center) then
		return
	end
	local count = ArtKit.n(c, n, center, math.min(n, 5))
	local off = math.random() * math.pi * 2
	for i = 1, count do
		local a = off + (i / count) * math.pi * 2
		local out = Vector3.new(math.cos(a), 0, math.sin(a))
		local p0, p1 = center + out * r0, center + out * r1
		local g1 = groundAt(c, p1).pos
		local near = nearSide(p1, center)
		local hh = h * rnd(0.75, 1.25) * (1 - 0.5 * near)
		local name = FLAMES[(i % 3) + 1]
		-- leaning out along the way it races (its tip trails behind)
		local lean = CFrame.Angles(0, -a + math.pi / 2, 0) * CFrame.Angles(-0.35, 0, 0)
		kmesh(name, {
			cf = CFrame.new(p0 + UP * hh * 0.25) * lean,
			toCF = CFrame.new(Vector3.new(p1.X, g1.Y, p1.Z) + UP * hh * 0.4) * lean,
			size = flameSize(name, hh * 0.5, 1.3),
			toSize = flameSize(name, hh * 0.8, 1.1),
			color = AMBER,
			toColor = CRIMSON,
			t = 0.2 + 0.4 * near,
			toT = 1,
			fadeAt = 0.4,
			life = life * rnd(0.85, 1.1),
			ease = "out",
		})
	end
end

-- Thin gold halos spinning round the fighter's body at different tilts, climbing and widening as they fade (the
-- reference shots' rings of light wrapped round a powered-up fighter).
local function orbit(c: Ctx, body: () -> CFrame?, n: number, r: number, life: number)
	local b0 = body()
	if not b0 or not ArtKit.seen(c, b0.Position) then
		return
	end
	local pieces: { Piece } = {}
	type Halo = { p: Piece, tilt: CFrame, spin: number, y: number, rr: number }
	local halos: { Halo } = {}
	for i = 1, n do
		local p =
			dmesh("ak_torus", { cf = b0, size = Vector3.one * 0.1, color = GOLD, life = life + 1 })
		if p then
			table.insert(pieces, p)
			table.insert(halos, {
				p = p,
				tilt = CFrame.Angles(rnd(-0.6, 0.6), rnd(0, 6.28), rnd(-0.6, 0.6)),
				spin = rnd(5, 9) * (if i % 2 == 0 then -1 else 1),
				y = -1.6 + (i - 1) * 1.4,
				rr = r * rnd(0.85, 1.15),
			})
		end
	end
	drive(c, life, pieces, function(e)
		local b = body()
		if not b then
			return false
		end
		local k = e / life
		for _, hl in halos do
			local cf = CFrame.new(b.Position + UP * (hl.y + 2.5 * k))
				* hl.tilt
				* CFrame.Angles(0, e * hl.spin, 0)
			local rr = hl.rr * (0.6 + 0.6 * easeOut(k * 2))
			place(
				hl.p,
				cf,
				Vector3.new(rr * 2, 0.32, rr * 2),
				0.05 + 0.95 * math.max(0, k - 0.5) * 2,
				GOLD:Lerp(SUN, 0.4 * (1 - k)):Lerp(ORANGE, math.max(0, k - 0.5) * 2)
			)
		end
		return
	end)
end

-- Points on a circle round `center` on the ground (each dropped to the ground under it).
local function circle(c: Ctx, center: Vector3, r: number, n: number, jitter: number?): { Vector3 }
	local out = {}
	local count = ArtKit.n(c, n, center, math.min(n, 3))
	local off = math.random() * math.pi * 2
	for i = 1, count do
		local a = off + (i / count) * math.pi * 2 + rnd(-1, 1) * (jitter or 0.15)
		local p = ArtKit.onCircle(center, r * rnd(0.85, 1.1), a)
		table.insert(out, groundAt(c, p + UP).pos)
	end
	return out
end

-- ------------------------------------------------------------------ wings

type WingOpts = {
	body: () -> CFrame?, -- the frame the wings ride each frame (x right, y up, -z forward); nil when gone
	shoulder: Vector3, -- the right wing's root in that frame (the left mirrors it)
	span: number, -- one wing's length
	life: number,
	open: number, -- seconds to unfold
	lift: number, -- radians the open wing is raised
	sweep: number, -- radians the open wing is swept back
	pitch: number?, -- radians the wing's face is tipped up toward a camera above
	beat: number?, -- seconds per beat (nil: held)
	beatAmp: number?,
	beatAt: number?, -- one beat at this time instead of a steady beat
	dissolve: boolean?, -- burst into feathers at the end
	shed: boolean?, -- fire and feathers coming off the wings while they last
}

-- A pair of phoenix wings: folded down and back at first, sweeping up and open, beating; a gold heart, a crimson shell
-- and a rose rim (the Art kit's wing), or a fan of six feathers each until it arrives.
local function wings(c: Ctx, o: WingOpts)
	local b0 = o.body()
	if formed(c) or not b0 or not ArtKit.seen(c, b0.Position) then
		return -- (the creature has its own wings)
	end
	local keep = o.life + 1
	local start = b0
	local pieces: { Piece } = {}
	type Layer =
		{ p: Piece, side: number, scale: number, back: number, t: number, feather: number? }
	local layers: { Layer } = {}
	local useKit = has("ak_wing")
	local FAN = { -0.62, -0.38, -0.14, 0.1, 0.32, 0.55 }
	local FANLEN = { 0.6, 0.78, 0.92, 1, 0.9, 0.7 }
	for _, side in { 1, -1 } do
		if useKit then
			for _, spec in
				{
					{ scale = 1, back = 0, t = 0.04, col = AMBER },
					{ scale = 1.12, back = 0.14, t = 0.35, col = CRIMSON },
					{
						scale = 1.24,
						back = 0.28,
						t = 0.5,
						col = SCARLET,
					},
				}
			do
				local p = dmesh("ak_wing", {
					cf = start,
					size = Vector3.one,
					color = spec.col,
					t = spec.t,
					toT = spec.t,
					life = keep,
				})
				if p then
					table.insert(pieces, p)
					table.insert(layers, {
						p = p,
						side = side,
						scale = spec.scale,
						back = spec.back,
						t = spec.t,
						feather = nil,
					})
				end
			end
		else
			for fi = 1, #FAN do
				for _, spec in
					{
						{ scale = 1, back = 0, t = 0.04, col = AMBER },
						{ scale = 1.25, back = 0.16, t = 0.4, col = CRIMSON },
					}
				do
					local p = dmesh("ak_feather", {
						cf = start,
						size = Vector3.one,
						color = spec.col,
						t = spec.t,
						toT = spec.t,
						life = keep,
					})
					if p then
						table.insert(pieces, p)
						table.insert(layers, {
							p = p,
							side = side,
							scale = spec.scale,
							back = spec.back,
							t = spec.t,
							feather = fi,
						})
					end
				end
			end
		end
	end
	local function wingFrame(body: CFrame, side: number, back: number, u: number, e: number): CFrame
		local lift = -1.05 + (o.lift + 1.05) * u
		local sweep = 1.3 + (o.sweep - 1.3) * u
		if o.beat then
			lift += (o.beatAmp or 0.4) * math.sin(e / o.beat * math.pi * 2)
		elseif o.beatAt and e >= o.beatAt then
			local kb = (e - o.beatAt) / 0.45
			if kb < 1 then
				lift -= (o.beatAmp or 0.6) * math.sin(kb * math.pi)
			end
		end
		local base = body
			* CFrame.new(o.shoulder.X * side, o.shoulder.Y, o.shoulder.Z)
			* CFrame.new(0, 0, -back)
		local turn = if side > 0
			then CFrame.Angles(0, -sweep, 0) * CFrame.Angles(0, 0, lift)
			else CFrame.Angles(0, math.pi, 0) * CFrame.Angles(0, sweep, 0) * CFrame.Angles(
				0,
				0,
				lift
			)
		local tip = CFrame.Angles(side * (o.pitch or 0), 0, 0)
		return base * turn * tip
	end
	local shedAt = 0
	local featherAt = 0.4
	local ended = false
	local function ends(body: CFrame)
		-- the wings burst into feathers that climb and burn out
		if not o.dissolve or ended then
			return
		end
		ended = true
		local face = backFace(c, 0.4)
		for _, side in { 1, -1 } do
			local f = wingFrame(body, side, 0, 1, o.life)
			for i = 1, ArtKit.n(c, 9, body.Position, 4) do
				local at = f * Vector3.new(o.span * (i / 9) * 0.95, rnd(-0.4, 0.6), 0)
				fling(
					at,
					(VolumeFX.dir(0.8) + f.XVector * 0.4).Unit,
					rnd(2.5, 5),
					rnd(1.4, 2.4),
					rnd(0.7, 1.1),
					face
				)
				if i % 2 == 0 then
					glowPuff(at, VolumeFX.dir(0.6) * 6, 0.9, 1.7, 0.55)
				end
			end
		end
		flare(c, body * Vector3.new(0, o.shoulder.Y, o.shoulder.Z), 3.5)
	end
	drive(c, o.life, pieces, function(e)
		local body = o.body()
		if not body then
			return false
		end
		local u = easeBack(e / math.max(o.open, 0.01))
		local grow = 0.35 + 0.65 * math.min(1, e / math.max(o.open * 0.8, 0.01))
		local fade = math.clamp((e - (o.life - 0.25)) / 0.25, 0, 1)
		for _, l in layers do
			local f = wingFrame(body, l.side, l.back, u, e)
			local span = o.span * grow
			local flick = 0.5 + 0.5 * math.noise(e * 5, l.side * 3.1, l.scale * 7)
			if l.feather then
				local fi = l.feather :: number
				local a = FAN[fi]
				local len = span * FANLEN[fi] * l.scale
				local dir = Vector3.new(math.cos(a), math.sin(a), 0)
				local cf = f * CFrame.new(dir * (len * 0.5)) * CFrame.Angles(0, 0, a - math.pi / 2)
				place(
					l.p,
					cf,
					Vector3.new(len * 0.24, len, len * 0.05),
					l.t + (1 - l.t) * fade,
					if l.scale == 1
						then AMBER:Lerp(GOLD, flick * 0.7)
						else CRIMSON:Lerp(ORANGE, flick * 0.4)
				)
			else
				local cf = f * CFrame.new(span * l.scale * 0.5, 0, 0)
				local col = if l.scale == 1
					then AMBER:Lerp(GOLD, flick * 0.7)
					elseif l.scale < 1.2 then CRIMSON:Lerp(ORANGE, flick * 0.4)
					else SCARLET
				place(
					l.p,
					cf,
					Vector3.new(span * l.scale, span * 0.55 * l.scale, span * 0.17 * l.scale),
					l.t + (1 - l.t) * fade + 0.08 * flick * (1 - fade),
					col
				)
			end
		end
		if o.shed and e > o.open then
			if e >= shedAt then
				shedAt = e + 0.06 / math.max(FX.quality(), 0.35)
				for _, side in { 1, -1 } do
					local f = wingFrame(body, side, 0, u, e)
					local tip = f * Vector3.new(o.span * rnd(0.55, 1), rnd(-0.5, 0.5), 0)
					puff(
						tip,
						VolumeFX.dir(0.3) * 2 + UP * 2,
						rnd(0.8, 1.4),
						0.25,
						rnd(0.35, 0.55),
						true,
						6
					)
				end
			end
			if e >= featherAt then
				featherAt = e + 0.25
				local side = if math.random() < 0.5 then 1 else -1
				local f = wingFrame(body, side, 0, u, e)
				local at = f * Vector3.new(o.span * rnd(0.4, 0.95), 0, 0)
				fling(
					at,
					(UP + VolumeFX.dir() * 0.8).Unit,
					rnd(2, 4),
					rnd(1.2, 1.8),
					rnd(0.8, 1.2),
					backFace(c, 0.4)
				)
			end
		end
		if e >= o.life - 0.05 then
			ends(body)
		end
		return
	end)
end

type TailOpts = {
	body: () -> CFrame?, -- the frame the tail rides (x right, y up, -z forward); nil when gone
	life: number,
	open: number, -- seconds to unfurl
	len: number, -- the longest plume
	count: number,
	spread: number, -- radians either side of straight down
	wave: number?, -- radians the plumes sway
}

-- A phoenix's tail: long burning plumes fanning down and out from the small of the back in the plane facing the camera
-- behind (tipped back toward it), unfurling, swaying, a crimson shell round each gold heart. With the wings and a crown
-- it makes the whole bird.
local function tail(c: Ctx, o: TailOpts)
	local b0 = o.body()
	if formed(c) or not b0 or not ArtKit.seen(c, b0.Position) then
		return -- (the creature has its own tail)
	end
	type Plume = { heart: Piece?, shell: Piece?, a: number, len: number, seed: number }
	local fan: { Plume } = {}
	local pieces: { Piece } = {}
	local n = ArtKit.n(c, o.count, b0.Position, 3)
	for i = 1, n do
		local u = if n > 1 then (i - 1) / (n - 1) * 2 - 1 else 0
		local pl: Plume = {
			heart = dmesh(
				"ak_feather",
				{ cf = b0, size = Vector3.one * 0.1, color = GOLD, life = o.life + 1 }
			),
			shell = dmesh(
				"ak_feather",
				{ cf = b0, size = Vector3.one * 0.1, color = CRIMSON, life = o.life + 1 }
			),
			a = u * o.spread,
			len = o.len * (1 - 0.32 * math.abs(u)),
			seed = math.random() * 40,
		}
		for _, q in { pl.heart, pl.shell } do
			if q then
				table.insert(pieces, q :: Piece)
			end
		end
		table.insert(fan, pl)
	end
	drive(c, o.life, pieces, function(e)
		local body = o.body()
		if not body then
			return false
		end
		local u = easeBack(e / math.max(o.open, 0.01))
		local fade = math.clamp((e - (o.life - 0.3)) / 0.3, 0, 1)
		local root = body * CFrame.new(0, -0.7, 0.45)
		for _, pl in fan do
			local sway = (o.wave or 0.12) * math.sin(e * 3.4 + pl.seed)
			local a = (pl.a * (0.25 + 0.75 * u)) + sway
			-- straight down, fanned in the body's XY plane, then tipped back toward the camera
			local dir = (body:VectorToWorldSpace(Vector3.new(math.sin(a), -math.cos(a), 0.55))).Unit
			local len = pl.len * (0.3 + 0.7 * u)
			local face = body:VectorToWorldSpace(Vector3.new(0, 0.35, 1)).Unit
			local cf = ArtKit.blade(root.Position + dir * (len * 0.5), dir, face)
			place(
				pl.heart,
				cf,
				Vector3.new(len * 0.3, len, len * 0.05),
				0.05 + 0.95 * fade,
				AMBER:Lerp(CRIMSON, fade)
			)
			place(
				pl.shell,
				cf - face * 0.12,
				Vector3.new(len * 0.46, len * 1.12, len * 0.04),
				0.45 + 0.55 * fade,
				CRIMSON:Lerp(BLOOD, fade)
			)
		end
		return
	end)
end

-- A phantom phoenix of fire bursting out of `from` and flying on to `to` over `flight` seconds: wings beating fast, a
-- fanned tail streaming behind, a burning body (a flame tongue lying along its flight round a white-gold heart),
-- exploding into feathers where it ends. Seen from behind it is a bird flying away from the camera, wings spread.
local function phantom(c: Ctx, from: Vector3, to: Vector3, span: number, flight: number)
	if formed(c) or not ArtKit.seen(c, from) then
		return
	end
	local dir = to - from
	if dir.Magnitude < 1 then
		return
	end
	local look = CFrame.lookAt(from, from + dir)
	local t0 = FX.now()
	local function body(): CFrame?
		local k = math.clamp((FX.now() - t0) / flight, 0, 1)
		return CFrame.new(from:Lerp(to, easeOut(k)) + UP * (math.sin(k * math.pi) * 1.2))
			* rot(look)
	end
	wings(c, {
		body = body,
		shoulder = Vector3.new(0.35, 0.25, 0.1),
		span = span,
		life = flight,
		open = 0.1,
		lift = 0.35,
		sweep = 0.4,
		pitch = -0.55,
		beat = 0.17,
		beatAmp = 0.55,
	})
	tail(c, {
		body = body,
		life = flight,
		open = 0.12,
		len = span * 0.75,
		count = 3,
		spread = 0.45,
		wave = 0.35,
	})
	local name = "ak_flame_a"
	local core =
		dmesh(name, { cf = look, size = Vector3.one * 0.1, color = AMBER, life = flight + 1 })
	local heart =
		dmesh("ball", { cf = look, size = Vector3.one * 0.1, color = SUN, life = flight + 1 })
	local pieces: { Piece } = {}
	for _, q in { core, heart } do
		if q then
			table.insert(pieces, q :: Piece)
		end
	end
	drive(c, flight, pieces, function(e)
		local b = body()
		if not b then
			return false
		end
		local grow = math.min(1, e / 0.08)
		-- the flame lies along the flight, its tip streaming back toward the camera
		local cf = b * CFrame.Angles(math.pi / 2, 0, 0) * CFrame.new(0, span * 0.3, 0)
		place(
			core,
			cf,
			flameSize(name, span * 0.9 * grow, 1.6),
			0.1,
			AMBER:Lerp(GOLD, 0.5 + 0.5 * math.sin(e * 30))
		)
		place(heart, b, Vector3.one * (span * 0.28 * grow), 0.15, SUN:Lerp(GOLD, 0.3))
		if math.random() < 0.6 then
			puff(
				b.Position - b.LookVector * 1.2,
				-b.LookVector * 6 + VolumeFX.dir() * 2,
				rnd(0.9, 1.5),
				0.3,
				0.35,
				true,
				4
			)
		end
		return
	end)
	cue(c, flight + c.late, function()
		flare(c, to, 4, 0.4)
		featherBurst(c, to, backFace(c, 0.3), 10, 1, 6, 2.6, 0.9)
		burst(c, to, 1.8, 8, nil, 14)
	end)
end

-- ------------------------------------------------------------------ M1: Talon Strikes

-- the fire chain's clips: left hook, right cross, left uppercut, right kick (the striking part, when its trail starts)
local M1 = {
	{ part = "LeftHand", from = 1 / 30 },
	{ part = "RightHand", from = 1 / 30 },
	{ part = "LeftHand", from = 2 / 30 },
	{ part = "RightFoot", from = 3 / 30 },
}

function Phoenix.m1(c: Ctx)
	local spec = c.spec
	local idx = math.clamp(spec.index, 1, 4)
	local m = M1[idx]
	local hit = spec.hitAt
	local big = idx == 4
	cue(c, m.from * 0.5, function()
		talons(c, m.part, hit + 0.14 - m.from * 0.5, if big then 1.4 else 1.1)
	end)
	plumes(c, m.part, m.from, hit + 0.05, if big then 1.1 else 0.95)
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
		local mid = p + fwd * 1.1
		-- (the quick check: at 3.4 studs on the hand the rake hid behind the head; out to the side and bigger)
		if formed(c) and idx < 4 then
			-- from inside the form: the creature's wing strikes, the rake and swoosh thrown off it, bigger
			mid = p + fwd * 2.5
			local way = if idx == 2 then -right else right
			rake(c, mid, (way - UP * 0.5), face, 7, 0.85, 0.85, 0.42, 4)
			swoosh(c, mid + fwd * 0.5, way, (fwd + UP * 0.9), face, 11, 0.32)
		elseif idx == 1 then
			mid = p + fwd * 1.3 - right * 0.7 + UP * 0.2
			rake(c, mid, (right - UP * 0.5), face, 4.8, 0.6, 0.6, 0.4, 4)
			swoosh(c, r.Position + UP * 1.2 + fwd * 2.2, right, (fwd + UP * 0.9), face, 7.5, 0.3)
		elseif idx == 2 then
			mid = p + fwd * 1.3 + right * 0.7 + UP * 0.2
			rake(c, mid, (-right - UP * 0.5), face, 4.8, 0.6, 0.6, 0.4, 4)
			swoosh(c, r.Position + UP * 1.3 + fwd * 2.2, -right, (fwd + UP * 0.9), face, 7.5, 0.3)
		elseif idx == 3 then
			mid = p + fwd * 1.2 + UP * 1
			rake(c, mid, (UP + right * 0.25), face, 5.2, 0.62, 0.62, 0.42, 4)
			swoosh(c, r.Position + UP * 2 + fwd * 1.8 - right * 1.1, UP, -right, face, 7.5, 0.32)
		else
			-- the finisher: a wide low rake through the kick, a ring racing out across the line, a fan of feathers
			mid = p + fwd * (1.6 * formScale(c)) + UP * 0.6
			rake(c, mid, right, (face + UP * 0.4).Unit, 8.5, 0.7, 0.7, 0.45, 5)
			swoosh(
				c,
				r.Position + fwd * 2 + UP * 0.6,
				right,
				(fwd + UP * 0.6),
				(face + UP * 0.4).Unit,
				11,
				0.36
			)
			ringOut(c, mid, fwd, 1, 6.5, 0.42)
			featherBurst(c, mid, face, 8, 0.8, 4.2, 1.8, 0.7)
			sun(c, {
				at = function(): Vector3?
					return mid
				end,
				face = face,
				r0 = 0.6,
				r1 = 2.4,
				grow = 0.1,
				life = 0.4,
				rays = 0,
				disc = false,
				spin = 3,
			})
		end
		flare(c, mid, if big then 4.2 else 3, if big then 0.45 else 0.32)
		local dirs = if idx == 1
			then right
			elseif idx == 2 then -right
			elseif idx == 3 then UP
			else fwd
		for _ = 1, ArtKit.n(c, if big then 7 else 5, mid, 2) do
			fling(
				mid,
				(dirs + VolumeFX.dir(0.4) * 0.9 + fwd * 0.4).Unit,
				rnd(2.5, 4.5),
				rnd(1.2, 1.7),
				rnd(0.45, 0.7),
				face
			)
		end
		burst(c, mid, if big then 1.8 else 1.3, if big then 9 else 6, fwd, 12)
		ArtKit.punch(c, mid, if big then "skill" else "light", GOLD)
	end)
end

-- ------------------------------------------------------------------ Z: Phoenix Talon

local function phoenixTalon(c: Ctx)
	local spec = c.spec
	local hitAt = spec.hitAt
	local times = ArtKit.pulses(spec)
	ArtKit.charge(c, { color = GOLD, seconds = hitAt, strength = 0.55 })
	-- anticipation: talons out of the left hand, the sun swelling ahead, feathers and embers drawn into the hand, the
	-- ground warming
	cue(c, 0, function()
		talons(c, "LeftHand", hitAt + 0.3, 1.8)
	end)
	cue(c, 0.01, function()
		local r = ArtKit.root(c)
		if not r then
			return
		end
		local fwd = ArtKit.basis(c)
		local k = formScale(c)
		local anchor = r.Position + fwd * (4.2 * k) + UP * (1.1 * k)
		sun(c, {
			at = function(): Vector3?
				return anchor
			end,
			face = backFace(c, 0.2),
			r0 = 0.5,
			r1 = 2.7 * k,
			grow = math.max(0.1, hitAt - 0.06),
			life = hitAt + 0.18,
			rays = 9,
			disc = true,
			flashAt = math.max(0, hitAt - 0.09),
			burstAt = hitAt - 0.03,
		})
		local g = groundAt(c, r.Position)
		scorch(c, g, 3, hitAt + 2.4, false)
		every(c, hitAt, 0.035, function()
			local hand = ArtKit.hand(c, "LeftHand")
			local d = VolumeFX.dir()
			local from = hand + d * rnd(3.5, 5.5)
			VolumeFX.puff({
				at = from,
				vel = (hand - from) * 4.5,
				size = rnd(0.35, 0.6),
				toSize = 0.1,
				life = 0.22,
				colors = EMBER,
				alpha = { 0.1, 0.2, 0.8 },
				drag = 1,
				minor = true,
			})
			ember(g.pos + Vector3.new(rnd(-2, 2), 0.3, rnd(-2, 2)), Vector3.new(0, rnd(5, 9), 0))
			return
		end)
	end)
	-- three rakes: the left claw, the right claw, then the overhead claw tearing through where they cross
	for i, t in times do
		cue(c, t, function()
			local r = ArtKit.root(c)
			if not r then
				return
			end
			local fwd, right = ArtKit.basis(c)
			local face = backFace(c, 0.45)
			local fs = formScale(c)
			local z = 1 + (fs - 1) * 0.6
			local mid: Vector3
			local along: Vector3
			local big = i >= #times
			if i == 1 then
				mid = r.Position + fwd * (6 * fs) + UP * (1.4 * fs) - right * 0.4
				along = right - UP * 0.62
			elseif i == 2 and not big then
				mid = r.Position + fwd * (7 * fs) + UP * (1.9 * fs) + right * 0.4
				along = -right - UP * 0.62
			else
				mid = r.Position + fwd * (8 * fs) + UP * (4 * fs)
				along = -UP + right * 0.22
				face = backFace(c, 0.25)
			end
			if big then
				rake(c, mid, along, face, 14 * z, 1.3 * z, 2 * z, 0.95, 6)
			else
				rake(c, mid, along, face, 11 * z, 1.0 * z, 1.6 * z, 0.85, 6)
			end
			local core = if big then r.Position + fwd * (7.5 * fs) + UP * (1.8 * fs) else mid
			flare(c, core, if big then 5 else 3.2, if big then 0.5 else 0.4)
			local swing = along.Unit
			for _ = 1, ArtKit.n(c, 6, mid, 3) do
				fling(
					mid + swing * rnd(-3, 3),
					(swing + VolumeFX.dir(0.3) * 0.8 + fwd * 0.3).Unit,
					rnd(3, 6),
					rnd(1.6, 2.6),
					rnd(0.6, 0.95),
					face,
					math.random() < 0.3
				)
			end
			burst(c, mid, if big then 2.6 else 2, if big then 9 else 6, swing, 16)
			if big then
				-- where the three rakes cross: a ring racing out across the line, a sunburst of feathers
				ringOut(c, core, fwd, 1, 10, 0.5)
				featherBurst(c, core, face, 12, 2, 7.5, 3, 1.0)
				-- and a phoenix of fire bursts out of it and flies on down the line, exploding into feathers
				-- (climbing away up and out to the right, clear of the rake: flown level it was lost behind the claws)
				phantom(
					c,
					core + UP * 1.5,
					core + (fwd * 9 + UP * 6.5 + right * 7.5) * fs,
					5.5 * z,
					0.5
				)
				for k = 0, 5 do
					puff(
						core + VolumeFX.dir() * 1.2,
						UP * rnd(14, 24) + VolumeFX.dir() * 4,
						rnd(1.6, 2.6),
						rnd(2.4, 3.4),
						rnd(0.6, 0.9),
						k > 3,
						12
					)
				end
				-- three claw scars raked across the line ahead, burning (across the view: straight down the line the
				-- body hid them and the camera saw them end-on)
				local g = groundAt(c, r.Position)
				local base = g.pos + fwd * (9.5 * fs)
				local rakeDir = (right * 0.85 - fwd * 0.5).Unit
				local across = rakeDir:Cross(UP).Unit
				local spots: { Vector3 } = {}
				for k = -1, 1 do
					local m = base + across * (k * 2.5)
					local a, b = m - rakeDir * 7.5, m + rakeDir * 7.5
					scar(c, a, b, 1.35, 2.7)
					for s = 1, 2 do
						table.insert(spots, groundAt(c, a:Lerp(b, s / 3)).pos)
					end
				end
				burners(c, spots, 1.8, 2.2, r.Position)
				scorch(c, groundAt(c, base), 6, 3, true)
				cue(c, 0.5, function()
					ash(c, base + UP * 1.5, 3, 1.4)
				end)
				ArtKit.punch(c, core, "heavy", GOLD)
			else
				ArtKit.punch(c, core, "skill", GOLD)
			end
		end)
	end
end

-- ------------------------------------------------------------------ X: Flame Feather

-- the Surge take throws with the left hand (art/anim/c_art_phoenix.py: "strike LeftHand")
local THROW_HAND = "LeftHand"

local function flameFeather(c: Ctx)
	local spec = c.spec
	local hitAt = spec.hitAt
	local raw = spec.raw
	local shots = if type(raw) == "table" and type(raw.shots) == "number"
		then raw.shots
		else math.max(1, spec.hits)
	local times: { number } = {}
	for i = 1, shots do
		table.insert(times, hitAt + (i - 1) * 0.12)
	end
	ArtKit.charge(c, { color = GOLD, seconds = hitAt, strength = 0.5 })
	-- the fan: three great feathers unfurling out of the throwing hand like a hand of cards, riding it; each throw takes
	-- one out
	cue(c, 0, function()
		local hand = ArtKit.part(c, THROW_HAND)
		local r = ArtKit.root(c)
		if formed(c) or not hand or not r or not ArtKit.seen(c, hand.Position) then
			return -- (in the form the creature's wing throws: no fan on the hidden rider's hand)
		end
		local count = math.min(shots, 3)
		local ANG = { -0.62, 0, 0.62 }
		type Fan = { heart: Piece?, shell: Piece?, a: number, gone: number }
		local fan: { Fan } = {}
		local pieces: { Piece } = {}
		for i = 1, count do
			local a = if count == 3 then ANG[i] else (i - (count + 1) / 2) * 0.6
			local f: Fan = {
				heart = dmesh("ak_feather", {
					cf = hand.CFrame,
					size = Vector3.one * 0.1,
					color = GOLD,
					t = 0.04,
					toT = 0.04,
					life = 2,
				}),
				shell = dmesh("ak_feather", {
					cf = hand.CFrame,
					size = Vector3.one * 0.1,
					color = CRIMSON,
					t = 0.48,
					toT = 0.48,
					life = 2,
				}),
				a = a,
				gone = times[i] or hitAt,
			}
			if f.heart then
				table.insert(pieces, f.heart :: Piece)
			end
			if f.shell then
				table.insert(pieces, f.shell :: Piece)
			end
			table.insert(fan, f)
		end
		drive(c, times[#times] + 0.05, pieces, function(e)
			if hand.Parent == nil then
				return false
			end
			local fwd, right = ArtKit.basis(c)
			local face = (-fwd + UP * 0.3).Unit
			local u = easeBack(e / 0.2)
			for _, f in fan do
				local hide = e >= f.gone - 0.01
				local a = f.a * u
				local d = (UP * math.cos(a) + right * math.sin(a)).Unit
				local len = 5.4
					* (0.3 + 0.7 * math.min(1, e / 0.18))
					* (1 + 0.04 * math.sin(e * 22))
				local at = hand.Position + d * (len * 0.5 + 0.2)
				local cf = ArtKit.blade(at, d, face)
				local blaze = math.clamp((e - (hitAt - 0.08)) / 0.08, 0, 1)
				place(
					f.heart,
					cf,
					Vector3.new(len * 0.33, len, len * 0.05),
					if hide then 1 else 0.04,
					AMBER:Lerp(SUN, blaze * 0.6)
				)
				place(
					f.shell,
					cf * CFrame.new(0, 0, -0.12),
					Vector3.new(len * 0.5, len * 1.15, len * 0.04),
					if hide then 1 else 0.48,
					CRIMSON:Lerp(AMBER, blaze)
				)
			end
			return
		end)
		-- embers spiral into the hand through the wind-up
		every(c, hitAt, 0.03, function(e)
			local h = hand.Position
			local a = e * 14
			local from = h + Vector3.new(math.cos(a) * 3.2, rnd(-1, 1.5), math.sin(a) * 3.2)
			VolumeFX.puff({
				at = from,
				vel = (h - from) * 5,
				size = 0.45,
				toSize = 0.1,
				life = 0.2,
				colors = EMBER,
				alpha = { 0.05, 0.2, 0.8 },
				drag = 1,
				minor = true,
			})
			return
		end)
	end)
	-- the crest behind the throwing shoulder
	cue(c, 0.02, function()
		local r = ArtKit.root(c)
		if not r then
			return
		end
		local model = c.model
		local side = if THROW_HAND == "LeftHand" then -1 else 1
		sun(c, {
			at = function(): Vector3?
				local rr = FX.rootOf(model)
				if not rr then
					return nil
				end
				local fwd, right = ArtKit.basis(c)
				local fs = formScale(c)
				-- beyond the fighter from the camera behind, so the throw stands dark against it (in front of the
				-- camera it covered the fighter and the throw)
				return rr.Position + (UP * 2.6 + right * (side * 1.5) + fwd * 2.4) * fs
			end,
			face = backFace(c, 0.25),
			r0 = 0.4,
			r1 = 2.2,
			grow = math.max(0.1, hitAt - 0.04),
			life = (times[#times] or hitAt) + 0.45,
			rays = 8,
			disc = false,
			flashAt = hitAt - 0.06,
			spin = 1.6,
		})
	end)
	-- each throw: a flash at the hand and fire thrown after the feather (no ring there: three throws' rings piled up)
	for i, t in times do
		cue(c, t, function()
			local fwd = ArtKit.basis(c)
			local at = ArtKit.hand(c, THROW_HAND) + fwd * 1.2
			if not ArtKit.seen(c, at) then
				return
			end
			flare(c, at, 2.8, 0.32)
			for _ = 1, ArtKit.n(c, 6, at, 2) do
				puff(
					at,
					(fwd * rnd(14, 24) + VolumeFX.dir() * 4),
					rnd(0.9, 1.5),
					rnd(0.3, 0.6),
					rnd(0.25, 0.4),
					true,
					4
				)
			end
			ArtKit.punch(c, at, if i == #times then "skill" else "light", GOLD)
		end)
	end
	-- the hand smoulders after the last throw
	cue(c, (times[#times] or hitAt) + 0.05, function()
		every(c, 0.8, 0.05, function()
			ember(
				ArtKit.hand(c, THROW_HAND) + VolumeFX.dir() * 0.3,
				Vector3.new(rnd(-1, 1), rnd(3, 6), rnd(-1, 1)),
				0.25
			)
			return
		end)
	end)
end

-- ------------------------------------------------------------------ C: Rebirth Flame

local function rebirthFlame(c: Ctx)
	local spec = c.spec
	local hitAt = spec.hitAt
	-- the death: the world dims toward blood ember round the caster, the body charges crimson, the fire is drawn in
	ArtKit.charge(c, { color = CRIMSON, seconds = hitAt, strength = 0.75 })
	cue(c, 0, function()
		local r = ArtKit.root(c)
		local cam = workspace.CurrentCamera
		if r and (c.mine or (cam and (cam.CFrame.Position - r.Position).Magnitude < 90)) then
			FX.dim(BLOOD:Lerp(CRIMSON, 0.35), 0.45, math.max(0.05, hitAt * 0.6), hitAt * 0.4, 0.5)
		end
	end)
	cue(c, 0, function()
		local r = ArtKit.root(c)
		if not r or not ArtKit.seen(c, r.Position) then
			return
		end
		local g = groundAt(c, r.Position)
		local life = math.max(0.12, hitAt)
		-- six flame tongues at r 5 sliding in to the feet and shrinking
		for i = 1, ArtKit.n(c, 6, g.pos, 3) do
			local a = i / 6 * math.pi * 2
			local from = ArtKit.onCircle(g.pos, 5, a)
			local name = FLAMES[(i % 3) + 1]
			kmesh(name, {
				cf = CFrame.new(from + UP * 1.2),
				toCF = CFrame.new(g.pos + (from - g.pos) * 0.12 + UP * 0.3),
				size = flameSize(name, 2.4, 1.3),
				toSize = flameSize(name, 0.6, 1.3),
				color = ORANGE,
				toColor = CRIMSON,
				t = 0.15,
				toT = 0.6,
				life = life,
				ease = "in",
			})
		end
		-- two gold sigil rings closing in on the ground
		groundRing(c, g, 6.5, 1.2, life, "in")
		groundRing(c, g, 5, 0.8, life, "in", 0.05)
		every(c, life, 0.03, function()
			local from = g.pos + Vector3.new(rnd(-5, 5), rnd(0.2, 2.5), rnd(-5, 5))
			VolumeFX.puff({
				at = from,
				vel = (r.Position - from) * 3.5,
				size = rnd(0.35, 0.6),
				toSize = 0.1,
				life = 0.25,
				colors = EMBER,
				alpha = { 0.05, 0.2, 0.8 },
				drag = 0.8,
				minor = true,
			})
			return
		end)
	end)
	for _, t in { 0.18, 0.24 } do
		if t < hitAt then
			cue(c, t, function()
				local r = ArtKit.root(c)
				if not r then
					return
				end
				local g = groundAt(c, r.Position)
				flare(c, g.pos + UP * 0.5, 1.6, 0.18)
				burst(c, g.pos + UP * 0.4, 0.9, 4, UP, 10)
			end)
		end
	end
	-- the rebirth
	cue(c, hitAt, function()
		local r = ArtKit.root(c)
		if not r then
			return
		end
		local model = c.model
		local g = groundAt(c, r.Position)
		if not ArtKit.seen(c, g.pos) then
			return
		end
		local fwd = ArtKit.basis(c)
		flare(c, g.pos + UP * 1, 5.5, 0.5)
		-- a ring of fire racing out over the ground, gold halos spinning up round the body
		flameRing(c, g.pos, 1.5, 11 * formScale(c), 14, 2.8, 0.8)
		if not formed(c) then
			orbit(c, function(): CFrame?
				local rr = FX.rootOf(model)
				return if rr then rr.CFrame else nil
			end, 3, 2.6, 1.1)
		end
		groundRing(c, g, 2, 15, 0.65)
		scorch(c, g, 5, 3.2, true)
		-- the pillar: a turning fire funnel round a gold helix, rising in 0.15 s, holding, then narrowing and fading
		local column: { Piece } = {}
		local funnel = dmesh("ak_funnel", {
			cf = CFrame.new(g.pos),
			size = Vector3.one,
			color = ORANGE,
			t = 0.5,
			toT = 0.5,
			life = 3,
		})
		local helix = dmesh("ak_helix", {
			cf = CFrame.new(g.pos),
			size = Vector3.one,
			color = GOLD,
			t = 0.08,
			toT = 0.08,
			life = 3,
		})
		local core = dmesh("cylinder", {
			cf = CFrame.new(g.pos),
			size = Vector3.one,
			color = SUN,
			t = 0.2,
			toT = 0.2,
			life = 3,
		})
		for _, p in { funnel, helix, core } do
			if p then
				table.insert(column, p :: Piece)
			end
		end
		local fs = formScale(c)
		local H = 22 * fs
		drive(c, 1.7, column, function(e)
			local rise = easeOut(e / 0.15)
			local thin = math.clamp((e - 0.9) / 0.7, 0, 1)
			local h = math.max(1, H * rise * (1 + 0.15 * thin))
			local w = 6 * fs * (1 - 0.65 * thin)
			local base = g.pos
			-- (see-through enough that the fighter stays a dark figure inside it)
			place(
				funnel,
				CFrame.new(base + UP * h * 0.5) * CFrame.Angles(0, e * 3, 0),
				Vector3.new(w * 1.6, h, w * 1.6),
				0.7 + 0.3 * thin,
				ORANGE:Lerp(AMBER, thin)
			)
			place(
				helix,
				CFrame.new(base + UP * h * 0.47) * CFrame.Angles(0, -e * 5, 0),
				Vector3.new(w * 0.75, h * 0.92, w * 0.75),
				0.15 + 0.85 * thin,
				GOLD:Lerp(ORANGE, thin)
			)
			place(
				core,
				CFrame.new(base + UP * h * 0.5) * CFrame.Angles(0, 0, math.pi / 2),
				Vector3.new(h, w * 0.18 * (1 - thin), w * 0.18 * (1 - thin)),
				0.35 + 0.65 * math.max(thin, math.clamp((e - 0.25) / 0.6, 0, 0.7)),
				SUN:Lerp(GOLD, math.min(1, e * 3))
			)
			return
		end)
		-- tall tongues licking up round it (fainter on this viewer's side of the caster)
		local spots = circle(c, g.pos, 2.8 * fs, 7, 0.1)
		for i, at in spots do
			local near = nearSide(at, g.pos)
			local h = rnd(9, 14) * (1 - 0.5 * near)
			local name = FLAMES[(i % 3) + 1]
			kmesh(name, {
				cf = CFrame.new(at + UP * 1) * CFrame.Angles(0, math.random() * 6, 0),
				toCF = CFrame.new(at + UP * h * 0.5) * CFrame.Angles(0, math.random() * 6, 0),
				size = flameSize(name, 2, 1.3),
				toSize = flameSize(name, h, 1.25 - 0.4 * near),
				color = AMBER,
				toColor = CRIMSON,
				t = 0.4 + 0.4 * near,
				toT = 1,
				fadeAt = 0.45,
				life = rnd(0.9, 1.3),
				ease = "expo",
			})
		end
		-- fire streaming up the column
		every(c, 0.85, 0.025, function()
			local a = math.random() * math.pi * 2
			local p = g.pos
				+ Vector3.new(math.cos(a) * rnd(1, 3), rnd(0.5, 3), math.sin(a) * rnd(1, 3))
			puff(
				p,
				UP * rnd(26, 40) + Vector3.new(-math.sin(a), 0, math.cos(a)) * 5,
				rnd(1.3, 2.4),
				rnd(0.4, 0.9),
				rnd(0.5, 0.75),
				math.random() < 0.5,
				14
			)
			return
		end)
		-- the wings sweeping up and open out of the back, beating once, dissolving into feathers
		wings(c, {
			body = function()
				local rr = FX.rootOf(model)
				return if rr then rr.CFrame else nil
			end,
			shoulder = Vector3.new(0.45, 1.3, 0.55),
			span = 8,
			life = 1.15,
			open = 0.25,
			lift = 0.5,
			sweep = 0.12,
			pitch = -0.25,
			beatAt = 0.55,
			beatAmp = 0.55,
			dissolve = true,
		})
		tail(c, {
			body = function()
				local rr = FX.rootOf(model)
				return if rr then rr.CFrame else nil
			end,
			life = 1.15,
			open = 0.3,
			len = 6.5,
			count = 5,
			spread = 0.75,
			wave = 0.1,
		})
		-- the sun crown behind the head (not in the form: the bird is the spectacle there)
		if not formed(c) then
			sun(c, {
				at = function(): Vector3?
					local rr = FX.rootOf(model)
					return if rr then rr.Position + UP * 3.6 + rr.CFrame.LookVector * 1.8 else nil
				end,
				-- (a sun behind the head, standing up facing the camera: the head dark against it. Level and 7 studs
				-- up, it was a giant donut over the screen)
				face = backFace(c, 0.15),
				r0 = 0.8,
				r1 = 3.4,
				grow = 0.28,
				life = 1.4,
				rays = 12,
				disc = true,
				spin = 1.2,
			})
		end
		-- feathers spiralling up round the caster
		local rising: { Piece } = {}
		type Riser = { p: Piece, a: number, r: number, v: number, len: number, shell: Piece? }
		local risers: { Riser } = {}
		for i = 1, ArtKit.n(c, 16, g.pos, 6) do
			local p = dmesh("ak_feather", {
				cf = CFrame.new(g.pos),
				size = Vector3.one * 0.1,
				color = GOLD,
				t = 0.05,
				toT = 0.05,
				life = 2.6,
			})
			if p then
				table.insert(rising, p)
				table.insert(risers, {
					p = p,
					a = i / 16 * math.pi * 2,
					r = rnd(2.4, 3.6) * fs,
					v = rnd(9, 14),
					len = rnd(1.6, 2.6),
					shell = nil,
				})
			end
		end
		drive(c, 1.6, rising, function(e)
			for _, f in risers do
				local a = f.a + e * 2.4
				local rr = f.r + e * 1.6
				local at = g.pos + Vector3.new(math.cos(a) * rr, 0.6 + f.v * e, math.sin(a) * rr)
				local tangent = Vector3.new(-math.sin(a), 0, math.cos(a))
				local dir = (UP * 1.2 + tangent).Unit
				local k = e / 1.6
				local near = nearSide(at, g.pos)
				place(
					f.p,
					ArtKit.blade(at, dir, toCam(at, -fwd)),
					Vector3.new(f.len * 0.3, f.len * (1 - 0.5 * k), f.len * 0.05),
					0.05 + 0.4 * near + (0.95 - 0.4 * near) * math.max(0, k - 0.55) / 0.45,
					GOLD:Lerp(ORANGE, math.min(1, k * 1.5)):Lerp(CRIMSON, math.max(0, k - 0.5) * 2)
				)
			end
			return
		end)
		-- the circle of flames left burning, and ash rising last
		burners(c, circle(c, g.pos, 4.4 * fs, 8), 2.4, 2.7, g.pos)
		cue(c, hitAt + 1.1, function()
			ash(c, g.pos + UP * 2, 3, 1.5)
		end)
		ArtKit.punch(c, r.Position, "heavy", GOLD)
	end)
end

-- ------------------------------------------------------------------ V: Phoenix Form (PactForms draws it)

local function phoenixForm(c: Ctx)
	local ok, forms =
		pcall(require, script.Parent.Parent:FindFirstChild("PactForms") :: ModuleScript)
	local pf: any = if ok then forms else nil
	if type(pf) == "table" and type(pf.transformCast) == "function" then
		local ran, err = pcall(pf.transformCast, c)
		if ran then
			return
		end
		warn("[Phoenix] PactForms.transformCast: " .. tostring(err))
	end
	-- a stand-in until PactForms draws the transformation: a gold charge and a flare on the change
	local form = c.model:GetAttribute("EB_Form")
	if type(form) == "string" and form ~= "" then
		return
	end
	local hitAt = c.spec.hitAt
	ArtKit.charge(
		c,
		{ color = GOLD, seconds = hitAt, strength = 1, dim = Color3.fromRGB(255, 170, 90) }
	)
	cue(c, hitAt, function()
		local r = ArtKit.root(c)
		if not r then
			return
		end
		flare(c, r.Position, 10, 0.6)
		groundRing(c, groundAt(c, r.Position), 2, 24, 0.7)
		burst(c, r.Position, 3, 18, UP, 20)
		ArtKit.punch(c, r.Position, "ultimate", GOLD)
	end)
end

-- ------------------------------------------------------------------ F: Ash Rise

local function ashRise(c: Ctx)
	local spec = c.spec
	local hitAt = spec.hitAt
	local raw = spec.raw
	local jump = if type(raw) == "table" and type(raw.jumpStuds) == "number"
		then raw.jumpStuds
		else 45
	local glide = ArtKit.ride(spec)
	local grav = math.max(workspace.Gravity, 1)
	local speed = math.sqrt(2 * grav * jump)
	local apex = hitAt + speed / grav
	local model = c.model
	ArtKit.charge(c, { color = GOLD, seconds = hitAt, strength = 0.55 })
	-- anticipation: a sun sigil closing round the feet, flame tongues rising round it, sparks drawn down, heat shimmer
	cue(c, 0, function()
		local r = ArtKit.root(c)
		if not r or not ArtKit.seen(c, r.Position) then
			return
		end
		local g = groundAt(c, r.Position)
		local life = math.max(0.12, hitAt)
		groundRing(c, g, 5.5, 2, life + 0.05, "in")
		groundRing(c, g, 4.2, 1.4, life + 0.05, "in", 0.05)
		for i, at in circle(c, g.pos, 2.6, 6, 0.1) do
			local near = nearSide(at, g.pos)
			local name = FLAMES[(i % 3) + 1]
			kmesh(name, {
				cf = CFrame.new(at + UP * 0.4),
				toCF = CFrame.new(at + UP * 1.5),
				size = flameSize(name, 0.8, 1.2),
				toSize = flameSize(name, 3 * (1 - 0.4 * near), 1.2),
				color = GOLD,
				toColor = ORANGE,
				t = 0.1 + 0.35 * near,
				toT = 0.5,
				life = life + 0.05,
				ease = "out",
			})
		end
		every(c, life, 0.03, function()
			local from = g.pos + Vector3.new(rnd(-3, 3), rnd(2, 4), rnd(-3, 3))
			VolumeFX.puff({
				at = from,
				vel = (g.pos - from) * 4,
				size = 0.4,
				toSize = 0.1,
				life = 0.22,
				colors = EMBER,
				alpha = { 0.05, 0.2, 0.8 },
				drag = 0.6,
				minor = true,
			})
			return
		end)
	end)
	-- the launch: the geyser stretched from the ground up to the rising body, the ground blast
	cue(c, hitAt, function()
		local r = ArtKit.root(c)
		if not r then
			return
		end
		local g = groundAt(c, r.Position)
		if ArtKit.seen(c, g.pos) then
			flare(c, g.pos + UP * 1, 6, 0.45)
			flameRing(c, g.pos, 1.5, 12, 14, 2.6, 0.7)
			if not formed(c) then
				orbit(c, function(): CFrame?
					local rr = FX.rootOf(model)
					return if rr then rr.CFrame else nil
				end, 3, 2.2, 0.8)
			end
			groundRing(c, g, 2, 17, 0.6)
			scorch(c, g, 5, 2.8, true)
			burners(c, circle(c, g.pos, 3.6, 8), 2, 2.4, g.pos)
			featherBurst(c, g.pos + UP * 1.5, backFace(c, 0.3), 12, 1, 6, 2.2, 0.9)
			for i = 0, 3 do
				cue(c, hitAt + 0.25 + i * 0.25, function()
					ash(c, g.pos + UP * (2 + i * 3), 2, 1.5)
				end)
			end
		end
		local column: { Piece } = {}
		local shell = dmesh("ak_funnel", {
			cf = CFrame.new(g.pos),
			size = Vector3.one,
			color = ORANGE,
			t = 0.35,
			toT = 0.35,
			life = 2.4,
		})
		local core = dmesh("cylinder", {
			cf = CFrame.new(g.pos),
			size = Vector3.one,
			color = GOLD,
			t = 0.1,
			toT = 0.1,
			life = 2.4,
		})
		local helix = dmesh("ak_helix", {
			cf = CFrame.new(g.pos),
			size = Vector3.one,
			color = GOLD,
			t = 0.15,
			toT = 0.15,
			life = 2.4,
		})
		for _, p in { shell, core, helix } do
			if p then
				table.insert(column, p :: Piece)
			end
		end
		local base = g.pos
		local x0 = r.Position
		local hold = speed / grav -- the climb (about 0.68 s)
		local top = 0
		drive(c, hold + 0.6, column, function(e)
			local rr = FX.rootOf(model)
			local at = if rr then rr.Position else x0
			-- where the body ought to be on the leap (the review holds it still; everyone sees the same column)
			local climb =
				math.min(jump, speed * math.min(e, hold) - 0.5 * grav * math.min(e, hold) ^ 2)
			local h = math.max(2, math.max(climb, at.Y - base.Y - 1.5))
			if e < hold then
				top = h
			end
			local let = math.clamp((e - hold) / 0.6, 0, 1)
			local foot = Vector3.new(at.X, base.Y, at.Z):Lerp(base, 0.5)
			local hh = top * (1 - 0.35 * let)
			local mid = foot + UP * (top - hh * 0.5)
			local w = (3.6 + 1.2 * math.sin(e * 20)) * (1 - 0.6 * let)
			-- (the funnel upside down: narrow at the body, flaring out over the ground, a rocket's plume)
			place(
				shell,
				CFrame.new(mid) * CFrame.Angles(0, e * 6, 0) * CFrame.Angles(math.pi, 0, 0),
				Vector3.new(w * 1.9, hh, w * 1.9),
				0.5 + 0.5 * let,
				ORANGE:Lerp(CRIMSON, let)
			)
			-- (a thin white-gold heart: at 1.5 studs and opaque, the column read as a solid yellow pole)
			place(
				core,
				CFrame.new(mid) * CFrame.Angles(0, 0, math.pi / 2),
				Vector3.new(hh, w * 0.2, w * 0.2),
				0.3 + 0.7 * let,
				SUN:Lerp(GOLD, 0.4 + 0.6 * let)
			)
			place(
				helix,
				CFrame.new(mid) * CFrame.Angles(0, -e * 9, 0),
				Vector3.new(w * 0.95, hh, w * 0.95),
				0.22 + 0.78 * let,
				GOLD:Lerp(CRIMSON, let)
			)
			return
		end)
		every(c, hold + 0.2, 0.02, function(e)
			local rr = FX.rootOf(model)
			local at = if rr then rr.Position else x0
			local climb =
				math.min(jump, speed * math.min(e, hold) - 0.5 * grav * math.min(e, hold) ^ 2)
			local y = base.Y + math.random() * math.max(2, climb)
			local p = Vector3.new(at.X, y, at.Z) + VolumeFX.dir() * 1.4
			puff(
				p,
				UP * rnd(10, 20) + VolumeFX.dir() * 3,
				rnd(1.4, 2.4),
				rnd(0.4, 0.8),
				rnd(0.4, 0.65),
				math.random() < 0.5,
				10
			)
			return
		end)
		ArtKit.punch(c, g.pos, "heavy", GOLD)
	end)
	-- the apex: the wings burst open, a ring of feathers, a ring racing out at the body's height, the crest behind
	cue(c, apex, function()
		local r = ArtKit.root(c)
		if not r then
			return
		end
		local body = function(): CFrame?
			local rr = FX.rootOf(model)
			return if rr then rr.CFrame else nil
		end
		local back = r.Position + UP * 1.3 + r.CFrame.LookVector * -0.6
		flare(c, back, 4.5, 0.45)
		featherBurst(c, back, backFace(c, 0.4), 12, 1.2, 7, 2.4, 1)
		ringOut(c, back, backFace(c, 0.35), 2, 13, 0.55)
		wings(c, {
			body = body,
			shoulder = Vector3.new(0.45, 1.2, 0.55),
			span = 7.5,
			life = glide,
			open = 0.22,
			lift = 0.38,
			sweep = 0.2,
			pitch = -0.5,
			beat = 0.7,
			beatAmp = 0.42,
			dissolve = true,
			shed = true,
		})
		tail(c, {
			body = body,
			life = glide,
			open = 0.3,
			len = 5,
			count = 3,
			spread = 0.5,
			wave = 0.22,
		})
		sun(c, {
			at = function(): Vector3?
				local rr = FX.rootOf(model)
				if formed(c) then
					return nil -- (the creature has its own crest)
				end
				return if rr then rr.Position + UP * 1.6 + rr.CFrame.LookVector * -0.9 else nil
			end,
			face = backFace(c, 0.35),
			r0 = 0.6,
			r1 = 1.9,
			grow = 0.2,
			life = glide,
			rays = 8,
			disc = false,
			spin = 1.4,
			strength = 0.55,
		})
		-- fire trailing the body through the glide
		every(c, glide, 0.05, function()
			local rr = FX.rootOf(model)
			if not rr then
				return false
			end
			local p = rr.Position - rr.CFrame.LookVector * 0.8 + UP * 0.6
			puff(
				p + VolumeFX.dir() * 0.5,
				-rr.CFrame.LookVector * 4 + UP * 1,
				rnd(0.9, 1.4),
				0.3,
				rnd(0.35, 0.5),
				true,
				4
			)
			return
		end)
		ArtKit.punch(c, r.Position, "skill", GOLD)
	end)
end

-- ------------------------------------------------------------------ the module's entry points

function Phoenix.cast(c: Ctx)
	local id = c.spec.id
	local ok, err = tryCall(function()
		if id == "phoenix_talon" then
			phoenixTalon(c)
		elseif id == "flame_feather" then
			flameFeather(c)
		elseif id == "rebirth_flame" then
			rebirthFlame(c)
		elseif id == "phoenix_form" then
			phoenixForm(c)
		elseif id == "ash_rise" then
			ashRise(c)
		end
	end)
	if not ok then
		warn("[Phoenix] " .. tostring(id) .. ": " .. tostring(err))
	end
end

-- A context for drawing outside a cast (a flight, a server effect, a hit): drawn as `model`'s owner's.
local function loose(model: Instance?, at: Vector3, mine: boolean): Ctx
	return {
		model = (model or workspace) :: any,
		spec = {} :: any,
		dir = Vector3.new(0, 0, -1),
		point = at,
		late = 0,
		mine = mine,
		pal = T.PALETTES.phoenix,
	}
end

Phoenix.flies = { flame_feather = true }

-- Flame Feather's shot on its carrier `p` (CombatFX moves it, its -Z along the flight): one great burning feather
-- flying face-on to the camera behind (its face turned back along the flight, tip up), rocking as it goes, a wake of fire
-- rings racing off it, a trail of fire that grows in after the throw, burning barbs shed off it. It bursts into a fan
-- of fire where it lands.
function Phoenix.flight(
	move: string,
	d: number,
	p: BasePart,
	_pal: T.Palette,
	mine: boolean,
	_others: boolean
): ((Vector3, boolean?, number?) -> (), () -> ())
	local c = loose(p, p.Position, mine)
	local alive = true
	local len = math.clamp(d * 1.2, 6, 7.5)
	local w = len * 0.36
	local pieces: { Piece } = {}
	local heart = dmesh(
		"ak_feather",
		{ cf = p.CFrame, size = Vector3.one * 0.1, color = GOLD, t = 0.03, toT = 0.03, life = 30 }
	)
	local shell = dmesh("ak_feather", {
		cf = p.CFrame,
		size = Vector3.one * 0.1,
		color = CRIMSON,
		t = 0.45,
		toT = 0.45,
		life = 30,
	})
	local glow = dmesh(
		"ball",
		{ cf = p.CFrame, size = Vector3.one * 0.1, color = ORANGE, t = 0.72, toT = 0.72, life = 30 }
	)
	for _, q in { heart, shell, glow } do
		if q then
			table.insert(pieces, q :: Piece)
		end
	end
	local nextRing, nextBarb, nextPuff, nextCoil = 0.05, 0.08, 0, 0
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
			local grow = 0.4 + 0.6 * math.min(1, e / 0.08)
			local rock = CFrame.Angles(0.12 * math.sin(e * 5), 0, 0.42 * math.sin(e * 7))
			local body = cf * rock
			local l = len * grow
			-- (its shell and glow sit behind it, away from the camera behind the thrower)
			place(heart, body, Vector3.new(w * grow, l, w * 0.16 * grow), 0.03)
			place(
				shell,
				body * CFrame.new(0, 0, -0.12),
				Vector3.new(w * 1.25 * grow, l * 1.08, w * 0.1 * grow),
				0.5,
				ORANGE
			)
			place(glow, cf * CFrame.new(0, 0, -0.4), Vector3.one * l * 0.9, 0.72)
			if FX.detail(cf.Position, mine) <= 0 then
				return
			end
			local back = cf.LookVector * -1
			local grown = math.clamp((e - 0.06) / 0.12, 0, 1)
			-- two coils of fire winding round its path (spirals read from behind where a straight trail hides)
			if e >= nextCoil and grown > 0 then
				nextCoil = e + 0.016 / math.max(FX.quality(), 0.35)
				for k = 0, 1 do
					local a = e * 16 + k * math.pi
					local off = (cf.RightVector * math.cos(a) + cf.UpVector * math.sin(a))
						* (1.8 * grown)
					VolumeFX.puff({
						at = cf.Position + off + back * 0.3,
						vel = back * 3,
						size = 0.85 * grown,
						toSize = 0.2,
						life = 0.38,
						colors = FIRE,
						alpha = FIRE_A,
						drag = 2,
						minor = true,
					})
				end
			end
			if e >= nextPuff then
				nextPuff = e + 0.018 / math.max(FX.quality(), 0.35)
				if grown > 0 then
					puff(
						cf.Position + back * 0.6 + VolumeFX.dir() * 0.4,
						back * rnd(4, 9) + VolumeFX.dir() * 2,
						rnd(1.2, 2) * grown,
						0.3,
						rnd(0.3, 0.42),
						true,
						6
					)
				end
			end
			if e >= nextRing then
				nextRing = e + 0.07
				ArtKit.ring(c, {
					at = cf.Position + back * 0.4,
					up = cf.LookVector,
					r0 = 1.4,
					r1 = 4.6,
					life = 0.36,
					color = GOLD,
					toColor = CRIMSON,
					height = 0.5,
					t0 = 0.12,
				})
			end
			if e >= nextBarb then
				nextBarb = e + 0.08 / math.max(FX.quality(), 0.35)
				local side = cf.RightVector * (if math.random() < 0.5 then 1 else -1)
				fling(
					cf.Position + side * w * 0.5,
					(side + UP * 0.7 + back * 0.4).Unit,
					rnd(1.5, 3),
					rnd(0.9, 1.3),
					rnd(0.45, 0.6),
					back
				)
			end
		end)
		if not ok then
			warn("[Phoenix] flight: " .. tostring(err))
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
			local face = toCam(at, UP)
			flare(c, at, math.max(6, d * 1.1), 0.45)
			featherBurst(c, at, face, 12, 1.2, 7.5, 2.8, 0.9)
			burst(c, at, 2.2, 16, nil, 16)
			local g = groundAt(c, at)
			if g.hit and (at - g.pos).Magnitude < 9 then
				groundRing(c, g, 1, 10, 0.5)
				scorch(c, g, 3.5, 2.4, true)
				burners(c, circle(c, g.pos, 1.6, 3), 1.4, 1.8)
			end
			ArtKit.punch(c, at, "skill", GOLD)
		end)
		FX.others = prev
		if not ok then
			warn("[Phoenix] " .. move .. " impact: " .. tostring(err))
		end
	end,
		stop
end

-- The server's effects for a Phoenix fighter: the heal (Rebirth Flame) and the Pact form's change (PactForms).
function Phoenix.effect(id: string, at: Vector3, target: Instance?): boolean
	if id == "transform" or id == "form_end" then
		local ok, forms =
			pcall(require, script.Parent.Parent:FindFirstChild("PactForms") :: ModuleScript)
		local pf: any = if ok then forms else nil
		if type(pf) == "table" and type(pf.formEffect) == "function" then
			local ran, res = pcall(pf.formEffect, id, at, target)
			if ran then
				return res == true
			end
			warn("[Phoenix] PactForms.formEffect: " .. tostring(res))
		end
		-- a stand-in until PactForms draws the change: a flare
		local mine = FX.isMine(target)
		local prev = FX.others
		FX.others = not mine
		flare(loose(target, at, mine), at, if id == "transform" then 8 else 5, 0.5)
		FX.others = prev
		return true
	end
	if id ~= "heal" then
		return false
	end
	-- the heal lands: gold motes rush into the body, a sun ring swells round the chest, sparks rise off it
	local model: Model? = if target and target:IsA("Model") then target else nil
	local mine = FX.isMine(model)
	local r = FX.rootOf(model)
	local p = if r then r.Position else at
	if FX.detail(p, mine) <= 0 then
		return true
	end
	local c = loose(model, p, mine)
	local prev = FX.others
	FX.others = not mine
	local ok, err = tryCall(function()
		for _ = 1, ArtKit.n(c, 14, p, 5) do
			local from = p + VolumeFX.dir() * rnd(4.5, 6.5)
			VolumeFX.puff({
				at = from,
				vel = (p - from) * 4,
				size = rnd(0.5, 0.8),
				toSize = 0.15,
				life = 0.25,
				colors = { GOLD, ORANGE },
				alpha = { 0.05, 0.4 },
				drag = 0.5,
			})
		end
		cue(c, 0.22, function()
			local rr = FX.rootOf(model)
			local at2 = if rr then rr.Position + UP * 0.6 else p
			for k = 0, 1 do
				kmesh("ak_torus", {
					cf = CFrame.new(at2 - UP * 0.8) * CFrame.Angles(k * 0.5, 0, k * 0.3),
					toCF = CFrame.new(at2 + UP * 1.6) * CFrame.Angles(k * 0.5, 0, k * 0.3),
					size = Vector3.new(2, 0.3, 2),
					toSize = Vector3.new(7, 0.2, 7),
					color = GOLD,
					toColor = ORANGE,
					t = 0.1,
					toT = 1,
					fadeAt = 0.35,
					life = 0.65,
					ease = "out",
					spin = 4,
				})
			end
			flare(c, at2, 3.5, 0.35)
			if model then
				every(c, 1, 0.04, function()
					local r2 = FX.rootOf(model)
					if not r2 then
						return false
					end
					ember(
						r2.Position + Vector3.new(rnd(-1, 1), rnd(-2, 1.5), rnd(-1, 1)),
						Vector3.new(0, rnd(5, 9), 0),
						0.3
					)
					return
				end)
			end
		end)
	end)
	FX.others = prev
	if not ok then
		warn("[Phoenix] heal: " .. tostring(err))
	end
	return true
end

-- A hit a Phoenix move landed on `victim`: the phoenix brand catches on the body, sized by the tier.
function Phoenix.hit(victim: Model, _spec: Spec?, at: Vector3, mine: boolean, tier: string)
	if FX.detail(at, mine) <= 0 then
		return
	end
	local c = loose(victim, at, mine)
	local prev = FX.others
	FX.others = not mine
	local ok, err = tryCall(function()
		local face = toCam(at, UP)
		local heavy = tier == "heavy" or tier == "finisher" or tier == "ultimate"
		-- (the quick check: a hit 12 studs ahead is 22 from the camera; at 2 to 3.5 studs it read as a spark)
		local size = if tier == "ultimate"
			then 8
			elseif tier == "finisher" then 6
			elseif heavy then 4.6
			else 3
		flare(c, at, size, if heavy then 0.45 else 0.32)
		local cam = workspace.CurrentCamera
		local fromDir = if cam then (at - cam.CFrame.Position) else Vector3.new(0, 0, -1)
		local side = square(fromDir)
		for _ = 1, ArtKit.n(c, if heavy then 7 else 4, at, 2) do
			fling(
				at,
				(VolumeFX.dir(0.5) + fromDir.Unit * 0.5).Unit,
				rnd(2.5, 5),
				rnd(1.6, 2.3),
				rnd(0.5, 0.8),
				face
			)
		end
		burst(c, at, if heavy then 2.2 else 1.5, if heavy then 12 else 7, UP, 12)
		-- fire licking up off the body
		for k = 1, ArtKit.n(c, if heavy then 5 else 3, at, 2) do
			puff(
				at + VolumeFX.dir() * 0.6,
				UP * rnd(10, 18) + VolumeFX.dir() * 2,
				rnd(1.2, 1.9),
				rnd(0.4, 0.8),
				rnd(0.45, 0.7),
				k > 3,
				10
			)
		end
		if heavy then
			rake(c, at + face * 0.8, (side + UP * 0.8), face, 5.2, 0.55, 0.65, 0.42, 4)
			ArtKit.ring(c, {
				at = at,
				r0 = 1.2,
				r1 = 5.5,
				life = 0.42,
				color = GOLD,
				toColor = CRIMSON,
				height = 0.5,
				t0 = 0.1,
			})
			-- the victim burns a moment: flame tongues riding the body
			local root = FX.rootOf(victim)
			if root then
				local life = if tier == "ultimate" then 2 else 1.2
				for k = 1, 3 do
					local off = CFrame.new(rnd(-0.6, 0.6), rnd(-1.2, 1), rnd(-0.4, 0.4))
					kmesh(FLAMES[k], {
						cf = off * CFrame.new(0, 0.2, 0),
						toCF = off * CFrame.new(0, 0.9, 0),
						size = flameSize(FLAMES[k], 0.8, 1.2),
						toSize = flameSize(FLAMES[k], 2.2, 1.2),
						color = GOLD,
						toColor = CRIMSON,
						t = 0.1,
						toT = 1,
						fadeAt = 0.55,
						life = life * rnd(0.8, 1.1),
						ease = "out",
						follow = root,
					})
				end
				every(c, life, 0.07, function()
					local rr = FX.rootOf(victim)
					if not rr then
						return false
					end
					ember(rr.Position + Vector3.new(rnd(-0.8, 0.8), rnd(-1.5, 1.5), rnd(-0.8, 0.8)))
					return
				end)
			end
		end
		if tier == "finisher" or tier == "ultimate" then
			featherBurst(
				c,
				at,
				face,
				if tier == "ultimate" then 16 else 10,
				0.8,
				if tier == "ultimate" then 7 else 5,
				2,
				0.8
			)
			local g = groundAt(c, at)
			if g.hit and (at - g.pos).Magnitude < 8 then
				scorch(c, g, if tier == "ultimate" then 4 else 2.6, 2.2, tier == "ultimate")
				if tier == "ultimate" then
					groundRing(c, g, 2, 11, 0.55)
					kmesh("ak_funnel", {
						cf = CFrame.new(g.pos + UP * 2),
						toCF = CFrame.new(g.pos + UP * 5),
						size = Vector3.new(2, 4, 2),
						toSize = Vector3.new(4.5, 10, 4.5),
						color = ORANGE,
						toColor = CRIMSON,
						t = 0.35,
						toT = 1,
						fadeAt = 0.4,
						life = 0.8,
						ease = "expo",
						spin = 5,
					})
				end
			end
		end
		if mine and heavy then
			FX.shake(if tier == "ultimate" then 0.8 elseif tier == "finisher" then 0.55 else 0.35)
		end
	end)
	FX.others = prev
	if not ok then
		warn("[Phoenix] hit: " .. tostring(err))
	end
end

return Phoenix
