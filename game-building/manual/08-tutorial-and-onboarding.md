# 8. Tutorial and onboarding: the first minute and the first-time lessons

How a new player learns the whole loop in about a minute without reading anything: one short line at the top,
gold chevrons on the ground, a bobbing arrow over the thing, an arrow at the screen's edge when it is behind them, and
a hand on the button to press. Then, for the rest of the game, a short pointed lesson the first time each new thing
matters. Read this when you design the first minute (write it into the bible's section 6 before building), when you
build it (it is its own build step, after the loop, the world and the interface exist), and whenever a new feature
needs a first-time lesson. The words and buttons come from the kit ([10](10-gui-and-hud.md)); the sound of a new
line comes from [19](19-sound-and-music.md).

## Rules (always)

1. **There is a tutorial, and it is the game's own first minute.** No cutscene, no window, no "skip tutorial": the
   player starts doing the loop, and the game points at each next thing. (The reference game's designer: *"make sure
   there is one so that the tutorial and onboarding is perfect and uses arrows and guidance so that players know
   exactly what do to and how to do it."*)
2. **Every lesson points, for the whole game.** First-time lessons for later features point too (the designer, asked
   about alphas, visitors and gifts: *"Arrows for those too"*).
3. **Nothing can go wrong in the first minute.** Start the player where the first action can't fail, among the
   easiest things; no alpha, no bully that hurts, no other player's touch, nothing that costs anything. A new player's
   first 5 minutes stay gentle.
4. **One line at a time, at the very top, six words at most** (about 22 letters, so it clears the top buttons on the
   narrowest phone). Worded for the device in hand: TAP on a phone, CLICK or PRESS SPACE on a computer, PRESS A on a
   pad. A pad picked up midway changes the words, not the step.
5. **One thing points at a time,** and nothing else at the top competes: clocks, weather lines and headlines step
   aside while a line shows. Lessons wait while a window is open, a reveal plays, or a full-screen badge shows.
6. **Nobody stands for more than 3 seconds wondering what to do.**
7. **Never block, never trap.** The player keeps control. Out of order is fine: a step done another way is simply
   marked done. A first that is done before its lesson is never shown ("nobody is told what they already know").
8. **Never point into danger.** A lesson about something the player can't survive yet (an alpha too big) puts the
   arrow over it with no chevrons, and its words say keep away.
9. **Saved where it is.** The save holds the tutorial's step and the set of lessons taught. Only the server moves the
   step forward, checks the save backs it (a pop before "Popped"), and never moves it back. A rejoin resumes; a
   returning player from before the tutorial existed is migrated to done and sees none of it.
10. **A lesson counts as taught only when the player could act on it** and has seen it 2 seconds, or did the thing.
11. **Every step of the first minute and of the loop's firsts is a step of Roblox's onboarding funnel,** with a fixed
    name and no number in it. Lessons are not in the funnel.
12. **Never a beam, never a ring on the ground, never a red warning circle, nothing see-through.** Chevrons rise out of
    the ground and sink back into it.
13. **Timed against targets:** the first action in 3 seconds, the first reward inside 30, the first minute done in
    under 72 seconds.

## The look (default, a reference overrides it)

| Element | Roll Up Animals' default |
|---|---|
| The line | at the very top, centred, Montserrat Black, gold (the kit's Sun family) with a thick black outline; red for a keep-away lesson; a soft pop in and a sound (`tut_step`) |
| Chevrons | 14 gold block chevrons (a kit piece, studded), 4.6 studs apart, born 1.4 studs ahead of the feet, ending 2.8 short of the thing, flowing toward it at 10 studs a second, 2 times wider than the player so they show past the legs, tilted 13 degrees toward the eye, sunk 0.7 studs into the ground at both ends, redrawn every frame |
| The arrow | a fat gold block arrow (a kit piece) bobbing and slowly turning 3 studs over the thing, bigger the further away it is |
| The edge arrow | a big gold ">" with a dark outline at the left or right edge of the screen, below the side buttons and above the thumbstick, when the thing is behind the camera or off a side |
| The pointer | a hand picture (Codex's) with its tip on the button to press, sized to the button, a ring spreading from it; on a pad the button is also selected so A presses it |
| Pace | lessons at least 6 seconds apart; each shows 3 to 15 seconds |
| The end | a short sting (`tut_done`) and ROLL UP EVERYTHING! for 4 seconds |

Pictures: `../references/design/tutorial-first-line-chevrons-desktop.jpg`,
`../references/design/carry-and-edge-arrow-phone.jpg`, `../references/design/tutorial-rebirth-hand-phone.jpg`,
`../references/design/lesson-pen-full-swap-desktop.jpg`, `../references/design/plot-earns-forever-desktop.jpg`.

## How to make it

### 1. Write the first minute as a table first

Before any code, write the script into the bible's section 6 and a `docs/TUTORIAL.md`: one row per step, with when it
starts, the line on each device, what the arrow is on, what the player does, and the funnel step's name. Then walk it
in your head at 3 seconds a step and cut anything that needs reading. Seed the start so it can't fail: Roll Up
Animals drops a first-time player on the ball in the Sunny Farm, in a flock of twelve chicks 6 to 13 studs away that
stay calm for 14 seconds, so any push of the stick catches one. Make the first reveal good on purpose: the first
keeper is always Big.

### 2. Roll Up Animals' first minute (worked example)

| Step (funnel name) | About | The line | What points |
|---|---|---|---|
| 1 Rolling | 0 s, on the ball | ROLL INTO THE CHICKS! | chevrons and arrow to the nearest chick |
| 2 First Stick | 3 s | (same) | the next chick |
| (bumped) | when a bigger animal bumps the ball | TOO BIG... FOR NOW! (2.5 s) | nothing |
| 3 Size Up | 10 s, size 2 | SIZE UP! ROLL UP THE PIGLETS! | the nearest piglet |
| 4 Ball Full | 25 s | BALL FULL! ROLL INTO A CHUTE! | the nearest chute's mouth |
| 5 Popped | 30 s, home; the first two hatches play whole, with no line or arrow | (quiet) | nothing |
| In Hands | the new animal lands in the arms (logged by the server) | TAP YOUR PEN! / CLICK YOUR PEN! / PRESS Y IN YOUR PEN! | chevrons to the pen's floor |
| 6 Placed | 42 s, it is put down | IT EARNS CASH FOR EVER! (3.5 s) | the animal where it stands |
| 7 Wheel | 45 s | RUN IN YOUR WHEEL!, then RUN! ROLL POWER GROWS! | the wheel's walk-in ring, then nothing |
| 8 New Size | Roll Power 10 | NEW SIZE: SHEEP! (2.5 s), then TAP JUMP TO STEP OUT! | the phone's jump button (pointer) |
| 9 Cannon | 62 s | FIRE THE CANNON! | the cannon's ring, the arrow over its muzzle |
| 10 Landed | 68 s, in the Farm | ROLL UP EVERYTHING! (4 s) | nothing: done |

Measured in the reference build: the first line 0.5 s after joining, home with the first pop 17 s after joining, into
the wheel 1.1 s after its line, the cannon 2.2 s after its line; the whole first minute 61 to 65 seconds.

Until the first animal is placed, an animal that went back into the backpack comes back into the hands at home, so
TAP YOUR PEN! always has something to place.

### 3. The loop's firsts (after the first minute)

Each points once, when it first becomes possible, at home only. Out in the world, it points for 20 seconds on each
visit home, then waits for the next. Once its window is open, the pointer stays on the button until it is pressed.

| Funnel name | When | The line | Pointed at |
|---|---|---|---|
| Wheel Bought | cash for the second wheel | TAP THE UPGRADE WHEEL SIGN! | the sign beside the wheel |
| Rebirth | the first rebirth ready (its window opens by itself once) | REBIRTH IS READY!, TAP REBIRTH!, TAP YES! | the HUD's REBIRTH button, then the window's button, then YES |
| Bigger Pen | cash for a bigger pen | TAP THE BIGGER PEN SIGN! | the sign |
| Ball Bought | cash for the second ball | BUY A LUCKIER BALL!, then TAP THE PRICE TO BUY! | the BALLS shop's ring, then the price |

After the firsts, BreedASlime plans a chain of quests: one line and one reward a step, each pointing at the next new
thing, and more than 70% of players should reach the last step. A place testers never found gets a line that comes
back on every visit until the player has stood there once (Unbox An Animal). Gifts, offers and HUD chips stay hidden
until the tutorial is done; everything not yet taught is dimmed, not hidden.

### 4. The first-time lessons

After the first minute, one at a time, at least 6 seconds apart, each once, at the moment it matters. A lesson whose
moment passes before it counts comes back next time.

| Lesson | When | The line | Pointed at |
|---|---|---|---|
| alpha | an alpha awake, the ball too small | ALPHA AWAKE! KEEP AWAY! (red) | the alpha, arrow only |
| alpha_catch | an alpha awake, the ball big enough | BIG ENOUGH! ROLL UP THE ALPHA! | the alpha |
| bully | bumped by an animal one size too big | TOO BIG... FOR NOW! | that size's nearest animal, arrow only |
| rare_four | a sparkling rare one the ball can take | A RARE ONE! ROLL IT UP! | it |
| visitor | a visitor out, in the field or at home | A VISITOR! ROLL IT UP! / ... FIRE THE CANNON! | the visitor, or the cannon |
| weather | a weather on, 5 s after its headline | THUNDER! MORE STORM ANIMALS NOW! | a shiny in reach, or the cannon |
| mutation | a shiny the ball can take, near | A SHINY! ROLL IT UP! | the shiny |
| stampede | a stampede on | STAMPEDE! FIRE THE CANNON! / ... ROLL UP EVERYTHING! | the cannon, or the nearest animal it can take |
| hamster | the first hamster, at home | HAMSTERS ROLL WHILE YOU'RE AWAY! | its spot |
| gift | a playtime gift ready, at home | TAP YOUR GIFT! | the GIFTS button (pointer) |
| zone | a second zone opened, at home | THE SAVANNA IS OPEN! | the cannon's board |
| pen_full | the first YOUR PEN IS FULL! | TAP THIS ONE TO SWAP! | the placed animal that earns least |
| hold | a second animal in the backpack | TAP ONE TO HOLD IT! | the newest hotbar square not in the hands |
| backpack | more animals than the hotbar shows | TAP BACKPACK! | the BACKPACK button |
| sell | at home, with something to sell, after pen_full | SELL AT THE SELL SHOP! | the SELL shop's ring |

A walk is worded the same on every device (FIRE THE CANNON!, SELL AT THE SELL SHOP!); a press is worded per device.

### 5. The code (the reference game's files)

Write yours from these designs. Prefixes below are `GAME_` (your game's prefix replaces it). The starter has none
of these files yet, and its `HUD` has no `tutorial` or `quietTop`: add those two to `src/client/Game/HUD.luau` when you
build the tutorial (a line of big words over the action buttons in the given colour, and a switch that hides the top
bar's extras while the first minute runs).

| File | Job |
|---|---|
| `src/shared/TutorialRules.luau` | the ten steps, the four firsts and the lesson ids, in order, with their funnel names; `known(id)`, `firstOf(id)`, `all()` |
| `src/server/Game/Systems/Tutorial.luau` | the save's `tutorial` (0 to 10) and `taught` set; the `tut { step }` and `taught { id }` requests, typed, rate-limited and checked against the save; forward only; `Tutorial.fieldStart(player)` (true for a first join: no pops, no rebirths) so the first run starts in the field; logs the onboarding funnel |
| `src/server/Game/Systems/TutorialHands.luau` | logs In Hands the moment the server puts the first animal in the arms (the screen never says it) |
| `src/server/Game/Systems/Data.luau` | the save version that added `taught`, and the migration that marks every returning save done |
| `src/client/Game/Guide.luau` | the pointing, one thing at a time (API below) |
| `src/client/Game/Tutorial.luau` | the first minute and the firsts: follows what is true now (so a rejoin resumes), asks the server to move on, shows the line through `HUD.tutorial(words, color)` and quiets the top through `HUD.quietTop` |
| `src/client/Game/Lessons.luau` | the lessons: a list, a 0.25 s loop, one shown at a time |
| `src/client/Game/HoldLessons.luau` | the hotbar, backpack, pen-full and sell lessons in `Lessons`' shape, plus a watcher that marks one taught when the player does it first another way |
| `src/server/Game/Systems/Analytics.luau` | `Analytics.onboarding(player, step)`: Roblox's one-time onboarding funnel |

**Guide's API** (copied from Unbox An Animal's, then changed):

```lua
Guide.to(target, opts?)  -- target: a Vector3, or a function giving one each frame (nil: nowhere right now)
                         -- opts.height: how far over the point the arrow's tip hangs (default 3)
                         -- opts.path = false: no chevrons, the arrow only (never a path into danger)
Guide.clear()
Guide.active() -> boolean
Guide.where() -> Vector3?
Guide.hand(gui | fn | nil)          -- the pointer on a button (a function is asked every frame)
Guide.find(root, words) -> GuiObject?  -- a button under root by its shown words
```

How it draws: it clones the kit's `chevron` and `arrow` models (from `ReplicatedStorage.GAME_WorldKit`) once,
anchored, with collisions, queries, touches and shadows off. Every frame it lays the 14 chevrons from the player's
feet (or ball) toward the target, each one's height from a raycast down onto the world's own parts only (the
`GAME_World` folder: never a ball, an animal or a player), and hides spare ones under the map. When the target is off
screen it shows the edge arrow on the side to turn to. It never fades anything.

**A lesson's shape** (in `Lessons.luau`; `by(touch, mouse, pad)` picks the words for the device):

```lua
type Want = { words: string, color: Color3?, to: Vector3?, height: number?, path: boolean?, hand: GuiObject? }

{
	id = "alpha",
	s = 5, -- seconds shown
	check = function(_d: any): Want?
		local awake = AlphaView.clockWords()
		if Run.phase() ~= "field" or awake ~= true or limit() >= 5 then
			return nil -- not now
		end
		local to = guestOf("alpha", 160)
		return to and { words = "ALPHA AWAKE! KEEP AWAY!", color = HOT, to = to, height = 3, path = false }
	end,
},
```

The loop runs every 0.25 s inside a `pcall`. It skips while the tutorial or a first is pointing, a window is open, a
reveal plays, or a full-screen badge shows; then asks each untaught lesson's `check` in list order, shows the first
that answers (sound, line, `Guide.to`, `Guide.hand`), and after 2 seconds shown (or when its target is gone) sends
`taught { id }`. On a pad it also selects the pointed button. `REST_S = 6` is the gap between lessons; `SEEN_S = 2`
is what counts as seen.

**Test switches** (Studio only, during play, never saved): a QA bridge reads `Tutorial.qa()` (the line, the step,
what is pointed at) and `Lessons.qa()`; a test bot plays the field; a stand-in save store tests a rejoin.

### 6. Testing it

- Play it from a fresh save (a Studio play with no DataStore access starts fresh every time) and time each step
  against the table. Note the times in `PROGRESS.md`.
- Take a picture of every line at a phone size (844 x 390) and a computer size (1920 x 1080): no line may be cut
  off or sit under a button.
- Play it once with each device's words (touch, mouse and keys, pad) and once out of order (go into the wheel before
  placing, fire the cannon before the wheel).
- Rejoin in the middle (a stand-in store) and check it resumes the step.
- Check that a returning save sees nothing.

## References

`../references/design/`: `tutorial-first-line-chevrons-desktop.jpg` (the first line and the chevrons from the ball),
`carry-and-edge-arrow-phone.jpg` (chevrons on the plot and the edge arrow on a phone),
`plot-earns-forever-desktop.jpg` (IT EARNS CASH FOR EVER! with chevrons to the next thing),
`tutorial-rebirth-hand-phone.jpg` (the hand on REBIRTH 1), `lesson-pen-full-swap-desktop.jpg` (the swap lesson over a
placed animal, with the hotbar). The reference game's script as built is its `docs/TUTORIAL.md`; Unbox An Animal's
original is its `docs/TUTORIAL.md`.

## Before calling it done

- [ ] The first minute is a table in the bible's section 6 and `docs/TUTORIAL.md`, with a funnel name per step.
- [ ] A fresh save finishes it in under 72 seconds, the first action within 3 and the first reward within 30.
- [ ] Every line is six words or fewer, worded for touch, mouse and pad, and fits a phone's top bar.
- [ ] Every step and every lesson points; nothing points into danger with chevrons.
- [ ] One thing points at a time; nothing competes at the top while a line shows.
- [ ] The server saves the step forward only and checks it against the save; a rejoin resumes; returning saves are
      marked done.
- [ ] A lesson is marked taught only when the player could act on it; one done another way first is never shown.
- [ ] The onboarding funnel logs every step with a fixed name; Studio and the owner send nothing.
- [ ] Phone and computer pictures of every line, looked at.

## Mistakes that already happened

| What went wrong | The fix |
|---|---|
| Unbox An Animal lost 8% of new players before their first crate: 1,374 visits ended waiting for the first crate to ride in, and 274 more never finished loading | The first action can't fail and comes in 3 seconds; the first reward inside 30. The first thing to take is already in the world when it loads, and the load is timed on a phone |
| A player whose screen never reported in was stuck before the tutorial | The server starts the tutorial itself after 45 s (Unbox An Animal) |
| Walking past the SELL shop with an empty backpack saved the sell lesson as learned | A lesson counts only when the player could act on it (here: with something to sell) |
| The sell lesson took the full pen's moment, so the swap was never taught | Order matters: the swap first, then selling |
| Long lines were hidden behind the top buttons on a 749-point-wide phone | Lines of about 22 letters (the backpack's 15), checked on the narrowest phone |
| The new egg hatch made the first minute about 7 seconds longer | Re-time the first minute after any change to the reveal; the first two hatches play whole, later ones skip |
| The line kept the old device's words when a pad was picked up | The line follows a change of device every time it is drawn |
| Skipping the wheel ended the tutorial | Out of order skips forward to the right step; it never ends the tutorial early |
| A lesson whose target was rolled up never counted, so it came back again and again | A target gone counts as taught |
| The edge arrow sat on the side buttons, and an arrow over a target just above the screen jumped to the edge | The edge arrow sits below the side buttons and above the thumbstick; it shows only when the target is behind the camera or off a side |
| The pointer covered the price it pointed at | The pointer is sized to its button, tip on the top edge |
| The top line slid into an open window's title | The top words step aside for a line; lessons wait while a window is open |
| An arrow to a sign stopped too far away to read the price on a phone | Chevrons to a sign or board bring the player close enough to read it at a phone size |
| The signs had no gamepad path, so a pad player could not follow "TAP THE SIGN" | Every pointed thing needs a way for each device (a pad buys at a sign with LB within 12 studs) |
