# Making a new power, sword, fighting style, ranged weapon, or any sound

The one how-to for the overhaul pipeline (2026-12-10). It is the process that built the 15 Arts, 17 blades, 6 styles
and 7 ranged weapons, with the two things that changed when Flame, Tide, Stone, Gust and Sand were rebuilt in
Fight Bosses For Animals (2026-12-04) and brought back here (2026-12-10):

- **Effects are built on `src/client/ArtTools.luau`** and checked two ways: frame by frame on a stage
  (`tools/art_review.py`), then **in the live game through the real keys** (`tools/art_cast.py`).
- **Every sound is made with ElevenLabs.** Not only powers: every new sound in the game, of any kind (the owner,
  2026-12-10: *"elevenlabs will be use for all future sounds in the game"*). The Creator Store picker is retired.

The briefs say what good looks like; this file says how to build it. Read the brief for what you are making and
`docs/ANIM_VFX_GUIDE.md` (1.1 the camera behind the fighter, 1.2 timing, 1.9 Surge, 1.10 real 3D, 1.11 non-human
clips) before any clip or effect work.

| Making | Brief | Approved examples to match |
| --- | --- | --- |
| a power (Art) | `docs/ARTS_OVERHAUL.md` | Meteor, Lightning, Lava, Abyss, Phoenix, Tempest (the owner: "perfect", 2026-11-09); `src/client/Arts/Flame.luau` is the worked example of the new way |
| a sword (blade) | `docs/BLADES_OVERHAUL.md` | the Iron Jian's hits and recipes; any class module at its top tier |
| a fighting style or ranged weapon | `docs/STYLES_RANGED_OVERHAUL.md` | `src/client/Styles/VitalStrike.luau`, `src/client/Ranged/Crossbow.luau` |
| any other sound | "Any other sound" below | the five starter Arts' takes (`audio/eleven/manifest.json`) |

## Rules that never bend

- **Plan first.** Write a one-page design (`docs/arts/<id>.md`, `docs/blades/<class>.md`, `docs/styles/<id>.md` or
  `docs/ranged/<class>.md`; copy `docs/arts/flame.md` as the template: concept and palette, what it is built from,
  a table of moves by phase, clips, sounds, what review changed). The owner approves it before anything is built.
- **Its own look and sound.** Nothing is another item's piece recoloured or another item's sound. Every move has
  four phases: anticipation, release exactly on `spec.hitAt`, impact, aftermath. Sizes are for the camera about
  12 studs behind: an M1's contact piece is at least 2.5 studs, a skill's main shape 8 to 20, an ultimate 30 to 80
  and fills the screen. A skill reads for 0.8 to 1.5 s with 1.5 to 3 s of aftermath; an ultimate owns the screen for
  2.5 to 5 s with 3 to 6 s of aftermath.
- **Real 3D, never flat images.** Water is lit glass that falls and wets the ground (`WaterFX`), rock is real chunks
  (`WaterFX.rocks/chunks`), fire, energy and air are glowing or glass volumes (`VolumeFX`). Only soft smoke, dust and
  haze stay soft sheets.
- **Clips:** Surge for human bodies only (the player's character, human NPCs); anything else (creatures, Pact forms,
  mounts) is animated in Blender. Surge's licence bars its output in the EU, UK and South Korea: the owner's call
  (2026-11-05).
- **Sounds: every one is made with ElevenLabs.** Written into `audio/eleven/manifest.json` with its prompt before it
  is made, generated once, never generated again; say the count and the credits and ask the owner before a batch of
  more than about ten. What stays from before: every layer sounds like its source, at most three layers at once,
  locked to the clip's markers, and the owner listens on the `/eb sounds` board.
- **Numbers live in `config/economy.json`** (then `python3 tools/gen_config.py`; edit that file as text, never
  rewrite it from a script), every player-facing string is a row in `src/localization/Game.csv`
  (`python3 tools/add_text.py`), and no word from `tools/lexicon.json` goes in a name, a string or a generation
  prompt.
- **Assets are created only through Open Cloud** (`tools/opencloud.py` with your own key: env `ROBLOX_OPEN_CLOUD_KEY`,
  else `~/.config/roblox/opencloud_key`, else the Keychain item "Roblox Open Cloud"; see
  `game-building/manual/01-setup-and-keys.md`; never print it).
- **Quick check, then the owner judges:** build everything first, then at most three Studio rounds (every move once,
  the fixes, a confirm), the Studio lock held under 20 minutes a batch, never while the owner is playing.
- **Performance:** count pieces through `FX.count` / `ArtKit.n`, mark garnish `minor`, keep the budgets (VolumeFX
  260 x quality, drops 140, chunks 120 x quality, lights 6).

## A new power (an Art)

1. **Design page** `docs/arts/<id>.md`: its row of the identity table (palette, what it's made of, its signature),
   then each move (M1 chain, Z, X, C, V, F) with its four phases, sizes and timings.
2. **Config:** a `"powers"` entry in `config/economy.json`: `element`, `rarity`, `type` (`standard`, `phase` or
   `pact`) and `moves` `z x c v f`, each with an `id` and a `kind`. The kinds the server already resolves are
   `melee`, `projectile`, `cone`, `line`, `area`, `mobility`, `self` and `chain` (flights, rides, walls and shields
   are keys on those; copy a move that does what yours does). Start from a power of the same type and rarity and
   keep the numbers in its range; the ultimate (V) carries `"rooted": true`. A brand-new kind needs server work
   (`src/server/Combat/Powers.luau` or `src/server/Systems/Combat.luau`) and an `AutoAim.mode` / `reach` entry, so
   avoid one if you can. A pact power also needs `"pact.forms.<id>"` (`moveMult`, `flies`, ...). Run
   `python3 tools/gen_config.py`.
3. **Text:** `power.<id>` and `move.<move id>` for every move (`python3 tools/add_text.py`).
4. **Effects** (the new way; `docs/ARTS_OVERHAUL.md` section 6 has the lessons):
   - One module, `src/client/Arts/<Name>.luau`, on the `ArtsRegistry.ArtModule` contract: `cast` for the five
     skills; optional `m1`, `flies` + `flight` (the Art's own shots), `effect` (server effects such as phase),
     `hit` (the reaction on the victim), `arc`, `wall`. Add `<id> = "<Name>"` to `FILES` in
     `src/client/ArtsRegistry.luau`. A module that errors switches itself off with one `[Arts]` warning; a power with
     no module draws nothing.
   - Start the file the way `Arts/Flame.luau` does: a header saying what the Art is and is not and what it is built
     from, its palette as named colours, then `local kit = ArtTools.kit("<Name>")` and
     `local guard, cue, tick, every = kit.guard, kit.cue, kit.tick, kit.every`. **Every timed piece goes through
     those**: a runtime error in an effect then warns `[<Name>]` and never breaks casting or the frame loop.
   - Build two or three **pieces** first (Flame's `tongue`, Tide's glass body, Stone's chunk, Gust's ribbon), each
     a small function with its own leap, hold and death, then build every move out of them. `ArtTools.staged` is one
     kit mesh that changes through stages (rise, hold, sink); `ArtTools.along` lays pieces down a moving limb;
     `ArtTools.lobVel` / `landTime` throw things that land where they should; `ArtTools.groundAt` / `isWater` say
     what is underfoot; `ArtTools.fakeCtx` draws outside a cast (a hit, a flight's impact); `ArtTools.bodyFlash`
     flashes a whole body; `ArtTools.carrier` is an invisible part things ride.
   - The drama comes from `ArtKit` (cues, screen punch, rings, charge, bloom, impact frames, `hide` / `reveal`,
     `setFormAnchor`), the matter from `FX`, `VolumeFX` and `WaterFX`. `ArtTools` holds no shape an Art is known
     by: only timing, ballistics and where the ground is.
5. **Clips** (`art/anim`; wrap builds and uploads in `tools/with_lock.sh anim ...`):
   - Takes: `python3 art/anim/gen.py make <Gen_name> "A person ..." --cfg 3.5 --n 6` (Surge on our GPU, six takes;
     `--model kimodo` is the backup). Prompt for drama that reads from behind: big wind-ups, the whole body thrown
     in, strikes beside or above the head, a held power pose on ultimates.
   - **Cut, check and ship with `python3 art/anim/arts.py pick | export | upload`**: add the clip to its `SHIP`
     list; it scores a batch's takes by their numbers, cuts the best onto the clip's own `Hit` marker (the wind-up
     up to 2.4 times the take's speed, a short held contact, the take's own recovery), draws
     `art/anim/out/review/arts_*.png`, uploads the clip and its `_U` walking copy, and changes only that clip's
     `id` in `src/shared/AnimIds.luau` and `art/anim/out/ids.json`. The entry it replaces is kept in
     `art/anim/out/arts/previous.json`, so any clip can be put back. Names, lengths and markers never change: the
     server's frame data does not move.
   - **Many takes come back near-still.** Ship a take only when its numbers and its sheet beat the clip already
     there (2026-12-04: 14 of 42 batches shipped; the rest kept their clips).
   - Skills that aren't rooted have a walking copy (`<Clip>_U`); ultimates play full body. A clip is found by its
     spec key `power:<id>:<move>:<index>` in `AnimIds.bySpec`.
   - The older route (`lib.baked(...)` in a `c_art_<id>.py`, `build.py`, `review.py`, `to_rbxmx.py`, `upload.py`,
     then `tools/gen_anims.py`) still exists for clips built by hand. The per-Art `c_art_*.py` files are lost; see
     "Known gaps".
6. **Sounds** (ElevenLabs; the steps are under "Sounds" below): a new `audio/pass/arts/<id>.py` with its slots and a
   recipe per move id timed to the clip's markers, a manifest line per slot, one take each, then
   `tools/eleven_sfx.py` and `tools/sound_pass.py build`.
7. **New 3D pieces**, only when the kit lacks a shape: add them to `art/vfx/build_artkit.py` (the `ak_` pieces),
   build with `tools/one_blender.sh -P art/vfx/build_artkit.py`, upload the kit Model, `python3 tools/gen_vfx.py`.
   Guard a piece with `ArtKit.has(name)` so the game still runs before the kit lands.
8. **A Pact transformation** (type `pact`): a hero model in `art/npc/forms` (a `<creature>.py` like `serpent.py` or
   `phoenix.py`, on `formlib.py`), `tools/one_blender.sh -P art/npc/forms/build_forms.py -- <name>`,
   `form_sheet.py` to look, `art/npc/forms/upload.py`, `python3 tools/gen_forms.py` (read "Known gaps" first);
   `src/client/PactForms.luau` poses it in code (every bone a flat child of `root`; the bone names are the
   contract). The rider hides while `EB_Form` is set.
9. **Quick check**, in a Studio playtest with the lock held (`tools/studio_lock.sh acquire <Owner>`):
   - **Frame by frame on a stage:** `python3 tools/art_review.py <id> <move> --times 0.1,0.3,0.6 --views game,side`
     (sheets in `art/vfx/out/review/`). It stands a copy of the character on a floor far from the map, plays the
     uploaded clip and the real effect code in slow motion, and captures each time from each view. `--hit <tier>`
     draws the hit reaction on a dummy; `--floor grass|sand|stone|dark` and `--night` change the stage.
   - **Then in the live game, always:** `python3 tools/art_cast.py <id>` equips the power (`/eb power`,
     `/eb mastery 600`, `/eb refill`), presses every move's real key and prints the states the character went
     through, the clip that played, the most effect parts alive at once and the output's warnings. **Read the states
     first:** if they never show `casting`, the key did nothing and "no warnings" proves nothing (2026-12-04: a
     whole first pass of "every move cast, no warnings" was presses that never reached the game).
   - **Look at each ultimate from the game's own camera**, with a target 6 studs off and 25 studs off
     (`/eb foe <id> 1 <ahead>`). The stage hides what the live camera shows (2026-12-04: a 22-stud dust wave stood
     as a brown wall in front of the caster; a jade point light turned grey rock green).
   - `tools/lint.sh <your files>` and `lune run tests/run` pass. Then the owner plays it: `/eb power <id>`,
     `/eb mastery 600`, press 2, click and Z X C V F.

## Sounds: every one is made with ElevenLabs

One flow for the whole game's sound effects: its `flow_id` is at the top of `audio/eleven/manifest.json`; pass it
back on every call. (Music and a voice, if the game ever gets them, go on their own flows and are priced and asked
for separately.)

1. **Manifest first.** Every sound gets a line in `audio/eleven/manifest.json` **before** it is made:
   - a fighting sound: `slot` (its slot in `audio/pass/arts/<file>.py`), `use` (when it plays), `prompt`;
   - any other sound: `key` (its key in `config/sounds.json`), `kind` (how it is shaped: `impact`, `crash`,
     `whoosh`, `cast`, `tail`, `after` or `loop`), `volume`, optionally `pack`, then `use` and `prompt`.
   A line that is in the manifest is never generated again. To change a sound: change its prompt, ask the owner,
   generate that one once.
2. **The prompt:** what the sound is, what it is made of, its character, then how it is recorded: *close-mic, dry,
   short, no reverb tail*. A loop: *steady and constant, no start and no end*. Never a real performer, character,
   film, game or brand, and no word from `tools/lexicon.json`. Two that worked: *"Quick fiery whoosh, a burning
   torch swung fast past the microphone, close-mic, dry, very short"*; *"A howling sandstorm wind full of hissing
   sand, steady and constant, no start and no end, close-mic, dry"*.
3. **Count, price, ask.** 17 credits a take (the connector's own estimate says 55; a take was charged 17). Before
   a batch of more than about ten, tell the owner the count and the credits and wait for a yes.
4. **Generate once each:** the ElevenLabs connector's `creative_generate_in_flow`, a sound-effect node (type `sfx`,
   model `eleven_text_to_sound_v3`, `generations_count` 1). Read the model's guide (`creative_get_model_guide`)
   before the first prompt of a session. The call returns when the take starts: **never poll, never repeat a call
   to retry** (it starts and charges a second take). Record each take's ids at once:
   `python3 tools/eleven_record.py <slot or key>:<node_id>:<session_id>:<generation_id> ...`.
5. **Fetch:** `creative_get_generations` gives each finished take's signed link (they expire);
   `python3 tools/eleven_sfx.py fetch <generation_id>=<signature> ...` downloads them into `audio/eleven/raw/`.
6. **Shape, upload, register** (needs `ffmpeg` and numpy: `/usr/bin/python3` has numpy on this Mac):
   `/usr/bin/python3 tools/eleven_sfx.py shape` (the silence before each take cut away, levelled by its kind, peaks
   under -1 dB; an item's one-shots joined into **one pack file**, each loop its own file closed with a crossfade),
   `python3 tools/eleven_sfx.py upload` (Audio, Open Cloud; a sha in `audio/eleven/ids.json` says what is already
   up), `python3 tools/eleven_sfx.py register`. Shaping is deterministic: re-running `shape` leaves every finished
   file byte-identical, so nothing uploads twice.
7. **A fighting sound** is then one option (A) of its slot in `audio/pass/picks.json` (a piece of a pack carries
   its own `start` / `stop`). Write its recipe in `audio/pass/arts/<file>.py` (layers timed to the clip's markers,
   as before: `recipes.py`, `kit.py` and the build are unchanged; `POOLS`, `SOURCE` and `DENY` only served the
   library search and stay empty; the block at the foot of `audio/pass/arts/flame.py` shows an existing Art's slots
   re-prompted through `audio/pass/arts/eleven.py`). Then, under `tools/with_lock.sh sound ...`:
   `python3 tools/sound_pass.py build` and `python3 tools/gen_sounds.py`. `lune run tests/run` fails until every
   move has its own recipe (`tests/Sounds.spec.luau`).
8. **The owner listens** on `/eb sounds` (one take per slot: option A; B and C play A). A take he wants changed: a
   new prompt in the manifest, ask, one new take.

### Any other sound

An interface sound, a creature's call, a quest prop, a cutscene beat, weather, a shop: the same eight steps with a
`key` line instead of a `slot` line. `register` writes the key into `config/sounds.json` (creator `ElevenLabs`) and
runs `tools/gen_sounds.py`; the game plays it like any other key (`SoundController`, `Shared/SoundIds`). Its
one-shots share a pack named for the key's first word (`pack_game_<word>`, or the line's `pack`), never an Art's
pack. No row goes in `audio/RIGHTS.md`: an ElevenLabs take's record is its manifest line.

### What is retired

`tools/sound_ear.py`, `tools/sound_find.py`, `tools/add_sound.py` and `sound_pass.py rights` were the Creator
Store picker, its plain-sound writer and its rights log. They are not used for new sounds. The library takes
already in the game stay until that sound is next touched (then it is remade with ElevenLabs); `audio/RIGHTS.md`
keeps their record. The A, B, C choice on the board belonged to the library takes: an ElevenLabs slot has one take.

## A new sword

**In an existing class** (most swords: straight_sword, saber, dual_blades, polearm, staff, hook_swords, greatsword):

1. `"blades"` entry in `config/economy.json`: `class` and `rarity`. Damage, reach and cooldowns come from the class
   and the rarity, never from the blade. `gen_config.py`.
2. Its look in `src/client/BladeLooks.luau`: `pal`, `garnish`, `neon` (half-bright Neon colour). The class module
   draws it at its tier (1 Common to 5 Mythical) by itself. A new garnish needs a case in every class module's
   garnish switch, or it falls back to the clean default.
3. The model: Meshy text-to-3D, smart topology (`meshy-t2.5`), three takes, the best one textured with a hand-painted
   base colour only, about 1,000 triangles and 512 px. **Confirm Meshy credits with the owner first.** Save it as
   `art/weapons/src/<id>.glb`, add its row to `art/weapons/build_weapons.py` (where it's held),
   `tools/one_blender.sh -P art/weapons/build_weapons.py -- --sheet`, `art/weapons/upload.py` (Studio lock),
   `python3 tools/gen_weapons.py`. The original Meshy takes are lost (see "Known gaps"): a new weapon goes in an
   **add-on kit** Model that `src/server/Systems/WeaponKit.luau` loads beside the first one, so the old weapons
   never need rebuilding. That loader change is not written yet: the first session that adds a weapon writes it.
4. Text: `blade.<id>`.
5. Clips: none. `StandIns.clipKey` gives it its class's clips for its tier (the plain take for Common and Uncommon,
   the dramatic one for Rare and up).
6. Sounds: none, unless it carries an element: then name it in `BLADE_ELEMENTS` in
   `audio/pass/arts/blade_<class>.py` with its element takes (`elem.<element>.<role>`, made with ElevenLabs), and
   run the sound steps. Its tier recipes (`<move id>.t<tier>`) already exist for every tier.
7. Quick check: `/eb equip <id>`, `/eb mastery 600`, press 3. It sits right in the hand, the trail takes its gleam,
   every move draws at its tier.

**A new class:** a `"weaponClasses"` entry (M1 frames and its Z/X moves; a Legendary may add a signature C), a module
`src/client/Blades/<Class>.luau` (`cast`, optional `hit`) with its row in `FILES` in `BladesRegistry.luau`, two clip
tiers in `art/anim/c_blade_<class>.py` (same `hitAt` and markers in both), a sound file
`audio/pass/arts/blade_<class>.py` (listed in `__init__.py`), `docs/blades/<class>.md`, and its own shape language:
nothing borrowed from an Art or another class. A blade move stays a cut (crescents, lances, rings, afterimages); no
columns from the sky, domes or creatures.

## A new fighting style

A `"styles"` entry (its moves; its place on the drama ladder: Brawler Common, Iron Palm and Crane Wing Uncommon, Ember
Fist and River Fist Rare, Vital Strike Legendary), its look in `StyleLooks.luau`, `src/client/Styles/<Name>.luau`
(`m1`, `cast`, `hit`) with its row in `FILES` in `StylesRegistry.luau`, clips in `art/anim/c_style_<id>.py` (four chain
hits that swing like a pendulum, guide 1.6, plus Z, X, C, and walking copies), sounds in
`audio/pass/arts/style_<id>.py` (`<style>.m1.<n>` and each move id; ElevenLabs takes), `docs/styles/<id>.md`, and text
rows.

## A new ranged weapon

**In an existing class** (thrown, bow, crossbow, launcher): a `"ranged"` entry (`class`, `rarity`), its look in
`RangedLooks.luau` (`shot`, `garnish`), a model held in the LEFT hand (the weapon steps above), one regular-shot clip
(`ranged:<item>:m1:1`; the class's Z and X are borrowed through `StandIns.clipKey`), sounds `<item>.m1.1` plus its
element in `BLADE_ELEMENTS` of `audio/pass/arts/ranged_<class>.py` (ElevenLabs takes), and `ranged.<id>`. Ranged tops
out at Rare today; the class modules already draw tiers 4 and 5 for weapons added later.

**A new class:** `src/client/Ranged/<Class>.luau` (`cast`, `flight`, `hit`) with its row in `FILES` in
`RangedRegistry.luau`, plus clips, sounds and a docs page as above. A ranged skill stays a shot: volleys, a charged
shot, a rain of arrows, rockets.

## Where things live

| What | Where |
| --- | --- |
| Move specs (every number) | `config/economy.json` `powers`, `styles`, `weaponClasses`, `blades`, `ranged`, `pact`; built by `src/shared/CombatRules.luau` |
| The shared drama kit | `src/client/ArtKit.luau` (screen punch, bloom, charge, impact frames, rings, domes, bolts, craters) |
| The shared plumbing | `src/client/ArtTools.luau` (guarded cues and tickers, ballistics, staged meshes, ground tests) |
| Effects per item | `src/client/Arts/`, `Blades/`, `Styles/`, `Ranged/` (loaded by the four registries) |
| Looks (palettes, garnish) | `src/client/BladeLooks.luau`, `StyleLooks.luau`, `RangedLooks.luau` (an Art's palette lives in its module) |
| Routing (who draws what) | `src/client/Controllers/CombatFX.luau`, `src/client/PowerFX.luau` (a flight or a wall asks the Art's module first) |
| Clip and recipe tiers, stand-ins | `src/shared/StandIns.luau` |
| Clips | `art/anim` (`gen.py`, `takes.py`, `baked.py`, `arts.py`, `lib.py`, `c_*.py`, `build.py`, `review.py`, `upload.py`) -> `src/shared/AnimIds.luau` |
| Surge and Kimodo on the GPU | `tools/hymotion_gpu.py` (Modal app `elementborn-surge`), `tools/motion_gpu.py` (`elementborn-motion`) |
| Sounds | `audio/eleven/` (`manifest.json`, `raw/`, `out/`, `shaped.json`, `ids.json`), `tools/eleven_record.py`, `tools/eleven_sfx.py`; fighting sounds register into `audio/pass` (`slots.py`, `recipes.py`, `arts/<file>.py`, `picks.json`, `wave.json`, `pool.json`), `tools/sound_pass.py build` -> `config/attack_sounds.json`, `config/sounds.json` -> `tools/gen_sounds.py` -> `src/shared/AttackSounds.luau`, `SoundIds.luau`; the board is `src/client/Controllers/SoundBoardController.luau` |
| 3D effect pieces | `art/vfx/build_artkit.py` -> `src/shared/VFXAssets.luau`, loaded by `src/server/Systems/VFXKit.luau` |
| Weapon models | `art/weapons` -> `src/shared/WeaponAssets.luau`, attached by `src/server/Systems/WeaponKit.luau` and `Combat/Weapons.luau` |
| Pact forms | `art/npc/forms` -> `src/shared/FormAssets.luau`, `src/server/Systems/FormKit.luau`, `src/client/PactForms.luau` |
| Blender jobs | only through `tools/one_blender.sh` (two jobs at most on this Mac) |
| The checks | `tools/art_review.py` (stage), `tools/art_cast.py` (live keys), `tools/lint.sh`, `lune run tests/run` |
| Asset permissions | `tools/grant_assets.py` (lets a group-owned experience use what the owner's account uploaded; the owner's call each time) |

## Known gaps (2026-12-10)

`game/art/` was deleted from disk around 2026-11-22 and nothing after 2026-11-04 was in git. On 2026-12-10 the
fighting pipeline's part came back from Fight Bosses For Animals, where it had been rebuilt from Claude transcripts
(`art/RECOVERY_REPORT.md` says which files are COMPLETE, which to CHECK, which are LOST) and then used for real
(the starters' overhaul).

- **Back and usable:** `art/anim` (the Surge route and `arts.py` were used on 2026-12-04), `art/vfx`, `art/weapons`
  (scripts only), `art/npc` (forms and the creature builder).
- **The generators are guarded** (`tools/gen_guard.py`): `gen_anims`, `gen_vfx`, `gen_forms`, `gen_weapons` and
  `gen_npcs` refuse to write a module that would drop asset ids the game ships today.
  - `gen_anims.py` and `gen_vfx.py` are **safe**: their inputs were rebuilt from the shipped modules
    (`tools/rebuild_anim_ids.py`, `tools/rebuild_vfx_inputs.py`) and both reproduce their module exactly.
  - `gen_forms.py`, `gen_weapons.py` and `gen_npcs.py` are **not yet safe**: their inputs (`art/npc/forms/ids.json`
    and `out/<name>.json`; `art/weapons/ids.json` and `out/weapon_kit.json`; `art/npc/ids.json`) are missing or
    partial. Rebuild them from `FormAssets.luau` / `WeaponAssets.luau` / `NPCAssets.luau` the same way before the
    first new form, weapon or creature. The guard stops a run until then.
- **Lost:** the per-Art clip files (`c_art_<art>.py`) of the 14 Arts of November (their clips are uploaded and keep
  working; a remake goes through `arts.py`), and the original Meshy weapon takes.
- **Not part of this pipeline, still missing:** `art/world`, `art/gui`, `art/mounts`, `art/pets`, `art/items`.
  `tools/check.sh` stops at the first generator that needs them, and four test files that read `art/gui/ASSETS.md`
  cannot run (QuestPanels, SideQuests, one case each in Items and Store). Run `tools/lint.sh` and
  `lune run tests/run` on their own until those folders are restored.
- **Who owns the uploads:** every clip and sound is the owner's (user <id>). The place open in Studio is Bend
  An Element (universe <id>), which a group owns: an asset uploaded under the user needs a Use grant for
  that universe (`tools/grant_assets.py`), or it is silent or does not play there.
- Meshy may need a paid plan for new weapon takes; ask the owner before spending.
