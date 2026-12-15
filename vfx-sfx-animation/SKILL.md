---
name: vfx-sfx-animation
description: How to make Roblox fighting effects, sounds and animations to the "overhaul" bar - power and attack VFX (fire, water, rock, sand, wind, lightning, cosmic), boss attack effects, hit feel (hitstop, screen punch, impact frames), sound effects made with ElevenLabs and timed to the moves, player (R15) animations made with Surge (HY-Motion) on your own Modal GPU, and creature, pet and boss animations made in Blender from scripts. Use for any VFX, power, skill, ultimate, attack, boss move, hit reaction, sound effect, combat animation or creature clip in a Roblox game.
---

# Effects, sounds and animation (the overhaul way)

This part of the folder holds everything learned making the powers of two Roblox games: **Elementborn** (an avatar
game with 19 powers, 7 swords, 6 fighting styles, 4 ranged weapons) and **Fight Bosses for Animals** (ten block
bosses fought with those powers). The newest work is the best guide: **Sand** (rebuilt 2026-12-04, fixed 2026-12-10),
**Flame** (the worked example every later power copied), and **Meteor** (the most detailed design page). Their code,
their design pages, the tools that made them and pictures of the results are all here.

It does not hold the game's interface, maps or models: those are in `../game-building/`.

## Rules that never bend

1. **Generate once. Never retry by calling again.** ElevenLabs (about 17 credits a sound take), the Modal GPU
   (Surge costs money by the minute) and any image or 3D service spend the owner's money. A call that seems to have
   failed may still be running and charging: check before calling again. **Ask before a batch of about 10 or more**,
   saying the count and the price.
2. **No secrets anywhere you write.** Keys come from the environment or the keychain (`../game-building/` says
   where); the Modal token lives only in your own `~/.modal.toml`. Never print, log, commit or paste a key, a token,
   a workspace id, or the owner's user, universe, place or asset ids. This folder has none of them: every id in it
   was replaced with `<id>` or `0`.
3. **Surge (HY-Motion) is for human R15 bodies only.** Every other model (animals, bosses, pets, monsters,
   transformation forms, props) is animated in Blender from a Python script, or posed in code.
4. **Original work only.** No character, move set, effect, sound or music copied from any film, show, game or
   brand. Another game can be the *bar* (Blox Fruits was), never the source.
5. **Every effect is looked at from the game's own camera before it is called done**, then the owner plays it. Say
   plainly what nobody has seen or heard yet (sounds especially: nobody has heard a take until the owner does).
6. **Write the design down first.** A power gets a design page (identity, palette, motion line, each move's four
   phases, its sound slots) before any code. Template: `guide/04-design-page.md`.

## Where to start

| The job | Read | Copy from |
|---|---|---|
| What "good" means (always read first) | `guide/01-the-bar.md` | `reference/pictures/` |
| A new power, skill or ultimate effect | `guide/02-build-an-effect.md`, `guide/03-materials-and-looks.md` | `reference/luau/arts/Sand.luau`, `Flame.luau`, `Meteor.luau` |
| A sword, fighting style or ranged weapon | `guide/02-build-an-effect.md` (the kits section) | `reference/luau/blades/`, `styles/`, `ranged/` |
| A boss's attacks | `guide/02-build-an-effect.md` ("Boss attacks") | `reference/luau/bosses/BossStyle.luau`, `BossFX.luau` |
| Hits that feel good | `guide/05-hit-feel.md` | `reference/luau/bosses/HitFeel.luau`, `runtime/ArtKit.luau` |
| Sound effects | `guide/06-sfx-elevenlabs.md` | `reference/tools/sound/` |
| A player's moves (R15) | `guide/07-animation-surge.md` | `reference/tools/anim/`, `reference/tools/surge/` |
| A creature, pet or boss's clips | `guide/08-animation-blender.md` | `reference/tools/blender_creatures/` |
| Checking any of it | `guide/09-check-your-work.md` | `reference/tools/review/` |
| Using all this in a new game | `guide/10-new-game-setup.md` | `reference/luau/runtime/`, `reference/tools/vfx/` |
| What went wrong before | `guide/11-pitfalls.md` | |

`reference/README.md` maps every copied file and where it came from.

## The whole method on one page

1. **Design page first:** what the power is and is not, its palette (named colours), one line of motion
   ("catch, roar, lick upward, burn down"), its two or three signature pieces, each move's anticipation, release,
   impact and aftermath, its sound slots.
2. **The animation:** a Surge take for a player's move (prompted for a big readable pose, picked by its numbers,
   cut so the contact lands on the move's hit frame), or a Blender script for a creature. Strikes land beside or
   above the head, never behind it, because the camera sits behind the player.
3. **The effect:** one Luau module per power on the shared runtime (`ArtKit` for the camera and screen grammar,
   `ArtTools` for the plumbing, `VolumeFX` / `WaterFX` / `FX` for real 3D pieces). Build the signature pieces
   first, then every move out of them. Release exactly on the hit frame. Big pieces off-axis or at the far end.
4. **The sounds:** a manifest line per sound, written before it is made; one ElevenLabs take each; shaped by
   numbers into one pack file per power; a recipe that lays the layers on the animation's markers.
5. **Check:** frame by frame on a stage, then live with the real keys, then each ultimate from the game camera at
   a near and a far target. At most three Studio rounds, then the owner plays it.
