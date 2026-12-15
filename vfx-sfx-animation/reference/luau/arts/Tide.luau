--!strict
-- Tide (water, the starter Art): its own module, rebuilt to the Arts' bar on 2026-12-04 (the user: "overhaul the four
-- starter fire, earth, water, and wind powers ... follow the same overhaul method"). The concept and every move's
-- beats are in docs/arts/tide.md. Before this, Tide was drawn by PowerFX's `tide` (2026-11-05, the water lab: real
-- water already, but small, over in half a second, and its Rogue Wave a glass box).
--
-- The open sea, clean and bright: it surges, curls, crashes and drains away. Nothing here is a storm (Tempest), the
-- dark deep (Abyss), a creature (River Serpent), a bubble or ice.
--   bodies   WaterFX's bent glass tube: whips, streams, jets out of the ground, rings whirling round a point
--   the wave WaterFX's sheet, bent to a curling profile, a roll of white foam along its crest
--   splashes crowns (15 real meshes a splash), real drops that arc and land, the ground left dark and wet
--   light    thin white-aqua rings and a white flash at the hard beats: the only things that glow
-- Motion: gather, surge, crash, rain down, dry. Nothing fades in the air: water falls and lands.
--
-- Drawn as the caster's (cue, tickers), on effect time only, far casts skipped (ArtKit.seen/n).

local ArtKit = require(script.Parent.Parent.ArtKit)
local ArtTools = require(script.Parent.Parent.ArtTools)
local ArtsRegistry = require(script.Parent.Parent.ArtsRegistry)
local FX = require(script.Parent.Parent.FX)
local VolumeFX = require(script.Parent.Parent.VolumeFX)
local WaterFX = require(script.Parent.Parent.WaterFX)

type Ctx = ArtKit.Ctx
type Spec = ArtKit.Spec

-- ------------------------------------------------------------------ Tide's palette

local FOAM = Color3.fromHex("#F4FCFF")
local AQUA = Color3.fromHex("#74E0F4")
local SEA = Color3.fromHex("#1F97DC")
local DEEP = Color3.fromHex("#0D4FA0")
local BODY = SEA:Lerp(DEEP, 0.25) -- a body of water (the bright blue alone reads as candy)
local WALL = SEA:Lerp(DEEP, 0.55) -- big water: darker, so it reads over a bright sky
local LIGHT = FOAM:Lerp(SEA, 0.4) -- drops
local DIM = Color3.fromRGB(70, 150, 235)

local PAL: ArtKit.Palette = { core = FOAM, mid = SEA, edge = DEEP }

local NEON = Enum.Material.Neon
local GLASS = Enum.Material.Glass
local UP = Vector3.yAxis
local TAU = math.pi * 2

local rnd = ArtTools.rnd
local kit = ArtTools.kit("Tide")
local guard, cue, tick, every = kit.guard, kit.cue, kit.tick, kit.every
local groundAt = ArtTools.groundAt

local function full(c: Ctx, at: Vector3): boolean
	return FX.detail(at, c.mine) >= 0.5
end

local function ss(k: number): number
	local x = math.clamp(k, 0, 1)
	return x * x * (3 - 2 * x)
end

-- ------------------------------------------------------------------ pieces

-- Real drops thrown from `at` (WaterFX: they arc, stretch with their speed and wet the ground where they land).
local function drops(
	c: Ctx,
	at: Vector3 | { Vector3 },
	dir: Vector3,
	speed: number,
	count: number,
	size: number,
	spread: number?,
	quiet: boolean?
)
	local p = if typeof(at) == "Vector3" then at else at[1]
	if not p or not ArtKit.seen(c, p) then
		return
	end
	WaterFX.drops({
		at = at,
		dir = dir,
		speed = speed,
		count = ArtKit.n(c, count, p, 2),
		size = size,
		spread = spread or 0.7,
		color = LIGHT,
		ignore = c.model,
		quiet = quiet,
		life = 1.8,
	})
end

-- A crown splash (its `up` the ground's normal, or back toward the thrower on a body).
local function crown(
	c: Ctx,
	at: Vector3,
	up: Vector3,
	scale: number,
	frames: number?,
	speed: number?
)
	if ArtKit.seen(c, at) then
		WaterFX.crown(at, up, scale, BODY, speed or 1.2, frames)
	end
end

local function wet(g: FX.Ground, r: number, life: number?)
	if g.hit and not ArtTools.isWater(g) then
		WaterFX.wet(g.pos, g.normal, r, life or 4)
	end
end

-- White froth: small soft white lumps thrown off breaking water that fall with it.
local function froth(at: Vector3, vel: Vector3, size: number, life: number?)
	VolumeFX.puff({
		at = at,
		vel = vel,
		size = size,
		toSize = size * 0.35,
		life = life or rnd(0.4, 0.7),
		colors = { FOAM },
		alpha = { 0.25, 0.4, 1 },
		material = Enum.Material.SmoothPlastic,
		rise = -26,
		drag = 1.6,
		minor = true,
	})
end

-- The light of a hard beat: a thin white ring racing out, the air bent behind it.
local function shock(c: Ctx, at: Vector3, r0: number, r1: number, life: number, up: Vector3?)
	ArtKit.ring(c, {
		at = at,
		up = up,
		r0 = r0,
		r1 = r1,
		life = life,
		color = FOAM,
		toColor = AQUA,
		height = math.max(0.3, r1 * 0.03),
		t0 = if math.max(r0, r1) > 10 then 0.62 else 0.4,
	})
	ArtKit.ring(c, {
		at = at,
		up = up,
		r0 = r0,
		r1 = r1 * 1.2,
		life = life * 1.15,
		color = AQUA,
		material = GLASS,
		height = math.max(0.6, r1 * 0.1),
		t0 = 0.5,
	})
end

-- A jet of water out of the ground at g, `h` tall: a column fat at the foot that thins as it climbs and breaks
-- into spray at its head; it stands a moment, then falls back and splashes down. (It was a tube narrow at the foot
-- with the white highlight run up it, which read as a pipe with beads in it: review 2026-12-10. A standing jet
-- carries no highlight; its white is the froth and drops torn off its head.)
local function spout(c: Ctx, g: FX.Ground, h: number, w: number, life: number, lean: Vector3?)
	if not ArtKit.seen(c, g.pos) then
		return
	end
	local base, up = g.pos, (UP + (lean or Vector3.zero)).Unit
	local seed = rnd(0, 10)
	local rise = life * 0.4
	local function height(e: number): number
		local k = math.clamp(e / rise, 0, 1)
		return h * (1 - (1 - k) ^ 3)
	end
	WaterFX.body({
		path = function(e, u)
			local sway = math.sin(u * 4 + e * 11 + seed) * 0.35 * u
			return base + up * (0.2 + u * height(e)) + Vector3.new(sway, 0, sway * 0.6)
		end,
		width = function(e)
			return w * 0.9 * (0.6 + 0.4 * math.clamp(e / 0.08, 0, 1))
		end,
		life = life,
		color = BODY,
		thin = "far",
		ignore = c.model,
		full = full(c, base),
	})
	crown(c, base, g.normal, w * 0.6, 9, 1.3)
	-- the head: spray thrown up and out of it all the way up, froth boiling round it
	every(c, life * 0.8, 0.07, function(e)
		local head = base + up * height(e)
		drops(c, head, (up + VolumeFX.dir() * 0.5).Unit, 9 + h * 0.5, 2, w * 0.2, 0.7, true)
		-- a boil of foam at the head, wider than the jet, so its thin end is never seen bare (bare, it read as a
		-- bottle's neck)
		for _ = 1, 2 do
			froth(
				head - up * rnd(0, math.min(3, h * 0.25)),
				VolumeFX.dir(0.2) * rnd(3, 7) + up * rnd(1, 5),
				w * rnd(0.8, 1.3),
				0.5
			)
		end
	end)
	FX.after(rise, function()
		drops(c, base + up * h, UP, 12, 6, w * 0.22, 0.9)
		for _ = 1, ArtKit.n(c, 4, base, 1) do
			froth(base + up * h, VolumeFX.dir(0.6) * rnd(5, 11), w * rnd(0.3, 0.5))
		end
	end)
end

-- A ring of water lying round `center` (its up), its radius going r0 to r1 over `life`, spinning: a whirl at the
-- feet, the sea drawn in, a ring racing out. It splashes down at the end unless `fall` is false.
local function waterRing(
	c: Ctx,
	center: CFrame,
	r0: number,
	r1: number,
	w: number,
	life: number,
	spinRate: number,
	fall: boolean?,
	lift: number?
)
	if not ArtKit.seen(c, center.Position) then
		return
	end
	local y1 = lift or 0
	WaterFX.body({
		path = function(e, u)
			local k = math.clamp(e / life, 0, 1)
			local rad = r0 + (r1 - r0) * (1 - (1 - k) ^ 2)
			local a = u * math.pi * 1.85 + e * spinRate
			return center:PointToWorldSpace(
				Vector3.new(math.cos(a) * rad, 0.4 + y1 * k, math.sin(a) * rad)
			)
		end,
		width = function(e)
			return w * math.clamp(e / 0.06, 0.3, 1)
		end,
		life = life,
		color = BODY,
		highlight = FOAM,
		thin = "far",
		ripple = 0.3,
		fall = fall,
		ignore = c.model,
		full = full(c, center.Position),
	})
end

-- Water gushing from `from` along `dir` to `len` studs: it shoots out head first, hangs, then falls.
local function gush(c: Ctx, from: Vector3, dir: Vector3, len: number, w: number, life: number)
	if not ArtKit.seen(c, from) then
		return
	end
	WaterFX.body({
		path = function(e, u)
			local k = math.clamp(e / (life * 0.35), 0, 1)
			local out = len * (1 - (1 - k) ^ 3)
			local sag = -6 * (u * math.max(0, e - life * 0.35)) ^ 2
			return from + dir * (u * out) + UP * sag
		end,
		width = function(e)
			return w * math.clamp(e / 0.05, 0.3, 1)
		end,
		life = life,
		color = BODY,
		highlight = FOAM,
		thin = "near",
		ripple = 0.7,
		ignore = c.model,
		full = full(c, from),
	})
end

-- Water streaming behind a part of the body as it moves (a palm's swing drawn in water).
local function streamer(c: Ctx, partName: string, life: number, w: number, keep: number?)
	local part = ArtKit.part(c, partName)
	if not part or not ArtKit.seen(c, part.Position) then
		return
	end
	local len = keep or 0.16
	local tr = FX.track(part, nil, len + 0.3)
	WaterFX.body({
		update = function()
			tr.record()
		end,
		path = function(e, u)
			return tr.at(u * math.min(len, e))
		end,
		width = function(e)
			local grow = math.clamp(e / 0.05, 0.25, 1)
			local out = math.clamp((life - e) / 0.08, 0.2, 1)
			return w * grow * out
		end,
		life = life,
		color = BODY,
		highlight = FOAM,
		thin = "far",
		ignore = c.model,
		full = full(c, part.Position),
	})
end

-- A ball of water on a moving part (the bolt in the hands): clear sea glass round a bright heart.
local function orbOn(part: BasePart, off: CFrame, size: number, grow: number, life: number)
	local ball = if ArtKit.has("wball") then "wball" else "ball"
	ArtTools.staged(ball, {
		cf = off,
		size = Vector3.one * size * 0.2,
		color = BODY,
		material = GLASS,
		follow = part,
		stages = {
			{ life = grow, toSize = Vector3.one * size, t = 0.2, toT = 0.2, ease = "in" },
			{
				life = math.max(0.03, life - grow),
				toSize = Vector3.one * size * 1.1,
				toT = 1,
				fadeAt = 0.6,
			},
		},
	})
	ArtTools.staged("ball", {
		cf = off,
		size = Vector3.one * size * 0.1,
		color = FOAM,
		material = NEON,
		follow = part,
		stages = {
			{
				life = grow,
				toSize = Vector3.one * size * 0.42,
				toColor = AQUA,
				t = 0.3,
				toT = 0.3,
				ease = "in",
			},
			{ life = math.max(0.03, life - grow), toT = 1 },
		},
	})
end

-- A big splash where a lot of water lands at g: a crown, a jet thrown up out of it, drops, froth, a ring racing
-- out, the ground soaked.
local function splashDown(c: Ctx, g: FX.Ground, s: number, tall: number?)
	if not ArtKit.seen(c, g.pos) then
		return
	end
	crown(c, g.pos, g.normal, s)
	if tall and tall > 0 then
		spout(c, g, tall, s * 0.5, 0.7)
	end
	drops(c, g.pos + UP * 0.6, UP, 16 + s * 3, math.floor(6 + s * 2), 0.3 + s * 0.07, 1)
	for _ = 1, ArtKit.n(c, math.floor(3 + s), g.pos, 2) do
		froth(
			g.pos + UP,
			VolumeFX.dir(0.8) * rnd(8, 16) + UP * rnd(4, 10),
			rnd(0.6, 1.1) * (0.6 + s * 0.12)
		)
	end
	shock(c, g.pos + UP * 0.3, s * 0.3, s * 2.4, 0.4)
	wet(g, s * 2, 5)
end

-- ------------------------------------------------------------------ the wave

type Wave = {
	crest: (e: number, x: number) -> Vector3, -- a point on its crest, x from -1 to 1 across it
	foot: (e: number) -> Vector3,
	stop: () -> (),
}

type WaveOpts = {
	foot: (e: number) -> Vector3, -- the middle of its foot on the ground at e
	dir: Vector3, -- the way it runs and breaks
	height: (e: number) -> number,
	width: (e: number) -> number,
	curl: (e: number) -> number, -- 0 a standing swell .. 1 curled right over
	life: number,
	fade: number, -- seconds at the end it clears over
	foamTo: number, -- how long the foam along its crest lasts
}

-- One wave: WaterFX's sheet bent to a profile that leans back at the foot, stands, and curls over forward toward its
-- crest, with a roll of white foam along the crest. From behind (the game's camera) it is a slope of dark water
-- rising to a white line.
local function wave(c: Ctx, o: WaveOpts): Wave
	local d = o.dir
	local function profileAt(e: number, s: number): Vector2
		local H = o.height(e)
		local k = o.curl(e)
		local steps = 8
		local ds = H * 1.06 * s / steps
		local f, u = 0, 0
		for q = 1, steps do
			local sq = s * (q - 0.5) / steps
			local phi = math.rad(-24 + 200 * k * sq ^ 2.4)
			f += math.sin(phi) * ds
			u += math.cos(phi) * ds
		end
		return Vector2.new(f, u)
	end
	local cacheE = -1
	local samples: { Vector2 } = table.create(17, Vector2.zero)
	local function profile(e: number, s: number): Vector2
		if e ~= cacheE then
			cacheE = e
			for q = 0, 16 do
				samples[q + 1] = profileAt(e, q / 16)
			end
		end
		local x = math.clamp(s, 0, 1) * 16
		local k = math.min(math.floor(x), 15)
		return samples[k + 1]:Lerp(samples[k + 2], x - k)
	end
	local function baseAt(e: number): CFrame
		local p = o.foot(e)
		return CFrame.lookAt(p, p + d)
	end
	-- how far up the profile the sheet reaches at x (its sides are lower than its middle: built into the mesh)
	local function reach(x: number): number
		return 0.1 + 0.9 * (1 - math.abs(x) ^ 3.5)
	end
	local function crestAt(e: number, x: number): Vector3
		local pr = profile(e, 0.94 * reach(x))
		return baseAt(e):PointToWorldSpace(Vector3.new(x * o.width(e) * 0.5, pr.Y, -pr.X))
	end
	local sheet = WaterFX.sheet({
		base = baseAt,
		profile = profile,
		width = o.width,
		thick = function(e)
			return math.max(1.2, o.height(e) * 0.13)
		end,
		life = o.life,
		color = WALL,
		t = function(e)
			return 0.2 + 0.8 * math.clamp((e - (o.life - o.fade)) / math.max(o.fade, 0.01), 0, 1)
		end,
	})
	-- the foam along the crest
	WaterFX.body({
		path = function(e, u)
			return crestAt(e, (u * 2 - 1) * 0.92) + UP * 0.3
		end,
		width = function(e)
			return math.clamp(o.height(e) * 0.16, 0.8, 3.4)
		end,
		life = o.foamTo,
		color = FOAM,
		thin = "far",
		ripple = 0.9,
		t = 0.08,
		ignore = c.model,
		full = full(c, o.foot(0)),
	})
	return {
		crest = crestAt,
		foot = o.foot,
		stop = sheet.stop,
	}
end

-- ------------------------------------------------------------------ Z: Water Whip

-- A long whip of water: it gathers up the arm, lashes right to left across the whole front, comes back the other way
-- overhead and slams down at the end of its reach.
local function waterWhip(c: Ctx)
	local spec = c.spec
	local times = ArtKit.pulses(spec)
	local t1 = times[1] or spec.hitAt
	local t3 = times[#times] or (t1 + 0.1)
	local L = math.max(spec.range, 10) + 1
	ArtKit.charge(c, { color = SEA, seconds = t1, strength = 0.55 })
	-- the gather: a ring of water whirls up round the caster, small jets jump at the feet, water runs up the arm
	cue(c, 0, function()
		local r = ArtKit.root(c)
		if not r then
			return
		end
		local g = groundAt(c, r.Position)
		if not ArtKit.seen(c, g.pos) then
			return
		end
		waterRing(c, CFrame.new(g.pos), 4.5, 1.6, 1.1, t1 + 0.02, 14, false, 3.5)
		for i = 1, ArtKit.n(c, 3, g.pos, 2) do
			FX.after(i * 0.05, function()
				spout(c, groundAt(c, ArtKit.inDisc(g.pos, 3.5)), rnd(2.5, 4), 0.8, 0.4)
			end)
		end
		streamer(c, "RightHand", t1 + 0.05, 1.5, 0.2)
		wet(g, 4, 4)
	end)
	-- the lash
	cue(c, t1 - 0.04, function()
		local r = ArtKit.root(c)
		local hand = ArtKit.part(c, "RightHand")
		if not r or not hand or not ArtKit.seen(c, r.Position) then
			return
		end
		local fwd, right = ArtKit.basis(c)
		local floor = groundAt(c, r.Position).pos.Y
		local sweep, lag, life = 0.16, 0.1, 0.36
		local a0, a1 = math.rad(80), math.rad(-80)
		local from = hand.Position
		WaterFX.body({
			update = function()
				local h = ArtKit.part(c, "RightHand")
				if h then
					from = h.Position
				end
			end,
			path = function(e, u)
				local a = a0 + (a1 - a0) * ss((e - u * lag) / sweep)
				local dir = fwd * math.cos(a) + right * math.sin(a)
				local out = L * math.clamp(e / 0.07, 0.2, 1)
				local y = from.Y + (floor + 1.4 - from.Y) * u ^ 1.4 + math.sin(u * math.pi) * 1.6
				local p = from + dir * (u * out)
				return Vector3.new(p.X, y, p.Z)
			end,
			width = function(e)
				return 3 * math.clamp(e / 0.05, 0.3, 1)
			end,
			life = life,
			color = BODY,
			highlight = FOAM,
			thin = "far",
			ripple = 0.5,
			ignore = c.model,
			full = full(c, r.Position),
		})
		-- where the tip cracks past: crowns thrown up off the ground along the arc, spray flung the way it went
		for i, a in { math.rad(45), 0, math.rad(-45) } do
			FX.after(0.04 + 0.05 * i, function()
				guard("lash", function()
					local dir = fwd * math.cos(a) + right * math.sin(a)
					local g = groundAt(c, r.Position + dir * (L - 1))
					crown(c, g.pos, g.normal, 5)
					spout(c, g, rnd(5, 7), 1.6, 0.45)
					drops(c, g.pos + UP, (dir - right * 0.8 + UP).Unit, 22, 6, 0.5, 0.6)
					wet(g, 4.5, 4)
					if i == 2 then
						shock(c, g.pos + UP * 1.2, 1, 7, 0.3, -dir)
						ArtKit.punch(c, g.pos, "skill", AQUA)
					end
				end)
			end)
		end
	end)
	-- the return: back across overhead, then straight down at the end of the reach
	cue(c, t3, function()
		local r = ArtKit.root(c)
		local hand = ArtKit.part(c, "RightHand")
		if not r or not hand or not ArtKit.seen(c, r.Position) then
			return
		end
		local fwd, right = ArtKit.basis(c)
		local land = groundAt(c, r.Position + fwd * (L - 0.5))
		local from = hand.Position
		local life, slam = 0.34, 0.2
		WaterFX.body({
			update = function()
				local h = ArtKit.part(c, "RightHand")
				if h then
					from = h.Position
				end
			end,
			path = function(e, u)
				-- the tip swings from the left, up over the head and down onto `land`
				local k = ss((e - u * 0.05) / slam)
				local side = -right * (1 - k) * 9
				local tip = land.pos + side + UP * (math.sin(k * math.pi) * 13 + (1 - k) * 4)
				local mid = (from + tip) / 2 + UP * (5 * math.sin(k * math.pi) + 2)
				local a = from:Lerp(mid, u)
				local b = mid:Lerp(tip, u)
				return a:Lerp(b, u)
			end,
			width = function(e)
				return 3.2 * math.clamp(e / 0.05, 0.4, 1)
			end,
			life = life,
			color = BODY,
			highlight = FOAM,
			thin = "far",
			ripple = 0.5,
			ignore = c.model,
			full = full(c, r.Position),
		})
		FX.after(slam, function()
			guard("slam", function()
				splashDown(c, land, 7.5, 16)
				for k = -1, 1, 2 do
					local g = groundAt(c, land.pos + right * k * 4.5 - fwd * 1.5)
					FX.after(0.06, function()
						spout(c, g, rnd(9, 12), 2.6, 0.65, right * k * 0.25)
					end)
				end
				waterRing(c, CFrame.new(land.pos), 2, 9, 1.4, 0.5, 9, true)
				ArtKit.flare(c, land.pos + UP * 2, 3.5, AQUA, 0.14)
				ArtKit.punch(c, land.pos, "heavy", AQUA)
			end)
		end)
	end)
	-- it rains back down for a moment
	cue(c, t3 + 0.45, function()
		local r = ArtKit.root(c)
		if not r then
			return
		end
		local fwd = ArtKit.basis(c)
		local mid = r.Position + fwd * L * 0.6
		every(c, 0.9, 0.07, function()
			local p = ArtKit.inDisc(mid, L * 0.55) + UP * rnd(9, 14)
			drops(c, p, -UP, 6, 2, 0.35, 0.3, true)
		end)
	end)
end

-- ------------------------------------------------------------------ X: Tide Bolt

-- The charge: a ball of the sea gathered between the hands, a ring of water whirling round it. (The flight and the
-- splash are Tide.flight: CombatFX flies the shot.)
local function tideBolt(c: Ctx)
	local hitT = c.spec.hitAt
	ArtKit.charge(c, { color = SEA, seconds = hitT, strength = 0.55 })
	cue(c, 0, function()
		local hand = ArtKit.part(c, "RightHand")
		local r = ArtKit.root(c)
		if not hand or not r or not ArtKit.seen(c, r.Position) then
			return
		end
		orbOn(hand, CFrame.new(0, -0.6, -1), 3.4, hitT, hitT + 0.05)
		-- water pulled up out of the ground into the hands, from both sides
		local g = groundAt(c, r.Position)
		local _, right = ArtKit.basis(c)
		for k = -1, 1, 2 do
			local foot = g.pos + right * k * 3.2
			WaterFX.body({
				path = function(_e, u)
					local to = ArtKit.hands(c)
					local mid = (foot + to) / 2 + right * k * 1.5
					local a = foot:Lerp(mid, u)
					local b = mid:Lerp(to, u)
					return a:Lerp(b, u)
				end,
				width = function(e)
					return 1.1
						* math.clamp(e / 0.06, 0.3, 1)
						* math.clamp((hitT - e) / 0.06, 0.2, 1)
				end,
				life = hitT,
				color = BODY,
				highlight = FOAM,
				thin = "near",
				fall = false,
				ignore = c.model,
				full = full(c, foot),
			})
			crown(c, foot, g.normal, 1.6, 9)
		end
		-- the whirl round the ball
		WaterFX.body({
			path = function(e, u)
				local at = ArtKit.hands(c)
				local a = u * TAU * 0.9 + e * 22
				local rad = 2.6 - 0.9 * math.clamp(e / hitT, 0, 1)
				return at
					+ Vector3.new(math.cos(a) * rad, math.sin(a * 0.5) * 0.5, math.sin(a) * rad)
			end,
			width = function(e)
				return 0.7 * math.clamp(e / 0.05, 0.3, 1)
			end,
			life = hitT,
			color = BODY,
			highlight = FOAM,
			thin = "far",
			fall = false,
			ignore = c.model,
			full = true,
		})
		wet(g, 4, 3.5)
	end)
	cue(c, hitT, function()
		local fwd = ArtKit.basis(c)
		local p = ArtKit.hands(c) + fwd * 1.2
		if not ArtKit.seen(c, p) then
			return
		end
		crown(c, p, -fwd, 2.6, 9, 1.4)
		shock(c, p, 0.8, 5, 0.26, fwd)
		drops(c, p, (-fwd + UP * 0.5).Unit, 16, 7, 0.4, 0.8)
		ArtKit.punch(c, p, "skill", AQUA)
	end)
end

-- The bolt in flight (CombatFX moves `p`, its -Z along the flight) and where it lands.
local function boltFlight(
	_move: string,
	d: number,
	p: BasePart,
	_pal: ArtKit.Palette,
	mine: boolean,
	others: boolean
): ((Vector3, boolean?, number?) -> (), () -> ())
	local size = math.clamp(d * 0.75, 3.6, 5)
	local handles: { FX.Handle } = {}
	local prev = FX.others
	FX.others = others
	local ball = if ArtKit.has("wball") then "wball" else "ball"
	table.insert(
		handles,
		FX.mesh(ball, {
			cf = CFrame.identity,
			size = Vector3.one * size * 0.5,
			toSize = Vector3.one * size,
			color = BODY,
			material = GLASS,
			t = 0.18,
			toT = 0.18,
			life = 30,
			sizeEase = "out",
			spin = 9,
			follow = p,
		})
	)
	table.insert(
		handles,
		FX.mesh("ball", {
			cf = CFrame.identity,
			size = Vector3.one * size * 0.2,
			toSize = Vector3.one * size * 0.42,
			color = FOAM,
			toColor = AQUA,
			material = NEON,
			t = 0.25,
			toT = 0.25,
			life = 30,
			follow = p,
		})
	)
	-- two streams winding round its wake
	local tr = FX.track(p, nil, 0.6)
	local bodies: { WaterFX.Body } = {}
	local alive = true
	for k = 0, 1 do
		table.insert(
			bodies,
			WaterFX.body({
				update = if k == 0
					then function()
						if alive and p.Parent then
							tr.record()
						end
					end
					else nil,
				path = function(e, u)
					local at = tr.at(u * 0.2)
					local ahead = tr.at(math.max(0, u * 0.2 - 0.02))
					local dir = ahead - at
					dir = if dir.Magnitude > 1e-3 then dir.Unit else Vector3.new(0, 0, -1)
					local side = dir:Cross(UP)
					side = if side.Magnitude > 1e-3 then side.Unit else Vector3.xAxis
					local upv = side:Cross(dir)
					local a = u * 9 - e * 16 + k * math.pi
					local rad = size * (0.25 + 0.5 * u)
					return at + side * math.cos(a) * rad + upv * math.sin(a) * rad
				end,
				width = function(e)
					return size * 0.34 * math.clamp(e / 0.12, 0.2, 1)
				end,
				life = 30,
				color = BODY,
				highlight = FOAM,
				thin = "far",
				ripple = 0.4,
				fall = true,
				full = mine,
			})
		)
	end
	FX.others = prev
	local last = p.Position
	local stopped = false
	local ticker = FX.tick(math.huge, function()
		if stopped or p.Parent == nil then
			return
		end
		local now = p.Position
		if (now - last).Magnitude < 6 then
			return
		end
		if FX.detail(now, mine) > 0 then
			local was = FX.others
			FX.others = others
			WaterFX.drops({
				at = now,
				dir = (last - now).Unit + UP * 0.3,
				speed = 9,
				count = 2,
				size = 0.4,
				spread = 0.8,
				color = LIGHT,
				quiet = true,
			})
			FX.others = was
		end
		last = now
	end)
	local function stop()
		if stopped then
			return
		end
		stopped = true
		alive = false
		ticker.stop()
		for _, h in handles do
			FX.release(h)
		end
		for _, b in bodies do
			b.stop(true)
		end
	end
	local function impact(at: Vector3, onFighter: boolean?)
		local from = last
		stop()
		guard("bolt impact", function()
			local c = ArtTools.fakeCtx(nil, mine, at, PAL)
			local g = FX.ground(at + UP * 2, nil, 30)
			local near = g.hit and at.Y - g.pos.Y < 7
			local back = from - at
			back = if back.Magnitude > 1e-3 then back.Unit else UP
			ArtKit.flare(c, at, 3.5, AQUA, 0.14)
			-- the burst on what it hit, facing back the way it came
			crown(
				c,
				at,
				if onFighter or not near then back else g.normal,
				5,
				if near then nil else 9
			)
			drops(c, at, (back + UP).Unit, 26, 14, 0.55, 0.9)
			shock(c, at, 1, 9, 0.34, if near then nil else back)
			for _ = 1, ArtKit.n(c, 8, at, 3) do
				froth(at, VolumeFX.dir(0.6) * rnd(10, 20) + UP * rnd(3, 9), rnd(0.8, 1.3))
			end
			if near then
				splashDown(c, g, 6, 15)
				waterRing(c, CFrame.new(g.pos), 2, 11, 1.5, 0.55, 8, true)
				for i = 1, 3 do
					local a = i / 3 * TAU + rnd(0, 1)
					local gp = FX.ground(ArtKit.onCircle(g.pos, 5, a) + UP * 2, nil, 20)
					FX.after(0.05 * i, function()
						spout(c, gp, rnd(6, 9), 1.8, 0.55)
					end)
				end
			end
			ArtKit.punch(c, at, "heavy", AQUA)
		end)
	end
	return impact, stop
end

-- ------------------------------------------------------------------ C: Undertow

-- The sea is thrown out across the ground in front in long fingers, then hauled back in: the fingers drag home,
-- everything in them with them, and the water piles up in front of the caster and collapses.
local function undertow(c: Ctx)
	local spec = c.spec
	local hitT = spec.hitAt
	local L = math.max(spec.range, 10)
	local half = math.rad(((spec.raw and (spec.raw :: any).angle) or 70) / 2)
	local haul = 0.3
	ArtKit.charge(c, { color = SEA, seconds = hitT, strength = 0.55 })
	cue(c, 0, function()
		local r = ArtKit.root(c)
		if not r then
			return
		end
		local fwd, right = ArtKit.basis(c)
		local feet = groundAt(c, r.Position)
		if not ArtKit.seen(c, feet.pos) then
			return
		end
		local floor = feet.pos + UP * 0.5
		local count = 5
		for i = 1, count do
			local a = -half + (i - 1) / (count - 1) * 2 * half
			local dir = fwd * math.cos(a) + right * math.sin(a)
			local side = dir:Cross(UP)
			local seed = rnd(0, 6)
			WaterFX.body({
				path = function(e, u)
					-- out along the ground until the hit, then dragged back to the feet
					local out: number
					if e < hitT then
						out = L * (1 - (1 - e / hitT) ^ 2.2)
					else
						out = L * (1 - ss((e - hitT) / haul)) + 1.5
					end
					local wob = math.sin(u * 7 + e * 9 + seed) * 0.7 * u
					return floor
						+ dir * (1.2 + u * out)
						+ side * wob
						+ UP * (math.sin(u * math.pi) * 1.5)
				end,
				width = function(e)
					return 2.5 * math.clamp(e / 0.06, 0.3, 1)
				end,
				life = hitT + haul,
				color = BODY,
				highlight = FOAM,
				thin = "far",
				ripple = 0.6,
				fall = false,
				ignore = c.model,
				full = full(c, floor),
			})
			-- its head splashes where it reaches the end
			FX.after(hitT - 0.03, function()
				local g = groundAt(c, feet.pos + dir * (L + 1))
				crown(c, g.pos, g.normal, 4.2)
				spout(c, g, rnd(4, 6), 1.5, 0.4)
				wet(g, 3.5, 4)
			end)
		end
		wet(feet, 5, 5)
	end)
	-- the haul
	cue(c, hitT, function()
		local r = ArtKit.root(c)
		if not r then
			return
		end
		local fwd, right = ArtKit.basis(c)
		local feet = groundAt(c, r.Position)
		if not ArtKit.seen(c, feet.pos) then
			return
		end
		-- rings of light falling back in across the fan
		for i = 0, 2 do
			ArtKit.ring(c, {
				at = feet.pos + fwd * 2 + UP * 0.5,
				r0 = L * (1.05 - 0.18 * i),
				r1 = 2,
				life = haul + 0.06 * i,
				color = AQUA,
				toColor = FOAM,
				height = 0.5,
				t0 = 0.66,
				delay = i * 0.04,
				ease = "in",
			})
		end
		-- spray torn back toward the caster off the whole fan
		for _ = 1, 4 do
			local a = rnd(-half, half)
			local dir = fwd * math.cos(a) + right * math.sin(a)
			local at = feet.pos + dir * rnd(L * 0.5, L) + UP
			drops(c, at, (-dir + UP * 0.5).Unit, 30, 5, 0.5, 0.5)
		end
		shock(c, feet.pos + fwd * L * 0.6 + UP, L * 0.5, 2, haul, UP)
		ArtKit.punch(c, feet.pos + fwd * 6, "skill", AQUA)
	end)
	-- the pile-up: the water that came home rears up in front and falls
	cue(c, hitT + haul - 0.06, function()
		local r = ArtKit.root(c)
		if not r then
			return
		end
		local fwd, right = ArtKit.basis(c)
		local g = groundAt(c, r.Position + fwd * 4.5)
		if not ArtKit.seen(c, g.pos) then
			return
		end
		local rise, hold, drop = 0.14, 0.12, 0.3
		wave(c, {
			foot = function()
				return g.pos
			end,
			dir = -fwd,
			height = function(e)
				if e < rise then
					return 1 + 7 * (1 - (1 - e / rise) ^ 2)
				end
				return 8 * (1 - 0.75 * ss((e - rise - hold) / drop))
			end,
			width = function(e)
				return 13 * (0.6 + 0.4 * math.clamp(e / rise, 0, 1))
			end,
			curl = function(e)
				return 0.25 + 0.75 * ss((e - rise * 0.5) / (hold + drop))
			end,
			life = rise + hold + drop,
			fade = drop * 0.6,
			foamTo = rise + hold + drop * 0.5,
		})
		splashDown(c, g, 4.5, 8)
		for k = -1, 1, 2 do
			local gs = groundAt(c, g.pos + right * k * 5)
			spout(c, gs, rnd(6, 8), 2, 0.55, right * k * 0.3)
		end
		FX.after(rise + hold + drop * 0.5, function()
			guard("pile", function()
				local front = groundAt(c, g.pos - fwd * 1.5)
				splashDown(c, front, 5.5)
				ArtKit.punch(c, front.pos, "heavy", AQUA)
			end)
		end)
	end)
end

-- ------------------------------------------------------------------ V: Rogue Wave

local function rogueWave(c: Ctx)
	local spec = c.spec
	local t0 = spec.hitAt
	local range = math.max(spec.range, 30)
	local speed = (spec.raw and (spec.raw :: any).speed) or 60
	local run = range / speed
	local H, W = 22, 36
	local rise = math.min(0.5, t0 * 0.5)
	local fall = 0.5
	local r = ArtKit.root(c)
	if not r then
		return
	end
	local fwd, right = ArtKit.basis(c)
	local origin = groundAt(c, r.Position)
	ArtKit.charge(c, { color = SEA, seconds = t0, strength = 1, dim = DIM })
	-- the sea rises round the caster
	cue(c, 0, function()
		if not ArtKit.seen(c, origin.pos) then
			return
		end
		local center = CFrame.new(origin.pos)
		waterRing(c, center, 2.5, 6.5, 1.5, t0, 9, true, 2.5)
		waterRing(c, center * CFrame.Angles(0, math.pi, 0), 4, 9, 1.2, t0, -7, true, 5)
		streamer(c, "RightHand", t0, 1.4, 0.22)
		streamer(c, "LeftHand", t0, 1.4, 0.22)
		wet(origin, 8, 7)
		-- jets climbing behind and beside the caster, taller and taller
		local spots = {
			-right * 6 - fwd * 2,
			right * 6 - fwd * 2,
			-right * 10 + fwd * 1,
			right * 10 + fwd * 1,
			-right * 3.5 - fwd * 5,
			right * 3.5 - fwd * 5,
		}
		for i, off in spots do
			FX.after(0.06 + i * t0 * 0.12, function()
				guard("jets", function()
					spout(
						c,
						groundAt(c, origin.pos + off),
						7 + i * 1.6,
						2.2 + i * 0.15,
						t0 - i * t0 * 0.1 + 0.3
					)
				end)
			end)
		end
		-- drops lifting off the ground everywhere, rings of light falling in
		every(c, t0, 0.06, function(e)
			local p = ArtKit.inDisc(origin.pos, 11) + UP * 0.5
			drops(c, p, UP, 10 + 16 * e / t0, 2, 0.4, 0.2, true)
		end)
		for i = 0, 2 do
			ArtKit.ring(c, {
				at = origin.pos + UP * 0.5,
				r0 = 16,
				r1 = 2,
				life = t0 * 0.34,
				color = AQUA,
				toColor = FOAM,
				height = 0.5,
				t0 = 0.66,
				delay = i * t0 * 0.3,
				ease = "in",
			})
		end
	end)
	-- the wave: it heaves up out of the ground just ahead of the caster, stands over them, then runs
	local startAt = t0 - rise
	local start = origin.pos + fwd * 5
	cue(c, startAt, function()
		if not ArtKit.seen(c, start) then
			return
		end
		local total = rise + run + fall
		local function travelled(e: number): number
			return range * math.clamp((e - rise) / run, 0, 1)
		end
		local function footAt(e: number): Vector3
			local p = start + fwd * travelled(e)
			return Vector3.new(p.X, origin.pos.Y, p.Z)
		end
		local function heightAt(e: number): number
			if e < rise then
				return 2 + (H - 2) * (1 - (1 - e / rise) ^ 2.4)
			elseif e < rise + run then
				return H
			end
			return H * (1 - 0.8 * ss((e - rise - run) / fall))
		end
		local big = wave(c, {
			foot = footAt,
			dir = fwd,
			height = heightAt,
			width = function(e)
				return W * (0.55 + 0.45 * math.clamp(e / (rise * 0.7), 0, 1))
			end,
			curl = function(e)
				if e < rise then
					return 0.12 + 0.3 * e / rise
				elseif e < rise + run then
					return 0.42 + 0.3 * (e - rise) / run
				end
				return 0.72 + 0.28 * ss((e - rise - run) / fall)
			end,
			life = total,
			fade = fall * 0.5,
			foamTo = rise + run + fall * 0.4,
		})
		-- a second, lower wave chasing it
		local lag = 0.16
		FX.after(lag + rise * 0.5, function()
			guard("second wave", function()
				wave(c, {
					foot = function(e)
						return footAt(e + rise * 0.5) - fwd * 9
					end,
					dir = fwd,
					height = function(e)
						return heightAt(e + rise * 0.5) * 0.5
					end,
					width = function()
						return W * 0.8
					end,
					curl = function(e)
						return 0.35 + 0.5 * math.clamp(e / (run + fall), 0, 1)
					end,
					life = total - rise * 0.5 - lag,
					fade = fall * 0.5,
					foamTo = total - rise * 0.5 - lag - fall * 0.5,
				})
			end)
		end)
		-- spray torn off the crest, froth tumbling down its back, the foot churning, jets bursting up along the way,
		-- the ground it crosses left soaked
		local lastJet, lastWet = 0, -100
		tick(c, rise + run, function(e)
			if e < rise * 0.6 then
				return
			end
			local x = rnd(-0.85, 0.85)
			local at = big.crest(e, x)
			if ArtKit.seen(c, at) then
				if math.random() < 0.7 then
					drops(c, at, (UP - fwd * 0.6).Unit, 18, 2, 0.6, 0.6)
				end
				for _ = 1, 2 do
					froth(
						at,
						-fwd * rnd(4, 12) + UP * rnd(2, 8) + right * rnd(-4, 4),
						rnd(1, 1.9),
						rnd(0.5, 0.9)
					)
				end
			end
			local d = travelled(e)
			if e > rise and d - lastJet > 7 then
				lastJet = d
				local side = if math.floor(d / 7) % 2 == 0 then 1 else -1
				local g = groundAt(c, footAt(e) - fwd * 5 + right * side * rnd(5, W * 0.42))
				spout(c, g, rnd(12, 18), rnd(2.6, 3.4), 0.7)
			end
			if d - lastWet > 7 then
				lastWet = d
				for k = -1, 1 do
					wet(groundAt(c, footAt(e) - fwd * 3 + right * k * W * 0.3), 8, 8)
				end
			end
		end)
	end)
	-- the release
	cue(c, t0, function()
		if not ArtKit.seen(c, start) then
			return
		end
		shock(c, start + UP * 1.5, 3, 26, 0.5)
		ArtKit.flare(c, start + UP * 8, 9, AQUA, 0.2)
		for k = -2, 2 do
			local g = groundAt(c, start + right * k * 7 - fwd * 2)
			crown(c, g.pos, g.normal, 5)
		end
		drops(c, start + UP * 6, (fwd + UP).Unit, 34, 14, 0.7, 0.9)
		ArtKit.punch(c, start, "ultimate", AQUA)
	end)
	-- the first hit, halfway
	cue(c, t0 + run * 0.5, function()
		local at = groundAt(c, start + fwd * range * 0.5)
		if not ArtKit.seen(c, at.pos) then
			return
		end
		shock(c, at.pos + UP, 3, 20, 0.45)
		ArtKit.punch(c, at.pos, "heavy", AQUA)
	end)
	-- the crash at the end of the run
	cue(c, t0 + run, function()
		local fin = groundAt(c, start + fwd * (range + 4))
		if not ArtKit.seen(c, fin.pos) then
			return
		end
		ArtKit.flare(c, fin.pos + UP * 5, 10, AQUA, 0.2)
		shock(c, fin.pos + UP, 5, 34, 0.6)
		ArtKit.dome(c, { at = fin.pos, r0 = 4, r1 = 22, life = 0.4, color = AQUA, t0 = 0.6 })
		for k = -2, 2 do
			local g = groundAt(c, fin.pos + right * k * 7 + fwd * rnd(-2, 3))
			FX.after(math.abs(k) * 0.05, function()
				guard("crash", function()
					crown(c, g.pos, g.normal, 9 - math.abs(k) * 1.5)
					spout(c, g, 26 - math.abs(k) * 5 + rnd(-2, 2), 4 - math.abs(k) * 0.5, 0.9)
					wet(g, 11, 9)
				end)
			end)
		end
		drops(c, fin.pos + UP * 5, UP, 40, 24, 0.8, 1)
		for _ = 1, ArtKit.n(c, 16, fin.pos, 6) do
			froth(
				fin.pos + UP * rnd(2, 8) + right * rnd(-14, 14),
				VolumeFX.dir(0.7) * rnd(12, 26) + UP * rnd(8, 18),
				rnd(1.4, 2.4),
				rnd(0.7, 1.1)
			)
		end
		waterRing(c, CFrame.new(fin.pos), 4, 20, 2.2, 0.7, 6, true)
		ArtKit.punch(c, fin.pos, "ultimate", AQUA)
	end)
	-- it rains down along the whole run for seconds
	cue(c, t0 + run + 0.35, function()
		local life = 3
		every(c, life, 0.05, function(e)
			local left = 1 - e / life
			if math.random() > 0.35 + 0.65 * left then
				return
			end
			local p = start
				+ fwd * rnd(range * 0.2, range + 10)
				+ right * rnd(-W * 0.5, W * 0.5)
				+ UP * rnd(14, 26)
			drops(c, p, -UP, 8, 2, 0.55, 0.25, math.random() < 0.6)
		end)
	end)
end

-- ------------------------------------------------------------------ F: Surf

-- A wave carries the caster: a swell under the feet, a bow of spray thrown off its front, a wake of two streams and
-- wet ground behind it.
local function surf(c: Ctx)
	local hitT = c.spec.hitAt
	local seconds = ArtKit.ride(c.spec)
	ArtKit.charge(c, { color = SEA, seconds = hitT, strength = 0.45 })
	cue(c, 0, function()
		local r = ArtKit.root(c)
		if not r then
			return
		end
		local g = groundAt(c, r.Position)
		if not ArtKit.seen(c, g.pos) then
			return
		end
		waterRing(c, CFrame.new(g.pos), 4, 1.5, 1.2, hitT + 0.05, 13, false, 1.5)
		wet(g, 4, 4)
	end)
	cue(c, hitT, function()
		local root = ArtKit.root(c)
		if not root or not ArtKit.seen(c, root.Position) then
			return
		end
		local g0 = groundAt(c, root.Position)
		splashDown(c, g0, 4.5, 7)
		ArtKit.punch(c, g0.pos, "skill", AQUA)
		local tr = FX.track(root, Vector3.new(0, -2.6, 0), 0.8)
		local heading = ArtKit.basis(c)
		local function dirNow(): Vector3
			local d = tr.at(0) - tr.at(0.08)
			d = Vector3.new(d.X, 0, d.Z)
			if d.Magnitude > 0.05 then
				heading = d.Unit
			end
			return heading
		end
		-- the swell under the feet
		WaterFX.body({
			update = function()
				tr.record()
			end,
			path = function(_e, u)
				local d = dirNow()
				local at = tr.at(0)
				local x = (u - 0.4) * 9
				return at - d * x + UP * (math.sin(u * math.pi) * 1.1 - 0.4)
			end,
			width = function(e)
				return 3.4 * math.clamp(e / 0.1, 0.3, 1) * math.clamp((seconds - e) / 0.15, 0.2, 1)
			end,
			life = seconds,
			color = BODY,
			highlight = FOAM,
			thin = "near",
			ripple = 0.8,
			ignore = c.model,
			full = c.mine,
		})
		-- the wake: two streams spreading behind
		for k = -1, 1, 2 do
			WaterFX.body({
				path = function(_e, u)
					local d = dirNow()
					local side = d:Cross(UP)
					local age = u * 0.42
					return tr.at(age)
						+ side * k * (0.8 + age * 9)
						+ UP * (math.sin(u * math.pi) * 0.8)
				end,
				width = function(e)
					return 1.3 * math.clamp(e / 0.1, 0.3, 1)
				end,
				life = seconds,
				color = BODY,
				highlight = FOAM,
				thin = "far",
				ripple = 0.6,
				ignore = c.model,
				full = c.mine,
			})
		end
		local last = root.Position
		every(c, seconds, 0.05, function()
			local rt = ArtKit.root(c)
			if not rt then
				return
			end
			local d = dirNow()
			local side = d:Cross(UP)
			local at = tr.at(0)
			local moved = (rt.Position - last).Magnitude
			if moved > 0.4 then
				-- the bow spray
				local k = if math.random() < 0.5 then 1 else -1
				drops(c, at + d * 3 + UP, (d * 0.4 + side * k + UP * 0.9).Unit, 18, 2, 0.5, 0.4)
				froth(at + d * 3 + UP * 0.6, (side * k + UP) * rnd(5, 9), rnd(0.7, 1.1))
			end
			if moved > 3.5 then
				last = rt.Position
				wet(groundAt(c, rt.Position), 3.5, 5)
			end
		end)
	end)
	cue(c, hitT + seconds, function()
		local root = ArtKit.root(c)
		if not root then
			return
		end
		local g = groundAt(c, root.Position)
		splashDown(c, g, 4.5, 6)
		ArtKit.punch(c, g.pos, "skill", AQUA)
	end)
end

-- ------------------------------------------------------------------ the M1 chain (the water clips Water_M1_1..4)

type M1Strike = { parts: { string }, big: boolean, sweep: number }

local M1: { M1Strike } = {
	{ parts = { "RightHand" }, big = false, sweep = -1 }, -- right palm, swept right to left
	{ parts = { "LeftHand" }, big = false, sweep = 1 }, -- left palm, swept left to right
	{ parts = { "RightHand", "LeftHand" }, big = false, sweep = 0 }, -- both palms pushed straight out
	{ parts = { "RightHand", "LeftHand" }, big = true, sweep = 0 }, -- the overhead double palm, slammed down
}

local function m1(c: Ctx)
	local spec = c.spec
	local idx = math.clamp(spec.index, 1, #M1)
	local m = M1[idx]
	local hitT = spec.hitAt
	local s = if m.big then 1.4 else 1 + (idx - 1) * 0.08
	cue(c, 0, function()
		for _, name in m.parts do
			streamer(c, name, hitT + 0.12, 1.25 * s, 0.14)
		end
	end)
	cue(c, hitT, function()
		local r = ArtKit.root(c)
		if not r then
			return
		end
		local p = Vector3.zero
		for _, name in m.parts do
			p += ArtKit.hand(c, name)
		end
		p /= #m.parts
		if not ArtKit.seen(c, p) then
			return
		end
		local fwd, right = ArtKit.basis(c)
		local d = (fwd + right * m.sweep * 0.45 + UP * 0.08).Unit
		gush(c, p + d * 0.3, d, 6 * s, 1.7 * s, 0.34)
		crown(c, p + d * 5.5 * s, -d, 2.6 * s, 9, 1.3)
		drops(c, p + d * 4, (d + UP * 0.6).Unit, 22, math.floor(6 * s), 0.42, 0.7)
		shock(c, p + d * 3, 0.6, 3.6 * s, 0.24, d)
		if m.big then
			-- the finisher: the water comes down in front and bursts
			local g = groundAt(c, r.Position + fwd * 5.5)
			splashDown(c, g, 5.2, 9)
			for k = -1, 1, 2 do
				local gs = groundAt(c, g.pos + right * k * 4)
				spout(c, gs, rnd(5, 7), 1.8, 0.5, right * k * 0.3)
			end
			waterRing(c, CFrame.new(g.pos), 1.5, 7, 1.2, 0.45, 9, true)
			ArtKit.flare(c, g.pos + UP * 2, 3, AQUA, 0.12)
			ArtKit.punch(c, g.pos, "skill", AQUA)
		else
			local g = groundAt(c, p + d * 5)
			if g.hit and p.Y - g.pos.Y < 8 then
				wet(g, 2.6 * s, 3)
			end
			ArtKit.punch(c, p, "light", AQUA)
		end
	end)
end

-- ------------------------------------------------------------------ hits

-- Every hit Tide lands: the water bursts on the body in a crown facing back at the caster, drops fly, the victim is
-- soaked (water runs off them for a moment) and the ground under them is wet; heavy hits and up throw a jet up
-- under them.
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
		local cam = workspace.CurrentCamera
		local back = if cam then cam.CFrame.Position - chest else UP
		back = Vector3.new(back.X, 0, back.Z)
		back = if back.Magnitude > 1e-3 then back.Unit else UP
		crown(c, chest, back, 2.4 * s, 9, 1.3)
		drops(c, chest, (back + UP).Unit, 20 + 4 * s, math.floor(7 * s), 0.4 + 0.05 * s, 0.9)
		shock(c, chest, 0.6, 3.2 * s, 0.26, back)
		for _ = 1, ArtKit.n(c, math.floor(2 + 2 * s), p, 2) do
			froth(
				chest,
				VolumeFX.dir(0.5) * rnd(8, 14) + UP * rnd(3, 7),
				rnd(0.6, 1) * math.sqrt(s)
			)
		end
		local g = FX.ground(p, victim)
		wet(g, 2.4 * s, 4)
		-- soaked: water runs off the body
		local soak = 0.8 + 0.3 * s
		every(c, soak, 0.09, function()
			local part = FX.partOf(victim, ArtTools.BODY[math.random(1, #ArtTools.BODY)])
			if part then
				drops(c, part.Position, -UP, 3, 1, 0.3, 0.4, true)
			end
		end)
		if s >= 1.5 then
			spout(c, g, 5 + 2.5 * s, 1.2 + 0.5 * s, 0.55)
			waterRing(c, CFrame.new(g.pos), 1, 3 * s, 0.9, 0.4, 9, true)
		end
		ArtTools.bodyFlash(kit, c, victim, SEA, FOAM, 0.4, 0.3)
		if FX.isMine(victim) then
			FX.shake(0.3 * s)
			FX.flash(SEA, 0.06 * s, 0.3)
		end
		FX.others = prev
	end)
end

-- ------------------------------------------------------------------ the module

local MOVES: { [string]: (Ctx) -> () } = {
	water_whip = waterWhip,
	tide_bolt = tideBolt,
	undertow = undertow,
	rogue_wave = rogueWave,
	surf = surf,
}

local Tide: ArtsRegistry.ArtModule = {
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
	flies = { tide_bolt = true },
	flight = boltFlight,
	hit = hit,
}

return Tide
