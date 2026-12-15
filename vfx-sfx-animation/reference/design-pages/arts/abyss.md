# Abyss: the Art (Arts overhaul, 2026-11-08)

Owner: the Abyss session. Code: `src/client/Arts/Abyss.luau` (drawn with `ArtKit`). Brief: `docs/ARTS_OVERHAUL.md`.
Element water, legendary, standard (no phase). Server effect: `blink` (Deep Dive).

## 1. Concept: the crushing deep

Abyss is not Tide recoloured. Tide is bright, sunlit glass water; Abyss is **the bottom of the ocean coming up to meet
you**: black water so deep no light reaches it, lit only from inside by bioluminescence (cyan glints, glowing veins,
eyes that open in the dark), under a pressure that crushes. Every move **pulls in before it bursts out**: specks spiral
inward, rings collapse, domes of pressure contract, the view narrows, a beat of held pressure, then the deep surges up
and out. Things **rise from below** (tentacles, a jaw, geysers) and sink back. Its signature is a **bite**: every hit
closes like a maw, from the M1's little snap of glowing fangs to the leviathan's jaw that runs down the 55-stud line.

**Palette** (Abyss's own; the module ignores `FXTemplates.PALETTES.abyss`):

| Name | Hex | Where |
| --- | --- | --- |
| INK | `#03080F` | the black water itself: blades, tentacles, the orb, the leviathan's body and jaws |
| DEEP | `#071E36` | dark glass: the orb's shell, deep pools, the jaw's glass |
| TRENCH | `#0D3F6B` | pressure glass: domes, pressure spheres, shells (the world bends behind it) |
| BIOLUME | `#29F0FF` | the bioluminescent light (the Art's hot colour): veins, cut scars, eyes, rims, specks |
| GLINT | `#E6FFFF` | white-hot core, a frame or two only (flares, the start of a scar) |
| LURE | `#7B5CFF` | photophore violet: rift edges, the eye's corona, afterglow as light cools |
| MURK | `#0A1626` | the ink murk that hangs after a hit (soft sheet) |
| SPLASH | `#10426E` | crown splashes (navy glass that still catches light: an INK crown read as a black pot) |
| DIM | `#3A5FA8` | the ultimate's tint: the world drops into deep-sea dark |

**Materials:** Glass in INK for every body of water (`WaterFX.body`, falling and splashing for real, with a BIOLUME
highlight streaming along it like a living sheen); Glass in TRENCH for pressure (domes, spheres, shells); Neon for
light only (BIOLUME veins and scars built from 3D cylinders, eyes, fangs, photophores, specks, rims, cracks), white-hot
GLINT only for the first frames; ground decals for the dark pools; the soft smoke sheet tinted MURK is the only flat
piece (the ink murk after a hit).

**Shape language:** hooks and fangs, paired arcs that close like a bite, crescents of black water with a glowing cut
line left in the air behind them, rings that collapse inward, tentacles that rise, curl and slam, jagged glowing rifts in
the ground, eyes. No flames, no bolts, no stars, no puffy clouds.

**Motion signature:** *crush, hold, surge, sink.* Inward first, a held beat of pressure, a violent release, then the
water falls back and the light keeps pulsing in the dark pools it leaves.

**What no other Art looks like:** its mass is black and its light comes from inside it (every other Art is a bright mass
on a dark edge); it moves inward before outward; it draws creature parts (eyes, jaws, tentacles, photophores); and its
ultimate turns the lights out so the bioluminescence blazes.

**Kit pieces:** the Art kit's `ak_jaw`, `ak_fang`, `ak_eye`, `ak_horn`, `ak_blade`, `ak_slash`, `ak_torus`, `ak_dome`,
`ak_crack`, `ak_funnel` when loaded (`ArtKit.has`); every one has a fallback from the main kit or plain parts, so nothing
turns into a placeholder ball. The hero shockwaves are **hoops**: rings drawn as a real 3D tube of glowing Neon
segments (crisp from any side, constant thickness at any radius); small and many rings use the kit's torus.

**Round 1 lessons (2026-11-08, first Studio capture):** TRENCH glass at t 0.3 to 0.45 drew as solid blue balls and
jelly domes that hid everything (pressure glass is now t 0.72 to 0.8: distortion, not a ball); a column of water in the
middle of the line hid the leviathan (the release now erupts either side of it); a dome round the caster engulfed the
camera (replaced by hoops collapsing onto the body); crowns in INK read as black flower pots (splashes use SPLASH
`#10426E`, navy glass that still catches light); M1 contacts straight ahead hid behind the head (they land beside
it now); tentacles at 2.7 thick with no taper read as black posts (now a 3.2 base body under a 1.4 whip, an S-curve,
a writhe, suckers).

**Round 2 lessons:** the rift and the eyes 10.5 studs out were drawn but sat right behind the caster's body from the
camera behind (anything on the ground within about 12 studs straight ahead is hidden by the body): the rift now runs 5
to 24 studs out with light escaping up out of it, and the eyes open 17 studs out, 5 wide. The leviathan's jaw (20 wide,
16 deep) surging up 3.5 studs out swallowed the camera; it now surges up 8 studs out. Hoops in PALE read as white wire;
they are BIOLUME now. Every big impact also throws a ring of black water out over the ground.

**Round 3 lessons:** eyes on the ground 17 studs out still sat behind the body (only one showed): they now ride on the
top of a dark head that surfaces in the rift, 2.6 above it, so they show above the caster's head; the leviathan now
surges up 11 studs out (its lower jaw swept through the caster's feet at 8). Glass domes, even at t 0.86, read as glass
lids over the pool and the blast: gone (hoops carry the crush). Z's flying cuts went straight ahead behind the body: they
now fly off toward the side each blade swept to. A crown on a body read as a bowl round the victim: hits throw jets.

**Round 4 lessons:** the two eyes now show either side of the caster's head through the whole charge, with the light
shafts rising behind it. Z's flying cuts, laid flat along their flight, read as blue slabs from behind: they now stand
face-on to the camera, arcs bulging up and tipped like their blade. A pressure sphere on an ultimate hit read as the
victim trapped in a bubble (a hoop now); the release's ground ring washed the bottom of the frame out (gone).

## 2. Moves (numbers from `config/economy.json powers.abyss`; times in seconds from the cast)

Frame data (server, fixed): skills hit at 0.30, the ultimate at 1.00. Camera: 12 back, 4 up.

### Z: Abyssal Slash (melee, range 14, width 10, 2 hits at 0.30 and 0.40, soaked)
Two colossal crescents of black water cleave across the front in an X; a glowing cut is left hanging in the air where
each passed, and the crossing bursts with pressure.
- **Anticipation (0.00 to 0.30).** The body charges cyan (`ArtKit.charge`). A black water tendril coils round the striking
  forearm (`WaterFX.body`, 0.8 thick); bioluminescent specks spiral in to the hand from 4 studs; a dark pool spreads
  under the feet (r 6) and a cyan ring collapses inward over it (r 7 to 2): the pressure drawing in. A pressure sphere
  (TRENCH glass 1 to 2.4) and a cyan heart (0.6 to 1.6) swell in the hand from 0.18.
- **Release 1 (0.30).** Blade 1 (right hand, right to left, rising): a crescent of black water 2.6 thick, radius 6
  growing to 11 as it flies, sweeping 165 degrees in 0.13 s on a plane rolled 35 degrees (from behind it reads as a "\"
  20 studs wide and 11 tall). Behind its edge, the **cut** is drawn into the air as it passes: a chain of 3D Neon
  segments (PALE core 0.55, BIOLUME sheath 1.4, a faint glow 2.2) that holds about 1.2 s. Drops are flung off its head.
  Then the cut **flies on**: a crescent of black glass (`ak_blade`, 13 to 18 wide) edged in light (`ak_slash`) races out
  to the move's 14-stud reach in 0.26 s, off toward the side the blade swept to (38 degrees), standing face-on to the
  camera (its arc bulging up, tipped like its blade), and bursts there (crown, drops, a hoop). Punch: skill.
- **Release 2 (0.40).** Blade 2 (left hand, left to right, rising, rolled the other way): the "/" that crosses the first
  cut into an X.
- **Impact (0.43).** At the crossing, 8 to 10 studs out at chest height: a GLINT flare (7.5) that cools to BIOLUME, a
  pressure sphere (1 to 11), a **bite** 9 studs across snapping shut on it, a hoop standing across the line (r 1.5 to 11)
  and a LURE hoop after it (r 1 to 7), 24 black drops thrown out, a crown splash on the ground (scale 4.6), 14 specks, a
  light. Punch: heavy.
- **Aftermath (0.5 to 2.6).** The X of cuts hangs there and **bleeds**: black drops fall off it for 0.9 s while it cools
  GLINT to BIOLUME to LURE and fades by 1.4. The blades' water falls and splashes (WaterFX's fall), two long wet slashes
  on the ground, bioluminescent specks lying on the ground glowing for 2 s, MURK ink hanging at the crossing, a slow
  ripple ring (r 2 to 9) under it.

### X: Pressure Orb (projectile, speed 120, range 100, radius 5, soaked, skill knockback)
The deep crushed into one sphere so dense it bends light; it flies trailing rings of pressure, and where it lands it
implodes, then detonates.
- **Anticipation (0.00 to 0.30).** Three black water tendrils spiral in from 7 studs round the caster and pour into the
  right hand; the orb grows there (DEEP glass 0.5 to 3.4, BIOLUME heart, GLINT core), two cyan gyro rings spin round it
  on crossed axes, and cyan rings collapse onto it three times (r 4 to 0.6, every 0.08): the pressure building. Specks
  get sucked in. The body charges.
- **Release (0.30).** The shot leaves (the flight below). At the hand: a recoil ring standing across the aim (r 1 to 7),
  a flare (4), black drops sprayed out of the palm. Punch: skill.
- **Flight (0.30 until it ends, up to 0.83 s).** A 4.2-stud black glass orb with a BIOLUME heart and GLINT core; a TRENCH
  pressure shell pulsing out round it every 0.09 s (1.1 to 1.9 times its size); two gyro rings spinning on crossed axes;
  two black water streams coiling round its path behind it (1.3 thick, grown in over 0.15 s so they never smear over the
  thrower); from 0.08 s a **pressure ring left behind across its line every 0.07 s** (r 3 to 7.4, BIOLUME to LURE, the
  kit's torus or a thin hoop): from behind they race away as concentric rings; specks shed.
- **Impact (at the shot's end).** First it **implodes** (0.1 s): an INK glass sphere 8 to 1.5 and a ring collapse onto
  the point, specks sucked in. Then it **detonates**: a GLINT flare (10.5), a faint pressure sphere (2 to 14), a hoop
  standing across the line (r 2 to 16) and a LURE one after it, ground rings racing out (r 19 BIOLUME, 12 LURE), a black
  geyser (16 tall, 4 thick, falls back), a ring of black water shoved out over the ground (r 2 to 16), **seven jets of
  black water** flung out 12 studs and falling, 30 drops, a crown (scale 6.2), glowing cracks (r 7.5), a light. Punch:
  heavy.
- **Aftermath (to 2.6 after impact).** A dark pool (r 7) with a cyan rim turning slowly, specks rising out of it for
  2.2 s, the cracks cooling to LURE, an echo ring (r 2 to 10) at +0.5, MURK ink.

### C: Undertow Lock (area r 12 at the aim, range 40, 3 hits at 0.30, 0.50, 0.70, pull 8, stun 0.9, soaked)
The ground at the aim opens into an abyssal whirlpool; tentacles burst out of its rim and drag everything into the
glowing eye at its centre; the pressure crushes down and erupts.
- **Anticipation (0.00 to 0.30).** At the aim: a dark disc spreads to r 13; a BIOLUME rim fades in at r 12 and turns;
  glowing cracks run across it; specks rise out of it; black water spurts out of it three times (0.15, 0.22, 0.27). The
  caster's body charges.
- **Release (0.30, pulse 1).** The vortex: four black water streams (3 thick) swirl down from a raised rim (1.6 up) into
  the centre for 1.1 s; a black glass funnel (`ak_funnel`, 19 to 23 across) and a glowing spiral spin down into the
  ground; the **eye** (a BIOLUME heart 4.2, GLINT core, LURE corona 8) opens at the centre; **five tentacles** (3.2 thick
  at the base, tapering, 14 to 16.5 tall) burst up out of the rim at r 10.3 in crown splashes: they rise leaning out,
  sway, curl over in an S, each with a bioluminescent bulb on its tip and three glowing suckers along its inner side.
  A hoop collapses over the pool. Punch: skill.
- **Pulse 2 (0.50).** The tentacles slam their tips into the centre: a crown splash (scale 5.2), a hoop collapsing
  inward (r 13.5 to 2: the pull), a flare, 14 drops. Punch: skill.
- **Pulse 3 (0.70).** They rise and slam again; the pressure over the whole area crushes in (two hoops, at the ground and
  3.5 up, collapsing from r 14 in 0.13 s), then at 0.82 **the whole pool erupts**: a black geyser 22 tall and 5 thick,
  three smaller spouts round it (8 to 11 tall), six jets flung out 12 studs, a ring of black water shoved out to r 17, a
  crown (scale 7.5), a GLINT flare (11), a hoop racing out over the ground (r 2 to 18), ground rings (r 18 BIOLUME, 12
  LURE), 30 drops and more raining back. Punch: heavy.
- **Aftermath (0.9 to 3.2).** The tentacles let go and fall into splashes; the vortex sinks and winds down; the rim
  shrinks (r 12 to 4) and fades; the dark disc and its cracks stay 2.5 s, cooling to LURE; specks drift up for 2.2 s;
  MURK ink round the rim.

### V: Leviathan's Maw (line, range 55, width 18, speed 45, 5 hits at 1.244, 1.489, 1.733, 1.978, 2.222, heavy, soaked)
The lights go out. Two eyes open in a rift in the ground. A leviathan surges out of it, a jaw 20 studs wide, and runs the
55-stud line snapping on every hit, tearing a glowing trench behind it, then rears up and dives back into the earth in a
mountain of black water.
- **Charge (0.00 to 1.00).** The world dims to deep-sea dark (DIM, 0.85) and the view narrows; the body charges full.
  Three black water streams (1.6 thick) spiral up round the caster; specks swirl in from 8.5 studs. A **rift** tears open
  in the ground from 5 to 24 studs out (two jagged glowing edges up to 3.8 apart, black water between them) and
  **shafts of light escape up out of it**, more and taller toward the release (6 to 24 studs, 1 to 2.2 thick), a light
  under it; from 0.3 **the top of a huge dark head surfaces in the rift** 17 studs out (black glass 16 x 8 x 13, a faint
  BIOLUME shell, rising 6 studs) and **two eyes open on it** (BIOLUME almonds 5.2 wide with slit pupils and LURE coronas,
  2.6 above it, looking at the caster): something is coming up. Three hoops of light collapse onto the caster, faster
  each time (the pressure). Black water spurts out of the rift at 0.70, 0.82 and 0.92.
- **Release (1.00).** The rift erupts: a GLINT flare (14), a crown (scale 8.2), 40 drops, six jets, a hoop standing
  across the line (r 3 to 22), and **two walls of black water** (geysers 20 tall, 5 thick) bursting
  up either side as the **leviathan** surges out between them, 11 studs out: an upper and a lower jaw (`ak_jaw` x2, 20
  wide, black glass with a BIOLUME glow shell), a glowing gum line along each jaw, 14 glowing fangs (4.4 long), a skull
  of black glass over the upper jaw with two eyes (4.6) glowing on its flanks, a body of black water (6.8 thick) arching
  out of the ground behind the head and diving back under it about 27 studs back, five photophores along its back each
  with a glowing spine. It rises to 8 studs and runs the rest of the line (44 studs in 1.22 s, so it reaches the end on
  the last hit), bobbing and swaying like a sea serpent, specks streaming off its photophores. Punch: ultimate (impact frames with the silhouettes, FOV kick,
  bloom). The dim eases to 0.6 and holds through the run.
- **Travel (1.00 to 2.22).** The jaw opens wide between hits and **snaps shut on every pulse**; walls of black spray peel
  off both sides of the head; behind it a **glowing trench** is torn into the ground (a jagged BIOLUME line, LURE sheath,
  dark pools and wet ground along it).
- **Pulses 1 to 5 (1.244 to 2.222).** The snap: a GLINT flare (9) at the mouth, a hoop standing across the line (r 3 to
  17) and a LURE one after it, a crown splash beside the head (scale 6.5, alternating sides), 16 drops, specks. Punch:
  heavy.
- **Finale (2.37).** At the 55-stud end it rears up to 16 studs and dives into the ground: a GLINT flare (18), a black
  eruption 40 tall and 10 thick with two more either side (22 tall), ten jets flung 18 studs, a ring of black water
  shoved out over the ground (r 4 to 30), a crown (scale 11.5), 50 drops raining, a faint pressure dome (r 3 to 30),
  ground rings (r 37 BIOLUME, 26 LURE), hoops standing across the line (r 4 to 28) and racing over the ground (r 3 to
  34), giant glowing cracks (r 16). Punch: ultimate.
- **Aftermath (2.45 to 7.0).** Black rain falls over the end for 1.6 s; the trench glows the whole 55 studs and cools
  BIOLUME to LURE, fading by 5.5; specks drift up off it for 3.5 s; a dark pool (r 12) with a turning rim at the end;
  MURK ink along the trench; at 3.6 a pulse of light runs back along the trench toward the caster (something is still
  moving down there); the dim lifts over 1.4 s.

### F: Deep Dive (blink 36, soaked)
The caster plunges into a black pool at their feet and is gone; a glowing wake streaks under the ground; they burst out of a
black geyser 36 studs on.
- **Anticipation (0.00 to 0.17).** A dark pool opens under the feet (r 5) with a turning BIOLUME rim; black water climbs
  the body in two spirals; specks swirl in.
- **Hide (0.17 to 0.44).** The body plunges (`ArtKit.hide` for every client): a ring of black water rushes in to the
  feet (r 6 to 0.6), three jets and 14 drops thrown up, a ring. Punch: light.
- **Release (0.30).** The blink. Under the ground: a black water body (3 thick) streaks the 36 studs in 0.12 s with its
  back breaking the surface and a **glowing fin** (`ak_horn`, 3.6 tall) slicing along over it like something huge
  swimming just under the floor; a glowing wake line drawn behind it, ripple rings every 6 studs, wet ground along it.
- **Surface (0.42).** A black geyser (14 tall, 3.8 thick, falls back), four jets, a crown (scale 5.4), 24 drops, a flare
  (7), a hoop racing out over the ground (r 1 to 11) and a ground ring (r 12); the body appears at 0.44. Punch: skill.
- **Aftermath (0.5 to 2.2).** Both pools stay (r 4 and 5) with their rims and rising specks; the wake line fades by 1.4.

### M1 chain (Water_M1_1 to 4; hits at 0.167, 0.167, 0.167, 0.233)
Every hit is a **bite**: black water pours off the striking hand along its whole swing (a `WaterFX.body` trail 0.9 thick
with the BIOLUME sheen, specks shed along it), and on contact two rows of glowing fangs snap shut on the point.
- **1 (left hand) and 2 (right hand):** the trail, and a whip of black water (1.1 thick) flung from the shoulder out to the
  bite, bowing out to the side; on contact, 5.4 studs out, 4 to the left (hit 1) or 2.4 to the right (hit 2) and 1 up (the
  camera sits behind and to the right: 1.8 to the left landed right on the head), a bite 6 studs across facing the camera
  (an upper and a lower row of Neon fangs closing in 0.07 s and holding 0.24 s), a GLINT flare (3.2), a hoop across the
  strike (r 0.8 to 3.8), 8 drops. Punch: light.
- **3 (right palm sweep):** the trail plus a sheet of black water flung across the front right to left, a glowing arc
  along it and the bite at its far end.
- **4 (both palms, finisher):** both hands' trails and whips, a big bite (10 studs) 7 out and 1.7 up past the body's
  outline, a pressure burst (implosion, sphere 1 to 8, three jets, crowns, 16 drops, a hoop r 0.8 to 7), specks, ink.
  Punch: skill.

### hit (every hit Abyss lands, sized by tier)
On the victim: a bite of glowing fangs snaps shut on the body (2.8 to 6.4 studs by tier), two to four short jets of black
water and drops thrown off it, a GLINT flare cooling to BIOLUME, a ring round the waist; heavy and up: two or three black
water tendrils wrap round the body for 0.45 s (the deep grabbing them), specks, a wet patch; ultimate: a hoop racing out
round it (r 1 to 7), MURK ink and a light.

### effect
`blink`: drawn by the cast (the dive, the hide and the surfacing run on every client); returns true so the generic burst
doesn't draw over it.

## 3. BEATS (for the sound lead: deep water and pressure, never another Art's take)

Abyss's voice: deep, muffled, pressurised water. Heavy liquid whooshes and wet tears, sub-bass pressure implosions
(a suck-in then a "whump"), the groan and creak of a hull under pressure, big dark splashes and water crashing back down,
deep bubbling, and for the leviathan a huge, muffled, guttural roar. No synth, no fire, no thunder.

```json
{"move":"abyssal_slash","beats":[
 {"t":0.0,"event":"charge-start","note":"black water welling round the forearm: a low submerged swirl with a pressure creak, quiet"},
 {"t":0.25,"event":"charge-peak","note":"the held beat: a short muffled throb of pressure in the hand"},
 {"t":0.30,"event":"release","strength":"heavy","note":"blade 1: a heavy liquid whoosh tearing right to left, thick water ripping, peak aligned on 0.30"},
 {"t":0.40,"event":"release","strength":"heavy","note":"blade 2: the crossing whoosh, pitched lower and longer than blade 1"},
 {"t":0.43,"event":"impact","note":"the X bursts: a deep pressure whump (sub implosion-pop) and a wet snap of jaws (the bite) under a big dark splash"},
 {"t":0.59,"event":"impact","note":"blade 1's flying cut bursts 14 studs out: a heavy wet slap, smaller than the X"},
 {"t":0.69,"event":"impact","note":"blade 2's flying cut bursts: the same slap, a little lower"},
 {"t":0.75,"event":"aftermath-start","note":"the cuts bleed: heavy drips and black water pattering onto the ground"},
 {"t":2.6,"event":"aftermath-end","note":"last drips, a low wet hiss as the puddle settles"}]}
```

```json
{"move":"pressure_orb","beats":[
 {"t":0.0,"event":"charge-start","note":"water sucked in from all sides into the hand: a rising inward rush, deep and muffled"},
 {"t":0.08,"event":"pulse","note":"each collapsing ring (0.08, 0.16, 0.24): a tight pressure squeeze, rising in pitch"},
 {"t":0.26,"event":"charge-peak","note":"the orb at full compression: a dense heartbeat throb"},
 {"t":0.30,"event":"release","strength":"heavy","note":"a pressurised launch: a deep thump and a rush of water forward, like a torpedo leaving its tube"},
 {"t":0.30,"event":"travel-start","note":"loop on the shot: a churning underwater roar with bubbling, a soft pressure pulse every 0.06 s"},
 {"t":1.13,"event":"impact","note":"at the shot's end (0.3 to 1.13 s; full range shown): a sharp 0.1 s suck-in, then a huge deep detonation and a black splash crashing down"},
 {"t":1.25,"event":"aftermath-start","note":"water falling back, the pool bubbling deep"},
 {"t":3.7,"event":"aftermath-end","note":"the last bubbles"}]}
```

```json
{"move":"undertow_lock","beats":[
 {"t":0.0,"event":"charge-start","note":"the ground at the aim cracks open: a deep hull groan from below, water gurgling up through cracks"},
 {"t":0.15,"event":"pulse","note":"pre-spurts at 0.15, 0.22, 0.27: small wet bursts, each a little bigger"},
 {"t":0.30,"event":"release","strength":"heavy","note":"the whirlpool erupts: a roaring vortex (a drain at huge scale) and the tentacles bursting up (wet heavy whooshes)"},
 {"t":0.30,"event":"loop-start","note":"bed: the whirlpool's sucking swirl, low"},
 {"t":0.50,"event":"pulse","note":"the tentacles slam into the eye: a heavy wet slap with a thud"},
 {"t":0.70,"event":"pulse","note":"the second slam, then the pressure crushing in (a deep squeeze)"},
 {"t":0.82,"event":"impact","note":"the geyser: one deep boom and a column of water roaring up"},
 {"t":1.40,"event":"loop-end","note":"the vortex winds down: a descending gurgle"},
 {"t":1.0,"event":"aftermath-start","note":"water falling back, tentacles splashing down"},
 {"t":3.2,"event":"aftermath-end","note":"the pool settles"}]}
```

```json
{"move":"leviathans_maw","beats":[
 {"t":0.0,"event":"charge-start","note":"the lights go out: a riser of deep rumble and pressure creaks building (no synth)"},
 {"t":0.30,"event":"pulse","note":"a head surfaces in the rift and its eyes open: a low guttural growl under the rumble"},
 {"t":0.70,"event":"pulse","note":"pre-spurts at 0.70, 0.82, 0.92: wet bursts out of the rift"},
 {"t":0.95,"event":"charge-peak","note":"the riser at its tightest: a pressure groan about to break"},
 {"t":1.00,"event":"release","strength":"ultimate","note":"ONE deep boom, a massive water eruption and the leviathan's roar (huge, muffled, guttural)"},
 {"t":1.00,"event":"travel-start","note":"loop: a torrent plowing forward, a wall of water rushing along the line until 2.22"},
 {"t":1.244,"event":"pulse","note":"jaw snap 1: a deep wet crunching bite (a clamp and a bony thud)"},
 {"t":1.489,"event":"pulse","note":"jaw snap 2, a different pitch"},
 {"t":1.733,"event":"pulse","note":"jaw snap 3"},
 {"t":1.978,"event":"pulse","note":"jaw snap 4"},
 {"t":2.222,"event":"pulse","note":"snap 5 as it rears up: the roar again, shorter"},
 {"t":2.37,"event":"impact","note":"the dive: the biggest boom and a mountain of water erupting"},
 {"t":2.45,"event":"aftermath-start","note":"black rain pattering and water crashing back down (a long tail)"},
 {"t":3.62,"event":"pulse","note":"something still moving down there: a distant deep groan running back along the trench"},
 {"t":7.0,"event":"aftermath-end","note":"the rain stops; the last drips"}]}
```

```json
{"move":"deep_dive","beats":[
 {"t":0.0,"event":"charge-start","note":"a dark pool opens: a deep gurgle"},
 {"t":0.17,"event":"hide-start","note":"the plunge: a deep splash and a muffled underwater whoomp"},
 {"t":0.30,"event":"travel-start","note":"a fast muffled rush under the ground"},
 {"t":0.42,"event":"impact","note":"surfacing: a big upward splash burst"},
 {"t":0.44,"event":"hide-end","note":"(the body is back)"},
 {"t":0.50,"event":"aftermath-start","note":"water falling back, both pools bubbling"},
 {"t":2.2,"event":"aftermath-end","note":"quiet"}]}
```

```json
{"move":"m1","beats":[
 {"t":0.03,"event":"travel-start","note":"hits 1 to 3: a short wet swish off the hand (each hit its own pitch)"},
 {"t":0.167,"event":"impact","note":"hits 1 to 3: the bite: a tight wet snap with a small dark splash"},
 {"t":0.233,"event":"impact","note":"hit 4 (finisher): a bigger snap, a pressure whump and a heavy splash"},
 {"t":0.9,"event":"aftermath-end","note":"drips"}]}
```

## 4. CAPTURES

Game camera (12 back, 4 up), sand floor, `art/vfx/review.py` frames (the clips' 60 fps frames; skills hit at 18, the
ultimate at 60). Five Studio rounds on 2026-11-08; the sheets below are the last.

| Move | Sheet | Frames |
| --- | --- | --- |
| Z Abyssal Slash | `art/vfx/out/review/abyss_z_game.png` | 0, 12, 18, 21, 24, 28, 34, 40, 50, 70, 110 |
| X Pressure Orb | `art/vfx/out/review/abyss_x_game.png` | 0, 10, 16, 19, 24, 30, 34, 38, 44, 56, 80, 140 (impact at 28 studs: 32, detonation 38) |
| C Undertow Lock | `art/vfx/out/review/abyss_c_game.png` | 0, 12, 18, 22, 26, 30, 36, 42, 46, 50, 56, 70, 100, 160 |
| V Leviathan's Maw | `art/vfx/out/review/abyss_v_game.png` | 0, 20, 40, 55, 61, 66, 74, 82, 90, 104, 119, 134, 142, 148, 160, 190, 250, 340 |
| F Deep Dive | `art/vfx/out/review/abyss_f_game.png` | 0, 8, 11, 16, 19, 22, 25, 28, 34, 50, 90 (the review's body doesn't blink: it shows again at the start) |
| M1 1 to 4 | `art/vfx/out/review/abyss_m1_1_game.png` ... `abyss_m1_4_game.png` | 4, 8, 10, 13, 18, 26 (4: 6, 12, 14, 17, 22, 32, 48) |
| hit (heavy left, ultimate right) | `art/vfx/out/review/abyss_hit_game.png` | t 0.04, 0.12, 0.25, 0.45 s |

The review runs the cast alone: no sounds, no server effects, no hits; shake, FOV kicks and impact frames are off.
