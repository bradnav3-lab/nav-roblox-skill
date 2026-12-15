--!strict
-- Polearm: the class's moves (the blades overhaul, 2026-11-10; docs/blades/polearm.md, brief docs/BLADES_OVERHAUL.md).
-- the owner asked for the swords' skill moves to look "way more dramatic depending on the rarity of the sword ... almost
-- as dramatic as the arts in an anime way". A polearm's whole point is reach, so everything it draws happens at the
-- far end of the pole:
--   * the band: the light the pole's head really sweeps, laid frame by frame where the head is (never at a fixed spot);
--   * the reach arc: one huge flat half-ring thrown off the sweep, tipped up at its far side so the camera behind sees
--     it open, racing out to the move's real range;
--   * the slam's crown: an upright arch bursting up across the view from where the pole's far end comes down, over a
--     shock ring and cracks that run on ahead of it;
--   * the gleam that runs up the pole to its head while a pose is held.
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
local by = BladeKit.by

-- ------------------------------------------------------------------ safety and small things

local warned = false
local function report(where: string, err: any)
	if not warned then
		warned = true
		warn(`[Blades] Polearm {where}: {err}`)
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

-- The dust a spot of ground gives off: its own colour, greyed.
local function dustOf(g: FX.Ground): Color3
	local pale = Color3.fromRGB(200, 188, 166)
	return if g.hit then g.color:Lerp(pale, 0.55) else pale
end

-- ------------------------------------------------------------------ the pole

-- The held pole: the real weapon mesh (it runs along its own Z, the head at -Z), or the blade line when the mesh
-- isn't in (the lead's Blade box is a 3.6-stud sword's: a pole's head is further out than its tip).
type Pole = { part: BasePart, far: Vector3, butt: Vector3 }

local function poleOf(c: Ctx): Pole?
	local held = c.model:FindFirstChild("EB_Weapon")
	if held then
		for _, ch in held:GetChildren() do
			if ch:IsA("MeshPart") and ch.Name ~= "Blade" then
				local half = ch.Size.Z / 2
				local pole: Pole =
					{ part = ch, far = Vector3.new(0, 0, -half), butt = Vector3.new(0, 0, half) }
				return pole
			end
		end
	end
	local b = c.blade
	if b and b.Parent then
		-- a 7-stud pole gripped 1.8 from its butt, in the Blade box's space (its centre is 2.65 down the hand's -Z)
		return { part = b, far = Vector3.new(0, 0, -2.55), butt = Vector3.new(0, 0, 4.45) }
	end
	return nil
end

local function headOf(c: Ctx, p: Pole?): Vector3
	if p and p.part.Parent then
		return p.part.CFrame:PointToWorldSpace(p.far)
	end
	local r = ArtKit.root(c)
	local hand = ArtKit.hand(c, "RightHand")
	return hand + (if r then r.CFrame.LookVector else c.dir) * 5
end

-- A point `share` of the way from the head (0) to the butt (1).
local function onPole(p: Pole, share: number): Vector3
	return p.part.CFrame:PointToWorldSpace(p.far:Lerp(p.butt, share))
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

-- One glowing 3D segment from p to q, w thick.
local function seg(
	p: Vector3,
	q: Vector3,
	w: number,
	color: Color3,
	toColor: Color3?,
	t: number,
	life: number,
	delay: number?,
	material: Enum.Material?
)
	local d = q - p
	local len = d.Magnitude
	if len < 1e-3 then
		return
	end
	FX.mesh("cylinder", {
		cf = ArtKit.alongX((p + q) / 2, d),
		size = Vector3.new(len + w * 0.5, w, w),
		toSize = Vector3.new(len + w * 0.5, w * 0.35, w * 0.35),
		color = color,
		toColor = toColor,
		material = material,
		t = t,
		toT = 1,
		fadeAt = 0.3,
		life = life,
		delay = delay,
	})
end

-- The crescent kit pieces lie flat (thickness along Y) and bulge toward -Z with their tips along X. For an arc of
-- outer radius 1: depth = the box along the bulge, width = tip to tip, offset = how far the box's centre (a
-- MeshPart's origin) sits from the arc's centre (measured from art/vfx/build_artkit.py's blade and slash).
type Crescent = { depth: number, width: number, offset: number }
local CRESCENTS: { [string]: Crescent } = {
	ak_blade = { depth = 0.827, width = 1.97, offset = 0.587 }, -- 160 degrees, thick, a sharp outer edge
	ak_slash = { depth = 1.342, width = 2.0, offset = 0.329 }, -- 220 degrees, a thin band
}

-- Where to draw crescent `name` as an arc of radius r round `center`, bulging toward `bulge`, lying in the plane
-- whose normal is `normal`.
local function crescent(
	name: string,
	center: Vector3,
	bulge: Vector3,
	normal: Vector3,
	r: number,
	thick: number
): (CFrame, Vector3)
	local g = CRESCENTS[name] or CRESCENTS.ak_slash
	local nrm = unit(normal, UP)
	local b = unit(bulge - nrm * nrm:Dot(bulge), nrm:Cross(Vector3.xAxis))
	local z = -b
	return CFrame.fromMatrix(center + b * g.offset * r, nrm:Cross(z), nrm, z),
		Vector3.new(g.width * r, thick, g.depth * r)
end

type ArcOpts = {
	center: Vector3,
	bulge: Vector3,
	normal: Vector3,
	r0: number,
	r1: number,
	thick: number,
	color: Color3,
	toColor: Color3?,
	material: Enum.Material?,
	t: number,
	life: number,
	delay: number?,
	turn: number?, -- radians it swings on round its normal over its life (the sweep's follow-through)
	body: boolean?, -- the thick blade (ak_blade) instead of the thin band (ak_slash)
	fadeAt: number?,
}

-- One crescent growing from r0 to r1.
local function arc(c: Ctx, o: ArcOpts)
	if not ArtKit.seen(c, o.center) then
		return
	end
	local name = if o.body then "ak_blade" else "ak_slash"
	if not ArtKit.has(name) then
		-- the Art kit isn't in yet: a plain ring band stands in
		ArtKit.ring(c, {
			at = o.center,
			up = o.normal,
			r0 = o.r0,
			r1 = o.r1,
			life = o.life,
			color = o.color,
			toColor = o.toColor,
			material = o.material,
			t0 = o.t,
			height = o.thick,
			delay = o.delay,
		})
		return
	end
	local cf0, s0 = crescent(name, o.center, o.bulge, o.normal, o.r0, o.thick)
	local b1 = o.bulge
	if o.turn then
		b1 = CFrame.fromAxisAngle(unit(o.normal, UP), o.turn):VectorToWorldSpace(o.bulge)
	end
	local cf1, s1 = crescent(name, o.center, b1, o.normal, o.r1, o.thick * 0.45)
	FX.mesh(name, {
		cf = cf0,
		toCF = cf1,
		size = s0,
		toSize = s1,
		color = o.color,
		toColor = o.toColor,
		material = o.material,
		t = o.t,
		toT = 1,
		fadeAt = o.fadeAt or 0.35,
		life = o.life,
		delay = o.delay,
		ease = "expo",
	})
end

-- A point on the half-ring ahead of `center`: a = -1 at the right end, 0 dead ahead, 1 at the left end.
local function onArc(center: Vector3, fwd: Vector3, right: Vector3, r: number, a: number): Vector3
	local ang = a * math.pi / 2
	return center + (fwd * math.cos(ang) - right * math.sin(ang)) * r
end

-- A soft dust sheet off the ground at p.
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

-- A mote of the blade's light that hangs and drifts.
local function mote(c: Ctx, at: Vector3, vel: Vector3, size: number, life: number, rise: number)
	VolumeFX.puff({
		at = at,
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

-- The element's burst at `at`, thrown along `dir` (Rare and up): s is its size (1 = a Rare's, 1.5 a Legendary's).
local function burst(c: Ctx, at: Vector3, dir: Vector3, s: number)
	if not ArtKit.seen(c, at) then
		return
	end
	local kind = kindOf(c.look)
	local pal = c.pal
	local d = unit(dir, UP)
	if kind == "light" then
		-- lantern light flares: a warm heart, a halo, motes that rise and hang
		ArtKit.flare(c, at, 3.2 * s, pal.mid, 0.26)
		ArtKit.ring(c, {
			at = at,
			up = d,
			r0 = 0.6,
			r1 = 3.4 * s,
			life = 0.45,
			color = pal.mid,
			toColor = pal.edge,
			height = 0.5 * s,
			fat = true,
		})
		for _ = 1, ArtKit.n(c, math.floor(9 * s), at, 3) do
			mote(
				c,
				at + VolumeFX.dir(0.2) * 1.2 * s,
				(d * 0.6 + VolumeFX.dir(0.5)) * 7,
				0.42 * s,
				1.4 + math.random() * 1.1,
				7
			)
		end
	elseif kind == "arc" then
		-- arcs leap off the head and earth themselves
		for i = 1, ArtKit.n(c, math.floor(3 + 2 * s), at, 2) do
			local out = (d * 0.5 + VolumeFX.dir(0)).Unit * (3 + 2.5 * math.random()) * s
			local to = at + out
			if i % 2 == 0 then
				to = ArtKit.ground(c, to).pos
			end
			ArtKit.bolt(c, at, to, {
				width = 0.3 * s,
				color = pal.mid,
				life = 0.26,
				jag = 0.16,
				branches = 1,
				flicker = 2,
				delay = 0.03 * i,
			})
		end
		ArtKit.flare(c, at, 2.4 * s, pal.mid, 0.22)
	elseif kind == "water" then
		WaterFX.drops({
			at = at,
			dir = d + UP * 0.5,
			speed = 20 * s,
			count = ArtKit.n(c, math.floor(14 * s), at, 4),
			size = 0.5 * s,
			spread = 0.6,
			color = pal.mid,
			ignore = c.model,
		})
		local g = ArtKit.ground(c, at)
		if g.hit and (at - g.pos).Magnitude < 3 then
			WaterFX.crown(g.pos, g.normal, 2.6 * s, pal.mid:Lerp(pal.edge, 0.25))
			WaterFX.wet(g.pos, g.normal, 5 * s, 2.5)
		end
	elseif kind == "ice" then
		WaterFX.chunks({
			at = at,
			dir = d + UP * 0.4,
			speed = 22 * s,
			count = ArtKit.n(c, math.floor(10 * s), at, 3),
			size = 0.6 * s,
			spread = 0.7,
			color = pal.mid:Lerp(pal.edge, 0.3),
			ignore = c.model,
			rest = 1.4,
		})
		local g = ArtKit.ground(c, at)
		FX.mesh("decal", {
			tex = "frost",
			cf = FX.onGround(g, math.random() * 6),
			size = Vector3.new(7 * s, 0.05, 7 * s),
			color = pal.mid,
			t = 0.15,
			toT = 1,
			fadeAt = 0.7,
			life = 2.4,
		})
	elseif kind == "air" then
		-- a whirl of displaced air: a glass ring across the throw, slivers flung round it
		ArtKit.ring(c, {
			at = at,
			up = d,
			r0 = 0.8,
			r1 = 4 * s,
			life = 0.5,
			color = pal.mid,
			material = GLASS,
			t0 = 0.3,
			height = 0.9 * s,
			fat = true,
		})
		garnish(c, at, d * 26, math.floor(6 * s), true)
	else
		garnish(c, at, (d + UP * 0.4) * 24, math.floor(7 * s), true)
		VolumeFX.puff({
			at = at,
			vel = d * 6,
			size = 1.2 * s,
			toSize = 3.4 * s,
			life = 0.3,
			colors = { pal.core, pal.mid },
			alpha = { 0.5, 1 },
			material = GLASS,
			drag = 4,
		})
	end
end

-- What the element leaves along `pts` for `seconds` (Rare and up): motes drifting, arcs still crawling, wet ground.
local function linger(c: Ctx, pts: { Vector3 }, seconds: number, s: number)
	if #pts == 0 then
		return
	end
	local kind = kindOf(c.look)
	local pal = c.pal
	if kind == "light" then
		every(c, seconds * 0.7, 0.07, function()
			local p = pts[math.random(1, #pts)]
			if ArtKit.seen(c, p) then
				mote(
					c,
					p + VolumeFX.dir(0.2) * 1.4,
					VolumeFX.dir(0.6) * 1.5,
					0.34 * s,
					1.1 + math.random(),
					5
				)
			end
		end)
	elseif kind == "arc" then
		every(c, seconds * 0.75, 0.13, function()
			local a = pts[math.random(1, #pts)]
			if not ArtKit.seen(c, a) then
				return
			end
			local g = ArtKit.ground(c, a + VolumeFX.dir(0) * 2.5)
			ArtKit.bolt(c, a + UP * (0.5 + math.random() * 2), g.pos, {
				width = 0.16 * s,
				color = pal.mid,
				life = 0.14,
				jag = 0.2,
				glow = false,
			})
		end)
	elseif kind == "water" then
		for i = 1, #pts, 2 do
			local g = ArtKit.ground(c, pts[i])
			WaterFX.wet(g.pos, g.normal, 4 * s, seconds)
		end
	elseif kind == "ice" then
		every(c, seconds * 0.5, 0.12, function()
			local p = pts[math.random(1, #pts)]
			if ArtKit.seen(c, p) then
				mote(c, p + VolumeFX.dir(0.3), VolumeFX.dir(0.2), 0.26 * s, 0.9, -2)
			end
		end)
	elseif kind == "air" then
		every(c, seconds * 0.45, 0.1, function()
			local p = pts[math.random(1, #pts)]
			garnish(c, p + UP * math.random() * 2, VolumeFX.dir(0.3) * 9, 1, false)
		end)
	end
end

-- The band: the light the pole's head really sweeps. Every frame from `from` to `to` (cast time) a thick glowing
-- segment is laid from where the head was to where it is, in a wider sheath, with a see-through plate filling the
-- sweep back toward the hands; long steps are bent round the grip so the band curves like the swing. `path` collects
-- the head's positions for whoever draws on from them.
type BandOpts = {
	from: number,
	to: number,
	w: number,
	life: number,
	plate: number, -- how far back down the pole the plate reaches (a share of the pole; 0 = no plate)
	shed: number?, -- garnish pieces shed off the head per step
	path: { Vector3 }?,
}

local function band(c: Ctx, p: Pole, o: BandOpts)
	ArtKit.cue(c, o.from, function()
		local prev: Vector3? = nil
		local prevGrip = Vector3.zero
		local pal = c.pal
		local span = o.to - o.from
		tickAs(c, span + 0.05, function(e)
			if p.part.Parent == nil or e > span + 0.02 then
				return
			end
			local cur = onPole(p, 0)
			local grip = onPole(p, 0.72)
			local was = prev
			local wasGrip = prevGrip
			-- (a step too short to draw is left to grow: slow motion and high frame rates lay the same band)
			local step = if was then (cur - was).Magnitude else 0
			if was and step < 0.6 then
				return
			end
			prev = cur
			prevGrip = grip
			if o.path then
				table.insert(o.path, cur)
			end
			if not was or step > 14 or not ArtKit.seen(c, cur) then
				return
			end
			local parts = math.clamp(math.ceil(step / 1.6), 1, 4)
			local a = was
			local aGrip = wasGrip
			for k = 1, parts do
				local u = k / parts
				local g = wasGrip:Lerp(grip, u)
				local arm0, arm1 = was - wasGrip, cur - grip
				local len = arm0.Magnitude + (arm1.Magnitude - arm0.Magnitude) * u
				local b = g + unit(arm0:Lerp(arm1, u), arm1) * len
				seg(a, b, o.w, WHITE, pal.mid, 0, o.life)
				seg(a, b, o.w * 2.2, c.look.neon, pal.edge, 0.62, o.life * 0.8)
				if o.plate > 0 then
					local tangent = unit(b - a, Vector3.xAxis)
					local mid = (a + b) / 2
					local back = (aGrip + g) / 2 - mid
					local radial = back - tangent * tangent:Dot(back)
					if radial.Magnitude > 0.2 then
						local depth = radial.Magnitude * o.plate
						local y = tangent:Cross(radial.Unit)
						FX.mesh("block", {
							cf = CFrame.fromMatrix(mid + radial.Unit * depth / 2, tangent, y),
							size = Vector3.new((b - a).Magnitude + 0.3, 0.1, depth),
							color = pal.mid,
							toColor = pal.edge,
							t = 0.8,
							toT = 1,
							life = o.life * 0.55,
						})
					end
				end
				a = b
				aGrip = g
			end
			if o.shed and o.shed > 0 then
				garnish(c, cur, (cur - was) * 22, o.shed, false)
			end
		end)
	end)
end

-- The pole's own trail (FX.bladeTrail: the look every regular hit has), run out to the pole's real head.
local function trail(c: Ctx, p: Pole?, from: number, to: number, life: number)
	local b = c.blade
	if not (b and b.Parent) then
		return
	end
	local held: Instance = b
	ArtKit.cue(c, from, function()
		if not held:IsDescendantOf(workspace) then
			return
		end
		local far = if p and p.part.Parent
			then b.CFrame:PointToObjectSpace(onPole(p, 0))
			else Vector3.new(0, 0, -2.55)
		FX.bladeTrail(b, far * 0.25, far, c.pal.mid, math.max(0.05, to - from), life)
	end)
end

-- The gather in the wind-up: a point of light swelling on the pole's head (riding it), and for a blade with a
-- character its garnish drawn in to the head; a Rare's head glows in its element; a Legendary's body charges.
local function gather(c: Ctx, p: Pole?, seconds: number)
	if seconds - c.late < 0.06 then
		return
	end
	local tier = c.tier
	local pal = c.pal
	if p and ArtKit.seen(c, headOf(c, p)) then
		local size = by(tier, 0.9, 1.2, 1.7, 2.4)
		FX.mesh("ball", {
			follow = p.part,
			cf = CFrame.new(p.far),
			size = Vector3.one * 0.25,
			toSize = Vector3.one * size,
			color = WHITE,
			toColor = pal.mid,
			t = 0.1,
			toT = 0,
			life = math.max(0.05, seconds - c.late),
			sizeEase = "in",
		})
		if tier >= 3 then
			FX.mesh("ball", {
				follow = p.part,
				cf = CFrame.new(p.far),
				size = Vector3.one * 0.6,
				toSize = Vector3.one * size * 2.3,
				color = c.look.neon,
				t = 0.75,
				toT = 0.5,
				life = math.max(0.05, seconds - c.late),
				sizeEase = "in",
			})
			-- the head's half of the pole lights
			local a, b = p.far, p.far:Lerp(p.butt, 0.45)
			FX.mesh("cylinder", {
				follow = p.part,
				cf = CFrame.new((a + b) / 2) * CFrame.Angles(0, math.pi / 2, 0),
				size = Vector3.new((a - b).Magnitude, 0.3, 0.3),
				toSize = Vector3.new((a - b).Magnitude, 0.75, 0.75),
				color = c.look.neon,
				toColor = pal.mid,
				t = 0.7,
				toT = 0.3,
				life = math.max(0.05, seconds - c.late),
			})
		end
	end
	if tier >= 2 then
		every(c, seconds - c.late, 0.05, function()
			local head = headOf(c, p)
			if not ArtKit.seen(c, head) then
				return
			end
			local from = head + VolumeFX.dir(0.1) * by(tier, 2, 2.4, 3.2, 4.2)
			garnish(c, from, (head - from) * 7, 1, false)
			if tier >= 3 and kindOf(c.look) == "arc" then
				ArtKit.bolt(c, head, from, {
					width = 0.14,
					color = pal.mid,
					life = 0.08,
					jag = 0.22,
					glow = false,
				})
			end
		end)
	end
	if tier >= 4 then
		ArtKit.charge(c, { color = pal.mid, seconds = seconds, strength = 0.8 })
	end
end

-- The held pose: a gleam runs up the pole from the hands to its head and winks there.
local function gleam(c: Ctx, p: Pole?, at: number, run: number)
	if not p then
		return
	end
	ArtKit.cue(c, at, function()
		if p.part.Parent == nil or not ArtKit.seen(c, headOf(c, p)) then
			return
		end
		local s = by(c.tier, 0.5, 0.6, 0.8, 1)
		FX.mesh("ball", {
			follow = p.part,
			cf = CFrame.new(p.far:Lerp(p.butt, 0.7)),
			toCF = CFrame.new(p.far),
			size = Vector3.new(s, s, s * 2.6),
			color = WHITE,
			toColor = c.pal.mid,
			t = 0,
			toT = 0.2,
			life = run,
			ease = "in",
		})
		-- the wink: two needles crossing on the head
		for k = 0, 1 do
			FX.mesh("cylinder", {
				follow = p.part,
				cf = CFrame.new(p.far) * CFrame.Angles(0, 0, math.pi / 4 + k * math.pi / 2),
				size = Vector3.new(0.3, 0.12, 0.12),
				toSize = Vector3.new(s * 6, 0.05, 0.05),
				color = WHITE,
				toColor = c.pal.mid,
				t = 0,
				toT = 1,
				fadeAt = 0.4,
				life = 0.26,
				delay = run,
				ease = "expo",
			})
		end
	end)
end

-- ------------------------------------------------------------------ Z: Sweeping Arc

-- One flat sweep from the right to the left: a 180 degree cone, spec.range studs. The band follows the head through
-- the swing; on the hit the reach arc is thrown off it and races out to the range.
local function sweepingArc(c: Ctx)
	local tier = c.tier
	local pal = c.pal
	local m = marks(c)
	local hitAt = c.spec.hitAt
	local swing0 = m.Swing or (hitAt - 0.065)
	local swing1 = m.SwingEnd or (hitAt + 0.06)
	local range = if c.spec.range > 0 then c.spec.range else 12
	local p = poleOf(c)

	gather(c, p, swing0)
	trail(c, p, swing0, swing1, by(tier, 0.14, 0.16, 0.2, 0.24))
	if p then
		band(c, p, {
			from = swing0,
			to = swing1 + 0.02,
			w = by(tier, 0.5, 0.65, 0.85, 1.15),
			life = by(tier, 0.24, 0.32, 0.42, 0.55),
			plate = by(tier, 0.3, 0.38, 0.46, 0.55),
			shed = by(tier, 1, 1, 2, 2),
		})
	end

	-- Legendary: the reach is marked on the ground through the wind-up (the line the arc will take)
	if tier >= 4 then
		ArtKit.cue(c, 0.04, function()
			local r = ArtKit.root(c)
			if not r then
				return
			end
			local g = ArtKit.ground(c, r.Position)
			local fwd = flat(r.CFrame.LookVector, c.dir)
			arc(c, {
				center = g.pos + UP * 0.15,
				bulge = fwd,
				normal = UP,
				r0 = range * 0.55,
				r1 = range,
				thick = 0.2,
				color = pal.mid,
				t = 0.6,
				life = math.max(0.1, swing0 - 0.04),
				fadeAt = 0.85,
			})
		end)
	end

	ArtKit.cue(c, hitAt, function()
		local r = ArtKit.root(c)
		if not r then
			return
		end
		local head = headOf(c, p)
		local fwd = flat(r.CFrame.LookVector, c.dir)
		local right = fwd:Cross(UP)
		local center = Vector3.new(r.Position.X, head.Y, r.Position.Z)
		local reach = math.clamp((head - center).Magnitude, 4, 9)
		local g = ArtKit.ground(c, r.Position)
		-- tipped up at its far side, so the camera behind and above sees the half-ring open instead of edge-on
		local normal = (UP - fwd * 0.24).Unit
		local r1 = by(tier, range * 0.8, range, range * 1.1, range * 1.25)
		local thick = by(tier, 0.55, 0.75, 1.05, 1.5)
		local life = by(tier, 0.3, 0.38, 0.48, 0.62)
		local turn = math.rad(by(tier, 14, 18, 22, 26)) -- it carries on round to the left, the way the pole went
		local hot = pal.mid:Lerp(WHITE, 0.4)

		-- the reach arc: a bright edge on a body of the blade's light
		arc(c, {
			center = center,
			bulge = fwd,
			normal = normal,
			r0 = reach,
			r1 = r1,
			thick = thick * 0.7,
			color = hot,
			toColor = pal.mid,
			t = 0,
			life = life,
			turn = turn,
		})
		-- white only for a frame or two
		arc(c, {
			center = center,
			bulge = fwd,
			normal = normal,
			r0 = reach,
			r1 = reach * 1.06,
			thick = thick * 0.9,
			color = WHITE,
			t = 0,
			life = 0.06,
			fadeAt = 0.5,
		})
		arc(c, {
			center = center,
			bulge = fwd,
			normal = normal,
			r0 = reach * 0.94,
			r1 = r1 * 0.95,
			thick = thick,
			color = c.look.neon,
			toColor = pal.edge,
			t = 0.25,
			life = life * 0.9,
			turn = turn,
			body = true,
		})
		if tier >= 4 then
			-- white-hot for a frame or two
			arc(c, {
				center = center,
				bulge = fwd,
				normal = normal,
				r0 = reach,
				r1 = reach * 1.15,
				thick = thick * 1.7,
				color = WHITE,
				t = 0,
				life = 0.07,
				body = true,
				fadeAt = 0.6,
			})
		end
		if tier >= 2 then
			-- the air it pushed: a glass crescent a beat behind, bending the world through it
			arc(c, {
				center = center,
				bulge = fwd,
				normal = normal,
				r0 = reach * 0.9,
				r1 = r1 * by(tier, 1, 1.12, 1.2, 1.3),
				thick = thick * 1.5,
				color = pal.mid,
				material = GLASS,
				t = 0.3,
				life = life * 1.25,
				delay = 0.05,
				turn = turn * 1.4,
				body = true,
			})
		end
		if tier >= 4 then
			-- echo arcs: the same sweep twice more, each further out
			for k = 1, 2 do
				arc(c, {
					center = center + UP * 0.5 * k,
					bulge = fwd,
					normal = normal,
					r0 = reach + 1.5 * k,
					r1 = r1 + 2.2 * k,
					thick = thick * 0.5,
					color = hot,
					toColor = pal.edge,
					t = 0.1,
					life = life * 0.8,
					delay = 0.08 * k,
					turn = turn,
				})
			end
			ArtKit.ring(c, {
				at = g.pos + UP * 0.4,
				r0 = 2,
				r1 = range + 5,
				life = 0.55,
				color = pal.mid,
				material = GLASS,
				t0 = 0.3,
				height = 1.3,
			})
		end

		-- what the arc does on its way: dust off the ground under it and the garnish thrown outward, the right end
		-- first (the way the pole came round)
		local pts: { Vector3 } = {}
		local stops = by(tier, 5, 6, 7, 9)
		for i = 1, stops do
			local a = -1 + 2 * (i - 1) / (stops - 1)
			local at = onArc(center, fwd, right, (reach + r1) / 2, a)
			local out = unit(at - center, fwd)
			table.insert(pts, at)
			FX.after(0.012 * i, function()
				dust(c, at, 1, by(tier, 0.8, 1, 1.2, 1.2))
				garnish(
					c,
					at,
					(out + UP * 0.25) * by(tier, 14, 17, 20, 24),
					by(tier, 1, 2, 2, 3),
					tier >= 2
				)
				if tier >= 4 then
					-- the ground reacts along the cut
					local gg = ArtKit.ground(c, at)
					WaterFX.rocks({
						at = gg.pos + UP * 0.3,
						dir = out + UP * 1.6,
						speed = 20,
						count = ArtKit.n(c, 2, at, 1),
						size = 0.6,
						spread = 0.5,
						color = gg.color,
						material = gg.material,
						ignore = c.model,
					})
				end
			end)
		end
		if tier >= 2 then
			-- the ground mark: the arc scored under where it flew (a Legendary's glows and cools)
			arc(c, {
				center = g.pos + UP * 0.12,
				bulge = fwd,
				normal = UP,
				r0 = (reach + r1) / 2,
				r1 = (reach + r1) / 2 + 0.3,
				thick = 0.16,
				color = if tier >= 4 then pal.mid else g.color:Lerp(Color3.new(0, 0, 0), 0.5),
				toColor = if tier >= 4 then pal.edge else nil,
				material = if tier >= 4 then NEON else Enum.Material.SmoothPlastic,
				t = if tier >= 4 then 0.3 else 0.6,
				life = by(tier, 1, 1.1, 2, 2.8),
				delay = 0.06,
				fadeAt = 0.6,
			})
		end
		if tier >= 3 then
			-- the element bursts off the arc where it is strongest and at both ends
			local s = by(tier, 1, 1, 1, 1.5)
			burst(c, head, fwd, s)
			FX.after(0.05, function()
				burst(c, pts[1], unit(pts[1] - center, fwd), s * 0.7)
			end)
			FX.after(0.1, function()
				burst(c, pts[#pts], unit(pts[#pts] - center, fwd), s * 0.7)
			end)
			linger(c, pts, by(tier, 1, 1, 2, 2.8), s)
		else
			FX.mesh("ball", {
				cf = CFrame.new(head),
				size = Vector3.one * 0.6,
				toSize = Vector3.one * by(tier, 2.4, 3.2, 4, 5),
				color = WHITE,
				toColor = pal.mid,
				t = 0,
				toT = 1,
				life = 0.16,
				ease = "expo",
			})
		end
		if tier >= 4 then
			ArtKit.groundWave(c, g, 7, dustOf(g), 0.45, nil, 0.6)
		end
		ArtKit.punch(c, head, by(tier, "light", "skill", "heavy", "heavy"), pal.mid)
		if tier >= 4 then
			FX.after(0.16, function()
				ArtKit.punch(c, head, "skill", pal.mid)
			end)
		end
	end)

	-- the dramatic take holds its low stance: the gleam runs up the pole
	if tier >= 2 then
		gleam(c, p, hitAt + by(tier, 0.12, 0.12, 0.16, 0.16), by(tier, 0.16, 0.16, 0.2, 0.22))
	end
end

-- ------------------------------------------------------------------ X: Vault Strike

-- Cracks that run on ahead of the slam, fanned round `fwd`: dark splits (a Legendary's glow and cool) with rocks
-- popping along them.
local function cracks(
	c: Ctx,
	g: FX.Ground,
	fwd: Vector3,
	count: number,
	len: number,
	life: number,
	glow: boolean
)
	local right = fwd:Cross(UP)
	local dark = g.color:Lerp(Color3.new(0, 0, 0), 0.7)
	for i = 1, count do
		local a = if count > 1 then -1 + 2 * (i - 1) / (count - 1) else 0
		local ang = a * math.rad(52) + (math.random() - 0.5) * 0.2
		local dir = fwd * math.cos(ang) + right * math.sin(ang)
		local l = len * (0.7 + 0.3 * math.random()) * (1 - 0.25 * math.abs(a))
		-- two kinked runs each
		local p0 = g.pos + UP * 0.08
		local side = dir:Cross(UP)
		local p1 = p0 + dir * l * 0.5 + side * (math.random() - 0.5) * 1.6
		local p2 = p0 + dir * l
		for k, run in { { p0, p1 }, { p1, p2 } } do
			local a0, a1 = run[1], run[2]
			local d = a1 - a0
			local w = (if k == 1 then 0.7 else 0.4) * (0.6 + len / 14)
			FX.mesh("block", {
				cf = CFrame.lookAt(a0 + d * 0.05, a1),
				toCF = CFrame.lookAt((a0 + a1) / 2, a1),
				size = Vector3.new(w, 0.14, 0.2),
				toSize = Vector3.new(w, 0.14, d.Magnitude + 0.2),
				color = if glow then WHITE else dark,
				toColor = if glow then c.pal.mid else dark,
				material = if glow then NEON else Enum.Material.SmoothPlastic,
				t = 0,
				toT = 1,
				fadeAt = 0.6,
				life = life,
				delay = 0.05 * (k - 1),
				ease = "expo",
			})
		end
		FX.after(0.06, function()
			WaterFX.rocks({
				at = { p1, p2 },
				dir = UP + dir * 0.4,
				speed = 15,
				count = ArtKit.n(c, 3, p1, 1),
				size = 0.5,
				spread = 0.5,
				color = g.color,
				material = g.material,
				ignore = c.model,
				minor = true,
			})
		end)
	end
end

-- The pole is planted, the fighter leaps (the root really travels spec.dashStuds) and the pole comes down overhead
-- on the clip's Land marker: the impact is drawn where the pole's far end lands, big enough to show past the body.
local function vaultStrike(c: Ctx)
	local tier = c.tier
	local pal = c.pal
	local m = marks(c)
	local hitAt = c.spec.hitAt
	local dash0 = m.DashStart or hitAt
	local dash1 = m.DashEnd or (dash0 + 0.25)
	local land = math.max(m.Land or (dash1 + 0.07), dash0 + 0.1)
	local swing0 = math.min(m.Swing or (land - 0.09), land - 0.04)
	local p = poleOf(c)
	local path: { Vector3 } = {}

	gather(c, p, dash0)

	-- the plant: the pole's low end bites the ground
	ArtKit.cue(c, dash0 * 0.45, function()
		if not p or p.part.Parent == nil then
			return
		end
		local a, b = onPole(p, 0), onPole(p, 1)
		local g = ArtKit.ground(c, if a.Y < b.Y then a else b)
		if not ArtKit.seen(c, g.pos) then
			return
		end
		dust(c, g.pos, 2, by(tier, 0.7, 0.9, 1.1, 1.4))
		ArtKit.ring(c, {
			at = g.pos + UP * 0.2,
			r0 = 0.3,
			r1 = by(tier, 2, 2.6, 3.4, 4.6),
			life = 0.3,
			color = pal.mid,
			height = by(tier, 0.4, 0.4, 0.5, 0.7),
		})
		garnish(c, g.pos + UP * 0.4, UP * 12, by(tier, 2, 3, 4, 5), false)
	end)

	-- the take-off: the ground kicked back
	ArtKit.cue(c, dash0, function()
		local r = ArtKit.root(c)
		if not r then
			return
		end
		local g = ArtKit.ground(c, r.Position)
		local fwd = flat(r.CFrame.LookVector, c.dir)
		ArtKit.ring(c, {
			at = g.pos + UP * 0.25,
			r0 = 1,
			r1 = by(tier, 4, 5, 6.5, 8.5),
			life = 0.32,
			color = pal.mid,
			height = by(tier, 0.3, 0.35, 0.45, 0.6),
			t0 = 0.3,
		})
		for _ = 1, ArtKit.n(c, by(tier, 2, 3, 3, 4), g.pos, 2) do
			dust(c, ArtKit.inDisc(g.pos, 2) - fwd * 1.5, 1, by(tier, 0.8, 0.9, 1, 1.2))
		end
		if tier >= 3 then
			WaterFX.rocks({
				at = g.pos + UP * 0.3,
				dir = UP - fwd * 0.8,
				speed = 18,
				count = ArtKit.n(c, by(tier, 0, 0, 5, 9), g.pos, 2),
				size = 0.5,
				spread = 0.6,
				color = g.color,
				material = g.material,
				ignore = c.model,
			})
			ArtKit.punch(c, g.pos, "light", pal.mid)
		end
	end)

	-- the leap and the fall: the band rides the pole's head the whole way over
	if p then
		band(c, p, {
			from = dash0 + 0.02,
			to = land + 0.02,
			w = by(tier, 0.5, 0.65, 0.85, 1.15),
			life = by(tier, 0.26, 0.34, 0.44, 0.58),
			plate = by(tier, 0, 0.3, 0.4, 0.5),
			shed = by(tier, 1, 1, 2, 2),
			path = path,
		})
	end
	trail(c, p, swing0, land, by(tier, 0.14, 0.16, 0.2, 0.24))
	if tier >= 3 then
		-- the element streams off the head through the air
		ArtKit.cue(c, dash0, function()
			local kind = kindOf(c.look)
			every(c, land - dash0, 0.045, function()
				local head = headOf(c, p)
				if not ArtKit.seen(c, head) then
					return
				end
				if kind == "arc" then
					ArtKit.bolt(c, head, head + VolumeFX.dir(-0.3) * (2 + 2 * math.random()), {
						width = 0.18,
						color = pal.mid,
						life = 0.1,
						jag = 0.2,
						glow = false,
					})
				elseif kind == "light" then
					mote(c, head, VolumeFX.dir(0.2) * 3, 0.4, 0.9 + math.random() * 0.6, 4)
				else
					garnish(c, head, VolumeFX.dir(0) * 8, 1, false)
				end
			end)
		end)
	end

	-- the slam
	ArtKit.cue(c, land, function()
		local r = ArtKit.root(c)
		if not r then
			return
		end
		local head = headOf(c, p)
		local g = ArtKit.ground(c, head + UP * 2)
		local at = g.pos
		local fwd = flat(r.CFrame.LookVector, c.dir)
		local out = flat(at - r.Position, fwd) -- the way the pole lies: the cracks run on along it
		local s = by(tier, 1, 1.3, 1.7, 2.3)
		local dustCol = dustOf(g)

		-- the heart
		if tier >= 3 then
			ArtKit.flare(c, at + UP * 0.8, by(tier, 3, 3, 4.6, 6.6), pal.mid, 0.2)
		else
			FX.mesh("ball", {
				cf = CFrame.new(at + UP * 0.6),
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
		-- the crown: an upright arch bursting up across the view (the camera behind sees it face on, wider than
		-- the body the far end hides behind)
		local crownR = by(tier, 5, 6.5, 8.5, 11)
		local crownT = by(tier, 0.55, 0.75, 1, 1.4)
		local crownLife = by(tier, 0.34, 0.42, 0.52, 0.66)
		arc(c, {
			center = at + UP * 0.2,
			bulge = UP,
			normal = -fwd,
			r0 = 1.2,
			r1 = crownR,
			thick = crownT * 0.7,
			color = pal.mid:Lerp(WHITE, 0.4),
			toColor = pal.mid,
			t = 0,
			life = crownLife,
		})
		arc(c, {
			center = at + UP * 0.2,
			bulge = UP,
			normal = -fwd,
			r0 = 1.1,
			r1 = crownR * 0.93,
			thick = crownT,
			color = c.look.neon,
			toColor = pal.edge,
			t = 0.4,
			life = crownLife * 0.9,
			body = true,
		})
		-- its points: needles of light fanned up and out in the same upright plane
		local across = fwd:Cross(UP)
		local needles = ArtKit.n(c, by(tier, 5, 7, 9, 11), at, 3)
		for i = 1, needles do
			local ang = math.rad(18 + 144 * (i - 0.5) / needles + (math.random() - 0.5) * 8)
			local d = across * math.cos(ang) + UP * math.sin(ang)
			local len = crownR * (0.75 + 0.45 * math.random())
			local w = by(tier, 0.3, 0.36, 0.45, 0.6)
			FX.mesh("cylinder", {
				cf = ArtKit.alongX(at + UP * 0.3 + d * 1.2, d),
				toCF = ArtKit.alongX(at + UP * 0.3 + d * (len * 0.6 + 0.6), d),
				size = Vector3.new(0.6, w, w),
				toSize = Vector3.new(len * 0.8, w * 0.4, w * 0.4),
				color = pal.mid:Lerp(WHITE, 0.5),
				toColor = pal.mid,
				t = 0,
				toT = 1,
				fadeAt = 0.45,
				life = crownLife * (0.7 + 0.3 * math.random()),
				ease = "expo",
			})
		end
		-- the shock along the ground
		ArtKit.ring(c, {
			at = at + UP * 0.3,
			r0 = 0.8,
			r1 = by(tier, 5, 7, 9, 13),
			life = by(tier, 0.36, 0.42, 0.5, 0.6),
			color = pal.mid,
			toColor = pal.edge,
			t0 = 0.15,
			height = by(tier, 0.5, 0.6, 0.8, 1.1),
		})
		-- the launch: a ring that climbs with whoever was under it
		FX.mesh(has("ak_torus", "ring"), {
			cf = CFrame.new(at + UP * 0.6),
			toCF = CFrame.new(at + UP * by(tier, 5, 6, 7.5, 9.5)),
			size = Vector3.new(crownR * 0.9, 0.45 * s, crownR * 0.9),
			toSize = Vector3.new(crownR * 0.35, 0.2, crownR * 0.35),
			color = pal.mid,
			toColor = pal.edge,
			t = 0.15,
			toT = 1,
			fadeAt = 0.5,
			life = 0.42,
			ease = "out",
		})
		-- the ground: dust rolling out, rocks thrown up, the garnish
		ArtKit.groundWave(
			c,
			g,
			by(tier, 4, 5, 6, 7),
			dustCol,
			0.4,
			nil,
			by(tier, 0.6, 0.7, 0.8, 0.8)
		)
		ArtKit.sheet(
			c,
			at + UP,
			T.dustSoft,
			by(tier, 2, 3, 4, 4),
			dustCol,
			by(tier, 1.1, 1.3, 1.5, 1.7)
		)
		WaterFX.rocks({
			at = at + UP * 0.4,
			dir = UP,
			speed = by(tier, 20, 24, 29, 35),
			count = ArtKit.n(c, by(tier, 5, 8, 12, 18), at, 3),
			size = by(tier, 0.5, 0.6, 0.75, 0.95),
			spread = 0.75,
			color = g.color,
			material = g.material,
			ignore = c.model,
		})
		garnish(c, at + UP * 0.8, UP * by(tier, 16, 19, 23, 27), by(tier, 4, 6, 8, 11), true)
		-- the mark it leaves
		if tier >= 3 then
			ArtKit.crater(c, g, by(tier, 0, 0, 3.4, 5), {
				glow = if tier >= 4 then pal.mid else nil,
				rocks = by(tier, 0, 0, 6, 10),
				life = by(tier, 0, 0, 2.4, 3.2),
			})
		elseif tier == 2 then
			FX.mesh("decal", {
				tex = "crack",
				cf = FX.onGround(g, math.random() * 6),
				size = Vector3.new(9, 0.05, 9),
				color = g.color:Lerp(Color3.new(0, 0, 0), 0.7),
				t = 0.1,
				toT = 1,
				fadeAt = 0.6,
				life = 1.2,
			})
		end
		if tier >= 2 then
			cracks(
				c,
				g,
				out,
				by(tier, 0, 2, 3, 5),
				by(tier, 0, 5, 8, 12),
				by(tier, 0, 1, 2, 2.8),
				tier >= 4
			)
		end
		if tier >= 3 then
			local es = by(tier, 1, 1, 1.15, 1.6)
			burst(c, at + UP * 1.2, UP, es)
			local pts: { Vector3 } = {}
			for i = 1, 6 do
				table.insert(pts, ArtKit.inDisc(at, crownR * 0.7) + UP * (0.3 + (i % 3)))
			end
			linger(c, pts, by(tier, 1, 1, 2.2, 3), es)
		end
		ArtKit.punch(c, at, by(tier, "light", "skill", "heavy", "finisher"), pal.mid)

		if tier >= 4 then
			-- echo cuts: the fall drawn twice more beside the first, a beat apart
			local right = fwd:Cross(UP)
			local n = #path
			for k, side in { -1, 1 } do
				local off = right * side * 2.6
				for i = math.max(2, n - 7), n do
					seg(path[i - 1] + off, path[i] + off, 0.45, WHITE, pal.mid, 0.05, 0.3, 0.07 * k)
				end
				FX.after(0.07 * k + 0.02, function()
					local eg = ArtKit.ground(c, at + off)
					ArtKit.ring(c, {
						at = eg.pos + UP * 0.3,
						r0 = 0.5,
						r1 = 5,
						life = 0.35,
						color = pal.mid,
						height = 0.6,
					})
					dust(c, eg.pos, 2, 1.3)
				end)
			end
			-- the delayed burst, after the pole has landed: the ground lets go
			FX.after(0.2, function()
				ArtKit.flare(c, at + UP * 1.5, 4, pal.mid, 0.2)
				arc(c, {
					center = at + UP * 0.2,
					bulge = UP,
					normal = -fwd,
					r0 = crownR * 0.6,
					r1 = crownR * 1.45,
					thick = 0.8,
					color = pal.mid:Lerp(WHITE, 0.4),
					toColor = pal.edge,
					t = 0.15,
					life = 0.5,
				})
				WaterFX.rocks({
					at = at + UP * 0.4,
					dir = UP,
					speed = 30,
					count = ArtKit.n(c, 10, at, 3),
					size = 0.8,
					spread = 0.9,
					color = g.color,
					material = g.material,
					ignore = c.model,
				})
				ArtKit.punch(c, at, "heavy", pal.mid)
			end)
		end
	end)

	if tier >= 2 then
		gleam(c, p, land + 0.1, by(tier, 0.16, 0.16, 0.2, 0.22))
	end
end

-- ------------------------------------------------------------------ the hit on the victim

-- Which of the class's moves a fighter last cast (the victim's screen gets no spec): the hit is drawn as that move's.
local lastCast: { [Model]: { id: string, at: number } } = setmetatable({}, { __mode = "k" }) :: any

local function recentMove(victim: Model, at: Vector3): string
	local best = ""
	local bestD = 60
	local now = FX.now()
	for model, cast in lastCast do
		local r = FX.rootOf(model)
		if model ~= victim and r and now - cast.at < 1.6 then
			local d = (r.Position - at).Magnitude
			if d < bestD then
				best, bestD = cast.id, d
			end
		end
	end
	return best
end

-- A polearm skill lands on `victim`: the sweep goes through them as a flat line of the blade's light; the vault's
-- slam lifts them on a climbing ring. Rare and up: the element catches on the body.
local function hit(
	victim: Model,
	spec: any,
	at: Vector3,
	mine: boolean,
	_tier: string,
	item: string
)
	local look = BladeKit.look(item)
	local tier = BladeKit.tier(item)
	local pal = look.pal
	local me = Players.LocalPlayer
	local attacker = if mine and me then me.Character else nil
	local c: Ctx = {
		model = victim,
		spec = spec,
		dir = Vector3.new(0, 0, -1),
		point = at,
		late = 0,
		mine = mine,
		pal = pal,
		item = item,
		class = "polearm",
		tier = tier,
		look = look,
		blade = nil,
		offBlade = nil,
	}
	if not ArtKit.seen(c, at) then
		return
	end
	local prev = FX.others
	FX.others = not mine and not FX.isMine(victim)
	local id: string = if type(spec) == "table" and type(spec.id) == "string"
		then spec.id
		else recentMove(victim, at)
	local from = FX.rootOf(attacker)
	local cam = workspace.CurrentCamera
	local away = if from
		then flat(at - from.Position, Vector3.new(0, 0, -1))
		elseif cam then flat(at - cam.CFrame.Position, Vector3.new(0, 0, -1))
		else Vector3.new(0, 0, -1)
	local side = away:Cross(UP)
	local w = by(tier, 3, 3.8, 4.8, 6.5)
	if id == "vault_strike" then
		-- lifted: rings climbing the body
		for k = 0, by(tier, 1, 1, 2, 3) do
			FX.mesh(has("ak_torus", "ring"), {
				cf = CFrame.new(at - UP * 2),
				toCF = CFrame.new(at + UP * (3 + k * 1.5)),
				size = Vector3.new(w * 0.9, 0.4, w * 0.9),
				toSize = Vector3.new(w * 0.4, 0.2, w * 0.4),
				color = if k == 0 then WHITE else pal.mid,
				toColor = pal.mid,
				t = 0.05,
				toT = 1,
				fadeAt = 0.5,
				life = 0.36,
				delay = 0.05 * k,
				ease = "out",
			})
		end
		garnish(c, at, UP * 20, by(tier, 3, 4, 6, 8), true)
	else
		-- cut through: a flat line of light across the body, carrying on the way the pole went (to the left)
		seg(at + side * w, at - side * w, by(tier, 0.5, 0.6, 0.8, 1.1), WHITE, pal.mid, 0, 0.26)
		seg(
			at + side * w * 1.2,
			at - side * w * 1.2,
			by(tier, 1.2, 1.5, 2, 2.8),
			look.neon,
			pal.edge,
			0.5,
			0.2
		)
		arc(c, {
			center = at - away * w * 0.5,
			bulge = away,
			normal = UP,
			r0 = w * 0.5,
			r1 = w * 1.1,
			thick = by(tier, 0.4, 0.5, 0.7, 1),
			color = WHITE,
			toColor = pal.mid,
			t = 0.05,
			life = 0.3,
			turn = math.rad(25),
		})
		garnish(c, at, (-side + UP * 0.3) * 20, by(tier, 3, 4, 6, 8), true)
	end
	if tier >= 3 then
		burst(
			c,
			at + UP * 0.5,
			if id == "vault_strike" then UP else -side,
			by(tier, 0.7, 0.7, 0.8, 1.15)
		)
		-- the element stays on the body for a moment
		local root = FX.rootOf(victim)
		if root then
			local kind = kindOf(look)
			every(c, by(tier, 0, 0, 0.6, 1), 0.09, function()
				if root.Parent == nil then
					return
				end
				local q = root.Position + VolumeFX.dir(0.2) * 2.2
				if kind == "arc" then
					ArtKit.bolt(c, q, root.Position + VolumeFX.dir(0) * 2.2, {
						width = 0.15,
						color = pal.mid,
						life = 0.1,
						jag = 0.25,
						glow = false,
					})
				elseif kind == "light" then
					mote(c, q, VolumeFX.dir(0.6) * 2, 0.34, 0.9, 6)
				else
					BladeKit.shed(look, q, VolumeFX.dir(0.4) * 8, 1, false)
				end
			end)
		end
	end
	if tier >= 4 then
		ArtKit.flare(c, at, 4.5, pal.mid, 0.28)
		ArtKit.ring(c, {
			at = at,
			up = away,
			r0 = 1,
			r1 = 7,
			life = 0.4,
			color = pal.mid,
			height = 0.7,
			fat = true,
		})
	end
	FX.others = prev
end

-- ------------------------------------------------------------------ the module

local function cast(c: Ctx)
	lastCast[c.model] = { id = c.spec.id, at = FX.now() - c.late }
	if
		c.spec.id == "vault_strike" or (c.spec.kind == "mobility" and c.spec.id ~= "sweeping_arc")
	then
		vaultStrike(c)
	else
		sweepingArc(c)
	end
end

return { cast = cast, hit = hit }
