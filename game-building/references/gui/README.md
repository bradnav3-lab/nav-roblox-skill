# GUI, pictures and store art: reference pictures

Pictures of Roll Up Animals' interface (Studio playtests, shrunk), its Codex pictures on contact sheets, and its
store art. "desktop" was taken at 1920 × 1080, "phone" at 844 × 390, "tablet" at 1024 × 768 with touch, "wide" at
2560 × 1080. Each line says what to look at and which chapter uses it:
[10](../../manual/10-gui-and-hud.md) GUI and HUD, [11](../../manual/11-settings-keys-haptics.md) settings, keys and
haptics, [12](../../manual/12-pictures-with-codex.md) pictures with Codex, [13](../../manual/13-store-art.md) store
art. These are the default look; a reference from your user overrides it.

## The HUD and the backpack

| Picture | What to look at | Chapter |
|---|---|---|
| `hud-desktop.jpg` | the whole HUD at a computer size: SHOP and INDEX bars top-left, ANIMALS and REBIRTH squares top-right, the three black top-bar circles (GIFTS, BACKPACK, Settings) beside Roblox's buttons, the counters bottom-left with nothing behind them, the hotbar's three squares plus the ringed fourth while an animal from the backpack is held, the middle of the screen empty | 10 |
| `hud-phone.jpg` | the same HUD at 844 × 390: the columns scaled until the bars sit 44 px apart, the hotbar's bigger squares, nothing under the jump button | 10 |
| `hud-tablet.jpg` | the HUD at 1024 × 768 with touch: the taller screen, the hotbar at finger size | 10 |
| `backpack-desktop.jpg` | the backpack panel: no header surface and no blur, BACKPACK and "17 / 100", the SEARCH box, 2.5 rows of cards the hotbar's size, 6 a row, rarity colours, the gold lock badges; the HUD still there | 10 |
| `backpack-phone.jpg` | the backpack at a phone size: 5 cards a row, the panel clear of the thumbstick | 10 |

## The windows

| Picture | What to look at | Chapter |
|---|---|---|
| `window-animals-desktop.jpg` | the ANIMALS window: the Sun header with the count, the hanging corner icon, rarity-coloured tiles with portraits and green earnings, size tags, dark EMPTY slots; the picked one big on turning rays at the right with LOCK and UNEQUIP | 10 |
| `window-index-desktop.jpg` | the INDEX: WORLD and RARE tabs as stickers with words, the FOUND progress bar, a zone's Codex banner with its name, count and bonus, found tiles in colour and unfound ones as dark silhouettes | 10, 12 |
| `window-rebirth-desktop.jpg` | REBIRTH: YOU NEED, YOU RESET, YOU KEEP on the left, YOU GET and FOREVER tiles with tilted corner tags on the right, the one big button | 10 |
| `window-shop-desktop.jpg` | the Robux SHOP: feature cards with halftone and gleaming titles, price pills, the tabs down the right edge, SOON in grey while no product exists | 10 |
| `window-shop-phone.jpg` | the SHOP at a phone size: the window grown to the phone's height share, tabs still finger-sized. Older: the top bar still shows the Daily circle, later replaced by BACKPACK | 10 |
| `window-sell-desktop.jpg` | the SELL window: Lime header with "10 / 100", tiles with sell prices and HELD and LOCKED tags, SELL ALL in Hot with its total beside it, the right panel with SELLS FOR, LOCK and SELL | 10 |
| `window-sell-phone.jpg` | the SELL window at 844 × 390: how a 736 × 424 window fits a phone | 10 |
| `window-settings-desktop.jpg` | the Settings window: rows 52 tall in a dark list, sliders, toggles and chips on the right, six tab stickers down the right edge | 10, 11 |
| `window-gifts-wide.jpg` | the GIFTS window at 2560 × 1080: the Playtime tab's ten gifts, claimable ones on rainbow, countdowns on the rest, one big CLAIM; how a window stays its size on a wide screen | 10 |
| `confirm-sure-desktop.jpg` | the "SURE?" box: a 520 × 260 Steel window with the info icon, the question, YES in Lime and NO in Hot | 10 |
| `buttons-closeup.png` | the kit's parts close up on the warm grey, labelled: bar buttons, squares, the top-bar circle, a window header, item tiles, LOCK and SELL, the HUD counters, a hotbar slot. Look at the lip, the outline, the studs, the two shines and the word's outline | 10 |

## Codex pictures

| Picture | What to look at | Chapter |
|---|---|---|
| `icons-sheet.png` | the interface icons on the warm grey `#66615D`: the chunky toy finish, the thick dark outline, the white glints, no studs, no writing | 12 |
| `glyphs-sheet.png` | the top-bar glyphs: plain white shapes that read at 24 px in a black circle | 12 |
| `portraits-sheet.jpg` | animal portraits, normal and silly, block-built and Meshy: the silly twin changes only the face | 12 |
| `mutations-sheet-crop.jpg` | four animals in the six mutation looks, normal and silly. The names under the pictures overlap; that is the contact sheet tool's labels, not the art | 12 |
| `badges-sheet.png` | badge plates: an icon on a round plate, numbers set by script, everything inside the circle | 12 |
| `banner-zone-example.jpg` | one INDEX banner, 1020 × 250: a wide scene, no characters, what matters in the middle band | 12 |
| `textures-preview.png` | the five script-drawn textures (stud tile, shine, glow, halftone, sunburst) on dark, the stud tile also on Hot pink | 10, 12 |
| `ui_art.example.json` | the shape of `config/ui_art.json` (an upload cache written by `tools/ui_art_pack.py`: file, sha, decal id, image id, ids shown as 0) and sample prompt lines from `tools/codex_ui_art.py` | 12 |

## Store art

| Picture | What to look at | Chapter |
|---|---|---|
| `store-thumbnail-chase-words.jpg` | the plain game style: flat daylight, a blue sky, a stud lawn, three things far apart read left to right, the real default avatar with the smug grin, a red `!!`, the words in the top-right corner (the name in white, one true number in a smooth rainbow) | 13 |
| `store-thumbnail-chase-plain.jpg` | the same picture with no words, for the words-against-none test | 13 |
| `store-thumbnail-golden-words.jpg` | a lucky-prize thumbnail: the odds "1 IN 17" read from the config | 13 |
| `store-thumbnails-sheet-light.png`, `store-thumbnails-sheet-dark.png` | five thumbnails at 220 × 124, the size a Home card is really seen, on both themes | 13 |
| `store-icon.png` | the 512 icon: one big subject filling the square, read at 150 px | 13 |

## The font

`art/store/Montserrat-Black.ttf` (in this folder's `art/store/`) is Montserrat Black by the Montserrat Project
Authors, under the SIL Open Font License 1.1, which allows it to be copied, used, bundled and shared with software,
but not sold on its own. The scripts use it to set words into pictures (`tools/store_art_pack.py`,
`tools/badge_art.py`, `tools/contact_sheet.py`); in the game the kit uses Roblox's built-in Montserrat at Heavy
weight. The licence and the font's copyright line are in `art/store/OFL.txt`, beside the font; keep the two
together whenever the font is copied.
