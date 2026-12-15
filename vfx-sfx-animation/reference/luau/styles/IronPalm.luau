--!strict
-- Iron Palm: heavy, slow, rooted palm strikes (the styles and ranged overhaul, 2026-11-12;
-- docs/styles/iron_palm.md, brief docs/STYLES_RANGED_OVERHAUL.md). Tier 2, Uncommon: the style has a character, and
-- its character is weight. Nothing elemental and nothing of the Stone Art's (no pillars, no boulders, nothing
-- thrown): what an Iron Palm's strikes throw is pressed air, and what the stance shakes loose is the dust, grit and
-- small stones of whatever ground it stands on. Everything here is one of five things:
--   * the seal: a flat disc of pressed air stamped off the open palm, face-on to the blow. A milky slab inside
--     bent glass, a matt brass rim standing outside it, a dark band outside the rim and a second ring inside,
--     like a coin. It is stamped at nearly its full size, moves a stud and stops: it does not fly off and open
--     (that is the Brawler's front);
--   * the plates: the palm's path through the swing, left behind as a stack of thin discs that close up;
--   * the dust ring: one blunt, matt ring of dust shoved through whatever the palm lands on;
--   * the ground answering the weight: a crack and a puff under the planted foot, grit and small real stones
--     hopping, furrows clawed through the dirt, a ring cracked out round the stance;
--   * the hanging stones (Rooted Wall only): real stones lifted off the ground round the fighter, held in the air
--     while the armour holds, and dropped.
-- Brass and tan on pale ground and sky have little contrast, so every rim carries its dark band and every body of
-- air its milky slab. Times follow the server (spec.hitAt, the pulses, the armour's length) and the hit shapes are
-- drawn at their real size (range, width, riseRadius); everything runs on effect time as the caster's.

local Players = game:GetService("Players")

local Client = script.Parent.Parent
local ArtKit = require(Client.ArtKit)
local FX = require(Client.FX)
local T = require(Client.FXTemplates)
local StyleKit = require(Client.StyleKit)
local WaterFX = require(Client.WaterFX)

type Ctx = StyleKit.Ctx

local UP = Vector3.yAxis
local FORWARD = Vector3.new(0, 0, -1)
local BLACK = Color3.new(0, 0, 0)
local GLASS = Enum.Material.Glass
local MATT = Enum.Material.SmoothPlastic
local TAN = Color3.fromRGB(196, 170, 128) -- dry dust
local TAU = math.pi * 2

-- which palm strikes on each hit of the chain (the clips: left palm, right palm across, left palm rising, right
-- palm slammed down from overhead) and which foot carries it
local CHAIN = { "LeftHand", "RightHand", "LeftHand", "RightHand" }
local DRIVE = { "LeftFoot", "RightFoot", "LeftFoot", "LeftFoot" }

-- ------------------------------------------------------------------ small things

local function has(piece: string, fallback: string): string
	return if ArtKit.has(piece) then piece else fallback
end

local function unit(v: Vector3, default: Vector3): Vector3
	return if v.Magnitude > 1e-4 then v.Unit else default
end

local function flat(v: Vector3, default: Vector3): Vector3
	return unit(Vector3.new(v.X, 0, v.Z), default)
end

-- The fighter's flat forward now (the root's, or the aim).
local function facing(c: Ctx): Vector3
	local r = ArtKit.root(c)
	return if r then flat(r.CFrame.LookVector, c.dir) else flat(c.dir, FORWARD)
end

-- The pressed air's milky slab: the palette's pale core leaning to its brass.
local function milkOf(c: Ctx): Color3
	return c.pal.core:Lerp(c.pal.mid, 0.3)
end

-- The dark band outside every rim (the palette's edge, darkened), so a rim reads on sand and on sky.
local function shadeOf(c: Ctx): Color3
	return c.pal.edge:Lerp(BLACK, 0.35)
end

-- Brass: the palette's mid leaning to its edge (the mid alone is the colour of sand).
local function brassOf(c: Ctx): Color3
	return c.pal.mid:Lerp(c.pal.edge, 0.42)
end

local function dustOf(g: FX.Ground): Color3
	return if g.hit then g.color:Lerp(TAN, 0.5) else TAN
end

-- Dry ground dust and stones can come off (not open air, not water).
local function dry(g: FX.Ground): boolean
	return g.hit and g.material ~= GLASS
end

local function yawOf(d: Vector3): number
	return math.atan2(d.X, d.Z)
end

-- ------------------------------------------------------------------ pieces

type SealOpts = {
	at: Vector3,
	dir: Vector3, -- the way the palm pushes: the seal faces it
	r: number, -- its radius out to the rim (studs)
	tall: number?, -- its half height when it is not round (the Iron Push's front), default r
	life: number,
	travel: number?, -- studs it is pushed along dir before it stops (default 1)
	thick: number?, -- the slab's thickness (default 0.45)
	delay: number?,
	faint: number?, -- 0..1 added to every layer's transparency (echoes)
	coin: boolean?, -- the second ring inside the rim (default true)
}

-- The seal: a flat brass-rimmed disc of pressed air, stamped at nearly full size, pushed a little and stopped.
local function seal(c: Ctx, o: SealOpts)
	if not ArtKit.seen(c, o.at) then
		return
	end
	local d = unit(o.dir, FORWARD)
	local w = o.r * 2
	local h = (o.tall or o.r) * 2
	local thick = o.thick or 0.45
	local faint = o.faint or 0
	local to = o.at + d * (o.travel or 1)
	local slab = ArtKit.alongX(o.at, d)
	local slabTo = ArtKit.alongX(to, d)
	local ring = ArtKit.along(o.at, d)
	local ringTo = ArtKit.along(to, d)
	local function tr(t: number): number
		return math.min(0.96, t + (1 - t) * faint)
	end
	-- the milky slab, and the bent glass round it (pale: a brass tint in the glass read as honey)
	FX.mesh("cylinder", {
		cf = slab,
		toCF = slabTo,
		size = Vector3.new(thick, h * 0.46, w * 0.46),
		toSize = Vector3.new(thick * 0.5, h * 0.62, w * 0.62),
		color = c.pal.core,
		toColor = milkOf(c),
		material = MATT,
		t = tr(0.6),
		toT = 1,
		fadeAt = 0.4,
		life = o.life,
		delay = o.delay,
		ease = "expo",
	})
	FX.mesh("cylinder", {
		cf = slab,
		toCF = slabTo,
		size = Vector3.new(thick * 1.6, h * 0.47, w * 0.47),
		toSize = Vector3.new(thick * 0.9, h * 0.63, w * 0.63),
		color = milkOf(c),
		material = GLASS,
		t = tr(0.5),
		toT = 1,
		fadeAt = 0.35,
		life = o.life,
		delay = o.delay,
		ease = "expo",
	})
	-- the rim, standing outside the slab (seen through the slab it washed out): the brass band, and a dark band
	-- as wide again outside it (a thin one did not show from the camera behind)
	FX.mesh("ring", {
		cf = ring,
		toCF = ringTo,
		size = Vector3.new(w * 0.6, 0.06, h * 0.6),
		toSize = Vector3.new(w * 0.8, 0.06, h * 0.8),
		color = brassOf(c),
		material = MATT,
		t = tr(0),
		toT = 1,
		fadeAt = 0.5,
		life = o.life,
		delay = o.delay,
		ease = "expo",
	})
	FX.mesh("ring", {
		cf = ring * CFrame.new(0, 0.02, 0),
		toCF = ringTo * CFrame.new(0, 0.02, 0),
		size = Vector3.new(w * 0.74, 0.06, h * 0.74),
		toSize = Vector3.new(w, 0.06, h),
		color = shadeOf(c),
		material = MATT,
		t = tr(0.03),
		toT = 1,
		fadeAt = 0.5,
		life = o.life * 0.95,
		delay = o.delay,
		ease = "expo",
	})
	-- the coin's inner ring, on both faces of the slab
	if o.coin ~= false then
		for _, sgn in { -1, 1 } do
			local off = CFrame.new(0, sgn * (thick * 0.85 + 0.04), 0)
			FX.mesh("ring_thin", {
				cf = ring * off,
				toCF = ringTo * off,
				size = Vector3.new(w * 0.24, 0.06, h * 0.24),
				toSize = Vector3.new(w * 0.33, 0.06, h * 0.33),
				color = shadeOf(c),
				material = MATT,
				t = tr(0.1),
				toT = 1,
				fadeAt = 0.4,
				life = o.life * 0.85,
				delay = o.delay,
				ease = "expo",
			})
		end
	end
end

-- What the plates know about the swing: the way the palm was last moving.
type Swing = { dir: Vector3? }

-- The plates: `part`'s real path from `from` to `to` (seconds into the cast), left behind as thin discs face-on to
-- its motion, w across (the brief's M1 trail: at least 0.6), every other one rimmed dark. They close up as they fade.
local function plates(
	c: Ctx,
	part: BasePart,
	from: number,
	to: number,
	w: number,
	life: number
): Swing
	local st: Swing = { dir = nil }
	local start = math.max(0, from)
	local span = math.max(0.03, to - start)
	ArtKit.cue(c, start, function()
		local prev: Vector3? = nil
		local prevE = 0
		local drawn: Vector3? = nil
		local count = 0
		local milk, brass, shade = milkOf(c), c.pal.mid, shadeOf(c)
		ArtKit.tickAs(c, span + 0.05, function(e)
			if part.Parent == nil or e > span then
				return
			end
			local cur = part.Position
			local was = prev
			if was and e - prevE > 1e-3 then
				local v = (cur - was) / (e - prevE)
				if v.Magnitude > 6 then
					st.dir = v.Unit
				end
			end
			prev = cur
			prevE = e
			local a = drawn
			if not a then
				drawn = cur
				return
			end
			local step = cur - a
			if step.Magnitude < 0.6 then
				return
			end
			drawn = cur
			if step.Magnitude > 9 or not ArtKit.seen(c, cur) then
				return
			end
			count += 1
			local mid = (a + cur) / 2
			FX.mesh("cylinder", {
				cf = ArtKit.alongX(mid, step),
				size = Vector3.new(0.16, w, w),
				toSize = Vector3.new(0.08, w * 0.45, w * 0.45),
				color = milk,
				toColor = brass,
				material = MATT,
				t = 0.3,
				toT = 1,
				fadeAt = 0.2,
				life = life,
			})
			if count % 2 == 1 then
				FX.mesh("ring_thin", {
					cf = ArtKit.along(mid, step),
					size = Vector3.new(w * 1.12, 0.06, w * 1.12),
					toSize = Vector3.new(w * 0.5, 0.06, w * 0.5),
					color = shade,
					material = MATT,
					t = 0.1,
					toT = 1,
					fadeAt = 0.25,
					life = life,
				})
			end
		end)
	end)
	return st
end

-- Dust off the ground at g, thrown along dir (soft sheets: dust is one of the few things that stays soft).
local function puff(
	c: Ctx,
	g: FX.Ground,
	dir: Vector3,
	count: number,
	scale: number,
	speed: number?
)
	if not dry(g) or not ArtKit.seen(c, g.pos) then
		return
	end
	FX.emit(ArtKit.along(g.pos + UP * 0.4, unit(dir, UP)), T.dustSoft, {
		count = ArtKit.n(c, count, g.pos, 1),
		color = dustOf(g),
		scale = scale,
		speed = speed,
	})
end

-- Grit and small stones of the ground's own stone thrown along dir: they fly, clatter and lie there a moment.
local function grit(c: Ctx, g: FX.Ground, dir: Vector3, count: number, speed: number, size: number)
	if not dry(g) then
		return
	end
	WaterFX.rocks({
		at = g.pos + UP * 0.25,
		dir = unit(dir, UP),
		speed = speed,
		count = ArtKit.n(c, count, g.pos, 1),
		size = size,
		spread = 0.6,
		color = g.color,
		material = g.material,
		ignore = c.model,
		rest = 0.8,
		minor = true,
	})
end

-- A crack mark on the ground, w across.
local function crackMark(c: Ctx, g: FX.Ground, w: number, life: number)
	if not dry(g) or not ArtKit.seen(c, g.pos) then
		return
	end
	FX.mesh("decal", {
		tex = "crack",
		cf = FX.onGround(g, math.random() * TAU),
		size = Vector3.new(w, 0.05, w),
		color = g.color:Lerp(BLACK, 0.7),
		t = 0.1,
		toT = 1,
		fadeAt = 0.6,
		life = life,
	})
end

-- A dark pressed strip on the ground, its long side along d.
local function furrow(c: Ctx, g: FX.Ground, d: Vector3, len: number, wid: number, life: number)
	if not dry(g) or not ArtKit.seen(c, g.pos) then
		return
	end
	FX.mesh("decal", {
		tex = "scorch",
		cf = FX.onGround(g, yawOf(d)),
		size = Vector3.new(wid, 0.05, len),
		color = g.color:Lerp(BLACK, 0.6),
		t = 0.4,
		toT = 1,
		fadeAt = 0.6,
		life = life,
	})
end

-- A gouge clawed through the dirt: a thin dark line lying on the ground along d (a stretched soft decal this
-- narrow did not show).
local function gouge(c: Ctx, g: FX.Ground, d: Vector3, len: number, wid: number, life: number)
	if not dry(g) or not ArtKit.seen(c, g.pos) then
		return
	end
	local along = d - g.normal * g.normal:Dot(d)
	FX.mesh("cylinder", {
		cf = ArtKit.alongX(g.pos + g.normal * 0.04, along),
		size = Vector3.new(len, 0.07, wid),
		color = g.color:Lerp(BLACK, 0.7),
		material = MATT,
		t = 0.1,
		toT = 1,
		fadeAt = 0.65,
		life = life,
	})
end

-- The ground under a foot that is planted (nil while the foot is in the air or over water).
local function planted(c: Ctx, name: string): FX.Ground?
	local p = StyleKit.limb(c, name)
	if not p then
		return nil
	end
	local g = ArtKit.ground(c, p.Position)
	return if dry(g) and p.Position.Y - g.pos.Y < 1.6 then g else nil
end

-- The planted foot takes the weight: the ground cracks a little under it and gives up a puff of dust and some grit.
local function footCrack(c: Ctx, name: string, s: number, stones: number)
	local g = planted(c, name)
	if not g then
		return
	end
	local back = -facing(c)
	crackMark(c, g, 2 * s, 0.9)
	puff(c, g, back * 0.5 + UP, 1, 0.26 * s, 0.9)
	if stones > 0 then
		grit(c, g, back * 0.4 + UP, stones, 9 + 3 * s, 0.24)
	end
end

-- The dust ring: one blunt, matt ring of dust shoved along `dir` from `at`, opening from r0 to r1 as it goes.
local function dustRing(
	c: Ctx,
	at: Vector3,
	dir: Vector3,
	r0: number,
	r1: number,
	travel: number,
	life: number,
	color: Color3,
	delay: number?
)
	if not ArtKit.seen(c, at) then
		return
	end
	local d = unit(dir, FORWARD)
	FX.mesh(has("ak_torus_fat", "ring"), {
		cf = ArtKit.along(at, d),
		toCF = ArtKit.along(at + d * travel, d),
		size = Vector3.new(r0 * 2, r0 * 0.5, r0 * 2),
		toSize = Vector3.new(r1 * 2, r1 * 0.22, r1 * 2),
		color = color,
		toColor = color:Lerp(TAN, 0.5),
		material = MATT,
		t = 0.25,
		toT = 1,
		fadeAt = 0.3,
		life = life,
		delay = delay,
		ease = "out",
	})
end

-- A flat ring closing on a palm as a push is loaded (the air drawn in before it is pressed).
local function gather(c: Ctx, part: BasePart, r: number, life: number)
	if not ArtKit.seen(c, part.Position) then
		return
	end
	local face = part.CFrame:ToObjectSpace(ArtKit.along(part.Position, facing(c)))
	FX.mesh("ring_thin", {
		follow = part,
		cf = face.Rotation,
		size = Vector3.new(r * 2, 0.06, r * 2),
		toSize = Vector3.new(1, 0.06, 1),
		color = shadeOf(c),
		material = MATT,
		t = 0.85,
		toT = 0.15,
		life = life,
		ease = "in",
	})
end

-- ------------------------------------------------------------------ the regular chain

-- Left palm, right palm across, rising left palm, and the right palm slammed down from overhead (the finisher, one
-- step bigger). Each: the planted foot cracks the ground as the swing starts, the plates follow the palm, and on
-- the hit frame the seal is stamped off the palm the way it was really going, with a smaller one pressed on ahead
-- of it and the dust lifted under it.
local function m1(c: Ctx)
	local spec = c.spec
	local i = math.clamp(spec.index, 1, #CHAIN)
	local limb = StyleKit.limb(c, CHAIN[i])
	if not limb then
		return
	end
	local fin = spec.finisher
	local s = if fin then 1.35 else 1
	local hitAt = spec.hitAt
	local sw =
		plates(c, limb, hitAt - 0.11, hitAt + 0.04, if fin then 1.5 else 1.15, 0.16 + 0.04 * s)

	ArtKit.cue(c, math.max(0, hitAt - 0.08), function()
		footCrack(c, DRIVE[i], s, if fin then 3 else 2)
	end)

	ArtKit.cue(c, hitAt, function()
		if limb.Parent == nil then
			return
		end
		local fwd = facing(c)
		local at = limb.Position
		local v = sw.dir
		-- the way the palm really pushes: its own motion, pulled toward the target
		local d = if v then unit(v * 0.6 + fwd, fwd) else fwd
		seal(c, {
			at = at + d * 0.55,
			dir = d,
			r = 1.7 * s,
			life = 0.3 + 0.06 * (s - 1),
			travel = 1.1 * s,
		})
		seal(c, {
			at = at + d * 0.9,
			dir = d,
			r = 1 * s,
			life = 0.3,
			travel = 2.6 * s,
			delay = 0.04,
			faint = 0.35,
			coin = false,
		})
		local g = ArtKit.ground(c, at + flat(d, fwd) * 2)
		puff(c, g, d + UP * 0.3, 1, 0.3 * s, 1.1)
		if fin then
			-- the slam: both feet take it, the ground under the palm gives up its grit
			footCrack(c, "RightFoot", 1.2, 2)
			grit(c, g, d * 0.5 + UP, 4, 15, 0.3)
			crackMark(c, g, 3.2, 1.1)
			ArtKit.punch(c, at, "light", nil)
		end
	end)
end

-- ------------------------------------------------------------------ Z: Iron Push

-- A guard break (melee, hit on 0.30): both hands are drawn back as the weight sinks, then both palms shove. The
-- feet grind in and the air is drawn onto the palms; on the hit the front leaves them: one thick flat slab of
-- pressed air as wide as the move's real width, with two thinner plates stacked behind it, pushed out to the
-- move's real reach, pressing a dark strip into the ground and shouldering dust and grit out along both its sides.
-- At its reach it stops and breaks. The dust and the stones settle for about a second.
local function ironPush(c: Ctx)
	local spec = c.spec
	local hitAt = spec.hitAt
	local reach = if spec.range > 0 then spec.range else 7
	local wide = if spec.width > 0 then spec.width else 6
	local tall = 2.3 -- half the front's height
	local left = StyleKit.limb(c, "LeftHand")
	local right = StyleKit.limb(c, "RightHand")

	ArtKit.cue(c, 0.04, function()
		footCrack(c, "LeftFoot", 1, 2)
		footCrack(c, "RightFoot", 1, 2)
	end)
	ArtKit.cue(c, math.max(0, hitAt - 0.2), function()
		for _, hand in { left, right } do
			if hand and hand.Parent then
				gather(c, hand, 2.4, 0.17)
			end
		end
	end)
	for _, hand in { left, right } do
		if hand then
			plates(c, hand, hitAt - 0.1, hitAt + 0.03, 1.3, 0.2)
		end
	end

	-- where the front is stamped, and the ground strip it runs over (set on the hit frame)
	local from: Vector3? = nil
	local dir = FORWARD
	ArtKit.cue(c, hitAt, function()
		local r = ArtKit.root(c)
		if not r then
			return
		end
		local fwd = facing(c)
		dir = fwd
		local palms = r.Position + fwd * 2.2 + UP * 0.6
		if left and right and left.Parent and right.Parent then
			local mid = (left.Position + right.Position) / 2
			palms = Vector3.new(mid.X, math.max(mid.Y, r.Position.Y - 0.4), mid.Z)
		end
		local at = palms + fwd * 0.7
		from = at
		local travel = math.max(2, reach - 2.9)
		-- each palm's own seal, small, where it stops
		for _, hand in { left, right } do
			if hand and hand.Parent then
				seal(c, {
					at = hand.Position + fwd * 0.4,
					dir = fwd,
					r = 1.1,
					life = 0.24,
					travel = 0.6,
				})
			end
		end
		-- the front: one thick slab at the move's real width, and two thinner plates stacked behind it
		seal(c, {
			at = at,
			dir = fwd,
			r = wide / 2,
			tall = tall,
			life = 0.5,
			travel = travel,
			thick = 0.95,
		})
		seal(c, {
			at = at - fwd * 0.3,
			dir = fwd,
			r = wide * 0.38,
			tall = tall * 0.78,
			life = 0.46,
			travel = travel - 0.9,
			thick = 0.5,
			delay = 0.06,
			faint = 0.3,
			coin = false,
		})
		seal(c, {
			at = at - fwd * 0.5,
			dir = fwd,
			r = wide * 0.27,
			tall = tall * 0.56,
			life = 0.42,
			travel = travel - 1.8,
			thick = 0.4,
			delay = 0.12,
			faint = 0.5,
			coin = false,
		})
		-- the lead foot takes the shove; the ground under the front is pressed dark
		footCrack(c, "LeftFoot", 1.4, 3)
		local lane = ArtKit.ground(c, r.Position + fwd * (reach * 0.5 + 0.6))
		furrow(c, lane, fwd, reach - 1, wide * 0.62, 1.4)
		ArtKit.punch(c, at, "skill", c.pal.mid)
	end)
	-- the front shoulders the dust and grit out along both its sides, a step at a time out to the reach
	for k = 1, 3 do
		ArtKit.cue(c, hitAt + 0.06 * k, function()
			local r = ArtKit.root(c)
			if not r then
				return
			end
			local side = dir:Cross(UP)
			local along = r.Position + dir * (1.4 + k * (reach - 1.4) / 3)
			for _, sgn in { -1, 1 } do
				local g = ArtKit.ground(c, along + side * (sgn * wide * 0.36))
				puff(c, g, side * sgn + UP * 0.5 + dir * 0.4, 1, 0.38 + 0.08 * k, 1.2)
				if k ~= 2 then
					grit(c, g, side * (sgn * 0.7) + UP + dir * 0.4, 2, 13, 0.28)
				end
			end
		end)
	end
	-- at its reach the front stops and breaks: cracks across its face, its dust dropped, the grit it swept thrown on
	ArtKit.cue(c, hitAt + 0.24, function()
		local at = from
		if not at then
			return
		end
		local stop = at + dir * math.max(2, reach - 2.9)
		if ArtKit.seen(c, stop) and ArtKit.has("ak_crack") then
			FX.mesh("ak_crack", {
				cf = ArtKit.along(stop - dir * 0.2, -dir),
				size = Vector3.new(wide * 0.6, 0.14, tall * 1.2),
				toSize = Vector3.new(wide * 0.95, 0.14, tall * 1.9),
				color = c.pal.core,
				toColor = shadeOf(c),
				material = MATT,
				t = 0,
				toT = 1,
				fadeAt = 0.4,
				life = 0.34,
				sizeEase = "expo",
			})
		end
		local g = ArtKit.ground(c, stop)
		puff(c, g, dir * 0.4 + UP, 2, 0.6, 0.9)
		grit(c, g, dir + UP * 0.6, 5, 16, 0.3)
	end)
	-- the dust hangs low over the pressed strip a moment longer
	ArtKit.cue(c, hitAt + 0.55, function()
		local r = ArtKit.root(c)
		if r then
			puff(c, ArtKit.ground(c, r.Position + dir * reach * 0.6), UP, 1, 0.7, 0.35)
		end
	end)
end

-- ------------------------------------------------------------------ X: Tiger Rake

-- One finger's groove: a thin dark line with a brass edge, drawn along an arc of radius r round `center` from
-- angle a0 to a1 (radians from `ahead`, toward `across`), a segment at a time the way the hand sweeps.
local function groove(
	c: Ctx,
	center: Vector3,
	ahead: Vector3,
	across: Vector3,
	r: number,
	a0: number,
	a1: number,
	w: number,
	life: number,
	edge: boolean
)
	local segs = 8
	local shade, brass = shadeOf(c), brassOf(c)
	local lift = unit(ahead:Cross(across), UP)
	if lift.Y < 0 then
		lift = -lift
	end
	local function point(a: number): Vector3
		return center + (ahead * math.cos(a) + across * math.sin(a)) * r
	end
	for j = 1, segs do
		local p = point(a0 + (a1 - a0) * (j - 1) / segs)
		local q = point(a0 + (a1 - a0) * j / segs)
		local d = q - p
		-- thickest in the middle of the rake, sharp at both ends
		local k = math.sin(math.pi * (j - 0.5) / segs) ^ 0.7
		local cf = ArtKit.alongX((p + q) / 2, d)
		local len = d.Magnitude * 1.2
		FX.mesh("cylinder", {
			cf = cf,
			size = Vector3.new(len, w * k, w * k),
			toSize = Vector3.new(len, w * k * 0.3, w * k * 0.3),
			color = shade,
			toColor = brass,
			material = MATT,
			t = 0.05,
			toT = 1,
			fadeAt = 0.3,
			life = life,
			delay = (j - 1) * 0.007,
		})
		if edge then
			FX.mesh("cylinder", {
				cf = cf + lift * (w * k * 0.35),
				size = Vector3.new(len, w * k * 0.4, w * k * 0.4),
				toSize = Vector3.new(len, w * k * 0.1, w * k * 0.1),
				color = c.pal.core,
				toColor = brass,
				material = MATT,
				t = 0,
				toT = 1,
				fadeAt = 0.25,
				life = life * 0.75,
				delay = (j - 1) * 0.007,
			})
		end
	end
end

-- One rake of the claw: three parallel grooves torn through the air on an arc across the front (roll tilts the
-- arc so it reads from the camera behind; sgn is the way the hand goes), and under the arc three gouges clawed
-- through the dirt with their dust and grit. (No sheet of air between the grooves: a wide pale band read as a
-- blade's crescent.)
local function rake(c: Ctx, k: number, reach: number)
	local r = ArtKit.root(c)
	if not r then
		return
	end
	local fwd = facing(c)
	local right = fwd:Cross(UP)
	local roll = ({ 0.6, -0.55, 0.1 })[k] or 0
	local pitch = ({ 0.04, 0.1, 0.3 })[k] or 0.1
	local sgn = if k == 2 then -1 else 1
	-- the arc's plane: ahead (tilted up toward the camera) and across (rolled), from the right shoulder's height
	local ahead = unit(fwd + UP * pitch, fwd)
	local across = right * math.cos(roll) + UP * math.sin(roll)
	across = unit(across - ahead * ahead:Dot(across), right)
	local center = r.Position + UP * (0.15 + 0.25 * k) - fwd * 0.6
	if not ArtKit.seen(c, center + fwd * reach * 0.6) then
		return
	end
	local span = 1.0 -- radians each side of straight ahead
	local a0, a1 = span * sgn, -span * sgn
	local radii = { reach * 0.62, reach * 0.74, reach * 0.86 }
	local detail = FX.detail(center, c.mine)
	for f = 1, 3 do
		if f == 2 or detail >= 0.5 then
			groove(c, center, ahead, across, radii[f], a0, a1, 0.55, 0.3 + 0.03 * k, detail >= 0.5)
		end
	end
	-- under the arc: three furrows through the dirt, the way the hand went, and what they tore up
	local sweep = unit(right * -sgn + fwd * (roll * 0.8), -right)
	for f = 1, 3 do
		local g = ArtKit.ground(c, r.Position + fwd * (radii[f] * 0.92) + sweep * ((k - 2) * 0.5))
		gouge(c, g, sweep, reach * 0.85, 0.3, 1.4)
		if f == 2 then
			puff(c, g, sweep * 0.6 + UP, 1, 0.42, 1.2)
			grit(c, g, sweep + UP * 0.9, 3, 13, 0.26)
		end
	end
end

-- Three hits on the server's pulses (0.30, 0.35, 0.40; melee 7 x 7). The rear foot grinds in as the claw swings
-- round behind, the plates follow the hand through its whole sweep, and each pulse is one rake: three grooves torn
-- through the air on a different tilt each time, and three furrows through the dirt under it. The last one kicks
-- the screen. The furrows and their dust stay for about a second.
local function tigerRake(c: Ctx)
	local spec = c.spec
	local reach = if spec.range > 0 then spec.range else 7
	local hand = StyleKit.limb(c, "RightHand")
	local pulses = ArtKit.pulses(spec)

	ArtKit.cue(c, 0.05, function()
		footCrack(c, "RightFoot", 1.1, 2)
	end)
	if hand then
		ArtKit.cue(c, math.max(0, spec.hitAt - 0.18), function()
			if hand.Parent then
				gather(c, hand, 2, 0.15)
			end
		end)
		plates(c, hand, spec.hitAt - 0.1, pulses[#pulses] + 0.08, 1.05, 0.18)
	end
	for k, t in pulses do
		ArtKit.cue(c, t, function()
			rake(c, math.clamp(k, 1, 3), reach)
			local r = ArtKit.root(c)
			if r then
				local at = r.Position + facing(c) * reach * 0.6
				ArtKit.punch(c, at, if k == #pulses then "skill" else "light", c.pal.mid)
			end
		end)
	end
	-- the dust the furrows tore up hangs a moment
	ArtKit.cue(c, pulses[#pulses] + 0.3, function()
		local r = ArtKit.root(c)
		if r then
			puff(c, ArtKit.ground(c, r.Position + facing(c) * reach * 0.7), UP, 2, 0.6, 0.4)
		end
	end)
end

-- ------------------------------------------------------------------ C: Rooted Wall

local ROCKS = { "rock_a", "rock_b", "rock_c" }

-- A self move, the style's biggest (hit on 0.30: whoever stands within riseRadius is shoved out, and the fighter
-- cannot be staggered for superArmor seconds). The stance drops: dust is pressed out from under both feet, a ring
-- on the ground closes in on the stance and the grit round it starts to hop. On the hit the ground rings out: the
-- seal is stamped flat under the feet with its rim at the move's real radius, the ground cracks across it, a low
-- wall of dust runs out to the rim, the weight comes down round the body, and real stones of the ground's own rock
-- lift off it all round the fighter and hang there, turning, for as long as the armour holds. When it ends they
-- drop, clatter and lie; the cracks and the dust take another second to go.
local function rootedWall(c: Ctx)
	local spec = c.spec
	local hitAt = spec.hitAt
	local raw: any = spec.raw
	local radius = if type(raw) == "table" and type(raw.riseRadius) == "number"
		then raw.riseRadius
		else 6
	local armor = if type(raw) == "table" and type(raw.superArmor) == "number"
		then raw.superArmor
		else 0.6

	-- the stance drops
	ArtKit.cue(c, 0.03, function()
		footCrack(c, "LeftFoot", 1.2, 2)
		footCrack(c, "RightFoot", 1.2, 2)
		local r = ArtKit.root(c)
		if not r then
			return
		end
		local g = ArtKit.ground(c, r.Position)
		if dry(g) and ArtKit.seen(c, g.pos) then
			FX.mesh("ring_thin", {
				cf = FX.onGround(g) + g.normal * 0.06,
				size = Vector3.new(radius * 2, 0.06, radius * 2),
				toSize = Vector3.new(2.4, 0.06, 2.4),
				color = g.color:Lerp(BLACK, 0.6),
				material = MATT,
				t = 0.75,
				toT = 0.1,
				life = math.max(0.1, hitAt - 0.05),
				ease = "in",
			})
		end
	end)
	for k = 1, 2 do
		ArtKit.cue(c, 0.08 + 0.09 * k, function()
			local r = ArtKit.root(c)
			if not r then
				return
			end
			local a = math.random() * TAU
			for j = 1, 3 do
				local p = ArtKit.onCircle(r.Position, radius * (0.3 + 0.15 * j), a + j * 2.1)
				grit(c, ArtKit.ground(c, p), UP, 1, 7 + 3 * k, 0.24)
			end
		end)
	end

	-- the ground rings out
	local hung: { { at: Vector3, size: number, g: FX.Ground } } = {}
	ArtKit.cue(c, hitAt, function()
		local r = ArtKit.root(c)
		if not r then
			return
		end
		local g = ArtKit.ground(c, r.Position)
		local feet = g.pos
		local hold = armor + 0.4
		if not ArtKit.seen(c, feet) then
			return
		end
		if dry(g) then
			-- the seal under the feet: its coin 2.7 studs out, its rim at the move's real radius, held for the armour
			local flatCF = FX.onGround(g) + g.normal * 0.18
			FX.mesh("cylinder", {
				cf = ArtKit.alongX(feet + g.normal * 0.1, g.normal),
				size = Vector3.new(0.1, 2.2, 2.2),
				toSize = Vector3.new(0.1, 5.4, 5.4),
				color = milkOf(c),
				toColor = c.pal.mid,
				material = MATT,
				t = 0.55,
				toT = 1,
				fadeAt = armor / hold,
				life = hold,
				sizeEase = "expo",
			})
			FX.mesh("ring", {
				cf = flatCF,
				size = Vector3.new(2.4, 0.06, 2.4),
				toSize = Vector3.new(5.8, 0.06, 5.8),
				color = c.pal.core,
				toColor = brassOf(c),
				material = MATT,
				t = 0,
				toT = 1,
				fadeAt = armor / hold,
				life = hold,
				sizeEase = "expo",
			})
			FX.mesh("ring_thin", {
				cf = flatCF + g.normal * 0.02,
				size = Vector3.new(2.2, 0.06, 2.2),
				toSize = Vector3.new(5.3, 0.06, 5.3),
				color = c.look.neon,
				t = 0.05,
				toT = 1,
				fadeAt = armor / hold,
				life = hold,
				sizeEase = "expo",
			})
			FX.mesh("ring_thin", {
				cf = flatCF,
				size = Vector3.new(3, 0.06, 3),
				toSize = Vector3.new(radius * 2, 0.06, radius * 2),
				color = c.pal.core,
				toColor = brassOf(c),
				material = MATT,
				t = 0,
				toT = 1,
				fadeAt = armor / hold,
				life = hold,
				sizeEase = "expo",
			})
			FX.mesh("ring_thin", {
				cf = flatCF,
				size = Vector3.new(3.3, 0.06, 3.3),
				toSize = Vector3.new(radius * 2.14, 0.06, radius * 2.14),
				color = shadeOf(c),
				material = MATT,
				t = 0.05,
				toT = 1,
				fadeAt = armor / hold,
				life = hold,
				sizeEase = "expo",
			})
			-- the ground cracks across the whole ring: a flash along the cracks, then the cracks left dark
			if ArtKit.has("ak_crack") then
				local yaw = math.random() * TAU
				FX.mesh("ak_crack", {
					cf = FX.onGround(g, yaw) + g.normal * 0.1,
					size = Vector3.new(radius * 0.7, 0.18, radius * 0.7),
					toSize = Vector3.new(radius * 2.1, 0.18, radius * 2.1),
					color = c.pal.core,
					material = MATT,
					t = 0,
					toT = 1,
					fadeAt = 0.3,
					life = 0.22,
					sizeEase = "expo",
				})
				FX.mesh("ak_crack", {
					cf = FX.onGround(g, yaw) + g.normal * 0.08,
					size = Vector3.new(radius * 0.7, 0.16, radius * 0.7),
					toSize = Vector3.new(radius * 2.1, 0.16, radius * 2.1),
					color = g.color:Lerp(BLACK, 0.78),
					material = MATT,
					t = 0,
					toT = 1,
					fadeAt = 0.7,
					life = 2,
					sizeEase = "expo",
				})
			else
				crackMark(c, g, radius * 2.1, 2)
			end
			-- a low wall of dust runs out to the rim
			FX.mesh("shock", {
				cf = FX.onGround(g),
				size = Vector3.new(2.6, 1.9, 2.6),
				toSize = Vector3.new(radius * 2, 1, radius * 2),
				color = dustOf(g),
				toColor = dustOf(g):Lerp(TAN, 0.5),
				material = MATT,
				t = 0.3,
				toT = 1,
				fadeAt = 0.3,
				life = 0.46,
				ease = "expo",
			})
			local n = ArtKit.n(c, 7, feet, 3)
			local a0 = math.random() * TAU
			for j = 1, n do
				local a = a0 + j / n * TAU
				local out = Vector3.new(math.cos(a), 0, math.sin(a))
				puff(c, ArtKit.ground(c, feet + out * radius * 0.55), out + UP * 0.25, 1, 0.5, 1.5)
			end
			-- grit thrown straight up off the seal: it rains back while the stones still hang
			local ring: { Vector3 } = {}
			for j = 1, 6 do
				table.insert(
					ring,
					ArtKit.onCircle(feet, 1.6 + math.random() * 1.6, a0 + j * 1.05) + UP * 0.3
				)
			end
			WaterFX.rocks({
				at = ring,
				dir = UP,
				speed = 30,
				count = ArtKit.n(c, 9, feet, 3),
				size = 0.3,
				spread = 0.35,
				color = g.color,
				material = g.material,
				ignore = c.model,
				rest = 0.9,
			})
			-- the stones: lifted off the ground all round the fighter, held, turning, for the armoured window
			local stones = ArtKit.n(c, 14, feet, 6)
			for j = 1, stones do
				local a = a0 + (j + math.random() * 0.6) / stones * TAU
				local rho = 2.3 + (radius - 3) * ((j * 0.618) % 1)
				local gp = ArtKit.ground(c, feet + Vector3.new(math.cos(a), 0, math.sin(a)) * rho)
				if dry(gp) and math.abs(gp.pos.Y - feet.Y) < 3 then
					local size = 0.45 + 0.55 * ((j * 0.382) % 1)
					local top = gp.pos + UP * (1.3 + 3.4 * ((j * 0.755) % 1))
					local turn =
						CFrame.Angles(math.random() * TAU, math.random() * TAU, math.random() * TAU)
					FX.mesh(ROCKS[j % #ROCKS + 1], {
						cf = CFrame.new(gp.pos - UP * size * 0.4) * turn,
						toCF = CFrame.new(top) * turn * CFrame.Angles(0.5, 0.9, 0.3),
						size = Vector3.new(size, size * 0.8, size * 0.9),
						color = gp.color,
						material = gp.material,
						t = 0,
						toT = 0,
						life = armor,
						ease = "expo",
					})
					table.insert(hung, { at = top, size = size, g = gp })
				end
			end
		end
		ArtKit.punch(c, feet, "heavy", c.pal.mid)
	end)

	-- a little grit trickles off the hanging stones
	ArtKit.cue(c, hitAt + armor * 0.5, function()
		for j, s in hung do
			if j % 3 == 0 then
				WaterFX.rocks({
					at = s.at - UP * s.size * 0.4,
					dir = -UP,
					speed = 2,
					count = 1,
					size = 0.2,
					spread = 1,
					color = s.g.color,
					material = s.g.material,
					ignore = c.model,
					rest = 0.6,
					minor = true,
				})
			end
		end
	end)
	-- the armour ends: the stones drop, clatter and lie
	ArtKit.cue(c, hitAt + armor - 0.016, function()
		for _, s in hung do
			WaterFX.rocks({
				at = s.at,
				dir = -UP,
				speed = 3,
				count = 1,
				size = s.size,
				spread = 0.5,
				color = s.g.color,
				material = s.g.material,
				ignore = c.model,
				rest = 1.1,
			})
		end
	end)
	-- and knock a last breath of dust out of the ground where they land
	ArtKit.cue(c, hitAt + armor + 0.24, function()
		for j, s in hung do
			if j % 3 == 1 then
				puff(c, s.g, UP, 1, 0.34, 0.6)
			end
		end
	end)
end

-- ------------------------------------------------------------------ the hit on the victim

local SIZE: { [string]: number } =
	{ light = 1, finisher = 1.35, skill = 1.5, heavy = 1.7, ultimate = 1.7 }

-- An Iron Palm's blow lands on `victim`: the seal printed on the body face-on to the blow, one blunt ring of dust
-- shoved through it and out the far side, and the dust beaten out of it. Then by move: the Iron Push cracks the
-- guard (a cracked pane in front of the body, its pieces thrown back) and drags the heels; the Tiger Rake leaves
-- three claw lines across the body instead of the seal; the Rooted Wall shoves the feet out from under it. spec is
-- nil on a victim's or an onlooker's screen for a regular hit: the size comes from the hit's tier then.
local function hit(victim: Model, spec: any, p: Vector3, mine: boolean, tier: string, style: string)
	local look = StyleKit.look(style)
	local c: Ctx = {
		model = victim,
		spec = spec,
		dir = FORWARD,
		point = p,
		late = 0,
		mine = mine,
		pal = look.pal,
		style = style,
		tier = look.tier,
		look = look,
	}
	-- the body the player sees (an enemy's server model is only its hitbox)
	local chest = FX.partOf(victim, "UpperTorso")
	if chest then
		p = chest.Position
	end
	if not ArtKit.seen(c, p) then
		return
	end
	local me = Players.LocalPlayer
	local from = FX.rootOf(if mine and me then me.Character else nil)
	local cam = workspace.CurrentCamera
	local away = if from
		then flat(p - from.Position, FORWARD)
		elseif cam then flat(p - cam.CFrame.Position, FORWARD)
		else FORWARD
	local id: string? = if type(spec) == "table" then spec.id else nil
	local s = SIZE[tier] or 1
	local g = FX.ground(p, victim)
	local dust = dustOf(g)

	if id == "tiger_rake" then
		-- three claw lines across the body, on a slant, and the dust they tear off it
		local side = away:Cross(UP)
		local slant = unit(side + UP * (0.5 - math.random()), side)
		local shade = shadeOf(c)
		for f = -1, 1 do
			local mid = p - away * 0.9 + slant:Cross(away) * (f * 0.55)
			FX.mesh("cylinder", {
				cf = ArtKit.alongX(mid, slant),
				size = Vector3.new(1.2, 0.34, 0.34),
				toSize = Vector3.new(3.6, 0.1, 0.1),
				color = c.pal.core,
				toColor = shade,
				material = MATT,
				t = 0,
				toT = 1,
				fadeAt = 0.45,
				life = 0.3,
				ease = "expo",
			})
		end
		dustRing(c, p, slant, 0.6, 1.5, 1.8, 0.24, dust)
		if ArtKit.seen(c, p) then
			FX.emit(ArtKit.along(p, slant), T.dustSoft, {
				count = 1,
				color = dust,
				scale = 0.3,
				speed = 1.4,
			})
		end
		return
	end

	local drive = away
	-- the palm's print: the seal's rim alone, snapping shut on the body (the cast's own seal is already there)
	local face = ArtKit.along(p - drive * 0.95, drive)
	local w = 2.4 * s
	FX.mesh("ring", {
		cf = face,
		size = Vector3.new(w * 1.25, 0.06, w * 1.25),
		toSize = Vector3.new(w * 0.9, 0.06, w * 0.9),
		color = shadeOf(c),
		material = MATT,
		t = 0.05,
		toT = 1,
		fadeAt = 0.5,
		life = 0.2,
		ease = "expo",
	})
	FX.mesh("ring", {
		cf = face * CFrame.new(0, -0.03, 0),
		size = Vector3.new(w * 1.08, 0.06, w * 1.08),
		toSize = Vector3.new(w * 0.78, 0.06, w * 0.78),
		color = c.pal.core,
		toColor = brassOf(c),
		material = MATT,
		t = 0,
		toT = 1,
		fadeAt = 0.5,
		life = 0.2,
		ease = "expo",
	})
	dustRing(c, p - drive * 0.2, drive, 0.7, 1.45 * s, 2.6 * s, 0.26 + 0.05 * s, dust)
	FX.emit(ArtKit.along(p + drive * 0.6, drive), T.dustSoft, {
		count = ArtKit.n(c, if s > 1.2 then 2 else 1, p, 1),
		color = dust,
		scale = 0.28 * s,
		speed = 1.5,
	})

	if id == "iron_push" then
		-- the guard cracks: a pane in front of the body, crazed white then dark, its pieces thrown back past it
		if ArtKit.has("ak_crack") then
			FX.mesh("ak_crack", {
				cf = ArtKit.along(p - drive * 1.2, -drive),
				size = Vector3.new(2.2, 0.14, 2.2),
				toSize = Vector3.new(5, 0.14, 5),
				color = c.pal.core,
				toColor = shadeOf(c),
				material = MATT,
				t = 0,
				toT = 1,
				fadeAt = 0.45,
				life = 0.36,
				sizeEase = "expo",
			})
		end
		WaterFX.chunks({
			at = p - drive * 1.1,
			dir = unit(drive + UP * 0.5, drive),
			speed = 17,
			count = ArtKit.n(c, 6, p, 2),
			size = 0.45,
			spread = 0.8,
			color = c.pal.core:Lerp(c.pal.mid, 0.5),
			ignore = victim,
			rest = 0.4,
		})
		dustRing(c, p, drive, 1, 2.6, 4, 0.36, dust, 0.05)
		if dry(g) then
			furrow(c, g, drive, 3, 1.3, 1.4)
			puff(c, g, drive + UP * 0.3, 2, 0.5, 1.4)
			grit(c, g, drive + UP * 0.6, 3, 14, 0.28)
		end
	elseif id == "rooted_wall" then
		-- shoved out of the ring: the feet go out from under it
		dustRing(c, p - UP * 1.2, drive, 1, 2.4, 3.4, 0.34, dust, 0.03)
		if dry(g) then
			furrow(c, g, drive, 2.6, 1.2, 1.4)
			puff(c, g, drive + UP * 0.4, 2, 0.55, 1.5)
			grit(c, g, drive + UP * 0.8, 3, 15, 0.28)
		end
	elseif tier ~= "light" then
		-- the finisher: driven down into the ground, which cracks under the body
		if dry(g) then
			crackMark(c, g, 3.4, 1.2)
			puff(c, g, drive * 0.5 + UP, 1, 0.45, 1.2)
			grit(c, g, drive * 0.4 + UP, 3, 13, 0.26)
		end
	end
end

-- ------------------------------------------------------------------ the module

local function cast(c: Ctx)
	local spec = c.spec
	if spec.id == "rooted_wall" or spec.kind == "self" then
		rootedWall(c)
	elseif spec.id == "tiger_rake" or spec.hits > 1 then
		tigerRake(c)
	else
		ironPush(c)
	end
end

return { m1 = m1, cast = cast, hit = hit }
