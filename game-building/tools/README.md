# tools/: the scripts a game runs

`new_game.sh` copies this folder into a new game's `tools/`. Run every tool **from the game project's root**
(`python3 tools/<name>`): they read `config/` and write `src/` relative to it. Each file's header says where it came
from, what it does and how to run it. Keys follow the contract in [`../manual/01-setup-and-keys.md`](../manual/01-setup-and-keys.md):
your user's own, from the environment, a private file in `~/.config/`, or the macOS Keychain, never printed.

## Uploads, ids and Roblox

| Tool | What it does | Chapter |
|---|---|---|
| `opencloud.py` | The one uploader: `upload_asset(path, "Model" \| "Animation" \| "Audio" \| "Decal", name)` returns the asset id. `check` tests the key and its scopes; `ids <placeId>` reads a place's universe and owner; `operation <id>` finishes an upload that timed out (never send it again). Refuses while `config/roblox.json` has zeros | [03](../manual/03-uploads-open-cloud.md), [01](../manual/01-setup-and-keys.md) |
| `create_products.py` | Makes passes and developer products and writes their ids into `src/shared/ProductIds.luau`. Lists by default; `--create` only after the user's yes on every product and price | [09](../manual/09-monetization.md) |

## Studio

| Tool | What it does | Chapter |
|---|---|---|
| `studio_mcp.py` | A small client for Studio's built-in MCP server, for tools that push files or read values without a Claude session | [02](../manual/02-studio-and-sync.md) |
| `studio_sync.py` | Pushes the project's scripts into the open place and checks each by checksum (scripts are never edited in Studio). Name the files while another session works | [02](../manual/02-studio-and-sync.md) |
| `studio_place.py` | Builds the non-script parts of `default.project.json` into the place (service properties, plain instances, model files) | [02](../manual/02-studio-and-sync.md) |
| `studio_lock.sh` | Takes turns in the one shared Studio place: `acquire <Owner>` / `release <Owner>` | [02](../manual/02-studio-and-sync.md) |
| `with_lock.sh` | Runs one command while holding a named lock, for steps that rewrite one shared file | [02](../manual/02-studio-and-sync.md) |

## Code and numbers

| Tool | What it does | Chapter |
|---|---|---|
| `lint.sh` | StyLua, Selene, the Rojo sourcemap and luau-lsp in strict mode. Run after every code change; it must be clean | [04](../manual/04-project-and-code.md) |
| `fmt_json.py` | Formats `config/*.json` the way they are kept by hand (values and key order untouched) | [06](../manual/06-economy-and-numbers.md) |
| `gen_config.py` | **Example**: Roll Up Animals' full generator (odds solved by bisection, "1 IN N", walls, prices). The starter has the small one a new game begins with | [06](../manual/06-economy-and-numbers.md) |
| `sim_economy.py` | **Example**: Roll Up Animals' full economy simulator (seeded players against target windows, `--solve`). Read it to write your own game's simulator | [06](../manual/06-economy-and-numbers.md) |
| `gen_world.py` | Writes `src/shared/WorldZones.luau` from `config/world.json` and checks every zone has what the builder needs | [17](../manual/17-world-and-maps.md) |
| `gen_animals.py` | Collects every uploaded animal's ids and measurements into `config/animals.json` and writes `src/shared/AnimalAssets.luau` | [14](../manual/14-models-block.md) |

## Models

| Tool | What it does | Chapter |
|---|---|---|
| `one_blender.sh` | Runs headless Blender with at most two jobs at once and one render at a time (finds Blender through `BLENDER`) | [14](../manual/14-models-block.md) |
| `kfs.py` | Writes Roblox KeyframeSequence files from converted clip data (clips themselves are the VFX and animation part's) | [14](../manual/14-models-block.md) |
| `codex_concept.py` | One Codex concept picture for a Meshy animal, from its brief; two tries at most | [15](../manual/15-models-meshy.md) |

## Pictures and store art (Codex)

| Tool | What it does | Chapter |
|---|---|---|
| `codex_ui_art.py` | Codex draws the interface's pictures (icons, glyphs, tiles, portraits, banners), one job at a time, most-needed first | [12](../manual/12-pictures-with-codex.md) |
| `codex_mutation_portraits.py` | Repaints each animal's portrait in the six mutation looks | [12](../manual/12-pictures-with-codex.md) |
| `gen_ui_textures.py` | Draws the five shared interface textures by script (the only pictures Codex doesn't make) | [12](../manual/12-pictures-with-codex.md) |
| `ui_art_pack.py` | Packs the pictures into sheets, uploads what changed, writes `src/shared/UIImages.luau` | [12](../manual/12-pictures-with-codex.md) |
| `contact_sheet.py` | Puts many pictures on one sheet to review them and show the user | [12](../manual/12-pictures-with-codex.md) |
| `badge_art.py` | Badge pictures, files only (badges are public: they wait for the user's yes) | [13](../manual/13-store-art.md) |
| `codex_thumbnails.py` | Thumbnails and the game icon by Codex, files only (going live is the user's call) | [13](../manual/13-store-art.md) |
| `store_art_pack.py` | Turns raw store art into files ready for the user to look at, files only | [13](../manual/13-store-art.md) |

## Sound

| Tool | What it does | Chapter |
|---|---|---|
| `eleven_sfx.py` | ElevenLabs: lists what the sound manifest asks for, makes one take of each (asks before 10 or more), checks the credits left | [19](../manual/19-sound-and-music.md) |
| `ui_sound_upload.py` | Uploads the ten interface sounds and writes `src/shared/UISounds.luau` | [19](../manual/19-sound-and-music.md) |

The shaping and uploading of game sounds (`art/sound/game/level.py`, `upload.py`) are in [`../art/README.md`](../art/README.md).
