# Stone: bedrock, heaved up (the starters' overhaul, 2026-12-04)

Module: `src/client/Arts/Stone.luau` (shared plumbing: `src/client/ArtTools.luau`). Brief:
`docs/ARTS_OVERHAUL.md`. Moves and numbers: `config/economy.json` `powers.stone`, unchanged. The old look was
PowerFX's `stone` (2026-11-05, the earth lab: real rocks already, but a few small brown slabs, over in a second); it
still stands in PowerFX as the fallback and is no longer reached.

## 1. Concept

**Stone is grey granite that bursts up out of the ground in jagged spires, stands, and breaks back down into
rubble.** Nothing flows (Sand), falls from the sky or burns (Meteor), or is iron (Lodestone). Motion: **tremble,
burst up, stand, crumble**.

| Name | Colour | Used for |
| --- | --- | --- |
| GRANITE | `RGB(128, 126, 124)` | every spire and boulder |
| DARK | `RGB(78, 76, 80)` | shadowed faces, shards |
| PALE | `RGB(176, 170, 160)` | fresh-broken rock |
| EARTH | `RGB(112, 86, 62)` | the soil that comes up with it |
| DUST | `RGB(188, 174, 150)` | dust, the ultimate's world tint |
| JADE / VEIN | `#6FE39B` / `#D8FFE2` | the stone's vein: a blink in the cracks and one thin ring on the hard beats |

**Jade is a blink, never a light.** A jade world tint, and later a jade point light on each pillar, both turned the
granite itself green in the game. The tint is DUST and the pillars' light is a warm white.

**What it is built from**

- **Spires**: the kit's broken column (`pillar`) and sharp shards (`ak_spike`) in Slate, punched up at a lean, crust
  plates (`ak_crust`, `slab_a/b`) heaved up round the foot; they stand, then sink and shed their rock.
- **Rock**: real chunks that fly, clatter and lie there; great lumps thrown on arcs.
- **Soft**: dust only, low, short and thin.

## 2. The moves

| Key | Move | Wind-up | Release | Aftermath |
| --- | --- | --- | --- | --- |
| M1 | the earth chain | grit gathers on the fist | a rock-shod punch, shards off each hit, the finisher a spike | pebbles |
| Z | Rock Punch | stones fly into the fist and build a boulder on it | the punch fires the boulder down the line; spires burst up under it, each taller than the last | rubble, cracks |
| X | Boulder Toss | the boulder heaves up out of the ground and hangs | `flies.boulder_toss`: it tumbles, shedding grit, and shatters with a spike ring | lumps that lie there |
| C | Stone Wall | the stomp that calls it | `wall(part)`: the server's `EB_StoneWall` collider dressed in columns, crust and shards as it rises | it crumbles when it ends |
| V | Pillar Barrage | the ground trembles and cracks ahead | a pillar on every pulse, one after another down the line, each taller than the last (22 studs up to about 45), stepped left and right, a crown of shards round each | they stand, then sink and shed their rock |
| F | Rock Surf | | a slab carries the caster, ploughing: crust thrown up along both flanks | a torn furrow |

Hits: rock breaks on the body, dust bursts off it, the vein blinks; heavy hits drive a spike up under the victim.

## 3. Clips

New Surge takes (2026-12-04): `Stone_Z_RockPunch`, `Stone_V_PillarBarrage`, each with its `_U` walking copy.
`Stone_X_BoulderToss`, `Stone_C_StoneWall`, `Stone_F_RockSurf` and `Earth_M1_1..4` keep their clips.

## 4. Sounds

16 ElevenLabs takes (slots `stone.*`): the punch set (`m1.swish`, `m1.grit`, `m1.hit`, `m1.fin`), `crack`, `burst`,
`settle`, `rip`, `throw`, `smash`, `grind`, `slam`, `rumble`, `quake`, `rubble`, `slide` (loop). Recipes:
`audio/pass/arts/stone.py`.

## 5. What review changed

- White vein rings and a green world tint: now one thin jade ring and a DUST tint.
- Heavy dust hid the rock: cut to about 70%.
- In the live game the pillars were lit jade green by their own light (see above), and the ultimate's dust wave
  reached the caster: the light is warm white, the wave is 12 studs.

Not checked: the sounds by ear, the look on a low-end phone, hits on a real boss.
