# Bow: the class's shots and moves (styles and ranged overhaul, 2026-11-11)

Owner: the Bow session. Code: `src/client/Ranged/Bow.luau` (a `RangedRegistry.RangedModule`: `cast`, `flight`, `hit`,
drawn with `ArtKit`, `RangedKit`, `FX`, `VolumeFX`, `WaterFX`). Brief: `docs/STYLES_RANGED_OVERHAUL.md`. Weapons:
hunting_bow (Uncommon, tier 2, shot `arrow`, garnish `fletch`, green and tan). Tiers 1 and 3 to 5 are built for bows
added later (checked in the review harness by forcing the tier: section 5). Look and sound only: no frame data,
damage or range changed.

## 1. What a bow draws

Everything is a real arrow or what the string does to the air. Nothing is borrowed from an Art, a blade or another
ranged class.

- **The arrow** (`arrow`): a wooden shaft, a steel head (`ak_spike`) and three fletchings (`ak_feather`) in the
  look's colours, 4.2 studs long at tier 2 (a Charged Shot's 6.4, its head white-hot in a glow), stouter than a real
  arrow so it reads from behind. In flight it turns on its line with a streak in the look's colour round a white
  core behind it, grown in over the first 0.14 s (at full length from the string it ran back through the archer).
- **The draw** (`draw`): the string really pulled from the bow's two tips back to the drawing hand, and the arrow
  nocked on it from the hand to the grip, both following the hands every frame until the release.
- **The loose** (`loose`): the string snapping straight (with its blur to either side), a glass ring of air and a
  thin bright ring thrown off the bow across the aim, a lance of air out to where the server starts the flight, and
  feather barbs off the string.
- **Left where it lands** (`stick`): the arrow stuck in, head buried, quivering to a stop over 0.7 s, then fading.
  In the world it sticks in what it flew into (or noses down into the ground a little ahead when the shot ends in the
  air; over nothing it flies on and shrinks away), with a puff of the ground's dust and chips of it. In a body it
  rides with the body (at most four at once); the flight's end and the hit arrive as two messages in either order
  and are matched within 0.35 s.
- **Garnish:** feather barbs (`barbs`), and from Uncommon up a whirl of them round the shot's line (`whirl`).
- **The element** (Rare and up; `KIND` from `look.garnish`, default air): bursts on the release and the landing and
  stays 1.5 to 2.8 s. air (fletch, wind, wood): a second clear pressure ring and a whirl of barbs; fire (iron, ember,
  flame, firework): fire puffs and smoke; frost: clear chunks and mist; arc: forked arcs; light (lantern, moon,
  ring): motes that rise and hang.

| | Common | Uncommon (hunting_bow) | Rare | Legendary and up |
| --- | --- | --- | --- | --- |
| Arrow, regular / charged | 3.8 / 5.6 | 4.2 / 6.4 | 4.8 / 7.4 | 5.4 / 8.6 |
| Loose ring (regular shot) | r 2.2 | r 2.8 | r 3.4 | r 4.2 |
| Pressure cone (Z), long x wide | 8 x 4, 2 rings | 11 x 5.5, 3 rings | 14 x 7, 4 | 19 x 9.5, 5 |
| Rain, arrows a wave (5 waves) | 5 | 7 | 9 | 12 |
| Layers | arrow, loose, dust, barbs | + whirl of barbs, ground mark | + element burst that stays, body charge | + bigger everything, bloom, a fat ring on hits |
| Punch (Z release) | light | skill | heavy | heavy |
| Arrows stay | 1.1 s | 1.5 to 1.8 s | 1.9 to 2.4 s | 2.4 to 3 s |

## 2. The moves

**Regular shot** (`m1`; release 0.167, next shot 0.6; clip `Bow_M1`). The string and nocked arrow through the draw;
on the release the loose and a light punch. The arrow flies 180 studs a second. On a body: a small white flash, a
ring of air across the arrow's line (r 2.8), splinters of light out the far side, barbs, and the
arrow left in them.

**Z Charged Shot** (`charged_shot`; aimed while held, release 0.30, done 0.733; clip `Bow_Z_ChargedShot`).
Anticipation: the string thickens and whitens, the head's glow swells past the grip, the air and barbs are drawn in
to it and a ring on the ground closes in under the stance. Release: a white-hot flare, the pressure cone (a glass
funnel 11 long, 5.5 wide, a brighter one inside it), three shock rings standing across the line, two low puffs of
dust down the line and the scuff it leaves (a ring of dust round the archer hid the move from the camera behind), a
whirl of barbs, a skill punch. The arrow (`flight`) sheds a pressure
ring and barbs every 11 studs and flies on through whoever it hits: on each body a lance of light out the far side,
a ring going in and a wider glass ring coming out. Aftermath: barbs drifting down along the line for about 0.8 s,
the big arrow stuck where the shot ends.

**X Arrow Rain** (`arrow_rain`; release 0.30, 12-stud circle at the aim, hits on 0.70, 0.90, 1.10, 1.30, 1.50; clip
`Bow_X_ArrowRain`). Not a projectile: `cast` draws all of it. Three arrows fanned on the string, the circle marked
on the ground; on the release the fan (6 arrows) leaves up and forward into the sky. `spec.delay` before each pulse
a wave of 7 arrows leaves the sky over the archer's side of the circle and lands exactly on the pulse, spread over
the whole circle, each left stuck in the ground and quivering (none on water, none where there is no ground). Each
wave: a ring of air over the ground, dust and chips, barbs; a skill punch on the first and last, light between. On a
body: an arrow driven down into it and a ring under its feet. Aftermath: 35 arrows standing 1.8 to 2.3 s, the last
dust rolling out.

## 3. Clips (`art/anim/c_ranged_bow.py`)

Surge takes cut with `lib.baked`. Surge stands an archer side-on with the bow arm out to the body's left, so
`bowed()` writes a copy of each take (`<take>_bw`) turned about the root until the take's own arrow line points
ahead (12 degrees short of it, so the bow shows beside the head from the camera behind), with the left wrist turned
so the bow stands upright facing the aim (the model holds nothing). Run the file before `build.py`.

| Clip | Take | Id | Walking copy |
| --- | --- | --- | --- |
| `Bow_M1` | Gen_BowM1_2 | <id> | `Bow_M1_U` <id> |
| `Bow_Z_ChargedShot` | Gen_BowR_2 | <id> | `Bow_Z_ChargedShot_U` <id> |
| `Bow_X_ArrowRain` | Gen_BowX2_1 | <id> | `Bow_X_ArrowRain_U` <id> |

Markers: `Release` on the hit frame of each (the sound recipes time on it), `Recoil` 0.37 on Z, `Land` 0.70 on X.
A held-aim move plays no clip while its key is held (the game casts on the release of the key), so the Charged
Shot's clip opens at full draw and spends its 0.3 s leaning into it; the kick and the body letting go come after.

## 4. Sounds (`audio/pass/arts/ranged_bow.py`, the Bow tab on `/eb sounds`)

All from the licensed library's own bow and arrow recordings. Slots: `bw.creak` (the stave under the draw),
`bw.loose` (the arrow leaving: a snap, then the whoosh away), `bw.hiss` (an arrow passing), `bw.thunk` (an arrow
going in), `bw.fly` (the hiss looped on the arrow in flight). Recipes: `hunting_bow.m1.1`, `charged_shot`,
`arrow_rain`, with parts `cast`, `travel`, `shot` (the landing) and `hit`; the rain's five waves are in its `cast`
(a hiss peaking just before each pulse, two thunks on it). No boom, no riser and no element layers: no bow above
Uncommon exists.

## 5. What was looked at (Studio, 2026-11-11 and 12, three rounds)

- The real game: all three moves on Legion soldiers (`/eb foe`), the arena's dummies and the endless dummy; hits
  landed and drew (the ring, the splinters, barbs), arrows were left in the endless dummy's body and in the ground,
  the rain fell in the circle and stood in it. No `[Ranged]` warning or script error in three sessions.
- Slow-motion sheets from the game camera and from the side (`art/vfx/review.py` driven for the bow): every move at
  tier 2, the Charged Shot and Arrow Rain at tier 4 with a fire garnish, the regular shot at tiers 1, 3 (frost) and
  5, the Charged Shot at tier 1.
- Not seen: another player's shot (the opacity setting), a phone, a bow on an NPC, the walking copies, water under
  the rain, the arc and light elements. One real-time capture caught a regular shot's first frame without its shaft
  and streak; a frame-by-frame read of the parts showed both there on that frame in three shots, and the slow-motion
  side view shows them, so it was not chased further.

## 6. Adding a bow

A row in `RangedLooks` (palette, `shot = "arrow"`, a garnish) and its config entry: the module, the clips and the
sounds are the class's. To look at a tier no bow has, force it in the review's own copy of the modules
(`RangedKit.tier`, the look's `garnish`) before the cast. A garnish that is not in `KIND` draws as air. A Rare or rarer bow wants its element's sound
layers written by role the way the thrown class's are.
