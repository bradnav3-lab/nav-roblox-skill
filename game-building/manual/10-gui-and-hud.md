# 10. GUI and HUD

Everything the player sees flat on the screen: the HUD around the edges, the windows, every button, card, tile,
price, counter, toast and "SURE?" box. Read this before you draw any of it, and again before step 8 of the guide
("The interface"). The look below is Roll Up Animals', which took it from Unbox An Animal's interface rules and laid
its windows out the way Fight for Animals does. The kit that draws it is already in the starter:
`starter/src/shared/UIKit.luau`, `starter/src/client/UIParts.luau`, `starter/src/client/Windows.luau`,
`starter/src/client/UIFx.luau` and `starter/src/client/Game/Windows/Kit.luau`. Pictures come from
[Pictures with Codex](12-pictures-with-codex.md); settings, keys and vibration from
[Settings, keys and haptics](11-settings-keys-haptics.md). Effects that fly across the screen during a reveal are in
[`../../vfx-sfx-animation/SKILL.md`](../../vfx-sfx-animation/SKILL.md).

## Rules (always)

These hold whatever the look is, and whatever your user's references show.

**One kit**

1. **Every button, frame, card and HUD element comes from the kit,** never styled by hand in one place. If the kit
   can't draw something, add it to the kit, then use it. One recipe for every surface is what makes 200 screens look
   like one game.
2. **One font in the whole game.** Words are never inside a picture: Codex never draws a letter or a digit, and every
   number on screen is set by code from the config.
3. **Numbers come from the config and one formatter.** Use `UIKit.short` (1.2K), `UIKit.rate` (+$4.5/s) and
   `UIKit.times` (×2) everywhere. Two formatters showed the same income two ways in Roll Up Animals (see the mistakes).

**Sizes and safe places**

4. **Draw on one design canvas and scale it.** The kit's canvas is 1280 × 592. Every ScreenGui's content sits in
   `UIKit.root(gui)`, which scales it by `clamp(min(w / 1280, h / 592), 0.45, 1.6)` times the player's own size
   setting (0.8 to 1.2). Never place anything in real pixels.
5. **Every touch target is at least 44 real pixels** on its short side. `UIKit.hit` gives every button a
   `UISizeConstraint` of 44 ÷ scale, and `UIKit.capTouch(b, maxW, maxH)` stops a grown hit box from covering its
   neighbour.
6. **Stay out of Roblox's places.** Content roots use `ScreenInsets = CoreUISafeInsets` (the top bar row uses
   `TopbarSafeInsets`). Nothing goes over the jump button. Anything over the thumbstick (the cash counter, on a phone)
   lets a thumb through: `Input.tap(button, fn)` sets `Active = false` and counts only a quick tap (under 0.5 s,
   moving under 14 px).
7. **While playing, the middle 60% × 60% of the screen is empty,** and the HUD covers under 10% of the screen.
8. **A window is never bigger than 61% of the canvas wide and 72% high** (780 × 424 at most; `UIKit.windowFit`).
   One window at a time. The same key closes it, tapping outside closes it, the X closes it, B closes it on a pad.
9. **Check every screen at the five sizes:** 844 × 390 (a phone), 1280 × 592 (the canvas), 1024 × 768 (a tablet),
   1920 × 1080 (a computer) and 2560 × 1080 (a wide screen). Nothing cut off, nothing overlapping. How to take the
   pictures is in [Studio and sync](02-studio-and-sync.md) and [Testing and release](20-testing-and-release.md).

**Building and loading**

10. **The player never waits.** No loading screen. Every window is built once, hidden, at join, one window per
    frame; opening one only shows it and fills it from the client's copy of the save. Textures and the HUD's icons
    are preloaded from `ReplicatedFirst` (`starter/src/first/Preload.client.luau`). A picture not loaded yet shows
    its surface colour, never a grey box or a broken image.
11. **Never fade a window with a CanvasGroup.** It softens every letter, and a switched-off ScreenGui keeps a stale
    size that shows only on a real phone. Windows scale in and out instead.
12. **Every ScreenGui draws by `ZIndexBehavior = Sibling`.** With Global, the kit's white word fell under its own
    shadow (see the mistakes). `UIKit.root` sets it; set it on any ScreenGui you make yourself.
13. **No Robux window opens unless the player pressed a button with a price on it.** See
    [Monetization](09-monetization.md).
14. **Keys are never drawn on screen.** Each window has a key, listed in Settings > Controls only
    ([Settings, keys and haptics](11-settings-keys-haptics.md)).
15. **Reduced motion is honoured everywhere** (the Motion setting): no wiggles, no bursts, windows appear and go at
    once without scaling.
16. **The client asks, the server decides.** A button sends a request with typed arguments; it never sends an amount
    or a price. See [Saves, remotes and security](05-saves-remotes-security.md).
17. **A reveal is saved before it is shown,** and what the screen says is what was given. A window that wants to open
    by itself waits until no reveal or show is playing, and a show closes any open window first.

## The look (default, a reference overrides it)

If your user sent pictures of another game's interface, match those instead and keep only the rules above. Describe
the references in words in your game's `BIBLE.md`; never copy another studio's art into the game.

The look in one line: **loud toy-plastic buttons with studs, on quiet see-through black windows, all in one fat
font with a black outline.** See `references/gui/buttons-closeup.png` first.

### The surface stack

Every button and card is the same stack of layers, back to front. H is the surface's height. `UIKit.surface` draws
all of it.

| Layer | What | Size and strength |
|---|---|---|
| Glow | a soft halo of the family's glow colour, 9-slice | 0.26 H out from the edge, 45% see-through; HUD buttons and featured cards only |
| Lip | a second, darker copy under the face, the "thickness" | max(3, 0.07 H) tall, the family's lip colour |
| Outline | a dark line round everything | max(3, 0.04 H), `#0D0D12` |
| Fill | the face: top colour to bottom colour | a vertical gradient; Rainbow runs left to right |
| Rim | a thin inner light line | max(1.5, 0.03 H), the family's rim colour, solid at the top fading to 40% at the bottom |
| Studs | a 2 × 2 checker of studs, one popped and one pressed | about 4 rows per bar height (a cell of clamp(0.25 H, 12, 22) px), quiet: strength 0.36 |
| Halftone | dots that grow toward one corner | cards and pills only, 20% |
| Shines | two white bars tilted 20° on the left third | 25% and 15% strong |
| Icon | one of Codex's pictures | on a bar: behind the word; on a square: on top, 70% of the width, may poke out |
| Word | upper case, white, black outline | see Type |

Corner radius: 0.15 H, never over 14 px. Window bodies, window headers, pills and tiles use 4 px. **Pressed:** the
face drops by the lip's height and the lip disappears. **Disabled:** grey `#6B7383` to `#565D6B`, the word 60%
white, no glow, no shine, no hover.

### Colour families

A family is five colours: the fill's top and bottom, the lip, the rim and the glow. Each job has one family, so a
player learns what a colour means.

| Family | Top | Bottom | Lip | Rim | Glow | Used for |
|---|---|---|---|---|---|---|
| Sun | `#FFD60A` | `#F9A006` | `#CB8909` | `#FFF3A0` | `#FFC21A` | cash, your animals, Legendary |
| Hot | `#F2456F` | `#F21F47` | `#B30A14` | `#FFC9D6` | `#FF5C7A` | close, sell, danger, rebirth, Mythic |
| Lime | `#E4F512` | `#7BF40E` | `#33D212` | `#F6FF9A` | `#9BFF2E` | buy, claim, yes, Robux price pills, Uncommon |
| Violet | `#7B30F4` | `#6603F4` | `#B40FE0` | `#C9A6FF` | `#C13BFF` | gifts, passes, Epic |
| Ice | `#E9F9F9` | `#7DF8F8` | `#13CACC` | `#FFFFFF` | `#7DF8F8` | index, info, Rare, UNEQUIP |
| Steel | `#F2F2F2` | `#9A9FA8` | `#5E636E` | `#FFFFFF` | `#C8CCD4` | settings, neutral, LOCK, tabs at rest, Common |
| Rainbow | stops `#F86146` `#F89E1F` `#F3E71F` `#56E920` `#2F7BFF` `#6A1DE5` `#C13BFF` | | `#3A1A8A` | | | the shop, featured offers, Divine, Secret |
| Azure | `#38ACFF` | `#0A58FF` | `#06309F` | `#C4E7FF` | `#4FB0FF` | spare |
| Ember | `#FF3A1C` | `#FF9A12` | `#A81F08` | `#FFD6AA` | `#FF6A1E` | spare |
| Tiki | `#3DF0C4` | `#10B898` | `#06705E` | `#CBFFF1` | `#3DFFD6` | helpers |
| Off | `#6B7383` | `#565D6B` | `#3B404B` | `#A3AAB6` | | disabled |
| Dark | `#2A2A33` | `#1D1D24` | `#0F0F14` | `#4A4A58` | | empty slots, the hotbar |

Rarity to family (`UIKit.RARITY_FAMILY`, `Kit.family`): Common Steel, Uncommon Lime, Rare Ice, Epic Violet,
Legendary Sun, Mythic Hot, Secret and Divine Rainbow (Secret's own Dark made an empty-looking tile, so tiles use
Rainbow). Mutation looks: Golden Sun, Frozen Ice, Lava Hot, Storm Steel, Rainbow Rainbow, Galaxy Violet.

Window bodies are straight black, 30% see-through, no studs. The one neutral is warm grey `#66615D`. Text is always
white with a black outline, and its contrast against what is behind it is at least 4.5:1 ignoring the outline.

### Type

- **One font: Montserrat Black** (`Enum.Font.Montserrat` at Heavy weight for fat words, Bold for body lines). The
  reference game's designer, on the first build: pixel letters out. `art/store/Montserrat-Black.ttf` is the same
  font for scripts that draw words into pictures.
- Buttons: **one word, upper case.** Word size about 0.66 of a bar's height; on a square, max(10, 0.3 × size).
- Outline: max(2, 0.1 × text size), plus a drop shadow of max(1.5, 0.07 × size) as a second label behind. High
  contrast (a setting) makes the outline 1.5 times thicker.
- Numbers abbreviated: 1.2K, 3.4M, 5B, 7T, then Qa Qi Sx Sp Oc No, three figures at most. Full numbers (1,200) are a
  setting.
- On a 1080p TV no text under 18 px.

### Components

Sizes are in canvas pixels (the 1280 × 592 canvas).

| Component | Kit call | What it is |
|---|---|---|
| Bar button | `UIKit.bar(parent, family, word, size, iconName?, opts)` | 3 : 1, one word, icon behind the word. HUD: 150 × 54 |
| Square menu button | `UIKit.square(parent, family, word, iconName, px, opts)` | 1 : 1, icon on top (0.86 of the size, centred at 40% height), word across the bottom (at 70%). HUD: 64 |
| Sticker | `UIKit.sticker(parent, iconName, px, opts)` | an icon on a surface 16% bigger, for tabs and small tags |
| Window | `UIKit.window(parent, title, family, iconName?, size)` | see below |
| Tabs | `UIParts.tabs(win, items, onPick)` | half-size stickers outside the window's right edge; the lit one in its family, the rest Steel; finger-sized (at least 38, 70 with a word) |
| Feature card | `UIParts.feature(parent, family, title, iconName, height, order, fall?)` | a wide card: halftone, glow, no studs, title 28 px with a gleam, a big icon tilted -6° that springs |
| Item tile | `UIKit.tile(parent, family, px, iconName?, tag?, opts)` | a dark-tinted square of the rarity's family (its colours shaded -45% to -60%), no studs or shines; the picture, a price or earning along the bottom, a size tag top-left, a mutation icon top-right |
| Price pill | `UIKit.pill(parent, family, amount, size, currency?, pressable?)` | radius 4, no lip, halftone; Lime with the Robux glyph (`utf8.char(0xE002)`) for Robux, the cash icon for cash |
| Gift square | `UIKit.gift(parent, px, order?)` | a Violet square with the gift glyph |
| Offer | `UIKit.offer(parent, family, big, word, price, size, iconName, opts, tag?)` | 2 : 1: a big multiplier or name, the price; "ONLY 3" on its bottom edge; a FOREVER tag in Sun tilted 18° |
| Cash card | `UIParts.cashCard(...)` | a diagonal card with a pile of cash and its price |
| Progress bar | `UIParts.progress(parent, family, size, words, order)` | `.set(fraction, words)`; keep the fill under 99.8% (see the mistakes) |
| Rarity label | `UIParts.label(...)` | a small pill in the rarity's family with its name |
| Rays | `UIParts.rays(parent, strength?)` | turning rays behind a picked item, 20°/s |
| HUD counters | in your HUD module | bottom left, nothing behind them (below) |
| Hotbar slot | `UIKit.slot(parent, px)` | Dark, 25% see-through face, gradient `#26262E` to `#050507`, the portrait 0.8 × 0.62, name and size under it, a white ring max(3, 0.06 px) when held |
| Backpack card | `UIKit.card(parent, family, px)` | the hotbar square's size in the rarity's family; a gold lock badge (no touch area of its own) |
| Backpack panel | `UIKit.panel(parent, title, size, opts)` | black see-through, 4 px outline, no header surface, no blur, no X; title 26 px, count "17 / 100" 16 px `#D7D7E0`, a SEARCH box 42% wide and 36 tall |
| Badge | `UIKit.badge(parent, px?)` | a Hot circle with "!", 20 px, on a button's top-right corner |
| Corner tag | `UIKit.cornerTag(parent, words, px, tilt?)` | NEW!, HUGE, tilted 16° |
| Toast and big words | your HUD module | just words with the outline, no box |
| "SURE?" box | `Kit.confirm(question, onYes, what?)` | a 520 × 260 Steel window with the info icon: the question in 24 px, YES Lime 190 × 64 and NO Hot 190 × 64 |

**The window** (`UIKit.window`): a header about 13% of the window's height (at most 56) in the window's family,
studded, 4 px lip and outline; the title in it at 0.7 of the header's height; the corner icon a third bigger than the
header, hanging off the top-left and tilted -12°; a Hot square X the header's height on the right; a body of
straight black, 30% see-through, 4 px outline, 4 px corners, 8 px padding, scrolling down only; the tabs outside the
right edge. A window that spends cash shows the cash counter over its top-right corner (`showCash`: the cash icon at
34 px and the amount at 24 px in `#4BE25C`).

### The HUD

Roll Up Animals' HUD, on the 1280 × 592 canvas. See `references/gui/hud-desktop.jpg`, `hud-phone.jpg` and
`hud-tablet.jpg`.

```
+------------------------------------------------------------------------------------------+
| (Roblox) (gift)(bag)(gear)                   ALPHAS 1:42                                 |
|          READY!                    headline / weather / event / tutorial lines           |
|                                                                                          |
| +-----------+  x 16, y 96                                                +------+        |
| |   SHOP    |  bars 150 x 54, 12 apart                     64 x 64 squares |ANIMAL|  16 px |
| +-----------+                                                 8 apart   +------+  from  |
| |   INDEX   |                                                           |REBIRT|  right |
| +-----------+                                                           +------+        |
|                                                                                          |
|                      the middle 60% x 60%: nothing while playing                         |
|                                                                                          |
|                              held animal's label lives in the world                      |
| $ 5.78K          <- cash 38 px, green        +------+------+------+------+               |
|   + 0/s          <- income 16 px, pale green | 1    | 2    | 3    | (4)  |  84 squares   |
| (fist) 0  SPEED 26  <- power 28 px, pale blue +------+------+------+------+  8 apart, 14 up |
| NEXT SIZE: SHEEP 10 <- 15 px, yellow                                                     |
+------------------------------------------------------------------------------------------+
```

| Place | What | Numbers |
|---|---|---|
| Left column | word bars (SHOP Rainbow, INDEX Ice), glowing | x 16, y 96, 150 × 54, 12 apart |
| Right column | squares (ANIMALS Sun, REBIRTH Hot); REBIRTH shows the next boost ("×1.5") | 16 from the right, y 96, 64 × 64, 8 apart |
| Top bar | Roblox-style black circles next to Roblox's own buttons: GIFTS (Violet face), BACKPACK, Settings | 44 px (clamp(bar height - 14, 32, 44)), colour (18, 18, 21) at 8% see-through, glyph 52%; the gift's timer under its circle, then READY! in Lime |
| Bottom left | the counters, nothing behind them | x 16, 10 up; cash icon 54 and cash 38 px `#4BE25C` (outline 4.5); "+" and income 16 px `#C4F59A`; power icon 44 and power 28 px `#7DF8F8`; SPEED 18 px Lime with glow; NEXT 15 px `#FFD60A` |
| Bottom centre | the hotbar (three squares, a fourth while holding one from the backpack), the run meter, the red alert ("YOUR PEN IS FULL!") | squares 84 on a computer, 92 on a touch screen (about 57 real px on a phone, 15% of its height), 8 apart, 14 up |
| Top centre | words only: the alpha clock, callouts, weather, events, the tutorial's line | 18 to 40 px, stacked, never overlapping |

On a phone the two columns are the computer's drawing scaled as one piece until the bars sit 44 px apart (36 tall
plus 8 gap); `k = max(1, 44 / (pitch × scale))`. The left-handed setting mirrors the columns. The menu buttons
gleam on hover and every 20 s; a badge on ANIMALS or REBIRTH breathes and shakes.

### Motion

| Name | What | Timing |
|---|---|---|
| Hover | grow to 1.08 | 0.12 s, Quad |
| Press | shrink to 0.94, the face drops onto the lip | 0.06 s; spring back 0.22 s, Back |
| Gleam | a white band across the word | 0.8 s small, 1.8 s bars, 3 s titles; 2 s pause; HUD buttons on hover and every 20 s |
| Jump | the icon hops 8 px | on hover |
| Lean | the icon tilts about 10° | on hover |
| Burst | 12 icons fly out | 0.6 s, reach 0.6 H |
| Spin | rays and sunbursts turn | about 20°/s |
| Spring | a tilt that settles | at most 10° |
| Pulse | grow to 1.22 and back | 0.18 s, every 2 s |
| Glint | a light band | 0.75 s, every 2.8 s |
| Window open | scale 0.85 to 1, Back; the corner icon lands 0.05 s late with a wiggle; the title gleams once; cards rise 12 px, 0.02 s apart | 0.22 s |
| Window close | shrink to 0.86, Quad In | 0.14 s |
| HUD steps back | groups slide off their edges (menu and side ±360 x, corner -460, bottom and hotbar down 240 and 600, top up 200) | out 0.14 s Quad In, back 0.24 s Back |
| Numbers | count up to their new value; rewards fly to their counter | `UIFx.countTo`, `UIFx.flyTo` |

Reduced motion: hover and press become a colour change (`#FFFFFF`, `#E2E2E8`, `#BEBEC6`), loops stop, a burst
becomes one flash, windows appear and go at once (no scale, and never a fade: see rule 11). Hover only plays when
the last input wasn't touch.

### Behind an open window

- **Blur:** a `BlurEffect` in Lighting (`GAME_UIBlur`) tweens from 0 to 14 (a setting can turn it off).
- **Dim:** a black sheet at 30% (transparency 0.7) over the world, which also closes the window when tapped.
- **The HUD steps back** (the slide above). The cash counter stays, at the window's top-right, only if the window
  spends cash.
- **One subtle effect** per window, in the family's glow colour, 8 to 15% strong: a sunburst (2.1 times the window,
  transparency 0.88, turning slowly), drifting studs (a 96 px tile at 0.9) or a few falling icons (7 copies of one
  icon). A setting turns these off; Minimal effects or reduced motion skip them.
- The camera doesn't move.

### The windows (Fight for Animals' layout)

In round two the reference game's designer asked for "the frames need to look a lot better with images and like how
the fight bosses for animals game looks", and, asked how, picked "Copy from its code". So every window has a picture
header, a dark body, rarity-coloured tiles with living portraits, and the picked item big on the right. Most windows
are 736 × 424 on the canvas. See `references/gui/window-*.jpg`.

| Window | Family, icon, key | Layout |
|---|---|---|
| ANIMALS | Sun, the fence and chick, M | the count "8 / 12" in the header; a grid of 101 px tiles in rarity colour, the portrait, earnings a second in green along the bottom, the size top-left, the mutation's look top-right, dark EMPTY slots; on the right (262 wide) the picked one big on turning rays, its name, zone, rarity label, earnings, WORTH $X, LOCK (Steel 112 × 44) and UNEQUIP (Ice, wide) |
| INDEX | Ice, the paw book, N | WORLD and RARE tabs (stickers with words); a progress bar "10 / 56 FOUND"; per zone a Codex banner 106 tall with the zone's name in two fat lines, "4 / 5" and "+5% CASH"; 86 px tiles, found in colour and unfound as dark silhouettes (an unfound rare shows its rarity, never "???"); on the right the picked one, where it lives, how to get it, its six mutation looks; a finished page lands as a big INDEX PAGE DONE! card |
| REBIRTH | Hot, the arrows and star, R | "3 / 12" in the header; left YOU NEED (a cash bar, alpha cards HOME! or MISSING), YOU RESET, YOU KEEP; right YOU GET, FOREVER as tiles with ×1.5 corner tags; one big REBIRTH N button that asks first, greyed with NEED $X / GO HOME FIRST and its picture hidden |
| SHOP (Robux) | Rainbow, the market stall, B | feature cards, one per offer, with the price pill and ODDS; tabs Featured (Rainbow), Passes (Sun), Laps (Ice), Boosts (Violet), Cash (Lime), Helpers (Tiki); SOON in Off grey until products exist |
| GIFTS | Violet, the gift, top-bar circle | tabs Playtime (Sun) and Quests (Lime); ten playtime gifts in two rows, the claimable ones on rainbow, a countdown on the rest, one big CLAIM; NEW GIFTS IN, PLAYED TODAY; quests as dark rows with a bar, the pay and DONE! |
| BALLS (cash shop) | its own family, L | item tiles with cash pills; the bought one says RIDING |
| SELL | Lime, the cash pile, opened by walking into the SELL ring | "10 / 100" in the header; 101 px tiles with the sell price, HELD and LOCKED tags; SELL ALL (Hot, 220 wide, 54 tall) with "8 FOR $19.5K" beside it; the right panel 262 wide: the picked one, SELLS FOR $X, PLACED: +$8/s, LOCK (Steel 112 × 44), SELL (Hot) |
| SETTINGS | Steel, the cog, P | rows 52 tall in a dark list; tabs Sound, Picture, Interface, Controls, Game, Extras |
| SURE? | Steel, the info icon | 520 × 260; the question; YES and NO |

The **backpack** is a panel, not a window (the HUD stays and you can walk): BACKPACK and "17 / 100", a SEARCH box,
2.5 rows showing, 6 cards a row on a computer, 5 on a touch screen, opened by its top-bar circle, G or LT, closed by
B or by any window opening. See `references/gui/backpack-desktop.jpg`.

## How to make it

### The order of work

1. **A sample sheet first:** one bar, one square, one window, one tile, one pill, in two families, at 844 × 390 and
   1920 × 1080. Show it to your user before building more. Off Cliffs showed its sheet in Studio over the real game
   view, each open choice as two or three versions side by side for the user to pick.
2. **The kit** is already in `starter/`. Change its constants (families, canvas, font) only if a reference demands
   it, and only there.
3. **The HUD** (it shows in every picture of the game).
4. **The shop window**, then the rest of the windows.
5. **The pictures** ([Pictures with Codex](12-pictures-with-codex.md)): the HUD's icons first. Until a picture
   exists, `Kit.img(name, fallback)` and `UIKit.icon` show the fallback or the surface colour.

### How the kit draws a surface without Figma

- The outline is a `UIStroke` (Outer) on the face; the rim is an inner `UIStroke` with a `UIGradient`
  (rotation 55°, transparency 0.05 to 0.4).
- The lip is a second frame behind the face, offset down by the lip's height.
- The studs are `tex_stud_tile` (white highlight, black shadow on clear) at `ScaleType = Tile` over the fill.
- The shines are one white layer the face's size with the face's own `UICorner`, the two bars drawn on it by a
  `UIGradient` at 20° (never an image clipped by `ClipsDescendants`: see the mistakes).
- The glow is `tex_glow`, 9-slice (SliceCenter 48, 48, 80, 80), transparency 0.45.
- Text is a `TextLabel` with a `UIStroke` and a second label behind it for the shadow.

Only five images are drawn by script (`tools/gen_ui_textures.py`: stud tile, shine, glow, halftone, sunburst; see
`references/gui/textures-preview.png`). Codex draws every other picture.

### The kit in code

The start order, in your `Game/Interface` module (Roll Up Animals' order):

```lua
-- every window registers itself first, then the HUD, then the window manager builds them one a frame
ShopWindow.start()      -- Windows.register({...}) inside
AnimalsWindow.start()
SettingsWindow.start()  -- starter/src/client/Game/SettingsWindow.luau
Kit.startConfirm()      -- the "SURE?" box
HUD.start()
Windows.start()         -- builds GAME_Backdrop, GAME_Windows and the effects layer, one window per Heartbeat
```

A HUD button:

```lua
local UIKit = require(Shared.UIKit)
local UIFx = require(Client.UIFx)
local Windows = require(Client.Windows)

local gui = Instance.new("ScreenGui")
gui.Name = "GAME_HUD"
gui.DisplayOrder = 5
gui.ResetOnSpawn = false
gui.Parent = player:WaitForChild("PlayerGui")
local root = UIKit.root(gui) -- scales the 1280 x 592 canvas; Sibling z-order; safe insets

local shop = UIKit.bar(root, "Rainbow", "SHOP", UDim2.fromOffset(150, 54), nil, {
	position = UDim2.fromOffset(16, 96),
	glow = true,
})
UIFx.button(shop, { jump = true, onPress = function()
	Windows.toggle("Shop")
end })

local rebirth = UIKit.square(root, "Hot", "REBIRTH", "icon_rebirth", 64, {
	anchor = Vector2.new(1, 0),
	position = UDim2.new(1, -16, 0, 96 + 64 + 8),
})
UIFx.button(rebirth, { lean = true, onPress = function()
	Windows.toggle("Rebirth")
end })
UIKit.badge(rebirth.holder) -- the red "!" when a rebirth is ready
```

A window:

```lua
Windows.register({
	id = "Sell",
	title = "SELL",
	family = "Lime",
	icon = "icon_cash",
	size = Vector2.new(736, 424),
	effect = "icons",      -- one of "sunburst", "studs", "icons"
	showCash = true,       -- it spends or pays cash: the counter stays at its top-right
	build = function(win)  -- win: UIKit.Window {holder, header, title, close, body, scroll, tabs, size, family, headerH}
		local page = Kit.page(win, "Tiles", 8)
		local grid = UIParts.grid(page, Vector2.new(101, 101), 8, 1)
		local sellAll = Kit.button(win.body, "Hot", "SELL ALL", UDim2.fromOffset(220, 54), function()
			Kit.confirm("Sell 4 animals for $8.59K?", function()
				Store.send("sell_all", {}) -- the server works out what and how much
			end)
		end, { anchor = Vector2.new(0, 1), position = UDim2.new(0, 8, 1, -8) })
		return {
			rise = { sellAll.holder }, -- rises in as the window opens
			onOpen = function()
				-- fill the tiles from the client's copy of the save; never wait on the server here
			end,
		}
	end,
})
```

Tabs, a tile and a price:

```lua
local tabs = UIParts.tabs(win, {
	{ id = "Featured", icon = "icon_star", family = "Rainbow" },
	{ id = "Passes", icon = "pass_VIP", family = "Sun" },
}, function(id)
	showPage(id) -- a tab must SHOW its page, not only light up (see the mistakes)
end)

local tile = UIKit.tile(grid, Kit.family("Epic"), 101, "portrait_Camel", "HUGE")
UIKit.text(tile.face, UIKit.short(13500), 20, { font = "fat", color = Color3.fromHex("4BE25C") })
local price = UIKit.pill(card, "Lime", "99", UDim2.fromOffset(120, 40), "robux", true)
```

Opening, closing and keys:

```lua
Windows.open("Index", "Rare") -- opens INDEX on its RARE tab
Windows.close()
Windows.onChange(function(id) -- id is the open window, or nil
	slideHudGroups(id ~= nil) -- your HUD module: its groups slide off their edges while a window is open
end)
Windows.addKey("Backpack", Enum.KeyCode.G, Enum.KeyCode.ButtonL2, toggleBackpack) -- a key that is not a window's
```

Numbers: `UIKit.short(1250000)` gives "1.25M", `UIKit.rate(4.5)` gives "+$4.5/s", `UIKit.times(2)` gives "×2".
`UIKit.setFullNumbers(true)` (the Numbers setting) switches every one to "1,250,000".

### Trying every size in Studio

`UIKit.setTestSize(Vector2.new(844, 390))` draws every screen at a phone's size inside the Studio window. Roll Up
Animals wired it to a Workspace attribute, read only in Studio:

```lua
if RunService:IsStudio() then
	local function testSize()
		local v = workspace:GetAttribute("GAME_TestSize")
		UIKit.setTestSize(if typeof(v) == "Vector2" then v else nil)
	end
	workspace:GetAttributeChangedSignal("GAME_TestSize"):Connect(testSize)
	testSize()
end
```

Set the attribute during play only (test switches never go into the saved place). For exact screenshots, add a
custom device to `StudioDeviceSimulatorService` during play and remove it afterwards: see
[Studio and sync](02-studio-and-sync.md).

## References

Pictures in `references/gui/` (its `README.md` says what to look at in each):

- the HUD: `hud-desktop.jpg`, `hud-phone.jpg`, `hud-tablet.jpg`;
- the backpack and hotbar: `backpack-desktop.jpg`, `backpack-phone.jpg`;
- the windows: `window-animals-desktop.jpg`, `window-index-desktop.jpg`, `window-rebirth-desktop.jpg`,
  `window-shop-desktop.jpg`, `window-shop-phone.jpg`, `window-gifts-wide.jpg`, `window-sell-desktop.jpg`,
  `window-sell-phone.jpg`, `window-settings-desktop.jpg`, `confirm-sure-desktop.jpg`;
- the parts close up: `buttons-closeup.png`; the five textures: `textures-preview.png`.

## Before calling it done

- [ ] Every element on the screen came from the kit; nothing styled by hand.
- [ ] One font; no words or digits inside any picture.
- [ ] Every number from the config, through `UIKit.short`, `UIKit.rate` or `UIKit.times`.
- [ ] Pictures at all five sizes (844 × 390, 1280 × 592, 1024 × 768, 1920 × 1080, 2560 × 1080): nothing cut off,
      overlapping, under Roblox's buttons, under the jump button, or in the middle 60% × 60% while playing.
- [ ] Every button at least 44 real px on a phone, and no hit box over a neighbour.
- [ ] Every window opens at once (built at join), shows its content from the client's save copy, closes by its key,
      by X, by tapping outside and by B.
- [ ] Every tab shows its own page.
- [ ] Blur, dim, the HUD stepping back and the one effect behind each window; all of them off with the settings.
- [ ] Motion set to Reduced and Off: nothing wiggles, windows appear and go at once.
- [ ] No CanvasGroup fade on any window; every ScreenGui uses Sibling z-order.
- [ ] A reveal or show is never under a window, and no window opens by itself over one.
- [ ] The console is clean of your own errors.

## Mistakes that already happened

| What went wrong | Why | The fix |
|---|---|---|
| Every rounded button, the dice and the round ×2 LAPS bubble showed faint square corners (the designer: "the background square you can barely see ... fix them all") | the shine was an image clipped by `ClipsDescendants`, which clips square, not round | the shines became one white layer with the face's own `UICorner`, the bars drawn by a `UIGradient`; the halftone was cut to the face's height and given its corners too |
| The gift timer under the top-bar circle came out dark | that ScreenGui drew by Global z-order, so the kit's white label fell under its own shadow label | every ScreenGui uses `ZIndexBehavior = Sibling` |
| Windows faded with a CanvasGroup looked soft, and a switched-off layer kept a stale size on a real phone | CanvasGroup re-renders its content; a disabled ScreenGui doesn't update its size | windows scale, never fade with a CanvasGroup; `UIKit.root` waits two Heartbeats after a layer is switched on before trusting its size |
| The first build used pixel letters | a second font for flavour | the designer took them out: one font, Montserrat Black |
| The GIFTS window opened blank | its tab lit up but its page was never shown | a tab's `onPick` shows its page; test every tab |
| A Big Piglet's card said +$4/s while the HUD said 4.5/s, and a Chick (0.5/s) would have said +$0/s | the reveal used the plain number format, which drops decimals under 1,000 | every income goes through `UIKit.rate` |
| "x2" in some windows and "×2" in others | each window had its own copy | `UIKit.times` everywhere |
| The big callout covered the headline at 844 × 390 | both were placed at fixed heights | top words stack: a callout moves under the lowest line showing |
| The tutorial's "CLICK REBIRTH!" sat over an open window, and REBIRTH READY opened by itself over a reveal | nothing checked what else was on screen | a window that opens by itself waits for a free screen; the tutorial goes quiet while a window is open; a show closes open windows |
| On the phone, the held animal's words lay on top of the open backpack | the label lives in the world and ignores the HUD | labels hide while they would cover a HUD panel (Roll Up Animals' `Hotbar.covers`) |
| A sale's toast sat on the SELL window's tiles | toasts have a fixed place | the amount rises over the picked tile instead |
| Roblox's thumbstick sat over the cash counter at 844 × 390 | the counter sits bottom-left like the stick | `Input.tap` lets a thumb through the counter; only a quick tap counts |
| The greyed REBIRTH button's words ran over its picture | the picture stayed while the words grew longer (NEED $X) | the picture is hidden while the button is greyed |
| "NumberSequence: all keypoints must be ordered by time" | a gradient fill at 100% put two keypoints at the same time | the fill is held under 99.8% |
| An unfound rare said "???" and its "how to get it" was cut off | placeholder text; a short note box | it shows its rarity, as on WORLD; shorter words, a taller note |
| The frame rate read 15 fps in a check | Studio was behind other windows, and Roblox throttles a background window to 15 | never judge frame rate while Studio isn't in front |
| Fight for Animals' windows were too small on a phone until the first fight, and its power reel stopped on Meteor but gave Tide | the first layer the kit made was switched off and still 800 × 600, and every window took its limit from it; the reel worked a tile's place out from an `AbsoluteSize` divided by `UIKit.scale()`, the scale of another layer | nothing is measured from a layer that is off (the starter's `UIKit` fits it as its like that is on); count places in the frame's own pixels; spin a reel at a phone size and check it rests on what the server gave |
| A shaking button's words and picture spilled out of it (Roll Up Animals, Unbox An Animal) | Roblox does not clip inside a rotated frame | shake by position, and rotate only a leaf (the icon) |
| Shrink-to-fit words came out too big on a small phone (the tuna fishing game, Unbox An Animal) | a `UITextSizeConstraint`'s size cap ignores `UIScale` | the cap is the design size times the canvas's scale, set again when the scale changes; the kit does this, and words made outside it must too |
| A purchase's celebration played under Roblox's "Purchase completed" box (Unbox An Animal) | the box stays up for a few seconds after the receipt | effects after a purchase wait for the box to close, 12 s at most |
| Words pinned over a 3D thing sat a notch off on phones (Unbox An Animal) | `WorldToViewportPoint` ignores the top inset | place it at `WorldToScreenPoint` minus the layer's `AbsolutePosition` |
| Fight for Animals' DEV button sat on the jump button, and its fight buttons touched on a phone | extras were placed by hand, and the kit's outline is drawn outside each cell | extras follow the safe places too; leave the outline's width between cells |
| A window's pictures stayed solid while the window faded (BreedASlime) | a picture follows `ImageTransparency`, not `BackgroundTransparency` | fade pictures and words through one helper |
| A button's pop-in and its press fought, and it ended the wrong size (BreedASlime) | both tweened one `UIScale` | one `UIScale` for each job |
| A texture laid over a panel washed out its words (BreedASlime) | the texture had a higher ZIndex than its siblings | a texture layer sits at ZIndex 0, under the content |
| Closed windows kept their rays and pulses running (BreedASlime) | the loops started when the window was built at join | a closed window parks its idle loops and starts them when it opens |
| Some outlines stopped drawing in a busy scene (BreedASlime) | Roblox draws at most 31 `Highlight`s at once, and none inside a ViewportFrame | keep 24 or fewer; outline a ViewportFrame's model another way |
| Labels over the world ended about 30% smaller than in the first build (Roll Up Animals) | the first ones were sized for a computer | start in-world labels smaller and judge them at 844 × 390 |
| An index "page done" card gave a reveal away (Roll Up Animals) | the card came the moment the animal was rolled | a card about a result waits until its reveal has finished |
