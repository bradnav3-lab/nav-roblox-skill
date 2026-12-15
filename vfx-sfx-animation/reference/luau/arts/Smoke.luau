--!strict
-- Smoke: the fire Phase Art (the Arts overhaul, 2026-11-10; docs/ARTS_OVERHAUL.md, design in docs/arts/smoke.md).
-- Thick, choking, living smoke. Grey-violet soot billows (the soft sheets, layered dense and big: a lit billow over a
-- dark soot under-layer) with ember orange burning inside them: Neon embers, glowing hearts, ember rings inside the
-- smoke rings, and eyes. The smoke is alive: it rolls, curls, creeps, grasps, coughs and hangs for seconds, and when
-- it gathers into a shape it looks back at you with two ember eyes.
--   Z Smoke Fist    a left haymaker fires smoke-cannon blasts down the line: dense smoke rings with ember rings
--                   burning inside them, a billowing plume rolling out, a blast of smoke at the far end
--   X Smoke Screen  the arms fling wide and a rolling dome of smoke blows out round the caster and swallows everything
--   C Choking Fog   a low bank floods the aim, grasping tendrils rise out of it, it coughs puffs on every pulse
--   V Smog Titan    a 30-stud titan of smoke with ember eyes and a burning core rises out of the ground behind the
--                   target, smashes it with both fists, crashes down onto it and collapses into a lingering smog
--   F Smoke Ride    the caster becomes a cloud of smoke with an ember heart and eyes, streaking along with embers
--   M1 / hit        fists that smoulder and pop little smoke rings; smoke that bursts onto whoever is hit and clings
--   phase           a blow passes through: the body dissolves into smoke for a moment and pulls itself back together
-- Smoke never draws flames, crescents, hard Neon rings on the ground or solid smoke balls (they read as balloons).
-- Drawn as the caster's (ArtKit.cue / tickAs), on effect time only, far-off work skipped (ArtKit.seen / n), garnish
-- minor; every cue and ticker runs under pcall (an error stops that piece, never casting or FX's frame loop).

local Players = game:GetService("Players")

local ArtKit = require(script.Parent.Parent.ArtKit)
local ArtsRegistry = require(script.Parent.Parent.ArtsRegistry)
local FX = require(script.Parent.Parent.FX)
local VolumeFX = require(script.Parent.Parent.VolumeFX)
local WaterFX = require(script.Parent.Parent.WaterFX)

type Ctx = ArtKit.Ctx
type Spec = ArtKit.Spec
type Handle = FX.Handle
type Ground = FX.Ground

-- ------------------------------------------------------------------ the look (docs/arts/smoke.md section 1)

-- Soft smoke: tints for the sheets (unlit). The smoke sheet renders about 0.55 of its tint; the dust sheet's billow
-- renders its tint on the lit top-left edge, about 0.68 of it in the body and 0.4 in the shadow.
local PEARL = Color3.fromHex("#DDD4EA") -- the lit tops of fresh billows
local SMOKE = Color3.fromHex("#A89DB9") -- grey-violet: the body of every billow
local DUSK = Color3.fromHex("#7F7393") -- older, shadowed smoke; the titan's body
local SOOT = Color3.fromHex("#5B4878") -- the dark under-layer (smoke sheet: renders about #322742)
local CHAR = Color3.fromHex("#40335A") -- the darkest soot (the titan's under-layer)
local SMOULDER = Color3.fromHex("#C99A98") -- smoke lit from inside by embers (cools to SMOKE)
local GLOWING = Color3.fromHex("#E8A07C") -- the first frames of smoke born in an ember's heat

-- Neon is pushed through a steep curve on the way to the screen (the Meteor owner's swatch, 2026-11-08: an input
-- channel under about 45 renders 0, 90 renders 100, 120 renders 212, 160 and up 255), so every Neon colour is set at
-- the value that renders the hex in its comment.
local FLASH = Color3.fromRGB(175, 146, 119) -- renders #FFF0D0: a blast's first frame or two
local EYE = Color3.fromRGB(175, 116, 77) -- renders #FFC447: eyes, the hottest embers
local EMBER_HOT = Color3.fromRGB(175, 106, 68) -- renders #FF9F33: hearts, fresh sparks
local EMBER = Color3.fromRGB(175, 86, 59) -- renders #FF5A1E: the Art's ember orange
local COAL = Color3.fromRGB(111, 63, 52) -- renders #B4280F: embers dying

-- Raw hex for what isn't Neon or a sheet: lights, Highlights, screen tints, the ground.
local RAW_EMBER = Color3.fromHex("#FF6A28")
local RAW_HAZE = Color3.fromHex("#8F7BAE") -- the body filling with smoke (the charge Highlight)
local RAW_SOOT = Color3.fromHex("#3B3148")
local DIM = Color3.fromHex("#9C8BB4") -- the world's tint under the titan's charge: a smoggy dusk
local SCORCH = Color3.fromHex("#2A2131") -- soot left on the ground

local PAL: ArtKit.Palette = { core = EMBER_HOT, mid = SMOKE, edge = SOOT }

-- Colour over a sheet's life.
local LIT_SEQ = ColorSequence.new({
	ColorSequenceKeypoint.new(0, PEARL),
	ColorSequenceKeypoint.new(0.35, SMOKE),
	ColorSequenceKeypoint.new(1, DUSK),
})
local TITAN_SEQ = ColorSequence.new({
	ColorSequenceKeypoint.new(0, SMOKE),
	ColorSequenceKeypoint.new(0.5, DUSK),
	ColorSequenceKeypoint.new(1, DUSK),
})
local HOT_SEQ = ColorSequence.new({
	ColorSequenceKeypoint.new(0, GLOWING),
	ColorSequenceKeypoint.new(0.3, SMOULDER),
	ColorSequenceKeypoint.new(0.75, SMOKE),
	ColorSequenceKeypoint.new(1, DUSK),
})

local UP = Vector3.yAxis
local TAU = math.pi * 2
local ONESHOT = Enum.ParticleFlipbookMode.OneShot
local DUST_TEX = FX.tex("dust")
local SMOKE_TEX = FX.tex("smoke")

-- ------------------------------------------------------------------ the sheets (sizes are 1 at the peak: callers
-- pass the sheet's size in studs as the emit scale; the billow inside a sheet is about two thirds of it)

-- Thrown smoke: billows launched along the emit's up that drag to a stop where `launch` says (blasts, plumes).
local BLAST: FX.Template = {
	texture = DUST_TEX,
	flip = { grid = 4, mode = ONESHOT },
	life = NumberRange.new(1.4, 2.0),
	speed = NumberRange.new(0.8, 1.15), -- x the emit's speed
	size = FX.curve({ 0, 0.5 }, { 0.15, 0.85 }, { 1, 1.2 }),
	transparency = FX.curve({ 0, 0.45 }, { 0.08, 0.1 }, { 0.6, 0.28 }, { 1, 1 }),
	spread = Vector2.new(16, 16),
	accel = Vector3.new(0, 1.5, 0),
	drag = 3.5,
	rotation = NumberRange.new(-25, 25),
	rotSpeed = NumberRange.new(-35, 35),
	light = 0,
	zOffset = 0.5,
}
local BLAST_SOOT: FX.Template = table.clone(BLAST)
BLAST_SOOT.texture = SMOKE_TEX
BLAST_SOOT.rotation = NumberRange.new(0, 360)
BLAST_SOOT.life = NumberRange.new(1.6, 2.3)
BLAST_SOOT.zOffset = -1

-- A quick puff: thrown billows that clear in under a second (a body puffing apart, a light contact).
local PUFF: FX.Template = table.clone(BLAST)
PUFF.life = NumberRange.new(0.6, 0.9)
PUFF.size = FX.curve({ 0, 0.6 }, { 0.3, 1 }, { 1, 1.15 })
PUFF.transparency = FX.curve({ 0, 0.3 }, { 0.15, 0.12 }, { 0.6, 0.45 }, { 1, 1 })

-- Omni bursts (the same billows thrown every way).
local BURST: FX.Template = table.clone(BLAST)
BURST.spread = Vector2.new(180, 180)
local BURST_SOOT: FX.Template = table.clone(BLAST_SOOT)
BURST_SOOT.spread = Vector2.new(180, 180)

-- A ground burst: the omni burst kept to a cone round its throw (thrown up and away from the caster, nothing goes
-- down into the floor, where a cut sheet shows a hard straight edge).
local BURST_UP: FX.Template = table.clone(BURST)
BURST_UP.spread = Vector2.new(70, 70)
local BURST_UP_SOOT: FX.Template = table.clone(BURST_SOOT)
BURST_UP_SOOT.spread = Vector2.new(70, 70)

-- The sheets of a smoke ring: thrown exactly along their line, hard drag, rolling as they go.
local RING: FX.Template = {
	texture = DUST_TEX,
	flip = { grid = 4, mode = ONESHOT },
	life = NumberRange.new(1.3, 1.8),
	speed = NumberRange.new(0.94, 1.06),
	size = FX.curve({ 0, 0.55 }, { 0.2, 0.9 }, { 1, 1.2 }),
	transparency = FX.curve({ 0, 0.3 }, { 0.1, 0.08 }, { 0.55, 0.25 }, { 1, 1 }),
	spread = Vector2.new(4, 4),
	drag = 3.2,
	accel = Vector3.new(0, 0.6, 0),
	rotation = NumberRange.new(-25, 25),
	rotSpeed = NumberRange.new(-55, 55),
	light = 0,
	zOffset = 0.5,
}
local RING_SOOT: FX.Template = table.clone(RING)
RING_SOOT.texture = SMOKE_TEX
RING_SOOT.rotation = NumberRange.new(0, 360)
RING_SOOT.zOffset = -0.5

-- A rolling front: billows thrown out low along the ground, rolling over as they go, hanging where they stop.
local ROLL: FX.Template = {
	texture = DUST_TEX,
	flip = { grid = 4, mode = ONESHOT },
	life = NumberRange.new(1.7, 2.4),
	speed = NumberRange.new(0.9, 1.1),
	size = FX.curve({ 0, 0.45 }, { 0.2, 0.9 }, { 1, 1.25 }),
	transparency = FX.curve({ 0, 0.4 }, { 0.1, 0.1 }, { 0.6, 0.3 }, { 1, 1 }),
	spread = Vector2.new(7, 5),
	drag = 3,
	accel = Vector3.new(0, 0.7, 0),
	rotation = NumberRange.new(-25, 25),
	rotSpeed = NumberRange.new(-70, 70),
	light = 0,
	zOffset = 1,
}
local ROLL_SOOT: FX.Template = table.clone(ROLL)
ROLL_SOOT.texture = SMOKE_TEX
ROLL_SOOT.rotation = NumberRange.new(0, 360)
ROLL_SOOT.zOffset = 0.4

-- The dome's billows: thrown out round the caster, big and slow to clear (the screen is swallowed for seconds).
local DOME: FX.Template = {
	texture = DUST_TEX,
	flip = { grid = 4, mode = ONESHOT },
	life = NumberRange.new(2.6, 3.4),
	speed = NumberRange.new(0.9, 1.1),
	size = FX.curve({ 0, 0.3 }, { 0.3, 0.8 }, { 1, 1.3 }),
	transparency = FX.curve({ 0, 0.45 }, { 0.08, 0.08 }, { 0.7, 0.25 }, { 1, 1 }),
	spread = Vector2.new(10, 10),
	drag = 3,
	accel = Vector3.new(0, 0.5, 0),
	rotation = NumberRange.new(-25, 25),
	rotSpeed = NumberRange.new(-24, 24),
	light = 0,
	zOffset = 0,
}
local DOME_SOOT: FX.Template = table.clone(DOME)
DOME_SOOT.texture = SMOKE_TEX
DOME_SOOT.rotation = NumberRange.new(0, 360)
DOME_SOOT.zOffset = -1.5

-- Smoke lit from inside by embers: the billow tinted HOT_SEQ (glowing orange at birth, cooling to grey-violet).
local HOT: FX.Template = {
	texture = DUST_TEX,
	flip = { grid = 4, mode = ONESHOT },
	life = NumberRange.new(0.9, 1.3),
	speed = NumberRange.new(0.8, 1.15),
	size = FX.curve({ 0, 0.45 }, { 0.2, 0.85 }, { 1, 1.1 }),
	transparency = FX.curve({ 0, 0.55 }, { 0.12, 0.22 }, { 0.6, 0.38 }, { 1, 1 }),
	spread = Vector2.new(30, 30),
	drag = 3,
	accel = Vector3.new(0, 2, 0),
	rotation = NumberRange.new(-25, 25),
	rotSpeed = NumberRange.new(-30, 30),
	light = 0.12,
	brightness = 1.25,
	zOffset = 0.8,
}

-- The heat inside the smoke: a soft additive glow among the billows (the glow sheet).
local HEAT: FX.Template = {
	texture = FX.tex("glow"),
	life = NumberRange.new(0.3, 0.5),
	speed = NumberRange.new(0, 0.4),
	size = FX.curve({ 0, 0.55 }, { 0.3, 1 }, { 1, 0.8 }),
	transparency = FX.curve({ 0, 0.25 }, { 0.5, 0.45 }, { 1, 1 }),
	rotSpeed = NumberRange.new(0),
	light = 1,
	brightness = 2.4,
	zOffset = 1,
}

local HEAT_LOCK: FX.Template = table.clone(HEAT)
HEAT_LOCK.locked = true
HEAT_LOCK.speed = NumberRange.new(0)

-- Lingering smog: big slow billows that hang for seconds (every aftermath).
local SMOG: FX.Template = {
	texture = DUST_TEX,
	flip = { grid = 4, mode = ONESHOT },
	life = NumberRange.new(3.4, 4.6),
	speed = NumberRange.new(0.3, 1.4),
	size = FX.curve({ 0, 0.6 }, { 0.3, 1 }, { 1, 1.25 }),
	transparency = FX.curve({ 0, 0.85 }, { 0.16, 0.3 }, { 0.75, 0.42 }, { 1, 1 }),
	spread = Vector2.new(180, 180),
	accel = Vector3.new(0, 0.35, 0),
	drag = 0.8,
	rotation = NumberRange.new(-25, 25),
	rotSpeed = NumberRange.new(-7, 7),
	light = 0,
	zOffset = -0.5,
}
local SMOG_SOOT: FX.Template = table.clone(SMOG)
SMOG_SOOT.texture = SMOKE_TEX
SMOG_SOOT.rotation = NumberRange.new(0, 360)
SMOG_SOOT.zOffset = -2

-- A low bank (the fog): smog sheets drawn toward the camera so the floor cuts them less (a camera-facing sheet half
-- under the ground shows a hard straight edge), hardly rising.
local BANK: FX.Template = table.clone(SMOG)
BANK.zOffset = 1.6
BANK.accel = Vector3.new(0, 0.15, 0)
BANK.spread = Vector2.new(75, 75) -- (emitted along up: they drift up and out, never down into the floor)
local BANK_SOOT: FX.Template = table.clone(SMOG_SOOT)
BANK_SOOT.zOffset = 0.8
BANK_SOOT.accel = Vector3.new(0, 0.1, 0)
BANK_SOOT.spread = Vector2.new(75, 75)

-- Wisps: small soot curls rising off a smouldering fist, a body, a vent.
local WISP: FX.Template = {
	texture = SMOKE_TEX,
	flip = { grid = 4, mode = ONESHOT },
	life = NumberRange.new(0.8, 1.3),
	speed = NumberRange.new(1, 3),
	size = FX.curve({ 0, 0.6 }, { 1, 1.3 }),
	transparency = FX.curve({ 0, 0.75 }, { 0.25, 0.45 }, { 1, 1 }),
	spread = Vector2.new(25, 25),
	accel = Vector3.new(0, 4, 0),
	drag = 1.5,
	rotation = NumberRange.new(0, 360),
	rotSpeed = NumberRange.new(-40, 40),
	light = 0,
	zOffset = -0.5,
}

-- A soft curl of smoke (the smoke sheet, spinning): the ball of smoke a charging fist gathers.
local CURL: FX.Template = {
	texture = SMOKE_TEX,
	flip = { grid = 4, mode = ONESHOT },
	life = NumberRange.new(0.5, 0.8),
	speed = NumberRange.new(0.5, 1.5),
	size = FX.curve({ 0, 0.5 }, { 0.4, 1 }, { 1, 1.2 }),
	transparency = FX.curve({ 0, 0.7 }, { 0.25, 0.3 }, { 1, 1 }),
	spread = Vector2.new(180, 180),
	drag = 2,
	rotation = NumberRange.new(0, 360),
	rotSpeed = NumberRange.new(-70, 70),
	light = 0,
	zOffset = 0.3,
}
local CURL_SEQ = ColorSequence.new(SMOKE, SOOT)
local TENDRIL_SEQ = ColorSequence.new(DUSK, SOOT) -- darker than the bank, so the claws stand out of it

-- Smoke streaming up (into a raised fist, off a body turning to smoke): thrown up, slowing as it climbs.
local RISE: FX.Template = {
	texture = DUST_TEX,
	flip = { grid = 4, mode = ONESHOT },
	life = NumberRange.new(0.7, 1.0),
	speed = NumberRange.new(0.85, 1.15),
	size = FX.curve({ 0, 0.4 }, { 0.3, 0.9 }, { 1, 1.1 }),
	transparency = FX.curve({ 0, 0.55 }, { 0.15, 0.2 }, { 0.7, 0.4 }, { 1, 1 }),
	spread = Vector2.new(12, 12),
	drag = 1.2,
	rotation = NumberRange.new(-25, 25),
	rotSpeed = NumberRange.new(-40, 40),
	light = 0,
	zOffset = 0,
}

-- Smoke drawn in to a point from round it (the emit's area is the sphere it starts on).
local GATHER: FX.Template = {
	texture = SMOKE_TEX,
	flip = { grid = 4, mode = ONESHOT },
	life = NumberRange.new(0.22, 0.3),
	speed = NumberRange.new(9, 12), -- about the sphere's radius over a life: they meet at the middle
	size = FX.curve({ 0, 0.5 }, { 0.6, 1 }, { 1, 0.4 }),
	transparency = FX.curve({ 0, 0.8 }, { 0.4, 0.35 }, { 1, 0.7 }),
	spread = Vector2.new(0, 0),
	shape = Enum.ParticleEmitterShape.Sphere,
	shapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
	inOut = Enum.ParticleEmitterShapeInOut.Inward,
	rotation = NumberRange.new(0, 360),
	rotSpeed = NumberRange.new(-60, 60),
	light = 0,
	zOffset = 0,
}

-- Trail sheets laid along a swing (an unlocked stream on a carrier following a hand or foot).
local TRAIL: FX.Template = {
	texture = DUST_TEX,
	flip = { grid = 4, mode = ONESHOT },
	life = NumberRange.new(0.45, 0.7),
	speed = NumberRange.new(0.2, 1.2),
	size = FX.curve({ 0, 0.55 }, { 0.3, 1 }, { 1, 1.25 }),
	transparency = FX.curve({ 0, 0.5 }, { 0.15, 0.15 }, { 0.6, 0.4 }, { 1, 1 }),
	spread = Vector2.new(180, 180),
	drag = 2,
	accel = Vector3.new(0, 1, 0),
	rotation = NumberRange.new(-25, 25),
	rotSpeed = NumberRange.new(-25, 25),
	light = 0,
	zOffset = 0.3,
}
-- a tendril's body hangs a little longer than a swing's trail
local TENDRIL: FX.Template = table.clone(TRAIL)
TENDRIL.life = NumberRange.new(0.9, 1.3)
local TRAIL_HOT: FX.Template = table.clone(TRAIL)
TRAIL_HOT.life = NumberRange.new(0.3, 0.45)
TRAIL_HOT.light = 0.3
TRAIL_HOT.brightness = 1.6
TRAIL_HOT.zOffset = 0.6

-- Smoke that holds a shape (the titan's bones, the ride's cloud): locked to its carrier, so it moves with it.
local LOCK_LIT: FX.Template = {
	texture = DUST_TEX,
	flip = { grid = 4, mode = ONESHOT },
	life = NumberRange.new(0.8, 1.2),
	speed = NumberRange.new(0.3, 1.2),
	size = FX.curve({ 0, 0.55 }, { 0.3, 1 }, { 1, 1.15 }),
	transparency = FX.curve({ 0, 0.85 }, { 0.2, 0.15 }, { 0.7, 0.28 }, { 1, 1 }),
	spread = Vector2.new(180, 180),
	drag = 1,
	rotation = NumberRange.new(-25, 25),
	rotSpeed = NumberRange.new(-20, 20),
	light = 0,
	zOffset = 0,
	locked = true,
}
local LOCK_SOOT: FX.Template = table.clone(LOCK_LIT)
LOCK_SOOT.texture = SMOKE_TEX
LOCK_SOOT.rotation = NumberRange.new(0, 360)
LOCK_SOOT.life = NumberRange.new(0.9, 1.3)
LOCK_SOOT.zOffset = -2
local LOCK_HOT: FX.Template = table.clone(LOCK_LIT)
LOCK_HOT.life = NumberRange.new(0.5, 0.8)
LOCK_HOT.light = 0.3
LOCK_HOT.brightness = 1.6
LOCK_HOT.zOffset = 0.6

-- The swirl round the titan's feet and the ride's streak (unlocked: laid along the carrier's path).
local SWIRL: FX.Template = {
	texture = DUST_TEX,
	flip = { grid = 4, mode = ONESHOT },
	life = NumberRange.new(1.2, 1.6),
	speed = NumberRange.new(0.3, 1.2),
	size = FX.curve({ 0, 0.5 }, { 0.25, 0.95 }, { 1, 1.25 }),
	transparency = FX.curve({ 0, 0.6 }, { 0.15, 0.15 }, { 0.65, 0.35 }, { 1, 1 }),
	spread = Vector2.new(180, 180),
	drag = 1,
	accel = Vector3.new(0, 0.8, 0),
	rotation = NumberRange.new(-25, 25),
	rotSpeed = NumberRange.new(-30, 30),
	light = 0,
	zOffset = -0.3,
}
local SWIRL_SOOT: FX.Template = table.clone(SWIRL)
SWIRL_SOOT.texture = SMOKE_TEX
SWIRL_SOOT.rotation = NumberRange.new(0, 360)
SWIRL_SOOT.zOffset = -1.8

-- Roblox drag halves a particle's speed `drag` times a second: the launch speed that carries a sheet `reach` studs
-- before it stops is reach x drag x ln 2 (DRAG_K tunes it to what the review shows).
local DRAG_K = 0.693
local function launch(reach: number, drag: number): number
	return reach * drag * DRAG_K
end

-- ------------------------------------------------------------------ keeping smoke out of the lens

-- Every sheet is placed against this viewer's camera when it is spawned: none within LENS_HARD studs of it, shrinking
-- inside LENS_SOFT, never thrown toward it (a throw that would come close is turned away), and no big sheet on the
-- line from the camera to this viewer's own fighter. (The lead's check of round 4: the titan's crash filled the whole
-- screen with smog for over a second and the caster vanished, a player would lose themselves and the target mid-fight;
-- the Sand owner found the same.) Small sheets get margins in proportion to their size, so the smoke on a fist or a
-- body still shows.
local LENS_HARD = 10
local LENS_SOFT = 14

-- A template's size at birth and at its biggest (times the emit's scale).
local function sizeSpan(t: FX.Template): (number, number)
	local first, peak = 1, 0
	for i, kp in t.size.Keypoints do
		if i == 1 then
			first = kp.Value
		end
		peak = math.max(peak, kp.Value)
	end
	return first, peak
end

-- How far a template's sheets travel (thrown at `speed` x its speed), before their drag stops them.
local function reachOf(t: FX.Template, speed: number?): number
	local v = (speed or 1) * t.speed.Max
	local drag = t.drag or 0
	if drag <= 0 then
		return v * t.life.Max * 0.5
	end
	return v / (drag * DRAG_K)
end

-- The worst scale (0: don't draw) for a sheet of `size` thrown `reach` studs from `at` along `d` (no `d`: it drifts
-- up to `reach` any way), against the lens and (with `sight`) the line to this viewer's own fighter.
local function lensScale(
	cp: Vector3,
	at: Vector3,
	t: FX.Template,
	size: number,
	d: Vector3?,
	reach: number,
	sight: boolean
): number
	local f0, fpk = sizeSpan(t)
	local stop = at + (if d then d * reach else Vector3.zero)
	local drift = if d then 0 else reach
	local scale = 1
	for i = 0, 3 do
		local f = i / 3
		local q = at:Lerp(stop, f)
		local sz = size * (f0 + (fpk - f0) * f)
		local dist = (q - cp).Magnitude - drift
		local hard = math.min(LENS_HARD, 2 + sz * 1.2)
		local soft = math.max(hard + 2, math.min(LENS_SOFT, 4 + sz * 1.6), 4 + sz * 1.6 * 0.9)
		if dist < hard then
			return 0
		elseif dist < soft then
			scale = math.min(scale, 0.35 + 0.65 * (dist - hard) / math.max(soft - hard, 1e-3))
		end
	end
	if sight and size * fpk >= 3 then
		local me = Players.LocalPlayer and Players.LocalPlayer.Character
		local torso = if me then me:FindFirstChild("UpperTorso") else nil
		if torso and torso:IsA("BasePart") then
			local seg = torso.Position - cp
			local len = seg.Magnitude
			if len > 1e-3 then
				local u = seg / len
				for i = 0, 2 do
					local q = at:Lerp(stop, i / 2)
					local k = (q - cp):Dot(u)
					if k > 0 and k < len + 0.5 then
						local sz = size * (f0 + (fpk - f0) * i / 2)
						if ((q - cp) - u * k).Magnitude < sz * 0.4 + 1 then
							return 0 -- (it would hide this viewer's own fighter)
						end
					end
				end
			end
		end
	end
	return scale
end

-- A sheet's scale against this viewer's camera (0: don't draw it) and the way to throw it: a throw that would bring it
-- close to the lens is turned away from the camera first.
local function lensFit(
	at: Vector3,
	t: FX.Template,
	size: number,
	dir: Vector3?,
	reach: number,
	sight: boolean
): (number, Vector3?)
	local cam = workspace.CurrentCamera
	if not cam then
		return 1, dir
	end
	local cp = cam.CFrame.Position
	local k = lensScale(cp, at, t, size, dir, reach, sight)
	if k >= 1 or not dir then
		return k, dir
	end
	local toCam = cp - at
	local dist = toCam.Magnitude
	if dist < 1e-3 then
		return k, dir
	end
	local u = toCam / dist
	local along = dir:Dot(u)
	if along <= -0.2 then
		return k, dir
	end
	local away = dir - u * (along + 0.35)
	if away.Magnitude < 0.05 then
		return k, dir
	end
	away = away.Unit
	local k2 = lensScale(cp, at, t, size, away, reach, sight)
	if k2 > k then
		return k2, away
	end
	return k, dir
end

local BODY = {
	"Head",
	"UpperTorso",
	"LowerTorso",
	"LeftUpperArm",
	"LeftLowerArm",
	"LeftHand",
	"RightUpperArm",
	"RightLowerArm",
	"RightHand",
	"LeftUpperLeg",
	"LeftLowerLeg",
	"RightUpperLeg",
	"RightLowerLeg",
}

-- ------------------------------------------------------------------ plumbing

local function oops(where: string, err: any)
	warn(`[Smoke] {where}: {err}`)
end

local function rnd(a: number, b: number): number
	return a + (b - a) * math.random()
end

-- fn at `t` seconds into the cast (ArtKit.cue: drawn as the caster's, late casts skip what is long over), guarded.
local function at(c: Ctx, t: number, fn: () -> ())
	ArtKit.cue(c, t, function()
		local ok, err = pcall(fn :: any)
		if not ok then
			oops("cue", err)
		end
	end)
end

-- fn after `dt` seconds of effect time from now (keeps FX.others), guarded.
local function later(dt: number, fn: () -> ())
	FX.after(dt, function()
		local ok, err = pcall(fn :: any)
		if not ok then
			oops("later", err)
		end
	end)
end

-- A long piece that starts at `t` and lasts `len`: a late cast (someone else's) joins it part-way through instead of
-- dropping it; fn(skip) gets how far in it starts.
local function join(c: Ctx, t: number, len: number, fn: (skip: number) -> ())
	local skip = c.late - t
	if skip >= len then
		return
	end
	if skip <= 0 then
		at(c, t, function()
			fn(0)
		end)
		return
	end
	local others = not c.mine
	FX.after(0, function()
		local prev = FX.others
		FX.others = others
		local ok, err = pcall(fn :: any, skip)
		FX.others = prev
		if not ok then
			oops("join", err)
		end
	end)
end

-- A per-frame ticker drawn as the caster's (ArtKit.tickAs), guarded: an error stops it, never the effect loop.
local function run(c: Ctx, life: number, fn: (e: number) -> ()): FX.TickHandle
	local dead = false
	return ArtKit.tickAs(c, life, function(e)
		if dead then
			return
		end
		local ok, err = pcall(fn :: any, e)
		if not ok then
			dead = true
			oops("ticker", err)
		end
	end)
end

-- fn(e) about every `step` seconds of effect time for `life` (less often on low graphics).
local function every(c: Ctx, life: number, step: number, fn: (e: number) -> ()): FX.TickHandle
	local nextAt = 0
	return run(c, life, function(e)
		if e < nextAt then
			return
		end
		nextAt = e + step / math.max(FX.quality(), 0.35)
		fn(e)
	end)
end

-- Transparency for a piece driven by hand (someone else's effects fade by their opacity setting).
local function vis(t: number): number
	local o = FX.settings.otherOpacity
	if FX.others and o < 1 then
		return t + (1 - t) * (1 - o)
	end
	return t
end

-- A held piece: drawn with constant looks, then driven every frame by a ticker (meshes step before tickers, so what
-- the ticker writes is what's drawn). Give it a little more life than its ticker and release it when done.
local function hold(
	name: string,
	cf: CFrame,
	size: Vector3,
	color: Color3,
	t: number,
	life: number
): Handle
	return FX.mesh(name, { cf = cf, size = size, color = color, t = t, toT = t, life = life })
end

local function put(h: Handle, cf: CFrame, size: Vector3, color: Color3?, t: number?)
	local p = h.part
	p.CFrame = cf
	p.Size = size
	if color then
		p.Color = color
	end
	if t then
		p.Transparency = vis(t)
	end
end

-- An invisible anchored part that streams ride on (destroyed after `seconds`: give it the streams' life plus their
-- sheets' longest life, or their smoke vanishes with it).
local function carrier(cf: CFrame, size: Vector3, seconds: number): Part
	local p = Instance.new("Part")
	p.Name = "EB_SmokeCarrier"
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Transparency = 1
	p.Size = size
	p.CFrame = cf
	p.Parent = FX.folder()
	later(seconds, function()
		p:Destroy()
	end)
	return p
end

-- A stream of sheets from a carrier (anywhere in its box), `size` studs, `rate` a second (thinned with distance and
-- quality), for `seconds`: an emitter pumped with Emit on effect time. A ParticleEmitter's own Rate emits nothing
-- under the review's slowed TimeScale (round 1: the titan's body, the tendrils and every trail never appeared), and
-- pumped it also holds in hitstop like everything else. Set .rate to change it on the fly; stop() ends it early.
type Pump = { rate: number, stop: () -> () }

local function stream(
	c: Ctx,
	part: BasePart,
	t: FX.Template,
	rate: number,
	color: Color3 | ColorSequence,
	size: number,
	seconds: number
): Pump?
	local d = FX.detail(part.Position, c.mine)
	if d <= 0 then
		return nil
	end
	local s = FX.stream(part, t, 0, color, nil)
	s.emitter.Size = FX.scaledSeq(t.size, size)
	local k = d * FX.quality()
	local acc = 0.999 -- (the first sheet comes at once)
	local last = 0
	local dead = false
	local pump: Pump = { rate = rate, stop = function() end }
	pump.stop = function()
		if not dead then
			dead = true
			s.stop()
		end
	end
	run(c, seconds + 0.05, function(e)
		if dead then
			return
		end
		if e >= seconds then
			pump.stop()
			return
		end
		acc += pump.rate * k * math.max(0, e - last)
		last = e
		if acc >= 1 then
			local n = math.floor(acc)
			acc -= n
			if lensFit(part.Position, t, size, nil, 0, false) >= 0.5 then
				s.emitter:Emit(math.min(n, 8))
			end
		end
	end)
	later(seconds + 0.15, pump.stop)
	return pump
end

local function stopAll(list: { Pump })
	for _, s in list do
		s.stop()
	end
end

local function fakeCtx(model: Model, mine: boolean, p: Vector3): Ctx
	return {
		model = model,
		spec = {} :: any,
		dir = Vector3.zero,
		point = p,
		late = 0,
		mine = mine,
		pal = PAL,
	}
end

-- A flat direction's two sides: the right and the up of a frame whose forward is `axis`.
local function sides(axis: Vector3): (Vector3, Vector3)
	local side = axis:Cross(UP)
	if side.Magnitude < 0.05 then
		side = axis:Cross(Vector3.xAxis)
	end
	side = side.Unit
	return side, side:Cross(axis).Unit
end

-- How many points a ring of sheets gets (fewer far away and on low graphics; at least `min`).
local function ringN(c: Ctx, n: number, p: Vector3, min: number?): number
	return math.max(min or 6, ArtKit.n(c, n, p, min or 6))
end

-- ------------------------------------------------------------------ building blocks

-- `n` sheets of `tpl` at `p` (one rig), `size` studs; thrown along `dir` at `speed` when given (or drifting `speed`
-- every way); placed against this viewer's camera (lensFit).
local function emit(
	c: Ctx,
	p: Vector3,
	tpl: FX.Template,
	n: number,
	color: Color3 | ColorSequence,
	size: number,
	dir: Vector3?,
	speed: number?
)
	local count = ArtKit.n(c, n, p, 1)
	if count <= 0 then
		return
	end
	local k, d = lensFit(p, tpl, size, dir, reachOf(tpl, speed), true)
	if k <= 0 then
		return
	end
	FX.emit(
		if d then ArtKit.along(p, d) else CFrame.new(p),
		tpl,
		{ count = count, color = color, scale = size * k, speed = speed }
	)
end

-- `n` sheets spread through a box (one rig).
local function emitBox(
	c: Ctx,
	cf: CFrame,
	area: Vector3,
	tpl: FX.Template,
	n: number,
	color: Color3 | ColorSequence,
	size: number
)
	local count = ArtKit.n(c, n, cf.Position, 1)
	if count <= 0 then
		return
	end
	local k = lensFit(cf.Position, tpl, size, nil, area.Magnitude * 0.5, false)
	if k <= 0 then
		return
	end
	FX.emit(cf, tpl, { area = area, count = count, color = color, scale = size * k })
end

-- Smoke drawn in to `p` from a sphere `r` round it.
local function gather(c: Ctx, p: Vector3, r: number, n: number, size: number)
	local count = ArtKit.n(c, n, p, 1)
	if count <= 0 then
		return
	end
	FX.emit(
		CFrame.new(p),
		GATHER,
		{ area = Vector3.one * r * 2, count = count, color = SOOT, scale = size }
	)
end

-- An ember: a Neon spark, hot yellow cooling to a dying red, flickering as it drifts and rises.
local function ember(p: Vector3, vel: Vector3, size: number, life: number, minor: boolean?)
	VolumeFX.puff({
		at = p,
		vel = vel,
		size = size,
		toSize = size * 0.25,
		life = life,
		colors = { EYE, EMBER, COAL },
		alpha = { 0, 0.08, 1 },
		rise = 3,
		drag = 1.3,
		flicker = 0.4,
		minor = minor ~= false,
	})
end

-- A spray of embers out of `p` (`up` biases them upward), `speed` studs/s at most.
local function embers(
	c: Ctx,
	p: Vector3,
	n: number,
	speed: number,
	up: number?,
	size: number?,
	minor: boolean?
)
	if not ArtKit.seen(c, p) then
		return
	end
	for _ = 1, ArtKit.n(c, n, p, 1) do
		local d = VolumeFX.dir(up or 0.4)
		ember(
			p + d * 0.5,
			d * speed * rnd(0.45, 1),
			(size or 0.42) * rnd(0.7, 1.25),
			rnd(0.6, 1.3),
			minor
		)
	end
end

-- A ring of embers racing out flat along the ground: the burning edge riding a rolling front.
local function emberRing(c: Ctx, g: Ground, r0: number, n: number, speed: number, size: number?)
	if not ArtKit.seen(c, g.pos) then
		return
	end
	local count = ArtKit.n(c, n, g.pos, 4)
	for i = 1, count do
		local a = (i + math.random() * 0.5) / count * TAU
		local d = Vector3.new(math.cos(a), 0, math.sin(a))
		ember(
			g.pos + d * r0 + UP * rnd(0.5, 1.4),
			d * speed * rnd(0.75, 1.1) + UP * rnd(1, 4),
			(size or 0.5) * rnd(0.8, 1.2),
			rnd(0.7, 1.1),
			false
		)
	end
end

-- An ember heart glowing in smoke: a hot smooth Neon ball in a softer shell (half see-through, so smoke laid over it
-- veils it and the bloom spills through). Follows `follow` when given (cf is then an offset).
local function heart(p: Vector3, size: number, toSize: number, life: number, follow: BasePart?)
	local cf = if follow then CFrame.new() else CFrame.new(p)
	FX.mesh("ball", {
		cf = cf,
		size = Vector3.one * size * 0.5,
		toSize = Vector3.one * toSize * 0.5,
		color = EMBER_HOT,
		toColor = EMBER,
		t = 0.1,
		toT = 1,
		fadeAt = 0.82,
		life = life,
		ease = "linear",
		follow = follow,
	})
	FX.mesh("ball", {
		cf = cf,
		size = Vector3.one * size,
		toSize = Vector3.one * toSize,
		color = EMBER,
		toColor = COAL,
		t = 0.6,
		toT = 1,
		fadeAt = 0.75,
		life = life,
		ease = "linear",
		follow = follow,
	})
end

-- A blast's core: an ember-white flash swallowed by its own glow in a few frames, the heat glowing through the smoke,
-- and (big ones) a light thrown on the ground.
local function flash(c: Ctx, p: Vector3, size: number, life: number?, light: boolean?)
	if not ArtKit.seen(c, p) then
		return
	end
	local l = life or 0.16
	FX.mesh("ball", {
		cf = CFrame.new(p),
		size = Vector3.one * size * 0.3,
		toSize = Vector3.one * size * 0.85,
		color = FLASH,
		toColor = EMBER_HOT,
		t = 0,
		toT = 1,
		fadeAt = 0.3,
		life = l,
		ease = "expo",
	})
	FX.mesh("ball", {
		cf = CFrame.new(p),
		size = Vector3.one * size * 0.5,
		toSize = Vector3.one * size * 1.3,
		color = EMBER,
		toColor = COAL,
		t = 0.5,
		toT = 1,
		life = l * 1.6,
		ease = "out",
	})
	emit(c, p, HEAT, 2, RAW_EMBER, size * 1.7)
	if light then
		ArtKit.light(p, RAW_EMBER, size * 4, 4, l * 3)
	end
end

-- Soot left on the ground (the scorch sheet tinted violet-black), spreading fast then slowly, fading at the end.
local function sootMark(g: Ground, r: number, life: number)
	FX.mesh("decal", {
		tex = "scorch",
		cf = FX.onGround(g, rnd(0, TAU)) + g.normal * 0.03,
		size = Vector3.new(r * 0.8, 0.05, r * 0.8),
		toSize = Vector3.new(r * 2.3, 0.05, r * 2.3),
		color = SCORCH,
		t = 0.12,
		toT = 1,
		fadeAt = 0.7,
		life = life,
		sizeEase = "expo",
	})
end

-- Embers glowing in the ground: little Neon coals that flicker down to red and go out.
local function coals(c: Ctx, g: Ground, r: number, n: number, life: number, rim: boolean?)
	if not ArtKit.seen(c, g.pos) then
		return
	end
	for _ = 1, ArtKit.n(c, n, g.pos, 2) do
		local p = if rim
			then ArtKit.onCircle(g.pos, r * rnd(0.8, 1.05), rnd(0, TAU))
			else ArtKit.inDisc(g.pos, r)
		local s = rnd(0.3, 0.6)
		FX.mesh("ball", {
			cf = CFrame.new(p + g.normal * 0.1),
			size = Vector3.new(s, s * 0.45, s),
			toSize = Vector3.new(s * 0.45, s * 0.2, s * 0.45),
			color = EYE,
			toColor = COAL,
			t = 0.05,
			toT = 1,
			fadeAt = 0.6,
			life = life * rnd(0.6, 1.1),
			ease = "linear",
		})
	end
end

-- A rolling front: billows thrown out low round `g` from r0, rolling over as they go and hanging where they stop
-- (about r1), lit ones and soot ones by turns. Each billow rides 0.42 of its biggest size off the ground (a sheet
-- the floor cuts shows a hard straight edge) and never drifts down; a billow whose roll would bring it near this
-- viewer's lens stops short of it (or isn't drawn), and with `avoid` the front leaves out the side facing that way
-- (`avoidDot`: how wide a gap; the titan's smog rolls out round the far side of the target, never back over the
-- caster).
local function roll(
	c: Ctx,
	g: Ground,
	r0: number,
	r1: number,
	size: number,
	n: number?,
	color: (Color3 | ColorSequence)?,
	avoid: Vector3?,
	avoidDot: number?
)
	if not ArtKit.seen(c, g.pos) then
		return
	end
	local count = ringN(c, n or 16, g.pos)
	local drag = ROLL.drag or 3
	local _, peak = sizeSpan(ROLL)
	local gap = avoidDot or 0.3
	for i = 1, count do
		local a = (i + math.random() * 0.4) / count * TAU
		local d = Vector3.new(math.cos(a), 0, math.sin(a))
		if avoid and d:Dot(avoid) > gap then
			continue
		end
		local soot = i % 3 == 0
		local tpl = if soot then ROLL_SOOT else ROLL
		local sz = size * rnd(0.85, 1.2) * (if soot then 1.15 else 1)
		local p = g.pos + d * r0 + UP * (0.42 * sz * peak)
		local dir = (d + UP * 0.06).Unit
		local reach = r1 - r0
		local k = 0
		for _ = 1, 4 do
			k = lensFit(p, tpl, sz, dir, reach, true)
			if k > 0 or reach <= 1 then
				break
			end
			reach *= 0.6
		end
		if k > 0 then
			FX.emit(ArtKit.along(p, dir), tpl, {
				count = if soot then 1 else 2,
				color = if soot then SOOT else (color or LIT_SEQ),
				scale = sz * k,
				speed = launch(reach, drag) * rnd(0.9, 1.1),
			})
		end
	end
end

export type VortexOpts = {
	at: Vector3, -- the centre at launch
	axis: Vector3, -- the way it rolls
	r0: number, -- its radius at launch
	r1: number, -- its radius once it has stopped
	travel: number, -- how far it rolls (studs)
	size: number, -- the sheets' size
	n: number?, -- points round it
	torus: boolean?, -- an ember ring burning inside it
}

-- A smoke ring: sheets launched round a circle, each along the axis and out from the middle, so the ring rolls
-- `travel` studs and opens from r0 to r1 as it drags to a stop and hangs; an ember ring burns inside it for a
-- moment (the kit's thin torus, orange cooling to a dying red).
local function vortex(c: Ctx, o: VortexOpts)
	if not ArtKit.seen(c, o.at) then
		return
	end
	local axis = o.axis.Unit
	local s1, s2 = sides(axis)
	local count = ringN(c, o.n or 14, o.at)
	local drag = RING.drag or 4.5
	local vf = launch(o.travel, drag)
	local vr = launch(o.r1 - o.r0, drag)
	for i = 1, count do
		local a = (i + math.random() * 0.25) / count * TAU
		local radial = s1 * math.cos(a) + s2 * math.sin(a)
		local v = axis * vf + radial * vr
		local soot = i % 4 == 0
		local tpl = if soot then RING_SOOT else RING
		local sz = o.size * rnd(0.85, 1.15) * (if soot then 1.15 else 1)
		local start = o.at + radial * o.r0
		local k, d = lensFit(start, tpl, sz, v.Unit, reachOf(tpl, v.Magnitude), true)
		if k > 0 and d then
			FX.emit(ArtKit.along(start, d), tpl, {
				count = 1,
				color = if soot then SOOT else LIT_SEQ,
				scale = sz * k,
				speed = v.Magnitude,
			})
		end
	end
	if o.torus and ArtKit.has("ak_torus") then
		local e0 = math.max(0.5, o.r0 - 0.3 * o.size)
		local e1 = math.max(e0 + 0.5, o.r1 - 0.42 * o.size)
		FX.mesh("ak_torus", {
			cf = ArtKit.along(o.at, axis),
			toCF = ArtKit.along(o.at + axis * o.travel * 0.85, axis),
			size = Vector3.new(e0 * 2, 0.6, e0 * 2),
			toSize = Vector3.new(e1 * 2, 0.45, e1 * 2),
			color = EYE,
			toColor = EMBER,
			t = 0.02,
			toT = 1,
			fadeAt = 0.5,
			life = 0.62,
			ease = "out",
		})
	end
end

-- A cough: a puff of smoke spat up out of a bank or a body, embers spat with it, a little ring puffing out round it.
local function cough(c: Ctx, p: Vector3, s: number, dir: Vector3?)
	if not ArtKit.seen(c, p) then
		return
	end
	local d = dir or UP
	emit(c, p, BLAST, 3, LIT_SEQ, 4.2 * s, d, launch(5 * s, BLAST.drag or 3.5))
	emit(c, p, BLAST_SOOT, 2, SOOT, 4.8 * s, d, launch(4 * s, BLAST.drag or 3.5))
	emit(c, p, HOT, 1, HOT_SEQ, 3.2 * s, d, launch(3 * s, 3))
	emit(c, p, HEAT, 1, RAW_EMBER, 4 * s)
	embers(c, p + d * 0.8, math.floor(6 * s), 14 * s, 0.7)
	roll(c, FX.ground(p + UP * 2), 0.8, 4.5 * s, 2.6 * s, 8)
end

-- The ground breathing smoke where something is about to happen: soot curls rising out of it at random points.
local function seep(c: Ctx, p: Vector3, r: number, life: number, step: number, size: number)
	every(c, life, step, function()
		emit(c, ArtKit.inDisc(p, r) + UP * (0.5 * size), WISP, 1, SOOT, size * rnd(0.8, 1.2))
	end)
end

-- A smoke trail following a body part for `seconds`: a stream of billows laid along its path (an ember-lit core when
-- `hot`), embers shed off it.
local function trail(
	c: Ctx,
	partName: string,
	seconds: number,
	size: number,
	rate: number,
	hot: boolean?
)
	local part = ArtKit.part(c, partName)
	if not part or not ArtKit.seen(c, part.Position) then
		return
	end
	local p = carrier(part.CFrame, Vector3.one * 0.6, seconds + 1)
	stream(c, p, TRAIL, rate, LIT_SEQ, size, seconds)
	if hot then
		stream(c, p, TRAIL_HOT, rate * 0.4, HOT_SEQ, size * 0.75, seconds)
	end
	local nextEmber = 0
	run(c, seconds + 0.05, function(e)
		local q = ArtKit.part(c, partName)
		if q then
			p.CFrame = CFrame.new(q.Position)
		end
		if e >= nextEmber then
			nextEmber = e + 0.035 / math.max(FX.quality(), 0.35)
			ember(p.Position, VolumeFX.dir(0.3) * 3, rnd(0.25, 0.4), rnd(0.35, 0.6))
		end
	end)
end

-- Wisps rising off a part for `life` (a fist smouldering after its blow).
local function smoulder(c: Ctx, partName: string, life: number, size: number)
	every(c, life, 0.06, function(e)
		local part = ArtKit.part(c, partName)
		if part then
			emit(
				c,
				part.Position + VolumeFX.dir() * 0.3,
				WISP,
				1,
				SOOT,
				size * (1 - 0.4 * e / life)
			)
		end
	end)
end

-- A Highlight over a body: the soot (or the haze of turning to smoke) fading off it.
local function overBody(c: Ctx, model: Model, color: Color3, t0: number, life: number)
	local h = Instance.new("Highlight")
	h.FillColor = color
	h.OutlineColor = color:Lerp(Color3.new(1, 1, 1), 0.25)
	h.FillTransparency = vis(t0)
	h.OutlineTransparency = vis(math.min(1, t0 + 0.2))
	h.DepthMode = Enum.HighlightDepthMode.Occluded
	h.Adornee = model
	h.Parent = FX.folder()
	local gone = false
	local function finish()
		if not gone then
			gone = true
			h:Destroy()
		end
	end
	run(c, life + 0.1, function(e)
		if gone then
			return
		end
		local k = math.clamp(e / life, 0, 1)
		h.FillTransparency = vis(t0 + (1 - t0) * k)
		h.OutlineTransparency = vis(math.min(1, t0 + 0.2 + (0.8 - t0) * k))
		if k >= 1 then
			finish()
		end
	end)
	later(life + 0.3, finish)
end

-- A dense ball of smoke gathering on a hand from now until `untilT` (cast time), an ember heart growing in it.
local function fistCharge(c: Ctx, partName: string, from: number, untilT: number, s: number)
	local len = untilT - from
	if len <= 0.02 then
		return
	end
	local part = ArtKit.part(c, partName)
	if not part or not ArtKit.seen(c, part.Position) then
		return
	end
	heart(part.Position, 0.7 * s, 1.5 * s, len + 0.15, part)
	every(c, len, 0.03, function(e)
		local q = ArtKit.part(c, partName)
		if not q then
			return
		end
		local k = e / len
		local p = q.Position
		emit(c, p, CURL, 1, CURL_SEQ, (1.8 + 1.6 * k) * s)
		if math.random() < 0.45 then
			gather(c, p, 2.6 * s, 2, 1.6 * s)
		end
		if math.random() < 0.18 then
			emit(c, p, HEAT, 1, RAW_EMBER, (1.3 + 1.3 * k) * math.min(s, 1))
		end
		if math.random() < 0.4 then
			ember(p + VolumeFX.dir() * 0.5 * s, VolumeFX.dir(0.5) * 4, 0.3, 0.5)
		end
	end)
end

-- ------------------------------------------------------------------ Z: Smoke Fist

-- A smoke-cannon blast from `mouth` along `axis`: a flash swallowed by smoke, a smoke ring rolling out with an ember
-- ring burning inside it, a billowing plume rolling out behind it, embers.
local function cannon(c: Ctx, mouth: Vector3, axis: Vector3, s: number)
	if not ArtKit.seen(c, mouth) then
		return
	end
	local s1 = sides(axis)
	flash(c, mouth, 2.4 * s, 0.12, true)
	emit(c, mouth, BLAST, 2, LIT_SEQ, 3 * s, axis, launch(2 * s, 3.5))
	emit(c, mouth, BLAST_SOOT, 1, SOOT, 3.4 * s, axis, launch(1.6 * s, 3.5))
	-- the ring: wide (from the camera behind a narrower one hid behind the caster's own body), climbing a little as
	-- it rolls so it frames the head
	vortex(c, {
		at = mouth + axis * 0.8,
		axis = (axis + UP * 0.12).Unit,
		r0 = 1.8 * s,
		r1 = 6.4 * s,
		travel = 17 * s,
		size = 3.1 * s,
		n = 22,
		torus = true,
	})
	-- the plume: two billows rolling out to each side behind the ring (framing it, never filling it)
	for k = 1, 2 do
		later(0.06 + 0.05 * k, function()
			local p = mouth + axis * (3.2 * k * s)
			for j = 1, 2 do
				local side = if j == 1 then 1 else -1
				local out = (s1 * side + UP * rnd(0.2, 0.5) + axis * 0.15).Unit
				local soot = j == 2 and k == 2
				emit(
					c,
					p,
					if soot then BLAST_SOOT else BLAST,
					1,
					if soot then SOOT else LIT_SEQ,
					(3.6 + 0.8 * k) * s,
					out,
					launch(rnd(3.5, 5) * s, 3.5)
				)
			end
		end)
	end
	for _ = 1, ArtKit.n(c, math.floor(10 * s), mouth, 3) do
		local d = (axis + VolumeFX.dir() * 0.45).Unit
		ember(mouth, d * rnd(16, 28), rnd(0.32, 0.5), rnd(0.5, 0.9))
	end
end

-- The far end of the second blast (the move's biggest piece): smoke bursting out every way and up in a column, a
-- rolling front with embers riding it, soot and coals left on the ground, smoke smouldering up off it for seconds.
local function fistEnd(c: Ctx, p: Vector3)
	if not ArtKit.seen(c, p) then
		return
	end
	local g = FX.ground(p + UP * 2)
	flash(c, p, 6, 0.2, true)
	emit(c, p, BURST_UP, 10, LIT_SEQ, 6.5, UP, launch(6.5, 3.5))
	emit(c, p, BURST_UP_SOOT, 6, SOOT, 7.2, UP, launch(6, 3.5))
	emit(c, p, HOT, 3, HOT_SEQ, 5, UP, launch(5, 3))
	emit(c, p + UP, BLAST, 4, LIT_SEQ, 6.5, UP, launch(9, 3.5))
	emit(c, p + UP, BLAST_SOOT, 2, SOOT, 7, UP, launch(8, 3.5))
	roll(c, g, 1, 11, 5, 16)
	emberRing(c, g, 1, 18, 18, 0.45)
	embers(c, p, 20, 28, 0.35)
	sootMark(g, 7, 3.8)
	coals(c, g, 6, 10, 2.8)
	every(c, 2.4, 0.15, function(e)
		local k = 1 - e / 2.4
		emit(
			c,
			g.pos + UP * 1.4 + Vector3.new(rnd(-1.8, 1.8), 0, rnd(-1.8, 1.8)),
			RISE,
			1,
			LIT_SEQ,
			4 * k + 2,
			UP,
			rnd(4, 7)
		)
		if math.random() < 0.4 then
			emit(c, g.pos + UP, WISP, 1, SOOT, 3.2)
		end
	end)
end

local function smokeFist(c: Ctx)
	local spec = c.spec
	local times = ArtKit.pulses(spec)
	local t1 = times[1] or spec.hitAt
	local t2 = times[2] or (t1 + 0.1)
	local reach = if spec.range > 0 then spec.range else 10
	ArtKit.charge(c, { color = RAW_HAZE, seconds = t1, strength = 0.55 })
	-- anticipation: the left fist, cocked out wide, gathers a ball of smoke round an ember heart; smoke seeps up round
	-- the feet
	at(c, 0, function()
		local r = ArtKit.root(c)
		if not r or not ArtKit.seen(c, r.Position) then
			return
		end
		fistCharge(c, "LeftHand", 0, t1, 1)
		local g = ArtKit.ground(c, r.Position)
		for i = 1, 7 do
			emit(c, ArtKit.onCircle(g.pos, 2.2, i / 7 * TAU) + UP * 0.4, WISP, 1, SOOT, 2)
		end
		coals(c, g, 2.4, 6, t2 + 0.5, true)
	end)
	-- the haymaker draws a smoke arc across the front, from out wide left to past the right shoulder
	at(c, 0.14, function()
		trail(c, "LeftHand", t2 - 0.14 + 0.12, 2.8, 80, true)
	end)
	-- blast one: the fist crosses the front
	at(c, t1, function()
		local r = ArtKit.root(c)
		if not r then
			return
		end
		local fwd = ArtKit.basis(c)
		local mouth = ArtKit.hand(c, "LeftHand") + fwd * 1.4
		cannon(c, mouth, fwd, 1)
		ArtKit.punch(c, mouth, "skill", RAW_EMBER)
	end)
	-- blast two, bigger: from past the right shoulder down the line, bursting at the far end
	at(c, t2, function()
		local r = ArtKit.root(c)
		if not r then
			return
		end
		local fwd = ArtKit.basis(c)
		local mouth = ArtKit.hand(c, "LeftHand") + fwd * 1.2
		local far = r.Position + fwd * (reach + 3.5) + UP * 1.2
		cannon(c, mouth, (far - mouth).Unit, 1.35)
		later(0.1, function()
			fistEnd(c, far)
		end)
		ArtKit.punch(c, far, "heavy", RAW_EMBER)
		smoulder(c, "LeftHand", 1.3, 1.8)
		-- the haymaker's follow-through sprays a fan of smoke across the front to the right (a sideways sweep reads
		-- from behind, where smoke thrown straight ahead hides behind the body)
		local side = fwd:Cross(UP)
		for k = 0, 6 do
			local a = math.rad(-15 + 18 * k)
			local d = (fwd * math.cos(a) + side * math.sin(a) + UP * 0.12).Unit
			local soot = k % 3 == 2
			emit(
				c,
				mouth,
				if soot then BLAST_SOOT else BLAST,
				1,
				if soot then SOOT else LIT_SEQ,
				rnd(4.2, 5.2),
				d,
				launch(rnd(6.5, 8.5), 3.5)
			)
		end
		-- the plume hangs along the line, thinning
		later(0.15, function()
			local right = fwd:Cross(UP)
			for k = 1, 5 do
				local p = r.Position
					+ fwd * (4 + 2.2 * k)
					+ right * (if k % 2 == 0 then 3.5 else -3.5)
					+ UP * rnd(0.8, 2.2)
				emit(c, p, SMOG, 1, LIT_SEQ, 6.5)
				if k % 2 == 1 then
					emit(c, p, SMOG_SOOT, 1, SOOT, 7)
				end
			end
		end)
	end)
end

-- ------------------------------------------------------------------ X: Smoke Screen

-- The dome's layers: elevation (degrees), points round, how far out as a share of the radius, sheet size.
local DOME_LAYERS = {
	{ el = 4, n = 18, reach = 1.05, size = 7.5 },
	{ el = 24, n = 14, reach = 1.0, size = 9 },
	{ el = 48, n = 10, reach = 0.9, size = 10 },
	{ el = 74, n = 5, reach = 0.78, size = 11 },
}

local function smokeScreen(c: Ctx)
	local spec = c.spec
	local hitT = spec.hitAt
	local R = if spec.radius > 0 then spec.radius else 14
	ArtKit.charge(c, { color = RAW_HAZE, seconds = hitT, strength = 0.65 })
	-- anticipation: smoke pours out of the ground and coils up round the crouching body in two arms; coals ignite in
	-- a ring round the feet
	at(c, 0, function()
		local r = ArtKit.root(c)
		if not r or not ArtKit.seen(c, r.Position) then
			return
		end
		local g = ArtKit.ground(c, r.Position)
		local a0 = rnd(0, TAU)
		coals(c, g, 2.8, 12, hitT + 0.6, true)
		every(c, hitT, 0.025, function(e)
			local k = e / hitT
			for arm = 0, 1 do
				local a = a0 + e * 15 + arm * math.pi
				local rr = 2.5 - 0.9 * k
				local h = 0.3 + 5 * ((e * 2.6 + arm * 0.5) % 1)
				local p = g.pos + Vector3.new(math.cos(a) * rr, h, math.sin(a) * rr)
				local tangent = Vector3.new(-math.sin(a), 0.4, math.cos(a))
				if arm == 0 then
					emit(c, p, RISE, 1, LIT_SEQ, 2.4 + 1.2 * k, tangent, 4)
				else
					emit(c, p, CURL, 1, CURL_SEQ, 2.8 + 1.4 * k, tangent, 3)
				end
				if math.random() < 0.5 then
					ember(p, tangent * 7, 0.34, 0.5)
				end
				if math.random() < 0.15 then
					emit(c, p, HEAT, 1, RAW_EMBER, 2.5 + 2 * k)
				end
			end
			if math.random() < 0.5 then
				gather(c, ArtKit.chest(c), 3, 2, 2)
			end
		end)
	end)
	-- release: the burst blows the dome out
	at(c, hitT, function()
		local r = ArtKit.root(c)
		if not r or not ArtKit.seen(c, r.Position) then
			return
		end
		local g = ArtKit.ground(c, r.Position)
		local chest = ArtKit.chest(c)
		flash(c, chest, 4.5, 0.18, true)
		emberRing(c, g, 1, 30, 32, 0.5)
		embers(c, chest, 14, 26, 0.6)
		-- this client's camera inside the dome: the side toward it stays low and thin (a wave rolling under the lens),
		-- so the viewer sees the dome round the caster instead of a grey screen
		local cam = workspace.CurrentCamera
		local camDir: Vector3? = nil
		if cam then
			local d = cam.CFrame.Position - r.Position
			if Vector3.new(d.X, 0, d.Z).Magnitude < R + 8 then
				camDir = ArtKit.flat(d)
			end
		end
		for li, L in DOME_LAYERS do
			local count = ringN(c, L.n, r.Position, 4)
			local el = math.rad(L.el)
			local v = launch(R * L.reach, DOME.drag or 3)
			for i = 1, count do
				local a = (i + math.random() * 0.4) / count * TAU + li * 0.4
				local flatD = Vector3.new(math.cos(a), 0, math.sin(a))
				local near = camDir ~= nil and flatD:Dot(camDir :: Vector3) > 0.3
				if not near then
					local d = (flatD * math.cos(el) + UP * math.sin(el)).Unit
					local p = chest + d * 1.6
					local size = L.size * rnd(0.85, 1.15)
					emit(c, p, DOME, 2, LIT_SEQ, size, d, v * rnd(0.9, 1.08))
					if (i + li) % 2 == 0 then
						emit(c, p, DOME_SOOT, 1, SOOT, size * 1.15, d, v * rnd(0.85, 1))
					end
				end
			end
		end
		roll(c, g, 1.5, R + 1, 7, 20, nil, camDir)
		sootMark(g, R, 4.4)
		ArtKit.punch(c, chest, "heavy", RAW_SOOT)
	end)
	-- the dome holds and churns: billows keep welling up on its shell, haze rises inside, embers drift; then it thins
	at(c, hitT + 0.15, function()
		local r = ArtKit.root(c)
		if not r or not ArtKit.seen(c, r.Position) then
			return
		end
		local center = r.Position
		local g = ArtKit.ground(c, center)
		local cam = workspace.CurrentCamera
		every(c, 2.0, 0.09, function(e)
			local a = rnd(0, TAU)
			local flatD = Vector3.new(math.cos(a), 0, math.sin(a))
			if cam then
				local d = cam.CFrame.Position - center
				if
					Vector3.new(d.X, 0, d.Z).Magnitude < R + 8
					and flatD:Dot(ArtKit.flat(d)) > 0.4
				then
					flatD = -flatD -- (the shell toward the lens stays clear)
				end
			end
			local el = math.rad(rnd(0, 60))
			local sz = rnd(7, 10) * (1 - 0.3 * e / 2.0)
			local p = g.pos
				+ flatD * math.cos(el) * R * rnd(0.75, 1)
				+ UP * math.max(0.52 * sz, 1.5 + math.sin(el) * R * 0.75)
			emit(c, p, SMOG, 1, LIT_SEQ, sz)
			if math.random() < 0.3 then
				emit(c, p, HEAT, 1, RAW_EMBER, rnd(5, 8)) -- embers glowing inside the dome's walls
			end
			if math.random() < 0.4 then
				emit(c, p, SMOG_SOOT, 1, SOOT, rnd(8, 11))
			end
			if math.random() < 0.6 then
				emit(c, ArtKit.inDisc(g.pos, R * 0.8) + UP * 0.6, WISP, 1, SOOT, rnd(2.5, 4))
			end
			if math.random() < 0.7 then
				ember(
					ArtKit.inDisc(g.pos, R * 0.85) + UP * rnd(0.5, 7),
					VolumeFX.dir(0.6) * 2,
					rnd(0.3, 0.45),
					rnd(0.8, 1.4)
				)
			end
		end)
		-- the flung arms trail smoke
		smoulder(c, "LeftHand", 0.9, 2.2)
		smoulder(c, "RightHand", 0.9, 2.2)
	end)
end

-- ------------------------------------------------------------------ C: Choking Fog

-- A grasping tendril: a curl of smoke that rises out of the bank at `base`, leans in toward `toward` and hooks over
-- like a claw, an ember glowing at its tip (a carrier whose stream lays the smoke along its path).
local function tendril(c: Ctx, base: Vector3, toward: Vector3, h: number, life: number)
	if not ArtKit.seen(c, base) then
		return
	end
	local inward = ArtKit.flat(toward - base)
	local side = inward:Cross(UP)
	local wob = rnd(0, TAU)
	local function path(u: number): Vector3
		local rise = h * math.sin(math.min(u / 0.7, 1) * math.pi / 2)
		local fwd = 2.2 * u
		if u > 0.62 then
			local s = (u - 0.62) / 0.38
			fwd += 3 * s
			rise -= h * 0.62 * s * s
		end
		return base + UP * (0.8 + rise) + inward * fwd + side * (1.1 * math.sin(u * 7 + wob))
	end
	local p = carrier(CFrame.new(path(0)), Vector3.one * 1.2, life + 2)
	stream(c, p, TENDRIL, 90, TENDRIL_SEQ, 4.4, life)
	stream(c, p, SWIRL_SOOT, 26, SOOT, 5.2, life)
	stream(c, p, HEAT_LOCK, 12, RAW_EMBER, 3.4, life)
	heart(Vector3.zero, 1.5, 1, life + 0.15, p)
	run(c, life + 0.05, function(e)
		local u = math.clamp(e / life, 0, 1)
		p.CFrame = CFrame.new(path(u))
		if math.random() < 0.3 then
			ember(p.Position, VolumeFX.dir(0.5) * 3, 0.3, 0.5)
		end
	end)
end

local function chokingFog(c: Ctx)
	local spec = c.spec
	local times = ArtKit.pulses(spec)
	local hitT = times[1] or spec.hitAt
	local last = times[#times] or hitT
	local R = if spec.radius > 0 then spec.radius else 14
	local A = ArtKit.center(c)
	local gA = ArtKit.ground(c, A + UP * 4)
	A = gA.pos
	ArtKit.charge(c, { color = RAW_HAZE, seconds = hitT, strength = 0.5 })
	-- anticipation: the palm smoulders; at the aim the ground smoulders (the warning): soot spreading, coals in it,
	-- smoke seeping up round the rim and creeping inward
	at(c, 0, function()
		fistCharge(c, "RightHand", 0, hitT, 0.85)
		if not ArtKit.seen(c, A) then
			return
		end
		sootMark(gA, R, last + 3.6)
		coals(c, gA, R * 0.9, 18, last + 2.6)
		coals(c, gA, R * 0.95, 10, hitT + 0.6, true)
		every(c, hitT, 0.03, function()
			local a = rnd(0, TAU)
			local p = ArtKit.onCircle(A, R * rnd(0.8, 1), a) + UP * 0.6
			local inward = (A - p) * Vector3.new(1, 0, 1)
			emit(c, p, WISP, 1, SOOT, rnd(2.2, 3.4))
			if math.random() < 0.5 then
				emit(c, p, ROLL, 1, LIT_SEQ, rnd(3.5, 5), inward.Unit, launch(rnd(2, 4), 3))
			end
		end)
	end)
	-- release: the palm sweep throws smoke across the front and a low river of it races out to the bank; the bank
	-- floods the aim (a heave out from the middle, billows across the disc), the first coughs
	at(c, hitT, function()
		local r = ArtKit.root(c)
		if r and ArtKit.seen(c, r.Position) then
			local fwd, right = ArtKit.basis(c)
			local palm = ArtKit.hand(c, "RightHand")
			for k = 1, 3 do
				local d = (fwd + right * (0.6 - 0.6 * k) + UP * 0.1).Unit
				emit(c, palm, BLAST, 2, LIT_SEQ, 3.4, d, launch(6, 3.5))
			end
			emit(c, palm, BLAST_SOOT, 2, SOOT, 3.8, fwd, launch(5, 3.5))
			local from = r.Position - UP * 2.4 + fwd * 2
			local span = (A - from) * Vector3.new(1, 0, 1)
			local dist = span.Magnitude
			if dist > 4 then
				local dir = span.Unit
				every(c, 0.3, 0.02, function(e)
					local p = from + dir * dist * math.min(1, e / 0.28) + UP * 0.8
					local sideV = dir:Cross(UP) * (if math.random() < 0.5 then 1 else -1)
					emit(
						c,
						p,
						ROLL,
						1,
						LIT_SEQ,
						rnd(4.5, 6),
						(dir + sideV * 0.5 + UP * 0.15).Unit,
						launch(2.5, 3)
					)
					if math.random() < 0.4 then
						emit(c, p, ROLL_SOOT, 1, SOOT, 6, dir, launch(1.5, 3))
					end
				end)
			end
		end
		if not ArtKit.seen(c, A) then
			return
		end
		roll(c, gA, 1.5, R + 1, 6.5, 26)
		emitBox(
			c,
			CFrame.new(A + UP * 2.9),
			Vector3.new(R * 1.7, 0.6, R * 1.7),
			BANK,
			30,
			LIT_SEQ,
			5.5
		)
		emitBox(
			c,
			CFrame.new(A + UP * 3.4),
			Vector3.new(R * 1.7, 0.4, R * 1.7),
			BANK_SOOT,
			15,
			SOOT,
			6.4
		)
		for i = 1, ringN(c, 8, A, 4) do
			local p = ArtKit.onCircle(A, R * rnd(0.2, 0.75), i / 8 * TAU + rnd(-0.3, 0.3)) + UP * 1
			emit(c, p, BLAST, 2, LIT_SEQ, 7, (UP + VolumeFX.dir() * 0.4).Unit, launch(5, 3.5))
		end
		flash(c, A + UP * 1.5, 5, 0.16, true)
		ArtKit.punch(c, A, "skill", RAW_SOOT)
	end)
	-- the tendrils: two at a time, out of the bank's sides and far edge, curling in over the middle
	for i, t in { hitT + 0.02, hitT + 0.14, hitT + 0.3 } do
		at(c, t, function()
			if not ArtKit.seen(c, A) then
				return
			end
			local fwd = ArtKit.basis(c)
			for j = 1, 3 do
				local a = math.atan2(fwd.Z, fwd.X)
					+ (j - 2) * rnd(0.9, 1.3)
					+ rnd(-0.3, 0.3)
					+ i * 0.5
				local base = ArtKit.onCircle(A, R * rnd(0.45, 0.8), a)
				tendril(c, base, A, rnd(12, 16), rnd(0.85, 1.05))
			end
		end)
	end
	-- every pulse the bank coughs: puffs spat up at fresh spots (three at once and a big one in the middle on the last)
	for i, t in times do
		at(c, t, function()
			if not ArtKit.seen(c, A) then
				return
			end
			local final = i == #times
			for _ = 1, if final then 3 else 2 do
				cough(c, ArtKit.inDisc(A, R * 0.7) + UP * 1.4, rnd(1.6, 1.9))
			end
			if final then
				cough(c, A + UP * 1.8, 2.6)
				roll(c, gA, 2, R + 2, 6, 16)
				ArtKit.light(A + UP * 2, RAW_EMBER, 30, 2.5, 0.4)
				ArtKit.punch(c, A, "skill", RAW_SOOT)
			elseif i > 1 then
				ArtKit.punch(c, A, "light")
			end
		end)
	end
	-- aftermath: the bank hangs low and churns, embers drifting out of it, then thins away
	at(c, hitT + 0.1, function()
		if not ArtKit.seen(c, A) then
			return
		end
		local len = last - hitT + 1.9
		local bank = carrier(CFrame.new(A + UP * 3.2), Vector3.new(R * 1.8, 0.6, R * 1.8), len + 5)
		stream(c, bank, BANK, 28, LIT_SEQ, 5.8, len)
		stream(c, bank, BANK_SOOT, 13, SOOT, 6.6, len)
		every(c, len, 0.09, function()
			if math.random() < 0.6 then
				ember(
					ArtKit.inDisc(A, R * 0.9) + UP * rnd(0.6, 2.5),
					VolumeFX.dir(0.7) * 2,
					rnd(0.3, 0.45),
					rnd(0.8, 1.4)
				)
			end
		end)
	end)
end

-- ------------------------------------------------------------------ V: Smog Titan

-- The titan's skeleton, keyed in its own frame (x its right, y up, z toward the caster: it faces the caster from
-- behind the target, so its eyes look into the camera), at the cast's own times (hit 1.0, 1.2, 1.4). Ease into a
-- key: 0 in-out, 1 in (accelerating: smashes), 2 out, 3 linear.
type Key = { t: number, p: Vector3, e: number? }
local IN, OUT = 1, 2

local function K(t: number, x: number, y: number, z: number, e: number?): Key
	return { t = t, p = Vector3.new(x, y, z), e = e }
end

local TITAN: { [string]: { Key } } = {
	P = {
		K(0, 0, 8, 0),
		K(0.95, 0, 8, 0.4),
		K(1.0, 0, 7.6, 1, IN),
		K(1.2, 0, 7.6, 1),
		K(1.31, 0, 8.2, -0.3),
		K(1.4, 0, 3.2, 1.5, IN),
	},
	C = {
		K(0, 0, 14.5, 0),
		K(0.8, 0, 14.8, -0.4),
		K(0.95, 0, 15, -0.8),
		K(1.0, 0, 13.8, 1.8, IN),
		K(1.12, 0, 14, 1.4),
		K(1.2, 0, 13.6, 2, IN),
		K(1.31, 0, 15.2, -0.8),
		K(1.4, 0, 5, 4.5, IN),
	},
	N = {
		K(0, 0, 18.6, 0.3),
		K(0.95, 0, 19.2, -0.6),
		K(1.0, 0, 17.4, 2.9, IN),
		K(1.2, 0, 17.2, 3, IN),
		K(1.31, 0, 19.4, -1),
		K(1.4, 0, 5.8, 6.8, IN),
	},
	H = {
		K(0, 0, 21.6, 0.7),
		K(0.95, 0, 22.2, -0.4),
		K(1.0, 0, 20.2, 3.6, IN),
		K(1.2, 0, 20, 3.8, IN),
		K(1.31, 0, 22.6, -1),
		K(1.4, 0, 4.4, 9, IN),
	},
	SL = {
		K(0, -6.6, 17, 0),
		K(0.8, -6.8, 17.8, -0.5),
		K(0.95, -6.9, 18.2, -1),
		K(1.0, -6.2, 15.2, 2.2, IN),
		K(1.2, -6.4, 16.2, 1.6),
		K(1.31, -6.8, 17.6, -0.6),
		K(1.4, -6.6, 6.4, 5.4, IN),
	},
	SR = {
		K(0, 6.6, 17, 0),
		K(0.8, 6.7, 16.8, 0.3),
		K(1.0, 6.6, 16.4, 1.6, IN),
		K(1.13, 6.8, 18, 0),
		K(1.2, 6.2, 15.2, 2.4, IN),
		K(1.31, 6.8, 17.6, -0.6),
		K(1.4, 6.6, 6.4, 5.4, IN),
	},
	-- the left arm (the right of the screen) rises with the caster's fist and smashes first
	EL = {
		K(0, -8.6, 11.4, 1),
		K(0.35, -8.6, 11.4, 1),
		K(0.8, -9, 20.6, -0.6),
		K(0.92, -8.6, 21.2, -1.8, OUT),
		K(1.0, -5.6, 8.6, 5, IN),
		K(1.12, -5.6, 8.4, 5.2),
		K(1.31, -9, 15.5, 2.5),
		K(1.4, -8.5, 4.8, 7.5, IN),
	},
	FL = {
		K(0, -9.2, 6.4, 2.6),
		K(0.35, -9.2, 6.4, 2.6),
		K(0.8, -7.6, 25.6, -1.6),
		K(0.92, -7, 26.6, -3.4, OUT),
		K(1.0, -3.6, 2.6, 7, IN),
		K(1.12, -3.6, 2.4, 7.2),
		K(1.31, -8.6, 19.5, 3),
		K(1.4, -8, 2.6, 9.8, IN),
	},
	-- the right arm (the left of the screen) is cocked during the charge, swings up over the head and smashes second
	ER = {
		K(0, 8.6, 11.4, 1),
		K(0.35, 8.6, 11.4, 1),
		K(0.8, 9, 14, 2.2),
		K(1.0, 9.2, 14.6, 1.6),
		K(1.13, 8.6, 20.8, -0.6, OUT),
		K(1.2, 5.6, 8.6, 5.2, IN),
		K(1.24, 5.6, 8.4, 5.3),
		K(1.31, 9, 15.5, 2.5),
		K(1.4, 8.5, 4.8, 7.5, IN),
	},
	FR = {
		K(0, 9.2, 6.4, 2.6),
		K(0.35, 9.2, 6.4, 2.6),
		K(0.8, 7.6, 18, 4.6),
		K(1.0, 7.8, 19, 4),
		K(1.13, 7, 26, -1.8, OUT),
		K(1.2, 3.6, 2.6, 7.4, IN),
		K(1.24, 3.6, 2.4, 7.5),
		K(1.31, 8.6, 19.5, 3),
		K(1.4, 8, 2.6, 9.8, IN),
	},
}

local function keyAt(keys: { Key }, t: number): Vector3
	if t <= keys[1].t then
		return keys[1].p
	end
	for i = 2, #keys do
		local k = keys[i]
		if t <= k.t then
			local a = keys[i - 1]
			local u = (t - a.t) / math.max(k.t - a.t, 1e-3)
			local e = k.e
			local w = if e == IN
				then u * u
				elseif e == OUT then 1 - (1 - u) * (1 - u)
				elseif e == 3 then u
				else (if u < 0.5 then 2 * u * u else 1 - (-2 * u + 2) ^ 2 / 2)
			return a.p:Lerp(k.p, w)
		end
	end
	return keys[#keys].p
end

-- How far below the ground the titan is (it rises out of it, and sinks back into its smog after the crash).
local function titanSink(t: number): number
	if t < 0.12 then
		return -26
	elseif t < 0.74 then
		local u = 1 - (t - 0.12) / 0.62
		return -26 * u * u
	elseif t <= 1.4 then
		return 0
	end
	local u = math.min((t - 1.4) / 0.6, 1)
	return -12 * u * u
end

-- The bones the smoke is laid on: between two joints (a segment) or round one (a ball: the head, the fists);
-- `w` is how wide the smoke reads, `rate` the lit sheets a second, `hot` an ember-lit stream in it too.
type BoneDef = { a: string, b: string?, w: number, rate: number, hot: boolean?, fist: string? }
local BONES: { BoneDef } = {
	{ a = "G", b = "P", w = 8.5, rate = 12 },
	{ a = "P", b = "C", w = 9.5, rate = 14, hot = true },
	{ a = "SL", b = "SR", w = 7, rate = 14, hot = true },
	{ a = "H", w = 6.4, rate = 11 },
	{ a = "SL", b = "EL", w = 4.6, rate = 9 },
	{ a = "EL", b = "FL", w = 4.2, rate = 9 },
	{ a = "FL", w = 5.8, rate = 12, hot = true, fist = "L" },
	{ a = "SR", b = "ER", w = 4.6, rate = 9 },
	{ a = "ER", b = "FR", w = 4.2, rate = 9 },
	{ a = "FR", w = 5.8, rate = 12, hot = true, fist = "R" },
}

-- A fist (or the titan's whole body) hitting the ground: an ember flash bursting between the knuckles, smoke blasting
-- up and out, a rolling front of smoke with embers riding it, rocks, a soot crater, a light on the ground.
-- The way from a point to the caster, flat (the titan's smoke rolls out the other way).
local function towardCaster(c: Ctx, p: Vector3): Vector3?
	local r = ArtKit.root(c)
	if not r then
		return nil
	end
	local d = (r.Position - p) * Vector3.new(1, 0, 1)
	return if d.Magnitude > 1 then d.Unit else nil
end

local function titanImpact(c: Ctx, p: Vector3, s: number, tier: string)
	local g = FX.ground(p + UP * 4)
	if not ArtKit.seen(c, g.pos) then
		ArtKit.punch(c, g.pos, tier)
		return
	end
	local home = towardCaster(c, g.pos)
	local away = if home then (UP + -home * 0.55).Unit else UP
	local at0 = g.pos + UP * 1.8
	flash(c, at0, 9 * s, 0.24, true)
	emit(c, at0, HEAT, 2, RAW_EMBER, 18 * s)
	emit(c, at0 + UP * 2, BURST_UP, 8, LIT_SEQ, 7.5 * s, away, launch(8 * s, 3.5))
	emit(c, at0 + UP * 2, BURST_UP_SOOT, 5, SOOT, 8.5 * s, away, launch(7 * s, 3.5))
	emit(c, at0 + UP * 2, BLAST, 4, LIT_SEQ, 8 * s, UP, launch(11 * s, 3.5))
	emit(c, at0, HOT, 4, HOT_SEQ, 6 * s, UP, launch(7 * s, 3))
	roll(c, g, 2, 20 * s, 7.5 * s, 20, nil, home, 0.2)
	later(0.08, function()
		roll(c, g, 1.5, 13 * s, 6 * s, 14, nil, home, 0.2)
	end)
	emberRing(c, g, 2, math.floor(30 * s), 30 * s, 0.6)
	embers(c, at0, math.floor(20 * s), 30 * s, 0.6, 0.5, false)
	WaterFX.rocks({
		at = g.pos + UP * 0.8,
		dir = UP,
		speed = 32 * s,
		count = ArtKit.n(c, math.floor(12 * s), g.pos, 4),
		size = 1.1 * s,
		spread = 0.9,
		color = g.color,
		ignore = c.model,
	})
	ArtKit.crater(c, g, 4.5 * s, { scorch = SCORCH, rocks = 8, life = 5 })
	sootMark(g, 9 * s, 6)
	coals(c, g, 7 * s, math.floor(12 * s), 3.4)
	ArtKit.punch(c, g.pos, tier)
end

local function smogTitan(c: Ctx)
	local spec = c.spec
	local hitT = spec.hitAt
	local times = ArtKit.pulses(spec)
	local tA = times[1] or hitT
	local tB = times[2] or (tA + 0.2)
	local tC = times[3] or (tA + 0.4)
	local shift = tA - 1 -- the choreography is keyed to a hit at 1.0
	local A0 = ArtKit.center(c)
	local fwd, right = ArtKit.basis(c)
	local gA = ArtKit.ground(c, A0 + UP * 4)
	local A = gA.pos
	local gB = ArtKit.ground(c, A + fwd * 8 + UP * 8)
	local base = gB.pos
	local X = -right -- the titan's right (it faces the caster)
	local Z = -fwd -- the titan's forward
	local function world(p: Vector3, sink: number): Vector3
		-- (0.9 tall and a stud further back than keyed: round 1's head sat on the top edge of the game camera)
		return base + X * p.X + UP * (p.Y * 0.9 + sink) + Z * p.Z
	end
	local function joint(name: string, t: number): Vector3
		if name == "G" then
			return base + UP * 0.3
		end
		local keys = TITAN[name]
		return world(keyAt(keys, t - shift), titanSink(t - shift))
	end

	-- the caster: the world dims to a smoggy dusk, the body fills with smoke, smoke streams up off the ground round
	-- the body into the raised right fist, which holds a dense ball of smoke round a growing ember heart
	ArtKit.charge(c, { color = RAW_HAZE, seconds = hitT, strength = 1, dim = DIM })
	at(c, 0, function()
		local r = ArtKit.root(c)
		if not r or not ArtKit.seen(c, r.Position) then
			return
		end
		fistCharge(c, "RightHand", 0, hitT, 0.85)
		every(c, hitT - 0.05, 0.05, function()
			local rr = ArtKit.root(c)
			if not rr then
				return
			end
			local a = rnd(0, TAU)
			local p = rr.Position
				- UP * 2.6
				+ Vector3.new(math.cos(a), 0, math.sin(a)) * rnd(1.3, 2.6)
			local to = ArtKit.hand(c, "RightHand") - p
			if to.Magnitude > 0.5 then
				emit(c, p, RISE, 1, LIT_SEQ, rnd(1.4, 2), to.Unit, to.Magnitude * 1.3)
			end
			if math.random() < 0.4 then
				ember(p, (to.Unit + VolumeFX.dir() * 0.3) * rnd(6, 10), 0.3, 0.6)
			end
		end)
	end)
	-- the caster's own smash on the hit
	at(c, hitT, function()
		local r = ArtKit.root(c)
		if not r or not ArtKit.seen(c, r.Position) then
			return
		end
		local fist = ArtKit.hand(c, "RightHand")
		local g = ArtKit.ground(c, fist)
		emit(c, fist, BURST_UP, 4, LIT_SEQ, 3.2, UP, launch(3, 3.5))
		emit(c, fist, BURST_UP_SOOT, 2, SOOT, 3.6, UP, launch(2.6, 3.5))
		flash(c, fist, 2.6, 0.12)
		roll(c, g, 1, 5.5, 3, 10)
		embers(c, fist, 10, 18, 0.3)
		sootMark(g, 4.5, 3.2)
	end)

	-- the aim: the ground smoulders (soot spreading, coals, smoke seeping up all over), a vortex of smoke swirls where
	-- the titan will rise
	at(c, 0, function()
		if not ArtKit.seen(c, A) then
			return
		end
		sootMark(gA, 16, 7.5)
		coals(c, gA, 14, 26, 3.4)
		seep(c, A + fwd * 3, 13, 0.8, 0.03, 2.4)
	end)
	join(c, 0.06, 1.5, function(skip)
		if not ArtKit.seen(c, base) then
			return
		end
		local life = 1.5 - skip
		local parts: { Part } = {}
		for i = 1, 3 do
			local p = carrier(CFrame.new(base), Vector3.one * 1.6, life + 2.2)
			stream(c, p, SWIRL, 18, LIT_SEQ, 7, life)
			stream(c, p, SWIRL_SOOT, 7, SOOT, 8, life)
			parts[i] = p
		end
		run(c, life, function(e)
			local t = 0.06 + skip + e
			local rr = 8.5 - 3 * math.min(t / 0.8, 1)
			for i, p in parts do
				local a = t * 4.2 + i * TAU / 3
				p.CFrame = CFrame.new(
					base
						+ Vector3.new(
							math.cos(a) * rr,
							1.3 + 0.6 * math.sin(t * 5 + i),
							math.sin(a) * rr
						)
				)
			end
		end)
	end)

	-- THE TITAN: smoke laid on a skeleton that rises out of the ground, raises its fist with the caster, smashes the
	-- target with one fist, then the other, rears up and crashes down onto it
	join(c, 0.12, 2.65, function(skip)
		if not ArtKit.seen(c, base) then
			return
		end
		local life = 2.65 - skip
		local stopAt = tC + 0.02 - 0.12 - skip -- the smoke stops welling at the crash; what is there sinks with it
		local emitFor = math.max(0.05, stopAt)
		local bones: { { def: BoneDef, part: Part } } = {}
		local streams: { Pump } = {}
		local trails: { [string]: Pump } = {}
		for _, def in BONES do
			local thick = def.w * 0.35
			local p =
				carrier(CFrame.new(base - UP * 30), Vector3.new(thick, thick, thick), life + 2)
			table.insert(bones, { def = def, part = p })
			local lit = stream(c, p, LOCK_LIT, def.rate, TITAN_SEQ, def.w * 0.85, emitFor)
			if lit then
				table.insert(streams, lit)
			end
			local soot = stream(c, p, LOCK_SOOT, def.rate * 0.5, CHAR, def.w * 0.95, emitFor)
			if soot then
				table.insert(streams, soot)
			end
			if def.hot then
				local hot = stream(c, p, LOCK_HOT, 3, HOT_SEQ, def.w * 0.7, emitFor)
				if hot then
					table.insert(streams, hot)
				end
			end
			if def.fist then
				-- a smear of smoke behind the fist while it swings (unlocked: laid along its path)
				local tr = stream(c, p, SWIRL, 0, LIT_SEQ, def.w * 0.9, life)
				if tr then
					trails[def.fist] = tr
				end
			end
		end
		-- the head leaks smoke up into the sky (it smoulders like a chimney)
		local chimney = bones[4].part
		stream(c, chimney, WISP, 7, SOOT, 5, emitFor)
		-- the burning core in the chest and the two ember eyes (driven every frame below)
		local core =
			hold("ball", CFrame.new(base - UP * 30), Vector3.one * 3.4, EMBER_HOT, 1, life + 0.2)
		-- their glow is the additive heat sheet locked to a carrier on each (a see-through Neon shell read pink
		-- against the sky in round 1)
		local coreAt = carrier(CFrame.new(base - UP * 30), Vector3.one * 1.4, life + 1)
		local coreGlow = stream(c, coreAt, HEAT_LOCK, 0, RAW_EMBER, 7.5, life)
		local eyeAt = {
			carrier(CFrame.new(base - UP * 30), Vector3.one * 0.6, life + 1),
			carrier(CFrame.new(base - UP * 30), Vector3.one * 0.6, life + 1),
		}
		local eyeGlow = {
			stream(c, eyeAt[1], HEAT_LOCK, 0, RAW_EMBER, 2.8, life),
			stream(c, eyeAt[2], HEAT_LOCK, 0, RAW_EMBER, 2.8, life),
		}
		local eyePiece = if ArtKit.has("ak_eye") then "ak_eye" else "ball"
		local eyes = {
			hold(
				eyePiece,
				CFrame.new(base - UP * 30),
				Vector3.new(2.3, 0.95, 0.4),
				EYE,
				1,
				life + 0.2
			),
			hold(
				eyePiece,
				CFrame.new(base - UP * 30),
				Vector3.new(2.3, 0.95, 0.4),
				EYE,
				1,
				life + 0.2
			),
		}
		local ignited, eyesOn = false, false
		local lingerAt: Vector3? = nil
		local nextEmber = 0
		run(c, life, function(e)
			local t = 0.12 + skip + e
			local k = t - shift
			local J: { [string]: Vector3 } = {}
			for name in TITAN do
				J[name] = joint(name, t)
			end
			J.G = joint("G", t)
			for _, b in bones do
				local d = b.def
				local a = J[d.a]
				if d.b then
					local q = J[d.b]
					local len = (q - a).Magnitude
					local thick = d.w * 0.35
					b.part.Size = Vector3.new(thick, thick, math.max(len, 0.5))
					b.part.CFrame = if len > 0.05
						then CFrame.lookAt((a + q) / 2, q)
						else CFrame.new(a)
				else
					b.part.CFrame = CFrame.new(a)
				end
			end
			-- the fists smear smoke while they swing (the rise, the smashes, the rear and crash)
			for side, tr in trails do
				local swinging = (k > 0.4 and k < 0.82)
					or (side == "L" and k > 0.9 and k < 1.04)
					or (side == "R" and k > 1.0 and k < 1.24)
					or (k > 1.24 and k < 1.42)
				tr.rate = if swinging then 50 else 0
			end
			-- the head's frame (for the eyes)
			local H, N = J.H, J.N
			local upH = (H - N).Unit
			local fwdH = Z - upH * Z:Dot(upH)
			fwdH = if fwdH.Magnitude > 1e-3 then fwdH.Unit else Z
			local rightH = fwdH:Cross(upH).Unit
			-- the core ignites as the chest clears the ground, flares before each smash
			local flare = math.max(
				0,
				1 - math.abs(k - 0.96) / 0.1,
				1 - math.abs(k - 1.17) / 0.08,
				1 - math.abs(k - 1.36) / 0.08
			)
			if k >= 0.42 and not ignited then
				ignited = true
				flash(c, J.C + Z * 1.6, 7, 0.22, true)
				embers(c, J.C, 14, 20, 0.5)
			end
			if k < 1.4 then
				local cp = J.C + Z * 1.6
				coreAt.CFrame = CFrame.new(cp)
				if ignited then
					local pulse = 1 + 0.1 * math.sin(t * 13) + 0.25 * flare
					put(
						core,
						CFrame.new(cp),
						Vector3.one * 3.4 * pulse,
						EMBER_HOT:Lerp(FLASH, 0.6 * flare),
						0.08
					)
					if coreGlow then
						coreGlow.rate = 10 + 14 * flare
					end
				else
					put(core, CFrame.new(cp), Vector3.one * 0.1, nil, 1)
				end
			else
				put(core, CFrame.new(base - UP * 30), Vector3.one * 0.1, nil, 1)
				if coreGlow then
					coreGlow.rate = 0
				end
			end
			-- the eyes open as the head clears the ground and glare at the camera; after the crash they hang low in
			-- the smog a moment and go out
			if k >= 0.5 and not eyesOn then
				eyesOn = true
				for side = -1, 1, 2 do
					flash(c, H + rightH * 1.4 * side + fwdH * 2.8, 2.6, 0.14)
				end
			end
			for i, h in eyes do
				local side = if i == 1 then -1 else 1
				local pos: Vector3
				local fwdE, upE = fwdH, upH
				local sz = 1
				local tr = 0
				if k < 1.4 then
					pos = H + rightH * 1.4 * side + upH * 0.3 + fwdH * 2.75
					sz = if eyesOn then math.min(1, (k - 0.5) / 0.08) * (1 + 0.2 * flare) else 0.05
					tr = if eyesOn then 0 else 1
				else
					if not lingerAt then
						lingerAt = A + UP * 3.6 + Z * 1.5
					end
					local u = (k - 1.4) / 1.1
					pos = (lingerAt :: Vector3) + X * 1.5 * side + UP * (0.8 * u)
					fwdE, upE = Z, UP
					sz = 1 - 0.3 * u
					tr = math.clamp((u - 0.45) / 0.55, 0, 1)
				end
				local cf = CFrame.lookAt(pos, pos + fwdE, upE) * CFrame.Angles(0, 0, 0.38 * side)
				put(
					h,
					cf,
					Vector3.new(2.3, 0.95, 0.4) * math.max(sz, 0.05),
					EYE:Lerp(FLASH, 0.5 * flare),
					tr
				)
				eyeAt[i].CFrame = CFrame.new(pos - fwdE * 0.2)
				local glow = eyeGlow[i]
				if glow then
					glow.rate = if eyesOn then (7 + 9 * flare) * (1 - tr) else 0
				end
			end
			-- embers drift up off the burning smoke
			if e >= nextEmber and k > 0.3 and k < 1.42 then
				nextEmber = e + 0.03 / math.max(FX.quality(), 0.35)
				local b = bones[math.random(1, #bones)].part
				ember(
					b.Position + VolumeFX.dir() * 2,
					VolumeFX.dir(0.7) * rnd(2, 5),
					rnd(0.32, 0.55),
					rnd(0.8, 1.4)
				)
			end
		end)
		later(math.max(0, stopAt), function()
			stopAll(streams)
		end)
	end)

	-- smash one (the titan's left fist, the right of the screen), smash two (its right fist), then the crash
	at(c, tA, function()
		titanImpact(c, joint("FL", tA + 0.001), 1, "ultimate")
	end)
	at(c, tB, function()
		titanImpact(c, joint("FR", tB + 0.001), 0.85, "heavy")
	end)
	at(c, tC, function()
		if not ArtKit.seen(c, A) then
			ArtKit.punch(c, A, "ultimate")
			return
		end
		local at0 = A + UP * 2 + Z * 1
		local home = towardCaster(c, A)
		local away = if home then (UP + -home * 0.6).Unit else UP
		flash(c, at0, 13, 0.3, true)
		emit(c, at0, HEAT, 3, RAW_EMBER, 26)
		emit(c, at0 + UP * 3, BURST_UP, 12, LIT_SEQ, 10, away, launch(11, 3.5))
		emit(c, at0 + UP * 3, BURST_UP_SOOT, 8, SOOT, 11, away, launch(10, 3.5))
		emit(c, at0 + UP * 3, BLAST, 6, LIT_SEQ, 12, UP, launch(15, 3.5))
		emit(c, at0, HOT, 6, HOT_SEQ, 8, UP, launch(9, 3))
		-- the smog rolls out round the far side of the target, never back over the caster
		roll(c, gA, 3, 30, 9, 24, nil, home, 0.2)
		later(0.1, function()
			roll(c, gA, 2, 20, 7.5, 18, nil, home, 0.2)
		end)
		emberRing(c, gA, 3, 40, 36, 0.65)
		embers(c, at0, 46, 34, 0.7, 0.55, false)
		WaterFX.rocks({
			at = A + UP * 0.8,
			dir = UP,
			speed = 38,
			count = ArtKit.n(c, 16, A, 5),
			size = 1.2,
			spread = 0.95,
			color = gA.color,
			ignore = c.model,
		})
		ArtKit.crater(c, gA, 7, { scorch = SCORCH, rocks = 12, life = 6 })
		ArtKit.punch(c, A, "ultimate")
	end)

	-- aftermath: the smog hangs over the whole ground for seconds, smoke columns curl up off the three craters, embers
	-- drift out of it and coals glow in the soot
	at(c, tC + 0.06, function()
		if not ArtKit.seen(c, A) then
			return
		end
		local craters = { joint("FL", tA + 0.001), joint("FR", tB + 0.001), A }
		coals(c, gA, 16, 40, 4)
		-- the smog bank: one box of slow billows over the whole ground (two streams, not a rig a billow)
		-- (30 across and centred 9 past the aim, its sheets raised 0.42 of their biggest size: a bank reaching back to
		-- the caster walled in the camera, and sheets low in it were cut by the floor, in round 4)
		local bank = carrier(CFrame.new(A + fwd * 9 + UP * 5), Vector3.new(30, 1.2, 30), 3.2 + 5)
		stream(c, bank, BANK, 18, LIT_SEQ, 9, 3.2)
		stream(c, bank, BANK_SOOT, 9, SOOT, 10, 3.2)
		every(c, 3.2, 0.1, function(e)
			local k = 1 - e / 3.2
			local cr = craters[math.random(1, 3)]
			local g = FX.ground(cr + UP * 4)
			local sz = 4 + 3 * k
			emit(c, g.pos + UP * (0.46 * sz), RISE, 1, LIT_SEQ, sz, UP, rnd(5, 8))
			if math.random() < 0.5 then
				emit(c, g.pos + UP * 2.6, WISP, 1, SOOT, 4)
			end
			for _ = 1, 2 do
				ember(
					ArtKit.inDisc(A, 18) + UP * rnd(0.8, 5),
					VolumeFX.dir(0.7) * 2.5,
					rnd(0.32, 0.5),
					rnd(0.9, 1.6)
				)
			end
		end)
	end)
end

-- ------------------------------------------------------------------ F: Smoke Ride

local function smokeRide(c: Ctx)
	local spec = c.spec
	local start = spec.hitAt
	local life = ArtKit.ride(spec)
	local stop = start + life
	ArtKit.charge(c, { color = RAW_HAZE, seconds = start, strength = 0.7 })
	-- the body starts turning to smoke: wisps rise off every part, the ground smoulders round the feet
	at(c, 0, function()
		local r = ArtKit.root(c)
		if not r or not ArtKit.seen(c, r.Position) then
			return
		end
		local g = ArtKit.ground(c, r.Position)
		coals(c, g, 2.4, 8, start + 0.5, true)
		every(c, start, 0.025, function(e)
			local part = ArtKit.part(c, BODY[math.random(1, #BODY)])
			if part then
				emit(c, part.Position, RISE, 1, LIT_SEQ, 1.4 + 2 * e / start, UP, rnd(3, 6))
			end
			if math.random() < 0.5 then
				emit(
					c,
					g.pos + UP * 0.5 + VolumeFX.dir() * 1.5 * Vector3.new(1, 0, 1),
					WISP,
					1,
					SOOT,
					2
				)
			end
		end)
	end)
	-- the hide: the body is gone for the whole ride (every client runs the cast, so everyone sees it)
	local hideFrom = start - c.late
	local hideLen = stop - math.max(start, c.late)
	if hideLen > 0.02 then
		if hideFrom <= 0 then
			ArtKit.hide(c.model, hideLen)
		else
			FX.after(hideFrom, function()
				ArtKit.hide(c.model, hideLen)
			end)
		end
	end
	-- the body bursts into smoke
	at(c, start, function()
		local r = ArtKit.root(c)
		if not r or not ArtKit.seen(c, r.Position) then
			return
		end
		local p = r.Position
		local g = ArtKit.ground(c, p)
		flash(c, p, 3.2, 0.14, true)
		emit(c, p, BURST_UP, 9, LIT_SEQ, 5, UP, launch(4.5, 3.5))
		emit(c, p, BURST_UP_SOOT, 5, SOOT, 5.6, UP, launch(4, 3.5))
		emit(c, p, HOT, 3, HOT_SEQ, 3.6, UP, launch(3, 3))
		vortex(
			c,
			{ at = p, axis = UP, r0 = 1, r1 = 6.5, travel = 2.5, size = 3.4, n = 14, torus = true }
		)
		roll(c, g, 1, 8, 4.2, 12)
		embers(c, p, 16, 22, 0.4)
	end)
	-- the ride: a rolling cloud with an ember heart and two ember eyes where the body was, a streak of smoke and
	-- embers behind it
	join(c, start, life, function(skip)
		local r = ArtKit.root(c)
		if not r or not ArtKit.seen(c, r.Position) then
			return
		end
		local left = life - skip
		local cloud = carrier(r.CFrame, Vector3.new(2.6, 3.2, 2.6), left + 2)
		stream(c, cloud, LOCK_LIT, 26, LIT_SEQ, 4.8, left)
		stream(c, cloud, LOCK_SOOT, 10, SOOT, 5.4, left)
		stream(c, cloud, LOCK_HOT, 7, HOT_SEQ, 3.4, left)
		local tail = carrier(r.CFrame, Vector3.one * 1.4, left + 2.2)
		stream(c, tail, SWIRL, 26, LIT_SEQ, 5.5, left)
		stream(c, tail, SWIRL_SOOT, 9, SOOT, 6.5, left)
		local core = hold("ball", r.CFrame, Vector3.one * 1.5, EMBER_HOT, 0.08, left + 0.1)
		local shell = hold("ball", r.CFrame, Vector3.one * 3.4, EMBER, 0.62, left + 0.1)
		local eyePiece = if ArtKit.has("ak_eye") then "ak_eye" else "ball"
		local eyes = {
			hold(eyePiece, r.CFrame, Vector3.new(1, 0.42, 0.2), EYE, 0, left + 0.1),
			hold(eyePiece, r.CFrame, Vector3.new(1, 0.42, 0.2), EYE, 0, left + 0.1),
		}
		local nextEmber = 0
		run(c, left, function(e)
			local q = ArtKit.root(c)
			if not q then
				return
			end
			local cf = q.CFrame
			local look = ArtKit.flat(cf.LookVector)
			local pulse = 1 + 0.12 * math.sin((skip + e) * 11)
			cloud.CFrame = cf
			tail.CFrame = CFrame.new(cf.Position - look * 2.4 + UP * 0.2)
			local heartAt = cf.Position + look * 0.3
			put(core, CFrame.new(heartAt), Vector3.one * 1.5 * pulse)
			put(shell, CFrame.new(heartAt), Vector3.one * 3.4 * pulse)
			local rightV = look:Cross(UP)
			for i, h in eyes do
				local side = if i == 1 then -1 else 1
				local p = cf.Position + look * 1.7 + UP * 0.9 + rightV * 0.55 * side
				put(
					h,
					CFrame.lookAt(p, p + look) * CFrame.Angles(0, 0, 0.35 * side),
					Vector3.new(1, 0.42, 0.2)
				)
			end
			if e >= nextEmber then
				nextEmber = e + 0.04 / math.max(FX.quality(), 0.35)
				ember(
					cf.Position + VolumeFX.dir() * 1.6,
					-look * rnd(4, 9) + VolumeFX.dir(0.6) * 3,
					rnd(0.3, 0.48),
					rnd(0.5, 0.9)
				)
			end
		end)
	end)
	-- the cloud pulls itself back into the body: smoke drawn in, a puff, embers, the body solid again under its haze
	at(c, stop, function()
		local r = ArtKit.root(c)
		if not r or not ArtKit.seen(c, r.Position) then
			return
		end
		local p = r.Position
		gather(c, p, 4.5, 10, 3)
		emit(c, p, BURST_UP, 6, LIT_SEQ, 4, UP, launch(3.5, 3.5))
		emit(c, p, BURST_UP_SOOT, 3, SOOT, 4.6, UP, launch(3, 3.5))
		embers(c, p, 12, 16, 0.4)
		roll(c, ArtKit.ground(c, p), 1, 6, 3.6, 10)
		overBody(c, c.model, RAW_HAZE, 0.25, 0.45)
	end)
end

-- ------------------------------------------------------------------ the M1 chain (the fire clips Fire_M1_1..4)

type M1Strike = { part: string, big: boolean }

local M1: { M1Strike } = {
	{ part = "LeftHand", big = false }, -- the hook
	{ part = "RightHand", big = false }, -- the cross
	{ part = "LeftHand", big = false }, -- the uppercut
	{ part = "RightFoot", big = true }, -- the finisher kick
}

local function m1(c: Ctx)
	local spec = c.spec
	local strike = M1[math.clamp(spec.index, 1, 4)]
	local hitT = spec.hitAt
	local big = strike.big
	-- the striking hand (foot) smoulders from the load: wisps and a small ember heart
	at(c, 0, function()
		local part = ArtKit.part(c, strike.part)
		if not part or not ArtKit.seen(c, part.Position) then
			return
		end
		heart(part.Position, 0.8, 1.1, hitT + 0.12, part)
		every(c, hitT, 0.05, function()
			local q = ArtKit.part(c, strike.part)
			if q then
				emit(c, q.Position, CURL, 1, CURL_SEQ, 1.8)
			end
		end)
	end)
	-- the swing lays a smoke trail (an ember-lit core) along its whole path
	at(c, 0.02, function()
		trail(c, strike.part, hitT + 0.1, if big then 3 else 2.5, 85, true)
	end)
	-- contact: a puff and a little smoke ring popping off the blow along its line, embers
	at(c, hitT, function()
		local part = ArtKit.part(c, strike.part)
		local r = ArtKit.root(c)
		if not part or not r or not ArtKit.seen(c, part.Position) then
			return
		end
		local fwd = ArtKit.basis(c)
		local line = part.Position - (r.Position + UP * (if big then -0.5 else 1))
		local lift = if line.Magnitude > 0.1 then line.Unit.Y else 0
		local dir = (ArtKit.flat(line) * 0.4 + fwd * 0.8 + UP * lift * 0.4).Unit
		local p = part.Position + dir * 1.2
		local s = if big then 1.35 else 1
		flash(c, p, 2.6 * s, 0.12)
		emit(c, p, BLAST, 4, LIT_SEQ, 3 * s, dir, launch(3.5 * s, 3.5))
		emit(c, p, BLAST_SOOT, 2, SOOT, 3.4 * s, dir, launch(3 * s, 3.5))
		emit(c, p, HOT, 2, HOT_SEQ, 2.4 * s, dir, launch(2.5 * s, 3))
		vortex(c, {
			at = p + dir * 0.4,
			axis = dir,
			r0 = 0.9 * s,
			r1 = 3 * s,
			travel = 6 * s,
			size = 2.5 * s,
			n = if big then 14 else 11,
			torus = true,
		})
		embers(c, p, if big then 16 else 8, 18, 0.3)
		if big then
			local g = FX.ground(p + UP * 2)
			roll(c, g, 1, 7.5, 3.6, 12)
			emberRing(c, g, 1, 12, 14, 0.4)
			sootMark(g, 3.5, 2.6)
			coals(c, g, 3, 6, 2)
			ArtKit.punch(c, p, "skill", RAW_EMBER)
		else
			ArtKit.punch(c, p, "light")
		end
		smoulder(c, strike.part, if big then 0.9 else 0.6, 1.2)
	end)
end

-- ------------------------------------------------------------------ hit (every hit Smoke lands, every kind of move)

local TIER_SIZE: { [string]: number } =
	{ light = 1, skill = 1.25, heavy = 1.5, finisher = 1.6, ultimate = 2.2 }

-- When each victim's clinging smoke and cough last started (an area's pulses hit the same fighters every 0.2 s: one
-- cling a victim at a time keeps the rigs down).
local clingAt: { [Model]: number } = setmetatable({}, { __mode = "k" }) :: any

-- Smoke bursts onto the victim and clings: billows engulfing the chest, soot over the body, smoke curling off it for a
-- second, embers spraying off; the victim coughs out a puff; heavy and up roll a ring of smoke out round the feet,
-- ultimates send a column of smoke up off them.
local function hitOn(victim: Model, pos: Vector3, mine: boolean, tier: string)
	do
		local root = FX.rootOf(victim)
		local p = if root then root.Position else pos
		if FX.detail(p, mine) <= 0 then
			return
		end
		local s = TIER_SIZE[tier] or 1.2
		local c = fakeCtx(victim, mine, p)
		local prev = FX.others
		FX.others = not mine
		local torso = FX.partOf(victim, "UpperTorso")
		local chest = if torso then torso.Position else p + UP * 0.8
		flash(c, chest, 2.4 * s, 0.13, s >= 1.5)
		emit(c, chest, BURST_UP, math.floor(4 + 2 * s), LIT_SEQ, 3.2 * s, UP, launch(2.6 * s, 3.5))
		emit(c, chest, BURST_UP_SOOT, 2, SOOT, 3.6 * s, UP, launch(2.2 * s, 3.5))
		emit(c, chest, HOT, 2, HOT_SEQ, 2.4 * s, UP, launch(2 * s, 3))
		embers(c, chest, math.floor(6 * s), 16 + 4 * s, 0.4)
		overBody(c, victim, RAW_SOOT, 0.4, 0.55 + 0.15 * s)
		local now = FX.now()
		local fresh = now - (clingAt[victim] or -10) > 0.6
		if fresh then
			clingAt[victim] = now
		end
		-- smoke clinging and curling off the body
		every(c, if fresh then 0.9 + 0.25 * s else 0, 0.06, function(e)
			local part = FX.partOf(victim, BODY[math.random(1, #BODY)])
			if part then
				emit(
					c,
					part.Position + VolumeFX.dir() * 0.4,
					WISP,
					1,
					SOOT,
					(1.4 + 0.5 * s) * (1 - 0.4 * e)
				)
			end
		end)
		-- the cough: a puff out of the head a moment later
		later(0.22, function()
			local head = FX.partOf(victim, "Head")
			if head and fresh then
				local look = ArtKit.flat(head.CFrame.LookVector)
				emit(
					c,
					head.Position + look * 0.8,
					BLAST,
					2,
					LIT_SEQ,
					2.2 * math.sqrt(s),
					look,
					launch(2.4, 3.5)
				)
				emit(
					c,
					head.Position + look * 0.8,
					BLAST_SOOT,
					1,
					SOOT,
					2.5 * math.sqrt(s),
					look,
					launch(2, 3.5)
				)
			end
		end)
		if s >= 1.5 then
			local g = FX.ground(p, victim)
			roll(c, g, 0.8, 3.5 * s, 2.4 * s, 10)
			emberRing(c, g, 0.8, math.floor(8 * s), 10 * s, 0.4)
		end
		if s >= 2 then
			emit(c, chest, BLAST, 4, LIT_SEQ, 5, UP, launch(9, 3.5))
			emit(c, chest, BLAST_SOOT, 2, SOOT, 5.6, UP, launch(8, 3.5))
		end
		if FX.isMine(victim) then
			FX.shake(0.3 * s)
			FX.flash(RAW_SOOT, 0.08 * s, 0.4)
		end
		FX.others = prev
	end
end

local function hit(victim: Model, _spec: Spec?, pos: Vector3, mine: boolean, tier: string)
	local ok, err = pcall(hitOn :: any, victim, pos, mine, tier)
	if not ok then
		oops("hit", err)
	end
end

-- ------------------------------------------------------------------ phase (a hit passes through the Smoke user)

-- The body dissolves into smoke for a moment: it is hidden, a puff of smoke in its shape blows apart sideways, a ring
-- of smoke puffs out round the chest, embers; then the smoke is drawn back in and the body is solid again.
local function phaseOut(model: Model, p: Vector3)
	local mine = FX.isMine(model)
	local c = fakeCtx(model, mine, p)
	local prev = FX.others
	FX.others = not mine
	local ok, err = pcall(function()
		local torso = FX.partOf(model, "UpperTorso")
		local chest = if torso then torso.Position else p + UP * 0.8
		ArtKit.hide(model, 0.34)
		for _, name in BODY do
			local part = FX.partOf(model, name)
			if part then
				local out = part.Position - chest
				local d = if out.Magnitude > 0.2 then out.Unit else VolumeFX.dir()
				emit(
					c,
					part.Position,
					PUFF,
					1,
					LIT_SEQ,
					rnd(2.8, 3.4),
					(d + VolumeFX.dir() * 0.4).Unit,
					launch(rnd(1.4, 2.6), 3.5)
				)
			end
		end
		emit(c, chest, BURST_SOOT, 3, SOOT, 3.2, nil, launch(2, 3.5))
		vortex(c, { at = chest, axis = UP, r0 = 0.8, r1 = 4.2, travel = 0.6, size = 2.4, n = 10 })
		embers(c, chest, 8, 14, 0.3)
		later(0.2, function()
			gather(c, chest, 3.2, 8, 2.2)
		end)
		later(0.34, function()
			overBody(c, model, RAW_HAZE, 0.3, 0.35)
		end)
	end)
	FX.others = prev
	if not ok then
		oops("phase", err)
	end
end

local function effect(id: string, p: Vector3, target: Instance?): boolean
	if id ~= "phase" then
		return false
	end
	if target and target:IsA("Model") then
		phaseOut(target, p)
	end
	return true
end

-- ------------------------------------------------------------------ the module

local MOVES: { [string]: (Ctx) -> () } = {
	smoke_fist = smokeFist,
	smoke_screen = smokeScreen,
	choking_fog = chokingFog,
	smog_titan = smogTitan,
	smoke_ride = smokeRide,
}

local Smoke: ArtsRegistry.ArtModule = {
	cast = function(c: Ctx)
		local fn = MOVES[c.spec.id]
		if fn then
			local ok, err = pcall(fn :: any, c)
			if not ok then
				oops(`cast {c.spec.id}`, err)
			end
		end
	end,
	m1 = function(c: Ctx)
		local ok, err = pcall(m1 :: any, c)
		if not ok then
			oops("m1", err)
		end
	end,
	effect = effect,
	hit = hit,
}

return Smoke
