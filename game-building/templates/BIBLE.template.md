# <Game Name>: the bible

<!--
How to fill this in (delete this comment when done):
- This file says WHAT the game is. It is the single source of truth: a system that is not here is not built until it is.
  How to write it: manual/07-game-design.md, section 8.
- Start from the game-ideas brief (the game-ideas part's runs/<run>/brief.md, made from its templates/brief.md).
  Its headings feed these sections:
    Working title ............................ the title above, and 13.3 (the public name is the user's call)
    One line ................................. 1
    What a 12-year-old tells a friend ........ 1
    The core loop (diagram and times) ........ 3, and the times (run, session, last rebirth) in 1
    What is ours (the wow) ................... 2.2
    What we keep from the hits (the skeleton), bullet by bullet:
      The core loop's parts .................. 3's table (how you get better, what you do, the reward and its
                                               gamble, where it banks and earns, what you upgrade), and 2.3
      Pieces kept from the space's machine ... 2.3 lists them; each one kept becomes its system:
                                               the stat and its machine 5.2; the wall on a sign 5.3; zones or
                                               areas that reprice 4.1; the reveal (odds shown) 5.4 and 5.5; the pen
                                               or base that earns 5.8; the second thing to buy (luck) 5.13; the
                                               clocks 5.9; the index 7.2; rebirth 5.12; offline earnings 7.2;
                                               Saturday updates 7.2. A piece the brief left empty (an idea from
                                               another genre may not have it) has no section: delete it
      Dropped on purpose, and what replaces it 2.3, and the replacing system gets its own section in 5
    The dopamine map ......................... 7.1 (pacing: every second, minute, session, day and week), 8 (feel),
                                               and its "Other people" column to 5.11
    What brings them back .................... 7.2
    The viral hooks .......................... 2.5 (and later the store art)
    Stay away (originality limits) ........... 2.4
    The user's calls (answered) .............. 13.1, and CLAUDE.md "The user's decisions", word for word with dates
    Open questions for the bible ............. ask the ones that change what gets built; decide the rest and put
                                               them in 13.4 (OPEN) with the reason
- No brief? Start from the user's own words: quote their whole message at the top of section 2, dated, and work
  every section from it. Ask only what changes what gets built (two to four options each, your pick first).
- Who decided: mark the user's calls "(the user, YYYY-MM-DD)" with their words; "(carried)" for a rule carried from
  an earlier game of theirs; everything else is the session's and is listed in 13.4.
- Numbers: name them here ("the Farm's walls"); their values live only in config/economy.json. Example numbers are
  fine while drafting; move them to the config before building.
- Changes: edit in place and keep the reason beside the rule: "Changed (round two, build step 22b, YYYY-MM-DD): ...",
  "As built (build step 14): ...". List every change in PROGRESS.md.
-->

Version 1, <YYYY-MM-DD>. Working title: **<Game Name>** (the public name is the user's call, section 13).
This file says what the game is. `CLAUDE.md` says how to work on it; `PROGRESS.md` says where the build stands;
`config/economy.json` holds every number.

## 1. The game in one line

<The one bold line: what you do, what grows, what you get, why it lasts.>

**<One line.>**

- **What a 12-year-old tells a friend:** "<one breath>"
- **Players a server:** <N> (<why: plots, how much everyone sees of each other>)
- **One run:** <N> seconds. **A session:** <N> minutes. **To the last rebirth:** <N> hours.
- **The title is the tutorial:** <how the name alone says what to do>

## 2. Where it comes from, and what is ours

### 2.1 The hits compared

<A table of the genre's hits: each one's "get" phase, its stat and machine, its reveal, what made it last or die.
Name the phase every one of them does the same.>

| Game | The "get" | The stat and machine | The reveal | Why it lasted or didn't |
|---|---|---|---|---|
| | | | | |
| **<Game Name>** | | | | |

### 2.2 What is ours (the wow)

<The one phase you change, and the few things nobody else has. Numbered, one or two sentences each.>

1.
2.
3.

### 2.3 What we keep from the hits (the skeleton)

<From the brief's skeleton, bullet by bullet. Keep only the pieces that apply to this game; each one kept points to
its section.>

- **The core loop's parts:** how you get better / what you do / the reward and its gamble / where it banks and
  earns / what you upgrade (section 3)
- **Pieces kept from the space's machine:**
  - the stat and its machine (5.2):
  - the wall on a sign (5.3):
  - zones or areas that reprice (4.1):
  - the reveal, odds shown (5.4, 5.5):
  - the pen or base that earns (5.8):
  - the second thing to buy, luck (5.13):
  - the clocks (5.9):
  - the index (7.2):
  - rebirth, what resets and what's kept (5.12):
  - offline earnings (7.2):
  - Saturday updates (7.2):
- **Dropped on purpose, and what replaces it:**
- **Always kept, whatever the genre:** the title is the tutorial; the first reward inside 30 seconds; something
  always less than a minute away.

### 2.4 Stay away (originality limits)

<The famous ancestor of the mechanic, and what is never taken from it: look, names, story, words, music,
characters. Also: nothing from any film, show, game or brand; no Italian brainrot; no gambling.>

### 2.5 The hooks

<The 5-second clip, the thumbnail, the video title, what friends do together.>

## 3. The core loop

<The diagram, then a table of each part: what happens, how long, its job. Then the short goal (every minute), the
middle goal (always on screen) and the long goal (days).>

```
 <base: the machine, the pen, the launch>
   -> <the attempt: N seconds, what grows>
   -> <the way home>
   -> <the reveal: rolled and saved before it shows>
   -> <place it, it earns>
   -> <train, upgrade>
   -> <again, bigger>
```

| Part | What happens | How long | Its job |
|---|---|---|---|
| | | | |

- **Short goal (every minute):**
- **Middle goal (always on screen):**
- **Long goal (days):**
- **The player never stands still waiting:** <where the game plays itself, and that it is the only place>

## 4. The world

### 4.1 Zones

<Each zone: its name, its theme, its wall, its animals or things, its giant. How the player gets there and back.
Which zones are COMING SOON.>

| # | Zone | Theme | Wall (from the config) | Herd | Giant | Rare ones |
|---|---|---|---|---|---|---|
| 1 | | | free | | | |

### 4.2 The base (plot)

<What stands on each player's plot, where, and what each thing does. How many plots.>

### 4.3 The lobby

<The shops, the boards, the SELL place, the spawn. What can be run through and what can't.>

### 4.4 Rules of the world

<Everything can be run through except the ground, the edge walls, machines, shops and boards. Nothing goes
see-through. Nothing is shown before it has loaded. No zone is shut.>

## 5. Systems

<One subsection per system. Each says what it is, how the player meets it, what the server decides, what is saved,
and where its numbers are in the config. Keep the list below, drop what the game doesn't have, add what it does.>

<A system the brief did not keep has no section: delete it rather than leave it empty.>

### 5.1 The attempt (<the ball, the throw, the run>)

<Controls on every device, what reacts to each input, how it grows or scores, how it ends.>

### 5.2 The stat and its machine

<The one stat, the machine, the upgrades of the machine, what the stat changes (show it: "FASTER! SPEED 27").>

### 5.3 Walls

<Every wall, how it is shown (sign, HUD line "NEXT SIZE: ..."), how much play time is on the machine (about a
fifth).>

### 5.4 The reveal

<The show step by step, its timings, what is skippable and when, what others see. Rolled and saved before it plays.>

### 5.5 Luck and "1 IN N"

<Luck as tries, the dice, every multiplier and the cap, the pity, the "1 IN N" (only when N is 2 or more).>

### 5.6 Rarities and the roster

<The rarity ladder with earnings and sizes, which tiers the herd has and which are kept scarce, the roster per zone,
the originality rules for creatures.>

### 5.7 Sizes and mutations

<Each size and mutation with its pay and chance; mutations are their own models; shinies; weather.>

### 5.8 The pen (or base that earns)

<Slots, upgrades, placing, swapping, the backpack, selling, what earns and what doesn't.>

### 5.9 Live moments

<Every clock: the giant, visitors, rare walk-ins, weather, the big event. How each warns, how it pays.>

### 5.10 Prizes

<What glows, who can take it from whom, when it is safe.>

### 5.11 Other players

<What players do to each other: the funny parts, what can never be lost, safe places, teaming up. The server
decides every touch.>

### 5.12 Rebirth

<How many, when (the fast first three), what it takes, what it keeps (never the collection), what it gives, how
REBIRTH READY is shown, where it can be pressed.>

### 5.13 Shops and the second thing to buy

<Every cash purchase: the machine's upgrades, the luck item, slots. Prices from the simulator, never typed.>

## 6. The first minute

<The tutorial script as a table (step and funnel name, when, the line on each device, what points), the loop's
firsts, and the first-time lessons. Every lesson points. manual/08-tutorial-and-onboarding.md.>

| Step (funnel name) | When | The line (touch / mouse / pad) | What points |
|---|---|---|---|
| 1 | 0 s | | |

## 7. Staying and coming back

### 7.1 Pacing

<The targets table (first action, first reward, first minute, first rebirth ... last rebirth), each simulated 1.5
times sooner. What is always less than a minute away, every few minutes, every session, every day.>

| Moment | Target | Moment | Target |
|---|---|---|---|
| first action | 3 s | | |

### 7.2 What brings them back

<Work while away, the welcome back, playtime gifts, quests, the index's rewards, leaderboards, status (OG tag,
badges), asks (favourite, like: never rewarded), community reward, notifications, live events, updates.>

### 7.3 What we measure

<The ten funnels at most, with their fixed step names; the economy's sources; SessionEnd. No number or rarity in a
name; the owner's accounts and Studio send nothing.>

## 8. Feel

<Every moment's reaction and timing: the first action, a level-up, the reveal, a hit, the machine, speed. What shakes
the camera (few things). Haptics. Rules: the player keeps control, glow only for earned things, nothing hides the
player. The effects and clips themselves: vfx-sfx-animation/SKILL.md.>

| Moment | What reacts | Timing |
|---|---|---|
| | | |

## 9. Art direction and model rules

<The look (or the user's reference and what was measured from it), the palette, the stud strength, the creature
standard (block or Meshy, eyes, sizes, never stretched), mutations as models. manual/14 to 16.>

## 10. Sound

<The music plan (where each track plays, where there is silence), the interface sounds, the game sounds, levels.
manual/19-sound-and-music.md.>

## 11. Money (a proposal until the user says yes)

<Every pass and product with its price, what it gives, why that price, and where its offer sits. The rules: nothing
beats another player, a window only from a priced button, odds shown, hidden where restricted.
manual/09-monetization.md.>

| Pass or product | Robux | What it gives | Why this price | Where it is offered |
|---|---|---|---|---|
| | | | | |

## 12. Interface

<The HUD (what is where on a phone and a computer), every window, the buttons, the counters, the font. From the kit.
manual/10-gui-and-hud.md.>

## 13. The user's calls

### 13.1 Decided by the user

<Each call with its date and their words, the same as CLAUDE.md.>

- <YYYY-MM-DD>: *"<their words>"*: <what it means for the build>

### 13.2 Needed before the game reaches Roblox

<The experience and its owner, the Open Cloud key's access, anything only they can do in the Creator Dashboard.>

### 13.3 Always asked first

A publish; a Robux product or price; the public name; thumbnails or the icon going live; anything public in words;
a licensed music track; who can play; spending real money.

### 13.4 OPEN: the session's choices, each can be overruled

| Choice | What was chosen | Why, and what the other choice was |
|---|---|---|
| | | |
