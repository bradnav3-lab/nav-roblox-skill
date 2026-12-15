# Straight sword: the class's moves (blades overhaul, 2026-11-10)

Owner: the Straight Sword session. Code: `src/client/Blades/StraightSword.luau` (a `BladesRegistry.BladeModule`, drawn
with `ArtKit`, `BladeKit`, `WaterFX`, `VolumeFX`, `FX`). Brief: `docs/BLADES_OVERHAUL.md` (section 4 is the bar).
Blades: iron_jian (Common, tier 1), coral_rapier (Uncommon, 2), frostfang (Rare, 3), moonsteel_blade (Legendary, 4).

## 1. Concept: the line shows after the blade has passed

The straight sword is the precise one. Where the saber throws wide crescents and the greatsword cleaves the ground, the
straight sword draws **straight lines**, and it draws them **late**: the blade moves, nothing happens for a beat, then
the whole cut shows at once as one clean line, hangs there, and only then bursts (the anime swordsman's cut).

**Shape language** (nothing here is another class's or an Art's):
- **The lance:** a needle of light (0.3 to 0.55 thick, white-hot for two frames, then the blade's colour) inside a thick
  half-see-through spear of the blade's light, inside a glass sheath that bends the world round it.
- **Rings punched through:** the kit's torus standing across the thrust (its axis is the thrust), left where the point
  went through, each bigger than the last; from the camera behind they nest as concentric rings.
- **The cut line** (`cutLine`): the class's signature. A straight line that shows whole in one frame a beat after the
  blade passed: fat and white for two frames, then thinning to a hair in the blade's colour as it hangs.
- **Still rings round the feet** (the stance), and a **gleam running down the lit edge**.
- No crescents (the one exception is the Moonrise Draw, whose moon is the Moonsteel Blade's own), no crossing X cuts
  (the daggers'), no columns, no domes.

**Colours** come from the blade's look (`BladeLooks`): `pal.mid` for bright Neon and glass, `look.neon` (the same colour
at half brightness) for Neon bodies, white only for the first frames. **The element** comes from the look's garnish
(`KIND` in the module), so any blade added to the class later just works:

| Kind | Garnishes | Bursts as (Rare and up) | Stays as |
| --- | --- | --- | --- |
| steel | glint, rust, leaf, twin, bronze, wind, dust, rings (and anything unknown) | the garnish thrown hard, a puff of displaced air (glass) | the garnish settling |
| water | coral, splinter, drops, spray | real drops thrown up, a crown where they land | wet ground |
| ice | frost | spears of clear ice that grow out of the ground along the line, stand, then shatter into chunks | frost on the ground, chunks melting |
| arc | arcs | arcs jumping from the line to the ground | (nothing: arcs are brief) |
| light | moon, lantern | a flare and motes of light (moon: they hang; lantern: they rise) | hanging motes |

**Tiers** (`BladeKit.by`): the same move at every rarity, drawn bigger and with more layers.

## 2. Moves (numbers from `config/economy.json`; times in seconds from the cast)

Frame data (server, fixed): every skill hits at 0.30. Camera: 12 back, 4 up.

### Z: Piercing Thrust (mobility: a 14-stud lunge over 0.25 s from 0.30, 1 hit, reach 8)

The point gathers light, the lunge drives a lance through a row of rings, and a beat after it lands the whole thrust
shows as one line from where it began to past the point.

| | Common (iron_jian) | Uncommon (coral_rapier) | Rare (frostfang) | Legendary (moonsteel_blade) |
| --- | --- | --- | --- | --- |
| Lance (ahead of the hand) | 6.5 long, 1.4 thick | 7.5, 1.9 | 8.5, 2.6 | 10, 3.6 |
| Rings punched | 2, to r 3 | 3, to r 4 | 4 (fat, each in a glass ring), to r 5.5 | 5 pairs of hairline bands in glass rings, to r 6.5 |
| The line | from 2.5 studs behind the fighter to past the point (12 to 16 studs), 0.28 thick, hangs 0.4 s | 0.34, 0.55 s | 0.42, 0.8 s | 0.46, 1.1 s |
| On screen | 0.0 to 1.0 | to 1.2 | to 1.5 (+ ice to 2.4) | to 1.7 (+ motes and score to 3.8) |
| Punch | light, light | skill, skill | heavy, skill, skill (the burst) | heavy, heavy, heavy (the burst) |

- **Anticipation (0.00 to 0.30).** All tiers: a point of light swells on the blade's tip (0.3 to 0.9 / 1.1 / 1.5 / 2
  studs). Uncommon and up: flecks of the blade's light are drawn in to the tip from 2.4 to 4 studs. Rare and up: the
  whole edge lights. Legendary: the body charges (`ArtKit.charge`), a ring draws in under the feet (r 8 to 1.6) and
  seven lines of light fall into the point from 7 studs.
- **Release (0.30 to 0.55).** The lance leaves with the lunge and rides the root as it really travels: the spear of
  light, its glass sheath, the needle at its heart (white-hot and 2.4 times as thick for 0.08 s). A ring where it left
  and dust kicked back off the ground. Every 14 / n studs the point punches a ring and leaves it standing across the
  line (Rare and up: fat, with a glass ring round each). Speed lines run back past the body (one or two every 0.022 s).
  Uncommon and up: the garnish winds round the lance in a spiral (the second body). Legendary: three afterimages of
  the fighter are left standing down the lunge.
- **Impact (0.55).** At the point, past the fighter: a flare (2.4 / 3 / 3.6 / 4.4) and the biggest ring, standing
  across the line (white, then the blade's colour); Uncommon and up a second ring inside it; Rare and up a glass ring
  outside it; 3 / 5 / 6 / 8 needles of light fanning out past the point; the garnish thrown forward; dust off the
  feet (kept light: heavy dust hid the ice and the line).
- **The line (0.62).** The thrust shows at once as one clean line, from just behind the fighter (never from where the lunge began: that is behind the follow camera, where it drew as a pole out of the lens) to 0.5 to 2 studs past the point. Uncommon and up: the garnish falls off it and a score is left on the ground under it (Legendary:
  glowing). Legendary: two **echo thrusts** drive in beside the first at 0.69 and 0.76, each punching a small ring.
- **The delayed burst (Rare 0.82, Legendary 0.98).** The element goes off along the line (table above) and at its end;
  Legendary adds a flare (5), a wide ring (r 7.8), glowing cracks in the ground at the end, and motes of moonlight hung
  all down the line.
- **Aftermath.** Common: dust and the white glint settle (0.5 s). Uncommon: coral flecks and drops fall, the score
  fades (1 s). Rare: the ice stands 0.85 to 1.35 s then shatters, frost on the ground for 2.4 s, the score 2 s.
  Legendary: the moonlight hangs 2 to 3 s, the cracks cool over 2.6 s, the score glows 2.8 s.

### X: Flowing Parry (self: the counter window opens at 0.30 for 0.40 s)

A stance of still rings: the blade comes to guard, a ring snaps shut on it as the window opens, and the edge stays lit
with a gleam running down it while concentric rings lie round the feet. It replaces the old ForceField orb. When the
stance catches a blow (the server's `counter` effect, which the module listens for itself), the blow glances off as a
line and the answering cut shows as one clean line through the attacker.

| | Common | Uncommon | Rare | Legendary |
| --- | --- | --- | --- | --- |
| Ring drawing in (0.00 to 0.30) | r 5 to 2 | r 6 | r 7.5 | r 9 |
| Still rings round the feet (hairline bands) | 2 (r 2.7, 4) | 2 (r 2.9, 4.3) | 3 (to r 6.5) | 3 (to r 7.4) |
| Extra | | the garnish circling at r 2.6 | 8 pieces of the element standing on the ring (ice spears 1.3 to 2.1 tall that shatter when the window closes) | the body glows, a halo (r 4.4 to 5.3) and a thin crescent stand behind the shoulders, motes rise |
| Counter line through the attacker | 7 long, hangs 0.4 s | 9, 0.55 s | 12, 0.8 s | 16, 1.1 s, plus three echo cuts |

- **Anticipation (0.00 to 0.30).** The blade's trail as it comes to guard; a ring draws in round the feet, brightening
  as it closes (Rare and up: the edge starts to light; Legendary: the body starts to glow).
- **The window opens (0.30).** The *ting*: a ring (r 2.6 to 4.6) snaps shut on the blade in 0.14 s and a small white
  flare pops where it closes. The edge lights for the whole window; a white gleam runs from the guard to the tip twice
  (0.30 and 0.50). The still rings appear round the feet one after another (0.03 s apart) and hold. Tier extras as in
  the table.
- **The window closes on nothing (0.70).** The rings fade over 0.28 s, the element lets go (ice shatters), a breath of
  dust comes off the feet.
- **The catch (any time in the window; times below are after the catch).** +0.00: a hard white flare on the edge (1.2 to 2.4), a ring across the blow (to r 2.6 / 3.4 / 4.4 / 6), **the blow glancing off** as a white line thrown up and to
  one side (5 / 7 / 9 / 12 long), the garnish burst, a ring racing out over the ground (to r 6 / 8 / 10 / 13), dust.
  Punch: skill (Rare and up: heavy). The blade trails through the answering cut.
- **The counter cut (+0.10).** A beat with nothing, then the cut shows as one clean line through the attacker, slanted
  across the view. A ring facing the camera on the body, the garnish thrown along the cut. Legendary: three **echo
  cuts** on other slants at +0.16, +0.22, +0.28.
- **The delayed burst (Rare +0.30, Legendary +0.52).** The element bursts off the body and along the line; Legendary
  adds a flare (3.6), a hairline ring (r 8) and hanging moonlight. Punch: heavy.
- **Aftermath.** As the thrust's, per tier.

### C: Moonrise Draw (moonsteel_blade only: an instant line 40 x 10, 3 hits, heavy knockback; Signature tier)

An iaido draw. The whole line is cut in a single frame, the world holds its breath in the dark, then the three hits
burst down the line one after another, and moonlight is left hanging over it.

- **Anticipation (0.00 to 0.30).** The world dims toward night blue (`FX.dim`, in over 0.2 s) and the caster's view narrows; both lift on the draw, so the cut blazes (held through the bursts, the dim greyed them out). The body fills with moonlight (`ArtKit.charge` at full strength). On the hilt: a ball of
  white light swelling to 2.2 studs, the edge lighting, ten lines of light falling into it from 9 studs, flecks sucked
  in. Under the feet: two rings drawing in (r 10 and r 6 to 1.5). On the ground ahead: the line the cut will take, as a
  hair of light the whole 40 studs.
- **Release (0.30): the draw.** All in one frame:
  - **the cut:** a needle of white light 40 studs long (2.2 thick for 0.08 s), then moonlight (0.9 thinning to 0.22)
    that hangs through the held beat; a thick body of light round it (3.4 thick, gone in 0.5 s); a glass sheath the
    real width of the cut (10 studs);
  - **gates of moonlight:** six low arches standing across the line, down its whole length at once, each bigger than the one before (7.5 wide at the caster's end to 13 at the far end, under half as tall; taller ones in glass read as a dome over the caster);
  - **the footprint:** the scored line down the middle and a hairline either side at the cut's real width (10 studs): three lines on the ground running to the moon;
    - **the drawn crescent:** off the blade a crescent opens as a wide arc across the view (30 studs across, tipped up toward the camera behind: wider than the cut, a picture only), narrows onto the real 10-stud line as it races to the far end in 0.4 s, and leaves the arc where it opened hanging through the held beat;
  - **the moon:** over the far end of the line a crescent of moonlight (14 studs growing to 30) rises 13 studs over the next 3 s, to sit above the caster's head from the camera behind, a paler glow behind it and a thin halo (r 8 to 17); it lights the ground;
  - motes of moonlight hung all down the line, dust thrown off the ground along it, the line scored and glowing, an
    afterimage of the caster.
  Punch: ultimate (impact frames with the fighters' silhouettes, for the caster and anyone close).
- **The held beat (0.30 to 0.60).** Nothing new happens. The line thins to a hair, the gates stand, the moon rises, and
  one white gleam runs down the line from the caster to the far end.
- **The bursts (0.60, 0.74, 0.88; pulled 0.16 earlier on 2026-11-10 so the gap after the damage numbers is shorter).** The three hits go off down the line at 8, 21 and 35 studs, each drawn bigger than the last because it is further off: a flare (4 / 6.5 / 9), one clean slanted line through the point (12 / 19 / 26 long; the other way each time), a wide ring standing across the line racing out (r 9 / 14 / 20), a ring racing out over the ground, glowing cracks, **a tall crescent of moonlight thrown out to one side and up** (right, left, right; 9 / 14.5 / 20 tall, so they stand either side of the caster's silhouette from the camera behind), three **slivers of moon** thrown up and turning as they fade, twelve hanging motes. Anyone standing in the
  line bursts with their third of it (a flare, a ring, the garnish). Punch: heavy each; the bloom flares on the last.
- **Aftermath (0.9 to about 4.4).** Moonlight left hanging: the moon and its halo fade by 3.9, the gates by 1.4, the scored line glows until 4.1, the cracks cool until 4.3, motes hang along the line and keep falling from the moon for
  2.4 s more.

### Hits (`hit`)

A skill's hit on a body, in the blade's look: 0.04 s after the blow the cut shows as one clean slanted line through
the body (square to that screen's camera) inside a ring facing the camera. Uncommon and up: the garnish thrown along
the cut. Rare and up: the element bursts off the body at +0.12 (ice spears and chunks, drops and a crown, arcs, a
flare and motes). Legendary: a flare, a second parallel line at +0.13, motes left hanging at +0.3. Sizes: 3.2 studs
either side of the body at Common, x1.25 / x1.55 / x1.9 by tier (x1.3 more for the Moonrise Draw).

## 3. BEATS (for the sound owner)

The straight sword's voice: **thin, fast, clean steel.** A needle's hiss rather than a saber's whoosh, a bright ring
rather than a clang, and silence used on purpose: the line shows a beat after the blade, so the *shing* of the cut
lands late, on the line, not on the swing. Rarity escalates the way section 6 of the brief says: Rare adds the
blade's element (Frostfang: ice creaking as it grows, then a glassy shatter), Legendary a short riser and one deep
boom (Moonsteel: a soft, high, glassy shimmer for moonlight, never a synth pad).

Times are seconds from the cast's start unless marked `+` (after the catch). `tiers` says which rarities play the beat.

```json
{"move":"piercing_thrust","beats":[
 {"t":0.00,"tiers":"1-4","event":"charge-start","note":"the point gathers: a quiet rising steel hum on the tip, 0.3 s; T3 adds a faint ice creak, T4 a short airy riser"},
 {"t":0.26,"tiers":"4","event":"charge-peak","note":"the ring closes under the feet: a soft inward breath"},
 {"t":0.30,"tiers":"1-4","event":"release","strength":"light/skill/heavy/heavy","note":"the lunge: a tight, fast air transient (a needle's hiss, not a wide whoosh), peak on 0.30; T3-T4 thicker and longer"},
 {"t":0.34,"tiers":"1-4","event":"pulse","note":"each ring punched (T1: 1 at about 0.42; T2: 0.39, 0.47; T3: 0.37, 0.43, 0.50; T4: 0.35, 0.40, 0.45, 0.50): a short hollow pop of air, rising in pitch ring to ring"},
 {"t":0.55,"tiers":"1-4","event":"impact","note":"the point arrives: a sharp steel thock and a burst of air off the tip; T4 a deep boom under it"},
 {"t":0.62,"tiers":"1-4","event":"line","note":"the line shows: a clean, late shing (one bright ring of steel), the class's signature; longer at higher tiers (0.4 / 0.55 / 0.8 / 1.1 s)"},
 {"t":0.69,"tiers":"4","event":"pulse","note":"echo thrusts at 0.69 and 0.76: two quick thin stabs of air, each a step higher"},
 {"t":0.82,"tiers":"3","event":"burst","note":"Frostfang: ice growing along the line (a fast creaking crackle, 0.15 s)"},
 {"t":0.98,"tiers":"4","event":"burst","note":"Moonsteel: the delayed burst, a bright glassy bloom over one deep boom"},
 {"t":1.70,"tiers":"3","event":"aftermath","note":"the ice shatters (1.65 to 2.2): glassy breaks, chunks pattering down"},
 {"t":1.00,"tiers":"4","event":"aftermath-start","note":"moonlight hanging: a faint high shimmer fading to 3.5"}]}
```

```json
{"move":"flowing_parry","beats":[
 {"t":0.00,"tiers":"1-4","event":"charge-start","note":"the blade comes to guard: a soft, slow blade movement through air; the ring drawing in is a quiet inward breath"},
 {"t":0.30,"tiers":"1-4","event":"window-open","note":"the ting: the ring snaps shut on the blade. One small, clear, high steel ping (the approved Flowing Parry ring, short), peak at 0.44 when the flare pops"},
 {"t":0.30,"tiers":"3-4","event":"loop-start","note":"bed for the window (0.4 s): T3 ice creaking faintly as the spears grow; T4 a soft moonlight shimmer"},
 {"t":0.70,"tiers":"1-4","event":"window-close","note":"nothing caught: the hum stops, a breath of dust; T3 the ice spears shatter (small glassy breaks)"},
 {"t":"+0.00","tiers":"1-4","event":"catch","strength":"skill/skill/heavy/heavy","note":"the catch: a hard, bright steel-on-steel clang with a long clean ring, and the blow whipping away (a short whistle upward)"},
 {"t":"+0.10","tiers":"1-4","event":"line","note":"the counter cut shows: the late shing, lower and fuller than the thrust's; then the contact on the attacker"},
 {"t":"+0.16","tiers":"4","event":"pulse","note":"echo cuts at +0.16, +0.22, +0.28: three quick shings, rising"},
 {"t":"+0.30","tiers":"3","event":"burst","note":"Frostfang: ice bursting off the body, glass shatter"},
 {"t":"+0.52","tiers":"4","event":"burst","note":"Moonsteel: the delayed burst, a glassy bloom over one deep boom"}]}
```

```json
{"move":"moonrise_draw","beats":[
 {"t":0.00,"tiers":"4","event":"charge-start","note":"the riser: the world dims; light falls into the hilt (a rising airy shimmer with a low steel hum under it), the thumb clicking the guard at about 0.17 (the clip's Set marker)"},
 {"t":0.26,"tiers":"4","event":"charge-peak","note":"a held breath: everything but the hum drops out for 2 frames"},
 {"t":0.30,"tiers":"4","event":"release","strength":"ultimate","note":"the draw: one huge, clean steel shing with a long ringing tail (1.5 s), a fast air transient under it, peak on 0.30; the whole 40-stud line appears in this frame"},
 {"t":0.36,"tiers":"4","event":"hold","note":"the held beat (0.36 to 0.60): near silence. Only the blade's ring decaying and a faint high shimmer travelling away down the line"},
 {"t":0.60,"tiers":"4","event":"burst","note":"burst 1 (8 studs out; was 0.76): a sharp late shing and a bright glassy bloom"},
 {"t":0.74,"tiers":"4","event":"burst","note":"burst 2 (21 studs; was 0.89): the same, a step lower, further away"},
 {"t":0.88,"tiers":"4","event":"burst","strength":"heavy","note":"burst 3 (35 studs; was 1.02): the biggest, with the one deep boom"},
 {"t":1.15,"tiers":"4","event":"aftermath-start","note":"moonlight hanging: a soft, high, glassy shimmer bed, the moon risen over the far end; the clip sheathes at HoldEnd (1.15): a quiet steel slide and click"},
 {"t":4.50,"tiers":"4","event":"aftermath-end","note":"the last motes fade"}]}
```

Hit contacts (`hit`): the blow's contact as now, then at +0.04 a thin shing on the body (the line), Rare +0.12 the
element (ice crack and shatter), Legendary +0.13 a second shing.

## 4. What the Studio rounds taught (2026-11-10)

- **A torus's band grows with its radius.** At r 7 the kit's torus is a 3-stud white tyre; five of them down a
  Legendary's lunge whited the screen out. Big rings (over r 4.2) are the kit's flat bands now (`ring_thin`, or `ring`
  for a wide one); the thrust's punched rings stay tori (a flat band is edge-on from the side) but smaller and fainter.
- **`ArtKit.flare`'s second glow ball reads as a dome** over anything straight ahead of the caster. The module has its
  own smaller `flare` (one ball, a dim light: a bright one bleaches the sand).
- **Pale blades wash out to white.** Rings cool to `pal.edge` (the saturated end), not to the pale mid.
- **A dim held through the bursts greys them out;** it is the charge's only.
- **The line of a lunge starts behind the follow camera** (the camera is 12 behind where the fighter arrives, the
  lunge began 14 behind): it starts 2.5 studs behind the fighter instead.
- **Dust:** `T.dustSoft` at scale 1.5 in the ground's colour buried the ice and the line in brown; it is a breath now.
- From the camera behind, the Moonrise Draw's 40 studs compress into the middle of the screen: the moon over the far
  end, the three lines on the ground and the bursts growing with distance carry it. From the side the whole line reads.
- **(Round 5, the deeper Moonsteel palette.)** White is the flare's and the first frame's only: rings, the lance's body,
  cut-line bodies, cracks and gates start in the blade's colour and cool to its edge. A Legendary's punched rings are
  pairs of hairline bands. The Moonrise Draw got its off-axis pieces (the opening arc across the view, tall crescents
  left and right of the caster, a 30-stud moon above the head). Still pale: the moon and the burst crescents start at
  the palette's near-white core and take about half a second to reach lilac.

**Beat times that moved (2026-11-10, for the sound owner):** only the Moonrise Draw's. `hold` now ends at 0.60 (was
0.76); `burst` 1, 2, 3 are at 0.60, 0.74, 0.88 (were 0.76, 0.89, 1.02). Every beat name and every other time is
unchanged (`aftermath-start` stays 1.15, on the clip's HoldEnd).
