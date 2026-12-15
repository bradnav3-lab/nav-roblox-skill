--!strict
-- The crossbow class (the styles and ranged overhaul, 2026-11-11; docs/STYLES_RANGED_OVERHAUL.md section 3,
-- docs/ranged/crossbow.md): the Repeater Crossbow and any crossbow added later. A crossbow is a machine: iron,
-- smoke and sparks, never fire. Its regular shot, Z (Bolt Burst, three shots) and X (Pinning Bolt, roots) are drawn
-- in the weapon's palette and garnish and sized by its rarity (c.tier).
--
-- The class's shape language is the prod: a flat bow lying across the stock. Everything the string throws is FLAT
-- and HARD-EDGED: a bar of air snapping wide across the line (the kick), and chevrons (two straight bars meeting
-- at a point, the prod's own shape) that leave down the line, stand in the air behind a heavy bolt and close in on
-- the muzzle while it is aimed. From the camera behind, a chevron lies open toward it. Smoke kicks back off the
-- stock, sparks scrape off the rail. Nothing here is shared with another class, a blade or an Art.
--
-- What flies (look.shot "bolt", and the default for any crossbow): a short heavy bolt built from parts: a thick
-- charred shaft, an iron collar, a broad iron head with a glowing tip in a half-clear halo, three stubby vanes, a
-- thin hot trail. A Bolt Burst's bolts leave hotter one after another (the third in a glowing sheath); the
-- Pinning Bolt is half again as big inside a flat pressure cone and leaves chevrons standing in the air. It lands
-- buried, judders, smokes and stays; where the Pinning Bolt lands on a fighter a real iron stake nails them to
-- the ground, glowing cracks round it, for as long as the server holds them.
--
-- garnish "iron" is hot iron (orange sparks, grey smoke, scorch, embers). Any other garnish draws the same moves
-- with bright chips of the weapon's colour and pale dust, so a crossbow added later just works.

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
local BLACK = Color3.new(0, 0, 0)
local UP = Vector3.yAxis
local NEON = Enum.Material.Neon
local GLASS = Enum.Material.Glass
local TAU = math.pi * 2
local IRON = Color3.fromRGB(78, 74, 80) -- a bolt's head and collar
local CHAR = Color3.fromRGB(70, 48, 36) -- its shaft: dark fire-hardened wood
local SMOKE = Color3.fromRGB(146, 148, 154) -- gunsmoke: a cool grey, so it does not read as the ground's dust
local GRAVITY = 120

local by = RangedKit.by

-- ------------------------------------------------------------------ safety and small things

local warned = false
local function report(where: string, err: any)
	if not warned then
		warned = true
		warn(`[Ranged] Crossbow {where}: {err}`)
	end
end

-- A per-frame ticker drawn as its owner's (tickers run outside the cast, so they set FX.others themselves),
-- guarded: one that errors stops for good.
local function run(others: boolean, life: number, fn: (number) -> ()): FX.TickHandle
	local dead = false
	return FX.tick(life, function(e)
		if dead then
			return
		end
		local prev = FX.others
		FX.others = others
		local ok, err = pcall(fn :: any, e)
		FX.others = prev
		if not ok then
			dead = true
			report("tick", err)
		end
	end)
end

-- fn after `dt` seconds of effect time (FX.after keeps FX.others), guarded.
local function later(dt: number, fn: () -> ())
	FX.after(dt, function()
		local ok, err = pcall(fn :: any)
		if not ok then
			report("later", err)
		end
	end)
end

local function rnd(a: number, b: number): number
	return a + (b - a) * math.random()
end

local function norm(v: Vector3, default: Vector3): Vector3
	return if v.Magnitude > 1e-4 then v.Unit else default
end

local function flat(v: Vector3, default: Vector3): Vector3
	return norm(Vector3.new(v.X, 0, v.Z), default)
end

-- Someone else's effect drawn at the opacity setting (what FX.mesh does for its own pieces).
local function faded(others: boolean, t: number): number
	return if others then t + (1 - t) * (1 - FX.settings.otherOpacity) else t
end

local function soil(g: FX.Ground): Color3
	return g.color:Lerp(Color3.fromRGB(214, 200, 172), 0.5)
end

-- Hot iron (sparks, smoke, scorch) or a plain crossbow (chips of its colour, dust).
local function isHot(look: Look): boolean
	return look.garnish == "iron"
end

-- How big everything is drawn, by rarity (docs/BLADES_OVERHAUL.md section 4: one move, four sizes).
local function scale(tier: number): number
	return by(tier, 0.78, 0.88, 1, 1.22, 1.45)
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

local function kitPiece(name: string): MeshPart?
	local k = ReplicatedStorage:FindFirstChild("EB_VFXKit")
	local p = if k then k:FindFirstChild(name) else nil
	return if p and p:IsA("MeshPart") then p else nil
end

local function loosen(p: BasePart)
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Massless = true
end

-- A part this module moves by hand (a bolt's piece, a stake, the cracks under it).
local function own(
	shape: Enum.PartType,
	size: Vector3,
	color: Color3,
	material: Enum.Material
): BasePart
	local p = Instance.new("Part")
	p.Shape = shape
	p.Size = size
	p.Color = color
	p.Material = material
	loosen(p)
	return p
end

-- A copy of a kit mesh to move by hand, or nil before the kit has it.
local function kitOwn(
	name: string,
	size: Vector3,
	color: Color3,
	material: Enum.Material
): BasePart?
	local src = kitPiece(name)
	if not src then
		return nil
	end
	local p = src:Clone()
	p:ClearAllChildren()
	p.Size = size
	p.Color = color
	p.Material = material
	loosen(p)
	return p
end

-- ------------------------------------------------------------------ the class's shapes

-- The weapon's glow as a Neon colour: look.neon (Neon at full brightness reads cream or lemon, never orange)
-- pushed `k` of the way to the palette's hot colour.
local function hotOf(look: Look, k: number?): Color3
	return look.neon:Lerp(look.pal.mid, k or 0.25)
end

-- A hard flat bar lying across `along` at `at`: it snaps from len0 to len1 long and thins away (the string's
-- kick, a bite mark, a shock across a body). `face` is the way its broad side looks (default up: lying flat).
local function bar(
	at: Vector3,
	along: Vector3,
	len0: number,
	len1: number,
	w: number, -- across its length, in its plane
	h: number, -- its thickness
	color: Color3,
	toColor: Color3?,
	material: Enum.Material,
	t0: number,
	life: number,
	delay: number?,
	face: Vector3?
)
	FX.mesh("block", {
		cf = ArtKit.blade(at, norm(along, Vector3.xAxis), face or UP),
		size = Vector3.new(w, len0, h),
		toSize = Vector3.new(w * 0.3, len1, h * 0.3),
		color = color,
		toColor = toColor,
		material = material,
		t = t0,
		toT = 1,
		fadeAt = 0.3,
		life = life,
		delay = delay,
		ease = "expo",
	})
end

type ChevronOpts = {
	apex: Vector3,
	dir: Vector3, -- the way it leads (and travels)
	side: Vector3, -- across it (the prod's line)
	len: number, -- how far back its arms run
	half: number, -- how far out each arm ends
	w: number, -- each arm's width, in the chevron's plane
	h: number, -- its thickness
	color: Color3,
	toColor: Color3?,
	material: Enum.Material?,
	t0: number?,
	life: number,
	push: number?, -- studs it travels along dir over its life
	delay: number?,
	toHalf: number?, -- its arms swing to this far out over its life (a chevron closing in or opening)
	ease: FX.Ease?,
	hold: boolean?, -- keeps its thickness (a chevron closing in grows more solid; default: it thins away)
	lift: number?, -- how far its point is tipped up (default 0.9; 0 lies flat)
}

-- A chevron: two straight bars meeting at a point, the prod's own shape. Its point leads up and ahead, so it
-- stands open toward the camera behind (lying flat it is edge-on from there, a line: guide 1.1).
local function chevron(o: ChevronOpts)
	local point = norm(o.dir + UP * (o.lift or 0.9), o.dir)
	local face = norm(o.side:Cross(point), UP)
	local push = o.dir * (o.push or 0)
	for sgn = -1, 1, 2 do
		local tail = o.apex - point * o.len + o.side * o.half * sgn
		local arm = o.apex - tail
		local cf = ArtKit.blade(o.apex - arm / 2, arm, face)
		local toCF = cf + push
		if o.toHalf then
			local tail1 = o.apex - point * o.len + o.side * o.toHalf * sgn
			local arm1 = o.apex - tail1
			toCF = ArtKit.blade(o.apex - arm1 / 2, arm1, face) + push
		end
		FX.mesh("block", {
			cf = cf,
			toCF = toCF,
			size = Vector3.new(o.w, arm.Magnitude, o.h),
			toSize = if o.hold
				then Vector3.new(o.w, arm.Magnitude, o.h)
				else Vector3.new(o.w * 0.3, arm.Magnitude * 1.12, o.h * 0.3),
			color = o.color,
			toColor = o.toColor,
			material = o.material or NEON,
			t = o.t0 or 0.25,
			toT = if o.hold then 0.15 else 1,
			fadeAt = if o.hold then 0 else 0.3,
			life = o.life,
			delay = o.delay,
			ease = o.ease or "out",
		})
	end
end

-- The weapon's garnish thrown as real pieces: hot iron sparks (they fly, bounce and die out), or bright chips
-- of the weapon's own colour for any other crossbow.
local function sparks(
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
	WaterFX.chunks({
		at = at,
		dir = dir,
		speed = speed * (if isHot(look) then 1.3 else 1),
		count = n,
		size = size * (if isHot(look) then 0.6 else 0.8),
		spread = 0.65,
		color = if isHot(look) then hotOf(look, 0.5) else look.neon,
		material = NEON,
		grav = 120,
		rest = if isHot(look) then 0.3 else 0.15,
		minor = minor,
	})
end

-- Smoke off hot iron: the soft dust sheet in grey, which swells in thin and hangs (the fire's smoke sheet came
-- out as a black cloud here, and solid grey balls read as balloons). A plain crossbow kicks pale dust.
local function smoke(c: ArtKit.Ctx, look: Look, at: Vector3, count: number, size: number)
	ArtKit.sheet(
		c,
		at,
		T.dustSoft,
		count,
		if isHot(look) then SMOKE else look.pal.core:Lerp(look.pal.edge, 0.3),
		math.min(size, 0.7)
	)
end

-- An ember off hot iron (a mote of the weapon's light for a plain crossbow): a small glowing dot that rises,
-- cools and goes out (big ones read as a ball pit).
local function ember(look: Look, at: Vector3, vel: Vector3, size: number, life: number)
	VolumeFX.puff({
		at = at,
		vel = vel,
		size = size * 0.55,
		toSize = size * 0.12,
		life = life,
		colors = if isHot(look)
			then { hotOf(look, 0.6), look.neon, look.pal.edge:Lerp(BLACK, 0.4) }
			else { look.pal.core, look.neon },
		alpha = { 0.05, 0.3, 1 },
		rise = 3,
		drag = 2,
		minor = true,
	})
end

-- What the weapon's heat leaves on the ground for `stay` seconds (Rare and up): the ground burnt dark, cracks
-- glowing and cooling, embers climbing out of them, a wisp of smoke.
local function scorch(c: ArtKit.Ctx, look: Look, g: FX.Ground, r: number, stay: number)
	if not g.hit or not ArtKit.seen(c, g.pos) then
		return
	end
	local yaw = math.random() * TAU
	if isHot(look) then
		FX.mesh("decal", {
			tex = "scorch",
			cf = FX.onGround(g, yaw),
			size = Vector3.new(r * 2.4, 0.05, r * 2.4),
			color = Color3.fromRGB(28, 22, 20),
			t = 0.15,
			toT = 1,
			fadeAt = 0.7,
			life = stay + 0.6,
		})
	end
	if ArtKit.has("ak_crack") then
		FX.mesh("ak_crack", {
			cf = FX.onGround(g, yaw) + g.normal * 0.06,
			size = Vector3.new(r * 1.2, 0.1, r * 1.2),
			toSize = Vector3.new(r * 2, 0.1, r * 2),
			color = hotOf(look, 0.4),
			toColor = look.neon,
			t = 0.05,
			toT = 1,
			fadeAt = 0.5,
			life = stay,
			sizeEase = "expo",
		})
	else
		FX.mesh("decal", {
			tex = "crack",
			cf = FX.onGround(g, yaw),
			size = Vector3.new(r * 2, 0.05, r * 2),
			color = look.neon,
			glow = 2,
			t = 0,
			toT = 1,
			fadeAt = 0.5,
			life = stay,
		})
	end
	local others = not c.mine
	local nextAt, nextSmoke = 0, stay * 0.25
	run(others, stay * 0.8, function(e)
		if e < nextAt then
			return
		end
		nextAt = e + 0.11 / math.max(FX.quality(), 0.35)
		local p = ArtKit.inDisc(g.pos, r * 0.8) + g.normal * 0.2
		ember(look, p, UP * rnd(2, 5) + VolumeFX.dir(0) * 1.2, rnd(0.3, 0.5), rnd(0.6, 1.1))
		if e >= nextSmoke then
			nextSmoke = e + stay * 0.4
			smoke(c, look, g.pos + g.normal * 0.5, 1, 0.3)
		end
	end)
end

-- ------------------------------------------------------------------ the bolt

type Piece = { part: BasePart, off: CFrame, t0: number, glow: boolean }
type Bolt = {
	pieces: { Piece },
	len: number, -- nock to tip (studs); its -Z is the way it points, its middle is its CFrame
	headLen: number,
	w: number, -- the shaft's thickness
	trail: Trail?,
	cone: BasePart?, -- the pressure cone a Pinning Bolt flies in
	cf: CFrame,
	others: boolean,
	gone: boolean,
}
type BoltOpts = {
	len: number,
	heat: number, -- 0 cold iron .. 1 glowing: how hot it left the rail
	others: boolean,
	buried: boolean?, -- its head is inside something: no tip glow, no halo
	stake: boolean?, -- the Pinning Bolt's stake: an iron rod with a cap, hot where it meets the ground
	cone: boolean?, -- the Pinning Bolt's pressure cone
	trail: boolean?,
}

-- How long a bolt is drawn: sized to read from 12 studs behind, never as small as the real thing.
local function boltLen(tier: number, heavy: boolean): number
	return by(tier, 3, 3.3, 3.6, 4.1, 4.6) * (if heavy then 1.5 else 1)
end

local function addPiece(b: Bolt, part: BasePart, off: CFrame, t: number, glow: boolean?)
	local t0 = faded(b.others, t)
	part.Name = "EB_Bolt"
	part.Transparency = t0
	table.insert(b.pieces, { part = part, off = off, t0 = t0, glow = glow == true })
end

local function poseBolt(b: Bolt, cf: CFrame)
	b.cf = cf
	for _, p in b.pieces do
		p.part.CFrame = cf * p.off
	end
end

local function destroyBolt(b: Bolt)
	if b.gone then
		return
	end
	b.gone = true
	for _, p in b.pieces do
		p.part:Destroy()
	end
	table.clear(b.pieces)
end

-- The bolt itself: a thick shaft, an iron collar, a broad flat iron head, three stubby vanes; hot iron glows at
-- the tip inside a half-clear halo, and a bolt off a hot rail wears a glowing sheath.
local function makeBolt(look: Look, tier: number, o: BoltOpts): Bolt
	local L = o.len
	local hot = isHot(look)
	local heat = math.clamp(o.heat, 0, 1)
	local pal = look.pal
	local w = if o.stake then by(tier, 0.4, 0.45, 0.5, 0.58, 0.66) else math.max(0.3, L * 0.095)
	local headLen = if o.stake then math.min(L * 0.2, 1.3) else L * 0.32
	local headW = if o.stake then w * 2.4 else math.max(0.8, L * 0.26)
	local b: Bolt = {
		pieces = {},
		len = L,
		headLen = headLen,
		w = w,
		cf = CFrame.identity,
		others = o.others,
		gone = false,
	}
	local cylinder = Enum.PartType.Cylinder
	local sideways = CFrame.Angles(0, math.pi / 2, 0) -- a cylinder runs along its X
	local shaft = own(
		cylinder,
		Vector3.new(L - headLen * 0.7, w, w),
		if o.stake then IRON:Lerp(BLACK, 0.25) elseif hot then CHAR else pal.edge:Lerp(BLACK, 0.3),
		if o.stake then Enum.Material.Metal else Enum.Material.Wood
	)
	addPiece(b, shaft, CFrame.new(0, 0, headLen * 0.35) * sideways, 0)
	addPiece(
		b,
		own(cylinder, Vector3.new(L * 0.07, w * 1.7, w * 1.7), IRON, Enum.Material.Metal),
		CFrame.new(0, 0, -L / 2 + headLen * 0.95) * sideways,
		0
	)
	-- the head: the kit's spike (its +Y is the point) pressed flat into a broadhead
	local headAt = CFrame.new(0, 0, -L / 2 + headLen / 2)
	local nose = CFrame.Angles(-math.pi / 2, 0, 0) -- +Y onto -Z
	local head = kitOwn(
		"ak_spike",
		Vector3.new(headW, headLen, headW * 0.42),
		if hot then IRON else pal.core:Lerp(IRON, 0.5),
		Enum.Material.Metal
	)
	if head then
		addPiece(b, head, headAt * nose, 0)
	else
		addPiece(
			b,
			own(
				Enum.PartType.Block,
				Vector3.new(headW * 0.7, headW * 0.3, headLen),
				IRON,
				Enum.Material.Metal
			),
			headAt,
			0
		)
	end
	local glows = not o.buried and (hot or tier >= 3)
	if glows then
		local tipAt = CFrame.new(0, 0, -L / 2 + headLen * 0.3)
		local glowColor = hotOf(look, heat * 0.35)
		local tip = kitOwn(
			"ak_spike",
			Vector3.new(headW * 0.72, headLen * 0.62, headW * 0.62),
			glowColor,
			NEON
		)
		if tip then
			addPiece(b, tip, tipAt * nose, 0.1, true)
		end
		-- (opaque Neon balls draw as flat discs: the halo is half clear round the brighter tip)
		local d = headW * (1.5 + heat)
		addPiece(
			b,
			own(Enum.PartType.Ball, Vector3.one * d, look.neon, NEON),
			tipAt,
			0.74 - 0.24 * heat,
			true
		)
	end
	if heat >= 0.6 and (hot or tier >= 3) then
		addPiece(
			b,
			own(cylinder, Vector3.new(L - headLen, w * 2, w * 2), look.neon, NEON),
			CFrame.new(0, 0, headLen * 0.5) * sideways,
			0.62 - 0.2 * (heat - 0.6) / 0.4,
			true
		)
	end
	if o.stake then
		-- a flat cap where it was struck, and the iron glowing where it went into the ground
		addPiece(
			b,
			own(Enum.PartType.Block, Vector3.new(w * 2, w * 2, w * 0.7), IRON, Enum.Material.Metal),
			CFrame.new(0, 0, L / 2 - w * 0.35),
			0
		)
		if hot or tier >= 3 then
			addPiece(
				b,
				own(cylinder, Vector3.new(L * 0.22, w * 1.6, w * 1.6), look.neon, NEON),
				CFrame.new(0, 0, -L / 2 + headLen + L * 0.11) * sideways,
				0.3,
				true
			)
		end
	end
	local vaneH, vaneL = L * 0.13, L * 0.24
	local vaneColor = if hot then pal.edge:Lerp(pal.mid, 0.3) else pal.mid
	for k = 0, if o.stake then -1 else 2 do
		addPiece(
			b,
			own(
				Enum.PartType.Block,
				Vector3.new(0.08, vaneH, vaneL),
				vaneColor,
				Enum.Material.SmoothPlastic
			),
			CFrame.new(0, 0, L / 2 - vaneL / 2 - L * 0.03)
				* CFrame.Angles(0, 0, k * TAU / 3)
				* CFrame.new(0, vaneH / 2 + w * 0.35, 0),
			0
		)
	end
	if o.cone then
		-- the pressure the heavy bolt pushes: a flat clear cone, its narrow end on the point, tinted so it shows on
		-- pale ground
		local cone = kitOwn(
			"ak_funnel",
			Vector3.new(L * 0.62, L * 0.85, L * 0.26),
			look.neon:Lerp(pal.core, 0.45),
			GLASS
		)
		if cone then
			addPiece(
				b,
				cone,
				CFrame.new(0, 0, -L / 2 + L * 0.3) * CFrame.Angles(math.pi / 2, 0, 0),
				0.35,
				true
			)
			b.cone = cone
		end
	end
	if o.trail then
		-- a thin hot trail (additive trails wash any colour out to cream over sand and sky: low emission)
		local tw = math.max(0.4, w * 1.5)
		local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
		a0.Position, a1.Position = Vector3.new(0, tw / 2, 0), Vector3.new(0, -tw / 2, 0)
		a0.Parent, a1.Parent = shaft, shaft
		local tr = Instance.new("Trail")
		tr.Attachment0, tr.Attachment1 = a0, a1
		tr.Lifetime = 0.13 + 0.07 * heat
		tr.FaceCamera = true
		tr.LightEmission = 0.4
		tr.LightInfluence = 0.2
		tr.Color = ColorSequence.new(pal.core:Lerp(pal.mid, 0.5 + 0.3 * heat), pal.edge)
		tr.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, faded(o.others, 0.25)),
			NumberSequenceKeypoint.new(1, 1),
		})
		tr.WidthScale = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(1, 0.15),
		})
		tr.Enabled = false -- (it grows in a moment after the release: at full size from the rail it hides the shooter)
		tr.Parent = shaft
		b.trail = tr
	end
	for _, p in b.pieces do
		p.part.Parent = FX.folder()
	end
	return b
end

-- A bolt that has stopped: its glow cools over `cool` seconds, it stays `rest`, fades and is gone. `ride` gives
-- its place each frame when it sits in something that moves (nil: it stays where it is).
local function leaveBolt(b: Bolt, rest: number, cool: number, ride: (() -> CFrame?)?)
	local fade = 0.3
	run(b.others, rest + fade, function(e)
		if b.gone then
			return
		end
		if ride then
			local cf = ride()
			if not cf then
				destroyBolt(b)
				return
			end
			poseBolt(b, cf)
		end
		local out = math.clamp((e - rest) / fade, 0, 1)
		local cooled = math.clamp(e / math.max(cool, 0.05), 0, 1)
		for _, p in b.pieces do
			local k = if p.glow then math.max(cooled, out) else out
			p.part.Transparency = p.t0 + (1 - p.t0) * k
		end
	end)
	later(rest + fade + 0.05, function()
		destroyBolt(b)
	end)
end

-- A stuck bolt judders about its point and comes to rest (heavier and shorter than a knife's quiver).
local function judder(b: Bolt, base: CFrame, tip: Vector3, side: Vector3, swing: number)
	run(b.others, 0.3, function(e)
		if b.gone then
			return
		end
		local a = swing * math.exp(-e * 13) * math.sin(e * 55)
		poseBolt(b, CFrame.new(tip) * CFrame.fromAxisAngle(side, a) * CFrame.new(-tip) * base)
	end)
end

-- Where a bolt pointing along `axis` sits with its point at `tip`.
local function boltAt(tip: Vector3, axis: Vector3, len: number): CFrame
	local mid = tip - axis * len / 2
	return CFrame.lookAt(mid, mid + axis, if math.abs(axis.Y) > 0.98 then Vector3.xAxis else UP)
end

-- ------------------------------------------------------------------ the held crossbow

-- The held crossbow's muzzle, the butt of its stock, and the part itself (the weapon's long side is its rail;
-- the end nearer the aim is the muzzle). Without a model: a line through the left hand.
local function rail(c: Ctx): (Vector3, Vector3, BasePart?)
	local held = c.held
	if held and held.Parent then
		for _, ch in held:GetChildren() do
			if ch:IsA("BasePart") then
				local size = ch.Size
				local cf = ch.CFrame
				local axis = cf.LookVector
				local half = size.Z / 2
				if size.X > size.Z and size.X > size.Y then
					axis, half = cf.RightVector, size.X / 2
				elseif size.Y > size.Z and size.Y > size.X then
					axis, half = cf.UpVector, size.Y / 2
				end
				if axis:Dot(c.dir) < 0 then
					axis = -axis
				end
				return ch.Position + axis * half, ch.Position - axis * half, ch
			end
		end
	end
	local from = RangedKit.muzzle(c)
	return from + c.dir * 1.5, from - c.dir * 1.2, nil
end

-- The rail glows with the heat of the shots that left it and cools over `life` (hot iron; a plain crossbow's
-- rail only glints).
local function railGlow(c: Ctx, heat: number, life: number)
	local tip, stock, part = rail(c)
	if not part or not ArtKit.seen(c, tip) then
		return
	end
	local look = c.look
	local len = (tip - stock).Magnitude
	local along = part.CFrame:VectorToObjectSpace(norm(tip - stock, c.dir))
	local up = part.CFrame:VectorToObjectSpace(UP)
	up = norm(up - along * up:Dot(along), Vector3.yAxis)
	-- along the top of the stock, from its middle to the muzzle
	local top = math.abs(part.Size:Dot(up)) / 2
	local off = CFrame.lookAt(Vector3.zero, along, up) + along * len * 0.22 + up * top * 0.5
	FX.mesh("block", {
		follow = part,
		cf = off,
		size = Vector3.new(0.24 + 0.14 * heat, 0.26 + 0.1 * heat, len * 0.5),
		color = hotOf(look, heat * 0.35),
		toColor = look.neon:Lerp(BLACK, 0.3),
		t = 0.55 - 0.45 * heat,
		toT = 1,
		fadeAt = 0.25,
		life = life,
	})
	if heat >= 0.6 then
		FX.mesh("ball", {
			follow = part,
			cf = off + along * len * 0.25,
			size = Vector3.one * (0.9 + 0.5 * heat),
			toSize = Vector3.one * 0.5,
			color = look.neon,
			t = 0.6,
			toT = 1,
			life = life * 0.7,
		})
	end
end

-- ------------------------------------------------------------------ the release (every shot)

type KickOpts = {
	heat: number, -- 0..1: how hot the rail is as this shot leaves
	punch: string?, -- the screen beat (nil: none)
	glow: number?, -- seconds the rail's heat stays on it after this shot
	wide: number?, -- the kick's bar this many times wider (a volley's last shot)
}

-- The string snaps the prod forward: a hard flat bar of air across the line with the weapon's hot colour inside
-- it, a chevron leaving down the line, smoke kicked back off the stock, sparks off the rail. `power` 1 is a
-- regular shot.
local function kick(c: Ctx, power: number, o: KickOpts)
	if not ArtKit.root(c) then
		return
	end
	local tip, stock = rail(c)
	if not ArtKit.seen(c, tip) then
		return
	end
	local look, tier, pal = c.look, c.tier, c.pal
	local hot = isHot(look)
	local dir = c.dir
	local _, right = ArtKit.basis(c)
	local s = scale(tier) * power
	local to = RangedKit.origin(c)
	local air = pal.core:Lerp(pal.mid, 0.35)
	local across = 5.4 * s * (o.wide or 1)
	-- the kick: flat, hard, across the line (wide enough to show either side of the shooter from behind)
	bar(tip + dir * 0.3, right, 1.2, across, 0.3 * s, 0.26 * s, WHITE, air, NEON, 0.3, 0.12)
	bar(
		tip + dir * 0.3,
		right,
		0.8,
		across * 0.7,
		0.24 * s,
		0.24 * s,
		hotOf(look, 0.4),
		look.neon,
		NEON,
		0.1,
		0.18
	)
	-- the prod's shape leaving down the line, from over the muzzle out past the shooter's own outline
	chevron({
		apex = to + dir * 2 * s + UP * 1.1 * s,
		dir = dir,
		side = right,
		len = 2.3 * s,
		half = 2 * s,
		w = 0.44 * s,
		h = 0.24 * s,
		color = if tier >= 3 then hotOf(look, 0.4) else WHITE,
		toColor = if tier >= 3 then look.neon else air,
		t0 = if tier >= 3 then 0.15 else 0.3,
		life = 0.2,
		push = 5 * s,
	})
	-- a glint where the bolt left
	FX.mesh("ball", {
		cf = CFrame.new(tip),
		size = Vector3.one * 0.3,
		toSize = Vector3.one * 1.2 * s,
		color = hotOf(look, 0.5),
		toColor = look.neon,
		t = 0.15,
		toT = 1,
		fadeAt = 0.3,
		life = 0.1,
		ease = "expo",
	})
	smoke(c, look, stock + UP * 0.3 - dir * 0.3, 1, math.min(0.34 * s, 0.5))
	sparks(look, c.mine, tip, dir * 0.8 + UP * 0.7, 15, 3 + 2 * power, 0.3 * s, power <= 1)
	railGlow(c, o.heat, o.glow or 0.35)
	if tier >= 2 then
		-- the garnish as a second body: sparks dragged down the line behind the bolt
		sparks(look, c.mine, to + dir * 2, dir, 30, 3 * power, 0.26 * s, true)
	end
	if tier >= 3 then
		-- the element on the release: hot iron vents flat out of both sides of the rail and hangs there
		for sgn = -1, 1, 2 do
			for _ = 1, ArtKit.n(c, 2 * power, tip, 1) do
				ember(
					look,
					tip + right * 0.4 * sgn,
					right * sgn * rnd(7, 12) * s + dir * rnd(1, 4) + UP * rnd(0, 2),
					rnd(0.45, 0.7) * s,
					rnd(0.5, 0.9)
				)
			end
		end
		if hot then
			ArtKit.light(tip, pal.mid, 10 * s, 1.6, 0.14)
		end
	end
	if tier >= 4 then
		-- a white-hot heart for a frame or two, and a second wider bar
		FX.mesh("ball", {
			cf = CFrame.new(tip + dir * 0.6),
			size = Vector3.one * 0.6 * s,
			toSize = Vector3.one * 2.2 * s,
			color = WHITE,
			toColor = look.neon,
			t = 0,
			toT = 1,
			life = 0.07,
			ease = "expo",
		})
		bar(
			tip + dir * 0.9,
			right,
			2,
			across * 1.5,
			0.3 * s,
			0.26 * s,
			hotOf(look, 0.5),
			look.neon,
			NEON,
			0.2,
			0.2,
			0.03
		)
	end
	if o.punch then
		ArtKit.punch(c, tip, o.punch, pal.mid)
	end
end

-- ------------------------------------------------------------------ the skills

-- Anticipation: braced. Dust under the stance, a chevron of air closing in over the muzzle, a glint growing on
-- the bolt in the rail; Uncommon scrapes sparks off the rail while it winds; Rare and up charge the body and the
-- rail starts to glow.
local function brace(c: Ctx, seconds: number, power: number)
	local look, tier, pal = c.look, c.tier, c.pal
	ArtKit.cue(c, 0.03, function()
		local root = ArtKit.root(c)
		if not root or not ArtKit.seen(c, root.Position) then
			return
		end
		local left = math.max(0.08, seconds - math.max(c.late, 0.03))
		local s = scale(tier) * power
		local g = ArtKit.ground(c, root.Position)
		ArtKit.sheet(c, g.pos + UP * 0.4, T.dustSoft, 1, soil(g), 0.3 + 0.06 * tier)
		local tip, _, part = rail(c)
		local _, right = ArtKit.basis(c)
		chevron({
			apex = tip + c.dir * 1.5 * s + UP * 1.7 * s,
			dir = c.dir,
			side = right,
			len = 2.2 * s,
			half = 3 * s,
			toHalf = 0.7 * s,
			w = 0.26 * s,
			h = 0.2 * s,
			color = if tier >= 3 then look.neon else pal.core:Lerp(pal.mid, 0.35),
			toColor = if tier >= 3 then hotOf(look, 0.4) else pal.mid,
			t0 = 0.85,
			life = left,
			push = -0.8 * s,
			ease = "in",
			hold = true,
		})
		if part then
			FX.mesh("ball", {
				follow = part,
				cf = CFrame.new(part.CFrame:VectorToObjectSpace(tip - part.Position)),
				size = Vector3.one * 0.2,
				toSize = Vector3.one * (0.6 + 0.12 * tier) * power,
				color = look.neon,
				toColor = hotOf(look, 0.5),
				t = 0.5,
				toT = 0.1,
				life = left,
				ease = "in",
			})
		end
		if tier >= 2 then
			ArtKit.every(c, left - 0.03, 0.09, function()
				local at = rail(c)
				sparks(look, c.mine, at, VolumeFX.dir(0.6), 7, 1, 0.24, true)
			end)
		end
		if tier >= 3 then
			railGlow(c, 0.3, left + 0.1)
		end
	end)
	if tier >= 3 then
		ArtKit.charge(
			c,
			{ color = pal.mid, seconds = seconds, strength = by(tier, 0, 0, 0.4, 0.7, 0.85) }
		)
	end
end

-- Aftermath: the rail smokes and ticks as it cools; a rarer crossbow's heat hangs round the muzzle a while.
local function vent(c: Ctx, at: number, stay: number)
	local look, tier = c.look, c.tier
	ArtKit.cue(c, at, function()
		local root = ArtKit.root(c)
		if not root or not ArtKit.seen(c, root.Position) then
			return
		end
		local tip = rail(c)
		local g = ArtKit.ground(c, root.Position + c.dir * 2.5)
		ArtKit.sheet(c, g.pos + UP * 0.5, T.dustSoft, 1, soil(g), 0.3 + 0.03 * tier)
		smoke(c, look, tip + UP * 0.3, 1, 0.34 * scale(tier))
		sparks(look, c.mine, tip, UP * 0.6 + c.dir * 0.4, 6, by(tier, 2, 3, 4, 5, 6), 0.22, true)
		if tier < 3 or stay <= 0 then
			return
		end
		railGlow(c, 0.7, stay)
		local nextSmoke = stay * 0.3
		ArtKit.every(c, stay * 0.85, 0.12, function(e)
			local from = rail(c)
			ember(
				look,
				from + VolumeFX.dir(0) * 0.5,
				UP * rnd(2, 4) + VolumeFX.dir(0) * 1.5,
				rnd(0.3, 0.5),
				rnd(0.6, 1)
			)
			if e >= nextSmoke then
				nextSmoke = e + stay * 0.35
				smoke(c, look, from + UP * 0.3, 1, 0.26)
			end
		end)
	end)
end

-- Which shot of a burst each bolt is (the flight is told only the move): counted per shooter from the cast.
local burstOf: { [Instance]: { n: number, shots: number } } = setmetatable({}, { __mode = "k" }) :: any

-- Z, Bolt Burst: three shots, each its own kick a step bigger, the lever racking between them (a tick of sparks
-- and a short hot bar along the stock), the rail hotter with every bolt. Each shot leaves a chevron standing a
-- step further down the line and a step higher, so three stand nested there after the third; the third kicks
-- twice as wide and vents the rail.
local function boltBurst(c: Ctx)
	local spec = c.spec
	local look, tier, pal = c.look, c.tier, c.pal
	local p = spec.projectile
	local shots = if p then math.max(1, p.shots) else 3
	local spacing = if p then p.spacing else 0.12
	local H = spec.hitAt
	local s = scale(tier)
	burstOf[c.model] = { n = 0, shots = shots }
	brace(c, H, 1)
	local stay = by(tier, 0.5, 1, 2, 2.5, 3)
	for i = 1, shots do
		local last = i == shots
		local power = 1 + 0.2 * (i - 1)
		ArtKit.cue(c, H + (i - 1) * spacing, function()
			local root = ArtKit.root(c)
			if not root then
				return
			end
			kick(c, power, {
				heat = i / shots,
				glow = if last then stay else spacing + 0.15,
				punch = if last
					then by(tier, "light", "skill", "heavy", "heavy", "finisher")
					else "light",
				-- the last shot: the whole line kicks, a flat shock this many studs across
				wide = if last then by(tier, 7, 9, 11, 14, 17) / (5.4 * s * power) else nil,
			})
			local to = RangedKit.origin(c)
			if not ArtKit.seen(c, to) then
				return
			end
			local _, right = ArtKit.basis(c)
			local dir = c.dir
			-- this shot's chevron, left standing a step further out, a step higher and a step bigger
			local hotter = i / shots
			chevron({
				apex = to + dir * (2.5 + 3 * i) * s + UP * (1 + 0.3 * i) * s,
				dir = dir,
				side = right,
				len = (2.2 + 0.8 * i) * s,
				half = (2 + 1 * i) * s,
				w = (0.4 + 0.1 * i) * s,
				h = 0.26 * s,
				color = if tier >= 3 then hotOf(look, 0.15 + 0.3 * hotter) else WHITE,
				toColor = if tier >= 3 then look.neon else pal.mid,
				t0 = if tier >= 3 then 0.1 else 0.3,
				life = 0.3 + 0.08 * (shots - i) + (if last then 0.15 else 0),
				push = 1.5 * s,
			})
			if not last then
				return
			end
			-- the third: dust blown along the ground, the garnish thrown, the ground marked
			local g = ArtKit.ground(c, root.Position + dir * 2)
			ArtKit.sheet(c, g.pos + UP * 0.5, T.dustSoft, 1, soil(g), 0.4 + 0.05 * tier)
			if tier >= 2 then
				sparks(look, c.mine, to, dir + UP * 0.5, 20, 8, 0.32 * s)
				if g.hit and ArtKit.seen(c, g.pos) then
					FX.mesh("decal", {
						tex = "crack",
						cf = FX.onGround(g, math.random() * TAU),
						size = Vector3.new(4.4 * s, 0.05, 4.4 * s),
						color = g.color:Lerp(BLACK, 0.6),
						t = 0.25,
						toT = 1,
						fadeAt = 0.6,
						life = 1.1,
					})
				end
			end
			if tier >= 3 then
				-- the element bursts and stays: the hot rail vents, and the ground under the muzzle is left scorched
				local tip = rail(c)
				smoke(c, look, tip + UP * 0.4, 1, 0.5 * s)
				for _ = 1, ArtKit.n(c, 8, tip, 3) do
					ember(
						look,
						tip + VolumeFX.dir(0) * 0.4,
						(dir * 0.6 + VolumeFX.dir(0.4)) * rnd(5, 11),
						rnd(0.5, 0.8) * s,
						stay * rnd(0.4, 0.7)
					)
				end
				scorch(c, look, g, 2.2 * s, stay)
			end
			if tier >= 4 then
				-- an echo of the last chevron, half again as big (a fat white ring here whited out the view)
				chevron({
					apex = to + dir * (4 + 3 * shots) * s + UP * (1.4 + 0.3 * shots) * s,
					dir = dir,
					side = right,
					len = (2.2 + 0.8 * shots) * s * 1.5,
					half = (2 + 1 * shots) * s * 1.5,
					w = 0.6 * s,
					h = 0.3 * s,
					color = hotOf(look, 0.5),
					toColor = look.neon,
					t0 = 0.3,
					life = 0.5,
					push = 3 * s,
					delay = 0.06,
				})
			end
		end)
		if not last then
			-- the mechanism racks the next bolt
			ArtKit.cue(c, H + (i - 0.5) * spacing, function()
				local tip, stock = rail(c)
				if not ArtKit.seen(c, tip) then
					return
				end
				local _, right = ArtKit.basis(c)
				sparks(look, c.mine, (tip + stock) / 2, right + UP * 0.6, 9, 2, 0.24, true)
				bar(
					(tip + stock) / 2 + UP * 0.25,
					c.dir,
					0.6,
					2.2 * s,
					0.16,
					0.16,
					hotOf(look, 0.4),
					look.neon,
					NEON,
					0.2,
					0.07
				)
			end)
		end
	end
	vent(c, H + (shots - 1) * spacing + 0.2, stay)
end

-- X, Pinning Bolt: a long steady aim (the chevron closes over the muzzle, the bolt in the rail glows, the body
-- charges), a breath (one hard glint), then one heavy shot: the widest kick, three chevrons leaving down the
-- line one behind the other, smoke thrown back past the shoulder and out both sides, the ground under the line
-- scuffed and burnt. The bolt, its stake and the cracks are the flight's and the hit's.
local function pinningBolt(c: Ctx)
	local spec = c.spec
	local look, tier, pal = c.look, c.tier, c.pal
	local H = spec.hitAt
	local s = scale(tier)
	local stay = by(tier, 0.5, 1, 2.2, 2.6, 3)
	brace(c, H, 1.6)
	ArtKit.cue(c, math.max(0.04, H - 0.07), function()
		-- the breath: everything still but one glint on the bolt's head
		local tip = rail(c)
		if not ArtKit.seen(c, tip) then
			return
		end
		FX.mesh("ball", {
			cf = CFrame.new(tip),
			size = Vector3.one * 1.3 * s,
			toSize = Vector3.one * 0.3,
			color = pal.core,
			toColor = hotOf(look, 0.5),
			t = 0.1,
			toT = 0.6,
			life = 0.07,
		})
		local _, right = ArtKit.basis(c)
		bar(tip, right, 3.4 * s, 0.6, 0.14, 0.14, pal.core, hotOf(look, 0.5), NEON, 0.15, 0.07)
	end)
	ArtKit.cue(c, H, function()
		local root = ArtKit.root(c)
		if not root then
			return
		end
		kick(c, 1.8, {
			heat = 1,
			glow = stay,
			punch = by(tier, "skill", "skill", "heavy", "finisher", "finisher"),
		})
		local to = RangedKit.origin(c)
		if not ArtKit.seen(c, to) then
			return
		end
		local dir = c.dir
		local _, right = ArtKit.basis(c)
		local tip, stock = rail(c)
		local len = by(tier, 9, 11, 14, 18, 22)
		local half = by(tier, 3, 3.8, 4.8, 6.2, 7.4)
		local hotC = if tier >= 3 then look.neon else pal.mid
		-- three chevrons leaving down the line, the first the widest and highest
		for k = 1, 3 do
			chevron({
				apex = to + dir * (0.15 + 0.28 * k) * len + UP * (1.9 - 0.3 * k) * s,
				dir = dir,
				side = right,
				len = half * (1.05 - 0.2 * k),
				half = half * (1.3 - 0.27 * k),
				w = (0.62 - 0.1 * k) * s,
				h = 0.28 * s,
				color = if k == 1 then WHITE elseif tier >= 3 then hotOf(look, 0.45) else pal.core,
				toColor = hotC,
				t0 = 0.12,
				life = 0.34 + 0.06 * k,
				push = len * 0.22,
				delay = 0.03 * (k - 1),
			})
		end
		-- the recoil's smoke: back past the shoulder and flat out of both sides
		smoke(c, look, stock - dir * 0.8 + UP * 0.6, 1, 0.5 * s)
		for sgn = -1, 1, 2 do
			smoke(c, look, (tip + stock) / 2 + right * 1.2 * sgn, 1, 0.3 * s)
			sparks(look, c.mine, tip, right * sgn + dir * 0.5 + UP * 0.4, 20, 5, 0.32 * s)
		end
		local g = ArtKit.ground(c, root.Position + dir * 3)
		ArtKit.sheet(c, g.pos + UP * 0.5, T.dustSoft, 1, soil(g), 0.36 + 0.04 * tier)
		if tier >= 2 and g.hit and ArtKit.seen(c, g.pos) then
			-- the ground under the line: a long scuff the bolt's pressure leaves
			FX.mesh("decal", {
				tex = "scorch",
				cf = CFrame.lookAt(g.pos + UP * 0.05, g.pos + UP * 0.05 + dir),
				size = Vector3.new(2.6 * s, 0.05, 8 * s),
				color = if isHot(look)
					then Color3.fromRGB(30, 24, 22)
					else g.color:Lerp(BLACK, 0.5),
				t = 0.3,
				toT = 1,
				fadeAt = 0.6,
				life = 1.2 + stay * 0.5,
			})
		end
		if tier >= 3 then
			-- the element bursts and stays: a spray of embers down the first of the line, the muzzle's ground burnt
			for _ = 1, ArtKit.n(c, 10, to, 4) do
				ember(
					look,
					to + dir * rnd(0, 4) + VolumeFX.dir(0) * 0.6,
					(dir + VolumeFX.dir(0.3) * 0.7) * rnd(6, 16),
					rnd(0.5, 0.9) * s,
					stay * rnd(0.35, 0.7)
				)
			end
			scorch(c, look, ArtKit.ground(c, root.Position + dir * 2), 2.4 * s, stay)
			ArtKit.light(tip, pal.mid, 16 * s, 3, 0.2)
		end
		if tier >= 4 then
			ArtKit.flare(c, to + dir * 2, 2.6 * s, look.neon, 0.1)
			-- an echo of the first chevron, half again as big (a fat white ring here whited out the view)
			chevron({
				apex = to + dir * 0.25 * len + UP * 2.4 * s,
				dir = dir,
				side = right,
				len = half * 1.2,
				half = half * 1.5,
				w = 0.6 * s,
				h = 0.3 * s,
				color = hotOf(look, 0.5),
				toColor = look.neon,
				t0 = 0.3,
				life = 0.5,
				push = len * 0.3,
				delay = 0.08,
			})
			ArtKit.bloom(0.5, 0.03, 0.08, 0.4)
		end
	end)
	vent(c, H + 0.22, stay)
end

-- ------------------------------------------------------------------ landings

-- The ground's height under `pos`, looking through fighters.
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

-- What a bolt ran into: the solid thing across its line, else the ground just under it, else nothing (it ran
-- out of range in the air).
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
	if g.hit and at.Y - g.pos.Y < 2.6 then
		return g.pos, g.normal
	end
	return nil, UP
end

-- A bolt out of range in the air: it noses over, falls, lies there and fades.
local function drop(b: Bolt, at: Vector3, dir: Vector3)
	local pos = at
	local vel = dir * 30
	local floorY = floorUnder(at) + b.w * 0.6
	local lastE = 0
	local done = false
	local handle: FX.TickHandle? = nil
	handle = run(b.others, 3, function(e)
		if done or b.gone then
			return
		end
		local dt = math.min(e - lastE, 0.05)
		lastE = e
		vel += Vector3.new(0, -GRAVITY * dt, 0)
		pos += vel * dt
		if pos.Y <= floorY then
			done = true
			pos = Vector3.new(pos.X, floorY, pos.Z)
			poseBolt(b, CFrame.lookAt(pos, pos + flat(vel, dir)))
			leaveBolt(b, 0.8, 0.3)
			if handle then
				handle.stop()
			end
			return
		end
		poseBolt(b, CFrame.lookAt(pos, pos + norm(vel, dir)))
	end)
	later(3.1, function()
		if not done then
			destroyBolt(b)
		end
	end)
end

-- The landing in the world: the bolt buried to its collar, a bite of flat air across it, sparks and chips thrown
-- back, a puff of smoke; Uncommon cracks the ground; at Rare the heat stays (a glowing scorch, embers, a wisp of
-- smoke) and the head cools slowly.
local function land(f: Flight, b: Bolt, at: Vector3, dir: Vector3, heavy: boolean)
	local look, tier, mine = f.look, f.tier, f.mine
	local c = ctxOf(mine, at, look)
	local s = scale(tier) * (if heavy then 1.4 else 1)
	local where, normal = surface(at, dir, f.owner)
	if b.cone then
		b.cone.Transparency = 1
	end
	if not where then
		drop(b, at, dir)
		return
	end
	local hitAt = where :: Vector3
	-- a bolt that skims in low noses down into the ground
	local axis = if dir:Dot(-normal) < 0.5 then norm(dir - normal * 0.85, dir) else dir
	local tip = hitAt + axis * b.headLen * 0.85
	local base = boltAt(tip, axis, b.len)
	poseBolt(b, base)
	local side = norm(axis:Cross(normal), norm(axis:Cross(UP), Vector3.xAxis))
	judder(b, base, hitAt, side, if heavy then 0.07 else 0.11)
	local rest = by(tier, 1.1, 1.4, 2, 2.6, 3) * (if heavy then 1.3 else 1)
	local stay = by(tier, 0.3, 0.4, 1.8, 2.3, 2.8) * (if heavy then 1.2 else 1)
	leaveBolt(b, rest, stay)
	local g: FX.Ground = {
		pos = hitAt,
		normal = normal,
		material = Enum.Material.Slate,
		color = FX.ground(hitAt + normal, f.owner, 8).color,
		hit = true,
	}
	local out = norm(normal - dir * 0.5, normal)
	bar(
		hitAt + normal * 0.2,
		side,
		0.8,
		3.2 * s,
		0.3 * s,
		0.26 * s,
		WHITE,
		look.pal.mid,
		NEON,
		0.3,
		0.16,
		nil,
		normal
	)
	sparks(look, mine, hitAt + normal * 0.25, out, 17, by(tier, 4, 5, 7, 9, 11), 0.32 * s)
	WaterFX.rocks({
		at = hitAt + normal * 0.3,
		dir = out,
		speed = 13,
		count = FX.count(if heavy then 6 else 3, FX.detail(hitAt, mine), 1),
		size = 0.34 * s,
		spread = 0.7,
		color = g.color,
		rest = 0.9,
		minor = not heavy,
	})
	smoke(c, look, hitAt + normal * 0.5, 1, 0.34 * s)
	ArtKit.sheet(c, hitAt + normal * 0.4, T.dustSoft, 1, soil(g), 0.3 * s)
	if tier >= 2 and ArtKit.seen(c, hitAt) then
		FX.mesh("decal", {
			tex = "crack",
			cf = FX.onGround(g, math.random() * TAU),
			size = Vector3.new(3 * s, 0.05, 3 * s),
			color = g.color:Lerp(BLACK, 0.6),
			t = 0.25,
			toT = 1,
			fadeAt = 0.6,
			life = 1.2,
		})
	end
	if tier >= 3 then
		-- the heat bursts where it bites (a frame or two of glow) and stays
		FX.mesh("ball", {
			cf = CFrame.new(hitAt + normal * 0.3),
			size = Vector3.one * 0.5,
			toSize = Vector3.one * 2.4 * s,
			color = hotOf(look, 0.4),
			toColor = look.neon,
			t = 0.2,
			toT = 1,
			fadeAt = 0.2,
			life = 0.14,
			ease = "expo",
		})
		for _ = 1, ArtKit.n(c, by(tier, 0, 0, 5, 8, 10), hitAt, 2) do
			ember(
				look,
				hitAt + normal * 0.3,
				(out + VolumeFX.dir(0.3)) * rnd(4, 9),
				rnd(0.45, 0.75) * s,
				stay * rnd(0.4, 0.8)
			)
		end
		scorch(c, look, g, 1.5 * s, stay)
		if isHot(look) then
			ArtKit.light(hitAt + normal, look.pal.mid, 10 * s, 1.5, 0.2)
		end
	end
	if heavy then
		-- the Pinning Bolt in the ground: a second bar across the first, and the ground thrown
		bar(
			hitAt + normal * 0.2,
			norm(side:Cross(normal), dir),
			0.8,
			4.2 * s,
			0.3 * s,
			0.26 * s,
			hotOf(look, 0.4),
			look.neon,
			NEON,
			0.2,
			0.2,
			0.02,
			normal
		)
		ArtKit.punch(c, hitAt, "light", look.pal.mid)
	end
end

-- ------------------------------------------------------------------ flights

-- Where a shot ended on a fighter (the flight's end and the hit arrive as two messages, in either order): the
-- hit reads the bolt's line and the server's hold from here.
type End = { at: Vector3, dir: Vector3, move: string, hold: number, t: number }
local ends: { End } = {}

local function noteEnd(at: Vector3, dir: Vector3, move: string, hold: number)
	local now = os.clock()
	for i = #ends, 1, -1 do
		if now - ends[i].t > 3 then
			table.remove(ends, i)
		end
	end
	table.insert(ends, { at = at, dir = dir, move = move, hold = hold, t = now })
end

local function endNear(at: Vector3, window: number): End?
	local now = os.clock()
	for i = #ends, 1, -1 do
		local r = ends[i]
		if now - r.t <= window and (r.at - at).Magnitude < 9 then
			return r
		end
	end
	return nil
end

local function nothing() end

-- What a bolt leaves in the air every few studs: embers off hot iron; chevrons standing behind a Pinning Bolt.
local function wake(f: Flight, pos: Vector3, lookV: Vector3, heat: number, heavy: boolean)
	local look, tier = f.look, f.tier
	local back = pos - lookV * 1.5
	if tier >= 3 or heat >= 0.6 then
		ember(look, back, VolumeFX.dir(0.3) * 2.5, 0.4 + 0.3 * heat, 0.45 + 0.2 * heat)
	end
	if heavy then
		local side = norm(lookV:Cross(UP), Vector3.xAxis)
		local s = scale(tier)
		chevron({
			apex = pos,
			dir = lookV,
			side = side,
			len = 2.6 * s,
			half = 2.2 * s,
			w = 0.34 * s,
			h = 0.3 * s,
			color = if tier >= 3 then hotOf(look, 0.4) else WHITE,
			toColor = if tier >= 3 then look.neon else look.pal.mid,
			t0 = 0.25,
			life = 0.36,
			toHalf = 3.4 * s,
		})
		sparks(look, f.mine, back, -lookV + UP * 0.4, 8, 1, 0.24, true)
	end
end

local function flight(f: Flight): ((Vector3, boolean?, number?) -> (), () -> ())
	local look, tier, mine, others = f.look, f.tier, f.mine, f.others
	local carrier = f.part
	local origin = carrier.Position
	if FX.detail(origin, mine) <= 0 then
		return nothing, nothing -- too far away to see
	end
	local heavy = f.move == "pinning_bolt"
	local heat = if isHot(look) then 0.25 else 0
	if heavy then
		heat = 0.85
	elseif f.move == "bolt_burst" and f.owner then
		local b = burstOf[f.owner]
		if not b then
			b = { n = 0, shots = 3 }
			burstOf[f.owner] = b
		end
		b.n = b.n % b.shots + 1
		heat = math.clamp(b.n / b.shots, 0.34, 1)
	end
	local bolt = makeBolt(look, tier, {
		len = boltLen(tier, heavy),
		heat = heat,
		others = others,
		cone = heavy,
		trail = true,
	})
	-- it leaves from the rail and joins the server's line within a few studs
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
	local lookV = carrier.CFrame.LookVector
	poseBolt(bolt, CFrame.lookAt(origin + lead, origin + lead + lookV))
	local lastPos = origin
	local travelled, nextMark = 0, 4
	local gap = if heavy then 7 else 6
	local alive, landed = true, false
	local stop: () -> ()
	local ticker = run(others, 30, function(e)
		if not alive then
			return
		end
		if carrier.Parent == nil or e > 29.5 then
			stop() -- (a flight nothing ever ended)
			return
		end
		local pos = carrier.Position
		travelled += (pos - lastPos).Magnitude
		lastPos = pos
		lookV = carrier.CFrame.LookVector
		local at = pos + lead * math.exp(-e * 14)
		poseBolt(bolt, CFrame.lookAt(at, at + lookV) * CFrame.Angles(0, 0, e * 5))
		local trail = bolt.trail
		if trail and not trail.Enabled and e > 0.05 then
			trail.Enabled = true
		end
		if travelled >= nextMark then
			nextMark = travelled + gap
			if FX.detail(pos, mine) > 0 then
				wake(f, pos, lookV, heat, heavy)
			end
		end
	end)
	local stopped = false
	stop = function()
		if stopped then
			return
		end
		stopped = true
		alive = false
		ticker.stop()
		local trail = bolt.trail
		if trail then
			trail.Enabled = false
		end
		-- the landing takes the bolt over a moment later; a flight that ends without one takes it away
		later(0.2, function()
			if not landed then
				destroyBolt(bolt)
			end
		end)
	end
	local function impact(at: Vector3, onFighter: boolean?, hold: number?)
		stop()
		if landed then
			return
		end
		landed = true
		if onFighter then
			-- the hit draws the bolt left in the body (or the stake through it)
			noteEnd(at, lookV, f.move, hold or 0)
			destroyBolt(bolt)
			return
		end
		if FX.detail(at, mine) <= 0 then
			destroyBolt(bolt)
			return
		end
		local ok, err = pcall(land :: any, f, bolt, at, lookV, heavy)
		if not ok then
			destroyBolt(bolt)
			error(err, 0)
		end
	end
	return impact, stop
end

-- ------------------------------------------------------------------ hits on a body

-- A bolt left in the body it hit: buried to the collar, leaning so its shaft shows, riding the torso.
local stuckIn: { [Model]: number } = setmetatable({}, { __mode = "k" }) :: any

local function stick(
	victim: Model,
	look: Look,
	tier: number,
	dir: Vector3,
	others: boolean,
	heat: number
)
	local torso = FX.partOf(victim, "UpperTorso") or FX.rootOf(victim)
	if not torso or (stuckIn[victim] or 0) >= 3 then
		return
	end
	stuckIn[victim] = (stuckIn[victim] or 0) + 1
	local b = makeBolt(look, tier, {
		len = boltLen(tier, false) * 0.92,
		heat = heat,
		others = others,
		buried = true,
	})
	local side = norm(dir:Cross(UP), Vector3.xAxis) * (if math.random() < 0.5 then -1 else 1)
	local axis = norm(dir + side * rnd(0.3, 0.6) - UP * rnd(0.25, 0.45), dir)
	local tip = torso.Position + axis * 0.3 + side * rnd(-0.3, 0.3) + UP * rnd(-0.2, 0.4)
	local world = boltAt(tip, axis, b.len)
	local rel = torso.CFrame:ToObjectSpace(world)
	poseBolt(b, world)
	local rest = by(tier, 1, 1.2, 1.5, 1.8, 2.1)
	leaveBolt(b, rest, 0.4, function(): CFrame?
		return if torso.Parent then torso.CFrame * rel else nil
	end)
	later(rest + 0.4, function()
		stuckIn[victim] = math.max(0, (stuckIn[victim] or 1) - 1)
	end)
end

-- The hit's own look on a body: a hard flat bar across it, a chevron punched out the far side, sparks and smoke
-- back toward the shooter; at Rare the wound sears and smokes.
local function strike(
	c: ArtKit.Ctx,
	look: Look,
	tier: number,
	at: Vector3,
	dir: Vector3,
	size: number
)
	local side = norm(dir:Cross(UP), Vector3.xAxis)
	local front = at - dir * 0.9
	bar(front, side, 0.8, size * 1.25, 0.34, 0.36, WHITE, look.pal.mid, NEON, 0.3, 0.14)
	bar(front, side, 0.5, size * 0.8, 0.24, 0.26, hotOf(look, 0.4), look.neon, NEON, 0.1, 0.18)
	chevron({
		apex = at + dir * (1.2 + size * 0.35),
		dir = dir,
		side = side,
		len = size * 0.5,
		half = size * 0.42,
		w = 0.3,
		h = 0.3,
		color = if tier >= 3 then hotOf(look, 0.4) else WHITE,
		toColor = if tier >= 3 then look.neon else look.pal.mid,
		t0 = 0.15,
		life = 0.22,
		push = size * 0.5,
	})
	sparks(look, c.mine, front, -dir + UP * 0.7, 16, by(tier, 4, 5, 6, 8, 10), 0.32)
	smoke(c, look, front + UP * 0.3, 1, 0.3)
end

-- The wound sears (Rare and up): a glow for a frame or two, embers climbing off the body, a wisp of smoke.
local function sear(c: ArtKit.Ctx, look: Look, tier: number, victim: Model, at: Vector3)
	local stay = by(tier, 0, 0, 1.6, 2.2, 2.8)
	FX.mesh("ball", {
		cf = CFrame.new(at),
		size = Vector3.one * 0.6,
		toSize = Vector3.one * by(tier, 0, 0, 2.6, 3.4, 4),
		color = hotOf(look, 0.4),
		toColor = look.neon,
		t = 0.3,
		toT = 1,
		fadeAt = 0.2,
		life = 0.15,
		ease = "expo",
	})
	local torso = FX.partOf(victim, "UpperTorso") or FX.rootOf(victim)
	if not torso then
		return
	end
	local nextAt, nextSmoke = 0, stay * 0.3
	run(not c.mine, stay * 0.8, function(e)
		if e < nextAt or torso.Parent == nil then
			return
		end
		nextAt = e + 0.14 / math.max(FX.quality(), 0.35)
		ember(
			look,
			torso.Position + VolumeFX.dir(0) * 0.8,
			UP * rnd(2, 5) + VolumeFX.dir(0) * 1.5,
			rnd(0.3, 0.55),
			rnd(0.5, 0.9)
		)
		if e >= nextSmoke then
			nextSmoke = e + stay * 0.4
			smoke(c, look, torso.Position + UP * 0.8, 1, 0.28)
		end
	end)
end

-- The glowing cracks under a stake: a real mesh held as long as the stake, pulsing, then cooling away.
local function cracksUnder(
	look: Look,
	g: FX.Ground,
	r: number,
	others: boolean
): (number, number) -> ()
	local part = kitOwn("ak_crack", Vector3.new(r * 2, 0.14, r * 2), look.neon, NEON)
	local burntAt = FX.onGround(g, math.random() * TAU)
	local burntColor = Color3.fromRGB(28, 22, 20)
	local burnt: FX.Handle? = FX.mesh("decal", {
		tex = "scorch",
		cf = burntAt,
		size = Vector3.new(r * 2.6, 0.05, r * 2.6),
		color = burntColor,
		t = 0.15,
		toT = 0.15,
		life = 20,
	})
	if part then
		part.Name = "EB_BoltCracks"
		part.CFrame = FX.onGround(g, math.random() * TAU) + g.normal * 0.07
		part.Transparency = faded(others, 0.05)
		part.Parent = FX.folder()
	end
	local ended = false
	-- (e, out): e seconds held; out 0 while held, then 0..1 as it cools away (1: gone)
	return function(e: number, out: number)
		if ended then
			return
		end
		if out > 0 and burnt then
			-- the held scorch hands over to one that fades (a released mesh pops)
			FX.release(burnt)
			burnt = nil
			FX.mesh("decal", {
				tex = "scorch",
				cf = burntAt,
				size = Vector3.new(r * 2.6, 0.05, r * 2.6),
				color = burntColor,
				t = 0.15,
				toT = 1,
				life = 1.1,
			})
		end
		if part then
			local pulse = 0.5 + 0.5 * math.sin(e * 9)
			part.Color = hotOf(look, 0.45 * (1 - pulse) * (1 - out))
			part.Transparency = faded(others, 0.05 + 0.2 * pulse + (0.75 - 0.2 * pulse) * out)
		end
		if out >= 1 then
			ended = true
			if part then
				part:Destroy()
			end
			if burnt then
				FX.release(burnt)
				burnt = nil
			end
		end
	end
end

local ROOT_ATTR = "EB_S_root" -- when the server's Root on a fighter ends (server time)

-- The Pinning Bolt on a fighter: a real iron stake driven down through them into the ground, glowing cracks
-- round it, for as long as the server holds them (the Root's own end on the fighter, the hold the flight's end
-- gave, and never less than a moment).
local function stake(
	c: ArtKit.Ctx,
	victim: Model,
	look: Look,
	tier: number,
	dir: Vector3,
	rec: End?
)
	local root = FX.rootOf(victim)
	if not root then
		return
	end
	local others = not c.mine
	local s = scale(tier)
	local g = FX.ground(root.Position, victim, 14)
	local fwd = flat(dir, Vector3.new(0, 0, -1))
	local side = norm(fwd:Cross(UP), Vector3.xAxis)
	local G = g.pos + fwd * 0.5
	local axis = norm(fwd * 0.42 - UP, -UP) -- down through them, from the shooter's side
	local L = by(tier, 5.4, 6, 6.8, 7.8, 8.8)
	local b =
		makeBolt(look, tier, { len = L, heat = 0.4, others = others, buried = true, stake = true })
	local tipEnd = G + axis * b.headLen * 0.8
	local r = by(tier, 2.2, 2.8, 3.6, 4.6, 5.4)
	local DRIVE = 0.07
	local MIN, CAP, OUT = 0.6, 8, 0.45
	local root0 = root.Position
	local hold = if rec then rec.hold else 0
	local arrived = false
	local cracks: ((number, number) -> ())? = nil
	local endAt: number? = nil -- effect time the stake lets go
	local nextEmber, nextSmoke = 0, 0.5
	poseBolt(b, boltAt(tipEnd - axis * 5, axis, L))
	local function slam()
		cracks = cracksUnder(look, g, r, others)
		ArtKit.punch(c, G, by(tier, "skill", "skill", "heavy", "finisher", "finisher"), look.neon)
		-- the nail's mark: two hard bars crossing on the ground, the ground thrown up, sparks off the iron
		bar(
			G + UP * 0.2,
			side,
			1.5,
			r * 2.8,
			0.44 * s,
			0.34 * s,
			WHITE,
			look.pal.mid,
			NEON,
			0.3,
			0.2
		)
		bar(
			G + UP * 0.2,
			fwd,
			1.5,
			r * 2.2,
			0.4 * s,
			0.3 * s,
			hotOf(look, 0.4),
			look.neon,
			NEON,
			0.15,
			0.24,
			0.02
		)
		for k = 0, 3 do
			local a = k * TAU / 4 + TAU / 8
			local out = fwd * math.cos(a) + side * math.sin(a)
			chevron({
				apex = G + out * r * 0.55 + UP * 0.25,
				dir = out,
				side = norm(out:Cross(UP), side),
				len = r * 0.4,
				half = r * 0.34,
				w = 0.3 * s,
				h = 0.28 * s,
				color = if tier >= 3 then hotOf(look, 0.4) else WHITE,
				toColor = if tier >= 3 then look.neon else look.pal.mid,
				t0 = 0.15,
				life = 0.3,
				push = r * 0.6,
			})
		end
		WaterFX.rocks({
			at = G + UP * 0.3,
			dir = UP,
			speed = 22,
			count = ArtKit.n(c, by(tier, 4, 6, 8, 11, 14), G, 3),
			size = 0.5 * s,
			spread = 0.9,
			color = g.color,
			ignore = victim,
			rest = 1.2,
		})
		sparks(look, c.mine, G + UP * 0.4, UP - fwd * 0.3, 22, by(tier, 5, 7, 10, 13, 16), 0.34 * s)
		sparks(look, c.mine, root.Position, -fwd + UP * 0.6, 16, 5, 0.3 * s)
		smoke(c, look, G + UP * 0.7, 1, 0.55 * s)
		ArtKit.sheet(c, g.pos + UP * 0.4, T.dustSoft, 1, soil(g), 0.5 * s)
		ArtKit.light(G + UP, look.pal.mid, 18, 3, 0.3)
		if tier >= 4 then
			ArtKit.flare(c, G + UP * 0.6, 3 * s, look.neon, 0.1)
			-- four more chevrons between the first four, bigger and a beat later
			for k = 0, 3 do
				local a = k * TAU / 4
				local out = fwd * math.cos(a) + side * math.sin(a)
				chevron({
					apex = G + out * r * 0.7 + UP * 0.3,
					dir = out,
					side = norm(out:Cross(UP), side),
					len = r * 0.6,
					half = r * 0.5,
					w = 0.4 * s,
					h = 0.3 * s,
					color = hotOf(look, 0.5),
					toColor = look.neon,
					t0 = 0.25,
					life = 0.4,
					push = r * 0.8,
					delay = 0.05,
				})
			end
		end
	end
	local done = false
	local function finish()
		if done then
			return
		end
		done = true
		destroyBolt(b)
		if cracks then
			cracks(CAP, 1)
		end
	end
	run(others, CAP + OUT + 0.2, function(e)
		if done then
			return
		end
		if root.Parent == nil then
			finish()
			return
		end
		if e < DRIVE then
			poseBolt(b, boltAt(tipEnd - axis * 5 * (1 - e / DRIVE), axis, L))
			return
		end
		if not arrived then
			arrived = true
			slam()
		end
		-- how long: the fighter's own Root, the hold the flight's end gave, never less than a moment
		if not endAt then
			if not rec and e < 0.6 then
				rec = endNear(root0, 1.2)
				if rec then
					hold = math.max(hold, rec.hold)
				end
			end
			local untilT = victim:GetAttribute(ROOT_ATTR)
			local left = if type(untilT) == "number"
				then untilT - workspace:GetServerTimeNow()
				else 0
			local moved = (root.Position - root0) * Vector3.new(1, 0, 1)
			if (e >= MIN and e >= hold and left <= 0) or e >= CAP or moved.Magnitude > 5 then
				endAt = e
				sparks(look, c.mine, G + UP * 0.5, UP, 12, 4, 0.26)
				smoke(c, look, G + UP * 0.6, 1, 0.4 * s)
				if tier >= 3 then
					-- the heat stays where the stake stood: burnt ground, cracks cooling, embers, a wisp of smoke
					scorch(c, look, g, r * 0.55, by(tier, 0, 0, 1.8, 2.3, 2.8))
				end
			end
		end
		local out = if endAt then math.clamp((e - endAt) / OUT, 0, 1) else 0
		-- it rides the fighter's drift (a held fighter barely moves), judders as it bites, lifts as it lets go
		local drift = (root.Position - root0) * Vector3.new(1, 0, 1)
		local shake = 0.05 * math.exp(-(e - DRIVE) * 11) * math.sin((e - DRIVE) * 60)
		local tip = tipEnd + drift - axis * out * 1.2
		poseBolt(
			b,
			CFrame.new(tip)
				* CFrame.fromAxisAngle(side, shake)
				* CFrame.new(-tip)
				* boltAt(tip, axis, L)
		)
		if out > 0 then
			for _, p in b.pieces do
				p.part.Transparency = p.t0 + (1 - p.t0) * out
			end
		end
		if cracks then
			cracks(e, out)
		end
		if out >= 1 then
			finish()
			return
		end
		if out <= 0 and e >= nextEmber then
			nextEmber = e + 0.13 / math.max(FX.quality(), 0.35)
			ember(
				look,
				ArtKit.inDisc(g.pos, r * 0.8) + UP * 0.2,
				UP * rnd(2, 5) + VolumeFX.dir(0) * 1.2,
				rnd(0.3, 0.55),
				rnd(0.6, 1)
			)
			if e >= nextSmoke then
				nextSmoke = e + 0.6
				smoke(c, look, G + UP * 0.5, 1, 0.3)
			end
		end
	end)
	later(CAP + OUT + 0.3, finish)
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
	local rec = endNear(at, 0.6)
	-- the bolt's line: the flight's own, else from this player (their own shot), else away from the camera
	local dir: Vector3
	local myRoot = FX.rootOf(me)
	if rec then
		dir = flat(rec.dir, Vector3.new(0, 0, -1))
	elseif mine and myRoot then
		dir = flat(at - myRoot.Position, Vector3.new(0, 0, -1))
	else
		local cam = workspace.CurrentCamera
		dir = if cam
			then flat(at - cam.CFrame.Position, Vector3.new(0, 0, -1))
			else Vector3.new(0, 0, -1)
	end
	local move: string = if type(spec) == "table" and type(spec.id) == "string"
		then spec.id
		elseif rec then rec.move
		else "m1"
	local pin = move == "pinning_bolt"
	local size = by(tier, 2.8, 3.4, 4.2, 5.2, 6) * (if grade ~= "light" then 1.25 else 1)
	local prev = FX.others
	FX.others = not full
	strike(c, look, tier, at, dir, size)
	if pin then
		stake(c, victim, look, tier, dir, rec)
	else
		local heat = if move == "bolt_burst" then 0.7 elseif isHot(look) then 0.25 else 0
		stick(victim, look, tier, dir, not full, heat)
	end
	if tier >= 3 then
		sear(c, look, tier, victim, at - dir * 0.6)
	end
	if tier >= 4 then
		-- a second, bigger chevron out the far side, a beat later
		chevron({
			apex = at + dir * (1.6 + size * 0.5),
			dir = dir,
			side = norm(dir:Cross(UP), Vector3.xAxis),
			len = size * 0.8,
			half = size * 0.7,
			w = 0.4,
			h = 0.3,
			color = hotOf(look, 0.5),
			toColor = look.neon,
			t0 = 0.25,
			life = 0.34,
			push = size * 0.6,
			delay = 0.04,
		})
	end
	FX.others = prev
end

-- ------------------------------------------------------------------ the module

local function cast(c: Ctx)
	local spec = c.spec
	if spec.move == "m1" then
		ArtKit.cue(c, spec.hitAt, function()
			kick(c, 1, { heat = if isHot(c.look) then 0.3 else 0, punch = "light" })
		end)
	elseif spec.id == "bolt_burst" then
		boltBurst(c)
	elseif spec.id == "pinning_bolt" then
		pinningBolt(c)
	else
		-- a crossbow move added later: every shot still leaves in the crossbow's own kick
		local p = spec.projectile
		local shots = if p then math.max(1, p.shots) else 1
		local spacing = if p then p.spacing else 0
		brace(c, spec.hitAt, 1)
		for i = 1, shots do
			ArtKit.cue(c, spec.hitAt + (i - 1) * spacing, function()
				kick(c, 1.25, { heat = i / shots, punch = if i == shots then "skill" else "light" })
			end)
		end
		vent(c, spec.hitAt + (shots - 1) * spacing + 0.2, by(c.tier, 0.5, 1, 1.8, 2.3, 2.8))
	end
end

return {
	cast = cast,
	flight = flight,
	hit = hit,
}
