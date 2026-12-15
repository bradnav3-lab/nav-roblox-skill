"""Sounds for the bow class (hunting bow) (the styles and ranged overhaul, 2026-11-11;
docs/STYLES_RANGED_OVERHAUL.md section 7, docs/ranged/bow.md). Everything is a bow or an arrow: the stave creaking
as the string is drawn, the arrow leaving with a snap and a quick whoosh, its hiss through the air, the thunk of it
going in, and for the rain many arrows whistling down and thudding into the ground. No element layers: the one bow
there is has none (Uncommon), and no sounds are built for tiers no weapon has.
"""
from arts.blade_kit import JUNK, fit, hit
from kit import L, recipe

GROUP = "Bow"
ITEM = "ranged_bow"
IDENTITY = "bw_weapon"
LEVEL = {"gain": 1.3, "near": 16}

POOLS = {
    # the library's arrows: "Arrow Out Whooshing Pass By" (the loose: a snap, then the whoosh away), "Arrow Pass
    # Bys ..." (the hiss), "Arrow In And Hit" (the thunk)
    "bw_weapon": ["arrow", "arrows", "arrow hit", "arrow pass by", "arrow whoosh", "arrow fly", "bow and arrow",
                  "arrow in", "arrow impact"],
    # "Bow Stretches Wood Creaking ...": a bow's own stave under the draw
    "bw_creak": ["bow creak", "bow stretch", "bow stretches", "wood creak"],
}
SOURCE = {"bw_weapon": ["arrow", "arrows"],
          "bw_creak": ["stretches", "stretch", "creak", "creaks", "creaking"]}
# (the "... In Landing In Mud" and "... By And Hit" takes are a long flight first and the hit at the end: a landing
# layer starts on its first sound, so they would thud seconds late)
DENY = {"bw_weapon": JUNK + ["crossbow", "gun", "bullet", "bullets", "ricochet", "ricochets", "flaming", "fire",
                             "magic", "laser", "dart", "darts", "blow", "mud"],
        "bw_creak": JUNK + ["door", "doors", "floor", "floorboard", "chair", "chest", "coffin", "gate", "nail",
                            "hammer", "pry", "prying", "ship", "boat", "stairs", "bed", "metal", "squeak",
                            "squeaking", "violin", "strings", "crack", "cracking", "splintering", "bursts",
                            "pressurized", "tree", "branch", "ice", "leather", "rope", "cloth", "rip"]}
NOT = {"bw_weapon": ["water", "fire", "ice"], "bw_creak": ["water", "fire", "ice", "metal"]}
# (an arrow's thunk is a hard transient, which CLAP also hears as a gunshot; the titles rule that out)
DROP_NEG = {"bw_weapon": ["a gunshot"]}
GENERIC = {"bw_weapon": "the sound of an arrow shot from a bow, hissing through the air and thudding in"}

SLOTS = {
    "bw.creak": ("cast", "bw_creak", "wood creaking and stretching under strain",
                 {"noise": 0.4, "events": 16, "len": (0.3, 3.0), "need": ["bow"]}),
    "bw.loose": ("whoosh", "bw_weapon", "an arrow whooshing away",
                 {"noise": 0.25, "events": 3, "len": (0.3, 1.7), "need": ["out"], "first": True}),
    "bw.hiss": ("whoosh", "bw_weapon", "an arrow hissing past through the air",
                {"noise": 0.25, "events": 2, "len": (0.15, 1.2), "need": ["pass bys"]}),
    "bw.thunk": ("impact", "bw_weapon", "an arrow impact",
                 {"noise": 0.25, "events": 2, "len": (0.08, 1.2), "need": ["in and hit"]}),
    # the flight's own hiss, looped on the arrow while it flies (a flight is under a second: one pass of a short
    # take; the library's long arrow files are many arrows in a row)
    "bw.fly": ("cast", "bw_weapon", "an arrow hissing past through the air",
               {"noise": 0.25, "events": 2, "len": (0.3, 1.6), "need": ["pass bys"]}),
}


# ------------------------------------------------------------------ the recipes (2026-11-11)
# Locked to src/client/Ranged/Bow.luau and docs/ranged/bow.md, on the clips' markers (art/anim/c_ranged_bow.py):
# Release is the frame the arrow leaves. Parts: cast (the archer), travel (the arrow's hiss, looped on its flight),
# shot (where it stops in the world), hit (on a body). At most three layers at once.
RECIPES = {}

# the stave creaks through the quick draw and is cut by the loose: the string's snap and the arrow's whoosh away,
# its hiss a beat behind; a thunk where it sticks in (the landing: it plays for a body too); on a body a light
# smack under it and a smaller, higher thunk a moment after (the shaft)
RECIPES["hunting_bow.m1.1"] = recipe(
    "Shot (M1)",
    cast=[L("bw.creak", 0.0, "start", 0.35, 1.25, 0.16, 0.04),
          L("bw.loose", "Release", "start", 0.9, 1.0, 0.5, 0.15),
          L("bw.hiss", "Release+0.06", "peak", 0.4, 1.1, 0.4, 0.15)],
    travel="bw.fly",
    shot=[hit("bw.thunk", 0.8, 0.9, 0.4)],
    hit=[hit("body.light", 0.45, 1.1), hit("bw.thunk", 0.5, 1.25, 0.3, 0.03)])

# Z: a long low creak building through the draw and a tighter one on top as it peaks; the loose a deeper, longer
# snap and whoosh with a bright snap over it, the heavy arrow's low hiss; it thunks in deep (a second, lower thunk
# a beat behind: the shaft's weight); through a body a low thunk and a smack
RECIPES["charged_shot"] = recipe(
    "Charged Shot (Z)",
    cast=[L("bw.creak", 0.0, "start", 0.55, 0.8, 0.3, 0.05),
          L("bw.creak", 0.12, "start", 0.4, 1.0, 0.18, 0.04),
          L("bw.loose", "Release", "start", 1.0, 0.82, 0.8, 0.3),
          L("bw.loose", "Release", "start", 0.5, 1.2, 0.3, 0.1),
          L("bw.hiss", "Release+0.08", "peak", 0.6, 0.8, 0.7, 0.3)],
    travel="bw.fly",
    shot=[hit("bw.thunk", 0.9, 0.72, 0.5), hit("bw.thunk", 0.5, 0.55, 0.5, 0.05)],
    hit=[hit("bw.thunk", 1.0, 0.85, 0.5), hit("body.light", 0.5, 0.9)])

# X: the creak of the high draw; the volley leaves as three snaps a twentieth apart; then on each of the five hit
# pulses (Release + 0.4, every 0.2) the arrows whistle down (a hiss peaking just before they land) and thud in
# (two thunks a twentieth apart, each wave its own pitch); on a body a light smack and a small high thunk (the
# wave's own thunks are already sounding)
_RAIN = [L("bw.creak", 0.0, "start", 0.5, 0.95, 0.3, 0.05),
         L("bw.loose", "Release", "start", 0.9, 1.0, 0.5, 0.15),
         L("bw.loose", "Release+0.05", "start", 0.6, 1.15, 0.4, 0.12),
         L("bw.loose", "Release+0.1", "start", 0.5, 0.9, 0.4, 0.12)]
for _i, _p in enumerate((1.0, 1.1, 0.92, 1.06, 0.86)):
    _t = 0.4 + 0.2 * _i
    _RAIN += [L("bw.hiss", f"Release+{_t - 0.05:.2f}", "peak", 0.45, round(_p + 0.1, 2), 0.2, 0.06),
              L("bw.thunk", f"Release+{_t:.2f}", "start", 0.7, _p, 0.18, 0.05),
              L("bw.thunk", f"Release+{_t + 0.05:.2f}", "start", 0.5, round(_p * 0.8, 2), 0.14, 0.05)]
RECIPES["arrow_rain"] = recipe(
    "Arrow Rain (X)",
    cast=_RAIN,
    hit=[hit("body.light", 0.4, 1.15), hit("bw.thunk", 0.45, 1.2, 0.25)])

# each recipe's level, measured on the offline mix (tools/sound_ear.py render: every option, game timing and
# levels): its loudest case lands at 0.90
FIT = {
    "hunting_bow.m1.1": 1.125,
    "charged_shot": 0.9,
    "arrow_rain": 0.882,
}
fit(RECIPES, FIT)
