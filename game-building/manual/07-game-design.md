# 7. Game design: the loop, the systems and the bible

What a game "just like Roll Up Animals" is, and how to design one: the machine every hit in this genre runs, the
one phase you change to make it yours, the systems that hang off the loop (rarity, luck, mutations, zones, live
moments, other players, coming back), how it should feel, and how all of it is written into one file, the bible.
Read this after an idea is picked and before anything is built, again whenever you add or change a system, and
whenever the user's notes come back after they try the game. Finding the idea itself is the game-ideas part:
[`../../game-ideas/SKILL.md`](../../game-ideas/SKILL.md). Its one-page `brief.md` is where this chapter starts.

## Rules (always)

1. **The bible is the one source of truth for what the game is.** Every system, the world, the look, the sound, the
   money and the open questions live in the game's `BIBLE.md`. A system that is not in the bible is not built until
   it is. When building shows the bible is wrong, change the bible with the reason, and list the change in
   `PROGRESS.md` ([21](21-working-rules.md)).
2. **Every design choice is written with its reason, where the user can overrule it.** Mark the user's own calls
   with their date and words (they live in `CLAUDE.md` too); mark the session's choices in the bible's OPEN table
   with "why, and what the other choice was". Never change a user's call without asking.
3. **Original, built on what works.** Keep the genre's skeleton (the stat and its machine, the wall on a sign, zones
   that reprice, the reveal with odds, the base that earns, rebirth) and change how one phase feels. Never just swap
   the verb or the theme: those clones die (below). Never take another game's look, names, story, music or
   characters, nothing from any film, show, game or brand, and no Italian brainrot. If the mechanic has a famous
   ancestor, the bible has a "Stay away" list naming what is never taken from it.
4. **Judge it as a 12-year-old.** The title is the tutorial (a verb and a thing). The first reward lands inside 30
   seconds, the first action in 3. The kid can tell a friend the game in one breath. If a step needs reading, it is
   too hard.
5. **The server decides** money, rolls, rewards, what is caught, and who holds a prize. The screen asks and draws
   ([05](05-saves-remotes-security.md)).
6. **What is shown is what was given.** A reveal is rolled and saved before its show plays. Every "1 IN N" comes from
   the config, never typed.
7. **The player never stands still waiting,** and the next goal is always on screen: the next wall on a sign, the
   next size under the stat, a clock for the next event. The training machine is the only place the game plays
   itself.
8. **Rebirth never takes the collection.** It takes the run's currency, the stat and the machine, and gives a
   permanent boost. (Unbox An Animal's designer: *"people are leaving after a rebirth because it wipes their
   animals"*.)
9. **Fair to other players.** Slapstick for everybody, robbery only for prizes: a bigger player can fling a smaller
   one for laughs, but nobody loses what they own. Robux never buys a win over another player that cash cannot also
   buy ([09](09-monetization.md)).
10. **No gambling, no shouting across servers.** Dice and eggs are a show over a roll the server already made; no
    one bets anything. Nothing a player does is announced to other servers. Likes and favourites are never rewarded.
11. **Numbers live in `config/economy.json` only,** and the pacing is proven by a simulator, designed to be 1.5 times
    faster than you want, because real players are slower than any plan ([06](06-economy-and-numbers.md)).
12. **Measure with ten funnels at most,** fixed names, never a number or a rarity in a name; the owner's accounts and
    Studio send nothing.

## The look (default, a reference overrides it)

"The look" of a design is its shape and its numbers. When the user's words, brief or references say nothing about a
point, use Roll Up Animals' choice below. When they do, theirs wins, and the bible says so.

| Point | Roll Up Animals' default |
|---|---|
| Loop | fire out, collect inside one growing attempt, ride home, one big reveal, place it to earn, train, again |
| One run | 30 to 70 seconds (cannon 4.4 s, field 20 to 50 s, chute 3 s, pop 4 to 20 s) |
| Players a server | 5 (small servers keep everyone in sight of each other) |
| The stat | one: Roll Power, raised on a hamster wheel at the plot |
| Zones | 8 at launch, each a cliff above the last, the next wall on a sign; 2 more shown as COMING SOON |
| Each zone reprices | its first animal earns about 20 times the last zone's first |
| Rarities | 8, Unbox An Animal's names and colours: Common, Uncommon, Rare, Epic, Legendary, Mythic, Secret, Divine (plus ALPHA for the giants) |
| Sizes | 7: Normal, Big, Huge, Colossal, Titanic, Gargantuan, Cosmic |
| Mutations | 6 looks, each its own model: Golden, Frozen, Lava, Storm, Rainbow, Galaxy |
| Pen | 8 slots, up to 16 with cash, +4 with a pass |
| Rebirths | 12, at about 4, 10, 22 and 58 minutes, then slower to about 60 hours |
| Clocks | alpha 3 minutes (1 awake, 2 asleep), visitor about 4 minutes, rare walk-in about every minute per zone, weather every 12 to 15 minutes for 3, stampede every 20 minutes for 90 seconds |
| Currency | one: cash. Luck comes from a second thing to buy (balls), not a second currency |

## How to make it

### 1. What a game "just like this" is

The reference game's designer set the brief in one message. Use it for every game made from this folder unless the
user says otherwise:

> *"original like how unbox an animal was somewhat original, but build off of the other games and not just switching
> everything around"*, keeping *"the idea of doing something training and upgrading to get better and then doing it
> again and making more and more money"*, judged as *"a 12 year old that wants to play his favorite brain numbing
> roblox game"*.

So: **train and upgrade, collect, earn, then do it again bigger**, with one phase that feels like nothing else on
Roblox.

**The machine every hit runs.** The research behind Roll Up Animals (Snipe For Animals, Throw Food For Animals, Steal
an Egg, Wake Up An Animal, Unbox An Animal, Fight for Animals, Mine A Diamond, the charts) found the same parts in
every one:

1. **The title is the tutorial.** A verb and a thing. A kid knows what to do before it loads.
2. **One stat, one machine at the base, one wall.** Throw Power on a pull-up bar, Speed on a treadmill, Roll Power on
   a hamster wheel. It runs while they watch videos.
3. **The next wall is always on a sign** ("NEXT ZONE: SAVANNA 8K").
4. **Each zone reprices everything.** A common in the new zone out-earns a rare in the last one by about 20 times.
   That jump is the real reward.
5. **The reveal is a stacked lottery with the odds printed:** dice times rarity times size times mutation, shown as
   "1 IN 436,252".
6. **Few pen slots, income forever.** Every catch is judged against your worst animal.
7. **A second thing to buy, for luck** (balls, crates, eggs), so cash has two places to go.
8. **Something is always about to happen:** a boss awake for 3 minutes, a weather countdown, an event.
9. **An index that pays** for finishing a page.
10. **Rebirths** that reset the run for a permanent boost.
11. **Weekly updates, with the owner live in a server** for a while.
12. **The same few Robux items** sell everywhere: 2x Cash, 2x Training, luck, Server Luck.

**Swapping the verb fails.** Roll a Dough for Animals (a throw-distance game with dough) peaked at 678 players.
Jump for Animals spiked to 375 thousand and was down to dozens soon after. The games that lasted changed how one
phase *feels*.

**Finding your phase.** Look for what every hit does the same and nobody questions. In this genre, the "get" was
always one shot, one animal, standing still: no growth inside an attempt, and the threat never became the prize.
Roll Up Animals changed exactly that phase: the attempt is a snowball that grows, and the bully you dodge at size 2
is the prize you roll up at size 5.

### 2. The core loop, worked example (Roll Up Animals)

```
 YOUR PLOT: wheel, hamsters, pen ($/s), POP pad, cannon, two signs
   |
   v
 CANNON (4.4 s): hop in, the cannon swells, BOOM, you fly onto your best zone
   |
   v
 ROLL (20-50 s): anything up to your upgrade sticks, the ball grows, SIZE UP!,
                 dodge the alpha, roll up a sparkling rare one ... BALL FULL!
   |
   v
 CHUTE (3 s): slide home, safe (the pop is rolled and saved here)
   |
   v
 POP (4-20 s): cash bursts out, the luck dice roll, the ball becomes the egg of
               your best animal, it grows, cracks and hatches into your arms
   |
   v
 TAP YOUR PEN: it earns cash for ever  ->  run in the wheel (Roll Power), buy a better
 wheel, a luckier ball or a bigger pen  ->  fire again, bigger, further up the hill
```

The parts, and the job each does:

| Part | What happens | Its job |
|---|---|---|
| Cannon | walk into its ring; the rider hops in, it swells for 1.2 s, booms, and flies them 2.6 s onto the best zone they can roll | the launch is a show every run; never a menu |
| Field | the ball sticks anything up to the player's upgrade from the first second; each stick plucks a note higher; at each size the ball swells, the camera steps back and a line says what now sticks | the snowball: growth inside one attempt |
| FULL | the bar fills; at FULL the ball stops sticking and a line points to a chute | an end the player chooses the timing of |
| Chute | a slide home, safe from everyone | time for the server to roll and save the pop |
| Pop | the cash burst, the dice (1, 2 or 3 by home, HALF or FULL), the egg of the best animal on the ball, its size steps, the hatch, the mutation | every run pays twice: the pile as cash, the best as an animal |
| Hands and pen | the new animal lands in your arms; tap the pen's floor to place it; only a placed animal earns | the collection, judged against your worst slot |
| Wheel | run in it: laps raise Roll Power; Roll Power raises what sticks and how fast you roll | the one stat and its machine |
| Walls | each animal size and each zone needs Roll Power; the next one is always written on screen | the next goal, always visible |
| Signs and shops | UPGRADE WHEEL by the wheel, BIGGER PEN by the pen, the BALLS shop in the lobby (luck) | two places for cash to go |
| Rebirth | 12 of them; takes cash, Roll Power and the wheel; keeps every animal, slot, ball, hamster and the index | the long loop |

A run costs nothing, for ever. (Unbox An Animal's designer, on paying for each crate: *"it kind of ruins the game
having to pay for them"*.) A zone never runs dry: a rolled-up animal is back about 12 seconds later.

### 3. Designing the loop for a new theme

Work through these in order and write each answer into the bible before building anything:

1. **The verb and the thing** (the title): "Roll Up Animals", "Throw Food For Animals". If a kid can't act on the
   title alone, change it.
2. **The phase you change.** Name the phase every hit does the same, and what yours does instead. One phase only;
   everything else keeps the skeleton.
3. **The stat and its machine.** One stat, raised at the base by a machine the player runs in or on. It must matter:
   set the walls so about a fifth of play time is on the machine, and show the stat's effect (Roll Power raises
   what sticks and the roll speed; "FASTER! SPEED 27").
4. **The attempt.** Short (30 to 70 seconds), free, always ending in a reveal. Something reacts to every input.
5. **The reveal.** Rolled by the server before the show; dice or a luck number on screen; size and mutation in one
   "1 IN N"; a big moment for rare ones, a skip for plain ones after the first two.
6. **The base.** Few slots, earning every second, upgraded with cash on a sign beside it.
7. **The second thing to buy.** Luck: balls, eggs, crates. Never a second currency in the first version.
8. **The walls and zones.** Each zone about 20 times the last; the next wall on a sign at the base and on the HUD.
   No zone is shut: a weak player may visit anywhere, they just can't catch what's too big.
9. **The threat that flips.** A giant that hurts you now and is the prize later (alpha, boss).
10. **Rebirth.** What it takes (the run's currency, the stat, the machine), what it keeps (everything collected),
    what it gives (a permanent multiplier, shown big before the press).
11. **What brings them back** (below), and **what other players do to each other** (below).
12. **Stay away.** The famous ancestor of your mechanic, and what is never taken from it. Roll Up Animals' list: the
    old sticky-ball game's look, story, words, music and name; no betting (the dice are a show).

What to take from the hits, and what to leave:

| Take | Leave |
|---|---|
| the twelve parts of the machine above | their names, characters, art, sounds, words |
| the shape of their windows and HUD, rebuilt from your own kit | their pictures and ids (every asset is made and uploaded again) |
| the pacing of their rebirths (fast first three) | anything that wipes the collection |
| luck as the best seller | luck that buys a win over other players |
| one shared clock everybody watches | global announcements across servers |
| an event every 20 minutes | fake countdowns, anything that tricks a tap |

### 4. The systems

#### Rarity ladder

| Rarity | Earns (times Common) | Size in pen (studs) | Who has it |
|---|---|---|---|
| Common | 1 | 2.5 | the herd |
| Uncommon | 3 | 3.5 | the herd |
| Rare | 8 | 5 | the herd |
| Epic | 20 | 7 | the herd |
| ALPHA | 60 | 12 | the zone's giant |
| Legendary | 150 | 12 | visitors, rare walk-ins, stampede leaders |
| Mythic | 500 | 13 | the same, later zones |
| Secret | 2,000 | 15 | the same, later zones |
| Divine | 10,000 | 16 | one: The Sunroller (and the Volcano's rarest walk-in) |

- Each zone's ladder starts again; the zone's Common earns about 20 times the last zone's Common.
- **Keep the best names scarce.** The herd is Common to Epic. Legendary and above are invented creatures that come
  and go, so they stay rare in everybody's pen. Keep one tier almost nobody has.
- Roll Up Animals launched with 56: 8 zones of 4 herd animals and an alpha, plus 16 rarer creatures. Round four
  added 32 more, the "rare four" of each zone. More come with each update.
- **Originality for creatures:** real animals or invented ones, never a character from anything; no plain dragon,
  unicorn, griffin or phoenix. Nothing taller than 45 studs in the pen.
- **Nothing a player owns is taken away.** When Fight for Animals had too many top rarities, each zone kept a window
  of four; the animals cut moved to a LIMITED tab of the index ("UPDATE 1"). Their owners keep them and what they
  earn; they leave the eggs and the zone's counts.

#### Luck and "1 IN N"

- **Luck is tries.** LUCK x N means the roll is made N times and the best counts. The dice multiply: three dice give
  x1 to x216. Balls (x1 to x10), rebirths (+5% each), friends in the server (+10% each), passes and boosts multiply
  on top, capped at 5,000 tries.
- **Luck never changes which animal you caught**, only its size and its mutation.
- **One "1 IN N" for the whole result** (size and mutation together), from the config, shown only when N is 2 or
  more.
- **Pity:** a Big or better at least every 25 pops, a mutation at least every 60.
- **Show what counts.** A luck card shows the total after its cap. BreedASlime shows pity as a meter that works as a
  floor (a rarer roll is kept). Free luck (pity, mastery stars) is never sold, filled or skipped with Robux.

| Size | Pays | Chance (one try) |
|---|---|---|
| Normal | x1 | the rest |
| Big | x1.5 | 12% |
| Huge | x3 | 3.3% |
| Colossal | x6 | 0.6% |
| Titanic | x12 | 0.1% |
| Gargantuan | x25 | 0.02% |
| Cosmic | x60 | 0.004% |

#### Mutations and shinies

| Mutation | Pays | Chance (one try) | Its weather |
|---|---|---|---|
| Golden | x1.5 | 6% | Gold Rush |
| Frozen | x2.5 | 2% | Snowfall |
| Lava | x3.5 | 1% | Heat Wave |
| Storm | x5 | 0.5% | Thunder |
| Rainbow | x8 | 0.3% | Rainbow Skies |
| Galaxy | x15 | 0.08% | Starfall |

- **A mutation is its own model,** never a tint ([14](14-models-block.md)).
- **Shinies:** 1 in 150 of the herd is born already mutated and sparkles. Anyone can roll it up.
- **Weather:** every 12 to 15 minutes, one weather for 3 minutes, named under the clock; its mutation is 8 times
  likelier. It never hides anything on screen.

#### Zones, the progression spine

- One straight lane up a hill: the lobby at the bottom with 5 plots, each zone a cliff above the last, the cannon
  firing up and chutes bringing you down. Each zone's back stays open so the next zone above is in view.
- Huge themed walls up both sides of every zone and round the lobby, with big props on the floor against them
  ([17](17-world-and-maps.md)).
- Roll Up Animals' zones and their walls: Sunny Farm (free), Savanna 8K, Jungle 350K, Frozen Peaks 7M, Desert 100M,
  Dino Valley 2B, Storybook Woods 30B, Volcano 500B. Inside a zone, each animal size has its own wall.
- Plan two more as COMING SOON on the board: they promise the next update.
- **Say how hard a zone is, and never gate it twice.** Fight for Animals put a sign in every area: a tick (ready), a
  warning (really hard) or a cross (nearly impossible), from the player's stat against the area's recommendation,
  with the meaning in words. A rebirth sends the player home: their stat is gone, and the zone they stand in could
  now flatten them.
- **A no explains itself where it happens:** a red outline on the thing, a short line naming what is missing ("NEEDS
  PICK POWER 3"), never a silent no (Rox World).

#### Live moments (something is always about to happen)

| Moment | How often | What it is |
|---|---|---|
| Alpha | one shared 3-minute clock: 1 awake, 2 asleep ("ALPHAS 1:42") | each zone's giant hunts; it warns with its body (rears, stomps twice; never a red circle); a kick shakes a fifth of your ball loose; a dodge pays DODGED!; at size 5 it flips and is the prize. From rebirth 3 a rebirth needs a named alpha (never luck). The first 5 minutes of a new player are gentle |
| Rare walk-in | about every minute in each zone, stays about a minute | one of the zone's rare four walks in sparkling; the small ones most often; a short line in that zone |
| Visitor | about every 4 minutes for 90 s | a Legendary or better, taking turns among players who can roll it; anybody's until it's home |
| Weather | every 12 to 15 minutes for 3 | above |
| Stampede | every 20 minutes for 90 s, warned a minute ahead | three times the herd, every ball one size bigger (MEGA), double pay, and a leader per zone; rare walk-ins far more often |

A **prize** (an alpha, a visitor, a leader) glows while you carry it, slows you 15%, and a ball as big or bigger can
ram it loose. It is yours when it's home.

**Moments on a clock need nobody.** An event the owner starts needs the owner online. BreedASlime plans its own on
a UTC clock instead: a featured day each month (x10 luck for 3 hours) and a weekly storm at a fixed hour (a free drop
to everyone online every 30 s for 15 minutes; a missed drop is missed). Times are shown in the player's own clock
(`DateTime:FormatLocalTime`), a HUD chip counts down from the day before, and a Studio switch starts one.

**Most players join after a moment began.** Try a late joiner for every server-wide switch: Unbox An Animal's snow
was built before the fences were drawn, and most players saw bare pens. A big moment is not replayed for someone who
joined more than about 20 s after it started; they get the after state (Roll Up Animals).

#### Other players

- **Slapstick for everybody, robbery only for prizes.** A much bigger ball rolls up a smaller rider for 2.5 seconds,
  legs kicking, then flings them; they lose nothing (Unbox An Animal lost 7% of its visits right after a bonk, so
  nobody loses anything to one). Same sizes bump. Only a carried prize can be knocked loose.
- **Safe places:** the chute, the cannon's flight, the plots, a new player's first 5 minutes; 3 seconds immune after
  a fling.
- **Team up:** two friends ride one ball (Team Ball): one size past the better limit, and each rider gets a full pop.
- **A shared win pays everyone in it,** each with their own roll, whoever's hits landed. Decide the winners after the
  last blow is counted: Fight for Animals decided inside the blow, so a boss beaten in one hit paid nobody, and a
  crewmate of a strong friend got nothing. Put a shared target back for everyone else at once.
- **New players can't be robbed.** In Unbox An Animal a new player's low-rarity crates cannot be taken for their first
  5 minutes; a soft boop and a shield flash tell both players why. While one player's purchase window is open at a
  shared spot, everyone else sees BEING BOUGHT.
- **No farming one opponent.** BreedASlime counts a battle only when it is played to the end, and pays 100%, 50%,
  25%, then nothing for the same opponent within a day.
- **The server decides every touch.** Only a ball on the ground, not flagged as too fast, may catch, hold, ram or be
  paid.

#### Held, placed, backpack, sell (round three)

The new animal goes into your hands, not straight into the pen. Only a placed animal earns. Small ones are held
overhead on one hand, big ones in both, always at their pen size. Tap the pen's floor to place it; a full pen says
YOUR PEN IS FULL! and a tap on a placed animal swaps. Unplaced animals wait in a backpack (100), the newest three on
a hotbar; selling happens only at a SELL shop in the lobby, never from a menu. A carry limit is what makes "go back
and sell" a choice: when it is full, say FULL! and pulse the way back (Mine A Diamond).

### 5. Coming back

Unbox An Animal's own numbers (13,112 new players): 5 to 9% came back the next day against a genre norm of about
15%, and only 15% of visits lasted 30 minutes. The causes were nothing to come back to, walls that came too fast,
and the collection wiped at rebirth. So plan these before the build:

| Thing | Roll Up Animals' version |
|---|---|
| Work while away | hamsters (at rebirths 1, 2, 4, 6, 8) roll night balls: one each, the first after 2 hours, then one an hour; cash while away at half income for up to 8 hours |
| The welcome back | a board at the plot: "WHILE YOU ARE AWAY: 2 NIGHT BALLS, UP TO $1.2M, TOMORROW: NEW QUESTS"; several pops in a row on return; a welcome-back ball after 24 hours |
| Playtime gifts | at 1, 3, 5, 10, 15, 20, 30, 40, 50 and 60 minutes of a day's play, added up across visits; the 60-minute one is the best; the day is the player's own (midnight where they are) |
| Quests | 3 a day |
| The index | +5% cash for each finished page; a RARE page; the rare four on each zone's page |
| Leaderboards | 4 (rebirths, cash a second, biggest ball, rarest "1 IN N"), top 10, read every 2 minutes; the owner never on them |
| Status | the OG tag for the first 1,000 to play 60 minutes; 18 badges (first pop, each alpha, first Legendary, Mythic and Ancient, The Sunroller, rebirths 1, 3, 6, 12, OG) |
| Asks | a favourite prompt halfway to the second rebirth; a "leave a like" line from rebirth 3, three times a visit at most; never rewarded |
| Community | a free hamster for joining the group, checked by the server when claimed (Roblox allows rewarding a group join, never a like or a favourite) |
| Notifications | opt-in, after the first rebirth, one a day at most, never fake urgency |
| Live events | the owner starts them from an admin panel; one saved record every server reads every 15 seconds; no broadcast |
| Updates | weekly, with the owner live in a server for a while |

A number promised to players is never changed once they have seen it, and none is kept back for anybody: Unbox An
Animal's OG tag is for the first 500, ever, first come first served.

**Show what waits before they leave.** About ten minutes in, and on the pause menu, show the cash that builds while
away and tomorrow's reward: Unbox An Animal kept 8 hours of offline cash and never said so. A daily reward that
starts at Common is worthless after ten minutes; it grows with rebirths and shows a streak.

Round three of the reference build removed the Daily Ball (the designer: *"get rid of daily ball ... don't need two
gift buttons"*). One gift button, playtime gifts, is enough.

### 6. Feel

*"The game comes down to how a stick, a size-up and a pop feel."* The first thing built in Studio is a grey field,
one ball and one animal, tried on a phone. Every effect, clip and the sound that goes with it is made in the VFX and
animation part: [`../../vfx-sfx-animation/SKILL.md`](../../vfx-sfx-animation/SKILL.md). The design rules it serves:

- **Everything reacts.** A stick squashes the ball for a twelfth of a second, plucks a note two semitones above the
  last (the scale resets after 1.5 s), and a "+$" rises. A size-up holds time for a blink, swells the ball, rings,
  booms, and steps the camera back. A lap clicks and "+N" flies to the counter.
- **Rewards fly to their counter.** Cash flies to the cash counter, laps to Roll Power; the counter bumps when they
  land.
- **Reveals are fast and constant** (Unbox An Animal's designer: *"so that the dopamine receptors just fry"*). A plain
  pop is about 10 seconds, the rarest about 20, and from the third a tap skips it after 0.9 s.
- **The player keeps control,** except during a hatch. Nothing is shown before it has loaded; no effect hides the
  player; nothing goes see-through.
- **Glow is earned.** Only shinies, prizes and rare walk-ins glow. The world is matte.
- **Everyone near sees and hears it.** Others nearby see your egg (capped at 40 studs) with no words on it.
- **The camera shakes for four things only:** a kick, a size-up, a pop, the cannon. Settings can turn shake off;
  phones also buzz ([11](11-settings-keys-haptics.md)).
- **Losing is funny, short and public,** never costly.

**A win as one scene** (Fight for Animals, after a boss falls; its effects and sounds are made in the VFX part):

| Act | What the player sees |
|---|---|
| the knockout | the boss falls, K.O.!, the win's cash and stat (1.55 s) |
| the luck | the screen darkens; the dice land one by one, each popping its ×N, while the LUCK banner multiplies (about 5 s) |
| the poof | the beaten boss goes white and bursts away (0.5 s) |
| the egg | the rolled rarity's egg pops up where the boss lay, with its odds over it and its name under it |
| the growth | one growth for each size step of the animal inside: a shake, a swell, the size's word flies in (BIG! HUGE!! COLOSSAL!!!), the odds count up, the camera falls back; the biggest nearly fills the area |
| the hatch | three quick cracks, then it breaks open; a rare one first takes the camera into the crack |
| the animal | its name typed out, NEW! the first time, its odds and what it earns, then a mutated one turns into its look in front of you |
| the end | it hops over the player's head, the camera goes home, the HUD comes back |

A Common took 9.8 s and the rarest 19 s (it was 40, cut on the designer's word: "fast and constantly"). A fountain of
confetti runs from the egg's pop to the end, thicker for each rarity, size and mutation; the Effects setting thins it
and a phone gets 60%. The first two scenes play whole; after that a corner line says a tap skips it. The scene is one
director whose act lengths are numbers at its top, and it writes when each act began into an attribute ("luck@0.00
poof@5.16 egg@5.70 ...") so a test reads the timing instead of guessing it.

### 7. Pacing and what is measured

Design targets (each simulated 1.5 times sooner, [06](06-economy-and-numbers.md)):

| Moment | Target | Moment | Target |
|---|---|---|---|
| first stick | 3 s | first alpha caught | 8 min |
| first pop | 30 s | rebirth 2 | 10 min |
| first animal earning | 45 s | Savanna | 12 min |
| first minute done | 72 s | rebirth 3 | 22 min |
| first Rare | 1.3 min | first Legendary | 30 to 50 min |
| second wheel | 2.4 min | rebirth 4 | 58 min |
| first Epic | 3 to 5 min | first Mythic | 2.5 to 4 h |
| rebirth 1 | 4 min | rebirth 12 | 60 h |

What is always less than a minute away: a stick, a size-up, a pop, a lap. Every few minutes: a new size, a wheel, an
alpha, a gift. Every session: a zone, a rebirth, an event. Every day: quests, night balls, an update.

Targets against Unbox An Animal's real numbers: the first reward 91 to 95%, the first minute 77 to 85%, the first
rebirth pressed 66 to 85%, visits over 30 minutes 15 to 25%, back next day 5-9 to 15%.

The ten funnels: Onboarding (Roblox's one-time funnel, [08](08-tutorial-and-onboarding.md)), Rebirths, Walls, Run
(Launched, Half, Full, Home, Popped), Alphas, Prizes, Coming Back, Shop (Window Opened, Prompt Shown, Bought),
Players, Stampede. Every cash change names its source; the pen's income is summed and sent once a minute; a
SessionEnd event says where the player was and what stood between them and the next rebirth, in plain words (a comma
and a slash once blanked a field). The code lives in one module, `src/server/Game/Systems/Analytics.luau`.

**Analytics never stops the game.** Every call is in `pcall`, and a module that fails to load is swapped for one
that does nothing. A server may send 120 events a minute plus 20 for each player: funnel steps and SessionEnd go
first, the rest only while half of that room is left (Unbox An Animal). What Roblox does with them:

- A funnel step counts once per player, and a later step fills in the ones before it, so a skipped step reads as
  done: send a skip as its own event (Fight for Animals).
- A field with more than 8,000 combinations of values is lumped into "Other": keep each field to a short fixed list.
- A retired event name still counts toward the 100.
- Charts show published play only, about a day later. Don't send what Roblox already shows: sessions, daily players,
  day 1, 7 and 30 retention, Robux by product.
- The most useful SessionEnd field is what the player did in their last two minutes ("In a cutscene", "Nothing for
  2 min"). Read it in Creator Hub's Explore, through the browser pane: SessionEnd, Count, split by that field. After
  fixing a field, look a day later to see that its values arrive.
- For the economy, every change to a save is counted and each system only names why; an unnamed change shows as
  "Other", which flags a new system that forgot.

A leaderboard tie goes to whoever got there first: store `n * 1e10 + (1e10 - 1 - t)` (t the time it was reached).

**Is it addictive? Steal a Ride's audit.** Before release, a fresh reviewer (an agent that did not build the game)
fills in three tables, each line with its evidence (a simulator run, a log, a test, or the user's word):

- **The hooks:** each must exist, work and feel good. Something new every 2 to 3 minutes for the first 20; numbers
  floating all the time; wealth you can see in the world; other players' bases and prizes in view; a slow reveal
  with fake-outs; mutations tied to weather; two or three push-your-luck choices; a funny failure; a moment you want
  to film; a giant everyone can see; rebirth that makes the next run faster; a stat you grind on a machine with a
  named goal on every gate; timed server events; come-back timers; a collection; leaderboards; pity; a one-minute
  loop with 30 hours of goals; three goals always on screen.
- **Feel**, graded 1 to 5, every line 4 or more: every press has a sound and a motion; a common reward satisfies and
  a rare one gives chills; failure is funny; the phone screen reads well; the next action is plain within 3 seconds
  from anywhere.
- **Against two or three hits of the genre**, row by row: time to the first reward, loop length, greed choices,
  timed come-back hooks, the spectacle, being seen by others. A lost row is fixed, then the audit runs again until
  the reviewer says they would keep playing.

### 8. Writing the bible

Start from `../templates/BIBLE.template.md`. It begins from the game-ideas brief and says which brief heading feeds
which section; with no brief, start from the user's own words, quoted at the top. The sections, on one page:

| # | Section | What it holds |
|---|---|---|
| 1 | The game in one line | the one line, the kid's sentence, players a server, run length, hours to the end |
| 2 | Where it comes from | the hits compared, what is ours, what we keep, stay away; for a game about a real activity (fishing, mining), what the real thing is like, each finding matched to a feature in a table (the tuna fishing game's research) |
| 3 | The core loop | the diagram, each part's job, the short, middle and long goals |
| 4 | The world | the zones table, the plot, the lobby, what can be run through |
| 5 | Systems | one subsection each: the ball or tool, the stat, the walls, the reveal, luck, rarities, sizes, mutations, the pen, alphas, live moments, other players, coming back, rebirth, shops |
| 6 | The first minute | the tutorial script and the lessons ([08](08-tutorial-and-onboarding.md)) |
| 7 | Staying and coming back | the pacing table, the loss table it answers, what is measured |
| 8 | Feel | every moment's timing and reaction |
| 9 | Art | the look and the model rules ([14](14-models-block.md) to [16](16-studs-color-texture.md)) |
| 10 | Sound | the music plan and the sounds ([19](19-sound-and-music.md)) |
| 11 | Money | the Robux proposal ([09](09-monetization.md)) |
| 12 | Interface | the HUD, the windows, the buttons ([10](10-gui-and-hud.md)) |
| 13 | The user's calls | needed before reaching Roblox; always asked; decided after trying; the OPEN table |

How to write it:

- **Plain sentences, short.** Numbers are named, not typed ("the Farm's walls, from the config"), except as examples.
- **Mark who decided.** `(the user, 2026-12-12)` with their words; `(carried)` for a choice taken from an earlier
  game of the user's; everything else is the session's and goes in the OPEN table.
- **Change it in place, with the history.** "Changed (round two, build step 22b, 2026-12-12): ..." and "As built
  (build step 14): ..." keep the reason beside the rule.
- **The bible says what, the code says how.** Code comments point at bible sections ("BIBLE.md 5.4"); the bible
  never holds code.

### 9. Rounds: when the user's notes come back

The user tries the game and sends a list. Each list is a round:

1. Write their whole message into `CLAUDE.md` under "The user's decisions", dated.
2. Ask only what cannot be read from their words, two to four options each, your pick first. Record the answers the
   same way.
3. Where you had to read their words one way, write the reading in `CLAUDE.md` so they can overrule it.
4. Change the bible, then cut the round into build steps (`../templates/BUILD_STEPS.template.md`).

Roll Up Animals had three rounds: the windows, the walls, the cannon show and the egg hatch (round two); the animal in
your hands, the hotbar, the backpack and the SELL shop (round three); and the rare four with anything up to your
upgrade sticking from the first second (round four).

## References

Pictures of the loop in action are in `../references/design/` (its `README.md` says what to look at in each):
the cannon's swell and flight, a stampede, an alpha, the full ball, the pop's dice, egg, hatch and mutation, the plot
and wheel, the rebirth window and badge, the index's rare four.

The reference game's own files (for reading, never for copying ids): `BIBLE.md`, `docs/RESEARCH.md` (why the genre
works, with sources), `docs/FOR_THE_USER.md` (the Robux and badge lists), `docs/TUTORIAL.md`.

## Before calling it done

- [ ] The bible has every section, starting from the brief or the user's words, and nothing is built that it lacks.
- [ ] The phase you changed is named, and the skeleton you kept is listed.
- [ ] A "Stay away" list names the famous ancestor and what is never taken from it.
- [ ] The title alone tells a kid what to do; the first action is in 3 seconds and the first reward inside 30.
- [ ] The next goal is on screen at every moment; something is less than a minute away.
- [ ] Rebirth keeps the collection, and its gains show big before the press.
- [ ] Other players can be funny to each other, never costly; prizes are the only thing that can be taken.
- [ ] The coming-back table is filled in before the build.
- [ ] Every number is in `config/economy.json`, and the simulator prints ALL TARGETS OK against the pacing table.
- [ ] The ten funnels are named, with fixed step names.
- [ ] Every user call is dated in `CLAUDE.md`; every session choice is in the OPEN table with its reason.

## Mistakes that already happened

| What went wrong | The fix |
|---|---|
| Unbox An Animal wiped the animals at rebirth, and players left right after rebirthing | A rebirth takes the run's currency, the stat and the machine, never the collection |
| Unbox's first rebirth, designed for 4 minutes, took real players about 8.5 | Simulate every target 1.5 times sooner than wanted |
| A third of Unbox players never pressed the first rebirth (2,347 of 6,928 who could) | REBIRTH READY fills the screen once, the window opens itself once, the gains come first in big words ("YOUR ANIMALS STAY!"), and the button shows the next boost with a red dot |
| Unbox lost 31% at its fourth rebirth wall | The fast first three, then a slope the simulator checks; the wall is always on a sign |
| Unbox's beach ran out of crates | A zone never runs dry: what's caught is back in about 12 seconds |
| 7% of Unbox visits ended right after a bonk | Slapstick costs nothing; only prizes can be knocked loose |
| Roll Up Animals' first wall numbers were between 10 and 300 times too low, so the wheel didn't matter | Set walls so about a fifth of play time is on the machine, then simulate |
| A ROLL FASTER sign duplicated the stat and confused what to buy | Removed (round two): roll speed rises with Roll Power, with a FASTER! headline |
| Two gift buttons (Daily and playtime) at the top | The Daily Ball was removed (round three); one gift button, the other became BACKPACK |
| Rolling up only in order (chicks, then pigs, then sheep) felt slow at the start of every run | Round four: anything up to your upgrade sticks from the first second; the ball still starts small and grows |
| Several rare animals hatching at once glitched together | One by one: the rarest gets the dice and the full show, each other rare one hatches after it from its own egg |
| The designer saw the stampede lag (in Studio) | Round four: everything loaded before it is shown, models pooled, far ones simple; judged in a live-like test, not only in Studio ([17](17-world-and-maps.md)) |
| Unbox's analytics ran past Roblox's limit of 100 event names | Ten funnels, fixed names, never a number or a rarity in a name |
| Fight for Animals' playtime gifts started over in the middle of an evening's play, and leaving lost the minutes. The day was Roblox's UTC day, which turns over in the afternoon in America, and the minutes were saved only now and then | The day is the player's own (the screen sends its clock's offset); every save write holds the minutes played to the second; a clock set forward brings tomorrow's gifts once, never a day's twice. Test a leave with a real stop and Play |
| Fight for Animals' mutated animals stood still for eight seconds at the end of the win scene | The scene waited on a flag that only stopping the transform set; a scene waits on its own clock (a second and a half of the transform), never on a flag another module may never set |
