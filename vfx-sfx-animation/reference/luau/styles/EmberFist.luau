--!strict
-- Ember Fist (the styles and ranged overhaul, 2026-11-11; docs/STYLES_RANGED_OVERHAUL.md, docs/styles/ember_fist.md):
-- fast burning jabs, elbows and knees. Drama tier 3 (Rare): its strikes shed sparks and real licks of flame, the
-- element bursts on the release and stays (scorch, small flames dying on the ground, embers drifting up).
--
-- The style's shape language is the coal: nothing leaves the body. A knuckle, an elbow or a knee heats up through
-- the wind-up (a coal glowing on the limb), drags an afterglow along its real path, and on the hit frame spits: a
-- white-hot heart for a frame, a short cone of flame tongues the way the strike goes, a shower of sparks that fall,
-- bounce and die on the ground. Skills fan that spit out (a flurry of six, a rising crown off the knee, a slash of
-- tongues and a burst off the elbows) and leave the ground scorched. It is not the Flame Art: no fireballs, no jets,
-- no pillars, and nothing here is shared with an Art, a blade class or another style.

local Players = game:GetService("Players")

local Client = script.Parent.Parent
local ArtKit = require(Client.ArtKit)
local FX = require(Client.FX)
local T = require(Client.FXTemplates)
local StyleKit = require(Client.StyleKit)
local VolumeFX = require(Client.VolumeFX)
local WaterFX = require(Client.WaterFX)

type Ctx = StyleKit.Ctx

local WHITE = Color3.new(1, 1, 1)
local CHAR = Color3.fromRGB(46, 30, 24) -- what a flame cools to
local SOOT = Color3.fromRGB(92, 78, 72)
local HAZE = Color3.fromRGB(140, 128, 122)
-- Neon (meshes and VolumeFX's puffs) renders about twice as bright as its Color, clipped (docs/arts/meteor.md): on
-- sand the palette's cream core and bright orange both drew as pale discs. Every Neon colour here is set at half:
-- the style's own neon (StyleLooks), a hot yellow for the first frames and the deep red a flame cools to.
local EMBER = StyleKit.look("ember_fist").neon
local HOT = Color3.fromRGB(128, 94, 28)
local DEEP = Color3.fromRGB(104, 26, 12)
local BURNT = Color3.fromRGB(26, 18, 14)
local UP = Vector3.yAxis
local ONE = Vector3.one
local NEON = Enum.Material.Neon
local TAU = math.pi * 2

-- ------------------------------------------------------------------ the striking limbs (from the clips)

-- Where a limb strikes: a body part and how far along its length the point is (0 the middle; 0.5 the upper end: an
-- elbow on a lower arm, a knee on a lower leg).
type Limb = { part: string, tip: number }

local L_FIST: Limb = { part = "LeftHand", tip = 0 }
local R_FIST: Limb = { part = "RightHand", tip = 0 }
local L_ELBOW: Limb = { part = "LeftLowerArm", tip = 0.5 }
local R_ELBOW: Limb = { part = "RightLowerArm", tip = 0.5 }
local R_KNEE: Limb = { part = "RightLowerLeg", tip = 0.5 }

-- The chain (EmberFist_M1_1..4): left jab, right cross, left elbow across, right knee up and across.
local CHAIN: { Limb } = { L_FIST, R_FIST, L_ELBOW, R_KNEE }
-- Elbow Burst (EmberFist_C_ElbowBurst): the right elbow across, then the body unwinds and the left elbow comes
-- round into the front.
local ELBOW_1, ELBOW_2 = R_ELBOW, L_ELBOW
-- Burning Knee (EmberFist_X_BurningKnee): a leaping right knee
local KNEE = R_KNEE

-- ------------------------------------------------------------------ small things

local function unit(v: Vector3, default: Vector3): Vector3
	return if v.Magnitude > 1e-4 then v.Unit else default
end

local function tipOf(c: Ctx, s: Limb): Vector3
	local form = c.model:GetAttribute("EB_Form")
	if type(form) ~= "string" or form == "" then
		local p = StyleKit.limb(c, s.part)
		if p and p.Parent then
			return p.CFrame:PointToWorldSpace(Vector3.new(0, p.Size.Y * s.tip, 0))
		end
	end
	return ArtKit.hand(c, s.part)
end

-- A direction leaning off `dir` by up to `cone` radians, any way round it.
local function lean(dir: Vector3, cone: number): Vector3
	local side = unit(dir:Cross(UP), Vector3.xAxis)
	local axis = CFrame.fromAxisAngle(dir, math.random() * TAU):VectorToWorldSpace(side)
	return CFrame.fromAxisAngle(axis, cone * (0.35 + 0.65 * math.random())):VectorToWorldSpace(dir)
end

-- ------------------------------------------------------------------ flame tongues (the kit's 3D flames)

-- each piece's width and depth as a share of its height (VFXAssets.artSizes)
local FLAMES: { { name: string, x: number, z: number } } = {
	{ name = "ak_flame_a", x = 0.39, z = 0.35 },
	{ name = "ak_flame_b", x = 0.63, z = 0.6 },
	{ name = "ak_flame_c", x = 0.99, z = 0.49 },
}

type LickOpts = {
	at: Vector3, -- the tongue's foot (in `on`'s space when it rides a part)
	dir: Vector3, -- the way it licks
	len: number, -- studs at full length
	life: number,
	hot: Color3,
	cool: Color3,
	fat: number?, -- width multiplier (default 1)
	delay: number?,
	on: BasePart?, -- ride this part (a burning body)
	die: boolean?, -- start full and gutter out (a flame left burning) instead of licking out and vanishing
	t: number?,
}

-- One tongue of flame standing on its foot: it licks out along `dir` in a blink and thins away, or (die) stands
-- there and gutters out. A real 3D piece in Neon, never a sprite.
local function lick(o: LickOpts)
	local f = FLAMES[math.random(1, #FLAMES)]
	local name = if ArtKit.has(f.name) then f.name else "flame"
	local fat = (o.fat or 1) * (if name == "flame" then 0.6 else 0.8)
	local roll = CFrame.Angles(0, math.random() * TAU, 0)
	local function at(h: number): CFrame
		return ArtKit.along(o.at + o.dir * (h / 2), o.dir) * roll
	end
	local function size(h: number, w: number): Vector3
		return Vector3.new(f.x * fat * w, h, f.z * fat * w)
	end
	local len = o.len
	if o.die then
		FX.mesh(name, {
			follow = o.on,
			cf = at(len),
			toCF = at(len * 0.2),
			size = size(len, len),
			toSize = size(len * 0.2, len * 0.45),
			color = o.hot,
			toColor = o.cool,
			t = o.t or 0.15,
			toT = 1,
			fadeAt = 0.55,
			life = o.life,
			delay = o.delay,
			spin = (math.random() - 0.5) * 5,
		})
	else
		FX.mesh(name, {
			follow = o.on,
			cf = at(len * 0.25),
			toCF = at(len),
			size = size(len * 0.25, len * 0.7),
			toSize = size(len, len * 0.55),
			color = o.hot,
			toColor = o.cool,
			t = o.t or 0.08,
			toT = 1,
			fadeAt = 0.5,
			life = o.life,
			delay = o.delay,
			ease = "expo",
		})
	end
end

-- ------------------------------------------------------------------ sparks, embers, heat

-- A shower of sparks: real slivers of hot metal-bright ember that fly under gravity, bounce, lie glowing and die.
local function sparks(
	c: Ctx,
	at: Vector3 | { Vector3 },
	dir: Vector3,
	count: number,
	speed: number,
	rest: number,
	minor: boolean?
)
	local first = if typeof(at) == "Vector3" then at else at[1]
	if not first or not ArtKit.seen(c, first) then
		return
	end
	WaterFX.chunks({
		at = at,
		dir = dir,
		speed = speed,
		count = ArtKit.n(c, count, first, 2),
		size = 0.42,
		spread = 0.75,
		color = EMBER,
		piece = "fx_shard",
		material = NEON,
		rest = rest,
		ignore = c.model,
		minor = minor,
	})
end

-- One ember drifting up and going out.
local function ember(at: Vector3, vel: Vector3, life: number)
	VolumeFX.puff({
		at = at,
		vel = vel,
		size = 0.3,
		toSize = 0.07,
		life = life,
		colors = { HOT, EMBER, DEEP },
		alpha = { 0, 0.2, 1 },
		rise = 1.5,
		drag = 0.8,
		minor = true,
	})
end

-- A glowing line from p to q that thins out: the path a limb just took, seen for a blink (the flurry's afterimages,
-- the lines a heavy hit drives on through the target).
local function streak(p: Vector3, q: Vector3, w: number, life: number, delay: number?)
	local d = q - p
	if d.Magnitude < 0.3 then
		return
	end
	local cf = ArtKit.alongX((p + q) / 2, d)
	FX.mesh("cylinder", {
		cf = cf,
		size = Vector3.new(d.Magnitude, w, w),
		toSize = Vector3.new(d.Magnitude, w * 0.15, w * 0.15),
		color = HOT,
		toColor = EMBER,
		t = 0.05,
		toT = 1,
		fadeAt = 0.35,
		life = life,
		delay = delay,
	})
	FX.mesh("cylinder", {
		cf = cf,
		size = Vector3.new(d.Magnitude, w * 2.2, w * 2.2),
		toSize = Vector3.new(d.Magnitude, w * 0.5, w * 0.5),
		color = EMBER,
		toColor = DEEP,
		t = 0.6,
		toT = 1,
		life = life * 0.85,
		delay = delay,
	})
end

-- ------------------------------------------------------------------ the coal on the limb

-- The limb heats up: a coal glows on the knuckle, elbow or knee from `from` to the hit (`to`), brightening, then
-- cools on the limb for a moment after.
local function coal(c: Ctx, s: Limb, from: number, to: number, size: number)
	local part = StyleKit.limb(c, s.part)
	if not part then
		return
	end
	local start = math.max(from, c.late)
	local off = CFrame.new(0, part.Size.Y * s.tip, 0)
	if to - start >= 0.05 then
		ArtKit.cue(c, start, function()
			if part.Parent == nil or not ArtKit.seen(c, part.Position) then
				return
			end
			local life = to - start
			FX.mesh("ball", {
				follow = part,
				cf = off,
				size = ONE * size * 0.55,
				toSize = ONE * size,
				color = DEEP,
				toColor = EMBER,
				t = 0.8,
				toT = 0.4,
				life = life,
				ease = "in",
			})
			FX.mesh("ball", {
				follow = part,
				cf = off,
				size = ONE * size * 0.25,
				toSize = ONE * size * 0.6,
				color = EMBER,
				toColor = HOT,
				t = 0.35,
				toT = 0.05,
				life = life,
				ease = "in",
			})
		end)
	end
	ArtKit.cue(c, to, function()
		if part.Parent == nil or not ArtKit.seen(c, part.Position) then
			return
		end
		FX.mesh("ball", {
			follow = part,
			cf = off,
			size = ONE * size,
			toSize = ONE * size * 0.55,
			color = EMBER,
			toColor = DEEP,
			t = 0.4,
			toT = 1,
			life = 0.3,
		})
	end)
end

-- The afterglow: the limb's real path from `from` to `to`, drawn as a string of hot volumes that cool white to
-- orange to red and shrink (at least 0.6 thick while hot). It grows in over the first frames so it never swallows
-- the fighter, and sheds a spark now and then.
local function afterglow(c: Ctx, s: Limb, from: number, to: number, thick: number)
	local start = math.max(from, c.late)
	if to - start < 0.03 then
		return
	end
	ArtKit.cue(c, start, function()
		local last = tipOf(c, s)
		if not ArtKit.seen(c, last) then
			return
		end
		local gap = thick * 0.5 / math.max(FX.quality(), 0.5)
		ArtKit.tickAs(c, to - start, function(e)
			local now = tipOf(c, s)
			local d = now - last
			local n = math.min(math.floor(d.Magnitude / gap), 7)
			if n <= 0 then
				return
			end
			local grow = math.clamp(e / 0.05, 0.45, 1)
			for k = 1, n do
				VolumeFX.puff({
					at = last + d * (k / n),
					vel = UP * 0.8 - d.Unit * 1.5,
					size = thick * grow,
					toSize = thick * 0.25,
					life = 0.22 + 0.12 * math.random(),
					colors = { HOT, EMBER, DEEP },
					alpha = { 0.12, 0.4, 1 },
					flicker = 0.12,
					minor = true,
				})
			end
			if math.random() < 0.5 then
				ember(now, VolumeFX.dir(0.4) * 5 - d.Unit * 3, 0.35 + 0.3 * math.random())
			end
			last = now
		end)
	end)
end

-- ------------------------------------------------------------------ the spit (the style's release)

-- A strike spits fire at `at`, the way it goes: a white-hot heart for a frame inside a glow at least 2.5 studs
-- across, a short cone of flame tongues, hot volumes thrown on and curling up, and a shower of sparks.
local function spit(c: Ctx, at: Vector3, dir: Vector3, power: number)
	if not ArtKit.seen(c, at) then
		return
	end
	local w = math.max(2.5, 2.5 * power)
	FX.mesh("ball", {
		cf = CFrame.new(at),
		size = ONE * w * 0.2,
		toSize = ONE * w * 0.5,
		color = WHITE,
		toColor = HOT,
		t = 0,
		toT = 1,
		fadeAt = 0.5,
		life = 0.1,
		ease = "expo",
	})
	FX.mesh("ball", {
		cf = CFrame.new(at),
		size = ONE * w * 0.4,
		toSize = ONE * w,
		color = HOT,
		toColor = EMBER,
		t = 0.5,
		toT = 1,
		fadeAt = 0.3,
		life = 0.22,
		ease = "expo",
	})
	local tongues = ArtKit.n(c, 3 + 2 * power, at, 2)
	for i = 1, tongues do
		lick({
			at = at,
			dir = lean(dir, 0.75),
			len = (1.9 + 1.2 * math.random()) * power,
			life = 0.22 + 0.1 * math.random(),
			hot = HOT,
			cool = DEEP,
			delay = (i - 1) * 0.008,
		})
	end
	for _ = 1, ArtKit.n(c, 4 * power, at, 2) do
		VolumeFX.puff({
			at = at + VolumeFX.dir() * 0.3,
			vel = (dir + VolumeFX.dir(0.2) * 0.6) * (6 + 6 * math.random()) * math.sqrt(power),
			size = 0.75 * math.sqrt(power),
			toSize = 0.15,
			life = 0.26 + 0.2 * math.random(),
			colors = { HOT, EMBER, DEEP, CHAR },
			alpha = { 0.2, 0.4, 0.6, 1 },
			rise = 8,
			drag = 3,
			flicker = 0.15,
		})
	end
	sparks(c, at, unit(dir + UP * 0.55, UP), 4 + 3 * power, 15 + 5 * power, 0.5 + 0.35 * power)
end

-- ------------------------------------------------------------------ what stays (the aftermath)

-- The ground under a skill is left scorched: a burnt patch with the heat still in it, small flames that gutter out
-- one by one, embers drifting up, and a last curl of smoke.
local function scorch(c: Ctx, g: FX.Ground, r: number, life: number, flames: number)
	if not g.hit or not ArtKit.seen(c, g.pos) then
		return
	end
	local pal = c.pal
	local cf = FX.onGround(g, math.random() * TAU)
	FX.mesh("decal", {
		tex = "scorch",
		cf = cf,
		size = Vector3.new(r * 1.3, 0.05, r * 1.3),
		toSize = Vector3.new(r * 2, 0.05, r * 2),
		color = BURNT,
		t = 0.1,
		toT = 1,
		fadeAt = 0.75,
		life = life,
		ease = "expo",
	})
	FX.mesh("decal", {
		tex = "scorch",
		cf = cf + g.normal * 0.03,
		size = Vector3.new(r * 1.1, 0.05, r * 1.1),
		toSize = Vector3.new(r * 1.7, 0.05, r * 1.7),
		color = pal.mid,
		glow = 1.6,
		t = 0.25,
		toT = 1,
		fadeAt = 0.1,
		life = life * 0.45,
		ease = "expo",
	})
	for _ = 1, ArtKit.n(c, flames, g.pos, 2) do
		lick({
			at = ArtKit.inDisc(g.pos, r * 0.8) + g.normal * 0.05,
			dir = g.normal,
			len = 0.9 + 1.4 * math.random(),
			life = life * (0.45 + 0.5 * math.random()),
			hot = EMBER,
			cool = DEEP,
			fat = 1.3,
			die = true,
			delay = 0.04 + 0.1 * math.random(),
		})
	end
	ArtKit.every(c, life * 0.8, 0.075, function()
		ember(
			ArtKit.inDisc(g.pos, r) + UP * 0.2,
			Vector3.new(math.random() - 0.5, 1.5 + 2 * math.random(), math.random() - 0.5) * 1.6,
			0.8 + 0.6 * math.random()
		)
	end)
	FX.after(life * 0.4, function()
		FX.emit(
			CFrame.new(g.pos + UP * 0.8),
			T.fireSmoke,
			{ count = 1, color = HAZE, scale = 0.3 + r * 0.06 }
		)
	end)
end

-- ------------------------------------------------------------------ the wind-up skills share

-- The stance kindles: the striking limbs heat to a coal, embers are drawn up off the ground to the body and a
-- foot scuffs soot.
local function kindle(c: Ctx, limbs: { Limb }, seconds: number, size: number)
	for _, s in limbs do
		coal(c, s, 0.02, seconds, size)
	end
	ArtKit.cue(c, 0.02, function()
		local root = ArtKit.root(c)
		if not root or not ArtKit.seen(c, root.Position) then
			return
		end
		local left = math.max(0.08, seconds - math.max(c.late, 0.02))
		local g = ArtKit.ground(c, root.Position)
		ArtKit.sheet(c, g.pos + UP * 0.4, T.dustSoft, 1, SOOT:Lerp(g.color, 0.5), 0.55)
		ArtKit.every(c, left - 0.03, 0.035, function()
			local chest = ArtKit.chest(c)
			local p = ArtKit.inDisc(g.pos, 2.6) + UP * 0.2
			ember(p, (chest - p) * 2.4 + UP * 2, 0.32 + 0.12 * math.random())
		end)
	end)
end

-- ------------------------------------------------------------------ M1: jab, cross, elbow, knee

local function m1(c: Ctx)
	local spec = c.spec
	local s = CHAIN[math.clamp(spec.index, 1, #CHAIN)]
	local H = spec.hitAt
	local fin = spec.finisher
	local power = if fin then 1.35 else 1
	local knee = s.part:find("Leg") ~= nil
	local elbow = s.part:find("LowerArm") ~= nil
	coal(c, s, 0.02, H, if fin then 1.5 else 1.15)
	afterglow(c, s, math.max(0, H - 0.11), H + 0.07, if fin then 0.95 else 0.72)
	ArtKit.cue(c, H, function()
		local fwd, right = ArtKit.basis(c)
		local at = tipOf(c, s)
		-- a knee drives up, an elbow cuts across, a fist goes straight in
		local dir = fwd
		if knee then
			dir = unit(fwd * 0.75 + UP * 0.8, fwd)
		elseif elbow then
			local side = if s.part:find("Left") then right else -right
			dir = unit(fwd + side * 0.7 + UP * 0.15, fwd)
		end
		local front = at + dir * 0.7
		spit(c, front, dir, power)
		if fin then
			-- the finisher: one step bigger, a hot ring across the strike and a singe on the ground
			ArtKit.ring(c, {
				at = front,
				up = dir,
				r0 = 0.5,
				r1 = 2.4,
				life = 0.24,
				color = HOT,
				toColor = EMBER,
				height = 0.5,
			})
			local g = ArtKit.ground(c, front)
			scorch(c, g, 1.8, 1.0, 2)
		end
	end)
end

-- ------------------------------------------------------------------ Z: Jab Flurry (six hits)

-- where each of the six jabs lands across the front (right, up), fanned so the camera behind sees all of them
local FAN: { { number } } = {
	{ -1.7, 1.7 },
	{ 1.6, 1.0 },
	{ -0.5, 2.5 },
	{ 2.5, 2.1 },
	{ -2.6, 0.7 },
	{ 0.6, 1.5 },
}

-- Both fists kindle; then six pops in a blink, each fist's path a line of light to where it lands, fanned across
-- the front (the clip's fists go on flying for a quarter second after, dragging their afterglow); a ring of heat closes the flurry across the line, sparks rain, and the ground is left singed.
local function jabFlurry(c: Ctx)
	local spec = c.spec
	local pal = c.pal
	local H = spec.hitAt
	local times = ArtKit.pulses(spec)
	local last = times[#times] or H
	kindle(c, { L_FIST, R_FIST }, H, 1.25)
	afterglow(c, L_FIST, math.max(0, H - 0.1), last + 0.27, 0.7)
	afterglow(c, R_FIST, math.max(0, H - 0.1), last + 0.27, 0.7)

	local landed: { Vector3 } = {}
	for i, t in times do
		ArtKit.cue(c, t, function()
			local root = ArtKit.root(c)
			if not root then
				return
			end
			local fwd, right = ArtKit.basis(c)
			local f = FAN[(i - 1) % #FAN + 1]
			local leftHand = i % 2 == 1
			local reach = math.min(spec.range - 2.6, 4.4) + 0.45 * (i % 3)
			local at = root.Position + fwd * reach + right * f[1] + UP * f[2]
			table.insert(landed, at)
			if not ArtKit.seen(c, at) then
				return
			end
			local shoulder = ArtKit.chest(c) + right * (if leftHand then -1 else 1) + UP * 0.4
			streak(shoulder + (at - shoulder) * 0.35, at, 0.5, 0.15)
			spit(c, at, unit(at - shoulder, fwd), 0.85)
			if i == 1 then
				ArtKit.punch(c, at, "light")
			end
		end)
	end

	ArtKit.cue(c, last + 0.03, function()
		local root = ArtKit.root(c)
		if not root or not ArtKit.seen(c, root.Position) then
			return
		end
		local fwd = ArtKit.basis(c)
		local mid = root.Position + fwd * math.min(spec.range - 2.4, 4.6) + UP * 1.5
		ArtKit.flare(c, mid, 3.2, EMBER, 0.2)
		-- the heat of six hits lets go in one ring standing across the line (10 studs: the move's main shape)
		ArtKit.ring(c, {
			at = mid,
			up = fwd,
			r0 = 1.2,
			r1 = 5,
			life = 0.36,
			color = HOT,
			toColor = EMBER,
			height = 0.7,
			fat = true,
		})
		ArtKit.ring(c, {
			at = mid + fwd * 0.6,
			up = fwd,
			r0 = 0.8,
			r1 = 3.4,
			life = 0.3,
			color = EMBER,
			toColor = DEEP,
			height = 0.45,
			delay = 0.06,
		})
		sparks(c, if #landed > 0 then landed else mid, unit(fwd * 0.6 + UP, UP), 14, 20, 1.3)
		ArtKit.punch(c, mid, "heavy", pal.mid)
		ArtKit.light(mid, pal.mid, 22, 3, 0.35)
		local g = ArtKit.ground(c, mid)
		scorch(c, g, 3.4, 1.9, 5)
	end)
end

-- ------------------------------------------------------------------ X: Burning Knee

-- The knee kindles as the stance sinks; the body leaps and the knee drives up through the target dragging its
-- afterglow, and a crown of flame tongues fans up off it across the view (short: a burst, not a column); a ring of
-- heat races out along the ground, sparks go up and come down, and the ground under the knee burns for two seconds.
local function burningKnee(c: Ctx)
	local spec = c.spec
	local pal = c.pal
	local H = spec.hitAt
	kindle(c, { KNEE }, H, 1.7)
	afterglow(c, KNEE, math.max(0, H - 0.13), H + 0.1, 1.0)
	ArtKit.cue(c, H, function()
		local root = ArtKit.root(c)
		if not root then
			return
		end
		local fwd, right = ArtKit.basis(c)
		local knee = tipOf(c, KNEE)
		local dir = unit(fwd * 0.6 + UP * 0.85, UP)
		local at = knee + dir * 0.8
		if not ArtKit.seen(c, at) then
			return
		end
		spit(c, at, dir, 1.7)
		-- the crown: tongues fanned up and out across the view, tallest in the middle
		local crown = ArtKit.n(c, 9, at, 5)
		for i = 1, crown do
			local a = ((i - 1) / (crown - 1) - 0.5) * 2.3
			local d = unit(right * math.sin(a) + UP * math.cos(a) + fwd * 0.25, UP)
			local len = 3 + 2.8 * math.cos(a) * math.cos(a) + math.random()
			lick({
				at = at + right * math.sin(a) * 1.1 - UP * 0.4,
				dir = d,
				len = len,
				life = 0.3 + 0.1 * math.random(),
				hot = HOT,
				cool = DEEP,
				fat = 1.25,
				delay = math.abs(a) * 0.03,
			})
			lick({
				at = at + right * math.sin(a) * 1.1 - UP * 0.4,
				dir = d,
				len = len * 1.25,
				life = 0.42,
				hot = EMBER,
				cool = DEEP,
				fat = 1.9,
				delay = math.abs(a) * 0.03 + 0.03,
				t = 0.55,
			})
		end
		ArtKit.flare(c, at, 3.6, EMBER, 0.22)
		local g = ArtKit.ground(c, at)
		if g.hit then
			ArtKit.ring(c, {
				at = g.pos + g.normal * 0.3,
				up = g.normal,
				r0 = 1,
				r1 = 5.5,
				life = 0.4,
				color = HOT,
				toColor = EMBER,
				height = 0.6,
			})
		end
		-- the lines the knee drives on up through the target
		for k = 1, 4 do
			local off = right * ((k - 2.5) * 0.9)
			streak(at + off, at + off + dir * (4 + math.random() * 2), 0.32, 0.2, k * 0.015)
		end
		sparks(c, at, unit(UP + fwd * 0.3, UP), 16, 26, 1.5)
		ArtKit.punch(c, at, "heavy", pal.mid)
		ArtKit.light(at, pal.mid, 24, 3.5, 0.4)
		scorch(c, g, 4, 2.2, 6)
	end)
end

-- ------------------------------------------------------------------ C: Elbow Burst (two hits, the style's biggest)

-- Both elbows kindle and the body fills with heat. The first elbow cuts across: a slash of flame tongues laid
-- along its arc from one side of the view to the other. The body unwinds and the second comes round into the target
-- and bursts: a white-hot heart, a star of tongues and two rings of heat across the line, lines
-- of light driven on the way the target is thrown, a hard rain of sparks, and the stance's ground cracked and
-- burning.
local function elbowBurst(c: Ctx)
	local spec = c.spec
	local pal = c.pal
	local times = ArtKit.pulses(spec)
	local H1 = times[1] or spec.hitAt
	local H2 = times[2] or (H1 + 0.1)
	kindle(c, { ELBOW_1, ELBOW_2 }, H1, 1.6)
	ArtKit.charge(c, { color = pal.mid, seconds = H1, strength = 0.35 })
	afterglow(c, ELBOW_1, math.max(0, H1 - 0.12), H1 + 0.08, 0.95)
	afterglow(c, ELBOW_2, math.max(0, H2 - 0.1), H2 + 0.1, 1.05)

	-- the first elbow: a slash of tongues along its arc, from its own side across the front
	ArtKit.cue(c, H1, function()
		local root = ArtKit.root(c)
		if not root or not ArtKit.seen(c, root.Position) then
			return
		end
		local fwd, right = ArtKit.basis(c)
		local sideSign = if ELBOW_1.part:find("Right") then 1 else -1
		local centre = root.Position + UP * 1.4
		local count = ArtKit.n(c, 8, centre, 5)
		for i = 1, count do
			local u = (i - 1) / (count - 1)
			local a = (0.5 - u) * 2.2 * sideSign -- from the elbow's side round to the other
			local out = unit(fwd * math.cos(a) + right * math.sin(a), fwd)
			lick({
				at = centre + out * 2.6,
				dir = unit(out + UP * 0.3, out),
				len = 2.4 + 1.4 * math.sin(u * math.pi),
				life = 0.24,
				hot = HOT,
				cool = DEEP,
				fat = 1.2,
				delay = u * 0.05,
			})
		end
		local e1 = tipOf(c, ELBOW_1)
		spit(c, e1 + fwd * 0.8, unit(fwd - right * 0.6 * sideSign, fwd), 1.3)
		ArtKit.punch(c, e1, "skill", pal.mid)
	end)

	-- the second elbow: the burst
	ArtKit.cue(c, H2, function()
		local root = ArtKit.root(c)
		if not root then
			return
		end
		local fwd, right = ArtKit.basis(c)
		local e2 = tipOf(c, ELBOW_2)
		local dir = unit(fwd + UP * 0.45, fwd)
		local at = e2 + dir * 1.1
		if not ArtKit.seen(c, at) then
			return
		end
		spit(c, at, dir, 2)
		-- the heart: white-hot for a frame, then the style's orange
		FX.mesh("ball", {
			cf = CFrame.new(at),
			size = ONE * 1,
			toSize = ONE * 2.6,
			color = WHITE,
			toColor = HOT,
			t = 0,
			toT = 1,
			fadeAt = 0.45,
			life = 0.11,
			ease = "expo",
		})
		ArtKit.flare(c, at, 3.6, EMBER, 0.24)
		-- a star of tongues in the plane facing the camera behind
		local star = ArtKit.n(c, 12, at, 6)
		for i = 1, star do
			local a = (i / star) * TAU + math.random() * 0.25
			local d = unit(right * math.cos(a) + UP * math.sin(a) + fwd * 0.3, UP)
			local len = 4 + 2.4 * math.random()
			lick({
				at = at + d * 0.5,
				dir = d,
				len = len,
				life = 0.3 + 0.1 * math.random(),
				hot = HOT,
				cool = DEEP,
				fat = 1.3,
				delay = 0.01 * (i % 3),
			})
			if i % 2 == 0 then
				lick({
					at = at + d * 0.5,
					dir = d,
					len = len * 1.3,
					life = 0.45,
					hot = EMBER,
					cool = DEEP,
					fat = 2,
					delay = 0.04,
					t = 0.55,
				})
			end
		end
		-- two rings of heat standing across the line (13 studs: the style's biggest shape)
		ArtKit.ring(c, {
			at = at,
			up = fwd,
			r0 = 1.2,
			r1 = 6.5,
			life = 0.42,
			color = HOT,
			toColor = EMBER,
			height = 0.85,
			fat = true,
		})
		ArtKit.ring(c, {
			at = at + fwd * 1.5,
			up = unit(fwd + right * 0.35, fwd),
			r0 = 0.8,
			r1 = 4.2,
			life = 0.36,
			color = EMBER,
			toColor = DEEP,
			height = 0.5,
			delay = 0.07,
		})
		-- heavy knockback: lines of light driven on the way the target is thrown
		for k = 1, 6 do
			local off = right * ((math.random() - 0.5) * 3.4) + UP * ((math.random() - 0.3) * 2.4)
			streak(
				at + off + fwd * 0.5,
				at + off + fwd * (5 + 3 * math.random()),
				0.36,
				0.24,
				k * 0.012
			)
		end
		sparks(c, at, unit(fwd * 0.7 + UP, UP), 22, 28, 1.8)
		ArtKit.punch(c, at, "heavy", pal.mid)
		ArtKit.bloom(0.5, 0.03, 0.1, 0.5)
		ArtKit.light(at, pal.mid, 30, 4, 0.45)

		-- the ground: cracked under the stance, scorched under the burst, both burning down
		local feet = ArtKit.ground(c, root.Position)
		if feet.hit and ArtKit.has("ak_crack") then
			FX.mesh("ak_crack", {
				cf = FX.onGround(feet, math.random() * TAU) + feet.normal * 0.06,
				size = Vector3.new(3, 0.12, 3),
				toSize = Vector3.new(7.5, 0.12, 7.5),
				color = HOT,
				toColor = DEEP,
				t = 0,
				toT = 1,
				fadeAt = 0.5,
				life = 1.9,
				sizeEase = "expo",
			})
		end
		local g = ArtKit.ground(c, at + fwd * 1.5)
		scorch(c, g, 5.5, 2.5, 9)
		FX.after(0.5, function()
			FX.emit(
				CFrame.new(g.pos + UP * 1.5),
				T.fireSmoke,
				{ count = 1, color = HAZE, scale = 0.7 }
			)
		end)
	end)
end

-- ------------------------------------------------------------------ the hit on the body (every hit burns)

-- when each victim last took a full-size hit (a flurry's six hits in 0.1 s draw one full burn and five pops)
local lastFull: { [Model]: number } = setmetatable({}, { __mode = "k" }) :: any

local POWER: { [string]: number } = {
	jab_flurry = 1.25,
	burning_knee = 1.6,
	elbow_burst = 1.9,
}
local BY_TIER: { [string]: number } = { light = 1, skill = 1.4, heavy = 1.6, finisher = 1.35 }

local function hit(
	victim: Model,
	spec: any,
	at: Vector3,
	mine: boolean,
	tier: string,
	style: string
)
	local me = Players.LocalPlayer.Character
	local full = mine or victim == me
	local detail = FX.detail(at, full)
	if detail <= 0 then
		return
	end
	local look = StyleKit.look(style)
	local pal = look.pal
	local id = if type(spec) == "table" then spec.id else nil
	local power = (if type(id) == "string" then POWER[id] else nil) or BY_TIER[tier] or 1
	local skill = power > 1.2
	local cam = workspace.CurrentCamera
	local toCam = if cam then unit(cam.CFrame.Position - at, Vector3.zAxis) else Vector3.zAxis
	local now = FX.now()
	local pop = (now - (lastFull[victim] or -10)) < 0.3
	if not pop then
		lastFull[victim] = now
	end
	local prev = FX.others
	FX.others = not full

	-- the heart: white for a frame inside a glow at least 2.5 studs across
	local w = math.max(2.5, 2.3 * power) * (if pop then 0.7 else 1)
	FX.mesh("ball", {
		cf = CFrame.new(at),
		size = ONE * w * 0.2,
		toSize = ONE * w * 0.5,
		color = WHITE,
		toColor = HOT,
		t = 0,
		toT = 1,
		fadeAt = 0.5,
		life = 0.1,
		ease = "expo",
	})
	FX.mesh("ball", {
		cf = CFrame.new(at + toCam * 0.3),
		size = ONE * w * 0.4,
		toSize = ONE * w,
		color = HOT,
		toColor = EMBER,
		t = 0.5,
		toT = 1,
		fadeAt = 0.3,
		life = 0.22,
		ease = "expo",
	})
	if pop then
		for _ = 1, FX.count(2, detail, 1) do
			lick({
				at = at + VolumeFX.dir(0.2) * 0.6,
				dir = unit(UP + toCam * 0.4, UP),
				len = 1.4 + math.random(),
				life = 0.2,
				hot = HOT,
				cool = DEEP,
			})
		end
		FX.others = prev
		return
	end

	-- the body catches: tongues of flame cling to it and go with it, one after another, as long as the burn reads
	local torso = FX.partOf(victim, "UpperTorso") or FX.rootOf(victim)
	local burn = if skill then 1.3 else 0.5
	if torso then
		local count = FX.count(3 + 2 * power, detail, 2)
		for i = 1, count do
			local off = Vector3.new(
				(math.random() - 0.5) * 2,
				(math.random() - 0.6) * 2.2,
				(math.random() - 0.5) * 1.4
			)
			lick({
				on = torso,
				at = off,
				dir = UP,
				len = (1.3 + 1.1 * math.random()) * math.sqrt(power),
				life = 0.26 + 0.14 * math.random(),
				hot = HOT,
				cool = DEEP,
				fat = 1.2,
				delay = (i - 1) / count * burn * 0.75,
			})
		end
	end
	-- sparks off the body, up and back toward this screen
	WaterFX.chunks({
		at = at,
		dir = unit(UP + toCam * 0.5, UP),
		speed = 14 + 5 * power,
		count = FX.count(4 + 3 * power, detail, 2),
		size = 0.42,
		spread = 0.8,
		color = EMBER,
		piece = "fx_shard",
		material = NEON,
		rest = 0.5 + 0.4 * power,
		ignore = victim,
	})
	for _ = 1, FX.count(3 * power, detail, 2) do
		VolumeFX.puff({
			at = at + VolumeFX.dir() * 0.5,
			vel = VolumeFX.dir(0.6) * (4 + 4 * math.random()),
			size = 0.8 * math.sqrt(power),
			toSize = 0.15,
			life = 0.3 + 0.2 * math.random(),
			colors = { HOT, EMBER, DEEP, CHAR },
			alpha = { 0.2, 0.4, 0.6, 1 },
			rise = 9,
			drag = 3,
			flicker = 0.15,
		})
	end
	if skill then
		-- a ring of heat face-on to this screen, and soot off the burn
		local piece = if ArtKit.has("ak_torus") then "ak_torus" else "ring"
		FX.mesh(piece, {
			cf = ArtKit.along(at, toCam),
			size = Vector3.new(1, 0.45, 1),
			toSize = Vector3.new(w * 2, 0.15, w * 2),
			color = HOT,
			toColor = EMBER,
			t = 0.1,
			toT = 1,
			fadeAt = 0.35,
			life = 0.3,
			ease = "expo",
		})
		FX.after(burn * 0.6, function()
			local p = if torso and torso.Parent then torso.Position else at
			FX.emit(
				CFrame.new(p + UP * 1.2),
				T.fireSmoke,
				{ count = 1, color = HAZE, scale = 0.22 + 0.08 * power }
			)
		end)
		if id == "burning_knee" or id == "elbow_burst" then
			FX.light(at, pal.mid, 14, 2.5, 0.25)
		end
	end
	FX.others = prev
end

-- ------------------------------------------------------------------ the module

local function cast(c: Ctx)
	local id = c.spec.id
	if id == "jab_flurry" then
		jabFlurry(c)
	elseif id == "burning_knee" then
		burningKnee(c)
	elseif id == "elbow_burst" then
		elbowBurst(c)
	else
		-- a move added later: the right fist still kindles and spits on its hit frame until it gets its own effect
		local H = c.spec.hitAt
		coal(c, R_FIST, 0.02, H, 1.3)
		afterglow(c, R_FIST, math.max(0, H - 0.11), H + 0.07, 0.8)
		ArtKit.cue(c, H, function()
			local fwd = ArtKit.basis(c)
			spit(c, tipOf(c, R_FIST) + fwd * 0.7, fwd, 1.4)
		end)
	end
end

return {
	m1 = m1,
	cast = cast,
	hit = hit,
}
