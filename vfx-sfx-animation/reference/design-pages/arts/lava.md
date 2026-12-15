# Lava: the Art (Arts overhaul, 2026-11-08)

Owner: the Lava session. Code: `src/client/Arts/Lava.luau` (drawn with `ArtKit`). Brief: `docs/ARTS_OVERHAUL.md`.
Element fire, Phase Art (hits pass through the user while they have Chi: the server's `phase` effect).

## 1. Concept: the ground itself melts

Lava is not fire and not a falling star. **It comes up out of the ground, it is heavy, and it stays.** Every move
cracks the floor, pulls molten rock up out of it, throws it in heavy arcs that fall back under real gravity, and leaves
the ground changed: glowing flows, seething pools, crust plates, basalt rubble, smoke. Then the viewer watches it
**cool**: yellow-white to molten orange to red to a black crust over several seconds. No other Art leaves the world
visibly altered for that long, and no other Art draws weight: Flame rises, Phoenix flies, Meteor falls from the sky;
Lava erupts from below and slumps back down.

**Palette** (Lava's own; `FXTemplates.PALETTES.lava` is still Meteor's byte for byte, so the module ignores `c.pal`):

| Name | Hex | Where |
| --- | --- | --- |
| WHITE_HOT | `#FFF8E1` | a flash's first frame or two only |
| HEAT (yellow-white) | `#FFD447` | the heart of anything molten: fresh lobes, hot spots, blobs at birth |
| MOLTEN (molten orange) | `#FF5E0A` | the body of flowing lava, blobs, droplets, the CrackedLava tint while fresh |
| EMBER (red) | `#D2300A` | cooling surfaces, the dim, lumps' ends |
| CRUST (black-red) | `#4C0E05` | the last glow before black |
| CRAG | `#78220E` | CrackedLava tinted this: dark crust with glowing seams (the fist, the volcano, margins) |
| BASALT (black) | `#1D1614` | rock, plates, rubble, the island under the caster, cooled crust |
| ASH | `#766A64` | big ash clouds (the smoke sheet darkens any tint) |
| SOOT | `#5C4E48` | small smoke wisps, bomb trails |
| STEAM | `#EEEAE6` | where lava meets water |

**Materials:** Neon for everything molten (white-hot only for a flash); **CrackedLava** for crusted molten rock (pool
bodies, bombs, the boulder, the fist's gauntlet, crust rafts and margins, the volcano, the surf board); **Basalt** for
black rock (heaving plates, lips, shrapnel, the island); soft sheets only for ash smoke, dust and steam.

**Shape language:** blobs that droop, swell and burst; lumpy molten lobes (squashed ellipsoids half sunk into the
ground: a low glowing mound with a rounded edge) that spread, flow and cool; jagged plates (crust heaving, tilting,
sinking, rafting on pools); zigzag flows; parabolic arcs (bombs, spatter); fountains of blobs that gush up and fall back.
No crescents, no slashes, no flame tongues, no stars, no hoops.

**Motion signature:** *swell, burst, slump, crust.* Everything gathers (the ground glows, cracks, bulges), bursts on the
hit, falls back under real gravity (bombs and drops land where their arcs say and splat into little pools), spreads,
and cools over seconds. Lava breathes: pools bubble and pop, fountains pulse, crust drifts.

**Steam:** where molten rock lands on water (`FX.ground` reports terrain water as Glass, or Water parts) it hisses into
white steam and hardens into basalt rafts that sink instead of pooling.

**What the quick checks ruled out (2026-11-08):** round 1: big translucent flash balls and Neon domes (flat pale discs
over everything), flat discs and painted ring decals on the ground (targets), yellow ground cracks (lightning), dark
dust waves (hard strips where the sheets cut the floor), smooth glowing cylinders (light pillars). Round 2: a yellow
heart inside an orange glow (a bullseye), the fat torus lying flat (a flat donut), white-hot fountain jets (flat yellow
bars), heavy dark smoke hiding the lava. The building blocks that replace them:

| Block | What it is |
| --- | --- |
| lobe / flow | a squashed Neon ellipsoid half sunk into the ground, spreading white-hot and cooling HEAT, MOLTEN, EMBER, CRUST in three stages; a flow is a chain of them laid one after another (a crusted CrackedLava blob pushing at the front) |
| pool | a body of CrackedLava (a squashed ellipsoid tinted MOLTEN: glowing seams between dark plates) darkening to basalt, Neon hot-spot lobes glowing through it and cooling away, a dark crust margin, CrackedLava rafts riding the surface that grow and darken, bubbles that swell and pop into drops and a molten ripple, a little smoke, a scorch left behind |
| splat | a small flash, drops thrown low, a little pool (steam and a sinking basalt clot on water) |
| fountain | blobs gushing up out of a vent for 0.2 to 0.85 s (a double burst first) and falling back round it, a glowing swell at the vent, CrackedLava clots, spatter splats, a collar of crust plates leaning out, a molten ripple (the kit's `ak_ripple`) |
| bombs | CrackedLava crags (`ak_meteor`) in a thin glow on exact ballistic arcs, tumbling, shedding drops (big ones a smoke trail on a carrier), splatting where the arc lands (half of a big rain land as a splash only) |
| shock ring | a ring of molten lumps (Neon ellipsoids stretched along the ring) racing out along their own lines, bigger and more of them the wider it goes |
| blob / mass | one glowing ball per blob (white-hot or orange at birth, cooling red to crust, a little see-through so a gush blends into one glowing mass); a mass is a lumpy cluster of three that swell as they drag to a stop |
| flash | white-hot heart 0.35 to 0.9 of its size and a glow 1.25, gone in 0.12 to 0.3 s |
| gauntlet | a dark CrackedLava crag growing round a hand or foot (glowing seams), a thin glow round it, drips, sparks |

## 2. Moves (numbers from `config/economy.json powers.lava`; times in seconds from the cast)

Frame data (server, fixed): skills hit at 0.30, the ultimate at 1.00; area pulses 0.20 apart from hitAt + delay.

### Z: Lava Fist (melee, range 10, width 7, 2 hits at 0.30 and 0.40, burn)
Clip `Lava_Z_LavaFist`: a left jab, then a heavy right straight into a bow stance (strike RightHand on 0.30).
- **Anticipation (0.00 to 0.30).** The body charges molten (`ArtKit.charge`). Nine crust pebbles tear up out of the
  ground round the feet (r 3 to 4.5) and fly into the right fist, which cakes into a **crusted magma gauntlet** (a dark
  CrackedLava crag growing to 2.6 studs round the hand, a thin glow, drops falling off it, sparks); the left fist cakes
  smaller. Red cracks spread under the feet (r 0.8 to 4.5), sparks rise. The jab (0.15) flicks a splat off the left fist.
- **Release (0.30).** The fist detonates down the arm's line: a flash (4), a **magma cannon** of four lumpy molten
  masses racing out to 2.5, 5, 7.5 and 10 studs and swelling to 4 to 8.4 studs, crusted rocks thrown with them, a
  **fan of 28 drops and blobs** flung 125 degrees wide that land 6 to 14 studs out and splat into little pools, basalt
  shrapnel and glowing chunks. The ground **splits in a trident**: three flows racing out from the feet (straight
  ahead to 11.5 studs, and 29 degrees either side to 9.5), basalt lips heaving up along every prong; bubbles pop and
  smoke rises along them. Skill beat.
- **Impact (0.40, the 2nd hit).** **All three prongs erupt**: a fountain 16 studs high and 0.85 s long at the middle
  and 11 studs either side (so the eruption shows past the body from behind), each leaving a pool that crusts; six bombs
  arcing out to 8 studs, a ring of molten lumps to r 9, basalt, ash. Heavy beat.
- **Aftermath (0.5 to 3.2).** The fist drips for 0.7 s; the prongs and pools seethe (bubbles, smoke), then cool
  HEAT, MOLTEN, EMBER, CRUST and crust over black; splats crust where they landed.

### X: Magma Spit (area r 10 at the aim, range 45, delay 0.35, 4 hits at 0.65, 0.85, 1.05, 1.25, burn, hold to aim)
Clip `Lava_X_MagmaSpit`: the right hand pulls back past the hip and lobs a heavy ball high ahead (release 0.30).
- **Anticipation (0.00 to 0.30).** The ground beside the caster cracks and a little pool wells up; a stream of molten
  drops rises out of it into the right palm, where a **lava bomb** cakes (a dark crag growing to 3.6). At the landing
  point red cracks spread (r 3 to 9) under rising smoke and sparks (the foe's warning) until the bomb lands.
- **Release (0.30).** The bomb (a CrackedLava crag 3.6 across in a glow) is lobbed on a **high arc** (its apex 6 +
  0.16 x the distance over the line, 0.35 s), tumbling, a smoke trail and a tail of big molten drops and crust chips
  behind it (grown in after 0.05 s, never over the thrower).
- **Impact (0.65).** It bursts as a **giant glob**: a white-hot ellipsoid 5 x 6 that squashes to 11 x 3.6 in 0.1 s and
  slumps out into the pool over 0.5 s, a **splash fountain** 13 studs out of its middle, a **crown of 34 blobs and drops**
  thrown up and out (ten splat where they land), **twelve crust plates** bursting up round the rim leaning outward and
  sinking back, lump rings to r 20 and 13, basalt and glowing chunks, a light flooding the ground. It leaves a **pool
  r 10** (CrackedLava body, Neon hot spots, rafts, bubbles).
- **Pulses (0.85, 1.05, 1.25).** A **magma burp** each: a bubble swells on the pool 0.13 s ahead and bursts into a
  fountain 7 to 9 studs (the last pulse: three at once, 10 to 12 studs), bombs flung to the rim.
- **Aftermath (1.3 to 4.6).** The pool's hot spots fade, its crust darkens to basalt, the bubbling slows; scorch stays.

### C: Lava Floor (area r 16 round the caster, 6 hits at 0.30 to 1.30, height 6, burn)
Clip `Lava_C_LavaFloor`: the right knee rises, then a stamp with both palms slammed down into a low horse stance.
- **Anticipation (0.00 to 0.30).** The ground under the feet glows into a small pool and cracks outward (r 1 to 6.5),
  pebbles hop, sparks rise, the raised foot and both palms cake in glowing crust.
- **Release (0.30).** The stamp: a flash (6), lump rings racing out to r 12 and 23, ground dust; **ten flows race out**
  from the feet to r 17 in 0.25 s; **twelve basalt plates heave up** between them (2.8 to 4.6 across), tilt, hold and
  sink; the floor becomes a **lava lake r 16** (the pool block at full size: CrackedLava body, hot spots, ten rafts,
  bubbling), the caster on a **basalt island**. Heavy beat.
- **Pulses (0.30 to 1.30).** **Rings of fountains** across the front and sides of the caster (never between the camera
  behind and the caster), alternating r 7 and r 12, four a pulse, 7 to 9 studs high; the last pulse fires eight at
  once at r 10 (10 to 11 studs) with a flash and a lump ring to r 22. Light beats, then a skill beat.
- **Aftermath (1.4 to 4.2).** The lake's hot spots fade, rafts lock into crust, the body darkens to basalt; scorch.

### V: Eruption (area r 20 at the aim, range 60, delay 0.6, 5 hits at 1.60 to 2.40, height 30, launcher, burn)
Clip `Lava_V_Eruption`: a deep horse stance with the fists at the hips, held, then both palms thrust up on 1.00.
- **Charge (0.00 to 1.00).** The world dims to ember (`ArtKit.dim` to 1.6) and the caster's view narrows; the fists
  cake in glowing crust, cracks spread under the caster, sparks stream up round the body. A **fissure races** along the
  ground from the caster's feet to the volcano's foot (0.15 to 0.9) with basalt lips and smoke. At the aim the ground
  **heaves into a volcano**: dust rolls, rocks hop, cracks spread to r 23, a **cone** (the kit's open funnel turned
  over, CrackedLava, r 13 at its foot, 13 high, its narrow end the crater) pushes up out of the ground with **twelve
  crags** of basalt and crust on its flanks and round the crater, **molten seams** brightening down its flanks and the
  **crater** glowing brighter and venting smoke. **Pre-blasts** spurt from the crater at 1.10, 1.25, 1.38, 1.50.
- **Release (1.00).** The palms thrust: a flash over the head, molten spray shooting up off the hands, lumps racing out
  round the feet, and a **surge** (a glowing bulge with lumps at its front, the flow flaring white-hot as it passes)
  races along the fissure to arrive at the volcano exactly on 1.60. Skill beat.
- **Impact (1.60).** The volcano erupts: a flash (14) and a light, a **lava column 55 studs** (a white-hot core, the
  kit's helix of molten rock twisting round it, two spirals of molten blobs and a spray of blobs racing up it, crust
  clots flung up its length, its head spraying blobs out), a ring of molten lumps blasted out flat from the crater rim,
  **ash billowing** up round the column and a mushroom at its head, **18 bombs** with smoke trails raining out to
  r 32, **lava pouring** down the flanks and **six rivers** racing out across the ground (lobes with a crusted front),
  lump rings to r 64 and 46, dust, glowing chunks. Ultimate beat (impact frames).
- **Pulses (1.80, 2.00, 2.20).** Secondary vents blow on the flanks: columns 22 to 30 studs, a lump ring from the
  vent, four bombs each, ash. Heavy beats. **2.40:** the cone blows apart: a flash (16), the column surges to 70 (10
  wide), the cone's chunks flung out, basalt, a lump ring to r 80, ten more bombs. Ultimate beat.
- **Aftermath (2.5 to 7.6).** The columns slump back, the cone and crags sink into the ground, and a **caldera** stays:
  a pool r 14 bubbling and smoking as it cools, a scorched crater with rocks, rivers crusting, smoke rising, embers and
  ash drifting down over r 32 for 3.6 s.

### F: Lava Surf (mobility, ride 4 s at 1.5x speed, rides `Tide_SurfLoop`)
Clip `Lava_F_LavaSurf`: a jump into a surfing stance (Move on 0.30).
- **Anticipation (0.00 to 0.30).** The ground under the feet cracks and wells up into a little molten pool; sparks.
- **Release (0.30).** It bursts (a flash, 18 drops thrown up, seven crust plates leaning out, a lump ring to r 8,
  basalt, a pool r 3): the caster rides a **crusted lava board** (a CrackedLava slab 3.6 x 6.6 with a white-hot glow
  under it) on a **swell of crusted lava** (a CrackedLava mound 6 x 9.5 in a molten glow) that moves with them.
- **Ride (0.30 to 4.30).** Molten spray arcs off both sides by turns (it shows from behind), sparks stream off the
  swell, and a **river of lava** is laid behind: lobes 3.2 wide chained one to the next with crust plates settling on
  them, cooling and crusting over in 2.6 s, smoke rising. Over water it hisses into steam and leaves basalt plates.
- **End (4.30).** The board breaks up into tumbling basalt and a splash; the swell slumps into a pool r 3.2.

### M1 chain (Fire_M1_1 to 4; hits at 0.167, 0.167, 0.167, 0.233)
Strikes: 1 left jab, 2 right cross, 3 left uppercut, 4 right kick (the finisher).
- The striking hand (foot) cakes in glowing crust from the load (1.3 to 1.75 studs) and drips; a **molten smear**
  (orange drops 1.2 to 1.6 across round a white-hot core line) follows its whole swing and sags as it cools.
- Contact: a flash, **two lumpy molten masses** bursting down the arm's line to about 5 studs (swelling to 4.4 and 3.4
  studs, x1.35 on the kick), 12 drops and blobs sprayed ahead, a glowing crust chunk thrown, and a **splat** on the
  ground 3.5 studs ahead. Light beat.
- Finisher: also a low sweep of 13 blobs across the front (r 3.5), a pool r 3.2 ahead, a lump ring to r 8, four
  bombs, basalt. Skill beat.

### hit (every hit Lava lands, every kind of move)
Molten rock **splashes onto the victim and sticks**: a flash and a lumpy mass at the chest (x1 light to x2.2
ultimate), 3 to 7 **glowing crust clumps** clinging to the body (0.7 to 1.6 across) that cool to black and fall away, a
**crown of spatter** thrown up off the body, drips for a second, smoke curling off, a molten flash over the body (a
Highlight); heavy and up add lumps racing out round the feet and a pool under them. The victim's own screen shakes and
warms.

### phase (a hit passes through the Lava user)
The body **turns molten** for half a second (a strong molten Highlight), the blow splashes through it: drops and blobs
burst out sideways and land, lumps race out round the chest, steam, drips, a pool r 2.4 at the feet that crusts.

## 3. Beats for the sound lead

Lava's voice: deep magma rumble, thick gloops and bubbling, rock cracking and grinding, heavy wet splats, basalt
clatter, sizzle and steam hiss, eruption booms, crust ticking as it cools. Never fire whooshes, never synth.

```json
{"move":"lava_fist","beats":[
 {"t":0.0,"event":"charge-start","note":"a low magma rumble swells; stones grind and scrape as crust drags into the fist; a thin sizzle"},
 {"t":0.15,"event":"pulse","strength":"light","note":"the jab flicks a small wet splat of lava (a short gloop)"},
 {"t":0.27,"event":"charge-peak","note":"the crust on the fist creaks tight; a sharp hiss"},
 {"t":0.30,"event":"release","strength":"heavy","note":"the magma punch: a thick low whump, rock shattering, a burst of sizzle; the ground splitting three ways (a dry rock crack that runs away from the fist)"},
 {"t":0.40,"event":"impact","strength":"heavy","note":"three geysers at once: a deep gloopy blast up out of the ground with a boom under it, molten spray hissing"},
 {"t":0.55,"event":"aftermath-start","note":"spatter and basalt pebbles patter and clatter down, drops spit and sizzle where they land"},
 {"t":3.2,"event":"aftermath-end","note":"the cracks seethe: soft bubbling and crust ticking as it cools, fading out"}]}
```

```json
{"move":"magma_spit","beats":[
 {"t":0.0,"event":"charge-start","note":"the ground cracks; magma glugs up into the palm, a thick bubbling gurgle rising in pitch"},
 {"t":0.30,"event":"release","strength":"heavy","note":"the lob: a weighty low whoosh of a heavy boulder (not airy), a wet tear as it leaves the hand"},
 {"t":0.30,"event":"travel-start","note":"flight loop for 0.35 s: a fizzing, spitting molten trail"},
 {"t":0.65,"event":"impact","strength":"heavy","note":"a massive wet splat-boom: a huge glob slapping down, rock plates cracking up out of the ground, a burst of sizzle, a deep thud"},
 {"t":0.85,"event":"pulse","note":"a big lava bubble bursts: a deep gloop-pop and a hissing spurt"},
 {"t":1.05,"event":"pulse","note":"another burp, pitched a little higher"},
 {"t":1.25,"event":"pulse","strength":"heavy","note":"three spurts at once: a bigger gushing pop"},
 {"t":1.35,"event":"aftermath-start","note":"the pool seethes: a bed of bubbling, popping and hiss"},
 {"t":4.6,"event":"aftermath-end","note":"crust crackling and ticking as it cools, the bubbling slowing to nothing"}]}
```

```json
{"move":"lava_floor","beats":[
 {"t":0.0,"event":"charge-start","note":"a rumble rising under the floor, pebbles rattling, a low heat drone"},
 {"t":0.30,"event":"release","strength":"heavy","note":"the stamp: the ground splitting (a deep rock crack) and plates heaving up, a heavy boom and a rush of molten surge"},
 {"t":0.30,"event":"loop-start","note":"the lava lake bed: churning magma, bubbling and popping, under everything until 3.6"},
 {"t":0.50,"event":"pulse","note":"four geysers gush up: a wet blast with spitting hiss"},
 {"t":0.70,"event":"pulse","note":"geysers on the other ring, pitched differently"},
 {"t":0.90,"event":"pulse","note":"geysers"},
 {"t":1.10,"event":"pulse","note":"geysers"},
 {"t":1.30,"event":"pulse","strength":"heavy","note":"all eight at once: a big gushing roar with a boom"},
 {"t":1.4,"event":"aftermath-start","note":"the plates sink with a grinding slosh; slower bubbling, crust cracking"},
 {"t":3.6,"event":"loop-end","note":"the bed fades"},
 {"t":4.2,"event":"aftermath-end","note":"last crust ticks and a hiss of smoke"}]}
```

```json
{"move":"eruption","beats":[
 {"t":0.0,"event":"charge-start","note":"the riser starts: a deep subterranean rumble, rocks grinding, the ground groaning, building to 1.6"},
 {"t":0.15,"event":"loop-start","note":"earthquake bed under the charge (rumble, rattling stones, venting hiss) as the volcano pushes up"},
 {"t":1.0,"event":"release","strength":"heavy","note":"the palms thrust: a heavy whoomph, then a rushing surge of magma underground racing to the volcano, rising in pitch over 0.6 s"},
 {"t":1.1,"event":"pulse","strength":"light","note":"pre-blast: a gloopy spurt from the crater"},
 {"t":1.25,"event":"pulse","strength":"light","note":"pre-blast"},
 {"t":1.38,"event":"pulse","strength":"light","note":"pre-blast"},
 {"t":1.5,"event":"charge-peak","note":"the last pre-blast; the rumble peaks; a split second of near-silence"},
 {"t":1.6,"event":"impact","strength":"ultimate","note":"THE ERUPTION: one deep boom, a roaring blast of lava, rock shattering; the column roars"},
 {"t":1.8,"event":"pulse","strength":"heavy","note":"a secondary vent blows: a heavy boom with spraying lava"},
 {"t":2.0,"event":"pulse","strength":"heavy","note":"another vent"},
 {"t":2.2,"event":"pulse","strength":"heavy","note":"another vent"},
 {"t":2.4,"event":"pulse","strength":"ultimate","note":"the cone blows apart: the biggest boom, rocks raining"},
 {"t":2.5,"event":"aftermath-start","note":"lava bombs thud down all round (wet splats with hiss), the column collapses into rumbling"},
 {"t":2.6,"event":"loop-end","note":"the earthquake bed hands over to the caldera bed"},
 {"t":7.6,"event":"aftermath-end","note":"a long tail: the caldera bubbling, crust crackling, distant rock clatter, fading over 5 s"}]}
```

```json
{"move":"lava_surf","beats":[
 {"t":0.0,"event":"charge-start","note":"a gurgling upwelling under the feet"},
 {"t":0.30,"event":"release","strength":"heavy","note":"the board bursts out of the ground: a molten splash and a crack of crust"},
 {"t":0.30,"event":"loop-start","note":"the surf loop: a churning, sloshing magma flow with constant hiss and crackle (4 s)"},
 {"t":4.3,"event":"loop-end","note":"the flow stops"},
 {"t":4.3,"event":"impact","note":"the board breaks up: rock cracking apart, a last wet splat"},
 {"t":6.8,"event":"aftermath-end","note":"the trail crackles and ticks as it cools"}]}
```

```json
{"move":"m1_1","beats":[
 {"t":0.0,"event":"charge-start","note":"a short sizzle as the fist cakes in crust"},
 {"t":0.167,"event":"release","strength":"light","note":"the jab: a thick wet punch (low whump) with a small crust crack, pitched highest of the four"},
 {"t":0.45,"event":"aftermath-start","note":"a little splat sizzling on the ground ahead"},
 {"t":1.2,"event":"aftermath-end","note":"drips hissing where they land"}]}
```

```json
{"move":"m1_2","beats":[
 {"t":0.0,"event":"charge-start","note":"a short sizzle"},
 {"t":0.167,"event":"release","strength":"light","note":"the cross: a heavier wet punch, a little lower than the jab"},
 {"t":1.2,"event":"aftermath-end","note":"drips hissing"}]}
```

```json
{"move":"m1_3","beats":[
 {"t":0.0,"event":"charge-start","note":"a short sizzle"},
 {"t":0.167,"event":"release","strength":"light","note":"the uppercut: a rising wet whump with a gloop, lower again"},
 {"t":1.2,"event":"aftermath-end","note":"drips hissing"}]}
```

```json
{"move":"m1_4","beats":[
 {"t":0.0,"event":"charge-start","note":"crust grinding onto the foot"},
 {"t":0.233,"event":"release","strength":"heavy","note":"the finisher kick: a sweeping molten splash (a heavy slosh), a second bigger crack and one deep thud"},
 {"t":0.4,"event":"aftermath-start","note":"spray and bombs splatting down, a pool sizzling"},
 {"t":2.2,"event":"aftermath-end","note":"the pool ticks as it crusts"}]}
```

```json
{"move":"hit","beats":[
 {"t":0.0,"event":"impact","note":"lava splats onto the body: a wet slap and a hard sizzle (louder for heavy and ultimate tiers)"},
 {"t":0.05,"event":"aftermath-start","note":"the clinging crust hisses and spits"},
 {"t":1.6,"event":"aftermath-end","note":"drips sizzle out"}]}
```

```json
{"move":"phase","beats":[
 {"t":0.0,"event":"impact","note":"the blow sloshes through molten rock: a thick gloopy splash, no thud, a burst of steam hiss"},
 {"t":1.8,"event":"aftermath-end","note":"the puddle at the feet crackles as it crusts"}]}
```

## 4. Captures

Game camera (12 back, 4 up), sand floor, `art/vfx/review.py`, 60 fps clip frames. Newest round last.

| Move | Sheet | Frames |
| --- | --- | --- |
| Z Lava Fist | `art/vfx/out/review/lava_z_r4_game.png` | 0, 10, 18 (hit), 22, 28, 36, 50, 80, 140, 200 |
| X Magma Spit | `art/vfx/out/review/lava_x_r4_game.png` | 0, 12, 18 (throw), 26, 39 (lands), 44, 50, 60, 76, 110, 180, 260 |
| C Lava Floor | `art/vfx/out/review/lava_c_r4_game.png` | 0, 14, 18 (stamp), 22, 30, 42, 60, 80, 120, 200 |
| V Eruption | `art/vfx/out/review/lava_v_r4_game.png` | 0, 30, 60 (palms), 80, 96 (erupts), 100, 108, 120, 132, 146 (cone blows), 160, 200, 260, 360, 460 |
| F Lava Surf | `art/vfx/out/review/lava_f_r4_game.png` | 0, 12, 18 (ride), 30, 60, 150, 262 (end), 300 |
| M1 1 (jab) | `art/vfx/out/review/lava_m1_1_r4_game.png` | 0, 6, 10 (hit), 14, 24, 44 |
| M1 4 (kick) | `art/vfx/out/review/lava_m1_4_r4_game.png` | 0, 8, 14 (hit), 18, 30, 70 |
| hit (heavy, stand-in 12 ahead) | `art/vfx/out/review/lava_hit_heavy_game.png` | 0.02, 0.1, 0.25, 0.5, 0.9, 1.4 s |
| phase (on the caster) | `art/vfx/out/review/lava_hit_phase_game.png` | 0.02, 0.1, 0.25, 0.5, 0.9, 1.4 s |

Earlier rounds kept for comparison: `lava_*_game.png` (round 2), `lava_*_r3_game.png` (round 3).
