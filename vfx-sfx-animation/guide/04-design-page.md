# 4. The design page: write it before any code

Every power, sword, style, ranged weapon and boss gets a page in the game's `docs/` before its module is written.
The page is what every later choice is checked against, and what the next session reads to change it without
breaking it. Examples: `reference/design-pages/arts/flame.md` (short and complete), `arts/sand.md`, `arts/meteor.md`
(second by second, with sound beats), `bosses/chicken.md` (a boss).

## Template

````markdown
# <Name>: <one phrase of what it feels like>

Module: `src/client/Arts/<Name>.luau`. Moves and numbers: `config/...` (the server's frame data: hitAt, range,
radius, pulses; the page never changes them). Who asked for it and their words, with the date.

## 1. Concept

**<Name> is <what it is> and nothing else.** What it is NOT (the powers it must not look like, and why).
Motion: **<four or five verbs>** (Flame: catch, roar, lick upward, burn down. Sand: lash, roar, pour, pile, settle).

| Name | Hex | Used for |
| --- | --- | --- |
| HOT | `#......` | a flash's first frames, the heart |
| ... | | |
| DARK | `#......` | the shaded underside, what it dies through |

**What it is built from** (two or three pieces; every move is made of these)

- **<Piece 1>**: what kit mesh or module, what material, how it lives and dies.
- **<Piece 2>**: ...
- **The ground**: what it leaves behind and for how long.

## 2. The moves

| Key | Move | Wind-up | Release | Aftermath |
| --- | --- | --- | --- | --- |
| M1 | the chain | | each punch's contact, the finisher's burst | |
| Z | ... | | | |
| X | ... | | | |
| C | ... | | | |
| V | the ultimate | the charge (dim, FOV pull, pre-spurts) | the piece that fills the screen | 3 to 6 s |
| F | the mobility move | | | |

Hits: how the victim's body reacts, by tier.

For a power you care about, give each move a section of its own, second by second (Meteor's form):

### X Meteor Rain (area radius 14 at the aim, range 60, six hits 0.8 to 1.8, delay 0.5)

- **Anticipation 0.00-0.30:** what the body does, what gathers, where.
- **Release 0.30:** exactly what appears on the hit frame.
- **Travel / impact:** sizes in studs, counts, colours by name.
- **Aftermath:** what stays and for how long.

```json
{"move":"meteor_rain","beats":[
 {"t":0.0,"event":"charge-start","note":"what the sound is doing here"},
 {"t":0.3,"event":"release","strength":"heavy","note":"..."},
 {"t":0.3,"event":"impact","note":"..."},
 {"t":0.45,"event":"aftermath-start","note":"..."},
 {"t":2.6,"event":"aftermath-end","note":"..."}]}
```

## 3. Clips

Each move's animation: which Surge take (batch and number), what changed, which clips were kept and why.

## 4. Sounds

The slots (punch set, one or two per skill named for the event, the ultimate's charge / release / aftermath, the
loops), their count and the recipe file.

## 5. What review changed

Each fault found on the stage or in the live game, and the fix. This list is how the next power avoids it.

Not checked: say plainly what nobody has seen or heard yet.
````

## Rules for the page

- **Numbers come from the server's move data** (hit times, ranges, radii, pulse times). The effect is sized from
  them; the page never changes them.
- **Colours by name, with hex.** Every later choice says "GOLD" or "UMBER", never a fresh RGB.
- **The piece the camera behind sees** is named for every forward move.
- **The owner's words go in with the date**, and are never changed without asking.
- **Keep "What review changed" honest**: it is the most useful part for the next session.
