# Phoenix: the Sunfire Art (Arts overhaul, 2026-11-08)

Owner of record for the look: `src/client/Arts/Phoenix.luau`. The brief is `docs/ARTS_OVERHAUL.md` (section 2 is the
bar, section 3 the starting row: gold, orange, crimson, white-hot; VolumeFX fire, flame feathers, wings). Phoenix is a
fire Pact Art (legendary). Its V is the Phoenix Form, drawn by `PactForms` (the forms owner); everything else here is
this module's.

## 1. Concept

**A phoenix is a sun that dies and is reborn.** Every Phoenix move has the same three-beat motion signature:

1. **Unfurl.** Fire fans open from one point the way a wing or a tail opens: feathers splay out in arcs, a sun disc
   swells, talons slide out of the fingers.
2. **Blaze.** One frame of white-hot, then solar gold, with the crimson glow round it and the caster dark against it.
3. **Rise.** Nothing Phoenix makes falls. Feathers, embers and ash all drift *up* and burn out; burning patches send
   sparks upward; every aftermath ends with ash floating into the sky.

What no other Art looks like:

| Art | What it does | Phoenix instead |
| --- | --- | --- |
| Flame | orange tongues and cones shot straight down a line | feathers and wings that fan open, then rise |
| Lava | heavy, black-crusted, falls and pools | light, gold, everything climbs |
| Meteor | rocks falling out of a violet sky | fire climbing into a gold sky |
| Ghostfire | cyan-green wisps curling the wrong way | gold-crimson plumage, a sun disc |
| Smoke | grey-violet billows | ash only at the very end, warm grey, rising |

**The signature beat: the Sun Crest.** Phoenix skills open with a gold sun: a half see-through disc ringed by a thin
gold halo, a crimson ring and a crest of feather rays, swelling *beyond* the fighter during the charge (never between the
camera and the fighter), so the fighter reads as a dark silhouette against it (the reference shots' dark-against-bright),
and the move tears out of it on the release. **The whole bird:** the big moves (Rebirth, Ash Rise) put a pair of
feathered wings, a fanned tail and a sun behind the head on the fighter, so the silhouette on screen is a phoenix.

### Palette

| Name | Hex | Where |
| --- | --- | --- |
| Sun white | `#FFF4D6` | flashes only (one or two frames) and the smallest hearts |
| Solar gold | `#FFC83A` | spines, thin rings, ray tips, talons, the flight feather |
| Amber | `#FF9A1F` | the heart of every big feather, wing, tail plume and flame tongue |
| Phoenix orange | `#FF6A14` | the body of the fire, glow shells, the pillar |
| Crimson | `#D8152C` | glow shells, vanes, scars, ring tails |
| Scarlet | `#A30F26` | the dark rim round the bright wings (the reference shots' outlines) |
| Blood ember | `#5C0A16` | dark cores and the cooled scars (the dark inside the bright) |
| Ash | `#8C7B76` | the ash that rises at the end (soft smoke sheets) |

Ramps run gold, amber, orange, crimson, then blood ember as a piece cools; white is only for the flare frame. (The
first capture's lessons: Neon gold at t 0 reads as flat yellow paint, so gold is kept to thin and small pieces and the
big shapes are amber in half see-through shells; the rose accent read pink against the sky and is gone.)

### Materials and shapes

- **Neon** for every heart (amber and gold), half-see-through Neon (t 0.35 to 0.7) for the crimson and scarlet shells
  round them. **Glass** tinted orange for heat shimmer (the shimmer dome over a launch, the sun disc's lens).
  **VolumeFX** puffs for all moving fire and embers (half-see-through Neon balls, a brighter heart in each). Soft
  `fireSmoke` sheets only for the ash.
- **Shape language:** the feather (a long tapered vane with a gold spine: `ak_feather`), the fan (feathers spread in an
  arc), the wing (`ak_wing`: amber heart, crimson shell, scarlet rim, flickering), the tail (long plumes fanning down
  from the small of the back), the talon (three parallel curved claws: `ak_blade`; talons on the hand: `ak_horn`), the
  swoosh (`ak_slash` swept through a strike, facing the camera), the sun (a see-through disc, thin `ak_torus` halos and
  feather rays), the rising spiral (`ak_helix`, `ak_funnel`) and flame tongues (`ak_flame_a/b/c`, each in its own
  proportions) licking up off burning ground.
- **Ground shockwaves are the glowing `ring` decal** (two: gold to crimson, and a wider orange one behind); the 3D
  `ak_torus` rings stand up (across a line, behind a body) where they read as rings.
- **What not to draw** (the first two captures): big opaque balls (a 7-stud flare ball was a flat yellow disc), any torus
  lying on the ground at size (`ak_torus` and `ak_torus_fat` grow their band with their radius: a flat donut), see-through
  reds against the sky (they read pink: rims are a near-solid dark scarlet instead), glass pressure domes (a beige bubble
  round the fighter), anything between the camera and the fighter, aftermath pieces straight down the forward line (the
  body hides them and the camera sees them end-on), and dark ash (the smoke sheet is dark-banded: the ash is tinted light).
- **Constant motion:** rings race out on every impact, feathers spin as they rise, spirals turn, embers stream up, wings
  beat.
- **Camera-aware layering:** pieces that ring the caster are drawn fainter on the side between the viewer's camera and
  the caster, so the fighter stays a crisp silhouette and the far side blazes behind them (each viewer's own camera).

## 2. The moves

Times are seconds from the cast's start. Skills hit at 0.30 (clip frame 18 at 60 fps); the V at 1.00 (frame 60).
Sizes are studs. The camera sits about 12 back and 4 up; "facing the camera" means the piece's face is turned back
toward it (tilted up about 0.4 to 0.9).

### M1: Talon Strikes (Fire_M1_1..4; contact at 0.167, the kick at 0.233)

The four hits are left hook, right cross, left uppercut, right kick (the fire chain's clips).

- **Anticipation (from frame 1):** the striking hand or foot catches: a gold glow and three talons (`ak_horn`, 1.1
  long, curved) sliding out of it.
- **Trail:** every 0.022 s of the swing a burning plume is laid at the striking part, pointing back along its path
  (`ak_feather` 0.95 wide, 1.8 to 3 long, white-gold cooling to crimson, shrinking over 0.24 s) with a glow puff: a
  trail of plumage about 1 stud thick along the whole swing.
- **Release / impact (on contact):** a talon rake out beside the head where the camera sees it (three claws 4.8 long,
  0.6 thick, 0.6 apart, facing the camera; the hook rakes in from the left, the cross from the right, the uppercut
  stands up beside the head), a swoosh (`ak_slash`, 7.5 across, gold in an orange glow) swept through the strike in
  front of the chest, a 3 flare, five feathers flung off that spin and rise, a burst of fire puffs, a light beat.
- **Finisher (M1 4, the kick):** a wide low rake (8.5 across) and an 11-stud swoosh through the kick, a ring racing out
  across the line (r 1 to 6.5), a fan of eight feathers bursting in the plane facing the camera, a sun halo flash at
  the contact, a 4.2 flare, a skill-sized screen beat.
- **Aftermath (to 0.6 s):** sparks rise off the contact; the feathers burn out on the way up.

### Z: Phoenix Talon (melee r 11 w 8, three hits at 0.30 / 0.35 / 0.40)

*Three rakes of a phoenix's talons tear the air open in burning gold, the first tearing the sun apart, and out of the
last a phoenix of fire bursts and flies on down the line.*

- **Anticipation (0 to 0.30):** the body charges gold (`ArtKit.charge`). Three talons (`ak_horn` 1.8 long) slide out of
  the left hand and ride on it. **The Sun Crest** swells 4.2 ahead at chest height, beyond the fighter (r 0.5 to 2.7: a
  half see-through white-gold disc, a thin gold halo, a crimson ring, nine feather rays turning round the rim), so the
  fighter is a dark figure against it; it flashes white at 0.21. Sparks stream into the left hand from 5 studs round it;
  the ground under the feet warms (a scorch fading in, sparks rising).
- **Release 1 (0.30, the left claw):** the sun shatters (its disc gone in 0.08 s, its halo and rays thrown outward over
  0.28 s) into the first rake: three claws (`ak_blade`) 11 long, about 1 stud thick, 1.6 apart, 6 ahead at chest
  height, raked from upper left to lower right and facing the camera, each sweeping in through its last 25 degrees
  with a fading echo behind it and a white-hot edge for its first frames, gold cooling through orange to crimson by
  0.85 s; a 3.2 flare, four feathers flung along
  the swing, a burst of fire puffs, a skill beat.
- **Release 2 (0.35, the right claw):** the mirror rake, upper right to lower left, 7 ahead, a little higher.
- **Release 3 (0.40, the high claw):** the overhead rake: three claws 14 long, 1.3 thick, from 11 above the root down
  to the ground 8 ahead. Where the rakes cross: a 5 flare, a thin ring racing out across the line (axis forward, r 1 to
  10), a sunburst of 10 feathers (3 long) bursting in the plane facing the camera to r 7.5 and climbing, a column of fire
  puffs, a heavy beat. **The phantom phoenix:** out of the crossing point a bird of fire (wings 5.5 span beating every
  0.17 s, a three-plume tail, a burning body round a white-gold heart, fire streaming off it) climbs away up and out to
  the right (9 on, 6.5 up, 7.5 right in 0.5 s, clear of the claws: flown level it was lost behind them), then explodes
  into ten feathers with a 4 flare and a burst of fire (about 0.9 s).
- **Aftermath (0.5 to 3.0):** three claw scars raked across the ground ahead (15 long, 1.35 thick, 2.5 apart, centred 9.5
  ahead and running from far left to near right, so they cross the view instead of hiding behind the body): glowing
  grooves cooling from gold to blood ember over 2.7 s, six flame tongues (`ak_flame`, about 1.8 tall) burning along them for
  2.2 s with sparks climbing off them, a scorch with glowing cracks under them, ash rising from 0.5.

### X: Flame Feather (3 shots at 0.30 / 0.42 / 0.54, speed 160, range 100, r 3, hold to aim)

*A hand of three burning feathers fans open like a drawn wing, then each is hurled: a great golden feather flying
face-on, a wake of fire rings racing off it, bursting into a sunburst of flame where it lands.*

- **Anticipation (0 to 0.30):** three big feathers (5.4 long) unfurl out of the throwing hand like a hand of cards
  (fanned plus and minus 35 degrees), amber hearts in crimson shells, riding the hand and blazing white-gold just before
  the throw; a sun crest (r 2.2, eight rays) swells beyond the fighter, up and out past the throwing shoulder, so the
  throw is dark against it; sparks spiral into the hand; the body charges gold.
- **Release (0.30, 0.42, 0.54):** each throw takes one feather out of the fan: a 2.8 flare at the hand and fire puffs
  thrown after it (no rings at the hand: three throws' rings piled up round the fighter); the last throw a skill beat.
- **Flight (the shot itself, `flight`):** one great feather 8.4 long and 3 wide flying **face-on to the camera** (its
  face turned back along the flight, tip up), rocking as it goes, a close orange shell and an orange glow behind its
  gold heart (a wide crimson shell turned it red at range); two coils of fire winding round its path; a wake of fire
  rings (`ak_torus`, axis along the flight, r 1.6 to 5.4, every 0.07 s) racing off it; a trail of fire puffs that grows
  in after 0.1 s (so it never smears over the thrower); burning barbs shed off it that tumble and climb.
- **Impact:** the feather bursts: a 7 flare, twelve feathers (2.8 long) radiating in the plane facing the camera to
  r 7.5 then climbing, a burst of fire puffs, a ground ring racing out (r 1 to 10), a scorch with glowing cracks
  and three small flames that burn for 1.8 s.
- **Aftermath:** the hand smoulders for 0.8 s; the crest fades by 1.0 s; the landing patches burn to 2.4 s.

### C: Rebirth Flame (self, heal 20%)

*The phoenix dies and is reborn: its fire collapses into the caster, then erupts into a column of fire with two vast
wings and a fanned tail unfolding out of it, a sun blazing behind the head and burning feathers spiralling up as life
returns. On screen the fighter is a phoenix.*

- **Anticipation (0 to 0.30), the death:** the world dims toward blood ember round the caster (a short dim, so the
  eruption pops); six flame tongues at r 5 slide in to the feet and shrink; two glowing sigil rings close in on the
  ground (r 6.5 to 1.2); the body charges crimson; sparks rush into it; small spurts at the feet at 0.18 and 0.24.
- **Release (0.30), the rebirth:** a white-hot flare at the feet (5.5; at 8 the rebirth washed the screen yellow and
  hid the wings), a ground ring racing out (r 2 to 15), **a ring of
  fire racing out** over the ground (14 flame tongues rushing from r 1.5 to 11, leaning out as they go), **three gold
  halos** spinning up round the body at different tilts (r 2.6, climbing and widening as they fade over 1.1 s);
  **the pillar**: a turning, see-through fire funnel
  (`ak_funnel`, 22 tall, about 10 wide at the top) round a gold helix (`ak_helix`, turning the other way) and a thin
  white-gold heart, rising in 0.15 s, holding, then narrowing and fading by 1.7 s, fire streaming up it; seven tall
  flame tongues (9 to 14) licking up round it, fainter on the camera's side; **the wings**: two wings (`ak_wing`, 8 span
  each, amber heart, crimson shell, scarlet rim, flickering) sweep up and open out of the back in 0.25 s, beat once at
  0.85 and burst into feathers at 1.45; **the tail**: five plumes (up to 6.5 long) fanning down from the small of the
  back; **the sun crown**: a sun standing behind the head (3.6 up, 1.8 beyond, r 0.8 to 3.4, a half see-through disc,
  thin halos and 12 rays turning), so the head is dark against it; 16 feathers spiralling up round the caster; a heavy
  beat.
- **Heal (the server's heal effect, `effect("heal")`):** gold motes rush into the body from 6 studs, then two thin tilted
  halos swell and climb round the chest (r 1 to 3.5), a 3.5 flare, sparks rising off the body for 1 s.
- **Aftermath (1.0 to 3.2):** a circle of eight flame tongues round the caster burns down; the scorch's glowing cracks
  cool; ash and sparks rise; the last feathers burn out high up.

### From inside the Phoenix Form

While the caster is the bird (`EB_Form`), PactForms hides the rider and points `ArtKit.hand` at the creature (the
hands are its wing wrists, the feet its talons). So Z, X, C, F and the M1s draw no wings, tail, talons, fan or crown on
the hidden rider; plumes, throws and contacts come off the creature's anchors; and the big pieces sit 1.7 times further
out and grow (the rakes, the sun, the pillar, the fire ring) to suit a 29-stud bird.

### V: Phoenix Form (self, transform; the forms owner draws it)

The cast hands off to `PactForms.transformCast(c)` and the server's `transform` / `form_end` effects to
`PactForms.formEffect(id, at, target)`; the caster's character is hidden while the form lasts (PactForms). Until those
exist this module draws a stand-in (a gold charge with the dim, then on the change a 10 flare, a ring racing out to
r 24, a burst of fire and an ultimate beat), and a flare for `transform` / `form_end`.

### F: Ash Rise (jump 45, glide 4)

*Fire gathers under the feet into a sun sigil; the caster is launched up through a geyser of phoenix fire; at the top
two great wings and a tail burst open with a ring of feathers, and beat slowly through the glide, shedding burning
feathers across the sky.*

- **Anticipation (0 to 0.30):** two glowing sigil rings close in round the feet (r 5.5 to 1.4), six flame tongues rise
  round them (to 3 tall, fainter on the camera's side), sparks are drawn down into the feet; the body charges gold.
- **Release (0.30), the launch:** the geyser: a see-through fire funnel turned upside down (narrow at the body, flaring
  over the ground like a rocket's plume) round a gold helix and a thin white-gold heart, stretched from the ground up to
  where the body is on the leap (about 45 in 0.68 s), then let go to rise and thin out; fire streaming up it; three gold
  halos spinning round the body as it rockets up; a 6 flare at the ground, a ring of fire racing out over the ground
  (14 tongues to r 12), a ground ring racing out (r 2 to 17), a scorch with glowing cracks, a ring of eight flames that burn for
  2.4 s, twelve feathers flung out and up, ash rising in a column.
- **Apex (about 0.98), the wings:** two wings (7.5 span each) and a three-plume tail burst open from the back with a 4.5
  flare, a ring of 12 feathers bursting outward in the plane facing the camera, a ring standing up behind the back
  racing out to r 13, a faint sun crest behind the shoulders; a skill beat.
- **Glide (0.98 to about 4.98):** the wings ride the body tipped up toward the camera, beating every 0.7 s and
  flickering; the tail sways; fire sheds off the wing tips and the back, a burning feather falls off a wing every
  0.25 s and climbs as it burns out; at the end the wings burst into feathers.
- **Aftermath (the launch spot, 0.6 to 2.8):** the ring of flames burns down, ash rises in a column.

### Hits on the victim (`hit`, every kind of move)

The phoenix brand catches on the body, sized by tier so it reads 20 studs from the camera:

- **light:** a 3 flare, four burning feathers (1.6 to 2.3 long) flung off, a burst of fire puffs, fire licking up off
  the body.
- **heavy:** a 4.6 flare, a talon mark of three claws across the body facing the camera (5.2 long), seven feathers, a
  bigger burst, a ring round the body (r 1.2 to 5.5), three flame tongues riding the body for 1.2 s with sparks
  climbing off it.
- **finisher:** heavy plus a 6 flare and ten feathers bursting outward, a scorch under the victim.
- **ultimate:** an 8 flare, a 10-tall fire funnel on the victim, sixteen feathers, flames on the body for 2 s, a ground
  ring (r 2 to 11).

## 3. Beats for the sound lead

The Phoenix voice: **fire that flies.** Every layer is fire or a bird: feathered whooshes and wing beats on the
swings, crackling fire tails, fire roars and booms under the big releases, and a raptor's cry (the phoenix call) only
on the moments that earn it (the third talon rake, the rebirth, the wings bursting open). No synth.

```json
{"move":"phoenix.m1.1","beats":[
 {"t":0.0,"event":"charge-start","note":"a quick feathered flick, like a wing snapping open, low in the mix"},
 {"t":0.167,"event":"release","strength":"light","note":"a short fire whoosh peaking on contact, a claw-scratch of flame (three quick rips in one) on the hit"},
 {"t":0.2,"event":"aftermath-start","note":"a tiny crackle tail, embers"},
 {"t":0.6,"event":"aftermath-end","note":"silence"}]}
```

```json
{"move":"phoenix.m1.2","beats":[
 {"t":0.0,"event":"charge-start","note":"the feathered flick a little higher"},
 {"t":0.167,"event":"release","strength":"light","note":"the fire whoosh pitched up, the rake of flame on the hit"},
 {"t":0.2,"event":"aftermath-start","note":"crackle tail"},
 {"t":0.6,"event":"aftermath-end","note":"silence"}]}
```

```json
{"move":"phoenix.m1.3","beats":[
 {"t":0.0,"event":"charge-start","note":"a rising flick (the uppercut)"},
 {"t":0.167,"event":"release","strength":"light","note":"an upward fire whoosh, the rake of flame on the hit"},
 {"t":0.2,"event":"aftermath-start","note":"crackle tail"},
 {"t":0.6,"event":"aftermath-end","note":"silence"}]}
```

```json
{"move":"phoenix.m1.4","beats":[
 {"t":0.0,"event":"charge-start","note":"a bigger wing flutter as the kick loads"},
 {"t":0.233,"event":"release","strength":"heavy","note":"the finisher: a wide sweeping fire whoosh peaking on contact, a second bigger transient (a wing beat), one deep fire thump under it"},
 {"t":0.26,"event":"impact","note":"the rake of flame and a burst of fire, feathers scattering"},
 {"t":0.3,"event":"aftermath-start","note":"a longer crackle tail"},
 {"t":0.9,"event":"aftermath-end","note":"last embers ticking"}]}
```

```json
{"move":"phoenix_talon","beats":[
 {"t":0.0,"event":"charge-start","note":"a fire inhale rising under a feathery rustle (talons sliding out), the sun disc humming as a soft roar"},
 {"t":0.22,"event":"charge-peak","note":"a sharp hiss as the disc flashes white"},
 {"t":0.3,"event":"release","strength":"heavy","note":"rake 1: a tearing claw-rip of fire, peak on 0.30, a wing-snap whoosh through it"},
 {"t":0.35,"event":"pulse","note":"rake 2: the same rip pitched up, from the other side"},
 {"t":0.4,"event":"impact","note":"rake 3: the biggest rip, a deep fire boom under it and the phoenix cry as the bird of fire bursts out, feathers scattering"},
 {"t":0.4,"event":"travel-start","note":"the phantom phoenix flies on down the line: a fast flutter of burning wings, a rushing fire whoosh"},
 {"t":0.9,"event":"pulse","note":"the phantom bursts into feathers high on the right: a fire whoomph and a feathered scatter, the cry cut off"},
 {"t":0.55,"event":"aftermath-start","note":"three claw scars burning: a crackling fire bed"},
 {"t":2.6,"event":"aftermath-end","note":"the crackle thins to embers ticking and stops"}]}
```

```json
{"move":"flame_feather","beats":[
 {"t":0.0,"event":"charge-start","note":"a fan of feathers snapping open (a hand fan flicked out) wrapped in a soft fire whoomph"},
 {"t":0.25,"event":"charge-peak","note":"a rising sizzle as the fan blazes"},
 {"t":0.3,"event":"release","strength":"heavy","note":"throw 1: a sharp fire-dart whip, peak on 0.30"},
 {"t":0.3,"event":"travel-start","note":"the travel loop: a burning feather shrieking through the air, a fluttering fire whistle"},
 {"t":0.42,"event":"release","strength":"heavy","note":"throw 2, pitched up"},
 {"t":0.54,"event":"release","strength":"heavy","note":"throw 3, pitched up again and a little bigger"},
 {"t":0.85,"event":"impact","note":"each feather bursts where it lands (time varies with distance): a fire whoomph-burst with feathers scattering and a crackle tail"},
 {"t":0.9,"event":"aftermath-start","note":"small burning patches crackle"},
 {"t":2.4,"event":"aftermath-end","note":"embers out"}]}
```

```json
{"move":"rebirth_flame","beats":[
 {"t":0.0,"event":"charge-start","note":"the death: fire sucked inward (a reversed roar), deep and soft, a single low heartbeat thump"},
 {"t":0.22,"event":"charge-peak","note":"near silence, one ember tick"},
 {"t":0.3,"event":"release","strength":"heavy","note":"the rebirth: a huge upward fire roar, wings unfolding with a double wing-beat, one deep boom under it, and the long phoenix cry soaring over it (the signature call, about 1.2 s)"},
 {"t":0.35,"event":"impact","note":"the heal lands (server effect): flames rushing into the body, a warm bright crackle-bloom"},
 {"t":0.8,"event":"pulse","note":"the wings beat once: a heavy feathered whump"},
 {"t":1.4,"event":"aftermath-start","note":"the wings dissolve into feathers: a fluttering scatter; the circle of flames crackles as a bed"},
 {"t":3.2,"event":"aftermath-end","note":"the flames die down, last embers"}]}
```

```json
{"move":"phoenix_form","beats":[
 {"t":0.0,"event":"charge-start","note":"drawn by PactForms (the forms owner; this module hands the cast to PactForms.transformCast): the charge runs 0 to 1.0 s, a riser of fire swallowing the caster"},
 {"t":0.85,"event":"charge-peak","note":"the riser peaks"},
 {"t":0.88,"event":"hide-start","note":"the fire swallows the caster: the body is hidden from here for the whole form (PactForms)"},
 {"t":1.0,"event":"release","strength":"heavy","note":"the transformation: one deep boom, the phoenix cry, the bird bursting out of the fire"},
 {"t":4.0,"event":"aftermath-end","note":"the form's own beds and the way out belong to PactForms"}]}
```

```json
{"move":"ash_rise","beats":[
 {"t":0.0,"event":"charge-start","note":"fire gathering under the feet: a rising crackle over a low heat rumble"},
 {"t":0.25,"event":"charge-peak","note":"a hiss"},
 {"t":0.3,"event":"release","strength":"heavy","note":"the launch: a geyser roar of fire shooting up (a rocket whoosh) with a deep thump on 0.30"},
 {"t":0.3,"event":"travel-start","note":"the rising whoosh follows the body up"},
 {"t":0.98,"event":"impact","note":"the wings burst open at the top: a big wing snap and fwoomp of fire, a short phoenix cry"},
 {"t":0.98,"event":"loop-start","note":"the glide: slow heavy wing beats every 0.7 s over a fluttering fire-and-wind bed"},
 {"t":4.98,"event":"loop-end","note":"the wings dissolve: a soft fluttering scatter of burning feathers"},
 {"t":2.8,"event":"aftermath-end","note":"the flames left at the launch spot have burnt down (the ground crackle bed ends here)"}]}
```

## 4. Captures

`art/vfx/review.py <power> <move> --views game` on the sand floor (frames are the clip's 60 fps frames; skills hit at
18, the V at 60); the hit and heal sheets come from a stand-in 12 studs ahead (a clone of the review character). Peak
live effect parts at full speed (workspace.EB_FX, Studio quality) in brackets.

| Move | Sheet | Frames |
| --- | --- | --- |
| Z Phoenix Talon [183, then trimmed by about 25] | `art/vfx/out/review/phoenix_z_game.png` (round 4) | 12, 18, 21, 24, 30, 36, 42, 48, 54, 60, 90 |
| X Flame Feather [80] | `art/vfx/out/review/phoenix_x_game.png` (round 4, shot flown to 60) | 6, 14, 18, 21, 24, 27, 30, 40, 60, 100 |
| C Rebirth Flame [110] | `art/vfx/out/review/phoenix_c_game.png` (round 4) | 0, 10, 18, 22, 28, 40, 60, 90, 130, 180 |
| V Phoenix Form (PactForms) | `art/vfx/out/review/phoenix_v_game.png` (round 2) | 0, 30, 50, 58, 62, 70, 90, 130 |
| F Ash Rise [91] | `art/vfx/out/review/phoenix_f_game.png` (round 3) | 0, 12, 18, 24, 36, 56, 62, 72, 100, 160 |
| M1 1 (Fire_M1_1) [30] | `art/vfx/out/review/phoenix_m1_1_game.png` (round 3) | 0, 4, 8, 10, 13, 18, 26 |
| M1 4 (Fire_M1_4) [52] | `art/vfx/out/review/phoenix_m1_4_game.png` (round 3) | 0, 6, 10, 14, 17, 22, 34 |
| hit (heavy) | `art/vfx/out/review/phoenix_hit_heavy_game.png` (round 2) | 0.03, 0.1, 0.25, 0.5, 0.9 s |
| heal (server effect) | `art/vfx/out/review/phoenix_hit_heal_game.png` (round 3) | 0.05, 0.2, 0.3, 0.5, 0.9 s |

Rounds: (1) flat opaque yellow everywhere, the X crest in front of the camera, Z's scars hidden down the line; (2) C and
F read as a phoenix (wings, tail, the sun behind the head), the X fan reads, V hands off to PactForms' transformation;
the glass domes, the ground tori, the pink rims and the X hand-rings went after it; (3) the sheets above: Z a gold rake
burst through a ring of fire with the scars across the ground, X the fan and a clean shot, C a screen-filling rebirth
with the fighter dark inside it, F the geyser, a glowing ground ring and the wings; (4) Z with the phantom phoenix (sent
up and out to the right after it was lost behind the claws), the rebirth's flare and pillar made more see-through, the
X shot flown further; Z's garnish was trimmed again after its 183-part peak.
