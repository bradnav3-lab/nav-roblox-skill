"""Sounds for the Iron Palm style (the styles and ranged overhaul, 2026-11-12; docs/STYLES_RANGED_OVERHAUL.md section 7,
docs/styles/iron_palm.md): heavy, slow, rooted palm strikes. Every layer is weight: a low thick whoosh of a whole arm
shoved through the air (never a fist's quick swish), an open palm thudding into a body (deeper and slower than a
punch), a foot stamped into the ground, grit crunching under it, rock cracking, and the small stones the stance shook
loose pattering and clattering back down. Nothing elemental and nothing of the Stone Art's (no boulders, no walls
of rock bursting up: arts/stone.py has its own pool and takes); the one deep boom sits only under the three heaviest
contacts (the finisher's slam, the Iron Push and the Rooted Wall).

The style has its own pools; `select` keeps takes exclusive and keeps another group's small title families out.
"""
from arts.common import DESIGNED
from kit import H, L, recipe

GROUP = "Iron Palm"
ITEM = "style_iron_palm"
IDENTITY = "ip_body"
LEVEL = {"gain": 1.3, "near": 16}

POOLS = {
    # an open palm landing on a body: slaps and thuds, heavier than a knuckle
    "ip_body": ["slap", "body slap", "face slap", "hard slap", "open hand slap", "palm hit", "chest hit",
                "chest thump", "body thump", "body hit", "body impact", "body blow", "body slam", "punch thud",
                "heavy punch", "stomach punch", "punching bag", "heavy bag", "thud", "body fall", "huge punch impact"],
    # a heavy arm through the air: low, thick, slow
    "ip_air": ["heavy whoosh", "low whoosh", "deep whoosh", "big whoosh", "thick whoosh", "slow whoosh",
               "large whoosh", "whoosh heavy punches", "body whoosh", "swing whoosh", "air whoosh", "whoosh",
               "swoosh", "swipe", "swipe whoosh", "claw swipe", "whoosh by", "cloth whoosh"],
    # the ground under the stance: a stamp, grit, rock cracking, small stones falling
    "ip_ground": ["foot stomp", "stomp", "heavy stomp", "ground stomp", "dirt impact", "ground impact",
                  "rock impact", "gravel", "gravel crunch", "gravel scrape", "grit", "pebble", "pebbles",
                  "pebbles falling", "small rocks", "rocks falling", "rock debris", "debris", "stone debris",
                  "rock crack", "stone crack", "rock break", "stone break", "rock crumble", "rubble",
                  "rock scrape", "stone scrape", "dirt debris", "rock drop", "stone drop", "rock fall"],
}
SOURCE = {
    "ip_body": ["slap", "smack", "thud", "thump", "body", "palm", "chest", "punch", "hit", "slam", "blow",
                "whack", "impact"],
    "ip_air": ["whoosh", "swish", "swoosh", "swing", "swipe"],
    "ip_ground": ["stomp", "gravel", "grit", "pebble", "rock", "stone", "debris", "rubble", "dirt", "earth",
                  "crumble", "ground"],
}
_OTHER = ["water", "splash", "fire", "flame", "ice", "snow", "glass", "sword", "blade", "knife", "arrow", "whip",
          "chain", "bell", "explosion", "explosions", "thunder", "rocket", "jet", "helicopter", "saw", "drill",
          "door", "doors", "window", "piano", "guitar", "drum", "cymbal", "monster", "creature", "zombie", "dragon",
          "eerie", "ominous", "doppler", "static", "machine", "mechanism", "balloon", "bubble", "bubbles"]
DENY = {
    "ip_body": DESIGNED + _OTHER + ["metal", "wood", "wooden", "baseball", "golf", "tennis", "soccer", "football",
                                    "basketball", "hockey", "pillow", "mattress", "couch", "table", "desk",
                                    "locker", "trash", "garbage", "box", "cardboard", "paper", "book", "blood",
                                    "gore", "bone", "bones", "squish", "squishy", "wet", "mud", "slime", "horse",
                                    "footsteps", "footstep", "keyboard", "button", "switch", "drop", "drops",
                                    "fish", "butt", "spank", "spanking", "knee", "thigh", "high five", "clap",
                                    "claps", "clapping", "hands", "whoosh", "swish", "swoosh", "rock", "stone",
                                    "dirt", "gravel", "sand", "wall", "floor", "car", "light", "tiny", "soft"],
    "ip_air": DESIGNED + _OTHER + ["metal", "stick", "bamboo", "cane", "rope", "bat", "golf", "tennis", "racket",
                                   "plane", "wind", "storm", "reverse", "reversed", "backwards", "suck", "sucks",
                                   "suction", "rip", "tube", "pipe", "pipes", "wire", "cord", "fishing", "flag",
                                   "towel", "bys", "sweeteners", "rising", "ascending", "underwater",
                                   "whistling", "transition", "impact", "hit", "thud", "crack", "magic",
                                   "small", "tiny", "thin", "light", "quick", "sharp", "fast", "cat", "animal",
                                   "racquet", "racket", "badminton", "paddle", "sport",
                                   "bird", "wing", "wings"],
    "ip_ground": DESIGNED + _OTHER + ["metal", "wood", "mud", "rain", "raining", "shovel", "dig", "digging",
                                      "avalanche", "ravine", "wheel", "wheels", "cart", "tires", "horse",
                                      "hooves", "walk", "walking", "run", "running", "jog", "jogging",
                                      "footsteps", "steps", "crowd", "march", "marching", "pour", "pouring",
                                      "bag", "basketball", "tennis", "sneaker", "squeak", "squeaks", "squeaky",
                                      "gym", "carpet", "tile", "stairs", "ricochet", "ricochets", "box",
                                      "cardboard", "gurney", "chair", "skateboard", "tire", "vehicle", "glove",
                                      "baseball", "golf", "shell", "books", "table", "pipe", "pallets", "pole",
                                      "poles", "chest", "paper", "wagon", "donkey", "animal", "soldier", "gear",
                                      "pan", "well", "puddle", "scoops", "shoveling", "pick", "cave", "bat",
                                      "volcano", "lava", "earthquake", "landslide", "mountain", "cliff",
                                      "huge", "giant", "massive", "building", "collapse", "demolition",
                                      "concrete", "brick", "bricks", "plaster", "ceramic", "porcelain", "plate",
                                      "skip", "skipping", "pond", "lake", "river", "sea", "ocean", "beach",
                                      "throw", "thrown", "sling", "slingshot", "bucket", "jar", "can", "tin",
                                      "wheelbarrow", "truck", "dump"],
}
NOT = {"ip_body": ["water", "fire", "ice", "metal"], "ip_air": ["water", "fire", "ice", "metal"],
       "ip_ground": ["water", "fire", "ice", "metal"]}
# (a flat palm on a chest is one hard transient, which CLAP also hears as a gunshot; the titles rule that out)
DROP_NEG = {"ip_body": ["a gunshot"]}
GENERIC = {"ip_body": "the sound of heavy open palm strikes thudding into a body and stones falling"}

SLOTS = {
    # the arm through the air
    "ip.push": ("whoosh", "ip_air", "a low thick whoosh of a heavy arm shoved through the air",
                {"noise": 0.15, "len": (0.15, 1.6), "first": True}),
    "ip.heave": ("whoosh", "ip_air", "a big deep slow whoosh of a huge heavy swing",
                 {"noise": 0.15, "len": (0.2, 2.0)}),
    "ip.rake": ("whoosh", "ip_air", "a rough tearing whoosh of a clawed hand swiping through the air",
                {"noise": 0.2, "len": (0.12, 1.4), "events": 3}),
    # the palm on a body
    "ip.palm": ("impact", "ip_body", "a heavy open palm slapping into a chest with a deep thud",
                {"noise": 0.15, "events": 3, "len": (0.06, 1.4), "first": True}),
    "ip.slam": ("impact", "ip_body", "a huge heavy blow thudding deep into a body",
                {"noise": 0.15, "events": 3, "len": (0.08, 1.8)}),
    # the ground under the stance
    "ip.stamp": ("impact", "ip_ground", "a heavy foot stamping down hard on dirt with a low thud",
                 {"noise": 0.2, "events": 3, "len": (0.08, 1.4),
                  "need": ["stomp", "dirt impact", "ground impact", "rock impact", "rock drop", "stone drop"]}),
    "ip.grit": ("tail", "ip_ground", "grit and gravel grinding and crunching under a heavy foot",
                {"noise": 0.5, "events": 30, "len": (0.2, 3.0),
                 "need": ["grit", "gravel", "scrape", "crunch", "debris", "rubble"]}),
    "ip.crack": ("impact", "ip_ground", "a rock cracking and splitting with a sharp dry crunch",
                 {"noise": 0.25, "events": 5, "len": (0.08, 1.6),
                  "need": ["crack", "break", "crumble", "split"]}),
    "ip.stones": ("tail", "ip_ground", "small stones and pebbles falling and clattering onto hard ground",
                  {"noise": 0.5, "events": 40, "len": (0.3, 3.5),
                   "need": ["pebble", "pebbles", "small rocks", "rocks falling", "rock fall", "debris", "rubble",
                            "stone debris", "rock debris"]}),
}

DRAFT = {
    "iron_palm.m1.1-3": [("ip.grit", "charge", "start", "the planted foot bites, Hit - 0.08"),
                         ("ip.push", "release", "peak", "the stamp of air leaves the palm"),
                         ("ip.palm", "impact", "start", "the open palm on the body")],
    "iron_palm.m1.4": [("ip.heave", "release", "peak", "the palm slammed down"),
                       ("ip.stamp", "release", "start", "the feet take the weight"),
                       ("ip.slam", "impact", "start", "with boom.heavy; grit shaken off, + 0.1")],
    "iron_push": [("ip.grit", "charge", "start", "the feet sink in, 0.04"),
                  ("ip.heave", "release", "peak", "the front leaves both palms"),
                  ("ip.stamp", "release", "start", "the lead foot, on Hit"),
                  ("ip.crack", "aftermath", "start", "the front stops at its reach and breaks, + 0.24"),
                  ("ip.stones", "aftermath", "start", "the grit it ploughed up lands, + 0.4"),
                  ("ip.slam", "impact", "start", "with boom.heavy and the guard cracking")],
    "tiger_rake": [("ip.grit", "charge", "start", "the rear foot, 0.05"),
                   ("ip.rake", "pulse", "peak", "three rakes, Hit, + 0.05, + 0.1, each higher"),
                   ("ip.grit", "aftermath", "start", "the furrows torn in the ground, + 0.12"),
                   ("ip.stones", "aftermath", "start", "what the claws threw lands, + 0.5"),
                   ("ip.palm", "impact", "start", "short and high, one per rake")],
    "rooted_wall": [("ip.grit", "charge", "start", "the stance drops and grinds in, 0.03"),
                    ("ip.stamp", "release", "start", "the ground rings out, low, with boom.heavy"),
                    ("ip.crack", "release", "start", "the ground cracks under the feet, + 0.03"),
                    ("ip.stones", "aftermath", "start", "the hanging stones drop, + 0.6, then settle"),
                    ("ip.slam", "impact", "start", "whoever stood inside is shoved out")],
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
# Locked to src/client/Styles/IronPalm.luau and the style's clips (art/anim/c_style_iron_palm.py, c_2a_npc.py).
# Three roles meet on the contact frame: the arm's low whoosh peaking on Hit, the ground answering under the
# planted foot, and the open palm on the body. Each chain hit has its own pitch, falling as the chain gets heavier.
RECIPES = {}
# the chain: left palm, right palm, rising left palm (Hit 0.167 each). The planted foot bites the grit just before
# (Hit - 0.08, short); the thick whoosh peaks on Hit as the stamp of air leaves the palm.
for _i, _name, _p in ((1, "Left palm", 1.0), (2, "Right palm", 0.92), (3, "Rising palm", 1.06)):
    RECIPES[f"iron_palm.m1.{_i}"] = recipe(
        f"{_name} (M1 {_i})",
        cast=[L("ip.grit", "Hit-0.08", "start", 0.22, round(_p * 1.2, 2), 0.16, 0.05),
              L("ip.push", "Hit", "peak", 0.8, _p)],
        hit=[_hit("ip.palm", 0.95, _p, 0.7)])
# the finisher (Hit 0.233): the palm lifted high and slammed down: the big slow whoosh peaks on Hit, the feet take
# the weight (a stamp on Hit), and the grit the slam shook loose patters down (+ 0.15). On a body: the slam over
# the one deep boom.
RECIPES["iron_palm.m1.4"] = recipe(
    "Palm slam finisher (M1 4)",
    cast=[L("ip.heave", "Hit", "peak", 0.9, 1.05),
          L("ip.stamp", "Hit", "start", 0.4, 1.0, 0.3, 0.1),
          L("ip.stones", "Hit+0.15", "start", 0.22, 1.15, 0.45, 0.25)],
    hit=[_hit("ip.slam", 1.0, 1.05, 0.8), H("boom.heavy", 0.4)])
# Z (Hit 0.30): both feet sink in and grind (0.04); both palms shove and the big whoosh peaks on Hit as the flat
# front leaves them, the lead foot stamping under it; the front stops at its reach and breaks (+ 0.24, a crack of
# rock); the grit it ploughed off the ground lands (+ 0.4). On a body: the slam over the one deep boom, and the
# guard cracking a moment after.
RECIPES["iron_push"] = recipe(
    "Iron Push (Z)",
    cast=[L("ip.grit", 0.04, "start", 0.4, 0.9, 0.22, 0.06),
          L("ip.heave", "Hit", "peak", 1.0, 0.85),
          L("ip.stamp", "Hit", "start", 0.5, 0.9, 0.35, 0.12),
          L("ip.crack", "Hit+0.24", "start", 0.4, 1.0, 0.4, 0.15),
          L("ip.stones", "Hit+0.4", "start", 0.3, 1.0, 0.7, 0.35)],
    hit=[_hit("ip.slam", 1.0, 0.95, 0.9), H("boom.heavy", 0.55), _hit("ip.crack", 0.5, 1.2, 0.35, 0.04)])
# X (Hit 0.30, three hits to 0.40): the rear foot grinds in as the claw swings round behind (0.05); three tearing
# whooshes, one per rake, each a little higher; the claws' furrows torn through the ground (+ 0.12, the grit
# take, longer and lower); what they threw lands (+ 0.5). On a body: a short hard palm per rake.
RECIPES["tiger_rake"] = recipe(
    "Tiger Rake (X)",
    cast=[L("ip.grit", 0.05, "start", 0.35, 1.1, 0.2, 0.06),
          L("ip.rake", "Hit", "peak", 0.75, 0.95, 0.16, 0.05),
          L("ip.rake", "Hit+0.05", "peak", 0.75, 1.05, 0.16, 0.05),
          L("ip.rake", "Hit+0.1", "peak", 0.85, 1.15, 0.3, 0.12),
          L("ip.grit", "Hit+0.12", "start", 0.4, 0.8, 0.5, 0.25),
          L("ip.stones", "Hit+0.5", "start", 0.28, 1.1, 0.6, 0.3)],
    hit=[_hit("ip.palm", 0.7, 1.2, 0.18)])
# C (Hit 0.30; the armour holds to 0.90): the stance drops and the feet grind in (0.03, long and low); on Hit the
# ground rings out: the stamp, pitched down, over the one deep boom, and the ground cracking under the feet
# (+ 0.03). The stones hang in silence. They drop when the armour ends (+ 0.6) and clatter and settle to about 2.2.
# On a body: whoever stood inside the ring is shoved out.
RECIPES["rooted_wall"] = recipe(
    "Rooted Wall (C)",
    cast=[L("ip.grit", 0.03, "start", 0.45, 0.75, 0.26, 0.06),
          L("ip.stamp", "Hit", "start", 1.0, 0.8, 0.5, 0.2),
          L("boom.heavy", "Hit", "start", 0.5),
          L("ip.crack", "Hit+0.03", "start", 0.6, 0.85, 0.5, 0.2),
          L("ip.stones", "Hit+0.6", "start", 0.6, 0.95, 1.3, 0.6)],
    hit=[_hit("ip.slam", 0.9, 0.9, 0.8)])
EFFECTS = {}

# each recipe's level (_level), measured on the offline mix (tools/sound_ear.py render's own mix, every option):
# its loudest option's peak lands at about 0.9
FIT = {
    "iron_palm.m1.1": 0.85,
    "iron_palm.m1.2": 0.85,
    "iron_palm.m1.3": 0.84,
    "iron_palm.m1.4": 0.7,
    "iron_push": 0.675,
    "tiger_rake": 0.92,
    "rooted_wall": 0.7,
}
for _k, _s in FIT.items():
    _level(RECIPES[_k], _s)
