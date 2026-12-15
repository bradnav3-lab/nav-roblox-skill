# Sound: sound made visible

Owner: the Sound session of the Arts overhaul (2026-11-09). Module: `src/client/Arts/Sound.luau`. Brief:
`docs/ARTS_OVERHAUL.md`. Element air, rare. Moves and frame data: `config/economy.json` `powers.sound` (fixed: every
hit lands on `hitAt + delay` and its pulses). The old look (PowerFX2b `sound`, about L2156) was faint glass bands and
hairline Neon rings that blinked for 0.3 s; the thin rings were one-sided and most of them faced away from the camera
behind, so from the game camera Sound was nearly invisible.

## 1. Concept

**Sound is the one Art that keeps time.** It is a shockwave or a speaker cone in slow motion: everything it draws is
**round, concentric and rhythmic**. Pressure fronts race out in trains a wavelength apart, lenses of glass bend the
world, the ground itself swells in rings like water when a stone drops in it, pebbles hop off the ground on every beat
like sand on a drum skin, and every big sound **echoes**: it comes back two or three times, weaker and slower, then
rings down. Charges are drum rolls (beats closer and closer together), releases are claps and booms, aftermaths are
ringing.

What makes it unlike every other Art:

| Other Art | What it is | How Sound differs |
| --- | --- | --- |
| Lightning (air) | jagged yellow bolts in violet halos, re-striking, scars | nothing jagged: Sound is circles; white, magenta and violet, never yellow; it leaves ripples, not scars |
| Cloud, Tempest | soft clouds, storm water, rain | nothing soft or wet: hard-edged Neon rings and clear glass; dust only where the ground is struck |
| Meteor | violet rifts, falling rocks, gravity lensing | Sound's glass is pressure, not gravity: it blows *outward* in beats; nothing falls from the sky |
| Bubble | iridescent glass balls that pop into drops | Sound's glass is lenses and domes with Neon contour rings, never loose bubbles; nothing is liquid |
| every Art | one release | Sound's moves repeat: trains of fronts, pulses on every hit, echoes after |

### Palette (hex: how it should look)

Neon renders about twice as bright as its Color (the Meteor owner measured the curve), so the module sets each Neon
colour at the value that renders the look below (given in its comment in the module).

| Name | Look | Neon value | Used for |
| --- | --- | --- | --- |
| WHITE | `#FFFFFF` | white | flash cores and every front's edge for its first frames |
| PEARL | `#F4EAFF` | `RGB(151,141,175)` | edges once their white frames are over, wake rings, contour rings |
| LILAC | `#C9A8FF` | `RGB(117,107,175)` | cooling edges, rings closing in (the inhale), echoes |
| VIOLET | `#8F45FF` | `RGB(99,78,175)` | ripple glow under travelling fronts, cooled flashes |
| MAGENTA | `#FF38D2` | `RGB(175,73,120)` | the ring trailing just inside every edge, the mine's heart, the danger circles, glowing cracks |
| HOT | `#FF8AE6` | `RGB(175,97,137)` | flash cores cooling, the big crack's first glow |
| DEEP | `#4E1FA8` | `RGB(81,61,107)` | the faint outer glow, cooled cracks, echoes fading |
| LENS | `#D6C2FF` | (Glass) | tinted glass: lenses, pressure spheres, domes, glass bands |
| VAPOUR | `#F7F3FF` | (Glass, sheets) | the Sonic Dash's vapour cone and wisps |
| GROOVE | `#24172F` | (SmoothPlastic) | the ground cracked by the resonance |
| FLOOD | `#F2E4FF` | (light) | the pale light a boom throws on the ground |
| DIM | `#C29AFF` | (ColorCorrection) | the world's tint under the ultimate's charge (strength 0.6) |
| CHARGE | `#D97CFF` | (Highlight) | the body's charge glow |
| TINT | `#FFA6F0` | (ColorCorrection) | the screen's tint on a punch |

### Materials

- **Neon** for every front's edge and trailing ring (opaque at birth: an opaque part still reads through glass, a
  see-through one is hidden behind it), flash cores, the mine's heart, danger circles, ripple glow and hot cracks.
- **The ring decal** (`tex = "ring"`, white with a magenta one just inside it, glow 1.3 to 1.7) for every ring racing
  over the ground: rims of domes, the clap's and the booms' ground rings, the mine's ticks, the resonance's beats.
- **Glass** for lenses (the water kit's smooth `wball`, flattened; the main kit's `orb` is faceted and read as a crystal
  ball), pressure spheres, domes (`ak_dome`) and the glass band under the big fronts (`ak_torus`): it bends the world
  behind it on PC and console. A dome's glass clears before it reaches the viewer's camera (a shell round the camera
  tints the whole view); its rim decal and contour rings carry on.
- **The ground's own material** for swells (a sand ring in sand, grass in grass, glass on water), heaved slabs
  (`ak_crust`), pebbles and rocks (`WaterFX.rocks`), ripple marks pressed into the ground.
- **SmoothPlastic** for cracks once cool. **Soft sheets** only for dust thrown out low, dust hanging after a blast and
  the dash's vapour wisps.

### Shape language

- **Fronts:** a crisp white-hot ring with a magenta ring just inside it (the rarefaction behind the wave). Big and
  seen face-on they are the main kit's thin flat ring (`ring_thin`, 8% of the radius wide), turned to face this
  client's camera (it is one-sided); small ones and rings seen edge-on are the Art kit's torus (a flat ring edge-on is
  invisible). Standing across a line, standing up facing the viewer, or rising horizontally (the bell, the geysers).
  On the ground a front is the ring decal: tori lying on the ground read as white plates and a flat 3D ring past
  about 20 studs as a floor (round 1; Tempest found the same).
- **Trains:** fronts sent one after another a wavelength apart (0.03 to 0.05 s), so a move reads as concentric rings
  racing out, never as one ring.
- **Lenses and domes:** smooth glass bulging out with a Neon rim; domes carry opaque contour rings at 25, 50 and 72
  degrees riding just outside the glass, and their rim is the ring decal.
- **Geysers:** columns of horizontal rings climbing out of the ground and opening as they rise (the far end of the
  Sound Wave, the Echo Mine's boom): they give the far, flat moves height.
- **The ground rippling:** swells of the ground's own material racing out and flattening, the kit's ripple disc
  (`ak_ripple`) glowing and turning, the clap's half ring of sand (`ak_arc` laid flat), cracks in concentric rings.
- **Nothing jagged, flowing or falling:** no bolts, flames, water or streaks.

### Motion signature

- **The beat:** pulses, ticks and hits each throw a ring and make the main shape swell and relax (the wave's front,
  the mine's orb, the resonance chamber's rings).
- **Drum roll charges:** rings close in faster and faster (the inhale) and pieces quiver at a rising frequency.
- **Constant speed outward:** fronts move like sound, fast and even; trains keep their spacing.
- **Echoes:** two or three repeats after every big sound, each weaker, smaller and slower; then it rings down.
- **The air shudders:** lenses quiver (a fast size wobble), short shakes on the beats for the caster and anyone near.

## 2. The moves

Times are seconds from the cast; sizes in studs (r = radius). Skills hit at 0.30 (clip frame 18), the ultimate at
1.00 (frame 60). The camera sits about 12 behind and 4 up, so every move puts its big pieces off the line: fronts
standing across the line (concentric from behind, cut by the ground into arches when they grow past it), rings over
the head, geysers and domes at the far end.

### Z: Sonic Clap (cone, range 14, angle 90, one hit at 0.30, stun 0.5)

Clip: arms flung wide, then the wrists cross hard just above the head on 0.30 (the hands meet 0.15 over the head top).

- **Anticipation 0.00 to 0.30:** the body charges (0.65). A tuning lens sits in each hand (smooth glass 0.6 to 1.0
  with a magenta heart), quivering faster and faster; rings tick off both hands (to r 1.5-2.7, every 0.075 s falling
  to 0.03 s). From 0.135 the air is squeezed: rings close in on the meeting point over the head (3.8 to 0.35, every
  0.028 s, brighter as they close). The ground under the feet swells (a sand ring to r 4.5) and a ring decal spreads.
- **Release 0.30, the clap:** a white-hot pop (3) with a light; a sphere of pressure blows out of the hands (glass to
  r 5.5); three rings burst out of the hands facing the viewer (to r 5.5, 7.9, 10.3, 0.04 s apart). **The speaker
  cone:** 5 to 7 fronts march out from the hands to 15.5 ahead, each wider as it goes (to r 12), 0.035 s apart,
  concentric from behind, cut by the ground into arches; the first carries a glass band. The ground: a ring decal
  races out to r 16, the ground itself swells in two half rings a wavelength apart (to r 16, then r 13, 0.09 s later)
  under a faint glowing magenta half ring; ripple marks are pressed into the sand at 5.5 and 10 ahead (3 s). As the
  wave runs over the ground, pebbles hop and dust is thrown up along four arcs across the cone (3.5, 6.5, 9.5, 12.5
  studs, timed as the front passes). At 0.48 two lenses pop in the air at the far end (to r 2.8-3.8). Punch heavy, the
  bloom held 0.3 s.
- **Aftermath to 2.3:** the hands keep ringing (small rings, 0.6 s); **echoes** at 0.64 (3 lilac fronts to r 6.6,
  two rings at the hands, a faint ground ring, pebbles, a shudder) and 1.00 (2 fronts to r 4.2, fainter); three faint
  lenses (r 1.1) hang over the cone quivering and drifting up until 1.85; dust hangs at the cone's far edge; the ripple
  marks fade by 3.4.

### X: Sound Wave (line 60, width 10, speed 90: 0.30 to 0.97, 6 hits at 0.41, 0.52, 0.63, 0.74, 0.86, 0.97, through walls)

Clip: palms load at the shoulders, a long bow stance, a push at shoulder height on 0.30 with both hands outside the
head, held through the wave.

- **Anticipation 0.00 to 0.30:** the body charges (0.7); rings close in on each palm (2.6 to 0.35, every 0.05 s); a
  lens swells between the palms (to r 2.3) quivering faster and faster with a white rim; the ground swells under the
  feet at 0.08 and 0.18; at 0.23 two big rings close in on the push point (r 7 to 1).
- **Release 0.30, the push:** a pop (3) with a light; three speaker rings out of the palms (to r 5, 6.8, 8.6, the first
  with a glass band); a lens pops (to r 5); a ring decal under the feet to r 9. Punch heavy, the bloom held through the
  travel.
- **The wall of sound, 0.30 to 0.97:** crisp concentric rings (white r 6.8, magenta 5.8, lilac 4.4) round a soft
  magenta glow and a lens of glass, standing across the line and slightly oval (it keeps over the ground), roll out at
  90 studs/s. It grows in over 0.09 s, breathes out 20% on every hit and quivers. Every 0.034 s it leaves a ring behind
  that holds 1.0 s while it spreads to 1.45x: **a tunnel of rings** down the line, concentric from behind. Under it
  every 0.07 s a ripple disc spreads, ripple marks are pressed into the ground (2.4 s), dust is ploughed out to both
  sides and pebbles hop. On every hit the front flares (a ring to 1.7x and a pop) and the air shudders.
- **Walls:** the line's walls are found by raycast (bodies don't count). Where the wave meets one the wall rings like a
  bell: a ripple disc spreads over its face (to 20), three rings stand on it (to 6, 9, 12), its face bulges (a lens),
  a pop, grit shakes off it; where the wave comes out the far side a front bursts out of it (to 1.6x, glass band) and a
  smaller ripple spreads on that face.
- **The far end, 0.97:** the wall breaks: a pop (5) with a light, three fronts to 2x, 2.6x, 3.2x the front (the first
  with a glass band), **a geyser of rings** (seven fat rings climbing to 30 up, opening to r 12), a pressure dome
  (r 14, two contours, its rim decal to r 20), the ground swelling to r 17, a ripple disc, dust, 14 pebbles. Punch
  skill.
- **Aftermath to 2.4:** the tunnel fades by 2.0; **the echo** comes back down the line from 1.25 to 1.9, faint and
  fading; the far end rings at 1.4 and 1.8; three lenses hang along the line quivering until 2.4; dust hangs at the far
  end; the ripple marks fade along the line.

### C: Echo Mine (area r 10 at the aim, range 40, delay 1.2: lands 0.58, boom 1.50, stun 1.2)

Clip: the right hand cocked high behind the shoulder, an overhand throw let go just over the head on 0.30.

- **Anticipation 0.00 to 0.30:** the body charges (0.6); the mine sits in the right hand: a ball of smooth glass (1 to
  1.7 across) with a magenta heart and two gyro rings turning round it on tilted axes.
- **Release 0.30, the throw:** a pop and a ring at the hand (punch light); the mine is lobbed onto the aim (an arc 3.2
  high, 0.28 s, growing to 2.6 across), dropping a trail of rings facing its flight every 0.024 s.
- **0.58, it lands:** a ring decal snaps out (r 6), the ground swells, a puff of dust, pebbles hop. It hovers 2.2 over
  the ground, bobbing.
- **The countdown 0.58 to 1.50:** six ticks ever faster (0.64, 0.92, 1.13, 1.28, 1.38, 1.45). On every tick the orb
  swells (it grows from 2.6 to 5.3 across, each tick a 45% pump that relaxes), its heart flashes white, its gyro rings
  spin faster; a ring decal races out over the ground to the true radius (r 10, brighter each tick); a ring stands
  round the orb (to r 5-8); pebbles inside the circle hop (more each tick) and the air shudders. A magenta circle on
  the ground marks the radius the whole time, brighter with every tick, over a faint glowing ripple disc. The last
  tick throws a light.
- **1.50, the boom:** a white-hot pop (5.5) with a light and a magenta flash inside; **a huge spherical pressure dome**
  (glass, r 18, three opaque contour rings) with its rim decal racing to r 23; two fronts standing up facing the viewer
  (to r 13 and 16.5, the first with a glass band); **a geyser of fat rings** climbing out of it to 26 up (opening to
  r 10); the ground swells in three rings (to r 20, 16.5, 13); a ripple disc; dust; 16 rocks and 12 pebbles thrown up;
  ripple marks pressed into the ground (r 10, fading by 5.5). Punch heavy, the bloom held.
- **Echoes and ringing down to 3.6:** a second dome at 1.80 (68%) and a third at 2.12 (44%), each with a pop, a
  standing front, a ripple disc, pebbles and a shudder; faint rings off the centre and on the ground at 2.5, 3.0, 3.6,
  each smaller and fainter; three lenses rise off the blast quivering until 3.15; dust hangs.

### V: Resonance Burst (area r 20 round the caster, rooted, 4 hits at 1.0, 1.2, 1.4, 1.6, stun 0.8, heavy knockback)

Clip: a deep crouch with the palms pressed together in front of the chest (held 0.2 to 0.73), the arms flung wide on
1.0 and held wide through the pulses.

- **Anticipation 0.00 to 1.00, the drum roll:** the world dims violet (0.6) and the view narrows; the body charges
  (1.0). **The resonance chamber:** five rings stacked round the body (r 2.5, from the ankles to over the head) vibrate
  at a rising frequency and amplitude (10 to 50 rad/s); four small glass lenses with magenta hearts orbit the body
  (r 4.6) ever faster; a magenta node swells between the pressed palms (0.4 to 1.6) inside a lens; the circle it will
  hit (r 20) glows magenta on the ground. Nine beats ever closer (0.10, 0.30, 0.46, 0.59, 0.70, 0.79, 0.86, 0.92,
  0.96): on each a white ring decal closes in over the ground from r 23 to the feet, the chamber and its hearts pulse,
  pebbles all over the circle hop (more and higher each beat), the air shudders; the ground swells *inward* on every
  other beat; dust is drawn in. Pre-pulses at 0.70, 0.82 and 0.92 burst off the node (a pop, a sphere of glass, a ring,
  a ring decal at the feet). At 0.94 the chamber snaps in.
- **Release 1.00, the burst:** punch ultimate (impact frames; no screen tint), the bloom held 0.6 s; a white-hot pop
  (4.5) with a light; the orbiting lenses are gone into the burst. **The resonator:** the chamber blows
  out into a column of seven rings stacked round the caster (4.4 out, to 12.5 up), vibrating, swelling 25% on every
  pulse. **A colossal dome of glass pressure** (r 30, flattened to 0.65, three opaque contour rings; its glass clears
  before it reaches the camera) with its rim decal racing to r 33; a front standing up across the view to r 24; **a horn's
  bell**: three rings rising off the body to 16 up, opening to r 13; the ground swells in two rings (r 30, r 23), a
  ripple disc glows; **the ground cracks in rings** (r 4 and r 8, magenta grooves); pebbles all over the circle jump;
  rocks blast up off a ring; dust rolls out at r 7, 16 and 25.
- **Pulses 1.2 and 1.4:** a dome (r 26, two contours, rim to r 29), a standing front (r 21), the bell (three rings), a
  swell, a ripple disc, the next crack ring (r 12, then r 16) with slabs of the ground heaved up along the ring inside
  it, pebbles, rocks, dust at r 14, a shudder; punch skill.
- **Final pulse 1.6, the biggest:** punch heavy; a pop (4.5) with a light; a dome (r 35, flattened 0.6, three
  contours) with its rim to r 39; a standing front to r 28; the bell with four rings; two swells (r 35, r 27); the last
  crack ring (r 20) with slabs heaved along r 16 and r 20; a giant radial crack (r 23) glowing hot pink and cooling;
  16 pebbles, 10 big rocks, dust at r 8, 19 and 30. The resonator rings down by 2.35.
- **Aftermath to 6.0, ringing down:** the cracks cool magenta to violet to dark and the dark grooves fade by 6.0; the
  slabs settle and sink; four ring-downs at 2.1, 2.7, 3.4, 4.2: each a fainter, smaller dome (to r 12.6, 10.2, 7.8,
  5.4), two hum rings round the body, pebbles twitching and a short shudder; dust hangs over the circle.

### F: Sonic Dash (dash 34 studs over 0.25 s from 0.30, one hit, stun 0.3)

Clip: leans forward, dashes fast in a low crouch with the arms back.

- **Anticipation 0.00 to 0.30:** the body charges (0.7); the air compresses in front of the chest: rings close in 2
  ahead of it (every 0.045 s), a lens swells there (to r 2.1) quivering; the ground swells inward at the feet and dust
  is drawn in.
- **Release 0.30, the barrier breaks:** a boom where it starts: a pop (3) with a light, a front standing across the path
  to r 13 and a second to r 8.5, a disc of glass to r 7, the ground swelling to r 12 under a ring decal (r 13), a
  ripple disc, dust, pebbles. Punch skill.
- **The travel 0.30 to 0.55:** **the vapour cone** rides the body: a shell of white glass, its point just ahead of the
  chest, opening 7 back to r 2.8 with a white rim. **Mach rings** (shock diamonds) appear along the path every 3.4
  studs as the body passes: a white ring cooling to magenta (to r 2.6) round a magenta disc, holding 0.95 s. The ground
  is peeled up in a V behind it (dust out to both sides every 4 studs), pebbles hop, vapour wisps hang along the path.
  The path stops 1.5 short of a wall (raycast; bodies don't count).
- **Arrival 0.55:** the second boom: the same as the first (pop 3.6) plus a front facing the viewer (r 11) and a
  pressure dome (r 8); the vapour cone blows open and clears; vapour wisps hang. Punch skill.
- **Aftermath to 2.2:** the Mach rings fade by 1.4; the booms echo at 0.85 (the start) and 1.15 (the end), faint; the
  wisps drift and fade.

### M1 chain (Air_M1_1 to 4: left hand, right hand, both hands, right-foot kick; hits 0.167, 0.167, 0.167, 0.233)

- **The swing:** a ringing trail on the striking limb from 0.03 (0.05 for both hands, 0.1 for the kick) to just past
  the hit: rings dropped along its path every 0.02 s, each facing the way it moves (to r 1.5, the kick 1.8), and a
  little lens riding the fist.
- **Contact:** beside the head on the striking side (4.2 ahead, 2.2 out, 1.6 up; both hands a little right; the kick
  low): a white-hot pop (2.8), a train of three rings facing the camera (four for both hands; to r 3.4, 4.9, 6.4, 0.03
  s apart), a lens popping (to r 2.4), three small fronts marching on from the fist along the blow (to r 3.2, 3 past
  the contact), a ring decal over the ground under it (r 4.5). Punch light.
- **Hit 4, the kick:** five rings (to r 9.4), a bigger pop (3.4) and lens, the marching fronts to r 4; the ground
  swells under it (r 9) under a ring decal (r 10), a ripple disc, a small dome (r 4.5), dust, pebbles. Punch skill.

### On a fighter Sound hits (`hit`, every kind of move)

The body rattles inside its own sound: rings (2 light, 3 heavy, 4 finisher, 5 ultimate) clamp round it from the feet
to the head, snapping in from wide and shuddering (a fast wobble and tilt), riding it through the knockback for 0.4 to
0.95 s; while it is stunned (the move's stun, else 0.6 heavy, 0.8 ultimate) two little rings circle the head: its ears
ringing. A pop and a lens burst at the hit point with two rings facing the viewer; finishers and ultimates swell the
ground round the body (r 9, r 13) with a ring decal and pebbles, the ultimate adds a small dome. One rattle a body: a
hit on a body already rattling extends it, and a hit within 0.35 s of the last only throws one ring (an ultimate's
four pulses or a wave's six hits on a crowd never stack a full burst per hit per body).

### Server effects (`effect`)

None: Sound is a standard Art (no phase, shield, heal or blink). The module has no `effect`.

## 3. BEATS (for the sound lead)

Sound's own voice: **claps, booms and resonant rings**. Hand claps and whip-snaps of air, the deep thump of a pressure
wave, the ring of a struck singing bowl or tuning fork (pure tones, slightly detuned pairs beating against each other),
a sub-bass "wub" under the big pressure fronts, the double crack of a sonic boom, a ticking countdown for the mine, and
echoes (the same hit again, quieter and darker, slapping back off distant walls). No electricity, no fire, no water, no
synth risers: the riser for the ultimate is a bowl or a gong being rubbed faster and faster. At most three layers at
once; one deep boom only under the heavy releases (the clap, the push, the mine's boom, the burst and the final pulse).

```json
{"move":"sonic_clap","beats":[
 {"at":0.0,"event":"charge","strength":2,"note":"two tuning forks struck in the hands: a pure high ring whose tremolo speeds up toward the clap"},
 {"at":0.135,"event":"charge","strength":2,"note":"the squeeze: air sucked inward, a short rising whoosh that cuts to near silence just before the clap"},
 {"at":"Hit","event":"release","strength":3,"note":"THE clap (0.30): a huge sharp hand clap, its peak on the frame, one deep chest thump under it"},
 {"at":0.34,"event":"impact","strength":2,"note":"the wave across the cone: a short airy whoomph and sand hissing up"},
 {"at":0.64,"event":"pulse","strength":1,"note":"echo 1: the clap slapping back off a wall, quieter and darker"},
 {"at":1.0,"event":"pulse","strength":1,"note":"echo 2: fainter and further away"},
 {"at":1.05,"event":"aftermath","strength":1,"seconds":1.2,"note":"the hands still ringing: a soft singing-bowl tail dying away"}]}
```

```json
{"move":"sound_wave","beats":[
 {"at":0.0,"event":"charge","strength":2,"note":"a low hum swelling in the palms, a pulsing tremolo speeding up"},
 {"at":0.23,"event":"charge","strength":2,"note":"the drawn breath: a quick inward suck"},
 {"at":"Hit","event":"release","strength":3,"note":"the push (0.30): a deep bass WUB and a wall of air whooshing away, one deep boom"},
 {"at":0.3,"event":"loop-start","strength":2,"note":"the travelling wall: a throbbing low roar panning away down the line"},
 {"at":0.411,"event":"pulse","strength":2,"note":"hit 1: a bass thump on the beat"},
 {"at":0.522,"event":"pulse","strength":2,"note":"hit 2: the thump a step quieter (it is further away)"},
 {"at":0.633,"event":"pulse","strength":2,"note":"hit 3: quieter again; a wall in the way rings like a struck bell"},
 {"at":0.744,"event":"pulse","strength":2,"note":"hit 4"},
 {"at":0.856,"event":"pulse","strength":2,"note":"hit 5"},
 {"at":0.967,"event":"impact","strength":2,"note":"hit 6, the far end: the wall breaks in a distant boom, sand thrown up"},
 {"at":0.967,"event":"loop-end","strength":2,"note":"the roar stops with the break"},
 {"at":1.25,"event":"pulse","strength":1,"note":"the echo coming back down the line: a soft, darker whoomph approaching"},
 {"at":1.4,"event":"aftermath","strength":1,"seconds":1.0,"note":"a low ringing fading out"}]}
```

```json
{"move":"echo_mine","beats":[
 {"at":0.0,"event":"charge","strength":1,"note":"a small humming tone cupped in the hand, a tight vibrato"},
 {"at":"Hit","event":"release","strength":2,"note":"the throw (0.30): a quick airy whoosh and a bright ping as it leaves the hand"},
 {"at":0.58,"event":"land","strength":1,"note":"it plants: a dull thump and a metallic ping"},
 {"at":0.644,"event":"pulse","strength":1,"note":"tick 1: a sharp ticking beep"},
 {"at":0.920,"event":"pulse","strength":1,"note":"tick 2: a little higher and louder"},
 {"at":1.132,"event":"pulse","strength":1,"note":"tick 3: higher"},
 {"at":1.279,"event":"pulse","strength":2,"note":"tick 4: higher, closer to the next"},
 {"at":1.380,"event":"pulse","strength":2,"note":"tick 5: almost on top of the last"},
 {"at":1.445,"event":"charge","strength":2,"note":"tick 6: the highest beep, a rising whine cut off into a breath of silence"},
 {"at":"Delay","event":"impact","strength":3,"note":"the boom (1.50): a huge deep pressure BOOM with a sharp clap on top, one deep boom"},
 {"at":1.8,"event":"pulse","strength":2,"note":"echo: the boom again, quieter and darker"},
 {"at":2.12,"event":"pulse","strength":1,"note":"echo: fainter still"},
 {"at":2.5,"event":"aftermath","strength":1,"seconds":1.5,"note":"ringing down: a singing-bowl tone pulsing slower and slower (2.5, 3.0, 3.6) to silence"}]}
```

```json
{"move":"resonance_burst","beats":[
 {"at":0.0,"event":"charge","strength":3,"note":"ultimate riser: a giant singing bowl or gong being rubbed, a deep resonant drone, detuned pairs beating faster and faster"},
 {"at":0.1,"event":"pulse","strength":1,"note":"drum roll beat 1 of 9 (0.10, 0.30, 0.46, 0.59, 0.70, 0.79, 0.86, 0.92, 0.96): a deep drum thump, each louder and closer to the next"},
 {"at":0.3,"event":"pulse","strength":1,"note":"beat 2"},
 {"at":0.46,"event":"pulse","strength":1,"note":"beat 3"},
 {"at":0.59,"event":"pulse","strength":2,"note":"beat 4"},
 {"at":0.7,"event":"pulse","strength":2,"note":"beat 5 with the first pre-pulse: a short air pop over the drum"},
 {"at":0.79,"event":"pulse","strength":2,"note":"beat 6"},
 {"at":0.82,"event":"pulse","strength":2,"note":"pre-pulse 2: an air pop"},
 {"at":0.86,"event":"pulse","strength":2,"note":"beat 7"},
 {"at":0.92,"event":"pulse","strength":2,"note":"beat 8 with pre-pulse 3"},
 {"at":0.94,"event":"charge","strength":3,"note":"the snap in: everything sucked inward into half a beat of silence (beat 9 at 0.96 is swallowed by it)"},
 {"at":"Hit","event":"release","strength":3,"note":"THE burst (1.00): a colossal bass boom and a thunderclap of air, one deep boom, the loudest moment of the Art"},
 {"at":1.2,"event":"pulse","strength":3,"note":"pulse 2: a second bass boom with a ringing overtone"},
 {"at":1.4,"event":"pulse","strength":3,"note":"pulse 3: the same, the overtone higher"},
 {"at":1.6,"event":"impact","strength":3,"note":"pulse 4, the final: the biggest boom with a long ringing overtone and the ground splitting (stone cracking, rocks clattering down)"},
 {"at":2.1,"event":"aftermath","strength":2,"seconds":3.9,"note":"ringing down: the drone decaying in four softer bowl strikes (2.1, 2.7, 3.4, 4.2), pebbles rattling, to silence by 6.0"}]}
```

```json
{"move":"sonic_dash","beats":[
 {"at":0.0,"event":"charge","strength":1,"note":"air compressing in front of the body: a rising whistle"},
 {"at":"Hit","event":"release","strength":2,"note":"the barrier breaks (0.30): a sharp double-crack sonic boom on the frame"},
 {"at":0.3,"event":"loop-start","strength":2,"note":"a tearing jet roar while it travels"},
 {"at":0.55,"event":"impact","strength":2,"note":"the arrival boom: a second double crack with a deep thump"},
 {"at":0.55,"event":"loop-end","strength":1,"note":"the roar cuts off on the boom"},
 {"at":0.85,"event":"pulse","strength":1,"note":"echo of the first boom, distant"},
 {"at":1.15,"event":"pulse","strength":1,"note":"echo of the second, fainter"},
 {"at":1.2,"event":"aftermath","strength":1,"seconds":1.0,"note":"a hiss of settling dust and vapour"}]}
```

```json
{"move":"m1","beats":[
 {"at":0.03,"event":"charge","strength":1,"note":"the swing: a quick airy zip (0.05 for both hands, 0.10 for the kick)"},
 {"at":"Hit","event":"impact","strength":1,"note":"hits 1, 2, 3 (0.167): a tight hand-clap pop, each pitched differently (left, right, both hands)"},
 {"at":"Hit","event":"impact","strength":2,"note":"hit 4, the kick (0.233): a bigger clap with a short bass thump and sand"},
 {"at":0.4,"event":"aftermath","strength":1,"seconds":0.3,"note":"a tiny ring"}]}
```

```json
{"move":"hit","beats":[
 {"at":0.0,"event":"impact","strength":2,"note":"on the body: a punchy air pop with a short warble as the rings rattle (0.4 s light, 0.6 heavy, 0.75 finisher, 0.95 ultimate)"},
 {"at":0.1,"event":"aftermath","strength":1,"seconds":0.6,"note":"while stunned: a faint high ear-ringing whine"}]}
```

## 4. CAPTURES

Game camera, sand floor, `art/vfx/review.py` frames (the clips' 60 fps frames; the Air M1s are 30 fps: their hit is
frame 5, the kick's frame 7). Sheets in `art/vfx/out/review/`, raw frames in `raw/`. The review runs the cast alone
(no sounds, no server effects; shake, FOV kicks and impact frames are off). The extra checks are a scratch script
reusing review.py's setup (`sound_extra.py`: stand-ins cloned from the character 13 to 15 studs ahead, anchored; a
16 x 10 x 2 concrete wall 22 studs ahead on the client for the wave).

| Move | Sheet | Frames |
| --- | --- | --- |
| Z Sonic Clap | `sound_z_game.png` | 0, 10, 16, 18, 20, 23, 28, 38, 45, 62, 85, 120 |
| X Sound Wave | `sound_x_game.png` | 0, 10, 18, 21, 26, 34, 44, 58, 62, 70, 90, 130 |
| X through a wall (22 ahead) | `sound_x_wall_game.png` | 18, 26, 30, 33, 36, 40, 50, 70 |
| C Echo Mine | `sound_c_game.png` | 0, 12, 18, 26, 36, 56, 78, 88, 90, 93, 98, 108, 128, 170 |
| V Resonance Burst | `sound_v_game.png` | 0, 20, 40, 52, 60, 63, 68, 74, 84, 96, 100, 110, 140, 200, 260 |
| F Sonic Dash | `sound_f_game.png` | 0, 10, 17, 18, 21, 26, 33, 36, 44, 60, 90 (the review's body doesn't move: the path is drawn from the start) |
| M1 hit 1 (`--clip Air_M1_1`) | `sound_m1_1_game.png` | 0, 3, 5, 7, 10, 16 |
| M1 hit 4, the kick (`--clip Air_M1_4`) | `sound_m1_4_game.png` | 0, 4, 7, 9, 12, 20 |
| `hit()` heavy (left) and ultimate (right) | `sound_hit_game.png` | t 0.04, 0.12, 0.25, 0.45, 0.7, 1.0 s |

### What the rounds changed

1. **First build:** the big face-on fronts were Art kit tori, whose band is 21% of the radius: the cone's flattened
   fronts and the halo over the head read as white saucers, tori lying on the ground as white plates and a 15-stud
   halo as a white floor; the main kit's faceted `orb` made every lens a crystal ball; the clap's cone train was
   invisible inside the saucers; the ultimate's pink screen flash on top of the bloom and a lilac glass dome washed
   the view out; flashes covered the caster in white. What worked: the resonance chamber, the tunnel of rings behind
   the Sound Wave, the ground swells, the concentric cracks.
2. **Second build:** big face-on rings became the crisp `ring_thin` turned to each viewer (a magenta one just inside),
   every ground ring the ring decal, lenses the smooth `wball`, flashes a pop of a frame or two, contour rings opaque
   and outside the dome's glass; the cone's fronts circles cut by the ground into arches; ripple marks pressed into
   the ground under the clap and along the wave; geysers of rings at the far ends; the resonator column at the
   ultimate's release; no screen tint on the ultimate's punch. The clap's arches, the wave's tunnel and the wall it
   passes through, the mine's dome and the boom rings of the dash all read. Still heavy: the ring decal's magenta and
   the ripple discs as pink bands on the sand, the resonator's near rings sweeping past the camera as plates at 7 out,
   the ultimate's lenses flung at the camera, the far geysers hairlines at 60 studs, small M1 contacts.
3. **Third build:** the decal's magenta layer and the ripple discs much fainter, the clap's glowing fan nearly gone,
   the hanging lenses fainter and smaller; geysers of fat rings (seen from far off); the resonator at 4.4 out and
   thinner; the charge's closing rings white only; bigger M1 contacts with small fronts marching on along the blow and
   a ring over the ground; repeat hits on a rattling body throttled to one ring. The release's lenses, sent up and out,
   still drifted past the camera as giant bubbles: removed.

### Notes for the lead

- No shared file was changed. Sound has no server effects (it is a standard Art), so the module has no `effect`; no
  projectiles, so no `flies`/`flight`.
- The main kit's thin ring (`ring_thin`) is one-sided (+Y is its face): the old PowerFX2b `soundRing` turned it to
  face along the throw, away from the camera behind, which is a large part of why the old Sound was invisible.
  Any Art using `ring`/`ring_thin` standing up should turn it toward the camera (`facingAxis` in this module).
- A stray cyan glass ball (a Bubble effect, not this module) floated through some M1 frames in round 1: another
  session's leftovers in the shared place.
