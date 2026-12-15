# Dual Blades: the class's moves (blades overhaul, 2026-11-10)

Owner: the Saber and Dual Blades session. Code: `src/client/Blades/DualBlades.luau` (a `BladesRegistry.BladeModule`,
drawn with `ArtKit`, `BladeKit`, `WaterFX`, `VolumeFX`, `FX`). Brief: `docs/BLADES_OVERHAUL.md` section 4.
Blade: Twin Daggers (Common, tier 1) only for now. Tiers 2 to 4 are built for the pairs to come and were tested by
forcing the tier and another blade's look in the test harness (never in config).

## 1. Concept: the nick

Two short blades don't make one big cut; they make many fast ones, always in twos. Every shape this class draws is a
**nick**: a thin needle of light in the air where an edge passed (a stretched `orb`, white at the heart inside a
sheath of the pair's colour, tapering to a point at both ends). It opens along its length in a blink, hangs, and
thins away.

- Two nicks crossed are the pair's mark, an **X**, one stroke for each blade, the second landing a moment after the
  first. An X **hangs and then bursts**: its strokes break into short nicks that fly off across their own line.
- Nicks wound round the body are the **whirl**, with two spirals (`ak_helix`, one for each blade, turning opposite
  ways) through them.
- Both blades cut: both trail (`BladeKit.swing` on `c.blade` and `c.offBlade`), and the left blade's nicks are drawn
  in the palette's edge colour so the two read apart.

**Colours** come from the pair's look only (`c.look`). **What a rarer pair is made of** (`stuffOf`, from
`look.garnish`; anything not listed is glow):

| Stuff | Garnishes | Rare and up: on the blades | Off a cut | Left behind |
| --- | --- | --- | --- | --- |
| sea | drops, spray, coral | drops beading off both edges | two thin jets of drops, one each way off the stroke | crowns and wet ground at the strokes' ends |
| frost | frost | cold glass motes | ice chunks thrown each way | frost patches, two crossed needles of ice at each end |
| storm | arcs | small bolts | bolts leaping off the stroke | arcs crawling from the strokes' ends |
| ember | rust, bronze, splinter, leaf, dust | sparks | the pair's own garnish in heavy bursts | motes |
| glow (default) | twin, glint, rings, wind, lantern, moon | motes | motes that leave the stroke and hang | motes rising off the ground |

## 2. The tiers at a glance

| | 1 Common | 2 Uncommon | 3 Rare | 4 Legendary |
| --- | --- | --- | --- | --- |
| Whirling Pair: how far out the nicks reach (the ground ring always reaches the real 9) | 5.4 | 6.5 | 7.9 | 9.5 |
| ... the spirals' radius | 4.5 | 5 | 5.8 | 6.5 |
| ... nicks a pulse (two at a time), each this long, this thick | 14, 4, 0.5 | 18, 4.8, 0.55 | 22, 5.8, 0.65 | 28, 7.2, 0.8 |
| ... hanging X marks a pulse, size | 2, 2.6 | 2, 3.2 | 3, 4 | 4, 5.2 |
| ... hang after the last pulse before the burst | 0.10 s | 0.13 s | 0.17 s | 0.22 s |
| ... on screen (first pulse to the end of the burst) | 0.8 s | 0.9 s | 1.0 s | 1.3 s |
| Crossing Dash: the two long strokes (each about 17 long) start this far to each side, finish this high | 3.2, 3.2 | 3.5, 4 | 4.2, 5 | 5.3, 6.5 |
| ... the X thrown open ahead | 9 | 11 | 13.5 | 17 |
| ... hang before the burst | 0.16 s | 0.20 s | 0.26 s | 0.32 s |
| ... on screen (dash to the end of the burst) | 0.75 s | 0.85 s | 0.95 s | 1.1 s |
| Layers | nicks, both trails, dust, the X marks and their burst, garnish | + garnish shed in the wind-up, speed lines, a ring, a mark cut into the ground | + both edges armed in the wind-up, the element thrown off the strokes and left at their ends | + body charge inside two closing hoops, afterimage X's or the whirl's echo spirals, a second, wider 3D shockwave, the ground thrown up under the strokes, burning ground marks, a light |
| Screen punch | light | skill | heavy | heavy |
| Aftermath | 0.5 s | 1 s | 2.2 s | 2.8 s |

## 3. Z: Whirling Pair (area, radius 9 round the fighter, 3 pulses at 0.30, 0.50, 0.70)

Times are seconds from the cast's start. Pulse times are `ArtKit.pulses(spec)`.

- **Anticipation 0.03 to 0.30 (every tier):** dust at the feet; a small X of light (2 to 3.2 across) opens in front of
  the crossed hands, its second stroke a moment after the first, and holds.
  - Tier 2+: both tips shed the pair's garnish every 0.07 s.
  - Tier 3+: a sheath of light swells on both blades and the element beads on them.
  - Tier 4: the body fills with the pair's colour (`ArtKit.charge` 0.7); two hoops of light, leaning opposite ways,
    close on the body from the move's reach.
- **Each pulse (0.30, 0.50, 0.70):** one turn of the pair, starting from where the right blade really is.
  - Over 0.17 s, 7 to 14 pairs of nicks are laid one and a half times round the body, one on each side at once,
    spiralling out from 2.2 studs to the whirl's radius, each lying along the turn. Every pulse's plane leans a
    different way (down, level, up), so three pulses weave a cage.
  - Two spirals (4.5 to 8 tall, plus 0.8 a pulse) grow from 3 across to their own radius (4.5 to 6.5: wider would swallow the camera behind) in 0.3 s, turning opposite
    ways at 20 to 26 rad/s: one white-hot Neon, one glass.
  - A ring races along the ground to the real radius 9; dust rolls out on the first pulse.
  - 2 to 4 X marks are left hanging in the air between 5 and 8 studs out, face-on to the camera.
  - Tier 3+: the element is thrown off both sides of the turn.
  - Punch: light on pulses 1 and 2, the tier's own on pulse 3.
- **The burst (0.70 + the hang):** with the blades still, every hanging X bursts at once: each stroke breaks into three
  short nicks flying apart, a white flash at each (to half the X's size), the garnish thrown outward; punch again.
  - Tier 2+: the circle the pair cut is scuffed into the ground (a dark ring 18 across).
  - Tier 3+: the element off every other X, and left on the ground under them.
  - Tier 4: the whirl's echo (both spirals again, wide and slow, out to 15 across over 0.55 s), a band of light
    racing out round the reach (r to 11), a light, and a six-pointed star of nicks cut into the ground under the
    fighter (each 7 long, burning about 1.7 s) with stones thrown up from each.
- **Aftermath:** dust and garnish settle (0.5 s); the ground ring fades (tier 2, about 1.4 s); the element stays
  2.2 s (tier 3) to 2.8 s (tier 4).

### Sound beats: Whirling Pair

`t` is seconds from the cast's start; pulses at 0.30, 0.50, 0.70 (the clip's `Hit`, `Hit2`, `Hit3`).

```json
{"move":"whirling_pair","tiers":{
 "1":[
  {"t":0.03,"event":"wind-up","note":"two short blades crossing: a quick double steel scrape (shk-shk), quiet"},
  {"t":0.30,"event":"release","strength":"skill","note":"pulse 1: a tight fast double whoosh (two thin blades, a fraction apart), a flurry of small slicing ticks through the next 0.17 s"},
  {"t":0.50,"event":"pulse","note":"pulse 2: the same double whoosh pitched a little higher, the slicing flurry again"},
  {"t":0.70,"event":"pulse","note":"pulse 3: highest pitch, a touch louder"},
  {"t":0.80,"event":"impact","note":"the hanging X marks burst: a crisp cluster of small bright cuts all at once (a snap of several slices), a puff of grit"},
  {"t":0.85,"event":"aftermath-start","note":"grit pattering, 0.5 s"}],
 "2":[
  {"t":0.03,"event":"wind-up","note":"as tier 1, with the pair's character rattling (whatever its garnish is)"},
  {"t":0.30,"event":"release","strength":"skill","note":"as tier 1, each pulse with a short tail of the pair's character"},
  {"t":0.50,"event":"pulse","note":"pulse 2, higher"},
  {"t":0.70,"event":"pulse","note":"pulse 3, highest"},
  {"t":0.83,"event":"impact","note":"the burst, with a ground scuff (a blade dragged round a circle of stone)"},
  {"t":0.90,"event":"aftermath-start","note":"settling, 1 s"}],
 "3":[
  {"t":0.03,"event":"charge-start","note":"the element beading on both edges (a wet swirl, a frosty crackle or a static fizz), rising"},
  {"t":0.30,"event":"release","strength":"heavy","note":"pulse 1: the double whoosh with the element thrown off it (a spit of spray, a crunch of ice, a snap of sparks)"},
  {"t":0.50,"event":"pulse","note":"pulse 2, higher, element again"},
  {"t":0.70,"event":"pulse","note":"pulse 3, highest, element again"},
  {"t":0.87,"event":"impact","note":"the burst: the cluster of cuts with the element bursting from each (small splashes, ice cracking, arcs snapping)"},
  {"t":0.95,"event":"aftermath-start","note":"the element's tail (drips, tinkling ice, crackle) until about 3"}],
 "4":[
  {"t":0.00,"event":"charge-start","note":"a short riser of the pair's element; the two hoops closing (a rising airy ring)"},
  {"t":0.30,"event":"release","strength":"heavy","note":"pulse 1: a big double whoosh, the slicing flurry thicker (28 cuts)"},
  {"t":0.50,"event":"pulse","note":"pulse 2, higher"},
  {"t":0.70,"event":"pulse","note":"pulse 3, highest, then a held silence of 0.2 s"},
  {"t":0.92,"event":"impact","note":"everything bursts: the cluster of cuts, ONE deep boom, the band of light's air thump, the ground cut in a star (six quick stone cracks)"},
  {"t":1.05,"event":"aftermath-start","note":"stones clattering down, the star hissing as it cools, the element's tail, until about 3.5"}]}}
```

## 4. X: Crossing Dash (mobility, dash 16 studs from 0.30 to 0.55, 2 hits)

H = `spec.hitAt` (0.30), E = H + `spec.activeFor` (0.55). The two hits land together on the server when the dash
passes through a target; the effect shows them as the two strokes of the X.

- **Anticipation 0.03 to H:** as Whirling Pair (dust, the X of light at the crossed hands, garnish, armed edges,
  body charge and hoops by tier).
- **Release H to E (the dash):** both blades trail. Every 0.022 s each blade leaves a nick (3.5 to 6 long) at its
  own tip, lying along the dash and sliding outward, so two runs of thin cuts streak down the two sides of the path;
  dust behind the feet.
  - Tier 2+: thin lines of speed (5 to 8 long) pulled back off the shoulders.
- **The cross E:** the dash ends and **two long strokes are hanging in the air behind the fighter**: each runs from
  low on one side of the dash's start (1.6 under the hips) to high on the other side of its end, so they cross over
  the middle of the path, the second landing 0.05 s after the first; from behind they read as a tall X. An X is
  **thrown open ahead** as the blades uncross (three quarters of its full size, 2 studs in front and above the
  hips so its arms show past the body, face-on, its strokes one and a half times as thick); dust
  rolls out at the feet (r 3.5 to 8); punch light.
  - Tier 4: two afterimage X's, each wider and turned 9 degrees more, 0.05 s apart.
- **The burst E + the hang:** both long strokes break into 5 to 10 short nicks flying apart; the garnish thrown up where they crossed; the open X ahead snaps to full size (9 to 17) with a flare at its
  heart (1.6 to 3.4), and 0.1 s later breaks
  too, its pieces thrown forward; punch.
  - Tier 2+: a ring stands across the path where the strokes crossed (r 4.5 to 8.5); an X is cut into the ground
    under the crossing (two dark scars).
  - Tier 3+: the element is thrown off both strokes (two jets each) and left at their four ends and the crossing.
  - Tier 4: a second, wider shockwave ring (r 12), a light, the ground under each stroke thrown up from the near end to the
    far (stones every 3 studs, 0.025 s apart), and the ground X burns with the pair's light.
- **Aftermath:** dust and garnish settle (0.5 s); the ground X fades (tier 2, about 1.4 s); the element stays 2.2 s
  (tier 3) to 2.8 s (tier 4).

### Sound beats: Crossing Dash

`t` from the cast's start; H = 0.30 (the clip's `Hit`), E = 0.55.

```json
{"move":"crossing_dash","tiers":{
 "1":[
  {"t":0.03,"event":"wind-up","note":"the blades crossing in front of the chest: a quick double scrape, quiet"},
  {"t":0.30,"event":"release","strength":"skill","note":"the dash: a fast rush of air and feet with a thin double slice riding it (two blades, one each side), 0.25 s"},
  {"t":0.55,"event":"impact","note":"the blades uncross: stroke 1 then stroke 2 0.05 s later, two clean bright shings (the second higher), then silence while the X hangs"},
  {"t":0.71,"event":"impact","note":"the X bursts: a crisp snap of many small cuts at once, a puff of grit"},
  {"t":0.80,"event":"aftermath-start","note":"grit settling, 0.5 s"}],
 "2":[
  {"t":0.03,"event":"wind-up","note":"as tier 1, with the pair's character"},
  {"t":0.30,"event":"release","strength":"skill","note":"as tier 1, a little longer tail"},
  {"t":0.55,"event":"impact","note":"the two shings"},
  {"t":0.75,"event":"impact","note":"the burst, with a blade scoring stone (the X cut into the ground)"},
  {"t":0.85,"event":"aftermath-start","note":"settling, 1 s"}],
 "3":[
  {"t":0.03,"event":"charge-start","note":"the element beading on both edges, rising"},
  {"t":0.30,"event":"release","strength":"heavy","note":"the dash rush with the element streaming off both blades"},
  {"t":0.55,"event":"impact","note":"the two shings, each with a spit of the element"},
  {"t":0.81,"event":"impact","note":"the burst: the snap of cuts and the element bursting off both strokes (two splashes, ice cracking, arcs snapping)"},
  {"t":0.90,"event":"aftermath-start","note":"the element's tail until about 3"}],
 "4":[
  {"t":0.00,"event":"charge-start","note":"a short riser of the pair's element; the hoops closing"},
  {"t":0.30,"event":"release","strength":"heavy","note":"a hard dash rush (a crack of displaced air at the start)"},
  {"t":0.55,"event":"impact","note":"the two shings, big and bright, the afterimages as two fainter echoes 0.05 and 0.1 later; then a held silence of 0.3 s"},
  {"t":0.87,"event":"impact","note":"the burst: ONE deep boom, the snap of cuts, the shockwave's air thump, the ground torn up along both strokes (a run of stone cracks over 0.12 s)"},
  {"t":1.00,"event":"aftermath-start","note":"stones clattering, the ground X hissing as it cools, the element's tail, until about 3.5"}]}}
```

## 5. The hit on the victim (`hit`)

In the attacker's pair's look and tier, for the attacker on the claim and for the victim and onlookers when the
server's hit arrives.
- **Crossing Dash** (and any hit this screen can't name: the victim's and onlookers' screens get no spec): an X on
  the body, face-on to this screen (3.4 to 7 across), stroke 2 landing 0.07 s after stroke 1 (the move's two hits).
  It hangs 0.12 to 0.26 s, then bursts: a white flash on the body (wherever it has been knocked to), each stroke
  breaking into three short nicks; tier 2+ a ring; tier 3+ the element off the body (crown and drops, ice, motes);
  tier 4 a bigger afterimage X.
- **Whirling Pair** (attacker's screen): each pulse's hit leaves one quick nick across the body at its own slant and
  a small flash.

Sound: each Whirling Pair pulse's contact is one thin bright slice (pitch climbing over the three); Crossing Dash's
contact is two slices 0.07 s apart and the burst's snap after the hang.

## 6. Budgets

Counts go through `ArtKit.n`; garnish and motes are `minor`. A nick is two pooled meshes; a tier 4 Whirling Pair
pulse at full detail is about 56 nick meshes living 0.3 s, plus 16 for the hanging X's, so three pulses stay under
the pool of 160 `orb` parts (pulses are 0.2 s apart and nicks live 0.3 s: about 110 live at the worst moment).
Nothing is drawn when the caster is out of sight (`ArtKit.seen`).

## 7. Lessons from the Studio rounds (2026-11-10)

- The held Twin Daggers have one `Blade` part (the right hand's): `c.offBlade` is nil, so `BladeKit.swing` trails
  only the right dagger. The module places the left blade's nicks from the left hand (`offTip`: the left dagger
  sits in its hand the way the right one does); the left trail needs a second `Blade` part from the weapon kit
  (noted for the lead).
- Spirals at the move's full radius (9.5 at tier 4) passed through the camera 11 studs behind and filled the screen
  with blue slabs: the spirals stop at 6.5 and the thin nicks carry the reach.
- A nick that thinned on the same curve it opened on was a hairline by the time it hung: nicks now keep most of
  their thickness and go by fading.
- The camera behind sits on the dash's path: a flare where the long strokes cross was a white blob in its face, so
  the flare is at the open X ahead and the strokes only break.
