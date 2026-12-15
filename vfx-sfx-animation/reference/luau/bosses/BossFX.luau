--!strict
-- BossFX: every boss's effects but the chicken's (Client/Game/ChickenFX is its own), drawn from the fight's moments by
-- attack kind (Game/Systems/BossFight: melee, cone, slam, spin, charge, projectile, rain, shockwave, line, pull,
-- summon), each boss tinted by its own look in config/economy.json bosses.<id>.fx: its colour, its glow, what its
-- ground throws up (dust, sand, snow, mud, leaves, sparks, crystal, embers), what it throws (shot), what falls (drop).
-- Made the Arts' way (the user, 2026-12-02: "the vfx needs to be amazing"): real 3D pieces from the spectacle kit
-- (Fighting/ArtKit, FX), four phases a move (the wind-up glow is the only warning: no circles), screen beats by
-- distance, an aftermath that settles. Times are seconds from the move's start (t0, the server's clock), so a late
-- arrival skips what is long over.
--
-- A boss's own pieces (honey, icicles, geysers, lightning, crystal, lava ...) come from Client/Game/BossStyle, asked
-- for by boss and attack name at every step here (`own`); where it has none, the attack is drawn by its kind alone.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local EconomyConfig = require(ReplicatedStorage.Shared.EconomyConfig) :: any
local Fighting = script.Parent.Parent:WaitForChild("Fighting")
local ArtKit = require(Fighting:WaitForChild("ArtKit")) :: any
local FX = require(Fighting:WaitForChild("FX")) :: any
local T = require(Fighting:WaitForChild("FXTemplates")) :: any
local Sfx = require(script.Parent.Parent:WaitForChild("Sfx")) :: any
local BossStyle = require(script.Parent:WaitForChild("BossStyle")) :: any

local BossFX = {}

local WHITE = Color3.new(1, 1, 1)
local NEAR = { near = 30, far = 260 }
local LOUD = { near = 40, far = 340 }

-- This boss's own way of doing one step of this attack (BossStyle), under pcall: a mistake there costs that one
-- effect, said once, and the attack is drawn by its kind. Returns whether it has one, and what it answered.
local warned: { [string]: boolean } = {}
local function own(bossId: string, attack: string, hook: string, ...: any): (boolean, any)
	local st = BossStyle.of(bossId, attack)
	local fn = st and st[hook]
	if type(fn) ~= "function" then
		return false, nil
	end
	local ok, res = pcall(fn, ...)
	if not ok then
		local key = bossId .. "." .. attack .. "." .. hook
		if not warned[key] then
			warned[key] = true
			warn("[BossStyle]", key, res)
		end
		return false, nil
	end
	return true, res
end

type Look = {
	color: Color3,
	glow: Color3,
	dust: Color3,
	ground: string,
	shot: string,
	drop: string,
	neon: boolean,
}

local looks: { [string]: Look } = {}
local function look(bossId: string): Look
	local cached = looks[bossId]
	if cached then
		return cached
	end
	local cfg = EconomyConfig.bosses[bossId]
	local fx = cfg and cfg.fx or {}
	local l: Look = {
		color = Color3.fromHex(fx.color or "#FFFFFF"),
		glow = Color3.fromHex(fx.glow or fx.color or "#FF3C28"),
		dust = Color3.fromHex(fx.dust or "#D6BE96"),
		ground = fx.ground or "dust",
		shot = fx.shot or "ball",
		drop = fx.drop or "rock",
		neon = fx.neon == true,
	}
	looks[bossId] = l
	return l
end

local function rootOf(model: Model): BasePart?
	local r = model.PrimaryPart
	return if r and r.Parent then r else nil
end

local function feet(model: Model): Vector3
	local r = rootOf(model)
	if not r then
		return Vector3.zero
	end
	return r.Position - Vector3.new(0, r.Size.Y / 2 + 1, 0)
end

local function dirOf(yaw: number): Vector3
	return Vector3.new(-math.sin(yaw), 0, -math.cos(yaw))
end

local function ctx(model: Model, t0: number, yaw: number, point: Vector3?): any
	return {
		model = model,
		spec = { around = "target", hitAt = 0, hits = 1, activeFor = 0, kind = "boss", raw = {} },
		dir = dirOf(yaw),
		point = point or feet(model),
		late = math.max(0, workspace:GetServerTimeNow() - t0),
		mine = true,
		pal = nil,
	}
end

-- A screen beat for anyone near (felt by distance from the camera).
local function beat(at: Vector3, strength: number)
	local cam = workspace.CurrentCamera
	if not cam then
		return
	end
	local d = (cam.CFrame.Position - at).Magnitude
	local k = math.clamp(1 - (d - 20) / 110, 0, 1) * strength
	if k <= 0.02 then
		return
	end
	FX.shake(1.3 * k)
	if k > 0.3 then
		pcall(FX.fovKick, 7 * k, 0.05, 0.45)
	end
	pcall(ArtKit.bloom, 0.5 * k, 0.04, 0.12, 0.6)
end

local function sound(bossId: string, what: string, at: Vector3, loud: boolean?)
	local name = bossId .. "_" .. what
	if Sfx.has(name) then
		Sfx.at(name, at, if loud then LOUD else NEAR)
	end
end

-- What the ground throws up when something lands on it.
local function groundTpl(l: Look): any
	if l.ground == "snow" then
		return T.frostMist or T.dustSoft
	elseif l.ground == "embers" then
		return T.smoke or T.dustSoft
	end
	return T.dustSoft
end

local function impact(c: any, l: Look, at: Vector3, size: number, crater: boolean?)
	local g = ArtKit.ground(c, at)
	ArtKit.flare(
		c,
		g.pos + Vector3.new(0, 1.2, 0),
		size * 0.6,
		if l.neon then l.glow else WHITE,
		0.25
	)
	ArtKit.ring(c, {
		at = g.pos + Vector3.new(0, 0.4, 0),
		r0 = size * 0.3,
		r1 = size * 1.6,
		life = 0.45,
		color = l.dust,
		material = Enum.Material.Glass,
		t0 = 0.3,
	})
	ArtKit.groundWave(c, g, size * 1.3, l.dust, 0.45, groundTpl(l))
	FX.debris(
		g.pos + Vector3.new(0, 0.5, 0),
		g,
		ArtKit.n(c, math.floor(6 + size), g.pos, 3),
		0.9,
		22 + size
	)
	if crater then
		pcall(
			ArtKit.crater,
			c,
			g,
			size * 0.5,
			{ glow = if l.neon then l.glow else nil, rocks = 8, life = 3 }
		)
	end
	if l.ground == "embers" or l.ground == "sparks" then
		FX.emit(CFrame.new(g.pos + Vector3.new(0, 1, 0)), T.embers or T.sparks, {
			count = ArtKit.n(c, 14, g.pos, 4),
			color = FX.ramp(l.glow, l.color),
			scale = 1 + size * 0.05,
		})
	end
	if l.ground == "crystal" then
		FX.emit(
			CFrame.new(g.pos + Vector3.new(0, 1, 0)),
			T.sparks,
			{ count = ArtKit.n(c, 16, g.pos, 4), color = FX.ramp(WHITE, l.glow), scale = 1.2 }
		)
	end
	beat(g.pos, math.clamp(size / 14, 0.25, 1))
end

-- ------------------------------------------------------------------ 3D pieces of its own

local function ball(at: Vector3, size: number, color: Color3, neon: boolean): Part
	local p = Instance.new("Part")
	p.Shape = Enum.PartType.Ball
	p.Size = Vector3.one * size
	p.Color = color
	p.Material = if neon then Enum.Material.Neon else Enum.Material.SmoothPlastic
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.CFrame = CFrame.new(at)
	p.Parent = FX.folder()
	return p
end

local function chunk(
	at: Vector3,
	size: number,
	color: Color3,
	neon: boolean,
	shape: string
): BasePart
	local p: BasePart
	if shape == "spike" or shape == "icicle" or shape == "crystal" then
		local w = Instance.new("WedgePart")
		w.Size = Vector3.new(size * 0.5, size * 1.6, size * 0.5)
		p = w
	else
		local b = Instance.new("Part")
		b.Size = Vector3.new(size, size * 0.85, size)
		p = b
	end
	p.Color = color
	p.Material = if neon
		then Enum.Material.Neon
		elseif shape == "icicle" then Enum.Material.Glass
		else Enum.Material.Slate
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = true
	p.CFrame = CFrame.new(at)
		* CFrame.Angles(math.random() * 6, math.random() * 6, math.random() * 6)
	p.Parent = FX.folder()
	return p
end

-- ------------------------------------------------------------------ the moves

-- Woken: a burst off it, a ring off its head, its roar.
function BossFX.wake(bossId: string, model: Model, t0: number)
	local l = look(bossId)
	local c = ctx(model, t0, 0)
	local p = feet(model)
	sound(bossId, "wake", p + Vector3.new(0, 10, 0), true)
	ArtKit.cue(c, 0.35, function()
		local g = ArtKit.ground(c, feet(model))
		ArtKit.groundWave(c, g, 12, l.dust, 0.5, groundTpl(l))
		ArtKit.ring(c, {
			at = g.pos + Vector3.new(0, 6, 0),
			r0 = 2,
			r1 = 16,
			life = 0.5,
			color = l.glow,
			material = Enum.Material.Glass,
			t0 = 0.2,
		})
		beat(g.pos, 0.6)
	end)
end

-- The wind-up: its body fills with its glow, pulsing faster toward the strike (the only warning: the user's rule).
function BossFX.attack(
	bossId: string,
	model: Model,
	name: string,
	t0: number,
	yaw: number,
	_to: Vector3?,
	speed: number?
)
	local cfg = EconomyConfig.bosses[bossId]
	local a = cfg and cfg.attacks[name]
	if not a then
		return
	end
	local l = look(bossId)
	local c = ctx(model, t0, yaw)
	local first = (a.hits and a.hits[1] or a.from or 0.6) / (speed or 1)
	pcall(ArtKit.charge, c, { color = l.glow, seconds = first, strength = 0.75, bloom = true })
	sound(bossId, name .. "_windup", feet(model) + Vector3.new(0, 8, 0))
	-- the ground gathers in under it
	ArtKit.every(c, math.max(0.1, first - 0.05), 0.12, function()
		local p = feet(model)
		local ang = math.random() * math.pi * 2
		FX.emit(
			CFrame.new(p + Vector3.new(math.cos(ang) * 8, 0.8, math.sin(ang) * 8)),
			groundTpl(l),
			{ count = 1, color = l.dust, scale = 1.2 }
		)
	end)
	if a.type == "charge" then
		-- a dust trail behind it while it runs
		ArtKit.cue(c, a.from / (speed or 1), function()
			local runCtx = ctx(model, t0 + a.from, yaw)
			local last = feet(model)
			ArtKit.every(runCtx, (a.to - a.from) / (speed or 1), 0.06, function()
				local p = feet(model)
				local step = (p - last) * Vector3.new(1, 0, 1)
				last = p
				local way = if step.Magnitude > 0.05 then step.Unit else dirOf(yaw)
				if own(bossId, name, "run", runCtx, p, way) then
					return
				end
				FX.emit(
					CFrame.new(p + Vector3.new(0, 1, 0)),
					groundTpl(l),
					{ count = 2, color = l.dust, scale = 1.8 }
				)
				if l.neon then
					FX.emit(
						CFrame.new(p + Vector3.new(0, 0.5, 0)),
						T.embers or T.sparks,
						{ count = 2, color = FX.ramp(l.glow, l.color), scale = 1 }
					)
				end
			end)
			sound(bossId, name, feet(model) + Vector3.new(0, 6, 0), true)
		end)
	end
end

-- A hit moment (melee, cone, slam, spin, charge stop, summon).
function BossFX.hit(bossId: string, model: Model, msg: any)
	local cfg = EconomyConfig.bosses[bossId]
	local a = cfg and cfg.attacks[msg.attack]
	if not a then
		return
	end
	local l = look(bossId)
	local c = ctx(model, msg.t0 or workspace:GetServerTimeNow(), msg.yaw or 0, msg.at)
	local at: Vector3 = msg.at or feet(model)
	local has, done = own(
		bossId,
		msg.attack,
		"hit",
		c,
		at,
		dirOf(msg.yaw or 0),
		a.radius or a.length or 8,
		msg.index or 1
	)
	if has and done == true then
		-- its own, whole: only the sound and the beat are left to do
		if a.type ~= "charge" then
			sound(bossId, msg.attack, at, a.tier == "heavy")
		end
		beat(at, 0.4)
		return
	end
	if a.type == "melee" then
		impact(c, l, at, (a.radius or 6) * 0.9, a.tier == "heavy")
		sound(bossId, msg.attack, at, a.tier == "heavy")
	elseif a.type == "cone" then
		local fwd = dirOf(msg.yaw or 0)
		ArtKit.ring(c, {
			at = at + Vector3.new(0, 6, 0) + fwd * 4,
			up = fwd,
			r0 = 2,
			r1 = 11,
			life = 0.4,
			color = WHITE,
			material = Enum.Material.Glass,
			t0 = 0.25,
		})
		for i = 1, 8 do
			local ang = (i / 8 - 0.5) * math.rad(a.cone or 60)
			local d = Vector3.new(
				fwd.X * math.cos(ang) - fwd.Z * math.sin(ang),
				0,
				fwd.X * math.sin(ang) + fwd.Z * math.cos(ang)
			)
			FX.emit(
				CFrame.lookAt(at + Vector3.new(0, 3, 0), at + Vector3.new(0, 3, 0) + d),
				T.windStreak or T.sparks,
				{ count = 1, color = l.color, scale = 1.4 }
			)
		end
		ArtKit.groundWave(c, ArtKit.ground(c, at + fwd * 10), 14, l.dust, 0.4, groundTpl(l))
		sound(bossId, msg.attack, at)
		beat(at, 0.4)
	elseif a.type == "slam" or a.type == "spin" then
		local r = a.radius or 12
		impact(c, l, at, r, true)
		ArtKit.dome(c, {
			at = at,
			r0 = 2,
			r1 = r + 1,
			life = 0.45,
			color = if l.neon then l.glow else WHITE,
			material = if l.neon then Enum.Material.Neon else Enum.Material.Glass,
			squash = 0.5,
		})
		sound(bossId, msg.attack, at, true)
	elseif a.type == "charge" then
		impact(c, l, at, 7, false)
	elseif a.type == "summon" then
		for _ = 1, 4 do
			local p = at + Vector3.new(math.random(-10, 10), 0, math.random(-10, 10))
			FX.emit(
				CFrame.new(p + Vector3.new(0, 2, 0)),
				T.smoke or T.dustSoft,
				{ count = 3, color = l.color, scale = 2 }
			)
		end
		sound(bossId, msg.attack, at, true)
	end
end

-- A release: shots flying, things falling, a wave racing out, spikes, a whirlwind.
function BossFX.release(bossId: string, model: Model, msg: any)
	local cfg = EconomyConfig.bosses[bossId]
	local a = cfg and cfg.attacks[msg.attack]
	if not a then
		return
	end
	local l = look(bossId)
	local t0 = msg.t0 or workspace:GetServerTimeNow()
	local c = ctx(model, t0, 0)
	if a.type == "projectile" and msg.shots then
		sound(bossId, msg.attack, feet(model) + Vector3.new(0, 8, 0))
		for _, s in msg.shots do
			local from, to, time = s.from :: Vector3, s.to :: Vector3, s.time :: number
			local size = a.size or 2.6
			local st = BossStyle.of(bossId, msg.attack)
			local made, its = own(bossId, msg.attack, "shot", c, from, size, time)
			local piece: BasePart = if made and typeof(its) == "Instance"
				then its :: BasePart
				elseif l.shot == "ball" then ball(from, size, l.glow, l.neon)
				else chunk(from, size, l.color, l.neon, l.shot)
			local pointFirst = st ~= nil and st.aim == true
			local last = from
			local start = os.clock()
			local conn: RBXScriptConnection
			conn = RunService.RenderStepped:Connect(function()
				local k = math.clamp((os.clock() - start) / math.max(time, 0.05), 0, 1)
				local p = from:Lerp(to, k)
				if a.arc then
					p += Vector3.new(0, math.sin(k * math.pi) * (a.arc == true and 10 or a.arc), 0)
				end
				local step = p - last
				last = p
				local way = if step.Magnitude > 1e-3 then step.Unit else (to - from).Unit
				piece.CFrame = if pointFirst
					then ArtKit.along(p, way)
					else CFrame.new(p) * CFrame.Angles(k * 9, k * 7, 0)
				local trailed = own(bossId, msg.attack, "trail", c, p, way)
				if not trailed and math.random() < 0.5 then
					FX.emit(CFrame.new(p), if l.neon then (T.embers or T.sparks) else T.dustSoft, {
						count = 1,
						color = if l.neon then FX.ramp(l.glow, l.color) else l.dust,
						scale = 0.8,
					})
				end
				if k >= 1 then
					conn:Disconnect()
					piece:Destroy()
					local landCtx = ctx(model, workspace:GetServerTimeNow(), 0, to)
					local landed, whole =
						own(bossId, msg.attack, "land", landCtx, to, a.radius or 5)
					if not (landed and whole == true) then
						impact(landCtx, l, to, (a.radius or 5), a.tier == "heavy")
					else
						beat(to, math.clamp((a.radius or 5) / 14, 0.25, 1))
					end
					sound(bossId, msg.attack .. "_hit", to)
				end
			end)
		end
	elseif a.type == "rain" and msg.points then
		local fall = msg.fall or 1
		sound(bossId, msg.attack, feet(model) + Vector3.new(0, 12, 0), true)
		for i, p in msg.points do
			local delay = (i % 4) * 0.05
			task.delay(delay, function()
				local top = (p :: Vector3) + Vector3.new(math.random(-4, 4), 70, math.random(-4, 4))
				local size = a.size or 3.5
				local span = math.max(0.1, fall - delay)
				local st = BossStyle.of(bossId, msg.attack)
				local fallCtx = ctx(model, workspace:GetServerTimeNow(), 0, p)
				-- what says it is coming (the ground bubbling, a cloud gathering): its only warning when nothing falls
				own(bossId, msg.attack, "tell", fallCtx, p, span)
				local piece: BasePart? = nil
				if not (st and st.noDrop) then
					local made, its = own(bossId, msg.attack, "drop", fallCtx, top, size, span)
					piece = if made and typeof(its) == "Instance"
						then its :: BasePart
						else chunk(top, size, l.color, l.neon, l.drop)
				end
				local pointFirst = st ~= nil and st.down == true
				local way = ((p :: Vector3) - top).Unit
				local start = os.clock()
				local conn: RBXScriptConnection
				conn = RunService.RenderStepped:Connect(function()
					local k = math.clamp((os.clock() - start) / span, 0, 1)
					local pos = top:Lerp(p :: Vector3, k * k)
					if piece then
						piece.CFrame = if pointFirst
							then ArtKit.along(pos, way)
							else CFrame.new(pos) * CFrame.Angles(k * 4, 0, k * 3)
						local trailed = own(bossId, msg.attack, "trail", fallCtx, pos, way)
						if not trailed and l.neon and math.random() < 0.6 then
							FX.emit(
								CFrame.new(pos),
								T.embers or T.sparks,
								{ count = 1, color = FX.ramp(l.glow, l.color), scale = 0.9 }
							)
						end
					end
					if k >= 1 then
						conn:Disconnect()
						if piece then
							piece:Destroy()
						end
						local hitCtx = ctx(model, workspace:GetServerTimeNow(), 0, p)
						local struck, whole =
							own(bossId, msg.attack, "strike", hitCtx, p, a.radius or 5)
						if not (struck and whole == true) then
							impact(hitCtx, l, p :: Vector3, a.radius or 5, true)
						else
							beat(p :: Vector3, math.clamp((a.radius or 5) / 14, 0.25, 1))
						end
					end
				end)
			end)
		end
	elseif a.type == "shockwave" then
		local center: Vector3 = msg.at or feet(model)
		local speed, max = msg.speed or a.speed, msg.max or a.max
		sound(bossId, msg.attack, center, true)
		local ringPart = Instance.new("Part")
		ringPart.Anchored = true
		ringPart.CanCollide = false
		ringPart.CanQuery = false
		ringPart.CanTouch = false
		ringPart.CastShadow = false
		ringPart.Shape = Enum.PartType.Cylinder
		local st = BossStyle.of(bossId, msg.attack)
		ringPart.Material = if l.neon then Enum.Material.Neon else Enum.Material.Glass
		ringPart.Color = if st and st.band then st.band elseif l.neon then l.glow else l.dust
		ringPart.Transparency = 0.25
		ringPart.Parent = FX.folder()
		local inner = ringPart:Clone()
		inner.Transparency = 1
		local start = os.clock()
		local g = ArtKit.ground(c, center)
		local conn: RBXScriptConnection
		conn = RunService.RenderStepped:Connect(function()
			local r = (os.clock() - start) * speed
			if r >= max then
				conn:Disconnect()
				ringPart:Destroy()
				inner:Destroy()
				return
			end
			-- a low band of the ground racing out: jump it
			ringPart.Size = Vector3.new(2.4, r * 2, r * 2)
			ringPart.CFrame = CFrame.new(g.pos + Vector3.new(0, 1.2, 0))
				* CFrame.Angles(0, 0, math.rad(90))
			ringPart.Transparency = 0.25 + 0.6 * (r / max)
			own(bossId, msg.attack, "wave", c, g, r)
			if math.random() < 0.7 then
				local ang = math.random() * math.pi * 2
				FX.emit(
					CFrame.new(g.pos + Vector3.new(math.cos(ang) * r, 1, math.sin(ang) * r)),
					groundTpl(l),
					{ count = 1, color = l.dust, scale = 1.5 }
				)
			end
		end)
		-- the hollow middle (a cylinder is solid: the band reads from its rim, kept low and see-through)
		beat(center, 0.8)
	elseif a.type == "line" and msg.points then
		local delay = msg.delay or 0.08
		for i, p in msg.points do
			task.delay(i * delay, function()
				local pos = p :: Vector3
				local at = ctx(model, workspace:GetServerTimeNow(), 0, pos)
				if own(bossId, msg.attack, "spike", at, pos, i) then
					-- its own thing out of the ground; the ground still breaks round it
					impact(at, l, pos, 4, false)
					return
				end
				local spike =
					chunk(pos - Vector3.new(0, 6, 0), a.size or 4, l.color, l.neon, "spike")
				spike.CFrame = CFrame.new(pos - Vector3.new(0, 5, 0))
					* CFrame.Angles(0, math.random() * 6, 0)
				TweenService:Create(
					spike,
					TweenInfo.new(0.12, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
					{
						CFrame = CFrame.new(pos + Vector3.new(0, 2.5, 0))
							* CFrame.Angles(0, math.random() * 6, 0),
					}
				):Play()
				impact(ctx(model, workspace:GetServerTimeNow(), 0, pos), l, pos, 4, false)
				task.delay(1.4, function()
					TweenService:Create(
						spike,
						TweenInfo.new(0.4),
						{ CFrame = spike.CFrame - Vector3.new(0, 7, 0) }
					):Play()
					task.delay(0.45, function()
						spike:Destroy()
					end)
				end)
			end)
		end
		sound(bossId, msg.attack, feet(model), true)
	elseif a.type == "pull" then
		local center: Vector3 = msg.at or feet(model)
		local duration = msg.duration or a.duration or 3
		local radius = msg.radius or a.radius or 14
		sound(bossId, msg.attack, center, true)
		local rings = {}
		-- (its own whirl stands in for the plain rings)
		local whirled = own(bossId, msg.attack, "whirl", c, center, radius, duration)
		for i = 1, if whirled then 0 else 5 do
			local part = Instance.new("Part")
			part.Shape = Enum.PartType.Cylinder
			part.Anchored = true
			part.CanCollide = false
			part.CanQuery = false
			part.CanTouch = false
			part.CastShadow = false
			part.Material = Enum.Material.Glass
			part.Color = l.color
			part.Transparency = 0.55
			part.Size = Vector3.new(0.8, radius * (0.4 + i * 0.18), radius * (0.4 + i * 0.18))
			part.Parent = FX.folder()
			table.insert(rings, part)
		end
		local start = os.clock()
		local conn: RBXScriptConnection
		conn = RunService.RenderStepped:Connect(function()
			local t = os.clock() - start
			if t >= duration then
				conn:Disconnect()
				for _, part in rings do
					part:Destroy()
				end
				return
			end
			for i, part in rings do
				part.CFrame = CFrame.new(center + Vector3.new(0, i * 4, 0))
					* CFrame.Angles(0, t * (6 + i), 0)
					* CFrame.Angles(0, 0, math.rad(90))
			end
			if math.random() < 0.8 then
				local ang = math.random() * math.pi * 2
				FX.emit(
					CFrame.new(
						center + Vector3.new(math.cos(ang) * radius, 1, math.sin(ang) * radius)
					),
					T.windDust or T.dustSoft,
					{ count = 1, color = l.dust, scale = 1.6 }
				)
			end
		end)
	end
end

-- Flinched: a puff off it.
-- A minion popping in (its boss's call) or puffing away (beaten): a burst of the area's ground, a quick ring.
function BossFX.minionPop(bossId: string, model: Model, at: Vector3, gone: boolean?)
	local l = look(bossId)
	local c = ctx(model, workspace:GetServerTimeNow(), 0, at)
	local g = ArtKit.ground(c, at)
	ArtKit.groundWave(c, g, if gone then 5 else 7, l.dust, 0.35, groundTpl(l))
	ArtKit.ring(c, {
		at = g.pos + Vector3.new(0, 2, 0),
		r0 = 1,
		r1 = if gone then 6 else 8,
		life = 0.35,
		color = if gone then WHITE else l.glow,
		material = Enum.Material.Glass,
		t0 = 0,
	})
	FX.emit(
		CFrame.new(g.pos + Vector3.new(0, 2, 0)),
		T.dustSoft,
		{ count = if gone then 10 else 6, color = l.dust, scale = 1.2 }
	)
	if gone then
		beat(g.pos, 0.25)
	end
	if Sfx.has("minion_pop") then
		Sfx.at("minion_pop", at, NEAR)
	end
end

function BossFX.flinch(bossId: string, model: Model)
	local r = rootOf(model)
	if r then
		sound(bossId, "hurt", r.Position + Vector3.new(0, 6, 0))
	end
end

-- Beaten: it topples; dust and debris where it lands.
function BossFX.defeated(bossId: string, model: Model, t0: number)
	local l = look(bossId)
	local c = ctx(model, t0, 0)
	sound(bossId, "flop", feet(model), true)
	ArtKit.cue(c, 0.9, function()
		local p = feet(model)
		impact(c, l, p, 12, false)
	end)
end

function BossFX.shake(bossId: string, model: Model, t0: number)
	local l = look(bossId)
	local c = ctx(model, t0, 0)
	sound(bossId, "shake", feet(model) + Vector3.new(0, 6, 0))
	ArtKit.every(c, 1.4, 0.1, function()
		local r = rootOf(model)
		if r then
			local ang = math.random() * math.pi * 2
			FX.emit(
				CFrame.new(r.Position + Vector3.new(math.cos(ang) * 5, 0, math.sin(ang) * 5)),
				groundTpl(l),
				{ count = 1, color = l.dust, scale = 1.2 }
			)
		end
	end)
end

-- Enraged at half health: a blast of its glow and a roar.
function BossFX.enrage(bossId: string, model: Model)
	local l = look(bossId)
	local c = ctx(model, workspace:GetServerTimeNow(), 0)
	local p = feet(model)
	sound(bossId, "wake", p + Vector3.new(0, 10, 0), true)
	ArtKit.ring(c, {
		at = p + Vector3.new(0, 1, 0),
		r0 = 3,
		r1 = 30,
		life = 0.6,
		color = l.glow,
		material = Enum.Material.Neon,
		t0 = 0.1,
	})
	ArtKit.dome(c, {
		at = p,
		r0 = 3,
		r1 = 18,
		life = 0.5,
		color = l.glow,
		material = Enum.Material.Neon,
		squash = 0.6,
	})
	pcall(ArtKit.charge, c, { color = l.glow, seconds = 0.8, strength = 1, bloom = true })
	beat(p, 1)
end

local stepAt: { [Model]: number } = {}
function BossFX.walking(bossId: string, model: Model, speed: number)
	if speed < 2 then
		return
	end
	local now = os.clock()
	local every = math.clamp(4 / speed, 0.18, 0.4)
	if now - (stepAt[model] or 0) < every then
		return
	end
	stepAt[model] = now
	local l = look(bossId)
	if EconomyConfig.bosses[bossId] and EconomyConfig.bosses[bossId].hover then
		return -- fliers raise no dust
	end
	local p = feet(model)
	FX.emit(
		CFrame.new(p + Vector3.new(math.random(-3, 3), 0.6, math.random(-3, 3))),
		groundTpl(l),
		{ count = 1, color = l.dust, scale = 1.1 }
	)
end

-- Lying knocked out: birdies round its head and slow Zs.
local birdies: { [Model]: { parts: { BasePart }, conn: RBXScriptConnection } } = {}
function BossFX.dizzy(_bossId: string, model: Model, on: boolean)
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
		local p = ball(Vector3.zero, 1.1, Color3.fromRGB(210, 160, 40), true)
		p.Name = "Birdie" .. i
		table.insert(parts, p)
	end
	local t = 0
	local conn = RunService.RenderStepped:Connect(function(dt)
		t += dt
		local r = rootOf(model)
		if not r then
			return
		end
		local h = r.Position + Vector3.new(0, r.Size.Y * 0.2, 0)
		for i, p in parts do
			local ang = t * 4 + (i - 1) * math.pi * 2 / 3
			p.CFrame = CFrame.new(
				h + Vector3.new(math.cos(ang) * 4, 3 + math.sin(t * 6 + i) * 0.4, math.sin(ang) * 4)
			)
		end
	end)
	birdies[model] = { parts = parts, conn = conn }
end

function BossFX.forget(model: Model)
	BossFX.dizzy("", model, false)
	stepAt[model] = nil
end

return BossFX
