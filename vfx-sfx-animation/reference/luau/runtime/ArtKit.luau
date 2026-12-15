--!strict
-- ArtKit: the spectacle layer the 14 Arts are drawn with (the Arts overhaul, 2026-11-08; docs/ARTS_OVERHAUL.md).
-- the owner tested the Phase 2a/2b Arts and asked for every one to be "100X more dramatic and cooler and louder and
-- longer", real 3D like the water lab, each Art its own look, better than Blox Fruits: "these affects NEED TO GRAB
-- ATTENTION". The old modules fired 0.3 s blinks of thin, faint, recoloured fire and water with a camera nudge for the
-- caster alone. This kit is the grammar of drama every Art module (src/client/Arts/<Art>.luau) shares; the shapes on
-- screen are each Art's own:
--   * time on effect time (cue, every, tickAs), so hitstop and the review's slow motion hold everything;
--   * the body (hand, chest, basis) and where things land (ground, center, inDisc);
--   * screen beats that reach everyone near enough, scaled by distance (punch, bloom, charge, dim, impact frames);
--   * big 3D building blocks: expanding rings and domes, ground waves, flares, lightning, craters, lights;
--   * hiding a character while it is something else (a bolt, a cloud of smoke, a Pact form).
-- Nothing here plays sound (SoundController does, from each move's recipe).

local Players = game:GetService("Players")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local CombatRules = require(ReplicatedStorage.Shared.CombatRules)
local FX = require(script.Parent.FX)
local T = require(script.Parent.FXTemplates)

local ArtKit = {}

export type Palette = T.Palette
export type Spec = CombatRules.Spec
export type Ctx = {
	model: Model,
	spec: Spec,
	dir: Vector3,
	point: Vector3,
	late: number,
	mine: boolean,
	pal: Palette,
}
export type Tier = "light" | "skill" | "heavy" | "finisher" | "ultimate"

local WHITE = Color3.new(1, 1, 1)

-- ------------------------------------------------------------------ time (all on effect time)

-- An effect error is reported once and never breaks the frame or leaves FX.others set (2026-11-08 review).
local reported: { [string]: boolean } = {}
local function report(where: string, err: any)
	local key = where .. tostring(err)
	if not reported[key] then
		reported[key] = true
		warn(`[ArtKit] {where} failed: {err}`)
	end
end

-- fn at `t` seconds into the cast (late casts skip what is long over), drawn as the caster's.
function ArtKit.cue(c: Ctx, t: number, fn: () -> ())
	local due = t - c.late
	if due < -0.05 then
		return
	end
	local others = not c.mine
	FX.after(math.max(0, due), function()
		local prev = FX.others
		FX.others = others
		local ok: boolean, err: any = pcall(fn :: any)
		FX.others = prev
		if not ok then
			report("a cue", err)
		end
	end)
end

-- A per-frame ticker drawn as the caster's (tickers run outside the cast, so they set FX.others themselves).
-- fn isn't called once e passes life: cleanup belongs before that (leave a margin of a frame or two). A ticker
-- that errors stops.
function ArtKit.tickAs(c: Ctx, life: number, fn: (e: number) -> ()): FX.TickHandle
	local others = not c.mine
	local dead = false
	local handle: FX.TickHandle? = nil
	handle = FX.tick(life, function(e)
		if dead then
			return
		end
		local prev = FX.others
		FX.others = others
		local ok: boolean, err: any = pcall(fn :: any, e)
		FX.others = prev
		if not ok then
			dead = true
			report("a ticker", err)
			if handle then
				handle.stop()
			end
		end
	end)
	return handle :: FX.TickHandle
end

-- fn(e) about every `step` seconds for `life` (less often on low graphics).
function ArtKit.every(c: Ctx, life: number, step: number, fn: (e: number) -> ()): FX.TickHandle
	local nextAt = 0
	return ArtKit.tickAs(c, life, function(e)
		if e < nextAt then
			return
		end
		nextAt = e + step / math.max(FX.quality(), 0.35)
		fn(e)
	end)
end

-- When each hit lands, matching the server (hitAt + delay, then the pulses).
function ArtKit.pulses(spec: Spec): { number }
	local times = {}
	local start = spec.hitAt + (spec.delay or 0)
	if spec.kind == "line" then
		for i = 1, math.max(spec.hits, 1) do
			table.insert(times, start + spec.activeFor * i / math.max(spec.hits, 1))
		end
	else
		local spacing = if spec.hits > 1 then spec.activeFor / (spec.hits - 1) else 0
		for i = 1, math.max(spec.hits, 1) do
			table.insert(times, start + (i - 1) * spacing)
		end
	end
	return times
end

-- How long a ride, wall, shield or glide lasts.
function ArtKit.ride(spec: Spec): number
	if spec.seconds and spec.seconds > 0 then
		return spec.seconds
	end
	local raw = spec.raw
	if type(raw) == "table" then
		if type(raw.duration) == "number" then
			return raw.duration
		end
		if type(raw.glideSeconds) == "number" then
			return raw.glideSeconds
		end
	end
	return 4
end

-- ------------------------------------------------------------------ space

function ArtKit.root(c: Ctx): BasePart?
	return FX.rootOf(c.model)
end

function ArtKit.part(c: Ctx, name: string): BasePart?
	return FX.partOf(c.model, name)
end

-- While a fighter is in a Pact form its body is hidden and the creature fights: PactForms registers where a body part
-- "is" on the creature (the hands become the mouth, wings or talons), so every Art's move leaves the creature.
type FormAnchor = (model: Model, part: string) -> Vector3?
local formAnchor: FormAnchor? = nil

function ArtKit.setFormAnchor(fn: FormAnchor)
	formAnchor = fn
end

-- A body part's position (the root's when the part is missing; the creature's matching spot in a Pact form).
function ArtKit.hand(c: Ctx, name: string): Vector3
	local anchor = formAnchor
	local form = c.model:GetAttribute("EB_Form")
	if anchor and type(form) == "string" and form ~= "" then
		local at = anchor(c.model, name)
		if at then
			return at
		end
	end
	local p = FX.partOf(c.model, name)
	if p then
		return p.Position
	end
	local r = FX.rootOf(c.model)
	return if r then r.Position else c.point
end

function ArtKit.hands(c: Ctx): Vector3
	return (ArtKit.hand(c, "LeftHand") + ArtKit.hand(c, "RightHand")) / 2
end

function ArtKit.chest(c: Ctx): Vector3
	local p = FX.partOf(c.model, "UpperTorso")
	if p then
		return p.Position
	end
	local r = FX.rootOf(c.model)
	return if r then r.Position + Vector3.new(0, 1.2, 0) else c.point
end

function ArtKit.flat(v: Vector3): Vector3
	local f = Vector3.new(v.X, 0, v.Z)
	return if f.Magnitude > 1e-3 then f.Unit else Vector3.new(0, 0, -1)
end

-- The caster's flat forward, right and up (forward is the aim, or the root's look when there is no aim).
function ArtKit.basis(c: Ctx): (Vector3, Vector3, Vector3)
	local fwd = c.dir
	if fwd.Magnitude < 1e-3 then
		local r = FX.rootOf(c.model)
		fwd = if r then r.CFrame.LookVector else Vector3.new(0, 0, -1)
	end
	fwd = ArtKit.flat(fwd)
	local right = fwd:Cross(Vector3.yAxis).Unit
	return fwd, right, Vector3.yAxis
end

-- A CFrame at p whose local +Y points along d.
function ArtKit.along(p: Vector3, d: Vector3): CFrame
	if d.Magnitude < 1e-4 then
		return CFrame.new(p)
	end
	local u = d.Unit
	if math.abs(u:Dot(Vector3.yAxis)) > 0.999 then
		return if u.Y > 0 then CFrame.new(p) else CFrame.new(p) * CFrame.Angles(math.pi, 0, 0)
	end
	return CFrame.lookAt(p, p + u) * CFrame.Angles(-math.pi / 2, 0, 0)
end

-- A CFrame at p with +Y along `long` and +Z as close to `face` as it can be (a flat blade facing `face`).
function ArtKit.blade(p: Vector3, long: Vector3, face: Vector3): CFrame
	local y = long.Unit
	local z = face - y * y:Dot(face)
	z = if z.Magnitude > 1e-3 then z.Unit else y:Cross(Vector3.xAxis).Unit
	local x = y:Cross(z)
	return CFrame.fromMatrix(p, x, y, z)
end

-- A CFrame at p whose local +X points along d (Roblox cylinders run along X).
function ArtKit.alongX(p: Vector3, d: Vector3): CFrame
	if d.Magnitude < 1e-4 then
		return CFrame.new(p)
	end
	return CFrame.lookAt(p, p + d.Unit) * CFrame.Angles(0, math.pi / 2, 0)
end

-- Where an area move lands: the aimed point, or the caster for "self" areas.
function ArtKit.center(c: Ctx): Vector3
	if c.spec.around == "self" then
		local r = FX.rootOf(c.model)
		return if r then r.Position else c.point
	end
	return c.point
end

-- A random point in a disc of radius r round p.
function ArtKit.inDisc(p: Vector3, r: number): Vector3
	local a = math.random() * math.pi * 2
	local d = math.sqrt(math.random()) * r
	return p + Vector3.new(math.cos(a) * d, 0, math.sin(a) * d)
end

-- A point on a circle of radius r round p at angle a (radians), in the ground plane.
function ArtKit.onCircle(p: Vector3, r: number, a: number): Vector3
	return p + Vector3.new(math.cos(a) * r, 0, math.sin(a) * r)
end

function ArtKit.ground(c: Ctx, p: Vector3): FX.Ground
	return FX.ground(p, c.model)
end

-- `count` scaled by distance and the quality setting (at least `min`).
function ArtKit.n(c: Ctx, count: number, p: Vector3, min: number?): number
	return FX.count(count, FX.detail(p, c.mine), min)
end

function ArtKit.seen(c: Ctx, p: Vector3): boolean
	return FX.detail(p, c.mine) > 0
end

-- Is this kit piece loaded (the Art kit's ak_ pieces arrive a moment after the main kit)?
function ArtKit.has(piece: string): boolean
	local k = ReplicatedStorage:FindFirstChild("EB_VFXKit")
	return k ~= nil and k:FindFirstChild(piece) ~= nil
end

-- ------------------------------------------------------------------ the screen

-- Bloom: Neon only glows when the bloom is up. The place runs a low bloom (0.3 at threshold 1.7) so the islands stay
-- calm; a beat raises it for a moment so the Art's hearts blaze, then lets it back down. One boost at a time: the
-- strongest live one wins, and a stronger one takes over from wherever the current one is. On effect time.
local bloomBase = { intensity = 0.3, threshold = 1.7, size = 20 }
local bloomApplied = 0 -- the boost on screen now (0 = none)
local bloomSeq = 0 -- every boost's id; only ever grows, so a finished boost's ticker can never match a new one
local bloomOwner = 0 -- the id of the boost driving the bloom (0 = none)
local bloomPeak = 0
local bloomEnds = 0 -- effect time the current boost's hold ends
local bloomTick: FX.TickHandle? = nil

local function bloomFx(): BloomEffect?
	return Lighting:FindFirstChildOfClass("BloomEffect")
end

function ArtKit.bloom(peak: number, inT: number, hold: number, outT: number)
	if peak <= 0.02 or FX.quality() < 0.4 then
		return
	end
	if FX.settings.reducedFlashing then
		peak *= 0.5
	end
	local b = bloomFx()
	if not b then
		return
	end
	local now = FX.now()
	if bloomOwner ~= 0 and peak < bloomPeak and now < bloomEnds then
		return -- a stronger boost is holding
	end
	if bloomApplied <= 0.001 then
		bloomBase = { intensity = b.Intensity, threshold = b.Threshold, size = b.Size }
	end
	bloomSeq += 1
	local id = bloomSeq
	bloomOwner = id
	bloomPeak = peak
	bloomEnds = now + inT + hold
	local old = bloomTick
	if old then
		old.stop() -- the overtaken boost's ticker
	end
	local from = bloomApplied
	local total = inT + hold + outT
	local base = bloomBase
	local function apply(level: number)
		bloomApplied = level
		b.Intensity = base.intensity + level
		b.Threshold = base.threshold - (base.threshold - 0.9) * math.min(level, 1)
		b.Size = math.floor(base.size + 10 * math.min(level, 1.5))
	end
	bloomTick = FX.tick(total + 0.2, function(e)
		if bloomOwner ~= id then
			return -- a newer boost owns the bloom
		end
		local level: number
		if e < inT then
			level = from + (peak - from) * (e / math.max(inT, 1e-3))
		elseif e < inT + hold then
			level = peak
		else
			level = peak * math.max(0, 1 - (e - inT - hold) / math.max(outT, 1e-3))
		end
		if e >= total then
			level = 0
			bloomOwner = 0
			bloomPeak = 0
			bloomTick = nil
		end
		apply(level)
	end)
end

local TIERS: { [string]: { shake: number, fov: number, bloom: number, flash: number, reach: number } } =
	{
		light = { shake = 0.45, fov = 2.5, bloom = 0.2, flash = 0, reach = 40 },
		skill = { shake = 0.9, fov = 6, bloom = 0.45, flash = 0.1, reach = 70 },
		heavy = { shake = 1.45, fov = 10, bloom = 0.8, flash = 0.2, reach = 110 },
		ultimate = { shake = 2.2, fov = 15, bloom = 1.35, flash = 0.35, reach = 170 },
	}
TIERS.finisher = TIERS.heavy -- (a hit's combat tier)

-- How strongly this client feels a beat at `at`: fully for the caster; for anyone else less with the camera's
-- distance, ultimates fully and skills at under half (light beats only the caster feels).
local function feel(c: Ctx, at: Vector3, tier: string, reach: number): number
	if c.mine then
		return 1
	end
	if tier == "light" then
		return 0
	end
	local cam = workspace.CurrentCamera
	if not cam then
		return 0
	end
	local d = (cam.CFrame.Position - at).Magnitude
	local k = math.clamp(1 - (d - 25) / math.max(reach - 25, 1), 0, 1)
	return if tier == "ultimate" then k else k * 0.45
end

-- The fighters near `at` (and the caster), for impact-frame silhouettes.
local function fightersNear(c: Ctx, at: Vector3, r: number): { Model }
	local list: { Model } = { c.model }
	for _, p in Players:GetPlayers() do
		local ch = p.Character
		if ch and ch ~= c.model then
			local root = ch:FindFirstChild("HumanoidRootPart")
			if root and root:IsA("BasePart") and (root.Position - at).Magnitude < r then
				table.insert(list, ch)
			end
		end
	end
	local enemies = workspace:FindFirstChild("EB_Enemies")
	if enemies then
		for _, m in enemies:GetChildren() do
			if #list >= 12 then
				break
			end
			if m:IsA("Model") then
				local root = m.PrimaryPart or m:FindFirstChild("HumanoidRootPart")
				if root and root:IsA("BasePart") and (root.Position - at).Magnitude < r then
					table.insert(list, m)
				end
			end
		end
	end
	return list
end

-- Black-and-white impact frames with the fighters' silhouettes (ultimates), for anyone who feels the beat.
function ArtKit.impactFrames(c: Ctx, at: Vector3, frames: number?)
	FX.impactFrames(frames or 3, fightersNear(c, at, 40))
end

-- A screen beat at `at`: the camera shakes, the view kicks wide, the bloom flares, the screen tints toward `color`
-- (skills and up), and ultimates cut to impact frames. Scaled for viewers by distance (see feel).
-- `tier` is any Tier (a hit's combat tier string works too).
function ArtKit.punch(c: Ctx, at: Vector3, tier: Tier | string, color: Color3?)
	local t = TIERS[tier] or TIERS.skill
	local k = feel(c, at, tier, t.reach)
	if k <= 0.02 then
		return
	end
	FX.shake(t.shake * k)
	if t.fov > 0 and k > 0.25 then
		FX.fovKick(t.fov * k, 0.05, 0.45)
	end
	ArtKit.bloom(t.bloom * k, 0.04, 0.12, 0.6)
	local frames = tier == "ultimate"
		and k > 0.55
		and FX.settings.impactFrames
		and not FX.settings.reducedFlashing
	if frames then
		ArtKit.impactFrames(c, at) -- (no flash: it shares the impact frames' ColorCorrection and would wash them out)
	elseif t.flash > 0 and color then
		FX.flash(color, t.flash * k, 0.4)
	end
end

-- An ultimate's charge owns the screen: the world dims and tints toward `color` for the caster and anyone close,
-- and the caster's view narrows onto it (FX.fovPull) until the release.
function ArtKit.dim(c: Ctx, color: Color3, hold: number, strength: number?)
	local cam = workspace.CurrentCamera
	local r = FX.rootOf(c.model)
	if c.mine or (cam and r and (cam.CFrame.Position - r.Position).Magnitude < 90) then
		FX.dim(color, strength or 0.75, 0.5, math.max(0, hold), 1.1)
	end
	if c.mine then
		FX.fovPull(-8, 0.7, math.max(0, hold - 0.5), 0.35)
	end
end

export type ChargeOpts = {
	color: Color3, -- the Art's colour, filling the body
	seconds: number, -- how long from the cast's start the charge runs (usually spec.hitAt)
	strength: number?, -- 0..1: how hard the body glows at the end (1 for ultimates; default 0.6)
	dim: Color3?, -- dim the world toward this colour (ultimates)
	bloom: boolean?, -- ramp the bloom up toward the release (default true)
}

-- The body charges: it fills with the Art's colour and pulses faster and harder toward the release (a Highlight
-- on the caster), the bloom climbs, and an ultimate dims the world. Each Art draws its own gather on top.
function ArtKit.charge(c: Ctx, o: ChargeOpts)
	local r = FX.rootOf(c.model)
	if not r then
		return
	end
	local seconds = o.seconds - c.late
	if seconds <= 0.05 then
		return
	end
	local s = o.strength or 0.6
	if o.dim then
		ArtKit.dim(c, o.dim, seconds)
	end
	if o.bloom ~= false and c.mine then
		ArtKit.bloom(0.55 * s, seconds * 0.9, 0.05, 0.35)
	end
	if FX.detail(r.Position, c.mine) <= 0 then
		return
	end
	local opacity = if c.mine then 1 else FX.settings.otherOpacity
	local h = Instance.new("Highlight")
	h.FillColor = o.color
	h.OutlineColor = o.color:Lerp(WHITE, 0.35)
	h.FillTransparency = 1
	h.OutlineTransparency = 1
	h.DepthMode = Enum.HighlightDepthMode.Occluded
	h.Adornee = c.model
	h.Parent = FX.folder()
	local gone = false
	local function finish()
		if not gone then
			gone = true
			h:Destroy()
		end
	end
	local fadeOut = 0.3
	ArtKit.tickAs(c, seconds + fadeOut + 0.25, function(e)
		if gone then
			return
		end
		local k = math.clamp(e / seconds, 0, 1)
		local pulse = 0.5 + 0.5 * math.sin(e * (9 + 22 * k))
		local fade = if e > seconds then math.max(0, 1 - (e - seconds) / fadeOut) else 1
		local a = (0.12 + 0.48 * k * s + 0.16 * pulse * k) * fade * opacity
		h.FillTransparency = 1 - a
		h.OutlineTransparency = 1 - math.min(1, a * 1.5)
		if e >= seconds + fadeOut then
			finish()
		end
	end)
	FX.after(seconds + fadeOut + 0.4, finish)
end

-- A light that floods the ground for a moment (big flashes only: Roblox drops lights when many stack; at most 6).
function ArtKit.light(at: Vector3, color: Color3, range: number, brightness: number, life: number)
	FX.light(at, color, math.min(range, 60), brightness, life)
end

-- ------------------------------------------------------------------ 3D building blocks

-- A white-hot core that blows up to `size` and cools to `color` as it fades: the flash at the heart of an impact,
-- with a light that floods the ground.
function ArtKit.flare(c: Ctx, at: Vector3, size: number, color: Color3, life: number?)
	if not ArtKit.seen(c, at) then
		return
	end
	local l = life or 0.32
	FX.mesh("ball", {
		cf = CFrame.new(at),
		size = Vector3.one * size * 0.25,
		toSize = Vector3.one * size,
		color = WHITE,
		toColor = color,
		t = 0,
		toT = 1,
		fadeAt = 0.3,
		life = l,
		ease = "expo",
	})
	FX.mesh("ball", {
		cf = CFrame.new(at),
		size = Vector3.one * size * 0.5,
		toSize = Vector3.one * size * 1.7,
		color = color,
		t = 0.55,
		toT = 1,
		life = l * 1.4,
		ease = "out",
	})
	ArtKit.light(at, color, size * 2.5, 5, l * 2)
end

export type RingOpts = {
	at: Vector3,
	up: Vector3?, -- the ring's axis (default up: a ring lying flat)
	r0: number, -- start radius (studs)
	r1: number, -- end radius
	life: number,
	color: Color3,
	toColor: Color3?,
	height: number?, -- the band's thickness along its axis at birth (default r1 * 0.05, at least 0.4)
	t0: number?, -- start transparency (default 0.05)
	material: Enum.Material?, -- default Neon; Glass bends the world behind it
	fat: boolean?, -- the fat torus (a heavier band)
	spin: number?,
	delay: number?,
	ease: FX.Ease?,
}

-- A 3D ring racing out (a shockwave band, a halo, a ripple standing up): the Art kit's torus, thinning as it grows.
function ArtKit.ring(c: Ctx, o: RingOpts)
	if not ArtKit.seen(c, o.at) then
		return
	end
	local piece = if o.fat then "ak_torus_fat" else "ak_torus"
	if not ArtKit.has(piece) then
		piece = "ring"
	end
	local up = o.up or Vector3.yAxis
	local h = o.height or math.max(0.4, o.r1 * 0.05)
	FX.mesh(piece, {
		cf = ArtKit.along(o.at, up),
		size = Vector3.new(o.r0 * 2, h, o.r0 * 2),
		toSize = Vector3.new(o.r1 * 2, h * 0.35, o.r1 * 2),
		color = o.color,
		toColor = o.toColor,
		material = o.material,
		t = o.t0 or 0.05,
		toT = 1,
		fadeAt = 0.35,
		life = o.life,
		ease = o.ease or "expo",
		spin = o.spin,
		delay = o.delay,
	})
end

export type DomeOpts = {
	at: Vector3,
	r0: number,
	r1: number,
	life: number,
	color: Color3,
	toColor: Color3?,
	material: Enum.Material?, -- Glass (default) bends the world behind it like a pressure front; Neon glows
	t0: number?,
	delay: number?,
	squash: number?, -- height as a share of the radius (default 1: a hemisphere)
}

-- A dome blowing out over the ground (a pressure front, a blast shell, a shield).
function ArtKit.dome(c: Ctx, o: DomeOpts)
	if not ArtKit.seen(c, o.at) then
		return
	end
	local piece = if ArtKit.has("ak_dome") then "ak_dome" else "dome"
	local sq = o.squash or 1
	FX.mesh(piece, {
		cf = CFrame.new(o.at),
		size = Vector3.new(o.r0 * 2, o.r0 * sq, o.r0 * 2),
		toSize = Vector3.new(o.r1 * 2, o.r1 * sq, o.r1 * 2),
		color = o.color,
		toColor = o.toColor,
		material = o.material or Enum.Material.Glass,
		t = o.t0 or 0.35,
		toT = 1,
		fadeAt = 0.25,
		life = o.life,
		ease = "expo",
		delay = o.delay,
	})
end

-- Soft dust (or sand, smoke, steam: any soft sheet template) rolling out along the ground from `g` to radius r1 over
-- `life`: a ring of sheets that starts tight and races out, the way a blast throws the ground up round it.
function ArtKit.groundWave(
	c: Ctx,
	g: FX.Ground,
	r1: number,
	color: Color3,
	life: number,
	tpl: any?,
	scale: number?
)
	if not ArtKit.seen(c, g.pos) then
		return
	end
	local template = tpl or T.dustSoft
	local steps = 4
	for k = 1, steps do
		local rr = r1 * (0.25 + 0.75 * k / steps)
		FX.after(life * (k - 1) / steps, function()
			local pts = math.max(4, ArtKit.n(c, math.floor(6 + rr * 0.6), g.pos, 4))
			for i = 1, pts do
				local a = (i / pts + math.random() * 0.15) * math.pi * 2
				local p = ArtKit.onCircle(g.pos, rr, a) + Vector3.new(0, 0.8, 0)
				FX.emit(CFrame.new(p), template, {
					count = 1,
					color = color,
					scale = (scale or 1) * (1.6 + rr * 0.05),
				})
			end
		end)
	end
end

export type BoltOpts = {
	width: number, -- the white core's thickness (the coloured sheath is 2.6x, the soft glow 6x)
	color: Color3,
	core: Color3?, -- default white
	life: number?, -- default 0.24
	jag: number?, -- sideways jitter as a share of the length (default 0.11)
	branches: number?, -- forks off the main path (default 0)
	flicker: number?, -- redraws over the life, each with a new path (default 1)
	delay: number?,
	glow: boolean?, -- the wide soft glow layer (default true)
}

-- A jagged path from a to b (midpoint displacement: big kinks first, smaller ones between).
local function zigzag(a: Vector3, b: Vector3, jag: number, cut: number): { Vector3 }
	local len = (b - a).Magnitude
	local pts = { a, b }
	local amp = len * jag
	-- at most 16 segments a path (a long bolt reads as well with longer kinks), fewer far away or on low graphics
	local depth = math.max(2, (if len > 30 then 4 elseif len > 10 then 3 else 2) - cut)
	local dir = if len > 1e-3 then (b - a) / len else Vector3.yAxis
	local side = dir:Cross(Vector3.yAxis)
	if side.Magnitude < 1e-3 then
		side = dir:Cross(Vector3.xAxis)
	end
	side = side.Unit
	local lift = dir:Cross(side).Unit
	for _ = 1, depth do
		local nxt = { pts[1] }
		for i = 1, #pts - 1 do
			local m = (pts[i] + pts[i + 1]) / 2
			local off = side * (math.random() * 2 - 1) * amp
				+ lift * (math.random() * 2 - 1) * amp * 0.7
			table.insert(nxt, m + off)
			table.insert(nxt, pts[i + 1])
		end
		pts = nxt
		amp *= 0.52
	end
	return pts
end

local function randomDir(): Vector3
	local v = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5)
	return if v.Magnitude > 1e-3 then v.Unit else Vector3.yAxis
end

local function boltSeg(
	p: Vector3,
	q: Vector3,
	w: number,
	color: Color3,
	t: number,
	life: number,
	delay: number
)
	local d = q - p
	local len = d.Magnitude
	if len < 1e-3 then
		return
	end
	FX.mesh("cylinder", {
		cf = ArtKit.alongX((p + q) / 2, d),
		size = Vector3.new(len + w * 0.5, w, w),
		color = color,
		t = t,
		toT = 1,
		fadeAt = 0.45,
		life = life,
		delay = delay,
	})
end

local function drawBolt(
	a: Vector3,
	b: Vector3,
	o: BoltOpts,
	life: number,
	delay: number,
	branches: number,
	cut: number,
	glow: boolean
)
	local pts = zigzag(a, b, o.jag or 0.11, cut)
	local core = o.core or WHITE
	for i = 1, #pts - 1 do
		boltSeg(pts[i], pts[i + 1], o.width, core, 0, life, delay)
		boltSeg(pts[i], pts[i + 1], o.width * 2.6, o.color, 0.4, life, delay)
		if glow then
			boltSeg(pts[i], pts[i + 1], o.width * 6, o.color, 0.82, life * 0.8, delay)
		end
	end
	local span = b - a
	local len = span.Magnitude
	if len < 0.05 then
		return
	end
	for _ = 1, branches do
		local i = math.random(2, math.max(2, #pts - 2))
		local from = pts[i]
		local dir = span / len + randomDir() * 0.9
		if dir.Magnitude > 1e-3 then
			local to = from + dir.Unit * len * (0.2 + 0.25 * math.random())
			drawBolt(
				from,
				to,
				{ width = o.width * 0.55, color = o.color, core = o.core, jag = o.jag },
				life * 0.8,
				delay,
				0,
				cut + 1,
				false
			)
		end
	end
end

-- Lightning from a to b: a white-hot core in a coloured sheath and a soft glow, jagged, forking, flickering (each
-- flicker a new path). Thick enough to read from the camera behind: a skill's bolt wants a core of 0.35 or more.
-- Segments, the glow layer, branches and flickers scale down with distance and the quality setting (a long bolt
-- at full detail is at most 16 segments x 3 layers a flicker, plus its branches).
function ArtKit.bolt(c: Ctx, a: Vector3, b: Vector3, o: BoltOpts)
	if (b - a).Magnitude < 0.05 then
		return
	end
	local d = math.max(FX.detail(a, c.mine), FX.detail(b, c.mine))
	if d <= 0 then
		return
	end
	local q = FX.quality()
	local cut = (if d < 1 then 1 else 0) + (if q < 0.6 then 1 else 0)
	local glow = o.glow ~= false and q >= 0.55 and d >= 0.5
	local branches = math.floor((o.branches or 0) * math.min(1, q * d * 1.25) + 0.5)
	local flick =
		math.max(1, math.floor((o.flicker or 1) * (if q < 0.5 or d < 0.5 then 0.5 else 1) + 0.5))
	local life = o.life or 0.24
	local each = life / flick
	for k = 0, flick - 1 do
		drawBolt(
			a,
			b,
			o,
			each * 1.25,
			(o.delay or 0) + each * k,
			if k == 0 then branches else math.floor(branches / 2),
			cut,
			glow
		)
	end
end

export type CraterOpts = {
	glow: Color3?, -- glowing cracks in this colour (lava, lightning, a meteor's heat), cooling over the life
	scorch: Color3?, -- the burnt or blasted ground (default near-black)
	rocks: number?, -- rocks pushed up round the rim (default 10)
	life: number?, -- how long it stays (default 4)
}

-- Where something huge hit: the ground blasted dark, cracks (glowing if `glow`), rocks pushed up round the rim.
function ArtKit.crater(c: Ctx, g: FX.Ground, r: number, o: CraterOpts)
	if not ArtKit.seen(c, g.pos) then
		return
	end
	local life = o.life or 4
	FX.mesh("decal", {
		tex = "scorch",
		cf = FX.onGround(g, math.random() * 6),
		size = Vector3.new(r * 2.5, 0.05, r * 2.5),
		color = o.scorch or Color3.fromRGB(26, 20, 18),
		t = 0.1,
		toT = 1,
		fadeAt = 0.7,
		life = life,
	})
	if o.glow then
		if ArtKit.has("ak_crack") then
			FX.mesh("ak_crack", {
				cf = FX.onGround(g, math.random() * 6) + g.normal * 0.06,
				size = Vector3.new(r * 2.3, 0.12, r * 2.3),
				color = WHITE,
				toColor = o.glow,
				t = 0,
				toT = 1,
				fadeAt = 0.55,
				life = life * 0.8,
				sizeEase = "expo",
			})
		else
			FX.mesh("decal", {
				tex = "crack",
				cf = FX.onGround(g, math.random() * 6),
				size = Vector3.new(r * 2.2, 0.05, r * 2.2),
				color = o.glow,
				glow = 2,
				t = 0,
				toT = 1,
				fadeAt = 0.55,
				life = life * 0.8,
			})
		end
	end
	local rocks = o.rocks or 10
	if rocks > 0 then
		FX.craterRocks(g, r, ArtKit.n(c, rocks, g.pos, 3), math.max(0.8, r * 0.16), life * 0.55)
	end
end

-- Soft sheets (smoke, dust, sand haze, steam, cloud) at `at`.
function ArtKit.sheet(c: Ctx, at: Vector3, tpl: any, count: number, color: Color3, scale: number)
	if not ArtKit.seen(c, at) then
		return
	end
	FX.emit(
		CFrame.new(at),
		tpl,
		{ count = ArtKit.n(c, count, at, 1), color = color, scale = scale }
	)
end

-- ------------------------------------------------------------------ hiding a character

-- While a fighter IS something else (a bolt of lightning, a cloud of smoke, water, a Pact form) its body is hidden on
-- this client: every part and decal by LocalTransparencyModifier, re-applied each frame after the camera (the
-- camera's own transparency code writes the local character's parts every frame), and its labels, particles,
-- trails, beams, lights and highlights switched off. Each thing's own value is saved and put back as it was; things
-- added mid-hide hide as they arrive. On effect time. Every client runs the same cast, so everyone sees it.
type Hidden = {
	untilT: number,
	saved: { [Instance]: any }, -- each instance's value before the hide (LocalTransparencyModifier or Enabled)
	conns: { RBXScriptConnection },
}
local hidden: { [Model]: Hidden } = {}
local hideBound = false

local function isFace(d: Instance): boolean
	return d:IsA("BasePart") or d:IsA("Decal")
end

local function switchable(d: Instance): boolean
	return d:IsA("BillboardGui")
		or d:IsA("SurfaceGui")
		or d:IsA("ParticleEmitter")
		or d:IsA("Trail")
		or d:IsA("Beam")
		or d:IsA("Light")
		or d:IsA("Highlight")
end

local function hideOne(h: Hidden, d: Instance)
	if h.saved[d] ~= nil then
		return
	end
	local x: any = d
	if isFace(d) then
		h.saved[d] = x.LocalTransparencyModifier
		x.LocalTransparencyModifier = 1
	elseif switchable(d) then
		h.saved[d] = x.Enabled
		x.Enabled = false
	end
end

local function restoreOne(d: Instance, was: any)
	local x: any = d
	if isFace(d) then
		x.LocalTransparencyModifier = was
	elseif x.Enabled == false then
		x.Enabled = was -- (left alone if something else switched it back on meanwhile)
	end
end

local function finish(model: Model, h: Hidden)
	for _, conn in h.conns do
		conn:Disconnect()
	end
	for d, was in h.saved do
		restoreOne(d, was)
	end
	table.clear(h.saved)
	hidden[model] = nil
end

local function hideStep()
	local now = FX.now()
	for model, h in hidden do
		if model.Parent == nil or now >= h.untilT then
			finish(model, h)
		else
			for d in h.saved do
				if isFace(d) then
					local x: any = d
					x.LocalTransparencyModifier = 1
				end
			end
		end
	end
	if next(hidden) == nil and hideBound then
		hideBound = false
		RunService:UnbindFromRenderStep("EB_ArtHide")
	end
end

-- Hide `model` on this client for `seconds` of effect time (a second hide only extends it).
function ArtKit.hide(model: Model, seconds: number)
	local untilT = FX.now() + math.max(0, seconds)
	local h = hidden[model]
	if h then
		h.untilT = math.max(h.untilT, untilT)
		return
	end
	local fresh: Hidden = { untilT = untilT, saved = {}, conns = {} }
	hidden[model] = fresh
	for _, d in model:GetDescendants() do
		hideOne(fresh, d)
	end
	table.insert(
		fresh.conns,
		model.DescendantAdded:Connect(function(d)
			hideOne(fresh, d)
		end)
	)
	table.insert(
		fresh.conns,
		model.DescendantRemoving:Connect(function(d)
			local was = fresh.saved[d]
			if was ~= nil then
				fresh.saved[d] = nil
				restoreOne(d, was)
			end
		end)
	)
	if not hideBound then
		hideBound = true
		RunService:BindToRenderStep("EB_ArtHide", Enum.RenderPriority.Camera.Value + 2, hideStep)
	end
end

-- Show `model` again now (ends every hide on it).
function ArtKit.reveal(model: Model)
	local h = hidden[model]
	if h then
		finish(model, h)
	end
end

function ArtKit.isHidden(model: Model): boolean
	return hidden[model] ~= nil
end

return ArtKit
