--!strict
-- RopeFX: a real rope, the Deckhand's lash (the owner 2026-11-06: "an actual whip animation when they whip them").
-- One rope is the water kit's bendable tube (wtube: a bone at every ring, thin at its far end) in Fabric and the
-- rope coil's hemp colour, opaque (no shadow: bible Section 14, shadows off on small moving parts). It's a chain of
-- points under rope physics (Verlet with gravity, held to its length from the hand outward, stopped by the ground)
-- that a guide shape pulls on, harder or softer through the move:
--   draw   0 to 0.18 s: the rope pays out of the hand (the coil on the hip is hidden while the rope is out)
--   whirl  to Throw: a short loop whirled round over the raised hand, counter-clockwise from above, tilted down at
--          the front so the player it's coming for sees it spin; it sags and trails under its own weight
--   throw  Throw to Hit: the rope rolls up over the top from behind and pays out to the target, the part by the hand
--          first and the tip last, so a loop runs down it and the tip arrives fastest, on Hit (a crack of dust there)
--   drop   on Hit: let go of the guide with most of the throw's speed spent, the rope falls and slaps the ground
--          (dust where it lands), lies there, then is dragged back and reeled into the hand by End
-- An attack cut short (staggered, killed) lets the rope fall and reels it in fast. Times are the attack's own clock
-- (server time since it began), so the rope stays on the clip (art/anim/c_enemies.py). Guide section 1.10.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local VFXAssets = require(ReplicatedStorage.Shared.VFXAssets)
local FX = require(script.Parent.FX)
local T = require(script.Parent.FXTemplates)

local RopeFX = {}

local N = VFXAssets.water.bones -- points along the rope, one per tube bone (bone 1 is the tube's thin end)
local COLOR = Color3.fromRGB(150, 112, 70) -- hemp, the coil's colour
local WIDTH = 0.42 -- studs across at the hand (the tube thins to 0.3 of it at the tip); thinner vanished from behind
local GRAVITY = 90 -- studs/s^2 (a little under the world's: a falling rope reads better slow)
local SUB = 1 / 120 -- physics substep (about: a frame is cut into whole substeps)
local DRAW = 0.18 -- seconds to pay the rope out of the hand
local DRAWN_LEN = 1.2 -- studs out at the start of the draw
local WHIRL_LEN = 4.6 -- the whirled loop's length
local SPIN = 2 * math.pi / 0.45 -- the whirl's turn rate (rad/s, counter-clockwise from above)
local LAG = 1.2 -- how far the tip trails the hand's direction round the whirl (rad)
local REACH_PAST = 1.5 -- the tip cracks this far past the target
local REEL_AFTER = 0.3 -- seconds after Hit before the rope is reeled in
local END_LEN = 0.8
local CUT_REEL = 0.3 -- an attack cut short reels the rope in over this
local K_WHIRL, K_THROW = 16, 50 -- how hard the guide pulls (1/s)
local DAMP_HELD, DAMP_LOOSE = 0.995, 0.98 -- speed kept per 1/120 s while guided / once let go
local VMAX_HELD, VMAX_LOOSE = 400, 40 -- the fastest a point moves (studs/s): the crack is about 250 at the tip
local FTL_CORRECT = 0.9 -- follow-the-leader velocity correction (Mueller 2012)
local POOL = 12 -- tubes kept for reuse (EnemyController draws at most this many ropes at once)

export type LashOpts = {
	throw: number, -- seconds into the attack the throw starts (the clip's Throw marker)
	hit: number, -- the crack (the clip's Hit marker)
	done: number, -- reeled in (the clip's End marker)
	length: number, -- the most rope there is (studs)
	floor: number, -- the ground's height under the thrower
}

export type Lash = {
	-- one frame: e = seconds into the attack, grip = where the hand holds it, look = the thrower's facing (flat).
	-- Returns false once the rope is reeled in (it has given its tube back by then).
	update: (e: number, dt: number, grip: Vector3, look: Vector3) -> boolean,
	-- what it's thrown at and the ground's height there (once, at the throw; without it the lash goes straight
	-- ahead at full length over level ground)
	throwAt: (aim: Vector3, floor: number) -> (),
	cut: () -> (), -- the attack was cut short: let it fall and reel it in
	destroy: () -> (),
}

-- ------------------------------------------------------------------ the tube

type Tube = { part: MeshPart, bones: { Bone } }
local pool: { Tube } = {}

local function takeTube(): Tube?
	local pooled = table.remove(pool)
	if pooled then
		return pooled
	end
	local k = ReplicatedStorage:FindFirstChild("EB_VFXKit")
	if not k or k:GetAttribute("EB_WaterReady") ~= true then
		return nil
	end
	local src = k:FindFirstChild("wtube")
	if not (src and src:IsA("MeshPart")) then
		return nil
	end
	local p = src:Clone()
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Massless = true
	p.CastShadow = false
	p.Material = Enum.Material.Fabric
	p.Color = COLOR
	p.Transparency = 0
	p.Reflectance = 0
	p.Size = Vector3.new(WIDTH, WIDTH, p.Size.Z)
	local root = p:FindFirstChild("wroot")
	local bones: { Bone } = {}
	for i = 1, N do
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
	if #pool < POOL then
		table.insert(pool, t)
	else
		t.part:Destroy()
	end
end

local function smooth(x: number): number
	x = math.clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end

local function dust(at: Vector3, count: number, scale: number)
	local n = FX.count(count, FX.detail(at), 1)
	if n <= 0 then
		return
	end
	local g = FX.ground(at, nil, 6)
	local c = g.color:Lerp(Color3.fromRGB(214, 196, 162), 0.5)
	FX.emit(CFrame.new(at), T.dustSoft, { count = n, color = c, scale = scale, speed = 0.8 })
end

-- ------------------------------------------------------------------ the lash

function RopeFX.lash(o: LashOpts): Lash?
	local tube = takeTube()
	if not tube then
		return nil
	end
	local part, bones = tube.part, tube.bones
	local pts: { Vector3 } = table.create(N, Vector3.zero)
	local old: { Vector3 } = table.create(N, Vector3.zero)
	local guide: { Vector3 } = table.create(N, Vector3.zero)
	local corr: { Vector3 } = table.create(N, Vector3.zero)
	local started = false
	local freed = false
	local alive = true
	local lastE = 0
	local hPrev = SUB
	local cutAt: number? = nil
	local cutLen = WHIRL_LEN
	local curLen = DRAWN_LEN
	local aimAt: Vector3? = nil
	local reach = o.length
	local minReach = math.min(WHIRL_LEN + 1, o.length)
	local throwSpan = math.max(o.hit - o.throw, 1e-3)
	local cracked, landed = false, false
	local lift = WIDTH * 0.4 -- the rope's centre rests this far over the ground
	local floorNear = o.floor + lift
	local floorFar = floorNear
	local fromXZ = Vector3.zero -- where the throw left the hand (flat), for the ground's slope to the target
	local toXZ = Vector3.zero
	local sloped = false

	-- the ground's height under p: the thrower's, sloping to the target's along the throw
	local function floorAt(p: Vector3): number
		if not sloped then
			return floorNear
		end
		local span = toXZ - fromXZ
		local len2 = span:Dot(span)
		if len2 < 1e-3 then
			return floorNear
		end
		local k = math.clamp((Vector3.new(p.X, 0, p.Z) - fromXZ):Dot(span) / len2, 0, 1)
		return floorNear + (floorFar - floorNear) * k
	end

	-- the whirl's direction for a point u along the rope at time e: round over the hand, trailing, tilted down at
	-- the front and drooping toward the tip. At the throw the part by the hand points straight back.
	local function whirlDir(e: number, u: number, look: Vector3, right: Vector3): Vector3
		local a = 1.5 * math.pi - SPIN * (o.throw - e) - LAG * u
		local h = right * math.cos(a) + look * math.sin(a)
		local dip = 0.28 * h:Dot(look)
		return (h + Vector3.yAxis * (0.12 - 0.4 * u - dip)).Unit
	end

	-- the length of rope out at e
	local function lengthAt(e: number): number
		local c = cutAt
		if c then
			return cutLen + (END_LEN - cutLen) * smooth((e - c) / CUT_REEL)
		end
		if e < DRAW then
			return DRAWN_LEN + (WHIRL_LEN - DRAWN_LEN) * smooth(e / DRAW)
		elseif e < o.throw then
			return WHIRL_LEN
		elseif e < o.hit then
			return WHIRL_LEN + (reach - WHIRL_LEN) * smooth((e - o.throw) / throwSpan * 1.15)
		end
		local reelAt = o.hit + REEL_AFTER
		if e < reelAt then
			return reach
		end
		return reach
			+ (END_LEN - reach) * smooth((e - reelAt) / math.max(o.done - reelAt - 0.04, 0.05))
	end

	-- the guide shape at e (laid out from the hand point by point) and how hard it pulls
	local function shape(e: number, grip: Vector3, look: Vector3, seg: number): number
		-- let go on the crack: held on to the target any longer, the line from the falling hand lifted the rope
		if cutAt or e >= o.hit then
			return 0
		end
		local k = if e >= o.throw then K_THROW else K_WHIRL
		local right = look:Cross(Vector3.yAxis)
		local throwing = e >= o.throw
		local p = if throwing then math.clamp((e - o.throw) / throwSpan, 0, 1) ^ 1.6 else 0
		local toAim = if aimAt then aimAt - grip else look
		local fwd = if toAim.Magnitude > 1e-3 then toAim.Unit else look
		guide[1] = grip
		for i = 2, N do
			local u = (i - 1) / (N - 1)
			local d: Vector3
			if throwing then
				-- rolls up over the top: the part by the hand first, the tip last
				local b = smooth(p * 2 - u)
				local from = whirlDir(o.throw, u, look, right)
				d = from * (1 - b) + Vector3.yAxis * (3.2 * b * (1 - b)) + fwd * b
				d = if d.Magnitude > 1e-4 then d.Unit else fwd
			else
				d = whirlDir(e, u, look, right)
			end
			guide[i] = guide[i - 1] + d * seg
		end
		return k
	end

	-- The bones along the rope. Each one's side axis is carried on from the one before (parallel transport): built
	-- fresh from world up, it flipped where the rope passed straight up (the roll over the top) or hung straight
	-- down (the reel), twisting the tube into a pinch.
	local function place(look: Vector3)
		part.CFrame = CFrame.new(pts[N // 2])
		local side = look:Cross(Vector3.yAxis)
		for i = 1, N do
			-- along the bones' +Y: from the tip toward the hand
			local along = pts[math.max(1, i - 1)] - pts[math.min(N, i + 1)]
			local t = if along.Magnitude > 1e-4 then along.Unit else Vector3.yAxis
			side -= t * side:Dot(t)
			if side.Magnitude < 1e-3 then
				side = t:Cross(Vector3.yAxis)
				if side.Magnitude < 1e-3 then
					side = t:Cross(Vector3.xAxis)
				end
			end
			side = side.Unit
			-- bone 1 is the tube's thin end: the rope's tip (point N)
			bones[N - i + 1].WorldCFrame = CFrame.fromMatrix(pts[i], side, t, side:Cross(t))
		end
		if part.Parent == nil then
			part.Parent = FX.folder()
		end
	end

	local function simulate(e: number, dt: number, grip: Vector3, look: Vector3)
		curLen = lengthAt(e)
		local seg = curLen / (N - 1)
		local k = shape(e, grip, look, seg)
		local loose = e >= o.hit or cutAt ~= nil
		local steps = math.max(1, math.floor(dt / SUB + 0.5))
		local h = dt / steps
		-- speed kept per substep, the same per second whatever the frame rate
		local damp = (if loose then DAMP_LOOSE else DAMP_HELD) ^ (h / SUB)
		local vmax = (if loose then VMAX_LOOSE else VMAX_HELD) * h
		local pull = if k > 0 then 1 - math.exp(-k * h) else 0
		local g = Vector3.new(0, -GRAVITY * h * h, 0)
		for step = 1, steps do
			-- the hand moves across the frame in substeps too
			local hand = pts[1]:Lerp(grip, step / steps)
			-- Verlet carries each point's last move: rescaled when the substep's length changes from the last one
			local carry = damp * h / hPrev
			hPrev = h
			for i = 2, N do
				local p = pts[i]
				local v = (p - old[i]) * carry
				local speed = v.Magnitude
				if speed > vmax then
					v *= vmax / speed
				end
				old[i] = p
				p += v + g
				if pull > 0 then
					p += (guide[i] - p) * pull
				end
				pts[i] = p
			end
			pts[1] = hand
			old[1] = hand
			-- held to its length from the hand outward (follow the leader), with the velocity correction of Mueller
			-- 2012: pulled to length from one end alone, the rope see-sawed (the half by the hand fell, the tip rose)
			for i = 2, N do
				local d = pts[i] - pts[i - 1]
				local len = d.Magnitude
				local p = if len > 1e-5
					then pts[i - 1] + d * (seg / len)
					else pts[i - 1] - Vector3.yAxis * seg
				corr[i] = p - pts[i]
				pts[i] = p
			end
			for i = 2, N - 1 do
				old[i] += corr[i + 1] * FTL_CORRECT
			end
			-- stopped by the ground, where it drags instead of sliding
			for i = 2, N do
				local p = pts[i]
				local f = floorAt(p)
				if p.Y < f then
					p = Vector3.new(p.X, f, p.Z)
					local v = p - old[i]
					old[i] = p - Vector3.new(v.X * 0.55, 0, v.Z * 0.55)
					pts[i] = p
				end
			end
		end
	end

	local lash = {} :: Lash

	function lash.throwAt(aim: Vector3, floor: number)
		if not alive or aimAt then
			return
		end
		aimAt = aim
		floorFar = floor + lift
		fromXZ = Vector3.new(pts[1].X, 0, pts[1].Z)
		toXZ = Vector3.new(aim.X, 0, aim.Z)
		sloped = started
	end

	function lash.update(e: number, dt: number, grip: Vector3, look: Vector3): boolean
		if not alive then
			return false
		end
		dt = math.clamp(dt, 1 / 240, 1 / 20)
		if not started then
			-- a start partway in (seen late, or streamed in) lays the guide down at once, with no crack or landing
			-- of its own if those have passed
			started = true
			local right = look:Cross(Vector3.yAxis)
			local seg = lengthAt(e) / (N - 1)
			pts[1] = grip
			for i = 2, N do
				pts[i] = pts[i - 1]
					+ whirlDir(math.min(e, o.throw), (i - 1) / (N - 1), look, right) * seg
			end
			for i = 1, N do
				old[i] = pts[i]
			end
			if e > o.hit + 0.05 then
				cracked, landed, freed = true, true, true
			end
			if aimAt then
				fromXZ = Vector3.new(grip.X, 0, grip.Z)
				sloped = true
			end
		end
		if e >= o.throw and not aimAt then
			-- nobody told it where: straight ahead, at full length
			lash.throwAt(grip + look * o.length, o.floor)
		end
		local target = aimAt
		if target and e < o.hit then
			-- measured through the throw: the hand comes 2 to 3 studs forward in the stroke, and the tip cracks just
			-- past the target (measured once at the throw it cracked 4 studs past)
			reach = math.clamp((target - grip).Magnitude + REACH_PAST, minReach, o.length)
		end
		if e >= o.hit and not freed then
			-- let go on the crack: most of the throw's speed is spent on the crack, and none of it lifts the rope
			-- (kept, it flew back up and over the thrower's head)
			freed = true
			for i = 2, N do
				local v = pts[i] - old[i]
				old[i] = pts[i] - Vector3.new(v.X * 0.5, math.min(v.Y, 0) * 0.5, v.Z * 0.5)
			end
		end
		lastE = e
		simulate(e, dt, grip, look)
		place(look)
		if not cracked and e >= o.hit and not cutAt then
			cracked = true
			dust(pts[N], 3, 0.7)
		end
		if cracked and not landed and e < o.hit + REEL_AFTER + 0.2 then
			local tip = pts[N]
			if tip.Y <= floorAt(tip) + 0.05 then
				landed = true
				dust(tip, 3, 0.9)
				dust(pts[math.floor(N * 0.6)], 2, 0.8)
			end
		end
		local c = cutAt
		local over = if c then e >= c + CUT_REEL else e >= o.done
		if over then
			lash.destroy()
			return false
		end
		return true
	end

	function lash.cut()
		if alive and not cutAt then
			cutAt = lastE
			cutLen = curLen
		end
	end

	function lash.destroy()
		if not alive then
			return
		end
		alive = false
		giveTube(tube)
	end

	return lash
end

return RopeFX
