# Ghostfire: the Spectral Fire Art (Arts overhaul, 2026-11-09)

Owner: the Ghostfire session. Code: `src/client/Arts/Ghostfire.luau` (drawn with `ArtKit`). Brief:
`docs/ARTS_OVERHAUL.md` (section 2 is the bar; section 3's row: spectral cyan-green, white, violet; translucent spectral
flame volumes, wisps with faces of light; ghost flames that drift and curl the wrong way, a spectral serpent of flame
devouring the line). Element fire, legendary, standard (no phase, no Pact form, no server effects of its own).

## 1. Concept: cold fire that remembers being alive

Ghostfire is fire with no heat and no weight. It is **translucent**: you see the world through it, white at its heart,
cyan-green in its body and **violet in its shadows** (every heart sits in a violet shell). It **burns the wrong way**:
tongues lean, curl sideways and turn round their own roots so their tips circle, a third of them droop past level, a
crest pours *down* like a willow, and its motes **sink** like snow instead of rising like embers. It is **haunted**:
wisps of light (the kit's curling teardrop, `ak_wisp`) with faint faces, two dark eye holes and nothing more, gather
into every release, ride every shot and wander off every aftermath. And it **lingers**: a cold light tints the ground
under every move and stays, ghost flames burn on with no fuel, and the last of them gutter out into wisps that float
away. Haunting, never gory: no skulls, no bones, no blood, the faces are two dots of dark.

**Motion signature: gather, drift, linger.** Wisps spiral in to the hands; the release swallows (the serpent devours
wisps on every bite, the comet's wisps whirl round where it struck); then everything drifts sideways and down and stays
glowing for seconds.

**Palette** (Ghostfire's own; `FXTemplates.PALETTES.ghostfire` is a lime green, so the module ignores `c.pal`):

| Name | Hex | Where |
| --- | --- | --- |
| SPIRIT | `#F2FFF9` | white flame: flare frames (a frame or two), the serpent's eyes, the comet's heart |
| PALE | `#BFFFE9` | the heart of every ghost flame, wisp, crescent and arch |
| GHOST | `#3DFFB8` | spectral cyan-green: the body of the fire (the Art's hot colour), the cold light on the ground |
| JADE | `#16C29C` | deeper teal: flame bodies and glows cooling, the serpent's tail |
| SHADE | `#8E5CFF` | violet: the shadows in the fire, every shell and rim, the fringe of every pool of cold light |
| DUSK | `#47299A` | deep violet: the cold end of every ramp |
| HOLLOW | `#140A2C` | near-black violet: the wisps' eye holes (the only dark thing it draws) |
| MIST | `#B4E8DE` | the low ghost mist that rolls over an aftermath (the only soft sheet) |
| DIM | `#352A66` | the ultimate's tint: the world drops into a dark violet dusk so the cyan blazes |

**Materials:** translucent Neon for everything (hearts at t 0.1 to 0.3, bodies 0.5 to 0.65, violet shells 0.62 to
0.82): ghost fire is light you can see through. VolumeFX puffs for every moving volume (half see-through Neon balls
cooling PALE, GHOST, JADE, SHADE, DUSK) with **rise 0 or below** (they drift where they are thrown, never climb like
flame). The glowing `ring` decal for ground shockwaves and the soft `glow` sheet for the cold light pooled on the ground
(a cyan-green pool on a wider violet fringe). The soft dust sheet tinted MIST for low mist only.

**Shape language:** the wisp (a curling teardrop with its tail trailing its motion, its face turned to the viewer); the
leaning, turning flame tongue (`ak_flame_a/b/c`, white heart in a violet shell); the willow (tongues hung tip-down,
sinking); the helix (tongues and wisps spiralling up a column); the arch (`ak_arc`, ghost fire leaping in an arc); the
crescent (`ak_slash` facing the camera, white-cyan in violet); the halo of wisps chasing each other round a circle (its
ring, instead of a band); the serpent's head (`ak_head` in translucent Neon with `ak_eye` eyes and a mane of tongues).
No rocks, no smoke, no scorch, no sparks that climb, no feathers, no crust.

**What no other Art looks like:**

| Art | What it does | Ghostfire instead |
| --- | --- | --- |
| Flame | orange tongues and cones shot straight down a line | translucent cyan tongues that lean, turn and droop; wisps with faces |
| Phoenix | gold-crimson feathers and wings, everything rises | violet-shadowed cyan, nothing rises: motes sink, the crest pours down |
| Lava | black crust, heavy, falls and pools, cools to black | weightless, see-through, leaves light not rock |
| Abyss | a black mass lit from inside, a jaw with fangs | the mass *is* the light; a skull-less head of flame, no jaw, no fangs |
| Smoke | grey-violet billows | no smoke at all: only a thin pale mist low on the ground |
| Lightning | jagged white-yellow bolts | smooth arcs (the arch), curls and spirals, never a zigzag |

**Kit pieces:** `ak_wisp`, `ak_flame_a/b/c`, `ak_head`, `ak_eye`, `ak_slash`, `ak_arc`, `ak_torus` (through
`ArtKit.ring`), when loaded (`ArtKit.has`); each has a main-kit stand-in so nothing turns into a placeholder ball.

## 2. The moves

Times are seconds from the cast's start. Skills hit at 0.30 (clip frame 18 at 60 fps); the V at 1.00 (frame 60).
Sizes are studs. The camera sits about 12 back and 4 up.

### M1: Wisp Strikes (Fire_M1_1..4; contact at 0.167, the kick at 0.233)

Left hook, right cross, left uppercut, right kick (the fire chain's clips).

- **Anticipation (from the first frame):** the striking hand or foot catches a knot of ghost fire (a white heart 0.5, a
  cyan glow 1.2 to 1.5, two small tongues licking sideways off it and turning round it).
- **Trail:** every 0.022 s of the swing a wisp is laid at the striking part with its tail streaming back along the path
  (1.5 wide, curling as it shrinks over 0.24 s, in a violet shell) and a puff of ghost fire drifting off sideways: a
  trail of wisps about 1 stud thick along the whole swing.
- **Contact:** beside the head where the camera sees it (the hook lands left, the cross right, the uppercut above): a
  crescent of ghost flame (`ak_slash` 7.5 across, facing the camera, swept 0.7 rad through the strike), a 3 flare,
  four wisps knocked loose and curling away along the strike, a burst of ghost fire, a thin ring facing the camera
  (r 0.8 to 3.6), a light beat.
- **Finisher (M1 4, the kick):** an 11-stud crescent through the kick, a ring racing out across the line (r 1 to 7),
  a halo of six wisps (two with faces) chasing round the contact (r 1 to 4.5), a soul flower (eight tongues bursting
  open tip first in the plane facing the camera, 4.2 long, curling), a 4.2 flare, a skill beat.
- **Aftermath (to 0.7):** the loose wisps curl away and go violet; motes sink.

### Z: Ghost Fist (melee range 10, width 7, two hits at 0.30 and 0.40, burn)

Clip `Ghostfire_Z_GhostFist`: a deep coil, then a rising **left** palm that clears the head on 0.30 and tops out 1.5
above it on 0.40.

*The rising palm calls a geyser of ghost fire out of the ground ahead; it spirals up twelve studs and on the second hit
its crest bursts and pours down like a willow, wisps with faces drifting off it.*

- **Anticipation (0 to 0.30):** the body charges cyan-green (`ArtKit.charge`); a knot of ghost fire lights in the left
  palm; five wisps spiral in to it from 4.6 studs round; a pool of cold light opens on the ground 8 ahead and 4.6 to the
  left (r 1.2 swelling to 6; the camera sits behind and to the right, so 2.8 to the left stood straight behind the
  body), three small ghost flames flicker up sideways in it and motes sink into it.
- **Release 1 (0.30):** a crescent of ghost flame (9.5 across) sweeps up along the palm's path from the hip past the
  head, facing the camera; **the geyser** erupts out of the pool: a 5.5 flare, a ground ring (r 1 to 9), one great
  tongue of ghost flame shooting up 13.5 and twisting (a mint heart in a violet shell), fourteen puffs of ghost fire
  thrown up and spun round it (to about 13 high) with four white heart puffs up its middle, seven tongues spiralling up
  it (5 long,
  leaning round it as they climb, 0.85 s), five wisps riding it up in a helix; three ghost flames spring up along the
  ground from the caster toward it; a skill beat.
- **Release 2 (0.40):** the crest bursts 12.5 up: a 4.5 flare, **a halo of seven wisps** circling the crest (r 1.5 to 7,
  faces on three), **the willow** (ten tongues hung tip-down, 3.5 to 5 long, thrown out round the crest to r 5 to 7.5
  and sinking 6.5 over 1.6 s, turning as they go), six wisps flung out in the plane facing the camera that then drift
  down and sideways, the five geyser wisps pouring out over the crest, a burst of ghost fire, eight motes falling like
  snow; a heavy beat. (Round 1: a 6.5 flare and a ring at the crest read as a pale bubble.)
- **Aftermath (0.5 to 3.1):** six ghost flames burn on round the geyser's foot (5.5 tall, leaning and turning, a third
  of them drooping past level), each letting a wisp go as it gutters out; three wisps wander off; the cold light holds
  and fades by 3.0; a low mist; the palm smoulders to 1.1.

### X: Wisp Comet (projectile speed 150, range 110, radius 5, one shot at 0.30, burn, hold to aim)

Clip `Ghostfire_X_WispComet`: the right arm cocks back at the right side (visible 0.15 to 0.20), a full overhand throw
releases on 0.30 and follows through over the head.

*A spirit lantern swells in the throwing hand; the throw lets go a wailing comet of wisps, five of them braided round a
white heart, shedding ghosts as it flies; where it strikes they whirl round the spot and drift away.*

- **Anticipation (0 to 0.30):** the body charges; a **spirit lantern** swells in the right hand (a white heart in a cyan
  ball and a violet halo, 0.5 to 2.3, pulsing faster), three wisps circling it; five wisps spiral in from 4.8 round;
  two rings of cold light close in on the hand (r 3.4 to 0.6) at 0.08 and 0.18, the wail drawing in.
- **Release (0.30):** a 4.5 flare at the hand, a burst of ghost fire thrown after the throw and a ring across the throw
  (r 0.8 to 5), the circling wisps go with it; a light beat; the hand smoulders to 0.9.
- **Flight (the shot itself, `flight`):** a white heart (1.8) in a cyan-green ball (3.6) with a violet halo (6);
  **five wisps braided round it** (r 3.4, 13 rad/s, 3 wide, tails streaming back, two with faces turned to the viewer:
  they look back at you as they fly away), three of them leaving a wake of ghost fire that winds into **spiral strands**
  behind it (round 1: the comet shrank to a speck from behind; spirals read); a tail of ghost fire that grows in after
  0.05 to 0.17 s (so it never smears over the thrower) drifting off sideways and down instead of straight back; white
  heart puffs; a wisp peeling off every 0.075 s and curling away.
- **Impact:** a 9 flare; **the comet's wisps break loose and whirl round the spot** (fourteen, half with faces, 2.8 to
  3.6 wide, flung to r 9 to 12, spinning slower and sinking over 1.6 s); a burst of ghost fire; a ring facing the camera
  (r 1 to 9); a soul flower (eight tongues 6 long bursting open facing the camera); on the ground a ring (r 1 to 14), a
  pool of cold light (r 2 to 8, 3 s), six ghost flames burning 2.4 s (4.5 tall), a tongue of ghost flame shooting up
  14 and eight wisps spiralling up out of it to 19 (the soul going up); a skill beat.

### C: Wildfire (area r 12 at the aim, range 40, four hits at 0.30 / 0.50 / 0.70 / 0.90, spreads burn to foes within 10)

Clip `Ghostfire_C_Wildfire`: palms together, then both arms flung out wide at belly height on 0.30 into a horse stance,
held with a jolt on each pulse.

*Ghost flames spring up across the ground at the aim and the fire leaps from flame to flame and from foe to foe in
arcs of ghost light, spreading outward on every pulse.*

- **Anticipation (0 to 0.30):** a knot of ghost fire between the palms; at the aim a pool of cold light opens (r 3
  swelling to 13), a ground ring closes in (r 15 to 4.8), three wisps circle 4.5 over it (r 7) and four small ghost
  flames flicker up sideways.
- **Release (0.30, hit 1):** the arms fling out: two wisps and four puffs of ghost fire thrown off each hand sideways;
  at the aim an 8 flare, a ground ring (r 2 to 14), a burst of ghost fire, the circling wisps dive into the ground and
  **the field springs up** from the middle outward: ten ghost flames over the disc (8 tall, leaning, turning, a third
  drooping) and three tall ones at its heart (11.5), seven wisps spiralling up out of its heart to 21, four more rising
  off it and wandering; a skill beat.
- **Pulses 2 to 4 (0.50, 0.70, 0.90): the leaps.** 0.17 s before each pulse the fire leaps: from the centre to each foe
  within 22 studs in a chain (foe to foe, up to three), and from burning flames out to new spots (up to three a pulse,
  fewer when foes take the leaps, reaching further each pulse, out to about r 19.5): each leap an **arch of ghost
  flame** (`ak_arc`, rising from 0.6 to 2 times its height, 6 to 9 high, 2.4 thick, mint in a 4.4 violet shell) with a
  wisp with a face (3 wide) racing along it and a trail of ghost fire; where it lands, on the pulse: a 3.2 flare, a
  small ground ring and a new ghost flame (5 to 7 tall) that burns with the field. A light beat each.
- **Aftermath (1.0 to 3.4):** the field burns on (to 3.4), each flame letting a wisp go as it gutters out; motes sink;
  the cold light fades by 3.6; a low mist rolls over it at 0.8 and 1.7. (The server spreads the burn; `hit` draws the
  same leap from the foe it caught to the foes standing near.)

### V: Ghost Serpent (line 55 long, 14 wide, speed 45, six hits at 1.204, 1.407, 1.611, 1.815, 2.019, 2.222, heavy, burn)

Clip `Ghostfire_V_GhostSerpent`: both arms rise overhead by 0.55 and hold, trembling, to 0.90; on 1.00 they drive down
and forward into a long low lunge, palms out along the line, held with a jolt on each bite to 2.25.

*The world drops into a dark violet dusk. A rift of ghost fire opens ahead of the caster and a serpent of ghost flame
rises out of it; its head, a dragon-like head of translucent flame with no skull and a mane of ghost fire, perches over
the rift looking back at the caster, and its eyes open. It rears up and strikes: it arcs forward over the rift and dives to the
line, then surges the full 55 studs, weaving, devouring on every bite, its body pouring up out of the rift after it and
a trail of ghost fire springing up behind. At the end it climbs a spiral into the sky and bursts into a storm of wisps raining down. Then its ghost looks
back once.*

- **Charge (0 to 1.00):** the world dims to DIM and the view narrows (`ArtKit.charge` with the dim, strength 1). **The
  rift** opens on the ground 11 ahead and 1.5 to the right (where the camera behind sees the caster dark against it): a
  pool of ghost fire (the kit's ripple disc, r 1 swelling to 6, turning, fading by 1.7), cold light round it (r 2 to 9),
  seven ghost flames ringing it (4.5 tall, guttering out by about 1.3 as the serpent leaves it, so they don't crowd the
  run), ground rings closing in on it (r 16 to 5) at 0.25 and 0.60. **At 0.12 the head breaks
  out** with a 7 flare, a burst of ghost fire and a skill beat, and rises in an S out of the rift (0.12 to 0.56),
  curving back toward the caster, its body pouring up out of the pool after it (whatever is still under the rift is
  hidden, swelling as it comes up through it), and **perches 8.5 up and 7.5 ahead looking back at the caster**: `ak_head`
  12 x 9.8 x 18.2 at 0.8 scale, a bright mint heart (t 0.15) in a violet shell with **a glowing outline** drawn on top
  (a Highlight: in the dim the translucent head blended into its body), six small tongues for a mane, a small mouth
  glow; at 0.60 **its eyes open on the caster** (`ak_eye` slits, white, 3.8 wide, set proud of the sockets, in faint
  cyan glows: big pale glows read as cartoon eyes) with two small flares and a bloom beat. **Its body** (twenty
  segments, 0.45 of full width during the charge): a translucent cyan tube (cylinders, half the body's width) round a
  white spine line, and a mane of ghost flames (mint hearts, violet shells) splaying left and right off its back, one a
  segment (round 1: glowing balls read as bubbles; round 3: flame tongues alone read as a cloud); puffs of ghost fire
  shed off it.
  Twelve wisps rise from the ground on the far side and the flanks (r 9 to 13) and spiral up into the head; spurts of
  ghost fire leave its mouth at 0.70, 0.82 and 0.92; from 0.80 to 0.97 it rears up and back, facing the sky.
- **Release (1.00):** the strike: a 5 flare where it reared, an ultimate beat (impact frames with the silhouettes, FOV
  kick, bloom), and the violet dim gives way to a light neutral dusk for the run (DIM_RUN `#262B3D` at 0.25: the
  violet muddied the cyan); it arcs forward over the rift (round 9: a big loop up and over left half its body heaped in
  front of the camera through the run) and dives to the line 16 out by 1.17: a 14 flare, a
  ground ring (r 3 to 16), a ring standing across the line (r 3 to 8), a burst of ghost fire, six small ghost flames
  round the dive (3.5 tall, 1 s: taller and longer they buried the start of the run), a heavy beat. **During the loop its body changes** from the charge's
  flame-and-tube body to the run body (crossfaded over the 0.17 s strike), swelling to full thickness over 0.3 s.
- **The run body** (round 8: from behind the charge's body read as a murky heap of overlapping translucent blobs):
  fewer, bigger, cleaner shapes. **One continuous body** 32 long (round 10: at 46 its tail stayed by the camera the
  whole run, so it never seemed to race away): the water kit's smooth tube (`wtube`, a bone at every
  ring, WaterFX's body) cloned as glowing Neon, cyan (t 0.22), 6.5 thick at the neck tapering to 2 at the tail, bent
  through the path the head took; **a darker violet tube under it** (`DUSK` toward `SHADE`, 1.12 times as thick and
  set 1.1 lower) for its belly and a dark edge down both sides, so it stands out against the sky; **a white-hot spine**
  (a thin SPIRIT tube, 1.1 thick, solid) along the top of its back; **a mane of ten crisp tongues** (`ak_flame_a`, 4.4
  tall at the neck tapering toward the tail, mint, no shells) standing along the spine, leaning back and turning a
  little. Puffs shed off it only every 0.07 s on the run and wisps peel off the head every 0.2 s.
- **Travel (1.17 to 2.22):** the head runs the line (16 to 55 studs, reaching the end on the last hit) **weaving a
  wide S, 9 studs either side, one wave every 46 studs**, so the body behind it shows its curves from behind (round 6:
  weaving 4.2 the body ran nearly straight away and hid behind its own head); the horned head leads, swollen to 1.15
  scale and raised **10 up**, bobbing, above the horizon from the camera behind, its eyes small white points glowing at
  its flanks (round 12: large and white the glows read as discs; the mouth glow faint except on the bites), while the body drops low
  behind it (its belly about 3 over the ground from six segments back), against the sand; the body
  keeps pouring up out of the rift and follows the head's exact path (up the rise, over the arc and down the line). **The
  trail of ghost fire:** from 20 out, ghost flames spring up behind it every 4 studs along the S, alternately 2.5 to 4.5
  either side of its path (4.5 tall, low enough not to crowd the body), each as the head passes it, burning until about
  6.4; five pools of cold light open along its path.
- **Bites 1 to 6 (each hit):** the head snaps forward 2.4 and down 1 and swells 12%, its mouth glow flaring: a 9 flare
  at the mouth (12 on the last), a ring standing across the line (r 2.5 to 8; 12 on the last; round 3: 15-stud hoops on every bite stacked
  into a target), **six wisps drawn into its mouth** from up to 9 studs round (two with faces), bursts of ghost fire on
  the ground either side; a heavy beat.
- **The end (2.22 to 2.64):** it climbs a spiral at the end of the line, 1.3 turns widening to r 6, 30 studs up, its
  body following it into a spiral column of ghost fire; at 2.64 **it bursts into a storm of wisps**: a 22 flare, a
  tongue of ghost flame shooting 30 up out of the ground under it, thirty wisps (3 to 4 wide, half with faces) flung 10
  to 20 studs from the head and the top of the body that then slow and rain down for up to 3.4 s, the body breaking into puffs where it stood (the spiral hangs a moment as ghost fire), a
  big burst, rings facing the camera (r 4 to 24) and lying flat (r 3 to 20) up there; under it a ring of eight ghost
  flames erupts round the end of the line (r 7, 12 tall, 2.8 s), a ground ring (r 4 to 34), a pool of cold light (r 4
  to 15, 4.2 s) and eight wisps spiralling up out of the ground to 31; an ultimate beat.
- **Aftermath (2.6 to 6.6):** the trail of ghost fire burns the whole line and gutters out by 6.4, each flame letting a
  wisp go; motes sink; the cold light along the line fades; mist rolls along the line at 2.9 and 3.9; the burst's
  wisps rain down like snow; **at 4.5 its ghost looks back**: a faint head (16 wide) forms 11 up over the end of the
  line looking back at the caster, its eyes glint once, and it dissolves by 6.0.

### F: Wisp Jet (flight 5 s at 1.5x speed)

Clip `Ghostfire_F_WispJet` (take-off on Move 0.30, flat by 0.63, arms spread like wings), then the flight loop
`Ghostfire_WispJetLoop` (AnimController `RIDES.wisp_jet` must point at it: a shared file, see the report).

- **Anticipation (0 to 0.30):** a pool of cold light under the feet (r 1.5 to 5); six wisps spiral up round the legs
  into the body; three small ghost flames turn round the feet; the body charges.
- **Launch (0.30):** a 5 flare at the ground, a ground ring (r 1 to 8), eight wisps flung out over the ground that
  curl up, a spiral of ghost fire rising under the body (fourteen puffs spun up), four ghost flames left burning 2.2 s
  in the pool; a skill beat.
- **Flight (0.30 to 5.30, following the root):** a jet of ghost fire streaming back and down off the feet and swirling
  (a puff every 0.03 s, 1 to 1.4 swelling to 2: bigger puffs crowded the flyer from the camera behind), white heart
  puffs off the back; **three wisps circling the body** a step behind it along the path
  (r 3, 9 rad/s, 1.6 wide, one with a face; round 2: braided just behind it they covered the flyer from the camera),
  **wings of ghost flame** along both arms (three tongues an arm, 2.7 to 3.7 long, streaming
  back and turning, white in violet); a wisp peeling off every 0.25 s and drifting away; motes sinking off it.
- **Landing (5.30):** a 3.5 flare where it ends, six wisps scattering.

### Hits on the victim (`hit`, every kind of move)

Ghost fire catches on the body, sized by tier so it reads 20 studs from the camera; its flames lick off **sideways**:

- **light:** a 3.4 flare, four wisps (2.2 to 2.8 wide) knocked loose and spiralling away, four puffs of ghost fire
  licking off sideways.
- **heavy:** a 5.2 flare, six wisps, seven puffs, a ring round the body (r 1.5 to 7), **a spirit ring** (three wisps
  circling the body at r 2 to 3.2 for 1.2 s, one with a face), three ghost tongues riding the body leaning sideways and
  turning.
- **finisher:** heavy plus a 6.5 flare, five more wisps bursting out, a pool of cold light under the victim.
- **ultimate:** an 8.5 flare, four wisps circling for 2 s, eight wisps bursting out, a ground ring (r 2 to 11), a pool of
  cold light, five wisps spiralling up off the victim.
- **Wildfire's hits** (the caster's screen): the fire leaps on from the victim to up to three foes within the spread
  radius (10) in arches of ghost flame, landing in a flare and a burst on each.

## 3. Beats for the sound lead

The Ghostfire voice: **cold fire and the breath of ghosts.** Every layer is fire with the heat taken out or a
whispering, airy spirit: soft hollow whooshes of flame, a breathy rising "hhhaaa" for the wisps, glassy shimmering
crackle (fire heard through ice), low reversed whooshes for anything drawn in, a deep hollow boom only under the big
releases, and a spectral wail (a breathy, wordless, rising and falling howl, never a scream) only on the moments that
earn it: the comet in flight, the serpent's eyes opening, its strike and its burst. Nothing gory, no screams, no synth.

```json
{"move":"ghostfire.m1.1","beats":[
 {"at":0.0,"event":"charge","strength":1,"note":"a tiny breathy flicker of cold flame catching on the fist"},
 {"at":"Hit","event":"release","strength":1,"note":"a hollow flame whoosh peaking on contact (0.167) with a soft glassy shimmer in its tail"},
 {"at":0.2,"event":"aftermath","strength":1,"seconds":0.5,"note":"a faint whispery crackle as the wisps curl away"}]}
```

```json
{"move":"ghostfire.m1.2","beats":[
 {"at":0.0,"event":"charge","strength":1,"note":"the breathy flicker a little higher"},
 {"at":"Hit","event":"release","strength":1,"note":"the hollow whoosh pitched up, from the right, a glassy shimmer"},
 {"at":0.2,"event":"aftermath","strength":1,"seconds":0.5,"note":"whispery crackle"}]}
```

```json
{"move":"ghostfire.m1.3","beats":[
 {"at":0.0,"event":"charge","strength":1,"note":"a rising breathy flicker (the uppercut)"},
 {"at":"Hit","event":"release","strength":1,"note":"an upward hollow whoosh, the shimmer rising with it"},
 {"at":0.2,"event":"aftermath","strength":1,"seconds":0.5,"note":"whispery crackle"}]}
```

```json
{"move":"ghostfire.m1.4","beats":[
 {"at":0.0,"event":"charge","strength":1,"note":"a longer breathy draw as the kick loads"},
 {"at":"Hit","event":"release","strength":2,"note":"the finisher (0.233): a wide hollow whoosh, a second bigger transient (a cold flame bursting open), one soft deep thump under it"},
 {"at":0.26,"event":"impact","strength":2,"note":"a ring of breathy 'hhaa' whispers circling and fading (the halo of wisps)"},
 {"at":0.3,"event":"aftermath","strength":1,"seconds":0.6,"note":"glassy crackle thinning out"}]}
```

```json
{"move":"ghost_fist","beats":[
 {"at":0.0,"event":"charge","strength":2,"note":"cold flame drawn in: a soft reversed whoosh with breathy whispers spiralling into the palm, a low hum under the ground ahead"},
 {"at":0.2,"event":"charge","strength":1,"note":"the ground ahead stirs: a faint hollow crackle"},
 {"at":"Hit","event":"release","strength":2,"note":"hit 1 (0.30): the geyser erupts, a hollow roaring whoosh of cold flame climbing in pitch, a swirling airy rush round it"},
 {"at":0.4,"event":"impact","strength":3,"note":"hit 2: the crest bursts, a deep hollow boom and a bright glassy shatter-shimmer as the willow pours down, wisps breathing out"},
 {"at":0.55,"event":"aftermath","strength":1,"seconds":2.4,"note":"a cold crackling bed (fire heard through ice) with soft whispers drifting away, thinning out by 3.0"}]}
```

```json
{"move":"wisp_comet","beats":[
 {"at":0.0,"event":"charge","strength":2,"note":"the lantern swelling: a breathy rising hum, whispers circling the hand"},
 {"at":0.08,"event":"charge","strength":1,"note":"a ring of cold light closing on the hand: a short reversed shimmer"},
 {"at":0.18,"event":"charge","strength":1,"note":"the second, tighter and higher"},
 {"at":"Hit","event":"release","strength":2,"note":"the throw (0.30): a sharp hollow whoosh of cold flame peaking on the release"},
 {"at":"Hit","event":"loop-start","strength":2,"note":"the travel loop: the comet's wail, a breathy wordless howl rising and falling over a rushing cold-flame whoosh, little whispers peeling off"},
 {"at":0.95,"event":"impact","strength":2,"note":"where it strikes (time varies with distance): a hollow boom-burst, then whispers whirling round the spot and fading (the soul burst)"},
 {"at":1.0,"event":"aftermath","strength":1,"seconds":2.2,"note":"the ghost flames left burning: a quiet glassy crackle"}]}
```

```json
{"move":"wildfire","beats":[
 {"at":0.0,"event":"charge","strength":2,"note":"palms together: a cupped breathy hum; at the aim a low hollow stir and whispers circling overhead"},
 {"at":"Hit","event":"release","strength":2,"note":"hit 1 (0.30): the field springs up, a wide hollow whoosh-roar of cold flame catching all at once, a soft deep thump"},
 {"at":0.33,"event":"pulse","strength":1,"note":"the first leaps take off: quick airy 'fwip' whooshes arcing away"},
 {"at":0.5,"event":"pulse","strength":2,"note":"hit 2: the leaps land, each a cold flame catching with a hollow 'whumf' and a glassy flick"},
 {"at":0.7,"event":"pulse","strength":2,"note":"hit 3: further out, the same, a little higher"},
 {"at":0.9,"event":"pulse","strength":2,"note":"hit 4: the widest, the last leaps landing"},
 {"at":1.0,"event":"aftermath","strength":1,"seconds":2.6,"note":"the field burning: a wide cold crackling bed with whispers rising off it, guttering out by 3.4"}]}
```

```json
{"move":"ghost_serpent","beats":[
 {"at":0.0,"event":"charge","strength":3,"note":"the riser: a rift of cold flame opening ahead, a hollow spiralling whoosh climbing in pitch, many soft whispers rising from all round"},
 {"at":0.12,"event":"impact","strength":2,"note":"the head breaks out of the rift: a hollow cold-flame eruption, then the rising body's rushing whoosh"},
 {"at":0.5,"event":"charge","strength":2,"note":"the head perches over the rift: a hollow flame bloom"},
 {"at":0.6,"event":"charge","strength":2,"note":"its eyes open on the caster: a cold bright glassy chime and the first breath of the wail, low"},
 {"at":0.7,"event":"pulse","strength":1,"note":"a spurt of cold flame from its mouth (a short hiss-whoosh); again at 0.82 and 0.92, tighter"},
 {"at":0.8,"event":"charge","strength":2,"note":"it rears up: a sharp inhale of the whole fire (a reversed roar), then near silence"},
 {"at":"Hit","event":"release","strength":3,"note":"the strike (1.00): the serpent's wail (a huge breathy spectral howl, not a scream) as it arcs forward over the rift, a rushing whoosh of cold flame"},
 {"at":1.17,"event":"impact","strength":3,"note":"it dives into the line: one deep hollow boom and a cold-flame eruption"},
 {"at":1.17,"event":"loop-start","strength":3,"note":"the run (1.17 to 2.22): a surging roar of cold flame travelling away down the line, whispers streaming off it"},
 {"at":"pulses","event":"pulse","strength":3,"note":"each of the six bites (1.204, 1.407, 1.611, 1.815, 2.019, 2.222): a hollow gulping snap of flame and a breathy suck as the wisps are swallowed, each a little further away"},
 {"at":2.22,"event":"loop-end","strength":2,"note":"the run stops and it climbs the spiral into the sky: the roar spiralling up in pitch (a riser)"},
 {"at":2.64,"event":"impact","strength":3,"note":"the burst high over the end of the line: a deep hollow boom, a bright glassy shatter, the wail breaking into dozens of whispers scattering and raining down, ghost flames erupting under it with a hollow whoomph"},
 {"at":2.7,"event":"aftermath","strength":1,"seconds":3.8,"note":"the trail burning cold along the whole line: a long crackling bed with whispers, thinning out by 6.4"},
 {"at":4.54,"event":"aftermath","strength":1,"seconds":1.5,"note":"its ghost looks back: one faint far-off breath of the wail and a soft glassy chime as its eyes glint (about 5.2)"}]}
```

```json
{"move":"wisp_jet","beats":[
 {"at":0.0,"event":"charge","strength":2,"note":"whispers spiralling up round the legs, a breathy rising hum"},
 {"at":"Move","event":"release","strength":2,"note":"take-off (0.30): a hollow whoosh-burst of cold flame and an airy rush upward"},
 {"at":"Move","event":"loop-start","strength":2,"note":"the flight loop: a steady breathy jet of cold flame with a slow airy flutter (the wings) and whispers peeling off"},
 {"at":5.3,"event":"loop-end","strength":1,"note":"landing: a soft breathy scatter as the wisps fly off"},
 {"at":0.6,"event":"aftermath","strength":1,"seconds":2.0,"note":"the take-off spot keeps burning: a faint cold crackle"}]}
```

## 4. Captures

`art/vfx/review.py ghostfire <move> --views game` on the sand floor (frames are the clip's 60 fps frames; skills hit at
18, the V at 60); the hit sheets come from a stand-in 12 studs ahead (a clone of the review character). Peak live
effect parts at full speed (visible parts in workspace.EB_FX, Studio quality) in brackets.

| Move | Sheet | Frames |
| --- | --- | --- |
| Z Ghost Fist [144; 168 before the round-7 trim] | `art/vfx/out/review/ghostfire_z_r7_game.png` (round 7) | 0, 10, 18, 22, 26, 32, 40, 60, 90, 150 |
| X Wisp Comet [30 for the cast; the flight is its own] | `art/vfx/out/review/ghostfire_x_r4_game.png` (round 4, the shot flown to 28) | 0, 12, 18, 21, 24, 28, 32, 40, 56, 80, 120 |
| C Wildfire [158; 199 before the round-7 trim] | `art/vfx/out/review/ghostfire_c_r7_game.png` (round 7) | 0, 12, 18, 22, 27, 32, 38, 44, 50, 56, 80, 140, 210 |
| V Ghost Serpent | `art/vfx/out/review/ghostfire_v_r13_game.png` (round 13: the run rebuilt) | 0, 30, 48, 58, 62, 66, 72, 80, 88, 96, 106, 114, 120, 126, 133, 145, 152, 164, 200, 280 |
| F Wisp Jet | `art/vfx/out/review/ghostfire_f_r6_game.png` (round 6; the review holds the body still, so the jet piles up round it) | 0, 10, 18, 22, 28, 38, 60, 100, 160 |
| M1 1 (Fire_M1_1) | `art/vfx/out/review/ghostfire_m1_1_r3_game.png` (round 3) | 0, 4, 8, 10, 12, 16, 24, 36 |
| M1 4 (Fire_M1_4) [48] | `art/vfx/out/review/ghostfire_m1_4_r3_game.png` (round 3) | 0, 6, 10, 14, 16, 20, 28, 44 |
| hit (heavy) | `art/vfx/out/review/ghostfire_hit_heavy_game.png` (round 3; a stand-in 12 ahead) | 0.03, 0.1, 0.2, 0.35, 0.6, 0.9, 1.3 s |

Rounds: (1) pale hearts washed out to white on a bright day while the violet shells read loudest (hearts are mint now,
shells a thinner fringe); the geyser stood straight behind the body; the crest's flare and ring read as a bubble; the
serpent's body of glowing balls read as a heap of bubbles and its coil round the caster swallowed the camera; (2) Z, C
and the M1 crescents read; the serpent rebuilt as a coil ahead was one cyan mass with the head lost in it; the Wisp
Jet's braid covered the flyer; (3) the serpent rises out of a rift with its horned head facing the camera, but every
bite stacked a 15-stud hoop and the body read as a cloud; (4) bite rings cut down, the dim darkened, the head outlined;
the eye glows read as cartoon eyes; (5) the body rebuilt as a tube with a white spine and a mane of ghost flames (the
spiral climb now reads as a serpent rising); (6) eyes set proud of the sockets, the outline on top, the Wisp Jet
decluttered; (7) Z and C garnish trimmed to the skill budget (fewer puffs, tongues, wisps and leaps; the look holds);
(8 to 12) the serpent's run rebuilt for the camera behind: one smooth cyan tube body with a violet belly and edge, a
white-hot spine and a mane of crisp tongues, weaving a wide S (9 either side), under a light neutral dusk; the near
field cleared (the rift's flames gutter as it leaves, small flames at the dive, the trail from 20 out); a low arc over
the rift instead of a loop (the loop heaped half the body in front of the camera); the body 32 long so it races away;
the head bigger and riding 10 up above the horizon, its eyes small white points.
