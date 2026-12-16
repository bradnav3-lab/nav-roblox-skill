# 12. Pictures with Codex

Every flat picture in the game (icons, round glyphs for the top bar, shop item tiles, animal or character portraits
and their silly twins, mutation portraits, index banners, badge plates and store art) is drawn by the Codex CLI,
except five textures drawn by script. This chapter says what to ask for, how the job runner works, how a raw
picture becomes a finished one, how pictures are packed, uploaded and found by the kit, and what it costs. Read it
before the first picture job, and before step 9 of the guide ("Pictures"). Where pictures go on screen is
[GUI and HUD](10-gui-and-hud.md); store thumbnails and the icon are [Store art](13-store-art.md); uploads in general
are [Uploads with Open Cloud](03-uploads-open-cloud.md).

## Rules (always)

1. **2D pictures are Codex's job,** except the five textures drawn by `tools/gen_ui_textures.py` and tiling
   textures a script can draw exactly (water ripples, uploaded as `Image`). Never draw a game picture by hand or in
   another tool.
2. **Codex never draws a word, a letter or a digit.** A script sets every word and number (the kit at run time, or
   `tools/store_art_pack.py` and `tools/badge_art.py` for files). A ladder of upgrades reads by how many things are
   drawn (one bolt, two bolts, three), never by digits.
3. **One Codex job at a time,** across every session in the folder. The runners wait while `pgrep -f "codex exec"`
   finds another. On an 8 GB Mac two image jobs at once crashed the machine.
4. **Write the list before the batch.** Nothing is drawn that the game won't use. Put the count in your progress
   log.
5. **Two tries at most** for any picture: the first, and one more if it came back wrong. Keep every raw picture,
   both tries.
6. **A job that failed or timed out is never sent again.** It may already be paid for. Look in `art/gui/raw/` for
   what it made first.
7. **Two jobs in a row that deliver nothing means the usage limit** (or a failure). Stop, say so, and say when the
   window comes back. The runners stop by themselves with exit code 3.
8. **Codex runs sandboxed to its art folder with its browser and computer-use plugins off,** so nothing takes over
   the screen.
9. **Uploads only through `tools/opencloud.py`,** as your game's owner, with your user's own key. Never another
   game's asset ids, never Studio's import, never the Creator Dashboard by hand, never an id typed into code. Ids
   live in `config/ui_art.json`, written by the tool.
10. **Original work only.** No character, logo or style lifted from a film, show, game or brand. A reference
    picture from your user gives the *finish* (line weight, shading, colour), never the objects in it.
11. **Store art and badges stay files** until your user says yes to each upload. See [Store art](13-store-art.md).
12. **Nothing Roblox would moderate, even for a scary game.** No blood, red pools, stains, wounds, bodies or skulls,
    and no dark blot on a plain background (it reads as a pool). Look at every picture before it is uploaded: one
    picture of a red pool cost the designer's account a three-day suspension ([Uploads](03-uploads-open-cloud.md),
    section 8).

## The look (default, a reference overrides it)

The default finish, from Roll Up Animals: **a fat, chunky 3D toy drawn as a clean 2D game icon.** Big simple shapes,
rounded corners, slightly inflated. Flat cel shading in two or three tones a colour. One very thick near-black
outline (`#0D0D12`) round the whole shape, the same weight everywhere. Two or three small white glints on the
upper-left edges. Loud sunny colours. Front three-quarter view from a little above, tilted a few degrees.

**Never in a picture:** studs or brick bumps (the kit adds studs to surfaces, and studs on icons read as a toy
brand), text or symbols that read as writing, ground, shadow discs, frames or badges behind the object, glow, light
rays or floating sparkles, background gradients, photo-real materials, anything from a brand.

If your user sends references, put one or two of their approved pictures (or the first icons your user approves) in
`art/gui/refs/style/`. Every icon, glyph, item and animal job attaches them, and the prompt says to copy their
finish, never their objects. Describe the references in words in your bible; never copy another studio's pictures
into the game.

See `references/gui/icons-sheet.png`, `glyphs-sheet.png`, `portraits-sheet.jpg`, `mutations-sheet-crop.jpg`,
`badges-sheet.png` and `banner-zone-example.jpg`.

### The kinds of picture

| Kind | Name pattern | Drawn on | Finished size | A job holds |
|---|---|---|---|---|
| icon | `icon_<what>`, `tab_<tab>`, `pass_<id>`, `prod_<id>`, `look_<mutation>` | pure magenta `#FF00FF` or pure green `#00FF00` (whichever the object doesn't use) | 512 × 512, transparent | 4 |
| glyph | `glyph_<what>` | pure white shape on pure black, no outline, readable at 24 px | 256 × 256, white on clear | 4 |
| item | `wheel_<n>`, `ball_<n>` (your shop's things) | a key colour; drawn from the item's own Blender render | 512 × 512 | 4 |
| animal pair | `<id>` and `<id>_silly` | a key colour; drawn from the model's renders; the silly one made by editing the finished normal one, so only the face changes | 512 × 512 each, lined up on each other | 2 |
| banner | `biome_<ZoneId>` | a wide painted scene, edge to edge, no characters | 1020 × 250 (the middle band) | 3 |
| mutation sheet | `<id>_<Look>` and `_silly` | the finished portrait repainted in each of the six looks | 252 px cells | 1 animal (12 pictures) |
| badge plate | `badge_<what>` | an icon; the round plate and any number set by script | 512 × 512 circle | 4 |
| concept | `concept_<id>` | the look of a model before it is built (Meshy's input; see [Models with Meshy](15-models-meshy.md)) | 1024 | 1 |

### What to ask for (the prompt rules)

The prompts live in `art/gui/prompts/ui_art.md`, `art/gui/prompts/mutation_portraits.md` and
`art/store/prompts/store_art.md`. Fill in the lines marked FILL IN (your game's name and one sentence about it,
your shop items' file names) before the first run. Each job's prompt is the prompt file plus one line per picture,
written by the runner from your lists. A good line:

- **Says what the thing is, then exactly what it looks like:** "cash: a thick banded bundle of bright green
  banknotes, a cream paper band round the middle, two notes fanned out on top; the notes are blank green with a
  plain lighter oval in the middle (no symbols)".
- **Names the key colour** the object doesn't use (green things on magenta, pink things on green).
- **Says what not to draw where a model would add it:** "no symbols", "blank page", "no writing".
- **Points at a render** for anything that exists in the game (an animal, a shop item): "draw that same object".
  Codex repaints renders well; from words alone it invents.
- **For a silly twin, names one face:** "cross-eyed with its tongue out", "puffed cheeks". Only the face changes.
- **For a ladder, counts things:** "two lightning bolts", "a vault of cash".

Your game's lists go at the top of `tools/codex_ui_art.py` (`ICONS`, `GLYPHS`, `ITEMS`, `BANNERS`, `ANIMALS`).
Roll Up Animals' lists are left there as worked examples; replace them. A sample of them is in
`references/gui/ui_art.example.json` (`prompts`).

## How to make it

### 0. Once

```bash
codex login                      # Codex uses its own login; there is no key file
python3 -c "import PIL, numpy"   # Pillow and numpy (on a Mac whose Homebrew python3 lacks them, use /usr/bin/python3)
```

Copy `art/gui/prompts/`, `art/gui/tools/` and the tools listed below into your project (the folder's
`new_game.sh` does this). See [Setup and keys](01-setup-and-keys.md).

| File | What it does |
|---|---|
| `tools/codex_ui_art.py` | the job runner for icons, glyphs, items, animal pairs and banners |
| `tools/codex_mutation_portraits.py` | the job runner for mutation sheets (one animal a job) |
| `tools/codex_thumbnails.py` | the job runner for store art ([Store art](13-store-art.md)) |
| `tools/codex_concept.py` | one concept picture for a model ([Models with Meshy](15-models-meshy.md)) |
| `art/gui/tools/process.py` | keys a raw picture to a clean transparent PNG (Codex runs it inside its job) |
| `art/gui/tools/process_mut.py` | cuts a mutation sheet into its twelve pictures |
| `art/gui/tools/render_items.py` | Blender renders of shop items as references (needs `art/world/pieces.py`, `art/kit/studkit.py` and `tools/one_blender.sh`; see [World and maps](17-world-and-maps.md)) |
| `tools/gen_ui_textures.py` | the five textures |
| `tools/contact_sheet.py` | every picture on one sheet, to look at and to show your user |
| `tools/ui_art_pack.py` | packs sheets, uploads, writes `src/shared/UIImages.luau` |
| `tools/badge_art.py` | badge pictures, files only |
| `tools/store_art_pack.py` | store art, files only |

### 1. The five textures (no Codex)

```bash
python3 tools/gen_ui_textures.py   # -> art/gui/out/textures/{stud_tile,shine,glow,halftone,sunburst}.png
```

| Texture | Size | What it is |
|---|---|---|
| `stud_tile` | 128 px, tiles | a 2 × 2 checker of studs, one popped out, the next pressed in (the reference game's designer: "inverted exverted one by one instead of all popped out"); white highlight and black shadow on clear |
| `shine` | 256 px | one soft white bar tilted 20° |
| `glow` | 128 px, 9-slice (corners 48) | a soft white rounded halo |
| `halftone` | 256 px | white dots growing toward the bottom-right corner |
| `sunburst` | 512 px | twelve soft white rays |

White on clear means one image works on every colour family. See `references/gui/textures-preview.png`.

### 2. References for Codex

```bash
python3 tools/codex_ui_art.py refs   # art/gui/refs/animals/<id>_3q.png and _front.png from art/animals/<id>/out/
```

Put your style pictures in `art/gui/refs/style/`, your shop items' renders in `art/gui/refs/items/`
(`render_items.py` makes them), and two banner style pictures in `art/gui/refs/banners/` (`style_banner_*.png`; the
prompt copies their finish, never their places).

### 3. Run the jobs

```bash
python3 tools/codex_ui_art.py list                          # what is done and what is left, by tier
python3 tools/codex_ui_art.py run --tier 1                  # the HUD's pictures first
python3 tools/codex_ui_art.py run --max-jobs 5              # then the rest, a few at a time
python3 tools/codex_ui_art.py run --only icon_cash,icon_shop
python3 tools/codex_ui_art.py add <id> "<silly face>"       # a portrait for an animal built later, then run --only <id>
```

How a job runs (`run_job` in `tools/codex_ui_art.py`):

```bash
codex exec --skip-git-repo-check --sandbox workspace-write -C art/gui \
  -c 'plugins."computer-use@openai-bundled".enabled=false' \
  -c 'plugins."unified-computer-use@openai-bundled".enabled=false' \
  -c 'plugins."browser@openai-bundled".enabled=false' \
  -o art/gui/review/codex_<n>_last.txt \
  -i art/gui/refs/style/<a>.png -i art/gui/refs/animals/<id>_3q.png ...   # up to 8 pictures
  -                                                                        # the prompt on stdin
```

| Setting | Value | Why |
|---|---|---|
| Sandbox | `workspace-write` in `art/gui` | Codex can save and process files only there |
| Plugins | computer use, unified computer use, browser: off | nothing takes over the screen |
| Pictures attached | at most 8 (style first, then each item's refs) | more confuses it and slows it |
| Time limit | 2,700 s (45 min) | a stuck job is cut off and logged, never resent |
| A job | 4 icons, glyphs or items; 3 banners; 2 animal pairs; one kind and tier | about the most one job finishes well |
| Done | a picture is done when its finished file exists in `art/gui/out/` | a rerun skips it |
| Stop | a file `art/gui/review/STOP` stops the run before its next job | |
| Log | `art/gui/review/codex_<n>.log`; every line also in `art/gui/review/STATUS.txt` | |
| Dry jobs | after one empty job it waits 30 s; after two in a row it stops with exit code 3 | the usage limit |

Mutation sheets run the same way, one animal a job, waiting for 15% free memory and 2 GB of disk first:

```bash
python3 tools/codex_mutation_portraits.py refs        # art/gui/refs/animals_mut/<id>/
python3 tools/codex_mutation_portraits.py run
# exit 3: out of usage (STATUS.txt says when it comes back); exit 4: two animals in a row not delivered
```

Look at each `art/gui/review/mut/<id>.png` and add the good ones' ids to `art/gui/review/mut/CHECKED.txt`; only
checked ones are packed.

### 4. Processing (Codex does it inside the job)

The prompt tells Codex to finish each picture itself, from `art/gui/`:

```bash
python3 tools/process.py icon   raw/icons/x.png  out/icons/x.png            # key out, trim, centre, 4% margin, 512
python3 tools/process.py pair   raw/animals/x.png raw/animals/x_silly.png out/animals/x   # both keyed, the silly one laid exactly over the normal one
python3 tools/process.py glyph  raw/glyphs/x.png out/glyphs/x.png           # white on black -> white on clear, 256
python3 tools/process.py banner raw/biomes/x.png out/biomes/x.png           # the middle band, 1020 x 250
python3 tools/process.py check  out/icons/x.png                             # prints what is wrong, or "ok"
```

The key colour is read from the corners, removed with a soft edge, its spill taken out of edge pixels, stray specks
dropped. A banner that loses what matters in the middle crop (the Volcano lost its crater) is re-cropped lower from
the same raw: no new job.

### 5. Look, and the second try

```bash
python3 tools/contact_sheet.py   # -> docs/shots/pictures/contact_icons.png, contact_glyphs.png, contact_portraits.png ...
```

Each sheet is on the game's warm grey `#66615D` with names under each picture. Look at every picture at the size it
is shown (a glyph at 44 px, a portrait at 101 px) and ask: does it read at a glance, is it the right thing, is there
any writing in it, is the outline clean?

A picture that came back wrong gets **one** more try:

```bash
mv art/gui/raw/glyphs/glyph_daily.png art/gui/raw/glyphs/glyph_daily.try1.png
rm art/gui/out/glyphs/glyph_daily.png
python3 tools/codex_ui_art.py run --only glyph_daily   # add one sentence to its line saying what to change
```

After the second try, keep the better of the two, or change the design and say so; never a third job for the same
picture.

### 6. Pack, upload, and where the ids go

```bash
python3 tools/ui_art_pack.py pack     # art/gui/out/** -> art/gui/sheets/*.png + sheets.json; nothing uploaded
python3 tools/ui_art_pack.py upload   # pack, upload what changed as Decals, read the image ids in Studio, write the luau
python3 tools/ui_art_pack.py check    # exit 1 if UIImages.luau is out of date
```

| Sheet | What | Cell |
|---|---|---|
| `hud` | the HUD's icons, the windows' corner icons, the Settings tabs, the top-bar glyphs (tier 1); preloaded first | 200 px |
| `items` | the shop's tiles | 200 px |
| `icons_N` | every other icon | 200 px |
| `animals_N`, `silly_N` | portraits (`portrait_<Species>`) and silly ones (`silly_<Species>`) | 252 px |
| `biomes_N` | banners, four to a sheet, one under the other | 1020 × 250 |
| `mut_<Species>_<Look>` | one mutation look, normal and silly side by side; never preloaded | 512 × 256 |
| singles | the five textures (a tile or 9-slice must be a whole image) | |

Sheets are at most 1024 px a side (Roblox's limit). Badges and store art are never packed or uploaded here.

**A Decal id is not an image id.** Open Cloud uploads each sheet as a Decal and returns the Decal's id; the picture
inside it has its own image id. `ui_art_pack.py` reads each new Decal's image id in Studio
(`InsertService:LoadAsset(decalId)` then the Decal's `Texture`), 30 at a time, through `tools/studio_mcp.py`, while
holding `tools/studio_lock.sh` ([Studio and sync](02-studio-and-sync.md)). It keeps both in `config/ui_art.json`, a
cache keyed by file: `{ "hud.png": { "sha": "<sha1 of the packed file>", "decal": 0, "image": 0 } }`. Only files
whose sha changed are uploaded again. Never edit the cache by hand; a 401 or 403 stops the run and names the missing
scope ([Uploads with Open Cloud](03-uploads-open-cloud.md)).

It then writes `src/shared/UIImages.luau` whole, from the cache and `sheets.json`. Never edit that file. The kit
reads every picture through it:

```lua
local UIImages = require(Shared.UIImages)
UIImages.has("icon_cash")                         -- true once drawn and uploaded
local image, offset, size = UIImages.get("portrait_Chick") -- sheet id, ImageRectOffset, ImageRectSize
UIImages.set(imageLabel, "icon_cash")             -- sets Image and the rect in one call
UIKit.icon(parent, "icon_cash", UDim2.fromScale(1, 1))      -- what windows normally use
Kit.img("prod_cash_3", "icon_cash")               -- a picture, or a fallback until it exists
```

Then sync it into Studio and save the place: `python3 tools/studio_sync.py src/shared/UIImages.luau`
([Studio and sync](02-studio-and-sync.md)). The starter's `UIImages.luau` is empty until your first upload, and the
kit draws plain surfaces until then.

### Costs and usage

Codex runs on your user's ChatGPT plan, so a job costs usage, not money. Roll Up Animals' numbers:

| What | Time | Usage |
|---|---|---|
| a job of 4 icons | 150 to 180 s | |
| a job of 2 animal pairs | about 190 s | |
| one concept picture | 65 to 77 s | |
| a mutation sheet (one animal, 12 pictures) | a few minutes | roughly 1.5% to 2% of the 5-hour window each |
| step 17: 113 jobs (24 HUD pictures, 22 shop tiles, 57 portrait pairs, 336 mutation pictures, 18 badges, 5 thumbnails and the icon) | | the first run (56 jobs) took the 5-hour window from 3% to 100% and the week's from 1% to 15%; the other 57 took the 5-hour window from 0% to 90% |

Plan for it: run the HUD's pictures first (tier 1), mutation sheets last, and start picture work early alongside
other work so a usage stop comes back sooner. The reference game's designer, on this: "if you haven't started making
the codex images you should start that session now so that if you run out of usage it will be back earlier".

## References

In `references/gui/` (see its `README.md`):

- `icons-sheet.png`, `glyphs-sheet.png`: Roll Up Animals' icons and top-bar glyphs on the warm grey.
- `portraits-sheet.jpg`: animal portraits, block-built and Meshy, normal and silly.
- `mutations-sheet-crop.jpg`: mutation portraits, six looks a row (the names in this sheet overlap; that is the
  contact sheet tool's labels, not the art).
- `badges-sheet.png`: badge plates with numbers set by script.
- `banner-zone-example.jpg`: one index banner at 1020 × 250.
- `textures-preview.png`: the five script-drawn textures.
- `ui_art.example.json`: the shape of the upload cache, and sample prompt lines.

## Before calling it done

- [ ] The list was written before the batch, and its job count is in the progress log.
- [ ] Every picture was looked at on a contact sheet at its real size; none has writing, digits or studs in it.
- [ ] No picture had more than two tries; every raw is kept.
- [ ] No job was resent after a failure or a timeout.
- [ ] `python3 tools/ui_art_pack.py check` passes; `UIImages.luau` is synced and matches.
- [ ] In a playtest, every picture shows in its place, nothing is a grey box, nothing loads after it is shown.
- [ ] Badges and store art are files only, waiting for your user's yes.
- [ ] No other game's ids anywhere; `config/ui_art.json` was written only by the tool.

## Mistakes that already happened

| What went wrong | Why | The fix |
|---|---|---|
| The pointing hand (the tutorial's pointer) read as a rude gesture | the line only said "a pointing hand" | second try: "the INDEX finger, at the thumb's side"; both tries kept |
| The Daily circle's glyph (a ball with a bow) read as a face at 44 px | two round shapes inside a circle look like eyes at that size | second try: a gift box with a ball popping out; always judge a glyph at its real size |
| The 9th mutation job was refused after 5 s and the run stopped | the 5-hour usage window was full (3% to 100% in one run) | the runner stops after two empty jobs; the rest ran when the window reopened |
| The mutation runner first stopped after three empty jobs | a looser limit than the rule | two empty jobs in a row now stop every runner |
| One mutation sheet's silly row drew two looks bigger than the rest | Codex resized inside the sheet | a second try for that animal only; the first try's raws kept in a `try1_<id>` folder |
| The Volcano's banner lost its crater | the middle-band crop cut it | re-cropped lower from the same raw, no new job |
| Studs drawn on icons made them read as a toy brand | the renders Codex copied are studded | every prompt says leave the studs out; the kit adds studs to surfaces only |
| Two image jobs at once crashed the 8 GB Mac | memory | one Codex job at a time, waiting on `pgrep -f "codex exec"`; mutation jobs also wait for free memory |
| Four rare creatures had blank portrait slots for a while | they were built after the picture batch | `codex_ui_art.py add <id> "<silly face>"` queues a late one with its refs; the kit shows a blank slot until it exists |
