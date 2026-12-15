--!strict
-- ChickenFX: the chicken boss's effects, made the Arts' way (docs/bosses/chicken.md; the user, 2026-12-02: "the vfx
-- for the fights follow the avatar haul pipeline even for the first bos the vfx needs to be amazing"). Built on the
-- fighting system's spectacle kit (Fighting/ArtKit, FX, FXTemplates): effect time, the art kit's 3D pieces
-- (ak_feather, rings, domes, cracks), ground waves, clods of the real ground, screen beats. Every move has its four
-- phases: the wind-up (the only warning: no circles, the user's rule), the release, the impact, the aftermath.
--
-- BossClient calls these from the server's BossEvent; t0 is the server time the move began, so a late arrival skips
-- what is long over and everything lines up with the clip and the server's hits (config bosses.chicken.attacks).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage.Shared
local EconomyConfig = require(Shared.EconomyConfig) :: any
local Fighting = script.Parent.Parent.Fighting
local ArtKit = require(Fighting.ArtKit)
local FX = require(Fighting.FX)
local T = require(Fighting.FXTemplates) :: any
local Sfx = require(script.Parent.Parent.Sfx)

local ChickenFX = {}

local CFG = EconomyConfig.bosses.chicken
local A = CFG.attacks

-- How far its sounds carry (Sfx.at: full volume inside `near`, gone past `far`): it is a 20-stud bird
local NEAR = { near = 24, far = 220 }
local LOUD = { near = 34, far = 300 }

local PAL = {
	FEATHER = Color3.fromRGB(250, 248, 242),
	CREAM = Color3.fromRGB(255, 243, 217),
	FURY = Color3.fromRGB(255, 60, 40),
	COMB = Color3.fromRGB(231, 48, 45),
	DUST = Color3.fromRGB(214, 190, 150),
	DIRT = Color3.fromRGB(150, 108, 70),
	WIND = Color3.fromRGB(235, 245, 255),
	GOLD = Color3.fromRGB(255, 214, 100),
}

-- ------------------------------------------------------------------ the boss's body

local function rootOf(model: Model): BasePart?
	local r = model.PrimaryPart
	return if r and r:IsA("BasePart") then r else nil
end

-- Its feet on the ground (the hurtbox floats 1 stud up).
local function feet(model: Model): Vector3
	local r = rootOf(model)
	if not r then
		return Vector3.zero
	end
	return r.Position - Vector3.new(0, r.Size.Y / 2 + 1, 0)
end

-- A bone's place in the world (its animated place: the head moves with the clip).
local function bone(model: Model, name: string): Vector3?
	local b = model:FindFirstChild(name, true)
	if b and b:IsA("Bone") then
		return b.TransformedWorldCFrame.Position
	end
	return nil
end

local function dirOf(yaw: number): Vector3
	return Vector3.new(-math.sin(yaw), 0, -math.cos(yaw))
end

local function head(model: Model, yaw: number): Vector3
	local scale = CFG.height / 11.5
	return bone(model, "Head") or (feet(model) + dirOf(yaw) * 2 * scale + Vector3.new(0, 15, 0))
end

-- The kit's context for a boss move: the boss is the "caster", everyone near sees it in full.
local function ctx(model: Model, t0: number, yaw: number, point: Vector3?): ArtKit.Ctx
	return {
		model = model,
		spec = { around = "target", hitAt = 0, hits = 1, activeFor = 0, kind = "boss", raw = {} } :: any,
		dir = dirOf(yaw),
		point = point or feet(model),
		late = math.max(0, workspace:GetServerTimeNow() - t0),
		mine = true,
		pal = nil :: any,
	}
end

-- A screen beat for anyone near (the boss is nobody's own: it is felt by distance from the camera).
local function beat(at: Vector3, strength: number)
	local cam = workspace.CurrentCamera
	if not cam then
		return
	end
	local d = (cam.CFrame.Position - at).Magnitude
	local k = math.clamp(1 - (d - 20) / 100, 0, 1) * strength
	if k <= 0.02 then
		return
	end
	FX.shake(1.3 * k)
	if k > 0.3 then
		FX.fovKick(7 * k, 0.05, 0.45)
	end
	ArtKit.bloom(0.5 * k, 0.04, 0.12, 0.6)
end

-- ------------------------------------------------------------------ farmyard pieces

-- Feathers off the bird: the art kit's 3D feather, tumbling and seesawing down on a light gravity.
local function feathers(
	c: ArtKit.Ctx,
	at: Vector3,
	n: number,
	speed: number,
	push: Vector3?,
	spread: number?
)
	if not ArtKit.has("ak_feather") then
		return
	end
	local count = ArtKit.n(c, n, at, 1)
	for _ = 1, count do
		local dir = Vector3.new(math.random() - 0.5, math.random() * 0.8 + 0.2, math.random() - 0.5)
		dir = if dir.Magnitude > 1e-3 then dir.Unit else Vector3.yAxis
		local v = dir * speed * (0.5 + math.random() * 0.7) + (push or Vector3.zero)
		local s = 0.8 + math.random() * 0.7
		local at2 = at
			+ Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5)
				* (spread or 2)
		FX.mesh("ak_feather", {
			cf = CFrame.new(at2)
				* CFrame.Angles(math.random() * 6, math.random() * 6, math.random() * 6),
			size = Vector3.new(0.6, 1.9, 0.18) * s,
			color = if math.random() < 0.15 then Color3.fromRGB(226, 222, 212) else PAL.FEATHER,
			material = Enum.Material.SmoothPlastic,
			t = 0,
			toT = 1,
			fadeAt = 0.7,
			life = 1.8 + math.random() * 1.2,
			vel = v,
			grav = 9 + math.random() * 6,
			tumble = Vector3.new(
				math.random() * 6 - 3,
				math.random() * 8 - 4,
				math.random() * 6 - 3
			),
		})
	end
end

-- Dust sheets at a point (soft: they billow and settle).
local function dust(c: ArtKit.Ctx, at: Vector3, n: number, scale: number)
	ArtKit.sheet(c, at, T.dustSoft, n, PAL.DUST, scale)
end

-- A strike into the ground: flare, dust ring, dust wave, clods, a dent with cracks, feathers.
local function groundHit(c: ArtKit.Ctx, at: Vector3, size: number, featherFrom: Vector3?)
	local g = ArtKit.ground(c, at)
	ArtKit.flare(c, g.pos + Vector3.new(0, size * 0.25, 0), size, PAL.CREAM, 0.3)
	ArtKit.ring(c, {
		at = g.pos + Vector3.new(0, 0.3, 0),
		r0 = 1,
		r1 = size * 2,
		life = 0.45,
		color = PAL.DUST,
	})
	ArtKit.groundWave(c, g, size * 1.8, PAL.DUST, 0.5)
	FX.debris(
		g.pos + Vector3.new(0, 0.5, 0),
		g,
		ArtKit.n(c, math.floor(size * 2), g.pos, 3),
		0.25 * size,
		6 * size
	)
	ArtKit.crater(c, g, size * 0.64, { rocks = math.floor(size), life = 2.5, scorch = PAL.DIRT })
	FX.emit(
		CFrame.new(g.pos + Vector3.new(0, 0.6, 0)),
		T.pebbles,
		{ count = ArtKit.n(c, 8, g.pos, 2), color = PAL.DIRT }
	)
	if featherFrom then
		feathers(c, featherFrom, math.floor(size), 14)
	end
	-- the aftermath: dust hanging and drifting
	ArtKit.cue(c, 0.25, function()
		dust(c, g.pos + Vector3.new(0, 1.2, 0), 3, 1.4 + size * 0.15)
	end)
end

-- One of its sounds (Shared/GameSounds: the ElevenLabs takes), placed so that its moment (its `hit`, measured by
-- art/sound/game/level.py: the beak striking, the slam, the thud) lands at server time `when`: what comes before the
-- moment in the take (the stomp's rising whoosh, the topple before the thud) plays on the way in.
local function sound(name: string, where: Vector3, when: number, opts: { [string]: any }?)
	local o = table.clone(opts or NEAR)
	o.sync = math.max(0, when - workspace:GetServerTimeNow())
	Sfx.at(name, where, o :: any)
end

-- The wind-up's warning: the whole bird flushes red and pulses faster toward the strike; feathers bristle off it.
local function windup(c: ArtKit.Ctx, model: Model, seconds: number)
	ArtKit.charge(c, { color = PAL.FURY, seconds = seconds, strength = 0.75, bloom = false })
	local r = rootOf(model)
	if r then
		feathers(c, r.Position + Vector3.new(0, 3, 0), 4, 8, nil, 5)
	end
	ArtKit.cue(c, 0.05, function()
		dust(c, feet(model) + Vector3.new(0, 0.8, 0), 2, 1.2)
	end)
end

-- ------------------------------------------------------------------ the moves

local function peck(model: Model, t0: number, yaw: number, cfg: any, spreads: { number }?)
	local first = cfg.hits[1]
	local c = ctx(model, t0, yaw)
	windup(c, model, first)
	-- air drawn in toward its head as it rears back
	ArtKit.cue(c, 0.2, function()
		FX.emit(
			CFrame.new(head(model, yaw)),
			T.gather,
			{ count = ArtKit.n(c, 10, feet(model), 3), color = PAL.WIND }
		)
	end)
	for i, hitAt in cfg.hits do
		local y = yaw + math.rad(if spreads then (spreads[i] or 0) else 0)
		local size = if #cfg.hits > 1 then 3.5 else 5
		if i > 1 then
			-- a fresh pulse of fury before each of the quick pecks
			ArtKit.cue(c, hitAt - 0.25, function()
				ArtKit.charge(
					ctx(model, t0 + hitAt - 0.25, y),
					{ color = PAL.FURY, seconds = 0.22, strength = 0.5, bloom = false }
				)
			end)
		end
		ArtKit.cue(c, hitAt - 0.06, function()
			local from = head(model, y)
			local to = feet(model) + dirOf(y) * cfg.reach
			sound("chicken_peck", to, t0 + hitAt)
			FX.mesh("streak", {
				cf = ArtKit.along((from + to) / 2, to - from),
				size = Vector3.new(0.7, (to - from).Magnitude, 0.7),
				color = Color3.new(1, 1, 1),
				t = 0.1,
				toT = 1,
				life = 0.14,
			})
		end)
		ArtKit.cue(c, hitAt, function()
			local at = feet(model) + dirOf(y) * cfg.reach
			groundHit(c, at, size, head(model, y))
			beat(at, if #cfg.hits > 1 then 0.6 else 1.0)
		end)
	end
end

local function flap(model: Model, t0: number, yaw: number, cfg: any)
	local first = cfg.hits[1]
	local c = ctx(model, t0, yaw)
	windup(c, model, first)
	-- air drawn into both wings, dust swirling up under it, feathers lifting off and hanging
	ArtKit.every(c, first, 0.1, function()
		for _, w in { "WingL", "WingR" } do
			local p = bone(model, w)
			if p then
				FX.emit(CFrame.new(p), T.windGather, { count = 1, color = PAL.WIND })
			end
		end
	end)
	ArtKit.cue(c, 0.1, function()
		FX.emit(CFrame.new(feet(model) + Vector3.new(0, 0.5, 0)), T.swirl, {
			count = ArtKit.n(c, 6, feet(model), 2),
			color = PAL.DUST,
		})
	end)
	for i, hitAt in cfg.hits do
		local big = i == #cfg.hits
		-- the wingbeat's whoomp, its loudest moment on the gust
		ArtKit.cue(c, hitAt - 0.15, function()
			sound("chicken_flap", feet(model) + Vector3.new(0, 9, 0) + dirOf(yaw) * 4, t0 + hitAt)
		end)
		ArtKit.cue(c, hitAt, function()
			local fwd = dirOf(yaw)
			local right = fwd:Cross(Vector3.yAxis).Unit
			local chest = feet(model) + Vector3.new(0, 9, 0) + fwd * 4
			-- a glass pressure ring standing across the line, racing out from its chest
			ArtKit.ring(c, {
				at = chest,
				up = fwd,
				r0 = 2,
				r1 = if big then 12 else 9,
				life = 0.5,
				color = PAL.WIND,
				material = Enum.Material.Glass,
				t0 = 0.2,
			})
			-- gust streaks fanning forward through the cone
			local half = math.rad(cfg.cone / 2)
			local n = ArtKit.n(c, if big then 10 else 7, chest, 3)
			for k = 1, n do
				local a = (math.random() * 2 - 1) * half
				local d = (fwd * math.cos(a) + right * math.sin(a)).Unit
				local start = chest
					+ right * (math.random() * 6 - 3)
					+ Vector3.new(0, math.random() * 6 - 4, 0)
				local len = 8 + math.random() * 6
				FX.mesh("streak", {
					cf = ArtKit.along(start, d),
					toCF = ArtKit.along(start + d * cfg.length * 0.8, d),
					size = Vector3.new(0.5, len, 0.5),
					toSize = Vector3.new(0.2, len * 1.4, 0.2),
					color = PAL.WIND,
					t = 0.25,
					toT = 1,
					fadeAt = 0.3,
					life = 0.42 + k * 0.01,
					ease = "out",
				})
			end
			-- a wall of dust rolling forward along the ground
			for step = 1, 5 do
				ArtKit.cue(ctx(model, t0 + hitAt, yaw), step * 0.07, function()
					local dist = cfg.length * step / 5
					local width = 2 * dist * math.tan(half)
					for _ = 1, ArtKit.n(c, 3, chest, 1) do
						local p = feet(model) + fwd * dist + right * ((math.random() - 0.5) * width)
						dust(c, p + Vector3.new(0, 1, 0), 1, 1.6 + step * 0.2)
					end
				end)
			end
			feathers(c, chest, if big then 12 else 8, 10, fwd * 38)
			beat(chest, if big then 0.8 else 0.45)
		end)
	end
	-- the aftermath: feathers drifting down all over the cone
	ArtKit.cue(c, cfg.hits[#cfg.hits] + 0.3, function()
		local fwd = dirOf(yaw)
		for _ = 1, ArtKit.n(c, 3, feet(model), 1) do
			feathers(
				c,
				feet(model) + fwd * (8 + math.random() * 16) + Vector3.new(0, 10, 0),
				3,
				3,
				nil,
				8
			)
		end
	end)
end

local function stomp(model: Model, t0: number, yaw: number, cfg: any, to: Vector3?)
	local hitAt = cfg.hits[1]
	local c = ctx(model, t0, yaw)
	windup(c, model, cfg.leapFrom)
	-- the take's rising whoosh under the crouch and the leap, its slam on the landing
	ArtKit.cue(c, 0, function()
		sound("chicken_stomp", to or feet(model), t0 + hitAt, LOUD)
	end)
	-- the ground trembles under the crouch: pebbles hop round its feet, dust creeps out
	ArtKit.every(c, cfg.leapFrom, 0.1, function()
		local g = ArtKit.ground(c, feet(model))
		FX.debris(ArtKit.inDisc(g.pos, 5) + Vector3.new(0, 0.3, 0), g, 2, 0.35, 9)
	end)
	ArtKit.cue(c, 0.2, function()
		local g = ArtKit.ground(c, feet(model))
		ArtKit.groundWave(c, g, 6, PAL.DUST, 0.4)
	end)
	-- the leap: a dust plume out of the take-off spot, feathers shed, a ring
	ArtKit.cue(c, cfg.leapFrom, function()
		local g = ArtKit.ground(c, feet(model))
		ArtKit.groundWave(c, g, 8, PAL.DUST, 0.35)
		ArtKit.ring(
			c,
			{ at = g.pos + Vector3.new(0, 0.4, 0), r0 = 2, r1 = 9, life = 0.4, color = PAL.DUST }
		)
		local r = rootOf(model)
		if r then
			feathers(c, r.Position, 5, 10)
		end
	end)
	-- a trail of air behind it through the air
	ArtKit.cue(c, cfg.leapFrom + 0.05, function()
		ArtKit.every(
			ctx(model, t0 + cfg.leapFrom, yaw),
			hitAt - cfg.leapFrom - 0.05,
			0.06,
			function()
				local r = rootOf(model)
				if r then
					FX.emit(CFrame.new(r.Position), T.gustPuff, { count = 1, color = PAL.WIND })
				end
			end
		)
	end)
	-- the slam
	ArtKit.cue(c, hitAt, function()
		local at = to or feet(model)
		local g = ArtKit.ground(c, at)
		ArtKit.flare(c, g.pos + Vector3.new(0, 2, 0), 8, PAL.CREAM, 0.35)
		ArtKit.dome(
			c,
			{ at = g.pos, r0 = 2, r1 = cfg.radius + 1, life = 0.6, color = PAL.WIND, squash = 0.5 }
		)
		ArtKit.ring(c, {
			at = g.pos + Vector3.new(0, 0.5, 0),
			r0 = 2,
			r1 = cfg.radius + 2,
			life = 0.6,
			color = PAL.DUST,
			fat = true,
		})
		ArtKit.ring(c, {
			at = g.pos + Vector3.new(0, 0.3, 0),
			r0 = 2,
			r1 = cfg.radius + 6,
			life = 0.75,
			color = PAL.DIRT,
			delay = 0.08,
		})
		ArtKit.groundWave(c, g, cfg.radius + 2, PAL.DUST, 0.55)
		ArtKit.crater(c, g, 7, { rocks = 14, life = 3.5, scorch = PAL.DIRT })
		FX.debris(g.pos + Vector3.new(0, 0.6, 0), g, ArtKit.n(c, 18, g.pos, 5), 1.4, 45)
		FX.emit(
			CFrame.new(g.pos + Vector3.new(0, 1, 0)),
			T.shockPuff,
			{ count = ArtKit.n(c, 6, g.pos, 2), color = PAL.DUST }
		)
		feathers(c, g.pos + Vector3.new(0, 8, 0), 14, 22)
		beat(g.pos, 1.8)
		-- the aftermath: dust hanging over the crater
		ArtKit.cue(c, hitAt + 0.35, function()
			for _ = 1, 3 do
				dust(c, ArtKit.inDisc(g.pos, 9) + Vector3.new(0, 1.5, 0), 1, 2.4)
			end
		end)
	end)
end

-- One of its attacks, from the server's BossEvent.
function ChickenFX.attack(model: Model, name: string, t0: number, yaw: number, to: Vector3?)
	local cfg = A[name]
	if not cfg then
		return
	end
	if name == "peck" then
		peck(model, t0, yaw, cfg, nil)
	elseif name == "peck3" then
		peck(model, t0, yaw, cfg, cfg.spread)
	elseif name == "flap" then
		flap(model, t0, yaw, cfg)
	elseif name == "stomp" then
		stomp(model, t0, yaw, cfg, to)
	end
end

-- Woken: feathers explode off it, a dust burst, a glass ring off its head with the squawk.
function ChickenFX.wake(model: Model, t0: number)
	local r = rootOf(model)
	local yaw = if r then math.atan2(-r.CFrame.LookVector.X, -r.CFrame.LookVector.Z) else 0
	local c = ctx(model, t0, yaw)
	Sfx.at("chicken_wake", feet(model) + Vector3.new(0, 10, 0), LOUD)
	ArtKit.cue(c, 0.3, function()
		local p = feet(model)
		feathers(c, p + Vector3.new(0, 8, 0), 14, 20)
		ArtKit.groundWave(c, ArtKit.ground(c, p), 9, PAL.DUST, 0.45)
		beat(p, 0.6)
	end)
	ArtKit.cue(c, 0.4, function()
		local h = head(model, yaw)
		ArtKit.ring(c, {
			at = h,
			up = dirOf(yaw),
			r0 = 1.5,
			r1 = 9,
			life = 0.5,
			color = PAL.WIND,
			material = Enum.Material.Glass,
			t0 = 0.25,
		})
	end)
end

-- A hit landed on it: feathers puff off where it was hit.
function ChickenFX.hurt(model: Model, damage: number)
	local r = rootOf(model)
	if not r then
		return
	end
	local c = ctx(model, workspace:GetServerTimeNow(), 0)
	local cam = workspace.CurrentCamera
	local toward = if cam
		then (cam.CFrame.Position - r.Position) * Vector3.new(1, 0, 1)
		else Vector3.new(0, 0, 1)
	toward = if toward.Magnitude > 0.1 then toward.Unit else Vector3.new(0, 0, 1)
	local at = r.Position + toward * (r.Size.Z * 0.45) + Vector3.new(0, math.random() * 5 - 1, 0)
	feathers(c, at, if damage >= 15 then 4 else 2, 9, toward * 6, 2)
end

-- Flinched (the server's flinch: a big enough hit, once every few seconds): the offended squawk.
function ChickenFX.flinch(model: Model, _t0: number)
	local r = rootOf(model)
	if r then
		Sfx.at("chicken_hurt", r.Position + Vector3.new(0, 6, 0), NEAR)
	end
end

-- While it chases someone it clucks now and then (BossClient calls this every frame of the chase).
local nextCluck: { [Model]: number } = {}
function ChickenFX.chatter(model: Model)
	local now = os.clock()
	local due = nextCluck[model]
	if not due then
		nextCluck[model] = now + 1.5 + math.random() * 2
		return
	end
	if now < due then
		return
	end
	nextCluck[model] = now + 3.5 + math.random() * 4
	local r = rootOf(model)
	if r then
		Sfx.at("chicken_cluck", r.Position + Vector3.new(0, 8, 0), NEAR)
	end
end

-- Beaten: a burst of feathers as it topples, then dust and clods where it lands.
function ChickenFX.defeated(model: Model, t0: number)
	local c = ctx(model, t0, 0)
	-- the take's topple under the fall, its thud on the landing
	ArtKit.cue(c, 0.2, function()
		sound("chicken_flop", feet(model), t0 + 0.95)
	end)
	ArtKit.cue(c, 0.55, function()
		local r = rootOf(model)
		if r then
			feathers(c, r.Position + Vector3.new(0, 2, 0), 16, 22)
		end
	end)
	ArtKit.cue(c, 0.95, function()
		local p = feet(model)
		local g = ArtKit.ground(c, p)
		ArtKit.groundWave(c, g, 12, PAL.DUST, 0.5)
		FX.debris(g.pos + Vector3.new(0, 0.5, 0), g, ArtKit.n(c, 8, g.pos, 3), 1, 26)
		beat(p, 0.9)
	end)
end

-- The shake-off: feathers and dust flung out all round with every shake, then a last fluff.
function ChickenFX.shake(model: Model, t0: number)
	local c = ctx(model, t0, 0)
	ArtKit.cue(c, 0.55, function()
		Sfx.at("chicken_shake", feet(model) + Vector3.new(0, 8, 0), NEAR)
	end)
	ArtKit.cue(c, 0.66, function()
		ArtKit.every(ctx(model, t0 + 0.66, 0), 1.1, 0.08, function()
			local r = rootOf(model)
			if r then
				local a = math.random() * math.pi * 2
				local out = Vector3.new(math.cos(a), 0.15, math.sin(a))
				feathers(c, r.Position + out * 4, 2, 6, out * 26, 2)
				if math.random() < 0.4 then
					dust(c, r.Position + out * 6 - Vector3.new(0, 6, 0), 1, 1.3)
				end
			end
		end)
	end)
	ArtKit.cue(c, 1.85, function()
		local r = rootOf(model)
		if r then
			feathers(c, r.Position + Vector3.new(0, 4, 0), 8, 10)
		end
	end)
end

-- ------------------------------------------------------------------ while it is dizzy, while it walks

local birdies: { [Model]: { parts: { BasePart }, conn: RBXScriptConnection } } = {}

function ChickenFX.dizzy(model: Model, on: boolean)
	local had = birdies[model]
	if had then
		had.conn:Disconnect()
		for _, p in had.parts do
			p:Destroy()
		end
		birdies[model] = nil
	end
	if not on then
		return
	end
	local parts: { BasePart } = {}
	for i = 1, 3 do
		local p = Instance.new("Part")
		p.Name = "Birdie"
		p.Shape = Enum.PartType.Ball
		p.Size = Vector3.one * 1.1
		p.Material = Enum.Material.Neon
		p.Color = Color3.fromRGB(210, 160, 40) -- Neon reads twice as bright: GOLD at half
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = false
		p:SetAttribute("Index", i)
		p.Parent = FX.folder()
		table.insert(parts, p)
	end
	local t = 0
	local conn = RunService.RenderStepped:Connect(function(dt)
		t += dt
		local h = bone(model, "Head") or (feet(model) + Vector3.new(0, 6, 0))
		for i, p in parts do
			local a = t * 4 + (i - 1) * math.pi * 2 / 3
			p.CFrame = CFrame.new(
				h + Vector3.new(math.cos(a) * 3.2, 3 + math.sin(t * 6 + i) * 0.4, math.sin(a) * 3.2)
			)
		end
	end)
	birdies[model] = { parts = parts, conn = conn }
end

local stepAt: { [Model]: number } = {}

-- A dust puff under each foot while it walks (called every frame by BossClient with its speed).
function ChickenFX.walking(model: Model, speed: number)
	if speed < 2 then
		return
	end
	local now = os.clock()
	local every = math.clamp(4 / speed, 0.18, 0.4)
	if now - (stepAt[model] or 0) < every then
		return
	end
	stepAt[model] = now
	local r = rootOf(model)
	if not r then
		return
	end
	local c = ctx(model, workspace:GetServerTimeNow(), 0)
	local side = if math.floor(now / every) % 2 == 0 then 1 else -1
	local p = feet(model) + r.CFrame.RightVector * 3 * side
	dust(c, p + Vector3.new(0, 0.6, 0), 1, 1.1)
end

function ChickenFX.forget(model: Model)
	ChickenFX.dizzy(model, false)
	stepAt[model] = nil
	nextCluck[model] = nil
end

return ChickenFX
