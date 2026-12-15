# Launcher: the class's shots and moves (styles and ranged overhaul, 2026-11-12)

Owner: the Launcher session. Code: `src/client/Ranged/Launcher.luau` (a `RangedRegistry.RangedModule`: `cast`,
`flight`, `hit`, drawn with `ArtKit`, `RangedKit`, `FX`, `VolumeFX`). Brief: `docs/STYLES_RANGED_OVERHAUL.md`.
Weapons: firework_launcher (Rare, tier 3, shot `rocket`, garnish `firework`, pink, blue and white). Tiers 1, 2, 4 and
5 are built for launchers added later (section 5 says which were looked at). Look and sound only: no frame data,
damage or range changed.

## 1. What a launcher draws

Everything is a real firework, in real 3D. Nothing is borrowed from an Art, a blade or another ranged class.

- **Colours** (`huesOf`): a weapon's rockets take its palette's colours in turn: body, edge, core and the two mixed
  (pink, blue, white, violet). Regular shots step through them, the barrage's four rockets take four in a row, the
  Rocket is always the first with the second inside it. Each colour is used three ways: pale (the first hot
  frames), itself (glowing puffs) and at half brightness (Neon meshes).
- **The launch** (`launch`): a white-hot flash at the muzzle for a frame or two inside a glow of the colour, a glass
  ring of pushed air across the aim with a thin colour ring inside it, a lance of flame out to where the server
  starts the flight, sparks out of the front, paper wadding, and the back-blast out of the rear of the tube: a
  tongue of flame, sparks and a puff of smoke, thrown out to the side of the shoulder. `fizz` is the fuse before it
  (sparks spitting from the back of the tube, a hot bead where it burns); `curl` the smoke out of the muzzle after.
  The tube's two ends are read off the held mesh on the frame they are drawn (`tubeOf`).
- **The rocket** (`rocket`, `flight`): a paper tube in the rocket's colour with two pale bands, a cone nose in its
  second colour and a wooden stick, 2.5 studs nose to tail at tier 3 (the Rocket's 3.8). It circles the server's
  straight line (0.36 studs out, the Rocket 0.6) with its nose leading the turn, on a thin half see-through streak
  of the colour round a white core that grows in over the first 0.14 s, shedding sparks in three colours and a
  line of smoke.
- **The burst** (`shell`), wherever a rocket stops: a white-hot heart for a tenth of a second inside a glow; spokes
  of light out to the shell's radius in every direction of a sphere (the ones the ground is in the way of skim
  along it); a star down each spoke that stops at the radius, hangs and falls as it fades (half see-through and in
  its colour from the first frame: opaque white-hot stars were a pit of white balls from close by); an inner shell in the
  second colour (Uncommon and up); a glass shock ring across the rocket's line; smoke lit in the colour; late pops
  (Rare and up); glitter shed inside the shell that twinkles on the way down and drifts wider as it thins; the
  ground scorched and, at Rare and up, embers left glowing on it. The rocket's stick and scraps of its paper are
  thrown clear.
- **A hit** (`hit`): a white flash, sparks bursting off the body away from the shooter and up, short needles of
  light, a ring across the rocket's line, a scrap of paper, a wisp of smoke at Rare and up.
- **Garnish** (`KIND`): `firework` is the show above. Any other garnish draws the same shapes in the look's one
  colour, without the paper.

| | Common | Uncommon | Rare (firework_launcher) | Legendary and up |
| --- | --- | --- | --- | --- |
| Rocket, regular / Z (studs) | 1.8 / 2.7 | 2.1 / 3.2 | 2.5 / 3.8 | 3 / 4.5 |
| Burst radius: regular, barrage | 3, 4 | 3.4, 4.2 | 4.2, 5.2 | 5, 6.4 |
| Burst radius: the Rocket | 8 (`spec.raw.blast`) | 8 | 8 | 8 |
| Stars: regular, barrage, Rocket | 7, 9, 14 | 10, 13, 20 | 14, 18, 28 | 19, 25, 38 |
| Layers | heart, spokes, stars, ring, smoke, scorch | + inner shell, glitter, the muzzle glow in the wind-up | + late pops, embers on the ground, smoke on a hit | + body charge, more of everything, a fat ring |
| Punch (Z launch and shell) | light | skill | heavy | heavy |
| The element stays: regular, barrage, Rocket | 0.5, 0.6, 0.8 s | 0.9, 1, 1.3 s | 1.5, 1.8, 2.3 s | 2.1, 2.4, 3 s |

## 2. The moves

**Regular shot** (`m1`; release 0.167, next shot 0.8; clip `Launcher_M1`). The fuse fizzes for the wind-up; on the
release the launch and a light punch. The rocket flies 110 studs a second and bursts where it stops: a 4.2-stud
shell, 14 stars, glitter and smoke for 1.5 s.

**Z Rocket** (`rocket`; release 0.30, done 0.733, an 8-stud blast; clip `Launcher_Z_Rocket`). Anticipation: the fuse
fizzes hard through the brace, a glow swells in the muzzle, dust shivers under the stance. Release: the launch at
1.8 times the size, a slow smoke ring coughed out of the tube, dust rolled off the ground to both sides behind, a
heavy punch; the tube smokes for 0.8 s after. The big rocket flies 120 studs a second on a longer tail with its own
light. Impact: the full shell at the real 8-stud blast radius: 28 stars with brighter hearts, 17 more in the
second colour inside, a soft colour ring across the line, a ring
racing out along the ground to the blast's edge, a heavy punch. Aftermath: 2.3 s of falling glitter (out to 1.15
times the radius by the end), five late pops, smoke, scorch and embers.

**X Cluster Barrage** (`cluster_barrage`; aimed while held, four rockets on 0.30, 0.42, 0.54, 0.66, done 0.993;
clip `Launcher_X_ClusterBarrage`). The fuse through the aim; a launch for each rocket in its own colour (a light
punch on the first, a skill punch on the last; the back-blast's smoke only on the first and last); each rocket
bursts in a 5.2-stud shell of 18 stars with glitter for 1.8 s, the four overlapping into one show; the tube smokes
after the last.

## 3. Clips (`art/anim/c_ranged_launcher.py`)

Surge takes cut with `lib.baked`. Surge stands someone shouldering a tube side-on with the rear (left) hand at the
collar and the front hand out along the tube, so `shouldered()` writes a copy of each take (`<take>_ln`) turned
about the root until that line points ahead (12 degrees short of it), with the left wrist turned so the tube lies
on the keyed aim line over the left shoulder, rolled outward to clear the head. The recoil's kick is keyed in that
aim line. Run the file before `build.py`.

| Clip | Take | Id | Walking copy |
| --- | --- | --- | --- |
| `Launcher_M1` | Gen_LnM1b_6 | <id> | `Launcher_M1_U` <id> |
| `Launcher_Z_Rocket` | Gen_LnZb_4 | <id> | `Launcher_Z_Rocket_U` <id> |
| `Launcher_X_ClusterBarrage` | Gen_LnXc_6 | <id> | `Launcher_X_ClusterBarrage_U` <id> |

Markers: `Release` on the hit frame of each, `Recoil` 0.42 on Z, `Shot1` to `Shot4` on X. What the takes did not
give: nobody steps back on the Rocket (the recoil is a rock back of the whole body), and no take had four separate
jolts for the barrage (three batches): its body jolts back on the first shot and hard on the fourth, and the kick
of each shot is keyed in the tube.

## 4. Sounds (`audio/pass/arts/ranged_launcher.py`, the Launcher tab on `/eb sounds`)

All real recordings from the licensed library. Slots: `ln.fuse` (a sparkler's fizz), `ln.thump` (a mortar shell
leaving its tube), `ln.rise` (a flare rocket's hiss away), `ln.pop` (a small burst's crack), `ln.burst` (the shell's
boom rolling away), `ln.crackle` (fireworks crackling as the sparks fall: the Rare layer), `ln.fly` (a rocket's hiss
looped on the flight). Recipes: `firework_launcher.m1.1`, `rocket`, `cluster_barrage`, with parts `cast`, `travel`,
`shot` (the burst) and `hit`. The Rocket's shell has the one deep boom (`boom.heavy`) under it. The library has no
whistling firework rocket, so the rise is a hiss, not a whistle.

## 5. What was looked at (Studio, 2026-11-12, three rounds)

- Slow-motion sheets from the game camera on the sand floor (`art/vfx/review.py firework_launcher <move>`): all
  three moves at tier 3 in each round, the Rocket from the side in rounds 1 and 3, and in round 2 the Rocket at
  tiers 1 and 5 and the regular shot at tier 2 with a plain garnish (`iron`). The review flies one rocket 28 studs,
  so the barrage's four launches were seen there with one burst.
- The real game at the arena: all three moves on the training dummies 30 studs down the range (their health bars
  dropped), and on three deckhands stood 14 to 20 studs ahead (`/eb foe deckhand 3 ...`), twice. The regular shot
  killed its target and left the two beside it (4 studs either side) untouched; the Rocket killed all three (5 studs
  apart: its blast caught both neighbours); the barrage killed all three. No `[Ranged]` warning or script error in
  three sessions.
- Changed after round 1: back-blast and burst smoke (dark brown blobs beside the shooter: paler, smaller, and only
  on the first and last shot of a barrage), stars (white-hot and opaque they were a pit of white balls from close
  by: now half see-through and in their colour), the trail's streak (a solid bar across the screen: thin and half
  see-through), lights (the sand went pink to the horizon: shorter and smaller), the scorch (a black disc: smaller
  and fainter). After round 2: more stars and glitter and a longer hang, coloured pops, a softer colour ring.
- Weak or not seen: the bursts are drawn at their real sizes, so at 30 studs from the shooter a regular shot's is
  small on screen; a star's first fifth of a second still reads pale from close by; the smoke sheet draws dark grey
  on bright sand whatever its tint; a few opaque cyan balls drifted near the shooter in round 2's live captures and
  were not found again in round 3 (nothing in this module is cyan or opaque; not traced). Not seen: another
  player's rockets (the opacity setting), a phone, a launcher on an NPC, the walking copies of the clips, water or
  a wall under a burst, tier 4. A test on level-700 Legion soldiers showed nothing because the casts never left
  (the soldiers were already hitting the shooter); it was not chased.

## 6. Adding a launcher

A row in `RangedLooks` (palette, `shot = "rocket"`, a garnish) and its config entry: the module, the clips and the
sounds are the class's. A garnish that is not in `KIND` bursts as plain sparks in the look's colour. To look at a
tier no launcher has, force it in the review's own copy of the modules (`RangedKit.tier`, the look's `garnish`)
before the cast.
