# 2. Studio and sync

How a session works in Roblox Studio without ever taking over your user's screen: which Studio it may touch, how
scripts get in (by `tools/studio_sync.py`, checked by checksum, never typed into Studio), how to take turns with the
Studio lock, how to try new art in a lab place first, how to playtest, picture the screen at phone and computer
sizes, read the game's state, and save the place so the save is real. Read it before the first Studio batch of every
step. Setup of Studio and its MCP is [Setup and keys](01-setup-and-keys.md); what counts as tested is
[Testing and release](20-testing-and-release.md).

## Rules (always)

1. **Only this game's Studio.** Every Studio call goes to the Studio whose place id matches `config/roblox.json`.
   `tools/studio_mcp.py` refuses any other place, and a place whose id is only "in its name" is not enough. Never
   open or touch another game's place, not even to read it.
2. **Scripts are never edited in Studio.** Edit `src/`, run `tools/lint.sh` until it is clean, then push the files
   with `python3 tools/studio_sync.py <files>`. Each one is checked by checksum; a "BAD" line is a failed step.
3. **Name the files you sync.** A bare `tools/studio_sync.py` pushes everything under `src/`, including another
   session's half-finished modules. Bare syncs only when one session is working.
4. **One Studio batch at a time:** `tools/studio_lock.sh acquire <You>` before a sync, a playtest, an install or a
   picture, `release` after. Never hold it while Blender runs on a small Mac. A lock older than 20 minutes counts as
   abandoned and is taken over: keep a batch shorter than that, or release and take it again.
5. **New art goes into the lab place first** (`art/lab/animal_lab.rbxlx`), never straight into the real place.
6. **Test switches live on Workspace during play only,** and never in the saved place. Remove every custom device
   you made for pictures.
7. **A save is proven by a version number.** `save_place` answering "NotNeeded" is not proof of a save. Saving is a
   session's to do; **publishing is asked in chat every time** ([Testing and release](20-testing-and-release.md)).
8. **No session takes over the screen.** Everything goes through the MCP: no clicks on the user's desktop, no
   keyboard, no moving windows.

## The look (default, a reference overrides it)

The reference way of working, from Roll Up Animals:

- one Studio, open on the game's place, with the MCP server on; the lab place open beside it only while art is tried;
- one step's session holds the lock for a few minutes at a time: sync, play, look, stop, release;
- pictures at two sizes for anything new on screen, a phone (844 × 390) and a computer (1920 × 1080), and the five
  sizes (844 × 390, 1280 × 592, 1024 × 768, 1920 × 1080, 2560 × 1080) once, in the last pass;
- every step ends with the scripts matched by checksum, the console clean, no switch or device left, and the place
  saved with a version number written in `PROGRESS.md`.

## How to make it

### 1. Find the right Studio

```bash
python3 tools/studio_mcp.py studios        # id | name | place id, for every connected Studio
```

`studio_id()` in `tools/studio_mcp.py` picks the one whose place id equals `config/roblox.json`'s `place_id`, and
stops with the list of what is open when it is missing. Newer Studios give the place id only in the name
("<name> (placeId: N)"); the tool reads it from there. `STUDIO_LAB=1` picks the lab instead. Through the MCP
directly: `list_roblox_studios`, then pass that `studio_id` to every call (ids change when a place reopens).

### 2. Push scripts: `tools/studio_sync.py`

```bash
tools/studio_lock.sh acquire Me
tools/lint.sh && python3 tools/studio_sync.py src/client/Hud.luau src/shared/EconomyConfig.luau
tools/studio_lock.sh release Me
```

- Each file's place in Studio comes from the Rojo sourcemap (`rojo sourcemap default.project.json`), so it always
  matches `default.project.json`, nested folders too. Missing folders are made; a script whose kind changed
  (Script, LocalScript, ModuleScript) is replaced.
- Each script's source is set and read back; the line says `ok` only when Studio's copy has the file's checksum.
  Any `BAD` exits 1. A folder on the way that is another kind of instance in Studio stops the sync with its name.
- A script too big for one `execute_luau` call (its code limit is about 200,000 characters) goes up in pieces
  through `ServerStorage.<PREFIX>_SyncBuf` and is joined and written there with
  `ScriptEditorService:UpdateSourceAsync`.
- `.csv` localization tables are pushed the same way.
- Sync with the playtest **stopped**: a running play keeps the old code until the next Play.
- Non-script parts of the project (service properties, `.model.json` folders) go in with
  `python3 tools/studio_place.py`, also under the lock.

### 3. The lab place

`python3 art/lab/make_lab.py` writes `art/lab/animal_lab.rbxlx` once: a grey baseplate, a light, no place id. Open
it with the MCP's `open_place` (its `file_path`). The art tools find it by its name starting `animal_lab`;
`python3 tools/studio_mcp.py ...` reaches it with `STUDIO_LAB=1`. Try every new model, clip and effect there:
load it, read its bones and size, play its clips, picture it. Only then install it in the real place. The lab is
never published and never given ids. If the lab will not open, `READ_IN_PLACE=1` lets the animal tools read a model
in the real place without ever parenting it ([Block animals](14-models-block.md)). From the shell, a place file
opens with `RobloxStudio -task EditFile -localPlaceFile <absolute path>` (inside the app bundle's `Contents/MacOS`);
`open -a` only reaches Studio's home page.

### 4. Playtest

- **Start and stop** with the MCP's `start_stop_play`. Tests that need test arguments (a stand-in save store) start
  from an Edit `execute_luau` with `StudioTestService:ExecutePlayModeAsync(args)`.
- **Two players on one Mac:** `StudioTestService:ExecuteMultiplayerTestAsync(2, args)`.
- **Read the game, don't guess it.** `execute_luau` runs in its own copy of every module (its own `require` cache),
  so a module required there is a fresh one, not the game's. Read attributes and the interface's text, or ask the
  game's own modules through the QA bridges:
  - client: `GAME_Qa` beside `Client/Game/Main`. From `execute_luau` on the Client,
    `HttpService:JSONDecode(qa:Invoke("<Module>", "<key>", ...)).v` gives that module's value, or calls it;
  - server: `ServerStorage.GAME_DataQA` (saves), `GAME_RobuxQA` (purchases and fake receipts), `GAME_AnalyticsQA`.
  (`new_game.sh` renames `GAME_` to your prefix.) Every bridge is made in Studio only.
- **`execute_luau` sets the camera type back to what it was when the call began.** A call that runs past the end
  of a scripted camera scene leaves the camera Scriptable, stuck. Never let one call span the end of a scene: release
  the scene's hold from a `task.delay` in the game, and read the result in a later call.
- **Roblox's own boxes act on the real account.** A test never presses Yes or No in the favourite box, the join
  box of a community or a purchase box: stop the play to close one, and read it from `CoreGui` (Fight for Animals
  read its favourite box from `AvatarEditorPromptsApp`). Purchases go through a fake receipt instead.
- **Waits:** a call that waits much over a minute times out. Poll in short calls instead.
- **The console:** read it after every play (`get_console_output`). A clip or sound that fails to load says nothing
  in a script: look for "doesn't have access permission" ([Uploads](03-uploads-open-cloud.md)).
- **Saves in Studio:** a place without "Enable Studio Access to API Services" cannot reach the DataStore ("Studio
  access to APIs is not allowed"), so the starter's `Data` keeps the save in memory and every play starts fresh. Try
  saves with the stand-in store, or live ([Saves, remotes and security](05-saves-remotes-security.md)).

### 5. Test switches

Attributes on Workspace, set during play from `execute_luau`, read only in Studio:

| Switch (starter) | Does |
|---|---|
| `Quiet` = true | the playtest makes no sound |
| `GAME_TestSize` = Vector2 | every screen is drawn at that size |
| `GAME_TestReceipt` = "<key> <purchaseId>" | a fake receipt through the real handler; the answer lands in `GAME_TestReceiptResult` |
| `GAME_TestPass` = "<key>" | as if the first player owned that pass |
| `GAME_FailLoad`, `GAME_FailSave` | make the save store fail, to test the kick and the retries |
| `GAME_AnalyticsEcho` | prints each analytics event instead of sending it |

A game adds its own (Roll Up Animals had hatch holds and size switches). Set them in play, never in Edit. Before
saving, check Workspace has none.

### 6. Pictures at a size

The MCP's `screen_capture` (or `python3 tools/studio_mcp.py grab out.png`) pictures the screen as it is.

- **Exact sizes:** during play, make a custom device, use it, then remove it (custom devices are kept on disk):
  ```lua
  local DS = game:GetService("StudioDeviceSimulatorService")
  local id = DS:CreateDeviceAsync({ Name = "GAME_844x390", Width = 844, Height = 390, PixelDensity = 96,
      DeviceForm = Enum.DeviceForm.Phone })     -- Enum.DeviceForm.Desktop for a mouse; a custom device is touch otherwise
  DS:SetDeviceAsync(id)
  DS:SetOrientationAsync(Enum.ScreenOrientation.LandscapeLeft)
  -- ... pictures ...
  DS:StopSimulationAsync(); DS:RemoveDeviceAsync(id)
  ```
  The built-in `hd_1080` is a mouse device and `iphone_13` is 844 × 390.
- **Late pictures:** a capture lands 1.5 to 2 seconds after the call. Wait for animations to settle, or hold them
  with a switch.
- **What pictures miss:** Roblox's own purchase box, and BillboardGuis (including AlwaysOnTop ones). Check those by
  reading the instances' properties instead.
- **A switched-off ScreenGui keeps a stale size,** and the bug shows only on a real phone. Never fade a window with a
  CanvasGroup ([GUI and HUD](10-gui-and-hud.md)).
- **Frame rate** is never judged while Studio is behind other windows: Roblox throttles it to 15 frames a second.
- **Mouse input** through the MCP landed 58 px off under Studio's top bar on the reference Mac, and a phone device
  adds its safe area: aim from a fresh picture, and prefer pressing a button through the game's own code.
- Shrink pictures for the record with `sips -Z 1280 -s format jpeg -s formatOptions 80 <src> --out <dest.jpg>`.

### 7. Save the place

1. Stop the playtest. Check Workspace has no test switch and no custom device is left.
2. `save_place`. Read the answer: **a version number is a save**; "NotNeeded" is not proof. Team Create writes the
   place by itself, also while switches are on, and attributes set through the MCP may not count as a change. Make a
   change that leaves nothing behind (a folder made and destroyed), then save again until it answers with a version.
3. Write the version in `PROGRESS.md`.

Keep the Mac awake during long Studio work (`caffeinate -dims` in a terminal, or the app's keep-awake): a sleeping
Mac drops the network, and Team Create closes the place.

## References

- `tools/studio_mcp.py`, `tools/studio_sync.py`, `tools/studio_place.py`, `tools/studio_lock.sh`,
  `tools/with_lock.sh` (a named lock around one shared file, for example
  `tools/with_lock.sh sounds python3 art/sound/game/upload.py`), `art/lab/make_lab.py`.
- `starter/src/client/Game/Main.client.luau` (the client QA bridge), `starter/src/server/Game/Systems/Data.luau`
  and `Robux.luau` (the server bridges and switches), `starter/src/client/Game/Interface.luau` (`GAME_TestSize`).
- Roblox: create.roblox.com/docs, "Studio MCP server", `StudioTestService`, `StudioDeviceSimulatorService`.

## Before calling it done

- [ ] The Studio used was this game's (place id checked), and no other place was opened.
- [ ] Every changed script synced by name, each line `ok`; lint was clean first.
- [ ] New art was tried in the lab place before the real one.
- [ ] One play of the step's main feature, the console read and clean (or each line explained).
- [ ] Pictures of anything new at a phone size and a computer size, looked at.
- [ ] No test switch on Workspace, no custom device left, the playtest stopped, the lock released.
- [ ] `save_place` answered with a version number, written in `PROGRESS.md`. Nothing published without a yes.

## Mistakes that already happened

| What happened | Why | What to do |
|---|---|---|
| Unbox An Animal's Team Create wrote the place by itself while test switches were on, and `save_place` then said "NotNeeded", so saved versions may have carried the switches | Team Create saves on its own; attributes set through the MCP may not count as a change | check Workspace before saving, then force a real save (a folder made and destroyed) until a version number comes back |
| Bare syncs pushed modules that another session had written but not hooked up into a saved version | two sessions worked in one folder at once, and a bare sync pushes everything | name the files in every sync while more than one session works |
| A long batch lost the Studio lock halfway | the lock counts as abandoned after 20 minutes | keep batches short; release and acquire again between parts |
| The Mac went to sleep during a check; the lost network closed the Team Create place twice and no picture could be taken | nothing kept the Mac awake while the session waited | keep it awake for Studio work; after a reconnect, check every script by checksum (nothing was lost that time) |
| A test read a module's value through `execute_luau` and got the module's starting value, not the game's | `execute_luau` has its own `require` cache | read attributes or the screen's text, or use the QA bridge |
| Pictures missed Roblox's purchase box and AlwaysOnTop billboards, and showed a moment 1.5 to 2 s late | the capture path skips them and lands late | check those by their properties; hold moving scenes with a switch |
| A frame-rate study read 15 frames a second | Studio was behind other windows and Roblox throttled it | never judge frame rate with Studio in the background |
| A 1920-wide custom device still behaved as touch | a custom device is a phone unless `DeviceForm` is `Desktop`, and touch stays on once a phone size was used in that play | give `DeviceForm.Desktop` for computer sizes, or use the built-in `hd_1080` in a fresh play |
| Saves could not be tried in Studio ("Studio access to APIs is not allowed"), and a DataStore call once answered 502 there | the place had no API access in Studio, and Studio's store calls fail now and then | use the stand-in store in Studio; prove saves live, before release |
| Fight for Animals' win scene left the camera stuck after a test | one `execute_luau` call spanned the end of the scene, and the tool set the camera type back to Scriptable when it returned | release a scene's hold from a `task.delay` in the game; read it in a second call |
| A model would not open in the lab, so its bones had to be read in the real place | the lab place failed to open that day | `READ_IN_PLACE=1` reads the copy without parenting it; nothing is left in the real place |
