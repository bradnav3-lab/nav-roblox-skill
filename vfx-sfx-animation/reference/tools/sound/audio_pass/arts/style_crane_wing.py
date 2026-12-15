"""Sounds for the Crane Wing style (the styles and ranged overhaul, 2026-11-12; docs/STYLES_RANGED_OVERHAUL.md
section 7, docs/styles/crane_wing.md): kicks and air combos, the lightest style. Every layer is a body and a bird:
a quick thin whip of air off a foot, a sharp snap of a foot on a body (lighter and higher than a punch), one soft
beat of a wing, a flutter of feathers as the down the kick shed drifts and settles, a light landing (the library has no light
landing of its own: the shared land.thud, quiet and pitched up).

Nothing elemental and nothing of the Gust Art (arts/gust.py: no wind blowing, no gale, no howl): the air here is
only what a leg moves. No riser; the one deep boom sits, quietly, only under the two skills that send a body away
(the Crane Kick's launch, the Flying Kick's contact). The style has its own pools; `select` keeps takes exclusive
and keeps another group's small title families out.
"""
from arts.common import DESIGNED
from kit import H, L, recipe

GROUP = "Crane Wing"
ITEM = "style_crane_wing"
IDENTITY = "cw_body"
LEVEL = {"gain": 1.3, "near": 16}

POOLS = {
    # a foot on a body
    "cw_body": ["kick", "kick impact", "kick hit", "body kick", "martial arts kick", "karate kick", "kung fu kick",
                "kick body", "fight kick", "roundhouse", "slap", "body slap", "smack", "hard slap", "body hit",
                "light punch", "punch", "punch impact", "martial arts hit", "karate", "fight hit", "whack",
                "body impact", "chest hit"],
    # a leg through the air
    "cw_air": ["kick whoosh", "martial arts whoosh", "kung fu whoosh", "karate whoosh", "fast whoosh",
               "quick whoosh", "light whoosh", "thin whoosh", "small fast whoosh", "whoosh fast", "swish",
               "quick swish", "fast swish", "swish fast", "air swish", "swoosh", "swing whoosh", "leg swing",
               "body whoosh", "jump whoosh", "whoosh by", "rush whoosh", "air whoosh", "whoosh short"],
    # a bird: one wing beat, a flutter, feathers
    "cw_wing": ["wing flap", "wings flap", "wing flaps", "bird wings", "bird wing flap", "bird flutter",
                "wing flutter", "wings flutter", "flutter", "feather", "feathers", "pigeon wings", "pigeon flap",
                "bird take off", "bird takeoff", "bird fly away", "bird flying", "dove wings", "crow wings",
                "large bird wings", "bird flap", "wings",
                # the library's few wings are mostly the Phoenix Art's: a light robe flapping is the other half
                "cloth flap", "cloth flaps", "cloth flutter", "fabric flap", "fabric flutter", "cape", "cape flap",
                "cloak", "robe", "robe flap", "scarf", "silk", "cloth snap", "clothing flap", "shirt flap",
                "jacket flap", "cloth swish", "cloth whoosh", "sleeve"],
}
SOURCE = {
    "cw_body": ["kick", "slap", "smack", "punch", "hit", "body", "fight", "whack", "karate", "martial", "kung",
                "roundhouse", "chest", "blow", "strike"],
    "cw_air": ["whoosh", "swish", "swoosh", "swing"],
    "cw_wing": ["wing", "wings", "flap", "flutter", "feather", "bird", "pigeon", "dove", "crow", "cloth", "fabric",
                "cape", "cloak", "robe", "silk", "scarf", "shirt", "jacket", "sleeve"],
}
_JUNK = DESIGNED + ["helicopter", "saw", "chainsaw", "baseball", "golf", "soccer", "tennis", "hockey", "football",
                    "basketball", "rocket", "thruster", "jet", "bomb", "fireworks", "firework", "thunder", "piano",
                    "guitar", "drum", "cymbal", "church", "clock", "door", "doors", "window", "kitchen", "cooking",
                    "blood", "gore", "bone", "bones", "skull", "vomit", "monster", "creature", "zombie", "dragon",
                    "doppler", "static", "machine", "mechanism", "balloon", "bubble", "bubbles", "water", "splash",
                    "wet", "mud", "fire", "flame", "ice", "snow", "glass", "sword", "blade", "knife", "arrow",
                    "explosion", "explosions", "blast", "magic", "magical", "glowing",
                    "atomic", "electronic", "reverby", "time"]
DENY = {
    "cw_body": _JUNK + ["metal", "wood", "wooden", "rock", "stone", "dirt", "gravel", "sand", "fall", "falls",
                        "falling", "collapse", "drop", "drops", "footstep", "footsteps", "jump", "land", "landing",
                        "stairs", "floor", "ground", "wall", "table", "desk", "locker", "trash", "garbage",
                        "pillow", "mattress", "bed", "couch", "chair", "box", "cardboard", "paper", "book", "bag",
                        "sack", "ball", "bat", "club", "whip", "whoosh", "swish", "swoosh", "swing", "air", "wind",
                        "boom", "squish", "squishy", "slime", "goo", "meat", "vegetable", "fruit", "melon", "egg",
                        "bass", "kick drum", "snare", "distant", "muffled", "reverb", "echo", "slow", "long",
                        "heavy", "huge", "big", "deep", "low", "can", "bucket", "tire", "car", "horse", "butt",
                        "spank", "spanking", "clap", "claps", "clapping", "high five", "leather", "belt", "rubber",
                        "plastic", "towel", "flip", "flop", "sandal", "keyboard", "button", "switch", "start",
                        "starter", "motorcycle", "engine", "pedal", "stand", "kickstand", "dirt bike", "bike",
                        "scooter", "tackle", "slam"],
    "cw_air": _JUNK + ["metal", "stick", "bamboo", "cane", "rope", "whip", "chain", "bat", "racket", "racquet",
                       "badminton", "plane", "wind", "storm", "gust", "gale", "breeze", "howl", "howling", "rumble",
                       "rumbling", "reverse", "reversed", "backwards", "suck", "sucks", "suction", "rising",
                       "ascending", "rip", "tear", "tube", "pipe", "pipes", "wire", "cord", "cable", "antenna",
                       "rod", "dowel", "ruler", "fishing", "flag", "sail", "tent", "parachute", "sheet", "blanket",
                       "towel", "bys", "pass", "car", "long", "slow", "low", "deep", "heavy", "giant", "huge",
                       "big", "underwater", "whistling", "transition", "impact", "hit", "thud", "crack", "magic",
                       "spear", "paddle", "wood", "wooden", "sweeteners", "fingers", "aluminum", "body",
                       "holes", "tubular", "hissing", "blowing", "dull"],
    "cw_wing": _JUNK + ["flag", "tent", "sail", "parachute", "sheet", "sheets", "blanket", "towel", "curtain",
                        "paper", "papers", "book", "pages", "page", "cards", "card", "plastic", "bag", "tarp",
                        "umbrella", "fan", "propeller", "insect", "bee", "fly", "flies", "mosquito", "moth",
                        "butterfly", "bat", "bats", "chirp", "chirps", "chirping", "song", "singing", "call",
                        "calls", "squawk", "caw", "coo", "cooing", "screech", "quack", "honk", "cluck", "crowd",
                        "flock", "swarm", "many", "ambience", "ambient", "forest", "jungle", "park", "city",
                        "street", "cage", "aviary", "farm", "chicken", "chickens", "rooster", "duck", "ducks",
                        "goose", "geese", "seagull", "seagulls", "wind", "storm", "pillow", "duster", "rip",
                        "tear", "arrow", "dart", "angel", "dragon", "heavy", "giant", "huge", "leather", "wood",
                        "metal", "mechanical", "toy", "long", "zipper", "velcro", "wash", "washing", "laundry",
                        "dryer", "sewing", "scissors", "bed", "hanger", "footsteps", "walk", "walking", "run",
                        "running", "backpack", "pterodactyl", "shakuhachi", "flute",
                        "newspaper", "photo", "ratchety", "ratchet", "wheel", "rattle", "impact", "squeaky",
                        "hissy"],
}
NOT = {"cw_body": ["water", "fire", "ice", "metal"], "cw_air": ["water", "fire", "ice", "metal"],
       "cw_wing": ["water", "fire", "ice", "metal"]}
# (a foot snapping on a body is a hard transient, which CLAP also hears as a gunshot; the titles rule that out)
DROP_NEG = {"cw_body": ["a gunshot"]}
GENERIC = {"cw_body": "the sound of fast light kicks hitting a body with whooshes of air and wings flapping"}

SLOTS = {
    # the leg through the air
    "cw.whip": ("whoosh", "cw_air", "a quick light thin whoosh of a fast kick whipping through the air",
                {"noise": 0.15, "len": (0.08, 1.0), "first": True}),
    "cw.sweep": ("whoosh", "cw_air", "an airy whoosh of a spinning kick sweeping round through the air",
                 {"noise": 0.15, "len": (0.15, 1.5)}),
    # the foot on the body
    "cw.snap": ("impact", "cw_body", "a sharp light snap of a quick kick hitting a body",
                {"noise": 0.15, "events": 3, "len": (0.05, 1.0), "first": True}),
    "cw.crack": ("impact", "cw_body", "a hard sharp kick cracking into a body",
                 {"noise": 0.15, "events": 3, "len": (0.06, 1.4)}),
    # the bird
    "cw.flap": ("whoosh", "cw_wing", "one soft flap of a wing or of light cloth",
                {"noise": 0.3, "events": 4, "len": (0.08, 2.0), "takes": 2, "share": True}),
    "cw.flutter": ("cast", "cw_wing", "wings or light cloth fluttering softly",
                   {"noise": 0.6, "events": 30, "len": (0.3, 6.0), "takes": 2, "share": True}),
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
# Locked to src/client/Styles/CraneWing.luau and the style's clips. Three roles meet on the contact frame: the leg's
# whip of air peaking on Hit, one soft wing beat under it (the crescent opening, the down shed), and the foot's snap
# on the body. Each kick has its own pitch, climbing through the chain. Skills add wings in the wind-up and, after
# the release, the flutter of the down they pulled up drifting back and settling.
RECIPES = {}
# the chain: a left front kick across, a right roundhouse, a left snap kick off a raised knee (Hit 0.167 each)
for _i, _name, _p in ((1, "Front kick", 1.0), (2, "Roundhouse", 1.07), (3, "Snap kick", 1.14)):
    RECIPES[f"crane_wing.m1.{_i}"] = recipe(
        f"{_name} (M1 {_i})",
        cast=[L("cw.whip", "Hit", "peak", 0.75, _p),
              L("cw.flap", "Hit", "peak", 0.3, round(_p * 1.1, 2), 0.35, 0.15)],
        hit=[_hit("cw.snap", 0.85, _p, 0.5)])
# the finisher, a jumping spin kick (Hit 0.233): the longer sweep of the spin, a fuller wing beat as the two
# crescents open, the hardest kick of the chain; the feet come down lightly after it
RECIPES["crane_wing.m1.4"] = recipe(
    "Spinning kick finisher (M1 4)",
    cast=[L("cw.sweep", "Hit", "peak", 0.85, 1.0),
          L("cw.flap", "Hit", "peak", 0.45, 0.95, 0.5, 0.2),
          L("land.thud", "Hit+0.5", "start", 0.3, 1.3, 0.4)],
    hit=[_hit("cw.crack", 0.9, 1.0, 0.7), _hit("cw.snap", 0.5, 0.9, 0.4, 0.02)])
# Z, the launcher (Hit 0.233): wings gather as the knee lifts (0.02 to Hit); the rising crescent leaves the foot on
# Hit, pitched up; the down it pulls up after the target flutters back down to about Hit + 1.3. The contact is the
# chain's crack over the one quiet boom of the launch.
RECIPES["crane_kick"] = recipe(
    "Crane Kick (Z)",
    cast=[L("cw.flutter", 0.02, "start", 0.4, 1.1, 0.21, 0.06),
          L("cw.sweep", "Hit", "peak", 0.9, 1.12),
          L("cw.flap", "Hit", "peak", 0.5, 1.0, 0.5, 0.2),
          L("cw.flutter", "Hit+0.3", "start", 0.38, 1.0, 1.0, 0.5)],
    hit=[_hit("cw.crack", 1.0, 1.05, 0.8), H("boom.heavy", 0.28)])
# X, an 18-stud dash (Hit 0.30 to 0.55): one big wing beat on the take-off (the wings open off the shoulders), the
# rush of the flight peaking mid-dash (the spin kick's sweep, pitched down), the light landing as the wings fold (Hit + 0.42), down drifting to about
# Hit + 1.4. The contact: the kick's crack over the quiet boom.
RECIPES["flying_kick"] = recipe(
    "Flying Kick (X)",
    cast=[L("cw.flap", "Hit", "peak", 0.6, 0.85, 0.5, 0.2),
          L("cw.sweep", "Hit+0.1", "peak", 0.9, 0.82),
          L("land.thud", "Hit+0.42", "start", 0.35, 1.2, 0.4),
          L("cw.flutter", "Hit+0.35", "start", 0.35, 1.0, 1.0, 0.5)],
    hit=[_hit("cw.crack", 1.0, 0.95, 0.8), H("boom.heavy", 0.3)])
# C, a 14-stud hop through the air with two kicks (Hit 0.30 to 0.55), the style's biggest: the wing beat of the hop
# (the soft ring left where it leaves the ground), the left kick's whip at the top of the hop (Hit + 0.09), the
# light landing as the dash ends (Hit + 0.25), the right kick's whip out of the landing (Hit + 0.38), lower, and the
# longest fall of down (to about Hit + 2.0). The contact is two: a snap, then a crack.
RECIPES["feather_hop"] = recipe(
    "Feather Hop (C)",
    cast=[L("cw.flap", "Hit", "peak", 0.65, 0.9, 0.5, 0.2),
          L("cw.whip", "Hit+0.09", "peak", 0.75, 1.15),
          L("land.thud", "Hit+0.25", "start", 0.3, 1.3, 0.4),
          L("cw.whip", "Hit+0.38", "peak", 0.75, 1.0),
          L("cw.flutter", "Hit+0.42", "start", 0.42, 1.0, 1.6, 0.8)],
    hit=[_hit("cw.snap", 0.9, 1.1, 0.5), _hit("cw.crack", 0.5, 0.95, 0.6, 0.09)])

# each recipe's level, measured on the offline mix (tools/sound_ear.py render: every option, every take): its
# loudest case lands at about 0.88
FIT = {
    "crane_wing.m1.1": 0.93,
    "crane_wing.m1.2": 0.95,
    "crane_wing.m1.3": 0.98,
    "crane_wing.m1.4": 0.77,
    "crane_kick": 0.69,
    "flying_kick": 0.85,
    "feather_hop": 0.85,
}
for _k, _s in FIT.items():
    _level(RECIPES[_k], _s)
