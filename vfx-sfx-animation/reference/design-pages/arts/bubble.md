# Bubble: the Art (Arts overhaul, 2026-11-09)

Owner: the Bubble session. Code: `src/client/Arts/Bubble.luau` (drawn with `ArtKit`). Brief: `docs/ARTS_OVERHAUL.md`.
Element water, uncommon, standard. Moves and numbers: `config/economy.json` `powers.bubble` (read only). Server effect:
`shield_pop` (Bubble Shield breaking). The old look (`PowerFX2b.luau` `bubblePower()` and its bubble system) is
replaced; its gameplay links are kept: Bubble Shield watches `EB_Shield` (it goes quietly when the server breaks it
and draws the burst on `shield_pop`, pops into drops when its time runs out, goes quietly if the server never put one
up); Trap Bubble closes on a fighter only when the shot's impact says it ended on one (`endedOnFighter`), for the
server's hold seconds; the shield and the hop's bubble follow the fighter.

## 1. Concept: soap bubbles, huge and gleaming

Bubble is the **bright, playful** water Art. Abyss is the black deep lit from inside; Tempest is a storm at sea; Tide
throws candy-blue water. Bubble throws **soap bubbles**: big, clear, glossy spheres that mirror the sky, with a soap
film's colours sliding round their rims (aqua, lilac, pink, gold, mint), a white window glint on each, wobbling and
squashing like jelly as they fly, and popping with a snap of their skin into real drops, crowns and wet ground with
suds left lying on it. Everything it draws is a sphere or a sphere's edge. Its power is **numbers and chains**: a
volley of five, a trap that swallows, a dome, and the ultimate's spiral of a hundred bubbles that chain-pops in a
cascade.

**Palette** (Bubble's own; the module ignores `FXTemplates.PALETTES.bubble`):

| Name | Hex | Where |
| --- | --- | --- |
| FILM | `#EAFBFF` | the bubbles' clear glass skin (tinted 12 to 45% toward the film colour of the moment) |
| AQUA | `#6FE6FF` | film colour (rims, edges, shells), the shield's and hop's charge |
| LILAC | `#B48CFF` | film colour |
| PINK | `#FF7AD9` | film colour, the trap's and storm's charge, the storm's flashes |
| GOLD | `#FFD45C` | film colour |
| MINT | `#7DFFC4` | film colour |
| GLINT | `#FFFFFF` | window glints; the white-hot core of a flash (a frame or two) |
| SOAP | `#7AD3F2` | soapy drops (`WaterFX.drops`) |
| CROWN | `#8FDDF5` | crown splashes |
| SUDS | `#F2FAFF` | foam on the ground (the `foam` decal: suds lying, and rings of suds racing out) |
| DIM | `#D7D7FF` | the ultimate's tint (strength 0.5: a cool lavender haze; pink turned the sand pink) |
| HAZE | `#E8DEFF` | the screen flash on the storm's big beats (a pale lilac; a pink flash washed the frame) |

Neon pieces (the edge rings, the shield's bands of light) use deeper versions of the same five, because Neon renders
about twice as bright as its colour (pastel Neon came out white): aqua `#28BEEB`, lilac `#8C5AF0`, pink `#E632AA`, gold
`#EBAA14`, mint `#28DC96`. The ForceField film and the glass tint use the pastels.

The film colours cycle: each bubble has its own phase and speed (0.16 to 0.9 cycles a second), its ForceField film at
the phase, its Neon edge 0.4 ahead, its glass tint 0.7 ahead, so a cluster shimmers through every colour at once.

**Materials** (from a Studio swatch, 2026-11-09):
- **The body:** the water kit's smooth ball (`wball`, a MeshPart, so it stretches for the wobble) in **Glass** at
  t 0.56 to 0.8 with **Reflectance 0.4**: the gloss is the sky mirrored in it. (The main kit's `orb` is faceted; a
  plain Ball part can't stretch.)
- **The film:** a second `wball` in **ForceField** at 1.03 times the body: a shimmering coloured rim exactly where a
  soap film shows its colours. ForceField does nothing on a SpecialMesh sphere; it needs the MeshPart.
- **The edge:** the Art kit's torus in **Neon** (t 0.28) hugging the outside of the silhouette, built in the camera's
  frame every frame. **Glass hides anything see-through behind it**, so the edge sits just outside the glass (inside it
  vanished) and the glints sit on the glass's front face.
- **The glints:** a squashed white Neon sphere up on the left of each bubble's face (fixed to the light, it doesn't
  roll with the wobble) and a small one low on the right; they flare when a bubble "catches the light".
- **Pops and waves:** an expanding **ForceField** shell (a thin bright ring at any size). The kit's torus rings read
  as thick white tubes past a few studs (the first capture: white donuts everywhere), so the Art draws no big Neon
  rings.
- **Water:** `WaterFX.drops` in SOAP, `WaterFX.crown` in CROWN, `WaterFX.wet`; the `foam` decal in SUDS
  on the ground. Flashes are brief Neon balls (t 0.4 white core cooling to the film colour, t 0.84 glow).

Tiers by what a bubble carries: 1 glass alone (foam, specks), 2 glass and film (small bubbles), 3 glass, edge and glint,
4 everything (the heroes). Far casts drop a tier; a budget of 380 parts (times quality) degrades tiers before it
refuses one; garnish is `minor` (refused past 60%).

**Round 1 lessons (2026-11-09, first Studio capture):** the kit's torus rings (film rings, the skin snapping on a
pop) drew as thick white donuts at any size past a few studs (their tube is a tenth of their width), so pops and waves
are ForceField shells now; the `ring` decal tinted pink or aqua with glow lay on the sand as big coloured blobs and the
storm's glass-and-film domes read as lids over the area (ground waves are suds racing out now, no domes); one
straight-ahead bubble at the hit's 5 studs sat over the shoulder in one spot and read as hovering, not flying (each
shot keeps to its palm's side, floats above the line and leaves a string of bubbles back to the palm); the storm's
spiral at 26 tall went off the top of the frame 24 studs out (a cone 19 tall now); a held squash on a moving bubble was
turned by its motion (the hop's cushion stood up tall); cue times inside a cue run from that moment, not the cast's
start (the storm's spurts landed late).

**Round 2 lessons:** the look is right up close (glossy glass, coloured rims, glints), but from the camera behind the
volley and the trap were too small to grab attention: the shots are drawn at 7 studs over their 5-stud hit and the trap
at 10, the trails carry 2-stud beads, every burst spills more and bigger bubbles; a crown in the middle of a body or the
dome read as a giant bowl round it (crowns land on a ring round it now, where the film's water falls); a flash ball
past 6 studs drew a flat white disc (its core is capped); the shield's 12-stud window glint was a white slab (big
bubbles keep a smaller glint); Neon in the pastel film colours rendered white (Neon pieces use deeper versions); the
pink haze turned the sand pink (the ultimate's tint is a cool lavender).

**Round 3 lessons:** the film colours now read at range (deeper Neon edges, saturated ForceField rims), the shield and
the hop are where they should be, and the storm's spiral fills the frame as a tower of rimmed bubbles; what was left:
the soft `ring` decal tinted lilac still washed the whole floor pink under the storm's finale (the storm's ground waves
are suds alone now), a far burst was only thin rings and specks from behind (every burst now throws a **cloud** of big
bubbles, 1.2 to 3.6 studs, that hangs in the air and drifts up for about two seconds), the four crowns round the
shield's pop were giant cups in the foreground (smaller now), the M1 bubbles were small for a contact piece (3.8 now,
trails 0.5 to 1.1). The review flies one shot; a harness capture of all five (`bubble_volley_*`) shows the volley.

**Shape language:** spheres, clusters, strings of beads, spirals of bubbles, domes. Rims and glints, never blades,
bolts, funnels, flames or clouds.

**Motion signature: swell, wobble, float, POP.** Bubbles swell in with a springy overshoot, wobble and squash (a
jelly shove rings out when they're launched, fed or landed on; fast ones flatten along their flight), float and drift
on buoyancy, bounce off the ground, and pop crisply: the skin flies apart, drops spray, a spill of smaller bubbles
floats off, suds are left lying. Big moments are **chain-pops** (a ripple of pops running round a ring or up a spiral).

**What no other Art looks like:** it is the only Art whose pieces are clear (you see the world through them) and
rainbow-rimmed at once; its impacts are cascades of pops rather than one blast; it bounces and wobbles; its aftermath is
suds and bubbles drifting away; its ultimate brightens the world (a pastel haze) instead of darkening it.

## 2. Moves (times in seconds from the cast; the server's frame data: skills hit at 0.30, the ultimate at 1.00)

Camera: 12 back, 4 up (the review's game view: 3 right, 4 up, 10.5 back).

### Z: Bubble Burst (projectile x5 at 0.30 / 0.42 / 0.54 / 0.66 / 0.78, speed 110, range 70, r 2.5, soaked)
A volley of five big bubbles, one off each pushing palm (right, left, right, left, right), that swell and wobble as
they fly and burst into drops and spilled bubbles where they land.
- **Anticipation (0.00 to 0.30).** The body charges aqua (`ArtKit.charge`, 0.5). A halo of five bubbles (1.3 to 1.7,
  with edges and glints) circles the body at chest height (r 2.4, 6.5 rad/s) through the wind-up and the volley, one
  popping with each shot. Both hands froth (bubbles 0.35 to 0.95 bubbling off them every 0.03 to 0.04 s and floating
  up, until the last shot). Eight bubbles well up off the ground round the feet (r 2.8) and swirl up into the right
  palm. Foam spreads under the feet (r 1 to 4).
- **Each shot.** 0.12 s before it, a hero bubble swells on the pushing palm (0.8 to 3.2 in 0.11 s, wobbling). On the
  shot: a film shell puffs off the palm (0.8 to 4.2 in 0.2 s), six drops and nine bubbles (0.5 to 1.4) spray forward.
  Punch: light (skill on the fifth).
- **Flight (each shot).** A 7-stud hero bubble (drawn bigger than its 5-stud hit; swelling from 3 in 0.3 s) that keeps
  to its palm's side of the line (1.4 to 1.9 studs, weaving 0.35) and floats 0.6 above it, bobbing: from behind the
  volley fans out over both shoulders instead of hiding behind the head. It wobbles, flattens along its flight, its
  colours cycle. Behind it hangs **a string of bubbles back to the palm** (one every 0.035 s, 0.6 to 1.3, every fourth
  a 1.6 to 2.4 bead with an edge and a glint, each lasting 0.6 to 1 s): the line running off into the distance is what
  reads as the shot flying.
- **Impact (each shot's end).** It bursts: a flash, its film flying apart in two colours (shells 7 to 20 and 5 to 14),
  22 drops, eight small bubbles spilled out and a **cloud** of ten big ones (1.2 to 3) hanging there and drifting up for
  about two seconds, a crown (scale 3.6), a ring of suds racing out over the ground (r 1 to 8), foam, ten suds left
  lying (2.6 s).
- **Aftermath (0.84 to 3).** The hands froth for 0.5 s; suds round the feet; wet patches and suds where the shots
  burst, popping one by one; the strings of bubbles drift up and pop.

### X: Trap Bubble (projectile, speed 90, range 60, r 4, stun 1.5 hard, soaked)
A great bubble blown between the palms and heaved; it swallows the foe it hits, holds them inside, then bursts.
- **Anticipation (0.00 to 0.30).** The body charges pink (0.6). Between the cupped hands at the right hip a bubble is
  blown: 0.6 to 4.6 studs, drifting out from 0.6 to 2.2 ahead and up as it swells, wobbling hard, its colours racing.
  Twelve bubbles swirl in from 5.5 studs and are swallowed (each one a jelly shove). Both hands froth.
- **Release (0.30).** The bubble leaves (the flight). At the hands: two film shells (2 to 10 pink, 1.5 to 6 gold),
  12 drops and eight bubbles flung across the front along the heave (right to left). Punch: skill.
- **Flight (0.30 until it ends).** A 10-stud hero bubble (drawn bigger than its 8-stud hit; from 4.6 in 0.3 s) keeping
  1.3 right of the line and 0.9 above it (it clears the head from behind), a heavy slow wobble, three moon bubbles (1.6
  to 2.2) circling it on tilted orbits, a trail of bubbles (0.5 to 1.5, every 0.03 s).
- **Impact on a fighter** (the server says it ended on one and the hold is over 0.05 s): **the trap closes**. A bubble
  swallows them, 10 to 10.5 studs in 0.22 s with a jelly slam, centred 0.8 over their root (it follows them), bobbing,
  clear enough to see them inside. A flash, a film shell, 14 drops, three crowns round their feet (where the film's
  water lands; one under them read as a bowl round them), foam and a ring of 12 suds. Punch: skill. **Held** (the
  server's hold): bubbles stream up off its crown every 0.07 s, three moons circle it. **At the hold's end it bursts:**
  a big pop (flash, two film shells, 36 drops, 11 small bubbles spilled and a cloud of 16 big ones, three crowns round
  it, a ring of suds racing out to r 13, foam, suds) and a wave of film (r 5 to 17). Punch: skill.
- **Miss** (ended on no one, or out of range): the bubble bursts where it is (a big pop and a wave).
- **Aftermath (to about 3 s after the burst).** Foam and suds where it burst, wet ground, spilled bubbles drifting up.

### C: Bubble Shield (self, soaks 25% of max HP for 5 s)
A gleaming dome of soap film round the caster, bubbles streaming up over its surface, bands of light running round it.
- **Anticipation (0.00 to 0.30, the whirl).** The body charges aqua (0.55). Sixteen bubbles spiral up round the body
  with the whirl (from the feet to 4 up, widening, 9 rad/s). Foam spreads under the feet (r 1 to 6) with a ring of suds
  (r 3.2).
- **Release (0.30).** The dome inflates round the caster: 2 to 12 studs in 0.26 s with a springy overshoot and a
  jelly settle, its centre 0.6 under the root (sunk into the ground: a dome 11 wide and 8.4 tall; a full bubble if the
  caster leaves the ground). Clear glass with the sky in it (t 0.8), its film rim and edge cycling through the colours
  slowly, a big window glint. A ring of suds races out over the ground (r 3 to 13), a film shell snaps out (9.6 to 16),
  14 drops and ten bubbles are flung off it, a flash (5). Punch: skill.
- **Hold (0.30 to 5.30).** Every 0.11 s a bubble (0.5 to 1.15) slides up its surface on the side the camera sees,
  from its foot to its crown in 0.9 to 1.4 s, curling round, and floats away off the top. Every 0.75 s a band of light
  runs round it (a ring just outside the film turning 140 degrees) and its glint flares. Fourteen suds sit round its
  foot. It all follows the caster.
- **Broken** (the server clears `EB_Shield`): the dome goes at once and `shield_pop` draws the burst (below).
- **Timed out:** a soft pop: a film shell (12 to 17), 30 drops raining off where its film was, eight bubbles spilled,
  three crowns round its foot, suds. Punch: light.

### V: Bubble Storm (area r 18 at the aim, range 50, 6 hits at 1.4 / 1.6 / 1.8 / 2.0 / 2.2 / 2.4, delay 0.4, heavy knockback)
The signature. A great bubble swells over the raised hands and is hurled to the aim, where a hundred bubbles burst up
out of the ground and swirl into a towering spiral round it; the spiral catches the light, then chain-pops band by band
in a cascade of bursts, drops and spray, and the heart bursts last.
- **Charge (0.00 to 1.00).** The world takes a cool lavender haze (DIM, 0.5, held to 2.5) and the caster's view
  narrows; the body charges pink (full). Over the raised hands a great bubble swells 1 to 7 studs, fed by bubbles
  rising off the ground round the caster (one every 0.03 s from 3 to 7 studs out, each a jelly shove as it's
  swallowed). At the aim (from 0.12): foam spreads over the area (r 4 to 18) under a pink light; the area boils (bubbles
  0.5 to 1.6 welling up all over it every 0.035 s); a ring of 22 bubbles (1.8 to 2.8) appears round its edge one by one
  (0.27 to 0.77); bubbles spurt up out of it at 0.70, 0.82 and 0.92 (seven shot up at 18 to 28 studs/s, a crown each).
- **Release (1.00).** The great bubble is hurled from over the head in a high arc (apex 12 up) to the heart of the
  storm, 9.5 up over the aim, in 0.4 s (the delay), swelling to 10. At the hands: a film shell (3 to 9), a gold shell
  off the bubble, 14 drops and 18 bubbles flung forward. Punch: heavy. At the aim, **the spiral**: three arms of 40
  bubbles each (one in six a hero 4.5 to 6.5, two in six 2.2 to 3.5, the rest 1.2 to 2) burst up out of the ground
  from 1.00 to 1.20, each riding its arm up to its place in 0.24 s: a cone 19 tall (r 10.5 at its foot to 4.4 at the
  top, the arms winding 0.26 rad a stud) that turns at 2.1 rad/s round the heart. Bubbles boil up out of its foot until the
  finale. A ring of suds races out (r 11 to 20), crowns at four points round the edge, an aqua light.
- **Catch the light (1.20 to 1.42).** A sparkle runs up the spiral (every bubble's glints flare in turn) and the heart
  flashes and wobbles as it lands.
- **Pulses 1 to 5 (1.4 to 2.2).** Each pulse chain-pops the next band of the spiral, bottom first: a ripple of pops
  running round it in 0.17 s (each pop its drops, its film shell, its flash), a wave of film at the band's height, 22
  drops, two crowns in the area. Pulse 1 is the heavy one: a flash at the foot, a ring of suds over the whole area
  (r 4 to 23); punch ultimate (impact frames). Pulses 2 to 5: punch heavy.
- **Pulse 6 (2.4), the finale.** The heart bursts: a flash, a gold shell (10 to 26), a wave racing out across the whole
  area (r 5 to 34) and a pink one (r 4 to 23); every bubble left pops outward from the heart in 0.3 s; 60 drops, 18
  bubbles spilled (1 to 2.6) and a cloud of 22 big ones (1.6 to 3.6) thrown out of the heart, a ring of suds racing out
  (r 6 to 29), six crowns across the area, a light. Punch: ultimate.
- **Aftermath (2.45 to 7.0).** Soapy rain falls out of the burst over the area for 1.6 s; 34 suds (0.6 to 1.7) lie
  across the area popping one by one over 4.5 s; the soaked ground keeps bubbling for 3 s (a bubble welling up out of
  it every 0.1 s); 14 bubbles (1.5 to 3.2) float up and drift away over 2.4 to 4 s; the foam stays to about 6.6; the
  haze lifts over 1.1 s.

### F: Bubble Hop (jump 30, glide 2)
A springy bubble under the feet pops and throws the caster up inside a bubble of their own; they float down in it and
it pops when they land.
- **Dip (0.00 to 0.30).** The body charges aqua (0.45). A bubble swells under the feet (1.5 to 6.4), squashed flat by
  the weight on it (1.2 x 0.6 x 1.2), rising as it swells. Foam (r 1 to 4) and a ring of suds round the feet.
- **Spring (0.30).** It bursts under the feet: a flash (4.5), two film shells (5 to 12, 3 to 8), 22 drops, three crowns
  round the feet, a ring of suds racing out (r 2 to 10), ten bubbles shot up after the caster. Punch: skill. **The ride:** a
  bubble closes round the body (3 to 8 studs in 0.22 s, a jelly shove) and carries them up through the apex and the
  2 s glide, following the root, its colours cycling; small bubbles shed off its underside every 0.07 s.
- **Landing** (the ride's end, or the root back on the ground after the apex): it pops: a flash, a film shell, 18
  drops, eight bubbles spilled, a crown (3), suds and foam. Punch: light.

### M1 chain (Water_M1_1 to 4; hits at 0.167, 0.167, 0.167, 0.233)
Every strike blows a bubble on the point and pops it.
- **Trails:** bubbles (0.5 to 1.1) shed off the striking hand every 0.024 s along its whole swing.
- **1 (left palm) and 2 (right palm):** a bubble blown up on the contact point beside the head (5.4 out, 3.6 left or
  2.6 right, 1 up), 0.6 to 3.8 studs in 0.045 s, popping 0.03 s after the hit: a flash, a film shell (3.8 to 8.5),
  ten drops, six small bubbles. Punch: light.
- **3 (right palm sweep):** seven bubbles laid across the front right to left in 0.12 s (4.6 out, 2 to 2.8, the last
  3.4), each popping 0.11 to 0.14 s after it appears: a chain of pops down the line. Punch: light.
- **4 (both palms, finisher):** a big bubble blown up 7 out and 1.7 up (1 to 5.4 in 0.07 s) that bursts 0.03 s after
  the hit (a big pop) with a film shell (2.4 to 11). Punch: skill.

### hit (every hit Bubble lands, sized by tier: light 1, heavy 1.45, finisher 1.7, ultimate 2.3)
A bubble swells over the body and bursts on it (4.1 studs for a light hit, 4.8 heavy, 5.2 finisher; heavy and up burst
big), three to five smaller ones burst round it one after another (0.045 s apart), a film shell (1.5 to 3.6 x tier), a
flash, soapy drops; heavy and up: two crowns beside them and suds clinging to them (popping over 0.4 to 1.1 s);
ultimate: a 7.5-stud bubble swallows them for 0.26 s and bursts big, spilling ten bubbles.

### effect
`shield_pop` (the shield broke): the live dome goes at once; the burst: a flash at its crown, film shells (12 to 23,
and a wave r 6 to 19), 40 drops thrown off all round it, 16 bubbles spilled out and a cloud of 14 big ones, four crowns
round its foot, a ring of suds racing out (r 3 to 16), foam, 14 suds. Punch: heavy (the owner). Returns true (the old burst never draws). Other ids: false.

## 3. BEATS (for the sound lead: real bubbles, never another Art's take)

Bubble's voice: **real bubbles and soapy water**. Blub-blub glugs and bubbling, wet pops from tiny "plip"s to big
"bloop-POP"s, the squeak and stretch of a soap film, a slosh and slap of soapy water, drops pattering, fizzing foam.
Big moments are **rapid chains of pops** (a popcorn crackle of bubbles) over one deep wet boom. No synth, no thunder, no
fire.

Times: seconds from the cast, or a clip marker (`Hit`, `pulses`, `Delay` = hit + delay). Shot impacts land on each
shot's end (the recipe's shot layer); the times given are for a shot that flies 28 studs.

```json
{"move":"bubble_burst","beats":[
 {"at":0.0,"event":"charge","strength":1,"note":"foam fizzing and bubbling up off both hands, a soft rising blub-blub as bubbles swirl up into the palm"},
 {"at":0.30,"event":"release","strength":2,"note":"shot 1 (right palm): a stretchy soap-film squeak and a round wet 'bloop' as the bubble leaves"},
 {"at":0.42,"event":"release","strength":2,"note":"shot 2 (left palm): the same bloop a step higher"},
 {"at":0.54,"event":"release","strength":2,"note":"shot 3 (right palm): a step higher again"},
 {"at":0.66,"event":"release","strength":2,"note":"shot 4 (left palm): higher"},
 {"at":0.78,"event":"release","strength":2,"note":"shot 5 (right palm): the biggest bloop, a little longer"},
 {"at":0.30,"event":"loop-start","strength":1,"note":"each shot's flight: a big bubble's wobbly airy hum with a trickle of tiny bubbling behind it"},
 {"at":0.55,"event":"impact","strength":2,"note":"each shot bursts where it ends (0.55, 0.67, 0.79, 0.91, 1.03 at 28 studs): a crisp wet POP, a splash and a fizz of little pops"},
 {"at":1.05,"event":"aftermath","strength":1,"seconds":2.4,"note":"suds fizzing on the ground, the odd lone plip, drips"}]}
```

```json
{"move":"trap_bubble","beats":[
 {"at":0.0,"event":"charge","strength":2,"note":"blowing a big bubble: a soap film stretching (a rubbery squeak rising in pitch) and gulps as small bubbles swirl in and are swallowed"},
 {"at":"Hit","event":"release","strength":2,"note":"the heave: a heavy wobbling 'bwomp' and a slosh as the great bubble leaves the hands"},
 {"at":"Hit","event":"loop-start","strength":1,"note":"its flight: a deep wobbly hum, bubbling trailing behind (until it ends, up to 0.67 s)"},
 {"at":0.61,"event":"impact","strength":2,"note":"on a fighter (0.61 at 28 studs): a deep wet GULP as it swallows them and the film snapping shut round them, a splash"},
 {"at":0.61,"event":"loop-start","strength":1,"note":"held inside: a muffled underwater bubbling and the bubble's slow wobbling stretch, for the server's hold (1.5 s)"},
 {"at":2.11,"event":"loop-end","strength":1,"note":"the hold ends"},
 {"at":2.11,"event":"impact","strength":3,"note":"it bursts: a big wet POP (the finisher's one deep wet boom under it), a slosh of water crashing down, a crackle of little pops"},
 {"at":0.61,"event":"impact","strength":2,"note":"a miss (it ended on no one): the same big POP straight away, without the gulp"},
 {"at":2.2,"event":"aftermath","strength":1,"seconds":2.8,"note":"suds fizzing, drips, spilled bubbles plipping"}]}
```

```json
{"move":"bubble_shield","beats":[
 {"at":0.0,"event":"charge","strength":2,"note":"the whirl: a swirl of bubbling spiralling up round the body, rising in pitch"},
 {"at":"Hit","event":"release","strength":2,"note":"the dome inflates: a big stretchy 'fwump' of a soap film filling out and snapping taut, a splash at its foot"},
 {"at":"Hit","event":"loop-start","strength":1,"note":"bed while it holds: a soft continuous fizz of bubbles sliding over the film, a faint glassy shimmer"},
 {"at":1.05,"event":"pulse","strength":1,"note":"every 0.75 s a band of light runs round it: a faint wet squeak of the film (optional, very quiet)"},
 {"at":5.30,"event":"loop-end","strength":1,"note":"the shield's time ends"},
 {"at":5.30,"event":"impact","strength":1,"note":"timed out: a soft pop and a patter of drops falling off where the film was"},
 {"at":5.35,"event":"aftermath","strength":1,"seconds":2.5,"note":"drips and fizzing suds"},
 {"at":"shield_pop","event":"impact","strength":3,"note":"broken (the server effect, any time in the hold): a loud wet POP of a huge bubble, a slosh of water thrown off all round, a crackle of little pops"}]}
```

```json
{"move":"bubble_storm","beats":[
 {"at":0.0,"event":"charge","strength":3,"note":"a riser of bubbling building like a giant jacuzzi turning on, the great bubble's stretchy groan as it swells, gulps as bubbles are swallowed"},
 {"at":0.70,"event":"pulse","strength":1,"note":"a spurt of bubbles out of the ground at the aim: a quick bubbly gush"},
 {"at":0.82,"event":"pulse","strength":1,"note":"a second spurt, a little bigger"},
 {"at":0.92,"event":"pulse","strength":2,"note":"a third, bigger again"},
 {"at":"Hit","event":"release","strength":3,"note":"the throw: ONE deep wet boom and a huge 'BWOMP' as the great bubble is hurled, a rush of bubbles"},
 {"at":"Hit","event":"loop-start","strength":2,"note":"the spiral: a roaring swirl of bubbling (a whirlpool of bubbles rising), until 2.4"},
 {"at":1.20,"event":"pulse","strength":1,"note":"the spiral catches the light: a bright rising shimmer of tiny glassy plinks running up it (water, not chimes)"},
 {"at":"Delay","event":"impact","strength":3,"note":"pulse 1 (1.4): the first band chain-pops: a rapid popcorn crackle of wet pops over a deep wet boom, a splash"},
 {"at":1.6,"event":"pulse","strength":2,"note":"pulse 2: the next band's chain of pops, a step higher"},
 {"at":1.8,"event":"pulse","strength":2,"note":"pulse 3: higher"},
 {"at":2.0,"event":"pulse","strength":2,"note":"pulse 4: higher"},
 {"at":2.2,"event":"pulse","strength":2,"note":"pulse 5: the highest band"},
 {"at":2.4,"event":"impact","strength":3,"note":"pulse 6: the heart bursts: a huge wet POP-boom, a torrent of pops racing outward, water crashing down"},
 {"at":2.4,"event":"loop-end","strength":2,"note":"the swirl stops"},
 {"at":2.45,"event":"aftermath","strength":1,"seconds":4.5,"note":"soapy rain pattering for 1.6 s, then suds fizzing with lone pops, bubbles drifting away"}]}
```

```json
{"move":"bubble_hop","beats":[
 {"at":0.0,"event":"charge","strength":1,"note":"a bubble swelling under the feet: a rubbery stretching squeak under the weight"},
 {"at":"Hit","event":"release","strength":2,"note":"the spring: a springy wet POP under the feet and a whoosh of bubbles up after the caster"},
 {"at":"Hit","event":"loop-start","strength":1,"note":"riding inside a bubble: a muffled airy bubbling hum (until the landing, about 2.85 s)"},
 {"at":2.85,"event":"land","strength":1,"note":"the ride bubble pops on landing: a wet pop and a patter of drops"},
 {"at":2.85,"event":"loop-end","strength":1,"note":"the ride ends"},
 {"at":2.9,"event":"aftermath","strength":1,"seconds":2.4,"note":"fizzing suds"}]}
```

```json
{"move":"m1_1","beats":[
 {"at":0.03,"event":"charge","strength":1,"note":"a short bubbly swish off the left palm"},
 {"at":"Hit","event":"impact","strength":1,"note":"a bubble blown and popped on the hit: a quick wet 'plip-POP'"},
 {"at":0.25,"event":"aftermath","strength":1,"seconds":0.6,"note":"drips"}]}
```

```json
{"move":"m1_2","beats":[
 {"at":0.03,"event":"charge","strength":1,"note":"a bubbly swish off the right palm, a touch higher"},
 {"at":"Hit","event":"impact","strength":1,"note":"plip-POP, a different pitch from hit 1"},
 {"at":0.25,"event":"aftermath","strength":1,"seconds":0.6,"note":"drips"}]}
```

```json
{"move":"m1_3","beats":[
 {"at":0.03,"event":"charge","strength":1,"note":"a sweeping bubbly swish right to left"},
 {"at":0.10,"event":"pulse","strength":1,"note":"seven quick pops down the line (0.21 to 0.31): a rippling run of plips"},
 {"at":"Hit","event":"impact","strength":1,"note":"the sweep's contact: the run of pops peaks"},
 {"at":0.35,"event":"aftermath","strength":1,"seconds":0.6,"note":"drips"}]}
```

```json
{"move":"m1_4","beats":[
 {"at":0.03,"event":"charge","strength":1,"note":"both palms: a bigger bubbling swish as the big bubble is blown"},
 {"at":"Hit","event":"impact","strength":2,"note":"the finisher: a big wet bloop-POP with a splash (one deep wet thud under it), a crackle of little pops"},
 {"at":0.3,"event":"aftermath","strength":1,"seconds":1.2,"note":"suds fizzing, drips"}]}
```

```json
{"move":"hit","beats":[
 {"at":0.0,"event":"impact","strength":1,"note":"on the victim, every tier: a quick cluster of 3 to 5 wet pops on the body (0.045 s apart)"},
 {"at":0.0,"event":"impact","strength":2,"note":"heavy and finisher: add a soapy splash at their feet"},
 {"at":0.0,"event":"impact","strength":3,"note":"ultimate: add a big bubble's gulp and a POP 0.26 s later"}]}
```

## 4. CAPTURES

Studio, the review's `game` view (3 right, 4 up, 10.5 back), the sand floor, `art/vfx/review.py` frames (the clips'
60 fps frames: skills hit at 18, the ultimate at 60). Bubble Shield is captured with `EB_Shield` set on the character
(the review has no server). The stand-in checks (`hit`, the trap closing, `shield_pop`) come from a scratch harness that
requires the module in the Client datamodel and calls it on a copy of the character 12 studs ahead; their frames are
effect-time seconds. Sheets in `art/vfx/out/review/`:

| Move | Sheet | Frames |
| --- | --- | --- |
| Z Bubble Burst (the review's one shot) | `art/vfx/out/review/bubble_z_r4_game.png` | 0, 12, 18 (shot 1), 24, 30, 36, 44, 56, 80, 120 |
| Z the whole volley (harness, five shots) | `art/vfx/out/review/bubble_volley_r4_game.png` | 0.2, 0.3, 0.38, 0.46, 0.55, 0.64, 0.74, 0.86, 1.0, 1.3, 2.0 s |
| X Trap Bubble (a miss at 28 studs) | `art/vfx/out/review/bubble_x_r4_game.png` | 0, 12, 18 (heave), 22, 26, 32, 38 (bursts), 46, 70, 110 |
| X the trap closing on a stand-in (harness, hold 1.5) | `art/vfx/out/review/bubble_trap_r4_game.png` | 0.04, 0.09, 0.14 (closes), 0.2, 0.32, 0.6, 1.0, 1.5, 1.66 (bursts), 1.72, 1.85, 2.2, 3.0 s |
| C Bubble Shield | `art/vfx/out/review/bubble_c_r4_game.png` | 0, 12, 18 (dome), 22, 28, 40, 90, 200, 300 |
| C broken: `shield_pop` (harness, at 1.2 s) | `art/vfx/out/review/bubble_pop_r4_game.png` | 0.32, 0.5, 1.0, 1.21, 1.25, 1.32, 1.45, 1.7, 2.2, 3.2 s |
| V Bubble Storm | `art/vfx/out/review/bubble_v_r4_game.png` | 0, 30, 55, 62 (release 60), 70, 78, 84 (pulse 1), 90, 100, 112, 124, 136, 146 (finale 144), 160, 200, 280 |
| F Bubble Hop (the review's body stays on the floor) | `art/vfx/out/review/bubble_f_r4_game.png` | 0, 12, 18 (spring), 21, 26, 40, 90, 170 |
| M1 1, 2, 3 | `art/vfx/out/review/bubble_m1_1_r4_game.png`, `bubble_m1_2_r4_game.png`, `bubble_m1_3_r4_game.png` | 0, 6, 9, 10 (hit), 12, 16, 24 |
| M1 4 (finisher) | `art/vfx/out/review/bubble_m1_4_r4_game.png` | 0, 8, 12, 14 (hit), 17, 22, 32, 48 |
| hit (heavy at 0, ultimate at 0.7 s, on a stand-in) | `art/vfx/out/review/bubble_hit_r4_game.png` | 0.02, 0.06, 0.12, 0.22, 0.4, 0.72, 0.78, 0.86, 1.0, 1.3 s |

The review runs the cast alone (no sounds, server effects or hits; shake, FOV kicks and impact frames are off: the
ultimate's beats show the HAZE screen flash instead of impact frames) and flies one shot per cast as another player's,
ending it at 28 studs with no hit. In the round-4 harness sheets (volley, trap, pop, hit) a flickering white-and-violet
outline with arcs over the limbs shows on the review character in some frames: that is the Lightning Art's electrocute
look (`Lightning.luau` `electrocute`), not drawn by Bubble (it wasn't there in round 3; something in the place applied it
to the character between the rounds). Earlier rounds: `bubble_*_game.png` (round 1), `*_r2_*`, `*_r3_*`.
