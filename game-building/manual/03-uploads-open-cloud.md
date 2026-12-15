# 3. Uploads with Open Cloud

How every model, clip, picture and sound gets into Roblox as this game's own asset, and how its id reaches the game.
Everything goes up through `tools/opencloud.py` with your user's own key, as the game's owner (or its community),
and every id lands in a config or id file that a tool writes, then in a generated Luau module. Read it before the
first upload of a game, and whenever an asset won't load. The key and its scopes are in
[Setup and keys](01-setup-and-keys.md).

## Rules (always)

1. **Every asset is uploaded again for each game, as that game's owner.** A user's game uploads as the user; a
   community's game uploads as the community (`creator_group_id` in `config/roblox.json`). Never use another game's
   asset ids, not even a sibling's. The one shared asset is the public stud tile, `rbxassetid://10509831729`, with its
   normal map `rbxassetid://10509831753`.
2. **Uploads only through `tools/opencloud.py`** and the tools that import it. Never Studio's Import 3D, never the
   Creator Dashboard by hand, never the Studio MCP's own upload or generate tools for a game asset.
3. **Ids are never typed into code.** The tool that uploads writes the id into its id file; a generator writes the
   Luau module the game reads; the module says "GENERATED: do not edit by hand".
4. **Upload only what changed.** Every uploader keeps the file's hash beside its id and skips an unchanged file.
5. **A failed call is never sent again blindly.** A timed-out upload may already be an asset: poll its operation.
   An answer that says nothing was made (busy, a server error before an operation exists) may be sent again after a
   pause, a few times at most. A 401 or 403 stops the run ([Setup and keys](01-setup-and-keys.md)).
6. **A picture for a texture is an image id, not a decal id.** Upload as `Image`, or upload as `Decal` and read the
   image id in Studio. A decal id in a texture property shows nothing.
7. **Nothing is shown before it is loaded.** Preload what the first minute needs; a model is loaded before it is
   placed, a sound before its moment.
8. **Store art, badges and anything public wait for the user's yes** ([Store art](13-store-art.md),
   [Monetization](09-monetization.md)).

## The look (default, a reference overrides it)

The reference layout, from Roll Up Animals. Each kind of asset has one uploader, one id file and one generated
module:

| Asset | Uploaded by | As | Id file (written by the tool) | The game reads |
|---|---|---|---|---|
| Interface sounds | `tools/ui_sound_upload.py` | Audio | `art/sound/ui/uploaded.json` | `src/shared/UISounds.luau` |
| Game sounds and songs | `art/sound/game/upload.py` | Audio, one file a pack | `art/sound/game/ids.json` | `src/shared/GameSounds.luau` |
| Interface pictures | `tools/ui_art_pack.py upload` | Decal (sheets), image ids read in Studio | `config/ui_art.json` | `src/shared/UIImages.luau` |
| Animals | the animal pipeline ([14](14-models-block.md), [15](15-models-meshy.md)) | Model (FBX) | `art/animals/<id>/roblox/` | `config/animals.json`, `src/shared/AnimalAssets.luau` (`tools/gen_animals.py --collect`) |
| Their clips | `art/animals/roblox/upload_clips.py` | Animation (rbxmx) | `art/animals/<id>/roblox/anim_ids.json` | the same |
| Mutation looks | `art/animals/mutations/upload_looks.py` | Model | `art/animals/<id>/mutations/ids.json` | the same |
| World pieces | `art/world/upload.py` | Model, one file a pack | `config/world.json` `packs` | `ReplicatedStorage.<PREFIX>_WorldKit`, installed by `art/world/install_kit.py` ([17](17-world-and-maps.md)) |
| Passes and products | `tools/create_products.py` (after the yes) | game passes, developer products | `config/products.json` | `src/shared/ProductIds.luau` |
| Effects and clips for moves | the VFX part | Model, Decal, Animation | its own id files | [`../../vfx-sfx-animation/SKILL.md`](../../vfx-sfx-animation/SKILL.md) |

Asset names say the game and what it is (`<Game> UI press`, `<Game> game pack pop`), at most 50 characters.

## How to make it

### 1. One upload by hand

```bash
python3 tools/opencloud.py upload art/sound/ui/press.mp3 Audio "My Game UI press"
# prints the asset id when the operation is done (it polls every 2 s for up to 3 minutes)
```

In Python, every uploader calls the same function:

```python
import opencloud
asset_id = opencloud.upload_asset(path, "Audio", name, description="")   # -> int
```

It sends one multipart request (`request` JSON with `assetType`, `displayName`, `description`, and
`creationContext.creator` set to `userId` or `groupId`; `fileContent` the file) to `POST /assets/v1/assets`, then polls
`GET /assets/v1/operations/<id>` until done, and returns `response.assetId`. A moderation state other than Approved
is printed as a note: the asset may not load until it clears.

### 2. What each asset type takes

From Roblox's assets usage guide (checked for this folder):

| `assetType` | Files | Limits and notes |
|---|---|---|
| `Audio` | mp3, ogg, wav, flac | up to 7 minutes, 20 MB a call. **Uploads a month: 100 for an ID-verified account, 10 for one that isn't.** Can't be updated: a change is a new asset |
| `Decal` | png, jpeg, bmp, tga | under 8000 × 8000. Makes a Decal *and* a separate image; the id returned is the decal's |
| `Image` | png, jpeg, bmp, tga | the same; its id goes straight into texture properties. The reference games used Decal (below); `Image` is the simpler route for a new game, not yet tried in them |
| `Model` | fbx, gltf, glb, rbxm, rbxmx | imports as a Model of MeshParts (a package) |
| `Animation` | rbxm, rbxmx | a KeyframeSequence file written by a tool ([14](14-models-block.md)) |
| `Video` | mp4, mov | up to 5 minutes |

Every call is at most 20 MB and the endpoint takes about 120 calls a minute.

### 3. Pictures: decal id and image id

`tools/ui_art_pack.py upload` packs the interface pictures into sheets, uploads each changed sheet as a Decal, then
reads each new Decal's real image id in Studio (`InsertService:LoadAsset(decalId)`, the Decal's `Texture`), under the
Studio lock, and writes both into `config/ui_art.json`. A brand-new decal can't be read until moderation finishes:
the tool waits and tries again. A new game may upload as `Image` instead and skip the Studio step; check the first
one shows in a texture property before switching every tool.

### 4. Models: what an FBX becomes

- **A built animal** (Blender FBX with its texture embedded) becomes one skinned MeshPart with its bones and a
  SurfaceAppearance. Its clips go up separately as Animation assets, and the game loads the model on the server with
  `InsertService:LoadAsset` (which loads only assets the game's own creator owns), then resets the copy's
  `PivotOffset` (the upload's pivot is a quarter turn off).
- **A world pack** (many pieces in one FBX) becomes a Model of MeshParts named by their group; `install_kit.py`
  rebuilds them into one Model a piece in `<PREFIX>_WorldKit` and the place is saved.
- A model uploaded seconds ago may answer "Asset content representation is being generated" in Studio: wait, then
  load it again. Try every new model in the lab place first ([Studio and sync](02-studio-and-sync.md)).
- Check what is in the file before sending it (its clips list, its textures): a model sent without them is a wasted
  upload and a second id.

### 5. Sounds

One-shots are joined into a pack file per purpose and played as pieces (`Sound.PlaybackRegion`), so a game's
hundred effects are about a dozen uploads; loops and songs are a file each. The order and the levels are in
[Sound and music](19-sound-and-music.md). A song from Roblox's licensed library is never uploaded: its public id
goes in the manifest, only after the user's yes.

### 6. A community's game: upload as the community, or grant

When a community owns the game, set `creator_group_id` in `config/roblox.json`; every uploader then creates assets
as the community. The key's account needs the community role that may create its assets; without it the answer is
403 "unauthorized to create ... as Group", which no scope fixes.

An asset owned by someone else (a user, or another community) does not load in the game: a model can't be loaded
with `InsertService`, and a sound, picture or clip stays silent or blank. The output says
**"doesn't have access permission"** (no script error). Two fixes:

1. **Upload it again as the community** (the default; always for clips and models).
2. **Grant it:** on create.roblox.com, **Creations > Development Items >** the asset **> Permissions > Experiences >
   Add experiences**, then the game's universe id. Open Cloud has the same through the asset-permissions API
   (`PATCH /asset-permissions-api/v1/assets/permissions`, scope `asset-permissions:write`); no tool here uses it and
   the reference games never needed it. A grant only shares; it never moves ownership.

The owner of an asset can always use it in their own games without any grant.

### 7. When a call fails

| What came back | What it means | Do |
|---|---|---|
| a timeout or a dropped connection after sending | the upload may have been accepted | never send the file again. `python3 tools/opencloud.py operation <operationId>` (the error names it) gives the asset id when it is done; write it in the id file with the file's hash |
| the operation still running after 3 minutes | Roblox is slow (big models are) | the same: poll it |
| HTTP 429, or 502/503 before any operation id | nothing was made | wait 20 s or more, send the same file again; give up after a few tries |
| "Unknown Error" or INTERNAL from the create call | nothing was made, as far as the reference games saw | the world and VFX uploaders send it again up to three times, 12 s apart; then stop |
| 401 or 403 | the key, a scope, the experience or the community role | stop and report it ([Setup and keys](01-setup-and-keys.md)) |
| the operation's `error` | the file was refused (format, size, moderation) | read the message; fix the file; this is a new upload |
| an id that loads nothing in the game | permission, moderation still running, or a decal id used as an image | read the output for "doesn't have access permission"; wait for moderation; check the id kind |

An Audio upload refused for the month's count is a 403 too: the run stops and says so; the rest waits for next month
or a verified account.

## References

- `tools/opencloud.py` (`upload_asset`, `wait_operation`, `operation`, `ids`, `check`), `tools/ui_sound_upload.py`,
  `art/sound/game/upload.py`, `tools/ui_art_pack.py`, `art/world/upload.py`, `art/animals/roblox/upload_clips.py`,
  `art/animals/mutations/upload_looks.py`, `tools/gen_animals.py`, `tools/create_products.py`.
- Roblox: create.roblox.com/docs, "Assets usage guide" (types, limits, group creators), "Assets API", "Asset privacy".
- [Setup and keys](01-setup-and-keys.md), [Studio and sync](02-studio-and-sync.md), [Sound and music](19-sound-and-music.md).

## Before calling it done

- [ ] Every asset the step made was uploaded by a tool, as this game's owner or community, and its id is in that
      tool's id file and its generated module, nowhere else.
- [ ] No id from another game anywhere in the project (`grep -rnE '[0-9]{8,}' src config` shows only this game's
      and the stud tile).
- [ ] Each new asset was seen working in a play: the model loads, the clip plays, the sound is heard, the picture
      shows. The output has no "doesn't have access permission".
- [ ] Nothing was sent twice; every timeout was polled to its id.
- [ ] The upload counts (audio especially) and any refusal are in `PROGRESS.md`.

## Mistakes that already happened

| What happened | Why | What to do |
|---|---|---|
| A sibling game's build loaded another game's asset ids | the ids were copied with the code | every game uploads its own; the id files start empty in a new game |
| A model uploaded by a user would not load in a community's game | `InsertService` loads only the game creator's assets, and a user's model is not the community's | upload as the community (`creator_group_id`) |
| A clip or sound "did nothing" in a community's game with no script error | the asset belonged to a user; the output said "doesn't have access permission" | read the output after the first use of anything new; upload as the community or grant it |
| A decal id put in an ImageLabel showed nothing | a Decal asset's id is not its image's id | read the image id in Studio (`ui_art_pack.py` does), or upload as `Image` |
| New picture ids could not be read right after upload | moderation was still running | wait and try again; the tool does |
| A Reveal clip was uploaded twice after a fix, and the first id was left unused | a fix after an upload is a new asset | build and check before uploading; one id per finished file |
| Three Meshy animals went up without their clips | their `clips.json` was missing, so the build made none | check the clips list before the model upload ([Models from Meshy](15-models-meshy.md)) |
| Freshly uploaded models answered "Asset content representation is being generated" in Studio | Roblox prepares a new model for a while | wait, then load again; never upload again because of it |
| Open Cloud answered "Unknown Error" to some uploads | a passing fault on Roblox's side | the uploaders send the same file again a few times with a pause, then stop |
