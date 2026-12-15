# 15. Meshy models: sculpted animals, from a concept picture to a clean, studded, rigged model

Some animals are worth a sculpted shape that bricks can't give: a giant's barrel chest, a peacock's fan, a lion's mane.
For those, Roll Up Animals drew one concept picture with Codex, had Meshy turn it into a low-poly model (one call, 15
credits), and then threw away everything about it that did not meet the toy standard. In Blender, by script, the model
was kept whole, its colours sorted into a few flat bright ones, studs baked over it, modelled eyes put in, and its own
soft bones added, never Meshy's rig. Every build measures the stretch on every frame and fails past the limit. This
chapter is that route. The block route, the shared steps into Roblox and the mutation looks are in
[14-models-block.md](14-models-block.md); the colour, stud and eye rules both routes share are in
[16-studs-color-texture.md](16-studs-color-texture.md). Clips are taught in
[`../../vfx-sfx-animation/SKILL.md`](../../vfx-sfx-animation/SKILL.md).

## Rules (always)

1. **Meshy only where a sculpted shape is worth it,** and only where nothing must swing past the soft bones' limits or
   come off the body (then it is a block giant, [14](14-models-block.md)). Herd animals stay block builds: hundreds
   stand in a field.
2. **Credits are the user's.** Spend without asking only if the user said so ([21](21-working-rules.md)), and as
   little as the job needs: write the list and the cost before a batch, use the cheapest setting that meets the
   standard, generate nothing the game will not use, and write every batch's count and cost in `PROGRESS.md`.
   When Meshy is out of credits, stop and say so. Never top up.
3. **One model at a time. Never send a call again that failed, timed out or is slow:** it may already be charged.
   Look for its result first (the task list, the task's status, the folder).
4. **Meshy's rig step is never used** (it only knows a human skeleton and put one on a four-legged lion). The animal
   gets its own soft bones in Blender.
5. **Kept whole.** The model is never cut into parts. Loose pieces may be dropped (Meshy's painted eyeballs), mirrored,
   moved or bound to a bone, never sliced.
6. **No stretching, measured.** 99.9% of the skin's edges must stay under 1.35 times their rest length on every frame of
   every clip, turns stay within head 10, leg 8 and tail 8 degrees, and no loose piece drifts more than 2.0 (on the
   animal 100 tall) off what it sits on. The build prints `FAULT` past any of them; a build with a fault is not
   shipped. Never raise a limit without looking at every animal.
7. **Recoloured flat and bright, with studs and modelled eyes** ([16](16-studs-color-texture.md)). Meshy's own soft,
   shaded painting never reaches the game.
8. **The concept picture is Codex's** ([12](12-pictures-with-codex.md)): one job, two tries at most, every raw kept,
   no words or digits in it, an original design.
9. Everything in [14](14-models-block.md)'s rules holds too: one script and spec per animal, Blender only through
   `tools/one_blender.sh`, uploads only through Open Cloud, nothing oversized, nothing shown before it is loaded.

## The look (default, a reference overrides it)

The designer's words, which are the standard: *"meshy for animals is fine if the animations are done perfectly and you
texture them with studs and recolor so that they are colored brightly and make sure the eyes are good ... and just no
stretching or weird animation looks"*.

- **Shape:** a chunky low-poly carved toy: big flat planes meeting at hard edges, a round barrel body, a friendly face
  with two big bright eyes on the open front of the head and nothing overhanging them. Legs set apart with space
  between, feet fully visible. One bold marking that reads from far off. Never furry, smooth or realistic.
- **Colour:** three or four main colours, every one flat, bright and crisp-edged, matte ([16](16-studs-color-texture.md)).
- **Studs:** small, baked over the curves: 0.25 to 0.4 of a stud across in the game.
- **Eyes:** modelled: a ball, an upper and a lower lid hinged at the corners, a rim, a painted iris; both irises look at
  one point in front of the animal. It blinks, glances, smiles, winks.
- **Movement:** a little, softly. Soft bones (Root, Chest, Head, a leg each, a Tail, plus Ears, Wings, Crest, Fan or
  Horns where it has them), each fading in over a wide band; clips turn them a few degrees. The body never rocks as one
  solid piece.

| | Giant (an alpha, a zone's Legendary to Divine creature) | Round-four rare spawn (Epic to Divine, 3 to 8 studs) |
|---|---|---|
| Stands | 12 to 16 studs (its rarity's height) | its own `stands` |
| Triangles | about 3,800 (3,100 body plus about 720 for the eyes) | about 3,000 |
| Texture | 1024; 2048 for Secret and Divine | 1024 |
| `studs_tall` | by rarity: Epic and Legendary 9, Mythic 10, Secret 11, Divine 12 | `max(4, round(stands))` |
| Stud size in game | 0.25 x stands / studs_tall: about 0.33 on a 12-stud alpha | about 0.23 to 0.27 |
| Clips | Idle, Idle 2, Walk, Stuck, Reveal; alphas also Wake, Warn, Kick, Flee; Legendary and up also Flee | Idle, Idle 2, Walk, Stuck, Reveal (Flee from Legendary up) |

**How many.** In round four the designer asked that *"1.5/4 will be blocky the others use meshy"*: of 32 new rare
animals, 12 were block (the small first slot of every zone, and a few second slots) and 20 were Meshy. Of the 16
earlier rare creatures and 8 alphas, most were block giants because their special part swings or comes off; the Meshy
ones were Big Cluck, the Mirage Jackal, the Forge Lion and the Amber and Ember Ancients.

## How to make it

### 0. What it needs

The files come with `new_game.sh` (paths relative to the game's root): `art/animals/build_meshy_pet.py` (with
`meshy_clips.py` and `eyekit.py`), `clean_texture.py`, `find_eyes.py`, `render_meshy_views.py`, `render_ruler.py`,
`render_face_sheet.py`, `piece_check.py`, `back_check.py`, `check_clips.py`, `meshy.sh`, `tools/codex_concept.py`, the
style picture `art/animals/concepts/style_ref_lion.jpg`, and the **example** `art/animals/peacock/` (`pet.json`,
`palette.json`, `clips.json`) with `art/animals/concepts/peacock.brief.txt` and `.prompt.txt`. The Peacock's Meshy
model is not included; its files show what yours will look like.

On the computer ([01](01-setup-and-keys.md)): the Codex CLI logged in (`codex login`), a Meshy key (env
`MESHY_API_KEY`, else `~/.config/meshy/api_key`), Blender, and a Python with numpy and OpenCV for the colour step
(`/usr/bin/python3` on the Mac it was built on).

### 1. The concept picture (Codex)

Write `art/animals/concepts/<id>.brief.txt` in plain words, like the Peacock's: what it is (a real animal or our own
creature, drawn as our own chunky toy), its one thing that reads from far away, its colours by name, its face (two big
round bright eyes on the open front, nothing over them, friendly, no teeth), whole in frame, three-quarter front view,
and what it must not look like. Then:

```bash
python3 tools/codex_concept.py <id>      # draws art/animals/concepts/<id>.png, one Codex job
```

The tool adds the fixed rules (one creature, low-poly faceted toy, matte saturated sunny colours, legs apart with grey
between, plain light-grey backdrop, no text or logos, original only) and attaches the style picture. **If the user gave
a reference for how their models should look, it wins:** put their picture at `art/animals/concepts/style_ref_lion.jpg`
(keep the name, or change `STYLE` in the tool), and change the fixed style words in `tools/codex_concept.py` to
describe their look instead of the faceted toy. The other rules stay. A second run moves
the first picture to `<id>.try1.png`; there is no third. Two jobs in a row that deliver nothing means Codex's usage
limit: stop and say so. Look at the picture: it is the only thing Meshy sees, so the far-side eye, the legs and the
silhouette must all be right in it.

### 2. Meshy: one call

Image to 3D, through Meshy's MCP server (`meshy_image_to_3d`; Meshy's hosted server is `https://mcp.meshy.ai/mcp`, and
its local one stops working on 2027-03-15) or the same call on its API with your key:

| Setting | Value | Why |
|---|---|---|
| `ai_model` | `meshy-t2.5` | smart topology: a game mesh at the face count asked, not a dense one remeshed down |
| `model_type` / topology | smart topology | clean quads and tris for skinning |
| `target_polycount` | 5,500 | the builder takes it to about 3,000 to 3,100 and bakes the detail into the normal map |
| `texture_model` | `meshy-n1` | its painting is only the guide the colour step sorts into flat colours; the texture model does not change the price |
| texture size | 2K (meshy-n1's only size) | 4K and 8K cost more and the colour step throws the detail away |
| image | `art/animals/concepts/<id>.png` | |
| cost | **15 credits** with the texture (the colour step needs it; mesh only is 5). Unbox An Animal's older route cost about 24 | |

Wait for the task with its status call, never by sending it again. Download the GLB as
`art/animals/<id>/<id>_meshy.glb`; its texture travels inside it. Write the task id and the credits in `PROGRESS.md`
(the id stays in the game's own files, never in shared ones). As spent: Big Cluck 15 credits, the round-four batch 20
tasks = 300 credits, 375 in all for the game.

### 3. Look and measure (no credits)

```bash
tools/one_blender.sh -P art/animals/render_meshy_views.py -- <id>    # out/meshy_views.png and every loose piece (PIECES=n)
tools/one_blender.sh -P art/animals/render_ruler.py -- <id>          # out/ruler.png: front, side, top with rulers
```

Everything is measured in the builder's frame: the animal 100 tall, feet on z = 0, +x its left, -y its front. Read the
loose pieces: Meshy's painted eyeballs, a tail or a fan, legs that are their own shells. If Meshy stood the animal
turned, note the angle (`yaw`); if its head is turned to the viewer, note the neck plane and angle (`rest_turn`).
`find_eyes.py` finds eyes Meshy painted on the skin only; where Meshy made eyeballs as pieces, use their middles.

### 4. Colour: the palette grid (no credits)

```bash
/usr/bin/python3 art/animals/clean_texture.py <id> --survey 14   # the colour groups the texture has now (out/texture_survey.png)
/usr/bin/python3 art/animals/clean_texture.py <id> --auto        # a first art/animals/<id>/palette.json, only if there is none
/usr/bin/python3 art/animals/clean_texture.py <id>               # writes <id>_clean.png and out/<id>_palette.png and .json
```

`palette.json` is `{"colors": [{"name", "to": "#hex", "from": ["#hex", ...], "only": [box], "not": [box],
"min_width"}], "smooth", "keep_small", "paint", "glow"}`: every pixel of Meshy's texture goes to the nearest `from`
and is painted that colour's `to`, flat. **Correct the file by hand** against the concept: a `to` that came out the
wrong colour, a shaded underside that should be the body colour, a blurred seam that invents a colour (give it `only`
or `not` boxes and a `min_width`). The Peacock's `palette.json` is the worked example. Make each `to` brighter and
stronger than Meshy's ([16](16-studs-color-texture.md) has the colour rules).

### 5. `pet.json`, then build

Copy `art/animals/peacock/pet.json` and change it. The full key list is at the top of `build_meshy_pet.py`; the ones
used most:

| Key | What it says |
|---|---|
| `name`, `rarity`, `stands`, `note` | the animal; `stands` is its height in the game, in studs |
| `studs_tall`, `res`, `tris` | stud size (more is smaller), texture size, triangle target |
| `reveal` | which special move from `meshy_clips.py` (`spin`, `bow`, `sway`, `hops`, `fan`, `forge`, ...) |
| `bird` | a two-legged bird's rig (the head pumps as it walks) |
| `neck` `[[x, y, z], [nx, ny, nz]]`, `neck_band` | the plane in front of which is head, and how long its bend is (raise it if the neck stretches) |
| `legs` `[[x, y], ...]`, `hip`, `tail` | where the legs stand and turn, where the tail starts, when they are not found right |
| `eyes` `[{side, c, n, a, w}]`, `eye` `{iris, iris_deep, pupil, ring, lash, lid, rim, flicks, lash_size, rim_size, skin}` | each eye's middle on the skin, the way it faces, half its height, width over height; and its colours |
| `drop_pieces` `[box, ...]` | loose pieces taken off (Meshy's painted eyeballs) |
| `extra` `[{name, parent, p, n, piece, box, band}]` | a bone of its own: an ear, a wing, a crest, a fan, horns; `piece: true` holds the loose pieces in the box rigid |
| `bind` `[{bone, box}]` | loose pieces onto a bone that is there already |
| `mirror_pieces`, `move_pieces`, `bend_pieces` | a far-side piece Meshy got wrong, replaced by a mirror; pieces moved whole; a small piece that bends with the skin under it |
| `yaw`, `rest_turn` | turn a model Meshy stood turned, and turn back a head Meshy turned to the viewer |
| `double_sided`, `max_stretch` | thin sheets whose backs show (the loader must set DoubleSided); the stretch limit (1.35) |

Name the extra clips in `art/animals/<id>/clips.json`: always `"Stuck": [true, "Idle"]`, and `"Flee": [true,
"Movement"]` from Legendary up (an alpha's Wake, Warn, Kick, Flee too). Then:

```bash
art/animals/meshy.sh <id> [Clip:frame ...]       # colours, build, then out/sheet.png
# or the build alone:  PET=<id> tools/one_blender.sh -b -P art/animals/build_meshy_pet.py
```

The build, in order: imports Meshy's model whole and turns it by `yaw` and `rest_turn`; drops, mirrors and moves the
pieces named; takes the skin down to the triangle target, baking the full model's detail into the normal map; reads
the clean colours through the palette grid and bakes the stud tile over them at `studs_tall`; makes the head flat round
each eye spot and puts in the modelled eyes (`eyekit.py`); then **rigs and skins last**: finds the legs, places Root,
Chest, Head, each leg, the Tail and the extras, and gives each bone its hold fading in over a wide band (`WEIGHTS=1`
paints the holds on the model to check them). Then it plays `meshy_clips.py`, measures every edge on every frame and
every bone's turn, and writes `out/<id>.glb`, `.blend`, `_color.png`, `_normal.png` (and `_glow.png` if the palette
names a glow). Read its `RIG`, `EYES`, `GAZE`, `LEGS`, `STRETCH` and `RESULT` lines: **no `FAULT` line is allowed.**
The model is exported at `stands`, so the height check in `tools/gen_animals.py` passes.

### 6. Check

```bash
tools/one_blender.sh -b -P art/animals/check_clips.py -- <id>     # 0 faults (Meshy: 99.9% of edges under 1.35)
tools/one_blender.sh -b -P art/animals/piece_check.py -- <id>     # worst drift under 2.0
tools/one_blender.sh -b -P art/animals/back_check.py -- <id>      # backs that show; over about 1%: "double_sided": true
tools/one_blender.sh -P art/animals/render_face_sheet.py -- <id>  # out/faces.png: every expression
```

Look at `out/sheet.png` and `out/faces.png` beside the concept. Send it back to the colour step if a colour reads wrong
under sky light (dull, olive, near black), and to `pet.json` if an eye, a leg or a piece is wrong.

### 7. Into Roblox, looks, loading

The same as a block animal ([14](14-models-block.md), steps 5 to 7): `art/animals/roblox/to_roblox.sh <id> <PartName>`,
then `art/animals/mutations/batch.sh <id>` for its six looks (a Meshy look keeps the 1.35 rule), `upload_looks.py`,
and `python3 tools/gen_animals.py --collect`.

## References

All in [`../references/models/`](../references/models/README.md):

- `meshy-peacock-concept.jpg`: the Codex concept, the only thing Meshy saw.
- `meshy-peacock-raw-views-before.jpg`: Meshy's model as it came, with its shaded painting.
- `meshy-peacock-texture-before-after.jpg`: Meshy's texture (left) and the clean flat colours (right).
- `meshy-peacock-render-sheet-after.jpg`, `meshy-peacock-faces-eyes.jpg`: the finished animal and its modelled eyes.
- `meshy-big-cluck-texture-survey.jpg`, `meshy-giant-big-cluck-render-sheet.jpg`, `meshy-giant-big-cluck-faces-eyes.jpg`,
  `meshy-giant-big-cluck-in-game-beside-player.jpg`: a Meshy giant from survey to the game.
- `rare-four-meshy-lineup-phone.jpg`: the 20 round-four Meshy animals in the field at phone size.
- `palette-grid-peacock.png`: a Meshy animal's palette grid.
- Example files: `art/animals/peacock/`, `art/animals/concepts/peacock.brief.txt` and `.prompt.txt`.

## Before calling it done

- [ ] The concept was looked at: both eyes on the front, legs apart, nothing like an existing character; two jobs at most.
- [ ] One Meshy call, its task id and credits written in `PROGRESS.md`; nothing sent twice.
- [ ] Meshy's eyeballs dropped and modelled eyes in; both irises look at one point.
- [ ] `palette.json` corrected by hand; three or four main colours, all flat and bright.
- [ ] The build printed no `FAULT`; `check_clips.py` 0 faults; `piece_check.py` under 2.0; `back_check.py` looked at.
- [ ] `out/sheet.png` and `out/faces.png` looked at beside the concept.
- [ ] `clips.json` names Stuck (and Flee from Legendary up) before upload.
- [ ] Into Roblox, six looks, ids collected, seen in the lab and the game (as [14](14-models-block.md)).

## Mistakes that already happened

- **Big Cluck failed `piece_check.py` twice:** a wing that is its own shell stood off the body past about 7 degrees.
  Every wing move is now scaled by 0.72, and an eye's own parts are never measured against each other (lids move on
  purpose). He passed at 1.90 of 2.0.
- **The Forge Lion's eyes landed in its mane:** `find_eyes.py` read the mane's shadows as pupils. The eyes went where
  Meshy's eyeball pieces were, and the pieces were dropped. Its tail pivot was moved to fix its drift.
- **Three Meshy animals went up without Stuck and Flee** (Tiger, Snowy Owl, Lemur) because `clips.json` was missing.
  The upload step (`to_roblox_pet.py`) now falls back to Stuck, and Flee from Legendary up, when `clips.json` is
  missing; an alpha's Wake, Warn and Kick still need the file.
- **Meshy stood models turned** (the Tiger 33 degrees, the Snow Leopard side-on with its head to the viewer, the Otter
  about 80 degrees). The `yaw` and `rest_turn` keys turn them straight before anything is made.
- **The Hippo's legs were separate shells running up inside the body,** so they turned in the wrong place: the `hip`
  key sets where they turn.
- **The Hyena's mane ridge** was one loose shell from the forehead down the back: `bend_pieces` makes it bend with the
  skin. A neck band of 12 stretched to 1.21; 18 fixed it.
- **The Lemur's `back_check` read 2.36%** from Meshy's open seams; it was looked at from four sides, no hole showed, and
  it was kept.
- **The first round-four stud size was too small** on small animals (`studs_tall` 9 on a 3-stud animal): it became
  `max(4, round(stands))`.
- **Colours sent back after review:** the Spinosaurus's sail read dull brick under sky light (made orange), the Llama
  read cool slate (made warm cocoa, as its concept), the Komodo's back (made orange plates and gold).
- **A first Meshy test leaned on Meshy's rig** and put a human skeleton on a four-legged animal: never again.
