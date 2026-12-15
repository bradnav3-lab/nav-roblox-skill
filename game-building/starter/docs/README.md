# docs/

This folder holds the game's own written records once the project exists. It starts empty except for this note.

The project's top-level documents come from `game-building/templates/` (`new_game.sh` turns them into `BIBLE.md`,
`CLAUDE.md`, `PROGRESS.md` and `BUILD_STEPS.md` at the project's root):

| Template | Becomes | What it holds |
|---|---|---|
| `templates/BIBLE.template.md` | `BIBLE.md` | what the game is: the loop, the systems, the look, the numbers' targets |
| `templates/CLAUDE.template.md` | `CLAUDE.md` | how to work on it: the user's decisions with dates and words, the hard rules |
| `templates/PROGRESS.template.md` | `PROGRESS.md` | where the build stands, newest first, one dated entry per finished step |
| `templates/BUILD_STEPS.template.md` | `BUILD_STEPS.md` | the build cut into steps, one session a step |

Put here, as the game grows:

- `ECONOMY.md`: the numbers' groups, the targets, what the simulator found (manual `06-economy-and-numbers.md`).
- `TUTORIAL.md`: the first minute, step by step (manual `08-tutorial-and-onboarding.md`).
- `FOR_THE_USER.md`: everything waiting for the user's yes (the Robux list, the badges, the release checklist).
- `shots/`: the pictures each step took (phone size and computer size), named by step.

The starter itself (`src/`, `config/`, `tools/`) is described in `game-building/manual/04-project-and-code.md`. The
kit's comments cite `docs/UI.md` sections: that is Unbox An Animal's interface rulebook, whose rules are carried in
`game-building/manual/10-gui-and-hud.md`.
