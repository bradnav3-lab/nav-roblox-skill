# Nav Roblox Skill

A folder you give to Claude so it can build Roblox games like **Roll Up Animals**: bright, chunky, studded toy
worlds; a train, collect and rebirth loop; loud plastic buttons; animals built in Blender by script; huge themed
walls; music and sounds; and everything uploaded through your own Roblox key. It holds the manual, the working tools,
a starter project, templates, and pictures of the finished game to aim for.

## What's inside

| Folder | What it is | Start at |
|---|---|---|
| `game-building/` | Making the game: setup and keys, Studio, uploads, code, saves, economy, design, tutorial, money, GUI and HUD, settings, pictures, store art, block and Meshy models, studs and colour, maps and walls, lighting, sound and music, testing and release | `game-building/GUIDE.md` |
| `vfx-sfx-animation/` | Effects, hit feel, sounds for moves, character animation and creature animation | `vfx-sfx-animation/SKILL.md` |
| `game-ideas/` | Coming up with an original idea that can go viral | `game-ideas/SKILL.md` |
| `SKILL.md` | The entry Claude reads first: where to go for each job, whose look wins, the rules that always hold | |

## How to give it to Claude

**Install or update (for friends).** Paste this one line in a terminal. The first time it installs the skill; every
time after, the same line pulls the newest version:

```bash
git -C ~/.claude/skills/nav-roblox pull 2>/dev/null || git clone https://github.com/bradnav3-lab/nav-roblox-skill.git ~/.claude/skills/nav-roblox
```

Then start a new Claude Code session so it loads the new version. Don't edit files inside
`~/.claude/skills/nav-roblox`, or the update can't pull over them.

**As a skill, from your own copy.** If you keep the folder somewhere else, link it into Claude Code's skills folder once:

```bash
ln -s ~/"Nav Roblox Skill" ~/.claude/skills/nav-roblox
```

From then on Claude picks it up on its own for any Roblox game job. You can also ask for it by name ("use the
nav-roblox skill").

**Or point at it.** In any Claude Code session, say: *"Read ~/Nav Roblox Skill/SKILL.md and follow it."*

Then ask for what you want, for example:

- "Give me a new Roblox game idea." (runs the idea pipeline)
- "Make a new game from this brief." (starts a whole build)
- "Make a shop window that looks like this picture." (your picture wins over the folder's look)
- "Build a block penguin and a Meshy dragon for zone 3."
- "Add a desert zone with big walls and props."

## Your own references win

The folder's look is Roll Up Animals'. If you show Claude a different style (a screenshot of a game you like, a
sketch, a video), it matches your reference instead and keeps only the folder's rules: how things are built, tested
and uploaded. See "The precedence rule" in `SKILL.md`.

## What you need

| Thing | Why | Notes |
|---|---|---|
| A Roblox account and **Roblox Studio** | the game lives there | create the experience yourself in the Creator Dashboard (Open Cloud can't) |
| The **Roblox Studio MCP** connected to Claude | Claude plays, tests and takes pictures in Studio | `game-building/manual/01-setup-and-keys.md` |
| **Your own Roblox Open Cloud API key** | uploads models, pictures and sounds | made on create.roblox.com; the scopes are listed in chapter 01 |
| **Claude Code** | runs everything | |
| **Python 3** and **rokit** (Rojo, Selene, StyLua, luau-lsp) | the tools and the code | versions in chapter 01 |
| **Blender** | every model is built by a script in Blender | |
| **Codex CLI** (signed in) | every 2D picture: icons, portraits, store art | |
| An **ElevenLabs** account and key | sound effects, optional music | uses your credits |
| A **Meshy** account and key | the fancy and giant animals | uses your credits |
| A **Modal** account and token | character animation with Surge (the VFX and animation part) | see `vfx-sfx-animation/` |

## Keep your keys to yourself

No key is in this folder, and none should ever be added. Every tool reads your key from an environment variable, a
private file in `~/.config/`, or the macOS Keychain. Never paste a key into a chat, a file in a game folder, or a
commit. No Roblox ids from the original games are in here either: every game uploads its own assets.

## Credits and money

ElevenLabs, Meshy and Codex spend your credits. Claude asks you at the start how you want credits spent, logs what
every batch cost, and never re-sends a paid call that failed. It never spends real money, never creates a Robux
product, and never publishes your game without your yes.
