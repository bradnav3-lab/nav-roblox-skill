# 06. Economy and numbers

Where every number in the game lives and how it is proved: `config/economy.json`, the generator that turns it into
`EconomyConfig`, the simulator that plays the loop and must print `ALL TARGETS OK`, "1 IN N" worked out from the
config, the pacing targets (the first minute, the first rebirth, a session), how prices are set, and how to write a
simulator for a new loop. Read it before choosing any price, chance, rate or reward, and before every change to the
economy. Design targets come from the bible ([07](07-game-design.md)); Robux prices are [09](09-monetization.md).

## Rules (always)

1. **Numbers live only in `config/economy.json`.** Every price, chance, rate, reward, cooldown and limit. The
   game reads them through the generated `src/shared/EconomyConfig.luau`; a pure rules module (`GameRules` in the
   starter) turns them into what systems ask ("what does the next upgrade cost?"). A number typed into a `.luau` file
   is a number the simulator never saw.
2. **`python3 tools/gen_config.py` writes `EconomyConfig.luau`. It is never edited by hand.** It drops every key
   that starts with `_` (notes) and the `sim` and `targets` groups, adds the derived tables, adds `_checksum` (the
   JSON's SHA-1, first 12 hex digits, so a playtest's log shows which numbers it ran), and freezes every table, so no
   system can change a number while the game runs.
3. **`python3 tools/sim_economy.py` must print `ALL TARGETS OK` after every change to the JSON.** It exits 1 and
   prints `TARGETS FAILED` otherwise. A change that fails is not done.
4. **`python3 tools/gen_config.py --check` in every check.** It exits 1 when the module does not match the JSON
   (someone changed the JSON and forgot to generate).
5. **"1 IN N" is computed, never typed.** The generator works out each odd from the config and writes it into the
   module (`derived`); the screen prints that number. Shown as a whole number under 10, and to two significant
   figures from 10 up (1 IN 140, 1 IN 31,000,000).
6. **Targets are real minutes; the simulator is 1.5 times faster.** A simulated player never wastes a second, so it
   must reach each target 1.5 times sooner (`sim.real_over_sim = 1.5`). Unbox An Animal's first rebirth was
   designed for 4 minutes and really took its players about 8.5.
7. **A target passes within 15%** (`sim.tolerance = 0.15`) of the median of many seeded players (32 in both the
   starter and Roll Up Animals). A median, not a mean: one lucky player must not hide a slow loop.
8. **Prices are set by the simulator, not by hand**, wherever there are many of them (Roll Up Animals'
   `--solve`). A price set by hand is noted in the JSON with the reason. To make the game harder or easier, change
   the target the solver reads (minutes to a rebirth, seconds a fight should last), never a number it wrote (Fight
   for Animals: `lastSeconds`, never `damageScale`).
9. **Robux prices are not in this file.** They are in `src/shared/Products.luau`, and only after the user's yes
   ([09](09-monetization.md)). What a pass does (its multiplier) is in the JSON.
10. **Every change to a number is written down**: in the JSON's `_` note beside it, in the bible if the bible states
    it, and in `PROGRESS.md`.
11. **After release, a new price never lands on a life already begun.** When Unbox An Animal stopped taking the
    animals at rebirth, it raised the rebirth prices to keep the game as long; a life begun under the old rule plays
    out at its old prices (the old table kept beside the new one, the save saying which rule its life began under).
    Only the cash prices were solved again, so the median player still reached every milestone at the same minute;
    odds, timers and Robux prices stayed as they were. Moving an item players own to another zone or rarity changes
    what they earn too: say who gains and who loses before it ships.

## The look (default, a reference overrides it)

How numbers look on screen (the kit does it; never format by hand):

| Thing | Default |
|---|---|
| Big numbers | `UIKit.short`: 1.2K, 3.4M, 5.6B, 7.8T, then Qa, Qi; Settings > Numbers can switch to "Full 1,200" |
| Cash | green `4BE25C` with the cash glyph; income a second under it, `C4F59A` |
| Odds | "1 IN N" from the config's derived table; nothing printed when N is under 2 |
| A price pill | Sun when affordable, Off (grey) when not, SOON while a Robux id is 0 |

And how the curve feels, from Roll Up Animals' bible: there is always something less than a minute away, and always
something further off worth staying for.

| How far off | Example (Roll Up Animals) |
|---|---|
| a second or two | the next stick |
| 10 to 15 seconds | the next size up |
| 30 to 70 seconds | the pop: cash, dice, a new animal |
| under 3 to 5 minutes | the next purchase, an event clock |
| 4, 10, 22 minutes, then longer | the next rebirth |
| tomorrow | something waiting (income while away, new quests) |

## How to make it

### 1. The files and the routine

| File | What |
|---|---|
| `config/economy.json` | every number, with `_doc` and `_` notes; the `sim` group (how the simulated player plays) and the `targets` group (the minutes to prove) |
| `tools/gen_config.py` | validates the JSON (its groups present, prices rising, the first upgrade free), derives the odds and price tables, writes the module. `--check`, `--odds` |
| `src/shared/EconomyConfig.luau` | the generated module (`--!nocheck`, frozen) |
| `tools/sim_economy.py` | plays the loop, prints the medians against the targets and the verdict. `--story` prints one player's minutes |
| `src/shared/GameRules.luau` | the pure rules both sides use |

After any change:

```bash
python3 tools/gen_config.py          # writes EconomyConfig.luau
python3 tools/sim_economy.py         # ALL TARGETS OK, or fix the numbers
python3 tools/gen_config.py --check  # up to date
tools/lint.sh                        # the rules module still type-checks
```

The generator honours `GAME_ECONOMY_JSON` (a path) for trying a copy of the JSON without touching the real one.

### 2. The starter's numbers

The starter's sample loop (press COLLECT, buy upgrades in order, earn income a second) shows the shape:

```json
{
  "money":   { "start_cash": 0, "max": 1e30 },
  "collect": { "cash": 1, "cooldown_s": 0.25, "bonus_chance": 0.05, "bonus_mult": 10 },
  "upgrades": { "list": [
    { "id": "bare_hands", "price": 0,      "click": 1,   "income": 0 },
    { "id": "gloves",     "price": 20,     "click": 2,   "income": 1 },
    { "id": "bucket",     "price": 90,     "click": 4,   "income": 4 },
    { "id": "cart",       "price": 600,    "click": 8,   "income": 12 },
    { "id": "tractor",    "price": 1600,   "click": 16,  "income": 40 },
    { "id": "barn",       "price": 7000,   "click": 32,  "income": 140 },
    { "id": "silo",       "price": 50000,  "click": 64,  "income": 480 },
    { "id": "farm",       "price": 300000, "click": 128, "income": 1600 }
  ]},
  "robux":   { "cash_pack_minutes": [10], "cash_pack_floor": 500, "vip_cash_mult": 1.2 },
  "targets": { "first_upgrade": 0.25, "third_upgrade": 2.0, "fifth_upgrade": 6.0, "every_upgrade": 25.0 },
  "sim":     { "players": 32, "presses_per_s": 3.0, "idle_share": 0.35, "real_over_sim": 1.5,
               "tolerance": 0.15, "max_minutes": 120 }
}
```

Its run (the first guessed prices failed every target; reworking the gaps between them fixed it):

```
32 players, real minutes = simulated x 1.5, tolerance 15%
  target               want   median
  first_upgrade        0.25     0.26  ok
  third_upgrade        2.00     1.74  ok
  fifth_upgrade        6.00     5.32  ok
  every_upgrade       25.00    23.18  ok
ALL TARGETS OK
```

Roll Up Animals' JSON has 46 groups (zones, herd, ball, walls, wheels, pop, dice, luck, sizes, mutations, pity,
pen, balls, rebirths, alphas, visitors, stampede, weather, away, gifts, quests, robux effects, sim, targets and
more). Its generator and simulator are in `game-building/tools/` as examples; they need that game's JSON, which is
not included.

### 3. "1 IN N"

**A single chance.** For a chance p, N is 1/p, shown rounded: `gen_config.py --odds` prints, for the starter,
`bonus press: chance 5.0000%, exactly 1 in 20.00, shown 1 IN 20`. The module holds `derived.bonusOneIn = 20`, and
the hint "1 IN 20 PRESSES PAYS ×10!" is built from it.

**A roll with luck (best of N tries).** Roll Up Animals' bible gave each size and mutation's odds for a plain full
ball, but the game rolls N tries and keeps the best, where N is the pop's LUCK (three dice multiplied, 1 to 216).
So the generator works the table back to the chance of one try (Fight for Animals' method):

1. List every dice roll (216 of them) times the first ball's luck.
2. For each size s, find by bisection the one-try chance q of "s or bigger" whose average of `1 - (1 - q)^N` over
   the 216 rolls equals the table's chance.
3. One try's chance of exactly s is the difference between neighbours; the same for mutations.
4. Rebuild the table from the single tries and check it to a billionth.

At the pop the game draws from `1 - (1 - q)^N` with N capped (5,000). "1 IN N" on a reveal is one over the chance of
that size and that mutation together under the table's luck: a Big Golden 1 IN 140, a Cosmic Galaxy 1 IN
31,000,000. Extra luck (a better ball, a pass) only improves on the table. Show nothing under N = 2: "1 IN 1" under
every common reveal read as broken.

A pity (a guaranteed rare after K tries without one; Roll Up Animals used 60) is in the JSON and in the simulator.

### 4. Pacing targets

Write the targets into the bible first, as real minutes, then into `targets`. Roll Up Animals' targets (the model
for a "roll, train, rebirth" simulator):

| Milestone | Target (real) |
|---|---|
| first stick (the first thing that happens) | 3 s |
| first pop (the first reward) | 30 s |
| first thing earning on its own | 45 s |
| the first minute's lesson done | 72 s |
| first Rare | 1.3 min |
| first cash purchase (the Wooden wheel) | 2.4 min |
| first Epic | 3 to 5 min |
| rebirth 1 | 4 min |
| first boss caught | 8 min |
| rebirth 2 | 10 min |
| zone 2 | 12 min |
| rebirth 3 | 22 min |
| first Legendary | 30 to 50 min |
| rebirth 4 | 58 min |
| last zone | 17 h |
| rebirth 12 (the last) | 60 h |
| the rarest creature | 30 h or more; most players never |

The rules of thumb behind them:

- **The first reward inside 30 seconds, and the first minute's lesson done inside about a minute.** Unbox lost 8% of
  players before its first crate, waiting for it.
- **The first rebirth at about 4 minutes**, and cheap enough that pressing it gains at once. A third of Unbox's
  players never pressed the first rebirth.
- **No rebirth that needs luck.** Unbox's fourth rebirth asked for 30 times the cash and an animal by chance, and
  players stopped there.
- **Something new (a zone, a boss, a rarity) between each early rebirth.**
- **A session of 30 minutes or more should hold** a rebirth or two, a new zone, a first Legendary.

And what good looks like in the first week (Roll Up Animals' targets against Unbox's real numbers):

| Measure | Roll Up Animals' target | Unbox |
|---|---|---|
| reach the first reward | 91% | 95% |
| finish the first minute | 77% | 85% |
| press rebirth 1 | 66% | 85% |
| stay over 30 minutes | 15% | 25% |
| come back the next day | 5 to 9% | 15% |

(Analytics measures these: [05](05-saves-remotes-security.md), [20](20-testing-and-release.md).)

### 5. Prices

- **A ladder** (upgrades, wheels, balls): each price is set so that the median fresh player first buys it at its
  target. Roll Up Animals' `--solve` searched each price: it widened until the target lay between two prices, halved
  the gap to within 0.2%, kept the end whose median landed nearer, and rounded to three significant figures; then it
  swept all prices again until none moved a landing by more than half the tolerance (at most 4 sweeps). With
  `--write` it saves after every sweep.
- **Early purchases land on pops.** Cash comes in lumps (a pop a minute), so a target between two pops cannot be hit
  at any price: the solver keeps the nearer pop.
- **A rebirth held back by something other than cash** (a boss's wall) is priced at the most it can cost without
  holding it back by more than a fiftieth.
- **Repeated purchases** (a pen slot) grow by a fixed factor (`growth`): 1.9 to 4 times the last.
- **A reward against income.** Roll Up Animals held a FULL ball's pay to about a minute of a plain full pen (36 to
  100 seconds); more and the pen does not matter, less and the run does not.
- **A pass multiplier** is small and permanent (VIP: ×1.2 cash). A cash pack is "N minutes of your income", with a
  floor (the starter: 10 minutes, at least 500).

### 6. Writing a simulator for a new loop

Start from `starter/tools/sim_economy.py` (90 lines). The pattern:

1. **Read the same JSON the game reads**, through `gen_config` (`gen_config.check(data)` first), so the numbers can
   never differ from the game's.
2. **Play the loop step by step as a real player would**: act when the loop allows (a press every
   `1 / presses_per_s` seconds), stand idle part of the time (`idle_share`), buy the next thing as soon as it is
   affordable, with a seeded `random.Random(seed)` so a run repeats exactly. Model what changes timing: travel,
   cooldowns, waits for an event clock, a pop's length.
3. **Record the simulated second each milestone happens** (`reached[name] = t`).
4. **Take the median over `sim.players` seeds**, times `real_over_sim`, against each target, within `tolerance`.
   A milestone with a window passes anywhere inside it, widened by the tolerance; one that most players never reach
   passes if it comes no sooner than its target.
5. **Print one line per target and the verdict**, and exit 1 on a failure. Add `--story` (one player's purchases
   minute by minute): it is how you see why a target fails.

Roll Up Animals' simulator also checked design promises that are not times: that roll speed after removing an
upgrade sign kept the old pace (within 2 at every mark), that every boss can be caught before the rebirth that asks
for it, and that a FULL ball pays about a minute of the pen. Put each such promise in as a check that fails loudly.

What the simulator does not model is written at its top (real players' mistakes, other players, a lag spike).
Measure those live with analytics.

Things a simulator gets wrong unless it is told:

- **A purchase happens only at a payout.** A target that falls between two payouts can't be hit by tuning a price:
  move the target or the payouts (Roll Up Animals).
- **It must save for a rebirth the way a person does.** An upgrade priced close to the next rebirth made the median
  player flip between buying orders, and the target jumped from run to run. Keep upgrades clearly cheaper than the
  next rebirth, or model the choice.
- **Other players take what they share.** Unbox An Animal added four rivals taking crates, and its third rebirth
  moved from 17.2 to 22.5 minutes.
- **Its speeds come from a test, not a guess.** A pace bot in Studio plays a fresh save's first half hour at walking
  pace and logs each purchase and rebirth. Unbox An Animal's bot reached its first three rebirths at 3:37, 7:34 and
  15:51; the simulator said 3.8, 9.2 and 17.2 minutes. Run it after any change to the early numbers.
- **A late life still needs the small things.** Once the pen held the best animals, cheap crates were worthless:
  only 3% of late runs found one worth carrying, against 11% before. Give each late life a reason for small loot to
  matter again (Unbox An Animal).

## References

- `starter/config/economy.json`, `starter/tools/gen_config.py`, `starter/tools/sim_economy.py`,
  `starter/src/shared/GameRules.luau`.
- Roll Up Animals' full versions: `game-building/tools/gen_config.py` (the luck tables, walls, pen and price tables)
  and `game-building/tools/sim_economy.py` (runs, pops, rolls, rebirths, bosses, `--solve`, `--share`).
- The design targets and why: [07](07-game-design.md). Robux products: [09](09-monetization.md).

## Before calling it done

- [ ] Every new number is in `config/economy.json`, with a `_` note if its reason is not obvious.
- [ ] `python3 tools/gen_config.py` ran; `--check` says up to date.
- [ ] `python3 tools/sim_economy.py` prints `ALL TARGETS OK`.
- [ ] Every "1 IN N" on screen reads from the generated module.
- [ ] A new kind of reward or purchase is played by the simulator, not left out of it.
- [ ] The bible and `PROGRESS.md` list any target or number that changed, with why.
- [ ] No Robux price in the JSON.

## Mistakes that already happened

| What happened | The fix |
|---|---|
| Unbox's first rebirth was designed for 4 minutes and took real players about 8.5 | Every target is reached 1.5 times sooner in the simulator (`real_over_sim`) |
| The bible's first numbers failed the simulator: a boss's wall let him be caught at 12 minutes (target 8), a zone's gate opened after the rebirth it was meant to come before, a top ball paid nearly two minutes of the pen (Roll Up Animals, step 2) | The wall went from 1,000 to 300, the gates came down 30%, MEGA from 200 to 170 points; each change written into the bible with its reason |
| Every common reveal printed "1 IN 1": true, but read as broken (step 4) | "1 IN N" shows only when N is 2 or more |
| Removing the Daily Ball took the early pops' cash away and four early targets failed (step 23c) | `--solve --write` again; one price that a second sweep swung about was set by hand and noted |
| Removing the ROLL FASTER sign took away a cash sink and the speed it gave (step 22a) | Speed came from Roll Power instead, with numbers set so the median player's speed stays within 2 of the old sign's at every mark, a check in the simulator |
| The starter's first prices failed every target (first upgrade 0.39 min against 0.25, every upgrade 68 against 25) | The gaps between prices were reworked until the median landed inside 15% |
| A zone placed just before a rebirth with its gate above that life's top Roll Power slipped past the rebirth and opened 15 to 20% late | Lower the gate under the life's peak; a few percent on a wall can move a zone by a whole life |
| Fight for Animals' rebirth 5 asked for a Legendary animal. The simulated player got one at 193 minutes, not 130, and the solver priced the cash from that late arrival: $110B, out of reach for real players | An ask that waits on luck must arrive on time in the simulator before any price is solved from it. It became two Epics, and rebirth 5 dropped to $17B. Run the checks for every way to play too (Fight for Animals' `--power`: a player who fights with powers, not the swords the prices were solved for) |
