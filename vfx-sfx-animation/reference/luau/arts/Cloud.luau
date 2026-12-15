--!strict
-- Cloud: the sky's weight (the Arts overhaul, 2026-11-10). The brief is docs/ARTS_OVERHAUL.md; this Art's design,
-- the beats for the sound lead and the captures are in docs/arts/cloud.md. The owner rejected the old look (PowerFX2a's
-- cloudPower: rows of white balls, a grey cloud above the frame, every move a 0.3 s blink).
--
-- Cloud brings the weight of the sky down on a target. Every move runs four beats:
--   gather   vapour streams in (to the hands, up off the palm, inward high over the aim), the cloud's shadow falls on
--            the ground, cumulus billows up lump by lump from its belly to its sunlit crown
--   weigh    the cloud swells and its belly darkens to storm blue, warm light flickers inside it, the ground goes dim
--   drop     the release lands on the hit: a cloud cannonball in a vapour bell, a straight downpour, a rampart heaving
--            up, a cumulus slammed down like a hammer; Glass pressure domes and rings of rolling cloud race out
--   settle   the sky stays: wet, puddled ground, a cloud bank lying on the ground and thinning, drizzle, low mist
-- Its pieces: 3D cumulus (the Art kit's ak_cloud in SmoothPlastic: white on top, storm blue underneath, a thin gold
-- sunlit edge in Neon tucked behind each lump as the camera sees it), soft white cloud sheets (Roblox's soft smoke
-- pushed bright) layered round them, real rain (WaterFX drops, crowns, wet ground) and puddles mirroring the sky,
-- vapour (white bells round anything fast, thin white rings turned to the camera), faint Glass pressure domes and
-- ring decals racing out over the ground. It looks nothing like Tempest's storm at sea:
-- bright, fluffy, sunlit and massive, its rain one straight downpour. Everything is on effect time, drawn as the
-- caster's, scaled by distance and quality; every entry point is pcalled and tickers can't take FX down.

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ArtKit = require(script.Parent.Parent.ArtKit)
local ArtsRegistry = require(script.Parent.Parent.ArtsRegistry)
local FX = require(script.Parent.Parent.FX)
local WaterFX = require(script.Parent.Parent.WaterFX)

type Ctx = ArtKit.Ctx
type Spec = ArtKit.Spec
type Ground = FX.Ground
type Palette = ArtKit.Palette

-- ------------------------------------------------------------------ the palette (docs/arts/cloud.md 1)

local WHITE = Color3.new(1, 1, 1)
local CUMULUS = Color3.fromHex("#F7F9FC") -- the cloud's body
local SUNLIT = Color3.fromHex("#FFF9EE") -- the tops in the sun
local SKY_GREY = Color3.fromHex("#D5DDE8") -- shaded sides
local BELLY = Color3.fromHex("#AEBACB") -- the underside in its own shadow (lit by nothing: it renders darker)
local STORM = Color3.fromHex("#8E9CB1") -- a storm cloud's belly
local STORM_DEEP = Color3.fromHex("#6C7B92") -- the darkest belly (the rain cloud, the cumulus before it drops)
local GOLD = Color3.fromHex("#FFCF73") -- the sunlit gold edge
local GLOW = Color3.fromHex("#FFF0C8") -- warm light inside a cloud, flash cores cooling
local VAPOR = Color3.fromHex("#EEF5FC") -- vapour bells and rings
local SKY = Color3.fromHex("#A9CBEB") -- sky blue: ring tails, the body charge
local RAIN = Color3.fromHex("#CFE4F5") -- rain drops
local PUDDLE = Color3.fromHex("#A9CBEA") -- puddles (reflecting the sky)
local SHADE = Color3.fromHex("#1E2735") -- the cloud's shadow on the ground
local DIM = Color3.fromHex("#B4C4D8") -- the world's tint under the cumulus
local STORM_DARK = Color3.fromHex("#55647B") -- the rain cloud's belly while it rains

local PAL: Palette = { core = WHITE, mid = CUMULUS, edge = BELLY }

local NEON = Enum.Material.Neon
local GLASS = Enum.Material.Glass
local PLASTIC = Enum.Material.SmoothPlastic
local UP = Vector3.yAxis
local TAU = math.pi * 2

-- ------------------------------------------------------------------ small helpers

-- One warning per distinct error (an effect bug never spams the console or breaks casting).
local warned: { [string]: boolean } = {}
local function report(where: string, err: any)
	local key = where .. tostring(err)
	if not warned[key] then
		warned[key] = true
		warn(`[Cloud] {where}: {err}`)
	end
end

-- an Art kit piece when it's loaded, else a main-kit stand-in (never the Neon ball placeholder)
local function kit(name: string, fallback: string): string
	return if ArtKit.has(name) then name else fallback
end

local function n(c: Ctx, count: number, at: Vector3, min: number?): number
	return ArtKit.n(c, count, at, min)
end

local function seen(c: Ctx, at: Vector3): boolean
	return ArtKit.seen(c, at)
end

local function rnd(a: number, b: number): number
	return a + (b - a) * math.random()
end

local function randomFlat(): Vector3
	local a = math.random() * TAU
	return Vector3.new(math.cos(a), 0, math.sin(a))
end

local function randomUnit(): Vector3
	local v = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5)
	return if v.Magnitude > 1e-3 then v.Unit else UP
end

local function unit(v: Vector3, fallback: Vector3): Vector3
	return if v.Magnitude > 1e-4 then v.Unit else fallback
end

-- a point at angle a (radians) on the circle of radius r round p, in the ground plane
local function around(p: Vector3, r: number, a: number): Vector3
	return p + Vector3.new(math.cos(a) * r, 0, math.sin(a) * r)
end

-- a frame at p facing fwd (flat): +X right, +Y up, -Z forward
local function frameAt(p: Vector3, fwd: Vector3): CFrame
	local f = ArtKit.flat(fwd)
	local right = f:Cross(UP).Unit
	return CFrame.fromMatrix(p, right, UP, -f)
end

-- an overshooting ease (a billow swelling past its size and settling)
local function backOut(a: number): number
	local c1 = 1.5
	return 1 + (c1 + 1) * (a - 1) ^ 3 + c1 * (a - 1) ^ 2
end

local function smooth(a: number): number
	local k = math.clamp(a, 0, 1)
	return k * k * (3 - 2 * k)
end

-- A per-frame ticker drawn as the caster's that can never take FX down: an error stops it (warned once).
local function tick(c: Ctx, life: number, fn: (e: number) -> ()): FX.TickHandle
	local box: { h: FX.TickHandle?, dead: boolean } = { h = nil, dead = false }
	local h = ArtKit.tickAs(c, life, function(e)
		if box.dead then
			return
		end
		local ok, err = pcall(fn :: any, e)
		if not ok then
			box.dead = true
			report("ticker", err)
			local hh = box.h
			if hh then
				hh.stop()
			end
		end
	end)
	box.h = h
	return h
end

-- fn(e) about every `step` seconds for `life` (less often on low graphics)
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

-- Like ArtKit.cue, for long-lived pieces (a cloud, a wall, a ride): a cast that arrives late (someone else's) still
-- gets what's left of them. fn gets how much of the piece's life is already over.
local function hold(c: Ctx, t: number, life: number, fn: (skip: number) -> ())
	local due = t - c.late
	if due + life <= 0.1 then
		return
	end
	local others = not c.mine
	FX.after(math.max(0, due), function()
		local prev = FX.others
		FX.others = others
		local ok, err = pcall(fn :: any, math.max(0, -due))
		FX.others = prev
		if not ok then
			report("hold", err)
		end
	end)
end

-- a cue that can't break the cast (ArtKit.cue already pcalls; this names the move in the warning)
local function at(c: Ctx, t: number, fn: () -> ())
	ArtKit.cue(c, t, fn)
end

-- a stand-in cast context for drawing outside a cast (flights, hits, server effects)
local function fakeCtx(model: Model?, mine: boolean, p: Vector3, dir: Vector3): Ctx
	return {
		model = model or (workspace :: any),
		spec = {} :: any,
		dir = dir,
		point = p,
		late = 0,
		mine = mine,
		pal = PAL,
	}
end

-- the sun's side of a cloud: its gold edge sits a little up and toward the sun (straight up at night)
local function rimDir(): Vector3
	local ok, sun = pcall(function()
		return Lighting:GetSunDirection()
	end)
	if not ok or typeof(sun) ~= "Vector3" or sun.Y < 0.05 then
		return UP
	end
	local flatSun = Vector3.new(sun.X, 0, sun.Z)
	return unit(UP * 0.82 + unit(flatSun, Vector3.zero) * 0.18, UP)
end

-- ------------------------------------------------------------------ the soft sheets (sizes are 1 at the peak:
-- callers pass the sheet's size in studs as the emit scale)

-- Roblox's own soft smoke texture, tinted white and pushed bright. (The painted dust billow, hard-edged anime value
-- bands, read as grey cardboard shapes round the clouds in round 1, even pushed bright; Roblox's explosion puff
-- renders as dark smoke when tinted white: round 2.)
local SOFT = FX.TEX.smoke

-- Soft cloud layered round the 3D lumps: slow, long-lived, the soft edge of a hard silhouette.
local SHEET: FX.Template = {
	texture = SOFT,
	life = NumberRange.new(2.2, 3.0),
	speed = NumberRange.new(0.3, 1.0),
	size = FX.curve({ 0, 0.55 }, { 0.3, 0.95 }, { 1, 1.15 }),
	transparency = FX.curve({ 0, 0.8 }, { 0.2, 0.38 }, { 0.75, 0.5 }, { 1, 1 }),
	rotation = NumberRange.new(0, 360),
	rotSpeed = NumberRange.new(-8, 8),
	drag = 1.5,
	accel = Vector3.new(0, 0.35, 0),
	light = 0.1,
	brightness = 1.4,
	zOffset = 0,
}
-- the same in shadow (a belly's soft underside)
local SHEET_DIM: FX.Template = table.clone(SHEET)
SHEET_DIM.brightness = 1
SHEET_DIM.light = 0
SHEET_DIM.zOffset = -0.5
-- the trail a fast thing leaves (shorter-lived: a puff's path clears in a second and a half)
local TRAIL: FX.Template = table.clone(SHEET)
TRAIL.life = NumberRange.new(1.1, 1.5)
TRAIL.transparency = FX.curve({ 0, 0.7 }, { 0.15, 0.35 }, { 0.7, 0.55 }, { 1, 1 })

-- A burst: billows thrown along the emit's up (speed x the emit's), dragged to a stop, hanging a moment.
local PUFF: FX.Template = {
	texture = SOFT,
	life = NumberRange.new(1.0, 1.5),
	speed = NumberRange.new(0.8, 1.15),
	size = FX.curve({ 0, 0.35 }, { 0.2, 0.85 }, { 1, 1.2 }),
	transparency = FX.curve({ 0, 0.45 }, { 0.12, 0.18 }, { 0.6, 0.4 }, { 1, 1 }),
	spread = Vector2.new(25, 25),
	rotation = NumberRange.new(0, 360),
	rotSpeed = NumberRange.new(-35, 35),
	drag = 3.4,
	accel = Vector3.new(0, 1.2, 0),
	light = 0.1,
	brightness = 1.45,
	zOffset = 0.5,
}
local PUFF_ALL: FX.Template = table.clone(PUFF)
PUFF_ALL.spread = Vector2.new(180, 180)

-- A rolling front: billows thrown out low along the ground, rolling over as they go, hanging where they stop.
local ROLL: FX.Template = {
	texture = SOFT,
	life = NumberRange.new(1.6, 2.3),
	speed = NumberRange.new(0.9, 1.1),
	size = FX.curve({ 0, 0.45 }, { 0.2, 0.9 }, { 1, 1.3 }),
	transparency = FX.curve({ 0, 0.45 }, { 0.1, 0.18 }, { 0.65, 0.38 }, { 1, 1 }),
	spread = Vector2.new(7, 4),
	rotation = NumberRange.new(0, 360),
	rotSpeed = NumberRange.new(-70, 70),
	drag = 2.4,
	accel = Vector3.new(0, 0.8, 0),
	light = 0.1,
	brightness = 1.4,
	zOffset = 0,
}

-- Low mist over the ground (rain, a landing): thin and wide, it rolls out and clears.
local MIST: FX.Template = {
	texture = SOFT,
	life = NumberRange.new(1.6, 2.4),
	speed = NumberRange.new(2, 5),
	size = FX.curve({ 0, 0.5 }, { 1, 1.2 }),
	transparency = FX.curve({ 0, 0.92 }, { 0.25, 0.66 }, { 0.6, 0.74 }, { 1, 1 }),
	spread = Vector2.new(80, 15),
	rotation = NumberRange.new(0, 360),
	rotSpeed = NumberRange.new(-10, 10),
	drag = 2.5,
	accel = Vector3.new(0, 0.3, 0),
	light = 0.05,
	brightness = 1.35,
	zOffset = -1,
}

-- Vapour streaming somewhere (drawn in to the hands, rising off a palm): thin quick wisps thrown exactly along the
-- emit's up at the emit's speed.
local STREAM: FX.Template = {
	texture = SOFT,
	life = NumberRange.new(0.45, 0.65),
	speed = NumberRange.new(0.95, 1.05),
	size = FX.curve({ 0, 0.35 }, { 0.4, 1 }, { 1, 0.55 }),
	transparency = FX.curve({ 0, 0.88 }, { 0.3, 0.55 }, { 0.8, 0.62 }, { 1, 1 }),
	spread = Vector2.new(4, 4),
	rotation = NumberRange.new(0, 360),
	rotSpeed = NumberRange.new(-40, 40),
	drag = 0.4,
	light = 0.15,
	brightness = 1.45,
	zOffset = 0.3,
}

-- A rain shaft's haze under a raining cloud: grey streaks of falling rain (the soft smoke stretched tall).
local SHAFT: FX.Template = {
	texture = SOFT,
	life = NumberRange.new(0.45, 0.6),
	speed = NumberRange.new(0.95, 1.05),
	size = FX.curve({ 0, 0.8 }, { 1, 1 }),
	transparency = FX.curve({ 0, 0.86 }, { 0.3, 0.6 }, { 0.8, 0.68 }, { 1, 1 }),
	squash = FX.curve({ 0, 2.2 }, { 1, 2.6 }),
	spread = Vector2.new(2, 2),
	rotation = NumberRange.new(-4, 4),
	rotSpeed = NumberRange.new(0, 0),
	drag = 0,
	light = 0,
	brightness = 1,
	zOffset = -0.5,
}

-- The ground's own dust blasted out by the crash's downdraft (the painted dust billow, which reads right as earth
-- and sand: dense, warm, rolling up as it races out and drags to a stop).
local DUST_BLAST: FX.Template = {
	texture = FX.tex("dust"),
	flip = { grid = 4, mode = Enum.ParticleFlipbookMode.OneShot },
	life = NumberRange.new(1.3, 1.9),
	speed = NumberRange.new(0.85, 1.15),
	size = FX.curve({ 0, 0.35 }, { 0.15, 0.8 }, { 1, 1.3 }),
	transparency = FX.curve({ 0, 0.3 }, { 0.08, 0.06 }, { 0.6, 0.28 }, { 1, 1 }),
	spread = Vector2.new(9, 5),
	rotation = NumberRange.new(-25, 25),
	rotSpeed = NumberRange.new(-60, 60),
	drag = 2.2,
	accel = Vector3.new(0, 3.5, 0),
	light = 0,
	brightness = 1.1,
	zOffset = 0.3,
}
-- the low front hugging the ground ahead of it
local DUST_LOW: FX.Template = table.clone(DUST_BLAST)
DUST_LOW.life = NumberRange.new(0.9, 1.3)
DUST_LOW.accel = Vector3.new(0, 1, 0)
DUST_LOW.drag = 2.6

-- ------------------------------------------------------------------ the cumulus (the Art's body: 3D lumps)

-- Each cloud is a set of ak_cloud lumps placed every frame by the cloud's own ticker: they billow in from the belly up
-- (swelling past their size and settling), boil, darken toward storm blue, light up from inside, follow the cloud's
-- frame (a falling cumulus, a ball in flight, a nimbus under a rider), squash and spread, and drift apart and thin
-- when it dissolves. Parts are pooled here (a crash takes 60 at once).

local lumpPool: { BasePart } = {}

local function takeLump(): BasePart?
	local p = table.remove(lumpPool)
	if p then
		return p
	end
	local k = ReplicatedStorage:FindFirstChild("EB_VFXKit")
	local src = k and k:FindFirstChild("ak_cloud")
	if not (src and src:IsA("BasePart")) then
		return nil
	end
	local q = src:Clone()
	q.Anchored = true
	q.CanCollide = false
	q.CanQuery = false
	q.CanTouch = false
	q.CastShadow = false
	q.Massless = true
	q.Material = PLASTIC
	q.Reflectance = 0
	q.Transparency = 1
	return q
end

local function giveLump(p: BasePart)
	p.Parent = nil
	p.Material = PLASTIC
	if #lumpPool < 160 then
		table.insert(lumpPool, p)
	else
		p:Destroy()
	end
end

type Lump = {
	off: Vector3, -- offset from the cloud's centre in the cloud's frame (+X right, +Y up, -Z forward)
	size: Vector3, -- formed size
	color: Color3, -- formed shade
	dark: Color3, -- the shade it darkens to
	t: number, -- formed transparency
	born: number, -- seconds into the cloud when it starts to billow in
	grow: number, -- seconds to billow in
	rise: number, -- studs it rises while billowing in (from below its spot)
	rim: boolean, -- a thin sunlit gold edge along its top
	roll: number, -- radians a second it turns about the cloud's right axis (churning)
	lag: number, -- seconds it trails the cloud's frame (a falling cloud's crown lags behind)
	minor: boolean, -- left out on low graphics or far away
	yaw: number,
	phase: number,
	part: BasePart?,
	rimPart: BasePart?,
	flash: number, -- when it last flashed (-1: not flashing)
	pos: Vector3,
	g: number, -- how far it has billowed in (0..1)
}

local function lump(off: Vector3, size: Vector3, color: Color3, born: number, grow: number): Lump
	return {
		off = off,
		size = size,
		color = color,
		dark = color,
		t = 0,
		born = born,
		grow = grow,
		rise = 0,
		rim = false,
		roll = 0,
		lag = 0,
		minor = false,
		yaw = math.random() * TAU,
		phase = math.random() * TAU,
		part = nil,
		rimPart = nil,
		flash = -1,
		pos = off,
		g = 0,
	}
end

type CloudOpts = {
	frame: (e: number) -> CFrame?, -- the cloud's centre and facing at e (nil: gone)
	lumps: { Lump },
	life: number,
	fade: number, -- seconds of dissolving at the end of its life
	skip: number?, -- seconds already over (a late cast)
	drift: number?, -- how far lumps spread while dissolving (x their offset; default 0.5)
	lift: number?, -- studs they rise while dissolving (default 2.5)
	boil: number?, -- size wobble (default 0.05)
	darken: ((e: number) -> number)?, -- 0..1 toward each lump's dark shade
	squash: ((e: number) -> Vector3)?, -- per-axis scale of offsets and sizes
	spread: ((e: number) -> number)?, -- extra spread of offsets in the ground plane (a cloud pancaking)
	spreadZ: number?, -- the share of that spread along the cloud's forward axis (default 1)
	swell: ((e: number) -> number)?, -- overall scale
	sheets: number?, -- seconds between soft sheets layered round it
	sheetScale: number?,
	sheetTpl: FX.Template?, -- the soft sheet layered round it (default SHEET, SHEET_DIM under the belly)
	flicker: ((e: number) -> number)?, -- warm flashes inside a second
	rimT: number?, -- the gold edge's transparency (default 0.35)
}

type Cloud = {
	flash: (count: number) -> (),
	spot: () -> Vector3, -- a random lump's centre
	under: () -> Vector3, -- a point on its belly
	stop: (fade: number) -> (), -- dissolve now over `fade`
	kill: () -> (), -- gone now
	alive: () -> boolean,
}

local function cloud(c: Ctx, o: CloudOpts): Cloud
	local skip = o.skip or 0
	local fadeOther = if c.mine then 0 else 1 - FX.settings.otherOpacity
	local cf0 = o.frame(skip)
	local q = FX.quality()
	local det = if cf0 then FX.detail(cf0.Position, c.mine) else 0
	local live: { Lump } = {}
	if det > 0 and ArtKit.has("ak_cloud") then
		for _, L in o.lumps do
			if not (L.minor and (q < 0.55 or det < 0.5)) then
				local p = takeLump()
				if p then
					L.part = p
					p.Color = L.color
					p.Transparency = 1
					p.Parent = FX.folder()
					if L.rim and q >= 0.45 and det >= 0.5 then
						local r = takeLump()
						if r then
							r.Material = NEON
							r.Color = GOLD
							r.Transparency = 1
							r.Parent = FX.folder()
							L.rimPart = r
						end
					end
					table.insert(live, L)
				end
			end
		end
	end
	local st = {
		e = skip,
		alive = #live > 0,
		endAt = o.life,
		fadeLen = o.fade,
		sheetAt = skip,
		last = skip,
	}
	local handle: { h: FX.TickHandle? } = { h = nil }
	local function cleanup()
		if not st.alive then
			return
		end
		st.alive = false
		local h = handle.h
		if h then
			h.stop()
		end
		for _, L in live do
			local p = L.part
			if p then
				giveLump(p)
				L.part = nil
			end
			local r = L.rimPart
			if r then
				giveLump(r)
				L.rimPart = nil
			end
		end
	end
	local rdir = rimDir()
	local drift = o.drift or 0.5
	local lift = o.lift or 2.5
	local boilAmp = o.boil or 0.05
	local rimT = o.rimT or 0.35
	local sprZ = o.spreadZ or 1
	if #live > 0 then
		local parts: { BasePart } = {}
		local cfs: { CFrame } = {}
		handle.h = tick(c, o.life - skip + 0.25, function(e0)
			if not st.alive then
				return
			end
			local e = e0 + skip
			st.e = e
			if e >= st.endAt then
				cleanup()
				return
			end
			local dt = math.clamp(e - st.last, 0, 0.1)
			st.last = e
			local frameNow = o.frame(e)
			if not frameNow then
				cleanup()
				return
			end
			local fadeK =
				math.clamp((e - (st.endAt - st.fadeLen)) / math.max(st.fadeLen, 0.05), 0, 1)
			local dk = if o.darken then math.clamp(o.darken(e), 0, 1) else 0
			local sq = if o.squash then o.squash(e) else Vector3.one
			local spr = if o.spread then o.spread(e) else 1
			local sw = if o.swell then o.swell(e) else 1
			table.clear(parts)
			table.clear(cfs)
			local cam = workspace.CurrentCamera
			local camPos = if cam then cam.CFrame.Position else nil
			for _, L in live do
				local p = L.part
				if not p then
					continue
				end
				local g = math.clamp((e - L.born) / math.max(L.grow, 0.03), 0, 1)
				L.g = g
				local rp = L.rimPart
				if g <= 0 then
					p.Transparency = 1
					if rp then
						rp.Transparency = 1
					end
					continue
				end
				local cf = if L.lag > 0 then (o.frame(e - L.lag) or frameNow) else frameNow
				local grown = backOut(g)
				local off = L.off
				off = Vector3.new(off.X * spr, off.Y, off.Z * (1 + (spr - 1) * sprZ)) * sq * sw
				if L.rise > 0 then
					off -= UP * L.rise * (1 - g) ^ 2
				end
				if fadeK > 0 then
					off = off * (1 + drift * fadeK) + UP * lift * fadeK
				end
				local boil = 1 + boilAmp * math.sin(e * 1.9 + L.phase)
				local size = L.size * sq * sw * (0.18 + 0.82 * grown) * boil * (1 + 0.3 * fadeK)
				local rot = CFrame.Angles(0, L.yaw, 0)
				if L.roll ~= 0 then
					rot = CFrame.Angles(L.roll * e, 0, 0) * rot
				end
				local pcf = cf * CFrame.new(off) * rot
				table.insert(parts, p)
				table.insert(cfs, pcf)
				p.Size = size
				L.pos = pcf.Position
				local col = L.color:Lerp(L.dark, dk)
				if L.flash >= 0 then
					local f = e - L.flash
					if f < 0.04 then
						col = WHITE
					elseif f < 0.3 then
						col = GLOW:Lerp(col, (f - 0.04) / 0.26)
					else
						L.flash = -1
					end
				end
				p.Color = col
				local tr = L.t + (1 - L.t) * (fadeK ^ 1.4)
				if g < 0.3 then
					tr += (1 - tr) * (1 - g / 0.3)
				end
				p.Transparency = tr + (1 - tr) * fadeOther
				if rp then
					-- behind the lump from this camera (only a sliver along its top edge shows: a bigger copy round it
					-- covered the whole lump in gold in the first check), nudged up toward the sun
					local away = if camPos then unit(pcf.Position - camPos, UP) else Vector3.zero
					table.insert(parts, rp)
					table.insert(cfs, pcf + away * size.Y * 0.18 + rdir * size.Y * 0.07)
					rp.Size = size * 1.025
					local rt = rimT
						+ (1 - rimT)
							* math.max(
								math.min(1, fadeK * 1.6),
								1 - math.clamp((g - 0.5) / 0.5, 0, 1)
							)
					rp.Transparency = rt + (1 - rt) * fadeOther
				end
			end
			if #parts > 0 then
				workspace:BulkMoveTo(parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
			end
			-- warm light inside now and then
			local fl = o.flicker
			if fl then
				local rate = fl(e)
				if rate > 0 and math.random() < rate * dt then
					local L = live[math.random(#live)]
					if L.g > 0.6 then
						L.flash = e
					end
				end
			end
			-- soft sheets round the lumps (the soft edge of a hard 3D silhouette)
			local step = o.sheets
			if step and e >= st.sheetAt and fadeK < 0.6 then
				st.sheetAt = e + step / math.max(FX.quality(), 0.35)
				local L = live[math.random(#live)]
				if L.g > 0.4 and L.part then
					local s = math.max(L.size.X, L.size.Z) * sw * (o.sheetScale or 1)
					local jit = Vector3.new(
						rnd(-0.3, 0.3) * L.size.X,
						rnd(-0.05, 0.3) * L.size.Y,
						rnd(-0.3, 0.3) * L.size.Z
					)
					local low = L.off.Y < 0
					local tpl = o.sheetTpl or (if low then SHEET_DIM else SHEET)
					FX.emit(CFrame.new(L.pos + jit), tpl, {
						count = 1,
						color = if low then SKY_GREY else WHITE,
						scale = s,
					})
				end
			end
		end)
		FX.after(o.life - skip + 0.6, cleanup)
	end
	return {
		flash = function(count: number)
			for _ = 1, count do
				if #live > 0 then
					local L = live[math.random(#live)]
					if L.g > 0.5 then
						L.flash = st.e
					end
				end
			end
		end,
		spot = function(): Vector3
			if #live > 0 then
				return live[math.random(#live)].pos
			end
			local f = o.frame(st.e)
			return if f then f.Position else Vector3.zero
		end,
		under = function(): Vector3
			for _ = 1, 6 do
				if #live == 0 then
					break
				end
				local L = live[math.random(#live)]
				if L.off.Y < 0 and L.g > 0.5 then
					return L.pos - UP * L.size.Y * 0.3
				end
			end
			local f = o.frame(st.e)
			return if f then f.Position else Vector3.zero
		end,
		stop = function(fade: number)
			if st.e + fade < st.endAt then
				st.endAt = st.e + fade
				st.fadeLen = fade
			end
		end,
		kill = cleanup,
		alive = function(): boolean
			return st.alive
		end,
	}
end

-- ------------------------------------------------------------------ cloud shapes (lump layouts)

type CumulusOpts = {
	r: number, -- the cluster's radius (studs)
	at: Vector3?, -- its centre in the cloud's frame
	t0: number, -- when its belly starts to billow in
	span: number, -- seconds from its first lump to its last
	bellies: number?,
	body: number?,
	towers: number?,
	tier2: number?, -- a second tier of towers (towering cumulus)
	belly: Color3?,
	dark: Color3?, -- what the belly darkens to
	grey: number?, -- share of the body in shade
	rim: boolean?,
	rise: number?, -- x r: how far lumps rise while billowing in (default 1)
}

-- A cumulus: a flat belly in shadow, a ring of white body lumps, sunlit towers on top with gold edges.
local function cumulus(out: { Lump }, o: CumulusOpts)
	local R = o.r
	local c0 = o.at or Vector3.zero
	local span = o.span
	local rise = o.rise or 1
	local bellyCol = o.belly or BELLY
	local bellyDark = o.dark or STORM_DEEP
	local nb = o.bellies or 4
	for i = 1, nb do
		local a = i / nb * TAU + rnd(-0.3, 0.3)
		local rr = if i == 1 then R * 0.12 else R * rnd(0.35, 0.55)
		local s = R * rnd(1.0, 1.2)
		local L = lump(
			c0 + Vector3.new(math.cos(a) * rr, -R * 0.22, math.sin(a) * rr),
			Vector3.new(s * 1.05, s * 0.62, s * 1.0),
			bellyCol,
			o.t0 + span * rnd(0, 0.18),
			span * 0.42
		)
		L.dark = bellyDark
		L.rise = R * 0.2 * rise
		table.insert(out, L)
	end
	local nm = o.body or 6
	for i = 1, nm do
		local a = i / nm * TAU + rnd(-0.25, 0.25)
		local rr = R * rnd(0.45, 0.62)
		local s = R * rnd(0.72, 0.95)
		local grey = math.random() < (o.grey or 0.3)
		local L = lump(
			c0 + Vector3.new(math.cos(a) * rr, R * rnd(-0.04, 0.2), math.sin(a) * rr),
			Vector3.new(s * 1.1, s * 0.8, s),
			if grey then SKY_GREY else CUMULUS,
			o.t0 + span * rnd(0.15, 0.5),
			span * 0.45
		)
		L.dark = if grey then BELLY else SKY_GREY
		L.rise = R * 0.3 * rise
		L.minor = i % 3 == 0
		table.insert(out, L)
	end
	local nt = o.towers or 3
	for i = 1, nt do
		local a = i / nt * TAU + rnd(-0.4, 0.4)
		local rr = R * rnd(0.08, 0.3)
		local s = R * rnd(0.6, 0.8)
		local L = lump(
			c0 + Vector3.new(math.cos(a) * rr, R * rnd(0.5, 0.7), math.sin(a) * rr),
			Vector3.new(s * 1.05, s * 0.85, s),
			SUNLIT,
			o.t0 + span * rnd(0.45, 0.78),
			span * 0.4
		)
		L.dark = CUMULUS
		L.rise = R * 0.35 * rise
		L.rim = o.rim ~= false
		table.insert(out, L)
	end
	for i = 1, (o.tier2 or 0) do
		local a = i / math.max(o.tier2 or 1, 1) * TAU + rnd(-0.5, 0.5)
		local rr = R * rnd(0.05, 0.22)
		local s = R * rnd(0.45, 0.6)
		local L = lump(
			c0 + Vector3.new(math.cos(a) * rr, R * rnd(0.9, 1.08), math.sin(a) * rr),
			Vector3.new(s * 1.05, s * 0.9, s),
			SUNLIT,
			o.t0 + span * rnd(0.7, 0.92),
			span * 0.35
		)
		L.dark = CUMULUS
		L.rise = R * 0.45 * rise
		L.rim = o.rim ~= false
		table.insert(out, L)
	end
end

-- A dense ball of cloud `d` across (a thrown puff): a core lump, five round it, two sunlit on top.
local function ballLumps(d: number, t0: number, span: number): { Lump }
	local out: { Lump } = {}
	local core =
		lump(Vector3.zero, Vector3.new(d * 0.78, d * 0.62, d * 0.74), CUMULUS, t0, span * 0.6)
	core.dark = SKY_GREY
	table.insert(out, core)
	for i = 1, 5 do
		local a = i / 5 * TAU + rnd(-0.3, 0.3)
		local off =
			Vector3.new(math.cos(a) * d * 0.27, rnd(-0.22, 0.12) * d, math.sin(a) * d * 0.27)
		local s = d * rnd(0.48, 0.6)
		local L = lump(
			off,
			Vector3.new(s * 1.1, s * 0.82, s),
			if i % 2 == 0 then SKY_GREY else CUMULUS,
			t0 + span * rnd(0.1, 0.45),
			span * 0.5
		)
		L.dark = BELLY
		table.insert(out, L)
	end
	for i = 1, 2 do
		local a = i * math.pi + rnd(-0.5, 0.5)
		local s = d * rnd(0.42, 0.5)
		local L = lump(
			Vector3.new(math.cos(a) * d * 0.12, d * 0.3, math.sin(a) * d * 0.12),
			Vector3.new(s * 1.05, s * 0.85, s),
			SUNLIT,
			t0 + span * rnd(0.4, 0.6),
			span * 0.4
		)
		L.dark = CUMULUS
		L.rim = true
		table.insert(out, L)
	end
	return out
end

-- A nimbus 7 across to ride (a flat-topped little cumulus): a core, a ring of body lumps, a pale belly under it,
-- sunlit bumps round its rim.
local function nimbusLumps(t0: number, span: number): { Lump }
	local out: { Lump } = {}
	local core = lump(Vector3.zero, Vector3.new(3.6, 1.8, 3.3), CUMULUS, t0, span * 0.55)
	core.rise = 0.8
	table.insert(out, core)
	for i = 1, 7 do
		local a = i / 7 * TAU + rnd(-0.2, 0.2)
		local rr = rnd(1.8, 2.4)
		local s = rnd(2.1, 2.7)
		local L = lump(
			Vector3.new(math.cos(a) * rr, rnd(-0.15, 0.15), math.sin(a) * rr * 1.15),
			Vector3.new(s * 1.1, s * 0.62, s),
			if i % 3 == 0 then SKY_GREY else CUMULUS,
			t0 + span * rnd(0, 0.5),
			span * 0.5
		)
		L.dark = BELLY
		L.rise = 0.9
		table.insert(out, L)
	end
	for i = 1, 3 do
		local a = i / 3 * TAU + 0.3
		local L = lump(
			Vector3.new(math.cos(a) * 1.2, -0.6, math.sin(a) * 1.2),
			Vector3.new(3.4, 1.15, 3.1),
			BELLY,
			t0 + span * rnd(0, 0.3),
			span * 0.5
		)
		L.rise = 0.6
		table.insert(out, L)
	end
	for i = 1, 3 do
		local a = i / 3 * TAU + 0.9
		local L = lump(
			Vector3.new(math.cos(a) * 2.0, 0.6, math.sin(a) * 2.1),
			Vector3.new(1.8, 1.25, 1.7),
			SUNLIT,
			t0 + span * rnd(0.3, 0.7),
			span * 0.4
		)
		L.dark = CUMULUS
		L.rim = true
		table.insert(out, L)
	end
	return out
end

-- A rampart of cumulus w wide and h tall on the ground (+X along it, +Y up, +Z back toward the caster): a shaded
-- foot of flat lumps, white rows heaped on it, a sunlit crest with gold edges, thinner layers before and behind it
-- for depth. Rows billow up from the foot to the crest; every lump churns slowly.
local function bankLumps(w: number, h: number, t0: number, span: number): { Lump }
	local out: { Lump } = {}
	local rows = {
		{
			y = 0.11,
			count = 6,
			sx = 1.3,
			sy = 0.24,
			col = SKY_GREY,
			dark = BELLY,
			z = 0,
			minor = false,
		},
		{
			y = 0.36,
			count = 6,
			sx = 1.2,
			sy = 0.3,
			col = CUMULUS,
			dark = SKY_GREY,
			z = 0,
			minor = false,
		},
		{
			y = 0.6,
			count = 5,
			sx = 1.25,
			sy = 0.29,
			col = CUMULUS,
			dark = SKY_GREY,
			z = 0,
			minor = false,
		},
		{
			y = 0.82,
			count = 5,
			sx = 1.1,
			sy = 0.26,
			col = SUNLIT,
			dark = CUMULUS,
			z = 0,
			minor = false,
		},
		{
			y = 0.3,
			count = 4,
			sx = 1.25,
			sy = 0.32,
			col = SKY_GREY,
			dark = BELLY,
			z = 1.1,
			minor = true,
		},
		{
			y = 0.58,
			count = 4,
			sx = 1.2,
			sy = 0.3,
			col = CUMULUS,
			dark = SKY_GREY,
			z = 1.0,
			minor = true,
		},
		{
			y = 0.45,
			count = 3,
			sx = 1.3,
			sy = 0.3,
			col = CUMULUS,
			dark = SKY_GREY,
			z = -0.9,
			minor = true,
		},
	}
	for ri, row in rows do
		local cell = w / row.count
		for i = 1, row.count do
			local x = -w / 2 + cell * (i - 0.5) + rnd(-0.18, 0.18) * cell
			local sx = cell * row.sx * rnd(0.9, 1.1)
			local sy = h * row.sy * rnd(0.9, 1.12)
			local L = lump(
				Vector3.new(x, h * row.y + rnd(-0.03, 0.03) * h, row.z + rnd(-0.35, 0.35)),
				Vector3.new(sx, sy, math.min(sx, 3.8) * rnd(0.85, 1)),
				row.col,
				t0 + span * (row.y * 0.85 + rnd(0, 0.12)),
				0.24
			)
			L.dark = row.dark
			L.rise = h * 0.22
			L.roll = rnd(0.12, 0.3) * (if math.random() < 0.5 then -1 else 1)
			L.minor = row.minor
			L.rim = ri == 4
			table.insert(out, L)
		end
	end
	-- two crowning bumps over the crest
	for k = -1, 1, 2 do
		local L = lump(
			Vector3.new(k * w * rnd(0.12, 0.3), h * 0.97, rnd(-0.2, 0.3)),
			Vector3.new(w * 0.15, h * 0.18, w * 0.13),
			SUNLIT,
			t0 + span * rnd(0.85, 1),
			0.24
		)
		L.dark = CUMULUS
		L.rise = h * 0.25
		L.rim = true
		L.roll = rnd(-0.2, 0.2)
		table.insert(out, L)
	end
	return out
end

-- ------------------------------------------------------------------ shared pieces

-- A flash core: white-hot for a frame, cooling to warm gold, a soft white halo round it, a light on the ground.
local function flash(c: Ctx, p: Vector3, size: number, life: number, light: boolean?, from: number?)
	if not seen(c, p) then
		return
	end
	FX.mesh("ball", {
		cf = CFrame.new(p),
		size = Vector3.one * size * (from or 0.3),
		toSize = Vector3.one * size,
		color = WHITE,
		toColor = GLOW,
		t = 0,
		toT = 1,
		fadeAt = 0.3,
		life = life,
		ease = "expo",
	})
	FX.mesh("ball", {
		cf = CFrame.new(p),
		size = Vector3.one * size * 0.55,
		toSize = Vector3.one * size * 1.7,
		color = WHITE,
		t = 0.62,
		toT = 1,
		life = life * 1.5,
		ease = "out",
	})
	if light ~= false then
		ArtKit.light(p, GLOW, size * 3, 4, life * 2)
	end
end

type RingStyle = {
	h: number?, -- the band's thickness along its axis
	t0: number?,
	color: Color3?,
	toColor: Color3?,
	delay: number?,
	fat: boolean?,
	ease: FX.Ease?,
	fadeAt: number?,
}

-- A crisp thin ring (the main kit's ring_thin: one-sided, +Y is its face) facing `face`: a ring of vapour seen
-- face-on. The kit's torus at these sizes read as a thick white donut in the first check.
local function thinRing(
	c: Ctx,
	p: Vector3,
	face: Vector3,
	r0: number,
	r1: number,
	life: number,
	s: RingStyle?
)
	if not seen(c, p) then
		return
	end
	local st: RingStyle = s or {}
	FX.mesh("ring_thin", {
		cf = ArtKit.along(p, unit(face, UP)),
		size = Vector3.new(r0 * 2, 0.05, r0 * 2),
		toSize = Vector3.new(r1 * 2, 0.05, r1 * 2),
		color = st.color or WHITE,
		toColor = st.toColor or SKY,
		material = NEON,
		t = st.t0 or 0.2,
		toT = 1,
		fadeAt = st.fadeAt or 0.3,
		life = life,
		ease = st.ease or "expo",
		delay = st.delay,
	})
end

-- the way from p to this client's camera (a face-on ring turns to it)
local function toCam(p: Vector3, fallback: Vector3): Vector3
	local cam = workspace.CurrentCamera
	return if cam then unit(cam.CFrame.Position - p, fallback) else fallback
end

local function faceRing(c: Ctx, p: Vector3, r0: number, r1: number, life: number, s: RingStyle?)
	thinRing(c, p, toCam(p, UP), r0, r1, life, s)
end

-- A ring racing out over the ground (the ring decal: the kit's tori read as plates or donuts when they're big).
local function groundRing(
	c: Ctx,
	g: Ground,
	r0: number,
	r1: number,
	life: number,
	color: Color3?,
	t0: number?,
	delay: number?
)
	if not seen(c, g.pos) then
		return
	end
	FX.mesh("decal", {
		tex = "ring",
		cf = FX.onGround(g, math.random() * TAU) + g.normal * 0.08,
		size = Vector3.new(r0 * 2.15, 0.05, r0 * 2.15),
		toSize = Vector3.new(r1 * 2.15, 0.05, r1 * 2.15),
		color = color or WHITE,
		toColor = SKY_GREY,
		glow = 1.1,
		t = t0 or 0.05,
		toT = 1,
		fadeAt = 0.35,
		life = life,
		ease = "expo",
		delay = delay,
	})
end

-- A Glass pressure dome blowing out over the ground at p (lifted as it grows so it never sinks into the ground).
local function dome(
	c: Ctx,
	p: Vector3,
	r0: number,
	r1: number,
	life: number,
	squash: number?,
	t0: number?,
	delay: number?,
	material: Enum.Material?
)
	if not seen(c, p) then
		return
	end
	local sq = squash or 0.6
	FX.mesh(kit("ak_dome", "dome"), {
		cf = CFrame.new(p + UP * r0 * sq * 0.5),
		toCF = CFrame.new(p + UP * r1 * sq * 0.5),
		size = Vector3.new(r0 * 2, r0 * sq, r0 * 2),
		toSize = Vector3.new(r1 * 2, r1 * sq, r1 * 2),
		color = VAPOR,
		toColor = SKY,
		material = material or GLASS,
		t = t0 or 0.45,
		toT = 1,
		fadeAt = 0.25,
		life = life,
		ease = "expo",
		delay = delay,
	})
end

-- A vapour bell: a white dome stretched along `dir`, its tip ahead and its mouth open behind (the vapour cone round
-- a fast throw; from behind it reads as a white ring round what's inside), blown on `travel` studs as it fades.
local function bell(
	c: Ctx,
	p: Vector3,
	dir: Vector3,
	w: number,
	len: number,
	life: number,
	travel: number?
)
	if not seen(c, p) then
		return
	end
	local d = unit(dir, -Vector3.zAxis)
	local cf = ArtKit.along(p, d)
	FX.mesh(kit("ak_dome", "dome"), {
		cf = cf,
		toCF = cf + d * (travel or 4),
		size = Vector3.new(w * 0.6, len * 0.5, w * 0.6),
		toSize = Vector3.new(w * 1.4, len, w * 1.4),
		color = VAPOR,
		toColor = SKY,
		material = PLASTIC,
		t = 0.42,
		toT = 1,
		fadeAt = 0.2,
		life = life,
		ease = "expo",
	})
end

-- A rain ring on the ground (or on a puddle): a small ring decal opening out.
local function ripple(g: Ground, size: number?)
	local s = size or 1
	FX.mesh("decal", {
		tex = "ring",
		cf = FX.onGround(g, math.random() * TAU) + g.normal * 0.1,
		size = Vector3.new(0.35, 0.05, 0.35) * s,
		toSize = Vector3.new(2.6, 0.05, 2.6) * s,
		color = WHITE,
		glow = 1,
		t = 0.3,
		toT = 1,
		fadeAt = 0.2,
		life = 0.42,
		ease = "out",
	})
end

-- Puddles spreading on the ground round `center` (Glass ripple discs, sky grey-blue, filling slowly, drying out).
local function puddles(
	c: Ctx,
	center: Vector3,
	r: number,
	count: number,
	life: number,
	delay: number
)
	if not seen(c, center) then
		return
	end
	local piece = kit("ak_ripple", "ring")
	for _ = 1, n(c, count, center, 2) do
		local p = around(center, math.sqrt(math.random()) * r, math.random() * TAU)
		local g = FX.ground(p + UP * 3, nil)
		if g.hit then
			local d = rnd(3.2, 6.5)
			FX.mesh(piece, {
				cf = FX.onGround(g, math.random() * TAU) + g.normal * 0.07,
				size = Vector3.new(d * 0.3, 0.05, d * 0.3),
				toSize = Vector3.new(d, 0.07, d),
				color = PUDDLE,
				material = PLASTIC,
				reflectance = 0.45,
				t = 0.28,
				toT = 1,
				fadeAt = 0.78,
				life = life,
				ease = "out",
				delay = delay + rnd(0, 0.7),
			})
		end
	end
end

-- Low mist rolling out in a ring to radius r.
local function mistRing(c: Ctx, p: Vector3, r: number, count: number, scale: number)
	if not seen(c, p) then
		return
	end
	local k = n(c, count, p, 3)
	for i = 1, k do
		local q = around(p, r * rnd(0.3, 1), i / k * TAU + rnd(-0.3, 0.3))
		FX.emit(CFrame.new(q + UP * 0.7), MIST, { count = 1, color = WHITE, scale = scale })
	end
end

type BurstOpts = {
	count: number,
	size: number, -- each lump's size (studs)
	reach: number, -- how far they're thrown
	life: number,
	dir: Vector3?, -- thrown mostly this way
	bias: number?, -- how much (0..1)
	up: number?, -- lifted this much
	sheets: number?, -- soft billows thrown with them
	sheetScale: number?,
	speed: number?, -- the billows' speed
	delay: number?,
}

-- A burst of cloud at p: lumps thrown out that swell, slow, hang and thin, with soft billows round them.
local function burst(c: Ctx, p: Vector3, o: BurstOpts)
	if not seen(c, p) then
		return
	end
	local piece = kit("ak_cloud", "orb")
	local bias = o.bias or 0.5
	for _ = 1, n(c, o.count, p, 2) do
		local d = randomUnit()
		local dir = o.dir
		if dir then
			d = unit(d * (1 - bias) + unit(dir, UP) * bias * 1.4, d)
		end
		d = unit(d + UP * (o.up or 0.25), UP)
		local reach = o.reach * rnd(0.55, 1)
		local s = o.size * rnd(0.7, 1.15)
		local yaw = math.random() * TAU
		local col = if math.random() < 0.3 then SKY_GREY elseif d.Y > 0.45 then SUNLIT else CUMULUS
		local full = Vector3.new(s, s * 0.75, s)
		FX.mesh(piece, {
			cf = CFrame.new(p + d * 0.3) * CFrame.Angles(0, yaw, 0),
			toCF = CFrame.new(p + d * reach) * CFrame.Angles(0, yaw + rnd(-0.7, 0.7), 0),
			size = full * 0.3,
			toSize = full * 1.15,
			color = col,
			toColor = if col == SKY_GREY then SKY_GREY else CUMULUS,
			material = PLASTIC,
			t = 0,
			toT = 1,
			fadeAt = rnd(0.45, 0.6),
			life = o.life * rnd(0.8, 1.1),
			ease = "expo",
			delay = o.delay,
		})
	end
	local sheets = o.sheets or 0
	if sheets > 0 then
		FX.emit(CFrame.new(p), PUFF_ALL, {
			count = n(c, sheets, p, 2),
			color = WHITE,
			scale = o.sheetScale or o.size * 1.4,
			speed = o.speed or o.reach * 2.5,
		})
	end
end

-- A ring of cloud rolling out over the ground from p: lumps tumbling outward (each turning over about its own
-- tangent like a wheel), slowing, hanging, thinning.
local function rollRing(
	c: Ctx,
	p: Vector3,
	r0: number,
	r1: number,
	count: number,
	size: number,
	life: number,
	delay: number?,
	avoid: Vector3?
)
	if not seen(c, p) then
		return
	end
	local piece = kit("ak_cloud", "orb")
	local k = n(c, count, p, 4)
	local a0 = math.random() * TAU
	for i = 1, k do
		local a = a0 + i / k * TAU + rnd(-0.12, 0.12)
		local out = Vector3.new(math.cos(a), 0, math.sin(a))
		local tangent = Vector3.new(-math.sin(a), 0, math.cos(a))
		local s = size * rnd(0.8, 1.2)
		local rr = r1 * rnd(0.82, 1.05)
		if avoid then
			local to = Vector3.new(avoid.X - p.X, 0, avoid.Z - p.Z)
			if to.Magnitude > 1 and out:Dot(to.Unit) > 0.6 then
				rr = math.min(rr, math.max(r0 + 2, to.Magnitude - 8 - s))
			end
		end
		-- +Y along the tangent: the mesh's spin (about its own Y) turns it over as it rolls out
		local rot = CFrame.fromMatrix(Vector3.zero, out, tangent)
		local full = Vector3.new(s * 0.9, s, s * 0.8)
		FX.mesh(piece, {
			cf = CFrame.new(p + out * r0 + UP * s * 0.4) * rot,
			toCF = CFrame.new(p + out * rr + UP * s * 0.62) * rot,
			size = full * 0.45,
			toSize = full * 1.25,
			color = if i % 3 == 0 then SKY_GREY else CUMULUS,
			toColor = SKY_GREY,
			material = PLASTIC,
			t = 0.12,
			toT = 1,
			fadeAt = 0.42,
			life = life * rnd(0.85, 1.1),
			ease = "expo",
			spin = -rnd(4.5, 7.5),
			delay = delay,
		})
	end
end

-- Billows thrown out low over the ground from p in `count` directions (a rolling front of soft cloud).
local function rollSheets(
	c: Ctx,
	p: Vector3,
	r0: number,
	count: number,
	speed: number,
	scale: number
)
	if not seen(c, p) then
		return
	end
	local k = n(c, count, p, 4)
	local a0 = math.random() * TAU
	for i = 1, k do
		local a = a0 + i / k * TAU
		local out = Vector3.new(math.cos(a), 0, math.sin(a))
		FX.emit(ArtKit.along(p + out * r0 + UP * 1.2, out + UP * 0.08), ROLL, {
			count = 1,
			color = WHITE,
			scale = scale * rnd(0.85, 1.15),
			speed = speed * rnd(0.85, 1.1),
		})
	end
end

-- The cloud's shadow on the ground: the soft round glow sheet in near-black, sized and darkened every frame by
-- `fn(e) -> (radius, transparency)` for `life`.
local function shadeOver(
	c: Ctx,
	g: Ground,
	life: number,
	skip: number,
	fn: (e: number) -> (number, number)
)
	if not seen(c, g.pos) or life - skip <= 0.05 then
		return
	end
	local fadeOther = if c.mine then 0 else 1 - FX.settings.otherOpacity
	local p = Instance.new("Part")
	p.Name = "EB_CloudShade"
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Transparency = 1
	p.Size = Vector3.new(1, 0.05, 1)
	p.CFrame = FX.onGround(g, math.random() * TAU) + g.normal * 0.035
	local d = Instance.new("Decal")
	d.Face = Enum.NormalId.Top
	d.Texture = FX.tex("glow")
	d.Color3 = SHADE
	d.Transparency = 1
	d.Parent = p
	p.Parent = FX.folder()
	local gone = false
	local function finish()
		if not gone then
			gone = true
			p:Destroy()
		end
	end
	tick(c, life - skip + 0.1, function(e0)
		if gone then
			return
		end
		local e = e0 + skip
		if e >= life then
			finish()
			return
		end
		local r, t = fn(e)
		p.Size = Vector3.new(r * 2.6, 0.05, r * 2.6)
		local tt = math.clamp(t, 0, 1)
		d.Transparency = tt + (1 - tt) * fadeOther
	end)
	FX.after(life - skip + 0.5, finish)
end

type RainOpts = {
	center: Vector3, -- the ground point it falls round
	radius: number,
	top: number, -- the cloud base's height over that ground
	life: number,
	rate: number, -- drops a second at full detail and quality
	ramp: number?, -- seconds to come in and to die away
	size: number?,
	speed: number?,
	ripples: number?, -- rain rings a second
	crowns: number?, -- splashes a second
	shafts: number?, -- rain-shaft haze streaks a second
	ignore: Instance?,
}

-- Rain: real drops falling straight down under a cloud (WaterFX: they stretch with their speed, land, leave the
-- ground wet and throw tiny drops up), rain rings opening on the ground, now and then a splash crown, the grey haze
-- of rain shafts hanging under the cloud.
local function rain(c: Ctx, o: RainOpts, skip: number?)
	if not seen(c, o.center) then
		return
	end
	local s0 = skip or 0
	local ramp = o.ramp or 0.3
	local st = { acc = 0, racc = 0, cacc = 0, sacc = 0, last = s0 }
	local floorY = o.center.Y
	tick(c, o.life - s0, function(e0)
		local e = e0 + s0
		local dt = math.clamp(e - st.last, 0, 0.1)
		st.last = e
		local det = FX.detail(o.center, c.mine)
		if det <= 0 then
			return
		end
		local k = math.clamp(math.min(e / ramp, (o.life - e) / ramp), 0, 1)
		local q = FX.quality()
		st.acc += dt * o.rate * det * q * k
		local cnt = math.floor(st.acc)
		if cnt > 0 then
			st.acc -= cnt
			cnt = math.min(cnt, 24)
			local pts: { Vector3 } = table.create(cnt)
			for i = 1, cnt do
				pts[i] = around(o.center, math.sqrt(math.random()) * o.radius, math.random() * TAU)
					+ UP * (o.top * rnd(0.82, 1))
			end
			WaterFX.drops({
				at = pts,
				dir = -UP,
				speed = o.speed or 34,
				count = cnt,
				size = o.size or 0.65,
				spread = 0.025,
				color = RAIN,
				ignore = o.ignore,
				life = 1.2,
			})
		end
		st.racc += dt * (o.ripples or 0) * det * k
		while st.racc >= 1 do
			st.racc -= 1
			local p = around(o.center, math.sqrt(math.random()) * o.radius, math.random() * TAU)
			local g = FX.ground(Vector3.new(p.X, floorY + 3, p.Z), nil)
			if g.hit then
				ripple(g, rnd(0.8, 1.25))
			end
		end
		st.cacc += dt * (o.crowns or 0) * det * q * k
		while st.cacc >= 1 do
			st.cacc -= 1
			local p =
				around(o.center, math.sqrt(math.random()) * o.radius * 0.9, math.random() * TAU)
			local g = FX.ground(Vector3.new(p.X, floorY + 3, p.Z), nil)
			if g.hit then
				WaterFX.crown(g.pos, g.normal, rnd(0.75, 1.15), RAIN, 1.3, 10)
			end
		end
		st.sacc += dt * (o.shafts or 0) * det * q * k
		while st.sacc >= 1 do
			st.sacc -= 1
			local p = around(
				o.center,
				math.sqrt(math.random()) * o.radius * 0.85,
				math.random() * TAU
			) + UP * (o.top - 0.5)
			-- emitted straight down (the rig's up turned over)
			FX.emit(
				CFrame.new(p) * CFrame.Angles(math.pi, 0, 0),
				SHAFT,
				{ count = 1, color = SKY_GREY, scale = rnd(4.2, 6), speed = o.top / 0.5 }
			)
		end
	end)
end

-- A little flicker of lightning inside a cloud: a short warm crawl between two lumps on its underside, lighting them
-- from inside (never a bolt to the ground: that's Tempest's and Lightning's).
local function innerBolt(c: Ctx, cl: Cloud)
	local a, b = cl.under(), cl.under()
	if (b - a).Magnitude < 3 then
		b = a + randomFlat() * rnd(4, 7)
	end
	if not seen(c, a) then
		return
	end
	ArtKit.bolt(c, a, b, {
		width = 0.14,
		color = GOLD,
		life = 0.16,
		jag = 0.22,
		branches = 1,
		flicker = 2,
		glow = false,
	})
	cl.flash(2)
end

-- ------------------------------------------------------------------ Z: Cloud Puff (projectile 110, radius 5)

-- The throw: a dense ball of cloud billows up between the hands as they lift over the head, vapour streaming in to it
-- from all round, rings of vapour closing on it, a down-draught round the feet; on the hit a ring of pressure bursts
-- off the hands, a vapour bell is blown forward and billows roll back over the shoulders (the flight is below).
local function puffCast(c: Ctx)
	local spec = c.spec
	local hitAt = spec.hitAt
	at(c, 0, function()
		ArtKit.charge(c, { color = SKY, seconds = hitAt, strength = 0.5 })
	end)
	hold(c, 0.02, hitAt - 0.02, function(skip)
		cloud(c, {
			frame = function(_e)
				local fwd = ArtKit.basis(c)
				return frameAt(ArtKit.hands(c) + UP * 0.35 + fwd * 0.25, fwd)
			end,
			lumps = ballLumps(3.6, 0, hitAt * 0.8),
			life = hitAt - 0.02,
			fade = 0.03,
			skip = skip,
			boil = 0.09,
			sheets = 0.05,
			sheetScale = 0.85,
			sheetTpl = TRAIL,
		})
	end)
	-- wisps of vapour flying in to the ball
	hold(c, 0, hitAt - 0.02, function(skip)
		every(c, hitAt - 0.02 - skip, 0.022, function()
			local h = ArtKit.hands(c)
			if not seen(c, h) then
				return
			end
			local from = h + randomUnit() * rnd(5, 8) + UP * rnd(0, 2)
			local d = h - from
			FX.emit(
				ArtKit.along(from, d),
				STREAM,
				{ count = 1, color = WHITE, scale = rnd(1.6, 2.6), speed = d.Magnitude / 0.42 }
			)
		end)
	end)
	for k, t in { 0.06, 0.15, 0.23 } do
		at(c, t, function()
			local h = ArtKit.hands(c)
			faceRing(
				c,
				h + UP * 0.3,
				4.6 - k * 0.6,
				1.4,
				0.14,
				{ t0 = 0.35, ease = "in", fadeAt = 0.85 }
			)
		end)
	end
	at(c, 0.04, function()
		local r = ArtKit.root(c)
		if not r then
			return
		end
		local g = ArtKit.ground(c, r.Position)
		groundRing(c, g, 0.6, 5.5, 0.4, WHITE, 0.3)
		mistRing(c, g.pos, 2.5, 6, 3.5)
	end)
	at(c, hitAt, function()
		local fwd = ArtKit.basis(c)
		local p = ArtKit.hands(c) + UP * 0.35 + fwd * 0.8
		if not seen(c, p) then
			return
		end
		flash(c, p, 4.2, 0.18, false)
		faceRing(c, p + fwd * 0.8, 1.2, 6.5, 0.3, { t0 = 0.05 })
		faceRing(c, p + fwd * 2.4, 0.8, 4.4, 0.26, { t0 = 0.2, delay = 0.03 })
		bell(c, p + fwd * 1.2, fwd, 3.4, 5.4, 0.26)
		FX.emit(
			ArtKit.along(p, unit(-fwd + UP * 0.8, UP)),
			PUFF,
			{ count = n(c, 5, p, 2), color = WHITE, scale = 3.2, speed = 12 }
		)
		ArtKit.punch(c, p, "skill", WHITE)
	end)
end

-- The cloud explosion where a puff lands: a flash, lumps of cloud thrown out every way billowing and hanging, a ring of
-- vapour stood across the shot, a Glass dome, a ring racing over the ground, the cloud's water raining back down.
local function puffBlast(c: Ctx, p: Vector3, D: number)
	if not seen(c, p) then
		return
	end
	local g = FX.ground(p + UP * 2, nil)
	local low = g.hit and p.Y - g.pos.Y < 9
	flash(c, p, D * 1.8, 0.24)
	burst(c, p, {
		count = 14,
		size = D * 1.0,
		reach = D * 2.0,
		life = 2.1,
		up = 0.35,
		sheets = 14,
		sheetScale = D * 1.4,
		speed = 40,
	})
	burst(c, p, { count = 5, size = D * 1.3, reach = D * 0.6, life = 2.8, up = 0.5 })
	faceRing(c, p, 1.2, D * 1.9, 0.42, { t0 = 0.02 })
	faceRing(c, p, 1, D * 1.3, 0.34, { t0 = 0.15, delay = 0.05 })
	dome(c, if low then g.pos else p, 1.5, D * 1.9, 0.38, 0.7, 0.74)
	if low then
		groundRing(c, g, 1.5, D * 2.6, 0.65)
		rollRing(c, g.pos, 2, D * 2.3, 10, D * 0.55, 1.5)
		mistRing(c, g.pos, D * 1.2, 8, D * 0.9)
		WaterFX.wet(g.pos, g.normal, D * 1.6, 4)
	end
	WaterFX.drops({
		at = p,
		dir = UP,
		speed = 20,
		count = n(c, 18, p, 6),
		size = 0.5,
		spread = 0.85,
		color = RAIN,
		life = 1.3,
	})
	for _ = 1, n(c, 5, p, 2) do
		FX.emit(
			CFrame.new(p + randomUnit() * D * 0.5),
			SHEET,
			{ count = 1, color = WHITE, scale = D * rnd(1.3, 1.8) }
		)
	end
	ArtKit.punch(c, p, "skill", WHITE)
end

-- the fighter who just threw a shot from `origin` (the server fires from the root, a stud up)
local function casterNear(origin: Vector3): Model?
	for _, pl in Players:GetPlayers() do
		local ch = pl.Character
		local r = ch and ch:FindFirstChild("HumanoidRootPart")
		if ch and r and r:IsA("BasePart") and (r.Position + UP - origin).Magnitude < 4.5 then
			return ch
		end
	end
	return nil
end

-- Cloud Puff's flight on its carrier p (CombatFX moves it; its LookVector is the flight): a dense cloud cannonball
-- tumbling in a vapour bell, shedding rings of vapour across its line, a thick trail of cloud hanging behind it with
-- two wisps corkscrewing round it and chunks torn off it; it leaves the hands over the head and joins the shot's line.
local function puffFlight(
	d: number,
	p: BasePart,
	mine: boolean,
	others: boolean
): ((Vector3, boolean?, number?) -> (), () -> ())
	local D = math.clamp(d * 0.6, 4.6, 6.8)
	local origin = p.Position
	local look0 = p.CFrame.LookVector
	local c = fakeCtx(nil, mine, origin, look0)
	local alive = true
	local handles: { FX.Handle } = {}
	local owner = if mine then Players.LocalPlayer.Character else casterNear(origin)
	local start = origin
	if owner then
		local oc = fakeCtx(owner, mine, origin, look0)
		local h = ArtKit.hands(oc) + UP * 0.35
		if (h - origin).Magnitude < 6 then
			start = h
		end
	end
	local t0 = FX.now()
	local function ballPos(): Vector3
		local k = smooth((FX.now() - t0) / 0.14)
		return p.Position + (start - origin) * (1 - k)
	end
	local ball = cloud(c, {
		frame = function(e)
			if not alive or p.Parent == nil then
				return nil
			end
			local pos = ballPos()
			return CFrame.lookAt(pos, pos + p.CFrame.LookVector)
				* CFrame.Angles(e * 4.2, e * 2.6, 0)
		end,
		lumps = ballLumps(D, 0, 0.08),
		life = 30,
		fade = 0.05,
		boil = 0.07,
	})
	local function visible(): boolean
		return FX.detail(p.Position, mine) > 0
	end
	if visible() then
		local piece = kit("ak_dome", "dome")
		local L = D * 2.1
		local z = L / 2 - D / 2 - 0.3
		table.insert(
			handles,
			FX.mesh(piece, {
				cf = CFrame.new(0, 0, z) * CFrame.Angles(-math.pi / 2, 0, 0),
				size = Vector3.new(D * 1.5, L, D * 1.5),
				color = VAPOR,
				material = PLASTIC,
				t = 0.74,
				toT = 0.74,
				life = 30,
				delay = 0.1,
				follow = p,
			})
		)
		table.insert(
			handles,
			FX.mesh(piece, {
				cf = CFrame.new(0, 0, z + D * 0.5) * CFrame.Angles(-math.pi / 2, 0, 0),
				size = Vector3.new(D * 2.1, L * 1.1, D * 2.1),
				color = SKY,
				material = PLASTIC,
				t = 0.88,
				toT = 0.88,
				life = 30,
				delay = 0.14,
				follow = p,
			})
		)
	end
	local st = { sheet = 0, lump = 0.04, ring = 0.05 }
	local cloudPiece = kit("ak_cloud", "orb")
	local ticker = tick(c, 30, function(e)
		if not alive or not visible() then
			return
		end
		local prev = FX.others
		FX.others = others
		local pos = ballPos()
		local look = p.CFrame.LookVector
		local right = unit(look:Cross(UP), Vector3.xAxis)
		local up2 = right:Cross(look)
		local q = math.max(FX.quality(), 0.35)
		if e >= st.sheet and e > 0.07 then
			st.sheet = e + 0.026 / q
			local grow = math.clamp((e - 0.07) / 0.12, 0.35, 1)
			FX.emit(
				CFrame.new(pos - look * D * 0.45 + randomUnit() * D * 0.15),
				TRAIL,
				{ count = 1, color = WHITE, scale = D * rnd(0.6, 0.85) * grow }
			)
			local a = e * 14
			for k = 0, 1 do
				local off = (right * math.cos(a + k * math.pi) + up2 * math.sin(a + k * math.pi))
					* D
					* 0.62
				FX.emit(
					CFrame.new(pos - look * D * 0.3 + off),
					STREAM,
					{ count = 1, color = WHITE, scale = 1.7, speed = 0.4 }
				)
			end
		end
		if e >= st.lump and e > 0.06 then
			st.lump = e + 0.05 / q
			local s = D * rnd(0.32, 0.48)
			local q0 = pos - look * D * 0.5 + randomUnit() * D * 0.25
			local yaw = math.random() * TAU
			FX.mesh(cloudPiece, {
				cf = CFrame.new(q0) * CFrame.Angles(0, yaw, 0),
				toCF = CFrame.new(q0 + randomUnit() * 1.6 + UP * 0.8)
					* CFrame.Angles(0, yaw + 0.6, 0),
				size = Vector3.new(s, s * 0.75, s),
				toSize = Vector3.new(s, s * 0.75, s) * 1.6,
				color = CUMULUS,
				toColor = SKY_GREY,
				material = PLASTIC,
				t = 0.05,
				toT = 1,
				fadeAt = 0.35,
				life = rnd(0.8, 1.1),
				ease = "out",
			})
		end
		if e >= st.ring then
			st.ring = e + 0.09
			faceRing(c, pos - look * D * 0.2, D * 0.6, D * 1.15, 0.3, { t0 = 0.4 })
		end
		FX.others = prev
	end)
	local function stop()
		if not alive then
			return
		end
		alive = false
		ticker.stop()
		ball.kill()
		for _, h in handles do
			FX.release(h)
		end
	end
	local function impact(where: Vector3, _onFighter: boolean?, _hold: number?)
		local look = p.CFrame.LookVector
		stop()
		local prev = FX.others
		FX.others = others
		local ok, err = pcall(puffBlast :: any, fakeCtx(nil, mine, where, look), where, D)
		FX.others = prev
		if not ok then
			report("puff impact", err)
		end
	end
	return impact, stop
end

-- ------------------------------------------------------------------ X: Rain Cloud (area r14 at aim, 5 hits)

-- The palm thrust at the sky calls a storm cloud over the aim: vapour streams up off the palm, the cloud's shadow
-- falls on the ground and the cloud boils up out of nothing, three cumulus side by side across the view, sunlit on
-- top and storm blue underneath; on the hit it lets go one heavy, straight downpour (real drops, rain rings, splash
-- crowns, rain-shaft haze), warm light flickers inside it on every hit, the ground goes dark and wet and puddles
-- spread; then the rain eases, the cloud thins and drifts apart and the wet ground dries.
local function rainCast(c: Ctx)
	local spec = c.spec
	local hitAt = spec.hitAt
	local A = ArtKit.center(c)
	local g = ArtKit.ground(c, A + UP * 3)
	local fwd = ArtKit.basis(c)
	local root = ArtKit.root(c)
	local dist = if root
		then Vector3.new(A.X - root.Position.X, 0, A.Z - root.Position.Z).Magnitude
		else 24
	local H = math.clamp(9 + dist * 0.18, 11, 15)
	local R = if spec.radius > 0 then spec.radius else 14
	local pl = ArtKit.pulses(spec)
	local lastHit = pl[#pl] or hitAt
	local rainEnd = lastHit + 0.75
	local life = rainEnd + 1.35
	local base = g.pos + UP * H
	local F = frameAt(base, fwd)
	local storm: { cloud: Cloud? } = { cloud = nil }
	at(c, 0, function()
		ArtKit.charge(c, { color = SKY, seconds = hitAt, strength = 0.6 })
	end)
	-- vapour rising off the raised palm to the sky over the aim
	hold(c, 0.02, hitAt + 0.25, function(skip)
		every(c, hitAt + 0.25 - skip, 0.028, function()
			local h = ArtKit.hand(c, "RightHand")
			if not seen(c, h) then
				return
			end
			local target = base + randomFlat() * rnd(0, 6)
			local d = target - h
			FX.emit(
				ArtKit.along(h + UP * 0.5, d),
				STREAM,
				{ count = 1, color = WHITE, scale = rnd(1.4, 2.3), speed = d.Magnitude / 0.5 }
			)
		end)
	end)
	-- the shadow falls first, darkest through the rain, then lifts
	hold(c, 0, life, function(skip)
		shadeOver(c, g, life, skip, function(e)
			local grow = smooth(e / 0.5)
			local lift = smooth((e - rainEnd) / 1.0)
			return R * (0.45 + 0.9 * grow), 0.88 - 0.58 * grow + 0.7 * lift
		end)
	end)
	-- the storm cloud boils up over the aim
	hold(c, 0.02, life, function(skip)
		local lumps: { Lump } = {}
		cumulus(lumps, {
			r = 7.2,
			t0 = 0,
			span = 0.42,
			bellies = 5,
			body = 7,
			towers = 3,
			tier2 = 1,
			belly = STORM,
			dark = STORM_DEEP,
			grey = 0.4,
		})
		cumulus(lumps, {
			r = 5.4,
			at = Vector3.new(10.2, -0.6, 1.6),
			t0 = 0.06,
			span = 0.4,
			bellies = 3,
			body = 5,
			towers = 2,
			belly = STORM,
			dark = STORM_DEEP,
			grey = 0.4,
		})
		cumulus(lumps, {
			r = 5.2,
			at = Vector3.new(-10, -0.3, -1.0),
			t0 = 0.1,
			span = 0.4,
			bellies = 3,
			body = 5,
			towers = 2,
			belly = STORM,
			dark = STORM_DEEP,
			grey = 0.4,
		})
		-- a storm underneath: the lower half darkens toward the deepest storm blue while it rains (the round 2 cloud
		-- stayed bright and sunny all through the rain)
		for _, L in lumps do
			if L.off.Y < 1.5 then
				L.dark = L.dark:Lerp(STORM_DARK, if L.off.Y < 0 then 0.75 else 0.4)
			end
		end
		storm.cloud = cloud(c, {
			frame = function(e)
				-- it sags as it lets go of the rain (a dip on the hit, easing back over half a second)
				local sag = math.clamp((e + 0.02 - hitAt) / 0.08, 0, 1)
					* (1 - smooth((e + 0.02 - hitAt - 0.08) / 0.5))
				return F + UP * (0.25 * math.sin(e * 1.3) - 0.9 * sag)
			end,
			lumps = lumps,
			life = life - 0.02,
			fade = 1.3,
			skip = skip,
			drift = 0.35,
			lift = 3,
			boil = 0.05,
			darken = function(e)
				return smooth((e - 0.15) / 0.5) * (1 - smooth((e - rainEnd) / 1.0))
			end,
			sheets = 0.07,
			sheetScale = 1.05,
			flicker = function(e)
				return if e > hitAt and e < rainEnd then 2.4 else 0
			end,
		})
	end)
	-- the downpour (one straight, heavy rain under the whole cloud), then the drips as it thins
	hold(c, hitAt, rainEnd - hitAt, function(skip)
		rain(c, {
			center = g.pos,
			radius = R * 0.9,
			top = H - 1.5,
			life = rainEnd - hitAt,
			rate = 360,
			ramp = 0.22,
			size = 0.78,
			ripples = 26,
			crowns = 3,
			shafts = 14,
			ignore = c.model,
		}, skip)
	end)
	hold(c, rainEnd - 0.1, 1.0, function(skip)
		rain(c, {
			center = g.pos,
			radius = R * 0.7,
			top = H - 1,
			life = 1.0,
			rate = 45,
			ramp = 0.3,
			size = 0.6,
			ripples = 6,
			ignore = c.model,
		}, skip)
	end)
	at(c, hitAt + 0.04, function()
		if seen(c, g.pos) then
			WaterFX.wet(g.pos, g.normal, R * 2.1, 7)
		end
	end)
	at(c, hitAt + 0.12, function()
		puddles(c, g.pos, R * 0.8, 8, 4.2, 0)
	end)
	hold(c, hitAt, rainEnd - hitAt, function(skip)
		every(c, rainEnd - hitAt - skip, 0.28, function()
			local cl = storm.cloud
			if cl and math.random() < 0.6 then
				innerBolt(c, cl)
			end
		end)
	end)
	for i, t in pl do
		at(c, t, function()
			local cl = storm.cloud
			if cl then
				cl.flash(if i == 1 then 3 else 1)
				innerBolt(c, cl)
			end
			if not seen(c, g.pos) then
				return
			end
			-- every hit, a heavier gust of rain
			local pts: { Vector3 } = {}
			for _ = 1, 10 do
				table.insert(
					pts,
					around(g.pos, math.sqrt(math.random()) * R * 0.8, math.random() * TAU)
						+ UP * (H - 1)
				)
			end
			WaterFX.drops({
				at = pts,
				dir = -UP,
				speed = 46,
				count = n(c, 30, g.pos, 10),
				size = 0.95,
				spread = 0.02,
				color = RAIN,
				ignore = c.model,
				life = 1,
			})
			if i == 1 then
				ArtKit.punch(c, g.pos, "skill", SKY)
				groundRing(c, g, 2, R * 1.05, 0.7, WHITE, 0.25)
			end
		end)
	end
	-- the rain's down-draught pushes a skirt of mist out along the ground from under the cloud
	at(c, hitAt + 0.08, function()
		rollSheets(c, g.pos, R * 0.45, 12, 16, 4.5)
	end)
	at(c, hitAt + 0.35, function()
		mistRing(c, g.pos, R * 0.85, 9, 6)
	end)
	at(c, hitAt + 0.95, function()
		mistRing(c, g.pos, R * 0.9, 7, 6.5)
	end)
end

-- ------------------------------------------------------------------ C: Cloud Wall (self, 4 s, 18 x 12, stops shots)

local EconomyConfig = require(ReplicatedStorage.Shared.EconomyConfig)

-- how far ahead of the caster the server stands a wall (combat.wallDistance)
local function wallDistance(): number
	local combat = (EconomyConfig :: any).combat
	return if type(combat) == "table" and type(combat.wallDistance) == "number"
		then combat.wallDistance
		else 6
end

-- Shots flying into a Cloud Wall puff into it (the server's wall stops them; this is how it looks): a shot that
-- enters the rampart's box gets a burst of cloud where it went in, a ring of vapour and a little flash.
local function swallow(c: Ctx, F: CFrame, W: number, H: number, life: number)
	if not seen(c, F.Position) or life <= 0.05 then
		return
	end
	local folder = FX.folder()
	local shots: { BasePart } = {}
	local done: { [BasePart]: boolean } = setmetatable({}, { __mode = "k" }) :: any
	for _, ch in folder:GetChildren() do
		if ch.Name == "EB_Shot" and ch:IsA("BasePart") then
			table.insert(shots, ch)
		end
	end
	local conn = folder.ChildAdded:Connect(function(ch)
		if ch.Name == "EB_Shot" and ch:IsA("BasePart") then
			table.insert(shots, ch)
		end
	end)
	FX.after(life + 0.1, function()
		conn:Disconnect()
	end)
	tick(c, life, function()
		local i = 1
		while i <= #shots do
			local s = shots[i]
			if s.Parent == nil or done[s] then
				table.remove(shots, i)
				continue
			end
			local lp = F:PointToObjectSpace(s.Position)
			if
				math.abs(lp.X) < W / 2 + 0.5
				and lp.Y > -0.5
				and lp.Y < H + 0.5
				and math.abs(lp.Z) < 2.6
			then
				done[s] = true
				table.remove(shots, i)
				local p = s.Position
				local face = unit(-s.CFrame.LookVector, -F.LookVector)
				burst(c, p, {
					count = 4,
					size = 2.8,
					reach = 3.2,
					life = 1.1,
					dir = face,
					bias = 0.6,
					up = 0.2,
					sheets = 6,
					sheetScale = 4.5,
					speed = 14,
				})
				faceRing(c, p + face * 0.8, 1, 5, 0.32, { t0 = 0.1 })
				flash(c, p, 2.6, 0.12, false)
				continue
			end
			i += 1
		end
	end)
end

-- Palms down, the arms sweep up: vapour seeps out of the ground along the wall's foot, then on the hit a rampart of
-- churning cumulus heaves up row by row where the server stands the wall (18 wide, 12 tall), billows thrown up its
-- face, its foot's air rolling out both ways; it churns and steams off its crest for its four seconds, swallowing
-- shots in puffs of cloud, then lets go: the lumps drift apart and thin and mist settles at its foot.
local function wallCast(c: Ctx)
	local spec = c.spec
	local hitAt = spec.hitAt
	local life = ArtKit.ride(spec)
	local raw: any = spec.raw
	local W = if type(raw) == "table" and type(raw.wallWidth) == "number" then raw.wallWidth else 18
	local H = if type(raw) == "table" and type(raw.wallHeight) == "number"
		then raw.wallHeight
		else 12
	local dist = wallDistance()
	local function place(): (Ground?, CFrame?)
		local r = ArtKit.root(c)
		if not r then
			return nil, nil
		end
		local fwd = ArtKit.basis(c)
		local g = ArtKit.ground(c, r.Position + fwd * dist + UP * 2)
		return g, frameAt(g.pos, fwd)
	end
	local g0, F0 = place()
	if not (g0 and F0) then
		return
	end
	local wall: { frame: CFrame } = { frame = F0 }
	at(c, 0, function()
		ArtKit.charge(c, { color = SKY, seconds = hitAt, strength = 0.55 })
	end)
	-- vapour seeping up out of the ground along the foot, mist gathering there
	hold(c, 0.02, hitAt, function(skip)
		every(c, hitAt - skip, 0.022, function()
			local p = F0:PointToWorldSpace(Vector3.new(rnd(-0.5, 0.5) * W, 0.4, rnd(-0.6, 0.6)))
			if not seen(c, p) then
				return
			end
			FX.emit(
				ArtKit.along(p, UP),
				STREAM,
				{ count = 1, color = WHITE, scale = rnd(2.4, 3.8), speed = rnd(4, 8) }
			)
		end)
	end)
	at(c, 0.05, function()
		for k = -2, 2 do
			local p = F0:PointToWorldSpace(Vector3.new(k * W * 0.2, 0.5, 0))
			if seen(c, p) then
				FX.emit(CFrame.new(p), MIST, { count = 1, color = WHITE, scale = 5.5 })
			end
		end
	end)
	-- the rampart, standing its seconds where the server put it
	hold(c, hitAt - 0.06, life + 0.5, function(skip)
		local g, F = place()
		if not (g and F) then
			return
		end
		wall.frame = F
		local wallLife = life + 0.48
		cloud(c, {
			frame = function(_e)
				return F
			end,
			lumps = bankLumps(W, H, 0, 0.3),
			life = wallLife,
			fade = 0.55,
			skip = skip,
			drift = 0.25,
			lift = 3.5,
			boil = 0.06,
			sheets = 0.075,
			sheetScale = 1.0,
		})
		-- vapour curling up off the crest all its life
		if wallLife - 0.6 - skip > 0.1 then
			every(c, wallLife - 0.6 - skip, 0.12, function()
				local p = F:PointToWorldSpace(
					Vector3.new(rnd(-0.45, 0.45) * W, H * rnd(0.85, 1.0), rnd(-0.4, 0.6))
				)
				if seen(c, p) then
					FX.emit(
						ArtKit.along(p, UP),
						PUFF,
						{ count = 1, color = WHITE, scale = rnd(3.2, 4.6), speed = rnd(2, 4) }
					)
				end
			end)
		end
		swallow(c, F, W, H, wallLife - 0.3 - skip)
	end)
	-- the heave
	at(c, hitAt, function()
		local F = wall.frame
		if not seen(c, F.Position) then
			return
		end
		for k = 0, 8 do
			local p = F:PointToWorldSpace(Vector3.new((k / 8 - 0.5) * W, 1.2, 0.6))
			FX.emit(
				ArtKit.along(p, UP),
				PUFF,
				{ count = 1, color = WHITE, scale = rnd(4.5, 6), speed = rnd(16, 24) }
			)
		end
		for k = -1, 1, 2 do
			local p = F:PointToWorldSpace(Vector3.new(k * W * 0.5, 1, 0))
			FX.emit(
				ArtKit.along(p, F.RightVector * k + UP * 0.05),
				ROLL,
				{ count = n(c, 3, p, 1), color = WHITE, scale = 5, speed = 22 }
			)
		end
		for k = -2, 2 do
			local p = F:PointToWorldSpace(Vector3.new(k * W * 0.2, 1, 1.5))
			FX.emit(
				ArtKit.along(p, -F.LookVector + UP * 0.05),
				ROLL,
				{ count = 1, color = WHITE, scale = 4.2, speed = 14 }
			)
		end
		local g = ArtKit.ground(c, F.Position + UP * 2)
		groundRing(c, g, 2, W * 0.75, 0.55, WHITE, 0.3)
		ArtKit.punch(c, F.Position + UP * 4, "skill", WHITE)
	end)
	at(c, hitAt + 0.16, function()
		local F = wall.frame
		for k = 0, 5 do
			local p = F:PointToWorldSpace(Vector3.new((k / 5 - 0.5) * W * 0.9, H * 0.95, 0))
			if seen(c, p) then
				FX.emit(
					ArtKit.along(p, UP),
					PUFF,
					{ count = 1, color = WHITE, scale = rnd(3.5, 5), speed = rnd(10, 16) }
				)
			end
		end
	end)
	-- it lets go
	at(c, hitAt + life - 0.1, function()
		local F = wall.frame
		for k = -2, 2 do
			local p = F:PointToWorldSpace(Vector3.new(k * W * 0.2, H * 0.5, 0))
			if seen(c, p) then
				FX.emit(
					CFrame.new(p),
					PUFF_ALL,
					{ count = n(c, 2, p, 1), color = WHITE, scale = 5.5, speed = 6 }
				)
			end
			local q = F:PointToWorldSpace(Vector3.new(k * W * 0.2, 0.5, 0))
			if seen(c, q) then
				FX.emit(CFrame.new(q), MIST, { count = 1, color = WHITE, scale = 6 })
			end
		end
	end)
end

-- The colour of the ground's own dust (its colour a little lighter and warmer; spray over water).
local function dustOf(g: Ground): Color3
	if g.material == Enum.Material.Glass or g.material == Enum.Material.Water then
		return VAPOR
	end
	return g.color:Lerp(Color3.fromRGB(255, 240, 214), 0.28)
end

-- ------------------------------------------------------------------ V: Cumulus Crash (area r18 at aim, delay 0.4)

-- The signature. Palms held high: the sky gathers over the aim (wisps streaming in from all round, vapour rising off
-- the hands), the cloud's shadow falls and darkens on the ground, and a gigantic cumulus billows up tier by tier,
-- held low enough to stay in frame from behind: towering sunlit crowns with gold edges over a belly going storm blue,
-- warm light flickering inside it as it swells, the world dimming under it. The hands slam down on the hit: it
-- lurches up and drops onto the aim like a hammer (its crown trailing), crushing the air under it; on the landing a
-- white-hot flash, impact frames, a Glass shockwave dome, rings racing out, a ring of rolling cloud tumbling out over
-- the ground, the cloud pancaking into a bank, its water dumped in crowns and drops. On the second hit it heaves back
-- up into a sunlit tower that drizzles; the bank lies on the ground and thins, mist rolls over the soaked ground and
-- the sun comes back out.
local function crashCast(c: Ctx)
	local spec = c.spec
	local hitAt = spec.hitAt
	local land = hitAt + (spec.delay or 0)
	local pl = ArtKit.pulses(spec)
	local second = pl[2] or (land + 0.2)
	local A = ArtKit.center(c)
	local g = ArtKit.ground(c, A + UP * 3)
	local fwd = ArtKit.basis(c)
	local root = ArtKit.root(c)
	local dist = if root
		then Vector3.new(A.X - root.Position.X, 0, A.Z - root.Position.Z).Magnitude
		else 24
	local R = if spec.radius > 0 then spec.radius else 18
	-- held low enough to stay in frame from the camera behind (its crown may tower past the top of the frame)
	local H = math.clamp(6.5 + dist * 0.24, 10.5, 16)
	local back = math.min(4, dist * 0.15)
	local F0 = g.pos + UP * H - fwd * back
	local landY = 3.4
	local life = land + 4.6
	local lurch = hitAt + 0.07
	local top = F0 + UP * (0.7 + 0.35 * math.sin(hitAt * 2.2))
	local function centre(e: number): Vector3
		if e < hitAt then
			return F0 + UP * (0.35 * math.sin(e * 2.2) + 0.7 * smooth(e / hitAt))
		end
		if e < lurch then
			return top + UP * 1.8 * smooth((e - hitAt) / 0.07)
		end
		local to = g.pos + UP * landY
		if e < land then
			local k = (e - lurch) / math.max(land - lurch, 0.05)
			local from = top + UP * 1.8
			local h = smooth(k)
			return Vector3.new(
				from.X + (to.X - from.X) * h,
				from.Y + (to.Y - from.Y) * k ^ 2.3,
				from.Z + (to.Z - from.Z) * h
			)
		end
		return to
	end
	local crash: { cloud: Cloud? } = { cloud = nil }
	at(c, 0, function()
		ArtKit.dim(c, DIM, land, 0.55)
		ArtKit.charge(c, { color = SKY, seconds = hitAt, strength = 1 })
	end)
	-- the sky gathers: wisps of cloud streaming in from all round, high over the aim
	hold(c, 0, hitAt * 0.8, function(skip)
		every(c, hitAt * 0.8 - skip, 0.028, function()
			if not seen(c, F0) then
				return
			end
			local from = around(F0, rnd(20, 28), math.random() * TAU) + UP * rnd(-4, 5)
			local d = (F0 + UP * rnd(-1, 3)) - from
			FX.emit(
				ArtKit.along(from, d),
				STREAM,
				{ count = 1, color = WHITE, scale = rnd(4, 6.5), speed = d.Magnitude / 0.55 }
			)
		end)
	end)
	-- vapour wraps the caster and rises off the body, rings of it gathering at the feet
	hold(c, 0, hitAt, function(skip)
		every(c, hitAt - skip, 0.075, function(e)
			local r = ArtKit.root(c)
			if not r or not seen(c, r.Position) then
				return
			end
			local a = (e + skip) * 7 + math.random() * 0.8
			local p = r.Position + Vector3.new(math.cos(a) * 2.3, rnd(-2.6, 1.5), math.sin(a) * 2.3)
			FX.emit(
				ArtKit.along(p, UP + Vector3.new(-math.sin(a), 0, math.cos(a)) * 0.6),
				STREAM,
				{ count = 1, color = WHITE, scale = rnd(1.1, 1.7), speed = rnd(4, 7) }
			)
		end)
	end)
	for k, t in { 0.12, 0.45, 0.78 } do
		at(c, t, function()
			local r = ArtKit.root(c)
			if not r then
				return
			end
			local feet = ArtKit.ground(c, r.Position)
			groundRing(c, feet, 6 - k, 0.8, 0.32, SKY, 0.35)
		end)
	end
	-- vapour rising off the raised hands into it
	hold(c, 0.05, hitAt - 0.15, function(skip)
		every(c, hitAt - 0.15 - skip, 0.04, function()
			local h = ArtKit.hands(c)
			if not seen(c, h) then
				return
			end
			local d = (F0 + randomFlat() * 4) - h
			FX.emit(
				ArtKit.along(h + UP * 0.5, d),
				STREAM,
				{ count = 1, color = WHITE, scale = rnd(1.6, 2.6), speed = d.Magnitude / 0.55 }
			)
		end)
	end)
	-- its shadow: growing and darkening on the aim, darkest as it falls, gone once it lands
	hold(c, 0.05, land + 0.7, function(skip)
		shadeOver(c, g, land + 0.65, skip, function(e0)
			local e = e0 + 0.05
			local grow = smooth(e / hitAt)
			local fall = smooth((e - lurch) / math.max(land - lurch, 0.05))
			local gone = smooth((e - land) / 0.55)
			return R * (0.6 + 0.8 * grow + 0.25 * fall) * (1 + 0.3 * gone),
				0.85 - 0.5 * grow - 0.25 * fall + 0.9 * gone
		end)
	end)
	-- the cumulus: five clusters across and through the view, one cloud
	hold(c, 0.1, life - 0.1, function(skip)
		local lumps: { Lump } = {}
		cumulus(lumps, {
			r = 9,
			t0 = 0,
			span = 0.72,
			bellies = 5,
			body = 8,
			towers = 4,
			tier2 = 3,
			belly = BELLY,
			dark = STORM_DEEP,
			grey = 0.3,
			rise = 1.2,
		})
		cumulus(lumps, {
			r = 6.6,
			at = Vector3.new(14, -1.2, 2.2),
			t0 = 0.08,
			span = 0.62,
			bellies = 3,
			body = 6,
			towers = 2,
			tier2 = 1,
			belly = BELLY,
			dark = STORM_DEEP,
			rise = 1.2,
		})
		cumulus(lumps, {
			r = 6.2,
			at = Vector3.new(-13.5, -0.8, -1.6),
			t0 = 0.12,
			span = 0.62,
			bellies = 3,
			body = 6,
			towers = 2,
			tier2 = 1,
			belly = BELLY,
			dark = STORM_DEEP,
			rise = 1.2,
		})
		cumulus(lumps, {
			r = 5.2,
			at = Vector3.new(3, -2.6, 7.5),
			t0 = 0.2,
			span = 0.5,
			bellies = 3,
			body = 5,
			towers = 2,
			belly = BELLY,
			dark = STORM_DEEP,
		})
		cumulus(lumps, {
			r = 6.8,
			at = Vector3.new(-3, 2.5, -7),
			t0 = 0.3,
			span = 0.5,
			bellies = 2,
			body = 5,
			towers = 3,
			tier2 = 2,
			belly = BELLY,
			dark = STORM_DEEP,
		})
		for _, L in lumps do
			L.lag = 0.055 * math.clamp((L.off.Y + 3) / 14, 0, 1.3)
		end
		crash.cloud = cloud(c, {
			frame = function(e)
				return frameAt(centre(e + 0.1), fwd)
			end,
			lumps = lumps,
			life = life - 0.1,
			fade = 2.2,
			skip = skip,
			drift = 0.4,
			lift = 2,
			boil = 0.05,
			darken = function(e)
				local t = e + 0.1
				return smooth((t - 0.5) / 0.45) * (1 - smooth((t - land) / 0.8))
			end,
			swell = function(e)
				return 1 + 0.07 * smooth((e + 0.1 - 0.5) / 0.5)
			end,
			squash = function(e)
				local t = e + 0.1
				if t < lurch then
					return Vector3.one
				elseif t < land then
					local k = (t - lurch) / math.max(land - lurch, 0.05)
					return Vector3.new(1 - 0.06 * k, 1 + 0.16 * k, 1 - 0.06 * k)
				end
				local k = smooth((t - land) / 0.4)
				return Vector3.new(1, 1.16 - 0.62 * k, 1)
			end,
			spread = function(e)
				return 1 + 0.95 * smooth((e + 0.1 - land) / 0.5)
			end,
			spreadZ = 0.35,
			sheets = 0.045,
			sheetScale = 1.1,
			flicker = function(e)
				local t = e + 0.1
				return if t > 0.55 and t < land then 2 + 6 * (t - 0.55) else 0
			end,
		})
	end)
	-- the weight: the air under it drawn in toward the aim along the ground
	hold(c, 0.6, hitAt - 0.6, function(skip)
		every(c, hitAt - 0.6 - skip, 0.05, function()
			if not seen(c, g.pos) then
				return
			end
			local from = around(g.pos, rnd(16, 22), math.random() * TAU) + UP
			local d = unit(g.pos - from, fwd)
			FX.emit(
				ArtKit.along(from, d + UP * 0.05),
				ROLL,
				{ count = 1, color = WHITE, scale = rnd(3.5, 5), speed = 18 }
			)
		end)
	end)
	hold(c, 0.6, hitAt - 0.6, function(skip)
		every(c, hitAt - 0.6 - skip, 0.16, function()
			local cl = crash.cloud
			if cl and math.random() < 0.7 then
				innerBolt(c, cl)
			end
		end)
	end)
	-- the hands slam down: light bursts inside it and a ring of pressure blows off its belly as it lets go
	at(c, hitAt, function()
		local cl = crash.cloud
		if cl then
			cl.flash(5)
			for _ = 1, 3 do
				innerBolt(c, cl)
			end
		end
		thinRing(c, top - UP * 3.5, -UP, 4, 12, 0.4, { t0 = 0.1 })
		ArtKit.punch(c, top, "skill", WHITE)
	end)
	-- the fall: wisps torn off its crown hang in the air behind it
	hold(c, lurch, land - lurch, function(skip)
		every(c, land - lurch - skip, 0.02, function()
			local cl = crash.cloud
			if not cl then
				return
			end
			local p = cl.spot()
			if seen(c, p) then
				FX.emit(
					CFrame.new(p + UP * 2),
					STREAM,
					{ count = 1, color = WHITE, scale = rnd(4, 6.5), speed = 1 }
				)
			end
		end)
	end)
	-- the air under it crushed: a Glass dome squeezed out, the ground blowing out from under it
	at(c, land - 0.16, function()
		dome(c, g.pos, 5, 13, 0.18, 0.45, 0.74)
		rollSheets(c, g.pos, 3, 12, 30, 4)
	end)
	-- the downdraft arrives a beat before the cloud does: the ground's dust starts lifting round the aim
	at(c, land - 0.07, function()
		if not seen(c, g.pos) then
			return
		end
		local col = dustOf(g)
		for i = 1, n(c, 12, g.pos, 5) do
			local a = i / 12 * TAU + rnd(-0.2, 0.2)
			local out = Vector3.new(math.cos(a), 0, math.sin(a))
			FX.emit(
				ArtKit.along(g.pos + out * 4 + UP * 0.8, out + UP * 0.12),
				DUST_LOW,
				{ count = 1, color = col, scale = rnd(4, 5.5), speed = 30 }
			)
		end
	end)
	-- the crash (the first hit): the hammer lands
	at(c, land, function()
		if not seen(c, g.pos) then
			return
		end
		local p = g.pos + UP * 3
		local toCaster = if root
			then Vector3.new(root.Position.X - g.pos.X, 0, root.Position.Z - g.pos.Z)
			else -fwd * dist
		-- how far a thing thrown out along `out` may go (stopping short of the caster, who'd be buried)
		local function reach(out: Vector3, want: number): number
			if toCaster.Magnitude > 1 and out:Dot(toCaster.Unit) > 0.64 then
				return math.min(want, math.max(4, toCaster.Magnitude - 7))
			end
			return want
		end
		-- the camera slammed: the ultimate punch, and for the caster a harder shake and kick on top
		ArtKit.punch(c, g.pos, "ultimate", WHITE)
		if c.mine then
			FX.shake(3.2)
			FX.fovKick(20, 0.03, 0.55)
		end
		ArtKit.bloom(1.7, 0.03, 0.14, 0.75)
		-- the white-out: a blinding white core blooming out fast inside glowing vapour, a light flooding the ground
		flash(c, p + UP, 18, 0.3, true, 0.7)
		FX.mesh("ball", {
			cf = CFrame.new(p + UP * 1.5),
			size = Vector3.one * 8,
			toSize = Vector3.one * 30,
			color = WHITE,
			toColor = GLOW,
			t = 0,
			toT = 1,
			fadeAt = 0.25,
			life = 0.34,
			ease = "expo",
		})
		FX.mesh("ball", {
			cf = CFrame.new(p + UP * 2),
			size = Vector3.one * 14,
			toSize = Vector3.one * 46,
			color = WHITE,
			toColor = VAPOR,
			t = 0.5,
			toT = 1,
			fadeAt = 0.2,
			life = 0.5,
			ease = "expo",
		})
		local cam = workspace.CurrentCamera
		local f = if c.mine
			then 1
			elseif cam then math.clamp(
				1 - ((cam.CFrame.Position - g.pos).Magnitude - 30) / 90,
				0,
				1
			)
			else 0
		if f > 0.05 then
			FX.flash(WHITE, (if FX.settings.reducedFlashing then 0.2 else 0.45) * f, 0.45)
		end
		-- real volume: the cloud's mass blown out low along the ground and up in a plume, soft vapour round it
		local piece = kit("ak_cloud", "orb")
		for i = 1, n(c, 14, p, 6) do
			local a = i / 14 * TAU + rnd(-0.15, 0.15)
			local out = Vector3.new(math.cos(a), 0, math.sin(a))
			local s = rnd(6.5, 9)
			local far = reach(out, rnd(16, 22))
			local yaw = math.random() * TAU
			FX.mesh(piece, {
				cf = CFrame.new(p + out * 2) * CFrame.Angles(0, yaw, 0),
				toCF = CFrame.new(g.pos + out * far + UP * s * 0.35)
					* CFrame.Angles(0, yaw + 0.8, 0),
				size = Vector3.new(s, s * 0.7, s) * 0.35,
				toSize = Vector3.new(s, s * 0.7, s) * 1.2,
				color = if i % 3 == 0 then SKY_GREY else CUMULUS,
				toColor = SKY_GREY,
				material = PLASTIC,
				t = 0,
				toT = 1,
				fadeAt = 0.5,
				life = rnd(1.4, 1.8),
				ease = "expo",
			})
		end
		burst(c, p, {
			count = 8,
			size = 7,
			reach = 14,
			life = 2.2,
			up = 1.0,
			sheets = 18,
			sheetScale = 14,
			speed = 60,
		})
		-- the downdraft blasts the ground's own dust and sand out across the floor, racing past the hit radius and
		-- rolling up, a low front hugging the ground ahead of it, clods of the ground thrown out
		local col = dustOf(g)
		for i = 1, n(c, 22, g.pos, 8) do
			local a = i / 22 * TAU + rnd(-0.1, 0.1)
			local out = Vector3.new(math.cos(a), 0, math.sin(a))
			local go = reach(out, R * 1.9) - 5
			FX.emit(
				ArtKit.along(g.pos + out * 5 + UP * 1.2, out + UP * 0.1),
				DUST_BLAST,
				{ count = 1, color = col, scale = rnd(9, 12), speed = math.max(8, go) * 2.2 }
			)
		end
		for i = 1, n(c, 14, g.pos, 5) do
			local a = (i + 0.5) / 14 * TAU
			local out = Vector3.new(math.cos(a), 0, math.sin(a))
			local go = reach(out, R * 1.2) - 3
			FX.emit(
				ArtKit.along(g.pos + out * 3 + UP * 1.8, out + UP * 0.25),
				DUST_BLAST,
				{ count = 1, color = col, scale = rnd(7, 9.5), speed = math.max(6, go) * 2.2 }
			)
		end
		for i = 1, n(c, 18, g.pos, 6) do
			local a = (i + 0.25) / 18 * TAU
			local out = Vector3.new(math.cos(a), 0, math.sin(a))
			local go = reach(out, R * 2.1) - 6
			FX.emit(
				ArtKit.along(g.pos + out * 6 + UP * 0.6, out + UP * 0.03),
				DUST_LOW,
				{ count = 1, color = col, scale = rnd(5, 6.5), speed = math.max(8, go) * 2.6 }
			)
		end
		local pts: { Vector3 } = {}
		for i = 1, 8 do
			table.insert(pts, around(g.pos, rnd(3, 7), i / 8 * TAU) + UP * 0.6)
		end
		WaterFX.rocks({
			at = pts,
			dir = UP,
			speed = 42,
			count = n(c, 22, g.pos, 8),
			size = 0.6,
			spread = 0.9,
			color = g.color,
			material = if g.material == Enum.Material.Glass then nil else g.material,
			ignore = c.model,
			rest = 0.6,
			minor = true,
		})
		-- the pressure wave you can see: a bright white shell, a Glass dome trailing it, a shock band standing on
		-- the ground racing out, strong rings (all stopping short of the camera)
		local wave = math.min(R * 1.6, dist + 1)
		FX.mesh(kit("ak_dome", "dome"), {
			cf = CFrame.new(g.pos + UP * 4 * 0.25),
			toCF = CFrame.new(g.pos + UP * wave * 0.25),
			size = Vector3.new(8, 2, 8),
			toSize = Vector3.new(wave * 2, wave * 0.5, wave * 2),
			color = WHITE,
			toColor = VAPOR,
			material = NEON,
			t = 0.45,
			toT = 1,
			fadeAt = 0.2,
			life = 0.38,
			ease = "expo",
		})
		dome(c, g.pos, 3, math.min(R * 1.4, dist - 1), 0.48, 0.5, 0.55)
		local band = math.min(R * 1.7, dist - 2)
		FX.mesh("shock", {
			cf = CFrame.new(g.pos + UP * 1.4),
			size = Vector3.new(6, 2.8, 6),
			toSize = Vector3.new(band * 2, 1.2, band * 2),
			color = WHITE,
			toColor = VAPOR,
			material = NEON,
			t = 0.1,
			toT = 1,
			fadeAt = 0.3,
			life = 0.48,
			ease = "expo",
		})
		groundRing(c, g, 3, R * 2.4, 1.0, WHITE, 0)
		groundRing(c, g, 2, R * 1.8, 0.85, WHITE, 0.05, 0.1)
		groundRing(c, g, 2, R * 1.6, 0.8, GOLD, 0.1, 0.03)
		groundRing(c, g, 1, R * 1.1, 1.2, STORM, 0.2, 0.06)
		-- the ring of rolling cloud and the white vapour rolled out low over the ground
		rollRing(c, g.pos, 6, R * 1.65, 18, 5.6, 2.6, nil, if root then root.Position else nil)
		rollSheets(c, g.pos, 5, 20, 62, 6)
		-- the gold lightning inside it discharges as it hits: short warm arcs out of the cloud to the ground round it
		local cl = crash.cloud
		if cl then
			cl.flash(8)
			for k = 0, 5 do
				FX.after(k * 0.035, function()
					local from = cl.spot()
					local a = math.random() * TAU
					local to = around(g.pos, rnd(6, 15), a) + UP * 0.2
					ArtKit.bolt(c, from, to, {
						width = 0.3,
						color = GOLD,
						life = 0.3,
						jag = 0.2,
						branches = 2,
						flicker = 3,
					})
				end)
			end
		end
		-- the cloud's water hurled out: drops up and outward all round, splash crowns round the impact, soaked ground
		WaterFX.drops({
			at = p,
			dir = UP,
			speed = 42,
			count = n(c, 28, p, 10),
			size = 0.6,
			spread = 0.85,
			color = RAIN,
			ignore = c.model,
			life = 1.5,
		})
		for k = 1, 6 do
			local a = k / 6 * TAU
			local out = Vector3.new(math.cos(a), 0, math.sin(a))
			WaterFX.drops({
				at = p + out * 3,
				dir = out + UP * 0.45,
				speed = 52,
				count = n(c, 8, p, 3),
				size = 0.65,
				spread = 0.35,
				color = RAIN,
				ignore = c.model,
				life = 1.4,
			})
		end
		for k = 1, 5 do
			local q = around(g.pos, rnd(4, 9), k / 5 * TAU + rnd(-0.3, 0.3))
			local gg = FX.ground(q + UP * 3, nil)
			if gg.hit then
				WaterFX.crown(gg.pos, gg.normal, rnd(4, 5.5), RAIN, 1.1)
			end
		end
		WaterFX.wet(g.pos, g.normal, R * 2.3, 8)
	end)
	at(c, land + 0.25, function()
		puddles(c, g.pos, R * 0.85, 10, 5, 0)
	end)
	-- the rebound (the second hit): it heaves back up into a sunlit tower, a second ring of pressure races out
	at(c, second, function()
		if not seen(c, g.pos) then
			return
		end
		ArtKit.punch(c, g.pos, "heavy", WHITE)
		flash(c, g.pos + UP * 4, 9, 0.2, false)
		groundRing(c, g, 2, R * 1.7, 0.75, WHITE, 0.1)
		dome(c, g.pos, 3, R * 1.15, 0.28, 0.6, 0.84)
		rollRing(c, g.pos, 4, R * 1.05, 12, 4.4, 2.0, nil, if root then root.Position else nil)
	end)
	hold(c, second, 4.2, function(skip)
		local lumps: { Lump } = {}
		cumulus(lumps, {
			r = 6,
			at = Vector3.new(0, 5, 0),
			t0 = 0,
			span = 0.75,
			bellies = 3,
			body = 6,
			towers = 4,
			tier2 = 3,
			belly = SKY_GREY,
			dark = BELLY,
			grey = 0.2,
			rise = 2.2,
		})
		cloud(c, {
			frame = function(e)
				return frameAt(g.pos + UP * (1.5 + 3.5 * smooth(e / 1.2) + 0.6 * e), fwd)
			end,
			lumps = lumps,
			life = 4.2,
			fade = 2.0,
			skip = skip,
			drift = 0.5,
			lift = 3,
			boil = 0.05,
			sheets = 0.08,
			sheetScale = 1.0,
		})
	end)
	-- drizzle out of the tower, mist over the soaked ground, the sun coming back out
	hold(c, second + 0.3, 2.0, function(skip)
		rain(c, {
			center = g.pos,
			radius = 7,
			top = 8,
			life = 2.0,
			rate = 80,
			ramp = 0.4,
			size = 0.6,
			ripples = 10,
			ignore = c.model,
		}, skip)
	end)
	for k, t in { land + 0.35, land + 0.95, land + 1.6, land + 2.4 } do
		at(c, t, function()
			mistRing(c, g.pos, R * (0.8 + 0.15 * k), 10, 7)
		end)
	end
	at(c, land + 0.7, function()
		if seen(c, g.pos) then
			FX.mesh("decal", {
				tex = "glow",
				cf = FX.onGround(g, 0) + g.normal * 0.05,
				size = Vector3.new(R * 2.2, 0.05, R * 2.2),
				toSize = Vector3.new(R * 3, 0.05, R * 3),
				color = GOLD,
				glow = 1.3,
				t = 0.78,
				toT = 1,
				fadeAt = 0.4,
				life = 2.8,
				ease = "out",
			})
		end
	end)
end

-- ------------------------------------------------------------------ F: Cloud Ride (flight 6 s at 1.3x)

-- A crouch and a spring: a nimbus boils up round the feet, a puff of cloud bursts off the ground on the spring and the
-- nimbus carries the rider for the six seconds (flying low it sits on the ground round the feet), bobbing, sunlit on
-- top and pale blue underneath; moving, it leaves a thick trail of cloud hanging in the air behind it, chunks and
-- wisps peeling off; at the end it puffs apart.
local function rideCast(c: Ctx)
	local spec = c.spec
	local hitAt = spec.hitAt
	local secs = ArtKit.ride(spec)
	local endT = hitAt + secs
	-- where the nimbus sits at cast time t: under the feet, never sunk into the ground
	local function seat(t: number): CFrame?
		local r = ArtKit.root(c)
		if not r then
			return nil
		end
		local look = ArtKit.flat(r.CFrame.LookVector)
		local y = r.Position.Y - 3.0 - 0.6
		local g = FX.ground(r.Position, c.model, 14)
		if g.hit then
			y = math.max(y, g.pos.Y + 0.45)
		end
		local bob = if t > hitAt then 0.2 * math.sin((t - hitAt) * 3.1) else 0
		return frameAt(Vector3.new(r.Position.X, y + bob, r.Position.Z), look)
	end
	hold(c, 0.02, endT + 0.43, function(skip)
		cloud(c, {
			frame = function(e)
				return seat(e + 0.02)
			end,
			lumps = nimbusLumps(0, 0.26),
			life = endT + 0.41,
			fade = 0.42,
			skip = skip,
			drift = 0.7,
			lift = 0.8,
			boil = 0.06,
			squash = function(_e)
				return Vector3.new(1.12, 0.78, 1.12)
			end,
			sheets = 0.08,
			sheetScale = 0.85,
		})
	end)
	at(c, 0.03, function()
		local r = ArtKit.root(c)
		if not r then
			return
		end
		local g = ArtKit.ground(c, r.Position)
		groundRing(c, g, 0.5, 3.5, 0.3, WHITE, 0.35)
		mistRing(c, g.pos, 2, 5, 3)
	end)
	at(c, hitAt, function()
		local r = ArtKit.root(c)
		if not r then
			return
		end
		local g = ArtKit.ground(c, r.Position)
		if not seen(c, g.pos) then
			return
		end
		groundRing(c, g, 1, 9, 0.5, WHITE, 0.1)
		rollSheets(c, g.pos, 1.5, 10, 26, 3.6)
		thinRing(c, g.pos + UP * 0.8, UP, 1.2, 5.5, 0.32, { t0 = 0.15 })
		burst(c, g.pos + UP, {
			count = 4,
			size = 2.6,
			reach = 3.5,
			life = 0.9,
			up = 0.1,
			sheets = 6,
			sheetScale = 4,
			speed = 14,
		})
		ArtKit.punch(c, g.pos, "light")
	end)
	-- the trail
	hold(c, hitAt, secs, function(skip)
		local st = { last = Vector3.zero, init = false, lastE = 0, sheet = 0, chunk = 0, wisp = 0 }
		local piece = kit("ak_cloud", "orb")
		tick(c, secs - skip, function(e)
			local cf = seat(hitAt + skip + e)
			if not cf then
				return
			end
			local pos = cf.Position
			local dt = math.max(e - st.lastE, 1 / 240)
			st.lastE = e
			if not st.init then
				st.init = true
				st.last = pos
			end
			local v = pos - st.last
			st.last = pos
			if not seen(c, pos) then
				return
			end
			local speed = v.Magnitude / dt
			local q = math.max(FX.quality(), 0.35)
			if speed > 4 then
				local back = unit(-v, -cf.LookVector)
				if e >= st.sheet then
					st.sheet = e + 0.03 / q
					FX.emit(
						CFrame.new(pos + back * 2.8 + randomUnit() * 0.8),
						SHEET,
						{ count = 1, color = WHITE, scale = rnd(3.2, 4.6) }
					)
				end
				if e >= st.chunk then
					st.chunk = e + 0.09 / q
					local s = rnd(1.2, 1.9)
					local p0 = pos + back * 2.6 + randomUnit() * 0.8
					local yaw = math.random() * TAU
					FX.mesh(piece, {
						cf = CFrame.new(p0) * CFrame.Angles(0, yaw, 0),
						toCF = CFrame.new(p0 + randomUnit() * 1.2 + UP * 0.6)
							* CFrame.Angles(0, yaw + 0.5, 0),
						size = Vector3.new(s, s * 0.7, s),
						toSize = Vector3.new(s, s * 0.7, s) * 1.5,
						color = CUMULUS,
						toColor = SKY_GREY,
						material = PLASTIC,
						t = 0.05,
						toT = 1,
						fadeAt = 0.4,
						life = rnd(0.8, 1.1),
						ease = "out",
					})
				end
				if e >= st.wisp then
					st.wisp = e + 0.06 / q
					local side = cf.RightVector * (if math.random() < 0.5 then -1 else 1) * 2.6
					FX.emit(
						ArtKit.along(pos + side - back * 1.5, back),
						STREAM,
						{ count = 1, color = WHITE, scale = 1.6, speed = math.min(speed * 0.4, 14) }
					)
				end
			elseif e >= st.sheet then
				st.sheet = e + 0.22 / q
				FX.emit(
					CFrame.new(pos + randomFlat() * rnd(1.5, 3) + UP * 0.3),
					SHEET,
					{ count = 1, color = WHITE, scale = rnd(2.4, 3.2) }
				)
			end
		end)
	end)
	at(c, endT, function()
		local cf = seat(endT)
		if cf then
			burst(c, cf.Position, {
				count = 4,
				size = 2.4,
				reach = 3,
				life = 0.9,
				up = 0.2,
				sheets = 7,
				sheetScale = 3.8,
				speed = 10,
			})
		end
	end)
end

-- ------------------------------------------------------------------ M1 (Air_M1_1..4: left, right, both palms, kick)

local M1 = {
	{ parts = { "LeftHand" }, from = 1 / 30, side = -1, up = 1.5 },
	{ parts = { "RightHand" }, from = 1 / 30, side = 1, up = 1.5 },
	{ parts = { "LeftHand", "RightHand" }, from = 1.5 / 30, side = 0, up = 2.6 },
	{ parts = { "RightFoot" }, from = 3 / 30, side = 1, up = 0.5 },
}

-- A vapour trail on a striking limb: little lumps of cloud dropped along its whole path (each swelling and thinning)
-- with soft wisps between them.
local function limbTrail(c: Ctx, part: BasePart, life: number, size: number)
	local last = part.Position
	local piece = kit("ak_cloud", "orb")
	every(c, life, 0.018, function()
		if not part.Parent then
			return
		end
		local p = part.Position
		local v = p - last
		last = p
		if v.Magnitude < 0.08 or not seen(c, p) then
			return
		end
		local s = size * rnd(0.8, 1.1)
		local yaw = math.random() * TAU
		FX.mesh(piece, {
			cf = CFrame.new(p) * CFrame.Angles(0, yaw, 0),
			toCF = CFrame.new(p + UP * 0.4 + randomUnit() * 0.3) * CFrame.Angles(0, yaw + 0.4, 0),
			size = Vector3.new(s, s * 0.75, s),
			toSize = Vector3.new(s, s * 0.75, s) * 1.8,
			color = CUMULUS,
			toColor = SKY_GREY,
			material = PLASTIC,
			t = 0.1,
			toT = 1,
			fadeAt = 0.25,
			life = 0.34,
			ease = "out",
		})
		FX.emit(
			CFrame.new(p),
			STREAM,
			{ count = 1, color = WHITE, scale = size * 1.6, speed = 0.3 }
		)
	end)
end

-- The chain punches with puffs of cloud: a vapour trail rides the striking limb through its whole swing, and on
-- contact a dense puff bursts out along the blow beside the head (lumps thrown on, a ring of vapour stood across the
-- line, a flash, drops of condensation). The third hit (both palms over the head) heaps a little cumulus overhead
-- that bursts down onto the blow; the finisher kick sweeps a crescent of cloud round the body and rolls a ring of
-- cloud out over the ground.
local function m1(c: Ctx)
	local spec = c.spec
	local idx = math.clamp(spec.index, 1, #M1)
	local m = M1[idx]
	local hitAt = spec.hitAt
	local big = idx == #M1 or spec.finisher
	for _, name in m.parts do
		at(c, m.from, function()
			local p = ArtKit.part(c, name)
			if p then
				limbTrail(c, p, math.max(0.08, hitAt + 0.05 - m.from), if big then 1.15 else 0.9)
			end
		end)
	end
	if idx == 3 then
		-- both palms rise: a little cumulus heaps up over the head as they go
		at(c, m.from, function()
			local r = ArtKit.root(c)
			if not r then
				return
			end
			local fwd = ArtKit.basis(c)
			local p = r.Position + UP * 4.2 + fwd * 1.2
			burst(
				c,
				p,
				{ count = 4, size = 1.9, reach = 1.2, life = hitAt - m.from + 0.15, up = 0.6 }
			)
		end)
	end
	if idx == 4 then
		-- the kick sweeps a crescent of cloud round the body, from behind on the right to in front on the left
		local piece = kit("ak_cloud", "orb")
		for k = 0, 6 do
			at(c, hitAt - 0.09 + k * 0.016, function()
				local r = ArtKit.root(c)
				if not r then
					return
				end
				local fwd, right = ArtKit.basis(c)
				local th = math.rad(115 - k * 32)
				local p = r.Position + UP * 0.6 + (fwd * math.cos(th) + right * math.sin(th)) * 3.3
				if not seen(c, p) then
					return
				end
				local s = rnd(1.8, 2.4)
				local out = unit(p - r.Position, fwd)
				FX.mesh(piece, {
					cf = CFrame.new(p) * CFrame.Angles(0, math.random() * TAU, 0),
					toCF = CFrame.new(p + out * 1.6 + UP * 0.3),
					size = Vector3.new(s, s * 0.7, s) * 0.5,
					toSize = Vector3.new(s, s * 0.7, s) * 1.3,
					color = if k % 2 == 0 then CUMULUS else SUNLIT,
					toColor = SKY_GREY,
					material = PLASTIC,
					t = 0,
					toT = 1,
					fadeAt = 0.4,
					life = 0.55,
					ease = "expo",
				})
			end)
		end
	end
	at(c, hitAt, function()
		local r = ArtKit.root(c)
		if not r then
			return
		end
		local fwd, right = ArtKit.basis(c)
		local p: Vector3
		if idx == 3 then
			p = r.Position + fwd * 3.2 + UP * m.up
		elseif idx == 4 then
			p = r.Position + fwd * 3.4 + right * 1.0 + UP * m.up
		else
			-- out along the blow, beside the head on the striking side
			local limb = ArtKit.hand(c, m.parts[1])
			local beside = r.Position + fwd * 4 + right * (m.side * 2.4) + UP * m.up
			p = if (limb - beside).Magnitude < 4 then limb:Lerp(beside, 0.55) else beside
		end
		if not seen(c, p) then
			return
		end
		local dir = if idx == 3 then unit(fwd - UP * 0.35, fwd) else fwd
		flash(c, p, if big then 2.6 else 1.7, 0.1, false)
		burst(c, p, {
			count = if big then 6 else 4,
			size = if big then 2.9 else 2.3,
			reach = if big then 3.6 else 2.8,
			life = 0.75,
			dir = dir,
			bias = 0.6,
			up = 0.2,
			sheets = if big then 6 else 4,
			sheetScale = if big then 4 else 3.2,
			speed = 16,
		})
		faceRing(c, p, 0.6, if big then 4.2 else 3.2, 0.22, { t0 = 0.08 })
		WaterFX.drops({
			at = p,
			dir = unit(dir + UP * 0.3, fwd),
			speed = 14,
			count = n(c, if big then 8 else 5, p, 2),
			size = 0.42,
			spread = 0.6,
			color = RAIN,
			ignore = c.model,
			life = 1,
		})
		if not big then
			ArtKit.punch(c, p, "light")
			return
		end
		-- the finisher: a ring of rolling cloud out over the ground, a small Glass dome
		local g = ArtKit.ground(c, r.Position)
		if g.hit and r.Position.Y - g.pos.Y < 6 then
			groundRing(c, g, 1, 10, 0.5)
			rollRing(c, g.pos, 1.5, 8, 10, 2.2, 1.0)
			rollSheets(c, g.pos, 1.5, 10, 24, 3.4)
		end
		ArtKit.punch(c, p, "skill", WHITE)
	end)
end

-- ------------------------------------------------------------------ hits (every hit this Art lands)

local TIER_LEVEL: { [string]: number } =
	{ light = 1, skill = 2, heavy = 2, finisher = 3, ultimate = 4 }

-- when each body was last hit by this Art (a multi-hit move on a crowd throws one full burst a body, then small puffs)
local lastHitAt: { [Model]: number } = setmetatable({}, { __mode = "k" }) :: any

-- Rain Cloud soaks whoever it hits: a little raincloud parks over their head and rains on them (one at a time a
-- fighter; another hit only keeps it longer).
local soaking: { [Model]: { untilT: number } } = setmetatable({}, { __mode = "k" }) :: any

local function soak(victim: Model)
	local now = FX.now()
	local cur = soaking[victim]
	if cur and cur.untilT > now then
		cur.untilT = now + 1.4
		return
	end
	local state = { untilT = now + 1.4 }
	soaking[victim] = state
	local c = fakeCtx(victim, true, Vector3.zero, UP)
	local function head(): Vector3?
		local h = FX.partOf(victim, "Head")
		return if h then h.Position else nil
	end
	local lumps: { Lump } = {}
	cumulus(lumps, {
		r = 1.5,
		t0 = 0,
		span = 0.2,
		bellies = 3,
		body = 4,
		towers = 2,
		belly = STORM,
		dark = STORM,
		grey = 0.5,
		rise = 0.6,
	})
	local cl = cloud(c, {
		frame = function(_e)
			local hp = head()
			return if hp then CFrame.new(hp + UP * 3.4) else nil
		end,
		lumps = lumps,
		life = 6,
		fade = 0.35,
		boil = 0.08,
		sheets = 0.25,
		sheetScale = 0.8,
	})
	local fading = false
	tick(c, 6, function(_e)
		local hp = head()
		if not hp or FX.now() > state.untilT then
			if not fading then
				fading = true
				cl.stop(0.35)
			end
			return
		end
		if math.random() < 0.55 then
			WaterFX.drops({
				at = hp + UP * 2.6 + randomFlat() * rnd(0, 1),
				dir = -UP,
				speed = 18,
				count = 1,
				size = 0.45,
				spread = 0.03,
				color = RAIN,
				life = 0.8,
			})
		end
	end)
end

-- A hit lands: a puff of cloud bursts on the body, blown out the far side, with a ring of vapour stood across the
-- blow, a flash and drops of water shaken off; heavier hits leave the ground wet with a ring racing out, a finisher a
-- small Glass dome, an ultimate a whole cloud closing on the body and blowing apart.
local function hit(victim: Model, spec: Spec?, at0: Vector3, mine: boolean, tier: string)
	local r = FX.rootOf(victim)
	local centre = if r then r.Position else at0
	if FX.detail(centre, true) <= 0 then
		return
	end
	local level = TIER_LEVEL[tier] or 2
	local away = UP
	local me = Players.LocalPlayer.Character
	if mine and me and me ~= victim then
		local mr = FX.rootOf(me)
		if mr then
			away = ArtKit.flat(centre - mr.Position)
		end
	end
	local prev = FX.others
	FX.others = false
	local c = fakeCtx(victim, true, centre, away)
	local chest = centre + UP * 0.8
	local sideways = away.Y < 0.9
	local now = FX.now()
	local quick = (lastHitAt[victim] or -1) > now - 0.3
	lastHitAt[victim] = now
	if quick then
		burst(c, chest, {
			count = 1,
			size = 1.6 + level * 0.3,
			reach = 2,
			life = 0.6,
			up = 0.3,
			sheets = 2,
			speed = 8,
		})
		if spec and spec.id == "rain_cloud" then
			soak(victim)
		end
		FX.others = prev
		return
	end
	burst(c, chest, {
		count = 2 + level,
		size = 2.1 + level * 0.5,
		reach = 2.6 + level * 0.9,
		life = 0.7 + level * 0.15,
		dir = if sideways then away else nil,
		bias = 0.55,
		up = 0.3,
		sheets = 2 + level * 2,
		sheetScale = 2.6 + level * 0.8,
		speed = 10 + level * 4,
	})
	flash(c, chest, 1.8 + level * 0.6, 0.14, false)
	faceRing(c, chest + away * 0.6, 0.6, 2.4 + level * 0.9, 0.26, { t0 = 0.1 })
	WaterFX.drops({
		at = chest,
		dir = unit(away + UP * 0.6, UP),
		speed = 10 + level * 3,
		count = 3 + level * 3,
		size = 0.42,
		spread = 0.7,
		color = RAIN,
		ignore = victim,
		life = 1,
	})
	if level >= 2 then
		local g = ArtKit.ground(c, centre)
		if g.hit and centre.Y - g.pos.Y < 6 then
			WaterFX.wet(g.pos, g.normal, 3 + level * 1.5, 4)
			groundRing(c, g, 0.8, 3 + level * 1.6, 0.4, WHITE, 0.3)
		end
	end
	if level >= 3 then
		dome(c, centre - UP * 2.5, 0.8, 3 + level, 0.3, 0.9, 0.76)
	end
	if level >= 4 then
		-- swallowed: cloud closes round the body for a moment, then blows apart
		local piece = kit("ak_cloud", "orb")
		for k = 1, 6 do
			local a = k / 6 * TAU
			local p0 = chest + Vector3.new(math.cos(a) * 4.5, rnd(-1, 1.5), math.sin(a) * 4.5)
			local p1 = chest + Vector3.new(math.cos(a) * 1.4, rnd(-1, 1.5), math.sin(a) * 1.4)
			FX.mesh(piece, {
				cf = CFrame.new(p0),
				toCF = CFrame.new(p1),
				size = Vector3.new(2.4, 1.8, 2.4),
				toSize = Vector3.new(3.4, 2.5, 3.2),
				color = CUMULUS,
				toColor = SKY_GREY,
				material = PLASTIC,
				t = 0.1,
				toT = 0.3,
				life = 0.22,
				ease = "out",
			})
		end
		FX.after(0.22, function()
			burst(c, chest, {
				count = 6,
				size = 3.2,
				reach = 5,
				life = 1.2,
				up = 0.3,
				sheets = 8,
				sheetScale = 6,
				speed = 22,
			})
		end)
	end
	if spec and spec.id == "rain_cloud" then
		soak(victim)
	end
	FX.others = prev
end

-- ------------------------------------------------------------------ the server's effects

local BODY = {
	"Head",
	"UpperTorso",
	"LowerTorso",
	"LeftUpperArm",
	"LeftLowerArm",
	"LeftHand",
	"RightUpperArm",
	"RightLowerArm",
	"RightHand",
	"LeftUpperLeg",
	"LeftLowerLeg",
	"RightUpperLeg",
	"RightLowerLeg",
}

-- "phase": a hit passed through a Cloud user. The body puffs into cloud for a moment: it's hidden, a cloud in its
-- shape (a lump on every limb) is blown open as the blow passes through and gathers back, then the body is back.
local function effect(id: string, pos: Vector3, target: Instance?): boolean
	if id ~= "phase" then
		return false
	end
	local model: Model? = if target and target:IsA("Model") then target else nil
	local mine = FX.isMine(model)
	if FX.detail(pos, mine) <= 0 then
		return true
	end
	local prev = FX.others
	FX.others = not mine
	local c = fakeCtx(model, mine, pos, UP)
	local chest = pos + UP * 0.8
	local piece = kit("ak_cloud", "orb")
	local hideFor = 0.44
	if model then
		ArtKit.hide(model, hideFor)
		for _, name in BODY do
			local bp = FX.partOf(model, name)
			if bp then
				local s = math.max(bp.Size.X, bp.Size.Y, bp.Size.Z) * 1.15 + 0.5
				local full = Vector3.new(s, s * 0.8, s)
				local out = unit(bp.Position - chest + randomUnit() * 0.6, randomUnit())
				local yaw = math.random() * TAU
				local home = CFrame.new(bp.Position) * CFrame.Angles(0, yaw, 0)
				local away = CFrame.new(bp.Position + out * rnd(1.4, 2.4))
					* CFrame.Angles(0, yaw + 0.5, 0)
				FX.mesh(piece, {
					cf = home,
					toCF = away,
					size = full * 0.9,
					toSize = full * 1.3,
					color = CUMULUS,
					material = PLASTIC,
					t = 0,
					toT = 0.15,
					life = 0.16,
					ease = "expo",
				})
				FX.mesh(piece, {
					cf = away,
					toCF = home,
					size = full * 1.3,
					toSize = full * 0.55,
					color = CUMULUS,
					toColor = SKY_GREY,
					material = PLASTIC,
					t = 0.15,
					toT = 1,
					fadeAt = 0.8,
					life = hideFor - 0.14,
					ease = "inout",
					delay = 0.16,
				})
			end
		end
	end
	FX.emit(
		CFrame.new(chest),
		PUFF_ALL,
		{ count = n(c, 6, chest, 3), color = WHITE, scale = 3.4, speed = 12 }
	)
	faceRing(c, chest, 0.8, 4.2, 0.3, { t0 = 0.1 })
	WaterFX.drops({
		at = chest,
		dir = UP,
		speed = 9,
		count = n(c, 8, chest, 3),
		size = 0.4,
		spread = 0.9,
		color = RAIN,
		ignore = model,
		life = 1,
	})
	FX.after(hideFor - 0.04, function()
		FX.emit(
			CFrame.new(chest),
			PUFF_ALL,
			{ count = n(c, 4, chest, 2), color = WHITE, scale = 2.6, speed = 6 }
		)
	end)
	FX.others = prev
	return true
end

-- ------------------------------------------------------------------ the module

local MOVES: { [string]: (Ctx) -> () } = {
	cloud_puff = puffCast,
	rain_cloud = rainCast,
	cloud_wall = wallCast,
	cumulus_crash = crashCast,
	cloud_ride = rideCast,
}

local function cast(c: Ctx)
	local fn = MOVES[c.spec.id]
	if not fn then
		return
	end
	local ok, err = pcall(fn :: any, c)
	if not ok then
		report(c.spec.id, err)
	end
end

local function chain(c: Ctx)
	local ok, err = pcall(m1 :: any, c)
	if not ok then
		report("m1", err)
	end
end

local function onHit(victim: Model, spec: Spec?, p: Vector3, mine: boolean, tier: string)
	local ok, err = pcall(hit :: any, victim, spec, p, mine, tier)
	if not ok then
		report("hit", err)
	end
end

local function onEffect(id: string, p: Vector3, target: Instance?): boolean
	local ok, res = pcall(effect, id, p, target)
	if not ok then
		report("effect", res)
		return false
	end
	return res == true
end

local function noop() end

local function flight(
	move: string,
	d: number,
	p: BasePart,
	_pal: Palette,
	mine: boolean,
	others: boolean
): ((Vector3, boolean?, number?) -> (), () -> ())
	if move == "cloud_puff" then
		local ok, impact, stop = pcall(puffFlight, d, p, mine, others)
		if ok then
			return impact, stop
		end
		report("flight", impact)
	end
	return noop, noop
end

local CloudArt: ArtsRegistry.ArtModule = {
	cast = cast,
	m1 = chain,
	flies = { cloud_puff = true },
	flight = flight,
	effect = onEffect,
	hit = onHit,
}

return CloudArt
