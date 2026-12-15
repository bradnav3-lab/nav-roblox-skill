# River Fist (styles and ranged overhaul, 2026-11-12)

Owner: the RiverFist session. Code `src/client/Styles/RiverFist.luau` (`StylesRegistry.StyleModule`: `m1`, `cast`,
`hit`), clips `art/anim/c_style_river_fist.py`, sounds `audio/pass/arts/style_river_fist.py`. Brief:
`docs/STYLES_RANGED_OVERHAUL.md`. Drama tier 3 (Rare), look `StyleLooks.river_fist` (clear blue, garnish `water`).
Look and sound only: damage, range, cooldowns and frame data are untouched.

## Identity: the circle

Flowing counters, push hands. A small thick body of clear water sits **coiled on each palm**, strings out into a
**ribbon** along the palm's real path as it swings (`WaterFX.body` on the hand's track, 0.85 thick, shedding drops),
and is **thrown off on the contact**: the ribbon is let go with the hand's speed and falls, a burst of real drops
flies the way the hand was going, a splash stands off the palm, and everything lands and wets the ground. Skills
close the ribbon into a **wheel** (Push Hands), wind it into a **spiral** (Redirect Throw) and draw it back along the
cone as **streams running into the hand** (Current Palm). It is not the Tide Art: no waves, columns, jets or whips
of sea; every body is a tube a hand could hold (0.7 to 1.35 thick) that stays on or near the hands and moves in
circles. Nothing is shared with an Art, a blade class or another style (only `ArtKit`, `StyleKit`, `FX`, `WaterFX`,
`VolumeFX`).

What the first round taught: a pale glow ball in the water and a crown seen down its own axis both read as soap
bubbles (the glow is gone; every splash is the crown tipped so its wall shows, played fast); lights wash sand white
(two small ones left); the coil must unwind once the hand moves or the ribbon reads as a hook; a big wet patch must be
laid before the drops land (`WaterFX.wet` skips a patch on top of a live one).

## The moves (seconds from the cast; sizes in studs)

| Move | Clip (Surge take) | Beats | Size | Aftermath |
| --- | --- | --- | --- | --- |
| M1 1 palm across | `RiverFist_M1_1` (left palm out wide, swept flat across the whole front, chest turns 100 degrees right) | coil on the left palm from 0.02; ribbon through the swing; thrown on 0.167 | ribbon 0.85 thick, about 4 long; splash 3 across; 14 drops | drops land, wet spots, about 1 s |
| M1 2 rising palm | `RiverFist_M1_2` (right palm dropped by the hip, scooped up across the front to over the left shoulder, chest 118 left) | same on the right palm; the water goes up and over | same | same |
| M1 3 round palm | `RiverFist_M1_3` (left palm from low behind, out wide and round to the front at chest height, chest 99 right) | same on the left palm | same | same |
| M1 4 both palms (finisher) | `RiverFist_M1_4` (both hands gathered at the right side, a lunge, both palms driven through; chest 120) | both palms carry water to 0.233; both throw, and the two ribbons close into one ring pushed through the target | ribbons 1.05; ring 1.8 opening to 5.4 across, pushed 3 ahead in 0.22 | a wet patch 4.2 across, drops, about 1.5 s |
| Z Push Hands | `RiverFist_Z_PushHands` (a low stance; both hands scoop round and up, go slowly over the top through the window, come down) | 0.03 to 0.30 water comes up with both palms (beads drawn off the ground); **0.30 to 0.80, exactly the counter window**, a wheel stands across the view in front of the fighter, turning with the hands (3.4 radians a second), dripping; at 0.80 with nothing caught it is let go and falls at the feet | wheel 4.9 across, 0.95 thick, a thin sheet and an S of water inside it | the fallen wheel's splashes, a wet patch 3.6 across, about 1.5 s |
| Z, the counter | (the server's hit, id `push_hands`) | the wheel is taken away and **snaps out**: the ring bursts open across the view, one lash of water goes up and over into the attacker; 0.07 later a tall splash, a ring thrown open round the body and 24 drops | burst ring 4.9 to 11 across in 0.18; lash 1.3 thick; splash 6 across; ring round the body 2.4 to 7 | wet ground 6.4 across, a thin mist, drops falling for 1.4 s |
| X Redirect Throw | `RiverFist_X_RedirectThrow` (both hands catch far out on the left, swing up through the front and over the head, the body turns 147 degrees) | both palms carry water through the catch; on 0.30 it winds out into a spiral of two strands round the line of the throw, turning the way the arms go, opening round the target; 0.41 the far end lets go: a tall splash and the water flung on; the hit winds a coil round the thrown body that goes with it | spiral 7 long, opening from 1 to 7.2 across, strands 1.25 and 0.9 thick, 0.4 s; splash 6.7 across; 26 drops | the throw's line wet (7.2 and 4.4 across), a thin mist, drops falling to about 2.1 |
| C Current Palm | `RiverFist_C_CurrentPalm` (a wind, a deep lunge with the right palm driven 3.9 ahead, held and drawn slowly back, hauled in) | the palm's water to 0.30; on 0.30 the cone answers at its real size: water leaps up along its far edge, five arching streams run back into the palm (heads there by 0.50, tails by 0.86), two ribs of water are dragged in along the ground under them; what was drawn in turns on the palm as one fat coil, let fall at the feet at 0.98; a hit winds a coil round the pulled body and leaves it dripping for 2.2 s | cone 12 long, 10 wide at its far edge; streams 1.15 to 1.35 thick, arches 4.2 to 6.8 high; ribs 1.05 thick; 30 drops at the far edge; coil 1.2 to 3.2 across | the cone's ground wet in patches, a thin mist, drops falling to about 2.3 |

Screen punch: none on a regular punch's release (the hit itself shakes, `CombatFX`); Z skill on the snap and heavy
where it lands; X skill on the release and heavy at the far end; C heavy.

**The hit on the body** (`hit`): a splash standing off the body on the screen's side (3 to 5.6 across) and drops
thrown up and back (13 to 17); skills wet the ground under the body first. Redirect Throw and Current Palm add the
coil that goes with the body; Push Hands' hit is drawn by the stance it came from (the module remembers who stands in
the stance; with none on this screen it draws the plain splash).

## Clips

Seven Surge takes cut onto the existing frame data with `lib.baked`, plus their walking copies (`_U`). The chain
swings: left palm across (chest right, the right hand left behind the hip), right palm up (chest left, the left hand
thrown back), left palm round (chest right), both palms from the right side. Each take, prompt and cut is written in
`art/anim/c_style_river_fist.py`. Prompts in the style's slow words came back half a stud big: the finisher, Push
Hands and Current Palm were prompted again for size.

## Sound beats (`style_river_fist.py`; pools `rf_body`, `rf_swing`, `rf_water`)

- Chain: a soft quick whoosh of the arm (`rf.sweep`) and the water flung off it (`rf.slosh`) peaking on Hit; on the
  body an open palm's slap (`rf.slap`) and a small splash (`rf.splash`). Pitches 1.08, 1.0, 0.93. The finisher: a
  heavier whoosh (`rf.heave`), a bigger slosh, a thud (`rf.thump`) over a low boom, drops pattering for a second
  (`rf.patter`).
- Z: one bed of water turning (`rf.gather`, 0.03 to 0.83), quiet; the wheel let fall patters from 0.80. The counter is
  the hit: a burst of thrown water (`rf.burst`), the palm's thud and the one deep boom.
- X: water on the palms through the catch; the heavy whoosh peaks on Hit; the far end bursts at Hit + 0.1; the throw
  lands over the one boom; drops patter to about 2.4.
- C: water on the palm; on Hit the current is sucked in (`rf.pull`, 0.6 s); what was drawn in is dropped at
  Hit + 0.66 (the burst); drops patter to about 3.0. The soaked target: a splash and a slap over the boom.

Small, close water (a handful, a bowl, a bucket), with the big water's words banned from its titles (wave, surf,
geyser, jet, rapids, the rope the Tide Art's whip uses): never Tide's or the Tidebreaker's takes.

## Checked (2026-11-12, three Studio rounds)

- Every move frame by frame from the game camera with the real effect code, on the sand floor (`art/vfx/review.py`'s
  stage, a stand-in victim 4.5 studs ahead, 9 for Current Palm, taking the style's own `hit` on the server's
  pulses; Push Hands once with nothing caught and once with a counter a quarter second into the window). Round 1
  was small and hid behind the fighter, with bubbles and washed sand; round 2 read as thrown water; round 3 confirmed
  the snap's landing, the taller Current Palm and the timing of every delayed piece (pieces scheduled inside a cue
  were landing 0.3 s late).
- Live on Harbor Thugs at level 5 (`/eb foe`), each move thrown the moment the foe stood in its reach: the four chain
  hits each played their own clip, drew their water and took health off the foe (66 to 57, 48, 38, 23); Redirect
  Throw landed (66 to 17, the foe flung 21 studs); Current Palm landed (66 to 25, the foe pulled from 9 studs to
  5.5); Push Hands stood against a shove and the counter landed (66 to 29, no health lost). The counter's snap was
  not seen live: at the instant the foe's health dropped the client held four bodies of water (the wheel's two plus
  two new ones, which is the snap's ring and lash), and nothing more in the next 0.12 s (hitstop holds effect time).
- Sounds were not listened to: 10 slots, 7 recipes, 21 offline mixes all heard as the style's water, peaks 0.72 to
  0.88 (rendered apart from the full `render`, which another owner's unfinished recipe stops).
- Not checked: night, another player's view of it, the walking copies, frame cost, grass and stone ground.

## What is weak

- A splash is the kit's crown, and for a few frames it can still read as a teal dish behind the target's head (the
  finisher and Redirect Throw show it most).
- The ribbon is a tube: on the first and third palm it reads as a sleeve of water behind the arm more than a ribbon.
  Thrown, it keeps under half the hand's speed and mostly hangs and falls where it was let go.
- The big wet patches are often skipped (`WaterFX.wet` refuses a patch near a live one, and drops from the last hit
  usually have one): the ground after a skill is wet in spots, not soaked. The mist is too faint to see on sand.
- Push Hands' burst ring is 24 bones round 11 studs: it shows its corners in its last frames. The lash goes straight
  away from the camera and is mostly hidden by the fighter; the ring and the landing carry the counter.
- Current Palm's streams are seen end-on from behind: they read as arches of water coming in over the fighter, not
  as a 12-stud cone; the ribs on the ground are hidden by the two bodies.
- No take made the backhand asked for (M1 3 is a second left palm); the first palm's contact is in front of the
  chest, behind the body from the camera (the sweep before and after it is what shows).
