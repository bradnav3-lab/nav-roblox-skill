# Steal a Ride (public name: Steal The Alpha's Pet)

A steal-genre game built with this folder's process before Unbox An Animal. Use this page when the user asks for a
game "like Steal a Ride", a steal game, a game laid out as one straight line of areas, a spawn yard with pens, a bench
press that raises a stat, or a sleeping guardian that chases you home. It is a worked example, not a template to copy:
the user's words still win (root `SKILL.md`, the precedence rule).

The public name is **Steal The Alpha's Pet** (the user, 2026-11-18). "Steal a Ride" is the codename used in folders,
files, tools and the save store (`StealARide_PlayerData_v1`). A save store is never renamed: it is the players' saves.
"Steal a Pet and Ride It" is a real game: never use that name.

## 1. The game in one line

Walk out to a herd while its giant **Alpha** sleeps, drop fruit to lure an animal out, get lassoed onto it, **ride it
home** with the Alpha charging behind you, and it joins your pen, where it earns cash every second. Lift on your
**bench press** to raise **grip**, which is how fast every animal runs under you, then ride out farther for richer
animals. Once an animal is in your pen it is yours for good: **no raids** (the user, 2026-10-29: "once it is in your
base it is yours").

**The twist on the genre:** every steal game since Steal an Egg re-skinned the egg and kept escaping on foot. Here
**the loot is the escape**: you ride home on the thing you stole, and the ride home is a race your grip decides.

| Game | The phase it changed | How |
|---|---|---|
| Steal a Brainrot | the threat | other players raid your base |
| Escape Tsunami for Brainrots | the get | rarer loot farther out, a server-wide wave on a timer |
| Steal an Egg | the threat and the bank | a sleeping NPC parent chases you; the egg hatches in your pen; a treadmill gates the biomes |
| **Steal a Ride** | **the escape** | you ride the stolen animal home; grip (from the bench) is its speed |

Kept from Steal an Egg exactly, because it works: areas in one straight line that get richer and harder; a guardian
that sleeps until you act; a stat ground on a machine in front of your base (their treadmill and speed are our bench
press and grip); cash per second over every banked animal; rarity x size x mutation; rebirth; offline earnings; the
Index; server announcements for big catches; funny names kids repeat.

## 2. The loop (45 to 60 seconds)

```
 RIDE OUT -> LURE (drop fruit) -> CUTSCENE + LASSO -> RIDE HOME (the Alpha chases) -> PEN -> EARN -> BENCH / BUY -> repeat
                                                     every ~8 min: STAMPEDE     every ~13 min: WEATHER     ~45 min: first REBIRTH
```

- **Short goal (minutes):** the grip on the next area's sign; the next bench; one more stall.
- **Mid goal (an hour):** the next area, a Legendary, a mutation, the first rebirth.
- **Long goal (days):** the last area, a Secret or Divine, the top of the Richest Stable board, a full Index.

**RIDE is always on the screen** (R on PC). Tap it anywhere and your mount appears under you: the one you last picked,
else your fastest. HOP OFF anywhere and it fades out and is back roaming your pen. No ride-out pad, no parking, and
**no teleports of any kind** (the user, 2026-10-28): every trip is ridden or walked.

## 3. The map: one straight line north from the spawn yard

The user (2026-10-28): "one straight line, not the straight line and then turn left into an area", "exactly like Steal
an Egg". The spawn yard (Base Row) is at the south end; the areas follow one after another going north, each a band
across the corridor, each farther, richer, and with a faster Alpha. Riding to area 3 means riding up through areas 1
and 2, past their herds and their sleeping Alphas.

### The frame

- Ground top is **y = 0** everywhere. **+Z is south (home), -Z is north (deeper).** The middle of the line is x = 0.
- Every point lives in `src/shared/GameConfig.luau`; `art/map/layout.py` mirrors it and checks the two never drift.
  `docs/CONTRACTS.md` names who builds what: the map track builds `Workspace.Map.<Zone>`, the server builds
  `Workspace.Gameplay` (pens, benches, herds, Alphas) at the config points, and the map keeps those spots clear.

```
  z = -3120  the end: rock cliffs across the whole width, an invisible 220-tall barrier, a volcano backdrop
  z = -2700  DINO JUNGLE       (420 long, 200 wide: twice the space band)
  z = -2400  CANDY KINGDOM
  z = -2100  STARFALL COSMOS   Alpha: The Eclipse      (a space dragon round a dark moon)
  z = -1800  GLOW ABYSS        Alpha: Mother Maw       (a giant angler on a coral bed)
  z = -1500  CLOUD ISLES       Alpha: Thunderwing      (a storm bird in a nest the size of a house)
  z = -1200  EMBER VOLCANO     Alpha: Magmaw           (a lava rhino on a cinder cone)
  z =  -900  FROSTBITE PEAKS   Alpha: Grandpa Tusk     (a mammoth in a cave mouth)
  z =  -600  RED CANYON        Alpha: Dusty Mane       (a lion on a sun rock, a giant skeleton arching over the band)
  z =  -300  MOSSY FOREST      Alpha: Old Antler       (an elk in a clearing; the main stampede lane crosses it)
  z =  -150  SUNNY MEADOW      Alpha: Big Bess         (a cow under an oak; only 150 long; the tutorial area)
  z =  -150  the SAFE LINE: the yard's open front, an orange checker strip; every chase ends here
  z =   -60  BASE ROW, the spawn yard: 5 pens along the back cliff, facing north
  z =   -32  the yard's back cliff
```

### Each band

- **Length:** 300 studs, except the Sunny Meadow (150, so the first animal is close to home: the user, 2026-10-28,
  "it is too far to run to get the first animal") and the last band (420).
- **Width:** a corridor with a fence on each edge and a **tall themed wall right behind it** enclosing the band, like
  Steal an Egg's zones. It started 260 wide, went to 100 ("the areas need to be skinnier and models only on the outer
  half of the areas", 2026-11-15), then out to 140 (`LINE.halfWidth = 70`) when the road was removed ("get rid of the
  brown strip in the middle ... make the areas a little wider"). The last band is 200 wide.
- **The walls' look per band:** brown studded dirt cliffs topped with grass and trees in the green bands, striped mesas
  in the Canyon, snowy peaks in Frostbite, basalt with lava at its foot in the Volcano, cloud banks in Cloud Isles,
  glowing navy rock in the Abyss, purple rock with crystals in Cosmos. Behind the walls the ground is plain; the
  landmarks (the volcano, the peaks, the floating isles, the moon) rise above them as skyline.
- **Open, like Steal an Egg** (the user, 2026-10-28: "too many trees, I want the map and areas to feel more open"): the
  middle of each band is open studded ground you can see across. Scenery stands only in the **outer half** of each
  side, in a few small groves against the walls, plus a landmark or two. No bush walls across a band.
- **The line:** each band's south edge is a yellow checkered stripe across the whole band, with a **small sign** naming
  the area and its **suggested grip** (red X while yours is under it, green check when not). **No arches and no gates**
  (the user, 2026-10-29: "get rid of the gates in front of each zone. a small sign will do saying the grip
  suggestion"). Anyone can ride into any band; under its grip the Alpha simply catches you.
- **The Alpha and the herd (current layout):** each band's Alpha lies on its bed at the band's **side** (west for odd
  bands, east for even), its herd grazing just in front of it toward home, and the **lure ring** (a dashed white
  circle with the band's fruit turning over it) sits straight across the band from the Alpha, same z, the other side.
  The bed's x = side x (halfWidth - 10 - 14 x alpha_scale). Before 2026-11-15 the herd and bed were on the middle line
  with the road beside them.
- **Each Alpha's bed set piece** (the oak, the clearing, the sun rock, the cave mouth, the cinder cone, the nest, the
  coral reef, the dark moon) is a Blender model fitted to its Alpha: a script measures the Alpha's skinned mesh over
  every bed clip (LieDown, Sleep, Stir, Wake, Idle, Trudge) and checks that every solid prop is at least 1.5 studs from
  it and nothing is in the sweep of its turn. Each bed piece is built at the Alpha's own size, then scaled with it.
- **Deeper = bigger** (the user, 2026-10-29: "the animals at the end should be huge"): each band draws its animals
  bigger (`model_scale` 1x in the Meadow up to 4.4x in the Dino Jungle), and the Alpha grows with its herd, 4 to 6
  times the herd's size. Looks only: income and speed don't read it.
- **Stampede lanes** cross the corridor west to east between a band's line and its herd (the main one 60 wide across
  the Mossy Forest, smaller ones across the Meadow and the Canyon). The walls open where a lane passes, and
  **invisible walls close each gap** (players jumped the fences there to get out, 2026-10-29). The herd has no
  collisions, so it runs straight through them.

### Rules the map follows

- **Props are run through** (the user, 2026-10-29: "all of the blocks models things in the areas are passable through
  so that bigger animals don't have a hard time running through"). Inside every band, every prop has CanCollide,
  CanTouch and CanQuery off. Solid: the ground, anything whose top is at ground level (water, lava, ice surfaces), the
  bridges and stepping stones, the walls and fences, and all of Base Row. A script (`passable.py`) sets this on every
  build, so a new prop is passable on its own; a new thing you ride on goes on its solid list.
- **No hole without a floor** (the user fell through a stream, 2026-10-30): every hole cut in the ground (ponds,
  streams, lava, trenches) names its bed's top, and the ground builder lays a solid floor under every hole cell. Water
  is wading depth, so a mount rides straight through.
- **Budget:** the whole map under about 45K parts, StreamingEnabled, each zone its own Model, repeated props as a small
  set of MeshParts. `RequestStreamAroundAsync` before every spawn and cutscene.
- **Built by a script:** a Python generator writes each zone as Parts into an `.rbxmx`, Rojo builds it to `.rbxm`, it is
  uploaded through Open Cloud and loaded with `InsertService:LoadAsset` into `Workspace.Map.<Zone>`. Studs come from the
  `Studs` MaterialVariant on every big surface; small props (grass, flowers, crates) stay plain Plastic.

### The areas

| # | Area | Distance | Base income/s | Alpha speed | Suggested grip | Animal scale | The look |
|---|---|---|---|---|---|---|---|
| 1 | Sunny Meadow | 150 | 1 | 20 | any | 1.0 | green hills, wooden fences, haystacks, a big oak |
| 2 | Mossy Forest | 300 | 7 | 30 | 500 | 1.2 | block pines, mushrooms, a log bridge, a mossy clearing |
| 3 | Red Canyon | 600 | 45 | 36 | 9K | 1.4 | orange mesas, cacti, a dry riverbed, a giant studded skeleton arch |
| 4 | Frostbite Peaks | 900 | 300 | 48 | 110K | 1.65 | snow slopes, an ice bridge high over the line, a frozen waterfall |
| 5 | Ember Volcano | 1200 | 2K | 64 | 1.8M | 1.9 | black rock, lava rivers under stone bridges, geysers |
| 6 | Cloud Isles | 1500 | 19K | 86 | 25M | 2.2 | cloud-top ground, floating isles, rope bridges, a rainbow |
| 7 | Glow Abyss | 1800 | 118K | 116 | 400M | 2.6 | a glowing sea floor under a see-through sea surface, coral, jellyfish lamps |
| 8 | Starfall Cosmos | 2100 | 770K | 155 | 8B | 3.0 | a starry canopy, a star road rising into a nebula, asteroids |
| 9 | Candy Kingdom | 2400 | 5M | 190 | 120B | 3.6 | candy scenery, outer halves only, no bed set pieces |
| 10 | Dino Jungle | 2700 | 33M | 225 | 2T | 4.4 | a wide jungle band, walled shut at its far end |

Each band has its own palette, light and weather look (sunny, dappled pollen, heat haze, falling snow, embers, sunbeams,
bubbles and god rays, shooting stars), and the road lamps of the old layout matched their band (fire braziers, star
lamps, jellyfish lanterns).

## 4. The lobby: Base Row, the spawn yard

The user, 2026-11-15: "the spawn area needs to look like the picture attached with only 5 per server now ...
obviously don't make it exactly like the picture but similar but it should still fit my game". Before that it was a
ranch street of 8 stables.

```
                     yard back cliff (z -32), trees and bushes on top
   ┌──────┐   ┌──────┐   ┌──────┐   ┌──────┐   ┌──────┐
   │ pen 1│   │ pen 2│   │ pen 3│   │ pen 4│   │ pen 5│        z -40 .. -80, each 36 x 40, 12-stud gaps
   └─gate─┘   └─gate─┘   └─gate─┘   └─gate─┘   └─gate─┘        gates face NORTH, toward the exit
    bench  fruit   (each pen: its bench left of the gate, its own fruit stand right of it)
 race                                                    derby
 sign-up               ( spawn circle )                  stand       the LAWN, z -80 .. -150, open grass
 stand                   (0, -112)                       (betting)
   leaderboards   [trade]  ====== EXIT ======  Herald  FREE  race boards
 ───── front cliff ──────┘ (orange checker:   └────── front cliff ─────     z -150
                            the SAFE LINE)
                      SUNNY MEADOW starts here
```

- **An enclosed square** of bright green checker-studded grass, x -140 to 140, z -150 to -32, sunk between **brown
  studded dirt cliffs topped with grass**: behind the pens, down both sides, and either side of the exit. The front
  opens in the middle (|x| < 56) straight into the first band through the Safe Line's orange checker strip.
- **Max 5 players a server.** The place's MaxPlayers must be 5 (a place setting, set at publish); a 6th player would
  get no pen.
- **5 pens** side by side along the back cliff at x = -96, -48, 0, 48, 96, center z = -60, each 36 (x) by 40 (z), gate
  edge at z = -80, back fence at z = -40, 12-stud gaps between. Each faces north toward the exit. **The map leaves the
  plots flat; the server builds each pen**, its name sign and its bench.
- **Between the pens:** a hook lamp in each gap, a bush against the back cliff in each gap, a round tree in each back
  corner.
- **The lawn** (z -80 to -150) is open grass. On it:
  - the **spawn circle**, a dashed white ring at (0, -112): only the fallback; each player spawns at their own pen;
  - the **race sign-up stand** against the west cliff at (-116, -114), facing east;
  - the **derby (betting) stand** against the east cliff at (116, -114), facing west (these two replaced the Bench Shop
    and Tack Shop buildings on 2026-11-15; benches and stalls are bought in the Shop window and at the bench's sign);
  - the **leaderboards** (3 boards) against the front cliff west of the exit, facing the lawn; the **race
    leaderboards** (2 boards) east of the exit;
  - the **Stampede Herald** (an NPC who sells modifier rolls) at (80, -144), against the front cliff east of the exit,
    and the **FREE** sign beside him (walk up to it and the free-rewards window opens);
  - the **trade table**, one, in the mouth of the exit on its west side, right by the cliff, along the exit line.
- **The middle of the lawn, from the pens to the exit, stays open.** No statue, no Index barn, no Daily Gift crate, no
  Rebirth Altar: Index, Gift and Rebirth are HUD buttons (the user, 2026-10-29: "just keep the stables only and make it
  enclosed more like steal an egg").
- **No herd-reset wall any more.** (Until the lure came in, a glowing force field closed the Safe Line for 10 seconds
  every 4 minutes while every herd was refilled: Steal an Egg's restock.)

## 5. The base: your pen

Each pen is built at runtime by the server in `workspace.Gameplay.Stables.Stable<k>`. Its points are in the pen's own
frame (`GameConfig.STABLE_LOCAL`): x to the right when facing out of the gate, **-Z toward the gate and the lawn**, +Z
toward the back cliff.

| Piece | Local point | Notes |
|---|---|---|
| The gate | (0, 0, -20), 8 wide | ride through it carrying a new animal and it is banked |
| The name sign | (0, 12, -20.5) | over the gate: the owner's name and rebirths; others never see your income |
| The **bench press** | (-12.5, 0, -25.5) | just in front of the gate on the lawn, left side; its head end toward the gate; about 7 x 6 studs |
| The bench's **upgrade sign** | in front of the bench | UPGRADE and the next bench's price, like Steal an Egg's treadmill sign |
| The **Fruit Shop** stand | (14, 0, -27), turned ~30° toward the gate | the right front corner, back against the front fence; 0.55 of the model (about 9 wide, 8 tall); **built only on its owner's screen** ("only you can see the shop"); opens when you stand right next to it (2 studs) |
| The floor | the whole plot | the animals roam it; no stalls, no dividers, no cash trough or collect pad |

- **Animals roam the pen** (the user, 2026-10-28): they wander, graze and walk about under the roof. Each one's cash goes
  **straight into your balance every second**, with a small "+12/s" tag (a dollar-bill stack, then the number) over it,
  seen only by you and only within 35 studs. Other players' animals show no name or income.
- **Real size in the pen** (the user, 2026-10-29: "in steal an egg players have huge animals in their stable"): an
  animal shows at its real size up to 22 studs long; only the biggest late rolls are shrunk to fit, and a big one roams
  less so it stays inside the fence.
- **Stalls are capacity, and the pen's look grows with them.** Start 3, up to 12, bought with cash (base 630, x16 each).
  Every second stall rebuilds the pen in a richer look, like Fish Jump's pond tiers:

  | Stalls | Look | Colours (wall / trim / roof / floor) |
  |---|---|---|
  | 3 | **Rope Pen** (a simple fence, no roof) | tan / dark brown / none / straw |
  | 5 | **Wooden Barn** | barn red / cream / dark red / wood |
  | 7 | **Stone Stable** | grey / dark grey / slate / stone |
  | 9 | **Golden Ranch** | soft gold / gold / deep gold / pale gold |
  | 11 | **Crystal Palace** | ice blue / white / sky blue / pale ice |

  The art track's StableKit shell is used when it has loaded; until then the server draws a stand-in of studded Parts
  in the same colours.
- **Pen full:** the screen offers REPLACE (sell the weakest for 30% of a minute of its income) or SELL the new one, and
  names what REPLACE will do. A favourited animal or one in an open trade is never replaced.
- **Race eggs** (the kart-race prizes) are carried home over your head and set down on the pen floor: at most 5 a pen,
  the 1st-place egg about 10.5 studs tall.

## 6. The systems in short

- **Animals:** each species has **one rarity** (the user, 2026-10-30): the Meadow has 2 Common, 1 Uncommon, 2 Rare, 2 Epic
  and 1 Legendary; the last areas start at Legendary. Rarer = richer, never faster. Size (Runt to Colossal) changes
  income only. Six mutations (Golden, Frozen, Lava, Storm, Rainbow, Galaxy), each its own model with new pieces and a
  new texture, never a tint. A funny nickname from a list ("Sir Trots-a-Lot", "Moo-hammad Ali").
- **The lure** (replaced the lasso, 2026-11-15): stand in a band's lure ring and DROP FOOD throws your rarest fruit. The
  server rolls an animal the moment it lands. A short cutscene: a black silhouette walks out of the herd, a rare one
  holds while "1 OUT OF N" slams in at the top, a quick lasso, and you are on it facing home. Eight fruits add luck (Red
  Apple 1x, free and unlimited, up to Star Fruit 15x); the Fruit Shop restocks every 5 minutes for the whole server.
- **The Alpha always chases** (the user, 2026-10-30): it wakes as you ride off, charges at its band's speed, follows
  you down through every band and gives up only at the Safe Line, roars, and walks back to sleep. It knocks you off
  the moment it reaches you. Asleep it shows a slow breathing loop, giant Zzz and a snore; no meter over its head.
- **Grip is speed** (the user, 2026-11-15): every animal runs at one speed set by your grip, 22 studs/s at grip 0 up
  to 200. Each band's suggested grip makes you 1.1x its Alpha's speed, so at the sign you always get home; a script
  (`sim_ride_chase.py`) checks every sign. Grip goes up only on the bench: walk into it and you lie back and press, a
  rep a second, a +N off the bar. Twelve benches bought strictly in order (Starter +1/s, Iron +5, Steel +30, Titan +180,
  Golden +1.2K, Diamond +8K, Thunder +55K, Cosmic +400K, Nebula +3M, Galaxy +25M, Candy +200M, Dino +1.6B), each a new
  look on the same layout so one animation fits all. Someone else's bench shows only while they lift on it.
- **The ambush:** everyone has a free bat and spring traps, out in the bands only. A rider carrying a new animal home
  can be bonked off; it stands dazed and whoever re-tames it first takes it home. New players are shielded for 10
  minutes. A banked animal can never be taken.
- **Stampede** every 8 minutes: a horn, a 10 s warning, a wall of animals across a lane for 14 s; anyone riding in it is
  thrown. It drops crates to run over and grab.
- **Weather** every 12 to 18 minutes for 4 minutes: mutation chance x8 for its mutation; the sky, light and music change.
- **Rebirth** (a HUD button): needs an animal from a set area and total cash; you lose animals, cash, grip and your
  bench; you keep stalls and Robux items; you gain a permanent cash multiplier and pick one of three trait cards
  (Strong Arms, Swift Hooves, Head Start, Lucky Charm, Green Thumb, Rich Soil). First rebirth about 45 minutes.
- **Retention:** a 7-day gift, offline earnings (50% for 8 h), the Index (with World, Mutations, Limited and Race Eggs
  tabs), limited-edition animals during events, modifiers rolled for gems, kart races with prize eggs. No quests (the
  user, 2026-10-28).
- **Money:** VIP, 2x Cash, 2x Luck, +3 Stalls, 24h Offline and a trail as passes; cash and gem packs, server boosts and
  the **grip ladder** (x2 / x4 / x8 lifting speed, bought in order, kept for good: the blue button that takes the Index
  button's place while you lift, as in Steal an Egg). **Never sell speed or an animal directly.**

## 7. The tutorial

About a minute, no cutscenes (the user, 2026-10-29: "guide them straight to the first animal tell them to lasso and
take it home and then tell them to bench press to get better grip strength"). You spawn and can move at once; a trail
of chevrons leads to a sparkly Rare Pony at the front of the Meadow herd that only you see; it is yours in 2 seconds
and the Alpha never wakes for you; TAKE IT HOME! to your pen; then BENCH PRESS FOR GRIP!, a few reps, and the full HUD.
Words, chevrons and a tapping hand only.

## 8. What it teaches for the next game

- **One straight line of areas reads instantly.** You see every area ahead up the line; distance is the progress bar.
- **A soft gate beats a hard one.** A suggested number on a small sign, and the danger itself (the Alpha catches you),
  works better than walls or locks, and lets a brave player try early.
- **A small server makes a lobby.** Five players, five pens in a row facing the exit, one open lawn, the shops and
  boards against the cliffs: everyone sees everyone's pen and everyone's big catch walk in.
- **Keep the middle open.** Every crowded version of the map was thinned by the user: scenery in the outer half, the
  middle clear, props run-through.
- **Every chase needs one clear finish line**, drawn on the ground and named the same everywhere (the Safe Line).
- **Grow the base with the player.** The pen's look climbing from a rope fence to a crystal palace is a wealth display
  everyone can read from the lawn.
- The bench press was taken whole, with its animation, into Unbox An Animal ([`unbox-an-animal.md`](unbox-an-animal.md)).
