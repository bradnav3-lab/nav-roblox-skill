--!strict
-- Brawler: the starter style's punches, kicks and moves (the styles and ranged overhaul, 2026-11-11;
-- docs/styles/brawler.md, brief docs/STYLES_RANGED_OVERHAUL.md). Tier 1, Common: a trained street fighter's clean
-- technique, nothing elemental and nothing that glows for long. The owner: "I need all the styles to have different
-- animations and vfx for the regular punches". What a Brawler's strikes throw is raw displaced air and the dust of
-- the street, so everything here is one of four things:
--   * the pressure front: a shallow lens of compressed air (a milky shell inside bent glass) rimmed by a bone-white
--     band with a dust-brown shadow band outside it, thrown off the knuckles the way the strike really goes and
--     opening as it flies. From the camera behind it is a disc opening past the fighter's outline;
--   * the limb's wake: the fist's or the boot's real path drawn as a tube of bent air round a pale core, closing
--     behind it;
--   * the knuckle print: a flat white disc for a few frames, face-on to the blow, where it lands;
--   * the street answering: dust kicked off the ground by the foot that drives the strike, grit thrown by a stamp
--     or a skid, a lane of dust torn up under a front, streaks of air beside a dash or up an updraft, scuff marks.
-- No crescents, no rings stacked up a column, no stones jumping out of the ground, no element: those are other
-- styles', the blades' and the Arts'. Bone on pale ground and on sky has no contrast (the first quick check: the
-- glass alone was invisible), so every band is two-tone and every body of air has its milky shell. Times follow the
-- server (spec.hitAt) and the clip's markers; the dash follows the root as it really travels; everything runs on
-- effect time as the caster's.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Client = script.Parent.Parent
local ArtKit = require(Client.ArtKit)
local FX = require(Client.FX)
local T = require(Client.FXTemplates)
local StyleKit = require(Client.StyleKit)
local WaterFX = require(Client.WaterFX)

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AnimIds = require(Shared.AnimIds)
local StandIns = require(Shared.StandIns)

type Ctx = StyleKit.Ctx

local WHITE = Color3.new(1, 1, 1)
local UP = Vector3.yAxis
local FORWARD = Vector3.new(0, 0, -1)
local GLASS = Enum.Material.Glass
local STREET = Color3.fromRGB(214, 196, 162) -- pale street dust

-- which limb strikes on each hit of the chain (the owner's clips: left jab, right hook, right kick) and which foot
-- drives it (the lead foot under the jab, the rear foot pivoting under the hook, the standing foot under the kick)
local CHAIN = { "LeftHand", "RightHand", "RightFoot" }
local DRIVE = { "LeftFoot", "RightFoot", "LeftFoot" }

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

-- The clip's markers for this cast (seconds from its start).
local function marks(c: Ctx): { [string]: number }
	local key = StandIns.clipKey("style", c.style, c.spec.move, 1)
	local name = if key then (AnimIds.bySpec :: any)[key] else nil
	local clip = if name then (AnimIds.clips :: any)[name] else nil
	return if clip and type(clip.markers) == "table" then clip.markers else {}
end

-- The fighter's flat forward now (the root's, or the aim).
local function facing(c: Ctx): Vector3
	local r = ArtKit.root(c)
	return if r then flat(r.CFrame.LookVector, c.dir) else flat(c.dir, FORWARD)
end

-- The tint of bent air: the palette's bone leaning to its shadowed end (clear glass alone reads as a soap bubble).
local function airOf(c: Ctx): Color3
	return c.pal.mid:Lerp(c.pal.edge, 0.3)
end

-- The bone white of the rims and cores (pure white stays white for most of a piece's life).
local function boneOf(c: Ctx): Color3
	return c.pal.core:Lerp(c.pal.mid, 0.5)
end

-- The shadowed side of a band: the palette's edge darkened to a dust brown, so a band reads on pale ground and sky.
local function shadeOf(c: Ctx): Color3
	return c.pal.edge:Lerp(Color3.new(0, 0, 0), 0.42)
end

local function dustOf(g: FX.Ground): Color3
	return if g.hit then g.color:Lerp(STREET, 0.55) else STREET
end

-- Dry ground the street's dust can come off (not open air, not water).
local function dry(g: FX.Ground): boolean
	return g.hit and g.material ~= GLASS
end

-- The yaw that turns a ground decal's long side along d.
local function yawOf(d: Vector3): number
	return math.atan2(d.X, d.Z)
end

-- ------------------------------------------------------------------ pieces

-- One round segment of a limb's wake from p to q, w thick, thinning as it fades (the air closing behind the limb).
local function seg(
	p: Vector3,
	q: Vector3,
	w: number,
	color: Color3,
	toColor: Color3?,
	material: Enum.Material?,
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
		size = Vector3.new(len + w * 0.6, w, w),
		toSize = Vector3.new(len + w * 0.6, w * 0.4, w * 0.4),
		color = color,
		toColor = toColor,
		material = material,
		t = t,
		toT = 1,
		fadeAt = 0.15,
		life = life,
	})
end

-- A limb's wake and what it knows about the swing: the way the limb was last moving, and how fast.
type Wake = { dir: Vector3?, speed: number }

-- The wake of `part` from `from` to `to` (seconds into the cast): its real path, sampled every frame, drawn as a
-- tube of bent air round a pale core. w is the tube's thickness (at least 0.6: the brief's M1 trail).
local function wake(c: Ctx, part: BasePart, from: number, to: number, w: number, life: number): Wake
	local st: Wake = { dir = nil, speed = 0 }
	local start = math.max(0, from)
	local span = math.max(0.03, to - start)
	ArtKit.cue(c, start, function()
		local prev: Vector3? = nil
		local prevE = 0
		local drawn: Vector3? = nil
		local air, bone, edge = airOf(c), boneOf(c), c.pal.edge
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
					st.speed = v.Magnitude
				end
			end
			prev = cur
			prevE = e
			local a = drawn
			if not a then
				drawn = cur
				return
			end
			local step = (cur - a).Magnitude
			if step < 0.45 then
				return
			end
			drawn = cur
			if step > 9 or not ArtKit.seen(c, cur) then
				return
			end
			seg(a, cur, w * 0.5, bone, edge, nil, 0, life)
			seg(a, cur, w, air, nil, GLASS, 0.4, life * 0.85)
		end)
	end)
	return st
end

type BandOpts = {
	at: Vector3,
	axis: Vector3, -- the band lies across this
	r0: number,
	r1: number,
	life: number,
	travel: number?, -- studs it moves along its axis
	delay: number?,
	t0: number?, -- start transparency (default 0.05)
	thick: number?, -- the band's thickness along its axis at birth (default 0.5)
}

-- A band of air: a thin bone-white ring opening across `axis`, with its dust-brown shadow just outside it.
local function band(c: Ctx, o: BandOpts)
	if not ArtKit.seen(c, o.at) then
		return
	end
	local axis = unit(o.axis, UP)
	local cf = ArtKit.along(o.at, axis)
	local to = if o.travel then ArtKit.along(o.at + axis * o.travel, axis) else nil
	local piece = has("ak_torus", "ring")
	local h = o.thick or 0.5
	local t0 = o.t0 or 0.05
	FX.mesh(piece, {
		cf = cf,
		toCF = to,
		size = Vector3.new(o.r0 * 2, h, o.r0 * 2),
		toSize = Vector3.new(o.r1 * 2, h * 0.6, o.r1 * 2),
		color = boneOf(c),
		toColor = c.pal.mid,
		t = t0,
		toT = 1,
		fadeAt = 0.35,
		life = o.life,
		delay = o.delay,
		ease = "expo",
	})
	FX.mesh(piece, {
		cf = cf,
		toCF = to,
		size = Vector3.new(o.r0 * 2.16, h * 0.8, o.r0 * 2.16),
		toSize = Vector3.new(o.r1 * 2.16, h * 0.45, o.r1 * 2.16),
		color = shadeOf(c),
		material = Enum.Material.SmoothPlastic,
		t = math.min(0.9, t0 + 0.25),
		toT = 1,
		fadeAt = 0.3,
		life = o.life * 0.9,
		delay = o.delay,
		ease = "expo",
	})
end

type FrontOpts = {
	at: Vector3,
	dir: Vector3,
	r0: number,
	r1: number, -- the radius it opens to
	travel: number, -- studs it flies along dir
	life: number,
	delay: number?,
	depth: number?, -- how deep the lens bulges, as a share of its radius (default 0.5)
	rim: boolean?, -- its band (default true)
}

-- The pressure front: a shallow lens of compressed air bulging the way the blow goes (a milky shell inside bent
-- glass), rimmed by a band, thrown along `dir` and opening as it flies.
local function front(c: Ctx, o: FrontOpts)
	if not ArtKit.seen(c, o.at) then
		return
	end
	local d = unit(o.dir, FORWARD)
	local depth = o.depth or 0.5
	local cf = ArtKit.along(o.at, d)
	local to = ArtKit.along(o.at + d * o.travel, d)
	local piece = has("ak_dome", "dome")
	FX.mesh(piece, {
		cf = cf,
		toCF = to,
		size = Vector3.new(o.r0 * 2, o.r0 * depth, o.r0 * 2),
		toSize = Vector3.new(o.r1 * 2, o.r1 * depth, o.r1 * 2),
		color = boneOf(c),
		toColor = c.pal.mid,
		t = 0.55,
		toT = 1,
		fadeAt = 0.25,
		life = o.life,
		delay = o.delay,
		ease = "expo",
	})
	FX.mesh(piece, {
		cf = cf,
		toCF = to,
		size = Vector3.new(o.r0 * 2.1, o.r0 * depth * 1.1, o.r0 * 2.1),
		toSize = Vector3.new(o.r1 * 2.1, o.r1 * depth * 1.1, o.r1 * 2.1),
		color = airOf(c),
		material = GLASS,
		t = 0.3,
		toT = 1,
		fadeAt = 0.3,
		life = o.life,
		delay = o.delay,
		ease = "expo",
	})
	if o.rim ~= false then
		band(c, {
			at = o.at,
			axis = d,
			r0 = o.r0,
			r1 = o.r1,
			life = o.life * 0.9,
			travel = o.travel,
			delay = o.delay,
		})
	end
end

-- The knuckle print: a flat white disc face-on to the blow, for a few frames.
local function print3(c: Ctx, at: Vector3, dir: Vector3, w: number, life: number)
	if not ArtKit.seen(c, at) then
		return
	end
	FX.mesh("cylinder", {
		cf = ArtKit.alongX(at, dir),
		size = Vector3.new(0.18, w * 0.3, w * 0.3),
		toSize = Vector3.new(0.1, w, w),
		color = WHITE,
		toColor = c.pal.mid,
		t = 0,
		toT = 1,
		life = life,
		ease = "expo",
	})
end

-- A thin band of air snapping open round `at`, across `axis`.
local function snap(c: Ctx, at: Vector3, axis: Vector3, r0: number, r1: number, life: number)
	band(c, { at = at, axis = axis, r0 = r0, r1 = r1, life = life, thick = 0.4 })
end

-- Streaks of air thrown up from round `base`, fanning out as they climb (an updraft seen from behind: a V of lines
-- going up, bone and shadow by turns). Staggered and short-lived: seven standing together read as a cage.
local function updraft(c: Ctx, base: Vector3, r: number, count: number, tall: number, life: number)
	if not ArtKit.seen(c, base) then
		return
	end
	local bone, shade = boneOf(c), shadeOf(c)
	local n = ArtKit.n(c, count, base, 2)
	for k = 1, n do
		local a = (k / n + math.random() * 0.2) * math.pi * 2
		local out = Vector3.new(math.cos(a), 0, math.sin(a))
		local foot = base + out * r + UP * (0.3 + math.random() * 0.8)
		local len = 1.8 + math.random() * 1.2
		local top = tall * (0.55 + math.random() * 0.4)
		local lean = unit(UP + out * 0.32, UP)
		FX.mesh("cylinder", {
			cf = ArtKit.alongX(foot + lean * (len / 2), lean),
			toCF = ArtKit.alongX(foot + lean * (top - len / 2), lean),
			size = Vector3.new(len, 0.5, 0.5),
			toSize = Vector3.new(len * 1.3, 0.2, 0.2),
			color = if k % 2 == 0 then bone else shade,
			material = if k % 2 == 0 then nil else Enum.Material.SmoothPlastic,
			t = 0.1,
			toT = 1,
			fadeAt = 0.3,
			life = life * (0.8 + math.random() * 0.4),
			delay = (k - 1) * 0.022,
			ease = "out",
		})
	end
end

-- Street dust off the ground at g, thrown along dir (soft sheets: dust is one of the few things that stays soft).
local function kick(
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

-- Grit of the ground's own stone thrown along dir: it flies, clatters and lies there a moment.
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
		rest = 0.6,
		minor = true,
	})
end

-- A dark scuff left on the ground, its long side along d.
local function scuff(c: Ctx, g: FX.Ground, d: Vector3, len: number, wid: number, life: number)
	if not dry(g) or not ArtKit.seen(c, g.pos) then
		return
	end
	FX.mesh("decal", {
		tex = "scorch",
		cf = FX.onGround(g, yawOf(d)),
		size = Vector3.new(wid, 0.05, len),
		color = g.color:Lerp(Color3.new(0, 0, 0), 0.55),
		t = 0.4,
		toT = 1,
		fadeAt = 0.6,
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

-- A ring of air closing on `part` as a strike is loaded (the intake before the release).
local function intake(c: Ctx, part: BasePart, r: number, life: number)
	if not ArtKit.seen(c, part.Position) then
		return
	end
	FX.mesh(has("ak_torus", "ring"), {
		follow = part,
		cf = CFrame.new(),
		size = Vector3.new(r * 2, 0.3, r * 2),
		toSize = Vector3.new(0.9, 0.45, 0.9),
		color = boneOf(c),
		t = 0.85,
		toT = 0.25,
		life = life,
		ease = "in",
	})
end

-- ------------------------------------------------------------------ the regular chain

-- Left jab, right hook, right kick (the finisher, one step bigger). Each: the driving foot bites the ground as the
-- swing starts, the limb's wake through the swing, and on the hit frame a knuckle print, a band of air snapping
-- open and the pressure front thrown the way the limb was really going, lifting the dust under it.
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
	local w = wake(c, limb, hitAt - 0.11, hitAt + 0.05, if fin then 0.95 else 0.7, 0.14 + 0.05 * s)

	ArtKit.cue(c, math.max(0, hitAt - 0.09), function()
		local g = planted(c, DRIVE[i])
		if g then
			local back = -facing(c)
			kick(c, g, back + UP * 0.6, if fin then 2 else 1, 0.3 * s)
			if fin then
				grit(c, g, back + UP * 0.7, 3, 11, 0.28)
			end
		end
	end)

	ArtKit.cue(c, hitAt, function()
		if limb.Parent == nil then
			return
		end
		local fwd = facing(c)
		local at = limb.Position
		local v = w.dir
		-- the way the blow really goes: the limb's own motion, pulled toward the target
		local d = if v then unit(v * 0.7 + fwd, fwd) else fwd
		print3(c, at + d * 0.4, d, 2.1 * s, 0.1)
		snap(c, at + d * 0.2, d, 0.3, 1.2 * s, 0.15)
		front(c, {
			at = at + d * 0.5,
			dir = d,
			r0 = 0.5,
			r1 = 1.7 * s,
			travel = 2.6 * s,
			life = 0.22 + 0.07 * (s - 1),
		})
		local g = ArtKit.ground(c, at + d * 2.2)
		kick(c, g, d + UP * 0.4, if fin then 2 else 1, 0.3 * s, 1.3)
		if fin then
			-- the finisher's wake: a second, smaller front chasing the first, and grit swept off the ground
			front(c, {
				at = at + d * 0.3,
				dir = d,
				r0 = 0.4,
				r1 = 1.4,
				travel = 4,
				life = 0.26,
				delay = 0.05,
			})
			grit(c, g, d + UP * 0.5, 3, 14, 0.28)
			ArtKit.punch(c, at, "light", nil)
		end
	end)
end

-- ------------------------------------------------------------------ Z: Haymaker

-- A big looping right hand (melee, hit on 0.30). The rear foot digs in and the air closes on the fist as it is
-- swung far round behind; the wake follows the whole loop; on the hit the front leaves the knuckles at full size
-- and flies out to the move's reach with a second one in its wake, the lead foot stamps, and a lane of dust is
-- torn off the ground under the line; the dust hangs and settles.
local function haymaker(c: Ctx)
	local spec = c.spec
	local hitAt = spec.hitAt
	local reach = if spec.range > 0 then spec.range else 7
	local hand = StyleKit.limb(c, "RightHand")

	ArtKit.cue(c, 0.04, function()
		local g = planted(c, "RightFoot")
		if g then
			local back = -facing(c)
			kick(c, g, back + UP * 0.6, 2, 0.42)
			grit(c, g, back + UP * 0.8, 3, 12, 0.3)
		end
	end)
	local w: Wake? = nil
	if hand then
		ArtKit.cue(c, math.max(0, hitAt - 0.21), function()
			intake(c, hand, 2.3, 0.15)
		end)
		w = wake(c, hand, hitAt - 0.14, hitAt + 0.08, 1.05, 0.24)
	end

	ArtKit.cue(c, hitAt, function()
		local r = ArtKit.root(c)
		if not r then
			return
		end
		local fwd = facing(c)
		local at = if hand and hand.Parent then hand.Position else r.Position + fwd * 2 + UP
		-- the front goes out along the aim, dipping or lifting a little with the fist
		local v = if w then w.dir else nil
		local d = unit(fwd + UP * (if v then math.clamp(v.Y, -0.5, 0.3) * 0.4 else 0), fwd)
		print3(c, at + d * 0.5, d, 2.6, 0.12)
		snap(c, at + d * 0.2, d, 0.4, 1.9, 0.2)
		front(c, {
			at = at + d * 0.6,
			dir = d,
			r0 = 0.7,
			r1 = 3.2,
			travel = math.max(2, reach - 2),
			life = 0.36,
		})
		front(c, {
			at = at + d * 0.3,
			dir = d,
			r0 = 0.5,
			r1 = 2,
			travel = math.max(1.5, reach - 3.5),
			life = 0.3,
			delay = 0.07,
		})
		local lead = planted(c, "LeftFoot")
		if lead then
			kick(c, lead, UP + fwd * 0.3, 2, 0.45)
			grit(c, lead, UP + fwd * 0.5, 4, 14, 0.32)
		end
		ArtKit.punch(c, at, "light", nil)
	end)
	-- the lane: the front's wash lifts the dust off the ground under it, a step at a time out to the reach
	for k = 1, 3 do
		ArtKit.cue(c, hitAt + 0.045 * k, function()
			local r = ArtKit.root(c)
			if not r then
				return
			end
			local fwd = facing(c)
			local g = ArtKit.ground(c, r.Position + fwd * (1.2 + k * (reach - 1.2) / 3))
			kick(c, g, fwd + UP * 0.45, 1, 0.45 + 0.1 * k, 1.2)
			if k == 3 then
				grit(c, g, fwd + UP * 0.6, 3, 13, 0.3)
			end
		end)
	end
	-- the dust hangs low over the lane a moment longer
	ArtKit.cue(c, hitAt + 0.28, function()
		local r = ArtKit.root(c)
		if r then
			kick(c, ArtKit.ground(c, r.Position + facing(c) * reach * 0.6), UP, 1, 0.75, 0.4)
		end
	end)
end

-- ------------------------------------------------------------------ X: Shoulder Rush

-- A 16-stud dash behind the lead shoulder (DashStart to DashEnd; it stuns what it hits). The coil squeezes dust out
-- from under the feet and the rear foot kicks grit back; the launch throws dust back off a scuffed ground and opens
-- a band of air; through the dash a bow wave of bent air is carried on the root as it really travels, with bands
-- left standing in the air it burst through, dust kicked up at every stride and streaks beside it; at the end the
-- feet skid, the bow wave is let go on ahead and the lane's dust settles.
local function shoulderRush(c: Ctx)
	local spec = c.spec
	local m = marks(c)
	local t0 = m.DashStart or spec.hitAt
	local t1 = math.max(t0 + 0.1, m.DashEnd or (t0 + 0.233))
	local studs = if spec.dashStuds > 0 then spec.dashStuds else 16

	ArtKit.cue(c, 0.05, function()
		for _, name in { "LeftFoot", "RightFoot" } do
			local g = planted(c, name)
			if g then
				kick(c, g, UP, 1, 0.3, 0.6)
			end
		end
		local chest = StyleKit.limb(c, "UpperTorso")
		if chest then
			intake(c, chest, 2.6, math.max(0.1, t0 - 0.1))
		end
	end)
	ArtKit.cue(c, math.max(0, t0 - 0.08), function()
		local g = planted(c, "RightFoot") or planted(c, "LeftFoot")
		if g then
			local back = -facing(c)
			kick(c, g, back + UP * 0.5, 2, 0.4, 1.3)
			grit(c, g, back + UP * 0.6, 4, 16, 0.3)
		end
	end)

	ArtKit.cue(c, t0, function()
		local r = ArtKit.root(c)
		if not r then
			return
		end
		local fwd = facing(c)
		local g = ArtKit.ground(c, r.Position)
		kick(c, g, -fwd + UP * 0.4, 3, 0.75, 1.4)
		grit(c, g, -fwd + UP * 0.5, 5, 18, 0.34)
		scuff(c, g, fwd, 3.2, 1.6, 1.6)
		band(c, {
			at = r.Position + UP * 0.5,
			axis = fwd,
			r0 = 0.6,
			r1 = 2.4,
			life = 0.28,
			t0 = 0.4,
			thick = 0.35,
		})
		ArtKit.punch(c, r.Position, "light", nil)

		-- the bow wave, carried on the root (its -Z is the way it travels) for the dash
		local span = t1 - t0
		if ArtKit.seen(c, r.Position) then
			local ahead = CFrame.new(0, 0.5, -1.7) * CFrame.Angles(-math.pi / 2, 0, 0)
			local far = CFrame.new(0, 0.5, -2.2) * CFrame.Angles(-math.pi / 2, 0, 0)
			local dome, ring = has("ak_dome", "dome"), has("ak_torus", "ring")
			FX.mesh(dome, {
				follow = r,
				cf = ahead,
				toCF = far,
				size = Vector3.new(2.6, 0.7, 2.6),
				toSize = Vector3.new(5, 1.3, 5),
				color = boneOf(c),
				t = 0.55,
				toT = 0.7,
				life = span,
				ease = "out",
			})
			FX.mesh(dome, {
				follow = r,
				cf = ahead,
				toCF = far,
				size = Vector3.new(2.8, 0.8, 2.8),
				toSize = Vector3.new(5.3, 1.4, 5.3),
				color = airOf(c),
				material = GLASS,
				t = 0.3,
				toT = 0.45,
				life = span,
				ease = "out",
			})
			FX.mesh(ring, {
				follow = r,
				cf = ahead,
				toCF = far,
				size = Vector3.new(2.6, 0.45, 2.6),
				toSize = Vector3.new(5, 0.4, 5),
				color = boneOf(c),
				toColor = c.pal.mid,
				t = 0.35,
				toT = 0.5,
				life = span,
				ease = "out",
			})
			FX.mesh(ring, {
				follow = r,
				cf = ahead,
				toCF = far,
				size = Vector3.new(2.85, 0.36, 2.85),
				toSize = Vector3.new(5.45, 0.3, 5.45),
				color = shadeOf(c),
				material = Enum.Material.SmoothPlastic,
				t = 0.55,
				toT = 0.7,
				life = span,
				ease = "out",
			})
		end

		-- the tunnel: what the root really passes through
		local last = r.Position
		local gone = 0
		local nextBand = 1.5
		local nextStride = 1
		local side = 1
		local bone, edge = boneOf(c), c.pal.edge
		ArtKit.tickAs(c, span + 0.1, function(_e)
			local rr = ArtKit.root(c)
			if not rr then
				return
			end
			local p = rr.Position
			local stepV = Vector3.new(p.X - last.X, 0, p.Z - last.Z)
			local step = stepV.Magnitude
			if step < 0.05 then
				return
			end
			last = p
			if step > 12 then
				return -- (a teleport or a correction, not the dash)
			end
			gone += step
			if gone > studs + 3 or not ArtKit.seen(c, p) then
				return
			end
			local way = stepV.Unit
			if gone >= nextBand then
				nextBand = gone + 4
				band(c, {
					at = p + UP * 0.5,
					axis = way,
					r0 = 1.1,
					r1 = 2.2,
					life = 0.34,
					t0 = 0.55,
					thick = 0.3,
				})
			end
			if gone >= nextStride then
				nextStride = gone + 2.4
				kick(c, ArtKit.ground(c, p), UP - way * 0.4, 1, 0.5)
				-- a streak of air beside the body, left behind
				local right = way:Cross(UP)
				local a = p + right * (1.7 * side) + UP * (0.2 + math.random() * 1.2)
				seg(a - way * 3.6, a, 0.32, bone, edge, nil, 0.25, 0.18)
				side = -side
			end
		end)
	end)

	ArtKit.cue(c, t1, function()
		local r = ArtKit.root(c)
		if not r then
			return
		end
		local fwd = facing(c)
		-- the bow wave lets go and flies on ahead
		front(c, {
			at = r.Position + UP * 0.5 + fwd * 2.2,
			dir = fwd,
			r0 = 2.4,
			r1 = 3.5,
			travel = 4.5,
			life = 0.32,
			depth = 0.3,
		})
		-- the brake: the feet skid, dust and grit thrown on forward
		local g = ArtKit.ground(c, r.Position + fwd * 0.8)
		kick(c, g, fwd + UP * 0.35, 3, 0.7, 1.4)
		grit(c, g, fwd + UP * 0.45, 4, 16, 0.3)
		scuff(c, g, fwd, 3.4, 1.4, 1.8)
	end)
end

-- ------------------------------------------------------------------ C: Uppercut

-- The launcher (hit on 0.233), the Brawler's biggest move: one step up the ladder. The dip presses a skirt of dust
-- out from the feet and the air closes on the dropped fist; the fist rips up in a fat wake; on the hit its front is
-- thrown straight up, and in front of the fighter an updraft opens: a flare of bent air standing on the ground and
-- widening as it climbs 9 studs, its lip a bone-white band, dust and grit torn up into it off a cracked patch of
-- ground and a skirt of dust racing out; the fist's air bursts on upward at the top of the swing; what went up
-- comes back down for a second.
local function uppercut(c: Ctx)
	local spec = c.spec
	local hitAt = spec.hitAt
	local reach = if spec.range > 0 then spec.range else 6
	local hand = StyleKit.limb(c, "RightHand")
	local tall = 9

	ArtKit.cue(c, 0.03, function()
		for _, name in { "LeftFoot", "RightFoot" } do
			local g = planted(c, name)
			if g then
				local out = flat(g.pos - (ArtKit.chest(c)), FORWARD)
				kick(c, g, out + UP * 0.3, 1, 0.35, 1.2)
			end
		end
		if hand then
			intake(c, hand, 2.2, math.max(0.08, hitAt - 0.1))
		end
	end)
	if hand then
		wake(c, hand, hitAt - 0.1, hitAt + 0.1, 1.1, 0.26)
	end

	ArtKit.cue(c, hitAt, function()
		local r = ArtKit.root(c)
		if not r then
			return
		end
		local fwd = facing(c)
		local at = if hand and hand.Parent then hand.Position else r.Position + fwd * 2
		local g = ArtKit.ground(c, r.Position + fwd * math.min(2.4, reach * 0.4))
		local base = g.pos

		print3(c, at + UP * 0.4, UP, 2.4, 0.12)
		front(c, { at = at + UP * 0.5, dir = UP, r0 = 0.6, r1 = 2.3, travel = 6, life = 0.4 })

		-- the updraft: a flare of compressed air standing in front, opening as it climbs (a milky shell inside bent
		-- glass), streaks of air thrown up round it and fanning out
		if ArtKit.seen(c, base) and ArtKit.has("ak_funnel") then
			FX.mesh("ak_funnel", {
				cf = CFrame.new(base),
				size = Vector3.new(2.2, 2.4, 2.2),
				toSize = Vector3.new(6, tall, 6),
				color = boneOf(c),
				toColor = c.pal.mid,
				t = 0.4,
				toT = 1,
				fadeAt = 0.25,
				life = 0.5,
				ease = "out",
			})
			FX.mesh("ak_funnel", {
				cf = CFrame.new(base),
				size = Vector3.new(2.4, 2.4, 2.4),
				toSize = Vector3.new(6.4, tall, 6.4),
				color = airOf(c),
				material = GLASS,
				t = 0.35,
				toT = 1,
				fadeAt = 0.35,
				life = 0.55,
				ease = "out",
			})
		end
		updraft(c, base, 1.2, 5, tall, 0.3)
		-- the street goes up with it: dust thrown high, grit that rains back about a second later
		kick(c, g, UP, 3, 0.7, 2.4)
		grit(c, g, UP + fwd * 0.12, 6, 27, 0.34)
		-- the ground mark under the blow, and a skirt of dust pressed out along the ground round it
		if dry(g) and ArtKit.seen(c, base) then
			FX.mesh("decal", {
				tex = "crack",
				cf = FX.onGround(g, math.random() * 6),
				size = Vector3.new(4.6, 0.05, 4.6),
				color = g.color:Lerp(Color3.new(0, 0, 0), 0.65),
				t = 0.2,
				toT = 1,
				fadeAt = 0.6,
				life = 1.5,
			})
			local skirt = ArtKit.n(c, 6, base, 3)
			for k = 1, skirt do
				local a = (k / skirt + math.random() * 0.1) * math.pi * 2
				local out = Vector3.new(math.cos(a), 0, math.sin(a))
				FX.emit(ArtKit.along(base + out * 1.4 + UP * 0.4, out + UP * 0.15), T.dustSoft, {
					count = 1,
					color = dustOf(g),
					scale = 0.42,
					speed = 1.5,
				})
			end
		end
		ArtKit.punch(c, at, "skill", c.pal.mid)
	end)

	-- the top of the swing: the air the fist carried bursts on upward
	ArtKit.cue(c, hitAt + 0.1, function()
		if not hand or hand.Parent == nil then
			return
		end
		local top = hand.Position + UP * 0.6
		front(c, { at = top, dir = UP, r0 = 0.5, r1 = 1.7, travel = 2.8, life = 0.3, rim = false })
		updraft(c, top - UP * 1.5, 0.8, 2, 4, 0.26)
	end)
	-- what went up hangs and drifts back down
	ArtKit.cue(c, hitAt + 0.38, function()
		local r = ArtKit.root(c)
		if not r then
			return
		end
		local g = ArtKit.ground(c, r.Position + facing(c) * math.min(2.4, reach * 0.4))
		if dry(g) and ArtKit.seen(c, g.pos) then
			FX.emit(
				CFrame.new(g.pos + UP * (tall * 0.55)) * CFrame.Angles(math.pi, 0, 0),
				T.dustSoft,
				{
					count = ArtKit.n(c, 2, g.pos, 1),
					color = dustOf(g),
					scale = 0.6,
					speed = 0.5,
				}
			)
		end
	end)
end

-- ------------------------------------------------------------------ the hit on the victim

local SIZE: { [string]: number } =
	{ light = 1, finisher = 1.35, skill = 1.5, heavy = 1.7, ultimate = 1.7 }

-- A Brawler's blow lands on `victim`: the knuckle print face-on to it, a band of air snapping open, the air driven on
-- through the body and out the far side as a front, and the dust beaten out of it. spec is nil on a victim's or an
-- onlooker's screen for a regular hit: the size comes from the hit's tier then.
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
	-- the way the blow drives the air through the body
	local drive = away
	if id == "uppercut" then
		drive = unit(UP + away * 0.3, UP)
	elseif id == "haymaker" then
		drive = unit(away - UP * 0.18, away)
	end
	local w = 2.6 * s

	print3(c, p - drive * 0.5, drive, w * 0.85, 0.11)
	snap(c, p - drive * 0.3, drive, 0.35, w * 0.6, 0.18)
	front(c, {
		at = p + drive * 0.7,
		dir = drive,
		r0 = 0.5,
		r1 = w * 0.68,
		travel = 2.4 * s,
		life = 0.2 + 0.05 * s,
	})
	if ArtKit.seen(c, p) then
		FX.emit(ArtKit.along(p, drive), T.dustSoft, {
			count = ArtKit.n(c, if s > 1.2 then 2 else 1, p, 1),
			color = STREET,
			scale = 0.26 * s,
			speed = 1.5,
		})
	end

	local g = ArtKit.ground(c, p)
	if id == "uppercut" then
		-- lifted off its feet: the dust under it torn up after it, streaks of air climbing past the body
		kick(c, g, UP, 2, 0.6, 2.2)
		grit(c, g, UP + away * 0.2, 3, 22, 0.3)
		updraft(c, g.pos, 1.4, 4, 7, 0.3)
	elseif id == "shoulder_rush" then
		-- run through: a wide flat front off the whole body, the heels dragged
		front(c, {
			at = p + away * 0.4,
			dir = away,
			r0 = 1.2,
			r1 = w * 0.8,
			travel = 3,
			life = 0.3,
			depth = 0.28,
			delay = 0.03,
		})
		kick(c, g, away + UP * 0.3, 2, 0.5, 1.4)
		scuff(c, g, away, 2.6, 1.2, 1.4)
	elseif id == "haymaker" then
		-- driven down and back: the ground behind takes it
		local behind = ArtKit.ground(c, p + away * 2.6)
		kick(c, behind, away + UP * 0.5, 2, 0.6, 1.3)
		grit(c, behind, away + UP * 0.6, 3, 14, 0.3)
		front(c, {
			at = p + drive * 0.4,
			dir = drive,
			r0 = 0.4,
			r1 = w * 0.36,
			travel = 3.6,
			life = 0.28,
			delay = 0.06,
			rim = false,
		})
	elseif tier ~= "light" then
		-- the finisher: the heels skid
		kick(c, g, away + UP * 0.3, 1, 0.4, 1.3)
		snap(c, p - drive * 0.3, drive, 0.5, w * 0.45, 0.22)
	end
end

-- ------------------------------------------------------------------ the module

local function cast(c: Ctx)
	local spec = c.spec
	if spec.id == "shoulder_rush" or spec.kind == "mobility" then
		shoulderRush(c)
	elseif spec.id == "uppercut" or spec.launch then
		uppercut(c)
	else
		haymaker(c)
	end
end

return { m1 = m1, cast = cast, hit = hit }
