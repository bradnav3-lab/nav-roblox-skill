--!strict
-- Ice: the Ice Art, rebuilt to the Arts overhaul's bar (2026-11-10). The brief is docs/ARTS_OVERHAUL.md; this Art's
-- design, beats and captures are docs/arts/ice.md. The owner on the 11-05 ice lab: clear glass ice that catches the
-- light, chunks that settle, water that freezes ("ice looks good"); on 11-10: rebuild it like the approved Arts,
-- far more dramatic, longer, bigger.
-- Ice never flows. It SNAPS into being in a frame or two with a white glint, HOLDS dead still (a frozen moment: clear
-- glass crystals with a filament of light inside them), then cracks white and SHATTERS: shards tumbling, chunks
-- skidding and settling, frost left over the ground, breath-cold mist rolling low. Growth runs along lines and rings.
--   z  Ice Shards       a fan of shards crystallises over the shoulders; four ridges of spires march out across
--                       the cone on the four hits, each taller than the last, then shatter from the near row out
--   x  Frost Spear      a 9-stud spear freezes in the hand; in flight it leaves frost rings standing across its line
--                       and a ridge of spikes frozen up out of the ground under it, and it bursts into a frozen
--                       explosion of spires that holds, then breaks
--   c  Glacier Floor    the floor flash-freezes: an ice sheet, glowing cracks and three rings of spires racing out to
--                       the hit's edge; it holds through the freeze, then collapses from the rim in
--   v  Avalanche Crown  a crown of shards orbits the head under a paling sky; three rings of glacier spires erupt on
--                       the three hits (the last with towering spires and an avalanche crashing outward), stand,
--                       crack and collapse over seconds
--   f  Ice Path         ice blooms under the feet; the skate lays a road of ice slabs with a wake of spikes
--   m1                  water streams off the palm and freezes in the air; crystals jut off the palm on contact
-- Everything runs on effect time (ArtKit.cue / tickAs, FX.after) and is drawn as the caster's (FX.others). Times
-- come from spec.hitAt and the pulses, positions from the live body parts (the clips are remade separately).

local Client = script.Parent.Parent
local ArtKit = require(Client.ArtKit)
local ArtsRegistry = require(Client.ArtsRegistry)
local FX = require(Client.FX)
local T = require(Client.FXTemplates)
local WaterFX = require(Client.WaterFX)

type Ctx = ArtKit.Ctx
type Spec = ArtKit.Spec
type Ground = FX.Ground
type Handle = FX.Handle

-- ------------------------------------------------------------------ the look (docs/arts/ice.md section 2)

local WHITE = Color3.new(1, 1, 1)
local RIME = Color3.fromHex("#EAF8FF") -- frost, crack flashes, pressure rings
local GLOW = Color3.fromHex("#5FD8FF") -- the cold light: cracks in the ground, filaments as they dim
-- Neon draws about twice as bright as its Color (clipped), so the Neon pieces are set at about half brightness to
-- look like the hex above (docs/arts/ice.md); Highlights, lights, flashes and Glass take the hex as written.
local NGLOW = Color3.fromRGB(44, 150, 204)
local NGLINT = Color3.fromRGB(96, 158, 184)
local NRIME = Color3.fromRGB(150, 176, 190)
local BODY = Color3.fromHex("#8AC8EE") -- clear glass ice (the 11-05 lab's blue: paler vanished on sand and sky)
local DEEP = Color3.fromHex("#3F7FBF") -- the heart of big ice
local GLACIER = Color3.fromHex("#2A5E9E") -- the towering spires
local SNOW = Color3.fromHex("#F4FAFF")
local MIST = Color3.fromHex("#DDF2FF")
local WATER = Color3.fromHex("#7FD0F2") -- the water that freezes
local DIM = Color3.fromHex("#A9D6FF") -- the sky going pale-cold

local GLASS = Enum.Material.Glass
local ICE = Enum.Material.Ice
local PAL = T.PALETTES.ice
local UP = Vector3.yAxis
local TAU = math.pi * 2
local SHARD = "fx_shard" -- the main kit's long faceted crystal (point up +Y, a short point at its base)

-- ------------------------------------------------------------------ plumbing

local function oops(err: any)
	warn("[Ice] " .. tostring(err))
end

-- fn at `t` seconds into the cast (drawn as the caster's; a late cast skips what is long over), guarded.
local function at(c: Ctx, t: number, fn: () -> ())
	ArtKit.cue(c, t, function()
		local ok, err = pcall(fn :: any)
		if not ok then
			oops(err)
		end
	end)
end

-- fn after `dt` seconds of effect time from now (keeps FX.others), guarded.
local function later(dt: number, fn: () -> ())
	FX.after(dt, function()
		local ok, err = pcall(fn :: any)
		if not ok then
			oops(err)
		end
	end)
end

-- A per-frame ticker drawn as the caster's, guarded: an error stops it, never the effect loop.
local function run(c: Ctx, life: number, fn: (e: number) -> ()): FX.TickHandle
	local dead = false
	return ArtKit.tickAs(c, life, function(e)
		if dead then
			return
		end
		local ok, err = pcall(fn :: any, e)
		if not ok then
			dead = true
			oops(err)
		end
	end)
end

-- Transparency for a piece driven by hand (someone else's effects fade by their opacity setting).
local function vis(t: number): number
	local o = FX.settings.otherOpacity
	if FX.others and o < 1 then
		return t + (1 - t) * (1 - o)
	end
	return t
end

local function rnd(a: number, b: number): number
	return a + (b - a) * math.random()
end

local function piece(name: string, fallback: string): string
	return if ArtKit.has(name) then name else fallback
end

local function flat(v: Vector3): Vector3
	return ArtKit.flat(v)
end

local NOBODY = Instance.new("Model") -- the caster when there is none (a flight, a hit)

local function ctxOf(model: Model?, mine: boolean, p: Vector3): Ctx
	return {
		model = model or NOBODY,
		spec = {} :: any,
		dir = Vector3.new(0, 0, -1),
		point = p,
		late = 0,
		mine = mine,
		pal = PAL,
	}
end

-- ------------------------------------------------------------------ building blocks

-- Breath-cold mist rolling low at p (a soft sheet: the one soft thing Ice has).
local function mist(c: Ctx, p: Vector3, s: number)
	if not ArtKit.seen(c, p) then
		return
	end
	FX.emit(CFrame.new(p), T.frostMist, {
		count = ArtKit.n(c, 2 * s, p, 1),
		color = MIST,
		scale = 0.55 * s,
		area = Vector3.new(s * 1.6, 0.4, s * 1.6),
	})
end

-- The glint a crystal is born with: a white point that pops, and thin rays of light thrown off it (3D spikes).
local function glint(c: Ctx, p: Vector3, size: number, rays: number?)
	if not ArtKit.seen(c, p) then
		return
	end
	FX.mesh("ball", {
		cf = CFrame.new(p),
		size = Vector3.one * size * 0.12,
		toSize = Vector3.one * size * 0.34,
		color = WHITE,
		toColor = NGLINT,
		t = 0,
		toT = 1,
		fadeAt = 0.2,
		life = 0.1,
		ease = "expo",
	})
	local name = piece("ak_spike", SHARD)
	for i = 1, ArtKit.n(c, (rays or 3) + 2, p, 3) do
		local a = (i + math.random()) * 2.4
		local d = Vector3.new(math.cos(a), rnd(-0.2, 0.9), math.sin(a)).Unit
		local len = size * rnd(1.4, 2.4)
		FX.mesh(name, {
			cf = ArtKit.along(p + d * len * 0.2, d),
			toCF = ArtKit.along(p + d * len * 0.55, d),
			size = Vector3.new(size * 0.2, len * 0.3, size * 0.2),
			toSize = Vector3.new(size * 0.06, len, size * 0.06),
			color = WHITE,
			toColor = NGLOW,
			t = 0,
			toT = 1,
			fadeAt = 0.3,
			life = 0.22,
			ease = "expo",
		})
	end
end

-- Shards of broken ice thrown out of `p`: they tumble and fall as they clear (cheap: no ground checks; the pieces
-- that land and lie there are WaterFX.chunks).
local function spray(
	c: Ctx,
	p: Vector3,
	count: number,
	size: number,
	speed: number,
	dir: Vector3?,
	spread: number?
)
	local n = ArtKit.n(c, count, p, 0)
	local sp = spread or 1
	for _ = 1, n do
		local d = Vector3.new(rnd(-1, 1), rnd(0.1, 1.2), rnd(-1, 1)) * sp + (dir or Vector3.zero)
		d = if d.Magnitude > 1e-3 then d.Unit else UP
		local s = size * rnd(0.5, 1.3)
		FX.mesh(SHARD, {
			cf = CFrame.new(p) * CFrame.Angles(rnd(0, TAU), rnd(0, TAU), rnd(0, TAU)),
			size = Vector3.new(s * 0.4, s, s * 0.4),
			color = BODY,
			material = GLASS,
			t = 0.1,
			toT = 1,
			fadeAt = 0.65,
			life = rnd(0.7, 1.1),
			vel = d * speed * rnd(0.5, 1.1),
			grav = 70,
			tumble = Vector3.new(rnd(-9, 9), rnd(-9, 9), rnd(-9, 9)),
		})
	end
end

-- Real chunks of ice that fly, bounce, skid to rest and lie there before they melt (the budget is WaterFX's).
local function chunks(
	c: Ctx,
	p: Vector3 | { Vector3 },
	count: number,
	size: number,
	speed: number,
	dir: Vector3?,
	minor: boolean?,
	rest: number?
)
	local first: Vector3 = if typeof(p) == "Vector3" then p else (p :: { Vector3 })[1]
	if not first then
		return
	end
	local n = ArtKit.n(c, count, first, 0)
	if n <= 0 then
		return
	end
	WaterFX.chunks({
		at = p,
		dir = dir or UP,
		speed = speed,
		count = n,
		size = size,
		spread = 0.9,
		color = BODY,
		ignore = if c.model ~= NOBODY then c.model else nil,
		rest = rest or 1.6,
		minor = minor,
	})
end

-- Frost racing out over the ground under g to radius r: the fern decal, and cracks of cold light that cool.
local function frost(c: Ctx, g: Ground, r: number, life: number, cracks: boolean?)
	if not ArtKit.seen(c, g.pos) then
		return
	end
	FX.mesh("decal", {
		tex = "frost",
		cf = FX.onGround(g, rnd(0, TAU)),
		size = Vector3.new(r * 0.6, 0.05, r * 0.6),
		toSize = Vector3.new(r * 2.3, 0.05, r * 2.3),
		color = RIME,
		t = 0.05,
		toT = 1,
		fadeAt = 0.7,
		life = life,
		sizeEase = "expo",
	})
	if cracks ~= false and ArtKit.has("ak_crack") then
		FX.mesh("ak_crack", {
			cf = FX.onGround(g, rnd(0, TAU)) + g.normal * 0.08,
			size = Vector3.new(r * 0.5, 0.14, r * 0.5),
			toSize = Vector3.new(r * 2, 0.14, r * 2),
			color = WHITE,
			toColor = NGLOW,
			t = 0,
			toT = 1,
			fadeAt = 0.35,
			life = math.min(life, 1.8),
			sizeEase = "expo",
		})
	end
end

-- A sheet of clear ice flash-freezing out over the ground to radius r, held, then gone.
local function iceSheet(c: Ctx, g: Ground, r: number, hold: number)
	if not ArtKit.seen(c, g.pos) then
		return
	end
	local cf = FX.onGround(g) * CFrame.new(0, 0.06, 0) * CFrame.Angles(0, 0, math.pi / 2)
	local color = BODY:Lerp(RIME, 0.35)
	FX.mesh("cylinder", {
		cf = cf,
		size = Vector3.new(0.12, 2, 2),
		toSize = Vector3.new(0.12, r * 2, r * 2),
		color = WHITE,
		toColor = color,
		material = GLASS,
		reflectance = 0.2,
		t = 0.35,
		toT = 0.5,
		life = 0.16,
		ease = "expo",
	})
	later(0.15, function()
		FX.mesh("cylinder", {
			cf = cf,
			size = Vector3.new(0.12, r * 2, r * 2),
			color = color,
			material = GLASS,
			reflectance = 0.2,
			t = 0.5,
			toT = 1,
			fadeAt = 0.8,
			life = hold,
		})
	end)
end

type SpireOpts = {
	hold: number, -- seconds it stands before it shatters
	rise: number?, -- the snap (default 0.08)
	w: number?, -- thickness (default a fifth of its height, at least 0.6)
	quiet: boolean?, -- no glint, no crack flash, fewer pieces (most of a big ring)
	deep: Color3?, -- big ice: a darker body
	out: Vector3?, -- the way its pieces are thrown when it breaks (default all round)
	silent: boolean?, -- no mist
}

-- What a spire leaves when it breaks: shards tumbling out of its whole height, a few real chunks, cold mist.
local function shatter(c: Ctx, base: Vector3, up: Vector3, h: number, w: number, o: SpireOpts)
	if not ArtKit.seen(c, base) then
		return
	end
	local pts: { Vector3 } = {}
	for k = 1, 4 do
		table.insert(pts, base + up * h * (k / 5))
	end
	local quiet = o.quiet == true
	local nShards = math.clamp(math.floor(2 + h * 0.4), 3, if quiet then 5 else 9)
	for _ = 1, ArtKit.n(c, nShards, base, 2) do
		spray(c, pts[math.random(1, #pts)], 1, math.max(0.9, w * 1.1), 9 + h * 0.5, o.out, 0.9)
	end
	chunks(
		c,
		pts,
		math.clamp(math.floor(h * 0.35), 1, if quiet then 2 else 5),
		math.clamp(w * 0.8, 0.5, 1.6),
		8 + h * 0.4,
		if o.out then o.out + UP * 0.6 else UP,
		quiet
	)
	if not o.silent then
		mist(c, base + up * h * 0.3, math.clamp(h * 0.14, 0.6, 2.4))
	end
	if not quiet then
		glint(c, base + up * h * 0.5, math.clamp(h * 0.35, 1.2, 5), 2)
	end
end

-- A crystal of clear ice snapping up out of `base` along `dir`, h tall: in with an overshoot and a white glint, a
-- filament of light inside it, held dead still, a white crack flash, then shattered.
local function spire(c: Ctx, base: Vector3, dir: Vector3, h: number, o: SpireOpts)
	if not ArtKit.seen(c, base) then
		return
	end
	local up = if dir.Magnitude > 1e-3 then dir.Unit else UP
	local w = o.w or math.max(0.6, h * 0.2)
	local rise = o.rise or 0.08
	local hold = math.max(o.hold, 0.05)
	local roll = CFrame.Angles(0, rnd(0, TAU), 0)
	local from = ArtKit.along(base - up * h * 0.4, up) * roll
	local to = ArtKit.along(base + up * h * 0.42, up) * roll
	local color = o.deep or BODY
	local quiet = o.quiet == true
	FX.mesh(SHARD, {
		cf = from,
		toCF = to,
		size = Vector3.new(w * 0.5, h * 0.35, w * 0.5),
		toSize = Vector3.new(w, h, w),
		color = WHITE,
		toColor = color,
		material = GLASS,
		reflectance = 0.12,
		t = 0.1,
		toT = 0.1,
		life = rise,
		ease = "back",
	})
	-- the filament: opaque Neon inside the glass (Glass hides anything see-through behind it)
	FX.mesh(SHARD, {
		cf = from,
		toCF = to,
		size = Vector3.new(w * 0.14, h * 0.3, w * 0.14),
		toSize = Vector3.new(w * 0.26, h * 0.86, w * 0.26),
		color = WHITE,
		t = 0,
		toT = 0,
		life = rise,
		ease = "back",
	})
	later(math.max(0, rise - 0.004), function()
		FX.mesh(SHARD, {
			cf = to,
			size = Vector3.new(w, h, w),
			color = color,
			material = GLASS,
			reflectance = 0.12,
			t = 0.1,
			toT = 0.1,
			life = hold + 0.01,
		})
		FX.mesh(SHARD, {
			cf = to,
			size = Vector3.new(w * 0.26, h * 0.86, w * 0.26),
			toSize = Vector3.new(w * 0.12, h * 0.8, w * 0.12),
			color = WHITE,
			toColor = NGLOW,
			t = 0,
			toT = 0,
			life = hold + 0.01,
			sizeEase = "out",
		})
	end)
	if not quiet then
		later(rise * 0.6, function()
			glint(c, base + up * h * 0.92, math.clamp(h * 0.3, 1, 5))
		end)
		-- the crack: the whole crystal flashes white just before it goes
		local crackT = math.min(0.16, hold * 0.4)
		later(rise + hold - crackT, function()
			FX.mesh(SHARD, {
				cf = to,
				size = Vector3.new(w * 1.06, h * 1.02, w * 1.06),
				color = NRIME,
				t = 0.8,
				toT = 0.15,
				life = crackT,
			})
		end)
	end
	later(rise + hold, function()
		shatter(c, base, up, h, w, o)
	end)
end

type RingOpts = {
	hold: number | (a: number) -> number, -- how long each stands (by its angle round the ring)
	lean: number, -- how far they lean outward
	hLo: number,
	hHi: number,
	gap: Vector3?, -- leave the arc round this flat direction open (the camera behind the caster)
	gapCos: number?,
	loud: number?, -- every nth spire gets its glint and crack flash (default 3)
	deep: Color3?,
	stagger: number?, -- seconds the snaps are spread over (default 0.06)
	w: number?, -- thickness as a share of the height
}

-- A ring of spires snapping up out of the ground round `g`, leaning outward.
local function spireRing(c: Ctx, g: Ground, radius: number, count: number, o: RingOpts)
	if not ArtKit.seen(c, g.pos) then
		return
	end
	local n = math.max(4, ArtKit.n(c, count, g.pos, 4))
	local a0 = rnd(0, TAU)
	local loud = o.loud or 3
	for k = 1, n do
		local a = a0 + k / n * TAU + rnd(-0.08, 0.08)
		local out = Vector3.new(math.cos(a), 0, math.sin(a))
		if o.gap and out:Dot(o.gap) > (o.gapCos or 0.8) then
			continue
		end
		local hold = o.hold
		local holdFor: number = if type(hold) == "number" then hold else hold(a)
		later(rnd(0, o.stagger or 0.06), function()
			local gp = ArtKit.ground(c, g.pos + out * radius * rnd(0.94, 1.06) + UP * 2)
			local h = rnd(o.hLo, o.hHi)
			spire(c, gp.pos, UP + out * o.lean * rnd(0.7, 1.2), h, {
				hold = holdFor,
				quiet = k % loud ~= 0,
				deep = o.deep,
				out = out,
				w = if o.w then h * o.w else nil,
				silent = k % 2 == 0,
			})
		end)
	end
end

-- A lance of ice flying from `from` to `to` (a glass shard with a filament), then `done`.
local function lance(c: Ctx, from: Vector3, to: Vector3, len: number, w: number, life: number)
	local d = to - from
	if d.Magnitude < 0.5 or not ArtKit.seen(c, from) then
		return
	end
	local u = d.Unit
	FX.mesh(SHARD, {
		cf = ArtKit.along(from, u),
		toCF = ArtKit.along(to, u),
		size = Vector3.new(w, len, w),
		color = BODY,
		material = GLASS,
		t = 0.08,
		toT = 0.08,
		life = life,
		ease = "linear",
		spin = 12,
	})
	FX.mesh(SHARD, {
		cf = ArtKit.along(from, u),
		toCF = ArtKit.along(to, u),
		size = Vector3.new(w * 0.3, len * 0.9, w * 0.3),
		color = WHITE,
		toColor = NGLINT,
		t = 0,
		toT = 0,
		life = life,
		ease = "linear",
	})
	later(life, function()
		spray(c, to, 3, w * 1.2, 12, -u * 0.4, 0.9)
	end)
end

-- A pressure ring of cold air (Glass, so it bends the world) with a thin line of light inside it.
local function coldRing(c: Ctx, p: Vector3, up: Vector3, r0: number, r1: number, life: number)
	ArtKit.ring(c, {
		at = p,
		up = up,
		r0 = r0,
		r1 = r1,
		life = life,
		color = RIME,
		material = GLASS,
		t0 = 0.45,
		fat = math.abs(up.Y) > 0.9 and r1 >= 10,
		height = math.max(0.4, r1 * 0.045),
	})
	ArtKit.ring(c, {
		at = p,
		up = up,
		r0 = r0,
		r1 = r1 * 0.96,
		life = life * 0.8,
		color = WHITE,
		toColor = NGLOW,
		t0 = 0.05,
		height = math.max(0.3, r1 * 0.03),
	})
end

-- ------------------------------------------------------------------ Z: Ice Shards

local function iceShards(c: Ctx)
	local spec = c.spec
	local hitAt = spec.hitAt
	local range = math.max(spec.range, 10)
	local half = math.rad(math.max(spec.angle, 30)) / 2
	local times = ArtKit.pulses(spec)
	local last = times[#times] or hitAt
	ArtKit.charge(c, { color = GLOW, seconds = hitAt, strength = 0.5 })

	-- anticipation: frost creeps out under the feet and a fan of shards crystallises over the shoulders
	local start = math.max(0.02, c.late)
	at(c, start, function()
		local r = ArtKit.root(c)
		if not r then
			return
		end
		local g = ArtKit.ground(c, r.Position)
		frost(c, g, 4.5, 2.2)
		mist(c, g.pos + UP * 0.5, 1.2)
		local span = hitAt - start
		if span < 0.08 then
			return
		end
		for k = 1, 5 do
			local a = (k - 3) * 0.45
			local off = Vector3.new(math.sin(a) * 3.6, 2.8 + math.cos(a) * 2.4, 0.4)
			local cf = CFrame.new(off) * CFrame.Angles(-math.rad(72), 0, -a * 0.5)
			local d = (k - 1) * 0.03
			FX.mesh(SHARD, {
				follow = r,
				cf = cf,
				size = Vector3.new(0.15, 0.5, 0.15),
				toSize = Vector3.new(0.85, 4.6, 0.85),
				color = WHITE,
				toColor = BODY,
				material = GLASS,
				t = 0.1,
				toT = 0.1,
				life = span - d,
				delay = d,
				sizeEase = "back",
			})
			FX.mesh(SHARD, {
				follow = r,
				cf = cf,
				size = Vector3.new(0.05, 0.4, 0.05),
				toSize = Vector3.new(0.22, 4, 0.22),
				color = WHITE,
				t = 0,
				toT = 0,
				life = span - d,
				delay = d,
				sizeEase = "back",
			})
			later(d + 0.03, function()
				glint(c, r.CFrame:PointToWorldSpace(off), 1.3, 2)
			end)
		end
	end)

	-- the four hits: a ridge of spires snaps up across the cone on each, further out and taller every time, with
	-- lances streaking out over it from the hands
	for i, t in times do
		at(c, t, function()
			local r = ArtKit.root(c)
			if not r then
				return
			end
			local fwd = flat(r.CFrame.LookVector)
			local right = fwd:Cross(UP)
			local g0 = ArtKit.ground(c, r.Position)
			local dist = range * (0.3 + 0.7 * i / #times)
			local count = 3 + i
			local standFor = (last - t) + 1.0 + 0.16 * i
			local mid = g0.pos + fwd * dist
			for k = 1, count do
				local a = ((k - 0.5) / count - 0.5) * 2 * half * 0.92
				local d = fwd * math.cos(a) + right * math.sin(a)
				local gp = ArtKit.ground(c, g0.pos + d * dist * rnd(0.94, 1.05) + UP * 2)
				local h = 4.6 + 2.3 * i + rnd(0, 1.8)
				spire(c, gp.pos, UP + d * 0.42 + right * math.sin(a) * 0.3, h, {
					hold = standFor + rnd(0, 0.12),
					rise = 0.07,
					quiet = (k + i) % 2 == 0,
					out = d,
				})
				-- the lance that froze it: off the hands (the first volley off the hovering fan)
				local from = if i == 1
					then r.Position + UP * 3.5 + right * (k - (count + 1) / 2) * 1.4
					else ArtKit.hand(c, if i % 2 == 1 then "LeftHand" else "RightHand") + fwd * 0.6
				lance(c, from, gp.pos + UP * h * 0.5, 4.4, 0.7, 0.08)
			end
			local gm = ArtKit.ground(c, mid + UP * 2)
			frost(c, gm, 3 + dist * 0.28, 3.4)
			mist(c, gm.pos + UP * 0.6, 1.4 + 0.3 * i)
			coldRing(c, mid + UP * 2.5, fwd, 1, 3.5 + 1.1 * i, 0.4)
			local tier = if i == 1 then "skill" elseif i == #times then "heavy" else "light"
			ArtKit.punch(c, mid, tier, GLOW)
			if i == 1 or i == #times then
				ArtKit.light(mid + UP * 3, GLOW, 26, 3, 0.4)
			end
		end)
	end
end

-- ------------------------------------------------------------------ X: Frost Spear

local function frostSpear(c: Ctx)
	local spec = c.spec
	local hitAt = spec.hitAt
	ArtKit.charge(c, { color = GLOW, seconds = hitAt, strength = 0.6 })
	local start = math.max(0.02, c.late)
	at(c, start, function()
		local hp = ArtKit.part(c, "RightHand")
		local span = hitAt - start
		if not hp or span < 0.06 then
			return
		end
		-- the spear freezes into being along the aim, riding the hand
		local carrier = Instance.new("Part")
		carrier.Anchored = true
		carrier.CanCollide = false
		carrier.CanQuery = false
		carrier.CanTouch = false
		carrier.Transparency = 1
		carrier.Size = Vector3.one * 0.2
		carrier.Parent = FX.folder()
		local function place()
			local aim = (c.dir + UP * 0.22).Unit
			carrier.CFrame = ArtKit.along(ArtKit.hand(c, "RightHand") + aim * 0.5, aim)
		end
		place()
		run(c, span + 0.03, function()
			place()
		end)
		later(span + 0.06, function()
			carrier:Destroy()
		end)
		FX.mesh(SHARD, {
			follow = carrier,
			cf = CFrame.new(0, 0.4, 0),
			toCF = CFrame.new(0, 1.6, 0),
			size = Vector3.new(0.25, 1, 0.25),
			toSize = Vector3.new(1.5, 9, 1.5),
			color = WHITE,
			toColor = BODY,
			material = GLASS,
			t = 0.08,
			toT = 0.08,
			life = span,
			ease = "out",
		})
		FX.mesh(SHARD, {
			follow = carrier,
			cf = CFrame.new(0, 0.4, 0),
			toCF = CFrame.new(0, 1.6, 0),
			size = Vector3.new(0.08, 0.9, 0.08),
			toSize = Vector3.new(0.42, 8, 0.42),
			color = WHITE,
			t = 0,
			toT = 0,
			life = span,
			ease = "out",
		})
		-- rings of cold drawn down onto it, one after another along its length
		local torus = piece("ak_torus", "ring")
		for k = 0, 2 do
			FX.mesh(torus, {
				follow = carrier,
				cf = CFrame.new(0, -1 + k * 2.2, 0),
				size = Vector3.new(7, 0.3, 7),
				toSize = Vector3.new(1.6, 0.5, 1.6),
				color = NRIME,
				toColor = NGLOW,
				t = 0.7,
				toT = 0.05,
				life = span * 0.5,
				delay = k * span * 0.22,
				ease = "in",
			})
		end
		local r = ArtKit.root(c)
		if r then
			local g = ArtKit.ground(c, r.Position)
			frost(c, g, 4, 2)
			mist(c, g.pos + UP * 0.5, 1)
		end
		later(span * 0.55, function()
			glint(c, carrier.CFrame:PointToWorldSpace(Vector3.new(0, 5, 0)), 1.8)
		end)
	end)
	-- release: the hand bursts with frost as the spear leaves (the flight is spearFlight)
	at(c, hitAt, function()
		local r = ArtKit.root(c)
		if not r then
			return
		end
		local p = ArtKit.hand(c, "RightHand") + c.dir * 1.2
		glint(c, p, 3.4, 5)
		coldRing(c, p + c.dir * 1.5, c.dir, 0.8, 6.5, 0.38)
		coldRing(c, p + c.dir * 5, c.dir, 0.6, 4, 0.3)
		spray(c, p, 9, 1, 16, -c.dir * 0.5 + UP * 0.3, 1)
		chunks(c, p, 4, 0.6, 10, -c.dir + UP, true)
		mist(c, p, 1.6)
		local g = ArtKit.ground(c, r.Position)
		frost(c, g, 6, 3)
		ArtKit.light(p, GLOW, 22, 3, 0.35)
		ArtKit.punch(c, p, "skill", GLOW)
	end)
end

-- Where the spear ends: a frozen explosion. Spires burst out of the spot in every direction and hold there,
-- catching the light, then the whole cluster cracks and shatters.
local function spearBurst(c: Ctx, p: Vector3, look: Vector3)
	if not ArtKit.seen(c, p) then
		return
	end
	local g = FX.ground(p, nil, 14)
	local onGround = g.hit and p.Y - g.pos.Y < 6
	local base = if onGround then g.pos else p
	local fwd = flat(look)
	glint(c, p, 6.5, 6)
	ArtKit.flare(c, p, 6, NGLOW, 0.28)
	ArtKit.dome(c, { at = base, r0 = 2, r1 = 10, life = 0.45, color = RIME, t0 = 0.4 })
	coldRing(c, base + UP * 0.4, UP, 1.2, 12, 0.5)
	coldRing(c, p, fwd, 1, 8, 0.4)
	local n = math.max(5, ArtKit.n(c, 9, p, 5))
	for k = 1, n do
		local a = k / n * TAU + rnd(-0.2, 0.2)
		local elev = if k % 3 == 0 then rnd(0.9, 1.3) else rnd(0.25, 0.7)
		local d = Vector3.new(math.cos(a), 0, math.sin(a)) * math.cos(elev) + UP * math.sin(elev)
		if not onGround and k % 2 == 0 then
			d = Vector3.new(d.X, -d.Y * 0.5, d.Z).Unit -- in the air it bursts downward too
		end
		local h = rnd(8.5, 14)
		later(rnd(0, 0.04), function()
			spire(c, base + d * 0.6, d, h, {
				hold = 1.35 + rnd(0, 0.25),
				rise = 0.07,
				w = h * 0.19,
				quiet = k % 2 == 0,
				out = d,
				silent = k % 2 == 1,
			})
		end)
	end
	-- the king shard, straight up out of the middle
	spire(
		c,
		base,
		UP + fwd * 0.15,
		18,
		{ hold = 1.55, rise = 0.08, w = 3.2, deep = BODY:Lerp(DEEP, 0.5) }
	)
	if onGround then
		frost(c, g, 8.5, 3.6)
		iceSheet(c, g, 6.5, 1.7)
	end
	mist(c, base + UP * 0.8, 3)
	spray(c, p, 12, 1.1, 22, nil, 1)
	chunks(c, p, 7, 0.8, 16, UP, false, 2.2)
	ArtKit.punch(c, p, "heavy", GLOW)
end

-- The spear in flight: a long clear lance with a filament, wound in a helix of frost; it leaves rings of cold
-- standing across its line and freezes a ridge of spikes up out of the ground it passes over.
local function spearFlight(
	_d: number,
	p: BasePart,
	mine: boolean,
	others: boolean
): ((Vector3, boolean?, number?) -> (), () -> ())
	local c = ctxOf(nil, mine, p.Position)
	local handles: { Handle } = {}
	local tip = CFrame.Angles(-math.pi / 2, 0, 0) -- the shard's +Y down the flight (the carrier's -Z)
	if FX.detail(p.Position, mine) > 0 then
		table.insert(
			handles,
			FX.mesh(SHARD, {
				follow = p,
				cf = tip,
				size = Vector3.new(1.7, 11, 1.7),
				color = BODY,
				material = GLASS,
				reflectance = 0.15,
				t = 0.08,
				toT = 0.08,
				life = 30,
				spin = 9,
			})
		)
		table.insert(
			handles,
			FX.mesh(SHARD, {
				follow = p,
				cf = tip,
				size = Vector3.new(0.5, 9.6, 0.5),
				color = WHITE,
				t = 0,
				toT = 0,
				life = 30,
			})
		)
		table.insert(
			handles,
			FX.mesh(piece("ak_helix", "spiral"), {
				follow = p,
				cf = tip * CFrame.new(0, -1.5, 0),
				size = Vector3.new(3.4, 10, 3.4),
				color = RIME,
				material = GLASS,
				t = 0.3,
				toT = 0.3,
				life = 30,
				spin = -16,
			})
		)
		table.insert(
			handles,
			FX.mesh(piece("ak_torus", "ring"), {
				follow = p,
				cf = tip * CFrame.new(0, 3.5, 0),
				size = Vector3.new(4.4, 0.45, 4.4),
				color = WHITE,
				toColor = NGLOW,
				t = 0.1,
				toT = 0.1,
				life = 30,
			})
		)
	end
	local lastPos = p.Position
	local look = p.CFrame.LookVector
	local travelled, nextMark, marks = 0, 5, 0
	local alive = true
	local ticker = FX.tick(30, function()
		if not alive or p.Parent == nil then
			return
		end
		local pos = p.Position
		local step = pos - lastPos
		if step.Magnitude > 1e-3 then
			look = step.Unit
		end
		travelled += step.Magnitude
		lastPos = pos
		if travelled < nextMark then
			return
		end
		nextMark = travelled + 6.5
		marks += 1
		if FX.detail(pos, mine) <= 0 then
			return
		end
		local prev = FX.others
		FX.others = others
		local ok, err = pcall(function()
			local back = pos - look * 4
			coldRing(c, back, look, 1, 4.2, 0.5)
			local side = look:Cross(UP)
			side = if side.Magnitude > 1e-3 then side.Unit else Vector3.xAxis
			local g = FX.ground(back, nil, 16)
			if g.hit and FX.quality() > 0.35 then
				for s = -1, 1, 2 do
					local h = rnd(5, 8.5)
					spire(
						c,
						g.pos + side * s * rnd(1.2, 2.4),
						UP + side * s * 0.6 + look * 0.5,
						h,
						{
							hold = 1.25 + rnd(0, 0.3),
							rise = 0.06,
							quiet = (marks + s) % 3 ~= 0,
							out = side * s,
							silent = s > 0,
						}
					)
				end
				if marks % 2 == 0 then
					frost(c, g, 3.4, 2.2, false)
				end
			end
			chunks(c, back, 1, 0.45, 6, -look + UP * 0.4, true, 0.8)
		end)
		FX.others = prev
		if not ok then
			alive = false
			oops(err)
		end
	end)
	local function stop()
		alive = false
		ticker.stop()
		for _, h in handles do
			FX.release(h)
		end
		table.clear(handles)
	end
	local function impact(where: Vector3, _onFighter: boolean?, _hold: number?)
		stop()
		spearBurst(c, where, look)
	end
	return impact, stop
end

-- ------------------------------------------------------------------ C: Glacier Floor

local function glacierFloor(c: Ctx)
	local spec = c.spec
	local hitAt = spec.hitAt
	local radius = math.max(spec.radius, 8)
	ArtKit.charge(c, { color = GLOW, seconds = hitAt, strength = 0.7 })
	-- anticipation: the cold is drawn in. Rings of air close on the caster, light creeps along cracks under the feet
	local start = math.max(0.02, c.late)
	at(c, start, function()
		local r = ArtKit.root(c)
		local span = hitAt - start
		if not r or span < 0.06 then
			return
		end
		local g = ArtKit.ground(c, r.Position)
		local torus = piece("ak_torus", "ring")
		for k = 0, 1 do
			FX.mesh(torus, {
				cf = FX.onGround(g) * CFrame.new(0, 0.5 + k * 0.8, 0),
				size = Vector3.new(radius * (2 - k * 0.5), 0.5, radius * (2 - k * 0.5)),
				toSize = Vector3.new(3, 0.7, 3),
				color = NRIME,
				toColor = NGLOW,
				t = 0.8,
				toT = 0.1,
				life = span * (1 - k * 0.25),
				delay = k * span * 0.25,
				ease = "in",
			})
		end
		if ArtKit.has("ak_crack") then
			FX.mesh("ak_crack", {
				cf = FX.onGround(g, rnd(0, TAU)) + g.normal * 0.08,
				size = Vector3.new(2, 0.14, 2),
				toSize = Vector3.new(radius * 0.9, 0.14, radius * 0.9),
				color = NGLOW,
				toColor = WHITE,
				t = 0.5,
				toT = 0,
				life = span,
				ease = "out",
			})
		end
		mist(c, g.pos + UP * 0.5, 1.6)
		for _, name in { "LeftHand", "RightHand" } do
			later(span * 0.5, function()
				glint(c, ArtKit.hand(c, name), 1.6, 2)
			end)
		end
	end)
	-- release: the floor flash-freezes out to the hit's edge, and three rings of spires race out with it
	at(c, hitAt, function()
		local r = ArtKit.root(c)
		if not r then
			return
		end
		local g = ArtKit.ground(c, r.Position)
		local back = -flat(r.CFrame.LookVector)
		local stand = 2.1 -- how long the glacier holds before it starts to go
		iceSheet(c, g, radius, stand + 0.9)
		frost(c, g, radius * 1.1, stand + 2.6)
		ArtKit.flare(c, g.pos + UP * 2, 7, NGLOW, 0.3)
		ArtKit.dome(c, {
			at = g.pos,
			r0 = 2,
			r1 = radius * 1.15,
			life = 0.5,
			color = RIME,
			t0 = 0.45,
			squash = 0.6,
		})
		coldRing(c, g.pos + UP * 0.5, UP, 1.5, radius * 1.5, 0.55)
		local rings = {
			{ r = 0.36, n = 7, lo = 3.2, hi = 4.8, lean = 0.3, gap = 0.55 },
			{ r = 0.66, n = 11, lo = 5.5, hi = 8, lean = 0.42, gap = 0.72 },
			{ r = 0.97, n = 15, lo = 8.5, hi = 12.5, lean = 0.55, gap = 2 },
		}
		for i, ring in rings do
			later((i - 1) * 0.07, function()
				-- the rim goes first when it collapses, the heart last
				spireRing(c, g, radius * ring.r, ring.n, {
					hold = stand + (3 - i) * 0.32 + rnd(0, 0.1) - (i - 1) * 0.07,
					lean = ring.lean,
					hLo = ring.lo,
					hHi = ring.hi,
					gap = back,
					gapCos = ring.gap,
					loud = 2,
					deep = if i == 3 then BODY:Lerp(DEEP, 0.35) else nil,
				})
				coldRing(
					c,
					g.pos + UP * 0.5,
					UP,
					radius * ring.r * 0.6,
					radius * ring.r * 1.15,
					0.3
				)
				if i > 1 then
					ArtKit.punch(c, g.pos, "light", GLOW)
				end
			end)
		end
		mist(c, g.pos + UP * 0.6, 4)
		ArtKit.groundWave(c, g, radius * 1.2, MIST, 0.6, T.frostMist, 0.9)
		spray(c, g.pos + UP * 1.5, 14, 1, 24, nil, 1)
		ArtKit.light(g.pos + UP * 4, GLOW, 40, 4, 0.5)
		ArtKit.punch(c, g.pos, "heavy", GLOW)
		-- while it stands: mist keeps rolling over the ice and glints run round the rim
		local k = 0
		ArtKit.every(c, stand, 0.22, function()
			k += 1
			local p = ArtKit.inDisc(g.pos, radius * 0.9) + UP * 0.6
			mist(c, p, 1.4)
			if k % 2 == 0 then
				local a = rnd(0, TAU)
				glint(c, ArtKit.onCircle(g.pos, radius * 0.95, a) + UP * rnd(5, 10), 1.6, 2)
			end
		end)
		-- the collapse: the cracks flash again, the air thumps, and what's left is frost and settling chunks
		later(stand, function()
			frost(c, g, radius, 2.6)
			coldRing(c, g.pos + UP * 0.5, UP, radius * 0.9, radius * 0.3, 0.5)
			ArtKit.punch(c, g.pos, "skill", GLOW)
		end)
		later(stand + 0.75, function()
			ArtKit.groundWave(c, g, radius, MIST, 0.7, T.frostMist, 0.8)
		end)
	end)
end

-- ------------------------------------------------------------------ V: Avalanche Crown

-- The crown of shards that orbits the caster's head through the charge, faster and bigger toward the release.
local function crownOrbit(c: Ctx, r: BasePart, span: number)
	local count = 8
	local glass: { Handle } = {}
	local cores: { Handle } = {}
	for k = 1, count do
		glass[k] = FX.mesh(SHARD, {
			cf = r.CFrame,
			size = Vector3.one * 0.1,
			color = BODY,
			material = GLASS,
			t = 0.1,
			toT = 0.1,
			life = span + 0.1,
		})
		cores[k] = FX.mesh(SHARD, {
			cf = r.CFrame,
			size = Vector3.one * 0.05,
			color = WHITE,
			t = 0,
			toT = 0,
			life = span + 0.1,
		})
	end
	run(c, span, function(e)
		if r.Parent == nil then
			return
		end
		local u = math.clamp(e / span, 0, 1)
		local grow = math.min(1, u * 1.6)
		local spin = e * 1.5 + u * u * 7
		local head = r.Position + UP * (4.6 + 1.2 * u)
		for k = 1, count do
			local a = spin + k / count * TAU
			local out = Vector3.new(math.cos(a), 0, math.sin(a))
			local d = (UP * 1.5 + out).Unit
			local len = (0.6 + 5 * grow) * (if k % 2 == 0 then 1 else 0.72)
			local w = 0.25 + 1.1 * grow
			local cf = ArtKit.along(head + out * (1.8 + 2 * u) + d * len * 0.4, d)
			local gp, cp = glass[k].part, cores[k].part
			gp.CFrame = cf
			gp.Size = Vector3.new(w, len, w)
			cp.CFrame = cf
			cp.Size = Vector3.new(w * 0.26, len * 0.86, w * 0.26)
		end
	end)
	later(span, function()
		-- on the release they fly up and out as lances and shatter in the air
		local head = r.Position + UP * 5.8
		for k = 1, count do
			FX.release(glass[k])
			FX.release(cores[k])
			local a = k / count * TAU
			local out = Vector3.new(math.cos(a), 0, math.sin(a))
			lance(c, head + out * 3.8, head + out * 15 + UP * 13, 5.6, 1.3, 0.2)
		end
	end)
end

local function avalancheCrown(c: Ctx)
	local spec = c.spec
	local hitAt = spec.hitAt
	local radius = math.max(spec.radius, 12)
	local times = ArtKit.pulses(spec)
	local t3 = times[#times] or hitAt
	local stand = 2.3 -- how long the crown stands after the last hit before it starts to come down
	ArtKit.charge(c, { color = GLOW, seconds = hitAt, strength = 1, dim = DIM })

	-- the charge: frost floods the ground, the sky pales, a crown of shards orbits the head
	local start = math.max(0.02, c.late)
	at(c, start, function()
		local r = ArtKit.root(c)
		local span = hitAt - start
		if not r or span < 0.12 then
			return
		end
		local g = ArtKit.ground(c, r.Position)
		FX.mesh("decal", {
			tex = "frost",
			cf = FX.onGround(g, rnd(0, TAU)),
			size = Vector3.new(4, 0.05, 4),
			toSize = Vector3.new(radius * 2.4, 0.05, radius * 2.4),
			color = NRIME,
			t = 0.5,
			toT = 0.05,
			life = span,
			ease = "out",
		})
		if ArtKit.has("ak_crack") then
			FX.mesh("ak_crack", {
				cf = FX.onGround(g, rnd(0, TAU)) + g.normal * 0.08,
				size = Vector3.new(3, 0.16, 3),
				toSize = Vector3.new(radius * 1.7, 0.16, radius * 1.7),
				color = NGLOW,
				toColor = WHITE,
				t = 0.6,
				toT = 0,
				life = span,
				ease = "out",
			})
		end
		crownOrbit(c, r, span)
		-- a halo of cold closing high overhead
		local torus = piece("ak_torus_fat", "ring")
		for k = 0, 1 do
			FX.mesh(torus, {
				cf = CFrame.new(g.pos + UP * (24 + k * 9)),
				size = Vector3.new(radius * (3.4 + k), 1, radius * (3.4 + k)),
				toSize = Vector3.new(radius * (1.3 + k * 0.5), 1.6, radius * (1.3 + k * 0.5)),
				color = NRIME,
				toColor = NGLOW,
				t = 0.9,
				toT = 0.25,
				life = span,
				ease = "in",
				spin = 0.6,
			})
		end
		-- motes of cold light lifted off the frost into the crown
		ArtKit.every(c, span - 0.05, 0.04, function()
			if r.Parent == nil then
				return
			end
			local from = ArtKit.inDisc(g.pos, radius * 0.85) + UP * 0.4
			if not ArtKit.seen(c, from) then
				return
			end
			FX.mesh("ball", {
				cf = CFrame.new(from),
				toCF = CFrame.new(r.Position + UP * 5.5),
				size = Vector3.one * 0.5,
				toSize = Vector3.one * 0.12,
				color = WHITE,
				toColor = NGLOW,
				t = 0,
				toT = 0.3,
				life = 0.36,
				ease = "in",
			})
		end)
		mist(c, g.pos + UP * 0.5, 3)
	end)
	-- small spires crack up out of the frost in the last third of the charge
	for i, f in { 0.6, 0.72, 0.82, 0.9, 0.96 } do
		at(c, hitAt * f, function()
			local r = ArtKit.root(c)
			if not r then
				return
			end
			local fwd = flat(r.CFrame.LookVector)
			local a = (i * 2.4) + rnd(-0.3, 0.3)
			local out = Vector3.new(math.cos(a), 0, math.sin(a))
			if out:Dot(fwd) < -0.5 then
				out = -out
			end
			local gp = ArtKit.ground(c, r.Position + out * radius * rnd(0.3, 0.7) + UP * 2)
			spire(c, gp.pos, UP + out * 0.4, rnd(3, 5) + i * 0.5, { hold = 0.3, rise = 0.05 })
			mist(c, gp.pos + UP * 0.5, 0.9)
		end)
	end

	local where: Ground? = nil
	local function floor(): (Ground?, Vector3)
		local r = ArtKit.root(c)
		if not r then
			return where, Vector3.new(0, 0, -1)
		end
		local g = where or ArtKit.ground(c, r.Position)
		where = g
		return g, flat(r.CFrame.LookVector)
	end
	-- when each ring comes down: the rim first, the crown round the caster last
	local function holdFor(t: number, order: number): number
		return (t3 - t) + stand + order * 0.45
	end

	-- hit 1: the crown round the caster, a column of light, the floor frozen out to the hit's edge
	at(c, times[1] or hitAt, function()
		local g, fwd = floor()
		if not g then
			return
		end
		local t = times[1] or hitAt
		ArtKit.dim(c, DIM, (t3 - t) + stand + 1.2, 0.6)
		iceSheet(c, g, radius, holdFor(t, 3))
		frost(c, g, radius * 1.15, holdFor(t, 3) + 3)
		spireRing(c, g, radius * 0.32, 9, {
			hold = function()
				return holdFor(t, 2) + rnd(0, 0.3)
			end,
			lean = 0.4,
			hLo = 11,
			hHi = 15.5,
			gap = -fwd,
			gapCos = 0.45,
			loud = 2,
			w = 0.17,
		})
		local col = g.pos + UP * 38
		FX.mesh("cylinder", {
			cf = ArtKit.alongX(col, UP),
			size = Vector3.new(76, 3.2, 3.2),
			toSize = Vector3.new(76, 0.3, 0.3),
			color = WHITE,
			toColor = NGLOW,
			t = 0,
			toT = 1,
			fadeAt = 0.4,
			life = 0.5,
			ease = "out",
		})
		FX.mesh("cylinder", {
			cf = ArtKit.alongX(col, UP),
			size = Vector3.new(76, 8, 8),
			toSize = Vector3.new(76, 1, 1),
			color = NGLOW,
			t = 0.6,
			toT = 1,
			life = 0.6,
			ease = "out",
		})
		ArtKit.flare(c, g.pos + UP * 13, 7, NGLOW, 0.3)
		coldRing(c, g.pos + UP * 0.6, UP, 2, radius * 1.5, 0.5)
		spray(c, g.pos + UP * 3, 16, 1.2, 30, nil, 1)
		mist(c, g.pos + UP * 0.6, 4)
		ArtKit.light(g.pos + UP * 6, GLOW, 50, 5, 0.6)
		ArtKit.punch(c, g.pos, "ultimate", GLOW)
	end)

	-- hit 2: the second ring, taller, and the snow starts to move
	if times[2] then
		at(c, times[2], function()
			local g, fwd = floor()
			if not g then
				return
			end
			local t = times[2]
			spireRing(c, g, radius * 0.66, 13, {
				hold = function()
					return holdFor(t, 1) + rnd(0, 0.35)
				end,
				lean = 0.48,
				hLo = 16,
				hHi = 24,
				gap = -fwd,
				gapCos = 0.7,
				deep = BODY:Lerp(DEEP, 0.3),
				w = 0.16,
			})
			coldRing(c, g.pos + UP * 0.6, UP, radius * 0.4, radius * 1.9, 0.5)
			ArtKit.groundWave(c, g, radius * 1.3, SNOW, 0.5, T.frostMist, 1.3)
			spray(c, g.pos + UP * 4, 14, 1.3, 34, nil, 1)
			ArtKit.punch(c, g.pos, "heavy", GLOW)
		end)
	end

	-- hit 3: the rim, the towering spires, and the avalanche crashing outward
	at(c, t3, function()
		local g, fwd = floor()
		if not g then
			return
		end
		local right = fwd:Cross(UP)
		spireRing(c, g, radius, 17, {
			hold = function()
				return holdFor(t3, 0) + rnd(0, 0.4)
			end,
			lean = 0.55,
			hLo = 22,
			hHi = 33,
			loud = 3,
			deep = BODY:Lerp(DEEP, 0.5),
			w = 0.15,
			stagger = 0.1,
		})
		-- the towers: off to both sides of the view and one dead ahead, the last things standing
		local towers = {
			{ d = (fwd * 0.82 - right * 0.57), h = 40, w = 7 },
			{ d = (fwd * 0.82 + right * 0.57), h = 45, w = 7.5 },
			{ d = fwd, h = 54, w = 9 },
		}
		for i, tw in towers do
			later(0.05 * i, function()
				local gp = ArtKit.ground(c, g.pos + tw.d * radius * 1.08 + UP * 2)
				spire(c, gp.pos, UP + tw.d * 0.16, tw.h, {
					hold = stand + 1.75 + i * 0.16,
					rise = 0.14,
					w = tw.w,
					deep = BODY:Lerp(GLACIER, 0.6),
					out = tw.d,
				})
				frost(c, gp, 7, 6)
				ArtKit.groundWave(c, gp, 9, SNOW, 0.5, T.frostMist, 1.2)
			end)
		end
		-- the avalanche: a wall of snow and ice thrown outward from the rim
		ArtKit.flare(c, g.pos + UP * 16, 9, NGLOW, 0.3)
		ArtKit.dome(c, {
			at = g.pos,
			r0 = radius,
			r1 = radius * 2.4,
			life = 0.5,
			color = RIME,
			t0 = 0.78,
		})
		coldRing(c, g.pos + UP * 0.8, UP, radius * 0.7, radius * 2.6, 0.7)
		coldRing(c, g.pos + UP * 7, UP, radius * 0.5, radius * 2, 0.6)
		ArtKit.groundWave(c, g, radius * 2.3, SNOW, 0.9, T.frostMist, 2.2)
		for q = 0, 5 do
			local a = q / 6 * TAU + rnd(0, 0.5)
			local out = Vector3.new(math.cos(a), 0, math.sin(a))
			local p = g.pos + out * radius * 0.9 + UP * 2.5
			if ArtKit.seen(c, p) then
				WaterFX.chunks({
					at = p,
					dir = out + UP * 0.55,
					speed = 36,
					count = ArtKit.n(c, 4, p, 1),
					size = 1.7,
					spread = 0.5,
					color = SNOW,
					material = ICE,
					round = true,
					ignore = c.model,
					rest = 2.6,
				})
				spray(c, p, 6, 1.5, 40, out, 0.6)
			end
		end
		ArtKit.light(g.pos + UP * 8, GLOW, 60, 5, 0.7)
		ArtKit.punch(c, g.pos, "ultimate", GLOW)

		-- while it stands: snow sifts down through the crown and mist rolls round its feet
		local tick = 0
		ArtKit.every(c, stand + 1.6, 0.11, function()
			tick += 1
			local p = ArtKit.inDisc(g.pos, radius * 1.2)
			if not ArtKit.seen(c, p) then
				return
			end
			FX.emit(CFrame.new(p + UP * rnd(9, 24)), T.frostMist, {
				count = 1,
				color = SNOW,
				scale = 0.9,
				area = Vector3.new(5, 1, 5),
			})
			if tick % 2 == 0 then
				mist(c, p + UP * 0.6, 2)
			end
			if tick % 3 == 0 then
				local a = rnd(0, TAU)
				glint(c, ArtKit.onCircle(g.pos, radius * rnd(0.4, 1), a) + UP * rnd(10, 26), 2.4, 2)
			end
			if tick % 4 == 0 then
				chunks(c, p + UP * rnd(14, 24), 1, 0.6, 3, -UP, true, 1.2)
			end
		end)
		-- the collapse, ring by ring: each goes with a thump and a roll of snow
		for order = 0, 2 do
			later(stand + order * 0.45, function()
				local rr = radius * (if order == 0 then 1 elseif order == 1 then 0.66 else 0.32)
				coldRing(c, g.pos + UP * 0.8, UP, rr * 0.8, rr * 1.5, 0.5)
				ArtKit.groundWave(c, g, rr * 1.4, SNOW, 0.6, T.frostMist, 1.4)
				ArtKit.punch(c, g.pos, if order == 0 then "heavy" else "skill", GLOW)
			end)
		end
		later(stand + 1.9, function()
			-- the towers come down last
			ArtKit.groundWave(c, g, radius * 1.8, SNOW, 0.9, T.frostMist, 2)
			frost(c, g, radius * 1.1, 4.5, false)
			ArtKit.punch(c, g.pos + fwd * radius, "heavy", GLOW)
		end)
	end)
end

-- ------------------------------------------------------------------ F: Ice Path

local function icePath(c: Ctx)
	local spec = c.spec
	local ride = ArtKit.ride(spec)
	at(c, spec.hitAt, function()
		local r = ArtKit.root(c)
		if not r then
			return
		end
		local g = ArtKit.ground(c, r.Position)
		-- ice blooms under the feet
		frost(c, g, 5.5, 2.4)
		iceSheet(c, g, 4.5, 1.2)
		glint(c, g.pos + UP * 0.8, 3, 4)
		coldRing(c, g.pos + UP * 0.4, UP, 0.8, 7, 0.4)
		for k = 1, 6 do
			local a = k / 6 * TAU + rnd(-0.2, 0.2)
			local out = Vector3.new(math.cos(a), 0, math.sin(a))
			spire(c, g.pos + out * 2.6, UP + out * 0.7, rnd(2.2, 3.6), {
				hold = 0.5 + rnd(0, 0.2),
				rise = 0.06,
				quiet = k % 2 == 0,
				out = out,
				silent = true,
			})
		end
		mist(c, g.pos + UP * 0.5, 1.6)
		ArtKit.punch(c, g.pos, "light", GLOW)

		-- the skate: a road of ice slabs laid under the feet, a wake of spikes thrown up either side
		local lastAt = r.Position
		local lastDir = flat(r.CFrame.LookVector)
		local laid = 0
		local stopped = false
		run(c, ride, function(e)
			if stopped then
				return
			end
			if r.Parent == nil then
				stopped = true
				return
			end
			local pos = r.Position
			local step = Vector3.new(pos.X - lastAt.X, 0, pos.Z - lastAt.Z)
			if step.Magnitude < 3.2 then
				return
			end
			lastAt = pos
			lastDir = step.Unit
			laid += 1
			if not ArtKit.seen(c, pos) then
				return
			end
			local gg = ArtKit.ground(c, pos)
			if not gg.hit or pos.Y - gg.pos.Y > 7 then
				return -- in the air: nothing to freeze
			end
			local side = lastDir:Cross(UP)
			local slab = CFrame.lookAt(gg.pos + UP * 0.14, gg.pos + UP * 0.14 + lastDir)
				* CFrame.Angles(0, rnd(-0.12, 0.12), 0)
			FX.mesh("block", {
				cf = slab,
				size = Vector3.new(1.5, 0.2, 2),
				toSize = Vector3.new(5, 0.26, 4.6),
				color = WHITE,
				toColor = BODY,
				material = GLASS,
				reflectance = 0.2,
				t = 0.3,
				toT = 0.3,
				life = 0.09,
				ease = "expo",
			})
			later(0.085, function()
				FX.mesh("block", {
					cf = slab,
					size = Vector3.new(5, 0.26, 4.6),
					color = BODY,
					material = GLASS,
					reflectance = 0.2,
					t = 0.3,
					toT = 1,
					fadeAt = 0.75,
					life = 2.4,
				})
			end)
			local s = if laid % 2 == 0 then 1 else -1
			spire(
				c,
				gg.pos + side * s * 2.7 - lastDir * 0.8,
				UP + side * s * 0.65 - lastDir * 0.55,
				rnd(2.2, 3.8),
				{
					hold = 1.1 + rnd(0, 0.3),
					rise = 0.06,
					quiet = laid % 3 ~= 0,
					out = side * s,
					silent = true,
				}
			)
			chunks(c, gg.pos + UP * 0.4, 1, 0.45, 8, UP - lastDir, true, 0.6)
			if laid % 2 == 0 then
				mist(c, gg.pos + UP * 0.4, 0.9)
				frost(c, gg, 3, 2.4, false)
			end
			if e > ride - 0.1 then
				stopped = true
			end
		end)
		-- the ride ends: the last of the ice under the feet cracks off
		later(ride, function()
			if r.Parent == nil then
				return
			end
			local ge = ArtKit.ground(c, r.Position)
			if ge.hit and r.Position.Y - ge.pos.Y < 7 then
				glint(c, ge.pos + UP * 0.6, 2.2, 3)
				spray(c, ge.pos + UP * 0.5, 6, 0.8, 12, lastDir * 0.5, 0.9)
				frost(c, ge, 4, 2.2)
				mist(c, ge.pos + UP * 0.5, 1.2)
			end
		end)
	end)
end

-- ------------------------------------------------------------------ M1: the frozen palms

local M1_PARTS: { { { string } } } = {
	{ { "LeftHand", "LeftUpperArm" } },
	{ { "RightHand", "RightUpperArm" } },
	{ { "RightHand", "RightUpperArm" } },
	{ { "LeftHand", "LeftUpperArm" }, { "RightHand", "RightUpperArm" } },
}

-- Water streams off the palm along its swing and freezes where it hangs, then shatters (WaterFX.body's freeze).
local function frozenTrail(c: Ctx, part: BasePart, span: number, w: number)
	if not WaterFX.on() or FX.detail(part.Position, c.mine) < 0.5 then
		return
	end
	local tr = FX.track(part, nil, 0.5)
	WaterFX.body({
		update = function(e)
			if e <= span then
				tr.record()
			end
		end,
		path = function(e, u)
			local over = math.max(0, e - span)
			return tr.at(over + u * math.min(0.22, e))
		end,
		width = function(e)
			return w * math.clamp(e / 0.05, 0.3, 1)
		end,
		life = span + 0.14,
		color = WATER,
		highlight = WHITE,
		thin = "far",
		freeze = 0.4,
		freezeColor = BODY,
		ignore = c.model,
		full = c.mine,
	})
end

local function m1(c: Ctx)
	local spec = c.spec
	local idx = math.clamp(spec.index, 1, 4)
	local hitAt = spec.hitAt
	local parts = M1_PARTS[idx]
	local big = spec.finisher or idx == 4
	local start = math.max(1 / 30, c.late)
	if hitAt - start > 0.05 then
		at(c, start, function()
			for _, pr in parts do
				local hp = ArtKit.part(c, pr[1])
				if hp then
					frozenTrail(c, hp, hitAt - start, if big then 1.5 else 1.3)
				end
			end
		end)
	end
	at(c, hitAt, function()
		local r = ArtKit.root(c)
		if not r or not ArtKit.seen(c, r.Position) then
			return
		end
		local fwd = flat(r.CFrame.LookVector)
		local right = fwd:Cross(UP)
		for _, pr in parts do
			local p = ArtKit.hand(c, pr[1])
			local base = ArtKit.part(c, pr[2])
			local d = if base and (p - base.Position).Magnitude > 0.1
				then (p - base.Position).Unit
				else fwd
			-- crystals jut off the palm along the arm's line, out past the body's outline
			local hold = if big then 0.45 else 0.32
			spire(
				c,
				p + d * 0.2,
				d,
				if big then 6.2 else 5.2,
				{ hold = hold, rise = 0.05, w = 1.4, out = d }
			)
			for s = -1, 1, 2 do
				local dd = (d + right * s * 0.75 + UP * 0.25).Unit
				spire(c, p + d * 0.1, dd, if big then 4.6 else 3.8, {
					hold = hold - 0.04,
					rise = 0.05,
					w = 1,
					quiet = true,
					out = dd,
					silent = true,
				})
			end
			for j = -1, 1 do
				local dd = (d + right * (j * 0.22) + UP * (math.abs(j) * 0.1)).Unit
				lance(c, p + d * 0.5, p + dd * (if big then 11 else 9), 3.4, 0.85, 0.1)
			end
			coldRing(c, p + d * 1.4, d, 0.6, if big then 4.4 else 3.3, 0.28)
			mist(c, p + d * 0.6, 0.8)
			chunks(c, p + d * 1.5, 2, 0.5, 9, d + UP * 0.5, true, 1)
		end
		if idx == 3 then
			-- the sweep freezes across the front: a low fan of crystals where the palm passed
			for k = 1, 4 do
				local a = (k - 2.5) * 0.42
				local d = fwd * math.cos(a) + right * math.sin(a)
				spire(c, r.Position + d * 3.2 + UP * 0.6, d + UP * 0.45, rnd(3.4, 4.6), {
					hold = 0.34,
					rise = 0.05,
					quiet = k % 2 == 0,
					out = d,
					silent = true,
				})
			end
		end
		if big then
			-- the finisher: the ground ahead freezes and a fan of spires bursts out of it
			local g = ArtKit.ground(c, r.Position + fwd * 4)
			frost(c, g, 5.5, 2.6)
			for k = 1, 5 do
				local a = (k - 3) * 0.3
				local d = fwd * math.cos(a) + right * math.sin(a)
				local gp = ArtKit.ground(c, r.Position + d * rnd(4.5, 7) + UP * 2)
				spire(c, gp.pos, UP + d * 0.55, rnd(5, 7.5), {
					hold = 0.7 + rnd(0, 0.15),
					rise = 0.06,
					quiet = k % 2 == 0,
					out = d,
				})
			end
			coldRing(c, g.pos + UP * 0.4, UP, 1, 8, 0.4)
			ArtKit.punch(c, g.pos, "heavy", GLOW)
		else
			ArtKit.punch(c, r.Position + fwd * 2, "light", GLOW)
		end
	end)
end

-- ------------------------------------------------------------------ hits on the victim

local TIER_SCALE: { [string]: number } = { light = 1, heavy = 1.6, finisher = 1.6, ultimate = 2.3 }

-- A crowd in the crown takes many hits at once: one victim shows the full catch at most every 0.45 s (a light one
-- between, nothing closer than 0.15 s), and at most six catches start in any 0.25 s window.
local lastHit: { [Model]: number } = setmetatable({}, { __mode = "k" }) :: any
local windowAt, windowCount = 0, 0

-- The victim frosts over and cracks: rime floods the body white, crystals jut out of it and hold, then burst off.
local function hitOn(victim: Model, spec: Spec?, at0: Vector3, mine: boolean, tier: string)
	local now = os.clock()
	local last = lastHit[victim]
	if last and now - last < 0.15 then
		return
	end
	if now - windowAt > 0.25 then
		windowAt, windowCount = now, 0
	end
	if windowCount >= 6 then
		return
	end
	windowCount += 1
	local soon = last ~= nil and now - last < 0.45 and tier ~= "ultimate"
	lastHit[victim] = now
	local c = ctxOf(victim, mine, at0)
	if not ArtKit.seen(c, at0) then
		return
	end
	local k = if soon then 1 else TIER_SCALE[tier] or 1.6
	local frozen = spec ~= nil and spec.status == "freeze"
	local chest = at0 + UP * 0.6
	glint(c, chest, 2 * k, 3)
	coldRing(c, at0 - UP * 1.8, UP, 0.6 * k, 3 * k, 0.4)
	mist(c, chest, 0.8 * k)
	spray(c, chest, math.floor(3 * k), 0.7 * k, 14, nil, 1)
	chunks(c, chest, math.floor(2 * k), 0.45 + 0.12 * k, 10 + 2 * k, UP, k < 1.5, 1.4)

	-- rime floods the body and thaws
	local thaw = if frozen then 1.1 else 0.3 + 0.22 * k
	local hl = Instance.new("Highlight")
	hl.FillColor = RIME
	hl.OutlineColor = GLOW
	hl.FillTransparency = 1
	hl.OutlineTransparency = 1
	hl.DepthMode = Enum.HighlightDepthMode.Occluded
	hl.Adornee = victim
	hl.Parent = FX.folder()
	run(c, thaw, function(e)
		local f = math.clamp(e / thaw, 0, 1)
		hl.FillTransparency = vis(0.25 + 0.75 * f * f)
		hl.OutlineTransparency = vis(0.1 + 0.9 * f)
	end)
	later(thaw + 0.1, function()
		hl:Destroy()
	end)

	-- crystals jut out of the body, ride it while they hold, and burst off
	local r = FX.rootOf(victim)
	if r and not soon then
		local count = if k >= 2.3 then 7 elseif k > 1 then 5 else 3
		local hold = if frozen then 0.95 else 0.3 + 0.2 * k
		for i = 1, ArtKit.n(c, count, at0, 2) do
			local a = i / count * TAU + rnd(-0.4, 0.4)
			local d = Vector3.new(math.cos(a), rnd(0.1, 0.9), math.sin(a)).Unit
			local len = rnd(1.8, 2.8) * k
			local w = 0.42 * k
			local off = Vector3.new(d.X * 0.5, rnd(-1, 1.2), d.Z * 0.5)
			local cf0 = ArtKit.along(off + d * len * 0.1, d)
			local cf1 = ArtKit.along(off + d * len * 0.45, d)
			FX.mesh(SHARD, {
				follow = r,
				cf = cf0,
				toCF = cf1,
				size = Vector3.new(w * 0.4, len * 0.3, w * 0.4),
				toSize = Vector3.new(w, len, w),
				color = WHITE,
				toColor = BODY,
				material = GLASS,
				t = 0.1,
				toT = 0.1,
				life = hold,
				ease = "expo",
			})
			FX.mesh(SHARD, {
				follow = r,
				cf = cf0,
				toCF = cf1,
				size = Vector3.new(w * 0.1, len * 0.25, w * 0.1),
				toSize = Vector3.new(w * 0.26, len * 0.85, w * 0.26),
				color = WHITE,
				toColor = NGLOW,
				t = 0,
				toT = 0,
				life = hold,
				ease = "expo",
			})
		end
		later(hold, function()
			if r.Parent == nil then
				return
			end
			local p = r.Position
			spray(c, p, math.floor(4 * k), 0.8 * k, 16, nil, 1)
			chunks(c, p, math.floor(2 * k), 0.5 + 0.1 * k, 11, UP, true, 1.4)
			mist(c, p, 0.7 * k)
			if k > 1 then
				glint(c, p + UP * 0.5, 1.6 * k, 2)
			end
		end)
	end
	local g = FX.ground(at0, victim, 12)
	if g.hit and (k > 1 or frozen) and not soon then
		frost(c, g, 1.6 + 1.1 * k, 2.4, k >= 2.3)
		if frozen then
			-- frozen to the floor: a cage of spires closes round the feet for the freeze
			for i = 1, 5 do
				local a = i / 5 * TAU + rnd(-0.2, 0.2)
				local out = Vector3.new(math.cos(a), 0, math.sin(a))
				spire(c, g.pos + out * 2.2, UP * 1.6 - out * 0.35, rnd(3.6, 5), {
					hold = 0.95,
					rise = 0.06,
					quiet = i % 2 == 0,
					out = out,
					silent = true,
				})
			end
		end
	end
end

-- ------------------------------------------------------------------ the module

local BY_ID: { [string]: (Ctx) -> () } = {
	ice_shards = iceShards,
	frost_spear = frostSpear,
	glacier_floor = glacierFloor,
	avalanche_crown = avalancheCrown,
	ice_path = icePath,
}
local BY_KEY: { [string]: (Ctx) -> () } = {
	z = iceShards,
	x = frostSpear,
	c = glacierFloor,
	v = avalancheCrown,
	f = icePath,
}

local function cast(c: Ctx)
	local fn = BY_ID[c.spec.id] or BY_KEY[c.spec.move]
	if fn then
		fn(c)
	end
end

local function nothing() end

local Ice: ArtsRegistry.ArtModule = {
	cast = function(c: Ctx)
		local ok, err = pcall(cast :: any, c)
		if not ok then
			oops(err)
		end
	end,
	m1 = function(c: Ctx)
		local ok, err = pcall(m1 :: any, c)
		if not ok then
			oops(err)
		end
	end,
	flies = { frost_spear = true },
	flight = function(
		move: string,
		d: number,
		p: BasePart,
		_pal: ArtKit.Palette,
		mine: boolean,
		others: boolean
	): ((Vector3, boolean?, number?) -> (), () -> ())
		if move == "frost_spear" then
			local ok, impact, stop = pcall(spearFlight, d, p, mine, others)
			if ok then
				return impact, stop
			end
			oops(impact)
		end
		return nothing, nothing
	end,
	-- Ice gets none of the server's effects (no blink, phase, shield, heal or form): CombatFX draws its defaults
	effect = function(_id: string, _at: Vector3, _target: Instance?): boolean
		return false
	end,
	hit = function(victim: Model, spec: Spec?, at0: Vector3, mine: boolean, tier: string)
		local prev = FX.others
		FX.others = not mine
		local ok, err = pcall(hitOn :: any, victim, spec, at0, mine, tier)
		FX.others = prev
		if not ok then
			oops(err)
		end
	end,
}

return Ice
