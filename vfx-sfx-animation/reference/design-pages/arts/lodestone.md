# Lodestone: magnetism made visible and heavy

Owner: the Lodestone session of the Arts overhaul (2026-11-10). Module: `src/client/Arts/Lodestone.luau`. Brief:
`docs/ARTS_OVERHAUL.md`. Element earth, rare. Moves and frame data: `config/economy.json` `powers.lodestone` (fixed:
every hit lands on `hitAt` and its pulses). The old look (PowerFX2b `lodestone`, about L1697) was a handful of thin
blocky arcs, a few metal chips and DiamondPlate blocks that blinked for 0.3 s; only its gameplay timing is kept (the fist's
two strikes at 0.30 and 0.40, the pull's grab at 0.30, Iron Shell lasting its 3 s from the hit and dropping its plates at
the end, the storm's five pulses with the burst on the last, the leap's glide following the root).

## 1. Concept

**Lodestone is the Art of a force nobody can see, drawn so everyone can.** Its two halves are the field and the iron.
The field is a magnet's: smooth loops leaving a north pole in **red**, swinging wide and coming home into the south pole
in **blue**, in the real field's apple shape (a dipole's r = l sin^2 th with its ends pulled apart to the poles), field
rings that spin with a thin tail chasing their head, and small smooth arcs jumping between pieces of iron. The iron is
real: gunmetal chunks, curved armour plates, spikes and filings in Metal and DiamondPlate, torn out of the ground, riding
the field lines in, clamping together with sparks, orbiting, then flung off to clatter, bounce, lie there and sink.
Wherever iron strikes iron or the ground, hot orange sparks fly.

Every move breathes the same way: **attract, clamp, repel.** Iron and field close in (rings collapse inward, filings
stream toward the caster), lock (a clang, sparks at every seam), then the polarity flips and everything is thrown out
(field loops blossom, nails and shrapnel fly, rings race out).

What makes it unlike every other Art:

| Other Art | What it is | How Lodestone differs |
| --- | --- | --- |
| Meteor (earth) | violet rifts, flaming space rock falling, a black hole, craters glowing white-hot | nothing burns and nothing falls from the sky: cold gunmetal and Metal plates pulled sideways along curved field lines; red and blue, never violet or fire; it leaves iron nails and filings, not craters |
| Lightning (air) | jagged white-yellow bolts, violet halos, scorch | Lodestone's lines are smooth curves in two pole colours, held for a second or more and bending, never jagged, never a flash-bolt |
| Sound (air) | concentric glass fronts, lenses, rippling ground | Lodestone's rings are field rings with a head and a tail that spin, and loops in the magnet's shape; it moves solid iron, not air |
| Sand, Stone | rock and sand thrown up | Lodestone's solids are worked metal (plates, spikes, filings) that obey the field (orbit, cling, stream) before gravity |
| every Art | one colour family | Lodestone is always two: red north and blue south, in the same shape |

### Palette (hex: how it should look)

Neon renders through a steep curve (the Meteor owner measured it: an input channel under about 45 renders 0, 90
renders 100, 120 renders 212, 160 and up 255), so the module sets each Neon colour at the value that renders the look.

| Name | Look | Neon value | Used for |
| --- | --- | --- | --- |
| RED | `#FF2A36` | `RGB(175,64,69)` | the north pole: north halves of loops, red field rings and lines |
| RED_HOT | `#FF8C94` | `RGB(175,101,103)` | a red line's hot heart, arcs, the fist's magnet core |
| CRIMSON | `#C0101E` | `RGB(115,52,59)` | red cooling (the flash's lobes) |
| BLUE | `#2A6EFF` | `RGB(64,93,175)` | the south pole: south halves, blue rings and lines |
| BLUE_HOT | `#9CC4FF` | `RGB(105,116,175)` | a blue line's hot heart, arcs, the palm's core |
| COBALT | `#1A3FC0` | `RGB(57,73,115)` | blue cooling |
| SPARK | `#FFA032` | `RGB(175,106,68)` | sparks, red-hot iron where a nail went in |
| SPARK_HOT | `#FFE6B0` | `RGB(175,137,110)` | white-hot sparks, the flash cooling |
| EMBER | `#D2461E` | `RGB(120,77,59)` | cooling sparks and hot iron |
| WHITE | `#FFFFFF` | white | the flash's first frames only |
| IRON | `#3E434C` | (Metal) | gunmetal: chunks, plates, nails |
| DARK | `#22252B` | (Metal) | filings, deep iron |
| STEEL | `#747C88` | (DiamondPlate) | plate faces catching the light |
| SCORCH | `#1A1B1F` | (decal) | ground scored by the hooks and blasted by the burst |
| LODE | `#2E3138` | (Slate) | lodestone itself: the dark magnetite boulder the pull drags in |
| SHOCK | `#A9B9DA` | (Glass) | the storm's shock dome |
| DIM | `#8C9BC0` | (ColorCorrection) | the world under the storm's charge: gunmetal blue (strength 0.6) |
| RAW_RED / RAW_BLUE / RAW_STEEL | `#FF2A36` / `#2A6EFF` / `#8FA6D6` | (Highlight, tint) | the body's charge, the punch tint |

### Materials

- **Neon tubes for the field.** Every field line, loop and field ring is the water kit's bendable tube (`wtube`: one
  smooth mesh with a bone at every ring, thin at one end) in Neon, its bones laid along the curve every frame. One part
  per line, smooth at any length, its thickness the same at any size (the kit's tori and arches thicken as they grow:
  a torus past a radius of about 7 reads as a donut). Loops are two tubes, each thin at its pole and full where they meet
  at the loop's widest point, so a loop runs red out of the north pole into blue at the south. The module keeps its
  own tube pool and budget (44 x quality; other Arts' water keeps WaterFX's); with no tube free a line is drawn as
  static Neon segments. (RopeFX bends the same tube in Fabric for the Deckhand's lash.)
- **The Art kit's arch (`ak_arc`) for small arcs**: smooth half-loops jumping between plates, nails, filings and the
  ground (0.07 to 0.14 s each, many a second). **Neon balls** only for flashes, the magnet cores in fists and palms,
  and the red-hot glow where a nail went in.
- **Metal and DiamondPlate for the iron**: `ak_plate` (curved armour plates), `ak_spike` (nails and gauntlet spikes),
  `ak_crust` (flat DiamondPlate plates in the storm), the main kit's `fx_shard`, `slab_a` and rocks for chunks and
  filings, `block` slivers for filings lying in the field's lines on the ground. Rock torn out of the ground is the
  ground's own stone (an earthy slate under sand).
- **Rings on the ground** are crisp: rings racing out are the main kit's thin flat ring (`ring_thin`) lying face up in
  Neon (the soft ring decal read as paint on the floor at skill sizes; a torus that wide lying down reads as a white
  plate), and rings closing in on the caster or held under the feet are **pole rings**: field rings (tubes) lying just
  over the ground, spinning as they close. The **scorch decal** marks furrows and the burst's blast; **ring_thin**
  turned face-on to this client's camera (it is one-sided) stands across lines; **Glass** only for the storm's shock
  dome (kept inside the camera's distance: a glass shell round the camera washes the whole view); **soft dust
  sheets** only low over the ground where iron tears out of it or a blast lands.

### Shape language

- **The magnet's loop**: the signature. Loops round an axis make a **flower** (seen down the axis, petals all round
  it): the fist's blow blossoms 18 studs across round its line, the shell's loops run from head to feet round the
  armour, the storm's six loops arch over the caster's head 26 studs wide.
- **Field rings with a head and a tail**: a full head leading the way the ring spins, a thin tail chasing it, so the
  spin reads at a glance (the storm's funnel, the leap's maglev pad).
- **Lashes**: tubes that whip out thin-tipped and curl into hooks (the pull).
- **Iron**: curved plates, spikes, shards and filings; nails that stick in the ground point first and glow where they
  went in; filings combed into the field's lines on the ground (spiral under the storm's pull, straight out after the
  burst, radial round every impact).
- **Nothing jagged, flowing like liquid, or burning**: no bolts, no flames, no water.

### Motion signature

- **Attract, clamp, repel**: everything closes in first (rings collapse, filings stream in along curves, plates fly
  in), clangs together on the beat, then is thrown out (loops blossom, rings race out, shrapnel flies).
- **Riding the field**: iron never flies straight while the field holds it: it rides curves into its target, faster as
  it closes (a magnet's pull grows near), or orbits faster and faster.
- **Then gravity**: once the field lets go, iron falls, strikes the ground with sparks, clatters twice, lies there and
  sinks; nails stick.
- **The hum**: live field lines shiver very slightly under load.

## 2. The moves

Times are seconds from the cast; sizes in studs (r = radius, L = how far a loop swings out from its axis). Skills hit
at 0.30 (clip frame 18), the ultimate at 1.00 (frame 60) with its burst at 1.80 (frame 108). The camera sits about 12
behind and 4 up (the review's game view: 10.5 behind, 4 up, 3 right), so big pieces go off the line: the fist blasts
out to the right side, the pull's lashes bow out to both sides and up, rings stand face-on to the camera, the storm
fills the screen round the caster.

### Z: Lodestone Fist (melee, range 10, width 7, two hits at 0.30 and 0.40, heavy)

Clip `Lodestone_Z_LodestoneFist`: the right fist raised high over the shoulder, then hammered down in a big arc out to the right side
into a wide horse stance; at the hit the fist is 2 right of the head at shoulder height.

- **Anticipation 0.00-0.30:** the body charges red. The ground magnetises: a red pole ring closes in on the feet (r 8
  to 2.2, spinning) with a blue one behind it (10 to 2.8, the other way), and filings stand up in ten lines round the caster (r 2.5 to 7.5)
  leaning in toward the feet. Iron chips (0.35 to 0.7) tear out of the ground 3.5 to 7 out (from the right and behind,
  where the camera sees them pass) and ride curves up into the raised fist, one every 0.022 s; four field lines (0.42
  thick, red and blue in turn) race up from the ground into the fist. The magnet's heart glows in the fist (a red core
  0.6 to 1.5 in a faint red glow 1.2 to 2.6) with its south pole blue at the wrist (1 to 2.2). **The gauntlet assembles:**
  six curved armour plates (1.5 x 1.8, Metal and DiamondPlate in turn) and a knuckle plate (1.75 x 1.55) fly in off the
  ground from 3 to 5.5 out and clamp onto the fist one after another from 0.12 to 0.27, each with a clack of sparks: an
  iron fist about 2.5 across. From 0.12 two small loops spin round the fist (L 1.1 to 2.5). At 0.23 the spikes shoot out
  of it: five out of the knuckles (2.3 long, splayed round the punch) and three out of the back (1.7): about 5.5 studs
  of spiked iron over the shoulder.
- **Release 0.30 (hit 1):** `ArtKit.punch` heavy, red. A flash at the fist (3.8: a white-hot pop between a red and a blue
  lobe). A red ring (0.8 to 7.5) and a blue one (0.8 to 10) stand face-on to the camera. **The field blossoms:** six
  loops round the line of the blow (red ahead, blue behind) swing out to L 9 in 0.18 s (a flower 18 across, 0.78 thick
  thinning to 0.38), turn slowly and clear by 0.62. **Shrapnel:** seven iron nails (2.4 to 3.2 long, 0.5 thick) fired
  out along the blow (forward and right, 68 to 92 studs/s) stick point first in the ground 9 to 13 ahead and glow
  white-hot cooling to ember where they went in; sixteen iron shards clatter out after them; thirty sparks spray off the fist; a red light.
- **Impact 0.33:** where the blow lands on the ground 8 ahead: a red ring (1 to 11) and a blue one (1 to 14) race out,
  ten rocks of the ground jump, filings jump into nine lines round it (r 1.5 to 7), a little dust, three small loops
  flower up off the ground (L 2 to 5.5); a red and a blue pole ring stay turning round the spot (r 3 to 5.5 and 4 to 7)
  until about 1.8, the ground left magnetised.
- **Hit 2 0.40:** the field snaps back blue: `ArtKit.punch` skill, blue; a flash (3.2), a blue ring (0.6 to 7) and a red
  one (0.6 to 5); five more nails fired, swung further right; sixteen sparks.
- **Aftermath 0.30-2.6:** sparks drip off the gauntlet until 0.62, when it comes apart: the plates and spikes are
  flung off the fist, strike the ground with sparks, clatter, lie about 1.2 s and sink. Smooth arcs (0.5 thick) jump between the
  nails every 0.06 s until 2.1 while they glow and cool; the nails sink at 1.6 to 2.4; the filings fade by 2.6.

### X: Magnet Pull (cone 32, angle 24, one hit at 0.30, pull 22, stun 0.6)

Clip `Lodestone_X_MagnetPull`: reach out right and grab on 0.30 (the hand 2.1 right of the head), held to 0.48, then the whole
body hauls the fist back to the right shoulder by 0.65.

- **Anticipation 0.00-0.30:** the body charges blue. A blue magnet core swells in the right palm (0.5 to 1.7 in a glow
  1.2 to 4.2) with two small loops spinning round it (L 1.2 to 3) and sparks crackling off it. The field reaches down
  the cone: two blue field lines race along the ground out to its far corners (0.05 to 0.33), blue rings light the
  ground at 8, 16, 24 and 32 studs (growing with the cone, 0.04 s apart), and filings stand up in five lanes along
  it, pointing back at the caster.
- **Release 0.30 (the lashes):** five field lines whip out of the palm down the cone (red and blue in turn), thin at the
  palm and 0.9 thick at the hook (the palm is right in front of the camera, the hook 32 studs off: full-width at the
  palm they read as fat rods), bowed widest close to the caster (the outer ones swing 5.5 out to the sides, the middle
  one arches 6.5 up) and converging on the far end like a tractor beam, their tips racing
  out in 0.12 s, where each curls into a hook. A blue ring (0.6 to 5) stands at the palm; sparks shoot down the line.
- **The bite 0.42:** `ArtKit.punch` skill, blue. At each hook a small flash and sparks; at the far end a flash (5.5), a red
  ring (1 to 10) and a blue one (1 to 14) standing face-on, ground rings (1 to 10 red, 1 to 13 blue), three loops
  pointing back at the caster (L 1 to 8.5: a flower 17 across facing the camera), rocks and dust, and a column of
  four field rings spinning up out of the ground at the hook point (r 3.2 to 2.1, 0.4 to 8 up: the grab marked from
  40 studs off). **The hooks tear a lodestone boulder out of the ground** (5.2 x 2.8 x 4.4, dark magnetite in
  Slate: it reads against sand and grass, and it is the Art's namesake; three iron plates clamped on it) and hold it. Sixteen pieces of iron and rock (0.8 to 1.6) tear up there, hang a
  beat and stream back along the lashes into the palm (half drop at the caster's feet, half vanish into the fist with
  sparks).
- **The pull, made visible 0.32-0.50:** rings race in down the cone from the far end (one every 0.035 s, r 7.5 closing
  to 1.2, red and blue in turn) and close on the palm; they stop for the haul so the boulder coming in is seen.
- **The haul 0.48-0.65:** the hooks drag back over the ground to about 10 studs out (the lines pulling straighter as
  they shorten), dragging the boulder with them toward the caster (it grows on screen as it comes, sparks and dust
  grinding off its back), scoring five furrows (scorch marks 1.8 x 3.4 laid every 0.03 s).
- **The catch 0.65:** `ArtKit.punch` heavy, blue. A flash at the fist (3.6), a blue ring (0.6 to 6) and a red one, a
  blue ground ring (1 to 8), eighteen sparks; the boulder smashes where it stopped (twelve rocks, six iron shards, its
  clamps flung off, a flash, a red ground ring, dust); the lashes snap back into the palm and are gone by 0.75.
- **Aftermath 0.65-2.6:** the furrows stay, lined with filings pointing back at the caster; smooth arcs crawl along
  them every 0.12 s until 2.0; the iron that dropped at the feet lies and sinks; sparks drip off the palm until 1.15.

### C: Iron Shell (self, damage cut 40% for 3 s from the hit)

Clip `Lodestone_C_IronShell`: drops into a very deep horse stance and flexes both arms out wide (0.30 to 0.48).

- **Anticipation 0.00-0.30:** the body charges steel blue. A red pole ring closes in from r 12 and a blue one from 10, spinning opposite ways.
  **The plates rip up out of the ground all round** (8 to 11.5 out, each from the side of the body it will cover), each
  with a spray of stone and dust, rise to hang 2 to 4.5 up, then fly in along curves, speeding up, a field line (0.36,
  red and blue in turn) holding every other one to the body as it comes.
- **The lock 0.30:** the plates clamp on in a cascade over the last frames: `ArtKit.punch` heavy; sparks at every seam;
  a flash at the chest (3); a blue ring (2 to 15) and a red one (2 to 11) race over the ground; a blue field ring round the
  hips (2 to 7) and a red one round the chest (2 to 6), spinning out; 26 sparks; dust thrown out all round; a blue light. **The
  armour** (22 pieces riding the body parts, so it moves with the stance): a breastplate ring of seven curved plates
  round the chest, a flared skirt of seven round the hips, a pauldron over each shoulder with a spike on it, a collar of
  four plates leaning in round the neck; DiamondPlate and gunmetal in turn.
- **Hold 0.30-3.30:** four field loops run from the north pole over the head round to the south pole under the feet (L
  4.4, 0.36 thick, breathing), turning slowly round the armour; glowing seams between the breastplates (red and blue); smooth arcs
  jump between neighbouring plates every 0.09 s and sparks crackle at the seams; fourteen filings orbit the body (r 2.3 to
  3.2); a red and a blue pole ring turn slowly on the ground under the feet, following them.
- **The drop 3.30:** the loops snap in to nothing; a flash (2.6); a blue ground ring (1 to 9); every plate drops off,
  strikes the ground with sparks, bounces, lies about 1.3 s and sinks; the filings fly off; dust; `ArtKit.punch` light.

### V: Magnetic Storm (area r 20 round the caster, rooted, five hits at 1.0, 1.2, 1.4, 1.6, 1.8; the last bursts out; heavy, ultimate)

Clip `Lodestone_V_MagneticStorm`: drops into a tight coil by 0.45 and holds it straining through the pull, then bursts with both arms
flung wide on the last pulse (1.80).

- **Charge 0.00-1.00:** the world dims gunmetal blue (strength 0.6, until the burst) and the body fills red, harder
  and harder until the burst. The ground magnetises out to the rim: a red ring settles on the rim (r 20) and stays, a blue
  one on r 13; filings are combed into fourteen spiral lines from r 2.5 to 20 (five slivers each). **Every loose piece of iron and rock in
  the radius is torn up** (about 86 at full detail: iron shards, rocks of the ground, curved plates, DiamondPlate
  plates, slabs, big boulders 1.9 to 2.6, and nails), each popping out of the ground with a puff of dust and
  joining the orbit. **The vortex:** they orbit counter-clockwise, faster and faster (the turn rate climbs from 0.9 to
  2.6 rad/s by the hit and 6.2 by the burst, inner pieces faster), tightening into a funnel (radius 4.5 to 9.5, the
  higher ones wider, up to about 9 high; pieces passing the camera's side tuck in, so nothing big crosses the lens),
  tumbling faster as they go. Most of it is iron (shards, plates, slabs, a fifth of them nails); a quarter is rock. **The field:** six huge loops (L 3.5 to 10 by the hit, centre 4.4 up: 20 across
  and about 12 high, 0.3 thick growing to 0.56 on the pulses) turn with the vortex, every other one the other way up so the arches over the
  head run red, blue, red, blue; a loop swinging round toward the camera tucks in (it would pass the lens); four field
  rings ride the funnel at 1, 3.3, 5.7 and 8 up (r 9.5, 8, 6.5, 5; red and blue in turn), spinning with it. **The air crackles:** smooth arcs jump between orbiting pieces and down to the ground every
  0.045 s; pieces grind and spark every 0.06 s. Pre-flashes at 0.66, 0.78, 0.88: sparks off the coiled body and a ring
  snapping in on the ground.
- **The pull 1.00-1.80 (pulses 1.0, 1.2, 1.4, 1.6):** each pulse jolts the vortex faster and tighter: a ring collapses
  in over the ground (r 21 to 2.5, red and blue in turn), a ring closes round the chest (12 to 1.5), the field loops
  and rings flinch inward and swell, sparks fly off the orbit inward. `ArtKit.punch` heavy on the first, skill after;
  a flash at the chest (4) on the first.
- **The strain 1.62-1.80:** a white-hot heart swells in the coiled body (0.6 to 2.6 in a red glow to 5) as the vortex
  crushes in (its radius 0.55 of where it began).
- **THE BURST 1.80 (hit 5):** `ArtKit.punch` ultimate (impact frames with the fighters' silhouettes), red. The orbit lets
  go: **every piece flies out the way it was going and outward** (52 to 84 studs/s, a ring of iron shrapnel), strikes
  the ground with sparks, clatters, lies 1.8 to 2.8 s and sinks; the nails among them stick in the ground all round
  and glow red-hot. A flash at the chest (9) and a big red light; the funnel's rings collapse into the caster (0.08 s); **a
  shock dome** of tinted glass blows out (to 18 across in 0.26 s, faint, clearing before it reaches the camera); rings race out over the ground (white to 28, red to
  35, blue to 42) and stand face-on round the caster (red 2 to 8.5, blue 2 to 11.5); the six loops snap wide (to L 28)
  and clear; eight field lines
  lash out along the ground to the rim (0.8 thick, bowed 3 to 6 up); iron shards and sixty sparks thrown out in six
  directions; rocks of the ground; a scorch mark (r 9) and the filings flung into sixteen straight lines out from the
  caster (r 3 to 23, six slivers each); a dust wave out to 26.
- **Aftermath 1.8-6.0:** the shrapnel lies scattered and sinks by about 4.6; smooth arcs (0.5 thick) jump between the nails stuck in
  the ground every 0.05 s until about 4.9 while they glow and cool; the red rim ring fades out over 3.4 s; two pole rings turn slowly round the blast (red r 9 to 11, blue 13 to 15.5) and fade by about 5.3; the straight
  filings stay to 6.2; dust hangs round the edge; the dim lifts.

### F: Polarity Leap (mobility: jump 36, glide 2.5 s)

Clip `Lodestone_F_PolarityLeap`: a tight crouch, uncoils on 0.30, arms flung out into a wide T.

- **Anticipation 0.00-0.30:** the body charges red. **The launch pad:** an iron disc (DiamondPlate, 5.4 across) pushes up
  out of the ground under the feet, its rim glowing red; three pole rings close round the legs like a coil charging (r 4
  to 1.7, red, blue, red, spinning opposite ways); filings bristle round the pad in twelve lines; smooth arcs snap between
  the feet and the rim every 0.05 s with sparks.
- **The launch 0.30:** `ArtKit.punch` skill, red. The pad repels: the disc is slammed down into the ground and the caster
  is fired up: a flash at the feet (2.6); rings race out over the ground (red 1 to 12, blue 1 to 15); four loops flower
  up off the pad (L 1.5 to 6); **the repulsion beam**: six field rings fired straight up off the pad one after
  another, spinning (r 2.3 to 3.8, rising 14 to 26 studs in 0.42 s); iron filings and rocks blasted out low in four directions with sparks and dust. **The
  coilgun:** rings left hanging under the rising caster every 0.03 s for 0.27 s (r 1.6 to 3.4, red and blue in turn), and
  two field lines twisting round the launch column from the pad up to the feet.
- **Glide 0.30-3.25:** a maglev pad under the feet: two field rings (a red one r 2.4 over a blue one r 1.7, spinning
  opposite ways); a field line holding it off the ground below (bowed, red cooling to blue), and a ring pulsing on the
  ground where it pushes (every 0.22 s); sparks dripping off the pad; a ring left behind every 0.2 s.
- **Landing:** a red ring (1 to 7) and a blue one (1 to 9) on the ground, sparks, a few filings thrown up, dust,
  `ArtKit.punch` light; the pad is gone.

### M1 chain (Earth_M1_1 to 4: left jab, right cross, right hammer, both palms and a stamp; hits 0.167, 0.167, 0.167, 0.233)

Each fist is a pole: the left blue (south), the right red (north). From 0.02 the striking fist glows in its colour (a
core 0.5 to 1.25 in a glow to 2), three small iron plates clamp round it (an iron knuckle, flung off on contact) and a field line trails it along its whole swing (1.0 thick at the fist, thin at its
tail 0.18 s behind; once the swing is over the tail catches the head up). **Contact**, 2.4 studs out ahead of the fist
and swung 2.5 out to the side it came from on the jab and the cross (from behind, a burst at the fist hides behind
the head): a flash (2.6), a ring standing face-on
(0.5 to 3.6) in the fist's colour, two small loops blossoming round the line of the blow (L to 3.6), five iron shards
and ten sparks along it; `ArtKit.punch` light. The hammer (hit 3) also strikes the ground ahead: a ring (1 to
6.5), filings in six lines, a few rocks. **The finisher** (both palms and the stamp) is bigger (x1.5): a white flash, a
red and a blue ring, four loops, ten shards and eighteen sparks, the ground rings red (1 to 9) and blue (1 to 11), dust,
filings in eight lines, and three nails fired into the ground ahead that lie there a second; `ArtKit.punch` skill.

### On a fighter Lodestone hits (`hit`, every kind of move)

The body is magnetised: a flash at the strike (light 2.2, heavy 3.4, finisher 3.8, ultimate 5.2) between red and blue
lobes; sparks (8 to 22) toward the viewer; one to three rings (red and blue, r 1.3 to 3.2) spinning opposite ways round
the body; iron filings (3 to 10) snapping onto the torso from all round, clinging 0.45 to 1.2 s, then dropping off;
heavy and up, field loops wrapping the body head to foot (L to 3.8; two, three on an ultimate); an ultimate also rings the ground
and lays filings round the feet. A body hit again within 0.3 s (the storm's pulses, the fist's second strike) only gets
a smaller flash and a few sparks.

## 3. BEATS (for the sound lead)

Lodestone's voice: **metal and the field.** Iron clangs, clacks, scrapes, grinds and rattles; plates snap shut; nails
thunk into the ground; shrapnel whizzes; and under it all the field's own sound: a magnetic hum (a deep electric drone,
a transformer's buzz) that climbs in pitch as it charges, short electric snaps and crackles for the arcs (dry and
close, never thunder), a whine for the coil. Drama comes from one deep boom under the heavy clangs and the burst.

```json
{"move":"lodestone_fist","beats":[
 {"at":0.0,"event":"charge","strength":2,"note":"the field wakes: a low magnetic hum rising in pitch, metal filings skittering over stone toward the caster"},
 {"at":0.12,"event":"charge","strength":2,"note":"the gauntlet clamps on: seven quick heavy armour-plate clacks 0.022 s apart, each its own pitch, rising"},
 {"at":0.23,"event":"charge","strength":2,"note":"the spikes shoot out: a sharp metallic shing, blades sliding out of a sheath"},
 {"at":"Hit","event":"release","strength":3,"note":"THE hammer blow (0.30): a huge anvil strike with a whip-crack of repelled air, peak on the frame, one deep metal boom under it"},
 {"at":0.31,"event":"impact","strength":2,"note":"shrapnel: iron fragments whizzing out and nails thunking into the ground ahead, a shower of grit"},
 {"at":0.4,"event":"pulse","strength":2,"note":"the second strike: a brighter, higher clang with a short electric snap (the field snapping back)"},
 {"at":0.62,"event":"impact","strength":1,"note":"the gauntlet falls apart: iron plates dropping and clattering on the ground"},
 {"at":0.7,"event":"aftermath","strength":1,"seconds":1.8,"note":"nails ticking as they cool, small dry electric crackles hopping between them, the hum fading out"}]}
```

```json
{"move":"magnet_pull","beats":[
 {"at":0.0,"event":"charge","strength":2,"note":"a rising electric whine in the palm with a few dry crackles"},
 {"at":"Hit","event":"release","strength":3,"note":"the lashes (0.30): steel cables cracking out like whips with a magnetic zap, peak on the frame"},
 {"at":0.42,"event":"impact","strength":2,"note":"the hooks bite 32 studs out: a distant metal clank and rock ripping out of the ground"},
 {"at":0.48,"event":"loop-start","note":"the haul until 0.65: a heavy grinding scrape of metal dragged over stone, chains rattling, sparks hissing"},
 {"at":0.65,"event":"loop-end","note":"the grinding stops dead"},
 {"at":0.65,"event":"impact","strength":3,"note":"the catch at the fist: a heavy iron clang and a deep thump"},
 {"at":0.7,"event":"aftermath","strength":1,"seconds":1.5,"note":"crackles crawling along the furrows, pebbles and iron settling at the feet"}]}
```

```json
{"move":"iron_shell","beats":[
 {"at":0.0,"event":"charge","strength":2,"note":"plates tearing up out of the ground all round: rock cracking, metal scraping, a magnetic hum rising fast"},
 {"at":0.12,"event":"charge","strength":2,"note":"the plates fly in: a rush of heavy metal whooshing inward"},
 {"at":"Hit","event":"release","strength":3,"note":"THE lock (0.30): a cascade of armour plates slamming shut into one huge metallic CLANG, a deep impact under it"},
 {"at":0.3,"event":"loop-start","note":"the shell's bed until 3.30: a steady low electric hum, metal creaking, small dry crackles at the seams"},
 {"at":3.3,"event":"loop-end","note":"the hum drops away in a falling zap"},
 {"at":3.3,"event":"impact","strength":2,"note":"the plates drop: a shower of heavy iron clanging and bouncing on the ground"},
 {"at":3.4,"event":"aftermath","strength":1,"seconds":1.4,"note":"plates rattling to rest, a last scrape as they sink"}]}
```

```json
{"move":"magnetic_storm","beats":[
 {"at":0.0,"event":"charge","strength":3,"note":"the storm gathers: a deep transformer drone rising in pitch, rock cracking as the pieces tear up, metal whirring past louder and faster"},
 {"at":0.66,"event":"charge","strength":2,"note":"pre-flash: a crackling snap and a spark burst"},
 {"at":0.78,"event":"charge","strength":2,"note":"pre-flash: a louder snap"},
 {"at":0.88,"event":"charge","strength":2,"note":"pre-flash: the loudest snap, the drone at its peak"},
 {"at":"Hit","event":"release","strength":3,"note":"the pull ignites (1.00): a heavy electric thoom, the drone jumps up, one deep boom"},
 {"at":1.0,"event":"loop-start","note":"the vortex until 1.80: a howling whir of iron and rock spinning faster and faster, grinding, scraping, continuous crackle"},
 {"at":1.2,"event":"pulse","strength":2,"note":"a heavy metallic thump with a rising whine"},
 {"at":1.4,"event":"pulse","strength":2,"note":"the thump again, the whine higher"},
 {"at":1.6,"event":"pulse","strength":2,"note":"the thump again, highest, straining"},
 {"at":1.8,"event":"loop-end","note":"the whir cuts dead"},
 {"at":1.8,"event":"release","strength":3,"note":"THE BURST: a colossal iron explosion, the deepest boom, shrapnel screaming outward, a shockwave whoosh"},
 {"at":1.9,"event":"aftermath","strength":2,"seconds":4,"note":"iron raining down and clanging all round for seconds, nails ringing, dry crackles, a long metallic ringing tail fading"}]}
```

```json
{"move":"polarity_leap","beats":[
 {"at":0.0,"event":"charge","strength":2,"note":"a coil charging under the feet: an electric whine climbing fast, a metal plate grinding up out of the ground"},
 {"at":"Hit","event":"release","strength":2,"note":"the repulsion launch (0.30): a heavy magnetic thump-whoosh like a railgun shot, filings spraying"},
 {"at":0.3,"event":"loop-start","note":"the glide bed until the landing (about 3.2 s): a soft steady maglev hum with faint crackles"},
 {"at":3.2,"event":"land","strength":1,"note":"a light metallic clang and a crackle"}]}
```

```json
{"move":"m1","beats":[
 {"at":0.02,"event":"charge","strength":1,"note":"the fist magnetises: a quick electric zing"},
 {"at":"Hit","event":"release","strength":1,"note":"hits 1-3 (0.167): a metallic whoosh into a sharp iron clank with a spark sizzle, each its own pitch (left jab high, right cross mid, hammer low with a ground thud)"},
 {"at":"Hit","event":"release","strength":2,"note":"the finisher (0.233): a double clang of both palms and a stomp, one deeper boom, nails thunking into the ground"},
 {"at":0.6,"event":"aftermath","strength":1,"seconds":0.8,"note":"iron chips tinkling down, a fading crackle"}]}
```

```json
{"move":"hit","beats":[
 {"at":0.0,"event":"impact","strength":2,"note":"an iron clang on the body with a short electric snap; filings clicking onto it, then tinkling off (heavier tiers add a deep thump)"}]}
```

## 4. CAPTURES

Sheets land in `art/vfx/out/review/` (game camera, sand floor; frames are the clip's 60 fps frames). Each is the
latest round of that move (the tag is the round).

| Move | Sheet | Frames |
| --- | --- | --- |
| Z Lodestone Fist | `lodestone_z_r3_game.png` | 0, 6, 12, 16, 18 (hit), 20, 24 (hit 2), 30, 40, 60, 100, 150 |
| X Magnet Pull | `lodestone_x_r5_game.png` | 0, 10, 16, 18 (hit), 22, 26, 30, 36, 39 (catch), 44, 70, 120 |
| C Iron Shell | `lodestone_c_r3_game.png` | 0, 6, 12, 16, 18 (lock), 21, 30, 90, 196, 201 (drop), 212, 260 |
| V Magnetic Storm | `lodestone_v_r3_game.png` | 0, 24, 44, 56, 60 (hit), 66, 78, 90, 100, 106, 108 (burst), 111, 116, 130, 170, 250, 330 |
| F Polarity Leap | `lodestone_f_r4_game.png` | 0, 8, 14, 18 (launch), 20, 24, 32, 60, 120, 190 |
| M1 1 (left jab) | `lodestone_m1_1_r4_game.png` | 0, 4, 8, 10 (hit), 13, 18, 30 |
| M1 4 (finisher) | `lodestone_m1_4_r4_game.png` | 0, 6, 11, 14 (hit), 17, 24, 40 |
| hit() on a stand-in | `lodestone_hit_heavy_r4_game.png`, `lodestone_hit_ultimate_r4_game.png` | 0.03, 0.1, 0.2, 0.4, 0.7, 1.1 s |

The review runs only the cast (no sounds, hits, flights or server effects) on an anchored character, so Polarity
Leap's rise, glide and landing, and hits on real victims, are only seen in play.

### What the rounds changed

1. First build: the field loops (bent Neon tubes in the magnet's shape) read at once as Lodestone's own, and Iron
   Shell's plates flying in along field lines read well. Wrong: the soft ring decal read as paint on the floor; the
   storm's loops and rings were thick, all red on top (every north half up) and grew past the camera, debris orbited
   through the lens and the glass dome swallowed the camera (a milky screen); the pull's lashes were fat rods
   foreshortened into a fan at the palm; the coil's tori read as donuts; M1 bursts hid behind the head.
2. Ground rings crisp (the main kit's thin ring lying face up) and closing rings as spinning field rings; the storm's
   loops alternate polarity (red, blue, red, blue over the head), thinner, and tuck in as they swing toward the camera,
   the funnel smaller, debris tucking in on the camera's side, the dome small; the pull's hooks drag along the ground
   (furrows); the coil and the lock's rings as field rings; M1 bursts pushed out ahead.
3. A reviewer pass found that held and resting iron snapped back to where it spawned every frame (FX steps meshes
   before the ticker: every state now writes its CFrame), so the fist's nails had hung at the fist; fixed with the
   storm's late-cast and no-caster cases. The pull's lashes thin at the palm and full at the hook; the storm's rings
   collapse into the caster at the burst; the leap fires field rings up the column; M1 bursts swung to the side.
4. The pull: a column of field rings at the hook point, bigger debris, denser rings rushing in; the M1 fist gets an
   iron knuckle; the leap's disc now stands under the feet and slams down.
5. The pull drags a dark lodestone boulder back to the caster on its hooks and smashes it on the catch (from behind,
   a cone 32 studs ahead converges to a spot: the boulder is the one big shape that comes at the camera); the rings
   rushing in stop for the haul (they hid the boulder).

### Notes for the lead

- No shared file changed. The module bends the water kit's `wtube` in Neon with its own pool (`takeTube`, 44 x quality
  live, 24 pooled), as RopeFX does in Fabric; it needs `EB_WaterReady` (with no tube free it falls back to static Neon
  segments). Iron pieces are driven by one shared ticker (`spawnJunk`, 150 x quality live, garnish refused past 60%).
- Late casts (other players see a cast their ping late, and `ArtKit.cue` drops what is more than 0.05 s overdue):
  the long pieces join part-way instead (the storm's clock, rim, vortex, loops and rings; the shell's plates, which
  are simply on the body when joined past the lock; the fist's gauntlet, likewise on the fist).
- Iron Shell watches nothing on the server (the damage cut is a server timer): it lasts `spec.seconds` from the hit and
  drops its plates at the end, like the old look.
