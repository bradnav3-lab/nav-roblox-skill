# <Game Name>: the build, step by step

<!--
How to fill this in (delete this comment when done):
- Cut the build into steps a single session can finish and prove. One session a step; a main session starts each,
  waits for its report, checks it, and only then starts the next (game-building/manual/21-working-rules.md).
- Order: the grey-box loop comes first (skeleton, numbers, the core in grey, saves). Art, world and the rest are
  built on a loop that already works and is already fun.
- Each step has a "done when" that can be seen: a playtest, a picture, a number from the simulator. "Looks good" is
  not a done line.
- A step too big for one session is split (5a, 5b) and the split is written in PROGRESS.md.
- A step that shows the bible is wrong changes the bible, with the reason, and lists the change in PROGRESS.md.
- The user's notes after trying the game become a round of new steps (22a, 22b ...), added at the bottom with their
  words first. Never renumber finished steps.
- Roll Up Animals' steps are at the bottom as the worked example. Keep the shape; change the steps to fit this game.
-->

What each step's session is given, and how it is checked: `game-building/manual/21-working-rules.md`. Every step
ends with a dated entry in `PROGRESS.md`; the main session adds its "Checked" line before the next step starts.

## The steps

| # | Step | Read first (bible, chapters) | Done when | Effort |
|---|---|---|---|---|
| 1 | **Skeleton.** `./new_game.sh` already ran; ids in `config/roblox.json`; sync into Studio | 01, 02, 04 | lint clean; an empty game runs in Studio with the HUD shell and a clean console; `python3 tools/opencloud.py check` reaches this universe; whether Studio has DataStore access is written down | high |
| 2 | **Economy.** `config/economy.json` with every number in the bible, `tools/gen_config.py`, a simulator for this game's loop | bible 5, 7; 06 | `ALL TARGETS OK` against the bible's pacing table at 1.5 times sooner; every number that had to move is changed in the bible | highest |
| 3 | **The core, in grey.** One flat field, the attempt, one kind of grey thing to collect, the reveal for cash. The server decides | bible 3, 5.1, 8; 04, 05 | it is fun with no art: smooth on a phone-size test with touch controls; this is the step to be hardest on | highest |
| 4 | **Saves and the loop's spine.** `Data`, the stat and its machine, the walls, the pen and income, the launch and the way home, the signs | bible 3, 4.2, 5.2, 5.3, 5.8; 05 | a full loop survives leaving and rejoining; a failed load kicks; remotes are typed, rate-limited and bounded | highest |
| <5> | <...> | | | |

## Rounds (the user's notes after trying the build)

<Round N (the user, YYYY-MM-DD): their whole message is in CLAUDE.md. One line per step:>

| # | Step | Done when |
|---|---|---|
| <22a> | <...> | <...> |

---

## Worked example: Roll Up Animals

Twenty-one build steps, then three rounds of the designer's notes. Each step was one session (a few were split),
each checked by a main session before the next started. Effort: build sessions at high; the economy, the core, saves,
alphas and the tutorial at the highest; every round-two and round-three step at the highest, because the designer
asked for those to be perfect.

| # | Step | Done when |
|---|---|---|
| 1 | **Skeleton:** the newest kit copied in, the ids, a sync into Studio | an empty game runs with the HUD shell; the key reaches the universe |
| 2 | **Economy:** every number in `config/economy.json`, the generator, a simulator for this loop | `ALL TARGETS OK` at 1.5 times sooner |
| 3 | **The core, in grey:** one field, the ball and rider, one grey animal; stick, grow, FULL, chute, pop | fun with no art; smooth on a phone-size test; 200 animals at 60 frames |
| 4 | **Saves and the loop's spine:** saves, the wheel and Roll Power, walls, pen and income, cannon and board, chutes, signs | a full loop survives a rejoin; a failed load kicks |
| 5 | **Block animal pipeline and the Farm's animals** (5a the pipeline and four herd animals; 5b the alpha, Meshy first) | seen at game size beside a player; no stretching; budgets met |
| 6 | **The Sunny Farm and the lobby for real:** a top-down plan first, then the kit pieces | under 150K triangles before animals; nothing see-through |
| 7 | **The pop's show, dice, sizes and luck, then the windows** | rolled and saved before shown; "1 IN N" from the config; every window at five sizes |
| 8 | **Rebirth and analytics:** twelve rebirths, muscle memory, REBIRTH READY, the funnels | twelve rebirths run by moving the save; the first can't be missed |
| 9 | **Alphas, bullies and other players** | tested with two players; nothing but a prize passes between them |
| 10 | **Mutations:** six looks per Farm animal, shinies, weather | each look its own model, loaded before shown |
| 11 | **Visitors and the stampede,** with the Savanna built from data as zone 2 | a Legendary visits and is caught; a stampede runs with MEGA balls and a leader |
| 12 | **Coming back:** hamsters, night balls, cash while away, gifts, quests, index rewards, boards, badges, OG tag | each tested by moving the save's clock, never by waiting |
| 13 | **Sound:** the manifest first, then the takes, levelled and uploaded; the interface sounds; music | every sound plays at one loudness; the batch logged |
| 14 | **Tutorial and onboarding,** its own step at the designer's request | a fresh save finishes the first minute fast, at both sizes; every arrow points right from anywhere |
| 15 | **Zones 3 to 8** (15a to 15f, one zone a session) | each zone passes the Farm's checks |
| 16 | **The rare creatures** (16a to 16d, a few a session; Meshy first, block giant as fallback) | modelled eyes, soft bones, the stretch check passes, flat bright colour |
| 17 | **Pictures** by Codex (ran alongside 16, at the designer's request) | no word or digit drawn by Codex; nothing goes live |
| 18 | **Team Ball** | tested with two players |
| 19 | **Robux, as a proposal only:** the shop, the product list with every id 0, the list for the user | the shop says SOON; a fake receipt grants and saves |
| 20 | **The last pass:** performance in a stampede on a phone-size test, memory over 30 minutes, the server review, the release checklist, five sizes | every finding fixed or listed; the tutorial still passes |
| 21 | **Stop and report to the user:** what is built, what was never proven, what needs their yes | the user has tried it |

**Round two** (the designer's notes after trying it; order 22a, then 22b with 22e alongside, then 22c, then 22d):

| # | Step | Done when |
|---|---|---|
| 22a | The UPGRADE WHEEL sign beside the wheel; ROLL FASTER gone (speed rises with Roll Power); the gift's timer readable | the sign buys wheels while running; the first wheel's tutorial step points at it |
| 22b | Huge themed walls up both sides of every zone and round the lobby, props against them; clear chute mouths | no fence left at a zone's sides; the zones above stay in view |
| 22e | Every window in Fight for Animals' layout, from its code, with new Codex banners | every window at five sizes |
| 22c | The cannon as a show: hop in, swell, boom, a flight pose with faint trails, sounds | the show plays every launch; no effect hides the player |
| 22d | The pop as Fight for Animals' egg hatch: dice, the egg of the best animal, its size steps, crack, hatch, mutation | rolled and saved before it plays; eggs and sounds uploaded again for this game |

**Round three** (one session each; 23d's code written alongside, hooked in after 23b and 23c passed):

| # | Step | Done when |
|---|---|---|
| 23a | Into your hands (one hand or two, over the head, at pen size) and tap your pen to place; the ANIMALS window's UNEQUIP | only a placed animal earns; a full pen says so and swaps |
| 23b | The hotbar (three squares, a fourth while holding one from the backpack), the backpack, the BACKPACK button | squares and cards hold, never sell |
| 23c | The SELL shop in the lobby's middle (a shopkeeper behind a counter); the Daily Ball removed | selling only there; SELL ALL leaves locked ones |
| 23d | The lessons for the new flow; the first minute's funnel; round three played through | each lesson points and is taught once |

**Round four** (one session, at the designer's request): the rare four in every zone, anything up to your upgrade
sticks from the first second, rare animals hatching one by one, a smooth stampede, and haptics on phones and tablets.
