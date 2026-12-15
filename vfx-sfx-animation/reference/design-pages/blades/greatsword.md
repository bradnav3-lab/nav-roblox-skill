# Greatsword: the class's moves (blades overhaul, 2026-11-10)

Owner: the Hook Swords and Greatsword session. Code: `src/client/Blades/Greatsword.luau` (a
`BladesRegistry.BladeModule`, drawn with `ArtKit`, `BladeKit`, `WaterFX`, `VolumeFX`, `FX`). Brief:
`docs/BLADES_OVERHAUL.md` section 4. Blade: the Tidebreaker (Legendary, tier 4, the sea), the only greatsword so far.
Tiers 1 to 3 are built for a plainer greatsword and were tested by forcing the tier and a look in the test harness.
It replaces the first pass in `PowerFX.luau` (`bladeLine`, `groundRend`, `breakerTide`), which no longer runs for
blades.

## 1. Concept: weight

A greatsword is **weight**. Everything it draws is slow, thick and heavy, and **the cut goes on through the ground
after the blade has stopped**:

- **the fan**: the swing itself, drawn as ribbons laid in the blade's own plane from the top of the grip out past
  the point (the Iron Jian's trail grown to a greatsword's weight), stacked across the blade's thickness so the arc
  has a body, with a white-hot rim that cools to the blade's light. It is exactly the arc the sword cut. On a water
  blade from Rare a body of real water streams along the point's path and falls.
- **the split**: where the point comes down the ground tears open in a line, slabs of the ground's own stone are
  heaved up either side of it, stones and dust fly.
- **the fin**: the cut still travelling, a tall crescent of the blade's light (`ak_blade`, sharp edge up, a white
  heart inside it, a glow round it) standing out of the ground at the head of the split.
- **the wave** (Breaker Tide only): one sheet of real water (`WaterFX.sheet`).

**Colours** come from the blade's look only (`c.look`); slabs, stones and dust take the ground's own colour.

**What the blade's element is made of** (`ELEMENT`, from `look.garnish`; anything not listed is stone):

| Element | Garnishes | Rare and up: charge | Out of the split | Left behind |
| --- | --- | --- | --- | --- |
| water | spray, drops, coral | real water coiled round the blade | jets of real water (narrow foot, fat head) that fall back and splash, crowns, drops; water rides the fan and the fin | wet ground |
| ice | frost | cold motes drawn to a sheath of light | ice spikes that stand, then shatter | frost |
| arc | arcs | motes | bolts up out of the ground | (nothing) |
| light | lantern, moon | motes | motes that rise and hang | (they hang) |
| stone (default) | glint, rust, bronze, ... | sparks | hot sparks and extra stones | (the stones lie where they fall) |

## 2. The tiers at a glance

| | 1 Common | 2 Uncommon | 3 Rare | 4 Legendary (Tidebreaker) |
| --- | --- | --- | --- | --- |
| Cleave: the fan reaches past the point by (share of the blade) | 0.2 | 0.34 | 0.5 | 0.64 (about 9 studs from the root) |
| ... fan thickness | 0.5 | 0.65 | 0.85 | 1.2 |
| ... shock ring at the point (radius) | 5 | 6.5 | 8 | 11 |
| ... the split runs on to (studs from the caster) | 9 | 10.5 | 13 | 17 |
| ... slabs (height, studs) | 1.5 | 2.2 | 3.2 | 5.5 |
| ... on screen | 0.03 to 0.75 s | to 0.9 | to 1.2 | to 1.5 |
| Ground Rend: fin height (it grows to 1.9 times this down the line) | 3 | 4 | 6 | 9 |
| ... slabs, first to last down the line (both sides at every tier) | 1.8 to 4.4 | 2.2 to 5.6 | 2.6 to 7.5 | 3.2 to 11 |
| ... the wake's half-width, start to far end (studs from the split) | 1.8 to 5.2 | 2.2 to 6.6 | 2.6 to 8.6 | 3.2 to 11.2 |
| ... spires outside the slabs (1.7 x the slab's height, 1.5 x as far out) | none | none | every 2nd tear | every 2nd tear |
| ... break-out spire at the far end | 6.3 | 9.4 | 13.8 | 21 |
| ... a tear every (studs) | 4 | 3.4 | 3 | 2.7 |
| ... on screen (0.667 s run) | 0.03 to 1.2 s | to 1.3 | to 1.5 | to 1.9 (the echo) |
| Layers | the fan, the blade's trail, the gleam, the split, stones, dust, a heart and a ring | + garnish off the fan and the split, a crack mark that stays | + charge on the blade, the element out of the split, light in the split, afterimages of the fin, slabs both sides (Cleave) | + body charge, a ring closing on the feet, stones lifting, a white ring, an echo cut, a second shock, the far end going off late |
| Screen punch (Cleave / Rend slam) | light | skill | heavy | finisher / heavy |
| Aftermath | 0.6 s | 1.1 s | 2.2 s | 2.8 s |

**Breaker Tide** is drawn at the Signature row at every tier (it only exists on the Legendary Tidebreaker).

The hit shapes are the server's. Cleave's fan and its heavy slabs stay inside the real 9-stud reach; from Uncommon up
the split **thins out past it** (to 10.5, 13 and 17 studs) as the cut "continuing through the ground": that part is
aftermath, not hitbox (a call the owner may overrule). Ground Rend runs the real 40-stud line in the server's sweep
time (`activeFor`, 0.667 s) with its slabs inside the 8-stud width; Breaker Tide the real 45 x 16 line in 0.9 s.

## 3. Z: Cleave (melee 9 x 8, guard break, 1 hit)

Times are seconds from the cast's start. H = `spec.hitAt` (0.30); the clip's `Swing` 0.25, `SwingEnd` 0.383.

- **Anticipation, 0.03 to Swing:** a gleam runs the edge from the grip to the point while the blade is hefted over
  the shoulder; dust off the planted feet. *Rare+:* the blade charges (a sheath of light; on the Tidebreaker a coil
  of real water winds round the blade and is thrown off by the swing). *Legendary:* the body fills with the blade's
  light, a ring closes on the feet (8 studs to 1.5) and stones lift off the ground round the fighter.
- **The swing, Swing to SwingEnd:** the blade's own trail (on the real mesh, from the top of the grip to the point),
  and the fan: three stacked ribbons along the real diagonal, white-hot rim. *Uncommon+:* garnish thrown off the point.
  *Rare+ water:* a body of real water streaming along the point's path and heavy drops thrown off it.
- **Release, H:** the point comes down (measured off the real mesh, 4.5 to 8 studs out): a white-hot heart, a 3D
  shock ring across the ground (5 / 6.5 / 8 / 11 studs), stones, a dust wave, the blade's garnish. *Uncommon+:* a
  crack mark. *Rare+:* the element erupts at the point. Then **the split runs on** from the point to 9 / 10.5 / 13 /
  17 studs over 0.10 / 0.13 / 0.18 / 0.24 s: a dark tear every 2.2 to 2.6 studs, a slab heaved up beside each (both
  sides from Rare), stones and dust; *Rare+:* a fin of light (3.2 / 5 studs) rides its head, the blade's light burns
  in the tear and the element comes up out of every second tear a beat later.
- **Impact, Legendary:** H + 0.05 a second white ring stands up across the cut (9 studs); from SwingEnd + 0.07 the
  **echo cut** (the same arc again as a line of light, wider and 1.2 studs further out); H + 0.34 the far end of the split goes
  off (a heart and the element).
- **Aftermath:** slabs stand 0.6 to 1.3 s and sink; the tear and the crack fade over 0.6 / 1.1 / 2.2 / 2.8 s; wet
  ground (or frost) stays; stones lie about a second and sink.

### Sound beats: Cleave

| Beat | Time | Tiers | What happens |
| --- | --- | --- | --- |
| heft | 0.03 to 0.25 | all (charge layer 3, 4) | the blade is hefted, the gleam runs the edge; Rare+ the blade charges (the Tidebreaker: water winding up the blade); Legendary: body charge, stones lifting |
| swing | Swing (0.25) | all | the heavy arc starts: a low, slow, wide whoosh (0.13 s) |
| impact | H (0.30) | all | the point hits the ground: the move's main transient (heavy steel into earth, rock crack); Legendary one deep boom; Rare+ the element erupts (the Tidebreaker: a burst of water) |
| split | H to H + 0.10 / 0.13 / 0.18 / 0.24 | all | the ground tears on ahead, slabs come up (rock rumble, short) |
| echo | SwingEnd + 0.07 (0.45) | 4 | the echo cut: a second, airier whoosh |
| far burst | H + 0.34 (0.64) | 4 | the far end of the split goes off (water jet / element) |
| settle | about 0.9 to 1.6 | 2+ | slabs sink, stones clatter, water falls back |
| hit | H | all | on the victim: the guard shatters (glass-like break) and the weight goes through |

## 4. X: Ground Rend (line 40 x 8, 60 studs a second, 1 hit)

H = 0.30; the clip's `Swing` 0.20, `SwingEnd` 0.333, `Rise` 1.0. R = `spec.activeFor` (0.667 s: the server's sweep).

- **Anticipation, 0.03 to Swing:** as Cleave (gleam, dust; Rare+ charge; Legendary body charge, closing ring, stones
  lifting).
- **The drive, Swing to SwingEnd:** the blade's trail and a short fan as it is driven down flat.
- **Release, H:** the slam where the point lands (3 to 7 studs out): heart, shock ring (4.5 / 5.5 / 7 / 9.5), stones,
  dust wave, *Uncommon+* a crack mark, *Rare+* the element.
- **The run, H to H + R:** the cut runs the real line at the server's speed. **On the line** (the hit): the **fin**
  (3 / 4 / 6 / 9 studs tall, 1.5 times as long, leaning into its run, a white heart in it, growing to 1.9 times its
  size by the far end) ploughs along the ground, and behind it the split tears open every 4 / 3.4 / 3 / 2.7 studs.
  **Off the line** (the read from the camera behind, visuals only): a **chevron wake**. At every tear a slab is heaved
  up on **both** sides, leaning 24 to 34 degrees outward, and the pair stands further apart and taller the further the
  cut has run (table above), so the wake opens into a V either side of the fighter's silhouette; each slab throws its
  stones out sideways and up. *Uncommon+:* garnish off every tear, a little dust thrown out to alternate sides.
  *Rare+:* a **spire** outside every second pair (taller, thinner, leaning 30 degrees out), afterimages of the fin
  with sparks, light in the tear, and the element erupting on **both flanks in turn** (between the split and the
  slabs) at every third tear (every second at Legendary): the near flank 0.08 s after the fin passes, the other
  0.20 s. Over water the cut throws crowns instead of tearing ground.
  **The wake is wider than the hit.** The hit is the server's 40 x 8 line (4 studs either side of the split); from
  about a third of the way down the line the slabs, spires and flank jets stand outside that (to 5.2 / 6.6 / 8.6 /
  11.2 studs, spires to 1.5 times that). They are aftermath, not hitbox: nothing outside the fin and the split
  hurts.
- **Impact, H + R (0.967):** the cut breaks out at the far end: a heart (3 / 4 / 6 / 9), a ring, a **spire up the
  middle** (6.3 / 9.4 / 13.8 / 21 studs: well over the fighter's head from the camera behind), a slab leaning out
  either side of it (4.3 / 6.4 / 9.4 / 14.5 tall), stones thrown out sideways, a dust wave; *Rare+* a second, outer
  pair of slabs, the element's big burst up the middle (the Tidebreaker: an 18-stud jet) and one on each flank, left
  at + 0.10 s, right at + 0.24 s. A screen beat for anyone near the end from Rare.
- **The echo, Legendary, H + 0.30 to H + 0.30 + R:** after the cut has passed, the split goes off again down its
  whole length: seven bursts in order, a heart on the split and a jet of the element on a flank each (left, right,
  left..., opening out from 2.5 to 7.5 studs with the wake, growing down the line).
- **Aftermath:** slabs and spires stand 0.75 to 1.3 s and sink, tears fade over 0.6 to 2.8 s, wet ground or frost
  stays.

### Sound beats: Ground Rend

| Beat | Time | Tiers | What happens |
| --- | --- | --- | --- |
| heft | 0.03 to 0.20 | all (charge layer 3, 4) | the blade is raised; Rare+ it charges |
| drive | Swing (0.20) | all | the blade is driven down (a short heavy whoosh) |
| slam | H (0.30) | all | the blade bites the ground: main transient (steel into rock); Legendary one deep boom |
| run | H to H + 0.667 | all | the cut runs 40 studs: a travelling tear (a loop or a long rip that moves away, rock breaking every 0.05 to 0.07 s as slabs come up both sides); Rare+ the element on the flanks 0.08 and 0.20 s behind the head |
| breakout | H + 0.667 (0.967) | all | the far end bursts: a tall spire and two slabs (rock burst; Rare+ the element up the middle, then on each flank at + 0.10 and + 0.24 s: water jets / ice) |
| echo | H + 0.30 to H + 0.967, seven bursts 0.095 s apart starting H + 0.395 | 4 | the split goes off again along its length (water jets in a row) |
| rise | Rise (1.0) | all | the fighter gets up off the knee (cloth, a foot) |
| settle | about 1.2 to 2.0 | 2+ | slabs sink, stones clatter, water falls back |
| hit | when the cut reaches the target | all | on the victim: the ground comes up under its feet |

## 5. C: Breaker Tide (the Tidebreaker's signature: line 45 x 16, 50 studs a second, 4 hits, Soaked)

H = 0.30; the clip's `Swing` 0.217, `SwingEnd` 0.367. R = `spec.activeFor` (0.9 s). The four hits land at
H + R x i / 4 (0.525, 0.75, 0.975, 1.20).

- **Anticipation, 0 to H (the charge):** the world dims toward the blade's own deep blue (strength 0.6, in over 0.14 s, let go
  from the release) and the caster's view pulls in 7 degrees; the body fills with the blade's light at full strength; the
  ground under the fighter goes wet (11 studs); a thin ring of light closes on the feet from 13 studs; four streams
  of real water climb out of the ground 7.5 studs away and wind in to the blade (a crown where each leaves the
  ground); a coil of water wraps the blade; three spurts of water off the ground in the last 0.17 s.
- **The swing, Swing to SwingEnd:** the blade's trail, the fan at its thickest (1.3) with water in it and heavy drops
  off it, and a great arc of real water (2.6 thick) flung right to left across the front, 7 out to 13 studs, like
  the blade. From SwingEnd + 0.07 the echo cut.
- **Release, H:** impact frames (the ultimate punch: every fighter near in silhouette), a white-hot heart 6 studs
  ahead (4.5 studs), a ring across the ground (to 14.4), a crown where the wave leaves the ground. **The wave**:
  one sheet of real water 19 studs wide and 16 tall, climbing in 0.14 s, **growing as it runs** (to 24 wide and 21.6
  tall at the far end, so it holds its size on screen as it runs away from the camera behind), standing tall with
  its lip only starting to turn until the crash, running the whole 45-stud line in R so it reaches each foe
  as the hit does. Along its crest a roll of white foam; at its foot crowns of churn; spray torn off the crest;
  jets (6 to 10 studs) thrown up at its shoulders, alternating; the ground behind it left wet. At H + 0.16 a second,
  lower wave (0.55) rides in behind it (the echo). On each of the four hits the wave surges: a jet of water (9 to 15
  studs) thrown up off each shoulder, a light inside it and a screen beat.
- **Impact, H + R (1.20), the crash:** the wave pitches over and comes down on the far end of the line and fills
  it: a heart (12 studs), a crown 10 studs across with one either side, a wall of 7 jets across the whole width (24
  studs tall in the middle, 15 at the ends), 30 heavy drops thrown high, a ring across the ground (to 20
  studs), a rolling wave of mist, stones, a light, a heavy screen beat. The sheet sinks and
  clears over 0.5 s.
- **Aftermath, to about 4.5 s:** what the crash threw up comes down as rain over the far end for 1.7 s; the line the
  wave ran is left streaming for 3 to 4 s (little crowns and rivulets of drops running on down it); the ground stays
  wet for 9 to 11 s.
- Without the wave mesh (it loads last): walls of jets burst up down the line as the wave would pass.

### Sound beats: Breaker Tide

| Beat | Time | What happens |
| --- | --- | --- |
| draw | 0.0 to H (0.30) | the dim, the sea drawn up into the blade: water rushing in and up (the riser; short, 0.3 s) |
| spurts | 0.13, 0.20, 0.27 | three spurts of water off the ground (small, optional) |
| swing | Swing (0.217) | the flat two-handed swing: the heaviest whoosh, with water in it |
| release | H (0.30) | impact frames: the one deep boom, and the wave leaves the ground (a great surge of water) |
| wave run | H to H + 0.9 (1.20) | the wave runs 45 studs away from the caster: a roaring bed that travels and grows |
| hits 1 to 4 | 0.525, 0.75, 0.975, 1.20 | each pulse: the wave surges, jets off both shoulders (a watery thump; keep them under the roar) |
| crash | H + 0.9 (1.20) | the wave comes down on the far end: the big breaking-wave crash (the move's loudest water) |
| jets | 1.23 to 1.45 | a wall of jets goes up across the end (hissing columns) |
| rain | 1.3 to 3.0 | what it threw up comes down (rain on wet ground, fading) |
| streaming | 0.75 to 4.7 | the line is left running and dripping (a quiet trickle bed, fading) |
| hit | each pulse that lands | on the victim: the wave breaks on the body (a slap of water), then it drips for 1.4 s |

## 6. Hits (`hit`)

- **Cleave (the guard break):** a pane of the blade's light stands in front of the body for a frame, a split crack of
  light opens through it, and it bursts into clear shards thrown past the body; a heart, a ring facing the attacker,
  garnish, stones and dust off the ground. *Rare+:* the element erupts under it.
- **Ground Rend:** the cut comes up under the feet: a heart, two slabs thrown up in a V, stones, garnish; *Rare+* the
  element.
- **Breaker Tide:** a crown of water breaks on the body facing back up the line, heavy drops, a ring, wet ground, and
  the body drips for 1.4 s (Soaked).
- On the victim's screen there is no spec: the module finds the attacker (the nearest fighter holding that blade) and
  reads which of the class's clips it is playing.

## 7. Notes for whoever changes it

- The blade is measured off the real mesh (`heldOf`): the point is half the mesh's length down the part's -Z, the top
  of the two-hand grip 31 percent of its length from the pommel. `BladeKit.GUARD` / `TIP` (a 3.6-stud sword) are only
  the stand-in while the kit loads.
- The fan is laid only when the point has moved a quarter stud since the last slab, so a held pose draws nothing and
  a slow frame rate draws fewer, wider slabs.
- `rend` is the one function behind Cleave's split and Ground Rend's run (`RendOpts`); `erupt` is the element.
- Budgets: the wave is one sheet (two with the echo, near the camera and on medium graphics up), the foam one body;
  drops, chunks and puffs go through their kits' budgets; counts through `ArtKit.n`; garnish is `minor`.

## 8. Round notes (2026-11-10, Studio captures from the camera behind)

- Round 1: the fan as solid blocks read as planks, a glass block of water in it as a blue bar; it is ribbons now.
  White fat rings and an 8-stud white heart 6 studs from the lens filled the screen with a white ball: hearts are
  smaller, rings thin, tinted and at t 0.3 to 0.5. `T.dustSoft` at scale 0.7 and up on every slab and tear buried
  the whole line in brown: only the slam and the breakout raise dust now, at scale 0.3 to 0.5.
- Round 2: a line that runs straight away from the camera shrinks fast (the wave at 45 studs was a few studs on
  screen): the fin, the slabs, the jets and the wave all **grow down the line**. Standing shock rings behind the wave
  made it read as a dome with a halo: they are gone, the wave's own silhouette carries it.
- Round 3 (Ground Rend, the Arts brief's 2.3: big pieces go off-axis): everything it threw up stood in one line
  behind the fighter's body. The fin and the split stay on the line; the slabs moved out into a chevron wake that
  widens and grows down the line, with spires, flank eruptions and a tall break-out spire. **Sound beats: no beat was
  renamed or moved.** Added inside existing beats: the flank eruptions in `run` (0.08 and 0.20 s behind the head,
  was one eruption at 0.10) and in `breakout` (+ 0.10 and + 0.24 s); the `echo` bursts keep their times and now
  alternate flanks.
