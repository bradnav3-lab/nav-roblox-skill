# Tide: the open sea (the starters' overhaul, 2026-12-04)

Module: `src/client/Arts/Tide.luau` (shared plumbing: `src/client/ArtTools.luau`). Brief:
`docs/ARTS_OVERHAUL.md`. Moves and numbers: `config/economy.json` `powers.tide`, unchanged. The old look was
PowerFX's `tide` (2026-11-05, the water lab: real water already, but small, over in half a second, its Rogue Wave a
glass box); it still stands in PowerFX as the fallback and is no longer reached.

## 1. Concept

**Tide is the open sea, clean and bright.** It surges, curls, crashes and drains away. Not a storm (Tempest), not
the dark deep (Abyss), not a creature (River Serpent), not a bubble, not ice. Motion: **gather, surge, crash, rain
down, dry**. Nothing fades in the air: water falls and lands.

| Name | Hex | Used for |
| --- | --- | --- |
| FOAM | `#F4FCFF` | crests, crowns, the flash on a hard beat |
| AQUA | `#74E0F4` | the lit face of the water |
| SEA | `#1F97DC` | the body |
| DEEP | `#0D4FA0` | the shadowed core, the wave's foot |

**What it is built from**

- **Bodies**: WaterFX's bent glass tube: whips, streams, jets out of the ground, rings whirling round a point.
- **The wave**: WaterFX's sheet bent to a curling profile, a roll of white foam along its crest.
- **Splashes**: crowns (real meshes), real drops that arc and land (never more than 140 at once), the ground left
  dark and wet.
- **Light**: thin white-aqua rings and a white flash on the hard beats, the only things that glow.

## 2. The moves

| Key | Move | Wind-up | Release | Aftermath |
| --- | --- | --- | --- | --- |
| M1 | the water chain | water gathers on the hand | a short lash of water per punch, the finisher a crown | drops, wet ground |
| Z | Water Whip | the whip gathers up the arm | it lashes right to left across the whole front, comes back overhead and slams down at the end of its reach | a spout where it lands, wet ground |
| X | Tide Bolt | a ball of the sea between the hands, a ring whirling round it | `flies.tide_bolt`: two streams wound round each other in a double helix, a splash with a crown | rain, wet ground |
| C | Undertow | | the sea thrown out across the ground in long fingers, then hauled back in with everything in them | the water piles up in front of the caster and collapses |
| V | Rogue Wave | the sea draws back, jets stand up beside the caster | a curling wave 22 studs tall and 36 wide runs the line, a second wave behind it, and crashes at the end | rain for seconds, the whole line left wet |
| F | Surf | | a swell under the feet, a bow of spray off its front | a wake of two streams and wet ground |

Hits: the water bursts on the body in a crown facing the caster, the victim is soaked (water runs off them), the
ground under them is wet; heavy hits throw a jet up under them.

## 3. Clips

New Surge takes (2026-12-04): `Tide_Z_WaterWhip`, `Tide_V_RogueWave`, each with its `_U` walking copy.
`Tide_X_TideBolt`, `Tide_C_Undertow`, `Tide_F_Surf` and `Water_M1_1..4` keep their clips (the new takes were weaker
than what was there).

## 4. Sounds

17 ElevenLabs takes (slots `tide.*`): the punch set (`m1.swish`, `m1.drip`, `m1.hit`, `m1.fin`), `gather`, `whip`,
`jet`, `flow` (loop), `burst`, `pull`, `spout`, `fall`, `swell`, `wave`, `roll` (loop), `wash`, `ride` (loop).
Recipes: `audio/pass/arts/tide.py`.

## 5. What review changed

- Opaque white rings on the ground were dropped to thin, see-through ones.
- The bolt's trail was a string of balls: it became the two wound streams.
- Seen live from behind the caster, the jets beside the caster read as tubes with beads of water in them. **Fixed in
  Elementborn, 2026-12-10** (every jet, `spout`): the beads were the white highlight ribbon run up a standing tube,
  so a jet carries none; the column is now fat at the foot and thin at the head, a little slimmer, and its head
  throws drops and a boil of foam all the way up. Frozen on the stage the columns still taper like spikes; worth a
  look from the user in motion.

Not checked: the sounds by ear, the look on a low-end phone, hits on a real boss.
