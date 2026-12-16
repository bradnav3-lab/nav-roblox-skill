# 04. Project and code: the starter, Rojo and the kit

How a game's code is laid out and how it grows: the Rojo project in `game-building/starter/`, which folder holds
the server, the screen and the shared code, what each module of the kit does, how to add a system (a server module,
a client controller and a typed, rate-limited request), the names, `--!strict`, the lint routine, and which files
are generated and never edited by hand. Read it before writing the first line of a new game, and again before
adding any system. Saves and security are [05](05-saves-remotes-security.md); numbers are
[06](06-economy-and-numbers.md); windows and the HUD are [10](10-gui-and-hud.md); syncing into Studio is
[02](02-studio-and-sync.md).

## Rules (always)

**Where code comes from**

1. **Every game starts from `starter/`**, through `new_game.sh` (below). Never from a blank `rojo init`, and never by
   copying a finished game's folder: the starter is that kit with every game-only system taken out and every id at 0.
2. **Code lives in files.** It goes into Studio with `tools/studio_sync.py`, checked by checksum. A script is never
   edited in Studio: the next sync writes over the edit, and the repo stops being the truth. Sync named files when
   another session is working in the same folder; a bare sync pushes everything, half-finished modules too
   ([02](02-studio-and-sync.md)).
3. **Sync only with lint clean.** A type error in Studio becomes a runtime error on a phone.

**How code is written**

4. **`--!strict` on the first line of every file**, except the generated data modules, which start with
   `--!nocheck` (`EconomyConfig`, `GameSounds`, `AnimalAssets`). Strict mode is what catches a nil field, a typo
   in a name or a string where a number belongs before the game runs.
5. **No globals and no `_G`.** selene's `global_usage` is set to deny. Modules return tables and are required.
6. **The server decides; the screen asks and draws.** Money, rolls, rewards, what touches what and who owns what are
   the server's. The screen sends a request with what the player chose (which item, which slot), never an amount,
   a price or a result ([05](05-saves-remotes-security.md)).
7. **One request door.** Every request goes through the one `Action` remote and `Actions.on(kind, fn, rate,
   burst)`. A system never makes its own RemoteEvent or RemoteFunction. There are three remotes in all: `State`
   (the save's view, to one screen), `GameEvent` (a message, to one screen or all on this server) and `Action` (a
   request, from a screen).
8. **Numbers live only in `config/economy.json`** and reach code through the generated `EconomyConfig` and a pure
   rules module (`GameRules`). No price, chance or rate is typed into a `.luau` file
   ([06](06-economy-and-numbers.md)).
9. **Ids live only in `config/roblox.json` and the generated id modules.** Never type an asset, product or place id
   into code. The one shared asset is the public stud tile, `rbxassetid://10509831729` (normal map
   `rbxassetid://10509831753`).
10. **Generated files are never edited by hand.** Change the source and run the tool (table in section 7).
11. **Test switches and QA bridges exist only in Studio.** Each is made behind `RunService:IsStudio()` and lives on
    Workspace or in ServerStorage during play, never in the saved place.
12. **Every new system ends in the lint routine, then one playtest of what it adds** ([20](20-testing-and-release.md)).

**Names**

13. **The prefix.** Every instance and attribute the game makes starts with the game's prefix: `GAME_` in the
    starter, renamed by `new_game.sh` to the prefix you choose (`BUB_` for "Bounce Up Bugs"). This keeps the
    game's names apart from Roblox's and from any plugin's. Every `GAME_` name is renamed (`GAME_Remotes`,
    `GAME_HUD`, a bare `"GAME_"` in code) except two environment variables, `GAME_UNIVERSE_ID` and
    `GAME_ECONOMY_JSON`, which keep their names. Don't give a new environment variable the `GAME_` prefix, or it
    will be renamed too. The manual writes `GAME_` throughout: read it as your game's prefix.
14. **Modules** are PascalCase and named for what they are (`Upgrades`, `HUD`, `GameRules`). **Request kinds** are
    lower snake case, verb last (`upgrade_buy`, `sell_all`). **Answer kinds** are lowerCamelCase, past tense or a
    "No" (`upgradeBought`, `shopNo`). **Save fields** are short lowerCamelCase (`cash`, `upgrades`, `receipts`).
15. **Comments say why**, in plain sentences: what would break without the line, which bug it fixed and when.
    Write the date of a fix in its comment: the next session needs to know the line is load-bearing.

## The look (default, a reference overrides it)

For code, "the look" is its shape. A reference game's own layout can replace it only if the user asks.

| Thing | Default |
|---|---|
| Format | StyLua 2.5.2, tabs, 100 columns (`stylua.toml`) |
| Lint | selene 0.31.0 with `std = "roblox"` (`selene.toml`); luau-lsp 1.69.0 strict analysis |
| Rojo | 7.7.0, one project file, `default.project.json` |
| Tool pins | `rokit.toml`: rojo 7.7.0, selene 0.31.0, StyLua 2.5.2, luau-lsp 1.69.0, lune 0.10.5 |
| A server system | one ModuleScript in `src/server/Game/Systems/`, with `start()` and, if others need it first, `init()` |
| A client controller | one ModuleScript in `src/client/Game/`, with `start()`, listed in `Main.client.luau` |
| A window | one ModuleScript in `src/client/Game/Windows/`, which calls `Windows.register` in its `start()` |
| Pure rules | one ModuleScript in `src/shared/` that requires only config and other pure modules: no services, no instances |
| Settings in Studio | `StreamingEnabled` on (min 512, target 1024), `ClockTime` 13.5, `Brightness` 3, landscape, `WalkSpeed` 24, `JumpHeight` 7.2 (all in `default.project.json`; change them in the project file, never in Studio) |

## How to make it

### 1. Begin a project

```bash
cd game-building
./new_game.sh ~/"Bounce Up Bugs" "Bounce Up Bugs" BUB
cd ~/"Bounce Up Bugs"
tools/lint.sh                       # must print "== lint clean"
python3 tools/gen_config.py         # writes src/shared/EconomyConfig.luau
python3 tools/sim_economy.py        # must print ALL TARGETS OK
```

`new_game.sh` copies `starter/` first, then the shared `tools/` and `art/` without overwriting (so the starter's
`tools/gen_config.py`, `tools/sim_economy.py` and `tools/lint.sh` win over the bigger examples in
`game-building/tools/`). It renames the Rojo project `MyGame` to the game's name and `GAME_` to the prefix, and turns
`templates/` into `BIBLE.md`, `CLAUDE.md`, `PROGRESS.md` and `BUILD_STEPS.md`. Every id in `config/roblox.json` is
still 0, so every upload refuses until the user has made the experience ([01](01-setup-and-keys.md)).

Without the script: copy `starter/.` into the new folder, copy `game-building/tools/` beside it without overwriting,
and rename `MyGame` and `GAME_` by hand. Run `tools/lint.sh` before anything else; the first run downloads Roblox's
type definitions into `.lint/` (ignored by git).

### 2. The layout

| Folder | Becomes in Roblox | Holds |
|---|---|---|
| `src/first/` | `ReplicatedFirst.First` | `Preload.client.luau`: the first frame, loads every picture and the font before the HUD shows |
| `src/shared/` | `ReplicatedStorage.Shared` | code both sides require: the kit's `UIKit`, `Signal`, `TokenBucket`; config modules; pure rules; generated lists |
| `src/server/` | `ServerScriptService` | `Game/Main.server.luau` (boot) and `Game/Systems/*` (one module per system) |
| `src/client/` | `StarterPlayer.StarterPlayerScripts` | the kit's screen modules, and `Game/` (boot, controllers, HUD, windows) |
| `config/` | (not synced) | `roblox.json` (ids, all 0 at first), `economy.json` (every number) |
| `tools/` | (not synced) | `lint.sh`, `gen_config.py`, `sim_economy.py`, and the shared tools copied in by `new_game.sh` |
| `docs/` | (not synced) | the game's own records (`docs/README.md`) |

### 3. The kit's modules

**Shared** (`src/shared/`)

| Module | What it does |
|---|---|
| `UIKit` | the interface kit: colour families, the 1280 × 592 design canvas and its scaling, buttons, pills, panels, cards, text, numbers (`UIKit.short`) ([10](10-gui-and-hud.md)) |
| `Signal` | a small typed signal: `Signal.new()`, `:connect(fn)`, `:fire(...)` |
| `TokenBucket` | the rate limiter the request door uses: `new(rate, burst, now)`, `take(bucket, now)` |
| `GameRemotes` | the remote folder's name (`GAME_Remotes`) and the three remote names |
| `GameConfig` | the title, the version, the ids from `config/roblox.json` (0 until set), the admin list |
| `DevAccess` | who may use dev commands: Studio, or an account listed in it (empty) |
| `Products`, `ProductIds` | the Robux list (one sample pass, one sample product) and their ids (0, filled by `tools/create_products.py` after the user's yes) ([09](09-monetization.md)) |
| `SaveTypes` | the save's type: `Save = { v, cash, earned, upgrades, stats, passes, settings, played, receipts, left?, born }` |
| `GameRules` | the starter's pure rules: the upgrade ladder, the pay of a press, income a second, the "1 IN N" of the bonus |
| `EconomyConfig` | generated from `config/economy.json` |
| `UIImages`, `UISounds`, `GameSounds`, `AnimalAssets` | generated asset lists, empty until their tools fill them |

**Client** (`src/client/`)

| Module | What it does |
|---|---|
| `UIParts` | layout helpers on top of UIKit: columns, grids, rows, scrolling lists |
| `Windows` | the window manager: `Windows.register`, `open`, `close`, `current`, `onChange`; builds one window a frame; the blur and the backdrop |
| `UIFx` | the feel: `UIFx.pressable` (press, release, sound, burst), pops, effects and motion levels |
| `UISettings` | every setting, its tab, default and saved value; `get`, `set`, `onChange` ([11](11-settings-keys-haptics.md)) |
| `UISound` | the ten interface sounds (hover, press, release, tab, buy, ...) |
| `Input` | keys, gamepads and fingers; the key rows from Settings |
| `Haptics` | phone, tablet and controller buzzes, mapped from sounds |
| `State` | a tiny shared state for the screen (what is open, what is hidden) |
| `Sfx` | game sounds by name, in sound groups (`World`, `Rewards`) with Settings' sliders |
| `PurchaseFX` | the "thank you" show after a Robux purchase |
| `Game/Main.client.luau` | the client's boot (section 4) |
| `Game/Store` | the screen's copy of its save (`Store.data`, `Store.changed`) and the one way to ask (`Store.send(kind, payload)`, `Store.on(kind, fn)`) |
| `Game/Interface` | starts the windows, the HUD and the window manager in order; loads and saves settings; general answers (toasts, purchases) |
| `Game/HUD` | the HUD: top bar, side buttons, cash, the action row, toasts and big words |
| `Game/SettingsWindow`, `Game/Windows/Kit`, `Game/Windows/UpgradesWindow` | the Settings window, shared window parts and the "SURE?" box, the sample shop |
| `Game/Collect` | the sample controller: the COLLECT button |

**Server** (`src/server/Game/Systems/`)

| Module | What it does |
|---|---|
| `Remotes` | makes the three remotes once |
| `Actions` | the request door: `on`, `tell`, `tellAll`, `toast` |
| `Data` | the save: session lock, autosave, migrations, `Data.update` ([05](05-saves-remotes-security.md)) |
| `DataStandIn` | a Studio-only stand-in store for testing saves |
| `Settings` | keeps the screen's settings in the save, cleaned on the server |
| `Policy` | `PolicyService` answers per player: paid random items and trading allowed or not |
| `Robux` | passes and products, `ProcessReceipt`, gifts, the fake-receipt switch ([05](05-saves-remotes-security.md), [09](09-monetization.md)) |
| `Analytics` | the one module that calls `AnalyticsService` |
| `Dev` | dev commands (`cash`, `upgrades`, `wipe`, `profile`), some Studio-only |
| `Income`, `Upgrades` | the sample loop's two systems |

### 4. How it boots

**Server** (`src/server/Game/Main.server.luau`): every ModuleScript in `Systems` is required (in name order), then
every `init()` runs, then every `start()` runs in its own thread. A module that fails to load, or whose `init()`
fails, is reported and skipped; the rest of the server still starts. Last, Workspace gets `GAME_ServerReady = true`.
Nothing to register: a new file in `Systems` with a `start()` is a new system.

Use `init()` only when another system needs something from this one before it starts (a signal, a table). Connect
events and register requests in `start()`.

**Client** (`src/client/Game/Main.client.luau`): an ordered list. `Sfx`, `UISound` and `Haptics` first (a button
pressed on the first frame has a sound), then `UISettings`, `Store`, `Interface` and the game's controllers, each
required and its `start()` run in its own thread. A new controller is a ModuleScript in `Game/` and one line in the
list. In Studio the boot makes `GAME_Qa`, a BindableFunction: `Invoke(module, key, ...)` reads a module's field, or
calls it with the arguments, and answers in JSON. The Studio MCP's `execute_luau` runs in its own copy of every
module, so a test reads the game's real modules through this bridge, never by requiring them.

### 5. Adding a system

A system has up to three parts: a server module, a client controller, and a request between them. Write the pure
rules first, if there are numbers in it.

**a. The rule** (shared, if both sides need it). In `src/shared/GameRules.luau` or a new pure module: functions of
the config and the save, with no services and no instances. The server uses them to decide; the screen uses them to
show the same number.

**b. The server module** (`src/server/Game/Systems/Garden.luau`):

```lua
--!strict
-- Garden: plants a seed in a plot. Request plant { slot }: a whole number from 1 to the plot count; the seed's price
-- is the config's; the cash is checked and taken inside the same Data.update that plants it. Rate: 2 a second, burst 4.
-- Tells the screen: "planted" { slot } or "plantNo" { why }.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local GameRules = require(ReplicatedStorage.Shared.GameRules)
local Actions = require(script.Parent.Actions)
local Analytics = require(script.Parent.Analytics)
local Data = require(script.Parent.Data)

local Garden = {}

local function whole(v: any, lo: number, hi: number): number?
	if type(v) ~= "number" or v ~= math.floor(v) or v < lo or v > hi then
		return nil -- NaN, infinities, fractions, strings and tables all fail
	end
	return v
end

local function onPlant(player: Player, msg: { [string]: any })
	local slot = whole(msg.slot, 1, GameRules.PLOTS) -- 1. every field: type, whole, range
	if not slot then
		return -- a malformed request gets no answer
	end
	local price = GameRules.seedPrice() -- 2. the price is the server's
	local planted = false
	Data.update(player, function(s) -- 3. check and change together
		if s.plots[slot] == nil and s.cash >= price then
			s.cash -= price
			s.plots[slot] = { at = os.time() }
			planted = true
		end
	end)
	if not planted then
		Actions.tell(player, "plantNo", { why = "cash" })
		return
	end
	Analytics.cash(player, price, "Seed") -- 4. every cash change names its source (add "Seed" to SOURCES)
	Actions.tell(player, "planted", { slot = slot }) -- 5. the answer
end

function Garden.start()
	Actions.on("plant", onPlant, 2, 4)
end

return Garden
```

`Analytics.cash` refuses a source that is not in `Analytics`' `SOURCES` table (with its flow, in or out), so a
new way to earn or spend is a new line there. Add any new save field to `SaveTypes`, `Data.fresh()` and `mend()`, and bump the save version with a migration if
old saves need it ([05](05-saves-remotes-security.md)).

**Rates.** The door gives every kind its own bucket and every player one bucket for everything (30 a second, burst
60). Pick the kind's rate from what a fast honest finger needs. Roll Up Animals' rates:

| Request | Rate, burst | Why |
|---|---|---|
| a tap that repeats (collect, wheel laps) | 4 to 8, 6 to 12 | a fast finger, never a script's thousands |
| a purchase in a ladder (`upgrade_buy`, `ball_buy`, `wheel_buy`) | 2, 4 | one press at a time |
| sell one, lock one | 4 to 6, 8 to 10 | a list tapped quickly |
| sell all, rebirth, team requests | 1, 2 | heavy or once |
| settings, analytics' "window seen" | 1, 3 | rare |
| the default (`Actions.on` with no numbers) | 4, 8 | |

**c. The client controller** (`src/client/Game/Garden.luau`), and a line in `Main.client.luau`'s list:

```lua
--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Store = require(script.Parent.Store)
local HUD = require(script.Parent.HUD)
local Sfx = require(script.Parent.Parent.Sfx)

local Garden = {}

function Garden.start()
	-- asks; never decides
	-- (a plot's ClickDetector or a button) Store.send("plant", { slot = 3 })
	Store.on("planted", function(msg: any)
		Sfx.play("bought")
		HUD.toast("PLANTED!")
	end)
	Store.on("plantNo", function(_msg: any)
		HUD.toast("NOT ENOUGH CASH", Color3.fromHex("FF5C7A"))
	end)
	Store.changed:connect(function(view: any)
		-- redraw from the save's view, which the server pushed
	end)
end

return Garden
```

**d. A window**, if the system has one: `src/client/Game/Windows/<Name>Window.luau`, registered in its `start()`
and started from `Game/Interface` before `HUD.start()` and `Windows.start()`. The pattern, with notes, is
`references/code/client-window.luau`; the rules for how it looks are [10](10-gui-and-hud.md).

### 6. What the server tells the screen

| Call | Goes to | Use |
|---|---|---|
| `Actions.tell(player, kind, extra)` | one screen | the answer to a request, a reward, anything only they see |
| `Actions.tellAll(kind, extra)` | every screen on this server | something the whole server sees (a weather starts). Never to other servers ([21](21-working-rules.md)) |
| `Actions.toast(player, words)` | one screen | short words in the toast line |
| `Data.update` (automatic) | one screen | the save's view (the save without its receipts), pushed at most every 0.2 s |

### 7. Generated files

| File | Written by | From |
|---|---|---|
| `src/shared/EconomyConfig.luau` | `python3 tools/gen_config.py` | `config/economy.json` ([06](06-economy-and-numbers.md)) |
| `src/shared/ProductIds.luau` | `python3 tools/create_products.py --create` (after the user's yes) | `src/shared/Products.luau` ([09](09-monetization.md)) |
| `src/shared/UIImages.luau` | the picture tools (`tools/ui_art_pack.py` and friends) | uploads ([12](12-pictures-with-codex.md)) |
| `src/shared/UISounds.luau` | `tools/ui_sound_upload.py` | uploads ([19](19-sound-and-music.md)) |
| `src/shared/GameSounds.luau` | the game-sound upload tool | uploads ([19](19-sound-and-music.md)) |
| `src/shared/AnimalAssets.luau` | `tools/gen_animals.py` | uploads ([14](14-models-block.md)) |

They are listed in `.styluaignore`, so StyLua leaves them alone. `gen_config.py --check` exits 1 when
`EconomyConfig` is out of date; run it in every check.

### 8. The lint routine

After every change to code, from the project folder:

```bash
stylua src           # formats in place
tools/lint.sh        # luau-lsp analyze (strict, with the Rojo sourcemap), selene, stylua --check
```

`tools/lint.sh` prints `== lint clean` and exits 0 only when all three pass. It writes the Rojo sourcemap and
Roblox's type definitions into `.lint/`. If luau-lsp says nothing at all, prove it runs: add a file with
`local x: number = "a"`, see the error, and delete the file.

**A storm test for what touches Robux or saves** (Unbox An Animal's way). A Lune script (`lune` is in `rokit.toml`)
runs the real server modules, as they are, against a pretend Roblox that goes wrong on purpose: a store that fails
before and after it writes, servers that crash or close, receipts late or twice, players who leave, lie or die. It
runs a few hundred checks, then random storms, and prints one line (`EVERY PURCHASE IS ONE CRATE`). Run it after any
change to those modules, and make it fail once on purpose to prove it can. It found the late-receipt bug in
[05](05-saves-remotes-security.md) that no playtest showed.

### 9. The sample loop

The starter runs as it is, so the first playtest shows the kit working before any game is written:

- **COLLECT** (the bottom bar): `Collect` sends `collect`; `Income` checks a server cooldown (0.25 s), pays the
  upgrade's cash a press, and rolls a bonus (1 in 20 pays ×10) on the server. The hint "1 IN 20 PRESSES PAYS ×10!"
  is built from `GameRules.BONUS_ONE_IN`, which comes from the config.
- **Income**: every owned upgrade pays cash a second, paid by the server once a second.
- **UPGRADES** (the left button, key U): eight upgrades bought in order; the window sends `upgrade_buy { i }` and
  `Upgrades` checks the order and price.
- **Settings** (the top bar, key P), the save in memory in Studio, the VIP pass and a cash pack, both "SOON" while
  their ids are 0.

### 10. Taking the sample out

When the game's own loop exists: delete `Income.luau`, `Upgrades.luau`, `Collect.luau` and `UpgradesWindow.luau`;
take their lines out of `Main.client.luau` and `Interface.luau`; replace `GameRules` with the game's rules; replace
the `collect` and `upgrades` groups in `config/economy.json`; rewrite `tools/sim_economy.py` for the new loop
([06](06-economy-and-numbers.md)); change `SaveTypes`, `Data.fresh()` and `mend()`; rename the funnels in
`Analytics`. Then lint.

## References

- The starter: `game-building/starter/` (lints clean as shipped).
- Annotated excerpts from Roll Up Animals: `../references/code/` (`server-system-remote.luau`,
  `client-window.luau`, `data-lock.luau`) and its `README.md`, which says where each pattern lives in the starter.
- Roll Up Animals' full config generator and simulator: `game-building/tools/gen_config.py`, `sim_economy.py`.
- Effects, animation and effect sounds: [the VFX, SFX and animation skill](../../vfx-sfx-animation/SKILL.md).

## Before calling it done

- [ ] Every new file starts with `--!strict` (or is generated).
- [ ] `stylua src` and `tools/lint.sh` print `== lint clean`.
- [ ] `python3 tools/gen_config.py --check` says up to date, and `python3 tools/sim_economy.py` prints
      `ALL TARGETS OK`.
- [ ] Every new request is registered with `Actions.on` and a rate; every field is checked for type and range;
      nothing the client sends is an amount.
- [ ] Every new instance and attribute name has the prefix and a lowercase letter after it.
- [ ] No id typed into code; no number typed that belongs in the config.
- [ ] New save fields are in `SaveTypes`, `fresh()` and `mend()`.
- [ ] Synced by checksum, named files only if another session shares the folder; nothing edited in Studio.
- [ ] No test switch left on Workspace in the saved place.

## Mistakes that already happened

| What happened | The fix |
|---|---|
| A visitor's update carried a field named `kind`, which overwrote the message's own name, so no screen drew it (Roll Up Animals, step 11) | Never name a field of a message `kind`; the field became `mk` |
| A bare `studio_sync.py` pushed another session's two unfinished modules into Studio, and the place was saved with them (Roll Up Animals, step 23c) | They were deleted in edit mode and the place saved again. While sessions share a folder, sync named files only |
| Another session's half-done change made the whole-project luau-lsp fail in files this session never touched (step 23b) | Lint the whole of `src` before a sync, and wait for the other session's change to land before syncing anything that requires it |
| `execute_luau` read a module's state and got a fresh copy, not the game's (its own `require` cache) | Read attributes and interface text, or go through the `GAME_Qa` bridge |
| A RemoteEvent that only goes to screens queued requests fired at it until Roblox warned (step 20's server review) | `Remotes` gives every remote an empty `OnServerEvent` listener from the start, so stray requests are dropped |
| A paid ball stayed on the field when paying it threw on a damaged save, and could be paid again (step 4's review) | The ball leaves before it is paid; `Data.update` marks the save to be written even when an edit fails part way; `mend()` rebuilds damaged fields |
| Every fight in Fight for Animals was impossible to lose | Roblox's default `Health` script heals a player 1% a second, and nothing had switched it off. In any game where players take damage, remove it (an empty `Health` script in `StarterCharacterScripts`) or count it in |
| Steal a Ride's places all went live with the baseplate over the map and the spawn at 0, 0, 0 | In a `*.project.json` a part's place is `"CFrame": [x, y, z, 1,0,0, 0,1,0, 0,0,1]`, never `"Position"`: Rojo writes Position into the file and Roblox ignores it |
