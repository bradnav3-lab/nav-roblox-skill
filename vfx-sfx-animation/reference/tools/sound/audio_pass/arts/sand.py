"""Sand (earth, phase): gold sand that flows, whips and towers. It sounds like real sand: hissing gritty rushes,
sand pouring and raining, soft heavy whomps when it lands, and a desert wind that carries it. Never Stone's rocks
(crashing stone) and never Gust's clean wind: the grit is always in it.

Library (2026-11-08): sand is thin. About a dozen sand families with ~140 takes in all (Sand Bag Slide 24, Pour
Debris 25, Sand Pour 10, Sand Slide 9, Sand Impacts 9, Sand Whomps 8, Sand Rumble Hissing Pass Bys 8, Reverse
Sucks Poking Sand 8, Raining Sand 6, Debris Rain 8 ...), so the palette is a few slots reused across moves at
different pitches (the Jian way) rather than one slot per move; the storm gets its own wind pool.
"""
from arts.common import DESIGNED
from kit import H, L, effect, recipe

GROUP = "Sand"
ITEM = "sand"
IDENTITY = "sand"
LEVEL = {"gain": 1.3, "near": 16}

POOLS = {
    "sand": ["sand", "sand pour", "sand hiss", "sand impact", "sand impacts", "sand slide", "sand whomps",
             "sand rumble", "raining sand", "sand silt", "sand burst", "sand throw", "sand drop", "sand dig",
             "shovel sand", "sand bag", "pour debris", "debris sprinkling", "debris rain", "dirt pour", "grit",
             "sandy", "sand spill", "sand scrape", "earth scrape"],
    # (2026-11-10) the grit in the storm: pebbles and gravel rattling and pattering (nobody else plays them)
    "sand_grit": ["pebbles", "gravel shovel", "gravel pan"],
    "sand_wind": ["desert wind", "sandstorm", "dust storm", "wind storm", "howling wind", "strong wind",
                  "wind gusts", "gale", "windstorm", "wind roar", "wind", "wind whoosh", "wind gust", "wind howl", "whirlwind", "wind swirl", "storm wind", "gust"],
}
SOURCE = {
    "sand": ["sand", "silt", "desert", "dune", "grit", "pour debris", "debris sprinkl", "debris rain", "dirt pour",
             "earth scrape"],
    "sand_wind": ["wind", "gust", "gale", "storm", "desert", "howl"],
    "sand_grit": ["pebble", "gravel"],
}
DENY = {
    "sand": DESIGNED + ["paper", "sander", "sanding", "sandwich", "deserted", "road", "traffic", "dustbuster",
                        "cereal", "water", "surf", "ocean", "wave", "rock", "rocks", "stone", "gravel", "boulder",
                        "wood", "metal", "glass", "ice", "snow", "pig", "fire", "vehicle", "curb"],
    "sand_grit": DESIGNED + ["wood", "concrete", "plastic", "metal", "glass", "water", "vehicle", "tire", "tires",
                             "wheel", "car", "bucket", "billiard", "boulder", "planter", "shovel hit"],
    "sand_wind": DESIGNED + ["traffic", "winding", "wrench", "ratchet", "gear", "cosmic", "melodic", "longing", "rain", "thunder", "water", "eerie", "chime", "chimes", "tunnel", "turbo", "shaft",
                             "interior", "basement", "fire", "hurricane", "choral", "gods", "pig", "flag", "cloth",
                             "sail", "wolves", "door", "window", "rattle", "lung", "fingers", "wood", "spaceship"],
}
UNBAN = {"sand": ["bag"]}  # sand poured from a bag, a sandbag sliding: real sand
# (CLAP hears any whoosh as flames and any thump as rocks: those negatives stay off whooshy or thumpy sources,
# whose titles already prove what they are)
NOT = {"sand": ["water", "metal", "ice"], "sand_wind": ["water", "metal", "ice"], "sand_grit": ["water", "metal", "ice"]}
GENERIC = {"sand": "the sound of sand pouring and hissing"}

SLOTS = {
    # M1 (the Jian model): a hissing swipe aligned by its peak to Hit, a short trickle of falling sand, the gritty
    # thump on the target; the finisher a heavy whomp
    "sand.m1.swish": ("whoosh", "sand", "a fast hissing whoosh of sand swiping through the air", {"noise": 0.15}),
    "sand.m1.tail": ("cast", "sand", "sand trickling and pouring down with a soft hiss", {"events": 8, "noise": 0.5}),
    "sand.m1.hit": ("impact", "sand", "a thump of sand hitting a body, a gritty impact", {"noise": 0.15, "events": 3}),
    "sand.m1.fin": ("impact", "sand", "a heavy burst of sand slamming down, a big gritty whomp",
                    {"noise": 0.15, "events": 3}),
    # skills: the whip lash, the cone blast, the sinking pit, the burrow slide
    "sand.whip": ("whoosh", "sand", "a whip of sand lashing with a hissing gritty rush", {"noise": 0.2, "events": 3}),
    "sand.blast": ("crash", "sand", "a blast of sand spraying out in a hissing burst", {"noise": 0.3, "events": 6}),
    "sand.pit": ("cast", "sand", "sand sliding and sinking into a pit with a churning hiss", {"noise": 0.5}),
    "sand.slide": ("cast", "sand", "a heavy sack of sand dragged fast across the ground, gritty sliding",
                   {"noise": 0.5}),
    # the ultimate: a desert wind rising to a sandstorm wall that rolls down the line, sand raining after
    "sand.storm.charge": ("cast", "sand", "sand hissing and rushing louder and louder as a storm builds",
                          {"noise": 0.6}),
    "sand.storm.wall": ("crash", "sand", "a huge roaring rush of blasting sand, a sandstorm wall hitting",
                        {"noise": 0.5, "events": 8}),
    "sand.storm.loop": ("loop", "sand_wind", "a howling sandstorm wind blowing steadily"),
    "sand.settle": ("after", "sand", "sand raining down and settling with a long soft hiss"),
    # (2026-11-10, phase 2) the rocks and grit knocking in the storm and raining down after the collapse
    "sand.pebbles": ("cast", "sand_grit", "pebbles and gravel rattling, clattering and pattering down",
                     {"events": 30, "noise": 0.6}),
}

# The design per move. Beats: charge (from the wind-up to the release), release (the clip's Hit = spec.hitAt),
# impact (each hit on the target), pulse (each damage pulse), aftermath (after the last pulse), loop-start/-end.
DRAFT = {
    "sand.m1.1-3": [("sand.m1.swish", "release", "peak", "each strike its own pitch (1.04, 0.97, 1.08)"),
                    ("sand.m1.tail", "release", "start", "vol 0.35, span 0.5"),
                    ("sand.m1.hit", "impact", "start", "plus body.light 0.3")],
    "sand.m1.4": [("sand.m1.swish", "release", "peak", "pitch 0.88, bigger"), ("sand.m1.tail", "release", "start",
                  "span 1.0"), ("sand.m1.fin", "impact", "start", ""), ("boom.heavy", "impact", "start", "0.35")],
    "sand_whip": [("sand.whip", "release", "peak", "one lash per strike pulse, pitches 1.0, 1.08, 0.94"),
                  ("sand.m1.tail", "release", "start", "span 0.6"), ("sand.m1.hit", "impact", "start", "")],
    "sandblast": [("sand.pit", "charge", "start", "a short gather, span 0.3"),
                  ("sand.blast", "release", "start", "the cone, span 1.4"), ("sand.m1.hit", "impact", "start", "")],
    "quicksand_pit": [("sand.pit", "release", "start", "the pit opening, span 2.5, fade 1.0"),
                      ("sand.m1.fin", "pulse", "start", "vol 0.6 each pull pulse"),
                      ("sand.settle", "aftermath", "start", "span 3, fade 1.5")],
    "desert_storm": [("sand.storm.charge", "charge", "end", "riser through the charge"),
                     ("sand.storm.wall", "release", "start", "the wall rising, span 3"), ("ult.boom", "release",
                     "start", "0.7"), ("sand.storm.loop", "loop-start", "", "while the wall travels"),
                     ("sand.m1.fin", "pulse", "start", "vol 0.5"),
                     ("sand.settle", "aftermath", "start", "span 5, fade 2")],
    "burrow_dash": [("sand.slide", "release", "start", "into the sand, span 0.8"),
                    ("sand.m1.fin", "land", "start", "bursting out")],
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


# ------------------------------------------------------------------ phase 2: the recipes (2026-11-10)
# Locked to src/client/Arts/Sand.luau (the effects the owner approved): M1 contact on Hit (0.167, the finisher 0.233);
# Sand Whip's climb 0 to 0.30, the lash whirling behind (0.15), cracks 0.30/0.35/0.40, the whip falling 0.47, the drift
# to ~3.2; Sandblast's gather, the blast 0.30, the jets landing 0.46, the second blast 0.50, crowns 0.57, dust to ~3.7;
# Quicksand Pit's churn, the palms 0.27, the drop 0.30, the drain to 1.2 with gulps 0.50/0.70, settling to ~4.6; Desert
# Storm's riser 0 to 0.75, the gather's suck into near-silence, pre-blasts 0.80/0.88/0.94, the storm 1.00, the wall
# marching to 2.50 with surges 1.25 to 2.25, the collapse 2.50, the wind dying to ~7; Burrow Dash's dive 0.30, the mound
# racing to 0.55, the burst 0.55; the phase. Roles as the sword's: a hissing swipe of sand peaking on the release, sand
# trickling after, a gritty thump on the body; the desert wind and the pebbles only in the storm; one deep boom only under
# the big releases (Sandblast's second blast, the pit's drop, the storm's release (ult.boom) and collapse).
RECIPES = {}
for _i, _p in ((1, 1.06), (2, 0.98), (3, 0.92)):
    RECIPES[f"sand.m1.{_i}"] = recipe(
        f"Sand strike {_i} (M1 {_i})",
        cast=[L("sand.m1.swish", "Hit", "peak", 0.6, _p, 1.0),
              L("sand.whip", "Hit+0.01", "start", 0.2, _p + 0.1, 0.25, 0.1),
              L("sand.m1.tail", "Hit+0.05", "start", 0.22, _p + 0.1, 0.5, 0.3)]
        + ([L("sand.blast", "Hit", "start", 0.35, 0.9, 0.5, 0.25)] if _i == 3 else []),  # the hammer's crown
        hit=[_hit("sand.m1.hit", 0.8, _p, 0.4)])
# the finisher: both hands, a short sandblaster roar, crowns thumping up, grains pattering; on the body a gritty slam
# and the one deep thud
RECIPES["sand.m1.4"] = recipe(
    "Sand finisher (M1 4)",
    cast=[L("sand.whip", "Hit", "peak", 0.6, 0.9, 0.6),
          L("sand.blast", "Hit+0.02", "start", 0.5, 0.9, 0.7, 0.3),
          L("sand.m1.tail", "Hit+0.17", "start", 0.3, 1.0, 1.0, 0.6)],
    hit=[_hit("sand.m1.hit", 0.85, 0.85, 0.5), H("boom.heavy", 0.3)])
# Z: a hiss climbing the arm (0 to 0.28); the lash whirling past behind (cresting 0.2); three dry cracks, each lower,
# the last the biggest with a gritty splash (0.30, 0.35, 0.40); the whip collapsing in a pouring rush (0.47); sand
# settling to ~3.2
RECIPES["sand_whip"] = recipe(
    "Sand Whip (Z)",
    cast=[L("sand.m1.tail", 0.0, "start", 0.3, 1.2, 0.28, 0.06),
          L("sand.m1.swish", 0.2, "peak", 0.4, 0.85, 0.6)]
    + [L("sand.whip", t, "peak", v, p, 0.4) for t, v, p in ((0.3, 0.6, 1.05), (0.35, 0.6, 0.98), (0.4, 0.75, 0.9))]
    + [L("sand.blast", 0.4, "start", 0.4, 0.85, 0.5, 0.25),
       L("sand.slide", 0.47, "start", 0.4, 1.0, 0.6, 0.3),
       L("sand.settle", 0.65, "start", 0.35, 1.0, 2.5, 1.5)],
    hit=[_hit("sand.m1.hit", 0.6, 1.0, 0.35)])
# X: a swirling hiss gathering in the hands (0 to 0.28); the blast (0.30) a roaring sandblaster rush; the jets slamming
# down (0.46) in dull thuds; the second blast (0.50) bigger with the deep boom; crowns of sand fwumping up at the far edge
# (0.57, 0.63); dust and grains settling to ~3.7
RECIPES["sandblast"] = recipe(
    "Sandblast (X)",
    cast=[L("sand.m1.tail", 0.0, "start", 0.35, 1.1, 0.28, 0.06),
          L("sand.blast", "Hit", "start", 0.8, 1.0, 0.7, 0.3),
          L("sand.slide", 0.46, "start", 0.35, 0.8, 0.3, 0.1),
          L("sand.blast", "Hit+0.2", "start", 0.85, 0.9, 0.8, 0.35),
          L("boom.heavy", "Hit+0.2", "start", 0.4),
          L("sand.whip", 0.57, "start", 0.35, 0.85, 0.3, 0.1),
          L("sand.whip", 0.63, "start", 0.35, 0.8, 0.3, 0.1),
          L("sand.settle", 0.7, "start", 0.35, 1.0, 3.0, 1.8)],
    hit=[_hit("sand.m1.hit", 0.6, 0.95, 0.35)])
# C: a low gritty heave at the aim (0 to 0.28); the palms slapping into the sand (0.27) with a quick rush running off;
# the ground caving in (0.30): a deep collapsing whump of sand and the one deep boom; the drain churning to 1.2 with two
# deep gulps (0.50, 0.70); sand settling into the hole to ~4.6
RECIPES["quicksand_pit"] = recipe(
    "Quicksand Pit (C)",
    cast=[L("sand.slide", 0.0, "start", 0.3, 0.8, 0.27, 0.06),
          L("sand.m1.hit", 0.27, "start", 0.6, 0.85, 0.3, 0.1),
          L("sand.slide", 0.27, "start", 0.35, 1.1, 0.3, 0.1),
          L("boom.heavy", "Hit", "start", 0.4),
          L("sand.blast", "Hit", "start", 0.7, 0.75, 0.9, 0.4),
          L("sand.whip", "Hit+0.2", "start", 0.45, 0.75, 0.35, 0.1),
          L("sand.whip", "Hit+0.4", "start", 0.55, 0.7, 0.4, 0.1),
          L("sand.settle", 1.2, "start", 0.35, 0.9, 3.4, 2.0)],
    loop=("sand.slide", "Hit", 0.9),
    hit=[_hit("sand.m1.hit", 0.55, 0.9, 0.35)])
# V: the desert wind rising from a breeze (0 to 0.75) over the dunes groaning in (0.05, 0.45) and the streams' gritty
# whirl (0.15), then the gather's sudden suck into near-silence (0.75); three small spurts (0.80, 0.88, 0.94); THE storm
# (1.00): the one deep boom and a wall of roaring grit, the howling wind for its march to 2.50 with rocks clattering in
# it and a surge on each hit (1.25 to 2.25, further away each); the collapse (2.50): a deep boom, a huge whoomph of sand
# falling, rocks raining down; the wind dying away and the grains settling to ~7
_SURGES = ((0.25, 0.5, 0.95), (0.5, 0.46, 0.9), (0.75, 0.42, 0.92), (1.0, 0.38, 0.88), (1.25, 0.35, 0.9))
RECIPES["desert_storm"] = recipe(
    "Desert Storm (V, ultimate)",
    cast=[L("sand.storm.loop", 0.0, "start", 0.7, 1.2, 0.78, 0.08),
          L("sand.slide", 0.05, "start", 0.35, 0.7, 0.7, 0.2),
          L("sand.m1.tail", 0.15, "start", 0.3, 1.1, 0.6, 0.15),
          L("sand.slide", 0.45, "start", 0.3, 0.8, 0.3, 0.1),
          L("sand.m1.swish", 0.75, "peak", 0.45, 1.2, 0.6)]
    + [L("sand.m1.hit", t, "start", v, p, 0.2, 0.06) for t, v, p in ((0.8, 0.3, 1.1), (0.88, 0.35, 1.0),
                                                                      (0.94, 0.4, 0.95))]
    + [L("ult.boom", "Hit", "start", 0.8),
       L("sand.blast", "Hit", "start", 0.9, 0.8, 1.2, 0.5),
       L("sand.pebbles", "Hit+0.1", "start", 0.4, 0.9, 1.3, 0.4)]
    + [L("sand.whip", f"Hit+{dt}", "start", v, p, 0.35, 0.1) for dt, v, p in _SURGES]
    + [L("boom.heavy", "Hit+1.5", "start", 0.5),
       L("sand.blast", "Hit+1.5", "start", 0.8, 0.75, 1.4, 0.6),
       L("sand.pebbles", "Hit+1.55", "start", 0.5, 0.85, 1.6, 0.8),
       L("sand.settle", "Hit+1.6", "start", 0.45, 0.9, 4.4, 2.5),
       L("sand.storm.loop", "Hit+1.6", "start", 0.35, 0.8, 3.0, 2.5)],
    loop=("sand.storm.loop", "Hit", 1.5),
    hit=[_hit("sand.m1.hit", 0.5, 0.85, 0.35)])
# F: a dune heaving up ahead (0 to 0.28); the dive (0.30) a whumpf into the sand with a spray; the mound burrowing away
# under the sand to 0.55; the burst out (0.55) an explosive fwump of sand with a deep thump; sand raining back down
RECIPES["burrow_dash"] = recipe(
    "Burrow Dash (F)",
    cast=[L("sand.slide", 0.0, "start", 0.3, 0.9, 0.28, 0.06),
          L("sand.m1.hit", "Hit", "start", 0.6, 0.8, 0.3, 0.1),
          L("sand.blast", "Hit+0.01", "start", 0.4, 1.1, 0.4, 0.2),
          L("sand.blast", 0.55, "start", 0.85, 0.9, 0.9, 0.4),
          L("sand.m1.hit", 0.55, "start", 0.5, 0.7, 0.3, 0.1),
          L("sand.settle", 0.62, "start", 0.3, 1.0, 1.5, 1.0)],
    loop=("sand.slide", "Hit", 0.25),
    hit=[_hit("sand.m1.hit", 0.6, 0.95, 0.35)])
# the server's phase (a hit passing through the Sand user): a dry crumbling rush of sand as the statue slumps, no thud;
# the sand climbing back up in a soft rising hiss (0.30); a last trickle
EFFECTS = {
    "phase": effect("Sand: the body crumbling to sand", [
        L("sand.blast", 0.0, "start", 0.55, 1.1, 0.35, 0.12),
        L("sand.m1.tail", 0.02, "start", 0.3, 1.0, 0.3, 0.15),
        L("sand.m1.swish", 0.3, "start", 0.35, 1.3, 0.3, 0.1),
        L("sand.m1.tail", 0.55, "start", 0.2, 1.1, 0.5, 0.3)]),
}

# each recipe's level (_level): its render peak at the target, no variant draw far past 1.0 (scratch tool fit.py)
FIT = {
    'sand.m1.1': 1.145,
    'sand.m1.2': 1.14,
    'sand.m1.3': 1.141,
    'sand.m1.4': 1.096,
    'sand_whip': 1.065,
    'sandblast': 0.799,
    'quicksand_pit': 0.969,
    'desert_storm': 0.807,
    'burrow_dash': 1.202,
    'phase': 1.75,
}
for _k, _s in FIT.items():
    _level(RECIPES[_k] if _k in RECIPES else EFFECTS[_k], _s)

# ------------------------------------------------------------------ 2026-12-04: ElevenLabs takes, the Art's own module
# (the user: "overhaul the four starter ... powers ... and make sure the sounds and everything is perfect for the new 4
# and also do sand") Every slot above is one ElevenLabs take now (audio/eleven/manifest.json: its prompt, made once,
# 17 credits; shaped, uploaded and registered by tools/eleven_sfx.py), and the effects are Sand's own module
# (src/client/Fighting/Arts/Sand.luau). The recipes keep the server's beats they were written on (the hit frame and its
# pulses did not move); what the new effects changed is written here.
from arts.eleven import reprompt  # noqa: E402

SLOTS = reprompt(SLOTS)

# Desert Storm: the wall marches 1.5 s and slumps into its ridge of dunes; the sand rains down for 3 s after.
for _layer in RECIPES["desert_storm"]["cast"]:
    if _layer["slot"] == "sand.settle":
        _layer["span"], _layer["fade"] = 4.0, 2.0
