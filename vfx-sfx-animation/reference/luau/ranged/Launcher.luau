--!strict
-- Launcher: the class's shots and moves (the styles and ranged overhaul, 2026-11-12; docs/ranged/launcher.md, brief
-- docs/STYLES_RANGED_OVERHAUL.md). The owner asked for every ranged weapon to have its own animation and effect for its
-- regular shots, "and the rarer the weapon the more dramatic looking vfx". The Firework Launcher is the most festive
-- weapon in the game, and everything it draws is a real firework:
--   * the launch: the fuse fizzing at the back of the tube, a thump of pushed air and a flash at the muzzle, sparks
--     out of the front, a back-blast of sparks and smoke out of the rear behind the shoulder, paper wadding;
--   * the rocket: a paper tube with a cone nose and a stick, corkscrewing a little round the server's straight line
--     on a bright spark trail with smoke (the Rocket's is bigger, with a longer tail);
--   * the burst, wherever a rocket stops: a spherical shell in real 3D: a white-hot heart for a frame, spokes of
--     light out to the shell's radius, coloured stars thrown out that stop, hang and fall as they fade, an inner
--     shell in a second colour, late pops, glitter drifting down, smoke lit in the burst's colour, the ground lit
--     and scorched. Small for the regular shot, medium for each of the Cluster Barrage's four (each its own
--     colour), the full shell at the Rocket's real blast radius;
--   * a hit: sparks bursting off the body.
-- One move, four sizes (RangedKit.by): the same shapes at every rarity, bigger and with more layers. Colours come
-- from the weapon's look; the garnish says what the burst is made of (KIND: "firework" is the many-coloured show,
-- anything else plain sparks in the look's own colour). Times follow the server (spec.hitAt, the volley's spacing);
-- everything runs on effect time. Nothing here is shared with another class, a blade or an Art.

local Players = game:GetService("Players")

local Client = script.Parent.Parent
local ArtKit = require(Client.ArtKit)
local FX = require(Client.FX)
local RangedKit = require(Client.RangedKit)
local T = require(Client.FXTemplates)
local VolumeFX = require(Client.VolumeFX)

type Ctx = RangedKit.Ctx
type Flight = RangedKit.Flight
type Look = RangedKit.Look

local WHITE = Color3.new(1, 1, 1)
local WOOD = Color3.fromHex("#B98F5A") -- a rocket's stick
local SMOKE = Color3.fromRGB(228, 222, 224) -- (pale: darker read as a brown or black blob beside the shooter, rounds 1 and 2)
local UP = Vector3.yAxis
local TAU = math.pi * 2
local GLASS = Enum.Material.Glass
local PAPER = Enum.Material.SmoothPlastic
local by = RangedKit.by

-- ------------------------------------------------------------------ safety and small things

local warned = false
local function report(where: string, err: any)
	if not warned then
		warned = true
		warn(`[Ranged] Launcher {where}: {err}`)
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

-- A part this module moves by hand every frame (a rocket's body, the thing its smoke pours from).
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
		class = "launcher",
		tier = RangedKit.tier(item),
		look = look,
		held = nil,
	}
end

-- ------------------------------------------------------------------ colours

-- One firework colour, three ways: pale (its first hot frames), star (the colour itself, for glowing puffs) and
-- deep (the same hue at half brightness, for Neon meshes: full-bright Neon reads as a pale cream disc).
type Hue = { pale: Color3, star: Color3, deep: Color3 }

local function hueOf(col: Color3): Hue
	local h, s, v = col:ToHSV()
	if s < 0.12 then
		-- white: a silver star (grey Neon glows white)
		return {
			pale = WHITE,
			star = Color3.fromRGB(255, 250, 236),
			deep = Color3.fromRGB(150, 146, 138),
		}
	end
	return {
		pale = col:Lerp(WHITE, 0.6),
		star = Color3.fromHSV(h, math.min(1, s * 1.1 + 0.05), v),
		deep = Color3.fromHSV(h, math.min(1, s * 1.15 + 0.08), v * 0.55),
	}
end

-- What a burst is made of, by the look's garnish: "show" is the firework (several colours, an inner shell in a
-- second colour, glitter, paper); anything else is plain sparks in the look's own colour.
type Kind = "show" | "plain"
local KIND: { [string]: Kind } = {
	firework = "show",
}

local function kindOf(look: Look): Kind
	return KIND[look.garnish :: string] or "plain"
end

local hueCache: { [Look]: { kind: Kind, list: { Hue } } } = setmetatable({}, { __mode = "k" }) :: any

-- The colours a weapon's rockets take in turn: the palette's body, its edge, its core and the two mixed (pink,
-- blue, white and violet on the Firework Launcher).
local function huesOf(look: Look): { Hue }
	local kind: Kind = kindOf(look)
	local cached = hueCache[look]
	if cached and cached.kind == kind then
		return cached.list
	end
	local pal = look.pal
	local list = if kind == "show"
		then {
			hueOf(pal.mid),
			hueOf(pal.edge),
			hueOf(pal.core),
			hueOf(pal.mid:Lerp(pal.edge, 0.5)),
		}
		else { hueOf(pal.mid) }
	local entry: { kind: Kind, list: { Hue } } = { kind = kind, list = list }
	hueCache[look] = entry
	return list
end

local function hueAt(look: Look, i: number): Hue
	local list = huesOf(look)
	return list[(i - 1) % #list + 1]
end

-- Which colour a fighter's next rocket is: a regular shot steps through the colours, a barrage's four rockets take
-- four in a row. cast() counts (it runs on every client that sees the cast), flight() reads.
type Turn = { base: number, fired: number }
local turns: { [Instance]: Turn } = setmetatable({}, { __mode = "k" }) :: any

local function turnOf(model: Instance): Turn
	local t = turns[model]
	if not t then
		t = { base = 0, fired = 0 }
		turns[model] = t
	end
	return t
end

-- ------------------------------------------------------------------ pieces

type StarOpts = {
	drag: number,
	fall: number, -- studs/s^2 down
	flicker: number?,
	minor: boolean?,
	keep: number?, -- the share of its size it still has at the end (default 0.3: a spark burning out)
	heart: boolean?, -- a brighter, smaller heart inside it (the Rocket's stars)
}

-- One glowing spark that lives in the world: thrown, dragged to a stop, falling, cooling from its pale colour to
-- its deep one as it shrinks. Half see-through from its first frame (round 1: opaque, white-hot stars were a pit of
-- white balls from close by). False when the budget had no room for it.
local function star(
	at: Vector3,
	vel: Vector3,
	size: number,
	life: number,
	hue: Hue,
	o: StarOpts
): boolean
	local drawn = VolumeFX.puff({
		at = at,
		vel = vel,
		size = size,
		toSize = size * (o.keep or 0.3),
		life = life,
		colors = { hue.pale, hue.star, hue.star, hue.deep },
		alpha = { 0.1, 0.12, 0.18, 0.3, 0.55, 1 },
		rise = -o.fall,
		drag = o.drag,
		flicker = o.flicker or 0.3,
		minor = o.minor,
	})
	if drawn and o.heart then
		VolumeFX.puff({
			at = at,
			vel = vel,
			size = size * 0.4,
			toSize = size * 0.2,
			life = life * 0.6,
			colors = { hue.pale, hue.star },
			alpha = { 0.05, 0.2, 0.6, 1 },
			rise = -o.fall,
			drag = o.drag,
			minor = true,
		})
	end
	return drawn
end

-- A spray of small sparks (the garnish) from `at` along `dir`; spread 0 = a tight jet, 1 = nearly every way.
local function sparks(
	c: Ctx,
	at: Vector3,
	dir: Vector3,
	count: number,
	speed: number,
	hue: Hue,
	spread: number
)
	local n = ArtKit.n(c, count, at, 0)
	for _ = 1, n do
		local d = unit(dir + VolumeFX.dir() * spread, dir)
		star(at + d * 0.3, d * speed * rnd(0.45, 1.1), rnd(0.3, 0.55), rnd(0.3, 0.6), hue, {
			drag = 3.5,
			fall = 18,
			flicker = 0.5,
			minor = true,
		})
	end
end

-- One 3D needle of light from p to q, w thick, thinning as it fades.
local function seg(
	p: Vector3,
	q: Vector3,
	w: number,
	color: Color3,
	toColor: Color3?,
	t: number,
	life: number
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
		t = t,
		toT = 1,
		fadeAt = 0.3,
		life = life,
	})
end

-- Scraps of the rocket's coloured paper (the firework's own garnish): they flutter down, tumbling.
local function scraps(c: Ctx, at: Vector3, vel: Vector3, count: number)
	if kindOf(c.look) ~= "show" then
		return
	end
	local n = ArtKit.n(c, count, at, 0)
	for i = 1, n do
		local hue = hueAt(c.look, i)
		FX.mesh("block", {
			cf = CFrame.new(at + VolumeFX.dir() * 0.3)
				* CFrame.Angles(rnd(0, TAU), rnd(0, TAU), rnd(0, TAU)),
			size = Vector3.new(rnd(0.3, 0.5), 0.05, rnd(0.4, 0.7)),
			color = hue.star,
			toColor = hue.deep,
			material = PAPER,
			t = 0,
			toT = 1,
			fadeAt = 0.7,
			life = rnd(1, 1.6),
			vel = vel * rnd(0.5, 1.1) + VolumeFX.dir(0.4) * vel.Magnitude * 0.6,
			grav = 13,
			tumble = Vector3.new(rnd(-9, 9), rnd(-9, 9), rnd(-9, 9)),
		})
	end
end

-- Smoke lit in a burst's colour (smoke stays the soft sheet: solid grey balls read as balloons).
local function smoke(c: Ctx, at: Vector3, count: number, scale: number, hue: Hue)
	ArtKit.sheet(c, at, T.fireSmoke, count, SMOKE:Lerp(hue.star, 0.1), scale)
end

-- ------------------------------------------------------------------ the tube

type Tube = {
	front: Vector3, -- the muzzle
	rear: Vector3, -- the back of the tube, behind the shoulder
	dir: Vector3, -- rear to front
	part: BasePart?,
}

-- Where the held launcher's tube is right now. The weapon is one mesh welded to the left hand with no turn
-- (WeaponKit.attach): its longest side is the tube, and the handle under it makes the mesh taller than it is wide,
-- so the tube's own line lies that much off the mesh's middle (art/weapons/build_weapons.py: the tube on the hand's
-- -Y). Read it on the frame it is drawn, never at the cast's start. With nothing held: a line through the left hand.
local function tubeOf(c: Ctx): Tube
	local root = ArtKit.root(c)
	local aim = if root then flat(root.CFrame.LookVector, c.dir) else c.dir
	local held = c.held
	local part = if held and held.Parent then held:FindFirstChildWhichIsA("BasePart") else nil
	if part then
		local s, cf = part.Size, part.CFrame
		local axis, len = cf.ZVector, s.Z
		local mid = cf.Position
		if s.Z >= s.X and s.Z >= s.Y then
			mid -= cf.YVector * math.max(0, s.Y - s.X) / 2
		elseif s.X >= s.Y then
			axis, len = cf.XVector, s.X
		else
			axis, len = cf.YVector, s.Y
		end
		if axis:Dot(aim) < 0 then
			axis = -axis
		end
		return { front = mid + axis * len / 2, rear = mid - axis * len / 2, dir = axis, part = part }
	end
	local hand = FX.partOf(c.model, "LeftHand")
	local at = if hand then hand.Position + UP * 0.5 else ArtKit.chest(c) + UP
	return { front = at + aim * 1.5, rear = at - aim * 1.5, dir = aim, part = nil }
end

-- The fuse: sparks spitting out of the back of the tube for `seconds`, and a hot bead where it burns.
local function fizz(c: Ctx, seconds: number, hue: Hue, strength: number)
	if seconds <= 0.04 then
		return
	end
	local first = tubeOf(c)
	if not ArtKit.seen(c, first.rear) then
		return
	end
	local part = first.part
	if part then
		local size = 0.5 * strength
		FX.mesh("ball", {
			follow = part,
			cf = CFrame.new(part.CFrame:PointToObjectSpace(first.rear)),
			size = Vector3.one * size * 0.5,
			toSize = Vector3.one * size,
			color = WHITE,
			toColor = hue.pale,
			t = 0.1,
			toT = 0.1,
			life = seconds,
		})
	end
	ArtKit.every(c, seconds - 0.02, 0.03, function(_e: number)
		local tube = tubeOf(c)
		local back = -tube.dir
		for _ = 1, if strength > 1.2 then 2 else 1 do
			local d = unit(back * 0.7 + VolumeFX.dir(0.4), back)
			star(
				tube.rear + back * 0.15,
				d * rnd(4, 9) * strength,
				rnd(0.26, 0.44),
				rnd(0.18, 0.34),
				hue,
				{
					drag = 3,
					fall = 14,
					flicker = 0.6,
					minor = true,
				}
			)
		end
	end)
end

-- The launch: a flash and a thump of pushed air at the muzzle, sparks out of the front, a lance of flame out to
-- where the server starts the flight, and the back-blast out of the rear: a tongue of flame, sparks and a puff of
-- smoke behind the shoulder, thrown out to the side so it does not sit between the camera and the shot. power 1 =
-- a regular shot. puff = false leaves the back-blast's smoke out (the middle shots of a volley: four puffs piled
-- into one dark cloud beside the shooter in round 1).
local function launch(c: Ctx, power: number, hue: Hue, hue2: Hue, puff: boolean?)
	local tube = tubeOf(c)
	local at = tube.front
	if not ArtKit.seen(c, at) then
		return
	end
	local root = ArtKit.root(c)
	local aim = if root then flat(root.CFrame.LookVector, c.dir) else c.dir
	local tier = c.tier
	local show = kindOf(c.look) == "show"
	local right = unit(aim:Cross(UP), Vector3.xAxis)
	local back = unit(-(tube.dir * 0.6 + aim * 0.4), -aim)

	-- the muzzle: white-hot for a frame or two, then the rocket's colour as a half see-through glow
	local flash = by(tier, 1.3, 1.5, 1.8, 2.3) * power
	FX.mesh("ball", {
		cf = CFrame.new(at + aim * 0.3),
		size = Vector3.one * flash * 0.35,
		toSize = Vector3.one * flash,
		color = WHITE,
		toColor = hue.pale,
		t = 0,
		toT = 1,
		fadeAt = 0.3,
		life = 0.09,
		ease = "expo",
	})
	FX.mesh("ball", {
		cf = CFrame.new(at + aim * 0.5),
		size = Vector3.one * flash * 0.6,
		toSize = Vector3.one * flash * 1.7,
		color = hue.deep,
		t = 0.5,
		toT = 1,
		life = 0.2,
		ease = "out",
	})
	ArtKit.light(at, hue.star, 10 * power, 2, 0.18)
	-- the thump: a ring of pushed air across the aim, a thin ring of the colour inside it
	local r1 = by(tier, 1.8, 2.2, 2.7, 3.3) * power
	ArtKit.ring(c, {
		at = at + aim * 0.7,
		up = aim,
		r0 = 0.4,
		r1 = r1,
		life = 0.26,
		color = hue.pale,
		material = GLASS,
		t0 = 0.25,
		height = 0.5 * power,
	})
	ArtKit.ring(c, {
		at = at + aim,
		up = aim,
		r0 = 0.3,
		r1 = r1 * 0.7,
		life = 0.18,
		color = hue.deep,
		t0 = 0.1,
		height = 0.16 * power,
	})
	seg(at, RangedKit.origin(c) + aim * 3 * power, 0.35 * power, hue.pale, hue.deep, 0.15, 0.12)
	sparks(c, at, aim, by(tier, 4, 6, 8, 11) * power, 18, hue, 0.45)
	if show then
		sparks(c, at, aim, by(tier, 0, 2, 4, 6) * power, 14, hue2, 0.6)
	end
	scraps(c, at + aim * 0.4, aim * 7 + UP * 5, by(tier, 0, 1, 2, 3) * power)

	-- the back-blast, out of the rear of the tube
	local rear = tube.rear
	local out = unit(back + UP * 0.2 - right * 0.25, back)
	FX.mesh("ball", {
		cf = CFrame.lookAt(rear + out * 0.5 * power, rear + out * 3),
		size = Vector3.new(0.5, 0.5, 0.8) * power,
		toSize = Vector3.new(0.9, 0.9, 3.2) * power,
		color = hue.pale,
		toColor = hue.deep,
		t = 0.2,
		toT = 1,
		fadeAt = 0.2,
		life = 0.14,
		ease = "out",
	})
	sparks(c, rear, out, by(tier, 4, 5, 7, 9) * power, 13, hue, 0.5)
	if puff ~= false then
		smoke(c, rear + out * 1.3 * power, 1, 0.22 * power, hue)
	end
end

-- Smoke curling out of the muzzle after a launch (the aftermath at the shooter).
local function curl(c: Ctx, seconds: number, scale: number, hue: Hue)
	if seconds <= 0 then
		return
	end
	ArtKit.every(c, seconds, 0.16, function(_e: number)
		local tube = tubeOf(c)
		if ArtKit.seen(c, tube.front) then
			smoke(c, tube.front + tube.dir * 0.3, 1, scale, hue)
		end
	end)
end

-- ------------------------------------------------------------------ the burst

type ShellOpts = {
	r: number, -- the shell's radius: where the stars stop
	k: number, -- how much of the full show: 0.5 a regular shot's, 0.65 one of the barrage's, 1 the Rocket's
	stay: number, -- seconds the element stays (falling glitter, smoke, embers, scorch)
	dir: Vector3, -- the way the rocket was flying
	full: boolean, -- the Rocket's: the blast ring on the ground, the fat shock ring, the screen beat
}

-- A firework shell bursting at `at`, in real 3D: every direction of a sphere gets a spoke of light and a star.
-- hue is the shell's colour, hue2 its inner shell and its pops.
local function shell(c: Ctx, at: Vector3, hue: Hue, hue2: Hue, o: ShellOpts)
	if not ArtKit.seen(c, at) then
		return
	end
	local tier = c.tier
	local R, k = o.r, o.k
	local show = kindOf(c.look) == "show"
	local others = not c.mine
	local g = FX.ground(at, nil, R + 8)
	local floor = if g.hit then g.pos.Y else -math.huge

	-- the heart: white-hot for a frame or two, inside a half see-through glow of the colour
	FX.mesh("ball", {
		cf = CFrame.new(at),
		size = Vector3.one * R * 0.25,
		toSize = Vector3.one * R * (if o.full then 0.85 else 0.7),
		color = WHITE,
		toColor = hue.pale,
		t = 0,
		toT = 1,
		fadeAt = 0.35,
		life = 0.1,
		ease = "expo",
	})
	FX.mesh("ball", {
		cf = CFrame.new(at),
		size = Vector3.one * R * 0.4,
		toSize = Vector3.one * R * 1.2,
		color = hue.deep,
		t = 0.72,
		toT = 1,
		life = 0.2,
		ease = "out",
	})
	ArtKit.light(at, hue.star, math.min(40, R * 3), 3, 0.35 + 0.2 * k)

	-- the shell: spokes of light out to its radius, and a star down each that stops there, hangs and falls
	local n = ArtKit.n(c, by(tier, 14, 20, 28, 38) * k, at, 6)
	local w = math.clamp(R * 0.085, 0.35, 0.7)
	local drag = 5
	local turn = rnd(0, TAU)
	local starLife = math.max(0.8, o.stay)
	local starSize = math.clamp(R * 0.15, 0.7, 1.25)
	for i = 0, n - 1 do
		local y = 1 - 2 * (i + 0.5) / n
		local rr = math.sqrt(math.max(0, 1 - y * y))
		local phi = i * 2.39996 + turn
		local d =
			unit(Vector3.new(math.cos(phi) * rr, y, math.sin(phi) * rr) + VolumeFX.dir() * 0.12, UP)
		if at.Y + d.Y * R < floor + 0.4 then
			-- the ground is in the way: this one skims out along it instead
			d = unit(Vector3.new(d.X, math.abs(d.Y) * 0.3 + 0.06, d.Z), UP)
		end
		local reach = R * rnd(0.9, 1.05)
		FX.mesh("cylinder", {
			cf = ArtKit.alongX(at + d * reach * 0.16, d),
			toCF = ArtKit.alongX(at + d * reach * 0.78, d),
			size = Vector3.new(reach * 0.3, w, w),
			toSize = Vector3.new(reach * 0.44, w * 0.25, w * 0.25),
			color = hue.star,
			toColor = hue.deep,
			t = 0,
			toT = 1,
			fadeAt = 0.45,
			life = rnd(0.34, 0.44),
			ease = "expo",
		})
		star(
			at + d * 0.4,
			d * reach * drag,
			starSize * rnd(0.8, 1.1),
			starLife * rnd(0.7, 1),
			hue,
			{
				drag = drag,
				fall = 16,
				flicker = 0.35,
				keep = 0.65,
				heart = o.full,
			}
		)
	end
	-- the inner shell, in the second colour (Uncommon and up)
	if tier >= 2 then
		local inner = ArtKit.n(c, n * 0.6, at, 3)
		for _ = 1, inner do
			local d = VolumeFX.dir(0.15)
			star(
				at + d * 0.3,
				d * R * rnd(0.4, 0.6) * drag,
				starSize * 0.85,
				starLife * rnd(0.5, 0.8),
				if show then hue2 else hue,
				{ drag = drag, fall = 12, flicker = 0.5, keep = 0.6, minor = not o.full }
			)
		end
	end
	-- the shock: a ring of pushed air standing across the rocket's line (seen whole from behind the shooter)
	ArtKit.ring(c, {
		at = at,
		up = o.dir,
		r0 = R * 0.2,
		r1 = R * 1.1,
		life = 0.3,
		color = hue.pale,
		material = GLASS,
		t0 = 0.3,
		height = math.max(0.3, R * 0.05),
	})
	if o.full then
		ArtKit.ring(c, {
			at = at,
			up = o.dir,
			r0 = R * 0.15,
			r1 = R,
			life = 0.24,
			color = hue.deep,
			t0 = 0.5,
			height = 0.4,
			fat = tier >= 4,
		})
		ArtKit.punch(c, at, by(tier, "light", "skill", "heavy", "heavy"))
	elseif k > 0.55 then
		ArtKit.punch(c, at, "light")
	end

	-- smoke rolling out of the heart a moment later, lit in the colour
	later(0.14, function()
		smoke(c, at, if o.full then by(tier, 1, 1, 2, 3) else 1, R / 9, hue)
	end)
	-- late pops: small white cracks round the shell with a pinch of sparks each (Rare and up)
	local pops = ArtKit.n(c, by(tier, 0, 0, 5, 8) * k, at, 0)
	for _ = 1, pops do
		later(rnd(0.28, 0.5 + 0.5 * k), function()
			local p = at + VolumeFX.dir(0.2) * R * rnd(0.45, 1.05)
			if p.Y < floor + 0.5 then
				p = Vector3.new(p.X, floor + 0.5, p.Z)
			end
			FX.mesh("ball", {
				cf = CFrame.new(p),
				size = Vector3.one * 0.4,
				toSize = Vector3.one * rnd(1.3, 1.9) * (if o.full then 1.5 else 1),
				color = hue2.pale,
				toColor = hue2.star,
				t = 0.1,
				toT = 1,
				fadeAt = 0.3,
				life = 0.12,
				ease = "expo",
			})
			sparks(c, p, UP, 5, 9, hue2, 1)
		end)
	end
	-- glitter: flecks shed inside the shell that twinkle on their way down, a little wider as it thins out
	if tier >= 2 and o.stay > 0.6 then
		local nextAt = 0.2
		local step = 0.03 / math.max(0.4, k)
		run(others, o.stay, function(e)
			if e < nextAt then
				return
			end
			nextAt = e + step / math.max(FX.quality(), 0.35)
			if FX.detail(at, c.mine) <= 0 then
				return
			end
			local wide = 0.55 + 0.6 * e / o.stay
			local p = at + VolumeFX.dir() * R * rnd(0.2, wide)
			if p.Y > floor + 0.6 then
				star(
					p,
					VolumeFX.dir() * 1.5,
					rnd(0.45, 0.7),
					rnd(1, 1.5),
					if show and math.random() < 0.4 then hue2 else hue,
					{
						drag = 1.5,
						fall = 7,
						flicker = 0.9,
						keep = 0.5,
						minor = true,
					}
				)
			end
		end)
	end

	-- the ground under it: dust blown out, scorched, embers left glowing on it (Rare and up); the Rocket marks its
	-- real blast radius with a ring racing out along the ground
	if g.hit and at.Y - g.pos.Y < R then
		local near = 1 - (at.Y - g.pos.Y) / R
		ArtKit.sheet(c, g.pos + UP * 0.5, T.dustSoft, if o.full then 3 else 1, dustOf(g), R / 6)
		FX.mesh("decal", {
			tex = "scorch",
			cf = FX.onGround(g, rnd(0, TAU)),
			size = Vector3.new(R * 0.9 * near + 1.5, 0.05, R * 0.9 * near + 1.5),
			color = Color3.fromRGB(40, 32, 30),
			t = 0.45,
			toT = 1,
			fadeAt = 0.7,
			life = o.stay + 1.2,
		})
		if o.full then
			ArtKit.ring(c, {
				at = g.pos + UP * 0.25,
				r0 = R * 0.2,
				r1 = R,
				life = 0.36,
				color = hue.deep,
				toColor = hue2.deep,
				t0 = 0.35,
				height = 0.25,
			})
		end
		local embers = ArtKit.n(c, by(tier, 0, 0, 7, 11) * k, g.pos, 0)
		for i = 1, embers do
			local p = ArtKit.inDisc(g.pos, R * 0.9)
			local eg = FX.ground(p + UP * 2, nil, 8)
			if eg.hit and eg.material ~= GLASS then
				FX.mesh("ball", {
					cf = CFrame.new(eg.pos + UP * 0.12),
					size = Vector3.one * rnd(0.28, 0.42),
					toSize = Vector3.one * 0.12,
					color = if i % 2 == 0 then hue.deep else hue2.deep,
					t = 0,
					toT = 1,
					fadeAt = 0.5,
					life = o.stay * rnd(0.7, 1.1),
					delay = rnd(0.5, 0.9),
				})
			end
		end
	end
end

-- ------------------------------------------------------------------ the rocket

-- How long a rocket is, nose to the end of its tube (the stick runs on behind).
local function rocketLen(tier: number, big: boolean): number
	return by(tier, 1.8, 2.1, 2.5, 3) * (if big then 1.5 else 1)
end

-- A firework rocket lying along -Z of `base`: a paper tube in the rocket's colour with two pale bands, a cone nose
-- in its second colour, a wooden stick down one side, and the hot bead of its burning tail. Returns its pieces and
-- where the tail is on Z.
local function rocket(
	base: BasePart,
	L: number,
	look: Look,
	hue: Hue,
	hue2: Hue
): ({ FX.Handle }, number)
	local handles: { FX.Handle } = {}
	local D = math.max(0.5, L * 0.24)
	local noseLen = L * 0.34
	local tubeLen = L - noseLen
	local z0 = -L / 2
	local zTail = z0 + L
	local turn = CFrame.Angles(0, math.pi / 2, 0)
	local function put(
		name: string,
		off: CFrame,
		size: Vector3,
		color: Color3,
		material: Enum.Material?,
		t: number?
	)
		table.insert(
			handles,
			FX.mesh(name, {
				follow = base,
				cf = off,
				size = size,
				color = color,
				material = material,
				t = t or 0,
				toT = t or 0,
				life = 30,
			})
		)
	end
	put(
		has("ak_spike", "fx_shard"),
		CFrame.new(0, 0, z0 + noseLen / 2) * CFrame.Angles(-math.pi / 2, 0, 0),
		Vector3.new(D * 1.25, noseLen, D * 1.25),
		hue2.star,
		PAPER
	)
	put(
		"cylinder",
		CFrame.new(0, 0, z0 + noseLen + tubeLen / 2) * turn,
		Vector3.new(tubeLen, D, D),
		hue.star,
		PAPER
	)
	for _, at in { 0.22, 0.72 } do
		put(
			"cylinder",
			CFrame.new(0, 0, z0 + noseLen + tubeLen * at) * turn,
			Vector3.new(tubeLen * 0.13, D * 1.08, D * 1.08),
			look.pal.core,
			PAPER
		)
	end
	local stick = L * 1.5
	put(
		"cylinder",
		CFrame.new(0, -D * 0.56, z0 + noseLen + tubeLen * 0.3 + stick / 2) * turn,
		Vector3.new(stick, math.max(0.13, D * 0.18), math.max(0.13, D * 0.18)),
		WOOD,
		Enum.Material.Wood
	)
	put(
		"ball",
		CFrame.new(0, 0, zTail + D * 0.3),
		Vector3.new(D * 0.9, D * 0.9, D * 1.7),
		hue.pale,
		nil,
		0.1
	)
	return handles, zTail
end

-- A shot in flight: a real firework rocket corkscrewing a little round the server's straight line on a bright
-- spark trail with smoke; the Rocket's is bigger with a longer tail. Where it stops it bursts.
local function flight(f: Flight): ((Vector3, boolean?, number?) -> (), () -> ())
	local look = f.look
	local tier = f.tier
	local mine, others = f.mine, f.others
	local p = f.part
	local c = ctxOf(f.item, mine, p.Position)
	local big = f.move == "rocket"
	local volley = f.move == "cluster_barrage"
	-- this rocket's colours
	local index = 1
	local turn = if f.owner then turns[f.owner] else nil
	if turn and not big then
		index = math.max(1, turn.base + turn.fired)
		turn.fired += 1
	end
	local hue, hue2 = hueAt(look, index), hueAt(look, index + 1)
	local L = rocketLen(tier, big)
	local D = math.max(0.5, L * 0.24)
	local tail = by(tier, 4.5, 5.5, 7, 8.5) * (if big then 1.5 else 1)
	local handles: { FX.Handle } = {}
	local body: Part? = nil
	local puffer: Part? = nil
	local stream: FX.Stream? = nil
	local zTail = L / 2
	local seen = FX.detail(p.Position, mine) > 0
	-- built on the first frame the shot has moved: its carrier is made with no turn and only faces down the flight
	-- once CombatFX has stepped it (the bow's lesson: built at once, the body showed for a frame pointing wrong)
	local function build()
		local b = ownPart()
		b.CFrame = p.CFrame
		body = b
		handles, zTail = rocket(b, L, look, hue, hue2)
		-- the trail's heart: a streak of the colour round a white core, grown in behind the rocket over the first
		-- of the flight (at full length from the muzzle it would run back through the shooter)
		local side = CFrame.Angles(0, math.pi / 2, 0)
		local GROW = 0.14
		local function streak(len: number, thick: number, color: Color3, t: number)
			table.insert(
				handles,
				FX.mesh("cylinder", {
					follow = b,
					cf = CFrame.new(0, 0, zTail + 0.2) * side,
					toCF = CFrame.new(0, 0, zTail + len / 2) * side,
					size = Vector3.new(0.4, thick, thick),
					toSize = Vector3.new(len, thick, thick),
					color = color,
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
					cf = CFrame.new(0, 0, zTail + len / 2) * side,
					size = Vector3.new(len, thick, thick),
					toSize = Vector3.new(len, thick * 0.6, thick * 0.6),
					color = color,
					t = t,
					toT = t,
					life = 30,
					delay = GROW,
				})
			)
		end
		-- (thin and half see-through: at 0.7 of the rocket's width and solid it was a bar across the screen, round 1)
		streak(tail, D * 0.45, hue.star, 0.5)
		streak(tail * 0.45, D * 0.2, WHITE, 0.2)
		if big then
			local l = Instance.new("PointLight")
			l.Color, l.Range, l.Brightness, l.Shadows = hue.star, 18, 3, false
			l.Parent = b
		end
		-- smoke pours off the tail from a part of its own, so it is not taken away with the rocket
		local s = ownPart()
		s.CFrame = p.CFrame
		puffer = s
	end
	local alive = true
	local built = not seen
	local dir = p.CFrame.LookVector
	local lastPos = p.Position
	local travelled = 0
	local nextSpark = 0
	local radius = if big then 0.6 else 0.36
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
		local b = body
		if not b then
			return
		end
		-- the corkscrew: the body circles the line and its nose leads the turn (the server's line stays straight)
		local grow = math.clamp(e / 0.18, 0, 1)
		b.CFrame = p.CFrame
			* CFrame.Angles(0, 0, e * (if big then 11 else 15) + index)
			* CFrame.new(radius * grow, 0, 0)
			* CFrame.Angles(0, 0.14 * grow, 0)
		local tailAt = b.CFrame:PointToWorldSpace(Vector3.new(0, 0, zTail))
		local s = puffer
		if s then
			s.CFrame = CFrame.new(tailAt)
			if not stream and e > 0.12 then
				local st =
					FX.stream(s, T.fireSmoke, if big then 14 else 8, SMOKE:Lerp(hue.star, 0.2))
				st.emitter.Size = FX.scaledSeq(T.fireSmoke.size, if big then 0.34 else 0.22)
				stream = st
			end
		end
		if e < nextSpark or FX.detail(pos, mine) <= 0 then
			return
		end
		nextSpark = e + (if big then 0.018 else 0.03) / math.max(FX.quality(), 0.35)
		local back = -dir
		local which = math.random(1, 3)
		star(
			tailAt + VolumeFX.dir() * D * 0.3,
			back * rnd(4, 10) + VolumeFX.dir() * rnd(2, 6),
			rnd(0.32, 0.55) * (if big then 1.4 else 1) * (0.5 + 0.5 * grow),
			rnd(0.25, 0.5),
			if which == 1 then hue elseif which == 2 then hue2 else hueAt(look, 3),
			{ drag = 2, fall = 6, flicker = 0.6, minor = true }
		)
	end)
	local function stop()
		if not alive then
			return
		end
		alive = false
		if travelled > 1e-3 and p.Parent then
			dir = p.CFrame.LookVector
		else
			-- (it ended where it began, point blank: the carrier never turned; the shooter's own facing stands in)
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
		local st, s = stream, puffer
		if st then
			st.stop()
		end
		if s then
			puffer = nil
			later(T.fireSmoke.life.Max + 0.3, function()
				s:Destroy()
			end)
		end
	end
	local function impact(at: Vector3, onFighter: boolean?, _hold: number?)
		stop()
		if FX.detail(at, mine) <= 0 then
			return
		end
		local prev = FX.others
		FX.others = others
		-- the Rocket bursts at its real blast radius; the others by their own hit size and the weapon's rarity
		local r: number, k: number, stay: number
		if big then
			local spec = RangedKit.specOf(f.item, f.move)
			local raw: any = if spec then spec.raw else nil
			r = if type(raw) == "table"
					and type(raw.blast) == "number"
					and raw.blast > 0
				then raw.blast
				else 8
			k = 1
			stay = by(tier, 0.8, 1.3, 2.3, 3)
		elseif volley then
			r = math.max(f.d * 0.5, by(tier, 3.6, 4.2, 5.2, 6.4))
			k = 0.65
			stay = by(tier, 0.6, 1, 1.8, 2.4)
		else
			r = math.max(f.d * 0.5, by(tier, 3, 3.4, 4.2, 5))
			k = 0.5
			stay = by(tier, 0.5, 0.9, 1.5, 2.1)
		end
		-- (a burst on the ground sits a little over it, so its lower half is not lost in the floor)
		local centre = at
		if not onFighter then
			local g = FX.ground(at, nil, 6)
			if g.hit and at.Y - g.pos.Y < 1.5 then
				centre = Vector3.new(at.X, g.pos.Y + math.min(1.5, r * 0.25), at.Z)
			end
		end
		-- the trail closes up into the burst, and what is left of the rocket is thrown clear: its stick, its paper
		seg(at - dir * tail * 0.6, at, D * 0.5, hue.pale, hue.deep, 0.3, 0.14)
		FX.mesh("cylinder", {
			cf = ArtKit.alongX(centre, dir),
			size = Vector3.new(L * 1.4, 0.15, 0.15),
			color = WOOD,
			material = Enum.Material.Wood,
			t = 0,
			toT = 1,
			fadeAt = 0.7,
			life = 1.1,
			vel = -dir * 5 + UP * 12 + VolumeFX.dir() * 4,
			grav = 40,
			tumble = Vector3.new(rnd(-12, 12), rnd(-12, 12), rnd(-12, 12)),
		})
		scraps(c, centre, UP * 7 - dir * 3, by(tier, 1, 2, 4, 6) * (0.5 + k))
		shell(c, centre, hue, hue2, { r = r, k = k, stay = stay, dir = dir, full = big })
		FX.others = prev
	end
	return impact, stop
end

-- ------------------------------------------------------------------ the moves

-- The regular shot: a quick fizz of the fuse, then the launch on the release.
local function shot(c: Ctx, hue: Hue, hue2: Hue)
	local hitAt = c.spec.hitAt
	fizz(c, hitAt - c.late, hue, 1)
	ArtKit.cue(c, hitAt, function()
		if not ArtKit.root(c) then
			return -- (the shooter is gone: nothing to launch)
		end
		launch(c, 1, hue, hue2)
		ArtKit.punch(c, tubeOf(c).front, "light")
	end)
end

-- Z, Rocket: the fuse fizzes hard through the braced wind-up while a glow swells in the muzzle and the ground
-- shivers under the stance; the launch is the big one (a second ring, dust rolled off the ground behind, the
-- screen beat); the tube smokes after. The shell itself is the flight's landing.
local function rocketMove(c: Ctx, hue: Hue, hue2: Hue)
	local tier = c.tier
	local hitAt = c.spec.hitAt
	local span = hitAt - c.late
	-- anticipation
	fizz(c, span, hue, by(tier, 1.2, 1.4, 1.7, 2))
	if span > 0.06 then
		local tube = tubeOf(c)
		local part = tube.part
		if part and ArtKit.seen(c, tube.front) and tier >= 2 then
			local glow = by(tier, 0, 0.9, 1.2, 1.6)
			FX.mesh("ball", {
				follow = part,
				cf = CFrame.new(part.CFrame:PointToObjectSpace(tube.front)),
				size = Vector3.one * 0.3,
				toSize = Vector3.one * glow,
				color = hue.deep,
				toColor = hue.pale,
				t = 0.6,
				toT = 0.25,
				life = span,
				ease = "in",
			})
		end
		if tier >= 4 then
			ArtKit.charge(c, { color = c.look.neon, seconds = hitAt, strength = 0.5 })
		end
		local root = ArtKit.root(c)
		if root and tier >= 2 then
			local g = ArtKit.ground(c, root.Position)
			if g.hit and root.Position.Y - g.pos.Y < 6 then
				ArtKit.sheet(c, g.pos + UP * 0.4, T.dustSoft, 1, dustOf(g), 0.45)
			end
		end
	end
	-- release
	ArtKit.cue(c, hitAt, function()
		local root = ArtKit.root(c)
		if not root then
			return
		end
		local aim = flat(root.CFrame.LookVector, c.dir)
		launch(c, 1.8, hue, hue2)
		local tube = tubeOf(c)
		-- a second, slower ring: the smoke ring a big tube coughs out
		ArtKit.ring(c, {
			at = tube.front + aim * 1.6,
			up = aim,
			r0 = 0.6,
			r1 = by(tier, 2, 2.4, 3, 3.8),
			life = 0.6,
			color = SMOKE:Lerp(hue.star, 0.3),
			material = PAPER,
			t0 = 0.45,
			height = 0.6,
			ease = "out",
		})
		-- the back-blast reaches the ground behind the stance: dust rolled out along it, away to both sides
		local g = ArtKit.ground(c, root.Position - aim * 3)
		if g.hit and root.Position.Y - g.pos.Y < 6 then
			local right = unit(aim:Cross(UP), Vector3.xAxis)
			for s = -1, 1, 2 do
				ArtKit.sheet(
					c,
					g.pos + right * s * 2.2 + UP * 0.5,
					T.dustSoft,
					1,
					dustOf(g),
					by(tier, 0.5, 0.6, 0.75, 0.9)
				)
			end
		end
		ArtKit.punch(c, tube.front, by(tier, "light", "skill", "heavy", "heavy"))
	end)
	-- aftermath at the shooter
	ArtKit.cue(c, hitAt + 0.15, function()
		curl(c, by(tier, 0.3, 0.5, 0.8, 1.1), 0.24, hue)
	end)
end

-- X, Cluster Barrage: the fuse through the aim, then a launch for every rocket of the volley, each in its own
-- colour (the rockets and their bursts are the flights'); the tube smokes after the last.
local function barrage(c: Ctx, base: number)
	local tier = c.tier
	local look = c.look
	local hitAt = c.spec.hitAt
	local pr = c.spec.projectile
	local shots = if pr then math.max(1, pr.shots) else 4
	local spacing = if pr then pr.spacing else 0.12
	fizz(c, hitAt - c.late, hueAt(look, base), by(tier, 1.1, 1.2, 1.4, 1.6))
	for i = 1, shots do
		local t = hitAt + (i - 1) * spacing
		ArtKit.cue(c, t, function()
			if not ArtKit.root(c) then
				return
			end
			launch(c, 1.15, hueAt(look, base + i - 1), hueAt(look, base + i), i == 1 or i == shots)
			if i == 1 or i == shots then
				ArtKit.punch(
					c,
					tubeOf(c).front,
					if i == shots then by(tier, "light", "light", "skill", "skill") else "light"
				)
			end
		end)
	end
	ArtKit.cue(c, hitAt + (shots - 1) * spacing + 0.12, function()
		curl(c, by(tier, 0.3, 0.5, 0.8, 1.1), 0.24, hueAt(look, base + shots - 1))
	end)
end

-- ------------------------------------------------------------------ hits on the victim

-- Who cast which launcher move a moment ago (a victim's or an onlooker's client only knows a hit landed).
local lastCast: { [Model]: { id: string, at: number } } = setmetatable({}, { __mode = "k" }) :: any

local function recentCast(victim: Model, at: Vector3): (string, BasePart?)
	local best, bestRoot = "", nil :: BasePart?
	local bestD = 120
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

local hitTurn = 0

-- A rocket lands on `victim`: sparks bursting off the body, away from the shooter and up, short needles of light
-- out of it, a ring across the rocket's line, a scrap of its paper. The burst round them is the flight's landing;
-- the Rocket's hit is the same thing bigger (everyone its blast catches gets one).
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
	local tier = c.tier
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
	hitTurn += 1
	local hue, hue2 = hueAt(c.look, hitTurn), hueAt(c.look, hitTurn + 1)
	local s = if id == "rocket" then 1.6 elseif id == "cluster_barrage" then 1.15 else 1
	FX.mesh("ball", {
		cf = CFrame.new(at),
		size = Vector3.one * 0.5,
		toSize = Vector3.one * by(tier, 1.5, 1.8, 2.2, 2.7) * s,
		color = WHITE,
		toColor = hue.pale,
		t = 0,
		toT = 1,
		fadeAt = 0.3,
		life = 0.09,
		ease = "expo",
	})
	sparks(c, at, unit(away + UP * 0.3, away), by(tier, 6, 8, 11, 14) * s, 16, hue, 0.9)
	sparks(c, at, UP, by(tier, 2, 3, 5, 7) * s, 11, hue2, 1)
	local needles = ArtKit.n(c, by(tier, 4, 5, 7, 9) * s, at, 3)
	for _ = 1, needles do
		local d = unit(away * 0.5 + VolumeFX.dir(0.25), UP)
		seg(at + d * 0.7, at + d * rnd(2.2, 3.4) * s, 0.24, hue.pale, hue.deep, 0, rnd(0.16, 0.24))
	end
	ArtKit.ring(c, {
		at = at,
		up = away,
		r0 = 0.4,
		r1 = by(tier, 1.8, 2.2, 2.8, 3.6) * s,
		life = 0.24,
		color = hue.pale,
		toColor = hue.deep,
		t0 = 0.15,
		height = 0.3,
	})
	scraps(c, at, away * 4 + UP * 6, by(tier, 0, 1, 2, 3))
	if tier >= 3 then
		smoke(c, at + UP * 0.8, 1, 0.3 * s, hue)
	end
end

-- ------------------------------------------------------------------ cast

local function cast(c: Ctx)
	lastCast[c.model] = { id = c.spec.id, at = FX.now() - c.late }
	local turn = turnOf(c.model)
	turn.fired = 0
	local look = c.look
	if c.spec.move == "m1" then
		turn.base += 1
		shot(c, hueAt(look, turn.base), hueAt(look, turn.base + 1))
	elseif c.spec.id == "rocket" then
		rocketMove(c, hueAt(look, 1), hueAt(look, 2))
	elseif c.spec.id == "cluster_barrage" then
		turn.base += 1
		barrage(c, turn.base)
		-- (the next regular shot carries on after the volley's colours)
		local pr = c.spec.projectile
		local shots = if pr then math.max(1, pr.shots) else 4
		local base = turn.base
		later(c.spec.duration, function()
			if turn.base == base then
				turn.base = base + shots - 1
			end
		end)
	else
		-- a launcher move added later: a launch on its release (its rockets fly and burst through `flight`)
		ArtKit.cue(c, c.spec.hitAt, function()
			if ArtKit.root(c) then
				launch(c, 1.2, hueAt(look, 1), hueAt(look, 2))
			end
		end)
	end
end

return { cast = cast, flight = flight, hit = hit }
