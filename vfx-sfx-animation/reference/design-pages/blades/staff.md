# Staff: the class's moves (blades overhaul, 2026-11-10)

Owner: the Polearm and Staff session. Code: `src/client/Blades/Staff.luau` (a `BladesRegistry.BladeModule`, drawn with
`ArtKit`, `BladeKit`, `WaterFX`, `VolumeFX`, `FX`). Brief: `docs/BLADES_OVERHAUL.md` (section 4 is the bar).
Blade: bo_staff (Uncommon, tier 2: wood and dust) is the only staff for now. The module draws all four tiers and every
element kind; the others were tested by forcing the tier and a look in the review harness (never in config).

## 1. Concept: it doesn't cut, it thumps

Nothing a staff draws has an edge. Its pieces keep their thickness instead of thinning to a line, its rings are fat and
round, and the ground answers every blow.

**Shape language** (nothing here is another class's or an Art's):
- **The wheel:** the spinning staff drawn as what it really is. Every 0.9 studs its end travels, a spoke is laid on
  the staff itself (end to end) and a rim segment between where each end was and is; they fade in 0.1 to 0.3 s, so the
  eye sees a fan of spokes inside a rim, exactly where the staff is. Inside it a glass disc of displaced air
  (`ak_ripple`, standing, redrawn at the fist), and rings of air pushed off its face.
- **Thump rings:** round tubes swelling out (as tall as they are wide: `ak_torus_fat` under 2.2 studs of radius, the
  thin `ak_torus` above), **stacked up the way the blow goes** (the widest on the ground, each one above it smaller
  and a beat later), or standing face-on to a blow on a body.
- **The ground jumping:** stones of the ground's own material pop up out of it round the blow and drop back
  (`FX.craterRocks`), loose ones fly (`WaterFX.rocks`), wood chips knock off the staff, and **a column of dust**
  climbs under the launch (soft dust sheets stepped up the column, a dust helix winding round it).
- **The gleam** that runs the staff's length while a pose is held; both ends glow in the wind-up.
- No crescents, no cut lines, no lances, no columns of light, no domes.

**Colours** come from the blade's look: white for the first frames, `pal.mid`, `look.neon` for Neon bodies, `pal.edge`
as they cool; dust takes the ground's own colour. **The element** comes from the look's garnish (`KIND`):

| Kind | Garnishes | Bursts as (Rare and up) | Stays as |
| --- | --- | --- | --- |
| plain | dust, leaf, glint, rust, twin, bronze, rings, splinter (and anything unknown) | wood chips, a puff of the ground's dust, a glass thump ring | dust hanging and settling |
| air | wind | slivers of air flung, a glass thump ring | dust settling |
| light | lantern, moon | a flare, motes that rise and hang, a thump ring of light | motes rising |
| arc | arcs | forked arcs, every other one earthing itself, a thump ring | small arcs crawling to the ground |
| water | drops, spray, coral | real drops, a crown where they land, a thump ring | wet ground |
| ice | frost | clear chunks, frost on the ground, a thump ring | cold motes sinking |

Every element burst goes off inside a thump ring, so it still reads as a blunt blow.

## 2. The tiers at a glance

| | Common | Uncommon (bo_staff) | Rare | Legendary |
| --- | --- | --- | --- | --- |
| Wheel rim (Z) | 0.45 thick, 0.16 s | 0.55, 0.2 s | 0.7, 0.26 s, in a glow sheath | 0.9, 0.32 s, sheath |
| Pushed air reaches (Z) | r 4.6, every 0.4 s, 2 studs forward | r 5.4, every 0.27 s, 3 | r 6.8, every 0.2 s, 4.5 | r 8.8, every 0.16 s, 6.5, + a second wheel of air turning the other way |
| Thump rings (X) | 2, widest r 4, stack 5 high | 3, r 5.5, 6 high | 4, r 7 (+ glass r 10.5), 7.5 high | 5, r 10 (+ glass r 15), 9.5 high |
| Layers | wheel / rise bar, rings, dust, stones, chips | + glass ring, garnish off the rim, dust helix, crack mark, gleam | + element burst and what it leaves, the element riding the rim, a second ring of stones | + body charge, glowing crater, a helix of light, the delayed burst overhead, ground wave |
| Punch (Z snap / X hit) | light / light | light / skill | skill / heavy | heavy (+ skill on the drop) / heavy (+ skill on the delayed burst) |
| Aftermath | 0.5 s | about 1 s | 2 to 2.2 s | 2.8 to 3 s |

## 3. Z: Spinning Wall (self: stops projectiles for 0.8 s from 0.30)

Clip: `Staff_Z_SpinningWall` (1.30 s; GuardStart 0.30, GuardEnd 1.10; the staff spins in the right fist from about
0.17, an upright wheel facing forward, about 4.2 studs from the fist to the far end).

- **Anticipation (0.00 to 0.17).** Both ends of the staff swell with light. Uncommon and up: the garnish (dust) is
  drawn in to the far end. Rare and up: the whole staff lights. Legendary: the body charges.
- **Spin-up (0.17 to 0.30).** The wheel starts: spokes and rim laid on the staff as it turns; whenever an end skims
  the floor it kicks dust and the garnish off it (Legendary: stones too).
- **The guard snaps up (0.30).** A ring opens from the fist to the wheel's rim; Uncommon and up a glass ring pushed
  forward out to its tier's reach; dust blown off the ground either side; Rare and up the element's burst in front
  of the wheel; Legendary a wave of dust to 9 studs. Screen punch per the table.
- **The hold (0.30 to 1.10).** The wheel keeps turning. Inside it the glass disc of air (redrawn at the fist every
  0.09 s, spinning). Rings of air are pushed off its face (every 0.4 / 0.27 / 0.2 / 0.16 s), travelling forward and
  swelling to the tier's reach; Uncommon and up the garnish is flung off the rim with each. Rare and up the element
  rides the rim (motes thrown along its turn; arcs jumping chord to chord). Legendary: three bent bars of light circle
  the other way at the outer reach (a second, wider wheel).
- **A shot stopped.** The server ends a shot on the guard with no effect of its own (`Projectiles.strike`:
  `blockShotsUntil`, then `ProjectileEnded`), so the module listens to `Net.ProjectileEnded` itself: a shot that ends
  within 4 studs of a live wheel is drawn knocked away on the wheel's face: a flash, a thump ring pushed forward,
  stubby bars flung out round the spot, the garnish thrown back the way the shot came, a light punch (Rare and up:
  a small element burst).
- **The guard drops (1.10).** The wheel lets its air go: a ring swells from the rim past the tier's reach, the
  garnish is thrown outward all round the rim, dust falls in front. Rare and up: the element's burst and 2 s of it
  hanging where the rim was. Legendary: a flare and a skill punch.

### Sound beats: Spinning Wall (times from the cast)

| Beat | Time | Tiers | What happens |
| --- | --- | --- | --- |
| gather | 0.00 to 0.17 | all | the ends light; a short intake |
| spin-up (Swing) | 0.17 | all | the staff starts to turn: a wooden whirr rising in pitch (a loop bed from here to 1.10: about 3.5 turns a second, so 7 whooshes a second as each end passes) |
| floor skim | whenever an end is low (about every 0.14 s) | all | a soft scuff of wood on the ground; grit |
| guard up (GuardStart, Hit) | 0.30 | all | the ring snaps open: an air thump; tier 3+ the element's burst; tier 4 a deeper thump |
| push | every 0.4 / 0.27 / 0.2 / 0.16 s from 0.30 | 1 / 2 / 3 / 4 | a ring of air pushed forward (a soft pulse under the whirr) |
| deflect | on the server's stop (any time 0.30 to 1.10) | all | a shot knocked away: a sharp wooden crack and a ricochet of the shot's own kind |
| guard down (GuardEnd) | 1.10 | all | the wheel lets go: the whirr falls away, a last breath of air; tier 3+ the element's burst; tier 4 a flare |
| tail | 1.1 to 3.9 | 3, 4 | the element hangs (shimmer / crackle), dust settles |

## 4. X: Pole Launcher (melee 9 x 6, hit at 0.233, a launcher)

Clip: `Staff_X_PoleLauncher` (0.85 s; Swing 0.168 to 0.30). The staff's far end comes up off the ground about 6 studs
ahead, passes chest height on the hit and carries on to about 8 studs up, held high to 0.50.

- **Anticipation (0.00 to 0.168).** Both ends light; at 0.084 the low end scrapes the ground: dust and garnish.
  Legendary: the body charges.
- **The rise (0.168 to 0.33).** A blunt bar of white light where the far end really goes, in a wider sheath (0.6 /
  0.75 / 0.95 / 1.25 thick; it keeps its thickness), shedding garnish; the staff's own trail under it.
- **The thump (0.233).** On the staff's end: the flash (2.6 to 5 studs; Rare and up a flare 4.4 / 6.2). **Thump
  rings** from the ground under it: the widest on the ground, each one above smaller and 0.045 s later, each climbing
  1.2 studs as it swells. **The ground jumps:** a ring of stones pops up and drops back (Rare and up a second, wider
  ring), loose stones fly up (4 / 6 / 9 / 14), wood chips, the garnish. **The dust column** climbs to the stack's
  height over 0.3 to 0.7 s, with a wave of dust rolling out along the ground. Uncommon and up: a dust helix winding
  up the column and a crack mark. Rare and up: a glass ring out to 1.5 times the widest and the element's burst.
  Legendary: a crater with glowing cracks and a helix of the blade's light inside the dust.
- **The top (0.30).** One last ring overhead where the far end stops (r 2.2 to 5) and the garnish thrown up.
- **Legendary: the delayed burst (0.433).** After the staff has passed, the column lets go overhead: a flare, two
  rings, the element's burst, a cloud of dust, a skill punch.
- **Aftermath.** Common: dust and stones settle (0.5 s). Uncommon: the crack mark 1.1 s; a gleam runs the staff at
  0.34 during the held pose. Rare: the element up the column for 2.2 s, the mark 2 s. Legendary: 3 s.

### Sound beats: Pole Launcher (times from the cast)

| Beat | Time | Tiers | What happens |
| --- | --- | --- | --- |
| gather | 0.00 to 0.168 | all | the ends light (4: body charge) |
| scrape | 0.084 | all | the low end drags the ground: wood on grit |
| swing (Swing) | 0.168 | all | the end comes up: a heavy blunt whoosh, peaking on the hit |
| thump (Hit) | 0.233 | all | the blow: a wooden thump with weight (not a slice); the ground jumps (stones); tier 3+ the element; tier 4 one deep boom |
| rings | 0.233, + 0.045 each (2 / 3 / 4 / 5 of them) | all | the stack of rings climbing: a quick rising run under the thump |
| top (SwingEnd) | 0.30 | all | the last ring overhead: a small airy pop |
| gleam | 0.34 to 0.50 | 2+ | a gleam runs the staff and winks on its end |
| delayed burst | 0.433 | 4 | the column lets go overhead: a second, airier blast |
| tail | 0.3 to 3 | all (3+: element) | dust falls, stones clatter back; the element hangs |

## 5. The hit on the victim (`hit`)

Only the launcher hits. On the body: a blunt flash (2.6 to 5.4 studs), 2 or 3 thump rings standing face-on to whoever
landed it, 2 to 4 rings climbing the body from the feet (the launch), wood chips, the garnish thrown up, a puff of
dust at the feet. Rare and up: the element's burst. Legendary: a flare. Sound: the contact lands on `Hit` (0.233).

## 6. Budgets

Every count goes through `ArtKit.n`; garnish, chips and motes are `minor`. The wheel lays 3 meshes a step (4 from
Rare) and a step is at least 0.9 studs of the far end's travel, so at 3.5 turns a second it holds about 60 to 100
short-lived meshes at any frame rate. Lights: only `ArtKit.flare`'s (Rare and up). Far casts skip their work
(`ArtKit.seen`). The deflect listener does nothing unless a wheel is live.

## 7. Lessons from the Studio rounds (2026-11-10)

- **A fat torus scaled up is a washer:** at radius 10 its band is 6 studs wide and reads as a white floor. `thump`
  picks the torus by radius and sets its height from its width, so every ring is a round tube.
- **The lead's dust garnish hangs like balloons when thrown through the air** (opaque SmoothPlastic puffs). The
  staff's wind-up no longer draws it in; its dust comes off the ground as soft sheets.
- **Dust piles up fast.** The first Pole Launcher buried the fighter for a second at every tier. The column is one
  sheet every 0.055 s, the ground wave is Rare and up and at most 5 studs.
- **White balls read as balloons** (the gleam's wink on the staff's end): it is a small ring now.
- **Straight white bars** for the Legendary's second wheel read as floating bricks: they are bent round the wheel in
  two runs and tinted.
- **The wheel is drawn from the staff itself**, so it sits wherever the clip puts the fist; steps under 0.9 studs
  are left to grow, so slow motion, 30 fps and 144 fps all lay the same fan.
