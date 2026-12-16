# 19. Sound and music

Every sound in the game that is not a fight's: the ten interface clicks, the game's own effects and loops, and the
music. Sounds are made with ElevenLabs, one take each, written into a manifest first, shaped to one loudness by a
script, joined into packs and uploaded as the game's own. Music is one song at a time, with silence where the moment
should carry itself. Read it before the sound step of the guide, and before any ElevenLabs credit is spent. Effect and
move sounds for powers, attacks and bosses are in [`../../vfx-sfx-animation/SKILL.md`](../../vfx-sfx-animation/SKILL.md)
(its sound guide); the ElevenLabs key and its budget rules are here.

## Rules (always)

1. **Every sound is made for this game** with ElevenLabs, or is one of the folder's own takes reused as a file, or a
   song from Roblox's licensed library after your user said yes. Never another game's asset id, never a sound
   lifted from a film, show, game or brand, and a prompt never names a performer, character, film, game or brand.
2. **The manifest comes first.** Every sound is a line in `art/sound/game/manifest.json` (its use, prompt, duration,
   pack, level and volume) before any take is made. Nothing is generated that the game will not use.
3. **One take per sound, made once.** Never send a call again to retry: a call that failed or timed out may already
   be charged. Look for the take in the ElevenLabs history and fetch it. A sound your user wants changed is a new
   prompt, their yes, and one new take.
4. **Ask before a batch of about 10 takes or more:** say the count and the planned credits, and wait for a yes.
   Plan at **about 17 credits a take** and about **7.5 credits a second of song**. Write what was really spent in
   `PROGRESS.md`. When the account is out of credits, stop that work and say so.
5. **The interface's ten sounds are already made.** Upload them again as this game's own (`tools/ui_sound_upload.py`):
   no credits.
6. **Every sound belongs to a group with its own slider** in Settings > Sound, beside Master and Music; the interface's
   clicks and other players' sounds have their own sliders too ([Settings, keys and haptics](11-settings-keys-haptics.md)).
7. **Ids are never typed:** `art/sound/game/upload.py` writes `src/shared/GameSounds.luau` and
   `tools/ui_sound_upload.py` writes `src/shared/UISounds.luau` ([Uploads](03-uploads-open-cloud.md)).
8. **One song at a time.** A licensed song plays only after your user said yes to it; a reveal (dice, an egg, a
   crate) plays with no music under it.
9. **Listen before calling it done.** Levels on paper are not enough: a person (your user, if no one else) hears the
   loop once with the game's music on.
10. **A voice file is heard, or transcribed and read word by word, before it goes up.** Roblox's checks read the
    words, in character or not. No swearing, and no line that wishes for, accepts or chooses death: a file of
    pleas like "let me die" was removed under "Suicide and Self Harm" ([Uploads](03-uploads-open-cloud.md),
    section 8). A voice is designed as an original, never cloned from a real person.

## The look (default, a reference overrides it)

Roll Up Animals' sound, the default for a bright toy game:

- **Toy-like, close and dry.** Plastic clicks, rubber squeaks, marimba plucks, cartoon booms. Every take is asked
  for "close-mic, dry, short, no reverb tail" (the game adds the space) and effects "no music".
- **One loudness.** Each one-shot's loudest 0.4 s is brought to its level, with peaks under -1 dB: soft ticks at -19
  to -20 dB, ordinary sounds at -14 to -16, the big moments (a burst, a boom, a rare reveal) at -11 to -12. Loops sit
  at -19 to -20, songs at -18. The interface's clicks are quieter than the game's: hover -27, press -20, buy -16.
- **Volumes in the game** from 0.4 (a tick) to 1.1 (the luck slam). The dice land at 3.5: the reference game's
  designer asked "the dice sounds have to be louder".
- **Life in repeats:** a sound with takes `_1`, `_2` plays a different one each time; a stick's pluck rises two
  semitones a stick; a click's pitch moves 0.96 to 1.04; hover sounds at most every 0.06 s; at most four of one sound
  at once.
- **Groups and sliders** (Roll Up Animals): Master 100, Music 70, then one slider a group at 100 (Rolling; Bullies;
  Cannon and chute; The pop; Mutations and rarities; Alphas; Visitors, stampedes and weather; Other balls; Wheel and
  home), Interface clicks 80, Other players' sounds 80, and Mute when unfocused on. Pictures:
  `references/sound/settings-sound-desktop.jpg` and `settings-sound-phone.jpg`.
- **The music plan:** at home, a cheerful lobby song (a licensed track there, 0.4); on a ball, a fast "fever" song the
  whole run, louder during FEVER (1.35 times); during a stampede its own drum song with the herd's rumble under it;
  **nothing** from the ball landing through the dice and the hatch, then the lobby song fades back. Songs crossfade
  over 1.2 s, cut in 0.3 s for a reveal, and a song left pauses where it was.
- **How big games play music** (Unbox An Animal's research): several songs for the plain moments, shuffled, each
  played twice through before the next; a song of its own for each tense moment (carrying a prize, a chase, an
  event); the same song ducked under a reveal or an announcer, and muffled (a low-pass) while a window is open or the
  player is knocked down.
- **Tonal sounds share one scale.** BreedASlime retunes every reward ting to G major pentatonic, so any two played
  together agree; a generator will not hit a pitch when asked.
- **When silence is better:** under a reveal (the dice, the egg cracking, the hatch), whose own sounds and the "1 IN
  N" carry it; and for the moment between landing and the reveal. A sting (a mutation, a rarity) plays over the
  song instead of a second song.

The whole reference set, moment by moment, with every prompt: `references/sound/README.md` and
`references/sound/manifest.example.json`.

## How to make it

### 1. The interface's ten sounds (no credits)

`new_game.sh` copies `art/sound/ui/`: the ten finished files, their manifest and `fetch_and_level.py`.

| Id | When | Volume |
|---|---|---|
| `open` | a window opens | 0.7 |
| `close` | a window closes | 0.6 |
| `press` | a button goes down | 0.6 |
| `release` | a button comes back up | 0.6 |
| `hover` | the pointer lands on a button | 0.35 |
| `tab` | a tab, a chip, a switch between windows | 0.6 |
| `buy` | a price is pressed | 0.8 |
| `claim` | a reward is claimed | 0.8 |
| `refuse` | a disabled button, not enough cash | 0.6 |
| `success` | the purchase pop-up | 0.9 |

They were made for Unbox An Animal (ElevenLabs `eleven_text_to_sound_v3`, one take each, 17 credits each),
cut to their first event or trimmed, and levelled by `art/sound/ui/fetch_and_level.py` (ffmpeg). Upload them:

```bash
python3 tools/ui_sound_upload.py          # uploads what changed, writes src/shared/UISounds.luau
```

`Client/UISound` plays them in their own sound group, by Master times Interface clicks.

### 2. Write the game's list

Walk the game's loop moment by moment and write each sound into `art/sound/game/manifest.json` (the starter's file
explains itself; `references/sound/manifest.example.json` is the full reference list, with `_fields` saying what each
field is):

```json
{"id": "dice_land", "pack": "pop", "use": "each die lands",
 "prompt": "One plastic die landing on wood, single crisp clack, close-mic, dry, no music",
 "duration": 0.5, "db": -15, "v": 3.5}
```

- **A pack is a purpose** (the ball rolling, the pop, the wheel and home) and has a group, the slider it follows:
  `"packs": {"pop": {"group": "Pop", "first": true}}`. `first` packs are fetched before the rest. Add the group to
  `GROUPS` in `Client/Sfx` and a `vol<Group>` slider in `Client/UISettings` in the same change. The starter ships two
  groups, World (`volWorld`) and Rewards (`volRewards`); rename or add to them as your game's packs need.
- **Loops** (`"loop": {"fade": 0.4, "db": -20, "flatten": [0.5, 0.5]}`) are files of their own: rolling, wind, a
  stampede's rumble, a drum roll.
- **A prompt** says what the sound is, what it is made of, its character, then how it is recorded: "close-mic, dry,
  short, no reverb tail", "no music" for an effect, "steady and constant, no start and no end" (or "seamless") for a
  loop. Ask for the shortest duration that holds the sound (0.5 to 2.5 s for most).
- **Takes of one sound** are `name_1`, `name_2` (played by `name`). Two or three are enough for a sound heard a
  hundred times a minute; one for everything else.
- **Reuse before making:** the 114 takes in `references/sound/takes/` cost nothing to reuse (copy the file into
  `art/sound/game/raw/` and its line into the manifest).

Then see what it will cost:

```bash
python3 tools/eleven_sfx.py list        # made, still to make, planned credits; says when it needs a yes
```

### 3. Make the takes (credits)

Two ways, each one take a sound:

- **Through the ElevenLabs connector** in a Claude session (how the reference games did it): a sound-effect node
  (model `eleven_text_to_sound_v3`, one generation, the manifest's prompt and duration); a song with the music model
  (`eleven_music_v2_5`, instrumental). The call returns when the take starts; read the finished takes afterwards with
  the connector's list of generations, once, and save them before their signed links expire:
  ```bash
  python3 tools/eleven_sfx.py fetch dice_land='<signed link>' size_up='<signed link>'
  ```
- **Through the API** with your user's key ([Setup and keys](01-setup-and-keys.md)):
  ```bash
  python3 tools/eleven_sfx.py make dice_land size_up       # one take each into art/sound/game/raw/
  python3 tools/eleven_sfx.py make <ten or more ids> --yes-batch <count>   # only after the user's yes to that count
  python3 tools/eleven_sfx.py music lobby                  # one song into art/sound/game/raw_music/
  python3 tools/eleven_sfx.py credits                      # what is left
  ```
  It marks each sound "sent" in the manifest before calling, never sends a sound twice (`--again` only when your user
  asked for that sound again), and stops at the first error. This route was written for the folder and not run by
  the reference games: make one take first and check it.

What the reference games really paid: the interface sounds 17 a take; Roll Up Animals' 74 effects 180 credits in all
(1 to 8 a take, about 1.6 a second asked for); its songs about 7.5 a second (60 s 450, 15 s 112, 45 s 337); Dive Off
Cliffs' 8-second wind 27. Its plan had guessed 585 for the effects and 1,650 for the songs; it spent 180 and 899.

### 4. Shape them

```bash
/usr/bin/python3 art/sound/game/level.py            # every pack, the loops and the songs
/usr/bin/python3 art/sound/game/level.py pop loops  # only these
```

`level.py` (needs numpy and ffmpeg) cuts each one-shot's silence, levels it to its `db`, holds peaks under -1 dB, fades
it in and out, finds its `hit` (the moment it lands), and joins a pack's one-shots into `out/pack_<pack>.flac` with
0.35 s between them; loops get a crossfaded seam; songs get the best loop point found by comparing their bars. It
writes `shaped.json` (each sound's file, start, length, hit, volume, group) and lists any sound whose take is missing.
The same takes always give the same files, so nothing is uploaded twice. Per-sound fixes live in the manifest: `cut`
(keep a part of the take), `join` (pieces of it), `reverse`, `gate`, `take` (another file's name).

### 5. Upload them

```bash
python3 art/sound/game/upload.py          # first packs first; stops at the first refusal and says why
python3 art/sound/game/upload.py --write  # only rewrite src/shared/GameSounds.luau
```

Each pack, loop and song is one Audio upload (Roblox allows 100 audio uploads a month to an ID-verified account, 10
otherwise). `GameSounds.luau` gives each sound `{ id, v, hit, len, from, to, loop, group, first }`: a one-shot plays
from `from` to `to` of its pack.

### 6. Play them

- `Client/Sfx` (the starter's): `Sfx.play(name, opts)` in your ears, `Sfx.at(name, where, opts)` at a place,
  `Sfx.loop(name, where, opts)` returns a handle (`set(volume, pitch)`, `stop(fade)`). `opts.sync` starts a sound so
  its `hit` lands at a moment (a boom on an animation's frame); `opts.others = true` for what another player did
  (their slider, heard at their place). A sound of your own is also felt on a phone ([haptics](11-settings-keys-haptics.md)).
- `Client/UISound`: the kit's buttons and windows call it; nothing to wire by hand.
- **Music:** copy `references/sound/Music.example.luau` to `src/client/Game/Music.luau` (Roll Up Animals' music module
  made general), add it to `Client/Game/Main`'s list, and set `Music.decide` to your game's rule (which song now, and
  its lift); call `Music.silence()` at a reveal's first frame. A song is a `mus_<name>` entry in `GameSounds`.
- Test with `Quiet` off, the game's music on, at Master 100 ([Studio and sync](02-studio-and-sync.md)).

### 7. Music: licensed or made

- **A licensed song.** Roblox licenses a music library (APM Music's tracks, in the Creator Store's audio under
  Roblox's own publisher accounts) for use in every experience. Using one is your user's decision: ask in chat, name
  the track, and only after the yes put its public id in the manifest's `licensed` list
  (`{"id": "lobby", "asset": <id>, "v": 0.4, "group": "Music"}`). It is never uploaded. Give it a fallback: the music
  module plays the game's own song if the licensed one has not loaded in 12 seconds (taken down, moderated, blocked).
  Roll Up Animals' lobby plays one (the designer's choice, to match a sibling game).
- **A made song** (the original route): one ElevenLabs music take, instrumental, written like an effect's prompt
  ("Bouncy upbeat cartoon game music, playful marimba and plucked strings over a light bouncy drum groove, cheerful and
  catchy, steady medium-fast tempo, instrumental, loops evenly with no ending"). 30 to 60 seconds is enough, since
  `level.py` finds its loop: about 225 to 450 credits a song. A fever song can be 15 seconds (about 112). Check
  each "instrumental" take with a transcription: it must have no words.
- Never a song from another game, a film or a chart, and never a copy of a known tune "in the style of".

## References

- `art/sound/ui/` (the ten sounds, `manifest.json`, `fetch_and_level.py`), `tools/ui_sound_upload.py`.
- `art/sound/game/manifest.json` (the starter list), `art/sound/game/level.py`, `art/sound/game/upload.py`,
  `tools/eleven_sfx.py`, `tools/with_lock.sh` (wrap `upload.py` when several sessions add sounds).
- `references/sound/README.md` (the reference set by moment), `manifest.example.json` (every prompt and level),
  `takes/` (114 reusable takes), `Music.example.luau`, `settings-sound-desktop.jpg`, `settings-sound-phone.jpg`.
- `starter/src/client/Sfx.luau`, `UISound.luau`, `UISettings.luau`.
- The VFX part's sound guide for move sounds: [`../../vfx-sfx-animation/SKILL.md`](../../vfx-sfx-animation/SKILL.md).

## Before calling it done

- [ ] Every sound the game plays is a line in the manifest with its prompt (or where its take came from), and every
      line the game plays has a take; `tools/eleven_sfx.py list` shows nothing "sent, no file".
- [ ] The credits spent are in `PROGRESS.md`, and any batch of 10 or more had the user's yes first.
- [ ] `level.py` ran clean and `upload.py` finished; `GameSounds.luau` and `UISounds.luau` were written by the tools.
- [ ] Every group has a slider; Master, Music, Interface clicks, Other players' sounds and Mute when unfocused work.
- [ ] The music follows the plan: the right song at each place, a crossfade, silence under every reveal, and the
      licensed song (if any) has the user's yes and a fallback.
- [ ] Someone listened to the loop once with music on: nothing too quiet (the dice), too loud, clipped or late.
- [ ] The console has no "doesn't have access permission" or failed sound loads.

## Mistakes that already happened

| What happened | Why | What to do |
|---|---|---|
| The reference game's designer said "the dice sounds have to be louder" after trying it | the sounds had been checked by their levels, not by ear (the sound step's own report said no one listened) | listen before calling it done; the dice now play at 3.5 |
| Every die landed with a plain clack and no ding in Roll Up Animals' copied hatch, until the designer asked for one | the sibling's hatch sounds were copied, but this game already had its own `dice_land`, so the sibling's take with the ding never came over | when copying a scene's sounds, check each name is not already taken; the sibling's take came in as `dice_ding` |
| The cannon's strain take came out loudest first and dying away, the opposite of a build-up | the model gave the sound backwards for the moment | `"reverse": true` in the manifest plays it backwards, building into the boom; no second take was bought |
| The credit plan was three times what was spent (585 planned, 180 spent on effects; 1,650 planned, 899 on songs) | the plan was made from guesses before any take had been charged | plan at 17 a take and 7.5 a second, then write the real figure |
| Fifteen of Unbox An Animal's takes have no prompt left | its manifest kept only generation ids | keep the prompt beside every take in the manifest |
| The sound scripts failed with "No module named numpy" | Homebrew's `python3` came first and has no numpy | run them with `/usr/bin/python3` (or a Python that has numpy) |
| The designer had to ask for no music under the dice and the hatch | the first music plan did not say what plays during a reveal | silence under every reveal is the default now |
