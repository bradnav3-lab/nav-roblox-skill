--!strict
-- The dual blades class's moves (the blades overhaul, 2026-11-10; docs/BLADES_OVERHAUL.md section 4,
-- docs/blades/dual_blades.md): Z Whirling Pair (three pulses round the body) and X Crossing Dash (a dash that cuts
-- twice), for the Twin Daggers and any pair added later. One move, four sizes: the pair's rarity tier (c.tier)
-- picks how big it is drawn and how many layers it has; its look (c.look) gives the colours and what it is made of.
--
-- The pair's shape language is the nick: a thin needle of light where an edge passed, never one big cut but many
-- fast ones, always in twos. Nicks cross into X marks that hang in the air a beat and then burst; wound round the
-- body they are the whirl, with two spirals turning through them (one for each blade). Nothing here is shared with
-- another class or an Art.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Client = script.Parent.Parent
local ArtKit = require(Client.ArtKit)
local BladeKit = require(Client.BladeKit)
local FX = require(Client.FX)
local T = require(Client.FXTemplates)
local VolumeFX = require(Client.VolumeFX)
local WaterFX = require(Client.WaterFX)

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AnimIds = require(Shared.AnimIds)
local StandIns = require(Shared.StandIns)

type Ctx = BladeKit.Ctx
type Look = BladeKit.Look

local WHITE = Color3.new(1, 1, 1)
local UP = Vector3.yAxis
local NEON = Enum.Material.Neon
local GLASS = Enum.Material.Glass
local TAU = math.pi * 2
local BEAT = { "light", "skill", "heavy", "heavy" }

local by = BladeKit.by

-- ------------------------------------------------------------------ small things

local function norm(v: Vector3, default: Vector3): Vector3
	return if v.Magnitude > 1e-4 then v.Unit else default
end

local function facing(at: Vector3, default: Vector3): Vector3
	local cam = workspace.CurrentCamera
	return if cam then norm(cam.CFrame.Position - at, default) else default
end

local function soil(g: FX.Ground): Color3
	return g.color:Lerp(Color3.fromRGB(216, 202, 172), 0.5)
end

-- What a rarer pair's element is, from its garnish.
type Stuff = "sea" | "frost" | "storm" | "ember" | "glow"
local STUFF: { [string]: Stuff } = {
	drops = "sea",
	spray = "sea",
	coral = "sea",
	frost = "frost",
	arcs = "storm",
	rust = "ember",
	bronze = "ember",
	splinter = "ember",
	leaf = "ember",
	dust = "ember",
}

local function stuffOf(look: Look): Stuff
	return STUFF[look.garnish] or "glow"
end

local function brine(look: Look): Color3
	return look.pal.mid:Lerp(Color3.fromRGB(12, 70, 100), 0.35)
end

-- The left blade's tip. The held model has one Blade part today (the right hand's), so without an off-hand part the
-- left dagger is taken to sit in the left hand the way the right one sits in the right.
local function offTip(c: Ctx): Vector3?
	local tip = BladeKit.tip(c.offBlade)
	if tip then
		return tip
	end
	local main = c.blade
	local rh, lh = ArtKit.part(c, "RightHand"), ArtKit.part(c, "LeftHand")
	if main and main.Parent and rh and lh then
		return (lh.CFrame * rh.CFrame:ToObjectSpace(main.CFrame)):PointToWorldSpace(BladeKit.TIP)
	end
	return nil
end

-- Both blades trail through [from, to] in the pair's gleam (the regular hit's twist, on both hands).
local function trails(c: Ctx, from: number, to: number)
	local start = math.max(from, c.late)
	if to - start < 0.03 then
		return
	end
	ArtKit.cue(c, start, function()
		for _, blade in { c.blade, c.offBlade } do
			if blade and blade.Parent then
				local detail = FX.detail(blade.Position, c.mine)
				if detail > 0 then
					BladeKit.swing(
						blade,
						c.item,
						to - start,
						0.14 + 0.02 * c.tier,
						c.tier >= 3,
						detail
					)
				end
			end
		end
	end)
end

-- The clip's first and last cut markers (Swing .. the last SwingEnd), or a window round the hits.
local function cutSpan(c: Ctx, last: number): (number, number)
	local spec = c.spec
	local name = StandIns.clip(spec.slot, spec.item, spec.move, spec.index)
	local clip: any = if name then (AnimIds.clips :: any)[name] else nil
	local from, to = math.max(0, spec.hitAt - 0.08), last + 0.08
	if clip then
		local a = clip.markers.Swing
		if type(a) == "number" then
			from = math.min(from, a)
		end
		for _, key in { "SwingEnd", "SwingEnd2", "SwingEnd3" } do
			local b = clip.markers[key]
			if type(b) == "number" then
				to = math.max(to, b)
			end
		end
	end
	return from, to
end

-- ------------------------------------------------------------------ the nick (the pair's one shape)

type NickOpts = {
	at: Vector3, -- its middle
	along: Vector3, -- the way the edge went
	len: number,
	w: number, -- its thickness at the middle (it tapers to both points)
	color: Color3, -- the sheath
	life: number,
	hold: number?, -- 0..1 of the life it hangs before fading (default 0.3)
	drift: Vector3?, -- studs it slides over its life
	delay: number?,
	hot: boolean?, -- a white heart (default true)
	from: number?, -- its length at birth as a share (default 0.25: it opens along the cut)
}

-- A nick: a needle of light in the air where an edge passed, white at the heart in a sheath of the pair's colour.
-- It opens along its length in a blink, hangs, and thins away.
local function nick(o: NickOpts)
	local cf = ArtKit.along(o.at, o.along)
	local to = if o.drift then cf + o.drift else nil
	local k = o.from or 0.25
	local hold = o.hold or 0.3
	if o.hot ~= false then
		FX.mesh("orb", {
			cf = cf,
			toCF = to,
			size = Vector3.new(o.w * 0.55, o.len * k, o.w * 0.55),
			toSize = Vector3.new(o.w * 0.4, o.len, o.w * 0.4),
			color = WHITE,
			toColor = o.color,
			t = 0,
			toT = 1,
			fadeAt = hold,
			life = o.life,
			delay = o.delay,
			ease = "expo",
		})
	end
	FX.mesh("orb", {
		cf = cf,
		toCF = to,
		size = Vector3.new(o.w, o.len * k, o.w),
		toSize = Vector3.new(o.w * 0.8, o.len * 1.06, o.w * 0.8),
		color = o.color,
		t = 0.2,
		toT = 1,
		fadeAt = hold,
		life = o.life * 1.1,
		delay = o.delay,
		ease = "expo",
	})
end

-- Two nicks crossed: the pair's mark. `face` is the way the X looks (its normal), `roll` turns it in its plane,
-- the second stroke lands `gap` seconds after the first.
local function cross(
	at: Vector3,
	face: Vector3,
	size: number,
	w: number,
	color: Color3,
	life: number,
	hold: number,
	gap: number,
	roll: number?
)
	local n = norm(face, Vector3.zAxis)
	local side = norm(n:Cross(UP), Vector3.xAxis)
	local up = side:Cross(n)
	local a = math.rad(42) + (roll or 0)
	local d1 = side * math.cos(a) + up * math.sin(a)
	local d2 = -side * math.cos(a) + up * math.sin(a)
	nick({ at = at, along = d1, len = size, w = w, color = color, life = life, hold = hold })
	nick({
		at = at,
		along = d2,
		len = size,
		w = w,
		color = color,
		life = life,
		hold = hold,
		delay = gap,
	})
end

-- A nick breaking: it splits into short nicks flying off across its line.
local function shatter(
	c: Ctx,
	a: Vector3,
	b: Vector3,
	pieces: number,
	w: number,
	color: Color3,
	out: Vector3?
)
	local d = b - a
	if d.Magnitude < 0.5 or not ArtKit.seen(c, a) then
		return
	end
	local dir = d.Unit
	local sideways = norm(dir:Cross(UP), Vector3.xAxis)
	local n = ArtKit.n(c, pieces, a, 2)
	local each = d.Magnitude / n
	for i = 1, n do
		local p = a + dir * (each * (i - 0.5))
		local fly = (
			sideways * (if i % 2 == 0 then 1 else -1)
			+ UP * (math.random() - 0.2)
			+ (out or Vector3.zero)
		).Unit
		nick({
			at = p,
			along = dir,
			len = each * 1.1,
			w = w,
			color = color,
			life = 0.22 + math.random() * 0.12,
			hold = 0.1,
			drift = fly * (2.5 + math.random() * 2.5),
			from = 0.9,
		})
	end
end

-- ------------------------------------------------------------------ what the pair is made of

-- A Rare pair's edges charged through the wind-up: a sheath of light on each blade, its element beading on them.
local function arm(c: Ctx, seconds: number)
	local look = c.look
	local s = stuffOf(look)
	for _, blade in { c.blade, c.offBlade } do
		if blade and blade.Parent and seconds > 0.06 and ArtKit.seen(c, blade.Position) then
			FX.mesh("block", {
				follow = blade,
				cf = CFrame.new(0, 0, -0.05),
				size = Vector3.new(0.3, 0.5, 3.6),
				toSize = Vector3.new(0.6, 1, 3.9),
				color = look.neon,
				t = 0.85,
				toT = 0.4,
				life = seconds,
				ease = "in",
			})
			local edge: BasePart = blade
			ArtKit.every(c, seconds - 0.03, 0.06, function()
				if not edge.Parent then
					return
				end
				local p =
					edge.CFrame:PointToWorldSpace(Vector3.new(0, 0, 1.7 - math.random() * 3.5))
				if s == "storm" then
					ArtKit.bolt(
						c,
						p,
						p + VolumeFX.dir(0) * 1.4,
						{ width = 0.12, color = look.neon, life = 0.07 }
					)
				elseif s == "sea" then
					WaterFX.drops({
						at = p,
						dir = VolumeFX.dir(0.5),
						speed = 5,
						count = 1,
						size = 0.3,
						color = brine(look),
						ignore = c.model,
						quiet = true,
					})
				else
					VolumeFX.puff({
						at = p,
						vel = VolumeFX.dir(0.4) * 3,
						size = 0.3,
						toSize = 0.06,
						life = 0.35,
						colors = { WHITE, look.neon },
						alpha = { 0, 0.2, 1 },
						material = if s == "frost" then GLASS else NEON,
						minor = true,
					})
				end
			end)
		end
	end
end

-- A Rare pair's element leaving a cut: thrown in two thin jets, one each way off the line from a to b.
local function spill(c: Ctx, a: Vector3, b: Vector3, power: number)
	if not ArtKit.seen(c, a) then
		return
	end
	local look = c.look
	local s = stuffOf(look)
	local dir = norm(b - a, UP)
	local sideways = norm(dir:Cross(UP), Vector3.xAxis)
	local pts = { a, a:Lerp(b, 0.25), a:Lerp(b, 0.5), a:Lerp(b, 0.75), b }
	for sgn = -1, 1, 2 do
		local out = (sideways * sgn + UP * 0.7).Unit
		if s == "sea" then
			WaterFX.drops({
				at = pts,
				dir = out,
				speed = 20 * power,
				count = ArtKit.n(c, 8 * power, a, 2),
				size = 0.45,
				spread = 0.3,
				color = brine(look),
				ignore = c.model,
			})
		elseif s == "frost" then
			WaterFX.chunks({
				at = pts,
				dir = out,
				speed = 18 * power,
				count = ArtKit.n(c, 5 * power, a, 2),
				size = 0.5,
				spread = 0.35,
				color = look.pal.mid,
				ignore = c.model,
				rest = 1.3,
			})
		elseif s == "storm" then
			local p = pts[math.random(1, #pts)]
			ArtKit.bolt(c, p, p + out * (3 + 2 * power), {
				width = 0.26,
				color = look.neon,
				life = 0.2,
				flicker = 2,
				branches = 1,
			})
		elseif s == "ember" then
			for _, p in pts do
				BladeKit.shed(look, p, out * 20 * power, ArtKit.n(c, 2, p, 1), true)
			end
		else
			for _, p in pts do
				for _ = 1, ArtKit.n(c, 2 * power, p, 1) do
					VolumeFX.puff({
						at = p,
						vel = (out + VolumeFX.dir(0) * 0.5) * 6 * power,
						size = 0.3,
						toSize = 0.08,
						life = 0.8 + math.random() * 0.6,
						colors = { look.pal.core, look.neon, look.neon },
						alpha = { 0, 0.1, 1 },
						drag = 2.8,
					})
				end
			end
		end
	end
end

-- The element left on the ground at each of `spots` (the ends of the cuts) for `life` seconds.
local function leave(c: Ctx, spots: { Vector3 }, r: number, life: number)
	local look = c.look
	local s = stuffOf(look)
	for i, at in spots do
		local g = ArtKit.ground(c, at)
		if ArtKit.seen(c, g.pos) then
			if s == "sea" then
				if i % 2 == 1 then
					WaterFX.crown(g.pos, g.normal, r * 0.5, brine(look), 1.1)
				end
				WaterFX.wet(g.pos, g.normal, r * 1.8, life + 1.5)
			elseif s == "frost" then
				FX.mesh("decal", {
					tex = "frost",
					cf = FX.onGround(g, math.random() * TAU),
					size = Vector3.new(r, 0.05, r),
					toSize = Vector3.new(r * 2, 0.05, r * 2),
					color = look.pal.mid,
					t = 0.15,
					toT = 1,
					fadeAt = 0.7,
					life = life,
					ease = "expo",
				})
				-- two needles of ice crossed where the cut ended
				for sgn = -1, 1, 2 do
					FX.mesh("fx_shard", {
						cf = CFrame.new(g.pos + UP * 0.9) * CFrame.Angles(0, i, sgn * 0.6),
						size = Vector3.new(0.2, 0.3, 0.2),
						toSize = Vector3.new(0.5, 2.6, 0.5),
						color = look.pal.mid,
						material = GLASS,
						t = 0.2,
						toT = 1,
						fadeAt = 0.85,
						life = life * 0.8,
						ease = "expo",
					})
				end
			elseif s == "storm" then
				ArtKit.every(c, life * 0.5, 0.14, function()
					local p = ArtKit.inDisc(g.pos, r) + UP * 0.3
					ArtKit.bolt(
						c,
						g.pos + UP * 0.3,
						p,
						{ width = 0.18, color = look.neon, life = 0.09, glow = false }
					)
				end)
			else
				ArtKit.every(c, life * 0.6, 0.16, function()
					VolumeFX.puff({
						at = ArtKit.inDisc(g.pos, r) + UP * 0.3,
						vel = Vector3.new(0, 2.5, 0),
						size = 0.32,
						toSize = 0.06,
						life = 0.8,
						colors = { look.pal.core, look.neon },
						alpha = { 0.1, 0.3, 1 },
						minor = true,
					})
				end)
			end
		end
	end
end

-- A glowing X cut into the ground (Uncommon: a dark scar; Legendary: it burns with the pair's light).
local function groundCross(
	c: Ctx,
	g: FX.Ground,
	heading: Vector3,
	size: number,
	life: number,
	lit: boolean
)
	if not ArtKit.seen(c, g.pos) then
		return
	end
	local side = norm(heading:Cross(UP), Vector3.xAxis)
	for sgn = -1, 1, 2 do
		local d = (heading + side * sgn * 0.7).Unit
		local at = g.pos + g.normal * 0.06
		FX.mesh("decal", {
			tex = "scorch",
			cf = CFrame.lookAt(at, at + d),
			size = Vector3.new(1.1, 0.05, size),
			color = Color3.fromRGB(34, 28, 24),
			t = 0.3,
			toT = 1,
			fadeAt = 0.6,
			life = life + 0.4,
		})
		if lit then
			FX.mesh("orb", {
				cf = ArtKit.along(at + UP * 0.1, d),
				size = Vector3.new(0.6, size * 0.4, 0.3),
				toSize = Vector3.new(0.3, size, 0.2),
				color = WHITE,
				toColor = c.look.neon,
				t = 0,
				toT = 1,
				fadeAt = 0.5,
				life = life * 0.7,
				ease = "expo",
			})
		end
	end
end

-- ------------------------------------------------------------------ the wind-up both moves share

-- The blades cross in front of the chest and the crossing gleams; a rarer pair sheds its garnish (Uncommon), arms
-- both edges with its element (Rare), fills the body with its colour inside two closing hoops (Legendary).
local function ready(c: Ctx, seconds: number, r: number)
	local look = c.look
	local tier = c.tier
	ArtKit.cue(c, 0.03, function()
		local root = ArtKit.root(c)
		if not root or not ArtKit.seen(c, root.Position) then
			return
		end
		local left = math.max(0.08, seconds - math.max(c.late, 0.03))
		local g = ArtKit.ground(c, root.Position)
		ArtKit.sheet(c, g.pos + UP * 0.5, T.dustSoft, 1, soil(g), 0.6 + 0.08 * tier)
		-- the gleam where the two edges cross: a small X in front of the hands, held through the wind-up
		local hands = ArtKit.hands(c)
		local face = facing(hands, -ArtKit.basis(c))
		local s = 1.6 + 0.4 * tier
		cross(hands + face * 0.6, face, s, 0.5, look.neon, left, 0.6, left * 0.25)
		if tier >= 2 then
			ArtKit.every(c, left - 0.03, 0.07, function()
				for _, tip in { BladeKit.tip(c.blade) or offTip(c), offTip(c) } do
					BladeKit.shed(look, tip :: Vector3, VolumeFX.dir(0.6) * 6, 1, false)
				end
			end)
		end
		if tier >= 3 then
			arm(c, left)
		end
		if tier >= 4 then
			for sgn = -1, 1, 2 do
				ArtKit.ring(c, {
					at = root.Position,
					up = (UP + ArtKit.basis(c) * 0.45 * sgn).Unit,
					r0 = r,
					r1 = 1.4,
					life = left,
					color = look.neon,
					height = 0.5,
					t0 = 0.3,
					ease = "in",
				})
			end
		end
	end)
	if tier >= 4 then
		ArtKit.charge(c, { color = look.pal.mid, seconds = seconds, strength = 0.7 })
	end
end

-- ------------------------------------------------------------------ Z: Whirling Pair

-- Three pulses round the body. Each is a turn of the pair: nicks wound round the fighter from the blades' own
-- bearings out to the move's reach, two spirals turning through them, a ring racing along the ground to the real
-- radius. X marks are left hanging in the air by every pulse and all burst a beat after the last.
local function whirlingPair(c: Ctx)
	local spec = c.spec
	local look, pal, tier = c.look, c.pal, c.tier
	local times = ArtKit.pulses(spec)
	local H = times[1] or spec.hitAt
	local last = times[#times] or H
	local reach = math.max(spec.radius, 4)
	local body = reach * by(tier, 0.6, 0.72, 0.88, 1.05) -- how far out the whirl itself is drawn
	local w = by(tier, 0.5, 0.55, 0.65, 0.8)
	local len = by(tier, 4, 4.8, 5.8, 7.2)
	local coil = reach * by(tier, 0.5, 0.56, 0.64, 0.72) -- the spirals' radius (wider would swallow the camera behind)
	local stay = by(tier, 0.5, 1, 2.2, 2.8)
	local pause = by(tier, 0.1, 0.13, 0.17, 0.22) -- the hang between the last pulse and the burst
	local s = stuffOf(look)

	local from, to = cutSpan(c, last)
	trails(c, from, to)
	ready(c, H, reach)

	-- the hanging X marks: where, and which way each looks
	local marks: { { at: Vector3, face: Vector3, size: number } } = {}

	for k, t in times do
		local final = k == #times
		ArtKit.cue(c, t, function()
			local root = ArtKit.root(c)
			if not root or not ArtKit.seen(c, root.Position) then
				return
			end
			local center = root.Position
			local g = ArtKit.ground(c, center)
			-- the turn starts from where the right blade is now, and the left one's cuts sit opposite
			local tip = BladeKit.tip(c.blade)
			local bearing = if tip then math.atan2(tip.Z - center.Z, tip.X - center.X) else k * 2.1
			local turns = 1.5
			local sweep = 0.17
			local tilt = (k - 2) * math.rad(by(tier, 10, 13, 16, 20)) -- each pulse's plane leans a different way
			local started = 0
			local count = ArtKit.n(c, by(tier, 7, 9, 11, 14), center, 4)
			ArtKit.tickAs(c, sweep + 0.03, function(e)
				local due = math.min(count, math.floor(e / sweep * count) + 1)
				while started < due do
					started += 1
					local u = started / count
					local a = bearing + u * turns * TAU
					local rr = 2.2 + (body - 2.2) * u
					for sgn = -1, 1, 2 do
						local ang = a + (if sgn > 0 then 0 else math.pi)
						local out = Vector3.new(math.cos(ang), 0, math.sin(ang))
						local tangent = Vector3.new(-math.sin(ang), 0, math.cos(ang))
						local h = math.max(
							-2.2,
							math.sin(ang - bearing) * math.tan(tilt) * rr
								+ (k - 2) * 0.9
								+ sgn * 0.5
						)
						nick({
							at = center + out * rr + UP * h,
							along = (tangent + UP * math.sin(tilt) * math.cos(ang - bearing)).Unit,
							len = len * (0.7 + 0.5 * u),
							w = w,
							color = if sgn > 0 then look.neon else pal.edge:Lerp(look.neon, 0.5),
							life = 0.2 + 0.03 * tier,
							hold = 0.25,
							drift = out * 1.2,
						})
					end
				end
			end)

			-- the two spirals: one for each blade, wound opposite ways through the nicks
			local helix = if ArtKit.has("ak_helix") then "ak_helix" else "fx_spiral"
			local height = by(tier, 4.5, 5.5, 6.5, 8) + (k - 1) * 0.8
			for sgn = -1, 1, 2 do
				FX.mesh(helix, {
					follow = root,
					cf = CFrame.new(0, -3 + height / 2, 0)
						* CFrame.Angles(if sgn > 0 then 0 else math.pi, bearing, 0),
					size = Vector3.new(3, height * 0.6, 3),
					toSize = Vector3.new(coil * 2, height, coil * 2),
					color = if sgn > 0 then pal.core else look.neon,
					toColor = look.neon,
					material = if sgn > 0 then NEON else GLASS,
					t = if sgn > 0 then 0.1 else 0.25,
					toT = 1,
					fadeAt = 0.4,
					life = 0.3 + 0.03 * tier,
					spin = sgn * by(tier, 20, 22, 24, 26),
					ease = "expo",
				})
			end

			-- the ground: a ring to the move's real reach, dust rolled out on the first and last pulses
			ArtKit.ring(c, {
				at = g.pos + g.normal * 0.3,
				up = g.normal,
				r0 = 1.5,
				r1 = reach,
				life = 0.3,
				color = look.neon,
				height = 0.45 + 0.05 * tier,
			})
			if k == 1 then
				ArtKit.groundWave(c, g, reach * 0.6, soil(g), 0.3, nil, 0.4 + 0.07 * tier)
			end

			-- X marks left hanging round the fighter
			local n = ArtKit.n(c, by(tier, 2, 2, 3, 4), center, 1)
			for i = 1, n do
				local a = bearing + (i / n + k * 0.23) * TAU
				local at = center
					+ Vector3.new(math.cos(a), 0, math.sin(a)) * (reach * (0.55 + 0.35 * math.random()))
					+ UP * (math.random() * 3.5 - 0.5)
				local cam = workspace.CurrentCamera
				if cam and (cam.CFrame.Position - at).Magnitude < 8 then
					at = center - (at - center) -- (a mark in the camera's face is a white blur: it goes to the far side)
				end
				local face = facing(at, Vector3.zAxis)
				local size = by(tier, 2.6, 3.2, 4, 5.2)
				local hangFor = (last - t) + pause
				cross(
					at,
					face,
					size,
					w * 0.8,
					look.neon,
					hangFor + 0.12,
					hangFor / (hangFor + 0.12),
					0.04,
					a
				)
				table.insert(marks, { at = at, face = face, size = size })
			end

			if tier >= 3 then
				-- the element thrown off the turn, each blade's side
				local out = Vector3.new(math.cos(bearing), 0, math.sin(bearing))
				spill(c, center + out * (body * 0.7), center + out * body + UP * 1.5, 0.7)
				spill(c, center - out * (body * 0.7), center - out * body + UP * 1.5, 0.7)
			end
			ArtKit.punch(
				c,
				center,
				if final then BEAT[math.clamp(tier, 1, 4)] else "light",
				pal.mid
			)
		end)
	end

	-- a beat after the last pulse, with the blades still: every hanging X bursts at once
	ArtKit.cue(c, last + pause, function()
		local root = ArtKit.root(c)
		if not root or not ArtKit.seen(c, root.Position) then
			return
		end
		local center = root.Position
		local g = ArtKit.ground(c, center)
		local spots: { Vector3 } = {}
		for i, m in marks do
			local side = norm(m.face:Cross(UP), Vector3.xAxis)
			local up = side:Cross(m.face)
			local half = m.size * 0.5
			local d1 = (side + up).Unit
			local d2 = (-side + up).Unit
			shatter(c, m.at - d1 * half, m.at + d1 * half, 3, w * 0.7, look.neon, nil)
			shatter(c, m.at - d2 * half, m.at + d2 * half, 3, w * 0.7, look.neon, nil)
			FX.mesh("ball", {
				cf = CFrame.new(m.at),
				size = Vector3.one * 0.6,
				toSize = Vector3.one * (m.size * 0.4),
				color = WHITE,
				toColor = look.neon,
				t = 0.3,
				toT = 1,
				fadeAt = 0.3,
				life = 0.18,
				ease = "expo",
			})
			BladeKit.shed(
				look,
				m.at,
				(m.at - center).Unit * 12 + UP * 6,
				ArtKit.n(c, 2 + tier, m.at, 1),
				true
			)
			if tier >= 3 and i % 2 == 1 then
				spill(c, m.at - d1 * half, m.at + d1 * half, 0.8)
				table.insert(spots, m.at)
			end
		end
		table.clear(marks)
		ArtKit.punch(c, center, BEAT[math.clamp(tier, 1, 4)], pal.mid)
		if tier >= 2 then
			-- the circle the pair cut, scuffed into the ground
			FX.mesh("decal", {
				tex = "ring",
				cf = FX.onGround(g, math.random() * TAU) * CFrame.new(0, 0.04, 0),
				size = Vector3.new(reach * 2, 0.05, reach * 2),
				color = Color3.fromRGB(40, 34, 30),
				t = 0.35,
				toT = 1,
				fadeAt = 0.6,
				life = stay + 0.4,
			})
		end
		if tier >= 3 then
			leave(c, spots, 3, stay)
		end
		if tier >= 4 then
			-- the whirl's echo: both spirals again, wide and slow, a band of light round the reach, the ground cut
			-- in a star of nicks under the fighter
			local helix = if ArtKit.has("ak_helix") then "ak_helix" else "fx_spiral"
			for sgn = -1, 1, 2 do
				FX.mesh(helix, {
					follow = root,
					cf = CFrame.new(0, 1.5, 0)
						* CFrame.Angles(if sgn > 0 then 0 else math.pi, 0, 0),
					size = Vector3.new(coil * 1.2, 7, coil * 1.2),
					toSize = Vector3.new(coil * 2.3, 11, coil * 2.3),
					color = look.neon,
					t = 0.55,
					toT = 1,
					fadeAt = 0.2,
					life = 0.55,
					spin = sgn * 9,
					ease = "expo",
				})
			end
			ArtKit.ring(c, {
				at = center,
				up = UP,
				r0 = 2,
				r1 = reach * 1.25,
				life = 0.5,
				color = pal.mid,
				toColor = look.neon,
				height = 0.8,
			})
			ArtKit.light(center + UP * 2, pal.mid, 30, 3, 0.4)
			for i = 1, 6 do
				local a = i / 6 * TAU + 0.3
				local d = Vector3.new(math.cos(a), 0, math.sin(a))
				local gp = ArtKit.ground(c, center + d * (reach * 0.55))
				nick({
					at = gp.pos + UP * 0.2,
					along = d,
					len = reach * 0.8,
					w = 0.6,
					color = look.neon,
					life = stay * 0.6,
					hold = 0.5,
				})
				WaterFX.rocks({
					at = gp.pos + UP * 0.3,
					dir = UP + d * 0.5,
					speed = 22,
					count = ArtKit.n(c, 2, gp.pos, 1),
					size = 0.65,
					spread = 0.5,
					color = gp.color,
					material = if gp.hit then gp.material else nil,
					ignore = c.model,
				})
			end
			if s == "glow" or s == "ember" then
				leave(c, { center }, reach * 0.6, stay)
			end
		end
	end)
end

-- ------------------------------------------------------------------ X: Crossing Dash

-- A dash that cuts twice. Each blade leaves a run of nicks down its side of the path; when the dash ends two long
-- strokes are hanging in the air behind the fighter, crossed over the path, and a second X stands open ahead where
-- the blades uncrossed. A beat later both burst.
local function crossingDash(c: Ctx)
	local spec = c.spec
	local look, pal, tier = c.look, c.pal, c.tier
	local H = spec.hitAt
	local D = math.max(spec.activeFor, 0.12)
	local E = H + D
	local w = by(tier, 0.5, 0.6, 0.72, 0.9)
	local half = math.max(spec.width, 5) * by(tier, 0.45, 0.5, 0.6, 0.75) -- how far to each side the strokes start
	local high = by(tier, 3.2, 4, 5, 6.5) -- how high the far ends finish
	local open = by(tier, 9, 11, 13.5, 17) -- the X thrown open at the end
	local pause = by(tier, 0.16, 0.2, 0.26, 0.32) -- the hang before the burst
	local stay = by(tier, 0.5, 1, 2.2, 2.8)

	local from, to = cutSpan(c, E)
	trails(c, from, math.max(to, E + 0.04))
	ready(c, H, 7)

	local startAt: Vector3? = nil
	ArtKit.cue(c, H, function()
		local root = ArtKit.root(c)
		if not root or not ArtKit.seen(c, root.Position) then
			return
		end
		startAt = root.Position
		local fwd, right = ArtKit.basis(c)
		local lastTips: { Vector3? } = { BladeKit.tip(c.blade), offTip(c) }
		ArtKit.every(c, D, 0.022, function()
			local r = ArtKit.root(c)
			if not r then
				return
			end
			-- each blade's own run of nicks, where its tip really is
			for i = 1, 2 do
				local tip = if i == 1 then BladeKit.tip(c.blade) else offTip(c)
				local was = lastTips[i]
				if tip and was then
					local sgn = if (tip - r.Position):Dot(right) >= 0 then 1 else -1
					nick({
						at = tip + right * (sgn * 0.6),
						along = norm(tip - was, fwd) + fwd * 1.5,
						len = by(tier, 3.5, 4.2, 5, 6),
						w = w * 0.8,
						color = if i == 1 then look.neon else pal.edge:Lerp(look.neon, 0.5),
						life = 0.2 + 0.03 * tier,
						hold = 0.3,
						drift = right * (sgn * 0.8),
					})
				end
				lastTips[i] = tip
			end
			local g = ArtKit.ground(c, r.Position)
			ArtKit.sheet(c, g.pos + UP * 0.5, T.dustSoft, 1, soil(g), 0.45 + 0.1 * tier)
			if tier >= 2 then
				-- thin lines of speed pulled back off the shoulders
				for sgn = -1, 1, 2 do
					local p = r.Position
						+ right * (sgn * (1.8 + math.random() * 2))
						+ UP * (math.random() * 3 - 1)
					nick({
						at = p - fwd * 2,
						along = fwd,
						len = by(tier, 0, 5, 6.5, 8),
						w = 0.3,
						color = pal.core,
						life = 0.14,
						hold = 0.1,
						drift = -fwd * 3,
						hot = false,
					})
				end
			end
		end)
	end)

	-- the dash ends: the two strokes are there, crossed over the path, and the blades throw an X open ahead
	local strokes: { { a: Vector3, b: Vector3 } } = {}
	local ahead: { at: Vector3, face: Vector3 }? = nil
	ArtKit.cue(c, E, function()
		local root = ArtKit.root(c)
		if not root or not ArtKit.seen(c, root.Position) then
			return
		end
		local fwd, right = ArtKit.basis(c)
		local endAt = root.Position
		local p0 = startAt or endAt - fwd * spec.dashStuds
		for sgn = -1, 1, 2 do
			-- (the camera behind sits over the first half of the path: the strokes are drawn over the second)
			local a = p0:Lerp(endAt, 0.45) + right * (sgn * half) - UP * 1.6
			local b = endAt - right * (sgn * half) + UP * high
			table.insert(strokes, { a = a, b = b })
			nick({
				at = (a + b) / 2,
				along = b - a,
				len = (b - a).Magnitude,
				w = w * 0.8,
				color = look.neon,
				life = pause + 0.1,
				hold = pause / (pause + 0.1),
				delay = if sgn > 0 then 0.05 else 0,
				from = 0.5,
			})
		end
		local at = endAt + fwd * 2 + UP * 1.4
		ahead = { at = at, face = -fwd }
		cross(at, -fwd, open * 0.75, w * 1.5, look.neon, pause + 0.1, pause / (pause + 0.1), 0.05)
		local g = ArtKit.ground(c, endAt)
		ArtKit.groundWave(c, g, by(tier, 3.5, 4.5, 6, 8), soil(g), 0.28, nil, 0.4 + 0.07 * tier)
		ArtKit.punch(c, endAt, "light", pal.mid)
		if tier >= 4 then
			-- afterimages of the X, each wider and turned a little
			for k = 1, 2 do
				FX.after(0.05 * k, function()
					cross(
						at + fwd * (0.8 * k),
						-fwd,
						open * (0.75 + 0.22 * k),
						w * 0.7,
						pal.edge:Lerp(look.neon, 0.4),
						pause + 0.1,
						0.4,
						0.03,
						math.rad(9 * k)
					)
				end)
			end
		end
	end)

	ArtKit.cue(c, E + pause, function()
		local root = ArtKit.root(c)
		if not root or not ArtKit.seen(c, root.Position) or #strokes == 0 then
			return
		end
		local fwd = ArtKit.basis(c)
		local s1, s2 = strokes[1], strokes[2] or strokes[1]
		local mid = (s1.a + s1.b + s2.a + s2.b) / 4
		for _, s in strokes do
			shatter(c, s.a, s.b, by(tier, 5, 6, 8, 10), w * 0.8, look.neon, nil)
		end
		BladeKit.shed(look, mid, UP * 14, ArtKit.n(c, 3 + 2 * tier, mid, 2), true)
		local x = ahead
		if x then
			-- the open X ahead snaps out to full size and breaks
			cross(x.at + fwd * 1.2, x.face, open, w * 1.7, look.neon, 0.24, 0.2, 0)
			local side = norm(x.face:Cross(UP), Vector3.xAxis)
			local d1 = (side + UP).Unit
			local d2 = (-side + UP).Unit
			FX.after(0.1, function()
				shatter(
					c,
					x.at - d1 * open * 0.5,
					x.at + d1 * open * 0.5,
					4,
					w * 0.7,
					look.neon,
					fwd
				)
				shatter(
					c,
					x.at - d2 * open * 0.5,
					x.at + d2 * open * 0.5,
					4,
					w * 0.7,
					look.neon,
					fwd
				)
			end)
			ArtKit.flare(c, x.at, by(tier, 1.6, 2, 2.6, 3.4), pal.mid, 0.22)
		end
		ArtKit.punch(c, mid, BEAT[math.clamp(tier, 1, 4)], pal.mid)
		local g = ArtKit.ground(c, mid)
		if tier >= 2 then
			ArtKit.ring(c, {
				at = if x then x.at else mid,
				up = fwd,
				r0 = 1,
				r1 = by(tier, 0, 4.5, 6, 8.5),
				life = 0.34,
				color = look.neon,
				height = 0.5,
			})
			groundCross(c, g, fwd, (s1.b - s1.a).Magnitude * 0.8, stay, tier >= 4)
		end
		if tier >= 3 then
			for _, s in strokes do
				spill(c, s.a, s.b, 1)
			end
			leave(c, { s1.a, s2.a, s1.b, s2.b, mid }, 2.6, stay)
		end
		if tier >= 4 then
			ArtKit.ring(c, {
				at = if x then x.at else mid,
				up = fwd,
				r0 = 1.5,
				r1 = 10,
				life = 0.5,
				color = pal.mid,
				toColor = look.neon,
				height = 0.8,
			})
			ArtKit.light(mid, pal.mid, 30, 3, 0.4)
			-- the ground under each stroke thrown up, from the near end to the far
			for i = 1, 5 do
				for _, s in strokes do
					local gp = ArtKit.ground(c, s.a:Lerp(s.b, i / 5))
					FX.after(0.025 * i, function()
						WaterFX.rocks({
							at = gp.pos + UP * 0.3,
							dir = UP,
							speed = 22,
							count = ArtKit.n(c, 2, gp.pos, 1),
							size = 0.65,
							spread = 0.5,
							color = gp.color,
							material = if gp.hit then gp.material else nil,
							ignore = c.model,
						})
					end)
				end
			end
		end
	end)
end

-- ------------------------------------------------------------------ the hit on the victim

-- A skill's hit on the victim's body, in the attacker's pair's look and size. Crossing Dash (and anything this
-- screen can't name: spec is nil for the victim and onlookers) marks it with an X, one stroke for each blade, that
-- hangs a beat and bursts; each Whirling Pair pulse leaves one quick nick at its own slant.
local function hit(
	victim: Model,
	spec: any,
	at: Vector3,
	mine: boolean,
	_tier: string,
	item: string
)
	local me = Players.LocalPlayer.Character
	local full = mine or victim == me
	local detail = FX.detail(at, full)
	if detail <= 0 then
		return
	end
	local look = BladeKit.look(item)
	local tier = BladeKit.tier(item)
	local face = facing(at, Vector3.zAxis)
	local size = by(tier, 3.4, 4.2, 5.4, 7)
	local w = by(tier, 0.5, 0.55, 0.65, 0.85)
	local prev = FX.others
	FX.others = not full
	local whirl = type(spec) == "table" and spec.id == "whirling_pair"
	if whirl then
		local side = norm(face:Cross(UP), Vector3.xAxis)
		local a = math.random() * math.pi
		nick({
			at = at + face * 0.8,
			along = side * math.cos(a) + UP * math.sin(a),
			len = size,
			w = w,
			color = look.neon,
			life = 0.2 + 0.03 * tier,
			hold = 0.3,
		})
		FX.mesh("ball", {
			cf = CFrame.new(at),
			size = Vector3.one * 0.5,
			toSize = Vector3.one * size * 0.4,
			color = WHITE,
			toColor = look.neon,
			t = 0,
			toT = 1,
			fadeAt = 0.3,
			life = 0.15,
			ease = "expo",
		})
	else
		local pause = by(tier, 0.12, 0.15, 0.2, 0.26)
		cross(at + face * 0.8, face, size, w, look.neon, pause + 0.1, pause / (pause + 0.1), 0.07)
		local stuff = stuffOf(look)
		FX.after(pause, function()
			local was = FX.others
			FX.others = not full
			local root = FX.rootOf(victim)
			local p = if root and root.Parent then root.Position + UP * 0.5 else at
			FX.mesh("ball", {
				cf = CFrame.new(p),
				size = Vector3.one * 0.8,
				toSize = Vector3.one * size * 0.6,
				color = WHITE,
				toColor = look.neon,
				t = 0,
				toT = 1,
				fadeAt = 0.3,
				life = 0.2,
				ease = "expo",
			})
			local side = norm(face:Cross(UP), Vector3.xAxis)
			for sgn = -1, 1, 2 do
				local d = (side * sgn + UP).Unit
				for i = 1, FX.count(3, detail, 2) do
					nick({
						at = p + face * 0.8 + d * ((i - 2) * size * 0.3),
						along = d,
						len = size * 0.35,
						w = w * 0.7,
						color = look.neon,
						life = 0.24,
						hold = 0.1,
						drift = (d:Cross(face) * (if i % 2 == 0 then 1 else -1) + face * 0.3) * 2.6,
						from = 0.9,
					})
				end
			end
			if tier >= 2 then
				FX.mesh(if ArtKit.has("ak_torus") then "ak_torus" else "ring", {
					cf = ArtKit.along(p, face),
					size = Vector3.new(1, 0.4, 1),
					toSize = Vector3.new(size * 1.3, 0.15, size * 1.3),
					color = look.neon,
					t = 0.1,
					toT = 1,
					fadeAt = 0.35,
					life = 0.3,
					ease = "expo",
				})
			end
			if tier >= 3 then
				local out = (face * 0.4 + UP * 0.6).Unit
				if stuff == "sea" then
					WaterFX.crown(p, face, size * 0.5, brine(look), 1.2, 9)
					WaterFX.drops({
						at = p,
						dir = out,
						speed = 18,
						count = FX.count(8, detail, 3),
						size = 0.45,
						spread = 0.7,
						color = brine(look),
						ignore = victim,
					})
				elseif stuff == "frost" then
					WaterFX.chunks({
						at = p,
						dir = out,
						speed = 18,
						count = FX.count(7, detail, 3),
						size = 0.5,
						color = look.pal.mid,
						ignore = victim,
						rest = 1.2,
					})
				else
					for _ = 1, FX.count(7, detail, 3) do
						VolumeFX.puff({
							at = p,
							vel = (out + VolumeFX.dir(0.2)) * 8,
							size = 0.45,
							toSize = 0.1,
							life = 0.7 + math.random() * 0.5,
							colors = { WHITE, look.neon, look.neon },
							alpha = { 0, 0.1, 1 },
							drag = 2.5,
						})
					end
				end
			end
			if tier >= 4 then
				cross(
					p + face * 1.2,
					face,
					size * 1.5,
					w * 0.7,
					look.pal.edge:Lerp(look.neon, 0.4),
					0.3,
					0.2,
					0.03,
					0.2
				)
			end
			FX.others = was
		end)
	end
	FX.others = prev
end

-- ------------------------------------------------------------------ the module

local function cast(c: Ctx)
	local id = c.spec.id
	if id == "whirling_pair" then
		whirlingPair(c)
	elseif id == "crossing_dash" then
		crossingDash(c)
	else
		-- a dual blades move added later: both blades still trail through its cut until it gets its own effect
		local from, to = cutSpan(c, c.spec.hitAt)
		trails(c, from, to)
	end
end

return {
	cast = cast,
	hit = hit,
}
