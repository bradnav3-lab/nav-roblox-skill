# Meteor: the sky falls (the Arts overhaul, 2026-11-08)

Module: `src/client/Arts/Meteor.luau` (owner: the Meteor session). Brief: `docs/ARTS_OVERHAUL.md`. Moves and numbers:
`config/economy.json` `powers.meteor` (read only). The old look (`PowerFX2a.luau` `meteor()`) is replaced; only its
gameplay timing is kept (the rain lands on its six pulses, the first at the aim; the well pulses three times; Starfall
lands on hitAt + delay; the ride follows the root for its seconds).

## 1. Concept

**Meteor is the only Art whose power comes from above the world.** The sky itself takes part: it darkens toward a
violet night, stars come out, and a rift tears open in it. What comes through is space rock on fire: white-hot
leading faces, long straight tails that cool from gold to orange to an ionised violet, smoke lines that hang in the
sky after the rock has passed, and craters that glow white-hot and cool through orange into violet starlight
(never to a black crust: that is Lava's cooling). Its other half is gravity: rocks that
orbit, spirals that drag inward, a black hole with an accretion disc and light bent round it.

**Palette** (the plasma is warm, the sky is violet: complementary, so each makes the other blaze)

| Name | Hex | Used for |
| --- | --- | --- |
| VOID | `#0D0619` | the inside of a rift, the event horizon |
| NIGHT | `#2A0F5C` | the rift's shadowed rim, smoke tint, deep glow |
| VIOLET | `#7A35FF` | the Art's electric violet: rift glow, gravity rings, ionised tails |
| LILAC | `#C7A4FF` | stardust, the hot inner rim, jets |
| STAR | `#FFF4D6` | white-hot plasma (one or two frames of pure white `#FFFFFF` only on flashes) |
| GOLD | `#FFC85A` | hot plasma, the leading face |
| ORANGE | `#FF6F1E` | burning plasma, crater glow |
| EMBER | `#C8361A` | cooling plasma and cracks |
| ROCK | `#2E2538` | space rock (Basalt): dark violet-grey |
| ASH | `#4A4152` | smoke trails and the mushroom cap |
| SCORCH | `#19121C` | the blasted ground |
| DIM | `#9C7CFF` | the world's tint under the ultimate (strength 0.55: the plasma stays warm) |

These are the colours as they should **look**. Neon (and VolumeFX's Neon puffs) renders about twice as bright as its
Color, clipped, so the module sets every Neon colour at about half brightness (VIOLET is `RGB(60, 26, 175)`, GOLD
`RGB(210, 130, 24)`, ORANGE `RGB(200, 64, 10)`...): the first quick check drew the hex values straight and every
violet came out pink and every orange a pale yellow.

**Materials:** Basalt for every rock (meteors, fragments, the ride rock, the meteorite left in the crater); Neon for
plasma, rift glow, accretion disc, jets and stars; Glass only for the gravity lens (a torus round the hole, with
opaque pieces inside it: Glass hides transparent things behind it); soft smoke sheets (the smoke sheet tinted ASH) for
contrails, crater smoke and the mushroom cap; the ground's own stone for rocks blasted out of it (`WaterFX.rocks`).

**Shape language:** long straight tapering streaks (re-entry tails, lances), spheres and rings (rifts, orbits,
accretion discs, the event horizon), radial craters (glowing cracks, rim rocks, heaved plates), points of light
(stardust motes, stars in the sky) and **starbursts**: every flash is a white-hot core that pops for a few frames, a
burst of 3D light spikes (`ak_spike`) and a ball of fire puffs cooling gold to orange to ember. Never one big
see-through sphere or dome (the first quick check read those as soap bubbles and milky pink screens).

**A meteor** is a dark craggy rock inside a **corona** of plasma streaming back off its rim, a hot spot on its
leading face and a three-layer tail; seen head-on (Starfall comes at the camera) it is a burning ring round a dark
rock, not a white ball.

**Motion signature:** everything either *falls in* along a straight, accelerating streak or *orbits and spirals
inward*; every landing then blasts *radially* (rings racing out, a dome, debris in arcs). Nothing licks or flickers
like fire tongues; plasma streams.

**Unlike every other Art:** Lava is molten ground that wells up and flows (black crust, bubbling); Meteor comes down
from the sky through a violet rift and leaves sky-borne streaks. Ghostfire and Phoenix are flame tongues; Meteor's
fire is re-entry plasma on rock. Lightning's bolts come from storm clouds; Meteor's only crackle is the violet rim of
a rift. Nobody else has gravity: orbiting rocks, inward spirals, a black hole, lensing.

**Shared kit pieces used:** `ak_meteor` (every meteor and the ride rock; fallback the kit's `rock_c`), `ak_torus` /
`ak_torus_fat` (rings, rims, accretion disc), `ak_arc` (the lensed arc over and under the black hole), `ak_dome`
(blast domes), `ak_crack` (crater cracks, violet in the well), `ak_ripple` (the rift's vortex, the well's ground),
`ak_funnel` (matter dragged up into the hole), `ak_crust` (plates heaved up round the big crater), `ak_spike` (crater
shards); the main kit's `streak` (every plasma tail), `rock_a/b/c`, `orb`, `ball`, `cylinder`.

## 2. The moves

Times are seconds from the cast. Sizes in studs. The camera sits about 12 behind and 4 up; the review's `game` view
is 10.5 behind, 4 up, 3 right, FOV 70 (the frame's top is about 25 degrees above level).

### Z Comet Fist (melee, range 10, width 7, one hit at 0.30, heavy)

Clip `Meteor_Z_CometFist`: the right fist pulled back past the hip, a heavy right straight at chest height into a deep
bow stance.

- **Anticipation 0.00-0.30:** the body charges gold (`ArtKit.charge`). Eight pebbles and stardust motes spiral in from
  4 studs round the right hand and fuse onto it; from 0.08 a craggy meteor (0.5 to 1.9) forms over the fist in Basalt
  with a gold Neon shell that brightens to white-hot by 0.25, a violet glow (3.2) round it, plasma motes shedding off
  it, a violet gravity ring (5 to 1) tightening at the feet.
- **Release 0.30, impact 0.35:** the fist's meteor (2.6, in its corona) is driven down the line into the ground 13
  ahead: a plasma lance along its path (white-hot core 1.4 wide, orange sheath 3.1, violet outer 4.8, each a tapering
  3D streak that snaps out), a shock cone of eight streaks flaring off the throw toward the camera, two gold rings
  across the path. It strikes the ground 0.05 s later and erupts: a flare (9) with a starburst of light spikes and a
  ball of fire puffs, fire thrown up out of the crater, a shaft of light (16), a flat starburst along the ground, a
  white-gold ring racing out (to 10) with a violet one behind it (to 14), ten burning fragments, twelve rocks of the
  ground, a crater (radius 4.5) with glowing cracks on a white-hot floor, a little dust, stardust; a furrow scorched
  along the ground from the fist to the crater. `ArtKit.punch` heavy, orange. (A blast at chest height straight
  ahead hid behind the fighter and read as a white blob from the camera behind; a strike into the ground throws
  everything up where the camera sees it.)
- **Aftermath 0.30-2.6:** the furrow and crater glow and cool (white-hot to orange to violet over 2.2 s), smoke curls up
  from them, the fist smoulders, motes drift up and twinkle, fragments burn where they land.

```json
{"move":"comet_fist","beats":[
 {"t":0.0,"event":"charge-start","note":"gravel whirring in round the fist, a rising stone-grind with a hot hiss under it"},
 {"t":0.25,"event":"charge-peak","note":"the fist ignites: a short bright sizzle swelling into the throw"},
 {"t":0.3,"event":"release","strength":"heavy","note":"an air-tearing whoosh with a plasma crack on its front edge, peak on the frame"},
 {"t":0.3,"event":"impact","note":"rock blast at the tip 10 studs out: a deep stone crunch and a short boom, gravel tail"},
 {"t":0.45,"event":"aftermath-start","note":"fragments pattering down, the crackle and tick of cooling rock"},
 {"t":2.6,"event":"aftermath-end","note":"the last hiss of the furrow dies"}]}
```

### X Meteor Rain (area radius 14 at the aim, range 60, six hits 0.8 to 1.8, delay 0.5)

Clip `Meteor_X_MeteorRain`: the right arm raised to the sky, then swung down to point at the ground ahead (0.30).

- **Anticipation 0.00-0.30:** the body charges violet; motes stream up off the raised hand; a rift tears open in the sky
  42 beyond and 28 above the aim (radius 0 to 15 by 0.35 s, back-eased): a black-violet void that wobbles at its edges, a
  violet rim with a white-hot inner edge, twelve streaks of light spiralling into it, stars twinkling inside, violet
  arcs crackling round the rim and a soft violet glow boiling off it. On the ground the strike zone lights: a violet ring (radius 14) and a small gold ring where each of the
  six meteors will land.
- **Release 0.30:** the rift flares (a lilac ring 15 to 26), and the first meteor drops out of it.
- **Travel 0.30-1.80:** six main meteors (rock 4.4 to 5.2, white-hot nose, orange shell, gold-orange-violet tail 20
  to 26 long, plasma puffs and an ASH smoke line left hanging in the sky), each leaving the rift 0.5 s before its pulse
  and landing on it (the first at the aim, the rest within 12); twelve smaller meteors (1.6 to 2.8) fall between them
  inside radius 18 so it reads as a real rain.
- **Impact (each pulse 0.8, 1.0, 1.2, 1.4, 1.6, 1.8):** a flare (9), a shaft of white-hot light shooting up (18, the
  first and last 26), a fat gold ring racing out (2 to 12), a violet ring behind it (1 to 16), a dome front (2 to 8),
  five burning fragments, eight rocks of the ground, a crater (radius 3.5) with glowing cracks, a
  dust wave, stardust; its target ring flashes and goes. `ArtKit.punch` skill each (heavy on the first and last).
- **Aftermath 1.8-4.2:** the craters glow and cool and smoke, the smoke lines hang in the sky and thin, motes drift,
  the rift closes at 2.1 (shrinks to nothing with a lilac flash), the strike-zone ring fades.

```json
{"move":"meteor_rain","beats":[
 {"t":0.0,"event":"charge-start","note":"the sky tearing open: a low groaning rumble with a glassy shimmer of stars rising over it"},
 {"t":0.3,"event":"release","strength":"heavy","note":"the rift cracks wide: a ripping boom, then the first descending whistle-roar"},
 {"t":0.3,"event":"travel-start","note":"each meteor a fast incoming roar with a plasma hiss, 0.5 s long, landing on its pulse"},
 {"t":0.8,"event":"impact","note":"first meteor at the aim: heavy rock-and-fire blast, deep thump"},
 {"t":1.0,"event":"pulse","note":"meteor blast, pitch up a step"},
 {"t":1.2,"event":"pulse","note":"meteor blast, pitch down a step"},
 {"t":1.4,"event":"pulse","note":"meteor blast"},
 {"t":1.6,"event":"pulse","note":"meteor blast, pitch up"},
 {"t":1.8,"event":"pulse","note":"last meteor: the biggest blast with one deep boom under it"},
 {"t":1.9,"event":"aftermath-start","note":"gravel and stones settling, crackling hot rock, the rift closing with a soft inward whump at 2.1"},
 {"t":4.2,"event":"aftermath-end","note":"the last crackle fades"}]}
```

### C Gravity Well (area radius 16 at the aim, range 40, three hits 0.30/0.50/0.70, pull 10)

Clip `Meteor_C_GravityWell`: the right palm thrust forward (0.33), then clenched into a fist and pulled slowly back to
the chest.

- **Anticipation 0.00-0.30:** a tiny black singularity with a lilac ring spins in the right palm; over the aim (5 above
  the ground) space starts to warp: motes begin circling, a violet ripple spreads on the ground (radius 4 to 16), six
  loose rocks tremble up out of the ground and hang where their spiral will begin (the first the hole eats).
- **Release 0.30:** the hole snaps open: a black event horizon (0 to 5.6 across in 0.12 s), a white-hot photon ring
  (radius 3.4) and a wider orange-violet halo ring facing the viewer, the lensed arcs of the disc bowed over the top
  and under the bottom, an accretion disc of three spinning rings tilted toward the camera (radius 4.6 white-gold, 7
  orange, 10.5 violet), two violet jets out of the poles (16 long each), a Glass lens torus bending the world round it,
  a funnel of violet light dragging up from the ground. `ArtKit.punch` heavy, violet; a violet light.
- **Active 0.30-1.45:** rocks are torn off the ground at radius 14 to 18 and spiral in faster and faster, rising into
  the disc and heating (plasma tails once inside radius 9) until the horizon eats them with a gold spark; dust streams
  in along the ground; violet arcs crackle round the photon ring. **Each pulse (0.30, 0.50, 0.70):** a ring collapses
  inward on the ground (18 to 2) and round the hole (9 to 3), the core flashes, the disc flares.
- **Collapse 1.45-1.60:** everything is sucked into the hole (the disc and rings shrink to a third) and it bursts: a
  lilac flare (12), a violet shock ring racing out on the ground (2 to 24), a violet dome front, the eaten rocks spat
  out as burning fragments, a burst of stardust.
- **Aftermath 1.6-3.8:** a dented crater with violet glowing cracks cools, rocks lie scattered, motes float up and
  twinkle, the ground ripple fades.

```json
{"move":"gravity_well","beats":[
 {"t":0.0,"event":"charge-start","note":"space warping: a deep sub drone with a thin rising whine, a reversed swell"},
 {"t":0.3,"event":"release","strength":"heavy","note":"the hole snaps open: an inward-sucking thoom, low and heavy, a pressure pop"},
 {"t":0.3,"event":"loop-start","note":"bed until 1.45: wind dragged inward and rocks grinding in a spiral, a slow pulsing hum"},
 {"t":0.5,"event":"pulse","note":"a deep gravity thump with a crackle on top"},
 {"t":0.7,"event":"pulse","note":"the third thump, lower"},
 {"t":1.45,"event":"loop-end","note":"the bed is sucked in (a fast inhale)"},
 {"t":1.55,"event":"impact","note":"the collapse: a sharp implosion click then a burst boom and flung gravel"},
 {"t":1.65,"event":"aftermath-start","note":"stones raining down and settling, a faint glassy shimmer"},
 {"t":3.8,"event":"aftermath-end","note":"silence"}]}
```

### V Starfall (area radius 22 at the aim, range 70, two hits at 2.20 and 2.40, delay 1.2, ultimate)

Clip `Meteor_V_Starfall`: both arms raised high as if holding up a boulder, held, then thrown forward and down into a
crouch (1.00).

- **Charge 0.00-1.00:** the world dims toward violet (`DIM`, strength 0.55) for the caster and anyone near, and the
  caster's view narrows; the body fills violet; 46 stars come out across the sky ahead and twinkle; a rift tears open
  190 beyond, 50 right and 75 above the aim (radius 0 to 30 by 0.7 s; VOID disc, violet rim, vortex, rim arcs), and
  from 0.35 the meteor's dark silhouette swells inside it, its leading face starting to glow; between the raised hands a
  white-hot orb with orbiting motes gathers; at the aim the impact site lights up (a gold ring of radius 22, an inner
  ring of 11, a glowing crack pattern) and ten rocks lift off the ground and hang there; pre-flashes in the rift at
  0.66, 0.78, 0.88. From 0.45 to 1.9 eight smaller stars fall all over the sky ahead (2.5 to 4 studs, long tails),
  streaking down to the horizon 45 to 150 beyond and flashing where they land: the sky is falling.
- **Release 1.00:** the orb shoots up into the rift as a violet streak, the rift flashes (a lilac ring 30 to 48), and the
  meteor bursts through. `ArtKit.punch` heavy.
- **The fall 1.00-2.20 (always in frame):** a 26-stud meteor of Basalt comes down the 210-stud slope (21 degrees, a real entry angle) (accelerating:
  0.3k + 0.7k^2), tumbling slowly, with a white-hot nose (1.2x), a burning orange shell, an orange halo (2.6x) and a
  violet glow (3.5x); its tail is three tapering streaks (core 21 wide and 78 long, orange 32 by 130, violet 44 by
  180), plasma puffs boiling off it every 0.025 s and a dark ASH smoke line left hanging across the sky; burning
  fragments break off. On the ground the site glows brighter as it comes; from 1.9 dust blows outward, the hanging
  rocks shoot up and the cracks go white.
- **Impact 2.20 (hit 1):** impact frames and the ultimate punch; a white-hot flare (6 to 44, cooling to gold) inside
  a gold-orange fireball (20 to 60); a shaft of white-hot light 110 tall shooting up out of it; violet arcs crackling
  over the crater for 1.4 s; a fireball dome (4 to 26) and a violet pressure front (4 to 62); three rings racing
  out on the ground (white-gold to 50, orange to 38, violet to 64) and one standing up behind the blast (6 to 40); a
  ring of fire racing out (24 plasma bursts riding a circle from 6 to 36); 18 burning fragments thrown in high arcs, 30
  rocks of the ground, eight crust plates heaved up round the rim; a crater (radius 20) with glowing cracks, the
  meteorite itself (14) half buried in it on a white-gold molten pool; a dust wave out to 40; a stardust burst; a big
  light.
- **Hit 2 2.40: the mushroom cloud:** a column of fire boils up out of the crater (20 bursts rising 50 to 70 studs/s),
  a cap rolls out at about 50 up (glowing puffs under 16 big ASH smoke sheets), a condensation ring round the stem (at
  25 up, 6 to 26), a second violet ring to 80. `ArtKit.punch` heavy.
- **Aftermath 2.4-8.0:** the cap climbs and spreads, the stem thins; the crater, pool and meteorite cool (white to gold
  to orange to violet over 6 s) with smoke curling off; fragments burn where they landed for 2.5 s; motes drift;
  the rift closes at 3.0; the smoke line in the sky thins by 6; the dim lifts.

```json
{"move":"starfall","beats":[
 {"t":0.0,"event":"charge-start","note":"night falls: a deep cosmic drone, distant rumbling rock and a glassy star shimmer rising"},
 {"t":0.1,"event":"charge-start","note":"the rift rips open far off: a long tearing crackle"},
 {"t":0.88,"event":"charge-peak","note":"pre-flashes: the riser peaks with a held tremor"},
 {"t":1.0,"event":"release","strength":"heavy","note":"the meteor bursts through the sky: a sky-cracking boom"},
 {"t":1.0,"event":"travel-start","note":"the entry roar: a freight-train rumble with a high plasma hiss growing louder and lower until impact"},
 {"t":2.2,"event":"impact","note":"the biggest boom in the game: a deep sub drop, a massive rock explosion, a rolling rumble"},
 {"t":2.4,"event":"pulse","note":"the mushroom: a second deep whump and a fire roar climbing"},
 {"t":2.5,"event":"aftermath-start","note":"debris raining down for seconds: rocks clattering, crackling fire, a long rumble tail"},
 {"t":8.0,"event":"aftermath-end","note":"the rumble fades out"}]}
```

### F Orbit Rock (mobility flight, 5 s at 1.5x, rides Stone_RockSurfLoop)

Clip `Meteor_F_OrbitRock`: jumps up and lands crouched on the rock (0.30).

- **Anticipation 0.00-0.30:** eight rocks are pulled out of the ground round the feet (radius 3 to 6) and spiral in and
  up to them; a violet gravity ring tightens at the feet (6 to 1); dust kicks.
- **Release 0.30 (lift-off):** the ride meteor forms under the feet (a craggy Basalt rock 6.5 x 2.6 x 7.5, a white-hot
  underside shell, a spinning violet ring under it), a lift-off burst on the ground (a gold flare, a ring 2 to 12, rocks
  and dust). `ArtKit.punch` skill.
- **Ride 0.30-5.30:** plasma streams off the back and underside (gold to orange to violet puffs, two tapering streaks
  along the flight, pointing down while it hovers), three small rocks orbit it on tilted orbits with gold tails, a
  smoke line hangs behind, motes shed. The ride ends early on the caster's screen if the flight does (a stun, a root).
- **End 5.30:** the rock cracks apart into six burning fragments, a flare and a ring; the orbiters fly off.

```json
{"move":"orbit_rock","beats":[
 {"t":0.0,"event":"charge-start","note":"rocks grinding up out of the ground and a rising gravity hum"},
 {"t":0.3,"event":"release","strength":"skill","note":"lift-off: a whoosh-boom with the plasma igniting"},
 {"t":0.3,"event":"loop-start","note":"the ride bed: a steady plasma roar and rushing wind, a low rock rumble"},
 {"t":5.3,"event":"loop-end","note":"the roar cuts"},
 {"t":5.3,"event":"impact","note":"the rock cracks apart: a stone crack and a soft fiery burst"},
 {"t":6.4,"event":"aftermath-end","note":"fragments land and tick"}]}
```

### M1 chain (Earth_M1_1 to 4: left jab, right cross, right hammer, double palm and stamp)

Each fist is a little meteor: the striking hand becomes a burning rock with a gold shell from the start of the swing,
and a 3D plasma tube trail (gold core 0.9, violet glow 2.0) follows its whole path. On contact (0.167, the finisher
0.233): a plasma blast down the arm's line past the body (core 1.3 by 5.5, orange sheath 2.6 by 7), a flare (3.4), a
ring standing across the line (0.8 to 3.4), burning chips and rocks, motes. Hit 3 slams the ground (a crater radius
2.5, a ground ring 1 to 7, rocks, dust). The finisher hurls a chunk of meteor off both palms 12 studs down the line
where it bursts (a flare of 6, debris, a ring of 2 to 9) while the stamp cracks the ground (a crater of radius 4, a fat
ground ring 2 to 12). `ArtKit.punch` light (the finisher skill). Smoke and motes linger 0.8 to 2 s.

```json
{"move":"m1","beats":[
 {"t":0.03,"event":"charge-start","note":"each fist ignites: a quick hot fizz"},
 {"t":0.167,"event":"release","strength":"light","note":"hits 1-3: a fast air-whoosh with a sizzle tail, each its own pitch (jab high, cross mid, hammer low)"},
 {"t":0.167,"event":"impact","note":"a rock crack with a short ember hiss; the hammer adds a ground thud"},
 {"t":0.233,"event":"release","strength":"heavy","note":"finisher: a bigger transient, the stamp's boom under it"},
 {"t":0.38,"event":"impact","note":"finisher: the thrown chunk bursts 12 studs out, a second crack and a longer gravel tail"},
 {"t":1.6,"event":"aftermath-end","note":"finisher's crater hiss fades"}]}
```

### Hits on the victim (`hit`)

The Art catches on the body: a white-hot flare at the chest that cools to gold (light 2.6, heavy and finisher 4.4,
ultimate 7), rings round the body (one flat, a second standing on heavy and up), burning chips of rock flung off it
(3, 6, 10), motes, a smoke puff, embers clinging to the body (0.5, 0.9, 1.6 s) and on heavy and up the body flushes
orange for a moment; an ultimate also scorches the ground under it.

## 3. Captures

Sheets land in `art/vfx/out/review/` (game camera, sand floor; frames are the clip's 60 fps frames). Each round
overwrites the sheet of the same name.

| Move | Sheet | Frames |
| --- | --- | --- |
| Z Comet Fist | `meteor_z_game.png` | 0, 8, 14, 18 (hit), 21, 26, 36, 60, 100, 150 |
| X Meteor Rain | `meteor_x_game.png` | 0, 10, 18 (release), 30, 44, 48 (impact 1), 52, 66, 78, 96, 108 (impact 6), 116, 140, 200, 250 |
| C Gravity Well | `meteor_c_game.png` | 0, 10, 18 (opens), 22, 30, 42, 56, 75, 90, 93 (burst), 98, 120, 180 |
| V Starfall | `meteor_v_game.png`, `meteor_v_wide.png` | 0, 24, 45, 60 (release), 70, 84, 100, 116, 128, 132 (impact), 135, 144 (mushroom), 156, 180, 220, 300 |
| F Orbit Rock | `meteor_f_game.png` | 0, 10, 18 (lift-off), 22, 40, 120, 200, 322 (end), 340 |
| M1 2 (cross) | `meteor_m1_2_game.png` | 0, 6, 10 (hit), 14, 24, 40 |
| M1 4 (finisher) | `meteor_m1_4_game.png` | 0, 8, 14 (hit), 18, 24, 32, 50 |
| hit() on a stand-in | `meteor_hit_heavy_game.png`, `meteor_hit_ultimate_game.png` | 0, 4, 8, 14, 24, 40 |
| Neon colour swatch | `meteor_swatch_game.png` | the palette as set and as rendered |

**Rounds**
1. First build: the scale and timing were right, the look wasn't. Neon rendered the hex palette pastel (violet pink,
   orange yellow), big see-through spheres and domes read as soap bubbles and filled the screen milky pink, the kit's
   ground wave buried every crater in brown dust for a second, Starfall's meteor read as a white ball (a white-hot cap
   over its whole face, seen head-on), Comet Fist's blast hid behind the fighter as a white blob.
2. Neon measured and the palette inverted through its curve; flashes became a white-hot pop, a starburst of light
   spikes and a ball of fire puffs; domes gone; dust cut to a few sheets; meteors became dark rocks in a corona of
   plasma; the rift lost its flat glow disc and gained streaks spiralling in and a boiling rim. Starfall now reads as a
   burning rock coming down out of a rift into a fireball and a mushroom cloud; Meteor Rain as burning rocks falling
   out of a rift onto glowing craters.
3. With the calibrated palette everything reads in its own colours (the swatch renders VIOLET as `#7731F2`, GOLD
   `#FFB850`, ORANGE `#FF6A0E`). Comet Fist strikes the ground at the far end (an eruption the camera sees), rings
   that swept past the camera shrunk, the well's flat ground ripple faded and space-rings keep closing on it.
   Meteor Rain and the Gravity Well read well; Starfall's meteor reads as a burning rock coming down out of its rift.
   Still wrong: lights washed the sand floor white round every blast; under the violet dim Starfall's white-hot flash
   read as a lilac white-out for a third of a second.
4. Lights halved, every fireball's puffs start gold (only the core pops white), the dim lifts with the blast, dark
   billows round Starfall's fireball, the rift's release flash a starburst; Comet Fist lands a little right of the
   line (clear of the head from the camera over the right shoulder); the ride rock burns with flames licking off
   its rim and a bigger exhaust.
