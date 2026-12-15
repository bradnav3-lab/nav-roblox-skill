--!strict
-- River Serpent: the living river (the Arts overhaul, 2026-11-09; docs/arts/river_serpent.md, brief
-- docs/ARTS_OVERHAUL.md). The owner rejected the old look (PowerFX2a's serpent: thin glass tubes and 0.3 s splashes) and
-- asked for every Art to be "100X more dramatic ... these affects NEED TO GRAB ATTENTION". River Serpent is clear river
-- water that is alive:
--   * teal glass water (WaterFX bodies that fall and splash for real) with a pearl sheen running along it, foam crowns,
--     wet ground, and the river's ripples spreading out of everything it touches;
--   * every move is a serpent made of that water: a glass head (the Art kit's ak_head) with glowing eyes and whiskers on a
--     body that follows the path its head swam, an S-wave running down it;
--   * it moves the way a serpent does: it coils (winds up round the body or the target), strikes (a lunge, head first)
--     and flows (S-curves, never straight lines); the river's pearl glows at the heart of the big moves.
-- Draws the five moves (the V is the Pact form: PactForms draws the transformation and the creature), the M1 chain (the
-- water clips), Coil Volley's flights, and the hits the Art lands. Times follow the server (hitAt, the pulses);
-- everything runs on effect time as the caster's.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ArtKit = require(script.Parent.Parent.ArtKit)
local FX = require(script.Parent.Parent.FX)
local T = require(script.Parent.Parent.FXTemplates)
local VFXAssets = require(ReplicatedStorage.Shared.VFXAssets)
local WaterFX = require(script.Parent.Parent.WaterFX)

type Ctx = ArtKit.Ctx
type Spec = ArtKit.Spec

local RiverSerpent = {}

-- ------------------------------------------------------------------ the look (docs/arts/river_serpent.md)

local PEARL = Color3.fromHex("#F4FFFC") -- white-hot for a frame or two, the pearl, the sheen running along the water
local JADE = Color3.fromHex("#45F5D3") -- the river's light (the Art's hot colour): eyes, hearts, glow shells, rings
local RIVER = Color3.fromHex("#22C2BE") -- the water itself: teal glass
local SHALLOW = Color3.fromHex("#8EF2E2") -- thin water: drops, ripples, the pearl's skin
local CURRENT = Color3.fromHex("#1386A6") -- deeper water: the whirlpool's eye
local FOAM = Color3.fromHex("#E8FFF9") -- foam and spray
local SUN = Color3.fromHex("#FFF0C2") -- sunlight glinting on the water
local CROWN = SHALLOW:Lerp(FOAM, 0.45) -- crown splashes: foam-white glass with the river's tint

local NEON = Enum.Material.Neon
local GLASS = Enum.Material.Glass
local UP = Vector3.yAxis
local WATER_T = 0.24 -- the river's glass (clear enough to see through, solid enough to read)

-- ------------------------------------------------------------------ safety

local warned: { [string]: boolean } = {}
local function report(where: string, err: any)
	local key = where .. ":" .. tostring(err)
	if warned[key] then
		return
	end
	warned[key] = true
	warn(`[RiverSerpent] {where}: {err}`)
end

-- pcall for closures that return nothing (typed so the error slot is there)
local tryCall: (fn: () -> ()) -> (boolean, any) = pcall :: any
local tryTick: (fn: (e: number) -> (), e: number) -> (boolean, any) = pcall :: any

local function cue(c: Ctx, t: number, fn: () -> ())
	ArtKit.cue(c, t, function()
		local ok, err = tryCall(fn)
		if not ok then
			report("cue", err)
		end
	end)
end

local function after(t: number, fn: () -> ())
	FX.after(t, function()
		local ok, err = tryCall(fn)
		if not ok then
			report("after", err)
		end
	end)
end

-- fn(e) every frame for `life` seconds, drawn as the caster's (one that errors stops, with one warning)
local function tickAs(c: Ctx, life: number, fn: (e: number) -> ()): FX.TickHandle
	local dead = false
	return ArtKit.tickAs(c, life, function(e)
		if dead then
			return
		end
		local ok, err = tryTick(fn, e)
		if not ok then
			dead = true
			report("tick", err)
		end
	end)
end

-- fn(e) about every `step` seconds for `life` (less often on low graphics), guarded the same way
local function every(c: Ctx, life: number, step: number, fn: (e: number) -> ()): FX.TickHandle
	local dead = false
	return ArtKit.every(c, life, step, function(e)
		if dead then
			return
		end
		local ok, err = tryTick(fn, e)
		if not ok then
			dead = true
			report("every", err)
		end
	end)
end

-- ------------------------------------------------------------------ small maths

local function unit(v: Vector3, default: Vector3): Vector3
	return if v.Magnitude > 1e-4 then v.Unit else default
end

local function smooth(k: number): number
	local x = math.clamp(k, 0, 1)
	return x * x * (3 - 2 * x)
end

local function out2(k: number): number
	local x = math.clamp(k, 0, 1)
	return 1 - (1 - x) * (1 - x)
end

local function rnd(a: number, b: number): number
	return a + (b - a) * math.random()
end

-- a random offset within r studs
local function jitter(r: number): Vector3
	return Vector3.new(rnd(-r, r), rnd(-r, r), rnd(-r, r))
end

-- a level direction square to t (t itself straight up or down: any square direction)
local function flatSide(t: Vector3): Vector3
	local s = t:Cross(UP)
	if s.Magnitude < 1e-3 then
		s = t:Cross(Vector3.xAxis)
	end
	return s.Unit
end

local function bezier(p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, u: number): Vector3
	local v = 1 - u
	return p0 * (v * v * v) + p1 * (3 * v * v * u) + p2 * (3 * v * u * u) + p3 * (u * u * u)
end

-- The way from `at` back toward this client's camera (rings and ripples stand face-on to it).
local function toCam(at: Vector3, default: Vector3): Vector3
	local cam = workspace.CurrentCamera
	if not cam then
		return default
	end
	return unit(cam.CFrame.Position - at, default)
end

-- Someone else's effect fades by the viewer's opacity setting (FX.mesh does this for what it animates itself).
local function seenT(t: number): number
	if FX.others and FX.settings.otherOpacity < 1 then
		return t + (1 - t) * (1 - FX.settings.otherOpacity)
	end
	return t
end

-- Is the caster in the Pact form? Then the rider is hidden inside the 43-stud serpent (PactForms) and ArtKit.hand points
-- at its mouth: the moves come off the creature, bigger.
local function formed(c: Ctx): boolean
	local f = c.model:GetAttribute("EB_Form")
	return type(f) == "string" and f ~= ""
end

local function kit(name: string, fallback: string): string
	return if ArtKit.has(name) then name else fallback
end

-- A context for drawing outside a cast (a flight, a server effect, a hit): drawn as `model`'s owner's.
local function loose(model: Instance?, at: Vector3, mine: boolean): Ctx
	return {
		model = (model or workspace) :: any,
		spec = {} :: any,
		dir = Vector3.new(0, 0, -1),
		point = at,
		late = 0,
		mine = mine,
		pal = T.PALETTES.river_serpent,
	}
end

-- ------------------------------------------------------------------ pieces

-- A pooled piece this module moves itself every frame. FX's own step runs first in a frame and the tickers after it,
-- so what `put` writes is what shows. Hidden until it is put; it outlives its driver, which hands it back.
local function held(name: string, material: Enum.Material, color: Color3, life: number): FX.Handle
	return FX.mesh(name, {
		cf = CFrame.new(0, -1000, 0),
		size = Vector3.one * 0.1,
		color = color,
		material = material,
		t = 1,
		toT = 1,
		life = life + 0.6,
	})
end

local function put(h: FX.Handle, cf: CFrame, size: Vector3, t: number, color: Color3?)
	local p = h.part
	p.CFrame = cf
	p.Size = size
	p.Transparency = seenT(math.clamp(t, 0, 1))
	if color then
		p.Color = color
	end
end

-- a held cylinder from a to b, w thick (Roblox cylinders run along X)
local function segPut(h: FX.Handle, a: Vector3, b: Vector3, w: number, t: number)
	local d = b - a
	local len = d.Magnitude
	if len < 1e-3 then
		put(h, CFrame.new(a), Vector3.one * 0.01, 1)
		return
	end
	put(h, ArtKit.alongX((a + b) / 2, d), Vector3.new(len + w * 0.5, w, w), t)
end

type WaterOpts = {
	path: (e: number, u: number) -> Vector3,
	width: (e: number) -> number,
	life: number,
	thin: ("far" | "near")?,
	fall: boolean?,
	ripple: number?,
	t: number?,
	color: Color3?,
	plain: boolean?, -- no pearl sheen (small, fast bodies)
	update: ((e: number) -> ())?,
	ignore: Instance?,
	full: boolean?,
}

-- A body of river water (WaterFX.body: real water bent along `path` that falls and splashes when it ends), the pearl
-- sheen streaming along it.
local function water(o: WaterOpts): WaterFX.Body
	return WaterFX.body({
		path = o.path,
		width = o.width,
		life = o.life,
		color = o.color or RIVER,
		highlight = if o.plain then nil else PEARL,
		thin = o.thin,
		ripple = o.ripple or 0.5,
		t = o.t or WATER_T,
		fall = o.fall,
		update = o.update,
		ignore = o.ignore,
		full = o.full,
	})
end

local function crown(at: Vector3, up: Vector3, scale: number, frames: number?)
	WaterFX.crown(at, up, scale, CROWN, 1.15, frames)
end

local function drops(
	at: Vector3 | { Vector3 },
	dir: Vector3,
	speed: number,
	count: number,
	size: number,
	spread: number,
	ignore: Instance?,
	quiet: boolean?
)
	if count <= 0 then
		return
	end
	WaterFX.drops({
		at = at,
		dir = dir,
		speed = speed,
		count = count,
		size = size,
		spread = spread,
		color = SHALLOW,
		ignore = ignore,
		quiet = quiet,
	})
end

local function wet(g: FX.Ground, r: number, life: number?)
	WaterFX.wet(g.pos, g.normal, r, life)
end

-- fine spray hanging where water burst (the soft puff sheet: the only flat piece this Art draws)
local function mist(c: Ctx, at: Vector3, n: number, scale: number)
	ArtKit.sheet(c, at, T.mist, n, FOAM, scale)
end

type RippleOpts = {
	at: Vector3,
	up: Vector3?, -- the disc's axis (default up: lying on the ground; standing ones face the camera)
	r0: number,
	r1: number,
	life: number,
	color: Color3?,
	toColor: Color3?,
	material: Enum.Material?,
	t0: number?,
	fadeAt: number?,
	relief: number?, -- how high the rings stand, as a share of the radius (default 0.22: about double the mesh's own)
	spin: number?,
	delay: number?,
	ease: FX.Ease?,
}

-- The river's ripple: the Art kit's disc of concentric rings racing out from where something struck the water. Lying on
-- the ground (glass: the surface of the river; light: its glow) or standing across a strike.
local function ripple(o: RippleOpts)
	local relief = o.relief or 0.22
	FX.mesh(kit("ak_ripple", "ring"), {
		cf = ArtKit.along(o.at, o.up or UP) * CFrame.Angles(0, math.random() * 6.28, 0),
		size = Vector3.new(o.r0 * 2, o.r0 * relief, o.r0 * 2),
		toSize = Vector3.new(o.r1 * 2, o.r1 * relief * 0.6, o.r1 * 2),
		color = o.color or JADE,
		toColor = o.toColor,
		material = o.material or NEON,
		t = o.t0 or 0.45,
		toT = 1,
		fadeAt = o.fadeAt or 0.3,
		life = o.life,
		ease = o.ease or "out",
		spin = o.spin,
		delay = o.delay,
	})
end

-- The flash at the heart of a strike: white-hot for a frame, cooling to jade in a soft glow, lighting the ground. (A
-- clear glass skin round it read as a bubble round the fighter or the victim: gone.)
local function flare(at: Vector3, size: number, life: number?, lit: boolean?)
	local l = life or 0.32
	FX.mesh("ball", {
		cf = CFrame.new(at),
		size = Vector3.one * size * 0.25,
		toSize = Vector3.one * size,
		color = PEARL,
		toColor = JADE,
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
		color = JADE,
		toColor = RIVER,
		t = 0.66,
		toT = 1,
		life = l * 1.4,
		ease = "out",
	})
	if lit ~= false then
		ArtKit.light(at, JADE, size * 2.2, 2.4, l * 2)
	end
end

-- Sunlight glinting on wet ground: a tiny warm spark pops here and there over the disc for `life`.
local function glints(c: Ctx, center: Vector3, r: number, life: number, step: number)
	if not ArtKit.seen(c, center) then
		return
	end
	every(c, life, step, function()
		local p = ArtKit.inDisc(center, r) + UP * 0.2
		FX.mesh("ball", {
			cf = CFrame.new(p),
			size = Vector3.one * 0.2,
			toSize = Vector3.one * 0.7,
			color = SUN,
			toColor = PEARL,
			t = 0,
			toT = 1,
			fadeAt = 0.35,
			life = 0.24,
			ease = "out",
		})
	end)
end

-- The river's pearl: a glowing pearl in a clear glass skin with a ring of light rolling round it. at(e) says where it
-- is; it swells in over `grow`, breathes, and shrinks away over its last 0.15 s.
local function pearl(c: Ctx, at: (e: number) -> Vector3, size: number, life: number, grow: number?)
	if life <= 0.05 or not ArtKit.seen(c, at(0)) then
		return
	end
	local core = held("ball", NEON, PEARL, life)
	local skin = held("ball", GLASS, SHALLOW, life)
	local glow = held("ball", NEON, JADE, life)
	local band = held(kit("ak_torus", "ring"), NEON, JADE, life)
	local g = grow or 0.15
	local done = false
	tickAs(c, life + 0.1, function(e)
		if done then
			return
		end
		if e >= life then
			done = true
			FX.release(core)
			FX.release(skin)
			FX.release(glow)
			FX.release(band)
			return
		end
		local p = at(e)
		local k = smooth(e / g) * (1 - smooth((e - (life - 0.15)) / 0.15))
		local s = size * k * (1 + 0.08 * math.sin(e * 9))
		put(core, CFrame.new(p), Vector3.one * s, 0)
		put(skin, CFrame.new(p), Vector3.one * s * 1.7, 0.5)
		put(glow, CFrame.new(p), Vector3.one * s * 2.7, 0.84)
		put(
			band,
			CFrame.new(p) * CFrame.Angles(0.55 * math.sin(e * 3), e * 2, 0.55 * math.cos(e * 3)),
			Vector3.new(s * 2.5, s * 0.2, s * 2.5),
			0.2
		)
	end)
end

-- A spout of river water thrown up out of the ground at g: h tall, w thick, twisting as it climbs, falling back for real.
local function spout(
	g: FX.Ground,
	h: number,
	w: number,
	life: number,
	ignore: Instance?,
	full: boolean?
)
	local base, up = g.pos, g.normal
	local rise = life * 0.38
	local seed = math.random() * 10
	water({
		path = function(e, u)
			local k = math.clamp(e / rise, 0, 1)
			local hh = h * (1 - (1 - k) ^ 3)
			local a = u * 5 + e * 9 + seed
			local r = 0.22 * u * w
			return base + up * (0.2 + u * hh) + Vector3.new(math.cos(a) * r, 0, math.sin(a) * r)
		end,
		width = function(e)
			return w * (0.5 + 0.5 * math.clamp(e / 0.08, 0, 1))
		end,
		life = life,
		thin = "near", -- narrow out of the ground, its head full
		ignore = ignore,
		full = full,
	})
end

-- Streams of water flung off a struck point in a fan round `dir` (out and up), each arcing over and falling for real:
-- the splash off a body (a crown on a body read as a glass bowl round it).
local function fling(
	at: Vector3,
	dir: Vector3,
	n: number,
	len: number,
	w: number,
	life: number,
	ignore: Instance?,
	full: boolean?
)
	local d0 = unit(dir, UP)
	local side = flatSide(d0)
	for i = 1, n do
		local a = (i - (n + 1) / 2) / math.max(n, 1) * 2.4 + rnd(-0.25, 0.25)
		local out = unit(d0 + side * math.sin(a) * 1.2 + UP * rnd(0.3, 0.9), UP)
		local shoot = life * 0.4
		local l = len * rnd(0.75, 1.1)
		water({
			path = function(e, u)
				local k = out2(e / shoot)
				local head = l * k
				return at + out * (head * (1 - 0.8 * u)) - UP * (6 * e * e * (1 - 0.5 * u))
			end,
			width = function(e)
				return w * math.clamp(e / 0.04, 0.4, 1)
			end,
			life = life,
			thin = "far",
			ripple = 0.3,
			plain = true,
			ignore = ignore,
			full = full,
		})
	end
end

-- ------------------------------------------------------------------ the serpent

local SIZES: { [string]: Vector3 } = (VFXAssets :: any).artSizes or {}
local HEAD: Vector3 = SIZES.ak_head or Vector3.new(0.559, 0.5612, 1.2344)
-- from the head mesh's box centre, at the mesh's own scale (art/vfx/out/art_kit.json: its eyes; the snout at -Z)
local HEAD_EYE = Vector3.new(0.1811, -0.1085, -0.1798)
local HEAD_LIP = Vector3.new(0.1, -0.15, -0.52) -- a corner of the mouth, where a whisker grows
local SPINE = 24 -- points along a serpent's spine

type SerpentOpts = {
	head: (e: number) -> Vector3, -- where its neck (the back of the head) is, e seconds after it starts
	life: number,
	len: number, -- the body's length in studs: it follows the path the head swam
	width: (e: number) -> number, -- the body's thickness at the neck (it tapers to the tail)
	size: (e: number) -> number, -- the head's length in studs
	look: ((e: number) -> Vector3?)?, -- the way the head faces (default: the way it swims)
	tail: Vector3?, -- the way the body hangs where the head hasn't swum yet (default: straight back along its path)
	wave: number?, -- the swim wave's size in studs (default 0.6 x the width)
	waves: number?, -- S bends along the body (default len / 10)
	swim: number?, -- how fast the wave runs down the body (rad/s, default 10)
	grow: number?, -- seconds the body takes to reach its length (default: at once)
	eyes: boolean?, -- halos round the glowing eyes (default true)
	glow: number?, -- the jade shell's transparency (default 0.72; the hero serpents glow harder)
	whiskers: boolean?,
	fall: boolean?, -- the body falls and splashes when it ends (default true)
	burst: number?, -- the head bursts into a crown this big when it ends (default: it fades)
	onEnd: ((head: CFrame) -> ())?, -- called once as it ends, with the head where it was
	t: number?, -- the water's transparency
	color: Color3?,
	plain: boolean?, -- no pearl sheen on the body
	up: Vector3?, -- the head's up (default world up)
	ignore: Instance?,
	full: boolean?,
}

type Serpent = {
	stop: (fall: boolean?) -> (),
	head: () -> CFrame, -- the head now (its box centre, its look the snout)
	neck: () -> Vector3,
	at: (u: number) -> Vector3, -- a point on the body (0 the neck .. 1 the tail)
	alive: () -> boolean,
}

-- A serpent of river water: a glass head (ak_head) in a jade glow with pearl eyes (and whiskers), on a body that follows
-- the path its head swam (follow the leader: the body keeps its length, an S-wave running down it), real water that falls
-- and splashes when it ends. `own`: this client's (drawn as another player's otherwise).
local function serpent(own: boolean, o: SerpentOpts): Serpent
	local others = not own
	local start = FX.now()
	local life = math.max(o.life, 0.05)
	local spacing = math.max(0.15, o.len / 70)
	local neck = o.head(0)
	local pts: { Vector3 } = { neck } -- the head's path, oldest first
	local cum: { number } = { 0 } -- distance along it
	local raw: { Vector3 } = table.create(SPINE + 1, neck)
	local spine: { Vector3 } = table.create(SPINE + 1, neck)
	local tailFixed = o.tail ~= nil
	local tailDir = unit(o.tail or -UP, -UP)
	local face = -tailDir
	if o.look then
		face = unit(o.look(0) or face, face)
	end
	local lastNow = -1
	local lastE = 0
	local ended = false

	-- once a frame (the body and the head both ask): the head's new place, the path, the spine and the facing
	local function refresh()
		local now = FX.now()
		if now == lastNow then
			return
		end
		lastNow = now
		local e = math.max(0, now - start)
		local dt = math.clamp(e - lastE, 0, 0.1)
		lastE = e
		neck = o.head(e)
		local n = #pts
		local step = (neck - pts[n]).Magnitude
		if step >= spacing then
			table.insert(pts, neck)
			table.insert(cum, cum[n] + step)
			n += 1
		end
		if not tailFixed and n >= 2 then
			tailDir = unit(pts[1] - pts[2], tailDir)
		end
		local len = o.len
		local grow = o.grow
		if grow and grow > 0 then
			len *= math.clamp(e / grow, 0.12, 1)
		end
		while n > 3 and cum[n] - cum[2] > len + spacing * 3 do
			table.remove(pts, 1)
			table.remove(cum, 1)
			n -= 1
		end
		-- the spine: back from the neck along the path (where the head hasn't been yet it hangs along tailDir)
		local d0 = (neck - pts[n]).Magnitude
		local i = math.max(1, n - 1)
		for k = 0, SPINE do
			local s = len * k / SPINE
			local p: Vector3
			if s <= d0 then
				p = if d0 > 1e-4 then neck:Lerp(pts[n], s / d0) else neck
			else
				local target = cum[n] - (s - d0)
				if n < 2 or target <= cum[1] then
					p = pts[1] + tailDir * (cum[1] - target)
				else
					while i > 1 and cum[i] > target do
						i -= 1
					end
					local a, b = cum[i], cum[i + 1]
					p = pts[i]:Lerp(pts[i + 1], if b - a > 1e-5 then (target - a) / (b - a) else 0)
				end
			end
			raw[k + 1] = p
		end
		-- the swim: an S-wave running down the body (none at the neck, so the head stays on its path)
		local wave = o.wave or (o.width(e) * 0.6)
		local waves = o.waves or math.max(1, o.len / 10)
		local swim = o.swim or 10
		for k = 0, SPINE do
			local u = k / SPINE
			local a = raw[math.max(k, 1)]
			local b = raw[math.min(k + 2, SPINE + 1)]
			local t = unit(a - b, face)
			local env = math.clamp(u * 4, 0, 1) * (1 - 0.35 * u)
			local off = math.sin(u * waves * math.pi * 2 - e * swim) * wave * env
			spine[k + 1] = raw[k + 1] + flatSide(t) * off
		end
		-- the head faces the way it swims (or where it's told)
		local want: Vector3? = if o.look then o.look(e) else nil
		if not want then
			local back = math.clamp(math.ceil(1.5 / math.max(len / SPINE, 1e-3)), 1, SPINE)
			want = neck - raw[back + 1]
		end
		local w = unit(want :: Vector3, face)
		if dt > 0 then
			face = unit(face:Lerp(w, math.min(1, dt * 18)), w)
		end
	end

	local function along(u: number): Vector3
		local x = math.clamp(u, 0, 1) * SPINE
		local k = math.min(math.floor(x), SPINE - 1)
		return spine[k + 1]:Lerp(spine[k + 2], x - k)
	end

	local function headCF(hs: number): CFrame
		local centre = neck + face * (0.3 * hs)
		local upv = o.up or UP
		if math.abs(face:Dot(upv)) > 0.97 then
			upv = flatSide(face):Cross(face)
		end
		return CFrame.lookAt(centre, centre + face, upv)
	end

	local prev = FX.others
	FX.others = others
	refresh()
	local hasHead = ArtKit.has("ak_head")
	local shape = if hasHead then HEAD else Vector3.new(0.55, 0.5, 1.2344)
	local name = if hasHead then "ak_head" else "orb"
	local glass = held(name, GLASS, RIVER, life)
	local shell = held(name, NEON, JADE, life)
	local eyes = { held("ball", NEON, PEARL, life), held("ball", NEON, PEARL, life) }
	local halos: { FX.Handle } = {}
	if o.eyes ~= false then
		halos = { held("ball", NEON, JADE, life), held("ball", NEON, JADE, life) }
	end
	local whisk: { FX.Handle } = {}
	if o.whiskers then
		for _ = 1, 4 do
			table.insert(whisk, held("cylinder", NEON, JADE, life))
		end
	end
	local body = water({
		path = function(_e: number, u: number): Vector3
			return along(u)
		end,
		width = o.width,
		life = life,
		color = o.color,
		plain = o.plain,
		thin = "far",
		ripple = 0.25,
		t = o.t,
		fall = o.fall ~= false,
		update = function(_e: number)
			refresh()
		end,
		ignore = o.ignore,
		full = o.full,
	})
	FX.others = prev
	local lastCF = headCF(math.max(o.size(0), 0.05))

	local function finish(fall: boolean)
		if ended then
			return
		end
		ended = true
		FX.release(glass)
		FX.release(shell)
		for _, h in eyes do
			FX.release(h)
		end
		for _, h in halos do
			FX.release(h)
		end
		for _, h in whisk do
			FX.release(h)
		end
		body.stop(fall)
		local pv = FX.others
		FX.others = others
		local burst = o.burst or 0
		if burst > 0 then
			local p = lastCF.Position
			fling(
				p,
				unit(lastCF.LookVector + UP * 0.5, UP),
				3,
				burst * 1.6,
				0.4,
				0.45,
				o.ignore,
				own
			)
			drops(
				p,
				unit(lastCF.LookVector + UP * 0.8, UP),
				16 + burst * 2,
				FX.count(math.floor(6 + burst * 2), FX.detail(p, own), 2),
				0.5,
				0.8,
				o.ignore
			)
		end
		local onEnd = o.onEnd
		if onEnd then
			local ok, err = tryCall(function()
				onEnd(lastCF)
			end)
			if not ok then
				report("serpent end", err)
			end
		end
		FX.others = pv
	end

	FX.tick(life + 0.2, function(e)
		if ended then
			return
		end
		local pv = FX.others
		FX.others = others
		local ok, err = tryCall(function()
			if e >= life then
				finish(o.fall ~= false)
				return
			end
			refresh()
			local hs = math.max(o.size(e), 0.05)
			local m = hs / shape.Z
			local cf = headCF(hs)
			lastCF = cf
			local fade = if (o.burst or 0) > 0 or o.onEnd
				then 0
				else smooth((e - (life - 0.1)) / 0.1)
			put(glass, cf, shape * m, 0.16 + 0.84 * fade)
			local gt = o.glow or 0.72
			put(shell, cf, shape * m * 1.13, gt + (1 - gt) * fade)
			local ex = HEAD_EYE * m
			for s = 1, 2 do
				local p =
					cf:PointToWorldSpace(Vector3.new(if s == 1 then -ex.X else ex.X, ex.Y, ex.Z))
				put(eyes[s], CFrame.new(p), Vector3.one * hs * 0.12, fade)
				local hl = halos[s]
				if hl then
					put(hl, CFrame.new(p), Vector3.one * hs * 0.3, 0.55 + 0.45 * fade)
				end
			end
			if #whisk == 4 then
				local back, side = -cf.LookVector, cf.RightVector
				local lip = HEAD_LIP * m
				for s = 1, 2 do
					local sd = if s == 1 then -1 else 1
					local w0 = cf:PointToWorldSpace(Vector3.new(lip.X * sd, lip.Y, lip.Z))
					local sway = math.sin(e * 7 + s * 1.7)
					local w1 = w0 + (back * 0.5 + side * (sd * 0.4 + 0.12 * sway) - UP * 0.12) * hs
					local w2 = w1
						+ (
								back * 0.62
								+ side * (sd * 0.22)
								- UP * (0.28 - 0.1 * math.cos(e * 5 + s))
							)
							* hs
					segPut(whisk[s * 2 - 1], w0, w1, hs * 0.045, 0.12 + 0.88 * fade)
					segPut(whisk[s * 2], w1, w2, hs * 0.032, 0.3 + 0.7 * fade)
				end
			end
		end)
		FX.others = pv
		if not ok then
			report("serpent", err)
			finish(false)
		end
	end)

	return {
		stop = function(fall: boolean?)
			finish(if fall == nil then o.fall ~= false else fall)
		end,
		head = function(): CFrame
			return lastCF
		end,
		neck = function(): Vector3
			return neck
		end,
		at = function(u: number): Vector3
			return along(u)
		end,
		alive = function(): boolean
			return not ended
		end,
	}
end

-- ------------------------------------------------------------------ walls of water (the wave sheet)

-- A wall of water peeling up off the ground and breaking outward: the wave sheet (WaterFX.sheet), its foot at `foot`,
-- breaking toward `out`, `width` across, rising to `height` in the first 0.3 of its life, then falling. false when the
-- sheet isn't loaded.
local function wakeWall(
	foot: Vector3,
	out: Vector3,
	width: number,
	height: number,
	life: number
): boolean
	if not WaterFX.waveOn() then
		return false
	end
	local dir = unit(Vector3.new(out.X, 0, out.Z), Vector3.xAxis)
	local rise = life * 0.3
	WaterFX.sheet({
		base = function(e)
			local p = foot + dir * (1.8 * out2(e / life))
			return CFrame.lookAt(p, p + dir)
		end,
		profile = function(e, s)
			local k = out2(e / rise)
			local f = math.clamp((e - rise) / math.max(life - rise, 1e-3), 0, 1)
			local h = height * k * (1 - 0.8 * f)
			local curl = 0.55 * k + 0.7 * f
			return Vector2.new(h * curl * s * s, h * s * (1 - 0.22 * s * s * curl))
		end,
		width = function(e)
			return width * (0.7 + 0.3 * out2(e / rise))
		end,
		thick = function(_e)
			return math.max(0.7, height * 0.22)
		end,
		life = life,
		color = RIVER,
		t = function(e)
			return 0.26 + 0.74 * smooth((e - life * 0.62) / (life * 0.38))
		end,
	})
	return true
end

-- ------------------------------------------------------------------ the whirlpool's pieces

local FOAM_LIT = PEARL:Lerp(JADE, 0.3) -- foam on the crests and the spiral, lit by the river's light
local EYE = Color3.fromHex("#0A4F73") -- the sinking eye: deep water

type Vortex = {
	c: Ctx,
	base: Vector3, -- the heart, on the ground
	from: number, -- the cast time the walls rise
	life: number, -- how long the walls stand (seconds from `from`)
	radius: (t: number) -> number, -- the walls' foot at cast time t
	height: (t: number) -> number, -- the walls' height on the far side
	angle: (t: number) -> number, -- how far round the walls have turned (radians)
	collapse: (t: number) -> number, -- 0 standing .. 1 thrown outward and fallen
	near: Vector3, -- the flat way toward this client's camera (the near side stands low: the heart shows over it)
	model: Instance?,
	own: boolean,
}

local function outAt(a: number): Vector3
	return Vector3.new(math.cos(a), 0, math.sin(a))
end

-- How tall the wall stands at angle a round the heart: the far side full height, the near side a low lip.
local function wallHeight(v: Vortex, a: number, t: number): number
	local near = math.max(0, outAt(a):Dot(v.near))
	return v.height(t) * (1 - 0.88 * near) * (1 - 0.85 * v.collapse(t))
end

-- How far a wall leans in over the heart (as a share of its height); thrown outward as it falls.
local function wallLean(v: Vortex, t: number): number
	return 0.3 - 1.2 * v.collapse(t)
end

-- The top of the wall at angle a.
local function crestAt(v: Vortex, a: number, t: number): Vector3
	local h = wallHeight(v, a, t)
	return v.base + outAt(a) * (v.radius(t) - h * wallLean(v, t) * 0.85) + UP * (h * 0.9 + 0.3)
end

-- The walls: one continuous curved wall of water round the heart, built of `n` wave sheets standing tangent to the circle
-- and overlapping, leaning in over the eye, all turning round it; at the end they are thrown outward and fall. false
-- when the sheet isn't loaded.
local function vortexWalls(v: Vortex, n: number): boolean
	if not WaterFX.waveOn() then
		return false
	end
	for i = 1, n do
		local a0 = (i - 1) / n * math.pi * 2
		WaterFX.sheet({
			base = function(e)
				local t = v.from + e
				local out = outAt(a0 + v.angle(t))
				local foot = v.base + out * v.radius(t)
				return CFrame.lookAt(foot, foot - out) -- -Z toward the eye: it leans in over it
			end,
			profile = function(e, s)
				local t = v.from + e
				local h = wallHeight(v, a0 + v.angle(t), t)
				return Vector2.new(h * wallLean(v, t) * s * s, h * s * (1 - 0.1 * s * s))
			end,
			width = function(e)
				return 2 * math.pi * v.radius(v.from + e) / n * 1.3 -- overlapping: one curved wall
			end,
			thick = function(_e)
				return 0.55
			end,
			life = v.life,
			color = if i % 2 == 0 then RIVER else RIVER:Lerp(CURRENT, 0.3),
			t = function(e)
				return 0.42 + 0.58 * smooth((v.collapse(v.from + e) - 0.4) / 0.6)
			end,
		})
	end
	return true
end

-- Arcs of water racing round along the walls' crests, faster than the walls (the turning reads), a line of foam light
-- along each, spray and streams flung off their heads along the turn. They fall for real when the walls are thrown out.
local function crestArcs(v: Vortex, n: number, span: number, speed: number, life: number)
	local c = v.c
	local heads: { number } = {}
	for k = 1, n do
		heads[k] = (k - 1) / n * math.pi * 2 + 0.5
	end
	local function head(k: number, t: number): number
		return heads[k] + v.angle(t) * speed
	end
	for k = 1, n do
		water({
			path = function(e, u)
				local t = v.from + e
				return crestAt(v, head(k, t) - u * span, t)
			end,
			width = function(e)
				return 2.1 * math.clamp(e / 0.15, 0.2, 1)
			end,
			life = life,
			thin = "far",
			ripple = 0.7,
			ignore = v.model,
			full = v.own,
		})
	end
	-- foam light along each arc
	local SEG = 5
	local segs: { FX.Handle } = {}
	for _ = 1, n * SEG do
		table.insert(segs, held("cylinder", NEON, FOAM_LIT, life))
	end
	local done = false
	tickAs(c, life + 0.1, function(e)
		if done then
			return
		end
		if e >= life then
			done = true
			for _, h in segs do
				FX.release(h)
			end
			return
		end
		local t = v.from + e
		local fade = smooth(e / 0.2) * (1 - smooth((e - (life - 0.2)) / 0.2))
		local idx = 0
		for k = 1, n do
			local a = head(k, t)
			local last = crestAt(v, a, t) + UP * 0.9
			for j = 1, SEG do
				local p = crestAt(v, a - span * j / SEG, t) + UP * 0.9
				idx += 1
				segPut(
					segs[idx],
					last,
					p,
					0.6 * (1 - 0.4 * j / SEG),
					1 - (0.85 - 0.5 * j / SEG) * fade
				)
				last = p
			end
		end
	end)
	-- spray flung off the heads along the turn (stretched drops read as streaks), and now and then a stream
	local nextStream = 0
	every(c, life - 0.05, 0.045, function(e)
		local t = v.from + e
		local k = math.random(1, n)
		local a = head(k, t)
		local p = crestAt(v, a, t)
		local turn = Vector3.new(-math.sin(a), 0, math.cos(a)) * (if speed >= 0 then 1 else -1)
		drops(p, unit(turn + UP * 0.45 + outAt(a) * 0.25, UP), 26, 2, 0.5, 0.25, v.model, true)
		if e >= nextStream then
			nextStream = e + 0.16
			fling(p, unit(turn + UP * 0.35, UP), 1, 6, 0.55, 0.5, v.model, v.own)
		end
	end)
end

-- The swirl on the ground: arms of foam light and water winding in from the rim to the eye, turning fast (wound against
-- the turn, so they seem to pour inward), the pool's surface rippling under them. spin(t) is how far round they have
-- turned at cast time t; they grow in over 0.25 s and fade over their last 0.6 s.
local function groundSpiral(
	c: Ctx,
	base: Vector3,
	from: number,
	life: number,
	R: number,
	spin: (t: number) -> number,
	model: Instance?
)
	local ARMS, SEG = 3, 12
	local WIND = math.pi * 2 * 1.2
	local function reach(e: number): number
		return R * (0.35 + 0.65 * out2(e / 0.3))
	end
	local function armAt(k: number, s: number, t: number, e: number): Vector3
		local th = (k - 1) / ARMS * math.pi * 2 + spin(t) - s * WIND
		local r = reach(e) * (1 - s) + 2.2 * s
		return base + Vector3.new(math.cos(th) * r, 0, math.sin(th) * r)
	end
	-- the water of each arm: a low glass stream along it
	for k = 1, ARMS do
		water({
			path = function(e, u)
				return armAt(k, u * 0.95, from + e, e) + UP * 0.45
			end,
			width = function(e)
				return 2.3 * math.clamp(e / 0.2, 0.3, 1)
			end,
			life = life,
			thin = "far",
			ripple = 0.4,
			ignore = model,
			full = c.mine,
		})
	end
	-- foam light along each arm, thick at the rim, thin into the eye
	local segs: { FX.Handle } = {}
	for _ = 1, ARMS * SEG do
		table.insert(segs, held("cylinder", NEON, FOAM_LIT, life))
	end
	-- the pool's surface: the river's ripple disc spread over the whole swirl
	local pool = held(kit("ak_ripple", "ring"), GLASS, SHALLOW, life)
	local done = false
	tickAs(c, life + 0.1, function(e)
		if done then
			return
		end
		if e >= life then
			done = true
			for _, h in segs do
				FX.release(h)
			end
			FX.release(pool)
			return
		end
		local t = from + e
		local fade = smooth(e / 0.25) * (1 - smooth((e - (life - 0.6)) / 0.6))
		local idx = 0
		for k = 1, ARMS do
			local last = armAt(k, 0, t, e) + UP * 0.95
			for j = 1, SEG do
				local s = j / SEG * 0.95
				local p = armAt(k, s, t, e) + UP * 0.95
				idx += 1
				segPut(segs[idx], last, p, 1.3 * (1 - 0.6 * s), 1 - 0.88 * fade)
				last = p
			end
		end
		local r = reach(e)
		put(
			pool,
			CFrame.new(base + UP * 0.08) * CFrame.Angles(0, -spin(t) * 0.5, 0),
			Vector3.new(r * 2, r * 0.12, r * 2),
			1 - 0.5 * fade
		)
	end)
end

-- The eye: a dark disc of deep water at the heart, its own ripples turning, rings of light drawn down into it.
local function sinkingEye(
	c: Ctx,
	base: Vector3,
	life: number,
	spin: (t: number) -> number,
	from: number
)
	local disc = held("cylinder", GLASS, EYE, life)
	local swirl = held(kit("ak_ripple", "ring"), GLASS, EYE:Lerp(CURRENT, 0.4), life)
	local done = false
	tickAs(c, life + 0.1, function(e)
		if done then
			return
		end
		if e >= life then
			done = true
			FX.release(disc)
			FX.release(swirl)
			return
		end
		local k = out2(e / 0.25) * (1 - smooth((e - (life - 0.5)) / 0.5))
		local r = 4.6 * k
		put(
			disc,
			CFrame.new(base + UP * 0.12) * CFrame.Angles(0, 0, math.pi / 2),
			Vector3.new(0.2, r * 2, r * 2),
			1 - 0.82 * k
		)
		put(
			swirl,
			CFrame.new(base + UP * 0.22) * CFrame.Angles(0, -spin(from + e) * 1.6, 0),
			Vector3.new(r * 1.7, r * 0.2, r * 1.7),
			1 - 0.7 * k
		)
	end)
	every(c, life - 0.3, 0.13, function()
		ArtKit.ring(c, {
			at = base + UP * 0.3,
			r0 = 6,
			r1 = 0.6,
			life = 0.32,
			color = JADE:Lerp(EYE, 0.25),
			ease = "in",
			height = 0.45,
			t0 = 0.25,
		})
	end)
end

-- ------------------------------------------------------------------ Z: Serpent Dash

-- The fighter becomes the head of a water serpent: it rears up out of a pool at the feet, coils once round the body and
-- looms over it, then lunges with the dash, its head out ahead of the diving fighter (a flat dive is seen end-on from
-- behind, so the head reaches past the body), its body stretched back along the path, walls of water peeling off both
-- sides like a wake; at the end it strikes into the ground and bursts.
local function serpentDash(c: Ctx)
	local spec = c.spec
	local hitAt = spec.hitAt
	local travel = math.max(spec.activeFor, 0.12)
	local dist = if spec.dashStuds > 0 then spec.dashStuds else 28
	local r = ArtKit.root(c)
	if not r then
		return
	end
	local fwd, right = ArtKit.basis(c)
	local start = r.Position
	local g0 = ArtKit.ground(c, start)
	local model = c.model
	local own = c.mine
	local big = formed(c)
	local sc = if big then 1.6 else 1
	local t0 = FX.now() - c.late
	local strikeT = hitAt + travel + 0.07 -- the head strikes just past the end of the dash
	if not ArtKit.seen(c, start) then
		return
	end

	ArtKit.charge(c, { color = JADE, seconds = hitAt, strength = 0.55 })

	-- where the fighter is along the dash at cast time t: its root once it moves (the server's dash; a dash cut short
	-- keeps the serpent on the fighter), else the line it will take
	local moved = false
	local function base(t: number): Vector3
		local k = math.clamp((t - hitAt) / travel, 0, 1)
		local rr = ArtKit.root(c)
		if rr then
			if not moved and (rr.Position - start):Dot(fwd) > 1.5 then
				moved = true
			end
			if moved then
				return rr.Position
			end
		end
		return start + fwd * (dist * k)
	end

	-- 0.00: the river pools at the feet and draws in
	cue(c, 0, function()
		wet(g0, 5 * sc, 4)
		ripple({
			at = g0.pos + UP * 0.08,
			r0 = 1,
			r1 = 7.5 * sc,
			life = 0.6,
			color = SHALLOW,
			material = GLASS,
			t0 = 0.3,
		})
		ArtKit.ring(c, {
			at = g0.pos + UP * 0.3,
			r0 = 6.5 * sc,
			r1 = 1.2,
			life = 0.3,
			color = JADE,
			ease = "in",
			height = 0.45,
		})
	end)
	for _, at in { 0.12, 0.2 } do
		cue(c, at, function()
			crown(ArtKit.inDisc(g0.pos, 2.5 * sc), UP, 1.7 * sc, 8)
		end)
	end

	-- the serpent (out of the form; in it, the creature is the serpent and surges itself)
	if not big then
		local REAR = 0.27
		-- rearing: up out of the pool behind-left, once round the body, looming over and behind the head; drawn back
		-- just before the strike
		local function rearAt(t: number): Vector3
			local k = smooth(t / REAR)
			local a = math.pi * 1.25 - math.pi * 2 * k
			local rr = 2.6 * (1 - 0.4 * k)
			local h = -2.9 + 7.1 * out2(t / REAR)
			local pull = smooth((t - 0.2) / 0.1)
			return start
				+ (right * math.cos(a) + fwd * math.sin(a)) * rr
				+ UP * h
				- fwd * (1.2 * pull)
				+ UP * (0.5 * pull)
		end
		-- striking: the head corkscrews round the diving fighter just ahead of it, so the body it trails coils round
		-- the path behind (a flat dive is seen end-on from behind: rings round the fighter read where a straight body
		-- hides behind it); past the end it unwinds and lunges on and down into the ground
		local function strikeAt(t: number): Vector3
			local b = base(t)
			local reach = smooth((t - hitAt) / 0.06)
			local lunge = smooth((t - hitAt - travel) / 0.07)
			local phi = math.pi * 0.5 + math.pi * 4 * math.clamp((t - hitAt) / travel, 0, 1.25)
			local coilR = 2.3 * reach * (1 - lunge)
			return b
				+ fwd * (2.6 * reach + 6 * lunge)
				+ (right * math.cos(phi) + UP * math.sin(phi)) * coilR
				+ UP * (1 - 4 * lunge)
		end
		local function neckAt(t: number): Vector3
			if t <= hitAt then
				return rearAt(t)
			end
			return rearAt(hitAt):Lerp(strikeAt(t), smooth((t - hitAt) / 0.05))
		end
		cue(c, 0.02, function()
			local tS = FX.now() - t0
			serpent(own, {
				head = function(e)
					return neckAt(tS + e)
				end,
				life = math.max(0.05, strikeT - tS),
				len = 26,
				width = function(e)
					return 1.2 + 1.2 * smooth((tS + e - hitAt + 0.04) / 0.08)
				end,
				size = function(e)
					local t = tS + e
					return (4.2 + 2.6 * smooth((t - hitAt) / 0.08)) * smooth(e / 0.1 + 0.15)
				end,
				tail = -UP,
				wave = 0.6,
				waves = 2.2,
				swim = 12,
				whiskers = true,
				glow = 0.6,
				ignore = model,
				full = own,
				onEnd = function(head)
					-- the strike: the head bites into the ground ahead and bursts
					local at = head.Position
					local g = ArtKit.ground(c, at)
					local hp = at:Lerp(g.pos + UP * 1.2, 0.5)
					crown(g.pos, unit(UP + fwd * 0.35, UP), 6.2)
					flare(hp, 6.5, 0.34)
					ArtKit.ring(c, {
						at = hp,
						up = toCam(hp, -fwd),
						r0 = 1.5,
						r1 = 9.5,
						life = 0.38,
						color = JADE,
						height = 0.6,
					})
					ripple({
						at = g.pos + UP * 0.1,
						r0 = 2,
						r1 = 13,
						life = 0.9,
						color = SHALLOW,
						material = GLASS,
						t0 = 0.3,
					})
					ripple({ at = g.pos + UP * 0.14, r0 = 1.5, r1 = 11, life = 0.6, t0 = 0.4 })
					spout(g, 9, 2.6, 0.9, model, own)
					drops(hp, unit(fwd + UP * 1.4, UP), 26, ArtKit.n(c, 24, hp, 6), 0.6, 0.8, model)
					wet(g, 6, 6)
					mist(c, g.pos + UP, 3, 1.4)
					ArtKit.punch(c, hp, "heavy", JADE)
				end,
			})
		end)
	else
		-- in the form: the creature's mouth strikes at the end
		cue(c, strikeT, function()
			local at = ArtKit.hand(c, "Head")
			local g = ArtKit.ground(c, at)
			crown(g.pos, UP, 8)
			flare(at, 9, 0.4)
			ArtKit.ring(c, {
				at = at,
				up = toCam(at, -fwd),
				r0 = 2,
				r1 = 14,
				life = 0.42,
				color = JADE,
				height = 0.8,
			})
			ripple({
				at = g.pos + UP * 0.1,
				r0 = 3,
				r1 = 18,
				life = 1,
				color = SHALLOW,
				material = GLASS,
				t0 = 0.3,
			})
			spout(g, 13, 3.6, 1, model, own)
			drops(at, unit(fwd + UP, UP), 30, ArtKit.n(c, 30, at, 8), 0.7, 0.9, model)
			wet(g, 8, 6)
			ArtKit.punch(c, at, "heavy", JADE)
		end)
	end

	-- the release: the river kicks back off the start as it lunges
	cue(c, hitAt, function()
		local rr = ArtKit.root(c)
		local p = if rr then rr.Position else start
		local hands = if big then ArtKit.hand(c, "Head") else ArtKit.hands(c)
		local g = ArtKit.ground(c, p)
		-- (a crown at the feet, even thrown behind, read as a white bowl round the fighter's legs: drops carry the kick)
		ArtKit.ring(c, {
			at = hands + fwd * 1.5,
			up = fwd,
			r0 = 1.2,
			r1 = 6.5 * sc,
			life = 0.32,
			color = JADE,
			height = 0.5,
		})
		flare(hands + fwd * 1.5, 3.2 * sc, 0.24)
		drops(
			g.pos + UP * 0.6,
			unit(-fwd + UP * 1.2, UP),
			22,
			ArtKit.n(c, 16, p, 4),
			0.55,
			0.6,
			model
		)
		ripple({ at = g.pos + UP * 0.1, r0 = 1.5, r1 = 11 * sc, life = 0.7, t0 = 0.4 })
		ArtKit.punch(c, p, "skill", JADE)
	end)

	-- the wake: walls of water peel up off both sides of the path as the serpent cuts through, and break outward
	for i, at in { 0.05, 0.14 } do
		cue(c, hitAt + at, function()
			local mid = start + fwd * (dist * (0.25 + 0.5 * (i - 1)))
			local g = ArtKit.ground(c, mid)
			for _, sd in { -1, 1 } do
				local foot = Vector3.new(mid.X, g.pos.Y, mid.Z) + right * (sd * 1.6 * sc)
				if not wakeWall(foot, right * sd, dist * 0.55, 4.8 * sc, 0.8) then
					drops(
						foot + UP,
						unit(right * sd + UP * 1.4, UP),
						18,
						ArtKit.n(c, 10, foot, 3),
						0.55,
						0.5,
						model
					)
				end
			end
		end)
	end
	-- ripples and wet ground left down the path as the head passes
	for k = 1, 4 do
		local frac = k / 4
		cue(c, hitAt + travel * frac, function()
			local p = start + fwd * (dist * frac)
			local g = ArtKit.ground(c, p)
			ripple({ at = g.pos + UP * 0.1, r0 = 1, r1 = 6.5 * sc, life = 0.8, t0 = 0.5 })
			wet(g, 3.4 * sc, 5)
			drops(g.pos + UP * 0.5, UP, 14, ArtKit.n(c, 5, g.pos, 2), 0.5, 0.7, model, true)
		end)
	end
	-- the aftermath: the trail stays wet, the ripples keep spreading down it, sunlight glints on the water
	cue(c, strikeT + 0.1, function()
		for k = 0, 3 do
			local p = start + fwd * (dist * (k + 0.5) / 4)
			local g = ArtKit.ground(c, p)
			ripple({
				at = g.pos + UP * 0.08,
				r0 = 1,
				r1 = 7 * sc,
				life = 1.6,
				color = SHALLOW,
				material = GLASS,
				t0 = 0.45,
				delay = k * 0.12,
			})
			if k % 2 == 0 then
				mist(c, g.pos + UP * 0.8, 1, 1.3)
			end
			-- the river settling where the body fell: a late spurt here and there down the trail
			if k > 0 then
				after(0.12 + 0.14 * k, function()
					crown(g.pos, UP, 2.2 * sc, 8)
				end)
			end
		end
		local mid = start + fwd * (dist * 0.55)
		glints(c, ArtKit.ground(c, mid).pos, dist * 0.45, 1.6, 0.07)
	end)
end

-- ------------------------------------------------------------------ X: Coil Volley (the cast; the flight is below)

-- Four water serpents rise out of the ground and coil round the body, faster and faster, then gather round the striking
-- palm, where the river's pearl swells; on each shot one uncoils off the palm and flies (the flight below).
local function coilVolley(c: Ctx)
	local spec = c.spec
	local hitAt = spec.hitAt
	local proj = spec.projectile
	local shots = if proj and proj.shots > 0 then proj.shots else 4
	local spacing = if proj and proj.spacing > 0 then proj.spacing else 0.12
	local r = ArtKit.root(c)
	if not r then
		return
	end
	local fwd, right = ArtKit.basis(c)
	local model = c.model
	local own = c.mine
	local big = formed(c)
	local sc = if big then 1.5 else 1
	local t0 = FX.now() - c.late
	local g0 = ArtKit.ground(c, r.Position)
	local lastShot = hitAt + spacing * (shots - 1)
	if not ArtKit.seen(c, r.Position) then
		return
	end
	-- the striking palm (the creature's mouth in the form)
	local function palm(): Vector3
		return ArtKit.hand(c, "RightHand")
	end

	ArtKit.charge(c, { color = JADE, seconds = hitAt, strength = 0.6 })
	cue(c, 0, function()
		if big then
			return
		end
		wet(g0, 4.5, 4)
		ripple({
			at = g0.pos + UP * 0.08,
			r0 = 1,
			r1 = 6.5,
			life = 0.6,
			color = SHALLOW,
			material = GLASS,
			t0 = 0.3,
		})
		-- a ring of water circling the feet until the last shot
		local center = g0.pos
		water({
			path = function(e, u)
				local a = e * 7 + u * math.pi * 1.7
				local rr = 3.4 - 0.4 * u
				return center
					+ Vector3.new(
						math.cos(a) * rr,
						0.45 + 0.25 * math.sin(u * 9 + e * 12),
						math.sin(a) * rr
					)
			end,
			width = function(e)
				return 0.9 * math.clamp(e / 0.1, 0.3, 1)
			end,
			life = lastShot + 0.15,
			thin = "far",
			ignore = model,
			full = own,
		})
	end)
	-- the coils
	for k = 1, shots do
		local shotT = hitAt + spacing * (k - 1)
		local phase = (k - 1) * math.pi * 2 / shots
		cue(c, 0.01 * k, function()
			local tS = FX.now() - t0
			local rr0 = ArtKit.root(c)
			local center = if rr0 then rr0.Position else r.Position
			local rad = if big then 4 else 2.5
			serpent(own, {
				head = function(e)
					local t = tS + e
					local spin = phase + 6 * t + 10 * t * t
					local orbit: Vector3
					if big then
						orbit = palm()
							+ (right * math.cos(spin) + UP * math.sin(spin)) * rad
							- fwd * 1.5
					else
						local h = -2.6 + (3.8 + 0.35 * k) * out2(t / 0.24)
						orbit = center + Vector3.new(math.cos(spin) * rad, h, math.sin(spin) * rad)
					end
					-- they gather round the palm before their shot, circling it tight
					local gather = smooth((t - 0.16 - 0.02 * k) / 0.1)
					local tight = palm()
						+ (right * math.cos(spin * 1.3) + UP * math.sin(spin * 1.3)) * (0.9 * sc)
						- fwd * 0.6
					return orbit:Lerp(tight, gather)
				end,
				life = math.max(0.05, shotT - tS),
				len = 6.5 * sc,
				width = function(e)
					return 0.75 * sc * math.clamp(e / 0.08, 0.3, 1)
				end,
				size = function(e)
					return 2.2 * sc * smooth(e / 0.08 + 0.2)
				end,
				tail = -UP,
				wave = 0.35,
				waves = 1.4,
				swim = 14,
				eyes = false,
				fall = false,
				plain = true,
				ignore = model,
				full = own,
			})
		end)
	end
	-- the pearl in the palm, swelling through the wind-up and held through the volley
	cue(c, 0.1, function()
		pearl(c, function()
			return palm() + fwd * 0.5
		end, 0.95 * sc, lastShot - 0.1 + 0.06, 0.14)
	end)
	-- each shot: the palm kicks the river out (the serpent itself is the flight)
	for k = 1, shots do
		local shotT = hitAt + spacing * (k - 1)
		cue(c, shotT, function()
			local hand = palm()
			crown(hand + fwd * 0.8, unit(fwd + UP * 0.2, fwd), 1.9 * sc, 8)
			ArtKit.ring(c, {
				at = hand + fwd * 1.2,
				up = fwd,
				r0 = 0.8,
				r1 = (if k == shots then 3.6 else 2.4) * sc,
				life = 0.2,
				color = JADE,
				height = 0.4,
			})
			ripple({
				at = hand + fwd * 1.4,
				up = toCam(hand, -fwd),
				r0 = 0.6,
				r1 = 2 * sc,
				life = 0.22,
				t0 = 0.6,
			})
			flare(hand + fwd * 0.6, 2.6 * sc, 0.22, k == 1)
			drops(hand, unit(fwd + UP * 0.25, fwd), 26, ArtKit.n(c, 8, hand, 3), 0.45, 0.35, model)
			ArtKit.punch(c, hand, if k == 1 then "skill" else "light", JADE)
		end)
	end
end

-- One Coil Volley shot on its carrier `p` (CombatFX moves it, its -Z along the flight): a water serpent swimming through
-- the air, weaving in its own plane (each of the four in another, so they braid), its body following the S it swims,
-- drops shed off it. It bursts into a crown where it lands.
local volleyCount = 0
local function volleyFlight(
	d: number,
	p: BasePart,
	mine: boolean,
	others: boolean
): ((Vector3, boolean?, number?) -> (), () -> ())
	volleyCount += 1
	local n = volleyCount
	-- a shot flying straight away from the camera behind stays on one spot of the screen, right behind the palm: each
	-- serpent swings wide out of the palm to its own side (right, left, up-right, up-left for shots 1 to 4), then weaves
	-- back across the line onto the shot, narrowing as it goes, so the four fan out and braid (the server's hit is the
	-- carrier's; this is only where the water swims round it)
	local tilt = ({ 0, math.pi, math.pi / 3, math.pi * 2 / 3 })[(n - 1) % 4 + 1]
	local hs = math.clamp(d * 0.8, 3.6, 5.2)
	local amp = math.clamp(d * 0.65, 2.5, 4.6)
	local lastPos = p.Position
	local lastDir = p.CFrame.LookVector
	local c = loose(p, p.Position, mine)
	local function headAt(e: number): Vector3
		if p.Parent == nil then
			return lastPos
		end
		local cf = p.CFrame
		lastDir = cf.LookVector
		local s = cf.RightVector * math.cos(tilt) + cf.UpVector * math.sin(tilt)
		local spread = amp * (1 - 0.75 * smooth(e / 0.45))
		lastPos = cf.Position + s * (math.sin(e * 16) * spread * smooth(e / 0.05))
		return lastPos
	end
	local prev = FX.others
	FX.others = others
	local snake = serpent(mine, {
		head = headAt,
		life = 3,
		len = 16,
		grow = 0.12,
		width = function(e)
			return 1.9 * math.clamp(e / 0.06, 0.35, 1)
		end,
		size = function(e)
			return hs * smooth(e / 0.06 + 0.25)
		end,
		wave = 0.4,
		waves = 1.2,
		swim = 14,
		glow = 0.62,
		full = mine,
	})
	-- the pearl it carries in its jaws: a bright point that reads far down the line
	local gem = held("ball", NEON, PEARL, 3)
	local gemGlow = held("ball", NEON, JADE, 3)
	local gemDone = false
	local function gemOff()
		if not gemDone then
			gemDone = true
			FX.release(gem)
			FX.release(gemGlow)
		end
	end
	ArtKit.tickAs(c, 3, function(e)
		if gemDone then
			return
		end
		if not snake.alive() or e > 2.9 then
			gemOff()
			return
		end
		local h = snake.head()
		local at = h.Position + h.LookVector * (hs * 0.55) - h.UpVector * (hs * 0.06)
		local k = smooth(e / 0.08)
		put(gem, CFrame.new(at), Vector3.one * hs * 0.24 * k, 0)
		put(gemGlow, CFrame.new(at), Vector3.one * hs * 0.6 * k, 0.7)
	end)
	-- drops fall off it as it swims
	local shed = ArtKit.every(c, 3, 0.05, function()
		if snake.alive() and FX.detail(lastPos, mine) >= 0.5 then
			drops(snake.at(rnd(0.15, 0.85)), -UP, 4, 1, 0.45, 0.4, nil, true)
		end
	end)
	FX.others = prev
	local function stop()
		shed.stop()
		gemOff()
		snake.stop(true)
	end
	return function(at: Vector3, _onFighter: boolean?, _hold: number?)
		stop()
		if FX.detail(at, mine) <= 0 then
			return
		end
		local pv = FX.others
		FX.others = others
		local ok, err = tryCall(function()
			local fwd = unit(lastDir, Vector3.new(0, 0, -1))
			local face = toCam(at, -fwd)
			fling(at, unit(-fwd * 0.4 + face * 0.6, UP), 6, 6, 0.8, 0.6, nil, mine)
			flare(at, 5.2, 0.3)
			ArtKit.ring(
				c,
				{ at = at, up = face, r0 = 1, r1 = 8, life = 0.34, color = JADE, height = 0.55 }
			)
			ripple({ at = at, up = face, r0 = 0.8, r1 = 5.5, life = 0.32, t0 = 0.5 })
			drops(at, unit(-fwd + UP, UP), 24, ArtKit.n(c, 18, at, 5), 0.55, 0.85)
			local g = FX.ground(at, nil)
			if g.hit and at.Y - g.pos.Y < 8 then
				ripple({ at = g.pos + UP * 0.1, r0 = 1.5, r1 = 10, life = 0.8, t0 = 0.45 })
				ripple({
					at = g.pos + UP * 0.06,
					r0 = 1,
					r1 = 8,
					life = 1.5,
					color = SHALLOW,
					material = GLASS,
					t0 = 0.4,
					delay = 0.12,
				})
				spout(g, 6.5, 2.2, 0.7, nil, mine)
				wet(g, 4.5, 5)
			end
			mist(c, at, 2, 1.2)
			ArtKit.punch(c, at, "light")
		end)
		FX.others = pv
		if not ok then
			report("coil volley impact", err)
		end
	end,
		stop
end

-- ------------------------------------------------------------------ C: Whirlpool

-- A serpent is thrown high over the field and dives head first into the aim; the ground turns to river and swirls: arms
-- of foam and water wind in to a dark sinking eye, turning faster and faster; on the hit a curved wall of water rises
-- round it, leaning in over the eye and turning, foam racing round its crest and spray flung off it along the turn; the
-- river's pearl glows over the eye and the serpent circles inside, leaping out and diving, sweeping into the heart on the
-- middle pulses; on the last it bursts up out of the eye riding a geyser, the wall is thrown outward, and it dives back.
-- Drawn 1.3x the hit radius, so the whirlpool fills the frame from the camera behind.
local function whirlpool(c: Ctx)
	local spec = c.spec
	local hitAt = spec.hitAt
	local R = (if spec.radius > 0 then spec.radius else 14) * 1.3
	local times = ArtKit.pulses(spec)
	local last = times[#times]
	local center = ArtKit.center(c)
	local g = ArtKit.ground(c, center + UP * 2)
	local base = g.pos
	local model = c.model
	local own = c.mine
	local big = formed(c)
	local fwd = ArtKit.basis(c)
	local t0 = FX.now() - c.late
	local endT = last + 0.6 -- the serpent is back under
	local fadeT = endT + 1.4 -- the swirl has wound down
	if not ArtKit.seen(c, base) then
		return
	end

	-- the vortex at cast time t: how far round the wall has turned, how wide it stands, how tall, how far fallen
	local function angle(t: number): number
		local e = math.max(0, t - hitAt)
		return e * 2.4 + e * e * 2
	end
	-- how far round the swirl on the ground has turned: speeding up through the charge and the pulses (about 8 rad/s by
	-- the geyser), then winding down
	local T1 = last + 0.2
	local SA, SB, TAU = 2.5, 2.6, 0.8
	local function spin(t: number): number
		if t <= T1 then
			return SA * t + SB * t * t
		end
		local w1 = SA + 2 * SB * T1
		return SA * T1 + SB * T1 * T1 + w1 * TAU * (1 - math.exp(-(t - T1) / TAU))
	end
	local function radius(t: number): number
		local k = 0
		for i, tp in times do
			if i > 1 and i < #times then
				k += smooth((t - tp) / 0.12)
			end
		end
		return (R - 2.5) - 1.6 * k
	end
	local function height(t: number): number
		local rise = out2((t - hitAt) / 0.22)
		local k = 0
		for i, tp in times do
			if i > 1 then
				k += smooth((t - tp) / 0.1)
			end
		end
		return (11 + 1.2 * k) * rise
	end
	local function collapse(t: number): number
		return smooth((t - last) / 0.4)
	end

	ArtKit.charge(c, { color = JADE, seconds = hitAt, strength = 0.65 })

	-- 0.00: the ground at the aim turns to river
	cue(c, 0, function()
		wet(g, R, 7)
		ripple({
			at = base + UP * 0.06,
			r0 = 2,
			r1 = R + 1,
			life = 0.55,
			color = SHALLOW,
			material = GLASS,
			t0 = 0.35,
		})
		ArtKit.ring(
			c,
			{ at = base + UP * 0.3, r0 = R + 2, r1 = R - 1, life = 0.32, color = JADE, ease = "in" }
		)
	end)
	for _, at in { 0.16, 0.23 } do
		cue(c, at, function()
			crown(ArtKit.inDisc(base, R * 0.45), UP, 2.2, 8)
		end)
	end
	-- 0.05: the swirl starts (first, so it reads before the wall and through it): arms of foam and water winding in to
	-- the eye, the pool's surface rippling under them, the dark eye opening at the heart
	cue(c, 0.05, function()
		local tS = FX.now() - t0
		groundSpiral(c, base, tS, fadeT - tS, R * 0.95, spin, model)
		sinkingEye(c, base, fadeT - 0.2 - tS, spin, tS)
	end)
	-- water rises off the raised palms (the clip holds them overhead 0.08 to 0.22)
	if not big then
		cue(c, 0.04, function()
			for k = 0, 1 do
				local side = if k == 0 then "LeftHand" else "RightHand"
				water({
					path = function(e, u)
						local hand = ArtKit.hand(c, side)
						local a = e * 13 + k * math.pi + u * 3
						return hand
							+ Vector3.new(math.cos(a) * 0.7, u * 2.4 + e * 3, math.sin(a) * 0.7)
					end,
					width = function()
						return 0.7
					end,
					life = 0.24,
					thin = "far",
					plain = true,
					ignore = model,
					full = own,
				})
			end
		end)
	end

	-- the diver: thrown high from the raised palms (the creature's mouth in the form), down head first into the aim at
	-- the hit, then circling inside the whirlpool until it rides the geyser up and dives back under
	cue(c, 0.08, function()
		local tS = FX.now() - t0
		local from = if big then ArtKit.hand(c, "Head") else ArtKit.hands(c) + UP * 1.5
		local apex = from:Lerp(base, 0.45) + UP * (if big then 8 else 13)
		local dive = base - UP * 1.5
		local theta0 = math.atan2(-fwd.Z, -fwd.X) -- it comes up first on the caster's side
		local function neckAt(t: number): Vector3
			if t <= hitAt then
				local k = math.clamp((t - 0.08) / math.max(hitAt - 0.08, 0.05), 0, 1)
				local kk = k * k * (1.3 - 0.3 * k)
				local a = from:Lerp(apex, kk)
				local b = apex:Lerp(dive, kk)
				return a:Lerp(b, kk)
			end
			-- circling inside, breaking the surface and diving (under the ground it's hidden: the river's surface),
			-- sweeping into the heart on the middle pulses
			local e = t - hitAt
			local sweep = 0
			for i, tp in times do
				if i > 1 and i < #times then
					sweep = math.max(sweep, math.exp(-((t - tp + 0.02) / 0.07) ^ 2))
				end
			end
			local a = theta0 + e * 5.2
			local rr = (radius(t) * 0.55) * (1 - 0.85 * sweep)
			local y = -2 + 11 * math.abs(math.sin(e * 5.5)) + 2.2 * sweep
			local swim = base + Vector3.new(math.cos(a) * rr, y, math.sin(a) * rr)
			if t < last - 0.12 then
				return dive:Lerp(swim, smooth(e / 0.1))
			end
			-- the geyser: down into the eye, up the column, over the top, and back down
			local up = 15
			if t < last then
				return swim:Lerp(base - UP * 2, smooth((t - (last - 0.12)) / 0.12))
			elseif t < last + 0.28 then
				return base + UP * (-2 + (up + 2) * out2((t - last) / 0.28))
			elseif t < last + 0.4 then
				local k = (t - last - 0.28) / 0.12
				return base + UP * up + fwd * (2 * smooth(k)) + UP * (0.8 * math.sin(k * math.pi))
			end
			local k = math.clamp((t - last - 0.4) / math.max(endT - last - 0.4, 0.05), 0, 1)
			return base + fwd * 2 * (1 - k) + UP * (up - (up + 3) * k * k)
		end
		serpent(own, {
			head = function(e)
				return neckAt(tS + e)
			end,
			life = math.max(0.05, endT - tS),
			len = 24,
			width = function(e)
				return 1.6 + 0.6 * smooth((tS + e - 0.15) / 0.15)
			end,
			size = function(e)
				return 5 * smooth(e / 0.1 + 0.2)
			end,
			tail = -UP,
			grow = 0.25,
			wave = 0.8,
			waves = 2,
			swim = 11,
			whiskers = true,
			glow = 0.6,
			ignore = model,
			full = own,
		})
	end)

	-- pulse 1 (the hit): the diver hits the heart and the whirlpool spins up
	cue(c, hitAt, function()
		local cam = toCam(base, -fwd)
		crown(base, UP, 7)
		flare(base + UP * 1.5, 8, 0.36)
		ArtKit.ring(
			c,
			{ at = base + UP * 0.4, r0 = 2, r1 = R + 3, life = 0.45, color = JADE, height = 0.7 }
		)
		ripple({ at = base + UP * 0.12, r0 = 2, r1 = R + 1, life = 0.7, t0 = 0.4 })
		drops(base + UP, UP, 30, ArtKit.n(c, 24, base, 6), 0.6, 0.7, model)
		ArtKit.punch(c, base, "heavy", JADE)
		local life = endT - hitAt + 0.35
		local v: Vortex = {
			c = c,
			base = base,
			from = hitAt,
			life = life,
			radius = radius,
			height = height,
			angle = angle,
			collapse = collapse,
			near = unit(Vector3.new(cam.X, 0, cam.Z), -fwd),
			model = model,
			own = own,
		}
		local walls = vortexWalls(v, 9)
		crestArcs(v, 3, 1.5, 1.45, last - hitAt + 0.3)
		pearl(c, function(e)
			return base + UP * (6.5 + 0.5 * math.sin(e * 4))
		end, 2.8, last - hitAt + 0.05, 0.12)
		-- the ring of light at the wall's foot, turning with it
		local rim = held(kit("ak_torus", "ring"), NEON, JADE, life)
		tickAs(c, life + 0.1, function(e)
			if e >= life then
				FX.release(rim)
				return
			end
			local t = hitAt + e
			local rr = radius(t) + 1.2
			local fade = smooth(e / 0.15) * (1 - collapse(t))
			put(
				rim,
				CFrame.new(base + UP * 0.25) * CFrame.Angles(0, -angle(t), 0),
				Vector3.new(rr * 2, 0.6, rr * 2),
				1 - 0.7 * fade
			)
		end)
		-- no wave sheet loaded: the wall as rising glass streams instead
		if not walls then
			for k = 0, 7 do
				water({
					path = function(e, u)
						local t = hitAt + e
						local a = k * math.pi / 4 + angle(t) + u * 0.7
						return base + outAt(a) * (radius(t) - u * 2) + UP * (u * height(t) * 0.8)
					end,
					width = function()
						return 2.2
					end,
					life = last - hitAt + 0.2,
					thin = "far",
					ignore = model,
					full = own,
				})
			end
		end
	end)

	-- the middle pulses: the serpent sweeps into the heart, the river is dragged in, spray bursts off the walls
	for i = 2, #times - 1 do
		cue(c, times[i], function()
			local t = times[i]
			crown(base, UP, 5)
			flare(base + UP * 1.2, 5, 0.26, false)
			ArtKit.ring(c, {
				at = base + UP * 0.35,
				r0 = R,
				r1 = 2,
				life = 0.22,
				color = JADE,
				ease = "in",
				height = 0.55,
			})
			drops(base + UP, UP, 24, ArtKit.n(c, 12, base, 4), 0.55, 0.6, model)
			local rr = radius(t)
			for k = 0, 5 do
				local a = k * 1.047 + angle(t) + 0.5
				local p = base + Vector3.new(math.cos(a) * rr, 0, math.sin(a) * rr)
				if k % 2 == i % 2 then
					crown(p, UP, 2.6, 9)
				end
			end
			ArtKit.punch(c, base, "skill", JADE)
		end)
	end

	-- the last pulse: the geyser, the serpent bursting up out of the eye on it; the walls are thrown outward
	cue(c, last, function()
		spout(g, 24, 6, 1.25, model, own)
		crown(base, UP, 9)
		flare(base + UP * 2, 11, 0.42)
		ArtKit.ring(
			c,
			{ at = base + UP * 0.5, r0 = 2, r1 = R + 6, life = 0.5, color = JADE, height = 0.8 }
		)
		ArtKit.ring(c, {
			at = base + UP * 6,
			r0 = 1.5,
			r1 = 9,
			life = 0.4,
			color = PEARL,
			toColor = JADE,
			height = 0.5,
		})
		ripple({ at = base + UP * 0.12, r0 = 3, r1 = R + 8, life = 0.9, t0 = 0.35 })
		ripple({
			at = base + UP * 0.08,
			r0 = 2,
			r1 = R + 4,
			life = 1.6,
			color = SHALLOW,
			material = GLASS,
			t0 = 0.35,
		})
		drops(base + UP * 3, UP, 40, ArtKit.n(c, 34, base, 8), 0.65, 0.55, model)
		mist(c, base + UP * 2, 4, 2)
		ArtKit.punch(c, base, "heavy", JADE)
		-- the rim thrown out: spray all round as the walls fall
		after(0.22, function()
			local rr = radius(last) + 2
			for k = 0, 5 do
				local a = k * 1.047 + angle(last + 0.22)
				local p = base + Vector3.new(math.cos(a) * rr, 0, math.sin(a) * rr)
				crown(p, unit(Vector3.new(math.cos(a), 1.2, math.sin(a)), UP), 3.2, 10)
			end
		end)
	end)
	-- the serpent dives back under
	cue(c, endT, function()
		crown(base, UP, 5.5)
		ripple({ at = base + UP * 0.1, r0 = 1.5, r1 = 10, life = 0.8, t0 = 0.45 })
		drops(base + UP, UP, 20, ArtKit.n(c, 14, base, 4), 0.55, 0.6, model)
	end)

	-- the aftermath: the geyser rains back down, the pool turns on slowly and settles, sunlight glints on it
	cue(c, last + 0.25, function()
		every(c, 1.3, 0.05, function()
			local p = ArtKit.inDisc(base, 6) + UP * rnd(13, 18)
			drops(p, -UP, 6, 2, 0.5, 0.25, model, true)
		end)
		for k = 0, 2 do
			ripple({
				at = base + UP * (0.06 + 0.02 * k),
				r0 = R * (0.4 + 0.25 * k),
				r1 = R * (0.75 + 0.25 * k),
				life = 2.4,
				color = if k == 1 then JADE else SHALLOW,
				material = if k == 1 then NEON else GLASS,
				t0 = if k == 1 then 0.6 else 0.45,
				fadeAt = 0.45,
				spin = 0.8 - 0.3 * k,
				delay = 0.15 * k,
			})
		end
		mist(c, base + UP, 3, 2.2)
		glints(c, base, R * 0.9, 2.4, 0.06)
	end)
end

-- ------------------------------------------------------------------ V: Serpent Form (PactForms draws it)

local function pactForms(): any
	local m = script.Parent.Parent:FindFirstChild("PactForms")
	if not (m and m:IsA("ModuleScript")) then
		return nil
	end
	local ok, mod = pcall(require, m)
	return if ok and type(mod) == "table" then mod else nil
end

local function serpentForm(c: Ctx)
	local pf = pactForms()
	if pf and type(pf.transformCast) == "function" then
		local ran, err = pcall(pf.transformCast, c)
		if ran then
			return
		end
		report("PactForms.transformCast", err)
	end
	-- a stand-in until PactForms draws the transformation: a jade charge and a flare on the change
	if formed(c) then
		return
	end
	local hitAt = c.spec.hitAt
	ArtKit.charge(
		c,
		{ color = JADE, seconds = hitAt, strength = 1, dim = Color3.fromRGB(40, 150, 160) }
	)
	cue(c, hitAt, function()
		local r = ArtKit.root(c)
		if not r then
			return
		end
		local g = ArtKit.ground(c, r.Position)
		flare(r.Position, 10, 0.6)
		crown(g.pos, UP, 8)
		spout(g, 14, 4, 1, c.model, c.mine)
		ArtKit.punch(c, r.Position, "ultimate", JADE)
	end)
end

-- ------------------------------------------------------------------ F: Air Swim

-- Lift-off on a geyser, then the fighter swims through the air on the neck of a serpent of water: its head out ahead,
-- chasing the river's pearl, its body trailing back along the path with the swim wave running down it, drops falling
-- off it. At the end it dives forward and bursts.
local function airSwim(c: Ctx)
	local spec = c.spec
	local hitAt = spec.hitAt
	local ride = ArtKit.ride(spec)
	local r = ArtKit.root(c)
	if not r then
		return
	end
	local model = c.model
	local own = c.mine
	local big = formed(c)
	local sc = if big then 1.6 else 1
	local fwd = ArtKit.basis(c)
	local g0 = ArtKit.ground(c, r.Position)
	local t0 = FX.now() - c.late
	local endT = hitAt + ride
	if not ArtKit.seen(c, r.Position) then
		return
	end
	local function rootPos(): Vector3
		local rr = ArtKit.root(c)
		return if rr then rr.Position else r.Position
	end

	ArtKit.charge(c, { color = JADE, seconds = hitAt, strength = 0.45 })
	-- the pool, and water climbing the body
	cue(c, 0, function()
		wet(g0, 5 * sc, 5)
		ripple({
			at = g0.pos + UP * 0.08,
			r0 = 1,
			r1 = 7 * sc,
			life = 0.6,
			color = SHALLOW,
			material = GLASS,
			t0 = 0.3,
		})
		if big then
			return
		end
		for k = 0, 1 do
			water({
				path = function(e, u)
					local kk = math.clamp(e / hitAt, 0, 1)
					local a = e * 11 + k * math.pi + u * 2.6
					local rr = 1.9 - 0.4 * u
					local p = rootPos()
					return p
						+ Vector3.new(math.cos(a) * rr, -2.9 + u * 1.8 + kk * 2.6, math.sin(a) * rr)
				end,
				width = function()
					return 0.75
				end,
				life = hitAt + 0.05,
				thin = "far",
				plain = true,
				ignore = model,
				full = own,
			})
		end
	end)
	-- lift-off: a geyser bursts under the fighter
	cue(c, hitAt, function()
		local g = ArtKit.ground(c, rootPos())
		spout(g, 10 * sc, 3.4 * sc, 0.9, model, own)
		-- (a crown round the feet read as a white bowl: the spout and the ripples carry it)
		ripple({ at = g.pos + UP * 0.1, r0 = 1.5, r1 = 11 * sc, life = 0.8, t0 = 0.4 })
		ripple({
			at = g.pos + UP * 0.06,
			r0 = 1,
			r1 = 8 * sc,
			life = 1.4,
			color = SHALLOW,
			material = GLASS,
			t0 = 0.4,
		})
		ArtKit.ring(c, { at = g.pos + UP * 0.3, r0 = 1, r1 = 9 * sc, life = 0.4, color = JADE })
		drops(g.pos + UP, UP, 30, ArtKit.n(c, 22, g.pos, 6), 0.6, 0.5, model)
		ArtKit.punch(c, g.pos, "skill", JADE)
	end)
	if big then
		-- in the form the creature swims itself: drops fall off it for the ride
		cue(c, hitAt, function()
			every(c, ride, 0.12, function()
				drops(ArtKit.hand(c, "Head") - UP * 2, -UP, 4, 2, 0.6, 0.6, model, true)
			end)
		end)
		return
	end

	-- the swim
	cue(c, hitAt, function()
		local tS = FX.now() - t0
		local life = math.max(0.1, endT - tS)
		local look = fwd
		local moving = 0 -- 0 hovering .. 1 swimming along (smoothed)
		local lastE = 0
		local function step(e: number)
			local dt = math.clamp(e - lastE, 0, 0.1)
			lastE = e
			local rr = ArtKit.root(c)
			if rr then
				local v = rr.AssemblyLinearVelocity
				local flat = Vector3.new(v.X, 0, v.Z)
				local want = if flat.Magnitude > 4
					then flat.Unit
					else ArtKit.flat(rr.CFrame.LookVector)
				look = unit(look:Lerp(want, math.min(1, dt * 6)), look)
				local m = math.clamp((v.Magnitude - 4) / 12, 0, 1)
				moving += (m - moving) * math.min(1, dt * 3)
			end
		end
		local snake = serpent(own, {
			head = function(e)
				step(e)
				local p = rootPos()
				local side = flatSide(look)
				local dive = smooth((tS + e - (endT - 0.25)) / 0.25)
				local lift = smooth(e / 0.25)
				-- swimming: out ahead of the rider, weaving (its profile shows from behind); hovering: it circles the
				-- rider, rising and dipping, so the body keeps coiling round them
				local ahead = p
					+ look * (3.2 + 4 * dive)
					+ side * (1.8 * math.sin(e * 2.4))
					+ UP * (0.9 + 0.5 * math.sin(e * 1.7) - 3 * dive)
				local th = e * 2.1
				local around = p
					+ look * 1.6
					+ (side * math.cos(th) * 4 + look * math.sin(th) * 3)
					+ UP * (0.8 + 1.3 * math.sin(th * 2))
				return around:Lerp(ahead, math.max(moving, dive)) - UP * (1.5 * (1 - lift))
			end,
			look = function(_e)
				return if moving > 0.5 then unit(look - UP * 0.15, look) else nil
			end,
			life = life,
			len = 24,
			width = function(e)
				return 2.3 * math.clamp(e / 0.2, 0.3, 1)
			end,
			size = function(e)
				return 5.2 * smooth(e / 0.15 + 0.15)
			end,
			tail = unit(-fwd - UP * 0.3, -fwd),
			wave = 1.1,
			waves = 1.8,
			swim = 7,
			whiskers = true,
			glow = 0.6,
			ignore = model,
			full = own,
			onEnd = function(head)
				local at = head.Position
				local g = ArtKit.ground(c, at)
				crown(if (at - g.pos).Magnitude < 8 then g.pos else at, UP, 5)
				flare(at, 5.5, 0.3)
				ArtKit.ring(
					c,
					{ at = at, up = toCam(at, -look), r0 = 1.2, r1 = 8, life = 0.34, color = JADE }
				)
				drops(at, unit(look + UP, UP), 24, ArtKit.n(c, 22, at, 6), 0.6, 0.8, model)
				if (at - g.pos).Magnitude < 10 then
					ripple({ at = g.pos + UP * 0.1, r0 = 1.5, r1 = 10, life = 0.8, t0 = 0.45 })
					wet(g, 5, 5)
				end
				ArtKit.punch(c, at, "light")
			end,
		})
		-- the pearl it chases, bobbing ahead of the snout
		pearl(c, function(e)
			local h = snake.head()
			return h.Position + h.LookVector * 4.2 + UP * (0.5 * math.sin(e * 3))
		end, 1, life - 0.2, 0.3)
		-- drops fall off the body; spray off the tail; the ground ripples under it when it swims low
		every(c, life, 0.1, function()
			if snake.alive() then
				drops(snake.at(rnd(0.15, 0.9)), -UP, 3, 2, 0.5, 0.5, model, true)
			end
		end)
		every(c, life, 0.18, function()
			if snake.alive() then
				mist(c, snake.at(0.92), 1, 1)
			end
		end)
		every(c, life, 0.3, function()
			if not snake.alive() then
				return
			end
			local n = snake.neck()
			local g = ArtKit.ground(c, n)
			if g.hit and n.Y - g.pos.Y < 12 then
				ripple({ at = g.pos + UP * 0.1, r0 = 1, r1 = 6, life = 0.9, t0 = 0.55 })
			end
		end)
	end)
end

-- ------------------------------------------------------------------ the M1 chain (the water clips)

-- side: where the strike lands across the view (-1 left of the head, +1 right: from behind, a hit straight ahead hides
-- behind the body). 1 left hand, 2 right hand, 3 the right palm sweeping right to left, 4 both palms (the finisher).
type M1Def = { parts: { string }, side: number, size: number }
local M1: { M1Def } = {
	{ parts = { "LeftHand" }, side = -1, size = 2.8 },
	{ parts = { "RightHand" }, side = 1, size = 2.9 },
	{ parts = { "RightHand" }, side = -1, size = 3 },
	{ parts = { "LeftHand", "RightHand" }, side = 0, size = 3.4 },
}

-- Water corkscrewing round the striking hand along its whole swing (the coil: it winds round the path the hand takes).
local function handCoil(c: Ctx, partName: string, from: number, to: number, w: number)
	local part = ArtKit.part(c, partName)
	if not part then
		return
	end
	local start = math.max(from, c.late)
	if start >= to then
		return
	end
	cue(c, start, function()
		if FX.detail(part.Position, c.mine) < 0.5 then
			return
		end
		local tr = FX.track(part, nil, 0.5)
		local span = to - start
		local len, linger = 0.16, 0.14
		local function at(e: number, u: number): Vector3
			local over = math.max(0, e - span)
			local k = math.min(1, over / linger)
			return tr.at(over + u * math.min(len, e) * (1 - 0.6 * k))
		end
		water({
			update = function(e)
				if e <= span then
					tr.record()
				end
			end,
			path = function(e, u)
				local p = at(e, u)
				local q = at(e, math.min(1, u + 0.05))
				local t = unit(p - q, UP)
				local s = flatSide(t)
				local v = s:Cross(t)
				local a = u * 11 - e * 34
				return p + (s * math.cos(a) + v * math.sin(a)) * (0.55 * (1 - 0.4 * u))
			end,
			width = function(e)
				return w * math.clamp(e / 0.04, 0.35, 1)
			end,
			life = span + linger * 0.6,
			thin = "far",
			ignore = c.model,
			full = c.mine,
		})
	end)
end

-- The strike lands: the serpent's head bursts on the point into a crown, the river's ripple standing across it.
local function m1Burst(c: Ctx, contact: Vector3, fwd: Vector3, big: boolean)
	local face = toCam(contact, -fwd)
	-- (a crown in the air read as a glass bowl: the head bursts into streams flung out of the strike)
	fling(
		contact,
		unit(fwd * 0.5 + face * 0.5, fwd),
		if big then 6 else 4,
		if big then 5.5 else 3.6,
		if big then 0.7 else 0.5,
		if big then 0.6 else 0.5,
		c.model,
		c.mine
	)
	flare(contact, if big then 5 else 3.2, if big then 0.32 else 0.24, big)
	ArtKit.ring(c, {
		at = contact,
		up = face,
		r0 = 0.8,
		r1 = if big then 7 else 3.8,
		life = if big then 0.34 else 0.26,
		color = JADE,
		height = if big then 0.5 else 0.34,
	})
	ripple({ at = contact, up = face, r0 = 0.5, r1 = if big then 5 else 3, life = 0.3, t0 = 0.5 })
	drops(
		contact,
		unit(fwd + UP * 0.35, UP),
		22,
		ArtKit.n(c, if big then 16 else 8, contact, 3),
		0.5,
		0.6,
		c.model
	)
	if big then
		local g = ArtKit.ground(c, contact)
		spout(g, 6.5, 2, 0.6, c.model, c.mine)
		ripple({ at = g.pos + UP * 0.1, r0 = 1, r1 = 8, life = 0.7, t0 = 0.45 })
		wet(g, 4, 4)
		mist(c, contact, 2, 1.2)
		ArtKit.punch(c, contact, "skill", JADE)
	else
		ArtKit.punch(c, contact, "light")
	end
end

local function m1(c: Ctx)
	local spec = c.spec
	local idx = math.clamp(spec.index, 1, #M1)
	local m = M1[idx]
	local hit = spec.hitAt
	local big = idx == #M1
	local inForm = formed(c)
	local sc = if inForm then 1.6 else 1
	if not inForm then
		for _, name in m.parts do
			handCoil(c, name, 1 / 30, hit + 0.05, 0.85)
		end
	end
	local fwd, right = ArtKit.basis(c)
	-- where it lands: out past the striking hand, beside the head where the camera behind sees it (the finisher further
	-- out and up, past the body's outline); in the form, ahead of the creature's mouth
	local function contactNow(): Vector3
		if inForm then
			return ArtKit.hand(c, "Head") + fwd * 8 - UP * 1.5
		end
		local chest = ArtKit.chest(c)
		if big then
			return chest + fwd * 7 + UP * 1.7
		end
		return chest + fwd * 5.4 + right * (if m.side < 0 then -4 else 2.4) + UP
	end
	local lead = if idx == 3 then 0.13 else 0.1
	local from = math.max(0, hit - lead)
	local t0 = FX.now() - c.late
	cue(c, from, function()
		local chest = ArtKit.chest(c)
		if not ArtKit.seen(c, chest) or FX.detail(chest, c.mine) < 0.5 then
			-- far away: just the burst
			return
		end
		local tS = FX.now() - t0
		local sides: { number } = if m.side == 0 then { -1, 1 } else { m.side }
		for n, sd in sides do
			local start = if inForm
				then ArtKit.hand(c, "Head")
				else ArtKit.hand(c, if sd < 0 then "LeftHand" else "RightHand") - fwd * 0.6
			local dst = contactNow()
			local function neckAt(e: number): Vector3
				local k = math.clamp((tS - from + e) / lead, 0, 1)
				local kk = k * k * (1.6 - 0.6 * k)
				if idx == 3 then
					-- the palm's sweep: the serpent swings across the front, right to left
					local center = chest + fwd * 0.8
					local a = math.rad(70 - 160 * kk)
					local rad = 3 + 3.6 * kk
					return center
						+ right * (math.sin(a) * rad)
						+ fwd * (math.cos(a) * rad)
						+ UP * (0.6 + 0.4 * kk)
				elseif big then
					-- both palms: two serpents twist round each other on the way out
					local p = start:Lerp(dst, kk)
					local a = kk * math.pi * 3 + (if n == 1 then 0 else math.pi)
					return p + (right * math.cos(a) + UP * math.sin(a)) * (1.1 * (1 - kk) * sc)
				end
				-- out from behind the shoulder, bowing out to its side
				local p1 = start + right * (sd * 2.4) + fwd * 1 + UP * 0.8
				local p2 = dst + right * (sd * 1.8) - fwd * 1.2
				return bezier(start, p1, p2, dst, kk)
			end
			serpent(c.mine, {
				head = neckAt,
				life = math.max(0.03, hit - tS),
				len = (if big then 7 else 6) * sc,
				grow = 0.06,
				width = function(e)
					return (if big then 1.15 else 1) * sc * math.clamp(e / 0.04, 0.4, 1)
				end,
				size = function(e)
					return m.size * sc * smooth(e / 0.05 + 0.3)
				end,
				tail = -fwd,
				wave = 0.3,
				waves = 1.2,
				swim = 18,
				eyes = big,
				plain = true,
				ignore = c.model,
				full = c.mine,
			})
		end
	end)
	cue(c, hit, function()
		local contact = contactNow()
		if idx == 3 then
			local chest = ArtKit.chest(c)
			local a = math.rad(70 - 160)
			contact = chest
				+ fwd * 0.8
				+ right * (math.sin(a) * 6.6)
				+ fwd * (math.cos(a) * 6.6)
				+ UP
		end
		if not ArtKit.seen(c, contact) then
			return
		end
		m1Burst(c, contact, fwd, big)
	end)
end

-- ------------------------------------------------------------------ hits, effects, the module

local SCALE: { [string]: number } =
	{ light = 1, skill = 1.2, heavy = 1.45, finisher = 1.65, ultimate = 2.2 }

-- The river grips the body: thin serpents of water coil up round it, squeeze and burst.
local function coil(victim: Model, k: number, own: boolean, n: number)
	local r = FX.rootOf(victim)
	if not r then
		return
	end
	for i = 1, n do
		local phase = i * math.pi * 2 / n
		serpent(own, {
			head = function(e)
				local rp = (FX.rootOf(victim) or r).Position
				local kk = math.clamp(e / 0.36, 0, 1)
				local a = phase + kk * math.pi * 3.2
				local rad = (2.4 - 0.9 * kk) * math.min(k, 1.4)
				return rp + Vector3.new(math.cos(a) * rad, -2.4 + 5.2 * kk, math.sin(a) * rad)
			end,
			life = 0.5,
			len = 5 + 2.5 * k,
			width = function()
				return 0.75 * math.min(k, 1.6)
			end,
			size = function(e)
				return 2 * math.min(k, 1.5) * smooth(e / 0.06 + 0.2)
			end,
			eyes = k >= 1.4,
			wave = 0.15,
			waves = 1,
			plain = true,
			burst = 1.4 * math.min(k, 1.5),
			ignore = victim,
			full = own,
		})
	end
end

-- A hit River Serpent landed on `victim`: the strike bursts on the body in a crown with the river's ripple across it,
-- serpents of water coil round it and squeeze (heavier hits more), drips run off it; the ultimate's lift it on a spout.
local function hit(victim: Model, _spec: Spec?, at: Vector3, mine: boolean, tier: string)
	local me = Players.LocalPlayer.Character
	local own = mine or victim == me
	if FX.detail(at, own) <= 0 then
		return
	end
	local k = SCALE[tier] or 1.2
	local c = loose(victim, at, own)
	local prev = FX.others
	FX.others = not own
	local ok, err = tryCall(function()
		local face = toCam(at, UP)
		fling(at + face * 0.6, face, if k >= 1.4 then 5 else 3, 3.2 * k, 0.45 * k, 0.5, victim, own)
		flare(at + face * 0.6, 2.2 * k, 0.24, k >= 1.4)
		ripple({ at = at + face * 0.8, up = face, r0 = 0.5, r1 = 3 * k, life = 0.3, t0 = 0.45 })
		drops(at, unit(face + UP, UP), 20, ArtKit.n(c, math.floor(8 * k), at, 3), 0.5, 0.9, victim)
		coil(victim, k, own, if k >= 1.4 then 2 else 1)
		-- soaked: drips run off the body for a moment
		every(c, 0.9, 0.12, function()
			local r = FX.rootOf(victim)
			if r then
				drops(r.Position + jitter(0.8), -UP, 3, 1, 0.4, 0.3, victim, true)
			end
		end)
		if k >= 1.4 then
			local g = FX.ground(at - UP * 2, victim)
			if g.hit then
				wet(g, 2.5 * k, 4)
				ripple({ at = g.pos + UP * 0.1, r0 = 1, r1 = 3.5 * k, life = 0.7, t0 = 0.5 })
			end
		end
		if tier == "ultimate" then
			local g = FX.ground(at - UP * 2, victim)
			if g.hit then
				spout(g, 10, 3, 0.8, victim, own)
			end
			ArtKit.ring(c, { at = at - UP, r0 = 1, r1 = 9, life = 0.4, color = JADE })
		end
	end)
	FX.others = prev
	if not ok then
		report("hit", err)
	end
end

local function effect(id: string, at: Vector3, target: Instance?): boolean
	if id ~= "transform" and id ~= "form_end" then
		return false
	end
	local pf = pactForms()
	if pf and type(pf.formEffect) == "function" then
		local ran, res = pcall(pf.formEffect, id, at, target)
		if ran then
			return res == true
		end
		report("PactForms.formEffect", res)
	end
	-- a stand-in until PactForms draws the change
	local mine = FX.isMine(target)
	local prev = FX.others
	FX.others = not mine
	flare(at, if id == "transform" then 8 else 5, 0.5)
	crown(at - UP * 2, UP, if id == "transform" then 6 else 4)
	FX.others = prev
	return true
end

function RiverSerpent.cast(c: Ctx)
	local id = c.spec.id
	local ok, err = tryCall(function()
		if id == "serpent_dash" then
			serpentDash(c)
		elseif id == "coil_volley" then
			coilVolley(c)
		elseif id == "whirlpool" then
			whirlpool(c)
		elseif id == "serpent_form" then
			serpentForm(c)
		elseif id == "air_swim" then
			airSwim(c)
		end
	end)
	if not ok then
		report(id, err)
	end
end

function RiverSerpent.m1(c: Ctx)
	local ok, err = tryCall(function()
		m1(c)
	end)
	if not ok then
		report("m1", err)
	end
end

RiverSerpent.flies = { coil_volley = true }

function RiverSerpent.flight(
	move: string,
	d: number,
	p: BasePart,
	_pal: T.Palette,
	mine: boolean,
	others: boolean
): ((Vector3, boolean?, number?) -> (), () -> ())
	if move ~= "coil_volley" then
		return function(_at: Vector3, _onFighter: boolean?, _hold: number?) end, function() end
	end
	return volleyFlight(d, p, mine, others)
end

RiverSerpent.effect = effect
RiverSerpent.hit = hit

return RiverSerpent
