--!strict
-- Vital Strike: the hidden dojo's style (the styles and ranged overhaul, 2026-11-11; docs/styles/vital_strike.md,
-- brief docs/STYLES_RANGED_OVERHAUL.md). Tier 4, Legendary: the top of the styles' ladder, near an Art skill in an
-- anime way. Its drama is precision, not size: needle-thin lines that are very bright and very fast, a beat of
-- stillness, then the burst. White into violet. Everything here is one of five things:
--   * the lance: a hairline of white-hot light off two fingers or a spear hand, in a violet sheath, shot out whole
--     in a frame or two and left hanging as it thins; a thin ring snaps open across its far end (from the camera
--     behind, a circle opening past the fighter's outline);
--   * the point: a small bead of light left on the victim's body where the strike landed, a thin seal ring closing on
--     it, pulsing and fading. Points hang on the body (they ride the body part), and they are remembered;
--   * the meridian: a hairline joining two points on a body. The chain's finisher links the points the chain left;
--     Meridian Lock lights eight down the body, joins them and locks them;
--   * the afterimage: the striking arm left standing in the air where it was, in the style's violet;
--   * the stance answering: a thin ring and four hairlines drawn in under the feet through a wind-up, hairlines of
--     light falling into the fingers.
-- No pressure fronts, no dust, no crescents, no element: those are other styles'. Still a body technique: no columns
-- from the sky, no domes, no creatures, no weapons. White on pale ground and sky has no contrast, so every white
-- hair has its violet sheath and every ring a dark violet band just outside it. Times follow the server
-- (spec.hitAt); hit shapes are drawn at their real size (spec.range, spec.width); everything runs on effect time as
-- the caster's.

local Players = game:GetService("Players")

local Client = script.Parent.Parent
local ArtKit = require(Client.ArtKit)
local FX = require(Client.FX)
local StyleKit = require(Client.StyleKit)
local VolumeFX = require(Client.VolumeFX)

type Ctx = StyleKit.Ctx

local WHITE = Color3.new(1, 1, 1)
local BLACK = Color3.new(0, 0, 0)
local UP = Vector3.yAxis
local FORWARD = Vector3.new(0, 0, -1)
local ONE = Vector3.one
local PLASTIC = Enum.Material.SmoothPlastic
local FLAT = 0.05 -- (the thin ring is a flat piece: its height does nothing)

local HANDS = { "LeftHand", "RightHand" }
local ARMS: { [string]: { string } } = {
	LeftHand = { "LeftUpperArm", "LeftLowerArm", "LeftHand" },
	RightHand = { "RightUpperArm", "RightLowerArm", "RightHand" },
}
-- the hand each skill's clip strikes with (the wind-up gathers on it; the swing itself is read off the body)
local SKILL_HAND: { [string]: string } = {
	point_jab = "RightHand",
	nerve_sweep = "RightHand",
	meridian_lock = "RightHand",
}
-- the beat of stillness between Meridian Lock's strike and its burst (the cast and the hit both keep it)
local STILL = 0.26

-- ------------------------------------------------------------------ small things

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

-- The style's violet (the palette's shadowed end: the pale mid blooms out to white on sand).
local function violet(c: Ctx): Color3
	return c.pal.edge
end

local function pale(c: Ctx): Color3
	return c.pal.mid
end

-- The dark band outside a ring, so it reads on pale ground and sky.
local function ink(c: Ctx): Color3
	return c.pal.edge:Lerp(BLACK, 0.5)
end

-- ------------------------------------------------------------------ pieces

type HairOpts = {
	w: number,
	toW: number?,
	color: Color3,
	toColor: Color3?,
	t: number?,
	toT: number?,
	fadeAt: number?,
	life: number,
	delay: number?,
	material: Enum.Material?,
	on: BasePart?, -- ride this body part
	grow: number?, -- start as this share of its length at `a` and shoot out to `b`
}

-- One straight hair of light from a to b (a kit cylinder: it runs along its X).
local function hair(a: Vector3, b: Vector3, o: HairOpts)
	local d = b - a
	local len = d.Magnitude
	if len < 0.05 then
		return
	end
	local toW = o.toW or o.w
	local full = ArtKit.alongX((a + b) / 2, d)
	local from = full
	local size = Vector3.new(len, o.w, o.w)
	local grow = o.grow
	if grow then
		from = ArtKit.alongX(a + d * (grow / 2), d)
		size = Vector3.new(len * grow, o.w, o.w)
	end
	local on = o.on
	if on then
		from = on.CFrame:ToObjectSpace(from)
		full = on.CFrame:ToObjectSpace(full)
	end
	FX.mesh("cylinder", {
		cf = from,
		toCF = if grow then full else nil,
		follow = on,
		size = size,
		toSize = Vector3.new(len, toW, toW),
		color = o.color,
		toColor = o.toColor,
		material = o.material,
		t = o.t or 0,
		toT = if o.toT == nil then 1 else o.toT,
		fadeAt = o.fadeAt or 0,
		life = o.life,
		delay = o.delay,
		ease = "expo",
	})
end

type LineOpts = { delay: number?, on: BasePart?, grow: number?, keep: number?, soft: boolean? }

-- A line of light from a to b, w thick at birth: a white-hot hair in a violet sheath, thinning as it hangs. keep =
-- the share of its thickness the sheath keeps (default 0.7).
local function line(c: Ctx, a: Vector3, b: Vector3, w: number, life: number, o: LineOpts?)
	if not (ArtKit.seen(c, a) or ArtKit.seen(c, b)) then
		return
	end
	local delay = if o then o.delay else nil
	local on = if o then o.on else nil
	local grow = if o then o.grow else nil
	local keep = if o and o.keep then o.keep else 0.7
	local soft = o ~= nil and o.soft == true
	hair(a, b, {
		w = w * 0.45,
		toW = math.max(0.05, w * 0.14),
		color = WHITE,
		toColor = pale(c),
		t = 0,
		toT = 1,
		fadeAt = 0.6,
		life = life,
		delay = delay,
		on = on,
		grow = grow,
	})
	hair(a, b, {
		w = w,
		toW = w * keep,
		color = violet(c),
		toColor = c.look.neon,
		t = if soft then 0.62 else 0.4,
		toT = 1,
		fadeAt = 0.3,
		life = life * 0.9,
		delay = delay,
		on = on,
		grow = grow,
	})
end

type HaloOpts = {
	at: Vector3,
	axis: Vector3, -- the ring stands across this
	r0: number,
	r1: number,
	life: number,
	delay: number?,
	double: boolean?, -- a second ring just inside it (the heavier bursts)
	on: BasePart?,
	ease: FX.Ease?,
	t0: number?,
	toT: number?,
	fadeAt: number?,
	spin: number?,
	cool: boolean?, -- born violet, not white-hot
}

-- A thin ring of light across `axis`: white-hot, then violet, with its dark band just outside.
local function halo(c: Ctx, o: HaloOpts)
	if not ArtKit.seen(c, o.at) then
		return
	end
	local cf = ArtKit.along(o.at, unit(o.axis, UP))
	local on = o.on
	if on then
		cf = on.CFrame:ToObjectSpace(cf)
	end
	local t0 = o.t0 or 0
	local toT = if o.toT == nil then 1 else o.toT
	-- (the kit's thin flat ring: its band is 8% of its radius, so it stays a hairline at any size)
	local function band(
		k: number,
		color: Color3,
		toColor: Color3?,
		material: Enum.Material?,
		dt: number
	)
		FX.mesh("ring_thin", {
			cf = cf,
			follow = on,
			size = Vector3.new(o.r0 * 2 * k, FLAT, o.r0 * 2 * k),
			toSize = Vector3.new(o.r1 * 2 * k, FLAT, o.r1 * 2 * k),
			color = color,
			toColor = toColor,
			material = material,
			t = math.min(0.9, t0 + dt),
			toT = if dt > 0 then math.max(toT, 0.6) else toT,
			fadeAt = o.fadeAt or 0.4,
			life = o.life,
			delay = o.delay,
			ease = o.ease or "expo",
			spin = o.spin,
		})
	end
	band(1, if o.cool then pale(c) else WHITE, violet(c), nil, 0)
	band(1.1, ink(c), nil, PLASTIC, 0.3)
	if o.double then
		band(0.86, pale(c), violet(c), nil, 0.15)
	end
end

-- The white-hot heart: pure white for a frame or two, then a small violet glow that swells and goes.
local function heart(c: Ctx, at: Vector3, size: number, life: number)
	if not ArtKit.seen(c, at) then
		return
	end
	FX.mesh("ball", {
		cf = CFrame.new(at),
		size = ONE * size,
		toSize = ONE * size * 0.4,
		color = WHITE,
		t = 0,
		toT = 0.1,
		life = 0.05,
	})
	FX.mesh("ball", {
		cf = CFrame.new(at),
		size = ONE * size * 0.5,
		toSize = ONE * size * 1.3,
		color = pale(c),
		toColor = violet(c),
		t = 0.3,
		toT = 1,
		life = life,
		delay = 0.03,
		ease = "out",
	})
	ArtKit.light(at, pale(c), size * 3, 1.6, life * 1.5) -- (dim: a bright one bleaches the sand)
end

-- A star of needles: hairlines shot out from `at` across `axis` (from behind: a burst of thin rays round a point).
local function star(
	c: Ctx,
	at: Vector3,
	axis: Vector3,
	count: number,
	r0: number,
	r1: number,
	w: number,
	life: number,
	delay: number?
)
	if not ArtKit.seen(c, at) then
		return
	end
	local a = unit(axis, FORWARD)
	local u = unit(a:Cross(UP), Vector3.xAxis)
	local v = unit(u:Cross(a), UP)
	local n = ArtKit.n(c, count, at, 4)
	local turn = math.random() * math.pi
	for k = 1, n do
		local ang = (k / n) * math.pi * 2 + turn
		local d = u * math.cos(ang) + v * math.sin(ang)
		local far = r1 * (0.75 + 0.5 * math.random())
		line(c, at + d * r0, at + d * far, w, life * (0.8 + 0.4 * math.random()), {
			delay = delay,
			grow = 0.2,
			keep = 0.4,
		})
	end
end

-- Two hairlines crossing on `at`, face-on across `axis`, for a few frames: the tick of a strike landing.
local function cross(c: Ctx, at: Vector3, axis: Vector3, len: number, w: number, life: number)
	if not ArtKit.seen(c, at) then
		return
	end
	local a = unit(axis, FORWARD)
	local u = unit(a:Cross(UP), Vector3.xAxis)
	for _, d in { unit(u + UP, UP), unit(u - UP, UP) } do
		hair(at - d * (len / 2), at + d * (len / 2), {
			w = w,
			toW = w * 0.2,
			color = WHITE,
			toColor = pale(c),
			life = life,
		})
		hair(at - d * (len * 0.4), at + d * (len * 0.4), {
			w = w * 2.2,
			toW = w,
			color = violet(c),
			t = 0.45,
			life = life * 1.3,
		})
	end
end

-- Motes of light that hang where they are left and wink out (garnish: they give way when budgets fill).
local function motes(c: Ctx, at: Vector3, count: number, spread: number, life: number)
	if not ArtKit.seen(c, at) then
		return
	end
	for _ = 1, ArtKit.n(c, count, at, 1) do
		VolumeFX.puff({
			at = at + VolumeFX.dir(0.1) * spread * math.random(),
			vel = VolumeFX.dir(0.3) * 0.4,
			size = 0.26 * (0.7 + 0.6 * math.random()),
			toSize = 0.08,
			life = life * (0.6 + 0.6 * math.random()),
			colors = { WHITE, pale(c), violet(c) },
			alpha = { 0, 0.05, 0.3, 1 },
			rise = 0.25,
			drag = 3,
			minor = true,
		})
	end
end

-- The lance: the strike drawn on from the fingers, shot out to its full length in a frame or two, white-hot in its
-- violet sheath, then left hanging as it thins.
local function lance(c: Ctx, from: Vector3, dir: Vector3, len: number, w: number, life: number)
	line(c, from, from + dir * len, w, life, { grow = 0.25 })
end

-- The tip of a hand's fingers, and the way the forearm points.
local function tipOf(c: Ctx, hand: BasePart): (Vector3, Vector3)
	local lower =
		StyleKit.limb(c, if hand.Name == "LeftHand" then "LeftLowerArm" else "RightLowerArm")
	local d = if lower then unit(hand.Position - lower.Position, facing(c)) else facing(c)
	return hand.Position + d * 0.35, d
end

-- Where a strike lands: on the aim line `reach` out from the root, at about chest height. The lance runs to it from
-- the fingers wherever the clip holds them (a hand out wide still strikes the target in front): its way and length.
local function landing(c: Ctx, tip: Vector3, reach: number): (Vector3, number)
	local root = ArtKit.root(c)
	local fwd = facing(c)
	local from = if root then root.Position else tip
	local far = Vector3.new(from.X, (tip.Y + from.Y + 0.6) / 2, from.Z) + fwd * reach
	local d = far - tip
	return unit(d, fwd), math.max(1.5, d.Magnitude)
end

-- An afterimage of the striking arm: left standing where it was, in the style's violet, fading.
local function afterimage(c: Ctx, hand: BasePart?, life: number)
	if not hand or hand.Parent == nil or FX.detail(hand.Position, c.mine) < 0.5 then
		return
	end
	local names: { string } = ARMS[hand.Name] or {}
	for _, name in names do
		local p = StyleKit.limb(c, name)
		if p then
			FX.mesh("block", {
				cf = p.CFrame,
				size = p.Size,
				color = pale(c),
				toColor = violet(c),
				t = 0.35,
				toT = 1,
				fadeAt = 0.1,
				life = life,
			})
		end
	end
end

-- What the swing tracker knows: the hand that struck (the fastest against the body), the way it was last going.
type Swing = { hand: BasePart?, dir: Vector3?, speed: number }

-- Both hands' real paths from `from` to `to` (seconds into the cast), drawn only while a hand is striking (fast
-- against the body, so walking draws nothing): a hair in its sheath, w thick.
local function swing(c: Ctx, from: number, to: number, w: number, life: number): Swing
	local st: Swing = { hand = nil, dir = nil, speed = 0 }
	local start = math.max(0, from, math.min(c.late, to - 0.03)) -- (a cast seen late starts from where it is)
	local span = math.max(0.03, to - start)
	ArtKit.cue(c, start, function()
		local root = ArtKit.root(c)
		if not root then
			return
		end
		local parts: { BasePart } = {}
		for _, name in HANDS do
			local p = StyleKit.limb(c, name)
			if p then
				table.insert(parts, p)
			end
		end
		local rel: { Vector3 } = {}
		local drawn: { Vector3 } = {}
		local prevE = -1
		ArtKit.tickAs(c, span + 0.05, function(e)
			if root.Parent == nil or e > span then
				return
			end
			local dt = e - prevE
			local first = prevE < 0
			prevE = e
			for i, part in parts do
				if part.Parent == nil then
					continue
				end
				local cur = part.Position
				local now = root.CFrame:PointToObjectSpace(cur)
				local was = rel[i]
				rel[i] = now
				local a = drawn[i]
				if first or not was or not a or dt < 1e-3 then
					drawn[i] = cur
					continue
				end
				local v = (now - was) / dt
				local speed = v.Magnitude
				if speed < 14 then
					drawn[i] = cur
					continue
				end
				if speed > st.speed then
					st.speed = speed
					st.hand = part
				end
				if st.hand == part then
					st.dir = root.CFrame:VectorToWorldSpace(v.Unit)
				end
				local step = (cur - a).Magnitude
				if step < 0.35 then
					continue
				end
				drawn[i] = cur
				if step < 9 and ArtKit.seen(c, cur) then
					line(c, a, cur, w, life, { soft = true })
				end
			end
		end)
	end)
	return st
end

-- The hand that strikes: the one the tracker saw, else the one furthest out in front.
local function striker(c: Ctx, st: Swing?): BasePart?
	local seen = if st then st.hand else nil
	if seen and seen.Parent then
		return seen
	end
	local root = ArtKit.root(c)
	local best: BasePart? = nil
	local bestZ = math.huge
	for _, name in HANDS do
		local p = StyleKit.limb(c, name)
		if p then
			local z = if root then root.CFrame:PointToObjectSpace(p.Position).Z else 0
			if z < bestZ then
				best = p
				bestZ = z
			end
		end
	end
	return best
end

-- ------------------------------------------------------------------ the points on a body

-- A pressure point: where it sits on a body part (in the part's space, its +Y out of the body), and when it goes.
type Mark = { part: BasePart, cf: CFrame, ends: number }
-- A spot on a body: the part, and where on the face turned to the attacker (-1 to 1 across it and up it).
type Spot = { name: string, x: number, y: number }

local marked: { [Model]: { Mark } } = {}
local lastBurst = -1 -- effect time of the last Meridian Lock burst off a body

local function prune()
	local now = FX.now()
	for model, list in marked do
		for i = #list, 1, -1 do
			if list[i].ends <= now or list[i].part.Parent == nil then
				table.remove(list, i)
			end
		end
		if #list == 0 or model.Parent == nil then
			marked[model] = nil
		end
	end
end

local function worldOf(m: Mark): Vector3
	return (m.part.CFrame * m.cf).Position
end

-- The body the player sees. A fighter's own model has its body parts; an enemy's server model is only its hitbox
-- (one root part), and the body the player sees is a separate model EnemyController draws in the effects folder,
-- standing on it. It has no accessor, so it is found by where it stands. A body that is not human (a creature, a
-- training post) has no such model: its points go on its root (BOX below).
local function bodyOf(victim: Model): Model
	if victim:FindFirstChild("UpperTorso") then
		return victim
	end
	local known = FX.bodyOf(victim) -- (the lead, 2026-11-12: EnemyController registers each enemy's drawn body)
	if known ~= victim then
		return known
	end
	local root = FX.rootOf(victim)
	if not root then
		return victim
	end
	local best: Model? = nil
	local bestD = 4
	for _, m in FX.folder():GetChildren() do
		if m:IsA("Model") and m:FindFirstChild("UpperTorso") then
			local r = FX.rootOf(m)
			local d = if r then (r.Position - root.Position).Magnitude else math.huge
			if d < bestD then
				best, bestD = m, d
			end
		end
	end
	return best or victim
end

-- Where each named spot sits on a body with no such part: across and up its root's box (-1 to 1).
local BOX: { [string]: Vector2 } = {
	Head = Vector2.new(0, 0.85),
	UpperTorso = Vector2.new(0, 0.35),
	LowerTorso = Vector2.new(0, 0),
	LeftUpperArm = Vector2.new(-0.9, 0.4),
	RightUpperArm = Vector2.new(0.9, 0.4),
	LeftUpperLeg = Vector2.new(-0.45, -0.4),
	RightUpperLeg = Vector2.new(0.45, -0.4),
	LeftLowerLeg = Vector2.new(-0.45, -0.75),
	RightLowerLeg = Vector2.new(0.45, -0.75),
}

-- Where a spot is on `victim` now: the body part (the root for a body without that part) and the point on its
-- surface turned toward the attacker, in the part's space.
local function spotOn(victim: Model, toward: Vector3, s: Spot): (BasePart?, CFrame)
	local part = FX.partOf(victim, s.name)
	local x, y = s.x, s.y
	if not part then
		part = FX.rootOf(victim)
		local box = BOX[s.name]
		if box then
			x, y = box.X + s.x * 0.3, box.Y + s.y * 0.2
		end
	end
	if not part then
		return nil, CFrame.new()
	end
	local size = part.Size
	local out = flat(part.CFrame:VectorToObjectSpace(toward), FORWARD)
	local side = out:Cross(UP)
	local half = math.abs(out.X) * size.X / 2 + math.abs(out.Z) * size.Z / 2
	local halfSide = math.abs(side.X) * size.X / 2 + math.abs(side.Z) * size.Z / 2
	local p = out * (half + 0.12) + side * (x * halfSide) + UP * (y * size.Y / 2)
	return part, ArtKit.along(p, out)
end

-- A ring opening off a point (its pulse), riding the body.
local function pulse(c: Ctx, m: Mark, r0: number, r1: number, life: number)
	if m.part.Parent == nil or not ArtKit.seen(c, m.part.Position) then
		return
	end
	FX.mesh("ring", {
		follow = m.part,
		cf = m.cf,
		size = Vector3.new(r0 * 2, 0.12, r0 * 2),
		toSize = Vector3.new(r1 * 2, 0.07, r1 * 2),
		color = WHITE,
		toColor = violet(c),
		t = 0.1,
		toT = 1,
		life = life,
		ease = "out",
	})
end

-- Leave a point on `victim`: a bead that lights white and settles to violet in a soft glow, a thin seal ring that
-- closes on it and stays, turning. It rides the body part for `life` seconds. size = the bead, studs across.
local function place(
	c: Ctx,
	victim: Model,
	toward: Vector3,
	s: Spot,
	size: number,
	life: number,
	delay: number?
): Mark?
	local part, cf = spotOn(victim, toward, s)
	if not part then
		return nil
	end
	local d = delay or 0
	local m: Mark = { part = part, cf = cf, ends = FX.now() + d + life }
	local list = marked[victim]
	if not list then
		list = {}
		marked[victim] = list
	end
	table.insert(list, m)
	if #list > 12 then
		table.remove(list, 1)
	end
	-- (forget it when it is gone, so a body that leaves is not held on to)
	FX.after(d + life + 0.3, prune)
	if not ArtKit.seen(c, part.Position) then
		return m
	end
	local ring = "ring" -- (the wider flat ring: a seal this small must not thin to nothing)
	-- it lights
	FX.mesh("ball", {
		follow = part,
		cf = cf,
		size = ONE * size * 1.6,
		toSize = ONE * size,
		color = WHITE,
		toColor = pale(c),
		t = 0,
		toT = 0.1,
		life = 0.12,
		delay = d,
		ease = "out",
	})
	-- the bead, and the glow round it
	FX.mesh("ball", {
		follow = part,
		cf = cf,
		size = ONE * size,
		toSize = ONE * size * 0.6,
		color = pale(c),
		toColor = violet(c),
		t = 0.05,
		toT = 1,
		fadeAt = 0.75,
		life = life,
		delay = d + 0.1,
	})
	FX.mesh("ball", {
		follow = part,
		cf = cf,
		size = ONE * size * 2.3,
		toSize = ONE * size * 1.7,
		color = violet(c),
		t = 0.6,
		toT = 1,
		fadeAt = 0.6,
		life = life,
		delay = d,
	})
	-- the seal: closes on the point, then stays
	FX.mesh("ring_thin", {
		follow = part,
		cf = cf,
		size = Vector3.new(size * 6, 0.12, size * 6),
		toSize = Vector3.new(size * 2.6, 0.1, size * 2.6),
		color = WHITE,
		toColor = pale(c),
		t = 0.2,
		toT = 0.05,
		life = 0.15,
		delay = d,
		ease = "in",
	})
	FX.mesh(ring, {
		follow = part,
		cf = cf,
		size = Vector3.new(size * 2.6, 0.1, size * 2.6),
		toSize = Vector3.new(size * 2.3, 0.08, size * 2.3),
		color = pale(c),
		toColor = violet(c),
		t = 0.05,
		toT = 1,
		fadeAt = 0.7,
		life = math.max(0.1, life - 0.15),
		delay = d + 0.15,
		spin = 2,
	})
	return m
end

-- A meridian: a hairline joining two points, riding the first one's body part.
local function link(c: Ctx, a: Mark, b: Mark, w: number, life: number, delay: number?)
	if a.part.Parent == nil or b.part.Parent == nil then
		return
	end
	line(c, worldOf(a), worldOf(b), w, life, { on = a.part, delay = delay, grow = 0.15 })
end

-- ------------------------------------------------------------------ the regular chain

-- Four straight strikes off the fingers. Each: the hand's hairline through the swing, and on the hit frame a
-- white-hot bead at the fingertips, the lance drawn on from them and a thin ring snapping open across its far end.
-- The finisher is one step bigger: afterimages of the arm, a longer lance, a second ring and a small star of needles.
local function m1(c: Ctx)
	local spec = c.spec
	local fin = spec.finisher
	local hitAt = spec.hitAt
	local s = if fin then 1.4 else 1
	local st = swing(c, hitAt - 0.12, hitAt + 0.04, 0.62 * s, 0.14 + 0.05 * s)
	if fin then
		ArtKit.cue(c, math.max(0, hitAt - 0.06), function()
			afterimage(c, striker(c, st), 0.22)
		end)
	end

	ArtKit.cue(c, hitAt, function()
		local hand = striker(c, st)
		if not hand then
			return
		end
		local tip = tipOf(c, hand)
		local reach = if spec.range > 0 then spec.range else 6
		local d, len = landing(c, tip, math.min(reach, if fin then 6 else 4.6))
		heart(c, tip, 0.8 * s, 0.14)
		lance(c, tip, d, len, 0.62 * s, 0.2 + 0.1 * (s - 1))
		halo(c, { at = tip + d * len, axis = d, r0 = 0.2, r1 = 1.6 * s, life = 0.22 })
		if fin then
			afterimage(c, hand, 0.28)
			halo(c, {
				at = tip + d * (len * 0.5),
				axis = d,
				r0 = 0.2,
				r1 = 1.1,
				life = 0.2,
				delay = 0.03,
				cool = true,
			})
			star(c, tip + d * len, d, 6, 0.5, 2.3, 0.3, 0.24, 0.04)
			ArtKit.punch(c, tip, "light", nil)
		end
	end)
end

-- ------------------------------------------------------------------ the wind-up (every skill)

-- Hairlines of light falling into `part` from all round, for `life` seconds.
local function gather(c: Ctx, part: BasePart, life: number, per: number, r: number)
	ArtKit.every(c, life, 0.04, function()
		if part.Parent == nil or not ArtKit.seen(c, part.Position) then
			return
		end
		for _ = 1, per do
			local d = VolumeFX.dir(0)
			FX.mesh("cylinder", {
				follow = part,
				cf = ArtKit.alongX(d * r, d),
				toCF = ArtKit.alongX(d * 0.4, d),
				size = Vector3.new(1.5, 0.14, 0.14),
				toSize = Vector3.new(0.4, 0.07, 0.07),
				color = violet(c),
				toColor = WHITE,
				t = 0.5,
				toT = 0,
				life = 0.11 + math.random() * 0.06,
				ease = "in",
			})
		end
	end)
end

-- The stance answers: a thin ring drawn in under the feet and four hairlines running in to them.
local function reticle(c: Ctx, r0: number, r1: number, life: number)
	local root = ArtKit.root(c)
	if not root then
		return
	end
	local g = ArtKit.ground(c, root.Position)
	if not g.hit or not ArtKit.seen(c, g.pos) then
		return
	end
	local at = g.pos + g.normal * 0.14
	halo(c, {
		at = at,
		axis = g.normal,
		r0 = r0,
		r1 = r1,
		life = life,
		ease = "in",
		t0 = 0.55,
		toT = 0,
		fadeAt = 0,
		cool = true,
	})
	local fwd = facing(c)
	local right = fwd:Cross(UP)
	for _, d in { fwd, -fwd, right, -right } do
		FX.mesh("cylinder", {
			cf = ArtKit.alongX(at + d * (r0 - 0.9), d),
			toCF = ArtKit.alongX(at + d * (r1 + 0.5), d),
			size = Vector3.new(1.8, 0.14, 0.14),
			toSize = Vector3.new(1, 0.1, 0.1),
			color = violet(c),
			toColor = WHITE,
			t = 0.55,
			toT = 0,
			life = life,
			ease = "in",
		})
	end
end

-- The striking arm lights from the shoulder down to the hand through the wind-up (its own meridian).
local function armLights(c: Ctx, handName: string, seconds: number)
	local names: { string } = ARMS[handName] or {}
	for i, name in names do
		local wait = seconds * 0.22 * (i - 1)
		ArtKit.cue(c, math.max(wait, math.min(c.late, seconds)), function()
			local p = StyleKit.limb(c, name)
			if p and ArtKit.seen(c, p.Position) then
				FX.mesh("block", {
					follow = p,
					cf = CFrame.new(),
					size = p.Size * 1.12,
					color = violet(c),
					toColor = pale(c),
					t = 0.85,
					toT = 0.3,
					life = math.max(0.05, seconds - wait),
					ease = "in",
				})
			end
		end)
	end
end

-- The wind-up every skill shares: the body charges, light falls into the fingers and a bead grows on them, the
-- stance draws its ring in. k = how hard (Meridian Lock is one step up).
local function windup(c: Ctx, handName: string, k: number)
	local hitAt = c.spec.hitAt
	ArtKit.charge(c, { color = violet(c), seconds = hitAt, strength = 0.5 + 0.3 * k })
	ArtKit.cue(c, math.min(c.late, hitAt), function()
		local wind = math.max(0.08, hitAt - c.late)
		reticle(c, 4.5 + 2.5 * k, 1.3, wind)
		local hand = StyleKit.limb(c, handName)
		if not hand or not ArtKit.seen(c, hand.Position) then
			return
		end
		gather(c, hand, wind - 0.03, if k > 0.5 then 2 else 1, 2.6 + k)
		FX.mesh("ball", {
			follow = hand,
			cf = CFrame.new(0, -0.3, 0),
			size = ONE * 0.25,
			toSize = ONE * (0.7 + 0.4 * k),
			color = pale(c),
			toColor = WHITE,
			t = 0.3,
			toT = 0,
			life = wind,
			ease = "in",
		})
		FX.mesh("ball", {
			follow = hand,
			cf = CFrame.new(0, -0.3, 0),
			size = ONE * 0.5,
			toSize = ONE * (1.5 + 0.8 * k),
			color = violet(c),
			t = 0.8,
			toT = 0.5,
			life = wind,
			ease = "in",
		})
	end)
end

-- ------------------------------------------------------------------ Z: Point Jab

-- One two-finger jab that breaks a guard and slows the target's cooldowns (melee 7 x 5, hit on 0.30). The wind-up;
-- afterimages of the arm; on the hit a white-hot heart at the fingertips, the lance out to the move's reach and three
-- thin rings snapping open along it one after another; the pose is held, and after the hand has passed the far end
-- of the line bursts: a star of needles and a ring, motes hanging along the line.
local function pointJab(c: Ctx)
	local spec = c.spec
	local hitAt = spec.hitAt
	local reach = if spec.range > 0 then spec.range else 7
	windup(c, SKILL_HAND.point_jab, 0)
	local st = swing(c, hitAt - 0.13, hitAt + 0.05, 0.7, 0.22)
	for _, back in { 0.075, 0.04 } do
		ArtKit.cue(c, math.max(0, hitAt - back), function()
			afterimage(c, striker(c, st), 0.24)
		end)
	end

	local from: Vector3? = nil
	local way = FORWARD
	local span = reach
	ArtKit.cue(c, hitAt, function()
		local hand = striker(c, st)
		if not hand then
			return
		end
		local tip = tipOf(c, hand)
		local d, len = landing(c, tip, reach)
		from, way, span = tip, d, len
		heart(c, tip, 1.5, 0.2)
		afterimage(c, hand, 0.34)
		lance(c, tip, d, len, 0.95, 0.5)
		for k, share in { 0.35, 0.68, 1 } do
			halo(c, {
				at = tip + d * (len * share),
				axis = d,
				r0 = 0.2,
				r1 = 0.9 + 0.75 * k,
				life = 0.24,
				delay = 0.025 * (k - 1),
				cool = k < 3,
			})
		end
		ArtKit.punch(c, tip, "skill", pale(c))
	end)

	-- the delayed burst, after the hand has passed
	ArtKit.cue(c, hitAt + 0.2, function()
		local a = from
		if not a then
			return
		end
		local far = a + way * span
		heart(c, far, 1.6, 0.24)
		star(c, far, way, 8, 0.6, 4, 0.36, 0.3)
		halo(c, { at = far, axis = way, r0 = 0.4, r1 = 3.6, life = 0.34, double = true })
		ArtKit.punch(c, far, "skill", pale(c))
		for k = 1, 4 do
			motes(c, a + way * (span * k / 4), 2, 0.7, 2.2)
		end
	end)
end

-- ------------------------------------------------------------------ X: Nerve Sweep

-- A low sweeping strike across the whole front (melee 8 x 8, hit on 0.30; it slows). The wind-up; on the hit a hairline
-- is swept low across the front at the move's real width, the way the hand really went, and a row of needles of light
-- stabs down into the ground along it one after another and stands there; after a beat every needle answers with a
-- ring at its foot; they stand for about two seconds and go out in turn.
local function nerveSweep(c: Ctx)
	local spec = c.spec
	local hitAt = spec.hitAt
	local reach = if spec.range > 0 then spec.range else 8
	local width = if spec.width > 0 then spec.width else 8
	windup(c, SKILL_HAND.nerve_sweep, 0.3)
	local st = swing(c, hitAt - 0.15, hitAt + 0.08, 0.7, 0.26)
	for _, back in { 0.09, 0.05, 0.01 } do
		ArtKit.cue(c, math.max(0, hitAt - back), function()
			afterimage(c, striker(c, st), 0.26)
		end)
	end

	type Needle = { foot: Vector3, top: Vector3 }
	local row: { Needle } = {}
	ArtKit.cue(c, hitAt, function()
		local root = ArtKit.root(c)
		if not root then
			return
		end
		local fwd = facing(c)
		local right = fwd:Cross(UP)
		-- the way the hand swept: left to right, or right to left
		local v = st.dir
		local sign = if v and v:Dot(right) < 0 then -1 else 1
		local hand = striker(c, st)
		if hand then
			heart(c, (tipOf(c, hand)), 1.3, 0.2)
			afterimage(c, hand, 0.34)
		end
		-- the arc: across the front at three quarters of the reach, as wide as the hit really is
		local r = reach * 0.75
		local half = math.atan2(width / 2, r * 0.8)
		local n = 7
		local feet = root.Position - UP * 2.4
		local prev: Vector3? = nil
		for k = 0, n - 1 do
			local a = (k / (n - 1) * 2 - 1) * half * sign
			local out = fwd * math.cos(a) + right * math.sin(a)
			local g = ArtKit.ground(c, root.Position + out * r)
			local foot = if g.hit and math.abs(g.pos.Y - feet.Y) < 4 then g.pos else feet + out * r
			local low = foot + UP * 1.1
			local wait = 0.012 * k
			local was = prev
			if was and ArtKit.seen(c, low) then
				-- the sweep itself, a hairline at knee height drawn the way the hand went
				hair(was, low, {
					w = 0.34,
					toW = 0.08,
					color = WHITE,
					toColor = pale(c),
					fadeAt = 0.5,
					life = 0.4,
					delay = wait,
					grow = 0.2,
				})
				hair(was, low, {
					w = 0.8,
					toW = 0.5,
					color = violet(c),
					toColor = c.look.neon,
					t = 0.4,
					fadeAt = 0.3,
					life = 0.36,
					delay = wait,
					grow = 0.2,
				})
			end
			prev = low
			if ArtKit.seen(c, foot) then
				-- a needle stabs down into the ground on the line and stands there
				local tall = 4.4 + 0.7 * math.sin(k * 2.1)
				local top = foot + UP * tall
				local stand = 1.7 + 0.09 * k
				table.insert(row, { foot = foot, top = top })
				FX.mesh("cylinder", {
					cf = ArtKit.alongX(foot + UP * (tall * 0.5 + 3.2), UP),
					toCF = ArtKit.alongX(foot + UP * (tall * 0.5), UP),
					size = Vector3.new(tall, 0.22, 0.22),
					toSize = Vector3.new(tall, 0.1, 0.1),
					color = WHITE,
					toColor = pale(c),
					t = 0,
					toT = 1,
					fadeAt = 0.8,
					life = stand,
					delay = wait,
					ease = "expo",
				})
				FX.mesh("cylinder", {
					cf = ArtKit.alongX(foot + UP * (tall * 0.5 + 3.2), UP),
					toCF = ArtKit.alongX(foot + UP * (tall * 0.5), UP),
					size = Vector3.new(tall, 0.5, 0.5),
					toSize = Vector3.new(tall, 0.26, 0.26),
					color = violet(c),
					toColor = c.look.neon,
					t = 0.45,
					toT = 1,
					fadeAt = 0.7,
					life = stand,
					delay = wait,
					ease = "expo",
				})
				halo(c, {
					at = foot + g.normal * 0.15,
					axis = g.normal,
					r0 = 0.15,
					r1 = 1.1,
					life = 0.22,
					delay = wait + 0.05,
				})
			end
		end
		-- the thin fast shockwave: a ring racing out low across the ground from the stance
		local g0 = ArtKit.ground(c, root.Position)
		halo(c, {
			at = (if g0.hit then g0.pos else feet) + UP * 0.3,
			axis = UP,
			r0 = 1,
			r1 = reach + 1,
			life = 0.3,
		})
		ArtKit.punch(c, root.Position + fwd * 3, "skill", pale(c))
	end)

	-- the delayed burst: every needle answers, in the order they landed
	ArtKit.cue(c, hitAt + 0.22, function()
		for k, nd in row do
			local wait = 0.014 * (k - 1)
			halo(
				c,
				{ at = nd.foot + UP * 0.2, axis = UP, r0 = 0.2, r1 = 1.9, life = 0.3, delay = wait }
			)
			FX.mesh("ball", {
				cf = CFrame.new(nd.top),
				size = ONE * 0.9,
				toSize = ONE * 0.3,
				color = WHITE,
				toColor = violet(c),
				t = 0,
				toT = 1,
				life = 0.2,
				delay = wait,
			})
		end
		local mid = row[math.ceil(#row / 2)]
		if mid then
			ArtKit.punch(c, mid.foot, "skill", pale(c))
		end
	end)
	-- they go out one after another
	ArtKit.cue(c, hitAt + 1.2, function()
		for _, nd in row do
			motes(c, nd.foot:Lerp(nd.top, 0.6), 2, 0.8, 1.6)
		end
	end)
end

-- ------------------------------------------------------------------ C: Meridian Lock

-- The style's biggest move (melee 7 x 6, hit on 0.30, a 1 s stun): one step up. The wind-up at full strength, the
-- striking arm lighting from the shoulder to the fingers; three afterimages of the arm; on the hit a white-hot
-- heart, the lance out to the reach and four thin rings along it. Then nothing moves for a quarter of a second: the
-- pose is held and the hairline hangs. Then the burst at the far end of the line, after the hand has passed: two
-- stars of needles, a fat ring and a thin one, a hairline standing through the point, cracks of violet light opening
-- in the ground under it; the cracks and the motes stay about two and a half seconds. What it does to a body it
-- hits is drawn by `hit` (the points, the meridians, the lock).
local function meridianLock(c: Ctx)
	local spec = c.spec
	local hitAt = spec.hitAt
	local reach = if spec.range > 0 then spec.range else 7
	windup(c, SKILL_HAND.meridian_lock, 1)
	armLights(c, SKILL_HAND.meridian_lock, hitAt)
	local st = swing(c, hitAt - 0.13, hitAt + 0.05, 0.75, 0.3)
	for _, back in { 0.09, 0.06, 0.03 } do
		ArtKit.cue(c, math.max(0, hitAt - back), function()
			afterimage(c, striker(c, st), 0.3)
		end)
	end

	local from: Vector3? = nil
	local way = FORWARD
	local span = reach
	ArtKit.cue(c, hitAt, function()
		local hand = striker(c, st)
		if not hand then
			return
		end
		local tip = tipOf(c, hand)
		local d, len = landing(c, tip, reach)
		from, way, span = tip, d, len
		heart(c, tip, 2, 0.24)
		afterimage(c, hand, STILL + 0.2)
		lance(c, tip, d, len, 1.15, STILL + 0.3)
		for k, share in { 0.25, 0.5, 0.75, 1 } do
			halo(c, {
				at = tip + d * (len * share),
				axis = d,
				r0 = 0.2,
				r1 = 0.8 + 0.7 * k,
				life = 0.26,
				delay = 0.02 * (k - 1),
				cool = k < 4,
			})
		end
		ArtKit.punch(c, tip, "skill", pale(c))
	end)

	-- the burst, after the beat of stillness
	ArtKit.cue(c, hitAt + STILL, function()
		local a = from
		if not a then
			return
		end
		local far = a + way * span
		heart(c, far, 2.6, 0.3)
		star(c, far, way, 12, 0.8, 6.5, 0.42, 0.36)
		star(c, far, way, 6, 0.5, 3.2, 0.3, 0.28, 0.05)
		halo(c, { at = far, axis = way, r0 = 0.5, r1 = 5.5, life = 0.4, double = true })
		halo(
			c,
			{ at = far, axis = way, r0 = 0.3, r1 = 3.2, life = 0.34, delay = 0.06, cool = true }
		)
		local g = ArtKit.ground(c, far)
		if g.hit and math.abs(g.pos.Y - far.Y) < 8 then
			-- a hairline standing through the point, body height and a little (not a column)
			line(c, g.pos, g.pos + UP * 6.5, 0.6, 0.5, { grow = 0.2, keep = 0.4 })
			halo(c, { at = g.pos + g.normal * 0.2, axis = g.normal, r0 = 0.5, r1 = 5, life = 0.4 })
			if ArtKit.has("ak_crack") and ArtKit.seen(c, g.pos) then
				FX.mesh("ak_crack", {
					cf = FX.onGround(g, math.random() * 6.28) + g.normal * 0.06,
					size = Vector3.new(2.5, 0.12, 2.5),
					toSize = Vector3.new(8, 0.12, 8),
					color = pale(c),
					toColor = violet(c),
					t = 0,
					toT = 1,
					fadeAt = 0.5,
					life = 2.6,
					sizeEase = "expo",
				})
			end
		end
		ArtKit.punch(c, far, "heavy", pale(c))
		for k = 1, 5 do
			motes(c, a + way * (span * k / 5), 2, 0.9, 2.6)
		end
		motes(c, far, 6, 2.4, 2.6)
	end)
end

-- ------------------------------------------------------------------ the hit on the victim

-- where the chain's four strikes leave their points: left of the chest, right of the chest, the belly, the brow
local CHAIN_SPOTS: { Spot } = {
	{ name = "UpperTorso", x = -0.5, y = 0.45 },
	{ name = "UpperTorso", x = 0.5, y = 0.45 },
	{ name = "LowerTorso", x = 0, y = 0 },
	{ name = "Head", x = 0, y = 0.1 },
}
local HEART: Spot = { name = "UpperTorso", x = 0, y = 0.1 }
local HIPS: Spot = { name = "LowerTorso", x = 0, y = -0.2 }
local LEGS: { { Spot } } = {
	{ { name = "LeftUpperLeg", x = 0, y = 0.2 }, { name = "LeftLowerLeg", x = 0, y = 0 } },
	{ { name = "RightUpperLeg", x = 0, y = 0.2 }, { name = "RightLowerLeg", x = 0, y = 0 } },
}
-- Meridian Lock's eight points, top to bottom, and the lines that join them down the body
local MERIDIAN: { Spot } = {
	{ name = "Head", x = 0, y = 0.15 },
	{ name = "UpperTorso", x = 0, y = 0.7 },
	{ name = "UpperTorso", x = 0, y = -0.2 },
	{ name = "LowerTorso", x = 0, y = 0 },
	{ name = "LeftUpperArm", x = 0, y = 0.3 },
	{ name = "RightUpperArm", x = 0, y = 0.3 },
	{ name = "LeftUpperLeg", x = 0, y = 0 },
	{ name = "RightUpperLeg", x = 0, y = 0 },
}
local JOINS = { { 1, 2 }, { 2, 3 }, { 3, 4 }, { 2, 5 }, { 2, 6 }, { 4, 7 }, { 4, 8 } }

-- A regular strike lands: a point left on the body (the chain walks them across the chest, down to the belly and up
-- to the brow), a ring snapping open face-on and the tick's two hairlines. The finisher joins every point the body
-- carries with meridians, and after a beat they all answer at once.
local function strike(c: Ctx, victim: Model, toward: Vector3, spec: any, tier: string)
	local fin = tier == "finisher"
	local skill = not fin and tier ~= "light"
	local list = marked[victim]
	local index = if type(spec) == "table" and type(spec.index) == "number"
		then spec.index
		else (if list then #list else 0) % 3 + 1
	local s: Spot = if skill
		then HEART
		elseif fin then CHAIN_SPOTS[4]
		else CHAIN_SPOTS[math.clamp(index, 1, 3)]
	local size = if skill then 0.7 elseif fin then 0.65 else 0.5
	local m = place(c, victim, toward, s, size, if fin then 2.2 else 2.8)
	if not m then
		return
	end
	local at = worldOf(m)
	halo(c, {
		at = at + toward * 0.15,
		axis = toward,
		r0 = 0.2,
		r1 = if skill then 2.2 elseif fin then 1.9 else 1.35,
		life = 0.2,
	})
	cross(c, at + toward * 0.1, toward, if fin or skill then 2.8 else 1.8, 0.16, 0.09)
	for k = 1, 3 do
		ArtKit.cue(c, 0.55 * k, function()
			pulse(c, m, size * 0.9, size * 2.8, 0.4)
		end)
	end
	if not fin then
		return
	end
	-- the finisher links the points
	local points = marked[victim] or {}
	local first = math.max(1, #points - 5)
	for i = first + 1, #points do
		link(c, points[i - 1], points[i], 0.38, 0.9, 0.03 * (i - first))
	end
	ArtKit.cue(c, 0.18, function()
		for i = first, #points do
			local k = points[i]
			if k then
				pulse(c, k, 0.3, 1.6, 0.3)
			end
		end
		if m.part.Parent then
			motes(c, worldOf(m), 4, 1.6, 1.8)
		end
	end)
end

-- Point Jab lands: the lance goes on through and out of the back; the guard breaks (two long hairlines crossing on
-- the point, a wide ring thrown open); and one big point is left on the heart inside a seal that closes round it and
-- stays, turning, for as long as the target's cooldowns are slowed, its pulses coming slower and slower.
local function sealed(c: Ctx, victim: Model, toward: Vector3, spec: any)
	local raw = if type(spec) == "table" then spec.raw else nil
	local slow = if type(raw) == "table" and type(raw.slowSeconds) == "number"
		then math.clamp(raw.slowSeconds, 1.5, 4)
		else 3
	local m = place(c, victim, toward, HEART, 0.8, slow)
	if not m then
		return
	end
	local at = worldOf(m)
	line(c, at, at - toward * 3.4, 0.5, 0.3, { grow = 0.2 })
	halo(c, {
		at = at - toward * 1.4,
		axis = toward,
		r0 = 0.2,
		r1 = 1.7,
		life = 0.26,
		delay = 0.03,
		cool = true,
	})
	cross(c, at + toward * 0.2, toward, 5.2, 0.26, 0.14)
	halo(
		c,
		{ at = at + toward * 0.2, axis = toward, r0 = 0.3, r1 = 2.6, life = 0.28, double = true }
	)
	heart(c, at + toward * 0.3, 1.5, 0.2)
	-- the seal
	halo(c, {
		at = at,
		axis = toward,
		on = m.part,
		r0 = 3,
		r1 = 1.25,
		life = 0.22,
		ease = "in",
		t0 = 0.3,
		toT = 0,
		fadeAt = 0,
	})
	halo(c, {
		at = at,
		axis = toward,
		on = m.part,
		r0 = 1.25,
		r1 = 1.1,
		life = slow - 0.22,
		delay = 0.22,
		t0 = 0,
		fadeAt = 0.75,
		spin = 1.2,
		cool = true,
	})
	for _, t in { 0.5, 1.2, 2.1, 3.2 } do
		if t < slow - 0.3 then
			ArtKit.cue(c, t, function()
				pulse(c, m, 0.7, 2.1, 0.5)
			end)
		end
	end
	motes(c, at, 4, 1.2, slow * 0.8)
end

-- Nerve Sweep lands: a hairline across the knees, points on the hips, both thighs and both shins joined down each
-- leg, and a thin ring closing round the feet that rides with the body while it is slowed.
local function nerves(c: Ctx, victim: Model, toward: Vector3)
	local life = 2.6
	local hips = place(c, victim, toward, HIPS, 0.5, life)
	if not hips then
		return
	end
	local at = worldOf(hips)
	local side = toward:Cross(UP)
	line(c, at - side * 2.8 - UP * 1.1, at + side * 2.8 - UP * 1.1, 0.5, 0.28, { grow = 0.2 })
	halo(c, { at = at - UP * 1.1 + toward * 0.3, axis = toward, r0 = 0.2, r1 = 1.9, life = 0.22 })
	for _, leg in LEGS do
		local thigh = place(c, victim, toward, leg[1], 0.46, life, 0.04)
		local shin = place(c, victim, toward, leg[2], 0.42, life, 0.08)
		if thigh then
			link(c, hips, thigh, 0.34, life * 0.8, 0.04)
			if shin then
				link(c, thigh, shin, 0.34, life * 0.8, 0.08)
				for _, t in { 0.6, 1.3, 2 } do
					ArtKit.cue(c, t, function()
						pulse(c, shin, 0.3, 1, 0.4)
					end)
				end
			end
		end
	end
	local root = FX.rootOf(victim)
	local g = ArtKit.ground(c, at)
	if root and g.hit and at.Y - g.pos.Y < 6 then
		local low = g.pos + UP * 0.2
		halo(c, {
			at = low,
			axis = UP,
			on = root,
			r0 = 3.6,
			r1 = 1.7,
			life = 0.24,
			ease = "in",
			t0 = 0.3,
			toT = 0,
			fadeAt = 0,
		})
		halo(c, {
			at = low,
			axis = UP,
			on = root,
			r0 = 1.7,
			r1 = 1.5,
			life = life - 0.24,
			delay = 0.24,
			t0 = 0,
			fadeAt = 0.7,
			spin = -1.5,
			cool = true,
		})
	end
end

-- Meridian Lock lands. Eight points light down the body one after another, top to bottom, and hairlines join them as
-- they light. Nothing moves for a beat. Then they lock: every point flares white as its seal snaps shut, the
-- meridians flash thick and hold, a ring closes on the body face-on and holds round it, a thin fast shockwave and a
-- star of needles leave the body, a hairline stands through the spine and violet cracks open under the feet. The
-- points and lines hold through the stun, pulsing; on its last frame they let go top to bottom, and motes hang for
-- another second and a half.
local function locked(c: Ctx, victim: Model, toward: Vector3, spec: any)
	local stun = if type(spec) == "table" and type(spec.stun) == "number"
		then math.clamp(spec.stun, 0.5, 2)
		else 1
	local hold = STILL + stun + 0.3
	local pts: { Mark? } = {}
	for i, s in MERIDIAN do
		local wait = 0.028 * (i - 1)
		local m = place(c, victim, toward, s, if i <= 4 then 0.56 else 0.46, hold - wait, wait)
		pts[i] = m
		if m then
			halo(c, {
				at = worldOf(m),
				axis = toward,
				on = m.part,
				r0 = 0.15,
				r1 = 0.95,
				life = 0.16,
				delay = wait,
			})
		end
	end
	for k, j in JOINS do
		local a, b = pts[j[1]], pts[j[2]]
		if a and b then
			link(c, a, b, 0.32, STILL + 0.06, 0.05 + 0.03 * k)
		end
	end

	ArtKit.cue(c, STILL, function()
		local root = FX.rootOf(victim)
		if not root then
			return
		end
		local mid = root.Position
		local ring = "ring" -- (the wider flat ring: a seal this small must not thin to nothing)
		for _, m in pts do
			if m and m.part.Parent and ArtKit.seen(c, m.part.Position) then
				FX.mesh("ball", {
					follow = m.part,
					cf = m.cf,
					size = ONE * 1.5,
					toSize = ONE * 0.5,
					color = WHITE,
					toColor = pale(c),
					t = 0,
					toT = 0.4,
					life = 0.14,
					ease = "out",
				})
				FX.mesh(ring, {
					follow = m.part,
					cf = m.cf,
					size = Vector3.new(3.6, 0.14, 3.6),
					toSize = Vector3.new(0.9, 0.1, 0.9),
					color = WHITE,
					toColor = violet(c),
					t = 0,
					toT = 0.2,
					life = 0.13,
					ease = "in",
				})
			end
		end
		for _, j in JOINS do
			local a, b = pts[j[1]], pts[j[2]]
			if a and b then
				link(c, a, b, 0.75, 0.18)
				link(c, a, b, 0.36, stun, 0.1)
			end
		end
		-- the lock ring: closes on the body face-on, then holds round it for the stun
		halo(c, {
			at = mid,
			axis = toward,
			on = root,
			r0 = 5.5,
			r1 = 2.7,
			life = 0.14,
			ease = "in",
			t0 = 0.2,
			toT = 0,
			fadeAt = 0,
			double = true,
		})
		halo(c, {
			at = mid,
			axis = toward,
			on = root,
			r0 = 2.7,
			r1 = 2.55,
			life = stun,
			delay = 0.14,
			t0 = 0,
			fadeAt = 0.8,
			spin = 0.8,
			cool = true,
		})
		-- the burst off the body (once a cast: the lock on a second and third body is its points, lines and ring)
		local now = FX.now()
		if now - lastBurst < 0.12 then
			return
		end
		lastBurst = now
		halo(c, { at = mid, axis = toward, r0 = 0.6, r1 = 6, life = 0.32, double = true })
		halo(c, { at = mid, axis = UP, r0 = 0.5, r1 = 5, life = 0.34, delay = 0.03 })
		heart(c, mid + toward * 0.7, 2.2, 0.24)
		star(c, mid + toward * 0.6, toward, 10, 1.3, 4.8, 0.36, 0.32)
		local g = ArtKit.ground(c, mid)
		if g.hit and mid.Y - g.pos.Y < 8 then
			line(c, g.pos, g.pos + UP * 6.5, 0.55, 0.45, { grow = 0.2, keep = 0.4 })
			if ArtKit.has("ak_crack") and ArtKit.seen(c, g.pos) then
				FX.mesh("ak_crack", {
					cf = FX.onGround(g, math.random() * 6.28) + g.normal * 0.06,
					size = Vector3.new(2, 0.12, 2),
					toSize = Vector3.new(6.5, 0.12, 6.5),
					color = pale(c),
					toColor = violet(c),
					t = 0,
					toT = 1,
					fadeAt = 0.5,
					life = stun + 1.6,
					sizeEase = "expo",
				})
			end
		end
		ArtKit.punch(c, mid, "heavy", pale(c))
	end)

	-- held through the stun
	for _, t in { 0.4, 0.75 } do
		if t < stun then
			ArtKit.cue(c, STILL + t, function()
				for i = 1, 4 do
					local m = pts[i]
					if m then
						pulse(c, m, 0.35, 1.3, 0.35)
					end
				end
			end)
		end
	end
	-- the release: top to bottom
	for i = 1, #MERIDIAN do
		ArtKit.cue(c, STILL + stun + 0.03 * i, function()
			local m = pts[i]
			if m and m.part.Parent then
				pulse(c, m, 0.3, 1.2, 0.35)
				motes(c, worldOf(m), 2, 0.6, 1.5)
			end
		end)
	end
end

-- A Vital Strike blow lands on `victim`. spec is nil on a victim's or an onlooker's screen for a regular hit: the
-- size comes from the hit's tier then, and the point's place from how many the body already carries.
local function hit(victim: Model, spec: any, p: Vector3, mine: boolean, tier: string, style: string)
	local look = StyleKit.look(style)
	local c: Ctx = {
		model = victim,
		spec = spec,
		dir = FORWARD,
		point = p,
		late = 0,
		mine = mine or FX.isMine(victim), -- (a hit on this client's own body is drawn in full)
		pal = look.pal,
		style = style,
		tier = look.tier,
		look = look,
	}
	if not ArtKit.seen(c, p) then
		return
	end
	prune()
	local me = Players.LocalPlayer
	local from = FX.rootOf(if mine and me then me.Character else nil)
	local cam = workspace.CurrentCamera
	-- the side of the body the points go on: the one turned to the attacker (to the camera when it isn't known)
	local toward = if from
		then flat(from.Position - p, -FORWARD)
		elseif cam then flat(cam.CFrame.Position - p, -FORWARD)
		else -FORWARD
	local id: string? = if type(spec) == "table" then spec.id else nil
	local body = bodyOf(victim)
	if id == "meridian_lock" then
		locked(c, body, toward, spec)
	elseif id == "nerve_sweep" then
		nerves(c, body, toward)
	elseif id == "point_jab" then
		sealed(c, body, toward, spec)
	else
		strike(c, body, toward, spec, tier)
	end
end

-- ------------------------------------------------------------------ the module

local function cast(c: Ctx)
	local id = c.spec.id
	if id == "meridian_lock" or c.spec.move == "c" then
		meridianLock(c)
	elseif id == "nerve_sweep" or c.spec.move == "x" then
		nerveSweep(c)
	else
		pointJab(c)
	end
end

return { m1 = m1, cast = cast, hit = hit }
