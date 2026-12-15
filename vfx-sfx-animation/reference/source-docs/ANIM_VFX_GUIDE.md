# Animation and VFX guide: how Elementborn moves and effects are made

**Read this before touching any clip or effect.** It's how the owner wants animation and VFX built, what makes them
look good, and the exact tools. The bible says *what* each move is (Sections 5, 15 and 16); this says *how* to
build it to the standard. **The default for every new move, power or effect, now and later (the owner 2026-11-06):
Surge animations on human bodies (sections 1.7 and 1.9), Blender animation for everything that isn't human
(section 1.11), and real 3D effects (section 1.10, the recipe).** The Flame power
(2026-11-03) is still the bar for size, timing and readability: the owner approved it, so don't change it unless he
asks; its painted flipbook look is the older way, kept only on Flame's and Gust's other moves. Why the method
exists, and the research behind it: `docs/ANIM_VFX_METHOD.md`.

**Read with this, since 2026-12-10:** Flame, Tide, Stone, Gust and Sand were rebuilt as Art modules
(`src/client/Arts/<Art>.luau` on `src/client/ArtTools.luau`), so nothing of Flame's or Gust's keeps the flipbook look
any more. The steps for a new power, sword, style or ranged weapon are `docs/NEW_POWERS_AND_SWORDS.md`; the bar and
the lessons are `docs/ARTS_OVERHAUL.md`. Where this guide says `art/vfx/review.py`, use `tools/art_review.py <power>
<move> --times ... --views game,side` (it needs no clip frames on disk; most were lost), then `tools/art_cast.py
<power>`. **Every new sound is made with ElevenLabs** (the owner 2026-12-10), never picked from the Creator Store:
`docs/NEW_POWERS_AND_SWORDS.md` "Sounds".

## 1. What the owner wants

- **The bar is the top tier of Roblox combat games** (Blox Fruits level). He judges by looking: a move must read
  clearly, feel powerful, and its animation and effects must work as one.
- **A quick check, then the owner judges** (2026-11-05; it replaced looking at every frame). Clips and effects are
  still never written blind from numbers: one game-camera capture per move catches what's broken. Phase 1's
  first pass was authored that way and the owner rejected it as stiff and generic.
- **Every new clip starts from Surge** (the owner, 2026-11-05). Surge is NoCapMocap's text-to-motion model (Tencent's
  HY-Motion 1.0). The owner watched Kimodo remakes of the Brawler and Iron Jian chains next to his Surge originals and
  found Surge "levels above", so the Surge chains stay and new clips (strikes included) come from Surge. They go
  through the pull, cut and retime flow of section 1.7, onto the server's frame data; we make them on our own
  GPU (`art/anim/gen.py`, section 1.9). Kimodo (`art/anim/gen.py`,
  section 1.8) is the backup; hand-authored Python poses (section 2.2) are the last resort. The rules in this section
  and section 3 are what each take is prompted for and judged against.
- **Surge is only for human bodies** (the owner, 2026-11-06): the player's character and human NPCs (enemies,
  quest givers, trainers, all Roblox R15 characters). Creatures, creature bosses, Pact forms, mounts and anything
  else that isn't a human body are animated in Blender with other methods, never Surge (section 1.11).
- **Surge's licence, the owner's call** (2026-11-05): HY-Motion's licence, which NoCapMocap's Terms pass on, bars using
  or showing its output, edited or not, in the EU, UK and South Korea. The owner was told and chose Surge anyway. Don't
  re-argue it; keep each Surge clip's source recorded (the workshop README), so the clips can be found if that changes.
- **Effects are real 3D, never "images popping up"** (the owner 2026-11-05 on the water, made the default for every
  power on 2026-11-06). Things have volume, catch the light, fall with gravity and land: water is lit glass that
  splashes and wets the ground, ice is clear glass that shatters into chunks, rock is real rocks that clatter and
  settle, fire and air are glowing or glass volumes. Camera-facing sprites, painted strips and crescents, flash stars
  and glowing smears are out; only soft smoke, dust and haze stay soft sheets. Section 1.10 has the recipe and the
  modules.
- **Animation and VFX are made together.** The fire bursts on the frame the fist lands; the hand ignites during the
  load; the ground scorches after the wall of fire passes.
- **Strikes load up and twist** (the owner, 2026-11-03, on the fire punches). Every strike coils first and then whips
  through with a big chest rotation. Small arm-only motions are the first thing he notices.
- **Each element has its own identity**, including its Sky Step (double jump) look.
- **Custom art, not stock.** The VFX textures that remain (soft smoke and dust sheets, ground decals, the older
  painted look) are painted in code (`art/vfx/make_textures.py`), never Roblox's built-in
  particle textures or a third-party library. That keeps the look unique and licence-clean. VFX Studio and similar
  plugins were researched and rejected (2026-11-03): the same engine, slower for a code-first workflow, and an
  unclear asset licence.
- **Process:**
  - Show the owner the plan before a new element or phase.
  - Report what to try, with the exact `/eb` commands.
  - Send a contact sheet or showcase image of the final frames.
  - Only send real tests: something he can see or play.

### 1.1 Build for the gameplay camera (the owner, 2026-11-04: "I can't even tell when he's throwing a punch")

The game's camera sits behind the fighter, about 12 studs back and 4 up. **Anything thrown straight ahead is hidden
by the fighter's own body from there**, so a move that reads from the side can be invisible in play. Check every
move from the `game` view first (`sketch.py --views game` offline, `review.py --views game` in Studio).
- **Strikes:**
  - cock the striking fist out wide where the camera sees it (by the ear, outside the shoulder, back past the hip);
  - land it beside the head, not behind it: aim a jab about 13 degrees left of centre and a cross 13 degrees right;
  - lean the chest away (waist roll about 14 degrees) so the head slips off the line;
  - an uppercut finishes above the head;
  - a kick lands out past the side of the body (a kick at the target's middle disappears behind the hips).
- **The fire draws the motion:**
  - a burning trail follows the fist along its whole path (the arc is what the camera sees);
  - the contact blast runs along the arm's real line, out past the body's outline.
- **Swooshes (crescents) must face the camera.** A crescent that bulges forward is edge-on from behind, a thin
  line. Tilt it up toward the camera (bulge along forward plus 0.9 up) or stand it up across the view (bulge
  sideways, roll 90 degrees).
- **Forward attacks put their biggest piece at the far end.** A jet or lance is seen end-on, so the blast where it
  ends, and shock rings across its line, are what read.
- **Flat strip meshes this wide read as a solid floor** (an `fx_ring` scaled past about 20 studs). Use the `ring`
  decal for ground shockwaves.

### 1.2 Timing and impact (Nintendo and fighting-game numbers, researched 2026-11-04)

- **Hold the contact pose (kime) about 3 frames** after the hit frame before recovering; the eye reads poses, not
  in-betweens. M1s hold from 5 to 8.
- **Hitstop by tier, 70 / 100 / 170 / 200 ms** (M1, skill, finisher, ultimate; PvP capped at 100 except finishers),
  on the Smash scale. 30 ms read as a dropped frame. The freeze eases back to full speed over two frames
  (`AnimController` SETTLE), and the fighter that was hit shakes side to side (up and down in the air), dying away
  by the end of the freeze (Sakurai). The hurtbox never moves.
- **Charges hold a big readable pose with a tremor** (the Smash charge): Inferno Pillar holds its overhead Y for 8
  frames.
- **Scale tiers:** an M1 effect is about one body height, a skill two to three, an ultimate about ten (Inferno
  Pillar is drawn 48 studs tall over its 30-stud hitbox).
- **Ultimates own the screen:** `FX.dim` warms and darkens the world under the charge (the caster and anyone near
  the target) so the fire is the brightest thing on screen, `FX.fovPull` narrows the caster's view, then impact
  frames and an FOV kick on the release.
- **Small spurts before the boom:** pre-blasts in the last 0.3 s of a charge sell the eruption.

### 1.3 Loading and smoothness

- `AnimController` preloads every player clip when the client starts (`ContentProvider:PreloadAsync`, your power
  first), loads every track on spawn, waits for each asset (`Length > 0`) and plays it once at no weight, so a move's
  first cast starts on its first frame. The character carries `EB_AnimsReady` of `EB_AnimsTotal` for QA.
- A clip that runs to its end blends out into the idle or walk (`FADE_END`); casts blend in over 0.08 s (0.05 when
  one move chains into the next).
- Other players' characters animate at full rate (`Animator.PreferLodEnabled = false`).
- **Judge smoothness at a real frame rate.** An unfocused Studio window renders at 15 fps (measured 2026-11-04:
  66 ms frames with 5.6 ms of work), which makes any animation look choppy. Check the frame rate (Shift+F5) before
  judging, and judge final feel in a live server.

### 1.4 The amplify recipe (how Flame reached the bar)

The owner played the amplified Flame on 2026-11-04 and called it comparable to Blox Fruits ("that looks way better").
These are the exact steps that got it there. Apply every one, move by move, to any element.

**Clips** (`c_flame.py` is the worked example)
- **M1 1 to 3 are full body.** The `_U` copy plays over the walk. Each strike follows the same frame plan:

  | Frame | Key | What happens |
  | --- | --- | --- |
  | 0 | the guard | |
  | 2.5 | the load, `"hold"` | the striking hand cocked out wide where the camera sees it (by the ear, outside the shoulder, low by the knee); the chest coiled the other way |
  | 4 | the arc breakdown | the hand on its curve, out wide (x about ±2.6), reach about 0.8 |
  | 5 | contact | full reach (`aim`, stretch 0.4); waist yaw about ±30 and roll ±14 so the hand shows beside the head |
  | 6 | overshoot, `"hold"` | stretch up 0.15, the chest 3 degrees further |
  | 8 or 9 | kime, `"hold"` | the contact pose held |
  | end | the guard, `"hold"` | |

  - Also on every strike: `steps=lunge(2.5, 5, back, end)` (the lead foot steps in 0.45 studs), `post=m1(5)` (a body
    shake on contact), `lead={"root": 1, "waist": 0.5, "neck": -1}` and `hands="root"`.
- **The three strikes land in three different places** so the chain reads from behind: left of the head, right of the
  head, then above it. The finisher lands high and out past the side of the body.
- **Skills** use the same load, arc, hit, overshoot and kime at the spec's frames, plus:
  - a step into a long stance on the hit;
  - `jolts` on each contact;
  - a `tremor` through any held release.
- **Ultimates:**
  - a big peak pose held for about 8 frames, with a strong tremor (1.4);
  - a snap down into a crouch 2 frames before the release, then a step in on it;
  - `jolts` of 2.8 on the release and about 0.9 on each pulse.
- **Look at the `game` view first:** `sketch.py <Clip> --views game` offline, then `review.py` in Studio.

**Effects.** Each element gets helpers shaped like fire's in `PowerFX`:
- **Layers:** `fireLayers(pal, w, speed)` is a ribbon with an additive core layer over a normal-blend body layer, on a
  `beam_*` texture.
- **Trail:** `fireTrail(c, part, from, to, w)` is a ribbon on `FX.track` that follows the striking hand from the load
  to just past contact. Its tail dies away after the strike.
- **Contact blast:** `fistBlast` puts pieces along the arm's real line, out past the body's outline, with the biggest
  piece at about 0.8 of the length.
- **Swoosh:** `fireSwoosh` is a crescent that faces the camera:
  - straights: `slash(chest + fwd*1.6 ∓ right*0.5, (fwd + up*0.9).Unit, 0 or π)`;
  - the uppercut: `slash(..., -right, π/2)`.
- **Finisher:** a wide crescent, a burst and `screen(c, 0.4, 4)`.
- **Skills:**
  - drawn about 1.6 times the hitbox along their line (`fireLance`);
  - `screen(c, 0.55, 7)` on the hit frame;
  - the biggest piece at the far end, with shock rings across the line.
- **Projectiles:**
  - the ball is drawn at 0.4 of the hit radius, clamped to 2.5 to 4.8 studs, from layered meshes spinning against each
    other;
  - two spiral ribbons follow it on `FX.track(p)`, each calling `record()`;
  - its tail grows in after 0.1 s, so it never smears over the thrower;
  - the impact is as wide as the hit (a `ring` decal at 3 times the blast).
- **Ultimates:**
  - through the charge: `FX.dim(tint, 0.75, 0.8, hold, 1.2)` for the caster and any camera within 90 studs, and
    `FX.fovPull(-7, 0.85, spec.hitAt, 0.4)` for the caster;
  - a telegraph that grows over the charge (the sigil goes from 1.2 to 3 times the radius);
  - pre-blasts at 0.66, 0.78 and 0.88 s;
  - on the release: `FX.impactFrames(3)`, the main shape drawn 1.6 times the hitbox, a `ring` decal shockwave from 2
    to 11 times the radius, and `screen(c, 1.1, 12)`.
- **On a hit fighter:** the element catches on the victim, sized by tier (`CombatFX.elementOn`, which was fire's
  `fireOn`).
- **Colour:** ramps start at the element's hot colour (`T.FIRE_HOT` for fire), never at the palette's near-white core.
  White is only for flashes.

**Shared, already done for every element:** preloading, the warm-up, fades, hitstop and the victim shake
(`AnimController`). Clips listed under a power's specs are preloaded automatically.

### 1.5 Swords (the Iron Jian rebuild, 2026-11-04)

*The Iron Jian's M1 cuts are the owner's own clips now (section 1.7); this recipe still covers its rest pose, Z and X,
and any generated sword clip.*

The owner sent a clip of a top-tier Roblox sword chain: the whole body turns back and forth while the arm does the
cutting, every cut is fast and clean, and every cut flows into the next. Ours looked choppy and broken. The main cause
was a bug: the clips aimed the fist's fingers along the blade, which left the blade's roll undefined, so it flipped up
to 146 degrees between frames. Recipe (`c_jian.py` is the worked example):
- **Grip mode.** A held blade is posed by its tip target `bR` (with the wrist `wR`), never by `tR` with the fingers
  along it. `pose.solve` squares the fist to the blade, so it can't flip. `build.py` fails any prop clip whose blade
  turns more than 100 degrees between two frames (a clean cut turns 60 to 95).
- **Cuts are fans that face the camera.** The blade sweeps in a plane square to the camera behind (from 12 o'clock to
  7, from 7 to half past 1, a flat sweep round the head, over the top from 11 to 4). A blade pointing straight ahead
  at contact is hidden behind the body from the game camera.
- **The body turns, the arm cuts.** The arms are keyed on their own track in UpperTorso space (`sword_fn`): arc
  waypoints about a frame apart, the tip's target placed on the arc. The body carries the turn with its own keys:
  the hips 30 to 35 degrees each way plus the chest 20, the head counter-turning, the knees following the hips by
  half, the feet planted.
- **Cuts flow.** Each cut ends in a pose it holds (with a hair of drift), and the next cut's first frame is exactly
  that pose. Register it with `after=` so its IK starts warm, and let the overlap (`lead`) ease in over the first frame.
  `AnimController`'s `FLOW` list holds a flowing M1 on its last frame for `FLOW_GRACE` instead of fading it to the idle.
- **No contact shake, no arm stretch** on swords (both read as jitter on a blade). The hitstop on a real hit stays.
- **The finisher** raises the blade overhead, chops on the hit frame and carries on into a stepping spin: the right
  foot turns on its ball, the left swings wide round the front on a lifted curve (feet that circle each other cross
  the legs), and the hips travel over the new stance. It holds low and wide, then turns back to rest inside the clip.
- **At rest** the sword is held upright at the side (`Jian_Rest`, the right arm only, Idle priority) while
  `EB_Weapon` has a Blade.
- **The left arm hangs loose** for balance (the owner's call over the bible's sword-finger).
- **Effects: the blade's own trail, nothing else** (`FX.bladeTrail`, `CombatFX.bladeCut`). Ribbons laid in the
  blade's plane (not facing the camera) from the guard to the tip: a faint body, a stronger outer half, a hard white
  edge along the tip's path, about 0.12 s each. The blade flashes white through the swing, between the clip's `Swing`
  and `SwingEnd` markers. A crescent dropped at a fixed spot in front never lines up with the blade, so there isn't one.
- **Look at it with the sword in hand.** `prop="jian"` makes `sketch.py` draw the sword and its trail, `review.py` weld
  one to the dummy, and `art/vfx/review.py` give the character a stand-in if the server's isn't out. A slowed review
  stretches the trail's lifetime, so its shape shows.

### 1.6 Punch chains that swing (the Brawler pendulum, 2026-11-04)

*The Brawler's M1 chain is the owner's own clips now (section 1.7); the recipe holds for generated punch chains.*

The owner sent a top-tier Roblox punch chain: the torso rotates back and forth so the load-up shows, and he called it
smoother and "how it should be". Ours went guard, load, hit, guard every punch, so the chest snapped back to centre
and turned out again to load the next one. Recipe (`c_brawler.py` M1 1 to 3 is the worked example):
- **The follow-through is the next load.** A jab turns the chest right; a cross loads with the chest turned right.
  So after the kime the body stays wound where the punch drove it while the arms set the next punch's load
  (`tail(kime, next_load, side, cheek)`), and that pose is the next clip's first frame. Never back to the guard
  mid-chain. Order the punches so each one drives the chest the way the next loads (left, right, left).
- **Swing big.** The chest turns 120 to 145 degrees per punch, the hips 50 to 65 of it. From behind, the fighter
  turns side-on at every load and every hit. `walk="fold"` keeps the whole turn in the walking copy.
- **Seams:** `after=` and `FLOW`, as for swords (1.5). The last punch swings back to the pose the finisher starts
  from, so the roundhouse turns on through the same way.
- **The real camera is straight behind** (Roblox's follow camera; the fighter faces the aim). Check `back` (both
  review tools) as well as `game`, which sits 2.2 studs right. A fist landing on the left must aim about 20 degrees
  left to clear the head; at 13 it lands behind it.
- **A hook on the rear-hand side** lands behind the rear fist from the camera. Drop the rear hand to the belly as the
  hook swings, and lift the chin, not the head's counter-turn, out of the arm's path.
- **Fit the elbow poles.** A pole that folds the blocky arm into the head makes the IK swivel the elbow to its
  120-degree limit and keep it there, which shows as an elbow flip. The off hand's arc-frame target goes where the
  hit leaves it (root space), or the chest, a frame ahead, turns into it.

### 1.7 the owner's hand-made clips (the Brawler and Iron Jian M1s, 2026-11-04)

*These six are Surge clips (NoCapMocap), and this is the flow every new Surge clip goes through (section 1).
Kimodo remakes of both chains were tried on 2026-11-05 and dropped: the owner found Surge's far better.*

The owner animates in the Animation Editor in his own place, `art/anim/workshop/AnimWorkshop.rbxlx` (R15 Motor6D rigs,
one holding the jian; its README says how to open it). He sends asset ids; his clips are the source, never re-posed.
- **Pull:** `python3 art/anim/baked.py pull <name> <id> [Brawler|Sword]` steps the clip on the workshop rig and saves
  every joint's Transform at 60 fps (`art/anim/baked/<name>.json`). `baked.py info <name>` prints the striking limbs'
  speed and reach per frame: the contact is where the limb reaches full reach at speed.
- **Cut and retime, don't re-pose:** `lib.baked(name, src, length, anchors, home=...)` maps clip time onto his clip
  through a smooth monotone curve (`[(clip s, source s)]`). Anchor the start of the motion, the contact on the
  spec's hit time, the end of the kime, and back at the guard. His clips come baked at 30 fps over 2 s with loop on;
  ours are written at 60 fps, loop off, with markers.
- **Chain them where he did:** check where one clip's held pose matches the next clip's (his jab's held pose is the
  hook's coil at 0.13, the hook's follow-through the kick's wind-up at 0.2) and start the next clip there. A cut that
  ends mid-pause (sword cut 1, cut 3) holds there (`FLOW`); a clip whose first pose differs blends in over 0.1 s
  (`AnimController.CHAIN_FADE`).
- **No root motion:** his clips drift the hips off the root (the spin finisher 3.7 studs, the kick 2). `home=(from,
  to)` eases the hips back over the root across that window, so the body stays on its hitbox and camera; for the
  spin it also puts the second cut on the target in front.
- **Frame data follows the clips:** `m1.frames` per item in `config/economy.json` (startup = the contact frame,
  duration = when the next hit may start); a hit with `strikes` hits more than once (the spin finisher: a regular
  cut, then the finisher). `CombatRules.strikeSpec`, the per-strike `HitClaim`, `Swing2`/`SwingEnd2` trails.
- **Look:** `art/anim/review.py <Clip> --workshop` (the workshop window: no Studio lock), and `art/anim/chain.py
  <Clip> <Clip> ... --fade 0.1 --workshop` to see a chain as the game plays it (each clip at the last one's duration,
  crossfaded). Then `art/vfx/review.py` (fps-aware now) and a live test.
- The build checks were written for generated poses; his clips get named allowances in `clips.py` (`ALLOW`).

### 1.8 AI motion from a sentence (Kimodo, 2026-11-04)

*The backup since 2026-11-05: new clips come from Surge (section 1). Kimodo is here for when Surge can't be used.*

The owner asked for our own version of NoCapMocap (a paid site that turns a sentence into an R15 clip) so sessions make
motion themselves. That site runs Tencent's HY-Motion ("Surge") and probably NVIDIA's Kimodo, retargets to R15 and
charges per second. **We used Kimodo only** (until the owner chose Surge on 2026-11-05: section 1.9). HY-Motion's
licence bars using or showing its output in the EU, UK and South Korea, which a Roblox game can't avoid. Kimodo's
weights are under the NVIDIA Open Model License (commercial use, no region limits, NVIDIA claims no rights in the
motions), trained on 700 hours of licensed mocap.
- **Where it runs:** `tools/motion_gpu.py`, a Modal app (`elementborn-motion`, an L4 GPU, your own Modal login
  (your profile in ~/.modal.toml)). It sleeps when idle; the first call after a sleep loads the model for a minute or two. Weights are cached
  in the `kimodo-cache` volume. The text encoder is Meta's Llama 3 8B, so the `huggingface` Modal secret holds a
  token with access to `meta-llama/Meta-Llama-3-8B-Instruct`. Deploy again after editing the file:
  `MODAL_IMAGE_BUILDER_VERSION=2025.06 MODAL_PROFILE=<your profile> modal deploy tools/motion_gpu.py` (the builder
  version matches the Modal client on this Mac).
- **Make takes:** `python3 art/anim/gen.py make <name> "A person ..." --dur 3 --n 4 [--loop MIN MAX] [--lock-turn]`.
  Each take lands raw in `art/anim/gen/<name>/` (untracked), on R15 in `art/anim/baked/<name>_<k>.json`, and as a
  contact sheet (game, side and front views) in `art/anim/out/review/<name>_<k>_take.png`. Look at every sheet and
  keep the best take; `gen.py redo <take>` maps it again with other options without spending GPU time.
- **Prompts** (Kimodo's best practices): start with "A person ...", one or two actions, medium detail, 0.5 to 10 s
  each; several sentences with `--dur "2 3"` play back to back. Kimodo was trained on locomotion, gestures, everyday
  actions, videogame combat, dance and styles (tired, angry, sneaky, old, drunk, injured). `gen.py` refuses lexicon
  words, so no "bend" (say "crouch", "lean"). `--keys` passes Kimodo constraints (full-body key poses, hand or foot
  targets, a root path) as its JSON, up to about 20 per type.
- **How the R15 mapping works** (`art/anim/retarget.py`): each R15 part copies one SOMA joint's rotation relative to
  the T-pose both rigs share, so lean, twist and style come through (checked: every arm and leg bone lands within
  1 to 3 degrees of the source). Positions are scaled by leg length (2.26 studs per metre) and each leg is solved by IK
  onto the source's hip-to-ankle line, knee toward the source knee; a heel that's down stays where it landed. Clips
  are in place by default (the hips' smoothed path is taken off). `--lock-turn` also takes off a slow drifting turn
  (for walks). `--loop MIN MAX` finds the best seamless window and blends its last 0.3 s into its start.
- **Where R15 differs from a human, the mapping gives way** (found in the pilot): the head is levelled 8 degrees
  (Kimodo holds a level gaze with the skull tipped back, its two neck bones leaning forward), the neck stops at 60
  degrees (one pivot on top of the chest), knees never point inward and feet stay under the hips (the stud-thick legs
  touch at rest), and an ankle lifts until its foot box clears the floor (the long foot rolled onto its toes digs in).
- **Speed:** players run at 24 studs/s, a sprint for this body. A natural walk matches about 6, so a walk used as the
  run plays sped up; `make` prints each take's natural pace (`travel_speed` in the take's meta).
- **Keep a take:** register it in `art/anim/c_gen.py` with `lib.baked` (anchors retime it, `loop=True` for idles
  and walks, `kind="glide"` for in-place walks whose feet slide by design), then `review.py`, ship it as in 2.6, and
  try it in Studio with `/eb anim <Clip>` or `/eb anim <idle|walk|run> <Clip>` (`/eb anim reset` undoes it).
- **What it was for: every clip** (the owner, 2026-11-04, superseded by Surge on 2026-11-05): strikes, kicks and spins as well as idles, walks, emotes, NPC
  moves, hit reactions and cutscenes. The old research said AI motion was weakest at fast strikes; the owner's AI-made
  strikes proved otherwise, so takes come first and hand-authoring (2.2) only fills what a take can't.
- **Strikes, the recipe** (the hit frame never moves; it's the server's):
  1. Prompt the move as the martial art and camera need it (sections 1.1 and 3, bible Section 16): "A person loads
     back and throws a fast right hook, turning the chest hard", about 1 to 1.5 s, `--n 6` or more. For a combo,
     write each strike as its own sentence in one prompt, with `--dur "0.8 0.8 1.2"`: Kimodo plays them back to
     back, so each one flows out of the last (the chain recipe of 1.6 and 1.7 comes for free).
  2. Pick the take whose load, whip and contact read from behind: `gen.py sheet <take> --views game,back,side`.
  3. Find the contact: `python3 art/anim/baked.py info <take>` prints each striking limb's speed and reach per frame;
     contact is where the limb reaches full reach at speed.
  4. Register it in `c_gen.py` like the owner's clips (1.7): `baked(name, take, spec duration, anchors, ...)` with
     anchors that put the start of the load at 0, the contact on the spec's `hitAt`, the end of the kime, and the
     guard at the end; `markers=hit_markers(spec)`, `spec_key=`, `walk="fold"` for M1s, `home=` if it drifts off
     the root, `after=` and `FLOW` for chains.
  5. If the contact lands hidden behind the body, or the timing can't be cut out of any take, generate again with
     the contact pose pinned (`--keys`, a full-body key pose at the hit frame) rather than hand-posing it.
  6. Then the usual: `build.py`, `review.py --views game,back`, the effect, `art/vfx/review.py`, ship (2.6).

### 1.9 Surge on our own GPU (2026-11-05)

The owner chose to run Surge ourselves instead of paying NoCapMocap: the same open HY-Motion 1.0 weights, unmodified,
on Modal beside Kimodo. Flame, the fire M1 chain and fire's Sky Steps were remade with it the same day as the test
(`c_flame.py` is the worked example: every entry names its take, prompt and contacts).
- **Where it runs:** `tools/hymotion_gpu.py`, the Modal app `elementborn-surge` (an L40S: the model and its Qwen3-8B
  text reader need about 26 GB), the same Modal login (your own) and `huggingface` secret, weights (about 20 GB, public)
  cached in the `surge-cache` volume. Deploy again after editing it:
  `MODAL_IMAGE_BUILDER_VERSION=2025.06 MODAL_PROFILE=<your profile> modal deploy tools/hymotion_gpu.py`. A warm container
  of the old version can answer for a couple of minutes after a deploy: the take's meta `worker` number says which.
- **Make takes:** `gen.py make` uses Surge unless `--model kimodo`. Use `--cfg 3.5 --n 6` (the default 5 overacts;
  `--game`, HY-Motion's "Game" data tag, didn't help). A batch of six 1.5 s takes is a minute or two of GPU.
- **Prompts** (what the Flame remake taught):
  - Start "A kung fu fighter stands facing forward ..." ("A person facing forward ..." for jumps and dashes) and end
    strikes with "keeping the feet planted". Without them a punch turns the whole body round.
  - **One move per prompt**, 1.2 to 2.2 s (a one-two, or a gather and push, counts as one). A list of moves ("crouches,
    sweeps the arms round, crouches, thrusts") comes back as wild squats, rolls and flips.
  - **Never ask it to "whip" or "twist hard".** HY-Motion spins the chest 200 degrees or more and the fist ends behind
    the body. Ask for "a single fast left straight punch straight ahead ..., holding the arm locked out at the target
    for a moment" and let the coil come by itself (it still turns the chest 100 degrees).
  - Every right "straight" it made crossed to the left of centre and landed behind the head from the camera; a rising
    right from an uppercut prompt landed beside it. Prompt a strike two or three ways and pick from all of them.
- **Pick with numbers, then look.** A sheet doesn't show where a fist lands. `art/anim/takes.py peaks <batch>` lists
  each take's strikes (when, where, how long held, the chest's turn and range, how far the fist lands from the head
  sideways: under about 1.1 studs it hides behind the head from behind); `takes.py probe <take>` prints each frame.
  Shortlist two, look at their sheets, then cut the clip and look at it from `back` and `game` (`review.py`).
- **The mapping** (`retarget.py` knows HY-Motion's 52-joint SMPL-H skeleton): the head isn't levelled, and **hands
  stay above the floor** (R15 arms are long for the body: palms a take puts on the ground sank 1.5 studs into it, so
  the arm swings up about its shoulder, the elbow's bend kept). `--air` for dashes; `--air-tight` for a jump made in
  mid-air, which takes off the take's whole jump arc so the game's lift does the rising (the Sky Steps).
- **Cutting** (`lib.baked` anchors, as 1.7): start where the body is upright (a take that opens bent over pops out
  of the guard); the contact on the spec's `hitAt`; a slow kime (0.03 s of the take spread over 0.1 s); then the take's
  own recovery. Windups played up to 2.5x read fine. M1s get `walk="fold"`; a chained M1 whose first pose is far from
  the last one's gets `CHAIN_FADE` in `AnimController`.
- **Checks:** the takes trip `build.py` the way the owner's Surge chains do (the head and chest boxes are bigger than the
  meshes, feet skate as they pivot). Record the values in `clips.ALLOW` with the reason once the frames look right.

### 1.10 Real 3D effects: the default for every power (began as the water lab, 2026-11-05)

**The recipe for any new power or move** (the owner 2026-11-06: "the realism and the Surge animations are the
default"). Tide, Ice, Stone, the Fireball and the Gust Shot were built this way; copy them.

1. **Clips from Surge** (1.9; human bodies only, anything else is section 1.11): `art/anim/gen.py make <Gen_name> "<prompt>" --cfg 3.5 --n 6` (six takes; prompts
   like "A kung fu fighter stands facing forward, ... holding the arm out at the target", one strike held at the
   target; for a ride or loop `--loop`, `--lock-turn-hard`; mid-air `--air-tight`). Pick by numbers (`takes.py peaks`,
   `takes.py probe`) and the take sheets: the strike must land where the camera behind sees it (a fist at head
   height behind the head is the common miss: prompt chest height or out to the side), and the body must read
   (a rider folded flat over the board read as lying down). Cut onto the frame data with `lib.baked` /
   `register_baked` anchors (the hit and every marker on its frame), add `clips.ALLOW` entries for Surge's usual
   oversized-box and stance-skate numbers, remove the old clip's calls and allowances, then `build.py`,
   `to_rbxmx.py`, `upload.py`, `tools/gen_anims.py`. Chain hits that start mid-swing go in AnimController's
   `SWUNG_INTO`.
2. **Effects from the real modules**, by what the element is made of:
   - **Liquid:** `WaterFX.body` (a bent glass tube: streams, whips, tails), `drops`, `crown` (splashes), `wet`
     (the ground left dark), `sheet` (a wave), `freeze` (water turning to ice). Notes below.
   - **Solids** (ice, rock, metal, crystal): kit meshes in a real material (Glass for ice, the ground's own stone
     via `earthy`), and `WaterFX.chunks` / `WaterFX.rocks` for anything that breaks off: they fly, bounce, lie
     there and melt or sink.
   - **Fire, energy, air, light:** `VolumeFX` puffs (they move, rise, drag, swell or shrink, change colour and
     opacity). Glow is half see-through Neon round a brighter heart; distortion is tinted Glass; ForceField only as
     a thin shell; show air by what it carries (grit, dust).
   - **Soft stuff:** smoke, dust and haze are the soft sheets (`T.fireSmoke`, `T.dustSoft`).
   - **Ropes, whips, chains** (2026-11-06, the Deckhand's lash): `RopeFX`, the same `wtube` in Fabric under rope
     physics (Verlet points held to length from the hand, a guide shape pulling harder or softer by phase, the
     ground). Two things it took: pulled to length from the hand alone a rope see-saws (near half falls, tip rises),
     so keep the follow-the-leader velocity correction; and let go of the guide on the hit with most of the throw's
     speed taken off, or the rope flies back up over the thrower.
   - Key the new look to `WaterFX.on()` / `VolumeFX.on()` (and the power's palette) so `/eb waterlab off` still
     shows the old look for comparison.
3. **What the quick checks taught** (each cost a round):
   - Size for the camera behind: rocks under a stud and a hit-sized explosion read as specks; give blasts a minimum
     size.
   - A trail at full size from the hand swallows the thrower: grow it in over the first 0.2 s.
   - Opaque Neon balls draw as flat discs (a ball pit); ForceField at range draws as ring outlines; grey haze balls
     read as balloons; clear glass alone reads as a soap bubble (tint it and give it something to carry).
   - Pale colours vanish on sand and sky (Ice's core): use the palette's mid leaning to its edge.
   - Pieces shed off an effect fall through it (effects don't collide): throw them outward.
   - Dust lands on the ground, not hanging down the arm's line; keep soft dust short-lived or a combo piles into a
     haze.
4. **Budgets and other players** (every reviewer pass found these): garnish (sheds, trails, embers) is `minor` and
   stops at 60% of the budget; budgets scale with `FX.quality()`; hits fall back to the old sprites when the budget
   is full; tickers check `FX.detail`/quality on every spawn and set `FX.others` themselves (they run outside the
   cast); projectile impacts run as the owner's; rocks that hit water sink; tickers can't have a life that runs out
   under a live list (`math.huge`, stopped when empty).
5. **Quick check only** (CLAUDE.md): one game-camera capture per move on the sand floor, fix what's broken or
   invisible, run the roblox-reviewer and `tools/check.sh`, sync, then the owner judges.

**Water, in detail** (the first lab):

The owner: the water looked like "images popping up on the screen"; he wants it to look and feel like real water.
The fix is to draw water as lit 3D shapes that obey gravity, never as flat sheets facing the camera. Built on the
Water Whip and Tide Bolt first (`src/client/WaterFX.luau`), then every Tide move (2026-11-05, with Surge clips:
`c_tide.py`). In `PowerFX` the shared water helpers switch on `lab(c)` (Tide's palette and `WaterFX.on()`), so
Ice, which shares them, keeps its look: `splash` is a drop burst (a crown near the ground), `foam` on dry ground a
wet patch, `ripple` only on water, `waterSwoosh` nothing, `palmBlast` a gush that bursts into a crown facing back
at its far end, `waterTrail` and `streamer` bodies. `spout` (a jet out of the ground, narrow at the foot and fat
at the head: thin at the top read as a glass bottle) and `waterRing` (an open loop of water lying round a point,
its radius growing or shrinking: whirls, the sea drawn in, a ring racing out) are the other pieces. The Rogue
Wave is one sheet of water (`wwave`, a bone at every row up its profile; `WaterFX.sheet` bends it to a curl that
leans back at the foot and turns over toward the crest): seven columns side by side read as a bundle of pipes. A
sideways throw reads from behind where a straight one hides: the water M1 3 is a flat sweep across the front
(`waterSweep`); palms rising overhead read as "just putting the hands in the air" (the owner).
- **The body is a bent tube.** `wtube` is one smooth tube mesh with a bone at every ring (24). `WaterFX.body` puts
  each bone on the move's path every frame (`path(e, u)`, u = 0 at the hand), so one mesh is a whip, a stream, a
  tail or a loop round a ball. Its thickness is the part's Size (X and Y: a skinned mesh scales round its bones);
  the taper is baked into the mesh (`thin = "far"` puts the thin end at the tip). Glass at about 0.35 transparency,
  the palette's mid lerped a quarter toward its edge (the bright mid alone reads as candy); a narrow white
  `beam_water_hl` ribbon laid along the side facing the camera (in front of the glass: Glass hides transparent things
  behind it); a ripple runs along it.
- **Nothing fades in mid-air.** A body that ends falls (`fallBody`): every ring keeps its speed under gravity, drops
  break off, rings that reach the ground splash and leave wet patches, and it thins and clears once it's down.
  Streams that run into the next part of a move set `fall = false`.
- **Drops are real** (`WaterFX.drops`): 3D drops in arcs, stretched along their speed, raycast each frame; a big one
  leaves a wet spot and bounces two tiny drops up. No sprite drops, mist puffs or star flashes: on sand the sprites
  read as dark arrows and the mist as cotton wool.
- **Splashes are crowns** (`WaterFX.crown`): 15 meshes (`art/vfx/crown.py`) played one per frame, `scale` about the
  hit's width / 1.6 (2.5 units across at its widest). On a body or a wall, turn it to face the thrower and play only
  the first 9 frames (`frames`): its later frames sink into a dish that hangs in the air like a hoop.
- **Wet ground, not ripples, on dry ground.** `WaterFX.wet` lays the dark `wet` decal and dries it out; ripples
  only on water (`g.material == Glass`, FX.ground's name for terrain water).
- **Size for the camera behind.** Real-sized water reads small from behind at range: the Tide Bolt's crowns are
  about 1.6 times its hit across, the whip's ground splash scale 5, the whip 2.1 studs thick.
- **Look on a floor.** The review stage has no floor in Play: splashes land on a fallback ground and wet patches
  don't show. Put a part under the stage on the Server datamodel before `art/vfx/review.py` (gone when Play stops).
- **The kit:** `art/vfx/build_water.py` writes two FBX files: the rigged tube alone (with other meshes in the same
  file Roblox's importer takes it for a character rig, gives every mesh a Motor6D and strips the tube's bones) and
  the static pieces. Export at `global_scale=0.01` (Roblox reads the FBX in centimetres: the bones came in 100 studs
  apart). `upload.py --water`, `tools/gen_vfx.py` (`VFXAssets.water`), `VFXKit.loadWater`.
- **The fluid solver didn't work here.** Mantaflow (`art/vfx/water_sim.py`) gave flat spreading pools at every
  resolution tried, and 400,000 triangles a frame at 170 decimated into shards. `crown.py` builds the shape in code.
- **Compare:** `/eb waterlab off` puts the old water back for every client (the workspace's `EB_WaterLab`).
- **Ice the same way** (2026-11-05): `iceMesh` (crystals, darts and spikes as clear Glass ice in the palette's mid
  blue leaning to its edge: the pale core vanished against sand and sky, and 1.3 times bigger: clear ice reads
  smaller than painted), `iceEmit` (chips are `WaterFX.chunks`, glints and stars go, mist is fainter), and water
  that freezes (`BodyOpts.freeze`: the body turns to Ice material where it stops, holds, and shatters into chunks).
- **Earth the same way** (2026-11-05): `earthLab` in PowerFX. Pebble sprites and `FX.debris` (rocks that faded
  through the floor) are `WaterFX.rocks`: chunks of the kit's rock pieces in the ground's own stone (`earthy`) that
  fly at the world's gravity, clatter twice, lie there and sink into the ground. Dust is `T.dustSoft` (swells in thin
  and rolls low instead of popping in solid). Flash stars, the textured cones, crescents and ribbons of earth and the
  glowing smear are gone; a spray of rocks takes their place (`rockBlast`: big rocks and gravel down the strike's
  line; slabs shed rocks off their tops as they burst up; the fist sheds grit along its swing; the rock surf and the
  boulder shed stones as they go). Slabs, pillars, the wall and the boulder were 3D already.
- **The Fireball and the Gust Shot the same way** (2026-11-05; the rest of Fire and Gust stays as it was, the owner's
  call): `VolumeFX` puffs, balls that live in the world (move, rise, drag to a stop, swell or shrink, change colour
  and opacity over their life; one ticker drives them all, the budget scales with quality). Fire is half see-through
  Neon puffs, white-hot through the palette's orange and red, each round a brighter heart, layering into a glow;
  the trail grows in after the throw (at full size from the hand it swallowed the thrower). Opaque Neon balls drew as
  flat discs (a ball pit) and ForceField as ring outlines, so neither. Air is tinted Glass (it distorts the world
  behind it on PC and console; clearer read as a soap bubble) in a ForceField shell, with a ring of grit whirled
  round it and let go as real rocks when it lands. Smoke, haze and dust stay the soft sheets (`T.fireSmoke`,
  `T.dustSoft`): solid haze balls read as grey balloons.

### 1.11 Non-human clips: Blender, not Surge (the owner, 2026-11-06)

**Surge is for human bodies only: the player's character and human NPCs.** It makes human motion, so it never
drives a rig that isn't human. Everything else is animated in Blender with other methods:

- **What counts as non-human:** creatures and beasts (the Mud Crab, Vine Lurker, Old Snapjaw and every later one),
  creature bosses (serpents, golems, the Thunderbird), Pact forms, mounts, and anything else that isn't a human body.
- **How:** on the creature's own rig from `art/npc` (bible Section 16: six archetypes, quadruped, serpent chain,
  bird, crab, golem and whale, each with a shared 15-clip set; bosses and Pact forms add 10 to 20 unique clips).
  Keyframed key poses, procedural cycles for gaits (legs stepping in a pattern, a serpent's wave down the chain),
  IK for feet on the ground, and secondary motion (tails, jaws, vines lagging behind). Run as headless jobs through
  `tools/one_blender.sh`, never the owner's open Blender.
- **Same rules as every clip:** timed to the server's frame data (the hit lands on `hitAt`, with the markers),
  telegraphs as long as `economy.json` says, built for the gameplay camera (section 1.1), loading and contact holds
  (sections 1.2 and 1.3). Export, upload through `tools/opencloud.py`, and the ids go into the creature's `ids.json`
  so generated Luau reads them.
- **Quick check, then the owner judges**, the same as human clips: one game-camera capture per move to catch anything
  broken.
- Phase 1's three creatures still move in code on their own joints (`EnemyController`, the older way); they're
  kept until they're redone.

## 2. The loop (per move)

```
spec -> AI takes (gen.py) -> pick, cut, retime (c_gen.py) -> build.py checks -> look (sheets, review.py)
     -> fix (prompt again, --keys, or a hand pose) -> repeat
     -> effect (PowerFX.luau) -> look in Play (art/vfx/review.py, slow motion) -> fix -> repeat
     -> upload (clips, textures, kit) -> sync -> live test with real keys -> tools/check.sh -> PROGRESS.md
```

**Since 2026-11-05 the look steps are a quick check** (the owner: "leave the testing to me", to go faster): build
the whole element, then one capture of each move from the game camera on a floor, only to catch anything broken,
invisible or obviously wrong. No polishing rounds: the owner plays it and says what to change.

### 2.1 Spec first

Write the move down before posing it:
- Its server frame data: `art/anim/out/specs.json`, so `hitAt`, `duration` and `activeFor` in frames at 30 fps.
  **The hit frame never moves**; only cosmetic markers may.
- Its martial art (bible Section 16 table).
- Its five phases with frame numbers: anticipation, buildup, release, impact, dissipation.
- Its key poses in words.
- The effect layers per phase.

### 2.2 Author the clip

*Since 2026-11-04 clips start as AI takes (1.8); this is how the Phase 1 clips were posed by hand, and the
fallback for fixes a take can't give.* Clips are Python in `art/anim/` (Flame is `c_flame.py`; copy its patterns).
- **Hands in root space** (`hands="root"`) so strikes aim straight at the target whatever the chest does.
- **The helpers:**
  - `aim(d, side, at, pole, stretch, h, reach)`: a straight strike at full reach toward a point.
  - `hip(d, side)`: the fist chambered at the belt.
  - `ua(d, side, w, p, h)`: an arm given in chest space.
  - `in_root(pose)`: a guard converted to root space.
  - `body`, `arm` and `leg` set parts of a pose.
- **Key modes** (`K(frame, pose, mode)`):
  - `"strike"` accelerates into contact (the biggest step lands on the contact frame).
  - `"windup"` is a slow start for a load.
  - `"hold"` settles in and out.
  - `"snap"` is a fast start with a soft landing.
  - `"linear"` is for spins.
- **Overlap:** `lead={"root": 1, "waist": 0.5, "neck": -1}` runs channel groups ahead of or behind the keys, so the
  hips lead, the chest follows and the head trails.
- **Stretch:** `strR`/`strL` (studs, 0.3 to 0.6) slides the arm out on contact. R15 joints can't scale; this is the
  smear frame.
- **Other tools:**
  - `steps={"L": (start, [(f0, f1, to)], height)}` for footwork; use a step height of 0.3 or more, or the slide
    check flags the lift-off.
  - `posts(jolts(...), tremor(...))` for impact shakes and live holds.
  - `kind="air"` for jumps.
  - `spin=(deg, 0, 0)` keys with `"linear"` for flips.
- **Registering:** `move(name, spec_key, keys, ...)` for skills (timed to the spec), `register(element, i, ...)`
  for M1s, and `clip(...)` for anything else (Sky Step).
- **Checking:** `python3 art/anim/build.py <Clip>` solves the clip and checks IK misses, arms through the head or
  torso, legs crossing, the floor, foot slide and loop seams. Fix real problems. A named allowance in `clips.py`
  is fine only for a graze nobody can see, and must give the reason.

### 2.3 Look at the clip

- **`python3 art/anim/sketch.py <Clip> [--views front,three,side] [--frames 0,3,5]`:** offline box figures. Use it
  when Studio is busy (the owner playtesting) or for a quick check.
- **`python3 art/anim/review.py <Clip> [--views side,front,three,game] [--frames ... | --every 2]`:** the real
  check, in Studio Edit mode. It uses a colour-coded R15 dummy (right limbs orange, left blue) on a stage at
  4000, 200, 4000, registers the clip without uploading, steps each frame and tiles contact sheets into
  `art/anim/out/review/`. `--clean` removes the stage; always clean up.
- Read the sheets against the rubric (Section 3). Expect four or five rounds per move.

### 2.4 Build the effect

Effects are Lua in `src/client/PowerFX.luau` (one section per power), built from `src/client/FX.luau` and the
templates in `src/client/FXTemplates.luau` (Section 4 lists both).

### 2.5 Look at the effect

The effect is checked in Play mode, in the real code, in slow motion:
- **Command:** `python3 art/vfx/review.py <power> <move> [index] [--clip Name] [--frames 5,9,11] [--views ...]`.
- **What it does:**
  - puts your character on the stage with the HUD hidden;
  - plays the clip and `PowerFX.cast` with effect time slowed (`FX.setTimeScale`), freezing and capturing each
    frame;
  - holds the camera last in every frame (the game's camera code otherwise follows the character);
  - pins the clock and turns off the stage's fill lights.
- **Views:**
  - `game`: behind, as players see it. Always check this one.
  - `side`, `front`: close views.
  - `wide`, `ring`, `top`: areas.
  - `pillar`, `behind`: tall things.
  - `jump`: Sky Steps.
- **Options:**
  - `--night`: night lighting.
  - `--point N`: the aimed distance.
  - `--reach N`: how far projectiles fly.
  - `--tag _x`: keeps sheets apart.
  - `--debug`: logs the camera.
- **Sky Step:** `python3 art/vfx/review.py <element> sky <1|2> --clip SkyStep_<Element>[2]` (the body rises at the
  jump's speed while the camera holds).
- **One round:** `tools/vfx_cycle.sh [extra files] -- <review args>` stops Play, syncs the effect scripts, starts
  Play and reviews.
- **Real-time things don't show in slow motion:** trails (`Trail.Lifetime`) and impact frames run on real time.
  Judge those live.

### 2.6 Ship it

1. **Clips:** `python3 art/anim/to_rbxmx.py <Clips>`, then `python3 art/anim/upload.py` (only changed clips go
   up), then `python3 tools/gen_anims.py`.
2. **Textures:** `python3 art/vfx/make_textures.py [names]`, then `python3 art/vfx/upload.py --tex`.
3. **Meshes:** `tools/one_blender.sh -P art/vfx/build_vfx.py`, then `python3 art/vfx/upload.py --kit`.
4. Then `python3 tools/gen_vfx.py`.
5. **Sync:** `python3 tools/studio_sync.py <changed files>`.
6. **Live test with the real input path in Play:**
   - `/eb power <id>`, `/eb mastery 600` and `/eb abilities` through `TextChatService` `SendAsync`;
   - keys through the Studio MCP keyboard tool (it can't press the mouse button, so M1s get checked in the review
     harness);
   - check the console for errors.
7. `tools/check.sh` must pass. Run the roblox-reviewer agent on `FX`/`PowerFX` changes; it found 8 real bugs in
   the Flame pass.
8. Log a dated `PROGRESS.md` entry: clip ids, what to test, what wasn't checked.

### 2.7 Studio etiquette

- **Hold the lock** (`tools/studio_lock.sh acquire <Owner>`) for every batch.
- **Never take over Studio while the owner is playtesting.** Check `get_studio_state` and the console first; new
  "profile loaded" lines mean he's playing. If he is, work offline (`sketch.py`, uploads) and sync when he's back
  in Edit mode.
- **Clean up:** remove the review stage and leave Lighting exactly as you found it.

## 3. Animation: what makes it look good

**Frame budgets at 30 fps.** These are starting points; the server's hit frame wins.

| Move | Load / wind-up | Strike | Contact hold + overshoot | Recovery |
| --- | --- | --- | --- | --- |
| M1 punch (hit on 5) | 2.5 (frames 0 to 2.5, held) | 2.5 (2.5 to 5, through a breakdown on 4 for the arc) | 1 overshoot + 2 held (kime, to 8) | to the end, back to the guard |
| Skill strike (hit on 9) | 2 to 6 | 2 to 3 | 2 to 3 | 8 to 12 |
| Ultimate (hit on 30) | 20 to 28, with a big readable peak pose | 2 | hold through the pulses with a tremor | 15 to 20 |
| Air jump (lift is instant) | 0 to 2 | the pose lands by frame 2 | - | open out by about 14 |

**The rules, all learned on Flame:**
1. **Load, then whip.**
   - Every strike first coils the chest the *other* way, dips a little, and cocks the striking fist back: by the
     cheek, by the jaw, or low at the belly for an uppercut.
   - Then the chest whips through, leading the arm by a frame (`lead={"waist": 1}`).
   - Waist yaw swings of 40 to 50 degrees each way are right; the cross goes from -38 to +46.
   - The head counter-rotates to stay on the target.
2. **Full reach on contact.** The arm locks straight at the target (`aim`, reach about 0.97), with a stretch of 0.35
   to 0.5, one frame of overshoot (stretch up about 0.1, chest a few degrees further), then a settle.
3. **The biggest step lands on the contact frame** (`"strike"` mode). Don't arrive early and sit there; Fire Fist's
   first jab did that and read as limp.
4. **One clear silhouette per key pose.** The striking limb breaks the body outline.
   - Fire uses a long bow stance: front shin vertical, back leg straight, low and long (`BOW_L`).
   - The off fist goes back to the hip (the Changquan chamber, `hip()`). Never let it dangle.
5. **The legs sell weight.**
   - Step into strikes (`steps=`).
   - Wide stances for ultimates (horse stance).
   - In the air, use opposition: one leg drives down while the other knee comes up, and the arms swing like a
     sprinter's (the fire Sky Step).
6. **No dead holds.** Any hold over about 6 frames gets a `tremor` or a drift. Inferno Pillar's 4-frame static low
   pose read as slumped until it got a lift key.
7. **Watch the in-betweens:**
   - Arms moving from the front to behind the body pass through the torso unless a breakdown key takes them round
     the outside (Flame Jet's `FJ_OUT`).
   - The hips leading can drive the chest into an arm that hasn't moved yet. Lead the arm too
     (Fireball, `armL: 0.5`).
8. **Upper-body M1s** (played over walking legs) twist only through the waist; make that twist big.
9. **Martial art per element** (bible Section 16):
   - **Fire, Northern Shaolin:** long and snapping.
   - **Water, Tai Chi:** continuous arcs, wrists leading, never a dead stop.
   - **Earth, Hung Gar:** low and rooted, heavy load, sharp settle.
   - **Air, Baguazhang:** circling, pivots, spinning palms.
   - **Ice:** flows, then locks in hard angular holds.
10. **Rubric per sheet:**
    - The contact frame is unmistakable and aimed.
    - Spacing goes small, then big, then small.
    - Arcs are clean.
    - Hips lead, then chest, then arm.
    - Planted feet don't slide.
    - No T-rex arms, no mirror-image limbs.
    - The head is steady on the target.
    - The last frame blends into the guard.

## 4. VFX: what makes it look good

(Most of this section is the painted, layered look Flame was built with. New powers use real 3D effects instead
(section 1.10). Timing, size, palettes, the camera rules and the budgets here still apply to both.)

### 4.1 Textures and materials

- **Grayscale, value-banded sheets tinted in code.** Hard anime bands (core, mid and edge greys), not soft
  gradients. They're painted procedurally in `make_textures.py`: periodic FFT noise, so loops are seamless.
  - **Made:**
    - flipbooks: `flame` (8x8 loop), `burst` (4x4 one-shot), `smoke` (4x4);
    - sprites: `spark`, `streak`, `star`, `glow`, `impact`;
    - ground decals: `ring`, `scorch`, `sigil`;
    - mesh and beam strips: `strip_ring`, `strip_tornado`, `strip_slash`, `strip_beam`.
  - **New elements need their own sheets:** for example a water splash, foam, droplets, ice shards and frost, dust
    and pebbles, wind streaks and swirls. Add them to `make_textures.py`, preview `out/tex/_preview.png`, zoom on
    frames, and iterate before uploading.
- **Textured meshes:** a Part with a SpecialMesh tinted by `VertexColor`. Use `FX.mesh(piece, {tex = ..., glow =
  ...})`.
  - A MeshPart's `TextureID` can't be tinted.
  - A sheet's alpha only cuts out when the part is at least 0.02 transparent (`FX` does this).
  - The UV-mapped pieces are `fx_shell` (twisted tornado shell), `fx_cone` (jet), `fx_ring`, `fx_crescent` and
    `fx_orb`.
  - Shells and cones are **one-sided** (a double-sided shell's far streaks cross into a lattice). Their UVs repeat
    2 to 4 times round, or wide shapes stretch the strip into blocks.
- **Ground decals:** `FX.mesh("decal", {tex = "scorch", ...})` or `groundMark(...)`. A scorch appears *after* the
  fire passes (about 0.18 s late), not on the hit frame.

### 4.2 Colour and brightness (fire's numbers; scale for each element)

- **Additive core over a normal-blend body.** Fire is `fireTongue` (additive) over `fireBody` (dark red, normal
  blend). The dark body keeps the shape against a bright sky; all-additive washes out to white.
- **White-hot only for 1 or 2 frames.** Use a ramp that reaches the mid colour by about 15% of the particle's life
  (`fireRamp`). Core cones live 0.14 s.
- **Fire starts hot yellow, not the near-white core** (2026-11-04). `fireRamp` starts at `T.FIRE_HOT` (#FFC23A);
  starting at the palette's cream core washed every burst out to a cream cloud over a bright sky. The white stays
  in contact flashes. Tongues are LightEmission 0.7 and bursts 0.5 (fully additive washed the orange out). Gather
  streaks are streak sprites along their flight; round sparks read as white balls.
- **Particle brightness about 1.1 to 1.3** (stars and embers up to 2). Mesh `glow` 1.2 to 2.
- **Lights are dim and few:** brightness 1.5 to 1.8 and short. Roblox drops lights when many stack, and bright ones
  bleach the floor.
- **Smoke reads as smoke, not ink.** Soot is `(92, 78, 72)` and big clouds `(140, 128, 122)`, and it comes later
  and higher than the burst (0.3 s).
- **Palettes:** bible Section 15 (`FXTemplates.PALETTES`). Check every effect at midday *and* at night (`--night`).

### 4.3 Shape, size and timing

- **Visual size is not the hitbox.** The fireball's 6-stud hit radius first drew a ball that filled the screen. Draw
  what reads (about 4 studs for a thrown ball) and show the real radius in the impact.
- **Shape language per element** (bible Section 15): fire is teardrops, tongues and rising flames; water is curves
  and droplets; earth is slabs and debris; air is rings, spirals and thin lines; ice is shards and facets.
- **Timing follows the clip:**
  - **Anticipation in the load:** `ignite` the striking hand, `gather` heat, telegraph decals that fade in over the
    wind-up.
  - **Release on the hit frame** (`cue(c, spec.hitAt, ...)` or the clip's marker time).
  - **Dissipation:** soot, embers, the scorch.
  - Everything is scheduled on effect time (`cue`, `FX.after`), never `task.delay`, so hitstop and the review's
    slow motion stay in sync.
- **What each Flame move is built from** (copy the recipe, change the shapes):
  - **Fire M1 chain:** `fireStrikeFn`: `ignite` and a burning `fireTrail` on the striking fist through the swing,
    then `fistBlast` (cones along the arm's line) and a camera-facing `fireSwoosh` on contact; the finisher kick
    adds a wide crescent and a burst.
  - **Fire Fist:** the jab's blast and swoosh on 5, heat gathered into the rear fist, then `fireLance` on 9: three
    cones wider than the body, two spiral ribbons wound round it, shock rings, bursts along it, the big blast at the
    tip, and the fist pouring fire through the held straight.
  - **Fireball:** a ball of three counter-spinning `fx_orb`s (hot core, orange, dark-red body), two spiral ribbons
    on its track, a comet tail that grows in 0.1 s after the throw (so it never smears over the thrower and the
    camera), shed tongues; it lands in an explosion as wide as its hit (a column thrown up, a ring decal, rocks).
  - **Flame Ring:** bursts round a ring as it races out (`ringPoints`, two rings, the outer later), plus a flat
    `fx_ring` and a delayed scorch.
  - **Inferno Pillar:**
    - `FX.dim` and `FX.fovPull` through the charge; a growing sigil with glowing cracks, a column of heat embers,
      tongues licking off its rim, and pre-blast spurts;
    - a white-hot spike on the eruption, a fire cap blooming at the top, a ring decal shockwave, debris, and small
      fires left burning round the base;
    - three twisted `fx_shell`s spinning at different speeds (core fastest, outer counter-turning);
    - a column of three area streams on invisible carriers;
    - base bursts, rocks and the sigil left as the ground signature.
  - **Flame Jet:** comet cones following the root, streams leaving a line of fire, a landing burst.
  - **Fire Sky Step:** a jet down from the stepping sole, a flat ring of flame (the air it stepped on), feet left
    burning with trails.
- **The other elements, amplified the same way (2026-11-04):**
  - **Every M1 chain** has fire's shape: a trail along the whole swing (`waterTrail`, `earthTrail`, `airTrail`; Ice
    uses the water trail), a blast along the arm on contact (`palmBlast`, `rockBlast`, `windBlast`; Ice throws
    `iceDart`s and a `crystal`), a camera-facing crescent (`waterSwoosh`, `rockSwoosh`, `windSwoosh`, `iceSwoosh`), and
    a finisher with a wide crescent and `screen(c, 0.4, 4)`. Each table (`WATER_M1`, `EARTH_M1`, `AIR_M1`, `ICE_M1`)
    lists the striking parts, the trail width and the blast size.
  - **Tide:**
    - the Water Whip's cracks swing far out to each side (from behind, a lash straight ahead is invisible);
    - Tide Bolt is the fireball's recipe in water;
    - Undertow raises columns of water round the foes;
    - Rogue Wave is 18 studs tall, the sea-blue dim over its charge.
  - **Stone:**
    - Rock Punch smashes its rock down the line to a spike at the far end;
    - the boulder flies with dust spirals;
    - Pillar Barrage's pillars zigzag either side of the line and grow from 12 to 27 studs, so each shows past the
      last from behind.
  - **Gust:** the Air Palm ends in a swirl at its far end; the Tornado is 35 studs tall, the pale dim over its turn.
  - **Ice:** the Frost Spear flies with frost spirals; Glacier Floor and Avalanche Crown are about 1.6 times bigger,
    with the cold dim over the crown's charge.
  - **Earth has its own sheets:** `earth_strip` (and `beam_earth`) is a band of rock chips over dust, for trails and
    cones; `strip_rock` is a rock arc for crescents. Untextured or unlit crescents read as dark bands from behind, so
    give earth's a `glow` of about 1.1.

### 4.4 Performance (the reviewer will check)

- **Pooled emitter rigs:** one per `FX.emit` call, up to 160 in the pool.
  - A ring of bursts costs one rig per point. Use `ringPoints` (it uses fewer points on low graphics).
  - For anything emitting over a span, use `FX.stream` on a carrier part (a Box emits across its size) instead of a
    fresh emit every few frames.
  - A Disc or Cylinder shape with Surface style fills the disc; it does **not** emit round the rim.
  - Calling `Emit` several times in one frame at different positions only emits at the last one.
- **Scale counts by detail:** `n(c, count, at, min)` or `FX.count(count, FX.detail(...), min)`. Other players' far
  effects thin out on their own.
- **Rise, then hold:** a piece that rises and then stands (a slab, a crystal) makes its held mesh in
  `FX.after(t1 - HANDOFF, ...)`, not with `delay = t1`. A delayed mesh takes its pooled part at once, so holding it
  up front doubles the parts. Made on the hand-off, it reuses the rise's own part with no gap (`slab()`,
  `crystal()`).
- **Big rings:** pass the caster's detail to `ringPoints` (its last argument) and mark every other crystal `quiet`
  (no glint or twinkle) so a far ultimate stays inside the rig pool.
- **Cleanup:**
  - Every `Attachment` you make gets destroyed through `FX.after` once its longest particle is gone.
  - Streams stop on effect time.
  - Other players' delayed pieces keep their opacity setting automatically (`FX.after` keeps `FX.others`).

### 4.5 Showing it to everyone

- Casts already reach every client (`PowerFX.cast` from CombatFX).
- For anything outside a cast, the caster draws it at once and the server echoes it through `Net.Effect` with an
  `EffectId` (`net.zap`, then run `zap net.zap`). CombatFX draws it for everyone else and skips the caster
  (`FX.isMine`). Sky Step is the example.
- Per-element looks key off the fighter's `EB_Element` attribute:
  - Sky Step effects: the `SKY_STEP` table in PowerFX.
  - Sky Step clips: `SKY_STEP_CLIPS` in AnimController.

## 5. Pitfalls that cost time on Flame

- **(2026-11-07, Phase 2a)** `art/vfx/review.py --frames` are the clip's own frames: Surge and baked clips are
  60 fps, so an ultimate's hit (1.0 s) is frame 60, not 30. Captures that stop early show "nothing happened".
  Effects from the previous capture also linger into the next (a ride's trail, a storm's dust): judge each move by
  its own pieces. `studio_sync.py` can't write in Play mode: stop, sync, start again. In zsh a list in a variable
  doesn't split into arguments (`${=LIST}`), and `gen.py` refuses lexicon words in prompts ("bends" included).
- **StyLua reflows code after every edit**, so a text replacement written against older formatting silently
  misses. Edit with strict matching that fails loudly (assert one match), or by line ranges. Grep afterwards to
  confirm the change is there.
- **Stale effects after a crashed review:** a review that crashes can leave effect time at 0. Earlier effects stay
  frozen and reappear in the next run. Rerun after a moment, or start Play fresh.
- **Light-driven floor changes:** the floor whitening mid-review was Roblox dropping lights (and once, the day
  cycle). Stage fill lights are off and the clock is pinned in `art/vfx/review.py` for this reason. Keep it that
  way.
- **Hash-stable clip files:** clip files must be byte-stable or `upload.py` re-uploads unchanged clips. Referents
  are numbered per file now; don't reintroduce a global counter.
- **Asset ids:** a Decal id isn't an image id. `art/vfx/upload.py` reads the image id through Studio.
- **New uploads:** newly uploaded textures can take a few seconds to appear in Studio. Preload them, or wait,
  before judging.
- **The capture glare:** the Edit-mode review dummy sometimes captures washed out (the stage fill lights toggling).
  It doesn't affect poses; recapture if the colours matter.

- **Beam textures run along the image's vertical.** A Roblox Beam lays its texture with the image's Y along the
  beam, so a mesh strip (U along, horizontal) shows up turned a quarter turn on a beam. Ribbons use the
  `beam_*` copies (`beam_of()` in `make_textures.py` turns them).
- **Meshes are centred on their bounding box.** A piece that "rises from the ground" (a wave, a slab, a column)
  sits half underground unless it's lifted by half its height, and lifted again as it grows (`cf` and `toCF`).
- **A shot or lash that flies straight away from the camera is invisible from behind.** It's seen end-on and
  hides behind the caster. Give it a sideways sweep or bow (the Water Whip), a ring or flat crescent at its end,
  or a fat tail (the Frost Spear).
- **Steps override the keyed foot.** `steps=` replaces a foot's keyed target, so a knee lift must be in the step
  plan itself (`[(t0, t1, lifted), (t1, t2, stamp)]`), with a height of 0.3 or more.
- **Spins turn the hands and legs too.** With `hands="root"` and the legs in HRP space, a yaw spin leaves the limbs
  behind. Corkscrews use `hands="ut"` and rotate the ankle and knee targets with the yaw (`skw2` in `c_tide.py`).
- **The review leaves things behind.** Foam, frost and cracks from the last cast stay in the next sheet. Restart
  Play (`tools/vfx_cycle.sh`) before judging a move against another's leftovers. (The stand-in Stone Wall is now
  removed at the start of the next run.)
- **Big scripts don't sync the plain way.** A plugin can't set `Source` past 200,000 characters, and `execute_luau`
  takes at most 200,000 characters of code. PowerFX passed both on 2026-11-04, and Studio kept running the old code
  without saying so. `tools/studio_sync.py` now sends a big file in pieces and writes it through
  `ScriptEditorService:UpdateSourceAsync`. Always read the sync's output (`BAD` means Studio still has the old
  script); don't pipe `tools/vfx_cycle.sh` through `tail`.
- **StyLua can take two passes** to settle a long `FX.emit` call. Run it twice if `tools/check.sh` still shows a
  diff.
- **A sleeping display stops every review.** With the Mac's display asleep, Studio stops rendering:
  `RenderStepped` doesn't fire, effect time stays frozen and every frame request times out, while `Heartbeat` and
  `execute_luau` still work. Wake it with `caffeinate -u -t 3` and keep it awake for the batch with
  `caffeinate -d -u -t 2400` in the background.

- **Fingers along a held prop leave its roll undefined.** The hand turns only about its fingertip line, so a
  blade aimed along the fingers lands at random and flips between frames (the Iron Jian, 2026-11-04). Use grip mode
  (section 1.5), and look at clips with the prop in hand: the old reviews never showed the sword, so nobody saw it.
- **`sketch.py`'s game view** sat behind-left (yaw 196) while the comment and `review.py` said behind-right. It's 168
  now, matching Studio.

## 6. Where everything lives

| What | Where |
| --- | --- |
| Clips (fire) | `art/anim/c_flame.py` (Surge takes since 2026-11-05); shared pose tools in `pose.py`, `lib.py` and `c_powers.py` (`body_fn`, `move`, `jolts`, `tremor`) |
| Swords | `art/anim/c_jian.py` (`grip`, `sword_fn`, `turn`), held props in `art/anim/prop.py`, the trail `FX.bladeTrail`, the cut `CombatFX.bladeCut`, the flow and the rest in `AnimController` (`FLOW`, `Jian_Rest`) |
| Clip checks and allowances | `art/anim/build.py`, `art/anim/clips.py` (`ALLOW`) |
| Clip review | `art/anim/review.py` (Studio; `--workshop` in the workshop place), `art/anim/sketch.py` (offline), `art/anim/chain.py` (a chain with its crossfades) |
| The owner's hand-made clips | `art/anim/workshop/` (his place), `art/anim/baked.py` (pull, info, retime), `art/anim/baked/` (the pulled sources), `lib.baked`, `c_brawler.py` / `c_jian.py` M1s |
| AI motion (Surge, Kimodo) | `tools/hymotion_gpu.py` and `tools/motion_gpu.py` (the Modal GPUs), `art/anim/gen.py` (make takes, sheets), `art/anim/takes.py` (where each take strikes), `art/anim/retarget.py` (SOMA and SMPL-H to R15, loops), `art/anim/c_flame.py` and `c_gen.py` (kept takes), `/eb anim` (try a clip on your character) |
| Clip upload | `art/anim/to_rbxmx.py`, `art/anim/upload.py`, `tools/gen_anims.py` -> `src/shared/AnimIds.luau` |
| Textures | `art/vfx/make_textures.py` -> `art/vfx/out/tex/`, list in `art/vfx/TEXTURES.md` |
| Mesh kit | `art/vfx/build_vfx.py` (Blender) -> `art/vfx/out/vfx_kit.fbx` |
| Uploads and ids | `art/vfx/upload.py`, `art/vfx/ids.json`, `tools/gen_vfx.py` -> `src/shared/VFXAssets.luau` |
| Effect toolkit | `src/client/FX.luau`: `mesh`, `emit`, `stream`, `smear`, `beam`, `light`, `after`, `setTimeScale`, `tex`, `scaledSeq` |
| Templates and palettes | `src/client/FXTemplates.luau` (`T.fireTongue`, `fireBody`, `fireBurst`, `fireSmoke`, `fireEmber`, `fireStar`, `fireImpact`, `fireGlow`, `fireGather`) |
| Move effects | `src/client/PowerFX.luau`: a section per power; fire helpers `ignite`, `fireTrail`, `fistBlast`, `fireLance`, `fireSwoosh`, `fireLayers`, `fireBurst`, `groundMark`, `ringPoints`, `burn`, `fireRamp`, `fireStrikeFn` (the fire M1 chain); the same set per element: `waterTrail`/`palmBlast`/`waterSwoosh`/`waterLayers(..., deep)`, `earthTrail`/`rockBlast`/`rockSwoosh`/`earthLayers`, `airTrail`/`windBlast`/`windSwoosh`/`windLayers`, `iceSwoosh`/`iceDart`/`crystal` |
| Hit reactions on the victim | `CombatFX.elementOn` (was `fireOn`): fire, water, earth, air and ice, sized by tier |
| Screen for ultimates | `FX.dim` (world tint, its own ColorCorrection), `FX.fovPull` (charge narrowing), `FX.fovKick`, `FX.impactFrames` |
| Preloading, fades, hitstop | `src/client/Controllers/AnimController.luau` (`playerClips`, `warm`, `ending`, `SETTLE`, the victim shake) |
| Sky Step per element | `PowerFX.skyStep` (the `SKY_STEP` table), `AnimController.skyStep` (`SKY_STEP_CLIPS`), the echo in `Systems/Movement.luau` and `CombatFX` |
| Effect review | `art/vfx/review.py <power or brawler/jian/sling> <move> [index]`, `tools/vfx_cycle.sh` |
| Ribbons, tracks, tickers | `FX.ribbon` (water whips, streams, wind lines, tails), `FX.track` (a part's path), `FX.tick` (per-frame callbacks); all on effect time |
| Element clips | `c_tide.py` (Tai Chi), `c_stone.py` (Hung Gar), `c_gust.py` (Baguazhang), `c_ice.py` (Tai Chi, then lock), `c_flame.py`; weapons `c_brawler.py`, `c_jian.py`, `c_sling.py` |
| The method's research | `docs/ANIM_VFX_METHOD.md` |
| Real water (the lab) | `src/client/WaterFX.luau` (body, drops, crown, wet, fall), `art/vfx/build_water.py` (the tube with its bones, drop, ball, splash frames), `art/vfx/crown.py` (the crown splash), `art/vfx/splash_sheet.py` (a look at splash frames offline), `/eb waterlab` |

## 7. Status (2026-11-04)

**Flame was amplified on 2026-11-04** (sections 1.1 to 1.4): the M1 chain, Fire Fist and Inferno Pillar clips
rebuilt for the camera behind the fighter, every flame effect bigger and recoloured, preloading, hitstop and fades
reworked. The owner approved it ("comparable" to Blox Fruits), and **the same pass was done for Tide, Stone, Gust and
Ice the same day** (section 4.3 lists what each got). Every element's M1s are full body and land beside or above
the head, every skill and ultimate was re-aimed and enlarged, and every hit reacts in the attacker's element.

Every Phase 1 element is done the Flame way: Tide, Stone, Gust, Ice and Flame, each with its own sheets, clips,
M1 chain effects and Sky Step. Brawler and Iron Jian clips and effects are reworked, and the Slingshot effects;
`PROGRESS.md` has the details. A new power copies the nearest element's file and its recipe:
- **Water:** ribbons with a body layer and a highlight layer, splats, foam.
- **Earth:** `earthy()` ground, slabs, cracks, dust.
- **Air:** wind strips over a mint edge layer, swirls.
- **Ice:** `crystal()`, `iceDart()`, frost.
