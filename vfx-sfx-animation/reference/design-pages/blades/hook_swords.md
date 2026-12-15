# Hook Swords: the class's moves (blades overhaul, 2026-11-10)

Owner: the Hook Swords and Greatsword session. Code: `src/client/Blades/HookSwords.luau` (a
`BladesRegistry.BladeModule`, drawn with `ArtKit`, `BladeKit`, `WaterFX`, `VolumeFX`, `FX`). Brief:
`docs/BLADES_OVERHAUL.md` section 4. Blades: Hook Swords (Uncommon, tier 2, bronze) and Frost Sickle (Rare, tier 3,
frost). No Common or Legendary pair exists yet; tiers 1 and 4 are built and were tested by forcing the tier and a look
in the test harness.

## 1. Concept: the catch

A pair of hook swords doesn't cut, it **catches**. Every shape the class draws is a **hook**, a **link** or a **line
pulled tight**:

- **the claw**: a thick 3D crescent (`ak_blade`, in the blade's metal, or clear ice on a frost blade) under an edge of
  the blade's light (`ak_slash`, Neon, white for a frame then the blade's colour). Claws come in pairs and close on
  each other like the two hooks do.
- **the chain**: real links (`ak_torus_fat`, stretched, every other one turned a quarter) from each hook's tip to its
  claw. Slack, the chain sags; taut, a hard line of the blade's light runs down it (the **line of force**).
- **the whirl**: the same crescents linked nose to tail into a ring round the body.

Nothing here is a sword slash thrown forward, a column, a dome or a creature. **Colours** come from the blade's look
only (`c.look`): the claws and links are `pal.mid` leaning to `pal.edge`, light is `look.neon` with a white start.

**What the blade's element is made of** (`ELEMENT`, from `look.garnish`; anything not listed is metal):

| Element | Garnishes | Rare and up: charge | Bursts as | Left behind |
| --- | --- | --- | --- | --- |
| ice | frost | cold glass motes drawn to a sheath of light on each hook; the claws and links turn to clear ice | clear ice chunks and cold mist | a frost patch and standing ice spikes that shatter |
| water | drops, spray, coral | drops drawn to the hooks | real drops; on Chain Spin a body of water whirled on the chain | wet ground |
| arc | arcs | motes | short bolts | arcs crawling the ground |
| light | lantern, moon | motes | motes that rise and hang | motes rising off the ground |
| metal (default) | bronze, glint, rust, ... | sparks | hot sparks that fall, metal chips | a scorched scuff, embers |

## 2. The tiers at a glance

| | 1 Common | 2 Uncommon (Hook Swords) | 3 Rare (Frost Sickle) | 4 Legendary |
| --- | --- | --- | --- | --- |
| Hook Pull: a claw, horn to horn (studs) | 4.4 | 5.6 | 7 | 9.2 |
| ... the catch, both claws open | 11.9 wide | 15.1 | 18.9 | 24.8 |
| ... claw and chain thickness | 0.5 | 0.62 | 0.8 | 1.1 |
| ... on screen (gleam to the chains bursting) | 0.03 to 0.64 s | to 0.66 | to 0.90 (burst trail) | to 1.05 |
| Chain Spin: crescents in the chain | 5 | 6 | 7 | 8 (+ 8 afterimages) |
| ... the chain's ring on the last hit (radius) | 6 | 7 | 8.8 | 10, flying out to 15.5 |
| ... crescent thickness | 0.5 | 0.62 | 0.82 | 1.12 |
| ... on screen | 0.12 to 0.98 s | to 1.04 | to 1.12 | to 1.25 |
| Layers | claws, chains, line of force, hook trails, a heart on the catch, dust | + garnish shed off the tips and the haul, a ring off the lock, a gouge that stays, glowing links, a scuffed circle | + charge on the hooks, the element bursting on the catch and along the pulled line, afterimage, frost and ice left standing | + body charge and a closing ring, three afterimages, a second fat ring and a ground shockwave, stones thrown along the haul, the line going off piece by piece, glowing cracks, a light |
| Screen punch (catch / last spin hit) | light | skill | heavy | heavy |
| Aftermath | 0.6 s | 1.1 s | 2.2 s | 2.8 s |

The hit shapes are the server's: the catch stands at 0.93 of the real 10-stud reach, the haul is the move's real pull
(8 studs, stopped 3 studs short of the caster so the claws don't land on the fighter: 6.3 drawn), and every Chain Spin hit throws its shock ring out to the real 10-stud radius whatever the tier.

## 3. Z: Hook Pull (cone 40 degrees, 10 studs, pull 8, 1 hit)

Times are seconds from the cast's start. H = `spec.hitAt` (0.30). P = the clip's `Pull` marker (plain take 0.367, the
dramatic take 0.333). G = P + the haul (0.16 / 0.18 / 0.20 / 0.24 s by tier).

- **Anticipation, 0.03 to H:** a gleam gathers on each hook's tip (a white ball cooling to the blade's light inside a
  soft glow), growing until the swing. *Rare+:* a sheath of light swells along each hook and its element is drawn in
  from the air round it. *Legendary:* the body fills with the blade's light (`ArtKit.charge`), a ring closes on the
  feet (7 studs to 1.4) and dust lifts.
- **The throw, Swing (0.217 / 0.20) to H:** the hooks' own trails (three ribbons in the blade's plane, in its gleam,
  on the real meshes of both hands) run from the swing to the end of the haul. At H - 0.09 each hook throws its claw:
  it swings out wide on its chain (the links run out behind it, sagging), reaching its side of the catch at
  H - 0.025. *Rare:* one afterimage of each swing; *Legendary:* three.
- **Release, H:** the two claws snap shut on each other (the catch), 9.3 studs out and 3.2 to 4.2 studs above the
  root so the camera behind sees them over the head, standing face-on to it: open, they bulge out to the sides;
  shut, they turn up and cross like a pair of hooked horns, the chains running up to them from the hooks. A white-hot heart (2.4 / 3.1 / 4.2 / 6
  studs), sparks and the blade's garnish thrown back at the caster, and the chains go taut: a hard white line runs
  each chain for a frame, then holds in the blade's light. *Uncommon+:* a thin ring off the lock, standing across
  the line. *Rare+:* the element bursts off the catch. *Legendary:* a second fat ring (to 14 studs), a ring across the
  ground (9 studs) and a wave of dust.
- **The strain, H to P:** the claws shake against the chain.
- **The haul, P to G:** the lines flash white again and the catch is dragged the real 8 studs back to the caster.
  The ground under it is gouged (a dark split every 1.6 studs; *Rare+* the blade's light burning in it), dust comes
  up where the catch stood. *Uncommon+:* garnish off the claws. *Rare+:* a second screen beat, and the element is
  left where the catch stood. *Legendary:* stones thrown out either side of the gouge.
- **Impact and aftermath, G on:** the claws let go and open, a smaller heart where they arrive, garnish thrown out
  both sides. *Rare+:* the element bursts where the line was, stepping from the caster back out to the catch (3
  bursts, Legendary 5 with hearts and the element left on the ground). The gouge fades over 0.6 / 1.1 / 2.2 / 2.8 s;
  frost and standing ice stay 2.2 to 2.8 s and shatter.

### Sound beats: Hook Pull

| Beat | Time | Tiers | What happens |
| --- | --- | --- | --- |
| charge | 0.03 to H | 3, 4 | the hooks charge (frost drawn in); Legendary: the body charges |
| throw | H - 0.09 (0.21) | all | both claws leave the hooks, the chains run out (a short double metal whoosh and chain rattle) |
| catch | H (0.30) | all | the claws lock and the chains snap taut: the move's main transient (metal clack + a taut ring); Rare+ the element bursts (ice crack) |
| pull | Pull marker (0.367 plain, 0.333 dramatic) | all | the haul starts: the line sings, the ground is gouged (a dragged scrape, 0.16 to 0.24 s) |
| arrive | Pull + 0.16 / 0.18 / 0.20 / 0.24 | all | the claws let go at the caster, chains burst (a light metal scatter) |
| trail | arrive + 0.10, + 0.145, + 0.19 (Legendary to + 0.275) | 3, 4 | the element goes off along the pulled line, near to far (ice cracks) |
| hit | when the hit lands (H) | all | on the victim: two hooks close on the body, then 0.24 s of drag |

## 4. X: Chain Spin (area round self, radius 10, 3 hits)

H1, H2, H3 = the server's pulses (0.30, 0.50, 0.70; the clips' `Hit`, `Hit2`, `Hit3`). S = the clip's first `Swing`
(0.117 plain, 0.10 dramatic).

- **Anticipation, 0.02 to S:** a gleam on each tip, dust off the planted feet. *Rare+:* the hooks charge.
  *Legendary:* the body charges.
- **The chain forms, S to H1:** the crescents come off the body as a tight bundle 2.6 studs out and unwind into a
  chain: 5 / 6 / 7 / 8 thick crescents linked nose to tail by links (glowing links from Uncommon), bulging outward,
  on a ring round the chest that spins the way the body really turns (read off the right hook's tip) at 19 to 24
  radians a second. The ring's plane tips 12 degrees toward the camera behind and wobbles 9 to 15 degrees, so it
  reads as a whirling chain, not a flat disc. The hooks' own trails run through each of the three turns.
  *Rare+:* the element rides the chain (an ice spike off every link, pointing out; a water blade whirls a body of real
  water round on it). *Legendary:* every crescent drags an afterimage a step behind and a step wider.
- **The three hits, H1, H2, H3:** the chain steps outward with each (0.66, 0.83, 1.0 of its final radius) and is
  kicked out and settles on every hit. On each: white-hot hearts flash round the chain, a ring races out along the
  ground to the real 10-stud radius, garnish is thrown off along the turn. *Rare+:* the element comes up out of the
  ground on a ring that grows each hit (ice spikes that stand until after the last hit, crowns of water, sparks).
  The last hit is the big one: a white fat ring, the dust wave, *Uncommon+* a scuffed circle left on the ground,
  *Legendary* glowing cracks and stones at four points, a second tilted ring out to 12.5 studs, a light.
- **Land (the dramatic take only, 0.783), Rare+:** the spinning jump comes down: a ring, dust, the element left under
  the feet.
- **Aftermath, H3 on:** the chain flies apart (the ring grows 20 to 55 percent, slows and fades over 0.28 / 0.34 /
  0.42 / 0.55 s); a water body lets go and falls; the scuffed circle, frost and ice stay 1.1 to 2.8 s; the spikes
  shatter.

### Sound beats: Chain Spin

| Beat | Time | Tiers | What happens |
| --- | --- | --- | --- |
| charge | 0.02 to H1 | 3, 4 | the hooks (and at Legendary the body) charge |
| spin-up | Swing (0.117 / 0.10) | all | the chain unwinds off the body (a rising whirl, chain links) |
| hit 1 | H1 (0.30) | all | first pass: whoosh + ring out to 10 studs |
| hit 2 | H2 (0.50) | all | second pass, a step wider (pitch it up) |
| hit 3 | H3 (0.70) | all | the big one: the widest ring, dust wave; Rare+ the element comes up all round (ice); Legendary the ground cracks (one deep boom) |
| land | Land (0.783), dramatic take | 3, 4 | the jump lands: a stamp and a ring |
| scatter | H3 to H3 + 0.28 / 0.34 / 0.42 / 0.55 | all | the chain flies apart and fades (a falling whirl, links scattering) |
| shatter | about H3 + 0.35 to 0.55 | 3 (frost), 4 | the standing ice spikes shatter and fall |
| hit | each pulse that lands | all | on the victim: a crescent raked across the body along the turn |

## 5. Hits (`hit`)

- **Hook Pull:** two hooks (the claw's body and edge) close on the body from either side, facing the attacker; a heart;
  garnish thrown back toward the attacker; then for 0.24 s a taut line of the blade's light from the body back to the
  attacker (white on the first frames), speed lines off the body's back and dust off its heels while it is dragged.
  *Rare+:* the element bursts. *Legendary:* a ring.
- **Chain Spin:** a crescent of light raked across the body along the turn, sparks, *Rare+* the element,
  *Legendary* a heart.
- On the victim's screen there is no spec: the module finds the attacker (the nearest fighter holding that blade) and
  reads which of the class's clips it is playing.

## 6. Notes for whoever changes it

- The held hooks are found as the kit meshes welded to each hand (`heldOf`): the far end of a hook is half its mesh
  length down the part's -Z. The server's invisible `Blade` boxes (`c.blade`, `c.offBlade`; the left one arrived during
  this work) are only the stand-in while the kit loads; the module doesn't depend on them.
- Claws, links and crescents ride invisible carrier parts a ticker moves (`FX.mesh` `follow`), so the kit pieces
  stay pooled and fade with the other-players opacity setting.
- Budgets: one cast is at most 2 claws x 2 meshes + 20 links (Hook Pull) or 8 x (2 + 1 + 1 + 1) meshes (Chain
  Spin at Legendary), plus two short-lived line meshes a frame per taut chain; garnish is `minor`; counts go through
  `ArtKit.n`.

## 7. Round notes (2026-11-10, Studio captures from the camera behind)

- Round 1: the catch at chest height 9 studs ahead sat exactly behind the fighter's head, and two claws shut side by
  side read as a ring. It now stands 3 to 4 studs above the root and the shut claws turn up and cross.
- White fat rings (`ArtKit.ring` `fat`, white, t 0.1) read as plastic doughnuts and a dust wave at scale 1 buried the
  aftermath in brown: rings are thin, tinted and at t 0.35 to 0.5; dust waves run at scale 0.3 to 0.4 on the last
  beat only.
- Trails run on real time: `stretch()` lengthens their lifetime under a slowed review so their shape shows.
