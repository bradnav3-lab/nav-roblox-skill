"""Sounds for the Ember Fist style (the styles and ranged overhaul, 2026-11-11;
docs/STYLES_RANGED_OVERHAUL.md section 7, docs/styles/ember_fist.md): fast burning jabs, elbows and knees. A body
technique first: the quick sharp whoosh of a fist, the heavier one of a knee or an elbow, knuckles and bone landing
on a body. Then what a Rare style adds, its element: a small whoosh of flame flaring off the limb on the release, a
puff of fire on the body, a burst off the knee and the elbows, and the embers it leaves crackling on the ground.

Small, close fire: never the Flame Art's roaring blasts, jets and columns (arts/flame.py), and never its takes. The
style has its own pools; `select` keeps takes exclusive and keeps another group's small title families out.
"""
from arts.common import DESIGNED
from kit import H, L, recipe

GROUP = "Ember Fist"
ITEM = "style_ember_fist"
IDENTITY = "ef_body"
LEVEL = {"gain": 1.3, "near": 16}

POOLS = {
    # fists, elbows and knees landing on a body
    "ef_body": ["punch", "punch impact", "body hit", "body impact", "kick hit", "fight punch", "sharp punch",
                "punch thud", "punch crack", "stomach punch", "punch kit", "fight kit punches", "kick",
                "huge punch impact", "super punch", "bone crunch punch", "body slam", "knee hit", "elbow hit",
                "body blow", "martial arts hit", "punching bag", "boxing"],
    # a limb through the air
    "ef_swing": ["punch whoosh", "whoosh punch", "air punch", "swish fast punches", "swish med punches",
                 "kick whoosh", "fast whoosh", "small fast whoosh", "whoosh fast", "body whoosh", "hit whoosh",
                 "swing whoosh", "whoosh heavy punches", "cloth whoosh", "throw whoosh", "stick whoosh",
                 "arm swing", "martial arts whoosh", "swish"],
    # the element: small, quick fire
    "ef_fire": ["fire whoosh", "flame whoosh", "torch whoosh", "fire swoosh", "fire flare", "flame flare",
                "fire flare up", "fire puff", "fire ignite", "flame ignite", "torch ignite", "fire ignite whoomp",
                "fire burst", "flame burst", "fire punch", "fire impact", "flame hit", "fire explosion small",
                "fire blast", "torch", "fire pass by", "fire flutter", "flame flutter", "fire crackle",
                "fire crackling", "ember crackle", "embers", "burning embers", "crackling fire", "campfire",
                "bonfire", "fireplace crackle", "fire sizzle", "fire hiss", "low fire", "fire", "flame", "flames"],
}
SOURCE = {
    "ef_body": ["punch", "hit", "kick", "body", "fight", "thud", "slam", "blow", "knee", "elbow", "boxing",
                "smack", "slap"],
    "ef_swing": ["whoosh", "swish", "swoosh", "swing", "punch", "kick"],
    "ef_fire": ["fire", "flame", "burn", "torch", "pyro", "blaze", "ignit", "ember", "scorch", "combust",
                "campfire", "bonfire", "fireplace"],
}
_JUNK = DESIGNED + ["helicopter", "saw", "chainsaw", "baseball", "golf", "soccer", "tennis", "hockey", "rocket",
                    "thruster", "jet", "bomb", "fireworks", "firework", "thunder", "piano", "guitar", "drum",
                    "church", "clock", "door", "doors", "window", "kitchen", "cooking", "blood", "gore", "bones",
                    "skull", "vomit", "monster", "creature", "zombie", "dragon", "doppler", "static", "machine",
                    "balloon", "bubble", "bubbles"]
DENY = {
    "ef_body": _JUNK + ["water", "splash", "wet", "mud", "fire", "flame", "ice", "snow", "metal", "sword",
                        "blade", "knife", "glass", "wood", "wooden", "rock", "stone", "dirt", "gravel", "sand",
                        "fall", "falls", "falling", "collapse", "drop", "drops", "dropping", "footstep",
                        "footsteps", "jump", "land", "landing", "stairs", "floor", "ground", "wall", "table",
                        "pillow", "bed", "couch", "chair", "box", "cardboard", "paper", "cloth", "bag", "sack",
                        "ball", "bat", "club", "whip", "whoosh", "swish", "swoosh", "swing", "air", "wind",
                        "explosion", "blast", "boom", "squish", "squishy", "splat", "slime", "goo", "meat",
                        "vegetable", "fruit", "melon", "cabbage", "celery", "egg", "bass", "kick drum", "snare",
                        "soft", "light", "tiny", "distant", "muffled", "reverb", "echo", "slow", "long"],
    "ef_swing": _JUNK + ["water", "wet", "fire", "flame", "ice", "frost", "metal", "sword", "blade", "knife",
                         "arrow", "spear", "rock", "glass", "magic", "wind", "storm", "rumble", "rumbling",
                         "explosion", "blast", "boom", "suck", "suction", "reverse", "rising", "ascending",
                         "long", "slow", "low", "deep", "giant", "huge", "big", "underwater", "whistling",
                         "whistle", "rake", "transition", "impact", "hit", "thud", "crack", "body fall",
                         "car", "pass", "by", "bys", "rope", "whip", "chain", "fishing", "bamboo", "golf"],
    "ef_fire": DESIGNED + ["pig", "water", "boil", "steam", "dirt", "thunder", "cloth", "air", "lava", "rocket",
                           "model", "amateur", "fireworks", "firework", "match", "matches", "candle",
                           "cigarette", "pipe", "flicking", "stove", "kitchen", "pan", "grill", "bbq",
                           "barbecue", "oven", "furnace", "jet", "phased", "flanging", "extinguisher", "hose",
                           "rain", "cannon", "mortar", "grenade", "hollow", "eerie", "toxic", "electrical",
                           "metal", "glass", "door", "house", "building", "truck", "alarm", "siren",
                           "department", "fighter", "fighters", "station", "hydrant", "drill", "ice", "snow",
                           "paper", "newspaper", "cardboard", "book", "plastic", "incense", "sparkler",
                           "sparklers", "popcorn", "bacon", "frying", "fry", "cooking", "interior", "distant",
                           "tiny", "gentle", "quiet", "soft", "arrow", "sword", "whip", "balloon", "tires",
                           "breath", "dragon", "monster", "creature", "wings", "wing", "bird", "meat",
                           "chimney", "wood stove", "heater", "boiler", "pilot", "welding", "weld", "cutting",
                           "boat", "stealth", "ignition", "magic", "huge", "giant", "massive", "tornado",
                           "forest", "wildfire", "wall", "roar", "roaring", "inferno", "flamethrower",
                           "thrower", "gas", "propane", "napalm", "column", "pillar", "white", "light", "lights", "searing"],
}
NOT = {
    "ef_body": ["water", "fire", "ice", "metal"],
    "ef_swing": ["water", "fire", "metal", "ice"],
    "ef_fire": ["water", "earth", "ice", "metal"],
}
# (a knuckle on bone is a hard transient, which CLAP also hears as a gunshot; the titles rule that out)
DROP_NEG = {"ef_body": ["a gunshot"]}
GENERIC = {"ef_body": "the sound of fast punches hitting a body with bursts of fire"}

SLOTS = {
    # the body technique
    "ef.jab": ("whoosh", "ef_swing", "a quick sharp whoosh of a fast punch through the air",
               {"noise": 0.15, "len": (0.1, 1.2), "first": True}),
    "ef.swing": ("whoosh", "ef_swing", "a heavy whoosh of a knee or an elbow swinging hard through the air",
                 {"noise": 0.15, "len": (0.15, 1.6)}),
    "ef.smack": ("impact", "ef_body", "a quick sharp punch smacking into a body",
                 {"noise": 0.15, "events": 3, "len": (0.06, 1.2), "first": True}),
    "ef.thud": ("impact", "ef_body", "a heavy knee or elbow driving into a body with a deep thud",
                {"noise": 0.15, "events": 3, "len": (0.08, 1.6)}),
    # the element (Rare): small close fire
    "ef.flare": ("whoosh", "ef_fire", "a quick small whoosh of flame flaring past",
                 {"noise": 0.3, "events": 3, "takes": 2}),
    "ef.kindle": ("cast", "ef_fire", "a flame igniting and flaring up", {"noise": 0.5, "takes": 2}),
    "ef.sear": ("impact", "ef_fire", "a short puff of fire bursting on impact",
                {"noise": 0.3, "events": 4, "len": (0.08, 2.0), "takes": 2}),
    "ef.burst": ("impact", "ef_fire", "a fiery burst exploding with a short whoomp",
                 {"noise": 0.3, "events": 5, "takes": 2}),
    "ef.crackle": ("cast", "ef_fire", "small flames and embers crackling for a moment",
                   {"noise": 0.7, "events": 30, "takes": 2, "share": True}),
    # (crackling beds are few and small series in the library: these two may take their own takes of a series
    # another group also plays)
    "ef.embers": ("after", "ef_fire", "a small fire left crackling and dying down", {"takes": 2, "share": True}),
}


def _hit(slot, vol=1.0, pitch=1.0, span=None, delay=0.0):
    """A hit layer (kit.H), cut after `span` seconds: the flurry lands six in a tenth of a second."""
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


# ------------------------------------------------------------------ the recipes (2026-11-11)
# Locked to src/client/Styles/EmberFist.luau and the style's own clips (art/anim/c_style_ember_fist.py). Three
# roles meet on the contact frame: the limb's whoosh peaking on Hit, the flame it sheds flaring with it, and the
# knuckle, elbow or knee on the body with a puff of fire. Each chain hit has its own pitch. Skills add the limbs
# kindling through the wind-up and, after the release, the embers the move left on the ground.
RECIPES = {}
# the chain: left jab, right cross, left elbow across (Hit 0.167 each): a quick whoosh and a lick of flame
for _i, _name, _p, _sw in ((1, "Jab", 1.1, 0.7), (2, "Cross", 1.0, 0.75), (3, "Elbow", 0.92, 0.8)):
    RECIPES[f"ember_fist.m1.{_i}"] = recipe(
        f"{_name} (M1 {_i})",
        cast=[L("ef.jab", "Hit", "peak", _sw, _p),
              L("ef.flare", "Hit", "peak", 0.45, round(_p * 1.1, 2), 0.45, 0.2)],
        hit=[_hit("ef.smack", 0.85, _p, 0.6), _hit("ef.sear", 0.4, round(_p * 1.1, 2), 0.45, 0.02)])
# the finisher, the right knee up (Hit 0.233): a heavier whoosh, a bigger flare, the knee landing over a low boom;
# the singe on the ground crackles for a second
RECIPES["ember_fist.m1.4"] = recipe(
    "Knee finisher (M1 4)",
    cast=[L("ef.swing", "Hit", "peak", 0.8, 1.05),
          L("ef.flare", "Hit", "peak", 0.6, 0.9, 0.6, 0.25),
          L("ef.crackle", "Hit+0.12", "start", 0.3, 1.0, 0.9, 0.5)],
    hit=[_hit("ef.thud", 0.9, 1.05, 0.8), _hit("ef.sear", 0.45, 0.95, 0.5, 0.02), H("boom.heavy", 0.3)])
# Z: both fists kindle (0.03 to 0.30); six jabs land from Hit (0.30) to 0.40, three quick rising whooshes over
# them; the ring of heat lets go at 0.43 (a flare of flame); sparks rain and the singed ground crackles to about 2.3
RECIPES["jab_flurry"] = recipe(
    "Jab Flurry (Z)",
    cast=[L("ef.kindle", 0.03, "start", 0.5, 1.1, 0.27, 0.05),
          L("ef.jab", "Hit", "peak", 0.6, 1.1, 0.12, 0.04),
          L("ef.jab", "Hit+0.04", "peak", 0.6, 1.2, 0.12, 0.04),
          L("ef.jab", "Hit+0.08", "peak", 0.6, 1.3, 0.14, 0.05),
          L("ef.flare", "Hit+0.13", "peak", 0.7, 1.0, 0.8, 0.3),
          L("ef.crackle", "Hit+0.3", "start", 0.35, 1.0, 1.7, 0.9)],
    hit=[_hit("ef.smack", 0.6, 1.12, 0.14), _hit("ef.sear", 0.3, 1.2, 0.25, 0.02)])
# X: the knee kindles (0.03 to 0.30); it drives up on Hit (the heavy whoosh peaks there) and the crown of flame
# bursts off it; the knee lands over the one boom; the ground under it burns and crackles to about 2.5
RECIPES["burning_knee"] = recipe(
    "Burning Knee (X)",
    cast=[L("ef.kindle", 0.03, "start", 0.5, 0.95, 0.27, 0.05),
          L("ef.swing", "Hit", "peak", 0.85, 0.95),
          L("ef.burst", "Hit", "start", 0.7, 1.1, 0.9, 0.4),
          L("ef.embers", "Hit+0.35", "start", 0.4, 1.0, 2.0, 1.0)],
    hit=[_hit("ef.thud", 1.0, 1.0, 0.8), H("boom.heavy", 0.4)])
# C: both elbows kindle (0.03 to 0.30); the first elbow cuts across on Hit (a whoosh and a slash of flame); the
# second comes up on Hit2 (0.40) and bursts over the one deep boom; the cracked, scorched ground burns to about 2.9
RECIPES["elbow_burst"] = recipe(
    "Elbow Burst (C)",
    cast=[L("ef.kindle", 0.03, "start", 0.55, 0.9, 0.27, 0.05),
          L("ef.swing", "Hit", "peak", 0.7, 1.1, 0.25, 0.08),
          L("ef.flare", "Hit", "peak", 0.5, 1.0, 0.3, 0.1),
          L("ef.swing", "Hit2", "peak", 0.85, 0.9),
          L("ef.burst", "Hit2", "start", 0.9, 0.92, 1.2, 0.5),
          L("boom.heavy", "Hit2", "start", 0.4),
          L("ef.embers", "Hit2+0.4", "start", 0.45, 1.0, 2.4, 1.2)],
    hit=[_hit("ef.thud", 1.0, 0.95, 0.7)])

# each recipe's level, measured on the offline mix (tools/sound_ear.py render: every option, every take): its
# loudest case lands at about 0.90
FIT = {
    "ember_fist.m1.1": 0.87,
    "ember_fist.m1.2": 0.85,
    "ember_fist.m1.3": 0.85,
    "ember_fist.m1.4": 0.8,
    "jab_flurry": 0.86,
    "burning_knee": 0.78,
    "elbow_burst": 0.72,
}
for _k, _s in FIT.items():
    _level(RECIPES[_k], _s)
