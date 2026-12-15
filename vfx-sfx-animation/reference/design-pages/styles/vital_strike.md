# Vital Strike: the hidden dojo's style (styles overhaul, 2026-11-12)

Owner: the VitalStrike session. Code: `src/client/Styles/VitalStrike.luau` (a `StylesRegistry.StyleModule`: `m1`,
`cast`, `hit`, drawn with `ArtKit`, `StyleKit`, `FX`, `VolumeFX`). Clips: `art/anim/c_style_vital_strike.py`. Sounds:
`audio/pass/arts/style_vital_strike.py`. Brief: `docs/STYLES_RANGED_OVERHAUL.md`. Tier 4 (Legendary), garnish
`needle`, white into violet. Look and sound only: the frame data did not move.

## 1. Identity: precision, not size

Needle-thin lines that are very bright and very fast, a beat of stillness, then the burst. Five pieces, only these:

- **The lance.** A hairline of white-hot light off the fingers in a violet sheath, shot out to its full length in a
  frame or two and left hanging as it thins. It runs from the fingers, wherever the clip holds them, to the aim
  line at the move's reach, so a hand out wide still strikes the target in front. A thin ring snaps open across its
  far end (from behind: a circle opening past the fighter's outline). Rings are the kit's thin flat ring (a band 8%
  of its radius), so they stay hairlines at any size; the heavier bursts draw two, one inside the other.
- **The point.** A bead of light left on the victim's body where a strike landed (0.5 to 0.8 across), on the side
  turned to the attacker, a thin seal ring closing on it and staying, turning. It rides the body part, pulses and
  fades. The module remembers every point a body carries. An enemy's server model is only its hitbox: the points go
  on the body `EnemyController` draws (`bodyOf` finds it by where it stands); a body with no human parts (a
  creature, a training post) gets them laid out on its root (`BOX`).
- **The meridian.** A hairline joining two points on a body.
- **The afterimage.** The striking arm left standing in the air where it was, in violet, fading.
- **The stance answering.** A thin ring and four hairlines drawn in under the feet through a wind-up, hairlines of
  light falling into the fingers, a bead growing on them.

No pressure fronts, dust, crescents or element (other styles'); no sky columns, domes, creatures or weapons. White
has no contrast on pale ground and sky, so every white hair has its violet sheath and every ring a dark violet band
just outside it. The striking hand is read off the body (the fastest hand against the root), so walking draws nothing.

## 2. The chain (`m1`): left two-finger jab, right spear hand, left spear hand, lunging right thrust

Clips `VitalStrike_M1_1..4` (hits on 0.167, 0.167, 0.167, 0.233). The chain swings: left (chest 58 degrees right),
right (77 left, the left arm thrown back), left (112 right), then the finisher draws the right hand back behind the
head and drops into a lunge (123 left).

| Beat | When | Strikes 1 to 3 | Finisher |
| --- | --- | --- | --- |
| Hairline on the hand | hit - 0.12 to + 0.04 | 0.62 thick | 0.87 thick, an afterimage of the arm at hit - 0.06 |
| Release | on the hit frame | a white bead at the fingertips (0.8), the lance to the target 4.6 studs out, a ring to 3.2 across at its far end | bead 1.1, lance to 6 studs, ring 4.5 across, a second ring halfway, a star of six needles, an afterimage, a light screen punch |
| On a body (`hit`) | the hit | a point (left chest, right chest, belly), a ring to 2.7 across face-on, the tick's two crossing hairlines; the point pulses three times and is gone by 2.8 s | a point on the brow; hairlines join every point the body carries, one after another; 0.18 s later they all answer with a ring, motes hang 1.8 s |

## 3. Z: Point Jab (melee 7 x 5, hit on 0.30; guard break, slows cooldowns)

Clip `VitalStrike_Z_PointJab` (0.733 s): the right hand is pulled back out wide and held cocked, then jabbed straight
out at shoulder height, held.

- **Anticipation (0 to 0.30).** `ArtKit.charge` (violet, strength 0.5); the stance ring (r 4.5 to 1.3) and its four
  hairlines; hairlines falling into the hand, a bead growing on it; two afterimages of the arm (0.225, 0.26).
- **Release (0.30).** White-hot heart at the fingertips (1.5 across, two frames, then violet); the lance out to the
  move's reach (7 studs, 0.95 thick at birth); three rings snapping open along it, 3.3, 4.8 and 6.3 across; a skill
  screen punch.
- **The delayed burst (0.50), the pose held.** At the far end of the line: a heart, a star of eight needles 4
  long, a double ring to 7.2 across, a second screen punch.
- **Aftermath (to about 2.7).** Motes hang along the line.
- **On a body.** The lance goes on 3.4 studs out of the back; two 5-stud hairlines cross on the point (the guard
  breaks) inside a ring thrown open to 5.2 across; one big point on the heart inside a seal ring that closes from
  6 across to 2.5 and stays, turning, for the 3 s the cooldowns are slowed, its pulses coming slower (0.5, 1.2, 2.1).

## 4. X: Nerve Sweep (melee 8 x 8, hit on 0.30; slows)

Clip `VitalStrike_X_NerveSweep` (0.733 s): the right arm winds up across the body, then the body drops into a deep
crouch and the hand sweeps low across the whole front, left to right, held low.

- **Anticipation.** The charge (strength 0.6), the stance ring, the gather; three afterimages of the arm.
- **Release (0.30).** A hairline swept across the front at knee height, 6 studs out and as wide as the hit really
  is (8), drawn the way the hand went; seven needles of light (3.7 to 5.1 tall, 0.1 thick in a 0.26 sheath) stab down into the ground along it one
  after another (0.012 s apart) and stand there, a small ring at each foot; a thin ring races out low over the
  ground to 9 studs; a skill screen punch.
- **The delayed burst (0.52).** Every needle answers in the order it landed: a ring at its foot (3.8 across), a
  flash at its top; a second screen punch.
- **Aftermath (to about 2.6).** The needles stand 1.7 to 2.3 s and go out in turn; motes.
- **On a body.** A hairline across the knees, points on the hips, both thighs and both shins joined down each leg,
  and a ring closing round the feet that rides with the body for 2.6 s.

## 5. C: Meridian Lock (melee 7 x 6, hit on 0.30; a 1 s stun; the biggest move)

Clip `VitalStrike_C_MeridianLock` (0.733 s): both hands before the chest, then the body turns a quarter turn and the
right hand drives out at head height with the left arm thrown straight back; the pose is held to the end.

- **Anticipation.** The charge at full strength (0.8), the stance ring from r 7, two hairlines a tick falling into
  the hand, the striking arm lighting from the shoulder down to the fingers; three afterimages.
- **Release (0.30).** Heart 2 across; the lance (1.15 thick) out to 7 studs; four rings along it, 3 to 7.2 across.
- **Stillness (0.30 to 0.56).** Nothing new is drawn: the pose is held and the hairline hangs.
- **The burst (0.56).** At the far end: two stars of needles (twelve 6.5 long, six 3.2 long), a double ring to 11
  across and a second one, a hairline standing 6.5 studs through the point, a ring over the ground, violet cracks
  opening to 8 studs; a heavy screen punch.
- **Aftermath (to about 3.2).** The cracks and the motes stay 2.6 s.
- **On a body.** Eight points light down it top to bottom, 0.028 s apart (brow, throat, heart, belly, shoulders,
  thighs), hairlines joining them as they light. After the same 0.26 s of stillness they lock: every point flares
  white as its seal snaps shut, the meridians flash thick and hold, a ring closes on the body face-on (11 across to
  5.4) and holds round it, a shockwave ring (12 across) and a star of ten needles leave the body, a hairline stands
  through the spine, cracks open under the feet (the burst off a body is drawn once a cast, however many bodies it
  locks). Points and lines hold through the stun, pulsing; on its last frame they let go top to bottom and motes
  hang another 1.5 s.

## 6. Sound beats (`style_vital_strike.py`; times from the cast)

Dry and thin: a hand's whip of air, a sleeve, fingertips on a body, and the style's own sound, the point ringing
like a small hand bell. The chain's rings climb a step a strike.

| Move | Wind-up | Release | After | On a body |
| --- | --- | --- | --- | --- |
| Strikes 1 to 3 | | a thin whip peaking on Hit | | a dry tick, a short ring (pitch 1.0, 1.12, 1.26) |
| Finisher | 0.04 the sleeve | a longer whip on Hit (0.233) | | a hard snap, a ring at 1.5, and + 0.18 the points' answer at 2.0 |
| Point Jab | 0.03 the sleeve; a short riser into Hit | the whip on Hit (0.30), a higher one + 0.05 | + 0.2 the burst's ring | the snap, a bowl's long low ring (the seal) |
| Nerve Sweep | the sleeve; the riser | the sweep's whoosh on Hit, + 0.05 a snap of the sleeve (the needles) | + 0.22 the needles' ring | the snap, a low ring |
| Meridian Lock | the sleeve; the riser, longest | the whip on Hit; then 0.26 s of silence | + 0.26 a low whoosh, **the one deep boom**, a bowl ringing to about 2.8 | the tick and a short ring, then + 0.26 the hardest snap |

## 7. Lessons from the three Studio rounds, and what is weak or unchecked

- **The kit's torus is not a thin ring.** Its tube grows with its radius: round 1's rings were fat white hoops and
  the bursts read as targets. Every ring is the thin flat ring now, with a dark violet band outside it for pale
  ground; a point's seal is the wider flat ring so it does not thin to nothing.
- **Needles drawn 0.7 thick read as posts.** They are 0.1 in a 0.26 sheath and a stud and a half taller.
- **A lance along the forearm misses.** The clips hold the striking hand out wide where the camera sees it, so a
  lance on the arm's line flew off past the target (round 2). It runs to the aim line now.
- **A foe hits first.** A foe stood 4 studs ahead interrupts a cast thrown a second later: stand him there and throw
  the move in the same call. The style needs level 400, so a save put to level 5 cannot hold it (`/eb all`, and a
  Legion soldier at level 700 so he lives: `/eb foe cinder_soldier 1 5 0 700`).
- **Looked at:** every move frame-held from the game camera on the sand floor with a stand-in body (three rounds),
  and Z, X, C and the chain thrown at a real Legion soldier in round 3 (each landed, in the style's look, clean
  console; real-time captures, so the exact beats are the frame-held ones).
- **Not looked at:** the changes made after round 3 from the code review. The biggest: on a real enemy the points sat
  bunched on the hitbox's centre line (its server model has no body parts); `bodyOf` now finds the drawn body, and
  that was never seen in Studio. Also unseen: late casts on another player's screen (the wind-up used to be
  dropped), hits on this client's own body, two players, phones.
- **Weak:** from straight behind, the chain's first three strikes are small (a hairline, a ring 3.2 across and a
  point on a body the fighter mostly hides); the style reads best a little off-axis or on the victim's side. Point
  Jab's aftermath on a whiff is only motes: its three seconds of aftermath are the seal on a body. The Meridian
  Lock's first cast of a session makes about 200 parts in two frames (a possible hitch on a phone).
- **Clips:** judged from numbers, take sheets and offline sketches from behind, then seen playing in the effect
  captures; no `art/anim/review.py` pass. Nerve Sweep's take opens half a stud down (it blends in over the cast
  fade) and Meridian Lock ends in its held pose and fades out. The chain's second and fourth clips start away from
  where the one before ends: they want the 0.1 s chain fade (`AnimController` `SWUNG_INTO`, a shared file).
- **Sounds:** nobody has heard them. The riser is the shared `ult.riser`; the ring is a hand bell and a glass ting.
