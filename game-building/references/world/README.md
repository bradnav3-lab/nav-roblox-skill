# World references

Pictures of Roll Up Animals' world as built (round two and three, after the huge walls went in), and its piece sheets
from Blender. Used by [17 World and maps](../../manual/17-world-and-maps.md) and
[18 Lighting and sky](../../manual/18-lighting-and-sky.md). The HUD in the game shots is the reference game's; look
past it at the world. Shots marked "older" show a thing that later changed: the note says what.

## The layout and the lobby

- `overview-lobby-pipes-and-hill.jpg`: the lobby from above: the collector pipe over it, the plots along its back, the walls round it, and the hill of zones rising beyond in a light haze (17 layout, 18 haze).
- `lobby-from-spawn-pipes-plots-boards.jpg`: the three chute pipes over the lobby, the plots' pads, cannons and wheels, the leaderboards against the grey stone cliff. Older: the small board in the middle is the Daily Ball stand, later replaced by the SELL shop (17).
- `lobby-side-wall-and-pipes.jpg`: the lobby's huge brown dirt walls topped with grass, the pens and fences in front, how big the pipes are over a plot (17 walls, scale).
- `chute-mouths-open.jpg`: the Farm field's front edge: three open chute mouths as dark tunnels, the low walls between them, nothing across a mouth (17 mouths, and the collector mistake).

## The zones (each forward, and walls with props against them)

- `zone1-farm-forward.jpg`: the Sunny Farm in a stampede: the open middle, the walls up both sides, the barn behind, the next zone's cliff and pipes beyond (17 layout, density).
- `zone1-farm-wall-with-props.jpg`: the Farm's three-tier dirt wall with trees, crags, hay and bushes in the strip in front of it, none in the field (17 edge strip).
- `zone2-savanna-forward.jpg`: the Savanna: golden ground, sandstone walls, acacias and the baobab behind the field (17 zones).
- `zone2-savanna-wall-with-props.jpg`: banded red sandstone under golden grass, acacias, termite mounds and tall grass in the strip, the field's edge where the ground colour changes (17 edge strip).
- `zone3-jungle-forward.jpg`: the Jungle's mossy walls with vines and crown trees; specks of a weather in the air (17 zones, 18 weather).
- `zone4-frozen-peaks-wall.jpg`: stepped snow peaks with opaque icicles and ice falls, ice crystals and pines against them, Snowfall's flakes in the air: the palest zone under the same sun (17, 18).
- `zone5-desert-forward.jpg`: the Desert in a stampede: striped mesa walls, cacti and rocks in the strip, and at the back the next zone's three chute pipes standing like silos (the known wart in 17's Mistakes); no arch over anything (17 zones).
- `zone6-dino-valley-wall.jpg`: red-brown tiers under a lip of ferns with vines and amber in the rock, an opaque waterfall at the right edge, cycads and tree ferns in the strip (17).
- `zone7-storybook-woods-forward.jpg`: Storybook Woods before a stampede: teal ground, lilac walls under teal moss, crooked trees and toadstools along the sides, the book tower and the next zone's pipes at the back (17 zones, density).
- `zone8-volcano-forward.jpg`: the Volcano in a stampede: basalt peaks with `Neon` lava falls up both sides, the open-cone volcano behind the field, the wall row across the last zone's end (17 zones, 18 the only glow).
- `zone8-volcano-wall-lava-falls.jpg`: stepped basalt peaks with `Neon` lava falls: the only glow in the world (17, 18 matte and Neon).

## The plot, the rings and the cannon

- `plot-front-pad-cannon-wheel-signs.jpg`: a whole plot from its front: the POP pad, the cannon and its ring, the wheel face-on with its ring, the BIGGER PEN and UPGRADE WHEEL signs, the cannon's board, the pen's fence; the tutorial's chevrons on the ground (17 plot).
- `plot-wheel-face-on-and-sign.jpg`: inside the wheel: the runner seen through the open side, the UPGRADE WHEEL sign readable from the wheel (17 plot, the side-on wheel mistake).
- `cannon-and-walk-in-ring.jpg`: the cannon on its white walk-in ring with its belly swelling, the cannon's board, the plot's fence and the Farm's walls behind (17 cannon and rings).
- `balls-shop-and-ring.jpg`: the BALLS shop: the ball ladder on racks, the word on a board in the marquee, the white walk-in ring on the floor in front. Older HUD (17 shops).
- `sell-shop-and-green-ring.jpg`: the SELL stall and its green ring, cropped to leave out the leaderboards (17 shops).

## Piece sheets (Blender renders of the kit, from `art/world/sheet.py`)

- `pieces-farm-sheet.jpg`: the Farm's pieces: barn, silo, windmill, a chute mouth, a cliff tile, hay, sunflowers, pumpkins, trees (17 pieces). Lit by Blender, not Roblox: judge shapes, not light.
- `pieces-savanna-sheet.jpg`: the Savanna's pieces: acacia, baobab, watering hole, termite mound, hill, its mouth (orange and teal) and cliff tile (17).
- `pieces-volcano-sheet.jpg`: the Volcano's pieces: obsidian, a charred tree, the low wall with glowing seams, basalt columns, boulders, the volcano (17).
- `pieces-plot-sheet.jpg`: the plot's pieces: the POP pad's rings, the sign and board frames (the board itself is a plain part the game puts in them), a shop sign's plank, and the early small cannon that the walk-in cannon replaced (17 plot).
- `pieces-cannon-sheet.jpg`: the walk-in cannon at rest and fully swollen, from `art/world/cannon_shot.py` (17 cannon).

## Data and code

- `world.example.json`: a trimmed `config/world.json`: every pack id 0, the Sunny Farm and the Savanna kept, a note on how the other six repeat (17 How to make it, 2).
- `code/WorldKit.luau`: the kit reader; copy into `src/shared/` (17 How to make it, 5).
- `code/World.example.luau`: the reference game's server builder, to read as the pattern, not to drop in (17 How to make it, 5).
