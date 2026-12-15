# The blueprint: a pipeline for Roblox game ideas

How the studio finds its next game. It's the process that found Roll Up Animals, made bigger and sharper. One run
goes from "what should we make next?" to **3 finalists with 1 picked**. Each idea has to be clever enough that
people ask "wow, how did you think of that", and still run the loops that make Roblox games addictive and bring
players back.

## How to start it

In Claude Code, in any folder, ask something like *"find me a new Roblox game idea"* or *"what's growing on Roblox
right now, and what should we make?"*. The folder's root skill sends that request here. If this part is also linked
on its own, `/game-ideas` starts it directly. To link it, run this once with the real path of your copy:

```bash
ln -s "/path/to/Nav Roblox Skill/game-ideas" ~/.claude/skills/game-ideas
```

Either way the session reads `SKILL.md` and follows it. It asks a few short questions first, then runs on its own.
Each run is saved in this folder's `runs/`, whatever project the session was started in.

## The pipeline

```
  0 BEFORE        read the rules, the lessons, the run log; ask a few questions
        |
  1 SCAN          all of Roblox, fresh: charts, trackers, growth reports, YouTube and TikTok
        |         -> the wave map: what is viral, what is growing, and each wave's stage
  2 TEAR DOWN     6 to 10 hits, breakouts and flops, with real numbers
        |         -> "the machine" each wave runs, and why the copies failed
  3 PICK SPACE    a growing wave full of copies, where players want something new
        |         -> "the gap": what every game in it has in common
  4 GO WIDE       40+ raw ideas through 8+ originality lenses (three ideators who can't see each other's lists)
        |
  5 NARROW        kill switches, quick scores -> 8 idea cards
        |
  6 IS IT TAKEN?  search Roblox and beyond for each; twist or kill; write the stay-away list
        |
  7 BREAK THEM    critic panel: a veteran who has seen everything, a 12-year-old, a YouTuber, a copy studio,
        |         a retention designer, Roblox's algorithm
        |         -> fix, score again; only ideas scoring 4+ on Wow and Not a copy can be finalists; keep 3, pick 1
  8 PITCH         3 finalists, 1 picked, with the evidence and the calls left to you
        |
  9 AFTER         you pick -> a one-page brief (the hand-off to the bible and the build); the run log,
                  this month's snapshot and the lessons are updated so the next run starts smarter
```

| Step | What it produces | Where it goes |
|---|---|---|
| 1 to 3 | Sources, the wave map, game records, teardowns, the space and its gap | `runs/<date>-<slug>/research.md` |
| 4 to 7 | The wide list, the 8 idea cards, the critics' notes, the top 3 | `runs/<date>-<slug>/ideas.md` |
| 8 | The pitch | `runs/<date>-<slug>/pitch.md` |
| 9 | The brief, after you pick | `runs/<date>-<slug>/brief.md` |

## The rules every run follows

1. **Go through all of Roblox's recent information, fresh, every run.** Never pitch from memory: the top charts
   turn over in weeks.
2. **Find what is viral and growing, and a good space to get into.** Growth beats size. The best space is growing,
   and full of copies that haven't given players anything new.
3. **Clever and unique, never a copy and paste. This is the biggest part.** The target is "wow, how did you think
   of that". A copy fails the copy test and is dropped, and nothing reaches the final 3 without a 4 or more on
   Wow and on Not a copy, checked by an outside critic. Roblox's own ranking also pushes copies down.
4. **Keep the loops that make Roblox fun:** train and upgrade to get better, do it again, make more and more money.
   The new part is how a phase *feels*. The skeleton stays.
5. **Addicting:** a reward every second, every minute, every session and every day.
6. **They come back over and over.** The reason to return tomorrow is built into the idea. Roblox now ranks games
   on 28 days of return.
7. **Judged by a 12-year-old** who wants to play their favourite game for hours on hours.
8. **Ideas only.** Never cut an idea for being hard to build.
9. **Original work.** Mechanics are free. Names, characters, looks, stories and music are not.
10. **Inside Roblox's rules.** No real gambling: paid random items show their odds. No title or thumbnail that
    misleads.

## The folder

```
game-ideas/
├── SKILL.md                 the step-by-step a session follows
├── BLUEPRINT.md             this page
├── references/
│   ├── research-playbook.md   where to look, what to record, how to tell a good space
│   ├── viral-loops.md         the skeleton, the dopamine map, coming back, spreading, Roblox's algorithm
│   ├── originality-lenses.md  14 ways to find a "wow" idea, and the copy test
│   └── scorecard.md           kill switches, the 13-line score, the critic panel, the pick
├── templates/               research.md, ideas.md, pitch.md, brief.md
├── notes/
│   ├── the-rules.md                     the owner's words, and what they mean for a run
│   ├── how-roll-up-animals-was-found.md the first run, step by step, and what's better now
│   ├── lessons-from-our-games.md        what our games and their players taught
│   └── roblox-snapshot-2026-12.md       the market this month (a new one each month)
└── runs/                    one folder per run, and the run log (README.md)
```

What happens after the pick: the brief goes to the game-building part of this folder (see the folder's root), which
turns it into a bible and a build.
