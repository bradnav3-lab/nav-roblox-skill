# Thrown: the class's shots and moves (styles and ranged overhaul, 2026-11-11)

Owner: the Thrown session. Code: `src/client/Ranged/Thrown.luau` (a `RangedRegistry.RangedModule`: `cast`, `flight`,
`hit`, drawn with `ArtKit`, `RangedKit`, `WaterFX`, `VolumeFX`, `FX`). Brief: `docs/STYLES_RANGED_OVERHAUL.md`.
Weapons: Slingshot and Throwing Knives (Common, tier 1), Boomerang and Chakram (Uncommon, tier 2). Tiers 3 to 5 are
built for weapons to come (bigger, the weapon's `look.neon` bursting and staying) and have not been looked at.

## 1. Concept: the spin and the line

A thrown weapon is a thing spinning down a straight line. The class draws two shapes and nothing else: **lines** of
displaced air along the shot's path (a stretched `orb`, white to the weapon's colour, opening in a blink) and
**rings** standing across it (an `ak_torus`: end-on from the camera behind, a ring is the shape that reads). What
flies is the weapon itself: `flight` clones the held weapon's own mesh (`EB_Weapon.Weapon_<item>`), so the knife in
the air is the knife that was in the hand, and the held one is hidden for a quarter second on the release (this
client only). The server flies every shot straight; curves and wobble are on the body, and nothing comes back.

| Weapon (`shot`, garnish) | Release (`cast`, `m1`) | In flight | Lands (ground or wall) | On a body (`hit`) |
| --- | --- | --- | --- | --- |
| Slingshot (`stone`, `grit`) | the band's two halves whip forward off the fork, a pop of air across the line, grit off the pouch | a 1.2 stud stone tumbling, a pale streak | cracks: a pale flash, its chips thrown back and left lying, dust | a crack flash, chips off the body, a dust puff |
| Throwing Knives (`knife`, `steel`) | one hard thin line off the fingers, a glint, sparks | the knife (3.4 studs) end over end, its spin plane turned so it shows from behind, a ribbon swept by its two ends | sticks point first, a third buried, quivers, stays 1.7 s | the knife left in the torso 1.2 s (leaning, so its handle shows), a hard line across the body, a ring, sparks |
| Boomerang (`boomerang`, `wood`) | thin pale rings of the air it drags, tipped the way it was slung, a line down the throw, chips | spinning flat and tipped back inside a pale ring, swinging 2 studs out of the line and back in, thin rings of air left behind | knocks: a ring of air, splinters, and the wood rebounds, tumbles, lies there and fades | a ring of shoved air, the whirl flung off, splinters; the wood glances off and drops |
| Chakram (`chakram`, `ring`) | two gold rings across the line, one flat off the hand, a gleam down it | the ring (3.3 studs) spinning flat with a precessing wobble inside a gold shimmer, a gold ring left standing every 12 studs | bites: stands on its edge in what it hit, sings three gold rings, then tips over and drops | a thin gold line through the body, two crossed gold rings; the ring glances off and drops |
| anything else | a ring across the line and a flare in `look.neon` | a ball in `look.neon` with a ribbon | a flare, a ring, the garnish | a flare and a ring |

A ricochet (the Bouncing Shot off a body, a deflected shot) is seen by the body's ticker when the server turns the
shot: a white flash, a ring across the new line, the garnish thrown, and the body spins 1.3 times faster.

## 2. The skills, by tier (`RangedKit.by(c.tier, ...)`)

| | 1 Common | 2 Uncommon | 3 Rare | 4 Legendary | 5 |
| --- | --- | --- | --- | --- | --- |
| Flying body's size | x1 | x1.1 | x1.22 | x1.36 | x1.5 |
| Release and landing size | x1 | x1.15 | x1.3 | x1.5 | x1.7 |
| Z Rapid Volley: each shot's lane (length, thickness) | 7, 0.5 | 9, 0.55 | 12, 0.65 | 15, 0.8 | 18, 0.9 |
| ... the last shot's ring across the line | 3 | 3.8 | 4.8 | 6 | 7 |
| X Bouncing Shot: the lane | 9, 0.6 | 11, 0.7 | 14, 0.8 | 18, 1 | 22, 1.1 |
| ... three rings down the line, the first this wide | 3.2 | 4.2 | 5.5 | 7 | 8.5 |
| Screen punch (Z / X) | light / skill | skill / skill | heavy / heavy | heavy / finisher | finisher |
| Layers | the lanes, rings, dust, a pinch of garnish | + the garnish as a second body (shed through the wind-up, thrown with the release, a whirl or a fan of gold rings on X) and a ground mark | + `look.neon` flaring on the release, the landing and the hit, a body charge, motes that stay 1.5 to 2.5 s | + a white ring on the release and the hit, a flare down the line | as 4, bigger |

Four phases: **anticipation** (`gather`: dust under the stance, a ring drawn in onto the weapon hand, a glint that
grows; on X the weapon's whirl spins down onto the hand, or the pouch charges for a slingshot), **release** exactly
on `spec.hitAt` and each later shot at `+ spec.projectile.spacing`, **impact** (the flight's landing and `hit`),
**aftermath** (`settle`: dust and the garnish coming down in front of the thrower; the bodies left where they
landed). The Bouncing Shot's body is drawn 1.25 times bigger and spins faster.

## 3. Clips (`art/anim/c_ranged_thrown.py`; the Slingshot's three stay in `c_sling.py`)

Surge takes cut onto the frame data (release on 0.167 for a regular shot, 0.30 for Z and X; markers `Release`,
`Shot1` to `Shot3`). Every throw is the left arm's: the weapon is welded to the left hand.

| Spec | Clip | Asset (walking copy) | Motion |
| --- | --- | --- | --- |
| `ranged:throwing_knives:m1:1` | `Knife_M1` | <id> (<id>) | an overhand flick over the left shoulder |
| `ranged:boomerang:m1:1` | `Boomerang_M1` | <id> (<id>) | a sidearm sling, wound up behind the head |
| `ranged:chakram:m1:1` | `Chakram_M1` | <id> (<id>) | a backhand across the body |
| `ranged:throwing_knives:z:1` | `Knife_Z_RapidVolley` | <id> (<id>) | three flicks: in, out, in |
| `ranged:throwing_knives:x:1` | `Knife_X_BouncingShot` | <id> (<id>) | a deep wound crouch, a low skimming hurl |

The Boomerang and the Chakram play the knives' Z and X (`StandIns.clipKey`). The Slingshot's hand-keyed clips were
kept: a slingshot is drawn and loosed, and they read as that beside the new throws.

## 4. Sounds (`audio/pass/arts/ranged_thrown.py`, the board's "Thrown" tab)

Six recipes: one regular shot per weapon (`<item>.m1.1`), `rapid_volley`, `bouncing_shot`. Thirty slots: six roles
(`draw`, `release`, `fly`, `land`, `bounce`, `hit`) for each of four elements (`sling` rubber and stone, `knife`
steel, `boomerang` wood, `chakram` a singing ring), plus six plain role slots the offline render mixes for the two
shared skills. The skills name their weapon layers by role (`elem.release`); `BLADE_ELEMENTS` maps the weapon to its
element and the game plays `elem.<element>.<role>`. Recipe parts: `cast` (the draw under the wind-up, the release on
`Release` or `Shot1` to `Shot3`), `travel` (`fly`, looped while the shot is in the air), `shot` (`land`), `bounce`,
`hit` (the weapon's contact over `body.light`). The Slingshot's Phase 1 pool, slots and recipes moved here.

## 5. Adding a thrown weapon

Give it a row in `RangedLooks` (`shot`, `garnish`, palette). A new `shot` flies as a bright ball until `makeBody`,
`tiltOf`, `spinOf`, `land` and `hit` get a branch for it; a new `garnish` sheds bright chips until `shed` does. Its
own mesh flies if the kit has `Weapon_<item>`. Sounds: an entry in `BLADE_ELEMENTS` and six `elem.<element>.<role>`
slots, and a `<item>.m1.1` recipe.

## 6. Checked, and what the lead's files still need

Looked at in Studio (2026-11-12, three rounds of frame sheets from the game camera on the review floor, plus the
real cast path against `/eb foe deckhand 2 20`): every weapon's regular shot at a body and at the ground, Z and X for
each weapon at least once, tier 3 and tier 4 forced once each to prove the branches run. Not looked at: tier 5, a
wall landing, another player's shots, a deflected shot. Nobody has listened to the sounds (A plays until picked).

- `art/anim/clips.py`: import `c_ranged_thrown` and add it to an `ALLOW.update(getattr(_m, "ALLOW", {}))` loop
  (today `c_sling.py` imports it so the clips build, and `build.py` prints FAIL for the five clips because their
  allowances are not merged; the numbers are Surge's usual ones, listed in the file).
- `tools/sound_ear.py` render: mix a ranged class's shared skills once per weapon element (as `blade_plays` does for
  blades); today they are mixed with the plain role slots. `tools/sound_pass.py`: add the thrown elements to
  `elements` so `SoundController` preloads their takes.
