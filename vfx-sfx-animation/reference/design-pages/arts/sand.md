# Sand: the desert as a weapon, rebuilt (2026-12-04)

Module: `src/client/Arts/Sand.luau` (shared plumbing: `src/client/ArtTools.luau`). Brief:
`docs/ARTS_OVERHAUL.md`. Element earth, Phase Art (hits pass through the user while they have Chi: the server's
`phase` effect, still drawn by `effect`). Moves and numbers: `config/economy.json` `powers.sand`, unchanged.

This page replaces the first overhaul's (2026-11-10). That page and its module are kept in
`archive/old_art_effects/` (`sand_2026-11-10.md`, `Sand_2026-11-10.luau`). The user, 2026-12-03: *"also do sand
aswell that one is lacking and not that good"*; asked what was lacking: effects weak or small, sounds, animations,
all of it. In the game the old module read as soft brown smudges, its shapes lost in haze.

## 1. Concept

**Sand, drawn hard and sunlit.** It is heavy, bright and solid: thrown in lumps that arc and land, rolling in thick
round billows with gold tops and umber undersides, piling into dunes, the sun glinting off it. It never burns and
never comes from the sky. Motion: **lash, roar, pour, pile, settle**.

| Name | Hex | Used for |
| --- | --- | --- |
| SUN | `#FFF2C4` | a glint |
| GOLD | `#F4C768` | sunlit sand, the top of a billow |
| OCHRE | `#D69A3E` | the body |
| SIENNA | `#A8642C` | the shaded side |
| UMBER | `#6A4222` | the underside |
| DUST | `RGB(232, 196, 136)` | the little warm dust there is |

**What it is built from**

- **Lumps**: opaque Sand-material bodies, thrown, poured and whipped; they fall under gravity.
- **Billows**: the kit's cumulus (`ak_cloud`) in opaque Sand material: the body of a blast, the storm's wall.
- **Dunes**: mounds (`ak_mound`) heaved up and left for seconds.
- **Glints**: tiny pale-gold sparks, a thin gold ring on the hard beats.
- **No wide ground waves** and very little soft dust: the old module drowned in both.

## 2. The moves

| Key | Move | Wind-up | Release | Aftermath |
| --- | --- | --- | --- | --- |
| M1 | the earth chain | sand clings to the fist | a fan of thrown sand per punch, the finisher a burst | grains |
| Z | Sand Whip | a whip of sand drawn up the left arm | lashed left to right across the whole front, sand bursting out of the ground along the arc, then over the head and down | a dune where it lands |
| X | Sandblast | both hands gather | a roaring cone: lumps and gold lines down it, billows rolling out along it, a wall of sand rearing at its far end; the second hit drives it again | dunes left in a fan |
| C | Quicksand Pit | | at the aimed spot a whirlpool of sand: rippled rings turning, a dark eye, sand spiralling in, dunes round the rim; it gulps on every hit | it settles flat |
| V | Desert Storm | dunes rise round the caster, sand is pulled up | a storm wall 46 studs wide and 40 tall marches the line, three billows a tick, dunes rolling under it | sand rains down for 3 s, dunes left along the line |
| F | Burrow Dash | the caster dives and is gone | a ridge of sand races along the ground | they burst out at the end |

Hits: sand bursts on the body and clings (a gold coat that fades, sand pouring off); heavy hits blow sand up out of
the ground under the victim.

## 3. Clips

New Surge takes (2026-12-04): `Sand_Z_SandWhip`, `Sand_X_Sandblast`, `Sand_C_QuicksandPit`, each with its `_U`
walking copy. `Sand_V_DesertStorm`, `Sand_F_BurrowDash` and the earth punch chain keep their clips.

## 4. Sounds

13 ElevenLabs takes (slots `sand.*`): the punch set (`m1.swish`, `m1.tail`, `m1.hit`, `m1.fin`), `whip`, `blast`,
`pit`, `slide`, `storm.charge`, `storm.wall`, `storm.loop` (loop), `settle`, `pebbles`. Recipes:
`audio/pass/arts/sand.py`.

## 5. What review changed

- The storm was too brown and dusty: billows went gold-topped, the dust was cut.
- In the live game the storm's dust wave was 24 studs wide: now 12.
- Seen live, the billows are solid and read as sand; a few looked like loaves. **Fixed in Elementborn, 2026-12-10:**
  a billow is now a heap, not one cloud: a body with two or three smaller lobes bulging out of it, each turned any
  way up and tumbling as it rolls, the top ones gold and the low ones in shade (`lobe`, `billow`).

Not checked: the sounds by ear, the look on a low-end phone, hits on a real boss.
