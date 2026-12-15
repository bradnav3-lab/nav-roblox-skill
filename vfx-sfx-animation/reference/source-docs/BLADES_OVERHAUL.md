# The blades overhaul (2026-11-10)

The owner, after approving the Arts overhaul (`docs/ARTS_OVERHAUL.md`):

> go through all of the sword moves and make the regular hits the same with just a little twist the animation can be
> the same, but have like a different color gleam or a little vfx coming off of it for the different swords. now the
> moves for the swords need different animations and need to look way more dramatic depending on the rarity of the
> sword. they should almost look as dramatic as the arts in an anime way and the sounds for all the moves should be
> better and like how the arts sounds are now.

His answers the same day: **all 17 blades** in the 7 melee classes (ranged weapons wait); moves stay per class, with
**rarity tiers**; **look and sound only** (damage, range, cooldowns and every hit frame stay exactly as they are).

This file is the brief. `docs/ARTS_OVERHAUL.md` sections 2 (the bar), 5 (sounds) and 8 (testing in Studio), and
`docs/ANIM_VFX_GUIDE.md` (camera 1.1, timing 1.2, swords 1.5, real 3D 1.10) all hold.

## 1. What was there (2026-11-10)

- Every blade drew the same pale steel trail and the same steel hit, whatever it was.
- Every class borrowed the Iron Jian's clips for its M1s and its Z and X (`clipsFrom`): a halberd's Vault Strike
  played the jian's parry stance.
- Most skills drew nothing of their own: a trail, and for the Piercing Thrust a cone of air. Whirling Pair, Chain
  Spin, Rising Arc, Vault Strike, Hook Pull, Spinning Wall and the rest had no effect at all. The three line moves
  (Ground Rend, Moonrise Draw, Breaker Tide) had a first pass in `PowerFX.luau` (`bladeLine`).
- Skills played the jian's two recipes or an element stand-in.

## 2. The blades

| Blade | Class | Rarity (tier) | Gleam | Garnish (what the swing sheds and the hit throws) |
| --- | --- | --- | --- | --- |
| iron_jian | straight_sword | Common (1) | clean steel white-blue | a white glint (as approved; unchanged in spirit) |
| rusty_dao | saber | Common (1) | rust orange | rust flakes, dull sparks |
| driftwood_machete | saber | Common (1) | pale sea green | wood splinters, salt drops |
| bamboo_spear | polearm | Common (1) | green-gold | bamboo slivers |
| twin_daggers | dual_blades | Common (1) | silver-violet | quick paired sparks |
| coral_rapier | straight_sword | Uncommon (2) | coral pink | coral flecks, small drops |
| hook_swords | hook_swords | Uncommon (2) | bronze | warm bronze sparks |
| glaive | polearm | Uncommon (2) | steel teal | slivers of air |
| bo_staff | staff | Uncommon (2) | warm amber wood | a blunt puff of dust (it doesn't cut) |
| nine_ring_saber | saber | Uncommon (2) | gold | small gold rings that spin off |
| coral_cutlass | saber | Rare (3) | turquoise and coral | real sea-water drops |
| frostfang | straight_sword | Rare (3) | icy blue | clear ice chips, cold motes |
| lighthouse_halberd | polearm | Rare (3) | lantern gold | rising motes of warm light |
| storm_pike | polearm | Rare (3) | electric blue-white | small arcs and sparks |
| frost_sickle | hook_swords | Rare (3) | pale cyan-white | clear ice chips, cold motes |
| moonsteel_blade | straight_sword | Legendary (4) | moon white-lilac | motes of moonlight that hang |
| tidebreaker | greatsword | Legendary (4) | deep sea blue | heavy spray and drops |

The looks are data in `src/client/BladeLooks.luau` (palette `pal`, `garnish`, `neon` = the Neon colour at half
brightness). No blade is Mythical yet; tier 5 reads tier 4 until one exists.

## 3. Regular hits (done by the lead, in `BladeKit` and `CombatFX.bladeCut`)

The clips and the timing are unchanged. The trail takes the blade's gleam; the tip sheds the blade's garnish through
the cut (`BladeKit.swing`); the hit lands in the blade's palette and throws the garnish off the target the way the cut
was going (`BladeKit.hit`), for the attacker and the victim. Dual classes trail both blades. It is deliberately
small: a twist, not a new effect.

## 4. Skills: class moves, rarity tiers

A class's Z and X (and a Legendary's signature, its C) are drawn by the class's module,
`src/client/Blades/<Class>.luau` (`BladesRegistry.BladeModule`: `cast(c)` and optionally `hit`), with `ArtKit` (cues,
punches, rings, charge, bloom, impact frames), `BladeKit`, `WaterFX`, `VolumeFX` and `FX`. The context
(`BladeKit.Ctx`) is an `ArtKit.Ctx` plus `item`, `class`, `tier` (1 to 5), `look`, `blade` and `offBlade` (the held
blade parts: the guard at `BladeKit.GUARD`, the tip at `BladeKit.TIP` in the part's space). `BladeKit.by(c.tier, a,
b, c, d)` picks a value per tier.

**One move, four sizes.** The move is the same move at every rarity (same shape, same hit frame, same reach: the
server's numbers), drawn bigger and with more layers as the rarity climbs. Every tier draws the four phases
(anticipation, release exactly on `spec.hitAt`, impact, aftermath) and the blade's own trail through the cut.

| Tier | Reads as | Main shape | On screen | Layers | Screen punch | Aftermath |
| --- | --- | --- | --- | --- | --- | --- |
| 1 Common | a trained fighter's clean technique | 6 to 10 studs, nothing that carries it under 0.5 thick | 0.6 to 0.9 s | the cut (a real 3D crescent, thrust lance or ring of displaced air and steel light), dust off the ground, the garnish | light | 0.5 s: dust and garnish settle |
| 2 Uncommon | the weapon has a character | 8 to 12 | 0.8 to 1.1 s | + the blade's garnish as a second body (a ribbon of coral flecks, a ring of gold rings, a whirl of air), a ground mark | skill | about 1 s |
| 3 Rare | the weapon has an element | 10 to 16 | 1.0 to 1.4 s | + the blade's element bursts on the release (frost that grows and shatters, real water thrown and landing, arcs crackling, lantern light flaring), a short charge glow on the blade in the wind-up, a hit reaction on the victim in that element | heavy | 1.5 to 2.5 s: the element stays (frost on the ground, wet ground, scorch, drifting motes) |
| 4 Legendary | almost an Art, in an anime way | 14 to 22 | 1.2 to 1.6 s | + `ArtKit.charge` on the body and blade, a white-hot heart for a frame or two then the blade's colour, afterimages or echo cuts, a 3D shockwave, the ground reacting along the cut, bloom | heavy to finisher, viewers nearby feel it | 2 to 3 s |
| Signature (C, Legendary only) | an Art skill at full strength | the whole line: 40 to 45 studs | 1.5 to 2.5 s | everything above + a dim on the charge, impact frames on the release, a piece that fills the far end of the line | ultimate | 3 to 5 s |

Rules that keep it honest:
- **The blade's identity carries through.** Colours come from `c.look` (never a hard-coded steel); the Rare and
  Legendary element is the blade's garnish grown up (Frostfang freezes, the Coral Cutlass throws sea water, the Storm
  Pike arcs, the Lighthouse Halberd flares lantern light, the Frost Sickle freezes, the Moonsteel Blade leaves
  moonlight, the Tidebreaker throws the sea). A module must work for **any** blade of its class at **any** tier:
  switch on `c.look.garnish` for the element's material, with a clean default, so a blade added later just works.
- **Anime, not Art.** A blade move stays a weapon technique: the shapes are cuts (crescents, lances, rings, crosses,
  spirals of the swing), speed lines, afterimages, a held pose with a gleam running down the edge, a delayed burst
  after the blade has passed. No columns from the sky, no domes, no creatures: those are the Arts'. A Legendary's
  move may reach an Art skill's size, never an Art ultimate's (except the signature, which is still a cut).
- **Nothing borrowed** from an Art module or from another class: each class has its own shape language (the saber's
  wide rising crescents, the paired daggers' crossing X cuts and whirls, the polearm's long sweeping arcs and vault
  slams, the staff's blunt rings and spinning disc, the hook swords' hooks, chains and pulls, the greatsword's weight:
  slabs, cleaved ground, slow huge arcs, the straight sword's precise lines and thrusts).
- **Real 3D** (guide 1.10) and the brief's performance budgets (`FX.count`, `ArtKit.n`, `minor` garnish).
- The server's frame data does not move; mobility moves follow the root as it really travels; hit shapes are drawn
  at their real size (`spec.range`, `width`, `radius`, `angle`, `dashStuds`).

## 5. Clips

Every class gets its own Surge clips for its Z and X (guide 1.9 and 1.7), in **two clip tiers**: the plain take for
Common and Uncommon, a more dramatic take for Rare and up (bigger wind-up, the whole body thrown in, a held pose).
Same `hitAt` and markers (`Hit`, `Swing`/`SwingEnd`) in both. A clip is registered on one blade of the class (its
spec key `blade:<item>:<move>:1`); `StandIns.clipKey` hands it to the class's other blades of the same clip tier
(nearest tier when the class has only one).

| Class | Plain take registered on | Dramatic take registered on | Signature |
| --- | --- | --- | --- |
| straight_sword | iron_jian | frostfang | moonsteel_blade c (Moonrise Draw) |
| saber | rusty_dao | coral_cutlass | |
| dual_blades | twin_daggers | (none: no Rare yet) | |
| polearm | bamboo_spear | lighthouse_halberd | |
| staff | bo_staff | (none) | |
| hook_swords | hook_swords | frost_sickle | |
| greatsword | (none: its only blade is Legendary) | tidebreaker | tidebreaker c (Breaker Tide) |

The M1 chains keep the Iron Jian's clips (the owner: "the animation can be the same").

## 6. Sounds

Built like the Arts' (`docs/ARTS_OVERHAUL.md` section 5; the Iron Jian's own recipes were the model for those): an
air transient on the release, a short tail of the weapon's character, the contact on the target, a cast layer in the
wind-up, escalation with rarity. A skill's recipe key is its move id; a rarer blade plays `<move id>.t<tier>` when it
exists (`StandIns.recipeKey` picks the highest at or under the blade's tier): Rare adds the blade's element layer,
Legendary a riser and one deep boom. The regular hits keep the Iron Jian's approved recipes.

**New takes are made with ElevenLabs, never picked from the Creator Store** (the owner, 2026-12-02; 2026-12-10: every
future sound in the game). One take per slot, written in `audio/eleven/manifest.json` first, generated once; the steps
are `docs/NEW_POWERS_AND_SWORDS.md` "Sounds". The library takes the blades shipped with stay until a sound is next
touched. A recipe is still built the same way (roles, markers, tiers); only where a take comes from has changed.

As built (2026-11-10): one file per class, `audio/pass/arts/blade_<class>.py`, plus `blades.py` (the shared riser
and the element takes) and `blade_kit.py`; each class is its own tab on `/eb sounds`. A tiered recipe names its
element layers by role (`elem.charge`, `elem.burst`, `elem.tail`); each class file's `BLADE_ELEMENTS` says which
element a blade carries (frost, sea, lantern, storm, moon, rings), `StandIns.layerSlot` turns the role into that
blade's take (`elem.frost.burst`) and a blade with no element plays nothing for it. Tier recipes exist for every
tier of every move, including tiers no blade has yet (their board rows are labelled "no blade yet").

## 7. Where things live

| What | Where |
| --- | --- |
| Looks | `src/client/BladeLooks.luau` |
| Shared pieces, the regular hit's twist | `src/client/BladeKit.luau` |
| Class modules | `src/client/Blades/<Class>.luau` (StraightSword, Saber, DualBlades, Polearm, Staff, HookSwords, Greatsword), loaded by `src/client/BladesRegistry.luau` |
| Routing | `src/client/Controllers/CombatFX.luau` (`castStarted`, `bladeCut`, `bladeHit`) |
| Clip and recipe tiers | `src/shared/StandIns.luau` |
| Design docs | `docs/blades/<class>.md` |
| Clips | `art/anim/c_blade_<class>.py` |

## 8. Testing (Studio)

As `docs/ARTS_OVERHAUL.md` section 9 (and its section 6 "Check": the stage with `tools/art_review.py`, then the live
keys), with: `/eb equip <blade id>` (gives and holds it), `/eb mastery 600` (unlocks
Z, X and the signature C), press 3 for the blade, `/eb refill`. Test every blade of the class, since each tier draws
differently; judge from the camera behind the fighter; compare a Legendary's move to an approved Art's skill.
