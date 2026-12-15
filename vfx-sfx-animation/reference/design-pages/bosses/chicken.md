# The Chicken: farmyard fury (the first boss, the Forest, 2026-12-02)

Module: `src/client/Game/ChickenFX.luau`. Clips: `art/pets/chicken_boss/anims.py` (the hit frames below are theirs).
Numbers: `config/economy.json` `bosses.chicken` (the server's hits use the same times). Built the overhaul pipeline's
way (`docs/ARTS_OVERHAUL.md`; the user, 2026-12-02: *"for the vfx for the fights follow the avatar haul pipeline even
for the first bos the vfx needs to be amazing. the same pipeline that was used to make the powers like the meteor
art"*): its own identity, four phases a move, real 3D at the camera's scale, screen punch, aftermath.

## 1. Concept

**A farmyard hen in a towering rage.** Everything it does throws the farmyard around: feathers, dust, grass clods,
straw, and air it shoves with its wings. It is earthy and white where Meteor is plasma and violet: nothing glows but
its fury (its body flushing red as it winds up, the one warning there is) and a white-hot flash at each impact.

**No warning circles** (the user: *"for the fight have no red circles to warn player about the attack"*). The warning
is the chicken: every wind-up is held long enough to read (0.45 to 0.7 s), its whole body flushes red and pulses
faster toward the strike (`ArtKit.charge`), feathers bristle off it and the ground reacts under it. Then the strike is
fast. Dodge the strike, not a circle.

**Palette**

| Name | Hex | Used for |
| --- | --- | --- |
| FEATHER | `#FAF8F2` | feathers, the bird itself |
| CREAM | `#FFF3D9` | the white-hot heart of an impact (one or two frames of pure white only on the flash) |
| FURY | `#FF3C28` | its wind-up flush (half bright on Neon: it renders twice as bright) |
| COMB | `#E7302D` | the eye glints, the comb's flash on the squawk |
| DUST | `#D6BE96` | dust clouds, the soft ground waves |
| DIRT | `#966C46` | dirt rings, the blasted ground under a stomp |
| GRASS | the ground's own | clods thrown up (`FX.debris` takes the ground's colour and material) |
| WIND | `#EBF5FF` | gust streaks, the glass pressure rings and domes |
| GOLD | `#FFD664` | the birdies circling its head while it is dizzy |

**Shape language:** feathers (the art kit's `ak_feather`, real 3D, tumbling and drifting down, never camera-facing
sprites), dust (soft sheets rolling along the ground), clods and pebbles (3D chunks of the ground itself), straight
fast gust streaks fanning out of its wings, glass pressure rings and domes, cracks and a dent where its beak or its
body hit. **Motion signature:** wind-ups gather in (dust drawn to its feet, air drawn into its wings), strikes blast
out (rings racing out, clods thrown in arcs, feathers bursting), and everything settles slowly (dust hanging,
feathers seesawing down).

**Unlike every Art:** it is the only thing in the game made of farmyard: no element, no glow, no magic. Phoenix's
feathers burn; the chicken's are just feathers.

## 2. The moves

Times are seconds from the attack's start (the server's BossEvent `t0`; late arrivals skip what is long over). The
camera sits about 12 behind and 4 up a player; the chicken is 20 studs tall.

### Peck (one hit at 0.70, beak 10.5 ahead, radius 7)

- **Anticipation 0.00-0.70:** rears back and holds, trembling (the clip); its body flushes red and pulses faster to
  the strike; four feathers bristle off its back; dust kicks out from under its feet; air is drawn in toward its head.
- **Release 0.64-0.70:** a white streak of the beak's stab from its head to the ground.
- **Impact 0.70:** at the beak point: a white-hot flare (5) cooling to cream, a dust ring racing out (to 10), a dust
  wave rolling to 9, ten grass clods thrown up in arcs, a dent with cracks (3.2), six feathers off its head; a heavy
  beat for anyone near.
- **Aftermath 0.70-2.5:** the dust hangs and drifts, the dent stays 2.5 s, feathers seesaw down.

### Peck3 (hits at 0.47, 0.80, 1.13: left, right, centre)

The same, smaller and quicker: each peck its own flare (3.5), ring (to 7), dent (2.2) and six clods; the red flush
runs to the first peck and pulses again before each of the others.

### Flap (gusts at 0.73, 1.00, 1.27; a cone 32 long, 70 degrees wide)

- **Anticipation 0.00-0.73:** wings thrown up and the body lifting (the clip); the red flush; air is drawn into both
  wings (wind gathering at each wing); dust swirls up under it; feathers lift off and hang.
- **Each gust:** a glass pressure ring standing up across the line, racing out from its chest (2 to 10); eight gust
  streaks fanning forward through the cone; a wall of dust rolling forward along the ground to 26; ten feathers flung
  forward; a light beat. The third gust is the biggest.
- **Aftermath 1.27-3.5:** feathers drift down all over the cone, dust haze hangs.

### Stomp (crouch 0-0.6, leap 0.6-1.13, slam at 1.13, radius 16)

- **Anticipation 0.00-0.60:** crouches (the clip); the red flush; the ground trembles: pebbles hop round its feet,
  a ring of dust creeps out from under it.
- **Leap 0.60:** a dust plume blasts out of the take-off spot, five feathers shed, a ring.
- **Slam 1.13** at the landing point: a white-hot flare (8), a glass pressure dome blowing out to 17, a fat dust ring
  to 18 and a dirt ring behind it to 22, a dust wave to 18, a crater (7) with cracks, eighteen clods and fourteen
  feathers thrown, a heavy beat with the biggest shake of the fight.
- **Aftermath 1.13-4.0:** the crater stays 3.5 s, dust hangs, pebbles settle.

### Wake, flinch, defeat, dizzy, shake-off, walking

- **Wake:** feathers explode off it as it springs up, a dust burst, a glass ring off its head with the squawk.
- **Flinch / every hit landed on it:** two or three feathers puff off where it was hit.
- **Defeated:** a burst of sixteen feathers as it topples, then dust and clods where it lands.
- **Dizzy:** three gold birdies circle over its head until it gets up.
- **Shake-off:** feathers and dust flung out all round with every shake, then a last fluff.
- **Walking:** a dust puff under each foot.

## 3. Sounds (ElevenLabs, eight takes, approved by the user 2026-12-02)

**Made and in the game (2026-12-03).** The eight takes are in `art/sound/game/raw/`, shaped by `art/sound/game/level.py`
into one pack, `pack_chicken.flac` (Audio <id>), nine sounds: the cluck take was a long run of rising
clucks, so two runs of three are cut from it (`chicken_cluck_1`, `_2`, played in turn while it chases); the hurt
squawk starts after the take's three quiet clucks. `src/client/Game/ChickenFX.luau` plays them through `Sfx`, each
one's `hit` (its moment) on the move's moment: the stomp's rising whoosh under the crouch and its slam on the landing,
the flop's topple under the fall and its thud on the landing, each whoomp on its gust. The flinch squawk follows the
server's `flinch` event.

| id | When | Prompt (one take each) |
| --- | --- | --- |
| chicken_cluck | idle, now and then | a big hen's low, grumbling clucks, three short beats, close-mic, dry |
| chicken_wake | the wake | a huge startled rooster squawk, loud, angry, rising, with a flutter of wings, close-mic, dry |
| chicken_peck | each peck's impact | a heavy beak striking packed dirt: a sharp woody thock with a dull thud and a spray of grit, punchy, short |
| chicken_flap | each gust | a giant bird's wings beating once, a deep whoomp of air with feathers rustling, powerful, short |
| chicken_stomp | the slam | a huge bird landing hard on the ground: a deep earth-shaking thump with dirt and pebbles scattering, boomy |
| chicken_hurt | the flinch | an offended hen's short squawk of pain, sharp, cartoonish, close-mic |
| chicken_flop | the defeat | a big bird flopping onto the ground: a soft heavy thud, a puff of feathers, a dazed little cluck |
| chicken_shake | the shake-off | a bird shaking itself off: rapid feather rustling and flapping for two seconds, ending in a ruffle |

```json
{"boss":"chicken","beats":[
 {"t":0.0,"event":"wake","sound":"chicken_wake"},
 {"t":0.7,"event":"peck-impact","sound":"chicken_peck"},
 {"t":0.73,"event":"flap-gust","sound":"chicken_flap"},
 {"t":1.13,"event":"stomp-slam","sound":"chicken_stomp"},
 {"t":0.0,"event":"flinch","sound":"chicken_hurt"},
 {"t":0.9,"event":"defeated-flop","sound":"chicken_flop"},
 {"t":0.6,"event":"shake","sound":"chicken_shake"}]}
```
