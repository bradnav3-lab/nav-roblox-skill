--!strict
-- VolumeFX: fire, smoke and air drawn as real 3D volumes instead of flat sprites (the fireball and air ball lab,
-- the owner 2026-11-05: "the realistic ball shooting out", after the water, ice and earth labs). A puff is a ball that
-- lives in the world: it moves, rises or falls, drags to a stop, swells or shrinks, and changes colour and opacity
-- over its life:
--   fire    glowing balls (Neon), white-hot cooling to the palette's orange and red, flickering and shrinking as
--           they trail off, so a stream of them reads as flame licking back off a fireball
--   (smoke and haze stay the soft smoke and dust sheets: solid haze balls read as balloons in the quick check)
--   air     clear glass bubbles that bend the world behind them (PC and console) and faint shimmering shells
--           (ForceField): air is seen the way real air is, by what it distorts and what it carries
-- Everything runs on FX's effect time (hitstop and the review's slow motion hold it). Someone else's puffs are faded
-- by their opacity setting. The budget scales with the quality setting. `/eb waterlab off` puts the old sprites back.
local FX = require(script.Parent.FX)

local VolumeFX = {}

local MAX = 260 -- live puffs at full quality (each is a size, colour and position write a frame)
local MINOR_SHARE = 0.6 -- garnish (trails, embers, smoke) stops at this share of the budget, so blasts keep theirs
local POOL = 140

export type PuffOpts = {
	at: Vector3,
	vel: Vector3?, -- studs/s
	size: number, -- studs across at birth
	toSize: number?, -- at the end (default size)
	life: number,
	colors: { Color3 }, -- spread evenly over the life
	alpha: { number }, -- transparency, spread evenly over the life
	material: Enum.Material?, -- default Neon
	rise: number?, -- studs/s^2 upward (hot air rises; negative falls)
	drag: number?, -- per second (the speed shrinks by e^-drag each second)
	flicker: number?, -- 0..1: the size wobbles by this much (fire)
	minor: boolean?, -- garnish: refused once the budget is past MINOR_SHARE
}

type Puff = {
	p: Part,
	pos: Vector3,
	vel: Vector3,
	age: number,
	life: number,
	s0: number,
	s1: number,
	colors: { Color3 },
	alpha: { number },
	rise: number,
	drag: number,
	flicker: number,
	seed: number,
	fade: number,
	tint: boolean, -- the colour changes over its life (one colour is set once)
}

local live: { Puff } = {}
local pool: { Part } = {}
local ticker: FX.TickHandle? = nil
local lastE = 0
local cap = MAX -- this frame's budget (MAX by the quality setting, read once a frame)
local stepParts: { BasePart } = {}
local stepCFrames: { CFrame } = {}

-- The lab look is on (the default): `/eb waterlab off` (the workspace's EB_WaterLab) turns every lab off together.
function VolumeFX.on(): boolean
	return workspace:GetAttribute("EB_WaterLab") ~= false
end

local function take(): Part
	local p = table.remove(pool)
	if p then
		return p
	end
	local q = Instance.new("Part")
	q.Shape = Enum.PartType.Ball
	q.Anchored = true
	q.CanCollide = false
	q.CanQuery = false
	q.CanTouch = false
	q.CastShadow = false
	q.Massless = true
	q.TopSurface = Enum.SurfaceType.Smooth
	q.BottomSurface = Enum.SurfaceType.Smooth
	return q
end

local function give(p: Part)
	p.Parent = nil
	if #pool < POOL then
		table.insert(pool, p)
	else
		p:Destroy()
	end
end

local function sample(list: { number }, k: number): number
	local n = #list
	if n == 1 then
		return list[1]
	end
	local x = k * (n - 1)
	local i = math.clamp(math.floor(x), 0, n - 2)
	return list[i + 1] + (list[i + 2] - list[i + 1]) * (x - i)
end

local function sampleColor(list: { Color3 }, k: number): Color3
	local n = #list
	if n == 1 then
		return list[1]
	end
	local x = k * (n - 1)
	local i = math.clamp(math.floor(x), 0, n - 2)
	return list[i + 1]:Lerp(list[i + 2], x - i)
end

local function look(u: Puff, k: number)
	local s = u.s0 + (u.s1 - u.s0) * (1 - (1 - k) * (1 - k))
	if u.flicker > 0 then
		s *= 1 + u.flicker * math.noise(u.seed, u.age * 14)
	end
	u.p.Size = Vector3.one * math.max(s, 0.05)
	if u.tint then
		u.p.Color = sampleColor(u.colors, k)
	end
	local t = sample(u.alpha, k)
	u.p.Transparency = t + (1 - t) * u.fade
end

local function step(e: number)
	local dt = math.max(0, e - lastE)
	lastE = e
	cap = math.floor(MAX * FX.quality())
	local parts, cfs = stepParts, stepCFrames
	table.clear(parts)
	table.clear(cfs)
	local i = 1
	while i <= #live do
		local u = live[i]
		u.age += dt
		if u.age >= u.life then
			give(u.p)
			live[i] = live[#live]
			live[#live] = nil
		else
			u.vel = u.vel * math.exp(-u.drag * dt) + Vector3.new(0, u.rise * dt, 0)
			u.pos += u.vel * dt
			look(u, u.age / u.life)
			table.insert(parts, u.p)
			table.insert(cfs, CFrame.new(u.pos))
			i += 1
		end
	end
	if #parts > 0 then
		workspace:BulkMoveTo(parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
		table.clear(parts) -- (don't hold the pooled parts between frames)
	end
	if #live == 0 and ticker then
		ticker.stop()
		ticker = nil
	end
end

-- One puff. Returns false when it wasn't drawn (the budget is full, or someone else's at zero opacity).
function VolumeFX.puff(o: PuffOpts): boolean
	if not ticker then
		cap = math.floor(MAX * FX.quality())
	end
	if #live >= cap or (o.minor and #live >= cap * MINOR_SHARE) then
		return false
	end
	local fade = if FX.others then 1 - FX.settings.otherOpacity else 0
	if fade >= 0.999 then
		return false
	end
	local p = take()
	p.Material = o.material or Enum.Material.Neon
	local u: Puff = {
		p = p,
		pos = o.at,
		vel = o.vel or Vector3.zero,
		age = 0,
		life = math.max(o.life, 0.05),
		s0 = o.size,
		s1 = o.toSize or o.size,
		colors = o.colors,
		alpha = o.alpha,
		rise = o.rise or 0,
		drag = o.drag or 0,
		flicker = o.flicker or 0,
		seed = math.random() * 100,
		fade = fade,
		tint = #o.colors > 1,
	}
	p.Color = o.colors[1]
	look(u, 0)
	p.CFrame = CFrame.new(o.at)
	p.Parent = FX.folder()
	table.insert(live, u)
	if not ticker then
		lastE = 0
		ticker = FX.tick(math.huge, step) -- (stopped when the last puff goes; a finite life could run out under it)
	end
	return true
end

-- A random direction, `up` biasing it upward (0 any way, 1 only up).
function VolumeFX.dir(up: number?): Vector3
	local v = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5)
	if v.Magnitude < 1e-3 then
		v = Vector3.yAxis
	end
	v = v.Unit
	local b = up or 0
	return (v + Vector3.yAxis * b).Unit
end

return VolumeFX
