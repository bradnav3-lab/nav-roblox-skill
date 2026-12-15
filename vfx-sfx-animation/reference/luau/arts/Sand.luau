--!strict
-- Sand (earth, Phase Art): rebuilt on 2026-12-04 (the user: "also do sand aswell that one is lacking and not that
-- good"; asked what was lacking: its effects weak or small, its sounds, its animations, all of it). The concept and
-- every move's beats are in docs/arts/sand.md. The module this replaces (2026-11-10) is kept outside the game in
-- archive/old_art_effects/Sand_2026-11-10.luau: in the game it read as soft brown smudges, its shapes lost in haze.
--
-- The desert as a weapon, drawn hard and sunlit this time. Sand is heavy, bright and solid: it is thrown in lumps
-- that arc and land, it rolls in thick round billows with gold tops and umber undersides, it piles into dunes, and
-- the sun glints off it. It never burns and never comes from the sky.
--   lumps    solid Sand-material bodies thrown, poured and whipped (VolumeFX, opaque): they fall under gravity
--   billows  the Art kit's cumulus in opaque Sand material, gold above and umber beneath: the body of a blast, the
--            storm's wall
--   dunes    mounds heaved up and left on the ground for seconds
--   glints   tiny pale-gold sparks of sunlight on the grains, a thin gold ring on the hard beats
--   soft     a little warm dust only, low and short (the old module drowned in it)
-- Motion: lash, roar, pour, pile, settle.
--
-- Drawn as the caster's (cue, tickers), on effect time only, far casts skipped (ArtKit.seen/n).

local ArtKit = require(script.Parent.Parent.ArtKit)
local ArtTools = require(script.Parent.Parent.ArtTools)
local ArtsRegistry = require(script.Parent.Parent.ArtsRegistry)
local FX = require(script.Parent.Parent.FX)
local T = require(script.Parent.Parent.FXTemplates)
local VolumeFX = require(script.Parent.Parent.VolumeFX)
local WaterFX = require(script.Parent.Parent.WaterFX)

type Ctx = ArtKit.Ctx
type Spec = ArtKit.Spec

-- ------------------------------------------------------------------ Sand's palette

local SUN = Color3.fromHex("#FFF2C4") -- a glint
local GOLD = Color3.fromHex("#F4C768") -- sunlit sand
local OCHRE = Color3.fromHex("#D69A3E")
local SIENNA = Color3.fromHex("#A8642C")
local UMBER = Color3.fromHex("#6A4222") -- the shaded underside
local DUST = Color3.fromRGB(232, 196, 136)
local SANDSTONE = Color3.fromRGB(176, 128, 84)
local DIM = Color3.fromRGB(255, 196, 120)

local PAL: ArtKit.Palette = { core = GOLD, mid = OCHRE, edge = UMBER }

local NEON = Enum.Material.Neon
local GLASS = Enum.Material.Glass
local SAND = Enum.Material.Sand
local UP = Vector3.yAxis
local TAU = math.pi * 2

local rnd = ArtTools.rnd
local kit = ArtTools.kit("Sand")
local guard, cue, tick, every = kit.guard, kit.cue, kit.tick, kit.every
local groundAt = ArtTools.groundAt

local function ss(k: number): number
	local x = math.clamp(k, 0, 1)
	return x * x * (3 - 2 * x)
end

local TONES = { GOLD, OCHRE, OCHRE, SIENNA }

-- ------------------------------------------------------------------ pieces

-- A lump of sand: solid, thrown, falling. It shrinks away to nothing at the end of its life (it never fades).
local function lump(
	at: Vector3,
	vel: Vector3,
	size: number,
	life: number,
	grav: number?,
	minor: boolean?
): boolean
	local tone = TONES[math.random(1, #TONES)]
	return VolumeFX.puff({
		at = at,
		vel = vel,
		size = size,
		toSize = size * 0.15,
		life = life,
		colors = { tone, tone:Lerp(UMBER, 0.35) },
		alpha = { 0, 0, 0, 0.4 },
		material = SAND,
		rise = -(grav or 70),
		drag = 0.6,
		minor = minor,
	})
end

-- A glint of sun on the grains.
local function glint(at: Vector3, size: number?)
	VolumeFX.puff({
		at = at,
		vel = VolumeFX.dir() * 2,
		size = size or rnd(0.25, 0.45),
		toSize = 0.05,
		life = rnd(0.18, 0.34),
		colors = { SUN, GOLD },
		alpha = { 0, 0.4 },
		minor = true,
	})
end

local function glints(c: Ctx, at: Vector3, r: number, count: number)
	for _ = 1, ArtKit.n(c, count, at, 2) do
		glint(at + VolumeFX.dir() * r * rnd(0.2, 1))
	end
end

-- Real grains thrown out: they land and lie there.
local function grains(
	c: Ctx,
	at: Vector3,
	dir: Vector3,
	speed: number,
	count: number,
	size: number?
)
	if not ArtKit.seen(c, at) or not WaterFX.earthOn() then
		return
	end
	WaterFX.rocks({
		at = at,
		dir = dir,
		speed = speed,
		count = ArtKit.n(c, count, at, 1),
		size = size or 0.32,
		spread = 0.8,
		color = OCHRE,
		material = SAND,
		ignore = c.model,
		rest = 1.2,
		minor = true,
	})
end

local function haze(c: Ctx, at: Vector3, count: number, scale: number)
	ArtKit.sheet(c, at, T.dustSoft, count, DUST, scale * 0.7)
end

-- A line of blown sand: a thin gold streak racing along `dir`.
local function streak(c: Ctx, from: Vector3, dir: Vector3, len: number, w: number, life: number)
	if not ArtKit.seen(c, from) then
		return
	end
	local l = len * rnd(0.35, 0.6)
	FX.mesh("cylinder", {
		cf = ArtKit.alongX(from + dir * l * 0.5, dir),
		toCF = ArtKit.alongX(from + dir * (len - l * 0.3), dir),
		size = Vector3.new(l * 0.4, w, w),
		toSize = Vector3.new(l, w * 0.4, w * 0.4),
		color = SUN,
		toColor = GOLD,
		material = NEON,
		t = 0.2,
		toT = 1,
		fadeAt = 0.4,
		life = life,
		ease = "out",
	})
end

-- The light of a hard beat: a thin gold ring (small ones only: a wide one lies on the ground like paint) and the
-- hot air bent behind it.
local function flash(c: Ctx, at: Vector3, r0: number, r1: number, life: number, up: Vector3?)
	if r1 <= 8 then
		ArtKit.ring(c, {
			at = at,
			up = up,
			r0 = r0,
			r1 = r1,
			life = life,
			color = SUN,
			toColor = GOLD,
			height = math.max(0.25, r1 * 0.03),
			t0 = 0.35,
		})
	end
	ArtKit.ring(c, {
		at = at,
		up = up,
		r0 = r0,
		r1 = r1 * 1.2,
		life = life * 1.15,
		color = Color3.fromRGB(255, 226, 170),
		material = GLASS,
		height = math.max(0.7, r1 * 0.1),
		t0 = 0.5,
		fat = true,
	})
end

type BillowOpts = {
	delay: number?,
	drift: Vector3?, -- how far it rolls over its life
	tone: number?, -- 0 gold (sunlit) .. 1 umber (the shaded foot)
}

-- One lobe of a billow: a cumulus piece that swells up fast, tumbles as it rolls along `drift` and sinks away.
local function lobe(
	at: Vector3,
	size: number,
	life: number,
	tone: number,
	drift: Vector3,
	delay: number?
)
	local name = if ArtKit.has("ak_cloud") then "ak_cloud" else "ball"
	local color = GOLD:Lerp(OCHRE, math.min(1, tone * 2))
		:Lerp(SIENNA, math.max(0, tone * 2 - 1) * 0.8)
	-- any way up, and it turns over as it rolls: one cloud laid flat the same way every time read as a loaf
	local rot = CFrame.Angles(rnd(0, TAU), rnd(0, TAU), rnd(0, TAU))
	local axis = drift:Cross(UP)
	axis = if axis.Magnitude > 1e-3 then axis.Unit else Vector3.xAxis
	local roll = rnd(0.5, 1.1)
	local tall = rnd(0.82, 1)
	local function cf(k: number, lift: number): CFrame
		return CFrame.new(at + drift * k + UP * lift) * CFrame.fromAxisAngle(axis, -roll * k) * rot
	end
	ArtTools.staged(name, {
		cf = cf(0, 0),
		size = Vector3.new(size, size * tall, size) * 0.3,
		color = color,
		material = SAND,
		delay = delay,
		stages = {
			{
				life = life * 0.25,
				toCF = cf(0.35, size * 0.1),
				toSize = Vector3.new(size, size * tall, size),
				t = 0,
				toT = 0,
				ease = "back",
			},
			{
				life = life * 0.4,
				toCF = cf(0.8, size * 0.16),
				toSize = Vector3.new(size, size * tall, size) * 1.12,
				toColor = color:Lerp(OCHRE, 0.3),
				t = 0,
				toT = 0,
				ease = "sine",
			},
			{
				life = life * 0.35,
				toCF = cf(1, -size * 0.1),
				toSize = Vector3.new(size, size * tall, size) * 0.3,
				toColor = color:Lerp(SIENNA, 0.4),
				t = 0,
				toT = 0.35,
				fadeAt = 0.7,
				ease = "in",
			},
		},
	})
end

-- A billow of sand: a thick cloud of it, solid, that swells up fast, rolls and sinks away. It is a heap of lumps,
-- not one shape: a body with smaller lobes bulging out of its top and sides, gold above and darker beneath, each
-- tumbling its own way (a single big cloud read as a loaf of bread: review 2026-12-10).
local function billow(c: Ctx, at: Vector3, size: number, life: number, o: BillowOpts?)
	if not ArtKit.seen(c, at) then
		return
	end
	local opts: BillowOpts = o or {}
	local tone = opts.tone or rnd(0, 0.6)
	local drift = opts.drift or Vector3.zero
	lobe(at, size * 0.8, life, tone, drift, opts.delay)
	for _ = 1, ArtKit.n(c, if size >= 4 then 3 else 2, at, 1) do
		local dir = VolumeFX.dir(0.1)
		local s = size * rnd(0.4, 0.58)
		-- lobes on top catch the sun, the ones low on its sides are in its shade
		local shade = math.clamp(tone + 0.25 - dir.Y * 0.5, 0, 1)
		lobe(
			at + dir * size * rnd(0.3, 0.42),
			s,
			life * rnd(0.8, 1),
			shade,
			drift * rnd(0.85, 1.2) + dir * size * 0.18,
			(opts.delay or 0) + rnd(0, life * 0.1)
		)
	end
end

-- A dune heaved up at g and left there: it rises, lies for `hold` seconds and sinks back.
local function dune(
	c: Ctx,
	g: FX.Ground,
	size: number,
	hold: number,
	face: Vector3?,
	delay: number?
)
	if not ArtKit.seen(c, g.pos) or ArtTools.isWater(g) then
		return
	end
	local name = if ArtKit.has("ak_mound") then "ak_mound" else "dome"
	local f = face or Vector3.new(math.cos(rnd(0, TAU)), 0, math.sin(rnd(0, TAU)))
	local base = CFrame.lookAt(g.pos, g.pos + f)
	local h = size * rnd(0.26, 0.36)
	ArtTools.staged(name, {
		cf = base - UP * 0.2,
		size = Vector3.new(size * 0.5, 0.2, size * 0.5),
		color = if math.random() < 0.5 then GOLD else OCHRE,
		material = SAND,
		delay = delay,
		stages = {
			{
				life = 0.14,
				toCF = base + UP * h * 0.5,
				toSize = Vector3.new(size, h, size),
				t = 0,
				toT = 0,
				ease = "back",
			},
			{ life = hold, t = 0, toT = 0 },
			{
				life = 0.8,
				toCF = base - UP * 0.1,
				toSize = Vector3.new(size * 1.1, 0.1, size * 1.1),
				t = 0,
				toT = 0.5,
				fadeAt = 0.6,
				ease = "in",
			},
		},
	})
end

-- Sand blown up out of the ground at g: a column of lumps thrown `h` high that falls back, billows rolling out
-- round its foot, a dune left where it rose, grains and glints.
local function geyser(c: Ctx, g: FX.Ground, h: number, w: number, lean: Vector3?)
	if not ArtKit.seen(c, g.pos) then
		return
	end
	local grav = 70
	local dir = (UP + (lean or Vector3.zero)).Unit
	local count = ArtKit.n(c, math.floor(8 + h * 0.9), g.pos, 5)
	for i = 1, count do
		local u = i / count
		local speed = math.sqrt(2 * grav * h * (0.35 + 0.65 * u))
		local v = (dir + VolumeFX.dir() * 0.16).Unit * speed
		lump(
			g.pos + VolumeFX.dir() * w * 0.3 + UP * 0.4,
			v,
			w * rnd(0.45, 0.8) * (1.1 - 0.4 * u),
			2 * v.Y / grav * rnd(0.8, 1),
			grav
		)
	end
	for k = 1, ArtKit.n(c, 4, g.pos, 2) do
		local a = k / 4 * TAU + rnd(-0.4, 0.4)
		local out = Vector3.new(math.cos(a), 0, math.sin(a))
		billow(
			c,
			g.pos + out * w * 0.5,
			w * rnd(1.1, 1.6),
			rnd(0.6, 0.9),
			{ drift = out * w * 1.2, tone = rnd(0.3, 0.9) }
		)
	end
	dune(c, g, w * 2.2, 2.2)
	grains(c, g.pos + UP * 0.5, dir, 20 + h, math.floor(4 + w), 0.3)
	glints(c, g.pos + UP * h * 0.4, w + h * 0.3, math.floor(5 + h * 0.5))
	flash(c, g.pos + UP * 0.4, w * 0.3, w * 2, 0.3)
end

-- A burst of sand at `at` thrown along `dir`: lumps fanned out, a billow, grains, glints.
local function burst(c: Ctx, at: Vector3, dir: Vector3, r: number)
	if not ArtKit.seen(c, at) then
		return
	end
	for _ = 1, ArtKit.n(c, math.floor(7 + r * 2), at, 4) do
		local d = (dir + VolumeFX.dir() * 0.75).Unit
		lump(
			at + d * r * 0.2,
			d * r * rnd(5, 10) + UP * rnd(3, 9),
			r * rnd(0.28, 0.5),
			rnd(0.4, 0.7)
		)
	end
	billow(c, at, r * 1.5, 0.55, { drift = dir * r * 1.5, tone = rnd(0.1, 0.5) })
	grains(c, at, dir, 24, math.floor(4 + r), 0.3)
	glints(c, at, r, math.floor(4 + r * 2))
end

-- Sand poured along a moving path for `life`: lumps laid along path(e, u) every frame (u from 0 at its source to
-- 1 at its tip), each gone in a blink, so the whole reads as one flowing rope of sand that sheds as it goes.
local function stream(
	c: Ctx,
	life: number,
	path: (e: number, u: number) -> Vector3,
	width: (e: number) -> number,
	steps: number?
)
	local n = steps or 12
	tick(c, life, function(e)
		local w = width(e)
		for i = 0, n do
			local u = i / n
			local p = path(e, u)
			VolumeFX.puff({
				at = p,
				vel = Vector3.new(0, -2, 0),
				size = w * (1.05 - 0.6 * u),
				toSize = w * 0.3,
				life = 0.09,
				colors = { if i % 3 == 0 then GOLD else OCHRE },
				alpha = { 0, 0, 0.3 },
				material = SAND,
			})
		end
		if math.random() < 0.5 then
			local p = path(e, rnd(0.3, 1))
			lump(p, VolumeFX.dir() * 4, w * 0.35, 0.4, 50, true)
		end
		if math.random() < 0.6 then
			glint(path(e, rnd(0.2, 1)) + VolumeFX.dir() * w * 0.5)
		end
	end)
end

-- A body part wrapped in sand for `life`: lumps clinging and shedding, glints.
local function wrapped(c: Ctx, partName: string, size: number, life: number)
	every(c, life, 0.03, function()
		local p = ArtKit.part(c, partName)
		if not p or not ArtKit.seen(c, p.Position) then
			return
		end
		lump(
			p.Position + VolumeFX.dir() * size * 0.3,
			VolumeFX.dir() * 3,
			size * rnd(0.4, 0.7),
			0.16,
			30,
			true
		)
		if math.random() < 0.4 then
			glint(p.Position + VolumeFX.dir() * size * 0.5)
		end
	end)
end

-- Sand pulled up out of the ground into a moving body part: lumps that fly to it and vanish.
local function pullSand(c: Ctx, partName: string, life: number)
	local r = ArtKit.root(c)
	if not r then
		return
	end
	local g = groundAt(c, r.Position)
	every(c, life, 0.02, function()
		local target = ArtKit.hand(c, partName)
		if not ArtKit.seen(c, target) then
			return
		end
		local from = ArtKit.inDisc(g.pos, 4) + UP * 0.3
		local t = rnd(0.14, 0.22)
		VolumeFX.puff({
			at = from,
			vel = (target - from) / t,
			size = rnd(0.5, 0.9),
			toSize = 0.25,
			life = t,
			colors = { OCHRE, GOLD },
			alpha = { 0, 0, 0.2 },
			material = SAND,
			minor = true,
		})
	end)
	for i = 1, ArtKit.n(c, 3, g.pos, 2) do
		dune(c, groundAt(c, ArtKit.inDisc(g.pos, 3.5)), rnd(2.4, 3.4), life + 0.8, nil, i * 0.04)
	end
end

-- ------------------------------------------------------------------ Z: Sand Whip

-- A long whip of sand: drawn up the left arm, lashed left to right across the whole front (sand bursting out of the
-- ground along the arc), then brought over the head and down at the end of its reach.
local function sandWhip(c: Ctx)
	local spec = c.spec
	local times = ArtKit.pulses(spec)
	local t1 = times[1] or spec.hitAt
	local t3 = times[#times] or (t1 + 0.1)
	local L = math.max(spec.range, 10) + 1
	ArtKit.charge(c, { color = GOLD, seconds = t1, strength = 0.5 })
	cue(c, 0, function()
		pullSand(c, "LeftHand", t1)
		wrapped(c, "LeftHand", 2.2, t3 + 0.3)
	end)
	cue(c, t1 - 0.04, function()
		local r = ArtKit.root(c)
		if not r or not ArtKit.seen(c, r.Position) then
			return
		end
		local fwd, right = ArtKit.basis(c)
		local floor = groundAt(c, r.Position).pos.Y
		local sweep, lag, life = 0.16, 0.1, 0.34
		local a0, a1 = math.rad(-80), math.rad(80)
		stream(c, life, function(e, u)
			local from = ArtKit.hand(c, "LeftHand")
			local a = a0 + (a1 - a0) * ss((e - u * lag) / sweep)
			local dir = fwd * math.cos(a) + right * math.sin(a)
			local out = L * math.clamp(e / 0.07, 0.2, 1)
			local y = from.Y + (floor + 1.3 - from.Y) * u ^ 1.4 + math.sin(u * math.pi) * 1.5
			local p = from + dir * (u * out)
			return Vector3.new(p.X, y, p.Z)
		end, function(e)
			return 2.6 * math.clamp(e / 0.05, 0.3, 1)
		end, 14)
		for i, a in { math.rad(-45), 0, math.rad(45) } do
			FX.after(0.04 + 0.05 * i, function()
				guard("lash", function()
					local dir = fwd * math.cos(a) + right * math.sin(a)
					local g = groundAt(c, r.Position + dir * (L - 1))
					geyser(c, g, rnd(6, 8), 2.2, right * 0.5)
					streak(c, g.pos + UP * 1.5, (right + UP * 0.2).Unit, 10, 0.22, 0.24)
					if i == 2 then
						flash(c, g.pos + UP * 1.2, 1, 7, 0.3, -dir)
						ArtKit.punch(c, g.pos, "skill", GOLD)
					end
				end)
			end)
		end
	end)
	cue(c, t3, function()
		local r = ArtKit.root(c)
		if not r or not ArtKit.seen(c, r.Position) then
			return
		end
		local fwd, right = ArtKit.basis(c)
		local land = groundAt(c, r.Position + fwd * (L - 0.5))
		local slam = 0.2
		stream(c, slam + 0.12, function(e, u)
			local from = ArtKit.hand(c, "LeftHand")
			local k = ss((e - u * 0.05) / slam)
			local tip = land.pos
				+ right * (1 - k) * 9
				+ UP * (math.sin(k * math.pi) * 13 + (1 - k) * 4)
			local mid = (from + tip) / 2 + UP * (5 * math.sin(k * math.pi) + 2)
			local a = from:Lerp(mid, u)
			local b = mid:Lerp(tip, u)
			return a:Lerp(b, u)
		end, function(e)
			return 3 * math.clamp(e / 0.05, 0.4, 1)
		end, 14)
		FX.after(slam, function()
			guard("slam", function()
				geyser(c, land, 15, 4)
				for k = -1, 1, 2 do
					geyser(
						c,
						groundAt(c, land.pos + right * k * 4.5 - fwd * 1.5),
						rnd(8, 10),
						2.6,
						right * k * 0.3
					)
				end
				for i = 1, ArtKit.n(c, 6, land.pos, 3) do
					local a = i / 6 * TAU
					dune(
						c,
						groundAt(c, ArtKit.onCircle(land.pos, 6, a)),
						rnd(3.5, 5),
						2.6,
						Vector3.new(math.cos(a), 0, math.sin(a)),
						i * 0.02
					)
				end

				ArtKit.flare(c, land.pos + UP * 2, 3, GOLD, 0.14)
				ArtKit.punch(c, land.pos, "heavy", GOLD)
			end)
		end)
	end)
end

-- ------------------------------------------------------------------ X: Sandblast

-- Both hands throw a roaring cone of sand: lumps and gold lines blasted down it, thick billows rolling out along it,
-- and at its far end a wall of sand rearing up; the second hit drives it again, harder; dunes are left in a fan.
local function sandblast(c: Ctx)
	local spec = c.spec
	local times = ArtKit.pulses(spec)
	local t1 = times[1] or spec.hitAt
	local t2 = times[2] or (t1 + 0.2)
	local L = math.max(spec.range, 12)
	local half = math.rad(((spec.raw and (spec.raw :: any).angle) or 60) / 2)
	ArtKit.charge(c, { color = GOLD, seconds = t1, strength = 0.55 })
	cue(c, 0, function()
		pullSand(c, "RightHand", t1)
		wrapped(c, "RightHand", 2, t2 + 0.2)
		wrapped(c, "LeftHand", 2, t2 + 0.2)
	end)
	local function roar(strength: number)
		local r = ArtKit.root(c)
		if not r then
			return
		end
		local fwd, right = ArtKit.basis(c)
		local from = ArtKit.hands(c) + fwd * 0.8
		if not ArtKit.seen(c, from) then
			return
		end
		local feet = groundAt(c, r.Position)
		local function dirAt(a: number, pitch: number): Vector3
			return ArtTools.aimed(fwd, right, a, pitch)
		end
		-- the blast itself, for a fifth of a second
		every(c, 0.2, 0.012, function()
			for _ = 1, 3 do
				local d = dirAt(rnd(-half, half), rnd(-0.05, 0.3))
				lump(from, d * L * rnd(2.6, 4.2) * strength, rnd(0.9, 1.7), rnd(0.3, 0.45), 30)
			end
			streak(c, from, dirAt(rnd(-half, half), rnd(0, 0.25)), L * rnd(0.8, 1.2), 0.24, 0.22)
			glint(from + dirAt(rnd(-half, half), rnd(0, 0.3)) * rnd(2, L))
		end)
		-- billows rolling out along the cone, bigger the further they go
		for _ = 1, ArtKit.n(c, 9, from, 5) do
			local a = rnd(-half, half)
			local u = rnd(0.25, 0.85)
			local d = dirAt(a, 0)
			local at = feet.pos + d * L * u + UP * 0.5
			billow(c, at, (3 + 5 * u) * strength, rnd(0.6, 0.9), {
				delay = u * 0.1,
				drift = d * L * 0.3,
				tone = rnd(0.2, 0.8),
			})
		end
		-- the far end: a wall of sand rearing up across the cone (what the camera behind sees)
		local count = ArtKit.n(c, 5, from, 3)
		for i = 1, count do
			local a = -half + (i - 0.5) / count * 2 * half
			local d = dirAt(a, 0)
			local g = groundAt(c, feet.pos + d * L)
			FX.after(0.08 + rnd(0, 0.04), function()
				guard("far", function()
					geyser(c, g, rnd(9, 13) * strength, 3.2)
					billow(
						c,
						g.pos + UP * rnd(3, 6),
						rnd(6, 8) * strength,
						rnd(0.8, 1.1),
						{ drift = d * 4 + UP * 2, tone = rnd(0, 0.4) }
					)
				end)
			end)
		end
		flash(c, from + fwd * 2, 1, 6, 0.28, fwd)

		ArtKit.punch(c, from + fwd * 5, if strength > 1 then "heavy" else "skill", GOLD)
	end
	cue(c, t1, function()
		roar(1)
	end)
	cue(c, t2, function()
		roar(1.25)
		-- what is left: dunes in a fan
		local r = ArtKit.root(c)
		if not r then
			return
		end
		local fwd, right = ArtKit.basis(c)
		local feet = groundAt(c, r.Position)
		for i = 1, ArtKit.n(c, 8, feet.pos, 4) do
			local d = ArtTools.aimed(fwd, right, rnd(-half, half))
			dune(c, groundAt(c, feet.pos + d * rnd(5, L)), rnd(3.5, 6), 2.8, d, 0.15 + i * 0.03)
		end
	end)
end

-- ------------------------------------------------------------------ C: Quicksand Pit

-- The ground at the aimed spot turns to a whirlpool of sand: rippled rings turning, a dark eye, sand spiralling in
-- from the rim, dunes heaved up round it; it gulps on every hit, throwing sand up, then settles.
local function quicksandPit(c: Ctx)
	local spec = c.spec
	local times = ArtKit.pulses(spec)
	local t1 = times[1] or spec.hitAt
	local tEnd = times[#times] or (t1 + 0.4)
	local R = math.max(spec.radius or 12, 8)
	local center = ArtKit.center(c)
	local hold = (tEnd - t1) + 1.3
	ArtKit.charge(c, { color = GOLD, seconds = t1, strength = 0.5 })
	cue(c, 0, function()
		wrapped(c, "RightHand", 2, t1 + 0.2)
		local g = groundAt(c, center)
		if not ArtKit.seen(c, g.pos) then
			return
		end
		-- the ground there begins to shiver: grains hop, the first ripple spreads
		every(c, t1, 0.03, function()
			grains(c, ArtKit.inDisc(g.pos, R * 0.8) + UP * 0.3, UP, 10, 1, 0.28)
			glint(ArtKit.inDisc(g.pos, R * 0.8) + UP * 0.5)
		end)
	end)
	cue(c, t1, function()
		local g = groundAt(c, center)
		if not ArtKit.seen(c, g.pos) then
			return
		end
		local flat = FX.onGround(g, 0)
		-- the whirlpool: rippled rings of sand turning one inside the other, a dark eye in the middle
		local ripple = if ArtKit.has("ak_ripple") then "ak_ripple" else "ring"
		for i, s in
			{
				{ d = 2, color = OCHRE, spin = 2.2, y = 0.1 },
				{ d = 1.3, color = SIENNA, spin = -3.6, y = 0.22 },
				{ d = 0.7, color = UMBER, spin = 6, y = 0.34 },
			}
		do
			ArtTools.staged(ripple, {
				cf = flat + UP * s.y,
				size = Vector3.new(R * s.d * 0.2, 0.5, R * s.d * 0.2),
				color = s.color,
				material = SAND,
				spin = s.spin,
				delay = (i - 1) * 0.03,
				stages = {
					{
						life = 0.2,
						toSize = Vector3.new(R * s.d, 1.6, R * s.d),
						t = 0,
						toT = 0,
						ease = "out",
					},
					{ life = hold, t = 0, toT = 0 },
					{
						life = 0.7,
						toSize = Vector3.new(R * s.d, 0.1, R * s.d),
						toT = 0.6,
						ease = "in",
					},
				},
			})
		end
		if ArtKit.has("ak_funnel") then
			-- the eye: a funnel of sand turned upside down, sinking
			ArtTools.staged("ak_funnel", {
				cf = flat * CFrame.Angles(math.pi, 0, 0) + UP * 0.6,
				size = Vector3.new(R * 0.2, 1, R * 0.2),
				color = UMBER,
				material = SAND,
				spin = 9,
				stages = {
					{
						life = 0.25,
						toSize = Vector3.new(R * 0.7, 3, R * 0.7),
						t = 0,
						toT = 0,
						ease = "out",
					},
					{ life = hold, t = 0, toT = 0 },
					{ life = 0.5, toSize = Vector3.new(R * 0.3, 0.4, R * 0.3), toT = 0.6 },
				},
			})
		end
		-- dunes heaved up round its rim
		for i = 1, ArtKit.n(c, 10, g.pos, 5) do
			local a = i / 10 * TAU + rnd(-0.2, 0.2)
			local out = Vector3.new(math.cos(a), 0, math.sin(a))
			dune(
				c,
				groundAt(c, g.pos + out * R * rnd(1, 1.15)),
				rnd(4, 6.5),
				hold + 1.2,
				out,
				i * 0.015
			)
		end
		-- sand spiralling in from the rim for as long as it turns
		every(c, hold, 0.016, function(e)
			local a = e * 5 + rnd(0, TAU)
			local rr = R * rnd(0.5, 1)
			local out = Vector3.new(math.cos(a), 0, math.sin(a))
			local tan = Vector3.new(-out.Z, 0, out.X)
			lump(
				g.pos + out * rr + UP * 0.8,
				(tan * 1.2 - out) * rnd(10, 16) + UP * 3,
				rnd(0.8, 1.5),
				0.4,
				26
			)
			if math.random() < 0.5 then
				glint(g.pos + out * rr * rnd(0.3, 1) + UP)
			end
			if math.random() < 0.2 then
				streak(c, g.pos + out * rr + UP * 0.8, (tan - out * 0.6).Unit, R * 0.7, 0.2, 0.24)
			end
		end)
		flash(c, g.pos + UP * 0.5, 2, 7, 0.3)

		ArtKit.punch(c, g.pos, "heavy", GOLD)
	end)
	-- every hit: it gulps, and throws sand up round its eye
	for i, at in times do
		cue(c, at, function()
			local g = groundAt(c, center)
			if not ArtKit.seen(c, g.pos) then
				return
			end
			geyser(c, g, 13 + i * 3, 4)
			for k = 1, 3 do
				local a = (k / 3 + i * 0.17) * TAU
				geyser(c, groundAt(c, ArtKit.onCircle(g.pos, R * 0.55, a)), rnd(8, 12), 2.8)
			end
			ArtKit.ring(c, {
				at = g.pos + UP * 0.6,
				r0 = R,
				r1 = 2,
				life = 0.24,
				color = Color3.fromRGB(255, 226, 170),
				material = GLASS,
				height = 1.2,
				t0 = 0.45,
				ease = "in",
			})
			if i > 1 then
				ArtKit.punch(c, g.pos, "skill", GOLD)
			end
		end)
	end
	cue(c, t1 + hold, function()
		local g = groundAt(c, center)
		if ArtKit.seen(c, g.pos) then
			haze(c, g.pos + UP * 1.5, 3, 2)
			dune(c, g, R * 0.9, 2)
		end
	end)
end

-- ------------------------------------------------------------------ V: Desert Storm

local function desertStorm(c: Ctx)
	local spec = c.spec
	local times = ArtKit.pulses(spec)
	local t0 = spec.hitAt
	local range = math.max(spec.range, 30)
	local speed = (spec.raw and (spec.raw :: any).speed) or 30
	local run = range / speed
	local W, H = 46, 40
	local r = ArtKit.root(c)
	if not r then
		return
	end
	local fwd, right = ArtKit.basis(c)
	local origin = groundAt(c, r.Position)
	local start = origin.pos + fwd * 7
	ArtKit.charge(c, { color = GOLD, seconds = t0, strength = 1, dim = DIM })
	-- the charge: sand climbs round the caster in two ropes, dunes ripple outward, grains lift off the whole ground
	cue(c, 0, function()
		if not ArtKit.seen(c, origin.pos) then
			return
		end
		wrapped(c, "RightHand", 2.4, t0 + 0.3)
		wrapped(c, "LeftHand", 2.4, t0 + 0.3)
		for k = 0, 1 do
			stream(c, t0, function(e, u)
				local a = e * 7 + u * 5 + k * math.pi
				local rad = 2.2 + 2.6 * u * math.min(1, e / (t0 * 0.6))
				return origin.pos
					+ Vector3.new(math.cos(a) * rad, 0.5 + u * (2 + 9 * e / t0), math.sin(a) * rad)
			end, function(e)
				return 1.5 + 1.2 * e / t0
			end, 12)
		end
		for ring = 1, 3 do
			FX.after(ring * t0 * 0.22, function()
				for i = 1, ArtKit.n(c, 8, origin.pos, 4) do
					local a = i / 8 * TAU + ring
					local out = Vector3.new(math.cos(a), 0, math.sin(a))
					dune(
						c,
						groundAt(c, origin.pos + out * (4 + ring * 3.4)),
						3 + ring,
						t0 + 1.5,
						out,
						i * 0.01
					)
				end
			end)
		end
		every(c, t0, 0.03, function(e)
			local p = ArtKit.inDisc(origin.pos, 14)
			lump(
				p + UP * 0.4,
				UP * (8 + 20 * e / t0) + VolumeFX.dir() * 2,
				rnd(0.5, 1),
				0.5,
				20,
				true
			)
			glint(p + UP * rnd(0.5, 5))
		end)
	end)
	-- the wall builds just ahead of the caster in the last moments of the charge
	cue(c, t0 - 0.35, function()
		if not ArtKit.seen(c, start) then
			return
		end
		for i = 1, ArtKit.n(c, 9, start, 5) do
			local x = (i / 9 - 0.5) * W * 0.8
			billow(
				c,
				start + right * x + UP * rnd(0, 6),
				rnd(8, 12),
				0.7,
				{ delay = rnd(0, 0.2), drift = UP * 6, tone = rnd(0.3, 0.9) }
			)
		end
	end)
	-- the storm: a wall of sand as wide as the screen marching down the line
	cue(c, t0, function()
		if not ArtKit.seen(c, start) then
			return
		end
		local function frontAt(e: number): Vector3
			local p = start + fwd * (range * math.clamp(e / run, 0, 1))
			return Vector3.new(p.X, origin.pos.Y, p.Z)
		end
		flash(c, start + UP * 2, 3, 24, 0.5)
		ArtKit.flare(c, start + UP * 8, 8, GOLD, 0.2)
		ArtKit.dome(c, {
			at = start,
			r0 = 4,
			r1 = 26,
			life = 0.45,
			color = Color3.fromRGB(255, 220, 160),
			t0 = 0.6,
		})
		ArtKit.punch(c, start, "ultimate", GOLD)
		local lastDune = -10
		every(c, run, 0.03, function(e)
			local front = frontAt(e)
			if not ArtKit.seen(c, front) then
				return
			end
			-- the wall: billows at every height across its width, umber at the foot and gold where the sun is on it
			for _ = 1, 3 do
				local x = rnd(-0.5, 0.5) * W
				local y = rnd(0, 1) ^ 1.4 * H
				local edge = 1 - 0.5 * math.abs(x / (W * 0.5)) ^ 2
				billow(
					c,
					front + right * x + UP * (y * edge),
					rnd(12, 19) * (1 - 0.3 * y / H),
					rnd(0.7, 1.05),
					{
						drift = fwd * rnd(5, 10) + UP * rnd(2, 6),
						tone = math.clamp(0.7 - 1.3 * y / H + rnd(-0.15, 0.15), 0, 0.85),
					}
				)
			end
			-- what it carries: sandstone tumbling in it, gold lines racing through it, glints all over it
			if math.random() < 0.5 then
				local at = front + right * rnd(-0.45, 0.45) * W + UP * rnd(2, H * 0.6)
				FX.mesh(if ArtKit.has("ak_meteor") then "ak_meteor" else "rock_c", {
					cf = CFrame.new(at) * ArtTools.spinCF(),
					size = Vector3.one * rnd(1.4, 3.2),
					color = SANDSTONE,
					material = Enum.Material.Sandstone,
					t = 0,
					toT = 0,
					life = rnd(0.7, 1.1),
					vel = fwd * rnd(26, 40) + UP * rnd(4, 18) + right * rnd(-8, 8),
					grav = 50,
					tumble = Vector3.new(rnd(-6, 6), rnd(-6, 6), rnd(-6, 6)),
				})
			end
			for _ = 1, 2 do
				local at = front
					+ right * rnd(-0.5, 0.5) * W
					+ UP * rnd(1, H * 0.8)
					- fwd * rnd(0, 6)
				streak(c, at, (fwd + UP * rnd(-0.1, 0.25)).Unit, rnd(12, 22), 0.3, 0.26)
				glint(at + fwd * rnd(2, 10), rnd(0.4, 0.8))
			end
			-- sand pouring off its top and falling behind it
			lump(
				front + right * rnd(-0.4, 0.4) * W + UP * rnd(H * 0.5, H),
				-fwd * rnd(4, 10),
				rnd(1.4, 2.6),
				0.9,
				40
			)
			-- the ground it has crossed: dunes left in rows
			local d = range * math.clamp(e / run, 0, 1)
			if d - lastDune > 5 then
				lastDune = d
				for k = -2, 2 do
					dune(
						c,
						groundAt(c, front - fwd * 6 + right * (k * W * 0.2 + rnd(-2, 2))),
						rnd(6, 9),
						4,
						fwd
					)
				end
				haze(c, front - fwd * 8 + UP * 3, 2, 2.6)
			end
		end)
		-- every hit: the front surges
		for i, at in times do
			FX.after(math.max(0, at - t0), function()
				guard("surge", function()
					local front = frontAt(at - t0)
					if not ArtKit.seen(c, front) then
						return
					end
					for k = -1, 1 do
						geyser(
							c,
							groundAt(c, front + fwd * 4 + right * k * W * 0.28),
							rnd(14, 20),
							4.5,
							fwd * 0.3
						)
					end
					ArtKit.ring(c, {
						at = front + UP * 2,
						up = fwd,
						r0 = 4,
						r1 = 22,
						life = 0.4,
						color = Color3.fromRGB(255, 226, 170),
						material = GLASS,
						height = 2,
						t0 = 0.5,
					})
					ArtKit.punch(c, front, if i == #times then "ultimate" else "heavy", GOLD)
				end)
			end)
		end
		-- the end: the wall slumps into a ridge of dunes and the sand rains down
		FX.after(run, function()
			guard("collapse", function()
				local front = frontAt(run)
				if not ArtKit.seen(c, front) then
					return
				end
				for k = -3, 3 do
					local g = groundAt(c, front + fwd * rnd(0, 5) + right * k * W * 0.14)
					dune(c, g, rnd(9, 13), 4.5, fwd, math.abs(k) * 0.04)
					billow(
						c,
						g.pos + UP * rnd(4, 12),
						rnd(9, 13),
						rnd(0.9, 1.3),
						{ drift = fwd * 5 - UP * 6, tone = rnd(0.3, 0.9) }
					)
				end
				ArtKit.groundWave(c, groundAt(c, front), 12, DUST, 0.45, T.dustSoft, 0.8)
				local fall = 3
				every(c, fall, 0.04, function(e)
					local left = 1 - e / fall
					if math.random() > 0.25 + 0.75 * left then
						return
					end
					local at = start
						+ fwd * rnd(4, range + 8)
						+ right * rnd(-0.5, 0.5) * W
						+ UP * rnd(10, 26)
					if ArtKit.seen(c, at) then
						lump(at, VolumeFX.dir() * 3, rnd(0.6, 1.3), 0.9, 40, true)
						if math.random() < 0.3 then
							glint(at)
						end
						if math.random() < 0.08 then
							haze(c, at - UP * 6, 1, 2.2)
						end
					end
				end)
			end)
		end)
	end)
end

-- ------------------------------------------------------------------ F: Burrow Dash

-- The caster dives into the sand and is gone; a ridge of sand races along the ground where they pass, and they burst
-- out at the end of it.
local function burrowDash(c: Ctx)
	local spec = c.spec
	local hitT = spec.hitAt
	local travel = if spec.activeFor > 0 then spec.activeFor else 0.25
	local surface = hitT + travel
	-- the body is hidden on every client from the dive until it bursts out (a late cast hides what is left)
	local hideFrom = hitT - c.late
	local hideTo = surface + 0.02 - c.late
	if hideTo > 0.02 then
		if hideFrom <= 0 then
			ArtKit.hide(c.model, hideTo)
		else
			FX.after(hideFrom, function()
				ArtKit.hide(c.model, hideTo - hideFrom)
			end)
		end
	end
	ArtKit.charge(c, { color = GOLD, seconds = hitT, strength = 0.45 })
	cue(c, 0, function()
		pullSand(c, "RightHand", hitT)
	end)
	cue(c, hitT, function()
		local root = ArtKit.root(c)
		if not root or not ArtKit.seen(c, root.Position) then
			return
		end
		local fwd = ArtKit.basis(c)
		local g0 = groundAt(c, root.Position)
		geyser(c, g0, 8, 3.4, -fwd * 0.4)
		ArtKit.punch(c, g0.pos, "skill", GOLD)
		local last = root.Position
		tick(c, travel + 0.03, function()
			local rt = ArtKit.root(c)
			if not rt then
				return
			end
			local p = rt.Position
			if (p - last).Magnitude < 2.2 then
				return
			end
			last = p
			local g = groundAt(c, p)
			if not ArtKit.seen(c, g.pos) then
				return
			end
			dune(c, g, rnd(4.5, 6), 1.2, fwd)
			for k = -1, 1, 2 do
				local side = fwd:Cross(UP) * k
				lump(g.pos + UP * 0.5, (side + UP * 1.4).Unit * rnd(14, 22), rnd(0.9, 1.5), 0.5)
			end
			billow(c, g.pos, rnd(3, 4.2), 0.5, { drift = -fwd * 3, tone = rnd(0.2, 0.7) })
			glints(c, g.pos + UP, 2, 3)
		end)
	end)
	cue(c, surface, function()
		local root = ArtKit.root(c)
		if not root then
			return
		end
		local fwd = ArtKit.basis(c)
		local g = groundAt(c, root.Position)
		if not ArtKit.seen(c, g.pos) then
			return
		end
		geyser(c, g, 14, 4.5, fwd * 0.25)
		burst(c, g.pos + UP * 2, (fwd + UP).Unit, 4)
		for i = 1, ArtKit.n(c, 6, g.pos, 3) do
			local a = i / 6 * TAU
			dune(
				c,
				groundAt(c, ArtKit.onCircle(g.pos, 5, a)),
				rnd(3.5, 5),
				2.2,
				Vector3.new(math.cos(a), 0, math.sin(a))
			)
		end
		ArtKit.flare(c, g.pos + UP * 2, 3, GOLD, 0.14)
		ArtKit.punch(c, g.pos, "heavy", GOLD)
	end)
end

-- ------------------------------------------------------------------ the M1 chain (the earth clips Earth_M1_1..4)

type M1Strike = { part: string, base: string, big: boolean, down: boolean }

local M1: { M1Strike } = {
	{ part = "RightHand", base = "RightUpperArm", big = false, down = false },
	{ part = "LeftHand", base = "LeftUpperArm", big = false, down = false },
	{ part = "RightHand", base = "RightUpperArm", big = false, down = true },
	{ part = "RightFoot", base = "RightUpperLeg", big = true, down = true },
}

local function m1(c: Ctx)
	local spec = c.spec
	local idx = math.clamp(spec.index, 1, #M1)
	local m = M1[idx]
	local hitT = spec.hitAt
	local s = if m.big then 1.4 else 1 + (idx - 1) * 0.08
	cue(c, 0, function()
		wrapped(c, m.part, 1.8 * s, hitT + 0.2)
		-- a rope of sand trailing the strike
		local part = ArtKit.part(c, m.part)
		if part then
			local tr = FX.track(part, nil, 0.4)
			stream(c, hitT + 0.08, function(_e, u)
				if u == 0 then
					tr.record()
				end
				return tr.at(u * 0.12)
			end, function()
				return 1.3 * s
			end, 6)
		end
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
		if m.down or d:Dot(fwd) < 0.2 then
			d = (fwd + UP * 0.1).Unit
		end
		burst(c, p + d * 0.6, d, 2.6 * s)
		for _ = 1, 3 do
			streak(c, p, (d + VolumeFX.dir() * 0.25).Unit, 7 * s, 0.2, 0.22)
		end
		flash(c, p + d * 1.5, 0.5, 3.2 * s, 0.24, d)
		local g = groundAt(c, r.Position + fwd * (if m.down then 4 else 5))
		if m.big then
			geyser(c, g, 11, 3.6, fwd * 0.3)
			for k = -1, 1, 2 do
				geyser(c, groundAt(c, g.pos + right * k * 4 - fwd), rnd(5, 7), 2.4, right * k * 0.3)
			end
			for i = 1, ArtKit.n(c, 5, g.pos, 3) do
				local a = i / 5 * TAU
				dune(
					c,
					groundAt(c, ArtKit.onCircle(g.pos, 4.5, a)),
					rnd(3, 4.5),
					1.8,
					Vector3.new(math.cos(a), 0, math.sin(a))
				)
			end
			ArtKit.punch(c, g.pos, "skill", GOLD)
		else
			if m.down then
				geyser(c, g, 5, 2)
			elseif g.hit and p.Y - g.pos.Y < 7 then
				dune(c, g, 2.6 * s, 1.2, d)
			end
			ArtKit.punch(c, p, "light", GOLD)
		end
	end)
end

-- ------------------------------------------------------------------ hits and server effects

-- Every hit Sand lands: sand bursts on the body and clings to it (a gold coat that fades, sand pouring off), heavy
-- hits and up blow sand up out of the ground under the victim.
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
		burst(c, chest, UP, 2 * s)
		local cam = workspace.CurrentCamera
		flash(c, chest, 0.5, 2.8 * s, 0.24, if cam then cam.CFrame.LookVector else UP)
		local pour = 0.7 + 0.3 * s
		every(c, pour, 0.05, function()
			local part = FX.partOf(victim, ArtTools.BODY[math.random(1, #ArtTools.BODY)])
			if part then
				lump(
					part.Position + VolumeFX.dir() * 0.5,
					Vector3.new(0, -3, 0),
					rnd(0.4, 0.7),
					0.4,
					50,
					true
				)
			end
		end)
		local g = FX.ground(p, victim)
		if s >= 1.5 then
			geyser(c, g, 4 + 3 * s, 1.6 + 0.6 * s)
		else
			dune(c, g, 2.2 * s, 1.4)
		end
		ArtTools.bodyFlash(kit, c, victim, GOLD, SUN, 0.6, 0.25)
		if FX.isMine(victim) then
			FX.shake(0.3 * s)
			FX.flash(GOLD, 0.06 * s, 0.3)
		end
		FX.others = prev
	end)
end

local lastPhase: { [Model]: number } = setmetatable({}, { __mode = "k" }) :: any

-- The server's effects for a Sand fighter: "phase" (a hit passed through the user's body of sand): the body bursts
-- into sand where the blow went through and pours back together.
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
		local c = ArtTools.fakeCtx(model, mine, pos, PAL)
		local torso = if model then FX.partOf(model, "UpperTorso") else nil
		local chest = if torso then torso.Position else pos + UP * 0.8
		local now = FX.now()
		local was = if model then lastPhase[model] else nil
		if model then
			lastPhase[model] = now
		end
		if was and now - was < 0.45 then
			-- a second blow through the same body in a breath: only grains blown out of it
			grains(c, chest, VolumeFX.dir(), 18, 8, 0.3)
			glints(c, chest, 1.5, 4)
		else
			for _ = 1, ArtKit.n(c, 16, pos, 6) do
				local a = rnd(0, TAU)
				lump(
					chest,
					Vector3.new(math.cos(a), rnd(0.1, 0.8), math.sin(a)) * rnd(10, 18),
					rnd(0.6, 1.1),
					0.5
				)
			end
			billow(c, chest - UP, 3.4, 0.5, { tone = rnd(0, 0.4) })
			glints(c, chest, 2.5, 10)
			flash(c, chest, 0.6, 4, 0.28)
			dune(c, FX.ground(pos, model), 3, 1.4)
			if model then
				ArtTools.bodyFlash(kit, c, model, GOLD, SUN, 0.5, 0.05)
			end
		end
		FX.others = prev
	end)
	return true
end

-- ------------------------------------------------------------------ the module

local MOVES: { [string]: (Ctx) -> () } = {
	sand_whip = sandWhip,
	sandblast = sandblast,
	quicksand_pit = quicksandPit,
	desert_storm = desertStorm,
	burrow_dash = burrowDash,
}

local Sand: ArtsRegistry.ArtModule = {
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

return Sand
