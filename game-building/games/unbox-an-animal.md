# Unbox An Animal (working title: Collect Animal Crates): the base and the fences

The beach steal game built after Steal a Ride ([`steal-a-ride.md`](steal-a-ride.md)). This page is mostly its
**base**: the island's plot row, one plot front to back, the pen, the signs, the bench, the crate spots, and the
**seven fences that rebirths build**. Use it when the user asks for a base or plot "like the crates game", a fence that
upgrades, a pen that grows with the player, or a plot row on a beach. It is a worked example: the user's words win
(root `SKILL.md`).

The public name is **Unbox An Animal** (the user, 2026-11-30; before that "Unbox Giant Animals"). "Collect Animal
Crates" is the working title kept in the folder, the Rojo project, `CODENAME` and the save store; never show it to a
player and never rename the save store.

## 1. The game in one line

Five castaways on a beach. Cargo ships on the horizon keep losing crates and the waves wash them in. Run to the surf,
grab one, **carry it home over your head** while four rivals with bats try to knock it out of your arms, put it down
in your pen, wait out its timer, and it bursts open into an animal that earns cash every second. Lift on the **bench
press** in front of your plot for the **Strength** to pick up rarer (bigger, heavier, slower) crates.

- **What is new in the genre:** the get is a shared slot machine (all five players watch the same crates float in, each
  with a rarity beam) and the only danger is each other, on open sand. **Your plot is a vault:** once a crate crosses
  your line it is yours for good (beach fights only, the user, 2026-11-29).
- **Loop:** 25 to 40 seconds. A crate every 6 s, a Big Wave of ten every 3 minutes, weather every ~13 minutes, a
  shipwreck every 30 minutes and Low Tide 15 minutes after it, twelve rebirths (4, 11 and 23 minutes for the first
  three, about 60 hours for all twelve).
- **Eight crate rarities**, each its own shape, colour, glow and size over your head (3.5 studs for a Common up to 28
  for a Divine, five players tall). From Rare up a crate needs Strength to lift; a Rare or rarer one always slows you.

## 2. The island: the plot row on the beach

One small island a phone can read in one glance: a new player standing on their plot sees the whole game without
turning. **+Z is inland, X runs along the beach, the sea is toward -Z.**

```
                         J U N G L E   W A L L  +  C L I F F            z 160+   (impassable; invisible wall 6 in)
 ┌────────┐ ┌────────┐ ┌────────┐ ┌────────┐ ┌────────┐
 │ plot 1 │ │ plot 2 │ │ plot 3 │ │ plot 4 │ │ plot 5 │                z 110 .. 164   (each 44 wide, 4 between)
 └──line──┘ └──line──┘ └──line──┘ └──line──┘ └──line──┘                z 110          (cross it carrying = banked)
  boards  tiki (-104,66)                     Trader's raft (105,66)  boards           the beach ends
   SELL stand (-115,102)                                  VIP Cove (east, by the water)
                    T H E   B E A C H   (open sand, the arena)          z 0 .. 110
 ~~~~~~~~~~~~~~~~~~~~~~ S U R F   L I N E ~~~~~~~~~~~~~~~~~~~~~~        z -30 .. 0     (crates land here)
                          O C E A N   (real waves, no studs)            z -400 .. -30
      ship          ship                 ship            ship           skyline
   x -120                          x 0                          x +120
```

- **Five plots** for five players, middles at x = -96, -48, 0, 48, 96, the line at z = 110, each 44 wide and 54 deep,
  4 studs between. A carry from the surf to your line is 110 to 140 studs: 7 s empty-handed, 8 to 20 s with a crate.
  Tune that distance first if runs feel too long or too short.
- **The leaderboards stand at the beach's two ends**, never in front of a plot: Richest (-110, 44) and Rarest (-111, 87)
  at the west end, Most Bonks (110, 44) and Most Rebirths (111, 87) at the east, all looking inward. Nothing stands in,
  over or in front of a board.
- **The Trader's raft** (the gear shop: bats, traps, defense) at the east end, (105, 66), far enough to be a choice (a
  30 s round trip). **The tiki** (the crate combiner, once the rebirth totem) at the west end, (-104, 66).
- **The SELL stand** at the foot of the west cliff, (-115, 102): a very small stall with nobody in it and a glowing ring
  in front. **VIP Cove**, roped in gold under a gold arch, at the east end by the water.
- **Everything on the beach is run through** (the user, 2026-11-30: "everything on the map needs to be able to run
  through ... but not the bench or shops or obvious things"): palms, shells, sandcastle, logs, rocks **and the plots'
  fences**. Solid: the ground, the edge walls, the benches, the shops, the tiki, the boards.
- **Nothing goes see-through** when it stands between the camera and a player or when someone walks through it (the
  user, 2026-11-30: "no transprency").
- **Spawn:** on the sand 5 studs in front of your own line, looking out to sea.

## 3. One plot, front to back

The user set it on 2026-11-30, on seeing the first build: no hatch pads, no hut, no board at the gate, the pen pushed
to the back with its front brought forward, the bench and the signs on the grass in front.

```
                  back of the plot (local z 54) ─ the jungle
          ┌───────────────────────────────────────────┐  z 53   back fence
          │                                           │
          │                 THE  PEN                  │         x -20 .. +20
          │   animals stand about, cash over them;    │         crates put down anywhere inside,
          │   crates stacked to hatch                 │         stacked with real physics
          │                                           │
          └────────────┐   gate 9 wide   ┌────────────┘  z 12   front fence
     BENCH (17, 5.5)  bench sign        RUN FASTER   BIGGER PEN       lawn (y 0.5)
       facing the sea   (10.3, 3)       (-17.4, 9.6)  (-11, 9.6)
  ════════════════════ THE LINE (z 0), in the plot's accent colour ════════════════════
                                  the sand, the sea
```

All points are in the **plot's own frame**: x across, 0 in the plot's middle; z inland, 0 at its line. World point =
(X[n] + x, y, 110 + z). Every one of them lives in `src/shared/Layout.luau`; nothing else in the code has a coordinate.

| Piece | Where (plot frame) | Notes |
|---|---|---|
| **The lawn** | x -22..22, z 2..54, top y 0.5 | a checker of two greens in 4-stud squares, sand-coloured curbs round it |
| **The line** | z 0 to 2, the plot's full width | painted in the plot's **accent colour**, with a short post and cap at each end; cross it carrying a crate and it is banked |
| **The bench press** | (17, 5.5), facing the sea | on the grass in the **left front corner** as you face your base from the sand, so it never stands between the plot and the surf; you watch the tide while you lift |
| **The bench's sign** | (10.3, 3), looking out to sea | UPGRADE and the next bench's price |
| **RUN FASTER** sign | (-17.4, 9.6), looking out to sea | speed upgrades; on the right, in front of the fence |
| **BIGGER PEN** sign | (-11, 9.6), beside it | pen space and a crate spot with each |
| **The pen** | x -20..20, z 12..53 | from where its front first stood to the very back of the plot |
| **The gate** | the middle of the front fence, 9 wide (x -4.5..4.5) at z 12 | no board, no sign; at Christmas a candy cane each side |
| **The crate yard** | x -19..19, z 13..52 | invisible walls and a floor a stud inside the fence: only crates touch them |

- **Signs are written on their fronts only**, plain wood behind, clicked or tapped anywhere on the board. Nobody sees
  another player's signs, or their bench unless they are lifting on it.
- **The plot's accent colour** (each plot one of red, orange, yellow, green and blue) is on its line, its fence's accent
  pieces (caps, finials, gate plates) and its flag, so "mine" is one glance. Meshes named `Accent_*` are modelled white
  and take the plot's colour from the part.
- **Fences stay low** enough to see every animal from the beach: the plot row is the wealth display.
- **Giants stand inside the pen however big they are** (the user, 2026-11-30: "I need the animals to be able to fit in
  the fencing"): a Divine stands about nine players tall with its four feet just inside the pen; wings,
  tails and antlers may reach over the fence, and animals may overlap each other and the fence. Nothing about a fence
  collides with an animal.
- **Animals are placed where you click in the pen** (2026-12-14, Roll Up Animals' way); the save keeps each one's spot.
  The default layout is neat rows from the front of the pen to the back, seven to a row, 5.7 studs apart, starting at
  z 16. They stand about most of the time and amble now and then (0.7 to 3.2 studs a second).

## 4. Crates in the base: put down anywhere, stacked with real physics

The user, 2026-11-30: "carry it into you base and click on you base floor to place it wherever", "place the crate
anywhere in the base no matter if there is an animal there or crate", "stack like 8 crates in your base ... and just
look like real physics", "make sure there are invisible walls that the crates can't go outside of the area".

- **Putting one down:** standing in your own base with a crate overhead, a box shows where it would land; click, tap,
  or press E / LB. It is thrown up, flips once while it **shrinks** to its base size, hangs for a blink, and drops.
  A click outside the fence puts it at the nearest place inside.
- **Stacking:** one put on another stays up while its weight is over what holds it and tips off when not; a round one
  rolls. However it lands it stays (on its side, upside down, leaning). Open one in a tower and what was badly balanced
  on it falls. Players and animals **walk through** crates, so nobody can knock a tower over.
- **How it is done:** each crate model has a few invisible boxes and drums measured from it (`shared/CrateBody`), run by
  Roblox's own physics on the server (`server/Yard`), in collision groups that touch only each other. A crate at rest is
  anchored; only what moves is let loose. When a pen is at rest every crate's place, turn and size go into the save, so a
  rejoin puts each back exactly where it was.
- **Crate spots** cap how many crates may stand hatching at once: **2 to start, +1 with every pen upgrade, up to 10**
  (a pass adds 2, so 12 at most). No spot free: the crate stays in your arms; open one or buy a bigger pen.

## 5. The upgrades on the plot

| Upgrade | Where | Numbers | Through a rebirth |
|---|---|---|---|
| **Bench** (10, in order) | the sign beside the bench | Starter +1 a rep, Iron +5, Steel +30, Shipwreck Bench +180, Volcano Forge +1,200, Kraken's Grip +8K, Storm Giant's Anvil +55K, Dragon's Hoard +400K, Moonfall +3M, Titan of the Tide +25M | back to the Starter; benches owned before cost a quarter |
| **Speed** (25 levels) | RUN FASTER | +0.8 walk speed a level, 18 to 38; from $100, x1.9 each | reset |
| **Pen space** | BIGGER PEN, or the Animals window's timers tab | 8 animals to 16 by cash (from $1K, x4 each), and a crate spot with each | kept |
| **Fence** (7 looks) | nowhere: **rebirths build them** | section 6 | it is the rebirth's reward |
| **Bats, traps, defense** | the Trader's raft | gear, bought with cash | kept |

**The bench is Steal a Ride's, mechanics and animation unchanged** (the user, 2026-11-29: "take the same exact bench
mechanics from the steal the alphas pet game"): walk into it, a rep a second, a +N off the bar, jump to get off, the pen
keeps earning. The first three benches are Steal a Ride's own; the later seven are new machines on the **same pad and
bar at the same size**, so one animation fits all (a ship's-wheel bar on masts, a lava forge, a kraken holding the bar,
storm coils, a dragon on its gold, moons and a star chart, a titan's bronze over blue fire). The user turned them down
first as giant set pieces (2026-11-30: "benches are too big ... very stylish with glowing parts ... but still small
enough to fit in front of base"). Nothing glows on the lifter. While you lift, the INDEX button becomes the next Robux
lifting-speed step (2X STRENGTH / ONLY 14, then 4X 29, then 8X 79).

## 6. The fences: seven looks, built by rebirths

The user, 2026-11-29: the fence "must start off simple just like all the other games and after enough levels you can
upgrade to different fencing". Then 2026-11-30: "get rid of the sign saying new picketfence after rebirth just have it
auto do new fencing after rebirth with no purchase". Then 2026-12-01: spread them over all twelve rebirths. **Looks only:
a fence changes nothing else.** Nobody buys one; there is no fence sign.

| Tier | Fence | Comes with | Posts every | How it is built (`art/map/plots.py`) | Gate |
|---|---|---|---|---|---|
| 0 | **Driftwood Fence** | the start | 5 studs | uneven leaning driftwood posts, two sagging rope rails | taller posts with accent caps, a driftwood beam across and a plank under it |
| 1 | **Picket Fence** | rebirth 1 | 5 | white posts with pointed accent caps, two rails, five pointed pickets a panel | tall posts with ball tops, a white arch over the gate |
| 2 | **Bamboo Fence** | rebirth 3 | 5 | green bamboo poles with nodes and rope bindings, crossed diagonal poles and a top rail | a tall pole and a shorter one each side, two bamboo beams across |
| 3 | **Stone Wall** | rebirth 5 | 7.5 | stone pillars with a cap and an accent block, three courses of offset stone blocks, moss on 60% of the tops | big stone pillars with an accent plate, a stone arch of seven blocks |
| 4 | **Iron Fence** | rebirth 7 | 6 | stone footings, dark iron posts with a lamp and a pointed cap, iron bars with gold spear tips | iron posts on stone with gold balls, a double iron arch with gold uprights |
| 5 | **Golden Fence** | rebirth 9 | 7 | marble bases, gold posts and rails, turned gold balusters, white pearl finials | marble plinths, turned gold columns, a gold arch with a crown of three points |
| 6 | **Crystal Fence** | rebirth 11 | 7 | clusters of blue-to-violet crystal shards on dark stone, glowing beam rails, crystals between | tall crystal clusters each side, a glowing beam arch with a floating crystal |

- **They climb in height and richness:** the driftwood stands about 4 to 5 studs, the gates and arches grow from about
  6 studs to about 15 for the gold and crystal ones. All stay low enough to see the animals over them.
- **Colours** (by hex): driftwood `#CDAF85` with rope `#D9B878`; picket white `#FFFFFF` over `#D9E2EC`; bamboo `#C6D95A`
  and `#AEC84A` with rope `#B98A4E`; iron `#3A4152` with gold tips `#FFB52A` and lamps `#FFC24A`; gold `#FFB21E`,
  `#FFD864`, `#D98A12` on marble `#FFF8EA`; crystal `#2FB8FF`, `#8CF0FF`, `#7A4BFF` with beams `#4FD8FF`.
- **One model per fence, round the whole pen**, built by one walk (`run`) over the pen's five sides (front-left, left,
  back, right, front-right, leaving the gate open): a post at every corner and span, a panel between posts, then the
  gate's two pillars and what spans them. Change the pen's outline in one place (`PX, PZ0, PZ1, GATE`) and all seven
  follow. Each fence is one or two MeshParts a plot: cheap.
- **One number a plot.** The server keeps only `FenceTier` (0 to 6) as an attribute on `workspace.Map.Plots.<n>`
  (`server/Fences.luau`). `Formulas.fenceFor(rebirths)` picks the highest tier whose rebirth you have reached; the
  rebirth code calls `Fences.set`, and so do the admin commands (`/fence 5`).
- **Every client draws it** (`client/FenceView.luau`) from the library copy `MapLibrary.fence_<id>`, painting the
  `Accent_*` pieces in the plot's colour. A **new fence rises out of the ground**: each piece starts 9 studs under and
  springs up in 0.8 s (Back easing, Out), with a ripple effect round the pen. On joining, fences are drawn in place with
  no animation.
- **The rebirth window shows it:** the next fence's picture (made by Codex, one per fence) is the NEW tile of the
  Rebirth window, so the player sees the fence they are working toward.
- **At Christmas** a string of red, green and gold lights hangs along each pen's fence at its posts' tops (back and both
  sides, the gate open), and the snow on the fence rails is thin (0.26 studs) so the fence never becomes a white wall
  that hides the lights.

## 7. Rebirths: what they build and what they keep

| # | Needs in cash | Needs in the pen | Cash mult | Strength a rep | Opens |
|---|---|---|---|---|---|
| 1 | $3K | none | 1.5x | 2x | **Picket Fence** |
| 2 | $40K | none | 2x | 3x | Sand Pit (trap) |
| 3 | $400K | any two Epics | 3x | 4x | **Bamboo Fence**, Swordfish (bat) |
| 4 | $12M | an Epic and the Gorilla | 4.5x | 5x | Bubble Shield |
| 5 | $200M | any two Legendaries | 7x | 6x | **Stone Wall** |
| 6 | $2B | a Legendary and the Sunflower Lion | 11x | 7x | Anchor, Jellyfish |
| 7 | $18B | any two Mythics | 16x | 8x | **Iron Fence** |
| 8 | $120B | a Mythic and Thimblewing | 24x | 9x | Fishing Net |
| 9 | $800B | any two Secrets | 36x | 10x | **Golden Fence** |
| 10 | $3.5T | a Secret and Candlewick | 55x | 11x | Golden Trident |
| 11 | $40T | any two Divines | 80x | 12x | **Crystal Fence** |
| 12 | $200T | a Divine and the Storybook Drake | 120x | 13x | the crown in front of your name |

- **A rebirth takes your cash, Strength (back to 0), bench (back to the Starter) and speed upgrades, and nothing else**
  (the user, 2026-12-03: "people are leaving after a rebirth because it wipes their animals"). Animals, crates in the
  base, gear, crate spots, pen space and Robux items stay. Under the button: YOUR ANIMALS STAY!.
- Every rebirth gives something you can **see**: a fence, a bat, a trap or a defense, spread over all twelve, so every
  other rebirth changes the plot the whole server looks at.
- **The climb back is fast on purpose:** stronger reps for good (2x, 3x, 4x ... never doubling), muscle memory (reps
  count five times until you pass your old best), and benches owned before at a quarter of the price.
- The REBIRTH button is always under ANIMALS; when you can rebirth it has a red dot and shakes.

## 8. What it teaches for the next game

- **A base reads front to back:** the line, the grind machine and its sign, the buy signs, then the pen. Nothing stands
  between the plot and where the loot comes from.
- **Put the upgrade signs where you stand**, on the grass in front of the pen, written on the front only.
- **A fence is the cheapest wealth display there is:** one number on the server, one mesh per plot, a ripple when it
  changes, and everyone on the beach sees it. Start it plain and let progress build it, free.
- **Build every fence over one outline** with one walk of posts and panels, so the pen can change shape without
  rebuilding seven models by hand.
- **Let the giants overflow.** Animals inside the fence however big they are, reaching over it, sells the rarity better
  than shrinking them.
- **Run-through everywhere except what you use** (benches, shops, boards), and nothing ever goes see-through.
