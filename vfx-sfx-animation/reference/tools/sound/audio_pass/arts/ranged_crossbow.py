"""Sounds for the crossbow class (repeater crossbow) (the styles and ranged overhaul, 2026-11-11;
docs/STYLES_RANGED_OVERHAUL.md section 7, docs/ranged/crossbow.md). Everything is a crossbow or the hot iron it
shoots: the mechanism's latches clacking as it racks, the string hauled back, the hard snap and thunk of the shot,
the stock's kick, a bolt thudding into wood, and red-hot iron hissing where it leaves the rail and where it buries
(the Rare layer: the one crossbow there is carries hot iron). One weapon in the class, so the slots are the class's
own and no layer is written by role.

The library has a crossbow's own recordings ("Crossbow Fire", "Crossbow Movement Latches", "Crossbow Movement Slide
For Pulling Bow Back", "Crossbow Kick Light Metal Impact", "Crossbow Bolts Impact"): every weapon layer is one of
them. The hot iron is the library's searing takes ("Sizzle Short And Explosive Sear", "Searing Bursts", "Searing
Blast": big series Lava and Flame also play, each with its own takes).
"""
from arts.blade_kit import JUNK, fit, hit
from kit import L, recipe

GROUP = "Crossbow"
ITEM = "ranged_crossbow"
IDENTITY = "cb_weapon"
LEVEL = {"gain": 1.3, "near": 16}

POOLS = {
    "cb_weapon": ["crossbow", "crossbow fire", "crossbow bolts impact", "crossbow bolt", "crossbow movement",
                  "crossbow latches", "crossbow kick"],
    "cb_hot": ["sizzle", "sear", "searing", "searing burst", "searing blast", "steam hiss"],
}
SOURCE = {"cb_weapon": ["crossbow"],
          "cb_hot": ["sizzle", "sear", "searing"]}
_JUNK = [w for w in JUNK if w not in ("mechanism", "blast", "explosions")]
DENY = {
    # (the "Set Down Slide On Linoleum Floor" takes are a crossbow put on a floor: nothing a shot does)
    "cb_weapon": _JUNK + ["linoleum", "floor", "set down", "arrow", "nail", "staple"],
    # (the library's other sizzles: surf foam, acid, frying, electricity, ice, designed whooshes)
    "cb_hot": _JUNK + ["surf", "ocean", "wave", "foam", "acid", "vinegar", "fry", "frying", "electrical",
                       "electricity", "discharge", "ice", "whoosh", "phased", "whomping", "fireball", "glow",
                       "whine", "water", "boil", "light", "electric"],
}
NOT = {"cb_weapon": ["water", "fire", "ice"], "cb_hot": ["water", "ice", "earth"]}
# (a crossbow's snap and a bolt's thud are hard transients, which CLAP also hears as a gunshot, and its latches as
# a machine; the titles say crossbow)
DROP_NEG = {"cb_weapon": ["a gunshot", "a car or machine engine"]}
GENERIC = {"cb_weapon": "the sound of a crossbow being cocked and fired, its bolt thudding into wood"}

SLOTS = {
    # the mechanism: latches clacking as the lever racks the next bolt
    "cb.rack": ("cast", "cb_weapon", "a crossbow mechanism latching with sharp metal and wood clacks",
                {"noise": 0.4, "events": 30, "len": (0.1, 6.0), "need": ["latches"]}),
    # the string hauled back against the prod (the Pinning Bolt's aim)
    "cb.draw": ("cast", "cb_weapon", "a crossbow string being pulled back, sliding and creaking under tension",
                {"noise": 0.4, "events": 30, "len": (0.3, 8.0), "need": ["slide for pulling"], "takes": 1}),
    # the shot: the string's hard snap and thunk
    # (CLAP hears a crossbow's snap as a trap going off, and as a crack of ice: the titles are crossbows)
    "cb.fire": ("impact", "cb_weapon", "a spring loaded trap snapping shut with a hard thunk",
                {"noise": 0.3, "events": 4, "len": (0.08, 3.0), "need": ["fire"], "first": True,
                 "not": ["water", "fire"]}),
    # the stock's kick: a short knock of iron on wood
    "cb.kick": ("impact", "cb_weapon", "a small hard metallic clank",
                {"noise": 0.3, "events": 4, "len": (0.05, 2.5), "need": ["kick"], "takes": 1,
                 "not": ["water", "fire"]}),
    # a bolt going in
    "cb.thud": ("impact", "cb_weapon", "a crossbow bolt thudding hard into wood",
                {"noise": 0.3, "events": 4, "len": (0.08, 3.0), "need": ["bolts impact"]}),
    # hot iron: the hiss off the rail and where the bolt buries (the Rare layer)
    "cb.sear": ("impact", "cb_hot", "red hot iron hissing and sizzling as it sears",
                {"noise": 0.5, "events": 8, "len": (0.2, 6.0), "share": True,
                 "not": ["water", "ice", "earth", "metal"]}),
    # the hot bolt's hiss through the air, looped on its flight (a flight is under 0.6 s: the start of one take)
    "cb.fly": ("cast", "cb_hot", "a short fierce hiss of hot air rushing past",
               {"noise": 0.6, "events": 30, "len": (0.3, 14.0), "share": True, "takes": 1,
                "not": ["water", "ice", "earth", "metal"]}),
}


# ------------------------------------------------------------------ the recipes (2026-11-12)
# Locked to src/client/Ranged/Crossbow.luau and docs/ranged/crossbow.md, on the clips' markers
# (art/anim/c_ranged_crossbow.py): Release is the frame a bolt leaves, Shot1 to Shot3 the burst's three. Parts: cast
# (the shooter), travel (the bolt's hiss, looped on its flight), shot (where it stops: it sounds for a body too),
# hit (on a body, over the landing). At most three layers at once.
RECIPES = {}

# a latch clacks as the crossbow comes to the shoulder; the string's snap and thunk on the release with a short
# hiss off the hot rail behind it; the bolt thuds in and its hot iron hisses there; on a body a smack under both
RECIPES["repeater_crossbow.m1.1"] = recipe(
    "Shot (M1)",
    cast=[L("cb.rack", 0.0, "start", 0.4, 1.2, 0.14, 0.03),
          L("cb.fire", "Release", "start", 0.9, 1.0, 0.5, 0.15),
          L("cb.sear", "Release+0.04", "start", 0.3, 1.25, 0.28, 0.12)],
    travel="cb.fly",
    shot=[hit("cb.thud", 0.8, 1.0, 0.5), hit("cb.sear", 0.35, 1.1, 0.7, 0.05)],
    hit=[hit("body.light", 0.45, 1.05)])

# Z: the mechanism readied through the wind-up; three shots 0.12 s apart, each a step higher, the lever racking
# (one clack) between them; the third rings on and the rail, hot now, hisses after it; three thuds, each with its
# hiss; on a body a light smack
RECIPES["bolt_burst"] = recipe(
    "Bolt Burst (Z)",
    cast=[L("cb.rack", 0.05, "start", 0.5, 1.0, 0.22, 0.04),
          L("cb.fire", "Shot1", "start", 0.85, 1.0, 0.14, 0.04),
          L("cb.rack", "Shot1+0.05", "start", 0.4, 1.3, 0.07, 0.02),
          L("cb.fire", "Shot2", "start", 0.85, 1.07, 0.14, 0.04),
          L("cb.rack", "Shot2+0.05", "start", 0.4, 1.4, 0.07, 0.02),
          L("cb.fire", "Shot3", "start", 0.95, 1.14, 0.5, 0.15),
          L("cb.sear", "Shot3+0.03", "start", 0.45, 1.0, 0.6, 0.25)],
    travel="cb.fly",
    shot=[hit("cb.thud", 0.7, 1.08, 0.4), hit("cb.sear", 0.3, 1.2, 0.5, 0.04)],
    hit=[hit("body.light", 0.4, 1.15)])

# X: the string hauled back hard through the aim, the latch catching just before the shot (the held breath); one
# heavy shot pitched down with the stock's kick on it and a long hiss off the rail; the bolt buries deep (a low
# thud) and sears; on a body the stake goes through to the ground: a low knock of iron over the landing
RECIPES["pinning_bolt"] = recipe(
    "Pinning Bolt (X)",
    cast=[L("cb.draw", 0.0, "start", 0.55, 0.9, 0.3, 0.05),
          L("cb.rack", 0.2, "start", 0.5, 0.8, 0.1, 0.03),
          L("cb.fire", "Release", "start", 1.0, 0.8, 0.8, 0.3),
          L("cb.kick", "Release", "start", 0.6, 0.85, 0.4, 0.1),
          L("cb.sear", "Release+0.05", "start", 0.4, 0.85, 0.7, 0.3)],
    travel="cb.fly",
    shot=[hit("cb.thud", 0.95, 0.72, 0.6), hit("cb.sear", 0.45, 0.85, 1.2, 0.06)],
    hit=[hit("cb.kick", 0.7, 0.7, 0.5)])

# each recipe's level, measured on the offline mix (tools/sound_ear.py render: every option, game timing and
# levels): its loudest case lands near 0.90
FIT = {
    "repeater_crossbow.m1.1": 1.09,
    "pinning_bolt": 0.76,
}
fit(RECIPES, FIT)
