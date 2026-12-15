"""Ice (water element, a Phase 1 power rebuilt to the Arts' bar, the owner 2026-11-10: "more dramatic and making the
sounds better for it"): it snaps, it holds, it shatters (docs/arts/ice.md). Thick ice cracking and splitting, a block
of ice smashed apart, water freezing with a growing crackle, ice creaking under strain, glassy shatters, chunks
clattering and skidding, blades on ice, snow thumping down and an avalanche's roar. Never a synth shimmer, never
Tide's splashes, never Stone's rocks (the avalanche is the library's snow slides, not its rock slides, and never the
"Avalanche Rumble" series Meteor plays).

Library (2026-11-10): Ice Chunk Drop Onto Concrete Some Break 25, Ice Hammer Hitting Large Chunks 17, Ice Block Drop
To Concrete Shatter 16, Ice Crack And Sizzle, Ice Cracks, Ice Crackle Large Block Cracks, Ice Cracking And
Splintering, Ice Freeze Large Piece Crackles, Ice Cubes Fall, Glass Breaks 33, Glass Break 20, Glass Stress, Glass
Debris, Safety Glass; Ice Skate Hockey Pass Bys 19 and the other skate series; Avalanche Deep Crumbling, Rolling,
Debris, Rumbling, Snow Falls Breaks Into Powder Pile, Snow Impact Big Hits. The Phase 1 pool banned "concrete", which
threw out the two best ice series (ice dropped onto concrete); they are back.

Ice was a Phase 1 group: its pool "ice", its slots and its recipes moved here from slots.py and recipes.py (the old
ice_shards.*, frost_spear.*, glacier_floor.*, avalanche_crown.*, ice_path.* slots are gone; ice.m1.* were picked
again). Its tab stays where it was on the board (recipes.GROUPS).
"""
from arts.common import DESIGNED
from kit import H, L, recipe

GROUP = "Ice"
ITEM = "ice"
IDENTITY = "ice"
LEVEL = {"gain": 1.3, "near": 16}

POOLS = {
    "ice": ["ice crack", "ice shatter", "ice break", "ice impact", "glass shatter", "glass break", "ice", "frost",
            "freeze", "crystal", "icicle", "glass impact", "ice chunk", "ice slide", "shatter", "ice skate",
            "ice cracking", "ice crackle", "ice cubes", "glass debris", "ice drop", "ice skating", "ice smash",
            "glass stress", "glass crack", "ice scrape", "ice creak", "ice pick", "glass shatter big", "ice groan",
            "ice freeze"],
    "ice_snow": ["avalanche", "snow", "snow fall", "snow impact", "ice groan", "ice crackle", "ice creak"],
    "ice_scrape": ["snow", "ice skating", "ice skate", "ice scrape", "ice slide"],
}
SOURCE = {
    "ice": ["ice", "icy", "glass", "frost", "freez", "frozen", "icicle", "crystal", "shatter", "sleet", "hail",
            "glacier", "skate"],
    "ice_snow": ["avalanche", "snow"],
    "ice_scrape": ["snow scrape", "ice skate", "slice ice", "ice slush"],
}
DENY = {
    "ice": DESIGNED + ["pig", "rock", "rocks", "stone", "dirt", "wood", "metal", "pot", "plate", "fire", "pipe",
                       "freezer", "cream", "door", "chest", "machine", "maker", "zamboni", "surfacer", "puck",
                       "stick", "kayak", "canoe", "paddle", "board", "snowboard", "scissor", "scissors", "dry",
                       "screech", "heavenly", "harmonic", "ominous", "tones", "ringing", "electronic", "blips",
                       "crystalline", "bite", "gulp", "swallow", "pour", "water", "bottle", "stirring", "drink",
                       "lamp", "chandelier", "bowl", "whisk", "tv", "spit", "walk", "tray", "truck", "bell",
                       "kid", "kids", "group", "snow", "clinks", "wine", "champagne", "cup", "window",
                       "ashtray", "brick", "tap", "taps"],
    "ice_snow": DESIGNED + ["rock", "rocks", "rocky", "mud", "rumble", "geese", "globe", "jacket", "coat",
                            "vehicle", "shovel", "snowboard", "sign", "paddle", "canoe", "kayak", "thermarest",
                            "creatures", "tire", "body", "patting", "snowball", "snowballs", "board", "burst",
                            "crashing"],
    "ice_scrape": DESIGNED + ["shovel", "rock", "gravel", "wood", "sign", "board", "kid", "kids", "group"],
}
# (the avalanche and the snow are rumbles and thumps: CLAP hears those as rocks and wind, and their titles already
# prove what they are)
NOT = {"ice": ["water", "fire", "air", "earth"], "ice_snow": ["metal"], "ice_scrape": ["metal"]}
DROP_NEG = {"ice_snow": ["a gunshot"]}

SLOTS = {
    # M1: a cold scrape of air peaking on Hit, the small crack of the trail freezing, ice breaking on the body
    # (the library's ice has no air in it: the transient is a crisp scrape across snow or a skate cutting past, and
    # only takes short enough that their swell can peak on the frame: peak alignment leads by at most half a take)
    "ice.m1.swish": ("whoosh", "ice_scrape", "a quick crisp scrape across ice or snow",
                     {"noise": 0.3, "events": 2, "len": (0.15, 1.55)}),
    "ice.m1.snap": ("impact", "ice", "a small sharp crack of ice snapping", {"noise": 0.2, "events": 3}),
    "ice.m1.hit": ("impact", "ice", "a chunk of ice smashing against something and cracking apart",
                   {"noise": 0.1, "events": 2, "len": (0.08, 1.2), "first": True}),
    "ice.m1.fin": ("impact", "ice", "a big block of ice smashing and shattering into pieces",
                   {"noise": 0.2, "events": 5}),
    # the Art's own roles: the crack of ice forming, the deep crack of the big beats, the freeze growing, the hold
    "ice.crack": ("impact", "ice", "a loud sharp crack of thick ice splitting", {"noise": 0.2, "events": 4}),
    "ice.crack.deep": ("crash", "ice", "a huge sheet of ice cracking and splitting apart with deep loud cracks",
                       {"noise": 0.3, "events": 10}),
    "ice.freeze": ("cast", "ice", "water freezing into ice with a crackling that grows", {"noise": 0.5, "events": 40}),
    "ice.creak": ("after", "ice", "ice creaking and groaning under strain with slow cracks"),
    # the shatter: a row of spires bursting, a whole ring coming down, the small breaks, the chunks coming to rest
    "ice.shatter": ("impact", "ice", "a wall of ice shattering, a big glassy smash", {"noise": 0.25, "events": 6}),
    "ice.collapse": ("crash", "ice", "a huge mass of ice crashing down and shattering into pieces",
                     {"noise": 0.3, "events": 14}),
    "ice.tinkle": ("tail", "ice", "small shards of ice breaking off and tinkling as they fall",
                   {"noise": 0.3, "events": 12}),
    "ice.settle": ("cast", "ice", "ice cubes and chunks of ice falling and scattering across a hard floor",
                   {"noise": 0.4, "events": 40, "need": ["ice cube", "ice chunk", "ice debris", "ice break",
                                                         "ice block", "glass debris", "debris glass"]}),
    # the spear's flight and the skater's road
    "ice.flight": ("loop", "ice", "a blade hissing fast across ice", {"need": ["skate", "slice ice", "ice slide"]}),
    "ice.skate": ("loop", "ice", "skating fast on ice, blades scraping", {"need": ["skate"]}),
    # the avalanche: the roar, the long slide, the thump of snow coming down with each ring
    "ice.avalanche": ("crash", "ice_snow", "an avalanche of snow roaring down a mountain",
                      {"noise": 0.6, "events": 90}),
    "ice.snow": ("after", "ice_snow", "snow and ice sliding down in a long deep rumble"),
    "ice.powder": ("impact", "ice_snow", "a heavy load of snow thumping down into powder",
                   {"noise": 0.3, "events": 4, "len": (0.08, 1.5), "need": ["snow impact", "snow fall"]}),
}

DRAFT = {
    "ice.m1.1-3": [("ice.m1.swish", "release", "peak", "pitches 1.06, 0.97, 1.12"),
                   ("ice.m1.snap", "release", "start", "the trail freezes"),
                   ("ice.tinkle", "aftermath", "start", "the crystals break off, release + 0.32"),
                   ("ice.m1.hit", "impact", "start", "")],
    "ice.m1.4": [("ice.m1.swish", "release", "peak", "pitch 0.9"), ("ice.crack", "release", "start", "the fan"),
                 ("ice.shatter", "aftermath", "start", "the fan breaks, release + 0.76"),
                 ("ice.m1.fin", "impact", "start", ""), ("boom.heavy", "impact", "start", "0.3")],
    "ice_shards": [("ice.freeze", "charge", "start", "the five shards crystallise"),
                   ("ice.crack", "pulse", "start", "a ridge per pulse, each lower"),
                   ("ice.crack.deep", "last-pulse", "start", "the tallest ridge, with boom.heavy"),
                   ("ice.creak", "aftermath", "start", "the wall holds"),
                   ("ice.shatter", "aftermath", "start", "row by row from release + 1.83"),
                   ("ice.settle", "aftermath", "start", "")],
    "frost_spear": [("ice.freeze", "charge", "start", "the spear grows"), ("ice.crack", "release", "start", ""),
                    ("ice.m1.swish", "release", "peak", "the rush of cold air"), ("ice.flight", "loop-start", "", ""),
                    ("ice.crack.deep", "land", "start", "the frozen explosion, with boom.heavy"),
                    ("ice.shatter", "land", "start", "+ 1.45, the cluster breaks"), ("ice.settle", "land", "start", "")],
    "glacier_floor": [("ice.freeze", "charge", "start", "the cold drawn in"),
                      ("ice.crack.deep", "release", "start", "the lake freezing, with boom.heavy"),
                      ("ice.crack", "release", "start", "rings 2 and 3"), ("ice.creak", "aftermath", "start", "the hold"),
                      ("ice.shatter", "aftermath", "start", "rim and middle ring"),
                      ("ice.collapse", "aftermath", "start", "the inner ring"), ("ice.settle", "aftermath", "start", "")],
    "avalanche_crown": [("ice.avalanche", "charge", "start", "the riser: a slide of snow swelling, cut on the release"),
                        ("ice.freeze", "charge", "start", "crackle over the riser"), ("ice.m1.snap", "charge", "start", "five spurts"),
                        ("ice.crack.deep", "release", "peak", "the crown, with ult.boom"),
                        ("ice.crack", "pulse", "start", "ring 2"),
                        ("ice.avalanche", "last-pulse", "start", "the roar of snow"),
                        ("ice.snow", "aftermath", "start", "the crown stands"),
                        ("ice.collapse", "aftermath", "start", "three rings, then the towers"),
                        ("ice.powder", "aftermath", "start", "a thump of snow per ring"),
                        ("ice.settle", "aftermath", "start", "")],
    "ice_path": [("ice.crack", "release", "start", "the bloom"), ("ice.skate", "loop-start", "", "3 s"),
                 ("ice.tinkle", "aftermath", "start", "the wake's spikes breaking"),
                 ("ice.shatter", "loop-end", "start", "the last ice cracks off")],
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
# Locked to src/client/Arts/Ice.luau and docs/arts/ice.md section 3 (the sound beats, one table per move): every
# crystal snaps up on a pulse, stands, and shatters seconds later, so every move has the same four roles: the freeze
# growing through the wind-up, the crack of ice forming exactly on the release (with a cold scrape of air peaking
# there), the catch on the body, and the aftermath (the held ice creaking, then the shatter on the frame the effect
# breaks up, chunks skidding to rest). Times after the release are written from the clip's marker ("Hit+1.83" is the
# first row's shatter at 2.13), so they stay on the animation. boom.heavy sits only under the heavy beats, ult.boom
# once (the crown).
RECIPES = {}
# the palm's water freezes where it hangs on Hit (0.167); its crystals burst off 0.32 later; on a body the ice
# catches, and the crystals that jut out of it burst off half a second after (docs: hits on the victim)
for _i, _p in ((1, 1.06), (2, 0.97), (3, 1.12)):
    RECIPES[f"ice.m1.{_i}"] = recipe(
        f"Ice strike {_i} (M1 {_i})",
        cast=[L("ice.m1.swish", "Hit", "peak", 0.7, _p),
              L("ice.m1.snap", "Hit", "start", 0.45, _p + 0.12, 0.4, 0.1),
              L("ice.tinkle", "Hit+0.32", "start", 0.3, _p, 0.6, 0.25)],
        hit=[_hit("ice.m1.hit", 0.8, _p, 1.0), _hit("ice.tinkle", 0.3, _p + 0.1, 0.5, 0.5)])
# both palms (Hit 0.233): the ground ahead freezes, a fan of spires cracks out of it over the one low boom; the palm's
# crystals break at +0.45 and the fan shatters at +0.76
RECIPES["ice.m1.4"] = recipe(
    "Ice finisher (M1 4)",
    cast=[L("ice.m1.swish", "Hit", "peak", 0.75, 0.9),
          L("ice.crack", "Hit", "start", 0.7, 0.92, 0.9, 0.3),
          L("ice.tinkle", "Hit+0.45", "start", 0.3, 0.95, 0.5, 0.2),
          L("ice.shatter", "Hit+0.76", "start", 0.5, 1.1, 1.0, 0.4)],
    hit=[_hit("ice.m1.fin", 0.8, 1.0, 1.4), H("boom.heavy", 0.3), _hit("ice.tinkle", 0.3, 0.95, 0.6, 0.6)])
# Z: five shards crystallise over the shoulders (a quick crackle with three rising ticks, 0 to 0.3); four ridges snap up on Shot1..4, each
# crack lower than the last, the fourth the deep one over the boom; the wall creaks through its hold; from 2.13 the
# rows shatter near to far (each lower and bigger); chunks skid to rest
RECIPES["ice_shards"] = recipe(
    "Ice Shards (Z)",
    cast=[L("ice.freeze", 0.0, "start", 0.45, 1.15, 0.3, 0.05),
          L("ice.m1.snap", 0.02, "start", 0.3, 1.2, 0.1, 0.03),
          L("ice.m1.snap", 0.08, "start", 0.32, 1.3, 0.1, 0.03),
          L("ice.m1.snap", 0.14, "start", 0.34, 1.4, 0.1, 0.03),
          L("ice.m1.swish", "Shot1", "peak", 0.4, 1.1),
          L("ice.crack", "Shot1", "start", 0.6, 1.12, 0.5, 0.15),
          L("ice.crack", "Shot2", "start", 0.6, 1.0, 0.5, 0.15),
          L("ice.crack", "Shot3", "start", 0.65, 0.9, 0.5, 0.15),
          L("ice.crack.deep", "Shot4", "start", 0.8, 0.9, 1.2, 0.5),
          L("boom.heavy", "Shot4", "start", 0.3),
          L("ice.creak", "Shot4+0.1", "start", 0.3, 1.0, 1.1, 0.3),
          L("ice.shatter", "Hit+1.83", "start", 0.5, 1.12, 0.5, 0.15),
          L("ice.shatter", "Hit+1.99", "start", 0.5, 1.02, 0.5, 0.15),
          L("ice.shatter", "Hit+2.15", "start", 0.55, 0.94, 0.5, 0.15),
          L("ice.shatter", "Hit+2.31", "start", 0.65, 0.86, 1.2, 0.5),
          L("ice.settle", "Hit+2.4", "start", 0.35, 1.0, 1.0, 0.5)],
    hit=[_hit("ice.m1.hit", 0.5, 1.0, 0.4), _hit("ice.tinkle", 0.22, 1.1, 0.3, 0.5)])
# X: the spear freezes along its length (the crackle through the wind-up); the hand bursts on Hit (a sharp crack,
# a rush of cold air); the lance hisses down its line (the travel loop); where it lands, the Art's biggest single
# crack over one boom; the corridor's spikes break behind it; the cluster holds, then shatters at +1.45 and its chunks
# settle
RECIPES["frost_spear"] = recipe(
    "Frost Spear (X)",
    cast=[L("ice.freeze", 0.02, "start", 0.5, 1.2, 0.3, 0.04),
          L("ice.crack", "Hit", "start", 0.7, 1.15, 0.5, 0.15),
          L("ice.m1.swish", "Hit", "peak", 0.6, 0.85)],
    travel="ice.flight",
    shot=[L("ice.crack.deep", 0.0, "start", 0.85, 1.0, 1.4, 0.6),
          L("boom.heavy", 0.0, "start", 0.35),
          L("ice.tinkle", 0.75, "start", 0.25, 1.15, 0.4, 0.15),
          L("ice.tinkle", 1.05, "start", 0.25, 1.05, 0.4, 0.15),
          L("ice.shatter", 1.45, "start", 0.7, 0.9, 1.5, 0.6),
          L("ice.settle", 1.6, "start", 0.35, 1.0, 1.2, 0.6)],
    hit=[_hit("ice.m1.hit", 0.6, 0.95, 0.8), _hit("ice.tinkle", 0.3, 1.0, 0.5, 0.55)])
# C: the cold drawn in (the crackle through the wind-up); the floor flash-freezes on Hit: the hard wide crack of a
# lake freezing over the one boom, then rings 2 and 3 snapping up (0.37, 0.44); the glacier creaks through its hold;
# at 2.4 the cracks flash (one low crack), the rim shatters (2.48), the middle ring (2.80), the inner one comes down
# (3.12); chunks skid across the ice. On a body: the catch, and the cage's crystals bursting off when the freeze ends
RECIPES["glacier_floor"] = recipe(
    "Glacier Floor (C)",
    cast=[L("ice.freeze", 0.02, "start", 0.45, 0.9, 0.3, 0.04),
          L("ice.crack.deep", "Hit", "start", 0.85, 0.95, 1.8, 0.8),
          L("boom.heavy", "Hit", "start", 0.35),
          L("ice.crack", "Hit+0.07", "start", 0.5, 1.06, 0.5, 0.15),
          L("ice.crack", "Hit+0.14", "start", 0.6, 0.9, 0.6, 0.2),
          L("ice.creak", "Hit+0.3", "start", 0.4, 1.0, 1.85, 0.4),
          L("ice.crack", "Hit+2.1", "start", 0.5, 0.78, 0.4, 0.1),
          L("ice.shatter", "Hit+2.18", "start", 0.6, 1.05, 0.6, 0.2),
          L("ice.shatter", "Hit+2.5", "start", 0.65, 0.94, 0.7, 0.25),
          L("ice.collapse", "Hit+2.82", "start", 0.7, 1.0, 1.6, 0.7),
          L("ice.settle", "Hit+2.95", "start", 0.35, 0.95, 1.2, 0.6)],
    hit=[_hit("ice.m1.hit", 0.7, 0.9, 1.0), _hit("ice.tinkle", 0.35, 0.95, 0.6, 0.95)])
# V: the riser (a slide of snow swelling up to Hit, cut there, with ice crackling over it) and small spires cracking
# up, quickening (0.60 to 0.90); the inner crown on Hit: the hardest deep crack over the one ult.boom; ring 2 on Hit2, a bigger crack; the
# rim, the towers and the avalanche on Hit3: the biggest crack, a low boom and the long roar of snow; the crown stands
# (snow sliding, ice creaking under its own weight); it comes down ring by ring, each a crash of ice with a thump of
# snow (3.7, 4.15, 4.6, each lower); the towers break last (5.7) with the snow rolling out; the last chunks settle
RECIPES["avalanche_crown"] = recipe(
    "Avalanche Crown (V, ultimate)",
    cast=[L("ice.avalanche", 0.1, "start", 0.5, 1.2, 0.9, 0.08),
          L("ice.freeze", 0.02, "start", 0.5, 0.85, 1.0, 0.05),
          L("ice.m1.snap", 0.60, "start", 0.3, 1.3, 0.2, 0.06),
          L("ice.m1.snap", 0.72, "start", 0.34, 1.22, 0.2, 0.06),
          L("ice.m1.snap", 0.82, "start", 0.38, 1.14, 0.2, 0.06),
          L("ice.m1.snap", 0.90, "start", 0.42, 1.06, 0.2, 0.06),
          L("ice.crack.deep", "Hit", "start", 0.9, 0.9, 2.2, 1.0),
          L("ult.boom", "Hit", "start", 0.8),
          L("ice.crack", "Hit2", "start", 0.7, 0.85, 0.8, 0.25),
          L("ice.crack.deep", "Hit3", "start", 0.8, 0.78, 1.8, 0.8),
          L("boom.heavy", "Hit3", "start", 0.4),
          L("ice.avalanche", "Hit3", "start", 0.75, 1.0, 2.3, 1.0),
          L("ice.snow", "Hit3+0.4", "start", 0.4, 1.0, 2.0, 0.8),
          L("ice.creak", "Hit3+0.9", "start", 0.35, 0.85, 1.4, 0.4),
          L("ice.collapse", "Hit+2.7", "start", 0.65, 1.06, 1.0, 0.35),
          L("ice.powder", "Hit+2.7", "peak", 0.5, 1.0),
          L("ice.collapse", "Hit+3.15", "start", 0.7, 0.96, 1.0, 0.35),
          L("ice.powder", "Hit+3.15", "peak", 0.5, 0.92),
          L("ice.collapse", "Hit+3.6", "start", 0.75, 0.88, 1.3, 0.5),
          L("ice.powder", "Hit+3.6", "peak", 0.55, 0.85),
          L("ice.collapse", "Hit+4.7", "start", 0.8, 0.76, 2.2, 1.0),
          L("ice.avalanche", "Hit+4.8", "start", 0.5, 0.85, 2.2, 1.2),
          L("ice.settle", "Hit+5.3", "start", 0.35, 0.9, 1.5, 0.8)],
    hit=[_hit("ice.m1.fin", 0.45, 0.9, 0.6)])
# F: ice blooms under the feet on Ride (a crisp crack and a cold scrape); blades on ice for the ride's 3 s (the bed);
# the wake's spikes break behind the skater (small glassy breaks, each its own pitch); the last ice cracks off at the
# end
RECIPES["ice_path"] = recipe(
    "Ice Path (F)",
    cast=[L("ice.crack", "Ride", "start", 0.6, 1.2, 0.5, 0.15),
          L("ice.m1.swish", "Ride", "peak", 0.4, 1.0),
          L("ice.tinkle", "Ride+1.2", "start", 0.25, 1.15, 0.4, 0.15),
          L("ice.tinkle", "Ride+1.9", "start", 0.25, 1.0, 0.4, 0.15),
          L("ice.tinkle", "Ride+2.6", "start", 0.25, 1.1, 0.4, 0.15),
          L("ice.shatter", "Ride+3.0", "start", 0.45, 1.15, 0.7, 0.3)],
    loop=("ice.skate", "Ride", 3.0))
EFFECTS = {}

# each recipe's level (_level), measured on the offline mix (tools/sound_ear.py render's own mix, every option): its
# loudest option's peak (over every take of it) lands at 0.86 for M1 strikes, 0.93 for the finisher and the skills,
# 0.96 for the ultimate
FIT = {
    'ice.m1.1': 0.717,
    'ice.m1.2': 0.782,
    'ice.m1.3': 0.717,
    'ice.m1.4': 0.809,
    'ice_shards': 0.903,
    'frost_spear': 1.081,
    'glacier_floor': 1.094,
    'avalanche_crown': 0.706,
    'ice_path': 1.329,
}
for _k, _s in FIT.items():
    _level(RECIPES[_k] if _k in RECIPES else EFFECTS[_k], _s)
