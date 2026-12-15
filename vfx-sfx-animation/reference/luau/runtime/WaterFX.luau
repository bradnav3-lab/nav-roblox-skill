--!strict
-- WaterFX: water that looks and moves like water (the water lab, the owner 2026-11-05: "not 2D images popping up").
-- Every piece is lit 3D water, never a flat sheet facing the camera:
--   body   a smooth tube of water (the water kit's wtube: one mesh with a bone at every ring) bent along any path
--          every frame, so one mesh is a stream, a whip or a tendril. Glass, so it shines, catches the sky and
--          bends the world behind it where the device can (PC and console). A white highlight ribbon runs along its
--          camera side (the show's look), and the body ripples as it flows.
--   drops  real drops (wdrop): they fly in arcs under gravity, stretch with their speed, and leave a wet spot
--          where they land.
--   crown  a crown splash (art/vfx/crown.py): one mesh per frame, played in order.
--   wet    the dark patch water leaves on the ground, drying out over a few seconds.
--   fall   water never fades away in mid-air: when a body is let go it drops, breaks up and splashes down.
--   chunks real pieces that tumble, bounce and settle: Ice's shatters, and (rocks) the earth lab's stones.
-- Everything runs on FX's effect time (hitstop and the review's slow motion hold it). Other players' water is
-- faded by their opacity setting like the rest of FX. `/eb waterlab off` puts the old ribbon water back for
-- comparison (the workspace's EB_WaterLab attribute). Guide section 1.10.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local VFXAssets = require(ReplicatedStorage.Shared.VFXAssets)
local FX = require(script.Parent.FX)

local WaterFX = {}

local W = VFXAssets.water
local BONES = W.bones
local GRAVITY = 140 -- studs/s^2 for loose water (a little under the world's 196: big water reads better floating)
local GLASS = Enum.Material.Glass
local MARGIN = 0.25 -- seconds a ticker runs past its last frame, so its cleanup always gets a frame
local WET_PER_BURST = 4 -- wet spots one burst of drops may leave (they stack into a black blot past that)

local function kit(): Instance?
	return ReplicatedStorage:FindFirstChild("EB_VFXKit")
end

-- The kit is complete (checked once per kit folder): the tube with all its bones, a drop and every splash frame.
-- A tube the importer stripped of its bones would draw nothing, so the old water stays on instead.
local checked: Instance? = nil
local complete = false

local function kitComplete(k: Instance): boolean
	if checked == k then
		return complete
	end
	if k:GetAttribute("EB_WaterReady") ~= true then
		return false -- still loading: check again next time
	end
	checked = k
	complete = false
	local tube = k:FindFirstChild("wtube")
	local root = tube and tube:FindFirstChild("wroot")
	if not (tube and tube:IsA("MeshPart") and root) then
		return false
	end
	for i = 1, BONES do
		local b = root:FindFirstChild(string.format("wb%02d", i))
		if not (b and b:IsA("Bone")) then
			return false
		end
	end
	if not k:FindFirstChild("wdrop") then
		return false
	end
	for i = 1, #W.splash do
		if not k:FindFirstChild(string.format("wsplash_%02d", i - 1)) then
			return false
		end
	end
	complete = true
	return true
end

-- The lab look is on (the default) and the whole water kit is in.
function WaterFX.on(): boolean
	if workspace:GetAttribute("EB_WaterLab") == false then
		return false
	end
	local k = kit()
	return k ~= nil and kitComplete(k)
end

-- Someone else's effect fades by the opacity setting (0 for this player's own): t -> t + (1 - t) * fade.
local function fadeNow(): number
	return if FX.others then 1 - FX.settings.otherOpacity else 0
end

local function faded(t: number, fade: number): number
	return t + (1 - t) * fade
end

-- Runs fn as if it were made while `others` held (pieces made later, from a ticker, keep their owner's fade).
local function asOthers(others: boolean, fn: () -> ())
	local prev = FX.others
	FX.others = others
	fn()
	FX.others = prev
end

local function prep(p: BasePart)
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Massless = true
	p.Material = GLASS
end

-- ------------------------------------------------------------------ the body (a bent tube)

type Tube = { part: MeshPart, bones: { Bone } }
local tubePool: { Tube } = {}

local function takeTube(): Tube?
	local pooled = table.remove(tubePool)
	if pooled then
		return pooled
	end
	local k = kit()
	local src = k and k:FindFirstChild("wtube")
	if not (src and src:IsA("MeshPart")) then
		return nil
	end
	local p = src:Clone()
	prep(p)
	local root = p:FindFirstChild("wroot")
	local bones: { Bone } = {}
	for i = 1, BONES do
		local b = root and root:FindFirstChild(string.format("wb%02d", i))
		if not (b and b:IsA("Bone")) then
			p:Destroy()
			return nil
		end
		bones[i] = b
	end
	return { part = p, bones = bones }
end

local function giveTube(t: Tube)
	t.part.Parent = nil
	if #tubePool < 12 then
		table.insert(tubePool, t)
	else
		t.part:Destroy()
	end
end

-- A frame at p whose Y runs along `along` (the tube's bones: local Y along the tube).
local function boneFrame(p: Vector3, along: Vector3): CFrame
	local t = if along.Magnitude > 1e-4 then along.Unit else Vector3.yAxis
	local side = t:Cross(Vector3.yAxis)
	if side.Magnitude < 1e-3 then
		side = t:Cross(Vector3.xAxis)
	end
	side = side.Unit
	return CFrame.fromMatrix(p, side, t, side:Cross(t))
end

-- Is this hit on a fighter (water doesn't leave a wet patch hanging where a body was)?
local function onFighter(inst: Instance): boolean
	local model = inst:FindFirstAncestorOfClass("Model")
	return model ~= nil and model:FindFirstChildOfClass("Humanoid") ~= nil
end

export type BodyOpts = {
	-- where the water is: u = 0 at its source (a hand), 1 at its far end
	path: (e: number, u: number) -> Vector3,
	-- the body's thickness in studs (the whole tube) at e
	width: (e: number) -> number,
	life: number,
	color: Color3,
	-- once a frame before the path is read (record a track here, not in path: path runs once per bone)
	update: ((e: number) -> ())?,
	-- the white highlight's colour (the palette's core); nil leaves it off
	highlight: Color3?,
	-- which end is thin: "far" (a whip's tip, the default) or "near" (a stream thrown out head first)
	thin: ("far" | "near")?,
	-- how much it ripples as it flows (0..1, default 0.6)
	ripple: number?,
	-- the body's transparency (Glass, default 0.35)
	t: number?,
	-- at the end of its life it drops and splashes instead of vanishing (default true)
	fall: boolean?,
	-- Ice: at the end of its life it freezes where it is (this colour, Ice material) for `freeze` seconds, then
	-- shatters into chunks of ice that tumble down (instead of falling as water)
	freeze: number?,
	freezeColor: Color3?,
	-- left out of the ground checks (the caster)
	ignore: Instance?,
	-- extra full-detail effects (drops, splashes) only when this is true (near the camera, or this player's)
	full: boolean?,
}

export type Body = { stop: (fall: boolean?) -> () }

local freezeBody: (tube: Tube, pts: { Vector3 }, w: number, o: BodyOpts, fade: number, others: boolean) -> ()

local fallBody: (
	tube: Tube,
	pts: { Vector3 },
	vel: { Vector3 },
	w: number,
	o: BodyOpts,
	fade: number,
	others: boolean
) -> ()

function WaterFX.body(o: BodyOpts): Body
	local tube = takeTube()
	if not tube then
		return { stop = function() end }
	end
	local others = FX.others
	local fade = fadeNow()
	local part, bones = tube.part, tube.bones
	part.Color = o.color
	part.Transparency = faded(o.t or 0.35, fade)
	part.Reflectance = 0
	local thinFar = o.thin ~= "near"
	local ripple = o.ripple or 0.6
	local t0 = FX.now()
	local pts: { Vector3 } = table.create(BONES, Vector3.zero)
	local prev: { Vector3 } = table.create(BONES, Vector3.zero)
	local lastE = 0
	local lastW = -1
	local alive = true
	local letGo: boolean? = nil
	local hl: FX.RibbonHandle? = nil
	local ticker: FX.TickHandle? = nil
	local cam = workspace.CurrentCamera
	local path = o.path
	if o.highlight then
		-- the show's white highlight: a scrolling ribbon laid along the camera side of the body (in front of it:
		-- Glass hides transparent things behind it)
		hl = FX.ribbon({
			path = function(e, u)
				local p = path(e, u)
				local c = cam or workspace.CurrentCamera
				local w = o.width(e)
				if c then
					local toCam = c.CFrame.Position - p
					if toCam.Magnitude > 1e-3 then
						p += toCam.Unit * (w * 0.42)
					end
				end
				return p
			end,
			width = function(e, u)
				local w = o.width(e)
				local taper = if thinFar then 1 - 0.6 * u else 0.4 + 0.6 * u
				return w * 0.2 * taper * math.clamp(math.min(u, 1 - u) * 8, 0, 1)
			end,
			life = o.life,
			segments = 8,
			layers = {
				{
					color = o.highlight :: Color3,
					width = 1,
					tex = "beam_water_hl",
					texSpeed = 2.4,
					light = 0.55,
					t = 0,
					z = 1,
				},
			},
		})
	end
	local function place(e: number)
		if o.update then
			o.update(e)
		end
		local w = math.max(o.width(e), 0.05)
		if math.abs(w - lastW) > 0.02 * lastW + 1e-3 then
			lastW = w
			part.Size = Vector3.new(w, w, part.Size.Z)
		end
		for i = 1, BONES do
			local k = (i - 1) / (BONES - 1)
			local u = if thinFar then 1 - k else k
			prev[i] = pts[i]
			pts[i] = path(e, u)
		end
		part.CFrame = CFrame.new(pts[BONES // 2])
		for i = 1, BONES do
			local a = pts[math.max(1, i - 1)]
			local b = pts[math.min(BONES, i + 1)]
			local along = b - a
			-- the body ripples as it flows: a wave runs along it (none at the ends, so they stay on their path)
			local k = (i - 1) / (BONES - 1)
			local env = math.sin(k * math.pi) * ripple * w * 0.22
			local p = pts[i]
			if env > 1e-3 and along.Magnitude > 1e-4 then
				local t = along.Unit
				local side = t:Cross(Vector3.yAxis)
				side = if side.Magnitude > 1e-3 then side.Unit else Vector3.xAxis
				local wave = math.sin(k * 11 - e * 26)
				local wave2 = math.sin(k * 7 + e * 19 + 1.3)
				p += side * (wave * env) - side:Cross(t) * (wave2 * env * 0.6)
			end
			bones[i].WorldCFrame = boneFrame(p, along)
		end
		if part.Parent == nil then
			part.Parent = FX.folder()
		end
	end
	place(0)
	for i = 1, BONES do
		prev[i] = pts[i]
	end
	local function release(fall: boolean)
		if not alive then
			return
		end
		alive = false
		if hl then
			hl.stop()
		end
		if ticker then
			ticker.stop()
		end
		if o.freeze and o.freeze > 0 and fall then
			freezeBody(tube, pts, lastW, o, fade, others)
		elseif fall then
			local dt = math.max(FX.now() - t0 - lastE, 1 / 60)
			local vel: { Vector3 } = {}
			for i = 1, BONES do
				local v = (pts[i] - prev[i]) / math.max(dt, 1 / 60)
				if v.Magnitude > 50 then
					v = v.Unit * 50
				end
				vel[i] = v * 0.45
			end
			fallBody(tube, pts, vel, lastW, o, fade, others)
		else
			giveTube(tube)
		end
	end
	ticker = FX.tick(o.life + 1, function(e)
		if not alive then
			return
		end
		if letGo ~= nil then
			release(letGo :: boolean)
			return
		end
		if e >= o.life then
			release(o.fall ~= false)
			return
		end
		lastE = e
		place(e)
	end)
	return {
		stop = function(fall: boolean?)
			letGo = if fall == nil then (o.fall ~= false) else fall
		end,
	}
end

-- ------------------------------------------------------------------ the sheet (a wave)

local SHEET_BONES = W.waveBones
type Sheet = { part: MeshPart, bones: { Bone } }
local sheetPool: { Sheet } = {}
local sheetChecked: Instance? = nil
local sheetOk = false

-- The wave sheet (wwave, its own asset: VFXKit loads it last) is in with all its bones.
function WaterFX.waveOn(): boolean
	if not WaterFX.on() or SHEET_BONES <= 0 then
		return false
	end
	local k = kit()
	if not k then
		return false
	end
	local src = k:FindFirstChild("wwave")
	if src ~= sheetChecked or not sheetOk then -- (a failed check is tried again: the wave may still be loading)
		sheetChecked = src
		sheetOk = false
		local root = src and src:FindFirstChild("wwroot")
		if src and src:IsA("MeshPart") and root then
			sheetOk = true
			for i = 1, SHEET_BONES do
				local b = root:FindFirstChild(string.format("ww%02d", i))
				if not (b and b:IsA("Bone")) then
					sheetOk = false
				end
			end
		end
	end
	return sheetOk
end

local function takeSheet(): Sheet?
	local pooled = table.remove(sheetPool)
	if pooled then
		return pooled
	end
	local k = kit()
	local src = k and k:FindFirstChild("wwave")
	if not (src and src:IsA("MeshPart")) then
		return nil
	end
	local p = src:Clone()
	prep(p)
	local root = p:FindFirstChild("wwroot")
	local bones: { Bone } = {}
	for i = 1, SHEET_BONES do
		local b = root and root:FindFirstChild(string.format("ww%02d", i))
		if not (b and b:IsA("Bone")) then
			p:Destroy()
			return nil
		end
		bones[i] = b
	end
	return { part = p, bones = bones }
end

export type SheetOpts = {
	-- the wave's foot at e: on the ground, X across it, Y up, -Z the way it breaks
	base: (e: number) -> CFrame,
	-- the profile at e, s = 0 at the foot .. 1 at the crest: (forward, up) studs from the foot
	profile: (e: number, s: number) -> Vector2,
	width: (e: number) -> number,
	thick: (e: number) -> number,
	life: number,
	color: Color3,
	-- its transparency at e (Glass; default 0.3)
	t: ((e: number) -> number)?,
}

-- A sheet of water (the wave mesh: a bone at every row up its profile) bent to `profile` every frame: it rises,
-- curls over and breaks as the profile says. It's one smooth body of water, its sides lower than its middle and
-- its crest ragged (built into the mesh).
function WaterFX.sheet(o: SheetOpts): { stop: () -> () }
	local sh = takeSheet()
	if not sh then
		return { stop = function() end }
	end
	local fade = fadeNow()
	local part, bones = sh.part, sh.bones
	part.Color = o.color
	part.Reflectance = 0
	local pts: { Vector3 } = table.create(SHEET_BONES, Vector3.zero)
	local lastW, lastT = -1, -1
	local done = false
	local function finish()
		if done then
			return
		end
		done = true
		part.Parent = nil
		if #sheetPool < 3 then
			table.insert(sheetPool, sh)
		else
			part:Destroy()
		end
	end
	local function place(e: number)
		local base = o.base(e)
		local w, th = math.max(o.width(e), 0.1), math.max(o.thick(e), 0.05)
		if math.abs(w - lastW) > 0.02 * lastW or math.abs(th - lastT) > 0.02 * lastT then
			lastW, lastT = w, th
			part.Size = Vector3.new(w, th, part.Size.Z)
		end
		for i = 1, SHEET_BONES do
			local pr = o.profile(e, (i - 1) / (SHEET_BONES - 1))
			pts[i] = base:PointToWorldSpace(Vector3.new(0, pr.Y, -pr.X))
		end
		part.CFrame = CFrame.new(pts[SHEET_BONES // 2])
		local x = base.RightVector
		for i = 1, SHEET_BONES do
			local a = pts[math.max(1, i - 1)]
			local b = pts[math.min(SHEET_BONES, i + 1)]
			local t = b - a
			t = if t.Magnitude > 1e-4 then t.Unit else base.UpVector
			-- the across axis made square to the curl (the rows stay level across the wave)
			local z = x:Cross(t)
			z = if z.Magnitude > 1e-4 then z.Unit else base.LookVector
			bones[i].WorldCFrame = CFrame.fromMatrix(pts[i], t:Cross(z), t, z)
		end
		part.Transparency = faded(if o.t then o.t(e) else 0.3, fade)
		if part.Parent == nil then
			part.Parent = FX.folder()
		end
	end
	place(0)
	local ticker: FX.TickHandle? = nil
	ticker = FX.tick(o.life + MARGIN, function(e)
		if done then
			return
		end
		if e >= o.life then
			finish()
			if ticker then
				ticker.stop()
			end
			return
		end
		place(e)
	end)
	return {
		stop = function()
			finish()
			if ticker then
				ticker.stop()
			end
		end,
	}
end

-- ------------------------------------------------------------------ drops

type DropPart = MeshPart
local dropPool: { DropPart } = {}

local function takeDrop(): DropPart?
	local pooled = table.remove(dropPool)
	if pooled then
		return pooled
	end
	local k = kit()
	local src = k and k:FindFirstChild("wdrop")
	if not (src and src:IsA("MeshPart")) then
		return nil
	end
	local p = src:Clone()
	prep(p)
	return p
end

local function giveDrop(p: DropPart)
	p.Parent = nil
	if #dropPool < 96 then
		table.insert(dropPool, p)
	else
		p:Destroy()
	end
end

-- Wet patches drying now: a new one on top of a live one is skipped (patches from different effects stacked into
-- black blots at 0.55 transparency each).
local liveWets: { { pos: Vector3, r: number, til: number } } = {}

-- The dark wet patch water leaves on the ground (r studs across), drying out over `life` seconds.
function WaterFX.wet(at: Vector3, normal: Vector3, r: number, life: number?)
	local now = FX.now()
	local i = 1
	while i <= #liveWets do
		local w = liveWets[i]
		if w.til <= now then
			liveWets[i] = liveWets[#liveWets]
			liveWets[#liveWets] = nil
		else
			if (w.pos - at).Magnitude < 0.5 * math.max(w.r, r) then
				return
			end
			i += 1
		end
	end
	if #liveWets >= 48 then
		return
	end
	table.insert(liveWets, { pos = at, r = r, til = now + (life or 6) * 0.6 })
	local g: FX.Ground = {
		pos = at,
		normal = normal,
		material = Enum.Material.Slate,
		color = Color3.new(),
		hit = true,
	}
	local lf = life or 6
	FX.mesh("decal", {
		tex = "wet",
		cf = FX.onGround(g, math.random() * 6.28) * CFrame.new(0, 0.04, 0),
		size = Vector3.new(r * 0.6, 0.05, r * 0.6),
		toSize = Vector3.new(r, 0.05, r),
		color = Color3.fromRGB(26, 30, 36),
		t = 0.55,
		fadeAt = 0.35,
		life = lf,
		ease = "expo",
		sizeEase = "expo",
	})
end

export type DropOpts = {
	at: Vector3 | { Vector3 }, -- one point, or points along a body (each drop picks one)
	dir: Vector3, -- the throw's direction (spread round it)
	speed: number, -- studs/s
	count: number,
	size: number?, -- studs (default 0.5)
	spread: number?, -- 0..1 (0 straight along dir, 1 a whole half sphere; default 0.5)
	color: Color3,
	ignore: Instance?,
	inherit: Vector3?, -- velocity they keep from what threw them
	life: number?, -- seconds before a drop that hasn't landed goes (default 1.4)
	quiet: boolean?, -- lands with nothing (the little drops a landing throws up)
}

-- Drops in the air now, and the most there may be (past it new bursts are cut down: a Rogue Wave's crash and a
-- chain of M1s from several players could reach 300, each raycasting every frame).
local liveDrops = 0
local MAX_DROPS = 140

-- Real drops thrown from `at`: they fly in arcs, stretch along their speed and wet the ground where they land.
function WaterFX.drops(o: DropOpts)
	local n = math.min(o.count, MAX_DROPS - liveDrops)
	local at = o.at
	if n <= 0 or (typeof(at) ~= "Vector3" and #at == 0) then
		return
	end
	local others = FX.others
	local fade = fadeNow()
	local list: { { p: DropPart, pos: Vector3, vel: Vector3, s: number, dead: boolean } } = {}
	local base = if o.dir.Magnitude > 1e-3 then o.dir.Unit else Vector3.yAxis
	local spread = o.spread or 0.5
	local size = o.size or 0.5
	for _ = 1, n do
		local p = takeDrop()
		if not p then
			break
		end
		local from: Vector3
		if typeof(at) == "Vector3" then
			from = at
		else
			from = at[math.random(1, #at)]
		end
		local rnd = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 2
		local d = (base + rnd * spread * 1.4)
		d = if d.Magnitude > 1e-3 then d.Unit else base
		local v = d * o.speed * (0.55 + 0.6 * math.random()) + (o.inherit or Vector3.zero)
		local s = size * (0.55 + 0.75 * math.random())
		p.Color = o.color
		p.Transparency = faded(0.18, fade)
		p.Size = Vector3.one * s
		p.CFrame = CFrame.new(from)
		p.Parent = FX.folder()
		table.insert(list, { p = p, pos = from, vel = v, s = s, dead = false })
	end
	if #list == 0 then
		return
	end
	liveDrops += #list
	-- one filter per burst, set once: ground and walls only (not effects, the thrower, or parts that don't collide)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = if o.ignore
		then { FX.folder(), o.ignore }
		else { FX.folder() }
	params.RespectCanCollide = true
	params.IgnoreWater = false
	local wets: { Vector3 } = {}
	-- Where a big drop lands: a wet spot (a few per burst, kept apart) and two tiny drops bouncing up off it. (No
	-- mist puffs or sprite drops: on sand a white puff read as cotton wool and the flat drops as dark arrows.)
	local function landing(hit: RaycastResult, s: number)
		if #wets >= WET_PER_BURST or onFighter(hit.Instance) then
			return
		end
		local r = 1.2 * s + 0.6
		for _, w in wets do
			if (w - hit.Position).Magnitude < r * 0.6 then
				return
			end
		end
		table.insert(wets, hit.Position)
		asOthers(others, function()
			WaterFX.wet(hit.Position, hit.Normal, r, 3 + 2 * math.random())
			WaterFX.drops({
				at = hit.Position + hit.Normal * 0.15,
				dir = hit.Normal,
				speed = 7,
				count = 2,
				size = s * 0.35,
				spread = 0.9,
				color = o.color,
				quiet = true,
				life = 0.5,
			})
		end)
	end
	local life = o.life or 1.4
	local lastE = 0
	local live = #list
	local ticker: FX.TickHandle? = nil
	ticker = FX.tick(life + MARGIN, function(e)
		local dt = e - lastE
		lastE = e
		local ending = e >= life
		for _, d in list do
			if not d.dead then
				local nv = d.vel - Vector3.new(0, GRAVITY * dt, 0)
				local np = d.pos + (d.vel + nv) * 0.5 * dt
				local hit = if dt > 0 and not ending
					then workspace:Raycast(d.pos, np - d.pos, params)
					else nil
				if hit or ending then
					d.dead = true
					live -= 1
					liveDrops -= 1
					if hit and not o.quiet and d.s > size * 0.85 then
						landing(hit, d.s)
					end
					giveDrop(d.p)
				else
					d.pos, d.vel = np, nv
					local sp = nv.Magnitude
					local stretch = math.clamp(1 + sp * 0.025, 1, 2.6)
					local away = if sp > 1e-3 then -nv / sp else Vector3.yAxis
					local thin = d.s / math.sqrt(stretch)
					d.p.Size = Vector3.new(thin, d.s * stretch, thin)
					d.p.CFrame = boneFrame(np, away)
				end
			end
		end
		if live <= 0 and ticker then
			ticker.stop()
		end
	end)
end

-- ------------------------------------------------------------------ ice chunks

local chunkPools: { [string]: { BasePart } } = {}
local liveChunks = 0
local MAX_CHUNKS = 120
local MINOR_SHARE = 0.6

local function takeChunk(piece: string): BasePart?
	local pool = chunkPools[piece]
	local pooled = pool and table.remove(pool)
	if pooled then
		return pooled
	end
	local k = kit()
	local src = k and k:FindFirstChild(piece)
	if not (src and src:IsA("BasePart")) then
		return nil
	end
	local p = src:Clone()
	prep(p)
	return p
end

local function giveChunk(piece: string, p: BasePart)
	p.Parent = nil
	local pool = chunkPools[piece]
	if not pool then
		pool = {}
		chunkPools[piece] = pool
	end
	if #pool < 60 then
		table.insert(pool, p)
	else
		p:Destroy()
	end
end

export type ChunkOpts = {
	at: Vector3 | { Vector3 }, -- one point, or points (each chunk picks one)
	dir: Vector3, -- the burst's direction (spread round it)
	speed: number,
	count: number,
	size: number?, -- studs (default 0.6)
	spread: number?, -- 0..1 (default 0.7)
	color: Color3,
	ignore: Instance?,
	piece: string?, -- the kit piece (default "fx_shard": a faceted crystal)
	pieces: { string }?, -- several kit pieces, each chunk picks one (rocks); overrides piece
	material: Enum.Material?, -- default Glass (clear ice); Ice for frosted
	rest: number?, -- seconds a landed chunk lies on the ground before it melts away (default 0.6)
	round: boolean?, -- about as tall as wide (a rock) instead of a long crystal
	solid: boolean?, -- opaque, clatters twice, and a landed chunk sinks into the ground instead of melting clear
	grav: number?, -- studs/s^2 (default the loose water's)
	minor: boolean?, -- garnish (a shed, a trail): refused once the budget is past MINOR_SHARE, so hits keep theirs
}

-- Real chunks of ice bursting out of `at`: they tumble through the air under gravity, bounce once where they land,
-- lie there a moment and melt away (the ice's shatter: flat chip sprites read as images popping up).
-- Returns how many it drew (0 when the budget is full: the caller can fall back to sprites).
function WaterFX.chunks(o: ChunkOpts): number
	-- the budget scales with the quality setting (each live chunk is a raycast and a move every frame)
	local cap = math.floor(MAX_CHUNKS * FX.quality())
	if o.minor and liveChunks >= cap * MINOR_SHARE then
		return 0
	end
	local n = math.min(o.count, cap - liveChunks)
	local at = o.at
	local fade = fadeNow()
	if n <= 0 or fade >= 0.999 or (typeof(at) ~= "Vector3" and #at == 0) then
		return 0 -- (someone else's at zero opacity draws nothing)
	end
	local pieces = o.pieces or { o.piece or "fx_shard" }
	local base = if o.dir.Magnitude > 1e-3 then o.dir.Unit else Vector3.yAxis
	local spread = o.spread or 0.7
	local size = o.size or 0.6
	local rest = o.rest or 0.6
	local solid = o.solid == true
	local t0 = if solid then 0 else 0.15
	local grav = o.grav or GRAVITY
	local maxBounces = if solid then 2 else 1
	type Chunk = {
		p: BasePart,
		piece: string,
		pos: Vector3,
		vel: Vector3,
		rot: CFrame,
		spin: Vector3,
		s: Vector3,
		landed: number,
		bounces: number,
		dead: boolean,
	}
	local list: { Chunk } = {}
	for _ = 1, n do
		local piece = pieces[math.random(1, #pieces)]
		local p = takeChunk(piece)
		if not p then
			continue -- (that piece missing from the kit: the others still draw)
		end
		local from: Vector3
		if typeof(at) == "Vector3" then
			from = at
		else
			from = at[math.random(1, #at)]
		end
		local rnd = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 2
		local d = base + rnd * spread * 1.4
		d = if d.Magnitude > 1e-3 then d.Unit else base
		local k = 0.5 + math.random()
		local sz = if o.round
			then Vector3.new(
				0.85 + 0.3 * math.random(),
				0.7 + 0.3 * math.random(),
				0.85 + 0.3 * math.random()
			) * size * k
			else Vector3.new(0.45 + 0.3 * math.random(), 1, 0.45 + 0.3 * math.random()) * size * k
		p.Material = o.material or Enum.Material.Glass
		p.Color = o.color
		p.Transparency = faded(t0, fade)
		p.Size = sz
		local rot = CFrame.Angles(math.random() * 6.28, math.random() * 6.28, math.random() * 6.28)
		p.CFrame = CFrame.new(from) * rot
		p.Parent = FX.folder()
		table.insert(list, {
			p = p,
			piece = piece,
			pos = from,
			vel = d * o.speed * (0.5 + 0.7 * math.random()),
			rot = rot,
			spin = (Vector3.new(math.random(), math.random(), math.random()) - Vector3.one * 0.5)
				* 24,
			s = sz,
			landed = -1,
			bounces = 0,
			dead = false,
		})
	end
	if #list == 0 then
		return 0
	end
	liveChunks += #list
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = if o.ignore
		then { FX.folder(), o.ignore }
		else { FX.folder() }
	params.RespectCanCollide = true
	params.IgnoreWater = false
	local life = 1.6 + rest
	local lastE = 0
	local live = #list
	local ticker: FX.TickHandle? = nil
	ticker = FX.tick(life + MARGIN, function(e)
		local dt = e - lastE
		lastE = e
		for _, c in list do
			if not c.dead then
				if e >= life or (c.landed >= 0 and e - c.landed >= rest + 0.3) then
					c.dead = true
					live -= 1
					liveChunks -= 1
					giveChunk(c.piece, c.p)
				elseif c.landed >= 0 then
					-- lying on the ground: ice melts away (shrinking and clearing over its last 0.3 s), a rock sinks
					-- into the ground
					local k = math.clamp((e - c.landed - rest) / 0.3, 0, 1)
					if k > 0 then
						if solid then
							c.p.Size = c.s * (1 - 0.3 * k)
							c.p.CFrame = c.rot + (c.pos - Vector3.new(0, c.s.Y * 0.8 * k, 0))
						else
							c.p.Size = c.s * (1 - 0.6 * k)
							c.p.Transparency = faded(0.15 + 0.85 * k, fade)
						end
					end
				else
					local nv = c.vel - Vector3.new(0, grav * dt, 0)
					local np = c.pos + (c.vel + nv) * 0.5 * dt
					local hit = if dt > 0 then workspace:Raycast(c.pos, np - c.pos, params) else nil
					if hit then
						np = hit.Position + hit.Normal * (c.s.Y * 0.3)
						if onFighter(hit.Instance) then
							-- off a fighter it bounces on (resting there it would hang in the air when they move)
							nv = (nv - 2 * nv:Dot(hit.Normal) * hit.Normal) * 0.4
						elseif solid and hit.Material == Enum.Material.Water then
							-- a rock hitting water sinks at once (it never lies on the sea)
							c.landed = e - rest
							nv = Vector3.zero
						elseif c.bounces < maxBounces and nv.Magnitude > 8 then
							-- a bounce (ice once, a rock clatters twice), most of its speed lost
							c.bounces += 1
							nv = (nv - 2 * nv:Dot(hit.Normal) * hit.Normal) * 0.3
							c.spin *= 0.5
						else
							c.landed = e
							nv = Vector3.zero
						end
					end
					c.pos, c.vel = np, nv
					c.rot = c.rot * CFrame.Angles(c.spin.X * dt, c.spin.Y * dt, c.spin.Z * dt)
					c.p.CFrame = c.rot + np
				end
			end
		end
		if live <= 0 and ticker then
			ticker.stop()
		end
	end)
	return #list
end

WaterFX.ROCKS = { "rock_a", "rock_b", "rock_c" }

-- The earth lab is on (2026-11-05, after Ice): the lab look and the rock pieces (the main kit's) are in.
function WaterFX.earthOn(): boolean
	local k = kit()
	if not (WaterFX.on() and k) then
		return false
	end
	for _, name in WaterFX.ROCKS do
		if not k:FindFirstChild(name) then
			return false
		end
	end
	return true
end

export type RockOpts = {
	at: Vector3 | { Vector3 },
	dir: Vector3,
	speed: number,
	count: number,
	size: number?, -- studs (default 0.5)
	spread: number?,
	color: Color3,
	material: Enum.Material?, -- default Slate
	ignore: Instance?,
	rest: number?, -- seconds a landed rock lies there before it sinks (default 0.9)
	minor: boolean?, -- garnish: refused when the budget is mostly used (see ChunkOpts)
}

-- Real rocks bursting out of `at` (the earth lab): solid chunks of the ground's own stone that fly at the world's
-- gravity, clatter where they land, lie there and sink into the ground (pebble sprites and rocks that faded
-- through the floor read as images). Returns how many it drew (0 when the budget is full).
function WaterFX.rocks(o: RockOpts): number
	return WaterFX.chunks({
		at = o.at,
		dir = o.dir,
		speed = o.speed,
		count = o.count,
		size = o.size or 0.5,
		spread = o.spread,
		color = o.color,
		material = o.material or Enum.Material.Slate,
		ignore = o.ignore,
		pieces = WaterFX.ROCKS,
		round = true,
		solid = true,
		grav = 180,
		rest = o.rest or 0.9,
		minor = o.minor,
	})
end

-- A body frozen where it stopped (Ice): it goes white-blue and solid (Ice material), holds, then shatters into
-- chunks that tumble down off its length.
freezeBody = function(
	tube: Tube,
	pts: { Vector3 },
	w: number,
	o: BodyOpts,
	fade: number,
	others: boolean
)
	local part = tube.part
	local hold = o.freeze or 0.3
	part.Material = Enum.Material.Ice
	part.Color = o.freezeColor or o.color
	part.Transparency = faded(0.12, fade)
	FX.after(hold, function()
		-- the tube goes back first (nothing below can leave it frozen in the world)
		part.Material = Enum.Material.Glass
		giveTube(tube)
		local d = FX.detail(pts[BONES // 2], not others)
		if d <= 0 then
			return
		end
		local at: { Vector3 } = {}
		for i = 2, BONES - 1, math.max(1, BONES // 5) do
			table.insert(at, pts[i])
		end
		local prev = FX.others
		FX.others = others
		WaterFX.chunks({
			at = at,
			dir = Vector3.yAxis,
			speed = 6,
			count = FX.count(math.clamp(math.floor(w * 4), 4, 10), d, 2),
			size = w * 0.55,
			spread = 1,
			color = o.freezeColor or o.color,
			ignore = o.ignore,
		})
		FX.others = prev
	end)
end

-- ------------------------------------------------------------------ the crown (a splash)

type Crown = { parts: { MeshPart } }
local crownPool: { Crown } = {}

local function takeCrown(): Crown?
	local pooled = table.remove(crownPool)
	if pooled then
		return pooled
	end
	local k = kit()
	if not k then
		return nil
	end
	local parts: { MeshPart } = {}
	for i, _ in W.splash do
		local src = k:FindFirstChild(string.format("wsplash_%02d", i - 1))
		if not (src and src:IsA("MeshPart")) then
			return nil
		end
		local p = src:Clone()
		prep(p)
		parts[i] = p
	end
	return { parts = parts }
end

local function giveCrown(c: Crown)
	for _, p in c.parts do
		p.Parent = nil
	end
	if #crownPool < 6 then
		table.insert(crownPool, c)
	else
		for _, p in c.parts do
			p:Destroy()
		end
	end
end

-- A crown splash at `at`, its up along `up` (the ground's normal, or back toward the thrower on a body or a wall),
-- `scale` studs per crown unit (it's about 2.5 units across at its widest: 3 is a fist of water, 6 a skill's hit).
-- `frames` plays only the first ones (the rise, the fingers and their drops) and fades them out: a crown off a
-- body or a wall never sinks back into the dish and jet a crown on the ground does.
function WaterFX.crown(
	at: Vector3,
	up: Vector3,
	scale: number,
	color: Color3,
	speed: number?,
	frames: number?
)
	if #W.splash == 0 then
		return
	end
	local c = takeCrown()
	if not c then
		return
	end
	local fade = fadeNow()
	local u = if up.Magnitude > 1e-3 then up.Unit else Vector3.yAxis
	local side = u:Cross(Vector3.zAxis)
	if side.Magnitude < 1e-3 then
		side = u:Cross(Vector3.xAxis)
	end
	side = side.Unit
	local base = CFrame.fromMatrix(at, side, u, side:Cross(u))
		* CFrame.Angles(0, math.random() * 6.28, 0)
	local fps = W.fps * (speed or 1)
	local count = math.min(#c.parts, frames or #c.parts)
	local cut = count < #c.parts
	for i = 1, count do
		local p = c.parts[i]
		local f = W.splash[i]
		p.Color = color
		p.Transparency = 1
		p.Size = f.size * scale
		p.CFrame = base * CFrame.new(f.center * scale)
		p.Parent = FX.folder()
	end
	local shown = 0
	local done = false
	FX.tick(count / fps + MARGIN, function(e)
		if done then
			return
		end
		local k = math.floor(e * fps) + 1
		if k > count then
			done = true
			giveCrown(c)
			return
		end
		if k ~= shown then
			if shown > 0 then
				c.parts[shown].Transparency = 1
			end
			shown = k
			-- clear water that thins out as the crown falls apart
			local t = if cut
				then 0.32 + 0.55 * math.max(0, (k - (count - 3)) / 3)
				else 0.32 + 0.4 * math.max(0, (k / count - 0.6) / 0.4)
			c.parts[k].Transparency = faded(t, fade)
		end
	end)
end

-- ------------------------------------------------------------------ letting go

-- A body let go: every ring keeps its speed and falls; the tube sags and drops, drops break off it, and where it
-- lands it splashes and leaves the ground wet. A ring with no ground under it (a cliff) keeps falling and fades.
fallBody = function(
	tube: Tube,
	pts: { Vector3 },
	vel: { Vector3 },
	w: number,
	o: BodyOpts,
	fade: number,
	others: boolean
)
	local part, bones = tube.part, tube.bones
	-- what is under the body: every third ring is probed (one filter for them all), the rings between take the
	-- last probe's. Water and fighters get no wet patch.
	local groundY: { number } = {}
	local normals: { Vector3 } = {}
	local wetOk: { boolean } = {}
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = if o.ignore
		then { FX.folder(), o.ignore }
		else { FX.folder() }
	params.RespectCanCollide = true
	params.IgnoreWater = false
	for i = 1, BONES do
		if i == 1 or i == BONES or i % 3 == 1 then
			local hit =
				workspace:Raycast(pts[i] + Vector3.new(0, 2, 0), Vector3.new(0, -60, 0), params)
			groundY[i] = if hit then hit.Position.Y else -math.huge
			normals[i] = if hit then hit.Normal else Vector3.yAxis
			wetOk[i] = hit ~= nil
				and hit.Material ~= Enum.Material.Water
				and not onFighter(hit.Instance)
		else
			groundY[i], normals[i], wetOk[i] = groundY[i - 1], normals[i - 1], wetOk[i - 1]
		end
	end
	local landed: { boolean } = table.create(BONES, false)
	local wets: { Vector3 } = {}
	local nLanded = 0
	local firstLand = -1
	local life = 0.9
	local lastE = 0
	local lastW = w
	local baseT = o.t or 0.35
	local full = o.full ~= false
	-- it breaks up as it falls: drops shed off its length
	if full then
		asOthers(others, function()
			WaterFX.drops({
				at = pts,
				dir = Vector3.yAxis,
				speed = 6,
				count = FX.count(10, 1, 3),
				size = w * 0.32,
				spread = 1,
				color = o.color,
				ignore = o.ignore,
				inherit = vel[BONES // 2],
			})
		end)
	end
	local done = false
	FX.tick(life + MARGIN, function(e)
		if done then
			return
		end
		local dt = e - lastE
		lastE = e
		for i = 1, BONES do
			if not landed[i] then
				local v = vel[i] - Vector3.new(0, GRAVITY * dt, 0)
				local p = pts[i] + (vel[i] + v) * 0.5 * dt
				local floor = groundY[i] + w * 0.25
				if p.Y <= floor then
					p = Vector3.new(p.X, floor, p.Z)
					landed[i] = true
					nLanded += 1
					if firstLand < 0 then
						firstLand = e
					end
					local at = Vector3.new(p.X, groundY[i], p.Z)
					asOthers(others, function()
						if full and i % 6 == 3 then
							WaterFX.drops({
								at = at + Vector3.new(0, 0.2, 0),
								dir = Vector3.yAxis,
								speed = 9,
								count = 3,
								size = w * 0.22,
								spread = 0.8,
								color = o.color,
								ignore = o.ignore,
								quiet = true,
							})
						end
						-- two wet patches at most, apart (more stacked into black holes in the sand)
						local r = w * 2.4
						local apart = true
						for _, q in wets do
							if (q - at).Magnitude < r * 0.8 then
								apart = false
							end
						end
						if apart and #wets < 2 and i % 3 == 0 and wetOk[i] then
							table.insert(wets, at)
							WaterFX.wet(at, normals[i], r, 4 + math.random() * 2)
						end
					end)
				end
				vel[i] = v
				pts[i] = p
			end
		end
		-- it spreads and soaks in once it's down (or fades as it falls past the end of its life): thinner and
		-- clearer, then gone
		local down = nLanded / BONES
		local since = if firstLand >= 0 then e - firstLand else 0
		local k = math.clamp(math.max(since / 0.3, down - 0.2, (e - (life - 0.3)) / 0.3), 0, 1)
		if e >= life or (down >= 1 and since > 0.35) then
			done = true
			giveTube(tube)
			return
		end
		part.Transparency = faded(baseT + (1 - baseT) * k, fade)
		local ww = w * (1 - 0.45 * k)
		if math.abs(ww - lastW) > 0.02 * lastW then
			lastW = ww
			part.Size = Vector3.new(ww, ww, part.Size.Z)
		end
		part.CFrame = CFrame.new(pts[BONES // 2])
		for i = 1, BONES do
			local a = pts[math.max(1, i - 1)]
			local b = pts[math.min(BONES, i + 1)]
			bones[i].WorldCFrame = boneFrame(pts[i], b - a)
		end
	end)
end

return WaterFX
