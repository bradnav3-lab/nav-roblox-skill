# 1. Setup and keys

Everything a fresh Mac needs before the first game is built here, and where every key lives. Roblox Studio with its
MCP server, rokit and the code tools, Python, Blender, the Codex CLI, and your user's own accounts and keys for
Roblox Open Cloud, ElevenLabs and Meshy. Read it the first time on a computer, when a tool says it can't find a key,
and whenever Open Cloud answers 401 or 403. Studio work itself is [Studio and sync](02-studio-and-sync.md); what the
key is used for is [Uploads with Open Cloud](03-uploads-open-cloud.md).

## Rules (always)

1. **Every key is your user's own, made by them on their own account.** Never borrow a key from another game,
   another person or a reference project. A key belongs to the account that created it, and acts as that account.
2. **The user puts each key in place themselves**, in their own terminal or the Keychain prompt. A session never
   asks for a key in chat, never types one into a page or a field, and never reads one aloud from a file.
3. **A key lives in exactly one of the places in the table below, never in a project.** Never print, log, commit,
   paste or echo a key, not even part of it. A tool that needs one reads it at run time and says only *where* it
   found it.
4. **The smallest key that works:** only the scopes the tools use, and only for this one experience.
5. **Ids live in `config/roblox.json`** (universe, place, owner, and the community if one owns the game). Every
   call that names a universe refuses while they are 0. Never put another game's id there.
6. **A 401 or 403 is reported, not worked around.** Say exactly which scope or which experience the key is missing,
   and stop that work. Never retry it in a loop, and never switch to another key.
7. **Credits are the user's money.** ElevenLabs, Meshy and Codex spend them: list the batch first, the cheapest
   setting that meets the standard, never a call sent twice. Real money is never spent: no top-ups, no plans, no
   Robux. See [Working rules](21-working-rules.md).
8. **One Studio place per game,** matched by its place id ([Studio and sync](02-studio-and-sync.md)).

| Key | Read from, in this order | Used by |
|---|---|---|
| Roblox Open Cloud | env `ROBLOX_OPEN_CLOUD_KEY`, else the file `~/.config/roblox/opencloud_key` (mode 600), else the macOS Keychain item with service `Roblox Open Cloud` | `tools/opencloud.py` and every uploader that imports it |
| ElevenLabs | env `ELEVENLABS_API_KEY`, else `~/.config/elevenlabs/api_key` (mode 600) | `tools/eleven_sfx.py make`, `music`, `credits` |
| Meshy | env `MESHY_API_KEY`, else `~/.config/meshy/api_key` (mode 600) | the Meshy MCP server ([Models from Meshy](15-models-meshy.md)) |
| Codex | none in any file: `codex login` keeps its own sign-in | the picture tools ([Pictures with Codex](12-pictures-with-codex.md)) |

## The look (default, a reference overrides it)

For setup, "the look" is the machine the reference games were built on. Match it unless your user's computer says
otherwise; the versions in `rokit.toml` are fixed for every game.

| Thing | Version and place on the reference Mac |
|---|---|
| macOS | 26 on an 8 GB Apple silicon Mac (so: two Blender jobs at most, one render at a time, never a video) |
| Roblox Studio | current, at `/Applications/RobloxStudio.app`, its MCP server at `.../Contents/MacOS/StudioMCP` |
| rokit | `~/.rokit/bin`, with rojo 7.7.0, selene 0.31.0, StyLua 2.5.2, luau-lsp 1.69.0, lune 0.10.5 |
| Python | `/usr/bin/python3` (Apple's 3.9) with numpy, Pillow and OpenCV for the art and sound scripts; Homebrew's newer `python3` had none of them |
| ffmpeg, ffprobe | Homebrew (`/opt/homebrew/bin`), for sound |
| Blender | 5.2 LTS at `/Applications/Blender.app/Contents/MacOS/Blender` |
| Codex CLI | `codex` on PATH, signed in with `codex login` |
| Node | for `npx` (the Meshy MCP server) and the Codex CLI's install |

## How to make it

Do these once per computer, in order. Each ends with a check.

### 1. Roblox Studio and its MCP server

1. Install Roblox Studio and sign in with the account that will own the games (or that has the community role to
   edit them).
2. In Studio, open the Assistant, then its **...** menu, **Manage MCP Servers**, and turn on **Enable Studio as MCP
   server**.
3. Connect Claude Code: the Assistant's settings have **MCP Servers > Quick connect > Claude Code**. By hand, the
   server entry on a Mac is
   ```json
   "Roblox_Studio": { "command": "/Applications/RobloxStudio.app/Contents/MacOS/StudioMCP" }
   ```
   (on Windows: `cmd.exe /c %LOCALAPPDATA%\Roblox\mcp.bat`). An indicator in Studio turns green when connected.
   Roblox's older MCP server (a separate Rust program) is being retired; use the one built into Studio.
4. Check: `python3 tools/studio_mcp.py studios` lists every open Studio with its place id. The tools here talk to
   the same server directly (`tools/studio_mcp.py`, run with `--stdio`), so they work without a Claude session.
   `STUDIO_MCP_BIN` points them at another binary.

Every MCP call takes a `studio_id` from `list_roblox_studios`; ids change when a place closes and opens again.

### 2. rokit and the code tools

```bash
curl -sSf https://raw.githubusercontent.com/rojo-rbx/rokit/main/scripts/install.sh | bash   # rokit's own installer
cd "<your game>" && rokit install        # installs the versions in rokit.toml (rokit may ask you to trust each tool once)
tools/lint.sh                             # must end "== lint clean"
```

`tools/lint.sh` puts `~/.rokit/bin` first on PATH so the pinned versions win over anything else installed, and
downloads luau-lsp's Roblox types once into `.lint/`. Code rules are [Project and code](04-project-and-code.md).

### 3. Python, the libraries and ffmpeg

```bash
/usr/bin/python3 -m pip install --user numpy pillow opencv-python   # the art and sound scripts
brew install ffmpeg                                                  # sound shaping (ffmpeg and ffprobe)
/usr/bin/python3 -c "import numpy, PIL, cv2; print('ok')"
```

The tools that only talk to web services (`tools/opencloud.py`, `tools/eleven_sfx.py`, `tools/studio_mcp.py`,
`tools/studio_sync.py`) use the standard library and run on any Python 3. The ones that touch pixels or sound need
the Python with numpy: run them as `/usr/bin/python3 ...` if your `python3` lacks it.

### 4. Blender

Install Blender (the reference used 5.2 LTS) into `/Applications`. Every model is built headless through
`tools/one_blender.sh`, which runs `/Applications/Blender.app/Contents/MacOS/Blender -b`, or the binary in the
`BLENDER` environment variable. It allows two Blender jobs at once across every session (the second only while
`memory_pressure` reports 25 % free) and one render at a time, with lock folders in `.locks/`. Check:
`tools/one_blender.sh --version`. The Blender MCP is used only when your user has Blender open with its add-on.

### 5. The Codex CLI

Install OpenAI's Codex CLI (`npm install -g @openai/codex`), then `codex login` and sign in with your user's own
account. No key file is made. The picture tools run it as `codex exec --skip-git-repo-check --sandbox
workspace-write -C <art folder> ...` with its browser and computer-use plugins off, one job at a time. Check:
`codex --version`. Two jobs in a row that deliver nothing means the account's usage limit: stop and say when it
comes back ([Pictures with Codex](12-pictures-with-codex.md)).

### 6. ElevenLabs and Meshy

Each is your user's own account. They make the key on the service's site; then, in their own terminal:

```bash
mkdir -p ~/.config/elevenlabs && chmod 700 ~/.config/elevenlabs
read -rs K && printf %s "$K" > ~/.config/elevenlabs/api_key && unset K && chmod 600 ~/.config/elevenlabs/api_key
mkdir -p ~/.config/meshy && chmod 700 ~/.config/meshy
read -rs K && printf %s "$K" > ~/.config/meshy/api_key && unset K && chmod 600 ~/.config/meshy/api_key
```

(`read -rs` takes the pasted key without showing it or keeping it in the shell's history.)

- **ElevenLabs.** The reference games made every take through Claude's ElevenLabs connector (signed in through the
  connector, no key file); `tools/eleven_sfx.py fetch` saves those takes. The same tool can make takes through the
  public API with the key above. Check: `python3 tools/eleven_sfx.py credits`. What a take costs, and the one-take
  rule, are in [Sound and music](19-sound-and-music.md).
- **Meshy.** The Meshy MCP server reads `MESHY_API_KEY` from its environment. Keep the key out of the MCP config
  file by starting it through the shell:
  ```json
  "meshy-mcp-server": { "command": "zsh",
    "args": ["-c", "MESHY_API_KEY=$(cat ~/.config/meshy/api_key) exec npx -y @meshy-ai/meshy-mcp-server"] }
  ```
  Its own notes say this local server stops working on 2027-03-15 and that Meshy's hosted MCP server (or its CLI)
  replaces it; check which one is current. Check: ask the server for the balance (a free call).

### 7. Your own Roblox Open Cloud key

The key is made by the account that owns the game, or for a community's game by an account with the community role
that may create its assets (Roblox advises a separate account with only that role, because the key acts as it).

1. Go to create.roblox.com, **Open Cloud > API Keys** (on a community's page for its games), **Create API Key**.
2. **Name** it for what it does, for example "<Game Name> asset pipeline". Never reuse a name that says another
   game.
3. **Access Permissions:** pick each API system below with **Select API System**, choose this game's experience
   (keep **Restrict by Experience** on), then **Select Operations**. Take only the rows your tools need:

   | Scope (as Roblox's docs name it) | What it allows | Needed by |
   |---|---|---|
   | `asset:read`, `asset:write` (the **assets** system: Read, Write) | create an asset, poll its operation, read it | every upload: `tools/opencloud.py upload`, `tools/ui_art_pack.py`, `tools/ui_sound_upload.py`, `art/sound/game/upload.py`, `art/world/upload.py`, the animal and clip uploaders. **The one scope every game needs** |
   | `game-pass:read`, `game-pass:write` | list, create and change passes, set their icons | `tools/create_products.py`, `opencloud.py product-image`, `check` (read) |
   | `developer-product:read`, `developer-product:write` | the same for developer products | the same |
   | `universe.place:write` | change a place's name, description, server size | `opencloud.py server-size`, `set_place_info` (the store name only after the user's yes) |
   | `universe-places:write` | save or publish a place file as a new version | `opencloud.py publish_place`, never without the user's yes for that publish; the reference games published from Studio instead |
   | `asset-permissions:write` | let another experience use an asset | only if you grant assets between experiences ([Uploads](03-uploads-open-cloud.md)); no tool here uses it |
   | `legacy-universe.badge:manage-and-spend-robux` | create a badge (may spend Robux after the free ones a day) | not given to the reference key; the badge was made by hand on the Creator Dashboard after the user's yes ([Monetization](09-monetization.md)) |

   Reading a place (`opencloud.py check`) needs no scope of its own in Roblox's list, only a key that reaches the
   experience. Save versions (`universe-datastores.*`) and Luau execution (`universe.place.luau-execution-session:*`)
   are not used by these tools; leave them off.
4. **Security:** leave **Restrict IP addresses** off unless your user's address never changes (Roblox advises
   against it for keys used from a place, and a home address changes). Set an **expiration date** if your user
   wants one; write it in the game's `PROGRESS.md` so the day it stops is not a mystery.
5. **Save & Generate key**, then copy it once. In their own terminal your user stores it in one of the three places,
   for example
   ```bash
   mkdir -p ~/.config/roblox && chmod 700 ~/.config/roblox
   read -rs K && printf %s "$K" > ~/.config/roblox/opencloud_key && unset K && chmod 600 ~/.config/roblox/opencloud_key
   ```
   or in the Keychain: `security add-generic-password -s "Roblox Open Cloud" -a roblox -w` (it asks for the key).
6. **A new experience is not in the key by itself.** Each new game's experience has to be added to the key (step 3)
   before its calls work, and an experience added later needs the key edited.

The key's status on the API Keys page says why it stopped: **Disabled**, **Expired**, **Auto-Expired** (not used or
changed for 60 days: turn **Enable Key** on again or edit any setting), **Revoked** (only **Regenerate Key** brings it
back, as a new secret), **Moderated**.

### 8. `config/roblox.json`: this game's ids

`new_game.sh` writes it with every id at 0. Fill it once the experience exists (your user creates it in the Creator
Dashboard or by publishing from Studio: Open Cloud cannot create one):

| Key | Where to find it |
|---|---|
| `universe_id` | in Studio, the command bar `print(game.GameId)`; or the experience's Creator Dashboard URL; or `python3 tools/opencloud.py ids <placeId>` |
| `place_id` | `print(game.PlaceId)` in Studio, or the number in the game page's URL (the root place) |
| `owner_user_id` | the number in the owner's profile URL (`roblox.com/users/<id>/profile`) |
| `creator_group_id` | only if a community owns the game: the number in the community's URL. Leave 0 for a user's game |

`python3 tools/opencloud.py ids <placeId>` reads the universe, its root place and its owner from Roblox's public
endpoints (no key) and prints them ready to paste. When a community owns the game it prints `creator_group_id`;
add `owner_user_id` for the account that holds the key. **A community's game uploads as the community**
(`creator_group_id` set): an asset uploaded by a user does not load in a community's game
([Uploads](03-uploads-open-cloud.md)).

The file also holds where the generated id lists live (`animals_file`, `sounds_file`, `ui_sounds_file`) when a game
adds them. Never a key, and never another game's id.

### 9. Check it all

```bash
python3 tools/opencloud.py check      # ids set, key found (where), owner, reaches the place, pass and product reads
python3 tools/studio_mcp.py studios   # this game's place is open, with its place id
tools/lint.sh                         # the code tools
codex --version && /usr/bin/python3 -c "import numpy, PIL, cv2" && ffprobe -version | head -1
tools/one_blender.sh --version
```

`check` never prints the key and makes nothing. It cannot prove `asset:write` (only an upload does): make the first
upload something small, such as one interface sound.

### Reading a 401 or 403

| Answer | Means | Do |
|---|---|---|
| 401 on every call | the key itself is refused: mistyped, expired, auto-expired, disabled or regenerated | the user checks its status on the API Keys page; nothing else to try |
| 403 on calls under `/universes/<id>/...`, while uploads work | this experience is not added to the key, or that system's scope is missing | the user adds the experience or the scope named in the table above |
| 403 on an upload, "unauthorized to create ... as Group" (or as User) | the key's account may not create assets for that creator | more scopes will not fix it: give the account the community role that may create assets, or fix `creator_group_id` |
| 403 on an upload as yourself | `asset:write` is missing | add the assets system with Write |
| 409 on a place change | the place is open in a Team Create session | try again when it is closed, or change it in Studio |

`tools/opencloud.py` adds these hints to its errors. Report the line as it is (it never holds the key) and stop.

## References

- `tools/opencloud.py` (the key contract and `check`), `tools/studio_mcp.py`, `tools/one_blender.sh`,
  `tools/eleven_sfx.py`, `starter/rokit.toml`, `starter/tools/lint.sh`, `starter/config/roblox.json`.
- Roblox: create.roblox.com/docs, "Manage API keys", "Scopes", "Assets usage guide", "Studio MCP server".
- [Uploads with Open Cloud](03-uploads-open-cloud.md), [Studio and sync](02-studio-and-sync.md),
  [Sound and music](19-sound-and-music.md), [Models from Meshy](15-models-meshy.md),
  [Pictures with Codex](12-pictures-with-codex.md).

## Before calling it done

- [ ] `tools/lint.sh` ends "lint clean" with the pinned versions.
- [ ] `python3 tools/studio_mcp.py studios` lists this game's place with the place id in `config/roblox.json`.
- [ ] `config/roblox.json` has this game's universe, place and owner (and community, if one owns it), and nothing
      else's.
- [ ] `python3 tools/opencloud.py check` finds the key, reaches the place, and the pass and product reads answer
      ok (or the reasons are known and written in `PROGRESS.md`).
- [ ] One small upload worked and its id is in the game's id file, not in code.
- [ ] Every key file is mode 600 and sits outside every project; `grep -r` of the project finds no key.
- [ ] `codex --version`, Blender's version and the Python libraries answer; the ElevenLabs and Meshy balances read
      (free calls) if the game will use them.

## Mistakes that already happened

| What happened | Why | What to do |
|---|---|---|
| A reference game's key answered 403 to reading passes and products while uploads worked | the new experience had never been added to the key | add each new game's experience to the key before the first universe call; `check` shows it at once |
| A reference game's key had no badge scope, so its badge could not be made by a tool | the key was made with only the asset, pass and product scopes | badges were made by hand on the Creator Dashboard after the user's yes; add the badge scope only if your user wants badges made by a tool, and say it can spend Robux |
| A reference key had no scope to download the saved place (`legacy-asset:manage`) or to list save versions, so neither could be done by a tool | the key was made for uploads, passes and products only | publish from Studio (a Rojo build holds only the scripts: never publish one), and check saves in a live test |
| An earlier copy of the uploader named `universe-places:write` for the server size and place name | an old comment; Roblox's docs give `universe.place:write` for those, and `universe-places:write` for publishing | the table above follows the docs |
| The art scripts failed with "No module named numpy" | Homebrew's newer `python3` came first on PATH | run them with `/usr/bin/python3`, or install the libraries into the Python you use |
| The reference game's interface-sound uploader was written to send the same file again after "timed out" | a timed-out upload may already be an asset, so a second send can make two | the uploaders here stop with the operation id instead; poll it (`opencloud.py operation <id>`), never send the file again ([Uploads](03-uploads-open-cloud.md)) |
| The reference game's uploader read its key from a file named for an older game, under a key named for another pipeline | the tools were copied from game to game with the key's name and path written in | the key is read only from the three places above, under neutral names, and each user makes their own |
