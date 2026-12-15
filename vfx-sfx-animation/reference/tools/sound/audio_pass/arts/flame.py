"""Flame (fire, a Common Art whose sounds were rebuilt to the Arts' bar, the owner 2026-11-10: "make the sounds better
for these four just like you did with the other arts"): quick, fierce fire off the fists. A whoosh of flame swiping
past, a short roaring blast, a flame catching and flaring up, a fireball thrown and exploding, a wall of fire
bursting outward, heat rumbling up into a roaring column, a flamethrower's jet, and after every move the fire it left
fluttering, crackling and dying to embers. Never Phoenix's huge warm swell and wings, never Ghostfire's hollow eerie
flame, never Lava's bubbling rock, never Smoke's hiss.

The effects are unchanged (PowerFX `flame`): only the sounds were rebuilt, on the effect's own beats.

Flame was a Phase 1 group: its pool "fire", its slots and its recipes moved here from slots.py and recipes.py (the old
fire_fist.*, fireball.*, flame_ring.*, inferno_pillar.*, flame_jet.* slots are gone; flame.m1.* were picked again).
Its tab stays where it was on the board (recipes.GROUPS).

The library's fire is a few big series (Fire Whoosh 100 takes, Fire Burst 51, Pyro Fire Ball Burst 49, Torch Lighter
38) that Phoenix and the lantern blades also play takes of; a series that big is many recordings (sound_ear's
SHARED_FAMILY), and Flame's slots spread thinner over them ("takes": 2).
"""
from arts.common import DESIGNED
from kit import H, L, recipe

GROUP = "Flame"
ITEM = "flame"
IDENTITY = "fire"
LEVEL = {"gain": 1.3, "near": 16}

POOLS = {
    "fire": ["fire whoosh", "fire burst", "fireball", "flame", "fire explosion", "burning", "torch", "flamethrower",
             "fire roar", "blaze", "ignite", "gas explosion", "explosion", "searing", "fire crackle", "inferno",
             # 2026-11-10: the Art-level pass
             "bonfire", "campfire", "fire crackling", "flame burst", "flame whoosh", "fire blast", "fire ignite",
             "fire flare", "flare up", "backdraft", "fire rumble", "fire swell", "fire hiss", "fire sizzle",
             "embers", "fire jet", "blowtorch", "gas burner", "propane", "fire pass by", "fire tornado",
             "wildfire", "forest fire", "big fire", "fire wind", "pyro", "fire", "flames", "fire burning",
             "fire roaring", "flame roar", "gas fire", "fire ball"],
}
SOURCE = {
    "fire": ["fire", "flame", "burn", "torch", "pyro", "blaze", "inferno", "kerosene", "napalm", "ignit",
             "flamethrower", "ember", "scorch", "sear", "combust", "propane", "molotov", "gas whoosh",
             "fireplace", "campfire", "bonfire", "backdraft", "blowtorch", "wildfire"],
}
DENY = {
    "fire": DESIGNED + ["pig", "water", "boil", "steam", "dirt", "thunder", "cloth", "air", "lava", "rocket",
                        "model", "amateur", "fireworks", "firework", "match", "matches", "candle", "cigarette",
                        "pipe", "flicking", "stove", "kitchen", "pan", "grill", "bbq", "barbecue", "oven",
                        "furnace", "jet", "phased", "flanging", "extinguisher", "hose", "rain", "cannon", "mortar",
                        "grenade", "hollow", "eerie", "toxic", "electrical", "metal", "glass", "door", "house",
                        "building", "truck", "alarm", "siren", "department", "fighter", "fighters", "station",
                        "hydrant", "drill", "ice", "snow", "paper", "newspaper", "cardboard", "book", "plastic",
                        "incense", "sparkler", "sparklers", "popcorn", "bacon", "frying", "fry", "cooking",
                        "interior", "distant", "light", "small", "tiny", "gentle", "quiet", "soft", "arrow",
                        "sword", "whip", "balloon", "tires", "breath", "dragon", "monster", "creature", "wings",
                        "wing", "bird", "sizzling meat", "meat", "chimney", "wood stove", "heater", "boiler",
                        "pilot", "welding", "weld", "cutting", "boat", "stealth", "ignition"],
}

SLOTS = {
    # M1: a whoosh of flame off the fist peaking on Hit, the flames it leaves fluttering, a burst of fire on the body
    "flame.m1.swish": ("whoosh", "fire", "a quick whoosh of flame swiping past",
                       {"noise": 0.3, "events": 3, "takes": 2}),
    "flame.m1.flutter": ("cast", "fire", "flames fluttering and crackling for a moment",
                         {"noise": 0.7, "events": 30, "takes": 2}),
    "flame.m1.hit": ("impact", "fire", "a burst of fire hitting with a crackle",
                     {"noise": 0.3, "events": 4, "len": (0.08, 2.0), "takes": 2, "first": True}),
    "flame.m1.fin": ("impact", "fire", "a fiery explosion bursting with a roar",
                     {"noise": 0.3, "events": 5, "takes": 2}),
    # the Art's own roles: a flame catching, a short roaring blast, heat drawn in
    "flame.ignite": ("cast", "fire", "a flame igniting and flaring up", {"noise": 0.5, "takes": 2}),
    "flame.blast": ("impact", "fire", "a short roaring blast of flame, a punch of fire",
                    {"noise": 0.3, "events": 4, "takes": 2}),
    "flame.draw": ("cast", "fire", "fire being drawn in with a rising whoosh of flame", {"noise": 0.5, "takes": 2}),
    # the fireball: thrown, flying, exploding
    "flame.throw": ("whoosh", "fire", "a fireball whooshing past as it is thrown",
                    {"noise": 0.4, "events": 3, "len": (0.2, 4.5), "takes": 2}),
    "flame.flight": ("loop", "fire", "a fireball burning and roaring as it flies", {"takes": 2}),
    "flame.explode": ("impact", "fire", "a fireball exploding in a burst of flames",
                      {"noise": 0.3, "events": 5, "len": (0.3, 5.0), "takes": 2}),
    # the ring, the jet
    "flame.wall": ("crash", "fire", "a wall of fire bursting outward with a roar",
                   {"noise": 0.5, "events": 6, "takes": 2}),
    "flame.jet": ("whoosh", "fire", "a jet of flame blasting like a flamethrower",
                  {"noise": 0.4, "events": 3, "len": (0.2, 3.0), "takes": 2}),
    # the ultimate: the heat building, the column erupting, its roar, what is left burning
    "flame.charge": ("cast", "fire", "fire rumbling and crackling as heat builds",
                     {"noise": 0.9, "events": 80, "takes": 2}),
    "flame.erupt": ("crash", "fire", "a huge column of fire erupting upward with a roar",
                    {"noise": 0.5, "events": 8, "takes": 2}),
    "flame.roar": ("loop", "fire", "a roaring tornado of fire", {"takes": 2}),
    "flame.burn": ("after", "fire", "a fire left burning and crackling", {"takes": 2}),
}

DRAFT = {
    "flame.m1.1-3": [("flame.m1.swish", "release", "peak", "pitches 1.04, 0.97, 1.08"),
                     ("flame.m1.flutter", "aftermath", "start", "the tongues die, release + 0.1"),
                     ("flame.m1.hit", "impact", "start", "")],
    "flame.m1.4": [("flame.m1.swish", "release", "peak", "pitch 0.88"), ("flame.blast", "release", "start", ""),
                   ("flame.m1.fin", "impact", "start", ""), ("boom.heavy", "impact", "start", "0.35")],
    "fire_fist": [("flame.m1.swish", "release", "peak", "the left hook on Hit1"),
                  ("flame.blast", "release", "start", "Hit1 small, Hit the lance"),
                  ("flame.m1.fin", "release", "start", "the tip blast, + 0.05"),
                  ("flame.m1.flutter", "aftermath", "start", "")],
    "fireball": [("flame.ignite", "charge", "start", "the ball spins up"), ("flame.throw", "release", "peak", ""),
                 ("flame.flight", "loop-start", "", ""), ("flame.explode", "land", "start", "with boom.heavy"),
                 ("flame.burn", "land", "start", "the scorch burns, + 0.25")],
    "flame_ring": [("flame.draw", "charge", "start", ""), ("flame.wall", "release", "start", "Hit, with boom.heavy"),
                   ("flame.wall", "pulse", "start", "Hit2, lower"), ("flame.burn", "aftermath", "start", "")],
    "inferno_pillar": [("flame.charge", "charge", "start", "the riser, cut on the release"),
                       ("flame.blast", "charge", "start", "three spurts"),
                       ("flame.erupt", "release", "start", "with ult.boom"),
                       ("flame.wall", "release", "start", "the cap blooms, + 0.12"),
                       ("flame.roar", "loop-start", "", "1.1 s, the column"),
                       ("flame.blast", "pulse", "start", "four pulses, each lower"),
                       ("flame.burn", "aftermath", "start", "the small fires, to 5.6 s")],
    "flame_jet": [("flame.ignite", "charge", "start", ""), ("flame.jet", "release", "start", "the dash"),
                  ("flame.blast", "release", "start", ""), ("flame.m1.fin", "land", "start", "with land.thud")],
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
# Locked to PowerFX's `flame` (what plays in the game). Every move has the same four roles: the flame catching or the
# heat drawn in through the wind-up, the release on the hit frame (a whoosh of flame peaking there, the blast), the
# contact (fire bursting on the body, the fireball exploding where it lands), and the aftermath: the fire the move
# left fluttering and crackling until the effect's last flames are out. Times after the release are written from the
# clip's marker. boom.heavy sits only under the heavy beats, ult.boom once (the eruption).
RECIPES = {}
# the fist is alight through the swing; on Hit (0.167) a blast of fire shoots 7 studs past it; its tongues and embers
# die over the next 0.8 s
for _i, _p in ((1, 1.04), (2, 0.97), (3, 1.08)):
    RECIPES[f"flame.m1.{_i}"] = recipe(
        f"Flame fist {_i} (M1 {_i})",
        cast=[L("flame.m1.swish", "Hit", "peak", 0.75, _p),
              L("flame.m1.flutter", "Hit+0.1", "start", 0.3, _p, 0.6, 0.3)],
        hit=[_hit("flame.m1.hit", 0.8, _p, 0.9)])
# the kick (Hit 0.233): a 5-stud blast, a wide dark crescent of fire and a burst 2 studs ahead; soot hangs after
RECIPES["flame.m1.4"] = recipe(
    "Flame finisher (M1 4)",
    cast=[L("flame.m1.swish", "Hit", "peak", 0.8, 0.88),
          L("flame.blast", "Hit", "start", 0.6, 0.95, 0.7, 0.3),
          L("flame.m1.flutter", "Hit+0.15", "start", 0.3, 0.92, 1.0, 0.5)],
    hit=[_hit("flame.m1.fin", 0.75, 1.0, 1.2), H("boom.heavy", 0.35)])
# Z: the left hook on Hit1 (0.167, a small blast); heat is drawn into the right fist; on Hit (0.30) a lance of fire
# shoots 14 studs and bursts at its tip at +0.05, the biggest piece; the fist pours flame down the line to 0.52 and
# the last tongues die at about 1.1
RECIPES["fire_fist"] = recipe(
    "Fire Fist (Z)",
    cast=[L("flame.m1.swish", "Hit1", "peak", 0.6, 1.1),
          L("flame.blast", "Hit1", "start", 0.55, 1.15, 0.3, 0.1),
          L("flame.blast", "Hit", "start", 0.85, 0.92, 0.9, 0.3),
          L("flame.m1.fin", "Hit+0.05", "start", 0.6, 1.0, 1.0, 0.4),
          L("flame.m1.flutter", "Hit+0.25", "start", 0.35, 1.0, 1.2, 0.6)],
    hit=[_hit("flame.m1.hit", 0.55, 1.0, 0.6)])
# X: the ball spins up in the hand (0.04 to 0.30, a flame catching); on Hit it is thrown (the whoosh peaks there); it
# burns down its line (the travel loop); where it lands it explodes over the one boom, flinging fireballs and embers;
# the scorch burns and smokes for 3 s
RECIPES["fireball"] = recipe(
    "Fireball (X)",
    cast=[L("flame.ignite", 0.04, "start", 0.6, 1.0, 0.26, 0.04),
          L("flame.throw", "Hit", "peak", 0.85, 1.0, 1.0, 0.3)],
    travel="flame.flight",
    shot=[L("flame.explode", 0.0, "start", 0.9, 1.0, 2.0, 0.8),
          L("boom.heavy", 0.0, "start", 0.35),
          L("flame.burn", 0.25, "start", 0.35, 1.0, 2.2, 1.0)],
    hit=[_hit("flame.m1.hit", 0.5, 0.95, 0.6)])
# C: heat is drawn in from 9 studs round (0.03 to 0.30); on Hit a ring of fire races out over the ground and a wall of
# flame stands up in it (over a low boom); on Hit2 (0.50) a second, smaller ring; the last flames are out at about
# 1.2 and the scorch smokes to 2.8
RECIPES["flame_ring"] = recipe(
    "Flame Ring (C)",
    cast=[L("flame.draw", 0.03, "start", 0.6, 1.0, 0.27, 0.04),
          L("flame.wall", "Hit", "start", 0.9, 1.0, 1.2, 0.5),
          L("boom.heavy", "Hit", "start", 0.3),
          L("flame.wall", "Hit2", "start", 0.7, 0.88, 1.0, 0.4),
          L("flame.burn", "Hit2+0.2", "start", 0.4, 1.0, 1.8, 0.9)],
    hit=[_hit("flame.m1.hit", 0.45, 1.0, 0.5)])
# V: the sigil burns in and the heat builds (the riser, cut on the release); spurts of fire break from the cracks
# (0.66, 0.78, 0.88, each lower); on Hit (1.0) the column erupts over the one deep boom and its cap blooms at +0.12;
# it roars while it is fed (the bed, to 2.1), a burst climbing it on each later pulse (1.2 to 1.8, each lower); it
# collapses at 2.1 to 2.4 and six small fires burn round the scorch to about 4.7
RECIPES["inferno_pillar"] = recipe(
    "Inferno Pillar (V, ultimate)",
    cast=[L("flame.charge", 0.05, "start", 0.6, 1.0, 0.95, 0.06),
          L("flame.blast", 0.66, "start", 0.35, 1.3, 0.2, 0.06),
          L("flame.blast", 0.78, "start", 0.4, 1.2, 0.2, 0.06),
          L("flame.blast", 0.88, "start", 0.45, 1.1, 0.2, 0.06),
          L("flame.erupt", "Hit", "start", 0.95, 1.0, 2.2, 0.9),
          L("ult.boom", "Hit", "start", 0.8),
          L("flame.wall", "Hit+0.12", "start", 0.5, 0.8, 0.9, 0.4),
          L("flame.blast", "Hit+0.2", "start", 0.5, 1.0, 0.4, 0.12),
          L("flame.blast", "Hit+0.4", "start", 0.5, 0.94, 0.4, 0.12),
          L("flame.blast", "Hit+0.6", "start", 0.5, 0.88, 0.4, 0.12),
          L("flame.blast", "Hit+0.8", "start", 0.55, 0.82, 0.5, 0.15),
          L("flame.burn", "Hit+1.1", "start", 0.55, 1.0, 3.6, 1.5)],
    loop=("flame.roar", "Hit", 1.1),
    hit=[_hit("flame.m1.hit", 0.4, 0.9, 0.4)])
# F: a flame catches at the feet (0.05); on Move (0.30) a burst behind and the body becomes a comet for the dash (the
# jet, 0.25 s); on Land (0.667) a burst and a ring on the ground with the thud of the feet; soot and scorch after
RECIPES["flame_jet"] = recipe(
    "Flame Jet (F)",
    cast=[L("flame.ignite", 0.05, "start", 0.5, 1.2, 0.24, 0.04),
          L("flame.jet", "Move", "start", 0.9, 1.0, 0.4, 0.1),
          L("flame.blast", "Move", "start", 0.6, 1.05, 0.5, 0.2),
          L("flame.m1.fin", "Land", "start", 0.6, 1.1, 0.9, 0.4),
          L("land.thud", "Land", "start", 0.6),
          L("flame.m1.flutter", "Land+0.1", "start", 0.3, 1.0, 1.2, 0.6)],
    hit=[_hit("flame.m1.hit", 0.6, 1.0, 0.6)])
EFFECTS = {}

# each recipe's level (_level), measured on the offline mix (tools/sound_ear.py render's own mix, every option): its
# loudest option's peak lands at 0.86 for M1 strikes, 0.93 for the finisher and the skills, 0.96 for the ultimate
FIT = {
    'flame.m1.1': 0.966,
    'flame.m1.2': 0.977,
    'flame.m1.3': 0.966,
    'flame.m1.4': 1.0,
    'fire_fist': 0.679,
    'fireball': 0.921,
    'flame_ring': 0.903,
    'inferno_pillar': 0.744,
    'flame_jet': 0.795,
}
for _k, _s in FIT.items():
    _level(RECIPES[_k] if _k in RECIPES else EFFECTS[_k], _s)

# ------------------------------------------------------------------ 2026-12-04: ElevenLabs takes, the Art's own module
# (the user: "overhaul the four starter ... powers ... and make sure the sounds and everything is perfect for the new 4
# and also do sand") Every slot above is one ElevenLabs take now (audio/eleven/manifest.json: its prompt, made once,
# 17 credits; shaped, uploaded and registered by tools/eleven_sfx.py), and the effects are Flame's own module
# (src/client/Fighting/Arts/Flame.luau). The recipes keep the server's beats they were written on (the hit frame and its
# pulses did not move); what the new effects changed is written here.
from arts.eleven import reprompt  # noqa: E402

SLOTS = reprompt(SLOTS)

# Fire Fist: the new clip is one great punch that lands on Hit (the jab is gone): the lance leaves the fist there, its
# far end bursts at +0.07, the second hit throws a crown of fire up at the far end at +0.1, and the line it ran burns
# for 2 s.
RECIPES["fire_fist"] = _level(recipe(
    "Fire Fist (Z)",
    cast=[L("flame.draw", 0.03, "start", 0.5, 1.1, 0.27, 0.04),
          L("flame.m1.swish", "Hit", "peak", 0.7, 0.95),
          L("flame.blast", "Hit", "start", 0.9, 0.92, 0.9, 0.3),
          L("flame.m1.fin", "Hit+0.07", "start", 0.7, 1.0, 1.2, 0.4),
          L("flame.blast", "Hit+0.1", "start", 0.6, 0.85, 0.7, 0.3),
          L("flame.burn", "Hit+0.3", "start", 0.35, 1.0, 2.2, 1.0)],
    hit=[_hit("flame.m1.hit", 0.55, 1.0, 0.6)]), 0.7)
# Inferno Pillar: the column stands 1.3 s now (the bed), and the crater burns for 5 s after it.
RECIPES["inferno_pillar"]["loop"] = ("flame.roar", "Hit", 1.3)
for _layer in RECIPES["inferno_pillar"]["cast"]:
    if _layer["slot"] == "flame.burn":
        _layer["at"], _layer["span"], _layer["fade"] = "Hit+1.3", 4.6, 2.0
