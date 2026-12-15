# Progress log

Newest first. Every finished step gets an entry: what was asked, what changed, what was tested, what was not, what
the user should try, what is left for the user, what is next, and whether anything was saved or published.

<!--
How to write an entry (delete this comment when the first entry is in; the form stays the same for every entry):

- A new entry goes at the TOP, under the line below, above every older one.
- The heading says the date, the step, and the four facts a reader needs at a glance:
  ## <YYYY-MM-DD>: build step <N>, <what it built> (<saved as version N | not saved>; <nothing published | published,
  with the user's yes of YYYY-MM-DD>; <nothing created | what was created on Roblox>; <credits spent, or "no credits">)
- Be honest about what was NOT tested. A later session trusts this file. "Should work" is not "tested".
- Name every picture taken (docs/shots/<step>/...) and say it was looked at.
- Credits: write the plan BEFORE the batch (count and cost), then what was really spent, per service.
- Ids may be named here (this is the game's own log), but never a key or token.
- The main session adds one line under the entry when it has checked the step:
  **Checked by the main session, <YYYY-MM-DD>:** <what it looked at: lint, ALL TARGETS OK, scripts matched, the play,
  the pictures, the console>. <Sent back for X, then passed.>
- A design change goes in BIBLE.md with its reason AND is listed under "Changed" here, so the user can see it.
-->

---

## <YYYY-MM-DD>: build step <N>, <what it built> (<saved as version N>; nothing published; nothing created; <credits>)

**Asked** (`BUILD_STEPS.md` <N>; <the user's words if the step came from their message, dated>): <the step's goal in
one or two sentences, and any reading of the user's words>.

**Credits planned before any is spent:** <service: count x cost = total, and why each is needed; or "none">.

**Credits spent:** <service: count, cost; any failed call and that it was NOT sent again; or "none">.

**Changed:**
- **<Thing>** (`<file or module>`, new / changed): <what it does now, in the player's words where possible>.
- **Papers:** <which sections of BIBLE.md, docs/ and CLAUDE.md were changed, and why>.

**Tested** (<how: Studio playtests, the in-memory save, a stand-in store; pictures in `docs/shots/<step>/`, each
looked at>):
- **<The step's main feature>:** <what was done, what was seen, with the picture's name>.
- **Phone and computer:** <the pictures at 844 x 390 and 1920 x 1080 of anything new on screen>.
- **Checks:** `tools/lint.sh` clean; `ALL TARGETS OK`; the console clean of anything of ours (<the known lines that are
  not ours>); the scripts matched in Studio by checksum.

**NOT tested:** <real phone, tablet or pad; two players; the five sizes; a live save; whatever else was not tried>.

**Worth knowing:** <anything a later session or the user should know: a choice made, a number measured, a thing
noticed that belongs to another step>.

**What the user should try:** <one short paragraph: what to do in the game to see this step, from a new save if it
matters>.

**Left for the user:** <anything only they can do or decide, or "nothing">.

**Next:** <the next step, or the main session's check>.

**Saved / published:** <saved as place version N (`save_place`: Saved, checked) | not saved>. <Nothing published.>

**Checked by the main session, <YYYY-MM-DD>:** <what was looked at>.

---

<!--
A real entry's shape, from Roll Up Animals (shortened):

## 2026-12-13: build step 23d, round three's lessons and the first minute's funnel (synced and saved as version 170;
nothing published; nothing created; no credits)

**Asked:** round three's four lessons (hold, backpack, pen full, sell), each pointing, worded per device.
**Credits:** none.
**Changed:**
- Four lessons (`src/client/Game/HoldLessons.luau`, new), each saved as taught once shown 2 s, or without showing
  when the player does it first another way.
- The funnel's In Hands (`src/server/Game/Systems/TutorialHands.luau`, new): 15 steps now.
- Two fixes from the play-through: walking past the SELL shop with an empty backpack had saved the sell lesson as
  learned (now only with one to sell); the sell lesson had taken the full pen's moment (the swap comes first).
- Shorter lines: at 749 points across, a long line was half hidden by its own pointer. Now about 22 letters at most.
**Tested:** the first minute on a fresh save at 1920 x 1080 and 749 x 388, every step reached; every lesson shown and
pictured at both sizes; a rejoin from a stand-in store: all four stayed taught. Lint clean, ALL TARGETS OK, console
clean.
**NOT tested:** a real phone, tablet or pad (the pad words were read, never pressed); two players; a live save.
**Worth knowing:** the first minute takes about 61 to 65 s for a person; the hatch and the cannon's show take the time.
**What the user should try:** on a new save, collect a second animal and watch the hand point at its square ...
**Next:** the main session's check.
**Saved / published:** saved as place version 170. Nothing published.
**Checked by the main session, 2026-12-13.**
-->
