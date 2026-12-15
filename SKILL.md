---
name: nav-roblox
description: Build whole Roblox games in the bright, studded toy look of Roll Up Animals, and every part of one. Covers game design and the bible, a Rojo starter kit, saves and server security, the economy, GUI and HUD, settings and haptics, 2D pictures with the Codex CLI, block and Meshy models in Blender with studs and palette colours, maps with huge themed walls, lighting and sky, sound and music with ElevenLabs, Roblox Studio through the MCP, uploads through Open Cloud with your own key, store art, testing and release. Also VFX, power, attack and boss effects, hit feel, sound effects for moves, character animation (Surge), and creature, boss and pet animation (Blender). Also new Roblox game ideas: what game to make next, what is viral, trending or growing on Roblox, brainstorming or pitching an original game, finding a good space or genre to get into. Use it for any Roblox game job, from a whole new game to one window, button, HUD, animal, model, zone, map, light setting, sound, song, upload, Studio task or game idea.
---

# Nav Roblox: make Roblox games like Roll Up Animals

This folder teaches you to build a complete Roblox game the way **Roll Up Animals** was built: a bright, chunky,
studded toy world, a train-collect-rebirth loop a 12-year-old can't put down, an interface of loud plastic buttons
over a quiet see-through window body, animals built in Blender by script, and everything uploaded and wired up
without anyone doing it by hand. Roll Up Animals is the worked example on every page. It shows the quality to aim
for. It does not limit what you build.

It has three parts. Read the entry of the part you need before you start.

| Part | Entry | What it covers |
|---|---|---|
| **Game building** | [`game-building/GUIDE.md`](game-building/GUIDE.md) | Everything to make the game: setup and your own keys, Studio, uploads, code and saves, economy, design and the bible, tutorial, monetization, GUI and HUD, settings, Codex pictures, store art, block and Meshy models, studs and colour, maps and big walls, lighting, sound and music, testing and release, the working rules |
| **VFX, SFX and animation** | [`vfx-sfx-animation/SKILL.md`](vfx-sfx-animation/SKILL.md) | Effects, hit feel, the sounds that go with effects and moves, character clips (Surge), and animal, creature and boss clips (Blender) |
| **Game ideas** | [`game-ideas/SKILL.md`](game-ideas/SKILL.md) | Finding an original idea that can go viral, ending in a one-page brief that the bible is written from |

## Where to start

| The request | Go to |
|---|---|
| "Give me a game idea", "what should I make next", "what's trending" | `game-ideas/SKILL.md`, then come back here with its `brief.md` |
| "Make a new game" (with an idea or a brief) | `game-building/GUIDE.md`, "A new game, start to finish" |
| First time on this computer, or a tool or key fails | `game-building/manual/01-setup-and-keys.md` |
| A window, button, HUD, menu or screen | `game-building/manual/10-gui-and-hud.md` (pictures: `12-pictures-with-codex.md`) |
| Settings, key bindings, phone vibration | `game-building/manual/11-settings-keys-haptics.md` |
| An animal or any model | `game-building/manual/14-models-block.md` or `15-models-meshy.md`, with `16-studs-color-texture.md` |
| A map, zone, lobby, walls, plot or props | `game-building/manual/17-world-and-maps.md` |
| A steal game, or anything "like Steal a Ride": a line of areas, a spawn yard of pens, a bench press, a chase home | `game-building/games/steal-a-ride.md` |
| A base or plot "like the crates game" (Unbox An Animal, Collect Animal Crates): the plot layout, the pen, signs, fences that upgrade | `game-building/games/unbox-an-animal.md` |
| Lighting, sky, the look of the air | `game-building/manual/18-lighting-and-sky.md` |
| Music, interface sounds, game sounds | `game-building/manual/19-sound-and-music.md` |
| An effect, an attack, a hit, a sound for a move, any animation | `vfx-sfx-animation/SKILL.md` |
| Anything in Studio | `game-building/manual/02-studio-and-sync.md` |
| Uploading a model, picture or sound | `game-building/manual/03-uploads-open-cloud.md` |
| Numbers, prices, odds | `game-building/manual/06-economy-and-numbers.md` |
| Robux products and passes | `game-building/manual/09-monetization.md` |
| Icon and thumbnails | `game-building/manual/13-store-art.md` |
| Before calling anything done, or publishing | `game-building/manual/20-testing-and-release.md` |

The full list of chapters, tools and references is in `game-building/GUIDE.md`.

## The precedence rule: whose look wins

Your user may give you their own references: pictures, videos, a game they like, a sketch. This folder must never
talk you out of them. Decide in this order:

1. **The user's words.** What they asked for, as they said it.
2. **The user's references.** Match what they show you. Do not "fix" it back to this folder's look. If they show
   thin flat outlines, build thin flat outlines, even though this folder uses thick black ones.
3. **This folder's RULES.** These always hold, whatever the references look like. Each chapter lists them under
   "Rules (always)": how things are made (by script, from the kit, uploaded through Open Cloud), where ids and
   numbers live, server authority, no words inside pictures, checked on a phone and a computer, nothing published
   without a yes. They are about building it well, not about how it looks.
4. **This folder's LOOK.** Each chapter lists it under "The look (default, a reference overrides it)": Roll Up
   Animals' colours, font, stud strength, proportions, wall heights. Use it whenever the user gave no reference for
   that thing. It is the bar to reach, not a cage.

How to follow a reference well:

- **Study it before building.** Write down what you measure: colours as hex values, outline weight, corner radius,
  proportions, how many studs, where each thing sits on screen. Keep this as a short reference sheet in the game's
  `docs/` folder (for example `docs/UI.md` or `docs/ART.md`). Pick up an exact number wherever the reference gives
  one.
- **Build to match, then compare.** Put a picture of your build beside the reference at the same size, and keep
  going until a stranger couldn't tell which style is which.
- **Fill gaps from this folder.** Where the reference says nothing (it shows a shop, but no settings window), take
  this folder's look and bend it to sit with the reference. Never mix two styles on one screen.
- **A reference can't break a rule.** If it bakes words into a picture, draw the words as a real text label styled
  to match, and tell the user why. If it shows a style you can't make from a script, say so and offer the closest
  you can make.
- **A reference covers what it shows.** A GUI reference changes the GUI, not the models. A model reference changes
  the models, not the map. Everything else keeps this folder's look unless the user says otherwise.
- **Copy the look, never the files.** A reference game's pictures, icons, models, sounds, music, names and words are
  never copied into the user's game. Make your own that look like them.

## The rules that hold everywhere

These are the short form. Each chapter gives the full rules for its area, with the reasons.

1. **The user tests, you build.** Never take over the user's screen. Build, upload, load into Studio, play it
   yourself through the Studio MCP, and report with pictures.
2. **Ask before anything public or paid** (list below). Saving the place is fine; publishing is not, without a yes.
3. **Your user's own keys.** Every tool reads the key from the environment, a private file or the macOS Keychain
   (`game-building/manual/01-setup-and-keys.md`). Never print, log, commit or paste a key. A 401 or 403 means a
   missing scope or experience: report exactly which one, and stop.
4. **Ids live in config.** The universe and place ids go in `config/roblox.json`, asset ids in config files and
   generated modules. Never type an id into code, and never use another game's ids: every model, picture and sound
   is uploaded again for each game, as that game's owner.
5. **Every model comes from a Blender script and a spec**, never by hand. Studs live in the texture, never in the
   mesh. A mutation or variant is its own model, never a tint.
6. **Every button, frame and HUD element comes from the kit** (`UIKit`, `UIParts`, `Windows`), never styled one at
   a time. One font family. No words or digits inside pictures.
7. **2D pictures come from a script-driven image job** (the Codex CLI by default), one job at a time, two tries at
   most per picture, every raw file kept.
8. **Numbers live only in `config/economy.json`.** A generator writes the Luau module from it, and a simulator must
   pass after every change. A "1 IN N" shown to players is computed from config, never typed.
9. **The server decides** money, rolls, rewards, what touches what, and who owns what. Every remote has typed
   arguments, a rate limit and bounds. The client asks and draws, and never sends an amount.
10. **Saved before shown.** A reward is rolled and saved before its show plays, and what is shown is what was
    given.
11. **Scripts are never edited in Studio.** Code is written in files and synced in, checked by checksum.
12. **Done means seen working:** a playtest of the main feature, a clean console, and a picture at a phone size and
    a computer size of anything new on screen.
13. **Spend credits wisely.** ElevenLabs, Meshy and Codex spend the user's credits: write the list before a batch,
    make nothing the game won't use, use the cheapest setting that meets the standard, and never re-send a call that
    failed or timed out (look for its result; it may already be charged). Real money is never spent.
14. **Original work only.** Nothing from a film, show, other game or brand. Make it look like a reference, never
    copy it.
15. **Write it down.** The game's `BIBLE.md` says what the game is, `PROGRESS.md` logs every finished step, and every
    decision the user makes goes in `CLAUDE.md` with the date and their words.

## Never without the user's yes, every time

A publish. A Robux product or its price. The game's public name. Thumbnails or the icon going live. Anything
public in words. Using a licensed music track. Who can play the game. Any real money. Ask in chat first, show
exactly what will happen, and wait for a clear yes.

## When something is missing

If this folder doesn't cover what you need, use the Studio MCP's own Roblox skills and best practices
(`list_roblox_skills`, `get_best_practices`) and Roblox's documentation. Then hold the result to the rules above.
If a tool here is broken or out of date, fix the copy in the game's own `tools/`, and say so in `PROGRESS.md`.
