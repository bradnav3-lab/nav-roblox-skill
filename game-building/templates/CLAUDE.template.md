# <Game Name>: rules for every session

<!--
How to fill this in (delete this comment when done):
- This file says HOW to work on this game. Every session reads it first and follows it exactly.
- "The user's decisions" is written the moment a decision is made: the date, their exact words in quotes, and what it
  means for the build. Never change one without asking the user. If a later request seems to clash with an older
  decision, ask which wins.
- Where you had to read the user's words one way, write "read this way:" and the reading, so they can overrule it.
- Fill the <...> parts. Keep the hard rules; add the game's own below them, numbered.
- No key, token or secret ever goes in this file. Ids live in config/roblox.json, never here.
- The skill folder these rules come from: the Nav Roblox skill, game-building/ (its GUIDE.md and manual/).
-->

A Roblox game ("<Game Name>" is the working title). <One line: what the player does, what grows, what they get.>

- `BIBLE.md` says WHAT the game is. Read it before changing anything.
- `PROGRESS.md` says where the build stands, newest first.
- `BUILD_STEPS.md` says how the build is cut into steps, one session a step.
- This file says how to work here.

**Status on <YYYY-MM-DD>:** <which build step or round is done and checked, what is saved (place version), what is
published (nothing until the user says yes), and what waits for the user.>

## The user's decisions

Written with the date and their words, and never changed without asking.

- **The brief** (the user, <YYYY-MM-DD>): *"<their words>"*. <Or: the game-ideas brief, game-ideas/runs/<run>/brief.md,
  picked by the user on <date>.>
- **Who decides, and with what** (the user, <YYYY-MM-DD>): *"<their words>"*. So:
  - design choices are the session's, each written in `BIBLE.md` where the user can overrule it;
  - <the references they gave, and what each covers (a GUI reference changes the GUI only)>;
  - <the tools and services they allowed>.
- **Credits** (the user, <YYYY-MM-DD>): *"<their words on spending ElevenLabs, Meshy and Codex credits>"*.
- **Testing** (the user, <YYYY-MM-DD>): *"<how much testing they want per step>"*.
- **<Round N>** (the user, <YYYY-MM-DD>, after trying the build; their whole message): *"<their words>"*. The questions
  asked that day, and the option they picked in each:
  - **<question>:** *"<their pick>"*. <What it means.>

  Read this way (each can be overruled):
  - <a reading of their words, and what it means for the build>.

**"On your own" does not cover** (each is asked in chat first, every time): a publish; a Robux product or price; the
public name; thumbnails or icons going live; anything public in words; using a licensed music track; who can play
the game; spending real money. Another game's folder or place is not asked about at all: it is never written to or
opened from here (rule 6).

Everything else in the bible is a session's choice. Change one only by writing the change and its reason into the
bible, and list it in `PROGRESS.md` so the user can see it.

## Hard rules

1. **The user tests; sessions build.** The user does nothing by hand, and no session takes over the user's screen.
   A session builds, uploads, loads into Studio and reports, with pictures.
2. **Publishing asks.** Ask in chat before each publish. Saving the place is fine. `save_place` answering
   "NotNeeded" is not proof of a save.
3. **Uploads only through Open Cloud** (`tools/opencloud.py`), with the user's own key, read at run time from
   `ROBLOX_OPEN_CLOUD_KEY`, else `~/.config/roblox/opencloud_key` (mode 600), else the macOS Keychain service
   "Roblox Open Cloud". Never print, log, commit or paste the key. A 401 or 403: report exactly which scope or
   universe is missing, and stop. Never Studio's Import 3D, never the Creator Dashboard by hand, never an id typed
   into code.
4. **Ids live in `config/roblox.json`** (`universe_id`, `place_id`, `owner_user_id`, and `creator_group_id` if a
   community owns the game). While an id is 0 every universe call refuses. Confirm the ids against the Studio that
   is open before the first upload. Never point this project at another game.
5. **Never another game's asset ids.** Every model, image and sound is uploaded again for this game, as this game's
   owner. A model uploaded by a personal account cannot be loaded in a community's game. The one shared asset is the
   public stud tile (`rbxassetid://10509831729`, normal map `rbxassetid://10509831753`).
6. **Never edit another game's folder.** <List the user's other game folders here.> They are read and copied from,
   never written to. Their places are never opened from here.
7. **Credits.** ElevenLabs, Codex and Meshy spend the user's credits. <Their rule, from the decisions above.> The list
   is written before a batch, nothing is generated that the game will not use, the cheapest setting that meets the
   standard is used, and every batch's count and cost goes in `PROGRESS.md`. When a service is out, stop that work and
   say so. Real money is never spent. A call that failed, timed out or is slow is never sent again: look for its
   result first. An ElevenLabs take is made once. Two Codex jobs in a row that deliver nothing means the usage limit.
8. **Every Robux product and price is shown to the user before any is created.** Until then every product id is 0
   and the shop says SOON.
9. **Every model comes from a Blender script and a spec,** never by hand, through `tools/one_blender.sh`. Two Blender
   jobs at most at once, one render at a time, never a video, on a small machine. Studs are never modelled. A
   mutation is its own model, never a tint. A Meshy model is kept whole, recoloured flat and bright, given modelled
   eyes and soft bones in Blender (never Meshy's rig), and fails its build if the skin stretches. Colour comes from a
   palette grid, baked with the studs into one texture.
10. **Every button, frame and HUD element comes from the kit,** never styled by hand. One font, <Montserrat Black>.
11. **2D pictures are Codex's job,** except the few textures drawn by script. Codex never draws words or digits. One
    job at a time, every raw kept, two tries at most per picture.
12. **Numbers live only in `config/economy.json`.** `python3 tools/gen_config.py` writes the shared config module,
    never edited by hand. `python3 tools/sim_economy.py` must print `ALL TARGETS OK` after every change.
13. **The server decides** money, rolls, rewards, what is caught and who holds a prize. The client asks and draws.
    Every remote has typed arguments, a rate limit and bounds, and the client never sends an amount.
14. **Saved before shown.** A reveal is rolled and saved before its show plays, and what is shown is what was given.
    A number printed as "1 IN N" comes from the config and is never typed in.
15. **Original work only.** Nothing from any film, show, game or brand, and no Italian brainrot. <The famous ancestor
    of this game's mechanic, and what is never taken from it (BIBLE.md 2.4).>
16. **In the world:** everything can be run through except the ground, the edge walls, machines, shops and boards.
    Nothing goes see-through. Nothing is shown before it is loaded. No effect hides the player. No red warning
    circles, no beams, no name boards. Shops and machines are walk-in rings; signs are clicked; where a prompt is
    needed it is Roblox's own.
17. **No Robux window opens unless the player pressed a button with a price on it.**
18. **No global announcements.** Nothing a player does or wins is told to another server. Likes and favourites are
    never rewarded.
19. **Analytics:** one module calls AnalyticsService; ten funnels at most; fixed event names with never a number or a
    rarity in one; the owner's accounts and Studio send nothing.
20. **Scripts are never edited in Studio.** Code goes in with `tools/studio_sync.py`, checked by checksum. Studio work
    goes through the Studio MCP, and only on the Studio whose place id matches `config/roblox.json`. Hold
    `tools/studio_lock.sh` for one batch at a time, and never while in Blender.
21. **A dated entry in `PROGRESS.md` for every finished step,** in the form at the top of that file.

<22 and on: this game's own rules.>

## Where things come from

The skill folder's `game-building/` part holds the manual, the tools, the art scripts and the starter this project
was made from. Read the chapter before the work:

| Need | Chapter (game-building/manual/) |
|---|---|
| Keys, Studio, sync, uploads | 01, 02, 03 |
| Code layout, saves, remotes, security | 04, 05 |
| Numbers and the simulator | 06 |
| The loop, the systems, the bible | 07 |
| The first minute and the lessons | 08 |
| Robux | 09 |
| Interface, settings, pictures, store art | 10, 11, 12, 13 |
| Models, studs and colour | 14, 15, 16 |
| World, lighting | 17, 18 |
| Sound and music | 19 |
| Testing and release | 20 |
| How a build is run | 21 |
| Effects and animation | the skill folder's vfx-sfx-animation part |

<Add a row for anything copied from the user's other games: what, from where (read only), and what changes in the
copy. Never copy their ids.>

Instance prefix: `<PREFIX>_` (fill in the one given to new_game.sh). Rojo project: `MyGame`. Tool versions: from
`rokit.toml` (<rojo, selene, StyLua, luau-lsp, lune versions>).

## Working on it

- **After every change to code:** `tools/lint.sh` (StyLua, selene, the Rojo sourcemap and `luau-lsp analyze`), all
  clean. `--!strict` everywhere but generated config.
- **Saves:** one module (`Data`) with a session lock, an autosave every minute, a save on leaving tried more than
  once, and `Data.update(player, fn)` as the only way to change a save. A failed load on a live server kicks instead
  of writing an empty save.
- **Purchases** are granted only in `ProcessReceipt`, saved before the grant is confirmed, and never tested with a
  real prompt: use a fake receipt.
- **Done means seen working:** a playtest through the Studio MCP of the step's main feature, a clean console, and a
  picture at a phone size (844 x 390) and a computer size (1920 x 1080) of anything new on screen, looked at. The five
  interface sizes (844 x 390, 1280 x 592, 1024 x 768, 1920 x 1080, 2560 x 1080) are checked in the last pass.
- **Test switches** go on Workspace during play and never into the saved place.
- **New art** is tried in a separate lab place before the real one.
- **Before any publish:** a review of the server code, and the release checklist (the place's name, Roblox's content
  questions with digital purchases and paid random items declared, who can play, the server size).

## Things that have bitten other games

- A test save was once written over a real one: work out the save key once, at load, and keep it.
- `execute_luau` has its own `require` cache: read attributes and interface text, or use a QA bridge. It times out
  on waits much over a minute.
- Screenshots miss Roblox's purchase box and BillboardGuis, and land 1.5 to 2 seconds late.
- The creator owns every pass, so the owner's own save never looks like a new player's.
- A switched-off ScreenGui keeps a stale size, and the bug shows only on a real phone. Never fade a window with a
  CanvasGroup.
- No comment lines inside a `Products.luau` entry: the product tool reads it line by line.
- Frame rate is never judged while Studio is behind other windows.
- An analytics field with a comma and a slash in it arrived blank. Plain words only.
- Studio may have no DataStore access (GetAsync answers "Studio access to APIs is not allowed"): `Data` falls back
  to a save in memory, so every playtest starts fresh, and saves can be tried only live, on a stand-in store, or
  after the user turns on Studio access to API services.
- Exact screen sizes for screenshots: add a custom device to `StudioDeviceSimulatorService` during play, and remove
  it afterwards (custom devices are kept on disk).
- Two players on one machine: `StudioTestService:ExecuteMultiplayerTestAsync(2, ...)`.

<Add this game's own as they happen.>
