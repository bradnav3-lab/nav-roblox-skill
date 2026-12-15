# Brawler: the starter style (styles overhaul, 2026-11-11)

Owner: the Brawler session. Code: `src/client/Styles/Brawler.luau` (a `StylesRegistry.StyleModule`: `m1`, `cast`, `hit`,
drawn with `ArtKit`, `StyleKit`, `FX`, `WaterFX`). Clips: `art/anim/c_brawler.py`. Sounds:
`audio/pass/arts/style_brawler.py`. Brief: `docs/STYLES_RANGED_OVERHAUL.md`. Tier 1 (Common), garnish `air`.

## 1. Identity: displaced air and street dust

Plain punches and kicks, thrown clean. Nothing elemental, nothing that glows for long. Four pieces, and only these:

- **The pressure front.** A shallow lens of compressed air (a milky shell inside bent glass) rimmed by a bone-white
  band with a dust-brown shadow band outside it, thrown off the knuckles the way the limb was really going and opening
  as it flies. From the camera behind it is a disc opening past the fighter's outline.
- **The limb's wake.** The fist's or boot's real path, sampled every frame, as a tube of bent air round a pale core
  that thins behind it (0.7 thick on a punch, 0.95 on the kick, 1.05 to 1.1 on the skills).
- **The knuckle print.** A flat white disc face-on to the blow, 0.1 s.
- **The street answering.** Dust kicked off the ground by the foot that drives the strike, grit of the ground's own
  stone thrown by a stamp or a skid (it flies, clatters and lies there), a lane of dust torn up under a front, scuff
  marks, streaks of air beside a dash and up an updraft.

No crescents, no rings stacked up a column, no stones jumping out of the ground, no element. Colours are the look's
(`StyleLooks`): bone for the bands and cores, the palette's edge darkened for their shadow, dust in the ground's colour.

## 2. The chain (`m1`): left jab, right hook, right kick

The owner's three clips, untouched (hits on 0.233, 0.233, 0.200). The same beats on each, the kick one step bigger:

| Beat | When | Jab, hook | Kick (finisher) |
| --- | --- | --- | --- |
| The driving foot bites | hit - 0.09 | a puff of dust behind the lead (jab) or rear (hook) foot | bigger, with grit |
| Wake | hit - 0.11 to + 0.05 | 0.7 thick on the fist | 0.95 thick on the boot |
| Release | on the hit frame | print 2.1 across, a band to r 1.2, a front opening to 3.4 across over 2.6 studs, dust lifted under it | print 2.8, band r 1.6, front 4.6 across over 3.5 studs, a second front chasing it (2.8 across, 4 studs), grit swept along, a light screen punch |

The front's direction is the limb's own last motion pulled toward the target, so the hook's goes off across the body
and the kick's along its sweep.

## 3. Z: Haymaker (melee 7 x 6, hit on 0.30)

Clip `Brawler_Z_Haymaker` (0.733 s, Surge take `Gen_BrwZ2_3`): the right fist swings out wide and far round behind the
body as the chest coils 67 degrees and the weight sinks, then the whole body unwinds 180 degrees and the fist comes
round through the target at head height and on over the left shoulder, held.

- **Anticipation.** 0.04: the rear foot digs in (dust and grit thrown back). 0.09: a band of air closes on the cocked
  fist (r 2.3 to nothing, 0.15 s). 0.16 on: the wake, 1.05 thick, follows the whole loop.
- **Release (0.30).** Print 2.6; a band to r 1.9; the front leaves the knuckles and opens to 6.4 across, flying out to
  the move's reach (5 studs of travel, 0.36 s) with a second front in its wake (4 across); the lead foot stamps (dust,
  grit); a light screen punch. 0.345 to 0.435: the front's wash lifts a lane of dust off the ground under the line,
  three steps out to 7 studs.
- **Aftermath (to about 1.3).** The lane's dust hangs low and settles; the grit lies there 0.6 s.

## 4. X: Shoulder Rush (16-stud dash 0.30 to 0.533, stuns)

Clip `Brawler_X_ShoulderRush` (0.867 s, Surge take `Gen_BrwX2_4`): two driving steps as the left shoulder turns to the
front, then a long lunge with the shoulder and forearm rammed out ahead, braced.

- **Anticipation.** 0.05: dust squeezed out from under both feet, a band closing on the chest. 0.22: the rear foot
  kicks dust and grit back.
- **Launch (0.30).** Dust and grit thrown back off a 3-stud scuff mark, a faint band opening to r 2.4 across the
  line, a light screen punch.
- **The dash (0.30 to 0.533).** A bow wave (the lens, 2.6 growing to 5 across, with its bands) is carried 1.7 studs
  ahead of the root, on the root, so it is wherever the server really moves the body. The module measures the root's
  own travel: every 4 studs a thin, half see-through band is left standing in the air it burst through (r 1.1 to
  2.2), every 2.4 studs a stride's dust and a 3.6-stud streak of air beside the body.
- **The stop (0.533).** The bow wave is let go and flies on 4.5 studs, opening to 7 across; the feet skid (dust and
  grit thrown on forward, a second scuff mark).
- **Aftermath.** The lane's dust settles for about a second.

## 5. C: Uppercut (melee 6 x 6, hit on 0.233, the launcher: one step bigger)

Clip `Brawler_C_Uppercut` (0.633 s, Surge take `Gen_BrwC1_3`): a coiled dip with the fist swung back by the hip, then
the legs drive up and the fist scoops forward and rips up through the target to high over the head, held.

- **Anticipation.** 0.03: the dip presses dust out from both feet; a band closes on the dropped fist. 0.13 on: the
  wake, 1.1 thick, up the fist's whole rise.
- **Release (0.233).** Print 2.4 and the fist's own front thrown straight up (4.6 across, 6 studs). In front of the
  fighter **the updraft**: a flare of compressed air standing on the ground, 2.2 across at its lip growing to 6 across
  and 9 studs tall in 0.5 s, with five streaks of air thrown up round it one after another, fanning out into a V as
  they climb (0.3 s each); dust thrown high and six pieces of grit thrown 27 studs/s (they rain back about a second
  later); a 4.6-stud crack mark and a skirt of dust pressed out along the ground; a skill screen punch.
- **The top (0.333).** The air the fist carried bursts on upward from the fist (a small front, two streaks).
- **Aftermath (to about 1.7).** Dust hangs at 5 studs and drifts down, the grit lands and lies, the mark fades by 1.7.

## 6. The hit on a body (`hit`)

Every Brawler hit: the knuckle print face-on to the blow, a band snapping open, the air driven on through the body
and out the far side as a front, dust beaten out of it. Sizes by the hit's tier (the front opens to 3.5 studs across
for a jab, 4.8 for the kick, 5.3 for a skill, 6 for a hard one). Then by move: the kick's heels skid; the Haymaker drives down and
back (dust and grit off the ground behind, a second front on through); the Shoulder Rush throws a wide flat front off
the whole body and drags the heels (a scuff mark); the Uppercut tears the dust up under the body with streaks of air
climbing past it.

## 7. Sound beats (`style_brawler.py`; times from the cast)

Every layer is a body: a fist or boot through the air, cloth, grit under a shoe, knuckles on a body. The chain's three
recipes are Phase 1's, unchanged, with their picks.

| Move | Wind-up | Release | Tail | On a body |
| --- | --- | --- | --- | --- |
| Jab, hook | | a fast whoosh peaking on Hit | | a sharp punch; a hard punch |
| Kick | | a heavy whoosh peaking on Hit | | a deep kick, one boom |
| Haymaker | 0.04 the foot grinds in; 0.08 cloth | the big whoosh peaking on Hit (0.30) | + 0.05 the lead foot stamps; + 0.2 grit settles | the knockout punch, one boom, grit |
| Shoulder Rush | 0.04 cloth; 0.22 the rear foot | the rush of air from DashStart (0.30), 0.45 s | DashEnd (0.533): the skid | the body slam, one boom |
| Uppercut | 0.03 cloth; 0.06 the feet set | a rising whoosh peaking on Hit (0.233); + 0.04 the updraft | + 0.75 the grit lands | the crack under the jaw, the body's rush upward |

## 8. Lessons from the three Studio rounds, and what is weak or unchecked

- **Bone on pale ground and sky has no contrast.** Round 1: the bent glass alone was invisible on sand and the
  bone rims barely read. Every band is two-tone now (bone with a dust-brown shadow band outside it) and every body of
  air has a milky shell. The Brawler is still the quietest style on screen, by design; if it reads thin in play the
  first knob is the bands' and shells' opacity, not their size.
- **Bands stacked up a column read as the staff's rings, and seven standing streaks as a cage** (rounds 1 and 2): the
  updraft has no climbing band, and its five streaks are staggered, lean outward and are gone in 0.3 s.
- **Full-strength bands left along a dash read as hoops**, and the camera flies through them: the tunnel's bands are
  thin and half see-through. The Shoulder Rush is still the busiest move; its launch band was lightened after the
  last capture and that last change was not looked at again.
- The updraft's body (the funnel) is faint from behind; the streaks and the dust carry the move. C is the weakest of
  the three next to the bar: it reads as a clean launcher, not as a showpiece.
- The hit on a body and the dash's tunnel were looked at on a stand-in body and a scripted 16-stud carry in the
  review harness (sand floor, game camera). In real fights only the routing was checked: the chain kills real
  enemies through the module with a clean console; real-time captures came back too late to show the effects.
- Nobody has heard the sounds. The library has no shoe on dirt: the scuff, the skid and the settling grit are one
  slot of earth and stone scraped over the ground, at different lengths and pitches. The skills' contacts kept their
  Phase 1 picks.
- The Shoulder Rush's take never stands back up, so the clip ends braced and fades out. The three new clips were
  judged from numbers, offline sketches and the effect captures; `clips.py` does not read this file's `ALLOW` yet, so
  `build.py` reports them as failing on Surge's usual numbers.
