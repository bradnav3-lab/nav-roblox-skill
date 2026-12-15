--!strict
-- The saber class's moves (the blades overhaul, 2026-11-10; docs/BLADES_OVERHAUL.md section 4, docs/blades/saber.md):
-- Z Crescent Cut (a dash cut) and X Rising Arc (a launcher), for the Rusty Dao, the Driftwood Machete, the Nine-Ring
-- Saber, the Coral Cutlass and any saber added later. One move, four sizes: the blade's rarity tier (c.tier) picks
-- how big the cut is drawn and how many layers it has; its look (c.look) gives the colours and what it is made of.
--
-- The saber's shape language is the moon: wide circular crescents thrown off the hips, every one a real 3D blade of
-- displaced air (glass) with an edge of the sword's light, swept round a centre by a pivot so it turns like a cut and
-- never slides. Z carries one across the front through the dash and throws it on; X stands one up and lets it rise,
-- lifting the ground's dust and stones with it. Nothing here is shared with another class or an Art.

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
local PUNCH = { "light", "skill", "heavy", "heavy" }

local by = BladeKit.by

-- ------------------------------------------------------------------ small things

local function unit(v: Vector3, default: Vector3): Vector3
	return if v.Magnitude > 1e-4 then v.Unit else default
end

local function outQuad(k: number): number
	local x = math.clamp(k, 0, 1)
	return 1 - (1 - x) * (1 - x)
end

local function has(piece: string, fallback: string): string
	return if ArtKit.has(piece) then piece else fallback
end

-- What the blade's element is made of, from its garnish (a saber added later with any garnish just works).
type Matter = "water" | "ice" | "arc" | "grit" | "light"
local MATTER: { [string]: Matter } = {
	drops = "water",
	spray = "water",
	coral = "water",
	frost = "ice",
	arcs = "arc",
	rust = "grit",
	bronze = "grit",
	splinter = "grit",
	leaf = "grit",
	dust = "grit",
}

local function matter(look: Look): Matter
	return MATTER[look.garnish] or "light"
end

-- The sea a water blade throws: its gleam, deepened so the glass reads as water and not candy.
local function sea(look: Look): Color3
	return look.pal.mid:Lerp(Color3.fromRGB(12, 70, 100), 0.35)
end

local function dustOf(g: FX.Ground): Color3
	return g.color:Lerp(Color3.fromRGB(216, 202, 172), 0.5)
end

-- The clip's cut window (its Swing and SwingEnd markers), or a window round the hit frame.
local function cutWindow(c: Ctx): (number, number)
	local spec = c.spec
	local name = StandIns.clip(spec.slot, spec.item, spec.move, spec.index)
	local clip: any = if name then (AnimIds.clips :: any)[name] else nil
	local a = if clip then clip.markers.Swing else nil
	local b = if clip then clip.markers.SwingEnd else nil
	if type(a) == "number" and type(b) == "number" then
		return a, b
	end
	return math.max(0, spec.hitAt - 0.09), spec.hitAt + 0.06
end

-- The blade's own trail through the cut, in its gleam, shedding its garnish (the regular hit's twist, held longer).
local function trail(c: Ctx, from: number, to: number)
	local blade = c.blade
	if not blade then
		return
	end
	local start = math.max(from, c.late)
	if to - start < 0.03 then
		return
	end
	ArtKit.cue(c, start, function()
		if blade.Parent == nil then
			return
		end
		local detail = FX.detail(blade.Position, c.mine)
		if detail > 0 then
			BladeKit.swing(blade, c.item, to - start, 0.16 + 0.02 * c.tier, c.tier >= 3, detail)
		end
	end)
end

-- Which side of the body the blade is on now (+1 right): the cut starts there and crosses to the other.
local function bladeSide(c: Ctx, right: Vector3): number
	local root = ArtKit.root(c)
	local tip = BladeKit.tip(c.blade)
	if root and tip then
		local s = (tip - root.Position):Dot(right)
		if math.abs(s) > 0.4 then
			return math.sign(s)
		end
	end
	return 1
end

-- ------------------------------------------------------------------ the moon (the saber's one shape)

-- How a crescent piece sits on its arc: the bulge is the piece's -Z, the arc's centre behind it. Returns how far
-- the piece's middle is from the arc's centre, and its size, for an arc of radius r.
local function moonFit(piece: string, r: number, thick: number): (number, Vector3)
	if piece == "ak_blade" then
		return r * 0.587, Vector3.new(r * 1.97, thick, r * 0.826) -- 160 degrees of thick blade
	elseif piece == "ak_slash" then
		return r * 0.329, Vector3.new(r * 2, thick, r * 1.342) -- 220 degrees of thin band
	end
	return r * 0.41, Vector3.new(r * 2, thick, r * 1.17)
end

-- A pivot: an unseen part at an arc's centre, its -Z the way the arc bulges and its Y the arc's normal, moved by
-- `frame` every frame. Crescents follow it, so a cut turns round its centre like a blade does.
local function pivot(c: Ctx, life: number, frame: (e: number) -> CFrame?): Part
	local p = Instance.new("Part")
	p.Name = "EB_SaberPivot"
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Transparency = 1
	p.Size = Vector3.one * 0.2
	local first = frame(0)
	if first then
		p.CFrame = first
	end
	p.Parent = FX.folder()
	ArtKit.tickAs(c, life, function(e)
		local cf = frame(e)
		if cf then
			p.CFrame = cf
		end
	end)
	FX.after(life + 0.15, function()
		p:Destroy()
	end)
	return p
end

type MoonOpts = {
	on: BasePart, -- the pivot
	piece: string,
	r0: number,
	r1: number,
	thick: number,
	color: Color3,
	toColor: Color3?,
	material: Enum.Material?,
	t: number,
	fadeAt: number?,
	life: number,
	delay: number?,
	lag: number?, -- radians behind the pivot's turn (echo cuts)
	lift: number?, -- studs along the arc's normal
	ease: FX.Ease?,
}

local function moon(o: MoonOpts)
	local z0, s0 = moonFit(o.piece, o.r0, o.thick)
	local z1, s1 = moonFit(o.piece, o.r1, o.thick)
	local turn = CFrame.Angles(0, o.lag or 0, 0) * CFrame.new(0, o.lift or 0, 0)
	FX.mesh(o.piece, {
		follow = o.on,
		cf = turn * CFrame.new(0, 0, -z0),
		toCF = turn * CFrame.new(0, 0, -z1),
		size = s0,
		toSize = s1,
		color = o.color,
		toColor = o.toColor,
		material = o.material,
		t = o.t,
		toT = 1,
		fadeAt = o.fadeAt or 0.5,
		life = o.life,
		delay = o.delay,
		ease = o.ease or "expo",
	})
end

-- The cut itself, on a pivot: a blade of displaced air (glass in the sword's gleam) under an edge of its light. A
-- Legendary's burns white for a frame or two first and drags echo cuts behind it.
local function cut(
	c: Ctx,
	on: BasePart,
	r0: number,
	r1: number,
	thick: number,
	life: number,
	fadeAt: number
)
	local look = c.look
	local tier = c.tier
	moon({
		on = on,
		piece = has("ak_blade", "crescent"),
		r0 = r0,
		r1 = r1,
		thick = thick,
		color = look.pal.mid:Lerp(look.pal.edge, 0.45),
		material = GLASS,
		t = 0.2,
		fadeAt = fadeAt,
		life = life,
	})
	moon({
		on = on,
		piece = has("ak_slash", "crescent"),
		r0 = r0 * 1.04,
		r1 = r1 * 1.04,
		thick = math.max(0.5, thick * 0.75),
		color = look.pal.mid,
		toColor = look.neon,
		t = 0.05,
		fadeAt = fadeAt,
		life = life,
		lift = thick * 0.2,
	})
	if tier >= 4 then
		moon({
			on = on,
			piece = has("ak_blade", "crescent"),
			r0 = r0 * 1.02,
			r1 = r0 * 1.3,
			thick = thick * 1.3,
			color = WHITE,
			t = 0,
			fadeAt = 0.4,
			life = 0.09,
		})
		for k = 1, 2 do
			moon({
				on = on,
				piece = has("ak_slash", "crescent"),
				r0 = r0 * (1 + 0.1 * k),
				r1 = r1 * (1 + 0.14 * k),
				thick = math.max(0.5, thick * 0.6),
				color = look.neon,
				t = 0.3 + 0.2 * k,
				fadeAt = fadeAt * 0.8,
				life = life * (1 + 0.12 * k),
				delay = 0.045 * k,
				lag = -0.3 * k,
			})
		end
	end
end

-- Points along a pivot's arc (radius r, `spread` radians each side of the bulge), in the world.
local function arcPoints(on: BasePart, r: number, n: number, spread: number): { Vector3 }
	local pts = {}
	local cf = on.CFrame
	for i = 1, n do
		local a = if n > 1 then -spread + 2 * spread * (i - 1) / (n - 1) else 0
		table.insert(pts, cf:PointToWorldSpace(Vector3.new(math.sin(a) * r, 0, -math.cos(a) * r)))
	end
	return pts
end

-- ------------------------------------------------------------------ what the blade is made of

-- A glowing line from p to q (the cut the eye missed, a scar cooling on the ground).
local function line(p: Vector3, q: Vector3, w: number, color: Color3, life: number, hot: boolean)
	local d = q - p
	if d.Magnitude < 0.2 then
		return
	end
	local cf = ArtKit.alongX((p + q) / 2, d)
	FX.mesh("cylinder", {
		cf = cf,
		size = Vector3.new(d.Magnitude, w, w),
		toSize = Vector3.new(d.Magnitude, w * 0.2, w * 0.2),
		color = if hot then WHITE else color,
		toColor = color,
		t = 0,
		toT = 1,
		fadeAt = 0.5,
		life = life,
	})
	FX.mesh("cylinder", {
		cf = cf,
		size = Vector3.new(d.Magnitude, w * 2.4, w * 2.4),
		toSize = Vector3.new(d.Magnitude, w * 0.6, w * 0.6),
		color = color,
		t = 0.62,
		toT = 1,
		life = life * 0.8,
	})
end

-- The garnish as a body of its own (Uncommon and up), thrown off the cut's arc: the Nine-Ring Saber's gold rings
-- spin away ringing, anything else throws its own garnish in a ribbon.
local function garland(c: Ctx, pts: { Vector3 }, out: Vector3, speed: number)
	local look = c.look
	if #pts == 0 or not ArtKit.seen(c, pts[1]) then
		return
	end
	if look.garnish == "rings" then
		local piece = has("ak_torus", "fx_ring")
		for _, p in pts do
			local s = 0.9 + math.random() * 0.5
			FX.mesh(piece, {
				cf = CFrame.new(p) * CFrame.Angles(math.random() * TAU, math.random() * TAU, 0),
				size = Vector3.new(s, 0.22, s),
				color = look.pal.mid,
				material = Enum.Material.Metal,
				reflectance = 0.45,
				t = 0,
				toT = 1,
				fadeAt = 0.8,
				life = 0.9 + math.random() * 0.3,
				vel = (out + VolumeFX.dir(0.5) * 0.5) * speed * (0.6 + math.random() * 0.5),
				grav = 70,
				tumble = Vector3.new(11 + math.random() * 8, 7, 3),
			})
		end
	end
	local each = ArtKit.n(c, 2, pts[1], 1)
	for _, p in pts do
		BladeKit.shed(look, p, out * speed, each, true)
	end
end

-- The Rare's charge on the blade through the wind-up: a sheath of the sword's light, and its element gathering.
local function onBlade(c: Ctx, seconds: number)
	local blade = c.blade
	if not blade or seconds < 0.06 or not ArtKit.seen(c, blade.Position) then
		return
	end
	local look = c.look
	local m = matter(look)
	FX.mesh("cylinder", {
		follow = blade,
		cf = CFrame.new(0, 0, -0.05) * CFrame.Angles(0, math.pi / 2, 0),
		size = Vector3.new(3.7, 0.4, 0.4),
		toSize = Vector3.new(3.9, 0.95, 0.95),
		color = look.neon,
		t = 0.8,
		toT = 0.35,
		life = seconds,
		ease = "in",
	})
	if m == "water" then
		local guard, tip = blade.Position, blade.Position
		WaterFX.body({
			update = function()
				if blade.Parent then
					guard = blade.CFrame:PointToWorldSpace(BladeKit.GUARD)
					tip = blade.CFrame:PointToWorldSpace(BladeKit.TIP)
				end
			end,
			path = function(e, u)
				local axis = unit(tip - guard, UP)
				local s1 = unit(axis:Cross(UP), Vector3.xAxis)
				local s2 = axis:Cross(s1)
				local a = u * TAU * 2 + e * 16
				return guard:Lerp(tip, u) + (s1 * math.cos(a) + s2 * math.sin(a)) * 0.5
			end,
			width = function(e)
				return 0.5 * math.clamp(e / 0.1, 0.3, 1)
			end,
			life = seconds,
			color = sea(look),
			highlight = look.pal.core,
			thin = "far",
			fall = false,
			ignore = c.model,
			full = c.mine,
		})
	end
	ArtKit.every(c, seconds - 0.03, 0.05, function()
		if blade.Parent == nil then
			return
		end
		local p = blade.CFrame:PointToWorldSpace(Vector3.new(0, 0, 1.7 - math.random() * 3.5))
		if m == "arc" then
			ArtKit.bolt(
				c,
				p,
				p + VolumeFX.dir(0.3) * 1.6,
				{ width = 0.14, color = look.neon, life = 0.08 }
			)
		elseif m == "water" then
			WaterFX.drops({
				at = p,
				dir = -UP,
				speed = 3,
				count = 1,
				size = 0.3,
				color = sea(look),
				ignore = c.model,
				quiet = true,
			})
		else
			VolumeFX.puff({
				at = p,
				vel = VolumeFX.dir(0.7) * 2.5,
				size = 0.32,
				toSize = 0.08,
				life = 0.4,
				colors = { WHITE, look.neon },
				alpha = { 0, 0.15, 1 },
				material = if m == "ice" then GLASS else NEON,
				rise = 5,
				minor = true,
			})
		end
	end)
end

-- The Rare's element bursting off the cut's arc on the release, thrown the way the cut bulges.
local function burst(c: Ctx, pts: { Vector3 }, out: Vector3, power: number)
	if #pts == 0 or not ArtKit.seen(c, pts[1]) then
		return
	end
	local look = c.look
	local m = matter(look)
	local mid = pts[(#pts + 1) // 2]
	if m == "water" then
		WaterFX.drops({
			at = pts,
			dir = out,
			speed = 24 * power,
			count = ArtKit.n(c, 16 * power, mid, 4),
			size = 0.55,
			spread = 0.45,
			color = sea(look),
			ignore = c.model,
		})
	elseif m == "ice" then
		WaterFX.chunks({
			at = pts,
			dir = out,
			speed = 22 * power,
			count = ArtKit.n(c, 10 * power, mid, 3),
			size = 0.6,
			spread = 0.5,
			color = look.pal.mid,
			ignore = c.model,
			rest = 1.4,
		})
	elseif m == "arc" then
		for i = 1, #pts - 1 do
			ArtKit.bolt(c, pts[i], pts[i + 1], {
				width = 0.3,
				color = look.neon,
				life = 0.22,
				flicker = 2,
				branches = 1,
			})
		end
	elseif m == "grit" then
		for _, p in pts do
			BladeKit.shed(look, p, out * 24 * power, ArtKit.n(c, 3, p, 1), true)
		end
	else
		-- light: motes that leave the cut and hang
		for _, p in pts do
			for _ = 1, ArtKit.n(c, 3 * power, p, 1) do
				VolumeFX.puff({
					at = p + VolumeFX.dir(0) * 0.6,
					vel = (out + VolumeFX.dir(0.3) * 0.7) * 7 * power,
					size = 0.34,
					toSize = 0.1,
					life = 0.9 + math.random() * 0.6,
					colors = { WHITE, look.neon, look.neon },
					alpha = { 0, 0.1, 1 },
					drag = 2.6,
				})
			end
		end
	end
end

-- The element landing at `g` (the cut's far end, the launch spot) and staying there: wet ground under a crown,
-- frost and standing ice, arcs crawling, embers of light.
local function settle(c: Ctx, g: FX.Ground, r: number, life: number)
	if not ArtKit.seen(c, g.pos) then
		return
	end
	local look = c.look
	local m = matter(look)
	if m == "water" then
		WaterFX.crown(g.pos, g.normal, r * 0.55, sea(look), 1)
		WaterFX.wet(g.pos, g.normal, r * 2.2, life + 1.5)
		for i = 1, 3 do
			local p = ArtKit.inDisc(g.pos, r)
			WaterFX.wet(p, g.normal, r * (0.5 + 0.2 * i), life + 1)
		end
	elseif m == "ice" then
		FX.mesh("decal", {
			tex = "frost",
			cf = FX.onGround(g, math.random() * TAU),
			size = Vector3.new(r, 0.05, r),
			toSize = Vector3.new(r * 2.4, 0.05, r * 2.4),
			color = look.pal.mid,
			t = 0.15,
			toT = 1,
			fadeAt = 0.7,
			life = life,
			ease = "expo",
		})
		for _ = 1, ArtKit.n(c, 5, g.pos, 2) do
			local p = ArtKit.inDisc(g.pos, r * 0.8)
			local h = 1.4 + math.random() * 1.6
			FX.mesh("fx_shard", {
				cf = CFrame.new(p + UP * h * 0.4) * CFrame.Angles(
					(math.random() - 0.5) * 0.7,
					math.random() * TAU,
					(math.random() - 0.5) * 0.7
				),
				size = Vector3.new(0.3, 0.3, 0.3),
				toSize = Vector3.new(0.7, h, 0.7),
				color = look.pal.mid,
				material = GLASS,
				t = 0.2,
				toT = 1,
				fadeAt = 0.85,
				life = life * 0.8,
				ease = "expo",
			})
		end
	elseif m == "arc" then
		ArtKit.every(c, life * 0.6, 0.11, function()
			local a = ArtKit.inDisc(g.pos, r) + UP * 0.3
			local b = ArtKit.inDisc(g.pos, r) + UP * 0.3
			ArtKit.bolt(c, a, b, { width = 0.2, color = look.neon, life = 0.1, glow = false })
		end)
	else
		ArtKit.every(c, life * 0.7, 0.09, function()
			VolumeFX.puff({
				at = ArtKit.inDisc(g.pos, r) + UP * 0.3,
				vel = Vector3.new(0, 2 + math.random() * 2, 0),
				size = 0.36,
				toSize = 0.08,
				life = 0.9,
				colors = { look.pal.core, look.neon },
				alpha = { 0.1, 0.3, 1 },
				minor = true,
			})
		end)
	end
end

-- ------------------------------------------------------------------ the wind-up both moves share

-- A gleam runs down the edge, the back foot scuffs the ground; rarer blades gather their garnish (Uncommon), charge
-- the blade with their element (Rare), and fill the body with their colour over a ring closing on the feet
-- (Legendary).
local function windup(c: Ctx, seconds: number, r: number)
	local look = c.look
	local tier = c.tier
	local blade = c.blade
	ArtKit.cue(c, 0.02, function()
		local root = ArtKit.root(c)
		if not root or not ArtKit.seen(c, root.Position) then
			return
		end
		local left = math.max(0.08, seconds - math.max(c.late, 0.02))
		local g = ArtKit.ground(c, root.Position)
		ArtKit.sheet(c, g.pos + UP * 0.5, T.dustSoft, 1, dustOf(g), 0.6 + 0.08 * tier)
		if blade and blade.Parent then
			local s = 0.5 + 0.12 * tier
			FX.mesh("orb", {
				follow = blade,
				cf = CFrame.new(BladeKit.GUARD),
				toCF = CFrame.new(BladeKit.TIP),
				size = Vector3.new(s, s, s * 2.2),
				toSize = Vector3.new(s * 1.5, s * 1.5, s * 3),
				color = WHITE,
				toColor = look.neon,
				t = 0.05,
				toT = 0.5,
				life = left * 0.9,
				ease = "in",
			})
			if tier >= 2 then
				ArtKit.every(c, left - 0.03, 0.06, function()
					local tip = BladeKit.tip(blade)
					if tip then
						BladeKit.shed(look, tip, VolumeFX.dir(0.8) * 7, 1, false)
					end
				end)
			end
		end
		if tier >= 3 then
			onBlade(c, left)
		end
		if tier >= 4 then
			ArtKit.ring(c, {
				at = g.pos + g.normal * 0.25,
				up = g.normal,
				r0 = r * 1.5,
				r1 = 1.2,
				life = left,
				color = look.neon,
				height = 0.5,
				t0 = 0.25,
				ease = "in",
			})
			ArtKit.every(c, left - 0.03, 0.035, function()
				local p = ArtKit.inDisc(g.pos, r)
				VolumeFX.puff({
					at = p + UP * 0.2,
					vel = (g.pos - p) * 1.2 + UP * (5 + math.random() * 5),
					size = 0.4,
					toSize = 0.1,
					life = 0.5,
					colors = { WHITE, look.neon },
					alpha = { 0.1, 0.2, 1 },
					minor = true,
				})
			end)
		end
	end)
	if tier >= 4 then
		ArtKit.charge(c, { color = look.pal.mid, seconds = seconds, strength = 0.7 })
	end
end

-- ------------------------------------------------------------------ Z: Crescent Cut

-- A dash cut. The crescent rides the hips through the dash, sweeping across the front from the blade's side to the
-- other, and is thrown on off the end of it; the path it cut shows a beat after the blade has passed.
local function crescentCut(c: Ctx)
	local spec = c.spec
	local look, pal, tier = c.look, c.pal, c.tier
	local H = spec.hitAt
	local D = math.max(spec.activeFor, 0.12)
	local E = H + D
	local R = by(tier, 3.8, 4.6, 5.8, 7.4) -- the arc's radius (the crescent is 1.97 R from horn to horn)
	local thick = by(tier, 0.55, 0.7, 0.9, 1.25)
	local hang = by(tier, 0.34, 0.45, 0.6, 0.75) -- how long the thrown crescent lives
	local throw = by(tier, 2, 3, 4.5, 6.5) -- how far it flies on past the dash
	local stay = by(tier, 0.5, 1, 2.2, 2.8)
	local m = matter(look)

	local a0, a1 = cutWindow(c)
	trail(c, math.min(a0, H - 0.06), math.max(a1, E + 0.04))
	windup(c, H, R)

	local startAt: Vector3? = nil
	local arc: Part? = nil
	ArtKit.cue(c, H, function()
		local root = ArtKit.root(c)
		if not root or not ArtKit.seen(c, root.Position) then
			return
		end
		startAt = root.Position
		local fwd, right = ArtKit.basis(c)
		local side = bladeSide(c, right)
		local last = root.CFrame
		local function turn(e: number): number
			-- from behind the blade's side (115 degrees out) round to just past straight ahead, where it is let go
			return math.rad(-115 + 125 * outQuad(e / D)) * side
		end
		local held: CFrame? = nil
		local on = pivot(c, D + hang + 0.3, function(e)
			if e <= D or not held then
				local r = ArtKit.root(c)
				if r then
					last = r.CFrame
				end
				-- off the hips, tilted back 28 degrees so the camera behind sees its face, the far edge rising
				held = last
					* CFrame.new(0, -0.5, -1)
					* CFrame.Angles(math.rad(28), 0, 0)
					* CFrame.Angles(0, turn(math.min(e, D)), 0)
				return held
			end
			return held + fwd * (throw * outQuad((e - D) / hang))
		end)
		arc = on
		cut(c, on, R * 0.5, R * 1.12, thick, D + hang, D / (D + hang) + 0.12)

		-- the garnish riding the cut as a body of its own (Uncommon and up)
		if tier >= 2 then
			local ringed = look.garnish == "rings"
			local piece = if ringed then has("ak_torus", "fx_ring") else "fx_shard"
			local count = ArtKit.n(c, by(tier, 0, 6, 7, 9), root.Position, 3)
			for i = 1, count do
				local a = (i / (count + 1) - 0.5) * 2.2
				local s = if ringed then 1.1 else 0.55
				local at0 = Vector3.new(math.sin(a) * R * 0.55, 0.3, -math.cos(a) * R * 0.55)
				local at1 = Vector3.new(math.sin(a) * R * 1.2, 0.5, -math.cos(a) * R * 1.2)
				FX.mesh(piece, {
					follow = on,
					cf = CFrame.new(at0) * CFrame.Angles(a * 2, a, 1),
					toCF = CFrame.new(at1) * CFrame.Angles(a * 2 + 5, a + 3, 1),
					size = if ringed
						then Vector3.new(s, 0.2, s)
						else Vector3.new(s * 0.6, s * 2, s * 0.6),
					color = pal.mid,
					material = if ringed
						then Enum.Material.Metal
						elseif m == "ice" or m == "water" then GLASS
						else Enum.Material.SmoothPlastic,
					reflectance = if ringed then 0.45 else 0,
					t = 0,
					toT = 0.3,
					fadeAt = 0.9,
					life = D,
					ease = "expo",
				})
			end
		end

		-- the Rare's element rides the cut too: sea water held in the crescent's shape, falling when the cut lets go
		if tier >= 3 and m == "water" then
			WaterFX.body({
				path = function(e, u)
					local rr = R * (0.5 + 0.62 * outQuad(e / (D + 0.1))) * 0.96
					local a = (u - 0.5) * 2.5
					return on.CFrame:PointToWorldSpace(
						Vector3.new(math.sin(a) * rr, 0.1, -math.cos(a) * rr)
					)
				end,
				width = function(e)
					return thick * 1.15 * math.clamp(e / 0.07, 0.3, 1)
				end,
				life = D + hang * 0.55,
				color = sea(look),
				highlight = pal.core,
				t = 0.3,
				ripple = 0.8,
				fall = true,
				ignore = c.model,
				full = c.mine,
			})
		end

		-- through the dash: the ground's dust torn up behind, speed lines beside the body, the element flung off
		ArtKit.every(c, D, 0.03, function()
			local r = ArtKit.root(c)
			if not r then
				return
			end
			local g = ArtKit.ground(c, r.Position)
			if math.random() < 0.5 then
				ArtKit.sheet(c, g.pos + UP * 0.5, T.dustSoft, 1, dustOf(g), 0.45 + 0.1 * tier)
			end
			for _ = 1, ArtKit.n(c, by(tier, 1, 1, 2, 3), r.Position, 1) do
				local p = r.Position
					+ right * ((1.5 + math.random() * (1.6 + tier)) * (if math.random() < 0.5
						then -1
						else 1))
					+ UP * (math.random() * 4.5 - 2)
				local len = by(tier, 4, 5, 6.5, 8.5)
				local cf = ArtKit.along(p, -fwd)
				FX.mesh("streak", {
					cf = cf,
					toCF = cf - fwd * 3,
					size = Vector3.new(0.3, len, 0.3),
					color = pal.core,
					toColor = look.neon,
					t = 0.3,
					toT = 1,
					life = 0.17,
				})
			end
			if tier >= 3 then
				burst(c, arcPoints(on, R * 0.9, 2, 0.9), on.CFrame.LookVector, 0.5)
			end
			if tier >= 4 then
				WaterFX.rocks({
					at = g.pos + UP * 0.3,
					dir = UP + right * (math.random() - 0.5) * 1.6,
					speed = 20,
					count = 1,
					size = 0.6,
					spread = 0.4,
					color = g.color,
					material = if g.hit then g.material else nil,
					ignore = c.model,
					minor = true,
				})
			end
		end)
	end)

	-- the dash ends: the crescent leaves the blade and flies on, and the cut it made shows
	ArtKit.cue(c, E, function()
		local root = ArtKit.root(c)
		local on = arc
		if not root or not on or not ArtKit.seen(c, root.Position) then
			return
		end
		local fwd, right = ArtKit.basis(c)
		local endAt = root.Position
		local from = startAt or endAt - fwd * spec.dashStuds
		local front = on.CFrame:PointToWorldSpace(Vector3.new(0, 0, -R))
		local g = ArtKit.ground(c, endAt + fwd * 2)
		local bulge = on.CFrame.LookVector
		local hip = Vector3.new(0, -0.5, 0)

		ArtKit.flare(c, front, by(tier, 1.5, 1.9, 2.4, 3.2), pal.mid, 0.22)
		ArtKit.groundWave(c, g, by(tier, 3, 3.6, 4.4, 5.5), dustOf(g), 0.3, nil, 0.4 + 0.07 * tier)
		line(
			from:Lerp(endAt, 0.5) + hip,
			endAt + hip,
			by(tier, 0.3, 0.36, 0.45, 0.6),
			look.neon,
			by(tier, 0.24, 0.32, 0.42, 0.55),
			true
		)
		BladeKit.shed(look, front, bulge * 20, ArtKit.n(c, 3 + 2 * tier, front, 2), true)
		ArtKit.punch(c, front, PUNCH[math.clamp(tier, 1, 4)], pal.mid)

		if tier >= 2 then
			-- a ring standing across the cut, the garnish thrown off the arc, a scar left along the path
			ArtKit.ring(c, {
				at = front,
				up = fwd,
				r0 = 1,
				r1 = R * 1.15,
				life = 0.36,
				color = look.neon,
				height = 0.55,
			})
			garland(c, arcPoints(on, R, ArtKit.n(c, 7, front, 3), 1.15), bulge + UP * 0.5, 20)
			local mid = (from + endAt) / 2
			local gm = ArtKit.ground(c, mid)
			FX.mesh("decal", {
				tex = "scorch",
				cf = CFrame.lookAt(gm.pos + gm.normal * 0.04, gm.pos + gm.normal * 0.04 + fwd),
				size = Vector3.new(1.3 + 0.3 * tier, 0.05, (endAt - from).Magnitude + 3),
				color = Color3.fromRGB(34, 28, 24),
				t = 0.3,
				toT = 1,
				fadeAt = 0.6,
				life = stay + 0.4,
			})
		end
		if tier >= 3 then
			-- the element bursts off the whole crescent and lands ahead; the path stays marked by it
			burst(c, arcPoints(on, R, 7, 1.2), bulge + UP * 0.35, 1.2)
			settle(c, g, by(tier, 0, 0, 5, 7), stay)
			if m == "water" then
				local steps = 4
				for i = 0, steps do
					local p = from:Lerp(endAt, i / steps)
					local gp = ArtKit.ground(c, p)
					WaterFX.wet(gp.pos, gp.normal, 4.5, stay + 1.5)
				end
			end
		end
		if tier >= 4 then
			-- a shockwave off the release, the ground thrown up along the cut, and the cut opening again behind
			ArtKit.ring(c, {
				at = front,
				up = fwd,
				r0 = 1.5,
				r1 = R * 1.7,
				life = 0.5,
				color = pal.mid,
				toColor = look.neon,
				height = 0.8,
			})
			ArtKit.ring(c, {
				at = g.pos + g.normal * 0.3,
				up = g.normal,
				r0 = 2,
				r1 = R * 1.9,
				life = 0.55,
				color = look.neon,
				height = 0.6,
			})
			ArtKit.light(front, pal.mid, 28, 3, 0.4)
			local n = 5
			for i = 1, n do
				-- (the camera behind sits over the path: the echoes run from its last quarter on past the end)
				local p = from:Lerp(endAt, 0.75 + 0.75 * (i - 0.5) / n)
				local gp = ArtKit.ground(c, p)
				local delay = 0.1 + 0.045 * i
				FX.after(delay, function()
					-- an echo of the cut standing up out of its own scar, face-on to the camera behind
					local s = 2.6 + 0.35 * i
					local z, size = moonFit("ak_slash", s, 0.55)
					local cf = CFrame.fromMatrix(gp.pos + UP * (z + 0.2), right, -fwd, -UP)
					FX.mesh(has("ak_slash", "crescent"), {
						cf = cf,
						toCF = cf + UP * 2.2,
						size = size * 0.4,
						toSize = size,
						color = pal.mid,
						toColor = look.neon,
						t = 0,
						toT = 1,
						fadeAt = 0.4,
						life = 0.34,
						ease = "expo",
					})
					WaterFX.rocks({
						at = gp.pos + UP * 0.3,
						dir = UP,
						speed = 24,
						count = ArtKit.n(c, 3, gp.pos, 1),
						size = 0.7,
						spread = 0.6,
						color = gp.color,
						material = if gp.hit then gp.material else nil,
						ignore = c.model,
					})
				end)
			end
			local gs = ArtKit.ground(c, (from + endAt) / 2)
			line(
				Vector3.new(from.X, gs.pos.Y + 0.15, from.Z),
				Vector3.new(endAt.X, gs.pos.Y + 0.15, endAt.Z) + fwd * 2,
				0.55,
				look.neon,
				stay * 0.7,
				true
			)
		end
	end)
end

-- ------------------------------------------------------------------ X: Rising Arc

-- A launcher. The moon stands up across the front: it sweeps from low on the blade's side up over the top as it
-- grows, then goes on rising, and the ground's dust and stones lift after it (the target goes with them).
local function risingArc(c: Ctx)
	local spec = c.spec
	local look, pal, tier = c.look, c.pal, c.tier
	local H = spec.hitAt
	local R = by(tier, 3.9, 4.8, 6.2, 8.2)
	local thick = by(tier, 0.6, 0.75, 0.95, 1.3)
	local sweep = 0.12
	local hang = by(tier, 0.42, 0.55, 0.75, 0.95)
	local rise = by(tier, 2, 3, 4.5, 6.5)
	local stay = by(tier, 0.5, 1, 2.2, 2.8)
	local reach = math.max(spec.range, 4)
	local m = matter(look)

	local a0, a1 = cutWindow(c)
	trail(c, math.min(a0, H - 0.07), math.max(a1, H + 0.1))
	windup(c, H, R)

	-- the ground ahead gives first: dust drawn back along the cut's line toward the blade
	ArtKit.cue(c, math.max(0.03, H - 0.18), function()
		local root = ArtKit.root(c)
		if not root or not ArtKit.seen(c, root.Position) then
			return
		end
		local fwd = ArtKit.basis(c)
		for i = 1, 3 do
			local g = ArtKit.ground(c, root.Position + fwd * (reach * i / 3))
			ArtKit.sheet(c, g.pos + UP * 0.4, T.dustSoft, 1, dustOf(g), 0.4 + 0.08 * tier)
			if tier >= 4 then
				FX.mesh("rock_a", {
					cf = CFrame.new(g.pos) * CFrame.Angles(i, i * 2, 0),
					toCF = CFrame.new(g.pos + UP * (1 + 0.5 * i))
						* CFrame.Angles(i + 1, i * 2 + 1, 0.5),
					size = Vector3.one * 0.8,
					color = g.color,
					material = g.material,
					t = 0,
					toT = 0,
					life = math.min(0.18, H),
					ease = "out",
				})
			end
		end
	end)

	ArtKit.cue(c, H, function()
		local root = ArtKit.root(c)
		if not root or not ArtKit.seen(c, root.Position) then
			return
		end
		local fwd, right = ArtKit.basis(c)
		local side = bladeSide(c, right)
		local origin = root.Position
		-- the arc's plane stands across the view, turned 30 degrees so its face shows from behind and its far horn
		-- reaches down the cut's line
		local h = (right * math.cos(math.rad(30)) + fwd * (math.sin(math.rad(30)) * side)).Unit
			* side
		local normal = unit(h:Cross(UP) * side, -fwd)
		local from = origin + fwd * 2 - UP * 1
		local to = origin + fwd * (reach * 0.5) + UP * (1.5 + R * 0.25)
		local g = ArtKit.ground(c, origin + fwd * (reach * 0.5))
		local top = to + UP * R

		local on = pivot(c, sweep + hang + 0.3, function(e)
			local k = outQuad(e / sweep)
			-- the bulge turns from low on the blade's side, up over the top, a little past it
			local a = math.rad(-20 + 125 * k)
			local belly = h * math.cos(a) + UP * math.sin(a)
			local at = from:Lerp(to, k)
			if e > sweep then
				at += UP * (rise * outQuad((e - sweep) / hang))
			end
			return CFrame.fromMatrix(at, normal:Cross(-belly), normal, -belly)
		end)
		cut(c, on, R * 0.45, R * 1.1, thick, sweep + hang, sweep / (sweep + hang) + 0.2)

		-- the ground lifts along the cut: dust climbing after the moon in steps, real stones thrown up with it
		local dust = dustOf(g)
		local line0 = origin + fwd * 1.5
		local spots: { Vector3 } = {}
		for i = 0, 3 do
			local gp = ArtKit.ground(c, line0 + fwd * ((reach - 1.5) * i / 3))
			table.insert(spots, gp.pos + UP * 0.4)
		end
		for step = 0, by(tier, 1, 2, 2, 3) do
			FX.after(step * 0.05, function()
				for _, p in spots do
					ArtKit.sheet(
						c,
						p + UP * (step * (1.3 + 0.25 * tier)),
						T.dustSoft,
						1,
						dust,
						0.55 + 0.1 * tier
					)
				end
			end)
		end
		WaterFX.rocks({
			at = spots,
			dir = UP,
			speed = by(tier, 22, 26, 31, 38),
			count = ArtKit.n(c, by(tier, 4, 6, 9, 14), g.pos, 2),
			size = by(tier, 0.5, 0.6, 0.7, 0.9),
			spread = 0.3,
			color = g.color,
			material = if g.hit then g.material else nil,
			ignore = c.model,
		})

		ArtKit.flare(c, to, by(tier, 1.6, 2, 2.6, 3.4), pal.mid, 0.22)
		ArtKit.ring(c, {
			at = g.pos + g.normal * 0.3,
			up = g.normal,
			r0 = 1,
			r1 = by(tier, 4, 5, 6.5, 9),
			life = 0.4,
			color = look.neon,
			height = 0.5,
		})
		BladeKit.shed(look, to, (UP + h * 0.4) * 22, ArtKit.n(c, 3 + 2 * tier, to, 2), true)
		ArtKit.punch(c, to, PUNCH[math.clamp(tier, 1, 4)], pal.mid)

		if tier >= 2 then
			-- the garnish thrown up off the arc, a scar down the cut's line
			FX.after(sweep, function()
				garland(c, arcPoints(on, R, ArtKit.n(c, 7, to, 3), 1.15), UP + fwd * 0.3, 24)
			end)
			FX.mesh("decal", {
				tex = "scorch",
				cf = CFrame.lookAt(g.pos + g.normal * 0.04, g.pos + g.normal * 0.04 + fwd),
				size = Vector3.new(1.3 + 0.3 * tier, 0.05, reach + 2),
				color = Color3.fromRGB(34, 28, 24),
				t = 0.3,
				toT = 1,
				fadeAt = 0.6,
				life = stay + 0.4,
			})
		end
		if tier >= 3 then
			-- the element goes up with the moon and comes down where the cut was
			if m == "water" then
				WaterFX.body({
					path = function(e, u)
						local rr = R * (0.45 + 0.65 * outQuad(e / sweep)) * 0.95
						local a = (u - 0.5) * 2.5
						return on.CFrame:PointToWorldSpace(
							Vector3.new(math.sin(a) * rr, 0.1, -math.cos(a) * rr)
						)
					end,
					width = function(e)
						return thick * 1.2 * math.clamp(e / 0.06, 0.3, 1)
					end,
					life = sweep + hang * 0.5,
					color = sea(look),
					highlight = pal.core,
					t = 0.3,
					ripple = 0.8,
					fall = true,
					ignore = c.model,
					full = c.mine,
				})
			end
			FX.after(sweep * 0.6, function()
				burst(c, arcPoints(on, R, 7, 1.2), UP + fwd * 0.25, 1.2)
			end)
			settle(c, g, by(tier, 0, 0, 5, 7), stay)
			-- an updraft ring climbing after the moon
			ArtKit.ring(c, {
				at = g.pos + UP * 2,
				up = UP,
				r0 = R * 0.7,
				r1 = R * 0.35,
				life = 0.5,
				color = look.neon,
				height = 0.6,
				t0 = 0.3,
				delay = 0.05,
			})
		end
		if tier >= 4 then
			-- a shockwave off the launch, the ground split down the cut, the split burning with the blade's light
			ArtKit.ring(c, {
				at = g.pos + g.normal * 0.4,
				up = g.normal,
				r0 = 2,
				r1 = R * 1.9,
				life = 0.55,
				color = pal.mid,
				toColor = look.neon,
				height = 0.8,
			})
			ArtKit.ring(c, {
				at = to,
				up = normal,
				r0 = 1.5,
				r1 = R * 1.6,
				life = 0.5,
				color = look.neon,
				height = 0.6,
				delay = 0.05,
			})
			ArtKit.light(top, pal.mid, 30, 3, 0.45)
			local scar0 = Vector3.new(origin.X, g.pos.Y + 0.15, origin.Z) + fwd * 1
			line(scar0, scar0 + fwd * (reach + 2), 0.6, look.neon, stay * 0.7, true)
			for i = 1, 4 do
				local gp = ArtKit.ground(c, origin + fwd * (1 + (reach + 1) * i / 4))
				FX.after(0.03 * i, function()
					FX.craterRocks(gp, 1.3, ArtKit.n(c, 4, gp.pos, 2), 1.1, stay * 0.6)
				end)
			end
			-- moonlight left hanging where the arc rose
			ArtKit.every(c, 0.5, 0.05, function()
				VolumeFX.puff({
					at = to
						+ h * ((math.random() - 0.5) * R * 1.6)
						+ UP * (math.random() * (R + rise)),
					vel = Vector3.new(0, 1.5, 0),
					size = 0.45,
					toSize = 0.1,
					life = 1.2 + math.random() * 0.8,
					colors = { WHITE, look.neon, look.neon },
					alpha = { 0, 0.15, 1 },
					minor = true,
				})
			end)
		end
	end)
end

-- ------------------------------------------------------------------ the hit on the victim

-- A skill's hit on the victim's body, in the attacker's blade's look and size: Crescent Cut carves a flat crescent
-- through it, Rising Arc stands one up through it and lifts the dust under its feet. spec is nil on the victim's
-- and onlookers' screens (they draw the flat one).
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
	if FX.detail(at, full) <= 0 then
		return
	end
	local look = BladeKit.look(item)
	local tier = BladeKit.tier(item)
	local pal = look.pal
	local rising = type(spec) == "table" and spec.id == "rising_arc"
	local cam = workspace.CurrentCamera
	local toCam = if cam then unit(cam.CFrame.Position - at, Vector3.zAxis) else Vector3.zAxis
	local r = by(tier, 1.9, 2.4, 3.1, 4.2)
	local thick = by(tier, 0.5, 0.6, 0.75, 1)
	local prev = FX.others
	FX.others = not full
	-- the crescent through the body: face-on to this screen, flat for the dash cut, stood up for the launcher
	local side = unit(toCam:Cross(UP), Vector3.xAxis)
	local belly = if rising then (UP + side * 0.25).Unit else (side + UP * 0.2).Unit
	local n = toCam
	local flatBelly = belly - n * n:Dot(belly)
	if flatBelly.Magnitude > 1e-3 then
		local b = flatBelly.Unit
		local z0, s0 = moonFit("ak_slash", r * 0.5, thick)
		local z1, s1 = moonFit("ak_slash", r, thick)
		local x = n:Cross(-b)
		-- the arc passes through the body: its centre sits behind the bulge
		local c0 = CFrame.fromMatrix(at - b * (r * 0.5) + b * z0, x, n, -b)
		local c1 = CFrame.fromMatrix(at - b * (r * 0.75) + b * z1, x, n, -b)
		FX.mesh(has("ak_slash", "crescent"), {
			cf = c0,
			toCF = if rising then c1 + UP * (1 + 0.4 * tier) else c1,
			size = s0,
			toSize = s1,
			color = pal.core,
			toColor = look.neon,
			t = 0,
			toT = 1,
			fadeAt = 0.45,
			life = 0.26 + 0.05 * tier,
			ease = "expo",
		})
		if tier >= 4 then
			FX.mesh(has("ak_slash", "crescent"), {
				cf = c0,
				toCF = if rising then c1 + UP * 3.4 else c1,
				size = s0 * 1.2,
				toSize = s1 * 1.35,
				color = look.neon,
				t = 0.45,
				toT = 1,
				fadeAt = 0.4,
				life = 0.5,
				delay = 0.07,
				ease = "expo",
			})
		end
	end
	local s = by(tier, 1.8, 2.3, 3, 4.2)
	FX.mesh("ball", {
		cf = CFrame.new(at),
		size = Vector3.one * s * 0.4,
		toSize = Vector3.one * s,
		color = WHITE,
		toColor = look.neon,
		t = 0,
		toT = 1,
		fadeAt = 0.3,
		life = 0.2,
		ease = "expo",
	})
	local m = matter(look)
	local out = if rising then UP else (toCam * 0.4 + UP * 0.6).Unit
	if tier >= 3 then
		if m == "water" then
			WaterFX.crown(at, toCam, s * 0.9, sea(look), 1.2, 9)
			WaterFX.drops({
				at = at,
				dir = out,
				speed = 20,
				count = FX.count(10, FX.detail(at, full), 3),
				size = 0.5,
				spread = 0.7,
				color = sea(look),
				ignore = victim,
			})
		elseif m == "ice" then
			WaterFX.chunks({
				at = at,
				dir = out,
				speed = 20,
				count = FX.count(8, FX.detail(at, full), 3),
				size = 0.55,
				color = pal.mid,
				ignore = victim,
				rest = 1.2,
			})
		else
			for _ = 1, FX.count(8, FX.detail(at, full), 3) do
				VolumeFX.puff({
					at = at,
					vel = (out + VolumeFX.dir(0.2)) * 9,
					size = 0.5,
					toSize = 0.1,
					life = 0.8 + math.random() * 0.5,
					colors = { WHITE, look.neon, look.neon },
					alpha = { 0, 0.1, 1 },
					drag = 2.5,
				})
			end
		end
	end
	if rising then
		-- the dust under the feet goes up with the body
		local root = FX.rootOf(victim)
		local g = FX.ground(at, victim)
		local dust = dustOf(g)
		for step = 0, by(tier, 1, 2, 3, 4) do
			FX.after(step * 0.06, function()
				local p = if root and root.Parent then root.Position else at
				FX.emit(
					CFrame.new(Vector3.new(p.X, math.max(g.pos.Y + 0.5, p.Y - 2.5), p.Z)),
					T.dustSoft,
					{ count = 1, color = dust, scale = 0.8 + 0.2 * tier }
				)
			end)
		end
		WaterFX.rocks({
			at = g.pos + UP * 0.3,
			dir = UP,
			speed = 20 + 3 * tier,
			count = FX.count(2 + 2 * tier, FX.detail(at, full), 2),
			size = 0.55,
			spread = 0.35,
			color = g.color,
			material = if g.hit then g.material else nil,
			ignore = victim,
		})
	end
	if tier >= 2 then
		local piece = has("ak_torus", "ring")
		FX.mesh(piece, {
			cf = ArtKit.along(at, toCam),
			size = Vector3.new(1, 0.4, 1),
			toSize = Vector3.new(s * 2.2, 0.15, s * 2.2),
			color = look.neon,
			t = 0.1,
			toT = 1,
			fadeAt = 0.35,
			life = 0.3,
			ease = "expo",
		})
	end
	FX.others = prev
end

-- ------------------------------------------------------------------ the module

local function cast(c: Ctx)
	local id = c.spec.id
	if id == "crescent_cut" then
		crescentCut(c)
	elseif id == "rising_arc" then
		risingArc(c)
	else
		-- a saber move added later: the blade still trails through its cut until it gets its own effect
		local a, b = cutWindow(c)
		trail(c, a, b)
	end
end

return {
	cast = cast,
	hit = hit,
}
