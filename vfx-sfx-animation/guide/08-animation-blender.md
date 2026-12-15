# 8. Creature, pet and boss animations in Blender

Everything that is not a human R15 body is animated in Blender **from a Python script**, headless, never by hand
and never with Surge. The owner on the bosses: *"all of the bosses will be built with the blender small animal
pipeline ... so that the animations are all cleaner and the fighting is great"*.

Building the model itself (the block spec, the baked studs, Meshy for rare animals, rigging) is in
the folder's `game-building/` part. This page starts from a built model and covers its clips. Tools:
`reference/tools/blender_creatures/`; examples: `examples/chicken_boss/`, `examples/crocodile_boss/` (bosses),
`examples/duckling/`, `examples/glacier_mammoth/` (animals). Pictures: `reference/pictures/creatures/`.

## How a block creature moves

A block creature is rigid toy parts on joints (Body is the root; Head, Jaw, WingL/R, LegL/R, Tail, Comb ... each
its own part). A clip is a Python function called once per frame that sets each part's turn and offset. The model
never bends: **solid toy parts that never deform** are what make block animation look clean.

```python
def peck(p, f, T=40):
    """Rears back and holds, trembling (the warning), then drives its beak down into the ground: hit on 21."""
    back = seg(f, [(0, 0), (12, 1), (18, 1), (20, 0)])      # 0 -> 1 by frame 12, held to 18, released by 20
    strike = seg(f, [(18, 0), (21, 1), (25, 1), (36, 0)])   # snaps down by 21, held to 25, recovers by 36
    shake = math.sin(f * 0.85) * bump(f, 10, 19)            # the tremor while the wind-up is held
    p.Q = nose_down(-16 * back + 30 * strike) @ roll(2 * shake)   # the root's turn
    p.T = Vector((0, 0.5 * back - 1.4 * strike, 0))               # the root's offset
    legs(p, -10 * back + 18 * strike, -6 * back + 10 * strike)
    p.t("Head", 0, 0.5 * back - 0.8 * strike, 0.3 * back)         # a part's offset
    p.r("Head", nose_down(-28 * back + 42 * strike) @ yaw(4 * shake))  # a part's turn
    p.r("Jaw", nose_down(22 * bump(f, 15, 24)))                    # the beak opens on the strike
    p.r("Comb", nose_down(14 * back - 24 * strike))                # floppy parts follow through
    p.r("Wattle", nose_down(18 * back - 30 * strike))
    wings(p, 28 * back + 10 * strike, fwd=-20 * back + 25 * strike)
    p.r("Tail", q(X, -18 * back + 20 * strike))
```

- `p.Q`, `p.T`: the root's turn (a quaternion) and offset; `p.hop`: a bounce height; `p.r(part, turn)`,
  `p.t(part, x, y, z)`: a part's turn and offset.
- Turns: `nose_down(d)` tips the front down, `roll(d)` tips toward its left, `yaw(d)` turns its front left,
  `q(X, d)` on a hanging leg swings the foot back.
- `blockanim.py` helpers: `seg(f, keys)` (eased keyframes), `snap`, `wave(ph, k, late)` (a sine that snaps to each
  side and holds; `late` shifts it for follow-through), `bump(f, a, b)` (0 up to 1 and back between two frames),
  `hops(ph, n)` (bounces), `level(p, part)` (keep a hanging part level while the root tips: feet under a rocking
  body), `then`, `swing`, `lift`, `about`, `circle`.
- The file ends with a list: `CLIPS = [("Idle", 36, idle), ("Peck", 40, peck), ...]` (name, frames at 30 a second,
  function).

## How every clip must feel

The rules (Unbox An Animal's penguin rules, at boss weight for bosses):

- **A bounce with a squash on landing.**
- **Big angles that read from 60 studs.**
- **Snap: move fast, hold 4 to 8 frames, move fast.** Never a slow even sway.
- **Follow-through on every floppy part** (combs, ears, tails, wattles, wings), each on its own delay.
- **One special move** per animal that is its own (a penguin's belly slide, a mammoth's trunk swing).
- **Solid parts that never bend.**
- **Idle is alive**: rocking foot to foot, little bounces, the animal's own tic (a chicken's head jerk).

## Bosses

`bossclips.py` holds the clips every boss shares. A boss's `anims.py` runs it into its own namespace, sets `BODY`,
and writes only its attacks:

```python
exec(open("art/pets/bossclips.py").read(), globals())
BODY = dict(kind="biped", legs=("LegL", "LegR"), arms=("WingL", "WingR"), head="Head", jaw="Jaw", tail="Tail",
            floppy=("Comb", "Wattle"), ko="side", bears=("WingR",), ko_fold=0.0, ko_top=25.0)
defeated, dizzy, shakeoff = make_defeated(BODY), make_dizzy(BODY), make_shakeoff(BODY)
CLIPS = [("Idle", 36, idle), ("Rest", 96, rest), ("Wake", 45, wake), ("Walk", 20, walk),
         ("Peck", 40, peck), ("Peck3", 62, peck3), ("Flap", 58, flap), ("Stomp", 64, stomp),
         ("Hit", 16, hit), ("Defeated", 60, defeated), ("Dizzy", 48, dizzy), ("ShakeOff", 74, shakeoff)]
```

- `kind`: `"biped"` (two legs: birds, gorillas, kangaroos), `"quad"` (LegFL LegFR LegBL LegBR), `"flier"` (hovers,
  legs dangle) or `"spider"` (eight legs).
- **The clips a boss needs:** Rest (asleep, eyes shut), Wake (springs up into the fight), Idle (the fight stance),
  Walk (on the spot; the game moves it), each attack, Hit (a flinch), Roar (summons and enrage), Defeated (goes down
  and lies there), Dizzy (lies there, loops), ShakeOff (gets back up, shakes like a wet dog).
- **No red warning circles.** The wind-up is the only warning: held **0.45 to 0.7 s** (0.4 to 0.6 at the first, easy
  boss) with a tremor, then a fast strike. The server times its hits by the clip's hit frame, so write each attack's
  hit frames in the file's docstring and in `clips.json`, and keep them in step:

  ```
  Peck   rears back (0 to 12), holds and trembles (12 to 18), drives its beak down: hit on 21 (0.70 s)
  Peck3  three quick pecks, left, right, centre: hits on 14, 24, 34
  Flap   wings up high and leans back (0 to 19), then three big flaps forward: gusts on 22, 30, 38
  Stomp  crouches (0 to 17), leaps 4 studs, slams down: hit on 34 (1.13 s)
  ```
- **Knocked out, a boss lies ON the ground and stays down** (*"a lot of them float or look weird lying on the
  floor ... fix them all so that they all just lay down fully knocked out correctly"*). `BODY["ko"]` is `"back"`,
  `"over"`, `"side"` or `"belly"`; limbs are laid on the ground with `settle`; the pose is set down on the parts' real
  corners (`p.exact`). Look at every boss's pose in seconds, without building: `ko_preview.sh [id]`
  (`pictures/creatures/boss_knockout_poses.png`).

## Checks (0 faults before anything ships)

```bash
art/pets/make.sh <id>                                   # spec -> build in Blender -> a check sheet of every clip
tools/one_blender.sh -P art/pets/check_clips.py         # the clip checks
```

`check_clips.py` (nothing rendered):

- Idle, Idle 2 and Walk must loop: every part in the same place on the last frame as on the first;
- nothing sinks into the ground or floats (unless the clip lifts it on purpose), on any frame;
- no part jumps more than 75 degrees or 1.5 studs between two frames (a pop);
- a knocked-out boss lies on the ground: on Defeated's last frame and every Dizzy frame the part it lies on is
  within 0.12 studs of the ground, and through Dizzy its body does not move at all.

A boss's `checks.json`: `"once"` (clips played once, not loops) and `"sinks"` (clips that sit it down on purpose:
its legs go under the floor). Look at the sheet (`render_block_sheet.py`) before you call it done:
`pictures/creatures/chicken_boss_sheet.png` is what a good one looks like.

**Two Blender jobs at most, one render at a time** on a small machine (`tools/one_blender.sh` takes a lock).

## Into Roblox

```bash
art/pets/roblox/to_roblox.sh <id> <PartName>
#   export_pet.py (FBX) -> upload the model (tools/opencloud.py, "Model") -> rest.py (reads its bones in Studio)
#   -> to_roblox_pet.py + pet_kfs.py (each clip into a KeyframeSequence) -> upload_clips.py ("Animation")
#   -> roblox/anim_ids.json {Clip: id}
art/pets/roblox/clips_only.sh <id>     # the clips changed and the model did not: never to_roblox.sh then,
                                       # or the rebuilt model goes up as a new asset
```

A model already uploaded (its `model_id` newer than the built .glb) is not uploaded again. An animal with glowing
parts gets its emissive mask uploaded as a Decal (`glow.py`). Open Cloud sometimes answers "Unknown Error": the
script tries the same upload again three times, 12 s apart. If the place belongs to a group, upload as the group
(the folder's `game-building/` part covers it) or the model will not load into it.

In the game, the server cannot read a clip's length (it is 0 there): keep shared clip lengths as constants, and
fetch every boss clip on the client ahead of the fight (a clip not yet downloaded shows the boss standing still).

## Meshy animals and transformation forms

- **A Meshy model** (rare animals only, from an approved picture) has **soft bones** with skin that bends, and the
  rules turn the other way round (the owner: *"make the animations subtle and not too much so that there is no weird
  stretching"*, then *"rocking like a solid piece looks bad"*, then *"animated a tiny bit more"*):
  - the bones do the moving (the head turns and nods, the chest breathes, legs step, ears, wings and arms follow
    late, the tail sways); the body as a whole only rises and settles a hair;
  - every turn is small: head 13 degrees at most, a leg 11, the tail 12, ears and wings 9, the chest 2; the builder
    measures every edge on every frame and says so if one stretches;
  - slow, and nothing snaps except an eyelid: a blink is two frames down, one shut, three up;
  - the face is never still for long: it blinks, glances before it turns its head, squints when happy.
  `meshy_clips.py` holds the four clips every such animal shares (Idle, Idle 2 and the rest).
- **A transformation form** (a phoenix, a river serpent) is a hero model built by `reference/tools/forms/` and
  **posed in code**, bone by bone, every frame (`reference/luau/runtime/PactForms.luau`: every bone a flat child of
  the root; the body follows the flight path, wings beat, the jaw opens on attacks). No uploaded clips: it reacts to
  the flight in real time.
