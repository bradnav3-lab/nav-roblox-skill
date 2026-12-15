# Ember Fist (styles and ranged overhaul, 2026-11-11)

Owner: the EmberFist session. Code `src/client/Styles/EmberFist.luau` (`StylesRegistry.StyleModule`: `m1`, `cast`,
`hit`), clips `art/anim/c_style_ember_fist.py`, sounds `audio/pass/arts/style_ember_fist.py`. Brief:
`docs/STYLES_RANGED_OVERHAUL.md`. Drama tier 3 (Rare), look `StyleLooks.ember_fist` (orange into deep red, garnish
`ember`). Look and sound only: damage, range, cooldowns and frame data are untouched.

## Identity: the coal

Fast burning jabs, elbows and knees. **Nothing leaves the body.** A knuckle, an elbow or a knee heats to a coal
through the wind-up (a glow riding the limb), drags an **afterglow** along its real path (hot volumes cooling white
to orange to red, 0.7 to 1.05 thick), and on the hit frame **spits**: a white-hot heart for a frame inside a glow at
least 2.5 studs across, a short cone of real flame tongues (`ak_flame_*` in Neon) the way the strike goes, hot
volumes curling up, and a shower of sparks (real slivers that fall, bounce, lie glowing and die). Skills fan the spit
out and leave the ground scorched. It is not the Flame Art: no fireballs, jets or pillars; every flame is under
6 studs and gone in under half a second, except the small ones guttering on the scorch. Nothing is shared with an
Art, a blade class or another style (only `ArtKit`, `StyleKit`, `FX`, `VolumeFX`, `WaterFX.chunks`).

**Colour:** Neon draws about twice as bright as its Color, so every Neon piece is set at half: the look's `neon`
(orange as seen), a hot yellow for the first frames, a deep red it cools to; white only in the heart, for a frame.
The first build used the palette's cream core and drew as pale discs on sand; tinted-glass heat shimmer and a
glass pressure front read as soap bubbles and were taken out.

## The moves (times in seconds from the cast; sizes in studs)

| Move | Clip (Surge take) | Beats | Size | Aftermath |
| --- | --- | --- | --- | --- |
| M1 1 jab | `EmberFist_M1_1` (left straight, the chest whips 91 degrees) | coal on the left fist 0.02 to 0.167; afterglow 0.06 to 0.24; spit on 0.167 | spit 2.5 across, tongues 1.5 to 2.6 | sparks 0.85 |
| M1 2 cross | `EmberFist_M1_2` (right, the chest whips 104 degrees the other way) | same on the right fist | same | same |
| M1 3 elbow | `EmberFist_M1_3` (left elbow across at head height) | coal on the elbow; the spit goes across, the way the elbow cuts | same | same |
| M1 4 knee (finisher) | `EmberFist_M1_4` (right knee up and across, the hips turn 110 degrees) | coal 0.02 to 0.233; spit up and forward on 0.233; a ring across the strike | spit 3.4, ring 4.8, tongues to 3.5 | a singe 3.6 across with two small flames, 1 s |
| Z Jab Flurry | `EmberFist_Z_JabFlurry` (five alternating straights, one every 0.085) | both fists kindle to 0.30 (embers drawn up off the ground to the body); six pops on the server's hits 0.30 to 0.40, fanned across the front, each with a line of light along the fist's path; a ring of heat across the line at 0.43; the fists' afterglow runs to 0.67 | fan 5.1 wide and 2.5 tall, 4.4 to 5.3 ahead; ring 10 across | sparks rain; scorch 6.8 across, five flames, embers, smoke: 1.9 s |
| X Burning Knee | `EmberFist_X_BurningKnee` (a crouch, then a leaping right knee) | the knee kindles to 0.30; on 0.30 the spit, a crown of nine tongues fanned up and out across the view, a ring racing out over the ground, four lines driven up through the target | crown 9 wide, 6.8 tall, 0.3 to 0.4 s; ground ring 11 across | sparks up and down; scorch 8 across, six flames, embers, smoke: 2.2 s |
| C Elbow Burst | `EmberFist_C_ElbowBurst` (right elbow across, the body unwinds, left elbow round into the front) | both elbows kindle, the body fills with heat (a light `ArtKit.charge`); 0.30 a slash of eight tongues laid along the first elbow's arc; 0.40 the burst: white heart, a star of twelve tongues facing the camera, two rings of heat standing across the line, six lines driven on the way the target is thrown | slash 9 wide; star 11 across; rings 13 and 8.4 across | the stance's ground cracked and glowing (7.5 across, 1.9 s); scorch 11 across, nine flames, embers, soot and smoke: 2.5 s |

Screen punch: none on a regular punch's release (the hit itself shakes, `CombatFX`); Z light on the first pop and
heavy on the ring; X heavy; C skill on the first elbow, heavy plus a bloom on the burst.

**The hit on the body** (`hit`, every hit burns): a white heart in a 2.5 to 4.4 stud glow, tongues of flame that
cling to the victim's torso and travel with it (0.5 s after a punch, 1.3 s after a skill), sparks thrown up and back
toward the screen, hot volumes; skills add a ring of heat face-on to the screen, soot, and a light. A flurry's six
hits in a tenth of a second draw one full burn and five small pops (one victim, 0.3 s).

## Clips

Seven Surge takes cut onto the existing frame data with `lib.baked`, plus their walking copies (`_U`). The chain
swings: jab (chest right), cross (chest left), elbow (right), knee (left). Each take, prompt and cut is written in
`art/anim/c_style_ember_fist.py`. Prompts that asked for "a boxing guard" came back small; the jab, cross and
flurry were prompted again without it.

## Sound beats (`style_ember_fist.py`; pools `ef_body`, `ef_swing`, `ef_fire`)

- Chain: a quick whoosh of the fist (`ef.jab`) with a small flare of flame (`ef.flare`) peaking on Hit; on the body a
  sharp smack (`ef.smack`) and a puff of fire (`ef.sear`). Pitches 1.1, 1.0, 0.92. The knee: a heavier whoosh
  (`ef.swing`), a bigger flare, a thud (`ef.thud`) over a low boom, the singe crackling for a second.
- Z: the fists kindle (`ef.kindle`, 0.03 to 0.30); three quick rising whooshes over the six hits; a flare on the
  ring (0.43); embers crackling to about 2.3. Each hit a short smack and puff.
- X: the knee kindles; the heavy whoosh peaks on Hit with the crown's burst (`ef.burst`); the knee lands over the one
  boom; the scorch burns (`ef.embers`) to about 2.6.
- C: the elbows kindle; a whoosh and a flare on Hit; a heavier whoosh, the burst and the one deep boom on Hit2
  (0.40); the ground burns to about 3.2.

## Checked (2026-11-11, three Studio rounds)

- Every move frame by frame from the game camera with the real effect code (`art/vfx/review.py`'s stage, a stand-in
  victim 4.5 studs ahead taking the style's own `hit` on the server's pulses). Round 1 was pale discs and bubbles
  (the Neon colours, the glass); round 2 read as fire; round 3 confirmed the last trims (fainter glow discs, no
  dust wave under C, lighter soot).
- Live on Harbor Thugs at level 5 (`/eb foe`): the four chain hits each played their own clip, took health off both
  foes and drew their flames; Z and C were cast (own clips, effects drawn) but landed nothing in that run; **X was
  never cast live** (the test character was in hit-stun both times it was tried). No `[Styles]` or script errors.
- Sounds were not listened to: 10 slots, 7 recipes, 21 offline mixes all heard as the style (`render`), peaks 0.52
  to 0.91.
- Not checked: night, another player's view of it, the walking copies, frame cost.

## What is weak

- A regular punch's glow still reads partly as an orange disc round the fist; on C the two rings are bigger on
  screen than the star of tongues.
- The cross lands across the centre, behind the head from the camera (every right straight Surge made does); the
  quarter turn of the chest and the effect carry it.
- The second elbow of C came back level, not rising, and the frame data gives the unwind between the two elbows a
  tenth of a second (3.5x the take): it reads as a snap, not a wind-up.
- The Jab Flurry's clip throws five punches over 0.34 s but the server lands all six hits in the first tenth; the
  pops are honest to the hits, so the last three punches only drag afterglow.
