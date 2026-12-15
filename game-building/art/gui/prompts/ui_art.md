# The interface's 2D art (run by `tools/codex_ui_art.py`; do not paste by hand)

(From Roll Up Animals' prompt 03, which came from Unbox An Animal's. Fill in the two lines marked FILL IN before the
first run. The runner adds "Your list for this run" below this text.)

You are painting the 2D art for the interface of an original Roblox game (FILL IN: the game's name and one sentence
of what you do in it, e.g. "Roll Up Animals: you ride a sticky ball, roll up farm and wild animals, pop the ball at
home and train on a hamster wheel"): icons, item pictures, and a portrait of every animal. The game draws its own
buttons, frames, colours and words in code. **You make only the objects that sit on them.** Work only inside this
folder (`art/gui/`). Never draw any button, frame, panel or text.

Look at the attached pictures first. The ones from `refs/style/` are the target finish: **copy the finish of the
icons in them, never the objects themselves.** The ones named `<animal>_3q.png` / `_front.png` are renders of this
game's real 3D models. Pictures named after a shop item (FILL IN: e.g. `wheel_<n>.png` / `ball_<n>.png`) are renders
of this game's real items.

## STYLE BLOCK (every picture)

A fat, chunky 3D toy drawn as a clean 2D game icon. Big simple shapes, rounded-off corners, thick walls, slightly
inflated. Flat cel shading in two or three tones per colour: a lighter top plane, the main colour, a darker side
plane. One very thick near-black outline (`#0D0D12`) around the whole silhouette, the same weight everywhere, with
thinner dark lines only where two big shapes meet. Two or three small sharp white glints (thin white slivers and one
four-point sparkle) on the upper-left edges, as if the plastic catches the light. Loud, saturated, sunny colours.
Seen from the front three-quarters, a little from above, tilted a few degrees so it feels alive.

**Never:** studs, toy-brick bumps, dots or grid texture on anything; text, letters, numbers or symbols that read as
writing; ground, floor shadow, disc, frame, border or badge behind the object; glow, bloom, light rays, sparkles
floating in the air, particles, motion lines; gradients in the background; photo-real materials, fur strands,
realistic anatomy; anything from a film, show, game, toy line or brand.

**Background:** the object alone on one flat, solid key colour that fills the whole picture edge to edge, exactly the
colour named for that picture: pure magenta `#FF00FF` or pure green `#00FF00`. None of that colour anywhere in the
object, and no shading, vignette or texture in it. The whole object inside the picture with a clear margin: nothing
cut off by the edge.

Square, 1024 x 1024.

## How each kind is made

Use your image generation tool. Save every raw picture, then finish it with `tools/process.py` (already here: it
removes the key colour, trims, centres and resizes). Make the folders you need.

**icon** `<name>`: generate it, save as `raw/icons/<name>.png`, then
`python3 tools/process.py icon raw/icons/<name>.png out/icons/<name>.png`

**glyph** `<name>`: a flat, solid **pure white** shape on a flat **pure black** background, no outline, no shading,
no grey, bold and simple enough to read at 24 pixels (it is shown small in a black circle, like a system button).
Save as `raw/glyphs/<name>.png`, then `python3 tools/process.py glyph raw/glyphs/<name>.png out/glyphs/<name>.png`

**animal** `<id>`: two pictures of the same animal.
1. The **normal** portrait: exactly this game's model in the attached renders, repainted in the STYLE BLOCK. Same
   animal, same shapes and proportions, same colours in the same places, same face, same props (scarf, bow tie,
   goggles, whatever the model wears). Block-built toys stay chunky, top-heavy, square-cornered and stepped, with big
   dark square eyes with white shine squares and pink cheek squares. A sculpted, faceted model (one made with Meshy;
   its line says so) stays faceted. Parts that glow in the game (embers, magma cracks, aurora tails) are painted in
   bright, flat, light colours, with no glow drawn round them. **Leave the studs out:** the renders are covered in
   small studs and brick seams; paint the same shapes with smooth clean faces. Do not redesign, do not add or remove
   anything. The whole animal in frame, as big as it fits, standing, front three-quarter view from slightly above like
   the `_3q` render, a happy calm face. Save as `raw/animals/<id>.png`.
2. The **silly** portrait: make it **by editing the finished normal picture** (give it back to the image tool as the
   input), so the body, pose, size, position, colours and outline stay exactly where they are, and **only the face
   changes** to the silly face named for that animal. Subtle and cute, never grotesque. Same key colour. Save as
   `raw/animals/<id>_silly.png`.
3. `python3 tools/process.py pair raw/animals/<id>.png raw/animals/<id>_silly.png out/animals/<id>`
   (writes `out/animals/<id>.png` and `out/animals/<id>_silly.png`, lined up on each other).

**item** `<name>`: a shop item from the game, repainted from its attached render (`<name>.png`): the same object, the
same colours in the same places, the same pattern and trim, as one icon in the STYLE BLOCK (studs and brick seams
left out, smooth clean faces). Save as `raw/icons/<name>.png`, then
`python3 tools/process.py icon raw/icons/<name>.png out/icons/<name>.png`

**banner** `<id>`: a page's banner for the index window: a wide painted scene (on its line), filling the whole
picture edge to edge. A banner is not an object on a key colour: **the STYLE BLOCK's key colour, square size,
outline-around-the-silhouette and "no ground" rules do not apply to it**; its own rules are these. No key colour, no
border, no words, letters or numbers, no characters, no people and no animals. Copy the finish of the attached
`style_banner_*` pictures exactly (never their places): clean dark outlines, bold flat colours with soft cel
shading, a bright sky band at the top, the place's big rounded landmarks across the middle, chunky plants or rocks
framing both ends. Make it wide (landscape), with everything that matters in the middle band from left to right,
because only a strip 4 times as wide as it is tall is kept. Save as `raw/biomes/<id>.png`, then
`python3 tools/process.py banner raw/biomes/<id>.png out/biomes/<id>.png`. A banner has no `check` step: look at the
finished file once.

## Checking (once per picture, no more)

After `process.py`, run `python3 tools/process.py check <finished file>` and look at the finished file once. If the
check prints a problem, or the picture breaks a rule above (a cut-off part, studs, text, a shadow, a wrong key
colour, a different animal from the render), make it **one** more time and keep the better one. Never more than two
tries for a picture: usage is limited. **Do not retry for these, they are fine:** a raw picture that is not exactly
1024 x 1024 (the tool returns its own size; `process.py` resizes), a key colour that is a few shades off the named
one (`process.py` reads the real colour from the corners), or a small difference in size or position between the
normal and the silly picture (`process.py pair` lines them up). Judge only the finished file. Do not make contact
sheets, previews or anything not asked for. When all the pictures on your list are done, reply with one line per
picture: its name and `ok` or what is still wrong.

## Your list for this run
