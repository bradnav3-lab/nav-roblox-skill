# Graphics tiers: smaller machines get lower graphics by themselves

The owner 2026-11-12: "better machines can still have the better graphics and the smaller machines have the lower
graphics ... enough so that it won't lag, but still has to look good and not too much different." Since that day
every client has a **tier**, 1 to 4 (lowest, low, medium, high). **High is the game as it was built** and must
stay so: a test and a fingerprint check both hold it there (below).

## What a tier changes (numbers: `config/economy.json` "graphics.tiers")

| | lowest | low | medium | high |
|---|---|---|---|---|
| small plants drawn out to (studs) | 160 | 260 | 520 | 1,024 |
| share of the plants | 45% | 65% | 85% | all |
| trees drawn out to (studs) | 420 | 600 | 820 | 1,024 |
| town walkers (and from how far) | 8 (120) | 14 (160) | 24 (200) | 34 (240) |
| night lamps lit | 16 | 28 | 50 | 80 |
| effects quality cap | 0.3 | 0.45 | 0.7 | none |
| swaying tree crowns | 0 | 0 | 10 | 18 |
| sun shadows | off | on | on | on |

Enemies drawn follow the effects cap, as they did before (`camps.lowScale`). What a tier never touches: the
server's world (buildings, props, rocks, every collision box, the terrain), anything about how the game plays,
and the look of anything inside the distances above.

Two things a game script cannot do, so they are left to Roblox's own graphics level: the terrain's grass blades,
and how far the engine draws at all. The streaming radius (1,024) is one number for the whole server.

## Who picks the tier (`Controllers/DetailController`, `client/Detail`, `Shared/DetailRules`)

1. **The Graphics Quality setting** (More > Settings > Graphics), when it is not Auto: Low = lowest, Medium =
   medium, High = high ("graphics.slider").
2. **Auto** (the default): the device starts where its kind starts ("graphics.start": a phone on low, a tablet on
   medium, a computer or console on high), never above what a low graphics level set by hand in Roblox's own menu
   allows, and the **governor** takes it from there. It counts real frames in 4 second windows: two windows in a
   row under 40 frames a second and it steps one tier down; 40 seconds at 56 or more and it tries one tier up
   (at most two above where the device started). A tier it had to give up is left alone for five minutes, twice
   as long each time it fails again. **A step down has to help:** if the first window on the lower tier is not at
   least 8% faster, the device is being held back by something a tier cannot change (a 30 or 50 frames a second
   cap, heat), so the step is undone and not tried again for five minutes. It only judges windows that lie wholly
   in the device's steady pace: in the world, the window in front, no cutscene, no plants still being placed,
   and none of those for the last 8 seconds.
3. **In Studio** `/eb tier <1-4>` forces every client (`/eb tier auto` gives it back). The client prints its tier
   and every change: `[Detail] graphics tier ...`.

Studio draws 15 frames a second when its window is behind another one, whatever the machine. The governor does
not run in Studio until the window has been in front once (a focus or a click); after that a background Studio
walks itself down to the lowest tier, which is a handy way to watch it work.

## The plants and trees each client draws for itself (`Controllers/DecorController`)

About 99,000 of the world's 143,000 mesh parts were ground cover (19 kits: flower fields, grass, ferns, bushes,
pebbles, lily pads) and ordinary trees (16 kits). The server built them and sent every one inside the streaming
radius to every player. Now:

- **The server leaves them out** (`Systems/World`: `decorKits` are skipped, `treeKits` keep their placement Model
  and its one collision box but get no meshes). It keeps one ready-made copy of each kit for the clients in
  `ReplicatedStorage.EB_DecorKit` (`buildDecorKit`, on every server, baked or not; the loading screen waits for
  it). The baked world went from 143,440 mesh parts to 44,365.
- **Each client places them** round its character (and a scripted camera) from `Shared/DecorPlaces`: the layout's
  own rows, grouped into 96 stud cells by `tools/gen_decor.py`. A row is placed with the arithmetic `World.fill`
  used, so at the high tier the parts are the parts the server made.
- A cell's plants are split into layers by a fixed number each row has; a tier draws the layers up to its
  density. A thinner tier therefore shows a part of the same plants, and a tier change adds or removes a layer.
  Trees are never thinned.
- Parts that leave are parked high above the map and used again. A cell near enough to be seen fades in and
  out; the far ring of a high tier appears as streamed parts always did.
- `AmbienceController` sways the crowns of the nearest trees as before: it asks `DecorController.treeParts` for a
  tree's meshes and is told through `onTreeFreed` when they are taken away.
- **A place the player is about to be taken to is drawn ahead.** The server used to pre-stream it with
  `Player:RequestStreamAroundAsync`, which brought the plants and trees too. Every such call now goes through
  `src/server/StreamAhead.around(player, at, seconds)`, which also tells that client where (the player's
  `EB_StreamAt` / `EB_StreamSeq`); the client draws the place for 12 seconds, in a hurry and without the fade.
  **A new teleport or far cutscene uses `StreamAhead.around`, never the engine call directly.** A jump nobody
  announced (a respawn far off, `/eb tp`) is noticed on arrival and filled the same way (0.3 s in Studio).
- A kit that fails to load at server start is tried again every half minute and drawn by every client the moment
  it comes; a client starts with the kits that have arrived after 12 seconds rather than wait for a slow one.

**In Studio's Edit mode the world stands without its plants and trees:** they exist only where a client is
running. Press Play to see the island whole. A picture or a chart made from the Edit-mode world (not from the
layout files) will be missing them.

**Rules for later work**
- A new plant or tree kit is drawn by the server unless it is added to `PLANTS` or `TREES` in
  `tools/gen_decor.py`. A plant kit may have no collider; a tree kit exactly one box; neither a light, a night
  look or anything another system refers to (`tests/Graphics.spec` checks the first three).
- After the layout changes (`Island1_Places.luau`) run `python3 tools/gen_decor.py` and bake the world again
  (`python3 tools/world_bake.py`): `tools/check.sh` fails until both are done.
- A new thing that should thin out on smaller devices reads its number from `Detail.get()` and re-reads it on
  `Detail.changed`. Its high tier value must be what it does today, and it goes in the table above and in
  `tests/Graphics.spec`.

## Proof that high is unchanged

- `tools/perf/decor_sum.luau` sums position, size, colour, turn, material and settings of every plant and tree
  part within 800 studs of the spawn, by kit. Before the change (the server's world) and after (a client at the
  high tier) gave the same sums for 26 of 28 kits to every printed digit; the other two are the kits whose crowns
  were swaying at that moment, and their sums move with the sway round the old value.
  (`build/tiers_backup/*.txt`.)
- A ray through a tree's trunk still meets its collision box.
- `tests/Graphics.spec`: the high row equals the old constants (34 walkers from 240 studs, 80 lamps, effects
  uncapped, 1,024 studs); every tier is no heavier than the next; the client's rows are the layout's rows for
  those kits, number for number; the governor's rules.

## Measured (Studio, the M1 Air; scripts profiled as in the performance pass)

| | lowest | low | medium | high |
|---|---|---|---|---|
| plant and tree parts drawn, the Capital | 582 | 1,079 | 3,961 | 10,272 |
| plant and tree parts drawn, a wooded pond | | 2,034 | 5,007 | 10,791 |
| things in the client's world, the Capital | 35,474 | 36,502 | 41,355 | 46,267 |

The server sends 10,425 things round the pond where it sent about 24,000 (worked out from the plants and trees
that left it, not measured before the change). At the pond a low-tier client holds 15,177 things in its world
where a high-tier one holds 27,890. Client scripts while walking in the
Capital: 2.2 ms a frame at low, 2.9 at high (placing plants as you walk is the client's work now instead of the
engine's). Triangles and draw calls in view barely move between tiers: they are the town, the terrain and its
grass, which only Roblox's own graphics level thins.

## Not done, and why
- **Not measured on a phone.** Every number above is from Studio. The start tiers and the governor's marks are
  first values: the owner's play on real devices decides them.
- **Towns stay heavy.** The Capital still holds about 24,000 server-sent things at every tier (buildings and
  their collision boxes). Bringing that down means a smaller streaming radius with far buildings shown as
  stand-in meshes, which would change the far look on every device: the owner's call.
- Character models (about 230 parts and pieces each) were left as they are.
