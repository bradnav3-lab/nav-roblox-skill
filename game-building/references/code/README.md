# references/code

Where to look for each code pattern. The working code is the starter (`game-building/starter/`), which lints clean
and runs as it is; the three `.luau` files here are short, annotated excerpts from Roll Up Animals' full source, to
show a pattern at the size it reached in a finished game. They are for reading: none is a module to require. Every
Roblox id in them is stripped. The chapters that explain them are
[04 Project and code](../../manual/04-project-and-code.md) and
[05 Saves, remotes and security](../../manual/05-saves-remotes-security.md).

## The excerpts

| File | From (Roll Up Animals) | Shows |
|---|---|---|
| `server-system-remote.luau` | `Server/Game/Systems/Actions.luau`, `Shop.luau` | the one request door (shape, known kind, two token buckets, pcall) and a system's handler: field checks, the server's own reach check, check-and-change inside one `Data.update`, an answer event |
| `client-window.luau` | `Client/Game/Windows/ShopWindows.luau` | `Windows.register`, build once on first open, recolour on change, a price pill that only asks, answers turned into a sound and a toast |
| `data-lock.luau` | `Server/Game/Systems/Data.luau` | the session lock at load and at save, the key worked out once, the kick instead of an empty save, `Data.update` as the only writer |

## The patterns, in the starter

| Pattern | Where in `starter/` |
|---|---|
| Server boot: require every system, then every `init()`, then every `start()` | `src/server/Game/Main.server.luau` |
| Client boot: an ordered list of controllers, each `start()`; the Studio-only `GAME_Qa` bridge | `src/client/Game/Main.client.luau` |
| The remotes, made once (three: State, GameEvent, Action) | `src/shared/GameRemotes.luau`, `src/server/Game/Systems/Remotes.luau` |
| One request door with rate limits; `Actions.on`, `tell`, `tellAll`, `toast` | `src/server/Game/Systems/Actions.luau`, `src/shared/TokenBucket.luau` |
| A system that earns (a request with no fields, a server cooldown, a server roll, income a second) | `src/server/Game/Systems/Income.luau` |
| A system that spends (a whole-number field, the order and price checked inside the change) | `src/server/Game/Systems/Upgrades.luau` |
| Pure rules shared by server and screen | `src/shared/GameRules.luau` |
| The save: lock, autosave, release tries, migrations, mend, memory fallback, stand-in store, QA bridge | `src/server/Game/Systems/Data.luau`, `DataStandIn.luau`, `src/shared/SaveTypes.luau` |
| Settings kept in the save, cleaned on the server | `src/server/Game/Systems/Settings.luau`, `src/client/Game/Interface.luau` |
| Robux: refuse before a prompt, grant only in ProcessReceipt, receipt and grant in one change, the fake receipt | `src/server/Game/Systems/Robux.luau`, `src/shared/Products.luau`, `ProductIds.luau` |
| Paid random items and trading, by PolicyService | `src/server/Game/Systems/Policy.luau` |
| Analytics: one module, fixed funnels, cash sources, the echo switch, owner and Studio send nothing | `src/server/Game/Systems/Analytics.luau` |
| Dev commands, Studio-only ones refused live | `src/server/Game/Systems/Dev.luau`, `src/shared/DevAccess.luau` |
| The screen's store of the save, and the one way to ask | `src/client/Game/Store.luau` |
| A client controller (asks, then draws the answer; odds printed from config) | `src/client/Game/Collect.luau` |
| A window from the kit | `src/client/Game/Windows/UpgradesWindow.luau`, `Kit.luau`, `src/client/Windows.luau` |
| The HUD | `src/client/Game/HUD.luau` |
| Numbers from config, generated, never typed | `config/economy.json`, `tools/gen_config.py`, `src/shared/EconomyConfig.luau` |
| A simulator that prints ALL TARGETS OK | `tools/sim_economy.py` |
| Generated asset lists (empty templates until the tools fill them) | `src/shared/UIImages.luau`, `UISounds.luau`, `GameSounds.luau`, `AnimalAssets.luau` |

Roll Up Animals' full config generator and simulator, to read and borrow from, are
`game-building/tools/gen_config.py` and `game-building/tools/sim_economy.py`.
