# 9. Checking your work

The stage hides what the live camera shows, and the live game hides what the stage shows. Check both, in this order.
**At most three Studio rounds** for a power (every move once, the fixes, a confirm), then the owner plays it.

Tools: `reference/tools/review/` (`art_review.py`, `art_cast.py`) on `reference/tools/studio/` (`studio_mcp.py`, a
small client for Roblox Studio's MCP; `studio_sync.py`, which writes the scripts into the open place;
`studio_lock.sh` / `with_lock.sh`, so sessions take turns in one Studio; `one_blender.sh`, one Blender job at a time).

## 1. Lint

The game's Luau lint on the files you changed (selene / luau-lsp, whatever the project uses).

## 2. On the stage, frame by frame

```bash
/usr/bin/python3 tools/art_review.py <power> <move> [index] --times 0.1,0.3,0.6,1,2 --views game,side
/usr/bin/python3 tools/art_review.py flame v --times 0.5,1.0,1.3,2,3,5 --views game,wide
/usr/bin/python3 tools/art_review.py tide m1 4 --times 0.1,0.23,0.4 --hit heavy
```

Studio in Play with the scripts synced. A copy of the character stands on a floor far from the map; the move's
uploaded clip plays on it; the real effect code draws it in slow motion; at each time the screen is captured from
each view and the tiles are joined into one picture in `art/vfx/out/review/`. Views: `game` (the real camera
behind), `far`, `side`, `front`, `wide`, `top`. `--hit <tier>` also draws the hit reaction on a dummy ahead;
`--floor grass|sand|stone|dark` and `--night` check the look on other ground and at night. It needs Pillow
(`/usr/bin/python3` on a Mac has it; Homebrew's python may not).

This is where **shapes, sizes and timing** are judged. Hold each tile next to `reference/pictures/finished/` and ask:

- Is the piece that carries the move visible from the `game` view, or hidden behind the body?
- Is the main shape the size the bar says (skill 8 to 20 studs, ultimate 30 to 80)?
- Is anything a balloon (holding its size as it fades), cellophane (too many pale layers), a painted band, a soap
  bubble, a loaf, a grey haze?
- Does it still read at 1, 2 and 3 seconds (aftermath), and is it gone by the end?
- Is white only on the release frame?

## 3. Live, through the real keys

```bash
python3 tools/art_cast.py <power> [keys]        # keys default: M1x4 Z X C V F
```

It equips the power with the game's dev chat commands, presses each key, and prints the states the character went
through, the clip that played, the most effect parts alive at once, and the output's warnings. **If the states never
show `casting`, the press did nothing and the run proves nothing.** (In a game whose fight keys only work in a boss
fight, switch the game's fight-anywhere dev mode on first.)

## 4. Each ultimate from the game's own camera

A screenshot of every ultimate in the live game with a target **6 studs** off and **25 studs** off. This is where a
ground wave that reaches the caster (a brown wall in front of the lens) and a coloured light that recolours the
world were found, after the stage looked right.

## 5. Sounds

Nobody has heard a take until the owner does. The report says so and points to the game's sound board.

## Studio etiquette

- **Take the lock** for each batch of Studio work (`tools/studio_lock.sh acquire <name>` / `release <name>`), never
  while working in Blender. Other sessions share the one Studio.
- **`studio_sync.py` only writes in Edit mode.** In Play it answers `BAD ... in Play mode` and every capture after it
  shows the old code. Stop, sync, Play again.
- **`execute_luau` has its own require cache**: a module required there is a separate copy from the game's. The
  review tool uses that on purpose (its own copies of the effect modules, staged and slowed); never assume a change
  made there reached the running game.
- **Screenshots miss Roblox's own interface and very short effects**: use the slow-motion switches (effect time
  scale) to catch a frame.
- **A clip or sound that fails to load makes no script warning.** Read the output for "doesn't have access
  permission" after the first cast of anything newly uploaded.
- **Never leave a debug switch on** in the saved place (a hit trace, a forced touch layout, a slow-motion value).
- **Don't take over the owner's screen**; they test, sessions build and report (what changed, how to try it, what is
  unchecked).
