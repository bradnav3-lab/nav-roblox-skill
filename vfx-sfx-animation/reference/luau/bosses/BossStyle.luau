--!strict
-- BossStyle: what makes each boss's attacks its own (the user, 2026-12-03: "further areas and bosses look cooler, with
-- cooler attacks"; 2026-12-02: boss effects "to the Arts' standard"). Client/Game/BossFX draws every attack by its
-- kind (a shot, a fall, a wave, a line, a run, a hit) and asks here, by boss and attack name, for that boss's own
-- pieces: what flies, what it leaves in the air behind it, what it does where it lands, what comes out of the ground,
-- what a run tears up. Made from the spectacle kit's 3D pieces (Fighting/ArtKit, FX, ArtTools, WaterFX), never a
-- circle on the ground: a thing on its way IS the warning (the user's rule), so a geyser's ground bubbles and a
-- lightning strike's cloud gathers for exactly as long as a rock would have been falling.
--
--   Queen Bee        honey: amber globs that splat into sticky puddles; a golden dive; honey flung off its spin
--   Armadillo        sand: a rooster tail behind its roll, a sandblast, a burst of earth where it digs out
--   Emperor Penguin  ice: icicles that stick in the ground and shatter, snowballs, an ice trail under its slide
--   Crocodile        swamp water: geysers out of bubbling ground, a muddy wave, spray off its death roll
--   Gorilla          jungle: a boulder that bursts, rocks hopping along its pound's wave, leaves shaken loose
--   Boxing Kangaroo  boxing: star bursts on every punch, a rising column on its uppercut, a red kick wave
--   Storm Eagle      lightning: bolts from gathered clouds, feather blades trailing sparks, a storm funnel
--   Crystal Spider   crystal: shards that grow where they land, spikes in clusters, a ring of crystal on its pounce
--   Lava Rhino       lava: a burning trail, a fissure of fire, a molten boulder, meteors that leave lava pools
--
-- A hook that returns true has drawn everything: BossFX adds nothing of its own there. Every hook is called under
-- pcall by BossFX, so a mistake here costs one effect, never a fight.

local Fighting = script.Parent.Parent:WaitForChild("Fighting")
local ArtKit = require(Fighting:WaitForChild("ArtKit")) :: any
local ArtTools = require(Fighting:WaitForChild("ArtTools")) :: any
local FX = require(Fighting:WaitForChild("FX")) :: any
local T = require(Fighting:WaitForChild("FXTemplates")) :: any
local WaterFX = require(Fighting:WaitForChild("WaterFX")) :: any

local BossStyle = {}

export type Move = {
	-- a shot
	shot: ((c: any, from: Vector3, size: number, time: number) -> BasePart)?,
	aim: boolean?, -- the piece flies point first (its +Y along the flight) instead of tumbling
	trail: ((c: any, p: Vector3, dir: Vector3) -> ())?,
	land: ((c: any, at: Vector3, r: number) -> boolean?)?,
	-- a fall (or something out of the ground in a fall's time)
	tell: ((c: any, at: Vector3, seconds: number) -> ())?,
	drop: ((c: any, from: Vector3, size: number, time: number) -> BasePart)?,
	noDrop: boolean?, -- nothing falls: the tell is the whole warning
	down: boolean?, -- the piece falls point first
	strike: ((c: any, at: Vector3, r: number) -> boolean?)?,
	-- a line of things out of the ground
	spike: ((c: any, at: Vector3, i: number) -> ())?,
	-- a run
	run: ((c: any, p: Vector3, dir: Vector3) -> ())?,
	-- a hit moment (a punch, a slam, a spin, a cone, a run's end, a call)
	hit: ((c: any, at: Vector3, dir: Vector3, r: number, index: number) -> boolean?)?,
	-- a wave racing out
	band: Color3?,
	wave: ((c: any, g: any, r: number) -> ())?,
	-- a whirl that pulls
	whirl: ((c: any, center: Vector3, radius: number, seconds: number) -> ())?,
}

local UP = Vector3.yAxis
local TAU = math.pi * 2
local WHITE = Color3.new(1, 1, 1)
local GLASS, NEON = Enum.Material.Glass, Enum.Material.Neon
local PLASTIC, SLATE = Enum.Material.SmoothPlastic, Enum.Material.Slate
local ROCKS = { "rock_a", "rock_b", "rock_c" }

local function rnd(a: number, b: number): number
	return a + (b - a) * math.random()
end

local function hex(s: string): Color3
	return Color3.fromHex(s)
end

type Stage = {
	toCF: CFrame?,
	toSize: Vector3?,
	toColor: Color3?,
	life: number,
	ease: string?,
	sizeEase: string?,
	t: number?,
	toT: number?,
	fadeAt: number?,
}
type Staged = {
	cf: CFrame,
	size: Vector3,
	color: Color3,
	material: Enum.Material?,
	spin: number?,
	stages: { Stage },
}

-- One kit piece through its stages (up, standing, gone): ArtTools.staged, with its stages typed
local function staged(name: string, o: Staged)
	ArtTools.staged(name, o)
end

-- a kit piece, or what stands in for it until the kit has loaded
local function piece(name: string, fallback: string): string
	return if ArtKit.has(name) then name else fallback
end

local function flatDir(a: number): Vector3
	return Vector3.new(math.cos(a), 0, math.sin(a))
end

-- ------------------------------------------------------------------ the shared pieces

-- Something soft lying on the ground (honey, lava, a heap of snow, a pool): it spreads fast, lies there, and goes.
local function puddle(
	at: Vector3,
	r: number,
	color: Color3,
	life: number,
	material: Enum.Material,
	t: number?,
	toColor: Color3?
)
	staged(piece("orb", "ball"), {
		cf = CFrame.new(at + Vector3.new(0, 0.1, 0)),
		size = Vector3.new(r * 0.4, 0.3, r * 0.4),
		color = color,
		material = material,
		stages = {
			{ toSize = Vector3.new(r * 2, 0.45, r * 2), life = 0.16, ease = "back", t = t or 0.08 },
			{ toSize = Vector3.new(r * 1.9, 0.32, r * 1.9), life = life * 0.7, toColor = toColor },
			{
				toSize = Vector3.new(r * 1.1, 0.08, r * 1.1),
				life = life * 0.3,
				toT = 1,
				ease = "in",
			},
		},
	})
end

type Scatter = {
	up: number?,
	life: number?,
	toColor: Color3?,
	long: number?, -- how many times as long (Y) as wide
	dir: Vector3?, -- thrown this way (else all round)
	grav: number?,
}

-- Pieces thrown out of a point, tumbling and falling.
local function scatter(
	c: any,
	at: Vector3,
	name: string,
	n: number,
	size: number,
	color: Color3,
	material: Enum.Material,
	speed: number,
	o: Scatter?
)
	local opts: Scatter = o or {}
	for _ = 1, ArtKit.n(c, n, at, 2) do
		local out = flatDir(math.random() * TAU)
		if opts.dir then
			out = (opts.dir + out * 0.6).Unit
		end
		local v = out * speed * rnd(0.4, 1) + UP * speed * rnd(0.6, 1.2) * (opts.up or 1)
		local s = size * rnd(0.6, 1.3)
		FX.mesh(name, {
			cf = CFrame.new(at) * ArtTools.spinCF(),
			size = Vector3.new(s, s * (opts.long or 1), s),
			color = color,
			toColor = opts.toColor,
			material = material,
			t = 0,
			toT = 1,
			fadeAt = 0.7,
			life = opts.life or rnd(0.7, 1.1),
			vel = v,
			grav = opts.grav or 80,
			tumble = Vector3.new(rnd(-8, 8), rnd(-8, 8), rnd(-8, 8)),
		})
	end
end

-- A spike out of the ground (ice, crystal): up with a jolt, standing for `hold`, then thin and gone. `lean` tips it
-- out of true, `yaw` turns the lean.
local function spikeUp(
	at: Vector3,
	h: number,
	w: number,
	color: Color3,
	material: Enum.Material,
	lean: number,
	yaw: number,
	hold: number,
	toColor: Color3?
)
	local tilt = CFrame.Angles(0, yaw, 0) * CFrame.Angles(lean, 0, 0)
	staged(piece("fx_shard", "shard"), {
		cf = CFrame.new(at - Vector3.new(0, h * 0.55, 0)) * tilt,
		size = Vector3.new(w * 0.6, h * 0.5, w * 0.6),
		color = color,
		material = material,
		stages = {
			{
				toCF = CFrame.new(at) * tilt * CFrame.new(0, h * 0.42, 0),
				toSize = Vector3.new(w, h, w),
				life = 0.12,
				ease = "back",
				t = 0.05,
			},
			{ life = hold, toColor = toColor },
			{ toSize = Vector3.new(w * 0.4, h * 0.8, w * 0.4), toT = 1, life = 0.2 },
		},
	})
end

-- A thing that flies: an unseen carrier BossFX moves every frame, with kit pieces riding it.
local function carrier(from: Vector3, time: number): BasePart
	return ArtTools.carrier(CFrame.new(from), time + 0.3)
end

type Rider = {
	size: Vector3,
	color: Color3,
	material: Enum.Material,
	offset: CFrame?,
	t: number?,
	spin: number?,
	toColor: Color3?,
}

local function ride(body: BasePart, name: string, time: number, o: Rider)
	FX.mesh(name, {
		cf = o.offset or CFrame.new(),
		follow = body,
		size = o.size,
		color = o.color,
		toColor = o.toColor,
		material = o.material,
		t = o.t or 0,
		toT = o.t or 0,
		spin = o.spin,
		life = time + 0.25,
	})
end

local function emit(
	at: Vector3,
	tpl: any,
	count: number,
	color: Color3 | ColorSequence,
	scale: number
)
	if tpl then
		FX.emit(CFrame.new(at), tpl, { count = count, color = color, scale = scale })
	end
end

-- A ring flat on the ground, and one standing in the air facing `dir`.
local function ring(
	c: any,
	at: Vector3,
	r0: number,
	r1: number,
	color: Color3,
	life: number,
	up: Vector3?
)
	ArtKit.ring(c, {
		at = at,
		up = up,
		r0 = r0,
		r1 = r1,
		life = life,
		color = color,
		material = GLASS,
		t0 = 0.2,
	})
end

-- Lightning from the sky to a point: the bolt, its flash on the ground, what it scorches.
local function lightning(c: any, at: Vector3, color: Color3, size: number)
	local g = ArtKit.ground(c, at)
	local top = g.pos + Vector3.new(rnd(-6, 6), 62, rnd(-6, 6))
	ArtKit.bolt(
		c,
		top,
		g.pos,
		{ width = 0.5 + size * 0.09, color = color, branches = 2, flicker = 2 }
	)
	ArtKit.flare(c, g.pos + Vector3.new(0, 1.5, 0), size * 1.1, color, 0.3)
	ArtKit.ring(c, {
		at = g.pos + Vector3.new(0, 0.5, 0),
		r0 = 1,
		r1 = size * 1.5,
		life = 0.35,
		color = color,
		t0 = 0.1,
	})
	emit(
		g.pos + Vector3.new(0, 1, 0),
		T.sparks,
		ArtKit.n(c, 18, g.pos, 5),
		FX.ramp(WHITE, color),
		1.4
	)
	pcall(ArtKit.crater, c, g, size * 0.45, { glow = color, rocks = 5, life = 2.2 })
	ArtKit.punch(c, g.pos, "heavy", color)
end

-- Fire standing up out of a point for a moment.
local function firePillar(c: any, at: Vector3, h: number, w: number, hot: Color3, deep: Color3)
	local names = { piece("ak_flame_b", "flame"), piece("ak_flame_a", "flame") }
	for i, name in names do
		local k = if i == 1 then 1 else 0.65
		staged(name, {
			cf = CFrame.new(at + Vector3.new(0, h * 0.1, 0)) * CFrame.Angles(0, rnd(0, TAU), 0),
			size = Vector3.new(w * 0.5 * k, h * 0.2, w * 0.5 * k),
			color = if i == 1 then hot else WHITE,
			material = NEON,
			spin = if i == 1 then 5 else -7,
			stages = {
				{
					toCF = CFrame.new(at + Vector3.new(0, h * 0.5 * k, 0)),
					toSize = Vector3.new(w * k, h * k, w * k),
					life = 0.1,
					ease = "expo",
					t = 0.1,
				},
				{
					life = 0.3,
					toColor = deep,
					toSize = Vector3.new(w * 0.8 * k, h * 1.1 * k, w * 0.8 * k),
				},
				{
					toSize = Vector3.new(w * 0.2 * k, h * 1.3 * k, w * 0.2 * k),
					toT = 1,
					life = 0.22,
				},
			},
		})
	end
	emit(
		at + Vector3.new(0, 1, 0),
		T.fireBurst or T.flames,
		ArtKit.n(c, 8, at, 3),
		FX.ramp(hot, deep),
		1.3
	)
	emit(at + Vector3.new(0, 1.5, 0), T.embers, ArtKit.n(c, 10, at, 3), FX.ramp(hot, deep), 1.2)
	ArtKit.light(at + Vector3.new(0, 3, 0), hot, w * 5, 4, 0.5)
end

-- A burst of fire where something molten lands: the ball, the pool it leaves, the smoke after.
local function eruption(c: any, at: Vector3, r: number, hot: Color3, deep: Color3)
	local g = ArtKit.ground(c, at)
	ArtKit.flare(c, g.pos + Vector3.new(0, 2, 0), r * 1.3, hot, 0.36)
	ArtKit.dome(c, {
		at = g.pos,
		r0 = 1.5,
		r1 = r * 1.15,
		life = 0.4,
		color = hot,
		toColor = deep,
		material = NEON,
		t0 = 0.25,
		squash = 0.7,
	})
	puddle(g.pos, r * 0.75, hot, 2.6, NEON, 0.05, deep)
	pcall(ArtKit.crater, c, g, r * 0.6, { glow = hot, rocks = 9, life = 3.2 })
	scatter(
		c,
		g.pos + Vector3.new(0, 1, 0),
		ROCKS[math.random(1, 3)],
		8,
		r * 0.16,
		hex("2B2226"),
		SLATE,
		34,
		{
			toColor = deep,
		}
	)
	emit(
		g.pos + Vector3.new(0, 1.5, 0),
		T.fireBurst or T.flames,
		ArtKit.n(c, 12, g.pos, 4),
		FX.ramp(hot, deep),
		1.8
	)
	emit(
		g.pos + Vector3.new(0, 1.5, 0),
		T.embers,
		ArtKit.n(c, 22, g.pos, 6),
		FX.ramp(hot, deep),
		1.5
	)
	FX.after(0.25, function()
		emit(g.pos + Vector3.new(0, 3, 0), T.smoke, ArtKit.n(c, 6, g.pos, 2), hex("3B3238"), 2.4)
	end)
	ArtKit.punch(c, g.pos, "heavy", hot)
end

-- Water thrown up where something hits it or bursts out of it.
local function splash(c: any, at: Vector3, r: number, color: Color3, speed: number)
	WaterFX.crown(at, UP, r * 0.9, color)
	WaterFX.drops({
		at = at + Vector3.new(0, 0.5, 0),
		dir = UP,
		speed = speed,
		count = ArtKit.n(c, 14, at, 4),
		size = 0.55,
		spread = 0.75,
		color = color,
		quiet = true,
	})
	emit(
		at + Vector3.new(0, 1.5, 0),
		T.waterSpray or T.droplets,
		ArtKit.n(c, 10, at, 3),
		FX.ramp(WHITE, color),
		1.4
	)
	WaterFX.wet(at, UP, r * 1.2, 4)
end

-- Leaves shaken out of the air (the jungle's own): feathers of the kit, green, drifting down.
local LEAF = { hex("4E9A3A"), hex("7FBF3F"), hex("2F6B2A"), hex("B7C94A") }
local function leaves(c: any, at: Vector3, n: number, spread: number, speed: number)
	local name = piece("ak_feather", "block")
	for _ = 1, ArtKit.n(c, n, at, 2) do
		local out = flatDir(math.random() * TAU)
		local s = rnd(0.7, 1.3)
		FX.mesh(name, {
			cf = CFrame.new(at + out * rnd(0, spread) + UP * rnd(2, 9)) * ArtTools.spinCF(),
			size = Vector3.new(s * 0.45, s, 0.06),
			color = LEAF[math.random(1, #LEAF)],
			material = PLASTIC,
			t = 0,
			toT = 1,
			fadeAt = 0.8,
			life = rnd(1.2, 2.1),
			vel = out * speed * rnd(0.3, 1) + UP * speed * rnd(0.2, 0.9),
			grav = 13,
			tumble = Vector3.new(rnd(-8, 8), rnd(-8, 8), rnd(-8, 8)),
		})
	end
end

-- A comic-book star where a fist lands: streaks thrown out of a white pop, a ring facing the blow.
local function star(c: any, at: Vector3, dir: Vector3, size: number, color: Color3)
	local name = piece("streak", "block")
	local side = dir:Cross(UP)
	side = if side.Magnitude > 1e-3 then side.Unit else Vector3.xAxis
	local n = ArtKit.n(c, 9, at, 5)
	for i = 1, n do
		local a = (i / n) * TAU + rnd(-0.2, 0.2)
		local d = (side * math.cos(a) + UP * math.sin(a)).Unit
		local len = size * rnd(0.9, 1.6)
		FX.mesh(name, {
			cf = ArtKit.along(at + d * size * 0.25, d),
			toCF = ArtKit.along(at + d * (size * 0.4 + len * 0.6), d),
			size = Vector3.new(size * 0.16, len * 0.4, size * 0.16),
			toSize = Vector3.new(size * 0.04, len, size * 0.04),
			color = WHITE,
			toColor = color,
			material = NEON,
			t = 0,
			toT = 1,
			fadeAt = 0.35,
			life = 0.2,
			ease = "expo",
		})
	end
	ArtKit.flare(c, at, size * 0.7, color, 0.2)
	ring(c, at, size * 0.2, size * 1.1, WHITE, 0.25, dir)
end

-- ------------------------------------------------------------------ the bosses

local STYLE: { [string]: { [string]: Move } } = {}

-- Queen Bee: honey ---------------------------------------------------------------------------------------------
do
	local HONEY, DEEP, PALE = hex("FFB627"), hex("D97A0B"), hex("FFE7A0")
	local function splat(c: any, at: Vector3, r: number)
		local g = ArtKit.ground(c, at)
		puddle(g.pos, r * 0.8, HONEY, 2.4, GLASS, 0.12, DEEP)
		WaterFX.crown(g.pos, UP, r * 0.7, HONEY)
		scatter(
			c,
			g.pos + Vector3.new(0, 0.6, 0),
			piece("droplet", "ball"),
			9,
			0.7,
			HONEY,
			GLASS,
			22,
			{
				toColor = DEEP,
				long = 1.3,
			}
		)
		ring(c, g.pos + Vector3.new(0, 0.4, 0), 1, r * 1.3, PALE, 0.3)
		emit(
			g.pos + Vector3.new(0, 1, 0),
			T.droplets or T.drips,
			ArtKit.n(c, 10, g.pos, 3),
			FX.ramp(PALE, HONEY),
			1.3
		)
		ArtKit.punch(c, g.pos, "skill", HONEY)
	end
	STYLE.queen_bee = {
		honey = {
			shot = function(_c, from, size, time)
				local body = carrier(from, time)
				local orb = piece("orb", "ball")
				ride(
					body,
					orb,
					time,
					{ size = Vector3.one * size * 1.25, color = HONEY, material = GLASS, t = 0.12 }
				)
				ride(
					body,
					orb,
					time,
					{ size = Vector3.one * size * 0.7, color = PALE, material = NEON, t = 0.35 }
				)
				return body
			end,
			trail = function(c, p, _dir)
				if math.random() < 0.6 then
					scatter(
						c,
						p,
						piece("droplet", "ball"),
						1,
						0.45,
						HONEY,
						GLASS,
						4,
						{ up = 0.2, life = 0.5, long = 1.4 }
					)
				end
				emit(p, T.drips or T.droplets, 1, FX.ramp(PALE, HONEY), 0.9)
			end,
			land = function(c, at, r)
				splat(c, at, r)
				return true
			end,
		},
		dive = {
			run = function(c, p, dir)
				emit(p + UP * 5, T.windStreak or T.sparks, 2, PALE, 1.5)
				emit(
					p + UP * rnd(3, 8) - dir * 2,
					T.twinkle or T.sparks,
					2,
					FX.ramp(WHITE, HONEY),
					1.1
				)
				if math.random() < 0.35 then
					ring(c, p + UP * 6, 2, 7, HONEY, 0.25, dir)
				end
			end,
			hit = function(c, at, dir, _r, index)
				if index >= 2 then
					ring(c, at + UP * 5, 2, 12, HONEY, 0.35, dir)
					scatter(
						c,
						at + UP * 2,
						piece("droplet", "ball"),
						8,
						0.6,
						HONEY,
						GLASS,
						26,
						{ long = 1.3 }
					)
				end
				return false
			end,
		},
		spin = {
			hit = function(c, at, _dir, r, _index)
				-- honey flung off it all round
				local g = ArtKit.ground(c, at)
				for i = 1, ArtKit.n(c, 7, at, 4) do
					local d = flatDir(i / 7 * TAU + rnd(-0.3, 0.3))
					local to = g.pos + d * r * rnd(0.55, 0.95)
					FX.after(rnd(0.02, 0.12), function()
						puddle(to, rnd(1.4, 2.4), HONEY, 1.8, GLASS, 0.12, DEEP)
					end)
				end
				scatter(
					c,
					at + UP * 5,
					piece("droplet", "ball"),
					14,
					0.7,
					HONEY,
					GLASS,
					38,
					{ up = 0.5, long = 1.3 }
				)
				ring(c, at + UP * 5, 3, r, HONEY, 0.35)
				return false
			end,
		},
		bees = {
			hit = function(c, at, _dir, _r, _index)
				for _ = 1, 3 do
					local p = at + flatDir(math.random() * TAU) * rnd(5, 11) + UP * rnd(4, 9)
					emit(p, T.twinkle or T.sparks, ArtKit.n(c, 8, p, 3), FX.ramp(WHITE, HONEY), 1.3)
					ring(c, p, 0.5, 4, HONEY, 0.3)
				end
				return false
			end,
		},
	}
end

-- Armadillo: sand ------------------------------------------------------------------------------------------------
do
	local SAND, PALE, ROCK = hex("E8C89A"), hex("F6E3BE"), hex("B98A55")
	local function plume(c: any, at: Vector3, size: number)
		emit(at + UP, T.dust or T.dustSoft, ArtKit.n(c, 8, at, 3), FX.ramp(PALE, SAND), size)
		emit(at + UP * 0.6, T.pebbles or T.dustSoft, ArtKit.n(c, 6, at, 2), ROCK, 1)
	end
	STYLE.armadillo = {
		roll = {
			run = function(c, p, dir)
				-- a rooster tail of sand thrown up behind it
				scatter(
					c,
					p - dir * 3 + UP * 0.6,
					ROCKS[math.random(1, 3)],
					2,
					0.5,
					ROCK,
					SLATE,
					20,
					{ dir = -dir, life = 0.6 }
				)
				emit(p - dir * 4 + UP * 2, T.dust or T.dustSoft, 3, FX.ramp(PALE, SAND), 2.2)
			end,
			hit = function(c, at, _dir, _r, index)
				if index >= 2 then
					plume(c, at, 2.6)
					ring(c, at + UP * 0.5, 2, 12, SAND, 0.4)
				end
				return false
			end,
		},
		tailwhip = {
			hit = function(c, at, dir, r, _index)
				-- the sweep itself: a crescent of sand racing round
				local name = piece("fx_crescent", "crescent")
				FX.mesh(name, {
					cf = CFrame.lookAt(at + UP * 3, at + UP * 3 + dir)
						* CFrame.Angles(0, math.rad(-80), 0),
					toCF = CFrame.lookAt(at + UP * 3, at + UP * 3 + dir)
						* CFrame.Angles(0, math.rad(200), 0),
					size = Vector3.new(r * 1.2, 0.3, r * 2),
					toSize = Vector3.new(r * 1.5, 0.3, r * 2.4),
					color = PALE,
					toColor = SAND,
					material = GLASS,
					t = 0.25,
					toT = 1,
					fadeAt = 0.5,
					life = 0.32,
				})
				for i = 1, ArtKit.n(c, 8, at, 4) do
					plume(c, at + flatDir(i / 8 * TAU) * r * 0.8, 1.8)
				end
				return false
			end,
		},
		dig = {
			hit = function(c, at, _dir, r, _index)
				-- it bursts out of the ground: a mound thrown up, earth in the air
				local g = ArtKit.ground(c, at)
				staged(piece("ak_mound", "dome"), {
					cf = CFrame.new(g.pos),
					size = Vector3.new(r * 0.5, 0.4, r * 0.5),
					color = ROCK,
					material = Enum.Material.Sand,
					stages = {
						{
							toSize = Vector3.new(r * 1.5, r * 0.35, r * 1.5),
							life = 0.14,
							ease = "back",
							t = 0,
						},
						{ life = 0.9 },
						{ toSize = Vector3.new(r * 1.6, 0.2, r * 1.6), toT = 1, life = 0.5 },
					},
				})
				scatter(
					c,
					g.pos + UP,
					ROCKS[math.random(1, 3)],
					14,
					r * 0.11,
					ROCK,
					SLATE,
					46,
					{ up = 1.3, life = 1.2 }
				)
				for i = 1, 6 do
					plume(c, g.pos + flatDir(i / 6 * TAU) * r * 0.5, 3)
				end
				ArtKit.sheet(c, g.pos + UP * 6, T.dust or T.dustSoft, 8, SAND, 4)
				return false
			end,
		},
		sand = {
			hit = function(c, at, dir, _r, _index)
				-- a sandblast: sheets and grit thrown down the cone
				for i = 1, ArtKit.n(c, 7, at, 3) do
					local p = at
						+ dir * (4 + i * 3.4)
						+ UP * rnd(2, 5)
						+ dir:Cross(UP) * rnd(-1, 1) * i * 0.9
					FX.after(i * 0.025, function()
						emit(p, T.dust or T.dustSoft, 2, FX.ramp(PALE, SAND), 2 + i * 0.25)
					end)
				end
				scatter(
					c,
					at + dir * 4 + UP * 3,
					ROCKS[math.random(1, 3)],
					10,
					0.4,
					ROCK,
					SLATE,
					52,
					{
						dir = dir,
						up = 0.25,
						life = 0.7,
					}
				)
				return false
			end,
		},
	}
end

-- Emperor Penguin: ice -----------------------------------------------------------------------------------------
do
	local ICE, FROST, DEEP, SNOW = hex("BDEBFF"), hex("EAF6FF"), hex("6FBCE8"), hex("FFFFFF")
	local SNOWMAT = Enum.Material.Snow
	local function shatter(c: any, at: Vector3, n: number, size: number)
		scatter(
			c,
			at,
			piece("fx_shard", "shard"),
			n,
			size,
			ICE,
			GLASS,
			30,
			{ long = 2.4, life = 0.8 }
		)
		emit(at + UP, T.frostMist or T.dustSoft, ArtKit.n(c, 6, at, 2), FROST, 1.8)
		emit(at + UP, T.twinkle or T.sparks, ArtKit.n(c, 8, at, 3), FX.ramp(WHITE, ICE), 1)
	end
	local function snowBurst(c: any, at: Vector3, r: number)
		local g = ArtKit.ground(c, at)
		scatter(
			c,
			g.pos + UP * 0.6,
			piece("orb", "ball"),
			10,
			r * 0.22,
			SNOW,
			SNOWMAT,
			24,
			{ life = 0.8 }
		)
		puddle(g.pos, r * 0.7, SNOW, 1.6, SNOWMAT, 0, FROST)
		ring(c, g.pos + UP * 0.4, 1, r * 1.4, FROST, 0.3)
		emit(g.pos + UP, T.frostMist or T.dustSoft, ArtKit.n(c, 8, g.pos, 3), FROST, 2.2)
		ArtKit.punch(c, g.pos, "skill", ICE)
	end
	STYLE.penguin = {
		slide = {
			run = function(c, p, dir)
				-- the ice it lays down under itself, and the snow it throws aside
				local g = ArtKit.ground(c, p)
				FX.mesh(piece("ak_plate", "block"), {
					cf = CFrame.lookAt(g.pos + UP * 0.08, g.pos + UP * 0.08 + dir)
						* CFrame.Angles(math.rad(90), 0, 0),
					size = Vector3.new(7, 5, 0.12),
					toSize = Vector3.new(6, 4, 0.05),
					color = ICE,
					toColor = FROST,
					material = GLASS,
					t = 0.25,
					toT = 1,
					fadeAt = 0.6,
					life = 1.5,
				})
				local side = dir:Cross(UP)
				for _, s in { -1, 1 } do
					emit(p + side * s * 4 + UP, T.frostMist or T.dustSoft, 1, FROST, 1.8)
				end
				if math.random() < 0.5 then
					scatter(
						c,
						p + UP,
						piece("orb", "ball"),
						2,
						0.6,
						SNOW,
						SNOWMAT,
						14,
						{ dir = -dir, life = 0.5 }
					)
				end
			end,
			hit = function(c, at, _dir, _r, index)
				if index >= 2 then
					snowBurst(c, at, 7)
				end
				return false
			end,
		},
		icicles = {
			down = true,
			drop = function(_c, from, size, time)
				local body = carrier(from, time)
				ride(body, piece("fx_shard", "shard"), time, {
					size = Vector3.new(size * 0.7, size * 3.2, size * 0.7),
					color = ICE,
					material = GLASS,
					t = 0.12,
				})
				return body
			end,
			strike = function(c, at, r)
				-- it sticks, point down, stands a moment and shatters
				local g = ArtKit.ground(c, at)
				local h = r * 2.4
				staged(piece("fx_shard", "shard"), {
					cf = ArtKit.along(g.pos + UP * h * 0.38, -UP)
						* CFrame.Angles(rnd(-0.12, 0.12), 0, rnd(-0.12, 0.12)),
					size = Vector3.new(r * 0.55, h, r * 0.55),
					color = ICE,
					material = GLASS,
					stages = { { life = 1.0, t = 0.12, toColor = DEEP } },
				})
				ring(c, g.pos + UP * 0.4, 1, r * 1.5, FROST, 0.3)
				puddle(g.pos, r * 0.8, FROST, 1.4, GLASS, 0.45)
				emit(g.pos + UP, T.frostMist or T.dustSoft, ArtKit.n(c, 6, g.pos, 2), FROST, 2)
				scatter(
					c,
					g.pos + UP,
					piece("fx_shard", "shard"),
					5,
					0.5,
					ICE,
					GLASS,
					22,
					{ long = 2.2, life = 0.6 }
				)
				FX.after(1.0, function()
					shatter(c, g.pos + UP * h * 0.4, 9, 0.7)
				end)
				ArtKit.punch(c, g.pos, "skill", ICE)
				return true
			end,
		},
		slam = {
			spike = function(c, at, i)
				local g = ArtKit.ground(c, at)
				local h = 7 + (i % 3) * 1.6
				spikeUp(g.pos, h, 2.6, ICE, GLASS, rnd(-0.25, 0.25), rnd(0, TAU), 1.1, DEEP)
				spikeUp(
					g.pos + flatDir(rnd(0, TAU)) * 1.6,
					h * 0.55,
					1.6,
					FROST,
					GLASS,
					rnd(0.2, 0.5),
					rnd(0, TAU),
					1.1,
					ICE
				)
				emit(g.pos + UP, T.frostMist or T.dustSoft, 3, FROST, 1.8)
				FX.after(1.3, function()
					shatter(c, g.pos + UP * h * 0.4, 4, 0.55)
				end)
			end,
		},
		snowballs = {
			shot = function(_c, from, size, time)
				local body = carrier(from, time)
				ride(
					body,
					piece("orb", "ball"),
					time,
					{ size = Vector3.one * size * 1.3, color = SNOW, material = SNOWMAT }
				)
				return body
			end,
			trail = function(_c, p, _dir)
				emit(p, T.frostMist or T.dustSoft, 1, FROST, 1)
			end,
			land = function(c, at, r)
				snowBurst(c, at, r)
				return true
			end,
		},
		chicks = {
			hit = function(c, at, _dir, _r, _index)
				for _ = 1, 3 do
					local p = at + flatDir(math.random() * TAU) * rnd(5, 11)
					snowBurst(c, p, 3)
				end
				return false
			end,
		},
	}
end

-- Crocodile: swamp water ---------------------------------------------------------------------------------------
do
	local WATER, MUD, FOAM = hex("6FA98C"), hex("6B5A3A"), hex("DDEBD2")
	STYLE.crocodile = {
		chomp = {
			hit = function(c, at, dir, r, _index)
				local g = ArtKit.ground(c, at)
				splash(c, g.pos, r * 0.8, WATER, 30)
				scatter(
					c,
					g.pos + UP,
					piece("orb", "ball"),
					8,
					0.7,
					MUD,
					PLASTIC,
					28,
					{ life = 0.8 }
				)
				-- the snap: two white arcs closing on the spot
				local name = piece("ak_arc", "crescent")
				for _, s in { -1, 1 } do
					FX.mesh(name, {
						cf = CFrame.lookAt(at + UP * (4 + s * 3), at + UP * (4 + s * 3) + dir)
							* CFrame.Angles(0, 0, if s > 0 then 0 else math.pi),
						toCF = CFrame.lookAt(at + UP * 4, at + UP * 4 + dir)
							* CFrame.Angles(0, 0, if s > 0 then 0 else math.pi),
						size = Vector3.new(r * 1.4, r * 0.7, 0.4),
						color = WHITE,
						toColor = FOAM,
						material = NEON,
						t = 0.1,
						toT = 1,
						fadeAt = 0.5,
						life = 0.22,
						ease = "expo",
					})
				end
				return false
			end,
		},
		roll = {
			hit = function(c, at, _dir, r, _index)
				-- water wound round the roll and thrown off it
				local g = ArtKit.ground(c, at)
				FX.mesh(piece("ak_helix", "spiral"), {
					cf = CFrame.new(g.pos + UP * 3),
					size = Vector3.new(r * 0.8, 5, r * 0.8),
					toSize = Vector3.new(r * 2, 7, r * 2),
					color = FOAM,
					toColor = WATER,
					material = GLASS,
					spin = 14,
					t = 0.3,
					toT = 1,
					fadeAt = 0.4,
					life = 0.45,
				})
				for i = 1, ArtKit.n(c, 6, at, 3) do
					local d = flatDir(i / 6 * TAU + rnd(-0.3, 0.3))
					WaterFX.drops({
						at = g.pos + UP * 2 + d * 3,
						dir = (d + UP * 0.5).Unit,
						speed = 34,
						count = 4,
						size = 0.6,
						spread = 0.3,
						color = WATER,
						quiet = true,
					})
				end
				WaterFX.wet(g.pos, UP, r, 4)
				return false
			end,
		},
		tail = {
			band = WATER,
			wave = function(c, g, r)
				-- the front of a wave of swamp water: foam on its crest, drops thrown ahead
				for _ = 1, 2 do
					local p = g.pos + flatDir(math.random() * TAU) * r
					emit(p + UP * 1.6, T.foam or T.mist or T.dustSoft, 1, FOAM, 1.6)
					if math.random() < 0.3 then
						WaterFX.crown(p, UP, 2.4, WATER, 1.4, 6)
					end
				end
				if math.random() < 0.25 then
					local p = g.pos + flatDir(math.random() * TAU) * r
					scatter(
						c,
						p + UP,
						piece("orb", "ball"),
						1,
						0.6,
						MUD,
						PLASTIC,
						16,
						{ life = 0.6 }
					)
				end
			end,
		},
		geysers = {
			noDrop = true,
			tell = function(c, at, seconds)
				-- the ground bubbles and darkens where it is about to blow
				local g = ArtKit.ground(c, at)
				WaterFX.wet(g.pos, UP, 5, seconds + 3)
				ArtKit.every(c, seconds, 0.08, function()
					local p = g.pos + flatDir(math.random() * TAU) * rnd(0, 3.2)
					FX.mesh(piece("orb", "ball"), {
						cf = CFrame.new(p + UP * 0.2),
						size = Vector3.one * 0.3,
						toSize = Vector3.one * rnd(0.9, 1.7),
						color = FOAM,
						toColor = WATER,
						material = GLASS,
						t = 0.3,
						toT = 1,
						fadeAt = 0.75,
						life = rnd(0.2, 0.34),
						ease = "out",
					})
					emit(p + UP * 0.8, T.mist or T.dustSoft, 1, FOAM, 0.9)
				end)
			end,
			strike = function(c, at, r)
				local g = ArtKit.ground(c, at)
				local h = 26
				for i, k in { 1, 0.62 } do
					staged(piece("pillar", "cylinder"), {
						cf = CFrame.new(g.pos + UP * 1) * CFrame.Angles(0, rnd(0, TAU), 0),
						size = Vector3.new(r * 0.7 * k, 2, r * 0.7 * k),
						color = if i == 1 then WATER else FOAM,
						material = GLASS,
						spin = if i == 1 then 3 else -5,
						stages = {
							{
								toCF = CFrame.new(g.pos + UP * h * 0.5 * k),
								toSize = Vector3.new(r * 0.95 * k, h * k, r * 0.95 * k),
								life = 0.16,
								ease = "expo",
								t = if i == 1 then 0.3 else 0.55,
							},
							{
								life = 0.45,
								toSize = Vector3.new(r * 0.8 * k, h * 1.05 * k, r * 0.8 * k),
							},
							{
								toCF = CFrame.new(g.pos + UP * h * 0.2 * k),
								toSize = Vector3.new(r * 0.3 * k, h * 0.4 * k, r * 0.3 * k),
								toT = 1,
								life = 0.3,
								ease = "in",
							},
						},
					})
				end
				splash(c, g.pos, r, WATER, 44)
				-- the head of the column breaks into spray and rains back down
				FX.after(0.18, function()
					WaterFX.drops({
						at = g.pos + UP * h,
						dir = UP,
						speed = 26,
						count = ArtKit.n(c, 16, g.pos, 5),
						size = 0.6,
						spread = 0.9,
						color = WATER,
						quiet = true,
					})
					emit(
						g.pos + UP * h,
						T.waterSpray or T.mist or T.dustSoft,
						ArtKit.n(c, 8, g.pos, 3),
						FX.ramp(WHITE, WATER),
						2
					)
				end)
				ring(c, g.pos + UP * 0.5, 1, r * 1.6, FOAM, 0.35)
				ArtKit.punch(c, g.pos, "heavy", WATER)
				return true
			end,
		},
	}
end

-- Gorilla: the jungle --------------------------------------------------------------------------------------------
do
	local STONE, MOSS, GOLD, DIRT = hex("6E6A66"), hex("5C7A3A"), hex("FFD24A"), hex("7A5A3A")
	STYLE.gorilla = {
		pound = {
			band = DIRT,
			wave = function(c, g, r)
				-- the ground lifts in a ring as the wave passes: rocks hop along its front
				for _ = 1, 2 do
					local p = g.pos + flatDir(math.random() * TAU) * r
					local s = rnd(0.9, 1.9)
					FX.mesh(ROCKS[math.random(1, 3)], {
						cf = CFrame.new(p + UP * 0.2) * ArtTools.spinCF(),
						size = Vector3.one * s,
						color = if math.random() < 0.3 then MOSS else STONE,
						material = SLATE,
						t = 0,
						toT = 1,
						fadeAt = 0.75,
						life = 0.6,
						vel = UP * rnd(16, 26) + flatDir(math.random() * TAU) * 4,
						grav = 90,
						tumble = Vector3.new(rnd(-6, 6), rnd(-6, 6), rnd(-6, 6)),
					})
				end
				if math.random() < 0.4 then
					leaves(c, g.pos + flatDir(math.random() * TAU) * r, 1, 2, 9)
				end
			end,
		},
		throw = {
			shot = function(_c, from, size, time)
				local body = carrier(from, time)
				ride(
					body,
					"rock_a",
					time,
					{ size = Vector3.one * size * 2.1, color = STONE, material = SLATE }
				)
				ride(body, "rock_c", time, {
					size = Vector3.one * size * 1.3,
					color = MOSS,
					material = SLATE,
					offset = CFrame.new(size * 0.5, size * 0.4, 0) * CFrame.Angles(0.6, 0.4, 0),
				})
				return body
			end,
			trail = function(_c, p, _dir)
				if math.random() < 0.5 then
					emit(p, T.dustSoft, 1, DIRT, 1.2)
				end
			end,
			land = function(c, at, r)
				-- it bursts: its pieces thrown wide, the ground broken, leaves shaken loose
				local g = ArtKit.ground(c, at)
				scatter(
					c,
					g.pos + UP * 1.5,
					"rock_b",
					12,
					r * 0.2,
					STONE,
					SLATE,
					44,
					{ life = 1.1 }
				)
				scatter(c, g.pos + UP * 1.5, "rock_c", 6, r * 0.14, MOSS, SLATE, 36, { life = 1 })
				leaves(c, g.pos, 12, r, 16)
				ArtKit.flare(c, g.pos + UP * 2, r * 0.8, GOLD, 0.25)
				return false
			end,
		},
		charge = {
			run = function(c, p, dir)
				local g = ArtKit.ground(c, p)
				if ArtKit.has("ak_crack") and math.random() < 0.5 then
					FX.mesh("ak_crack", {
						cf = CFrame.new(g.pos + UP * 0.06) * CFrame.Angles(0, rnd(0, TAU), 0),
						size = Vector3.new(5, 0.1, 5),
						toSize = Vector3.new(7, 0.1, 7),
						color = hex("241C16"),
						material = PLASTIC,
						t = 0.1,
						toT = 1,
						fadeAt = 0.6,
						life = 1.6,
					})
				end
				emit(p - dir * 3 + UP * 1.5, T.dustSoft, 2, DIRT, 2.2)
				if math.random() < 0.5 then
					leaves(c, p, 1, 5, 12)
				end
			end,
			hit = function(c, at, _dir, _r, index)
				if index >= 2 then
					leaves(c, at, 10, 8, 16)
				end
				return false
			end,
		},
		monkeys = {
			hit = function(c, at, _dir, _r, _index)
				leaves(c, at, 22, 14, 14)
				ring(c, at + UP * 8, 2, 16, GOLD, 0.4)
				return false
			end,
		},
	}
end

-- Boxing Kangaroo: the ring --------------------------------------------------------------------------------------
do
	local RED, GOLD, DUST = hex("FF4A3D"), hex("FFD24A"), hex("C9663F")
	STYLE.kangaroo = {
		combo = {
			hit = function(c, at, dir, r, index)
				-- left, right, left: each punch its own star, a little to one side of the last
				local side = dir:Cross(UP) * (if index % 2 == 0 then 1.6 else -1.6)
				local p = at + UP * 4 + side
				star(c, p, dir, r * 0.75, if index >= 3 then GOLD else RED)
				emit(p, T.shockPuff or T.dustSoft, 2, WHITE, 1.4)
				ArtKit.punch(c, p, if index >= 3 then "heavy" else "skill", RED)
				return index < 3 -- the last one also breaks the ground (BossFX's own impact)
			end,
		},
		uppercut = {
			hit = function(c, at, dir, r, _index)
				-- a column of force going up with the fist
				local g = ArtKit.ground(c, at)
				local name = piece("streak", "block")
				for i = 1, ArtKit.n(c, 7, at, 4) do
					local p = g.pos + flatDir(i / 7 * TAU) * rnd(0.6, 2.2)
					FX.mesh(name, {
						cf = ArtKit.along(p + UP * 2, UP),
						toCF = ArtKit.along(p + UP * rnd(12, 20), UP),
						size = Vector3.new(0.7, 3, 0.7),
						toSize = Vector3.new(0.15, rnd(9, 15), 0.15),
						color = WHITE,
						toColor = GOLD,
						material = NEON,
						t = 0,
						toT = 1,
						fadeAt = 0.4,
						life = 0.32,
						ease = "expo",
						delay = i * 0.01,
					})
				end
				for i = 1, 3 do
					ArtKit.ring(c, {
						at = g.pos + UP * (2 + i * 4.5),
						r0 = 1,
						r1 = r * (1.1 - i * 0.2),
						life = 0.32,
						color = if i == 1 then WHITE else GOLD,
						material = GLASS,
						t0 = 0.2,
						delay = i * 0.05,
					})
				end
				star(c, g.pos + UP * 5, dir, r * 0.8, GOLD)
				return false
			end,
		},
		jumpkick = {
			hit = function(c, at, _dir, r, _index)
				local g = ArtKit.ground(c, at)
				ArtKit.dome(c, {
					at = g.pos,
					r0 = 2,
					r1 = r * 1.2,
					life = 0.4,
					color = RED,
					toColor = GOLD,
					material = NEON,
					t0 = 0.45,
					squash = 0.45,
				})
				for i = 1, ArtKit.n(c, 10, at, 5) do
					local d = flatDir(i / 10 * TAU)
					emit(g.pos + d * r * 0.7 + UP, T.dust or T.dustSoft, 2, DUST, 2.2)
				end
				star(c, g.pos + UP * 2, UP, r * 0.7, GOLD)
				return false
			end,
		},
		tailkick = {
			hit = function(c, at, dir, r, index)
				-- the tail's sweep: a red crescent through the air, one way and then back
				local way = if index % 2 == 1 then 1 else -1
				local base = CFrame.lookAt(at + UP * 4, at + UP * 4 + dir)
				FX.mesh(piece("fx_crescent", "crescent"), {
					cf = base * CFrame.Angles(0, math.rad(-70 * way), 0),
					toCF = base * CFrame.Angles(0, math.rad(70 * way), 0),
					size = Vector3.new(r * 1.1, 0.25, r * 1.9),
					toSize = Vector3.new(r * 1.4, 0.25, r * 2.3),
					color = WHITE,
					toColor = RED,
					material = NEON,
					t = 0.15,
					toT = 1,
					fadeAt = 0.4,
					life = 0.24,
				})
				star(c, at + UP * 4, dir, r * 0.6, RED)
				return false
			end,
		},
	}
end

-- Storm Eagle: lightning ---------------------------------------------------------------------------------------
do
	local BOLT, GOLD, CLOUD, STORM = hex("7FD8FF"), hex("FFE14D"), hex("4A5670"), hex("9DB2D6")
	local function spark(p: Vector3, n: number)
		emit(p, T.sparks, n, FX.ramp(WHITE, BOLT), 1.1)
	end
	STYLE.eagle = {
		dive = {
			run = function(c, p, dir)
				-- lightning runs from it to the ground as it comes
				if math.random() < 0.55 then
					local g = ArtKit.ground(c, p + dir:Cross(UP) * rnd(-5, 5))
					ArtKit.bolt(
						c,
						p + UP * rnd(5, 9),
						g.pos,
						{ width = 0.35, color = BOLT, life = 0.14, glow = false }
					)
					spark(g.pos + UP * 0.6, 3)
				end
				emit(p + UP * 5, T.windStreak or T.sparks, 2, WHITE, 1.6)
			end,
			hit = function(c, at, _dir, r, index)
				if index >= 2 then
					lightning(c, at, BOLT, r)
				end
				return false
			end,
		},
		feathers = {
			aim = true,
			shot = function(_c, from, size, time)
				local body = carrier(from, time)
				ride(body, piece("ak_feather", "streak"), time, {
					size = Vector3.new(size * 0.7, size * 2.6, 0.15),
					color = GOLD,
					material = NEON,
				})
				ride(body, piece("streak", "block"), time, {
					size = Vector3.new(0.2, size * 3.4, 0.2),
					color = BOLT,
					material = NEON,
					t = 0.3,
					offset = CFrame.new(0, -size * 1.4, 0),
				})
				return body
			end,
			trail = function(_c, p, _dir)
				if math.random() < 0.6 then
					spark(p, 1)
				end
			end,
			land = function(c, at, r)
				local g = ArtKit.ground(c, at)
				ArtKit.bolt(c, g.pos + UP * 26 + flatDir(rnd(0, TAU)) * 4, g.pos, {
					width = 0.5,
					color = BOLT,
					branches = 1,
				})
				spark(g.pos + UP, ArtKit.n(c, 12, g.pos, 4))
				ring(c, g.pos + UP * 0.4, 0.5, r * 1.4, BOLT, 0.28)
				-- the feather stands in the ground a moment
				FX.mesh(piece("ak_feather", "streak"), {
					cf = ArtKit.along(g.pos + UP * 1.6, UP)
						* CFrame.Angles(rnd(-0.4, 0.4), rnd(0, TAU), 0),
					size = Vector3.new(1.4, 4.4, 0.12),
					color = GOLD,
					material = NEON,
					t = 0,
					toT = 1,
					fadeAt = 0.6,
					life = 0.9,
				})
				ArtKit.punch(c, g.pos, "skill", BOLT)
				return true
			end,
		},
		tornado = {
			whirl = function(c, center, radius, seconds)
				local g = ArtKit.ground(c, center)
				local funnel = piece("ak_funnel", "spiral")
				for i, s in
					{
						{ k = 1, color = STORM, t = 0.6, spin = 7 },
						{ k = 0.7, color = WHITE, t = 0.8, spin = -10 },
					}
				do
					staged(funnel, {
						cf = CFrame.new(g.pos + UP * 2),
						size = Vector3.new(radius * 0.5 * s.k, 3, radius * 0.5 * s.k),
						color = s.color,
						material = if i == 1 then GLASS else NEON,
						spin = s.spin,
						stages = {
							{
								toCF = CFrame.new(g.pos + UP * 15),
								toSize = Vector3.new(radius * 1.5 * s.k, 30, radius * 1.5 * s.k),
								life = 0.3,
								ease = "back",
								t = s.t,
							},
							{ life = math.max(0.1, seconds - 0.6) },
							{
								toSize = Vector3.new(radius * 0.4 * s.k, 34, radius * 0.4 * s.k),
								toT = 1,
								life = 0.3,
							},
						},
					})
				end
				-- feathers and sparks carried round it, a bolt down its middle now and then
				ArtKit.every(c, seconds, 0.09, function()
					local a = math.random() * TAU
					local p = g.pos + flatDir(a) * radius * rnd(0.3, 0.9) + UP * rnd(1, 20)
					FX.mesh(piece("ak_feather", "streak"), {
						cf = CFrame.new(p) * ArtTools.spinCF(),
						size = Vector3.new(0.6, 1.6, 0.06),
						color = GOLD,
						material = PLASTIC,
						t = 0,
						toT = 1,
						fadeAt = 0.6,
						life = 0.55,
						vel = flatDir(a + math.pi / 2) * 30 + UP * 9,
						grav = 0,
						tumble = Vector3.new(rnd(-9, 9), rnd(-9, 9), rnd(-9, 9)),
					})
					if math.random() < 0.22 then
						ArtKit.bolt(c, g.pos + UP * rnd(22, 30), g.pos + flatDir(a) * rnd(0, 4), {
							width = 0.4,
							color = BOLT,
							life = 0.16,
						})
						spark(g.pos + UP, 4)
					end
				end)
			end,
		},
		screech = {
			noDrop = true,
			tell = function(c, at, seconds)
				-- a storm cloud gathers over the spot, flickering, and sparks climb toward it
				local g = ArtKit.ground(c, at)
				local top = g.pos + UP * 46
				staged(piece("ak_cloud", "orb"), {
					cf = CFrame.new(top) * CFrame.Angles(0, rnd(0, TAU), 0),
					size = Vector3.new(4, 2, 4),
					color = CLOUD,
					material = PLASTIC,
					stages = {
						{ toSize = Vector3.new(15, 6, 14), life = seconds, t = 0.35, ease = "out" },
						{ toSize = Vector3.new(18, 4, 17), toT = 1, life = 0.5 },
					},
				})
				ArtKit.every(c, seconds, 0.11, function()
					ArtKit.light(top - UP * 2, BOLT, 26, 2.5, 0.1)
					emit(
						top + flatDir(rnd(0, TAU)) * rnd(0, 5) - UP * 2,
						T.sparks,
						1,
						FX.ramp(WHITE, BOLT),
						1.2
					)
					emit(
						g.pos + flatDir(rnd(0, TAU)) * rnd(0, 3) + UP * 0.8,
						T.twinkle or T.sparks,
						1,
						BOLT,
						0.9
					)
				end)
			end,
			strike = function(c, at, r)
				lightning(c, at, BOLT, r * 1.3)
				return true
			end,
		},
	}
end

-- Crystal Spider: crystal --------------------------------------------------------------------------------------
do
	local VIOLET, PINK, PALE = hex("7B4FD6"), hex("FF5AE0"), hex("F3E6FF")
	local function sparkle(c: any, at: Vector3, n: number)
		emit(at, T.twinkle or T.sparks, ArtKit.n(c, n, at, 3), FX.ramp(WHITE, PINK), 1.2)
	end
	local function cluster(c: any, at: Vector3, h: number, n: number, hold: number)
		local g = ArtKit.ground(c, at)
		spikeUp(g.pos, h, h * 0.3, VIOLET, NEON, rnd(-0.15, 0.15), rnd(0, TAU), hold, PINK)
		for i = 1, n do
			local a = i / n * TAU + rnd(-0.4, 0.4)
			spikeUp(
				g.pos + flatDir(a) * h * 0.2,
				h * rnd(0.4, 0.65),
				h * 0.2,
				if i % 2 == 0 then PINK else VIOLET,
				GLASS,
				rnd(0.35, 0.7),
				-a + math.pi / 2,
				hold,
				VIOLET
			)
		end
		sparkle(c, g.pos + UP * h * 0.5, 8)
		ArtKit.light(g.pos + UP * 2, PINK, h * 3, 3, hold)
		FX.after(hold + 0.12, function()
			scatter(
				c,
				g.pos + UP * h * 0.4,
				piece("fx_shard", "shard"),
				n + 3,
				0.5,
				PINK,
				NEON,
				28,
				{
					long = 2.4,
					life = 0.7,
					toColor = VIOLET,
				}
			)
			sparkle(c, g.pos + UP * h * 0.4, 6)
		end)
	end
	STYLE.spider = {
		shards = {
			aim = true,
			shot = function(_c, from, size, time)
				local body = carrier(from, time)
				ride(body, piece("fx_shard", "shard"), time, {
					size = Vector3.new(size * 0.7, size * 2.8, size * 0.7),
					color = VIOLET,
					material = NEON,
				})
				ride(body, piece("fx_shard", "shard"), time, {
					size = Vector3.new(size * 0.35, size * 3.2, size * 0.35),
					color = PALE,
					material = NEON,
					t = 0.2,
				})
				return body
			end,
			trail = function(_c, p, _dir)
				if math.random() < 0.6 then
					emit(p, T.twinkle or T.sparks, 1, FX.ramp(WHITE, PINK), 0.9)
				end
			end,
			land = function(c, at, r)
				cluster(c, at, r * 1.1, 3, 0.8)
				ring(c, at + UP * 0.4, 0.5, r * 1.3, PINK, 0.28)
				ArtKit.punch(c, at, "skill", PINK)
				return true
			end,
		},
		spikes = {
			spike = function(c, at, i)
				cluster(c, at, 6.5 + (i % 3) * 1.5, 2, 1.1)
			end,
		},
		flurry = {
			hit = function(c, at, dir, r, index)
				-- four legs, four cuts: crossed slashes of light
				local name = piece("ak_slash", "crescent")
				local roll = math.rad(({ 35, -35, 70, -70 })[(index - 1) % 4 + 1])
				local base = CFrame.lookAt(at + UP * 4, at + UP * 4 + dir)
					* CFrame.Angles(0, 0, roll)
				FX.mesh(name, {
					cf = base,
					size = Vector3.new(r * 0.6, 0.1, r * 0.4),
					toSize = Vector3.new(r * 2.2, 0.1, r * 1.2),
					color = WHITE,
					toColor = PINK,
					material = NEON,
					t = 0,
					toT = 1,
					fadeAt = 0.3,
					life = 0.2,
					ease = "expo",
				})
				sparkle(c, at + UP * 4, 5)
				return index < 4
			end,
		},
		pounce = {
			hit = function(c, at, _dir, r, _index)
				-- a crown of crystal thrown up round where it lands
				local g = ArtKit.ground(c, at)
				local n = ArtKit.n(c, 9, at, 5)
				for i = 1, n do
					local a = i / n * TAU
					local p = g.pos + flatDir(a) * r * 0.7
					FX.after(i * 0.012, function()
						spikeUp(
							p,
							rnd(5, 8),
							2,
							if i % 2 == 0 then VIOLET else PINK,
							NEON,
							0.55,
							-a + math.pi / 2,
							0.9,
							if i % 2 == 0 then PINK else VIOLET
						)
					end)
				end
				ArtKit.dome(c, {
					at = g.pos,
					r0 = 2,
					r1 = r * 1.1,
					life = 0.4,
					color = PINK,
					toColor = VIOLET,
					material = NEON,
					t0 = 0.5,
					squash = 0.5,
				})
				sparkle(c, g.pos + UP * 3, 16)
				FX.after(1.1, function()
					for i = 1, n do
						local p = g.pos + flatDir(i / n * TAU) * r * 0.7 + UP * 3
						scatter(
							c,
							p,
							piece("fx_shard", "shard"),
							2,
							0.45,
							PINK,
							NEON,
							22,
							{ long = 2.2, life = 0.6 }
						)
					end
				end)
				return false
			end,
		},
		spiderlings = {
			hit = function(c, at, _dir, _r, _index)
				-- threads let down from above, a glitter where each lands
				for _ = 1, 4 do
					local p = at + flatDir(math.random() * TAU) * rnd(5, 12)
					local g = ArtKit.ground(c, p)
					FX.mesh(piece("streak", "block"), {
						cf = ArtKit.along(g.pos + UP * 16, UP),
						size = Vector3.new(0.12, 32, 0.12),
						toSize = Vector3.new(0.04, 32, 0.04),
						color = PALE,
						material = NEON,
						t = 0.2,
						toT = 1,
						fadeAt = 0.5,
						life = 0.7,
					})
					sparkle(c, g.pos + UP, 6)
				end
				return false
			end,
		},
	}
end

-- Lava Rhino: lava -----------------------------------------------------------------------------------------------
do
	local HOT, DEEP, CORE, ASH = hex("FFC21A"), hex("FF4A12"), hex("FFF1B0"), hex("2B2226")
	local function molten(body: BasePart, time: number, size: number, meteor: boolean)
		ride(body, if meteor then piece("ak_meteor", "rock_c") else "rock_a", time, {
			size = Vector3.one * size * 2,
			color = ASH,
			material = SLATE,
		})
		ride(
			body,
			piece("orb", "ball"),
			time,
			{ size = Vector3.one * size * 1.55, color = HOT, material = NEON, t = 0.15 }
		)
		ride(
			body,
			piece("orb", "ball"),
			time,
			{ size = Vector3.one * size * 2.5, color = DEEP, material = NEON, t = 0.8 }
		)
	end
	local function fireTrail(p: Vector3, scale: number)
		emit(p, T.fireTongue or T.flames, 2, FX.ramp(CORE, HOT, DEEP), scale)
		emit(p, T.embers, 2, FX.ramp(HOT, DEEP), scale * 0.8)
		if math.random() < 0.4 then
			emit(p, T.smoke, 1, ASH, scale * 1.2)
		end
	end
	STYLE.rhino = {
		charge = {
			run = function(c, p, dir)
				-- the ground burns where it has been
				local g = ArtKit.ground(c, p - dir * 3)
				if math.random() < 0.75 then
					local h = rnd(3, 5.5)
					staged(piece("ak_flame_a", "flame"), {
						cf = CFrame.new(g.pos + UP * h * 0.25) * CFrame.Angles(0, rnd(0, TAU), 0),
						size = Vector3.new(1.6, h * 0.3, 1.6),
						color = HOT,
						material = NEON,
						stages = {
							{
								toCF = CFrame.new(g.pos + UP * h * 0.5),
								toSize = Vector3.new(2.4, h, 2.4),
								life = 0.1,
								t = 0.15,
							},
							{ life = 0.7, toColor = DEEP, toSize = Vector3.new(2, h * 0.8, 2) },
							{ toSize = Vector3.new(0.6, h * 0.3, 0.6), toT = 1, life = 0.35 },
						},
					})
					puddle(g.pos, rnd(1.6, 2.6), DEEP, 1.4, NEON, 0.25, ASH)
				end
				fireTrail(p - dir * 2 + UP * 2, 1.6)
			end,
			hit = function(c, at, _dir, r, index)
				if index >= 2 then
					eruption(c, at, r * 0.9, HOT, DEEP)
					return true
				end
				return false
			end,
		},
		stomp = {
			spike = function(c, at, i)
				-- the fissure: the ground splits and burns, fire stands out of it
				local g = ArtKit.ground(c, at)
				if ArtKit.has("ak_crack") then
					FX.mesh("ak_crack", {
						cf = CFrame.new(g.pos + UP * 0.08) * CFrame.Angles(0, rnd(0, TAU), 0),
						size = Vector3.new(6, 0.12, 6),
						toSize = Vector3.new(8, 0.12, 8),
						color = HOT,
						toColor = ASH,
						material = NEON,
						t = 0,
						toT = 1,
						fadeAt = 0.7,
						life = 2.4,
					})
				end
				firePillar(c, g.pos, 9 + (i % 3) * 2, 3.4, HOT, DEEP)
				puddle(g.pos, 2.4, HOT, 2, NEON, 0.1, DEEP)
				scatter(
					c,
					g.pos + UP,
					ROCKS[math.random(1, 3)],
					3,
					0.6,
					ASH,
					SLATE,
					26,
					{ toColor = DEEP, life = 0.7 }
				)
			end,
		},
		boulder = {
			shot = function(_c, from, size, time)
				local body = carrier(from, time)
				molten(body, time, size, false)
				return body
			end,
			trail = function(_c, p, _dir)
				fireTrail(p, 1.5)
			end,
			land = function(c, at, r)
				eruption(c, at, r, HOT, DEEP)
				return true
			end,
		},
		meteors = {
			tell = function(c, at, seconds)
				-- heat rises off the spot it is coming for
				local g = ArtKit.ground(c, at)
				ArtKit.every(c, seconds, 0.1, function()
					emit(
						g.pos + flatDir(rnd(0, TAU)) * rnd(0, 3.5) + UP * 0.6,
						T.embers,
						1,
						FX.ramp(HOT, DEEP),
						1
					)
				end)
			end,
			drop = function(_c, from, size, time)
				local body = carrier(from, time)
				molten(body, time, size * 1.2, true)
				return body
			end,
			trail = function(_c, p, _dir)
				fireTrail(p, 2.1)
			end,
			strike = function(c, at, r)
				eruption(c, at, r * 1.2, HOT, DEEP)
				firePillar(c, at, 14, 4, HOT, DEEP)
				return true
			end,
		},
	}
end

-- The boss's own way of doing this attack, or nil: BossFX draws it by its kind alone.
function BossStyle.of(bossId: string, attack: string): Move?
	local boss = STYLE[bossId]
	return if boss then boss[attack] else nil
end

return BossStyle
