# 5. Hit feel: what makes a hit land

The owner on the boss game: *"make the fight as satisfying as possible nice hitmarker sound and animation and sync up
the boss turning red when getting hit ... the games success all comes down to that"*. A hit is felt through the
animation's pause, the screen, the victim's body, the sound and the controller all at once, on the same frame.

## The numbers

| What | Number | Where |
|---|---|---|
| Hitstop (both fighters freeze) | 70 ms M1, 100 ms skill, 170 ms finisher, 200 ms ultimate (PvP capped at 100 except finishers). 30 ms reads as a dropped frame. | `FX.hitstop`, the animation controller |
| Coming out of hitstop | eases back to full speed over two frames | the animation controller (`SETTLE`) |
| The victim during hitstop | shakes side to side (up and down in the air), dying away by the end of the freeze; the hurtbox never moves | the animation controller |
| Kime (the contact pose held) | about 3 frames after the hit frame; M1s 5 to 8 | the clip itself (`guide/07`) |
| Charge pose | a big readable pose held with a tremor (Inferno Pillar holds its overhead pose 8 frames) | the clip |
| Screen punch, light | shake 0.45, FOV kick 2.5 deg, bloom 0.2, no flash; only the caster feels it | `ArtKit.punch(c, at, "light")` |
| skill | shake 0.9, FOV 6, bloom 0.45, flash 0.1; others feel under half, to 70 studs | `"skill"` |
| heavy / finisher | shake 1.45, FOV 10, bloom 0.8, flash 0.2, to 110 studs | `"heavy"`, `"finisher"` |
| ultimate | shake 2.2, FOV 15, bloom 1.35, flash 0.35; others feel it fully by distance, to 170 studs | `"ultimate"` |

## The ultimate's grammar

1. **Charge:** `ArtKit.dim` (or `FX.dim`) darkens and tints the world under the charge so the power is the brightest
   thing on screen; `FX.fovPull` narrows the caster's view; `ArtKit.charge` glows the body; small spurts in the
   last 0.3 s sell the eruption.
2. **Release:** `ArtKit.impactFrames` (a frame or two of black and white with the fighters' silhouettes), an FOV
   kick, the bloom raised for the beat, hitstop.
3. **Aftermath:** the screen settles while the element stays (3 to 6 s).

## Every hit reacts on the victim

`Art.hit(victim, spec, at, mine, tier)` draws the power's own reaction on the body, sized by tier: fire catches
and licks up off the body with embers and soot; water splashes and wets; rock chips and dust; sand bursts with a
glint and a little dune. Heavy hits leave the ground under the victim changed (burning, wet, cracked).
`ArtTools.bodyFlash` flashes the body in the power's colours.

## On a boss (Fight Bosses' `HitFeel.luau`)

On the frame this client claims a hit, before the server answers:

- **a hit-marker**: a white X that snaps in where the hit landed and shrinks away (bigger and red on a heavy one);
- **its tick, and a damage thud on the body** (light and heavy versions);
- **the boss flashes white for one frame, then red, fading in 0.18 s**, and recoils away from the hit;
- **a vibration** (gamepad and phone), scaled by the hit.

When the server's damage arrives: the number, big, popping out and falling away. A crewmate's hit flashes the boss
too. The knockout: a white flash, a slow moment, "K.O.!".

## Small things that matter

- **Every attack turns you to the target** (the fight's nearest enemy) when no aim found anything in reach: running
  between attacks is free; a move that only carries the body stays the player's own.
- **A skill once started lands**: an enemy's blow still hurts the caster but no longer interrupts the cast. M1
  punches stay interruptible.
- **Everything is on effect time** (`cue`, `FX.after`, `FX.tick`), never `task.delay`, so hitstop and the review's
  slow motion freeze effects in step with the bodies.
- **Sound on the same frame:** the contact layer of the recipe is aligned to the clip's `Hit` marker
  (`guide/06`).
