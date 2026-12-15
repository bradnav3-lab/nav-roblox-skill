# Lightning (air, Phase Art): design, beats and captures

Owner file: `src/client/Arts/Lightning.luau`. Brief: `docs/ARTS_OVERHAUL.md` (section 2 is the bar). Moves and frame
data: `config/economy.json` `powers.lightning` (fixed; every hit lands on `hitAt + delay` and its pulses).

## Concept

Lightning is the one Art that never moves smoothly. Every other Art flows (sand streams, smoke billows, fire rises,
water arcs); lightning is **discontinuous**: a bolt is drawn whole in one frame, holds, goes dark for a frame and
re-strikes on a new path. Thin, faint leaders creep ahead of the big strokes; arcs keep hopping round whatever was
struck; every strike floods the ground with light; and the ground keeps the scars: glowing Lichtenberg figures (the
fern-shaped burn real lightning leaves) that cool to soot, and fulgurites (glass spikes fused out of the ground)
round the big craters. Yellow bolts in violet halos under an indigo storm sky: the complementary pair makes the bolts
the brightest thing on screen against any island.

### Palette

| Role | Hex | Where |
| --- | --- | --- |
| White-hot | `#FFFFFF` | the first 2 frames of every strike, flashes |
| Core | `#FFF4B8` | a bolt's core after its white frames |
| Volt | `#FFE14D` | the sheath round every core, plasma, hot scars |
| Amber | `#FFB12E` | cooling scars, sparks |
| Ember | `#FF6A1A` | scars just before they go dark |
| Violet | `#8A5CFF` | the halo round every bolt, the ionised channel left behind, leaders and streamers |
| Indigo | `#4B2FB8` | the outer haze, the storm's inner glow |
| Storm | `#221D33` | the storm cloud's body |
| Storm lit | `#6A58A8` | cloud lumps lit from inside by a flash |
| Scorch | `#1C1714` | soot under every scar |
| Fulgurite | `#3A3550` | fused glass spikes once cool |
| Dim | `#5A50AA` | the ultimate's world tint |

### Materials

Neon for everything electric (cores, sheaths, halos, plasma, hot scars), Glass for pressure fronts (thunderclap
domes) and cooled fulgurites, SmoothPlastic for the storm lumps and soot, soft sheets only for smoke off the scars and
the storm's billows. No sprites, stars or painted strips.

### Shape language

Zigzags made by midpoint displacement (big kinks, smaller kinks between), forks off the main path, fractal fern
figures flat on the ground, spheres of plasma, thin rings (thunderclaps) and vertical columns. Nothing curved except
the rings and the helix round the pillar.

### How a bolt is built (after the first quick check)

A bolt is this module's own pooled Neon cylinders, one per segment, placed again on every strike: a core (white for
its first two frames, then `#FFF4B8`), a Volt sheath 2.2x as wide (transparency 0.4 to 0.67) and a faint violet halo
4.5x as wide (0.85 to 0.92). The first round used a 6x halo at 0.7 and a 2.6x sheath: on sand every bolt read as a fat
pink pipe, so the halo is now barely there and the glow comes from the bloom, which the Art holds up through each
strike window (`bloomUp`; ArtKit.punch alone lifts it for 0.15 s). Long strokes are split where the camera is: a
finely kinked near half (1.2-stud segments) and a coarse far half sharing one kink. Ground shockwaves are **rings of
lightning** (`shockRing`: a jagged closed loop re-struck every 0.04 s, each strike wider, so it strobes outward),
never flat fat tori (they read as yellow pancakes); thin tori only for thunderclap bands. Pressure domes are faint
pale Glass (`#C9BCFF`, 0.8) and never big enough to swallow the camera. Lights a strike throws are pale (`#F4ECFF`)
and weak: strong yellow light turned the sand yellow and hid the yellow bolts.

### Motion signature

- **Strobe:** each bolt re-strikes 2 to 4 times on new paths (a dark frame between strikes), then its violet channel
  lingers and fades.
- **Snap, never grow:** strokes appear at full size; only leaders and streamers creep (in steps).
- **Crawl:** after every strike small arcs keep hopping between random points round what was struck (the ground, a
  body, a crater) for 1.5 to 4 s.
- **Light floods:** every big strike lights the ground for a moment.

### What makes it unlike every other Art

Tempest has white lightning inside storm water and Sound has violet rings; Lightning alone is yellow-in-violet,
re-striking, scarring the ground with ferns and glass, and it alone turns the caster's body into a bolt (Bolt Step,
the phase dodge).

## The moves

Times are seconds from the cast. Skills hit at 0.30 (clip frame 18), the ultimate at 1.00 (frame 60).
Sizes are studs. The camera sits about 12 behind and 4 up, so every move puts a big piece off the line: forks fan
sideways, rings stand across the line, strikes come down vertically at the far end.

### Z: Lightning Jab (melee 9; pulses 0.30, 0.35, 0.40; clip: three fast left jabs)

- **Anticipation 0.00 to 0.30:** the body charges (Highlight, 0.6); a plasma knot builds in the left fist (core
  0.5 to 1.4 in a faint violet glow) with crackles leaping off it; arcs crawl up the left arm; static arcs spit from
  the feet into the ground; at 0.22 two short pre-sparks snap forward.
- **Release:** three forks from the left fist to points 9 ahead, flung wide so they clear the body from behind:
  0.30 up-left (5 left, 3.2 up), 0.35 up-right (5 right, 2.6 up), 0.40 the centre thunderclap (head height). Core
  0.42/0.42/0.5 with eight kinks, 3 re-strikes, 3 or 4 side forks. Each contact crackles out in every direction (a
  starburst of 4 or 6 forks, 3 to 4.2 long), a flash (3.4/3.4/5.5), a thin ring facing the camera, sparks.
- **Impact 0.40:** a ring of lightning races over the ground under the target (r 1 to 11), a faint pressure dome,
  punch skill (the first two punch light), the bloom held 0.3 s.
- **Aftermath to 2.4:** the struck point keeps a crackling plasma knot (arcs re-striking every 0.06 s, dying by 1.9)
  that spits arcs to the ground; a Lichtenberg scar r 5 glows yellow and cools to ember and soot by 2.2; a thin
  ozone wisp rises off it; the fist fizzes to 1.1.

### X: Bolt (line 70, width 4, instant; release 0.30, the hit 0.33)

- **Anticipation 0.00 to 0.30:** the body charges (0.7); a plasma orb grows in the right hand (to 2.0); bolts leap
  into the hand from 4 to 7 studs round the caster (one rising to two every 0.05 s); from 0.12 the stepped leader
  (thin violet-white arcs) creeps out along the line in 6-stud steps, reaching about 45 studs by 0.29; at 0.26 the
  orb flares and a ring snaps in.
- **Release 0.30, the stroke:** hand to 70 studs (or the first wall), in two halves sharing a kink: the first 18
  studs finely broken (16 segments, kinks swinging up to 3 studs off the line, 3 side forks 8 long), the rest coarser
  (8 segments, 3 forks); core 0.55 to 0.6, 4 re-strikes over 0.55 s; two forks dive into the ground with spark
  bursts. Thin rings across the line at 16, 30 and 48 studs race out one after another (concentric from behind). A
  starburst round the hand, a flash, a ring, punch heavy, the bloom held 0.45 s.
- **Impact (far end):** a strike 64 studs tall slams down onto the end point on the same frame (the far end reads
  from behind as a vertical bolt); flash 12, a faint pressure dome r 16, a ring of lightning racing out to r 24 and a
  band to 30, a violet plume 30 tall, rocks, a scar r 8, six fulgurite spikes.
- **Aftermath to 3.0:** a glowing fractured seam scorched into the ground under the whole bolt (cooling over 2.4 s,
  soot left under it); the violet channel stays 1.1 s with arcs hopping along it to 2.0; the far end crackles to 2.4;
  the fulgurites cool to dark glass; ozone wisps along the seam.

### C: Chain Lightning (chain 30, 4 jumps x 18; release 0.30; links 0.08 apart, traced by the server)

- **Anticipation 0.00 to 0.30:** the body charges; arcs wind up the right arm; a plasma orb (to 1.8) in the right
  hand with a spinning halo ring; from 0.08 a ring of lightning coils round the body at chest height (r 2.5, re-struck
  every 0.05 s and turning); static over the body; at 0.22 three short arcs snap forward.
- **Release 0.30:** a hand flash, a starburst round the hand, a thin ring, punch heavy; six seeking forks (core 0.42,
  eight kinks, 3 re-strikes) lash out across the 70 degree cone to 13 to 28 studs and fizzle at their tips in sparks
  and small flashes (with no one in range that is the whole move).
- **The chain (`arc`):** each link lands 0.08 s after the last: core 0.46 growing 15% a link, 4 re-strikes over
  0.45 s, 3 forks, then a thin violet-white tether holds the two linked for 1.0 s. Each victim: a flash, a thin ring
  facing the camera, sparks, a light cage of arcs where the body stands (the victim's own hit() electrocutes the body
  itself for the caster and the victim). The first and last get a scar and a light; the last a bolt slams down from
  26 studs onto them with a ring of lightning racing out.
- **Aftermath:** the hand fizzes to 1.2, a scar under the caster, the tethers to 1.6.

### V: Thunder Judgment (area r 16 at the aim; hits 1.0, 1.2, 1.4, 1.6, 1.8)

- **Anticipation 0.00 to 1.00:** the world dims to storm violet and the view narrows; the body glows. At 0.08 a bolt
  shoots from the raised right hand 45 studs into the sky, and a violet tether hand to sky crackles until the strike.
  The storm forms over the aim: dark billows (the dust sheet swollen to 9 to 24 studs, `#2E2842`) pour out across a
  52-stud box 26 to 31 up, so its far half hangs across the top of the frame; violet flashes inside every 0.1 to 0.22 s
  with crawler bolts along the cloud base. (Solid cloud lumps read as rocks in the first check.) The ground answers: a violet ring traces the true hit circle (r 16); upward streamers leap 2 to 7
  studs from inside it, 2 rising to 10 at a time; static lifts 10 rocks off the ground. Pre-strikes hit the circle's
  edge at 0.70, 0.82 and 0.92. The eye opens over the centre at 0.85.
- **Release 1.00, the pillar:** impact frames, punch ultimate, the bloom held through the pulses, a pale light. Five
  braided bolts (core 0.7) from the storm into the ground round the centre re-strike every 0.06 s until 1.85, round a white-hot
  line from the ground to 90 studs (1.2 wide, white for 2 frames) in a soft yellow sheath (3.4) and a faint violet
  glow column (15); two rings of lightning race out over the ground (to r 46 and r 24) and a thunderclap band to 56;
  a crater r 16 with rocks round its rim, a giant Lichtenberg scar r 22 (8 arms), the lifted rocks blasted out;
  rings climb the column and the kit's violet helix spins up it. (The first take's 4-stud core and 20-stud halo read
  as plastic pipes and a 36-stud dome swallowed the camera.)
- **Pulses 1.2, 1.4, 1.6:** the column flares (white, 40% wider for 0.1 s), a ring of lightning races to r 28, 2 side
  bolts strike inside the circle (each a flash, a ring, sparks), shake.
- **Final pulse 1.8:** the column swells, a white flash, a ring of lightning to r 62 and a band to 72, more rocks;
  it collapses to a thread by 2.35 and its glow is gone by 2.8.
- **Aftermath to 6.0:** the storm breaks and drifts apart (gone by 4.5); the scar cools; 8 fulgurite spikes cool to
  dark glass; arcs hop over the scorched ground and the rocks until 5.0; smoke columns rise from the crater; a faint
  violet ion column fades by 4.2.

### F: Bolt Step (blink 40 at 0.30)

- **Anticipation 0.00 to 0.26:** the body charges (0.8); arcs crawl over the body every 0.035 s; the feet spit arcs
  into the ground; from 0.14 a faint leader snakes out along the path (its head racing out in 0.09 s).
- **0.26, the body becomes lightning:** hidden for every client until 0.46 (ArtKit.hide); a white flash where it
  stood, a bolt slams down onto the start from 30 studs, a ring of lightning races out (r 10), a lightning afterimage
  of the body (arcs between head, chest, hands and feet) flickering 0.5 s, a scar r 6.
- **0.26 to 0.30, the travel:** a bolt rips from the start to the end at chest height (its head racing out in
  0.04 s): core 0.55, 16 segments, 3 re-strikes, 4 forks, 4 more diving into the ground; rings across the path; the
  violet channel stays 0.8 s.
- **0.30, the arrival:** a bolt slams down onto the destination from 34 studs, flash 5, a faint pressure dome r 10, a
  ring of lightning (r 15) and a band (r 18), rocks, a scar r 7, punch skill, the bloom held. From 0.35 arcs converge
  into the body; it reappears at 0.46 crackling until 1.3.
- **Aftermath to 2.6:** a glowing seam along the ground path with soot, arcs along the path to 1.6, scars at both
  ends, ozone wisps.
- `effect("blink")`: a short static crackle where the server saw it (the cast draws everything else).

### M1 (clips Air_M1_1 to 4: left hand, right hand, both hands, right-foot kick; hits 0.167, 0.167, 0.167, 0.233)

- **Swing:** a crackling trail on the striking limb from 0.03 s to just past the hit: six jittering segments along
  the last 0.12 s of its path (core 0.26, sheath 0.57, faint halo), redrawn jagged every frame, thinning to the tail.
- **Contact:** a bolt from the striking fist (both fists on hit 3, the foot on hit 4) into the contact point, beside
  the head (2.4 out to the striking side, 1.8 up: outside the body's outline from behind), and a starburst of 5 forks
  (to 4.6 long) spraying across the line round it; a flash 3, a thin ring across the line r 0.6 to 3.4, sparks; punch
  light.
- **Hit 4 (the finisher kick):** 6 forks to 5.5, a bolt slams down from 22 studs onto the contact, a ring of
  lightning races out over the ground (r 9), a scar r 4, a light, punch skill.

### hit() (every hit this Art lands, on the victim)

The body is electrocuted: arcs crawl over it between its parts (riding them through knockback), it flashes white
then strobes yellow (a Highlight flicker), a flash and sparks at the hit. One electrocution per body: a hit on a body
already crackling extends it, so an ultimate's five pulses on a crowd never stack five cages and Highlights (Roblox
draws at most 31). Light (M1): about 2 arcs at a time for 0.35 s. Heavy/skill: 5 for 0.7 s. Finisher: 6 for 0.9 s and
a ring of lightning at the feet. Ultimate: 8 for 1.4 s, a bolt from 24 studs, a ring, a scar.

### phase (a hit passes through the Lightning user)

The body turns to lightning for 0.3 s: hidden, a skeleton of arcs between head, chest, hands and feet re-striking
every 0.04 s, a flash at the chest, then it re-forms.

## Beats (for the sound lead)

Every layer is electricity in this Art's voice: dry cracks and zaps for strikes, buzzing and fizzing for crackles,
a capacitor whine for charges, thunder (close claps, rolling rumbles) for the big strikes. One deep boom under heavy
releases only.

```json
{"move":"lightning_jab","beats":[
{"t":0.0,"event":"charge-start","note":"rising electric hum with dry static crackle on the fist, close and tight"},
{"t":0.22,"event":"charge-peak","note":"two sharp little snaps (the pre-sparks), stun-gun clicks"},
{"t":0.30,"event":"release","strength":"light","note":"short whip-crack of electricity, bright and dry"},
{"t":0.35,"event":"pulse","strength":"light","note":"a second crack pitched a little higher"},
{"t":0.40,"event":"impact","strength":"heavy","note":"the big one: a fat electric crack into a short close thunderclap, no long rumble"},
{"t":0.45,"event":"aftermath-start","note":"buzzing crackle where it hit, a live wire fizzing"},
{"t":1.9,"event":"loop-end","note":"the fizz pops once and dies"},
{"t":2.4,"event":"aftermath-end","note":"faint sizzle off the scorched ground"}]}
```

```json
{"move":"bolt","beats":[
{"t":0.0,"event":"charge-start","note":"charging capacitor whine climbing in pitch, crackle of arcs leaping into the hand"},
{"t":0.12,"event":"travel-start","note":"the leader: a quick stuttering tick-tick-tick of sparks racing away"},
{"t":0.26,"event":"charge-peak","note":"the whine peaks and cuts out (a beat of silence before the crack)"},
{"t":0.30,"event":"release","strength":"heavy","note":"a huge tearing CRACK, the loudest transient in the Art, bright and wide"},
{"t":0.33,"event":"impact","strength":"heavy","note":"the far-end strike: a deep thunder boom with sizzle"},
{"t":0.45,"event":"pulse","note":"re-strike chatter: two or three quick electric zaps"},
{"t":0.85,"event":"aftermath-start","note":"rolling thunder, long and low"},
{"t":3.0,"event":"aftermath-end","note":"the rumble fades into faint fizzing off the scorched line"}]}
```

```json
{"move":"chain_lightning","beats":[
{"t":0.0,"event":"charge-start","note":"coiling electric hum, crackles winding up the arm"},
{"t":0.22,"event":"charge-peak","note":"snap-snap-snap: three small arcs"},
{"t":0.30,"event":"release","strength":"heavy","note":"sharp crack from the hand; with no target, a spitting fizzle of seeking arcs"},
{"t":0.30,"event":"impact","note":"first link (from the Arc message): a fat zap on the victim"},
{"t":0.38,"event":"pulse","note":"second link: the same zap pitched up a step"},
{"t":0.46,"event":"pulse","note":"third link, up again"},
{"t":0.54,"event":"pulse","note":"fourth link, up again"},
{"t":0.62,"event":"pulse","strength":"heavy","note":"last link: crack into a short thunderclap from the sky"},
{"t":0.70,"event":"aftermath-start","note":"held buzzing tether between the victims"},
{"t":1.60,"event":"aftermath-end","note":"the buzz snaps off"}]}
```

```json
{"move":"thunder_judgment","beats":[
{"t":0.0,"event":"charge-start","note":"ultimate riser: a deep electric drone with crackle, wind picking up"},
{"t":0.08,"event":"travel-start","note":"the summon: a bright upward zip of electricity into the sky"},
{"t":0.20,"event":"loop-start","note":"storm bed: distant rolling thunder and wind, static crackling on the ground"},
{"t":0.70,"event":"pulse","note":"pre-strike: a sharp distant crack"},
{"t":0.82,"event":"pulse","note":"pre-strike: a crack, closer"},
{"t":0.92,"event":"charge-peak","note":"a last pre-strike, the drone peaks, a breath of near-silence"},
{"t":1.0,"event":"release","strength":"ultimate","note":"THE strike: an enormous thunderclap right on top of you, one deep boom under it"},
{"t":1.2,"event":"pulse","strength":"heavy","note":"the pillar re-strikes: an electric roar surge, crackling"},
{"t":1.4,"event":"pulse","strength":"heavy","note":"re-strike, varied"},
{"t":1.6,"event":"pulse","strength":"heavy","note":"re-strike, varied"},
{"t":1.8,"event":"impact","strength":"ultimate","note":"the final surge: the biggest crack and a second deep boom"},
{"t":2.3,"event":"aftermath-start","note":"long rolling thunder echoing away, 3 to 4 s"},
{"t":2.3,"event":"loop-end","note":"the storm bed fades with the thunder"},
{"t":6.0,"event":"aftermath-end","note":"faint crackle and sizzle of the scorched ground to silence"}]}
```

```json
{"move":"bolt_step","beats":[
{"t":0.0,"event":"charge-start","note":"quick rising buzz, crackle over the body"},
{"t":0.14,"event":"travel-start","note":"a ticking leader racing away"},
{"t":0.26,"event":"hide-start","note":"the body bursts into lightning: a sharp crack with a zip"},
{"t":0.27,"event":"release","strength":"heavy","note":"a tearing zip-crack along the path, panning away"},
{"t":0.30,"event":"impact","strength":"heavy","note":"the arrival strike: a crack and a short thunderclap"},
{"t":0.46,"event":"hide-end","note":"re-forming: a crackling fizz converging"},
{"t":0.50,"event":"aftermath-start","note":"fizzing over the body and the path"},
{"t":2.6,"event":"aftermath-end","note":"the sizzle fades"}]}
```

```json
{"move":"m1","beats":[
{"t":0.03,"event":"travel-start","note":"the swing: a quick electric swish (zzt) on the striking fist or foot"},
{"t":0.167,"event":"impact","strength":"light","note":"hits 1 to 3: a dry crack, each pitched differently"},
{"t":0.233,"event":"impact","strength":"heavy","note":"hit 4 (the kick): a bigger crack and a short thunder thump from above"},
{"t":0.60,"event":"aftermath-end","note":"a tiny sizzle"}]}
```

```json
{"move":"hit","beats":[
{"t":0.0,"event":"impact","note":"an electric zap on the body: a sharp crackle with a buzzing tail (0.35 s light, 0.7 heavy, 0.9 finisher, 1.4 ultimate)"}]}
```

```json
{"move":"phase","beats":[
{"t":0.0,"event":"hide-start","note":"a crisp electric zip-crack, quick"},
{"t":0.30,"event":"hide-end","note":"a soft fizz as the body re-forms"}]}
```

## Captures

Studio quick checks on the sand floor, game camera (`art/vfx/review.py ... --views game`; clips are 60 fps except
the Air M1s at 30). Sheets in `art/vfx/out/review/`, raw frames in `raw/`.

| Move | Sheet | Frames |
| --- | --- | --- |
| Z Lightning Jab | `lightning_z_game.png` | 0, 10, 18, 21, 24, 30, 45, 70, 110, 140 |
| X Bolt | `lightning_x_game.png` | 0, 8, 14, 18, 20, 26, 40, 70, 110, 170 |
| C Chain Lightning (cast, no target) | `lightning_c_game.png` | 0, 10, 16, 18, 22, 30, 50, 80 |
| C chain: `arc()` through 4 stand-ins + `hit()` on each | `lightning_chain_game.png` | 0, 18, 20, 24, 28, 36, 50, 80 |
| V Thunder Judgment | `lightning_v_game.png` | 0, 20, 40, 52, 60, 64, 72, 84, 96, 108, 130, 170, 240, 330 |
| F Bolt Step | `lightning_f_game.png` | 0, 10, 15, 16, 18, 20, 24, 28, 40, 70, 120 |
| M1 hit 1 (`--clip Air_M1_1`) | `lightning_m1_1_game.png` | 0, 3, 5, 7, 10, 16 |
| M1 hit 4, the kick (`--clip Air_M1_4`) | `lightning_m1_4_game.png` | 0, 4, 7, 9, 12, 20 |
| `hit()` heavy (left) and ultimate (right) on stand-ins | `lightning_hit_game.png` | 0, 4, 8, 14, 24, 40, 70 |
| `effect("phase")` on the caster and a stand-in | `lightning_phase_game.png` | 0, 4, 8, 14, 20, 30 |

The extra checks (chain, hit, phase, part counts) are a scratch script reusing review.py's setup
(stand-ins: the character cloned 12 to 40 studs ahead, anchored).

### What the rounds changed

1. First take: every bolt a fat pink pipe (6x halo at 0.7 on sand), plastic pillar, 36-stud dome swallowing the
   camera, flat fat rings as yellow pancakes, rock-like cloud lumps, dark smoke cut flat by the floor.
2. Thin bolts with faint halos, rings of lightning (`shockRing`), soft billow storm, braided pillar, pale weak lights,
   ozone wisps started above the floor. Part counts measured: Bolt peaked about 510 live parts, Thunder Judgment 520.
3. Garnish arcs down to 4 segments and no halo, fewer converging arcs, slimmer leaders, the chain trimmed; the bloom
   held lower and after the punch's beat (a full boost drops the threshold until sunlit sand blooms); Chain
   Lightning's coil ring and a stronger release; Bolt's near half kinked wider; lighter rings and knots.
4. Bolt's far end a three-bolt cluster; thinner converging arcs; V's strike flash smaller and its core flaring
   harder on each pulse; chain links punch lighter. Measured live parts at the peaks (the caster's own cast, full
   quality): Bolt about 360 for 0.4 s, Thunder Judgment about 500 at the strike (trimmed after: the ground circle and
   the last pre-strike no longer linger under the pillar), the chain through 4 stand-ins about 350, a hit about 80 a
   body, the phase dodge about 80. Everything rides the module's own budget (620 live bolt segments x the quality
   setting; garnish stops at 60%) on top of VolumeFX/WaterFX's.
5. Hits 1 to 4 of the M1 chain throw a bolt from the striking fist into the contact.

### Notes for the lead

- `ArtKit.luau` lines 63 and 84 and `FX.luau` line 1230 fail luau-lsp (`local ok, err = pcall(fn, e)` with a typed
  `fn` returning nothing: "Function only returns 1 value, but 2 are required"); `pcall(fn :: any, e)` fixes it, as in
  this module.
- A strong `ArtKit.bloom` (level 1, threshold 0.9) makes sunlit sand bloom: every move washed the beach floor white
  until this Art held its own boosts at 0.45 to 0.9. Worth a lower floor on the threshold for daytime.
- Sounds: the `phase` and `blink` beats above are for the `lightning.phase` and `lightning.blink` effect recipes
  (`AttackSounds.effects`, played by `SoundController.effect` with the target); the chain's link zaps (0.08 s apart
  from the Arc message's `at`) are `SoundController.arc`'s.
