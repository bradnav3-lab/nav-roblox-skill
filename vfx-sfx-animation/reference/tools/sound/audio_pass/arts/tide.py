"""Tide (water, a Common Art whose sounds were rebuilt to the Arts' bar, the owner 2026-11-10: "make the sounds better
for these four just like you did with the other arts"): one body of water that follows the hands. A slosh of water
flung through the air, the wet crack of a whip of water, a jet under pressure, a ball of water bursting, columns
gushing up and falling back with a slap, the sea swelling, a wave breaking with a roar and washing away in foam, and
after every move the water that was thrown coming back down as drops. Never Abyss's deep underwater pressure, never
Bubble's bloops, never Tempest's rain and thunder, never River Serpent's hiss.

The effects are unchanged (PowerFX `tide`, the water lab): only the sounds were rebuilt, on the effect's own beats.

Tide was a Phase 1 group: its pool "water", its slots and its recipes moved here from slots.py and recipes.py (the old
water_whip.*, tide_bolt.*, undertow.*, rogue_wave.*, surf.* slots are gone; tide.m1.* were picked again). Its tab
stays where it was on the board (recipes.GROUPS).
"""
from arts.common import DESIGNED
from kit import H, L, recipe

GROUP = "Tide"
ITEM = "tide"
IDENTITY = "water"
LEVEL = {"gain": 1.3, "near": 16}

POOLS = {
    "water": ["water splash", "splash", "water whoosh", "water burst", "wave crash", "water slap", "water impact",
              "water spray", "big splash", "water explosion", "water surge", "wave", "water rushing", "water stream",
              "water whip", "water slosh", "bubbles", "underwater", "water wake", "surf",
              # 2026-11-10: the Art-level pass
              "water jet", "water blast", "water gush", "geyser", "rushing water", "rapids", "white water",
              "torrent", "flood", "ocean wave", "wave break", "breaking wave", "wave impact", "surf crash",
              "sea spray", "water drops", "water dripping", "water splatter", "water dump", "water throw",
              "huge splash", "splash big", "wet slap", "wet impact", "water swirl", "whirlpool", "water drain",
              "boat wake", "bow wash", "waterfall", "water pour", "water movement", "water swell", "river",
              "water hit", "water crash", "water fall", "splash heavy", "splash deep"],
}
SOURCE = {
    "water": ["water", "splash", "wave", "surf", "bubbl", "drip", "puddle", "slosh", "pour", "gush", "geyser",
              "spray", "stream", "river", "ocean", "sea", "waterfall", "liquid", "underwater", "flood", "wake",
              "swim", "dive", "pool", "plunge", "douse", "torrent", "rapids", "tide", "whirlpool", "wet"],
}
DENY = {
    "water": DESIGNED + ["pig", "fire", "rock", "fish", "bath", "bathing", "bathtub", "tub", "soccer", "ball",
                         "basketball", "termite", "acid", "zamboni", "mixer", "pvc", "pipe", "faucet", "bottle",
                         "glass", "can", "bed", "metal", "ladder", "garbage", "cinder", "time", "seahorse", "spit",
                         "hammer", "kayak", "canoe", "paddle", "shower", "sink", "dish", "dishes", "washing",
                         "kitchen", "cup", "mop", "sponge", "ice", "snow", "boil", "boiling", "steam", "rain",
                         "thunder", "hockey", "jacuzzi", "urinal", "slime", "goo", "squish", "squishy",
                         "sprinkler", "fountain", "aquarium", "tank", "bucket", "jug", "kettle", "tea", "coffee",
                         "wine", "beer", "soda", "pop", "fizz", "dishwasher", "machine", "pump", "boat", "ship",
                         "ferry", "oar", "rowing", "harbor", "dock", "seagull", "gull", "beach", "footsteps",
                         "footstep", "walk", "walking", "wading", "swimming", "stroke", "kicks", "interior",
                         "muffled", "distant", "light", "small", "gentle", "calm", "lap", "laps", "lapping",
                         "babble", "trickle", "balloon", "boards", "logs", "wood", "searing", "lava", "sand",
                         "wheel", "drinking", "gargle", "mouth", "leaf", "bubble", "underwater", "gulp", "swigs", "penguins", "penguin", "flop", "dolphins", "dolphin", "fin", "whale", "knife", "gasoline", "iron",
                         "glug", "glugs", "sewer", "eerie", "bloop", "bloops", "drain", "whooshes"],
}

SLOTS = {
    # M1: a slosh of water flung off the palm, peaking on Hit; the gush coming back down as drops; a wet slap on the
    # body
    "tide.m1.swish": ("whoosh", "water", "a quick slosh of water flung fast through the air",
                      {"noise": 0.3, "events": 3, "len": (0.15, 1.5),
                       "need": ["slosh", "skim", "splatter", "spray", "swish", "whoosh"]}),
    "tide.m1.drip": ("tail", "water", "drops of water spattering down onto the ground",
                     {"noise": 0.5, "events": 30, "need": ["drip", "splatter", "drops", "dribbl"]}),
    "tide.m1.hit": ("impact", "water", "a hard wet slap of water bursting against a body",
                    {"noise": 0.2, "events": 3, "len": (0.08, 1.5), "first": True}),
    "tide.m1.fin": ("impact", "water", "a heavy burst of water blasting out with a big splash",
                    {"noise": 0.3, "events": 4}),
    # the skills' own roles
    "tide.gather": ("cast", "water", "water swirling and sloshing as it gathers",
                    {"noise": 0.5, "need": ["slosh", "swirl", "churn", "whirlpool", "water movement"]}),
    "tide.whip": ("impact", "water", "a sharp wet crack of a whip of water slapping down",
                  {"noise": 0.2, "events": 3, "len": (0.08, 1.5),
                   "need": ["slap", "smack", "whip", "rope and water", "splat"]}),
    "tide.jet": ("impact", "water", "a blast of water shooting forward with a splash",
                 {"noise": 0.6, "events": 6, "len": (0.3, 4.0),
                  "need": ["burst", "surge", "squirt", "spray", "jet", "blast", "gush", "spurt", "explosion", "rush",
                           "whoosh", "hose", "splash"]}),
    "tide.flow": ("loop", "water", "rushing water flowing fast"),
    "tide.burst": ("impact", "water", "a big ball of water bursting into a huge splash",
                   {"noise": 0.3, "events": 4, "len": (0.3, 4.0)}),
    "tide.pull": ("cast", "water", "water being sucked back with a rushing churning pull",
                  {"noise": 0.9, "events": 80, "need": ["churn", "swell", "suck", "surge", "rushing", "whirlpool",
                                                        "undertow", "pull", "slosh", "movement", "flood"]}),
    "tide.spout": ("crash", "water", "a column of water gushing up out of the ground like a geyser",
                   {"noise": 0.8, "events": 12, "need": ["geyser", "gush", "burst", "explosion", "surge", "spout",
                                                         "erupt", "blast", "jet", "surfacing", "giant splash",
                                                         "huge spray", "rising"]}),
    "tide.fall": ("impact", "water", "a big splash of water dumped onto the ground",
                  {"noise": 0.4, "events": 6, "len": (0.3, 4.0)}),
    # the ultimate: the sea swelling, the wave breaking, the wave rolling down its line, the foam washing away
    "tide.swell": ("cast", "water", "the ocean swelling and rising with a growing roar of water",
                   {"noise": 0.9, "events": 60, "need": ["swell", "roll", "wave", "surf", "ocean"]}),
    "tide.wave": ("crash", "water", "a huge ocean wave breaking and crashing down with a roar",
                  {"noise": 0.7, "events": 10, "need": ["wave crash", "wave impact", "waves crash", "wave break",
                                                        "breaking wave", "wave single"]}),
    "tide.roll": ("loop", "water", "a heavy wave rolling forward, churning rushing water",
                  {"need": ["rolling", "waves long", "rapids", "river", "flood", "rushing", "torrent", "white water"]}),
    "tide.wash": ("after", "water", "foaming water washing back and hissing away after a big wave",
                  {"need": ["spraying", "hiss", "foam", "surf", "wash", "bubbling", "flood"]}),
    # the surf's wake
    "tide.ride": ("loop", "water", "riding fast on rushing water, a spraying wake",
                  {"need": ["wake", "bow wash", "cutting", "geyser", "rushing", "rapids", "spray", "stream"]}),
}

DRAFT = {
    "tide.m1.1-3": [("tide.m1.swish", "release", "peak", "pitches 1.04, 0.97, 1.1"),
                    ("tide.m1.drip", "aftermath", "start", "the gush falls, release + 0.2"),
                    ("tide.m1.hit", "impact", "start", "then the drips off the body")],
    "tide.m1.4": [("tide.m1.swish", "release", "peak", "pitch 0.9"),
                  ("tide.fall", "release", "start", "the ground splash 6.5 studs ahead, + 0.08"),
                  ("tide.m1.fin", "impact", "start", ""), ("boom.heavy", "impact", "start", "0.35")],
    "water_whip": [("tide.gather", "charge", "start", ""), ("tide.m1.swish", "release", "peak", "the lash"),
                   ("tide.whip", "pulse", "start", "Hit, Crack2, Crack3, each its own pitch"),
                   ("tide.fall", "aftermath", "start", "the whip's body splashes down"),
                   ("tide.m1.drip", "aftermath", "start", "")],
    "tide_bolt": [("tide.gather", "charge", "start", "the ball swells"), ("tide.jet", "release", "peak", ""),
                  ("tide.flow", "loop-start", "", "the flight"), ("tide.burst", "land", "start", "with boom.heavy"),
                  ("tide.m1.drip", "land", "start", "the drops rain back, + 0.35")],
    "undertow": [("tide.spout", "charge", "start", "three columns on Take"),
                 ("tide.pull", "charge", "start", "the streams race in"),
                 ("tide.burst", "release", "start", "the yank"), ("tide.fall", "aftermath", "start", "the columns land")],
    "rogue_wave": [("tide.gather", "charge", "start", "the sea drawn in"),
                   ("tide.swell", "charge", "start", "the riser, cut on the release"),
                   ("tide.wave", "release", "start", "the break, with ult.boom"),
                   ("tide.roll", "loop-start", "", "0.85 s, the run"),
                   ("tide.wave", "last-pulse", "start", "the wave pitches over, with boom.heavy"),
                   ("tide.spout", "last-pulse", "start", "the columns"),
                   ("tide.fall", "aftermath", "start", "they land"), ("tide.wash", "aftermath", "start", "to 6.8 s")],
    "surf": [("tide.gather", "charge", "start", ""), ("tide.jet", "release", "peak", ""),
             ("tide.ride", "loop-start", "", "3 s"), ("tide.fall", "loop-end", "start", "the wave drops")],
}


def _hit(slot, vol=1.0, pitch=1.0, span=None, delay=0.0):
    """A hit layer (kit.H), cut after `span` seconds: a move that lands many pulses keeps each impact short so they
    never pile up."""
    layer = H(slot, vol, pitch, delay)
    layer["span"] = span
    return layer


def _level(r, scale):
    """Every layer of a recipe at `scale`: the balance stays as written, the scale (FIT below) keeps its offline mix
    (tools/sound_ear.py render: every option, game timing and levels) at a loud peak under 1.0."""
    for part in ("cast", "hit", "shot", "form", "layers"):
        for layer in r.get(part) or []:
            layer["vol"] = round(layer["vol"] * scale, 3)
    return r


# ------------------------------------------------------------------ the recipes (2026-11-10)
# Locked to PowerFX's `tide` (the water lab, what plays in the game). Every move has the same four roles: the water
# gathering through the wind-up, the release on the hit frame (a slosh of water peaking there, or the jet), the
# contact (a wet slap on the body, the burst where a shot lands), and the aftermath: what was thrown comes back down
# (the gush, the whip's body, the columns) on the frame the effect lands it, then drops. Times after the release are
# written from the clip's marker. boom.heavy sits only under the heavy beats, ult.boom once (the wave breaking).
RECIPES = {}
# the palm's gush bursts out along the arm on Hit (0.167) and lets go at about +0.15, landing by +0.4; a body hit
# drips for 0.6 s after (CombatFX elementOn)
for _i, _p in ((1, 1.04), (2, 0.97)):
    RECIPES[f"tide.m1.{_i}"] = recipe(
        f"Tide palm {_i} (M1 {_i})",
        cast=[L("tide.m1.swish", "Hit", "peak", 0.75, _p),
              L("tide.m1.drip", "Hit+0.2", "start", 0.3, _p, 0.6, 0.25)],
        hit=[_hit("tide.m1.hit", 0.8, _p, 1.0), _hit("tide.m1.drip", 0.25, _p + 0.1, 0.5, 0.15)])
# the sweep: a sheet of water flung right to left (Hit to +0.14), bursting at its far end, falling at +0.2
RECIPES["tide.m1.3"] = recipe(
    "Tide sweep (M1 3)",
    cast=[L("tide.m1.swish", "Hit", "peak", 0.75, 1.1),
          L("tide.whip", "Hit+0.14", "start", 0.35, 1.2, 0.4, 0.15),
          L("tide.m1.drip", "Hit+0.25", "start", 0.3, 1.1, 0.6, 0.25)],
    hit=[_hit("tide.m1.hit", 0.8, 1.1, 1.0), _hit("tide.m1.drip", 0.25, 1.2, 0.5, 0.15)])
# both palms (Hit 0.233): two gushes, a ground splash 6.5 studs ahead at +0.08 (it plays with or without a target),
# the water falling at about +0.15 and the ground left wet
RECIPES["tide.m1.4"] = recipe(
    "Tide finisher (M1 4)",
    cast=[L("tide.m1.swish", "Hit", "peak", 0.8, 0.9),
          L("tide.fall", "Hit+0.08", "start", 0.55, 1.1, 1.0, 0.4),
          L("tide.m1.drip", "Hit+0.3", "start", 0.3, 0.95, 1.0, 0.5)],
    hit=[_hit("tide.m1.fin", 0.75, 1.0, 1.2), H("boom.heavy", 0.35), _hit("tide.m1.drip", 0.25, 1.0, 0.6, 0.15)])
# Z: water drawn into the hand and streaming off it as it circles (0.02 to 0.27); the lash goes out and its tip
# cracks down three times: far left on Hit (the ground crown), across to the right on Crack2, back low on Crack3
# (the hardest); the whip sags (0.47) and its body splashes down at about 0.72, drops after
RECIPES["water_whip"] = recipe(
    "Water Whip (Z)",
    cast=[L("tide.gather", 0.02, "start", 0.5, 1.1, 0.26, 0.05),
          L("tide.m1.swish", "Hit", "peak", 0.6, 0.95),
          L("tide.whip", "Hit", "start", 0.8, 1.0, 0.5, 0.15),
          L("tide.whip", "Crack2", "start", 0.6, 1.12, 0.4, 0.12),
          L("tide.whip", "Crack3", "start", 0.75, 0.9, 0.6, 0.2),
          L("tide.fall", "Hit+0.42", "start", 0.45, 1.1, 0.9, 0.4),
          L("tide.m1.drip", "Hit+0.55", "start", 0.3, 1.0, 1.0, 0.5)],
    hit=[_hit("tide.m1.hit", 0.6, 1.05, 0.5), _hit("tide.m1.drip", 0.22, 1.1, 0.4, 0.15)])
# X: the ball swells between the palms (0.03 to 0.30); on Hit it leaves with a gush off the palm (the jet); it spins
# down its line shedding drops (the travel loop); where it lands it bursts: drops up and back, a crown, the one boom;
# the drops rain back from +0.3
RECIPES["tide_bolt"] = recipe(
    "Tide Bolt (X)",
    cast=[L("tide.gather", 0.03, "start", 0.55, 1.0, 0.27, 0.05),
          L("tide.jet", "Hit", "start", 0.8, 1.0, 0.9, 0.3)],
    travel="tide.flow",
    shot=[L("tide.burst", 0.0, "start", 0.9, 1.0, 1.6, 0.6),
          L("boom.heavy", 0.0, "start", 0.3),
          L("tide.m1.drip", 0.35, "start", 0.35, 0.95, 1.2, 0.6)],
    hit=[_hit("tide.m1.hit", 0.55, 0.95, 0.6)])
# C: on Take (0.183) three columns erupt at the cone's far edge and four streams race back along the ground into the
# hands (the pull); on Hit the hands splash and a whirl spins out at the feet (the yank); the columns collapse at 0.50
# and land at about 0.8
RECIPES["undertow"] = recipe(
    "Undertow (C)",
    cast=[L("tide.spout", "Take", "start", 0.6, 1.1, 0.7, 0.3),
          L("tide.pull", "Take+0.05", "start", 0.7, 1.0, 0.45, 0.1),
          L("tide.burst", "Hit", "start", 0.6, 1.15, 0.8, 0.3),
          L("tide.fall", "Hit+0.5", "start", 0.6, 0.95, 1.2, 0.5),
          L("tide.m1.drip", "Hit+0.65", "start", 0.3, 1.0, 1.0, 0.5)],
    hit=[_hit("tide.m1.hit", 0.6, 0.9, 0.6), _hit("tide.m1.drip", 0.22, 1.0, 0.4, 0.15)])
# V: the sea is drawn in round the feet (0.04) and the wave climbs in front of the caster (0.43 to Hit): the swell
# rises through the charge and is cut by the break; on Hit (1.0) the wave breaks forward over the one deep boom and
# runs its line (the roll, to Hit2); on Hit2 (1.833) it pitches over and collapses, a 20-stud column and two side
# columns go up; they come down at about 2.9; the foam washes back and hisses away to about 6.8
RECIPES["rogue_wave"] = recipe(
    "Rogue Wave (V, ultimate)",
    cast=[L("tide.gather", 0.04, "start", 0.45, 0.85, 0.5, 0.15),
          L("tide.swell", 0.1, "start", 0.6, 1.0, 0.9, 0.08),
          L("tide.wave", "Hit", "start", 0.95, 1.0, 2.2, 0.9),
          L("ult.boom", "Hit", "start", 0.8),
          L("tide.wave", "Hit2", "start", 0.8, 0.85, 2.5, 1.0),
          L("boom.heavy", "Hit2", "start", 0.4),
          L("tide.spout", "Hit2+0.05", "start", 0.5, 0.9, 1.0, 0.4),
          L("tide.wash", "Hit2+0.5", "start", 0.5, 1.0, 4.5, 2.0),
          L("tide.fall", "Hit2+1.05", "start", 0.6, 0.85, 1.5, 0.6)],
    loop=("tide.roll", "Hit", 0.85),
    hit=[_hit("tide.m1.fin", 0.45, 0.9, 0.6)])
# F: water wells up at the feet (0.08); on Ride the wave bursts up under them (a jet and a splash); the wake for the
# ride's 3 s (the bed); the wave drops at the end (3.25) and its trail falls
RECIPES["surf"] = recipe(
    "Surf (F)",
    cast=[L("tide.gather", 0.08, "start", 0.4, 1.2, 0.22, 0.05),
          L("tide.jet", "Ride", "start", 0.6, 1.1, 0.8, 0.3),
          L("tide.burst", "Ride", "start", 0.45, 1.2, 0.7, 0.3),
          L("tide.fall", "Ride+2.95", "start", 0.5, 1.1, 1.0, 0.4),
          L("tide.m1.drip", "Ride+3.1", "start", 0.3, 1.0, 0.9, 0.5)],
    loop=("tide.ride", "Ride", 3.0),
    hit=[_hit("tide.m1.hit", 0.6, 1.0, 0.6)])
EFFECTS = {}

# each recipe's level (_level), measured on the offline mix (tools/sound_ear.py render's own mix, every option): its
# loudest option's peak lands at 0.86 for M1 strikes, 0.93 for the finisher and the skills, 0.96 for the ultimate
FIT = {
    'tide.m1.1': 1.178,
    'tide.m1.2': 1.178,
    'tide.m1.3': 1.162,
    'tide.m1.4': 0.979,
    'water_whip': 1.134,
    'tide_bolt': 0.75,
    'undertow': 1.274,
    'rogue_wave': 0.828,
    'surf': 1.525,
}
for _k, _s in FIT.items():
    _level(RECIPES[_k] if _k in RECIPES else EFFECTS[_k], _s)

# ------------------------------------------------------------------ 2026-12-04: ElevenLabs takes, the Art's own module
# (the user: "overhaul the four starter ... powers ... and make sure the sounds and everything is perfect for the new 4
# and also do sand") Every slot above is one ElevenLabs take now (audio/eleven/manifest.json: its prompt, made once,
# 17 credits; shaped, uploaded and registered by tools/eleven_sfx.py), and the effects are Tide's own module
# (src/client/Fighting/Arts/Tide.luau). The recipes keep the server's beats they were written on (the hit frame and its
# pulses did not move); what the new effects changed is written here.
from arts.eleven import reprompt  # noqa: E402

SLOTS = reprompt(SLOTS)
