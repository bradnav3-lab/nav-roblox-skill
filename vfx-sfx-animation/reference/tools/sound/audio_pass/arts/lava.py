"""Lava (fire, phase): molten rock under a black crust. Thick, slow and hot: heavy bubbling and blooping (mud and
boiling liquids), sizzling and searing, steam hissing off it, crusted rock crunching and grinding, a volcano's
rumble and blast. Never Flame's whooshes, never Stone's clean rock crashes, never Bubble's light pops: thick,
heavy, sizzling.

Library (2026-11-08): Lava Rumble, Fry Or Sizzle, Sizzle Short And Explosive Sear, Acid Sizzle (baking soda in
vinegar), Water Boil, Pressure Blast, mud bubbles and goo (Body Fall Gooshy Mud, Gooshy Grab), Cinder Block Slide On
Stone, Rock Scrape Deep Grinding (Stone's family: not for Lava), earthquake booms. Its pool may say boil and steam
(fire's own pool bans them).
"""
from arts.common import DESIGNED
from kit import H, L, effect, recipe

GROUP = "Lava"
ITEM = "lava"
IDENTITY = "lava"
LEVEL = {"gain": 1.3, "near": 16}

POOLS = {
    "lava": ["lava", "lava rumble", "magma", "molten", "sizzle", "sizzling", "sear", "fry sizzle", "acid sizzle",
             "steam hiss", "hot steam", "boiling", "water boil", "mud bubble", "bubbling mud", "boiling mud", "mud",
             "goo", "gooey", "thick liquid", "pressure blast", "eruption", "geyser", "hot rock"],
    "lava_rock": ["rock crunch", "rock grind", "rock crush", "cinder block", "stone crunch", "gravel crunch",
                  "rock crack", "crust crack", "earthquake boom", "earthquake cracking", "rock slide heavy",
                  "rock break heavy", "basalt"],
}
SOURCE = {
    "lava": ["lava", "magma", "molten", "volcan", "sizzl", "sear", "fry", "boil", "bubbl", "mud", "goo", "gloop",
             "steam", "hiss", "acid", "pressure blast", "eruption", "erupt", "geyser"],
    "lava_rock": ["rock", "stone", "cinder", "gravel", "crust", "earthquake", "basalt", "concrete", "crunch"],
}
DENY = {
    "lava": DESIGNED + ["white light", "drywall", "alligator", "snake", "creature", "tiger", "pass by", "jacuzzi", "well", "sewer", "termite", "good", "office", "date", "stamp", "arrow", "pod", "synth", "magic", "septic", "toilet", "stomach", "gore", "tentacle", "slug", "fish",
                        "penguin", "flop", "body wiggle", "wiggle", "food", "tomato", "watermelon", "meat", "bacon",
                        "pan", "stove", "kitchen", "tea", "kettle", "teapot", "coffee", "creature", "monster",
                        "growl", "farty", "rain", "puddle", "splash", "surf", "wave", "train", "locomotive",
                        "piston", "pump", "engine", "time", "warp", "searching", "tool", "wrench", "sears",
                        "washing", "television", "glass", "metal", "electric", "ice", "snow", "bubble bath",
                        "soap", "suds", "underwater", "drain", "pipe", "squeeze", "bottle", "deflector", "piano",
                        "camera", "sweeteners"],
    "lava_rock": DESIGNED + ["drywall", "water", "fire", "glass", "metal", "wood", "ice", "snow", "pig", "camera", "piano",
                             "vehicle", "car", "truck", "tire", "footsteps", "shoe", "boot", "body", "punch"],
}
# (2026-11-10) every Art owns its sources: Rock Movement is Meteor's
DENY["lava_rock"] = DENY["lava_rock"] + ["rock movement"]
NOT = {"lava": ["ice", "metal"], "lava_rock": ["water", "fire", "ice", "metal"]}
GENERIC = {"lava": "the sound of thick lava bubbling and sizzling"}

SLOTS = {
    # M1: a heavy searing whoosh aligned by its peak to Hit, a sizzle trailing, a hot crunch on the target
    "lava.m1.swish": ("whoosh", "lava", "a heavy hot whoosh of molten rock with a searing hiss",
                      {"noise": 0.3, "events": 3}),
    "lava.m1.tail": ("cast", "lava", "hot lava sizzling and hissing", {"noise": 0.6, "events": 12}),
    "lava.m1.hit": ("impact", "lava_rock", "a crusted rock crunching hard on impact", {"noise": 0.2, "events": 3,
                    "len": (0.08, 2.0)}),
    "lava.m1.fin": ("impact", "lava", "a burst of molten rock with an explosive sizzling sear",
                    {"noise": 0.3, "events": 4}),
    # skills: the molten fist, the spat glob and its splat, the floor melting
    "lava.spit": ("whoosh", "lava", "a thick glob of molten lava spat out with a wet hiss", {"noise": 0.4,
                  "events": 4}),
    "lava.splat": ("impact", "lava", "a thick hot glob splatting and sizzling", {"noise": 0.4, "events": 4}),
    "lava.bloop": ("impact", "lava", "a thick bubble of boiling mud bursting with a heavy bloop",
                   {"noise": 0.4, "events": 4}),
    "lava.melt": ("after", "lava", "thick lava bubbling and blooping slowly, hissing with steam"),
    "lava.surf": ("loop", "lava", "molten rock flowing with a constant sizzle and heavy bubbling"),
    # the ultimate: a volcano rumbling as pressure builds, the eruption, lava bombs, rivers of lava after
    "lava.charge": ("cast", "lava_rock", "the ground rumbling and cracking as pressure builds under it",
                    {"noise": 0.6, "events": 20}),
    "lava.erupt": ("crash", "lava", "a volcanic eruption, a pressure blast of hot rock and steam",
                   {"noise": 0.5, "events": 6}),
    "lava.bomb": ("impact", "lava_rock", "a heavy hot rock crashing down and cracking apart",
                  {"noise": 0.3, "events": 4}),
    "lava.after": ("after", "lava", "lava flowing and bubbling with constant sizzling"),
}

DRAFT = {
    "lava.m1.1-3": [("lava.m1.swish", "release", "peak", "pitches 0.98, 0.92, 1.02 (heavy)"),
                    ("lava.m1.tail", "release", "start", "vol 0.35, span 0.6"),
                    ("lava.m1.hit", "impact", "start", "")],
    "lava.m1.4": [("lava.m1.swish", "release", "peak", "pitch 0.85"), ("lava.m1.tail", "release", "start",
                  "span 1.2"), ("lava.m1.fin", "impact", "start", ""), ("boom.heavy", "impact", "start", "0.4")],
    "lava_fist": [("lava.m1.swish", "release", "peak", "two punches"), ("lava.m1.fin", "impact", "start", ""),
                  ("lava.m1.tail", "release", "start", "span 0.8")],
    "magma_spit": [("lava.spit", "release", "start", ""), ("lava.splat", "release+delay", "start",
                   "the glob lands, then a pool"), ("lava.bloop", "pulse", "start", "vol 0.6"),
                   ("lava.melt", "aftermath", "start", "span 3, fade 1.2")],
    "lava_floor": [("lava.melt", "release", "start", "the floor melting, span 5, fade 1.5"),
                   ("lava.bloop", "pulse", "start", "vol 0.5, each its own pitch")],
    "eruption": [("lava.charge", "charge", "end", "the riser"), ("lava.erupt", "release+delay", "start",
                 "span 3"), ("ult.boom", "release+delay", "start", "0.8"), ("lava.bomb", "pulse", "start",
                 "the bombs, pitches spread"), ("lava.after", "aftermath", "start", "span 6, fade 2")],
    "lava_surf": [("lava.splat", "release", "start", "the start"), ("lava.surf", "loop-start", "",
                  "loop seconds 0")],
}
def _hit(slot, vol=1.0, pitch=1.0, span=None, delay=0.0):
    """A hit layer (kit.H), cut after `span` seconds: a move that lands many pulses keeps each impact short so they
    never pile up."""
    layer = H(slot, vol, pitch, delay)
    layer["span"] = span
    return layer


def _level(r, scale):
    """Every layer of a recipe (or an effect) at `scale`: the balance stays as written, the scale (FIT below) keeps
    its offline mix (tools/sound_ear.py render: every option, game timing and levels) at a loud peak under 1.0."""
    for part in ("cast", "hit", "shot", "form", "layers"):
        for layer in r.get(part) or []:
            layer["vol"] = round(layer["vol"] * scale, 3)
    return r


# ------------------------------------------------------------------ phase 2: the recipes (2026-11-09)
# Locked to src/client/Arts/Lava.luau (the effect the owner approved): M1 contact on Hit (0.167, the finisher 0.233 with
# its pool to 2.2 s); Lava Fist's jab splat at 0.15, the punch on Hit 0.30 and the three geysers on 0.40; Magma Spit's
# lob on Hit, the glob landing on "Delay" (0.65) and a bubble bursting on each later pulse (0.85/1.05/1.25), the
# pool to 4.65; Lava Floor's stamp on Hit, fountains on every pulse (0.3 to 1.3, all at once on the last), the lake to
# 4.2; Eruption's pre-blasts 1.1/1.25/1.38/1.5, the palms on Hit 1.0, the eruption on "Delay" (1.6), vents 1.8 to
# 2.2, the cone blowing apart at 2.4, the caldera to 7.7; Lava Surf bursts out on Hit and rides 4 s. Roles as the
# sword's: a searing whoosh peaking on the release, a sizzle tail, a wet splat and a crust crack on the body; thick
# bubbling for pools; boom.heavy only under the finisher and the heavy blasts, ult.boom once (the eruption).
RECIPES = {}
for _i, _p, _n in ((1, 1.05, "jab"), (2, 0.97, "cross"), (3, 0.9, "uppercut")):
    RECIPES[f"lava.m1.{_i}"] = recipe(
        f"Lava {_n} (M1 {_i})",
        cast=[L("lava.m1.swish", "Hit", "peak", 0.75, _p, 1.1),
              L("lava.m1.tail", "Hit+0.1", "start", 0.35, _p, 0.8, 0.4)],
        hit=[H("lava.splat", 0.7, _p), H("lava.m1.hit", 0.4, _p + 0.05)])
# the kick: a sweeping molten slosh peaking on Hit, a second, bigger crack as the bombs and basalt land (0.4), the pool
# sizzling to 2.2; the burst of molten rock and the one boom on the body
RECIPES["lava.m1.4"] = recipe(
    "Lava kick (M1 4)",
    cast=[L("lava.m1.swish", "Hit", "peak", 0.8, 0.85, 1.1),
          L("lava.bomb", "Hit+0.15", "peak", 0.55, 0.9, 0.8, 0.3),
          L("lava.melt", "Hit+0.2", "start", 0.35, 1.0, 1.8, 0.9)],
    hit=[H("lava.m1.fin", 0.8), H("boom.heavy", 0.35)])
# Z: a magma rumble swells (0 to 0.3) and the jab flicks a small splat at 0.15; the magma punch peaks on Hit (a thick
# searing whump) with the ground splitting three ways (a dry crack running away); the three geysers blast up on
# 0.40 (a deep gloop with a sizzling sear); the cracks seethe to 3.2
RECIPES["lava_fist"] = recipe(
    "Lava Fist (Z)",
    cast=[L("lava.after", 0.0, "start", 0.4, 1.0, 0.3, 0.05),
          L("lava.splat", 0.15, "start", 0.35, 1.25, 0.3, 0.1),
          L("lava.m1.swish", "Hit", "peak", 0.8, 0.88, 1.1),
          L("lava.m1.hit", "Hit", "start", 0.5, 0.85, 1.0, 0.4),
          L("lava.bloop", "Hit+0.1", "peak", 0.6, 0.8),
          L("lava.m1.fin", "Hit+0.1", "start", 0.55, 0.9, 0.8, 0.3),
          L("boom.heavy", "Hit+0.1", "start", 0.35),
          L("lava.melt", "Hit+0.25", "start", 0.4, 1.0, 2.6, 1.2)],
    hit=[_hit("lava.splat", 0.5, 0.95, 0.6)])
# X: magma glugs up into the palm (0 to 0.3); the lob on Hit (a wet tear and a weighty low whoosh) covering the
# flight; the glob slaps down on "Delay" (0.65) with crust plates cracking up; a bubble swells and bursts on each later
# pulse (deep gloop-pops, each its own pitch, the last three spurts at once with a hiss); the pool seethes to 4.65
RECIPES["magma_spit"] = recipe(
    "Magma Spit (X)",
    cast=[L("lava.melt", 0.0, "start", 0.45, 1.0, 0.32, 0.05),
          L("lava.spit", "Hit-0.05", "start", 0.6, 0.9, 0.45, 0.1),
          L("lava.m1.swish", "Hit", "peak", 0.55, 0.8, 1.1),
          L("lava.splat", "Delay", "start", 0.8, 0.85, 1.0, 0.4),
          L("lava.bomb", "Delay", "peak", 0.5, 0.9, 0.8, 0.3),
          L("lava.bloop", "Delay+0.2", "peak", 0.6, 0.85),
          L("lava.bloop", "Delay+0.4", "peak", 0.6, 0.97),
          L("lava.bloop", "Delay+0.6", "peak", 0.7, 0.8),
          L("lava.m1.fin", "Delay+0.6", "start", 0.45, 1.1, 0.6, 0.2),
          L("lava.melt", "Delay+0.7", "start", 0.45, 1.0, 3.3, 1.5)],
    hit=[_hit("lava.splat", 0.45, 1.0, 0.3)])
# C: a rumble rising under the floor (0 to 0.3); the stamp on Hit (a deep rock crack, the plates heaving with a
# molten surge, the boom); the lava lake churns under it all (0.3 to 3.6); fountains gush on each pulse (a gloop and a
# sizzling spurt in turn, each its own pitch), all eight at once on the last (1.3: the surge again with a boom); the plates sink grinding at 1.4; the last crust ticks to 4.2
RECIPES["lava_floor"] = recipe(
    "Lava Floor (C)",
    cast=[L("lava.after", 0.0, "start", 0.45, 1.0, 0.32, 0.05),
          L("lava.m1.hit", "Hit", "start", 0.65, 0.8, 1.2, 0.5),
          L("lava.erupt", "Hit", "peak", 0.6, 0.95, 1.7, 0.6),
          L("boom.heavy", "Hit", "start", 0.35),
          L("lava.bloop", "Hit+0.2", "peak", 0.5, 0.9, 0.8),
          L("lava.m1.fin", "Hit+0.4", "start", 0.4, 1.05, 0.6, 0.2),
          L("lava.bloop", "Hit+0.6", "peak", 0.5, 0.95, 0.8),
          L("lava.m1.fin", "Hit+0.8", "start", 0.4, 1.12, 0.6, 0.2),
          L("lava.erupt", "Hit+1.0", "peak", 0.6, 1.05, 1.7, 0.5),
          L("boom.heavy", "Hit+1.0", "start", 0.3),
          L("lava.bomb", "Hit+1.1", "peak", 0.35, 0.8, 0.8, 0.3),
          L("lava.m1.tail", "Hit+3.2", "start", 0.3, 1.0, 0.9, 0.5)],
    loop=("lava.surf", "Hit", 3.3),
    hit=[_hit("lava.splat", 0.45, 1.0, 0.4)])
# V: the earthquake bed under the charge (0.15 to 1.6) and rock grinding as the volcano pushes up; the palms thrust on
# Hit (a heavy searing whoomph); four gloopy pre-blasts while the eruption's own rumble rises under them; its crest
# lands on "Delay" (1.6, THE ERUPTION) with the one deep boom; the vents blow at 1.8, 2.0, 2.2 (spraying sears, each
# its own pitch); the cone blows apart at 2.4 (a crashing rock burst and a lesser boom); lava bombs thud down after;
# the caldera bubbles and crackles to ~7.6
RECIPES["eruption"] = recipe(
    "Eruption (V, ultimate)",
    cast=[L("lava.charge", 0.0, "start", 0.45, 1.0, 1.0, 0.3),
          L("lava.m1.swish", "Hit", "peak", 0.7, 0.75, 1.1),
          L("lava.bloop", 1.1, "peak", 0.4, 1.2),
          L("lava.bloop", 1.25, "peak", 0.45, 1.1),
          L("lava.bloop", 1.38, "peak", 0.5, 1.0),
          L("lava.splat", 1.5, "start", 0.4, 1.2, 0.3, 0.1),
          L("lava.erupt", "Delay", "peak", 0.95, 0.85, 3.0, 1.0),
          L("ult.boom", "Delay", "start", 0.8),
          L("lava.m1.fin", "Delay+0.2", "start", 0.55, 0.9, 0.8, 0.3),
          L("lava.m1.fin", "Delay+0.4", "start", 0.55, 1.0, 0.8, 0.3),
          L("lava.m1.fin", "Delay+0.6", "start", 0.55, 0.85, 0.8, 0.3),
          L("lava.bomb", "Delay+0.8", "peak", 0.8, 0.8, 1.0, 0.4),
          L("boom.heavy", "Delay+0.8", "start", 0.45),
          L("lava.bomb", "Delay+1.0", "peak", 0.5, 1.05, 0.8, 0.2),
          L("lava.bloop", "Delay+1.1", "start", 0.45, 1.1, 0.6, 0.2),
          L("lava.bomb", "Delay+1.25", "peak", 0.45, 1.15, 0.8, 0.2),
          L("lava.after", "Delay+1.0", "start", 0.6, 1.0, 5.0, 2.0)],
    loop=("lava.surf", 0.15, 1.45),
    hit=[_hit("lava.splat", 0.4, 0.9, 0.35)])
# F: a gurgling upwelling (0 to 0.3); the board bursts out on Hit (a molten splash and a crack of crust); the magma
# flow for the ride (4 s); at 4.3 (Hit+4.0) it breaks up (rock cracking apart, a last wet splat) and the trail
# crackles as it cools
RECIPES["lava_surf"] = recipe(
    "Lava Surf (F)",
    cast=[L("lava.melt", 0.0, "start", 0.4, 1.0, 0.32, 0.05),
          L("lava.splat", "Hit", "start", 0.8, 0.9, 0.9, 0.3),
          L("lava.m1.hit", "Hit", "start", 0.45, 1.1, 0.6, 0.2),
          L("lava.bomb", "Hit+4.0", "peak", 0.55, 1.0, 0.8, 0.3),
          L("lava.splat", "Hit+4.05", "start", 0.45, 1.0, 0.6, 0.2),
          L("lava.m1.tail", "Hit+4.2", "start", 0.3, 1.0, 2.0, 1.0)],
    loop=("lava.surf", "Hit", 0))
# a hit passing through the Lava user: the blow sloshes through molten rock (a thick gloopy splash, no thud, a burst of
# sizzle) and the puddle at the feet crackles as it crusts (to 1.8)
EFFECTS = {
    "phase": effect("Hit passing through", [L("lava.splat", 0.0, "start", 0.75, 0.95, 0.8, 0.3),
                                            L("lava.bloop", 0.02, "start", 0.5, 0.85, 0.6, 0.2),
                                            L("lava.m1.tail", 0.15, "start", 0.4, 1.0, 1.6, 0.8)]),
}

# each recipe's level (_level), measured on the offline mix (tools/sound_ear.py render's own mix, every option, plus
# random variant draws): its peak lands at 0.86 for M1 strikes, 0.93 for finishers and skills, 0.96 for ultimates
# (0.6 to 0.8 for the small effects), and no draw of variants goes past about 1.07
FIT = {
    'lava.m1.1': 1.127,
    'lava.m1.2': 1.014,
    'lava.m1.3': 1.038,
    'lava.m1.4': 0.805,
    'lava_fist': 0.921,
    'magma_spit': 0.759,
    'lava_floor': 0.903,
    'eruption': 0.662,
    'lava_surf': 1.327,
    'phase': 1.086,
}
for _k, _s in FIT.items():
    _level(RECIPES[_k] if _k in RECIPES else EFFECTS[_k], _s)
