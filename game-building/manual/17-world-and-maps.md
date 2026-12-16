# 17 World and maps

How the world of a game in this style is laid out and built: the lobby, the plots, the zones stacked up a hill as
cliffs, the huge themed walls up both sides of every zone, the chute mouths, the cannon, the shops' walk-in rings, the
signs, and the props. Read it before placing anything in the world, before adding a zone, and before any performance
pass. The world is built by the server at start from **data** (`config/world.json`) and **kit pieces** (vertex-coloured
meshes made in Blender by script, uploaded once, kept in `ReplicatedStorage`). Lighting is [18 Lighting and sky](18-lighting-and-sky.md).
Studs on pieces are [16 Studs, colour and texture](16-studs-color-texture.md). Effects, particles and every animation
clip (the cannon's swell and boom, trails, sparkles) are the VFX part: [`../../vfx-sfx-animation/SKILL.md`](../../vfx-sfx-animation/SKILL.md).

## Rules (always)

These hold in every game made from this folder, whatever the theme.

**What is solid.** Only these stop a player or a ball. Everything else is run through.

| Solid | How it is made solid |
|---|---|
| The ground and every floor | plain `Part`s with the stud variant (`Material Plastic`, `MaterialVariant "GAME_Studs"`), `CanCollide` and `CanQuery` on, `CanTouch` off |
| The edge walls (each zone's huge walls, the lobby's walls, the low walls between chute mouths, an unseen back wall) | an **unseen collider** along the wall's face: `Transparency 1`, `CastShadow false`, `CanCollide true`, `CanQuery true`, `CanTouch false` |
| Wheels (the treads a player runs on) | unseen colliders, one per plank (20 in the reference game) |
| Shops' bodies (counter and walls) | unseen colliders; a shop is solid all through so nobody walks behind its counter |
| Boards (signs, the cannon's board, leaderboards) | the board itself is a plain solid `Part` in its kit frame; a click has to land on it |
| Pads the ball lands on | a plain cylinder collider under the kit pad |

- **Every kit part is never solid:** `Anchored true, CanCollide false, CanTouch false, CanQuery false, Massless true`
  (the `dress()` function in `art/kit/variants.py` sets this on install). Solidity always comes from a separate plain
  part. A kit mesh's own collision is never trusted (`CollisionFidelity Box` is set only to keep it cheap).
- **Kit parts take no raycasts** (`CanQuery false`). So a camera clamp, a click or a placement ray never sees them. Give
  every place the camera must stop an unseen collider with `CanQuery` on. See "Mistakes" for the camera stop.
- **Nothing see-through that can be seen.** No glass, no clear water or ice, no fading of a wall or prop that stands
  between the camera and the player, no CanvasGroup fades. The only `Transparency 1` parts are the unseen colliders.
  Water, ice and waterfalls are opaque; lava and crystals are `Neon`.
- **Banned in the world:** red warning circles; beams (light shafts, laser lines); name boards over plots or gates; a
  bar across the top of a gate (a gate is two posts and nothing over them, and an arch that reads as a gate is
  dropped); `ProximityPrompt`s where a ring would do.
- **Shops, the wheel and the cannon are walk-in rings** on the floor in front of them. Signs and boards are clicked
  (anywhere on the board). Where a prompt is truly needed it is Roblox's own `ProximityPrompt`, never a home-made one.
- **Nothing is shown before it is loaded.** The kit lives in the place (`ReplicatedStorage.GAME_WorldKit`); the server
  builds the whole world into one `Folder` and parents it to `Workspace` last, in one step.
- **No effect hides the player, and the camera is never inside or behind a wall or pipe.**
- **Built from data, never by hand in Studio.** The server builds the world at start from the kit and the config.
  Nothing of the world is saved in the place except the kit. Moving a number in the config moves the piece.
- **Studs are never modelled.** A piece is a vertex-coloured mesh drawn with a stud `MaterialVariant`; its mesh group's
  name ends in a tag (`_S1 _S2 _S4` studs one, a half, a quarter of a stud across; `_M1 _M2 _M4` the same on metal;
  `_N` Neon; `_P` plain SmoothPlastic). Details in [16](16-studs-color-texture.md).
- **Ids live in the config.** Pack ids are written into `config/world.json` `packs` by `art/world/upload.py` and read
  only by `art/world/install_kit.py`. Never type an id, never use another game's ids. The one shared asset is the public
  stud tile (`rbxassetid://10509831729`, normal map `rbxassetid://10509831753`). Uploads go only through
  `tools/opencloud.py` ([03](03-uploads-open-cloud.md)).
- **Words in the world are a `SurfaceGui` on a plain board,** never modelled into a mesh, in the one font. Words must
  still read when 6 studs tall from 120 studs away.
- **The middle is open, the detail is at the sides.** A field's middle is flat and empty for the herd and the ball.
  Props stand only in the strip between the field and the wall, and behind the field's back edge; a script pushes any
  prop that reaches into the field back out (`keepOut` in `World.example.luau`).
- **Glow is on purpose only.** The world is matte. `Neon` is for lava, crystals and what has earned a glow.
- **Budgets:** under **150K triangles on screen before animals**, textures 1024 at most, `StreamingEnabled` on, no
  z-fighting, 60 fps on a mid phone. Measure; never guess.
- **Every flight and fall path clears everything by at least 5 studs,** measured by a script in a playtest.
- **New art is tried in a lab place first** (`art/lab/make_lab.py`), then installed in the real place.
- **Never another game's place or folder.** Copy a file out of a reference game's folder, then change the copy.

## The look (default, a reference overrides it)

The reference game's world: **one toy line: chunky, saturated, sunny and matte, covered in small studs. A screenshot
from any zone should look like the same box of toys.** If the user gives other references, they win.

### The layout

One straight lane up a hill. **−z is forward (up the hill), +z is back toward home.** Each zone is a flat open field,
its origin the middle of its field's top surface.

```
 z -2500    a row of wall pieces across the last zone's back edge
 z -2380    Volcano field middle (y 336)                 zone 8
   ...      each zone's field: 48 higher and 340 further back than the last
 z  -460    Savanna field back edge
 z  -340    Savanna field middle (y 48)                  zone 2
 z  -220    Savanna front edge: its 3 mouths, its cliff dropping 48 to the Farm's ground
 z  -120    Sunny Farm back edge (barn, silo, windmill stand between here and z -220)
 z     0    Sunny Farm field middle (y 0)                zone 1: 180 wide x 240 long, walls at x ±110
 z   120    Farm front edge: 3 chute mouths, low walls, the grey stone cliff 48 down to the lobby
 z   154    the collector pipe, level with the mouths, over the lobby
 z 120-370  the lobby floor (y -48): BALLS shop, leaderboards (z 156), SELL shop (z 174 to 203), statue
 z 240-364  five plots, middles at x -160, -80, 0, 80, 160
 z   370    the lobby's back wall
```

- **Zones are joined only by the cannon (up) and the chutes (down).** There are no gates and no walking between zones.
  Each zone's back stays open: from a field you see the next zone's cliff with its walls rising beyond.
- **Home is at the bottom:** the lobby at the foot of the first cliff, the plots along its back, every spawn in front
  of the player's own plot.
- The ground runs 700 studs out every way from each zone, so no floor's edge shows against the sky.

### Scale (studs)

| Thing | Size | Note |
|---|---|---|
| Player (R15 avatar) | about 5 tall | everything below is sized to read next to one |
| Field | 180 across, 240 long | `config/economy.json` `field.width`, `field.length` |
| Strip between field and wall | 20 each side | `field.wall_studs`; walls stand at x ±110 from the lane's middle |
| Cliff between zones | 48 tall | `field.cliff`; the next zone is also 340 further back |
| Huge wall piece | 42.5 long, 77 to 156 tall | eight a side per zone, scaled to fit the span exactly |
| Lobby walls | 64 to 81 tall | the Farm's wall pieces at 0.83, at x ±213 and across the back at z 370 |
| Chute mouths | 3 a field, 40 across | `field.chute_mouths`, `field.mouth_across` (a MEGA ball and rider fit) |
| Low walls between mouths | 8 tall | unseen collider `WallFront` |
| Unseen back wall | 30 tall | at the field's back edge |
| Plot | 72 wide, 124 deep, 8 gap | five plots; 124 deep leaves a 14-stud strip behind the pen for a giant |
| POP pad | 30 across, 1.25 tall | front and centre; a MEGA ball is 28 across |
| Walk-in ring (cannon, wheel) | radius 6 | flat ring on the floor, 6 arrows round it |
| Hamster wheel | 12 across | face-on to the plot's front so the runner is seen |
| Sign frame | 11 x 7.5, bottom 4.5 up | UPGRADE WHEEL stands 3 lower |
| Cannon board | 10 x 13, bottom 9 up | at plot (-22, 32), inside half the screen's width from the home camera |
| Pen | 50 to 120 back, ±33 across | animals at least 2 studs inside the fence |
| Shop (BALLS) | 40 wide, 24 deep, walls 19 tall | ring in front |
| SELL stall | 42 wide, 18 deep | ring 11 in front of the counter, a sale taken within 16 of the ring |
| Leaderboards | four in a row | 9 up on posts, facing the plots |
| Cannon | barrel 60° up, 14 to the muzzle, bore 2.45 | its belly is a piece of its own that swells |

Plot positions inside a plot are given as plot (x, z): x to the plot's left, z back from its front edge.

| Plot item | Where |
|---|---|
| POP pad | front centre, under the end of its chute pipe |
| Cannon and its ring | beside the pad; its board at plot (-22, 32) |
| Hamster wheel | ring at plot (27, 8), wheel at (27, 21), face-on |
| UPGRADE WHEEL sign | plot (6, 35), at the back edge of the pad, 3 studs lower than a sign |
| BIGGER PEN sign | plot (20.5, 44) |
| Pen | 50 to 120 back |
| Best-ball post | at the pen's gate |

No hut, no name board over the gate. Signs and the cannon's board are drawn by each player's own screen, for their own
plot only. The pen, wheel, hamsters and best ball are seen by everybody: the plot is the wealth display.

### The zones

Each zone has its own ground, rock, wall look, mouth colours, props and roll-up prop. Colours are RGB.

| # | Zone | Origin | Ground | Rock | Huge walls | Props behind and beside the field | Roll-up prop |
|---|---|---|---|---|---|---|---|
| 1 | Sunny Farm | 0, 0, 0 | 104, 196, 72 | 128, 126, 124 | brown studded dirt cliffs in three tiers topped with grass, drips down the face, a tree on top | barn, silo, windmill, hay stacks, pumpkins, sunflowers, trees, hay bales; mouths red, white and yellow | HAY BALES |
| 2 | Savanna | 0, 48, -340 | 226, 190, 98 | 196, 128, 86 | banded red sandstone under golden grass | acacias, baobab, termite mounds, watering hole, tall grass, boulders; mouths orange and teal | SHRUBS |
| 3 | Jungle | 0, 96, -680 | 64, 170, 80 | 116, 128, 112 | mossy rock tiers, vines down the face, a crown tree on the top ledge | bamboo, palms, vine trees, ferns, kapok, ruins; mouths lime and pink | COCONUTS |
| 4 | Frozen Peaks | 0, 144, -1020 | 236, 244, 255 | 143, 162, 194 | stepped snow peaks, snow from part way up, opaque icicles and ice falls | snowy pines, ice crystals, drifts, frozen pond, log cabin, a great peak; mouths sky blue and coral | SNOWBALLS |
| 5 | Desert | 0, 192, -1360 | 255, 222, 150 | 201, 105, 60 | striped mesas | cacti, oasis, hoodoo, mesa (no natural arch: it read as a gate); mouths gold and purple | TUMBLEWEEDS |
| 6 | Dino Valley | 0, 240, -1700 | 150, 205, 85 | 160, 100, 74 | red-brown tiers under a lip of ferns, amber in the rock, an opaque waterfall now and then | cycads, tree ferns, horsetails, amber crystals, an egg nest, rock spires; mouths teal and orange | EGGS |
| 7 | Storybook Woods | 0, 288, -2040 | 96, 196, 150 | 150, 140, 184 | lilac stone under teal moss, toadstools on the ledges, a little door now and then | crooked plum trees, toadstools, bluebells, a book tower (nothing from any tale); mouths mint and rose | BOOKS |
| 8 | Volcano | 0, 336, -2380 | 168, 96, 74 | 78, 72, 88 | stepped basalt peaks with ash and `Neon` lava falls | basalt columns, lava vents, obsidian, charred trees, ember bushes, lava pool, an open-cone volcano; glowing parts `Neon`; mouths orange and gold | LAVA ROCKS |

Wall heights come from each zone's recipe in `art/world/walls.py`: three looks a zone (`_a`, `_b`, `_c`), the first
tier `H` tall and each higher tier up to 1.25 to 1.5 times `H` (Farm `H` 50/58/64, Savanna 52/60/68, Jungle 64/72/78,
Dino 58/66/74, Storybook 56/64/70); the peaks and mesas are given whole (Frozen Peaks 126/140/156, Volcano
96/110/124, Desert 78/90/102). The tallest zones are the Frozen Peaks and the Volcano.

Two later zones (Cloud Kingdom, Sugar Hills) were kept in the economy config with `launch false` and no field: a
"COMING SOON" row needs no world.

### Props and density

- **Against the walls (the "edge"):** in the 20-stud strip, both sides, from the field's front edge back to the next
  cliff. **Big** pieces (the zone's two crags, its big trees and rocks) stand against the wall every 22 to 32 studs at
  1.2 to 1.6 scale; **small** pieces (bushes, rocks, bales, grass) stand in front of them every 12 to 20 studs at 1.2
  to 1.9 scale. That is about 12 big and 21 small a side in a 340-stud zone. Seeded per zone (`edge.seed`), so every
  server looks the same. No piece reaches into the field.
- **Behind the field** (`props`, piece, x, z, yaw from the field's origin): 6 to 11 landmark pieces between the field's
  back edge (z -120) and the next zone's cliff, big ones in the middle (the barn at z -160), smaller at the sides, and
  two hills far out beyond the walls (x ±230 to ±250).
- **The alpha's den:** 7 pieces of the zone's boulder in a horseshoe inside the back edge, open to the field.
- **The lobby:** the walls with a tree on every other top, flower beds by the walls, nothing in the middle but the
  shops, boards and statue.
- **Animals** are the herd (the models chapters); props never stand where the herd runs.

Pictures of all of it: [References](#references).

## How to make it

Paths are relative to a game project's root. Copy the tools from this folder (`game-building/art/world/`,
`game-building/art/kit/`, `game-building/tools/gen_world.py`); `new_game.sh` already does.

| File | What it does |
|---|---|
| `art/kit/studkit.py` | the mesh kit: `Mesh`, `Piece` (box, bar, lathe, disc, torus, ball, extrude, hull, voxels), vertex shading, FBX export, a stud preview material, `zfights` and `zfix` |
| `art/kit/variants.py` | the stud `MaterialVariant`s and `dress()`, as Luau that every install script prints first |
| `art/kit/tex/stud_color.png`, `stud_normal.png` | the stud tile for Blender previews (the animal builders read them too) |
| `art/world/pieces.py` | every piece as a function (`@piece`), the plot's, the lobby's, each zone's, the pipes; imports `walls.py` at its end |
| `art/world/walls.py` | the huge walls (cliff, peak and mesa recipes, palettes) and the crags |
| `art/world/curves.py` | the chute's curves in world studs, equal to the game's plot rules |
| `art/world/build.py` | builds the packs: `art/world/build/pack_<name>.fbx` and `pieces.json` |
| `art/world/sheet.py`, `shot_scene.py`, `cannon_shot.py` | small renders to look at pieces before upload |
| `art/world/upload.py` | uploads changed packs, writes ids into `config/world.json` |
| `art/world/install_kit.py` | prints the Luau that installs `ReplicatedStorage.GAME_WorldKit` |
| `tools/gen_world.py` | writes `src/shared/WorldZones.luau` from `config/world.json` `zones` |
| `references/world/code/WorldKit.luau` | the kit reader (copy to `src/shared/`) |
| `references/world/code/World.example.luau` | the reference game's server builder, to read as the pattern |
| `references/world/world.example.json` | a trimmed `config/world.json`: two zones, every id 0 |

They also need `tools/one_blender.sh` (headless Blender, two jobs at most, one render at a time), `tools/opencloud.py`
([03](03-uploads-open-cloud.md)) and `tools/studio_mcp.py` ([02](02-studio-and-sync.md)).

### 1. Plan on paper first

Write a top-down plan in studs before any piece: every zone's origin, the field, the strip, the walls' x, the mouths'
x, the plots and the lobby's things, each with its coordinates. Check from the home camera and from a field camera
that nothing important sits under a HUD button at 1920 x 1080 or touches the edge on a 4:3 screen, and that every
flight path clears everything by 5 studs. Write the plan into `BIBLE.md` section 4 ([07](07-game-design.md)).

### 2. Write the numbers

- `config/economy.json` `field`: `width`, `length`, `cliff`, `chute_mouths`, `mouth_across`, `front_clear_studs`,
  `wall_studs`. `curves.py` reads it. Its `zones` list gives the zone order (`gen_world.py` reads it). See
  [06](06-economy-and-numbers.md).
- `config/world.json` `zones`, one entry per built zone:

| Key | What |
|---|---|
| `origin` | the middle of the field's top, world studs `[x, y, z]` |
| `ground`, `rock` | RGB of the field's ground and of the plain rock past the cliff tiles |
| `wall`, `wall_len` | the low wall piece between mouths, and its length |
| `mouth` | the chute mouth piece |
| `cliff`, `cliff_w` | the cliff tile (24 wide, as tall as the drop) and how far either side tiles go |
| `den` | the piece the alpha's den is made of |
| `pipes` | the chute's pipe pieces, built in place in world studs |
| `prop` | the roll-up prop: `piece`, `built` (its height as built), `words` (its HUD name) |
| `props` | `[piece, x, z, yaw]` from the origin |
| `cliffwalls` | the zone's three wall looks; one is picked per piece from `edge.seed` |
| `edge` | `seed`, `big`, `big_scale`, `big_gap`, `small`, `small_scale`, `small_gap` |

Start from `game-building/references/world/world.example.json`. Then run `python3 tools/gen_world.py` and lint
([04](04-project-and-code.md)). `python3 tools/gen_world.py --check` exits 1 when the module is out of date; put it
in the main session's check.

### 3. Make the pieces

Each piece is a function in `art/world/pieces.py`:

```python
@piece
def hay_bale():
    p = Piece("hay_bale")
    p.box("Hay_S4", (0, 1.5, 0), (4, 3, 3), HAY, ch=0.25)       # group name ends in its stud tag
    return meta(p, kind="prop")                                   # meta becomes Model attributes
```

- A piece stands on y = 0 with its front toward -z. Plot pieces are in the plot's frame; field and pipe pieces are in
  world studs from the field's origin.
- Group names: `<Part>_<tag>`; `Accent_*` groups are drawn white and tinted by code; `Spin*` groups belong to a
  wheel's drum that the screen turns.
- `meta()` carries what the code needs: a board's `W` and `H`, a pipe's `End1` and `End2`, a wall's `Seg`, the
  cannon's belly point. `install_kit.py` writes them as attributes (a list of points becomes `Name1`, `Name2`, ...
  and `NameCount`).
- Keep a piece's boxes on the stud grid (`build.py` centres each mesh box on the 1, 1/2 or 1/4 grid) so studs line up.
- Colour: flat bright palettes, shade painted into the vertex colours (darker at the foot, contact shadow in corners).
- The roll-up prop must be closed on every side: it is seen from every angle once stuck to a ball.
- A huge wall piece is `SEG = 42.5` long, standing on y = 0 with its face at z = 0 toward the field and its body going
  back. Reuse the recipes: `cliff()` (three tiers stepping back, a lip of the top colour, drips, darker strata),
  `peak()` (a stepped mountain, snow from part way up), `mesa()` (striped tiers). Pick the zone's palette and heights.

Look before building a pack: `tools/one_blender.sh -P art/world/sheet.py -- art/world/previews/<zone>.png 5 <piece> ...`
or put pieces where they will stand with `shot_scene.py` and a spec. Look at every picture.

### 4. Build, upload, install

```bash
tools/one_blender.sh -P art/world/build.py -- savanna walls          # FBX per pack + pieces.json
python3 art/world/upload.py savanna walls                            # ids into config/world.json "packs"
python3 art/world/install_kit.py savanna walls > /tmp/k.luau
python3 tools/studio_mcp.py luau /tmp/k.luau Edit                    # installs GAME_WorldKit in the open place
```

- `build.py` prints `PIECE <name> <tris> tris <meshes> meshes zfix (fixed, left)` and `PACK ... z-fights left N`.
  **z-fights left must be 0** (pipes, hills, chevrons and arrows are skipped on purpose).
- One pack per zone, plus shared packs (plot, wheels, fences, balls, lobby, pipes, walls, cannon). A small pack is a
  cheap rebuild and upload. Upload skips a pack whose file did not change.
- Install in Edit, on the lab place first, then the real one, holding the Studio lock ([02](02-studio-and-sync.md)).
  It answers `<pack> <meshes>, ... | pieces N | missing: ...`; **missing must be empty.** Save the place.

### 5. The server builds the world

Copy `references/world/code/WorldKit.luau` into `src/shared/`. Write the builder on the pattern of
`World.example.luau`:

- Build everything into one `Folder` (`GAME_World`), then parent it to `Workspace` last. Remove Studio's template
  `Baseplate` and `SpawnLocation` at start (they bury a lobby).
- **Per zone** (`field(z, index)`): one `Ground` block whose front face is the cliff; the huge walls, eight a side,
  `count = floor(span / seg + 0.5)`, scaled to fit the span exactly, faces turned to the field (yaw ±90), each look
  picked from the seeded `Random`; one unseen collider per side (`2 x 240 x (span + 4)` at `x = ±(WALL_X + 1)`); a
  row of wall pieces across the last zone's end; the unseen `WallBack`; the mouths and the low walls between them
  with `WallFront` colliders; a **`CamStop`** across the front edge (`CanCollide false`, `CanQuery true`) so the camera
  stops in front of the mouths while the ball rolls through; cliff tiles 24 wide out to `cliff_w`, plain rock beyond;
  the pipes, each checked against the ride's curves (a warning if an end is more than 0.6 studs off); the den; the
  props; the seeded edge strip with `keepOut`.
- **The lobby:** its floor, its walls (the Farm's pieces at 0.83, a tree on every other top) with unseen colliders 200
  tall, the shops with their colliders and rings, the boards, the statue.
- **The plots:** pad and collider, cannon and ring, wheel and tread colliders, fence by rebirths, best post, a
  `SpawnLocation` that is invisible and not solid.
- Signs and boards: `WorldKit.board(kind, cf, parent, name)` makes a solid plain board inside its kit frame; a
  `SurfaceGui` on its front writes the words ([10](10-gui-and-hud.md)). Per-player signs are made on that player's
  screen from the kit copy in `ReplicatedStorage`.

### 6. Streaming and performance

- **`StreamingEnabled` on** (the reference game: on, target radius 1024; it lives only in the place's `Workspace`
  properties, so set it there). The hill is about 2,900 studs long, so far zones stream out; any client code that
  needs a world part must wait for it, and per-player signs are cloned from `ReplicatedStorage`, which never streams.
  Client code that collects parts (gates, rings, signs) listens to `DescendantAdded` for as long as it runs, never
  one scan at start: Mine A Diamond's barrier that streamed in late stayed shut for good.
- **Measure triangles** with `Stats.SceneTriangleCount` (and `SceneDrawcallCount`) in a playtest at 844 x 390, with
  animals taken out, from: spawn, a plot, the lobby from a plot, each field looking forward, toward a wall, and down the
  hill. Or sum each on-screen kit model's `Tris` attribute within 1,100 studs plus 12 per plain part (an upper bound).
- **What the reference game measured** before animals: Farm forward 70K (walls 10K, land and edge 18K), Jungle toward
  a wall 35K, Jungle down the hill 66K, lobby from a plot 106K (walls 14K), hill from home 85K. Draw calls 65 to 309.
  The walls cost 110 to 444 triangles a piece (11,664 for all 40 pieces). A zone's pack, one of each piece: 8K to 11K.
- **Cheap by design:** every part anchored; `CanCollide`, `CanTouch`, `CanQuery` off on every kit part (no physics, no
  touch events, no raycast cost); `CastShadow` off on unseen colliders and Neon; `RenderFidelity Automatic`,
  `CollisionFidelity Box`; no textures but the stud variants (the 1024 stud tile); plain parts for big flat floors and
  far rock (12 triangles each).
- **Moving things:** move many parts with one `workspace:BulkMoveTo` call, a share of them a frame (Unbox moved a
  third of its plants' crowns a frame). Make many new models a few a frame, never all at once.
- **The herd is the real cost.** In the Farm it added about 310K triangles in view (382K with it, 70K without). Round
  four of the reference game cut stampede lag on the client by: making runners and rare animals only for a field near
  the camera, 8 a frame (`MAKE_N`), starting at the stampede's warning, ahead of time; moving animals past 110 studs
  every third frame, past 250 every sixth, very far ones every 20th, and those behind the camera (past 30) every
  third; playing walk and idle clips on only the 12 nearest (`NEAR_N`), the rest in their rest pose; growing a shrunk
  stuck animal in tenths; walking only the ball's own field for the stick check. Result: about 450 animals moved a
  frame instead of 650, the herd's code 2.4 to 3.1 ms a frame.
- **Frame rate is judged only with Studio in front.** Behind other windows Studio throttles to 15 fps and every reading
  is wrong. The real 60 fps check is a play on a phone ([20](20-testing-and-release.md)).

- **The world's edges.** Set `Workspace.FallenPartsDestroyHeight` far below the deepest pit, or players and parts
  down there are deleted (Mine A Diamond's dig shaft). Keep the world within about 20,000 to 40,000 studs of the
  origin: far out, positions start to jitter (Rox World). Look at the horizon from the highest place a player
  reaches: Off Cliffs' far sea showed its square edge 1,280 studs out from the top ledges. After every change to the
  map, walk the edge and try to jump out (BreedASlime).
- **A gate between areas** (Mine A Diamond): an unseen collider that each player's own screen switches off once they
  qualify, a server check of where the player is behind it, and two posts with caution tape (never a bar on top).

### 7. Check the flights and the camera

If players fly or fall through the world (a cannon, a chute), write a script that walks the game's own flight curve
from every plot to every zone and measures the nearest pass to every pipe, wall, cliff and shop. The reference game's
`flight_check.luau` (run on the server of a playtest with `python3 tools/studio_mcp.py luau <file> Server`) found 5.2
studs at worst. Then fly it once yourself and look.

## References

Pictures are in [`../references/world/`](../references/world/), each line of its `README.md` saying what to look at.
The ones this chapter leans on:

- the whole layout: `overview-lobby-pipes-and-hill.jpg`, `lobby-from-spawn-pipes-plots-boards.jpg`
- the huge walls with props against them: `zone1-farm-wall-with-props.jpg`, `zone2-savanna-wall-with-props.jpg`,
  `zone8-volcano-wall-lava-falls.jpg`, `lobby-side-wall-and-pipes.jpg`
- each zone forward: `zone1-farm-forward.jpg` to `zone8-volcano-forward.jpg`
- the chute mouths: `chute-mouths-open.jpg`
- a plot, the rings and the cannon: `plot-front-pad-cannon-wheel-signs.jpg`, `plot-wheel-face-on-and-sign.jpg`,
  `cannon-and-walk-in-ring.jpg`
- the shops' rings: `balls-shop-and-ring.jpg`, `sell-shop-and-green-ring.jpg`
- the pieces as built: `pieces-farm-sheet.jpg`, `pieces-savanna-sheet.jpg`, `pieces-volcano-sheet.jpg`,
  `pieces-plot-sheet.jpg`, `pieces-cannon-sheet.jpg`
- data and code: `world.example.json`, `code/WorldKit.luau`, `code/World.example.luau`

Two other layouts built this way, in words and coordinates:

- **One straight line of areas** north from a walled spawn yard of five pens, every chase ending at one Safe Line:
  [`../games/steal-a-ride.md`](../games/steal-a-ride.md) sections 3 to 5.
- **A plot row on a beach**, one plot front to back (line, bench, signs, pen), crates stacked in the pen, and seven
  fences that rebirths build: [`../games/unbox-an-animal.md`](../games/unbox-an-animal.md) sections 2 to 6.

## Before calling it done

- [ ] The plan is in the bible in studs, and the world matches it.
- [ ] `python3 tools/gen_world.py --check` passes; lint is clean.
- [ ] `build.py` reports **z-fights left 0** for every pack; every piece's triangles are written down.
- [ ] `install_kit.py` answers **missing:** with nothing; the place is saved.
- [ ] The console has no `[World]` warning (pipe ends, missing pieces) and no `[WorldKit] no piece`.
- [ ] Walked every zone and the lobby: only the ground, edge walls, wheels, shops, pads and boards stop you; every
      prop, tree, fence, pipe and crag is run through.
- [ ] Nothing is see-through; no red circle, beam, name board, gate bar or home-made prompt anywhere.
- [ ] The camera stops in front of every wall and mouth and is never inside a wall or pipe.
- [ ] No prop reaches into a field; each field's middle is empty.
- [ ] The roll-up prop of each zone looks right from every side.
- [ ] Every flight path clears everything by at least 5 studs (measured).
- [ ] Triangles before animals are under 150K from spawn, a plot, the lobby, every field forward and toward a wall.
- [ ] One picture at 844 x 390 and one at 1920 x 1080 of each new zone or lobby change, looked at.
- [ ] Nothing in the world uses an id that is not in this game's config (the stud tile excepted).

## Mistakes that already happened

| What went wrong | Fix |
|---|---|
| The pipe that collects the chutes ran along the cliff's foot, across the lower half of every mouth. The reference game's designer: *"there is a horizontal pip covering the enterance of the pipe it looks bad"*. | The collector runs level with the mouths, 34 studs out over the lobby; each mouth is a short straight pipe into its side with a real joint (skins cut, a collar on the seam). From the field a mouth is a clear dark tunnel. |
| Fences and a seeded scatter round each field looked thin. The designer asked for Fight for Animals' huge walls *"with models in the floor up against the wall"* and walls round the lobby. | Huge themed walls up both sides of every zone and round the lobby, and the edge strip of big and small pieces against them. The plots' pen fences stayed. |
| The kit's pieces take no raycasts, so the camera clamp never saw the mouths or the walls and swung behind them. | An unseen collider along every wall's face, and a `CamStop` part across each field's front edge (`CanCollide false`, so the ball still rolls into a mouth). |
| Fight for Animals' glass ice and waterfalls were see-through. | Made opaque here; lava falls are `Neon`. |
| The Desert's natural arch read as a gate with a bar across its top. | Dropped. |
| The hamster wheel stood side-on, and its tread hid the runner. | Turned face-on, its stand's A-frame on the outer side only. |
| The cannon's board at the plot's corner sat under the HUD buttons at 1920 x 1080 and touched the edge on 4:3. | Moved to plot (-22, 32), inside half the screen's width from the home camera. Check every board from the home camera at the five sizes. |
| A plot 110 deep had no room for a giant (14.6 studs long) behind the pen. | 124 deep. |
| The first world was over 150K triangles. | Fence bays 10 studs with plain posts, pipe ribs every 12 studs, unbevelled cliff rocks, cliff tiles only out to ±264 with plain rock beyond, no sunflowers in the lobby's side rows. |
| The roll-up props showed as grey boxes on the ball. | A separate prop piece (`prop_bale`, 68 triangles): the hay bale closed on every side with its middle at its origin, because on a ball every face shows. |
| The shops' rings never fired. A tall avatar's root sits about 9 studs up, over the old limit of 8. | The rings use the wheel's height window. Test every ring with a tall avatar. |
| Walking into the wheel's ring was refused every time: the server's copy of a walking player is up to about 7 studs behind. | A refused start waits up to 1.5 s (a config number) for the server to see the player in the ring. |
| The words on a shop's sign sat under its shadow. | `ZIndexBehavior Sibling` on the sign's `SurfaceGui`. |
| Positions sent for the herd broke past ±2,048 studs once the hill grew. | Sent relative to each field's origin. A long world needs every packed position to be local. |
| Studio's template Baseplate and SpawnLocation buried the lobby. | Removed in the place and again at server start. |
| Each zone's pipes down its cliff stand like silos seen from the zone below. | Seen and left as they were; plan where a down-pipe shows before building one. |
| Lag in a stampede (hundreds of animals moving at once). | Made near the camera only, a few a frame, ahead of time; far and behind ones moved less often; clips on the 12 nearest (see How to make it, 6). |
| Frame rates read in Studio were 15 fps every time. | Studio was behind other windows; never judge a frame rate that way. |
| Pieces flickered where two faces met (Unbox An Animal). | The kit's `zfix` runs on every build, and z-fights left must be 0. |
