---
name: game-ideas
description: Finds the next original Roblox game idea with a real chance to go viral. It researches what is growing on all of Roblox right now, tears down the hits and the flops, maps the loops that make them addictive and bring players back, invents ideas clever enough to make people ask "how did you think of that", tests them against kids, YouTubers, clone studios and Roblox's own algorithm, and hands back 3 finalists with 1 picked. Use it whenever someone wants a new Roblox game idea or concept, asks what game to make next, what is trending, viral or growing on Roblox, which genre or space is good to get into, or wants a Roblox game pitched or brainstormed, even if they never say "pipeline" or "skill".
---

# Game ideas: the pipeline

This is how the studio that made this folder (called **the owner** below) found Roll Up Animals
(`notes/how-roll-up-animals-was-found.md`), written down so anyone can run it again and do better. **The user** is
whoever is running it now: often the owner, sometimes a friend with a copy of this folder.

**Paths.** Every path in this skill is relative to this skill's own folder (the one holding this SKILL.md),
whichever project the session was started in. Runs are saved in this folder's `runs/`, never in the open project.

One run takes a session from "what should we make next?" to a pitch with **3 finalists and 1 picked**, each
backed by fresh evidence from Roblox. It makes words only: no models, pictures or sounds. Expect one to three
hours, usually 60 to 150 searches and page reads (a guide, not a cap), and a handful of subagents if you have
them. Take the time: it's cheap next to building the wrong game.

`BLUEPRINT.md` is the one-page picture of the pipeline for people. This file is the step-by-step for the session
running it.

## The rules

These come from the owner's own words (`notes/the-rules.md` quotes them whole). Each one has a reason: keep the
reason in mind and the rule follows.

1. **Go through all of Roblox's recent information, fresh, every run.** The charts turn over in weeks: 30 of the
   99 games on Roblox's Top Playing Now chart in mid-November 2026 did not exist before October. Your training data
   is out of date for this job, and so is any snapshot in `notes/`. Every number in a pitch carries its date and
   source.
2. **Find what is viral *and growing*, and a good space to get into.** Size tells you what was a hit. Growth tells
   you where players are heading. A good space is one that is growing and where the games so far are copies of each
   other, so nobody has given those players anything new.
3. **Clever and unique, never copy and paste. This is the biggest part.** The target reaction is "wow, how did you
   think of that". Copies flop (Roll a Dough for Animals, a verb swap of a hit, peaked at 678 players). Roblox's own
   Home ranking also gives less exposure to games that closely copy existing ones (Creator Docs, read 2026-12-14).
   No idea becomes a finalist without scoring 4 or more on both Wow and Not a copy, judged by an outside critic as
   well as by you.
4. **Keep the loops that make Roblox games fun.** In the owner's words: *"doing something training and upgrading
   to get better and then doing it again and making more and more money."* That loop is required. Be new in how a
   phase of it *feels*. Which other proven pieces to keep depends on the space (`references/viral-loops.md`).
5. **Addicting, with a reward on every timescale.** Something good every few seconds, every minute, every session
   and every day (`references/viral-loops.md`, the dopamine map).
6. **They come back over and over.** The reason to come back tomorrow is part of the idea, not added later. Since
   June 2026 Roblox ranks games on a 28-day window of play days and retention, and the owner's first live game lost
   most of its players before day two.
7. **Judge as a 12-year-old** who wants to play their favourite brain-numbing Roblox game for hours on hours.
8. **Ideas only.** Never cut or rank an idea by how hard it would be to build. That is a separate question (the
   owner, 2026-12-14).
9. **Original work.** Mechanics are free to use. Another game's name, characters, look, story or music are not.
   Neither are meme characters someone else made (Italian brainrot included). When an idea has a famous ancestor
   outside Roblox, write down what to stay away from.
10. **Inside Roblox's rules.** No real gambling: dice are a show over a roll the server already made, and paid
    random items show their odds. No thumbnail or title that misleads (Roblox also ranks those down).

## Before you start

1. Read `notes/the-rules.md`, `notes/lessons-from-our-games.md` and `runs/README.md`. The run log says what has
   been pitched before and what happened to it. Don't pitch the same idea twice. Build on what worked. The notes are
   the owner's evidence, mostly from simulator games: use them as evidence, and weigh them less in other genres. If
   the user isn't the owner, the user's own wishes come first.
2. Ask the user only what would change the search, in one short round, and take the defaults for anything
   unanswered. Most users like to be asked before a long job starts (the owner always does). Good questions:
   - Is there a theme you want, or one to stay away from?
   - Is there a game you want to beat, or a genre you're tired of?
   - Is there anything already ruled out?
   If the request already answers these, don't ask.
3. Make the run's folder, `runs/YYYY-MM-DD-scan/`, and copy in three templates: `templates/research.md`,
   `templates/ideas.md` and `templates/pitch.md`. Fill the copies, never the templates. A run that stops halfway
   still leaves its research behind for the next one.

## Step 1: Scan all of Roblox

Read `references/research-playbook.md` first: it lists the sources, what to record for each game, and how to read
the numbers.

- Cover all four kinds of source: Roblox's own charts, the trackers, the monthly growth reports, and video and
  social (what kids watch and clip this week). Look at the last 90 days, most closely the last 30.
- Some sources need a browser (the playbook says which). Use a browser tool if you have one. If you don't, use
  the fallbacks the playbook lists. Write down in `research.md` any source you couldn't reach. Never skip one
  silently.
- Record every game that is big, rising fast, or new and breaking in, using the game record in the playbook.
- Group the games into **waves**: families that share one template, like "Steal a ___", "___ for Animals",
  "Grow a ___", incrementals and evolutions, or cozy jobs with a twist. Give each wave its stage: rising, peak,
  crowded or fading.
- Note any breakout that belongs to no wave. These are often the most useful finds.

Writes: `research.md` sections 1 and 2 (sources used, the wave map, the game records).

## Step 2: Tear down the hits and the flops

Pick 6 to 10 games: the top 2 or 3 of the most promising waves, 2 breakouts from outside any wave, and 2 or 3
clones that flopped. For each, read guides, wikis, update logs and gameplay videos, and fill a teardown sheet for
it in the run's `research.md`. Get the real numbers: the stat, the machine, the gates, the odds, the slots, the
clocks, the prices.

If you have subagents, send one web-fetch agent per game with the sheet's questions, all in parallel, and ask for
one combined breakdown per game rather than a summary of each page.

Then write two things for each wave:

- **its machine:** the skeleton every hit in that wave shares. Each wave has its own: don't force a steal game or
  a cozy job into the simulator's shape;
- **what failed, and why:** usually a verb or noun swap, a spike with no weekly update, or a thumbnail that
  promised more than the game gave.

Writes: `research.md` sections 3 and 4.

## Step 3: Pick the space

Score each wave with the good-space test in the playbook: how fast it is growing, how much players want more of
it, how little is new in it, and how well it fits the lessons. Choose one or two spaces, plus one wildcard from the
breakouts.

Then write **the gap** for each space: the things that are true of *every* game in it. For Roll Up Animals the
gap was *"the get is one shot, for one animal, standing still."* Each of those shared assumptions is a door to an
original idea.

Finish with **the digest**: one page with the chosen spaces, their gaps, each wave's machine, what failed, and the
key numbers. Ideators and critics get the digest instead of the whole research file, so it has to stand on its
own.

Writes: `research.md` sections 5 and 6.

## Step 4: Go wide, 40 ideas or more

Read `references/originality-lenses.md`. Run at least 8 of its lenses with 5 or more ideas each. Write fast and
judge later: a raw list with no bad ideas thrown out is the point of this step. Give each idea one line: its
premise, the loop phase it changes, what a 12-year-old would tell a friend, and a working title.

If you have subagents, run three ideators in parallel. Give each the digest and a different set of lenses, and
don't show them each other's ideas, so they don't all land on the same one. Then merge the lists and look for
half-ideas that join into one good one.

Writes: `ideas.md` section 1.

## Step 5: Narrow to 8, then dig in

Read `references/scorecard.md`. Run the kill switches over the list. Quick-score the rest on the scorecard's four
heaviest lines only (Wow, Not a copy, Spreads, Brings them back). Keep the best 8, and the next 4 as reserves.

For each of the 8, write an idea card in the run's `ideas.md`: its loop, what is ours, the 5-second clip, the
first minute, the reason to come back tomorrow, and the skeleton it keeps. Then score each one in full, in the
scores section, not on the card, so the critics never see a score.

Writes: `ideas.md` sections 2 to 4.

## Step 6: Is it taken?

For each of the 8, search for it on Roblox: its mechanic, its likely titles, the trackers, and YouTube. Write down
the nearest existing games with their numbers. If the idea is already on Roblox and doing well, twist it until it
feels different in the hands, or kill it and bring in a reserve. If the mechanic is famous outside Roblox, that's
fine: write down what to stay away from (look, names, story, music). A tiny game nobody has written about can never
be ruled out, so say so.

Writes: the "Is it taken?" line on each card.

## Step 7: Try to break them

Give the 8 cards and the digest, without your scores and without saying which you like, to the critic panel in
`references/scorecard.md`: the veteran, the 12-year-old, the YouTuber, the copy studio, the retention designer
and the algorithm. Use independent subagents if you have them. Each critic names the single biggest weakness of
each idea. The veteran also says whether they've seen it before, and names the nearest game.

Fix what can be fixed and score again, now taking the veteran's view into account on Wow and Not a copy. Keep the
top 3 that pass the finalist bar (4 or more on both Wow and Not a copy). If fewer than 3 pass, go back to the
reserves or the wide list. Never lower the bar. Pick 1, and write in one sentence each why it beats the other two.

Writes: `ideas.md` section 5.

## Step 8: Pitch

Fill the run's `pitch.md`. Rename the folder after the pick (`runs/YYYY-MM-DD-<pick-slug>/`). Show the user the
pitch in chat: the pick in full, the two runner-ups, and the calls left to them. End by asking which one to go
with, or whether to look for more ideas. Sources go at the bottom with their dates.

## Step 9: After the user picks

1. Write `brief.md` in the run folder from `templates/brief.md`. It is one page, and it is the hand-off: a bible
   and a build start from it (the root of this folder points to the game-building part).
2. Add the run to the log in `runs/README.md`: date, folder, pick, runner-ups, and the user's decision.
3. Save what this run learned for the next one:
   - write a dated snapshot of the market in `notes/` (a new `roblox-snapshot-YYYY-MM.md` each month);
   - fix the source list in the playbook if a site broke or a new one helped;
   - add to `notes/lessons-from-our-games.md` anything the user overruled or loved, under the user's name if they
     aren't the owner.
4. Later, when a picked game goes live, add how it did to the run log. Over time that log shows which scores
   predicted a hit.

## How this beats the first run

The Roll Up Animals run worked but had blind spots (its case study lists them). This pipeline closes each one:

- it scans all of Roblox, not one genre;
- it measures growth, not only size;
- it goes wide with 40 or more ideas before choosing;
- independent critics judge the cards, and a veteran checks the originality;
- every idea faces the clip, the thumbnail and Roblox's algorithm;
- a log, a monthly snapshot and the lessons make each run start smarter.

If you find a better way to do a step, write it into this file and say so in the run's pitch.
