# Gust: the wind, made visible (the starters' overhaul, 2026-12-04)

Module: `src/client/Arts/Gust.luau` (shared plumbing: `src/client/ArtTools.luau`). Brief:
`docs/ARTS_OVERHAUL.md`. Moves and numbers: `config/economy.json` `powers.gust`, unchanged. The old look was
PowerFX's `gust` (2026-11-04: painted wind strips and puffs, a plain glass cylinder for the tornado); it still stands
in PowerFX as the fallback and is no longer reached.

## 1. Concept

**Gust is clear moving air, seen the way real air is seen: by what it bends and what it carries.** Not cloud or
rain (Cloud), not a storm of water (Tempest), not lightning, not rings of sound. Motion: **draw in, release, spin,
scatter, settle**.

| Name | Colour | Used for |
| --- | --- | --- |
| WHITE | `#FFFFFF` | wind lines, the thinnest ribbons |
| PALE | `#E4FBF4` | rings on the hard beats |
| MINT | `#9FEAD6` | the Art's colour: ribbons, the body charge |
| TEAL | `#3FB7A6` | the glass's tint, dark enough to read against a bright sky |
| STORM | `RGB(96, 150, 150)` | the tornado's wall |
| DUSTY / ROCK | greys | what the wind carries |

**What it is built from**

- **Air**: tinted Glass volumes that bend the world behind them (gusts, pressure fronts, the funnel's walls).
- **Lines**: thin white streaks racing with the wind; ribbons (`ak_helix`) wound round anything that spins, kept
  see-through (opaque, they read as white springs).
- **Carried**: leaves, dust and grit swept up, whirled and let go; rock and crust torn up by the tornado.
- **Rings**: pale, and Neon only up to 8 studs across; wider ones are Glass.

## 2. The moves

| Key | Move | Wind-up | Release | Aftermath |
| --- | --- | --- | --- | --- |
| M1 | the air chain | wind curls round the hand | a pressure pop and wind lines per strike, the finisher a small whirl | leaves |
| Z | Air Palm | wind winds down the arm into the palm | a cone of bent air down the line, rings racing through it; at the far end the air bursts and a whirl stands up | dust settling |
| X | Gust Shot | a ball of spinning wind between the hands | `flies.gust_shot`: a spinning lens of air with a ribbon tail, a burst that throws leaves and grit | a ring of dust |
| C | Air Shield | | a ball of spinning wind closes round the caster: glass walls, rings turning on three axes, ribbons climbing | it bursts outward when it ends |
| V | Tornado | air is drawn in to the caster | a funnel 66 studs tall and 36 across at the top walks the line, a dust body inside it, debris orbiting on two rings | it lifts off, thins and lets everything fall |
| F | Updraft | | a column of rising wind throws the caster up, rings and lines climbing with them | gusts puff under them while they glide |

Hits: the air bursts on the body, leaves and dust are whirled off it; heavy hits stand a whirl up under the victim.

## 3. Clips

New Surge takes (2026-12-04): `Gust_Z_AirPalm` and `Air_M1_2`, `Air_M1_3`, `Air_M1_4`, each with its `_U` walking
copy. `Air_M1_1`, `Gust_X_GustShot`, `Gust_C_AirShield`, `Gust_V_Tornado` and `Gust_F_Updraft` keep their clips (the
new takes of those barely moved).

## 4. Sounds

15 ElevenLabs takes (slots `gust.*`): the punch set (`m1.swish`, `m1.trail`, `m1.hit`, `m1.fin`), `suck`, `blast`,
`pop`, `shot`, `flight` (loop), `swirl` (loop), `howl`, `tornado`, `storm` (loop), `fade`, `lift`. Recipes:
`audio/pass/arts/gust.py`.

## 5. What review changed

- White spring ribbons: thinner and 60% see-through.
- The shield read as a soap bubble: its ball went to 86% see-through Glass with Glass rings, and still read as a
  bubble. **Fixed in Elementborn, 2026-12-10:** the wall is now four white ribbons wound round the caster at two
  radii, turning against each other, with thin white hoops wobbling on three axes; the ball is a faint matte tint
  (93% see-through, no Glass); its opening and closing bursts leave out the glass front and the rolling glass gusts
  (`pop(..., true)`) and throw twice the wind lines instead.
- The tornado had no body: a dust column and orbiting debris were added inside the funnel.
- Seen live, a low grey dust haze lay wide over the ground under the tornado. **Fixed in Elementborn, 2026-12-10:**
  the opening dust wave went from 20 studs to 9, the skirt's dust is thrown up close to the foot (2.5 to 5 studs out,
  1.5 to 5 up, smaller) instead of out along the ground, and the dust that falls at the end is rarer and higher.

Not checked: the sounds by ear, the look on a low-end phone, hits on a real boss.
