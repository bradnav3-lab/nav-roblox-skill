--!strict
-- The thrown class (the styles and ranged overhaul, 2026-11-11; docs/STYLES_RANGED_OVERHAUL.md section 3,
-- docs/ranged/thrown.md): the Slingshot, the Throwing Knives, the Boomerang, the Chakram and any thrown weapon added
-- later. Every weapon has its own release, its own flying body and its own landing and hit; the class's Z (Rapid
-- Volley, three shots) and X (Bouncing Shot, two ricochets) are the same moves for all of them, drawn in the
-- weapon's release, shot and garnish and sized by its rarity (c.tier).
--
-- What flies (look.shot):
--   stone      a round stone tumbling, a pale streak behind it; it cracks into chips where it lands
--   knife      the held knife itself, spinning end over end with a ribbon swept by its two ends; it sticks where it
--              lands, quivers and stays a moment (in a body too)
--   boomerang  the held boomerang, spinning flat and tipped back, swinging out wide of the line and back in (the
--              server's line is straight: the curve is drawn on the body only); it knocks, rebounds and drops
--   chakram    the held ring, spinning flat with a precessing wobble inside a gold shimmer; it bites into what it
--              hits standing on its edge, sings, then tips over and drops
--   anything else: a bright ball in the weapon's colour, so a weapon added later flies as something
--
-- The class's shape language is the spin and the line: thin straight lines of displaced air down the shot's path,
-- and rings across it (a ring seen end-on from the camera behind is the one shape that reads there). Nothing here is
-- shared with another class, a blade or an Art. The server flies every shot in a straight line and nothing returns to
-- the hand.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Client = script.Parent.Parent
local ArtKit = require(Client.ArtKit)
local FX = require(Client.FX)
local RangedKit = require(Client.RangedKit)
local T = require(Client.FXTemplates)
local VolumeFX = require(Client.VolumeFX)
local WaterFX = require(Client.WaterFX)

type Ctx = RangedKit.Ctx
type Flight = RangedKit.Flight
type Look = RangedKit.Look

local WHITE = Color3.new(1, 1, 1)
local UP = Vector3.yAxis
local NEON = Enum.Material.Neon
local GLASS = Enum.Material.Glass
local TAU = math.pi * 2
local STONE = Color3.fromRGB(150, 128, 100)
local GRAVITY = 120 -- a dropped body's fall (studs/s^2)

local by = RangedKit.by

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

local function torus(): string
	return if ArtKit.has("ak_torus") then "ak_torus" else "ring"
end

-- Someone else's effect drawn at the opacity setting (what FX.mesh does for its own pieces).
local function faded(others: boolean, t: number): number
	return if others then t + (1 - t) * (1 - FX.settings.otherOpacity) else t
end

local NOBODY = Instance.new("Model") -- the caster when there is none (a flight, a hit)

local function ctxOf(mine: boolean, p: Vector3, look: Look): ArtKit.Ctx
	return {
		model = NOBODY,
		spec = {} :: any,
		dir = Vector3.new(0, 0, -1),
		point = p,
		late = 0,
		mine = mine,
		pal = look.pal,
	}
end

-- A line of displaced air: it opens along its length in a blink and thins away (the class's line).
local function streak(
	at: Vector3, -- its middle
	along: Vector3,
	len: number,
	w: number,
	hot: Color3,
	cool: Color3,
	life: number,
	delay: number?
)
	local cf = ArtKit.along(at, along)
	FX.mesh("orb", {
		cf = cf,
		size = Vector3.new(w, len * 0.3, w),
		toSize = Vector3.new(w * 0.45, len, w * 0.45),
		color = hot,
		toColor = cool,
		t = 0.1,
		toT = 1,
		fadeAt = 0.3,
		life = life,
		delay = delay,
		ease = "expo",
	})
end

-- The weapon's garnish thrown as real pieces: stone chips, steel sparks, wood splinters, thin gold rings; a weapon
-- with any other garnish throws bright chips of its own colour.
local function shed(
	look: Look,
	mine: boolean,
	at: Vector3,
	dir: Vector3,
	speed: number,
	count: number,
	size: number,
	minor: boolean?
)
	local n = FX.count(count, FX.detail(at, mine), 1)
	if n <= 0 then
		return
	end
	local g: string = look.garnish
	if g == "grit" then
		WaterFX.rocks({
			at = at,
			dir = dir,
			speed = speed,
			count = n,
			size = size,
			spread = 0.6,
			color = STONE,
			rest = 1.1,
			minor = minor,
		})
	elseif g == "wood" then
		WaterFX.chunks({
			at = at,
			dir = dir,
			speed = speed,
			count = n,
			size = size * 1.3,
			spread = 0.7,
			color = look.pal.edge:Lerp(look.pal.mid, 0.4),
			material = Enum.Material.Wood,
			solid = true,
			grav = 150,
			rest = 1,
			minor = minor,
		})
	elseif g == "ring" then
		for _ = 1, math.min(n, 4) do
			local d = norm(dir + VolumeFX.dir(0.1) * 0.8, UP)
			local cf = ArtKit.along(at, d)
			FX.mesh(torus(), {
				cf = cf,
				toCF = cf + d * speed * 0.2,
				size = Vector3.new(size * 1.6, 0.14, size * 1.6),
				toSize = Vector3.new(size * 4.5, 0.05, size * 4.5),
				color = look.pal.mid,
				toColor = look.neon,
				t = 0.1,
				toT = 1,
				fadeAt = 0.3,
				life = 0.28 + math.random() * 0.14,
				ease = "out",
			})
		end
	else
		local steel = g == "steel"
		WaterFX.chunks({
			at = at,
			dir = dir,
			speed = speed * 1.4,
			count = n,
			size = size * (if steel then 0.55 else 0.7),
			spread = 0.7,
			color = if steel then look.pal.core else look.neon,
			material = NEON,
			grav = 110,
			rest = 0.12,
			minor = minor,
		})
	end
end

-- A mark left on the ground for a moment (Uncommon and up).
local function mark(c: ArtKit.Ctx, g: FX.Ground, r: number, life: number)
	if not g.hit or not ArtKit.seen(c, g.pos) then
		return
	end
	FX.mesh("decal", {
		tex = "crack",
		cf = FX.onGround(g, math.random() * TAU),
		size = Vector3.new(r * 2, 0.05, r * 2),
		color = g.color:Lerp(Color3.new(0, 0, 0), 0.6),
		t = 0.25,
		toT = 1,
		fadeAt = 0.6,
		life = life,
	})
end

-- ------------------------------------------------------------------ the held weapon

-- The held weapon's own mesh, when it really is this weapon's (a weapon without a model of its own holds its
-- class's stand-in: that must not fly as it).
local function heldMesh(owner: Instance?, item: string): MeshPart?
	local held = if owner then owner:FindFirstChild("EB_Weapon") else nil
	if not held or held:GetAttribute("EB_Placeholder") then
		return nil
	end
	local m = held:FindFirstChild("Weapon_" .. item)
	return if m and m:IsA("MeshPart") then m else nil
end

-- One loose copy of each weapon's mesh seen so far (a hit draws a knife stuck in without knowing who threw it).
local templates: { [string]: MeshPart } = {}

local function loosen(p: BasePart)
	p:ClearAllChildren()
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Massless = true
	p.LocalTransparencyModifier = 0
end

local function template(owner: Instance?, item: string): MeshPart?
	local have = templates[item]
	if have then
		return have
	end
	local src = heldMesh(owner, item)
	if not src then
		return nil
	end
	local copy = src:Clone()
	loosen(copy)
	copy.Transparency = 0
	templates[item] = copy
	return copy
end

-- The held weapon leaves the hand on the release and is back a moment later (the next one drawn): what flies is
-- what was held. This client only; the server never touches the held weapon's Transparency.
local hiding: { [BasePart]: number } = {}
local shown: { [BasePart]: number } = {} -- each hidden weapon's own Transparency, put back as it was

local function vanish(c: Ctx, seconds: number)
	local held = c.held
	if not held or not held.Parent then
		return
	end
	for _, ch in held:GetChildren() do
		if ch:IsA("MeshPart") then
			local token = (hiding[ch] or 0) + 1
			hiding[ch] = token
			if shown[ch] == nil then
				shown[ch] = ch.Transparency
			end
			ch.Transparency = 1
			FX.after(seconds, function()
				if hiding[ch] == token then
					local was = shown[ch] or 0
					hiding[ch] = nil
					shown[ch] = nil
					if ch.Parent then
						ch.Transparency = was
					end
				end
			end)
		end
	end
end

-- ------------------------------------------------------------------ the releases (one per weapon)

-- The shot leaving: each weapon's own. `power` 1 is a regular shot.
local function release(c: Ctx, power: number)
	if not ArtKit.root(c) then
		return
	end
	local from = RangedKit.muzzle(c)
	if not ArtKit.seen(c, from) then
		return
	end
	local to = RangedKit.origin(c)
	local dir = c.dir
	local fwd, right = ArtKit.basis(c)
	local look, tier, pal = c.look, c.tier, c.pal
	local s = by(tier, 1, 1.15, 1.3, 1.5, 1.7) * power
	local shot: string = look.shot
	if shot == "stone" then
		-- the band snaps: its two halves whip forward off the fork, a pop of air across the line, grit off the pouch
		for sgn = -1, 1, 2 do
			local a = from + right * 0.22 * sgn
			local cf = ArtKit.along(a + dir * 0.7, dir)
			FX.mesh("orb", {
				cf = cf,
				toCF = cf + dir * 1.3 * s,
				size = Vector3.new(0.16, 1.9 * s, 0.16),
				toSize = Vector3.new(0.06, 0.4, 0.06),
				color = WHITE,
				toColor = pal.mid,
				t = 0,
				toT = 1,
				fadeAt = 0.4,
				life = 0.11,
				ease = "out",
			})
		end
		ArtKit.ring(c, {
			at = from + dir * 0.7,
			up = dir,
			r0 = 0.25,
			r1 = 1.5 * s,
			life = 0.2,
			color = pal.mid,
			material = GLASS,
			height = 0.3,
			t0 = 0.25,
		})
		streak(to + dir * 2.6 * s, dir, 5 * s, 0.26 * s, WHITE, pal.mid, 0.13)
		shed(look, c.mine, from, -dir + UP * 0.7, 9, 2, 0.22, true)
	elseif shot == "knife" then
		-- a flick: one hard thin line off the fingers, a glint where it left, a spark or two
		local line = (to + dir * 3.2 * s) - from
		streak(from + line * 0.5, line, line.Magnitude + 2 * s, 0.24 * s, WHITE, pal.mid, 0.15)
		FX.mesh("ball", {
			cf = CFrame.new(from),
			size = Vector3.one * 0.3,
			toSize = Vector3.one * 1.3 * s,
			color = WHITE,
			toColor = pal.mid,
			t = 0,
			toT = 1,
			fadeAt = 0.3,
			life = 0.12,
			ease = "expo",
		})
		shed(look, c.mine, from, dir + UP * 0.3, 14, 3, 0.3, true)
	elseif shot == "boomerang" then
		-- a whirl: the air the spinning wood drags round (thin pale rings, tipped the way it was slung), a line of
		-- it down the throw, and chips
		local air = pal.core:Lerp(pal.mid, 0.35)
		ArtKit.ring(c, {
			at = from,
			up = norm(UP * 0.8 + right * 0.5 - fwd * 0.3, UP),
			r0 = 0.6,
			r1 = 2.2 * s,
			life = 0.26,
			color = air,
			material = GLASS,
			height = 0.26,
			t0 = 0.45,
			spin = 14,
		})
		ArtKit.ring(c, {
			at = to + dir * 1.2,
			up = norm(dir + UP * 0.35, dir),
			r0 = 0.4,
			r1 = 1.7 * s,
			life = 0.22,
			color = air,
			material = GLASS,
			height = 0.22,
			t0 = 0.5,
			delay = 0.04,
			spin = -18,
		})
		streak(to + dir * 2 * s, dir, 4 * s, 0.3 * s, WHITE, air, 0.14)
		shed(look, c.mine, from, dir + UP * 0.6, 10, 4, 0.28, true)
	elseif shot == "chakram" then
		-- gold rings of light sung off the steel: two across the line, one flat off the hand, and a gleam down it
		ArtKit.ring(c, {
			at = to,
			up = dir,
			r0 = 0.4,
			r1 = 2.2 * s,
			life = 0.24,
			color = pal.core,
			toColor = look.neon,
			height = 0.22,
		})
		ArtKit.ring(c, {
			at = to + dir * 2.6,
			up = dir,
			r0 = 0.3,
			r1 = 1.5 * s,
			life = 0.22,
			color = pal.mid,
			toColor = look.neon,
			height = 0.18,
			delay = 0.05,
		})
		ArtKit.ring(c, {
			at = from,
			up = norm(UP + right * 0.4, UP),
			r0 = 0.5,
			r1 = 1.9 * s,
			life = 0.2,
			color = look.neon,
			height = 0.16,
			spin = 20,
		})
		streak(from + dir * 2.2 * s, dir, 4.4 * s, 0.2 * s, pal.core, look.neon, 0.16)
		shed(look, c.mine, to, dir, 12, 2, 0.4, true)
	else
		-- a weapon added later: a ring across its line and a flare in its own colour
		ArtKit.ring(c, {
			at = to,
			up = dir,
			r0 = 0.4,
			r1 = 2 * s,
			life = 0.24,
			color = pal.core,
			toColor = look.neon,
			height = 0.25,
		})
		ArtKit.flare(c, from, 1.6 * s, look.neon, 0.18)
		shed(look, c.mine, from, dir + UP * 0.4, 12, 3, 0.3, true)
	end
	-- Rare and up: the weapon's element bursts on the release
	if tier >= 3 then
		ArtKit.flare(c, to + dir * 3, 1.5 * s, look.neon, 0.2)
		for _ = 1, ArtKit.n(c, 4, to, 2) do
			VolumeFX.puff({
				at = to,
				vel = (dir + VolumeFX.dir(0.3) * 0.6) * 14,
				size = 0.7 * s,
				toSize = 0.2,
				life = 0.5 + math.random() * 0.3,
				colors = { pal.core, look.neon },
				alpha = { 0.2, 1 },
				drag = 3,
				minor = true,
			})
		end
	end
	if tier >= 4 then
		ArtKit.ring(c, {
			at = to + dir * 1.5,
			up = dir,
			r0 = 0.8,
			r1 = 4.5 * s,
			life = 0.34,
			color = WHITE,
			toColor = look.neon,
			height = 0.5,
			fat = true,
		})
	end
	if shot ~= "stone" then
		vanish(c, 0.26)
	end
end

-- ------------------------------------------------------------------ the skills

-- Anticipation: dust under the stance, a ring drawn in onto the weapon hand, a glint that grows on it; Uncommon
-- sheds the garnish while it winds up; Rare and up charge the body.
local function gather(c: Ctx, seconds: number, power: number)
	local look, tier = c.look, c.tier
	ArtKit.cue(c, 0.03, function()
		local root = ArtKit.root(c)
		if not root or not ArtKit.seen(c, root.Position) then
			return
		end
		local left = math.max(0.08, seconds - math.max(c.late, 0.03))
		local g = ArtKit.ground(c, root.Position)
		ArtKit.sheet(c, g.pos + UP * 0.4, T.dustSoft, 1, soil(g), 0.5 + 0.1 * tier)
		local hand = ArtKit.part(c, "LeftHand")
		if hand then
			local r = by(tier, 2.2, 2.6, 3.1, 3.7, 4.2) * power
			-- (wood drags air, it does not glow: its rings are pale glass; a brown Neon ring reads as an orange hoop)
			local wood = look.garnish == "wood"
			FX.mesh(torus(), {
				follow = hand,
				cf = CFrame.Angles(0.5, 0, 0.3),
				size = Vector3.new(r * 2, 0.3, r * 2),
				toSize = Vector3.new(0.9, 0.12, 0.9),
				color = if wood then look.pal.core:Lerp(look.pal.mid, 0.35) else look.neon,
				material = if wood then GLASS else NEON,
				t = 0.75,
				toT = 0.1,
				life = left,
				ease = "in",
				spin = 12,
			})
			if tier >= 2 then
				FX.mesh(torus(), {
					follow = hand,
					cf = CFrame.Angles(-0.6, 0, -0.5),
					size = Vector3.new(r * 2.6, 0.24, r * 2.6),
					toSize = Vector3.new(1.2, 0.1, 1.2),
					color = if wood then look.pal.core else look.pal.mid,
					toColor = if wood then look.pal.core:Lerp(look.pal.mid, 0.35) else look.neon,
					material = if wood then GLASS else NEON,
					t = 0.8,
					toT = 0.2,
					life = left,
					ease = "in",
					spin = -16,
				})
			end
			FX.mesh("ball", {
				follow = hand,
				cf = CFrame.new(0, -0.5, 0),
				size = Vector3.one * 0.2,
				toSize = Vector3.one * (0.7 + 0.12 * tier) * power,
				color = WHITE,
				toColor = look.pal.mid,
				t = 0.3,
				toT = 0.05,
				life = left,
				ease = "in",
			})
		end
		if tier >= 2 then
			ArtKit.every(c, left - 0.03, 0.09, function()
				shed(look, c.mine, RangedKit.muzzle(c), VolumeFX.dir(0.7), 6, 1, 0.22, true)
			end)
		end
	end)
	if tier >= 3 then
		ArtKit.charge(
			c,
			{ color = look.pal.mid, seconds = seconds, strength = by(tier, 0, 0, 0.4, 0.7, 0.85) }
		)
	end
end

-- Aftermath: the dust settles and the garnish comes down; a rarer weapon's light hangs in the air a while.
local function settle(c: Ctx, at: number, stay: number)
	local look, tier = c.look, c.tier
	ArtKit.cue(c, at, function()
		local root = ArtKit.root(c)
		if not root or not ArtKit.seen(c, root.Position) then
			return
		end
		local fwd = ArtKit.basis(c)
		local front = root.Position + fwd * 3
		local g = ArtKit.ground(c, front)
		ArtKit.sheet(c, g.pos + UP * 0.5, T.dustSoft, 1, soil(g), 0.45 + 0.05 * tier)
		shed(look, c.mine, front + UP * 2.5, UP * 0.4 + fwd, 5, by(tier, 2, 4, 5, 6, 7), 0.24, true)
		if tier >= 3 then
			ArtKit.every(c, stay, 0.12, function()
				VolumeFX.puff({
					at = ArtKit.inDisc(front, 4) + UP * math.random() * 2,
					vel = UP * 2,
					size = 0.5,
					toSize = 0.15,
					life = 0.9,
					colors = { look.pal.core, look.neon },
					alpha = { 0.3, 1 },
					rise = 2,
					minor = true,
				})
			end)
		end
	end)
end

-- Z, Rapid Volley: three releases, each a step bigger, each with its own lane of displaced air fanned a little so
-- three read from behind; the last opens a ring across the line.
local function rapidVolley(c: Ctx)
	local spec = c.spec
	local look, tier, pal = c.look, c.tier, c.pal
	local p = spec.projectile
	local shots = if p then math.max(1, p.shots) else 3
	local spacing = if p then p.spacing else 0.12
	local H = spec.hitAt
	local len = by(tier, 7, 9, 12, 15, 18)
	local w = by(tier, 0.5, 0.55, 0.65, 0.8, 0.9)
	gather(c, H, 1)
	for i = 1, shots do
		ArtKit.cue(c, H + (i - 1) * spacing, function()
			local root = ArtKit.root(c)
			if not root then
				return
			end
			release(c, 1 + 0.12 * i)
			local to = RangedKit.origin(c)
			if not ArtKit.seen(c, to) then
				return
			end
			local fwd, right = ArtKit.basis(c)
			local off = i - (shots + 1) / 2
			streak(
				to + right * off * 0.9 + UP * 0.3 * off + fwd * len * 0.5,
				fwd,
				len,
				w,
				WHITE,
				pal.mid,
				0.22
			)
			if look.shot ~= "chakram" then
				-- (the chakram's release already rings across the line)
				ArtKit.ring(c, {
					at = to + fwd * 1.2,
					up = fwd,
					r0 = 0.4,
					r1 = by(tier, 1.8, 2.2, 2.7, 3.3, 3.8),
					life = 0.22,
					color = pal.core,
					toColor = pal.mid,
					material = if tier >= 3 then NEON else GLASS,
					height = 0.3,
					t0 = 0.25,
				})
			end
			if i < shots then
				return
			end
			ArtKit.ring(c, {
				at = to + fwd * 1.5,
				up = fwd,
				r0 = 0.6,
				r1 = by(tier, 3.6, 4.4, 5.4, 6.6, 7.6),
				life = 0.3,
				color = pal.core,
				toColor = pal.mid,
				material = if tier >= 3 then NEON else GLASS,
				height = 0.5,
				t0 = 0.2,
			})
			ArtKit.punch(c, to, by(tier, "light", "skill", "heavy", "heavy", "finisher"), pal.mid)
			local g = ArtKit.ground(c, root.Position)
			ArtKit.sheet(c, g.pos + UP * 0.5, T.dustSoft, 1, soil(g), 0.6 + 0.05 * tier)
			if tier >= 2 then
				-- the garnish as a second body: thrown out with the last shot, and the ground marked under it
				shed(look, c.mine, to, fwd + UP * 0.5, 16, 7, 0.32)
				mark(c, ArtKit.ground(c, root.Position + fwd * 3), 2.2, 1.1)
			end
		end)
	end
	settle(c, H + (shots - 1) * spacing + 0.18, by(tier, 0, 0, 1.5, 2.2, 2.8))
end

-- X, Bouncing Shot: one heavy throw. The weapon winds up (a whirl spinning down onto the hand, or the pouch charged
-- for a slingshot), leaves through rings standing across its line, and the ground under the stance answers.
local function bouncingShot(c: Ctx)
	local spec = c.spec
	local look, tier, pal = c.look, c.tier, c.pal
	local H = spec.hitAt
	local shot: string = look.shot
	gather(c, H, 1.5)
	ArtKit.cue(c, 0.05, function()
		local left = math.max(0.06, H - math.max(c.late, 0.05))
		local name = if shot == "stone" then "RightHand" else "LeftHand"
		local hand = ArtKit.part(c, name)
		if not hand or not ArtKit.seen(c, hand.Position) then
			return
		end
		if shot == "stone" then
			FX.mesh("ball", {
				follow = hand,
				cf = CFrame.identity,
				size = Vector3.one * 0.3,
				toSize = Vector3.one * 1.1,
				color = pal.mid,
				toColor = WHITE,
				t = 0.5,
				toT = 0.1,
				life = left,
				ease = "in",
			})
		else
			FX.mesh(torus(), {
				follow = hand,
				cf = CFrame.Angles(0.2, 0, 0.9),
				size = Vector3.new(3.2, 0.24, 3.2),
				toSize = Vector3.new(1.8, 0.14, 1.8),
				color = pal.core:Lerp(pal.mid, 0.35),
				toColor = pal.core,
				material = GLASS,
				t = 0.6,
				toT = 0.15,
				life = left,
				ease = "in",
				spin = 34,
			})
		end
	end)
	ArtKit.cue(c, H, function()
		local root = ArtKit.root(c)
		if not root then
			return
		end
		release(c, 1.6)
		local to = RangedKit.origin(c)
		if not ArtKit.seen(c, to) then
			return
		end
		local fwd, right = ArtKit.basis(c)
		local R = by(tier, 3.2, 4.2, 5.5, 7, 8.5)
		local len = by(tier, 9, 11, 14, 18, 22)
		streak(
			to + fwd * len * 0.5,
			fwd,
			len,
			by(tier, 0.6, 0.7, 0.8, 1, 1.1),
			WHITE,
			pal.mid,
			0.28
		)
		-- rings standing across the line, narrowing down it: what the camera behind sees of a hard throw
		for k, at in { 1.5, 5, 9 } do
			ArtKit.ring(c, {
				at = to + fwd * at,
				up = fwd,
				r0 = 0.5,
				r1 = R * (1.15 - 0.25 * k),
				life = 0.3 + 0.05 * k,
				color = if k == 1 then WHITE else pal.core,
				toColor = if tier >= 3 then look.neon else pal.mid,
				material = if tier >= 3 or shot == "chakram" then NEON else GLASS,
				height = 0.42 - 0.07 * k,
				t0 = 0.2,
				delay = 0.03 * (k - 1),
			})
		end
		local g = ArtKit.ground(c, root.Position)
		ArtKit.sheet(c, g.pos + UP * 0.5, T.dustSoft, 2, soil(g), 0.75 + 0.1 * tier)
		ArtKit.punch(c, to, by(tier, "skill", "skill", "heavy", "finisher", "finisher"), pal.mid)
		if tier >= 2 then
			-- the garnish as a second body, big: the boomerang's whirl of air, the chakram's fan of gold rings
			if shot == "boomerang" then
				ArtKit.ring(c, {
					at = to + fwd * 2,
					up = norm(UP + right * 0.5 + fwd * 0.4, UP),
					r0 = 1,
					r1 = R * 0.9,
					life = 0.45,
					color = pal.core:Lerp(pal.mid, 0.35),
					material = GLASS,
					height = 0.3,
					t0 = 0.5,
					spin = 16,
				})
			else
				for sgn = -1, 1 do
					ArtKit.ring(c, {
						at = to + fwd * 2.5,
						up = norm(fwd + right * 0.5 * sgn + UP * 0.2 * math.abs(sgn), fwd),
						r0 = 0.6,
						r1 = R * 0.8,
						life = 0.4,
						color = pal.mid,
						toColor = look.neon,
						height = 0.2,
						delay = 0.04 * (sgn + 1),
					})
				end
			end
			shed(look, c.mine, to, fwd + UP * 0.6, 18, 8, 0.34)
			mark(c, ArtKit.ground(c, root.Position + fwd * 2.5), 3, 1.3)
		end
		if tier >= 4 then
			ArtKit.flare(c, to + fwd * 9, R * 0.5, look.neon, 0.28)
		end
	end)
	settle(c, H + 0.25, by(tier, 0, 0, 1.8, 2.5, 3))
end

-- ------------------------------------------------------------------ the flying bodies

type Body = {
	part: BasePart,
	halo: BasePart?, -- the air or light the spin drags round (Uncommon garnish), posed with the body's tilt
	long: number, -- its longest side as drawn (studs)
	thick: number, -- its thin side as drawn
	t0: number, -- its transparency in flight
	trail: Trail?,
}

local function kitPiece(name: string): MeshPart?
	local k = ReplicatedStorage:FindFirstChild("EB_VFXKit")
	local p = if k then k:FindFirstChild(name) else nil
	return if p and p:IsA("MeshPart") then p else nil
end

local function block(size: Vector3, color: Color3, material: Enum.Material): BasePart
	local p = Instance.new("Part")
	p.Size = size
	p.Color = color
	p.Material = material
	loosen(p)
	return p
end

-- A ribbon swept between two points of a body (its two ends as it spins: the trail is the spin itself).
local function ribbon(
	p: BasePart,
	a: Vector3,
	b: Vector3,
	color: Color3,
	life: number,
	t: number
): Trail
	local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
	a0.Position, a1.Position = a, b
	a0.Parent, a1.Parent = p, p
	local tr = Instance.new("Trail")
	tr.Attachment0, tr.Attachment1 = a0, a1
	tr.Lifetime = life
	tr.FaceCamera = false
	tr.LightEmission = 0.35 -- (additive trails wash any colour out to cream over sand and sky)
	tr.LightInfluence = 0.3
	tr.Color = ColorSequence.new(WHITE:Lerp(color, 0.4), color)
	tr.Transparency =
		NumberSequence.new({ NumberSequenceKeypoint.new(0, t), NumberSequenceKeypoint.new(1, 1) })
	tr.WidthScale =
		NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0.2) })
	tr.Enabled = false -- (it grows in a moment after the release: at full size from the hand it swallows the thrower)
	tr.Parent = p
	return tr
end

-- How long each shot is drawn (studs): sized to read from 12 studs behind, never as small as the real thing.
local LONG: { [string]: number } = { stone = 1.2, knife = 3.4, boomerang = 3.6, chakram = 3.3 }
local SPIN: { [string]: number } = { stone = 16, knife = 26, boomerang = 30, chakram = 38 }
-- The boomerang's mesh is flat in its own XY: laid flat for a level spin.
local FLAT = CFrame.Angles(math.pi / 2, 0, 0)

-- The body that really flies: a copy of the held weapon's own mesh when there is one (a stone for the slingshot),
-- else the same shape from plain parts, else a ball in the weapon's colour.
local function makeBody(f: Flight, scale: number): Body
	local look = f.look
	local shot: string = look.shot
	local t0 = faded(f.others, 0)
	local long = (LONG[shot] or 1.4) * scale
	local part: BasePart
	local thick = 0.3
	local src = if shot == "knife"
			or shot == "boomerang"
			or shot == "chakram"
		then template(f.owner, f.item)
		else nil
	if src then
		local copy = src:Clone()
		local native = math.max(src.Size.X, src.Size.Y, src.Size.Z)
		copy.Size = src.Size * (long / native)
		thick = math.min(copy.Size.X, copy.Size.Y, copy.Size.Z)
		part = copy
	elseif shot == "stone" then
		local rock = kitPiece("rock_c")
		if rock then
			local copy = rock:Clone()
			loosen(copy)
			copy.Size = Vector3.one * long
			copy.Color = STONE
			copy.Material = Enum.Material.Slate
			part = copy
		else
			part = block(Vector3.one * long, STONE, Enum.Material.Slate)
			if part:IsA("Part") then
				part.Shape = Enum.PartType.Ball
			end
		end
		thick = long
	elseif shot == "knife" then
		part = block(Vector3.new(long * 0.12, long, long * 0.05), look.pal.mid, Enum.Material.Metal)
		thick = long * 0.05
	elseif shot == "boomerang" then
		part = block(Vector3.new(long, long * 0.3, long * 0.07), look.pal.mid, Enum.Material.Wood)
		thick = long * 0.07
	elseif shot == "chakram" then
		local ring = kitPiece("ak_torus")
		if ring then
			local copy = ring:Clone()
			loosen(copy)
			copy.Size = Vector3.new(long, long * 0.1, long)
			copy.Color = look.pal.mid
			copy.Material = Enum.Material.Metal
			part = copy
		else
			part = block(Vector3.new(long, long * 0.1, long), look.pal.mid, Enum.Material.Metal)
		end
		thick = long * 0.1
	else
		local ball = block(Vector3.one * long, look.neon, NEON)
		if ball:IsA("Part") then
			ball.Shape = Enum.PartType.Ball
		end
		part = ball
		thick = long
	end
	part.Name = "EB_Thrown"
	part.Transparency = t0
	part.CFrame = f.part.CFrame
	local body: Body = { part = part, long = long, thick = thick, t0 = t0 }
	local half = long / 2
	if shot == "knife" then
		body.trail = ribbon(
			part,
			Vector3.new(0, half, 0),
			Vector3.new(0, -half, 0),
			look.pal.mid,
			0.14,
			0.45
		)
	elseif shot == "boomerang" or shot == "chakram" then
		body.trail = ribbon(
			part,
			Vector3.new(half, 0, 0),
			Vector3.new(-half, 0, 0),
			if shot == "chakram" then look.pal.mid else look.pal.core:Lerp(look.pal.mid, 0.5),
			0.16,
			if shot == "chakram" then 0.35 else 0.55
		)
		-- the halo: a whirl of air round the wood, a gold shimmer round the ring
		local ring = kitPiece("ak_torus")
		if ring then
			local halo = ring:Clone()
			loosen(halo)
			local d = long * (if shot == "chakram" then 1.12 else 1.2)
			halo.Size = Vector3.new(d, if shot == "chakram" then 0.12 else 0.2, d)
			halo.Color = if shot == "chakram"
				then look.neon
				else look.pal.core:Lerp(look.pal.mid, 0.35)
			halo.Material = if shot == "chakram" then NEON else GLASS
			halo.Transparency = faded(f.others, if shot == "chakram" then 0.25 else 0.6)
			halo.Name = "EB_ThrownHalo"
			body.halo = halo
		end
	elseif shot ~= "stone" then
		body.trail =
			ribbon(part, Vector3.new(0, half, 0), Vector3.new(0, -half, 0), look.pal.mid, 0.16, 0.3)
	end
	if body.halo then
		(body.halo :: BasePart).Parent = FX.folder()
	end
	part.Parent = FX.folder()
	return body
end

-- The body's lean and place off the flight line at `e` seconds (the boomerang's swing out and back, the ring's
-- wobble): drawn on the body, never on the path. Flat spinners are tipped back so the camera behind sees their face.
local function tiltOf(shot: string, e: number, curve: number): CFrame
	if shot == "knife" then
		return CFrame.Angles(0, 0.45, 0)
	elseif shot == "boomerang" then
		local bell = (e * 7) * math.exp(1 - e * 7)
		return CFrame.new(curve * bell, 0.5 * bell, 0)
			* CFrame.Angles(0.5, 0, 0.55 * math.exp(-e * 4) + 0.12)
	elseif shot == "chakram" then
		return CFrame.Angles(0.42 + 0.12 * math.sin(e * 23), 0, 0.14 * math.cos(e * 23))
	end
	return CFrame.identity
end

local function spinOf(shot: string, phase: number): CFrame
	if shot == "knife" then
		return CFrame.Angles(math.pi / 2 - phase, 0, 0) -- end over end (the tip, the mesh's -Y, leads at phase 0)
	elseif shot == "boomerang" then
		return CFrame.Angles(0, phase, 0) * FLAT
	elseif shot == "chakram" then
		return CFrame.Angles(0, phase, 0)
	end
	return CFrame.Angles(phase, phase * 0.63, 0)
end

-- A body that has stopped: it rests `rest` seconds, fades and is gone.
local function leave(p: BasePart, t0: number, rest: number)
	local fade = 0.3
	FX.tick(rest + fade, function(e)
		if p.Parent and e > rest then
			p.Transparency = t0 + (1 - t0) * math.clamp((e - rest) / fade, 0, 1)
		end
	end)
	FX.after(rest + fade + 0.05, function()
		p:Destroy()
	end)
end

-- The ground's height under `pos`, looking through fighters (a body knocked off an enemy must not come to rest on
-- its head).
local floorParams = RaycastParams.new()
floorParams.FilterType = Enum.RaycastFilterType.Exclude
floorParams.RespectCanCollide = true

local function floorUnder(pos: Vector3): number
	local skip: { Instance } = { FX.folder() }
	for _ = 1, 4 do
		floorParams.FilterDescendantsInstances = skip
		local hit =
			workspace:Raycast(pos + Vector3.new(0, 2, 0), Vector3.new(0, -80, 0), floorParams)
		if not hit then
			break
		end
		local model = hit.Instance:FindFirstAncestorOfClass("Model")
		if model and model:FindFirstChildOfClass("Humanoid") then
			table.insert(skip, model)
		else
			return hit.Position.Y
		end
	end
	return pos.Y - 3
end

-- A body knocked loose: it flies under gravity, tumbling, bounces once, then lies `flat` on the ground and fades.
local function tumble(
	p: BasePart,
	t0: number,
	vel0: Vector3,
	flat: CFrame,
	half: number,
	rest: number
)
	local pos = p.Position
	local vel = vel0
	local rot = p.CFrame.Rotation
	local floorY = floorUnder(pos) + half
	local bounced, done = false, false
	local axis = VolumeFX.dir(0)
	local rate = 15
	local lastE = 0
	local handle: FX.TickHandle? = nil
	handle = FX.tick(4, function(e)
		if done or p.Parent == nil then
			return
		end
		local dt = math.min(e - lastE, 0.05)
		lastE = e
		vel += Vector3.new(0, -GRAVITY * dt, 0)
		pos += vel * dt
		rot = CFrame.fromAxisAngle(axis, rate * dt) * rot
		if pos.Y <= floorY and vel.Y <= 0 then
			pos = Vector3.new(pos.X, floorY, pos.Z)
			if not bounced and math.abs(vel.Y) > 12 then
				bounced = true
				vel = Vector3.new(vel.X * 0.45, -vel.Y * 0.32, vel.Z * 0.45)
				rate *= 0.6
			else
				done = true
				p.CFrame = CFrame.new(pos) * CFrame.Angles(0, math.random() * TAU, 0) * flat
				leave(p, t0, rest)
				if handle then
					handle.stop()
				end
				return
			end
		end
		p.CFrame = CFrame.new(pos) * rot
	end)
	FX.after(4.1, function()
		if not done then
			p:Destroy()
		end
	end)
end

-- What a shot ran into: the solid thing across its line, else the ground just under it, else nothing (it ran out
-- of range in the air).
local surfaceParams = RaycastParams.new()
surfaceParams.FilterType = Enum.RaycastFilterType.Exclude
surfaceParams.RespectCanCollide = true

local function surface(at: Vector3, dir: Vector3, owner: Instance?): (Vector3?, Vector3)
	surfaceParams.FilterDescendantsInstances = if owner
		then { FX.folder(), owner }
		else { FX.folder() }
	local hit = workspace:Raycast(at - dir * 3, dir * 6, surfaceParams)
	if hit then
		return hit.Position, hit.Normal
	end
	local g = FX.ground(at, owner, 6)
	if g.hit and at.Y - g.pos.Y < 2.5 then
		return g.pos, g.normal
	end
	return nil, UP
end

-- Where a knife's point is `dir` deep in something at `tip`: the mesh's -Y is the point.
local function stuckCF(tip: Vector3, dir: Vector3, long: number): CFrame
	local centre = tip - dir * long * 0.3
	return CFrame.lookAt(centre, centre + dir) * CFrame.Angles(math.pi / 2, 0, 0)
end

-- A stuck blade quivers about its point and comes to rest.
local function quiver(p: BasePart, base: CFrame, tip: Vector3, side: Vector3, swing: number)
	FX.tick(0.4, function(e)
		if p.Parent == nil then
			return
		end
		local a = swing * math.exp(-e * 9) * math.sin(e * 62)
		p.CFrame = CFrame.new(tip) * CFrame.fromAxisAngle(side, a) * CFrame.new(-tip) * base
	end)
end

-- The landing on the ground or a wall, per shot. `body` is the thing that flew (taken over here).
local function land(f: Flight, body: Body, at: Vector3, dir: Vector3)
	local look, tier, mine = f.look, f.tier, f.mine
	local shot: string = look.shot
	local p = body.part
	local c = ctxOf(mine, at, look)
	local heavy = f.move == "bouncing_shot"
	local s = by(tier, 1, 1.15, 1.3, 1.5, 1.7) * (if heavy then 1.3 else 1)
	local where, normal = surface(at, dir, f.owner)
	if not where then
		-- out of range in the air: it just drops (from where the server says it stopped: the drawn body runs a
		-- little ahead of that by the connection's delay)
		p.CFrame = CFrame.new(at) * p.CFrame.Rotation
		if shot == "stone" or (LONG[shot] == nil) then
			tumble(p, body.t0, dir * 20, CFrame.identity, body.thick / 2, 0.6)
		else
			local flat = if shot == "boomerang"
				then FLAT
				elseif shot == "knife" then CFrame.Angles(0, 0, math.pi / 2)
				else CFrame.identity
			tumble(p, body.t0, dir * 24 + UP * 4, flat, body.thick / 2, 0.8)
		end
		return
	end
	local hitAt = where :: Vector3
	local g: FX.Ground = {
		pos = hitAt,
		normal = normal,
		material = Enum.Material.Slate,
		color = FX.ground(hitAt + normal, f.owner, 8).color,
		hit = true,
	}
	local out = norm(normal - dir * 0.4, normal)
	if shot == "stone" then
		-- it cracks on what it hits: a pale flash, its own chips thrown back, dust
		p:Destroy()
		FX.mesh("ball", {
			cf = CFrame.new(hitAt + normal * 0.3),
			size = Vector3.one * 0.5,
			toSize = Vector3.one * 2.6 * s,
			color = WHITE,
			toColor = look.pal.mid,
			t = 0.3,
			toT = 1,
			fadeAt = 0.25,
			life = 0.16,
			ease = "expo",
		})
		ArtKit.ring(c, {
			at = hitAt + normal * 0.15,
			up = normal,
			r0 = 0.3,
			r1 = 2.2 * s,
			life = 0.26,
			color = look.pal.mid,
			material = GLASS,
			height = 0.3,
			t0 = 0.3,
		})
		shed(look, mine, hitAt + normal * 0.3, out, 15, by(tier, 5, 7, 8, 10, 12), 0.4 * s)
		ArtKit.sheet(c, hitAt + normal * 0.4, T.dustSoft, 1, soil(g), 0.5 * s)
	elseif shot == "knife" then
		-- it sticks: point in, a third of the blade buried, quivering; sparks off the entry
		local base = stuckCF(hitAt, dir, body.long)
		p.CFrame = base
		quiver(p, base, hitAt, norm(dir:Cross(UP), Vector3.xAxis), 0.2)
		leave(p, body.t0, 1.7)
		shed(look, mine, hitAt, out, 16, by(tier, 4, 6, 7, 8, 9), 0.3 * s)
		streak(
			hitAt + normal * 0.1,
			norm(dir:Cross(normal), Vector3.xAxis),
			2.6 * s,
			0.2,
			WHITE,
			look.pal.mid,
			0.16
		)
		ArtKit.sheet(c, hitAt + normal * 0.3, T.dustSoft, 1, soil(g), 0.3 * s)
	elseif shot == "boomerang" then
		-- a knock: the air it dragged rings out along the surface, splinters fly, and the wood itself rebounds,
		-- tumbles and drops
		ArtKit.ring(c, {
			at = hitAt + normal * 0.3,
			up = normal,
			r0 = 0.5,
			r1 = 2.8 * s,
			life = 0.3,
			color = look.pal.core:Lerp(look.pal.mid, 0.35),
			material = GLASS,
			height = 0.28,
			t0 = 0.4,
			spin = 14,
		})
		shed(look, mine, hitAt + normal * 0.3, out, 13, by(tier, 4, 6, 7, 8, 9), 0.34 * s)
		ArtKit.sheet(c, hitAt + normal * 0.4, T.dustSoft, 1, soil(g), 0.45 * s)
		local away = dir - normal * 2 * dir:Dot(normal)
		p.CFrame = CFrame.new(hitAt + normal * 0.5) * p.CFrame.Rotation
		tumble(p, body.t0, away * 9 + normal * 10 + UP * 16, FLAT, body.thick / 2, 0.9)
		if tier >= 2 then
			mark(c, g, 1.6 * s, 1.2)
		end
	elseif shot == "chakram" then
		-- it bites: standing on its edge in what it hit, a third buried, singing gold rings; then it tips over
		local side = norm(dir:Cross(normal), norm(normal:Cross(UP), Vector3.zAxis))
		local into = norm(dir - normal * dir:Dot(normal), norm(normal:Cross(side), dir))
		local centre = hitAt + normal * body.long * 0.18
		local base = CFrame.fromMatrix(centre, into, side, into:Cross(side))
		p.CFrame = base
		quiver(p, base, hitAt, side, 0.12)
		for k = 0, 2 do
			ArtKit.ring(c, {
				at = centre,
				up = side,
				r0 = body.long * 0.5,
				r1 = body.long * (0.9 + 0.35 * k) * s,
				life = 0.34,
				color = look.pal.core,
				toColor = look.neon,
				height = 0.16,
				delay = 0.11 * k,
			})
		end
		shed(look, mine, hitAt, out, 12, 3, 0.4 * s)
		streak(hitAt + normal * 0.08, into, 3.2 * s, 0.22, look.pal.core, look.neon, 0.2)
		ArtKit.sheet(c, hitAt + normal * 0.3, T.dustSoft, 1, soil(g), 0.35 * s)
		FX.after(0.5, function()
			if p.Parent then
				tumble(p, body.t0, side * 3 + UP * 5, CFrame.identity, body.thick / 2, 0.8)
			end
		end)
		if tier >= 2 then
			ArtKit.ring(c, {
				at = hitAt + normal * 0.1,
				up = normal,
				r0 = 0.4,
				r1 = 2.6 * s,
				life = 0.4,
				color = look.neon,
				height = 0.14,
				delay = 0.05,
			})
			mark(c, g, 1.5 * s, 1.2)
		end
	else
		p:Destroy()
		ArtKit.flare(c, hitAt + normal * 0.4, 2.6 * s, look.neon, 0.24)
		ArtKit.ring(c, {
			at = hitAt + normal * 0.2,
			up = normal,
			r0 = 0.4,
			r1 = 2.6 * s,
			life = 0.3,
			color = look.pal.core,
			toColor = look.neon,
			height = 0.3,
		})
		shed(look, mine, hitAt + normal * 0.3, out, 14, 6, 0.3 * s)
	end
	-- Rare and up: the weapon's element bursts where it lands and stays
	if tier >= 3 then
		ArtKit.flare(c, hitAt + normal * 0.5, 3.4 * s, look.neon, 0.3)
		for _ = 1, ArtKit.n(c, by(tier, 0, 0, 6, 9, 12), hitAt, 3) do
			VolumeFX.puff({
				at = hitAt + normal * 0.5,
				vel = (normal + VolumeFX.dir(0.2)) * 9,
				size = 0.9 * s,
				toSize = 0.2,
				life = by(tier, 0, 0, 1.5, 2.2, 2.8) * (0.6 + math.random() * 0.4),
				colors = { look.pal.core, look.neon },
				alpha = { 0.2, 0.5, 1 },
				drag = 2.5,
				rise = 1.5,
			})
		end
	end
end

-- A shot ending on a fighter: the hit itself is drawn by `hit` on the victim (a knife stuck in, chips, the knock);
-- here the body that flew gets out of the way the way it would: the wood and the ring glance off and drop.
local function glance(f: Flight, body: Body, at: Vector3, dir: Vector3)
	local shot: string = f.look.shot
	local p = body.part
	if shot == "boomerang" or shot == "chakram" then
		local side = norm(dir:Cross(UP), Vector3.xAxis) * (if math.random() < 0.5 then -1 else 1)
		p.CFrame = CFrame.new(at) * p.CFrame.Rotation
		tumble(
			p,
			body.t0,
			-dir * 7 + side * 6 + UP * 20,
			if shot == "boomerang" then FLAT else CFrame.identity,
			body.thick / 2,
			0.7
		)
	else
		p:Destroy()
	end
end

-- What a shot leaves in the air behind it every few studs (the garnish as a second body from Uncommon up).
local function wake(f: Flight, pos: Vector3, lookV: Vector3, n: number)
	local look, tier = f.look, f.tier
	local shot: string = look.shot
	local back = pos - lookV * 2
	if shot == "chakram" then
		-- gold rings left standing across its line
		if n % 2 == 1 then
			FX.mesh(torus(), {
				cf = ArtKit.along(back, lookV),
				size = Vector3.new(1.6, 0.12, 1.6),
				toSize = Vector3.new(3.2, 0.05, 3.2),
				color = look.pal.mid,
				toColor = look.neon,
				t = 0.3,
				toT = 1,
				fadeAt = 0.2,
				life = 0.3,
				ease = "out",
			})
		end
	elseif shot == "boomerang" then
		-- thin rings of the air it drags, tipped like the wood
		if n % 2 == 1 then
			FX.mesh(torus(), {
				cf = ArtKit.along(back, norm(lookV + UP * 0.6, lookV)),
				size = Vector3.new(1.4, 0.16, 1.4),
				toSize = Vector3.new(3, 0.06, 3),
				color = look.pal.core:Lerp(look.pal.mid, 0.35),
				material = GLASS,
				t = 0.5,
				toT = 1,
				life = 0.3,
				ease = "out",
				spin = 12,
			})
		end
		if n % 3 == 0 then
			shed(look, f.mine, back, -lookV + UP * 0.5, 6, 1, 0.22, true)
		end
	elseif shot == "knife" then
		if n % 2 == 0 then
			FX.mesh("ball", {
				cf = CFrame.new(back),
				size = Vector3.one * 0.55,
				toSize = Vector3.one * 0.1,
				color = WHITE,
				toColor = look.pal.mid,
				t = 0.1,
				toT = 1,
				life = 0.16,
			})
		end
	elseif shot == "stone" then
		if n % 2 == 0 then
			FX.emit(CFrame.new(back), T.dustSoft, { count = 1, color = STONE, scale = 0.22 })
		end
	end
	if tier >= 3 then
		VolumeFX.puff({
			at = back,
			vel = VolumeFX.dir(0.3) * 3,
			size = 0.8,
			toSize = 0.15,
			life = 0.5,
			colors = { look.pal.core, look.neon },
			alpha = { 0.25, 1 },
			minor = true,
		})
	end
end

-- A ricochet (the Bouncing Shot off a fighter, a deflected shot): a white flash where it turned, the garnish
-- thrown, a ring across its new line.
local function ricochet(f: Flight, at: Vector3, was: Vector3, now: Vector3)
	local look = f.look
	if FX.detail(at, f.mine) <= 0 then
		return
	end
	local c = ctxOf(f.mine, at, look)
	local s = by(f.tier, 1, 1.15, 1.3, 1.5, 1.7)
	FX.mesh("ball", {
		cf = CFrame.new(at),
		size = Vector3.one * 0.6,
		toSize = Vector3.one * 3 * s,
		color = WHITE,
		toColor = look.pal.mid,
		t = 0.25,
		toT = 1,
		fadeAt = 0.25,
		life = 0.16,
		ease = "expo",
	})
	ArtKit.ring(c, {
		at = at + now * 1.2,
		up = now,
		r0 = 0.4,
		r1 = 2.6 * s,
		life = 0.26,
		color = look.pal.core,
		toColor = if look.shot == "chakram" then look.neon else look.pal.mid,
		material = if look.shot == "chakram" or f.tier >= 3 then NEON else GLASS,
		height = 0.32,
		t0 = 0.15,
	})
	streak(at + now * 3.5, now, 7 * s, 0.4, WHITE, look.pal.mid, 0.2)
	shed(look, f.mine, at, norm(now - was, UP), 14, 6, 0.3 * s)
	ArtKit.light(at, look.pal.mid, 14, 2, 0.2)
end

local function nothing() end

local function flight(f: Flight): ((Vector3, boolean?, number?) -> (), () -> ())
	local look, mine, others = f.look, f.mine, f.others
	local carrier = f.part
	local shot: string = look.shot
	local heavy = f.move == "bouncing_shot"
	local origin = carrier.Position
	if FX.detail(origin, mine) <= 0 then
		return nothing, nothing -- too far away to see
	end
	local scale = by(f.tier, 1, 1.1, 1.22, 1.36, 1.5) * (if heavy then 1.25 else 1)
	local body = makeBody(f, scale)
	-- it leaves from where the weapon was held and joins the server's line within a few studs
	local lead = Vector3.zero
	local owner = f.owner
	if owner and owner:IsA("Model") then
		local held = RangedKit.held(owner)
		local hand = FX.partOf(owner, "LeftHand")
		local from = if held and held.Parent
			then held:GetBoundingBox().Position
			elseif hand then hand.Position
			else origin
		lead = from - origin
		if lead.Magnitude > 4 then
			lead = lead.Unit * 4
		end
	end
	if shot == "stone" then
		-- the stone's streak rides the line itself
		local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
		a0.Position, a1.Position = Vector3.new(0, 0.3, 0), Vector3.new(0, -0.3, 0)
		a0.Parent, a1.Parent = carrier, carrier
		local tr = Instance.new("Trail")
		tr.Attachment0, tr.Attachment1 = a0, a1
		tr.Lifetime = 0.14
		tr.FaceCamera = true
		tr.LightEmission = 0.6
		tr.Color = ColorSequence.new(WHITE:Lerp(look.pal.mid, 0.4), look.pal.mid)
		tr.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, faded(others, 0.25)),
			NumberSequenceKeypoint.new(1, 1),
		})
		tr.WidthScale = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(1, 0.2),
		})
		tr.Parent = carrier
	end
	local curve = (if heavy then 2.6 else 2) * (if math.random() < 0.5 then -1 else 1)
	local spin = (SPIN[shot] or 14) * (if heavy then 1.25 else 1)
	local phase = 0
	local lastE = 0
	local lastPos = origin
	local lookV = carrier.CFrame.LookVector
	local armed = false
	local travelled, nextMark, marks = 0, 5, 0
	local gap = if f.tier >= 2 then 6 else 9
	local alive, landed = true, false
	local stop: () -> ()
	local ticker = FX.tick(30, function(e)
		if not alive then
			return
		end
		if carrier.Parent == nil or e > 29.5 then
			stop() -- (a flight nothing ever ended)
			return
		end
		local dt = e - lastE
		lastE = e
		phase += spin * dt
		local pos = carrier.Position
		local moved = (pos - lastPos).Magnitude
		lastPos = pos
		travelled += moved
		local now = carrier.CFrame.LookVector
		local prev = FX.others
		FX.others = others
		if armed and now:Dot(lookV) < 0.995 then
			-- the server turned it (a ricochet): every bounce spins it harder
			local was = lookV
			lookV = now
			spin *= 1.3
			local ok, err = pcall(ricochet :: any, f, pos, was, now)
			if not ok then
				alive = false
				FX.others = prev
				error(err, 0)
			end
		else
			lookV = now
			armed = travelled > 2
		end
		local base = CFrame.lookAt(pos, pos + now) + lead * math.exp(-e * 14)
		local tilt = base * tiltOf(shot, e, curve)
		body.part.CFrame = tilt * spinOf(shot, phase)
		local halo = body.halo
		if halo then
			halo.CFrame = tilt * CFrame.Angles(0, -phase * 0.5, 0)
		end
		local trail = body.trail
		if trail and not trail.Enabled and e > 0.05 then
			trail.Enabled = true
		end
		if travelled >= nextMark then
			nextMark = travelled + gap
			marks += 1
			if FX.detail(pos, mine) > 0 then
				local ok, err = pcall(wake :: any, f, pos, now, marks)
				if not ok then
					alive = false
					FX.others = prev
					error(err, 0)
				end
			end
		end
		FX.others = prev
	end)
	local function gone()
		if body.part.Parent then
			body.part:Destroy()
		end
	end
	local stopped = false
	stop = function()
		if stopped then
			return
		end
		stopped = true
		alive = false
		ticker.stop()
		local halo = body.halo
		if halo then
			halo:Destroy()
			body.halo = nil
		end
		local trail = body.trail
		if trail then
			trail.Enabled = false
		end
		-- the landing takes the body over a moment later; a flight that ends without one takes it away
		FX.after(0.2, function()
			if not landed then
				gone()
			end
		end)
	end
	local function impact(at: Vector3, onFighter: boolean?, _hold: number?)
		stop()
		if landed then
			return
		end
		landed = true
		if FX.detail(at, mine) <= 0 then
			gone()
			return
		end
		local ok, err = pcall(function()
			if onFighter then
				glance(f, body, at, lookV)
			else
				land(f, body, at, lookV)
			end
		end)
		if not ok then
			gone()
			error(err, 0)
		end
	end
	return impact, stop
end

-- ------------------------------------------------------------------ hits on a body

-- A thrown knife left in the body it hit for a moment: the weapon's own mesh, point in, riding the torso.
local function stuckIn(victim: Model, item: string, toward: Vector3, long: number, t0: number)
	local src = templates[item]
	local torso = FX.partOf(victim, "UpperTorso") or FX.rootOf(victim)
	if not src or not torso then
		return
	end
	local p = src:Clone()
	local native = math.max(src.Size.X, src.Size.Y, src.Size.Z)
	p.Size = src.Size * (long / native)
	p.Transparency = t0
	p.Name = "EB_Thrown"
	-- it went in from the thrower's side, leaning: the handle stands out up and to one side, where it shows
	local side = norm(toward:Cross(UP), Vector3.xAxis) * (if math.random() < 0.5 then -1 else 1)
	local dir = norm(-toward + side * 0.6 - UP * 0.45, -toward)
	local world = stuckCF(torso.Position - dir * 0.5, dir, long)
	local rel = torso.CFrame:ToObjectSpace(world)
	p.CFrame = world
	p.Parent = FX.folder()
	local life, fade = 1.2, 0.25
	FX.tick(life, function(e)
		if p.Parent == nil then
			return
		end
		if torso.Parent == nil then
			p:Destroy()
			return
		end
		p.CFrame = torso.CFrame * rel
		if e > life - fade then
			p.Transparency = t0 + (1 - t0) * math.clamp((e - (life - fade)) / fade, 0, 1)
		end
	end)
	FX.after(life + 0.05, function()
		p:Destroy()
	end)
end

local function hit(
	victim: Model,
	spec: any,
	at: Vector3,
	mine: boolean,
	grade: string,
	item: string
)
	local me = Players.LocalPlayer.Character
	local full = mine or victim == me
	if FX.detail(at, full) <= 0 then
		return
	end
	local look = RangedKit.look(item)
	local tier = RangedKit.tier(item)
	local c = ctxOf(full, at, look)
	local face = facing(at, Vector3.zAxis)
	local side = norm(face:Cross(UP), Vector3.xAxis)
	local bounce = type(spec) == "table" and spec.id == "bouncing_shot"
	local size = by(tier, 2.8, 3.4, 4.2, 5.2, 6) * (if grade ~= "light" then 1.25 else 1)
	local front = at + face * 0.9
	local shot: string = look.shot
	local prev = FX.others
	FX.others = not full
	if shot == "stone" then
		-- a crack: a pale flash, the stone's chips thrown back off the body, a puff of its dust
		FX.mesh("ball", {
			cf = CFrame.new(front),
			size = Vector3.one * 0.6,
			toSize = Vector3.one * size * 0.85,
			color = WHITE,
			toColor = look.pal.mid,
			t = 0.45,
			toT = 1,
			fadeAt = 0.25,
			life = 0.17,
			ease = "expo",
		})
		ArtKit.ring(c, {
			at = front,
			up = face,
			r0 = 0.4,
			r1 = size * 0.55,
			life = 0.24,
			color = look.pal.mid,
			material = GLASS,
			height = 0.35,
			t0 = 0.25,
		})
		shed(look, full, front, face + UP * 0.8, 16, 5, 0.36)
		ArtKit.sheet(c, front, T.dustSoft, 1, STONE:Lerp(WHITE, 0.4), 0.45)
	elseif shot == "knife" then
		-- it goes in: the knife itself left in the body, a hard thin line across it, sparks off the steel
		stuckIn(
			victim,
			item,
			face,
			LONG.knife * by(tier, 1, 1.1, 1.22, 1.36, 1.5),
			faded(not full, 0)
		)
		local a = (math.random() - 0.5) * 1.2
		streak(
			front,
			side * math.cos(a) + UP * math.sin(a),
			size * 1.5,
			0.4,
			WHITE,
			look.pal.mid,
			0.22
		)
		ArtKit.ring(c, {
			at = front,
			up = face,
			r0 = 0.3,
			r1 = size * 0.5,
			life = 0.22,
			color = look.pal.mid,
			material = GLASS,
			height = 0.22,
			t0 = 0.3,
		})
		FX.mesh("ball", {
			cf = CFrame.new(front),
			size = Vector3.one * 0.4,
			toSize = Vector3.one * size * 0.75,
			color = WHITE,
			toColor = look.pal.mid,
			t = 0.25,
			toT = 1,
			fadeAt = 0.3,
			life = 0.13,
			ease = "expo",
		})
		shed(look, full, front, face + UP * 0.5, 18, 5, 0.32)
	elseif shot == "boomerang" then
		-- a knock: a blunt ring of shoved air, the whirl it carried flung off, splinters
		ArtKit.ring(c, {
			at = front,
			up = face,
			r0 = 0.5,
			r1 = size * 0.6,
			life = 0.26,
			color = WHITE,
			toColor = look.pal.core:Lerp(look.pal.mid, 0.35),
			material = GLASS,
			height = 0.36,
			t0 = 0.3,
		})
		ArtKit.ring(c, {
			at = at + UP * 0.6,
			up = norm(UP + side * 0.5, UP),
			r0 = 0.8,
			r1 = size * 0.7,
			life = 0.34,
			color = look.pal.core:Lerp(look.pal.mid, 0.35),
			material = GLASS,
			height = 0.24,
			t0 = 0.5,
			spin = 16,
		})
		FX.mesh("ball", {
			cf = CFrame.new(front),
			size = Vector3.one * 0.5,
			toSize = Vector3.one * size * 0.5,
			color = look.pal.core,
			toColor = look.pal.mid,
			t = 0.1,
			toT = 1,
			fadeAt = 0.2,
			life = 0.14,
			ease = "expo",
		})
		shed(look, full, front, face + UP * 0.7, 14, 5, 0.34)
	elseif shot == "chakram" then
		-- a slice: a thin gold line through the body, two gold rings sung off the edge at crossed tilts
		local a = (math.random() - 0.5) * 0.9
		streak(
			front,
			side * math.cos(a) + UP * math.sin(a),
			size * 1.3,
			0.26,
			look.pal.core,
			look.neon,
			0.22
		)
		for sgn = -1, 1, 2 do
			ArtKit.ring(c, {
				at = front,
				up = norm(face + side * 0.6 * sgn + UP * 0.3, face),
				r0 = 0.4,
				r1 = size * (0.5 + 0.08 * sgn),
				life = 0.3,
				color = look.pal.mid,
				toColor = look.neon,
				height = 0.18,
				delay = if sgn > 0 then 0.05 else 0,
			})
		end
		shed(look, full, front, face + UP * 0.4, 12, 3, 0.4)
	else
		ArtKit.flare(c, front, size * 0.7, look.neon, 0.22)
		ArtKit.ring(c, {
			at = front,
			up = face,
			r0 = 0.4,
			r1 = size * 0.55,
			life = 0.28,
			color = look.pal.core,
			toColor = look.neon,
			height = 0.3,
		})
		shed(look, full, front, face + UP * 0.5, 14, 5, 0.3)
	end
	if bounce then
		-- the ricochet's own beat on the body it left
		ArtKit.ring(c, {
			at = at + UP * 0.4,
			up = UP,
			r0 = 0.6,
			r1 = size * 0.75,
			life = 0.3,
			color = look.pal.core,
			toColor = look.pal.mid,
			material = if shot == "chakram" or tier >= 3 then NEON else GLASS,
			height = 0.3,
			t0 = 0.2,
		})
	end
	-- Rare and up: the weapon's element bursts on the victim and stays
	if tier >= 3 then
		ArtKit.flare(c, front, size * 0.8, look.neon, 0.26)
		for _ = 1, ArtKit.n(c, by(tier, 0, 0, 5, 8, 10), at, 2) do
			VolumeFX.puff({
				at = front,
				vel = (face + VolumeFX.dir(0.4)) * 8,
				size = 0.8,
				toSize = 0.2,
				life = by(tier, 0, 0, 1.5, 2.2, 2.8) * (0.6 + math.random() * 0.4),
				colors = { look.pal.core, look.neon },
				alpha = { 0.2, 0.5, 1 },
				drag = 2.5,
				rise = 1.5,
			})
		end
	end
	if tier >= 4 then
		ArtKit.ring(c, {
			at = at,
			up = UP,
			r0 = 1,
			r1 = size * 1.2,
			life = 0.4,
			color = WHITE,
			toColor = look.neon,
			height = 0.6,
			fat = true,
		})
	end
	FX.others = prev
end

-- ------------------------------------------------------------------ the module

local function cast(c: Ctx)
	local spec = c.spec
	if spec.move == "m1" then
		ArtKit.cue(c, spec.hitAt, function()
			release(c, 1)
		end)
	elseif spec.id == "rapid_volley" then
		rapidVolley(c)
	elseif spec.id == "bouncing_shot" then
		bouncingShot(c)
	else
		-- a thrown move added later: every shot still leaves in the weapon's own release
		local p = spec.projectile
		local shots = if p then math.max(1, p.shots) else 1
		local spacing = if p then p.spacing else 0
		gather(c, spec.hitAt, 1)
		for i = 1, shots do
			ArtKit.cue(c, spec.hitAt + (i - 1) * spacing, function()
				release(c, 1.2)
			end)
		end
	end
end

return {
	cast = cast,
	flight = flight,
	hit = hit,
}
