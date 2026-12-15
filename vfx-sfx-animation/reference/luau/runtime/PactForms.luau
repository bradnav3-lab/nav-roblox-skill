--!strict
-- PactForms: the Spirit Pact forms (the Arts overhaul, 2026-11-08; docs/ARTS_OVERHAUL.md section 4). The owner, after
-- testing the blocky toys with the rider sitting on them: "make the transformation animals looks a million times better
-- ... so dramatic and cool looking ... when transforming into something the users character has to go away". The bar
-- is the dragon transformation everyone knows from Blox Fruits: a huge, smooth, menacing creature with horns, mane and
-- spikes bursting out of a screen-filling flash.
--
-- The creatures are hero models (art/npc/forms, loaded by Systems/FormKit into ReplicatedStorage.EB_FormKit): one
-- skinned body with its colour map and a Neon glow mesh on the same bones, posed here every frame on every client from
-- the rider's HumanoidRootPart (nothing about the body is replicated):
--   river_serpent  a 41-stud eastern water dragon. Its spine follows the path its head has swum (follow the leader
--                  with a bend limit, a travelling swim wave on top, banking into turns); hovering, the head wanders
--                  so the body keeps coiling; the jaw breathes and snaps on attacks, the whiskers trail (Verlet), the
--                  legs paddle. Drips fall off it, glass water spirals round it, its pearl lights the ground.
--   phoenix        a 29-stud fire bird. Its wings beat (hard and fast climbing, deep strokes hovering, a glide in
--                  long flaps cruising, tucked in a dive), it banks into turns and pitches with the climb, its six
--                  tail plumes trail on Verlet chains, the head steadies against the beat. Flame streams off the
--                  wing tips and plumes (VolumeFX), embers drift, a heat glow lights the ground.
-- While EB_Form is set the rider's own body is hidden for this client (every part, decal, accessory, held item, label,
-- emitter and shadow), re-applied each frame after the camera; CanQuery/CanCollide stay so server hits still land.
-- Transform in and out are the most dramatic beat in the game: the Art modules call PactForms.transformCast from their
-- V cast (charge: the element swallows the caster; release: a screen-filling flash, a shockwave, the creature bursts
-- out; or, already in form, the creature dissolves back into its element) and PactForms.formEffect for the server's
-- transform / form_end effects. CombatFX calls PactForms.onCast for every cast by a formed fighter: the creature acts it
-- out. ArtKit.hand points at the creature (the serpent's mouth, the phoenix's wings and talons) while in form.
-- CombatFX.watchForm calls PactForms.watch(character) for every player's character (again on stream-in).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage.Shared
local CombatRules = require(Shared.CombatRules)
local FormAssets = require(Shared.FormAssets)
local ArtKit = require(script.Parent.ArtKit)
local FX = require(script.Parent.FX)
local T = require(script.Parent.FXTemplates)
local VolumeFX = require(script.Parent.VolumeFX)
local WaterFX = require(script.Parent.WaterFX)

local PactForms = {}

local player = Players.LocalPlayer
local WHITE = Color3.new(1, 1, 1)
local UP = Vector3.yAxis

type Look = {
	glow: Color3,
	glowHot: Color3,
	light: Color3,
	zoom: number, -- the rider's minimum camera distance in form (the creature fills the screen, the camera stays out)
	camUp: number, -- the camera looks at a point this far above the rider
	hitAt: number, -- the V cast's release (ultimate frames: 1.0 s), used when no spec is at hand
}
local LOOK: { [string]: Look } = {
	river_serpent = {
		glow = Color3.fromRGB(90, 236, 255),
		glowHot = Color3.fromRGB(225, 253, 255),
		light = Color3.fromRGB(70, 210, 255),
		zoom = 25,
		camUp = 5,
		hitAt = 1.0,
	},
	phoenix = {
		glow = Color3.fromRGB(255, 168, 56),
		glowHot = Color3.fromRGB(255, 240, 190),
		light = Color3.fromRGB(255, 140, 50),
		zoom = 27,
		camUp = 3.5,
		hitAt = 1.0,
	},
}

-- the V cast's release (its hitAt from the config), per form
local holds: { [string]: number } = {}
local function holdOf(id: string): number
	local h = holds[id]
	if h then
		return h
	end
	local spec = CombatRules.spec("power", id, "v")
	local v: number = if spec then spec.hitAt else (if LOOK[id] then LOOK[id].hitAt else 1)
	holds[id] = v
	return v
end

-- ------------------------------------------------------------------ small maths

local function flat(v: Vector3): Vector3
	local f = Vector3.new(v.X, 0, v.Z)
	return if f.Magnitude > 1e-4 then f.Unit else Vector3.new(0, 0, -1)
end

local function unitOr(v: Vector3, fallback: Vector3): Vector3
	return if v.Magnitude > 1e-5 then v.Unit else fallback
end

local function damp(rate: number, dt: number): number
	return 1 - math.exp(-rate * dt)
end

local function smooth01(x: number): number
	local t = math.clamp(x, 0, 1)
	return t * t * (3 - 2 * t)
end

-- the shortest rotation taking unit vector a to unit vector b
local function rotBetween(a: Vector3, b: Vector3): CFrame
	local d = math.clamp(a:Dot(b), -1, 1)
	if d > 0.99999 then
		return CFrame.identity
	end
	local axis = a:Cross(b)
	if axis.Magnitude < 1e-6 then
		axis = a:Cross(Vector3.xAxis)
		if axis.Magnitude < 1e-6 then
			axis = a:Cross(Vector3.zAxis)
		end
	end
	return CFrame.fromAxisAngle(axis.Unit, math.acos(d))
end

local function rotOnly(cf: CFrame): CFrame
	return cf - cf.Position
end

local function angles(x: number, y: number, z: number): CFrame
	return CFrame.Angles(x, y, z)
end

-- ------------------------------------------------------------------ the kit and a creature's rig

type Rig = {
	id: string, -- the creature it is
	model: Model,
	body: MeshPart,
	glow: MeshPart?,
	bones: { [string]: Bone },
	glowBones: { [string]: Bone },
	rest: { [string]: Vector3 }, -- every bone's rest position in the form's space
	q: { [string]: CFrame }, -- every bone's rest rotation (the part's axes)
	anchors: { [string]: Vector3 },
	lamp: Attachment,
	light: PointLight,
	size: Vector3, -- the body's imported size (a skinned mesh scales round its bones: never resize it)
}

local function formKit(): Folder?
	local k = ReplicatedStorage:FindFirstChild("EB_FormKit")
	if k and k:IsA("Folder") and k:GetAttribute("EB_Ready") == true then
		return k
	end
	return nil
end

local function bonesOf(p: Instance): { [string]: Bone }
	local out: { [string]: Bone } = {}
	for _, d in p:GetDescendants() do
		if d:IsA("Bone") then
			out[d.Name] = d
		end
	end
	return out
end

-- the glow mesh's bones worth driving (the rest carry nothing of it)
local GLOW_SKIP: { [string]: { [string]: boolean } } = {
	river_serpent = {
		wkL1 = true,
		wkL2 = true,
		wkR1 = true,
		wkR2 = true,
		legFL_1 = true,
		legFL_2 = true,
		legFL_3 = true,
		legFR_1 = true,
		legFR_2 = true,
		legFR_3 = true,
		legRL_1 = true,
		legRL_2 = true,
		legRL_3 = true,
		legRR_1 = true,
		legRR_2 = true,
		legRR_3 = true,
	},
	phoenix = {
		body = true,
		neck1 = true,
		neck2 = true,
		neck3 = true,
		beak = true,
		tail = true,
		legL1 = true,
		legL2 = true,
		legR1 = true,
		legR2 = true,
	},
}

local warnedRest: { [string]: boolean } = {}

local function quiet(p: BasePart, shadow: boolean)
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Massless = true
	p.CastShadow = shadow
end

local function buildRig(id: string): Rig?
	local kit = formKit()
	local info = FormAssets.forms[id]
	local look = LOOK[id]
	if not (kit and info and look) then
		return nil
	end
	local srcBody = kit:FindFirstChild(id)
	local srcGlow = kit:FindFirstChild(id .. "_glow")
	if not (srcBody and srcBody:IsA("MeshPart")) then
		return nil
	end
	-- each bone's rest frame, read off the untouched template, in the part's space
	local q: { [string]: CFrame } = {}
	local srcBones = bonesOf(srcBody)
	local rootB = srcBones.root
	if not rootB then
		return nil
	end
	local base = srcBody.CFrame
	local origin = base:ToObjectSpace(rootB.WorldCFrame).Position
	for name, b in srcBones do
		local rel = base:ToObjectSpace(b.WorldCFrame)
		q[name] = rotOnly(rel)
		local want = info.bones[name]
		if want and (rel.Position - origin - want).Magnitude > 0.08 and not warnedRest[id] then
			warnedRest[id] = true
			warn(`[PactForms] {id}.{name} rests at {rel.Position - origin}, built at {want}`)
		end
	end
	local model = Instance.new("Model")
	model.Name = "EB_PactForm"
	local body = srcBody:Clone()
	quiet(body, true)
	body.Parent = model
	local glow: MeshPart? = nil
	local glowBones: { [string]: Bone } = {}
	if srcGlow and srcGlow:IsA("MeshPart") then
		local g = srcGlow:Clone()
		quiet(g, false)
		g.Material = Enum.Material.Neon
		g.Color = look.glow
		g.Parent = model
		glow = g
		local skip = GLOW_SKIP[id] or {}
		for name, b in bonesOf(g) do
			if name ~= "root" and not skip[name] then
				glowBones[name] = b
			end
		end
	end
	local lamp = Instance.new("Attachment")
	lamp.Name = "EB_FormLamp"
	lamp.Parent = body
	local light = Instance.new("PointLight")
	light.Color = look.light
	light.Range = 22
	light.Brightness = 1.8
	light.Shadows = false
	light.Parent = lamp
	local bones = bonesOf(body)
	bones.root = nil :: any
	if glow and next(glowBones) == nil then
		glow:Destroy()
	end
	return {
		id = id,
		model = model,
		body = body,
		glow = if next(glowBones) then glow else nil,
		bones = bones,
		glowBones = glowBones,
		rest = info.bones,
		q = q,
		anchors = info.anchors,
		lamp = lamp,
		light = light,
		size = body.Size,
	}
end

-- ------------------------------------------------------------------ the per-character record

type Act = {
	kind: string, -- "strike", "roar", "surge", "coil", "fold"
	t0: number, -- effect time the move started
	hitAt: number,
	len: number,
}

type Chain = { pts: { Vector3 }, prev: { Vector3 }, rest: { Vector3 } }

type Form = {
	char: Model,
	id: string?, -- the creature (from EB_Form or the cast)
	rig: Rig?,
	confirmed: boolean, -- EB_Form says the server has us in form
	-- timeline (effect time; 0 = never)
	castIn: number, -- a V cast into the form started
	castOut: number, -- a V cast out of the form started
	burstAt: number, -- the creature burst out
	goneAt: number, -- the creature dissolved
	hideFrom: number, -- the rider is hidden from this time on (math.huge = not)
	pendingUntil: number, -- a predicted creature with no EB_Form yet gives up at this time
	retryAt: number,
	visible: boolean,
	wantShow: boolean, -- EB_Form is set but the kit wasn't in: keep trying
	shownAt: number,
	fade: number, -- 0 solid .. 1 gone (the dissolve)
	-- motion
	last: number,
	acc: number,
	frame: number,
	vel: Vector3,
	lastRoot: Vector3?,
	move: number, -- 0 hovering .. 1 travelling
	lift: number,
	groundY: number,
	groundAt: number,
	act: Act?,
	emerge: number, -- effect time the creature burst out (its first huge move), 0 = none
	G: { [string]: CFrame }, -- the latest posed frame of every bone (also ArtKit's anchors)
	-- serpent
	chain: { Vector3 },
	headPos: Vector3,
	look: Vector3,
	yawRate: number,
	jaw: number,
	whiskers: { [string]: Chain },
	streams: { WaterFX.Body },
	dripAt: number,
	-- phoenix
	yaw: number,
	pitch: number,
	bank: number,
	phi: number,
	freq: number,
	glide: number,
	dive: number,
	cycle: number,
	plumes: { Chain },
	crest: number,
	crestVel: number,
	emberAt: number,
	flameAt: number,
	ambientAt: number,
}

local forms: { [Model]: Form } = {}
local watched: { [Model]: { RBXScriptConnection } } = {}
local stepConn: RBXScriptConnection? = nil
local hideBound = false

local function newForm(char: Model): Form
	return {
		char = char,
		id = nil,
		rig = nil,
		confirmed = false,
		castIn = 0,
		castOut = 0,
		burstAt = 0,
		goneAt = 0,
		hideFrom = math.huge,
		pendingUntil = 0,
		retryAt = 0,
		visible = false,
		wantShow = false,
		shownAt = 0,
		fade = 0,
		last = 0,
		acc = 0,
		frame = 0,
		vel = Vector3.zero,
		lastRoot = nil,
		move = 0,
		lift = 0,
		groundY = -math.huge,
		groundAt = 0,
		act = nil,
		emerge = 0,
		G = {},
		chain = {},
		headPos = Vector3.zero,
		look = Vector3.new(0, 0, -1),
		yawRate = 0,
		jaw = 0,
		whiskers = {},
		streams = {},
		dripAt = 0,
		yaw = 0,
		pitch = 0,
		bank = 0,
		phi = 0,
		freq = 1.6,
		glide = 0,
		dive = 0,
		cycle = 0,
		plumes = {},
		crest = 0,
		crestVel = 0,
		emberAt = 0,
		flameAt = 0,
		ambientAt = 0,
	}
end

local function rootOf(char: Model): BasePart?
	local r = char:FindFirstChild("HumanoidRootPart")
	return if r and r:IsA("BasePart") then r else nil
end

local function formIdOf(char: Model): string?
	local id = char:GetAttribute("EB_Form")
	return if type(id) == "string" and LOOK[id] then id else nil
end

local function mine(f: Form): boolean
	return f.char == player.Character
end

-- ------------------------------------------------------------------ hiding the rider (every client)

type PartSave = { t: number, shadow: boolean }
type Hidden = {
	parts: { [BasePart]: PartSave }, -- what each part was before (its Transparency and CastShadow)
	decals: { [Decal]: number }, -- each decal's Transparency before
	toggles: { [Instance]: boolean }, -- labels, emitters and lights this turned off
	conns: { RBXScriptConnection },
}
local hidden: { [Model]: Hidden } = {}

-- What a hidden rider loses besides its parts and decals. Highlights stay on: they skip fully transparent parts, so
-- a status tint, an ultimate's impact-frame silhouette or a charge glow lands on the creature instead.
-- (not Trails or Beams: their owners switch them on and off for each use, like a fist's smear, and a switch-off
-- made while this holds them off can't be seen, so restoring them would leave one on for good)
local TOGGLES = { "LayerCollector", "ParticleEmitter", "Light", "Fire", "Smoke", "Sparkles" }

local function isToggle(d: Instance): boolean
	for _, c in TOGGLES do
		if d:IsA(c) then
			return true
		end
	end
	return false
end

local function inForm(d: Instance): boolean
	return d:FindFirstAncestor("EB_PactForm") ~= nil
end

-- Hidden on this client only: Transparency 1 (local: client changes to a character never replicate; the camera's
-- transparency code only writes LocalTransparencyModifier, which can't bring a Transparency-1 part back), no shadow;
-- CanQuery and CanCollide stay, so the server's hits still land.
local function hideOne(h: Hidden, d: Instance)
	if d.Name == "EB_PactForm" or inForm(d) then
		return
	end
	if d:IsA("BasePart") then
		if h.parts[d] == nil then
			h.parts[d] = { t = d.Transparency, shadow = d.CastShadow }
		end
		d.Transparency = 1
		d.CastShadow = false
	elseif d:IsA("Decal") then
		if h.decals[d] == nil then
			h.decals[d] = d.Transparency
		end
		d.Transparency = 1
	elseif isToggle(d) then
		if (d :: any).Enabled then
			h.toggles[d] = true
			(d :: any).Enabled = false
		end
	end
end

local function hideStep()
	for char, h in hidden do
		if char.Parent == nil then
			continue
		end
		for p, save in h.parts do
			if p.Transparency ~= 1 then
				save.t = p.Transparency -- the server changed it: that's what comes back
				p.Transparency = 1
			end
		end
		for d in h.decals do
			if d.Transparency ~= 1 then
				h.decals[d] = d.Transparency
				d.Transparency = 1
			end
		end
		for d in h.toggles do
			if (d :: any).Enabled then
				(d :: any).Enabled = false -- re-made or switched back on by its owner (a label)
			end
		end
	end
	if next(hidden) == nil and hideBound then
		hideBound = false
		RunService:UnbindFromRenderStep("EB_FormHide")
	end
end

local function hideRider(char: Model)
	if hidden[char] then
		return
	end
	local h: Hidden = { parts = {}, decals = {}, toggles = {}, conns = {} }
	hidden[char] = h
	for _, d in char:GetDescendants() do
		hideOne(h, d)
	end
	table.insert(
		h.conns,
		char.DescendantAdded:Connect(function(d)
			hideOne(h, d)
		end)
	)
	table.insert(
		h.conns,
		char.DescendantRemoving:Connect(function(d)
			if d:IsA("BasePart") then
				h.parts[d] = nil
			elseif d:IsA("Decal") then
				h.decals[d] = nil
			end
			h.toggles[d] = nil
		end)
	)
	if not hideBound then
		hideBound = true
		-- after the camera, whose transparency code rewrites the local character's modifiers every frame
		RunService:BindToRenderStep("EB_FormHide", Enum.RenderPriority.Camera.Value + 3, hideStep)
	end
end

local function revealRider(char: Model)
	local h = hidden[char]
	if not h then
		return
	end
	hidden[char] = nil
	for _, c in h.conns do
		c:Disconnect()
	end
	for p, save in h.parts do
		if p.Parent then
			p.Transparency = save.t
			p.CastShadow = save.shadow
		end
	end
	for d, t in h.decals do
		if d.Parent then
			d.Transparency = t
		end
	end
	for d in h.toggles do
		if d.Parent then
			(d :: any).Enabled = true
		end
	end
end

-- ------------------------------------------------------------------ the rider's camera

type CamSave = { minZoom: number, maxZoom: number, offset: Vector3, dist: number }
local camSave: CamSave? = nil
local pendingMax: number? = nil -- the player's own max zoom while cameraOff's pull-in is still holding it down
local camForm: Form? = nil
local camBound = false

local function camStep()
	-- the camera never sits inside the serpent's trailing body: pushed up and out of it
	local f = camForm
	local cam = workspace.CurrentCamera
	if not (f and f.visible and f.id == "river_serpent" and cam) then
		return
	end
	local rig = f.rig
	if not rig then
		return
	end
	local cp = cam.CFrame.Position
	local push = Vector3.zero
	for i = 6, 30, 3 do
		local g = f.G[string.format("sp%02d", i)]
		if g then
			local d = cp - g.Position
			local r = 3.4
			if d.Magnitude < r then
				local out = unitOr(d + UP * 0.5, UP)
				push = push + out * (r - d.Magnitude)
			end
		end
	end
	if push.Magnitude > 1e-3 then
		cam.CFrame = cam.CFrame + push
	end
end

local function cameraOn(f: Form)
	local id = f.id
	local look = id and LOOK[id]
	local cam = workspace.CurrentCamera
	local hum = f.char:FindFirstChildOfClass("Humanoid")
	if not (look and cam and hum) then
		return
	end
	camForm = f
	if not camSave then
		local subject = rootOf(f.char)
		camSave = {
			minZoom = player.CameraMinZoomDistance,
			maxZoom = pendingMax or player.CameraMaxZoomDistance,
			offset = hum.CameraOffset,
			dist = if subject then (cam.CFrame.Position - subject.Position).Magnitude else 12,
		}
	end
	player.CameraMaxZoomDistance = math.max(player.CameraMaxZoomDistance, look.zoom + 20)
	player.CameraMinZoomDistance = look.zoom
	hum.CameraOffset = Vector3.new(0, look.camUp, 0)
	if not camBound then
		camBound = true
		RunService:BindToRenderStep("EB_FormCamera", Enum.RenderPriority.Camera.Value + 1, camStep)
	end
end

local function cameraOff(f: Form)
	if camForm ~= f then
		return
	end
	camForm = nil
	if camBound then
		camBound = false
		RunService:UnbindFromRenderStep("EB_FormCamera")
	end
	local s = camSave
	camSave = nil
	if not s then
		return
	end
	local hum = f.char:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.CameraOffset = s.offset
	end
	player.CameraMinZoomDistance = s.minZoom
	-- bring the camera back in to where it was (the zoom stays far out otherwise), then give the player their range
	player.CameraMaxZoomDistance = math.max(s.minZoom, math.min(s.dist, s.maxZoom))
	pendingMax = s.maxZoom
	task.delay(0.1, function()
		if camSave == nil then
			player.CameraMaxZoomDistance = s.maxZoom
		end
		pendingMax = nil
	end)
end

-- ------------------------------------------------------------------ the ground under a form

local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude
rayParams.IgnoreWater = false
rayParams.RespectCanCollide = true
local rayIgnore: { Instance } = {}

local function groundBelow(f: Form, at: Vector3, now: number): number
	if now < f.groundAt then
		return f.groundY
	end
	f.groundAt = now + 0.12
	local ignore = rayIgnore
	table.clear(ignore)
	table.insert(ignore, f.char)
	local fx = workspace:FindFirstChild("EB_FX")
	if fx then
		table.insert(ignore, fx)
	end
	for _, p in Players:GetPlayers() do
		if p.Character then
			table.insert(ignore, p.Character)
		end
	end
	rayParams.FilterDescendantsInstances = ignore
	local hit = workspace:Raycast(at + Vector3.new(0, 6, 0), Vector3.new(0, -80, 0), rayParams)
	f.groundY = if hit then hit.Position.Y else -math.huge
	return f.groundY
end

-- ------------------------------------------------------------------ acting out a move

local function actWeight(f: Form, now: number): (string?, number, number)
	-- the act's kind, its phase (0..1 through the wind-up, 1..2 through the strike and back) and its blend weight
	local a = f.act
	if not a then
		return nil, 0, 0
	end
	local tau = now - a.t0
	if tau > a.len then
		f.act = nil
		return nil, 0, 0
	end
	local phase: number
	if tau < a.hitAt then
		phase = tau / math.max(a.hitAt, 0.05)
	else
		phase = 1 + math.min(1, (tau - a.hitAt) / math.max(a.len - a.hitAt, 0.1))
	end
	local w = math.min(1, tau / 0.12) * (1 - smooth01((tau - (a.len - 0.3)) / 0.3))
	return a.kind, phase, w
end

-- ------------------------------------------------------------------ the River Serpent

local SP = 30
local SP_NAMES: { string } = {}
for i = 1, SP do
	SP_NAMES[i] = string.format("sp%02d", i)
end
local MAX_BEND = math.rad(26)
local SERPENT_LEGS = { "FL", "FR", "RL", "RR" }
local LEG_NAMES: { [string]: { string } } = {}
for _, tag in SERPENT_LEGS do
	LEG_NAMES[tag] = { "leg" .. tag .. "_1", "leg" .. tag .. "_2", "leg" .. tag .. "_3" }
end
local LEG_PHASE: { [string]: number } = { FL = 0, FR = math.pi, RL = math.pi, RR = 0 }

local function sRadius(i: number): number
	-- the body's radius at spine bone i (for the ground and the camera)
	local s = (i - 1) / (SP - 1)
	return 1.45 - 0.2 * math.abs(s - 0.3) - 1.1 * math.max(0, s - 0.55) ^ 1.2
end

local function serpentSeed(f: Form, rig: Rig, root: BasePart, from: Vector3?)
	-- lay the chain out behind the head (or straight down into the ground below `from`, to burst up out of it)
	local look = flat(root.CFrame.LookVector)
	f.look = look
	f.headPos = if from then from else root.Position
	table.clear(f.chain)
	local start = if from then from else root.Position
	for i = 1, SP do
		local s = rig.rest[SP_NAMES[i]].Z
		f.chain[i] = if from then start - UP * (s + 1) else start - look * (s + 1)
	end
	f.whiskers = {}
end

local WHISKER_NAMES = { L = { "wkL1", "wkL2", "wkL3" }, R = { "wkR1", "wkR2", "wkR3" } }
local WHISKER_TIP = { L = "whiskerL", R = "whiskerR" }
local WHISKER_STIFF = { 0, 16, 9, 5 }

local function whiskerStep(f: Form, rig: Rig, side: string, gh: CFrame, dt: number)
	local names = WHISKER_NAMES[side]
	local rest = rig.rest
	local headRest = rest.head
	local c = f.whiskers[side]
	if not c then
		local tip = rig.anchors[WHISKER_TIP[side]]
		if not (rest[names[1]] and rest[names[2]] and rest[names[3]] and tip) then
			return
		end
		local restPts = { rest[names[1]], rest[names[2]], rest[names[3]], tip }
		local pts, prev = {}, {}
		for j = 1, 4 do
			pts[j] = gh:PointToWorldSpace(restPts[j] - headRest)
			prev[j] = pts[j]
		end
		c = { pts = pts, prev = prev, rest = restPts }
		f.whiskers[side] = c
	end
	local cc = c :: Chain
	local restPts = cc.rest
	local pts, prev = cc.pts, cc.prev
	pts[1] = gh:PointToWorldSpace(restPts[1] - headRest)
	prev[1] = pts[1]
	local stiff = WHISKER_STIFF
	for j = 2, 4 do
		local target = gh:PointToWorldSpace(restPts[j] - headRest)
		local v = (pts[j] - prev[j]) * 0.86
		prev[j] = pts[j]
		pts[j] = pts[j]
			+ v
			+ (target - pts[j]) * damp(stiff[j], dt)
			+ Vector3.new(0, -4, 0) * dt * dt
	end
	for _ = 1, 2 do
		for j = 2, 4 do
			local L = (restPts[j] - restPts[j - 1]).Magnitude
			local d = pts[j] - pts[j - 1]
			pts[j] = pts[j - 1] + unitOr(d, gh.LookVector) * L
		end
	end
	local rh = rotOnly(gh)
	for j = 1, 3 do
		local restDir = unitOr(rh:VectorToWorldSpace(restPts[j + 1] - restPts[j]), gh.LookVector)
		local cur = unitOr(pts[j + 1] - pts[j], restDir)
		f.G[names[j]] = CFrame.new(pts[j]) * rotBetween(restDir, cur) * rh
	end
end

local function stepSerpent(
	f: Form,
	rig: Rig,
	root: BasePart,
	now: number,
	dt: number,
	full: boolean
)
	local rest = rig.rest
	local rc = root.CFrame
	local face = flat(rc.LookVector)
	local yawCF = CFrame.lookAt(Vector3.zero, face)
	local speed = Vector3.new(f.vel.X, 0, f.vel.Z).Magnitude
	f.move += (math.clamp((speed - 2) / 12, 0, 1) - f.move) * damp(3, dt)
	local move = f.move
	-- where the head goes: the rider, wandering round them while hovering (the body keeps coiling)
	-- hovering, the head circles the rider (a slow helix, rising and dipping) and the body coils round after it
	-- (radius 7: on a smaller circle the 34-stud body crossed itself; the follow-the-leader tail curls in like a coil)
	local ca = now * 0.7
	local idle =
		Vector3.new(math.cos(ca) * 7, 1.4 * math.sin(ca * 2) + 1.0, math.sin(ca) * 5.8 - 1.0)
	local target = rc.Position
		+ yawCF:VectorToWorldSpace(idle) * (1 - move)
		+ Vector3.new(0, f.lift + 0.4, 0)
	local kind, phase, w = actWeight(f, now)
	local jawWant = 0.06 + 0.05 * math.max(0, math.sin(now * 1.3)) ^ 4
	if kind == "strike" or kind == "surge" then
		-- pull back and up, the jaw opening; then lunge along the aim and snap
		local back = if phase < 1 then smooth01(phase) else 1 - smooth01((phase - 1) * 2.2)
		local lunge = if phase < 1 then 0 else math.sin(math.min(1, (phase - 1) * 2.4) * math.pi)
		local reach = if kind == "surge" then 9 else 6
		target += (face * (-2.6 * back + reach * lunge) + UP * (1.8 * back - 0.6 * lunge)) * w
		jawWant = math.max(jawWant, (0.45 * back + 0.85 * lunge) * w)
	elseif kind == "roar" then
		local up = if phase < 1 then smooth01(phase) else 1 - smooth01((phase - 1) * 1.6)
		target += (UP * 6 - face * 1.5) * up * w
		jawWant = math.max(jawWant, 0.95 * up * w)
	elseif kind == "coil" then
		-- leaving: wind tight round the rider, faster and faster
		local k = math.min(phase, 1)
		local a = now * (3 + 7 * k)
		target = rc.Position
			+ Vector3.new(math.cos(a) * (3.5 - 1.5 * k), 1.5 + 2 * k, math.sin(a) * (3.5 - 1.5 * k))
		jawWant = 0.4 * k
	end
	-- the burst: straight up out of the geyser to an apex sixteen studs over the rider, then a corkscrew down round the
	-- column that ends in the hovering coil (an arc straight back down left the body hanging in a tall loop)
	if f.emerge > 0 then
		local tau = now - f.emerge
		if tau < 1.4 then
			local localT: Vector3
			if tau < 0.5 then
				localT = Vector3.new(0, -6, 0):Lerp(Vector3.new(0, 16, -2.5), smooth01(tau / 0.5))
			else
				local k = smooth01((tau - 0.5) / 0.9)
				local ang = ca + (1 - k) * math.pi * 2.2
				local rad = 1.5 + (7 * (1 - move) - 1.5) * k
				local h = 16 * (1 - k) + (1.4 * math.sin(ca * 2) + 1.0) * k
				localT = Vector3.new(math.cos(ang) * rad, h, math.sin(ang) * rad * 0.83 - 1.0 * k)
			end
			target = rc.Position
				+ yawCF:VectorToWorldSpace(localT)
				+ Vector3.new(0, f.lift + 0.4, 0)
			jawWant = math.max(jawWant, if tau > 0.25 and tau < 1.1 then 1.0 else 0.2)
		else
			f.emerge = 0
		end
	end
	-- the head: eases to its target, looks where it's going (the rider's facing when slow), banks into turns
	local prevHead = f.headPos
	local rate = if f.emerge > 0 then 16 else 9
	f.headPos = prevHead:Lerp(target, damp(rate, dt))
	local hv = (f.headPos - prevHead) / math.max(dt, 1 / 240)
	local km = math.clamp((hv.Magnitude - 1) / 4, 0, 1)
	local want = unitOr(face * (1 - km) + unitOr(hv, face) * km, face)
	if kind == "strike" or kind == "surge" then
		want = unitOr(face + UP * 0.1, face)
	elseif kind == "roar" then
		want = unitOr(face + UP * 0.9, face)
	end
	want = unitOr(Vector3.new(want.X, math.clamp(want.Y, -0.7, 0.85), want.Z), face)
	local prevLook = f.look
	f.look = unitOr(prevLook:Lerp(want, damp(6, dt)), want)
	local turn = math.atan2(prevLook:Cross(f.look).Y, prevLook:Dot(f.look))
	f.yawRate += (turn / math.max(dt, 1 / 240) - f.yawRate) * damp(5, dt)
	local bank = math.clamp(-f.yawRate * 0.18, -0.6, 0.6)
	local right = unitOr(f.look:Cross(UP), Vector3.xAxis)
	local headUp = UP * math.cos(bank) + right * math.sin(bank)
	local gh = CFrame.lookAt(f.headPos, f.headPos + f.look, headUp)
	f.G.head = gh
	f.jaw += (jawWant - f.jaw) * damp(if jawWant > f.jaw then 18 else 7, dt)
	f.G.jaw = gh * CFrame.new(rest.jaw - rest.head) * angles(-f.jaw, 0, 0)
	-- the body: follow the leader behind the neck, bending no sharper than MAX_BEND, sagging a little when slow
	local chain = f.chain
	chain[1] = gh:PointToWorldSpace(rest[SP_NAMES[1]] - rest.head)
	local prevDir = -f.look
	local cosMax = math.cos(MAX_BEND)
	-- the body levels out at the neck's height over a second or two (a dragging chain alone hung where it was
	-- left: a tall loop after the burst, a rope hanging down when hovering)
	local level = damp(1.1, dt)
	local ground = groundBelow(f, rc.Position, now)
	for i = 2, SP do
		local seg = (rest[SP_NAMES[i]] - rest[SP_NAMES[i - 1]]).Magnitude
		local p = chain[i]
		if f.emerge == 0 then
			p = Vector3.new(p.X, p.Y + (chain[1].Y - p.Y) * level, p.Z)
		end
		local dir = unitOr(p - chain[i - 1], prevDir)
		if dir:Dot(prevDir) < cosMax then
			local axis = prevDir:Cross(dir)
			if axis.Magnitude < 1e-5 then
				axis = unitOr(prevDir:Cross(UP), Vector3.xAxis)
			end
			dir = (CFrame.fromAxisAngle(axis.Unit, MAX_BEND) * prevDir).Unit
		end
		local q = chain[i - 1] + dir * seg
		local minY = ground + sRadius(i) + 0.35
		if q.Y < minY and f.emerge == 0 then
			q = Vector3.new(q.X, minY, q.Z)
		end
		chain[i] = q
		prevDir = dir
	end
	-- a swim wave travelling down the body (drawn on top, never fed back), the tail swinging widest
	local omega = 2.6 + 3.4 * move
	local pts: { Vector3 } = table.create(SP)
	for i = 1, SP do
		local s = rest[SP_NAMES[i]].Z
		local a = (0.18 + 0.75 * (s / 34)) * (0.55 + 0.45 * move)
		local d = unitOr(chain[math.min(SP, i + 1)] - chain[math.max(1, i - 1)], -f.look)
		local side = unitOr(d:Cross(UP), Vector3.xAxis)
		pts[i] = chain[i]
			+ side * (a * math.sin(s * 0.42 - now * omega))
			+ UP * (a * 0.3 * math.sin(s * 0.3 - now * omega * 0.8))
	end
	-- frames: forward (-Z) toward the head, the up carried down the body from the head's, banked into each bend
	local upv = gh.UpVector
	for i = 1, SP do
		local fwd: Vector3
		if i == 1 then
			fwd = unitOr(f.look * 0.5 + (pts[1] - pts[2]).Unit * 0.5, f.look)
		elseif i == SP then
			fwd = unitOr(pts[SP - 1] - pts[SP], f.look)
		else
			fwd = unitOr(pts[i - 1] - pts[i + 1], f.look)
		end
		upv = upv - fwd * upv:Dot(fwd)
		upv = unitOr(upv * 0.88 + UP * 0.12, UP)
		upv = unitOr(upv - fwd * upv:Dot(fwd), UP)
		if i > 1 and i < SP then
			local side = fwd:Cross(upv)
			local bend = (pts[i - 1] - pts[i]).Unit - (pts[i] - pts[i + 1]).Unit
			local roll = math.clamp(bend:Dot(side) * 2.2, -0.55, 0.55)
			upv = unitOr(upv * math.cos(roll) + side * math.sin(roll), upv)
		end
		f.G[SP_NAMES[i]] = CFrame.lookAt(pts[i], pts[i] + fwd, upv)
	end
	-- legs: paddling in diagonal pairs (hard on the move), tucked when slow, the front pair reaching on a strike
	local paddleRate = 3 + 6 * move
	for _, tag in SERPENT_LEGS do
		local ln = LEG_NAMES[tag]
		local n1, n2, n3 = ln[1], ln[2], ln[3]
		local hip = rest[n1]
		if not hip then
			continue
		end
		local k = math.clamp(math.floor(hip.Z / (34 / 29) + 0.5) + 1, 1, SP)
		local spine = SP_NAMES[k]
		local ph = now * paddleRate + LEG_PHASE[tag]
		local swing = (0.28 + 0.4 * move) * math.sin(ph)
		local knee = 0.25 + 0.3 * math.max(0, math.cos(ph))
		if (kind == "strike" or kind == "roar") and string.sub(tag, 1, 1) == "F" then
			local reach = (if phase < 1 then smooth01(phase) else 1 - smooth01((phase - 1) * 1.5))
				* w
			swing = swing * (1 - reach) + 1.2 * reach -- the claws reach out ahead at the target
			knee = knee * (1 - reach) + 0.1 * reach
		end
		local spread = if string.sub(tag, 2, 2) == "L" then -0.12 else 0.12
		local g1 = f.G[spine] * CFrame.new(hip - rest[spine]) * angles(swing, 0, spread)
		local g2 = g1 * CFrame.new(rest[n2] - hip) * angles(-knee, 0, 0)
		local g3 = g2
			* CFrame.new(rest[n3] - rest[n2])
			* angles(knee * 0.6 + 0.2 * math.sin(ph + 1), 0, 0)
		f.G[n1], f.G[n2], f.G[n3] = g1, g2, g3
	end
	if full then
		whiskerStep(f, rig, "L", gh, dt)
		whiskerStep(f, rig, "R", gh, dt)
	else
		f.whiskers = {}
		for _, nm in { "wkL1", "wkL2", "wkL3", "wkR1", "wkR2", "wkR3" } do
			local r = rest[nm]
			if r then
				f.G[nm] = gh * CFrame.new(r - rest.head)
			end
		end
	end
end

-- ------------------------------------------------------------------ the Phoenix

local WINGS = {
	{
		tag = "L",
		sr = -1,
		names = { "wL1", "wL2", "wL3", "wL4" },
		tip = "tipL",
		leg = { "legL1", "legL2" },
	},
	{
		tag = "R",
		sr = 1,
		names = { "wR1", "wR2", "wR3", "wR4" },
		tip = "tipR",
		leg = { "legR1", "legR2" },
	},
}

local function wingPose(f: Form, now: number, sr: number, kind: string?, phase: number, w: number)
	-- elevation e1 (the shoulder), sweep, elbow fold f2 and flex e2, wrist fold f3 and flex e3, primary spread
	local phi = f.phi
	local s, c = math.sin(phi), math.cos(phi)
	local up = math.max(0, -s) -- the upstroke
	local e1 = 0.12 + 0.85 * c
	local sweep = -0.1 * s
	local f2 = 0.08 + 0.5 * up
	local e2 = -0.18 * s
	local f3 = 0.05 + 0.6 * math.max(0, -math.sin(phi - 0.3))
	local e3 = 0.32 * math.sin(phi + 0.7)
	local spread = 0.12 * math.max(0, s) - 0.08 * up
	-- gliding: wings out, a slight dihedral, a flutter in the tips
	local g = f.glide
	if g > 0 then
		local fl = 0.03 * math.sin(now * 9 + sr)
		e1 = e1 * (1 - g) + (0.1 + fl) * g
		sweep = sweep * (1 - g) + -0.04 * g
		f2 = f2 * (1 - g) + 0.06 * g
		e2 = e2 * (1 - g) + 0.03 * g
		f3 = f3 * (1 - g) + 0.05 * g
		e3 = e3 * (1 - g) + (-0.06 + fl) * g
		spread = spread * (1 - g) + 0.05 * g
	end
	-- diving: folded back
	local d = f.dive
	if d > 0 then
		e1 = e1 * (1 - d) + 0.3 * d
		sweep = sweep * (1 - d) + -0.45 * d
		f2 = f2 * (1 - d) + 0.85 * d
		f3 = f3 * (1 - d) + 0.9 * d
		e3 = e3 * (1 - d)
	end
	-- the burst out of the cocoon: folded tight round the body, then thrown open in one huge downbeat
	if f.emerge > 0 then
		local tau = now - f.emerge
		if tau < 1.3 then
			local open = smooth01(tau / 0.32)
			local beat = math.sin(math.clamp((tau - 0.1) / 0.5, 0, 1) * math.pi)
			local ce1 = 1.25 * (1 - open) - 0.75 * beat + 0.1 * open
			local cf2 = 1.1 * (1 - open)
			local cf3 = 1.3 * (1 - open)
			local blend = 1 - smooth01((tau - 0.8) / 0.5)
			e1 = e1 * (1 - blend) + ce1 * blend
			f2 = f2 * (1 - blend) + cf2 * blend
			f3 = f3 * (1 - blend) + cf3 * blend
			sweep = sweep * (1 - blend) + (0.25 * (1 - open)) * blend
		end
	end
	if kind == "strike" or kind == "surge" then
		-- raise both wings high, then one huge beat down on the release
		local wind = if phase < 1 then smooth01(phase) else 0
		local beat = if phase >= 1 then math.sin(math.min(1, (phase - 1) * 2.2) * math.pi) else 0
		local ae1 = 1.25 * wind - 0.8 * beat
		e1 = e1 * (1 - w) + ae1 * w
		sweep = sweep * (1 - w) + (0.2 * wind - 0.15 * beat) * w
		f2 = f2 * (1 - w) + 0.15 * w
		f3 = f3 * (1 - w) + 0.1 * w
	elseif kind == "roar" then
		local spreadK = if phase < 1 then smooth01(phase) else 1 - smooth01((phase - 1) * 1.4)
		e1 = e1 * (1 - w) + (0.55 * spreadK) * w
		sweep = sweep * (1 - w) + (0.15 * spreadK) * w
		f2 = f2 * (1 - w)
		f3 = f3 * (1 - w)
		spread = spread * (1 - w) + 0.2 * spreadK * w
	elseif kind == "fold" then
		local k = math.min(phase, 1)
		e1 = e1 * (1 - k) + 1.2 * k
		f2 = f2 * (1 - k) + 1.0 * k
		f3 = f3 * (1 - k) + 1.2 * k
		sweep = sweep * (1 - k) + 0.35 * k
	end
	return e1, sweep, f2, e2, f3, e3, spread
end

local PLUME_NAMES: { { string } } = {}
for k = 1, 6 do
	PLUME_NAMES[k] = { `tp{k}_1`, `tp{k}_2`, `tp{k}_3` }
end
local PLUME_STIFF = { 0, 9, 5.5, 3.2 }

local function plumeStep(f: Form, rig: Rig, k: number, gb: CFrame, dt: number, streaming: number)
	local names = PLUME_NAMES[k]
	local ch = f.plumes[k]
	if not ch then
		local rest = rig.rest
		local a, b, c = rest[names[1]], rest[names[2]], rest[names[3]]
		if not (a and b and c) then
			return
		end
		local restPts = { a, b, c, c + (c - b) }
		local pts, prev = {}, {}
		for j = 1, 4 do
			pts[j] = gb:PointToWorldSpace(restPts[j])
			prev[j] = pts[j]
		end
		ch = { pts = pts, prev = prev, rest = restPts }
		f.plumes[k] = ch
	end
	local cc = ch :: Chain
	local restPts = cc.rest
	local pts, prev = cc.pts, cc.prev
	pts[1] = gb:PointToWorldSpace(restPts[1])
	prev[1] = pts[1]
	local stiff = PLUME_STIFF
	for j = 2, 4 do
		local droop = Vector3.new(0, -0.35 * (j - 1) * (1 - streaming), 0)
		local target = gb:PointToWorldSpace(restPts[j]) + droop
		local v = (pts[j] - prev[j]) * 0.9
		prev[j] = pts[j]
		pts[j] = pts[j]
			+ v
			+ (target - pts[j]) * damp(stiff[j], dt)
			+ Vector3.new(0, -5, 0) * dt * dt
	end
	for _ = 1, 2 do
		for j = 2, 4 do
			local L = (restPts[j] - restPts[j - 1]).Magnitude
			pts[j] = pts[j - 1] + unitOr(pts[j] - pts[j - 1], -gb.LookVector) * L
		end
	end
	local rb = rotOnly(gb)
	for j = 1, 3 do
		local restDir = unitOr(rb:VectorToWorldSpace(restPts[j + 1] - restPts[j]), -gb.LookVector)
		local cur = unitOr(pts[j + 1] - pts[j], restDir)
		f.G[names[j]] = CFrame.new(pts[j]) * rotBetween(restDir, cur) * rb
	end
end

local function stepPhoenix(
	f: Form,
	rig: Rig,
	root: BasePart,
	now: number,
	dt: number,
	full: boolean
)
	local rest = rig.rest
	local rc = root.CFrame
	local hv = Vector3.new(f.vel.X, 0, f.vel.Z)
	local speed = hv.Magnitude
	local vy = f.vel.Y
	f.move += (math.clamp((speed - 2) / 12, 0, 1) - f.move) * damp(3, dt)
	-- the beat: deep and quick hovering, hard climbing, long flaps between glides cruising, tucked diving
	local kind, phase, w = actWeight(f, now)
	local wantFreq = 1.65
	local wantGlide = 0
	if vy > 6 then
		wantFreq = 2.4
	elseif f.move > 0.6 then
		f.cycle = (f.cycle + dt) % 3.4
		wantFreq = 1.35
		wantGlide = if f.cycle > 1.9 then 1 else 0
	end
	local wantDive = if vy < -9 then math.clamp((-vy - 9) / 10, 0, 1) else 0
	if kind then
		wantGlide = 0
		wantDive = 0
	end
	f.freq += (wantFreq - f.freq) * damp(2, dt)
	f.glide += (wantGlide - f.glide) * damp(2.5, dt)
	f.dive += (wantDive - f.dive) * damp(3, dt)
	f.phi = (f.phi + 2 * math.pi * f.freq * dt * (1 - 0.85 * f.glide)) % (2 * math.pi)
	-- heading, pitch with the climb, bank into turns
	local face = flat(rc.LookVector)
	local heading = if speed > 3 then hv.Unit else face
	local wantYaw = math.atan2(-heading.X, -heading.Z)
	local dy = (wantYaw - f.yaw + math.pi) % (2 * math.pi) - math.pi
	local turn = dy * damp(5, dt)
	f.yaw += turn
	f.yawRate += (turn / math.max(dt, 1 / 240) - f.yawRate) * damp(4, dt)
	f.pitch += (math.clamp(vy * 0.03, -0.55, 0.45) - 0.12 * f.move - f.pitch) * damp(3, dt)
	f.bank += (math.clamp(f.yawRate * 0.22, -0.75, 0.75) - f.bank) * damp(4, dt)
	local bob = -0.45 * math.sin(f.phi) * (1 - f.glide)
	local pos = rc.Position + Vector3.new(0, f.lift + bob, 0)
	local pitch, rear = f.pitch, 0
	if kind == "strike" or kind == "surge" then
		local wind = if phase < 1 then smooth01(phase) else 1 - smooth01((phase - 1) * 2)
		local lunge = if phase >= 1 then math.sin(math.min(1, (phase - 1) * 2.4) * math.pi) else 0
		rear = 0.45 * wind * w
		pos += (face * (4.5 * lunge - 1.2 * wind) + UP * (1.2 * wind)) * w
	elseif kind == "roar" then
		local k = if phase < 1 then smooth01(phase) else 1 - smooth01((phase - 1) * 1.4)
		rear = 0.6 * k * w
		pos += UP * (2.5 * k * w)
	end
	if f.emerge > 0 then
		local tau = now - f.emerge
		if tau < 1.3 then
			pos += UP * (5 * math.sin(math.clamp(tau / 1.1, 0, 1) * math.pi))
			rear = math.max(rear, 0.35 * (1 - smooth01(tau / 1.0)))
		end
	end
	local gb = CFrame.new(pos)
		* angles(0, f.yaw, 0)
		* angles(pitch + rear, 0, 0)
		* angles(0, 0, f.bank)
	f.G.body = gb
	-- wings
	for _, wg in WINGS do
		local sr, wn = wg.sr, wg.names
		local p1, p2, p3, p4 = rest[wn[1]], rest[wn[2]], rest[wn[3]], rest[wn[4]]
		if not (p1 and p2 and p3 and p4) then
			continue
		end
		local e1, sweep, f2, e2, f3, e3, spread = wingPose(f, now, sr, kind, phase, w)
		local g1 = gb * CFrame.new(p1) * angles(0, sr * sweep, 0) * angles(0, 0, sr * e1)
		local g2 = g1 * CFrame.new(p2 - p1) * angles(0, -sr * f2, 0) * angles(0, 0, sr * e2)
		local g3 = g2 * CFrame.new(p3 - p2) * angles(0, -sr * f3, 0) * angles(0, 0, sr * e3)
		local g4 = g3 * CFrame.new(p4 - p3) * angles(0, sr * spread, 0)
		f.G[wn[1]], f.G[wn[2]], f.G[wn[3]], f.G[wn[4]] = g1, g2, g3, g4
	end
	-- neck and head: an S that steadies the head against the beat, thrown back to screech on a roar or the burst
	local steady = -bob * 0.5
	local screech = 0
	if kind == "roar" then
		screech = (if phase < 1 then smooth01(phase) else 1 - smooth01((phase - 1) * 1.4)) * w
	end
	if f.emerge > 0 then
		local tau = now - f.emerge
		screech = math.max(screech, math.sin(math.clamp((tau - 0.15) / 0.9, 0, 1) * math.pi))
	end
	local np = -(pitch + rear) * 0.35
	local g1 = gb
		* CFrame.new(rest.neck1)
		* angles(np + 0.05 * math.sin(now * 1.7) + steady * 0.1, 0, 0)
	local g2 = g1
		* CFrame.new(rest.neck2 - rest.neck1)
		* angles(np * 0.8 + 0.25 * screech, 0.05 * math.sin(now * 0.7), 0)
	local g3 = g2 * CFrame.new(rest.neck3 - rest.neck2) * angles(np * 0.6 + 0.35 * screech, 0, 0)
	local strikeLook = if kind == "strike" or kind == "surge" then -0.25 * w else 0
	local gh = g3
		* CFrame.new(rest.head - rest.neck3)
		* angles(-np * 0.4 + 0.4 * screech + strikeLook, 0.12 * math.sin(now * 0.45), 0)
	f.G.neck1, f.G.neck2, f.G.neck3, f.G.head = g1, g2, g3, gh
	local beakWant = 0.05 + 0.6 * screech
	if kind == "strike" or kind == "surge" then
		beakWant = math.max(beakWant, 0.5 * w)
	end
	f.jaw += (beakWant - f.jaw) * damp(12, dt)
	f.G.beak = gh * CFrame.new(rest.beak - rest.head) * angles(-f.jaw, 0, 0)
	-- the crest lags the head's bob like plumes in the wind
	local crestWant = 0.25 * math.sin(f.phi - 1.2) * (1 - f.glide) + 0.25 * f.move
	f.crestVel += ((crestWant - f.crest) * 60 - f.crestVel * 9) * dt
	f.crest += f.crestVel * dt
	local c1 = gh * CFrame.new(rest.crest1 - rest.head) * angles(-0.2 * f.crest, 0, 0)
	f.G.crest1 = c1
	f.G.crest2 = c1 * CFrame.new(rest.crest2 - rest.crest1) * angles(-0.35 * f.crest, 0, 0)
	-- tail and plumes (Verlet: they stream behind on the move, sway hovering)
	f.G.tail = gb
		* CFrame.new(rest.tail)
		* angles(0.08 * math.sin(f.phi), 0.06 * math.sin(now * 0.9), 0)
	-- legs: tucked; thrust forward with talons on a strike
	local thrust = 0
	if kind == "strike" or kind == "surge" then
		thrust = (
			if phase < 1
				then smooth01(phase) * 0.6
				else math.sin(math.min(1, (phase - 1) * 2) * math.pi) * 1.4
		) * w
	end
	for _, wg in WINGS do
		local ln = wg.leg
		local a, b = rest[ln[1]], rest[ln[2]]
		if a and b then
			local l1 = gb * CFrame.new(a) * angles(thrust, 0, 0)
			f.G[ln[1]] = l1
			f.G[ln[2]] = l1 * CFrame.new(b - a) * angles(-0.4 * thrust, 0, 0)
		end
	end
	if full then
		for k = 1, 6 do
			plumeStep(f, rig, k, gb, dt, f.move)
		end
	else
		table.clear(f.plumes) -- (a frozen chain would whip when it came back close)
		for k = 1, 6 do
			for j = 1, 3 do
				local n = PLUME_NAMES[k][j]
				local r = rest[n]
				if r then
					f.G[n] = gb * CFrame.new(r)
				end
			end
		end
	end
end

-- ------------------------------------------------------------------ applying a pose

local function apply(f: Form, rig: Rig)
	local G = f.G
	-- the part sits in the middle of the creature (its bounds and culling), then every bone goes where it's posed
	local mid = G.sp15 or G.body or G.head
	if not mid then
		return
	end
	local cf = CFrame.new(mid.Position)
	rig.body.CFrame = cf
	local glow = rig.glow
	if glow then
		glow.CFrame = cf
	end
	for name, b in rig.bones do
		local g = G[name]
		if g then
			b.WorldCFrame = g * (rig.q[name] or CFrame.identity)
		end
	end
	for name, b in rig.glowBones do
		local g = G[name]
		if g then
			b.WorldCFrame = g * (rig.q[name] or CFrame.identity)
		end
	end
	-- the light: the serpent's pearl, the phoenix's heart
	local lampAt: Vector3? = nil
	if f.id == "river_serpent" then
		local pearl = rig.anchors.pearl
		if G.jaw and pearl then
			lampAt = G.jaw:PointToWorldSpace(pearl - rig.rest.jaw)
		end
	elseif G.body then
		lampAt = G.body.Position - Vector3.new(0, 4, 0)
	end
	if lampAt then
		rig.lamp.WorldPosition = lampAt
	end
end

-- ------------------------------------------------------------------ ambient: water on the serpent, fire on the phoenix

local function serpentAmbient(f: Form, now: number, detail: number, full: boolean)
	local pal = T.PALETTES.river_serpent
	local was = FX.others
	FX.others = not mine(f) -- someone else's water fades with the other-players opacity setting
	-- glass water spiralling round the body: two streams while the serpent is close (each is a 24-bone tube placed
	-- every frame, so they go when it is far, or the water kit is off)
	if not full or detail < 0.5 or not WaterFX.on() then
		for _, st in f.streams do
			st.stop(false)
		end
		table.clear(f.streams)
	elseif #f.streams == 0 then
		for k = 1, 2 do
			local off = (k - 1) * math.pi
			local st = WaterFX.body({
				path = function(e: number, u: number): Vector3
					local fi = 2 + u * 22
					local i0 = math.clamp(math.floor(fi), 1, SP - 1)
					local a, b = f.G[SP_NAMES[i0]], f.G[SP_NAMES[i0 + 1]]
					if not (a and b) then
						local r = rootOf(f.char)
						return if r then r.Position else Vector3.zero
					end
					local cf = a:Lerp(b, fi - i0)
					local ang = off + u * math.pi * 5 - e * 2.4
					local rr = sRadius(i0) + 1.0
					return cf.Position
						+ cf.RightVector * (math.cos(ang) * rr)
						+ cf.UpVector * (math.sin(ang) * rr)
				end,
				width = function(_e: number): number
					return 0.75
				end,
				life = math.huge,
				color = pal.mid:Lerp(pal.edge, 0.25),
				t = 0.3,
				thin = "far",
				fall = true,
				ignore = f.char,
			})
			table.insert(f.streams, st)
		end
	end
	if now >= f.dripAt and detail >= 0.5 and WaterFX.on() then
		f.dripAt = now + 0.12 / math.max(FX.quality(), 0.4)
		-- drips and spray falling off the body
		local i = math.random(4, 27)
		local g = f.G[SP_NAMES[i]]
		if g then
			WaterFX.drops({
				at = g.Position
					- g.UpVector * sRadius(i) * 0.8
					+ g.RightVector * (math.random() - 0.5) * 2,
				dir = Vector3.new(0, -1, 0),
				speed = 3,
				count = 2,
				size = 0.38,
				spread = 0.3,
				color = pal.mid:Lerp(pal.edge, 0.25),
				quiet = true,
			})
		end
		-- a mist wake behind the tail on the move
		if f.move > 0.4 and math.random() < 0.5 then
			local tail = f.G[SP_NAMES[math.random(18, 28)]]
			if tail then
				FX.emit(CFrame.new(tail.Position), T.waterSpray, {
					count = 1,
					color = Color3.fromRGB(220, 245, 250),
					scale = 1.6,
				})
			end
		end
	end
	FX.others = was
end

local flameSpots: { Vector3 } = {} -- (reused every spawn)
local PLUME_TIPS: { string } = {}
for k = 1, 6 do
	PLUME_TIPS[k] = `tp{k}_3`
end

local FIRE = {
	Color3.fromRGB(255, 248, 220),
	Color3.fromRGB(255, 210, 90),
	Color3.fromRGB(255, 130, 35),
	Color3.fromRGB(205, 40, 20),
}

local function phoenixAmbient(f: Form, rig: Rig, now: number, detail: number)
	if detail < 0.5 or not VolumeFX.on() then
		return
	end
	local was = FX.others
	FX.others = not mine(f)
	local gb = f.G.body
	local back = if gb then -gb.LookVector else Vector3.zero
	-- flame streaming off the wing tips and trailing edges and the plume tips
	if now >= f.flameAt then
		f.flameAt = now + 0.028 / math.max(FX.quality(), 0.4)
		local spots = flameSpots
		table.clear(spots)
		for _, wg in WINGS do
			local wn = wg.names
			local g3, g2 = f.G[wn[3]], f.G[wn[2]]
			local tip = rig.anchors[wg.tip]
			if g3 and tip then
				local off = tip - rig.rest[wn[3]]
				table.insert(spots, g3:PointToWorldSpace(off))
				table.insert(spots, g3:PointToWorldSpace(Vector3.new(0, 0, 5.4) + off * 0.4))
			end
			if g2 then
				table.insert(
					spots,
					g2:PointToWorldSpace(Vector3.new(wg.sr * math.random() * 3.5, 0, 4.4))
				)
			end
		end
		for k = 1, 6 do
			local g3 = f.G[PLUME_TIPS[k]]
			if g3 then
				table.insert(spots, g3.Position + g3.UpVector * 0.3)
			end
		end
		for _ = 1, 2 do
			if #spots == 0 then
				break
			end
			local at = spots[math.random(1, #spots)] + VolumeFX.dir(0) * 0.4
			VolumeFX.puff({
				at = at,
				vel = back * (2 + 6 * f.move) + Vector3.new(0, 2.5, 0),
				size = 1.5,
				toSize = 0.25,
				life = 0.5,
				colors = FIRE,
				alpha = { 0.32, 0.44, 0.66, 1 },
				rise = 5,
				drag = 1.8,
				flicker = 0.35,
				minor = true,
			})
		end
	end
	-- embers drifting off the body
	if now >= f.emberAt then
		f.emberAt = now + 0.1 / math.max(FX.quality(), 0.4)
		if gb then
			VolumeFX.puff({
				at = gb.Position + VolumeFX.dir(0) * 2,
				vel = VolumeFX.dir(0.6) * 5 + back * 4 * f.move,
				size = 0.32,
				toSize = 0.06,
				life = 1.1,
				colors = { FIRE[2], FIRE[3], FIRE[4] },
				alpha = { 0.05, 0.3, 1 },
				rise = 3,
				drag = 1,
				minor = true,
			})
		end
	end
	FX.others = was
end

-- ------------------------------------------------------------------ showing and putting away a creature

local function stopStreams(f: Form, fall: boolean)
	for _, s in f.streams do
		s.stop(fall)
	end
	table.clear(f.streams)
end

local function dropRig(f: Form)
	stopStreams(f, false)
	local rig = f.rig
	if rig then
		rig.model:Destroy()
	end
	f.rig = nil
	f.visible = false
	f.whiskers = {}
	f.plumes = {}
	table.clear(f.G)
end

local function ensureLoop()
	if not stepConn then
		stepConn = RunService.RenderStepped:Connect(function(dt)
			(PactForms :: any)._step(dt)
		end)
	end
end

-- Bring the creature out (from the burst, or straight away for a form already in progress). false while the kit isn't in.
-- The creature's first move trails its element: flame blown off the phoenix's wing tips as they snap open, water
-- streaming off the serpent as it bursts up through the geyser (spaced out: puffs and drops have budgets).
local function burstTrail(f: Form)
	local others = not mine(f)
	local nextAt = 0
	FX.tick(1.25, function(e)
		local rig = f.rig
		if not (rig and f.visible) or e < nextAt then
			return
		end
		local prev = FX.others
		FX.others = others
		if f.id == "phoenix" then
			nextAt = e + 0.035
			local gb = f.G.body
			if e < 0.75 and gb and VolumeFX.on() then
				for _, wg in WINGS do
					local wn = wg.names
					local g3 = f.G[wn[3]]
					local tip = rig.anchors[wg.tip]
					if g3 and tip then
						local off = tip - rig.rest[wn[3]]
						local p = g3:PointToWorldSpace(
							off * (0.3 + 0.7 * math.random())
								+ Vector3.new(0, 0, 1.5 + 3 * math.random())
						)
						VolumeFX.puff({
							at = p,
							vel = unitOr(p - gb.Position, UP) * 20 + UP * 5,
							size = 2.3,
							toSize = 0.4,
							life = 0.55,
							colors = FIRE,
							alpha = { 0.3, 0.42, 0.65, 1 },
							drag = 2,
							rise = 4,
							flicker = 0.3,
						})
					end
				end
			end
		else
			nextAt = e + 0.05
			if e < 1.2 and WaterFX.on() then
				local i = math.random(3, 26)
				local g = f.G[SP_NAMES[i]]
				if g then
					local pal = T.PALETTES.river_serpent
					WaterFX.drops({
						at = g.Position + g.UpVector * sRadius(i) * 0.5,
						dir = unitOr(g.UpVector + VolumeFX.dir(0) * 0.6, UP),
						speed = 15,
						count = 2,
						size = 0.55,
						spread = 0.6,
						color = pal.mid:Lerp(pal.edge, 0.2),
						ignore = f.char,
						quiet = true,
					})
				end
			end
		end
		FX.others = prev
	end)
end

local function show(f: Form, id: string, burst: boolean): boolean
	-- (a cue from before the character streamed out and back in holds an old record: leave it be)
	if forms[f.char] ~= f or f.char.Parent == nil then
		return false
	end
	local root = rootOf(f.char)
	if not root then
		return false
	end
	f.id = id
	if f.rig and (f.rig :: Rig).id ~= id then
		dropRig(f) -- another creature's rig (a different Pact since): build this one
	end
	if not f.rig then
		local rig = buildRig(id)
		if not rig then
			return false
		end
		f.rig = rig
		rig.model.Parent = f.char
	end
	local rig = f.rig :: Rig
	rig.light.Enabled = true
	local now = FX.now()
	f.visible = true
	f.wantShow = false
	f.shownAt = now
	f.fade = 0
	rig.body.Transparency = 0
	if rig.glow then
		(rig.glow :: MeshPart).Transparency = 0
	end
	f.last = now
	f.lastRoot = root.Position
	f.vel = Vector3.zero
	-- until the first pose lands, sit at the rider in the rest pose (never a frame back where the kit was)
	rig.body.CFrame = root.CFrame
	if rig.glow then
		(rig.glow :: MeshPart).CFrame = root.CFrame
	end
	if id == "river_serpent" then
		local g = groundBelow(f, root.Position, now)
		local from = if burst
			then Vector3.new(root.Position.X, math.max(g, root.Position.Y - 12), root.Position.Z)
			else nil
		serpentSeed(f, rig, root, from)
	else
		local look = flat(root.CFrame.LookVector)
		f.yaw = math.atan2(-look.X, -look.Z)
		f.plumes = {}
		f.phi = 0
	end
	f.emerge = if burst then now else 0
	if burst then
		f.burstAt = now
	end
	if f.hideFrom == math.huge then
		f.hideFrom = now
	end
	if burst then
		burstTrail(f)
	end
	ensureLoop()
	if mine(f) then
		cameraOn(f)
	end
	return true
end

-- ------------------------------------------------------------------ the effects: a context for ArtKit

-- The cast's context as if it started now: the charge is drawn over what is left of the wind-up (ArtKit.cue and
-- ArtKit.charge take times from the cast's start and subtract `late` themselves).
local function fromNow(c: ArtKit.Ctx): ArtKit.Ctx
	local c2 = table.clone(c)
	c2.late = 0
	return c2
end

local function ctxFor(f: Form, id: string): ArtKit.Ctx?
	local root = rootOf(f.char)
	if not root then
		return nil
	end
	local spec = CombatRules.spec("power", id, "v")
	if not spec then
		return nil
	end
	return {
		model = f.char,
		spec = spec,
		dir = flat(root.CFrame.LookVector),
		point = root.Position,
		late = 0,
		mine = mine(f),
		pal = (T.PALETTES :: any)[id] or T.PALETTES.tide,
	}
end

local function flash(c: ArtKit.Ctx, at: Vector3, strength: number)
	-- the screen-filling flash, for the caster and anyone close enough (less with distance)
	local k = 1
	if not c.mine then
		local cam = workspace.CurrentCamera
		local d = if cam then (cam.CFrame.Position - at).Magnitude else 999
		k = math.clamp(1 - (d - 25) / 140, 0, 1)
	end
	if k > 0.05 then
		FX.flash(WHITE, strength * k, 0.45)
	end
end

-- -- River Serpent: water swallows the caster in a rising vortex, then a geyser bursts and the serpent rears out of it

local function serpentCharge(c: ArtKit.Ctx, hold: number)
	local pal = c.pal
	local root = ArtKit.root(c)
	if not root then
		return
	end
	local center = root.Position
	local g = ArtKit.ground(c, center)
	ArtKit.charge(
		c,
		{ color = pal.mid, seconds = hold, strength = 1, dim = Color3.fromRGB(8, 40, 72) }
	)
	WaterFX.wet(g.pos, g.normal, 10, 7)
	-- the vortex: four glass streams spiralling up round the caster, tightening, thickening, rising
	for k = 1, 4 do
		local base = k * math.pi / 2
		WaterFX.body({
			path = function(e: number, u: number): Vector3
				local ke = math.clamp(e / hold, 0, 1)
				local ang = base + e * (4 + 6 * ke) + u * math.pi * 2.4
				local rad = (4.8 - 2.8 * ke) * (1 - 0.25 * u)
				return g.pos
					+ Vector3.new(math.cos(ang) * rad, 0.3 + u * (2 + 10 * ke), math.sin(ang) * rad)
			end,
			width = function(e: number): number
				return 0.6 + 1.5 * math.clamp(e / hold, 0, 1)
			end,
			life = hold + 0.04,
			color = pal.mid:Lerp(pal.edge, 0.25),
			t = 0.3,
			thin = "far",
			fall = true,
			ignore = c.model,
			full = c.mine,
		})
	end
	-- rings of water climbing the column, drops sucked in off the ground, the ground boiling
	for k, at in { 0.15, 0.4, 0.62, 0.82 } do
		ArtKit.cue(c, at * hold, function()
			ArtKit.ring(c, {
				at = g.pos + Vector3.new(0, 1 + 2.4 * k, 0),
				r0 = 5.5 - 0.5 * k,
				r1 = 2.2,
				life = 0.42,
				color = pal.mid,
				material = Enum.Material.Glass,
				height = 0.7,
				t0 = 0.2,
				ease = "in",
			})
		end)
	end
	ArtKit.every(c, hold, 0.07, function(e)
		if not WaterFX.on() then
			return
		end
		local a = math.random() * math.pi * 2
		local p = g.pos + Vector3.new(math.cos(a) * 8, 0.4, math.sin(a) * 8)
		WaterFX.drops({
			at = p,
			dir = ((g.pos - p).Unit + UP * (0.9 + e)).Unit,
			speed = 20 + 10 * e,
			count = 2,
			size = 0.5,
			spread = 0.25,
			color = pal.mid,
			ignore = c.model,
			quiet = true,
		})
		ArtKit.sheet(c, p, T.waterSpray, 1, Color3.fromRGB(215, 242, 250), 1.4)
	end)
	for _, at in { 0.25, 0.55 } do
		ArtKit.cue(c, at * hold, function()
			WaterFX.crown(ArtKit.inDisc(g.pos, 5), UP, 2.4, pal.mid, 1.0)
		end)
	end
	-- a cold core inside the water, swelling toward the release
	ArtKit.cue(c, 0.5 * hold, function()
		local r = ArtKit.root(c)
		if not r then
			return
		end
		FX.mesh("ball", {
			cf = CFrame.new(r.Position + Vector3.new(0, 1, 0)),
			size = Vector3.one * 0.8,
			toSize = Vector3.one * 3.6,
			color = pal.core,
			toColor = WHITE,
			t = 0.2,
			toT = 0.05,
			life = hold * 0.5 + 0.06,
			ease = "in",
		})
		FX.mesh("orb", {
			cf = CFrame.new(r.Position + Vector3.new(0, 1.5, 0)),
			size = Vector3.new(4, 6, 4),
			toSize = Vector3.new(5.5, 8, 5.5),
			color = pal.mid,
			material = Enum.Material.Glass,
			t = 0.55,
			toT = 0.25,
			life = hold * 0.5 + 0.06,
			ease = "in",
		})
	end)
end

local function serpentBurst(c: ArtKit.Ctx)
	local pal = c.pal
	local root = ArtKit.root(c)
	if not root then
		return
	end
	local g = ArtKit.ground(c, root.Position)
	local at = root.Position + Vector3.new(0, 2, 0)
	flash(c, at, 0.75)
	ArtKit.flare(c, at, 20, pal.mid, 0.26)
	ArtKit.punch(c, at, "ultimate", pal.core)
	ArtKit.light(at, pal.mid, 60, 7, 1.0)
	-- the shockwave: a glass ring tearing out along the ground, a bright one inside it, a pressure dome
	ArtKit.ring(c, {
		at = g.pos + Vector3.new(0, 0.4, 0),
		r0 = 3,
		r1 = 50,
		life = 0.85,
		color = pal.core,
		material = Enum.Material.Glass,
		height = 1.6,
		fat = true,
		t0 = 0.1,
	})
	ArtKit.ring(c, {
		at = g.pos + Vector3.new(0, 0.6, 0),
		r0 = 2,
		r1 = 36,
		life = 0.6,
		color = pal.mid,
		t0 = 0.15,
		delay = 0.05,
	})
	ArtKit.dome(
		c,
		{ at = g.pos, r0 = 4, r1 = 22, life = 0.5, color = pal.mid, t0 = 0.5, squash = 0.7 }
	)
	ArtKit.groundWave(c, g, 28, Color3.fromRGB(225, 246, 252), 0.6, T.waterSpray, 1.1)
	WaterFX.wet(g.pos, g.normal, 18, 9)
	-- the geyser: a column of water blasting thirty studs up, two spouts twisting round it, a huge crown, a fountain
	WaterFX.body({
		path = function(e: number, u: number): Vector3
			local h = 34 * smooth01(e / 0.2)
			return g.pos
				+ Vector3.new(
					math.sin(e * 7 + u * 3) * 0.4 * u,
					u * h,
					math.cos(e * 6 + u * 2) * 0.4 * u
				)
		end,
		width = function(e: number): number
			return 6.2 - 2 * math.clamp(e / 1.2, 0, 1)
		end,
		life = 1.25,
		color = pal.mid:Lerp(pal.edge, 0.2),
		t = 0.25,
		thin = "near",
		fall = true,
		ignore = c.model,
		full = true,
	})
	for k = 1, 2 do
		local off = k * math.pi
		WaterFX.body({
			path = function(e: number, u: number): Vector3
				local h = 26 * smooth01(e / 0.28)
				local ang = off + u * math.pi * 3 + e * 6
				return g.pos + Vector3.new(math.cos(ang) * 3.6, u * h, math.sin(ang) * 3.6)
			end,
			width = function(_e: number): number
				return 1.8
			end,
			life = 1.05,
			color = pal.mid:Lerp(pal.edge, 0.25),
			t = 0.3,
			thin = "near",
			fall = true,
			ignore = c.model,
		})
	end
	WaterFX.crown(g.pos, UP, 9, pal.mid, 1.25)
	WaterFX.drops({
		at = g.pos + Vector3.new(0, 2, 0),
		dir = UP,
		speed = 58,
		count = ArtKit.n(c, 80, g.pos, 20),
		size = 0.75,
		spread = 0.75,
		color = pal.mid,
		ignore = c.model,
	})
	-- the roar and the rain the geyser leaves
	local after = fromNow(c) -- (this runs at the release: its later beats count from now)
	ArtKit.cue(after, 0.55, function()
		local r = ArtKit.root(c)
		if not r then
			return
		end
		ArtKit.ring(c, {
			at = r.Position + Vector3.new(0, 4, 0),
			up = UP,
			r0 = 2,
			r1 = 22,
			life = 0.55,
			color = pal.core,
			material = Enum.Material.Glass,
			height = 1.2,
			fat = true,
		})
		ArtKit.punch(c, r.Position, "heavy", pal.mid)
	end)
	ArtKit.cue(after, 0.95, function()
		WaterFX.drops({
			at = g.pos + Vector3.new(0, 28, 0),
			dir = Vector3.new(0, -1, 0),
			speed = 6,
			count = ArtKit.n(c, 60, g.pos, 12),
			size = 0.6,
			spread = 1.2,
			color = pal.mid,
			ignore = c.model,
		})
	end)
end

local function serpentLeaveCharge(c: ArtKit.Ctx, f: Form, hold: number)
	local pal = c.pal
	local root = ArtKit.root(c)
	if not root then
		return
	end
	f.act = { kind = "coil", t0 = FX.now() - c.late, hitAt = hold, len = hold + 0.2 }
	ArtKit.charge(
		c,
		{ color = pal.mid, seconds = hold, strength = 1, dim = Color3.fromRGB(8, 40, 72) }
	)
	local center = root.Position
	for k = 1, 3 do
		local base = k * math.pi * 2 / 3
		WaterFX.body({
			path = function(e: number, u: number): Vector3
				local r = rootOf(c.model)
				local p = if r then r.Position else center
				local ke = math.clamp(e / hold, 0, 1)
				local ang = base + e * (5 + 8 * ke) + u * math.pi * 2
				local rad = (7 - 3.5 * ke) * (1 - 0.3 * u)
				return p
					+ Vector3.new(math.cos(ang) * rad, -2 + u * (4 + 6 * ke), math.sin(ang) * rad)
			end,
			width = function(e: number): number
				return 0.7 + 1.1 * math.clamp(e / hold, 0, 1)
			end,
			life = hold + 0.04,
			color = pal.mid:Lerp(pal.edge, 0.25),
			t = 0.3,
			thin = "far",
			fall = true,
			ignore = c.model,
		})
	end
end

-- The serpent collapses into water: its body as falling glass streams along the spine, a crown where its head was.
local function serpentDissolve(f: Form, c: ArtKit.Ctx?)
	local rig = f.rig
	local pal = T.PALETTES.river_serpent
	if rig and WaterFX.on() then
		local was = FX.others
		FX.others = not mine(f)
		for k = 0, 3 do
			local a0, a1 = 1 + k * 7, math.min(SP, 8 + k * 7)
			local pts: { Vector3 } = {}
			for i = a0, a1 do
				local g = f.G[SP_NAMES[i]]
				if g then
					table.insert(pts, g.Position)
				end
			end
			if #pts >= 2 then
				local snap = pts
				local body = WaterFX.body({
					path = function(_e: number, u: number): Vector3
						local fi = 1 + u * (#snap - 1)
						local i0 = math.clamp(math.floor(fi), 1, #snap - 1)
						return snap[i0]:Lerp(snap[i0 + 1], fi - i0)
					end,
					width = function(_e: number): number
						return 2.6 - 0.5 * k
					end,
					life = 0.06,
					color = pal.mid:Lerp(pal.edge, 0.2),
					t = 0.25,
					fall = true,
					ignore = f.char,
					full = mine(f),
				})
				local _ = body
			end
		end
		local head = f.G.head
		if head then
			WaterFX.drops({
				at = head.Position,
				dir = UP,
				speed = 30,
				count = 40,
				size = 0.7,
				spread = 0.9,
				color = pal.mid,
				ignore = f.char,
			})
			local g = FX.ground(head.Position, f.char)
			WaterFX.crown(g.pos, UP, 7, pal.mid, 1.1)
			WaterFX.wet(g.pos, g.normal, 12, 7)
		end
		FX.others = was
	end
	stopStreams(f, true)
	local root = rootOf(f.char)
	if c and root then
		local at = root.Position + Vector3.new(0, 2, 0)
		flash(c, at, 0.45)
		ArtKit.flare(c, at, 14, pal.mid, 0.4)
		ArtKit.ring(c, {
			at = at - Vector3.new(0, 1.5, 0),
			r0 = 2,
			r1 = 26,
			life = 0.6,
			color = pal.core,
			material = Enum.Material.Glass,
			height = 1.2,
			fat = true,
		})
		ArtKit.punch(c, at, "heavy", pal.core)
	end
end

-- -- Phoenix: a cocoon of fire closes over the caster, it bursts, the bird throws its wings open in an explosion

local CHARGE_FIRE = { FIRE[2], FIRE[3], FIRE[4] }

local function phoenixCharge(c: ArtKit.Ctx, hold: number)
	local pal = c.pal
	local root = ArtKit.root(c)
	if not root then
		return
	end
	local g = ArtKit.ground(c, root.Position)
	ArtKit.charge(
		c,
		{ color = pal.mid, seconds = hold, strength = 1, dim = Color3.fromRGB(80, 22, 6) }
	)
	ArtKit.crater(c, g, 7, { glow = Color3.fromRGB(255, 130, 30), rocks = 0, life = 6 })
	-- the cocoon: flame spiralling up round the caster, tightening into an egg of fire
	ArtKit.every(c, hold, 0.03, function(e)
		local r = ArtKit.root(c)
		if not r then
			return
		end
		local ke = math.clamp(e / hold, 0, 1)
		for k = 0, 1 do
			local ang = e * 11 + k * math.pi
			local rad = 5 - 3 * ke
			local h = (e * 9 + k * 4) % 8 - 2.5
			local p = r.Position
				+ Vector3.new(math.cos(ang) * rad, h * (1 - 0.3 * ke), math.sin(ang) * rad)
			local tangent = Vector3.new(-math.sin(ang), 0, math.cos(ang))
			VolumeFX.puff({
				at = p,
				vel = tangent * 9 + UP * 5 - (p - r.Position).Unit * 3 * ke,
				size = 1.5 + 1.9 * ke,
				toSize = 0.4,
				life = 0.5,
				colors = CHARGE_FIRE,
				alpha = { 0.3, 0.4, 0.62, 1 },
				rise = 5,
				drag = 1.5,
				flicker = 0.3,
			})
		end
		-- embers drawn in from all round
		if math.random() < 0.6 then
			local p = r.Position + VolumeFX.dir(0.2) * 11
			VolumeFX.puff({
				at = p,
				vel = (r.Position - p).Unit * 24,
				size = 0.4,
				toSize = 0.1,
				life = 0.42,
				colors = { FIRE[2], FIRE[3] },
				alpha = { 0.05, 0.6 },
				drag = 0.5,
				minor = true,
			})
		end
	end)
	ArtKit.cue(c, 0.45 * hold, function()
		local r = ArtKit.root(c)
		if not r then
			return
		end
		FX.mesh("ball", {
			cf = CFrame.new(r.Position + Vector3.new(0, 0.6, 0)),
			size = Vector3.new(2.4, 3.6, 2.4),
			toSize = Vector3.new(3.6, 5.6, 3.6),
			color = pal.mid,
			toColor = pal.core,
			t = 0.45,
			toT = 0.08,
			life = hold * 0.55 + 0.06,
			ease = "in",
		})
		FX.mesh("orb", {
			cf = CFrame.new(r.Position + Vector3.new(0, 0.8, 0)),
			size = Vector3.new(4.6, 6.8, 4.6),
			toSize = Vector3.new(5.8, 8.4, 5.8),
			color = pal.mid,
			toColor = Color3.fromRGB(255, 200, 90),
			t = 0.72,
			toT = 0.42,
			life = hold * 0.55 + 0.06,
			ease = "in",
		})
	end)
end

local function phoenixBurst(c: ArtKit.Ctx)
	local pal = c.pal
	local root = ArtKit.root(c)
	if not root then
		return
	end
	local g = ArtKit.ground(c, root.Position)
	local at = root.Position + Vector3.new(0, 1.5, 0)
	flash(c, at, 0.8)
	ArtKit.flare(c, at, 22, pal.mid, 0.28)
	ArtKit.punch(c, at, "ultimate", pal.core)
	ArtKit.light(at, pal.mid, 60, 7, 1.2)
	-- a ring of fire racing out along the ground, a heat dome, a pillar of flame, flaming feathers flung out
	ArtKit.ring(c, {
		at = g.pos + Vector3.new(0, 0.5, 0),
		r0 = 3,
		r1 = 46,
		life = 0.8,
		color = pal.core,
		toColor = pal.edge,
		fat = true,
		height = 1.4,
		t0 = 0.05,
	})
	ArtKit.dome(
		c,
		{ at = g.pos, r0 = 4, r1 = 18, life = 0.45, color = pal.mid, t0 = 0.5, squash = 0.8 }
	)
	ArtKit.groundWave(c, g, 18, Color3.fromRGB(120, 92, 80), 0.6, T.fireSmoke, 0.9)
	local n = ArtKit.n(c, 30, g.pos, 10)
	for k = 1, n do
		local a = k / n * math.pi * 2
		local d = Vector3.new(math.cos(a), 0, math.sin(a))
		VolumeFX.puff({
			at = g.pos + d * 3 + UP * 0.8,
			vel = d * 42,
			size = 2.6,
			toSize = 0.6,
			life = 0.75,
			colors = FIRE,
			alpha = { 0.32, 0.42, 0.64, 1 },
			drag = 1.6,
			rise = 4,
			flicker = 0.3,
		})
	end
	for _ = 1, ArtKit.n(c, 36, g.pos, 12) do
		VolumeFX.puff({
			at = at + VolumeFX.dir(0) * 1.5,
			vel = (UP + VolumeFX.dir(0) * 0.2).Unit * (45 + 40 * math.random()),
			size = 3,
			toSize = 0.8,
			life = 0.9,
			colors = FIRE,
			alpha = { 0.3, 0.4, 0.62, 1 },
			drag = 1.4,
			rise = 6,
			flicker = 0.3,
		})
	end
	for _ = 1, ArtKit.n(c, 18, g.pos, 6) do
		VolumeFX.puff({
			at = at,
			vel = VolumeFX.dir(0.3) * (30 + 20 * math.random()),
			size = 1.2,
			toSize = 0.2,
			life = 1.0,
			colors = FIRE,
			alpha = { 0.22, 0.4, 0.7, 1 },
			drag = 2,
			rise = -8,
		})
	end
	-- embers raining down after
	ArtKit.every(c, 2.2, 0.07, function(_e)
		local p = ArtKit.inDisc(g.pos, 14) + Vector3.new(0, 18 + 6 * math.random(), 0)
		VolumeFX.puff({
			at = p,
			vel = Vector3.new(0, -6, 0),
			size = 0.45,
			toSize = 0.1,
			life = 1.4,
			colors = { FIRE[2], FIRE[3], FIRE[4] },
			alpha = { 0.05, 0.3, 1 },
			drag = 0.4,
			rise = -2,
			minor = true,
		})
	end)
end

local function phoenixLeaveCharge(c: ArtKit.Ctx, f: Form, hold: number)
	local pal = c.pal
	f.act = { kind = "fold", t0 = FX.now() - c.late, hitAt = hold, len = hold + 0.2 }
	ArtKit.charge(
		c,
		{ color = pal.mid, seconds = hold, strength = 1, dim = Color3.fromRGB(80, 22, 6) }
	)
	ArtKit.every(c, hold, 0.035, function(e)
		local r = ArtKit.root(c)
		if not r then
			return
		end
		local ke = math.clamp(e / hold, 0, 1)
		local ang = e * 12
		local rad = 7 - 4 * ke
		local p = r.Position
			+ Vector3.new(math.cos(ang) * rad, 2 + math.sin(e * 5) * 2, math.sin(ang) * rad)
		VolumeFX.puff({
			at = p,
			vel = (r.Position - p).Unit * 10 + UP * 3,
			size = 1.2 + ke,
			toSize = 0.3,
			life = 0.4,
			colors = FIRE,
			alpha = { 0.32, 0.44, 0.64, 1 },
			rise = 4,
			drag = 1.5,
		})
	end)
end

-- The bird bursts into embers: fire blown out from every part of it.
local function phoenixDissolve(f: Form, c: ArtKit.Ctx?)
	local rig = f.rig
	local was = FX.others
	FX.others = not mine(f)
	local centre = if f.G.body
		then f.G.body.Position
		else (if rootOf(f.char) then (rootOf(f.char) :: BasePart).Position else nil)
	if rig and centre and VolumeFX.on() then
		local spots: { Vector3 } = {}
		for name, g in f.G do
			local _ = name
			table.insert(spots, g.Position)
		end
		for _, wg in WINGS do
			local g3 = f.G[wg.names[3]]
			local tip = rig.anchors[wg.tip]
			if g3 and tip then
				for k = 1, 4 do
					table.insert(
						spots,
						g3:PointToWorldSpace(
							(tip - rig.rest[wg.names[3]]) * (k / 4) + Vector3.new(0, 0, 2.5)
						)
					)
				end
			end
		end
		for _, p in spots do
			VolumeFX.puff({
				at = p,
				vel = unitOr(p - centre + VolumeFX.dir(0) * 2, UP) * (16 + 18 * math.random())
					+ UP * 4,
				size = 1.6,
				toSize = 0.2,
				life = 0.65 + 0.3 * math.random(),
				colors = FIRE,
				alpha = { 0.26, 0.4, 0.62, 1 },
				drag = 2,
				rise = 5,
				flicker = 0.3,
			})
		end
	end
	FX.others = was
	local root = rootOf(f.char)
	if c and root then
		local pal = T.PALETTES.phoenix
		local at = root.Position + Vector3.new(0, 1.5, 0)
		flash(c, at, 0.45)
		ArtKit.flare(c, at, 16, pal.mid, 0.4)
		ArtKit.ring(c, {
			at = at - Vector3.new(0, 1.2, 0),
			r0 = 2,
			r1 = 26,
			life = 0.6,
			color = pal.core,
			toColor = pal.edge,
			fat = true,
			height = 1.1,
		})
		ArtKit.punch(c, at, "heavy", pal.core)
	end
end

-- ------------------------------------------------------------------ the creature's way out

-- Dissolve the creature back into its element and bring the rider back out of it.
local function leave(f: Form, c: ArtKit.Ctx?)
	local now = FX.now()
	if not f.visible and f.hideFrom == math.huge then
		return
	end
	f.goneAt = now
	if f.visible and f.rig then
		if f.id == "river_serpent" then
			serpentDissolve(f, c)
		else
			phoenixDissolve(f, c)
		end
	end
	f.visible = false
	f.hideFrom = math.huge
	f.pendingUntil = 0
	f.act = nil
	revealRider(f.char)
	cameraOff(f)
	-- the mesh fades out over a few frames under the splash or the embers, then goes (dropped by a timer: a long frame
	-- can step a ticker past any narrow window)
	local rig = f.rig
	if rig then
		local t0 = now
		rig.light.Enabled = false
		FX.tick(0.2, function(e)
			if f.rig ~= rig or f.visible then
				return
			end
			local k = math.clamp(e / 0.18, 0, 1)
			rig.body.Transparency = k
			if rig.glow then
				(rig.glow :: MeshPart).Transparency = k
			end
		end)
		FX.after(0.22, function()
			if f.rig == rig and not f.visible and f.goneAt == t0 then
				dropRig(f)
			end
		end)
	end
end

-- ------------------------------------------------------------------ the frame loop

-- One form's frame: its timeouts, the rider's hide, the creature's pose, glow and ambient effects.
local function stepForm(char: Model, f: Form, now: number, me: Model?)
	if char.Parent == nil then
		return
	end
	-- a predicted creature (from the cast) the server never confirmed gives up
	if f.visible and not f.confirmed and f.pendingUntil > 0 and now > f.pendingUntil then
		leave(f, ctxFor(f, f.id or "river_serpent"))
	end
	-- a leave the server refused: the form comes back
	if
		not f.visible
		and f.confirmed
		and f.goneAt > 0
		and now - f.goneAt > 1.4
		and f.castOut > 0
	then
		f.castOut = 0
		local id = formIdOf(char)
		if id then
			show(f, id, false)
		end
	end
	-- the rider's body: hidden while the creature (or the cocoon that becomes it) is out
	local wantHide = now >= f.hideFrom
	if
		wantHide
		and not f.rig
		and not f.visible
		and now - f.hideFrom > 1.0
		and f.pendingUntil == 0
	then
		wantHide = false -- the kit never came: leave the rider showing
	end
	if wantHide then
		hideRider(char)
	elseif hidden[char] then
		revealRider(char)
	end
	local rig = f.rig
	if not (f.visible and rig) then
		-- the creature should be out (EB_Form) but the kit wasn't in yet: try again
		if f.wantShow and f.confirmed and not f.visible and now >= f.retryAt then
			f.retryAt = now + 1
			local id = formIdOf(char)
			if id then
				show(f, id, false)
			end
		end
		return
	end
	local root = rootOf(char)
	if not root then
		return
	end
	-- detail: every frame up close, less often far away (never stowed: it is the rider's body)
	local cam = workspace.CurrentCamera
	local dist = if cam then (cam.CFrame.Position - root.Position).Magnitude else 0
	local every = if char == me or dist < 90 then 1 elseif dist < 220 then 2 else 4
	local step = now - f.last
	if step <= 1e-4 then
		return -- effect time stands still (a hitstop, a held review frame): so does the creature
	end
	f.frame += 1
	f.last = now
	f.acc += step
	local last = f.lastRoot or root.Position
	if step > 1e-4 then
		-- (effect time stands still in a hitstop: the rider's motion then would read as a huge speed)
		local inst = (root.Position - last) / step
		f.lastRoot = root.Position
		if inst.Magnitude < 400 then
			f.vel = f.vel:Lerp(inst, damp(8, step))
		end
	end
	if f.frame % every ~= 0 then
		return
	end
	local adt = math.clamp(f.acc, 1 / 240, 0.1)
	f.acc = 0
	-- lift the creature off the ground (the rider stands about 3 studs up; the creature needs more)
	local ground = groundBelow(f, root.Position, now)
	-- (the serpent hovers with its head five studs up so its coil rides in the air, not along the floor)
	local need = if f.id == "phoenix" then 6.5 else 5
	local wantLift = math.max(0, ground + need - root.Position.Y)
	f.lift += (wantLift - f.lift) * damp(5, adt)
	local full = every == 1
	if f.id == "river_serpent" then
		stepSerpent(f, rig, root, now, adt, full)
	else
		stepPhoenix(f, rig, root, now, adt, full)
	end
	apply(f, rig)
	-- the glow breathes, burns hot through a move
	local look = LOOK[f.id :: string]
	local glow = rig.glow
	if glow and look then
		local kind = f.act and f.act.kind
		local hot = if kind then 0.6 else 0.15 + 0.15 * math.sin(now * 2.2)
		if f.emerge > 0 then
			hot = 1
		end
		glow.Color = look.glow:Lerp(look.glowHot, hot)
		rig.light.Brightness = 1.1
			+ 1.0 * hot
			+ (if f.id == "phoenix" then 0.35 * math.noise(now * 6, 1.3) else 0)
		rig.light.Enabled = dist < 160
	end
	local detail = FX.detail(root.Position, char == me)
	if f.id == "river_serpent" then
		serpentAmbient(f, now, detail, full)
	else
		phoenixAmbient(f, rig, now, detail)
	end
end

local broken: { [Model]: boolean } = {}

function PactForms._step(_dt: number)
	local now = FX.now()
	local me = player.Character
	for char, f in forms do
		if char.Parent == nil or broken[char] then
			continue
		end
		-- one form's error must not stop every other form (and the hides and timeouts) each frame after it
		local ok, err = pcall(stepForm :: any, char, f, now, me)
		if not ok then
			broken[char] = true
			warn(`[PactForms] {char.Name}'s form stopped: {err}`)
			pcall(revealRider, char)
			pcall(dropRig, f)
		end
	end
	if next(forms) == nil and stepConn then
		(stepConn :: RBXScriptConnection):Disconnect()
		stepConn = nil
	end
end

-- ------------------------------------------------------------------ EB_Form

-- fresh: EB_Form just changed while watched (a transformation now), not a form already on when the rider streamed in
local function refresh(f: Form, fresh: boolean)
	local id = formIdOf(f.char)
	local now = FX.now()
	if id then
		f.confirmed = true
		f.pendingUntil = 0
		if f.visible and f.id == id then
			return
		end
		if f.visible and f.id ~= id then
			leave(f, nil)
		end
		-- a cast into the form is still building: its release brings the creature out
		local building = f.castIn > 0 and now < f.castIn + holdOf(id) and f.burstAt < f.castIn
		if building then
			return
		end
		f.retryAt = now + 1
		-- no cast was seen here (its Art module didn't call transformCast, or it was missed): still burst out
		local burst = fresh and now - f.burstAt > 3
		if burst then
			local c = ctxFor(f, id)
			if c and FX.detail(c.point, c.mine) > 0 then
				if id == "river_serpent" then
					serpentBurst(c)
				else
					phoenixBurst(c)
				end
			end
		end
		if not show(f, id, burst) then
			f.wantShow = true
		end
	else
		f.confirmed = false
		f.wantShow = false
		-- out of form: dissolve, unless a cast out is about to do it on its release
		local leaving = f.castOut > 0
			and now - f.castOut < (if f.id then holdOf(f.id) else 1) + 0.15
		if f.visible and not leaving then
			leave(f, ctxFor(f, f.id or "river_serpent"))
		elseif
			not f.visible
			and f.hideFrom ~= math.huge
			and not leaving
			and f.pendingUntil == 0
		then
			f.hideFrom = math.huge
			revealRider(f.char)
		end
	end
end

-- Draw this character's Pact form whenever it has one (EB_Form), now and as it changes.
function PactForms.watch(char: Model)
	if watched[char] or char.Parent == nil then
		return -- (a model already gone would never be cleaned up)
	end
	local f = forms[char] or newForm(char)
	forms[char] = f
	ensureLoop()
	local conns: { RBXScriptConnection } = {}
	watched[char] = conns
	table.insert(
		conns,
		char:GetAttributeChangedSignal("EB_Form"):Connect(function()
			refresh(f, true)
		end)
	)
	table.insert(
		conns,
		char.AncestryChanged:Connect(function()
			local parent: Instance? = char.Parent
			if parent == nil then
				-- gone (respawned, left, streamed out): let go of the body, the camera, the hide and these listeners
				for _, c in conns do
					c:Disconnect()
				end
				watched[char] = nil
				revealRider(char)
				cameraOff(f)
				dropRig(f)
				forms[char] = nil
				broken[char] = nil
			end
		end)
	)
	if formIdOf(char) then
		refresh(f, false)
	end
end

local function formFor(char: Model): Form
	if char.Parent == nil then
		return newForm(char) -- gone already: draw nothing that would need cleaning up
	end
	local f = forms[char]
	if not f then
		PactForms.watch(char)
		f = forms[char] or newForm(char)
		forms[char] = f
	end
	return f
end

-- ------------------------------------------------------------------ exported: the V cast, the server's effects, acting

-- The River Serpent's or the Phoenix's V cast (serpent_form / phoenix_form), on every client: called by the Art module
-- with its ArtKit.Ctx. Out of form it is the transformation (charge: the element swallows the caster; release on
-- spec.hitAt: the flash, the shockwave, the creature bursting out with its first huge move); in form it is the way out
-- (the creature winds up, then dissolves into its element and the rider steps out of it).
function PactForms.transformCast(c: ArtKit.Ctx)
	local id = c.spec.power
	if not (id and LOOK[id]) then
		return
	end
	local f = formFor(c.model)
	local now = FX.now()
	local start = now - c.late
	local hold = c.spec.hitAt
	local already: boolean
	if c.late >= hold * 0.9 then
		-- seen only after its release (this client got the cast late): what the form is doing now says which way it went
		if f.visible then
			already = now - f.shownAt > 1.5 -- out since before this cast: it was the way out
			if not already then
				return -- the creature just came out (EB_Form beat the cast here)
			end
		elseif formIdOf(c.model) ~= nil then
			already = false
		else
			return -- out of form and nothing showing: the way out already happened
		end
	else
		already = formIdOf(c.model) ~= nil or f.visible
	end
	if already then
		f.castOut = start
		if c.late < hold then
			if id == "river_serpent" then
				serpentLeaveCharge(fromNow(c), f, hold - c.late)
			else
				phoenixLeaveCharge(fromNow(c), f, hold - c.late)
			end
		end
		ArtKit.cue(c, hold, function()
			if f.visible and f.goneAt < start then
				leave(f, c)
			end
		end)
		if c.late >= hold and f.visible then
			leave(f, c)
		end
		return
	end
	f.castIn = start
	f.castOut = 0
	f.id = id
	if c.late < hold - 0.05 then
		if id == "river_serpent" then
			serpentCharge(fromNow(c), hold - c.late)
		else
			phoenixCharge(fromNow(c), hold - c.late)
		end
	end
	-- swallowed by the element just before the release
	f.hideFrom = math.min(f.hideFrom, start + hold * 0.88)
	local function release()
		local t = FX.now()
		if
			forms[f.char] ~= f
			or f.burstAt >= start
			or (f.visible and f.burstAt > 0 and t - f.burstAt < 2)
		then
			return
		end
		-- the cast was cut (stunned, guard broken, dead before the release): the server won't change it, so neither do we
		local state = c.model:GetAttribute("EB_State")
		if state == "stunned" or state == "guardBroken" or state == "dead" then
			f.hideFrom = math.huge
			return
		end
		-- someone else's cast: the server's word (its transform effect or EB_Form) brings the creature out, so a cut
		-- cast never shows a creature to anyone; only the caster's own screen runs ahead of it
		if not c.mine and not f.confirmed then
			return
		end
		if id == "river_serpent" then
			serpentBurst(c)
		else
			phoenixBurst(c)
		end
		if show(f, id, true) then
			if not f.confirmed then
				f.pendingUntil = FX.now() + 2.2
			end
		else
			f.burstAt = FX.now() -- the kit isn't in: the effects played, the rider stays
			f.wantShow = f.confirmed
		end
	end
	if c.late >= hold then
		release()
	else
		ArtKit.cue(c, hold, release)
	end
end

-- The server's "transform" and "form_end" effects for a River Serpent or Phoenix fighter (the Art module's effect()
-- passes them on). Draws the burst or the dissolve unless this fighter's cast already did; true when handled.
function PactForms.formEffect(id: string, at: Vector3, target: Instance?): boolean
	local _ = at
	if not (target and target:IsA("Model")) then
		return false
	end
	if id ~= "transform" and id ~= "form_end" then
		return false
	end
	local f = formFor(target)
	local now = FX.now()
	local power = target:GetAttribute("EB_Power")
	local formId = formIdOf(target)
		or (if type(power) == "string" and LOOK[power] then power else nil)
		or f.id
	if not formId then
		return false
	end
	if id == "transform" then
		f.confirmed = true
		f.pendingUntil = 0
		-- out already, still winding up (its release brings it), or burst a moment ago (the kit wasn't in): done
		if
			f.visible
			or (f.castIn > 0 and now < f.castIn + holdOf(formId) - 0.05)
			or now - f.burstAt < 2
		then
			return true
		end
		local c = ctxFor(f, formId)
		if c then
			if formId == "river_serpent" then
				serpentBurst(c)
			else
				phoenixBurst(c)
			end
		end
		f.hideFrom = math.min(f.hideFrom, now)
		show(f, formId, true)
		return true
	end
	local leaving = f.castOut > 0 and now - f.castOut < holdOf(formId) + 1.5
	if leaving and (f.goneAt >= f.castOut or not f.visible) then
		return true
	end
	if f.visible then
		leave(f, ctxFor(f, formId))
	end
	return true
end

-- Every cast by a formed fighter (CombatFX): the creature acts it out, timed to spec.hitAt. The serpent pulls back and
-- lunges with its jaw wide (rears up and roars for areas and buffs, surges for dashes); the phoenix raises its wings
-- and beats them down with its talons thrust out (spreads them wide for areas).
function PactForms.onCast(model: Model, spec: ArtKit.Spec, late: number)
	local f = forms[model]
	if not f or spec.move == "v" then
		return
	end
	local kind = "strike"
	if spec.kind == "area" or spec.kind == "self" then
		kind = "roar"
	elseif spec.kind == "mobility" then
		kind = "surge"
	end
	local hitAt = math.max(spec.hitAt, 0.12)
	f.act = { kind = kind, t0 = FX.now() - late, hitAt = hitAt, len = hitAt + 0.65 }
end

-- ------------------------------------------------------------------ ArtKit: where a body part "is" on the creature

local HANDS: { [string]: boolean } =
	{ RightHand = true, LeftHand = true, RightLowerArm = true, LeftLowerArm = true }
local FEET: { [string]: boolean } =
	{ RightFoot = true, LeftFoot = true, RightLowerLeg = true, LeftLowerLeg = true }

local function anchorOf(f: Form, part: string): Vector3?
	local rig = f.rig
	if not (rig and f.visible) then
		return nil
	end
	local G = f.G
	local right = string.sub(part, 1, 5) == "Right"
	if f.id == "river_serpent" then
		local mouth = rig.anchors.mouth
		local head = G.head
		if not (mouth and head) then
			return nil
		end
		if HANDS[part] or part == "Head" or part == "UpperTorso" then
			local side = if part == "Head" or part == "UpperTorso"
				then 0
				elseif right then 0.45
				else -0.45
			return head:PointToWorldSpace(mouth - rig.rest.head + Vector3.new(side, 0, -0.6))
		elseif FEET[part] then
			local tag = if right then "FR" else "FL"
			local g3 = G["leg" .. tag .. "_3"]
			return if g3 then g3:PointToWorldSpace(Vector3.new(0, -0.3, 0.8)) else nil
		end
		return nil
	end
	-- phoenix: the hands are the wings (the wrist's leading edge), the feet the talons, the head the beak
	if HANDS[part] then
		local tag = if right then "R" else "L"
		local g3 = G["w" .. tag .. "3"]
		return if g3 then g3.Position + (G.body and G.body.UpVector or UP) * 0.4 else nil
	elseif FEET[part] then
		local tag = if right then "R" else "L"
		local talon = rig.anchors["talon" .. tag]
		local g2 = G["leg" .. tag .. "2"]
		return if talon and g2
			then g2:PointToWorldSpace(talon - rig.rest["leg" .. tag .. "2"])
			else nil
	elseif part == "Head" then
		local beak = rig.anchors.beak
		return if beak and G.head then G.head:PointToWorldSpace(beak - rig.rest.head) else nil
	elseif part == "UpperTorso" then
		local chest = rig.anchors.chest
		return if chest and G.body then G.body:PointToWorldSpace(chest) else nil
	end
	return nil
end

-- (guarded: CombatFX requires this module at load, so nothing here may throw on an older ArtKit)
-- Load the creatures' meshes and colour maps on this client as soon as the kit is in, so the first transformation
-- isn't drawn white while its texture streams in.
task.spawn(function()
	local ContentProvider = game:GetService("ContentProvider")
	local kit = ReplicatedStorage:WaitForChild("EB_FormKit", 60)
	if not kit then
		return
	end
	for _ = 1, 40 do
		if kit:GetAttribute("EB_Ready") == true then
			break
		end
		task.wait(1)
	end
	pcall(function()
		ContentProvider:PreloadAsync(kit:GetChildren())
	end)
	task.wait(40) -- a form that failed its first load may have come in since
	pcall(function()
		ContentProvider:PreloadAsync(kit:GetChildren())
	end)
end)

local setAnchor = (ArtKit :: any).setFormAnchor
if type(setAnchor) == "function" then
	setAnchor(function(model: Model, part: string): Vector3?
		local f = forms[model]
		if not f then
			return nil
		end
		return anchorOf(f, part)
	end)
end

return PactForms
