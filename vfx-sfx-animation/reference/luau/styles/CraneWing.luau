--!strict
-- Crane Wing: kicks and air combos, the lightest style (the styles and ranged overhaul, 2026-11-12;
-- docs/styles/crane_wing.md, brief docs/STYLES_RANGED_OVERHAUL.md). Tier 2, Uncommon: the style's garnish is a
-- second body and a ground mark, and about a second of aftermath. What a Crane Wing kick throws is a wing's edge and
-- the down off it, so everything here is one of four things:
--   * the wing's edge: a thin clean crescent of air drawn round the hip the kick swings from, on the foot's real
--     arc: a pale core, a sky-blue band outside it and a faint milky body outside that (white alone has nothing to
--     stand against on pale ground and on sky). It is tilted toward whoever is watching, because a crescent lying in
--     a kick's true plane is edge-on from the camera behind;
--   * the primaries: long pale feathers fanned out behind the foot through the swing, gone in a fifth of a second;
--   * the down: small real feathers (kit meshes, never sprites) that burst, slow, rock from side to side as they
--     fall, settle on the ground and lie there a moment (one ticker for all of them, a budget by the quality
--     setting);
--   * what the ground keeps: a thin soft ring where a foot left it or a body was lifted off it.
-- Light, fast and clean: no dust clouds, no stones, no pressure fronts (the Brawler's), nothing elemental, and
-- nothing of the Gust Art (no whirls, no shields, no wind that blows). Times follow the server (spec.hitAt) and the
-- clips' markers; the dashes follow the root as it really travels; everything runs on effect time as the caster's.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Client = script.Parent.Parent
local ArtKit = require(Client.ArtKit)
local FX = require(Client.FX)
local T = require(Client.FXTemplates)
local StyleKit = require(Client.StyleKit)

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AnimIds = require(Shared.AnimIds)
local StandIns = require(Shared.StandIns)

type Ctx = StyleKit.Ctx
type Look = StyleKit.Look

local WHITE = Color3.new(1, 1, 1)
local UP = Vector3.yAxis
local FORWARD = Vector3.new(0, 0, -1)
local GLASS = Enum.Material.Glass
local PLAIN = Enum.Material.SmoothPlastic

-- which foot kicks on each hit of the chain (CraneWing_M1_1..4: a left front kick across to the right, a right
-- roundhouse, a left snap kick off a raised knee, a jumping right spin kick), and the hip each swings from
local CHAIN = { "LeftFoot", "RightFoot", "LeftFoot", "RightFoot" }
local HIP: { [string]: string } = { LeftFoot = "LeftUpperLeg", RightFoot = "RightUpperLeg" }

-- ------------------------------------------------------------------ small things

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

-- The pale heart of an edge (Neon at the look's half brightness, lifted a little toward white).
local function coreOf(look: Look): Color3
	return look.neon:Lerp(WHITE, 0.3)
end

-- The sky-blue band: the palette's blue leaning to its deep end, so it reads on sand and on sky.
local function skyOf(look: Look): Color3
	return look.pal.mid:Lerp(look.pal.edge, 0.7)
end

-- The darker band outside a ring.
local function shadeOf(look: Look): Color3
	return look.pal.edge:Lerp(Color3.new(0, 0, 0), 0.25)
end

-- The way to whoever is watching from `at`.
local function toViewer(at: Vector3): Vector3
	local cam = workspace.CurrentCamera
	return if cam then unit(cam.CFrame.Position - at, UP) else UP
end

-- A flat piece's normal turned toward the viewer: `n` flipped to the viewer's side and leaned `k` of the way to
-- them (a crescent lying in a kick's true plane is a thin line from the camera behind).
local function tilt(n: Vector3, at: Vector3, k: number): Vector3
	local v = toViewer(at)
	local nn = unit(n, v)
	if nn:Dot(v) < 0 then
		nn = -nn
	end
	return unit(nn + v * k, v)
end

-- Dry ground (not open air, not water).
local function dry(g: FX.Ground): boolean
	return g.hit and g.material ~= GLASS
end

-- The ground under the fighter this is drawn for (the caster in a cast, the struck body in a hit), looked for from
-- between its shins.
local function ownGround(c: Ctx): FX.Ground?
	local r = FX.rootOf(c.model)
	return if r then FX.ground(r.Position - UP * 4.2, c.model) else nil
end

-- The ground at p. Looked for from a stud over the fighter's own ground when it has one, so the ray passes under
-- whoever is standing at p: from above it lands on their shoulders (an enemy's drawn body is not its hitbox model,
-- and fighters stand close), and rings and settled down were left hanging in the air at neck height.
local function groundAt(c: Ctx, p: Vector3): FX.Ground
	local own = ownGround(c)
	if own and own.hit and math.abs(own.pos.Y - p.Y) < 14 then
		local g = FX.ground(Vector3.new(p.X, own.pos.Y - 1, p.Z), c.model, 8)
		if g.hit then
			return g
		end
	end
	return FX.ground(p, c.model)
end

-- fn `delay` seconds from now, drawn as the caster's (ArtKit.cue counts from the cast's start).
local function later(c: Ctx, at: number, fn: () -> ())
	ArtKit.cue(c, at, fn)
end

-- ------------------------------------------------------------------ the down (real feathers that drift and settle)

type Down = {
	h: FX.Handle,
	pos: Vector3,
	vel: Vector3,
	age: number,
	life: number,
	floor: number?, -- the ground's height under it (nil over open air: it fades as it falls)
	fall: number, -- its falling speed once the burst is spent (studs/s)
	sway: number, -- how far it rocks from side to side
	rate: number, -- how fast it rocks
	phase: number,
	yaw: number,
	side: Vector3, -- the way it rocks
	t: number, -- its transparency while it lives
	rest: CFrame?, -- where it lies once it has landed
}

local MAX_DOWN = 70
local MINOR_SHARE = 0.6
local downs: { Down } = {}
local downTick: FX.TickHandle? = nil
local downAt = 0

local function stepDown(e: number)
	local dt = math.clamp(e - downAt, 0, 0.1)
	downAt = e
	local i = 1
	while i <= #downs do
		local d = downs[i]
		d.age += dt
		local part = d.h.part
		if d.age >= d.life or part.Parent == nil then
			FX.release(d.h)
			downs[i] = downs[#downs]
			downs[#downs] = nil
		else
			local rest = d.rest
			if rest then
				part.CFrame = rest
			else
				-- the burst is spent quickly (a feather has no weight), then it sinks at its own slow speed
				local v = d.vel * math.exp(-4.5 * dt)
				v = Vector3.new(v.X, math.max(v.Y - 11 * dt, -d.fall), v.Z)
				d.vel = v
				local rock = math.sin(d.phase + d.age * d.rate)
				d.pos += (v + d.side * (math.cos(d.phase + d.age * d.rate) * d.sway * d.rate)) * dt
				local floor = d.floor
				if floor and d.pos.Y <= floor + 0.08 and v.Y <= 0 then
					local p = Vector3.new(d.pos.X, floor + 0.06, d.pos.Z)
					local f = Vector3.new(math.cos(d.yaw), 0, math.sin(d.yaw))
					local lying = CFrame.fromMatrix(p, f:Cross(UP), f, UP)
					d.rest = lying
					part.CFrame = lying
				else
					-- it rocks about its quill as it slides from side to side, turning slowly
					part.CFrame = CFrame.new(d.pos)
						* CFrame.Angles(0, d.yaw + d.age * 1.3, 0)
						* CFrame.Angles(1.15 + rock * 0.35, 0, rock * 0.9)
				end
			end
			local left = d.life - d.age
			part.Transparency = if left < 0.45 then 1 - (1 - d.t) * (left / 0.45) else d.t
			i += 1
		end
	end
	if #downs == 0 then
		local tk = downTick
		downTick = nil
		if tk then
			tk.stop()
		end
	end
end

type DownOpts = {
	at: Vector3,
	dir: Vector3, -- the way the burst goes
	speed: number,
	count: number,
	spread: number?, -- 0..1 (default 0.7)
	size: number?, -- a feather's length (default 1.45)
	life: number?, -- seconds (default 1.3; each one a little more or less)
	scatter: number?, -- studs round `at` they start from (default 0.3)
	minor: boolean?, -- garnish: refused once the budget is past MINOR_SHARE
}

-- Pale down thrown from `at`: each feather bursts out, slows, rocks down through the air, settles on the ground
-- and lies there until its life runs out.
local function down(c: Ctx, o: DownOpts)
	if not ArtKit.has("ak_feather") or not ArtKit.seen(c, o.at) then
		return
	end
	local cap = math.floor(MAX_DOWN * math.max(FX.quality(), 0.3))
	if #downs >= (if o.minor then cap * MINOR_SHARE else cap) then
		return
	end
	local n = math.min(ArtKit.n(c, o.count, o.at, 1), cap - #downs)
	local g = groundAt(c, o.at)
	local floor: number? = if g.hit then g.pos.Y else nil
	local look = c.look
	local fade = if FX.others then 1 - FX.settings.otherOpacity else 0
	local dir = unit(o.dir, UP)
	local spread = o.spread or 0.7
	local len = o.size or 1.45
	local scatter = o.scatter or 0.3
	for k = 1, n do
		local a = math.random() * math.pi * 2
		local side = Vector3.new(math.cos(a), 0, math.sin(a))
		local wild = Vector3.new(math.random() - 0.5, math.random() - 0.3, math.random() - 0.5) * 2
		local at = o.at + wild * scatter
		local s = len * (0.75 + math.random() * 0.5)
		local t0 = 0.08 + 0.92 * fade
		local h = FX.mesh("ak_feather", {
			cf = CFrame.new(at),
			size = Vector3.new(s * 0.4, s, 0.07),
			-- white and pale blue by turns, the blue ones leaning to the deep end (white alone is lost on sand)
			color = if k % 3 == 0
				then look.pal.core
				elseif k % 3 == 1 then skyOf(look)
				else look.pal.mid:Lerp(look.pal.edge, 0.3),
			material = PLAIN,
			t = 1,
			toT = 1,
			life = 30,
		})
		table.insert(downs, {
			h = h,
			pos = at,
			vel = unit(dir + wild * spread, dir) * o.speed * (0.55 + math.random() * 0.6),
			age = 0,
			life = (o.life or 1.3) * (0.8 + math.random() * 0.45),
			floor = floor,
			fall = 2.6 + math.random() * 1.6,
			sway = 0.35 + math.random() * 0.4,
			rate = 4.5 + math.random() * 3,
			phase = math.random() * math.pi * 2,
			yaw = a,
			side = side,
			t = t0,
		})
	end
	if not downTick and #downs > 0 then
		downAt = 0
		downTick = FX.tick(math.huge, stepDown)
	end
end

-- ------------------------------------------------------------------ the wing's edge (a crescent of air)

-- The crescent pieces' shapes for an arc of outer radius 1 (art/vfx/build_artkit.py, build_vfx.py): how deep the box
-- is along the bulge, how wide tip to tip, how far the box's centre (a MeshPart's origin) sits from the arc's
-- centre toward the bulge, and which of the piece's axes the bulge is on.
type Shape = { depth: number, width: number, offset: number, zBulge: boolean }
local SLASH: Shape = { depth = 1.342, width = 2.0, offset = 0.329, zBulge = true }
local CRESCENT: Shape = { depth = 1.174, width = 1.97, offset = 0.413, zBulge = false }
-- every edge is pressed this much along its bulge, about the arc's centre: at its own depth the band is a quarter of
-- its radius wide (a fat rainbow at a skill's size); pressed it is a shallower, thinner sweep, a wing's leading edge
local PRESS = 0.7

local function arcOf(
	shape: Shape,
	center: Vector3,
	bulge: Vector3,
	normal: Vector3,
	r: number,
	thick: number
): (CFrame, Vector3)
	local nrm = unit(normal, UP)
	local b = bulge - nrm * nrm:Dot(bulge)
	b = unit(b, unit(nrm:Cross(Vector3.xAxis), FORWARD))
	local at = center + b * (shape.offset * r * PRESS)
	if shape.zBulge then
		local z = -b
		return CFrame.fromMatrix(at, nrm:Cross(z), nrm, z),
			Vector3.new(shape.width * r, thick, shape.depth * r * PRESS)
	end
	local x = -b
	return CFrame.fromMatrix(at, x, nrm, x:Cross(nrm)),
		Vector3.new(shape.depth * r * PRESS, thick, shape.width * r)
end

type EdgeOpts = {
	center: Vector3, -- the arc's centre (the hip a kick swings from)
	bulge: Vector3, -- the way its middle points
	normal: Vector3, -- its face
	r0: number,
	r1: number,
	life: number,
	drive: Vector3?, -- the way it flies
	travel: number?, -- how far (studs)
	delay: number?,
	faint: boolean?, -- an echo: no core, fainter
}

-- A wing's edge: a thin crescent with a pale core, a sky-blue band outside it and a faint milky body outside
-- that, opening from r0 to r1 as it flies along `drive`.
local function edge(c: Ctx, o: EdgeOpts)
	if not ArtKit.seen(c, o.center) then
		return
	end
	local piece = if ArtKit.has("ak_slash") then "ak_slash" else "crescent"
	local shape = if piece == "ak_slash" then SLASH else CRESCENT
	local look = c.look
	local move = if o.drive then unit(o.drive, o.bulge) * (o.travel or 0) else Vector3.zero
	local function layer(
		k: number,
		thick: number,
		color: Color3,
		toColor: Color3?,
		material: Enum.Material?,
		t: number,
		fadeAt: number
	)
		local cf0, s0 = arcOf(shape, o.center, o.bulge, o.normal, o.r0 * k, thick)
		local cf1, s1 = arcOf(shape, o.center + move, o.bulge, o.normal, o.r1 * k, thick * 0.5)
		FX.mesh(piece, {
			cf = cf0,
			toCF = cf1,
			size = s0,
			toSize = s1,
			color = color,
			toColor = toColor,
			material = material,
			t = t,
			toT = 1,
			fadeAt = fadeAt,
			life = o.life,
			delay = o.delay,
			ease = "expo",
		})
	end
	-- (each band a little bigger and thinner than the one inside it, so its outer rim shows past it)
	-- (and each ages toward the blue, never toward white: a fading white crescent swells into a pale blob)
	layer(1.12, 0.2, look.pal.mid, skyOf(look), PLAIN, if o.faint then 0.86 else 0.7, 0.15)
	layer(1.06, 0.3, skyOf(look), shadeOf(look), PLAIN, if o.faint then 0.62 else 0.1, 0.3)
	if not o.faint then
		layer(1, 0.42, coreOf(look), skyOf(look), nil, 0, 0.2)
	end
end

type HaloOpts = {
	at: Vector3,
	axis: Vector3, -- the ring lies across this
	r0: number,
	r1: number,
	life: number,
	wide: number?, -- stretched this much across (a wide flat burst); default 1
	across: Vector3?, -- ...along this
	travel: number?, -- studs it moves along its axis
	delay: number?,
	t0: number?,
}

-- A thin flat ring of air opening across `axis`: a pale band with a darker one just outside it (the kit's torus
-- pressed flat: at its own height it reads as a fat hoop).
local function halo(c: Ctx, o: HaloOpts)
	if not ArtKit.seen(c, o.at) then
		return
	end
	local axis = unit(o.axis, UP)
	local wide = o.wide or 1
	local x = o.across and (o.across - axis * axis:Dot(o.across)) or Vector3.zero
	local cf = if x.Magnitude > 1e-3
		then CFrame.fromMatrix(o.at, x.Unit, axis)
		else ArtKit.along(o.at, axis)
	local to = cf + axis * (o.travel or 0)
	local piece = if ArtKit.has("ak_torus") then "ak_torus" else "ring"
	local look = c.look
	local t0 = o.t0 or 0.05
	FX.mesh(piece, {
		cf = cf,
		toCF = to,
		size = Vector3.new(o.r0 * 2 * wide, 0.14, o.r0 * 2),
		toSize = Vector3.new(o.r1 * 2 * wide, 0.08, o.r1 * 2),
		color = coreOf(look),
		toColor = look.pal.mid,
		t = t0,
		toT = 1,
		fadeAt = 0.3,
		life = o.life,
		delay = o.delay,
		ease = "expo",
	})
	FX.mesh(piece, {
		cf = cf,
		toCF = to,
		size = Vector3.new(o.r0 * 2.14 * wide, 0.1, o.r0 * 2.14),
		toSize = Vector3.new(o.r1 * 2.14 * wide, 0.06, o.r1 * 2.14),
		color = shadeOf(look),
		material = PLAIN,
		t = math.min(0.9, t0 + 0.2),
		toT = 1,
		fadeAt = 0.25,
		life = o.life * 0.9,
		delay = o.delay,
		ease = "expo",
	})
end

-- The soft ring the ground keeps where a foot left it: a thin band opening and fading, sky blue on its way to pale
-- (never white from the start: the ground it lies on is often pale).
local function mark(c: Ctx, g: FX.Ground, r0: number, r1: number, life: number, delay: number?)
	if not g.hit or not ArtKit.seen(c, g.pos) then
		return
	end
	local look = c.look
	FX.mesh("decal", {
		tex = "ring",
		cf = FX.onGround(g),
		size = Vector3.new(r0 * 2, 0.05, r0 * 2),
		toSize = Vector3.new(r1 * 2, 0.05, r1 * 2),
		color = look.pal.mid:Lerp(look.pal.edge, 0.35),
		toColor = look.pal.core,
		t = 0.35,
		toT = 1,
		fadeAt = 0.35,
		life = life,
		delay = delay,
		ease = "out",
	})
end

-- A breath of dust off dry ground under a light foot (small and short: this style does not raise clouds).
local function puff(c: Ctx, g: FX.Ground, dir: Vector3, scale: number)
	if not dry(g) or not ArtKit.seen(c, g.pos) then
		return
	end
	FX.emit(ArtKit.along(g.pos + UP * 0.3, unit(dir, UP)), T.dustSoft, {
		count = 1,
		color = g.color:Lerp(WHITE, 0.6),
		scale = scale,
	})
end

-- ------------------------------------------------------------------ a kick's swing (the primaries behind the foot)

type Swing = { part: BasePart?, hip: BasePart?, track: FX.Track? }

-- One long feather laid from `at` along `dir`, its face `normal`.
local function vane(c: Ctx, at: Vector3, dir: Vector3, normal: Vector3, len: number, pale: boolean)
	local y = unit(dir - normal * normal:Dot(dir), UP)
	local look = c.look
	FX.mesh("ak_feather", {
		cf = CFrame.fromMatrix(at + y * (len * 0.5), y:Cross(normal), y, normal),
		size = Vector3.new(len * 0.34, len, 0.08),
		toSize = Vector3.new(len * 0.2, len * 1.25, 0.05),
		color = if pale then look.pal.core else skyOf(look),
		toColor = look.pal.mid,
		material = PLAIN,
		t = if pale then 0.1 else 0.2,
		toT = 1,
		fadeAt = 0.25,
		life = 0.2,
	})
end

-- Follows `foot` from `from` to `to` (seconds into the cast): records its real path and, while it is moving fast,
-- fans long feathers out behind it (a wing's primaries: out from the hip and back along the swing), `len` long.
local function swing(c: Ctx, foot: string, from: number, to: number, len: number): Swing
	local sw: Swing = {}
	local start = math.max(from, c.late)
	if to - start < 0.03 then
		return sw
	end
	later(c, start, function()
		local part = StyleKit.limb(c, foot)
		if not part then
			return
		end
		local hip = StyleKit.limb(c, HIP[foot] or "LowerTorso") or ArtKit.root(c)
		local track = FX.track(part, nil, 0.35)
		sw.part = part
		sw.hip = hip
		sw.track = track
		local laid: Vector3? = nil
		local count = 0
		local fans = ArtKit.has("ak_feather")
		ArtKit.tickAs(c, to - start + 0.05, function(e)
			if part.Parent == nil or e > to - start then
				return
			end
			track.record()
			local now = part.Position
			local v = (now - track.at(0.05)) / 0.05
			if not fans or v.Magnitude < 13 or not ArtKit.seen(c, now) then
				laid = nil
				return
			end
			local was = laid
			if was and (now - was).Magnitude < 1.1 then
				return
			end
			laid = now
			count += 1
			local out = unit(now - (if hip then hip.Position else now - UP), UP)
			local back = -v.Unit
			vane(
				c,
				now,
				out * 0.7 + back * 0.75,
				tilt(v.Unit:Cross(out), now, 0.9),
				len,
				count % 2 == 1
			)
		end)
	end)
	return sw
end

-- The way a tracked foot is going right now (nil when it is nearly still).
local function going(sw: Swing): Vector3?
	local track = sw.track
	if not track then
		return nil
	end
	local v = track.at(0) - track.at(0.06)
	return if v.Magnitude > 0.3 then v.Unit else nil
end

-- The kick's crescent: round the hip, through the foot, bulging where the sweep's middle was, flying the way the
-- strike goes. Returns the foot's place and the way the strike went.
local function kickEdge(c: Ctx, sw: Swing, s: number, life: number): (Vector3?, Vector3)
	local fwd = facing(c)
	local foot, hip = sw.part, sw.hip
	if not foot or foot.Parent == nil then
		return nil, fwd
	end
	local p = foot.Position
	local h = if hip and hip.Parent then hip.Position else p - fwd * 2.4
	local tangent = going(sw) or fwd
	local out = unit(p - h, fwd)
	local bulge = unit(out - tangent * 0.45, out)
	local drive = unit(out * 0.5 + tangent * 0.6 + fwd * 0.4, fwd)
	local r = math.clamp((p - h).Magnitude, 2.3, 3.4) * s
	edge(c, {
		center = h,
		bulge = bulge,
		normal = tilt(tangent:Cross(bulge), p, 0.9),
		r0 = r * 0.95,
		r1 = r * 1.3,
		life = life,
		drive = drive,
		travel = 1.8 * s,
	})
	return p, drive
end

-- ------------------------------------------------------------------ the regular chain

-- Four kicks. Each: long feathers fanned out behind the foot through the swing; on the hit frame the wing's edge
-- drawn round the hip on the foot's own arc and let go the way the strike goes, with a few feathers of down shed
-- off it that drift and settle. The finisher (a jumping spin kick) is one step bigger: a second, fainter edge crossing
-- the first, more down, and the soft ring where the feet come back down.
local function m1(c: Ctx)
	local spec = c.spec
	local i = math.clamp(spec.index, 1, #CHAIN)
	local fin = spec.finisher
	local hitAt = spec.hitAt
	local sw = swing(c, CHAIN[i], 0.02, hitAt + 0.04, if fin then 2.4 else 1.9)

	later(c, hitAt, function()
		local p, drive = kickEdge(c, sw, if fin then 1.12 else 0.9, if fin then 0.3 else 0.22)
		if not p then
			return
		end
		down(c, {
			at = p,
			dir = drive + UP * 0.8,
			speed = if fin then 13 else 10,
			count = if fin then 6 else 3,
			life = if fin then 1.4 else 1.1,
			minor = not fin,
		})
		if fin then
			-- the crossing edge: the same sweep the other way up, a moment later, fainter
			local hip = sw.hip
			local h = if hip and hip.Parent then hip.Position else p - drive * 2.4
			local tangent = going(sw) or drive
			local out = unit(p - h, drive)
			edge(c, {
				center = h,
				bulge = unit(out + tangent * 0.5, out),
				normal = tilt(-tangent:Cross(out) + UP * 0.6, p, 0.7),
				r0 = 2.4,
				r1 = 3.4,
				life = 0.3,
				drive = drive,
				travel = 2,
				delay = 0.05,
				faint = true,
			})
			ArtKit.punch(c, p, "light", nil)
		end
	end)

	if fin then
		-- the feet come back down lightly (the clip lands about half a second after the hit)
		later(c, hitAt + 0.5, function()
			local r = ArtKit.root(c)
			if not r then
				return
			end
			local g = groundAt(c, r.Position)
			mark(c, g, 0.8, 2.6, 0.8)
			puff(c, g, UP, 0.28)
		end)
	end
end

-- ------------------------------------------------------------------ Z: Crane Kick (the launcher)

-- A rising kick that lifts the target (melee, hit on 0.233; the right foot climbs from low on the right to head
-- height on the left). The knee comes up and down is drawn up off the ground under it; the foot's primaries fan
-- through the climb; on the hit a tall edge leaves the foot and rises past the target with an echo behind it, a
-- soft ring is left on the ground under where it stood, and the down lying about is pulled up after it, then
-- rocks back down and settles (about a second).
local function craneKick(c: Ctx)
	local spec = c.spec
	local hitAt = spec.hitAt
	local reach = if spec.range > 0 then spec.range else 7

	later(c, 0.03, function()
		local r = ArtKit.root(c)
		if not r then
			return
		end
		local g = groundAt(c, r.Position)
		-- the ground's breath is drawn in under the lifted knee
		if g.hit and ArtKit.seen(c, g.pos) then
			FX.mesh("decal", {
				tex = "ring",
				cf = FX.onGround(g),
				size = Vector3.new(7, 0.05, 7),
				toSize = Vector3.new(2.4, 0.05, 2.4),
				color = skyOf(c.look),
				t = 0.75,
				toT = 0.25,
				life = math.max(0.08, hitAt - 0.05 - c.late),
				ease = "in",
			})
		end
		down(c, {
			at = g.pos + UP * 0.3,
			dir = UP,
			speed = 9,
			count = 4,
			scatter = 1.6,
			life = 0.9,
			minor = true,
		})
	end)
	local sw = swing(c, "RightFoot", 0.04, hitAt + 0.1, 2.6)

	later(c, hitAt, function()
		local r = ArtKit.root(c)
		if not r then
			return
		end
		local fwd = facing(c)
		local foot = sw.part
		local p = if foot and foot.Parent then foot.Position else r.Position + fwd * 2.4
		local tangent = going(sw) or unit(UP + fwd * 0.4, UP)
		-- the rising edge: stood up across the view, its middle the way the foot climbs, lifted past the target
		local rise = unit(UP * 1.2 + fwd * 0.5 + Vector3.new(tangent.X, 0, tangent.Z) * 0.35, UP)
		local hip = sw.hip
		local h = if hip and hip.Parent then hip.Position else r.Position
		local face = tilt(-fwd, p, 0.6)
		edge(c, {
			center = h + fwd * 1.2,
			bulge = rise,
			normal = face,
			r0 = 2.6,
			r1 = 4.4,
			life = 0.5,
			drive = rise,
			travel = 5.5,
		})
		edge(c, {
			center = h + fwd * 0.8 - UP * 0.4,
			bulge = rise,
			normal = face,
			r0 = 2.1,
			r1 = 3.4,
			life = 0.5,
			drive = rise,
			travel = 4,
			delay = 0.07,
			faint = true,
		})
		halo(c, { at = p, axis = rise, r0 = 0.4, r1 = 2.2, life = 0.24, travel = 1.6 })
		down(c, { at = p, dir = rise, speed = 15, count = 6, life = 1.4 })
		-- what the ground keeps, under where the target stood
		local g = groundAt(c, r.Position + fwd * math.min(reach * 0.6, 4.5))
		mark(c, g, 1.2, 4.2, 1.2)
		mark(c, g, 0.6, 2.4, 0.9, 0.08)
		puff(c, g, UP, 0.4)
		ArtKit.punch(c, p, "skill", c.look.pal.mid)
	end)
	-- the down pulled up after it, in three breaths, from round the ring
	for k = 1, 3 do
		later(c, hitAt + 0.05 * k, function()
			local r = ArtKit.root(c)
			if not r then
				return
			end
			local fwd = facing(c)
			local g = groundAt(c, r.Position + fwd * math.min(reach * 0.6, 4.5))
			down(c, {
				at = g.pos + UP * (0.3 + 0.5 * k),
				dir = UP,
				speed = 13 + 4 * k,
				count = 4,
				spread = 0.35,
				scatter = 1.5,
				life = 1.5,
			})
		end)
	end
end

-- ------------------------------------------------------------------ X: Flying Kick (an 18-stud dash)

type WingOpts = {
	follow: BasePart?, -- carried on this part (its -Z the way it flies)...
	at: CFrame?, -- ...or left standing here
	span0: number,
	span1: number,
	sweep0: number, -- degrees swept back
	sweep1: number,
	life: number,
	t: number, -- the milky body's transparency
	toT: number,
}

-- A pair of wings of air off the shoulders: a milky body with a darker band showing past its edge (no glow and no
-- clear glass: big glass reads as soap bubbles). The kit's wing is a right wing; the left is the same piece rolled
-- over.
local REAR = 52

local function wings(c: Ctx, o: WingOpts)
	if not ArtKit.has("ak_wing") then
		return
	end
	local look = c.look
	local base = o.at or CFrame.identity
	local function frame(side: number, span: number, sweep: number): CFrame
		local root = CFrame.new(0.9 * side, 0.9, 0.15)
			* CFrame.Angles(0, -math.rad(sweep) * side, 0)
			* CFrame.Angles(0, 0, math.rad(16) * side)
		if side < 0 then
			root *= CFrame.Angles(0, 0, math.pi)
		end
		-- reared up about their own span, leading edge high: lying flat they are two thin spikes from behind
		root *= CFrame.Angles(math.rad(REAR) * side, 0, 0)
		return base * root * CFrame.new(span / 2, 0, 0)
	end
	for _, side in { 1, -1 } do
		for layer = 1, 2 do
			local k = if layer == 1 then 1.07 else 1
			FX.mesh("ak_wing", {
				follow = o.follow,
				cf = frame(side, o.span0 * k, o.sweep0),
				toCF = frame(side, o.span1 * k, o.sweep1),
				size = Vector3.new(o.span0 * k, o.span0 * 0.1, o.span0 * 0.5 * k),
				toSize = Vector3.new(o.span1 * k, o.span1 * 0.1, o.span1 * 0.5 * k),
				color = if layer == 1 then skyOf(look) else look.pal.core,
				material = PLAIN,
				t = if layer == 1 then math.min(0.92, o.t + 0.12) else o.t,
				toT = o.toT,
				life = o.life,
				ease = "out",
			})
		end
	end
end

-- A step, a leap and a kick held out through the flight (DashStart is the hit frame, 0.30; the dash lasts
-- spec.activeFor). The crouch draws a ring in under the feet; the take-off leaves a soft ring and a burst of down
-- thrown back; through the flight a pair of wings of air is carried on the root as it really travels, opening
-- and sweeping back, and leaves its own ghosts standing in the air it passed through with down falling out of
-- them; where it lands the wings are let go, the ground keeps a small ring, and the down settles.
local function flyingKick(c: Ctx)
	local spec = c.spec
	local m = marks(c)
	local t0 = m.DashStart or spec.hitAt
	local span = if spec.activeFor > 0.05 then spec.activeFor else 0.25
	local t1 = m.DashEnd or (t0 + span)
	local studs = if spec.dashStuds > 0 then spec.dashStuds else 18

	later(c, 0.04, function()
		local r = ArtKit.root(c)
		if not r then
			return
		end
		local g = groundAt(c, r.Position)
		if g.hit and ArtKit.seen(c, g.pos) then
			FX.mesh("decal", {
				tex = "ring",
				cf = FX.onGround(g),
				size = Vector3.new(6.5, 0.05, 6.5),
				toSize = Vector3.new(2, 0.05, 2),
				color = skyOf(c.look),
				t = 0.75,
				toT = 0.3,
				life = math.max(0.08, t0 - 0.06 - c.late),
				ease = "in",
			})
		end
	end)

	later(c, t0, function()
		local r = ArtKit.root(c)
		if not r then
			return
		end
		local fwd = facing(c)
		local g = groundAt(c, r.Position)
		mark(c, g, 1, 4, 1.1)
		puff(c, g, -fwd + UP * 0.5, 0.4)
		down(c, { at = g.pos + UP * 0.6, dir = -fwd + UP * 0.9, speed = 13, count = 6, life = 1.3 })
		ArtKit.punch(c, r.Position, "light", nil)

		if ArtKit.seen(c, r.Position) then
			wings(c, {
				follow = r,
				span0 = 1.6,
				span1 = 5.2,
				sweep0 = 62,
				sweep1 = 30,
				life = t1 - t0 + 0.04,
				t = 0.4,
				toT = 0.55,
			})
		end

		-- what the root really passes through: ghosts of the wings left standing, down falling out of them
		local last = r.Position
		local gone = 0
		local nextGhost = 3
		local nextDown = 1.5
		ArtKit.tickAs(c, t1 - t0 + 0.1, function(e)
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
			local k = math.clamp(e / math.max(t1 - t0, 0.05), 0, 1)
			if gone >= nextGhost then
				nextGhost = gone + 3.4
				local wide = 1.6 + 3.6 * k
				wings(c, {
					at = CFrame.lookAt(p, p + stepV),
					span0 = wide,
					span1 = wide * 1.12,
					sweep0 = 62 - 32 * k,
					sweep1 = 70 - 32 * k,
					life = 0.3,
					t = 0.62,
					toT = 1,
				})
			end
			if gone >= nextDown then
				nextDown = gone + 2.2
				local right = stepV.Unit:Cross(UP)
				down(c, {
					at = p + right * ((math.random() - 0.5) * 6) + UP * 1,
					dir = UP * 0.4 - stepV.Unit,
					speed = 5,
					count = 1,
					life = 1.5,
					minor = true,
				})
			end
		end)
	end)

	later(c, t1, function()
		local r = ArtKit.root(c)
		if not r then
			return
		end
		local fwd = facing(c)
		-- the wings are let go: they carry on a little way, folding back, and thin out
		if ArtKit.seen(c, r.Position) then
			wings(c, {
				at = CFrame.lookAt(r.Position, r.Position + fwd),
				span0 = 5.2,
				span1 = 6,
				sweep0 = 30,
				sweep1 = 55,
				life = 0.3,
				t = 0.45,
				toT = 1,
			})
		end
		down(c, {
			at = r.Position + UP * 1.2,
			dir = fwd + UP * 0.7,
			speed = 9,
			count = 6,
			scatter = 1.6,
			life = 1.5,
		})
	end)
	-- the landing, when the feet come down (the clip lands a little after the dash ends)
	later(c, t1 + 0.17, function()
		local r = ArtKit.root(c)
		if not r then
			return
		end
		local g = groundAt(c, r.Position)
		mark(c, g, 0.8, 3, 0.9)
		puff(c, g, UP, 0.32)
	end)
end

-- ------------------------------------------------------------------ C: Feather Hop (a 14-stud hop, two kicks)

-- One of the hop's two big edges: stood up across the view at `at`, rolled `roll` degrees so the pair cross, flying
-- on the way the body goes, with its echo behind it.
local function crossEdge(
	c: Ctx,
	at: Vector3,
	fwd: Vector3,
	roll: number,
	s: number,
	faint: boolean?
)
	local right = fwd:Cross(UP)
	local a = math.rad(roll)
	local bulge = unit(UP * math.cos(a) + right * math.sin(a) + fwd * 0.45, UP)
	local face = tilt(-fwd, at, 0.5)
	-- (its middle passes through `at`: the arc's top is its radius, pressed, from its centre)
	edge(c, {
		center = at - bulge * (3 * s * PRESS),
		bulge = bulge,
		normal = face,
		r0 = 3 * s,
		r1 = 4.6 * s,
		life = 0.5,
		drive = fwd + bulge * 0.5,
		travel = 3.2,
		faint = faint,
	})
	if faint then
		return
	end
	edge(c, {
		center = at - bulge * (3 * s * PRESS) - fwd * 0.9,
		bulge = bulge,
		normal = face,
		r0 = 2.3 * s,
		r1 = 3.6 * s,
		life = 0.5,
		drive = fwd + bulge * 0.5,
		travel = 2.2,
		delay = 0.06,
		faint = true,
	})
end

-- The style's biggest move: a hop through the air with the arms spread like wings (the hit frame, 0.30, to 0.55),
-- a left kick at the top of it (Kick1), a light landing (Land) and a right kick out of it (Kick2). The crouch
-- draws a ring in; where the body leaves the ground it keeps a soft ring, with a thin ring of air lifting off it
-- and down thrown up; down falls slowly out of the air along the whole path; each kick throws one of two big
-- edges, and the second is thrown with the first's own line crossing it; the landing leaves its own small ring; the down takes a second and a half to settle.
local function featherHop(c: Ctx)
	local spec = c.spec
	local m = marks(c)
	local t0 = spec.hitAt
	local span = if spec.activeFor > 0.05 then spec.activeFor else 0.25
	local t1 = t0 + span
	local kick1 = m.Kick1 or (t0 + 0.09)
	local kick2 = m.Kick2 or (t0 + 0.38)
	local land = m.Land or t1
	local studs = if spec.dashStuds > 0 then spec.dashStuds else 14

	later(c, 0.04, function()
		local r = ArtKit.root(c)
		if not r then
			return
		end
		local g = groundAt(c, r.Position)
		if g.hit and ArtKit.seen(c, g.pos) then
			FX.mesh("decal", {
				tex = "ring",
				cf = FX.onGround(g),
				size = Vector3.new(9, 0.05, 9),
				toSize = Vector3.new(2.4, 0.05, 2.4),
				color = skyOf(c.look),
				t = 0.7,
				toT = 0.2,
				life = math.max(0.08, t0 - 0.06 - c.late),
				ease = "in",
			})
		end
		down(c, {
			at = g.pos + UP * 0.3,
			dir = UP,
			speed = 8,
			count = 5,
			scatter = 2.2,
			life = 1,
			minor = true,
		})
	end)

	later(c, t0, function()
		local r = ArtKit.root(c)
		if not r then
			return
		end
		local fwd = facing(c)
		-- the soft ring where it hops
		local g = groundAt(c, r.Position)
		mark(c, g, 1.2, 5.5, 1.5)
		halo(c, {
			at = g.pos + UP * 0.25,
			axis = UP,
			r0 = 1,
			r1 = 4.2,
			life = 0.5,
			travel = 1.1,
			t0 = 0.15,
		})
		puff(c, g, UP, 0.45)
		down(c, {
			at = g.pos + UP * 0.5,
			dir = UP + fwd * 0.3,
			speed = 17,
			count = 9,
			scatter = 1.4,
			life = 1.6,
		})
		ArtKit.punch(c, r.Position, "light", nil)

		-- a slow fall of down along the whole path, out of the air the body passed through
		local last = r.Position
		local gone = 0
		local nextDown = 0.8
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
				return
			end
			gone += step
			if gone > studs + 3 or gone < nextDown then
				return
			end
			nextDown = gone + 1.3
			local right = stepV.Unit:Cross(UP)
			down(c, {
				at = p + right * ((math.random() - 0.5) * 5) + UP * (1 + math.random() * 1.6),
				dir = UP * 0.5 - stepV.Unit * 0.6,
				speed = 4,
				count = 2,
				scatter = 0.8,
				life = 1.7,
			})
		end)
	end)

	local left = swing(c, "LeftFoot", t0 - 0.02, kick1 + 0.05, 2.6)
	later(c, kick1, function()
		local r = ArtKit.root(c)
		if not r then
			return
		end
		local fwd = facing(c)
		local foot = left.part
		local p = if foot and foot.Parent then foot.Position else r.Position + fwd * 2.5
		local mid = Vector3.new(r.Position.X, math.max(p.Y, r.Position.Y) + 1.4, r.Position.Z)
			+ fwd * 2.6
		crossEdge(c, mid, fwd, -42, 1.2)
		down(c, { at = p, dir = fwd + UP * 0.8, speed = 13, count = 5, life = 1.6 })
		ArtKit.punch(c, p, "skill", c.look.pal.mid)
	end)

	later(c, land, function()
		local r = ArtKit.root(c)
		if not r then
			return
		end
		local g = groundAt(c, r.Position)
		mark(c, g, 0.8, 3.4, 1)
		puff(c, g, UP, 0.34)
	end)

	local right = swing(c, "RightFoot", land - 0.02, kick2 + 0.05, 2.6)
	later(c, kick2, function()
		local r = ArtKit.root(c)
		if not r then
			return
		end
		local fwd = facing(c)
		local foot = right.part
		local p = if foot and foot.Parent then foot.Position else r.Position + fwd * 2.5
		-- the second edge, and the first's own line thrown again across it: the pair cross where the hop ends
		local mid = Vector3.new(r.Position.X, math.max(p.Y, r.Position.Y) + 1.8, r.Position.Z)
			+ fwd * 2.8
		crossEdge(c, mid, fwd, 42, 1.3)
		crossEdge(c, mid, fwd, -42, 1.3, true)
		down(
			c,
			{ at = p + UP * 0.8, dir = fwd + UP, speed = 15, count = 8, scatter = 0.8, life = 1.7 }
		)
		ArtKit.punch(c, p, "light", nil)
	end)
end

-- ------------------------------------------------------------------ the hit on the body

local SIZE: { [string]: number } =
	{ light = 1, finisher = 1.3, skill = 1.45, heavy = 1.6, ultimate = 1.6 }

-- A Crane Wing kick lands on `victim`: a light sharp snap (a thin ring flicked open face-on, a short edge across
-- the body) and a puff of down knocked out of the air round it, which drifts and settles. spec is nil on a
-- victim's or an onlooker's screen for a regular hit: the size comes from the hit's tier then. The skills land in
-- their own shapes: the Crane Kick's edge rises under the body with a ring left on the ground and down pulled up;
-- the Flying Kick is a wide flat burst with wings snapping open off it; the Feather Hop is two edges crossing.
local function hit(
	victim: Model,
	spec: any,
	at: Vector3,
	mine: boolean,
	tier: string,
	style: string
)
	local look = StyleKit.look(style)
	local c: Ctx = {
		model = victim,
		spec = spec,
		dir = FORWARD,
		point = at,
		late = 0,
		mine = mine,
		pal = look.pal,
		style = style,
		tier = look.tier,
		look = look,
	}
	-- (an enemy's server model is only its hitbox: the body a player sees is drawn apart from it)
	local chest = FX.partOf(victim, "UpperTorso")
	local p = if chest then chest.Position else at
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
	local right = away:Cross(UP)
	local id: string? = if type(spec) == "table" then spec.id else nil
	local s = SIZE[tier] or 1
	local lean = if math.random() < 0.5 then 1 else -1

	-- the snap
	halo(
		c,
		{ at = p - away * 0.4, axis = tilt(-away, p, 0.4), r0 = 0.3, r1 = 1.4 * s, life = 0.15 }
	)
	if ArtKit.seen(c, p) then
		FX.mesh("ball", {
			cf = CFrame.new(p - away * 0.3),
			size = Vector3.one * 0.7,
			toSize = Vector3.one * (1.5 * s),
			color = coreOf(look),
			t = 0.1,
			toT = 1,
			life = 0.09,
			ease = "out",
		})
	end

	if id == "crane_kick" then
		-- lifted: the edge rises under the body and goes up with it; the ground under it keeps a ring; the down
		-- lying about is pulled up after it
		local rise = unit(UP + away * 0.25, UP)
		edge(c, {
			center = p - UP * 3,
			bulge = rise,
			normal = tilt(-away, p, 0.5),
			r0 = 2.2,
			r1 = 3.3,
			life = 0.45,
			drive = rise,
			travel = 5,
		})
		local g = groundAt(c, p)
		mark(c, g, 0.9, 3.6, 1.1)
		halo(c, {
			at = g.pos + UP * 0.3,
			axis = UP,
			r0 = 0.8,
			r1 = 3,
			life = 0.4,
			travel = 1.6,
			t0 = 0.2,
		})
		down(c, {
			at = g.pos + UP * 0.6,
			dir = UP,
			speed = 20,
			count = 8,
			spread = 0.3,
			scatter = 1.2,
			life = 1.5,
		})
		down(c, { at = p, dir = rise, speed = 12, count = 4, life = 1.3 })
	elseif id == "flying_kick" then
		-- a wide flat burst: rings pressed wide across the blow, wings snapping open off the contact
		halo(c, {
			at = p,
			axis = tilt(-away, p, 0.3),
			across = right,
			r0 = 0.5,
			r1 = 2.5,
			wide = 1.9,
			life = 0.26,
		})
		halo(c, {
			at = p + away * 0.5,
			axis = tilt(-away, p, 0.3),
			across = right,
			r0 = 0.4,
			r1 = 1.7,
			wide = 2.4,
			life = 0.32,
			delay = 0.04,
			t0 = 0.3,
		})
		wings(c, {
			at = CFrame.lookAt(p - UP * 0.9, p - UP * 0.9 + away),
			span0 = 1.2,
			span1 = 4.6,
			sweep0 = 50,
			sweep1 = 8,
			life = 0.3,
			t = 0.3,
			toT = 1,
		})
		down(c, { at = p, dir = away + UP * 0.6, speed = 16, count = 9, spread = 0.9, life = 1.5 })
	elseif id == "feather_hop" then
		-- two edges crossing on the body, the second a moment after the first
		for k = 1, 2 do
			local a = math.rad(if k == 1 then -40 else 40)
			local bulge = unit(UP * math.cos(a) + right * math.sin(a) + away * 0.3, UP)
			edge(c, {
				center = p - bulge * 1.9,
				bulge = bulge,
				normal = tilt(-away, p, 0.5),
				r0 = 2,
				r1 = 3.1,
				life = 0.34,
				drive = bulge + away,
				travel = 1.6,
				delay = (k - 1) * 0.09,
			})
		end
		down(c, { at = p, dir = UP + away * 0.5, speed = 14, count = 9, spread = 0.9, life = 1.6 })
	else
		-- a regular kick: one short edge flicked across the body, leaning one way or the other
		local bulge = unit(UP * 0.7 + right * (0.8 * lean) + away * 0.3, UP)
		edge(c, {
			center = p - bulge * (1.3 * s),
			bulge = bulge,
			normal = tilt(-away, p, 0.5),
			r0 = 1.3 * s,
			r1 = 1.9 * s,
			life = 0.2,
			drive = bulge + away,
			travel = 0.9 * s,
		})
		down(c, {
			at = p,
			dir = away * 0.6 + UP,
			speed = 9 + 3 * s,
			count = if s > 1.2 then 6 else 4,
			life = if s > 1.2 then 1.4 else 1.1,
		})
		if tier ~= "light" then
			halo(c, {
				at = p,
				axis = tilt(-away, p, 0.4),
				r0 = 0.5,
				r1 = 2.1 * s,
				life = 0.22,
				delay = 0.04,
			})
		end
	end
end

-- ------------------------------------------------------------------ the module

local function cast(c: Ctx)
	local spec = c.spec
	if spec.id == "feather_hop" then
		featherHop(c)
	elseif spec.id == "flying_kick" or spec.kind == "mobility" then
		flyingKick(c)
	else
		craneKick(c)
	end
end

return { m1 = m1, cast = cast, hit = hit }
