# 1. The bar: what a finished effect looks like

Read this before making anything. Every number here was measured on effects the owner rejected and on the ones he
accepted.

## Why the bar is this high

The owner tested the first 14 powers of the avatar game and rejected every effect, animation and sound:

> they need a overhaul and completely reworked and make way better. they all need to be 100X more dramatic and cooler
> and louder and longer and better and everything looks too bland and like nothing is happening ... needs to be
> better then blox fruits ... The sounds are the most important parts and if they are off this game won't work ...
> these affects NEED TO GRAB ATTENTION.

For the boss game: *"the vfx needs to be amazing. the same pipeline that was used to make the powers like the meteor
art"*, and for fights: *"the fighting system must feel beautiful and so good and just feel great"*.

He sent screenshots of Blox Fruits as the bar. What the best Roblox combat effects share:

- effects **fill the screen**;
- **white-hot cores with glow round them**;
- **many layers at once** (a column, rings round it, arcs crackling through it, debris, embers);
- **constant motion** (swirls, spirals, rings racing out);
- **dark silhouettes against bright light**;
- **saturated colour**.

## What was wrong the first time (so it is never built again)

| Fault | Measured |
|---|---|
| Short | every skill fired its whole payload in 0.30 to 0.40 s; most pieces lived 0.1 to 0.45 s |
| Small and thin | arcs and bolt cores 0.05 to 0.5 studs, rings 0.04 thick. From the camera 12 studs behind, a hit lands 19 to 24 studs from the lens: a 0.2-stud bolt is a few pixels |
| Faint | rings at transparency 0.45 to 0.65, glow 0.5 to 0.72; only haze lasted past 0.6 s |
| Little screen punch | shake 0.25 to 0.6, a 3 to 7 degree FOV kick, caster only; impact frames with no silhouettes |
| Copy-paste | shared flame, water, bolt and ring helpers recoloured from power to power; every ultimate the same template |
| Nothing reacts | hits showed only a damage number; transforms, blinks, shield pops, heals were silent |
| Animations | strikes 0.78 to 0.88 s long, wind-ups at the speed cap, frozen tails, forward strikes hidden behind the head |

## The bar, for every move

1. **Its own identity.** Every power has its own shape language, palette, material mix, motion and sound. Nothing
   it draws may be another power's piece recoloured. Shared code is only the camera and screen grammar (`ArtKit`)
   and the plumbing (`ArtTools`); the shapes on screen are the power's own.
2. **Four phases, every move:**
   - **anticipation**: the body charges (glow, gather, sparks, rising motes, the ground reacting);
   - **release**: exactly on the move's hit time (`spec.hitAt`), plus a delay for things that fall;
   - **impact**: a flash core, a 3D shockwave, debris, a screen beat;
   - **aftermath**: the element stays (burning ground, a smoke column, wet ground, crackling arcs, a crater,
     drifting embers, settling sand).
3. **Scale for the camera behind** (about 12 studs back and 4 up):
   - an M1 (basic attack): a contact piece at least 2.5 studs across, a trail along the whole swing at least 0.6
     thick;
   - a skill: its main shape 8 to 20 studs; nothing that carries the move under 0.6 studs thick;
   - an ultimate: fills the screen, 30 to 80 studs; the camera sees it from the charge to the end;
   - big pieces go **off-axis** (sideways sweeps, tall columns, rings across the line, the big piece at the far
     end), never only straight ahead behind the caster, where the body hides them.
   - Rule of thumb: an M1 effect is about one body height, a skill two to three, an ultimate about ten (Inferno
     Pillar is drawn 48 studs tall over a 30-stud hitbox).
4. **Duration:** skills read for 0.8 to 1.5 s with an aftermath of 1.5 to 3 s; ultimates own the screen 2.5 to 5 s
   with an aftermath of 3 to 6 s. Hits never vanish in a blink.
5. **Bright and solid:** Neon hearts that bloom, half-see-through glow round them, white-hot for only a frame or two
   and then the power's hot colour. The thing that carries the move is at most transparency 0.35. Big flashes
   light the ground (few, short lights).
6. **Screen punch** by tier (light, skill, heavy, finisher, ultimate): shake, FOV kick, bloom, hitstop. Ultimates get
   a charge dim, an FOV pull, impact frames with the fighters' silhouettes, and viewers nearby feel them too.
7. **Real 3D:** water is lit glass that falls and wets the ground; rock and metal are real chunks that clatter;
   fire, energy, light and air are glowing or glass volumes. **Only soft smoke, dust, haze, cloud and steam stay
   soft sheets**, and only after the event. No camera-facing stars, splats or painted strips.
8. **Hits react on the victim** in the power's own look, for every kind of move.
9. **Performance:** counts scaled by the device's quality, garnish marked `minor`, budgets kept (240 to 260 volume
   puffs, 140 drops, 120 chunks, 6 lights alive at once), a far-off cast skips its work.

## Look at the pictures

`reference/pictures/` (all taken from the game camera on a test stage, a "Caster" dummy, frames in slow motion):

- `finished/`: the accepted look. `meteor_v_game.jpg` (the cosmic ultimate), `sand_v_game.jpg` (the sandstorm),
  `flame_v_game.jpg`, `tide_v_game.jpg`, `stone_v_game.jpg`, `gust_v_game.jpg`, a few skills and the M1 finishers
  (`*_m1_4_game.jpg`), and one far shot (`stone_v_far.jpg`).
- `before-after/`: the same move before and after the overhaul (`*_1_old.jpg` then `*_2_new.jpg`), and the four
  fixes of the second look:
  - `sand_x_billow_1_loaf.jpg` -> `_2_heap.jpg`: one cloud mesh laid flat read as a loaf of bread; a heap of
    tumbling lobes reads as a billow;
  - `gust_c_1_soap_bubble.jpg` -> `_2_ribbons.jpg`: a smooth glass ball reads as a soap bubble; wind is turning
    ribbons;
  - `tide_v_1_highlight_ribbon.jpg` -> `_2_fat_foot_spray.jpg`: a white ribbon scrolling up a still water jet read
    as beads in a pipe; a jet is fat at the foot, thin at the head, with spray thrown off the head.
- `clip-sheets/`: Surge animation takes for each starter power, drawn as stick-figure sheets.
- `creatures/`: a block boss and a block animal from Blender, and the knocked-out poses of every boss.

Open the before and after pairs side by side whenever a new effect "looks fine": the old ones also looked fine to
whoever made them.
