# The fighting styles and ranged weapons overhaul (2026-11-11)

The owner, after the Arts and blades overhauls (`docs/ARTS_OVERHAUL.md`, `docs/BLADES_OVERHAUL.md`):

> look at how you did the overhaul animation sound and vfx for the arts and swords I need you to do the same thing
> for the different fighting styles and for the ranged weapons the rarer the style the more dramatic the special
> moves I need all the styles to have different animations and vfx for the regular punches same for the ranged
> weapons and the rarer the weapon the more dramatic looking vfx.

His go on the plan the same day: the style drama ladder below; **look and sound only** (damage, range, cooldowns
and every hit frame stay exactly as they are; new clips are retimed onto the existing frame data); **his own
Brawler punch clips stay**; ranged tops out at Rare for now and no sounds are built for tiers no weapon has.

This file is the brief. `docs/ARTS_OVERHAUL.md` sections 2 (the bar), 5 (sounds) and 8 (testing in Studio),
`docs/BLADES_OVERHAUL.md` section 4 (one move, four sizes) and `docs/ANIM_VFX_GUIDE.md` (camera 1.1, timing 1.2,
punch chains 1.6, his clips 1.7, Surge 1.9, real 3D 1.10) all hold. The approved Arts and the blades are the bar.

## 1. What was there

- All six styles drew one pale air smear and puff (`CombatFX.fistSmear`), whatever the style; self moves a
  forcefield orb. Ember Fist, River Fist and Vital Strike had no clips and no sounds and played the Brawler's;
  Iron Palm and Crane Wing had Phase 2a Surge clips but the Brawler's sounds; the Brawler's Z, X and C are
  hand-keyed poses from before Surge.
- Every ranged weapon fired the same small stone with a faint streak (`PowerFX.projectile`) and a puff off the
  hand; only the Slingshot had clips (hand-keyed) and sounds, and the other six borrowed them.

## 2. The styles

Styles have no rarity (all six are the bible's Base tier), so the tier is a drama ladder by how hard the style is
to get. The Sea 2 upgrades and the final styles go above it later: **leave them headroom** (the bible gives Dragon
Fist a fire dragon finisher; nothing here summons a creature).

| Style | Tier | Palette | What its strikes throw (garnish) | Identity (bible 7) | Moves |
| --- | --- | --- | --- | --- | --- |
| brawler | 1 Common | bone white, street dust | `air`: raw displaced air, dust kicked off the ground | plain street punches and kicks | 3-hit chain (the owner's clips); Z Haymaker, X Shoulder Rush (16-stud dash), C Uppercut (launcher) |
| iron_palm | 2 Uncommon | brass and tan | `dust`: heavy palm shockwaves, grit and stones off the ground | heavy, slow, guard-breaking (Hung Gar) | 4-hit; Z Iron Push (guard break), X Tiger Rake (3 hits), C Rooted Wall (self, super armor, 6-stud rise) |
| crane_wing | 2 Uncommon | white and sky blue | `feather`: light crescents of air, pale down that drifts | kicks and air combos | 4-hit; Z Crane Kick (launcher), X Flying Kick (18-stud dash), C Feather Hop (14-stud air dash, 2 hits) |
| ember_fist | 3 Rare | orange into deep red | `ember`: sparks and real licks of flame, scorch | fast burning jabs (Muay Thai speed) | 4-hit; Z Jab Flurry (6 hits), X Burning Knee, C Elbow Burst (2 hits, heavy knockback); all burn |
| river_fist | 3 Rare | clear blue | `water`: real water thrown off the hands, wet ground | flowing counters (push hands) | 4-hit; Z Push Hands (counter stance 0.5 s), X Redirect Throw, C Current Palm (12-stud cone, pulls 10, soaks) |
| vital_strike | 4 Legendary | white into violet | `needle`: thin precise flashes, pressure-point marks that hang on the body | precise strikes (hidden dojo) | 4-hit; Z Point Jab (guard break, cooldown slow), X Nerve Sweep (slow), C Meridian Lock (1 s stun) |

Looks are data in `src/client/StyleLooks.luau` (`pal`, `garnish`, `neon`, `tier`).

**Regular punches** (`m1`, drawn by the style's module): every style has its own chain clips and its own effect:
a trail on the striking limb through the swing (the style's material, at least 0.6 thick), a release exactly on
`spec.hitAt`, its garnish thrown the way the strike goes, and its own hit on the body (`hit`). A contact piece is
at least 2.5 studs across. The finisher is one step bigger. It is a regular hit: small next to a skill, but no two
styles may look alike, and a player must be able to name the style from one punch.

**Skills** (Z, X, C; `cast`): one size per style, the tier's row of the table in `docs/BLADES_OVERHAUL.md` section
4 (Common a clean technique; Uncommon the style's garnish as a second body and a ground mark; Rare the style's
element bursting on the release and staying 1.5 to 2.5 s; Legendary near an Art skill: charge on the body, a
white-hot heart for a frame, afterimages, a 3D shockwave, bloom, 2 to 3 s of aftermath). C is the style's biggest
move: one step up within its tier. Four phases, every move (anticipation, release on `hitAt`, impact, aftermath).

Rules that keep it honest:
- **A style stays a body technique.** The shapes come off fists, palms, elbows, knees and feet: pressure fronts,
  shock rings, afterimages of the limb, speed lines, the ground cracking under the stance, a held pose. Ember,
  River and Vital's element is what their strikes shed, grown up. No columns from the sky, no domes, no creatures,
  no weapons: those are the Arts' and the blades'.
- **Nothing borrowed** from an Art module, a blade module or another style (River Fist is not Tide, Ember Fist is
  not Flame: smaller, tighter to the body, its own shapes). Shared code is only `ArtKit`, `StyleKit`, `FX`,
  `WaterFX`, `VolumeFX`.
- **Real 3D** (guide 1.10) and the performance budgets (`FX.count`, `ArtKit.n`, `FX.detail`).
- The server's frame data does not move; mobility moves follow the root as it really travels; hit shapes are
  drawn at their real size (`spec.range`, `width`, `radius`, `angle`, `dashStuds`). Counters and self moves read
  for their real window (`spec.counterWindow`, `spec.activeFor`).

## 3. The ranged weapons

| Weapon | Class | Rarity (tier) | What flies (`shot`) | Palette | Garnish (release and hit) |
| --- | --- | --- | --- | --- | --- |
| slingshot | thrown | Common (1) | `stone`: a round stone | stone and bone | `grit`: chips and dust |
| throwing_knives | thrown | Common (1) | `knife`: spins end over end, sticks where it lands | steel blue-white | `steel`: small bright sparks |
| boomerang | thrown | Uncommon (2) | `boomerang`: spins flat, banks through its flight | warm wood | `wood`: chips and a whirl of air |
| chakram | thrown | Uncommon (2) | `chakram`: a steel ring spinning flat, singing | gold | `ring`: thin gold rings of light |
| hunting_bow | bow | Uncommon (2) | `arrow`: fletched, sticks and quivers | green and tan | `fletch`: feather barbs, a snap of air off the string |
| repeater_crossbow | crossbow | Rare (3) | `bolt`: short and heavy | hot iron orange | `iron`: hot sparks, a kick of smoke |
| firework_launcher | launcher | Rare (3) | `rocket`: a spark trail, a real firework burst | pink, blue, white | `firework`: coloured sparks, glitter, smoke |

Looks are data in `src/client/RangedLooks.luau`. Class moves (config `weaponClasses`): thrown Z Rapid Volley (3
shots), X Bouncing Shot (2 bounces); bow Z Charged Shot (pierces, held aim), X Arrow Rain (12-stud area at the aim,
5 hits, lands 0.4 s after the hit frame: not a projectile, `cast` draws all of it); crossbow Z Bolt Burst (3 shots),
X Pinning Bolt (roots); launcher Z Rocket (8-stud blast), X Cluster Barrage (4 shots).

**Regular shots:** every weapon has its own draw or throw clip, its own release (`cast` with `spec.move == "m1"`),
its own flying body (`flight`: a real 3D body, sized to read from 12 studs behind, with a trail in the weapon's
colour) and its own landing and hit (what flew is left there for a moment: a knife or an arrow stuck in, stone
chips, a ring biting and dropping, a burst of coloured sparks). The server flies every shot in a straight line: a
boomerang's bank or a chakram's wobble is drawn on the body, never on the path, and nothing returns to the hand
that the server did not send.

**Skills:** by class, sized by the weapon's rarity with the blades' tier table (`RangedKit.by(c.tier, ...)`), the
weapon's garnish and shot carried through, so a class module works for **any** weapon of its class at **any** tier
(switch on `look.shot` / `look.garnish` with a clean default). Rare gets the weapon's element bursting and staying
(the crossbow's hot iron and smoke, the launcher's real fireworks); the modules must also draw tiers 4 and 5
bigger for weapons added later. A ranged skill stays a shot: volleys, a charged shot with a pressure cone, a rain
of arrows, rockets. No beams from the sky, no creatures.

## 4. How the code is wired (the lead built this; owners do not edit it)

| What | Where |
| --- | --- |
| Looks | `src/client/StyleLooks.luau`, `src/client/RangedLooks.luau` |
| Contexts and small helpers | `src/client/StyleKit.luau` (`Ctx`, `by`, `limb`, `specOf`), `src/client/RangedKit.luau` (`Ctx`, `Flight`, `by`, `muzzle`, `origin`, `specOf`) |
| Module contracts and loading | `src/client/StylesRegistry.luau` (`StyleModule`: `m1`, `cast`, `hit`), `src/client/RangedRegistry.luau` (`RangedModule`: `cast`, `flight`, `hit`) |
| Routing | `CombatFX.castStarted` (styles and ranged go to their module and return), `CombatFX.localHit` / `onDamage` (`styleHit`, `rangedHit`, `weaponConfirmed`), `PowerFX.projectile` (a shot whose owner holds a ranged weapon is flown by its class's `flight`) |
| Clips | `StandIns.clipKey`: a move's own key first; a ranged class's Z and X borrow from another weapon of the class (hand-thrown ones from each other before the Slingshot) |
| Sounds | `SoundController` passes the ranged weapon as `item`, so a recipe's `elem.<role>` layers play that weapon's take (`StandIns.layerSlot`), in casts, landings, bounces and the flight loop |

A module with no file yet falls back to the old smear or stone, so the game runs while owners work. A module that
errors is switched off with one `[Styles]` or `[Ranged]` warning.

Notes for module authors:
- `hit(victim, spec, at, mine, tier, id)` replaces the plain impact. `spec` is nil on a victim's or onlooker's
  screen for a regular hit; draw from `tier` and the look then.
- A style module decides which limb strikes on each chain hit from its own clips (`StyleKit.limb(c, "RightFoot")`).
- `flight(f)` runs once per shot (each shot of a volley, and once for a bouncing shot: the same body flies on after
  a bounce). Build the body on `f.part` (its -Z is the way it flies) with `follow = f.part`; return `impact`
  (the landing, called once with where it stopped and whether it ended on a fighter) and `stop` (take the body
  away). `f.move` is `"m1"` or the skill's id: a Charged Shot's arrow is bigger than a regular one.
- Other players' effects: `FX.others` is set for you inside `cast`, `m1`, `hit` and `flight`; `ArtKit.cue` and
  `ArtKit.every` keep it. Set it yourself in any other delayed callback.

## 5. Owners

One owner per style and per ranged class. An owner writes only its own files:

| Owner | Module | Doc | Clips | Sounds |
| --- | --- | --- | --- | --- |
| Brawler | `src/client/Styles/Brawler.luau` | `docs/styles/brawler.md` | `art/anim/c_brawler.py` (Z, X, C only) | `audio/pass/arts/style_brawler.py` |
| IronPalm | `Styles/IronPalm.luau` | `docs/styles/iron_palm.md` | `art/anim/c_style_iron_palm.py` | `style_iron_palm.py` |
| CraneWing | `Styles/CraneWing.luau` | `docs/styles/crane_wing.md` | `c_style_crane_wing.py` | `style_crane_wing.py` |
| EmberFist | `Styles/EmberFist.luau` | `docs/styles/ember_fist.md` | `c_style_ember_fist.py` | `style_ember_fist.py` |
| RiverFist | `Styles/RiverFist.luau` | `docs/styles/river_fist.md` | `c_style_river_fist.py` | `style_river_fist.py` |
| VitalStrike | `Styles/VitalStrike.luau` | `docs/styles/vital_strike.md` | `c_style_vital_strike.py` | `style_vital_strike.py` |
| Thrown | `src/client/Ranged/Thrown.luau` | `docs/ranged/thrown.md` | `c_ranged_thrown.py` (and `c_sling.py`) | `ranged_thrown.py` |
| Bow | `Ranged/Bow.luau` | `docs/ranged/bow.md` | `c_ranged_bow.py` | `ranged_bow.py` |
| Crossbow | `Ranged/Crossbow.luau` | `docs/ranged/crossbow.md` | `c_ranged_crossbow.py` | `ranged_crossbow.py` |
| Launcher | `Ranged/Launcher.luau` | `docs/ranged/launcher.md` | `c_ranged_launcher.py` | `ranged_launcher.py` |

Anything an owner needs changed in a shared file (the kits, the registries, `CombatFX`, `PowerFX`, `StandIns`,
`SoundController`, the looks tables, the sound pipeline) goes in its report to the lead, not into the file.
Scratch files go in the owner's own subfolder of the session scratchpad.

## 6. Clips

Every new clip is a Surge take (guide 1.9; `art/anim/gen.py`), picked by its numbers and sheets and cut onto the
existing frame data with `lib.baked` (guide 1.7): same `hitAt`, same markers. `art/anim/c_blade_saber.py` and
`c_ice.py` are the worked examples; `tools/with_lock.sh anim ...` around `build.py`, `upload.py` and
`tools/gen_anims.py`. Prompt for drama that reads from the camera behind: big wind-ups, the whole body thrown in,
strikes landing beside or above the head.

- **Brawler:** the three chain clips are the owner's and are not touched. Z Haymaker, X Shoulder Rush and C Uppercut
  are remade with Surge.
- **Iron Palm, Crane Wing:** their Phase 2a clips stay unless one is weak by its numbers or its sheet next to the
  new styles' (then remake that one).
- **Ember Fist, River Fist, Vital Strike:** four chain clips and Z, X, C each (`style:<id>:m1:<n>`,
  `style:<id>:<move>:1`), with walking copies (`_U`) where the existing styles have them. The chain must swing
  (guide 1.6) and each style's chain must be its own motion: Ember Fist short fast boxing jabs, elbows and a knee;
  River Fist circular open-hand flowing strikes; Vital Strike straight two-finger and spear-hand jabs from a narrow
  stance.
- **Ranged:** one regular-shot clip per weapon (`ranged:<item>:m1:1`): the knives an overhand flick, the boomerang
  a sidearm sling, the chakram a backhand throw across the body, the bow a full draw and loose, the crossbow
  shouldered and fired with a kick, the launcher braced on the shoulder with recoil. The Slingshot's three clips
  stay unless clearly worse beside the new ones. Z and X per class, registered on one weapon: the hand-thrown set on
  `throwing_knives` (the boomerang and chakram borrow it), the bow's on `hunting_bow`, the crossbow's on
  `repeater_crossbow`, the launcher's on `firework_launcher`. The weapon is held in the LEFT hand
  (`Combat/Weapons.show`); a throw may leave from either hand, and the flight starts 1.2 over the root, 2 ahead.

## 7. Sounds

Built like the Arts' and blades' (`docs/ARTS_OVERHAUL.md` section 5): a cast layer in the wind-up, an air
transient peaking on the release, a short tail of the source's character, the contact on the target, escalation by
tier (Rare adds the element layer, Legendary a short riser and one deep boom). Every layer sounds like its source:
fists, palms and kicks on a body, cloth, breath of effort; fire for Ember Fist, water for River Fist, a dry sharp
tick for Vital Strike; rubber and stone, steel, wood, a singing ring, a bowstring and fletching, a crossbow's
mechanism and thunk, a firework's fuse, whistle and crackle. At most three layers at once.

One file per owner (stubs exist, already listed in `audio/pass/arts/__init__.py`), each its own tab on
`/eb sounds`; `audio/pass/arts/blade_saber.py` and `blade_kit.py` are the worked examples. Recipe keys:
`<style>.m1.<n>` and the move id for a style; `<item>.m1.1` per ranged weapon and the move id per class skill.
The thrown class's skills are shared by four weapons: write their weapon layers by role (`elem.release`,
`elem.fly`, `elem.hit`, ...) and name each weapon's element in the file's `BLADE_ELEMENTS` (`{"chakram":
"chakram"}`: the table is by item, whatever its name says), the way a tiered blade recipe does. The Brawler's and
the Slingshot's Phase 1 recipes live in `audio/pass/recipes.py` and `slots.py`: move them into the owner's file the
way `arts/tide.py` took Tide's (their tabs stay where they are); the Brawler's three chain recipes keep their
frozen picks unless the new ones are clearly better.

**New takes are made with ElevenLabs, never picked from the Creator Store** (the owner, 2026-12-02; 2026-12-10: every
future sound in the game): one take per slot, written in `audio/eleven/manifest.json` first, generated once. The steps
are `docs/NEW_POWERS_AND_SWORDS.md` "Sounds", then `python3 tools/sound_pass.py build` under
`tools/with_lock.sh sound ...` (it rewrites shared files). The owner listens on the board (one take per slot: option
A). The library takes the styles and ranged weapons shipped with (picked with `tools/sound_ear.py`) stay until a
sound is next touched.

## 8. Testing (Studio), lean

As `docs/ARTS_OVERHAUL.md` section 9 (and its section 6 "Check": the stage with `tools/art_review.py`, then the live
keys), with the owner's 2026-11-11 rule: **at most three Studio rounds per owner**
(build everything first; round 1 every move once, round 2 the fixes, round 3 confirm), one capture per move from
the game camera, the lock held under 20 minutes a batch, never while the owner is playing.

- Styles: `/eb style <id>` if it exists, else equip through the save; `/eb mastery 600` unlocks Z, X, C; press 1.
- Ranged: `/eb equip <weapon id>`, `/eb mastery 600`, press 4. `/eb refill`.
- **Hit a real enemy this time:** `/eb foe <id> [count] [ahead]` stands enemies in front (`/eb foe clear`); check
  the hit lands in the style's or the weapon's own look and that a shot leaves its body where it landed.
- `tools/check.sh` must pass for the owner's files; no `[Styles]`, `[Ranged]` or script errors in the console.

Report to the lead: what was built (clip ids, recipe count), what was looked at, what is weak or unchecked, and
anything needed in a shared file.
