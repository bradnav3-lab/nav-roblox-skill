# Ice: it snaps, it holds, it shatters (rebuilt to the Arts overhaul's bar, 2026-11-10)

Module: `src/client/Arts/Ice.luau` (owner: the Ice session). Brief: `docs/ARTS_OVERHAUL.md`. Moves and numbers:
`config/economy.json` `powers.ice` (read only). Ice is a Phase 1 power; its old look (`PowerFX.luau`, the `ICE`
section, `ice()`, `iceStrikeFn` and the Frost Spear branch of `PowerFX.projectile`) is still in that file but no
longer runs for Ice: `ArtsRegistry` now routes Ice's casts, M1s, the spear's flight and its hits to this module. Only
the gameplay timing is kept (the shards' four pulses, the floor's one hit, the crown's three, the spear's flight, the
path's three seconds).

The owner on the 11-05 ice lab: clear glass ice that catches the light, chunks that settle, water that freezes ("ice
looks good"). That material truth stays. What changed is scale, duration, layers, motion and screen punch.

## 1. Concept

**Ice is the only Art that does not move.** Everything else in the game flows, burns, crackles or blows; ice
arrives all at once and then stands there. Every piece has the same three-beat life:

1. **Snap.** A crystal is whole within four or five frames (0.05 to 0.14 s), rising with an overshoot, white for its
   first frame, with a glint of light thrown off its tip.
2. **Hold.** It stands dead still: clear blue glass with a filament of light inside it. Nothing wobbles, spins or
   pulses. The frozen moment is the drama (a ridge of spires 15 studs tall that was not there a blink ago).
3. **Shatter.** The whole crystal flashes white for about 0.15 s (the crack), then bursts: shards tumbling out of its
   whole height, real chunks that bounce, skid, lie on the ground and melt, breath-cold mist rolling low, frost left
   on the ground.

**Growth runs along lines and rings**, never as a cloud: ridges marching out across a cone, a wake of spikes
under a flying spear, rings of spires racing out from the caster, a road of slabs under a skater.

**Unlike the other water Arts:** Bubble is round, wobbling and soft; Abyss is dark, heavy water; Tempest is storm
water and lightning; River Serpent is living, flowing water. Ice is the opposite of all four: faceted, straight-edged,
motionless, bright. Meteor and Lightning are the approved bars for drama; nothing of theirs is reused (no plasma,
no bolts, no craters: Ice's ground mark is frost and glowing cracks that cool, its debris is glass).

## 2. The look

**Palette** (as it should look on screen)

| Name | Hex | Used for |
| --- | --- | --- |
| WHITE | `#FFFFFF` | a crystal's first frame, glints, the filament at birth |
| RIME | `#EAF8FF` | frost on the ground, the crack flash, pressure rings, rime on a victim |
| GLINT | `#BDF3FF` | glints as they fade |
| GLOW | `#5FD8FF` | the cold light: cracks in the ground, filaments as they dim, charge glow, lights, screen tint |
| BODY | `#8AC8EE` | clear glass ice (the 11-05 lab's blue: paler vanished against sand and sky) |
| DEEP | `#3F7FBF` | mixed into the body of big ice (the outer rings, the spear burst's king shard) |
| GLACIER | `#2A5E9E` | mixed into the crown's towers |
| SNOW | `#F4FAFF` | the avalanche's powder and its ice boulders |
| MIST | `#DDF2FF` | breath-cold mist |
| WATER | `#7FD0F2` | the water that freezes (M1 trails) |
| DIM | `#A9D6FF` | the sky going pale-cold under the ultimate |

**The Neon half-brightness note.** Neon draws about twice as bright as its Color and clips, so the module sets its
Neon pieces at about half brightness to look like the hex above: GLOW is `RGB(44, 150, 204)` (`NGLOW`), GLINT
`RGB(96, 158, 184)` (`NGLINT`), RIME `RGB(150, 176, 190)` (`NRIME`). Highlights, lights, screen flashes, decals and
Glass take the hex as written. Pure white is used only for a piece's first frame or two.

**Materials:** Glass for every crystal, slab, sheet and lance (transparency 0.08 to 0.1, a little reflectance, so
it refracts the world and catches the sun); an opaque Neon filament inside each crystal (Glass hides anything
see-through behind it, so the filament is opaque and thin); Neon for glints, crack flashes and the cracks in the
ground; Ice material for the avalanche's snow boulders; the `frost` decal on the ground; the `frostMist` soft sheet
for cold mist and powder snow (the only soft thing Ice has).

**Shape language:** long six-sided crystals with a point (`fx_shard`), always straight, always leaning outward from
where the cold came from; flat rings and discs on the ground; thin straight rays for glints. No balls, no domes that
linger (one short pressure dome on the big hits), no curves.

**Pieces** (all in `Ice.luau`): `spire` (snap, hold, crack, shatter), `spireRing`, `shatter`, `spray` (cheap
tumbling shards), `chunks` (`WaterFX.chunks`: the ones that land and lie there), `frost` (decal plus `ak_crack`
cracks of light), `iceSheet`, `lance`, `glint`, `coldRing`, `mist`. Kit pieces used: `fx_shard`, `ak_crack`,
`ak_torus` / `ak_torus_fat`, `ak_helix`, `ak_spike`, `ak_dome`, `ball`, `cylinder`, `block`.

## 3. The moves

Times are seconds from the cast unless they say "after". Sizes in studs. The camera sits about 12 behind and 4 up.
Every time comes from `spec.hitAt` and `ArtKit.pulses(spec)`; positions come from the live body parts, so the
remade clips (same names, same `hitAt`) need no change here.

### Z Ice Shards (cone, range 18, 50 degrees, four hits at 0.30 / 0.50 / 0.70 / 0.90)

| Phase | Time | What happens |
| --- | --- | --- |
| Anticipation | 0.02 to 0.30 | The body fills with cold light. Frost and glowing cracks creep out under the feet (4.5 radius). Five shards crystallise one after another in a fan over the shoulders (4.6 long each, riding the body), each born with a glint. |
| Release | 0.30 | The fan fires: lances streak out over the ground and the first ridge of four spires (7 to 9 tall) snaps up 8.6 studs out, across the cone. A ring of cold stands across the line. Skill punch. |
| Impact | 0.50, 0.70, 0.90 | Three more ridges snap up, each further out (11.7, 14.9, 18) and taller (to 15.6), five, six and seven spires wide, with lances off alternating hands. Light punches, a heavy one on the last. Frost floods under each ridge. |
| Aftermath | 0.90 to about 2.7, frost to 4.3 | The four ridges stand as one wall of ice. From 2.1 they crack white and shatter row by row, the near row first (2.13, 2.29, 2.45, 2.61). Chunks skid and settle; frost and mist stay. |

Sound beats:

| Beat | Time | On screen |
| --- | --- | --- |
| `crystallise` | 0.02 to 0.17, five small ticks 0.03 apart | the five shards freeze into being over the shoulders |
| `ridge1` | hitAt (0.30) | lances leave, first ridge snaps up (the sharp crack of ice forming) |
| `ridge2`, `ridge3` | hitAt + 0.20, + 0.40 | the next ridges, each bigger |
| `ridge4` | hitAt + 0.60 | the last and tallest ridge: the heavy beat (deep crack plus one low thump) |
| `hold` | 0.95 to 2.1 | silence or a faint creak of ice under strain |
| `shatter1` to `shatter4` | 2.13, 2.29, 2.45, 2.61 | each row cracks and bursts (glassy break, chunks clattering) |
| `settle` | 2.6 to 3.6 | chunks skidding to rest |

### X Frost Spear (projectile, speed 150, range 100, radius 3, pierces, hold to aim, thrown at 0.30)

| Phase | Time | What happens |
| --- | --- | --- |
| Anticipation | 0.02 to 0.30 | A spear of ice freezes into being in the right hand, growing to 9 studs along the aim, while three rings of cold close down onto it one after another. Frost under the feet, a glint at its tip halfway. |
| Release | 0.30 | The hand bursts: a big glint, two rings of cold standing across the line (6.5 and 4 radius), shards blown back, frost flooding 6 studs under the caster. Skill punch. |
| Flight | 0.30 until it lands (up to 0.67 s) | An 11-stud clear lance with a filament, wound in a spinning helix of frost with a bright ring at its head. Every 6.5 studs it leaves a ring of cold standing across its line, and the ground under it freezes: a pair of spikes (5 to 8.5 tall) snaps up either side of its track, leaning out and forward, so it leaves a corridor of ice behind it. |
| Impact | on landing | A frozen explosion: nine spires (8.5 to 14) burst out of the spot in every direction with an 18-stud king shard straight up, a pressure dome, rings on the ground and across the line, a sheet of ice and frost 8.5 studs out. Heavy punch. |
| Aftermath | landing + 1.3 to + 3.6 | The corridor's spikes shatter in order behind the spear (each about 1.4 s after it formed). The burst holds 1.35 to 1.6 s, cracks white and shatters outward; chunks lie 2.2 s; frost stays 3.6 s. |

Sound beats:

| Beat | Time | On screen |
| --- | --- | --- |
| `form` | 0.02 to hitAt | the spear freezing along its length (a rising crackle of ice growing), three ring ticks at about 0.02, 0.08, 0.14 |
| `throw` | hitAt (0.30) | the hand burst: a sharp crack and a rush of cold air |
| `flight` (loop) | hitAt until the landing | the spear's whistle; the corridor's spikes snap up behind it about every 0.043 s (a fast run of small cracks) |
| `burst` | on landing (`flight` ends) | the frozen explosion: the Art's biggest single crack, one low thump |
| `corridor break` | each spike about 1.4 s after it formed | a run of small glassy breaks down the line |
| `burst break` | landing + 1.45 to + 1.7 | the cluster shatters (big glass break, chunks) |

### C Glacier Floor (area round the caster, radius 16, one hit at 0.30, freezes)

| Phase | Time | What happens |
| --- | --- | --- |
| Anticipation | 0.02 to 0.30 | The cold is drawn in: two rings of air close from the hit's edge onto the caster, cracks of light creep out under the feet, glints at both palms. |
| Release | 0.30 | The floor flash-freezes: a sheet of clear ice races out to 16 studs in 0.16 s with frost and glowing cracks under it, a flash, a low pressure dome, a ring. The first ring of seven spires (3 to 5 tall) snaps up at 5.8 studs. Heavy punch. |
| Impact | 0.37, 0.44 | The second ring (eleven spires, 5.5 to 8, at 10.6 studs) and the rim (fifteen spires, 8.5 to 12.5, at 15.5 studs, leaning out) snap up one after the other, each with a ring and a light punch. The two inner rings leave the arc behind the caster open for the camera. |
| Aftermath | 0.44 to 3.2, frost to 5 | The glacier holds through the freeze: mist rolls over the ice and glints run round the rim. At 2.4 the cracks flash again and the air thumps; the rim shatters (2.48), then the middle ring (2.80), then the inner one (3.12). Chunks skid across the ice; frost stays. |

Victims frozen by it get a cage of spires round the feet for the freeze (see hits).

Sound beats:

| Beat | Time | On screen |
| --- | --- | --- |
| `draw in` | 0.02 to hitAt | rings of cold closing on the caster (an inward rush) |
| `freeze` | hitAt (0.30) | the sheet racing out and the first ring: a hard, wide crack of a lake freezing, one deep thump |
| `ring2`, `ring3` | hitAt + 0.07, + 0.14 | the next two rings snapping up (two quick bigger cracks) |
| `hold` (bed) | 0.5 to 2.4 | creaking ice, faint wind over the mist |
| `strain` | 2.4 | the cracks flash and the air thumps inward |
| `collapse1` to `collapse3` | 2.48, 2.80, 3.12 | rim, middle, inner ring shatter |
| `settle` | 3.1 to 4.2 | chunks skidding on ice |

### V Avalanche Crown (ultimate; area round the caster, radius 20, three hits at 1.00 / 1.20 / 1.40, heavy knockback, rooted)

| Phase | Time | What happens |
| --- | --- | --- |
| Anticipation | 0.02 to 1.00 | The world dims to a pale cold blue and the view narrows. Frost floods out to the hit's edge with cracks of light growing through it. A crown of eight shards orbits the caster's head, turning faster and growing to 5.6 long. Two halos of cold close high overhead (24 and 33 up). Motes of light lift off the frost into the crown. Small spires crack up out of the frost at 0.60, 0.72, 0.82, 0.90, 0.96. |
| Release (hit 1) | 1.00 | The crown's shards fly up and out as lances. A column of light 76 studs tall stands over the caster for half a second. The floor freezes to 20 studs. The inner crown snaps up round the caster: nine spires 11 to 15.5 tall at 6.4 studs (open behind, for the camera). Impact frames, ultimate punch. |
| Impact (hits 2 and 3) | 1.20, 1.40 | Hit 2: thirteen spires 16 to 24 tall at 13 studs, a roll of snow, heavy punch. Hit 3: the rim, seventeen spires 22 to 33 tall at 20 studs, and three towers beyond it (40 and 45 tall to the sides of the view, 54 dead ahead, 7 to 9 thick); then the avalanche: a wall of powder snow rolling out to 46 studs, ice boulders and shards thrown outward from the rim, two rings racing out, a short pressure dome. Impact frames, ultimate punch. |
| Aftermath | 1.4 to 6.2, frost to about 10 | The crown stands for 2.3 s under the pale sky: snow sifts down through it, mist rolls round its feet, glints run over it, bits of ice drop. Then it comes down ring by ring with a thump and a roll of snow each time: the rim at 3.7, the middle ring at 4.15, the inner crown at 4.6, the towers last (5.7 to 6.2). Chunks and boulders lie for seconds; the frost stays to about 10. |

Sound beats:

| Beat | Time | On screen |
| --- | --- | --- |
| `riser` | 0.02 to hitAt (1.00) | the charge: frost creeping, the crown orbiting faster (a rising cold wind and a climbing glassy ring) |
| `spurts` | 0.60, 0.72, 0.82, 0.90, 0.96 | small spires cracking up (five small cracks, quickening) |
| `crown` | hitAt (1.00) | the inner crown and the column of light: the deep boom, with the hardest crack |
| `ring2` | hitAt + 0.20 | the second ring, taller: a bigger crack |
| `avalanche` | hitAt + 0.40 | the rim, the towers and the avalanche: the biggest crack, then a long roar of snow (1.0 to 1.5 s) |
| `stand` (bed) | 1.5 to 3.7 | wind, snow hissing down, ice creaking under its own weight |
| `fall1`, `fall2`, `fall3` | 3.7, 4.15, 4.6 | the rings collapse outside in (three big glass breaks, each with a thump) |
| `towers` | 5.7 to 6.2 | the three towers break and come down (the long tail: heavy ice falling, chunks rolling out) |
| `settle` | 6.2 to 7.5 | the last chunks, then quiet |

### F Ice Path (mobility, 3 s at 1.5x, freezes water)

| Phase | Time | What happens |
| --- | --- | --- |
| Anticipation | 0 to 0.30 | the clip's own wind-up (no effect: the move is instant in feel) |
| Release | 0.30 | Ice blooms under the feet: a 4.5-stud sheet, frost and cracks, a glint, a ring, six spikes (2.2 to 3.6) kicked up round the feet. Light punch. |
| The ride | 0.30 to 3.30 | Every 3.2 studs travelled a slab of clear ice (5 by 4.6) snaps down under the feet, so the skater lays a road; a spike (2.2 to 3.8) snaps up beside it on alternating sides, leaning out and back, so the road has a wake; chips of real ice kick up off the feet; mist and frost every other slab. On water the server's ice tiles (`EB_IceTile`) are unchanged; the slabs lie on top. Nothing is laid while the skater is in the air. |
| Aftermath | to about 5.7 | Each slab stays 2.4 s and fades; each spike stands 1.1 to 1.4 s and shatters. When the ride ends the last ice under the feet cracks off (a glint, shards, frost). |

Sound beats:

| Beat | Time | On screen |
| --- | --- | --- |
| `bloom` | hitAt (0.30) | ice blooming under the feet (a crisp crack) |
| `skate` (loop) | hitAt to hitAt + 3.0 | blades on ice; slabs snap down about every 0.09 s at full speed (light ticks) |
| `wake` | each spike, about 1.2 s after its slab | small glassy breaks trailing behind the skater |
| `end` | hitAt + 3.0 | the last ice cracks off |

### M1 chain (the water element's clips: left palm, right palm, right sweep, both palms)

| Phase | Time | What happens |
| --- | --- | --- |
| Anticipation | 0.03 to hitAt | Water streams off the striking palm along its whole swing (a 1.3-thick glass body). |
| Release | hitAt | The water freezes where it hangs. Crystals jut off the palm along the arm's line: one 5.2 long and 1.4 thick with two 3.8 ones fanned beside it; three lances fly 9 studs; a ring of cold stands across the arm's line. Light punch. Hit 3 (the sweep) adds a low fan of four crystals across the front. |
| Impact (hit 4) | hitAt | Both palms: the crystals are bigger (6.2 and 4.6), and the ground ahead freezes: five spires 5 to 7.5 tall burst out of it in a fan 4.5 to 7 studs ahead, with frost and a ring. Heavy punch. |
| Aftermath | hitAt to + 1.6 | The frozen trail holds 0.4 s and shatters; the palm's crystals hold 0.3 to 0.45 s and burst; the finisher's fan stands 0.7 s; chunks lie about 1 s. |

Sound beats (per hit; each strike its own pitch, the finisher escalates):

| Beat | Time | On screen |
| --- | --- | --- |
| `swing` | 0.03 to hitAt | water streaming off the palm (a short wet whoosh) |
| `freeze` | hitAt | the trail freezes and crystals jut off the palm (a sharp, small crack of ice) |
| `break` | hitAt + 0.32 (hit 4: + 0.45) | the crystals and the frozen trail shatter (a light glassy break) |
| `finisher ground` | hitAt (hit 4 only) | the fan of spires out of the ground: a bigger crack and one low thump |
| `finisher break` | hitAt + 0.76 (hit 4 only) | the fan shatters |

### Hits on the victim (`hit`)

Every kind of Ice hit, sized by tier (light 1, heavy and finisher 1.6, ultimate 2.3): a glint on the chest, a ring
of cold at the feet, shards and chunks knocked off the body, and **rime floods the body white** (a Highlight that
thaws over 0.5 to 0.8 s). Then **crystals jut out of the body** (three, five or seven, up to 6 long on an ultimate),
ride it while they hold (0.5 to 0.76 s) and burst off. Heavy hits and up frost the ground under the victim.
**Glacier Floor's freeze** (the caster's screen, where the move is known): the rime lasts 1.1 s, the crystals hold
0.95 s, and a cage of five spires closes round the feet for the freeze. A crowd is throttled (one full catch per
victim every 0.45 s, six catches per quarter second). The freeze status visual itself (CombatFX's glass shell) is
unchanged.

Sound beats: `catch` at the hit (a crack of ice on a body, by tier); `burst` when the crystals come off (hit + 0.5 to
+ 0.76; + 0.95 when frozen).

## 4. Performance

- Spires are pooled `FX.mesh` pieces: two parts each while they stand (glass and filament). The crown's worst case is
  about 42 spires standing at once.
- Counts go through `ArtKit.n`; most of every ring is `quiet` (no glint, no crack flash, fewer pieces); far casts
  skip (`ArtKit.seen`).
- Pieces that land are `WaterFX.chunks` (its budget, 120 x quality; garnish is `minor`); the rest of a shatter is
  `spray`: ballistic `FX.mesh` shards with no ground checks.
- Lights: one per big beat, through `ArtKit.light` (FX's cap of 6).
- Tickers: one for the crown's orbit, one for the ride, one per spear in flight; all drawn as the caster's.

## 5. Captures

`python3 art/vfx/review.py ice <z|x|c|v|f>` and `ice m1 <1-4>`, `--views game`, on the sand floor
(`tools/vfx_cycle.sh src/client/Arts/Ice.luau -- ice v --frames ...`). Sheets: `art/vfx/out/review/ice_<move>_game.png`.
Skill hits are frame 18, the ultimate's are 60, 72 and 84; capture to frame 380 to see the crown come down. The
review stage does not move the character, so Ice Path's road only shows in a live playtest.
