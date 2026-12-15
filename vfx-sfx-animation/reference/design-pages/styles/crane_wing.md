# Crane Wing (styles and ranged overhaul, 2026-11-12)

Owner: the CraneWing session. Code `src/client/Styles/CraneWing.luau` (`StylesRegistry.StyleModule`: `m1`, `cast`,
`hit`), remade clips `art/anim/c_style_crane_wing.py`, sounds `audio/pass/arts/style_crane_wing.py`. Brief:
`docs/STYLES_RANGED_OVERHAUL.md`. Drama tier 2 (Uncommon), look `StyleLooks.crane_wing` (white and sky blue, garnish
`feather`). Look and sound only: damage, range, cooldowns and frame data are untouched.

## Identity: a wing's edge and the down off it

Kicks and air combos, the lightest style. Four things, and nothing else:

- **The wing's edge.** A thin clean crescent (`ak_slash`) drawn round the hip the kick swings from, on the foot's
  real arc: a pale core, a sky-blue band outside it, a faint milky body outside that (white alone is lost on sand and
  on sky). It is tilted toward whoever is watching: a crescent lying in a kick's true plane is a thin line from the
  camera behind. It is pressed to 0.7 of its depth (at its own depth the band reads as a fat rainbow), opens by a
  third as it flies the way the strike goes, and ages toward the blue, never toward white.
- **The primaries.** Long pale feathers (`ak_feather`, white and blue by turns) fanned out behind the foot while it
  is moving fast, gone in 0.2 s.
- **The down.** Real feathers about 1.45 long (kit meshes, never sprites): they burst, lose their speed at once, rock from side
  to side as they sink, settle on the ground and lie there until they fade. One ticker drives all of them; at most
  70 x the quality setting, garnish refused past 60% of that.
- **What the ground keeps.** A thin soft ring (the `ring` decal, sky blue fading to pale) where a foot left the
  ground or a body was lifted off it, a thin flat ring of air (`ak_torus` pressed flat) off a contact, a breath of
  dust on dry ground.

No dust clouds, stones or pressure fronts (the Brawler's), nothing elemental, nothing of the Gust Art (no whirls, no
shields, no wind that blows). Only `ArtKit`, `StyleKit` and `FX` are shared.

## The moves (seconds from the cast; sizes in studs)

| Move | Clip | Beats | Size | Aftermath |
| --- | --- | --- | --- | --- |
| M1 1 front kick | `CraneWing_M1_1` (kept: the left foot from low on the left across to hip height on the right) | primaries behind the foot through the swing; on 0.167 the edge round the left hip, let go the way the foot went; 3 feathers of down | edge 5 opening to 7 across, about 0.6 wide; primaries 1.9 long | down settles, about 1.1 s |
| M1 2 roundhouse | `CraneWing_M1_2` (**cut again**: the right foot round through the right side and across to chest height on the left, sweeping through its last stud on the hit frame) | same, round the right hip | same | same |
| M1 3 snap kick | `CraneWing_M1_3` (kept: the left knee raised, a snap kick at chest height, held) | same, round the left hip | same | same |
| M1 4 spin kick (finisher) | `CraneWing_M1_4` (**cut again**: a jumping spin kick, the right foot crossing the middle above chest height on the hit frame, 0.233) | a bigger edge, a second fainter one crossing it 0.05 later, 6 feathers, a light screen punch; 0.73 the feet come down: a small ring on the ground | edges 6.5 opening to 9 across; primaries 2.4 | down about 1.4 s; ring 0.8 s |
| Z Crane Kick (launcher) | `CraneWing_Z_CraneKick` (kept: the right foot climbs from low on the right to head height on the left, hit 0.233) | 0.03 a ring drawn in under the lifted knee, down stirred off the ground; primaries through the climb; on 0.233 **a tall edge stood up across the view rises past the target** with an echo behind it, a thin ring off the foot, a soft ring left on the ground under the target; 0.28 to 0.38 the down lying about is pulled up after it in three breaths | edge 5.2 opening to 8.8 across, rising 5.5; ground ring to 8.4 across; 22 feathers | the down rocks back down and settles, about 1.5 s; ring 1.2 s |
| X Flying Kick (18-stud dash) | `CraneWing_X_FlyingKick` (**cut again**: a step and a leap, the right foot snapped out high on 0.30 and held out through the whole dash; no walking copy now) | 0.04 a ring drawn in under the crouch; on 0.30 the take-off: a soft ring, down thrown back; **0.30 to 0.55 a pair of wings of air carried on the root as it really travels**, reared up so the camera behind sees their upper side, opening from 1.6 to 5.2 a side and sweeping back less, leaving their own ghosts standing every 3.4 studs with down falling out of them; 0.55 the wings are let go and fold back; 0.72 a small ring where the feet land | wings 10.4 tip to tip at the end; take-off ring 8 across | down along 18 studs settles, about 1.5 s |
| C Feather Hop (14-stud hop, 2 hits; the biggest) | `CraneWing_C_FeatherHop` (**new take**: both arms spread like wings; a crouch, a hop with a left kick in the air (0.39), a light landing (0.55), a right snap kick (0.68)) | 0.04 a wide ring drawn in, down stirred; on 0.30 **the soft ring where it hops** (one on the ground, a thin ring of air lifting off it, 9 feathers thrown up); 0.30 to 0.55 **down falls out of the air along the whole path**; 0.39 the first big edge, leaning left, with its echo, stood up over the body's own line; 0.55 a landing ring; 0.68 the second big edge, leaning right, with the first's line thrown again faintly across it: **the pair cross where the hop ends** | edges 7.2 opening to 11 and 7.8 opening to 12 across, flying on 3.2; hop ring 11 across; about 45 feathers | the down takes about 1.7 s to settle; rings 1.5 s |

**On the body (`hit`):** a light sharp snap (a thin ring flicked open face-on, a white heart for 0.09 s), one short
edge flicked across the body leaning one way or the other (2.6 to 3.8 across), and 4 feathers knocked out round it
that drift and settle. The Crane Kick's edge rises under the body with a ring on the ground and down pulled up; the
Flying Kick is a wide flat burst (two rings pressed twice as wide as tall) with a pair of wings snapping open off
the contact; the Feather Hop is two edges crossing, 0.09 apart. The drawn body is found with `FX.partOf`.

Screen punch: light on the finisher, the take-offs and the hop's second kick; skill on the Crane Kick's release and
the hop's first kick.

## Clips

Phase 2a Surge takes. **Kept:** `CraneWing_M1_1`, `CraneWing_M1_3`, `CraneWing_Z_CraneKick`. **Remade**
(`c_style_crane_wing.py`; their old definitions are gone from `c_2a_npc.py`), same frame data and markers:

| Clip | Take | Why | Id |
| --- | --- | --- | --- |
| `CraneWing_M1_2` | `Gen_CwM2_6` (the same take) | the contact was anchored after the kick: the foot was on its way back on the hit frame | <id> (`_U` <id>) |
| `CraneWing_M1_4` | `Gen_CwM4_1` (the same take) | the spin kick swept through 0.1 s before the hit frame and the leg hung still on it | <id> |
| `CraneWing_X_FlyingKick` | `Gen_CwX2_3` (the same take) | the leg was pulled back through the dash; now it snaps out on the hit frame and is held out; an air clip (no walking copy) | <id> |
| `CraneWing_C_FeatherHop` | `Gen_CwC3_2` (new) | the old clip was one still pose: no hop, no kick; markers `Kick1`, `Land`, `Kick2` added | <id> |

A batch for M1 3 (`Gen_CwM3b`, a high crescent kick) was made and not used: every take's foot ended behind the
leaning head.

## Sounds (`style_crane_wing.py`: 7 recipes, 6 slots of its own, 33 takes)

A body and a bird: `cw.whip` and `cw.sweep` (a leg through the air), `cw.snap` and `cw.crack` (a foot on a body,
lighter and higher than a punch), `cw.flap` (one soft beat) and `cw.flutter` (the down drifting). The landing is the
shared `land.thud`, quiet and pitched up. No riser; `boom.heavy`, quiet, only under the Crane Kick's and the Flying
Kick's contacts.

| Recipe | Cast | Hit |
| --- | --- | --- |
| `crane_wing.m1.1` to `.3` | the whip peaking on Hit, one soft flap under it; pitch 1.0, 1.07, 1.14 | the snap |
| `crane_wing.m1.4` | the sweep and a fuller flap on Hit; the landing at Hit + 0.5 | the crack, with a snap under it |
| `crane_kick` | a flutter through the wind-up; the sweep (pitched up) and a flap on Hit; the down fluttering from Hit + 0.3 for a second | the crack over the quiet boom |
| `flying_kick` | a flap on Hit (the wings open); the rush peaking at Hit + 0.1; the landing at Hit + 0.42; a flutter from Hit + 0.35 | the crack over the quiet boom |
| `feather_hop` | a flap on Hit (the hop); whips at Hit + 0.09 and Hit + 0.38; the landing at Hit + 0.25; the longest flutter, 1.6 s | a snap, then a crack 0.09 later |

## The three Studio rounds, and what is weak or unchecked

Looked at: every move from the game camera on the sand floor (`art/vfx/review.py crane_wing <move>`), the Crane
Kick and the first kick from the side as well, and each move thrown at a level 700 Legion Soldier in the arena
(`/eb foe cinder_soldier 1 <ahead> 0 700`). **Every move took health off the foe** (rounds 2 and 3: Z 4973 to 3683,
X to 3296, C to 3554, each regular kick 322); no `[Styles]` warning or script error in the console.

- Round 1: flat wings were two thin spikes from behind (now reared up 52 degrees); crescents at their own depth were
  fat white rainbows (pressed, thinner outer bands); the down was too small to see (half as big again); a dark ground
  ring read as a grey smudge (lighter); four concentric rings under the hop read as a target (two).
- Round 2: a fading white crescent swelled into a pale blob (edges age to blue); **the ground under a struck body was
  found on its shoulders** (the ray came down from above the head onto the bodies standing there, so rings and
  settled down hung at neck height): every ground lookup now starts a stud over the fighter's own ground.
- Round 3 confirmed those. Next to the bar: the Crane Kick (the foe lifted on a rising edge, the ring it leaves, the
  down drifting) and the Flying Kick (the wings) read at once; the hop reads as a hop with rings, down and two big
  edges.

Weak or unchecked:
- **The kicks themselves are mostly hidden behind the body from the camera behind** (they land in front of it, as the
  Phase 2a takes do): what reads is the edge and the primaries, not the leg. The first kick's edge is the smallest
  and palest thing in the style. A chain cut from takes prompted to land out past the body's side would fix it at the
  root.
- The hop's two edges cross as two arches leaning apart over the fighter, not as a clean X.
- The finisher's edges are fat when they are biggest (0.13 s after the hit).
- **The walking copies:** a kick chain thrown while walking plays the upper-body copy, so the legs walk and the kick
  is never thrown (the edge is still drawn, round the hip, along the aim). True of every kick style; needs a rule in
  `AnimController`, not here.
- `CraneWing_M1_4`'s uploaded clip was not seen in live play (the foe's hit broke the chain before the finisher in
  rounds 2 and 3); it was seen in the frame sheets, which play the built clip. The chain's 0.1 s swung-in blend was
  not judged by eye.
- The dashes' own pieces (the wings' ghosts, the down along the path) were seen only in one live capture each: the
  review stage does not move the root.
- White clothes hide white effects: the test avatar wears white, so the edges were judged by their blue.
- The library's wing recordings belong to the Phoenix Art: `cw.flap` and `cw.flutter` are light cloth and
  "flutter by" takes, not real wings. Nobody has listened: the owner picks A, B or C on `/eb sounds`.
- Seen by another player, on low graphics, on water and at night: unchecked.
