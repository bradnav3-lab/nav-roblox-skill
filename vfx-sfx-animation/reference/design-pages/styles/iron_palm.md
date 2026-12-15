# Iron Palm: weight (styles overhaul, 2026-11-12)

Owner: the IronPalm session. Code: `src/client/Styles/IronPalm.luau` (a `StylesRegistry.StyleModule`: `m1`, `cast`,
`hit`, drawn with `ArtKit`, `StyleKit`, `FX`, `WaterFX`). Clips: `art/anim/c_style_iron_palm.py` (four remade) and
`c_2a_npc.py` (three kept). Sounds: `audio/pass/arts/style_iron_palm.py`. Brief: `docs/STYLES_RANGED_OVERHAUL.md`.
Tier 2 (Uncommon), garnish `dust`, brass and tan.

## 1. Identity: pressed air and the ground answering

Heavy, slow, rooted. Nothing elemental and nothing of the Stone Art's (no pillars, no boulders, nothing thrown).
Five pieces, and only these:

- **The seal.** A flat disc of pressed air stamped off the open palm, face-on to the blow: a pale milky slab inside
  bent glass (0.62 of the seal's width), a matt brass band standing outside the slab with a dark band as wide again
  outside that, and a second ring inside, like a coin. It appears at nearly full size, is pushed a stud and stops. (The Brawler's front flies off and
  opens; this one is stamped.)
- **The plates.** The palm's real path through the swing, left behind as a stack of thin discs (1.15 across, 1.5
  on the finisher) that close up.
- **The dust ring.** One blunt, matt ring of dust shoved through whatever the palm lands on.
- **The ground answering.** A crack mark and a puff under the planted foot, grit and small real stones hopping
  (`WaterFX.rocks`, the ground's own stone), furrows clawed through the dirt, a ring cracked out round the stance.
- **The hanging stones** (Rooted Wall only): real stones lifted off the ground, held while the armour holds, dropped.

Every rim carries its dark band and every body of air its milky slab: brass and tan alone vanish on sand.

## 2. The chain (`m1`): left palm, right palm, rising left palm, right palm slammed down

Hits on 0.167, 0.167, 0.167, 0.233 (the frame data did not move).

| Hit | Clip | Take |
| --- | --- | --- |
| 1 left palm | `IronPalm_M1_1` (kept) | `Gen_IpM1_3`: the chest winds 73 degrees and whips 117 round behind the lead palm |
| 2 right palm | `IronPalm_M1_2` (remade) | `Gen_IpM2_3`: the weight sinks 0.6, the chest whips 80 left, the rear palm drives across to 2.5 studs out |
| 3 rising left palm | `IronPalm_M1_3` (kept) | `Gen_IpM3_6`: the palm rips up from the hip to over the head on the left |
| 4 right palm slam | `IronPalm_M1_4` (remade) | `Gen_IpFb_5`: lifted 1.9 studs high beside the head, slammed forward and down |

Each hit: at hit - 0.08 the planted foot cracks the ground (a 2-stud crack mark, dust, two stones); the plates follow
the palm from hit - 0.11; on the hit frame the seal (3.4 studs across at the rim, 0.3 s, pushed 1.1 studs) is stamped
the way the palm was really going, with a smaller seal (2 across) pressed on 2.6 studs ahead of it and the dust
lifted under it. The finisher is 1.35 times bigger (seal 4.6 across), both feet crack, the ground under the palm
cracks (3.2 studs) and gives up four stones, and the screen takes a light punch.

## 3. Z: Iron Push (melee 7 x 6, hit on 0.30, breaks a guard)

Clip `IronPalm_Z_IronPush` (remade, `Gen_IpPa_6`): both hands draw back beside the ribs as the hips sink half a stud,
then the legs drive up and both palms shove out, one each side of the head, the body leaning in behind them, held.

- **Anticipation.** 0.04: both feet crack the ground. 0.10: a dark ring closes on each palm. 0.20: the plates follow
  both palms out.
- **Release (0.30).** Each palm stamps its own small seal. The front leaves them: one thick seal 6 studs wide at
  its rim (the move's real width) and 4.6 tall, its slab 0.95 thick, pushed 4.1 studs out to the move's real reach
  in 0.5 s, with two thinner plates stacked behind it (4.6 and 3.2 wide). The lead foot cracks the ground; a dark
  strip 6 x 3.7 is pressed into the ground under the front; a skill screen punch. 0.36 to 0.48: dust and stones are shouldered out
  along both sides of the strip, three steps out to 7 studs.
- **The break (0.54).** At its reach the front stops and cracks across its face (white, then dark); its dust drops and
  five stones are thrown on.
- **Aftermath (to about 1.6).** Dust hangs low over the strip; the stones lie 0.8 s and sink; the strip fades by 1.7.

## 4. X: Tiger Rake (melee 7 x 7, three hits on 0.30, 0.35, 0.40)

Clip `IronPalm_X_TigerRake` (the Phase 2a take `Gen_IpX_2`, cut again): the claw swings round behind the body, comes
round wide on the right and rakes across the whole front at 3 studs' reach as the chest turns 100 degrees, through
the three hits; then sweeps back.

- **Anticipation.** 0.05: the rear foot cracks the ground. 0.12: a ring closes on the claw. 0.20 on: the plates.
- **The rakes (0.30, 0.35, 0.40).** Each pulse is one rake: three parallel grooves (dark lines turning brass, 0.55
  thick, each with a pale edge, at 4.3, 5.2 and 6 studs from the fighter) drawn along an arc 115 degrees wide across
  the front, about 10 studs tip to tip, a segment at a time the way the hand goes. Each rake is tilted differently so
  the three cross (down to the left, down to the right, nearly flat). Under each: three gouges through the dirt
  (6 long), dust and three stones. Light screen punches, a skill punch on the last. No sheet of air between the
  grooves: a wide pale band read as a blade's crescent.
- **Aftermath (to about 1.7).** The furrows stay 1.3 s; their dust hangs; the stones lie and sink.

## 5. C: Rooted Wall (self, hit on 0.30, 6-stud rise, super armor 0.6 s; the biggest)

Clip `IronPalm_C_RootedWall` (kept, `Gen_IpC_1`): sinks into a low wide stance with the arms crossed, then throws
both arms out; stays low.

- **Anticipation.** 0.03: both feet crack the ground and a dark ring 12 studs across closes in on the stance.
  0.17, 0.26: stones round the fighter hop.
- **Release (0.30).** The seal is stamped flat on the ground under the feet (a pale slab 5.4 across, a brass ring
  round it, a thin lit ring inside) with its brass rim and dark band at the move's real radius, 12 studs across; the ground cracks across the whole ring (a white flash,
  then dark for 2 s); a low wall of dust 1 to 2 studs tall runs out to the rim in 0.46 s; dust rolls out at seven
  points; nine pieces of grit jump straight up; a heavy screen punch. **Fourteen real stones** (0.45 to 1 stud, the
  ground's own rock) lift off the ground between 2.3 and 5.3 studs out and rise 1.3 to 4.7 studs.
- **The hold (0.30 to 0.90).** The seal and its rim stay lit and the stones hang, turning, for exactly the armour's
  length (`spec.raw.superArmor`); a little grit trickles off them at 0.60.
- **The drop (0.90).** The stones fall as real rocks, clatter and lie 1.1 s; the seal fades; dust is knocked out where
  they land (1.14).
- **Aftermath (to about 2.3).** The cracks and the stones go.

## 6. The hit on a body (`hit`)

Every Iron Palm hit: the palm's print on the body (the seal's rim alone, snapping shut: 2.6 studs across for a palm,
3.5 the finisher, 4.4 a heavy skill), one blunt ring of dust shoved through it and 2.6 to 4.4 studs out the far
side, dust beaten out of it. Then by
move: the finisher cracks the ground under the body; the **Iron Push cracks the guard** (a crazed pane 5 studs across
in front of the body, six pale shards thrown back past it, a second ring, the heels dragged through a furrow); the
**Tiger Rake** leaves three slanted claw lines across the body instead of the seal; the **Rooted Wall** shoves the feet
out from under it (a low ring, a furrow, stones).

## 7. Sound beats (`style_iron_palm.py`; times from the cast)

Nine slots in three pools of its own (`ip_air`, `ip_body`, `ip_ground`), seven recipes, the one deep boom under the
three heaviest contacts only.

| Move | Wind-up | Release | Tail | On a body |
| --- | --- | --- | --- | --- |
| Palms 1 to 3 | Hit - 0.08 the foot bites the grit | a low thick whoosh peaking on Hit | | an open palm on a chest (each its own pitch) |
| Palm slam | | the big slow whoosh on Hit, the feet stamp | + 0.15 grit patters down | the slam, one boom |
| Iron Push | 0.04 the feet grind in | the big whoosh on Hit (0.30), the lead foot stamps | + 0.24 the front breaks (rock cracking); + 0.4 stones land | the slam, one boom, the guard cracking |
| Tiger Rake | 0.05 the rear foot | three tearing whooshes (0.30, 0.35, 0.40), each higher | + 0.12 the furrows (grit, long and low); + 0.5 stones land | a short hard palm per rake |
| Rooted Wall | 0.03 the stance grinds in, low | the stamp pitched down, one boom, the ground cracking (+ 0.03) | silence while the stones hang; + 0.6 they drop and clatter (1.3 s) | the slam |

The offline mix hears all 21 renders as the style's own source and nothing clips (loudest option of each at 0.90 to
0.92).

## 8. The three Studio rounds, and what is weak or unchecked

- **Looked at:** every move frame-held on the sand floor from the game camera (the Iron Push from the side too), with
  and without a stand-in body, three rounds; and live in every round on a level 700 Legion soldier stood 5 studs
  ahead: every move played its own clip, drew through this module and took health off him each time (Iron Push 4973
  to 3683, Tiger Rake to 3296, Rooted Wall to 3554 and shoved him out to 18 studs, the four-hit chain to 3490). No
  `[Styles]` or script errors.
- **Round 1 to 2.** A brass tint in the glass and Neon rims read as a honey shield and a yellow magic circle: the
  slab is pale now and every rim is matt brass with a dark band (only the Rooted Wall keeps one thin lit ring). Six
  dark strokes of air coming down round the Rooted Wall read as posts and went. The hit drew a second whole seal on
  top of the cast's: it is the rim alone now.
- **Round 2 to 3.** A rim inside the slab washed out from the camera behind: it stands outside the slab. The Tiger
  Rake's wide pale band read as a blade's crescent and went; its ground marks are flat strips, not soft decals.
- **Not looked at:** after the last capture the seal's dark band was widened (the thin one barely showed from
  behind) and its brass band no longer starts pale. Same pieces, new sizes and colours; nobody has seen it.
- **Weak.** From straight behind, a seal thrown straight ahead is half hidden by the fighter: the chain reads by
  its plates, the foot cracks and the rim showing past the body, and it is quieter than Ember Fist's or Vital
  Strike's chain (it is tier 2). The Iron Push's front reads far better from the side than from behind. The Tiger
  Rake's grooves are built from straight segments (eight an arc) and read a little like bundled sticks up close; it
  is also the heaviest moment (about 180 parts for a third of a second; other players' rakes draw one groove of
  three at range). The pressed strip under the Iron Push is the soot decal tinted to the ground: on sand it reads
  as a shadow.
- **Clips.** The four remade clips were judged from their numbers and offline sketches, then seen in the effect
  captures and live; the chain was not put through `chain.py`. The Iron Push never stands back up (the take holds
  its shove), so the clip ends braced and fades out. M1 2's rear foot slides 0.29 studs a frame at its worst as it
  draws in under the strike (allowed in the clip file).
- **Sounds.** Nobody has heard them. The library has little bare foot on dirt: the stamp's three options are a foot
  stomp, dirt impacts and a rock dropped on rocks. `tools/sound_ear.py render` stops on another owner's unfinished
  recipe, so this style's 21 mixes were measured with the tool's own mixer on these recipes alone.
