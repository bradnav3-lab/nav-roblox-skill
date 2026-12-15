# 6. Sound effects with ElevenLabs

The owner: *"The sounds are the most important parts and if they are off this game won't work."* Every sound effect
is made with ElevenLabs, one take per sound, generated once. Tools: `reference/tools/sound/`. General sound and
music, and where the ElevenLabs key lives, are in the folder's `game-building/` part (its sound chapter); this page is the effect and
move sounds.

## Money first

- **About 17 credits a take** (the connector's own estimate says 55; a take was charged 17).
- **Generate once. Never repeat a call to retry**: the call returns when the take starts, and a second call starts
  and charges a second take. Never poll.
- **Before a batch of about 10 or more, tell the owner the count and the credits and wait for a yes.** A power is
  13 to 17 takes (Flame 16, Tide 17, Stone 16, Gust 15, Sand 13), about 220 to 290 credits.
- A take the owner wants changed is a new prompt in the manifest, a yes from him, and one new take.

## What a move's sound is made of

Three roles that meet on the contact frame (the sword recipes the owner called good are the model):

1. **an air transient** (the swing, the throw, the whoosh) aligned by its **peak** to the release;
2. **a short quiet tail** of the source's character (flames fluttering, sand trickling, water dripping);
3. **the contact impact on the target** when a hit lands.

- Each strike in a chain at its own pitch (Sand's M1s: 1.06, 0.98, 0.92).
- **Escalation only on finishers**: a second bigger transient, a longer tail, one deep boom.
- Skills add a cast or charge layer. **Ultimates add a riser through the charge, one deep boom on the release, a
  long aftermath tail (3 to 6 s).** Long effects get beds (crackling fire, wind, rain); flights get loops.
- **At most three layers at once.** Louder than you think, and locked to the animation's markers.
- Every layer sounds like the power's own source (electric arcs for lightning, real bubbles for bubbles, lava
  bubbling and sizzle for lava), never another power's take.

## Planning the slots (one power = 13 to 17 takes)

- **A punch set** for the M1 chain: `<power>.m1.swish` (the swing), a character layer (`m1.flutter`, `m1.drip`,
  `m1.grit`, `m1.trail`, `m1.tail`), `m1.hit` (contact), `m1.fin` (the finisher).
- **One or two slots per skill, named for the event, not the move** (`ignite`, `blast`, `throw`, `explode`,
  `wall`, `jet`, `pit`, `slide`), so two moves share a layer when it is honestly the same event.
- **The ultimate's own three:** `charge`, the release (`erupt`, `storm.wall`), the aftermath (`burn`, `settle`).
- **Loops** for anything that lasts: a flight, a ride, a storm (`flight`, `roar`, `storm.loop`).
- Shared across all powers: `boom.heavy` and `ult.boom` (the deep booms), body thuds.

Sand's slots, for example: `sand.m1.swish`, `sand.m1.tail`, `sand.m1.hit`, `sand.m1.fin`, `sand.whip`,
`sand.blast`, `sand.pit`, `sand.slide`, `sand.storm.charge`, `sand.storm.wall`, `sand.storm.loop`,
`sand.settle`, `sand.pebbles`.

## Prompts

The pattern: **what the sound is, what it is made of, its character, then how it is recorded: "close-mic, dry,
short, no reverb tail".** The game adds the space; a take with its own room sounds pasted on. A loop ends **"steady
and constant, no start and no end"**. Never a real performer, character, film, game or brand.

Prompts that worked:

- *"Quick fiery whoosh, a burning torch swung fast past the microphone, close-mic, dry, very short"* (a flaming punch)
- *"Small flames fluttering and crackling for one second then dying out, close-mic, dry"* (the tail)
- *"A howling sandstorm wind full of hissing sand, steady and constant, no start and no end, close-mic, dry"* (a loop)
- *"Heavy beak striking packed dirt, sharp woody thock with a dull thud and a spray of grit, punchy, short"* (a boss)
- *"Huge startled rooster squawk, loud angry rising screech with a burst of flapping wings, close-mic, dry"* (a boss waking)

`reference/tools/sound/manifest.moves.example.json` has every move prompt of the avatar game's 19 powers (77 lines
with their `slot` and `use`), and `manifest.game.example.json` 186 game sounds (bosses, punching bags, a win
cutscene, a reveal, animal calls). Their ids were taken out: they belong to the owner's account.

## The steps

Files in a game project (copy the tools from `reference/tools/sound/` into the game's `tools/` and `audio/pass/`):

1. **Manifest first.** A line in `audio/eleven/manifest.json` before a sound is made: `slot` (a fighting sound) or
   `key` (any other sound, with `kind`: `impact`, `crash`, `whoosh`, `cast`, `tail`, `after` or `loop`), `use` (when
   it plays), `prompt`. A line that is in the manifest is never generated again. One flow for the whole game's sound
   effects: its `flow_id` at the top of the manifest, passed on every call.
2. **Count, price, ask** (above).
3. **Generate once each** with the ElevenLabs connector: `creative_generate_in_flow`, a sound-effect node (type
   `sfx`, model `eleven_text_to_sound_v3`, `generations_count` 1). Read the model's guide
   (`creative_get_model_guide`) before the first prompt of a session. **Record each take's ids at once:**
   `python3 tools/eleven_record.py <slot or key>:<node_id>:<session_id>:<generation_id> ...`.
4. **Fetch:** `creative_get_generations` gives each finished take's signed link (they expire). Set your workspace id
   (the part of the link after `/workspace/`) as `ELEVENLABS_WORKSPACE` and the links' `Expires=` number as
   `ELEVENLABS_EXPIRES` (or pass `--expires N`), then
   `python3 tools/eleven_sfx.py fetch <generation_id>=<signature> ...` downloads them into `audio/eleven/raw/`.
5. **Shape** (needs ffmpeg and numpy): `python3 tools/eleven_sfx.py shape`. It cuts the silence before each take,
   levels it by its kind, keeps peaks under -1 dB, joins a power's one-shots into **one pack file**
   (`pack_<power>.flac`, each slot a region of it) and closes each loop into its own file with an equal-power
   crossfade. Shaping is deterministic: running it again leaves finished files byte-identical, so nothing uploads
   twice. The levels by kind (target dB, longest seconds, fade-out seconds):

   | kind | dB | longest | fade |
   |---|---|---|---|
   | impact | -13 | 2.4 | 0.25 |
   | crash | -12 | 4.2 | 0.5 |
   | whoosh | -15 | 1.6 | 0.15 |
   | cast | -16 | 3.2 | 0.3 |
   | tail | -18 | 2.4 | 0.4 |
   | after | -17 | 5.5 | 1.2 |
   | loop | -18 | 5.0 | 0 |

6. **Upload** as Audio through Open Cloud: `python3 tools/eleven_sfx.py upload` (it calls the game's
   `tools/opencloud.py` `upload_asset(path, "Audio", name)`, from `game-building/tools/opencloud.py` (the folder's other part); a hash in
   `audio/eleven/ids.json` says what is already up). Then `python3 tools/eleven_sfx.py register`.
7. **The recipe:** lay the layers on the animation's markers in `audio/pass/arts/<power>.py`, then
   `python3 tools/sound_pass.py build` and `python3 tools/gen_sounds.py` (they write the game's `AttackSounds` and
   `SoundIds` modules, which the game's sound player reads).
8. **The owner listens** on the game's sound board. Say in the report that nobody has heard the takes yet.

An item's 13 to 17 sounds are **1 upload plus its loops**, played with `Sound.PlaybackRegion` from each slot's
`start` to `stop` (`reference/luau/sound/SoundController.luau`). Adding a sound to a pack re-uploads the pack under
a new id; `register` moves every sound in it to the new id.

## Recipes

`reference/tools/sound/audio_pass/kit.py`:

```python
L(slot, at="Hit", align="start", vol=1.0, pitch=1.0, span=None, fade=None)   # a layer on the caster
#   at: seconds from the cast, or a marker of the clip ("Hit", "Hit+0.2")
#   align: "peak" puts the take's loudest moment on `at` (whooshes); "start" starts it there
#   span: play only this many seconds of it; fade: how long the cut fades (beds want 1 to 2 s)
H(slot, vol=1.0, pitch=1.0, delay=0.0)                                        # a layer on the target, when a hit lands
recipe(label, cast=[...], hit=[...], loop=(...))                              # a move
effect(label, layers)                                                         # a server effect (transform, blink, heal)
```

Sand's, as shipped:

```python
# M1s: a hissing swipe on the hit (by its peak), a thin whip crack, a trickle after; each strike its own pitch
for i, p in ((1, 1.06), (2, 0.98), (3, 0.92)):
    RECIPES[f"sand.m1.{i}"] = recipe(f"Sand strike {i} (M1 {i})",
        cast=[L("sand.m1.swish", "Hit", "peak", 0.6, p, 1.0),
              L("sand.whip", "Hit+0.01", "start", 0.2, p + 0.1, 0.25, 0.1),
              L("sand.m1.tail", "Hit+0.05", "start", 0.22, p + 0.1, 0.5, 0.3)],
        hit=[_hit("sand.m1.hit", 0.8, p, 0.4)])

# the finisher: bigger, lower, longer, and the one deep thud
RECIPES["sand.m1.4"] = recipe("Sand finisher (M1 4)",
    cast=[L("sand.whip", "Hit", "peak", 0.6, 0.9, 0.6),
          L("sand.blast", "Hit+0.02", "start", 0.5, 0.9, 0.7, 0.3),
          L("sand.m1.tail", "Hit+0.17", "start", 0.3, 1.0, 1.0, 0.6)],
    hit=[_hit("sand.m1.hit", 0.85, 0.85, 0.5), H("boom.heavy", 0.3)])

# X Sandblast: a gathering hiss, the first roar on the hit, the second bigger one 0.2 s later with the deep boom,
# crowns of sand thumping up at the far edge, then settling
RECIPES["sandblast"] = recipe("Sandblast (X)",
    cast=[L("sand.m1.tail", 0.0, "start", 0.35, 1.1, 0.28, 0.06),
          L("sand.blast", "Hit", "start", 0.8, 1.0, 0.7, 0.3),
          L("sand.slide", 0.46, "start", 0.35, 0.8, 0.3, 0.1),
          L("sand.blast", "Hit+0.2", "start", 0.85, 0.9, 0.8, 0.35),
          L("boom.heavy", "Hit+0.2", "start", 0.4),
          L("sand.whip", 0.57, "start", 0.35, 0.85, 0.3, 0.1), ...])
```

Write the comment above each recipe as a timeline in seconds (what you hear, when): it is how the next session
retimes it. **A recipe is retimed whenever its clip changes** (Fire Fist became one punch: its recipe lost the second
hit).

## Any other sound (a boss, an interface click, a creature's call, a cutscene)

The same steps with a `key` line instead of a `slot`. Fight Bosses keeps its game sounds apart
(`reference/tools/sound/game_sounds/`: `record.py`, `fetch.py`, `level.py`, `upload.py`), with packs by purpose: a
boss's sounds in one pack (the chicken's nine: cluck, wake, peck, flap, stomp ...), the punching bags', the win
cutscene's, the power reveal's. `level.py` holds the level of each pack.
