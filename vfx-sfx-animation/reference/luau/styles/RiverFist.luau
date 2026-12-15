--!strict
-- River Fist (the styles and ranged overhaul, 2026-11-12; docs/STYLES_RANGED_OVERHAUL.md, docs/styles/river_fist.md):
-- flowing counters, push hands. Drama tier 3 (Rare): its strikes throw real water off the hands, the water bursts on
-- the release and stays (falling drops, wet ground, a thin mist).
--
-- The style's shape language is the circle. A small thick body of clear water sits coiled on each palm, strings out
-- into a ribbon along the palm's real arc as it swings, and is thrown off on the contact: it flies on the way the hand
-- was going, falls, splashes and wets the ground. Skills close the ribbon into a wheel turning between the palms
-- (Push Hands), wind it into a spiral that flings (Redirect Throw) and draw it back along a cone as streams running
-- into the hand (Current Palm). It is not the Tide Art: no waves, columns or whips of sea, nothing bigger than a
-- body can hold, and nothing here is shared with an Art, a blade class or another style.

local Players = game:GetService("Players")

local Client = script.Parent.Parent
local ArtKit = require(Client.ArtKit)
local FX = require(Client.FX)
local T = require(Client.FXTemplates)
local StyleKit = require(Client.StyleKit)
local VolumeFX = require(Client.VolumeFX)
local WaterFX = require(Client.WaterFX)

type Ctx = StyleKit.Ctx
type Look = StyleKit.Look

local UP = Vector3.yAxis
local TAU = math.pi * 2
local GLASS = Enum.Material.Glass
local MIST = Color3.fromRGB(206, 232, 244)

-- ------------------------------------------------------------------ the striking limbs (from the clips)

-- Where a limb strikes: a body part and how far along its length the point is (0 the middle).
type Limb = { part: string, tip: number }

local L_PALM: Limb = { part = "LeftHand", tip = 0 }
local R_PALM: Limb = { part = "RightHand", tip = 0 }

-- The chain (RiverFist_M1_1..4): the left palm swept flat across the front, the right palm scooped up from the hip
-- to over the left shoulder, the left palm swung round from behind, both palms driven through from a lunge.
local CHAIN: { { Limb } } = { { L_PALM }, { R_PALM }, { L_PALM }, { L_PALM, R_PALM } }
-- Current Palm (RiverFist_C_CurrentPalm): the palm thrust out that draws the current in
local DRAW = R_PALM

-- ------------------------------------------------------------------ small things

local function unit(v: Vector3, default: Vector3): Vector3
	return if v.Magnitude > 1e-4 then v.Unit else default
end

local function outQuad(k: number): number
	local x = math.clamp(k, 0, 1)
	return 1 - (1 - x) * (1 - x)
end

local function palmOf(c: Ctx, s: Limb): Vector3
	local form = c.model:GetAttribute("EB_Form")
	if type(form) ~= "string" or form == "" then
		local p = StyleKit.limb(c, s.part)
		if p and p.Parent then
			return p.CFrame:PointToWorldSpace(Vector3.new(0, p.Size.Y * s.tip, 0))
		end
	end
	return ArtKit.hand(c, s.part)
end

-- The water's colour: the look's clear blue leaning to its deep end (the bright mid alone reads as candy, and
-- clear glass alone vanishes on pale ground).
local function river(look: Look): Color3
	return look.pal.mid:Lerp(look.pal.edge, 0.4)
end

-- The old sprite splash, only while the water kit is not in (or `/eb waterlab off`).
local function plain(at: Vector3, look: Look, scale: number)
	FX.emit(CFrame.new(at), T.waterSplash, {
		count = 1,
		color = FX.ramp(look.pal.core, look.pal.mid),
		scale = scale,
	})
end

-- A splash standing off a point: the kit's crown tipped so the camera behind sees its wall and fingers from the side
-- (seen down its own axis a crown reads as a glass bowl), played fast and cut before it sinks back.
local function splash(at: Vector3, out: Vector3, scale: number, color: Color3)
	WaterFX.crown(at, unit(out + UP * 0.9, UP), scale, color, 1.6, 9)
end

-- fn `delay` seconds from now, drawn as the caster's (ArtKit.cue counts from the cast's start: inside a cue it would
-- land late by the time already gone).
local function later(c: Ctx, delay: number, fn: () -> ())
	ArtKit.cue(c, c.late + delay, fn)
end

-- A thin mist left hanging where water burst (soft sheets, kept faint).
local function mist(c: Ctx, at: Vector3, scale: number)
	ArtKit.sheet(c, at, T.mist, 1, MIST, scale)
end

-- Drops that go on falling for a while after a skill: the water it threw coming back down.
local function rain(c: Ctx, at: Vector3, r: number, seconds: number, each: number)
	if not ArtKit.seen(c, at) then
		return
	end
	local w = river(c.look)
	ArtKit.every(c, seconds, 0.055, function()
		WaterFX.drops({
			at = ArtKit.inDisc(at, r) + UP * (3 + 2.5 * math.random()),
			dir = -UP,
			speed = 6,
			count = each,
			size = 0.42,
			spread = 0.25,
			color = w,
			ignore = c.model,
		})
	end)
end

-- ------------------------------------------------------------------ the water on the palm

type Held = { track: FX.Track?, body: WaterFX.Body? }

-- A body of water held on a palm from `from` to `to`: a small coil turning on the hand while it is still, strung
-- out into a ribbon along the hand's own path once it swings (at least 0.6 thick). At `to` it is thrown (`fall`:
-- every ring keeps the hand's speed, falls and splashes) or handed on to the next piece of the move.
local function ribbon(c: Ctx, s: Limb, from: number, to: number, thick: number, fall: boolean): Held
	local held: Held = {}
	local start = math.max(from, c.late)
	if to - start < 0.04 then
		return held
	end
	ArtKit.cue(c, start, function()
		local part = StyleKit.limb(c, s.part)
		if not part or not ArtKit.seen(c, part.Position) then
			return
		end
		local _, right = ArtKit.basis(c)
		local track = FX.track(part, Vector3.new(0, part.Size.Y * s.tip, 0), 0.45)
		held.track = track
		local span = 0.2 -- seconds of the hand's path the ribbon lies along
		local turn = if s.part:find("Left") then 9 else -9
		local w = river(c.look)
		local still = 1 -- 1 while the hand rests (the water coils on it), 0 once it swings
		local shedAt = 0
		held.body = WaterFX.body({
			update = function(e)
				track.record()
				local speed = (track.at(0) - track.at(0.06)).Magnitude / 0.06
				still = math.clamp(1 - (speed - 3) / 9, 0, 1)
				if speed > 12 and e >= shedAt then
					-- the swing sheds drops off the ribbon's back
					shedAt = e + 0.035 / math.max(FX.quality(), 0.4)
					local prev = FX.others
					FX.others = not c.mine
					WaterFX.drops({
						at = track.at(0.07),
						dir = unit(track.at(0.07) - track.at(0) + UP * 3, UP),
						speed = 7,
						count = 1,
						size = 0.42,
						spread = 0.6,
						color = w,
						ignore = c.model,
						quiet = true,
					})
					FX.others = prev
				end
			end,
			path = function(e, u)
				local a = u * TAU * 1.2 + e * turn
				local r = 0.55 * math.sin(u * math.pi) * still
				return track.at(u * span) + (right * math.cos(a) + UP * math.sin(a)) * r
			end,
			width = function(e)
				return thick * math.clamp(e / 0.09, 0.4, 1)
			end,
			life = to - start,
			color = w,
			highlight = c.pal.core,
			thin = "far",
			ripple = 0.6,
			t = 0.22,
			fall = fall,
			ignore = c.model,
			full = c.mine,
		})
	end)
	return held
end

-- The way a hand is going right now (from its ribbon's track), leaning to `fwd`.
local function swingOf(held: Held, fwd: Vector3): Vector3
	local track = held.track
	if not track then
		return fwd
	end
	local v = track.at(0) - track.at(0.05)
	if v.Magnitude < 0.25 then
		return fwd
	end
	return unit(v.Unit * 0.75 + fwd * 0.6, fwd)
end

-- ------------------------------------------------------------------ the throw (the style's release)

-- The water leaves the hand at `at` the way the strike goes: a burst of real drops that fly, land and wet the
-- ground, and a short splash standing off the palm (about 3 studs across).
local function throwOff(c: Ctx, at: Vector3, dir: Vector3, power: number)
	if not ArtKit.seen(c, at) then
		return
	end
	local look = c.look
	if not WaterFX.on() then
		plain(at, look, power)
		return
	end
	local w = river(look)
	splash(at + dir * 0.6, dir, math.max(1.15, 1.2 * power), w)
	WaterFX.drops({
		at = at,
		dir = unit(dir + UP * 0.35, dir),
		speed = 20 + 7 * power,
		count = ArtKit.n(c, 9 + 5 * power, at, 4),
		size = 0.6,
		spread = 0.5,
		color = w,
		ignore = c.model,
	})
end

-- ------------------------------------------------------------------ a loop of water

type LoopOpts = {
	-- once a frame: the loop's centre
	centre: (e: number) -> Vector3,
	a: Vector3, -- the loop's plane
	b: Vector3,
	radius: (e: number) -> number,
	width: (e: number) -> number,
	turn: number, -- radians a second
	arc: number?, -- the share of a full turn it covers (default 0.94: the head chasing its own tail)
	life: number,
	fall: boolean,
	phase: number?,
}

-- A loop of water turning round a point: a ring held between two hands, a coil round a body.
local function loop(c: Ctx, o: LoopOpts): WaterFX.Body
	local centre = o.centre(0)
	local r = o.radius(0)
	local arc = (o.arc or 0.94) * TAU
	local phase = o.phase or 0
	return WaterFX.body({
		update = function(e)
			centre = o.centre(e)
			r = o.radius(e)
		end,
		path = function(e, u)
			local ang = phase + u * arc + e * o.turn
			return centre + (o.a * math.cos(ang) + o.b * math.sin(ang)) * r
		end,
		width = o.width,
		life = o.life,
		color = river(c.look),
		highlight = c.pal.core,
		thin = "far",
		ripple = 0.5,
		t = 0.22,
		fall = o.fall,
		ignore = c.model,
		full = c.mine,
	})
end

-- ------------------------------------------------------------------ what stays (the aftermath)

-- The ground under a skill is left wet: a big dark patch with smaller ones round it, drying out.
local function soakGround(c: Ctx, g: FX.Ground, r: number, life: number)
	if not g.hit or not ArtKit.seen(c, g.pos) then
		return
	end
	WaterFX.wet(g.pos, g.normal, r * 2, life + 1.5)
	for i = 1, 3 do
		WaterFX.wet(ArtKit.inDisc(g.pos, r), g.normal, r * (0.45 + 0.2 * i), life + 1)
	end
end

-- ------------------------------------------------------------------ the wind-up skills share

-- Beads of water drawn up off the ground to the hands through a wind-up.
local function gather(c: Ctx, seconds: number, reach: number)
	ArtKit.cue(c, 0.03, function()
		local root = ArtKit.root(c)
		if not root or not ArtKit.seen(c, root.Position) then
			return
		end
		local left = seconds - math.max(c.late, 0.03)
		if left < 0.08 then
			return
		end
		local w = river(c.look)
		local g = ArtKit.ground(c, root.Position)
		ArtKit.every(c, left - 0.04, 0.03, function()
			local hands = ArtKit.hands(c)
			local p = ArtKit.inDisc(g.pos, reach) + UP * 0.25
			VolumeFX.puff({
				at = p,
				vel = (hands - p) * 3.4,
				size = 0.34,
				toSize = 0.16,
				life = 0.26,
				colors = { w, w },
				alpha = { 0.25, 0.1, 0.5 },
				material = GLASS,
				minor = true,
			})
		end)
	end)
end

-- ------------------------------------------------------------------ M1: four circling palms

local function m1(c: Ctx)
	local spec = c.spec
	local limbs = CHAIN[math.clamp(spec.index, 1, #CHAIN)]
	local H = spec.hitAt
	local fin = spec.finisher
	local power = if fin then 1.35 else 1
	local held: { Held } = {}
	for i, s in limbs do
		held[i] = ribbon(c, s, 0.02, H + 0.02, if fin then 1.05 else 0.85, true)
	end
	ArtKit.cue(c, H, function()
		local fwd = ArtKit.basis(c)
		local mid = Vector3.zero
		for _, s in limbs do
			mid += palmOf(c, s) / #limbs
		end
		if fin and ArtKit.seen(c, mid) and WaterFX.on() then
			-- (the ground in front is wet before the drops land: a patch on top of a live one is skipped)
			local g = ArtKit.ground(c, mid + fwd * 3)
			if g.hit then
				WaterFX.wet(g.pos, g.normal, 4.2, 3)
			end
		end
		for i, s in limbs do
			throwOff(c, palmOf(c, s), swingOf(held[i], fwd), power)
		end
		if fin and ArtKit.seen(c, mid) and WaterFX.on() then
			-- the finisher: one step bigger. The two ribbons close into one ring of water pushed through the target,
			-- opening as it goes
			local _, right = ArtKit.basis(c)
			local from = mid + fwd * 0.6 + UP * 0.6
			loop(c, {
				centre = function(e)
					return from + fwd * (3 * outQuad(e / 0.22))
				end,
				a = right,
				b = UP,
				radius = function(e)
					return 0.9 + 1.8 * outQuad(e / 0.22)
				end,
				width = function(e)
					return 0.95 - 0.3 * math.clamp(e / 0.22, 0, 1)
				end,
				turn = 7,
				life = 0.22,
				fall = true,
			})
		end
	end)
end

-- ------------------------------------------------------------------ Z: Push Hands (a counter stance)

-- Who is standing in Push Hands right now on this screen: the counter's hit (`hit`, id push_hands) finds the stance
-- it came from and snaps its water out.
type Stance = {
	til: number, -- effect time the stance (and a late counter hit) is over
	snap: ((target: Vector3) -> ())?,
}
local stances: { [Model]: Stance } = setmetatable({}, { __mode = "k" }) :: any

-- The water comes up with both palms through the wind-up. On the hit frame it closes into a wheel standing in front
-- of the fighter, across the view: a ring of water turning slowly with the hands, a thin sheet held inside it, the
-- line of the two palms curling through. It turns for exactly the counter window and reads as waiting; when the
-- window shuts with nothing caught the wheel is let go and falls at the feet. A caught blow snaps it out: the ring
-- bursts open and one lash of water goes over into whoever struck.
local function pushHands(c: Ctx)
	local spec = c.spec
	local pal = c.pal
	local look = c.look
	local H = spec.hitAt
	local window = if spec.counterWindow > 0
		then spec.counterWindow
		else math.max(spec.activeFor, 0.3)
	local t0 = FX.now() - c.late -- effect time the cast began
	local stance: Stance = { til = t0 + H + window + 0.4 }
	stances[c.model] = stance
	ribbon(c, L_PALM, 0.03, H, 0.8, false)
	ribbon(c, R_PALM, 0.03, H, 0.8, false)
	gather(c, H, 3)

	ArtKit.cue(c, H, function()
		local root = ArtKit.root(c)
		local left = window - math.max(0, c.late - H)
		if not root or left < 0.06 or not ArtKit.seen(c, root.Position) then
			return
		end
		if not WaterFX.on() then
			plain(ArtKit.hands(c), look, 1.4)
			return
		end
		local fwd, right = ArtKit.basis(c)
		-- the clip's hands go round a circle about 4.4 studs across, a little right of the middle (Gen_RfZb_6); the
		-- ring stands just outside them, so the camera behind sees it all the way round the fighter
		local R = 2.45
		local w = river(look)
		local function centre(): Vector3
			return root.Position + right * 0.3 + UP * 0.3 + fwd * 1.9
		end
		local grow = function(e: number): number
			return 0.45 + 0.55 * outQuad(e / 0.1)
		end
		local g = ArtKit.ground(c, centre())
		if g.hit then
			WaterFX.wet(g.pos, g.normal, 3.6, 3)
		end
		-- the ring, turning the way the hands go
		local rim = loop(c, {
			centre = centre,
			a = right,
			b = UP,
			radius = function(e)
				return R * grow(e)
			end,
			width = function(e)
				return 0.95 * grow(e)
			end,
			turn = 3.4,
			life = left,
			fall = true,
		})
		-- the line of the two palms curling through it (an S), turning the same way
		local mid = centre()
		local scale = grow(0)
		local swirl = WaterFX.body({
			update = function(e)
				mid = centre()
				scale = grow(e)
			end,
			path = function(e, u)
				local th = e * 3.4 + 0.6
				local s = u * 2 - 1
				local ax = right * math.cos(th) + UP * math.sin(th)
				local bx = UP * math.cos(th) - right * math.sin(th)
				return mid + (ax * (s * R * 0.86) + bx * (math.sin(s * math.pi) * R * 0.4)) * scale
			end,
			width = function(e)
				return 0.7 * grow(e)
			end,
			life = left,
			color = w,
			highlight = pal.core,
			thin = "far",
			ripple = 0.35,
			t = 0.22,
			fall = true,
			ignore = c.model,
			full = c.mine,
		})
		-- the sheet held inside the ring: thin tinted glass, small enough never to read as a bubble
		local sheet = FX.mesh("cylinder", {
			follow = root,
			cf = root.CFrame:ToObjectSpace(ArtKit.alongX(mid, fwd)),
			size = Vector3.new(0.14, R * 0.9, R * 0.9),
			toSize = Vector3.new(0.14, R * 1.7, R * 1.7),
			color = w,
			material = GLASS,
			t = 0.5,
			toT = 1,
			fadeAt = 0.88,
			life = left,
			sizeEase = "expo",
		})
		-- it drips while it waits
		local dripping = ArtKit.every(c, left - 0.03, 0.06, function()
			local a = math.random() * TAU
			WaterFX.drops({
				at = centre() + (right * math.cos(a) + UP * math.sin(a)) * R,
				dir = -UP,
				speed = 3,
				count = 1,
				size = 0.4,
				spread = 0.3,
				color = w,
				ignore = c.model,
				quiet = true,
			})
		end)

		stance.snap = function(target: Vector3)
			stance.snap = nil
			rim.stop(false)
			swirl.stop(false)
			dripping.stop()
			FX.release(sheet)
			local from = centre()
			local d = unit(target - from, fwd)
			local side = unit(d:Cross(UP), right)
			local rise = side:Cross(d)
			-- (wet first: a patch on top of a live one is skipped, and the drops are about to land)
			local tg = ArtKit.ground(c, target)
			soakGround(c, tg, 3.2, 2.2)
			-- the ring bursts open across the view
			loop(c, {
				centre = function()
					return from
				end,
				a = right,
				b = UP,
				radius = function(e)
					return R * (1 + 1.25 * outQuad(e / 0.18))
				end,
				width = function(e)
					return 0.95 - 0.35 * math.clamp(e / 0.18, 0, 1)
				end,
				turn = 10,
				life = 0.18,
				fall = true,
			})
			-- one lash of water from between the palms up over into whoever struck, uncoiling as it goes
			local span = (target - from).Magnitude
			WaterFX.body({
				path = function(e, u)
					local reach = outQuad(e / 0.08)
					local k = u * reach
					local p = from:Lerp(target, k)
						+ UP * (math.sin(k * math.pi) * (1.6 + 0.2 * span))
					local a = u * TAU * 2 - e * 34
					local r = 0.8 * math.sin(u * math.pi) * (1 - 0.6 * reach)
					return p + (side * math.cos(a) + rise * math.sin(a)) * r
				end,
				width = function(e)
					return 1.3 - 0.35 * math.clamp(e / 0.22, 0, 1)
				end,
				life = 0.22,
				color = w,
				highlight = pal.core,
				thin = "far",
				ripple = 0.7,
				t = 0.2,
				fall = true,
				ignore = c.model,
				full = c.mine,
			})
			ArtKit.punch(c, from, "skill", pal.mid)
			later(c, 0.07, function()
				-- where it lands: a tall splash, a ring of water thrown open round the body, a burst of drops
				splash(target - UP * 0.4, -d, 2.5, w)
				loop(c, {
					centre = function(e)
						return target + UP * (0.4 + 1.2 * outQuad(e / 0.2))
					end,
					a = side,
					b = d,
					radius = function(e)
						return 1.2 + 2.3 * outQuad(e / 0.2)
					end,
					width = function(e)
						return 0.9 - 0.3 * math.clamp(e / 0.2, 0, 1)
					end,
					turn = -12,
					life = 0.2,
					fall = true,
				})
				WaterFX.drops({
					at = target,
					dir = unit(d * 0.5 + UP, UP),
					speed = 28,
					count = ArtKit.n(c, 24, target, 8),
					size = 0.65,
					spread = 0.7,
					color = w,
					ignore = c.model,
				})
				ArtKit.punch(c, target, "heavy", pal.mid)
				ArtKit.light(target + UP, pal.mid, 12, 1, 0.25)
				mist(c, target + UP * 0.8, 0.8)
				rain(c, target, 3.2, 1.4, 1)
			end)
		end
	end)
end

-- A counter landed on `at` (the blow's owner): the nearest live stance snaps its water out into them.
local function snapOut(at: Vector3): boolean
	local now = FX.now()
	local best: Stance? = nil
	local bestD = 18
	for model, st in stances do
		local root = FX.rootOf(model)
		if st.snap and now <= st.til and root then
			local d = (root.Position - at).Magnitude
			if d < bestD then
				best, bestD = st, d
			end
		end
	end
	local snap = if best then best.snap else nil
	if snap then
		snap(at)
		return true
	end
	return false
end

-- ------------------------------------------------------------------ X: Redirect Throw

-- Both palms carry water through the catch. On the hit frame it winds out into a spiral: two strands turning round
-- the line of the throw the way the arms go, opening wide round the target at the far end, then flung on (every
-- ring keeps its turn, so the water leaves in a wheel of spray). The line of the throw is left wet, with drops
-- still falling.
local function redirectThrow(c: Ctx)
	local spec = c.spec
	local pal = c.pal
	local look = c.look
	local H = spec.hitAt
	ribbon(c, L_PALM, 0.03, H, 0.9, false)
	ribbon(c, R_PALM, 0.03, H, 0.9, false)
	gather(c, H, 3.2)
	ArtKit.cue(c, H, function()
		local root = ArtKit.root(c)
		if not root then
			return
		end
		local fwd, right = ArtKit.basis(c)
		local from = ArtKit.hands(c) + fwd * 0.4
		local L = math.clamp(spec.range, 5, 9)
		local far = from + fwd * L
		if not ArtKit.seen(c, from) then
			return
		end
		if not WaterFX.on() then
			plain(far, look, 2)
			return
		end
		local w = river(look)
		-- (wet first: a patch on top of a live one is skipped, and the drops are about to land)
		soakGround(c, ArtKit.ground(c, far), 3.6, 2.4)
		local g2 = ArtKit.ground(c, from + fwd * (L * 0.45))
		if g2.hit then
			WaterFX.wet(g2.pos, g2.normal, 4.4, 3.4)
		end
		local life = 0.4
		for k = 0, 1 do
			local phase = k * math.pi
			WaterFX.body({
				path = function(e, u)
					local reach = outQuad(e / 0.12)
					local p = from + fwd * (u * L * reach) + UP * (0.9 * u)
					local a = phase + u * TAU * 1.4 - e * 13
					local r = (0.5 + 3.1 * u) * (0.4 + 0.6 * reach)
					return p + (right * math.cos(a) + UP * math.sin(a)) * r
				end,
				width = function(e)
					return (if k == 0 then 1.25 else 0.9) * math.clamp(e / 0.06, 0.5, 1)
				end,
				life = life,
				color = w,
				highlight = pal.core,
				thin = "near",
				ripple = 0.6,
				t = 0.2,
				fall = true,
				ignore = c.model,
				full = c.mine,
			})
		end
		ArtKit.punch(c, from, "skill", pal.mid)
		-- the far end, where the turn lets go: a tall splash and the water flung on
		later(c, 0.11, function()
			splash(far - UP * 0.6, fwd * 0.4, 2.7, w)
			WaterFX.drops({
				at = far + UP * 0.9,
				dir = unit(fwd + UP * 0.7, fwd),
				speed = 31,
				count = ArtKit.n(c, 26, far, 8),
				size = 0.65,
				spread = 0.65,
				color = w,
				ignore = c.model,
			})
			ArtKit.punch(c, far, "heavy", pal.mid)
			ArtKit.light(far + UP, pal.mid, 12, 1, 0.25)
		end)
		-- what stays: a thin mist over the wet line, drops coming back down
		later(c, 0.3, function()
			mist(c, far + UP * 0.8, 0.9)
			rain(c, from + fwd * (L * 0.7), 3.8, 1.5, 1)
		end)
	end)
end

-- ------------------------------------------------------------------ C: Current Palm (the style's biggest)

-- The palm goes out and the water on it thins to a thread. On the hit frame the whole cone answers (drawn at its real
-- size: spec.range long, spec.angle wide): water leaps up along its far edge and runs back into the palm in tall
-- arching streams, their tails following them in, while ribs of water are dragged in along the ground under them;
-- what was drawn in turns on the palm as one fat coil and is let fall at the feet. The cone's ground is left wet.
local function currentPalm(c: Ctx)
	local spec = c.spec
	local pal = c.pal
	local look = c.look
	local H = spec.hitAt
	ribbon(c, DRAW, 0.03, H, 0.8, false)
	gather(c, H, 4)
	ArtKit.cue(c, H, function()
		local root = ArtKit.root(c)
		if not root or not ArtKit.seen(c, root.Position) then
			return
		end
		local fwd, right = ArtKit.basis(c)
		local reach = math.max(spec.range, 6)
		local half = math.rad(math.clamp(if spec.angle > 0 then spec.angle else 50, 20, 120) / 2)
		local feet = ArtKit.ground(c, root.Position)
		local floor = if feet.hit then feet.pos.Y else root.Position.Y - 3
		local palm = palmOf(c, DRAW)
		if not WaterFX.on() then
			plain(palm + fwd * 2, look, 2.4)
			return
		end
		local w = river(look)
		local streams = if FX.quality() < 0.55 or not c.mine then 3 else 5
		local IN, TAIL = 0.2, 0.36 -- seconds the heads take to reach the palm, and the tails to follow them in
		local life = IN + TAIL
		local farPts: { Vector3 } = {}
		local outs: { Vector3 } = {}
		for k = 1, streams do
			local f = if streams == 1 then 0 else (k - 1) / (streams - 1) * 2 - 1 -- -1 .. 1 across the cone
			local a = f * half
			local out = fwd * math.cos(a) + right * math.sin(a)
			local farAt = root.Position + out * reach
			farPts[k] = Vector3.new(farAt.X, floor + 0.5, farAt.Z)
			outs[k] = out
		end
		-- (wet first: a patch on top of a live one is skipped, and the drops are about to land)
		if feet.hit then
			for k = 1, streams do
				WaterFX.wet(farPts[k] - UP * 0.5, feet.normal, 3.4, 4)
				local midAt = root.Position + outs[k] * (reach * 0.55)
				WaterFX.wet(Vector3.new(midAt.X, floor, midAt.Z), feet.normal, 3.8, 4.2)
			end
		end
		for k = 1, streams do
			local farAt, out = farPts[k], outs[k]
			local edge = k == 1 or k == streams
			local side = unit(out:Cross(UP), right)
			-- the middle streams stand tallest: an arch the camera behind sees over the fighter's head
			local lift = (if edge then 4.2 else 6) + 0.8 * math.random()
			local ph = math.random() * TAU
			local hand = palm
			WaterFX.body({
				update = function()
					hand = palmOf(c, DRAW)
				end,
				path = function(e, u)
					-- u = 0 the head (it reaches the palm at IN), 1 the tail (it leaves the far edge at IN)
					local head = outQuad(e / IN)
					local tail = math.clamp((e - IN * 0.7) / TAIL, 0, 1)
					local s = head + (tail * tail - head) * u -- 0 at the far edge, 1 at the palm
					local p = farAt:Lerp(hand, s)
					local arch = math.sin(s * math.pi)
					return p
						+ UP * (arch * lift)
						+ side * (math.sin(s * 8 - e * 20 + ph) * 0.6 * arch)
				end,
				width = function(e)
					local fade = 1 - 0.4 * math.clamp((e - IN) / TAIL, 0, 1)
					return (if edge then 1.35 else 1.15) * math.clamp(e / 0.05, 0.4, 1) * fade
				end,
				life = life,
				color = w,
				highlight = pal.core,
				thin = "far",
				ripple = 0.7,
				t = 0.2,
				fall = false,
				ignore = c.model,
				full = c.mine,
			})
		end
		-- ribs of water lying across the cone are dragged in along the ground, one after the other, from its far
		-- edge to the feet (the cone's real width all the way in)
		local ribs = if c.mine and FX.quality() >= 0.55 then 2 else 1
		for k = 1, ribs do
			later(c, (k - 1) * 0.16, function()
				local sweep = 0.42
				WaterFX.body({
					path = function(e, u)
						local r = reach - (reach - 2.6) * math.clamp(e / sweep, 0, 1) ^ 1.6
						local a = (u * 2 - 1) * half
						local p = root.Position + (fwd * math.cos(a) + right * math.sin(a)) * r
						return Vector3.new(p.X, floor + 0.45 + 0.55 * math.sin(u * math.pi), p.Z)
					end,
					width = function(e)
						return 1.05 * math.clamp(e / 0.05, 0.4, 1)
					end,
					life = sweep,
					color = w,
					highlight = pal.core,
					thin = "far",
					ripple = 0.8,
					t = 0.2,
					fall = true,
					ignore = c.model,
					full = c.mine,
				})
			end)
		end
		-- the far edge leaps up, and drops are dragged in along the cone with the current
		WaterFX.drops({
			at = farPts,
			dir = unit(-fwd * 0.35 + UP, UP),
			speed = 30,
			count = ArtKit.n(c, 30, root.Position + fwd * reach, 10),
			size = 0.66,
			spread = 0.35,
			color = w,
			ignore = c.model,
		})
		ArtKit.every(c, life - 0.05, 0.035, function()
			local a = (math.random() * 2 - 1) * half
			local out = fwd * math.cos(a) + right * math.sin(a)
			local p = root.Position + out * (reach * (0.35 + 0.6 * math.random()))
			WaterFX.drops({
				at = Vector3.new(p.X, floor + 0.4, p.Z),
				dir = unit(-out + UP * 0.6, UP),
				speed = 18,
				count = 1,
				size = 0.5,
				spread = 0.2,
				color = w,
				ignore = c.model,
				quiet = true,
			})
		end)
		mist(c, root.Position + fwd * (reach * 0.6) - UP * 1.6, 0.9)
		ArtKit.punch(c, root.Position + fwd * (reach * 0.5), "heavy", pal.mid)

		-- what it drew in: one fat coil turning on the palm, swelling as the streams arrive, then let fall
		local at = palm
		later(c, IN * 0.6, function()
			loop(c, {
				centre = function()
					at = palmOf(c, DRAW) + fwd * 0.5
					return at
				end,
				a = right,
				b = UP,
				radius = function(e)
					return 0.6 + 1.0 * outQuad(e / 0.3)
				end,
				width = function(e)
					return 0.7 + 0.6 * outQuad(e / 0.3)
				end,
				turn = -11,
				life = IN * 0.4 + TAIL + 0.1,
				fall = true,
			})
		end)
		later(c, life + 0.12, function()
			local g = ArtKit.ground(c, at)
			soakGround(c, g, 3, 2.5)
			throwOff(c, at, unit(fwd * 0.4 - UP, -UP), 1.5)
			if g.hit then
				WaterFX.crown(g.pos, g.normal, 1.9, w, 1.2)
			end
			mist(c, at, 0.7)
			rain(c, root.Position + fwd * (reach * 0.5), reach * 0.4, 1.3, 1)
		end)
	end)
end

-- ------------------------------------------------------------------ the hit on the body

local POWER: { [string]: number } = {
	push_hands = 1.8,
	redirect_throw = 1.8,
	current_palm = 1.6,
}
local BY_TIER: { [string]: number } = { light = 1, skill = 1.4, heavy = 1.6, finisher = 1.35 }

-- A coil of water wound round `victim` that goes with it (a thrown body carries it off), then falls.
local function wrap(
	victim: Model,
	look: Look,
	a: Vector3,
	b: Vector3,
	radius: number,
	turn: number,
	life: number
)
	local root = FX.rootOf(victim)
	if not root then
		return
	end
	local track = FX.track(root, Vector3.new(0, 0.3, 0), 0.4)
	WaterFX.body({
		update = function()
			track.record()
		end,
		path = function(e, u)
			local ang = u * TAU * 1.4 + e * turn
			local r = radius * (0.7 + 0.5 * outQuad(e / life))
			return track.at(u * 0.07) + (a * math.cos(ang) + b * math.sin(ang)) * r
		end,
		width = function(e)
			return 0.95 * math.clamp(e / 0.05, 0.4, 1)
		end,
		life = life,
		color = river(look),
		highlight = look.pal.core,
		thin = "far",
		ripple = 0.6,
		t = 0.2,
		fall = true,
		ignore = victim,
		full = true,
	})
end

-- A soaked body drips for a while.
local function drip(victim: Model, look: Look, seconds: number)
	local others = FX.others
	local w = river(look)
	local nextAt = 0
	FX.tick(seconds, function(e)
		if e < nextAt then
			return
		end
		nextAt = e + 0.13 / math.max(FX.quality(), 0.35)
		local torso = FX.partOf(victim, "UpperTorso") or FX.rootOf(victim)
		if not torso or torso.Parent == nil then
			return
		end
		local prev = FX.others
		FX.others = others
		WaterFX.drops({
			at = torso.Position + Vector3.new(math.random() - 0.5, 0.4, math.random() - 0.5) * 1.6,
			dir = -UP,
			speed = 3,
			count = 1,
			size = 0.4,
			spread = 0.4,
			color = w,
			ignore = victim,
			quiet = e < seconds * 0.5,
		})
		FX.others = prev
	end)
end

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
	local id = if type(spec) == "table" then spec.id else nil
	local power = (if type(id) == "string" then POWER[id] else nil) or BY_TIER[tier] or 1
	local cam = workspace.CurrentCamera
	local toCam = if cam then unit(cam.CFrame.Position - at, Vector3.zAxis) else Vector3.zAxis
	local prev = FX.others
	FX.others = not full

	-- a counter is drawn by the stance it came from: its wheel snaps out into this body
	if id == "push_hands" and snapOut(at) then
		FX.others = prev
		return
	end
	if not WaterFX.on() then
		plain(at, look, power)
		FX.others = prev
		return
	end
	local w = river(look)
	local skill = power > 1.2
	if skill then
		-- (wet first: a patch on top of a live one is skipped, and the drops are about to land)
		local g = FX.ground(at, victim)
		if g.hit then
			WaterFX.wet(g.pos, g.normal, 4.5, 3.5)
		end
	end
	-- the slap: a splash standing off the body on this screen's side (leaning away, so its wall shows and never its
	-- bowl), drops thrown up and back
	splash(at + toCam * 0.8 - UP * 0.3, -toCam * 0.45, math.max(1.25, 1.25 * power), w)
	WaterFX.drops({
		at = at + UP * 0.5,
		dir = unit(UP + toCam * 0.5, UP),
		speed = 16 + 6 * power,
		count = FX.count(8 + 5 * power, detail, 3),
		size = 0.6,
		spread = 0.8,
		color = w,
		ignore = victim,
	})

	if id == "redirect_throw" then
		-- the throw: its own force wound round it, a coil that goes with the body as it flies
		local side = unit(toCam:Cross(UP), Vector3.xAxis)
		wrap(victim, look, side, unit(UP + toCam * 0.35, UP), 2.1, 16, 0.42)
	elseif id == "current_palm" then
		-- the current has it: a coil round the waist dragged in with the body, and it comes out soaked
		wrap(victim, look, Vector3.xAxis, Vector3.zAxis, 1.9, -12, 0.38)
		drip(victim, look, 2.2)
	end
	FX.others = prev
end

-- ------------------------------------------------------------------ the module

local function cast(c: Ctx)
	local id = c.spec.id
	if id == "push_hands" then
		pushHands(c)
	elseif id == "redirect_throw" then
		redirectThrow(c)
	elseif id == "current_palm" then
		currentPalm(c)
	else
		-- a move added later: the right palm still carries its water and throws it on the hit frame
		local H = c.spec.hitAt
		local held = ribbon(c, R_PALM, 0.02, H + 0.02, 0.9, true)
		ArtKit.cue(c, H, function()
			local fwd = ArtKit.basis(c)
			throwOff(c, palmOf(c, R_PALM), swingOf(held, fwd), 1.4)
		end)
	end
end

return {
	m1 = m1,
	cast = cast,
	hit = hit,
}
