# Cloud: the sky's weight

Owner: the Cloud session of the Arts overhaul (2026-11-10). Module: `src/client/Arts/Cloud.luau`. Brief:
`docs/ARTS_OVERHAUL.md`. Element air, uncommon, a Phase Art. Moves and frame data: `config/economy.json`
`powers.cloud` (fixed: every hit lands on `hitAt + delay` and its pulses). The old look (PowerFX2a `cloudPower`,
about L1026) was rows of white Neon balls (a 7 x 3 grid for the wall), grey balls above the top of the frame for the
two big moves, sparse drops, and every move a 0.3 s blink.

## 1. Concept

**Cloud brings the weight of the sky down on a target.** Every big move builds a real cumulus: it billows up lump by
lump from its belly to its crown, sunlit white on top with a thin gold edge where the sun catches it, storm blue
underneath where it is in its own shadow, its shadow falling dark on the ground under it. Then the weight drops: a
dense cloud cannonball punches through a vapour bell, a downpour pours straight down, a rampart heaves up out of the
ground, a gigantic cumulus slams down like a hammer and rolls out over the ground in a ring of cloud. What it leaves
is weather: soaked, puddled ground, a cloud bank lying on the ground and thinning, drizzle, low mist, the sun coming
back out.

What makes it unlike every other Art:

| Other Art | What it is | How Cloud differs |
| --- | --- | --- |
| Tempest | near-black cumulus over the sea, cold blue lightning to the ground, rain slanting on the wind, spinning water | Cloud is **bright**: white sunlit cumulus with gold edges, only the belly storm blue; its rain falls **straight** in one downpour; its lightning is tiny warm flickers **inside** the cloud; nothing spins |
| Smoke | grey-violet soot billows, ember orange, a smoke titan | Cloud's soft sheets are pushed bright white and always wrap **solid 3D lumps** (SmoothPlastic cumulus lit by the sun), never haze alone; it is wet (drops, puddles), never burning |
| Sound, Lightning (air) | violet rings and lenses / yellow bolts | Cloud is soft and heavy: billows, weight, water; its rings are thin vapour, its glass is pressure under a falling mass |
| Bubble | clear glass balls that pop into drops | Cloud's water is rain from a cloud; its glass is only puddles and pressure domes |
| every Art | a spell thrown | Cloud is weather: the sky itself gathers, darkens and drops |

### Palette (hex)

| Name | Hex | Used for |
| --- | --- | --- |
| WHITE | `#FFFFFF` | flash cores (a frame or two), the bright sheets, ring decals |
| CUMULUS | `#F7F9FC` | the cloud's body lumps |
| SUNLIT | `#FFF9EE` | towers and crowns in the sun |
| SKY_GREY | `#D5DDE8` | shaded sides, the soft sheets' shade, ring tails |
| BELLY | `#AEBACB` | the underside in its own shadow (unlit by the sun, it renders a good deal darker) |
| STORM | `#8E9CB1` | a storm cloud's belly (the rain cloud, the soaking cloud) |
| STORM_DEEP | `#6C7B92` | what bellies darken to (the cumulus just before it drops) |
| STORM_DARK | `#55647B` | the rain cloud's lower half while it rains |
| GOLD | `#FFCF73` | the sunlit gold edge (Neon), the flicker of lightning inside, the crash's gold ring |
| GLOW | `#FFF0C8` | warm light inside a cloud (a lump brightening), flash cores cooling, the lights |
| VAPOR | `#EEF5FC` | vapour bells and rings, pressure domes |
| SKY | `#A9CBEB` | the body charge, vapour rings' tails |
| RAIN | `#CFE4F5` | rain drops, crowns |
| PUDDLE | `#A9CBEA` | puddles (reflective, mirroring the sky) |
| SHADE | `#1E2735` | the cloud's shadow on the ground |
| DIM | `#B4C4D8` | the world's tint under the cumulus (strength 0.55) |

### Materials

- **SmoothPlastic** for every cloud lump (the Art kit's `ak_cloud`): lit by the sun, it shades itself like a real
  cumulus (bright top, softer sides). Opaque, so nothing behind it shows through and it reads as a solid volume.
  Glass bodies were tried in the swatch and read as ice; Neon white balls (the old look) read as eggs.
- **Neon** for the thin gold edge on the sunlit lumps: a copy 2.5% bigger placed **behind the lump as this client's
  camera sees it** and nudged up toward the sun (transparency 0.35), so only a glowing sliver shows along its top edge
  (a bigger copy round the lump covered the whole lump in yellow in round 1). Also flash cores, the tiny lightning
  and the vapour rings: the main kit's crisp `ring_thin` turned to face each viewer's camera (one-sided; the Art
  kit's torus at these sizes read as thick white donuts in round 1). The warm flashes inside a cloud stay
  SmoothPlastic: the lump goes white for 0.04 s and cools back through GLOW over 0.26 s (a lump flashing Neon has no
  shading and read as a flat yellow cut-out in round 3).
- **Soft sheets** in Roblox's own soft smoke (`smoke_main`), tinted white and pushed bright (Brightness 1.4,
  LightEmission 0.1): the layer round every cloud, trails, bursts, fronts rolled out along the ground, mist, wisps,
  rain-shaft haze (stretched tall). The painted dust billow (hard anime value bands) read as grey cardboard round the
  clouds in round 1 even at Brightness 1.75, and Roblox's explosion puff renders as dark smoke tinted white (round
  2).
- **Real water** (`WaterFX`): drops that fall, stretch and land, leaving small wet spots and throwing tiny drops up;
  splash crowns; the big dark wet patch; puddles (`ak_ripple` in SmoothPlastic at Reflectance 0.45, so they mirror
  the sky) that spread and dry.
- **Glass** pressure domes (`ak_dome`, lifted as they grow so they never sink into the ground), kept faint and quick
  (transparency 0.74 and up, under half a second: a Glass dome at 0.32 read as a big blue bubble over everything in
  round 1, and Glass hides the see-through sheets behind it); **SmoothPlastic** vapour bells (`ak_dome` stretched);
  the **ring decal** for every ring racing over the ground; the **glow decal** in near-black for the cloud's shadow
  and in gold for the sun breaking through.

### Shape language

- **Cumulus anatomy:** a flat belly of wide lumps underneath, a ring of white body lumps, sunlit towers on top, a
  second tier of towers on the biggest clouds (a towering cumulus). Clouds are wider than tall and stacked.
- **Billows:** everything swells past its size and settles (an overshooting ease), boils slowly, rises from below
  while it forms.
- **Bells and rings of vapour:** anything fast wears a white vapour bell (tip ahead, mouth behind: from behind it
  reads as a ring round it) and sheds thin rings across its line.
- **Rolling fronts:** a landing throws a ring of cloud rolling out over the ground, each lump turning over like a
  wheel, slowing and hanging (a downburst).
- **Straight lines down:** rain falls straight, and the big moves fall straight down onto the aim.

### Motion signature: gather, weigh, drop, settle

1. **Gather:** vapour streams in (to the hands, up off the palm, inward high over the aim), the shadow falls on the
   ground, the cloud billows up from belly to crown.
2. **Weigh:** the cloud swells, its belly darkens to storm blue, warm light flickers inside it, the world dims a cool
   grey-blue (ultimate).
3. **Drop:** the release on the hit: the throw, the downpour, the heave, the hammer. Flash, Glass dome, rings racing
   out, cloud thrown and rolling out.
4. **Settle:** wet ground and puddles, a cloud bank thinning on the ground, drizzle, mist, the sun back out.

## 2. The moves

Times are seconds from the cast; sizes in studs (r = radius, otherwise across). Skills hit at 0.30 (clip frame 18),
the ultimate at 1.00 (frame 60) and lands at 1.40 (frame 84). The camera sits about 12 behind and 4 up: the big
clouds are held low enough over the aim to stay in frame (their crowns may tower past the top), spread across the
view, and everything that flies wears rings across its line.

### Z: Cloud Puff (projectile, speed 110, range 80, radius 5, hit 0.30, knockback)

The clip (Cloud_Z_CloudPuff) lifts a big ball over the head with both hands and hurls it, let go in front above the
head on 0.30.

- **Gather 0.00 to 0.28:** the body charges sky blue (0.5). A dense ball of cloud (8 lumps, 3.6 across: a core, five
  round it, two sunlit ones with gold edges) billows up between the hands over the head and follows them, boiling,
  short-lived soft sheets round it every 0.05 s. Wisps of vapour fly in to it from 5 to 8 studs all round (one every
  0.022 s, 0.42 s to arrive). Three thin vapour rings, turned to the camera, close on it (r 4.0, 3.4, 2.8 to 1.4 at
  0.06, 0.15, 0.23). A down-draught: a ring decal at the feet (r 0.6 to 5.5) and mist.
- **Release 0.30:** a flash at the hands (4.2), two rings of pressure bursting forward (r 1.2 to 6.5, then r 0.8 to 4.4
  further on), a vapour bell blown forward (3.4 wide, 5.4 long, 0.26 s), billows thrown back over the shoulders.
  Punch skill.
- **Flight (0.30 to the end of its range, 0.73 s at most):** a cloud cannonball 6 across (8 lumps tumbling, its sunlit
  crown gold-edged) that leaves the hands over the head and joins the shot's line within 0.14 s, inside a white vapour
  bell (2.1 x its size long, mouth behind, transparency 0.74) and a fainter sky-blue outer bell; a thin ring shed
  across its line every 0.09 s (r 3.6 to 6.9: a tunnel of rings from behind); a trail of soft cloud hanging behind it
  from 8 studs out (a sheet every 0.026 s, 3.6 to 5.1 across, 1.1 to 1.5 s; starting at the hands it buried the
  thrower in round 1), two wisps corkscrewing round its path, chunks of cloud torn off it (every 0.05 s, 1.9 to 2.9
  across, drifting and thinning over a second).
- **Impact:** a cloud explosion: a flash (10.8) with a light; 14 lumps thrown out every way (6 across, out to 12,
  billowing and hanging 2.1 s) and 5 slower core lumps (7.8) that swell and hang 2.8 s; 14 billows; two face-on rings
  (to r 11.4 and 7.8); a faint Glass dome (to r 11.4); near the ground a ring decal (to r 15.6), a ring of cloud
  rolling out over the ground (10 lumps 3.3 across to r 13.8), mist and a wet patch (9.6 across); the cloud's water
  thrown up and raining back down (18 drops); soft sheets left hanging 2 to 3 s. Punch skill.

### X: Rain Cloud (area r 14 at the aim, range 50, 5 hits at 0.30, 0.50, 0.70, 0.90, 1.10, slow)

The clip (Cloud_X_RainCloud) crouches and thrusts the right palm straight up at the sky, holding it up through the
rain.

- **Gather 0.00 to 0.30:** the body charges (0.6). Vapour streams up off the raised palm to the sky over the aim (a
  wisp every 0.028 s, 0.5 s to arrive). The cloud's shadow falls on the aim first (r 6 to 19 by 0.5, darkening to
  transparency 0.3). The storm cloud boils up over the aim, its base 11 to 15 up (13.3 for an aim 24 away: lower for
  close aims, to stay in frame): three cumulus side by side across the view (r 7.2 in the middle, r 5.4 and 5.2 at 10
  either side), 36 lumps, belly first, then body, then gold-edged towers, all formed by 0.47; about 32 across.
- **Weigh 0.17 to 0.67:** its lower half darkens to slate storm blue (the bellies to `STORM_DARK`) and stays dark
  through the rain.
- **Release 0.30 (hit 1):** it sags 0.9 as it lets go; warm light bursts inside it (3 lumps brighten) with a little
  flicker of gold lightning crawling along its belly, and it pours one heavy, straight downpour over r 12.6: real
  drops (360 a second at full detail, 0.78, falling from its base), rain rings opening on the ground (26 a second),
  splash crowns (3 a second), the grey haze of rain shafts under it (14 a second). A ring decal (r 2 to 15), punch
  skill. A skirt of mist is pushed out along the ground from under it (0.38). The ground goes dark and wet (a 29-stud
  wet patch at 0.34) and 8 puddles spread from 0.42 (3.2 to 6.5 across, mirroring the sky, drying out by 4.6).
- **Hits 1 to 5 (0.30 to 1.10):** a gust of 30 big drops on every hit, a lump flashing and a flicker of lightning
  inside; more flickers at random through the rain (every 0.28 s, 60%).
- **Settle 1.10 to 3.2:** the rain eases out by 1.85 and drips for a second after; the cloud's belly pales, then it
  thins and drifts apart upward over 1.3 s; mist lies low over the wet ground (0.65, 1.25); the shadow lifts; the wet
  ground dries over 7 s.

### C: Cloud Wall (self, a wall 18 wide, 12 tall for 4 s from 0.30, stops shots)

The clip (Cloud_C_CloudWall) crouches with the palms down and sweeps both arms up as if lifting a wall.

- **Gather 0.00 to 0.30:** the body charges (0.55). Vapour seeps up out of the ground along the line the wall will
  stand on (6 ahead, where the server puts it: `combat.wallDistance`), a wisp every 0.022 s, mist gathering there.
- **Release 0.24 to 0.80:** the rampart heaves up row by row (35 lumps: a shaded foot of wide flat lumps, two white
  rows, a sunlit crest with gold edges and two crowning bumps over it, thinner layers before and behind it for depth;
  each rises from below, swelling past its size). On 0.30 billows are thrown up its face (9), its foot's air rolls
  out both ways and toward the caster, a ring decal spreads under it (r 2 to 13.5). Vapour is blown off the crest at
  0.46. Punch skill.
- **Hold 0.80 to 4.2:** every lump churns slowly (0.12 to 0.3 rad/s about the wall's length) and boils; soft sheets
  round it every 0.075 s; vapour curls up off the crest every 0.12 s. **A shot flying into it puffs into the cloud:**
  a burst of lumps and billows where it went in, a ring of vapour facing it and a little flash (the server's
  invisible wall stops the shot).
- **Settle 4.2 to 4.72:** it lets go: billows puff out of it, its lumps drift apart and up and thin, mist settles at
  its foot.

### V: Cumulus Crash (area r 18 at the aim, range 55, rooted, 2 hits at 1.40 and 1.60: hit 1.00 + delay 0.40)

The clip (Cloud_V_CumulusCrash) drops into a deep stance with the palms held high, holds, and slams both down on 1.0.

- **Gather 0.00 to 0.80:** the world dims cool grey-blue (0.55, to the landing) and the body charges (1.0); wisps of
  vapour wrap and rise round the caster's body (every 0.075 s) and three sky-blue rings close in at the feet (0.12,
  0.45, 0.78). Big wisps of cloud stream in from 20 to 28 all round, high over the aim (every 0.028 s); vapour rises
  off the raised hands into it. The shadow falls on the aim and grows (r 11 to 25 by 1.0, darkening to transparency
  0.35). The cumulus billows up tier by tier from 0.1: five clusters across and through the view, 66 lumps with 20
  gold edges (the main one r 9 with a second tier of towers, flanks r 6.6 and 6.2 at 14 either side, a low one r 5.2
  nearer the camera, a towering one r 6.8 behind), centred 10.5 to 16 over the aim (12.3 for an aim 24 away) and a
  little toward the caster, so its belly and body sit in frame from behind and its crowns tower to the top of the
  frame: about 45 across.
- **Weigh 0.50 to 1.00:** it swells 7%, its belly darkens to the deepest storm blue, warm light flickers inside it
  faster and faster (2 to 6 a second) and little gold flickers of lightning crawl along its belly (every 0.16 s);
  along the ground the air is drawn in toward the aim.
- **Release 1.00:** light bursts inside it (5 lumps and 3 flickers of lightning), a thin ring of pressure blows off
  its belly (r 4 to 12). It lurches up 1.8 in 0.07 s, then **drops onto the aim like a hammer** (1.07 to 1.40,
  accelerating, its crown trailing up to 0.07 s behind so it stretches 16% as it falls, closing the few studs toward
  the aim on the way down), wisps torn off its crown left hanging in the air behind it. Punch skill.
- **1.24:** the air under it is crushed: a faint Glass dome squeezed out (r 5 to 13, flat) and the ground blows out
  from under it.
- **1.33:** the downdraft arrives a beat before the cloud: the ground's own dust starts lifting round the aim.
- **Impact 1.40 (hit 1), the hammer** (rebuilt in round 6 on the lead's note that it landed soft next to Starfall
  and Eruption):
  - **The camera slammed:** punch ultimate (impact frames, shake, FOV kick, bloom) and, for the caster, a harder shake
    (3.2) and a 20-degree FOV kick on top; the bloom spikes (1.7).
  - **White-out:** a blinding white core blooming out fast (8 to 30 across in 0.34 s, cooling to warm gold) inside a
    glowing vapour sphere (14 to 46), a white-hot flash (18) with a light flooding the ground, and a white screen flash
    for the caster and anyone near (0.45, 0.2 with reduced flashing).
  - **Real volume:** 14 big lumps of the cloud (6.5 to 9 across) blown out low along the ground to 16 to 22, a plume of
    8 more (7 across) blown up out of the impact, 18 big white billows thrown out fast.
  - **The ground's own dust and sand:** the downdraft blasts a thick ring of the ground's dust (its own colour, a
    little warmer and lighter: warm sand on sand) out across the floor: 22 dense billows racing out to about 34 (past
    the 18 hit radius) and rolling up as they go, an inner ring of 14 thrown higher, a low front of 18 hugging the
    ground ahead of them; 22 clods of the ground itself (`WaterFX.rocks` in its material) thrown up and out to land and
    sink. Everything thrown toward the caster stops 7 short of them.
  - **The pressure wave you can see:** a bright white Neon shell (to r 25, flattened, 0.38 s), a Glass dome trailing
    it (to r 23, 0.48 s), a white shock band standing on the ground racing out (to r 22), strong ring decals (white to r 43 and
    r 32, gold to r 29, storm blue to r 20), all stopping short of the camera.
  - **The ring of rolling cloud:** 18 lumps (5.6) tumbling outward over the ground to about r 30 (stopping 8 short of
    the caster), slowing and hanging 2.6 s, white vapour rolled out low behind them.
  - **The gold discharge:** the lightning inside the cloud lets go as it hits: 6 short warm gold arcs out of the
    landing cloud to the ground round it (6 to 15 out, 0.035 s apart, branching, restriking), the cloud lit up.
  - **Its water hurled out:** 28 drops up and 48 thrown outward all round, 5 splash crowns round the impact (scale 4 to
    5.5), the ground soaked (a 41-stud wet patch), 10 puddles spreading from 1.65.
  - Then the cumulus **pancakes into a bank** (flattened to about half its height, spread out 1.95x across the view
    and a third of that toward the camera) lying on the ground.
- **Hit 2 at 1.60, the rebound:** punch heavy, a flash (9), a ring decal (to r 31), a quick, faint Glass dome (to r 21, 0.28 s), a
  second ring of rolling cloud (12 lumps to r 19); the cloud heaves back up into a sunlit tower (16 lumps with 7 gold
  edges, r 6, rising from far below to 5 to 20 over the aim in 0.75 s) that keeps rising slowly.
- **Settle 1.60 to 6.0:** the bank lies on the ground thinning and drifting apart (gone by 6.0); the tower drizzles
  (1.9 to 3.9) and dissolves upward (3.8 to 5.8); mist rolls out over the soaked ground four times (to 3.8); the
  shadow is gone by 2.1 and the sun comes back out (a warm gold glow on the ground from 2.1, fading by 4.9); puddles
  dry by 6.6, the wet ground by 9.4.

### F: Cloud Ride (flight 6 s at 1.3x speed from 0.30)

The clip (Cloud_F_CloudRide) crouches, springs on 0.30 and lands balanced in a riding crouch; the ride loop
(Cloud_RideLoop) rocks side to side with the arms out.

- **Gather 0.00 to 0.30:** a nimbus boils up round the feet (14 lumps, about 8 across and flattened: a core, a ring
  of body lumps, a pale blue belly, three gold-edged sunlit bumps round its rim), a small ring decal and mist at the
  feet.
- **Spring 0.30:** a ring decal (r 1 to 9), billows rolled out low round the feet, a thin ring (r 1.2 to 5.5), a puff
  of cloud bursting off the ground. Punch light.
- **Ride 0.30 to 6.30:** the nimbus carries the rider under the feet (flying low it sits on the ground round them,
  never sunk in), bobbing 0.2, boiling, soft sheets round it. Moving, it leaves a thick trail of cloud hanging behind
  it (a sheet every 0.03 s, 3.2 to 4.6 across, 2.2 to 3 s), chunks of cloud peeling off (every 0.09 s) and wisps
  streaming off its sides; standing still, a soft puff every 0.22 s.
- **End 6.30:** it puffs apart (a burst of lumps and billows) and drifts out and thins over 0.4 s.

### M1 chain (Air_M1_1 to 4: left hand, right hand, both palms over the head, right-foot spinning kick; hits 0.167, 0.167, 0.167, 0.233)

- **The swing:** a vapour trail on the striking limb from 0.033 (0.05 for both palms, 0.1 for the kick) to just past
  the hit: a little lump of cloud dropped every 0.018 s along its path (0.9 across, 1.15 on the kick, swelling 1.8x
  and thinning over 0.34 s) with a soft wisp at each.
- **Contact:** out along the blow beside the head on the striking side (4 ahead, 2.4 out, 1.5 up, clear of the head's
  silhouette from behind): a small flash (1.7), a dense puff bursting out along the blow (4 lumps 2.3 across thrown
  2.8 on, 4 billows), a thin ring facing the camera (to r 3.2), drops of condensation thrown on. Punch light.
- **Hit 3, both palms:** a little cumulus heaps up over the head as the palms rise, and the puff bursts down and
  forward onto the blow.
- **Hit 4, the kick:** a crescent of cloud swept round the body (7 lumps from behind on the right to in front on the
  left), a bigger puff (6 lumps 2.9 across), a ring of rolling cloud over the ground (10 lumps to r 8, billows to r 8),
  a ring decal (r 10). Punch skill.

### On a fighter Cloud hits (`hit`, every kind of move)

A puff of cloud bursts on the body, blown out the far side from the attacker (3 to 6 lumps by tier, 2.6 to 4.1
across), with a flash, a thin ring facing the camera and drops of water shaken off. Heavy hits and up leave a wet
patch and a ring decal under the body; finishers a faint Glass dome; ultimates a whole cloud closing round the body
(6 lumps in 0.22 s) and blowing apart. **Rain Cloud's hits soak:** a little storm cloud parks over the victim's head
and rains on them (1.4 s after the last hit; one a body). A body hit again within 0.3 s gets only a small puff (a
five-hit Rain Cloud on a crowd never stacks five full bursts a body).

### Server effects (`effect`)

- **phase** (a hit passed through the Cloud user): the body puffs into cloud: it is hidden for 0.44 s
  (`ArtKit.hide`, every client) and a cloud in its shape (a lump on every limb, 13) is blown open away from the chest
  in 0.16 s and gathers back over the rest, with billows bursting out, a thin ring through the body and drops; a last
  puff as the body comes back.

## 3. BEATS (for the sound lead)

Cloud's own voice: **air and weather, soft and heavy**. Whooshes of moving air, the soft deep thump of a pillow-like
mass landing, pressure booms (a deep "whumpf"), the low rolling grumble of a building cumulus (distant, soft thunder
far inside a cloud, never a sharp crack), steady heavy rain hissing on sand and drumming on puddles, wind rushing
out along the ground, drips. No electricity crackle, no fire, no synth: the ultimate's riser is wind gathering and
a rumble swelling. At most three layers at once; one deep boom only under the heaviest releases (the puff's
explosion, the crash's landing and rebound).

```json
{"move":"cloud_puff","beats":[
 {"at":0.0,"event":"charge","strength":2,"note":"air sucked in to the hands: a soft rising whoosh of wind spiralling inward, breathy"},
 {"at":0.15,"event":"charge","strength":1,"note":"the ball thickening between the hands: a muffled churning billow, like a heavy duvet shaken"},
 {"at":"Hit","event":"release","strength":2,"note":"the throw (0.30): a heavy whoomp of air shoved away, a vapour-cone whoosh tearing off the hands"},
 {"at":0.3,"event":"loop-start","strength":2,"note":"the flight (the shot's travel loop): a rushing roar of wind travelling away, soft and thick, a low flutter in it"},
 {"at":"shot","event":"impact","strength":3,"note":"the cloud explodes where it lands (the shot's end): a deep soft WHUMPF, a pressure thump (the one deep boom), a breathy roar of air rushing out"},
 {"at":"shot","event":"aftermath","strength":1,"seconds":1.6,"note":"a patter of drops landing on the ground, a soft hiss of mist settling"}]}
```

```json
{"move":"rain_cloud","beats":[
 {"at":0.0,"event":"charge","strength":2,"note":"wind rising off the raised palm, a breathy upward whoosh"},
 {"at":0.1,"event":"charge","strength":2,"note":"the storm cloud boiling up: a deep, soft rolling rumble far inside it (distant thunder, never a crack)"},
 {"at":"Hit","event":"release","strength":3,"note":"the downpour lets go (0.30): heavy rain bursting down all at once (a hissing wall of rain), one soft deep thump of thunder inside the cloud"},
 {"at":0.3,"event":"loop-start","strength":2,"note":"steady heavy rain: hissing on sand, drumming and plinking on puddles"},
 {"at":0.3,"event":"pulse","strength":2,"note":"hit 1: a heavier gust of rain slapping down, a muffled flicker of thunder inside"},
 {"at":0.5,"event":"pulse","strength":2,"note":"hit 2: another gust slapping down"},
 {"at":0.7,"event":"pulse","strength":2,"note":"hit 3"},
 {"at":0.9,"event":"pulse","strength":2,"note":"hit 4"},
 {"at":1.1,"event":"pulse","strength":2,"note":"hit 5: the last gust, the thunder a soft roll"},
 {"at":1.85,"event":"loop-end","strength":1,"note":"the rain easing off to a few drops"},
 {"at":1.85,"event":"aftermath","strength":1,"seconds":1.5,"note":"drips and trickles into puddles, a last far-off grumble as the cloud thins"}]}
```

```json
{"move":"cloud_wall","beats":[
 {"at":0.0,"event":"charge","strength":2,"note":"vapour hissing up out of the ground along the line, a low swell of wind"},
 {"at":"Hit","event":"release","strength":3,"note":"the rampart heaves up (0.30): a huge soft WHOOMF of cloud billowing up, a rush of air up its face, one deep boom"},
 {"at":0.3,"event":"loop-start","strength":1,"note":"the wall standing (4 s): a low steady rolling wind, soft, churning"},
 {"at":"swallow","event":"impact","strength":1,"note":"a shot swallowed by the wall (whenever one flies into it): a muffled pillow thump and a puff"},
 {"at":4.2,"event":"loop-end","strength":1,"note":"the churning wind stops"},
 {"at":4.2,"event":"aftermath","strength":1,"seconds":0.6,"note":"it lets go: a long soft exhale of wind, a sigh dying away"}]}
```

```json
{"move":"cumulus_crash","beats":[
 {"at":0.0,"event":"charge","strength":3,"note":"the sky gathering: wind rushing in from every side, rising and rising (the riser, all air)"},
 {"at":0.1,"event":"charge","strength":2,"note":"the cumulus building: a deep, soft rolling rumble swelling, distant thunder inside a huge cloud"},
 {"at":0.6,"event":"charge","strength":3,"note":"the weight: the rumble rolls closer and heavier, muffled thunder flickering inside, the wind howling inward along the ground"},
 {"at":"Hit","event":"release","strength":3,"note":"the hands slam (1.00): a heavy downward whoosh, a sudden drop in pressure (a deep inhaled roar) as the cloud lets go"},
 {"at":1.07,"event":"charge","strength":3,"note":"the fall: a rising roar of air rushing past a falling mass, cut off on the landing"},
 {"at":1.33,"event":"charge","strength":2,"note":"the downdraft arriving a beat early: a sudden rush of air and sand hissing up off the ground"},
 {"at":"Delay","event":"impact","strength":3,"note":"THE crash (1.40): a colossal hammer-heavy WHUMPF, the one deep boom, a blast of wind and sand roaring out across the ground, a slosh of water hurled out, a short muffled thunder crack inside the cloud (its gold discharge: warm and close, never a sharp electric snap)"},
 {"at":1.4,"event":"pulse","strength":3,"note":"hit 1 is the crash above"},
 {"at":1.6,"event":"pulse","strength":3,"note":"hit 2, the rebound: a second deep thump and a big whoosh of cloud heaving back up"},
 {"at":1.7,"event":"aftermath","strength":2,"seconds":4.2,"note":"wind rolling away over the ground, rain spattering out of the tower then a soft drizzle, a breeze settling, a last distant grumble"}]}
```

```json
{"move":"cloud_ride","beats":[
 {"at":0.0,"event":"charge","strength":1,"note":"a soft puff of cloud boiling up round the feet, a breathy swirl"},
 {"at":"Hit","event":"release","strength":2,"note":"the spring (0.30): a soft whoomp of air under the feet, a puff"},
 {"at":0.3,"event":"loop-start","strength":1,"note":"riding (6 s): a soft steady rush of wind, light and airy, a gentle flutter"},
 {"at":6.3,"event":"loop-end","strength":1,"note":"the rush stops"},
 {"at":6.3,"event":"aftermath","strength":1,"seconds":0.5,"note":"it puffs apart: a soft breathy poof"}]}
```

```json
{"move":"cloud.m1","beats":[
 {"at":0.03,"event":"charge","strength":1,"note":"hits 1 to 3: a quick soft whoosh along the swing"},
 {"at":"Hit","event":"release","strength":1,"note":"hits 1 to 3 (0.167): a soft punchy whump of air bursting into a puff, a tiny spatter"},
 {"at":0.1,"event":"charge","strength":2,"note":"hit 4, the kick: a whirling whoosh as the crescent of cloud sweeps round"},
 {"at":"Hit","event":"impact","strength":2,"note":"hit 4 (0.233): a heavier whoomp and wind rolling out over the ground"}]}
```

```json
{"move":"cloud.hit","beats":[
 {"at":0.0,"event":"impact","strength":1,"note":"a hit lands on a body: a soft thump of cloud and a wet patter (heavier tiers add a deeper whumpf; Rain Cloud's soaking adds rain pattering on the victim for 1.4 s)"}]}
```

```json
{"move":"cloud.phase","beats":[
 {"at":0.0,"event":"hide-start","strength":1,"note":"a blow passes through the body: a soft whiff of air as it puffs into cloud"},
 {"at":0.44,"event":"hide-end","strength":1,"note":"the body gathers back: a short soft inward puff"}]}
```

## 4. CAPTURES

Game camera, sand floor, `art/vfx/review.py` frames (the clips' 60 fps frames; the Air M1s are 30 fps: their hit is
frame 5, the kick's frame 7). Sheets in `art/vfx/out/review/`, raw frames in `raw/`. The review runs the cast alone
(no sounds, no server effects; shake, FOV kicks and impact frames are off; the aim is 24 ahead, the shot flies 28).
`hit()` and the phase effect were checked on a stand-in cloned from the character 12 ahead (a scratch script reusing
review.py's setup).

| Move | Sheet | Frames |
| --- | --- | --- |
| Z Cloud Puff | `cloud_z_r4_game.png` (round 3: `cloud_z_r3_game.png`) | 0, 10, 18, 22, 27, 33, 36, 44, 60, 90 |
| X Rain Cloud | `cloud_x_r4_game.png` (round 3: `cloud_x_r3_game.png`) | 0, 10, 18, 26, 34, 46, 60, 80, 110, 150 |
| C Cloud Wall | `cloud_c_r3_game.png` | 0, 10, 18, 24, 30, 40, 80, 150, 250, 262, 276 |
| V Cumulus Crash | `cloud_v_r7_game.png` (the rebuilt landing; before it, round 5: `cloud_v_r5_game.png`) | 0, 40, 62, 76, 82, 84, 86, 89, 93, 98, 106, 118, 150, 220, 300 (round 5: 0, 20, 40, 55, 62, 70, 78, 84, 88, 96, 110, 140, 200, 300) |
| F Cloud Ride | `cloud_f_r4_game.png` (round 3: `cloud_f_r3_game.png`) | 0, 10, 18, 24, 40, 90, 200, 372, 390 (the review's body is anchored: the nimbus never lifts or trails) |
| M1 hit 1 (`--clip Air_M1_1`) | `cloud_m1_1_r5_game.png` | 0, 2, 4, 5, 6, 8, 12 |
| M1 hit 3, both palms (`--clip Air_M1_3`) | `cloud_m1_3_r5_game.png` | 0, 2, 4, 5, 6, 8, 12 |
| M1 hit 4, the kick (`--clip Air_M1_4`) | `cloud_m1_4_r5_game.png` | 0, 3, 5, 7, 9, 12, 18 |
| `hit()` heavy from Rain Cloud (soaking) | `cloud_hit_heavy_r3_game.png` | t 0.03, 0.1, 0.25, 0.5, 0.9, 1.4 s |
| `hit()` ultimate | `cloud_hit_ultimate_r3_game.png` | t 0.03, 0.12, 0.25, 0.45, 0.8, 1.3 s |
| `effect("phase")` | `cloud_phase_r3_game.png` | t 0.02, 0.08, 0.16, 0.26, 0.36, 0.5 s |

Material swatch (before the build): `scratchpad/cloud/swatch_game.png`, `swatch_wide.png` (SmoothPlastic, Glass,
sheets and ForceField cumulus side by side).

### What the rounds changed

1. **Swatch:** SmoothPlastic `ak_cloud` lumps read as real puffy cumulus lit by the sun; Glass bodies read as ice;
   the dust billow tinted white read as grey-brown smoke; an offset Neon copy read as yellow blobs; a ForceField copy
   barely showed.
2. **Round 1 (first build):** the cumulus and the wall read well. Wrong: the gold edge copies (3% bigger, nudged up)
   enclose their lump, so every sunlit lump looked yellow; bellies in the first storm blues rendered as dark navy
   plates; the dust-billow sheets read as grey cardboard everywhere (mist, skirts, trails, bursts); the Puff's tori
   were thick white donuts and its trail buried the thrower; the crash's Glass dome read as a big blue bubble over
   everything and its flash as a flat white disc; the rolling ring's opaque lumps looked like boulders.
3. **Round 2:** gold edges moved behind each lump as the camera sees it (a sliver along the top shows), bellies
   lighter and rounder, rings the crisp `ring_thin` turned to the camera, sheets in Roblox's soft smoke, domes faint
   and quick, the trail grown in from 8 studs out, puddles reflective, a bigger and wider rain cloud and denser rain.
   The cumulus became a real sunlit cloud. Wrong: Roblox's explosion puff texture (used for bursts and rolling fronts)
   renders as dark smoke tinted white; the Glass shockwave reached past the camera and tinted the sky; a rolling lump
   rolled up to the camera; the rain cloud stayed sunny while it rained; the shadow didn't show. (The round's second
   half timed out: the display had slept, see the notes.)
4. **Round 3:** one soft smoke texture for every sheet, the dome stops short of the camera, rolling lumps stop 8 short
   of the caster, the rain cloud's lower half darkens to slate while it rains, a darker and wider shadow, bigger hit
   puffs, a bank flattened less. Everything read; left: the warm flickers in Neon looked like flat yellow cut-outs, the
   Puff's charge sheets lived 3 s and hung round the caster's head, the Puff's explosion was modest, the nimbus covered
   the legs to the knees, the M1 contact puff was under 2.5 studs.
5. **Round 4:** flickers brighten the lump in SmoothPlastic (no Neon), the ball's sheets are the short-lived trail
   sheet, a bigger explosion with a ring of cloud rolling out over the ground, a clearer bell, a flatter and wider
   nimbus, bigger M1 contact puffs. All read; left: the M1 contact puff hid behind its own flash and the head, and the
   crash's landing frame flashed only faintly.
6. **Round 5:** the M1 contact sits further out on the striking side with a smaller flash; the crash's landing flash
   is bigger (18) and longer (0.3 s).
7. **Rounds 6 and 7 (the lead: the crash landed soft next to Starfall and Eruption):** the landing rebuilt as a
   hammer: the caster's camera slammed on top of the ultimate punch, a white-out core and vapour sphere blooming out
   with a screen flash, the cloud's mass blown out low and up, the downdraft blasting a dense warm ring of the
   ground's own dust and clods out past the hit radius and rolling up (lifting a beat before contact), a clearly
   visible pressure wave (white Neon shell, Glass dome, a shock band on the ground, strong rings), a gold discharge
   out of the landing cloud, drops and spray hurled outward with five crowns. Round 6 showed the rebound's dome
   stacking milky on the first; round 7 makes it quicker and fainter and the first Glass dome shorter, so the dust
   ring shows through by 1.6.

### Notes for the lead

- No shared file was changed. The module reads `combat.wallDistance` from `EconomyConfig` (read only) to stand the
  Cloud Wall where the server puts it.
- Cloud's projectile flight (`flies = { cloud_puff = true }`) starts from the hands over the head (the server fires
  from the root a stud up): the ball joins the shot's line within 0.14 s. For other players' shots it finds the
  thrower as the character whose root is within 4.5 studs of the origin.
- The Cloud Wall's swallow puffs watch `EB_FX` for `EB_Shot` carriers (ChildAdded while the wall stands) and puff
  when one enters the wall's box; purely visual (the server's invisible wall stops the shot).
- The gold edges are placed per client from `workspace.CurrentCamera` each frame (behind the lump as that camera sees
  it), so they read from every viewer's angle.
- Roblox's built-in `explosion01_smoke_main` (`FX.TEX.puff`) renders as dark smoke when tinted white, and the painted
  `dust` sheet reads as grey cardboard when used as cloud: other Arts wanting white soft cloud should use
  `FX.TEX.smoke` pushed bright (Brightness 1.4, LightEmission 0.1).
- Stray clear glass bubbles float through a few round-5 frames (V, M1): another session's leftovers in the shared
  place; Cloud draws no bubbles.
- Studio: a review round that sits in the lock queue for a long time can outlive its own `caffeinate`; the display
  then sleeps, effect time freezes and every frame request times out, and the round can run past the lock's 20-minute
  stale limit (another owner then takes the lock over mid-round, which happened once here). My round script now
  starts `caffeinate` after acquiring, refreshes the lock between moves and stops at the first timeout.
