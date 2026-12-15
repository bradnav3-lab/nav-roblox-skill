--!strict
-- Gust (air, the starter Art): its own module, rebuilt to the Arts' bar on 2026-12-04 (the user: "overhaul the four
-- starter fire, earth, water, and wind powers ... follow the same overhaul method"). The concept and every move's
-- beats are in docs/arts/gust.md. Before this, Gust was drawn by PowerFX's `gust` (2026-11-04: painted wind strips
-- and puffs, a plain glass cylinder for the tornado).
--
-- The wind, made visible. Nothing here is cloud or rain (Cloud), a storm of water (Tempest), lightning or rings of
-- sound: it is clear moving air, seen the way real air is, by what it bends and what it carries.
--   air      tinted glass volumes that bend the world behind them (gusts, pressure fronts, the funnel's walls)
--   lines    thin white streaks racing with the wind, and white ribbons wound round anything that spins
--   carried  leaves, dust and grit swept up, whirled round and let go; rock and crust torn up by the tornado
--   light    pale rings on the hard beats
-- Motion: draw in, release, spin, scatter, settle.
--
-- Drawn as the caster's (cue, tickers), on effect time only, far casts skipped (ArtKit.seen/n).

local ArtKit = require(script.Parent.Parent.ArtKit)
local ArtTools = require(script.Parent.Parent.ArtTools)
local ArtsRegistry = require(script.Parent.Parent.ArtsRegistry)
local FX = require(script.Parent.Parent.FX)
local T = require(script.Parent.Parent.FXTemplates)
local VolumeFX = require(script.Parent.Parent.VolumeFX)
local WaterFX = require(script.Parent.Parent.WaterFX)

type Ctx = ArtKit.Ctx
type Spec = ArtKit.Spec

-- ------------------------------------------------------------------ Gust's palette

local WHITE = Color3.fromHex("#FFFFFF")
local PALE = Color3.fromHex("#E4FBF4")
local MINT = Color3.fromHex("#9FEAD6")
local TEAL = Color3.fromHex("#3FB7A6") -- the glass's tint: dark enough to read against a bright sky
local STORM = Color3.fromRGB(96, 150, 150) -- the tornado's wall
local DUSTY = Color3.fromRGB(200, 190, 166)
local LEAVES = {
	Color3.fromHex("#6FBF4A"),
	Color3.fromHex("#B9D94A"),
	Color3.fromHex("#4E9A3C"),
	Color3.fromHex("#D9B84A"),
}
local ROCK = Color3.fromRGB(120, 116, 112)
local DIM = Color3.fromRGB(150, 205, 200)

local PAL: ArtKit.Palette = { core = WHITE, mid = MINT, edge = TEAL }

local NEON = Enum.Material.Neon
local GLASS = Enum.Material.Glass
local UP = Vector3.yAxis
local TAU = math.pi * 2

local rnd = ArtTools.rnd
local kit = ArtTools.kit("Gust")
local guard, cue, tick, every = kit.guard, kit.cue, kit.tick, kit.every
local groundAt = ArtTools.groundAt

-- ------------------------------------------------------------------ pieces

-- A gust: a body of clear tinted air that rolls out, swells and thins away.
local function air(
	at: Vector3,
	vel: Vector3,
	size: number,
	life: number,
	drag: number?,
	minor: boolean?
)
	VolumeFX.puff({
		at = at,
		vel = vel,
		size = size * 0.5,
		toSize = size,
		life = life,
		colors = { PALE, MINT, TEAL },
		alpha = { 0.5, 0.68, 1 },
		material = GLASS,
		rise = 2,
		drag = drag or 2.5,
		minor = minor,
	})
end

-- A wind line: a thin white streak that races from `from` along `dir` for `len` studs and is gone.
local function streak(
	c: Ctx,
	from: Vector3,
	dir: Vector3,
	len: number,
	w: number,
	life: number,
	delay: number?
)
	if not ArtKit.seen(c, from) then
		return
	end
	local l = len * rnd(0.35, 0.6)
	FX.mesh("cylinder", {
		cf = ArtKit.alongX(from + dir * l * 0.5, dir),
		toCF = ArtKit.alongX(from + dir * (len - l * 0.3), dir),
		size = Vector3.new(l * 0.4, w, w),
		toSize = Vector3.new(l, w * 0.4, w * 0.4),
		color = WHITE,
		toColor = PALE,
		material = NEON,
		t = 0.15,
		toT = 1,
		fadeAt = 0.4,
		life = life,
		delay = delay,
		ease = "out",
	})
end

-- A fan of wind lines from `from` round `dir`.
local function streaks(
	c: Ctx,
	from: Vector3,
	dir: Vector3,
	len: number,
	count: number,
	spread: number,
	w: number?
)
	for i = 1, ArtKit.n(c, count, from, 3) do
		local d = (dir + VolumeFX.dir() * spread).Unit
		streak(
			c,
			from + VolumeFX.dir() * 0.8,
			d,
			len * rnd(0.7, 1.15),
			w or 0.22,
			rnd(0.2, 0.34),
			i * 0.008
		)
	end
end

-- A leaf caught in the wind: thrown, tumbling, drifting down slowly.
local function leaf(c: Ctx, at: Vector3, vel: Vector3, life: number?)
	if not ArtKit.seen(c, at) then
		return
	end
	local s = rnd(0.7, 1.2)
	local name = if ArtKit.has("ak_feather") then "ak_feather" else "block"
	FX.mesh(name, {
		cf = CFrame.new(at) * ArtTools.spinCF(),
		size = Vector3.new(s * 0.42, s, 0.06),
		color = LEAVES[math.random(1, #LEAVES)],
		material = Enum.Material.SmoothPlastic,
		t = 0,
		toT = 1,
		fadeAt = 0.8,
		life = life or rnd(1.1, 2),
		vel = vel,
		grav = 14,
		tumble = Vector3.new(rnd(-9, 9), rnd(-9, 9), rnd(-9, 9)),
	})
end

local function leaves(
	c: Ctx,
	at: Vector3,
	dir: Vector3,
	speed: number,
	count: number,
	spread: number?
)
	for _ = 1, ArtKit.n(c, count, at, 2) do
		leaf(
			c,
			at + VolumeFX.dir() * 1.2,
			(dir + VolumeFX.dir() * (spread or 0.7)).Unit * speed * rnd(0.5, 1.2)
		)
	end
end

local function dust(c: Ctx, at: Vector3, count: number, scale: number)
	ArtKit.sheet(c, at, T.dustSoft, count, DUSTY, scale * 0.75)
end

local function grit(c: Ctx, at: Vector3, dir: Vector3, speed: number, count: number, size: number?)
	if not ArtKit.seen(c, at) or not WaterFX.earthOn() then
		return
	end
	WaterFX.rocks({
		at = at,
		dir = dir,
		speed = speed,
		count = ArtKit.n(c, count, at, 1),
		size = size or 0.4,
		spread = 0.8,
		color = ROCK,
		ignore = c.model,
		rest = 1,
		minor = true,
	})
end

-- A ring of pressure racing out: a pale wash of light and the air bent behind it.
local function gale(c: Ctx, at: Vector3, r0: number, r1: number, life: number, up: Vector3?)
	if r1 <= 8 then
		-- (the torus's band widens with its radius: past about 8 studs a white one lay on the ground like paint)
		ArtKit.ring(c, {
			at = at,
			up = up,
			r0 = r0,
			r1 = r1,
			life = life,
			color = WHITE,
			toColor = MINT,
			height = math.max(0.25, r1 * 0.03),
			t0 = 0.4,
		})
	end
	ArtKit.ring(c, {
		at = at,
		up = up,
		r0 = r0,
		r1 = r1 * 1.2,
		life = life * 1.15,
		color = MINT,
		material = GLASS,
		height = math.max(0.7, r1 * 0.12),
		t0 = 0.45,
		fat = true,
	})
end

-- A burst of air at `at`: a glass front blown out, a ring, wind lines, gusts rolling away.
-- `bare` leaves out the glass front and the rolling gusts (round glass shapes: beside the Air Shield they read as
-- soap bubbles) and keeps the ring and the wind lines.
local function pop(c: Ctx, at: Vector3, r: number, up: Vector3?, bare: boolean?)
	if not ArtKit.seen(c, at) then
		return
	end
	if not bare then
		FX.mesh("ball", {
			cf = CFrame.new(at),
			size = Vector3.one * r * 0.5,
			toSize = Vector3.one * r * 2,
			color = MINT,
			material = GLASS,
			t = 0.45,
			toT = 1,
			fadeAt = 0.2,
			life = 0.26,
			ease = "expo",
		})
	end
	gale(c, at, r * 0.3, r * 1.6, 0.3, up)
	streaks(c, at, up or UP, r * 2, math.floor(5 + r) * (if bare then 2 else 1), 1.2)
	if bare then
		return
	end
	for _ = 1, ArtKit.n(c, math.floor(3 + r * 0.6), at, 2) do
		local d = VolumeFX.dir(0.2)
		air(at + d * r * 0.3, d * r * rnd(4, 7), r * rnd(0.6, 0.9), rnd(0.3, 0.45), 4)
	end
end

type WhirlOpts = {
	h: number,
	r: number, -- its radius at the top
	life: number,
	follow: BasePart?, -- it rides this part (its foot at the part's centre)
	lift: number?, -- with `follow`: studs below the part its foot sits
}

-- A whirl: a funnel of bent air with white ribbons wound round it, spinning. On its own it stands at `at`; with
-- `follow` it rides a part.
local function whirl(c: Ctx, at: Vector3, o: WhirlOpts)
	if not ArtKit.seen(c, at) then
		return
	end
	local funnel = if ArtKit.has("ak_funnel") then "ak_funnel" else "spiral"
	local h, d = o.h, o.r * 2
	local base = if o.follow then CFrame.new(0, -(o.lift or 0), 0) else CFrame.new(at)
	local function rise(k: number): CFrame
		return base * CFrame.new(0, h * k, 0)
	end
	local grow = math.min(0.22, o.life * 0.3)
	local hold = math.max(0.05, o.life - grow - 0.35)
	for i, s in
		{
			{ d = 1, color = STORM, mat = GLASS, t = 0.5, spin = 6 },
			{ d = 0.8, color = PALE, mat = NEON, t = 0.86, spin = -9 },
		}
	do
		ArtTools.staged(funnel, {
			cf = rise(0.05),
			size = Vector3.new(d * s.d * 0.4, h * 0.1, d * s.d * 0.4),
			color = s.color,
			material = s.mat,
			follow = o.follow,
			spin = s.spin,
			delay = (i - 1) * 0.02,
			stages = {
				{
					life = grow,
					toCF = rise(0.5),
					toSize = Vector3.new(d * s.d, h, d * s.d),
					t = s.t,
					toT = s.t,
					ease = "out",
				},
				{ life = hold, t = s.t, toT = s.t },
				{
					life = 0.35,
					toSize = Vector3.new(d * s.d * 1.5, h * 1.1, d * s.d * 1.5),
					toT = 1,
				},
			},
		})
	end
	if ArtKit.has("ak_helix") then
		for k = 0, 1 do
			local hd = d * (0.72 + 0.2 * k)
			ArtTools.staged("ak_helix", {
				cf = rise(0.05) * CFrame.Angles(0, k * math.pi, 0),
				size = Vector3.new(hd * 0.4, h * 0.1, hd * 0.4),
				color = WHITE,
				material = NEON,
				follow = o.follow,
				spin = 13 - k * 4,
				stages = {
					{
						life = grow,
						toCF = rise(0.45) * CFrame.Angles(0, k * math.pi, 0),
						toSize = Vector3.new(hd, h * 0.86, hd),
						toColor = PALE,
						t = 0.6,
						toT = 0.6,
						ease = "out",
					},
					{ life = hold, t = 0.6, toT = 0.66 },
					{ life = 0.3, toSize = Vector3.new(hd * 1.6, h, hd * 1.6), toT = 1 },
				},
			})
		end
	end
end

-- Wind laid along a body part's swing: gusts left in the air behind it, a white line now and then.
local function sweep(c: Ctx, partName: string, life: number, width: number)
	ArtTools.along(kit, c, partName, life, width * 0.5, function(at, dir)
		air(at, dir * 4, width, 0.24, 3, true)
		if math.random() < 0.5 then
			streak(c, at, dir, width * 3, 0.16, 0.2)
		end
	end)
end

-- Wind drawn in to a point from all round it: lines and gusts that fly inward.
local function drawIn(c: Ctx, to: () -> Vector3, r: number, life: number, rate: number)
	every(c, life, rate, function()
		local target = to()
		if not ArtKit.seen(c, target) then
			return
		end
		local from = target + VolumeFX.dir(0.1) * r * rnd(0.7, 1.1)
		streak(c, from, (target - from).Unit, (target - from).Magnitude, 0.16, 0.2)
		if math.random() < 0.3 then
			leaf(c, from, (target - from) * 3, 0.4)
		end
	end)
end

-- Dust and leaves kicked up off the ground at g in a ring.
local function kick(c: Ctx, g: FX.Ground, r: number, count: number)
	if not ArtKit.seen(c, g.pos) then
		return
	end
	ArtKit.groundWave(c, g, r, DUSTY, 0.35, T.dustSoft, 0.45 + r * 0.03)
	for _ = 1, ArtKit.n(c, count, g.pos, 2) do
		local a = rnd(0, TAU)
		local out = Vector3.new(math.cos(a), 0, math.sin(a))
		leaf(c, g.pos + out * rnd(0.5, r * 0.5) + UP * 0.5, out * rnd(8, 16) + UP * rnd(8, 18))
	end
	grit(c, g.pos + UP * 0.4, UP, 16, math.floor(count * 0.4), 0.35)
end

-- ------------------------------------------------------------------ Z: Air Palm

-- Wind winds down the arm into the palm; the palm fires it: a cone of bent air down the line, rings racing through
-- it, and at the far end the air bursts and a whirl stands up out of the dust.
local function airPalm(c: Ctx)
	local spec = c.spec
	local hitT = spec.hitAt
	local reach = math.max(spec.range, 8) + 2
	ArtKit.charge(c, { color = MINT, seconds = hitT, strength = 0.5 })
	cue(c, 0, function()
		local hand = ArtKit.part(c, "RightHand")
		local r = ArtKit.root(c)
		if not hand or not r or not ArtKit.seen(c, r.Position) then
			return
		end
		drawIn(c, function()
			return ArtKit.hand(c, "RightHand")
		end, 6, hitT - 0.03, 0.018)
		if ArtKit.has("ak_helix") then
			ArtTools.staged("ak_helix", {
				cf = CFrame.new(0, 0.6, 0),
				size = Vector3.new(4.5, 3, 4.5),
				color = WHITE,
				material = NEON,
				follow = hand,
				spin = 18,
				stages = {
					{
						life = hitT,
						toSize = Vector3.new(1.6, 2.2, 1.6),
						t = 0.5,
						toT = 0.15,
						ease = "in",
					},
					{ life = 0.06, toSize = Vector3.new(5, 1, 5), toT = 1 },
				},
			})
		end
		ArtTools.staged("ball", {
			cf = CFrame.new(0, -0.5, 0),
			size = Vector3.one * 0.5,
			color = MINT,
			material = GLASS,
			follow = hand,
			stages = {
				{ life = hitT, toSize = Vector3.one * 2.4, t = 0.45, toT = 0.3, ease = "in" },
				{ life = 0.05, toSize = Vector3.one * 4, toT = 1 },
			},
		})
		local g = groundAt(c, r.Position)
		every(c, hitT, 0.06, function(e)
			local a = e * 14
			dust(c, ArtKit.onCircle(g.pos, 3.4 - 2 * e / hitT, a) + UP * 0.5, 1, 0.6)
		end)
	end)
	cue(c, hitT, function()
		local r = ArtKit.root(c)
		if not r then
			return
		end
		local fwd, right = ArtKit.basis(c)
		local hand = ArtKit.hand(c, "RightHand")
		local d = (fwd + UP * 0.04).Unit
		local from = hand + d * 0.6
		if not ArtKit.seen(c, from) then
			return
		end
		-- the cone: bent air blown out from the palm, widening down the line
		local funnel = if ArtKit.has("ak_funnel") then "ak_funnel" else "ball"
		for i, s in
			{
				{ w = 9, color = STORM, mat = GLASS, t = 0.45 },
				{ w = 6.5, color = PALE, mat = NEON, t = 0.85 },
			}
		do
			FX.mesh(funnel, {
				cf = ArtKit.along(from + d * 1.5, d),
				toCF = ArtKit.along(from + d * reach * 0.5, d),
				size = Vector3.new(s.w * 0.3, 3, s.w * 0.3),
				toSize = Vector3.new(s.w, reach, s.w),
				color = s.color,
				material = s.mat,
				t = s.t,
				toT = 1,
				fadeAt = 0.45,
				life = 0.3 + 0.04 * i,
				ease = "expo",
				spin = if i == 1 then 10 else -14,
			})
		end
		for i = 1, 4 do
			local at = from + d * reach * (0.12 + 0.22 * i)
			FX.after(0.025 * i, function()
				gale(c, at, 0.8, 1.6 + i * 1.3, 0.28, d)
			end)
		end
		streaks(c, from, d, reach * 1.2, 12, 0.22, 0.26)
		for i = 1, ArtKit.n(c, 6, from, 3) do
			air(
				from + d * i,
				d * reach * rnd(3, 5) + VolumeFX.dir() * 3,
				rnd(2, 3.2),
				rnd(0.3, 0.45),
				4
			)
		end
		ArtKit.punch(c, from + d * 3, "skill", MINT)
		-- the trench it blows along the ground
		local feet = groundAt(c, r.Position)
		for i = 1, 4 do
			local gp = groundAt(c, feet.pos + fwd * reach * i / 4)
			FX.after(0.03 * i, function()
				dust(c, gp.pos + UP * 0.6, 1, 0.9 + i * 0.12)
				leaf(c, gp.pos + UP, (fwd + right * rnd(-1, 1) + UP).Unit * rnd(10, 20))
			end)
		end
		-- the far end: the air bursts and a whirl stands up out of the dust (what the camera behind sees)
		FX.after(0.08, function()
			guard("tip", function()
				local tip = from + d * reach
				local gt = groundAt(c, tip)
				pop(c, tip, 6.5, d)
				whirl(c, gt.pos, { h = 20, r = 6, life = 1.2 })
				kick(c, gt, 8, 12)
				leaves(c, gt.pos + UP * 2, UP, 26, 10, 0.5)
				ArtKit.punch(c, tip, "heavy", MINT)
			end)
		end)
	end)
end

-- ------------------------------------------------------------------ X: Gust Shot

-- The charge: a ball of spinning wind wound up between the hands. (The flight and the burst are Gust.flight:
-- CombatFX flies the shot.)
local function gustShot(c: Ctx)
	local hitT = c.spec.hitAt
	ArtKit.charge(c, { color = MINT, seconds = hitT, strength = 0.5 })
	cue(c, 0, function()
		local hand = ArtKit.part(c, "RightHand")
		if not hand or not ArtKit.seen(c, hand.Position) then
			return
		end
		drawIn(c, function()
			return ArtKit.hands(c)
		end, 6, hitT - 0.03, 0.016)
		local off = CFrame.new(0, -0.6, -0.9)
		ArtTools.staged("ball", {
			cf = off,
			size = Vector3.one * 0.6,
			color = MINT,
			material = GLASS,
			follow = hand,
			stages = {
				{ life = hitT, toSize = Vector3.one * 3.4, t = 0.4, toT = 0.3, ease = "in" },
				{ life = 0.05, toSize = Vector3.one * 4.5, toT = 1 },
			},
		})
		for k = 0, 2 do
			local tilt = CFrame.Angles(k * 1.05, 0, k * 0.7)
			ArtTools.staged(if ArtKit.has("ak_torus") then "ak_torus" else "ring", {
				cf = off * tilt,
				size = Vector3.new(1, 0.2, 1),
				color = WHITE,
				material = NEON,
				follow = hand,
				spin = 16 + k * 5,
				stages = {
					{
						life = hitT,
						toSize = Vector3.new(4.2, 0.28, 4.2),
						toColor = PALE,
						t = 0.35,
						toT = 0.2,
						ease = "in",
					},
					{ life = 0.06, toSize = Vector3.new(7, 0.2, 7), toT = 1 },
				},
			})
		end
	end)
	cue(c, hitT, function()
		local fwd = ArtKit.basis(c)
		local p = ArtKit.hands(c) + fwd * 1.2
		if not ArtKit.seen(c, p) then
			return
		end
		gale(c, p, 0.8, 5, 0.26, fwd)
		streaks(c, p, -fwd, 6, 8, 0.8)
		local r = ArtKit.root(c)
		if r then
			kick(c, groundAt(c, r.Position + fwd * 2), 5, 5)
		end
		ArtKit.punch(c, p, "skill", MINT)
	end)
end

-- The shot in flight (CombatFX moves `p`, its -Z along the flight) and where it bursts.
local function shotFlight(
	_move: string,
	d: number,
	p: BasePart,
	_pal: ArtKit.Palette,
	mine: boolean,
	others: boolean
): ((Vector3, boolean?, number?) -> (), () -> ())
	local size = math.clamp(d * 0.55, 3.8, 5)
	local handles: { FX.Handle } = {}
	local prev = FX.others
	FX.others = others
	local function add(name: string, o: FX.MeshOpts)
		o.follow = p
		o.life = 30
		table.insert(handles, FX.mesh(name, o))
	end
	add("ball", {
		cf = CFrame.identity,
		size = Vector3.one * size * 0.5,
		toSize = Vector3.one * size,
		color = TEAL,
		material = GLASS,
		t = 0.45,
		toT = 0.45,
		life = 30,
		sizeEase = "out",
	})
	add("ball", {
		cf = CFrame.identity,
		size = Vector3.one * size * 0.36,
		color = WHITE,
		material = NEON,
		t = 0.45,
		toT = 0.45,
		life = 30,
	})
	-- rings whirling round it across the flight, a ribbon of wind wound out behind it
	local torus = if ArtKit.has("ak_torus") then "ak_torus" else "ring"
	for k = 0, 1 do
		add(torus, {
			cf = CFrame.Angles(math.pi / 2, 0, 0) * CFrame.Angles(0, 0, k * 0.9 - 0.45),
			size = Vector3.new(size * 1.5, 0.3, size * 1.5),
			color = WHITE,
			material = NEON,
			t = 0.3,
			toT = 0.3,
			life = 30,
			spin = if k == 0 then 22 else -17,
		})
	end
	if ArtKit.has("ak_helix") then
		for k = 0, 1 do
			local len = size * 3.2
			add("ak_helix", {
				cf = CFrame.new(0, 0, len * 0.5)
					* CFrame.Angles(math.pi / 2, 0, 0)
					* CFrame.Angles(0, k * math.pi, 0),
				size = Vector3.new(size * 0.5, len * 0.3, size * 0.5),
				toSize = Vector3.new(size * 1.1, len, size * 1.1),
				color = PALE,
				material = NEON,
				t = 0.4,
				toT = 0.4,
				life = 30,
				sizeEase = "out",
				spin = 24,
			})
		end
	end
	FX.others = prev
	local last = p.Position
	local stopped = false
	local ticker = FX.tick(math.huge, function()
		if stopped or p.Parent == nil then
			return
		end
		local now = p.Position
		if (now - last).Magnitude < 4 then
			return
		end
		if FX.detail(now, mine) > 0 then
			local was = FX.others
			FX.others = others
			local back = (last - now).Unit
			air(
				last + VolumeFX.dir() * size * 0.3,
				back * 6 + VolumeFX.dir() * 3,
				size * 0.8,
				0.3,
				3,
				true
			)
			FX.mesh("cylinder", {
				cf = ArtKit.alongX(last + VolumeFX.dir() * size * 0.5, back),
				size = Vector3.new(6, 0.18, 0.18),
				toSize = Vector3.new(9, 0.06, 0.06),
				color = WHITE,
				material = NEON,
				t = 0.3,
				toT = 1,
				life = 0.22,
			})
			FX.others = was
		end
		last = now
	end)
	local function stop()
		if stopped then
			return
		end
		stopped = true
		ticker.stop()
		for _, h in handles do
			FX.release(h)
		end
	end
	local function impact(at: Vector3)
		stop()
		guard("shot impact", function()
			local c = ArtTools.fakeCtx(nil, mine, at, PAL)
			local g = FX.ground(at + UP * 2, nil, 30)
			local near = g.hit and at.Y - g.pos.Y < 7
			ArtKit.dome(c, {
				at = if near then g.pos else at,
				r0 = 2,
				r1 = 12,
				life = 0.34,
				color = MINT,
				t0 = 0.45,
			})
			pop(c, at, 6)
			gale(c, at, 1, 11, 0.36)
			gale(c, at, 1, 8, 0.32, Vector3.new(1, 0.4, 0).Unit)
			gale(c, at, 1, 8, 0.32, Vector3.new(0, 0.4, 1).Unit)
			streaks(c, at, UP, 14, 16, 1.4, 0.26)
			leaves(c, at, UP, 24, 12, 1)
			if near then
				kick(c, g, 12, 12)
				whirl(c, g.pos, { h = 12, r = 3.6, life = 1.2 })
			end
			ArtKit.punch(c, at, "heavy", MINT)
		end)
	end
	return impact, stop
end

-- ------------------------------------------------------------------ C: Air Shield

-- A ball of spinning wind closes round the caster and holds: ribbons wound round them turning against each other,
-- thin white hoops wobbling on three axes, leaves and dust whirled round; it bursts outward when it ends.
local function airShield(c: Ctx)
	local hitT = c.spec.hitAt
	local seconds = ArtKit.ride(c.spec)
	local R = 6
	ArtKit.charge(c, { color = MINT, seconds = hitT, strength = 0.5 })
	cue(c, 0, function()
		drawIn(c, function()
			return ArtKit.chest(c)
		end, 9, hitT, 0.014)
		local r = ArtKit.root(c)
		if r then
			kick(c, groundAt(c, r.Position), 6, 6)
		end
	end)
	cue(c, hitT, function()
		local root = ArtKit.root(c)
		if not root or not ArtKit.seen(c, root.Position) then
			return
		end
		local g = groundAt(c, root.Position)
		gale(c, g.pos + UP * 0.5, 1, R * 2.2, 0.36)
		pop(c, root.Position, R * 0.7, nil, true)
		kick(c, g, R * 1.6, 10)
		ArtKit.punch(c, root.Position, "heavy", MINT)
		-- the walls: wind, not a skin. A smooth glass ball read as a soap bubble (review 2026-12-10), so the ball is
		-- now a faint tint of moving air with no shine, and the wall is ribbons wound round the caster at two
		-- radii turning against each other, with thin bright hoops wobbling on three axes
		ArtTools.staged("ball", {
			cf = CFrame.identity,
			size = Vector3.one * R * 0.6,
			color = PALE,
			material = Enum.Material.SmoothPlastic,
			follow = root,
			stages = {
				{
					life = 0.12,
					toSize = Vector3.new(R * 2, R * 1.8, R * 2),
					t = 0.9,
					toT = 0.93,
					ease = "back",
				},
				{ life = seconds - 0.12, t = 0.93, toT = 0.93 },
				{ life = 0.18, toSize = Vector3.one * R * 3.2, toT = 1 },
			},
		})
		local torus = if ArtKit.has("ak_torus") then "ak_torus" else "ring"
		for k = 0, 2 do
			local tilt = CFrame.Angles(k * 1.05 + 0.3, k * 2.1, k * 0.8)
			ArtTools.staged(torus, {
				cf = tilt,
				size = Vector3.new(R * 0.8, 0.2, R * 0.8),
				color = WHITE,
				material = NEON,
				follow = root,
				spin = 7 + k * 3,
				stages = {
					{
						life = 0.14,
						toSize = Vector3.new(R * 2.1, 0.26, R * 2.1),
						toColor = PALE,
						t = 0.55,
						toT = 0.55,
						ease = "back",
					},
					{ life = seconds - 0.14, t = 0.55, toT = 0.6 },
					{ life = 0.2, toSize = Vector3.new(R * 4, 0.12, R * 4), toT = 1 },
				},
			})
		end
		if ArtKit.has("ak_helix") then
			-- (diameter, height, turn rate): the outer pair is the wall, the inner pair the air racing inside it
			local RIBBONS = {
				{ d = 2.0, h = 1.75, spin = 10 },
				{ d = 2.0, h = 1.75, spin = -8 },
				{ d = 1.45, h = 1.35, spin = 14 },
				{ d = 1.45, h = 1.35, spin = -12 },
			}
			for k, rb in RIBBONS do
				local turn = CFrame.Angles(0, k * TAU / 4, 0)
				ArtTools.staged("ak_helix", {
					cf = CFrame.new(0, -1, 0) * turn,
					size = Vector3.new(R * 0.8, 2, R * 0.8),
					color = WHITE,
					material = NEON,
					follow = root,
					spin = rb.spin,
					delay = (k - 1) * 0.02,
					stages = {
						{
							life = 0.16,
							toSize = Vector3.new(R * rb.d, R * rb.h, R * rb.d),
							toColor = PALE,
							t = 0.5,
							toT = 0.5,
						},
						{ life = seconds - 0.16, t = 0.5, toT = 0.58 },
						{
							life = 0.2,
							toSize = Vector3.new(R * rb.d * 1.8, R * rb.h * 0.7, R * rb.d * 1.8),
							toT = 1,
						},
					},
				})
			end
		end
		-- what it carries: leaves and dust whirled round, wind lines round its waist
		every(c, seconds, 0.028, function(e)
			local rt = ArtKit.root(c)
			if not rt then
				return
			end
			local a = e * 9 + rnd(0, TAU)
			local out = Vector3.new(math.cos(a), 0, math.sin(a))
			local tan = Vector3.new(-out.Z, 0, out.X)
			local at = rt.Position + out * R * rnd(0.85, 1.05) + UP * rnd(-2.5, 3.5)
			leaf(c, at, tan * rnd(18, 26) + UP * rnd(-2, 4), 0.5)
			streak(c, at, tan, R * rnd(1.2, 2), 0.2, 0.24)
			if math.random() < 0.25 then
				dust(c, rt.Position + out * R * 0.9 - UP * 2.4, 1, 0.8)
			end
		end)
	end)
	cue(c, hitT + seconds, function()
		local root = ArtKit.root(c)
		if not root or not ArtKit.seen(c, root.Position) then
			return
		end
		local g = groundAt(c, root.Position)
		pop(c, root.Position, R, nil, true)
		gale(c, g.pos + UP * 0.5, R * 0.6, R * 2.6, 0.4)
		leaves(c, root.Position, UP, 22, 12, 1.3)
		kick(c, g, R * 1.1, 5)
		ArtKit.punch(c, root.Position, "skill", MINT)
	end)
end

-- ------------------------------------------------------------------ V: Tornado

local function tornado(c: Ctx)
	local spec = c.spec
	local times = ArtKit.pulses(spec)
	local t0 = spec.hitAt
	local range = math.max(spec.range, 30)
	local speed = (spec.raw and (spec.raw :: any).speed) or 30
	local run = range / speed
	local H, D = 66, 36
	local r = ArtKit.root(c)
	if not r then
		return
	end
	local fwd = ArtKit.basis(c)
	local origin = groundAt(c, r.Position)
	local start = groundAt(c, origin.pos + fwd * 8)
	ArtKit.charge(c, { color = MINT, seconds = t0, strength = 1, dim = DIM })
	-- the charge: wind is drawn in from everywhere to the spot ahead, dust spirals in along the ground, a thin rope
	-- of spinning air stands up there and thickens
	cue(c, 0, function()
		if not ArtKit.seen(c, start.pos) then
			return
		end
		drawIn(c, function()
			return ArtKit.chest(c)
		end, 8, t0, 0.03)
		whirl(c, start.pos, { h = 30, r = 2.2, life = t0 + 0.1 })
		for i = 0, 3 do
			FX.after(i * t0 / 4.4, function()
				ArtKit.ring(c, {
					at = start.pos + UP * 0.5,
					r0 = 16,
					r1 = 2,
					life = t0 / 3,
					color = MINT,
					material = GLASS,
					height = 1.2,
					t0 = 0.4,
					ease = "in",
				})
			end)
		end
		every(c, t0, 0.03, function(e)
			local k = e / t0
			local a = e * (5 + 9 * k) + rnd(0, TAU)
			local rr = 18 * (1 - 0.6 * k) * rnd(0.6, 1)
			local out = Vector3.new(math.cos(a), 0, math.sin(a))
			local tan = Vector3.new(-out.Z, 0, out.X)
			local at = start.pos + out * rr + UP * rnd(0.5, 3)
			streak(c, at, (tan - out * 0.7).Unit, 9, 0.2, 0.26)
			if math.random() < 0.5 then
				leaf(c, at, (tan * 18 - out * 12) + UP * rnd(4, 16), 0.7)
			end
			if math.random() < 0.3 then
				dust(c, at, 1, 1)
			end
		end)
	end)
	-- the tornado: it swells out of the rope and walks the line
	cue(c, t0, function()
		if not ArtKit.seen(c, start.pos) then
			return
		end
		local life = run + 0.9
		local carrier = ArtTools.carrier(CFrame.new(start.pos), life + 1.5)
		local orbitA = ArtTools.carrier(CFrame.new(start.pos), life + 1.5)
		local orbitB = ArtTools.carrier(CFrame.new(start.pos), life + 1.5)
		local function footAt(e: number): Vector3
			local p = start.pos + fwd * (range * math.clamp(e / run, 0, 1))
			return Vector3.new(p.X, start.pos.Y, p.Z)
		end
		local lastTear = 0
		tick(c, life + 1.2, function(e)
			local foot = footAt(e)
			local sway =
				CFrame.Angles(math.rad(5) * math.sin(e * 3.1), 0, math.rad(5) * math.cos(e * 2.3))
			carrier.CFrame = CFrame.new(foot) * sway
			orbitA.CFrame = CFrame.new(foot) * CFrame.Angles(0, e * 6.5, 0)
			orbitB.CFrame = CFrame.new(foot) * CFrame.Angles(0, -e * 4.2 + 1, 0)
			if e > life or e - lastTear < 0.06 then
				return
			end
			lastTear = e
			if not ArtKit.seen(c, foot) then
				return
			end
			-- what it tears up and carries: rock and crust and leaves, wound up the funnel on the turning frames
			local orb = if math.random() < 0.6 then orbitA else orbitB
			local y0 = rnd(1, 10)
			local rad0 = 3 + y0 * 0.2
			local y1 = y0 + rnd(14, 32)
			local rad1 = 3 + y1 * 0.24
			local pick = math.random()
			if pick < 0.45 then
				local s = rnd(1, 2.6)
				FX.mesh(if ArtKit.has("ak_meteor") then "ak_meteor" else "rock_c", {
					cf = CFrame.new(rad0, y0, 0) * ArtTools.spinCF(),
					toCF = CFrame.new(rad1, y1, 0) * ArtTools.spinCF(),
					size = Vector3.one * s,
					color = ROCK,
					material = Enum.Material.Slate,
					t = 0,
					toT = 0.2,
					fadeAt = 0.85,
					life = rnd(0.8, 1.3),
					ease = "linear",
					follow = orb,
				})
			elseif pick < 0.8 then
				for _ = 1, 2 do
					local s = rnd(0.8, 1.4)
					FX.mesh(if ArtKit.has("ak_feather") then "ak_feather" else "block", {
						cf = CFrame.new(rad0, y0, rnd(-2, 2)) * ArtTools.spinCF(),
						toCF = CFrame.new(rad1, y1, rnd(-2, 2)) * ArtTools.spinCF(),
						size = Vector3.new(s * 0.42, s, 0.06),
						color = LEAVES[math.random(1, #LEAVES)],
						material = Enum.Material.SmoothPlastic,
						t = 0,
						toT = 0.3,
						fadeAt = 0.85,
						life = rnd(0.7, 1.2),
						ease = "linear",
						follow = orb,
					})
				end
			else
				local s = rnd(2, 3.6)
				FX.mesh(if ArtKit.has("ak_crust") then "ak_crust" else "slab_a", {
					cf = CFrame.new(rad0, y0, 0) * ArtTools.spinCF(),
					toCF = CFrame.new(rad1, y1, 0) * ArtTools.spinCF(),
					size = Vector3.new(s, s * 0.22, s),
					color = Color3.fromRGB(112, 92, 70),
					material = Enum.Material.Ground,
					t = 0,
					toT = 0.2,
					fadeAt = 0.85,
					life = rnd(0.8, 1.2),
					ease = "linear",
					follow = orb,
				})
			end
			-- the skirt: dust thrown up round its foot, the ground torn. It stays close and climbs: thrown wide and
			-- low it lay over the ground as a grey haze (review 2026-12-10)
			local a = rnd(0, TAU)
			local out = Vector3.new(math.cos(a), 0, math.sin(a))
			dust(c, foot + out * rnd(2.5, 5) + UP * rnd(1.5, 5), 1, 1.4)
			-- its body: dust carried up the funnel at every height (clear glass alone read as an empty cone)
			local y = rnd(3, H * 0.7)
			dust(c, foot + out * (2 + y * 0.2) + UP * y, 1, 1.6 + y * 0.05)
			if math.random() < 0.5 then
				grit(c, foot + out * 3 + UP * 0.5, (out + UP * 1.5).Unit, 30, 2, 0.6)
			end
			streak(
				c,
				foot + out * rnd(8, 16) + UP * rnd(0.5, 4),
				(Vector3.new(-out.Z, 0, out.X) - out).Unit,
				10,
				0.22,
				0.25
			)
		end)
		-- the funnel: walls of bent air one inside the other, each turning its own way, white ribbons wound up them
		local funnel = if ArtKit.has("ak_funnel") then "ak_funnel" else "spiral"
		local SHELLS = {
			{ d = 1, h = 1, color = STORM, mat = GLASS, t = 0.4, spin = 5 },
			{ d = 0.78, h = 0.94, color = PALE, mat = NEON, t = 0.84, spin = -8 },
			{ d = 0.5, h = 0.86, color = WHITE, mat = NEON, t = 0.9, spin = 12 },
		}
		for k, s in SHELLS do
			local d, hh = D * s.d, H * s.h
			ArtTools.staged(funnel, {
				cf = CFrame.new(0, hh * 0.2, 0),
				size = Vector3.new(d * 0.14, hh * 0.4, d * 0.14),
				color = s.color,
				material = s.mat,
				follow = carrier,
				spin = s.spin,
				delay = (k - 1) * 0.03,
				stages = {
					{
						life = 0.3,
						toCF = CFrame.new(0, hh * 0.5, 0),
						toSize = Vector3.new(d, hh, d),
						t = s.t,
						toT = s.t,
						ease = "out",
					},
					{ life = life - 0.3, t = s.t, toT = s.t },
					{
						life = 0.8,
						toCF = CFrame.new(0, hh * 0.62, 0),
						toSize = Vector3.new(d * 1.7, hh * 1.1, d * 1.7),
						toT = 1,
					},
				},
			})
		end
		if ArtKit.has("ak_helix") then
			for k = 0, 3 do
				local hd = D * (0.36 + 0.16 * k)
				local hh = H * (0.5 + 0.12 * k)
				ArtTools.staged("ak_helix", {
					cf = CFrame.new(0, hh * 0.1, 0) * CFrame.Angles(0, k * TAU / 4, 0),
					size = Vector3.new(hd * 0.3, hh * 0.2, hd * 0.3),
					color = WHITE,
					material = NEON,
					follow = carrier,
					spin = if k % 2 == 0 then 9 else -7,
					delay = 0.05 + k * 0.03,
					stages = {
						{
							life = 0.34,
							toCF = CFrame.new(0, hh * 0.5, 0) * CFrame.Angles(0, k * TAU / 4, 0),
							toSize = Vector3.new(hd, hh, hd),
							toColor = PALE,
							t = 0.62,
							toT = 0.62,
							ease = "out",
						},
						{ life = life - 0.34, t = 0.62, toT = 0.68 },
						{ life = 0.7, toSize = Vector3.new(hd * 1.8, hh, hd * 1.8), toT = 1 },
					},
				})
			end
		end
		pop(c, start.pos + UP * 4, 9)
		kick(c, start, 9, 16)
		ArtKit.dome(c, { at = start.pos, r0 = 3, r1 = 24, life = 0.45, color = MINT, t0 = 0.55 })
		ArtKit.punch(c, start.pos, "ultimate", MINT)
		-- every hit: its foot blows out
		for i, at in times do
			FX.after(math.max(0, at - t0), function()
				guard("pulse", function()
					local foot = footAt(at - t0)
					if not ArtKit.seen(c, foot) then
						return
					end
					gale(c, foot + UP * 0.6, 3, 20, 0.45)
					grit(c, foot + UP, UP, 40, 6, 0.8)
					leaves(c, foot + UP * 3, UP, 30, 6, 1)
					ArtKit.punch(c, foot, if i == #times then "ultimate" else "heavy", MINT)
				end)
			end)
		end
		-- the end: it unwinds, and everything it carried comes down
		FX.after(life, function()
			guard("unwind", function()
				local foot = footAt(life)
				if not ArtKit.seen(c, foot) then
					return
				end
				pop(c, foot + UP * 8, 12)
				gale(c, foot + UP * 0.6, 4, 30, 0.6)
				for _ = 1, ArtKit.n(c, 8, foot, 3) do
					grit(
						c,
						foot + UP * rnd(10, 34) + VolumeFX.dir() * 8,
						VolumeFX.dir(-0.2),
						14,
						2,
						rnd(0.7, 1.3)
					)
				end
				local fall = 3
				every(c, fall, 0.05, function(e)
					local left = 1 - e / fall
					if math.random() > 0.3 + 0.7 * left then
						return
					end
					local at = foot + Vector3.new(rnd(-18, 18), rnd(10, 30), rnd(-18, 18))
					leaf(c, at, VolumeFX.dir() * 5 - UP * 3, rnd(1.6, 2.6))
					if math.random() < 0.12 then
						dust(c, foot + Vector3.new(rnd(-8, 8), rnd(6, 18), rnd(-8, 8)), 1, 1.4)
					end
				end)
			end)
		end)
	end)
end

-- ------------------------------------------------------------------ F: Updraft

-- A column of rising wind under the feet throws the caster up; rings and wind lines climb with them, and gusts
-- keep puffing under them for as long as they glide.
local function updraft(c: Ctx)
	local hitT = c.spec.hitAt
	local seconds = ArtKit.ride(c.spec)
	ArtKit.charge(c, { color = MINT, seconds = hitT, strength = 0.45 })
	cue(c, 0, function()
		local r = ArtKit.root(c)
		if r then
			local g = groundAt(c, r.Position)
			drawIn(c, function()
				return g.pos + UP
			end, 7, hitT, 0.016)
		end
	end)
	cue(c, hitT, function()
		local root = ArtKit.root(c)
		if not root or not ArtKit.seen(c, root.Position) then
			return
		end
		local g = groundAt(c, root.Position)
		whirl(c, g.pos, { h = 26, r = 5, life = 0.9 })
		for i = 1, 5 do
			FX.after(i * 0.05, function()
				gale(c, g.pos + UP * i * 4.5, 1.5, 5 + i * 0.7, 0.3)
			end)
		end
		streaks(c, g.pos + UP, UP, 24, 16, 0.25, 0.26)
		kick(c, g, 11, 14)
		pop(c, g.pos + UP * 2, 5)
		ArtKit.punch(c, g.pos, "heavy", MINT)
		-- the glide
		every(c, seconds, 0.11, function()
			local rt = ArtKit.root(c)
			if not rt or not ArtKit.seen(c, rt.Position) then
				return
			end
			local under = rt.Position - UP * 3
			gale(c, under, 0.8, 3.4, 0.26)
			air(under, -UP * 8 + VolumeFX.dir() * 2, 2.4, 0.3, 3, true)
			for k = -1, 1, 2 do
				local hand = ArtKit.hand(c, if k < 0 then "LeftHand" else "RightHand")
				streak(c, hand, (-UP + VolumeFX.dir() * 0.3).Unit, 6, 0.16, 0.22)
			end
		end)
	end)
end

-- ------------------------------------------------------------------ the M1 chain (the air clips Air_M1_1..4)

type M1Strike = { part: string, base: string, big: boolean }

local M1: { M1Strike } = {
	{ part = "RightHand", base = "RightUpperArm", big = false }, -- the palm
	{ part = "LeftHand", base = "LeftUpperArm", big = false }, -- the chop across
	{ part = "RightHand", base = "RightUpperArm", big = false }, -- the chop down
	{ part = "RightFoot", base = "RightUpperLeg", big = true }, -- the spinning kick
}

local function m1(c: Ctx)
	local spec = c.spec
	local idx = math.clamp(spec.index, 1, #M1)
	local m = M1[idx]
	local hitT = spec.hitAt
	local s = if m.big then 1.4 else 1 + (idx - 1) * 0.08
	cue(c, 0.02, function()
		sweep(c, m.part, hitT + 0.08, 1.3 * s)
	end)
	cue(c, hitT, function()
		local r = ArtKit.root(c)
		local part = ArtKit.part(c, m.part)
		if not r or not part then
			return
		end
		local p = part.Position
		if not ArtKit.seen(c, p) then
			return
		end
		local fwd = ArtKit.basis(c)
		local base = ArtKit.part(c, m.base)
		local d = if base and (p - base.Position).Magnitude > 0.1
			then (p - base.Position).Unit
			else fwd
		if m.big or d:Dot(fwd) < 0.2 then
			d = (fwd + UP * 0.1).Unit
		end
		-- the gust off the strike: a ring across the line, lines and air blown down it
		gale(c, p + d * 1.2, 0.5, 3 * s, 0.24, d)
		streaks(c, p, d, 7 * s, 7, 0.3)
		for i = 1, 3 do
			air(p + d * i, d * rnd(20, 30) + VolumeFX.dir() * 2, rnd(1.6, 2.4) * s, 0.3, 4)
		end
		leaves(c, p + d * 2, (d + UP * 0.5).Unit, 18, 3, 0.6)
		if m.big then
			-- the spinning kick: a blade of wind swept all the way round, a whirl left standing in front
			if ArtKit.has("ak_slash") then
				for k = 0, 1 do
					FX.mesh("ak_slash", {
						cf = CFrame.new(r.Position + UP * 0.6) * CFrame.Angles(0, k * math.pi, 0),
						size = Vector3.new(6, 0.4, 4),
						toSize = Vector3.new(17, 0.7, 11),
						color = WHITE,
						toColor = MINT,
						material = NEON,
						t = 0.25,
						toT = 1,
						fadeAt = 0.35,
						life = 0.3,
						ease = "expo",
						spin = -16,
					})
				end
			end
			local g = groundAt(c, r.Position + fwd * 5.5)
			whirl(c, g.pos, { h = 11, r = 3.2, life = 0.9 })
			gale(c, r.Position, 2, 10, 0.34)
			kick(c, groundAt(c, r.Position), 9, 10)
			ArtKit.punch(c, p, "skill", MINT)
		else
			local g = groundAt(c, p + d * 4)
			if g.hit and p.Y - g.pos.Y < 7 then
				dust(c, g.pos + UP * 0.5, 1, 0.8)
			end
			ArtKit.punch(c, p, "light", MINT)
		end
	end)
end

-- ------------------------------------------------------------------ hits

-- Every hit Gust lands: the air bursts on the body, leaves and dust are whirled off round it; heavy hits and up
-- stand a whirl up under the victim.
local function hit(victim: Model, _spec: Spec?, pos: Vector3, mine: boolean, tier: string)
	guard("hit", function()
		local root = FX.rootOf(victim)
		local p = if root then root.Position else pos
		if FX.detail(p, mine) <= 0 then
			return
		end
		local s = ArtTools.TIER_SIZE[tier] or 1.2
		local c = ArtTools.fakeCtx(victim, mine, p, PAL)
		local prev = FX.others
		FX.others = not mine
		local torso = FX.partOf(victim, "UpperTorso")
		local chest = if torso then torso.Position else p + UP * 0.8
		local cam = workspace.CurrentCamera
		local face = if cam then cam.CFrame.LookVector else UP
		pop(c, chest, 2.2 * s, face)
		leaves(c, chest, UP, 16 + 3 * s, math.floor(3 * s), 1)
		local g = FX.ground(p, victim)
		if s >= 1.5 then
			whirl(c, g.pos, { h = 6 + 3 * s, r = 1.6 + 0.8 * s, life = 0.8 })
			kick(c, g, 3.5 * s, 6)
		else
			dust(c, g.pos + UP * 0.5, 1, 0.7 * s)
		end
		ArtTools.bodyFlash(kit, c, victim, MINT, WHITE, 0.35, 0.4)
		if FX.isMine(victim) then
			FX.shake(0.3 * s)
			FX.flash(MINT, 0.05 * s, 0.3)
		end
		FX.others = prev
	end)
end

-- ------------------------------------------------------------------ the module

local MOVES: { [string]: (Ctx) -> () } = {
	air_palm = airPalm,
	gust_shot = gustShot,
	air_shield = airShield,
	tornado = tornado,
	updraft = updraft,
}

local Gust: ArtsRegistry.ArtModule = {
	cast = function(c: Ctx)
		local fn = MOVES[c.spec.id]
		if fn then
			guard(`cast {c.spec.id}`, function()
				fn(c)
			end)
		end
	end,
	m1 = function(c: Ctx)
		guard("m1", function()
			m1(c)
		end)
	end,
	flies = { gust_shot = true },
	flight = shotFlight,
	hit = hit,
}

return Gust
