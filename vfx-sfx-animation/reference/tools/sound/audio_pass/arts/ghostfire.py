"""Ghostfire (fire): spectral flame that drifts and curls the wrong way. Fire made eerie: deep, slow, hollow flame
roars (torches, burners, guttering fires, pitched down in the recipes) with a howling wind under them, hollow eerie
swells, and the dry crackle of a wildfire spreading. Never Flame's bright fast whooshes and never Phoenix's huge
warm roar: low, hollow, haunted.

Library (2026-11-08): the fire library outside Flame's families (torch roars, gas burners, blowtorches, fire
tornados, campfires and brush fires), eerie and howling winds (Choral Wind Exhale Eerie is a voice: banned).
"""
from arts.common import DESIGNED
from kit import H, L, recipe

GROUP = "Ghostfire"
ITEM = "ghostfire"
IDENTITY = "ghostfire"
LEVEL = {"gain": 1.3, "near": 16}

POOLS = {
    # deep, slow, heavy whooshes (the flame's motion, pitched down further in the recipes)
    "ghostfire_whoosh": ["slow whoosh", "deep whoosh", "heavy whoosh", "whoosh low", "whoosh rumble", "big whoosh",
                         "whoosh sweep", "whoosh giant"],
    "ghostfire": ["torch roar", "gas burner", "blowtorch", "burner", "flame roar", "fire tornado", "fire swirl",
                  "flame flutter", "low fire", "fire rumble", "fire whoosh low", "deep fire", "brush fire",
                  "wildfire", "forest fire", "bonfire", "burning", "fire burst", "flame burst", "fire pass by",
                  "flare", "torch", "pyro explosion", "gas fire"],
    # (2026-11-10) hollow air nobody else plays: low tube sucks and reversed sucks for anything drawn in, a soul's
    # slice, low booming pass-bys (the library's spirit and ghost whooshes stay banned: designed, DENY_ALL)
    "ghostfire_hollow": ["soul slice", "tube sucks", "reverse suck", "boom pass by"],
    "ghostfire_wind": ["eerie wind", "howling wind", "wind howl", "cave wind", "hollow wind", "haunted wind",
                       "wind moan", "mournful wind", "desolate wind", "wind whistle", "draft", "wind", "wind whoosh", "wind gust", "wind howl", "whirlwind", "wind swirl", "storm wind", "gust"],
}
SOURCE = {
    "ghostfire_whoosh": ["whoosh", "swoosh"],
    "ghostfire": ["fire", "flame", "burn", "torch", "blaze", "burner", "blowtorch", "flare", "inferno", "bonfire",
                  "wildfire", "ember", "pyro"],
    "ghostfire_wind": ["wind", "howl", "moan", "draft", "gust", "eerie", "hollow"],
    "ghostfire_hollow": ["soul", "tube suck", "reverse suck", "boom pass"],
}
DENY = {
    "ghostfire_whoosh": DESIGNED + ["sonic", "synth", "magic", "sword", "blade", "knife", "rope", "whip", "stick", "rod",
                                    "dowel", "bamboo", "ruler", "rake", "wood", "cloth", "robe", "fabric", "cape",
                                    "flag", "fan", "metal", "sci", "fi", "electric", "car", "shark", "fingers",
                                    "lung", "punch", "punches", "water", "liquid", "bubble", "fire", "flame", "time",
                                    "suction", "airy", "fast", "quick", "short", "high",
                                    # (2026-11-10) whoosh families other Arts play: Ghostfire keeps its own
                                    "giant swish", "rumbling pass by", "reverse swoosh", "kerosene", "crackly airy",
                                    "howling wind light", "creak deep"],
    "ghostfire": DESIGNED + ["road", "synth", "magic", "water", "hose", "extinguisher", "rain", "gun", "flare gun", "match",
                             "matches", "candle", "rocket", "jet", "thunder", "lava", "camera", "flash", "metal",
                             "pig", "air", "incense", "tires", "car", "computer", "plastic", "boil",
                             # (2026-11-10) every fire family Flame and Phoenix already play: Ghostfire must not
                             # sound like them, so its fire is the gas fire's long hollow roar and the fireball
                             # pass-by (nobody else's; the pyro explosions are heard as gunshots, the lighter drawn
                             # through a pipe is a click over a near-silent flame)
                             "torch o fire", "wind whipped", "fire whoosh", "toxic fire", "fire burst",
                             "flame flutter", "torch lighter", "macho destructo", "dual torch", "pyro fire ball",
                             "fireplace", "fireball burning", "fireball sizzle", "flame licks", "fire sheet",
                             "kerosene", "shock wave", "fireball 1", "fireball 2", "rain of fire", "fireworks"],
    "ghostfire_hollow": DESIGNED + ["synth", "synthy", "electric", "electronic", "laser", "sci", "fi", "metallic",
                                    "metal", "tonal", "water", "liquid", "bubble", "screams", "scream", "shriek",
                                    "sand"],
    "ghostfire_wind": DESIGNED + ["metal", "squeal", "winding", "wrench", "ratchet", "gear", "cosmic", "melodic", "choral", "vocal", "gods", "whistle", "siren", "tunnel", "turbo", "shaft",
                                  "basement", "interior", "data", "rain", "thunder", "water", "fire", "chime",
                                  "chimes", "wolves", "wolf", "flag", "sail", "door", "window", "hurricane", "desert",
                                  "sand", "dust", "lung", "fingers", "cloth", "wood", "pig",
                                  # (2026-11-10) wind families Gust and Sand play
                                  "distant airy swells", "attic wind", "howling wind light", "barstow"],
}
# (CLAP hears any whoosh as flames and any thump as rocks: those negatives stay off whooshy or thumpy sources,
# whose titles already prove what they are)
NOT = {"ghostfire_whoosh": ["water", "metal", "ice"], "ghostfire": ["water", "metal", "ice"], "ghostfire_wind": ["water", "metal", "ice"],
       "ghostfire_hollow": ["water", "metal", "ice"]}
GENERIC = {"ghostfire": "the sound of a deep hollow fire roaring with an eerie howling wind"}

SLOTS = {
    # M1: a deep slow whoosh aligned by its peak to Hit (pitched down), the howl trailing (ghost.howl cut short),
    # a hollow low whomp; the finisher a deep booming whomp with the surge's fire flaring under it
    "ghost.m1.swish": ("whoosh", "ghostfire_whoosh", "a deep slow heavy whoosh rushing past", {"noise": 0.2,
                       "events": 3}),
    "ghost.m1.hit": ("impact", "ghostfire_hollow", "a deep hollow thump of air, a low heavy whomp",
                     {"noise": 0.3, "events": 3, "len": (0.08, 3.0)}),
    "ghost.m1.fin": ("impact", "ghostfire_whoosh", "a huge deep booming whomp, a low heavy blast of air",
                     {"noise": 0.3, "events": 4, "len": (0.08, 3.0)}),
    # skills: the wisp thrown and flying (its burst is the surge, short and low), the jet's flame (also every
    # aftermath's burning bed, with the howl: 2026-11-10, the wildfire slot went, its fire was Flame's and Phoenix's)
    "ghost.wisp.launch": ("whoosh", "ghostfire_hollow", "a heavy deep whoosh of something thrown hard",
                          {"noise": 0.3, "events": 3, "takes": 2}),
    "ghost.flame": ("loop", "ghostfire", "a steady roar of gas fire streaming, a hollow jet of flame",
                    {"takes": 1, "need": ["gas fire"], "first": True}),
    # the ultimate: a deep whoosh swelling (the riser), the serpent's roaring surge, the howl while it travels
    "ghost.charge": ("cast", "ghostfire_whoosh", "a deep heavy whoosh swelling and rising slowly",
                     {"noise": 0.6, "events": 12}),
    "ghost.surge": ("crash", "ghostfire", "a huge deep roaring surge of fire sweeping forward",
                    {"noise": 0.4, "events": 6, "takes": 1, "need": ["gas fire"]}),
    "ghost.howl": ("loop", "ghostfire_wind", "a long eerie howling wind moaning through a cave"),
    # (2026-11-10) the hollow air: a low suck for anything drawn in, a deep boom rolling past under the big releases,
    # a soft eerie slice for the strikes' crescents
    "ghost.suck": ("whoosh", "ghostfire_hollow", "a low hollow suck of air drawn in, a reversed whoosh",
                   {"noise": 0.3, "events": 3, "len": (0.15, 2.5), "takes": 2}),
    "ghost.boom": ("crash", "ghostfire_hollow", "a deep low boom rolling past, a hollow booming rumble",
                   {"noise": 0.3, "events": 6, "len": (0.5, 6.0), "takes": 2}),
    "ghost.slice": ("whoosh", "ghostfire_hollow", "a soft hollow airy slice, an eerie swipe through the air",
                    {"noise": 0.3, "events": 3, "takes": 2}),
}

DRAFT = {
    "ghostfire.m1.1-3": [("ghost.m1.swish", "release", "peak", "pitched down: 0.82, 0.78, 0.86"),
                         ("ghost.howl", "release", "start", "the howl cut short: vol 0.4, span 0.6"),
                         ("ghost.m1.hit", "impact", "start", "pitch 0.85")],
    "ghostfire.m1.4": [("ghost.m1.swish", "release", "peak", "pitch 0.72"), ("ghost.howl", "release", "start",
                       "span 1.2, vol 0.45"), ("ghost.m1.fin", "impact", "start", "pitch 0.8"),
                       ("ghost.surge", "impact", "start", "the fire flaring: vol 0.6, span 0.8, pitch 0.85")],
    "ghost_fist": [("ghost.m1.swish", "release", "peak", "pitch 0.8"), ("ghost.m1.fin", "impact", "start",
                   "pitch 0.9"), ("ghost.surge", "impact", "start", "vol 0.5, span 0.6")],
    "wisp_comet": [("ghost.wisp.launch", "release", "peak", "pitch 0.85"), ("ghost.flame", "loop-start", "",
                   "travel, pitch 0.8"), ("ghost.surge", "impact", "start", "shot end, span 1.0, pitch 0.8")],
    "wildfire": [("ghost.m1.hit", "release", "start", ""), ("ghost.wildfire", "release", "start",
                 "span 4, fade 1.5"), ("ghost.m1.hit", "pulse", "start", "vol 0.5, each its own pitch")],
    "ghost_serpent": [("ghost.charge", "charge", "end", "the riser"), ("ghost.surge", "release", "start",
                      "span 3, pitch 0.8"), ("ult.boom", "release", "start", "0.7"), ("ghost.howl", "loop-start", "",
                      "while the serpent travels"), ("ghost.wildfire", "aftermath", "start",
                      "span 5, fade 2, pitch 0.8")],
    "wisp_jet": [("ghost.wisp.launch", "release", "start", "the take-off"),
                 ("ghost.flame", "loop-start", "", "loop seconds 0, pitch 0.8")],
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


# ------------------------------------------------------------------ phase 2: the recipes (2026-11-10)
# Locked to src/client/Arts/Ghostfire.luau (the effects the owner approved; the serpent's look is still being reworked,
# its beats stay): M1 contact on Hit (0.167, the kick 0.233); Ghost Fist's draw 0 to 0.30, the geyser 0.30, the crest
# bursting 0.40, the flames burning to ~3.0; Wisp Comet's lantern 0 to 0.30 with rings at 0.08 and 0.18, the throw
# 0.30, the comet's flight and its soul burst; Wildfire's field 0.30, the leaps 0.17 before each pulse (0.33, 0.53,
# 0.73) landing on 0.50/0.70/0.90, the field burning to ~3.4; Ghost Serpent's rift and rise (0.12), perch (0.50),
# eyes (0.60), spurts (0.70/0.82/0.92), the rear-up (0.80 to 0.97), the strike (1.00), the dive (1.17), the run with
# six bites (1.204 to 2.222), the climb (2.22 to 2.64), the burst (2.64), the trail burning to ~6.4 and the ghost
# looking back (4.54); Wisp Jet's take-off on Move (0.30), the 5 s flight, the landing (5.30). No server effects.
# Ghostfire is fire made eerie, nothing like Flame, Phoenix or Lava: deep hollow whooshes and sucks, the gas fire's
# long hollow roar pitched down (nobody else's fire), the eerie howling wind as its breath and its wail, low booms
# rolling past; boom.heavy only under the finisher, ult.boom once (the serpent's dive).
RECIPES = {}
for _i, _p in ((1, 0.86), (2, 0.94), (3, 0.9)):
    RECIPES[f"ghostfire.m1.{_i}"] = recipe(
        f"Ghostfire strike {_i} (M1 {_i})",
        cast=[L("ghost.m1.swish", "Hit", "peak", 0.6, _p, 1.3),
              L("ghost.howl", "Hit+0.03", "start", 0.2, _p + 0.22, 0.5, 0.3)],
        hit=[_hit("ghost.m1.hit", 0.8, _p, 0.3)])
# the kick: a wide hollow whoosh, the cold flame bursting open in a short roar, the halo of wisps breathing round it;
# on the body the deep booming whomp and the one soft thump
RECIPES["ghostfire.m1.4"] = recipe(
    "Ghostfire kick (M1 4)",
    cast=[L("ghost.m1.swish", "Hit", "peak", 0.65, 0.78, 1.3),
          L("ghost.surge", "Hit+0.02", "start", 0.4, 0.85, 0.6, 0.3),
          L("ghost.howl", "Hit+0.03", "start", 0.3, 1.0, 0.8, 0.4)],
    hit=[_hit("ghost.m1.fin", 0.8, 0.9, 0.8), H("boom.heavy", 0.3)])
# Z: whispers spiralling into the palm (0 to 0.30) and a deep rush cresting on Hit; the geyser (0.30) a hollow roar of
# cold flame; the crest bursting (0.40) in a low boom rolling past, a bright slice as the willow pours, the wisps'
# breath going out; the cold fire burning on with the whispers to ~3.0
RECIPES["ghost_fist"] = recipe(
    "Ghost Fist (Z)",
    cast=[L("ghost.howl", 0.0, "start", 0.25, 1.2, 0.32, 0.1),
          L("ghost.charge", "Hit", "peak", 0.45, 0.9, 1.0),
          L("ghost.surge", "Hit", "start", 0.6, 0.88, 0.9, 0.5),
          L("ghost.boom", "Hit+0.1", "peak", 0.75, 0.9, 1.5),
          L("ghost.slice", "Hit+0.1", "start", 0.35, 1.25, 0.4, 0.15),
          L("ghost.howl", "Hit+0.12", "start", 0.35, 1.0, 1.4, 0.8),
          L("ghost.flame", "Hit+0.6", "start", 0.3, 0.8, 2.2, 1.4)],
    hit=[_hit("ghost.m1.hit", 0.6, 0.9, 0.3)])
# X: the lantern's breathy rising whispers (0 to 0.30) and two rings closing in soft sucks (0.08, 0.18, the second
# tighter and higher); the throw (0.30) a hollow sucking whoosh peaking on the release; the comet's wail while it flies;
# where it strikes a low boom rolling past, a short roar of cold flame and the whispers whirling away
RECIPES["wisp_comet"] = recipe(
    "Wisp Comet (X)",
    cast=[L("ghost.howl", 0.0, "start", 0.3, 1.25, 0.32, 0.1),
          L("ghost.suck", 0.08, "start", 0.3, 1.3, 0.2, 0.06),
          L("ghost.suck", 0.18, "start", 0.3, 1.5, 0.15, 0.05),
          L("ghost.wisp.launch", "Hit", "peak", 0.7, 0.95, 1.6)],
    travel="ghost.howl",
    shot=[_hit("ghost.boom", 0.7, 0.95, 1.5), _hit("ghost.surge", 0.45, 0.9, 1.2),
          _hit("ghost.howl", 0.3, 1.15, 1.6, 0.15)],
    hit=[_hit("ghost.m1.hit", 0.6, 1.0, 0.3)])
# C: the cupped breathy whispers (0 to 0.30) and a rush cresting on Hit; the field springing up (0.30) in a wide roar of
# cold flame with a hollow whomp; the fire leaping in quick eerie slices (0.33, 0.53, 0.73) and catching where they land
# in a hollow booming whump, each further out and a step higher (0.50, 0.70, 0.90); the field burning cold with the
# whispers rising off it to ~3.4
RECIPES["wildfire"] = recipe(
    "Wildfire (C)",
    cast=[L("ghost.howl", 0.0, "start", 0.25, 1.0, 0.32, 0.1),
          L("ghost.charge", "Hit", "peak", 0.4, 0.95, 1.0),
          L("ghost.surge", "Hit", "start", 0.75, 0.8, 1.0, 0.5),
          L("ghost.m1.hit", "Hit", "start", 0.5, 0.75, 0.3, 0.12)]
    + [L("ghost.slice", f"Hit+{dt}", "start", 0.35, p, 0.35, 0.1) for dt, p in ((0.03, 1.2), (0.23, 1.3), (0.43, 1.4))]
    + [L("ghost.m1.fin", f"Hit+{dt}", "start", v, p, 0.4, 0.15)
       for dt, v, p in ((0.2, 0.38, 1.0), (0.4, 0.36, 1.08), (0.6, 0.34, 1.16))]
    + [L("ghost.flame", "Hit+0.7", "start", 0.35, 0.75, 2.6, 1.5),
       L("ghost.howl", "Hit+0.8", "start", 0.3, 0.9, 2.4, 1.5)],
    hit=[_hit("ghost.m1.hit", 0.35, 1.0, 0.3)])
# V: whispers rising all round the rift (0 to 0.95); the head breaking out (0.12) in a hollow eruption of cold flame;
# the perch (0.50) a slow hollow whoosh; its eyes (0.60) a bright slice and the wail's first low breath; spurts from
# its mouth (0.70, 0.82, 0.92, tighter each); the rear-up a reversed suck of the whole fire into 0.97 and a split second
# of near-silence; the strike (1.00) the wail itself with a rushing whoosh; the dive (1.17) the one deep boom and a
# roar of cold flame; the run's roaring gas fire to 2.22 with a bite on each hit (a snap and a breathy suck, further
# away each); the climb (2.22) a suck rising into the burst (2.64): a low boom rolling past, a roar and the wail
# breaking into whispers; the trail burning with whispers to ~6.4; the ghost's faint breath as it looks back (4.54)
_BITES = ((0.204, 0.45, 1.0), (0.407, 0.42, 1.06), (0.611, 0.39, 0.96), (0.815, 0.36, 1.04), (1.019, 0.33, 0.98),
          (1.222, 0.38, 0.92))
RECIPES["ghost_serpent"] = recipe(
    "Ghost Serpent (V, ultimate)",
    cast=[L("ghost.howl", 0.0, "start", 0.4, 0.9, 0.95, 0.2),
          L("ghost.surge", 0.12, "start", 0.55, 0.75, 0.8, 0.4),
          L("ghost.m1.swish", 0.5, "peak", 0.4, 0.75, 1.3),
          L("ghost.slice", 0.6, "start", 0.4, 1.4, 0.3, 0.1),
          L("ghost.howl", 0.6, "start", 0.35, 0.7, 0.35, 0.1)]
    + [L("ghost.charge", t, "peak", 0.3, p, 0.4) for t, p in ((0.7, 1.1), (0.82, 1.2), (0.92, 1.3))]
    + [L("ghost.suck", "Hit-0.03", "end", 0.6, 1.0),
       L("ghost.howl", "Hit", "start", 0.8, 1.0, 1.4, 0.6),
       L("ghost.wisp.launch", "Hit", "peak", 0.6, 0.85, 1.6),
       L("ult.boom", "Hit+0.17", "start", 0.8),
       L("ghost.surge", "Hit+0.17", "start", 0.55, 0.8, 1.2, 0.5)]
    + [L("ghost.slice", f"Hit+{dt}", "start", v, p, 0.3, 0.1) for dt, v, p in _BITES]
    + [L("ghost.suck", f"Hit+{round(dt + 0.03, 3)}", "start", round(v * 0.6, 3), round(p * 1.2, 3), 0.18, 0.06)
       for dt, v, p in _BITES]
    + [L("ghost.suck", "Hit+1.62", "end", 0.5, 1.2),
       L("ghost.boom", "Hit+1.64", "peak", 0.9, 0.85, 1.5),
       L("ghost.surge", "Hit+1.64", "start", 0.7, 0.9, 1.5, 0.7),
       L("ghost.howl", "Hit+1.66", "start", 0.5, 1.15, 2.0, 1.2),
       L("ghost.flame", "Hit+1.75", "start", 0.4, 0.75, 3.6, 2.0),
       L("ghost.howl", "Hit+2.0", "start", 0.3, 0.9, 3.2, 2.0),
       L("ghost.howl", "Hit+3.54", "start", 0.3, 0.75, 1.4, 0.8),
       L("ghost.slice", "Hit+4.2", "start", 0.25, 1.5, 0.3, 0.1)],
    loop=("ghost.flame", "Hit+0.17", 1.05),
    hit=[_hit("ghost.m1.fin", 0.4, 0.9, 0.45)])
# F: whispers spiralling up round the legs (0 to 0.30) and a breathy rush cresting on Move; the take-off (0.30) a
# hollow roar of cold flame and a sucking rush upward; the gas fire's steady roar for the 5 s flight; the landing
# (5.30) a soft hollow whoosh as the wisps scatter, their breath fading
RECIPES["wisp_jet"] = recipe(
    "Wisp Jet (F)",
    cast=[L("ghost.howl", 0.0, "start", 0.3, 1.1, 0.32, 0.1),
          L("ghost.charge", "Move", "peak", 0.4, 1.0, 0.8),
          L("ghost.surge", "Move", "start", 0.7, 0.9, 0.9, 0.4),
          L("ghost.wisp.launch", "Move", "peak", 0.5, 1.1, 1.6),
          L("ghost.m1.swish", "Move+5.0", "peak", 0.4, 1.0, 1.3),
          L("ghost.howl", "Move+5.02", "start", 0.25, 1.2, 0.8, 0.5)],
    loop=("ghost.flame", "Move", 0))
EFFECTS = {}

# each recipe's level (_level): its render peak at the target, no variant draw far past 1.0 (scratch tool fit.py)
FIT = {
    'ghostfire.m1.1': 1.41,
    'ghostfire.m1.2': 1.411,
    'ghostfire.m1.3': 1.414,
    'ghostfire.m1.4': 0.931,
    'ghost_fist': 1.157,
    'wisp_comet': 1.451,
    'wildfire': 1.104,
    'ghost_serpent': 0.848,
    'wisp_jet': 1.188,
}
for _k, _s in FIT.items():
    _level(RECIPES[_k] if _k in RECIPES else EFFECTS[_k], _s)
