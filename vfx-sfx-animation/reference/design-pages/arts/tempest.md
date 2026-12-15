# Tempest: the storm at sea

Owner: the Tempest session of the Arts overhaul (2026-11-08). Module: `src/client/Arts/Tempest.luau`. Brief:
`docs/ARTS_OVERHAUL.md`. Element water, legendary. The old look (PowerFX2b `tempest`) was Tide's clear blue tubes
recoloured, Cloud's smoke cloud and Lightning's segment bolts: one 0.3 s blink per move.

## 1. Concept

**Tempest is a weather system, not a spell.** Every big move builds a storm: a dark cloud forms over the target, the
light goes slate-green, rain slants in on the wind, the sea is spun up into waterspouts and walls, and lightning comes
**down out of Tempest's own clouds** (never out of the hands: that is the Lightning Art) to strike the water and
crawl across the soaked ground it leaves. The player is not throwing water; the player is calling a storm.

What makes it unlike every other Art:

| Other Art | What it is | How Tempest differs |
| --- | --- | --- |
| Tide | clear candy-blue glass water, thrown | Tempest's water is a **dark storm sea capped with white foam**, and it always **spins** |
| Abyss | navy and black, bioluminescent cyan, deep and still | Tempest is grey-green **surface** water in violent motion, lit by white lightning, never glowing specks |
| River Serpent | bright teal river water, serpent heads | no creatures: weather; slate, not teal |
| Cloud | soft white clouds, gentle rain | Tempest's clouds are **near-black 3D cumulus lit from inside by lightning**, its rain is driven sideways |
| Lightning | yellow and violet bolts from the caster | Tempest's lightning is cold blue-white, **falls from the sky**, branches like the real thing and **crawls across wet ground** ("spider lightning") |

### Palette (hex)

| Name | Hex | Used for |
| --- | --- | --- |
| BOLT_CORE | `#FFFFFF` | lightning's white-hot core (a frame or two), flash cores |
| BOLT | `#A8E4FF` | lightning's sheath: cold electric blue-white ("sea lightning") |
| BOLT_GLOW | `#4C9DFF` | the glow halo round bolts, the light inside clouds, the body charge |
| SEA | `#2F6E7C` | storm water: glass bodies, blades, funnels (dark green-grey slate, never candy blue) |
| SEA_DEEP | `#173840` | troughs, the inner funnel, cloud undersides |
| FOAM | `#E4F2EE` | foam crests, spume, the white edges of every blade and wave, foam rings |
| SPRAY | `#BFD6DA` | flying drops and spray, rain curtains, mist |
| RAIN | `#9DB8C6` | rain streaks (lit) |
| CLOUD | `#2A333B` | storm cloud bodies (near-black slate) |
| CLOUD_LIT | `#5E7486` | cloud wisps, the cloud base haze |
| DIM | `#6F8C99` | the world's tint under a storm (slate-green storm light) |
| EYE | `#DDEBFF` | the pale light falling through the eye of the storm |

### Materials

- **Glass** for all storm water (`WaterFX.body` tubes at t 0.2 with a FOAM highlight, blades, funnel shells): lit,
  bends the world, dark.
- **Neon** for lightning (white core, BOLT sheath at t 0.22, BOLT_GLOW halo at t 0.6 on every bolt 0.3 thick or more),
  the FOAM crests (t 0.1 to 0.3: the foam glows slightly against the dark water), rain streaks (t 0.5), rain ripples
  and the pools of light where bolts land.
- **SmoothPlastic** for the storm clouds (`ak_cloud`, CLOUD shaded a little lighter piece by piece, almost opaque):
  the dark silhouettes the lightning lights from inside (a piece blazes white-blue Neon for a frame, then glows lit
  grey back to dark).
- **Ring decals** for every big ring on the ground (shockwaves, foam rings, the eyewall's foot), **soft sheets** only
  for a thin mist low on the ground and the wisps that soften the clouds' edges.
- **Real drops and crowns** (`WaterFX.drops`, `crown`, `wet`) for every splash, in SEA and SPRAY.

### Shape language

- **Spirals:** the storm turns counter-clockwise seen from above, everything rotates round its centre (funnels, walls,
  cloud wheels, wind arcs, foam rings).
- **Slants:** the wind drives rain, spray and spume at about 30 degrees; nothing falls straight.
- **Forks:** lightning is a stepped leader with branches and twigs (my own path code, not the kit's bolt), cold
  white-blue, and it crawls along wet ground in short jagged arcs.
- **Crests:** every blade and wave of water has a white foam edge leading it.

### Motion signature: rumble, flash, crash, rain

1. **Rumble (the charge):** the light dims toward slate-green, wind arcs whip round the caster and spray is dragged in
   spiralling, static crackles on the hands, the cloud forms above and flickers inside.
2. **Flash (the release):** lightning comes down out of the cloud (two or three restrikes in a quarter second), the
   screen flashes cold white, the bloom flares.
3. **Crash (the impact):** heavy storm water slams down or bursts up (waterspouts, blades, crowns), foam rings race out.
4. **Rain (the aftermath):** the storm stays: rain slants down with ripples on the soaked ground, lightning crawls over
   the wet patches, mist rolls low, the cloud drifts apart.

## 2. The moves

Times are seconds from the cast start. Sizes in studs (diameters unless r). The camera sits about 12 back and 4 up,
behind-right; big pieces go sideways, up, across the line or at the far end.

### Z: Squall Blade (melee, range 12, width 9, 3 hits at 0.30 / 0.35 / 0.40, tier heavy)

Three crescent blades of storm sea sweep across the front (right to left, left to right, then rising), each led by a
glowing foam edge and crackling; a squall cloud that formed over the target answers the third with a lightning strike.

- **Anticipation 0.00 to 0.28:** the light dims slate (0.4, for the caster and anyone within 90 studs; no FOV pull),
  the body charges BOLT_GLOW (0.5). A squall cloud billows in 9 ahead and 8.5 up (7 `ak_cloud` pieces 4.5 to 7
  across in a cluster r 4.2, grown in 0.25 s, flickering inside at 0.12 and 0.22). Two foam wind arcs (`ak_slash`
  hugging the circle) whip round the caster at r 3.6 closing to 2.6, speeding up. Static crackles round both hands
  (0.1 cores). Spray streaks are dragged in to the right palm.
- **Release 0.24 / 0.29 / 0.34 (each 0.06 before its hit):** a blade: `ak_blade` in SEA glass (arc radius 3.4 growing to
  7.6, 7.9, then 8.8: 15 to 17 across), sweeping from beside the body out to an arc centre 8 ahead (its outer edge 16
  ahead) in about 0.15 s and drifting on, its bulge swinging through the sweep, the face tipped up toward the camera;
  a FOAM `ak_slash` edge leading it, a BOLT sheath flashing over it, a spray ghost behind; a crescent of real storm
  water (a 1.2 to 1.5 thick `WaterFX` body) rides its edge and is let go at 0.3 s so it falls and splashes; a jagged
  arc runs along the edge; 12 drops fly off its tips. Blade 3 rises from low left to high right, stood up across the
  view.
- **Impact 0.40, 0.47, 0.56:** the squall cloud answers with three strikes across the target (10 ahead, then 4 to each
  side): bolts with 0.75 and 0.5 cores (white core, BOLT sheath, BOLT_GLOW halo, 3 restrikes), a pool of blue light on
  the ground (8 and 5.5 across), a white-hot core, spider arcs racing 4 to 6 out, crowns (scale 4.2 and 2.6), drops,
  a foam ring decal racing out (r 10), a dim short light and a cold flash; punch heavy (skill on blade 1). The first
  strike restrikes 4 times over 0.36 s.
- **Aftermath 0.45 to 2.2:** each blade breaks into spray and mist at its end; the squall cloud pours a downpour over
  the target (r 7, 85 streaks a second with ripples) and drifts apart by 2.2; the ground ahead is wet (13 across);
  arcs crawl over the wet patch every 0.16 s until 2.0; mist low.

```json
{"move":"squall_blade","beats":[
 {"t":0.0,"event":"charge-start","note":"a gust of wind whips up round the caster (a rising whistle), a low thunder rumble far off, faint static fizz on the hands"},
 {"t":0.22,"event":"charge-peak","note":"the squall cloud overhead grumbles (short rolling thunder), the static crackles louder"},
 {"t":0.30,"event":"release","strength":"heavy","note":"blade 1: a heavy wet slash of sea water, right to left (a wave slapping through air), peak on the hit"},
 {"t":0.35,"event":"pulse","note":"blade 2: a second wet slash, left to right, pitched a little higher"},
 {"t":0.40,"event":"impact","note":"blade 3 rising and the first lightning strike on it: a sharp close thunder CRACK with a splash crash under it, one deep boom"},
 {"t":0.47,"event":"pulse","note":"second strike beside the target: a smaller crack"},
 {"t":0.56,"event":"pulse","note":"third strike on the other side: a crack trailing into rolling thunder"},
 {"t":0.6,"event":"aftermath-start","note":"a downpour hissing on the ground, electric sizzle crawling over the wet ground"},
 {"t":2.2,"event":"aftermath-end","note":"the rain and sizzle die away with a last distant rumble"}]}
```

### X: Waterspout Lance (line, instant, range 65, width 6, hit at 0.33, launcher, tier heavy)

A waterspout turned on its side drills down the whole 65-stud line with lightning running through its core, rings of
foam racing out across it, and a row of waterspouts erupting either side of the line, each taller than the last; the
biggest erupts where the player aimed, struck by lightning.

- **Anticipation 0.00 to 0.28:** the light dims slate (0.4), spray spirals in to the right palm along a cone (a streak
  every 0.025 s, counter-clockwise, closing from r 5.5), a whirl of storm water coils round the palm (a 0.6 to 1.1
  thick body), static runs up the arm, a foam ring decal spreads under the feet (r 1 to 7), the body charges (0.55).
- **Release 0.30:** three helixing SEA bodies and one of white water (2.6 and 1.7 thick, the helix radius 2.8 at the
  hand growing to 5.2 at the far end, so it wraps round the view to the right of the body) drill from the palm to 65 in
  0.12 s, spinning; a twisted `ak_funnel` shell (SPRAY glass, 12 across at the far end) and a FOAM `ak_helix` (9
  across) spin round them the other way; a bolt runs the length of the core (0.45 core, 5 branches leaping to the
  ground, 3 restrikes); seven thin see-through foam rings stand across the line from 5 to 62 (r 3.6 to 9, racing out
  at 280 studs/s) with three BOLT rings between; the sea is thrown aside all along the line (drops flung left and
  right every 7 studs). Punch heavy, a cold flash.
- **Travel 0.30 to 0.62, impact 0.33:** waterspouts erupt either side of the line one after another (7.5 studs off it,
  alternating sides round the hero) at 12, 22, 33, 45, 58, 64: 13 to 30 tall, 3.4 to 5.2 thick (taller with distance,
  so each shows past the last from behind), each a twisting column fat at its head with a spray funnel spinning round
  it, foam boiling out at its foot (a ring decal), drops off its head; every other one gets a crown at its foot and a
  bolt striking its top. The hero spout where the player aimed: 20 tall, 5.2 thick, reaching up into a cloud that
  billows in over it (6 pieces at 19.5 up), struck by a 0.7 bolt (4 restrikes) with a pool of light 9 across. The far
  end bursts (a foam ring decal r 2 to 13, a crown, drops).
- **Aftermath 0.75 to 2.8:** the drill and every spout lose their shape and fall: real water crashing down along the
  whole line, splashing and leaving it wet (patches every 8 studs); arcs crawl along the wet line every 0.1 s until
  2.45; mist low along it; the cloud over the hero spout rains on it (r 6.5) and drifts apart.

```json
{"move":"waterspout_lance","beats":[
 {"t":0.0,"event":"charge-start","note":"wind sucked in to the hand (an inhaling whoosh), water churning in the palm, static ticking up the arm"},
 {"t":0.22,"event":"charge-peak","note":"the churning ball of water crackles and hums, about to burst"},
 {"t":0.30,"event":"release","strength":"heavy","note":"the lance fires: a roaring drilling waterspout (a jet-engine roar of spinning water) with a lightning snap through its core, peak on the release"},
 {"t":0.30,"event":"travel-start","note":"waterspouts erupting one after another down the line, receding (whumps of water bursting up, each further and quieter)"},
 {"t":0.33,"event":"impact","note":"the hero waterspout at the target: a big upward water eruption and a close thunder crack (the launch), one deep boom"},
 {"t":0.75,"event":"aftermath-start","note":"tons of water crashing back down along the line (a long collapsing splash), electric fizz on the wet ground"},
 {"t":2.8,"event":"aftermath-end","note":"dripping, rain on the hero spout and sizzle fade out"}]}
```

### C: Eye of the Storm (area r 16 round the caster, 4 hits at 0.30 / 0.50 / 0.70 / 0.90, pull 8, shield 0.30 to 3.30)

The caster stands in the calm eye of a hurricane: a spinning wall of storm sea rises all round at the real 16 studs,
lightning racing round it, a ring of black cloud overhead with a shaft of pale light falling through the eye onto the
caster. Each hit drags the sea inward; the wall holds for the 3 s it bounces shots back, then crashes down.

- **Anticipation 0.00 to 0.28:** the light dims slate (0.45, held for the whole shield), three foam wind arcs spiral in
  round the caster (r 6 closing to 2.8, rising), spray spirals up off the ground, a foam ring decal spreads under the
  feet, static crackles over the body, the body charges (0.55), the cloud ring starts forming overhead.
- **Release 0.30:** the wall erupts at r 16: a band of storm water bursts up all round (a SEA glass ring rising to 5
  tall, 30 drops thrown up, crowns at four points); eight columns of sea twist up round the circle (2 thick, two of
  them white water at 1.1, 14 to 17 tall, each turning 0.55 rad as it climbs) and the whole wall turns
  counter-clockwise at 1.7 rad/s; foam churns at its foot (a soft ring decal turning with it) with seven foam crests
  racing round; spray streaks climb the wall and rain lashes down in a band over it (r 11.5 to 19, 90 a second);
  overhead 16 `ak_cloud` pieces make a continuous ring round the eye (r 15.5 to 21, 13 to 16 up, 9.5 to 13.5 across),
  lit from inside; a pale EYE light shaft (5.5 across, 20 tall, t 0.9) and a soft glow fall on the caster; three
  bolts (0.6 and 0.45) slam down onto the wall, branching across the whole view. Punch heavy, a cold flash. The whole
  storm follows the caster.
- **Pulses 0.30, 0.50, 0.70, 0.90:** the sea is dragged in: four arcs of real storm sea rush from the wall to r 7 in
  0.32 s with a foam ring decal closing behind them, and a bolt (0.5) falls from the cloud ring to the ground inside:
  a pool of light and spider arcs where it lands.
- **Hold 0.30 to 3.30 (the shield):** arcs race round the wall every 0.1 s, a bolt (0.4) falls from the cloud onto
  the wall every 0.5 s, lightning crawls across the underside of the cloud ring every 0.4 s, spray is flung off the
  wall, the clouds flicker. A deflected shot gets a bolt from the wall onto it (effect "deflect").
- **Collapse 3.30 to 4.2, aftermath to 5.2:** the columns let go and crash down (real water falling from 15 up), spray
  bursts outward, a foam ring decal spreads to r 24, the cloud ring drifts apart, a last shower falls, the ground is
  wet (34 across) with arcs crawling over it until 5.1, a thin mist low.
- (The wall's columns pass close to the camera on its side: the camera sits inside the 16-stud ring. Long spirals swept
  past it as pipes in the first check; the columns are near vertical now so they pass one at a time.)

```json
{"move":"eye_of_the_storm","beats":[
 {"t":0.0,"event":"charge-start","note":"wind spiralling in (a howl rising in pitch), spray hissing up off the ground, static crackling on the body"},
 {"t":0.25,"event":"charge-peak","note":"the howl peaks, thunder rumbling overhead as the cloud ring forms"},
 {"t":0.30,"event":"release","strength":"heavy","note":"the storm wall erupts: a huge whoosh of water bursting up all round with a thunder crack, one deep boom"},
 {"t":0.30,"event":"loop-start","note":"the hurricane bed: roaring wind, driving rain, surf churning, rolling thunder, electric crackle racing round (loops until 3.3)"},
 {"t":0.50,"event":"pulse","note":"the sea dragged inward (a rushing wave), a thunder snap"},
 {"t":0.70,"event":"pulse","note":"inward wave and snap again, slightly different pitch"},
 {"t":0.90,"event":"pulse","note":"last inward wave and snap"},
 {"t":3.30,"event":"loop-end","note":"the wind drops away"},
 {"t":3.30,"event":"aftermath-start","note":"the wall collapses: a great crash of water falling and splashing down all round"},
 {"t":5.2,"event":"aftermath-end","note":"the last rain and electric fizz die out, a distant rumble"}]}
```

### V: Typhoon (area r 22 at the aim, range 60, 7 hits 1.0 to 2.2, pull 6, heavy knockback, tier ultimate)

The sky goes black-green, a colossal storm wheel turns over the target, the caster is struck by lightning and calls it
down: a typhoon funnel of storm sea touches down with a colossal bolt, and lightning hammers the area seven times while
the sea is spun up into the funnel; then the funnel collapses in a crash of water and the storm rains itself out.

- **Anticipation 0.00 to 1.0:** the world dims to DIM until the collapse and the caster's view narrows (charge
  strength 1). Wind arcs spiral up the caster, spray streaks are dragged into the raised hands, static crackles over
  the arms. Over the aim a storm wheel forms 19 up (the camera behind sees about 20 up at the aim's distance, so the
  wheel fills the top of the frame): 18 `ak_cloud` pieces (8 to 15 across) on rings r 9 to 34, billowing in over 0.7
  s, the wheel turning counter-clockwise and winding up, lit from inside, lightning crawling across its underside
  every 0.3 s from 0.25 to the end. Rain from 0.4 (190 slanted streaks a second with ripples, r 27). A foam ring marks
  the area (a ring decal r 22 closing to 18, turning), spray swirls inward across the ground. **At 0.5 a bolt strikes
  the caster's raised hand** out of the sky (the storm answers): a jagged 0.36 core with 4 branches and a halo, a
  flash, and arcs crawl over the caster until the release. Pre-strikes into the area at 0.62, 0.76, 0.88. At 0.9 the
  funnel's tip reaches down.
- **Release 1.0:** a colossal bolt down the centre (1.1 core, 6 branches, 5 restrikes over 0.48 s, the halo) onto a
  pool of light 16 across with spider arcs racing 11 out; the funnel touches down: an `ak_funnel` of SEA glass 28
  across at the top, about 6 at the foot, 19 tall, spinning hard, an inner SEA_DEEP funnel counter-spinning, six
  bodies spiralling up round it (r 3.2 to 14, two of them white water), spume streaks whirled round it. At its foot
  shock rings race out over the ground (ring decals r 3 to 46 and a BOLT one to 33, a 3D foam ring to 12), a crown
  (scale 8), drops flung out, a thin mist. Punch ultimate: impact frames, a cold flash, a dim light.
- **Pulses 1.0 to 2.2 (7):** each a bolt from the cloud into the disc (the first at the centre, then round it at r 6
  to 20; 0.7 cores, 0.95 for the last): a pool of light 8 to 11 across, spider arcs, a crown (scale 3.5), drops; every
  other one a bolt also runs down the funnel itself, and every strike lights the funnel from inside (a Neon shell
  flashing over it); each drags the sea in (a foam ring rushing from r 22 to 6, spray thrown up into the funnel).
- **Collapse 2.3 to 3.0:** the funnel lifts and breaks: its bodies let go and the water crashes down from 19 up, the
  shells shrink up into the cloud, a crown (scale 9) at the centre, six arcs of real sea race out in a ring (r 6 to
  32) and fall, a foam ring decal (r 7 to 37), a thin mist. (A flat torus here read as a paddling pool, and the early
  foam rings and pressure dome as pale plates over the ground: big ground rings are ring decals now.)
- **Aftermath 3.0 to 6.0:** the wheel drifts apart, rising and fading; lighter rain keeps falling until 5.5; the ground
  is soaked (44 across and four patches round it) and arcs crawl across it every 0.3 s until 5.3; two last bolts
  flicker inside the cloud (3.2, 4.1).

```json
{"move":"typhoon","beats":[
 {"t":0.0,"event":"charge-start","note":"a deep storm riser begins: wind building to a howl, thunder rolling across the sky, the world going quiet under it"},
 {"t":0.4,"event":"loop-start","note":"rain starts: a hiss of heavy rain and spattering on the ground (bed, until 5.5)"},
 {"t":0.5,"event":"pulse","note":"the bolt strikes the caster's hand: a sharp, very close thunder CRACK and an electric buzz on the body (not a hit)"},
 {"t":0.62,"event":"pulse","note":"pre-strike into the area: a smaller crack"},
 {"t":0.76,"event":"pulse","note":"pre-strike: crack, a little louder"},
 {"t":0.88,"event":"pulse","note":"pre-strike: crack, louder still"},
 {"t":0.94,"event":"charge-peak","note":"the riser peaks: a roaring funnel reaching down, wind screaming"},
 {"t":1.0,"event":"release","strength":"ultimate","note":"the colossal bolt and the touchdown: the loudest thunder crack in the game over one deep sub boom, a huge water roar"},
 {"t":1.0,"event":"impact","note":"the funnel's roar starts (a spinning jet-engine roar of water) under the strikes"},
 {"t":1.2,"event":"pulse","note":"strike 2: thunder crack and splash"},
 {"t":1.4,"event":"pulse","note":"strike 3"},
 {"t":1.6,"event":"pulse","note":"strike 4"},
 {"t":1.8,"event":"pulse","note":"strike 5"},
 {"t":2.0,"event":"pulse","note":"strike 6"},
 {"t":2.2,"event":"pulse","note":"strike 7, the biggest after the first"},
 {"t":2.32,"event":"aftermath-start","note":"the funnel lets go: a deep groaning whoosh as the water drops out of the sky"},
 {"t":2.47,"event":"impact","note":"the water slams down: a long thunderous crash, then a rolling wave rushing outward"},
 {"t":5.5,"event":"loop-end","note":"the rain eases off"},
 {"t":6.0,"event":"aftermath-end","note":"dripping, electric fizz and a last distant rumble fade out"}]}
```

### F: Wave Ride (mobility, rides 4 s from 0.30 at 1.5x speed)

The caster surfs a board of churning storm sea with a white crest at its nose, a V of white-capped wake spreading
behind and a soaked trail, while a squall cloud follows overhead raining on them and flicking lightning into the
wake; the water crashes forward at the end.

- **Anticipation 0.00 to 0.28:** water swirls up round the feet (drops spiralling up), a foam ring decal spreads (r 1
  to 6), static crackles round the feet.
- **Release 0.30:** water erupts under the caster (crown scale 3, 16 drops, a foam ring decal r 2 to 10), a 0.4 bolt
  strikes the spot out of the sky, punch skill.
- **Ride 0.30 to 4.30:** a board of storm sea under the feet (a 2.6 thick body on the root's track), two arms of wake
  water spreading back from it in a V (1.3 thick, 4.4 studs out, one a little whiter), a foam crest curling at its nose
  (`ak_slash`, 4.4 across), foam slashes left on the ground in the V, spray flung off both sides every 0.07 s, wind
  speed lines rushing back past, a wet patch every 0.35 s; a squall cloud (4 `ak_cloud` pieces 9 up and 2.5 ahead)
  follows with a lag, its soft wisps trailing, raining on the rider; lightning flicks into the wake at 1.2, 2.1, 3.0
  and 3.9 with arcs crawling on the wet trail. (A wave sheet behind the rider stood between the camera and the rider
  like a slab in two checks: there is no wave behind the rider now.)
- **End 4.30, aftermath to 5.8:** the water crashes forward (the bodies fall, a crown scale 3.5 ahead, drops, a foam
  ring decal), arcs crawl on the last wet patch, the cloud thins out with a last flicker.

```json
{"move":"wave_ride","beats":[
 {"t":0.0,"event":"charge-start","note":"water swirling and gurgling up round the feet, a little static"},
 {"t":0.30,"event":"release","strength":"heavy","note":"the eruption under the feet: a big water burst with a thunder crack from above"},
 {"t":0.30,"event":"loop-start","note":"the ride bed: rushing surf under the board, wind roaring past, rain pattering (loops until 4.3)"},
 {"t":1.2,"event":"pulse","note":"lightning flicks into the wake: a medium crack and fizz"},
 {"t":2.1,"event":"pulse","note":"crack and fizz"},
 {"t":3.0,"event":"pulse","note":"crack and fizz"},
 {"t":3.9,"event":"pulse","note":"crack and fizz"},
 {"t":4.30,"event":"loop-end","note":"the surf bed stops"},
 {"t":4.30,"event":"impact","note":"the wave crashes down forward: a heavy breaking-wave crash"},
 {"t":5.8,"event":"aftermath-end","note":"spray settling, a distant rumble"}]}
```

### M1 chain (Water_M1_1 to 4; hits at 0.167, 0.167, 0.167, 0.233)

Each strike drags a rope of storm water off the striking palm along its whole swing and bursts on contact into a foam
crescent facing the camera with a static snap; the finisher calls a bolt down onto the target.

- **1 (left palm), 2 (right palm):** a SEA body trail (0.8 thick, FOAM highlight) from 0.03 to the hit; static flickers
  on the palm at 0.06. Contact: a FOAM `ak_slash` crescent growing to 7 across, stood up toward the camera (left of
  the head for 1, right for 2), over a dark SEA `ak_blade` 6.3 across, the palm's water gushing on 5.5 along the arm's
  line (a 1.25 body), a white flare 2.6, a forked static snap (0.18) from the palm to 2.2 ahead, 10 drops forward, a
  crown (scale 1.6) facing the caster. Punch light.
- **3 (right palm, flat sweep):** a crescent blade of storm water (8 across) sweeps across the front right to left
  with a foam edge, a crescent of real water riding it that falls, an arc along its edge and drops off its head,
  ending in a crown. Punch light.
- **4 (both palms, finisher):** both palms throw storm water forward (two short bodies, an 8-across blade facing the
  camera), and a bolt drops from 14 up onto the point 5 ahead (0.55 core, 3 branches, 2 restrikes): a pool of light 7
  across, spider arcs, a crown (scale 3), a foam ring decal (r 1 to 7), a wet patch with arcs crawling for 0.8 s.
  Punch skill.

```json
{"move":"m1_1","beats":[
 {"t":0.0,"event":"charge-start","note":"a short wet whoosh as water peels off the palm"},
 {"t":0.167,"event":"impact","strength":"light","note":"a slap of storm water with a tiny electric snap on top"},
 {"t":0.6,"event":"aftermath-end","note":"drips"}]}
```

```json
{"move":"m1_2","beats":[
 {"t":0.0,"event":"charge-start","note":"wet whoosh off the other palm, a touch higher"},
 {"t":0.167,"event":"impact","strength":"light","note":"slap of water and snap, different pitch from hit 1"},
 {"t":0.6,"event":"aftermath-end","note":"drips"}]}
```

```json
{"move":"m1_3","beats":[
 {"t":0.0,"event":"charge-start","note":"a sweeping whoosh of water right to left"},
 {"t":0.167,"event":"impact","strength":"light","note":"a splashing sweep that slaps across the front, small snap"},
 {"t":0.7,"event":"aftermath-end","note":"drips"}]}
```

```json
{"move":"m1_4","beats":[
 {"t":0.0,"event":"charge-start","note":"both palms draw water in (a bigger whoosh), static building"},
 {"t":0.233,"event":"release","strength":"heavy","note":"a heavy double splash thrown forward"},
 {"t":0.25,"event":"impact","note":"the bolt from above: a sharp thunder crack with a splash crown under it, one deep boom (the finisher's escalation)"},
 {"t":1.2,"event":"aftermath-end","note":"electric fizz on the wet ground fades"}]}
```

### On a fighter Tempest hits (`hit`, every move)

Storm water bursts off the body and static crawls over it, sized by tier (light, heavy for skills, finisher,
ultimate = levels 1 to 4):
- **every tier:** drops off the chest, a crown blown out the far side (scale 2 to 3.4), a FOAM `ak_slash` crescent
  stood across the blow growing to 6.5 to 9.2 across, a white flare, static arcs over the body (3 to 6).
- **heavy and up:** the arcs re-struck twice over 0.2 s, a foam ring stood up across the hit, a wet patch under them,
  and the storm answers: a bolt down onto the fighter (from 9 up for skills, 14 for the finisher, 24 for the ultimate;
  0.3 to 0.65 cores) onto a pool of light with spider arcs.
- **finisher and ultimate:** a foam ring decal at their feet and a thunder flash.

Sound note for the hit layers: a wet impact (a slap of heavy water) with an electric snap on top; finisher and
ultimate add a close thunder crack.

### Server effects (`effect`)

- **deflect** (a shot bounced off Eye of the Storm): a bolt from the storm wall in the shot's direction onto the
  deflection point, a white flare, a foam ring stood up facing out, spray thrown back out, a small crown. Sound: a
  thunder snap with a splash.

## 3. Captures

Studio, the `game` view (the camera behind, 3 right, 4 up, 10.5 back), on the sand floor, frames at 60 fps
(`art/vfx/review.py`; the hit and deflect sheet from `hitcheck.py` in the session scratchpad: Tempest.hit and
Tempest.effect called on a stand-in 12 studs ahead). Sheets in `art/vfx/out/review/`:

| Move | Sheet | Frames |
| --- | --- | --- |
| Z Squall Blade | `tempest_z_game.png` | 6, 14, 18, 21, 24, 27, 30, 34, 40, 60, 100 |
| X Waterspout Lance | `tempest_x_game.png` | 8, 18, 20, 22, 25, 28, 34, 45, 60, 90, 130, 170 |
| C Eye of the Storm | `tempest_c_game.png` | 10, 18, 24, 32, 40, 90, 160, 198, 206, 230 |
| V Typhoon | `tempest_v_game.png` | 30, 45, 60, 63, 70, 84, 100, 120, 140, 150, 160, 200, 300 |
| F Wave Ride | `tempest_f_game.png` | 10, 18, 24, 40, 100, 200, 262, 280, 320 |
| M1 1 (Water_M1_1) | `tempest_m1_1_game.png` | 4, 8, 10, 12, 16, 26 |
| M1 4 (Water_M1_4) | `tempest_m1_4_game.png` | 6, 12, 14, 16, 20, 30, 48 |
| hit (light, heavy, finisher, ultimate) and deflect | `tempest_hit_game.png` | 0.03, 0.09, 0.2 s after each |

What the rounds fixed (each from a capture):
1. First round: lightning read as thin white sticks (stronger sheath and halo); cloud flashes read as cyan balloons
   (a one-frame white-blue blaze, then lit grey); separate cloud lumps read as floating rocks (continuous rings,
   shaded pieces, soft wisps round them); the eyewall's long spirals swept past the camera as pipes (twisting columns);
   the forward lance was end-on and invisible (spouts well off the line, a wider drill, the sea thrown aside); the
   wave behind the rider blocked the camera (a V wake instead); ArtKit.groundWave's dozens of dust sheets greyed the
   typhoon out (a thin mist of a few sheets).
2. Second round: thunder lights at brightness 7 and range 40 bleached the sunlit sand to a cream sheet (now 1.4 to
   2.3, range 30 at most, guide 4.2); fat foam rings across the lance read as white bubbles (thin, see-through); the
   typhoon's pressure dome read as a pale disc (gone); the collapse's flat torus read as a paddling pool (six arcs of
   real sea racing out and falling).
3. Third round: every large flat 3D ring on the ground read as a white plate (the guide's "solid floor"): ground
   rings are the ring decal now, the eyewall's inward pull is arcs of real sea.
