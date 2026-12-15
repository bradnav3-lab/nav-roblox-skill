# art/: the scripts that make models, world pieces, pictures and sounds

`new_game.sh` copies this folder into a new game's `art/`. Every model comes from one of these scripts and a spec,
never by hand. Blender scripts run headless through `tools/one_blender.sh` (two jobs at most at once, one render at a
time, never a video). Run everything from the game project's root.

## `animals/`: block and Meshy animals ([14](../manual/14-models-block.md), [15](../manual/15-models-meshy.md), [16](../manual/16-studs-color-texture.md))

| File | What it does |
|---|---|
| `make.sh <id>` | One block animal start to finish: spec, build, check sheet |
| `meshy.sh <id>` | One Meshy animal start to finish: clean colours, build, check sheet |
| `blockkit.py`, `blockops.py` | The spec kit: a `make_spec.py` lays bricks with it and writes `specs/<id>.json` |
| `build_block_pet.py` | The block builder: one spec in, one skinned, studded animal out (GLB, .blend, textures) |
| `build_meshy_pet.py` | The Meshy builder: Meshy's mesh kept whole, flat bright colours, studs baked, modelled eyes, its own soft bones, the stretch and turn checks |
| `clean_texture.py` | Cleans a Meshy texture into a few flat bright colours and writes its palette grid |
| `palette.py` | The palette grid: every face's colour laid on a 256 palette picture through a second UV map |
| `eyekit.py`, `find_eyes.py` | Modelled eyes (ball, lids, rim, iris) and where Meshy painted the eyes |
| `back_check.py`, `piece_check.py` | One-sided sheets whose backs show; loose shells that drift off |
| `render_block_sheet.py`, `render_meshy_views.py`, `render_ruler.py`, `render_face_sheet.py` | The check pictures: four views, rulers, every face expression |
| `blockanim.py`, `meshy_clips.py`, `check_clips.py`, `*/anims.py` | Clip helpers the builders import. **Clips are taught in [`../../vfx-sfx-animation/SKILL.md`](../../vfx-sfx-animation/SKILL.md)** |
| `chick/`, `big_stomp/`, `peacock/` | Examples: a Common block herd animal, a block giant (an alpha), a Meshy animal's files |
| `concepts/` | Concept briefs and prompts for Meshy animals, and the style picture Codex matches (replace it with your user's reference if they gave one) |
| `mutations/` | The six mutation looks, each its own model: `mutate.py`, `mutkit.py` (add-on pieces), `mutpat.py` (textures), `palettes/`, `batch.sh`, `look.sh`, review and upload scripts |
| `roblox/` | Into Roblox: `to_roblox.sh <id> <PartName>` exports the FBX, uploads it, reads the rest bones in the lab place, converts and uploads the clips, and writes the ids into `config/animals.json` |

## `kit/` and `world/`: world pieces, walls and the stud materials ([17](../manual/17-world-and-maps.md), [16](../manual/16-studs-color-texture.md))

| File | What it does |
|---|---|
| `kit/studkit.py` | The mesh kit every world piece is built with: boxes, bars, lathes, hulls, voxels, vertex colours, FBX export |
| `kit/variants.py` | The stud MaterialVariants (`GAME_Studs`, `GAME_Studs2`, `GAME_Studs4`, `GAME_StudsMetal*`) from the public stud tile |
| `kit/tex/` | `stud_color.png` and `stud_normal.png`, the stud tile's pictures for previews and baking |
| `world/pieces.py` | Every world piece as a function: the plot, wheels, fences, balls, lobby, shops, each zone's dressing, pipes, the guide's chevrons |
| `world/walls.py` | The huge themed walls (three looks a zone) and the crags that stand against them |
| `world/curves.py` | The chute's pipe curves, from the same numbers the game uses |
| `world/build.py` | Builds the world packs, one FBX a pack, with each piece's triangle count |
| `world/sheet.py`, `world/shot_scene.py`, `world/cannon_shot.py` | Pictures to judge pieces and layouts before uploading |
| `world/upload.py` | Uploads each changed pack as a Model and writes its id into `config/world.json` |
| `world/install_kit.py` | Prints the Luau that loads every pack into `ReplicatedStorage.GAME_WorldKit` |

## `gui/` and `store/`: picture processing and prompts ([12](../manual/12-pictures-with-codex.md), [13](../manual/13-store-art.md))

| File | What it does |
|---|---|
| `gui/tools/process.py` | Turns Codex's raw pictures (an object on one flat key colour) into clean transparent PNGs |
| `gui/tools/process_mut.py` | Cuts the mutation sheets into twelve portraits |
| `gui/tools/render_items.py` | Renders shop items as references for Codex's tiles |
| `gui/prompts/`, `store/prompts/` | The prompts that made the reference game's interface pictures and store art |
| `store/Montserrat-Black.ttf`, `store/OFL.txt` | The one font, with its licence (SIL Open Font License, free to share) |

## `lab/`: the animal lab ([14](../manual/14-models-block.md))

`make_lab.py` writes an empty local place where new art is tried before the real place.

## `sound/`: shaping and uploading sounds ([19](../manual/19-sound-and-music.md))

| File | What it does |
|---|---|
| `sound/game/manifest.json` | The list of game sounds, written before any take is made |
| `sound/game/level.py` | Shapes the takes by the manifest (trim, fade, loudness). Generates nothing |
| `sound/game/upload.py` | Uploads the shaped sounds and writes `src/shared/GameSounds.luau` |
| `sound/ui/` | The ten finished interface sounds, their manifest, and `fetch_and_level.py` |
