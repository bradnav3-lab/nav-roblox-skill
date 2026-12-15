--!strict
-- FXTemplates: the particle templates and signature palettes every effect shares (bible Section 15).
-- Textures are the built-in placeholders in FX.TEX until the 2D Art Pass (art/vfx/TEXTURES.md lists the
-- final sheets each template will get). Colors come from the caller (palettes tint grayscale textures).

local FX = require(script.Parent.FX)

local T = {}
local TEX = FX.TEX
local curve = FX.curve

export type Palette = { core: Color3, mid: Color3, edge: Color3 }

-- Section 15 signature palettes (core, mid, edge). Earth's core is the ground's own color at runtime.
T.PALETTES = {
	tide = {
		core = Color3.fromHex("#E8FBFF"),
		mid = Color3.fromHex("#39C6F4"),
		edge = Color3.fromHex("#0A4F9E"),
	},
	ice = {
		core = Color3.fromHex("#FFFFFF"),
		mid = Color3.fromHex("#A8E6FF"),
		edge = Color3.fromHex("#3F7FBF"),
	},
	stone = {
		core = Color3.fromHex("#E2CFA6"),
		mid = Color3.fromHex("#C9A46A"),
		edge = Color3.fromHex("#6B4F2A"),
	},
	flame = {
		core = Color3.fromHex("#FFF6D5"),
		mid = Color3.fromHex("#FF8A1F"),
		edge = Color3.fromHex("#B3260E"),
	},
	gust = {
		core = Color3.fromHex("#FFFFFF"),
		mid = Color3.fromHex("#CFF7EE"),
		edge = Color3.fromHex("#7FB8B0"),
	},
	spirit = {
		core = Color3.fromHex("#FFFFFF"),
		mid = Color3.fromHex("#9AF0FF"),
		edge = Color3.fromHex("#7B4DFF"),
	},
	steel = {
		core = Color3.fromHex("#FFFFFF"),
		mid = Color3.fromHex("#D6E2F0"),
		edge = Color3.fromHex("#7D8CA3"),
	},
	strike = {
		core = Color3.fromHex("#FFF8E8"),
		mid = Color3.fromHex("#FFE3A8"),
		edge = Color3.fromHex("#C98A3A"),
	},
	-- Phase 2a powers (bible Section 15 where it lists them; Smoke, Cloud and River Serpent follow its rule:
	-- cores bright and a little desaturated, mids carry the hue, edges darker and hue-shifted)
	sand = {
		core = Color3.fromHex("#F6E7B9"),
		mid = Color3.fromHex("#D9B26F"),
		edge = Color3.fromHex("#8A6A3A"),
	},
	smoke = {
		core = Color3.fromHex("#E9E3DC"),
		mid = Color3.fromHex("#8E8580"),
		edge = Color3.fromHex("#3C3633"),
	},
	cloud = {
		core = Color3.fromHex("#FFFFFF"),
		mid = Color3.fromHex("#E6EFF9"),
		edge = Color3.fromHex("#9FB4CC"),
	},
	lightning = {
		core = Color3.fromHex("#FFFFFF"),
		mid = Color3.fromHex("#FFE14D"),
		edge = Color3.fromHex("#FF9F1C"),
	},
	river_serpent = {
		core = Color3.fromHex("#E6FBFF"),
		mid = Color3.fromHex("#2FB8CF"),
		edge = Color3.fromHex("#0B5A80"),
	},
	ghostfire = {
		core = Color3.fromHex("#F6FFE6"),
		mid = Color3.fromHex("#B8FF5C"),
		edge = Color3.fromHex("#3E7A12"),
	},
	meteor = {
		core = Color3.fromHex("#FFF3B0"),
		mid = Color3.fromHex("#FF7A1A"),
		edge = Color3.fromHex("#8C1500"),
	},
	-- Phase 2b powers (bible Section 15 lists Abyss, Lava and Sound; Bubble is the water family a shade lighter,
	-- Tempest a greyer storm water, Lodestone a cold steel glow over iron, Phoenix red-gold)
	bubble = {
		core = Color3.fromHex("#F2FDFF"),
		mid = Color3.fromHex("#7FDCF7"),
		edge = Color3.fromHex("#2A8FC9"),
	},
	lodestone = {
		core = Color3.fromHex("#EAF2FF"),
		mid = Color3.fromHex("#7FA6E6"),
		edge = Color3.fromHex("#3A4150"),
	},
	sound = {
		core = Color3.fromHex("#F0E6FF"),
		mid = Color3.fromHex("#B48CFF"),
		edge = Color3.fromHex("#6B4FB8"),
	},
	abyss = {
		core = Color3.fromHex("#BFF6FF"),
		mid = Color3.fromHex("#1B7FA6"),
		edge = Color3.fromHex("#06243D"),
	},
	lava = {
		core = Color3.fromHex("#FFF3B0"),
		mid = Color3.fromHex("#FF7A1A"),
		edge = Color3.fromHex("#8C1500"),
	},
	tempest = {
		core = Color3.fromHex("#EAF6FF"),
		mid = Color3.fromHex("#4F9FD0"),
		edge = Color3.fromHex("#1D3F66"),
	},
	phoenix = {
		core = Color3.fromHex("#FFF4C8"),
		mid = Color3.fromHex("#FF9A26"),
		edge = Color3.fromHex("#D6261A"),
	},
} :: { [string]: Palette }

-- Fire's hot tone between the core and the mid (2026-11-04): flames and bursts start here instead of the core, so
-- they stay fire-coloured over a bright sky (fireRamp in PowerFX).
T.FIRE_HOT = Color3.fromHex("#FFC23A")

-- the element each power draws with (an element's M1 chain looks like its family)
T.POWER_OF_ELEMENT = { water = "tide", earth = "stone", fire = "flame", air = "gust" }

-- Bursts -------------------------------------------------------------------------------------------

-- A bright star on the contact frame (layer 3 core).
T.flash = {
	texture = TEX.core,
	life = NumberRange.new(0.08, 0.12),
	speed = NumberRange.new(0),
	size = curve({ 0, 1.5 }, { 0.3, 4 }, { 1, 5 }),
	transparency = curve({ 0, 0 }, { 0.6, 0.3 }, { 1, 1 }),
	light = 1,
	rotSpeed = NumberRange.new(0),
	zOffset = 1,
} :: FX.Template

-- Streak sparks flying out of a hit (layer 5): velocity-stretched, hard drag.
T.sparks = {
	texture = TEX.spark,
	life = NumberRange.new(0.14, 0.3),
	speed = NumberRange.new(28, 55),
	size = curve({ 0, 0.35 }, { 1, 0 }),
	transparency = curve({ 0, 0 }, { 0.7, 0.2 }, { 1, 1 }),
	drag = 9,
	orientation = Enum.ParticleOrientation.VelocityParallel,
	squash = curve({ 0, 2.2 }, { 1, 1 }),
	light = 1,
	zOffset = 2,
	rotSpeed = NumberRange.new(0),
} :: FX.Template

-- A flat expanding shock puff (the textured ring under an impact).
T.shockPuff = {
	texture = TEX.shock,
	life = NumberRange.new(0.2, 0.26),
	speed = NumberRange.new(0),
	size = curve({ 0, 0.5 }, { 1, 9 }),
	transparency = curve({ 0, 0.1 }, { 1, 1 }),
	light = 1,
	rotSpeed = NumberRange.new(0),
	zOffset = 0.5,
} :: FX.Template

-- Particles pulled inward to a point (anticipation: power gathering in a hand).
T.gather = {
	texture = TEX.glow,
	life = NumberRange.new(0.25, 0.35),
	speed = NumberRange.new(10, 16),
	size = curve({ 0, 0.1 }, { 0.5, 0.45 }, { 1, 0.05 }),
	transparency = curve({ 0, 1 }, { 0.3, 0.2 }, { 1, 0.6 }),
	inOut = Enum.ParticleEmitterShapeInOut.Inward,
	shape = Enum.ParticleEmitterShape.Sphere,
	shapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
	light = 1,
	zOffset = 1,
} :: FX.Template

-- A soft held glow (cores of orbs, charging hands).
T.glow = {
	texture = TEX.glow,
	life = NumberRange.new(0.25, 0.3),
	speed = NumberRange.new(0),
	size = curve({ 0, 1 }, { 1, 2.6 }),
	transparency = curve({ 0, 0.3 }, { 1, 1 }),
	light = 1,
	rotSpeed = NumberRange.new(0),
} :: FX.Template

-- Twinkles (ice, spirit, parry): random-mode stars that pop and vanish.
T.twinkle = {
	-- a four-point glint (the star sheet, 2026-11-04): ice sparkle, status shimmer
	texture = FX.tex("star"),
	life = NumberRange.new(0.35, 0.7),
	speed = NumberRange.new(0.5, 3),
	size = curve({ 0, 0 }, { 0.2, 0.8 }, { 1, 0 }),
	transparency = curve({ 0, 0 }, { 1, 0.4 }),
	light = 1,
	zOffset = 2,
} :: FX.Template

-- Water ---------------------------------------------------------------------------------------------

T.droplets = {
	texture = TEX.glow,
	life = NumberRange.new(0.25, 0.4),
	speed = NumberRange.new(18, 34),
	size = curve({ 0, 0.45 }, { 1, 0.1 }),
	transparency = curve({ 0, 0.05 }, { 0.8, 0.3 }, { 1, 1 }),
	accel = Vector3.new(0, -40, 0),
	drag = 1.5,
	orientation = Enum.ParticleOrientation.VelocityParallel,
	squash = curve({ 0, 0.8 }, { 1, 0.2 }),
	light = 0.45,
	brightness = 1.4,
	zOffset = 1.5,
	rotSpeed = NumberRange.new(0),
} :: FX.Template

T.mist = {
	texture = TEX.puff,
	life = NumberRange.new(0.6, 1.1),
	speed = NumberRange.new(2, 7),
	size = curve({ 0, 2.5 }, { 1, 6 }),
	transparency = curve({ 0, 0.65 }, { 0.4, 0.75 }, { 1, 1 }),
	drag = 3,
	accel = Vector3.new(0, 1.5, 0),
	light = 0.15,
	zOffset = -1.5,
} :: FX.Template

T.foam = {
	texture = TEX.spark,
	life = NumberRange.new(0.3, 0.55),
	speed = NumberRange.new(8, 16),
	size = curve({ 0, 0.5 }, { 1, 0 }),
	transparency = curve({ 0, 0.1 }, { 1, 1 }),
	spread = Vector2.new(90, 90),
	accel = Vector3.new(0, -10, 0),
	drag = 4,
	light = 0.6,
	zOffset = 1,
} :: FX.Template

-- Ice -----------------------------------------------------------------------------------------------

T.chips = {
	-- chips of ice (the ice_chip sheet, 2026-11-04): a sharp shard lit on one facet, dark on another
	texture = FX.tex("ice_chip"),
	life = NumberRange.new(0.35, 0.6),
	speed = NumberRange.new(16, 30),
	size = curve({ 0, 0.6 }, { 1, 0.2 }),
	transparency = curve({ 0, 0 }, { 0.8, 0.2 }, { 1, 1 }),
	accel = Vector3.new(0, -50, 0),
	drag = 2,
	rotSpeed = NumberRange.new(-400, 400),
	light = 0.5,
	zOffset = 1.5,
} :: FX.Template

T.frostMist = {
	-- cold mist rolling low (the spray sheet's soft puff and specks, tinted white)
	texture = FX.tex("spray"),
	flip = { grid = 4, mode = Enum.ParticleFlipbookMode.OneShot },
	life = NumberRange.new(0.8, 1.4),
	speed = NumberRange.new(1, 4),
	size = curve({ 0, 2.2 }, { 1, 5.5 }),
	transparency = curve({ 0, 0.35 }, { 1, 1 }),
	drag = 2,
	accel = Vector3.new(0, -1, 0),
	light = 0.3,
	zOffset = -1.5,
} :: FX.Template

-- Earth ---------------------------------------------------------------------------------------------

T.dust = {
	-- the dust sheet (2026-11-04): a billow lit from the top left that spreads low and hangs as it breaks up
	texture = FX.tex("dust"),
	flip = { grid = 4, mode = Enum.ParticleFlipbookMode.OneShot },
	life = NumberRange.new(0.7, 1.1),
	speed = NumberRange.new(5, 12),
	size = curve({ 0, 2 }, { 1, 5.5 }),
	transparency = curve({ 0, 0.1 }, { 0.7, 0.25 }, { 1, 1 }),
	rotation = NumberRange.new(-20, 20),
	rotSpeed = NumberRange.new(-15, 15),
	drag = 4,
	accel = Vector3.new(0, 1.5, 0),
	light = 0,
	zOffset = -1,
} :: FX.Template

T.dustSoft = {
	-- the earth lab's dust (2026-11-05): the same billow, but it swells in thin and rolls out low instead of popping
	-- in solid, and hangs longer (dust in the air, not a picture of a cloud); the rocks carry the hit. (The quick
	-- check: at 1.1 to 1.7 s a combo's dust piled up into a haze round the fighter.)
	texture = FX.tex("dust"),
	flip = { grid = 4, mode = Enum.ParticleFlipbookMode.OneShot },
	life = NumberRange.new(0.9, 1.3),
	speed = NumberRange.new(4, 9),
	size = curve({ 0, 2.4 }, { 1, 7 }),
	transparency = curve({ 0, 0.8 }, { 0.18, 0.4 }, { 0.6, 0.5 }, { 1, 1 }),
	rotation = NumberRange.new(-20, 20),
	rotSpeed = NumberRange.new(-10, 10),
	drag = 3,
	accel = Vector3.new(0, 0.6, 0),
	light = 0,
	zOffset = -1,
} :: FX.Template

T.pebbles = {
	-- four chunky rock chips lit from above (the pebble sheet, 2x2, a random one per particle)
	texture = FX.tex("pebble"),
	flip = { grid = 2, mode = Enum.ParticleFlipbookMode.Random },
	life = NumberRange.new(0.45, 0.8),
	speed = NumberRange.new(14, 28),
	size = curve({ 0, 0.6 }, { 1, 0.45 }),
	transparency = curve({ 0, 0 }, { 0.85, 0 }, { 1, 1 }),
	accel = Vector3.new(0, -70, 0),
	drag = 0.5,
	rotSpeed = NumberRange.new(-300, 300),
	light = 0,
	zOffset = 1,
} :: FX.Template

-- Fire ----------------------------------------------------------------------------------------------

T.flames = {
	texture = TEX.fire,
	life = NumberRange.new(0.3, 0.55),
	speed = NumberRange.new(4, 10),
	size = curve({ 0, 1.6 }, { 0.5, 1.2 }, { 1, 0.2 }),
	transparency = curve({ 0, 0.1 }, { 0.7, 0.35 }, { 1, 1 }),
	accel = Vector3.new(0, 12, 0),
	drag = 2,
	rotSpeed = NumberRange.new(-120, 120),
	light = 1,
	zOffset = 0.5,
} :: FX.Template

T.embers = {
	texture = TEX.ember,
	life = NumberRange.new(0.5, 1.0),
	speed = NumberRange.new(8, 20),
	size = curve({ 0, 0.3 }, { 1, 0 }),
	transparency = curve({ 0, 0 }, { 1, 1 }),
	accel = Vector3.new(0, 9, 0),
	drag = 2.5,
	orientation = Enum.ParticleOrientation.VelocityParallel,
	squash = curve({ 0, 1.2 }, { 1, 0.5 }),
	light = 1,
	zOffset = 2,
	rotSpeed = NumberRange.new(0),
} :: FX.Template

T.smoke = {
	texture = TEX.smoke,
	life = NumberRange.new(0.8, 1.4),
	speed = NumberRange.new(2, 6),
	size = curve({ 0, 2 }, { 1, 6 }),
	transparency = curve({ 0, 0.55 }, { 1, 1 }),
	drag = 2,
	accel = Vector3.new(0, 5, 0),
	light = 0,
	zOffset = -2,
} :: FX.Template

-- Air -----------------------------------------------------------------------------------------------

T.windDust = {
	-- dust swept along by wind (the dust sheet, fainter and flatter than a stamp's)
	texture = FX.tex("dust"),
	flip = { grid = 4, mode = Enum.ParticleFlipbookMode.OneShot },
	life = NumberRange.new(0.4, 0.7),
	speed = NumberRange.new(16, 26),
	size = curve({ 0, 1.2 }, { 1, 3.4 }),
	transparency = curve({ 0, 0.35 }, { 1, 1 }),
	spread = Vector2.new(180, 8),
	drag = 5,
	light = 0,
	zOffset = -1,
} :: FX.Template

T.swirl = {
	-- an air swirl (the swirl sheet): a hard curling stroke that spins open and fades
	texture = FX.tex("swirl"),
	life = NumberRange.new(0.25, 0.35),
	speed = NumberRange.new(0),
	size = curve({ 0, 1 }, { 1, 4 }),
	transparency = curve({ 0, 0.1 }, { 0.6, 0.3 }, { 1, 1 }),
	rotSpeed = NumberRange.new(500, 700),
	light = 0.3,
	brightness = 1.2,
	zOffset = 1,
} :: FX.Template

-- ------------------------------------------------------------------ air (Gust, 2026-11-04)
-- Wind lines flying with the air (layer 5): thin streaks along their flight, quick and light.
T.windStreak = {
	texture = FX.tex("streak"),
	life = NumberRange.new(0.18, 0.32),
	speed = NumberRange.new(30, 55),
	size = curve({ 0, 0.5 }, { 0.5, 0.7 }, { 1, 0 }),
	spread = Vector2.new(14, 14),
	drag = 3,
	rotation = NumberRange.new(0),
	rotSpeed = NumberRange.new(0),
	orientation = Enum.ParticleOrientation.VelocityParallel,
	squash = curve({ 0, -2 }, { 1, -1 }),
	light = 0.4,
	brightness = 1.5,
	zOffset = 1.5,
} :: FX.Template

-- A burst of air (layer 3): a soft puff with swirl lines inside it that spin open and thin out fast.
T.gustPuff = {
	texture = FX.tex("gust_puff"),
	flip = { grid = 4, mode = Enum.ParticleFlipbookMode.OneShot },
	life = NumberRange.new(0.32, 0.45),
	speed = NumberRange.new(0.5, 2),
	size = curve({ 0, 2.5 }, { 1, 7 }),
	transparency = curve({ 0, 0 }, { 0.8, 0.1 }, { 1, 1 }),
	rotation = NumberRange.new(0, 360),
	rotSpeed = NumberRange.new(-120, 120),
	light = 0.2,
	brightness = 1.2,
	zOffset = 0.5,
} :: FX.Template

-- Air drawn in to a palm during a wind-up: streaks flying inward (emit across an area, Inward).
T.windGather = {
	texture = FX.tex("streak"),
	life = NumberRange.new(0.18, 0.26),
	speed = NumberRange.new(10, 14),
	size = curve({ 0, 0.2 }, { 0.5, 0.45 }, { 1, 0.1 }),
	spread = Vector2.new(0, 0),
	shape = Enum.ParticleEmitterShape.Sphere,
	shapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
	inOut = Enum.ParticleEmitterShapeInOut.Inward,
	orientation = Enum.ParticleOrientation.VelocityParallel,
	rotSpeed = NumberRange.new(0),
	light = 0.4,
	brightness = 1.6,
	zOffset = 1,
} :: FX.Template

-- Statuses ------------------------------------------------------------------------------------------

T.drips = {
	texture = TEX.glow,
	life = NumberRange.new(0.4, 0.6),
	speed = NumberRange.new(0, 1),
	size = curve({ 0, 0.2 }, { 1, 0.15 }),
	transparency = curve({ 0, 0.2 }, { 1, 1 }),
	accel = Vector3.new(0, -30, 0),
	light = 0.3,
	direction = Enum.NormalId.Bottom,
} :: FX.Template

T.spirit = {
	texture = TEX.glow,
	life = NumberRange.new(0.7, 1.0),
	speed = NumberRange.new(2, 5),
	size = curve({ 0, 0.8 }, { 1, 0 }),
	transparency = curve({ 0, 0.1 }, { 1, 1 }),
	accel = Vector3.new(0, 6, 0),
	drag = 1,
	light = 1,
} :: FX.Template

-- Fire on the VFX sheets (art/vfx/make_textures.py, reworked 2026-11-03) -------------------------------
-- Additive cores sit over a normal-blend body in the edge red so the fire keeps its shape against a bright
-- sky; embers are streaks stretched along their flight; bursts bloom and burn away (OneShot sheets).

local LOOP = Enum.ParticleFlipbookMode.Loop
local ONESHOT = Enum.ParticleFlipbookMode.OneShot

-- A flame tongue licking upward (layer 3): the 8x8 loop, random start frame.
T.fireTongue = {
	texture = FX.tex("flame"),
	flip = { grid = 8, mode = LOOP, fps = 30, random = true },
	life = NumberRange.new(0.35, 0.6),
	speed = NumberRange.new(3, 7),
	size = curve({ 0, 0.9 }, { 0.2, 2.3 }, { 1, 1.1 }),
	transparency = curve({ 0, 0.55 }, { 0.12, 0 }, { 0.7, 0.05 }, { 1, 1 }),
	spread = Vector2.new(18, 18),
	accel = Vector3.new(0, 14, 0),
	drag = 2,
	rotation = NumberRange.new(-12, 12),
	rotSpeed = NumberRange.new(-25, 25),
	light = 0.7, -- part additive: fully additive washed the orange out to cream over a bright sky
	brightness = 1.4,
	zOffset = 0.5,
} :: FX.Template

-- The same tongues as a dark body behind the core (normal blend, edge red): shape and contrast.
T.fireBody = {
	texture = FX.tex("flame"),
	flip = { grid = 8, mode = LOOP, fps = 30, random = true },
	life = NumberRange.new(0.4, 0.65),
	speed = NumberRange.new(3, 6),
	size = curve({ 0, 1.2 }, { 0.25, 2.8 }, { 1, 1.4 }),
	transparency = curve({ 0, 0.7 }, { 0.15, 0.2 }, { 0.75, 0.3 }, { 1, 1 }),
	spread = Vector2.new(22, 22),
	accel = Vector3.new(0, 12, 0),
	drag = 2,
	rotation = NumberRange.new(-12, 12),
	rotSpeed = NumberRange.new(-20, 20),
	light = 0,
	zOffset = -0.5,
} :: FX.Template

-- A fire burst (layer 3): blooms, breaks into tongues and burns away over its life (4x4 OneShot).
T.fireBurst = {
	texture = FX.tex("burst"),
	flip = { grid = 4, mode = ONESHOT },
	life = NumberRange.new(0.36, 0.48),
	speed = NumberRange.new(1, 4),
	size = curve({ 0, 2.6 }, { 0.4, 5 }, { 1, 5.8 }),
	transparency = curve({ 0, 0 }, { 0.85, 0 }, { 1, 1 }),
	spread = Vector2.new(180, 180),
	rotation = NumberRange.new(0, 360),
	rotSpeed = NumberRange.new(-40, 40),
	accel = Vector3.new(0, 6, 0),
	light = 0.25, -- mostly normal blend: over a bright sky an additive burst reads as a cream cloud
	brightness = 1.5,
	zOffset = 1,
} :: FX.Template

-- Smoke off fire (layer 2): dark billows that swell and thin (4x4 OneShot, normal blend).
T.fireSmoke = {
	texture = FX.tex("smoke"),
	flip = { grid = 4, mode = ONESHOT },
	life = NumberRange.new(0.9, 1.5),
	speed = NumberRange.new(2, 5),
	size = curve({ 0, 2.4 }, { 1, 6.5 }),
	transparency = curve({ 0, 0.3 }, { 0.6, 0.45 }, { 1, 1 }),
	spread = Vector2.new(50, 50),
	accel = Vector3.new(0, 5, 0),
	drag = 1.5,
	rotation = NumberRange.new(0, 360),
	rotSpeed = NumberRange.new(-30, 30),
	light = 0,
	zOffset = -1.5,
} :: FX.Template

-- Embers (layer 5): thin streaks stretched along their flight, rising as they cool.
T.fireEmber = {
	texture = FX.tex("streak"),
	life = NumberRange.new(0.3, 0.8),
	speed = NumberRange.new(18, 36),
	size = curve({ 0, 0.45 }, { 1, 0 }),
	spread = Vector2.new(180, 180),
	accel = Vector3.new(0, 12, 0),
	drag = 3,
	rotation = NumberRange.new(0),
	rotSpeed = NumberRange.new(0),
	orientation = Enum.ParticleOrientation.VelocityParallel,
	light = 1,
	brightness = 2,
	zOffset = 1.5,
} :: FX.Template

-- A four-point glint on the contact frame (layer 5).
T.fireStar = {
	texture = FX.tex("star"),
	life = NumberRange.new(0.14, 0.22),
	speed = NumberRange.new(0),
	size = curve({ 0, 0.5 }, { 0.3, 3.2 }, { 1, 0 }),
	rotation = NumberRange.new(-20, 20),
	rotSpeed = NumberRange.new(0),
	light = 1,
	brightness = 2,
	zOffset = 2,
} :: FX.Template

-- The anime contact flash (layer 3): sharp rays from a hot center, two or three frames.
T.fireImpact = {
	texture = FX.tex("impact"),
	life = NumberRange.new(0.09, 0.12),
	speed = NumberRange.new(0),
	size = curve({ 0, 3 }, { 1, 8 }),
	transparency = curve({ 0, 0 }, { 0.6, 0.1 }, { 1, 1 }),
	rotation = NumberRange.new(0, 360),
	rotSpeed = NumberRange.new(0),
	light = 1,
	brightness = 1.6,
	zOffset = 2,
} :: FX.Template

-- A soft hot glow (layer 3 or 6): cores and gathering heat.
T.fireGlow = {
	texture = FX.tex("glow"),
	life = NumberRange.new(0.18, 0.26),
	speed = NumberRange.new(0),
	size = curve({ 0, 2 }, { 1, 5 }),
	transparency = curve({ 0, 0.2 }, { 1, 1 }),
	rotSpeed = NumberRange.new(0),
	light = 1,
	brightness = 2,
	zOffset = 0,
} :: FX.Template

-- Heat drawn in to a hand during a wind-up: streaks of fire flying inward (emit across an area, Inward). Streaks
-- along their flight, not round sparks: round ones read as white balls over a bright sky (2026-11-04).
T.fireGather = {
	texture = FX.tex("streak"),
	life = NumberRange.new(0.2, 0.3),
	speed = NumberRange.new(7, 10), -- about the emitting sphere's radius over a life: they stop at the hand
	size = curve({ 0, 0.2 }, { 0.5, 0.6 }, { 1, 0.1 }),
	spread = Vector2.new(0, 0),
	shape = Enum.ParticleEmitterShape.Sphere,
	shapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
	inOut = Enum.ParticleEmitterShapeInOut.Inward,
	orientation = Enum.ParticleOrientation.VelocityParallel,
	rotation = NumberRange.new(0), -- along the flight (unset, the toolkit rolls them at random)
	rotSpeed = NumberRange.new(0),
	light = 1,
	brightness = 2,
	zOffset = 1,
} :: FX.Template

-- ------------------------------------------------------------------ water (Tide, 2026-11-04)
-- The water sheets (art/vfx/make_textures.py): a splat that bursts into lobes and drops, drops flying head
-- first, a mist puff. Normal blend (LightEmission 0) so water keeps its body against a bright sky; the hard
-- highlights live in the sheets.

-- A water burst on a contact or landing (layer 3): the splat blooms, its lobes break into drops and fall.
T.waterSplash = {
	texture = FX.tex("splash"),
	flip = { grid = 4, mode = ONESHOT },
	life = NumberRange.new(0.34, 0.44),
	speed = NumberRange.new(0.5, 2),
	size = curve({ 0, 2.4 }, { 0.35, 4.6 }, { 1, 5.4 }),
	transparency = curve({ 0, 0 }, { 0.85, 0 }, { 1, 1 }),
	spread = Vector2.new(180, 180),
	rotation = NumberRange.new(0, 360),
	rotSpeed = NumberRange.new(-30, 30),
	accel = Vector3.new(0, -6, 0),
	light = 0,
	brightness = 1.15,
	zOffset = 1,
} :: FX.Template

-- Drops flung off water (layer 5): head first along their flight, falling fast (bible: gravity -40).
T.waterDrop = {
	texture = FX.tex("droplet"),
	life = NumberRange.new(0.35, 0.6),
	speed = NumberRange.new(16, 30),
	size = curve({ 0, 0.55 }, { 0.7, 0.4 }, { 1, 0 }),
	spread = Vector2.new(180, 180),
	accel = Vector3.new(0, -55, 0),
	drag = 1,
	rotation = NumberRange.new(0),
	rotSpeed = NumberRange.new(0),
	orientation = Enum.ParticleOrientation.VelocityParallel,
	squash = curve({ 0, -0.3 }, { 1, 0.2 }),
	light = 0,
	brightness = 1.2,
	zOffset = 1.5,
} :: FX.Template

-- Mist and spray (layer 2): a soft puff with drops through it that swells and drifts off.
T.waterSpray = {
	texture = FX.tex("spray"),
	flip = { grid = 4, mode = ONESHOT },
	life = NumberRange.new(0.6, 0.9),
	speed = NumberRange.new(2, 5),
	size = curve({ 0, 2.2 }, { 1, 6 }),
	transparency = curve({ 0, 0.15 }, { 0.7, 0.35 }, { 1, 1 }),
	spread = Vector2.new(60, 60),
	rotation = NumberRange.new(0, 360),
	rotSpeed = NumberRange.new(-20, 20),
	accel = Vector3.new(0, 1, 0),
	drag = 2,
	light = 0,
	zOffset = -1,
} :: FX.Template

-- Water drawn in to a hand during a wind-up: drops flying inward (emit across an area, Inward).
T.waterGather = {
	texture = FX.tex("droplet"),
	life = NumberRange.new(0.2, 0.3),
	speed = NumberRange.new(7, 11),
	size = curve({ 0, 0.2 }, { 0.5, 0.42 }, { 1, 0.1 }),
	spread = Vector2.new(0, 0),
	shape = Enum.ParticleEmitterShape.Sphere,
	shapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
	inOut = Enum.ParticleEmitterShapeInOut.Inward,
	orientation = Enum.ParticleOrientation.VelocityParallel,
	rotSpeed = NumberRange.new(0),
	light = 0,
	brightness = 1.3,
	zOffset = 1,
} :: FX.Template

return T
