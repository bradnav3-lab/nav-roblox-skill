--!strict
-- Bow: the class's shots and moves (the styles and ranged overhaul, 2026-11-11; docs/ranged/bow.md, brief
-- docs/STYLES_RANGED_OVERHAUL.md). The owner asked for every ranged weapon to have its own animation and effect for its
-- regular shots, "and the rarer the weapon the more dramatic looking vfx". Everything a bow draws is a real arrow or
-- what the string does to the air:
--   * the draw: the string really pulled back to the drawing hand, an arrow nocked on it from the hand to the bow;
--   * the loose: the string snapping straight, a ring of air thrown off the bow across the aim, feather barbs;
--   * the arrow: a wooden shaft, a steel head and three fletchings that turn in flight, a thin streak behind it;
--     where it stops it is left stuck in (the ground, a wall, a body) and quivers;
--   * Charged Shot (Z): the draw builds on the string and the arrowhead, the loose throws a pressure cone and shock
--     rings down the line, and the bigger arrow flies on through whoever it hits;
--   * Arrow Rain (X): a volley loosed at the sky, then real arrows falling into the circle in a wave on every hit
--     pulse, sticking in the ground and quivering, dust where they land.
-- One move, four sizes (RangedKit.by): the same shapes at every rarity, bigger and with more layers; Rare and up the
-- look's garnish grown into an element that bursts and stays (KIND). Colours come from the weapon's look (the shaft
-- is wood on every bow). Times follow the server (spec.hitAt, spec.delay); everything runs on effect time.

local Players = game:GetService("Players")

local Client = script.Parent.Parent
local ArtKit = require(Client.ArtKit)
local FX = require(Client.FX)
local RangedKit = require(Client.RangedKit)
local T = require(Client.FXTemplates)
local VolumeFX = require(Client.VolumeFX)
local WaterFX = require(Client.WaterFX)

type Ctx = RangedKit.Ctx
type Flight = RangedKit.Flight
type Look = RangedKit.Look

local WHITE = Color3.new(1, 1, 1)
local WOOD = Color3.fromHex("#C9A46A") -- an arrow's shaft (tan, on every bow)
local STEEL = Color3.fromHex("#D9DDD2")
local UP = Vector3.yAxis
local TAU = math.pi * 2
local NEON = Enum.Material.Neon
local GLASS = Enum.Material.Glass
local by = RangedKit.by

-- ------------------------------------------------------------------ safety and small things

local warned = false
local function report(where: string, err: any)
	if not warned then
		warned = true
		warn(`[Ranged] Bow {where}: {err}`)
	end
end

-- A per-frame ticker drawn as its owner's (tickers run outside the cast, so they set FX.others themselves), guarded:
-- one that errors stops for good and never breaks FX's frame loop.
local function run(others: boolean, life: number, fn: (number) -> ()): FX.TickHandle
	local dead = false
	return FX.tick(life, function(e)
		if dead then
			return
		end
		local prev = FX.others
		FX.others = others
		local ok, err = pcall(fn :: any, e)
		FX.others = prev
		if not ok then
			dead = true
			report("tick", err)
		end
	end)
end

-- fn after `dt` seconds of effect time (keeps FX.others), guarded.
local function later(dt: number, fn: () -> ())
	FX.after(dt, function()
		local ok, err = pcall(fn :: any)
		if not ok then
			report("later", err)
		end
	end)
end

local function rnd(a: number, b: number): number
	return a + (b - a) * math.random()
end

local function unit(v: Vector3, default: Vector3): Vector3
	return if v.Magnitude > 1e-4 then v.Unit else default
end

local function flat(v: Vector3, default: Vector3): Vector3
	return unit(Vector3.new(v.X, 0, v.Z), default)
end

local function has(piece: string, fallback: string): string
	return if ArtKit.has(piece) then piece else fallback
end

-- Transparency for a piece set by hand (someone else's effects fade by the opacity setting).
local function vis(t: number): number
	local o = FX.settings.otherOpacity
	if FX.others and o < 1 then
		return t + (1 - t) * (1 - o)
	end
	return t
end

-- A part this module moves by hand every frame (a carrier for an arrow, half of a drawn string).
local function ownPart(): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Transparency = 1
	p.Size = Vector3.one * 0.2
	p.Parent = FX.folder()
	return p
end

-- The dust a spot of ground gives off: its own colour, greyed.
local function dustOf(g: FX.Ground): Color3
	local pale = Color3.fromRGB(200, 188, 166)
	return if g.hit then g.color:Lerp(pale, 0.55) else pale
end

local NOBODY = Instance.new("Model") -- the caster when there is none (a flight, a hit)
local NOSPEC: any = {}

-- A context for things drawn outside a cast (a flight, a hit): the weapon's look and tier, no caster.
local function ctxOf(item: string, mine: boolean, at: Vector3, model: Model?): Ctx
	local look = RangedKit.look(item)
	return {
		model = model or NOBODY,
		spec = NOSPEC,
		dir = Vector3.new(0, 0, -1),
		point = at,
		late = 0,
		mine = mine,
		pal = look.pal,
		item = item,
		class = "bow",
		tier = RangedKit.tier(item),
		look = look,
		held = nil,
	}
end

-- How long an arrow is, nock to tip: a regular one, or a Charged Shot's.
local function arrowLen(tier: number, charged: boolean): number
	return if charged then by(tier, 5.6, 6.4, 7.4, 8.6) else by(tier, 3.8, 4.2, 4.8, 5.4)
end

-- ------------------------------------------------------------------ the element (the garnish grown up, Rare and up)

type Kind = "air" | "fire" | "frost" | "arc" | "light"
local KIND: { [string]: Kind } = {
	fletch = "air",
	wind = "air",
	wood = "air",
	iron = "fire",
	ember = "fire",
	flame = "fire",
	firework = "fire",
	frost = "frost",
	ice = "frost",
	arcs = "arc",
	storm = "arc",
	lantern = "light",
	moon = "light",
	ring = "light",
}

local function kindOf(look: Look): Kind
	return KIND[look.garnish :: string] or "air"
end

-- ------------------------------------------------------------------ pieces

-- One 3D segment from p to q, w thick, thinning as it fades.
local function seg(
	p: Vector3,
	q: Vector3,
	w: number,
	color: Color3,
	toColor: Color3?,
	t: number,
	life: number,
	material: Enum.Material?
)
	local d = q - p
	local len = d.Magnitude
	if len < 1e-3 then
		return
	end
	FX.mesh("cylinder", {
		cf = ArtKit.alongX((p + q) / 2, d),
		size = Vector3.new(len, w, w),
		toSize = Vector3.new(len, w * 0.3, w * 0.3),
		color = color,
		toColor = toColor,
		material = material,
		t = t,
		toT = 1,
		fadeAt = 0.3,
		life = life,
	})
end

-- Feather barbs (the bow's garnish) thrown from p along v: they tumble and drift down as they clear.
local function barbs(c: Ctx, p: Vector3, v: Vector3, count: number, big: boolean?)
	local n = ArtKit.n(c, count, p, 0)
	if n <= 0 then
		return
	end
	local name = has("ak_feather", "block")
	local pal = c.pal
	local s = if big then 1.5 else 1
	for i = 1, n do
		local len = rnd(0.7, 1.1) * s
		FX.mesh(name, {
			cf = CFrame.new(p + VolumeFX.dir() * 0.4)
				* CFrame.Angles(rnd(0, TAU), rnd(0, TAU), rnd(0, TAU)),
			size = Vector3.new(len * 0.38, len, 0.07),
			color = if i % 3 == 0 then pal.core else pal.mid,
			toColor = pal.edge,
			material = Enum.Material.SmoothPlastic,
			t = 0,
			toT = 1,
			fadeAt = 0.6,
			life = rnd(0.8, 1.3),
			vel = v * rnd(0.5, 1.1) + VolumeFX.dir(0.3) * v.Magnitude * 0.45,
			grav = 16,
			tumble = Vector3.new(rnd(-7, 7), rnd(-7, 7), rnd(-7, 7)),
		})
	end
end

-- A whirl of barbs round the line through p along d (the garnish as a second body, Uncommon and up): they leave
-- in a spiral, carried along the shot.
local function whirl(c: Ctx, p: Vector3, d: Vector3, count: number, r: number)
	local n = ArtKit.n(c, count, p, 0)
	if n <= 0 then
		return
	end
	local name = has("ak_feather", "block")
	local side = unit(d:Cross(UP), Vector3.xAxis)
	local up = side:Cross(d)
	for i = 1, n do
		local a = i / n * TAU + rnd(-0.3, 0.3)
		local out = side * math.cos(a) + up * math.sin(a)
		local tangent = d:Cross(out)
		local len = rnd(0.9, 1.4)
		FX.mesh(name, {
			cf = ArtKit.blade(p + out * r * 0.4, tangent, out),
			size = Vector3.new(len * 0.38, len, 0.07),
			color = if i % 2 == 0 then c.pal.core else c.pal.mid,
			toColor = c.pal.edge,
			material = Enum.Material.SmoothPlastic,
			t = 0,
			toT = 1,
			fadeAt = 0.55,
			life = rnd(0.7, 1.1),
			vel = (tangent * 2.2 + out * 1.2 + d * rnd(1.5, 3.5)) * r * 2.2,
			grav = 12,
			tumble = Vector3.new(rnd(-5, 5), rnd(-9, 9), rnd(-5, 5)),
		})
	end
end

-- Soft dust off the ground under p.
local function dust(c: Ctx, p: Vector3, count: number, scale: number)
	local g = ArtKit.ground(c, p)
	if g.hit and math.abs(p.Y - g.pos.Y) < 14 then
		ArtKit.sheet(c, g.pos + Vector3.new(0, 0.5, 0), T.dustSoft, count, dustOf(g), scale)
	end
end

-- A mote of the weapon's light that hangs and drifts.
local function mote(c: Ctx, at: Vector3, vel: Vector3, size: number, life: number, rise: number)
	VolumeFX.puff({
		at = at,
		vel = vel,
		size = size,
		toSize = size * 0.3,
		life = life,
		colors = { WHITE, c.pal.mid, c.look.neon },
		alpha = { 0, 0.1, 0.25, 1 },
		rise = rise,
		drag = 2.2,
		minor = true,
	})
end

-- The element's burst at `at`, thrown along `dir` (Rare and up): s is its size (1 = a Rare's).
local function burst(c: Ctx, at: Vector3, dir: Vector3, s: number)
	if not ArtKit.seen(c, at) then
		return
	end
	local kind = kindOf(c.look)
	local pal = c.pal
	local d = unit(dir, UP)
	ArtKit.flare(c, at, 3 * s, pal.mid, 0.26)
	ArtKit.ring(c, {
		at = at,
		up = d,
		r0 = 0.6,
		r1 = 5 * s,
		life = 0.4,
		color = pal.core,
		toColor = pal.mid,
		height = 0.5 * s,
	})
	local n = ArtKit.n(c, 10 * s, at, 3)
	if kind == "fire" then
		for _ = 1, n do
			VolumeFX.puff({
				at = at + VolumeFX.dir() * 0.6 * s,
				vel = (d + VolumeFX.dir(0.4) * 0.8) * rnd(8, 18) * s,
				size = rnd(1, 1.8) * s,
				toSize = 0.3,
				life = rnd(0.4, 0.8),
				colors = { WHITE, pal.mid, pal.edge },
				alpha = { 0.1, 0.3, 1 },
				rise = 10,
				drag = 3,
				flicker = 0.4,
			})
		end
		ArtKit.sheet(c, at + UP, T.fireSmoke, 2, Color3.fromRGB(70, 62, 58), 0.8 * s)
	elseif kind == "frost" then
		WaterFX.chunks({
			at = at,
			dir = d,
			speed = 16 * s,
			count = n,
			size = 0.6 * s,
			spread = 0.9,
			color = pal.mid:Lerp(pal.edge, 0.25),
			rest = 1.6,
		})
		ArtKit.sheet(c, at, T.frostMist, 2, pal.core, 0.6 * s)
	elseif kind == "arc" then
		for _ = 1, math.max(3, n // 2) do
			ArtKit.bolt(c, at, at + (d * 0.5 + VolumeFX.dir(0.2)) * rnd(3, 6) * s, {
				width = 0.16 * s,
				color = pal.mid,
				life = 0.16,
				jag = 0.2,
				glow = false,
			})
		end
	elseif kind == "light" then
		for _ = 1, n do
			mote(c, at + VolumeFX.dir() * s, (d + VolumeFX.dir(0.5)) * rnd(3, 8), 0.5 * s, 1.2, 5)
		end
	else
		-- air: a second, clear pressure ring and a whirl of barbs
		ArtKit.ring(c, {
			at = at,
			up = d,
			r0 = 1,
			r1 = 7 * s,
			life = 0.5,
			color = pal.mid,
			material = GLASS,
			t0 = 0.3,
			height = 0.9 * s,
			delay = 0.04,
		})
		whirl(c, at, d, 8 * s, 1.6 * s)
	end
end

-- The element stays round `at` for `seconds` (Rare and up): what the burst left hanging.
local function linger(c: Ctx, at: Vector3, seconds: number, s: number)
	if seconds <= 0 or not ArtKit.seen(c, at) then
		return
	end
	local kind = kindOf(c.look)
	local nextAt = 0
	run(not c.mine, seconds, function(e)
		if e < nextAt then
			return
		end
		nextAt = e + 0.09 / math.max(FX.quality(), 0.35)
		local q = at + VolumeFX.dir(0.1) * rnd(0.5, 2.6) * s
		if kind == "fire" then
			VolumeFX.puff({
				at = q,
				vel = UP * rnd(2, 5),
				size = rnd(0.4, 0.8) * s,
				toSize = 0.15,
				life = 0.6,
				colors = { c.pal.core, c.pal.mid, c.pal.edge },
				alpha = { 0.1, 0.4, 1 },
				rise = 8,
				flicker = 0.5,
				minor = true,
			})
		elseif kind == "arc" then
			ArtKit.bolt(c, q, at + VolumeFX.dir() * 2 * s, {
				width = 0.12,
				color = c.pal.mid,
				life = 0.1,
				jag = 0.25,
				glow = false,
			})
		elseif kind == "air" then
			barbs(c, q + UP * 1.5, UP * 2, 1)
		else
			mote(c, q, VolumeFX.dir(0.6) * 2, 0.34 * s, 0.9, if kind == "frost" then -4 else 6)
		end
	end)
end

-- ------------------------------------------------------------------ the arrow

type ArrowOpts = {
	len: number, -- nock to tip
	tip: number, -- where the tip sits on the carrier's Z (negative = ahead of it)
	life: number,
	fade: number?, -- 0..1 of the life when it starts to fade away (nil = it never does: released by hand)
	lite: boolean?, -- two fletchings (one of a rain of many)
	head: boolean?, -- false: no head (it is buried)
	hot: boolean?, -- a Charged Shot's: the head glows
	turn: CFrame?, -- turned about the carrier's origin first (a fan of arrows on one string)
	to: CFrame?, -- with no `follow`: it flies from the base to here over its life, in a straight line
}

-- A real arrow: a wooden shaft, a steel head and its fletchings in the weapon's colours, lying along -Z of
-- `follow` (a carrier part it rides) or of `base` (a place in the world).
local function arrow(follow: BasePart?, base: CFrame, look: Look, o: ArrowOpts): { FX.Handle }
	local handles: { FX.Handle } = {}
	local L = o.len
	-- (stouter than a real arrow: at true proportions it was a hair from the camera behind, Studio round 1)
	local w = math.max(0.2, L * 0.06)
	local headLen = L * 0.24
	local headW = math.max(0.46, L * 0.12)
	local z0 = o.tip
	local turn = o.turn or CFrame.identity
	local pal = look.pal
	local toT = if o.fade then 1 else 0
	local function put(
		name: string,
		off: CFrame,
		size: Vector3,
		color: Color3,
		material: Enum.Material,
		t: number?,
		toColor: Color3?
	)
		local at = turn * off
		local opts: FX.MeshOpts = {
			cf = if follow then at else base * at,
			toCF = if not follow and o.to then o.to * at else nil,
			follow = follow,
			size = size,
			color = color,
			toColor = toColor,
			material = material,
			t = t or 0,
			toT = if o.fade then toT else t or 0,
			fadeAt = o.fade,
			life = o.life,
			ease = "linear",
		}
		table.insert(handles, FX.mesh(name, opts))
	end
	local withHead = o.head ~= false
	local s0 = if withHead then z0 + headLen * 0.7 else z0
	local shaftLen = z0 + L - s0
	put(
		"cylinder",
		CFrame.new(0, 0, s0 + shaftLen / 2) * CFrame.Angles(0, math.pi / 2, 0),
		Vector3.new(shaftLen, w, w),
		WOOD,
		Enum.Material.Wood
	)
	if withHead then
		put(
			has("ak_spike", "fx_shard"),
			CFrame.new(0, 0, z0 + headLen / 2) * CFrame.Angles(-math.pi / 2, 0, 0),
			Vector3.new(headW, headLen, headW),
			if o.hot then WHITE else STEEL:Lerp(pal.core, 0.4),
			if o.hot then NEON else Enum.Material.Metal,
			nil,
			if o.hot then pal.mid:Lerp(WHITE, 0.5) else nil
		)
		if o.hot then
			-- the glow round the head: half see-through, in the weapon's colour
			put(
				"ball",
				CFrame.new(0, 0, z0 + headLen * 0.6),
				Vector3.new(headW * 2.6, headW * 2.6, headLen * 2.4),
				look.neon,
				NEON,
				0.55
			)
		end
	end
	-- the fletchings: feathers standing out of the shaft, their tips swept back
	local feather = has("ak_feather", "block")
	local fl = L * 0.3
	local fw = math.max(0.7, L * 0.2)
	local r = w / 2 + fw * 0.27
	local count = if o.lite then 2 else 3
	for k = 1, count do
		local a = k / count * TAU + 0.5
		local out = Vector3.new(math.cos(a), math.sin(a), 0)
		put(
			feather,
			CFrame.fromMatrix(
				Vector3.new(out.X * r, out.Y * r, z0 + L - fl / 2 - L * 0.03),
				out,
				Vector3.zAxis,
				Vector3.new(out.Y, -out.X, 0)
			),
			Vector3.new(fw, fl, math.max(0.07, fw * 0.12)),
			if k == 1 and not o.lite then pal.core else pal.mid,
			Enum.Material.SmoothPlastic
		)
	end
	return handles
end

type StickOpts = {
	len: number,
	look: Look,
	others: boolean,
	hold: number, -- seconds it stays before it fades away
	lite: boolean?,
	follow: BasePart?, -- stuck in something that moves (a body)
	body: Model?, -- whose body that is: the arrow goes when they fall (a defeated enemy is hidden, not removed)
	bury: number?, -- studs of it inside (default a fifth)
}

-- An arrow left stuck in at `base` (its -Z the way it flew in), quivering to a stop. The head is buried.
local function stick(base: CFrame, o: StickOpts)
	local pin = ownPart()
	pin.CFrame = base
	local follow = o.follow
	local rel = if follow then follow.CFrame:ToObjectSpace(base) else nil
	arrow(pin, base, o.look, {
		len = o.len,
		tip = -(o.bury or o.len * 0.2),
		life = o.hold,
		fade = 0.8,
		lite = o.lite,
		head = false,
	})
	local amp, freq, phase = rnd(0.16, 0.26), rnd(34, 44), rnd(0, TAU)
	local QUIVER = 0.7
	local handle: FX.TickHandle? = nil
	handle = run(o.others, o.hold + 0.05, function(e)
		local cf = base
		if rel and follow then
			local body = o.body
			if
				not follow:IsDescendantOf(workspace) or (body and body:GetAttribute("EB_HP") == 0)
			then
				pin:Destroy()
				if handle then
					handle.stop()
				end
				return
			end
			cf = follow.CFrame * rel
		end
		if e < QUIVER then
			local a = amp * math.exp(-6 * e) * math.sin(freq * e)
			cf *= CFrame.Angles(a * math.cos(phase), a * math.sin(phase), 0)
		elseif not rel and handle then
			handle.stop() -- settled: nothing left to move
		end
		if pin.Parent then
			pin.CFrame = cf
		end
	end)
	later(o.hold + 0.1, function()
		pin:Destroy()
	end)
end

-- Where an arrow lands in the world: a puff of the ground's dust, a chip or two of it, a barb shaken loose.
local function thunk(c: Ctx, at: Vector3, normal: Vector3, s: number)
	if not ArtKit.seen(c, at) then
		return
	end
	local g = ArtKit.ground(c, at + UP)
	ArtKit.sheet(c, at + normal * 0.4, T.dustSoft, 1, dustOf(g), 0.3 * s)
	WaterFX.rocks({
		at = at + normal * 0.3,
		dir = normal,
		speed = 9 * s,
		count = ArtKit.n(c, 2 * s, at, 0),
		size = 0.3 * s,
		spread = 0.8,
		color = if g.hit then g.color else Color3.fromRGB(120, 110, 100),
		rest = 0.8,
		minor = true,
	})
end

-- ------------------------------------------------------------------ the bow in the hand

-- The held bow: its part (the weapon's mesh stands along its own Y in the left hand, its belly toward -Z and its
-- string on the +Z side: Combat/Weapons.show welds it with no turn), and in that part's space the string's two
-- ends, the string's middle at rest and the grip.
type Bow = { part: BasePart, a: Vector3, b: Vector3, mid: Vector3, grip: Vector3 }

local function bowOf(c: Ctx): Bow?
	local held = c.held
	if held and held.Parent then
		for _, ch in held:GetChildren() do
			if ch:IsA("MeshPart") then
				local hy, hz = ch.Size.Y * 0.46, ch.Size.Z / 2 - 0.05
				local bow: Bow = {
					part = ch,
					a = Vector3.new(0, hy, hz),
					b = Vector3.new(0, -hy, hz),
					mid = Vector3.new(0, 0, hz),
					grip = Vector3.new(0, 0, -hz),
				}
				return bow
			end
		end
	end
	local hand = ArtKit.part(c, "LeftHand")
	if hand then
		-- no mesh yet (the kit is still loading): the hunting bow's numbers in the hand's space
		return {
			part = hand,
			a = Vector3.new(0, 1.7, 0.05),
			b = Vector3.new(0, -2, 0.05),
			mid = Vector3.new(0, -0.15, 0.05),
			grip = Vector3.new(0, -0.15, -0.5),
		}
	end
	return nil
end

type DrawOpts = {
	len: number, -- the nocked arrow's length
	arrows: number?, -- how many on the string (a fan: Arrow Rain)
	hot: boolean?, -- the heads glow (a Charged Shot)
	build: number?, -- 0..1: how much the string thickens and brightens through the draw
}

-- The draw, from the cast's start to `seconds`: the string pulled back to the drawing hand and the arrow nocked on
-- it, both following the hands every frame. Gone on the release (the loose and the flight take over).
local function draw(c: Ctx, seconds: number, o: DrawOpts)
	local life = seconds - c.late
	local bow = bowOf(c)
	local hand = ArtKit.part(c, "RightHand")
	if not (bow and hand) or life < 0.05 or not ArtKit.seen(c, bow.part.Position) then
		return
	end
	local pal = c.pal
	local build = o.build or 0
	local halves = { ownPart(), ownPart() }
	for _, s in halves do
		s.Material = NEON
		s.Color = pal.core
		s.Transparency = vis(0.1)
	end
	local nock = ownPart()
	later(life, function()
		for _, s in halves do
			s:Destroy()
		end
		nock:Destroy()
	end)
	local rest0 = bow.part.CFrame:PointToWorldSpace(bow.mid)
	nock.CFrame = CFrame.lookAt(rest0, bow.part.CFrame:PointToWorldSpace(bow.grip))
	local count = o.arrows or 1
	for k = 1, count do
		local fan = if count > 1 then (k - (count + 1) / 2) * math.rad(7) else 0
		arrow(nock, nock.CFrame, c.look, {
			len = o.len,
			tip = -o.len,
			life = life,
			hot = o.hot,
			turn = CFrame.Angles(fan, 0, 0),
		})
	end
	local grab = math.min(0.07, life * 0.4) -- the string leaves its rest for the hand over this long
	run(not c.mine, life, function(e)
		if bow.part.Parent == nil or hand.Parent == nil then
			return
		end
		local cf = bow.part.CFrame
		local rest = cf:PointToWorldSpace(bow.mid)
		local pull = hand.Position - rest
		if pull.Magnitude > 4.6 then
			pull = pull.Unit * 4.6 -- (a hand flung wide: the string never stretches past a full draw)
		end
		local at = rest + pull * math.clamp(e / grab, 0, 1)
		local k = math.clamp(e / life, 0, 1)
		local w = 0.09 + 0.13 * build * k
		for i, s in halves do
			local tip = cf:PointToWorldSpace(if i == 1 then bow.a else bow.b)
			local d = at - tip
			if d.Magnitude > 1e-3 then
				s.Size = Vector3.new(d.Magnitude, w, w)
				s.CFrame = ArtKit.alongX((tip + at) / 2, d)
				s.Color = pal.core:Lerp(WHITE, build * k)
			end
		end
		local grip = cf:PointToWorldSpace(bow.grip)
		local aim = grip - at
		nock.CFrame = if aim.Magnitude > 0.4
			then CFrame.lookAt(at, grip)
			else CFrame.lookAt(at, at - cf.ZVector)
	end)
end

-- The loose: the string snaps straight and sings, a ring of air leaves the bow across the aim, barbs fly off the
-- string, and a thin lance of air runs out to where the arrow's flight begins. power 1 = a regular shot.
local function loose(c: Ctx, dir: Vector3, power: number)
	local bow = bowOf(c)
	local at = RangedKit.muzzle(c)
	if not ArtKit.seen(c, at) then
		return
	end
	local pal = c.pal
	local tier = c.tier
	if bow and bow.part.Parent then
		local span = (bow.a - bow.b).Magnitude
		for k = -1, 1 do
			-- the string, and its blur to either side as it rings
			FX.mesh("cylinder", {
				follow = bow.part,
				cf = CFrame.new(bow.mid + Vector3.new(0, 0, k * 0.16))
					* CFrame.Angles(0, 0, math.pi / 2),
				toCF = CFrame.new(bow.mid) * CFrame.Angles(0, 0, math.pi / 2),
				size = Vector3.new(span, 0.14, 0.14),
				toSize = Vector3.new(span, 0.05, 0.05),
				color = WHITE,
				toColor = pal.core,
				t = if k == 0 then 0 else 0.5,
				toT = 1,
				fadeAt = 0.3,
				life = if k == 0 then 0.22 else 0.12,
				ease = "back",
			})
		end
	end
	local r1 = by(tier, 2.2, 2.8, 3.4, 4.2) * power
	ArtKit.ring(c, {
		at = at + dir * 0.6,
		up = dir,
		r0 = 0.5,
		r1 = r1,
		life = 0.26,
		color = pal.mid,
		material = GLASS,
		t0 = 0.25,
		height = 0.55 * power,
	})
	ArtKit.ring(c, {
		at = at + dir * 0.9,
		up = dir,
		r0 = 0.4,
		r1 = r1 * 0.72,
		life = 0.18,
		color = WHITE,
		toColor = pal.mid,
		t0 = 0.1,
		height = 0.2 * power,
	})
	local origin = RangedKit.origin(c)
	seg(at, origin + dir * 4 * power, 0.3 * power, WHITE, pal.mid, 0.2, 0.12)
	barbs(c, at, -dir * 5 + UP * 4, by(tier, 2, 3, 4, 5) * power, power > 1)
end

-- ------------------------------------------------------------------ the regular shot

local function shot(c: Ctx)
	local hitAt = c.spec.hitAt
	draw(c, hitAt, { len = arrowLen(c.tier, false) })
	ArtKit.cue(c, hitAt, function()
		local root = ArtKit.root(c)
		if not root then
			return -- (the archer is gone: nothing to loose)
		end
		loose(c, flat(root.CFrame.LookVector, c.dir), 1)
		ArtKit.punch(c, RangedKit.muzzle(c), "light")
	end)
end

-- ------------------------------------------------------------------ Z: Charged Shot

-- A held, heavy draw: the string and the arrowhead fill with the weapon's colour and the air is drawn in to the
-- head; the loose throws a pressure cone and shock rings down the line (the arrow itself is `flight`'s).
local function chargedShot(c: Ctx)
	local tier = c.tier
	local pal = c.pal
	local hitAt = c.spec.hitAt
	local span = hitAt - c.late
	local L = arrowLen(tier, true)
	draw(c, hitAt, { len = L, hot = true, build = 1 })

	-- anticipation: a ring on the ground closing in under the stance, the air and barbs drawn in to the arrowhead
	if span > 0.06 then
		ArtKit.cue(c, 0.01, function()
			local root = ArtKit.root(c)
			if not root or not ArtKit.seen(c, root.Position) then
				return
			end
			local g = ArtKit.ground(c, root.Position)
			if g.hit then
				ArtKit.ring(c, {
					at = g.pos + UP * 0.25,
					r0 = by(tier, 4, 5, 6.5, 8),
					r1 = 1.2,
					life = span,
					color = pal.mid,
					toColor = pal.core,
					t0 = 0.55,
					height = 0.3,
					ease = "in",
				})
				ArtKit.sheet(c, g.pos + UP * 0.5, T.dustSoft, 1, dustOf(g), 0.4)
			end
		end)
		local bow = bowOf(c)
		if bow then
			-- the head's glow swelling on the bow's far side (the arrowhead sits just past the grip at full draw)
			FX.mesh("ball", {
				follow = bow.part,
				cf = CFrame.new(bow.grip + Vector3.new(0, 0, -0.5)),
				size = Vector3.one * 0.3,
				toSize = Vector3.one * by(tier, 1, 1.3, 1.8, 2.5),
				color = WHITE,
				toColor = pal.mid,
				t = 0.15,
				toT = 0.05,
				life = math.max(0.05, span),
				sizeEase = "in",
			})
			FX.mesh("ball", {
				follow = bow.part,
				cf = CFrame.new(bow.grip + Vector3.new(0, 0, -0.5)),
				size = Vector3.one * 0.6,
				toSize = Vector3.one * by(tier, 2.2, 2.9, 4, 5.6),
				color = c.look.neon,
				t = 0.8,
				toT = 0.5,
				life = math.max(0.05, span),
				sizeEase = "in",
			})
			local reach = by(tier, 2.4, 3, 3.8, 4.8)
			local nextAt = 0
			run(not c.mine, span, function(e)
				if e < nextAt or bow.part.Parent == nil then
					return
				end
				nextAt = e + 0.045 / math.max(FX.quality(), 0.35)
				local head = bow.part.CFrame:PointToWorldSpace(bow.grip + Vector3.new(0, 0, -0.5))
				if not ArtKit.seen(c, head) then
					return
				end
				local from = head + VolumeFX.dir(0.1) * reach
				local pullIn = (head - from) / 0.16
				VolumeFX.puff({
					at = from,
					vel = pullIn,
					size = rnd(0.3, 0.5),
					toSize = 0.1,
					life = 0.16,
					colors = { pal.mid, pal.core, WHITE },
					alpha = { 0.6, 0.2, 0 },
					minor = true,
				})
				if tier >= 2 then
					barbs(c, from, pullIn * 0.5, 1)
				end
			end)
		end
		if tier >= 3 then
			ArtKit.charge(
				c,
				{ color = pal.mid, seconds = hitAt, strength = by(tier, 0.4, 0.4, 0.6, 0.85) }
			)
		end
	end

	ArtKit.cue(c, hitAt, function()
		local root = ArtKit.root(c)
		if not root then
			return
		end
		local dir = flat(root.CFrame.LookVector, c.dir)
		local at = RangedKit.muzzle(c)
		loose(c, dir, 1.6)
		if not ArtKit.seen(c, at) then
			return
		end
		local from = RangedKit.origin(c)
		-- white-hot for a frame or two, then the weapon's colour
		ArtKit.flare(c, at + dir, by(tier, 2.2, 3, 4, 5.5), pal.mid, 0.2)
		-- the pressure cone: narrow at the bow, wide down the line
		local len = by(tier, 8, 11, 14, 19)
		local wide = by(tier, 4, 5.5, 7, 9.5)
		if ArtKit.has("ak_funnel") then
			FX.mesh("ak_funnel", {
				cf = ArtKit.along(from + dir * len * 0.2, dir),
				toCF = ArtKit.along(from + dir * len * 0.5, dir),
				size = Vector3.new(wide * 0.3, len * 0.4, wide * 0.3),
				toSize = Vector3.new(wide, len, wide),
				color = pal.mid,
				material = GLASS,
				t = 0.25,
				toT = 1,
				fadeAt = 0.35,
				life = 0.4,
				ease = "expo",
				spin = 5,
			})
			FX.mesh("ak_funnel", {
				cf = ArtKit.along(from + dir * len * 0.15, dir),
				toCF = ArtKit.along(from + dir * len * 0.36, dir),
				size = Vector3.new(wide * 0.15, len * 0.3, wide * 0.15),
				toSize = Vector3.new(wide * 0.5, len * 0.72, wide * 0.5),
				color = WHITE,
				toColor = pal.mid,
				t = 0.45,
				toT = 1,
				fadeAt = 0.2,
				life = 0.22,
				ease = "expo",
				spin = -8,
			})
		end
		-- shock rings standing across the line, each wider than the last (what the camera behind reads)
		local rings = by(tier, 2, 3, 4, 5)
		for k = 1, rings do
			local far = k / rings
			ArtKit.ring(c, {
				at = from + dir * len * (0.15 + 0.85 * far),
				up = dir,
				r0 = 0.6,
				r1 = wide * (0.35 + 0.5 * far),
				life = 0.3 + 0.1 * far,
				color = if k == 1 then WHITE else pal.core,
				toColor = pal.mid,
				t0 = 0.1 + 0.15 * far,
				height = 0.6,
				delay = 0.035 * (k - 1),
				fat = tier >= 4 and k == rings,
			})
		end
		-- the ground under the line: dust thrown out to both sides, and the scuff it leaves
		local g = ArtKit.ground(c, from + dir * 3)
		if g.hit and from.Y - g.pos.Y < 8 then
			-- (not a ring of dust round the archer: from the camera behind that was a brown cloud over the whole
			-- move, Studio rounds 1 and 2; two low puffs down the line instead)
			ArtKit.sheet(c, g.pos + dir * 2 + UP * 0.5, T.dustSoft, 2, dustOf(g), 0.4)
			ArtKit.sheet(c, g.pos + dir * len * 0.45 + UP * 0.5, T.dustSoft, 2, dustOf(g), 0.5)
			if tier >= 2 then
				local right = dir:Cross(UP)
				FX.mesh("decal", {
					tex = "scorch",
					cf = CFrame.fromMatrix(g.pos + UP * 0.06 + dir * len * 0.3, right, UP, -dir),
					size = Vector3.new(wide * 0.7, 0.05, len * 0.9),
					color = g.color:Lerp(Color3.new(0, 0, 0), 0.45),
					t = 0.35,
					toT = 1,
					fadeAt = 0.5,
					life = by(tier, 0.8, 1.2, 2, 2.6),
				})
			end
		end
		-- the garnish as a second body: barbs whirled off the string round the line
		if tier >= 2 then
			whirl(c, at + dir * 1.5, dir, by(tier, 0, 8, 11, 14), by(tier, 1, 1.3, 1.6, 2))
		end
		if tier >= 3 then
			burst(c, from + dir * 2.5, dir, by(tier, 1, 1, 1, 1.5))
			linger(c, from + dir * 3, by(tier, 0, 0, 1.6, 2.4), by(tier, 1, 1, 1, 1.4))
		end
		if tier >= 4 and c.mine then
			ArtKit.bloom(0.5, 0.03, 0.1, 0.5)
		end
		ArtKit.punch(c, at, by(tier, "light", "skill", "heavy", "heavy"), pal.mid)
		-- aftermath: barbs let go along the first of the line and drift down
		local n = 0
		ArtKit.every(c, by(tier, 0.4, 0.8, 1.2, 1.6), 0.12, function()
			n += 1
			barbs(c, from + dir * rnd(1, len * 0.6) + UP * rnd(0.5, 2), dir * 3 + UP, 1)
		end)
	end)
end

-- ------------------------------------------------------------------ X: Arrow Rain

-- An arrow of the rain flying from `from` to stick in at `to`, arriving `travel` seconds from now.
local function rainArrow(
	c: Ctx,
	from: Vector3,
	to: Vector3,
	travel: number,
	len: number,
	hold: number
)
	local d = unit(to - from, -UP)
	local base0 = CFrame.lookAt(from, from + d)
	local base1 = CFrame.lookAt(to, to + d)
	arrow(
		nil,
		base0,
		c.look,
		{ len = len, tip = -len * 0.2, life = travel, lite = true, to = base1 }
	)
	-- the streak it falls on
	local tail = math.min(9, (to - from).Magnitude * 0.3)
	FX.mesh("cylinder", {
		cf = ArtKit.alongX(from - d * (len + tail / 2), d),
		toCF = ArtKit.alongX(to - d * (len + tail / 2), d),
		size = Vector3.new(tail, 0.16, 0.16),
		color = c.pal.core,
		toColor = c.pal.mid,
		t = 0.45,
		toT = 0.45,
		life = travel,
		ease = "linear",
	})
	if hold <= 0 then
		return
	end
	local others = not c.mine
	later(travel, function()
		stick(base1, { len = len, look = c.look, others = others, hold = hold, lite = true })
	end)
end

-- A volley loosed at the sky on the hit frame; `spec.delay` later the arrows start to land: a wave on every hit
-- pulse, all over the circle, each arrow left stuck in the ground and quivering.
local function arrowRain(c: Ctx)
	local spec = c.spec
	local tier = c.tier
	local pal = c.pal
	local hitAt = spec.hitAt
	local delay = math.max(spec.delay or 0, 0.25)
	local pulses = ArtKit.pulses(spec)
	local R = if spec.radius and spec.radius > 0 then spec.radius else 12
	local fwd = ArtKit.basis(c)
	local g0 = ArtKit.ground(c, ArtKit.center(c) + UP * 3)
	local base = g0.pos
	local L = arrowLen(tier, false)
	local hold = by(tier, 1.2, 1.8, 2.4, 3)
	local lastLand = pulses[#pulses] or (hitAt + delay)
	-- the arrows come over the top from the archer's side: the sky they fall out of
	local sky = base + UP * 46 - fwd * 20

	draw(c, hitAt, { len = L, arrows = 3, build = 0.5 })

	-- the circle they will fall in, marked while they are in the air
	ArtKit.cue(c, 0.05, function()
		if not ArtKit.seen(c, base) then
			return
		end
		FX.mesh("decal", {
			tex = "ring",
			cf = FX.onGround(g0) * CFrame.new(0, 0.1, 0),
			size = Vector3.new(R * 2.1, 0.05, R * 2.1),
			color = pal.mid,
			t = 0.6,
			toT = 1,
			fadeAt = 0.85,
			life = math.max(0.2, lastLand + 0.2 - 0.05),
		})
	end)

	-- the loose: the fan leaves the string up and forward, shrinking into the sky
	ArtKit.cue(c, hitAt, function()
		if not ArtKit.root(c) then
			return
		end
		local at = RangedKit.muzzle(c)
		local toSky = unit(sky - at, UP)
		loose(c, toSky, 1.3)
		if not ArtKit.seen(c, at) then
			return
		end
		local right = fwd:Cross(UP)
		local n = math.max(3, ArtKit.n(c, by(tier, 4, 6, 8, 10), at, 3))
		for k = 1, n do
			local fan = (k - (n + 1) / 2) / n
			local d = unit(toSky + right * fan * 0.5 + UP * rnd(-0.05, 0.1), UP)
			local from = at + d * 2
			local to = at + d * rnd(52, 64)
			arrow(nil, CFrame.lookAt(from, from + d), c.look, {
				len = L,
				tip = -L * 0.2,
				life = 0.3,
				lite = true,
				to = CFrame.lookAt(to, to + d),
			})
			seg(from, from + d * 9, 0.22, WHITE, pal.mid, 0.3, 0.16)
		end
		whirl(c, at, toSky, by(tier, 0, 6, 9, 12), by(tier, 1, 1.2, 1.5, 1.8))
		dust(c, at - UP * 2, 2, 0.5)
		ArtKit.punch(c, at, by(tier, "light", "light", "skill", "skill"), pal.mid)
	end)

	-- the waves
	local perWave = by(tier, 5, 7, 9, 12)
	for i, t in pulses do
		local leave = t - delay
		ArtKit.cue(c, leave, function()
			if not ArtKit.seen(c, base) then
				return
			end
			local n = math.max(3, ArtKit.n(c, perWave, base, 3))
			local turn = rnd(0, TAU)
			for k = 1, n do
				-- spread over the whole circle (one near the middle, the rest on rings round it)
				local a = turn + k / n * TAU
				local rr = if k == 1 then rnd(0, R * 0.2) else R * rnd(0.3, 0.95)
				local spot = ArtKit.onCircle(base, rr, a)
				local g = ArtKit.ground(c, spot + UP * 4)
				if g.hit then
					-- (no ground under it: no arrow; on water it goes under instead of standing on it)
					local to = g.pos
					local from = sky + (to - base) * 0.6 + VolumeFX.dir() * 3
					local stays = if g.material == GLASS then 0 else hold + rnd(0, 0.5)
					rainArrow(c, from, to, delay + rnd(-0.05, 0.04), L, stays)
				end
			end
		end)
		ArtKit.cue(c, t, function()
			if not ArtKit.seen(c, base) then
				return
			end
			-- the wave lands: the air it pushed out over the ground, dust, barbs shaken off
			ArtKit.ring(c, {
				at = base + UP * 0.4,
				r0 = 1.5,
				r1 = R * 0.85,
				life = 0.3,
				color = pal.core,
				toColor = pal.mid,
				t0 = 0.45,
				height = 0.35,
			})
			for _ = 1, ArtKit.n(c, 3, base, 1) do
				local spot = ArtKit.inDisc(base, R * 0.8)
				local g = ArtKit.ground(c, spot + UP * 4)
				if g.hit and g.material ~= GLASS then
					thunk(c, g.pos, g.normal, 1.2)
				end
			end
			barbs(c, ArtKit.inDisc(base, R * 0.6) + UP * 1.5, UP * 6, by(tier, 1, 2, 3, 4))
			if tier >= 3 then
				burst(c, ArtKit.inDisc(base, R * 0.5) + UP * 1.2, UP, by(tier, 0.7, 0.7, 0.8, 1.1))
			end
			local last = i == #pulses
			ArtKit.punch(c, base, if i == 1 or last then "skill" else "light", pal.mid)
			if last then
				-- aftermath: the last dust rolls out, and Rare and up the element stays over the field of arrows
				ArtKit.groundWave(c, g0, R * 0.6, dustOf(g0), 0.4, nil, 0.45)
				if tier >= 3 then
					linger(c, base + UP * 1.5, by(tier, 0, 0, 2, 2.8), R / 4)
				end
			end
		end)
	end
end

-- ------------------------------------------------------------------ the flight

-- A hit this client drew on a fighter a moment ago, and an arrow that ended on a fighter and is waiting to learn
-- whose body it is in: the flight's end and the hit arrive as two messages, in either order.
type Waiting = {
	at: Vector3,
	dir: Vector3,
	t: number,
	len: number,
	look: Look,
	others: boolean,
	hold: number,
}
local recentHit: { [Model]: { t: number, at: Vector3 } } = setmetatable({}, { __mode = "k" }) :: any
local waiting: { Waiting } = {}
local stuckIn: { [Model]: number } = setmetatable({}, { __mode = "k" }) :: any
local CLAIM = 0.35

-- Leaves an arrow in `victim`, sticking out the way it came from.
local function stickIn(victim: Model, w: Waiting)
	local part = FX.partOf(victim, "UpperTorso") or FX.rootOf(victim)
	if not part or (stuckIn[victim] or 0) >= 4 then
		return
	end
	stuckIn[victim] = (stuckIn[victim] or 0) + 1
	local d = w.dir
	local side = unit(d:Cross(UP), Vector3.xAxis)
	local p = part.Position - d * 0.5 + side * rnd(-0.45, 0.45) + UP * rnd(-0.5, 0.6)
	stick(CFrame.lookAt(p, p + d), {
		len = w.len,
		look = w.look,
		others = w.others,
		hold = w.hold,
		follow = part,
		body = victim,
		bury = w.len * 0.3,
	})
	later(w.hold, function()
		stuckIn[victim] = math.max(0, (stuckIn[victim] or 1) - 1)
	end)
end

local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude
rayParams.RespectCanCollide = true

-- A shot in flight: a real arrow turning on its line with a thin streak behind it; a Charged Shot's is bigger,
-- its head glowing, and sheds pressure rings as it goes. Where it stops it is left stuck in and quivering.
local function flight(f: Flight): ((Vector3, boolean?, number?) -> (), () -> ())
	local look = f.look
	local pal = look.pal
	local tier = f.tier
	local charged = f.move == "charged_shot"
	local mine, others = f.mine, f.others
	local p = f.part
	local c = ctxOf(f.item, mine, p.Position)
	local L = math.max(arrowLen(tier, charged), f.d * 0.9)
	local handles: { FX.Handle } = {}
	local body: Part? = nil
	local seen = FX.detail(p.Position, mine) > 0
	local w = by(tier, 0.3, 0.36, 0.44, 0.55) * (if charged then 1.7 else 1)
	local tail = if charged then by(tier, 12, 14, 17, 20) else by(tier, 9, 11, 13, 15)
	-- built on the first frame the shot has moved: its carrier is made with no turn and only faces down the flight
	-- once CombatFX has stepped it (built at once, the arrow showed for a frame pointing the wrong way)
	local function build()
		local b = ownPart()
		b.CFrame = p.CFrame
		body = b
		handles = arrow(b, b.CFrame, look, { len = L, tip = -L / 2, life = 30, hot = charged })
		-- the streak: it grows in behind the arrow over the first of the flight (at full length from the string it
		-- would run back through the archer), then rides with it
		local turn = CFrame.Angles(0, math.pi / 2, 0)
		local GROW = 0.14
		local function streak(
			len: number,
			thick: number,
			color: Color3,
			t: number,
			material: Enum.Material?
		)
			table.insert(
				handles,
				FX.mesh("cylinder", {
					follow = b,
					cf = CFrame.new(0, 0, L / 2 + 0.2) * turn,
					toCF = CFrame.new(0, 0, L / 2 + len / 2) * turn,
					size = Vector3.new(0.4, thick, thick),
					toSize = Vector3.new(len, thick, thick),
					color = color,
					material = material,
					t = t,
					toT = t,
					life = GROW,
					ease = "linear",
				})
			)
			table.insert(
				handles,
				FX.mesh("cylinder", {
					follow = b,
					cf = CFrame.new(0, 0, L / 2 + len / 2) * turn,
					size = Vector3.new(len, thick, thick),
					toSize = Vector3.new(len, thick * 0.6, thick * 0.6),
					color = color,
					material = material,
					t = t,
					toT = t,
					life = 30,
					delay = GROW,
				})
			)
		end
		-- (a bright core inside the coloured streak: the arrow flies away end-on, and the streak alone, as thin and
		-- see-through as it first was, could not be found against sand or sky)
		streak(tail, w, pal.mid, 0.2)
		streak(tail * 0.55, w * 0.4, WHITE, 0.05)
		if charged then
			streak(tail * 0.7, w * 2.6, pal.core, 0.6, GLASS) -- the wake: the air it bends
		end
	end
	local dir = p.CFrame.LookVector
	local lastPos = p.Position
	local travelled, nextRing = 0, 6
	local spinRate = if charged then 16 else 11
	local alive = true
	local built = not seen
	local ticker = run(others, 30, function(e)
		if not alive or p.Parent == nil then
			return
		end
		local pos = p.Position
		local step = pos - lastPos
		if step.Magnitude > 1e-3 then
			dir = step.Unit
		end
		travelled += step.Magnitude
		lastPos = pos
		if not built and travelled > 1e-3 then
			built = true
			build()
		end
		if body then
			body.CFrame = p.CFrame * CFrame.Angles(0, 0, spinRate * e)
		end
		if travelled < nextRing then
			return
		end
		nextRing = travelled + (if charged then 11 else 26)
		if FX.detail(pos, mine) <= 0 then
			return
		end
		if charged then
			-- the pressure wake: a ring left standing across the line, and barbs torn off
			ArtKit.ring(c, {
				at = pos - dir * L * 0.5,
				up = dir,
				r0 = 0.7,
				r1 = by(tier, 3, 3.8, 4.8, 6.2),
				life = 0.38,
				color = pal.core,
				toColor = pal.mid,
				material = if travelled % 22 < 11 then GLASS else nil,
				t0 = 0.3,
				height = 0.5,
			})
			barbs(c, pos - dir * L, -dir * 6, 1)
			if tier >= 3 then
				mote(c, pos - dir * L, VolumeFX.dir() * 3, 0.6, 0.8, 2)
			end
		else
			barbs(c, pos - dir * L * 0.5, -dir * 5, 1)
		end
	end)
	local function stop()
		if not alive then
			return
		end
		alive = false
		if travelled > 1e-3 and p.Parent then
			dir = p.CFrame.LookVector
		else
			-- (it ended where it began, point blank: the carrier never turned; the archer's own facing stands in)
			local r = FX.rootOf(f.owner)
			if r then
				dir = r.CFrame.LookVector
			end
		end
		ticker.stop()
		for _, h in handles do
			FX.release(h)
		end
		table.clear(handles)
		if body then
			body:Destroy()
			body = nil
		end
	end
	local function impact(at: Vector3, onFighter: boolean?, _hold: number?)
		stop()
		if FX.detail(at, mine) <= 0 then
			return
		end
		local s = if charged then 1.6 else 1
		local hold = by(tier, 1.1, 1.5, 1.9, 2.4) * (if charged then 1.3 else 1)
		-- the streak closes up into where it stopped
		seg(at - dir * tail, at, w, pal.mid, pal.edge, 0.4, 0.14)
		if onFighter then
			-- in a body: `hit` draws the strike; the arrow is left in whoever it was
			local wait: Waiting = {
				at = at,
				dir = dir,
				t = FX.now(),
				len = L,
				look = look,
				others = others,
				hold = hold,
			}
			for victim, h in recentHit do
				local r = FX.rootOf(victim)
				if r and wait.t - h.t < CLAIM and (r.Position - at).Magnitude < 9 then
					recentHit[victim] = nil
					stickIn(victim, wait)
					return
				end
			end
			table.insert(waiting, wait)
			later(CLAIM, function()
				local i = table.find(waiting, wait)
				if i then
					table.remove(waiting, i)
				end
			end)
			return
		end
		-- in the world: the thing it flew into, else the ground it came down on, else it flies on out of sight
		rayParams.FilterDescendantsInstances = if f.owner
			then { FX.folder(), f.owner }
			else { FX.folder() }
		local reach = f.d / 2 + 3
		local ray = workspace:Raycast(at - dir * 1.5, dir * (reach + 1.5), rayParams)
		local spot: Vector3? = nil
		local normal = UP
		local into = dir
		if ray then
			spot, normal = ray.Position, ray.Normal
		else
			local g = FX.ground(at, f.owner, 16)
			if g.hit then
				-- it drops the last of the way: nose down into the ground a little ahead
				local ahead = math.clamp((at.Y - g.pos.Y) * 0.8, 0.5, 8)
				local g2 = FX.ground(at + flat(dir, dir) * ahead, f.owner, 20)
				if g2.hit then
					spot, normal = g2.pos, g2.normal
					into = unit(g2.pos - at, dir)
					if into.Y > -0.35 then
						into = unit(into - UP * 0.6, -UP)
					end
				end
			end
		end
		if not spot then
			-- nothing to stick in: the arrow carries on, shrinking away
			local to = at + dir * 26
			arrow(nil, CFrame.lookAt(at, at + dir), look, {
				len = L,
				tip = -L / 2,
				life = 0.22,
				fade = 0.3,
				to = CFrame.lookAt(to, to + dir),
			})
			return
		end
		local land: Vector3 = spot
		local drop = (land - at).Magnitude
		local travel = math.clamp(drop / 150, 0, 0.14)
		local function stuck()
			stick(CFrame.lookAt(land, land + into), {
				len = L,
				look = look,
				others = others,
				hold = hold,
				bury = L * (if charged then 0.3 else 0.22),
			})
			thunk(c, land, normal, s)
			barbs(c, land - into * L * 0.7, -into * 3 + UP * 3, by(tier, 1, 2, 3, 4))
			ArtKit.ring(c, {
				at = land + normal * 0.2,
				up = normal,
				r0 = 0.3,
				r1 = by(tier, 1.6, 2, 2.6, 3.4) * s,
				life = 0.24,
				color = pal.core,
				toColor = pal.mid,
				t0 = 0.3,
				height = 0.25,
			})
			if charged then
				dust(c, land, 3, 0.8)
				ArtKit.punch(c, land, "light")
				if tier >= 3 then
					burst(c, land + normal, normal, by(tier, 0.8, 0.8, 0.9, 1.3))
					linger(c, land + normal, by(tier, 0, 0, 1.5, 2.2), 1)
				end
			end
		end
		if travel > 0.03 then
			arrow(nil, CFrame.lookAt(at, at + into), look, {
				len = L,
				tip = -L * 0.22,
				life = travel,
				to = CFrame.lookAt(land, land + into),
			})
			later(travel, stuck)
		else
			stuck()
		end
	end
	return impact, stop
end

-- ------------------------------------------------------------------ hits on the victim

-- Who cast which bow move a moment ago (a victim's or an onlooker's client only knows a hit landed).
-- `over` = when the move's last hit has landed: until then a regular shot does not take its place (the rain is
-- still falling when its archer can shoot again, and its later pulses must still draw as the rain).
local lastCast: { [Model]: { id: string, at: number, over: number } } = setmetatable(
	{},
	{ __mode = "k" }
) :: any

local function recentCast(victim: Model, at: Vector3): (string, BasePart?)
	local best, bestRoot = "", nil :: BasePart?
	local bestD = 160
	local now = FX.now()
	for model, cast in lastCast do
		local r = FX.rootOf(model)
		if model ~= victim and r and now - cast.at < 2.5 then
			local d = (r.Position - at).Magnitude
			if d < bestD then
				best, bestRoot, bestD = cast.id, r, d
			end
		end
	end
	return best, bestRoot
end

-- An arrow lands on `victim`: a hard small flash where it goes in, a ring of air across its line, splinters of
-- light out the far side and barbs off the fletching; the arrow is left in the body. A Charged Shot goes through:
-- a lance of light out the far side, bigger rings in and out; Arrow Rain drives arrows down into them.
local function hit(
	victim: Model,
	spec: any,
	at: Vector3,
	mine: boolean,
	_tier: string,
	item: string
)
	-- (CombatFX clears FX.others for a hit on this player: it is drawn in full, like this player's own)
	local c = ctxOf(item, mine or not FX.others, at, victim)
	if not ArtKit.seen(c, at) then
		return
	end
	local look, tier, pal = c.look, c.tier, c.pal
	local id, caster = recentCast(victim, at)
	if type(spec) == "table" and type(spec.id) == "string" then
		id = spec.id
	end
	local me = Players.LocalPlayer
	local from = if mine and me then FX.rootOf(me.Character) else caster
	local cam = workspace.CurrentCamera
	local away = if from
		then unit(at - (from.Position + UP * 1.2), Vector3.new(0, 0, -1))
		elseif cam then flat(at - cam.CFrame.Position, Vector3.new(0, 0, -1))
		else Vector3.new(0, 0, -1)
	local others = FX.others
	local L = arrowLen(tier, false)

	if id == "arrow_rain" then
		-- from above: an arrow driven down into them, a ring of air on the ground under their feet
		local down = unit(-UP + flat(away, away) * 0.3 + VolumeFX.dir() * 0.15, -UP)
		stickIn(victim, {
			at = at,
			dir = down,
			t = FX.now(),
			len = L,
			look = look,
			others = others,
			hold = by(tier, 1, 1.3, 1.6, 2),
		})
		seg(at - down * 9, at, 0.3, WHITE, pal.mid, 0.2, 0.14)
		FX.mesh("ball", {
			cf = CFrame.new(at),
			size = Vector3.one * 0.5,
			toSize = Vector3.one * by(tier, 1.6, 2, 2.6, 3.4),
			color = WHITE,
			toColor = pal.mid,
			t = 0,
			toT = 1,
			fadeAt = 0.2,
			life = 0.14,
			ease = "expo",
		})
		local g = ArtKit.ground(c, at)
		if g.hit and at.Y - g.pos.Y < 8 then
			ArtKit.ring(c, {
				at = g.pos + UP * 0.3,
				r0 = 0.8,
				r1 = by(tier, 2.6, 3.2, 4, 5),
				life = 0.3,
				color = pal.core,
				toColor = pal.mid,
				t0 = 0.3,
				height = 0.3,
			})
		end
		barbs(c, at + UP, UP * 5 - down * 2, by(tier, 2, 3, 4, 5))
	elseif id == "charged_shot" then
		-- through and out the far side
		local reach = by(tier, 7, 9, 12, 15)
		seg(at - away * 2, at + away * reach, by(tier, 0.5, 0.6, 0.8, 1.1), WHITE, pal.mid, 0, 0.24)
		seg(
			at - away * 2,
			at + away * reach * 0.8,
			by(tier, 1.2, 1.5, 2, 2.8),
			look.neon,
			pal.edge,
			0.55,
			0.2
		)
		ArtKit.flare(c, at, by(tier, 2.4, 3, 3.8, 5), pal.mid, 0.2)
		for k = 0, 1 do
			-- in, then out the back a beat later and wider
			ArtKit.ring(c, {
				at = at + away * (k * 2.2 - 0.6),
				up = away,
				r0 = 0.6,
				r1 = by(tier, 3, 3.8, 4.8, 6.2) * (1 + 0.35 * k),
				life = 0.32 + 0.08 * k,
				color = if k == 0 then WHITE else pal.core,
				toColor = pal.mid,
				material = if k == 1 then GLASS else nil,
				t0 = 0.1 + 0.2 * k,
				height = 0.6,
				delay = 0.04 * k,
				fat = tier >= 4,
			})
		end
		whirl(c, at, away, by(tier, 4, 7, 10, 13), by(tier, 0.9, 1.1, 1.4, 1.8))
		dust(c, at + away * 2, 2, 0.6)
	else
		-- a regular arrow: it goes in
		local r1 = by(tier, 2.2, 2.8, 3.6, 4.6)
		FX.mesh("ball", {
			cf = CFrame.new(at),
			size = Vector3.one * 0.5,
			toSize = Vector3.one * r1 * 0.7,
			color = WHITE,
			toColor = pal.mid,
			t = 0,
			toT = 1,
			fadeAt = 0.2,
			life = 0.14,
			ease = "expo",
		})
		ArtKit.ring(c, {
			at = at - away * 0.4,
			up = away,
			r0 = 0.4,
			r1 = r1,
			life = 0.26,
			color = WHITE,
			toColor = pal.mid,
			t0 = 0.1,
			height = 0.4,
		})
		-- splinters of light out the far side, the way the arrow was going
		local spike = has("ak_spike", "fx_shard")
		for _ = 1, ArtKit.n(c, by(tier, 2, 3, 4, 5), at, 1) do
			local d = unit(away + VolumeFX.dir() * 0.45, away)
			local len = rnd(1.6, 2.6) * r1 / 2.8
			FX.mesh(spike, {
				cf = ArtKit.along(at + d * 0.6, d),
				toCF = ArtKit.along(at + d * (0.9 + len * 0.6), d),
				size = Vector3.new(0.3, len * 0.4, 0.3),
				toSize = Vector3.new(0.1, len, 0.1),
				color = WHITE,
				toColor = pal.mid,
				t = 0,
				toT = 1,
				fadeAt = 0.3,
				life = 0.2,
				ease = "expo",
			})
		end
		barbs(c, at - away * 0.8, -away * 5 + UP * 3, by(tier, 2, 3, 4, 5))
		-- the arrow itself: left in them (the flight's end says which way it came; either message may be first)
		local now = FX.now()
		local claimed = false
		for i, w in waiting do
			if now - w.t < CLAIM and (w.at - at).Magnitude < 9 then
				table.remove(waiting, i)
				stickIn(victim, w)
				claimed = true
				break
			end
		end
		if not claimed then
			recentHit[victim] = { t = now, at = at }
		end
	end
	-- (the rain bursts once a wave in its cast: a burst per body per pulse would be dozens)
	if tier >= 3 and id ~= "arrow_rain" then
		burst(c, at + UP * 0.5, away, by(tier, 0.7, 0.7, 0.8, 1.15))
		linger(c, at, by(tier, 0, 0, 0.6, 1), 0.8)
	end
	if tier >= 4 and id ~= "arrow_rain" then
		ArtKit.ring(c, {
			at = at,
			up = away,
			r0 = 1,
			r1 = 7,
			life = 0.4,
			color = pal.mid,
			height = 0.7,
			fat = true,
		})
	end
end

-- ------------------------------------------------------------------ the module

local function cast(c: Ctx)
	local spec = c.spec
	local now = FX.now() - c.late
	local was = lastCast[c.model]
	if not (was and spec.move == "m1" and was.id ~= "m1" and now < was.over) then
		local pulses = ArtKit.pulses(spec)
		local over = now + (pulses[#pulses] or spec.hitAt) + 0.25
		lastCast[c.model] = { id = spec.id, at = now, over = over }
	end
	-- (a bow move added later draws as the nearest of the three: an aimed area as a rain, a held shot as a charged one)
	if spec.move ~= "m1" and (spec.id == "arrow_rain" or spec.kind == "area") then
		arrowRain(c)
	elseif spec.move ~= "m1" and (spec.id == "charged_shot" or spec.holdAim) then
		chargedShot(c)
	else
		shot(c)
	end
end

return { cast = cast, flight = flight, hit = hit }
