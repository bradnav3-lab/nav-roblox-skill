# 7. Player animations with Surge (R15 only)

**Surge** is the name some animation services give Tencent's **HY-Motion 1.0**: a model that turns a sentence into
a human motion. The open weights are run unmodified on **your own Modal GPU** (no subscription), mapped onto
Roblox's R15 rig, cut so the contact lands on the move's hit frame, and uploaded as Animation assets.

**Only for human R15 bodies** (the player's moves, human NPCs). Animals, bosses, pets, monsters and transformation
forms are made in Blender (`guide/08`).

Tools: `reference/tools/surge/hymotion_gpu.py` (the Modal app), `reference/tools/surge/motion_gpu.py` (Kimodo, the
backup), `reference/tools/anim/` (gen.py, takes.py, arts.py, arts_takes.py, retarget.py, rig.py, lib.py, baked.py,
sketch.py, review.py, to_rbxmx.py, upload.py, and every clip file `c_*.py` with its prompts and choices).

## Licence (tell the owner before the first take)

The HY-Motion 1.0 Community License says its output **may not be used or shown in the EU, the UK or South Korea**.
A Roblox game cannot block those regions, so this is the owner's call to make knowingly; the first owner chose
Surge anyway. Kimodo (NVIDIA's model, `motion_gpu.py`) has no region limit and is the fallback.

## Setting up Modal (once, on your own account)

Never use or ask for anyone else's Modal token, and never write a token into a file you share.

1. Make a Modal account and install its command line (`pip install modal` or `uv tool install modal`).
2. `modal token new --profile <your profile>`: the token goes into your own `~/.modal.toml`. Never print that file.
3. A Hugging Face token as a Modal secret named `huggingface` (the weights are public; Kimodo's Llama text encoder
   needs a token with access to `meta-llama/Meta-Llama-3-8B-Instruct`): `modal secret create huggingface
   HF_TOKEN=...` typed by the owner, never pasted into chat or a file.
4. Copy `hymotion_gpu.py` (and `motion_gpu.py`) into the game's `tools/`, and `reference/tools/anim/` into
   `art/anim/`. Deploy:

   ```bash
   MODAL_IMAGE_BUILDER_VERSION=2025.06 MODAL_PROFILE=<your profile> modal deploy tools/hymotion_gpu.py
   ```

   It runs on an L40S (the 1B motion model and its Qwen3-8B text reader need about 26 GB); the weights (about
   20 GB) download once into the `surge-cache` volume. The GPU sleeps when idle; the first call after a sleep loads
   the weights. Deploy again after editing the file (a warm container of the old version can answer for a couple of
   minutes: a take's meta `worker` number says which).
5. `art/anim/gen.py` reads `MODAL_PROFILE` from the environment. **It costs money by the minute**: a batch of six
   1.5 s takes is a minute or two of GPU. Ask before a large batch.

## Making takes

```bash
MODAL_PROFILE=<your profile> python3 art/anim/gen.py make Gen_FlM1 "<prompt>" --dur 1.2 --cfg 3.5 --n 6
```

Takes land in `art/anim/gen/<name>/`, mapped to R15 in `art/anim/baked/<name>_<k>.json`, with a stick-figure sheet
each in `art/anim/out/review/`. **Write every batch with its prompt in a file before it is made**
(`arts_takes.py` is the pattern: `BATCHES = { name: (seconds, prompt) }`, `list`, `run`), and never make a batch
whose takes are on disk.

Use `--cfg 3.5 --n 6` (the default 5 overacts).

## Prompts (what the shipped clips taught)

- **Start "A kung fu fighter stands facing forward ..."** ("A person facing forward ..." for jumps and dashes) and
  **end strikes with "keeping the feet planted"**. Without them a punch turns the whole body round.
- **One move per prompt, 1.2 to 2.2 s** (a one-two, or a gather and push, counts as one). A list of moves comes back
  as wild squats, rolls and flips.
- **Never "whip" or "twist hard":** the model spins the chest 200 degrees or more and the fist ends behind the
  body. Ask for the strike held at the target and let the coil come by itself.
- **Hold the contact:** "holding the arm locked out at the target for a moment".
- **Every right "straight" crossed to the left of centre** and landed behind the head from the camera. Prompt a
  strike two or three ways ("a little to the right of centre") and pick from all of them.
- **Ultimates:** a wide stance, a slow tense gather "with tense shaking arms", then the big pose held.

Prompts that shipped (Flame, `reference/tools/anim/arts_takes.py`; F = "A kung fu fighter stands facing forward",
HOLD = "holding the arm locked out at the target for a moment, keeping the feet planted"):

| Clip | Seconds | Prompt |
|---|---|---|
| M1 jab | 1.2 | F in a fighting stance and throws a single fast left straight punch straight ahead at head height, HOLD. |
| M1 cross | 1.3 | F in a fighting stance and throws a single fast right cross punch a little to the right of centre at head height, HOLD. |
| M1 uppercut | 1.4 | F in a fighting stance, dips low and throws a single rising left uppercut that finishes with the fist above the head, holding the fist up for a moment, keeping the feet planted. |
| M1 finisher kick | 1.7 | F in a fighting stance and throws a single powerful right side kick out at waist height, holding the leg stretched out for a moment, then lands back in the stance. |
| Z Fire Fist | 2.0 | F, snaps a quick left jab, then lunges into a deep front stance and drives a huge right straight punch forward at chest height, HOLD. |
| C Flame Ring | 2.0 | F, crouches low crossing both arms in front of the chest, then bursts upright and throws both arms out wide to the sides with the chest lifted, holding the wide pose for a moment, keeping the feet planted. |
| V Inferno Pillar | 3.4 | F in a wide low horse stance, slowly draws both fists down beside the hips with tense shaking arms, then heaves both arms up high above the head with open palms and holds the pose with the arms raised, keeping the feet planted. |
| F Flame Jet | 1.6 | A person facing forward crouches, then bursts forward into a fast low sprint with both arms thrust straight back behind the body, leaning far forward. |

Give each element its own body language (the starters' batches): Flame long, low, straight lines; Tide flowing,
circular, open palms; Stone rooted, heavy, low; Gust light, circling, open hands; Sand heavy, wide, pouring.

## Picking a take: numbers first, then look

A sheet doesn't show where a fist lands. Use the numbers:

```bash
python3 art/anim/takes.py peaks Gen_FlM2        # every take of the batch: each strike's time, where, how long held,
                                                 # the chest's turn and range, the fist's distance from the head sideways
python3 art/anim/takes.py probe Gen_FlM2_4      # frame by frame
```

- A fist landing **under about 1.1 studs from the head sideways hides behind it** from the camera behind.
- A chest range **over about 200 degrees** means the model spun the body round: throw the take away.
- A strong take: the striking part peaks at **28 studs/s or more**, the contact is held, the body reads from behind.
- **Many takes come back near-still.** Of 42 batches for the starters, 14 shipped. A take ships only when its
  numbers and its sheet beat the clip already there. A tuned punch chain is never re-cut blind.

Shortlist two, look at their sheets, then cut the clip and look at it from `back` and `game` views.

## Cutting, exporting, uploading (`arts.py`)

`arts.py` holds a table of the game's clips: `CLIPS = { "Fire_M1_2": (["Gen_FlM2"], "RightHand", "strike"), ... }`
(the batches it may come from, the striking part, the kind: `strike`, `kick` or `cast`), `PICK` (a take chosen by
hand), `SHIP` (what goes to the game).

```bash
python3 art/anim/arts.py pick [Clip ...]     # score every take, cut the best, draw out/review/arts_<group>.png
python3 art/anim/arts.py export [Clip ...]   # <Clip>.rbxmx and <Clip>_U.rbxmx (the upper-body copy for walking)
python3 art/anim/arts.py upload [Clip ...]   # Open Cloud (tools/opencloud.py, "Animation"); writes the new id into
                                             # the game's AnimIds; the replaced entry is kept in previous.json
```

How a clip is cut:

- it **starts where the body is upright** (a take that opens bent over pops out of the guard);
- the **contact** (where the striking part stops after its fastest moment, the arm locked out) lands **on the clip's
  `Hit` marker**, which is the server's `hitAt`: the frame data never moves;
- the **wind-up before it plays up to 2.4 times as fast** as the take (up to 2.5x reads fine);
- a **slow kime** holds the contact (0.03 s of the take spread over 0.1 s), about 3 frames, M1s 5 to 8;
- then **the take's own recovery**;
- **`_U`**, the same frames on the upper joints only, for casting while walking. Ultimates play full body.

## The mapping (`retarget.py`)

HY-Motion's skeleton is SMPL-H's 52 joints; `retarget.py` maps it to R15. The head isn't levelled. **Hands stay
above the floor** (R15 arms are long for the body: palms on the ground sank 1.5 studs into it, so the arm swings up
about its shoulder, the elbow's bend kept). Flags: `--air` for dashes; `--air-tight` for a jump made in mid-air (it
takes off the take's whole jump arc so the game's lift does the rising); `--loop MIN MAX` for loops; `--lock-turn`
to keep the facing.

## Animation craft (the rules every clip is checked against)

From `reference/source-docs/ANIM_VFX_GUIDE.md` (sections 1 and 3, read them in full):

- **Build for the camera behind** (12 studs back, 4 up). Cock the striking fist out wide where the camera sees it (by
  the ear, outside the shoulder, back past the hip). **Land strikes beside the head, not behind it**: a jab about 13
  degrees left of centre, a cross 13 degrees right; lean the chest away (a waist roll of about 14 degrees) so the head
  slips off the line; an uppercut finishes above the head; a kick lands out past the side of the body.
- **Big, committed wind-ups**, the whole body in it, wide stances. Anticipation, a fast strike, a held contact, a
  recovery.
- **Charges hold a big readable pose with a tremor.**
- **Swords:** the grip mode (one hand, two hands, reverse); the swing trail follows the blade's real path. See
  `ANIM_VFX_GUIDE.md` 1.5.
- **Punch chains that swing:** each punch ends wound up for the next (a pendulum), so the chain flows (1.6).
- **The checks** (`build.py` / `clips.ALLOW`): AI takes trip the checks the way hand-made chains do (the head and
  chest boxes are bigger than the meshes, feet skate as they pivot). Record the values in `ALLOW` with the reason,
  once the frames look right.
- **A clip or sound that fails to load makes no script warning.** After the first cast of anything newly uploaded,
  read the output for "doesn't have access permission" (an asset uploaded under a user does not play in a game a
  group owns until it is granted: the folder's `game-building/` part covers grants).

## Hand-written clips (when no take will do)

`reference/tools/anim/` also has the pose solver (`pose.py`, `rig.py`, `chain.py`) used to write clips key by key in
Python (`c_flame.py`, `c_brawler.py`, the swords' `c_blade_*.py`): a punch is a few key poses solved so the fist
lands on a target point on the hit frame. The punching-bag punch of Fight Bosses was written that way. Use it for
loops, idles and anything Surge keeps getting wrong.
