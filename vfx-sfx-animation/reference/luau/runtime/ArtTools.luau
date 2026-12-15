--!strict
-- ArtTools: the plumbing the 2026-12-04 Art modules share (Flame, Tide, Stone, Gust and the rebuilt Sand; the user:
-- "overhaul the four starter powers ... follow the same overhaul method ... and also do sand"). The 15 earlier modules
-- each carry their own copy of these few helpers; this is the same code in one place. Nothing here draws a shape an
-- Art is known by (docs/ARTS_OVERHAUL.md: shared code is only the grammar, physics and timing): it is guarded timing,
-- ballistics, a mesh that changes through stages, a flash over a body, and where the ground is.

local ArtKit = require(script.Parent.ArtKit)
local FX = require(script.Parent.FX)

type Ctx = ArtKit.Ctx

local ArtTools = {}

local UP = Vector3.yAxis
local TAU = math.pi * 2
local HANDOFF = 0.004 -- a staged mesh's next stage is made this long before the last ends (no gap frame)

ArtTools.TAU = TAU

function ArtTools.rnd(a: number, b: number): number
	return a + (b - a) * math.random()
end

function ArtTools.spinCF(): CFrame
	return CFrame.Angles(math.random() * TAU, math.random() * TAU, math.random() * TAU)
end

-- A unit vector round the caster's forward: yaw radians to the right of it, pitch radians up.
function ArtTools.aimed(fwd: Vector3, right: Vector3, yaw: number, pitch: number?): Vector3
	local flat = fwd * math.cos(yaw) + right * math.sin(yaw)
	local p = pitch or 0
	return (flat * math.cos(p) + UP * math.sin(p)).Unit
end

export type Kit = {
	guard: (where: string, fn: () -> ...any) -> (),
	cue: (c: Ctx, t: number, fn: () -> ()) -> (),
	tick: (c: Ctx, life: number, fn: (e: number) -> ()) -> FX.TickHandle,
	every: (c: Ctx, life: number, step: number, fn: (e: number) -> ()) -> FX.TickHandle,
}

-- The guarded timing an Art draws with, its warnings tagged `[<name>]`: every cue and ticker body runs under pcall,
-- so a runtime error in an effect never breaks casting or FX's frame loop (a ticker that errors stops).
function ArtTools.kit(name: string): Kit
	local function guard(where: string, fn: () -> ...any)
		local ok, err = pcall(fn)
		if not ok then
			warn(`[{name}] {where}: {err}`)
		end
	end
	local function cue(c: Ctx, t: number, fn: () -> ())
		ArtKit.cue(c, t, function()
			guard("cue", fn)
		end)
	end
	local function tick(c: Ctx, life: number, fn: (e: number) -> ()): FX.TickHandle
		local handle: FX.TickHandle? = nil
		handle = ArtKit.tickAs(c, life, function(e)
			local ok, err = pcall(fn :: (number) -> ...any, e)
			if not ok then
				warn(`[{name}] ticker: {err}`)
				if handle then
					handle.stop()
				end
			end
		end)
		return handle :: FX.TickHandle
	end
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
	return { guard = guard, cue = cue, tick = tick, every = every }
end

-- The ground under p (probed from a little above it, the caster left out).
function ArtTools.groundAt(c: Ctx, p: Vector3): FX.Ground
	return FX.ground(p + Vector3.new(0, 3, 0), c.model, 60)
end

-- Terrain water comes back from FX.ground as Glass.
function ArtTools.isWater(g: FX.Ground): boolean
	return g.material == Enum.Material.Glass or g.material == Enum.Material.Water
end

-- Seconds for something thrown up at `vy` from `h` above the ground to land, under `grav`.
function ArtTools.landTime(vy: number, h: number, grav: number): number
	return (vy + math.sqrt(math.max(0, vy * vy + 2 * grav * math.max(h, 0)))) / grav
end

-- The launch velocity that carries a lob from `from` to `to` in `flight` seconds under `grav`.
function ArtTools.lobVel(from: Vector3, to: Vector3, flight: number, grav: number): Vector3
	local d = to - from
	return Vector3.new(d.X / flight, d.Y / flight + 0.5 * grav * flight, d.Z / flight)
end

-- A stand-in cast for things drawn outside one (a hit on a victim, a server effect, a projectile's impact).
function ArtTools.fakeCtx(model: Model?, mine: boolean, at: Vector3, pal: ArtKit.Palette): Ctx
	return {
		model = (model or workspace) :: any,
		spec = {} :: any,
		dir = Vector3.zero,
		point = at,
		late = 0,
		mine = mine,
		pal = pal,
	}
end

-- An invisible anchored part things ride on or follow, destroyed after `seconds` of effect time.
function ArtTools.carrier(at: CFrame, seconds: number): Part
	local p = Instance.new("Part")
	p.Name = "EB_ArtCarrier"
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Transparency = 1
	p.Size = Vector3.one * 0.4
	p.CFrame = at
	p.Parent = FX.folder()
	FX.after(seconds, function()
		p:Destroy()
	end)
	return p
end

export type Stage = {
	life: number,
	toCF: CFrame?,
	toSize: Vector3?,
	toColor: Color3?,
	t: number?,
	toT: number?,
	fadeAt: number?,
	ease: FX.Ease?,
	sizeEase: FX.Ease?,
}

export type StagedOpts = {
	cf: CFrame,
	size: Vector3,
	color: Color3,
	material: Enum.Material?,
	follow: BasePart?,
	spin: number?,
	delay: number?,
	reflectance: number?,
	stages: { Stage },
}

-- One kit mesh that changes through stages (rise, hold, sink; ignite, burn, die): each stage is its own FX.mesh
-- starting where the last one ended, so a piece can grow fast, hold for seconds and leave slowly.
function ArtTools.staged(name: string, o: StagedOpts)
	local cf, size, color = o.cf, o.size, o.color
	local at = o.delay or 0
	local last = 0
	for i, st in o.stages do
		local t0 = if st.t ~= nil then st.t else last
		local t1 = if st.toT ~= nil then st.toT else t0
		FX.mesh(name, {
			cf = cf,
			toCF = st.toCF,
			size = size,
			toSize = st.toSize,
			color = color,
			toColor = st.toColor,
			material = o.material,
			follow = o.follow,
			spin = o.spin,
			reflectance = o.reflectance,
			t = t0,
			toT = t1,
			fadeAt = st.fadeAt or 0,
			life = st.life + (if i < #o.stages then HANDOFF else 0),
			delay = math.max(0, at - (if i > 1 then HANDOFF else 0)),
			ease = st.ease or "out",
			sizeEase = st.sizeEase,
		})
		at += st.life
		cf = st.toCF or cf
		size = st.toSize or size
		color = st.toColor or color
		last = t1
	end
end

-- A flash of colour over a whole body (a Highlight fading out over `life`).
function ArtTools.bodyFlash(
	kit: Kit,
	c: Ctx,
	model: Model,
	fill: Color3,
	outline: Color3,
	life: number,
	t0: number
)
	local h = Instance.new("Highlight")
	h.FillColor = fill
	h.OutlineColor = outline
	h.FillTransparency = t0
	h.OutlineTransparency = math.min(1, t0 + 0.2)
	h.DepthMode = Enum.HighlightDepthMode.Occluded
	h.Adornee = model
	h.Parent = FX.folder()
	local gone = false
	local function finish()
		if not gone then
			gone = true
			h:Destroy()
		end
	end
	kit.tick(c, life + 0.1, function(e)
		if gone then
			return
		end
		local k = math.clamp(e / life, 0, 1)
		h.FillTransparency = t0 + (1 - t0) * k
		h.OutlineTransparency = math.min(1, t0 + 0.2 + (0.8 - t0) * k)
		if k >= 1 then
			finish()
		end
	end)
	FX.after(life + 0.3, finish)
end

-- A body part's path laid down as it moves: fn(point, travelled direction) about every `spacing` studs of the path
-- (the same at any frame rate or in slow motion), for `life` seconds.
function ArtTools.along(
	kit: Kit,
	c: Ctx,
	partName: string,
	life: number,
	spacing: number,
	fn: (at: Vector3, dir: Vector3, e: number) -> ()
)
	local part = ArtKit.part(c, partName)
	if not part or not ArtKit.seen(c, part.Position) then
		return
	end
	local last = part.Position
	kit.tick(c, life, function(e)
		local p = ArtKit.part(c, partName)
		if not p then
			return
		end
		local now = p.Position
		local d = now - last
		local steps = math.floor(d.Magnitude / spacing)
		if steps < 1 then
			return
		end
		steps = math.min(steps, 10)
		local dir = d.Unit
		for k = 1, steps do
			fn(last:Lerp(now, k / steps), dir, e)
		end
		last = now
	end)
end

-- The body parts effects cling to.
ArtTools.BODY = {
	"UpperTorso",
	"LowerTorso",
	"LeftUpperArm",
	"RightUpperArm",
	"Head",
	"LeftUpperLeg",
	"RightUpperLeg",
}

ArtTools.TIER_SIZE = {
	light = 1,
	skill = 1.3,
	heavy = 1.5,
	finisher = 1.6,
	ultimate = 2.2,
} :: { [string]: number }

return ArtTools
