"""Sounds for the Brawler style (the styles and ranged overhaul, 2026-11-11; docs/STYLES_RANGED_OVERHAUL.md section 7,
docs/styles/brawler.md): plain street punches and kicks. Every layer is a body: a fist or a boot through the air,
cloth snapping as the arm is thrown, a shoe grinding and stamping on dirt, knuckles on a body, grit pattering back
down. Nothing elemental, no ring of steel, no riser: the starter style is clean and punchy, and its one deep boom sits
only under the three heaviest contacts (the kick finisher, the Haymaker, the Shoulder Rush).

The Brawler was a Phase 1 group: its slots and recipes moved here from slots.py and recipes.py, and its tab stays
where it was on the board (recipes.GROUPS). The three chain recipes are unchanged and keep their picks (the slots kept
their names, so sound_ear select leaves them alone), and so do the three skills' contacts. The Haymaker, the Shoulder
Rush and the Uppercut were rebuilt to the Arts' shape round them, on the beats of src/client/Styles/Brawler.luau: a
cast layer in the wind-up (cloth, the driving foot grinding into the grit), the air transient peaking on the release,
a short tail of the street (a stamp, a skid, grit landing), the contact on the target.
"""
from arts.common import DESIGNED
from kit import H, L, recipe

GROUP = "Brawler"
ITEM = "style_brawler"
IDENTITY = "br_body"
LEVEL = {"gain": 1.3, "near": 16}

# br_body and br_air search what the shared punch and whoosh pools do (the chain's picks came from those takes);
# br_cloth and br_ground are the Brawler's own.
POOLS = {
    "br_body": ["punch", "punch impact", "body hit", "kick", "fight punch", "slap", "hit", "thud", "body slam",
                "body fall", "face hit", "boxing", "punch kit", "body impact"],
    "br_air": ["whoosh", "swish", "swoosh", "punch whoosh", "swing whoosh", "fast whoosh", "air whoosh",
               "cloth whoosh", "heavy whoosh", "whoosh by", "rush whoosh"],
    "br_cloth": ["cloth rustle", "clothing rustle", "cloth movement", "clothing movement", "cloth", "fabric rustle",
                 "jacket", "cloth flap", "cloth snap", "sleeve"],
    "br_ground": ["foot scuff", "shoe scuff", "scuff", "foot slide", "skid", "boot scrape", "gravel", "gravel scrape",
                  "dirt", "dirt impact", "grit", "pebble", "debris", "foot stomp", "stomp", "footstep dirt",
                  "footstep gravel", "dirt scuff"],
}
SOURCE = {
    "br_body": ["punch", "kick", "hit", "slap", "smack", "thud", "body", "fight", "box", "tackle", "slam", "thump",
                "whack", "blow", "jab", "uppercut", "impact"],
    "br_air": ["whoosh", "swish", "swoosh", "swing"],
    "br_cloth": ["cloth", "fabric", "jacket", "shirt", "sleeve", "coat", "garment", "denim", "canvas"],
    "br_ground": ["scuff", "gravel", "dirt", "grit", "pebble", "debris", "stomp", "skid", "slide", "scrape", "foot",
                  "boot", "shoe", "stone", "rock", "earth", "sand"],
}
_OTHER = ["water", "splash", "fire", "flame", "ice", "snow", "glass", "sword", "blade", "knife", "arrow", "whip",
          "chain", "bell", "explosion", "explosions", "thunder", "rocket", "jet", "helicopter", "saw", "drill",
          "door", "doors", "window", "piano", "guitar", "drum", "cymbal", "monster", "creature", "zombie", "dragon",
          "eerie", "ominous", "doppler", "static", "machine", "mechanism", "balloon", "bubble", "bubbles"]
DENY = {
    "br_body": DESIGNED + _OTHER + ["metal", "wood", "baseball", "golf", "tennis", "soccer", "football",
                                    "basketball", "hockey", "pillow", "mattress", "couch", "table", "desk",
                                    "locker", "trash", "garbage", "box", "cardboard", "paper", "book", "blood",
                                    "gore", "bone", "bones", "squish", "squishy", "wet", "mud", "slime", "horse",
                                    "footsteps", "footstep", "keyboard", "button", "switch", "drop", "drops"],
    "br_air": DESIGNED + _OTHER + ["metal", "stick", "bamboo", "cane", "rope", "bat", "golf", "tennis", "racket",
                                   "plane", "wind", "storm", "reverse", "reversed", "backwards", "suck", "sucks",
                                   "suction", "rip", "tube", "pipe", "pipes", "wire", "cord", "fishing", "flag",
                                   "towel", "bys", "sweeteners", "long", "slow"],
    "br_cloth": DESIGNED + _OTHER + ["flag", "tent", "sail", "parachute", "bed", "sheet", "sheets", "blanket",
                                     "towel", "curtain", "tear", "tearing", "rip", "ripping", "zipper", "velcro",
                                     "wash", "washing", "laundry", "dryer", "sewing", "scissors", "plastic",
                                     "leather", "bag", "backpack", "umbrella", "hanger", "footsteps", "walk",
                                     "walking", "run", "running", "wind", "long"],
    "br_ground": DESIGNED + _OTHER + ["metal", "wood", "mud", "rain", "raining", "shovel", "dig", "digging",
                                      "avalanche", "ravine", "tumble", "wheel", "wheels", "cart", "tires", "horse",
                                      "hooves", "walk", "walking", "run", "running", "jog", "jogging", "footsteps",
                                      "steps", "crowd", "march", "marching", "boulder", "big", "huge", "giant",
                                      "pour", "pouring", "bag", "basketball", "tennis", "sneaker", "squeak",
                                      "squeaks", "squeaky", "gym", "carpet", "tile", "concrete", "floor", "stairs",
                                      "ricochet", "ricochets", "box", "cardboard", "gurney", "chair", "skateboard",
                                      "tire", "vehicle", "glove", "baseball", "golf", "shell", "statue", "books",
                                      "table", "pipe", "cinder", "pallets", "pole", "poles", "wall", "chest",
                                      "paper", "wagon", "donkey", "animal", "soldier", "gear", "pan", "well",
                                      "puddle", "scoops", "shoveling", "pick", "cave", "bat"],
}
NOT = {"br_body": ["water", "fire", "ice", "metal"], "br_air": ["water", "fire", "ice", "metal"],
       "br_cloth": ["water", "fire", "ice", "metal"], "br_ground": ["water", "fire", "ice", "metal"]}
GENERIC = {"br_body": "the sound of punches and kicks hitting a body in a fist fight"}

SLOTS = {
    # ------------------------------------------------------------ the chain (Phase 1's slots, moved: picks kept)
    "brawler.swing.light": ("whoosh", "br_air", "a fast whoosh of a fist punching through the air"),
    "brawler.swing.heavy": ("whoosh", "br_air", "a heavy whoosh of a big punch or kick swinging through the air"),
    "brawler.jab.hit": ("impact", "br_body", "a quick sharp punch hitting a face"),
    "brawler.hook.hit": ("impact", "br_body", "a hard punch hitting a body"),
    "brawler.kick.hit": ("impact", "br_body", "a powerful kick hitting a body with a deep thud"),
    # ------------------------------------------------------------ the skills' contacts (Phase 1's, picks kept)
    "haymaker.hit": ("impact", "br_body", "a huge knockout punch hitting with a heavy thud"),
    "shoulder_rush.rush": ("whoosh", "br_air", "a fast rush of air as someone charges forward"),
    "shoulder_rush.hit": ("impact", "br_body", "a heavy body slam tackle impact"),
    "uppercut.hit": ("impact", "br_body", "an uppercut punch cracking into a jaw"),
    "uppercut.launch": ("whoosh", "br_air", "a whoosh of a body flying up into the air"),
    # ------------------------------------------------------------ the skills' own roles (2026-11-11)
    # the wind-up: cloth as the arm is thrown back (the driving foot biting into the dirt is br.grit, below)
    "br.cloth": ("cast", "br_cloth", "a quick rustle and snap of clothing as an arm swings",
                 {"len": (0.1, 1.5), "events": 6, "noise": 0.3}),
    # the release: the Haymaker's big looping swing, the Uppercut's rising one
    "br.whoosh.big": ("whoosh", "br_air", "a big heavy whoosh of a huge swinging punch",
                      {"len": (0.2, 1.6), "events": 2, "noise": 0.2}),
    "br.rise": ("whoosh", "br_air", "a short whoosh rising in pitch as a fist swings upward",
                {"len": (0.15, 1.4), "events": 2, "noise": 0.2}),
    # the street answering: a foot stamped down, and the grit of the ground (the library has no shoe on dirt, and
    # its few takes of earth and stone scraped over the ground are one small family: the same slot is the foot
    # grinding in (short and high), the skid (longer and lower) and the grit pattering back down)
    "br.stomp": ("impact", "br_ground", "a foot stamping down hard on dirt",
                 {"len": (0.08, 1.2), "events": 3, "noise": 0.2,
                  "need": ["stomp", "dirt impact", "muted thud", "body fall dirt", "sand impact"]}),
    "br.grit": ("tail", "br_ground", "grit and small stones scraping and pattering on the ground",
                {"len": (0.2, 3.0), "events": 30, "noise": 0.5,
                 "need": ["grit", "gravel", "pebble", "debris", "scatter", "earth scrape", "dirt drag"]}),
}

DRAFT = {
    "brawler.m1.1-3": [("brawler.swing.*", "release", "peak", "unchanged: the jab, the hook, the kick"),
                       ("brawler.*.hit", "impact", "start", "the kick with boom.heavy 0.4")],
    "haymaker": [("br.grit", "charge", "start", "the rear foot digs in, 0.04"),
                 ("br.cloth", "charge", "start", "the arm swung far back, 0.08"),
                 ("br.whoosh.big", "release", "peak", "the pressure front leaves the fist"),
                 ("br.stomp", "release", "start", "the lead foot comes down, + 0.05"),
                 ("br.grit", "aftermath", "start", "the lane of dust settles, + 0.2"),
                 ("haymaker.hit", "impact", "start", "with boom.heavy")],
    "shoulder_rush": [("br.cloth", "charge", "start", "the coil"), ("br.grit", "charge", "start", "the rear foot"),
                      ("shoulder_rush.rush", "release", "start", "DashStart, the length of the dash"),
                      ("br.grit", "aftermath", "start", "DashEnd: the brake, longer and lower"),
                      ("shoulder_rush.hit", "impact", "start", "with boom.heavy")],
    "uppercut": [("br.cloth", "charge", "start", "the dip"), ("br.grit", "charge", "start", "the feet set"),
                 ("br.rise", "release", "peak", "the fist rips up"),
                 ("uppercut.launch", "release", "start", "the updraft opening, + 0.04"),
                 ("br.grit", "aftermath", "start", "what was thrown up lands, + 0.75"),
                 ("uppercut.hit", "impact", "start", "then the body going up")],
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


# ------------------------------------------------------------------ the recipes
RECIPES = {
    # the chain: Phase 1's recipes as they were (the owner's clips; the left jab, the right hook, the right kick)
    "brawler.m1.1": recipe("Jab (M1 1)",
                           cast=[L("brawler.swing.light", "Hit", "peak", 0.8)],
                           hit=[H("brawler.jab.hit")]),
    "brawler.m1.2": recipe("Hook (M1 2)",
                           cast=[L("brawler.swing.light", "Hit", "peak", 0.85, 0.9)],
                           hit=[H("brawler.hook.hit")]),
    "brawler.m1.3": recipe("Kick finisher (M1 3)",
                           cast=[L("brawler.swing.heavy", "Hit", "peak", 0.9)],
                           hit=[H("brawler.kick.hit"), H("boom.heavy", 0.4)]),
    # Z (Hit 0.30): the rear foot digs in and throws grit back (0.04); the arm is swung out wide and far round behind
    # (cloth, 0.08); the whole body unwinds and the swing peaks on Hit as the pressure front leaves the fist; the
    # lead foot comes down under it (+ 0.05); the lane of dust the front tore off the ground settles (+ 0.2). On a
    # body: the knockout punch over the one deep boom, and the dust beaten out of it.
    "haymaker": recipe(
        "Haymaker (Z)",
        cast=[L("br.grit", 0.04, "start", 0.4, 1.25, 0.2, 0.06),
              L("br.cloth", 0.08, "start", 0.4, 0.95, 0.2, 0.05),
              L("br.whoosh.big", "Hit", "peak", 1.0, 0.85),
              L("br.stomp", "Hit+0.05", "start", 0.4, 0.9, 0.35, 0.12),
              L("br.grit", "Hit+0.2", "start", 0.3, 1.0, 0.5, 0.25)],
        hit=[_hit("haymaker.hit", 1.0, 1.0, 0.9), H("boom.heavy", 0.6), _hit("br.grit", 0.22, 1.15, 0.4, 0.12)]),
    # X (DashStart 0.30, DashEnd 0.533): the coil (cloth, 0.04); the rear foot kicks grit back just before the
    # launch (DashStart - 0.08); the rush of air for the length of the dash, the bow wave carried on the shoulder;
    # the brake on DashEnd: feet skidding through the grit (the same take, longer and lower), the bow wave let go. On
    # a body: the shoulder going in, over the one deep boom.
    "shoulder_rush": recipe(
        "Shoulder Rush (X)",
        cast=[L("br.cloth", 0.04, "start", 0.35, 1.0, 0.2, 0.05),
              L("br.grit", "DashStart-0.08", "start", 0.45, 1.2, 0.2, 0.05),
              L("shoulder_rush.rush", "DashStart", "start", 0.9, 1.0, 0.45, 0.1),
              L("br.grit", "DashEnd", "start", 0.5, 0.8, 0.6, 0.3)],
        hit=[_hit("shoulder_rush.hit", 1.0, 1.0, 0.9), H("boom.heavy", 0.45)]),
    # C (Hit 0.233): the dip (cloth, 0.03) with the feet set under it (0.06); the fist rips up, its whoosh climbing
    # and peaking on Hit; the updraft opens in front and the body leaves the ground (+ 0.04); the grit thrown up
    # with it lands (+ 0.75). On a body: the crack under the jaw, then its own rush upward.
    "uppercut": recipe(
        "Uppercut (C)",
        cast=[L("br.cloth", 0.03, "start", 0.35, 1.1, 0.18, 0.05),
              L("br.grit", 0.06, "start", 0.35, 1.3, 0.16, 0.05),
              L("br.rise", "Hit", "peak", 0.95, 1.05),
              L("uppercut.launch", "Hit+0.04", "start", 0.45, 1.0, 0.5, 0.2),
              L("br.grit", "Hit+0.75", "start", 0.3, 1.1, 0.5, 0.25)],
        hit=[_hit("uppercut.hit", 1.0, 1.0, 0.8), _hit("uppercut.launch", 0.5, 1.12, 0.5, 0.05)]),
}
EFFECTS = {}

# each recipe's level (_level), measured on the offline mix (tools/sound_ear.py render's own mix, every option): its
# loudest option's peak lands at 0.86 for the chain's punches and 0.93 for the finisher and the skills
FIT = {
    "brawler.m1.1": 0.767,
    "brawler.m1.2": 0.927,
    "brawler.m1.3": 0.839,
    "haymaker": 0.775,
    "shoulder_rush": 0.732,
    "uppercut": 0.978,
}
for _k, _s in FIT.items():
    _level(RECIPES[_k], _s)
