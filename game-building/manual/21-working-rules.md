# 21. Working rules: how a build is run

How Roll Up Animals was built without anyone doing anything by hand: who decides what, which files hold the truth,
how a build is cut into steps with one session for each, how each step is checked, how credits are spent, and what
always waits for the user's yes. Read this before starting a new game, before starting a build session, and
whenever you aren't sure whether something is yours to decide.

## Rules (always)

**Who does what**

1. **The user tests; you build.** The user does nothing by hand. Never take over their screen (no computer-use
   control of their desktop, no driving Studio's window with clicks). You build, upload, load into Studio through
   the MCP, play it yourself, and report with pictures.
2. **Design choices are yours, and written where the user can overrule them.** Anything the user hasn't decided,
   you decide from this folder and your own study, and write into the game's `BIBLE.md` with the reason. The user
   can overrule any of it.
3. **The user's decisions are written down the moment they're made** in the game's `CLAUDE.md`, under "The user's
   decisions", with the date and their exact words, and never changed without asking. If a later request seems to
   clash with an old decision, ask; don't guess which one wins.
4. **Ask before big work, and ask well.** Before a new game or a large change, ask only the questions whose answers
   change what gets built. Give each question two to four concrete options, your pick first and marked as your
   recommendation, so the user can answer in one click. Everything with a sensible default, decide and say so.

**What always waits for a yes**

5. Ask in chat, every time, and wait for a clear yes before: **a publish; creating a Robux product or setting a
   price; the public name; thumbnails or the icon going live; anything public in words** (the description, a post);
   **using a licensed music track; who can play** (private, friends, public); **spending real money** (never top up a
   service or buy anything). Show exactly what will happen first: the list of products with prices, the text, the
   pictures.
6. **Saving the place is fine; publishing is not.** A save through the Studio MCP that answers "NotNeeded" is not
   proof the place was saved: check the save actually happened.

**Where the truth lives**

7. **`BIBLE.md` says what the game is.** Every system, the world, the look, the sound, the money and the open
   questions. When building shows the bible is wrong, change the bible with the reason and list the change in
   `PROGRESS.md`. A system that isn't in the bible isn't built until it is.
8. **`PROGRESS.md` says where the build stands**, newest entry first. Every finished step gets a dated entry: what
   was built, what was tested and how, what was **not** checked, the pictures taken, and any credits spent. Be
   honest about what wasn't checked; a later session trusts this file.
9. **`CLAUDE.md` says how to work on this game:** its hard rules, the user's decisions, the ids, the tool versions,
   and the mistakes that already bit. Every session reads it first.
10. **Numbers live in `config/economy.json`**, ids in `config/roblox.json` and the asset config files, and nowhere
    else ([06](06-economy-and-numbers.md), [03](03-uploads-open-cloud.md)).

**Sessions and files**

11. **One build session per step, checked before the next starts.** Two sessions never write the same files at the
    same time. If two must run at once, give each its own files, and when syncing scripts into Studio, name the
    files; a bare sync pushes everything, including the other session's half-finished work.
12. **One Studio batch at a time:** hold `tools/studio_lock.sh` while changing Studio, and never while Blender runs
    on a small machine ([02](02-studio-and-sync.md)).
13. **Never end a turn while waiting on a job** (a Blender run, an upload, a Codex picture). Wait for it, or check on
    it, inside the same turn. A turn that ends early wakes whoever is watching for nothing.
14. **Other games' folders are read and copied from, never written to,** and their Studio places are never opened
    from a session working on this game. Copy the file out, then change the copy; never link to it.

**Quality and proof**

15. **Done means seen working:** a playtest of the step's main feature through the Studio MCP, a clean console (no
    errors or warnings of ours), and a picture at a phone size and a computer size of anything new on screen,
    looked at, not just taken ([20](20-testing-and-release.md)).
16. **A report is a claim, not proof.** Whoever checks a step plays it and looks at the pictures themself.

**Credits (ElevenLabs, Meshy, Codex)**

17. **Ask the user once, at the start, how to spend credits** (ask before each batch, or spend freely within a
    budget). Then: write the list before a batch; make nothing the game won't use; use the cheapest setting that
    meets the standard; log every batch's count and cost in `PROGRESS.md`.
18. **A call that failed, timed out or is slow is never sent again.** It may already be charged. Look for its result
    first. An ElevenLabs take is made once. Meshy runs one model at a time. Two Codex jobs in a row that deliver
    nothing means the usage limit: stop that work and say so.
19. **When a service runs out, stop that work, carry on with whatever needs no credits, and tell the user.** Never
    top up.

## The routine (default, the user can change it)

These are how Roll Up Animals' designer chose to run the build. Use them unless your user says otherwise, and write
any change they make into the game's `CLAUDE.md`.

- **A main session runs the build and builds nothing itself.** It starts one session per step, waits for its
  report, checks it, and only then starts the next. In the Claude desktop app the main session starts each step's
  session itself (with its session tools) without asking each time, once the user has said so. Elsewhere, the main
  session writes each step's brief and the user pastes it into a new session.
- **The grey-box loop comes first.** The core loop runs with plain parts before any art: steps for the skeleton, the
  economy and its simulator, the loop, saves; then art, world, rebirth, live events, sound, the tutorial, more
  zones, pictures, the Robux list, a last pass. See `templates/BUILD_STEPS.template.md` for Roll Up Animals' 21
  steps.
- **Testing depth:** the first steps (the skeleton, the economy, the loop, saves) are tested in depth. After those,
  the designer chose lighter checks: *"just get the main things down and test whats important and then move on"*.
  So each step plays its main feature once, keeps the console clean, and takes one phone picture and one computer
  picture of anything new. The five screen sizes, the server-code review and the deep checks wait for the last
  pass. When the user asks for perfection on a round ("take your time make everything perfect"), each session plays
  its own features all the way through and pictures every new thing at both sizes, the windows at all five.
- **Model and effort:** the reference build ran its main session at the highest effort, and build sessions at high,
  with the hardest steps (the economy, the loop, saves, the tutorial) at the highest. A step that fails its check
  twice runs again one level higher.
- **Two at once, by track** (Rox World's way, when the user wants it faster): the code track (`src/`, config,
  Studio, uploads) is one session at a time; a model track (Blender models and clips) may run beside it, touching
  only its own folders under `art/`. The model track never opens Studio and never uploads: the code track's step
  that brings a model in uploads it. Both add their `PROGRESS.md` lines with an edit, never by rewriting the file.
- **No time estimates.** Never tell the user how long a build or a step will take (the designer's standing wish);
  say what is done and what is next.
- **Ask ahead, stop cleanly** (Rox World): ask an open question a few steps before the step that needs it, so the
  build never waits on the user. When the user says "stop after X", finish and check the steps already running,
  then hold. A choice the user turned down stays one switch away, so going back costs nothing. Keep a list of the
  names already used (zones, items, sounds) and check it before naming anything.
- **No Studio yet** (BreedASlime's way, when the account or Studio isn't ready): build and test what can be run
  locally (the config check, Lune tests, lint, the simulator, a Rojo build), mark each file written that way
  "written offline: type-checked, never run", keep a list of what waits to upload, and let the tools refuse while
  ids are 0. Then one ordered day brings it all into Studio, starting with a first-playtest checklist.
- **The user tries the game when the build is done.** Their notes come back as a message. Each message becomes a
  round: write their words into `CLAUDE.md` first, ask only what can't be read from their words, cut the round into
  steps, and run them the same way.

## How to make it: running a build

### Before the first step

1. Read the game's `CLAUDE.md`, `BIBLE.md` and `PROGRESS.md` in full.
2. Check that Studio is open on this game's place: its place id must match `config/roblox.json`
   ([02](02-studio-and-sync.md)).
3. Start from the first step in `BUILD_STEPS.md` that has no finished entry in `PROGRESS.md`.

### A step's brief (what each build session is given)

A brief must stand alone: the session knows nothing else. Give it:

- the step's goal and its "done" list, in your own words;
- "Read `CLAUDE.md`, `BIBLE.md` and `PROGRESS.md` first, and follow `CLAUDE.md` exactly";
- the bible sections and the chapters of this folder that govern the step;
- what it must not do: publish, create Robux products, write to another game's folder, edit scripts inside Studio,
  or start work that belongs to a later step;
- what to hand back: a dated `PROGRESS.md` entry in that file's form, saying what was tested and what wasn't, with
  pictures under `docs/shots/<step>/` at a phone size (844 × 390) and a computer size (1920 × 1080) for anything on
  screen;
- "never end a turn while waiting on a job".

### Checking a step

The check is short, but it is real:

- `tools/lint.sh` is clean, and `python3 tools/sim_economy.py` prints `ALL TARGETS OK` (once the simulator exists);
- the files the session says it made exist and match the bible; numbers come from config, never typed in;
- the scripts in Studio match the files (the sync's checksum check);
- one play of the step's main feature through the Studio MCP, with your own pictures at a phone size and a computer
  size, looked at, and a clean console;
- nothing was published, no product was created, no other game was touched, no id is another game's;
- the `PROGRESS.md` entry says honestly what wasn't checked.

Send back only what is broken or against the rules: say exactly what is wrong and what "fixed" looks like. Polish
waits for the last pass. After three rounds without a pass, stop and tell the user what is stuck. When it passes,
add one line under the step's entry ("Checked by the main session, date, what was looked at"), save the place if
Studio changed, and start the next step.

### The quality bar (a step fails while any of these is true)

- the console shows an error or warning of ours;
- a phone picture shows anything cut off, overlapping, or too small to tap;
- frame rate in a full zone is under 60 at the phone-size test (judged with Studio in front of other windows);
- something appears before it has loaded;
- anything goes see-through or hides the player;
- a number on screen differs from the config;
- an animal stretches, floats, clips into something, or stands taller than the bible allows;
- the server trusts the client for money, rolls, touches or prizes.

## References

- `templates/CLAUDE.template.md`: a game's rules and decisions file.
- `templates/BIBLE.template.md`: a game's bible, starting from the game-ideas brief.
- `templates/PROGRESS.template.md`: the log's entry format.
- `templates/BUILD_STEPS.template.md`: how to cut a build into steps, with Roll Up Animals' steps as the example.

## Before calling it done

- [ ] Every decision the user made this session is in `CLAUDE.md` with the date and their words.
- [ ] Every design change is in `BIBLE.md` with its reason, and listed in `PROGRESS.md`.
- [ ] `PROGRESS.md` has a dated entry: what was built, what was tested, what wasn't, the pictures, the credits.
- [ ] Nothing that needs a yes happened without one.
- [ ] No key, token or other game's id was written anywhere.
- [ ] The place was saved (and the save checked) if Studio changed.

## Mistakes that already happened

| What went wrong | The fix |
|---|---|
| A test save was written over a real player's save | Work out the save key once, at load, and keep it ([05](05-saves-remotes-security.md)) |
| `save_place` answered "NotNeeded" and the place wasn't saved | Treat that answer as unproven; check that the save happened |
| Two sessions ran at once and a bare sync pushed one session's half-finished scripts into Studio | Name the files on every sync while more than one session is working |
| Background tasks left running during a check opened turns on which the app refused to start the next session | No background tasks during a check |
| Build sessions ended turns while a Blender run or upload was still going, waking the main session again and again | Never end a turn while waiting on a job |
| A failed paid call was sent again and charged twice | Look for the first call's result before anything else |
| Frame rate was judged with Studio behind other windows and looked far worse than it was | Judge frame rate only with Studio in front |
| The owner's own save never looked like a new player's (the creator owns every pass) | Test new-player paths with a test switch or a second account, not the owner's save |
| Over-testing every case slowed the build without finding more | Test what matters per step; the deep checks belong to the last pass |
