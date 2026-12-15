# How Roll Up Animals was found: the first run, step by step

On the evening of 2026-12-10 the owner asked for a new game in the late-2026 animal genre
(`the-rules.md` has the brief). About twenty minutes later a session pitched Roll Up Animals. The owner said to build
it the same night. This is what that session did, why it worked, and what this pipeline now does better.

The original pitch is kept whole in `runs/2026-12-10-roll-up-animals/pitch.md`.

## What the session did

| # | Step | What it did | What it found |
|---|---|---|---|
| 1 | **Read the brief and the studio's notes** | Read its memory and the owner's other games' design files (Unbox An Animal, Fight for Animals, Mine A Diamond) | The owner's own framework, written in the Unbox bible: *every hit changed one phase of the loop and left the rest alone* |
| 2 | **Searched each game the owner named** | About ten web searches: one per game, then the genre's trend | Guide pages for Snipe For Animals, Throw Food For Animals, Steal an Egg and Wake Up An Animal |
| 3 | **Tore them down in parallel** | Five web-fetch subagents, each with a fixed list of questions (the core loop, the stat and machine, the gates, the luck roll, pens, money, retention), each asked for one combined breakdown | The real numbers: Range on dummies, a pull-up bar giving a rep every 0.5 s, gates from 750 to 10M, dice × rarity × size × mutation, pens of 6 to 8 |
| 4 | **Read the charts** | GGRecon's fastest-growing list, Rotrends' genre page and the histories of two games | Jump for Animals spiked to 375K and fell under 100; Skate for Animals peaked at 20.5K |
| 5 | **Wrote "the machine"** | Distilled the 12 rules every hit shared | The title is the tutorial; one stat, one machine, one wall; zones reprice 20×; the reveal is a stacked lottery with printed odds; few slots, income for ever; something always about to happen |
| 6 | **Studied the flops** | Looked for the games that failed and why | Verb swaps fail: Roll a Dough for Animals (a dough throw at the same line) peaked at 678 |
| 7 | **Named the gap** | Asked what was true of every game | *"The get is one shot, for one animal, standing still. None has growth inside a single attempt."* |
| 8 | **Filled the gap** | A sticky ball that grows as animals stick to it (growth inside one attempt), plus the alpha that bullies you until you can roll it up (the threat becomes the prize) | The idea |
| 9 | **Checked whether it was taken** | Four searches for the mechanic and likely titles; one fetch of the nearest games | No Roblox game joined a growing sticky ball to the animal-income loop. Its ancestor outside Roblox (an old console game) meant a stay-away list for look, names and story |
| 10 | **Pitched** | One line, the kid sentence, the loop, what the genre taught, what's ours (6 points), what brings them back, risks, two runner-ups, the owner's calls, sources | The owner: build it |

## Why it worked

- **It started from the owner's own framework** (change one phase) instead of a blank page.
- **It found the gap by listing what every game shared** and breaking it. That one sentence carried the idea.
- **It joined three lenses at once:** growth inside one attempt, flipping a role, and a mechanic brought in from
  outside Roblox. The best ideas usually stack lenses.
- **It kept the whole skeleton** (the wheel for training, the walls, the luck reveal, the pen, the clocks,
  rebirths) and changed only how the get feels. So it was new and familiar at once.
- **It had a toy verb.** Rolling a ball that grows is fun with no numbers at all.
- **It had clips built in:** rolling up your friend, the bully flipping, the ball swelling with every size up.
- **It checked for collisions** before pitching, and named its ancestor honestly.

## What happened after (what the owner kept, changed and loved)

The owner had it built in 21 steps and four rounds of changes. What they changed shows what they value:

- **The reveal had to be a show.** Round two replaced the pop's reveal with Fight for Animals' egg-hatch cutscene,
  dice and all. The owner loves a big, cinematic "what did I get" moment.
- **Familiar patterns from hit games.** Round three held the animal over the player's head with a hotbar and
  backpack like another popular game, and added a sell shop. The owner wants patterns kids already know.
- **Less gating, more fun from second one.** Round four let anything up to your upgrade stick from the first second
  instead of chicks, then pigs, then cows. The owner prefers instant fun to a slow unlock ladder.
- **More rare things to chase.** Round four added four rarer animals per zone, sparkling, and more often in a
  stampede.
- **Feel and polish on phones:** a balancing run on the ball, haptics, no lag in the stampede, louder dice, drama
  music while rolling.

Lessons for the next pitch: lead with the reveal moment, use UI kids already know, put the fun in the first second,
and always have something rare in view.

## What this pipeline does better

| The first run | This pipeline |
|---|---|
| Looked at one genre, the one the owner named | Scans all of Roblox and picks the space from evidence |
| Read size more than growth | Records 7- and 30-day change, ages, and new games breaking in; gives every wave a stage |
| Barely looked at YouTube and TikTok | Video and social are one of the four required kinds of source |
| Weighed about five ideas | Goes wide with 40 or more across 8 or more lenses, then narrows |
| The session that made the ideas also judged them | An independent critic panel judges the cards without seeing scores |
| Didn't check Roblox's ranking rules | Scores each idea against the official signals (first-minute bounce, play days, 28-day retention, co-play) |
| Tested no clip or thumbnail | Every card has its clip, thumbnail and YouTube title, and they're scored |
| Left nothing for the next run | Keeps a run log, a monthly snapshot and the lessons, so each run starts smarter |
| Took twenty minutes | Takes its time: one to three hours of research is cheap next to building the wrong game |
