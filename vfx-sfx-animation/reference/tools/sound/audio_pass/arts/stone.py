"""Stone (earth, a Common Art whose sounds were rebuilt to the Arts' bar, the owner 2026-11-10: "make the sounds better
for these four just like you did with the other arts"): earth torn up out of the ground. The ground cracking under a
stamp, slabs bursting up, a boulder grinding out of the earth and its heavy whoosh through the air, rock smashing on
rock, a wall grinding up and slamming into place, the ground rumbling before the pillars and shattering under them,
and after every move the rocks that were thrown clattering down and settling. Never Meteor's explosions, never
Sand's hiss, never Lava's bubbling, never Lodestone's metal.

The effects are unchanged (PowerFX `stone`, the earth lab): only the sounds were rebuilt, on the effect's own beats.

Stone was a Phase 1 group: its pool "earth", its slots and its recipes moved here from slots.py and recipes.py (the
old rock_punch.*, boulder_toss.*, stone_wall.*, pillar_barrage.*, rock_surf.* slots are gone; stone.m1.* were picked
again). Its tab stays where it was on the board (recipes.GROUPS).
"""
from arts.common import DESIGNED
from kit import H, L, recipe

GROUP = "Stone"
ITEM = "stone"
IDENTITY = "earth"
LEVEL = {"gain": 1.3, "near": 16}

POOLS = {
    "earth": ["rock impact", "rock crash", "rock break", "rock smash", "stone impact", "boulder", "rock crumble",
              "earthquake", "rock slide", "rock scrape", "rubble", "debris", "ground impact", "stone slam",
              "rock burst", "gravel", "dirt impact", "rumble", "rock movement", "avalanche",
              # 2026-11-10: the Art-level pass
              "rock crack", "ground crack", "stone crack", "rock split", "rock shatter", "stone break",
              "boulder roll", "boulder impact", "boulder drop", "rock fall", "rockfall", "landslide",
              "rocks tumbling", "rock tumble", "rock debris", "rubble fall", "stone slab", "stone drag",
              "stone grind", "stone scrape", "rock grind", "ground rumble", "earth rumble", "tremor", "rock thud",
              "heavy stone drop", "stone drop", "pebbles", "gravel fall", "gravel scatter", "dirt debris",
              "dirt burst", "concrete break", "concrete smash", "rock hit", "rocks", "stone", "rock drop",
              "rock pile", "stones falling", "cliff", "quarry"],
    # the air a thrown boulder moves: the library's rock has none in it
    "earth_air": ["heavy whoosh", "whoosh heavy", "deep whoosh", "whoosh low", "whoosh by heavy", "rumbling whoosh",
                  "big whoosh", "whoosh thick", "slow whoosh", "whoosh pass by", "whoosh by", "large whoosh",
                  "whoosh rumble", "whoosh deep"],
}
SOURCE = {
    "earth": ["rock", "stone", "boulder", "rubble", "debris", "gravel", "dirt", "shale", "earth", "ground",
              "concrete", "brick", "landslide", "avalanche", "cliff", "pebble", "crumbl", "quake", "cement", "slab",
              "granite", "masonry", "quarry", "tremor"],
    "earth_air": ["whoosh", "pass by", "swoosh"],
}
DENY = {
    "earth": DESIGNED + ["pig", "water", "fire", "glass", "metal", "wood", "ice", "camera", "basketball",
                         "baseball", "soccer", "ball", "bat", "grounder", "grounders", "rubber", "wheel", "shovel",
                         "pan", "tire", "interior", "muffled", "explosion", "explosive", "explode", "mortar",
                         "snow", "mud", "sand", "silt", "footsteps", "footstep", "walk", "walking", "boots",
                         "horse", "bowling", "marble", "marbles", "dice", "pottery", "ceramic", "plate", "coffin",
                         "thunder", "lava", "bulldozer", "tractor", "excavator", "digger", "drill", "jackhammer",
                         "hammer", "chisel", "saw", "machine", "crusher", "conveyor", "dump", "cart", "wagon",
                         "skip", "skipping", "throw into water", "splash", "pond", "lake", "river", "rain",
                         "kick", "kicks", "roll skip", "light", "small", "tiny", "distant", "bag", "bucket",
                         "box", "jar", "tumbler", "rake", "sweep", "broom", "sifting", "sift", "pour", "pouring",
                         "statue", "wind", "pan", "golf", "tennis", "cricket", "hockey", "skate", "bike",
                         "steps", "running", "run", "jog", "hike", "hiking", "climb", "climbing", "cave"],
    "earth_air": DESIGNED + ["time", "travel", "synth", "missile", "phasey", "buzzy", "shark", "animal", "super",
                             "jet", "sci", "fi", "water", "cloth", "sword", "rope", "stick", "fingers", "model",
                             "amateur", "fire", "fireball", "flame", "searing", "scorch", "scorching", "rocket",
                             "flare", "ice", "glass", "metal", "metallic", "lung", "breathy", "arrow", "whip",
                             "whipping", "suction", "suck", "reverse", "reversed", "backwards", "thin", "high",
                             "light", "small", "quick", "swish", "explosion", "slam", "punch", "punches",
                             "ascending", "rising", "hissing", "howling", "wind", "eerie", "atmosphere", "bell",
                             "ring", "creak", "saw", "fan", "spin", "spinning", "phased", "flanging", "fiery",
                             "thunder", "radio", "door", "doors", "pan", "atomic", "hang", "glider", "fabric", "squid", "pod",
                             "ringy", "tugboat", "boat", "bubble", "liquid", "maggot", "rake", "static", "sandy", "flashback",
                             "doppler", "crackly", "dull"],
}
# (a heavy whoosh has no rock in it: it is scored against its own prompt and the base negatives only)
NOT = {"earth_air": ["water", "ice", "metal"]}

SLOTS = {
    # M1: the rock fist's heavy swing peaking on Hit, the rocks it throws clattering down, rock cracking on the body
    "stone.m1.swish": ("whoosh", "earth_air", "a short heavy whoosh of something big swinging past",
                       {"noise": 0.2, "events": 2, "len": (0.15, 1.2)}),
    "stone.m1.grit": ("tail", "earth", "pebbles and grit pattering down onto the ground",
                      {"noise": 0.5, "events": 30, "need": ["pebble", "gravel", "debris", "tumble", "rattle",
                                                            "sprinkl", "rocks"]}),
    "stone.m1.hit": ("impact", "earth", "a rock smashing hard against something with a sharp crack",
                     {"noise": 0.2, "events": 3, "len": (0.08, 1.2), "first": True,
                      "need": ["rock", "stone", "shale", "boulder"]}),
    "stone.m1.fin": ("impact", "earth", "a big rock smashing and crumbling apart",
                     {"noise": 0.3, "events": 5, "need": ["rock impact", "rock drop", "rocks drop", "smash",
                                                          "break", "hits", "crack", "burst", "crumbl", "boulder"]}),
    # the Art's own roles: the ground cracking under a stamp, a slab bursting up, rocks coming to rest
    "stone.crack": ("impact", "earth", "the ground cracking open with a sharp loud crack of rock",
                    {"noise": 0.2, "events": 4, "need": ["crack", "break", "split", "shatter", "snap", "shale"]}),
    "stone.burst": ("impact", "earth", "a slab of rock bursting up out of the ground and breaking",
                    {"noise": 0.3, "events": 5, "need": ["burst", "break", "smash", "shatter", "rock impact",
                                                         "rock drop", "hits", "cracks"]}),
    "stone.settle": ("cast", "earth", "loose rocks clattering down and coming to rest",
                     {"noise": 0.5, "events": 40, "need": ["tumble", "rattle", "debris", "rubble", "pile", "loose",
                                                           "fall", "pebble", "gravel", "rocks"]}),
    # the boulder: ripped out, thrown, smashed
    "stone.rip": ("cast", "earth", "a boulder ripped out of the ground with grinding and rumbling",
                  {"noise": 0.6, "events": 20, "need": ["scrape", "movement", "grind", "drag", "rumble"]}),
    "stone.throw": ("whoosh", "earth_air", "a heavy deep whoosh of a huge object flying past",
                    {"noise": 0.3, "events": 2, "len": (0.3, 2.5)}),
    "stone.smash": ("impact", "earth", "a huge boulder crashing down and breaking apart",
                    {"noise": 0.3, "events": 6, "len": (0.3, 5.0), "need": ["boulder", "rock drop", "rocks drop",
                                                                            "crash", "smash", "big rock"]}),
    # the wall: grinding up, slamming into place
    "stone.grind": ("cast", "earth", "heavy stone grinding and scraping as a wall rises out of the ground",
                    {"noise": 0.7, "events": 30, "need": ["scrape", "movement", "grind", "drag"]}),
    "stone.slam": ("impact", "earth", "a heavy stone slab slamming into place with a deep thud",
                   {"noise": 0.2, "events": 3, "need": ["drop", "slam", "slab", "thud", "block", "big rock",
                                                        "hits dirt", "hit dirt"]}),
    # the ultimate: the rumble under the charge, the ground shattering, the rubble after
    "stone.rumble": ("cast", "earth", "the ground rumbling and shaking in an earthquake",
                     {"noise": 0.9, "events": 60, "need": ["earthquake", "rumble", "quake", "tremor", "avalanche"]}),
    "stone.quake": ("crash", "earth", "the ground shattering in an earthquake, a deep crash of breaking rock",
                    {"noise": 0.5, "events": 12, "need": ["earthquake", "avalanche", "crash", "collapse", "slide",
                                                          "cracking"]}),
    "stone.rubble": ("after", "earth", "rocks and rubble tumbling down and settling after a collapse",
                     {"need": ["debris", "rubble", "rocks", "tumble", "fall", "avalanche", "slide", "rattle"]}),
    # the surfing slab
    "stone.slide": ("loop", "earth", "a rock slab sliding fast over gravel, grinding"),
}

DRAFT = {
    "stone.m1.1-3": [("stone.m1.swish", "release", "peak", "pitches 1.04, 0.97, 0.92"),
                     ("stone.m1.grit", "aftermath", "start", "the thrown rocks land, release + 0.25"),
                     ("stone.m1.hit", "impact", "start", "then the stones off the body")],
    "stone.m1.4": [("stone.m1.swish", "release", "peak", "pitch 0.88"),
                   ("stone.burst", "release", "start", "three slabs"),
                   ("stone.m1.hit", "aftermath", "start", "the thrown rock shatters, + 0.18"),
                   ("stone.m1.fin", "impact", "start", ""), ("boom.heavy", "impact", "start", "0.35")],
    "rock_punch": [("stone.crack", "charge", "start", "the stamp"), ("stone.m1.swish", "release", "peak", ""),
                   ("stone.m1.fin", "release", "start", "the fist smashes the rock"),
                   ("stone.burst", "aftermath", "start", "the rock shatters 11 studs out and a spike erupts, + 0.16"),
                   ("stone.settle", "aftermath", "start", "")],
    "boulder_toss": [("stone.crack", "charge", "start", "Lift"), ("stone.rip", "charge", "start", ""),
                     ("stone.throw", "release", "peak", ""), ("stone.smash", "land", "start", "with boom.heavy"),
                     ("stone.burst", "land", "start", "the crater ring, + 0.14"), ("stone.settle", "land", "start", "")],
    "stone_wall": [("stone.crack", "charge", "start", "the stamp"), ("stone.grind", "release", "start", "the rise"),
                   ("stone.slam", "release", "start", "all up at + 0.18, with boom.heavy"),
                   ("stone.grind", "loop-end", "start", "the wall sinks at + 4.0"),
                   ("stone.settle", "loop-end", "start", "")],
    "pillar_barrage": [("stone.rumble", "charge", "start", "the riser, cut on the stamp"),
                       ("stone.crack", "charge", "start", "three spikes"),
                       ("stone.quake", "release", "start", "the stamp"),
                       ("stone.burst", "pulse", "start", "a pillar per pulse, each lower; ult.boom under the first"),
                       ("stone.smash", "last-pulse", "start", "the tallest, with boom.heavy"),
                       ("stone.grind", "aftermath", "start", "the pillars sink"),
                       ("stone.rubble", "aftermath", "start", "to 5.5 s")],
    "rock_surf": [("stone.crack", "charge", "start", "the stamp"), ("stone.burst", "release", "start", "the slab"),
                  ("stone.slide", "loop-start", "", "3 s"), ("stone.m1.fin", "loop-end", "start", "the slab breaks")],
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
# Locked to PowerFX's `stone` (the earth lab, what plays in the game). Every move has the same four roles: the ground
# cracking under the stamp in the wind-up, the release on the hit frame (the heavy swing peaking there, the slab or
# pillar bursting up), the contact (rock cracking on the body, the boulder smashing where it lands), and the
# aftermath: every rock that was thrown clatters down and settles, risen stone grinds back into the ground. Times
# after the release are written from the clip's marker. boom.heavy sits only under the heavy beats, ult.boom once
# (the first pillar).
RECIPES = {}
# the rock fist's blast throws four big rocks down the arm's line on Hit (0.167); they land and clatter from about
# +0.25; a body hit throws stones off the fighter that clatter down 0.3 s later (CombatFX elementOn)
for _i, _p in ((1, 1.04), (2, 0.97)):
    RECIPES[f"stone.m1.{_i}"] = recipe(
        f"Stone fist {_i} (M1 {_i})",
        cast=[L("stone.m1.swish", "Hit", "peak", 0.7, _p),
              L("stone.m1.grit", "Hit+0.25", "start", 0.3, _p, 0.6, 0.25)],
        hit=[_hit("stone.m1.hit", 0.8, _p, 0.8), _hit("stone.m1.grit", 0.25, _p + 0.1, 0.5, 0.3)])
# the hammer: the ground cracks 1.6 studs ahead on Hit and a spike of rock bursts up out of it
RECIPES["stone.m1.3"] = recipe(
    "Stone hammer (M1 3)",
    cast=[L("stone.m1.swish", "Hit", "peak", 0.7, 0.92),
          L("stone.crack", "Hit", "start", 0.5, 1.15, 0.5, 0.15),
          L("stone.m1.grit", "Hit+0.25", "start", 0.3, 0.95, 0.6, 0.25)],
    hit=[_hit("stone.m1.hit", 0.8, 0.92, 0.8), _hit("stone.m1.grit", 0.25, 1.0, 0.5, 0.3)])
# both palms (Hit 0.233): the ground cracks and three slabs burst up in a row (+0, +0.04, +0.08) over the one boom;
# the rock they throw shatters 7 studs out at +0.18; debris settles
RECIPES["stone.m1.4"] = recipe(
    "Stone finisher (M1 4)",
    cast=[L("stone.m1.swish", "Hit", "peak", 0.75, 0.88),
          L("stone.burst", "Hit", "start", 0.7, 0.95, 1.0, 0.4),
          L("stone.m1.hit", "Hit+0.18", "start", 0.45, 0.9, 0.6, 0.2),
          L("stone.settle", "Hit+0.3", "start", 0.35, 1.0, 1.0, 0.5)],
    hit=[_hit("stone.m1.fin", 0.75, 1.0, 1.2), H("boom.heavy", 0.35)])
# Z: on Stomp (0.233) the ground cracks under the foot and a rock rips up out of it; on Hit (0.30) the fist smashes
# it (it plays with or without a target) and a 3-stud rock flies 11 studs, shattering at +0.16 where a spike of rock
# erupts; debris settles to about 1.5
RECIPES["rock_punch"] = recipe(
    "Rock Punch (Z)",
    cast=[L("stone.crack", "Stomp", "start", 0.65, 1.1, 0.4, 0.1),
          L("stone.m1.swish", "Hit", "peak", 0.6, 0.9),
          L("stone.m1.fin", "Hit", "start", 0.8, 1.05, 0.9, 0.3),
          L("stone.burst", "Hit+0.16", "start", 0.6, 0.9, 1.0, 0.4),
          L("stone.settle", "Hit+0.4", "start", 0.35, 1.0, 1.2, 0.6)],
    hit=[_hit("stone.m1.hit", 0.6, 0.9, 0.6), H("boom.heavy", 0.35)])
# X: on Lift (0.133) the ground cracks and the boulder grinds up into the hands (0.1 s, then held); on Hit it is
# shoved off with a heavy whoosh; where it lands it smashes apart over the one boom, a crater ring of rocks jumps up
# at +0.14, the column of rocks it threw comes down from +0.3 and everything settles
RECIPES["boulder_toss"] = recipe(
    "Boulder Toss (X)",
    cast=[L("stone.crack", "Lift", "start", 0.55, 1.0, 0.4, 0.1),
          L("stone.rip", "Lift", "start", 0.7, 1.0, 0.2, 0.06),
          L("stone.throw", "Hit", "peak", 0.8, 0.9)],
    shot=[L("stone.smash", 0.0, "start", 0.9, 1.0, 2.0, 0.8),
          L("boom.heavy", 0.0, "start", 0.4),
          L("stone.burst", 0.14, "start", 0.4, 0.85, 0.8, 0.3),
          L("stone.settle", 0.4, "start", 0.4, 0.95, 1.6, 0.8)],
    hit=[_hit("stone.m1.hit", 0.5, 0.85, 0.6)])
# C: the stamp cracks the ground on Stomp (0.267); on Hit seven slabs grind up one after another and are all up at
# +0.18 (the slam, over a low boom); pebbles patter off it; at +4.0 the wall grinds back down and its debris settles
RECIPES["stone_wall"] = recipe(
    "Stone Wall (C)",
    cast=[L("stone.crack", "Stomp", "start", 0.6, 0.95, 0.4, 0.1),
          L("stone.grind", "Hit", "start", 0.75, 1.0, 0.3, 0.08),
          L("stone.slam", "Hit+0.18", "start", 0.9, 1.0, 1.2, 0.5),
          L("boom.heavy", "Hit+0.18", "start", 0.3),
          L("stone.m1.grit", "Hit+0.35", "start", 0.3, 1.0, 0.9, 0.4),
          L("stone.grind", "Hit+4.0", "start", 0.55, 0.85, 0.5, 0.15),
          L("stone.settle", "Hit+4.2", "start", 0.4, 0.9, 1.4, 0.7)],
    hit=[_hit("stone.m1.hit", 0.6, 0.9, 0.6)])
# V: the ground rumbles through the charge (the riser, cut on the stamp) and three small spikes jab up (0.62, 0.72,
# 0.80, each lower); on Stomp (0.867) the ground shatters; six pillars erupt down the line on the move's pulses
# (1.1 to 1.6, each taller and lower in pitch; two rock families take turns so no sound stacks past three copies),
# the first over the one deep boom, the sixth the tallest over a low boom; from 1.94 they grind back down; rubble
# tumbles and settles to about 5.5
RECIPES["pillar_barrage"] = recipe(
    "Pillar Barrage (V, ultimate)",
    cast=[L("stone.rumble", 0.04, "start", 0.6, 1.0, 0.83, 0.08),
          L("stone.crack", 0.62, "start", 0.4, 1.25, 0.25, 0.08),
          L("stone.crack", 0.72, "start", 0.45, 1.15, 0.25, 0.08),
          L("stone.crack", 0.80, "start", 0.5, 1.05, 0.25, 0.08),
          L("stone.quake", "Stomp", "start", 0.85, 1.0, 1.6, 0.7),
          L("stone.burst", "Hit+0.1", "start", 0.7, 1.1, 0.5, 0.2),
          L("ult.boom", "Hit+0.1", "start", 0.8),
          L("stone.m1.fin", "Hit+0.2", "start", 0.65, 1.04, 0.5, 0.2),
          L("stone.burst", "Hit+0.3", "start", 0.7, 0.98, 0.5, 0.2),
          L("stone.m1.fin", "Hit+0.4", "start", 0.7, 0.92, 0.5, 0.2),
          L("stone.burst", "Hit+0.5", "start", 0.75, 0.86, 0.5, 0.2),
          L("stone.smash", "Hit+0.6", "start", 0.85, 0.85, 1.4, 0.6),
          L("boom.heavy", "Hit+0.6", "start", 0.4),
          L("stone.grind", "Hit+0.95", "start", 0.5, 0.8, 0.7, 0.3),
          L("stone.rubble", "Hit+1.0", "start", 0.55, 1.0, 3.5, 1.5)],
    hit=[_hit("stone.m1.hit", 0.45, 0.9, 0.4)])
# F: the stamp cracks the ground on Stomp; the slab bursts up under the feet on Ride; it grinds over the ground for
# the ride's 3 s (the bed); at the end it breaks apart and its rocks settle
RECIPES["rock_surf"] = recipe(
    "Rock Surf (F)",
    cast=[L("stone.crack", "Stomp", "start", 0.55, 1.1, 0.4, 0.1),
          L("stone.burst", "Ride", "start", 0.6, 1.1, 0.7, 0.3),
          L("stone.m1.fin", "Ride+3.0", "start", 0.5, 1.1, 0.8, 0.3),
          L("stone.settle", "Ride+3.1", "start", 0.35, 1.0, 1.4, 0.7)],
    loop=("stone.slide", "Ride", 3.0),
    hit=[_hit("stone.m1.hit", 0.6, 1.0, 0.6)])
EFFECTS = {}

# each recipe's level (_level), measured on the offline mix (tools/sound_ear.py render's own mix, every option): its
# loudest option's peak lands at 0.86 for M1 strikes, 0.93 for the finisher and the skills, 0.96 for the ultimate
FIT = {
    'stone.m1.1': 0.811,
    'stone.m1.2': 0.811,
    'stone.m1.3': 0.632,
    'stone.m1.4': 0.756,
    'rock_punch': 0.809,
    'boulder_toss': 0.894,
    'stone_wall': 0.969,
    'pillar_barrage': 0.662,
    'rock_surf': 0.861,
}
for _k, _s in FIT.items():
    _level(RECIPES[_k] if _k in RECIPES else EFFECTS[_k], _s)

# ------------------------------------------------------------------ 2026-12-04: ElevenLabs takes, the Art's own module
# (the user: "overhaul the four starter ... powers ... and make sure the sounds and everything is perfect for the new 4
# and also do sand") Every slot above is one ElevenLabs take now (audio/eleven/manifest.json: its prompt, made once,
# 17 credits; shaped, uploaded and registered by tools/eleven_sfx.py), and the effects are Stone's own module
# (src/client/Fighting/Arts/Stone.luau). The recipes keep the server's beats they were written on (the hit frame and its
# pulses did not move); what the new effects changed is written here.
from arts.eleven import reprompt  # noqa: E402

SLOTS = reprompt(SLOTS)
