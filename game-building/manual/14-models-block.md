# 14. Block models: animals made of bricks, block giants, mutation looks, and the things that are not animals

Every animal in Roll Up Animals was made by a Python script from a spec, built headless in Blender, checked by
script, uploaded through Open Cloud and loaded by the game before anyone sees it. Nothing was sculpted or fixed by
hand. This chapter covers the block route: small studded bricks on a quarter-stud grid, grouped into rigid parts with
one bone each, so nothing ever bends or stretches. Herd animals (Common to Epic), the hamster, most giants, a third of
the rare animals and all six mutation looks of every animal came out of it. The Meshy route for sculpted animals is
[15-models-meshy.md](15-models-meshy.md); how studs, palette colours and eyes are put on both kinds is
[16-studs-color-texture.md](16-studs-color-texture.md). Clips (Idle, Walk, Reveal and the rest) are written in the
same build, but they are taught in the effects and animation part: [`../../vfx-sfx-animation/SKILL.md`](../../vfx-sfx-animation/SKILL.md).

## Rules (always)

1. **Every model comes from a script and a spec.** A block animal is `art/animals/<id>/make_spec.py` (its bricks)
   plus `art/animals/<id>/anims.py` (its clips), built by `art/animals/build_block_pet.py`. Never sculpt, never edit a
   mesh in Blender's window and save it, never use Studio's Import 3D. Any animal can then be rebuilt from its files.
2. **Blender runs only through `tools/one_blender.sh`:** at most two Blender jobs at once across every session, one
   render at a time, never a video (the Mac it was built on has 8 GB; six renders at once froze it). Use the Blender
   MCP only when the user already has Blender open with its add-on. Never hold the Studio lock while in Blender.
3. **Studs are never modelled.** They are baked into the texture from the stud tile
   ([16](16-studs-color-texture.md)).
4. **A mutation is its own model, never a tint.** Every texel is repainted and real pieces are built onto the body;
   the eyes keep their colours and every clip still plays. No Neon, lights, bloom or halo over the head on a look.
5. **Rig and skin is the last step of the build, and it is only bones and weights:** one bone per part at its joint,
   every vertex of a part held 100% by that part's bone. Clips are made in the same run but belong to
   [`../../vfx-sfx-animation/SKILL.md`](../../vfx-sfx-animation/SKILL.md).
6. **Nothing stretches, sinks or floats.** `check_clips.py` must print 0 faults for every animal and every look
   before upload.
7. **Nothing is oversized.** An animal stands exactly its height (its rarity's, or its own `stands`) at scale 1, in
   the field, on the ball and in the pen. `tools/gen_animals.py` refuses an upload whose height is off by more than
   0.02 studs.
8. **Budgets are rules.** The builder's `BUDGET` line must say `ok` for triangles, texture size and height.
9. **Uploads only through Open Cloud** ([03](03-uploads-open-cloud.md)). Ids are written by
   `tools/gen_animals.py --collect` into `config/animals.json`, and `src/shared/AnimalAssets.luau` is generated from
   it: never typed, never edited by hand, never another game's ids.
10. **New art is tried in the lab place first** (`art/lab/animal_lab.rbxlx`), never straight in the real place.
11. **Nothing is shown before it is loaded.** The game fetches and preloads every model and clip; an animal not in
    yet is drawn as a grey stand-in, never popping in half-textured.
12. **Original designs only.** Real animals drawn as our own toy, or invented creatures. Keep clear of any film's,
    show's or game's character in shape, colour and clothes (a tyrannosaur that is not green, purple or grey; a wolf
    that is blue with a scarf, no eyepatch).

## The look (default, a reference overrides it)

**The block standard** (Unbox An Animal's Penguin, which its designer called *"beautiful perfect"* and made the
standard for every block animal): small studded bricks on the quarter-stud grid (one brick is 0.25 stud). Tiny and
top-heavy: the head as big as the body or bigger, stub legs. A block face: big dark eyes, each with two white shine
squares, pink cheek blocks, a tiny mouth. Two to four colours with a lighter belly, and one prop at most (an eggshell
cap, a bell, a bandana). Curves are made by stepping bricks. Every surface is studded, one stud per brick face. It
must read as a toy that came alive, the same toy line as the world ([16](16-studs-color-texture.md)).

**Parts.** Rigid blocks, one joint each: `Body`, `Head`, legs or feet and wings as mirrored pairs (`LegFL`/`LegFR`,
`WingL`/`WingR`), `Tail`, ears, and the prop if it moves. Few parts; a giant gets *"no more parts or mini blocks ...
same feel just bigger"* (the reference game's designer).

**How tall** (a player is about 5.5 studs; nothing stands over 45 studs in a pen):

| Kind | Stands (studs) | Bricks tall | Triangles at most | Texture | Studs per brick face |
|---|---|---|---|---|---|
| Common herd | 2.5 | 10 | 350 | 512 | 1 |
| Uncommon herd | 3.5 | 14 | 500 | 512 | 1 |
| Rare herd | 5 | 20 | 800 | 512 | 1 |
| Epic herd | 7 | 28 | 1,200 | 512 | 1 |
| Block giant (alpha, Legendary, Mythic) | 12 to 13 | 26 to 35 | 3,000 | 1024 | 2 (`studs=2`, smaller studs) |
| Block giant, Secret or Divine | 15 to 16 | 26 to 35 | about 3,800 | 2048 | 2 |
| Rare spawn, ball size 1 / 2 / 3 / 4 (`rare: n`) | its own `stands`, 3 to 8 | its own | 600 / 800 / 1,000 / 1,400 | 512 | 1 |
| Hamster helper | 2.5 | 10 | 350 | 512 | 1 |

The heights live in `config/economy.json` (`rarities[].stands`, `alphas.stands`, `rare.animals[name].stands`,
[06](06-economy-and-numbers.md)); a giant's or a rare spawn's spec repeats its `stands` so the builder can check it.

**As built, the Farm's four** (each the reference for its rarity, see `references/models/`):

| Animal | Rarity | Height | Triangles | Palette strips | Prop | Bones |
|---|---|---|---|---|---|---|
| Chick | Common | 2.5 | 316 of 350 | 12 | eggshell cap | 10 |
| Piglet | Uncommon | 3.5 | 438 of 500 | 11 | mud splash | 11 |
| Sheep | Rare | 5 | 634 of 800 | 14 | gold bell | 12 |
| Cow | Epic | 7 | 772 of 1,200 | 16 | red collar and gold bell | 12 |

**Block giant or Meshy?** A giant is a block giant when a part must swing further than a Meshy skin's soft bones may
turn (head 10, leg 8, tail 8 degrees) or must come off the body: Big Stomp's three-piece trunk, the Pinwheel Ostrich's
spinning tail, the Yo-Yo Chameleon's yo-yo on a string, the Snowball Yak's rolling snowball, the Sunroller's sun.
Jointed bricks swing as far as they like and never stretch. Otherwise a sculpted Meshy animal is worth it
([15](15-models-meshy.md)). Big Stomp: 12 studs, 1,276 triangles of 3,000, texture 1024, 35 bricks tall, no credits.

**The six mutation looks** (each its own model, built from the finished animal by script):

| Look | Its texture | Its pieces |
|---|---|---|
| Golden | gold all over, the markings in darker gold | a crown, gold bands |
| Frozen | ice blue with frost | icicles and crystals |
| Lava | dark basalt with glowing cracks (on an animal that is already rock and ember, "molten": orange-gold with black crust plates) | obsidian spikes, drips |
| Storm | slate with lightning veins | storm clouds, bolts |
| Rainbow | hue bands round the body | prism spikes |
| Galaxy | nebula purple and pink with stars | stars, a planet ring (never a halo over the head) |

A look keeps the animal's eyes, its surface detail and its rig, so every plain clip plays on it. A herd look's texture
is 512 and a giant's 1024, with a roughness map (and for Golden and Galaxy a metalness map) at half that size. Its only movement of its own is a quiet particle effect added in the game (Roblox's built-in
`rbxasset://textures/particles/sparkles_main.dds`, LightEmission 0.3, a few a second). As built: Chick looks 426 to 929
triangles, Piglet 654 to 1,691, Cow 1,062 to 1,913, Big Cluck (Meshy) 4,451 to 5,231. Six looks for 89 animals is
534 models: they are loaded by zone (Loading, below).

**Things that are not animals**, each one script and one spec:

| Thing | How it was made | Where |
|---|---|---|
| The ball | 12 looks at one size, sized by code in the game; stud relief from the stud tile | world kit, [17](17-world-and-maps.md) (`art/world/`) |
| The hamster wheel | 10 tiers at one size, studded, each its own colours | world kit, [17](17-world-and-maps.md) |
| Cannon, chute pipes, POP pad, pen fences, shops, boards | kit pieces with the stud materials | [17](17-world-and-maps.md) |
| The hamster helper | a block animal like any other (spec, clips, six looks), 2.5 studs | this chapter |
| Eggs | another of the designer's own games' built eggs (56, then 59), copied as files and uploaded again as this game's, never their ids; smooth and studded, growing to about 100 studs for the rarest | an egg script of the game's own (below) |

## How to make it

### 0. Once per game

`new_game.sh` copies everything below into the game project. Paths are relative to the game's root.

| File | What it is |
|---|---|
| `art/animals/blockkit.py`, `blockops.py` | the spec kit and how boxes become bricks |
| `art/animals/build_block_pet.py`, `palette.py`, `blockanim.py` | the builder, the palette grid, the clip helpers |
| `art/animals/check_clips.py`, `back_check.py`, `render_block_sheet.py`, `make.sh` | checks, the check picture, the one-command run |
| `art/animals/roblox/` | `to_roblox.sh` and its steps: `export_pet.py`, `rest.py`, `to_roblox_pet.py`, `pet_kfs.py`, `upload_clips.py`, `lab_test.py` |
| `art/animals/mutations/` | `mutate.py` (with `mutkit.py`, `mutpat.py`, `palettes.py`, `palettes/*.json`), `batch.sh`, `look.sh`, `one_look.sh`, `render_mutations.py`, `review.py`, `sheet.py`, `drift_check.py`, `reveal_lift.py`, `upload_looks.py`, `fit.json` |
| `art/animals/chick/`, `art/animals/big_stomp/` | **examples:** a Common herd animal and a block giant (spec and clips). Copy one to start; delete them when the game has its own |
| `art/kit/tex/stud_color.png`, `stud_normal.png` | the stud tile the bake reads (420 x 420) |
| `art/lab/make_lab.py` | writes the lab place |
| `tools/one_blender.sh`, `tools/kfs.py`, `tools/gen_animals.py` | Blender slots, KeyframeSequence writer, the ids collector |

It also needs, from other chapters: `tools/opencloud.py` ([03](03-uploads-open-cloud.md)), `tools/studio_mcp.py` and
`tools/studio_lock.sh` ([02](02-studio-and-sync.md)). On the computer ([01](01-setup-and-keys.md)): Blender at
`/Applications/Blender.app` (or set `BLENDER` to another binary), and `/usr/bin/python3` with PIL for the spec
previews and the review pictures.

`tools/gen_animals.py` reads `config/roblox.json` (`animals_file`, default `config/animals.json`) and these parts of
`config/economy.json` to know each animal's rarity and height:

| Key | Used for |
|---|---|
| `rarities[]`: `{id, stands}` in order Common, Uncommon, Rare, Epic, then Legendary, Mythic, Secret, Divine | a herd animal's height: `zones[].herd[i]` is `rarities[i]` |
| `zones[]`: `{id, herd: [4 names], alpha, legendary, mythic, secret, divine, rare: [names]}` | which zone and slot a name is |
| `alphas.stands` | an alpha's height (an Epic tagged ALPHA) |
| `rare.animals[name]`: `{rarity, stands}` | a rare spawn's own rarity and height (optional) |
| `hamsters`: `{species, stands}` | the helper (optional) |
| `mutations[]`: `{id}` | the look names (Golden, Frozen, Lava, Storm, Rainbow, Galaxy) |

Names there are the animal's part name (`Chick`, `BigStomp`); the folder `art/animals/<id>` is snake case
(`big_stomp`). Make the lab once: `python3 art/lab/make_lab.py`, then open `art/lab/animal_lab.rbxlx` with the
Studio MCP's `open_place` ([02](02-studio-and-sync.md)).

### 1. The spec

Copy `art/animals/chick/make_spec.py` (a herd animal) or `art/animals/big_stomp/make_spec.py` (a giant) to
`art/animals/<id>/make_spec.py`. Its docstring comes first: what it is, its real-animal feature, its one prop, its
special move, and "our own design". The docstring becomes the spec's note.

```python
from blockkit import Spec
s = Spec("chick", "Chick", "Common", __doc__, {
    "yellow": "#FFD43A", "cream": "#FFF0B0", "orange": "#FF8C1A",
    "eye": "#0E1222", "shine": "#FFFFFF", "pink": "#FF9DB8"},      # the palette, in strip order
    grad={"yellow": ["#FFCC2E", "#FFE061"]})                        # a strip that runs dark to light, bottom to top
s.part("Body", None, [0, 0, 1])          # name, parent, joint (bricks)
s.part("Head", "Body", [0, 0, 4])
s.parts2("FootL", "Body", [2, -1, 1])    # FootL and its mirror FootR
s.box("Body", -3, -3, 1, 3, 3, 4, "yellow", round=1)
s.paint("Body", -2, -3, 1, 2, -2, 4, "cream")          # repaint bricks already laid
s.sym("FootL", 1, -4, 0, 3, 0, 1, "orange")            # a box and its mirror on the paired part
s.box("Head", -4, -4, 4, 4, 3, 9, "yellow", round=1)
s.eyes("Head", 1, 6, 2, 2, -4)                         # two eyes 1 brick from the middle, 2 x 2, on the face at y = -4
s.cheeks("Head", 2, 5, -4)
s.save()
```

| Call | What it does |
|---|---|
| `Spec(id, name, rarity, note, colors, res=512, studs=1, glow=None, lid=None, grad=None)` | the animal; `colors` name to hex, in palette order; `res` texture size; `studs=2` for a giant; `lid` a colour name when the fur round the eyes is the wrong lid colour (a panda's patches) |
| `part(name, parent, joint)`, `parts2(nameL, parent, joint)` | a rigid part and its joint; `parts2` makes the L and R pair |
| `box(part, x0, y0, z0, x1, y1, z1, color, round=0..3, ball=False)` | fills bricks; half open; a later box replaces earlier bricks; `round` knocks off edges, `ball` makes an ellipsoid |
| `sym`, `psym` | `box` and `paint` with the mirror on the paired part |
| `paint`, `erase` | recolour or remove bricks already laid |
| `eye`, `eyes(part, x_in, z0, w, h, y)`, `cheeks(part, x0, z0, y)`, `decal` | the face (eyes get their two shine squares and a lid automatically) |
| `s.d["giant"] = True`, `s.d["stands"] = 12`, `s.d["brick"] = 12 / 35.0` | a block giant: its budget, its height, its brick size |
| `s.d["rare"] = n`, `s.d["stands"] = h` | a rare spawn of ball size n (1 to 4) and its height |

Units are bricks: +x is the animal's left, -y its front, z up, feet on z = 0 (the save fails otherwise). Build at real
size, so 10 bricks is a 2.5-stud Common. Draw the flat preview without Blender:

```bash
SPEC_ONLY=1 art/animals/make.sh <id>      # writes art/animals/specs/<id>.json and art/animals/<id>/out/preview.png
```

Look at the preview before building. **Eyes must be whole bricks on a flat face:** a rounded head cuts its own corners
off, and the builder prints `NO LID` for an eye with no brick in front of its lid (square the face behind the eyes with
a box). A part that slides out of another is laid after it and reaches inside it.

### 2. The clips file

The builder needs `art/animals/<id>/anims.py` (`CLIPS = [("Idle", frames, fn), ("Idle 2", ...), ("Walk", ...),
("Stuck", ...), ("Reveal", ...)]`, alphas also Wake, Warn, Kick, Flee). Copy the Chick's or Big Stomp's to start. How
to write clips is in [`../../vfx-sfx-animation/SKILL.md`](../../vfx-sfx-animation/SKILL.md). Clips beyond the five are
named in `art/animals/<id>/clips.json` (`{"Flee": [true, "Movement"]}`: loops, priority).

### 3. Build: shape, colour, studs, then rig and skin

```bash
art/animals/make.sh <id> [Clip:frame ...]     # spec, build, then out/sheet.png with those clip frames
```

It runs `PET=<id> tools/one_blender.sh -P art/animals/build_block_pet.py` (env `RES`, `RELIEF` default 2.0) and
prints three lines to read:

- `BUDGET <id> tris 316 of 350 ok; texture 512 of 512 ok; height 2.50 studs, its rarity stands 2.5 ok; palette 12 strips`
- `PALETTE ...` (the strips laid)
- `RESULT <id> bricks ... tris ... parts ... clips [...] glb ... MB`

In order, the builder: fills the bricks; skins only the faces you can see, merged into big rectangles; lays every face
on its colour's strip of the palette grid; bakes the one final texture (Cycles, 8 samples, CPU: the palette colour
times the stud tile, one stud per brick face, plus a tangent normal map); sets the material matte (roughness 0.55);
then **rigs and skins last:** one bone per part at its joint, every vertex weighted wholly to its part's bone. Then it
adds the blinks to every clip that does not move the lids itself, plays `anims.py` and sets every frame down on its
lowest corner. It writes into `art/animals/<id>/out/`: `<id>.glb`, `<id>.blend`, `<id>_color.png`, `<id>_normal.png`,
`<id>_palette.png` and `.json`, and `<id>_glow.png` if the spec has `glow`. Change the shape only in the spec and build
again: the rig is rebuilt from it every time.

### 4. Check

```bash
tools/one_blender.sh -b -P art/animals/check_clips.py -- <id>     # must print 0 faults
tools/one_blender.sh -b -P art/animals/back_check.py -- <id>      # only if it has thin one-sided sheets
```

`check_clips.py` fails a clip if Idle, Idle 2 or Walk do not loop exactly, anything sinks or floats, a part snaps
more than 75 degrees or 1.5 studs in a frame, any edge stretches more than 1%, the animal stands taller than 1.12 times
its rest size along the way it is tipped, or Stuck drops below its base. Then look at `out/sheet.png` (four views and
the frames you asked for). Keep any wag slower than about `sin(f * 0.9)` or it strobes at 30 frames a second.

### 5. Into Roblox

```bash
art/animals/roblox/to_roblox.sh <id> <PartName>      # e.g. to_roblox.sh big_stomp BigStomp
```

What it does, in order:

1. `export_pet.py` writes `art/animals/<id>/roblox/<id>.fbx` in rest pose: Roblox reads FBX units as centimetres, so
   the scale is 1/100 (1 cm = 1 stud); the Palette UV map is removed so Roblox gets one UV set; textures are embedded.
2. `python3 tools/opencloud.py upload <fbx> Model <PartName>` (it must print the new id as its last line) writes
   `roblox/model_id`. Roblox makes one skinned MeshPart with a SurfaceAppearance and a Bone for each part. **An upload
   that failed or timed out may still have been made:** look in the creator's asset list before sending it again.
3. `rest.py <id> Edit` loads the model in the lab under `tools/studio_lock.sh` and writes `roblox/rest.json` (its
   bones as Roblox has them). `READ_IN_PLACE=1` reads in the real place without ever parenting the copy.
4. `to_roblox_pet.py` converts each clip to bone Transforms; it must print `rest position mismatch (studs): 0.0`. It
   writes `anims.json` and `meta.json` (walk speed, reveal length).
5. `pet_kfs.py` (with `tools/kfs.py`) writes KeyframeSequence `.rbxmx` files; `upload_clips.py` uploads them as
   Animations into `roblox/anim_ids.json`, skipping clips whose file has not changed.
6. `python3 tools/gen_animals.py --collect` writes `config/animals.json` and `src/shared/AnimalAssets.luau`.
   `python3 tools/gen_animals.py --check` exits 1 when the module is out of date. Sync the module into Studio
   ([02](02-studio-and-sync.md)).

Then see it in the lab at game size beside a 5.5-stud block (`references/models/block-farm-four-beside-5.5-stud-block.jpg`),
then in the game beside a player and beside its portrait ([12](12-pictures-with-codex.md)).

### 6. Mutation looks

```bash
art/animals/mutations/batch.sh <id> [<id> ...]     # six looks each, reveal_lift, then mutations/review/<id>.png
tools/one_blender.sh -b -P art/animals/check_clips.py -- <id>:Golden     # each look, 0 faults
tools/one_blender.sh -P art/animals/mutations/drift_check.py -- <id>     # no piece leaves its skin or goes underground
python3 art/animals/mutations/upload_looks.py <id>                        # writes art/animals/<id>/mutations/ids.json
python3 tools/gen_animals.py --collect                                    # looks = {Golden = {model, tris, reveal?}, ...}
```

`mutate.py` takes the finished animal (its `.blend`), repaints every texel from the look's palette
(`mutations/palettes/<Mu>_palette.json`, the authority; `python3 art/animals/mutations/palettes.py` redraws the PNGs),
builds the look's pieces where `mutkit.py` finds room, keeps the eyes and the bones, and exports an FBX per look.
`reveal_lift.py` gives a look its own `Reveal<Mu>` where the plain Reveal would push a piece under the ground (the
batch runs it). `fit.json` holds an animal's own corrections only where the rules get one wrong (`drop` a piece,
`molten` Lava, `hat`); the copy has two examples. Look at `mutations/review/<id>.png` (front row, back row) before
uploading. `gen_animals.py --collect` refuses an animal with some looks but not all six.

### 7. Loading in the game: nothing shown before it is loaded

The recipe Roll Up Animals' server and screens use (write it in the game's own code, [04](04-project-and-code.md)):

- **Server, at start:** for every animal in `AnimalAssets`, `InsertService:LoadAsset(id)` with up to 3 tries. Find
  the MeshPart named the animal's part (it must have a SurfaceAppearance), anchor it, turn off
  CanCollide/CanTouch/CanQuery, make it Massless, give its AnimationController an Animator, and **set
  `mesh.PivotOffset = CFrame.new()`**: the upload's pivot is a quarter turn off (Blender is Z-up), and without this
  every animal lies on its side. Set `PrimaryPart` and a `Height` attribute, and keep it in
  `ReplicatedStorage.GAME_Animals`. Set the folder's `Done` attribute when all are in, and list failures in `Missing`.
- **Looks** load after the plain animals, named `<Animal>@<Mutation>`. A look's mesh is bigger, so it hangs, welded,
  from an unseen `Root` part the size of the plain mesh, placed so its root bone sits on the plain one's: every view
  then places a look exactly as the plain animal. `LooksDone` and `LooksMissing` as above.
- **Screens** preload (`ContentProvider:PreloadAsync`) the models and their Animations before drawing a herd or a pen.
  A look is preloaded only for the zones the player can reach (about 1.3 MB a look; all of them would be about 500 MB
  on a phone), and any other one is loaded the moment it is needed. Anything not in yet is a grey stand-in. A clone
  put in by hand shows grey for a few seconds while textures come: that is why the game preloads.
- In the field, clips play only on the 12 animals nearest the camera within 75 studs; the rest stand in rest pose
  (ask [17](17-world-and-maps.md) and the VFX part for the frame budget).

- **A model reaches a screen before all its parts do** (with streaming on, or in a big model). Anything done to a
  model as it arrives (hide another crew's boss, colour it, collect its parts) is done to each part as it arrives
  too, through `DescendantAdded`: Fight for Animals hid a boss when its model came, missed its late parts, and the
  boss flashed onto other crews' screens.
- **Fetch what a reveal could show before it starts.** Fight for Animals asks for the area's animals at the start of
  a fight, the likeliest first, and holds the rolled one the moment the roll arrives. A reveal still waiting holds on
  a moment that can loop (the luck total throbbing), capped on the real clock (20 s there), never on the scene's.
  Its first fallback cracked the egg again every 0.45 s for 12 s of scene time, which at Studio's 15 frames a second
  ran a whole minute.
- **Test the late path with a switch:** Workspace `SlowLoad` (seconds, read on the client) keeps every model "not
  here yet" that long.

The round-four play loaded all 89 animals and their looks, 617 models, in 3 seconds.

### Eggs and other props from another game

Roll Up Animals reused another of its designer's games' built eggs because the designer asked for exactly them: a
script copied each egg's GLB and textures out of that game's folder (only read), and another uploaded them again as
this game's models. Never copy that game's asset ids, and never write in its folder. A game without such a request
builds its eggs and props as kit pieces ([17](17-world-and-maps.md)) or as a block spec here.

**Props are joined like animals** (Rox World's rule for every model): each piece grows out of, or sinks into, the
piece under it; nothing floats a hair above a surface or just rests on it, small pieces included. Details are centred
by measuring, never by eye, and a script measures how deep each joint sinks before close-ups are rendered from all
round. A tool held in the hand has its head in the swing's plane, turned about 30 degrees toward the camera so its
shape reads from behind the player.

A picture of a thing that exists as a model (an egg in a shop window) is a render of that model, not a painting, so
the window and the world match exactly (Fight for Animals' eggs).

## References

All in [`../references/models/`](../references/models/README.md):

- `block-farm-four-beside-5.5-stud-block.jpg`: the Chick, Piglet, Sheep and Cow beside a player-sized block in the lab.
- `block-chick-render-sheet.jpg`, `block-chick-spec-preview.png`, `block-chick-face-eyes-studs-close-up.jpg`: one
  Common from preview to render, and its face up close.
- `block-giant-big-stomp-render-sheet.jpg`, `block-giant-big-stomp-spec-preview.png`: a block giant.
- `farm-field-block-herd-from-ball.jpg`: the block herd at real size in the field, from the ball.
- `mutations-cow-six-looks-front-back.jpg`, `mutations-big-cluck-six-looks.jpg`, `mutations-in-game-herd.jpg`: the six looks.
- `ball-twelve-looks.jpg`, `wheel-tiers.jpg`, `egg-on-pop-pad-in-game.jpg`: things that are not animals.
- Example files: `art/animals/chick/`, `art/animals/big_stomp/`, `art/animals/mutations/fit.json`.

## Before calling it done

- [ ] `make_spec.py` starts with what the animal is, its prop and its move, and says it is our own design.
- [ ] The preview was looked at; no `NO LID` line; feet on z = 0.
- [ ] `BUDGET` says ok for triangles, texture and height; the palette has two to four main colours and a lighter belly.
- [ ] `check_clips.py`: 0 faults (and `back_check.py` under about 1% if it has thin sheets).
- [ ] `out/sheet.png` was looked at, front, side, back and the special move.
- [ ] Six looks built; each look passes `check_clips.py`; `drift_check.py` shows nothing underground; the review
      picture was looked at.
- [ ] `to_roblox.sh` printed `rest position mismatch (studs): 0.0`; the model and every clip uploaded once.
- [ ] `python3 tools/gen_animals.py --check` is up to date and the module is synced.
- [ ] Seen in the lab at game size beside a 5.5-stud block, then in the game beside a player and its portrait.
- [ ] In play, the console is clean and the folder's `Missing` and `LooksMissing` are empty.

## Mistakes that already happened

- **Every animal lay on its side** the first time it loaded: the upload's pivot is a quarter turn off the mesh. The
  loader now sets `PivotOffset` to identity.
- **The Chick's Stuck and Reveal feet hung below its height, and the Piglet's Reveal legs snapped 77 degrees in one
  frame.** Both failed `check_clips.py`; both clips were rewritten until 0 faults.
- **Nine looks put a piece under the ground in their Reveal** because a later batch left out `reveal_lift.py`. The
  looks step now lifts by itself before its working files are deleted.
- **The Piglet's Frozen icicles went 0.17 studs into the ground** when its Idle snuffled low: `fit.json` drops them.
- **Lava on the Volcano's animals read as more of the same** (they are rock and ember already): `fit.json`
  `"molten"` turns the look inside out for them.
- **The Bookshell Ancient's top book had to stand upright:** a flat book opening upward passed 1.12 times its rest
  height, the check's limit.
- **The Sunroller's smooth dome was 5,700 triangles:** the shell became stepped tiers. Rounded boxes also cost fewer
  triangles than true balls (the Snowball Yak's coat).
- **A piece left hidden in Blender came into Roblox at the origin** (BreedASlime): unhide every object before export.
- **Clones put in by hand showed grey for a few seconds:** the game preloads; a test that clones by hand must wait too.
- **Glow masks were built but never uploaded,** so the glowing marks never showed. Either upload the mask and set
  `SurfaceAppearance` emissive in Edit, or leave glow out of the spec.
- **Look-alikes:** Big Chomp, Big Huff and Big Rumble were each kept clear of a famous film or game character by
  colour and clothes; the Cinder Fox's marshmallow in its mouth read like a cigarette and was dropped.
- **Dark browns read near black and lemon gold reads olive under sky light:** use warm browns (`#704632` to `#9E5C34`)
  and amber-gold ([16](16-studs-color-texture.md)).
