--!strict
-- Bubble: big, glossy, iridescent soap bubbles (the Arts overhaul, 2026-11-09; docs/arts/bubble.md, brief
-- docs/ARTS_OVERHAUL.md). The owner rejected the old look (PowerFX2b's bubbles: 1.8-stud glass beads, one uniform blue,
-- 0.3 s blinks) and asked for every Art to be "100X more dramatic ... these affects NEED TO GRAB ATTENTION".
-- Bubble is the bright, playful water Art (Abyss is the black deep, Tempest the storm):
--   * every piece is a real bubble: smooth clear glass that mirrors the sky (the gloss), a shimmering film rim and a
--     thin bright edge cycling through the soap-film colours (aqua, lilac, pink, gold, mint), a white window glint;
--   * bubbles swell in with a springy overshoot, wobble and squash like jelly (flatten when they fly fast), float,
--     bounce, and pop with a snap of their skin into real drops, crowns and wet ground;
--   * impacts are chains of pops (cascades), never one flat blast; the aftermath is suds and drifting bubbles.
-- Draws the five moves, the M1 chain (the water clips), the flights of Bubble Burst and Trap Bubble (the trap closes on
-- a fighter only when the server says the shot ended on one, for its hold), the shield's pop (server effect
-- "shield_pop") and the hits the Art lands. Times follow the server (hitAt, the shots, the pulses); everything runs on
-- effect time as the caster's.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ArtKit = require(script.Parent.Parent.ArtKit)
local ArtsRegistry = require(script.Parent.Parent.ArtsRegistry)
local CombatRules = require(ReplicatedStorage.Shared.CombatRules)
local FX = require(script.Parent.Parent.FX)
local T = require(script.Parent.Parent.FXTemplates)
local WaterFX = require(script.Parent.Parent.WaterFX)

type Ctx = ArtKit.Ctx
type Palette = ArtKit.Palette

-- the palette (docs/arts/bubble.md): clear glass and the soap film's colours
local FILM = Color3.fromRGB(234, 251, 255) -- the bubble's clear skin
local AQUA = Color3.fromRGB(111, 230, 255)
local LILAC = Color3.fromRGB(180, 140, 255)
local PINK = Color3.fromRGB(255, 122, 217)
local GOLD = Color3.fromRGB(255, 212, 92)
local MINT = Color3.fromRGB(125, 255, 196)
local GLINT = Color3.new(1, 1, 1) -- the window glint, white-hot flashes (a frame or two)
local SOAP = Color3.fromRGB(122, 211, 242) -- soapy drops
local CROWN = Color3.fromRGB(143, 221, 245) -- splashes
local SUDS = Color3.fromRGB(242, 250, 255) -- foam on the ground
local DIM = Color3.fromRGB(215, 215, 255) -- the ultimate's cool lavender tint (pink turned the sand pink)
local HAZE = Color3.fromRGB(232, 222, 255) -- the screen flash on the storm's big beats (pink washed the whole frame)
local IRI = { AQUA, LILAC, PINK, GOLD, MINT }
-- the same colours for Neon, which renders about twice as bright as its colour (pastel Neon came out white)
local IRI_NEON = {
	Color3.fromRGB(40, 190, 235),
	Color3.fromRGB(140, 90, 240),
	Color3.fromRGB(230, 50, 170),
	Color3.fromRGB(235, 170, 20),
	Color3.fromRGB(40, 220, 150),
}

local NEON = Enum.Material.Neon
local GLASS = Enum.Material.Glass
local FORCE = Enum.Material.ForceField
local UP = Vector3.yAxis

-- ------------------------------------------------------------------ safety and small things

local warned: { [string]: boolean } = {}
local function report(where: string, err: any)
	if not warned[where] then
		warned[where] = true
		warn(`[Bubble] {where}: {err}`)
	end
end

-- fn later on effect time, guarded (an error in a deferred function must never break FX's frame loop)
local function after(t: number, fn: () -> ())
	FX.after(t, function()
		local ok: boolean, err: any = pcall(fn :: any)
		if not ok then
			report("after", err)
		end
	end)
end

local function has(piece: string, fallback: string): string
	return if ArtKit.has(piece) then piece else fallback
end

local function unit(v: Vector3, default: Vector3): Vector3
	return if v.Magnitude > 1e-4 then v.Unit else default
end

local function rnd(a: number, b: number): number
	return a + (b - a) * math.random()
end

local function smooth(k: number): number
	local x = math.clamp(k, 0, 1)
	return x * x * (3 - 2 * x)
end

local function outCubic(k: number): number
	local x = 1 - math.clamp(k, 0, 1)
	return 1 - x * x * x
end

-- a springy swell: overshoots a little, settles
local function backOut(k: number): number
	local x = math.clamp(k, 0, 1) - 1
	local c1 = 1.4
	return 1 + (c1 + 1) * x * x * x + c1 * x * x
end

local function randomDir(upBias: number?): Vector3
	local v =
		Vector3.new(math.random() - 0.5, math.random() - 0.5 + (upBias or 0), math.random() - 0.5)
	return unit(v, UP)
end

local function bezier(p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, u: number): Vector3
	local v = 1 - u
	return p0 * (v * v * v) + p1 * (3 * v * v * u) + p2 * (3 * v * u * u) + p3 * (u * u * u)
end

local function cycle(list: { Color3 }, phase: number): Color3
	local n = #list
	local x = (phase % 1) * n
	local i = math.floor(x)
	local f = smooth(x - i)
	return list[i + 1]:Lerp(list[(i + 1) % n + 1], f)
end

-- The soap film's colour at `phase` (loops every 1): aqua, lilac, pink, gold, mint.
local function iri(phase: number): Color3
	return cycle(IRI, phase)
end

-- The same for Neon pieces.
local function iriNeon(phase: number): Color3
	return cycle(IRI_NEON, phase)
end

local function camCF(): CFrame
	local cam = workspace.CurrentCamera
	return if cam then cam.CFrame else CFrame.new(0, 10, 20)
end

-- A context for pieces drawn outside a cast (flights, hits, server effects), drawn as `model`'s owner's.
local function loose(model: Instance?, at: Vector3, mine: boolean): Ctx
	return {
		model = (model or workspace) :: any,
		spec = {} :: any,
		dir = Vector3.new(0, 0, -1),
		point = at,
		late = 0,
		mine = mine,
		pal = T.PALETTES.bubble,
	}
end

-- ------------------------------------------------------------------ the bubble system

-- A bubble lives in the world: it swells in with a springy overshoot, wobbles and squashes like jelly (harder when
-- it's shoved or flies fast: it flattens along its flight), drifts and floats (or rides a path or a part), and when
-- its life ends it pops into real drops with a snap of its skin. Each frame it is built in the camera's frame:
--   * the body: the water kit's smooth ball in clear Glass with Reflectance (the gloss is the sky mirrored in it),
--     tinted a little toward its film's colour of the moment;
--   * the film: a ForceField shell just outside it (a shimmering coloured rim where a soap film shows its colours);
--   * the edge: a thin Neon ring hugging the outside of its silhouette (Glass hides anything see-through behind it,
--     so the edge sits just outside);
--   * the glints: a curved white window highlight up on the left of its face (fixed to the light, not the wobble),
--     a small one low on the right.
-- Tiers by what a bubble carries: 1 the glass alone (foam, specks), 2 glass and film (small bubbles), 3 glass, edge
-- and glint, 4 everything (the heroes). One ticker drives them all; a budget of parts scales with quality.

export type BubbleOpts = {
	at: Vector3,
	size: number,
	toSize: number?,
	grow: number?, -- seconds to swell from size to toSize (default a third of the life, at most 0.3)
	smooth: boolean?, -- swell on a smooth curve (long gathers) instead of the springy overshoot
	sizeFn: ((e: number) -> number)?,
	life: number,
	tier: number?,
	vel: Vector3?,
	rise: number?, -- buoyancy (studs/s per s)
	drag: number?,
	floor: number?, -- bounce off this height (the ground under it)
	path: ((e: number) -> Vector3?)?, -- where it is at age e (nil: it pops)
	follow: BasePart?, -- ride this part at the offset it starts at
	wobble: number?,
	hz: number?,
	jelly: number?, -- a shove at birth that rings out
	flat: number?, -- how much it flattens along fast motion (default 1)
	squash: Vector3?, -- a held squash in the camera's frame (x across, y up, z toward the camera)
	hue: number?,
	hueRate: number?,
	tint: number?,
	t: number?, -- the glass's transparency
	burst: string?, -- "drops" (default), "quiet", "big"
	onPop: ((Vector3, number) -> ())?,
	minor: boolean?, -- garnish: refused past 60% of the budget
}

export type Handle = {
	pop: (quiet: boolean?) -> (),
	alive: () -> boolean,
	at: () -> Vector3,
	size: () -> number,
	kick: (amount: number) -> (), -- a jelly shove (something landed on it, it was fed)
	gleam: () -> (), -- it catches the light: its glints flare for a moment
}

type Bubble = {
	tier: number,
	body: BasePart,
	shell: BasePart?,
	rim: BasePart?,
	glint: BasePart?,
	glint2: BasePart?,
	glintMesh: SpecialMesh?,
	glint2Mesh: SpecialMesh?,
	pos: Vector3,
	vel: Vector3,
	motion: Vector3,
	age: number,
	life: number,
	size: number,
	s0: number,
	s1: number,
	grow: number,
	smooth: boolean,
	sizeFn: ((e: number) -> number)?,
	path: ((e: number) -> Vector3?)?,
	follow: BasePart?,
	offset: Vector3,
	rise: number,
	drag: number,
	floor: number?,
	wobble: number,
	hz: number,
	seed: number,
	jelly: number,
	jellyAt: number,
	gleamAt: number,
	flat: number,
	squash: Vector3?,
	hue: number,
	hueRate: number,
	tint: number,
	burst: string,
	onPop: ((Vector3, number) -> ())?,
	others: boolean,
	dead: boolean,
}

local PARTS = { 1, 2, 3, 5 }
local MAX_PARTS = 380
local liveParts = 0
local live: { Bubble } = {}
local ballPool: { BasePart } = {}
local rimPool: { BasePart } = {}
local glintPool: { BasePart } = {}
local ticker: FX.TickHandle? = nil
local lastE = 0
local moveParts: { BasePart } = {}
local moveCFs: { CFrame } = {}

local function bare(p: BasePart)
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Massless = true
end

local function kit(): Instance?
	return ReplicatedStorage:FindFirstChild("EB_VFXKit")
end

local function takeBall(): BasePart
	local pooled = table.remove(ballPool)
	if pooled then
		return pooled
	end
	local k = kit()
	local src = k and k:FindFirstChild("wball")
	local p: BasePart
	if src and src:IsA("MeshPart") then
		p = src:Clone() -- the water kit's smooth ball: a MeshPart stretches (the wobble) and takes ForceField
	else
		local q = Instance.new("Part")
		q.Shape = Enum.PartType.Ball
		q:SetAttribute("EB_Placeholder", true) -- made before the kit loaded: never pooled
		p = q
	end
	bare(p)
	return p
end

local function takeRim(): BasePart?
	local pooled = table.remove(rimPool)
	if pooled then
		return pooled
	end
	local k = kit()
	local src = k and k:FindFirstChild("ak_torus")
	if not (src and src:IsA("BasePart")) then
		return nil
	end
	local p = src:Clone()
	bare(p)
	p.Material = NEON
	return p
end

local function takeGlint(): BasePart
	local pooled = table.remove(glintPool)
	if pooled then
		return pooled
	end
	local p = Instance.new("Part")
	p.Size = Vector3.one
	bare(p)
	p.Material = NEON
	p.Color = GLINT
	local m = Instance.new("SpecialMesh")
	m.MeshType = Enum.MeshType.Sphere
	m.Parent = p
	return p
end

local function give(pool: { BasePart }, p: BasePart?)
	if not p then
		return
	end
	p.Parent = nil
	if #pool < 160 and not p:GetAttribute("EB_Placeholder") then
		table.insert(pool, p)
	else
		p:Destroy()
	end
end

local function releaseParts(b: Bubble)
	give(ballPool, b.body)
	give(ballPool, b.shell)
	give(rimPool, b.rim)
	give(glintPool, b.glint)
	give(glintPool, b.glint2)
	liveParts -= PARTS[b.tier]
end

-- The skin flying apart as a bubble pops, or a wave of film racing out: a shell of shimmering film (ForceField on the
-- smooth ball draws as a thin bright rim at any size; the kit's torus rings read as thick white tubes) growing from d0
-- to d1 and fading.
local function snap(
	at: Vector3,
	d0: number,
	d1: number,
	life: number,
	color: Color3,
	delay: number?
)
	FX.mesh(has("wball", "ball"), {
		cf = CFrame.new(at),
		size = Vector3.one * d0,
		toSize = Vector3.one * d1,
		color = color,
		material = FORCE,
		t = 0,
		toT = 1,
		fadeAt = 0.3,
		life = life,
		ease = "expo",
		delay = delay,
	})
end

-- A burst of light where a big bubble goes: white-hot for a frame, cooling to the film's colour in a pastel glow.
local function flash(at: Vector3, size: number, life: number, color: Color3, lit: boolean?)
	-- (the white core stays small: a big one drew a flat white disc over everything)
	local core = math.min(size * 0.8, 6)
	FX.mesh("ball", {
		cf = CFrame.new(at),
		size = Vector3.one * core * 0.25,
		toSize = Vector3.one * core,
		color = GLINT,
		toColor = color,
		material = NEON,
		t = 0.4,
		toT = 1,
		fadeAt = 0.1,
		life = life,
		ease = "expo",
	})
	FX.mesh("ball", {
		cf = CFrame.new(at),
		size = Vector3.one * size * 0.4,
		toSize = Vector3.one * size * 1.4,
		color = color,
		material = NEON,
		t = 0.84,
		toT = 1,
		life = life * 1.6,
		ease = "out",
	})
	if lit then
		ArtKit.light(at, color:Lerp(GLINT, 0.4), math.min(size * 2.4, 40), 1.6, life * 2.5)
	end
end

-- A soapy splash where water lands: a crown, drops and a wet patch.
local function splash(g: FX.Ground, scale: number, drops: number?, ignore: Instance?)
	if not g.hit then
		return
	end
	WaterFX.crown(g.pos, g.normal, scale, CROWN, 1.25)
	if (drops or 0) > 0 then
		WaterFX.drops({
			at = g.pos + g.normal * 0.4,
			dir = g.normal,
			speed = 10 + scale * 2.5,
			count = drops or 0,
			size = 0.4,
			spread = 0.75,
			color = SOAP,
			ignore = ignore,
		})
	end
	WaterFX.wet(g.pos, g.normal, scale * 1.6, 4)
end

-- Splashes round a point instead of on it (a crown on a body read as a bowl round it): `n` crowns on a ring of
-- radius r, where the film's water lands.
local function crowns(g: FX.Ground, r: number, n: number, scale: number, ignore: Instance?)
	if not g.hit then
		return
	end
	local a0 = math.random() * math.pi * 2
	for k = 1, n do
		local a = a0 + k / n * math.pi * 2
		local p = g.pos + Vector3.new(math.cos(a) * r, 0, math.sin(a) * r)
		local gp = FX.ground(p + UP * 3, ignore, 8)
		if gp.hit then
			WaterFX.crown(gp.pos, gp.normal, scale * rnd(0.85, 1.1), CROWN, 1.25)
			WaterFX.wet(gp.pos, gp.normal, scale * 1.4, 4)
		end
	end
end

local function burstAt(b: Bubble, at: Vector3, s: number, detail: number)
	local col = iri(b.hue + b.hueRate * b.age)
	local big = b.burst == "big"
	local count = math.clamp(math.floor(2 + s * 2.1), 2, 20)
	if big then
		count = math.floor(count * 1.6)
	end
	WaterFX.drops({
		at = at,
		dir = UP,
		speed = (if big then 7 else 4) + s * (if big then 3 else 2.3),
		count = FX.count(count, detail, 1),
		size = math.clamp(0.14 + s * 0.055, 0.18, 0.55),
		spread = 1,
		color = SOAP,
		quiet = s < 2.4,
	})
	if b.tier >= 2 or s >= 1.4 then
		snap(at, s, s * (if big then 2.1 else 1.75), math.min(0.1 + s * 0.014, 0.26), col)
	end
	if s >= 2.2 then
		flash(at, s * (if big then 1.25 else 1), 0.08 + s * 0.01, col, big)
	end
	if big or s >= 4 then
		local g = FX.ground(at + UP, nil, s * 1.2 + 3)
		if g.hit then
			splash(g, 0.8 + s * 0.42, 0)
		end
	end
end

local function popBubble(b: Bubble, quiet: boolean?)
	if b.dead then
		return
	end
	b.dead = true
	releaseParts(b)
	local at, s = b.pos, b.size
	local prev = FX.others
	FX.others = b.others
	if not quiet and b.burst ~= "quiet" then
		local detail = FX.detail(at, not b.others)
		if detail > 0 then
			local ok: boolean, err: any = pcall(burstAt :: any, b, at, s, detail)
			if not ok then
				report("pop", err)
			end
		end
	end
	-- (its callback runs on a quiet pop too: a fed bubble swallowed by its target is a quiet pop)
	local cb = b.onPop
	if cb then
		local ok2: boolean, err2: any = pcall(cb :: any, at, s)
		if not ok2 then
			report("onPop", err2)
		end
	end
	FX.others = prev
end

local function sizeOf(b: Bubble): number
	local fn = b.sizeFn
	if fn then
		return fn(b.age)
	end
	local k = math.clamp(b.age / b.grow, 0, 1)
	local eased = if b.smooth then smooth(k) else backOut(k)
	return b.s0 + (b.s1 - b.s0) * eased
end

local function push(p: BasePart, cf: CFrame)
	table.insert(moveParts, p)
	table.insert(moveCFs, cf)
end

local HALF_PI = math.pi / 2

local function place(b: Bubble, cam: CFrame)
	local pos = b.pos
	local s = b.size
	local camPos = cam.Position
	local n = unit(camPos - pos, Vector3.zAxis)
	local right = cam.RightVector
	local xr = right - n * right:Dot(n)
	if xr.Magnitude < 1e-3 then
		xr = UP:Cross(n) -- (a bubble right beside the camera, along its right: any axis across the view)
	end
	local x = unit(xr, Vector3.xAxis)
	local y = unit(n:Cross(x), UP)
	local base = CFrame.fromMatrix(pos, x, y, n)
	if b.tier == 1 then
		push(b.body, base)
		b.body.Size = Vector3.one * s
		return
	end
	-- the wobble: two slow sines out of step, a jelly shove ringing out, the roll turning the squash
	local w = b.wobble
	local ph = b.age * b.hz * 6.2832
	local a1 = math.sin(ph + b.seed) * w
	local a2 = math.sin(ph * 0.83 + b.seed * 1.7) * w
	local jt = b.age - b.jellyAt
	local j = if b.jelly > 0 then b.jelly * math.exp(-4.5 * jt) * math.sin(jt * 19) else 0
	local sx, sy, sz = 1 + a1 + j, 1 + a2 - j, 1 - (a1 + a2) * 0.5
	local roll = math.sin(b.age * 0.7 + b.seed) * 0.35
	local speed = b.motion.Magnitude
	local sq = b.squash
	if speed > 3 and b.flat > 0 and not sq then
		-- flattened along its flight (a fast bubble goes oblate)
		local k = math.clamp(speed / 140, 0, 0.24) * b.flat
		local m = b.motion / speed
		local mz = math.abs(m:Dot(n))
		local inPlane = m - n * m:Dot(n)
		local ip = inPlane.Magnitude
		if ip > 0.2 then
			roll = math.atan2(inPlane:Dot(y), inPlane:Dot(x))
		end
		sx *= 1 - k * ip + k * 0.6 * mz
		sy *= 1 + k * 0.6
		sz *= 1 - k * mz
	end
	if sq then
		-- a held squash (a cushion under a weight, suds on the ground) keeps upright: no roll
		roll *= 0.25
		sx *= sq.X
		sy *= sq.Y
		sz *= sq.Z
	end
	local cf = base * CFrame.Angles(0, 0, roll)
	local bs = Vector3.new(s * sx, s * sy, s * sz)
	b.body.Size = bs
	push(b.body, cf)
	local phase = b.hue + b.hueRate * b.age
	b.body.Color = FILM:Lerp(iri(phase + 0.7), b.tint)
	local shell = b.shell
	if shell then
		shell.Size = bs * 1.03
		shell.Color = iri(phase)
		push(shell, cf)
	end
	local rim = b.rim
	if rim then
		local rw = math.max(0.06, s * 0.03)
		rim.Size = Vector3.new(bs.X * 1.03 + rw * 2, rw * 1.2, bs.Y * 1.03 + rw * 2)
		rim.Color = iriNeon(phase + 0.4)
		push(rim, cf * CFrame.Angles(HALF_PI, 0, 0))
	end
	-- the glints sit on the face toward the camera, fixed to the light (they don't roll with the wobble)
	local A, B, C = bs.X * 0.5, bs.Y * 0.5, bs.Z * 0.5
	local shine = 1 + 0.9 * math.clamp(1 - (b.age - b.gleamAt) / 0.16, 0, 1)
	-- (a big bubble's window glint stays smaller for its size: at the shield's 12 studs a quarter of it was a white slab)
	local gs = if s <= 4 then s else 4 + (s - 4) * 0.4
	local glint = b.glint
	if glint then
		local gz = C * 0.8 + 0.06
		push(glint, base * CFrame.new(-0.4 * A, 0.48 * B, gz) * CFrame.Angles(0, 0, 0.7))
		local m = b.glintMesh
		if m then
			m.Scale = Vector3.new(gs * 0.26 * shine, gs * 0.1 * shine, 0.05)
		end
	end
	local glint2 = b.glint2
	if glint2 then
		push(glint2, base * CFrame.new(0.45 * A, -0.42 * B, C * 0.81 + 0.05))
		local m = b.glint2Mesh
		if m then
			m.Scale = Vector3.new(gs * 0.075 * shine, gs * 0.075 * shine, 0.04)
		end
	end
end

local function stepBubbles(e: number)
	local dt = math.clamp(e - lastE, 0, 0.1)
	lastE = e
	local cam = camCF()
	table.clear(moveParts)
	table.clear(moveCFs)
	local i = 1
	while i <= #live do
		local b = live[i]
		b.age += dt
		local gone = b.dead or b.age >= b.life
		local pos = b.pos
		if not gone then
			local path = b.path
			local follow = b.follow
			if path then
				local p = path(b.age)
				if p then
					pos = p
				else
					gone = true
				end
			elseif follow then
				if follow.Parent == nil then
					gone = true
				else
					pos = follow.Position + b.offset
				end
			else
				b.vel = b.vel * math.exp(-b.drag * dt) + Vector3.new(0, b.rise * dt, 0)
				pos += b.vel * dt
				local fl = b.floor
				if fl and pos.Y < fl + b.size * 0.4 then
					-- it lands and bounces (a bubble on the ground squashes and springs back up)
					pos = Vector3.new(pos.X, fl + b.size * 0.4, pos.Z)
					if b.vel.Y < -2 then
						b.jelly = 0.22
						b.jellyAt = b.age
					end
					b.vel = Vector3.new(b.vel.X * 0.7, math.abs(b.vel.Y) * 0.35, b.vel.Z * 0.7)
				end
			end
		end
		if gone then
			popBubble(b, nil)
			live[i] = live[#live]
			live[#live] = nil
		else
			if dt > 1e-4 then
				b.motion = b.motion:Lerp((pos - b.pos) / dt, math.min(1, dt * 14))
			end
			b.pos = pos
			b.size = sizeOf(b)
			place(b, cam)
			i += 1
		end
	end
	if #moveParts > 0 then
		workspace:BulkMoveTo(moveParts, moveCFs, Enum.BulkMoveMode.FireCFrameChanged)
	end
	if #live == 0 and ticker then
		ticker.stop()
		ticker = nil
	end
end

local stepDead = false
local function guardedStep(e: number)
	if stepDead then
		return
	end
	local ok: boolean, err: any = pcall(stepBubbles :: any, e)
	if not ok then
		-- a broken frame: let every bubble go quietly so nothing hangs in the air, and stop driving them
		stepDead = true
		report("step", err)
		for _, b in live do
			if not b.dead then
				b.dead = true
				releaseParts(b)
			end
		end
		table.clear(live)
		if ticker then
			ticker.stop()
			ticker = nil
		end
		stepDead = false
	end
end

-- A bubble (nil when it's too far to see or the budget is full: callers carry on without it). Drawn as FX.others
-- holds now (someone else's fade with the opacity setting).
local function bubble(o: BubbleOpts): Handle?
	local others = FX.others
	local at = o.at
	local detail = FX.detail(at, not others)
	if detail <= 0 then
		return nil
	end
	local tier = math.clamp(o.tier or 2, 1, 4)
	if detail < 0.5 then
		tier = math.min(tier, 2)
	elseif detail < 1 then
		tier = math.max(1, tier - 1)
	end
	local cap = math.floor(MAX_PARTS * math.max(FX.quality(), 0.3))
	if o.minor and liveParts + PARTS[tier] > cap * 0.6 then
		return nil
	end
	while tier > 1 and liveParts + PARTS[tier] > cap do
		tier -= 1
	end
	if liveParts + PARTS[tier] > cap then
		return nil
	end
	local fade = if others then 1 - FX.settings.otherOpacity else 0
	local function faded(t: number): number
		return t + (1 - t) * fade
	end
	local hue = o.hue or math.random()
	local folder = FX.folder()
	local body = takeBall()
	body.Material = GLASS
	body.Reflectance = if tier == 1 then 0.45 else 0.4
	body.Transparency = faded(o.t or (if tier <= 2 then 0.56 else 0.72))
	local tint = o.tint or (if tier == 1 then 0.45 elseif tier == 2 then 0.32 else 0.2)
	body.Color = if tier == 1 then FILM:Lerp(iri(hue), tint) else FILM:Lerp(iri(hue + 0.7), tint)
	body.Size = Vector3.one * o.size
	body.CFrame = CFrame.new(at)
	body.Parent = folder
	local shell: BasePart? = nil
	if tier == 2 or tier == 4 then
		local sp = takeBall()
		sp.Material = FORCE
		sp.Reflectance = 0
		sp.Transparency = faded(0)
		sp.Color = iri(hue)
		sp.Size = Vector3.one * o.size * 1.03
		sp.CFrame = CFrame.new(at)
		sp.Parent = folder
		shell = sp
	end
	local rim: BasePart? = nil
	local glint: BasePart? = nil
	local glint2: BasePart? = nil
	if tier >= 3 then
		local rp = takeRim()
		if rp then
			rp.Transparency = faded(0.28)
			rp.Color = iriNeon(hue + 0.4)
			rp.Size = Vector3.new(o.size, 0.1, o.size)
			rp.CFrame = CFrame.new(at)
			rp.Parent = folder
			rim = rp
		end
		local gp = takeGlint()
		gp.Transparency = faded(0)
		gp.CFrame = CFrame.new(at)
		gp.Parent = folder
		glint = gp
	end
	if tier == 4 then
		local gp = takeGlint()
		gp.Transparency = faded(0.25)
		gp.CFrame = CFrame.new(at)
		gp.Parent = folder
		glint2 = gp
	end
	local follow = o.follow
	local life = math.max(o.life, 0.03)
	local b: Bubble = {
		tier = tier,
		body = body,
		shell = shell,
		rim = rim,
		glint = glint,
		glint2 = glint2,
		glintMesh = if glint then glint:FindFirstChildOfClass("SpecialMesh") else nil,
		glint2Mesh = if glint2 then glint2:FindFirstChildOfClass("SpecialMesh") else nil,
		pos = at,
		vel = o.vel or Vector3.zero,
		motion = Vector3.zero,
		age = 0,
		life = life,
		size = o.size,
		s0 = o.size,
		s1 = o.toSize or o.size,
		grow = math.max(o.grow or math.min(life / 3, 0.3), 0.02),
		smooth = o.smooth == true,
		sizeFn = o.sizeFn,
		path = o.path,
		follow = follow,
		offset = if follow then at - follow.Position else Vector3.zero,
		rise = o.rise or 0,
		drag = o.drag or 1,
		floor = o.floor,
		wobble = o.wobble or 0.07,
		hz = o.hz or 1.6,
		seed = math.random() * 6.28,
		jelly = o.jelly or 0,
		jellyAt = 0,
		gleamAt = -10,
		flat = o.flat or 1,
		squash = o.squash,
		hue = hue,
		hueRate = o.hueRate or rnd(0.25, 0.5),
		tint = tint,
		burst = o.burst or "drops",
		onPop = o.onPop,
		others = others,
		dead = false,
	}
	liveParts += PARTS[tier]
	table.insert(live, b)
	if not ticker then
		lastE = 0
		ticker = FX.tick(math.huge, guardedStep)
	end
	return {
		pop = function(quiet: boolean?)
			popBubble(b, quiet)
		end,
		alive = function(): boolean
			return not b.dead
		end,
		at = function(): Vector3
			return b.pos
		end,
		size = function(): number
			return b.size
		end,
		kick = function(amount: number)
			b.jelly = amount
			b.jellyAt = b.age
		end,
		gleam = function()
			b.gleamAt = b.age
		end,
	}
end

-- ------------------------------------------------------------------ the Art's pieces

-- Small bubbles flung out of a point: they drift, float up, and pop one after another (every impact's spill).
local function spill(
	at: Vector3,
	count: number,
	speed: number,
	smin: number,
	smax: number,
	life: number,
	upBias: number?,
	tier: number?
)
	for _ = 1, count do
		local d = randomDir(upBias or 0.35)
		local s = rnd(smin, smax)
		bubble({
			at = at + d * 0.4,
			vel = d * speed * rnd(0.45, 1),
			size = s * 0.35,
			toSize = s,
			grow = 0.12,
			life = life * rnd(0.55, 1.2),
			tier = tier or (if s > 1.3 then 2 else 1),
			rise = 2.5,
			drag = 2.4,
			wobble = 0.12,
			hz = 2.2,
			minor = true,
		})
	end
end

-- A cloud of bubbles thrown out of a burst that hangs in the air and drifts up for a second or two (a burst's mass:
-- from the camera behind, a far pop was only thin rings and specks without it).
local function cloud(
	at: Vector3,
	count: number,
	smin: number,
	smax: number,
	speed: number,
	life: number
)
	for _ = 1, count do
		local d = randomDir(0.25)
		local s = rnd(smin, smax)
		bubble({
			at = at + d * 0.6,
			vel = d * speed * rnd(0.5, 1),
			size = s * 0.3,
			toSize = s,
			grow = 0.16,
			life = life * rnd(0.6, 1.15),
			tier = if s > 2.2 then 3 else 2,
			rise = 1.4,
			drag = 2.6,
			wobble = 0.1,
			hz = 1.8,
			minor = true,
		})
	end
end

-- Foam on the ground (the soap's suds): a ring of it spreading to r1 and staying for `life`.
local function foam(g: FX.Ground, r0: number, r1: number, life: number)
	if not g.hit then
		return
	end
	FX.mesh("decal", {
		tex = "foam",
		cf = FX.onGround(g, math.random() * 6.28) * CFrame.new(0, 0.06, 0),
		size = Vector3.new(r0 * 2, 0.05, r0 * 2),
		toSize = Vector3.new(r1 * 2, 0.05, r1 * 2),
		color = SUDS,
		glow = 1,
		t = 0.4,
		toT = 1,
		fadeAt = 0.55,
		life = life,
		ease = "out",
		sizeEase = "expo",
	})
end

-- A ring of suds racing out over the ground (a pop's shockwave on the floor), gone in `life`.
local function foamRing(g: FX.Ground, r0: number, r1: number, life: number, delay: number?)
	if not g.hit then
		return
	end
	FX.mesh("decal", {
		tex = "foam",
		cf = FX.onGround(g, math.random() * 6.28) * CFrame.new(0, 0.07, 0),
		size = Vector3.new(r0 * 2, 0.05, r0 * 2),
		toSize = Vector3.new(r1 * 2, 0.05, r1 * 2),
		color = SUDS,
		glow = 1.2,
		t = 0.2,
		toT = 1,
		fadeAt = 0.35,
		life = life,
		ease = "expo",
		delay = delay,
	})
end

-- Suds: tiny bubbles lying on the ground in a disc (or a ring), popping one by one over `life`.
local function suds(
	g: FX.Ground,
	r: number,
	count: number,
	life: number,
	ring: boolean?,
	inner: number?,
	scale: number?
)
	if not g.hit then
		return
	end
	for _ = 1, count do
		local a = math.random() * math.pi * 2
		local d = if ring then r * rnd(0.86, 1.08) else r * math.sqrt(rnd(inner or 0, 1))
		local s = rnd(0.35, 1.05) * (scale or 1)
		local at = g.pos + Vector3.new(math.cos(a) * d, s * 0.42, math.sin(a) * d)
		bubble({
			at = at,
			size = s * 0.3,
			toSize = s,
			grow = rnd(0.12, 0.3),
			life = life * rnd(0.35, 1),
			tier = if s > 0.8 then 2 else 1,
			wobble = 0.06,
			hz = 1.2,
			minor = true,
			squash = Vector3.new(1.06, 0.9, 1.06),
		})
	end
end

-- Real soapy drops thrown from `at`.
local function drops(
	at: Vector3 | { Vector3 },
	dir: Vector3,
	speed: number,
	count: number,
	size: number?,
	spread: number?,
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
		size = size or 0.4,
		spread = spread or 0.6,
		color = SOAP,
		ignore = ignore,
	})
end

-- A wave of film racing out from `at` (the big shockwaves): a shell from radius r0 to r1.
local function wave(
	at: Vector3,
	r0: number,
	r1: number,
	life: number,
	color: Color3,
	delay: number?
)
	snap(at, r0 * 2, r1 * 2, life, color, delay)
end

-- The pop of a big bubble that ends a move: flash, the skin snapping out, drops, a spill of small bubbles, the splash
-- under it and suds left behind. k scales it (1 a skill's burst).
local function bigPop(at: Vector3, s: number, k: number, ignore: Instance?, color: Color3?)
	local col = color or iri(math.random())
	flash(at, s * 1.3, 0.14 + 0.04 * k, col, true)
	snap(at, s, s * 2.4, 0.3 + 0.05 * k, col)
	snap(at, s * 0.6, s * 1.7, 0.24, iri(math.random()), 0.05)
	drops(
		at,
		UP,
		12 + 6 * k,
		FX.count(math.floor(16 + 10 * k), FX.detail(at, not FX.others), 4),
		0.45,
		1,
		ignore
	)
	spill(
		at,
		FX.count(math.floor(5 + 3 * k), FX.detail(at, not FX.others), 2),
		10 + 4 * k,
		0.6,
		1.6,
		1.1
	)
	cloud(
		at,
		FX.count(math.floor(6 + 5 * k), FX.detail(at, not FX.others), 3),
		1.3,
		3.2,
		8 + 2 * k,
		1.9
	)
	local g = FX.ground(at + UP, ignore, s + 10)
	if g.hit then
		crowns(g, s * 0.42, 3, 1.4 + 0.6 * k, ignore)
		drops(
			g.pos + UP * 0.5,
			UP,
			12 + 3 * k,
			FX.count(math.floor(6 + 4 * k), FX.detail(at, not FX.others), 2),
			0.4,
			0.75,
			ignore
		)
		foamRing(g, 1.5, 5 + 4 * k, 0.5)
		foam(g, 1.5, 3 + 2 * k, 3 + k)
		suds(
			g,
			2 + 1.3 * k,
			FX.count(math.floor(5 + 4 * k), FX.detail(at, not FX.others), 2),
			2.5 + k
		)
	end
end

-- The fighter nearest `at` (a player's character or an enemy) within r.
local function fighterNear(at: Vector3, r: number): Model?
	local best: Model? = nil
	local bestD = r
	local function consider(m: Instance)
		if not m:IsA("Model") then
			return
		end
		local root = m:FindFirstChild("HumanoidRootPart") or m.PrimaryPart
		if root and root:IsA("BasePart") then
			local d = (root.Position - at).Magnitude
			if d < bestD then
				bestD = d
				best = m
			end
		end
	end
	for _, p in Players:GetPlayers() do
		local ch = p.Character
		if ch then
			consider(ch)
		end
	end
	local enemies = workspace:FindFirstChild("EB_Enemies")
	if enemies then
		for _, m in enemies:GetChildren() do
			consider(m)
		end
	end
	return best
end

-- ------------------------------------------------------------------ Z: Bubble Burst

-- Foam frothing off a hand: small bubbles bubbling off it and floating up.
local function froth(
	c: Ctx,
	partName: string,
	life: number,
	step: number,
	smin: number,
	smax: number
)
	ArtKit.every(c, life, step, function()
		local hp = ArtKit.part(c, partName)
		if not hp then
			return
		end
		local s = rnd(smin, smax)
		bubble({
			at = hp.Position + randomDir() * 0.45,
			vel = randomDir(0.4) * 2.5 + UP * 1.5,
			size = s * 0.3,
			toSize = s,
			grow = 0.1,
			life = rnd(0.35, 0.65),
			tier = if s > 0.75 then 2 else 1,
			rise = 3,
			drag = 2,
			wobble = 0.1,
			minor = true,
		})
	end)
end

local function burst(c: Ctx)
	local spec = c.spec
	local hitAt = spec.hitAt
	local proj = spec.projectile
	local shots = if proj then proj.shots else 5
	local spacing = if proj then proj.spacing else 0.12
	local last = hitAt + (shots - 1) * spacing
	ArtKit.charge(c, { color = AQUA, seconds = hitAt, strength = 0.5 })
	-- the wind-up: both hands froth, bubbles well up off the ground round the feet and swirl up into the palm
	ArtKit.cue(c, 0, function()
		local r = ArtKit.root(c)
		if not r or not ArtKit.seen(c, r.Position) then
			return
		end
		froth(c, "RightHand", last + 0.05, 0.03, 0.35, 0.95)
		froth(c, "LeftHand", last + 0.05, 0.04, 0.35, 0.85)
		local g = ArtKit.ground(c, r.Position)
		local model = c.model
		for k = 1, ArtKit.n(c, 8, r.Position, 3) do
			local a = k / 8 * math.pi * 2
			local from = g.pos + Vector3.new(math.cos(a) * 2.8, 0.4, math.sin(a) * 2.8)
			local s = rnd(0.6, 1.3)
			local start = rnd(0, 0.12)
			ArtKit.cue(c, start, function()
				bubble({
					at = from,
					size = 0.3,
					toSize = s,
					grow = 0.12,
					life = math.max(0.1, hitAt - start),
					tier = 2,
					burst = "quiet",
					path = function(e: number): Vector3?
						local hp = FX.partOf(model, "RightHand")
						if not hp then
							return nil
						end
						local u = math.clamp(e / math.max(0.1, hitAt - start), 0, 1)
						local swirl = Vector3.new(math.cos(a + u * 4), 0, math.sin(a + u * 4))
							* 2.8
							* (1 - u)
						return from:Lerp(hp.Position, smooth(u)) + swirl * 0.6
					end,
				})
			end)
		end
		foam(g, 1, 4, 1.6)
		-- a halo of five bubbles circling the body through the wind-up and the volley, one popping with each shot
		for k = 1, shots do
			local a0 = k / shots * math.pi * 2
			local popAt = hitAt + (k - 1) * spacing
			bubble({
				at = r.Position,
				size = 0.3,
				toSize = rnd(1.3, 1.7),
				grow = 0.18,
				life = math.max(0.1, popAt + 0.02),
				tier = 3,
				wobble = 0.1,
				hz = 2.4,
				hue = k * 0.2,
				path = function(e: number): Vector3?
					local rr = FX.rootOf(model)
					if not rr then
						return nil
					end
					local a = a0 + e * 6.5
					return rr.Position
						+ Vector3.new(
							math.cos(a) * 2.4,
							1.2 + math.sin(e * 5 + k) * 0.5,
							math.sin(a) * 2.4
						)
				end,
			})
		end
	end)
	for i = 1, shots do
		local t = hitAt + (i - 1) * spacing
		local hand = if i % 2 == 1 then "RightHand" else "LeftHand"
		local side = if i % 2 == 1 then 1 else -1
		-- the palm's bubble swells just before it leaves (the shot itself is the flight)
		ArtKit.cue(c, math.max(0, t - 0.12), function()
			local hp = ArtKit.part(c, hand)
			if not hp or not ArtKit.seen(c, hp.Position) then
				return
			end
			local fwd = ArtKit.basis(c)
			bubble({
				at = hp.Position + fwd * 0.7,
				follow = hp,
				size = 0.8,
				toSize = 3.2,
				grow = 0.11,
				life = 0.125,
				tier = 4,
				wobble = 0.15,
				hz = 3,
				burst = "quiet",
				hue = i * 0.21,
			})
		end)
		ArtKit.cue(c, t, function()
			local hp = ArtKit.part(c, hand)
			if not hp then
				return
			end
			local fwd, right = ArtKit.basis(c)
			local at = hp.Position + fwd * 1.6 + right * (side * 0.4)
			if not ArtKit.seen(c, at) then
				return
			end
			-- the push: the film snaps out across the aim, drops and little bubbles sprayed forward off the palm
			snap(at, 0.8, 4.2, 0.2, iri(i * 0.21))
			drops(at, fwd + UP * 0.25, 18, ArtKit.n(c, 6, at, 2), 0.3, 0.35, c.model)
			for _ = 1, ArtKit.n(c, 9, at, 3) do
				local d = unit(fwd * 1.2 + randomDir(0.3) * 0.9, fwd)
				local s = rnd(0.5, 1.4)
				bubble({
					at = at,
					vel = d * rnd(12, 22),
					size = s * 0.4,
					toSize = s,
					grow = 0.1,
					life = rnd(0.35, 0.7),
					tier = if s > 0.8 then 2 else 1,
					rise = 2,
					drag = 3.5,
					minor = true,
				})
			end
			ArtKit.punch(c, at, if i == shots then "skill" else "light", PINK)
		end)
	end
	-- after the volley: foam drips off the hands, a few bubbles float up off the body
	ArtKit.cue(c, last + 0.06, function()
		local r = ArtKit.root(c)
		if not r or not ArtKit.seen(c, r.Position) then
			return
		end
		froth(c, "RightHand", 0.5, 0.07, 0.3, 0.7)
		froth(c, "LeftHand", 0.5, 0.08, 0.3, 0.7)
		local g = ArtKit.ground(c, r.Position)
		suds(g, 2.6, ArtKit.n(c, 6, r.Position, 2), 2)
	end)
end

-- the shot number of the Bubble Burst volley in flight (the five shots leave the palms right, left, right...)
local burstSeq = 0
local burstLast = -1

local function burstFlight(
	d: number,
	p: BasePart,
	mine: boolean,
	others: boolean
): ((Vector3, boolean?, number?) -> (), () -> ())
	local now = FX.now()
	if now - burstLast > 0.3 then
		burstSeq = 0
	end
	burstLast = now
	burstSeq += 1
	local side = if burstSeq % 2 == 1 then 1 else -1
	-- (drawn bigger than its hit: at the hit's 5 studs the volley read as beads over the shoulder)
	local s = math.clamp(d * 1.4, 6, 7.4)
	local phase = math.random()
	local lastPos = p.Position
	local dir: Vector3? = nil
	local stopped = false
	local held = p.Position
	-- it leaves its palm's side and keeps to that side of the line (within the hit's radius), floating a little above
	-- it and weaving, so from behind the volley fans out over both shoulders instead of hiding behind the head
	local function where(e: number): Vector3?
		if p.Parent == nil then
			return nil
		end
		if stopped then
			return held
		end
		local pos = p.Position
		local mv = pos - lastPos
		if mv.Magnitude > 0.05 then
			dir = mv.Unit
		end
		lastPos = pos
		local fwd = dir or Vector3.new(0, 0, -1)
		local right = unit(fwd:Cross(UP), Vector3.xAxis)
		local out = side * (1.4 + 0.5 * (1 - math.exp(-e * 6)))
			+ math.sin(e * 7 + phase * 6.28) * 0.35
		held = pos + right * out + UP * (0.6 + math.sin(e * 5 + phase * 6.28) * 0.4)
		return held
	end
	local prev = FX.others
	FX.others = others
	local h = bubble({
		at = p.Position,
		path = where,
		size = 3,
		toSize = s,
		grow = 0.3,
		life = 30,
		tier = 4,
		wobble = 0.09,
		hz = 2.4,
		jelly = 0.3,
		hue = phase,
		hueRate = 0.5,
		burst = "quiet",
	})
	FX.others = prev
	-- a string of bubbles left hanging in the air behind it all the way back to the palm (from behind, this line
	-- running off into the distance is what reads as the shot flying)
	local alive = true
	local nextAt = 0
	local shed = 0
	local tick: FX.TickHandle? = FX.tick(30, function(e: number)
		if not alive or e < nextAt or not h or not h.alive() then
			return
		end
		nextAt = e + 0.035 / math.max(FX.quality(), 0.35)
		local at = h.at()
		if FX.detail(at, mine) <= 0 then
			return
		end
		shed += 1
		local back = -(dir or Vector3.new(0, 0, -1))
		local pv = FX.others
		FX.others = others
		local bead = shed % 4 == 0
		local sz = if bead then rnd(1.6, 2.4) else rnd(0.6, 1.3)
		bubble({
			at = at + back * s * 0.4 + randomDir() * s * 0.32,
			vel = back * rnd(1, 3) + randomDir(0.3) * 1.2,
			size = sz * 0.5,
			toSize = sz,
			grow = 0.1,
			life = rnd(0.6, 1),
			tier = if bead then 3 elseif sz > 0.8 then 2 else 1,
			rise = 1.5,
			drag = 1.2,
			wobble = 0.1,
			minor = true,
		})
		FX.others = pv
	end)
	local function stop()
		alive = false
		stopped = true
		if tick then
			tick.stop()
			tick = nil
		end
	end
	return function(at: Vector3, _hit: boolean?, _hold: number?)
		stop()
		local pos = if h and h.alive() then h.at() else at
		local size = if h and h.alive() then h.size() else s
		if h then
			h.pop(true)
		end
		if FX.detail(pos, mine) <= 0 then
			return
		end
		local pv = FX.others
		FX.others = others
		local ok, err = pcall(function()
			local col = iri(phase)
			local detail = FX.detail(pos, mine)
			-- the bubble bursts: a flash, its film flying apart in two colours, soapy drops, a spill of bubbles, the
			-- splash and suds under it
			flash(pos, size * 1.1, 0.13, col, true)
			snap(pos, size, size * 2.8, 0.34, col)
			snap(pos, size * 0.7, size * 2, 0.26, iri(phase + 0.45), 0.05)
			drops(pos, UP, 17, FX.count(22, detail, 5), 0.45, 1)
			spill(pos, FX.count(8, detail, 3), 13, 0.7, 1.6, 1)
			cloud(pos, FX.count(10, detail, 3), 1.2, 3, 9, 1.8)
			local g = FX.ground(pos + UP, nil, 14)
			if g.hit then
				splash(g, 3.6, FX.count(8, detail, 2))
				foamRing(g, 1, 8, 0.5)
				foam(g, 1, 3.5, 2.6)
				suds(g, 3.2, FX.count(10, detail, 3), 2.6)
			end
		end)
		FX.others = pv
		if not ok then
			report("burst impact", err)
		end
	end,
		stop
end

-- ------------------------------------------------------------------ X: Trap Bubble

-- How long Trap Bubble holds its foe when the server doesn't say (its stun in config).
local function trapHold(): number
	local spec = CombatRules.spec("power", "bubble", "x", 1)
	return if spec and spec.stun > 0 then spec.stun else 1.5
end

local function trap(c: Ctx)
	local spec = c.spec
	local hitAt = spec.hitAt
	ArtKit.charge(c, { color = PINK, seconds = hitAt, strength = 0.6 })
	local model = c.model
	-- blowing the bubble: a film stretched between the cupped hands at the hip bulges out into a great bubble while
	-- small bubbles swirl in and feed it
	ArtKit.cue(c, 0, function()
		local r = ArtKit.root(c)
		if not r or not ArtKit.seen(c, r.Position) then
			return
		end
		local fwd = ArtKit.basis(c)
		local life = math.max(0.1, hitAt)
		local wand = bubble({
			at = ArtKit.hands(c) + fwd * 0.8,
			size = 0.6,
			toSize = 4.6,
			grow = life,
			smooth = true,
			life = life + 0.01,
			tier = 4,
			wobble = 0.16,
			hz = 2.6,
			hueRate = 0.9,
			burst = "quiet",
			path = function(e: number): Vector3?
				local lh = FX.partOf(model, "LeftHand")
				local rh = FX.partOf(model, "RightHand")
				if not lh or not rh then
					return nil
				end
				local u = math.clamp(e / life, 0, 1)
				local mid = (lh.Position + rh.Position) / 2
				local f = ArtKit.basis(c)
				return mid + f * (0.6 + 1.6 * u) + UP * (0.3 + 0.9 * u)
			end,
			sizeFn = function(e: number): number
				return 0.6 + 4 * smooth(e / life)
			end,
		})
		for k = 1, ArtKit.n(c, 12, r.Position, 4) do
			local start = rnd(0, life * 0.7)
			ArtKit.cue(c, start, function()
				local rr = FX.rootOf(model)
				if not rr or not wand or not wand.alive() then
					return
				end
				local a = k / 12 * math.pi * 2
				local from = rr.Position
					+ Vector3.new(math.cos(a) * 5.5, rnd(-2.5, 1.5), math.sin(a) * 5.5)
				local s = rnd(0.5, 1.2)
				local span = rnd(0.16, 0.24)
				local side = Vector3.new(-math.sin(a), 0, math.cos(a)) * 3
				bubble({
					at = from,
					size = s,
					life = span,
					tier = 2,
					burst = "quiet",
					path = function(e: number): Vector3?
						if not wand.alive() then
							return nil
						end
						local u = math.clamp(e / span, 0, 1)
						local to = wand.at()
						return bezier(from, from + side, to + side * 0.4, to, smooth(u))
					end,
					onPop = function()
						wand.kick(0.12)
					end,
				})
			end)
		end
		froth(c, "RightHand", life, 0.04, 0.35, 0.8)
		froth(c, "LeftHand", life, 0.05, 0.35, 0.8)
	end)
	-- the heave: the bubble leaves (its flight is the shot), the film snaps, drops and bubbles fly along the throw
	ArtKit.cue(c, hitAt, function()
		local r = ArtKit.root(c)
		if not r then
			return
		end
		local fwd, right = ArtKit.basis(c)
		local at = ArtKit.hands(c) + fwd * 2.2 + UP * 1
		if not ArtKit.seen(c, at) then
			return
		end
		snap(at, 2, 10, 0.28, PINK)
		snap(at, 1.5, 6, 0.2, GOLD, 0.04)
		local across = unit(fwd * 1.1 - right * 0.7 + UP * 0.25, fwd)
		drops(at, across, 20, ArtKit.n(c, 12, at, 4), 0.38, 0.45, c.model)
		for _ = 1, ArtKit.n(c, 8, at, 3) do
			local s = rnd(0.5, 1.3)
			bubble({
				at = at + randomDir() * 0.8,
				vel = unit(across + randomDir(0.2) * 0.6, across) * rnd(10, 20),
				size = s * 0.4,
				toSize = s,
				grow = 0.1,
				life = rnd(0.4, 0.8),
				tier = 2,
				rise = 2,
				drag = 3,
				minor = true,
			})
		end
		ArtKit.punch(c, at, "skill", PINK)
	end)
end

-- The trap closes on the fighter the shot ended on: a huge bubble slams round them and holds them, wobbling and
-- shining, small bubbles streaming off it, until the hold ends and it bursts.
local function trapClose(at: Vector3, from: number, hold: number, mine: boolean, others: boolean)
	local victim = fighterNear(at, 7)
	local vr = if victim then FX.rootOf(victim) else nil
	local function center(): Vector3
		if vr and vr.Parent then
			return vr.Position + UP * 0.8
		end
		return at + UP * 0.8
	end
	local size = math.max(from * 1.05, 10.5)
	local phase = math.random()
	local ignore: Instance? = victim
	local h = bubble({
		at = center(),
		path = function(e: number): Vector3?
			return center() + UP * math.sin(e * 2.4) * 0.22
		end,
		size = from,
		toSize = size,
		grow = 0.22,
		life = hold + 0.05,
		tier = 4,
		t = 0.76,
		wobble = 0.07,
		hz = 1.3,
		jelly = 0.34,
		hue = phase,
		hueRate = 0.3,
		tint = 0.15,
		burst = "quiet",
	})
	local c0 = center()
	local col = iri(phase)
	-- the slam: the skin snaps round them, a flash, drops, a splash and a ring of suds at their feet
	flash(c0, 5, 0.1, col, true)
	snap(c0, size * 0.7, size * 1.5, 0.26, col)
	drops(c0, UP, 14, FX.count(14, FX.detail(c0, mine), 4), 0.4, 1, ignore)
	local g = FX.ground(c0, ignore, 14)
	if g.hit then
		crowns(g, size * 0.42, 3, 2.4, ignore)
		foam(g, 2, size * 0.55, hold + 2.5)
		suds(g, size * 0.48, FX.count(12, FX.detail(c0, mine), 4), hold + 0.6, true)
	end
	ArtKit.punch(loose(victim, c0, mine), c0, "skill", PINK)
	-- held: bubbles stream up off its crown and moons circle it
	local alive = true
	local nextAt = 0
	local tick = FX.tick(hold, function(e: number)
		if not alive or e < nextAt or not h or not h.alive() then
			return
		end
		nextAt = e + 0.07 / math.max(FX.quality(), 0.35)
		local pos = h.at()
		if FX.detail(pos, mine) <= 0 then
			return
		end
		local pv = FX.others
		FX.others = others
		local s = rnd(0.4, 1.1)
		bubble({
			at = pos + UP * h.size() * 0.45 + randomDir() * 1.2,
			vel = UP * rnd(3, 6) + randomDir() * 1.5,
			size = s * 0.4,
			toSize = s,
			grow = 0.12,
			life = rnd(0.5, 0.9),
			tier = if s > 0.8 then 2 else 1,
			rise = 2,
			drag = 1.2,
			minor = true,
		})
		FX.others = pv
	end)
	for k = 1, 3 do
		local a0 = k / 3 * math.pi * 2
		local tilt = rnd(-0.5, 0.5)
		bubble({
			at = center(),
			path = function(e: number): Vector3?
				if not h or not h.alive() then
					return nil
				end
				local a = a0 + e * 2.6
				local rr = size * 0.62
				return center()
					+ Vector3.new(
						math.cos(a) * rr,
						math.sin(a * 1.3) * 1.4 + tilt * math.sin(a) * rr,
						math.sin(a) * rr
					)
			end,
			size = 0.4,
			toSize = rnd(1.2, 1.7),
			grow = 0.2,
			life = hold,
			tier = 3,
			wobble = 0.1,
			minor = true,
		})
	end
	-- the hold ends: it bursts
	after(hold, function()
		alive = false
		tick.stop()
		local pos = if h and h.alive() then h.at() else center()
		local sz = if h and h.alive() then h.size() else size
		if h then
			h.pop(true)
		end
		if FX.detail(pos, mine) <= 0 then
			return
		end
		local pv = FX.others
		FX.others = others
		local cc = iri(phase + 0.3)
		bigPop(pos, sz, 2, ignore, cc)
		wave(pos, sz * 0.5, sz * 1.6, 0.42, iri(phase + 0.6), 0.04)
		local gg = FX.ground(pos, ignore, 14)
		if gg.hit then
			foamRing(gg, 2, 14, 0.6)
		end
		ArtKit.punch(loose(victim, pos, mine), pos, "skill", cc)
		FX.others = pv
	end)
end

local function trapFlight(
	d: number,
	p: BasePart,
	mine: boolean,
	others: boolean
): ((Vector3, boolean?, number?) -> (), () -> ())
	local s = math.clamp(d * 1.25, 8.5, 10.5)
	local phase = math.random()
	local stopped = false
	local held = p.Position
	local lastPos = p.Position
	local dir: Vector3? = nil
	local function where(e: number): Vector3?
		if p.Parent == nil then
			return nil
		end
		if stopped then
			return held
		end
		local pos = p.Position
		local mv = pos - lastPos
		if mv.Magnitude > 0.05 then
			dir = mv.Unit
		end
		lastPos = pos
		-- heaved from the right hip: it keeps a little right of the line and floats up (it clears the head from behind)
		local fwd = dir or Vector3.new(0, 0, -1)
		local right = unit(fwd:Cross(UP), Vector3.xAxis)
		held = pos
			+ right * (1.3 + math.sin(e * 3 + phase * 6.28) * 0.3)
			+ UP * (0.9 + math.sin(e * 5 + phase * 6.28) * 0.35)
		return held
	end
	local prev = FX.others
	FX.others = others
	local h = bubble({
		at = p.Position,
		path = where,
		size = 4.6,
		toSize = s,
		grow = 0.3,
		life = 30,
		tier = 4,
		wobble = 0.12,
		hz = 1.5,
		jelly = 0.32,
		flat = 0.7,
		hue = phase,
		hueRate = 0.6,
		burst = "quiet",
	})
	-- three moons circling it on tilted orbits
	local moons: { Handle } = {}
	if h then
		for k = 1, 3 do
			local a0 = k / 3 * math.pi * 2
			local tilt = rnd(-0.6, 0.6)
			local m = bubble({
				at = p.Position,
				path = function(e: number): Vector3?
					if not h.alive() then
						return nil
					end
					local a = a0 + e * 7
					local rr = h.size() * 0.72
					local c0 = h.at()
					return c0
						+ Vector3.new(
							math.cos(a) * rr,
							math.sin(a) * rr * tilt + math.sin(e * 4 + k) * 0.6,
							math.sin(a) * rr
						)
				end,
				size = 0.5,
				toSize = rnd(1.6, 2.2),
				grow = 0.25,
				life = 30,
				tier = 3,
				wobble = 0.1,
				burst = "quiet",
			})
			if m then
				table.insert(moons, m)
			end
		end
	end
	FX.others = prev
	local alive = true
	local nextAt = 0
	local tick: FX.TickHandle? = FX.tick(30, function(e: number)
		if not alive or e < nextAt or not h or not h.alive() then
			return
		end
		nextAt = e + 0.03 / math.max(FX.quality(), 0.35)
		local at = h.at()
		if FX.detail(at, mine) <= 0 then
			return
		end
		local back = -(dir or Vector3.new(0, 0, -1))
		local pv = FX.others
		FX.others = others
		local sz = rnd(0.5, 1.5)
		bubble({
			at = at + back * s * 0.4 + randomDir() * s * 0.35,
			vel = back * rnd(2, 5) + randomDir(0.3) * 2.5,
			size = sz * 0.5,
			toSize = sz,
			grow = 0.1,
			life = rnd(0.45, 0.85),
			tier = if sz > 0.7 then 2 else 1,
			rise = 2.5,
			drag = 1.6,
			minor = true,
		})
		FX.others = pv
	end)
	local function stop()
		alive = false
		stopped = true
		if tick then
			tick.stop()
			tick = nil
		end
	end
	return function(at: Vector3, hit: boolean?, hold: number?)
		stop()
		local pos = if h and h.alive() then h.at() else at
		local size = if h and h.alive() then h.size() else s
		if h then
			h.pop(true)
		end
		for _, m in moons do
			m.pop(false)
		end
		-- the server's real hold (in PvP it's capped and anti-stunlock shortens it, 0 when the foe was immune); the
		-- sound board's demo shot sends none and uses the config stun
		local holdFor = if hold ~= nil then hold else trapHold()
		local pv = FX.others
		FX.others = others
		local ok, err = pcall(function()
			if hit == true and holdFor > 0.05 then
				trapClose(at, size, holdFor, mine, others)
			elseif FX.detail(pos, mine) > 0 then
				-- a miss (it ended on no one, or ran out of range): it just bursts
				bigPop(pos, size, 1.7, nil, iri(phase))
				wave(pos, size * 0.5, size * 1.5, 0.38, iri(phase + 0.5), 0.04)
			end
		end)
		FX.others = pv
		if not ok then
			report("trap impact", err)
		end
	end,
		stop
end

-- ------------------------------------------------------------------ C: Bubble Shield

-- each fighter's live shield dome, so the server's shield_pop pops it at once (weak keys: models go away)
local shields: { [Instance]: Handle } = setmetatable({}, { __mode = "k" }) :: any

local DOME = 12 -- the shield's diameter (it sits sunk into the ground: a dome 11 wide and 8.4 tall)
local DOME_DROP = 0.6 -- its centre under the root

local function shield(c: Ctx)
	local spec = c.spec
	local hitAt = spec.hitAt
	local seconds = ArtKit.ride(spec)
	local model = c.model
	ArtKit.charge(c, { color = AQUA, seconds = hitAt, strength = 0.55 })
	-- the whirl: a helix of bubbles spirals up round the body and a ring of foam spreads under the feet
	ArtKit.cue(c, 0, function()
		local r = ArtKit.root(c)
		if not r or not ArtKit.seen(c, r.Position) then
			return
		end
		local g = ArtKit.ground(c, r.Position)
		foam(g, 1, 6, seconds + 1.5)
		suds(g, 3.2, ArtKit.n(c, 8, r.Position, 3), hitAt + 0.5, true)
		local count = ArtKit.n(c, 16, r.Position, 6)
		for k = 1, count do
			local start = (k - 1) / count * hitAt * 0.85
			local a0 = k * 2.4
			local s = rnd(0.7, 1.5)
			ArtKit.cue(c, start, function()
				bubble({
					at = r.Position,
					size = 0.3,
					toSize = s,
					grow = 0.1,
					life = math.max(0.08, hitAt + 0.02 - start),
					tier = if k % 3 == 0 then 3 else 2,
					burst = "quiet",
					path = function(e: number): Vector3?
						local rr = FX.rootOf(model)
						if not rr then
							return nil
						end
						local a = a0 + e * 9
						local h = -2.6 + e * 15
						local rad = 2.4 + e * 4
						return rr.Position
							+ Vector3.new(math.cos(a) * rad, math.min(h, 4), math.sin(a) * rad)
					end,
				})
			end)
		end
	end)
	-- the dome inflates round the caster and stays while the shield holds. Someone else's cast that reaches us after
	-- its hit frame still shows the shield for what is left.
	local lateBy = math.max(0, c.late - hitAt)
	ArtKit.cue(c, hitAt + lateBy, function()
		local r = ArtKit.root(c)
		if not r or not ArtKit.seen(c, r.Position) then
			return
		end
		local life = math.max(seconds - lateBy, 0.5) + 0.1
		local function center(): Vector3?
			local rr = FX.rootOf(model)
			return if rr then rr.Position - UP * DOME_DROP else nil
		end
		local hue = math.random()
		local dome = bubble({
			at = r.Position - UP * DOME_DROP,
			path = function(_e: number): Vector3?
				return center()
			end,
			size = 2,
			toSize = DOME,
			grow = 0.26,
			life = life,
			tier = 4,
			t = 0.8,
			wobble = 0.035,
			hz = 1.1,
			jelly = 0.2,
			flat = 0,
			hue = hue,
			hueRate = 0.16,
			tint = 0.12,
			burst = "quiet",
		})
		local at = r.Position
		local g = ArtKit.ground(c, at)
		-- the inflation: the skin snaps taut, a ring of film races over the ground, drops and bubbles flung off it
		foamRing(g, 3, 13, 0.55)
		snap(at, DOME * 0.8, DOME * 1.35, 0.3, PINK)
		drops(g.pos + UP * 0.6, UP, 14, ArtKit.n(c, 14, at, 4), 0.42, 0.9, model)
		spill(at + UP * 2, ArtKit.n(c, 10, at, 3), 12, 0.6, 1.4, 0.9, 0.6)
		flash(at + UP * 0.5, 5, 0.12, AQUA, true)
		ArtKit.punch(c, at, "skill", AQUA)
		if not dome then
			return
		end
		-- held: bubbles stream up over its surface on the side the camera sees, light runs round it in bands, and
		-- suds sit round its foot
		ArtKit.every(c, life - 0.2, 0.11, function()
			local cc = center()
			if not cc or not dome.alive() then
				return
			end
			local R = dome.size() * 0.5
			local cam = camCF().Position
			local face = math.atan2(cam.Z - cc.Z, cam.X - cc.X)
			local phi0 = face + rnd(-1.3, 1.3)
			local s = rnd(0.5, 1.15)
			local span = rnd(0.9, 1.4)
			local groundY = cc.Y + DOME_DROP - 3
			local th0 = math.acos(math.clamp((groundY - cc.Y) / R, -1, 1)) - 0.05
			local twist = rnd(-1.2, 1.2)
			bubble({
				at = cc,
				size = s * 0.4,
				toSize = s,
				grow = 0.15,
				life = span + 0.45,
				tier = if s > 0.85 then 3 else 2,
				minor = true,
				path = function(e: number): Vector3?
					local c2 = center()
					if not c2 or not dome.alive() then
						return nil
					end
					local u = e / span
					local rad = dome.size() * 0.5 + s * 0.5 + 0.08
					if u <= 1 then
						-- sliding up the film from its foot to its crown, curling round as it goes
						local th = th0 + (0.12 - th0) * smooth(u)
						local phi = phi0 + twist * u
						return c2
							+ Vector3.new(
								math.sin(th) * math.cos(phi) * rad,
								math.cos(th) * rad,
								math.sin(th) * math.sin(phi) * rad
							)
					end
					-- let go at the crown: it floats up and away
					local over = e - span
					return c2
						+ UP * (rad + over * 3.5)
						+ Vector3.new(math.cos(phi0), 0, math.sin(phi0)) * over * 1.2
				end,
			})
		end)
		ArtKit.every(c, life - 0.4, 0.75, function()
			local rr = FX.rootOf(model)
			if not rr or not dome.alive() then
				return
			end
			-- a band of light running round the dome (a ring just outside the film, turning about the up axis), and
			-- its glint flares
			dome.gleam()
			local a0 = math.random() * math.pi * 2
			local d = dome.size() + 0.4
			FX.mesh(has("ak_torus", "ring"), {
				cf = CFrame.new(0, -DOME_DROP, 0)
					* CFrame.Angles(0, a0, 0)
					* CFrame.Angles(0, 0, HALF_PI),
				toCF = CFrame.new(0, -DOME_DROP, 0)
					* CFrame.Angles(0, a0 + 2.4, 0)
					* CFrame.Angles(0, 0, HALF_PI),
				size = Vector3.new(d, 0.25, d),
				color = iriNeon(math.random()),
				toColor = iriNeon(math.random()),
				material = NEON,
				t = 0.3,
				toT = 1,
				fadeAt = 0.5,
				life = 0.9,
				ease = "inout",
				follow = rr,
			})
		end)
		local footCount = ArtKit.n(c, 14, at, 5)
		for k = 1, footCount do
			local a = k / footCount * math.pi * 2 + rnd(-0.15, 0.15)
			local s = rnd(0.5, 1.1)
			local rad = rnd(5.3, 6.2)
			bubble({
				at = g.pos,
				size = 0.2,
				toSize = s,
				grow = rnd(0.15, 0.4),
				life = life * rnd(0.85, 1),
				tier = if s > 0.85 then 2 else 1,
				minor = true,
				squash = Vector3.new(1.06, 0.9, 1.06),
				path = function(_e: number): Vector3?
					local rr = FX.rootOf(model)
					if not rr then
						return nil
					end
					return rr.Position
						+ Vector3.new(math.cos(a) * rad, -3 + s * 0.42, math.sin(a) * rad)
				end,
			})
		end
		-- the server's shield (EB_Shield holds its end, server time): when it breaks (cleared) the dome goes quietly and
		-- shield_pop draws the burst (it pops the dome at once through `shields`); when its time runs out it pops into
		-- drops; when the server never put one up (a cast cancelled before its hit) it goes quietly
		shields[model] = dome
		local wasOn = false
		ArtKit.tickAs(c, life + 0.2, function(e)
			if not dome.alive() then
				if shields[model] == dome then
					shields[model] = nil
				end
				return
			end
			local v = model:GetAttribute("EB_Shield")
			local on = typeof(v) == "number" and v > workspace:GetServerTimeNow()
			if on then
				wasOn = true
			elseif wasOn or e > 1.0 then
				local timedOut = wasOn and typeof(v) == "number"
				local pos = dome.at()
				local sz = dome.size()
				dome.pop(true)
				if shields[model] == dome then
					shields[model] = nil
				end
				if timedOut and ArtKit.seen(c, pos) then
					-- the soap gives out: a soft pop, drops raining off where its film was, a splash, suds
					local col = iri(hue + 0.4)
					snap(pos, sz, sz * 1.45, 0.3, col)
					local pts: { Vector3 } = {}
					for k = 1, 10 do
						local a = k / 10 * math.pi * 2
						table.insert(
							pts,
							pos
								+ Vector3.new(
									math.cos(a) * sz * 0.45,
									rnd(0.5, sz * 0.45),
									math.sin(a) * sz * 0.45
								)
						)
					end
					drops(pts, UP, 6, ArtKit.n(c, 30, pos, 8), 0.45, 0.8, model)
					spill(pos + UP * 2, ArtKit.n(c, 8, pos, 3), 8, 0.6, 1.3, 1)
					local gg = ArtKit.ground(c, pos + UP * DOME_DROP)
					crowns(gg, 4.8, 3, 2.4, model)
					suds(gg, 4.5, ArtKit.n(c, 10, pos, 3), 2.5)
					ArtKit.punch(c, pos, "light")
				end
			end
		end)
	end)
end

-- ------------------------------------------------------------------ V: Bubble Storm

type SpiralBubble = { h: Handle, band: number, hj: number }

local function storm(c: Ctx)
	local spec = c.spec
	local hitAt = spec.hitAt
	local delay = spec.delay
	local times = ArtKit.pulses(spec)
	local finale = times[#times]
	local radius = spec.radius
	local model = c.model
	-- the spiral: a cone of three winding arms of bubbles, wide at its foot and tapering up round the great bubble at
	-- its heart (tall enough to tower over the caster, low enough that the camera behind sees all of it)
	local H = 19
	local ARMS = 3
	local OMEGA = 2.1 -- the whole spiral turns this fast (rad/s)
	local TWIST = 0.26 -- its arms wind this much per stud up
	local function rAt(h: number): number
		return 10.5 - 0.32 * h
	end
	ArtKit.charge(c, { color = PINK, seconds = hitAt, strength = 1 })
	ArtKit.cue(c, 0, function()
		ArtKit.dim(c, DIM, finale + 0.1, 0.5)
	end)
	local mother: Handle? = nil
	-- the gather: a great bubble swells over the raised hands, fed by streams of bubbles rising off the ground; at the
	-- aim the ground froths, a ring of bubbles marks the area and bubbles spurt up out of it
	ArtKit.cue(c, 0, function()
		local r = ArtKit.root(c)
		if not r then
			return
		end
		if ArtKit.seen(c, r.Position) then
			local life = math.max(0.1, hitAt)
			mother = bubble({
				at = ArtKit.hands(c) + UP * 1.5,
				size = 1,
				toSize = 7,
				grow = life * 0.95,
				smooth = true,
				life = life,
				tier = 4,
				wobble = 0.1,
				hz = 1.6,
				hueRate = 0.6,
				burst = "quiet",
				path = function(_e: number): Vector3?
					local lh = FX.partOf(model, "LeftHand")
					local rh = FX.partOf(model, "RightHand")
					if not lh or not rh then
						return nil
					end
					local m = mother
					local s = if m then m.size() else 1
					return (lh.Position + rh.Position) / 2 + UP * (s * 0.5 + 0.4)
				end,
			})
			local g = ArtKit.ground(c, r.Position)
			foam(g, 1.5, 7, hitAt + 1.5)
			ArtKit.every(c, life - 0.05, 0.03, function()
				local m = mother
				local rr = FX.rootOf(model)
				if not m or not m.alive() or not rr then
					return
				end
				local a = math.random() * math.pi * 2
				local rad = rnd(3, 7)
				local from = Vector3.new(
					rr.Position.X + math.cos(a) * rad,
					g.pos.Y + 0.4,
					rr.Position.Z + math.sin(a) * rad
				)
				local s = rnd(0.5, 1.2)
				local span = rnd(0.35, 0.55)
				local side = Vector3.new(-math.sin(a), 0.4, math.cos(a)) * rad * 0.6
				bubble({
					at = from,
					size = s * 0.4,
					toSize = s,
					grow = 0.1,
					life = span,
					tier = 2,
					burst = "quiet",
					minor = true,
					path = function(e: number): Vector3?
						if not m.alive() then
							return nil
						end
						local u = math.clamp(e / span, 0, 1)
						local to = m.at()
						return bezier(
							from,
							from + UP * 3 + side,
							to + side * 0.3 - UP,
							to,
							outCubic(u)
						)
					end,
					onPop = function()
						m.kick(0.05)
					end,
				})
			end)
		end
	end)
	local g0: FX.Ground? = nil
	ArtKit.cue(c, 0.12, function()
		local at = ArtKit.center(c)
		if not ArtKit.seen(c, at) then
			return
		end
		local g = ArtKit.ground(c, at + UP * 4)
		g0 = g
		foam(g, 4, radius, finale + 4.5 - 0.12)
		ArtKit.light(g.pos + UP * 6, PINK, 40, 1.2, 1.2)
		-- the area boils: bubbles well up out of the ground all over it
		ArtKit.every(c, hitAt - 0.12, 0.035, function()
			local p = ArtKit.inDisc(g.pos, radius * 0.95)
			local s = rnd(0.5, 1.6)
			bubble({
				at = p + UP * (s * 0.4),
				vel = UP * rnd(2, 5),
				size = s * 0.3,
				toSize = s,
				grow = 0.14,
				life = rnd(0.45, 0.85),
				tier = if s > 1.1 then 2 else 1,
				rise = 2,
				drag = 1.5,
				minor = true,
			})
		end)
		-- the ring of bubbles marking the area, sitting on its edge (they lift into the spiral on the release)
		local ringN = ArtKit.n(c, 22, g.pos, 8)
		for k = 1, ringN do
			local a = k / ringN * math.pi * 2
			local s = rnd(1.8, 2.8)
			local start = 0.15 + (k - 1) / ringN * 0.5
			ArtKit.cue(c, start, function()
				local p = g.pos + Vector3.new(math.cos(a) * radius, s * 0.42, math.sin(a) * radius)
				local life = math.max(0.1, hitAt - (start + 0.12) + 0.06 + (k / ringN) * 0.18)
				bubble({
					at = p,
					size = 0.4,
					toSize = s,
					grow = 0.25,
					life = life,
					tier = 3,
					wobble = 0.08,
					squash = Vector3.new(1.05, 0.92, 1.05),
				})
			end)
		end
		-- small spurts of bubbles before the storm breaks
		-- (cue times inside this cue run from now, 0.12 into the cast)
		for _, t in { 0.7, 0.82, 0.92 } do
			ArtKit.cue(c, t - 0.12, function()
				local p = ArtKit.inDisc(g.pos, radius * 0.55)
				for _ = 1, ArtKit.n(c, 7, p, 3) do
					local s = rnd(0.8, 1.6)
					bubble({
						at = p + UP * 0.6 + randomDir() * 0.6,
						vel = (UP * rnd(18, 28) + randomDir() * 6),
						size = s * 0.4,
						toSize = s,
						grow = 0.1,
						life = rnd(0.55, 0.9),
						tier = 2,
						drag = 2.4,
						rise = 1,
					})
				end
				local gp = ArtKit.ground(c, p + UP * 3)
				splash(gp, 2, ArtKit.n(c, 5, p, 2), model)
			end)
		end
	end)
	-- the release: the great bubble is hurled to the aim in a high arc and hangs at the heart of the storm, while
	-- hundreds of bubbles burst up out of the ground and swirl into a towering spiral
	local band: { { SpiralBubble } } = { {}, {}, {}, {}, {} }
	local heartH = 9.5
	local heart: Handle? = nil
	ArtKit.cue(c, hitAt, function()
		local r = ArtKit.root(c)
		local at = ArtKit.center(c)
		local g = g0 or ArtKit.ground(c, at + UP * 4)
		local seen = ArtKit.seen(c, at)
		local m = mother
		local fromPos = if m and m.alive() then m.at() else (if r then r.Position + UP * 5 else at)
		local fromSize = if m and m.alive() then m.size() else 6
		if m then
			m.pop(true)
		end
		local fwd = ArtKit.basis(c)
		-- at the hands: the throw
		if r and ArtKit.seen(c, r.Position) then
			local hp = ArtKit.hands(c) + UP * 1.2
			snap(hp, 3, 9, 0.3, PINK)
			snap(fromPos, fromSize, fromSize * 1.6, 0.25, GOLD)
			drops(fromPos, fwd + UP * 0.5, 18, ArtKit.n(c, 14, hp, 4), 0.42, 0.7, model)
			for _ = 1, ArtKit.n(c, 18, hp, 6) do
				local s = rnd(0.6, 1.5)
				bubble({
					at = fromPos + randomDir() * 1.5,
					vel = unit(fwd * 1.2 + randomDir(0.4) * 1.1, fwd) * rnd(12, 24),
					size = s * 0.4,
					toSize = s,
					grow = 0.12,
					life = rnd(0.5, 1),
					tier = 2,
					rise = 2,
					drag = 2.2,
					minor = true,
				})
			end
			ArtKit.punch(c, hp, "heavy", HAZE)
		end
		if not seen then
			return
		end
		local heartPos = g.pos + UP * heartH
		local t0 = FX.now()
		local apex = (fromPos + heartPos) / 2 + UP * 12
		heart = bubble({
			at = fromPos,
			size = fromSize,
			toSize = 10,
			grow = delay + 0.2,
			smooth = true,
			life = (finale - hitAt) + 0.05,
			tier = 4,
			wobble = 0.08,
			hz = 1.2,
			hueRate = 0.45,
			tint = 0.18,
			burst = "quiet",
			path = function(e: number): Vector3?
				local u = math.clamp(e / delay, 0, 1)
				if u < 1 then
					return bezier(fromPos, fromPos + UP * 8, apex, heartPos, outCubic(u))
				end
				local over = e - delay
				return heartPos
					+ Vector3.new(
						math.cos(over * 1.3) * 0.5,
						math.sin(over * 2.1) * 0.6,
						math.sin(over * 1.3) * 0.5
					)
			end,
		})
		-- the spiral: bubbles burst up out of the ground and ride three winding arms up to their places
		local perArm = ArtKit.n(c, 40, at, 14)
		type Seed = { t: number, h: number, a: number, s: number, tier: number, jr: number }
		local seeds: { Seed } = {}
		for arm = 1, ARMS do
			for j = 1, perArm do
				local h = H * (j - 0.5) / perArm + rnd(-0.4, 0.4)
				local kind = j % 6
				local s: number
				local tier: number
				if kind == 3 then
					s, tier = rnd(4.5, 6.5), 4
				elseif kind == 1 or kind == 5 then
					s, tier = rnd(2.2, 3.5), 3
				else
					s, tier = rnd(1.2, 2), if j % 2 == 0 then 2 else 1
				end
				table.insert(seeds, {
					t = (h / H) * 0.16 + rnd(0, 0.03),
					h = math.max(0.5, h),
					a = (arm - 1) / ARMS * math.pi * 2 + rnd(-0.15, 0.15),
					s = s,
					tier = tier,
					jr = rnd(-0.8, 0.8),
				})
			end
		end
		table.sort(seeds, function(x: Seed, y: Seed): boolean
			return x.t < y.t
		end)
		local nextSeed = 1
		local RISE = 0.24
		ArtKit.tickAs(c, 0.3, function(e)
			while nextSeed <= #seeds and seeds[nextSeed].t <= e do
				local sd = seeds[nextSeed]
				nextSeed += 1
				local hj, a0, jr = sd.h, sd.a, sd.jr
				local h = bubble({
					at = g.pos + Vector3.new(math.cos(a0) * rAt(0), 0.5, math.sin(a0) * rAt(0)),
					size = sd.s * 0.3,
					toSize = sd.s,
					grow = 0.2,
					life = (finale - hitAt) + 0.6,
					tier = sd.tier,
					wobble = 0.09,
					hz = rnd(1.2, 2),
					hueRate = rnd(0.3, 0.7),
					path = function(age: number): Vector3?
						local u = math.clamp(age / RISE, 0, 1)
						local k = outCubic(u)
						local hh = hj * k
						local rr = rAt(hh) + jr
						local th = a0 + hh * TWIST + OMEGA * (FX.now() - t0) - (1 - k) * 1.3
						return g.pos
							+ Vector3.new(
								math.cos(th) * rr,
								hh + 0.6 + math.sin(age * 2 + a0) * 0.3,
								math.sin(th) * rr
							)
					end,
				})
				if h then
					local bi = math.clamp(math.floor(hj / H * 5) + 1, 1, 5)
					table.insert(band[bi], { h = h, band = bi, hj = hj })
				end
			end
		end)
		-- the feed at the spiral's foot: bubbles boil up out of the middle until the end
		ArtKit.every(c, finale - hitAt, 0.03, function()
			local p = ArtKit.inDisc(g.pos, 5)
			local s = rnd(0.6, 1.4)
			bubble({
				at = p + UP * 0.5,
				vel = UP * rnd(10, 18) + randomDir() * 2,
				size = s * 0.4,
				toSize = s,
				grow = 0.12,
				life = rnd(0.5, 0.9),
				tier = if s > 1 then 2 else 1,
				drag = 1.4,
				rise = 3,
				minor = true,
			})
		end)
		-- the ground answers the throw: a ring of film racing out and crowns round the rim
		foamRing(g, radius * 0.6, radius * 1.1, 0.55)
		for k = 1, 4 do
			local a = k / 4 * math.pi * 2 + 0.4
			local p = g.pos + Vector3.new(math.cos(a) * radius * 0.9, 0, math.sin(a) * radius * 0.9)
			after((k - 1) * 0.05, function()
				local gp = ArtKit.ground(c, p + UP * 3)
				splash(gp, 2.4, ArtKit.n(c, 4, p, 1), model)
			end)
		end
		ArtKit.light(g.pos + UP * 10, AQUA, 50, 2, 1.4)
	end)
	-- the storm catches the light: a sparkle runs up the spiral, every bubble's glints flaring in turn, and the heart
	-- flashes as it lands
	ArtKit.cue(c, hitAt + delay - 0.2, function()
		for _, list in band do
			for _, sb in list do
				local h = sb.h
				after(sb.hj / H * 0.22, function()
					if h.alive() then
						h.gleam()
					end
				end)
			end
		end
		after(0.18, function()
			local hb = heart
			if hb and hb.alive() then
				hb.gleam()
				hb.kick(0.25)
			end
		end)
	end)
	-- the cascade: each pulse chain-pops the next band of the spiral (a ripple of pops running round it), bursts,
	-- drops and spray; the last bursts the heart and everything left
	for i, t in times do
		ArtKit.cue(c, t, function()
			local at = ArtKit.center(c)
			local g = g0 or ArtKit.ground(c, at + UP * 4)
			if not ArtKit.seen(c, at) then
				return
			end
			local col = iri(i * 0.2)
			if i < #times then
				local list = band[math.min(i, 5)]
				local alive: { SpiralBubble } = {}
				for _, sb in list do
					if sb.h.alive() then
						table.insert(alive, sb)
					end
				end
				-- a ripple round the spiral: pop them in order of their angle
				table.sort(alive, function(x: SpiralBubble, y: SpiralBubble): boolean
					local px, py = x.h.at() - g.pos, y.h.at() - g.pos
					return math.atan2(px.Z, px.X) < math.atan2(py.Z, py.X)
				end)
				local n = #alive
				for k, sb in alive do
					after((k - 1) / math.max(n, 1) * 0.17, function()
						sb.h.pop()
					end)
				end
				local h = (i - 0.5) / 5 * H
				local mid = g.pos + UP * h
				wave(mid, rAt(h) * 0.7, rAt(h) + 8, 0.4, col)
				local pts: { Vector3 } = {}
				for k = 1, 8 do
					local a = k / 8 * math.pi * 2
					table.insert(
						pts,
						mid + Vector3.new(math.cos(a) * rAt(h), 0, math.sin(a) * rAt(h))
					)
				end
				drops(pts, UP, 10, ArtKit.n(c, 22, mid, 6), 0.45, 1, model)
				for _ = 1, 2 do
					local p = ArtKit.inDisc(g.pos, radius * 0.8)
					local gp = ArtKit.ground(c, p + UP * 4)
					splash(gp, rnd(3, 4.2), ArtKit.n(c, 4, p, 1), model)
				end
				if i == 1 then
					-- the first hit is the heavy one: the foot of the storm bursts out over the whole area
					flash(g.pos + UP * 2, 12, 0.22, PINK, true)
					foamRing(g, 4, radius * 1.3, 0.65)
					ArtKit.punch(c, g.pos + UP * 4, "ultimate", HAZE)
				else
					ArtKit.punch(c, mid, "heavy", HAZE)
				end
			else
				-- the finale: the heart of the storm bursts, and every bubble left goes with it
				local hb = heart
				local hp = if hb and hb.alive() then hb.at() else g.pos + UP * heartH
				local hs = if hb and hb.alive() then hb.size() else 11
				if hb then
					hb.pop(true)
				end
				local rest: { SpiralBubble } = {}
				for _, list in band do
					for _, sb in list do
						if sb.h.alive() then
							table.insert(rest, sb)
						end
					end
				end
				table.sort(rest, function(x: SpiralBubble, y: SpiralBubble): boolean
					return (x.h.at() - hp).Magnitude < (y.h.at() - hp).Magnitude
				end)
				local n = #rest
				for k, sb in rest do
					after(0.03 + (k - 1) / math.max(n, 1) * 0.28, function()
						sb.h.pop()
					end)
				end
				flash(hp, hs * 1.5, 0.26, PINK, true)
				snap(hp, hs, hs * 2.6, 0.45, GOLD)
				wave(hp, hs * 0.5, radius * 1.9, 0.6, AQUA)
				wave(hp, hs * 0.4, radius * 1.3, 0.5, PINK, 0.06)
				drops(hp, UP, 30, ArtKit.n(c, 60, hp, 16), 0.5, 1, model)
				spill(hp, ArtKit.n(c, 18, hp, 6), 24, 1, 2.6, 1.6, 0.3)
				cloud(hp, ArtKit.n(c, 22, hp, 8), 1.6, 3.6, 14, 2.4)
				foamRing(g, 6, radius * 1.6, 0.8)
				for k = 1, 6 do
					local p = ArtKit.inDisc(g.pos, radius * 0.85)
					after(0.1 + k * 0.05, function()
						local gp = ArtKit.ground(c, p + UP * 4)
						splash(gp, rnd(4.2, 5.4), ArtKit.n(c, 4, p, 1), model)
					end)
				end
				ArtKit.light(hp, PINK, 60, 4, 0.7)
				ArtKit.punch(c, hp, "ultimate", HAZE)
			end
		end)
	end
	-- the aftermath: soapy rain falls out of the burst, suds blanket the ground and pop one by one, bubbles drift up
	-- and float away
	ArtKit.cue(c, finale + 0.05, function()
		local at = ArtKit.center(c)
		if not ArtKit.seen(c, at) then
			return
		end
		local g = g0 or ArtKit.ground(c, at + UP * 4)
		ArtKit.every(c, 1.6, 0.04, function()
			local p = ArtKit.inDisc(g.pos, radius * 0.9) + UP * rnd(12, 22)
			drops(p, -UP, 4, 3, 0.45, 0.3, model)
		end)
		suds(g, radius * 0.85, ArtKit.n(c, 34, at, 10), 4.5, false, 0.05, 1.6)
		-- the soaked ground keeps bubbling for a while: bubbles well up out of it and float off
		ArtKit.every(c, 3, 0.1, function()
			local s = rnd(0.8, 1.8)
			bubble({
				at = ArtKit.inDisc(g.pos, radius * 0.8) + UP * (s * 0.4),
				vel = UP * rnd(1.5, 3),
				size = s * 0.3,
				toSize = s,
				grow = 0.25,
				life = rnd(0.8, 1.4),
				tier = 2,
				rise = 1,
				drag = 1,
				minor = true,
			})
		end)
		for k = 1, ArtKit.n(c, 14, at, 5) do
			local p = ArtKit.inDisc(g.pos, radius * 0.7)
			local s = rnd(1.5, 3.2)
			after(k * 0.1, function()
				bubble({
					at = p + UP * rnd(1, 5),
					vel = UP * rnd(1.5, 3) + randomDir() * 1.5,
					size = s * 0.3,
					toSize = s,
					grow = 0.3,
					life = rnd(2.4, 4),
					tier = if s > 2.4 then 4 else 3,
					rise = 0.4,
					drag = 0.3,
					wobble = 0.1,
					minor = true,
				})
			end)
		end
	end)
end

-- ------------------------------------------------------------------ F: Bubble Hop

local function hop(c: Ctx)
	local spec = c.spec
	local hitAt = spec.hitAt
	local raw = spec.raw
	local jump = if type(raw) == "table" and type(raw.jumpStuds) == "number"
		then raw.jumpStuds
		else 30
	local glide = ArtKit.ride(spec)
	local grav = math.max(workspace.Gravity, 1)
	local apex = math.sqrt(2 * grav * jump) / grav
	local rideLife = apex + glide + 0.15
	local model = c.model
	ArtKit.charge(c, { color = AQUA, seconds = hitAt, strength = 0.45 })
	-- the dip: a springy bubble swells under the feet, squashed flat by the weight on it
	ArtKit.cue(c, 0, function()
		local r = ArtKit.root(c)
		if not r or not ArtKit.seen(c, r.Position) then
			return
		end
		local g = ArtKit.ground(c, r.Position)
		local life = math.max(0.08, hitAt)
		bubble({
			at = g.pos + UP * 0.5,
			size = 1.5,
			toSize = 6.4,
			grow = life * 0.9,
			smooth = true,
			life = life,
			tier = 4,
			wobble = 0.1,
			hz = 3,
			jelly = 0.18,
			squash = Vector3.new(1.2, 0.6, 1.2),
			burst = "quiet",
			path = function(e: number): Vector3?
				local u = math.clamp(e / life, 0, 1)
				return g.pos + UP * (0.4 + 1.2 * smooth(u))
			end,
		})
		foam(g, 1, 4, hitAt + 2)
		suds(g, 3, ArtKit.n(c, 8, r.Position, 3), hitAt + 0.8, true)
	end)
	-- the spring: it pops under the feet and throws them up, inside a bubble of their own
	local ride: Handle? = nil
	ArtKit.cue(c, hitAt, function()
		local r = ArtKit.root(c)
		if not r then
			return
		end
		local g = ArtKit.ground(c, r.Position)
		local at = g.pos + UP * 1.4
		if ArtKit.seen(c, at) then
			flash(at, 4.5, 0.1, AQUA, true)
			snap(at, 5, 12, 0.3, PINK)
			snap(at, 3, 8, 0.22, GOLD, 0.04)
			drops(at, UP, 22, ArtKit.n(c, 22, at, 6), 0.42, 0.85, model)
			crowns(g, 2.8, 3, 2.2, model)
			foamRing(g, 2, 10, 0.5)
			for _ = 1, ArtKit.n(c, 10, at, 4) do
				local s = rnd(0.7, 1.6)
				bubble({
					at = at + randomDir() * 1.2,
					vel = UP * rnd(30, 60) + randomDir() * 6,
					size = s * 0.4,
					toSize = s,
					grow = 0.12,
					life = rnd(0.8, 1.4),
					tier = if s > 1.1 then 3 else 2,
					drag = 2.6,
					rise = 2,
					minor = true,
				})
			end
			ArtKit.punch(c, at, "skill", AQUA)
		end
		if not ArtKit.seen(c, r.Position) then
			return
		end
		ride = bubble({
			at = r.Position + UP * 0.3,
			size = 3,
			toSize = 8,
			grow = 0.22,
			life = rideLife,
			tier = 4,
			t = 0.76,
			wobble = 0.06,
			hz = 1.8,
			jelly = 0.3,
			flat = 0.5,
			hueRate = 0.3,
			tint = 0.15,
			burst = "quiet",
			path = function(_e: number): Vector3?
				local rr = FX.rootOf(model)
				return if rr then rr.Position + UP * 0.3 else nil
			end,
		})
		local rb = ride
		if not rb then
			return
		end
		-- riding: little bubbles shed off its underside, and it watches for the landing
		local landed = false
		ArtKit.tickAs(c, rideLife + 0.1, function(e)
			if landed or not rb.alive() then
				return
			end
			local rr = FX.rootOf(model)
			if not rr then
				return
			end
			local done = e >= rideLife - 0.05
			if not done and e > apex + 0.25 and not rr.Anchored then
				local gg = FX.ground(rr.Position, model, 6)
				done = gg.hit
					and rr.AssemblyLinearVelocity.Y > -4
					and (rr.Position - gg.pos).Magnitude < 3.8
			end
			if done then
				landed = true
				local pos = rb.at()
				local sz = rb.size()
				rb.pop(true)
				if ArtKit.seen(c, pos) then
					local cc = iri(math.random())
					flash(pos, sz * 0.9, 0.1, cc, true)
					snap(pos, sz, sz * 1.8, 0.28, cc)
					drops(pos, UP, 14, ArtKit.n(c, 18, pos, 5), 0.42, 1, model)
					spill(pos, ArtKit.n(c, 8, pos, 3), 9, 0.6, 1.4, 1)
					local gg = FX.ground(pos, model, 10)
					if gg.hit then
						splash(gg, 3, ArtKit.n(c, 5, pos, 2), model)
						suds(gg, 3.2, ArtKit.n(c, 10, pos, 3), 2.4)
						foam(gg, 1, 4, 2.5)
					end
					ArtKit.punch(c, pos, "light")
				end
			end
		end)
		ArtKit.every(c, rideLife - 0.1, 0.07, function()
			if landed or not rb.alive() then
				return
			end
			local pos = rb.at()
			local s = rnd(0.35, 0.9)
			bubble({
				at = pos - UP * rb.size() * 0.42 + randomDir() * 1.2,
				vel = randomDir(-0.1) * 2 + UP * 1,
				size = s * 0.4,
				toSize = s,
				grow = 0.1,
				life = rnd(0.4, 0.7),
				tier = if s > 0.7 then 2 else 1,
				rise = 3,
				drag = 1.5,
				minor = true,
			})
		end)
	end)
end

-- ------------------------------------------------------------------ the M1 chain (Water_M1_1..4)

type M1Def = { hands: { string }, side: number, size: number }
local M1: { M1Def } = {
	{ hands = { "LeftHand" }, side = -1, size = 3.8 },
	{ hands = { "RightHand" }, side = 1, size = 3.9 },
	{ hands = { "RightHand" }, side = 0, size = 2.4 },
	{ hands = { "LeftHand", "RightHand" }, side = 0, size = 5.4 },
}

-- Bubbles shed off a striking hand along its whole swing (from behind, the swing is drawn by them).
local function trail(c: Ctx, partName: string, from: number, to: number)
	local start = math.max(from, c.late)
	if start >= to then
		return
	end
	ArtKit.cue(c, start, function()
		local hp = ArtKit.part(c, partName)
		if not hp or FX.detail(hp.Position, c.mine) < 0.5 then
			return
		end
		ArtKit.every(c, to - start, 0.024, function()
			local s = rnd(0.5, 1.1)
			bubble({
				at = hp.Position + randomDir() * 0.3,
				vel = randomDir(0.3) * 1.5,
				size = s * 0.5,
				toSize = s,
				grow = 0.06,
				life = rnd(0.3, 0.55),
				tier = if s > 0.6 then 2 else 1,
				rise = 2.5,
				drag = 2.5,
				minor = true,
			})
		end)
	end)
end

local function m1(c: Ctx)
	local spec = c.spec
	local idx = math.clamp(spec.index, 1, #M1)
	local m = M1[idx]
	local hitAt = spec.hitAt
	local big = idx == #M1
	for _, name in m.hands do
		trail(c, name, 0.02, hitAt + 0.04)
	end
	local function contact(): (Vector3, Vector3, Vector3)
		local fwd, right = ArtKit.basis(c)
		local chest = ArtKit.chest(c)
		local at = if big
			then chest + fwd * 7 + UP * 1.7
			else chest + fwd * 5.4 + right * (if m.side < 0 then -3.6 else 2.6) + UP * 1
		return at, fwd, right
	end
	if idx == 3 then
		-- the palm sweep: a string of bubbles laid across the front right to left, popping down the line after it
		ArtKit.cue(c, math.max(0, hitAt - 0.07), function()
			local r = ArtKit.root(c)
			if not r then
				return
			end
			local fwd, right = ArtKit.basis(c)
			local chest = ArtKit.chest(c)
			if not ArtKit.seen(c, chest) then
				return
			end
			local count = 7
			for k = 1, count do
				local u = (k - 1) / (count - 1)
				local a = math.rad(62 - 132 * u)
				local p = chest
					+ fwd * (math.cos(a) * 4.6 + 0.8)
					+ right * (math.sin(a) * 4.6)
					+ UP * (0.6 - 0.5 * u)
				local s = if k == count then 3.4 else rnd(2, 2.8)
				after(u * 0.12, function()
					bubble({
						at = p,
						size = 0.4,
						toSize = s,
						grow = 0.05,
						life = 0.11 + (1 - u) * 0.03,
						tier = if k == count then 4 else 3,
						wobble = 0.12,
						hz = 3,
					})
				end)
			end
		end)
		ArtKit.cue(c, hitAt, function()
			local at = contact()
			ArtKit.punch(c, at, "light")
		end)
		return
	end
	-- the contact: a bubble blown up on the point where the camera behind sees it, popping on the hit
	ArtKit.cue(c, math.max(0, hitAt - (if big then 0.08 else 0.05)), function()
		local at = contact()
		if not ArtKit.seen(c, at) then
			return
		end
		bubble({
			at = at,
			size = if big then 1 else 0.6,
			toSize = m.size,
			grow = if big then 0.07 else 0.045,
			life = if big then 0.11 else 0.08,
			tier = if big then 4 else 3,
			wobble = 0.12,
			hz = 3,
			jelly = 0.2,
			burst = "quiet",
		})
	end)
	ArtKit.cue(c, hitAt + (if big then 0.03 else 0.03), function()
		local at, fwd = contact()
		if not ArtKit.seen(c, at) then
			return
		end
		local col = iri(idx * 0.23)
		if big then
			bigPop(at, m.size, 1, c.model, col)
			snap(at, 2.4, 11, 0.3, iri(idx * 0.23 + 0.4), 0.03)
			ArtKit.punch(c, at, "skill", PINK)
		else
			flash(at, m.size, 0.09, col)
			snap(at, m.size, m.size * 2.2, 0.22, col)
			drops(at, fwd + UP * 0.4, 14, ArtKit.n(c, 10, at, 3), 0.38, 0.8, c.model)
			spill(at, ArtKit.n(c, 6, at, 2), 9, 0.45, 1.1, 0.8, 0.3)
			ArtKit.punch(c, at, "light")
		end
	end)
end

-- ------------------------------------------------------------------ hits, effects, the module

local SCALE: { [string]: number } = { light = 1, heavy = 1.45, finisher = 1.7, ultimate = 2.3 }

-- A hit Bubble landed on `victim`: bubbles burst all over the body one after another, the skin snaps, soapy drops fly;
-- heavier hits splash at their feet and leave suds clinging to them; the ultimate's swallow them in a bubble that pops.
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
		local function body(): Vector3
			local vr = FX.rootOf(victim)
			return if vr then vr.Position + UP * 0.4 else at
		end
		-- the hit's bubble: it swells over the body and bursts on it (the ultimate's swallows them for a moment)
		local big = k >= 2
		local size = if big then 7.5 else 2.6 + 1.5 * k
		bubble({
			at = at,
			path = function(_e: number): Vector3?
				return body()
			end,
			size = size * 0.4,
			toSize = size,
			grow = if big then 0.08 else 0.05,
			life = if big then 0.26 else 0.08 + 0.03 * k,
			tier = 4,
			t = 0.74,
			wobble = 0.12,
			jelly = 0.3,
			burst = if k >= 1.4 then "big" else "drops",
		})
		-- smaller ones bursting round it one after another
		local count = if big then 5 elseif k >= 1.4 then 4 else 3
		for i = 1, count do
			local off = randomDir(0.2) * (1 + 0.45 * k)
			local s = rnd(1.2, 2) * (0.8 + 0.3 * k)
			after(0.03 + (i - 1) * 0.045, function()
				bubble({
					at = at + off,
					size = s * 0.3,
					toSize = s,
					grow = 0.04,
					life = 0.07,
					tier = if i == 1 then 3 else 2,
					wobble = 0.15,
					hz = 3,
				})
			end)
		end
		local col = iri(math.random())
		snap(at, 1.5, 3.6 * k, 0.24, col)
		flash(at, 1.5 * k, 0.1, col, big)
		drops(at, UP, 10 + 4 * k, FX.count(math.floor(8 * k), detail, 2), 0.42, 1, victim)
		if k >= 1.4 then
			-- the soap water lands round them, and suds cling to them, popping one by one
			local g = FX.ground(at, victim, 10)
			crowns(g, 2.6, 2, 1.1 * k, victim)
			local vr = FX.rootOf(victim)
			if vr then
				for _ = 1, FX.count(math.floor(3 * k), detail, 2) do
					local off = Vector3.new(rnd(-1, 1), rnd(-2.2, 1.6), rnd(-1, 1))
					local s = rnd(0.45, 1)
					bubble({
						at = vr.Position + off,
						follow = vr,
						size = s * 0.3,
						toSize = s,
						grow = 0.1,
						life = rnd(0.4, 1.1),
						tier = if s > 0.7 then 2 else 1,
						minor = true,
					})
				end
			end
		end
		if big then
			spill(at, FX.count(10, detail, 3), 14, 0.7, 1.6, 1)
		end
	end)
	FX.others = prev
	if not ok then
		report("hit", err)
	end
end

-- The server's effects for Bubble: shield_pop (the shield broke): the live dome goes at once and bursts here.
local function effect(id: string, at: Vector3, target: Instance?): boolean
	if id ~= "shield_pop" then
		return false
	end
	local model: Model? = if target and target:IsA("Model") then target else nil
	local dome = if model then shields[model] else nil
	local pos = at
	local sz = DOME
	if dome and dome.alive() then
		pos = dome.at()
		sz = dome.size()
		dome.pop(true)
	else
		pos = at - UP * DOME_DROP
	end
	if model and shields[model] == dome then
		shields[model] = nil
	end
	local mine = FX.isMine(model)
	if FX.detail(pos, mine) <= 0 then
		return true
	end
	local prev = FX.others
	local ok, err = pcall(function()
		FX.others = not mine
		local col = iri(math.random())
		flash(pos + UP * 4, 5, 0.12, PINK, true)
		cloud(pos + UP * 3, FX.count(14, FX.detail(pos, mine), 4), 1.3, 3, 10, 1.9)
		snap(pos, sz, sz * 1.9, 0.34, col)
		wave(pos + UP * 1.5, sz * 0.5, sz * 1.6, 0.42, iri(math.random()), 0.05)
		local pts: { Vector3 } = {}
		for k = 1, 12 do
			local a = k / 12 * math.pi * 2
			table.insert(
				pts,
				pos
					+ Vector3.new(
						math.cos(a) * sz * 0.42,
						rnd(1, sz * 0.4),
						math.sin(a) * sz * 0.42
					)
			)
		end
		drops(pts, UP, 22, FX.count(40, FX.detail(pos, mine), 10), 0.48, 1, model)
		spill(pos + UP * 2.5, FX.count(16, FX.detail(pos, mine), 5), 18, 0.7, 1.7, 1.1, 0.4)
		local g = FX.ground(pos + UP * (DOME_DROP + 1), model, 12)
		if g.hit then
			crowns(g, 5.5, 4, 2.2, model)
			foamRing(g, 3, 16, 0.6)
			foam(g, 2, 7, 3.5)
			suds(g, 5, FX.count(14, FX.detail(pos, mine), 4), 3)
		end
		ArtKit.punch(loose(model, pos, mine), pos, "heavy", PINK)
	end)
	FX.others = prev
	if not ok then
		report("shield_pop", err)
	end
	return true
end

local function cast(c: Ctx)
	local ok, err = pcall(function()
		local id = c.spec.id
		if id == "bubble_burst" then
			burst(c)
		elseif id == "trap_bubble" then
			trap(c)
		elseif id == "bubble_shield" then
			shield(c)
		elseif id == "bubble_storm" then
			storm(c)
		elseif id == "bubble_hop" then
			hop(c)
		end
	end)
	if not ok then
		report("cast", err)
	end
end

local function strike(c: Ctx)
	local ok: boolean, err: any = pcall(m1 :: any, c)
	if not ok then
		report("m1", err)
	end
end

local function flight(
	move: string,
	d: number,
	p: BasePart,
	_pal: Palette,
	mine: boolean,
	others: boolean
): ((Vector3, boolean?, number?) -> (), () -> ())
	local ok, impact, stop
	if move == "bubble_burst" then
		ok, impact, stop = pcall(burstFlight, d, p, mine, others)
	elseif move == "trap_bubble" then
		ok, impact, stop = pcall(trapFlight, d, p, mine, others)
	else
		return function() end, function() end
	end
	if ok then
		return impact, stop
	end
	report("flight", impact)
	return function() end, function() end
end

local Bubble: ArtsRegistry.ArtModule = {
	cast = cast,
	m1 = strike,
	flies = { bubble_burst = true, trap_bubble = true },
	flight = flight,
	effect = effect,
	hit = hit,
}

return Bubble
