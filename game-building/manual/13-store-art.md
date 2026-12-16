# 13. Store art: the icon and thumbnails

The pictures people see before they play: the game icon (a square on every list) and the thumbnails (the wide
pictures on the game's page and on Home). This chapter says what makes people click and then really play, the plain
"game style" to draw them in, the prompts, the sizes and crops, how to review them, and how to test them once live.
Read it near the end of a build, when the game has its real look to show (step 19 of the guide, "Release"), and
again whenever your user asks for new thumbnails. The pictures are drawn by the Codex CLI like every other picture
([Pictures with Codex](12-pictures-with-codex.md)).

## Rules (always)

1. **Nothing goes live without your user's yes,** every time: no upload, no switching a thumbnail on, no icon
   change, no test started. The tools here make files only. Thumbnails and icons going live are on the list of
   things that are always asked ([Working rules](21-working-rules.md)).
2. **Show the real game.** Every model in a picture is the game's own, at its real relative size, doing something
   the first minutes deliver. Roblox ranks on plays after the click, not on clicks, and a picture that promises what
   the game doesn't show is punished. One developer's ad test: the icon got 852 clicks and 2 plays; honest art of
   the game got 466 clicks and 37 plays.
3. **Codex draws no words or digits.** Words are set by `tools/store_art_pack.py` in the game's font, and every
   number is read from `config/economy.json` (an odds "1 IN 17" from the mutation's chance, a pay from the wheel's
   list), never typed in.
4. **Original work only.** A reference thumbnail from your user gives the layout and the manner, never its
   creatures, items, words or numbers. Never put another game's picture in your project; describe it in words.
5. **Your user's references beat the default style.** If your user sends thumbnails they like, match how those are
   made (rule 4 still holds).
6. **Two tries at most** for each picture; keep both raws.
7. **Store art is never packed into the interface's sheets** and never uploaded by `tools/ui_art_pack.py`.

## The look (default, a reference overrides it)

### Why "game style"

Unbox An Animal's first thumbnails were posters: dramatic light, glow, a crate bursting open, painted detail. They
drew about 2% of the people who saw them (its designer: "they are getting like 2% ctr it needs to be better"). The
designer then sent six thumbnails of other games in a plain "this is the game" look and asked for the same. That
style became the default for Roll Up Animals. Whether it beats the posters is not proven; only a test says (below).

What the research says (a vendor's count of 905 chart thumbnails, so patterns, not proof):

- 57% have no words besides a logo; when there are words, the median is two.
- 72% show a character or creature; the default Roblox avatar as "this is you" is on 25% (34% of Up-and-Coming).
- 66% are posed 3D renders; bright and colourful wins outside horror; blue and orange lead.
- New hits rarely lead with the logo. 88% of chart games keep two or more thumbnails.

### The eight points of the game style

1. **It looks like the game itself, shown plainly,** not a movie poster: flat even daylight, flat colours, hard
   simple shapes. No glow, light rays, sparkles, lens blur, depth of field or dramatic lighting.
2. **A plain background:** one smooth blue sky, lighter at the horizon, at most three small flat clouds; one flat
   ground (a bright stud lawn, or a side-on row of square ground blocks).
3. **Few things, far apart,** two to five objects with empty sky between them, each read at a glance.
4. **A diagram of one action, left to right:** who (the player), what he does, what he gets. Mostly side-on, camera
   level.
5. **The models are the game's own,** and the player is Roblox's real default avatar (below).
6. **A thin white outline round each object** and a soft grey oval shadow under it. Nothing more.
7. **Drawn marks only where the brief asks:** a fat red curved arrow with a dark outline, a red tilted `!!`, a thick
   plain arc for a path, a solid black silhouette for a secret.
8. **No letters or numbers in the drawing.** Each brief names one corner that stays empty sky; the script writes the
   words there.

A rainbow is one smooth blended gradient, never stripes.

### The player in every picture

Roblox's real "bacon hair" avatar as the engine renders it, not a redrawn cartoon: a plain smooth pure white cylinder
head with no nose, ears or modelled mouth; a flat black printed stock face (**A**, the smug grin, or **D**, the plain
smile); orange-brown wavy hair over the forehead; the blocky body with **white mitten hands, no fingers**; a black
jacket over a bright blue shirt, dark trousers, white shoes; a thick white sticker outline. He is "you". Render
`art/store/refs/player_roblox.png` from Roblox's real default avatar in Studio; never attach a cartoon version.

### Words on a thumbnail

The name of the thing and one true number, in a top corner, in heavy capitals: white, green `#58F060` or a smooth
rainbow, with a black outline. Three lines at most. Every thumbnail is made twice, with and without words, so words
against none is a fair test. The title already sits under every card, so don't repeat it; the words add what the
title can't (a rarity, the odds, the pay).

Roll Up Animals' five, as examples of five different reasons to click:

| Id | The picture | Words (numbers from the config) |
|---|---|---|
| `t1_cluck_chase` | the player running on top of the ball of animals, the giant rooster chasing with `!!` | ROLL UP ANIMALS / ALPHA EVERY 3 MIN |
| `t2_bigger_ball` | four ground blocks rising like stairs, a bigger ball on each | BIGGER & BIGGER / 6 BALL SIZES |
| `t3_golden_pop` | the player, an arrow, a Golden Cow out of the popped ball | GOLDEN COW / 1 IN 17 |
| `t4_wheel_train` | the player on the hamster wheel, an arrow, a far bigger ball | TRAIN & ROLL / +25M A LAP |
| `t5_rare_stampede` | the rare fox among a stampeding herd | AURORA FOX / STAMPEDE x2 CASH |

See `references/gui/store-thumbnail-chase-words.jpg`, `store-thumbnail-chase-plain.jpg`,
`store-thumbnail-golden-words.jpg`, `store-thumbnails-sheet-light.png`, `store-thumbnails-sheet-dark.png` and
`store-icon.png`.

### Sizes and safe areas

| What | Drawn at | Shipped at | Safe area |
|---|---|---|---|
| Thumbnail | 1536 × 1024 (Codex's landscape size) | 1920 × 1080 JPEG, quality 90, under 3 MB (Roblox stretches anything not 16:9) | cropped to 16:9 by taking 70 px off the top and 90 off the bottom of the drawing (top offset = (h - th) × 70 / 160); keep everything that matters out of the top 80 and bottom 180 px of the drawing, and out of the bottom-left corner, where the player count sits |
| Icon | 1024 × 1024 | 512 × 512 PNG | full-bleed; one big subject filling most of the square; read at about 150 px |

Roblox allows up to 10 thumbnails on a game's page.

## How to make it

### 1. References (files in `art/store/refs/`, all your own)

| File | What |
|---|---|
| `style_game.png` | your user's reference thumbnails on one sheet (style only). Leave it out if there are none: the prompt describes the style in words |
| `player_roblox.png` | Roblox's real default avatar, front and three-quarter, faces A and D |
| `game.png` | a real screenshot of the core action. Off Cliffs gave Codex four Studio screenshots of its world as backgrounds and reference, so the art's world is the game's |
| one sheet per group of models | e.g. `herd.png`, `alphas.png`, `rares.png`, `balls_wheels.png`: renders of your own models |

Name them in `REF_FILES` at the top of `tools/codex_thumbnails.py`. A missing file is skipped.

### 2. Briefs

Fill in the FILL IN parts of `art/store/prompts/store_art.md`: the working title, the game in four or five plain
sentences a child would follow, one line per reference saying what it shows, and anything the game must keep clear
of. Then write `ITEMS` in `tools/codex_thumbnails.py`: one `(id, brief)` per picture, plus `("icon", ...)`. A brief
says, in order: the idea in capitals, the ground and sky, what is left, middle and right (each model named by its
reference sheet), the player's face (A or D), the marks, and **the empty corner**. Write five to ten, each a
different reason to click (a chase, growth, a lucky prize, training, a rare one, a mystery); thumbnails that look
alike teach a test nothing. Off Cliffs gave each picture two colours that fight, a different pair each, and one
card a warm golden-hour sky so it stood apart on a page of blue cards; a first-person idea ("your toes on the edge")
puts the viewer inside the moment.

### 3. Draw

```bash
python3 tools/codex_thumbnails.py list
python3 tools/codex_thumbnails.py run                       # two items a job, one Codex job at a time
python3 tools/codex_thumbnails.py run --only t3_golden_pop,icon
```

Codex saves `art/store/raw/<id>.png` and the exact prompt it used as `raw/<id>.prompt.txt`. Logs in
`art/store/log/`. Each job has a 3,300 s limit; two jobs in a row that deliver nothing stop the run with exit code 3
(the usage limit).

### 4. Crop and set the words

Write `WORDS` in `tools/store_art_pack.py`, one entry per thumbnail id: `(corner "tl" or "tr", widest share of the
picture, [(words, "white" | "green" | "rainbow"), ...])`, each number computed from `config/economy.json`:

```python
"t3_golden_pop": ("tl", 0.42, [("GOLDEN COW", "white"), (golden_one_in(), "rainbow")]),
```

```bash
python3 tools/store_art_pack.py
```

It writes:

- `art/store/thumbnails/<id>.jpg` (1920 × 1080, no words) and `<id>__words.jpg`;
- `art/store/icons/icon.png` (512);
- `art/store/sheet_dark.png` (on `#191B1F`) and `sheet_light.png` (on `#F2F4F5`): every worded thumbnail at 220 ×
  124, the size a Home card is really seen.

Words start 70 px down and 60 px in from the corner, at up to 140 px, shrinking until they fit the share, with a
black outline of a ninth of their size (at least 6 px).

Two fixes Unbox An Animal's packer needed, worth adding if they happen to you: a per-picture top offset when the
usual crop cuts a head or feet (`TOP`), and a mirror (`Image.transpose(Image.FLIP_LEFT_RIGHT)`) when the player
lands in the bottom-left under the player count (`FLIP`). Never mirror a picture with an arrow or a left-to-right
order in it.

### 5. Review

Look at each one at card size on both sheets, and the icon at 150 px. Ask:

- Can a child tell what you do in the game from it in one second?
- Is it the plain style, not a poster? Is it crowded?
- Is there any letter or number in the drawing? Is the empty corner really empty?
- Is the player the real default avatar, with one of the two stock faces and mitten hands?
- Is every model the game's own, at its real size, doing what the game does?
- Does anything that matters sit in the bottom-left, the bottom strip or the top strip?
- Is every number on it true in the config today?

Give a picture that fails one more try: move `raw/<id>.png` and its prompt to `raw/<id>.try1.png` and
`raw/<id>.try1.prompt.txt`, add one sentence to its brief saying what to change, and `run --only <id>`. Show your
user both sheets and the icon, then ask.

### 6. Going live (only with your user's yes)

Your user uploads the chosen files on the game's page in the Creator Dashboard, or tells the session how. This
folder has no tool that uploads or switches on store art. Then, to test:

- **Thumbnail Personalization:** switch on 2 to 5 thumbnails. Roblox shows each to a random set of players, then
  gives more impressions to whichever earns the best qualified play-through rate (people who see it and then really
  play). Roblox reports about +8.5% on average.
- **Leave a test 7 days.** Don't restart it inside that. Always leave the best current one in when adding new ones
  (a new test no longer splits traffic evenly). Don't judge on the first day: a few hundred impressions swing
  wildly.
- **Rank by plays, not clicks.** Many clicks and few plays means the picture promises something the first minute
  doesn't deliver: drop it, or fix the first minute.
- Rough yardsticks from developers' posts, not Roblox: ad click rates of 1% to 3%; Home qualified play-through of
  about 2% typical and about 3.6% for top games. Use them only to tell "normal" from "something is wrong".
- **Refresh with every update:** a new creature or event gets its own thumbnail.
- **Rounds, after the first test** (Off Cliffs): start with five different ideas; keep the winner and replace the two
  weakest with untried ones; try changes to an idea only once it has won, one change at a time.
- **Roblox doesn't test icons.** Make about five, start with the one that reads best at 75 px, swap it after a few
  weeks and compare plays a day before and after (Off Cliffs, Fight for Animals). Fight for Animals' crew of five
  avatars became specks at 75 px.

### 7. Videos: the page video and short clips

**Shoot it, don't screen-capture a busy desktop.** Off Cliffs' short (1080 × 1920, 60 frames a second) was one
real-time take:

1. A Studio-only film mode, switched on by a Workspace switch, hides every ScreenGui and CoreGui, the pointer, name
   tags, signs and prompts, sets the cameras, and puts everything back when it ends.
2. Studio in front (behind another window it draws 15 frames a second), the test save noted first.
3. `ffmpeg -f avfoundation -framerate 60 -capture_cursor 0 -i "Capture screen 0:none"` with a hardware H.264
   encoder at a high bitrate, then the take.
4. A tall frame from a wide screen: roll the camera 90 degrees with the field of view to match, then turn it back
   in the cut (`transpose`).
5. The game draws about 59.8 frames a second and the recorder takes 60, so drop every frame that is the same as the
   one before while everything else moves.
6. Put the test save back and stop Play: playtests use the live save.

A stills tool that freezes the film at chosen seconds checks every camera without recording. The fall was timed to
the reference by its length, never sped up or slowed down. The sound is only the game's own, mixed quiet (about
-26 LUFS, no music) so a trend's sound sits on top. A reference clip is downloaded once to measure, then never kept
or posted again.

**The video on the game's page** (Fight for Animals' plan, from its research; check Roblox's current limits first):
16:9 up to 1920 × 1080, about 30 s, a few uploads a month, under 100 MB, put up through Creator Hub on the user's
yes. Step the effects one sixtieth of a second at a time and capture each frame, so nothing lags. The biggest hit
lands on the music's biggest beat in the first 3 s, every cut sits on a beat, then the rarest reveal, then the name.
Only the game's own made sounds: a licensed library song is licensed for use inside experiences, not in a video.
About -13 LUFS, true peak -0.3 dB. Hits staged with numbers set by hand are said to be staged.

## References

In `references/gui/` (see its `README.md`):

- `store-thumbnail-chase-words.jpg` and `store-thumbnail-chase-plain.jpg`: one picture with and without words.
- `store-thumbnail-golden-words.jpg`: a lucky-prize thumbnail with its odds from the config.
- `store-thumbnails-sheet-light.png`, `store-thumbnails-sheet-dark.png`: five thumbnails at card size.
- `store-icon.png`: the 512 icon.

## Before calling it done

- [ ] Five to ten thumbnails, each a different reason to click, plus the icon.
- [ ] Every one in the plain game style (or your user's references), with the game's own models at their real sizes.
- [ ] No letter or digit drawn by Codex; every word set by script and every number read from the config.
- [ ] The player is the real default avatar in every picture.
- [ ] Nothing that matters in the bottom-left, the top 80 or the bottom 180 px of the drawing.
- [ ] Looked at on the dark and light sheets at card size, and the icon at 150 px and 75 px.
- [ ] Two tries at most each; raws and prompts kept.
- [ ] Nothing uploaded or switched on; your user has the files and the question.

## Mistakes that already happened

| What went wrong | Why | The fix |
|---|---|---|
| Unbox's poster-style thumbnails drew about 2% of viewers | dramatic, busy pictures that didn't show the game plainly | the plain game style above |
| "the character is wrong" | the runner attached the old cartoon `player.png` although the prompt named the real avatar's sheet | attach only `player_roblox.png`, rendered from Roblox's real default avatar |
| "the rainbow texture looks off" | Codex painted the Rainbow animal in stripes, a colour per brick | the prompt says one smooth blended gradient, as the game's own Rainbow look is |
| The toy bricks in one picture read as a real toy brand | Codex drew round knobs | flat square studs, as the game's own |
| A creature's swirls read as question marks | swirls with a dot under them | redrawn without dots; read every shape at card size |
| The flat-cartoon try made the player blond | the style overrode the avatar sheet | the avatar's hair named in words in every brief |
| The crop cut off the player's head, and in another the feet | the subject sat too high or too low in the 1536 × 1024 drawing | a per-picture top offset; keep the safe area in every brief |
| A small subject sat under the player-count label | the drawing put it bottom-left | mirrored by the packer, or redrawn with the subject elsewhere |
| A rival's angry face was drawn, not a stock Roblox face | the brief didn't name the face | name face A or D in every brief |
