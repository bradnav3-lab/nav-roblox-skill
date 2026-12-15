--!strict
-- StraightSword: the straight-sword class's moves (the blades overhaul, 2026-11-10). The brief is
-- docs/BLADES_OVERHAUL.md (section 4: one move, four sizes by rarity); this class's design, timings and sound beats
-- are docs/blades/straight_sword.md. The owner: the swords' moves "need to look way more dramatic depending on the
-- rarity of the sword ... almost as dramatic as the arts in an anime way".
-- The straight sword is the precise one. Its shapes are straight lines and thrusts: a lance (needle-thin light with a
-- thick body round it), rings punched through and left standing across the line, and the class's signature: a single
-- clean line that appears a beat AFTER the blade has passed, hangs, and only then bursts.
--   z  Piercing Thrust  the point gathers light, the lunge drives a lance through a row of rings, and the line of the
--                       whole thrust shows after it lands (Rare: the element bursts along it; Legendary: afterimages,
--                       echo thrusts and a delayed burst)
--   x  Flowing Parry    a stance of still rings round the feet and a gleam running down the lit edge; when it catches
--                       a blow (the server's "counter" effect) the blow glances off as a line and the answering cut
--                       shows as one clean line through the attacker
--   c  Moonrise Draw    the Moonsteel Blade's signature, an iaido draw: the whole 40-stud line is cut at once (gates
--                       of moonlight standing down it, a crescent moon rising over its far end), a held beat in the
--                       dark, then the three hits burst down the line one after another; moonlight is left hanging
-- Every move is drawn for any blade at any tier: colours come from c.look, the element from c.look.garnish (KIND).
-- Everything runs on effect time (ArtKit.cue / tickAs / every, FX.after) and is drawn as the caster's (FX.others).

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
local CombatRules = require(Shared.CombatRules)
local StandIns = require(Shared.StandIns)

type Ctx = BladeKit.Ctx

local WHITE = Color3.new(1, 1, 1)
local UP = Vector3.yAxis
local GLASS = Enum.Material.Glass
local CLASS = "straight_sword"

-- What a blade's element is made of, from its garnish (a blade added later just works: unknown reads as steel).
type Kind = "steel" | "water" | "ice" | "arc" | "light"
local KIND: { [string]: Kind } = {
	glint = "steel",
	rust = "steel",
	leaf = "steel",
	twin = "steel",
	bronze = "steel",
	wind = "steel",
	dust = "steel",
	rings = "steel",
	splinter = "water",
	coral = "water",
	drops = "water",
	spray = "water",
	frost = "ice",
	arcs = "arc",
	lantern = "light",
	moon = "light",
}

-- ------------------------------------------------------------------ small things

local function by<V>(c: Ctx, ...: V): V
	return BladeKit.by(c.tier, ...)
end

local function kindOf(c: Ctx): Kind
	return KIND[c.look.garnish] or "steel"
end

local function has(piece: string, fallback: string): string
	return if ArtKit.has(piece) then piece else fallback
end

local function unit(v: Vector3, default: Vector3): Vector3
	return if v.Magnitude > 1e-3 then v.Unit else default
end

-- The unit vector from `at` to the camera.
local function toCam(at: Vector3, default: Vector3): Vector3
	local cam = workspace.CurrentCamera
	return if cam then unit(cam.CFrame.Position - at, default) else default
end

-- A flat piece (its plane's normal is the piece's +Y) standing with its face along `face` and its -Z (a crescent's
-- bulge) along `bulge`.
local function standing(face: Vector3, bulge: Vector3): CFrame
	local z = -(bulge - face * bulge:Dot(face))
	z = unit(z, unit(face:Cross(Vector3.xAxis), Vector3.zAxis))
	return CFrame.fromMatrix(Vector3.zero, face:Cross(z), face)
end

local function ctxFor(
	model: Model,
	item: string,
	spec: any,
	mine: boolean,
	at: Vector3,
	dir: Vector3
): Ctx
	local look = BladeKit.look(item)
	local main, off = BladeKit.parts(model)
	return {
		model = model,
		spec = spec,
		dir = dir,
		point = at,
		late = 0,
		mine = mine,
		pal = look.pal,
		item = item,
		class = BladeKit.class(item),
		tier = BladeKit.tier(item),
		look = look,
		blade = main,
		offBlade = off,
	}
end

-- Every fighter in the world but `skip` (players' characters and the enemies).
local function fighters(skip: Model?): { Model }
	local list: { Model } = {}
	for _, p in Players:GetPlayers() do
		local ch = p.Character
		if ch and ch ~= skip then
			table.insert(list, ch)
		end
	end
	local enemies = workspace:FindFirstChild("EB_Enemies")
	if enemies then
		for _, m in enemies:GetChildren() do
			if m:IsA("Model") and m ~= skip then
				table.insert(list, m)
			end
		end
	end
	return list
end

-- ------------------------------------------------------------------ the class's pieces

type NeedleOpts = {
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
	ease: FX.Ease?,
}

-- A straight needle of light from a to b (a kit cylinder: it runs along its X).
local function needle(a: Vector3, b: Vector3, o: NeedleOpts)
	local d = b - a
	local len = d.Magnitude
	if len < 0.05 then
		return
	end
	local toW = o.toW or o.w
	FX.mesh("cylinder", {
		cf = ArtKit.alongX((a + b) / 2, d),
		size = Vector3.new(len, o.w, o.w),
		toSize = Vector3.new(len, toW, toW),
		color = o.color,
		toColor = o.toColor,
		material = o.material,
		t = o.t or 0,
		toT = if o.toT == nil then 1 else o.toT,
		fadeAt = o.fadeAt or 0,
		life = o.life,
		delay = o.delay,
		sizeEase = o.ease or "out",
	})
end

type CutOpts = {
	w: number, -- the line's own thickness once it has settled
	life: number,
	delay: number?,
	body: number?, -- the thick body round it, as a multiple of w (default 3.2)
}

-- The class's signature: one clean line that shows whole in a single frame after the blade has passed. White-hot and
-- fat for a frame or two, then the blade's colour thinning to a hair as it hangs, in a half-see-through body.
local function cutLine(c: Ctx, a: Vector3, b: Vector3, o: CutOpts)
	if not (ArtKit.seen(c, a) or ArtKit.seen(c, b)) then
		return
	end
	local delay = o.delay or 0
	needle(a, b, {
		w = o.w * 2,
		toW = o.w * 1.2,
		color = WHITE,
		t = 0,
		toT = 0.15,
		life = 0.075,
		delay = delay,
	})
	needle(a, b, {
		w = o.w * 1.15,
		toW = o.w * 0.3,
		color = c.pal.mid,
		toColor = c.pal.edge,
		t = 0,
		toT = 1,
		fadeAt = 0.5,
		life = o.life,
		delay = delay + 0.06,
		ease = "linear",
	})
	needle(a, b, {
		w = o.w * (o.body or 2.4),
		toW = o.w * 0.9,
		color = c.pal.edge,
		t = 0.45,
		toT = 1,
		fadeAt = 0.15,
		life = o.life * 0.55,
		delay = delay,
	})
end

type HoopOpts = {
	at: Vector3,
	up: Vector3?,
	r0: number,
	r1: number,
	life: number,
	color: Color3,
	toColor: Color3?,
	h: number?, -- the band's thickness along its axis
	t0: number?,
	t1: number?,
	fadeAt: number?,
	material: Enum.Material?,
	fat: boolean?,
	thin: boolean?, -- a flat hairline band (rings lying on the ground, halos)
	solid: boolean?, -- always the torus (a punched ring must read from the side too, where a flat band is edge-on)
	delay: number?,
	ease: FX.Ease?,
}

-- A ring (the kit's torus) with its axis along `up`: punched through by a thrust (axis = the thrust, so it stands
-- across the line and faces the camera behind), lying round the feet (a stance), or racing out over the ground.
local function hoop(c: Ctx, o: HoopOpts)
	if not ArtKit.seen(c, o.at) then
		return
	end
	-- a torus's band grows with its radius (at r 7 it is a 3-stud white tyre that fills the camera behind): big rings
	-- are the kit's flat bands, a hairline or (fat) a wider one, face-on to whatever they stand across
	local big = not o.solid and (o.r1 > 4.2 or o.r0 > 4.2)
	local piece = if o.thin or (big and not o.fat)
		then "ring_thin"
		elseif big then "ring"
		elseif o.fat then has("ak_torus_fat", "ring")
		else has("ak_torus", "ring")
	local h = if o.thin or big then 0.06 else o.h or math.max(0.35, o.r1 * 0.05)
	FX.mesh(piece, {
		cf = ArtKit.along(o.at, o.up or UP),
		size = Vector3.new(o.r0 * 2, h, o.r0 * 2),
		toSize = Vector3.new(o.r1 * 2, h * 0.5, o.r1 * 2),
		-- (white is the flare's, for a frame or two: a ring that starts white stays white for half its life)
		color = if o.color == WHITE then c.pal.mid else o.color,
		toColor = if o.material then o.toColor else c.pal.edge,
		material = o.material,
		t = o.t0 or 0.05,
		toT = if o.t1 == nil then 1 else o.t1,
		fadeAt = o.fadeAt or 0.35,
		life = o.life,
		delay = o.delay,
		ease = o.ease or "expo",
	})
end

-- The flash at the heart of a burst: white for a frame or two, cooling to the blade's edge colour, small enough that
-- it never swallows a fighter (ArtKit.flare's second, wider glow ball read as a white dome over the body).
local function flare(c: Ctx, at: Vector3, size: number, life: number)
	if not ArtKit.seen(c, at) then
		return
	end
	FX.mesh("ball", {
		cf = CFrame.new(at),
		size = Vector3.one * size * 0.3,
		toSize = Vector3.one * size,
		color = WHITE,
		toColor = c.pal.edge,
		t = 0,
		toT = 1,
		fadeAt = 0.2,
		life = life,
		ease = "expo",
	})
	ArtKit.light(at, c.pal.mid, size * 3, 1.8, life * 2) -- (dim: a bright one bleaches the sand)
end

-- Motes of the blade's light that hang where they are left (garnish: they give way when budgets fill).
local function motes(
	c: Ctx,
	at: Vector3,
	n: number,
	spread: number,
	life: number,
	rise: number?,
	size: number?
)
	if not ArtKit.seen(c, at) then
		return
	end
	local look = c.look
	for _ = 1, ArtKit.n(c, n, at, 1) do
		VolumeFX.puff({
			at = at + VolumeFX.dir(0.2) * spread * math.random(),
			vel = VolumeFX.dir(0.5) * 0.7,
			size = (size or 0.42) * (0.7 + 0.6 * math.random()),
			toSize = 0.12,
			life = life * (0.7 + 0.6 * math.random()),
			colors = { WHITE, look.pal.mid, look.neon },
			alpha = { 0, 0.1, 0.35, 1 },
			rise = rise or 0.5,
			drag = 2,
			minor = true,
		})
	end
end

-- Light drawn in to `to` from all round it (the gather before a release).
local function gather(c: Ctx, to: Vector3, n: number, r: number, color: Color3)
	if not ArtKit.seen(c, to) then
		return
	end
	for _ = 1, n do
		local d = VolumeFX.dir(0.15)
		local life = 0.14 + math.random() * 0.08
		VolumeFX.puff({
			at = to + d * r,
			vel = -d * (r / life),
			size = 0.34,
			toSize = 0.12,
			life = life,
			colors = { color, WHITE },
			alpha = { 0.5, 0.05 },
			minor = true,
		})
	end
end

-- A spear of clear ice that grows out of `base` along `lean`, stands for `hold` seconds, then shatters.
local function crystal(c: Ctx, base: Vector3, lean: Vector3, h: number, w: number, hold: number)
	if not ArtKit.seen(c, base) then
		return
	end
	local d = unit(lean, UP)
	local color = c.pal.mid:Lerp(c.pal.edge, 0.35)
	FX.mesh(has("ak_spike", "shard"), {
		cf = ArtKit.along(base, d),
		toCF = ArtKit.along(base + d * h * 0.5, d),
		size = Vector3.new(w, 0.2, w),
		toSize = Vector3.new(w, h, w),
		color = color,
		material = GLASS,
		reflectance = 0.15,
		t = 0.1,
		toT = 0.3,
		life = hold,
		ease = "expo",
	})
	FX.after(hold, function()
		WaterFX.chunks({
			at = base + d * h * 0.55,
			dir = d + UP * 0.6,
			speed = 11,
			count = 3,
			size = math.max(0.3, w * 0.55),
			spread = 0.9,
			color = color,
			material = GLASS,
			rest = 0.7,
		})
	end)
end

-- A line scored into the ground under a cut (a dark score; glowing for a Legendary).
local function score(c: Ctx, a: Vector3, b: Vector3, life: number, glow: boolean)
	local ga, gb = ArtKit.ground(c, a), ArtKit.ground(c, b)
	if not (ga.hit and gb.hit) or not ArtKit.seen(c, ga.pos) then
		return
	end
	local pa, pb = ga.pos + ga.normal * 0.07, gb.pos + gb.normal * 0.07
	if glow then
		needle(pa, pb, {
			w = 0.45,
			toW = 0.14,
			color = c.pal.mid,
			toColor = c.look.neon,
			t = 0.05,
			toT = 1,
			fadeAt = 0.4,
			life = life,
			ease = "linear",
		})
	else
		needle(pa, pb, {
			w = 0.3,
			toW = 0.18,
			color = c.pal.edge:Lerp(Color3.new(0, 0, 0), 0.6),
			material = Enum.Material.SmoothPlastic,
			t = 0.25,
			toT = 1,
			fadeAt = 0.5,
			life = life,
			ease = "linear",
		})
	end
end

-- The blade's element bursting off one point (a body, the end of a thrust), thrown along `dir`. s = its scale.
local function elementBurst(c: Ctx, at: Vector3, dir: Vector3, s: number, ignore: Instance?)
	if not ArtKit.seen(c, at) then
		return
	end
	local kind = kindOf(c)
	local look, pal = c.look, c.pal
	if kind == "ice" then
		local color = pal.mid:Lerp(pal.edge, 0.35)
		for _ = 1, ArtKit.n(c, 4, at, 2) do
			crystal(
				c,
				at,
				dir * 0.4 + VolumeFX.dir(0.35),
				(1.6 + math.random() * 1.2) * s,
				0.6 * s,
				0.42
			)
		end
		WaterFX.chunks({
			at = at,
			dir = dir + UP * 0.6,
			speed = 16,
			count = ArtKit.n(c, math.floor(6 * s), at, 2),
			size = 0.45 * s,
			spread = 0.8,
			color = color,
			material = GLASS,
			rest = 0.8,
			ignore = ignore,
		})
		motes(c, at, 5, 1.4 * s, 1.1, 1.5, 0.36)
	elseif kind == "water" then
		local color = pal.mid:Lerp(pal.edge, 0.25)
		WaterFX.crown(at, -dir, 2.3 * s, color, nil, 9)
		WaterFX.drops({
			at = at,
			dir = dir + UP * 0.7,
			speed = 15,
			count = ArtKit.n(c, math.floor(8 * s), at, 3),
			size = 0.42 * s,
			spread = 0.7,
			color = color,
			ignore = ignore,
		})
	elseif kind == "arc" then
		for _ = 1, ArtKit.n(c, 3, at, 1) do
			local to = at + (dir * 0.5 + VolumeFX.dir(0.1)).Unit * (3 + math.random() * 2) * s
			ArtKit.bolt(c, at, to, { width = 0.3 * s, color = look.neon, life = 0.2, flicker = 2 })
		end
	elseif kind == "light" then
		flare(c, at, 2.2 * s, 0.26)
		motes(c, at, math.floor(7 * s), 1.6 * s, 1.9, if look.garnish == "lantern" then 3 else 0.3)
	else
		BladeKit.shed(look, at, (dir + UP * 0.5) * 16, ArtKit.n(c, math.floor(5 * s), at, 2), true)
		VolumeFX.puff({
			at = at,
			vel = dir * 5,
			size = 0.8 * s,
			toSize = 2.4 * s,
			life = 0.28,
			colors = { pal.core, pal.mid },
			alpha = { 0.5, 1 },
			material = GLASS,
			drag = 4,
			minor = true,
		})
	end
end

-- The blade's element bursting along a cut from a to b a beat after it (the delayed burst): frost grows out of the
-- ground and shatters, water is thrown up and lands, arcs jump to the ground, light is left hanging.
local function elementLine(c: Ctx, a: Vector3, b: Vector3, n: number, s: number)
	local kind = kindOf(c)
	local look, pal = c.look, c.pal
	local d = b - a
	local fwd = unit(d, c.dir)
	local right = unit(fwd:Cross(UP), Vector3.xAxis)
	local count = ArtKit.n(c, n, (a + b) / 2, 2)
	for i = 1, count do
		local u = (i - 0.5) / count
		local p = a + d * u
		local side = if i % 2 == 0 then 1 else -1
		FX.after(0.028 * i, function()
			if not ArtKit.seen(c, p) then
				return
			end
			local g = ArtKit.ground(c, p)
			local near = g.hit and (g.pos - p).Magnitude < 9
			if kind == "ice" then
				if near then
					local foot = g.pos + right * side * (1.2 + math.random() * 1.2)
					crystal(
						c,
						foot,
						UP + right * side * 0.55 + fwd * 0.35,
						(3 + math.random() * 1.8) * s,
						1.1 * s,
						0.85 + math.random() * 0.5
					)
					FX.mesh("decal", {
						tex = "frost",
						cf = FX.onGround(g, math.random() * 6.28),
						size = Vector3.new(2, 0.05, 2),
						toSize = Vector3.new(5.5 * s, 0.05, 5.5 * s),
						color = pal.mid,
						t = 0.1,
						toT = 1,
						fadeAt = 0.65,
						life = 2.4,
						ease = "expo",
					})
				end
				motes(c, p, 2, 1.2 * s, 1.2, 1.2, 0.34)
			elseif kind == "water" then
				local color = pal.mid:Lerp(pal.edge, 0.25)
				WaterFX.drops({
					at = p,
					dir = UP + right * side * 0.7,
					speed = 13,
					count = ArtKit.n(c, 4, p, 2),
					size = 0.4 * s,
					spread = 0.5,
					color = color,
					ignore = c.model,
				})
				if near then
					WaterFX.wet(g.pos, g.normal, 1.8 * s, 2.6)
					if i % 2 == 1 then
						WaterFX.crown(g.pos, g.normal, 2.1 * s, color)
					end
				end
			elseif kind == "arc" then
				if near then
					ArtKit.bolt(c, p, g.pos + right * side * 2, {
						width = 0.3 * s,
						color = look.neon,
						life = 0.22,
						branches = 1,
						flicker = 2,
					})
				end
			elseif kind == "light" then
				FX.mesh("ball", {
					cf = CFrame.new(p),
					size = Vector3.one * 0.5,
					toSize = Vector3.one * 1.9 * s,
					color = WHITE,
					toColor = look.neon,
					t = 0,
					toT = 1,
					fadeAt = 0.3,
					life = 0.3,
					ease = "expo",
				})
				motes(c, p, 3, 1.3 * s, 2.1 * s, if look.garnish == "lantern" then 3 else 0.3)
			else
				BladeKit.shed(look, p, (UP + right * side) * 10, 2, true)
			end
		end)
	end
end

-- An afterimage: the fighter's body left standing where it was, in the blade's light, fading.
local function ghost(c: Ctx, life: number)
	local r = ArtKit.root(c)
	if not r or FX.detail(r.Position, c.mine) < 1 then
		return
	end
	for _, ch in c.model:GetChildren() do
		if ch:IsA("BasePart") and ch ~= r and ch.Transparency < 0.9 then
			FX.mesh("block", {
				cf = ch.CFrame,
				size = ch.Size,
				color = c.look.neon,
				t = 0.3,
				toT = 1,
				fadeAt = 0.15,
				life = life,
			})
		end
	end
	local blade = c.blade
	if blade and blade.Parent then
		needle(
			blade.CFrame:PointToWorldSpace(BladeKit.GUARD),
			blade.CFrame:PointToWorldSpace(BladeKit.TIP),
			{ w = 0.3, color = c.pal.mid, t = 0.1, toT = 1, life = life }
		)
	end
end

-- The blade's own trail through the cut (the regular hit's gleam and garnish), over the clip's Swing window.
local function trail(c: Ctx, from: number, to: number, finisher: boolean)
	local blade = c.blade
	if not blade then
		return
	end
	local spec = c.spec
	local name = StandIns.clip(spec.slot, spec.item, spec.move, spec.index)
	local clip: any = if name then (AnimIds.clips :: any)[name] else nil
	local a = if clip then clip.markers.Swing else nil
	local b = if clip then clip.markers.SwingEnd else nil
	if type(a) == "number" and type(b) == "number" and b > a then
		from, to = a, b
	end
	local start = math.max(from, c.late)
	local seconds = to - start
	if seconds < 0.03 then
		return
	end
	ArtKit.cue(c, start, function()
		if blade.Parent then
			BladeKit.swing(
				blade,
				c.item,
				seconds,
				by(c, 0.12, 0.14, 0.17, 0.2),
				finisher,
				FX.detail(blade.Position, c.mine)
			)
		end
	end)
end

-- The edge lit along the whole blade for `life` seconds (a Neon line on the blade part).
local function litEdge(c: Ctx, w0: number, w1: number, life: number, t0: number)
	local blade = c.blade
	if not blade or not blade.Parent then
		return
	end
	FX.mesh("cylinder", {
		cf = CFrame.new(0, 0, -0.05) * CFrame.Angles(0, math.pi / 2, 0),
		follow = blade,
		size = Vector3.new(3.5, w0, w0),
		toSize = Vector3.new(3.5, w1, w1),
		color = c.pal.mid,
		toColor = c.look.neon,
		t = t0,
		toT = 0.1,
		life = life,
	})
end

-- ------------------------------------------------------------------ Z: Piercing Thrust

local function thrust(c: Ctx)
	local spec = c.spec
	local hitAt = spec.hitAt
	local dashT = math.max(spec.activeFor, 0.12)
	local studs = math.max(spec.dashStuds, 6)
	local reach = math.max(spec.range, 4)
	local tier = c.tier
	local look, pal = c.look, c.pal
	-- the lance ahead of the hand (never past the move's reach), its width, the rings it punches and their size
	local len = math.min(by(c, 6.5, 7.5, 8.5, 10), reach + 2)
	local w = by(c, 1.4, 1.9, 2.6, 3.6)
	local nRings = by(c, 2, 3, 4, 5)
	local ringR = by(c, 3, 4, 5.5, 6.5)
	trail(c, hitAt - 0.1, hitAt + dashT, tier >= 4)

	-- anticipation: the point gathers light (and from Rare the edge lights and the element is drawn in)
	if tier >= 4 then
		ArtKit.charge(c, { color = pal.mid, seconds = hitAt, strength = 0.7 })
	end
	ArtKit.cue(c, 0, function()
		local blade = c.blade
		local wind = math.max(0.08, hitAt - c.late)
		if not blade or not ArtKit.seen(c, blade.Position) then
			return
		end
		FX.mesh("ball", {
			cf = CFrame.new(BladeKit.TIP),
			follow = blade,
			size = Vector3.one * 0.3,
			toSize = Vector3.one * by(c, 0.9, 1.1, 1.5, 2),
			color = WHITE,
			toColor = pal.mid,
			t = 0.15,
			toT = 0,
			life = wind,
			ease = "in",
		})
		if tier >= 3 then
			litEdge(c, 0.12, by(c, 0.3, 0.3, 0.5, 0.7), wind, 0.6)
		end
		if tier >= 2 then
			ArtKit.every(c, wind - 0.03, 0.045, function()
				local tip = BladeKit.tip(blade)
				if tip then
					gather(c, tip, if tier >= 3 then 2 else 1, by(c, 2, 2.4, 3, 4), pal.mid)
				end
			end)
		end
		if tier >= 4 then
			-- the ground answers: a ring draws in under the feet, lines of light fall into the point
			local r = ArtKit.root(c)
			if r then
				local g = ArtKit.ground(c, r.Position)
				hoop(c, {
					at = g.pos + g.normal * 0.2,
					up = g.normal,
					thin = true,
					r0 = 8,
					r1 = 1.6,
					life = wind,
					color = look.neon,
					toColor = pal.mid,
					h = 0.4,
					t0 = 0.6,
					t1 = 0.05,
					fadeAt = 0,
					ease = "in",
				})
			end
			for i = 1, ArtKit.n(c, 7, blade.Position, 3) do
				local d = VolumeFX.dir(0.3)
				local tip = BladeKit.tip(blade) or blade.Position
				FX.mesh("streak", {
					cf = ArtKit.along(tip + d * 7, -d),
					toCF = ArtKit.along(tip + d * 1.2, -d),
					size = Vector3.new(0.3, 3.5, 0.3),
					toSize = Vector3.new(0.12, 1.2, 0.12),
					color = pal.mid,
					t = 0.2,
					toT = 0.6,
					life = wind * 0.7,
					delay = wind * 0.3 * (i / 7),
					ease = "in",
				})
			end
		end
	end)

	-- release: the lunge. The lance rides the root as it really travels and punches a ring every few studs.
	local origin: Vector3? = nil
	local lift = 0.6
	ArtKit.cue(c, hitAt, function()
		local r = ArtKit.root(c)
		if not r or not ArtKit.seen(c, r.Position) then
			return
		end
		local fwd, right = ArtKit.basis(c)
		local p0 = r.Position
		origin = p0
		local tip = BladeKit.tip(c.blade)
		lift = if tip then math.clamp(tip.Y - p0.Y, -0.2, 1.8) else 0.6
		local base = p0 + fwd * 1.6 + UP * lift
		local hold = dashT + 0.24
		local function rel(center: Vector3): CFrame
			return r.CFrame:ToObjectSpace(ArtKit.along(center, fwd))
		end
		-- the thick body: a spear of the blade's light, in a glass sheath that bends the world round it
		local spike = has("ak_spike", "streak")
		FX.mesh(spike, {
			follow = r,
			cf = rel(base + fwd * len * 0.2),
			toCF = rel(base + fwd * len * 0.5),
			size = Vector3.new(w * 0.6, len * 0.4, w * 0.6),
			toSize = Vector3.new(w, len, w),
			color = pal.edge,
			t = 0.35,
			toT = 1,
			fadeAt = 0.55,
			life = hold,
			ease = "expo",
		})
		FX.mesh(spike, {
			follow = r,
			cf = rel(base + fwd * len * 0.2),
			toCF = rel(base + fwd * len * 0.55),
			size = Vector3.new(w * 0.9, len * 0.4, w * 0.9),
			toSize = Vector3.new(w * 1.55, len * 1.1, w * 1.55),
			color = pal.edge,
			material = GLASS,
			t = 0.55,
			toT = 1,
			fadeAt = 0.5,
			life = hold,
			ease = "expo",
		})
		-- the needle at its heart: white-hot for a frame or two, then the blade's colour
		local cw = math.max(0.28, w * 0.15)
		local core = r.CFrame:ToObjectSpace(ArtKit.alongX(base + fwd * len * 0.55, fwd))
		FX.mesh("cylinder", {
			follow = r,
			cf = core,
			size = Vector3.new(len * 1.1, cw * 2.4, cw * 2.4),
			toSize = Vector3.new(len * 1.1, cw, cw),
			color = WHITE,
			t = 0,
			toT = 0.1,
			life = 0.08,
		})
		FX.mesh("cylinder", {
			follow = r,
			cf = core,
			size = Vector3.new(len * 1.1, cw, cw),
			toSize = Vector3.new(len * 1.1, cw * 0.5, cw * 0.5),
			color = pal.mid,
			toColor = look.neon,
			t = 0,
			toT = 1,
			fadeAt = 0.6,
			life = hold,
			delay = 0.07,
		})
		-- the launch: a ring where it left, dust kicked back off the ground
		hoop(c, {
			at = base,
			up = fwd,
			r0 = 0.6,
			r1 = ringR * 0.45,
			life = 0.3,
			color = pal.mid,
			toColor = look.neon,
		})
		local g0 = ArtKit.ground(c, p0)
		if g0.hit then
			FX.emit(CFrame.new(g0.pos + UP * 0.5), T.dustSoft, {
				count = ArtKit.n(c, by(c, 1, 2, 2, 3), p0, 1),
				color = g0.color:Lerp(WHITE, 0.35),
				scale = by(c, 0.7, 0.8, 0.9, 1.1),
			})
		end
		ArtKit.punch(c, base, by(c, "light", "skill", "heavy", "heavy"), pal.mid)

		-- the rings it punches through as it goes, each bigger than the last (they nest from the camera behind)
		local dropped = 0
		local spacing = studs / nRings
		ArtKit.tickAs(c, dashT + 0.05, function()
			if r.Parent == nil then
				return
			end
			local travelled = (r.Position - p0):Dot(fwd)
			while dropped < nRings - 1 and travelled >= spacing * (dropped + 0.6) do
				dropped += 1
				-- (where the point is now: ahead of the fighter, so the row ends up in front of the camera behind)
				local at = p0 + fwd * (spacing * (dropped + 0.6) + 1.6 + len * 0.8) + UP * lift
				local k = dropped / nRings
				hoop(c, {
					at = at,
					up = fwd,
					r0 = 0.5,
					r1 = ringR * (0.5 + 0.4 * k),
					life = 0.4 + 0.08 * tier,
					color = pal.mid,
					toColor = look.neon,
					fat = tier == 3,
					solid = tier < 4, -- (a Legendary's are too big for the torus: hairline bands, in pairs)
				})
				if tier >= 4 then
					hoop(c, {
						at = at - fwd * 0.5,
						up = fwd,
						r0 = 0.4,
						r1 = ringR * (0.5 + 0.4 * k) * 0.72,
						life = 0.6,
						color = pal.edge,
						delay = 0.04,
					})
				end
				if tier >= 3 then
					hoop(c, {
						at = at,
						up = fwd,
						r0 = 0.6,
						r1 = ringR * (0.7 + 0.5 * k),
						life = 0.34,
						color = pal.mid,
						material = GLASS,
						t0 = 0.5,
					})
				end
			end
		end)
		-- speed lines round the body, and the garnish wound round the lance as a second body (Uncommon and up)
		local angle = math.random() * 6.28
		ArtKit.every(c, dashT, 0.022, function()
			if r.Parent == nil then
				return
			end
			local at = r.Position + UP * lift
			for _ = 1, by(c, 1, 1, 2, 2) do
				local a = math.random() * math.pi * 2
				local rad = 1.5 + math.random() * by(c, 1.2, 1.6, 2.2, 3)
				local p = at
					+ right * math.cos(a) * rad
					+ UP * math.sin(a) * rad * 0.8
					+ fwd * (math.random() * 4 - 1)
				FX.mesh("streak", {
					cf = ArtKit.along(p, -fwd),
					toCF = ArtKit.along(p - fwd * 3, -fwd),
					size = Vector3.new(0.24, 3, 0.24),
					toSize = Vector3.new(0.1, 6.5, 0.1),
					color = pal.core,
					t = 0.25,
					toT = 1,
					life = 0.16,
				})
			end
			if tier >= 2 then
				for _ = 1, 2 do
					angle += 1.15
					local out = right * math.cos(angle) + UP * math.sin(angle)
					BladeKit.shed(
						look,
						at + fwd * (2 + math.random() * len * 0.6) + out * w * 0.55,
						out * 5 - fwd * 4,
						1,
						false
					)
				end
			end
		end)
		if tier >= 4 then
			-- afterimages left standing down the lunge
			for k = 0, 2 do
				FX.after(dashT * k / 3, function()
					ghost(c, 0.42)
				end)
			end
		end
	end)

	-- impact: the point arrives. A flare and the biggest ring at the far end, the blast fanning past the point.
	local arrive = hitAt + dashT
	local fromA: Vector3? = nil
	local toB: Vector3? = nil
	ArtKit.cue(c, arrive, function()
		local r = ArtKit.root(c)
		local p0 = origin
		if not r or not p0 or not ArtKit.seen(c, r.Position) then
			return
		end
		local fwd, right = ArtKit.basis(c)
		local P = r.Position + fwd * (1.6 + len) + UP * lift
		-- (from where the lunge began, but never from behind the follow camera: it starts just behind the fighter)
		local back = math.min((r.Position - p0):Dot(fwd), 2.5)
		fromA = r.Position - fwd * math.max(back, 0) + UP * lift
		toB = P + fwd * by(c, 0.5, 1, 1.5, 2)
		flare(c, P, by(c, 2.4, 3, 3.6, 4.4), 0.3)
		hoop(c, {
			at = P,
			up = fwd,
			r0 = 0.8,
			r1 = ringR,
			life = by(c, 0.36, 0.42, 0.5, 0.6),
			color = WHITE,
			toColor = look.neon,
			t0 = 0,
			fat = true,
		})
		if tier >= 2 then
			hoop(c, {
				at = P - fwd * 0.6,
				up = fwd,
				r0 = 0.5,
				r1 = ringR * 0.62,
				life = 0.36,
				color = pal.mid,
				toColor = look.neon,
				delay = 0.06,
			})
		end
		if tier >= 3 then
			hoop(c, {
				at = P,
				up = fwd,
				r0 = 1,
				r1 = ringR * 1.35,
				life = 0.4,
				color = pal.mid,
				material = GLASS,
				t0 = 0.5,
			})
		end
		local fan = ArtKit.n(c, by(c, 3, 5, 6, 8), P, 2)
		for i = 1, fan do
			local a = (i / fan) * math.pi * 2 + math.random() * 0.5
			local d = (fwd + (right * math.cos(a) + UP * math.sin(a)) * 0.6).Unit
			local L = by(c, 3, 4, 5, 7) * (0.7 + 0.6 * math.random())
			FX.mesh("streak", {
				cf = ArtKit.along(P + d * L * 0.3, d),
				toCF = ArtKit.along(P + d * L * 1.2, d),
				size = Vector3.new(0.4, L * 0.6, 0.4),
				toSize = Vector3.new(0.16, L, 0.16),
				color = WHITE,
				toColor = pal.mid,
				t = 0,
				toT = 1,
				fadeAt = 0.3,
				life = 0.24,
				ease = "out",
			})
		end
		BladeKit.shed(look, P, fwd * 14, ArtKit.n(c, by(c, 3, 4, 5, 6), P, 2), true)
		local g = ArtKit.ground(c, r.Position)
		if g.hit then
			FX.emit(CFrame.new(g.pos + UP * 0.4), T.dustSoft, {
				count = ArtKit.n(c, by(c, 1, 1, 2, 3), g.pos, 1),
				color = g.color:Lerp(WHITE, 0.35),
				scale = by(c, 0.6, 0.7, 0.8, 1),
			})
		end
		ArtKit.punch(c, P, by(c, "light", "skill", "skill", "heavy"), pal.mid)
	end)

	-- the line: a beat after it lands, the whole thrust shows as one clean line from where it began to past the point
	local lineAt = arrive + 0.07
	ArtKit.cue(c, lineAt, function()
		local a, b = fromA, toB
		if not a or not b then
			return
		end
		local fwd, right = ArtKit.basis(c)
		cutLine(c, a, b, {
			w = by(c, 0.28, 0.34, 0.42, 0.46),
			life = by(c, 0.4, 0.55, 0.8, 1.1),
		})
		if tier >= 2 then
			score(c, a, b, by(c, 0, 1, 2, 2.8), tier >= 4)
			local n = ArtKit.n(c, by(c, 0, 5, 6, 8), (a + b) / 2, 2)
			for i = 1, n do
				local p = a:Lerp(b, (i - 0.5) / n)
				BladeKit.shed(look, p, UP * 4 + right * (if i % 2 == 0 then 4 else -4), 1, false)
			end
		end
		if tier >= 4 then
			-- echo thrusts: two more needles drive in beside the first, a beat apart
			for k, side in { 1, -1 } do
				local off = right * side * 1.1 + UP * (0.5 * side)
				cutLine(c, a:Lerp(b, 0.45) + off, b + off + fwd * 1.5, {
					w = 0.36,
					life = 0.7,
					delay = 0.07 * k,
				})
				hoop(c, {
					at = b + off + fwd * 1.5,
					up = fwd,
					r0 = 0.3,
					r1 = 2.6,
					life = 0.3,
					color = pal.mid,
					toColor = look.neon,
					delay = 0.07 * k,
				})
			end
		end
	end)

	-- the delayed burst (Rare and up): the element goes off along the line after it has hung there
	if tier >= 3 then
		local burstAt = lineAt + by(c, 0, 0, 0.2, 0.36)
		ArtKit.cue(c, burstAt, function()
			local a, b = fromA, toB
			if not a or not b then
				return
			end
			local fwd = ArtKit.basis(c)
			elementLine(c, a:Lerp(b, 0.3), b, by(c, 0, 0, 5, 7), by(c, 1, 1, 1, 1.25))
			elementBurst(c, b, fwd, by(c, 1, 1, 1, 1.3), c.model)
			if tier >= 4 then
				flare(c, b, 5, 0.34)
				hoop(c, {
					at = b,
					up = fwd,
					r0 = 1,
					r1 = ringR * 1.2,
					life = 0.55,
					color = WHITE,
					toColor = look.neon,
					t0 = 0,
					fat = true,
				})
				local g = ArtKit.ground(c, b)
				if g.hit and ArtKit.has("ak_crack") then
					FX.mesh("ak_crack", {
						cf = FX.onGround(g, math.random() * 6.28) + g.normal * 0.06,
						size = Vector3.new(3, 0.12, 3),
						toSize = Vector3.new(9, 0.12, 9),
						color = pal.mid,
						toColor = pal.edge,
						t = 0,
						toT = 1,
						fadeAt = 0.5,
						life = 2.6,
						sizeEase = "expo",
					})
				end
				local n = ArtKit.n(c, 8, b, 3)
				for i = 1, n do
					motes(c, a:Lerp(b, i / n), 2, 1.4, 2.6)
				end
				ArtKit.punch(c, b, "heavy", pal.mid)
			else
				ArtKit.punch(c, b, "skill", pal.mid)
			end
		end)
	end
end

-- ------------------------------------------------------------------ X: Flowing Parry (the stance)

type Stance = { c: Ctx, untilT: number, caught: boolean }
local stances: { [Model]: Stance } = {}

local function parry(c: Ctx)
	local spec = c.spec
	local hitAt = spec.hitAt
	local window = math.max(spec.activeFor, spec.counterWindow, 0.2)
	local tier = c.tier
	local look, pal = c.look, c.pal
	local stance: Stance =
		{ c = c, untilT = FX.now() + hitAt + window + 0.3 - c.late, caught = false }
	stances[c.model] = stance
	trail(c, 0.02, hitAt, false)
	if tier >= 4 then
		ArtKit.charge(c, {
			color = pal.mid,
			seconds = hitAt + window,
			strength = 0.45,
			bloom = false,
		})
	end

	-- anticipation: a ring draws in round the feet as the blade comes to guard
	ArtKit.cue(c, 0, function()
		local r = ArtKit.root(c)
		if not r or not ArtKit.seen(c, r.Position) then
			return
		end
		local g = ArtKit.ground(c, r.Position)
		hoop(c, {
			at = g.pos + g.normal * 0.2,
			up = g.normal,
			thin = true,
			r0 = by(c, 5, 6, 7.5, 9),
			r1 = 2,
			life = math.max(0.1, hitAt - c.late),
			color = look.neon,
			toColor = pal.mid,
			h = 0.3,
			t0 = 0.65,
			t1 = 0.05,
			fadeAt = 0,
			ease = "in",
		})
		if tier >= 3 then
			litEdge(c, 0.1, 0.3, math.max(0.1, hitAt - c.late), 0.7)
		end
	end)

	-- the window opens: a ring snaps shut on the blade (the ting), the edge lights, still rings lie round the feet
	ArtKit.cue(c, hitAt, function()
		local r = ArtKit.root(c)
		if not r or not ArtKit.seen(c, r.Position) then
			return
		end
		local fwd, right = ArtKit.basis(c)
		local blade = c.blade
		local chest = ArtKit.chest(c)
		local mid = if blade and blade.Parent then blade.Position else chest + fwd * 1.4
		hoop(c, {
			at = mid,
			up = fwd,
			r0 = by(c, 2.6, 3.1, 3.7, 4.6),
			r1 = 0.35,
			life = 0.14,
			color = pal.mid,
			toColor = WHITE,
			h = 0.3,
			t0 = 0.5,
			t1 = 0,
			fadeAt = 0,
			ease = "in",
		})
		FX.mesh("ball", {
			cf = CFrame.new(mid),
			size = Vector3.one * 0.4,
			toSize = Vector3.one * by(c, 1.2, 1.5, 1.9, 2.4),
			color = WHITE,
			toColor = pal.mid,
			t = 0,
			toT = 1,
			life = 0.2,
			delay = 0.12,
			ease = "expo",
		})
		litEdge(c, 0.26, 0.2, window, 0.1)
		if blade and blade.Parent then
			-- the gleam running down the edge, twice through the window
			for k = 0, 1 do
				FX.mesh("ball", {
					cf = CFrame.new(BladeKit.GUARD),
					toCF = CFrame.new(BladeKit.TIP),
					follow = blade,
					size = Vector3.one * by(c, 0.5, 0.55, 0.65, 0.8),
					toSize = Vector3.one * 0.3,
					color = WHITE,
					t = 0,
					toT = 0.3,
					life = window * 0.45,
					delay = k * window * 0.5,
					ease = "inout",
				})
			end
		end
		local g = ArtKit.ground(c, r.Position)
		local at = g.pos + g.normal * 0.15
		local gap = by(c, 1.3, 1.45, 1.7, 2)
		for i = 1, by(c, 2, 2, 3, 3) do
			local rr = 1.4 + i * gap
			hoop(c, {
				at = at,
				up = g.normal,
				thin = true,
				r0 = rr,
				r1 = rr * 1.1,
				life = window + 0.28,
				color = if i % 2 == 1 then pal.mid else look.neon,
				h = 0.24,
				t0 = 0.2,
				fadeAt = 0.72,
				delay = 0.03 * i,
				ease = "out",
			})
		end
		local ringR = 1.4 + gap * 2
		if tier >= 2 then
			-- the garnish circling the stance
			local a0 = math.random() * 6.28
			ArtKit.every(c, window, 0.045, function(e)
				if r.Parent == nil then
					return
				end
				local a = a0 + e * 10
				local out = right * math.cos(a) + fwd * math.sin(a)
				local tan = fwd * math.cos(a) - right * math.sin(a)
				BladeKit.shed(
					look,
					r.Position + out * 2.6 + UP * (-0.8 + 1.6 * e / window),
					tan * 6,
					1,
					false
				)
			end)
		end
		if tier >= 3 then
			-- the element holds the ring: frost stands up round it, water or light rises off it
			local kind = kindOf(c)
			local n = ArtKit.n(c, 8, at, 4)
			for i = 1, n do
				local a = (i / n) * math.pi * 2
				local out = Vector3.new(math.cos(a), 0, math.sin(a))
				local p = at + out * ringR
				if kind == "ice" then
					crystal(
						c,
						p,
						UP + out * 0.6,
						1.3 + math.random() * 0.8,
						0.5,
						window + 0.1 + math.random() * 0.12
					)
				elseif kind == "water" then
					WaterFX.drops({
						at = p,
						dir = UP,
						speed = 9,
						count = 1,
						size = 0.4,
						spread = 0.15,
						color = pal.mid:Lerp(pal.edge, 0.25),
						ignore = c.model,
					})
				elseif kind == "arc" then
					local q = at + Vector3.new(math.cos(a + 0.8), 0, math.sin(a + 0.8)) * ringR
					ArtKit.bolt(c, p + UP * 0.3, q + UP * 0.3, {
						width = 0.22,
						color = look.neon,
						life = window,
						flicker = 3,
						glow = false,
					})
				else
					motes(c, p + UP * 0.3, 1, 0.3, window + 0.8, 3)
				end
			end
		end
		if tier >= 4 then
			-- a halo of the blade's light stands behind the shoulders, a thin crescent inside it; motes rise
			local back = chest + UP * 0.5 - fwd * 0.9
			hoop(c, {
				at = back,
				up = fwd,
				thin = true,
				r0 = 4.4,
				r1 = 5.3,
				life = window + 0.4,
				color = pal.mid,
				toColor = look.neon,
				h = 0.3,
				t0 = 0.1,
				fadeAt = 0.7,
				ease = "out",
			})
			if ArtKit.has("ak_slash") then
				FX.mesh("ak_slash", {
					cf = standing(-fwd, (right - UP * 0.5).Unit) + back,
					size = Vector3.new(7.5, 0.3, 5.6),
					toSize = Vector3.new(8.6, 0.3, 6.4),
					color = pal.edge,
					toColor = look.neon,
					t = 0.5,
					toT = 1,
					fadeAt = 0.7,
					life = window + 0.4,
					ease = "out",
				})
			end
			ArtKit.every(c, window, 0.05, function()
				motes(c, ArtKit.inDisc(at, 4.2) + UP * 0.3, 1, 0.2, 1.5, 3)
			end)
			ArtKit.bloom(0.3, 0.1, window, 0.3)
		end
	end)

	-- the window closes on nothing: the stance lets go (a breath of dust off the feet)
	ArtKit.cue(c, hitAt + window, function()
		if stances[c.model] == stance then
			stances[c.model] = nil
		end
		if stance.caught then
			return
		end
		local r = ArtKit.root(c)
		if not r or not ArtKit.seen(c, r.Position) then
			return
		end
		local g = ArtKit.ground(c, r.Position)
		if g.hit then
			FX.emit(
				CFrame.new(g.pos + UP * 0.3),
				T.dustSoft,
				{ count = ArtKit.n(c, 2, g.pos, 1), color = g.color, scale = 0.8 }
			)
		end
	end)
end

-- ------------------------------------------------------------------ X: the catch and the counter cut

-- The fighter nearest `at` within `reach` (the one whose blow was caught).
local function nearestFoe(model: Model, at: Vector3, reach: number): Model?
	local best: Model? = nil
	local bestD = reach
	for _, m in fighters(model) do
		local root = FX.rootOf(m)
		if root then
			local d = (root.Position - at).Magnitude
			if d < bestD then
				best, bestD = m, d
			end
		end
	end
	return best
end

local function drawCounter(c: Ctx, foe: Model?)
	local tier = c.tier
	local look, pal = c.look, c.pal
	local fwd, right = ArtKit.basis(c)
	local chest = ArtKit.chest(c)
	local catch = chest + fwd * 1.6 + UP * 0.3
	local foeRoot = FX.rootOf(foe)
	local target = if foeRoot
		then foeRoot.Position + UP * 0.5
		else chest + fwd * math.max(4, c.spec.range * 0.7)
	local side = if math.random() < 0.5 then 1 else -1

	-- the catch: a hard flash on the edge, a ring across the blow, the blow glancing off as a line
	flare(c, catch, by(c, 1.2, 1.5, 1.9, 2.4), 0.2)
	hoop(c, {
		at = catch,
		up = fwd,
		r0 = 0.4,
		r1 = by(c, 2.6, 3.4, 4.4, 6),
		life = 0.26,
		color = WHITE,
		toColor = look.neon,
		t0 = 0,
		fat = tier >= 3,
	})
	local off = (right * side * 0.9 + UP * 0.6 - fwd * 0.25).Unit
	local gl = by(c, 5, 7, 9, 12)
	FX.mesh("streak", {
		cf = ArtKit.along(catch + off * gl * 0.2, off),
		toCF = ArtKit.along(catch + off * gl * 0.9, off),
		size = Vector3.new(0.5, gl * 0.5, 0.5),
		toSize = Vector3.new(0.18, gl, 0.18),
		color = WHITE,
		toColor = pal.mid,
		t = 0,
		toT = 1,
		fadeAt = 0.3,
		life = 0.24,
		ease = "out",
	})
	BladeKit.shed(look, catch, off * 14, ArtKit.n(c, by(c, 4, 5, 7, 9), catch, 2), true)
	local g = ArtKit.ground(c, chest)
	if g.hit then
		hoop(c, {
			at = g.pos + g.normal * 0.2,
			up = g.normal,
			thin = true,
			r0 = 2,
			r1 = by(c, 6, 8, 10, 13),
			life = 0.42,
			color = pal.mid,
			toColor = look.neon,
			h = 0.4,
			t0 = 0.1,
		})
		FX.emit(CFrame.new(g.pos + UP * 0.4), T.dustSoft, {
			count = ArtKit.n(c, by(c, 1, 1, 2, 2), g.pos, 1),
			color = g.color:Lerp(WHITE, 0.35),
			scale = by(c, 0.6, 0.7, 0.8, 1),
		})
	end
	ArtKit.punch(c, catch, by(c, "skill", "skill", "heavy", "heavy"), pal.mid)
	local blade = c.blade
	if blade and blade.Parent then
		BladeKit.swing(blade, c.item, 0.2, 0.18, true, FX.detail(blade.Position, c.mine))
	end

	-- the answer: nothing for a beat (the blade has already passed), then the cut shows as one clean line through
	-- the attacker, square to the camera behind
	local L = by(c, 7, 9, 12, 16)
	local d = (right * side + UP * 0.42 + fwd * 0.3).Unit
	local beat = 0.1
	cutLine(c, target - d * L * 0.5, target + d * L * 0.5, {
		w = by(c, 0.3, 0.36, 0.45, 0.6),
		life = by(c, 0.4, 0.55, 0.8, 1.1),
		delay = beat,
	})
	FX.after(beat, function()
		hoop(c, {
			at = target,
			up = toCam(target, -fwd),
			r0 = 0.5,
			r1 = by(c, 2.4, 3, 4, 5),
			life = 0.3,
			color = WHITE,
			toColor = look.neon,
			t0 = 0,
		})
		BladeKit.shed(look, target, d * 16, ArtKit.n(c, by(c, 3, 5, 6, 8), target, 2), true)
		if tier >= 2 then
			local n = ArtKit.n(c, by(c, 0, 5, 6, 8), target, 2)
			for i = 1, n do
				local p = target + d * L * ((i - 0.5) / n - 0.5)
				BladeKit.shed(look, p, UP * 5 + fwd * 3, 1, false)
			end
		end
		if tier < 3 then
			ArtKit.punch(c, target, "skill", pal.mid)
		end
	end)
	if tier >= 4 then
		-- echo cuts: three more lines through the attacker, a beat apart, each on its own slant
		local slants = { -0.9, 1.5, 0.15 }
		for k, s in slants do
			local e = (right * -side * math.cos(s) + UP * math.sin(s) + fwd * 0.2).Unit
			local q = target + UP * (0.5 - 0.5 * k)
			cutLine(c, q - e * L * 0.42, q + e * L * 0.42, {
				w = 0.38,
				life = 0.75,
				delay = beat + 0.06 * k,
			})
		end
	end
	if tier >= 3 then
		-- the delayed burst: the element goes off where the line crossed the body
		local burst = beat + by(c, 0, 0, 0.2, 0.42)
		FX.after(burst, function()
			elementBurst(c, target, fwd, by(c, 1, 1, 1.1, 1.4), foe)
			elementLine(
				c,
				target - d * L * 0.4,
				target + d * L * 0.4,
				by(c, 0, 0, 4, 6),
				by(c, 1, 1, 0.9, 1.1)
			)
			if tier >= 4 then
				flare(c, target, 3.6, 0.3)
				hoop(c, {
					at = target,
					up = toCam(target, -fwd),
					r0 = 1,
					r1 = 8,
					life = 0.5,
					color = pal.mid,
					t0 = 0.1,
				})
				motes(c, target, 10, 3, 2.6)
			end
			ArtKit.punch(c, target, "heavy", pal.mid)
		end)
	end
end

-- The server's "counter" effect: `model`'s stance caught a blow.
local function counter(model: Model, at: Vector3)
	local item = BladeKit.item(model)
	if BladeKit.class(item) ~= CLASS then
		return
	end
	local mine = FX.isMine(model)
	local r = FX.rootOf(model)
	if not r or FX.detail(at, mine) <= 0 then
		return
	end
	local stance = stances[model]
	stances[model] = nil
	if stance then
		stance.caught = true
	end
	local spec: any = if stance then stance.c.spec else CombatRules.spec("blade", item, "x", 1)
	if not spec then
		return
	end
	local foe = nearestFoe(model, r.Position, spec.range + 10)
	local foeRoot = FX.rootOf(foe)
	local dir = ArtKit.flat(if foeRoot then foeRoot.Position - r.Position else r.CFrame.LookVector)
	local c = ctxFor(model, item, spec, mine, r.Position, dir)
	local prev = FX.others
	FX.others = not mine
	local ok: boolean, err: any = pcall(drawCounter :: any, c, foe)
	FX.others = prev
	if not ok then
		error(err, 0)
	end
end

-- ------------------------------------------------------------------ C: Moonrise Draw (the Legendary signature)

type Draw = {
	origin: Vector3, -- the cut's start, at the height it is drawn
	fwd: Vector3,
	right: Vector3,
	foes: { { model: Model, hit: number } }, -- who stood in the line, and which of the hits bursts on them
}

local function moonrise(c: Ctx)
	local spec = c.spec
	local hitAt = spec.hitAt
	local L = math.max(spec.range, 12)
	local W = math.max(spec.width, 4)
	local hits = math.max(spec.hits, 1)
	local look, pal = c.look, c.pal
	local HOLD = 0.3 -- the held beat between the cut and its first burst
	local GAP = 0.14 -- between bursts
	local dimTo = pal.edge:Lerp(Color3.new(0, 0, 0.06), 0.6)
	local lastBurst = hitAt + HOLD + (hits - 1) * GAP
	trail(c, hitAt - 0.08, hitAt + 0.12, true)

	-- anticipation: the world dims, the body and the hilt fill with light, lines of it fall into the hilt, a ring
	-- draws in under the feet, and the line the cut will take shows as a hair on the ground
	ArtKit.charge(c, { color = pal.mid, seconds = hitAt, strength = 1 })
	if c.late < 0.15 then
		-- the dim is the charge's: it lifts on the draw so the cut blazes (held through the bursts it greyed them out)
		local cam = workspace.CurrentCamera
		local root = ArtKit.root(c)
		if c.mine or (cam and root and (cam.CFrame.Position - root.Position).Magnitude < 90) then
			FX.dim(dimTo, 0.75, 0.2, math.max(0, hitAt - 0.2), 0.22)
		end
		if c.mine then
			FX.fovPull(-7, 0.24, 0.06, 0.2)
		end
	end
	ArtKit.cue(c, 0, function()
		local r = ArtKit.root(c)
		if not r or not ArtKit.seen(c, r.Position) then
			return
		end
		local fwd = ArtKit.basis(c)
		local wind = math.max(0.08, hitAt - c.late)
		local g = ArtKit.ground(c, r.Position)
		hoop(c, {
			at = g.pos + g.normal * 0.2,
			up = g.normal,
			thin = true,
			r0 = 10,
			r1 = 1.6,
			life = wind,
			color = look.neon,
			toColor = pal.mid,
			h = 0.45,
			t0 = 0.6,
			t1 = 0,
			fadeAt = 0,
			ease = "in",
		})
		hoop(c, {
			at = g.pos + g.normal * 0.2,
			up = g.normal,
			thin = true,
			r0 = 6,
			r1 = 1.2,
			life = wind,
			color = pal.mid,
			h = 0.3,
			t0 = 0.7,
			t1 = 0.1,
			fadeAt = 0,
			delay = 0.06,
			ease = "in",
		})
		needle(g.pos + UP * 0.12 + fwd * 2, g.pos + UP * 0.12 + fwd * L, {
			w = 0.16,
			color = pal.mid,
			t = 0.75,
			toT = 0.25,
			life = wind,
		})
		local blade = c.blade
		if blade and blade.Parent then
			FX.mesh("ball", {
				cf = CFrame.new(BladeKit.GUARD),
				follow = blade,
				size = Vector3.one * 0.4,
				toSize = Vector3.one * 2.2,
				color = WHITE,
				toColor = pal.mid,
				t = 0.2,
				toT = 0,
				life = wind,
				ease = "in",
			})
			litEdge(c, 0.12, 0.6, wind, 0.6)
			local hilt = blade.CFrame:PointToWorldSpace(BladeKit.GUARD)
			local n = ArtKit.n(c, 10, hilt, 4)
			for i = 1, n do
				local d = VolumeFX.dir(0.35)
				FX.mesh("streak", {
					cf = ArtKit.along(hilt + d * 9, -d),
					toCF = ArtKit.along(hilt + d * 1.2, -d),
					size = Vector3.new(0.34, 4.5, 0.34),
					toSize = Vector3.new(0.12, 1.2, 0.12),
					color = pal.mid,
					t = 0.15,
					toT = 0.6,
					life = wind * 0.65,
					delay = wind * 0.35 * (i / n),
					ease = "in",
				})
			end
			ArtKit.every(c, wind - 0.03, 0.03, function()
				if blade.Parent then
					gather(c, blade.CFrame:PointToWorldSpace(BladeKit.GUARD), 2, 4.5, pal.mid)
				end
			end)
		end
	end)

	-- release: the draw. The whole line is cut in one frame.
	local draw: Draw? = nil
	ArtKit.cue(c, hitAt, function()
		local r = ArtKit.root(c)
		if not r or not ArtKit.seen(c, r.Position) then
			return
		end
		local fwd, right = ArtKit.basis(c)
		local chest = ArtKit.chest(c)
		local A = chest + fwd * 2
		local E = chest + fwd * L
		local d: Draw = { origin = chest, fwd = fwd, right = right, foes = {} }
		draw = d
		for _, m in fighters(c.model) do
			local root = FX.rootOf(m)
			if root then
				local rel = root.Position - chest
				local f = rel:Dot(fwd)
				if f > 0 and f <= L + 1 and math.abs(rel:Dot(right)) <= W / 2 + 1.5 then
					table.insert(
						d.foes,
						{ model = m, hit = math.clamp(math.ceil(f / L * hits), 1, hits) }
					)
				end
			end
		end
		-- the heart: white-hot and fat for two frames, then moonlight thinning to a hair through the held beat
		needle(A, E, { w = 2.2, toW = 1, color = WHITE, t = 0, toT = 0.1, life = 0.08 })
		needle(A, E, {
			w = 0.9,
			toW = 0.22,
			color = pal.mid,
			toColor = look.neon,
			t = 0,
			toT = 1,
			fadeAt = 0.75,
			life = lastBurst - hitAt + 0.5,
			delay = 0.06,
			ease = "out",
		})
		-- its body, and a glass sheath as wide as the cut really is
		needle(A, E, {
			w = 3.4,
			toW = 0.7,
			color = look.neon,
			t = 0.35,
			toT = 1,
			fadeAt = 0.2,
			life = 0.5,
		})
		FX.mesh("cylinder", {
			cf = ArtKit.alongX((A + E) / 2, fwd),
			size = Vector3.new(L - 2, 1.2, W * 0.5),
			toSize = Vector3.new(L - 2, 2.6, W),
			color = pal.mid,
			material = GLASS,
			t = 0.5,
			toT = 1,
			fadeAt = 0.2,
			life = 0.55,
			ease = "expo",
		})
		-- gates of moonlight stand down the whole line at once, each bigger than the one before
		local gates = ArtKit.n(c, 6, A, 3)
		if ArtKit.has("ak_arc") then
			for i = 1, gates do
				local u = (i - 0.4) / gates
				local gp = ArtKit.ground(c, chest + fwd * L * u)
				local gw = W * (0.75 + 0.6 * u)
				local gh = gw * 0.45
				local cf = CFrame.fromMatrix(gp.pos, right, UP)
				FX.mesh("ak_arc", {
					cf = cf + UP * gh * 0.5,
					toCF = cf + UP * (gh * 0.56 + 1),
					size = Vector3.new(gw * 0.8, gh * 0.8, 1.3),
					toSize = Vector3.new(gw, gh, 0.7),
					color = pal.mid,
					toColor = pal.edge,
					t = 0,
					toT = 1,
					fadeAt = 0.55,
					life = lastBurst - hitAt + 0.45,
					ease = "expo",
				})
			end
		end
		-- the drawn crescent: it opens off the blade as a wide arc across the view (wider than the cut, a picture only),
		-- tipped up toward the camera behind, and narrows onto the real line as it races to the far end
		local arc = has("ak_blade", "ak_slash")
		if ArtKit.has(arc) then
			local tilt = standing((UP * 0.8 - fwd * 0.6).Unit, (fwd + UP * 0.75).Unit)
			local from = chest + fwd * 4 + UP * 0.5
			local to = chest + fwd * (L * 0.85) + UP * 1.5
			FX.mesh(arc, {
				cf = tilt + from,
				toCF = tilt + to,
				size = Vector3.new(30, 1.4, 13),
				toSize = Vector3.new(W, 0.8, W * 0.45),
				color = WHITE,
				t = 0,
				toT = 0.2,
				life = 0.07,
				ease = "out",
			})
			FX.mesh(arc, {
				cf = tilt + from:Lerp(to, 0.12),
				toCF = tilt + to,
				size = Vector3.new(29, 1.2, 12.5),
				toSize = Vector3.new(W, 0.8, W * 0.45),
				color = pal.mid,
				toColor = pal.edge,
				t = 0.05,
				toT = 1,
				fadeAt = 0.6,
				life = 0.42,
				delay = 0.06,
				ease = "out",
			})
			-- and the arc it left where it opened, hanging through the held beat
			FX.mesh(arc, {
				cf = tilt + from,
				toCF = tilt + from + fwd * 2 + UP * 0.8,
				size = Vector3.new(26, 0.7, 11),
				toSize = Vector3.new(32, 0.4, 13.5),
				color = pal.edge,
				t = 0.3,
				toT = 1,
				fadeAt = 0.3,
				life = HOLD + 0.45,
				delay = 0.05,
				ease = "out",
			})
		end
		-- the moon: a crescent rises over the far end of the line, a thin halo behind it
		local gE = ArtKit.ground(c, E)
		local moonAt = gE.pos + UP * 5
		local face = standing(-fwd, (right * 0.8 - UP * 0.6).Unit)
		local crescent = has("ak_slash", "ak_blade")
		if ArtKit.has(crescent) then
			FX.mesh(crescent, {
				cf = face + moonAt,
				toCF = face + moonAt + UP * 13,
				size = Vector3.new(14, 1, 10.5),
				toSize = Vector3.new(30, 1, 22),
				color = pal.core,
				toColor = pal.edge,
				t = 0,
				toT = 1,
				fadeAt = 0.62,
				life = 3.6,
				ease = "expo",
			})
			FX.mesh(crescent, {
				cf = face + moonAt + fwd * 0.6,
				toCF = face + moonAt + UP * 13 + fwd * 0.6,
				size = Vector3.new(16, 0.5, 12),
				toSize = Vector3.new(34, 0.5, 25),
				color = look.neon,
				t = 0.55,
				toT = 1,
				fadeAt = 0.4,
				life = 3,
				ease = "expo",
			})
		end
		hoop(c, {
			at = moonAt + UP * 12 + fwd * 1.2,
			up = fwd,
			r0 = 8,
			r1 = 17,
			life = 3.2,
			color = pal.mid,
			toColor = look.neon,
			h = 0.5,
			t0 = 0.25,
			fadeAt = 0.5,
		})
		flare(c, moonAt + UP * 3, 6, 0.4)
		ArtKit.light(moonAt + UP * 8, pal.mid, 55, 2, 2.6)
		-- motes of moonlight all down the line, hanging where the cut left them
		local n = ArtKit.n(c, 22, A, 8)
		for i = 1, n do
			local p = A:Lerp(E, i / n) + right * (math.random() - 0.5) * W * 0.7
			motes(c, p + UP * (math.random() * 2 - 0.5), 2, 1.2, 3.4, 0.25, 0.75)
		end
		-- the ground along it: dust thrown off both sides, the line scored and glowing
		for i = 1, ArtKit.n(c, 6, A, 3) do
			local gp = ArtKit.ground(c, chest + fwd * L * (i - 0.5) / 6)
			if gp.hit then
				FX.emit(
					CFrame.new(gp.pos + UP * 0.5),
					T.dustSoft,
					{ count = 1, color = gp.color:Lerp(WHITE, 0.35), scale = 0.8 }
				)
			end
		end
		score(c, chest + fwd * 2, E, 3.8, true)
		-- the cut's real width, as two hairlines on the ground either side: three lines running to the moon
		for _, side in { 1, -1 } do
			local off = right * side * W * 0.5
			local ga = ArtKit.ground(c, chest + fwd * 3 + off)
			local gb = ArtKit.ground(c, E + off)
			if ga.hit and gb.hit then
				needle(ga.pos + UP * 0.1, gb.pos + UP * 0.1, {
					w = 0.5,
					toW = 0.16,
					color = pal.mid,
					toColor = pal.edge,
					t = 0.05,
					toT = 1,
					fadeAt = 0.5,
					life = lastBurst - hitAt + 1.6,
					ease = "linear",
				})
			end
		end
		-- the gleam that runs down the line through the held beat (the bursts go off behind it)
		FX.mesh("ball", {
			cf = CFrame.new(A),
			toCF = CFrame.new(E),
			size = Vector3.one * 2,
			toSize = Vector3.one * 1.3,
			color = WHITE,
			t = 0,
			toT = 0.2,
			life = HOLD + (hits - 1) * GAP,
			delay = 0.08,
			ease = "inout",
		})
		ghost(c, 0.5)
		ArtKit.punch(c, A + fwd * 6, "ultimate", pal.mid)
	end)

	-- the bursts: after the held beat the three hits go off down the line, one after another
	for i = 1, hits do
		ArtKit.cue(c, hitAt + HOLD + (i - 1) * GAP, function()
			local d = draw
			if not d then
				return
			end
			local fwd, right = d.fwd, d.right
			local P = d.origin + fwd * L * ((i - 0.4) / hits) + UP * 1.5
			if not ArtKit.seen(c, P) then
				return
			end
			local last = i == hits
			local s = 1 + 0.6 * (i - 1) -- (further off each time, so drawn bigger)
			flare(c, P, 1.5 + 2.5 * i, 0.36)
			-- one clean slanted line through the point, square to the camera, the other way each time
			local side = if i % 2 == 0 then -1 else 1
			local e = (right * side + UP * 0.75).Unit
			cutLine(c, P - e * 6 * s, P + e * 6 * s, { w = 0.45 * s, life = 0.9, body = 4 })
			hoop(c, {
				at = P,
				up = fwd,
				r0 = 1,
				r1 = (W * 0.5 + 4) * s,
				life = 0.55,
				color = WHITE,
				toColor = look.neon,
				t0 = 0,
				fat = true,
			})
			local g = ArtKit.ground(c, P)
			if g.hit then
				hoop(c, {
					at = g.pos + g.normal * 0.25,
					up = g.normal,
					thin = true,
					r0 = 1.5,
					r1 = W * 0.5 + 5,
					life = 0.6,
					color = pal.mid,
					toColor = look.neon,
					h = 0.45,
					t0 = 0.1,
				})
				if ArtKit.has("ak_crack") then
					FX.mesh("ak_crack", {
						cf = FX.onGround(g, math.random() * 6.28) + g.normal * 0.06,
						size = Vector3.new(3, 0.12, 3),
						toSize = Vector3.new(10 * s, 0.12, 10 * s),
						color = pal.mid,
						toColor = pal.edge,
						t = 0,
						toT = 1,
						fadeAt = 0.5,
						life = 3.4,
						sizeEase = "expo",
					})
				end
			end
			-- a tall crescent of moonlight thrown out to one side and up (the other side each time), so it stands
			-- beside the fighter's silhouette from the camera behind; bigger the further off it is
			local tall = has("ak_slash", "ak_blade")
			if ArtKit.has(tall) then
				local out = (right * side + UP * 0.35).Unit
				local hgt = 9 + 5.5 * (i - 1)
				local foot = P + right * side * (3 + 1.5 * i) + UP * (hgt * 0.25)
				local stand = standing(-fwd, out)
				FX.mesh(tall, {
					cf = stand + foot,
					toCF = stand + foot + right * side * (2.5 + i) + UP * (3 + i),
					size = Vector3.new(hgt * 0.5, 0.9, hgt * 0.3),
					toSize = Vector3.new(hgt, 0.7, hgt * 0.6),
					color = pal.core,
					toColor = pal.edge,
					t = 0,
					toT = 1,
					fadeAt = 0.55,
					life = 1.15,
					ease = "expo",
				})
				FX.mesh(tall, {
					cf = stand + foot + fwd * 0.5,
					toCF = stand + foot + right * side * (3 + i) + UP * (3.5 + i) + fwd * 0.5,
					size = Vector3.new(hgt * 0.55, 0.4, hgt * 0.34),
					toSize = Vector3.new(hgt * 1.15, 0.4, hgt * 0.7),
					color = pal.edge,
					t = 0.55,
					toT = 1,
					fadeAt = 0.3,
					life = 0.9,
					ease = "expo",
				})
			end
			-- slivers of moon thrown up off the burst, turning as they fade
			local sliver = has("ak_slash", "ak_blade")
			if ArtKit.has(sliver) then
				for _ = 1, ArtKit.n(c, 3, P, 1) do
					local v = (VolumeFX.dir(0.7) + right * (math.random() - 0.5)).Unit
					local sz = 2.2 + math.random() * 1.8
					FX.mesh(sliver, {
						cf = standing(-fwd, v) + P,
						size = Vector3.new(sz, 0.3, sz * 0.75),
						toSize = Vector3.new(sz * 0.6, 0.2, sz * 0.45),
						color = pal.mid,
						toColor = pal.edge,
						t = 0,
						toT = 1,
						fadeAt = 0.4,
						life = 0.9 + math.random() * 0.4,
						vel = v * (9 + math.random() * 6),
						grav = 9,
						tumble = Vector3.new(0, 2.5 * side, 0),
					})
				end
			end
			motes(c, P, 12, 4.5 * s, 3.2, 0.25, 0.5)
			for _, foe in d.foes do
				if foe.hit == i then
					local root = FX.rootOf(foe.model)
					if root and ArtKit.seen(c, root.Position) then
						local at = root.Position + UP * 0.5
						flare(c, at, 4, 0.3)
						hoop(c, {
							at = at,
							up = toCam(at, -fwd),
							r0 = 0.5,
							r1 = 4.5,
							life = 0.36,
							color = WHITE,
							toColor = look.neon,
							t0 = 0,
						})
						BladeKit.shed(look, at, (fwd + UP) * 12, ArtKit.n(c, 6, at, 2), true)
					end
				end
			end
			ArtKit.punch(c, P, "heavy", pal.mid)
			if last then
				ArtKit.bloom(1.1, 0.04, 0.2, 0.9)
			end
		end)
	end

	-- aftermath: moonlight left hanging. Motes keep falling from the moon and drifting off the line as it fades.
	ArtKit.cue(c, lastBurst + 0.25, function()
		local d = draw
		if not d then
			return
		end
		local E = d.origin + d.fwd * L
		local gE = ArtKit.ground(c, E)
		ArtKit.every(c, 2.4, 0.09, function(e)
			local k = 1 - e / 2.4
			if math.random() < 0.25 + 0.75 * k then
				motes(c, gE.pos + UP * (9 + math.random() * 6), 1, 7, 2.4, -1.2, 0.5)
				local u = math.random()
				motes(
					c,
					d.origin + d.fwd * L * u + d.right * (math.random() - 0.5) * W,
					1,
					1.5,
					2.2,
					0.4,
					0.45
				)
			end
		end)
	end)
end

-- ------------------------------------------------------------------ hits, the module

-- A hit one of the class's skills landed on `victim`: a beat after the blow, the cut shows as one clean line
-- through the body (square to this camera) inside a ring; rarer blades add their garnish, their element bursting
-- off the body, and for a Legendary a flare, a second line and light left hanging.
local function hit(victim: Model, spec: any, at: Vector3, mine: boolean, tier: string, item: string)
	local own = mine or victim == Players.LocalPlayer.Character
	local detail = FX.detail(at, own)
	if detail <= 0 then
		return
	end
	local prev = FX.others
	FX.others = not own
	local ok: boolean, err: any = pcall(function()
		local face = ArtKit.flat(toCam(at, Vector3.zAxis))
		local c = ctxFor(victim, item, spec, own, at, -face)
		local look = c.look
		local big = tier == "ultimate" or (type(spec) == "table" and spec.id == "moonrise_draw")
		local s = by(c, 1, 1.25, 1.55, 1.9) * (if big then 1.3 else 1)
		local right = unit(face:Cross(UP), Vector3.xAxis)
		local side = if math.random() < 0.5 then 1 else -1
		local d = (right * side + UP * (0.25 + math.random() * 0.5)).Unit
		local L = 3.2 * s
		local w = 0.24 + 0.07 * c.tier
		cutLine(c, at - d * L, at + d * L, { w = w, life = 0.3 + 0.12 * c.tier, delay = 0.04 })
		hoop(c, {
			at = at,
			up = face,
			r0 = 0.5,
			r1 = 2.2 * s,
			life = 0.3,
			color = WHITE,
			toColor = look.neon,
			t0 = 0,
			delay = 0.04,
		})
		if c.tier >= 2 then
			BladeKit.shed(look, at, (d + UP * 0.4) * 14, FX.count(2 + c.tier, detail, 2), true)
		end
		if c.tier >= 3 then
			FX.after(0.12, function()
				elementBurst(c, at, -face, s * 0.75, victim)
			end)
		end
		if c.tier >= 4 then
			flare(c, at, 2.6 * s, 0.26)
			local n = d:Cross(face).Unit * 0.9
			cutLine(
				c,
				at + n - d * L * 0.8,
				at + n + d * L * 0.8,
				{ w = w * 0.8, life = 0.7, delay = 0.13 }
			)
			FX.after(0.3, function()
				motes(c, at, 6, 1.8, 2.2)
			end)
		end
	end)
	FX.others = prev
	if not ok then
		error(err, 0)
	end
end

local function cast(c: Ctx)
	local r = ArtKit.root(c)
	if not r or FX.detail(r.Position, c.mine) <= 0 then
		return
	end
	local id, kind = c.spec.id, c.spec.kind
	if id == "moonrise_draw" or kind == "line" then
		moonrise(c)
	elseif id == "flowing_parry" or kind == "self" then
		parry(c)
	else
		thrust(c)
	end
end

-- The server's "counter" effect reaches every client (Net.Effect): the stance's catch and the counter cut are drawn
-- from it. A failure is reported once and never breaks the event.
local counterFailed = false
Net.Effect.On(function(data)
	local target = data.target
	if data.id ~= "counter" or not target or not target:IsA("Model") then
		return
	end
	local ok: boolean, err: any = pcall(counter :: any, target, data.at)
	if not ok and not counterFailed then
		counterFailed = true
		warn(`[Blades] StraightSword.counter failed: {err}`)
	end
end)

return {
	cast = cast,
	hit = hit,
	-- the catch and counter cut on `model` (the server's "counter" effect calls it; the sound board and reviews may)
	counter = counter,
}
