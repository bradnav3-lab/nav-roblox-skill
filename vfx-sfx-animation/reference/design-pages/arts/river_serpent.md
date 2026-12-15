# River Serpent: the Art (Arts overhaul, 2026-11-09)

Owner: the River Serpent session. Code: `src/client/Arts/RiverSerpent.luau` (drawn with `ArtKit`). Brief:
`docs/ARTS_OVERHAUL.md`. Element water, rare, Pact. Server effects: `transform` and `form_end` (PactForms draws them).
The transformation and the 43-stud creature are `src/client/PactForms.luau` (the forms owner's); this module calls it.

## 1. Concept: the living river

River Serpent is **clear river water that is alive**. Not the sea (Tide's candy-blue glass), not the deep (Abyss's black
water lit from inside), not a storm (Tempest's slate water, rain and lightning): a bright, sunlit, teal river, clean
enough to see through, with a pearl sheen running along it and white foam where it breaks. Everything it makes **is a
serpent of that water**: a glass head with glowing pearl eyes and whiskers on a body that follows the path its head swam,
an S-wave rolling down it. It **coils** before it acts (round the body, round the target, round the dash), **strikes**
head first, and **flows** (S-curves, spirals, never a straight line). Where it touches the ground the ground turns to
river: wet sand, rings of ripples spreading out of every strike, sunlight glinting on the water. Its treasure is the
**river's pearl**, the dragon's pearl of the old stories: a glowing pearl in a clear glass skin that swells in the palm
for the volley, glows in the eye of the whirlpool, and floats ahead of the swimming serpent.

**Palette** (River Serpent's own; the module ignores `FXTemplates.PALETTES.river_serpent`, which PactForms still uses
for the creature, close kin to this one):

| Name | Hex | Where |
| --- | --- | --- |
| PEARL | `#F4FFFC` | white-hot for a frame or two (flares), the pearl's core, the eyes, the sheen streaming along every body |
| JADE | `#45F5D3` | the river's light, the Art's hot colour: glow shells round the heads, eye halos, rings, ripples of light |
| RIVER | `#22C2BE` | the water itself: teal glass bodies, heads, wave walls, the spout |
| SHALLOW | `#8EF2E2` | thin water: drops, ground ripples (glass), the pearl's skin |
| CURRENT | `#1386A6` | deeper water: the whirlpool's eye |
| FOAM | `#E8FFF9` | foam and spray (the soft mist sheet) |
| CROWN | SHALLOW 55% + FOAM 45% | crown splashes: foam-white glass with the river's tint |
| SUN | `#FFF0C2` | sunlight glinting on wet ground (tiny warm sparks) |

**Materials:** Glass in RIVER for every body of water (`WaterFX.body`, t 0.24, falling and splashing for real, a PEARL
highlight streaming along it); the wave sheet (`WaterFX.sheet`, RIVER glass) for walls of water (no other Art uses it);
the Art kit's `ak_head` in RIVER glass inside a JADE Neon glow shell for every serpent's head, PEARL Neon eyes with JADE
halos, JADE Neon whiskers; `ak_ripple` (JADE Neon or SHALLOW glass) for ripples, lying on the ground or standing across a
strike; Neon for light only (flares, rings, the pearl); real drops, crowns and wet patches (`WaterFX`); the soft mist
sheet tinted FOAM is the only flat piece.

**Shape language:** serpents with heads (always the head first), coils and corkscrews, S-curves, concentric ripples, the
pearl (a sphere in a glass skin with a ring of light rolling round it), walls of water that peel up and curl over,
spouts. No fangs or jaws (Abyss), no clouds, rain or bolts (Tempest), no bubbles (Bubble), no flames.

**Motion signature:** *coil, strike, flow, ripple.* It winds up round something, lunges head first on the hit frame,
everything after it flows in S-curves, and the ground keeps rippling after it is gone.

**What no other Art looks like:** its effects are animals (every move has a serpent's head with eyes looking where it
goes); its water is bright, clear and teal with a pearl sheen; its shockwave is a ripple; its aftermath is a calm river
(wet ground, spreading ripples, sunlight glinting), never a crater, scorch or murk.

**Kit pieces:** `ak_head` (every serpent), `ak_ripple`, `ak_torus` (rings, the pearl's band, the whirlpool's rim); every
one has a fallback (`orb`, `ring`), so nothing turns into a placeholder ball. The wave sheet falls back to glass streams.

**Studio lessons (2026-11-09, three capture rounds):** crowns at the fighter's feet (the dash's kick-back, the swim's
lift-off) and crowns in the air (M1 contacts, hits, the volley's impacts) read as glass bowls round the body: crowns now
only land on the ground, and a strike bursts into streams of water flung out of it; a clear glass skin round every flash
read as a bubble round the fighter or the victim (gone). The dash serpent's head seen from behind read as a glass
crystal: it corkscrews round the diving fighter now, so its side shows and the body it trails coils round the path. The
whirlpool's walls stood tangent like a jelly cake, then low like a glass dome, then as a pinwheel read as a heap of glass
shards: the swirl now reads first, on the ground (foam and water arms winding in to a dark eye, turning fast, under
everything), and the wall is one curved sheet of overlapping tangent waves leaning in, low on the near side, with arcs of
water and foam racing round its crest and spray flung off along the turn; drawn 1.3x the hit radius. The diver's body hung back through the camera before the head had swum (it pours out of the palms now);
the Air Swim's body hung into the ground when the rider didn't move (hovering, the serpent circles the rider now, on the
far side of the camera); the volley's recoil rings covered the shots leaving (smaller now).

## 2. Moves (numbers from `config/economy.json powers.river_serpent`; times in seconds from the cast)

Frame data (server, fixed): skills hit at 0.30, the V at 1.00. Camera: 12 back, 4 up (the review's game view is 3 right,
4 up, 10.5 back).

### The serpent (every move's building block)
A serpent is a `WaterFX.body` (RIVER glass, t 0.24, a PEARL sheen streaming along it) whose spine follows the path its
head swam (follow the leader by distance, so the body keeps its length; where the head hasn't been yet it hangs along a
given direction), an S-wave running down it (none at the neck). The head is the Art kit's `ak_head` in RIVER glass inside
a JADE Neon glow shell (1.13x; t 0.72, the hero serpents 0.6), two PEARL Neon eyes (0.12 x the head's length) with JADE
halos, and on the big ones two JADE whiskers trailing from the corners of the mouth, swaying. It faces the way it swims.
When it ends the body falls and splashes for real (WaterFX) and the head bursts into streams of water or hands over to
the move's strike. Sizes below are the head's length.

### Z: Serpent Dash (mobility, dash 28 over 0.30 to 0.55, 1 hit, soaked)
The fighter becomes the head of a water serpent: it rears up out of a pool at the feet, coils once round the body and
looms over it, then lunges with the dash, corkscrewing round the diving fighter so its body coils round the path behind,
walls of water peeling off both sides like a wake; past the end it unwinds and strikes into the ground.
- **Anticipation (0.00 to 0.30).** The body charges jade. A pool spreads under the feet (wet r 5, a glass ripple r 1 to
  7.5) and a JADE ring collapses onto it (r 6.5 to 1.2): the river drawn in; two small crowns spurt out of it (0.12,
  0.20). From 0.02 **the serpent rears**: up out of the pool behind-left, once round the body (r 2.6 to 1.6), its head
  (4.2) rising to 4.2 above the root, behind the fighter's head, drawn back 1.2 for the strike from 0.20; body 1.2 thick,
  26 long, its tail in the pool.
- **Release (0.30).** The head swoops down (0.05 s) into a **corkscrew** round the diving fighter: 2.6 ahead of the root,
  2.3 round a line 1 above it, two turns over the dash, so the body coils round the path behind (a flat dive is seen
  end-on from behind: rings round the fighter read where a straight body hides behind it); the head grows to 6.8, the
  body to 2.4. At the start: a JADE ring standing across the line at the hands (r 1.2 to 6.5), a flare (3.2), 16 drops
  kicked back, a ripple (r 1.5 to 11). Punch: skill.
- **The wake (0.35, 0.44).** Two pairs of walls of water (the wave sheet, 15 wide, 4.8 tall, 0.8 s) peel up 1.6 out on
  both sides of the path as the serpent passes and break outward; ripples (r 1 to 6.5) and wet patches are left every 7
  studs as the head passes.
- **Strike (0.62).** Past the end it unwinds and lunges 6 on and 4 down into the ground and bursts: a crown (6.2), a flare
  (6.5), a JADE ring standing face-on (r 1.5 to 9.5), ripples (glass r 2 to 13, jade r 1.5 to 11), a spout (9 tall, 2.6
  thick), 24 drops, wet r 6, mist. Punch: heavy. Its body falls along the path for real.
- **Aftermath (0.72 to 2.4, wet to 5).** Four glass ripples spread slowly down the trail (r 1 to 7, 1.6 s, staggered),
  the river settling with late spurts down it (crowns 2.2 at 0.98, 1.12, 1.26), mist, sunlight glinting on the wet trail
  for 1.6 s.
- In the Pact form the creature is the serpent (PactForms acts the surge): the pool, the wake (x1.6), the ripples and a
  bigger strike at its mouth (crown 8, spout 13, ring 14).

### X: Coil Volley (projectile x4 at 0.30, 0.42, 0.54, 0.66, speed 130, range 80, radius 3, soaked)
Four water serpents rise out of the ground and coil round the body, faster and faster, gather round the striking palm
where the river's pearl swells, and uncoil off it one by one; each flies weaving in its own plane, carrying a pearl in its
jaws, and bursts where it lands.
- **Anticipation (0.00 to 0.30).** The body charges. A pool at the feet (wet r 4.5, glass ripple r 1 to 6.5) with a ring of
  water circling it (r 3.4) until the last shot. **Four serpents** (heads 2.2, bodies 0.75 thick, 6.5 long) rise out of
  the ground and spiral up round the body (r 2.5, accelerating from 6 to about 12 rad/s), then from 0.16 gather round the
  striking palm, circling it tight. From 0.10 **the pearl** swells in the palm (0.95: a PEARL core in a SHALLOW glass skin,
  a JADE glow, a ring rolling round it) and stays through the volley.
- **Release (each shot).** One coil vanishes into the shot; at the palm (kept small: the shots leave right through it on
  screen): a crown thrown forward (1.9), a JADE ring across the aim (r 0.8 to 2.4, the last 3.6), a small standing ripple
  (to r 2), a flare (2.6), 8 drops. Punch: skill (first), light.
- **Flight.** A serpent: head 4.8 with a pearl in its jaws (a bright point that reads far down the line), body 1.9 thick
  and 16 long, grown out of the palm over 0.12 s. A shot flying straight away from the camera behind stays on one spot
  of the screen, right behind the palm, so each serpent **swings wide out of the palm to its own side** (right, left,
  up-right, up-left for shots 1 to 4: about 3.9 studs out at 0.1 s), then weaves back across the line onto the shot,
  narrowing as it goes (16 rad/s, the swing shrinking to a quarter by 0.45 s): the four fan out and braid. The server's
  hit is the carrier's; this is only where the water swims round it. Drops fall off it.
- **Impact.** The head slams in and bursts into six streams of water flung out of the point (6 long, 0.8 thick, arcing
  and falling for real), a flare (5.2), a JADE ring and a ripple standing face-on (r 1 to 8, 0.8 to 5.5), 18 drops; on
  the ground: ripples (jade r 1.5 to 10, glass r 1 to 8), a spout (6.5 tall), wet r 4.5; mist. Punch: light. Its body
  falls for real.
- **Aftermath (to about 2 s).** The wet patch, the spreading ripple, drips.
- In the form the coils circle the creature's mouth (r 4) and fly from it, x1.5.

### C: Whirlpool (area r 14 at the aim, range 40, 4 pulses at 0.30, 0.50, 0.70, 0.90, pull 8, soaked)
A serpent is thrown high over the field and dives head first into the aim; the ground turns to river and **swirls**:
arms of foam and water wind in to a dark sinking eye, turning faster and faster; on the hit a **curved wall of water**
rises round it, leaning in over the eye and turning, foam racing round its crest and spray flung off it along the turn;
the river's pearl glows over the eye and the serpent circles inside, leaping out and diving; on the last pulse it bursts
up out of the eye riding a geyser, the wall is thrown outward, and it dives back. **Drawn 1.3x the hit radius** (18.2
studs: the server's area stays 14) so the whirlpool fills the frame from the camera behind.
- **Anticipation (0.00 to 0.30).** The body charges. At the aim the ground turns to river (wet r 18 for 7 s, a glass ripple
  to r 19, a JADE ring closing onto the rim) and spurts twice (0.16, 0.23). From 0.05 **the swirl** (first, so it reads
  before the wall and through it): three arms of foam light (PEARL-jade Neon, 1.3 thick at the rim tapering to 0.5) on
  three low glass streams of water (2.3 thick), winding in 1.2 turns from the rim (spreading from r 6 to 17.3 in 0.3 s)
  to the eye, wound against the turn so they seem to pour inward, turning faster and faster (2.5 rad/s rising to about
  8 by the geyser); the pool's surface under them (the river's ripple disc in glass, r 17.3); **the eye** opens at the
  heart: a dark disc of deep water (`#0A4F73` glass, r 4.6) with its own ripples turning, JADE rings drawn down into it
  every 0.13 s (r 6 to 0.6). Water rises off the raised palms. From 0.08 **the diver** (head 5, body 1.6 to 2.2 thick,
  24 long, whiskers, poured out of the palms) is thrown up to 13 above the halfway point and dives head first into the
  eye at the hit (the creature's mouth throws it in the form).
- **Release (0.30, pulse 1).** It hits the heart: a crown (7), a flare (8), a JADE ring racing out (r 2 to 21), a ripple (to
  r 19), 24 drops. Punch: heavy. **The wall rises**: nine wave sheets standing tangent to the circle and overlapping
  (1.3x the chord) make one curved wall of water round the eye (RIVER glass t 0.42, every other sheet a shade deeper),
  foot at r 15.7, leaning in over the eye (0.3 of its height), rising to 11 in 0.22 s on the far side (the near side a
  low lip, 12%, so the heart shows over it), turning round the heart (2.4 rad/s, speeding up). **Three arcs of water**
  race round along its crest at 1.45x the wall's turn (each 1.5 radians long, 2.1 thick, the pearl sheen on them) with a
  line of foam light along each (0.6 thick); **spray** is flung off their heads along the turn (stretched drops read as
  streaks, every 0.045 s) and a stream of water every 0.16 s. **The pearl** floats 6.5 over the eye (2.8); a JADE rim
  turns at the wall's foot. The serpent circles inside (r 0.55 of the wall), leaping up out of the water (to 9) and
  diving.
- **Pulses 2 and 3 (0.50, 0.70).** The wall tightens (r 15.7 to 14.1 to 12.5) and rises (+1.2 each); the serpent sweeps into
  the heart; a crown (5), a flare (5), a JADE ring collapsing in over the ground (r 18 to 2: the pull), 12 drops, spray
  crowns at the wall's foot. Punch: skill.
- **Pulse 4 (0.90).** **The geyser**: a spout 24 tall and 6 thick bursts out of the eye with the serpent riding it up to
  15, over the top and back down (by 1.5); a crown (9), a flare (11), JADE rings (r 2 to 24 over the ground, a PEARL one
  6 up), ripples (to r 26), 34 drops, mist; the wall is thrown outward and falls (0.4 s), the crest arcs fall as real
  water (1.2), spray crowns all round the rim. Punch: heavy.
- **Aftermath (1.15 to about 3.8).** The geyser rains back down for 1.3 s; the swirl winds down (its turn easing off over
  0.8 s) and fades by 2.9, the eye closing; three slow ripple rings turn over the pool for 2.4 s; mist; sunlight glints on
  the water; the wet disc dries over 7 s.

### V: Serpent Form (self, transform, rooted)
`PactForms.transformCast(c)` draws it (the forms owner's): out of the form, the charge (water swallows the caster in a
rising vortex, the world dims) and on 1.00 the release (a flash, a geyser, the 43-stud River Serpent bursting out with a
roar and a shockwave; the rider hidden); in the form, the way out (the creature winds up and dissolves into falling water,
the rider steps out). The server's `transform` and `form_end` effects go to `PactForms.formEffect`. If PactForms is
missing, a stand-in: a jade charge, then a flare, a crown and a spout. While formed, `ArtKit.hand` points at the
creature's mouth, so Z, X, C and F come off the creature (see each move).

### F: Air Swim (mobility, flight 5 s at x1.4 from 0.30)
Lift-off on a geyser; then the fighter swims through the air on the neck of a serpent of water, its head out ahead
chasing the river's pearl, its body trailing back along the path with the swim wave rolling down it; hovering, it circles
the rider so its body keeps coiling round them. At the end it dives forward and bursts.
- **Anticipation (0.00 to 0.30).** The body charges. A pool (wet r 5, glass ripple r 1 to 7); two thin streams wind up
  round the legs and waist.
- **Lift-off (0.30).** A spout bursts under the fighter (10 tall, 3.4 thick), ripples (jade r 1.5 to 11, glass r 1 to 8),
  a JADE ring (r 1 to 9), 22 drops. Punch: skill.
- **The swim (0.30 to 5.30).** The serpent (head 5.2, whiskers, glow 0.6; body 2.3 thick, 24 long, waves 1.8 at 7 rad/s):
  swimming, its neck is 3.2 ahead of the rider and 0.9 up, weaving 1.8 to each side (its profile shows from behind), the
  body trailing back along the path; hovering, it circles the rider (r 4.2, rising and dipping). The pearl (1) bobs 4.2
  ahead of its snout. Drops fall off the body (every 0.1 s), mist off the tail (0.18 s), the ground ripples under it
  when it swims within 12 studs of it.
- **End (5.30).** It dives forward and down and bursts: a crown, a flare (5.5), a JADE ring (r 1.2 to 8), 22 drops, a
  ripple and wet ground when it is near the ground. Punch: light. Its body falls as rain.
- In the form the creature swims itself (PactForms): the lift-off spout (x1.6) and drips off it for the ride.

### M1 chain (Water_M1_1 to 4; hits at 0.167, 0.167, 0.167, 0.233)
Every hit is **a serpent's strike**: water corkscrews round the striking hand along its whole swing (a `WaterFX.body`
0.85 thick winding round the hand's path: the coil), and a little serpent lunges out from behind the shoulder to the
contact and bursts there.
- **1 (left hand) and 2 (right hand):** a serpent (head 2.8 to 2.9, body 1 thick, 6 long) bows out to its side from
  behind the shoulder and strikes 5.4 out, 4 to the left (1) or 2.4 to the right (2) and 1 up (beside the head, where
  the camera behind sees it). On contact the head bursts into four streams flung out of the point (3.6 long, 0.5 thick,
  arcing and falling), a flare (3.2), a JADE ring and a ripple standing face-on (r 0.8 to 3.8, 0.5 to 3), 8 drops. Punch:
  light.
- **3 (right palm sweep):** the serpent swings across the front right to left (r 3 to 6.6) and bursts at the far left.
- **4 (both palms, finisher):** two serpents twist round each other out to 7 ahead and 1.7 up (past the body's outline)
  and burst together: six streams flung out (5.5 long, 0.7 thick), a flare (5), a ring (r 0.8 to 7) and a ripple (to 5)
  standing face-on, 16 drops, a spout under it (6.5 tall), a ground ripple (r 1 to 8), wet, mist. Punch: skill.
- In the form the strikes come out of the creature's mouth, 8 ahead of it, x1.6.

### hit (every hit River Serpent lands, sized by tier: light 1, skill 1.2, heavy 1.45, finisher 1.65, ultimate 2.2)
On the victim: the strike bursts into streams of water flung off the body toward the camera (3, five from heavy up;
3.2 x tier long), a flare (2.2 x tier), a JADE ripple standing across it (to 3 x tier), drops; **the river grips them**:
a serpent of water (two from heavy up, with glowing eyes; head 2 x tier, body 0.75 x tier thick) coils 1.6 times up
round the body in 0.36 s, squeezing in, and bursts into streams; drips run off the soaked body for 0.9 s; heavy and up
leave a wet patch and a ripple under them; the ultimate's lift them on a spout (10 tall) with a JADE ring round them.

### effect
`transform` and `form_end` go to `PactForms.formEffect` (it draws the burst or the dissolve unless the fighter's cast
already did); anything else returns false (the generic look draws it). Serpent Dash is a dash, not a blink.

## 3. BEATS (for the sound lead: living river water, never another Art's take)

River Serpent's voice: a clear, fast river. Rushing and streaming water, liquid whooshes that sound like a body of water
moving through the air, crisp splashes and slaps, spouts gushing up, surf peeling and breaking, water raining back and
pattering, gentle lapping in the aftermath, and for the serpents a wet hiss (water spraying through teeth), never a
monster roar outside the form. Bright and lively, never deep and muffled (that is Abyss), never wind, rain or thunder
(Tempest), never bubbles (Bubble). No synth.

```json
{"move":"serpent_dash","beats":[
 {"at":0.0,"event":"charge","strength":2,"note":"the river wells up at the feet: a quick gurgling swirl rising, water pooling"},
 {"at":0.02,"event":"charge","strength":2,"note":"the serpent rears up round the body: a stream climbing and coiling, a wet hiss as its head looms"},
 {"at":0.12,"event":"pulse","strength":1,"note":"small spurts out of the pool at 0.12 and 0.20: light plops"},
 {"at":"Hit","event":"release","strength":2,"note":"the lunge: a big liquid whoosh tearing forward, a gush of water kicked back off the start"},
 {"at":"Hit","event":"loop-start","strength":2,"note":"the coiling body rushing past for the dash: a torrent streaming, to 0.55"},
 {"at":0.35,"event":"pulse","strength":2,"note":"the wake walls peel up and break either side: rolling surf crashing (0.35 and 0.44)"},
 {"at":0.55,"event":"loop-end","strength":1,"note":"the torrent cut off as it unwinds"},
 {"at":0.62,"event":"impact","strength":3,"note":"the strike: the head bites into the ground ahead and bursts: a heavy slap-splash and a spout gushing up"},
 {"at":0.72,"event":"aftermath","strength":1,"seconds":2.4,"note":"water falling back along the trail, drips, a soft fizz as the sand drinks it"}]}
```

```json
{"move":"coil_volley","beats":[
 {"at":0.0,"event":"charge","strength":2,"note":"four streams rise out of the ground and coil round the body: rushing water circling, faster and faster"},
 {"at":0.1,"event":"charge","strength":1,"note":"the pearl swells in the palm: a bright trickle tightening into a steady pour"},
 {"at":"Hit","event":"release","strength":2,"note":"shot 1 (0.30): a sharp liquid crack-whoosh off the palm, the serpent launching"},
 {"at":0.42,"event":"release","strength":2,"note":"shot 2, pitched up a step"},
 {"at":0.54,"event":"release","strength":2,"note":"shot 3, up again"},
 {"at":0.66,"event":"release","strength":2,"note":"shot 4 (the last, the biggest kick)"},
 {"at":"Hit","event":"loop-start","strength":1,"note":"travel loop on each shot: a streaming hiss of water weaving through the air"},
 {"at":0.52,"event":"impact","strength":2,"note":"each shot lands (shown at 28 studs): a punchy splash with a short slap and a spurt, water raining back"},
 {"at":0.7,"event":"aftermath","strength":1,"seconds":2.0,"note":"drips and pattering where they burst"}]}
```

```json
{"move":"whirlpool","beats":[
 {"at":0.0,"event":"charge","strength":2,"note":"the ground at the aim turns to river: a gurgling well opening, water rushing in"},
 {"at":0.05,"event":"loop-start","strength":2,"note":"the swirl on the ground: a draining gurgle and a fast circling rush, speeding up toward the geyser (to about 2.9)"},
 {"at":0.08,"event":"charge","strength":2,"note":"a serpent is thrown high from the raised palms: a rising rush of water arcing over"},
 {"at":"Hit","event":"release","strength":3,"note":"pulse 1: it dives head first into the heart: a deep plunging splash, then the whirlpool spins up"},
 {"at":"Hit","event":"loop-start","strength":2,"note":"bed: a huge draining swirl, waves racing round and breaking, until 1.3"},
 {"at":0.5,"event":"pulse","strength":2,"note":"pulse 2: the serpent sweeps into the heart: a heavy slap and a suck of water"},
 {"at":0.7,"event":"pulse","strength":2,"note":"pulse 3: the same, a step higher"},
 {"at":0.9,"event":"impact","strength":3,"note":"pulse 4: the geyser: one deep whoomp and a column of water roaring up; the walls crash outward"},
 {"at":1.3,"event":"loop-end","strength":1,"note":"the wall's roar drains away; the ground swirl's gurgle winds down until 2.9"},
 {"at":1.5,"event":"land","strength":2,"note":"the serpent dives back under: a heavy splash"},
 {"at":1.15,"event":"aftermath","strength":1,"seconds":3.0,"note":"the geyser rains back down (pattering), then the pool laps and settles"}]}
```

```json
{"move":"serpent_form","beats":[
 {"at":0.0,"event":"charge","strength":3,"note":"(PactForms' transformation) water swallows the caster in a rising vortex: a roaring swirl building, a riser of rushing water"},
 {"at":"Hit","event":"release","strength":3,"note":"the geyser bursts and the River Serpent rears out of it: one deep boom, a huge splash and the serpent's roar"},
 {"at":1.2,"event":"aftermath","strength":2,"seconds":4.0,"note":"water raining off the creature, a low watery rumble as it settles into its hover"}]}
```

```json
{"move":"air_swim","beats":[
 {"at":0.0,"event":"charge","strength":1,"note":"water climbs the legs: a swirling trickle"},
 {"at":"Hit","event":"release","strength":2,"note":"lift-off: a geyser bursts under the fighter: a rushing upward gush"},
 {"at":"Hit","event":"loop-start","strength":2,"note":"the swim: a flowing river streaming alongside, gentle sloshing and drips, until 5.30"},
 {"at":5.3,"event":"loop-end","strength":1,"note":"the stream lets go"},
 {"at":5.3,"event":"impact","strength":2,"note":"the serpent dives and bursts: a splash"},
 {"at":5.4,"event":"aftermath","strength":1,"seconds":2.0,"note":"its body falls as rain: pattering"}]}
```

```json
{"move":"m1","beats":[
 {"at":0.03,"event":"charge","strength":1,"note":"hits 1 to 3: water corkscrews round the swinging hand: a short wet swish (each hit its own pitch)"},
 {"at":"Hit","event":"impact","strength":1,"note":"hits 1 to 3 (0.167): the little serpent strikes and bursts: a crisp splash-slap"},
 {"at":0.233,"event":"impact","strength":2,"note":"hit 4 (the finisher, 0.233): two serpents strike together: a bigger slap-splash and a spout"},
 {"at":0.3,"event":"aftermath","strength":1,"seconds":0.6,"note":"drips"}]}
```

```json
{"move":"hit","beats":[
 {"at":0.0,"event":"impact","strength":1,"note":"on the victim: a wet slap and a splash (light); heavier tiers add a squeezing gush as the coils wrap"},
 {"at":0.34,"event":"pulse","strength":1,"note":"the coils burst: a small splash"},
 {"at":0.4,"event":"aftermath","strength":1,"seconds":0.9,"note":"drips running off the soaked body"}]}
```

## 4. CAPTURES

Game camera (the review's game view: 3 right, 4 up, 10.5 back), sand floor, `art/vfx/review.py` frames (the clips' 60 fps
frames; skills hit at 18, the V at 60). Five Studio rounds on 2026-11-09 and a sixth for the Whirlpool on 2026-11-10; the sheets below are the last.

| Move | Sheet | Frames |
| --- | --- | --- |
| Z Serpent Dash | `art/vfx/out/review/river_serpent_z_game.png` | 0, 8, 14, 18, 20, 22, 24, 26, 30, 36, 44, 60, 100 (the review's body stays put: in game it dives with the serpent) |
| X Coil Volley | `art/vfx/out/review/river_serpent_x_game.png` | 0, 10, 16, 18, 20, 22, 24, 26, 30, 36, 60, 90 (the review flies one shot, to 28 studs: it lands at 31) |
| C Whirlpool | `art/vfx/out/review/river_serpent_c_game.png` | 0, 8, 14, 18, 22, 30, 36, 42, 48, 54, 58, 62, 70, 84, 110, 150 (a sixth round, 2026-11-10: the swirl and the curved wall) |
| V Serpent Form (PactForms) | `art/vfx/out/review/river_serpent_v_game.png` | 0, 20, 40, 55, 60, 66, 74, 90, 130, 200 (the review's fixed close camera; in game the form's camera stands back) |
| F Air Swim | `art/vfx/out/review/river_serpent_f_game.png` | 0, 10, 18, 30, 60, 90, 120, 150, 200, 240 (the review's body doesn't fly, so it shows the hover: the serpent circling the rider) |
| M1 1 to 4 | `art/vfx/out/review/river_serpent_m1_1_game.png` ... `river_serpent_m1_4_game.png` | 0, 6, 10, 14, 24 (4: 0, 8, 12, 14, 18, 26, 40) |
| hit (heavy left, ultimate right) | `art/vfx/out/review/river_serpent_hit_game.png` | t 0.04, 0.12, 0.25, 0.45, 0.8 s (stand-ins 12 studs out) |

The review runs the cast alone: no sounds, no server effects; shake, FOV kicks and impact frames are off. The hit sheet
calls `hit()` on two stand-in clones of the character.
