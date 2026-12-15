# What is in `reference/`, and where it came from

Copies of the real files from two of the owner's Roblox games, taken on 2026-12-14:

- **Elementborn** (the avatar game; its newest pipeline, rewritten 2026-12-10), the source of almost everything;
- **Fight Bosses for Animals** (the boss game; it ported Elementborn's fighting whole and added block bosses, their
  effects, the hit feel and the game sounds).

**What was changed in the copies:** every Roblox asset, user, universe and place id was replaced with `<id>` (or `0`
in `luau/shared/VFXAssets.luau`, so it still parses); the ids of ElevenLabs takes were removed from the sound
manifests (the prompts stay); the Modal profile and the ElevenLabs workspace became your own settings
(`MODAL_PROFILE`, `ELEVENLABS_WORKSPACE`); the owner's name became "the owner"; personal paths became `~`. Nothing
else: the code is as it ran. Comments still use the games' own paths (`src/client/...`, `art/anim/...`,
`docs/...`): read them as "where this lives in a game project".

## `luau/` (Roblox code)

| Folder | Files | What |
|---|---|---|
| `runtime/` | FX, FXTemplates, ArtKit, ArtTools, VolumeFX, WaterFX, RopeFX, Detail, ArtsRegistry, PactForms, BladeKit, BladeLooks, BladesRegistry, StyleKit, StyleLooks, StylesRegistry, RangedKit, RangedLooks, RangedRegistry | the effect runtime every power, weapon and boss draws with (`guide/02`) |
| `arts/` | Abyss, Bubble, Cloud, Flame, Ghostfire, Gust, Ice, Lava, Lightning, Lodestone, Meteor, Phoenix, RiverSerpent, Sand, Smoke, Sound, Stone, Tempest, Tide | the 19 powers. **Newest and best: Sand, Flame, Tide, Stone, Gust** (built on `ArtTools`, 2026-12-04 and 2026-12-10); Meteor is the richest of the November set |
| `blades/` | DualBlades, Greatsword, HookSwords, Polearm, Saber, Staff, StraightSword | sword classes |
| `styles/` | Brawler, CraneWing, EmberFist, IronPalm, RiverFist, VitalStrike | fighting styles |
| `ranged/` | Bow, Crossbow, Launcher, Thrown | ranged weapons |
| `bosses/` | BossFX, BossStyle, ChickenFX, HitFeel | Fight Bosses: every boss attack by kind, each boss's own pieces, the first boss, the hit feel |
| `server/` | VFXKit | loads the 3D kits for every client |
| `shared/` | CombatRules, VFXAssets | the move data (`Spec`) the effects read; the kit's id table (ids zeroed) |
| `sound/` | SoundController, Sfx | Elementborn's move-sound player (recipes, pack regions); Fight Bosses' simpler player |

## `design-pages/`

One page a power (`arts/`, 19), sword (`blades/`, 7), style (`styles/`, 6), ranged weapon (`ranged/`, 4) and boss
(`bosses/chicken.md`). Best examples: `arts/flame.md`, `arts/sand.md`, `arts/meteor.md` (second by second, with sound
beats).

## `source-docs/`

The games' own briefs, in full (the guides summarise them; read these for every detail):

| File | What |
|---|---|
| `ARTS_OVERHAUL.md` | the overhaul brief: why, the bar, each power's identity, the build way, what review taught, sounds, how each power is tested |
| `NEW_POWERS_AND_SWORDS.md` | step by step: a new power, a sword, a style, a ranged weapon, any sound (ElevenLabs) |
| `ANIM_VFX_GUIDE.md` | the craft (900 lines): the camera, timing numbers, the amplify recipe, swords, punch chains, Kimodo, Surge, real 3D effects, non-human clips, the loop per move, textures, colour, shape, performance, pitfalls |
| `ANIM_VFX_METHOD.md` | the first research: what top Roblox combat effects are made of, animation craft, sources |
| `BLADES_OVERHAUL.md`, `STYLES_RANGED_OVERHAUL.md` | the same bar for swords, styles and ranged weapons |
| `GRAPHICS_TIERS.md` | how effects scale down on weak devices |
| `VFX_TEXTURES.md` | the texture sheets |

## `tools/`

| Folder | What | Goes in a game at |
|---|---|---|
| `vfx/` | build_vfx, build_artkit, artkit_sheet, build_water, water_sim, crown, splash_sheet, make_textures, review (old), upload, gen_vfx, gen_guard, upload_ui_sheets | `art/vfx/` (the generators and helpers in `tools/`) |
| `review/` | art_review (stage, frame by frame), art_cast (live, real keys) | `tools/` |
| `studio/` | studio_mcp (a client for Studio's MCP), studio_sync, studio_lock, with_lock, one_blender | `tools/` |
| `surge/` | hymotion_gpu (Surge on Modal), motion_gpu (Kimodo) | `tools/` |
| `anim/` | gen, takes, arts, arts_takes, retarget, rig, lib, baked, pose, chain, sketch, review, build, clips, to_rbxmx, upload, prop, blade_grip, blade_hold, diag, and every clip file `c_*.py` | `art/anim/` |
| `forms/` | formlib, phoenix, serpent, build_forms, form_pose_phoenix, form_sheet, upload | `art/npc/forms/` |
| `sound/` | eleven_sfx, eleven_record, sound_pass, gen_sounds, `manifest.moves.example.json` (77 move prompts), `manifest.game.example.json` (186 game prompts) | `tools/`, `audio/eleven/` |
| `sound/audio_pass/` | kit, recipes, slots, and `arts/<power>.py` (every power's slots and recipes) | `audio/pass/` |
| `sound/game_sounds/` | record, fetch, level, upload (Fight Bosses' game sounds) | `art/sound/game/` |
| `blender_creatures/` | blockkit, blockops, build_block_pet, blockanim, bossclips, check_clips, make.sh, meshy_clips, ko_preview.sh, render sheets, eyekit; `roblox/` (export, upload, clips into Roblox); `examples/` (chicken_boss, crocodile_boss, duckling, glacier_mammoth) | `art/pets/` |

Tools that upload import the game's `tools/opencloud.py` (`../../game-building/tools/opencloud.py`).

## `pictures/`

`finished/` (the accepted look), `before-after/` (old and new, and the four fixes of the second look),
`clip-sheets/` (Surge takes as stick figures), `creatures/` (a block boss's and a block animal's clip sheets, every
boss's knockout pose). `guide/01-the-bar.md` says what each one teaches.

## Not copied, on purpose

- Asset id tables (`AnimIds`, sound ids, the uploaded kit ids), ElevenLabs take ids, any key or token.
- Generated outputs (FBX, GLB, .blend, raw takes, shaped audio), except the pictures above.
- `PowerFX.luau` (9,000 lines of the old, retired effects).
- Game systems that only that game needs (its combat server, its HUD, its dev commands).
