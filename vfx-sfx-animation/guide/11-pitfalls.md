# 11. Pitfalls (each one cost real time)

## Looks

- **Too short, too small, too faint**: the first 14 powers fired everything in 0.3 to 0.4 s, with 0.2-stud bolts
  and rings at transparency 0.5. Measure against `guide/01` before showing anyone.
- **Copy-paste between powers**: shared helpers recoloured read as the same effect. Each power owns its shapes.
- **Hidden behind the body**: a shot or lash flying straight away from the camera is seen end-on. Give it a sideways
  sweep or bow, a ring or flat crescent at its end, a fat tail, or a crown at the far end.
- **Balloon, cellophane, painted band, soap bubble, loaf, grey haze**: see `guide/02` "The rules review taught".
- **Full-brightness Neon washes to cream**; a coloured light recolours the world; white-hot that lasts reads as a
  white blob. Half-bright Neon, white light, white for a frame or two.
- **Meshes are centred on their bounding box**: a piece that "rises from the ground" (a wave, a slab, a column) sits
  half underground unless it is lifted by half its height, and lifted again as it grows.
- **Visual size is not the hitbox**: a 6-stud hit radius first drew a ball that filled the screen. Draw what reads
  (about 4 studs for a thrown ball) and show the real radius in the impact.
- **Beam textures run along the image's vertical**: a strip made for a mesh shows turned a quarter on a Beam. Keep
  `beam_*` copies of strips.
- **A ground wave that reaches the caster** stands as a wall in front of the camera, found only in the live game.

## Timing

- **`task.delay` instead of effect time**: hitstop and slow-motion review freeze effects only if they run through
  `cue`, `FX.after`, `FX.tick`.
- **A recipe or effect not retimed after its clip changed** (Fire Fist became one punch; its sound still hit twice).
- **Surge and baked clips are 60 fps**: an ultimate's hit at 1.0 s is frame 60, not 30. A capture that stops early
  shows "nothing happened".

## Animation

- **"Whip" or "twist" in a Surge prompt** spins the chest 200 degrees: the fist lands behind the body.
- **A list of moves in one prompt** comes back as squats, rolls and flips.
- **Most takes come back near-still**: 14 of 42 batches shipped. Never ship a take that doesn't beat the current clip
  by its numbers and its sheet; never re-cut a tuned chain blind.
- **A held prop aimed along the fingers** flips its roll between frames: use a grip mode, and look at clips with the
  prop in hand.
- **Steps override the keyed foot** (hand-written clips): a knee lift must be in the step plan itself.
- **Spins leave the limbs behind** unless the hands and leg targets turn with the yaw.
- **A boss that floats or twitches when knocked out**: check with `check_clips.py`, look with `ko_preview.sh`.
- **The server can't read a clip's length** (0 on the server): keep the lengths as constants; preload every clip on
  the client or the boss stands still the first time.

## Sound

- **Calling ElevenLabs again because nothing came back**: the first call is already running and charging. Never
  poll, never retry; check the flow.
- **A take with its own room** sounds pasted on: prompt "close-mic, dry, no reverb tail".
- **Seventeen uploads per power**: join the one-shots into one pack; loops on their own.
- **Shaping that isn't deterministic** re-uploads unchanged files. Keep `shape` byte-stable.

## Studio and tools

- **Syncing in Play mode** writes nothing (`BAD ... in Play mode`), and the captures after it show the old code.
- **Scripts past 200,000 characters** don't sync the plain way; Studio keeps running the old code without saying
  so. Send big files in pieces (`studio_sync.py` does) and read the sync's output.
- **StyLua reflows code after an edit**: a text replacement written against older formatting silently misses. Edit
  with a strict match that fails loudly, then grep to confirm.
- **A crashed review leaves effect time at 0**: earlier effects stay frozen and reappear. Start Play fresh.
- **Leftovers from the last cast** (foam, frost, cracks) show in the next sheet: restart Play before judging.
- **A sleeping display stops every review**: Studio stops rendering. Keep the Mac awake for the batch
  (`caffeinate -d -u -t 2400` in the background).
- **Light-driven floor changes**: Roblox drops lights when many stack, and the day cycle moves; pin the clock and
  keep stage lights off in reviews.
- **A Decal id is not an image id**: read the image id in Studio (`upload.py` does).
- **New uploads take seconds to appear** in Studio: preload or wait before judging.
- **A clip or sound that fails to load says nothing**: read the output for "doesn't have access permission". An
  asset uploaded under a user does not play in a game a group owns until it is granted (or upload as the group).
- **`execute_luau` has its own require cache**: changes made there do not reach the running game's modules.
- **Screen captures skip BillboardGuis and very short effects**: slow effect time down to catch a frame.
- **Never destroy `FX.folder()`** (workspace `EB_FX`) to clean up between shots: later effects come back half-built.
  Let effects end on their own, or restart Play.
- **Testing a boss win with a dev "defeat" command** hid for a day that a one-hit kill gave nothing: test a win with
  a real hit.
- **When a cast loses its hit**, trace it (Fight Bosses has a server switch, `EB_HitTrace`, that logs each cast, its
  target, each pulse and what it found, each shot, each refused claim). Never leave such a switch on in the saved
  place.

## Keep the pipeline safe

- **Commit or back up `art/`**: Elementborn's `art/` folder (the Blender scripts, the Surge tools, the clip files)
  was deleted from disk once and nothing recent was in git. It was rebuilt from old session transcripts; some clip
  files were lost for good. The scripts are the asset: keep them in git.
- **Generators that write id modules** (`gen_vfx.py`, the animation and sound generators) can drop ids the game
  ships if their inputs are partial. `gen_guard.py` refuses to write a module that would lose ids: keep it.
