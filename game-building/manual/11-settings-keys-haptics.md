# 11. Settings, keys and haptics

The Settings window, how each setting is stored and applied, the keyboard keys for every window, the controller and
touch controls, reduced motion, and the vibration a phone, tablet or controller feels. Read this when you add a
window (it needs a key), a sound group (it needs a slider), a new sound that should be felt, or anything that moves
on screen. The code is in the starter: `starter/src/client/UISettings.luau` (the list and its values),
`starter/src/client/Game/SettingsWindow.luau` (the window), `starter/src/server/Game/Systems/Settings.luau` (the save),
`starter/src/client/Input.luau` (keys, pads and fingers) and `starter/src/client/Haptics.luau` (vibration). How the
Settings window looks is in [GUI and HUD](10-gui-and-hud.md).

## Rules (always)

1. **Every setting lives in one list,** `UISettings.TABS`. A setting is a row in that list with a key, a name, a kind
   and a default. The window draws itself from the list, so a new setting is one line.
2. **Settings are saved in the player's save** (`d.settings`), never on the device, so they follow the player from
   phone to computer. The client sends them 2 s after the last change; the server keeps only plain values (below).
3. **A setting never changes what a player can win.** Nothing in it is trusted by the server for money, rolls or
   rewards.
4. **Every setting applies at once,** through `UISettings.onChange(key, fn)`, and again when the save loads. No
   "apply" button, no rejoin.
5. **Every window has a key, and the keys are never drawn on screen.** They are listed only in Settings > Controls,
   where the player can change them. Two actions never share a key; Roblox's own keys can't be taken.
6. **Keys go through Roblox's Input Action System** (`InputContext`, `InputAction`, `InputBinding`), not raw
   `InputBegan` checks. No key does anything while the player is typing in a box or the chat.
7. **A controller can do everything a mouse can:** every window opens from a pad button, B closes, the selection
   ring is white and 4 px.
8. **Reduced motion is honoured by everything that moves** (the Motion setting), and shake, flashes and effects each
   have their own setting.
9. **Only what happens to you buzzes,** never another player's actions; a buzz never repeats faster than its own
   gap; a keyboard and mouse feel nothing; one switch (Settings > Controls > Vibration) turns all of it off.
10. **Camera and movement settings are Roblox's own.** Don't copy them; a note in Controls says where they are.
11. **Colour is never the only difference.** A rarity also has a shape and a letter, and two buttons always differ
    by an icon or a word as well (Roll Up Animals, Off Cliffs), so a colour-blind player loses nothing.

## The look (default, a reference overrides it)

The Settings window is Steel with the cog icon, 736 × 424 on the canvas, key P. Rows are 52 tall in a dark list:
the name on the left in the body font, the control on the right. Sliders are Ice bars with a white knob and the
value as "100%"; toggles are Lime (on) and Off grey; chips are small Steel stickers with the picked one lit; key rows
show the key's name in a Steel sticker. Six tabs down the right edge, each with its own Codex icon: Sound
(`tab_sound`), Picture (`tab_picture`), Interface (`tab_interface`), Controls (`tab_controls`), Game (`tab_game`),
Extras (`tab_extras`). See `references/gui/window-settings-desktop.jpg`.

### The settings

The starter's list (`starter/src/client/UISettings.luau`), with Roll Up Animals' extra rows marked.

| Tab | Key | Name on screen | Kind and default | What it changes |
|---|---|---|---|---|
| Sound | `volMaster` | Master volume | slider 0 to 100, step 5, 100 | every sound |
| Sound | `volMusic` | Music | slider, 70 | the music SoundGroup |
| Sound | `volWorld`, `volRewards` | World, Rewards | sliders, 100 | the starter's two sample groups |
| Sound | `volInterface` | Interface clicks | slider, 80 | the ten interface sounds |
| Sound | `volOthers` | Other players' sounds | slider, 80 | any sound played for someone else |
| Sound | `muteUnfocused` | Mute when the window is not in focus | toggle, on | silence while the game window is in the background |
| Sound (Roll Up Animals) | `volRolling`, `volBullies`, `volTravel`, `volPop`, `volStings`, `volAlphas`, `volEvents`, `volPlayers`, `volHome` | Rolling; Bullies; Cannon and chute; The pop; Mutations and rarities; Alphas; Visitors, stampedes and weather; Other balls; Wheel and home | sliders, 100 | one slider per sound group in the game's sound list ([Sound and music](19-sound-and-music.md)) |
| Picture | `effects` | Effects amount | chips Full / Reduced / Minimal, Full | how many particles and screen effects (`UIFx.setEffects`) |
| Picture | `shake` | Screen shake | slider 0 to 100, step 10, 100 | camera shake is multiplied by it / 100 |
| Picture | `flashes` | Screen flashes | chips Full / Soft / Off, Full | white flashes: Soft is 60% as strong |
| Interface | `uiSize` | Size | slider 80 to 120, step 5, 100 | `UIKit.setUserScale(v / 100)`: every screen bigger or smaller |
| Interface | `hudFade` | HUD see-through | slider 0 to 60, step 5, 0 | the HUD's transparency (the one place a CanvasGroup is used, and only while it isn't 0) |
| Interface | `motion` | Motion | chips Full / Reduced / Off, Full | `UIFx.setMotion`: see Reduced motion below |
| Interface | `blur` | Blur behind windows | toggle, on | the `BlurEffect` behind an open window |
| Interface | `effectsBehind` | Effects behind windows | toggle, on | the sunburst, studs or icons behind a window |
| Interface | `buttonSounds` | Button sounds | toggle, on | hover, press, release and tab clicks |
| Interface | `numbers` | Numbers | chips "Short 1.2K" / "Full 1,200" | `UIKit.setFullNumbers` |
| Interface | `bigWords` | Big words on screen | toggle, on | the big callouts (BIG!, SIZE UP!) |
| Interface | `badges` | Badges | toggle, on | the red "!" on buttons |
| Interface | `highContrast` | High-contrast text | toggle, off | `UIKit.setHighContrast`: text outlines 1.5 times thicker |
| Interface | `leftHanded` | Left-handed layout | toggle, off | mirrors the HUD's two button columns |
| Interface | `hideHud` | Hide the whole HUD (any key brings it back) | toggle, off | for screenshots and videos |
| Controls | `key_<Window>` | Open the Shop, Open Settings, ... | key | one row per window and per extra key (below) |
| Controls | `key_Close` | Close whatever is open | key, X | |
| Controls | `touchSize` | Touch button size | chips Small / Normal / Large | on a touch screen the action buttons scale 0.9, 1.12 or 1.3 |
| Controls | `vibration` | Vibration (phones, tablets and controllers) | toggle, on | `Haptics` |
| Controls | `cameraNote` | Camera and movement are Roblox's own: find them in the Roblox menu > Settings | note | |
| Game | `askBuy` (starter); `askRebirth` (locked on), `askSell` (Roll Up Animals) | Ask before ... | toggles | whether a "SURE?" box asks first |
| Extras | `credits` | Credits | button VIEW | the credits card |
| Extras | `version` | the game's title and version | note | from `GameConfig` |
| Extras | `resetAll` | Reset every setting | button RESET | `UISettings.resetAll()` |

Row kinds: `slider` (min, max, step), `toggle`, `chips` (options), `key`, `note`, `button`, `code`. A row can be
`locked` (shown, not changeable; not saved).

## How to make it

### Adding a setting

Add one row to `UISettings.TABS` in `starter/src/client/UISettings.luau`, then listen for it where it acts:

```lua
-- in UISettings.TABS, the Picture tab's rows:
chips("weather", "Weather effects", { "Full", "Light", "Off" }, "Full"),

-- where the weather is drawn:
local function applyWeather(v: any)
	rain.Enabled = v ~= "Off"
	rain.Rate = if v == "Light" then 20 else 60
end
UISettings.onChange("weather", applyWeather)
applyWeather(UISettings.get("weather"))
```

`UISettings.get(key)` reads, `UISettings.set(key, value)` writes and tells the listeners,
`UISettings.onChange("*", fn)` hears every change, `UISettings.reset(tabId)` and `UISettings.resetAll()` go back to
the defaults.

### How they are stored

1. On load, the client reads `d.settings` from its copy of the save once and passes each value through
   `UISettings.unpack(key, v)`, which checks it: a slider is clamped to its range, a chip must be one of its options,
   a key name must be a real `Enum.KeyCode`, anything else is dropped and the default stays.
2. Any change starts a 2 s timer; when it runs out the client sends
   `Store.send("settings", { values = UISettings.packAll() })` (`packAll` turns key codes into their names and leaves
   out locked rows).
3. The server (`starter/src/server/Game/Systems/Settings.luau`) rate-limits the action (1 a second, a burst of 3),
   keeps only booleans, finite numbers under 1e9 and strings of 24 characters or fewer, under keys of 32 characters
   or fewer, 80 at most, and writes them with `Data.update(player, function(d) d.settings = clean end)`.

The kit listens to its own: `uiSize` calls `UIKit.setUserScale`, `numbers` calls `UIKit.setFullNumbers`,
`highContrast` calls `UIKit.setHighContrast`, `motion` and `effects` set `UIFx`, `blur` and `effectsBehind` are read
by `Windows`, the volume sliders set their SoundGroups (`Sfx`, `UISound`), `vibration` sets `Haptics`, and each key
row calls `Windows.setKey`.

### Keys

| Action | Key (Roll Up Animals) | Pad |
|---|---|---|
| SHOP (Robux) | B | DPad left |
| INDEX | N | DPad up |
| ANIMALS | M | DPad right |
| BACKPACK (a panel, not a window) | G | LT (`ButtonL2`) |
| REBIRTH | R | |
| BALLS (cash shop) | L | |
| SETTINGS | P | DPad down |
| Close whatever is open | X | B |
| Hotbar slots | 1, 2, 3 (and 4 for the extra slot) | RB / LB step through them |
| A sign's offer, placing | E is Roblox's prompts' key; the pad uses Y | Y |

**Reserved, never offered:** W, A, S, D, Space, both Shifts, I, O, Tab, Escape, slash, backquote, F9, F11, E (Roblox's
prompts) and the arrow keys. Picking one says "That key is taken"; picking a key another row has says "That key
already does: Open the Shop".

How a window gets its key: `Windows.register({ id = "Shop", key = Enum.KeyCode.B, pad = Enum.KeyCode.DPadLeft, ... })`
and a row `keyRow("Shop", "Open the Shop", Enum.KeyCode.B)` in Controls. `Windows.start()` builds one `InputContext`
named `GAME_Menus` (Priority 1500, `Sink = false`), with one `InputAction` per window and an `InputBinding` named
Keyboard and one named Gamepad under it:

```lua
local context = UIKit.new("InputContext", { Name = "GAME_Menus", Priority = 1500, Sink = false })
local a = UIKit.new("InputAction", { Name = "Open_Shop", Type = Enum.InputActionType.Bool, Parent = context })
UIKit.new("InputBinding", { Name = "Keyboard", KeyCode = Enum.KeyCode.B, Parent = a })
UIKit.new("InputBinding", { Name = "Gamepad", KeyCode = Enum.KeyCode.DPadLeft, Parent = a })
a.Pressed:Connect(function()
	if Input.typing() then -- a TextBox has focus, or the chat bar
		return
	end
	Windows.toggle("Shop") -- the same key closes it; another window's key swaps
end)
context.Parent = player.PlayerGui
```

A key that isn't a window's goes in the same context with `Windows.addKey(id, key, pad, fn)`, so Controls can rebind
it and it can't clash. Rebinding sets the binding's `KeyCode` (`Windows.setKey(id, key)`); while a key is being
picked, `Windows.setKeysEnabled(false)` stops the old key from opening a window.

### Controller and touch

- `Input.touch()` and `Input.pad()` read `UserInputService.PreferredInput`; `Input.onChange(fn)` fires when the
  player switches. Use it to swap hints ("TAP" or "PRESS LB") and the hotbar's size (84 or 92 canvas px).
- `Input.name(action)` gives the player's own key or pad button for a hint.
- `Input.tap(button, fn)`: a button that lies over the thumbstick lets a thumb through and only counts a quick tap.
- `Input.typing()` is true while a box or the chat bar has focus, and `Input.typed()` for 0.1 s after.
- **The thumbstick hides during the key action.** Off Cliffs sets `GuiService.TouchControlsEnabled = false` for a
  dive, so the stick doesn't cover the view on a phone, and turns it back on when the dive ends.
- The gamepad selection ring is white, 4 px; text is at least 18 px on a 1080p TV.

### Reduced motion

| Motion setting | Buttons | Loops (gleam, pulse, spin, wiggle) | Bursts | Windows |
|---|---|---|---|---|
| Full | grow and press | play | 12 icons | scale 0.85 to 1 |
| Reduced | colour change only (`#FFFFFF`, `#E2E2E8`, `#BEBEC6`) | stop | one flash | appear and go at once, no scale |
| Off | colour change only | stop | none | appear at once |

Shake and flashes are separate: a big reveal checks `shake > 0` and `motion == "Full"` before shaking the camera,
and `flashes` before a white flash.

### Haptics (phones, tablets and controllers)

Asked for by the reference game's designer in round four: "also make sure there are vibrations and haptic feedback
on phone and tablet". `starter/src/client/Haptics.luau` uses Roblox's `HapticEffect` (most iPhones, Pixels and
Galaxies, PlayStation and Xbox pads).

**What fires a buzz:** the game's own sounds. `Sfx.play` and `UISound` call `Haptics.sound(name)` for every sound
they play for you, and a sound that should be felt has a line in `OF_SOUND`. A sound's variants (`pluck_1`,
`pluck_2`) are felt as their stem. A buzz is felt even with the sound turned down.

| Kind | Made of | Gap | Felt for (Roll Up Animals) |
|---|---|---|---|
| `tap` | Roblox's `UIClick` | 0.06 s | a button press, buy, a sale, a power gain, a die appearing |
| `tick` | Custom: 0.32 at 0 ms, 0.12 at 35, 0 at 60 | 0.07 s | an animal sticking to the ball (a fast run of them is a purr, not a rattle), an egg wobble |
| `thud` | Custom: 0.85 at 0 ms, 0.45 at 50, 0 at 140 | 0.1 s | a die landing, each egg crack |
| `bump` | Roblox's `GameplayCollision` | 0.18 s | a shove, the ball full, a landing, a prize knocked loose |
| `boom` | Roblox's `GameplayExplosion` | 0.45 s | the cannon firing, the ball popping, the egg opening, a rebirth, a stampede's horn |
| `swell` | Custom: 0.1 at 0 ms, 0.45 at 180, 0.75 at 300, 0 at 360 | 0.3 s | the ball sizing up, the cannon straining, the egg growing |
| `notify` | Roblox's `UINotification` | 0.6 s | a gift, a quest done, REBIRTH READY, a rare one walking in, claim |

**How strong:** `Haptics.buzz(kind, strength)` takes 0 to 1. A Custom kind is scaled in four steps (its curve
multiplied by step / 4) and each step is made once and cached; Roblox's own kinds play as they are. The
`HapticEffect` instances live in a Workspace folder `GAME_Haptics`.

**Who feels it:** only a touch screen or a controller (`PreferredInput` is not `KeyboardAndMouse`; older clients fall
back to `TouchEnabled` or `GamepadEnabled`). Only your own sounds; another player's never buzz.

**The off switch:** Settings > Controls > "Vibration (phones, tablets and controllers)", key `vibration`.

Adding one:

```lua
-- starter/src/client/Haptics.luau, OF_SOUND:
coin_pickup = "tick",
boss_slam = "boom",

-- or straight from code, at half strength:
Haptics.buzz("thud", 0.5)
```

Call `Haptics.start()` once at boot (it makes the folder and reads the setting).

## References

- `references/gui/window-settings-desktop.jpg`: the Settings window, its rows and its six tabs.
- The buzz table above is Roll Up Animals' whole map; its sound names are in [Sound and music](19-sound-and-music.md).

## Before calling it done

- [ ] Every window has a key row in Controls and a pad button, and none is drawn on screen.
- [ ] Every key works, the same key closes, X and B close, and nothing fires while typing in chat.
- [ ] Rebinding refuses a reserved key and a key another row has, with a toast saying why.
- [ ] A changed setting acts at once, survives a rejoin, and Reset brings back the defaults.
- [ ] Every sound group has a slider; Master and Music work; the interface's clicks obey Button sounds.
- [ ] Motion Reduced and Off, Shake 0, Flashes Off, Effects Minimal: each tried once.
- [ ] On a phone (or Studio's phone emulation with a pad), the felt sounds buzz, nothing buzzes for another player,
      and Vibration off stops all of it.
- [ ] `Haptics.start()` and the settings' load run once at boot; the console is clean.

## Mistakes that already happened

| What happened | Why | What to do |
|---|---|---|
| The reference game's designer had to ask for keys to stay off the screen: "all have a key binding ... but don't show the controls have it in settings somewhere" | keys drawn on buttons clutter a kid's screen, and most players never use them | keys are listed only in Settings > Controls (rule 5) |
| When the Daily Ball was taken out of Roll Up Animals, its key G was free and went to the new backpack; the docs still named the old one for a while | a removed feature's key and its Controls row were left behind | when a window or panel goes, remove its key row and its binding in the same change, and give the key to its replacement on purpose |
| Round four's haptics were "seen sent, never felt": no real phone or tablet was tried | Studio on a Mac has no vibration, and the reference build ended before a device test | before calling haptics done, feel them on a real phone (or a controller set as the preferred input) |
| The first settings list (Unbox An Animal's) was written as "a first list for [the designer] to cut" and had rows the game never needed (an announcer's voice, streamer mode, codes) | a list written before the game existed | write a row only when the thing it controls exists; the starter's list is the trimmed one |

Traps the code already guards against (keep the guards when you change it): a key acting while the player types in
chat (`Input.typing()` checks a focused TextBox and `ChatInputBarConfiguration.IsFocused`); the key being picked in
Controls opening its window (`Windows.setKeysEnabled(false)` while picking); an extra key bound outside the menus'
context clashing with a window's (`Windows.addKey`); a fast run of the same buzz rattling the phone (every kind has a
gap).
