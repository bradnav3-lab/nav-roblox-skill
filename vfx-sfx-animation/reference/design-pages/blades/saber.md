# Saber: the class's moves (blades overhaul, 2026-11-10)

Owner: the Saber and Dual Blades session. Code: `src/client/Blades/Saber.luau` (a `BladesRegistry.BladeModule`, drawn
with `ArtKit`, `BladeKit`, `WaterFX`, `VolumeFX`, `FX`). Brief: `docs/BLADES_OVERHAUL.md` section 4.
Blades: Rusty Dao and Driftwood Machete (Common, tier 1), Nine-Ring Saber (Uncommon, 2), Coral Cutlass (Rare, 3). No
Legendary saber exists yet; tier 4 is built and was tested by forcing the tier and a look in the test harness.

## 1. Concept: the moon

A saber cuts in circles. Every shape this class draws is a **moon**: a wide crescent thrown off the hips, a real 3D
blade of displaced air (`ak_blade` in Glass, tinted with the sword's gleam) under an edge of the sword's light
(`ak_slash`, Neon, white for a frame then the blade's colour). The crescent is never dropped at a fixed spot: it
follows an unseen **pivot** at the arc's centre that turns every frame, so it sweeps round the body like the blade
does, grows as it goes, and is let go at the end of the cut.

- **Z Crescent Cut** carries the moon flat across the front through the dash (tilted back 28 degrees so the camera
  behind sees its face, its far edge rising), from the blade's side to the other, and throws it on off the end.
- **X Rising Arc** stands the moon up across the view: it turns from low on the blade's side up over the top as it
  grows, then goes on rising, and the ground's dust and stones lift after it (the target goes up with them).

**Colours** come from the blade's look only (`c.look`): `pal.mid` leaning to `pal.edge` for the glass, `pal.core` to
`look.neon` for the light, the ground's own colour for dust and stones.

**What the blade is made of** (`matter`, from `look.garnish`; anything not listed is light):

| Matter | Garnishes | Rare and up: on the blade | Off the cut | Left behind |
| --- | --- | --- | --- | --- |
| water | drops, spray, coral | sea water coiled round the blade, dripping | the crescent is also a body of sea water (`WaterFX.body`) that falls when the cut lets go; drops thrown off the arc | a crown where it lands, wet ground along the cut |
| ice | frost | cold motes off a sheath of light | clear ice chunks thrown off the arc | a frost patch, standing shards that melt |
| arc | arcs | small bolts crawling the blade | bolts along the arc | arcs crawling the ground |
| grit | rust, bronze, splinter, leaf, dust | sparks | the blade's own garnish in heavy bursts | (its chips lie where they fall) |
| light (default) | glint, twin, rings, wind, lantern, moon | motes rising off a sheath of light | motes that leave the cut and hang | motes rising off the ground |

The Nine-Ring Saber's garnish body (tier 2) is its **gold rings**: real metal rings ride the crescent, then spin off
it under gravity. Any other Uncommon saber rides its crescent with shards in its own colour and throws its garnish.

## 2. The tiers at a glance

| | 1 Common | 2 Uncommon | 3 Rare | 4 Legendary |
| --- | --- | --- | --- | --- |
| Crescent Cut: crescent horn to horn (studs) | 8.4 | 10.2 | 12.8 | 16.3 |
| ... thick | 0.55 | 0.7 | 0.9 | 1.25 |
| ... thrown on past the dash | 2 | 3 | 4.5 | 6.5 |
| ... whole cut on screen (dash 12 + crescent) | 0.59 s | 0.70 s | 0.85 s | 1.00 s |
| Rising Arc: crescent horn to horn | 8.5 | 10.4 | 13.4 | 17.8 |
| ... top of the moon above the ground at its highest | 12 | 15 | 19 | 25 |
| ... on screen | 0.54 s | 0.67 s | 0.87 s | 1.07 s |
| Layers | the cut, the blade's trail, dust, garnish, a flare | + garnish body riding and thrown off the cut, a ring across the cut, a scar on the ground | + the blade charged in the wind-up, the element riding the cut, bursting off it, landing and staying | + body charge and a ring closing on the feet, a white-hot heart, two echo cuts, a second, wider 3D shockwave, the ground thrown up along the cut, a burning scar, a light |
| Screen punch | light | skill | heavy | heavy |
| Aftermath | 0.5 s | 1 s | 2.2 s | 2.8 s |

The hit shapes are the server's: the dash is the real 12 studs wherever the root really travels; the Rising Arc's
ground pieces run the real 8-stud reach.

## 3. Z: Crescent Cut (mobility, dash 12 studs from 0.30 to 0.55, 1 hit)

Times are seconds from the cast's start. H = `spec.hitAt` (0.30), E = H + `spec.activeFor` (0.55).

- **Anticipation 0.02 to H (every tier):** the back foot scuffs dust; a gleam (a stretched white ball cooling to the
  blade's colour) runs from the guard to the tip.
  - Tier 2+: the tip sheds the blade's garnish every 0.06 s.
  - Tier 3+: a sheath of light swells on the blade; its element gathers on it (water coils round it and drips, frost
    motes, arcs).
  - Tier 4: the body fills with the blade's colour (`ArtKit.charge` 0.7); a ring of light closes on the feet from
    1.5 R; motes are drawn in off the ground.
- **Release H:** the blade's trail runs from the clip's `Swing` to past E. The moon appears on the hips at half size
  and sweeps 125 degrees through the dash, from behind the blade's side round to just past straight ahead, growing
  to full (ease out), following the root as it really travels. Behind the dash: dust about every 0.06 s, speed lines (thin spikes 4 to 8.5 long beside the body).
  - Tier 2+: 6 to 9 gold rings (or shards) ride the arc.
  - Tier 3+: the element rides it (a water crescent 1 thick) and is flung off its edge every 0.03 s.
  - Tier 4: white-hot heart for 0.09 s; two echo cuts trail 17 and 34 degrees behind; stones kick up along the path.
- **Impact E (the dash ends):** the crescent leaves the blade and flies on 2 to 6.5 studs, fading over 0.34 to
  0.75 s; a flare at its front (1.5 to 3.2); a low dust wave (r 3 to 5.5); **the cut the eye missed**: a white line along the
  second half of the path at hip height (0.3 to 0.6 thick: the camera behind sits on this line) that thins away in 0.24 to 0.55 s; the garnish bursts off the front; punch.
  - Tier 2+: a ring stands across the cut (r to 1.15 R); the gold rings (garnish) are thrown off the arc; a dark scar
    on the ground along the path.
  - Tier 3+: the element bursts off the whole arc, lands ahead (a crown, r 5 to 7 of wet ground) and marks the path.
  - Tier 4: a second, heavier shockwave ring across the cut (r to 1.7 R) and one along the ground (r to 1.9 R); a light; then
    from E + 0.15 to E + 0.33 **the cut opens again**: five echo crescents stand up out of the ground one after another
    from the last quarter of the dash on to 6 studs past its end (5.5 to 8.7 across, face-on to the camera,
    ahead of the fighter where the camera behind sees them), each throwing stones; a line of
    the blade's light burns along the scar.
- **Aftermath:** dust and garnish settle (0.5 s); the scar fades (tier 2, about 1.4 s); wet ground, frost or motes
  stay 2.2 s (tier 3) to 2.8 s (tier 4), the burning scar about 2 s.

### Sound beats: Crescent Cut

`t` is seconds from the cast's start; H = 0.30 (the clip's `Hit`), E = 0.55 (the dash ends).

```json
{"move":"crescent_cut","tiers":{
 "1":[
  {"t":0.02,"event":"wind-up","note":"a foot scuffs grit; a faint steel ring as the gleam runs up the edge (quiet)"},
  {"t":0.30,"event":"release","strength":"skill","note":"the dash and the cut together: one wide whoosh of a broad blade sweeping across (air transient, peak here), cloth and feet rushing under it for 0.25 s"},
  {"t":0.55,"event":"impact","note":"the cut lets go: a short bright steel shing with a soft thump of dust; the weapon's tail (rust: a dull gritty rasp; driftwood: a woody knock and a spit of salt water)"},
  {"t":0.60,"event":"aftermath-start","note":"grit and flakes pattering down, 0.5 s"}],
 "2":[
  {"t":0.02,"event":"wind-up","note":"as tier 1, plus the nine rings chattering on the spine (small metal rings jingling, getting faster)"},
  {"t":0.30,"event":"release","strength":"skill","note":"the wide whoosh, with the rings singing along it (a bright shimmer of jingles through the dash)"},
  {"t":0.55,"event":"impact","note":"a clean steel shing and a ring of small bells thrown off (the gold rings spin away ringing)"},
  {"t":0.75,"event":"aftermath-start","note":"rings landing and settling: a few tinkles on the ground, done by 1.5"}],
 "3":[
  {"t":0.02,"event":"charge-start","note":"water gathering on the blade: a wet swirl and drips, rising"},
  {"t":0.30,"event":"release","strength":"heavy","note":"the wide whoosh under a body of water torn through the air (a wave slapping sideways), spray hissing off it through the dash"},
  {"t":0.55,"event":"impact","note":"the water lets go: a hard splash crash ahead and a steel shing over it"},
  {"t":0.70,"event":"aftermath-start","note":"water raining down along the path and running off, 2 s, fading"}],
 "4":[
  {"t":0.00,"event":"charge-start","note":"a short riser: the blade's element swelling (for a water blade the sea drawing back; for any other a rising shimmer of its own material), no synth"},
  {"t":0.26,"event":"charge-peak","note":"a held breath: everything pulls in for a frame"},
  {"t":0.30,"event":"release","strength":"heavy","note":"a huge wide whoosh, doubled a moment later by its echoes (two softer whooshes 0.05 and 0.1 after)"},
  {"t":0.55,"event":"impact","note":"the shing with ONE deep boom under it; the shockwave's air thump"},
  {"t":0.70,"event":"pulse","note":"the cut opens again along the path: five quick rising slices, each a little higher in pitch, 0.045 s apart (0.70 to 0.88), stones cracking up with each"},
  {"t":0.95,"event":"aftermath-start","note":"stones clattering down, the scar hissing as it cools, the element's tail (rain, tinkling ice, crackle), until about 3.3"}]}}
```

## 4. X: Rising Arc (melee, range 8 x width 8, hit at 0.233, launcher)

H = `spec.hitAt` (0.233).

- **Anticipation 0.02 to H:** as Crescent Cut (gleam, scuff, garnish, charged blade, body charge by tier). From
  H - 0.18 the ground ahead gives first: dust puffs at three spots down the cut's 8-stud line; at tier 4 a stone
  lifts out of each.
- **Release H:** the blade's trail through the clip's `Swing` window. The moon stands up in a plane across the view
  (turned 30 degrees so its face shows from behind and its far horn reaches down the cut's line): in 0.12 s its
  bulge turns 125 degrees, from low on the blade's side, up over the top; its centre climbs from the hips 2 studs
  ahead to chest height 4 ahead; it grows from 0.45 R to 1.1 R. Then it goes on rising 2 to 6.5 studs while it
  fades (0.42 to 0.95 s).
  - The ground lifts along the cut: dust in 2 to 4 steps climbing after the moon (each step 1.5 to 2.3 higher),
    4 to 14 real stones thrown straight up from the cut's line (22 to 38 studs/s), a ring racing out on the ground
    (r 4 to 9), a flare where the arc's centre ends (1.6 to 3.4), the garnish thrown up; punch.
  - Tier 2+: the gold rings (garnish) thrown up off the arc at the end of the sweep; a scar down the cut's line.
  - Tier 3+: the element goes up with the moon (a water crescent that falls back and splashes), bursts off the arc
    upward at 0.07 s, lands on the launch spot (crown, wet ground r 5 to 7), and an updraft ring climbs after it.
  - Tier 4: white-hot heart, two echo moons behind it; a second shockwave along the ground (r to 1.9 R) and a ring in
    the arc's own plane; a light at its top; the ground splits down the cut: a line of the blade's light 10 long and
    four clusters of rocks punched up along it one after another; moonlight motes left hanging where the arc rose.
- **Impact (on a hit):** see section 5: the crescent goes up through the victim with the dust and stones under it.
- **Aftermath:** stones land and clatter, dust hangs and thins (0.5 s); the scar (tier 2, 1.4 s); the element
  stays 2.2 s (tier 3), 2.8 s with the cooling split, rocks sinking and hanging motes (tier 4).

### Sound beats: Rising Arc

`t` from the cast's start; H = 0.233 (the clip's `Hit`).

```json
{"move":"rising_arc","tiers":{
 "1":[
  {"t":0.02,"event":"wind-up","note":"the blade drawn low: a short scrape of steel near the ground, grit shifting"},
  {"t":0.233,"event":"release","strength":"skill","note":"a rising whoosh (pitch climbing with the cut, peak here) and the ground torn: a crunch of grit and small stones going up"},
  {"t":0.35,"event":"tail","note":"the weapon's character ringing up and away (rust: a dull rasp; driftwood: a woody knock)"},
  {"t":0.75,"event":"aftermath-start","note":"a few stones landing, 0.5 s"}],
 "2":[
  {"t":0.02,"event":"wind-up","note":"as tier 1 with the rings chattering"},
  {"t":0.233,"event":"release","strength":"skill","note":"the rising whoosh with the rings singing up through it; the ground crunch"},
  {"t":0.35,"event":"pulse","note":"the gold rings thrown up: a bright upward shimmer of jingles"},
  {"t":0.9,"event":"aftermath-start","note":"rings and stones landing: tinkles and taps, done by 1.6"}],
 "3":[
  {"t":0.02,"event":"charge-start","note":"water gathering on the blade: wet swirl, rising"},
  {"t":0.233,"event":"release","strength":"heavy","note":"the rising whoosh inside an upward surge of water (a wave thrown up a wall), the ground crunch under it"},
  {"t":0.30,"event":"pulse","note":"spray bursting off the top of the arc"},
  {"t":0.85,"event":"aftermath-start","note":"the water coming back down: a heavy splash on the launch spot, then rain and drips until 2.6"}],
 "4":[
  {"t":0.00,"event":"charge-start","note":"a short riser of the blade's element, stones ticking as they lift"},
  {"t":0.233,"event":"release","strength":"heavy","note":"a huge rising whoosh with ONE deep boom, the ground cracking open (a long rock split running away from the caster over 0.12 s)"},
  {"t":0.30,"event":"pulse","note":"the echo moons: two softer rising whooshes 0.05 and 0.1 after the release"},
  {"t":0.40,"event":"pulse","note":"the shockwave's air thump rolling out"},
  {"t":1.0,"event":"aftermath-start","note":"rocks and stones crashing back down, the split hissing as it cools, the element's tail, until about 3"}]}}
```

## 5. The hit on the victim (`hit`)

Drawn for the attacker on the claim and for the victim and onlookers when the server's hit arrives, in the
attacker's blade's look and tier. A crescent of the blade's light (`ak_slash`, 3.8 to 8.4 across, face-on to this
screen) carves through the body with a white flash ball (1.8 to 4.2); tier 2+ adds a ring facing the screen; tier 3+
the element off the body (a crown and drops, ice chunks, or motes); tier 4 a second, bigger echo crescent 0.07 s
later.
- **Crescent Cut:** the crescent lies across the body (bulging sideways).
- **Rising Arc:** the crescent stands up and rises with the launch; dust climbs under the victim in 2 to 5 steps
  following the body up, and 4 to 10 stones go up with it.
- The victim's and onlookers' screens have no spec (`CombatFX.bladeHit` passes nil), so they draw the Crescent Cut
  form for both moves. Passing the move id through would let them draw the rising one (noted for the lead).

Sound: the hit's contact layer lands on the claim (`H` in the recipe): a blade biting through, plus the element's
contact at tier 3+ (a splash for the Coral Cutlass).

## 6. Budgets

Counts go through `ArtKit.n`; the garnish (`BladeKit.shed`), wind-up motes and kicked stones are `minor`. A tier 4
Crescent Cut at full detail peaks at about 30 pooled meshes, 2 water bodies at tier 3 (blade coil and crescent), one
light, 15 stones. Nothing is drawn when the caster is out of sight (`ArtKit.seen`).

## 7. Lessons from the Studio rounds (2026-11-10)

- Dust at the Arts' sizes buried the cut for a second after it: every dust sheet here is about half the first
  pass's size, and the dust wave stays low and short.
- The pale `pal.core` on the crescent's edge vanished on sand and sky: the edge starts at `pal.mid` and cools to
  `look.neon`; the glass body leans further to `pal.edge`.
- The camera behind sits on a dash's path, so anything drawn along the path is in its face: the path line is thin
  and the big pieces are at the end of the dash and ahead of it.
- `ak_torus_fat` rings lying on the ground at 15 studs read as a white floor: every ring here is the thin torus.
- A sweep ending 65 degrees past the front left the thrown crescent wrapped round the body's side: it now ends
  facing forward and is thrown the way the dash went.
