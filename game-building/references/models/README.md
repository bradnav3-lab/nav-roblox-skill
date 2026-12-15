# Models: reference pictures

Pictures of Roll Up Animals' models and their pipeline output, shrunk. Each line says what to look at and which
chapter uses it ([14](../../manual/14-models-block.md) block models, [15](../../manual/15-models-meshy.md) Meshy models,
[16](../../manual/16-studs-color-texture.md) studs, colour and texture). Later rounds beat early steps: where an early
shot shows an old sign or a grey HUD, look at the animal, not the screen.

## Block animals

| Picture | What to look at | Chapter |
|---|---|---|
| `block-farm-four-beside-5.5-stud-block.jpg` | The Chick, Piglet, Sheep and Cow in the lab beside a 5.5-stud block the height of a player: how tall each rarity stands (2.5, 3.5, 5, 7) and how they read as one toy line | 14 |
| `block-chick-spec-preview.png` | The flat preview `SPEC_ONLY=1 art/animals/make.sh chick` draws without Blender: check bricks, colours and eyes here first | 14 |
| `block-chick-render-sheet.jpg` | The check picture `make.sh` renders: four views at rest, then clip frames. One stud per brick face, eyes with two shines, the eggshell prop | 14 |
| `block-chick-face-eyes-studs-close-up.jpg` | Close up: whole-brick eyes in `#0E1222` with a big and a small shine, pink cheek blocks, an orange beak, one stud on every brick face | 14, 16 |
| `block-giant-big-stomp-spec-preview.png` | A block giant's preview: 35 bricks tall, few parts, a three-piece trunk | 14 |
| `block-giant-big-stomp-render-sheet.jpg` | The same giant rendered: smaller studs (`studs=2`), the same feel as the herd only bigger, a bandana as its one prop | 14 |
| `farm-field-block-herd-from-ball.jpg` | The Farm field from a size-1 ball at the start of a run: Piglets, Chicks, Sheep and Cows at their real sizes, one toy line with the walls and the ground | 14 |

## Meshy animals, before and after

| Picture | What to look at | Chapter |
|---|---|---|
| `meshy-peacock-concept.jpg` | The Codex concept, the only thing Meshy saw: chunky faceted toy, both eyes on the front, legs apart with grey between, plain backdrop | 15 |
| `meshy-peacock-raw-views-before.jpg` | Meshy's model as it came (`render_meshy_views.py`): soft shaded painting, painted eye discs, ruler lines | 15 |
| `meshy-peacock-texture-before-after.jpg` | Left: Meshy's texture with shading and blurred seams. Right: the clean flat colours `clean_texture.py` painted from the palette | 15, 16 |
| `meshy-peacock-render-sheet-after.jpg` | The finished Peacock: whole, flat bright colours, baked studs, modelled gold eyes, the fan on its own rigid bone | 15 |
| `meshy-peacock-faces-eyes.jpg` | Every expression of its modelled eyes (`render_face_sheet.py`): blink, glance, happy, wide, wink and the rest | 15, 16 |
| `meshy-big-cluck-texture-survey.jpg` | `clean_texture.py --survey`: the colour groups Meshy painted, the start of a hand-corrected `palette.json` | 15, 16 |
| `meshy-giant-big-cluck-render-sheet.jpg` | A Meshy giant (an alpha, 12 studs): barrel chest, small studs following the curves, cocky modelled eyes | 15 |
| `meshy-giant-big-cluck-faces-eyes.jpg` | The giant's face in every expression, including the alpha's cocky squint | 15, 16 |
| `meshy-giant-big-cluck-in-game-beside-player.jpg` | Big Cluck in the game beside a player at scale 1 (an early shot: the ROLL FASTER sign and the grey HUD are long gone) | 15 |
| `rare-four-meshy-lineup-phone.jpg` | The 20 round-four Meshy animals standing in the field at phone size (1210 x 558): each reads at a glance, all one toy line | 15 |
| `studs-close-up-meshy-giant-chest.jpg` | Baked studs on a sculpted chest: small, even, following the surface, over flat colours | 16 |

## Mutation looks

| Picture | What to look at | Chapter |
|---|---|---|
| `mutations-cow-six-looks-front-back.jpg` | The Cow and its six looks, front row and back row (`review.py`): Golden crown, Frozen icicles, Lava cracks and spikes, Storm clouds and bolts, Rainbow bands and prisms, Galaxy nebula and ring. Each its own model, the eyes kept | 14, 16 |
| `mutations-big-cluck-six-looks.jpg` | A Meshy giant's six looks, labelled (`sheet.py`): the same pieces fitted to a sculpted body | 14 |
| `mutations-in-game-herd.jpg` | The Farm's animals and all their looks lined up in the game (the plain ones on the right, blue posts for scale): how each look reads under the game's light | 14 |

## Palettes and the stud tile

| Picture | What to look at | Chapter |
|---|---|---|
| `palette-grid-chick.png` | A block animal's palette grid: 256 px, 8 x 8 cells of 32 px, each strip inset 4 px; the yellow strip is a gradient | 16 |
| `palette-grid-peacock.png` | A Meshy animal's palette grid, written by `clean_texture.py` in the same layout | 16 |
| `palette-grid-galaxy-mutation.png` | A mutation look's palette (the Galaxy look's ramps and piece colours) | 16 |
| `stud-tile-color.png`, `stud-tile-normal.png` | The quarter-stud tile the animal bakes use (420 x 420): one square stud with a soft bevel. Copies of `art/kit/tex/stud_*.png` | 16 |

## Things that are not animals

| Picture | What to look at | Chapter |
|---|---|---|
| `ball-twelve-looks.jpg` | The ball's 12 looks at one size with stud relief; the game sizes the ball by code | 14 (built in 17) |
| `wheel-tiers.jpg` | The hamster wheel's tiers at one size, each its own colours, studded | 14 (built in 17) |
| `egg-on-pop-pad-in-game.jpg` | An egg on the pop pad during the hatch: smooth with studs, the one model family not in the block standard, made again for this game from another of the designer's games | 14 |
