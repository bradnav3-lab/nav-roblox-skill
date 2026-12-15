# Game building: the guide

This part of the folder holds everything needed to build a whole Roblox game like **Roll Up Animals**, except
effects and animation (those are in [`../vfx-sfx-animation/SKILL.md`](../vfx-sfx-animation/SKILL.md)) and finding
the idea (that is [`../game-ideas/SKILL.md`](../game-ideas/SKILL.md)).

Read the root [`../SKILL.md`](../SKILL.md) first: its precedence rule (the user's words, then the user's
references, then this folder's rules, then this folder's look) decides every choice below.

## What is in here

| Path | What it is |
|---|---|
| `manual/` | 21 chapters, one per area, each in the same shape: rules (always), the look (default), how to make it, references, a done checklist, and the mistakes that already happened |
| `references/` | Pictures of the finished reference game and its pipelines' output, each folder with a `README.md` saying what to look at: `gui/`, `models/`, `world/`, `sound/`, `code/`, `design/` |
| `starter/` | A Rojo starter project: the UI kit, saves, remotes, purchases, analytics, settings and a tiny sample loop. It lints clean. A new game starts as a copy of it |
| `tools/` | Scripts a game project runs from its own `tools/` folder: uploads, Studio sync, config and economy, Codex pictures, world and animal generation, sounds |
| `art/` | Blender and picture scripts a game project runs from its own `art/` folder: block and Meshy animal builders, the stud kit, world pieces and walls, picture processing, sound levels |
| `games/` | Two more games built this way: **Steal a Ride** (the whole game, its one-line map, the spawn-yard lobby and the pens) and **Unbox An Animal** (its beach plot row, one plot front to back, and the seven fences rebirths build). Start at `games/README.md` |
| `templates/` | A game's `BIBLE.md`, `CLAUDE.md`, `PROGRESS.md` and build-step plan, ready to fill |
| `new_game.sh` | Makes a new game folder from `starter/`, `tools/`, `art/` and `templates/` |

## A new game, start to finish

Each step names the chapter to read before doing it. A step is done when its chapter's checklist passes.

| # | Step | Read |
|---|---|---|
| 0 | **Set up the computer once:** Studio and its MCP, rokit, Python, Blender, the Codex CLI, and your user's own Roblox Open Cloud, ElevenLabs and Meshy keys | [01](manual/01-setup-and-keys.md) |
| 1 | **The idea.** Run the game-ideas part to get a picked idea and its one-page `brief.md`. If the user already has an idea, their words are the brief | [`../game-ideas/SKILL.md`](../game-ideas/SKILL.md) |
| 2 | **Ask before building.** Ask the user the questions whose answers change what gets built (the loop, the theme, the look and any references, who owns the game). Write each answer into `CLAUDE.md` with the date and their words | [21](manual/21-working-rules.md) |
| 3 | **The bible.** Write `BIBLE.md` from the brief: the loop, the systems, the zones, the look, the sound, the money, the open questions | [07](manual/07-game-design.md), `templates/BIBLE.template.md` |
| 4 | **The project.** `./new_game.sh "<folder>" "<Game Name>" <PREFIX>`. The user creates the experience in the Creator Dashboard (the one step Open Cloud can't do) and adds it to their key. Put its ids in `config/roblox.json` | [04](manual/04-project-and-code.md), [01](manual/01-setup-and-keys.md) |
| 5 | **The numbers.** Write `config/economy.json` and a simulator for this game's loop. It must print ALL TARGETS OK before any system is built on the numbers | [06](manual/06-economy-and-numbers.md) |
| 6 | **The plan.** Cut the build into steps, one session a step, the grey-box loop first | `templates/BUILD_STEPS.template.md`, [21](manual/21-working-rules.md) |
| 7 | **The loop in grey.** The core loop working with plain parts: saves, remotes, the server deciding everything | [04](manual/04-project-and-code.md), [05](manual/05-saves-remotes-security.md) |
| 8 | **The interface.** HUD, windows, buttons from the kit, then their pictures from Codex, then settings and keys | [10](manual/10-gui-and-hud.md), [12](manual/12-pictures-with-codex.md), [11](manual/11-settings-keys-haptics.md) |
| 9 | **The models.** Block animals first, then Meshy ones for the giants and the fancy rare ones; studs and palette colours on all of them. New art goes into a lab place before the real one | [14](manual/14-models-block.md), [15](manual/15-models-meshy.md), [16](manual/16-studs-color-texture.md) |
| 10 | **The world.** The lobby, the zones, the plots, the huge themed walls with props against them, built from data out of kit pieces; then the lighting | [17](manual/17-world-and-maps.md), [18](manual/18-lighting-and-sky.md) |
| 11 | **Sound, music, effects and clips.** Interface and game sounds, the music, then the VFX and animation part | [19](manual/19-sound-and-music.md), [`../vfx-sfx-animation/SKILL.md`](../vfx-sfx-animation/SKILL.md) |
| 12 | **The first minute.** The tutorial and the first-time lessons, every one pointing with arrows | [08](manual/08-tutorial-and-onboarding.md) |
| 13 | **Coming back, and money.** Offline income, gifts, quests, boards, badges. Write the Robux list and show it to the user; nothing is created before their yes | [07](manual/07-game-design.md), [09](manual/09-monetization.md) |
| 14 | **The last pass and release.** All five screen sizes, a review of the server code, the release checklist, store art, and a publish only after the user's yes | [20](manual/20-testing-and-release.md), [13](manual/13-store-art.md) |

The user tries the game when the build is done (or whenever they ask). Their notes come back as a list. Handle it
as the next round of build steps, in the same way, and write their words into `CLAUDE.md` first.

## Every chapter

| Chapter | Read it when |
|---|---|
| [01 Setup and keys](manual/01-setup-and-keys.md) | the first time on a computer; a tool can't find a key; a 401 or 403 |
| [02 Studio and sync](manual/02-studio-and-sync.md) | anything in Studio: syncing scripts, playtesting, screenshots, saving the place |
| [03 Uploads with Open Cloud](manual/03-uploads-open-cloud.md) | uploading a model, picture or sound, and wiring its id into the game |
| [04 Project and code](manual/04-project-and-code.md) | starting the project; adding a system; the lint routine |
| [05 Saves, remotes and security](manual/05-saves-remotes-security.md) | touching saves, remotes, purchases or anything a cheater would try |
| [06 Economy and numbers](manual/06-economy-and-numbers.md) | any number, price, odds or pacing target; the simulator |
| [07 Game design](manual/07-game-design.md) | designing the loop and the systems; writing the bible |
| [08 Tutorial and onboarding](manual/08-tutorial-and-onboarding.md) | the first minute and the first-time lessons |
| [09 Monetization](manual/09-monetization.md) | passes, products, prices, the shop |
| [10 GUI and HUD](manual/10-gui-and-hud.md) | any button, window, counter, card or screen |
| [11 Settings, keys and haptics](manual/11-settings-keys-haptics.md) | the settings window, key bindings, controllers, phone vibration |
| [12 Pictures with Codex](manual/12-pictures-with-codex.md) | any icon, portrait or picture in the interface |
| [13 Store art](manual/13-store-art.md) | the game's icon and thumbnails |
| [14 Block models](manual/14-models-block.md) | a block animal, a block giant, a mutation look, the ball, the wheel, an egg |
| [15 Meshy models](manual/15-models-meshy.md) | a Meshy animal: generating it, then cleaning, colouring and rigging it in Blender |
| [16 Studs, colour and texture](manual/16-studs-color-texture.md) | the stud pattern, palette-grid colouring, eyes, the toy look |
| [17 World and maps](manual/17-world-and-maps.md) | the lobby, a zone, the walls, plots, shops, props, performance |
| [18 Lighting and sky](manual/18-lighting-and-sky.md) | Lighting, Atmosphere, Sky and post effects |
| [19 Sound and music](manual/19-sound-and-music.md) | interface sounds, game sounds, music, ElevenLabs |
| [20 Testing and release](manual/20-testing-and-release.md) | calling a step done; the last pass; publishing |
| [21 Working rules](manual/21-working-rules.md) | how a build is run: the bible, the log, sessions, credits, what needs a yes |

## Roll Up Animals in one page (the example every chapter uses)

**The game in one line:** you ride a giant sticky ball; everything smaller sticks and makes it bigger; roll it home
and pop it: the pile turns into cash, the dice roll, and your best animal hatches from its egg into your hands, to be
placed in your pen, where it earns for ever.

**The loop:** fire the cannon from your plot onto the hill → roll for 20 to 50 seconds, sticking animals and growing
→ the ball is FULL, ride the chute home → POP on the pad: cash, the luck dice, an egg hatch → place the animal in
your pen → run in the hamster wheel to raise Roll Power (and speed), buy a better wheel, ball or pen slot → fire
again. Walls with the next number on them gate the next zone. Twelve rebirths reset the run for a permanent boost.

**The world:** a lobby with the shops, five plots in a row, and a hill of eight themed zones stacked as cliffs (Sunny
Farm, Savanna, Jungle, Frozen Peaks, Desert, Dino Valley, Storybook Woods, Volcano). Huge themed walls run up both
sides of every zone and round the lobby, with big props standing against them. Each zone's back stays open so the
zones above stay in view.

**The creatures:** each zone has four herd animals (the Chick, Piglet, Sheep and Cow on the Farm), a giant alpha on a
shared clock, four rare animals that sometimes walk in sparkling, a visitor, and a stampede every 20 minutes. Six
mutation looks (Golden, Frozen, Lava, Storm, Rainbow, Galaxy) are each their own model. Most are block animals made
by script; the giants and the fanciest rare ones started in Meshy and were rebuilt in Blender.

**The look:** one toy line. Chunky, saturated, sunny and matte, covered in small studs. Interface surfaces are
rounded slabs with a thick black outline, a two-tone fill in one loud colour family, a light rim, a darker lip,
faint studs and a soft shine. Window bodies are see-through black so the coloured cards do the shouting. One font,
Montserrat Black, white with a black outline.

**The sound:** a calm licensed lobby song, a driving "fever" track the whole time a ball rolls, silence for the dice
and the hatch, and short bright interface sounds on every press.

**How it was built:** 21 build steps, one session a step, each checked by a main session; then three rounds of the
designer's notes. Every model came from a Blender script, every picture from Codex, every sound from ElevenLabs or a
licensed library, and every asset was uploaded through Open Cloud. Nothing was done by hand.

Pictures of all of it are in `references/` (start with `references/gui/README.md` and `references/world/README.md`).

## Tools at a glance

The full list, with what each one does and how to run it, is in [`tools/README.md`](tools/README.md) and
[`art/README.md`](art/README.md).
