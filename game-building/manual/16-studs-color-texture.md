# 16. Studs, colour and texture: the one toy line

What makes a screenshot of Roll Up Animals look like one box of toys: small studs on everything, a few bright flat
colours from a palette grid, a matte finish, and big friendly eyes that blink. This chapter is the rules and the
method both model routes share: where studs come from (never modelled), how colours are laid with the palette-grid
method in our own scripts, how bright and how saturated, what the eyes must be, and how a mutation look gets its own
colours. Building the models themselves is [14-models-block.md](14-models-block.md) and
[15-models-meshy.md](15-models-meshy.md); the world's pieces are [17-world-and-maps.md](17-world-and-maps.md); the
interface's surfaces are [10-gui-and-hud.md](10-gui-and-hud.md).

**The one toy line.** Everything in the game, the animals, the ball, the wheel, the walls, the shops and the
interface, looks like it came out of the same box: chunky, saturated, sunny and matte, and covered in small studs.
Shapes are simple and a little top-heavy; colours are few, flat and loud, with a lighter belly or face; dark parts are
coloured darks, never dead black; nothing is see-through, and nothing is glossy or metallic except a mutation look that is meant to be (Golden); detail lives in the shape and the
studs, not in painted shading. Put any render beside the references in `references/models/` and
`references/world/`: if it does not look like the same toy line, fix it before rigging or placing it.

## Rules (always)

1. **Studs are never modelled.** No stud geometry on any model or piece. They come from the stud tile: baked into an
   animal's texture (colour times the tile, plus a normal map), or drawn by the public stud tile through a
   MaterialVariant on a world piece. One stud tile for the whole game.
2. **The only shared Roblox asset is the public stud tile:** colour `rbxassetid://10509831729`, normal map
   `rbxassetid://10509831753`. Everything else is uploaded as the game's own ([03](03-uploads-open-cloud.md)).
3. **Colour comes from a palette grid**, baked with the studs into the one final texture. Never hand painting, never
   Meshy's own shaded painting.
4. **One UV set reaches Roblox.** The palette's UV map lives only in the `.blend` and is removed before export.
5. **Matte by default.** A plain animal's SurfaceAppearance carries only its colour map and normal map (roughness
   0.55 in the bake), no Neon, no gloss. Only a mutation look may shine, and only through its own maps: every look
   has a roughness map, and Golden and Galaxy a metalness map, each at half the colour map's size. Never Neon or a
   light on an animal or a look.
6. **Every eye blinks.** Block eyes have a sliding lid; modelled eyes have two hinged lids.
7. **A mutation look is its own model with its own palette,** never a palette swap: swapping a palette alone is a
   tint ([14](14-models-block.md)).
8. **Bright under the game's sky.** A colour is judged on the render sheet and in Studio under the game's lighting
   ([18](18-lighting-and-sky.md)), not on the swatch.

## The look (default, a reference overrides it)

### Studs

| Where | How | Size |
|---|---|---|
| A block animal | baked: the stud tile multiplied into the palette colour, plus its normal map at `RELIEF` 2.0 | one stud per brick face (a quarter of a stud); a giant `studs=2`, two along a brick's edge |
| A Meshy animal | baked over the curves at `studs_tall` studs across its height | 0.25 x stands / studs_tall in the game: about 0.33 on a 12-stud giant, about 0.25 on a 3 to 8-stud rare one |
| A mutation look | baked again with the look's colours (`mutate.py`) | as its animal |
| A world piece | the kit's MaterialVariants (`GAME_Studs`, `GAME_Studs2`, `GAME_Studs4`; metal versions too) on the public stud tile, picked by a tag at the end of the mesh's name (S1, S2, S4, M1, M2, M4) | one, a half or a quarter of a stud across (`StudsPerTile` 1, 0.5, 0.25) |
| Flat ground | plain Parts with the stud material | the same |
| The interface | a faint 128-pixel stud tile drawn by script (`tools/gen_ui_textures.py`), laid over panels and buttons | [10](10-gui-and-hud.md) |

World pieces and their studs belong to [17-world-and-maps.md](17-world-and-maps.md) (it owns `art/kit/` and
`art/world/`). The animal builders read the tile from `art/kit/tex/stud_color.png` and `stud_normal.png` (420 x 420,
the quarter-stud tile): one square stud with a soft bevel on a flat ground; see
`references/models/stud-tile-color.png` and `stud-tile-normal.png`.

### Colour

- **Few colours.** Two to four main colours on a herd animal, three or four on a giant or a Meshy animal, plus the
  shared face colours. A lighter belly, chest or face panel is almost always one of them.
- **The shared face colours** on every block animal: eye `#0E1222` (a deep navy, not black), shine `#FFFFFF`, cheeks
  `#FF9DB8`.
- **Bright and saturated.** As built on the Farm: main body colours at brightness (HSV value) 0.85 to 1.0; accents
  (beaks, collars, bandanas, gold) at saturation 0.7 to 0.92 and value 0.85 to 1.0; whites are warm (`#FFF9EE`,
  `#FBFAF5`) with a darker shade for the gradient. A dark animal (a navy penguin, a plum bat) keeps a darker body but
  gets bright accents and the lighter belly.
- **Coloured darks.** Dark parts are navy, plum or charcoal-violet (`#2B2A33`, `#23304F`, `#3A2C50`), never `#000000`.
- **Warm browns and amber gold.** Dark browns read near black under the sky: keep browns between `#704632` and
  `#9E5C34`. Lemon gold reads olive: use amber gold (`#FFC93C`, with `#D99A12` for its shade).
- **Gradients are a strip, not painting.** A strip may run dark to light from bottom to top
  (`grad={"yellow": ["#FFCC2E", "#FFE061"]}`); a face's place on it is its height on the animal.
- **Meshy colours are pushed brighter** than Meshy painted them. `clean_texture.py --auto` raises saturation by 1.12x
  (bright colours) or 1.3x plus 0.03 (dull ones) and value by 1.16x plus 0.07; then correct by hand.
- **Glow is rare and on purpose.** A glowing mark (an emissive mask, no extra parts) only where the animal is fire or
  light by nature. If the game does not upload the masks, leave glow out ([14](14-models-block.md), mistakes).

### Eyes

| | Block animals | Meshy animals |
|---|---|---|
| The eye | a flat painted square or rectangle of whole bricks on a flat face, `#0E1222` | modelled: a dome (ball) sunk into the head, a soft raised rim, upper and lower lids |
| The shine | two white squares, the same way round on both eyes: a big one 0.45 of the eye's width high on one side, a small one 0.225 of it low on the other | two painted shines on the iris |
| The iris | none | painted, in the animal's colour (gold, amber, teal), a darker inner ring, a pupil, lash line on the lid edges |
| Blinking | a lid plate in the fur's colour with a dark line across it rests inside the head and slides down over the eye for a few frames, added to every clip | the lids are slices of an ellipsoid hinged at the eye's corners, so a lid never cuts the ball; blinks, glances, happy, wide, squeezed, wink, sleepy, angry, and a cocky squint for an alpha |
| Where they look | straight ahead | both irises aim at one point in front of the animal (`aim`), so it looks at something |
| Cheeks | pink blocks below and outside each eye | painted or none |
| Never | an eye that is not whole bricks (the builder prints `NO LID`) | brows, fur or feathers over the eye; Meshy's painted eyes left in |

### The palette grid, in our own scripts

The designer asked for the paid Blender add-on PaletteGrid (by Saved Pixel). It was not bought; our scripts do the
same job headless and write the same files, so the add-on can open them later if the user buys it.

- **The palette** is a 256 x 256 PNG of 8 x 8 cells, 32 pixels each, every strip inset 4 pixels so a bake never bleeds
  into its neighbour. Strips are the spec's colours in the spec's order, then each lid's colour. A strip is flat or a
  gradient from top to bottom.
- **Every face's UVs sit inside its strip** on a second UV map named `Palette`, shrunk from the face's own shape; a
  gradient face sits at its height.
- **The bake** reads the palette through `Palette`, multiplies the stud tile in, and writes the one final texture on
  the normal unwrap (`UVMap`): 512 for a herd animal, 1024 for a giant or a Meshy animal, 2048 for a Secret or Divine
  giant. The `Palette` map stays in the `.blend` for recolouring and is removed before the FBX.
- **Recolouring** is changing a strip and building again: everything on that strip changes at once.
- **Files:** `art/animals/<id>/out/<id>_palette.png` and `<id>_palette.json` (each strip's name, colour and place, and
  for a Meshy animal what Meshy painted that went into it and how much of the skin it covers).
- **A Meshy animal** gets its strips from `clean_texture.py`: every pixel of Meshy's texture is sorted to the nearest
  named colour in `palette.json` and painted that colour flat, and the grid is written in the same layout.
- **A mutation look** has its own palette per look (`art/animals/mutations/palettes/<Mu>_palette.json`, the
  authority; `palettes.py` draws the PNGs): its dark, middle and light ramps, what a red, green or blue part becomes,
  the cracks, frost and sparks, its pieces' colours and Galaxy's nebula. Rainbow's bands are the hue wheel itself.

## How to make it

The palette and the studs are made inside the builds; there is no separate step. What you do:

1. **Pick the colours in the spec** (block) or in `palette.json` (Meshy), following the rules above. Keep the shared
   face colours. Name colours by what they are (`fur`, `belly`, `ear_in`, `band`), darks with `_dk`.
2. **Build and read the `PALETTE` line** (block, `art/animals/make.sh <id>`) or the colour step's output (Meshy,
   `/usr/bin/python3 art/animals/clean_texture.py <id>`). Open `out/<id>_palette.png`: every strip should be a colour
   you meant.
3. **Look at `out/sheet.png`** (it is lit like a sunny day): does each colour still read bright, does a brown read
   brown, does gold read gold? Change the strip and build again.
4. **Stud size:** a block animal's comes from its bricks (build at real size); a Meshy animal's from `studs_tall`
   (`max(4, round(stands))` for a small animal, by rarity for a giant: 9, 10, 11, 12). `RELIEF` (default 2.0) sets how
   deep they look; leave it.
5. **Eyes:** block, lay `s.eyes(...)` on a flat face of whole bricks and `s.cheeks(...)`; check for `NO LID`.
   Meshy, write `eyes` and `eye` in `pet.json`, build, and look at `out/faces.png` (every expression).
6. **Mutation palettes:** change a look's colours only in `mutations/palettes/<Mu>_palette.json`, run
   `python3 art/animals/mutations/palettes.py`, then build that look again for every animal
   (`art/animals/mutations/one_look.sh <Look> <id> ...`).
7. **In Studio:** see it under the game's lighting beside a world piece and a player
   ([18](18-lighting-and-sky.md), [02](02-studio-and-sync.md)).

## References

All in [`../references/models/`](../references/models/README.md):

- `palette-grid-chick.png`, `palette-grid-peacock.png`, `palette-grid-galaxy-mutation.png`: a block animal's, a Meshy
  animal's and a mutation look's palette grids.
- `stud-tile-color.png`, `stud-tile-normal.png`: the stud tile the bake uses.
- `studs-close-up-meshy-giant-chest.jpg`: baked studs following a Meshy giant's curves.
- `block-chick-face-eyes-studs-close-up.jpg`: one stud per brick face, the block eyes with their two shines, the cheeks.
- `meshy-peacock-faces-eyes.jpg`, `meshy-giant-big-cluck-faces-eyes.jpg`: modelled eyes in every expression.
- `meshy-peacock-texture-before-after.jpg`, `meshy-big-cluck-texture-survey.jpg`: Meshy's painting and the flat clean colours.
- `mutations-cow-six-looks-front-back.jpg`: six looks, six palettes, one animal.
- World studs: `../references/world/README.md` ([17](17-world-and-maps.md)).

## Before calling it done

- [ ] No stud geometry anywhere; studs come from the tile, at the size the table says.
- [ ] Two to four main colours (three or four on a giant), a lighter belly or face, the shared face colours.
- [ ] No pure black, no lemon gold, no dark brown below `#704632`; every colour looked at on the render sheet.
- [ ] The palette PNG and JSON are written; the FBX has one UV set.
- [ ] The texture is the rarity's size; a plain animal is matte (colour and normal maps only); a look's roughness
      and metalness maps are half size.
- [ ] The eyes blink in every clip; no `NO LID`; a Meshy animal's irises look at one point.
- [ ] A mutation look's colours come from its own palette file.
- [ ] Seen in Studio under the game's lighting beside the world and a player.

## Mistakes that already happened

- **Colours that looked right on the swatch read wrong under sky light:** the Spinosaurus's sail read as dull brick
  (made orange), the Llama read cool slate (made warm cocoa and cream, as its concept), the Komodo's back was made orange
  plates and gold. Dark browns read near black; lemon gold read olive.
- **Studs too small on small Meshy animals:** a first `studs_tall` of 9 on a 3-stud animal made specks. It became
  `max(4, round(stands))`.
- **Meshy's own colours read faded** (soft shading baked in, blurred seams that invented in-between colours) and
  Roblox's lighting faded them further: hence the flat, brighter clean colours and the hand-corrected palette.
- **An eye on a rounded head had no lid** because the rounding cut the bricks in front of it: square the face behind
  the eyes.
- **The Forge Lion's mane shadows were read as eyes** by the painted-eye finder: check `out/faces.png` every time.
- **Two big modelled eyes with a hard rim can read as glasses:** the Caracal's rim was made soft and in its coat's
  colour for that reason. Look at the face sheet for it.
- **A rare animal's sparkle at a third of a stud could not be seen across a field;** it was doubled. Effects are the
  VFX part's, but they must read at the toy line's scale.
