--!strict
-- FX: the client's effect toolkit (bible Section 15). Everything is local and cosmetic; the server only
-- decides outcomes. Building blocks for the seven-layer stack:
--   meshes   the VFX kit (art/vfx, loaded by the server into ReplicatedStorage.EB_VFXKit): rings, shocks,
--            crescents, spirals, shards, rocks, pillars, flames, droplets, orbs, waves, domes, streaks;
--            pooled, animated by one driver (size, position, spin, color, fade, ballistic arcs)
--   emitters pooled particle bursts and streams from templates (built-in placeholder textures until
--            the 2D Art Pass, art/vfx/TEXTURES.md); LightInfluence always set in code
--   trails   hand and blade smears on a fighter
--   lights   short spike lights, capped
--   ground   what is under a point (position, normal, material, color) so rocks copy the ground
--   screen   shake, FOV kick, flash and black/white impact frames (ultimates only), with the comfort
--            settings (shake strength, impact frames, reduced flashing, simple effects)
--   budget   quality from the graphics level, detail by distance (full to 60 studs, half to 150, core
--            to 300, none beyond; effects on you are always full), hitstop that freezes effect time
--   textures the grayscale VFX sheets (art/vfx/make_textures.py, Shared.VFXAssets.tex): flipbook particles,
--            textured kit meshes (a SpecialMesh tinted by VertexColor: tex = a sheet), ground decals and
--            scrolling beams. FX.setTimeScale slows or stops effect time (art/vfx/review.py looks at effects
--            frame by frame with it)

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local VFXAssets = require(ReplicatedStorage.Shared.VFXAssets)
local Detail = require(script.Parent.Detail)

local FX = {}

-- A VFX texture sheet's content id (Shared.VFXAssets.tex), "" if it isn't uploaded.
function FX.tex(name: string): string
	local id = VFXAssets.tex[name]
	return if id then "rbxassetid://" .. id else ""
end

-- Placeholder particle textures, built into every Roblox client (the 2D Art Pass replaces them).
FX.TEX = {
	spark = "rbxasset://textures/particles/sparkles_main.dds",
	smoke = "rbxasset://textures/particles/smoke_main.dds",
	fire = "rbxasset://textures/particles/fire_main.dds",
	ember = "rbxasset://textures/particles/fire_sparks_main.dds",
	core = "rbxasset://textures/particles/explosion01_core_main.dds",
	shock = "rbxasset://textures/particles/explosion01_shockwave_main.dds",
	implode = "rbxasset://textures/particles/explosion01_implosion_main.dds",
	puff = "rbxasset://textures/particles/explosion01_smoke_main.dds",
	glow = "rbxasset://textures/particles/forcefield_glow_main.dds",
	vortex = "rbxasset://textures/particles/forcefield_vortex_main.dds",
	square = "rbxasset://textures/particles/SquareParticle.png",
}

-- Comfort and budget settings (Settings menu, Phase 1 step 6, writes these).
FX.settings = {
	shake = 1, -- 0..1
	impactFrames = true,
	reducedFlashing = false,
	simple = false, -- low-end phones: core layers only
	quality = 0, -- 0 = from the graphics level, else 1..10
	otherOpacity = 1, -- other players' effects: 0..1 (particle density and mesh opacity)
}

-- True while an effect being built belongs to someone else (PowerFX sets it around each step).
FX.others = false

local player = Players.LocalPlayer
local holder: Folder? = nil

-- The folder every client effect lives in.
function FX.folder(): Folder
	local existing = holder
	if existing and existing.Parent then
		return existing
	end
	local f = Instance.new("Folder")
	f.Name = "EB_FX"
	f.Parent = workspace
	holder = f
	return f
end

-- ------------------------------------------------------------------ budget

local levelAt, levelQuality = -math.huge, 0.8

-- 0.3..1 from the graphics level (Automatic counts as fairly high), 0.3 in simple mode.
local function deviceQuality(): number
	if FX.settings.simple then
		return 0.3
	end
	if FX.settings.quality > 0 then
		return math.clamp(FX.settings.quality / 10, 0.3, 1)
	end
	-- (performance pass) the device's graphics level is asked for twice a second, not on every call: this runs
	-- every frame (VolumeFX's step, every aura) and the asking is a pcall into the engine's settings
	local now = os.clock()
	if now - levelAt >= 0.5 then
		levelAt = now
		local ok, level = pcall(function()
			return UserSettings().GameSettings.SavedQualityLevel.Value
		end)
		levelQuality = if ok and type(level) == "number" and level > 0 then level / 10 else 0.8
	end
	return math.clamp(levelQuality, 0.3, 1)
end

-- (graphics tiers, 2026-11-12) ... and never above what this device's tier allows (client/Detail; the high tier
-- allows everything, so there it is exactly the number above).
function FX.quality(): number
	return math.min(deviceQuality(), Detail.get().fx)
end

-- How much of an effect at `at` to draw: 1 full, 0.5 half, 0.2 the core layer only, 0 nothing.
-- `full` (the effect is on this player, or theirs) always draws everything.
-- (prompt 9) While a cutscene stages real moves (Cutscene/Director), everything is drawn in full whoever casts it
-- and however far the camera stands: the scene is the only thing on screen.
FX.staged = false

function FX.detail(at: Vector3, full: boolean?): number
	if full or FX.staged then
		return 1
	end
	local camera = workspace.CurrentCamera
	if not camera then
		return 1
	end
	local d = (camera.CFrame.Position - at).Magnitude
	local k = if d <= 60 then 1 elseif d <= 150 then 0.5 elseif d <= 300 then 0.2 else 0
	return k * FX.settings.otherOpacity
end

-- A burst count scaled by quality and detail (never below `min` when drawn at all).
function FX.count(n: number, detail: number, min: number?): number
	if detail <= 0 then
		return 0
	end
	return math.max(min or 1, math.floor(n * detail * FX.quality() + 0.5))
end

function FX.isMine(model: Instance?): boolean
	return model ~= nil and model == player.Character
end

-- ------------------------------------------------------------------ effect time and the driver

-- Effect time stops during this player's hitstop (bible Section 15, Juice kit).
local fxTime = 0
local freezeUntil = 0
-- Effect time's speed (1 in play; art/vfx/review.py slows it to look at frames, 0 holds a frame).
local timeScale = 1
local frozen = false -- in hitstop: effect time holds and live emitters are frozen

function FX.now(): number
	return fxTime
end

export type Ease = "linear" | "out" | "in" | "inout" | "back" | "expo" | "sine"

local function ease(kind: Ease?, a: number): number
	if kind == "linear" then
		return a
	elseif kind == "in" then
		return a * a
	elseif kind == "inout" then
		return if a < 0.5 then 2 * a * a else 1 - (-2 * a + 2) ^ 2 / 2
	elseif kind == "back" then
		local c1 = 1.9
		return 1 + (c1 + 1) * (a - 1) ^ 3 + c1 * (a - 1) ^ 2
	elseif kind == "expo" then
		return if a >= 1 then 1 else 1 - 2 ^ (-10 * a)
	elseif kind == "sine" then
		return math.sin(a * math.pi / 2)
	end
	return 1 - (1 - a) * (1 - a) -- "out"
end

type Anim = {
	id: number,
	part: BasePart,
	pool: string,
	t0: number,
	life: number,
	cf: CFrame,
	toCF: CFrame?,
	size: Vector3,
	toSize: Vector3?,
	color: Color3,
	toColor: Color3?,
	t: number,
	toT: number,
	fadeAt: number,
	ease: Ease?,
	sizeEase: Ease?,
	spin: number,
	vel: Vector3?,
	grav: number,
	tumble: Vector3?,
	follow: BasePart?,
	offset: CFrame?,
	started: boolean,
	special: SpecialMesh?, -- a textured kit mesh: sized by Scale, tinted by VertexColor
	native: Vector3?,
	decal: Decal?, -- a ground decal: the part is invisible, the decal fades
	glow: number,
}

-- each mesh effect's id, and the id now owning each pooled part (FX.release ends only its own effect)
local owner: { [BasePart]: number } = setmetatable({}, { __mode = "k" }) :: any
local released: { [number]: boolean } = {}
local nextId = 0
local anims: { Anim } = {}
local pools: { [string]: { BasePart } } = {}
local timers: { { due: number, fn: () -> () } } = {}

local function kit(): Instance?
	return ReplicatedStorage:FindFirstChild("EB_VFXKit")
end

-- Plain part shapes stand in when the kit isn't loaded yet (or for flash balls and blocks).
local FALLBACK: { [string]: Enum.PartType } = {
	ball = Enum.PartType.Ball,
	block = Enum.PartType.Block,
	cylinder = Enum.PartType.Cylinder,
}

local function newPart(name: string): BasePart
	local k = kit()
	local src = k and k:FindFirstChild(name)
	local p: BasePart
	if src and src:IsA("BasePart") then
		p = src:Clone()
	else
		local part = Instance.new("Part")
		part.Shape = FALLBACK[name] or Enum.PartType.Ball
		if not FALLBACK[name] then
			part:SetAttribute("EB_Placeholder", true) -- a kit piece drawn as a ball until the kit arrives
		end
		p = part
	end
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Massless = true
	return p
end

-- A textured kit mesh ("tex:<piece>"): a Part carrying a SpecialMesh of the piece, so a grayscale sheet can be
-- tinted (VertexColor) and pushed past white for bloom. A ground decal ("decal"): a flat invisible part with a
-- Decal on top.
local function newTexPart(name: string): BasePart
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Massless = true
	p.Size = Vector3.one
	if name == "decal" then
		p.Transparency = 1
		local d = Instance.new("Decal")
		d.Face = Enum.NormalId.Top
		d.Parent = p
		return p
	end
	local piece = string.sub(name, 5)
	local k = kit()
	local src = k and k:FindFirstChild(piece)
	local m = Instance.new("SpecialMesh")
	if src and src:IsA("MeshPart") then
		m.MeshType = Enum.MeshType.FileMesh
		m.MeshId = src.MeshId
		p:SetAttribute("EB_Native", src.MeshSize)
	else
		m.MeshType = Enum.MeshType.Sphere
		p:SetAttribute("EB_Native", Vector3.one)
		p:SetAttribute("EB_Placeholder", true)
	end
	m.Parent = p
	return p
end

local function take(name: string): BasePart
	local list = pools[name]
	local p = if list then table.remove(list) else nil
	if p then
		return p
	end
	if string.sub(name, 1, 4) == "tex:" or name == "decal" then
		return newTexPart(name)
	end
	return newPart(name)
end

local function give(name: string, p: BasePart)
	p.Parent = nil
	owner[p] = nil
	if p:GetAttribute("EB_Placeholder") then
		local k = kit()
		if k and k:GetAttribute("EB_Ready") then
			p:Destroy() -- the real mesh can be built now
			return
		end
	end
	local dec = p:FindFirstChildOfClass("Decal")
	if dec then
		dec.Transparency = 1
	end
	local list = pools[name]
	if not list then
		list = {}
		pools[name] = list
	end
	if #list < 160 then -- (2026-11-08: the Arts' bolts and bursts take many of one piece at once)
		table.insert(list, p)
	else
		p:Destroy()
	end
end

export type MeshOpts = {
	cf: CFrame,
	size: Vector3,
	toSize: Vector3?,
	toCF: CFrame?,
	color: Color3,
	toColor: Color3?,
	material: Enum.Material?,
	t: number?, -- start transparency (default 0)
	toT: number?, -- end transparency (default 1)
	fadeAt: number?, -- 0..1 of the life when the fade begins (default 0)
	life: number,
	delay: number?,
	ease: Ease?, -- position
	sizeEase: Ease?, -- size (default: same as ease)
	spin: number?, -- radians per second about the mesh's own Y
	vel: Vector3?, -- a ballistic flight (debris): studs/s, with grav
	grav: number?,
	tumble: Vector3?, -- radians per second (debris)
	follow: BasePart?, -- move with this part (cf and toCF are then offsets from it)
	reflectance: number?,
	tex: string?, -- a VFX sheet (FX.tex): the kit piece is drawn textured and tinted; "decal" pieces lie flat
	glow: number?, -- tint multiplier for textured meshes and decals (above 1 blooms)
}

local function stepAnim(a: Anim): boolean
	if released[a.id] then
		released[a.id] = nil
		return false
	end
	local e = fxTime - a.t0
	if e < 0 then
		return true
	end
	local p = a.part
	if not a.started then
		a.started = true
		p.Parent = FX.folder()
	end
	local k = math.clamp(e / a.life, 0, 1)
	local base = a.cf
	local follow = a.follow
	if follow and a.offset then
		if follow.Parent == nil then
			return false
		end
		-- a mesh on a moving part animates its offset from the part (toCF is an offset too)
		local off = a.offset
		if a.toCF then
			off = off:Lerp(a.toCF :: CFrame, ease(a.ease, k))
		end
		base = follow.CFrame * off
	end
	local cf: CFrame
	local vel = a.vel
	if vel then
		cf = base + vel * e + Vector3.new(0, -0.5 * a.grav * e * e, 0)
		local tb = a.tumble
		if tb then
			cf *= CFrame.Angles(tb.X * e, tb.Y * e, tb.Z * e)
		end
	elseif a.toCF and not follow then
		cf = base:Lerp(a.toCF :: CFrame, ease(a.ease, k))
	else
		cf = base
	end
	if a.spin ~= 0 then
		cf *= CFrame.Angles(0, a.spin * e, 0)
	end
	p.CFrame = cf
	local size = if a.toSize then a.size:Lerp(a.toSize :: Vector3, ease(a.sizeEase, k)) else a.size
	local color = if a.toColor then a.color:Lerp(a.toColor :: Color3, k) else a.color
	local f = if k <= a.fadeAt then 0 else (k - a.fadeAt) / math.max(1 - a.fadeAt, 1e-3)
	local tr = a.t + (a.toT - a.t) * f
	local special, dec = a.special, a.decal
	if special then
		local nat = a.native or Vector3.one
		special.Scale = Vector3.new(
			size.X / math.max(nat.X, 0.01),
			size.Y / math.max(nat.Y, 0.01),
			size.Z / math.max(nat.Z, 0.01)
		)
		special.VertexColor = Vector3.new(color.R, color.G, color.B) * a.glow
		-- a sheet's alpha only cuts out on a part that is a little transparent
		p.Transparency = math.max(tr, 0.02)
	elseif dec then
		p.Size = size
		dec.Color3 = Color3.new(color.R * a.glow, color.G * a.glow, color.B * a.glow)
		dec.Transparency = tr
	else
		p.Size = size
		p.Color = color
		p.Transparency = tr
	end
	return k < 1
end

-- A pooled mesh from the VFX kit, animated from opts and returned to the pool when its life ends.
function FX.mesh(name: string, o: MeshOpts): Handle
	if FX.others and FX.settings.otherOpacity < 1 then
		-- someone else's effect, faded by the opacity setting
		local fade = 1 - FX.settings.otherOpacity
		local t0 = o.t or 0
		o.t = t0 + (1 - t0) * fade
		local t1 = if o.toT == nil then 1 else o.toT
		o.toT = t1 + (1 - t1) * fade
	end
	local texName = o.tex
	local pool = if name == "decal" then "decal" elseif texName then "tex:" .. name else name
	local p = take(pool)
	local special = if texName and name ~= "decal"
		then p:FindFirstChildOfClass("SpecialMesh")
		else nil
	local dec = if name == "decal" then p:FindFirstChildOfClass("Decal") else nil
	if special and texName then
		special.TextureId = FX.tex(texName)
	end
	if dec and texName then
		dec.Texture = FX.tex(texName)
	end
	p.Material = o.material or Enum.Material.Neon
	p.Color = o.color
	p.Reflectance = o.reflectance or 0
	nextId += 1
	owner[p] = nextId
	local a: Anim = {
		id = nextId,
		part = p,
		pool = pool,
		t0 = fxTime + (o.delay or 0),
		life = math.max(o.life, 1e-3),
		cf = o.cf,
		toCF = o.toCF,
		size = o.size,
		toSize = o.toSize,
		color = o.color,
		toColor = o.toColor,
		t = o.t or 0,
		toT = if o.toT == nil then 1 else o.toT,
		fadeAt = o.fadeAt or 0,
		ease = o.ease,
		sizeEase = o.sizeEase or o.ease,
		spin = o.spin or 0,
		vel = o.vel,
		grav = o.grav or 0,
		tumble = o.tumble,
		follow = o.follow,
		offset = if o.follow then o.cf else nil,
		started = false,
		special = special,
		native = if special then p:GetAttribute("EB_Native") :: Vector3? else nil,
		decal = dec,
		glow = o.glow or 1,
	}
	if (o.delay or 0) <= 0 then
		a.started = true
		p.CFrame = if o.follow then o.follow.CFrame * o.cf else o.cf
		p.Parent = FX.folder()
		stepAnim(a)
	else
		p.Transparency = 1
		if dec then
			dec.Transparency = 1
		end
	end
	table.insert(anims, a)
	return { part = p, id = a.id }
end

-- A mesh effect's handle: the part and the id of the effect that owns it now. Pooled parts are reused, so a
-- release only ends the effect it was made for, never a later one on the same part.
export type Handle = { part: BasePart, id: number }

-- Ends a mesh effect now (its anim stops and the mesh goes back to the pool next frame).
function FX.release(h: Handle)
	if owner[h.part] == h.id then
		released[h.id] = true
		h.part.Transparency = 1
	end
end

-- ------------------------------------------------------------------ emitters

export type Template = {
	texture: string,
	life: NumberRange,
	speed: NumberRange,
	size: NumberSequence,
	transparency: NumberSequence?,
	spread: Vector2?,
	accel: Vector3?,
	drag: number?,
	rotation: NumberRange?,
	rotSpeed: NumberRange?,
	light: number?, -- LightEmission
	zOffset: number?,
	orientation: Enum.ParticleOrientation?,
	squash: NumberSequence?,
	shape: Enum.ParticleEmitterShape?,
	shapeStyle: Enum.ParticleEmitterShapeStyle?,
	inOut: Enum.ParticleEmitterShapeInOut?,
	direction: Enum.NormalId?,
	locked: boolean?,
	brightness: number?,
	-- a flipbook sheet: layout (2, 4 or 8 = Grid2x2/4x4/8x8), mode, frames per second, random start frame
	flip: { grid: number, mode: Enum.ParticleFlipbookMode, fps: number?, random: boolean? }?,
}

type Rig = { part: Part, emitter: ParticleEmitter, freeAt: number }

local rigPool: { Rig } = {}
local busyRigs: { Rig } = {}

local function newRig(): Rig
	local p = Instance.new("Part")
	p.Name = "EB_Emit"
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Transparency = 1
	p.Size = Vector3.one * 0.2
	local e = Instance.new("ParticleEmitter")
	e.Enabled = false
	e.Parent = p
	return { part = p, emitter = e, freeAt = 0 }
end

local function configure(e: ParticleEmitter, tpl: Template, color: ColorSequence)
	e.Texture = tpl.texture
	e.Lifetime = tpl.life
	e.Speed = tpl.speed
	e.Size = tpl.size
	e.Transparency = tpl.transparency
		or NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0),
			NumberSequenceKeypoint.new(1, 1),
		})
	e.SpreadAngle = tpl.spread or Vector2.new(180, 180)
	e.Acceleration = tpl.accel or Vector3.zero
	e.Drag = tpl.drag or 0
	e.Rotation = tpl.rotation or NumberRange.new(0, 360)
	e.RotSpeed = tpl.rotSpeed or NumberRange.new(-90, 90)
	e.LightEmission = tpl.light or 1
	e.LightInfluence = 0 -- always set in code (bible Section 15)
	e.Brightness = tpl.brightness or 1
	e.ZOffset = tpl.zOffset or 0
	e.Orientation = tpl.orientation or Enum.ParticleOrientation.FacingCamera
	e.Squash = tpl.squash or NumberSequence.new(0)
	e.Shape = tpl.shape or Enum.ParticleEmitterShape.Box
	e.ShapeStyle = tpl.shapeStyle or Enum.ParticleEmitterShapeStyle.Volume
	e.ShapeInOut = tpl.inOut or Enum.ParticleEmitterShapeInOut.Outward
	e.EmissionDirection = tpl.direction or Enum.NormalId.Top
	e.LockedToPart = tpl.locked == true
	e.Color = color
	local flip = tpl.flip
	if flip then
		e.FlipbookLayout = if flip.grid == 8
			then Enum.ParticleFlipbookLayout.Grid8x8
			elseif flip.grid == 4 then Enum.ParticleFlipbookLayout.Grid4x4
			else Enum.ParticleFlipbookLayout.Grid2x2
		e.FlipbookMode = flip.mode
		e.FlipbookFramerate = NumberRange.new(flip.fps or 24)
		e.FlipbookStartRandom = flip.random == true
	else
		e.FlipbookLayout = Enum.ParticleFlipbookLayout.None
	end
	e.TimeScale = if os.clock() < freezeUntil then 0 else timeScale -- freezeUntil is os.clock time
end

local function colorSeq(c: Color3 | ColorSequence): ColorSequence
	return if typeof(c) == "Color3" then ColorSequence.new(c :: Color3) else c :: ColorSequence
end

-- A two- or three-stop color ramp over a particle's life (core -> mid -> edge).
function FX.ramp(a: Color3, b: Color3, c: Color3?): ColorSequence
	if c then
		return ColorSequence.new({
			ColorSequenceKeypoint.new(0, a),
			ColorSequenceKeypoint.new(0.45, b),
			ColorSequenceKeypoint.new(1, c),
		})
	end
	return ColorSequence.new(a, b)
end

-- Size and transparency curves: FX.curve({0, 0.2}, {0.3, 1}, {1, 0}) = (time, value) pairs.
function FX.curve(...: { number }): NumberSequence
	local keys = {}
	for _, kv in { ... } do
		table.insert(keys, NumberSequenceKeypoint.new(kv[1], kv[2], kv[3] or 0))
	end
	return NumberSequence.new(keys)
end

export type EmitOpts = {
	area: Vector3?, -- emit across a box (or disc/cylinder with tpl.shape)
	count: number,
	color: Color3 | ColorSequence,
	scale: number?, -- multiplies the template's sizes
	speed: number?, -- multiplies the template's speeds
}

local function scaled(s: NumberSequence, k: number): NumberSequence
	if k == 1 then
		return s
	end
	local keys = {}
	for _, kp in s.Keypoints do
		table.insert(keys, NumberSequenceKeypoint.new(kp.Time, kp.Value * k, kp.Envelope * k))
	end
	return NumberSequence.new(keys)
end

-- A size or speed curve multiplied by k (a stream's particles drawn bigger or smaller than its template).
function FX.scaledSeq(s: NumberSequence, k: number): NumberSequence
	return scaled(s, k)
end

-- Emits a burst at `cf` (the emitter's Top faces along cf.UpVector). Returns nothing; the rig goes back
-- to the pool once its last particle is gone.
function FX.emit(cf: CFrame, tpl: Template, o: EmitOpts)
	if o.count <= 0 then
		return
	end
	local rig = table.remove(rigPool) or newRig()
	local e = rig.emitter
	configure(e, tpl, colorSeq(o.color))
	if o.scale and o.scale ~= 1 then
		e.Size = scaled(tpl.size, o.scale)
	end
	if o.speed and o.speed ~= 1 then
		e.Speed = NumberRange.new(tpl.speed.Min * o.speed, tpl.speed.Max * o.speed)
	end
	rig.part.Size = o.area or Vector3.one * 0.2
	rig.part.CFrame = cf
	rig.part.Parent = FX.folder()
	e:Emit(o.count)
	rig.freeAt = fxTime + tpl.life.Max + 0.1
	table.insert(busyRigs, rig)
end

export type Stream = { stop: () -> (), emitter: ParticleEmitter }

local liveStreams: { [ParticleEmitter]: boolean } = {}

-- A running emitter on `parent` (a part or an attachment) at `rate` per second until stop() or
-- `seconds`. Used for flame jets, status embers, surf spray.
function FX.stream(
	parent: Instance,
	tpl: Template,
	rate: number,
	color: Color3 | ColorSequence,
	seconds: number?
): Stream
	local e = Instance.new("ParticleEmitter")
	configure(e, tpl, colorSeq(color))
	e.Rate = rate * FX.quality()
	-- on effect time from its first frame (2026-11-10: a stream made mid-review or mid-hitstop ran at full speed,
	-- out of step with everything else, until the next time-scale change reached it)
	e.TimeScale = if frozen then 0 else timeScale
	e.Enabled = true
	e.Parent = parent
	liveStreams[e] = true
	local stopped = false
	local function stop()
		if stopped then
			return
		end
		stopped = true
		e.Enabled = false
		FX.after(tpl.life.Max + 0.1, function()
			liveStreams[e] = nil
			e:Destroy()
		end)
	end
	if seconds then
		FX.after(seconds, stop)
	end
	return { stop = stop, emitter = e }
end

-- ------------------------------------------------------------------ trails

local trails: { [Instance]: { [string]: any } } = setmetatable({}, { __mode = "k" }) :: any -- weak: parts that go drop out

-- A smear behind a part of a fighter (a hand, a blade) for `seconds`: tinted, short-lived, faded.
function FX.smear(part: BasePart, color: Color3, seconds: number, width: number?, life: number?)
	local per = trails[part]
	if not per then
		per = {}
		trails[part] = per
	end
	local t = per.trail :: Trail?
	if not t or t.Parent == nil then
		local a0 = Instance.new("Attachment")
		a0.Name = "EB_SmearA"
		local a1 = Instance.new("Attachment")
		a1.Name = "EB_SmearB"
		a0.Parent = part
		a1.Parent = part
		local tr = Instance.new("Trail")
		tr.Attachment0 = a0
		tr.Attachment1 = a1
		tr.FaceCamera = true
		tr.LightEmission = 1
		tr.LightInfluence = 0
		tr.Enabled = false
		tr.Parent = part
		per.trail, per.a0, per.a1 = tr, a0, a1
		t = tr
	end
	local tr = t :: Trail
	local w = (width or 0.9) / 2
	local a0, a1 = per.a0 :: Attachment, per.a1 :: Attachment
	a0.Position = Vector3.new(0, w, 0)
	a1.Position = Vector3.new(0, -w, 0)
	tr.Color = ColorSequence.new(Color3.new(1, 1, 1):Lerp(color, 0.35), color)
	tr.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.15),
		NumberSequenceKeypoint.new(0.4, 0.55),
		NumberSequenceKeypoint.new(1, 1),
	})
	tr.WidthScale =
		NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0.1) })
	tr.Lifetime = life or 0.18
	tr.Enabled = true
	local token = (per.token or 0) + 1
	per.token = token
	FX.after(seconds, function()
		if per.token == token then
			tr.Enabled = false
		end
	end)
end

-- A sword's trail (2026-11-04, from the owner's reference clip): the sheet the blade sweeps through, laid in the
-- blade's own plane (not turned to the camera) between `from` and `to` (the guard and the tip, in the part's
-- space). Three ribbons: a faint see-through body over the whole blade, a stronger band over its outer half and a
-- hard white edge along the tip's path. Each segment lives `life` seconds (real time, Trail.Lifetime); the ribbons
-- draw for `seconds` of effect time, and the blade flashes white while they do (this client only).
local BLADE_BANDS = {
	{ from = 0, to = 1, t = 0.7, light = 0.5, life = 1 }, -- the body: the whole blade
	{ from = 0.45, to = 1, t = 0.55, light = 0.7, life = 1 }, -- the outer half, stronger
	{ from = 0.95, to = 1, t = 0, light = 1, life = 0.9, edge = true }, -- the edge along the tip's path
}

function FX.bladeTrail(
	part: BasePart,
	from: Vector3,
	to: Vector3,
	color: Color3,
	seconds: number,
	life: number?,
	rich: boolean? -- (the blades overhaul) the trail keeps `color` instead of burning out to a pale fan
)
	if part.Parent == nil then
		return
	end
	local per = trails[part]
	if not per then
		per = {}
		trails[part] = per
	end
	local set = per.blade :: { Trail }?
	if not set or set[1].Parent == nil then
		local made: { Trail } = {}
		for i in BLADE_BANDS do
			local a0 = Instance.new("Attachment")
			a0.Name = `EB_BladeA{i}`
			a0.Parent = part
			local a1 = Instance.new("Attachment")
			a1.Name = `EB_BladeB{i}`
			a1.Parent = part
			local tr = Instance.new("Trail")
			tr.Attachment0 = a0
			tr.Attachment1 = a1
			tr.FaceCamera = false
			tr.LightInfluence = 0
			tr.MinLength = 0.05
			tr.Enabled = false
			tr.Parent = part
			table.insert(made, tr)
		end
		per.blade = made
		set = made
	end
	local ribbons = set :: { Trail }
	local k = if FX.others then FX.settings.otherOpacity else 1
	local tint = if rich
		then ColorSequence.new(color)
		else ColorSequence.new(Color3.new(1, 1, 1):Lerp(color, 0.35), color)
	-- a rich trail is drawn denser and less additive: additive ribbons wash any hue out to cream over sand and sky
	local dense = if rich then 0.6 else 1
	for i, b in BLADE_BANDS do
		local tr = ribbons[i];
		(tr.Attachment0 :: Attachment).Position = from:Lerp(to, b.from);
		(tr.Attachment1 :: Attachment).Position = from:Lerp(to, b.to)
		local t0 = 1 - (1 - b.t * dense) * k
		tr.Color = if b.edge
			then (if rich
				then ColorSequence.new(Color3.new(1, 1, 1), color)
				else ColorSequence.new(Color3.new(1, 1, 1)))
			else tint
		tr.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, t0),
			NumberSequenceKeypoint.new(0.5, t0 + (1 - t0) * 0.35),
			NumberSequenceKeypoint.new(1, 1),
		})
		tr.LightEmission = if rich and not b.edge then b.light * 0.35 else b.light
		-- (Lifetime runs on real time: a slowed review, FX.setTimeScale, stretches it to keep the trail's shape)
		tr.Lifetime = (life or 0.12) * b.life / math.clamp(timeScale, 0.05, 1)
		tr.Enabled = true
	end
	-- the flash (not drawn when other players' effects are turned off); the blade's own look is taken as each flash
	-- starts, so a later change to it is kept
	if k > 0 then
		if not per.flashing then
			per.bladeColor, per.bladeMaterial = part.Color, part.Material
			per.flashing = true
		end
		part.Color = Color3.new(1, 1, 1):Lerp(color, 0.15)
		part.Material = Enum.Material.Neon
	end
	local token = (per.bladeToken or 0) + 1
	per.bladeToken = token
	FX.after(seconds, function()
		if per.bladeToken == token then
			for _, tr in ribbons do
				tr.Enabled = false
			end
			if per.flashing then
				part.Color, part.Material = per.bladeColor, per.bladeMaterial
				per.flashing = false
			end
		end
	end)
end

-- ------------------------------------------------------------------ beams

type BeamFx = {
	beam: Beam,
	a0: Attachment,
	a1: Attachment,
	t0: number,
	life: number,
	w0: number,
	w1: number,
	t: number,
}
local beams: { BeamFx } = {}
local beamPool: { BeamFx } = {}
local beamHost: Part? = nil

local function host(): Part
	local h = beamHost
	if h and h.Parent then
		return h
	end
	local p = Instance.new("Part")
	p.Name = "EB_BeamHost"
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Transparency = 1
	p.Size = Vector3.one * 0.2
	p.CFrame = CFrame.identity
	p.Parent = FX.folder()
	beamHost = p
	return p
end

export type BeamOpts = {
	color: Color3 | ColorSequence,
	width0: number,
	width1: number?,
	curve0: number?, -- Bezier bulge at each end (studs, along the attachments' X axes)
	curve1: number?,
	life: number,
	t: number?, -- start transparency (fades to 1 over life)
	segments: number?,
	light: number?,
	up: Vector3?, -- the curve's bulge direction (default world up)
	tex: string?, -- a VFX strip (FX.tex), scrolling at texSpeed, repeating every texLength studs
	texSpeed: number?,
	texLength: number?,
	faceCamera: boolean?,
}

-- A ribbon between two points that thins and fades over `life` (water lashes, wind lines, bolts).
function FX.beam(from: Vector3, to: Vector3, o: BeamOpts)
	local b = table.remove(beamPool)
	if not b then
		local h = host()
		local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
		a0.Parent, a1.Parent = h, h
		local bm = Instance.new("Beam")
		bm.Attachment0, bm.Attachment1 = a0, a1
		bm.FaceCamera = true
		bm.LightInfluence = 0
		bm.Parent = h
		b = { beam = bm, a0 = a0, a1 = a1, t0 = 0, life = 1, w0 = 1, w1 = 1, t = 0 }
	end
	local bx = b :: BeamFx
	local dir = to - from
	local up = o.up or Vector3.yAxis
	local look = if dir.Magnitude > 1e-3 then dir.Unit else Vector3.zAxis
	-- the attachments' X axis is the curve's bulge direction
	local side = look:Cross(up)
	if side.Magnitude < 1e-3 then
		side = Vector3.xAxis
	end
	local bulge = side.Unit:Cross(look).Unit
	bx.a0.WorldCFrame = CFrame.fromMatrix(from, bulge, look:Cross(bulge))
	bx.a1.WorldCFrame = CFrame.fromMatrix(to, bulge, look:Cross(bulge))
	local bm = bx.beam
	bm.Color = colorSeq(o.color)
	bm.CurveSize0 = o.curve0 or 0
	bm.CurveSize1 = o.curve1 or 0
	bm.Segments = o.segments or 12
	bm.LightEmission = o.light or 1
	bm.Width0 = o.width0
	bm.Width1 = o.width1 or o.width0
	bm.Texture = if o.tex then FX.tex(o.tex) else ""
	bm.TextureSpeed = o.texSpeed or 0
	bm.TextureLength = o.texLength or 4
	bm.TextureMode = Enum.TextureMode.Wrap
	bm.FaceCamera = if o.faceCamera == nil then true else o.faceCamera
	bm.Enabled = true
	bx.t0, bx.life, bx.w0, bx.w1, bx.t = fxTime, o.life, o.width0, o.width1 or o.width0, o.t or 0
	bm.Transparency = NumberSequence.new(bx.t)
	table.insert(beams, bx)
end

local function stepBeams()
	local i = 1
	while i <= #beams do
		local b = beams[i]
		local k = (fxTime - b.t0) / b.life
		if k >= 1 then
			b.beam.Enabled = false
			beams[i] = beams[#beams]
			beams[#beams] = nil
			table.insert(beamPool, b)
		else
			local tr = b.t + (1 - b.t) * k * k
			b.beam.Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, math.min(1, tr + 0.2)),
				NumberSequenceKeypoint.new(0.15, tr),
				NumberSequenceKeypoint.new(1, math.min(1, tr + 0.3)),
			})
			b.beam.Width0 = b.w0 * (1 - 0.6 * k)
			b.beam.Width1 = b.w1 * (1 - 0.6 * k)
			i += 1
		end
	end
end

-- ------------------------------------------------------------------ ribbons

-- A ribbon: a smooth curve through moving points (water whips and streams, wind lines), drawn as a chain of
-- beams whose ends share attachments. Each attachment's X axis lies along the curve's tangent and the Bezier
-- handles are a third of a Catmull-Rom tangent, so the chain bends smoothly through its points with no kinks.
-- Every layer draws the same curve with its own texture and width (a water body under its white highlight,
-- scrolled faster). The path is sampled on effect time every frame, so hitstop and slow motion hold it too.
-- Textures stretch a whole number of repeats over each segment, so they run on across the joins.
export type RibbonLayer = {
	color: Color3 | ColorSequence,
	width: number, -- studs at the widest
	tex: string?,
	texSpeed: number?, -- repeats per second along the ribbon
	repeats: number?, -- texture repeats per segment (default 1)
	light: number?, -- LightEmission (0 = normal blend)
	brightness: number?,
	t: number?, -- base transparency
	z: number?, -- ZOffset
}
export type RibbonOpts = {
	path: (e: number, u: number) -> Vector3, -- e = seconds since it started, u = 0 (the root) .. 1 (the tip)
	width: ((e: number, u: number) -> number)?, -- multiplies every layer's width (taper, swell, shrink)
	fade: ((e: number) -> number)?, -- 0..1 extra transparency over its life
	update: ((e: number) -> ())?, -- runs once a frame before the path is sampled
	life: number,
	delay: number?,
	segments: number?,
	layers: { RibbonLayer },
	lightInfluence: number?,
}
type Ribbon = {
	o: RibbonOpts,
	t0: number,
	atts: { Attachment },
	beams: { { Beam } }, -- per layer, per segment
	others: number, -- transparency added for other players' effects
	alive: boolean,
	shown: boolean,
	-- reused every frame: the joints, their tangents and widths, and each layer's last transparency
	pts: { Vector3 },
	tans: { Vector3 },
	widths: { number },
	lastTr: { number },
}
local ribbons: { Ribbon } = {}
local attPool: { Attachment } = {}
local ribbonBeamPool: { Beam } = {}

local function takeAtt(): Attachment
	local pooled = table.remove(attPool)
	if pooled then
		return pooled
	end
	local a = Instance.new("Attachment")
	a.Parent = host()
	return a
end

local function takeRibbonBeam(): Beam
	local pooled = table.remove(ribbonBeamPool)
	if pooled then
		return pooled
	end
	local nb = Instance.new("Beam")
	nb.FaceCamera = true
	nb.Segments = 10
	nb.TextureMode = Enum.TextureMode.Stretch
	nb.Parent = host()
	return nb
end

export type RibbonHandle = { stop: () -> () }

function FX.ribbon(o: RibbonOpts): RibbonHandle
	local n = math.max(1, o.segments or 5)
	local r: Ribbon = {
		o = o,
		t0 = fxTime + (o.delay or 0),
		atts = {},
		beams = {},
		others = if FX.others then 1 - FX.settings.otherOpacity else 0,
		alive = true,
		shown = false,
		pts = table.create(n + 1, Vector3.zero),
		tans = table.create(n + 1, Vector3.zero),
		widths = table.create(n + 1, 1),
		lastTr = table.create(#o.layers, -1),
	}
	for i = 1, n + 1 do
		r.atts[i] = takeAtt()
	end
	for li, l in o.layers do
		local list = {}
		for i = 1, n do
			local b = takeRibbonBeam()
			b.Attachment0, b.Attachment1 = r.atts[i], r.atts[i + 1]
			b.Color = colorSeq(l.color)
			b.Texture = if l.tex then FX.tex(l.tex) else ""
			b.TextureLength = l.repeats or 1
			b.TextureSpeed = l.texSpeed or 0
			b.LightEmission = l.light or 0
			b.LightInfluence = o.lightInfluence or 0
			b.Brightness = l.brightness or 1
			b.ZOffset = l.z or 0
			b.Transparency = NumberSequence.new(1)
			b.Enabled = false
			list[i] = b
		end
		r.beams[li] = list
	end
	table.insert(ribbons, r)
	return {
		stop = function()
			r.alive = false
		end,
	}
end

local function frameAt(p: Vector3, x: Vector3): CFrame
	local up = if math.abs(x.Y) > 0.95 then Vector3.zAxis else Vector3.yAxis
	local z = x:Cross(up).Unit
	return CFrame.fromMatrix(p, x, z:Cross(x).Unit, z)
end

local function freeRibbon(r: Ribbon)
	for _, list in r.beams do
		for _, b in list do
			b.Enabled = false
			b.Attachment0, b.Attachment1 = nil, nil
			table.insert(ribbonBeamPool, b)
		end
	end
	for _, a in r.atts do
		table.insert(attPool, a)
	end
end

local function stepRibbons()
	local i = 1
	while i <= #ribbons do
		local r = ribbons[i]
		local o = r.o
		local e = fxTime - r.t0
		if not r.alive or e >= o.life then
			freeRibbon(r)
			ribbons[i] = ribbons[#ribbons]
			ribbons[#ribbons] = nil
		else
			if e >= 0 then
				if o.update then
					o.update(e)
				end
				local n = #r.atts - 1
				local pts, tans, widths = r.pts, r.tans, r.widths
				local wfn = o.width
				for k = 0, n do
					pts[k + 1] = o.path(e, k / n)
					widths[k + 1] = if wfn then math.max(wfn(e, k / n), 0) else 1
				end
				for k = 1, n + 1 do
					local a = pts[math.max(1, k - 1)]
					local b = pts[math.min(n + 1, k + 1)]
					local m = (b - a) * (if k == 1 or k == n + 1 then 1 else 0.5)
					tans[k] = m
					local x = if m.Magnitude > 1e-4 then m.Unit else Vector3.xAxis
					r.atts[k].WorldCFrame = frameAt(pts[k], x)
				end
				local extra = math.clamp((if o.fade then o.fade(e) else 0), 0, 1)
				local show = not r.shown
				r.shown = true
				for li, l in o.layers do
					local base = l.t or 0
					local tr = base + (1 - base) * extra
					tr = tr + (1 - tr) * r.others
					-- the transparency sequences only change when the fade does (the tip fades out at the end)
					local body: NumberSequence?, tip: NumberSequence? = nil, nil
					if tr ~= r.lastTr[li] then
						r.lastTr[li] = tr
						body = NumberSequence.new(tr)
						tip = NumberSequence.new({
							NumberSequenceKeypoint.new(0, tr),
							NumberSequenceKeypoint.new(0.7, tr),
							NumberSequenceKeypoint.new(1, math.min(1, tr + 0.6)),
						})
					end
					local lw = l.width
					for k = 1, n do
						local b = r.beams[li][k]
						b.Width0, b.Width1 = lw * widths[k], lw * widths[k + 1]
						b.CurveSize0 = tans[k].Magnitude / 3
						b.CurveSize1 = tans[k + 1].Magnitude / 3
						if body then
							b.Transparency = if k == n then tip :: NumberSequence else body
						end
						if show then
							b.Enabled = true
						end
					end
				end
			end
			i += 1
		end
	end
end

-- A point's recent path (a hand, a shot): record() once a frame, at(age) = where it was `age` seconds ago
-- (effect time), for ribbons that stream along behind a moving part.
export type Track = { record: () -> (), at: (age: number) -> Vector3 }

function FX.track(part: BasePart, offset: Vector3?, keep: number?): Track
	local span = keep or 0.5
	local times: { number } = {}
	local pos: { Vector3 } = {}
	local last = part.Position
	local function record()
		if part.Parent then
			last = if offset then part.CFrame:PointToWorldSpace(offset) else part.Position
		end
		if #times > 0 and times[#times] >= fxTime then
			pos[#pos] = last
			return
		end
		table.insert(times, fxTime)
		table.insert(pos, last)
		while #times > 2 and fxTime - times[2] > span do
			table.remove(times, 1)
			table.remove(pos, 1)
		end
	end
	local function at(age: number): Vector3
		local want = fxTime - age
		for k = #times, 1, -1 do
			if times[k] <= want then
				if k == #times then
					return pos[k]
				end
				local f = (want - times[k]) / math.max(times[k + 1] - times[k], 1e-4)
				return pos[k]:Lerp(pos[k + 1], f)
			end
		end
		return pos[1] or last
	end
	record()
	return { record = record, at = at }
end

-- Runs fn(e) every frame for `life` seconds of effect time (e = seconds since it started): carriers that sit
-- between two hands, pieces that orbit a moving body. Hitstop and slow motion hold it like everything else.
-- fn isn't called again once e passes life, so cleanup that must happen belongs before that (leave a margin: a
-- frame can be 30 ms or more). stop() ends it early (a ticker with a long life whose job is done).
type Ticker = { t0: number, life: number, fn: (e: number) -> () }
local tickers: { Ticker } = {}

export type TickHandle = { stop: () -> () }

function FX.tick(life: number, fn: (e: number) -> ()): TickHandle
	local tk: Ticker = { t0 = fxTime, life = life, fn = fn }
	table.insert(tickers, tk)
	return {
		stop = function()
			tk.life = -1
		end,
	}
end

-- A ticker that errors is stopped with one warning (2026-11-08): a throwing callback used to abort the whole frame's
-- step every frame of its life, stalling every timer, beam, ribbon and emitter recycle in the game.
local tickerErrors: { [string]: boolean } = {}

local function stepTickers()
	local i = 1
	while i <= #tickers do
		local tk = tickers[i]
		local e = fxTime - tk.t0
		if e > tk.life then
			tickers[i] = tickers[#tickers]
			tickers[#tickers] = nil
		else
			local ok: boolean, err: any = pcall(tk.fn :: any, e)
			if not ok then
				tk.life = -1
				local key = tostring(err)
				if not tickerErrors[key] then
					tickerErrors[key] = true
					warn(`[FX] a ticker failed and was stopped: {err}`)
				end
			end
			i += 1
		end
	end
end

-- ------------------------------------------------------------------ lights

local MAX_LIGHTS = 6
local liveLights = 0

-- A short light spike: full at once, fading over `life` (flicker for fire).
function FX.light(
	at: Vector3,
	color: Color3,
	range: number,
	brightness: number,
	life: number,
	flicker: boolean?
)
	if liveLights >= MAX_LIGHTS or FX.quality() < 0.4 then
		return
	end
	liveLights += 1
	local p = take("block")
	p.Transparency = 1
	p.Size = Vector3.one * 0.2
	p.CFrame = CFrame.new(at)
	p.Parent = FX.folder()
	local l = p:FindFirstChildOfClass("PointLight") or Instance.new("PointLight")
	l.Color = color
	l.Range = range
	l.Shadows = false
	l.Brightness = brightness
	l.Enabled = true
	l.Parent = p
	local t0 = fxTime
	local c: RBXScriptConnection? = nil
	c = RunService.RenderStepped:Connect(function()
		local k = (fxTime - t0) / life
		if k >= 1 then
			if c then
				c:Disconnect()
			end
			l.Enabled = false
			liveLights -= 1
			give("block", p)
			return
		end
		local f = if flicker then 0.75 + 0.25 * math.noise(os.clock() * 14, 0.5) else 1
		l.Brightness = brightness * (1 - k) * (1 - k) * f
	end)
end

-- ------------------------------------------------------------------ ground

export type Ground = {
	pos: Vector3,
	normal: Vector3,
	material: Enum.Material,
	color: Color3,
	hit: boolean,
}

-- What is under `at` (ignoring effects and `ignore`): where rings sit and what rocks are made of.
-- one RaycastParams for every ground check (2026-11-07 review: a new one per call, many a frame, was garbage)
local groundParams = RaycastParams.new()
groundParams.FilterType = Enum.RaycastFilterType.Exclude
groundParams.RespectCanCollide = true
groundParams.IgnoreWater = false

function FX.ground(at: Vector3, ignore: Instance?, depth: number?): Ground
	local params = groundParams
	params.FilterDescendantsInstances = if ignore then { FX.folder(), ignore } else { FX.folder() }
	local hit =
		workspace:Raycast(at + Vector3.new(0, 2, 0), Vector3.new(0, -(depth or 40), 0), params)
	if not hit then
		return {
			pos = at - Vector3.new(0, 3, 0),
			normal = Vector3.yAxis,
			material = Enum.Material.Slate,
			color = Color3.fromRGB(120, 110, 100),
			hit = false,
		}
	end
	local material = hit.Material
	local color: Color3
	local inst = hit.Instance
	if inst:IsA("Terrain") then
		local ok, c = pcall(function()
			return inst:GetMaterialColor(material)
		end)
		color = if ok then c else Color3.fromRGB(120, 110, 100)
		if material == Enum.Material.Water then
			material = Enum.Material.Glass
		end
	elseif inst:IsA("BasePart") then
		color = inst.Color
	else
		color = Color3.fromRGB(120, 110, 100)
	end
	return {
		pos = hit.Position,
		normal = hit.Normal,
		material = material,
		color = color,
		hit = true,
	}
end

local ROCKS = { "rock_a", "rock_b", "rock_c" }

-- A ring of rocks punched up out of the ground around `center` (copying its material and color):
-- they pop up past their rest pose, hold for `linger`, then sink away.
function FX.craterRocks(g: Ground, radius: number, n: number, size: number, linger: number)
	for i = 1, n do
		local a = (i / n) * math.pi * 2 + math.random() * 0.4
		local r = radius * (0.85 + math.random() * 0.3)
		local pos = g.pos + Vector3.new(math.cos(a) * r, 0, math.sin(a) * r)
		local s = size * (0.7 + math.random() * 0.6)
		local tiltAway = CFrame.lookAt(pos, pos + Vector3.new(math.cos(a), 0, math.sin(a)))
			* CFrame.Angles(math.rad(-25 - math.random() * 30), 0, math.random() * 2)
		local up = tiltAway + Vector3.new(0, s * 0.15, 0)
		local down = tiltAway - Vector3.new(0, s * 0.9, 0)
		local name = ROCKS[(i % 3) + 1]
		FX.mesh(name, {
			cf = down,
			toCF = up,
			size = Vector3.new(s, s * 0.8, s),
			color = g.color,
			material = g.material,
			t = 0,
			toT = 0,
			life = 0.14,
			ease = "back",
		})
		FX.mesh(name, {
			cf = up,
			toCF = down,
			size = Vector3.new(s, s * 0.8, s),
			color = g.color,
			material = g.material,
			t = 0,
			toT = 0.2,
			fadeAt = 0.7,
			life = 0.5,
			delay = 0.14 + linger,
			ease = "in",
		})
	end
end

-- Rocks flung out from `at` in arcs (slams, boulder hits), falling and tumbling, then fading.
function FX.debris(at: Vector3, g: Ground, n: number, size: number, speed: number)
	for i = 1, n do
		local a = math.random() * math.pi * 2
		local up = 0.6 + math.random() * 0.8
		local v = Vector3.new(math.cos(a), up, math.sin(a)) * speed * (0.6 + math.random() * 0.6)
		local s = size * (0.5 + math.random() * 0.7)
		FX.mesh(ROCKS[(i % 3) + 1], {
			cf = CFrame.new(at) * CFrame.Angles(math.random() * 6, math.random() * 6, 0),
			size = Vector3.one * s,
			color = g.color,
			material = g.material,
			t = 0,
			toT = 1,
			fadeAt = 0.75,
			life = 0.9,
			vel = v,
			grav = 70,
			tumble = Vector3.new(
				math.random() * 8 - 4,
				math.random() * 8 - 4,
				math.random() * 8 - 4
			),
		})
	end
end

-- ------------------------------------------------------------------ screen

local shakeAmount = 0
local fovBase: number? = nil
local fovKickUntil = 0

function FX.shake(strength: number)
	shakeAmount = math.max(shakeAmount, strength * FX.settings.shake)
end

function FX.fovKick(degrees: number, inT: number?, outT: number?)
	local camera = workspace.CurrentCamera
	if not camera then
		return
	end
	if not fovBase then
		fovBase = camera.FieldOfView
	end
	local base = fovBase :: number
	local tin, tout = inT or 0.06, outT or 0.3
	fovKickUntil = os.clock() + tin
	TweenService
		:Create(camera, TweenInfo.new(tin, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			FieldOfView = base + degrees,
		})
		:Play()
	task.delay(tin, function()
		if os.clock() >= fovKickUntil then
			TweenService
				:Create(
					camera,
					TweenInfo.new(tout, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
					{
						FieldOfView = base,
					}
				)
				:Play()
		end
	end)
end

-- A slow FOV pull (an ultimate's charge narrows the view onto it): eases to `degrees` off the base over `inT`,
-- holds `hold`, and eases back over `outT` unless a kick (the release) has taken the camera over since. The return
-- is on effect time, in step with the charge (hitstop and the review's slow motion hold it too).
function FX.fovPull(degrees: number, inT: number, hold: number, outT: number)
	local camera = workspace.CurrentCamera
	if not camera then
		return
	end
	if not fovBase then
		fovBase = camera.FieldOfView
	end
	local base = fovBase :: number
	local started = os.clock()
	fovKickUntil = started + inT + hold
	TweenService
		:Create(camera, TweenInfo.new(inT, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), {
			FieldOfView = base + degrees,
		})
		:Play()
	FX.after(inT + hold, function()
		-- a kick since the pull started owns the return
		if fovKickUntil == started + inT + hold then
			TweenService
				:Create(
					camera,
					TweenInfo.new(outT, Enum.EasingStyle.Sine, Enum.EasingDirection.Out),
					{
						FieldOfView = base,
					}
				)
				:Play()
		end
	end)
end

-- The world dims and warms under an ultimate's charge so its fire is the brightest thing on screen: a tint toward
-- `color` and a little darker over `inT`, held `hold` (effect time, like the charge), back over `outT`. Its own
-- ColorCorrection, so impact frames and flashes don't reset it. Halved in reduced-flashing mode.
local dimCC: ColorCorrectionEffect? = nil
local dimToken = 0

function FX.dim(color: Color3, strength: number, inT: number, hold: number, outT: number)
	local c = dimCC
	if not (c and c.Parent) then
		local made = Instance.new("ColorCorrectionEffect")
		made.Name = "EB_FXDim"
		made.Parent = Lighting
		dimCC = made
		c = made
	end
	local cc0 = c :: ColorCorrectionEffect
	local k = if FX.settings.reducedFlashing then strength * 0.5 else strength
	dimToken += 1
	local token = dimToken
	TweenService
		:Create(cc0, TweenInfo.new(inT, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), {
			TintColor = Color3.new(1, 1, 1):Lerp(color, k),
			Brightness = -0.14 * k,
			Contrast = 0.2 * k,
			Saturation = 0.15 * k,
		})
		:Play()
	FX.after(inT + hold, function()
		if token == dimToken and cc0.Parent then
			TweenService
				:Create(cc0, TweenInfo.new(outT, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {
					TintColor = Color3.new(1, 1, 1),
					Brightness = 0,
					Contrast = 0,
					Saturation = 0,
				})
				:Play()
		end
	end)
end

local cc: ColorCorrectionEffect? = nil

local function correction(): ColorCorrectionEffect
	local existing = cc
	if existing and existing.Parent then
		return existing
	end
	local c = Instance.new("ColorCorrectionEffect")
	c.Name = "EB_FXFlash"
	c.Parent = Lighting
	cc = c
	return c
end

-- A brief screen tint toward `color` (skill hits on you, ultimates). Reduced-flashing mode halves it.
function FX.flash(color: Color3, strength: number, seconds: number)
	local c = correction()
	local k = if FX.settings.reducedFlashing then strength * 0.35 else strength
	c.TintColor = Color3.new(1, 1, 1):Lerp(color, k)
	c.Brightness = 0.08 * k
	TweenService
		:Create(c, TweenInfo.new(seconds, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			TintColor = Color3.new(1, 1, 1),
			Brightness = 0,
		})
		:Play()
end

-- Black-and-white impact frames for ultimates: `frames` alternating frames of about 0.1 s, the
-- fighters' silhouettes in the opposite color. Off in the comfort settings and in reduced flashing.
function FX.impactFrames(frames: number, models: { Model })
	if not FX.settings.impactFrames or FX.settings.reducedFlashing then
		return
	end
	local c = correction()
	local highlights: { Highlight } = {}
	for _, m in models do
		local h = Instance.new("Highlight")
		h.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
		h.OutlineTransparency = 1
		h.FillTransparency = 0
		h.Parent = m
		table.insert(highlights, h)
	end
	task.spawn(function()
		for i = 1, frames do
			local white = i % 2 == 1
			c.Saturation = -1
			c.Contrast = if white then 3 else 3
			c.Brightness = if white then 0.6 else -0.6
			for _, h in highlights do
				h.FillColor = if white then Color3.new(0, 0, 0) else Color3.new(1, 1, 1)
			end
			task.wait(0.07)
		end
		c.Saturation, c.Contrast, c.Brightness = 0, 0, 0
		for _, h in highlights do
			h:Destroy()
		end
	end)
end

-- Effect time's speed: 1 plays, below 1 is slow motion, 0 holds the frame (emitters freeze with it). For
-- looking at effects frame by frame (art/vfx/review.py); play never calls it.
function FX.setTimeScale(s: number)
	timeScale = math.max(0, s)
	for _, rig in busyRigs do
		rig.emitter.TimeScale = timeScale
	end
	for e in liveStreams do
		e.TimeScale = timeScale
	end
end

-- Hitstop for effects: effect time stops and live emitters freeze (TimeScale 0) for `seconds`.
function FX.hitstop(seconds: number)
	if seconds <= 0 then
		return
	end
	local untilTime = os.clock() + seconds
	if untilTime > freezeUntil then
		freezeUntil = untilTime
	end
	frozen = true
	for _, rig in busyRigs do
		rig.emitter.TimeScale = 0
	end
	for e in liveStreams do
		e.TimeScale = 0
	end
end

-- Shake moves the camera, never turns it: the camera scripts read its look direction back each
-- frame, so a rotation would add up into aim drift.
local function cameraStep(dt: number)
	if shakeAmount <= 0.001 then
		shakeAmount = 0
		return
	end
	local camera = workspace.CurrentCamera
	if camera then
		local t = os.clock() * 40
		local x = math.noise(t, 0, 0) * shakeAmount
		local y = math.noise(0, t, 0) * shakeAmount
		local cf = camera.CFrame
		camera.CFrame = cf + (cf.RightVector * x + cf.UpVector * y) * 1.2
	end
	shakeAmount *= math.exp(-7 * dt)
end

local function step(dt: number)
	local clock = os.clock()
	if clock < freezeUntil then
		frozen = true
		return
	end
	if frozen then
		frozen = false
		for _, rig in busyRigs do
			rig.emitter.TimeScale = timeScale
		end
		for e in liveStreams do
			e.TimeScale = timeScale
		end
	end
	-- (a hitch longer than 0.1 s is played as 0.1 s: tickers clean up on their last frames, which a jump past
	-- their margin would skip, leaving chunks and sheets in the world)
	fxTime += math.min(dt, 0.1) * timeScale
	local i = 1
	while i <= #anims do
		local a = anims[i]
		if stepAnim(a) then
			i += 1
		else
			give(a.pool, a.part)
			anims[i] = anims[#anims]
			anims[#anims] = nil
		end
	end
	stepTickers()
	stepBeams()
	stepRibbons()
	local n = 1
	while n <= #timers do
		local tm = timers[n]
		if fxTime >= tm.due then
			timers[n] = timers[#timers]
			timers[#timers] = nil
			task.spawn(tm.fn)
		else
			n += 1
		end
	end
	local j = 1
	while j <= #busyRigs do
		local rig = busyRigs[j]
		if fxTime >= rig.freeAt then
			rig.part.Parent = nil
			busyRigs[j] = busyRigs[#busyRigs]
			busyRigs[#busyRigs] = nil
			if #rigPool < 160 then -- rings of bursts take a rig per point
				table.insert(rigPool, rig)
			else
				rig.part:Destroy()
			end
		else
			j += 1
		end
	end
end

-- ------------------------------------------------------------------ small helpers

-- The root part of a fighter model, if it has one.
function FX.rootOf(model: Instance?): BasePart?
	if not model or not model:IsA("Model") then
		return nil
	end
	local p = model.PrimaryPart or model:FindFirstChild("HumanoidRootPart")
	return if p and p:IsA("BasePart") then p else nil
end

-- (2026-11-12, the styles and ranged overhaul) An NPC enemy's server model is only its hitbox: the body a player
-- sees is a separate model EnemyController draws and registers here. An effect that marks a spot on a victim's body
-- (pressure points, a stuck knife) asks for the drawn body.
local bodies: { [Instance]: Model } = setmetatable({}, { __mode = "k" }) :: any
FX.bodies = bodies

-- The body a player sees for `model`: an enemy's drawn body, else the model itself.
function FX.bodyOf(model: Model): Model
	local body = FX.bodies[model]
	return if body and body.Parent then body else model
end

-- A named part of a fighter (a hand), if it has one: on the model, else on its drawn body (an enemy's hitbox has
-- no limbs).
function FX.partOf(model: Instance?, name: string): BasePart?
	local p = model and model:FindFirstChild(name)
	if not p and model then
		local body = FX.bodies[model]
		p = if body then body:FindFirstChild(name) else nil
	end
	return if p and p:IsA("BasePart") then p else nil
end

-- Runs fn after `seconds` of effect time (hitstop delays it too). 0 runs it now.
function FX.after(seconds: number, fn: () -> ())
	local others = FX.others
	local function run()
		local prev = FX.others
		FX.others = others
		fn()
		FX.others = prev
	end
	if seconds <= 0 then
		task.spawn(run)
		return
	end
	table.insert(timers, { due = fxTime + seconds, fn = run })
end

-- A flat-on-the-ground CFrame at a ground hit (Y along the surface normal).
function FX.onGround(g: Ground, yaw: number?): CFrame
	local n = g.normal
	local right = n:Cross(Vector3.zAxis)
	if right.Magnitude < 1e-3 then
		right = Vector3.xAxis
	end
	right = right.Unit
	local back = right:Cross(n).Unit
	return CFrame.fromMatrix(g.pos + n * 0.05, right, n, back) * CFrame.Angles(0, yaw or 0, 0)
end

-- Kept from the placeholder API: an expanding, fading ball and a ground ring.
function FX.burst(at: Vector3, color: Color3, from: number, to: number, seconds: number)
	FX.mesh("ball", {
		cf = CFrame.new(at),
		size = Vector3.one * from,
		toSize = Vector3.one * to,
		color = color,
		t = 0.1,
		life = seconds,
	})
end

function FX.ring(at: Vector3, color: Color3, from: number, to: number, seconds: number)
	FX.mesh("ring", {
		cf = CFrame.new(at + Vector3.new(0, 0.05, 0)),
		size = Vector3.new(from, 0.05, from),
		toSize = Vector3.new(to, 0.05, to),
		color = color,
		t = 0.15,
		life = seconds,
	})
end

RunService.RenderStepped:Connect(step)
RunService:BindToRenderStep("EB_CameraShake", Enum.RenderPriority.Camera.Value + 1, cameraStep)

return FX
