# Crossbow: the class's shots and moves (styles and ranged overhaul, 2026-11-11)

Owner: the Crossbow session. Code: `src/client/Ranged/Crossbow.luau` (a `RangedRegistry.RangedModule`: `cast`,
`flight`, `hit`, drawn with `ArtKit`, `RangedKit`, `FX`, `VolumeFX`, `WaterFX`). Brief:
`docs/STYLES_RANGED_OVERHAUL.md`. Weapons: repeater_crossbow (Rare, tier 3, shot `bolt`, garnish `iron`, hot iron
orange). Look and sound only: no frame data, damage or range changed.

## 1. What a crossbow draws

A crossbow is a machine: iron, smoke and sparks, never fire. Its shape language is the prod, a flat bow lying across
the stock, so everything the string throws is **straight and hard-edged**: bars and chevrons, never rings or balls.
Nothing is borrowed from an Art, a blade or another ranged class.

- **The kick** (`kick`, every shot): a hard flat bar of white air snapping wide across the line at the muzzle with a
  hot bar inside it, a **chevron** (two straight bars meeting at a point: the prod's own shape) leaving down the
  line, smoke kicked back off the stock, sparks off the rail, a glint where the bolt left, and the rail glowing with
  the heat of the shot (`railGlow`, read off the held model every time). A chevron's point is tipped up and ahead
  (`lift`), so it stands open toward the camera behind as a caret; lying flat it was a line from there (guide 1.1).
- **Colour:** every Neon piece starts from `look.neon` (`hotOf`): the palette's own orange at Neon came out lemon
  yellow. White is only the blink of air. Smoke is the soft dust sheet in grey (the fire's smoke sheet came out as a
  black cloud); embers are small dots (bigger ones read as a ball pit).
- **The bolt** (`makeBolt`, built from parts and two kit meshes): a thick charred shaft, an iron collar, a broad flat
  iron head (`ak_spike` pressed flat) with a glowing tip in a half-clear halo, three stubby vanes, a thin hot
  trail that grows in 0.05 s after the release. 3.6 studs at tier 3. It leaves from the rail and joins the server's
  line within a few studs.
- **Left where it lands** (`land`): buried to its collar (a bolt that skims in low noses down into the ground),
  juddering to a stop, with a flat bite of air across it, sparks, chips of the ground, a puff of smoke; out of range
  in the air it noses over, falls and lies there. In a body (`stick`) it rides the torso, leaning so the shaft shows
  (at most three at once). The flight's end and the hit arrive as two messages in either order: the hit reads the
  bolt's line and the server's hold from the flight's end when it has come (`ends`, 0.6 s).
- **Garnish:** `iron` is hot iron: orange Neon sparks that bounce and die, grey smoke (the soft sheet), scorch and
  embers. Any other garnish draws the same moves with chips of `look.neon`, pale dust and no scorch (`isHot`).
- **The element** (Rare and up): embers vent flat out of both sides of the rail on every shot; landings and hits
  leave a burnt patch with glowing cracks that cool, embers climbing out and a wisp of smoke for 1.8 to 2.8 s
  (`scorch`, `sear`); the bolt's head cools over the same time.

| | Common | Uncommon | Rare (repeater_crossbow) | Legendary | Mythical |
| --- | --- | --- | --- | --- | --- |
| Everything's size (`scale`) | x0.78 | x0.88 | x1 | x1.22 | x1.45 |
| Bolt, regular / Pinning | 3 / 4.5 | 3.3 / 5 | 3.6 / 5.4 | 4.1 / 6.2 | 4.6 / 6.9 |
| Kick bar (regular shot), across | 4.2 | 4.8 | 5.4 | 6.6 | 7.8 |
| Z: the third shot's bar across | 7 | 9 | 11 | 14 | 17 |
| Z: the third chevron across | 7.8 | 8.8 | 10 | 12.2 | 14.5 |
| X: line long, first chevron across | 9, 6.2 | 11, 7.8 | 14, 9.9 | 18, 12.8 | 22, 15.2 |
| Stake long, cracks across | 5.4, 4.4 | 6, 5.6 | 6.8, 7.2 | 7.8, 9.2 | 8.8, 10.8 |
| Layers | kick, chevron, bolt, dust, chips | + sparks down the line, a ground crack | + hot chevrons, embers venting, body charge, scorch that stays | + a white-hot heart for a frame, echo chevrons half again as big, bloom | as 4, bigger |
| Punch (Z last shot / X) | light / skill | skill / skill | heavy / heavy | heavy / finisher | finisher |
| Bolts stay, heat stays | 1.1 s, none | 1.4 s, none | 2 s, 1.8 s | 2.6 s, 2.3 s | 3 s, 2.8 s |

## 2. The moves

**Regular shot** (`m1`; release 0.167, next shot 0.5; clip `Crossbow_M1`). The kick on the release with a light
punch; the bolt flies 200 studs a second. On a body (`strike`): a hard flat bar across it, a chevron punched out the
far side, sparks and smoke back toward the shooter, the bolt left in it, and the wound searing for 1.6 s.

**Z Bolt Burst** (`bolt_burst`; shots on 0.30, 0.42, 0.54; done 0.873; clip `Crossbow_Z_BoltBurst`).
Anticipation (`brace`): dust under the stance, a chevron of air closing in on the muzzle, a glint growing on the bolt
in the rail, sparks scraped off the rail, the body charging and the rail starting to glow. Release: three kicks, each
a step bigger, the lever racking between them (a tick of sparks and a short hot bar along the stock), the rail hotter
with every bolt; each shot leaves a chevron standing a step further down the line and a step higher, so three
stand nested there after the third. The bolts leave hotter one after another (`burstOf` counts them per shooter): the third wears a glowing
sheath. The third shot: its kick 11 studs across, dust blown along the ground, a heavy punch, the rail venting
smoke and embers, the ground under the muzzle scorched. Aftermath (`vent`): the rail smokes and ticks for 2 s.

**X Pinning Bolt** (`pinning_bolt`; aimed while held, release 0.30, done 0.733; clip `Crossbow_X_PinningBolt`).
Anticipation: the same brace, bigger, then the breath: 0.07 s before the shot everything is still but one hard glint
across the bolt's head. Release: the widest kick (9.7 studs across), three chevrons leaving one behind the other down
14 studs of the line, the first the widest (9.9 across) and highest, smoke thrown back past the shoulder and out
of both sides, the ground under the line scuffed and burnt, a heavy punch. The bolt is half again as big, flies
inside a flat tinted pressure cone and leaves a chevron standing in the air every 7 studs. In the ground it lands as a regular bolt, bigger, under two crossed bars.
On a fighter (`stake`): a real iron stake 6.8 studs long is driven down through them into the ground in 0.07 s; the
slam throws two crossed bars along the ground, four chevrons racing outward, rocks, sparks and smoke; glowing
cracks (`ak_crack`, pulsing) on a burnt patch stay round it with embers climbing out. The stake is an iron rod half
a stud thick with a flat cap, glowing where it meets the ground. It stays for as long as the server holds them:
until the fighter's own Root ends (`EB_S_root`), the hold the flight's end gave, and never less than 0.6 s; then it
lifts out, and the burnt ground and cooling cracks stay another 1.8 s.

## 3. Clips (`art/anim/c_ranged_crossbow.py`)

Surge takes cut with `lib.baked`. The model holds nothing and the crossbow is welded along the left hand's -Z, so
`aimed()` writes a copy of each take (`<take>_cb`) with only the left wrist turned (the muzzle on a keyed aim line,
which is also where the muzzle's jump after each shot comes from) and the body turned a few degrees so the crossbow
shows left of the head from the camera behind. Run the file before `build.py`.

| Clip | Take | Id | Walking copy |
| --- | --- | --- | --- |
| `Crossbow_M1` | Gen_CbM1b_6 | <id> | `Crossbow_M1_U` <id> |
| `Crossbow_Z_BoltBurst` | Gen_CbZc_1 | <id> | `Crossbow_Z_BoltBurst_U` <id> |
| `Crossbow_X_PinningBolt` | Gen_CbXb_6 | <id> | `Crossbow_X_PinningBolt_U` <id> |

Markers: `Release` on the hit frame of the regular shot and X, `Shot1` to `Shot3` on Z, `Recoil` 0.42 on X. The
Pinning Bolt is aimed while its key is held, so its clip opens on the aim.

## 4. Sounds (`audio/pass/arts/ranged_crossbow.py`, the Crossbow tab on `/eb sounds`)

Every weapon layer is the licensed library's own crossbow recordings. Seven slots: `cb.rack` (latches), `cb.draw`
(the string hauled back), `cb.fire` (the snap and thunk), `cb.kick` (iron on wood), `cb.thud` (a bolt going in),
and the Rare layer from the library's searing takes: `cb.sear` (hot iron hissing) and `cb.fly` (the bolt's hiss,
looped on its flight). Three recipes: `repeater_crossbow.m1.1`, `bolt_burst`, `pinning_bolt`, with parts `cast`,
`travel`, `shot` (the landing) and `hit`. No boom and no riser: nothing above Rare exists.

## 5. Adding a crossbow

A row in `RangedLooks` (palette, `shot = "bolt"`, a garnish) and its config entry: the module, the clips and the
sounds are the class's. A garnish other than `iron` draws as a plain crossbow. A second crossbow wants the hot
layers (`cb.sear`, `cb.fly`) written by role the way the thrown class's are, so a cold one does not hiss.

## 6. Checked, and what the lead's files still need

Looked at in Studio (2026-11-12, three rounds: frame sheets from the game camera on the review floor, and the real
cast path in the arena): the regular shot, Z and X at tier 3; the stake on a stand-in body frame by frame and on the
Endless Dummy for real (rooted, the stake held until the Root ended, then gone); tiers 1 and 5 forced once on X.
On the real path the shot, Bolt Burst (three hits) and the Pinning Bolt each took health off the dummy, and a
Deckhand died to the shot and to the burst. Not looked at: the last changes (the skills' chevrons a quarter bigger,
less haze on X, and at tiers 4 and 5 echo chevrons in place of fat white rings that whited out the view), tiers 2
and 4, a wall landing, another player's shots, a plain (not `iron`) crossbow. Weak: from the camera behind the
crossbow hangs low under the left fist, half hidden by the body; the regular shot is modest. Nobody has listened to
the sounds (A plays until picked).

- `tests/Sounds.spec.luau`: take `repeater_crossbow` off `PENDING_SOUND_PASS` (its recipes are built; the test
  fails on `repeater_crossbow.m1.1: cb.fire at Release` until then).
- `tools/sound_ear.py render` stops on `m1: no marker Release` while the launcher's clips are not built; the
  crossbow's three recipes were rendered on their own (every option heard as a crossbow, peaks 0.69 to 0.89).
