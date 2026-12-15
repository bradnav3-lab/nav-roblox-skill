--!strict
-- Stone (earth, the starter Art): its own module, rebuilt to the Arts' bar on 2026-12-04 (the user: "overhaul the
-- four starter fire, earth, water, and wind powers ... follow the same overhaul method"). The concept and every
-- move's beats are in docs/arts/stone.md. Before this, Stone was drawn by PowerFX's `stone` (2026-11-05, the earth
-- lab: real rocks already, but a few small brown slabs and over in a second).
--
-- Bedrock, heaved up out of the ground. Nothing here flows (Sand), falls from the sky or burns (Meteor), or is iron
-- (Lodestone): it is grey granite that bursts up in jagged spires, stands, and breaks back down into rubble.
--   spires   the kit's broken column and sharp shards in Slate, punched up out of the ground at a lean, crust
--            plates heaved up round the foot; they stand, then sink and shed their rock
--   rock     real chunks (WaterFX.rocks) that fly, clatter and lie there; great lumps thrown on arcs
--   soft     dust only (the soft sheets), low and short
--   light    the stone's vein: a jade flash in the cracks and a thin jade ring on the hard beats, gone in a blink
-- Motion: tremble, burst up, stand, crumble.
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

-- ------------------------------------------------------------------ Stone's palette

local GRANITE = Color3.fromRGB(128, 126, 124)
local DARK = Color3.fromRGB(78, 76, 80) -- the shadowed faces, the shards
local PALE = Color3.fromRGB(176, 170, 160) -- fresh-broken rock
local EARTH = Color3.fromRGB(112, 86, 62) -- the soil that comes up with it
local DUST = Color3.fromRGB(188, 174, 150)
local JADE = Color3.fromHex("#6FE39B") -- the vein: a flash on the hard beats
local VEIN = Color3.fromHex("#D8FFE2")
local DIM = Color3.fromRGB(198, 188, 172) -- (a green dim turned the granite itself jade)

local PAL: ArtKit.Palette = { core = PALE, mid = GRANITE, edge = DARK }

local NEON = Enum.Material.Neon
local SLATE = Enum.Material.Slate
local SOIL = Enum.Material.Ground
local UP = Vector3.yAxis
local TAU = math.pi * 2

local rnd = ArtTools.rnd
local kit = ArtTools.kit("Stone")
local guard, cue, tick, every = kit.guard, kit.cue, kit.tick, kit.every
local groundAt = ArtTools.groundAt

-- ------------------------------------------------------------------ pieces

local function crag(): string
	if ArtKit.has("ak_meteor") and math.random() < 0.7 then
		return "ak_meteor"
	end
	return ({ "rock_a", "rock_b", "rock_c" })[math.random(1, 3)]
end

local function shardPiece(): string
	return if ArtKit.has("ak_spike") then "ak_spike" else "pillar"
end

local function platePiece(): string
	if ArtKit.has("ak_crust") then
		return "ak_crust"
	end
	return if math.random() < 0.5 then "slab_a" else "slab_b"
end

-- A frame whose +Y runs along `dir`, turned `yaw` about it, centred `half` along it from `base`.
local function standing(base: Vector3, dir: Vector3, half: number, yaw: number): CFrame
	return ArtKit.along(base + dir * half, dir) * CFrame.Angles(0, yaw, 0)
end

-- Real rocks thrown out of `at`.
local function rocks(
	c: Ctx,
	at: Vector3 | { Vector3 },
	dir: Vector3,
	speed: number,
	count: number,
	size: number,
	spread: number?,
	minor: boolean?
)
	local p = if typeof(at) == "Vector3" then at else at[1]
	if not p or not ArtKit.seen(c, p) or not WaterFX.earthOn() then
		return
	end
	WaterFX.rocks({
		at = at,
		dir = dir,
		speed = speed,
		count = ArtKit.n(c, count, p, 2),
		size = size,
		spread = spread or 0.7,
		color = if math.random() < 0.5 then GRANITE else DARK,
		material = SLATE,
		ignore = c.model,
		rest = 1.6,
		minor = minor,
	})
end

local function dust(c: Ctx, at: Vector3, count: number, scale: number)
	-- (kept thin: the rock carries a hit, and a combo's dust piles into a tan smudge)
	ArtKit.sheet(c, at, T.dustSoft, count, DUST, scale * 0.72)
end

-- A great lump of rock thrown on an arc (it tumbles, falls and is gone where it lands: the clatter is `rocks`).
local function lump(at: Vector3, vel: Vector3, size: number, grav: number?)
	local g = grav or 90
	local life = math.clamp(ArtTools.landTime(vel.Y, 2, g), 0.4, 2.2)
	FX.mesh(crag(), {
		cf = CFrame.new(at) * ArtTools.spinCF(),
		size = Vector3.one * size,
		toSize = Vector3.one * size * 0.85,
		color = if math.random() < 0.5 then GRANITE else DARK,
		material = SLATE,
		t = 0,
		toT = 0,
		life = life,
		vel = vel,
		grav = g,
		tumble = Vector3.new(rnd(-6, 6), rnd(-6, 6), rnd(-6, 6)),
	})
end

-- The vein's flash at g: cracks in the ground lit jade for a blink, a thin ring of the same light racing out.
local function veinFlash(c: Ctx, g: FX.Ground, r: number, life: number?)
	if not ArtKit.seen(c, g.pos) then
		return
	end
	local l = life or 0.45
	if ArtKit.has("ak_crack") then
		FX.mesh("ak_crack", {
			cf = FX.onGround(g, rnd(0, TAU)) + g.normal * 0.07,
			size = Vector3.new(r * 0.8, 0.16, r * 0.8),
			toSize = Vector3.new(r * 2.4, 0.16, r * 2.4),
			color = VEIN,
			toColor = JADE,
			material = NEON,
			t = 0.15,
			toT = 1,
			fadeAt = 0.2,
			life = l,
			ease = "expo",
		})
	end
	ArtKit.ring(c, {
		at = g.pos + g.normal * 0.4,
		r0 = r * 0.3,
		r1 = r * 1.8,
		life = l * 0.8,
		-- (the first look: a white band this wide lay on the ground like paint) a faint wash of the vein's light
		color = JADE,
		toColor = JADE,
		height = math.max(0.25, r * 0.03),
		t0 = if r > 5 then 0.75 else 0.6,
	})
end

-- The ground broken open at g: dark cracks that stay for `life`.
local function cracks(g: FX.Ground, r: number, life: number, delay: number?)
	FX.mesh("decal", {
		tex = "crack",
		cf = FX.onGround(g, rnd(0, TAU)),
		size = Vector3.new(r * 2.2, 0.05, r * 2.2),
		color = Color3.fromRGB(34, 30, 30),
		t = 0.05,
		toT = 1,
		fadeAt = 0.75,
		life = life,
		delay = delay,
	})
end

-- Crust plates heaved up round `g`: slabs of the ground tilted out of it in a ring, held, then dropped back.
local function heave(c: Ctx, g: FX.Ground, r: number, count: number, size: number, hold: number)
	if not ArtKit.seen(c, g.pos) then
		return
	end
	local n = ArtKit.n(c, count, g.pos, 3)
	local off = rnd(0, TAU)
	for i = 1, n do
		local a = off + i / n * TAU + rnd(-0.2, 0.2)
		local out = Vector3.new(math.cos(a), 0, math.sin(a))
		local at = g.pos + out * r * rnd(0.8, 1.15)
		local s = size * rnd(0.7, 1.25)
		local flat = CFrame.lookAt(at, at + out) * CFrame.Angles(0, rnd(0, TAU), 0)
		local tilted = CFrame.lookAt(at + UP * s * 0.22, at + out)
			* CFrame.Angles(math.rad(rnd(24, 48)), 0, 0)
		ArtTools.staged(platePiece(), {
			cf = flat - UP * 0.3,
			size = Vector3.new(s, s * 0.22, s),
			color = if i % 2 == 0 then EARTH else GRANITE,
			material = if i % 2 == 0 then SOIL else SLATE,
			delay = rnd(0, 0.04),
			stages = {
				{ life = 0.1, toCF = tilted, t = 0, toT = 0, ease = "back" },
				{ life = hold, t = 0, toT = 0 },
				{
					life = 0.5,
					toCF = flat - UP * s * 0.35,
					t = 0,
					toT = 0.2,
					fadeAt = 0.7,
					ease = "in",
				},
			},
		})
	end
end

type SpireOpts = {
	h: number,
	w: number,
	hold: number, -- seconds it stands
	lean: Vector3?, -- added to straight up
	delay: number?,
	shards: number?, -- sharp shards round its foot (default 3)
	quiet: boolean?, -- no flash, plates or screen beat of its own (many together)
}

-- A spire of granite punched up out of the ground at g: the broken column, sharp shards leaning out round its foot,
-- plates of crust heaved up round it, rock and dust thrown up; it stands, then sinks, shedding rock down its height.
local function spire(c: Ctx, g: FX.Ground, o: SpireOpts)
	if not ArtKit.seen(c, g.pos) then
		return
	end
	local dir = (UP + (o.lean or Vector3.zero)).Unit
	local h, w = o.h, o.w
	local base = g.pos - dir * h * 0.08
	local yaw = rnd(0, TAU)
	local rise = 0.11
	local delay = o.delay or 0
	local function column(
		name: string,
		at: Vector3,
		d: Vector3,
		hh: number,
		ww: number,
		color: Color3,
		late: number
	)
		local y = rnd(0, TAU)
		ArtTools.staged(name, {
			cf = standing(at, d, -hh * 0.5, y),
			size = Vector3.new(ww, hh, ww),
			color = color,
			material = SLATE,
			delay = delay + late,
			stages = {
				{ life = rise, toCF = standing(at, d, hh * 0.5, y), t = 0, toT = 0, ease = "back" },
				{ life = o.hold, t = 0, toT = 0 },
				{
					life = 0.6,
					toCF = standing(at, d, -hh * 0.45, y)
						* CFrame.Angles(rnd(-0.12, 0.12), 0, rnd(-0.12, 0.12)),
					t = 0,
					toT = 0,
					ease = "in",
				},
			},
		})
	end
	column("pillar", base, dir, h, w, GRANITE, 0)
	-- a second, shorter one fused to it, off to one side (one clean column read as a post)
	local side = dir:Cross(Vector3.new(math.cos(yaw), 0, math.sin(yaw)))
	side = if side.Magnitude > 1e-3 then side.Unit else Vector3.xAxis
	column(
		"pillar",
		base + side * w * 0.42,
		(dir + side * 0.14).Unit,
		h * rnd(0.55, 0.72),
		w * 0.74,
		DARK,
		0.015
	)
	local shards = ArtKit.n(c, o.shards or 3, g.pos, 2)
	for i = 1, shards do
		local a = yaw + i / shards * TAU + rnd(-0.3, 0.3)
		local out = Vector3.new(math.cos(a), 0, math.sin(a))
		column(
			shardPiece(),
			base + out * w * 0.5,
			(dir + out * rnd(0.3, 0.6)).Unit,
			h * rnd(0.35, 0.6),
			w * rnd(0.45, 0.65),
			if i % 2 == 0 then DARK else PALE,
			0.02 + i * 0.012
		)
	end
	FX.after(delay, function()
		guard("spire up", function()
			rocks(
				c,
				g.pos + UP * 0.6,
				(UP + dir * 0.6).Unit,
				22 + h * 0.9,
				math.floor(4 + w),
				0.5 + w * 0.08,
				0.8
			)
			dust(c, g.pos + UP * 0.8, math.max(1, math.floor(w * 0.5)), 0.6 + w * 0.16)
			if not o.quiet then
				heave(c, g, w * 0.9, 5, w * 0.6, o.hold + 0.1)
				veinFlash(c, g, w * 1.1)
				cracks(g, w * 1.6, o.hold + 3)
			end
		end)
	end)
	-- the crumble: rock shed down its whole height as it sinks
	FX.after(delay + rise + o.hold, function()
		guard("spire down", function()
			local pts: { Vector3 } = {}
			for k = 1, 5 do
				table.insert(pts, base + dir * h * (k / 5))
			end
			rocks(
				c,
				pts,
				UP * 0.2 + VolumeFX.dir() * 0.4,
				9,
				math.floor(5 + w * 0.8),
				0.55 + w * 0.07,
				1
			)
			dust(c, g.pos + UP * 1.2, math.max(1, math.floor(w * 0.5)), 0.7 + w * 0.18)
			FX.after(0.25, function()
				dust(c, g.pos + UP * h * 0.35, 1, 0.8 + w * 0.2)
			end)
		end)
	end)
end

-- A part of the fighter clad in rock for `life`: crags closed round it, grit falling off.
local function gauntlet(c: Ctx, partName: string, size: number, grow: number, life: number)
	local part = ArtKit.part(c, partName)
	if not part or not ArtKit.seen(c, part.Position) then
		return
	end
	for k = 1, 3 do
		local off = if k == 1 then Vector3.zero else VolumeFX.dir() * size * 0.3
		local s = size * (if k == 1 then 1 else rnd(0.5, 0.7))
		ArtTools.staged(crag(), {
			cf = CFrame.new(off) * ArtTools.spinCF(),
			size = Vector3.one * s * 0.25,
			color = if k == 2 then DARK else GRANITE,
			material = SLATE,
			follow = part,
			delay = (k - 1) * grow * 0.25,
			stages = {
				{ life = grow, toSize = Vector3.one * s, t = 0, toT = 0, ease = "back" },
				{ life = math.max(0.04, life - grow), t = 0, toT = 0 },
				{ life = 0.12, toSize = Vector3.one * s * 0.5, toT = 1 },
			},
		})
	end
	every(c, life, 0.06, function()
		local p = ArtKit.part(c, partName)
		if p then
			rocks(c, p.Position, Vector3.new(0, -1, 0), 4, 1, 0.3, 0.6, true)
		end
	end)
end

-- Stones torn out of the ground round the feet and pulled into a moving body part.
local function pullStones(c: Ctx, partName: string, count: number, t: number)
	local part = ArtKit.part(c, partName)
	local r = ArtKit.root(c)
	if not part or not r then
		return
	end
	local g = groundAt(c, r.Position)
	if not ArtKit.seen(c, g.pos) then
		return
	end
	for i = 1, ArtKit.n(c, count, g.pos, 3) do
		local from = ArtKit.onCircle(g.pos, rnd(3, 5), i / count * TAU + rnd(-0.3, 0.3)) + UP * 0.4
		local s = rnd(0.7, 1.2)
		ArtTools.staged(crag(), {
			cf = part.CFrame:ToObjectSpace(CFrame.new(from) * ArtTools.spinCF()),
			size = Vector3.one * s,
			color = if i % 2 == 0 then GRANITE else DARK,
			material = SLATE,
			follow = part,
			delay = rnd(0, t * 0.35),
			stages = {
				{
					life = t * rnd(0.5, 0.65),
					toCF = CFrame.Angles(rnd(0, TAU), rnd(0, TAU), 0),
					toSize = Vector3.one * s * 0.6,
					t = 0,
					toT = 0,
					ease = "in",
				},
			},
		})
	end
	cracks(g, 4, t + 2.5)
	dust(c, g.pos + UP * 0.5, 2, 0.7)
end

-- The ground bursting where something heavy lands at g: rock and soil thrown up, lumps on arcs, dust rolling out,
-- the vein's flash, plates heaved up round it.
local function burst(c: Ctx, g: FX.Ground, r: number, lumps: number?)
	if not ArtKit.seen(c, g.pos) then
		return
	end
	rocks(c, g.pos + UP * 0.5, UP, 26 + r * 2, math.floor(7 + r), 0.5 + r * 0.06, 0.9)
	for _ = 1, ArtKit.n(c, lumps or math.floor(2 + r * 0.5), g.pos, 2) do
		local a = rnd(0, TAU)
		lump(
			g.pos + UP,
			Vector3.new(math.cos(a), 0, math.sin(a)) * rnd(8, 18) + UP * rnd(24, 40),
			rnd(1.2, 2.2) * (0.7 + r * 0.06)
		)
	end
	heave(c, g, r * 0.75, math.floor(5 + r * 0.5), r * 0.5, 1.4)
	veinFlash(c, g, r)
	cracks(g, r * 1.4, 5)
	ArtKit.groundWave(c, g, r * 1.3, DUST, 0.4, T.dustSoft, 0.45 + r * 0.04)
	FX.after(0.12, function()
		dust(c, g.pos + UP * r * 0.5, math.max(1, math.floor(r * 0.3)), 0.8 + r * 0.14)
	end)
end

-- ------------------------------------------------------------------ Z: Rock Punch

-- Stones fly into the fist and build a boulder on it; the punch fires the boulder down the line, and the ground
-- answers with spires bursting up under it, each taller than the last.
local function rockPunch(c: Ctx)
	local spec = c.spec
	local hitT = spec.hitAt
	local reach = math.max(spec.range, 8) + 1.5
	ArtKit.charge(c, { color = JADE, seconds = hitT, strength = 0.45 })
	cue(c, 0, function()
		pullStones(c, "RightHand", 9, hitT)
		gauntlet(c, "RightHand", 3.4, hitT * 0.8, hitT + 0.04)
	end)
	cue(c, hitT, function()
		local r = ArtKit.root(c)
		if not r then
			return
		end
		local fwd, right = ArtKit.basis(c)
		local hand = ArtKit.hand(c, "RightHand")
		local d = (fwd + UP * 0.04).Unit
		if not ArtKit.seen(c, hand) then
			return
		end
		local feet = groundAt(c, r.Position)
		-- the boulder off the fist: it flies the reach in a blink and breaks at the end
		local fly = 0.09
		FX.mesh(crag(), {
			cf = CFrame.new(hand + d * 1.5) * ArtTools.spinCF(),
			toCF = CFrame.new(hand + d * reach) * ArtTools.spinCF(),
			size = Vector3.one * 3.6,
			toSize = Vector3.one * 4.4,
			color = GRANITE,
			material = SLATE,
			t = 0,
			toT = 0,
			life = fly,
			ease = "linear",
		})
		rocks(c, hand + d, d, 30, 6, 0.5, 0.5)
		dust(c, hand + d * 2, 1, 0.9)
		veinFlash(c, feet, 3.5)
		ArtKit.punch(c, hand + d * 3, "skill", JADE)
		FX.after(fly, function()
			guard("shatter", function()
				local tip = hand + d * reach
				rocks(c, tip, (d + UP * 0.5).Unit, 36, 12, 0.8, 0.8)
				for _ = 1, ArtKit.n(c, 5, tip, 2) do
					lump(
						tip,
						(d + VolumeFX.dir(0.4) * 0.9).Unit * rnd(16, 30) + UP * rnd(14, 26),
						rnd(1.3, 2.1)
					)
				end
				dust(c, tip, 2, 1.6)
			end)
		end)
		-- the spires along the line, the tallest at the far end
		local STEPS = {
			{ u = 0.36, h = 6.5, w = 2.6 },
			{ u = 0.68, h = 10, w = 3.4 },
			{ u = 1.02, h = 15, w = 4.4 },
		}
		for i, s in STEPS do
			local side = if i % 2 == 0 then -1 else 1
			local g = groundAt(c, feet.pos + fwd * reach * s.u + right * side * 0.8)
			spire(c, g, {
				h = s.h,
				w = s.w,
				hold = 1.3 - i * 0.1,
				lean = fwd * 0.3 + right * side * 0.14,
				delay = 0.03 + i * 0.045,
			})
			if i == #STEPS then
				FX.after(0.03 + i * 0.045, function()
					guard("far", function()
						burst(c, g, 5)
						ArtKit.punch(c, g.pos, "heavy", JADE)
					end)
				end)
			end
		end
	end)
end

-- ------------------------------------------------------------------ X: Boulder Toss

-- The boulder heaves up out of the ground in front of the caster and hangs there; the shove sends it. (The flight
-- and the impact are Stone.flight: CombatFX flies the shot.)
local function boulderToss(c: Ctx)
	local hitT = c.spec.hitAt
	ArtKit.charge(c, { color = JADE, seconds = hitT, strength = 0.45 })
	cue(c, 0, function()
		local r = ArtKit.root(c)
		if not r then
			return
		end
		local fwd = ArtKit.basis(c)
		local g = groundAt(c, r.Position + fwd * 4.5)
		if not ArtKit.seen(c, g.pos) then
			return
		end
		local rest = g.pos + UP * 4.2
		for k = 1, 3 do
			local off = if k == 1 then Vector3.zero else VolumeFX.dir() * 2
			local s = if k == 1 then 6.4 else rnd(3, 4)
			ArtTools.staged(crag(), {
				cf = CFrame.new(g.pos - UP * s * 0.6 + off) * ArtTools.spinCF(),
				size = Vector3.one * s * 0.8,
				color = if k == 2 then DARK else GRANITE,
				material = SLATE,
				spin = 1.2,
				stages = {
					{
						life = hitT - 0.03,
						toCF = CFrame.new(rest + off) * ArtTools.spinCF(),
						toSize = Vector3.one * s,
						t = 0,
						toT = 0,
						ease = "out",
					},
					{ life = 0.05, t = 0, toT = 0 },
				},
			})
		end
		burst(c, g, 4.5, 2)
		every(c, hitT, 0.04, function()
			rocks(c, g.pos + UP * rnd(0.5, 3.5) + VolumeFX.dir() * 2.5, -UP, 5, 1, 0.4, 0.5, true)
		end)
	end)
	cue(c, hitT, function()
		local r = ArtKit.root(c)
		if not r then
			return
		end
		local fwd = ArtKit.basis(c)
		local g = groundAt(c, r.Position + fwd * 4.5)
		if not ArtKit.seen(c, g.pos) then
			return
		end
		veinFlash(c, g, 5)
		ArtKit.ring(c, {
			at = g.pos + UP * 4,
			up = fwd,
			r0 = 1.5,
			r1 = 7,
			life = 0.28,
			color = VEIN,
			toColor = JADE,
			height = 0.4,
			t0 = 0.35,
		})
		rocks(c, g.pos + UP * 3, (-fwd + UP * 0.6).Unit, 22, 8, 0.6, 0.8)
		ArtKit.groundWave(c, g, 6, DUST, 0.3, T.dustSoft, 0.7)
		ArtKit.punch(c, g.pos, "skill", JADE)
	end)
end

-- The boulder in flight (CombatFX moves `p`, its -Z along the flight) and where it lands.
local function boulderFlight(
	_move: string,
	d: number,
	p: BasePart,
	_pal: ArtKit.Palette,
	mine: boolean,
	others: boolean
): ((Vector3, boolean?, number?) -> (), () -> ())
	local size = math.clamp(d * 0.42, 5.5, 7.5)
	local handles: { FX.Handle } = {}
	local prev = FX.others
	FX.others = others
	for k = 1, 3 do
		local off = if k == 1 then Vector3.zero else VolumeFX.dir() * size * 0.3
		local s = if k == 1 then size else size * rnd(0.45, 0.6)
		table.insert(
			handles,
			FX.mesh(crag(), {
				cf = CFrame.new(off) * ArtTools.spinCF(),
				size = Vector3.one * s,
				color = if k == 2 then DARK else GRANITE,
				material = SLATE,
				t = 0,
				toT = 0,
				life = 30,
				spin = if k == 1 then -5 else 7,
				follow = p,
			})
		)
	end
	FX.others = prev
	local last = p.Position
	local stopped = false
	local ticker = FX.tick(math.huge, function()
		if stopped or p.Parent == nil then
			return
		end
		local now = p.Position
		if (now - last).Magnitude < 5 then
			return
		end
		if FX.detail(now, mine) > 0 then
			local was = FX.others
			FX.others = others
			if WaterFX.earthOn() then
				WaterFX.rocks({
					at = now + VolumeFX.dir() * size * 0.4,
					dir = (last - now).Unit + UP * 0.2,
					speed = 10,
					count = 2,
					size = 0.6,
					spread = 0.8,
					color = GRANITE,
					material = SLATE,
					rest = 1.2,
					minor = true,
				})
			end
			FX.emit(CFrame.new(last), T.dustSoft, { count = 1, color = DUST, scale = 0.9 })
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
		local from = last
		stop()
		guard("boulder impact", function()
			local c = ArtTools.fakeCtx(nil, mine, at, PAL)
			local g = FX.ground(at + UP * 2, nil, 30)
			local near = g.hit and at.Y - g.pos.Y < 8
			local along = at - from
			along = Vector3.new(along.X, 0, along.Z)
			along = if along.Magnitude > 1e-3 then along.Unit else Vector3.new(0, 0, -1)
			-- it breaks: great lumps thrown on, real rock everywhere
			for _ = 1, ArtKit.n(c, 9, at, 4) do
				lump(
					at,
					(along * 0.7 + VolumeFX.dir(0.5)).Unit * rnd(18, 36) + UP * rnd(10, 26),
					rnd(1.6, 3)
				)
			end
			rocks(c, at, (along + UP).Unit, 40, 18, 1, 0.9)
			dust(c, at, 3, 2.2)
			if near then
				burst(c, g, 8, 0)
				ArtKit.crater(
					c,
					g,
					6,
					{ scorch = Color3.fromRGB(52, 44, 38), rocks = 12, life = 5 }
				)
				-- a crown of shards thrown up round where it hit, leaning out
				local count = ArtKit.n(c, 6, g.pos, 3)
				local off = rnd(0, TAU)
				for i = 1, count do
					local a = off + i / count * TAU
					local out = Vector3.new(math.cos(a), 0, math.sin(a))
					spire(c, FX.ground(g.pos + out * 4.5 + UP * 2, nil, 20), {
						h = rnd(6, 10),
						w = rnd(2.2, 3),
						hold = rnd(0.9, 1.3),
						lean = out * 0.6,
						delay = i * 0.012,
						shards = 1,
						quiet = true,
					})
				end
				FX.after(0.2, function()
					dust(c, g.pos + UP * 6, 3, 2.6)
				end)
			end
			ArtKit.punch(c, at, "heavy", JADE)
		end)
	end
	return impact, stop
end

-- ------------------------------------------------------------------ C: Stone Wall

-- The caster's side of the wall: the stomp that calls it. (The wall itself is Stone.wall, drawn over the server's
-- collider when it appears.)
local function stoneWall(c: Ctx)
	local hitT = c.spec.hitAt
	ArtKit.charge(c, { color = JADE, seconds = hitT, strength = 0.45 })
	cue(c, 0, function()
		gauntlet(c, "RightHand", 1.6, 0.1, hitT + 0.1)
		gauntlet(c, "LeftHand", 1.6, 0.1, hitT + 0.1)
		local r = ArtKit.root(c)
		if r then
			local g = groundAt(c, r.Position)
			cracks(g, 3.5, hitT + 3)
			every(c, hitT, 0.05, function()
				rocks(c, ArtKit.inDisc(g.pos, 3.5) + UP * 0.3, UP, 10, 1, 0.35, 0.3, true)
			end)
		end
	end)
	cue(c, hitT, function()
		local r = ArtKit.root(c)
		if not r then
			return
		end
		local g = groundAt(c, r.Position)
		if not ArtKit.seen(c, g.pos) then
			return
		end
		veinFlash(c, g, 5)
		ArtKit.groundWave(c, g, 7, DUST, 0.35, T.dustSoft, 0.8)
		rocks(c, g.pos + UP * 0.5, UP, 22, 8, 0.5, 0.9)
		ArtKit.punch(c, g.pos, "heavy", JADE)
	end)
end

-- The server's Stone Wall, dressed (PowerFX.dressWall hands it over): the plain collider is hidden on this screen
-- and a row of great slabs bursts up over it from the middle outward, jagged shards along its top, the ground heaved
-- up along its foot; when the wall goes, the slabs sink and shed their rock.
local function wall(part: BasePart)
	guard("wall", function()
		if not (ArtKit.has("ak_spike") or ArtKit.has("ak_meteor")) then
			return -- (the kit still arriving: the server's plain wall stays as it is)
		end
		local size, cf = part.Size, part.CFrame
		local foot = cf * CFrame.new(0, -size.Y / 2, 0)
		local c = ArtTools.fakeCtx(nil, true, foot.Position, PAL)
		local g = FX.ground(foot.Position + UP, part)
		part.LocalTransparencyModifier = 1
		local count = math.max(4, math.ceil(size.X / 2.6))
		local w = size.X / count
		type Piece = {
			h: FX.Handle?,
			name: string,
			up: CFrame,
			down: CFrame,
			size: Vector3,
			color: Color3,
		}
		local pieces: { Piece } = {}
		local gone = false
		local rise = 0.12
		local function add(
			name: string,
			up: CFrame,
			down: CFrame,
			sz: Vector3,
			color: Color3,
			delay: number
		)
			FX.mesh(name, {
				cf = down,
				toCF = up,
				size = sz,
				color = color,
				material = SLATE,
				t = 0,
				toT = 0,
				life = rise,
				delay = delay,
				ease = "back",
			})
			local piece: Piece =
				{ h = nil, name = name, up = up, down = down, size = sz, color = color }
			table.insert(pieces, piece)
			FX.after(delay + rise - 0.004, function()
				if gone then
					return
				end
				piece.h = FX.mesh(name, {
					cf = up,
					size = sz,
					color = color,
					material = SLATE,
					t = 0,
					toT = 0,
					life = 30,
				})
			end)
		end
		for i = 1, count do
			local x = -size.X / 2 + w * (i - 0.5)
			local mid = math.abs(i - (count + 1) / 2)
			local delay = mid * 0.022
			-- every slab reaches the collider's top (the broken tops vary above it), so nothing unseen blocks
			local h = size.Y * rnd(1.06, 1.3)
			local sz = Vector3.new(w * 1.18, h, size.Z * 1.5)
			local base = foot
				* CFrame.new(x, 0, 0)
				* CFrame.Angles(math.rad(rnd(-2, 2)), rnd(-0.12, 0.12), math.rad(rnd(-5, 5)))
			add(
				if i % 2 == 0 then "slab_a" else "slab_b",
				base * CFrame.new(0, h / 2, 0),
				base * CFrame.new(0, -h * 0.55, 0),
				sz,
				if i % 3 == 0 then DARK else GRANITE,
				delay
			)
			-- a shard on its top and one leaning out of its foot
			local sh = rnd(2.6, 4.4)
			local top = base
				* CFrame.new(rnd(-0.4, 0.4), h + sh * 0.3, 0)
				* CFrame.Angles(0, rnd(0, TAU), math.rad(rnd(-14, 14)))
			add(
				shardPiece(),
				top,
				top * CFrame.new(0, -h - sh, 0),
				Vector3.new(w * 0.7, sh, w * 0.7),
				PALE,
				delay + 0.02
			)
			local front = if i % 2 == 0 then 1 else -1
			local fh = rnd(3, 5)
			local lean = base
				* CFrame.new(0, fh * 0.35, front * size.Z * 1.1)
				* CFrame.Angles(math.rad(front * rnd(22, 38)), 0, 0)
			add(
				shardPiece(),
				lean,
				lean * CFrame.new(0, -fh * 1.2, 0),
				Vector3.new(w * 0.8, fh, w * 0.8),
				DARK,
				delay + 0.035
			)
			local p = (foot * CFrame.new(x, 0.4, 0)).Position
			FX.after(delay, function()
				guard("wall rise", function()
					rocks(c, p, UP, 26, 3, 0.55, 0.7)
					dust(c, p, 1, 1)
				end)
			end)
		end
		veinFlash(c, g, size.X * 0.5)
		cracks(g, size.X * 0.7, 7)
		ArtKit.groundWave(c, g, size.X * 0.7, DUST, 0.4, T.dustSoft, 0.9)
		local conn: RBXScriptConnection? = nil
		local function sink()
			if gone then
				return
			end
			gone = true
			if conn then
				conn:Disconnect()
			end
			guard("wall sink", function()
				local pts: { Vector3 } = {}
				for _, pc in pieces do
					local hold = pc.h
					if hold then
						FX.release(hold)
					end
					FX.mesh(pc.name, {
						cf = pc.up,
						toCF = pc.down * CFrame.Angles(rnd(-0.2, 0.2), 0, rnd(-0.2, 0.2)),
						size = pc.size,
						color = pc.color,
						material = SLATE,
						t = 0,
						toT = 0,
						life = rnd(0.45, 0.7),
						ease = "in",
					})
					table.insert(pts, pc.up.Position)
				end
				rocks(c, pts, VolumeFX.dir() * 0.5 + UP * 0.2, 10, 22, 0.8, 1)
				dust(c, foot.Position + UP * size.Y * 0.4, 4, 1.6)
				ArtKit.groundWave(c, g, size.X * 0.6, DUST, 0.5, T.dustSoft, 1)
			end)
		end
		conn = part.AncestryChanged:Connect(function(_, parent)
			if parent == nil then
				sink()
			end
		end)
	end)
end

-- ------------------------------------------------------------------ V: Pillar Barrage

local function pillarBarrage(c: Ctx)
	local spec = c.spec
	local times = ArtKit.pulses(spec)
	local t0 = spec.hitAt
	local range = math.max(spec.range, 30)
	local n = #times
	local stand = 1.7 -- how long the last pillar stands
	local r = ArtKit.root(c)
	if not r then
		return
	end
	local fwd, right = ArtKit.basis(c)
	local origin = groundAt(c, r.Position)
	ArtKit.charge(c, { color = JADE, seconds = t0, strength = 1, dim = DIM })
	-- the charge: the ground under the caster cracks and trembles, stones lift off it and hang, the vein runs out
	-- ahead along the line the pillars will take
	cue(c, 0, function()
		if not ArtKit.seen(c, origin.pos) then
			return
		end
		gauntlet(c, "RightHand", 2.2, 0.3, t0 + 0.3)
		gauntlet(c, "LeftHand", 2.2, 0.3, t0 + 0.3)
		cracks(origin, 9, t0 + 6)
		if ArtKit.has("ak_crack") then
			ArtTools.staged("ak_crack", {
				cf = FX.onGround(origin, rnd(0, TAU)) + UP * 0.08,
				size = Vector3.new(3, 0.16, 3),
				color = JADE,
				material = NEON,
				stages = {
					{
						life = t0,
						toSize = Vector3.new(20, 0.16, 20),
						toColor = VEIN,
						t = 0.5,
						toT = 0,
						ease = "in",
					},
					{ life = 0.5, toT = 1 },
				},
			})
		end
		-- stones that lift and hang round the caster
		for i = 1, ArtKit.n(c, 12, origin.pos, 5) do
			local a = i / 12 * TAU + rnd(-0.2, 0.2)
			local at = ArtKit.onCircle(origin.pos, rnd(4, 9), a)
			local s = rnd(0.9, 2)
			local up = rnd(3, 8)
			ArtTools.staged(crag(), {
				cf = CFrame.new(at - UP * s * 0.3) * ArtTools.spinCF(),
				size = Vector3.one * s,
				color = if i % 2 == 0 then GRANITE else DARK,
				material = SLATE,
				spin = rnd(-1.5, 1.5),
				delay = rnd(0, t0 * 0.4),
				stages = {
					{
						life = t0 * 0.55,
						toCF = CFrame.new(at + UP * up) * ArtTools.spinCF(),
						t = 0,
						toT = 0,
						ease = "sine",
					},
					{
						life = 0.14,
						toCF = CFrame.new(at - UP * s) * ArtTools.spinCF(),
						t = 0,
						toT = 0,
						ease = "in",
					},
				},
			})
		end
		every(c, t0, 0.035, function(e)
			local k = e / t0
			rocks(c, ArtKit.inDisc(origin.pos, 9) + UP * 0.3, UP, 8 + 14 * k, 1, 0.35, 0.3, true)
			if math.random() < 0.3 then
				dust(c, ArtKit.inDisc(origin.pos, 8) + UP * 0.6, 1, 0.7)
			end
		end)
		-- the vein races out along the line, a blink at each spot a pillar will rise
		for i = 1, n do
			local d = range * i / n
			FX.after(t0 * (0.35 + 0.5 * i / n), function()
				veinFlash(c, groundAt(c, origin.pos + fwd * d), 3, 0.35)
			end)
		end
		-- small spikes jab up ahead of the caster before the barrage
		for i, at in { t0 - 0.36, t0 - 0.24, t0 - 0.12 } do
			FX.after(math.max(0, at), function()
				guard("jab", function()
					local side = if i % 2 == 0 then -1 else 1
					local g = groundAt(c, origin.pos + fwd * (2.5 + i * 1.2) + right * side * 3)
					spire(c, g, {
						h = 3 + i * 1.3,
						w = 1.4 + i * 0.3,
						hold = 0.5,
						lean = right * side * 0.25,
						shards = 1,
					})
					ArtKit.punch(c, g.pos, "light", JADE)
				end)
			end)
		end
	end)
	-- the barrage: one great pillar a hit, each further down the line, taller and thicker than the last
	local feet: { FX.Ground } = {}
	for i, at in times do
		local side = if i % 2 == 0 then -1 else 1
		local dist = range * (i - 0.4) / n + 4
		local g = groundAt(c, origin.pos + fwd * dist + right * side * (2.5 + i * 0.9))
		feet[i] = g
		local h = 18 + i * 4.5
		local w = 6 + i * 0.7
		local hold = (times[n] - at) + stand - (n - i) * 0.12
		cue(c, at - 0.11, function()
			spire(c, g, {
				h = h,
				w = w,
				hold = math.max(0.8, hold),
				lean = fwd * 0.16 + right * side * 0.18,
				shards = 4,
			})
		end)
		cue(c, at, function()
			if not ArtKit.seen(c, g.pos) then
				return
			end
			burst(c, g, w * 0.9, 3)
			for _ = 1, ArtKit.n(c, 4, g.pos, 2) do
				local a = rnd(0, TAU)
				lump(
					g.pos + UP * rnd(4, h * 0.6),
					Vector3.new(math.cos(a), 0, math.sin(a)) * rnd(14, 30) + UP * rnd(10, 30),
					rnd(1.6, 3)
				)
			end
			-- a warm stone light: a jade one at this strength turned every pillar green in the live game
			ArtKit.light(g.pos + UP * 4, Color3.fromRGB(255, 236, 206), 36, 1.4, 0.25)
			ArtKit.punch(c, g.pos, if i == 1 or i == n then "ultimate" else "heavy", JADE)
		end)
	end
	-- the last one's crown: a ring of spires thrown up round it, leaning out
	cue(c, times[n] + 0.05, function()
		local g = feet[n]
		if not g or not ArtKit.seen(c, g.pos) then
			return
		end
		local count = ArtKit.n(c, 7, g.pos, 4)
		for i = 1, count do
			local a = i / count * TAU + rnd(-0.2, 0.2)
			local out = Vector3.new(math.cos(a), 0, math.sin(a))
			spire(c, groundAt(c, g.pos + out * 9), {
				h = rnd(11, 17),
				w = rnd(3.4, 4.6),
				hold = stand - 0.2,
				lean = out * 0.55,
				delay = i * 0.015,
				shards = 2,
				quiet = true,
			})
		end
		ArtKit.dome(c, { at = g.pos, r0 = 3, r1 = 20, life = 0.4, color = DUST, t0 = 0.7 })
		ArtKit.groundWave(c, g, 12, DUST, 0.45, T.dustSoft, 0.9)
		FX.after(0.2, function()
			dust(c, g.pos + UP * 12, 4, 3)
		end)
	end)
	-- the aftermath: dust hangs along the whole line as the pillars come down, pebbles still falling
	cue(c, times[n] + stand * 0.7, function()
		local life = 3
		every(c, life, 0.12, function(e)
			local left = 1 - e / life
			local at = origin.pos + fwd * rnd(4, range + 6) + right * rnd(-6, 6)
			if ArtKit.seen(c, at) then
				dust(c, at + UP * rnd(1, 6), 1, 1.4 + 1.2 * left)
				if math.random() < left then
					rocks(c, at + UP * rnd(6, 16), -UP, 4, 1, 0.5, 0.6, true)
				end
			end
		end)
	end)
end

-- ------------------------------------------------------------------ F: Rock Surf

-- A slab of the ground carries the caster, ploughing through the earth: plates of crust thrown up and aside along
-- both flanks, rock and dust off the back, a torn furrow left behind.
local function rockSurf(c: Ctx)
	local hitT = c.spec.hitAt
	local seconds = ArtKit.ride(c.spec)
	ArtKit.charge(c, { color = JADE, seconds = hitT, strength = 0.4 })
	cue(c, 0, function()
		local r = ArtKit.root(c)
		if r then
			local g = groundAt(c, r.Position)
			cracks(g, 4, hitT + 3)
			rocks(c, g.pos + UP * 0.4, UP, 12, 4, 0.4, 0.8)
		end
	end)
	cue(c, hitT, function()
		local root = ArtKit.root(c)
		if not root or not ArtKit.seen(c, root.Position) then
			return
		end
		local g0 = groundAt(c, root.Position)
		burst(c, g0, 4.5, 3)
		ArtKit.punch(c, g0.pos, "skill", JADE)
		-- the slab under the feet, nose up, and the rock packed under it
		local drop = root.Size.Y / 2 + 2.6
		local name = if math.random() < 0.5 then "slab_a" else "slab_b"
		ArtTools.staged(name, {
			cf = CFrame.new(0, -drop - 2, 0) * CFrame.Angles(math.rad(90), 0, 0),
			size = Vector3.new(5, 8.5, 1.6),
			color = GRANITE,
			material = SLATE,
			follow = root,
			stages = {
				{
					life = 0.12,
					toCF = CFrame.new(0, -drop, -0.6) * CFrame.Angles(math.rad(80), 0, 0),
					t = 0,
					toT = 0,
					ease = "back",
				},
				{ life = seconds - 0.12, t = 0, toT = 0 },
				{
					life = 0.2,
					toCF = CFrame.new(0, -drop - 2.5, 0) * CFrame.Angles(math.rad(90), 0, 0),
					toT = 0.3,
				},
			},
		})
		for k = 1, 3 do
			local s = rnd(2.2, 3.2)
			ArtTools.staged(crag(), {
				cf = CFrame.new(rnd(-1.4, 1.4), -drop - 1.2, rnd(-2.5, 2.5)) * ArtTools.spinCF(),
				size = Vector3.one * s,
				color = if k % 2 == 0 then DARK else EARTH,
				material = if k % 2 == 0 then SLATE else SOIL,
				follow = root,
				stages = {
					{ life = seconds, t = 0, toT = 0 },
					{ life = 0.2, toSize = Vector3.one * s * 0.5, toT = 1 },
				},
			})
		end
		local heading = ArtKit.basis(c)
		local last = root.Position
		local lastPlate = root.Position
		tick(c, seconds, function()
			local rt = ArtKit.root(c)
			if not rt then
				return
			end
			local d = rt.Position - last
			d = Vector3.new(d.X, 0, d.Z)
			if d.Magnitude > 0.05 then
				heading = d.Unit
			end
			last = rt.Position
			if (rt.Position - lastPlate).Magnitude < 2.6 then
				return
			end
			lastPlate = rt.Position
			local side = heading:Cross(UP)
			local g = groundAt(c, rt.Position)
			if not ArtKit.seen(c, g.pos) then
				return
			end
			-- crust thrown up along both flanks, leaning away from the furrow
			for k = -1, 1, 2 do
				local at = g.pos + side * k * rnd(2.6, 3.6)
				local s = rnd(2.2, 3.4)
				local flat = CFrame.lookAt(at, at + side * k)
				ArtTools.staged(platePiece(), {
					cf = flat - UP * 0.4,
					size = Vector3.new(s, s * 0.24, s),
					color = if math.random() < 0.5 then EARTH else GRANITE,
					material = if math.random() < 0.5 then SOIL else SLATE,
					stages = {
						{
							life = 0.1,
							toCF = CFrame.lookAt(at + UP * s * 0.3, at + side * k)
								* CFrame.Angles(math.rad(rnd(35, 60)), 0, 0),
							t = 0,
							toT = 0,
							ease = "back",
						},
						{ life = 0.9, t = 0, toT = 0 },
						{ life = 0.5, toCF = flat - UP * s * 0.4, t = 0, toT = 0.2, ease = "in" },
					},
				})
				rocks(c, at + UP * 0.5, (side * k + UP).Unit, 16, 2, 0.5, 0.6, true)
			end
			-- the furrow behind: a ridge of turned earth, dust off the back
			if ArtKit.has("ak_mound") then
				local s = rnd(3.2, 4.4)
				ArtTools.staged("ak_mound", {
					cf = CFrame.lookAt(g.pos - UP * 0.2, g.pos + heading)
						* CFrame.Angles(0, rnd(-0.4, 0.4), 0),
					size = Vector3.new(s * 0.6, 0.2, s * 0.6),
					color = EARTH,
					material = SOIL,
					stages = {
						{ life = 0.1, toSize = Vector3.new(s, s * 0.3, s), t = 0, toT = 0 },
						{ life = 1.6, t = 0, toT = 0 },
						{ life = 0.6, toSize = Vector3.new(s, 0.1, s), toT = 0.6 },
					},
				})
			end
			dust(c, g.pos - heading * 2 + UP * 0.8, 1, 1.1)
		end)
	end)
	cue(c, hitT + seconds, function()
		local root = ArtKit.root(c)
		if not root then
			return
		end
		local g = groundAt(c, root.Position)
		burst(c, g, 4, 3)
		ArtKit.punch(c, g.pos, "skill", JADE)
	end)
end

-- ------------------------------------------------------------------ the M1 chain (the earth clips Earth_M1_1..4)

type M1Strike = { part: string, base: string, big: boolean, down: boolean }

local M1: { M1Strike } = {
	{ part = "RightHand", base = "RightUpperArm", big = false, down = false }, -- the heavy straight
	{ part = "LeftHand", base = "LeftUpperArm", big = false, down = false }, -- the hook
	{ part = "RightHand", base = "RightUpperArm", big = false, down = true }, -- the hammer fist, straight down
	{ part = "RightFoot", base = "RightUpperLeg", big = true, down = true }, -- the stomp
}

local function m1(c: Ctx)
	local spec = c.spec
	local idx = math.clamp(spec.index, 1, #M1)
	local m = M1[idx]
	local hitT = spec.hitAt
	local s = if m.big then 1.4 else 1 + (idx - 1) * 0.08
	cue(c, 0, function()
		gauntlet(c, m.part, 1.9 * s, math.max(0.05, hitT * 0.6), hitT + 0.2)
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
		local fwd, right = ArtKit.basis(c)
		local base = ArtKit.part(c, m.base)
		local d = if base and (p - base.Position).Magnitude > 0.1
			then (p - base.Position).Unit
			else fwd
		if m.down or d:Dot(fwd) < 0.2 then
			d = (fwd + UP * 0.1).Unit
		end
		-- the rock off the fist breaks down the line; a spike of stone jabs out past it
		rocks(c, p + d * 0.6, d, 30, math.floor(7 * s), 0.6 * s, 0.6)
		lump(p + d, d * 24 + UP * 10, 1.4 * s)
		dust(c, p + d * 2, 1, 0.8 * s)
		local name = shardPiece()
		local len = 5 * s
		local yaw = rnd(0, TAU)
		ArtTools.staged(name, {
			cf = standing(p, d, len * 0.1, yaw),
			size = Vector3.new(1.3 * s, len * 0.3, 1.3 * s),
			color = GRANITE,
			material = SLATE,
			stages = {
				{
					life = 0.06,
					toCF = standing(p, d, len * 0.5, yaw),
					toSize = Vector3.new(1.5 * s, len, 1.5 * s),
					t = 0,
					toT = 0,
					ease = "expo",
				},
				{ life = 0.16, t = 0, toT = 0 },
				{ life = 0.14, toSize = Vector3.new(0.5, len, 0.5), toT = 1 },
			},
		})
		local g = groundAt(c, r.Position + fwd * (if m.down then 4 else 5))
		if m.big then
			-- the stomp: a spire answers in front, two smaller either side
			spire(c, g, { h = 10, w = 3.6, hold = 0.8, lean = fwd * 0.3 })
			for k = -1, 1, 2 do
				spire(c, groundAt(c, g.pos + right * k * 4 - fwd * 1), {
					h = rnd(5, 7),
					w = 2.4,
					hold = 0.7,
					lean = fwd * 0.2 + right * k * 0.4,
					delay = 0.03,
					shards = 1,
					quiet = true,
				})
			end
			burst(c, g, 4.5, 3)
			ArtKit.punch(c, g.pos, "skill", JADE)
		else
			if m.down then
				spire(c, g, { h = 5, w = 2.2, hold = 0.45, lean = fwd * 0.35, shards = 2 })
			else
				veinFlash(c, groundAt(c, r.Position + fwd * 2), 2.2, 0.3)
			end
			ArtKit.punch(c, p, "light", JADE)
		end
	end)
end

-- ------------------------------------------------------------------ hits

-- Every hit Stone lands: rock breaks on the body, dust bursts off it, the vein blinks; heavy hits and up drive a
-- spike up out of the ground under the victim.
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
		rocks(c, chest, UP, 20 + 5 * s, math.floor(6 * s), 0.45 + 0.1 * s, 1)
		for _ = 1, ArtKit.n(c, math.floor(1 + s), p, 1) do
			lump(
				chest,
				VolumeFX.dir(0.6) * rnd(10, 18) + UP * rnd(8, 16),
				rnd(0.9, 1.4) * math.sqrt(s)
			)
		end
		dust(c, chest, math.max(1, math.floor(s)), 0.8 * s)
		ArtKit.ring(c, {
			at = chest,
			up = if workspace.CurrentCamera then workspace.CurrentCamera.CFrame.LookVector else UP,
			r0 = 0.5,
			r1 = 2.6 * s,
			life = 0.22,
			color = VEIN,
			toColor = JADE,
			height = 0.3,
			t0 = 0.3,
		})
		local g = FX.ground(p, victim)
		if s >= 1.5 then
			spire(c, g, {
				h = 3.5 + 2.2 * s,
				w = 1.4 + 0.6 * s,
				hold = 0.5,
				lean = VolumeFX.dir() * 0.15,
				shards = 2,
			})
		else
			veinFlash(c, g, 1.8 * s, 0.3)
		end
		ArtTools.bodyFlash(kit, c, victim, GRANITE, JADE, 0.35, 0.35)
		if FX.isMine(victim) then
			FX.shake(0.35 * s)
			FX.flash(DUST, 0.05 * s, 0.3)
		end
		FX.others = prev
	end)
end

-- ------------------------------------------------------------------ the module

local MOVES: { [string]: (Ctx) -> () } = {
	rock_punch = rockPunch,
	boulder_toss = boulderToss,
	stone_wall = stoneWall,
	pillar_barrage = pillarBarrage,
	rock_surf = rockSurf,
}

local Stone: ArtsRegistry.ArtModule = {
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
	flies = { boulder_toss = true },
	flight = boulderFlight,
	hit = hit,
	wall = wall,
}

return Stone
