# The Arts overhaul: the brief (rewritten 2026-12-10)

What every power in the game is built to, and how effects and sounds are made now. First written 2026-11-08 for the
14 Arts of Phase 2; rewritten 2026-12-10 after Flame, Tide, Stone, Gust and Sand were rebuilt to the same bar (in
Fight Bosses For Animals on 2026-12-04, then brought back here). Two things changed in that rebuild and are now the
way for every new power:

- **Effects** are built on `src/client/ArtTools.luau`, from two or three pieces the Art owns, and checked on a stage
  **and then in the live game through the real keys** (section 6).
- **Sounds** are made with **ElevenLabs**, one take per slot, never picked from the Creator Store (section 7).
  the owner, 2026-12-10: ElevenLabs is used for every future sound in the game, not only powers.

The step-by-step is `docs/NEW_POWERS_AND_SWORDS.md`. `docs/ANIM_VFX_GUIDE.md` still holds (real 3D section 1.10, the
camera behind the fighter 1.1, timing 1.2), except where this file raises the bar.

## 1. Why the bar is where it is

The owner tested the 14 new Arts on 2026-11-08 and rejected every effect, animation and sound:

> they need a overhaul and completely reworked and make way better. they all need to be 100X more dramatic and cooler
> and louder and longer and better and everything looks too bland and like nothing is happening and you got rid of
> the realistic vfx that we were going for go back to that and you just copied and pasted the other vfx over to the
> new ones. No I need better animations better VFX new things for each new art ... needs to be better then blox
> fruits ... make the transformation animals looks a million times better ... when transforming into something the
> users character has to go away. The sounds are the most important parts and if they are off this game won't work
> ... these affects NEED TO GRAB ATTENTION.

He sent 8 Blox Fruits screenshots as the bar (kept outside the repo, they are another game's frames). What they
share: effects fill the screen; white-hot cores with glow round them; many layers at once (a column, rings round it,
arcs crackling through it, debris, embers); constant motion (swirls, spirals, rings racing out); dark silhouettes
against bright light; saturated colour.

On 2026-12-03 he asked for the same for the four starters and Sand: *"they are old and not following the new
protocol for how things should look ... follow the same overhaul method and make sure the sounds and everything is
perfect ... and also do sand aswell that one is lacking and not that good"*. All 19 powers are now on this bar.

What was measured wrong the first time (2026-11-08), so it is not built again:

- **Short:** every Z/X/C/F fired its whole payload between 0.30 and 0.40 s; most pieces lived 0.1 to 0.45 s.
- **Small and thin:** arcs and bolt cores 0.05 to 0.5 studs, rings 0.04 thick, fire balls that shrank to a fifth. From
  the camera 12 studs behind, a hit lands 19 to 24 studs from the lens: a 0.2-stud bolt is a few pixels.
- **Faint:** rings at t 0.45 to 0.65, glow at t 0.5 to 0.72, Glass at t 0.15 to 0.62; only soft haze lasted past 0.6 s.
- **Little screen punch:** shake 0.25 to 0.6 and a 3 to 7 degree kick, caster only; impact frames with no silhouettes.
- **Copy-paste:** shared flame, water, bolt and ring helpers recoloured from Art to Art; every ultimate the same
  template.
- **Nothing reacts:** hits showed only a damage number; transform, blink, shield pop, heal and chain arcs were silent.
- **Borrowed everything:** no Art had its own M1s, sounds or ride loops; the Pact forms were blocky toys with the
  rider still sitting on them.
- **Animations:** most strikes 0.78 to 0.88 s long, windups at the speed cap, frozen tails, forward strikes hidden
  behind the head, upper-body-only copies on ultimates.

## 2. The bar (every move)

1. **Its own identity.** Every Art has its own shape language, palette, material mix, motion and sound. Nothing an
   Art draws may be another Art's piece recoloured. Shared code is only the camera and screen grammar (`ArtKit`) and
   the plumbing (`ArtTools`); the shapes on screen are the Art's own.
2. **Four phases, every move:** anticipation (the body charges: glow, gather, sparks, rising motes, the ground reacting),
   release (exactly on `spec.hitAt`, plus `delay` for falling things), impact (a flash core, a 3D shockwave, debris, a
   screen beat), aftermath (the element stays: burning ground, a smoke column, wet ground, crackling arcs, a crater,
   drifting embers, settling sand).
3. **Scale for the camera behind** (it sits about 12 studs back and 4 up):
   - M1: a contact piece at least 2.5 studs across, a trail along the whole swing at least 0.6 thick.
   - Skill (Z/X/C/F): its main shape 8 to 20 studs; nothing that carries the move under 0.6 studs thick.
   - Ultimate (V): fills the screen, 30 to 80 studs; the camera sees it from the charge to the end.
   - Big pieces go off-axis (sideways sweeps, tall columns, rings across the line, the big piece at the far end), never
     only straight ahead behind the caster.
4. **Duration:** skills read for 0.8 to 1.5 s with an aftermath of 1.5 to 3 s; ultimates own the screen 2.5 to 5 s with
   an aftermath of 3 to 6 s. Hits never vanish in a blink.
5. **Bright and solid:** Neon hearts that bloom (ArtKit raises the bloom for the beat), half-see-through glow round
   them, white-hot only for a frame or two then the Art's hot colour. The thing that carries the move is at most
   t 0.35. Big flashes light the ground (`FX.light`, few and short).
6. **Screen punch** (`ArtKit.punch`): M1 light, skill, heavy, ultimate tiers; nearby viewers feel ultimates too
   (scaled by distance); ultimates get impact frames with the fighters' silhouettes, a charge dim and FOV pull.
7. **Real 3D** (guide 1.10): water is lit glass that falls and wets the ground (`WaterFX`); rock and metal are real
   chunks that clatter (`WaterFX.rocks/chunks`); fire, energy, light and air are glowing or glass volumes
   (`VolumeFX`, Neon and Glass meshes); only soft smoke, dust, sand haze, cloud and steam stay soft sheets. No
   camera-facing stars, splats or painted strips.
8. **Hits react on the victim** in the Art's look (`Art.hit`), for every kind of move.
9. **Performance:** counts through `FX.count` / `ArtKit.n`, garnish marked `minor`, budgets respected (VolumeFX 260 x
   quality, drops 140, chunks 120 x quality, lights 6); a far-off cast skips its work; tickers set `FX.others`.

## 3. Each Art's identity (the starting direction; the Art's design page deepens it)

| Art | Palette | Made of | Signature |
| --- | --- | --- | --- |
| Flame (fire, starter) | white-hot, yellow, orange, red, deep red | tongues of flame three deep (kit flame meshes in Neon), VolumeFX fire bodies, scorched ground | fire and nothing else: a roaring lance with a crown at its far end, a man-high wall of flame, a 56-stud pillar that leaves the ground burning |
| Tide (water, starter) | foam white, aqua, sea blue, deep blue | bent glass water bodies, a curling wave sheet with a foam crest, crowns and real drops that land and wet the ground | the open sea, clean and bright: a whip that lashes the whole front, a double-helix bolt, an undertow that hauls back, a curling wave 22 studs tall running the line |
| Stone (earth, starter) | granite grey, dark and pale rock, earth, dust; jade only as a blink in the cracks | jagged spires and shards in Slate, crust plates heaved up, real chunks that clatter and lie there, low dust | granite that bursts up, stands and crumbles: a boulder built on the fist, the server's wall dressed as the Art's own, a barrage of pillars each taller than the last |
| Gust (air, starter) | white, pale, mint, teal glass, storm grey | tinted Glass that bends the world behind it, thin white wind lines, see-through ribbons, leaves, dust and grit carried | clear air seen by what it bends and carries: a cone of bent air, a spinning lens shot, a ball of turning wind, a funnel 66 studs tall that walks the line |
| Sand (earth, phase) | gold, ochre, umber | Sand-material 3D streams and mounds, grains, sand haze sheets | flowing sand whips, a sinkhole vortex, a towering sandstorm wall with rocks caught in it |
| Smoke (fire, phase) | grey-violet, soot, ember orange | thick billowing smoke sheets, ember sparks, glowing ember eyes | smoke cannon blasts, a rolling smoke dome, a 30-stud smoke titan that rises and smashes |
| Cloud (air, phase) | white, sky grey, storm blue | cloud sheets, real 3D rain that splashes, vapour cones | a dense cloud punch, a storm cloud raining, a cumulus hammer crashing down from the sky |
| Lightning (air, phase) | white core, electric yellow, violet edge | thick jagged Neon bolts with glow sheaths, plasma balls, scorch | branching discharges, an instant beam, a colossal pillar of lightning from a gathering storm |
| River Serpent (water, pact) | river teal, pearl, deep blue | glass water bodies, water serpents with heads | serpent-shaped water projectiles, a whirlpool with rising walls, the River Serpent form |
| Ghostfire (fire) | spectral cyan-green, white, violet | translucent spectral flame volumes, wisps with faces of light | ghost flames that drift and curl the wrong way, a spectral serpent of flame devouring the line |
| Meteor (earth, mythical) | night violet, white-hot, burning orange | flaming rocks with plasma trails, a gravity lens, craters | meteors raining from a rift in the sky, a black-hole gravity well, a giant meteor crash with a mushroom cloud |
| Bubble (water) | iridescent cyan, pink, white | clear glass bubbles with sheen that pop into real drops | bubble volleys, a trap bubble, a dome shield, a swirling storm of hundreds of bubbles that chain-pop |
| Lodestone (earth) | iron grey, magnetic red and blue, spark orange | iron chunks and filings, visible field-line arcs, armour plates | iron gauntlets assembled from filings, field lines yanking foes, an iron shell, a metal storm vortex that bursts |
| Sound (air) | violet, magenta, white | distortion rings and lenses, concentric shockwaves, ground ripples | visible sound: cone blasts, a wall of rings through walls, a ticking mine, a resonance dome that ripples the ground |
| Abyss (water, legendary) | navy, black, bioluminescent cyan | deep dark water, glowing specks, a leviathan's head | dark blade arcs, an imploding pressure orb, tentacles that grab, a leviathan maw surging out of a dark rift |
| Lava (fire, phase) | black basalt, molten orange, yellow-white | crusted molten volumes, glowing cracks, basalt rocks, lava rivers | molten fists, a lava glob pool, the floor melting, a volcano erupting with lava bombs and rivers |
| Tempest (water, legendary) | storm blue-grey, white lightning, spray | storm water, rain, jagged lightning, waterspouts | squall blades, a waterspout lance, a storm ring, a hurricane with funnels, rain and lightning |
| Phoenix (fire, pact) | gold, orange, crimson, white-hot | VolumeFX fire, flame feathers, wings | talon slashes, burning feathers, a rebirth pillar with wings unfolding, the Phoenix form |

(Ice is drawn by its own module too, `Arts/Ice.luau`, from the Water lab's approved glass and chunks.)

## 4. The transformations

The River Serpent and Phoenix forms are hero models (smooth, organic, glowing), animated in code on their own bones
(procedural: the body follows the flight path, wings beat, the jaw opens on attacks), with a transform-in sequence
(the element swallows the caster, a flash, the creature bursts out with a roar and a shockwave) and a transform-out.
**The caster's character is hidden for every client while the form lasts**, and also while a move turns the caster
into something else (Bolt Step into a bolt, Smoke Ride into smoke, Deep Dive into water, Burrow Dash underground).

## 5. Animations

Every move gets a new Surge take (guide 1.9) prompted for drama that reads from behind: big wind-ups, the whole
body committed, wide stances, ultimates with a held power pose and a tremor, strikes landing beside or above the head.
The server's frame data (`hitAt`) doesn't move. Ultimates play full body.

What the starters' rebuild added (2026-12-04): a take is cut by `art/anim/arts.py` (scored by its numbers, the
contact put on the clip's own `Hit` marker, a sheet drawn, uploaded, only that clip's id changed, the old id kept in
`art/anim/out/arts/previous.json`). **Many takes come back near-still: a take ships only when its numbers and its
sheet beat the clip already there.** Of 42 batches, 14 shipped; a tuned punch chain is never re-cut blind.

## 6. Effects: the way they are built now

`src/client/Arts/Flame.luau` is the worked example; `Tide`, `Stone`, `Gust` and `Sand` follow it.

**Build**

1. **Say what the Art is and is not, at the top of the file.** Flame: "fire and nothing else. No rock (Lava,
   Meteor), no spectral colour (Ghostfire), no wings (Phoenix), no smoke-first look (Smoke)". Then its palette as
   named colours and one line of motion ("catch, roar, lick upward, burn down"). Every later choice is checked
   against those lines.
2. **Take the plumbing from `ArtTools`, never copy it:** `local kit = ArtTools.kit("<Name>")` gives `guard`, `cue`,
   `tick` and `every`. Every timed piece of the module runs through them, so an error in an effect warns
   `[<Name>]` and never breaks casting or the frame loop. Also there: `staged` (one mesh through rise, hold and
   sink), `along` (pieces laid down a moving limb, the same at any frame rate), `lobVel` / `landTime` (things
   thrown land where they should), `groundAt` / `isWater`, `fakeCtx` (drawing outside a cast), `bodyFlash`,
   `carrier`, `TIER_SIZE`. `ArtTools` holds no shape an Art is known by.
3. **Make two or three pieces, then make every move out of them.** Flame's is the tongue (a kit flame mesh three
   layers deep that leaps off its base, stretches, thins and dies); its bodies are VolumeFX fire; its ground is
   scorch, small fires and glowing cracks. An Art whose every move is built from its own few pieces reads as one
   thing; an Art built move by move from whatever is to hand reads as a collage.
4. **Give the Art its whole surface:** `cast` (Z X C V F), `m1` (the chain), `flies` + `flight` for its own shots
   (PowerFX asks the Art first), `hit` for the reaction on the victim, `effect` for server effects, `wall` when the
   server makes a wall for it (Stone hides the plain collider on this screen and draws its own). Add it to
   `ArtsRegistry.FILES`.
5. **Put the piece that carries the move where the camera can see it.** The caster's body hides what happens straight
   ahead: Fire Fist could not be read from behind until a tall crown was added at the lance's far end.

**What review taught (2026-12-04), so it is right the first time**

- A big see-through Neon body that holds its size reads as a balloon: **bodies shrink as they fade.**
- Outer layers at full count read as cellophane: fewer, darker, one piece in three in the cooler colour. Every piece
  the same colour reads as one flat sheet.
- A wide Neon torus on the ground reads as a painted band: one thin band with a Glass twin, low opacity past 8 studs.
- Full-brightness Neon reads as pale cream; clear glass vanishes on pale ground; big glass reads as soap bubbles.
- A coloured point light recolours everything near it: Stone's jade light turned grey pillars green. Light with the
  colour of the thing lit, or with white, briefly.
- A ground wave sized for the blast reaches the caster: a 22-stud ash wave stood as a brown wall in front of the
  camera. Aftermath stays inside the blast, or low, or behind the target.
- Soft sheets are for after the event (soot after fire, dust after rock): a move whose main shape is haze reads as a
  smudge. That is what was wrong with the first Sand.

**What the second look taught (2026-12-10, the four rough spots fixed in this game)**

- **Wind is ribbons that turn, never a skin.** Any smooth round Glass shape reads as a soap bubble, however clear:
  the Air Shield's wall is helix ribbons turning against each other, and its bursts leave the glass ball out.
- **A standing jet of water carries no highlight ribbon** (on a still tube the scrolling white reads as beads in a
  pipe). It is fat at the foot, thin at the head, and its white is the drops and foam thrown off the head.
- **One big cloud mesh laid flat reads as a loaf.** A billow is a heap: a body plus smaller lobes, each turned any
  way up, tumbling, lit from above (gold tops, shaded sides).
- **Dust thrown wide and low is a grey haze over the ground.** Keep it close to what throws it and send it up.

**Check (in this order; `docs/NEW_POWERS_AND_SWORDS.md` step 9 has the commands)**

1. `tools/lint.sh <files>`.
2. **On the stage, frame by frame:** `tools/art_review.py <power> <move> --times ... --views game,side`. A copy of
   the character on a floor far from the map, the uploaded clip, the real effect code in slow motion, one tile per
   time and view. This is where shapes, sizes and timing are judged.
3. **In the live game, through the real keys:** `tools/art_cast.py <power>`. It prints the states the character
   went through, the clip that played, the effect parts alive and the warnings. **If the states never show
   `casting`, the press did nothing and the run proves nothing.**
4. **Each ultimate from the game's own camera**, a target 6 studs off and 25 studs off. The stage hides what the
   live camera shows (both the brown wall and the green pillars were found this way, after the stage looked right).
5. At most three Studio rounds (every move once, the fixes, a confirm), then the owner plays it and judges.

Traps met on 2026-12-10: `tools/studio_sync.py` only writes in Edit mode (in Play it answers `BAD ... in Play mode`
and the captures that follow show the old code); `tools/art_review.py` needs Pillow, which `/usr/bin/python3` has and
the Homebrew python does not; a clip or sound that fails to load makes no script warning, so read the output for
"doesn't have access permission" after the first cast of anything newly uploaded.

## 7. Sounds (the owner: the most important part)

**Every take is made with ElevenLabs** (the owner, 2026-12-02 for the fighting sounds; 2026-12-10: every future sound
in the game). One take per slot, written in `audio/eleven/manifest.json` with its prompt before it is made, generated
once, never generated again; a take he wants changed is a new prompt, a yes from him, and one new take. The steps
are `docs/NEW_POWERS_AND_SWORDS.md` "Sounds". The Creator Store picker (`tools/sound_ear.py`, CLAP scoring, the A, B
or C choice) is retired: the library takes already in the game stay until that sound is next touched.

What a move's sound is made of has not changed. The Iron Jian's recipes are the model, because the owner says they're
good: three roles that meet on the contact frame (an air transient aligned by its peak to the release, a short quiet
tail of the source's character, the contact impact on the target when a hit lands), each strike its own pitch,
escalation only on finishers (a second bigger transient, a longer tail, one deep boom). For the Arts:

- every layer sounds like the Art's own source (electric arcs and thunder for Lightning; claps, booms and resonant
  rings for Sound; metal clangs, scrapes and snaps for Lodestone; real bubbles for Bubble; lava bubbling, sizzle and
  rock for Lava; deep water and pressure for Abyss; and so on), never another Art's take;
- skills add a cast or charge layer; ultimates add a riser through the charge, one deep boom on the release and a
  long aftermath tail (3 to 6 s); long effects get beds (rain, crackling fire, wind) and flights get loops;
- louder than before, and locked to the animation's markers and the effect's beats; at most three layers at once.

How the slots of an Art are planned now (the starters are the examples: Flame 16, Tide 17, Stone 16, Gust 15, Sand 13):

- **A punch set** for the M1 chain: `m1.swish` (the swing), a character layer (`m1.flutter`, `m1.drip`, `m1.grit`,
  `m1.trail`, `m1.tail`), `m1.hit` (contact), `m1.fin` (the finisher).
- **One or two slots per skill**, named for what happens (`ignite`, `blast`, `throw`, `explode`, `wall`, `jet`), not
  for the move, so two moves can share a cast layer when it is honestly the same event.
- **The ultimate's own three:** a charge, the release, the aftermath (`charge`, `erupt`, `burn`).
- **Loops** for anything that lasts: a flight, a ride, a storm (`flight`, `roar`, `ride`, `storm.loop`). A loop's
  prompt ends *steady and constant, no start and no end*; it is its own file, closed with a crossfade.
- **The prompt** says what the sound is, what it is made of, its character, then *close-mic, dry, short, no reverb
  tail*. The game adds the space; a take with its own room sounds pasted on.
- An Art's one-shots are **one pack file** (each slot a region of it); its loops are separate files. An Art is 1
  upload plus its loops, not 17.
- **A recipe is retimed whenever its clip changes** (Fire Fist became one punch: its recipe lost the second hit).
- The takes are levelled by numbers when they are shaped. **Nobody has heard them until the owner does:** say so in
  the report, and point him at `/eb sounds`.

## 8. Where things live

| What | Where |
| --- | --- |
| The spectacle kit | `src/client/ArtKit.luau` |
| The shared plumbing | `src/client/ArtTools.luau` |
| One module per Art | `src/client/Arts/<Art>.luau` (19: Flame, Tide, Stone, Gust, Ice, Sand, Smoke, Cloud, Lightning, RiverSerpent, Ghostfire, Meteor, Bubble, Lodestone, Sound, Abyss, Lava, Tempest, Phoenix), listed in `src/client/ArtsRegistry.luau` |
| Routing (cast, M1, flights, effects, hits, walls) | `src/client/PowerFX.luau`, `src/client/Controllers/CombatFX.luau`. PowerFX's own `flame`, `tide`, `stone` and `gust` only draw now if that Art's module fails to load |
| Design pages | `docs/arts/<art>.md` (`flame.md` is the template) |
| The Art mesh kit | `art/vfx/build_artkit.py` -> uploaded as its own Model, loaded into `EB_VFXKit` |
| Pact forms | `src/client/PactForms.luau`, `art/npc/forms/` (Blender) |
| Sounds | `audio/eleven/manifest.json` (every take's prompt and ids), `tools/eleven_record.py`, `tools/eleven_sfx.py`; `audio/pass/arts/<art>.py` (slots and recipes per Art), `tools/sound_pass.py build`, `SoundController` |
| Clips | `art/anim/gen.py` (Surge takes), `art/anim/arts.py` (pick, cut, upload) |
| The checks | `tools/art_review.py` (stage), `tools/art_cast.py` (live keys) |
| Older versions | `archive/old_art_effects/` (the first Sand, PowerFX2a/2b, the files as they were before 2026-12-10) |

## 9. How each Art is tested (Studio)

1. `tools/studio_lock.sh acquire <Owner>` (fair queue; hold it for one batch, under 20 minutes, then release).
2. Never while the owner is playtesting (check the state and the console first).
3. Stop Play, `python3 tools/studio_sync.py <your files>` (read the output: BAD means Studio kept the old script),
   start Play, press Space on the title, wait for `EB_Join.Saves.Panel.Action` to be Active, click it, wait for the
   character.
4. `/eb tp arena` for open ground. Sounds play through the owner's speakers: mute them on the Client datamodel for
   long sessions.
5. The stage, then the live keys, then each ultimate from the game camera (section 6, "Check").
6. Judge against the bar above; fix and capture again, three rounds at most. Done is when it would stop a player
   scrolling past.
7. `/eb all` if the save's level or gear was changed; release the lock.
