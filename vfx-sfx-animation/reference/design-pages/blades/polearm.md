# Polearm: the class's moves (blades overhaul, 2026-11-10)

Owner: the Polearm and Staff session. Code: `src/client/Blades/Polearm.luau` (a `BladesRegistry.BladeModule`, drawn with
`ArtKit`, `BladeKit`, `WaterFX`, `VolumeFX`, `FX`). Brief: `docs/BLADES_OVERHAUL.md` (section 4 is the bar).
Blades: bamboo_spear (Common, tier 1), glaive (Uncommon, 2), lighthouse_halberd (Rare, 3), storm_pike (Rare, 3). No
Legendary polearm exists yet; tier 4 is built and was tested by forcing the tier in the review harness.

## 1. Concept: the reach

A polearm's whole point is reach, so everything it draws happens at **the far end of the pole**, and it is drawn where
the pole's head really is (the module reads the real weapon mesh: its head is `Size.Z / 2` down the part's -Z, not the
3.6-stud sword tip the lead's `Blade` box marks).

**Shape language** (nothing here is another class's or an Art's):
- **The band:** the light the pole's head really sweeps. Every frame a thick white-hot segment is laid from where the
  head was to where it is, in a wider sheath of the blade's colour, with a see-through plate filling the sweep back
  toward the hands. Long steps are bent round the grip so the band curves like the swing.
- **The reach arc:** one huge flat half-ring thrown off the sweep on the hit frame. Its far side is tipped up 14
  degrees, so the camera behind and above sees the half-ring open instead of edge-on, and it carries on round to the
  left, the way the pole went. A bright thin edge (`ak_slash`) on a thick body of the blade's light (`ak_blade`).
- **The slam's crown:** an upright arch with needles of light fanned out of it, bursting up **across the view** from
  where the pole's far end comes down (the camera behind sees it face on, wider than the body that hides the far
  end), over a shock ring on the ground, a ring that climbs (the launch) and cracks that run on ahead along the
  pole's line.
- **The gleam** that runs up the pole to its head while a pose is held, and winks there (two crossing needles).
- No crossing cuts, no thrust lances or rings punched through, no columns, no domes.

**Colours** come from the blade's look (`BladeLooks`): white only for the first frames, `pal.mid` for bright Neon and
glass, `look.neon` for Neon bodies, `pal.edge` as they cool. **The element** comes from the look's garnish (`KIND`), so
a blade added to the class later just works:

| Kind | Garnishes | Bursts as (Rare and up) | Stays as |
| --- | --- | --- | --- |
| plain | leaf, glint, rust, twin, bronze, rings, splinter, dust (and anything unknown) | the garnish thrown hard, a puff of glass air | the garnish settling |
| air | wind | a fat glass ring across the throw, slivers of air flung through it | slivers drifting |
| light | lantern, moon | a warm flare, a halo ring, motes that rise and hang | motes rising for 2 to 3 s |
| arc | arcs | forked arcs leaping off the head, every other one earthing itself | small arcs still crawling to the ground |
| water | drops, spray, coral | real drops thrown, a crown where they land | wet ground |
| ice | frost | clear chunks thrown, frost on the ground | frost, cold motes sinking |

Every tier also throws the blade's own M1 garnish (`BladeKit.shed`: bamboo slivers, slivers of air, lantern motes,
sparks) off the band and the arc, so a blade's skill sheds what its regular hits shed.

## 2. The tiers at a glance

| | Common (bamboo_spear) | Uncommon (glaive) | Rare (lighthouse_halberd, storm_pike) | Legendary (none yet) |
| --- | --- | --- | --- | --- |
| Band (head's path) | 0.5 thick, hangs 0.24 s | 0.65, 0.32 s | 0.85, 0.42 s | 1.15, 0.55 s |
| Reach arc radius (Z) | to 9.6 (19 across) | to 12 (24) | to 13.2 (26) | to 15 (30), echoes to 19.4 |
| Crown radius (X) | 5 (10 across), 5 needles | 6.5 (13), 7 | 8.5 (17), 9 | 11 (22), 11, second crown to 16 |
| Ground shock ring (X) | r 5 | r 7 | r 9 | r 13 |
| Layers | band, arc, dust, garnish | + glass crescent of pushed air, ground mark, gleam, cracks (X) | + element burst and what it leaves, head glow in the wind-up, crater (X) | + body charge, white-hot heart, echo arcs / echo cuts, shock ring, rocks along the cut, delayed burst (X) |
| Punch | light | skill | heavy (+ light on the take-off) | heavy then skill (Z); finisher then heavy (X) |
| Aftermath | 0.5 s | about 1 s | 2 to 2.4 s | 2.8 to 3.2 s |

## 3. Z: Sweeping Arc (cone, 180 degrees, range 12, hit at 0.30, skill knockback)

Clips: `Pole_Z_SweepingArc` (Common, Uncommon; Swing 0.237 to 0.356) and `Pole_Z_SweepingArc_D` (Rare and up; Swing
0.225 to 0.372, low stance held 0.36 to 0.66). One flat sweep right to left; on the hit the head is dead ahead.

- **Anticipation (0.00 to Swing).** A point of light swells on the pole's head, riding it (to 0.9 / 1.2 / 1.7 / 2.4
  studs). Uncommon and up: the garnish is drawn in to the head from 2.4 to 4.2 studs. Rare and up: a soft glow round
  the head, the head's half of the pole lights (storm pike: small arcs snap to the head). Legendary: the body charges
  (`ArtKit.charge`) and the reach is marked on the ground as a thin arc growing out to the range.
- **Release (Swing to SwingEnd, the hit at 0.30).** The band follows the head through the sweep, shedding garnish;
  the pole's own trail (`FX.bladeTrail`, run out to the real head) flashes under it. On 0.30 the reach arc is thrown
  from the head's real radius (about 7) out to its tier's radius over 0.30 / 0.38 / 0.48 / 0.62 s. Uncommon and up: a
  glass crescent of pushed air a beat behind it (0.05), reaching further. Legendary: the arc's body is white-hot for
  0.07 s, two echo arcs follow at 0.08 and 0.16 (each 2.2 further out and 0.5 higher), and a glass shock ring races
  out along the ground to r 17.
- **Impact (0.30 to 0.42).** Along the arc, the right end first: dust off the ground under it and the garnish thrown
  outward at 5 / 6 / 7 / 9 points; a flash on the head (2.4 to 5 studs; Rare and up the element's burst on the head,
  then at the right end at +0.05 and the left end at +0.10). Legendary: rocks of the ground's own stone thrown up
  along the cut and a wave of dust rolling out to the range.
- **Aftermath.** Common: dust and slivers settle (0.5 s). Uncommon: the arc scored on the ground fades over 1.1 s,
  and a gleam runs up the pole (0.42 to 0.58). Rare: the element stays along the arc for 2 s (lantern motes rising;
  arcs crawling to the ground), the score 2 s, the gleam at 0.46 during the held stance. Legendary: 2.8 s, the score
  glows and cools.

### Sound beats: Sweeping Arc (times from the cast)

| Beat | Time | Tiers | What happens |
| --- | --- | --- | --- |
| gather | 0.00 to 0.22 | all (2+: garnish drawn in; 3+: element hum; 4: charge) | light swells on the head; a quiet rising cast layer |
| swing | 0.225 (D) / 0.237 | all | the band starts: the long whoosh of a pole (its peak belongs on 0.30) |
| release (Hit) | 0.30 | all | the reach arc is thrown: the air transient; tier 3+ the element's burst (lantern flare / arc crack) |
| ends | 0.35, 0.40 | 3, 4 | the element bursts at the right end, then the left |
| pushed air | 0.35 | 2+ | the glass crescent follows (a soft second whoosh, low) |
| echo 1, echo 2 | 0.38, 0.46 | 4 | two echo arcs (two lighter cuts, each a step higher in pitch); a second screen punch at 0.46 |
| ground | 0.31 to 0.42 | all (4: rocks) | dust and garnish along the arc, right to left |
| gleam | 0.42 / 0.46 to 0.60 / 0.68 | 2+ | a gleam runs up the pole and winks on the head (a small bright ring) |
| tail | 0.5 to 2.8 | 3, 4 | the element lingers (motes: soft shimmer; arcs: crackle), fading |

## 4. X: Vault Strike (mobility: a 14-stud leap from 0.30 to 0.55, 1 hit, a launcher)

Clips: `Pole_X_VaultStrike` (Land 0.62; the pole comes down ahead and right) and `Pole_X_VaultStrike_D` (Rare and up:
Land 0.60; the halberd slammed down dead ahead, held to 0.90). The impact is drawn where the pole's far end really
lands (the ground under the head on `Land`).

- **Anticipation (0.00 to 0.30).** The light swells on the head as for the sweep. At 0.135 the pole's low end bites
  the ground: dust, a small ring (r 2 / 2.6 / 3.4 / 4.6) and the garnish thrown up. Legendary: the body charges.
- **Take-off (0.30).** A ring on the ground under the feet (r 4 / 5 / 6.5 / 8.5) and dust kicked back; Rare and up
  rocks kicked back and a light punch.
- **The leap and the fall (0.32 to Land).** The band rides the pole's head the whole way over (a tall arc, seen face
  on from behind), shedding garnish; Uncommon and up with its plate. Rare and up the element streams off the head
  (motes / small arcs). The pole's trail flashes through the clip's Swing window.
- **The slam (Land: 0.62 / 0.60).** At the far end: the flash (2.6 to 5 studs; Rare and up `ArtKit.flare` 4.6 / 6.6);
  **the crown** bursting up across the view to its tier's radius (a bright edge on a body of the blade's light, with
  5 / 7 / 9 / 11 needles of light fanned up and out in the same upright plane: its points); the shock ring along the ground; a ring that climbs 5 to 9.5 studs (the launch); a wave of dust, rocks of the
  ground's own stone thrown up (5 / 8 / 12 / 18), the garnish. Uncommon and up: cracks run on ahead along the pole's
  line (2 / 3 / 5 of them, 5 / 8 / 12 long) with rocks popping along them, and a crack mark. Rare and up: the element
  bursts upward and a crater (r 3.4 / 5) with rocks pushed up round it.
- **Legendary only.** Echo cuts: the fall drawn twice more, 2.6 studs to either side, at +0.07 and +0.14, each with
  its own ring and dust; the cracks glow and cool; at +0.20 **the delayed burst**: a flare, a second crown out to
  16, more rocks and a heavy punch.
- **Aftermath.** Common: dust and rocks settle (0.5 s). Uncommon: cracks 1 s, a gleam up the pole at Land + 0.1.
  Rare: the crater 2.4 s, the element round the impact 2.2 s. Legendary: glowing cracks 2.8 s, crater 3.2 s.

### Sound beats: Vault Strike (times from the cast; Land = 0.62 plain, 0.60 dramatic)

| Beat | Time | Tiers | What happens |
| --- | --- | --- | --- |
| gather | 0.00 to 0.30 | all | light swells on the head (4: body charge, a riser) |
| plant | 0.135 | all | the pole's end bites the ground: a wooden knock and grit |
| take-off (DashStart) | 0.30 | all | the leap: a push off the ground, cloth and air; a ring on the ground (3+: rocks) |
| fall (Swing) | 0.53 (D 0.48) | all | the pole comes over: the whoosh, peaking on Land |
| slam (Land) | 0.62 / 0.60 | all | the impact at the far end: the ground hit (wood or steel on stone), the crown; tier 3+ the element's burst; tier 4 one deep boom |
| cracks | Land + 0.05 | 2+ | cracks run on ahead, rocks pop (a short stone crackle) |
| echo 1, echo 2 | Land + 0.07, + 0.14 | 4 | two echo cuts land either side (two lighter impacts) |
| delayed burst | Land + 0.20 | 4 | the ground lets go: a second, wider blast and rocks |
| gleam | Land + 0.10 to + 0.30 | 2+ | a gleam runs up the pole and winks |
| tail | Land + 0.3 to + 3 | all (3+: element) | rocks clatter and settle; motes shimmer / arcs crackle |

## 5. The hit on the victim (`hit`)

The module remembers which move each fighter last cast, so the victim's screen (which gets no spec) draws the right
one. **Sweeping Arc:** a flat line of white light through the body, across the attacker's line (6 to 13 studs wide, in
a wider sheath), a small crescent carrying on through, the garnish thrown the way the pole went. **Vault Strike:** 2 to
4 rings climbing the body from the feet (the launch) and the garnish thrown up. Rare and up: the element's burst on
the body and 0.6 to 1 s of it clinging (motes rising off them / arcs crawling over them). Legendary: a flare and a fat
ring. Sound: the contact lands on `Hit` (0.30) for the sweep and on `Land` for the vault.

## 6. Budgets

Every count goes through `ArtKit.n` (distance and quality); the garnish, motes, crack rocks and trails are `minor`.
The band lays 2 meshes a step (3 with the plate) and steps are at least 0.6 studs, so a whole sweep is about 60 to 90
short-lived meshes at any frame rate; the reach arc is 2 to 7 crescents. Lights: only `ArtKit.flare`'s (Rare and up,
1 to 3 a move). Far casts skip their work (`ArtKit.seen`).

## 7. Lessons from the Studio rounds (2026-11-10)

- **A crescent that starts white stays white.** `FX.mesh` blends the colour over the whole life, so a white arc read
  as white for most of it. The arcs start at the blade's colour lifted 40% toward white, and a separate 0.06 s white
  crescent gives the white-hot frame.
- **The kit's crescents are wide bands** (a quarter of their radius), and a torus scaled past a few studs is a washer
  (the fat one is 30% of its diameter wide). Ground rings use the thin torus, a little see-through; the ground mark is
  pale (transparency 0.6) or it reads as a second shadow.
- **A glass arch inside the crown and `ArtKit.flare`'s glow ball read as a dome** from behind. The glass arch went,
  the flare is 0.2 s, and the needles make it a crown.
- **Dust sheets pile up.** `ArtKit.groundWave` lays about 50 sheets at radius 12; a Legendary's first pass buried the
  fighter for over a second. The waves are 4 to 7 studs at 0.6 to 0.8 scale now.
- **The band's plates** (the see-through fill back toward the hands) covered the fighter at transparency 0.62 in the
  dramatic clip, where the pole sweeps low round the body; they are 0.8 and shorter-lived.
- **The review camera must follow the root** for the vault (the game's does): from a fixed camera the slam is 25 studs
  away and everything about it looked too small.
