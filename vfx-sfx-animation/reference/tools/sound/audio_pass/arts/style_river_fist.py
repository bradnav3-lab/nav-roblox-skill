"""Sounds for the River Fist style (the styles and ranged overhaul, 2026-11-12;
docs/STYLES_RANGED_OVERHAUL.md section 7, docs/styles/river_fist.md): flowing counters, push hands. A body technique
first: the soft quick whoosh of an arm sweeping round, an open palm slapping a body. Then what a Rare style adds,
its element: a slosh of water flung off the hand on the release, a small splash on the body, water turning between
the palms, a current sucked in, and after every skill the drops it threw pattering back down.

Small, close water: a handful, a bowl, a bucket at most. Never the Tide Art's waves, jets, geysers and surf
(arts/tide.py), never the Tidebreaker's sea (arts/blade_greatsword.py), and never their takes. The style has its own
pools; `select` keeps takes exclusive and keeps another group's small title families out.
"""
from arts.common import DESIGNED
from kit import H, L, recipe

GROUP = "River Fist"
ITEM = "style_river_fist"
# (what a mix must be heard as: the water. A palm on a body is its other half, and `rf_body` takes are picked as "not
# water", so the body pool cannot be the yardstick for a mix that is meant to splash.)
IDENTITY = "rf_water"
LEVEL = {"gain": 1.3, "near": 16}

POOLS = {
    # open palms landing on a body
    "rf_body": ["slap", "face slap", "body slap", "hand slap", "skin slap", "palm slap", "open hand slap",
                "slap hit", "hard slap", "chest slap", "palm strike", "palm hit", "smack", "body smack",
                "body hit", "body impact", "chest hit", "body blow", "punch", "punch impact", "punch thud",
                "martial arts hit", "body thud", "shove", "push hit"],
    # an arm and a sleeve through the air
    "rf_swing": ["cloth whoosh", "arm swing", "sleeve whoosh", "robe whoosh", "martial arts whoosh",
                 "kung fu whoosh", "soft whoosh", "whoosh soft", "swish", "cloth swish", "swing whoosh",
                 "body whoosh", "punch whoosh", "air punch", "kick whoosh", "fast whoosh", "small fast whoosh",
                 "whoosh fast", "hit whoosh", "throw whoosh", "whoosh heavy punches", "swish med punches"],
    # the element: a handful, a bowl, a bucket of water
    "rf_water": ["water slosh", "slosh", "water sloshing", "water swish", "water swirl", "water stir",
                 "hand in water", "water hand", "water movement", "water movement hand", "small splash",
                 "splash small", "water splash small", "quick splash", "short splash", "water splat",
                 "water splatter", "water throw", "water toss", "thrown water", "bucket splash",
                 "bucket water", "bucket of water", "water bucket throw", "water dump", "water slap",
                 "wet slap", "wet smack", "wet hit", "puddle splash", "puddle", "water drops",
                 "water drip", "water dripping", "drips", "dripping", "water dribble", "water patter",
                 "drops on ground", "water spatter", "water pour", "water suck", "water drain",
                 "water gurgle", "water rush short", "water whoosh", "water splash", "splash"],
}
SOURCE = {
    "rf_body": ["slap", "smack", "palm", "hand", "punch", "hit", "body", "chest", "thud", "blow", "shove", "fight",
                "strike"],
    "rf_swing": ["whoosh", "swish", "swoosh", "swing", "punch", "kick", "cloth", "sleeve", "robe"],
    "rf_water": ["water", "splash", "slosh", "drip", "drop", "puddle", "bucket", "liquid", "wet", "pour", "spatter",
                 "splat", "dribbl", "swirl", "gurgl"],
}
_JUNK = DESIGNED + ["helicopter", "saw", "chainsaw", "baseball", "golf", "soccer", "tennis", "hockey", "rocket",
                    "thruster", "jet", "bomb", "fireworks", "firework", "thunder", "piano", "guitar", "drum",
                    "church", "clock", "door", "doors", "window", "kitchen", "cooking", "blood", "gore", "bones",
                    "skull", "vomit", "monster", "creature", "zombie", "dragon", "doppler", "static", "machine",
                    "balloon", "bubble", "bubbles"]
DENY = {
    "rf_body": _JUNK + ["water", "splash", "wet", "mud", "fire", "flame", "ice", "snow", "metal", "sword",
                        "blade", "knife", "glass", "wood", "wooden", "rock", "stone", "dirt", "gravel", "sand",
                        "fall", "falls", "falling", "collapse", "drop", "drops", "dropping", "footstep",
                        "footsteps", "jump", "land", "landing", "stairs", "floor", "ground", "wall", "table",
                        "pillow", "bed", "couch", "chair", "box", "cardboard", "paper", "cloth", "bag", "sack",
                        "ball", "bat", "club", "whip", "whoosh", "swish", "swoosh", "swing", "air", "wind",
                        "explosion", "blast", "boom", "squish", "squishy", "splat", "slime", "goo", "meat",
                        "vegetable", "fruit", "melon", "cabbage", "celery", "egg", "bass", "kick drum", "snare",
                        "soft", "light", "tiny", "distant", "muffled", "reverb", "echo", "slow", "long", "fish",
                        "butt", "bottom", "spank", "spanking", "knee", "thigh", "leg", "clap", "claps",
                        "clapping", "high five", "book", "leather", "belt", "rubber", "plastic", "mosquito",
                        "fly", "bug", "stick", "ruler", "towel", "flip", "flop", "sandal", "shoe", "handshake",
                        "homey", "waterbed", "ham", "kicks", "kick", "cheek", "face", "dominoes", "log", "grab"],
    "rf_swing": _JUNK + ["water", "wet", "fire", "flame", "ice", "frost", "metal", "sword", "blade", "knife",
                         "arrow", "spear", "rock", "glass", "magic", "wind", "storm", "rumble", "rumbling",
                         "explosion", "blast", "boom", "suck", "suction", "reverse", "rising", "ascending",
                         "long", "slow", "low", "deep", "giant", "huge", "big", "underwater", "whistling",
                         "whistle", "rake", "transition", "impact", "hit", "thud", "crack", "body fall",
                         "car", "pass", "by", "bys", "rope", "whip", "chain", "fishing", "bamboo", "golf",
                         "flag", "sail", "tent", "parachute", "sheet", "blanket", "towel", "rip", "tear",
                         # a thin stick is not an arm in a sleeve
                         "ruler", "cord", "dowel", "wood", "wooden", "paddle", "stick", "cane", "fingers",
                         "sucking", "wire", "cable", "antenna", "rod", "racquet", "badminton", "jump"],
    # everything the big water is, and everything a tap, a boat or an animal is
    "rf_water": DESIGNED + ["wave", "waves", "ocean", "sea", "surf", "geyser", "waterfall", "rapids", "torrent",
                            "flood", "river", "stream", "creek", "brook", "lake", "shore", "beach", "tide",
                            "tidal", "whirlpool", "jet", "blast", "explosion", "cannon", "huge", "giant",
                            "massive", "big", "large", "heavy", "deep", "underwater", "bubble", "bubbles",
                            "boat", "ship", "ferry", "kayak", "canoe", "paddle", "oar", "rowing", "harbor",
                            "dock", "rain", "raining", "storm", "thunder", "gutter", "roof", "shower", "toilet",
                            "flush", "urinal", "sink", "faucet", "tap", "bath", "bathing", "bathtub", "tub",
                            "dish", "dishes", "washing", "dishwasher", "machine", "pump", "hose", "sprinkler",
                            "fountain", "aquarium", "tank", "pig", "fish", "dog", "horse", "duck", "frog",
                            "dolphin", "dolphins", "whale", "penguin", "penguins", "seal", "swim", "swimming",
                            "dive", "diving", "pool", "jacuzzi", "ice", "snow", "boil", "boiling", "steam",
                            "fire", "lava", "mud", "muddy", "swamp", "slime", "goo", "squish", "squishy",
                            "blood", "gore", "vomit", "spit", "drinking", "gargle", "mouth", "gulp", "swigs",
                            "bottle", "glass", "cup", "can", "jug", "kettle", "tea", "coffee", "wine", "beer",
                            "soda", "pop", "fizz", "oil", "gasoline", "acid", "paint", "rock", "rocks", "stone",
                            "metal", "pipe", "pvc", "sewer", "cave", "eerie", "interior", "distant", "muffled",
                            "footsteps", "footstep", "walk", "walking", "wading", "run", "running", "car",
                            "tire", "tires", "truck", "drive", "mop", "sponge", "cloth", "towel", "laundry",
                            "balloon", "bloop", "bloops", "glug", "glugs", "pee", "urine", "cooking", "kitchen",
                            "soup", "noodle", "egg", "fruit", "melon", "wheel", "mill", "leaf", "sand",
                            # the Tide Art's whip is the library's rope in water; and what only shares a word
                            "rope", "logs", "log", "boards", "seahorse", "farts", "fart", "milk", "carafe",
                            "waterbed", "bed", "hammer", "fin", "hull", "shoes", "shoe", "stomps", "stomp",
                            "tunnel", "bathroom", "door", "iron", "pan", "ceramic", "tin", "bowl", "filled",
                            "plops", "plop", "jungle", "forest", "drum", "punch"],
}
NOT = {
    "rf_body": ["water", "fire", "ice", "metal"],
    "rf_swing": ["water", "fire", "metal", "ice"],
    "rf_water": ["fire", "earth", "ice", "metal"],
}
# (an open hand on skin is a hard transient, which CLAP also hears as a gunshot; the titles rule that out)
DROP_NEG = {"rf_body": ["a gunshot"]}
GENERIC = {"rf_water": "the sound of open hand slaps hitting a body with splashes of water"}

SLOTS = {
    # the body technique
    "rf.sweep": ("whoosh", "rf_swing", "a soft quick whoosh of an arm sweeping round through the air",
                 {"noise": 0.15, "len": (0.1, 1.2), "first": True}),
    "rf.heave": ("whoosh", "rf_swing", "a heavy whoosh of both arms swinging hard through the air",
                 {"noise": 0.15, "len": (0.15, 1.6)}),
    "rf.slap": ("impact", "rf_body", "an open palm slapping hard against a body",
                {"noise": 0.15, "events": 3, "len": (0.06, 1.2), "first": True,
                 "need": ["slap", "slaps", "slappy", "palm", "smack"]}),
    "rf.thump": ("impact", "rf_body", "a heavy palm strike thudding into a chest",
                 {"noise": 0.15, "events": 3, "len": (0.08, 1.6)}),
    # the element (Rare): small close water
    "rf.slosh": ("whoosh", "rf_water", "a quick slosh of water flung off a hand through the air",
                 {"noise": 0.3, "events": 3, "len": (0.12, 1.5), "takes": 2}),
    "rf.splash": ("impact", "rf_water", "a small sharp splash of thrown water slapping against a body",
                  {"noise": 0.3, "events": 4, "len": (0.08, 2.0), "takes": 2}),
    "rf.burst": ("impact", "rf_water", "a bucket of water thrown out hard, bursting in a splash",
                 {"noise": 0.4, "events": 5, "len": (0.2, 3.0), "takes": 2}),
    "rf.gather": ("cast", "rf_water", "water swirling and sloshing round and round in a bowl",
                  {"noise": 0.6, "events": 20, "takes": 2, "share": True,
                   "need": ["slosh", "swirl", "shake", "stir", "movement", "lapping"]}),
    "rf.pull": ("cast", "rf_water", "water rushing and being sucked in fast with a gurgle",
                {"noise": 0.9, "events": 40, "takes": 2, "share": True,
                 "need": ["drain", "gurgl", "suck", "rush", "pour", "slosh", "movement"]}),
    "rf.patter": ("cast", "rf_water", "drops of water pattering down onto the ground",
                  {"noise": 0.8, "events": 60, "takes": 2, "share": True,
                   "need": ["dribbl", "splatter", "spatter", "trickle", "runoff", "patter", "drip", "drops"]}),
}


def _hit(slot, vol=1.0, pitch=1.0, span=None, delay=0.0):
    """A hit layer (kit.H), cut after `span` seconds."""
    layer = H(slot, vol, pitch, delay)
    layer["span"] = span
    return layer


def _level(r, scale):
    """Every layer of a recipe at `scale`: the balance stays as written, the scale (FIT below) keeps its offline mix
    (tools/sound_ear.py render: every option, game timing and levels) at a loud peak under 1.0."""
    for part in ("cast", "hit"):
        for layer in r.get(part) or []:
            layer["vol"] = round(layer["vol"] * scale, 3)
    return r


# ------------------------------------------------------------------ the recipes (2026-11-12)
# Locked to src/client/Styles/RiverFist.luau and the style's own clips (art/anim/c_style_river_fist.py). Three roles
# meet on the contact frame: the arm's whoosh peaking on Hit, the water it throws sloshing off with it, and the open
# palm on the body with a small splash. Each chain hit has its own pitch. Skills add water turning on the palms
# through the wind-up and, after the release, the drops it threw pattering back down.
RECIPES = {}
# the chain: the left palm across, the right palm scooping up, the left palm round from behind (Hit 0.167 each)
for _i, _name, _p, _sw in ((1, "Palm across", 1.08, 0.7), (2, "Rising palm", 1.0, 0.75), (3, "Round palm", 0.93, 0.8)):
    RECIPES[f"river_fist.m1.{_i}"] = recipe(
        f"{_name} (M1 {_i})",
        cast=[L("rf.sweep", "Hit", "peak", _sw, _p),
              L("rf.slosh", "Hit", "peak", 0.5, round(_p * 1.05, 2), 0.5, 0.2)],
        hit=[_hit("rf.slap", 0.85, _p, 0.6), _hit("rf.splash", 0.45, round(_p * 1.05, 2), 0.5, 0.02)])
# the finisher, both palms pushed through (Hit 0.233): a heavier whoosh, a bigger slosh as the two ribbons close
# into a ring, the palms landing over a low boom; the water it threw patters down for a second
RECIPES["river_fist.m1.4"] = recipe(
    "Double palm finisher (M1 4)",
    cast=[L("rf.heave", "Hit", "peak", 0.8, 1.0),
          L("rf.slosh", "Hit", "peak", 0.6, 0.9, 0.6, 0.25),
          L("rf.patter", "Hit+0.3", "start", 0.3, 1.0, 1.0, 0.5)],
    hit=[_hit("rf.thump", 0.9, 1.0, 0.8), _hit("rf.splash", 0.5, 0.9, 0.6, 0.02), H("boom.heavy", 0.3)])
# Z: water comes up to the palms (0.03 to 0.30) and turns between them as a wheel for the counter window (Hit 0.30
# to 0.80): one bed of water swirling round, quiet, waiting. When the window shuts the wheel is let fall (drops
# pattering to about 2.0). A caught blow is the hit: the wheel snapping out (a bucket's burst), the palm on the body
# and the one deep boom.
RECIPES["push_hands"] = recipe(
    "Push Hands (Z)",
    cast=[L("rf.gather", 0.03, "start", 0.55, 1.0, 0.8, 0.2),
          L("rf.patter", "Hit+0.5", "start", 0.35, 1.0, 1.2, 0.6)],
    hit=[_hit("rf.burst", 0.9, 1.05, 0.9), _hit("rf.thump", 0.8, 0.95, 0.7, 0.05), H("boom.heavy", 0.35)])
# X: both palms carry water through the catch (0.03 to 0.30); the arms heave round on Hit as the spiral winds out;
# its far end lets go at Hit + 0.1 (the burst); the throw lands over the one boom; the line of the throw is left wet
# with drops falling to about 2.4
RECIPES["redirect_throw"] = recipe(
    "Redirect Throw (X)",
    cast=[L("rf.gather", 0.03, "start", 0.45, 1.1, 0.27, 0.06),
          L("rf.heave", "Hit", "peak", 0.85, 0.95),
          L("rf.burst", "Hit+0.1", "start", 0.75, 1.0, 1.0, 0.4),
          L("rf.patter", "Hit+0.35", "start", 0.4, 1.0, 1.8, 0.9)],
    hit=[_hit("rf.thump", 1.0, 0.95, 0.8), H("boom.heavy", 0.4)])
# C: the palm goes out (0.03 to 0.30); on Hit the cone's water stands up and runs back into the hand (the pull,
# 0.30 to 0.85); what it drew in is let fall at the feet at Hit + 0.66 (the burst); drops patter to about 3.0. The
# soaked target: a splash and the palm's slap over the one boom.
RECIPES["current_palm"] = recipe(
    "Current Palm (C)",
    cast=[L("rf.gather", 0.03, "start", 0.4, 1.15, 0.27, 0.06),
          L("rf.pull", "Hit", "start", 0.85, 1.0, 0.62, 0.15),
          L("rf.burst", "Hit+0.66", "start", 0.7, 0.95, 1.0, 0.4),
          L("rf.patter", "Hit+0.9", "start", 0.4, 1.0, 1.9, 0.9)],
    hit=[_hit("rf.splash", 0.85, 0.9, 0.7), _hit("rf.slap", 0.6, 0.9, 0.5, 0.03), H("boom.heavy", 0.3)])

# each recipe's level, measured on the offline mix (tools/sound_ear.py render: every option, every take): its
# loudest case lands at about 0.88
FIT = {
    "river_fist.m1.1": 1.11,
    "river_fist.m1.2": 1.07,
    "river_fist.m1.3": 1.07,
    "river_fist.m1.4": 0.89,
    "push_hands": 0.87,
    "redirect_throw": 0.9,
    "current_palm": 1.03,
}
for _k, _s in FIT.items():
    _level(RECIPES[_k], _s)
