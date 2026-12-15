# 2. Building an effect, the way Sand, Flame and Meteor were built

The code is in `reference/luau/`. Read `arts/Sand.luau` (1,373 lines, the newest) next to this page; `arts/Flame.luau`
is the example every later power copied; `arts/Meteor.luau` is the biggest.

## The runtime in one paragraph

All of it is client-side: the server decides hits and damage, every screen draws the effects itself.

| Module | What it is |
|---|---|
| `FX` | The low level: meshes that grow, move, recolour and fade (`FX.mesh`), particle bursts (`FX.emit`), beams, ribbons, tickers on effect time (`FX.tick`, `FX.after`), short lights, the ground under a point (`FX.ground`), and the screen: `shake`, `fovKick`, `fovPull`, `dim`, `flash`, `impactFrames`, `hitstop`, `setTimeScale`. Pooled, scaled by the device's quality (`FX.quality`, `FX.count`). |
| `FXTemplates` | Particle templates (flipbooks, sparks, smoke sheets) and the `Palette` type. |
| `ArtKit` | The camera and screen grammar every power shares, and nothing a power is known by: `cue`, `every`, `pulses` (when each pulse of a multi-hit move lands), `root`, `hands`, `chest`, `basis` (forward and right), `ground`, `seen` (is this point near enough to draw), `n` (a count scaled by quality and distance), `punch` (the screen beat by tier), `charge` (the gathering glow), `dim`, `bloom`, `impactFrames`, `ring`, `dome`, `groundWave`, `bolt`, `crater`, `flare`, `hide` / `reveal` (the caster's body during a transform). |
| `ArtTools` | The plumbing: `kit("<Name>")` returns `guard`, `cue`, `tick`, `every`, each wrapped so an error in an effect warns `[<Name>]` and never breaks casting; `staged` (one mesh through rise, hold, sink); `along` (pieces laid down a moving limb at any frame rate); `lobVel` / `landTime` (thrown things land where they should); `groundAt`, `isWater`; `fakeCtx` (drawing outside a cast); `bodyFlash`; `carrier`; `aimed`; `rnd`; `TIER_SIZE`. |
| `VolumeFX` | Real 3D puffs: a sphere or kit mesh that flies, grows, shrinks, recolours through a list of colours and fades through a list of transparencies, with rise (negative = falls), drag and flicker. Fire, sand lumps, energy, sparks. Budget 260 alive x quality; `minor = true` for garnish, which is dropped first. |
| `WaterFX` | Real water and stone: `body` (a bendable glass tube with bones: jets, whips, waves), `sheet`, `drops` (that fall and splash), `wet` (a dark wet patch on the ground), `chunks` and `rocks` (real rock pieces that tumble, bounce and settle), `crown` (a splash played one mesh per frame). |
| `RopeFX` | Ropes and chains that swing. |
| `Detail` | The device's graphics tier, so `FX.quality` drops on a weak phone. |
| `ArtsRegistry` | The list of power modules and the contract each one meets (below). |
| `PactForms` | Transformation forms (a phoenix, a river serpent) posed bone by bone in code. |
| `BladeKit`, `StyleKit`, `RangedKit` (+ `*Looks`, `*Registry`) | The same idea for swords, fighting styles and ranged weapons: a small shared context; every class's shapes live in its own module (`reference/luau/blades/`, `styles/`, `ranged/`). |

The kit of 3D pieces every module draws with (flames, clouds, tori, domes, cracks, spikes, wisps, wings ...) is one
Roblox Model built in Blender by `reference/tools/vfx/build_artkit.py`; see `guide/10-new-game-setup.md` to build and
upload your own. `FX.mesh("ak_flame_b", ...)` draws a copy of a piece by name.

## What a power module gets and gives

A cast calls `Art.cast(c)` on every screen that can see it. `c` is a `Ctx`:

```lua
type Ctx = {
	model: Model,     -- the caster's character
	spec: Spec,       -- the move: id, hitAt, strikes, range, width, radius, angle, tier, projectile ...
	dir: Vector3,     -- the aim, flat
	point: Vector3,   -- the aimed point (for moves cast at a spot)
	late: number,     -- seconds this screen is late (a cue already past is skipped)
	mine: boolean,    -- this screen is the caster's (screen punches are mostly for the caster)
	pal: Palette,     -- the power's palette
}
```

`spec.hitAt` is the server's hit time, the same number the animation's `Hit` marker sits on and the sound recipe
is laid on. **The release lands exactly there.** `ArtKit.pulses(spec)` gives every pulse's time for a move that hits
more than once.

The module returns an `ArtsRegistry.ArtModule`:

| Field | When it runs |
|---|---|
| `cast(c)` | the five skills (Z X C V F): `c.spec.id` says which |
| `m1(c)` | each hit of the basic attack chain (`c.spec.index` 1 to 4; 4 is the finisher) |
| `flies`, `flight(move, d, p, pal, mine, others)` | moves that throw a projectile the server moves: draw on the part `p`; return `impact(at, endedOnFighter, hold)` and `stop()` |
| `hit(victim, spec?, at, mine, tier)` | a hit this power landed: the reaction on the victim's body, sized by tier |
| `effect(id, at, target?)` | server effects: `blink`, `phase`, `transform`, `form_end`, `shield_pop`, `heal` |
| `arc(points, at, caster, move)` | chain arcs the server traced point to point |
| `wall(part)` | a wall the server made for this power: hide the plain collider on this screen and draw your own |

Register it: one line in the `FILES` table inside `ArtsRegistry.luau` (power id -> module name).

## The shape of a module (Sand's, cut down)

```lua
--!strict
-- Sand (earth): what it is, in two lines. What it is NOT ("never burns and never comes from the sky").
--   lumps    solid Sand-material bodies thrown, poured and whipped (VolumeFX, opaque): they fall under gravity
--   billows  the kit's cloud mesh in opaque Sand material, gold above and umber beneath
--   dunes    mounds heaved up and left on the ground for seconds
--   glints   tiny pale-gold sparks of sunlight; a thin gold ring on the hard beats
--   soft     a little warm dust only, low and short
-- Motion: lash, roar, pour, pile, settle.

local ArtKit = require(script.Parent.Parent.ArtKit)
local ArtTools = require(script.Parent.Parent.ArtTools)
-- ... FX, FXTemplates, VolumeFX, WaterFX, ArtsRegistry

-- the palette: named colours, light to dark
local SUN = Color3.fromHex("#FFF2C4")    -- a glint
local GOLD = Color3.fromHex("#F4C768")   -- sunlit sand
local OCHRE = Color3.fromHex("#D69A3E")
local SIENNA = Color3.fromHex("#A8642C")
local UMBER = Color3.fromHex("#6A4222")  -- the shaded underside

local kit = ArtTools.kit("Sand")
local guard, cue, tick, every = kit.guard, kit.cue, kit.tick, kit.every

-- 1. the pieces (two or three, each a function)
local function lump(at, vel, size, life, grav, minor) ... end    -- VolumeFX.puff, Sand material, falls, shrinks to 15%
local function lobe(at, size, life, tone, drift, delay) ... end  -- ArtTools.staged("ak_cloud"), any way up, tumbling
local function billow(c, at, size, life, o) ... end              -- one lobe + 2 or 3 smaller ones, shaded by height
local function dune(c, g, r, hold, ...) ... end                  -- a mound that rises, lies, sinks

-- 2. the moves, each built only from those pieces
local function sandblast(c) ... end
local function desertStorm(c) ... end   -- the ultimate

-- 3. the surface
local MOVES = { sand_whip = sandWhip, sandblast = sandblast, quicksand_pit = quicksandPit,
	desert_storm = desertStorm, burrow_dash = burrowDash }

local Sand: ArtsRegistry.ArtModule = {
	cast = function(c)
		local fn = MOVES[c.spec.id]
		if fn then guard(`cast {c.spec.id}`, function() fn(c) end) end
	end,
	m1 = function(c) guard("m1", function() m1(c) end) end,
	effect = effect,
	hit = hit,
}
return Sand
```

## A move, phase by phase (Sandblast, the X skill: two roars of sand in a cone)

```lua
local function sandblast(c: Ctx)
	local spec = c.spec
	local times = ArtKit.pulses(spec)
	local t1 = times[1] or spec.hitAt          -- the first roar lands on the hit frame
	local t2 = times[2] or (t1 + 0.2)          -- the second, bigger one
	local L = math.max(spec.range, 12)         -- sized from the move's real reach
	local half = math.rad(((spec.raw and spec.raw.angle) or 60) / 2)

	-- ANTICIPATION: the gathering glow, sand pulled into both hands
	ArtKit.charge(c, { color = GOLD, seconds = t1, strength = 0.55 })
	cue(c, 0, function()
		pullSand(c, "RightHand", t1)
		wrapped(c, "RightHand", 2, t2 + 0.2)
		wrapped(c, "LeftHand", 2, t2 + 0.2)
	end)

	local function roar(strength: number)
		local fwd, right = ArtKit.basis(c)
		local from = ArtKit.hands(c) + fwd * 0.8
		if not ArtKit.seen(c, from) then return end          -- far-off cast: skip the work
		-- RELEASE: for a fifth of a second, lumps flung across the cone, streaks, glints
		every(c, 0.2, 0.012, function()
			for _ = 1, 3 do
				local d = ArtTools.aimed(fwd, right, rnd(-half, half), rnd(-0.05, 0.3))
				lump(from, d * L * rnd(2.6, 4.2) * strength, rnd(0.9, 1.7), rnd(0.3, 0.45), 30)
			end
		end)
		-- IMPACT: billows rolling out along the cone, bigger the further they go
		for _ = 1, ArtKit.n(c, 9, from, 5) do ... billow(c, at, (3 + 5 * u) * strength, ...) end
		-- the far end: a wall of sand rearing up across the cone (what the camera behind sees)
		for i = 1, ArtKit.n(c, 5, from, 3) do ... geyser(c, g, rnd(9, 13) * strength, 3.2) ... end
		flash(c, from + fwd * 2, 1, 6, 0.28, fwd)
		ArtKit.punch(c, from + fwd * 5, if strength > 1 then "heavy" else "skill", GOLD)
	end
	cue(c, t1, function() roar(1) end)
	cue(c, t2, function()
		roar(1.25)
		-- AFTERMATH: dunes left in a fan, for seconds
		for i = 1, ArtKit.n(c, 8, feet.pos, 4) do dune(c, ..., rnd(3.5, 6), 2.8, d, 0.15 + i * 0.03) end
	end)
end
```

What to notice:

- **Every timed thing goes through `cue` / `every` / `tick`** from the kit, so a late screen skips what is over and
  an error costs one effect, never the cast.
- **Sizes come from the move's own numbers** (`spec.range`, `spec.angle`, `spec.radius`), so the effect matches the
  hitbox.
- **The biggest piece is at the far end, across the line**, because the camera is behind the caster.
- **Counts go through `ArtKit.n(c, count, at, min)`**, so a weak phone and a far-off cast draw fewer.
- **The second beat is bigger than the first** (strength 1.25, the "heavy" punch). Escalate on the finisher only.

## Signature pieces: build these first

Make two or three pieces, look at them on the stage, then build every move from them. A power whose every move is
built from its own few pieces reads as one thing; one built move by move from whatever is to hand reads as a collage.

| Power | Its pieces | How |
|---|---|---|
| Flame | **the tongue**: a kit flame mesh (`ak_flame_a/b/c`) three layers deep, outer RED->DEEP at scale 1, middle ORANGE->RED at 0.8, inner YELLOW->ORANGE at 0.5; it leaps off its base, stretches, thins and dies; one in three burns cooler (redder). Bodies are VolumeFX fire puffs; the ground is scorch, small fires and glowing cracks. | `ArtTools.staged` per layer, Neon, spin, `hot` makes the inner layer white for the release only |
| Sand | **lump** (an opaque Sand-material puff that falls and shrinks), **billow** (a heap of tumbling cloud lobes, gold tops, umber sides), **dune** (a mound that rises, lies, sinks), glints | `VolumeFX.puff` with `rise = -70`; `ArtTools.staged("ak_cloud")` with random rotation and a roll as it drifts |
| Tide | **the water body**: a bent glass tube with bones (`WaterFX.body`) for whips, jets and waves; drops that fall and splash; wet ground | jets fat at the foot, thin at the head, spray off the head, no highlight ribbon on a standing jet |
| Stone | **the chunk**: real rock pieces that burst, tumble, bounce and settle (`WaterFX.rocks/chunks`), cracks in the ground (`ak_crack`), pillars | slate and earth tones; light with white, never a coloured light |
| Gust | **the ribbon**: turning helix ribbons (`ak_helix`, `FX.ribbon`), never a smooth glass skin | white and pale cyan, thin, fast, always turning |
| Meteor | **the meteor** (`ak_meteor` in Basalt, a burning crust), **the starburst** (thin bright rays), cosmic rings (`ak_torus`, `ak_ripple`), cracks and craters | half-bright Neon violet and gold; never a big see-through sphere |

## The camera behind decides everything

The game camera sits about 12 studs behind and 4 up. From there:

- **Anything straight ahead is hidden by the caster's own body.** Fire Fist could not be read from behind until a
  tall crown was added at the lance's far end. Put the big piece at the far end, sideways, or tall.
- **A crescent (swoosh) that bulges forward is edge-on**, a thin line. Tilt it up toward the camera (bulge along
  forward plus 0.9 up) or stand it across the view (bulge sideways, roll 90 degrees).
- **Forward attacks put their biggest piece at the far end**, and shock rings across the line.
- **A flat strip mesh wider than about 20 studs reads as a solid floor.** Use a ring decal for ground shockwaves.
- **Ground waves sized for the blast reach the caster** and stand as a wall in front of the lens: keep aftermath
  inside the blast, low, or behind the target.
- Strikes in the animation land beside or above the head (`guide/07`), and the effect's trail follows the limb's
  whole path: the arc is what the camera sees.

## Colour and brightness

- **Full-brightness Neon reads as pale cream.** Set Neon colours at about half brightness and let bloom do the
  rest: Meteor's violet is RGB(60, 26, 175) and its gold RGB(210, 130, 24) on Neon.
- **White-hot only for a frame or two** at the release, then the power's hot colour.
- **Layers: fewer and darker outward.** Outer layers at full count read as cellophane. Every piece the same colour
  reads as one flat sheet: one piece in three in the cooler colour.
- **Shade by height:** tops catch the sun (gold), sides and undersides are in shade (umber). Dark silhouettes
  against light are what make the bright parts read.
- **A coloured point light recolours everything near it** (a jade light turned grey stone pillars green). Light with
  the lit thing's own colour, or white, briefly, at most six lights alive.
- **Clear glass vanishes on pale ground, and big glass reads as soap bubbles.** Glass only as a thin twin to a Neon
  band, or as water with drops and foam.

## The rules review taught (each was a real bug)

- **Bodies shrink as they fade.** A big see-through body that holds its size reads as a balloon.
- **One thin ring band with a Glass twin**, low opacity past 8 studs. A wide Neon torus on the ground reads as a
  painted band.
- **Soft sheets only after the event** (soot after fire, dust after rock). A move whose main shape is haze reads as
  a smudge: that was the first Sand.
- **Wind is ribbons that turn, never a skin.**
- **A standing jet of water has no highlight ribbon**: fat at the foot, thin at the head, white is spray off the head.
- **A billow is a heap**, not one cloud mesh laid flat (a loaf).
- **Dust thrown wide and low is grey haze over the ground.** Keep it close to what threw it and send it up.

## The API you will use most

```lua
FX.mesh("ak_flame_b", { cf = CFrame, size = Vector3, toSize = Vector3?, toCF = CFrame?, color = Color3,
	toColor = Color3?, material = Enum.Material?, t = 0, toT = 1, fadeAt = 0.6, life = 0.5, delay = 0,
	ease = "out" | "in" | "inout" | "back" | "expo" | "sine" | "linear", sizeEase = ..., spin = 0,
	vel = Vector3?, grav = 0, tumble = Vector3?, follow = BasePart?, glow = 0.5 })

VolumeFX.puff({ at = Vector3, vel = Vector3?, size = 1, toSize = 0.2, life = 0.4,
	colors = { HOT, MID, DARK }, alpha = { 0, 0.2, 1 }, material = Enum.Material.Neon,
	rise = 8 (negative falls), drag = 0.6, flicker = 0, minor = false })

ArtTools.staged("ak_cloud", { cf = ..., size = ..., color = ..., material = ..., delay = 0,
	stages = { { life = 0.2, toCF = ..., toSize = ..., toColor = ..., t = 0, toT = 0, ease = "back" },
	           { life = 0.4, ... ease = "sine" },
	           { life = 0.3, ... toT = 0.4, fadeAt = 0.7, ease = "in" } } })   -- rise, hold, sink

WaterFX.body(o), WaterFX.drops(o), WaterFX.wet(at, normal, r, life), WaterFX.rocks(o), WaterFX.chunks(o)

ArtKit.charge(c, { color = GOLD, seconds = t1, strength = 0.55 })     -- the gathering glow
ArtKit.punch(c, at, "light" | "skill" | "heavy" | "finisher" | "ultimate", color)
ArtKit.dim(c, color, hold, strength)    ArtKit.impactFrames(c, at, frames)    ArtKit.bloom(peak, in, hold, out)
ArtKit.ring(c, o)  ArtKit.dome(c, o)  ArtKit.groundWave(...)  ArtKit.bolt(c, a, b, o)  ArtKit.crater(c, g, r, o)
ArtKit.n(c, count, at, min)   ArtKit.seen(c, at)   ArtKit.basis(c) -> fwd, right   ArtKit.hands(c)   ArtKit.root(c)
FX.ground(at, ignore, depth) -> { pos, normal, material, color, hit }     FX.after(seconds, fn)     FX.light(...)
```

Read the types at the top of `FX.luau`, `VolumeFX.luau`, `WaterFX.luau`, `ArtTools.luau` and `ArtKit.luau`
for every field.

## Performance (a reviewer will check)

- Every count through `ArtKit.n` or `FX.count`; garnish `minor = true`.
- Budgets: VolumeFX 260 x quality alive, drops 140, chunks 120 x quality, lights 6.
- `ArtKit.seen` first in every piece: a cast far off draws nothing.
- Tickers that draw for other players set `FX.others` so a crowded server thins them.
- Pooled parts only (FX does it); never `Instance.new` a part per frame in your own code; never destroy
  `FX.folder()`.

## Swords, fighting styles, ranged weapons

The same bar and the same grammar, in their own folders: `reference/luau/blades/` (7 classes), `styles/` (6),
`ranged/` (4), each on its small kit (`BladeKit`, `StyleKit`, `RangedKit`) that holds only the context and the
rarity look, never a shape. Their design pages are in `reference/design-pages/blades/`, `styles/`, `ranged/`; the
briefs are `reference/source-docs/BLADES_OVERHAUL.md` and `STYLES_RANGED_OVERHAUL.md`. A sword's swing trail
follows the blade's real path; a style's contact is a burst sized to the fist; a ranged shot is the class's own
projectile with a muzzle beat and an impact.

## Boss attacks

`reference/luau/bosses/`:

- `BossFX.luau` draws every boss attack by its **kind** (melee, cone, slam, spin, charge, projectile, rain,
  shockwave, line, pull, summon), tinted by the boss's look (colour, glow, what its ground throws up), with times
  from the move's start on the server's clock so a late screen skips what is over.
- `BossStyle.luau` gives each boss its **own pieces** by boss and attack name, as hooks BossFX asks at every step:
  `shot`, `trail`, `land`, `tell`, `drop`, `strike`, `spike`, `run`, `hit`, `wave`, `whirl`. A hook that returns true
  has drawn everything. Examples: a Queen Bee's honey globs that splat into sticky puddles, a Penguin's icicles
  that stick in the ground and shatter, a Crocodile's geysers from bubbling ground, a Lava Rhino's fissure of fire.
  Every hook runs under pcall: a mistake costs one effect, never a fight.
- `ChickenFX.luau` is the first boss's own module, the simplest complete example.
- **No red warning circles on the ground** (the owner's rule). The warning is the boss's wind-up animation (held
  0.45 to 0.7 s, with a body flush) and the thing on its way: a `tell` (a geyser's ground bubbling, a cloud
  gathering) lasts exactly as long as a falling rock would have.
- The boss's design page: `reference/design-pages/bosses/chicken.md` (identity, palette, each move's phases, its
  sounds).
