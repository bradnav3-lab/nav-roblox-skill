# Flame: clean, hungry fire (the starters' overhaul, 2026-12-04)

Module: `src/client/Arts/Flame.luau` (shared plumbing: `src/client/ArtTools.luau`). Brief:
`docs/ARTS_OVERHAUL.md`. Moves and numbers: `config/economy.json` `powers.flame`, unchanged (the user, 2026-12-03:
"same moves and damage"). The old look was PowerFX's `flame` (2026-11-04: painted strips, sprite bursts and a sigil,
over in under a second); it still stands in PowerFX as the fallback and is no longer reached.

## 1. Concept

**Flame is fire and nothing else.** It catches, licks upward, roars and leaves the ground burning. No rock (Lava,
Meteor), no spectral colour (Ghostfire), no wings (Phoenix), no smoke-first look (Smoke): soot comes only after the
fire. Motion: **catch, roar, lick upward, burn down**. White-hot for a frame or two, then yellow and orange.

| Name | Hex | Used for |
| --- | --- | --- |
| WHITE_HOT | `#FFF7DC` | a flash's first frames, the heart of a tongue |
| YELLOW | `#FFD53D` | the hot inner layer |
| ORANGE | `#FF7B14` | the body of every flame |
| RED | `#E5360F` | the outer layer, one tongue in three |
| DEEP | `#7C1708` | the dark red a flame dies through |
| SOOT / ASH / CHAR | greys | smoke after the fire, burnt rock, the scorch |

**What it is built from**

- **Tongues**: the Art kit's flame meshes (`ak_flame_a/b/c`) in Neon, up to three deep (red body, orange middle,
  white-yellow heart), that leap off their base, stretch, thin and die. Everything is made of these.
- **Bodies**: VolumeFX fire for the mass of a blast, a jet or the column. They always shrink as they fade (a big
  see-through Neon body that holds its size reads as a balloon).
- **The ground**: scorched black, small fires left burning for seconds, glowing cracks under the pillar.
- **Rings of fire**: one thin band, with a Glass twin; past 8 studs it runs at low opacity (a wide Neon torus reads
  as a band painted on the ground).

## 2. The moves

| Key | Move | Wind-up | Release | Aftermath |
| --- | --- | --- | --- | --- |
| M1 | the fire chain | the fist catches | a short arc of flame per punch, the finisher a burst | embers |
| Z | Fire Fist | flame winds up the right arm | a roaring lance down the line from the hand on the hit, a tall crown of fire at its far end (the piece that is seen from behind) | the line left burning |
| X | Fireball | a ball of fire spun up between the hands | `flies.fireball`: a shrinking-tailed ball, explosion with a crown, ember arcs | scorch and small fires |
| C | Flame Ring | fire drawn in round the feet | a wall of flame out to the radius, kept man-high (it is centred on the camera); the second pulse throws the outer ring up tall | a ring left burning |
| V | Inferno Pillar | both hands burn; at the target the ground cracks and glows, flames ring it and close in, three spurts | the pillar: three tiers of great tongues 56 studs tall, fire racing up inside, rings climbing, a cap rolling out at the top; every pulse blows the foot out again | the column goes to smoke, a glowing crater, the ground burns for 5 s |
| F | Flame Jet | | fire blasts back off hands and feet for the dash | a burning line, a burst on landing |

Hits: the fire bursts on the body and catches (flames lick up off it, embers, soot); heavy hits leave the ground
under the victim burning.

## 3. Clips

New Surge takes (2026-12-04): `Flame_Z_FireFist` (now one committed punch, not two jabs: the effect and the sound
recipe were retimed to its single hit), `Flame_C_FlameRing`, `Flame_V_InfernoPillar`, each with its `_U` walking
copy. `Flame_X_Fireball`, `Flame_F_FlameJet` and `Fire_M1_1..4` keep their clips: the new takes of those came back
near-still, or would have meant re-cutting a tuned punch chain blind.

## 4. Sounds

16 ElevenLabs takes (`audio/eleven/manifest.json`, slots `flame.*`): the punch set (`m1.swish`, `m1.flutter`,
`m1.hit`, `m1.fin`), `ignite`, `blast`, `draw`, `throw`, `flight` (loop), `explode`, `wall`, `jet`, `charge`,
`erupt`, `roar` (loop), `burn`. Recipes: `audio/pass/arts/flame.py`.

## 5. What review changed

- The outer red layers looked like cellophane: fewer, darker, one tongue in three.
- Painted-looking ground rings and white flare balls were cut down to one thin band and a short flash.
- Fire Fist could not be read from behind: the tall crown at the far end was added.
- In the live game (not the review stage) the pillar's ash ground wave reached the caster and stood as a brown wall
  in front of the camera: it now stays inside the blast.

Not checked: the sounds by ear, the look on a low-end phone, hits on a real boss.
