# Sound and music: reference files

Roll Up Animals' sound set: what plays at each moment, the prompts that made it, and the takes themselves. It is the
default for a game like it; a reference from your user overrides it. The chapter is
[Sound and music](../../manual/19-sound-and-music.md); effect and move sounds for fights are in
[`../../../vfx-sfx-animation/SKILL.md`](../../../vfx-sfx-animation/SKILL.md).

| File | What it is |
|---|---|
| `manifest.example.json` | Roll Up Animals' whole list in the format `art/sound/game/level.py` reads: 114 effects and loops (and 6 listed but never made), each with what it is for, its prompt, the duration asked for, its pack, its level, its volume and what its one take cost; the 3 songs with their prompts; the licensed lobby song with its id taken out. `_fields` explains every field. Copy the entries a new game wants into its own `art/sound/game/manifest.json` |
| `takes/` | The 114 raw takes the example names (`<take or id>.mp3` or `.flac`), each under 200 KB, 4.9 MB in all |
| `settings-sound-desktop.jpg` | Settings > Sound at 1920 × 1080: Master 100 %, Music 70 %, then one slider per sound group (Rolling, Bullies, Cannon and chute, The pop ...), every one at 100 % |
| `settings-sound-phone.jpg` | the same at 844 × 390: the same rows, the sliders still wide enough for a thumb |

**Where the takes come from.** Every take in `takes/` was made with ElevenLabs for one of the reference games, by
their own account: Roll Up Animals' own effects (the `rolling`, `bullies`, `travel`, `pop`, `stings`, `alphas`,
`events`, `players` and `home` packs and the `roll` and `stampede_rumble` loops), Fight for Animals' egg-hatch takes
(the `scene` pack and `dice_ding`), Unbox An Animal's reveal takes (marked "prompt not kept" in the example), and Dive
Off Cliffs' cannon whoosh and wind (`fly_whoosh`, `fly_wind`). None is from a library, another person's game or a
licensed track. A new game may reuse one as a file (no credits) and uploads it again as its own; the songs (0.4 to
1.5 MB each) are not included, only their prompts.

The interface's ten finished sounds are not here: they ship ready to upload in `art/sound/ui/` (17 credits each when
Unbox An Animal made them, nothing to reuse).

## The sound set, by moment

Packs are joined into one file each and played as pieces (one upload a pack). The group is the Settings slider a
sound follows. `v` is the volume in the game.

| Moment | Sounds (v) | Pack, group |
|---|---|---|
| **Rolling the ball** | `roll` loop by speed (0.5); `pluck` on every stick, pitched up two semitones a stick by code (0.55); `squeak_1`..`squeak_4` by the animal's size (0.45 to 0.5); `prop_thud` for a prop (0.6); `slam` landing a hop (0.9); `fever` FEVER starts (0.9); `size_up` the ball grows (0.85); `full` BALL FULL (0.85) | rolling, Rolling |
| **Bullies** | `stomp` before a shove (0.75), `shove` (0.7), `flee` from a bigger ball (0.6) | bullies, Bullies |
| **Cannon and chute** | `cannon_load` stepping in (0.6), `cannon_strain` the cannon swells, played backwards (0.7), `cannon_boom` (0.95), `fly_whoosh` out of the muzzle (0.45), `fly_wind` loop in flight (0.45), `cannon_wind` (0.45), `cannon_land` (0.8), `chute_in` and `chute_out` (0.7) | travel, Travel |
| **Home and the pop (the old show)** | `pop_burst` (1.0), `coin_fountain` (0.7), `coin_tick` per line (0.4), `dice_shake` (0.55), `dice_land` each die (3.5: the designer asked for louder dice), `luck_slam` (1.1), `grow_step` (0.6), `walk_in` (0.6), `sold` (0.75), `perfect` PERFECT POP (0.9) | pop, Pop |
| **The egg hatch** | `drum_roll` loop under the luck (0.5); `dice_in`, `dice_roll` (1), `dice_dud` on a 1 (1), `dice_ding` on 2 or more (1.1), `dice_bonus` (1.1), `luck_total` (1.0); `ball_squeeze` the ball becomes the egg (0.9), `egg_pop`, `egg_show`, `egg_grow` a size up (0.85), `scene_callout` the size word (0.9), `odds_tick` the 1 IN N (0.4); `void_in` and `void_beat` for a rare egg (0.85, 0.9); `egg_wobble`, `egg_crack_1`..`3`, `egg_open` (0.6 to 0.95); `hatch_burst` (1.0), `burst_m`, `burst_l`, `shard`, `pop_animal`, `reveal_land`, `reveal_sparkle`; `name_tick` per letter (0.45), `one_in`, `income_ching` (0.85); for a mutation `light_up`, `trap_zap`, `thunder_1`, `thunder_2`, `star_fall` | scene and ding, Pop |
| **Mutations and rarities** | one sting per look (`mut_golden`, `mut_frozen`, `mut_lava`, `mut_storm`, `mut_rainbow`, `mut_galaxy`, 0.65 to 0.7) and per top rarity (`rar_legendary` 0.8, `rar_mythic` 0.85, `rar_secret` 0.9, `rar_divine` 0.95) | stings, Stings |
| **Alphas (the zone bosses)** | `wake_<alpha>` one per alpha (0.9), `alpha_warn` the wind-up (0.8), `alpha_kick` (0.9), `alpha_yelp` it runs (0.65), `dodge` DODGED! (0.8), `caught` rolled up (0.9) | alphas, Alphas |
| **Visitors, stampedes and weather** | `visitor` (0.8), `prize_loose` (0.75), `stampede_horn` (1.0), `stampede_rumble` loop (0.6), one sting per weather (`w_goldrush`, `w_snowfall`, `w_heatwave`, `w_thunder`, `w_rainbow`, `w_starfall`, 0.65 to 0.8) | events, Events |
| **Other players' balls** | `rolled_up` (0.85), `flung` (0.8) | players, Players |
| **The wheel and home** | `lap` (0.45), `power_gain` (0.45), `bubble` (0.5), `new_size` a wall crossed (0.9), `bought` (0.85), `rebirth_ready` (0.85), `rebirth` (1.0), `hamster_1`, `hamster_2` (0.5), `night_ball` (0.7), `gift` (0.8), `quest` (0.8), `tut_step` (0.7), `tut_done` (0.85) | home, Home |
| **Music** | the lobby: a licensed song (0.4); a ball rolling: the FEVER song the whole run (a stampede its own); the dice and the hatch: no music | Music |
| **Buttons and windows** | the ten interface sounds (`art/sound/ui/`) | Interface |

What it cost: 74 effect takes for 180 credits (1 to 8 a take) and three songs for 899 (60 s 450, 15 s 112, 45 s 337),
1,079 credits in all; the 40 copied takes cost nothing.
