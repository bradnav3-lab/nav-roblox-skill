# Smoke: living smoke

Owner: the Smoke session of the Arts overhaul (2026-11-10). Module: `src/client/Arts/Smoke.luau`. Brief:
`docs/ARTS_OVERHAUL.md`. Element fire, uncommon, Phase Art (hits pass through the user while they have Chi: the
server's `phase` effect). Moves and frame data: `config/economy.json` `powers.smoke` (fixed: every hit lands on
`hitAt + delay` and its pulses). The old look (PowerFX2a `smoke()`, about L825) was a few dark-brown smoke sheets
stepping down the line, a ring of sheets, a column that dropped on the aim, and the surf loop under a visible body.

## 1. Concept

**Smoke is thick, choking and alive.** It billows in heavy grey-violet soot clouds with embers burning inside them,
and it behaves like something that breathes: it rolls, curls, creeps along the ground, grasps with tendrils, coughs
out puffs, and hangs in the air for seconds after every move. When it gathers into a shape it looks back at you with
**two ember eyes** (the titan, the ride's cloud): that is Smoke's signature.

What makes it unlike every other Art:

| Other Art | What it is | How Smoke differs |
| --- | --- | --- |
| Lava (fire) | black crust, molten blobs, the ground melting | nothing molten, solid or heavy: Smoke is soft, weightless and grey-violet; its only fire is ember sparks, hearts and eyes |
| Phoenix (fire) | gold and crimson flames, feathers, wings | no flames at all, no gold, no feathers; ember orange only inside the smoke |
| Ghostfire (fire) | spectral cyan-green flame volumes, wisps | Smoke is opaque, dark and lit from inside, never translucent or cool-coloured |
| Meteor | violet plasma, rocks from the sky, a mushroom cloud | Smoke's smoke is the Art itself and it moves with intent (it creeps, grasps, stands up and fights), never a by-product of a blast |
| Cloud | white puffs, rain | Smoke is never white or wet: soot, ember light, choking |
| Sand | gold streams and haze | grey-violet soot, not grains |

### Palette (hex: how it should look)

The sheets are tinted (the smoke sheet renders about 0.55 of its tint, the dust sheet's billow its tint on the lit
edge, about 0.68 in the body and 0.4 in the shadow). Neon renders about twice as bright as its Color (the Meteor
owner's curve), so the module sets each Neon colour at the value that renders the look below (in its comment).

| Name | Look | Value in the module | Used for |
| --- | --- | --- | --- |
| PEARL | `#DDD4EA` | sheet tint | the lit tops of fresh billows |
| SMOKE | `#A89DB9` | sheet tint | grey-violet: the body of every billow |
| DUSK | `#7F7393` | sheet tint | older, shadowed smoke; the titan's body |
| SOOT | `#5B4878` | sheet tint (renders about `#322742`) | the dark under-layer behind every billow (violet: a greyer soot read brown over sand) |
| CHAR | `#40335A` | sheet tint | the titan's under-layer |
| SMOULDER | `#C99A98` | sheet tint | smoke lit from inside by embers: a warm grey (orange billows read as solid rocks) |
| GLOWING | `#E8A07C` | sheet tint | the first frames of smoke born in an ember's heat |
| FLASH | `#FFF0D0` | Neon `RGB(175,146,119)` | a blast's first frame or two |
| EYE | `#FFC447` | Neon `RGB(175,116,77)` | the eyes, the hottest embers |
| EMBER_HOT | `#FF9F33` | Neon `RGB(175,106,68)` | hearts, fresh sparks, the ember rings |
| EMBER | `#FF5A1E` | Neon `RGB(175,86,59)` | the Art's ember orange |
| COAL | `#B4280F` | Neon `RGB(111,63,52)` | embers dying |
| RAW_EMBER | `#FF6A28` | light, heat glow sheets | lights on the ground, the glow among the billows |
| HAZE | `#8F7BAE` | Highlight | the body filling with smoke (the charge), turning back from smoke |
| SOOT (raw) | `#3B3148` | Highlight, screen tint | soot over a body that is hit, the screen when Smoke hits you |
| DIM | `#9C8BB4` | ColorCorrection | the world's tint under the titan's charge: a smoggy dusk |
| SCORCH | `#2A2131` | decal | soot left on the ground |

### Materials

- **Soft sheets for every bit of smoke**, always two layers: a **lit billow** (the dust sheet: a lit top-left edge and a
  shadowed underside, rotated at most 25 degrees so the light stays consistent) over a **soot under-layer** (the smoke
  sheet, darker and a little bigger, drawn behind). Big (2.5 to 14 studs a sheet; a lit billow under about 2 studs at
  birth reads as a pebble), dense, slow to clear. Fresh smoke is PEARL to SMOKE, it darkens to DUSK as it ages. Small
  smoke (charges, a fist smouldering) is the soft curling smoke sheet, never the lit billow. Smoke that hangs low
  (rolling fronts, the fog's carpet) is drawn toward the camera (zOffset) so the floor cuts its sheets less.
- **Ember light inside the smoke:** the heat is a soft additive glow (the glow sheet, RAW_EMBER) among and behind the
  billows on every blast, in charging fists, inside the dome's walls, round the titan's eyes and core and at the
  tendrils' tips; ember-lit billows near the sources are only a warm grey cooling to grey-violet.
- **Neon for every ember:** sparks (`VolumeFX` puffs, hot yellow to a dying red, flickering), hearts (a smooth Neon
  ball in a half see-through shell, veiled by the smoke laid over it), coals glowing in the ground, the ember rings
  burning inside the smoke rings (`ak_torus`, thin), the eyes (`ak_eye`, each in a glow).
- **Smoke never fills the lens and never hides the viewer's own fighter** (the lead's check after round 4): every sheet
  is placed against this viewer's camera when it is spawned: none within 10 studs of it, shrinking inside 14, a throw
  that would bring it close is turned away from the camera (or a rolling front's billow stops short), and no sheet of
  3 studs or more on the line from the camera to this viewer's own fighter. Small sheets get margins in proportion to
  their size (skipped inside 2 + 1.2 x size, at most 10; shrinking inside the larger of 14 and 4 + 1.44 x size, but
  only 4 + 1.6 x size for small ones), so the smoke on a fist or a body still shows.
- **Low smoke rides 0.42 of its biggest size off the ground** (a sheet the floor cuts shows a hard straight edge):
  rolling fronts, the fog's carpet, the smog bank, the dome's lowest billows; bursts on the ground are thrown up in a
  cone (never down into the floor) and low banks drift up and out.
- **Real rocks** (`WaterFX.rocks`, `ArtKit.crater`) only where the titan's fists and body hit the ground.
- **The ground:** soot (the scorch decal tinted SCORCH) spreading under every blast and bank.
- **Never:** flames, crescents, hard Neon rings or plates on the ground, glass, solid smoke balls (they read as
  balloons), white smoke.

### Shape language

- **Billows:** rounded lumps lit from the top-left, always in clusters, always swelling.
- **Smoke rings** (vortex rings): billows launched round a circle, rolling out along the line and opening as they
  drag to a stop, then hanging; an ember ring burns inside each for half a second. Seen from behind they are rings
  across the line.
- **Rolling fronts:** billows thrown out low along the ground in a ring, rolling over as they go (they spin) and
  hanging where they stop, embers riding the front like a grass fire's edge.
- **Domes and banks:** volumes of smoke that hold for seconds: a dome round the caster, a low bank over the aim.
- **Tendrils:** curls of smoke that rise out of a bank, lean in and hook over like a claw, an ember at the tip.
- **Puffs (coughs):** short bursts spat up out of a bank or a body.
- **Figures with eyes:** smoke laid on a skeleton (the titan) or round a heart (the ride's cloud), two angled almond
  ember eyes glaring.

### Motion signature

**Swell, roll, hang, thin.** Everything swells in (a sheet starts thin and small and fills out), rolls (spins as it
travels), drags to a stop like real smoke and then **hangs** for seconds, slowly churning and thinning. Charges gather
smoke in (it is drawn into the fist, coils up the body, seeps out of the ground). Releases blow it out in one hard
push. Aftermaths always leave smoke hanging and embers drifting up out of it.

## 2. The moves

Times are seconds from the cast; sizes in studs (r = radius). Skills hit at 0.30 (clip frame 18), the ultimate at
1.00 (frame 60). The camera sits about 12 behind and 4 up, so every move puts its big pieces where it sees them:
rings across the line, the far-end blast, the dome walls ahead and to the sides, tendrils and coughs standing up out
of the bank, the titan beyond the target facing the camera.

### Z: Smoke Fist (melee, range 10, width 7, hits at 0.30 and 0.40)

Clip `Smoke_Z_SmokeFist`: one huge left haymaker, loaded out wide left, the fist crossing the front on 0.30 and past
the right shoulder on 0.40.

- **Anticipation 0.00 to 0.30:** the body fills with smoke (the haze Highlight, 0.55). The left fist, cocked out wide
  where the camera sees it, gathers **a ball of curling smoke round an ember heart**: a soft curl every 0.03 s round
  the fist (the smoke sheet, growing from 1.8 to 3.4), smoke drawn in from a sphere of r 2.6, the heart growing 0.7 to
  1.5, a heat glow flickering in it, sparks. Smoke seeps up round the feet (7 wisps at r 2.2) and coals glow in a ring
  (r 2.4).
- **The haymaker's arc 0.14 to 0.52:** a stream of billows (2.8 studs, 80 a second, an ember-lit core) laid along the
  fist's whole path, from out wide left across the front to past the right shoulder, sparks shed off it.
- **Blast one 0.30:** an ember-white flash (2.4) swallowed by its own glow, a light; a small muzzle puff; **a smoke
  ring** (22 sheets of 3.1) rolling 17 studs down the line and climbing a little as it goes (so it frames the caster's
  head from behind), opening from r 1.8 to 6.4, an **ember ring** burning on its inner edge for 0.6 s; **the plume**: two
  billows (4.4 and 5.2) rolling out to each side behind the ring at 3.2 and 6.4 studs; 10 sparks. Punch skill.
- **Blast two 0.40** (x1.35): a bigger ring (r 2.4 to 8.6, rolling 23); the haymaker's follow-through **sprays a fan
  of smoke across the front to the right** (7 billows 4.2 to 5.2 thrown 6.5 to 8.5, from 15 degrees left of the line
  to 93 right: a sideways sweep reads from behind); **the far end bursts** at 0.50 (13.5 out, the
  move's biggest piece): a flash (6) with a light, 10 billows (6.5) blown out every way and 6 soot, ember-lit smoke, a
  column of billows thrown 9 up, **a rolling front** to r 11 with 18 embers riding it, 20 sparks, soot (r 7) and 10
  coals left on the ground. Punch heavy.
- **Aftermath to about 4:** smoke curls up off the far end for 2.4 s, the plume hangs to both sides of the line (5
  smog billows from 6 to 15 out, 3.4 to 4.6 s), the fist smoulders 1.3 s, the coals go out.

### X: Smoke Screen (area r 14 round the caster, one hit at 0.30, blind)

Clip `Smoke_X_SmokeScreen`: a crouch with the arms crossed, then a burst up flinging both arms wide on 0.30.

- **Anticipation 0.00 to 0.30:** the body fills with smoke (0.65). **Two arms of smoke coil up round the crouching
  body** (one lit, one a soft dark curl; r 2.5 closing to 1.6, climbing to 5.3), sparks whirled along them, heat
  glowing in the coil, smoke drawn into the chest; 12 coals ignite in a ring round the feet (r 2.8).
- **Release 0.30, the dome:** a flash at the chest (4.5) with a light; 30 embers race out flat (a burning ring) and 14
  fly up; **a rolling dome of smoke** blows out round the caster: four layers of billows (at 4, 24, 48 and 74 degrees;
  18, 14, 10 and 5 points; sheets 7.5, 9, 10 and 11 that grow as they fly; two lit and a soot) thrown out to r 14.7,
  14, 12.6 and 11 so they stack into a dome about 10 high; its rim rolls out over the ground to r 15 (7-stud billows);
  soot spreads to r 14. When this viewer's camera is inside the dome or within 8 of it, nothing is thrown toward the
  lens (a gap of about 145 degrees on the camera's side, the rim's roll too): the viewer sees walls and a canopy of
  smoke round the caster, never a grey screen (round 1's low ring rolled straight into the lens). Punch heavy.
- **The dome holds 0.45 to 2.45:** every 0.09 s a smog billow (7 to 10, raised clear of the floor) wells up on the shell
  (r 10 to 14, up to 60 degrees; never on the lens's side), a third of them with **an ember glow flaring inside the
  wall**;
  haze rises inside the dome, embers drift through it; the flung hands trail smoke.
- **Aftermath:** the dome thins and clears over about 4 s.

### C: Choking Fog (area r 14 at the aim, range 45, 4 hits at 0.30, 0.50, 0.70, 0.90, slow)

Clip `Smoke_C_ChokingFog`: a flat right-palm sweep at shoulder height, the palm through the front on 0.30, far left by
0.38.

- **Anticipation 0.00 to 0.30:** the palm gathers smoke round an ember heart; at the aim the ground smoulders (the
  warning): soot spreads to r 14, 18 coals glow across it and 10 round its rim, smoke seeps up round the rim and creeps
  inward.
- **Release 0.30:** the sweep throws 6 billows across the front and **a low river of smoke** (4.5 to 6-stud billows,
  rolling out to both sides) races out along the ground to the bank in 0.28 s; **the bank floods the aim**: a flash (5)
  with a light, a rolling front from the middle to r 15 (26 points, 6.5-stud billows), **a low carpet** of 30 billows
  (5.5) and 15 soot (6.4) laid across the disc, each raised 0.42 of its biggest size (about 5 high in all), 16
  billows heaving up out of it. Punch skill.
- **Tendrils 0.32 to 1.65:** nine, three at a time (0.32, 0.44, 0.60), out of the carpet's far side and flanks (r 6 to
  11): each **rises 12 to 16 studs, leans in and hooks over like a claw** over 0.85 to 1.05 s, darker than the carpet
  (DUSK to SOOT) so it stands out of it, an ember heart and a heat glow at its tip.
- **Coughs on every pulse:** two puffs spat up at fresh spots on 0.30, 0.50 and 0.70 (billows 6.7 to 8 spat 8 to 9.5
  up, soot, ember-lit smoke, a heat glow, 10 sparks, a little rolling ring); on 0.90 three, and a big one in the middle
  (x2.6) with a rolling front to r 16 and a light. Light beats, then a skill beat.
- **Aftermath 0.4 to about 7:** the carpet holds (28 billows (5.8) and 13 soot (6.6) a second, raised clear of the
  floor, until 2.9, each hanging 3.4 to 4.6 s and drifting up and out), embers drift up out of it, then it thins; the
  soot fades by 4.5.

### V: Smog Titan (area r 14, height 20, at the aim, range 50, rooted, 3 hits at 1.0, 1.2, 1.4, heavy knockback)

Clip `Smoke_V_SmogTitan`: the right fist held overhead, tense, to 0.85; smash down into a deep horse stance on 1.00
(the fist lands at waist height out front-right); stands back up.

The titan stands just beyond the target (8 past the aim), **facing the caster**, so its eyes glare into the camera
behind the caster and it smashes the target toward them. It is about 22 tall to the top of its head and about 26 with
a fist raised (round 2's 30 put the raised fist off the top of the game camera's frame).

- **Charge 0.00 to 1.00:** the world dims to a smoggy dusk (`ArtKit.dim`, the caster's view narrows), the caster fills
  with smoke (1.0). Smoke streams up off the ground round the caster into the **raised right fist**, which holds a ball
  of curling smoke round an ember heart (growing to 2). At the aim the ground smoulders: soot spreads to r 16, 26
  coals, smoke seeps up all over (r 13). **A vortex of smoke** swirls where the titan will rise (three streams of
  billows circling at r 8.5 closing to 5.5).
- **The titan rises 0.12 to 0.74** out of the ground (from 26 below, fast then slowing): smoke laid on an invisible
  skeleton (a trunk out of the vortex, a belly, broad shoulders, a head, two arms and fists: 10 bones, each a box the
  smoke is locked to, so it moves with the body; 9 to 14 lit sheets a second a bone, half as many soot), grey-violet
  over a dark soot layer, ember-lit smoke in the chest and fists. **The burning core** ignites in its chest at 0.42 (a
  flash and a light; a hot Neon heart 3.4, pulsing, half veiled by the smoke, a heat glow round it). **The eyes** open
  at 0.50: two angled almond ember eyes (`ak_eye`, 2.3 wide, inner corners down: they glare), each in a small heat glow,
  a flash each. Smoke leaks up off its head like a chimney; embers drift up off its body. Its **left fist** (the right
  of the screen) rises overhead with the caster's (by 0.80, pulled back at 0.92); its right fist is cocked at the
  shoulder. The core and eyes flare before every blow.
- **Smash one 1.00:** the left fist drives down onto the target (3.6 right of the aim) with a smear of smoke along its
  swing: an ember-white flash (9) with a light, a heat glow (18), smoke blasted up and away from the caster (8 billows
  7.5 and 5 soot in a cone, 4 billows thrown 11 up), **a rolling front of smoke to r 20** (20 points, 7.5-stud
  billows) and a second to r 13, both **rolling out round the far side of the target** (the side facing the caster
  left out), **30 embers riding it**, 20 sparks, 12 rocks, a crater (r 4.5) with rocks round its rim, soot (r 9),
  coals. The caster's own fist lands with it (a small burst thrown up, a rolling front to r 5.5 round the feet, soot). Punch
  ultimate (impact frames).
- **Smash two 1.20:** the right fist swings up over the head (1.00 to 1.13) and drives down 3.6 left of the aim: the
  same impact at 0.85. Punch heavy.
- **The crash 1.40:** the titan rears up (1.20 to 1.31) and crashes its whole body down onto the target: a flash (13)
  with a light, smoke blown up and away from the caster (12 billows 10 and 8 soot in a cone, 6 billows thrown 15 up),
  **a rolling front to r 30** (24 points, 9-stud billows) and another to r 20, **out round the far side of the target,
  never back over the caster**, 40 embers riding it, 46 sparks, 16 rocks, a crater (r 7, 12 rocks round it). The
  smoke stops welling; what is left of the body sinks into the ground with it. Punch ultimate. The caster stays in
  view the whole time (the lens rules above).
- **Aftermath 1.46 to about 9:** **the eyes hang low in the smog** over the target a moment, drifting up, and go out by
  2.7; **a smog bank** hangs out past the target (30 x 30, centred 9 past the aim, 18 lit (9) and 9 soot (10) billows
  a second until 4.7, raised 0.42 of their biggest size, drifting up and out, each hanging 3.4 to 4.6 s); smoke columns curl up off the three craters; embers drift up out of it all; 40 coals glow in
  the soot (r 16) and go out.

### F: Smoke Ride (flight 4 s at 1.4x speed from 0.30)

Clip `Smoke_F_SmokeRide`: a crouch, then a spring with the arms flung up into a Y on 0.30 (Move).

- **Anticipation 0.00 to 0.30:** the body starts turning to smoke (the haze Highlight, 0.7): smoke streams up off every
  part, wisps seep off the ground round the feet, 8 coals glow in a ring.
- **0.30, it bursts into smoke:** the body is **hidden on every client for the whole ride** (`ArtKit.hide`, 4 s); a
  flash (3.2) with a light, 9 billows (5) blown out every way and 5 soot, ember-lit smoke rising, a smoke ring opening
  flat round the waist (r 1 to 6.5) with an ember ring in it, a rolling front to r 8, 16 sparks.
- **The ride 0.30 to 4.30:** where the body was, **a rolling cloud** (smoke locked round the root: 26 lit, 10 soot and 7
  ember-lit sheets a second in a 2.6 x 3.2 box) with **an ember heart** (a Neon ball 1.5 in a 3.4 glow, pulsing) and
  **two ember eyes** (`ak_eye`, 1 wide) looking ahead (seen by whoever it rides at, not from behind); a streak of smoke
  laid behind it (26 billows a second, 2.4 behind) and embers streaming off backward (every 0.04 s).
- **4.30, it pulls itself back together:** smoke drawn in (r 4.5), a puff (6 billows, soot), 12 sparks, a rolling front
  to r 6; the body is back, the haze fading off it (0.45 s).

### M1 chain (Fire_M1_1 to 4: left hook, right cross, left uppercut, right kick; hits 0.167, 0.167, 0.167, 0.233)

- **The load:** the striking hand (foot) smoulders from the first frame: a soft curl of smoke every 0.05 s and an ember
  heart (0.8 to 1.1) on it.
- **The swing:** a stream of billows (2.5, the kick 3; 85 a second, an ember-lit core) laid along its whole path,
  sparks shed off it.
- **Contact:** an ember flash (2.6) and a puff thrown along the blow (4 billows 3, soot, ember-lit), **a little smoke
  ring** popping off it (r 0.9 to 3, rolling 6, 11 sheets of 2.5, an ember ring on its inner edge), 8 sparks; the hand
  smoulders 0.6 s. Punch light.
- **The finisher kick** (x1.35): a bigger ring (14 sheets), 16 sparks, **a rolling front to r 7.5** low round the
  front with embers riding it, soot (r 3.5) and coals. Punch skill.

### On a fighter Smoke hits (`hit`, every kind of move)

Smoke **bursts onto the body and clings**: an ember flash (2.4, x the tier: light 1, skill 1.25, heavy 1.5, finisher
1.6, ultimate 2.2), billows engulfing the chest (4 to 8, 3.2 x tier) with soot and ember-lit smoke, sparks spraying
off, **soot over the body** (a dark Highlight fading over 0.7 to 0.9 s), **smoke curling up off it** (wisps off random
parts every 0.06 s for 1.1 to 1.5 s), and **the victim coughs a puff** out of the head at 0.22 (the clinging smoke and
the cough once per victim per 0.6 s: an area's pulses hit the same fighters every 0.2 s). Heavy and up roll a ring of
smoke out round the feet (to r 3.5 x tier) with embers riding it; ultimates also blow a column of smoke up off the
body. The victim's own screen shakes and dims with soot.

### Server effects (`effect`)

- **phase** (a hit passes through the Smoke user): **the body dissolves into smoke** for 0.34 s (hidden on every
  client): a billow blows off every body part away from the chest (a puff in the body's shape breaking apart), soot, a
  smoke ring puffs out flat round the chest (r 0.8 to 4.2), 8 sparks; at 0.2 the smoke is drawn back in (r 3.2) and at
  0.34 the body is solid again, the haze fading off it.
- Smoke has no projectiles (no `flies`/`flight`), no blink, shield or heal.

## 3. BEATS (for the sound lead)

Smoke's voice: deep whooshing billows and soft heavy *whumps* of air, the roar of a fire's draught, crackling and
popping embers, hissing, choking coughs and sputters, a low rumbling smoulder; the titan's breath (a deep, airy
groan), heavy earth-shaking impacts muffled by smoke. Never bright fire whooshes or flame roars, never water, never
synth.

```json
{"move":"smoke_fist","beats":[
 {"at":0.0,"event":"charge","strength":2,"note":"a breathy inward suck of air into the fist, embers crackling, a low smoulder rumble rising"},
 {"at":0.14,"event":"charge","strength":1,"note":"the haymaker's swing: a heavy smoky whoosh across the front"},
 {"at":"Hit","event":"release","strength":2,"note":"blast one (0.30): a deep cannon WHUMP of air, a puff of smoke bursting, ember pops"},
 {"at":0.4,"event":"release","strength":3,"note":"blast two: a bigger, deeper cannon whump with a rushing roar of smoke sweeping off to the right (the follow-through's fan)"},
 {"at":0.5,"event":"impact","strength":3,"note":"the far end bursts (13.5 out): a heavy muffled boom, smoke rolling out with a whoosh, embers crackling"},
 {"at":0.6,"event":"aftermath","strength":1,"seconds":2.8,"note":"smoke hissing and curling, embers ticking and crackling, a fading smoulder"}]}
```

```json
{"move":"smoke_screen","beats":[
 {"at":0.0,"event":"charge","strength":2,"note":"a swirling rush of smoke coiling up (a rising whirl of air), crackling embers, an intake of breath"},
 {"at":"Hit","event":"release","strength":3,"note":"the burst (0.30): a huge soft WHOOMPH, a rolling roar of smoke billowing out in every direction, one deep boom"},
 {"at":0.3,"event":"loop-start","strength":2,"note":"inside the dome: a low churning rumble of smoke, muffled, with embers crackling and hiss (a bed until 2.5)"},
 {"at":2.5,"event":"loop-end","strength":1,"note":"the churn fades"},
 {"at":2.5,"event":"aftermath","strength":1,"seconds":3.0,"note":"the smoke thinning: soft hiss and the odd ember pop, fading out"}]}
```

```json
{"move":"choking_fog","beats":[
 {"at":0.0,"event":"charge","strength":2,"note":"a low creeping hiss as smoke seeps out of the ground at the aim, embers crackling, a breathy gather in the palm"},
 {"at":"Hit","event":"release","strength":2,"note":"the sweep (0.30): a long airy whoosh, the bank flooding out with a heavy rolling whump"},
 {"at":0.3,"event":"loop-start","strength":1,"note":"the bank's bed: a low choking, rasping churn with hiss and ember crackle (until 3.0)"},
 {"at":0.32,"event":"charge","strength":1,"note":"tendrils rising: a sinister breathy swirl, rising in pitch"},
 {"at":"pulses","event":"pulse","strength":2,"note":"every pulse a cough: a sharp sputtering COUGH of smoke spat up with ember pops (0.30, 0.50, 0.70)"},
 {"at":0.9,"event":"impact","strength":2,"note":"the last pulse: a big hacking cough and a heavy whump, smoke rolling out"},
 {"at":3.0,"event":"loop-end","strength":1,"note":"the bank's bed fades"},
 {"at":3.0,"event":"aftermath","strength":1,"seconds":3.5,"note":"the fog thinning: faint hiss and smoulder"}]}
```

```json
{"move":"smog_titan","beats":[
 {"at":0.0,"event":"charge","strength":3,"note":"the riser: a deep rumbling draught, smoke roaring up into the fist, the ground hissing, building to 1.0"},
 {"at":0.12,"event":"charge","strength":3,"note":"the titan rising out of the ground: a huge swelling roar of smoke, a deep airy groan like a giant breath"},
 {"at":0.42,"event":"pulse","strength":2,"note":"its core ignites: a deep fiery thump and a crackle"},
 {"at":0.5,"event":"pulse","strength":2,"note":"its eyes open: a low menacing huff, two ember flares"},
 {"at":0.92,"event":"charge","strength":2,"note":"it rears its fist back: a deep inhale; a split second of near-silence"},
 {"at":"Hit","event":"impact","strength":3,"note":"smash one (1.00): ONE DEEP BOOM, the ground cracking, smoke blasting out in a rolling roar, embers spraying"},
 {"at":1.2,"event":"impact","strength":3,"note":"smash two: a second heavy boom, pitched a little higher"},
 {"at":1.4,"event":"impact","strength":3,"note":"the crash: the biggest, deepest boom, a massive rolling roar of smoke, rocks clattering down"},
 {"at":1.5,"event":"aftermath","strength":2,"seconds":5.0,"note":"a long tail: smog rumbling and hissing, embers crackling, a last low groan as the eyes go out (about 2.6), fading over 5 s"}]}
```

```json
{"move":"smoke_ride","beats":[
 {"at":0.0,"event":"charge","strength":1,"note":"the body hissing into smoke, embers crackling"},
 {"at":"Move","event":"hide-start","strength":2,"note":"the body bursts into smoke (0.30): a soft heavy whump and a swirl of air"},
 {"at":0.3,"event":"loop-start","strength":2,"note":"the ride loop: a rushing, swirling smoky whoosh with ember crackle (4 s)"},
 {"at":4.3,"event":"loop-end","strength":1,"note":"the rush stops"},
 {"at":4.3,"event":"hide-end","strength":2,"note":"the smoke pulls back into the body: an inward suck of air and a puff"},
 {"at":4.4,"event":"aftermath","strength":1,"seconds":1.5,"note":"a little hiss and crackle fading"}]}
```

```json
{"move":"m1_1","beats":[
 {"at":0.0,"event":"charge","strength":1,"note":"a short smoky hiss off the fist"},
 {"at":"Hit","event":"release","strength":1,"note":"the hook (0.167): a punchy puff of smoke (a soft pop of air) with an ember crackle, pitched highest of the four"},
 {"at":0.3,"event":"aftermath","strength":1,"seconds":0.8,"note":"a hiss of smoke curling off the fist"}]}
```

```json
{"move":"m1_2","beats":[
 {"at":0.0,"event":"charge","strength":1,"note":"a short smoky hiss"},
 {"at":"Hit","event":"release","strength":1,"note":"the cross (0.167): a heavier puff, a little lower"},
 {"at":0.3,"event":"aftermath","strength":1,"seconds":0.8,"note":"a hiss of smoke"}]}
```

```json
{"move":"m1_3","beats":[
 {"at":0.0,"event":"charge","strength":1,"note":"a short smoky hiss"},
 {"at":"Hit","event":"release","strength":1,"note":"the uppercut (0.167): a rising puff of smoke, lower again"},
 {"at":0.3,"event":"aftermath","strength":1,"seconds":0.8,"note":"a hiss of smoke"}]}
```

```json
{"move":"m1_4","beats":[
 {"at":0.0,"event":"charge","strength":1,"note":"smoke hissing off the foot"},
 {"at":"Hit","event":"release","strength":2,"note":"the finisher kick (0.233): a sweeping whoosh of smoke, a bigger cannon puff and one deep thump, embers popping"},
 {"at":0.35,"event":"aftermath","strength":1,"seconds":2.0,"note":"smoke rolling and hissing, coals ticking"}]}
```

```json
{"move":"hit","beats":[
 {"at":0.0,"event":"impact","strength":2,"note":"smoke bursting onto the body: a soft heavy whump and a crackle of embers (louder for heavy and ultimate tiers)"},
 {"at":0.22,"event":"pulse","strength":1,"note":"the victim coughs: a short choking cough of smoke"},
 {"at":0.3,"event":"aftermath","strength":1,"seconds":1.2,"note":"smoke hissing off the body"}]}
```

```json
{"move":"phase","beats":[
 {"at":0.0,"event":"hide-start","strength":2,"note":"the blow passes through smoke: a hollow whoosh, no thud, the body puffing apart"},
 {"at":0.2,"event":"charge","strength":1,"note":"the smoke sucked back in (a quick inhale)"},
 {"at":0.34,"event":"hide-end","strength":1,"note":"the body solid again: a soft puff"}]}
```

## 4. CAPTURES

Game camera (12 back, 4 up), sand floor, `art/vfx/review.py` frames (the clips' 60 fps frames). Sheets in
`art/vfx/out/review/`. The review runs the cast alone (no sounds, no server effects; shake, FOV kicks and impact
frames are off). `hit` and `phase` are a scratch script reusing review.py's setup (a stand-in cloned from the
character 13 ahead and 5 to the right, anchored, so the caster doesn't hide it; phase on the character itself).

| Move | Sheet | Frames |
| --- | --- | --- |
| Z Smoke Fist | `smoke_z_r4_game.png` | 0, 14, 18, 22, 26, 30, 36, 44, 52, 70, 110 |
| X Smoke Screen | `smoke_x_r5_game.png` | 0, 10, 16, 18, 21, 26, 34, 48, 70, 110, 170, 240 |
| C Choking Fog | `smoke_c_r5_game.png` | 0, 12, 18, 22, 27, 33, 42, 48, 54, 66, 100, 170 |
| V Smog Titan | `smoke_v_r6_game.png` | 0, 24, 40, 52, 58, 60, 64, 70, 76, 84, 90, 100, 120, 170, 240, 320 |
| F Smoke Ride | `smoke_f_r3_game.png` | 0, 10, 16, 18, 22, 30, 60, 150, 258, 262, 270, 290 |
| M1 hit 1 (`--clip Fire_M1_1`) | `smoke_m1_1_r3_game.png` | 0, 4, 8, 10, 13, 18, 30 |
| M1 hit 4, the kick (`--clip Fire_M1_4`) | `smoke_m1_4_r3_game.png` | 0, 6, 11, 14, 17, 24, 40 |
| `hit()` heavy | `smoke_hit_heavy_r4_game.png` | t 0.03, 0.1, 0.25, 0.5, 0.9, 1.4 s |
| `phase` | `smoke_phase_r4_game.png` | t 0.02, 0.08, 0.16, 0.26, 0.36, 0.6 s |

### What the rounds changed

1. **First build:** the smoke read right (grey-violet billows, lit tops, hanging for seconds) but every carrier stream
   drew nothing: a ParticleEmitter's own `Rate` emitted one sheet in a second in the review session (see the notes),
   so the titan's body, the vortex, the tendrils and every trail were missing (the titan was two eyes and a core
   floating in the sky). Small lit billows (under about 2 studs at birth) read as pebbles and the ember-lit (orange)
   billows as solid orange rocks; semi-transparent soot read brown over the sand. The smoke rings and the far end
   bunched up on the caster; the dome's low ring rolled into the lens; the fog was a modest cloud; the titan's rolling
   fronts hung round the camera.
2. **Second build:** streams pumped with `Emit` on effect time (they hold in hitstop too); charges are soft curls of
   the smoke sheet with the heat as an additive glow; ember-lit smoke a warm grey; soot more violet; puffs start
   fuller; nothing thrown at the lens inside the dome; rolling fronts stop short of the lens. The titan appeared (a
   violet smoke giant with angry almond ember eyes and a burning core, one arm raised); the dome reads from inside; the
   ride hides the body and holds its cloud. Still wrong: the rings hid behind the caster's own body (too narrow from
   the camera behind), the fog was an 8-stud wall the tendrils vanished into, the titan's raised fist left the frame
   and its eye glows washed its head orange, its caster turned into an orange ball, the crash's fronts walled in the
   camera.
3. **Third build:** rings 13 to 17 across, climbing a little, the plume only to the sides, the far end at 13.5 (a ring
   now frames the caster's head from behind); the fog a low carpet with nine dark tendrils 12 to 16 tall (they stand
   out of it with their ember tips) and bigger coughs; the titan 0.9 tall and a stud further back, its raised fists
   lower, small eye glows (it now stands whole in the frame, eyes glaring), smaller crash fronts; ember glows flaring
   in the dome's walls; one clinging smoke a victim at a time. Left for the last pass: the titan's caster still wore
   a dark ball of smoke round the upper body (hiding the titan's legs), the rolling fronts showed hard floor cuts, the
   hit's ring rolled big billows at the lens.
4. **Fourth build:** the titan caster's charge smaller, the rolling fronts drawn toward the camera (zOffset) so the
   floor cuts them less, a smaller ring round a hit fighter's feet, the Smoke Fist's follow-through spraying a fan of
   smoke across the front to the right. After round 4 (not captured again): the titan's smog bank pulled 2 studs
   further back and narrowed to 34 (at 2.0 s its near edge still walled in the camera). Earlier rounds' sheets are
   kept for comparison (`smoke_*_r1/r2/r3_game.png`).
5. **The lead's check after round 4:** from about frame 90 to 120 the crash's smog filled the whole screen and the
   caster vanished for over a second, and at 170 to 240 the low smoke still showed hard straight floor cuts. Fixed in
   the shared sheet code, so every move has it: every sheet placed against this viewer's camera (none within 10,
   shrinking inside 14, throws turned away from it, nothing big on the line to the viewer's own fighter), low sheets
   raised 0.42 of their biggest size and never drifting down, ground bursts thrown up in a cone, the titan's bursts and
   fronts thrown and rolled out round the far side of the target, the smog bank pushed out to 9 past the aim. V, X and
   C recaptured (`_r5`); then big sheets shrink from further out (4 + 1.44 x size) and the caster's own smash ring is
   smaller (a 7-stud billow beside the caster still crowded the frame at 90), V recaptured (`_r6`): the caster is in
   view in every frame, the crash's smoke stays behind and round the target, and the bank hangs clean past it.

### Notes for the lead

- No shared file was changed. Smoke has no projectiles (no `flies`/`flight`); its only server effect is `phase`.
- **`FX.stream`'s `Rate` emitted one sheet per stream in a second** in the review's Play session (Client, run through
  the MCP), at `FX.setTimeScale(0.08)` and again at `FX.setTimeScale(1)` (scratchpad test `smoke/streamtest*.luau`:
  three streams at 16 a second, one sheet each after a second). I didn't find the cause; any Art that draws with
  `FX.stream` may look empty in review captures and should be checked in play. Smoke pumps its emitters itself
  (`stream()` in the module: an emitter at Rate 0 driven by `Emit` from a ticker on effect time, so it also holds in
  hitstop); a shared version in FX would cover everyone.
- The Smoke Ride hides the body for the ride (`ArtKit.hide`), so AnimController's `smoke_ride = Tide_SurfLoop` ride
  clip plays under a hidden body; it can be dropped (the clip owner said so too).
