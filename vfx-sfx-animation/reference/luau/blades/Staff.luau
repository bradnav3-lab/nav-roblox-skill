--!strict
-- Staff: the class's moves (the blades overhaul, 2026-11-10; docs/blades/staff.md, brief docs/BLADES_OVERHAUL.md).
-- the owner asked for the swords' skill moves to look "way more dramatic depending on the rarity of the sword ... almost
-- as dramatic as the arts in an anime way". A staff doesn't cut, it thumps, so nothing here has an edge:
--   * the wheel: the spinning staff drawn as what it really is, a fan of fading spokes laid on the staff every frame
--     and a rim drawn by its two ends, with a glass disc of displaced air inside it and rings of air pushed off it;
--   * thump rings: concentric bands with nothing sharp about them, stacked up the way the blow goes;
--   * the ground jumping: stones popping up out of it and dropping back, a column of dust climbing under the launch.
-- One move, four sizes (BladeKit.by): the same shape at every rarity, bigger and with more layers. Colours come from
-- the blade's look; the Rare and Legendary element is the look's garnish grown up (KIND). Times follow the server
-- (spec.hitAt) and the clip's markers; everything runs on effect time as the caster's.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Client = script.Parent.Parent
local ArtKit = require(Client.ArtKit)
local BladeKit = require(Client.BladeKit)
local FX = require(Client.FX)
local T = require(Client.FXTemplates)
local Net = require(Client.Net)
local VolumeFX = require(Client.VolumeFX)
local WaterFX = require(Client.WaterFX)

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AnimIds = require(Shared.AnimIds)
local StandIns = require(Shared.StandIns)

type Ctx = BladeKit.Ctx
type Look = BladeKit.Look

local WHITE = Color3.new(1, 1, 1)
local UP = Vector3.yAxis
local GLASS = Enum.Material.Glass
local WOOD = Color3.fromHex("#B89A6E")
local by = BladeKit.by

-- ------------------------------------------------------------------ safety and small things

local warned = false
local function report(where: string, err: any)
	if not warned then
		warned = true
		warn(`[Blades] Staff {where}: {err}`)
	end
end

-- A ticker that errors would break FX's frame loop: run it guarded, and once it fails, never again.
local function guard(fn: (number) -> ()): (number) -> ()
	local dead = false
	local function failed(err: any)
		report("tick", err)
	end
	return function(e: number)
		if dead then
			return
		end
		if not xpcall(fn, failed, e) then
			dead = true
		end
	end
end

local function tickAs(c: Ctx, life: number, fn: (number) -> ()): FX.TickHandle
	return ArtKit.tickAs(c, life, guard(fn))
end

local function every(c: Ctx, life: number, step: number, fn: (number) -> ()): FX.TickHandle
	return ArtKit.every(c, life, step, guard(fn))
end

local function has(piece: string, fallback: string): string
	return if ArtKit.has(piece) then piece else fallback
end

local function unit(v: Vector3, default: Vector3): Vector3
	return if v.Magnitude > 1e-4 then v.Unit else default
end

local function flat(v: Vector3, default: Vector3): Vector3
	return unit(Vector3.new(v.X, 0, v.Z), default)
end

-- The clip's markers for this cast (seconds from its start): the blade's own clip or the one it borrows.
local function marks(c: Ctx): { [string]: number }
	local key = StandIns.clipKey("blade", c.item, c.spec.move, 1)
	local name = if key then (AnimIds.bySpec :: any)[key] else nil
	local clip = if name then (AnimIds.clips :: any)[name] else nil
	return if clip and type(clip.markers) == "table" then clip.markers else {}
end

local function dustOf(g: FX.Ground): Color3
	local pale = Color3.fromRGB(204, 190, 164)
	return if g.hit then g.color:Lerp(pale, 0.55) else pale
end

-- ------------------------------------------------------------------ the staff

-- The held staff: the real weapon mesh (it runs along its own Z, the far end at -Z), or the blade line when the mesh
-- isn't in (the lead's Blade box is a 3.6-stud sword's; a 6-stud staff gripped 1.8 from its butt reaches past it).
type Staff = { part: BasePart, far: Vector3, butt: Vector3, grip: Vector3 }

local function staffOf(c: Ctx): Staff?
	local held = c.model:FindFirstChild("EB_Weapon")
	local hand = FX.partOf(c.model, "RightHand")
	if held then
		for _, ch in held:GetChildren() do
			if ch:IsA("MeshPart") and ch.Name ~= "Blade" then
				local half = ch.Size.Z / 2
				local far, butt = Vector3.new(0, 0, -half), Vector3.new(0, 0, half)
				local grip = far:Lerp(butt, 0.7)
				if hand then
					local z = ch.CFrame:PointToObjectSpace(hand.Position).Z
					grip = Vector3.new(0, 0, math.clamp(z, -half, half))
				end
				local staff: Staff = { part = ch, far = far, butt = butt, grip = grip }
				return staff
			end
		end
	end
	local b = c.blade
	if b and b.Parent then
		local line: Staff = {
			part = b,
			far = Vector3.new(0, 0, -1.55),
			butt = Vector3.new(0, 0, 4.45),
			grip = Vector3.new(0, 0, 2.65),
		}
		return line
	end
	return nil
end

local function at(s: Staff, localPoint: Vector3): Vector3
	return s.part.CFrame:PointToWorldSpace(localPoint)
end

local function tipOf(c: Ctx, s: Staff?): Vector3
	if s and s.part.Parent then
		return at(s, s.far)
	end
	local r = ArtKit.root(c)
	return ArtKit.hand(c, "RightHand") + (if r then r.CFrame.LookVector else c.dir) * 4
end

-- ------------------------------------------------------------------ the element (the garnish grown up)

type Kind = "plain" | "air" | "water" | "ice" | "arc" | "light"
local KIND: { [string]: Kind } = {
	wind = "air",
	drops = "water",
	spray = "water",
	coral = "water",
	frost = "ice",
	arcs = "arc",
	lantern = "light",
	moon = "light",
}

local function kindOf(look: Look): Kind
	return KIND[look.garnish] or "plain"
end

-- ------------------------------------------------------------------ pieces

-- One blunt glowing bar from p to q, w thick (it keeps its thickness: nothing a staff draws thins to an edge).
local function bar(
	p: Vector3,
	q: Vector3,
	w: number,
	color: Color3,
	toColor: Color3?,
	t: number,
	life: number,
	delay: number?
)
	local d = q - p
	local len = d.Magnitude
	if len < 1e-3 then
		return
	end
	FX.mesh("cylinder", {
		cf = ArtKit.alongX((p + q) / 2, d),
		size = Vector3.new(len + w * 0.5, w, w),
		color = color,
		toColor = toColor,
		t = t,
		toT = 1,
		fadeAt = 0.2,
		life = life,
		delay = delay,
	})
end

type ThumpOpts = {
	at: Vector3,
	axis: Vector3?, -- the way the blow goes (default up: a ring lying flat)
	r0: number,
	r1: number,
	life: number,
	color: Color3,
	toColor: Color3?,
	glass: boolean?,
	delay: number?,
	travel: number?, -- studs it moves along its axis over its life
}

-- A thump ring: a fat round band swelling out, optionally carried along its axis (pushed air, a ring climbing).
local function thump(c: Ctx, o: ThumpOpts)
	if not ArtKit.seen(c, o.at) then
		return
	end
	local axis = unit(o.axis or UP, UP)
	local cf = ArtKit.along(o.at, axis)
	-- a round tube, as thick as it is wide: the fat torus for small rings, the thin one for wide ones (the fat one
	-- scaled past a few studs is a washer as wide as a floor)
	local fat = o.r1 < 2.2
	local tube = if fat then 0.3 else 0.12
	FX.mesh(if fat then has("ak_torus_fat", "ring") else has("ak_torus", "ring"), {
		cf = cf,
		toCF = if o.travel then cf + axis * o.travel else nil,
		size = Vector3.new(o.r0 * 2, math.max(0.3, tube * o.r0 * 2), o.r0 * 2),
		toSize = Vector3.new(o.r1 * 2, math.max(0.3, tube * o.r1 * 1.3), o.r1 * 2),
		-- (white only as a tint: a ring that starts pure white stays white for most of its life)
		color = if o.color == WHITE then c.pal.mid:Lerp(WHITE, 0.45) else o.color,
		toColor = o.toColor,
		material = if o.glass then GLASS else nil,
		t = if o.glass then 0.3 else 0.05,
		toT = 1,
		fadeAt = 0.35,
		life = o.life,
		delay = o.delay,
		ease = "expo",
	})
end

local function dust(c: Ctx, p: Vector3, count: number, scale: number)
	local g = ArtKit.ground(c, p)
	ArtKit.sheet(c, g.pos + Vector3.new(0, 0.6, 0), T.dustSoft, count, dustOf(g), scale)
end

-- The blade's garnish thrown from p along v (the lead's own shed, so a blade's skill sheds what its M1 does).
local function garnish(c: Ctx, p: Vector3, v: Vector3, count: number, big: boolean)
	local n = ArtKit.n(c, count, p, 0)
	if n > 0 then
		BladeKit.shed(c.look, p, v, n, big)
	end
end

-- Chips of wood knocked off the blow.
local function chips(c: Ctx, p: Vector3, dir: Vector3, count: number, speed: number)
	WaterFX.chunks({
		at = p,
		dir = dir,
		speed = speed,
		count = ArtKit.n(c, count, p, 1),
		size = 0.4,
		spread = 0.7,
		color = WOOD,
		material = Enum.Material.Wood,
		rest = 0.8,
		solid = true,
		ignore = c.model,
		minor = true,
	})
end

local function mote(c: Ctx, p: Vector3, vel: Vector3, size: number, life: number, rise: number)
	VolumeFX.puff({
		at = p,
		vel = vel,
		size = size,
		toSize = size * 0.3,
		life = life,
		colors = { WHITE, c.pal.mid, c.look.neon },
		alpha = { 0, 0.1, 0.25, 1 },
		rise = rise,
		drag = 2.2,
		minor = true,
	})
end

-- The stones of the ground thrown up from p.
local function stones(
	c: Ctx,
	g: FX.Ground,
	dir: Vector3,
	count: number,
	speed: number,
	size: number
)
	WaterFX.rocks({
		at = g.pos + UP * 0.3,
		dir = dir,
		speed = speed,
		count = ArtKit.n(c, count, g.pos, 2),
		size = size,
		spread = 0.7,
		color = g.color,
		material = g.material,
		ignore = c.model,
	})
end

-- The element's burst at p, thrown along dir (Rare and up): s is its size (1 = a Rare's, 1.5 a Legendary's). Blunt:
-- every kind goes off as a round thump with its element thrown out of it.
local function burst(c: Ctx, p: Vector3, dir: Vector3, s: number)
	if not ArtKit.seen(c, p) then
		return
	end
	local kind = kindOf(c.look)
	local pal = c.pal
	local d = unit(dir, UP)
	if kind == "light" then
		ArtKit.flare(c, p, 3 * s, pal.mid, 0.4)
		for _ = 1, ArtKit.n(c, math.floor(9 * s), p, 3) do
			mote(
				c,
				p + VolumeFX.dir(0.2) * s,
				(d * 0.6 + VolumeFX.dir(0.4)) * 7,
				0.42 * s,
				1.3 + math.random(),
				6
			)
		end
	elseif kind == "arc" then
		for i = 1, ArtKit.n(c, math.floor(3 + 2 * s), p, 2) do
			local to = p + (d * 0.4 + VolumeFX.dir(0)).Unit * (3 + 2 * math.random()) * s
			if i % 2 == 0 then
				to = ArtKit.ground(c, to).pos
			end
			ArtKit.bolt(c, p, to, {
				width = 0.3 * s,
				color = pal.mid,
				life = 0.26,
				jag = 0.16,
				branches = 1,
				flicker = 2,
				delay = 0.03 * i,
			})
		end
		ArtKit.flare(c, p, 2.2 * s, pal.mid, 0.22)
	elseif kind == "water" then
		WaterFX.drops({
			at = p,
			dir = d + UP * 0.5,
			speed = 20 * s,
			count = ArtKit.n(c, math.floor(14 * s), p, 4),
			size = 0.5 * s,
			spread = 0.7,
			color = pal.mid,
			ignore = c.model,
		})
		local g = ArtKit.ground(c, p)
		if g.hit and (p - g.pos).Magnitude < 3 then
			WaterFX.crown(g.pos, g.normal, 2.6 * s, pal.mid:Lerp(pal.edge, 0.25))
			WaterFX.wet(g.pos, g.normal, 5 * s, 2.5)
		end
	elseif kind == "ice" then
		WaterFX.chunks({
			at = p,
			dir = d + UP * 0.4,
			speed = 22 * s,
			count = ArtKit.n(c, math.floor(10 * s), p, 3),
			size = 0.6 * s,
			spread = 0.8,
			color = pal.mid:Lerp(pal.edge, 0.3),
			ignore = c.model,
			rest = 1.4,
		})
		FX.mesh("decal", {
			tex = "frost",
			cf = FX.onGround(ArtKit.ground(c, p), math.random() * 6),
			size = Vector3.new(7 * s, 0.05, 7 * s),
			color = pal.mid,
			t = 0.15,
			toT = 1,
			fadeAt = 0.7,
			life = 2.4,
		})
	elseif kind == "air" then
		garnish(c, p, d * 24, math.floor(6 * s), true)
	else
		-- wood and dust: chips, a puff of the ground
		chips(c, p, d + UP * 0.5, math.floor(6 * s), 20)
		ArtKit.sheet(c, p, T.dustSoft, 2, dustOf(ArtKit.ground(c, p)), 1.1 * s)
	end
	thump(c, {
		at = p,
		axis = d,
		r0 = 0.6,
		r1 = 3.6 * s,
		life = 0.45,
		color = pal.mid,
		toColor = pal.edge,
		glass = kind == "air" or kind == "plain",
	})
end

-- What the element leaves round `pts` for `seconds` (Rare and up).
local function linger(c: Ctx, pts: { Vector3 }, seconds: number, s: number)
	if #pts == 0 then
		return
	end
	local kind = kindOf(c.look)
	if kind == "light" or kind == "ice" then
		every(c, seconds * 0.7, 0.08, function()
			local p = pts[math.random(1, #pts)]
			if ArtKit.seen(c, p) then
				local rise = if kind == "light" then 5 else -2
				mote(
					c,
					p + VolumeFX.dir(0.2) * 1.4,
					VolumeFX.dir(0.5) * 1.5,
					0.32 * s,
					1 + math.random(),
					rise
				)
			end
		end)
	elseif kind == "arc" then
		every(c, seconds * 0.75, 0.13, function()
			local a = pts[math.random(1, #pts)]
			if ArtKit.seen(c, a) then
				local g = ArtKit.ground(c, a + VolumeFX.dir(0) * 2.5)
				ArtKit.bolt(c, a + UP * (0.5 + math.random() * 2), g.pos, {
					width = 0.16 * s,
					color = c.pal.mid,
					life = 0.14,
					jag = 0.2,
					glow = false,
				})
			end
		end)
	elseif kind == "water" then
		for i = 1, #pts, 2 do
			local g = ArtKit.ground(c, pts[i])
			WaterFX.wet(g.pos, g.normal, 4 * s, seconds)
		end
	else
		-- dust still hanging and settling
		every(c, seconds * 0.4, 0.3, function()
			local p = pts[math.random(1, #pts)]
			dust(c, p, 1, 0.9 * s)
		end)
	end
end

-- The staff's own trail (FX.bladeTrail: the look every regular hit has), run out to the staff's real far end.
local function trail(c: Ctx, s: Staff?, from: number, to: number, life: number)
	local b = c.blade
	if not (b and b.Parent) then
		return
	end
	local held: Instance = b
	ArtKit.cue(c, from, function()
		if not held:IsDescendantOf(workspace) then
			return
		end
		local far = if s and s.part.Parent
			then b.CFrame:PointToObjectSpace(at(s, s.far))
			else Vector3.new(0, 0, -1.55)
		FX.bladeTrail(b, far * 0.2, far, c.pal.mid, math.max(0.05, to - from), life)
	end)
end

-- The gather in the wind-up: both ends of the staff swell with light (riding it); a blade with a character draws its
-- garnish in; a Rare's whole length lights; a Legendary's body charges.
local function gather(c: Ctx, s: Staff?, seconds: number)
	local left = seconds - c.late
	if left < 0.06 then
		return
	end
	local tier = c.tier
	local pal = c.pal
	if s and ArtKit.seen(c, tipOf(c, s)) then
		local size = by(tier, 0.9, 1.2, 1.6, 2.2)
		for k, e in { s.far, s.butt } do
			FX.mesh("ball", {
				follow = s.part,
				cf = CFrame.new(e),
				size = Vector3.one * 0.25,
				toSize = Vector3.one * size * (if k == 1 then 1 else 0.7),
				color = WHITE,
				toColor = pal.mid,
				t = 0.1,
				toT = 0,
				life = left,
				sizeEase = "in",
			})
		end
		if tier >= 3 then
			FX.mesh("cylinder", {
				follow = s.part,
				cf = CFrame.new((s.far + s.butt) / 2) * CFrame.Angles(0, math.pi / 2, 0),
				size = Vector3.new((s.far - s.butt).Magnitude, 0.3, 0.3),
				toSize = Vector3.new((s.far - s.butt).Magnitude, 0.8, 0.8),
				color = c.look.neon,
				toColor = pal.mid,
				t = 0.7,
				toT = 0.3,
				life = left,
			})
		end
	end
	if tier >= 2 then
		every(c, left, 0.05, function()
			local tip = tipOf(c, s)
			if not ArtKit.seen(c, tip) then
				return
			end
			local from = tip + VolumeFX.dir(0.1) * by(tier, 2, 2.4, 3.2, 4.2)
			if c.look.garnish ~= "dust" then -- (dust belongs on the ground: drawn in through the air it hangs like balloons)
				garnish(c, from, (tip - from) * 7, 1, false)
			end
			if tier >= 3 and kindOf(c.look) == "arc" then
				ArtKit.bolt(
					c,
					tip,
					from,
					{ width = 0.14, color = pal.mid, life = 0.08, jag = 0.22, glow = false }
				)
			end
		end)
	end
	if tier >= 4 then
		ArtKit.charge(c, { color = pal.mid, seconds = seconds, strength = 0.8 })
	end
end

-- The held pose: a gleam runs the staff's length and both ends wink.
local function gleam(c: Ctx, s: Staff?, when: number, run: number)
	if not s then
		return
	end
	ArtKit.cue(c, when, function()
		if s.part.Parent == nil or not ArtKit.seen(c, tipOf(c, s)) then
			return
		end
		local w = by(c.tier, 0.5, 0.6, 0.8, 1)
		FX.mesh("ball", {
			follow = s.part,
			cf = CFrame.new(s.butt),
			toCF = CFrame.new(s.far),
			size = Vector3.new(w, w, w * 2.6),
			color = WHITE,
			toColor = c.pal.mid,
			t = 0,
			toT = 0.2,
			life = run,
			ease = "in",
		})
		-- the wink: a small round ring off the far end
		FX.after(run, function()
			if s.part.Parent then
				local tip = at(s, s.far)
				thump(c, {
					at = tip,
					axis = unit(tip - at(s, s.butt), UP),
					r0 = 0.2,
					r1 = w * 1.8,
					life = 0.24,
					color = WHITE,
					toColor = c.pal.mid,
				})
			end
		end)
	end)
end

-- ------------------------------------------------------------------ Z: Spinning Wall

-- Walls spinning now, so a shot the server stops on one (Net.ProjectileEnded near the fighter) is drawn knocked away.
type Wall = { c: Ctx, untilT: number, center: Vector3, fwd: Vector3, r: number }
local walls: { [Model]: Wall } = {}

-- A shot knocked out of the air at p by the wheel.
local function deflect(w: Wall, p: Vector3)
	local c = w.c
	local prev = FX.others
	FX.others = not c.mine
	local tier = c.tier
	local pal = c.pal
	-- on the wheel, where the shot met it
	local onDisc = p - w.fwd * (p - w.center):Dot(w.fwd)
	local off = onDisc - w.center
	if off.Magnitude > w.r then
		onDisc = w.center + off.Unit * w.r
	end
	local s = by(tier, 1, 1.2, 1.5, 2)
	FX.mesh("ball", {
		cf = CFrame.new(onDisc),
		size = Vector3.one * 0.5,
		toSize = Vector3.one * 2.4 * s,
		color = WHITE,
		toColor = pal.mid,
		t = 0,
		toT = 1,
		life = 0.18,
		ease = "expo",
	})
	thump(c, {
		at = onDisc + w.fwd * 0.3,
		axis = w.fwd,
		r0 = 0.4,
		r1 = 2.6 * s,
		life = 0.3,
		color = WHITE,
		toColor = pal.mid,
		travel = 1.5,
	})
	-- knocked aside: stubby bars flung out round the spot, the garnish thrown back the way the shot came
	local side = w.fwd:Cross(UP)
	for i = 1, ArtKit.n(c, 5, onDisc, 3) do
		local a = (i + math.random()) * 1.3
		local d = (side * math.cos(a) + UP * math.sin(a) + w.fwd * 0.5).Unit
		bar(onDisc + d * 0.6, onDisc + d * (1.8 + s), 0.3 * s, WHITE, pal.mid, 0, 0.16)
	end
	garnish(c, onDisc, (w.fwd + UP * 0.4) * 18, by(tier, 3, 4, 6, 8), true)
	if tier >= 3 then
		burst(c, onDisc, w.fwd, 0.6 * s)
	end
	ArtKit.punch(c, onDisc, "light", pal.mid)
	FX.others = prev
end

Net.ProjectileEnded.On(function(data: any)
	local p = data and data.at
	if typeof(p) ~= "Vector3" then
		return
	end
	local now = FX.now()
	for model, w in walls do
		if now > w.untilT or model.Parent == nil then
			walls[model] = nil
		elseif (p - w.center).Magnitude < w.r + 4 then
			local ok: boolean, err: any = pcall(deflect :: any, w, p)
			if not ok then
				report("deflect", err)
			end
		end
	end
end)

-- A guard that stops shots for spec.seconds from the hit frame: the staff spins in the fist, an upright wheel facing
-- forward. The spokes and the rim are laid on the staff itself every frame, so the wheel is wherever the staff is.
local function spinningWall(c: Ctx)
	local tier = c.tier
	local pal = c.pal
	local m = marks(c)
	local hitAt = c.spec.hitAt
	local guard0 = m.GuardStart or hitAt
	local hold = if c.spec.seconds > 0 then c.spec.seconds else ArtKit.ride(c.spec)
	if hold > 3 then
		hold = (m.GuardEnd or (guard0 + 0.8)) - guard0
	end
	local guard1 = guard0 + hold
	local spin0 = math.min(m.Swing or (guard0 - 0.13), guard0)
	local s = staffOf(c)
	local rimW = by(tier, 0.45, 0.55, 0.7, 0.9)
	local rimLife = by(tier, 0.16, 0.2, 0.26, 0.32)
	local outer = by(tier, 4.6, 5.4, 6.8, 8.8) -- how far the air it pushes reaches (the staff's own rim is about 4.2)

	gather(c, s, spin0)
	trail(c, s, spin0, guard1, by(tier, 0.1, 0.12, 0.14, 0.16))

	-- the wheel
	ArtKit.cue(c, spin0, function()
		if not s then
			return
		end
		local prevFar: Vector3? = nil
		local prevButt = Vector3.zero
		local skimAt = -1
		local span = guard1 - spin0
		local wall: Wall? = nil
		tickAs(c, span + 0.06, function(e)
			if s.part.Parent == nil then
				return
			end
			local far, butt, grip = at(s, s.far), at(s, s.butt), at(s, s.grip)
			local r = ArtKit.root(c)
			local fwd = if r then flat(r.CFrame.LookVector, c.dir) else c.dir
			if e >= guard0 - spin0 and e <= span then
				-- the server's guard is up: shots that end here were stopped by it
				local w: Wall = wall
					or {
						c = c,
						untilT = FX.now() + (span - e) + 0.15,
						center = grip,
						fwd = fwd,
						r = (far - grip).Magnitude,
					}
				if not wall then
					wall = w
					walls[c.model] = w
				end
				w.center = grip
				w.fwd = fwd
			end
			local was = prevFar
			local wasButt = prevButt
			-- (a step too short to draw is left to grow: slow motion and high frame rates lay the same wheel)
			local step = if was then (far - was).Magnitude else 0
			if was and step < 0.9 then
				return
			end
			prevFar = far
			prevButt = butt
			if e > span or not was or step > 9 or not ArtKit.seen(c, grip) then
				return
			end
			-- a spoke where the staff is, the rim where its ends went
			bar(far, butt, by(tier, 0.34, 0.4, 0.48, 0.6), pal.mid, pal.edge, 0.4, rimLife * 0.6)
			bar(was, far, rimW, WHITE, pal.mid, 0, rimLife)
			bar(wasButt, butt, rimW * 0.7, pal.mid, pal.edge, 0.15, rimLife * 0.8)
			if tier >= 3 then
				bar(was, far, rimW * 2.6, c.look.neon, pal.edge, 0.55, rimLife * 0.8)
			end
			-- an end skims the floor: dust off it, and the garnish
			local low = if far.Y < butt.Y then far else butt
			if e > skimAt then
				local g = ArtKit.ground(c, low + UP)
				if g.hit and low.Y - g.pos.Y < 0.9 then
					skimAt = e + 0.16
					ArtKit.sheet(
						c,
						g.pos + UP * 0.4,
						T.dustSoft,
						1,
						dustOf(g),
						by(tier, 0.7, 0.8, 0.9, 1)
					)
					garnish(
						c,
						g.pos + UP * 0.3,
						(far - was) * 18 + UP * 6,
						by(tier, 1, 2, 2, 3),
						false
					)
					if tier >= 4 then
						stones(c, g, UP + (far - was).Unit, 2, 16, 0.5)
					end
				end
			end
		end)
	end)

	-- the guard snaps up: the air inside the wheel turns to glass, a ring opens to its rim
	ArtKit.cue(c, guard0, function()
		local r = ArtKit.root(c)
		if not r then
			return
		end
		local fwd = flat(r.CFrame.LookVector, c.dir)
		local center = if s and s.part.Parent then at(s, s.grip) else ArtKit.hand(c, "RightHand")
		local rim = if s then (s.far - s.grip).Magnitude else 4.2
		thump(c, {
			at = center,
			axis = fwd,
			r0 = 0.8,
			r1 = rim,
			life = 0.3,
			color = WHITE,
			toColor = pal.mid,
		})
		if tier >= 2 then
			thump(c, {
				at = center,
				axis = fwd,
				r0 = 1,
				r1 = outer,
				life = 0.45,
				color = pal.mid,
				glass = true,
				travel = 2,
			})
		end
		local g = ArtKit.ground(c, r.Position)
		for k = -1, 1 do
			dust(c, g.pos + fwd:Cross(UP) * k * 2.5 + fwd, 1, by(tier, 0.8, 0.9, 1, 1.1))
		end
		if tier >= 3 then
			burst(c, center + fwd, fwd, by(tier, 1, 1, 0.9, 1.3))
		end
		if tier >= 4 then
			ArtKit.groundWave(c, g, 6, dustOf(g), 0.4, nil, 0.6)
		end
		ArtKit.punch(c, center, by(tier, "light", "light", "skill", "heavy"), pal.mid)

		-- while it holds: the glass disc of air in the wheel (redrawn where the fist is), and air pushed off its face
		local disc = has("ak_ripple", "ring")
		local turn = 0
		every(c, hold - 0.05, 0.09, function()
			local at0 = if s and s.part.Parent then at(s, s.grip) else center
			if not ArtKit.seen(c, at0) then
				return
			end
			turn += 0.7
			FX.mesh(disc, {
				cf = ArtKit.along(at0 + fwd * 0.15, fwd) * CFrame.Angles(0, turn, 0),
				size = Vector3.new(rim * 1.9, 0.5, rim * 1.9),
				toSize = Vector3.new(rim * 2.05, 0.5, rim * 2.05),
				color = pal.mid,
				material = GLASS,
				t = by(tier, 0.62, 0.55, 0.5, 0.45),
				toT = 1,
				fadeAt = 0.3,
				life = 0.2,
				spin = 12,
			})
		end)
		local pushEvery = by(tier, 0.4, 0.27, 0.2, 0.16)
		local n = 0
		every(c, hold - 0.1, pushEvery, function()
			local at0 = if s and s.part.Parent then at(s, s.grip) else center
			n += 1
			thump(c, {
				at = at0 + fwd * 0.4,
				axis = fwd,
				r0 = rim * 0.85,
				r1 = outer,
				life = by(tier, 0.3, 0.34, 0.4, 0.46),
				color = if tier >= 3 and n % 2 == 0 then pal.mid else pal.core,
				toColor = pal.mid,
				glass = tier < 3 or n % 2 == 1,
				travel = by(tier, 2, 3, 4.5, 6.5),
			})
			if tier >= 2 then
				-- the garnish flung off the rim, the way it turns
				local a = math.random() * math.pi * 2
				local side = fwd:Cross(UP)
				local out = side * math.cos(a) + UP * math.sin(a)
				garnish(c, at0 + out * rim, (out + fwd * 0.4) * 14, by(tier, 1, 2, 3, 4), false)
			end
		end)
		if tier >= 3 then
			-- the element rides the rim
			local kind = kindOf(c.look)
			every(c, hold - 0.05, by(tier, 1, 1, 0.07, 0.05), function()
				local at0 = if s and s.part.Parent then at(s, s.grip) else center
				if not ArtKit.seen(c, at0) then
					return
				end
				local side = fwd:Cross(UP)
				local a = math.random() * math.pi * 2
				local out = side * math.cos(a) + UP * math.sin(a)
				local tan = side * -math.sin(a) + UP * math.cos(a)
				local p0 = at0 + out * rim
				if kind == "arc" then
					local b = a + 0.5 + math.random() * 0.8
					ArtKit.bolt(c, p0, at0 + (side * math.cos(b) + UP * math.sin(b)) * rim * 1.15, {
						width = 0.2,
						color = pal.mid,
						life = 0.12,
						jag = 0.18,
						glow = tier >= 4,
					})
				elseif kind == "light" then
					mote(c, p0, tan * 9 + fwd * 2, 0.4, 0.8 + math.random() * 0.6, 4)
				else
					garnish(c, p0, tan * 16, 1, false)
				end
			end)
		end
		if tier >= 4 then
			-- a second, wider wheel of air turning the other way round the first
			local a = 0
			every(c, hold - 0.1, 0.07, function()
				local at0 = if s and s.part.Parent then at(s, s.grip) else center
				if not ArtKit.seen(c, at0) then
					return
				end
				a -= 0.55
				local side = fwd:Cross(UP)
				for k = 0, 2 do
					local b = a + k * math.pi * 2 / 3
					-- (two short runs each, so the bars bend round the wheel)
					local p0 = at0 + (side * math.cos(b) + UP * math.sin(b)) * (outer - 0.6)
					for j = 1, 2 do
						local bb = b - 0.3 * j
						local p1 = at0 + (side * math.cos(bb) + UP * math.sin(bb)) * (outer - 0.6)
						bar(p0, p1, 0.5, pal.mid:Lerp(WHITE, 0.4), pal.edge, 0.1, 0.2)
						p0 = p1
					end
				end
			end)
		end
	end)

	-- the guard drops: the wheel lets its air go
	ArtKit.cue(c, guard1, function()
		walls[c.model] = nil
		local r = ArtKit.root(c)
		if not r then
			return
		end
		local fwd = flat(r.CFrame.LookVector, c.dir)
		local center = if s and s.part.Parent then at(s, s.grip) else ArtKit.hand(c, "RightHand")
		local rim = if s then (s.far - s.grip).Magnitude else 4.2
		thump(c, {
			at = center,
			axis = fwd,
			r0 = rim,
			r1 = outer * 1.25,
			life = by(tier, 0.35, 0.4, 0.5, 0.6),
			color = pal.mid,
			glass = tier < 3,
			travel = 1.5,
		})
		local side = fwd:Cross(UP)
		local pts: { Vector3 } = {}
		for i = 1, by(tier, 4, 6, 8, 10) do
			local a = i * 2.4
			local out = side * math.cos(a) + UP * math.sin(a)
			table.insert(pts, center + out * rim)
			garnish(c, center + out * rim, out * 14, by(tier, 1, 1, 2, 2), tier >= 2)
		end
		dust(c, r.Position + fwd * 2, by(tier, 1, 2, 2, 3), by(tier, 0.9, 1, 1.1, 1.2))
		if tier >= 3 then
			burst(c, center + fwd * 1.5, fwd, by(tier, 1, 1, 1, 1.5))
			linger(c, pts, by(tier, 1, 1, 2, 2.8), by(tier, 1, 1, 1, 1.4))
		end
		if tier >= 4 then
			ArtKit.flare(c, center, 5, pal.mid, 0.3)
			ArtKit.punch(c, center, "skill", pal.mid)
		end
	end)
end

-- ------------------------------------------------------------------ X: Pole Launcher

-- The staff's end comes up off the ground under the target and carries on overhead (a launcher: 9 x 6 ahead). The
-- thump rings stack up the way the blow goes, the ground jumps and a column of dust climbs under whoever was hit.
local function poleLauncher(c: Ctx)
	local tier = c.tier
	local pal = c.pal
	local m = marks(c)
	local hitAt = c.spec.hitAt
	local swing0 = math.min(m.Swing or (hitAt - 0.065), hitAt - 0.02)
	local swing1 = math.max(m.SwingEnd or (hitAt + 0.07), hitAt + 0.03)
	local s = staffOf(c)
	local R = by(tier, 4, 5.5, 7, 10) -- the widest thump ring's radius
	local rise = by(tier, 5, 6, 7.5, 9.5) -- how high the stack and the dust climb

	gather(c, s, swing0)
	trail(c, s, swing0, swing1, by(tier, 0.14, 0.16, 0.2, 0.24))

	-- the scrape: the low end drags the ground before it comes up
	ArtKit.cue(c, swing0 * 0.5, function()
		local tip = tipOf(c, s)
		local g = ArtKit.ground(c, tip + UP)
		if g.hit and tip.Y - g.pos.Y < 2.5 then
			dust(c, g.pos, by(tier, 1, 2, 2, 3), by(tier, 0.8, 1, 1.2, 1.5))
			garnish(c, g.pos + UP * 0.3, UP * 10, by(tier, 1, 2, 3, 4), false)
		end
	end)

	-- the rise: a blunt bar of light where the end really goes, in a wider sheath
	if s then
		ArtKit.cue(c, swing0, function()
			local prev: Vector3? = nil
			local span = swing1 - swing0 + 0.03
			local w = by(tier, 0.6, 0.75, 0.95, 1.25)
			local life = by(tier, 0.24, 0.3, 0.4, 0.52)
			tickAs(c, span + 0.04, function(e)
				if s.part.Parent == nil or e > span then
					return
				end
				local cur = at(s, s.far)
				local was = prev
				local step = if was then (cur - was).Magnitude else 0
				if was and step < 0.5 then
					return
				end
				prev = cur
				if not was or step > 12 or not ArtKit.seen(c, cur) then
					return
				end
				bar(was, cur, w, WHITE, pal.mid, 0, life)
				bar(was, cur, w * 1.9, pal.mid, pal.edge, 0.65, life * 0.8)
				garnish(c, cur, (cur - was) * 16, by(tier, 1, 1, 2, 2), false)
			end)
		end)
	end

	ArtKit.cue(c, hitAt, function()
		local r = ArtKit.root(c)
		if not r then
			return
		end
		local tip = tipOf(c, s)
		local g = ArtKit.ground(c, tip + UP)
		local base = g.pos
		local fwd = flat(r.CFrame.LookVector, c.dir)
		local dustCol = dustOf(g)

		-- the heart of the blow, on the staff's end
		if tier >= 3 then
			ArtKit.flare(c, tip, by(tier, 3, 3, 4.4, 6.2), pal.mid, 0.32)
		else
			FX.mesh("ball", {
				cf = CFrame.new(tip),
				size = Vector3.one * 0.7,
				toSize = Vector3.one * by(tier, 2.6, 3.4, 4, 5),
				color = WHITE,
				toColor = pal.mid,
				t = 0,
				toT = 1,
				life = 0.2,
				ease = "expo",
			})
		end
		-- thump rings: the widest on the ground, each one above it smaller and a beat later, climbing
		local rings = by(tier, 2, 3, 4, 5)
		for k = 0, rings - 1 do
			local share = k / rings
			thump(c, {
				at = base + UP * (0.3 + rise * share),
				r0 = 0.6,
				r1 = R * (1 - 0.6 * share),
				life = by(tier, 0.36, 0.42, 0.5, 0.6),
				color = if k == 0 then WHITE else pal.core,
				toColor = pal.mid,
				delay = 0.045 * k,
				travel = 1.2,
			})
		end
		if tier >= 3 then
			thump(c, {
				at = base + UP * 0.5,
				r0 = 1,
				r1 = R * 1.5,
				life = 0.6,
				color = pal.mid,
				glass = true,
				delay = 0.05,
			})
		end
		-- the ground jumps: stones pop up out of it round the blow and drop back, loose ones fly
		FX.craterRocks(
			g,
			R * 0.5,
			ArtKit.n(c, by(tier, 5, 7, 9, 12), base, 3),
			by(tier, 0.7, 0.85, 1, 1.3),
			0.25
		)
		if tier >= 3 then
			FX.craterRocks(g, R * 0.9, ArtKit.n(c, by(tier, 0, 0, 8, 12), base, 3), 0.8, 0.12)
		end
		stones(
			c,
			g,
			UP,
			by(tier, 4, 6, 9, 14),
			by(tier, 20, 24, 28, 34),
			by(tier, 0.5, 0.6, 0.7, 0.9)
		)
		chips(c, tip, UP + fwd * 0.3, by(tier, 2, 4, 5, 6), 18)
		garnish(c, tip, UP * by(tier, 15, 18, 22, 26), by(tier, 3, 5, 7, 10), true)
		-- the column of dust climbing under the launch
		if tier >= 3 then
			ArtKit.groundWave(c, g, math.min(R * 0.6, 5), dustCol, 0.4, nil, 0.6)
		end
		local climb = by(tier, 0.3, 0.4, 0.55, 0.7)
		every(c, climb, 0.055, function(e)
			local h = rise * math.min(1, e / climb)
			ArtKit.sheet(
				c,
				base + UP * (0.5 + h),
				T.dustSoft,
				1,
				dustCol,
				by(tier, 0.8, 1, 1.1, 1.3) * (1 - 0.4 * e / climb)
			)
		end)
		if tier >= 2 then
			-- the dust winds up the column
			FX.mesh(has("ak_helix", "ring"), {
				cf = CFrame.new(base + UP * 0.5),
				toCF = CFrame.new(base + UP * (rise * 0.5)),
				size = Vector3.new(R * 0.9, 1, R * 0.9),
				toSize = Vector3.new(R * 0.5, rise, R * 0.5),
				color = dustCol,
				material = Enum.Material.SmoothPlastic,
				t = 0.3,
				toT = 1,
				fadeAt = 0.4,
				life = by(tier, 0.5, 0.55, 0.7, 0.85),
				spin = 10,
				ease = "out",
			})
			FX.mesh("decal", {
				tex = "crack",
				cf = FX.onGround(g, math.random() * 6),
				size = Vector3.new(R * 1.5, 0.05, R * 1.5),
				color = g.color:Lerp(Color3.new(0, 0, 0), 0.7),
				t = 0.1,
				toT = 1,
				fadeAt = 0.6,
				life = by(tier, 1, 1.1, 2, 2.6),
			})
		end
		if tier >= 3 then
			local es = by(tier, 1, 1, 1.1, 1.5)
			burst(c, tip, UP, es)
			local pts: { Vector3 } = {}
			for i = 1, 6 do
				table.insert(pts, ArtKit.inDisc(base, R * 0.6) + UP * (0.5 + i * rise / 8))
			end
			linger(c, pts, by(tier, 1, 1, 2.2, 3), es)
		end
		if tier >= 4 then
			ArtKit.crater(c, g, 4.5, { glow = pal.mid, rocks = 0, life = 3 })
			-- a helix of the blade's own light inside the dust
			FX.mesh(has("ak_helix", "ring"), {
				cf = CFrame.new(base + UP * 0.5),
				toCF = CFrame.new(base + UP * (rise * 0.6)),
				size = Vector3.new(R * 0.5, 1, R * 0.5),
				toSize = Vector3.new(R * 0.35, rise * 1.2, R * 0.35),
				color = WHITE,
				toColor = pal.mid,
				t = 0.05,
				toT = 1,
				fadeAt = 0.4,
				life = 0.7,
				spin = -14,
				ease = "out",
			})
		end
		ArtKit.punch(c, tip, by(tier, "light", "skill", "heavy", "heavy"), pal.mid)
	end)

	-- the top of the swing: the last ring, overhead
	ArtKit.cue(c, swing1, function()
		local tip = tipOf(c, s)
		thump(c, {
			at = tip,
			r0 = 0.4,
			r1 = by(tier, 2.2, 2.8, 3.6, 5),
			life = 0.32,
			color = WHITE,
			toColor = pal.mid,
			travel = 1.5,
		})
		garnish(c, tip, UP * 14, by(tier, 2, 3, 4, 6), false)
	end)

	if tier >= 4 then
		-- the delayed burst, after the staff has passed: the column lets go overhead
		ArtKit.cue(c, hitAt + 0.2, function()
			local r = ArtKit.root(c)
			if not r then
				return
			end
			local fwd = flat(r.CFrame.LookVector, c.dir)
			local g = ArtKit.ground(c, r.Position + fwd * 6)
			local top = g.pos + UP * rise
			ArtKit.flare(c, top, 5.5, pal.mid, 0.3)
			for k = 0, 1 do
				thump(c, {
					at = top - UP * k * 2.5,
					r0 = 1,
					r1 = R * (0.9 - 0.25 * k),
					life = 0.5,
					color = WHITE,
					toColor = pal.mid,
					delay = 0.05 * k,
				})
			end
			burst(c, top, UP, 1.2)
			ArtKit.sheet(c, top, T.dustSoft, 2, dustOf(g), 1.4)
			ArtKit.punch(c, top, "skill", pal.mid)
		end)
	end
	if tier >= 2 then
		gleam(c, s, swing1 + 0.04, by(tier, 0.14, 0.14, 0.16, 0.18))
	end
end

-- ------------------------------------------------------------------ the hit on the victim

-- A staff skill lands on `victim` (only the launcher hits): a blunt thump on the body, rings climbing with it.
local function hit(victim: Model, spec: any, p: Vector3, mine: boolean, _tier: string, item: string)
	local look = BladeKit.look(item)
	local tier = BladeKit.tier(item)
	local pal = look.pal
	local c: Ctx = {
		model = victim,
		spec = spec,
		dir = Vector3.new(0, 0, -1),
		point = p,
		late = 0,
		mine = mine,
		pal = pal,
		item = item,
		class = "staff",
		tier = tier,
		look = look,
		blade = nil,
		offBlade = nil,
	}
	if not ArtKit.seen(c, p) then
		return
	end
	local prev = FX.others
	FX.others = not mine and not FX.isMine(victim)
	local me = Players.LocalPlayer
	local from = FX.rootOf(if mine and me then me.Character else nil)
	local cam = workspace.CurrentCamera
	local away = if from
		then flat(p - from.Position, Vector3.new(0, 0, -1))
		elseif cam then flat(p - cam.CFrame.Position, Vector3.new(0, 0, -1))
		else Vector3.new(0, 0, -1)
	local w = by(tier, 2.6, 3.2, 4, 5.4)
	FX.mesh("ball", {
		cf = CFrame.new(p),
		size = Vector3.one * 0.6,
		toSize = Vector3.one * w,
		color = WHITE,
		toColor = pal.mid,
		t = 0,
		toT = 1,
		life = 0.18,
		ease = "expo",
	})
	-- the thump, face on to whoever landed it
	for k = 0, by(tier, 1, 1, 2, 2) do
		thump(c, {
			at = p,
			axis = -away,
			r0 = 0.5,
			r1 = w * (1 - 0.3 * k),
			life = 0.32,
			color = if k == 0 then WHITE else pal.core,
			toColor = pal.mid,
			delay = 0.05 * k,
		})
	end
	-- lifted: rings climbing the body
	for k = 0, by(tier, 1, 2, 2, 3) do
		thump(c, {
			at = p - UP * 2,
			r0 = w * 0.5,
			r1 = w * (0.75 - 0.12 * k),
			life = 0.4,
			color = pal.mid,
			toColor = pal.edge,
			delay = 0.05 * k,
			travel = 4 + k * 1.5,
		})
	end
	chips(c, p, UP + away * 0.4, by(tier, 2, 3, 4, 5), 16)
	garnish(c, p, UP * 18, by(tier, 3, 4, 6, 8), true)
	ArtKit.sheet(
		c,
		p - UP * 1.5,
		T.dustSoft,
		by(tier, 1, 2, 2, 3),
		dustOf(ArtKit.ground(c, p)),
		1.2
	)
	if tier >= 3 then
		burst(c, p + UP * 0.5, UP, by(tier, 0.7, 0.7, 0.8, 1.15))
	end
	if tier >= 4 then
		ArtKit.flare(c, p, 4.5, pal.mid, 0.28)
	end
	FX.others = prev
end

-- ------------------------------------------------------------------ the module

local function cast(c: Ctx)
	if c.spec.kind == "self" or c.spec.id == "spinning_wall" then
		spinningWall(c)
	else
		poleLauncher(c)
	end
end

return { cast = cast, hit = hit }
