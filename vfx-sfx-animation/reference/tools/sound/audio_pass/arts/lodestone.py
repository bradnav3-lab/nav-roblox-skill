"""Lodestone (earth): iron pulled by a magnetic field. Heavy iron: I-beam and sledgehammer clunks, chains
rattling and snapping taut, metal scraping and grinding, armour plates clanking into a shell, metal groaning and
popping under stress, a storm of metal debris rattling and bursting. Never the Iron Jian's bright blade rings and
shings (heavy, dull, industrial iron), never Stone's rock.

Library (2026-11-08): Metal Impact Sledge Hammer Hits On 5 Ft I-Beam, Metal Impact Heavy Clunking Hits Scraping,
Metal Impacts And Scrapes, Chains And Metal Impacts, Chain Rattle(s), Iron Manacles Thick Metal Movement Heavy
Chain, Armor Metal Clanks/Clanking, Plate Armor Movement, Metal Crash, Metal Rack Crash, Metal Rattle And Crash,
Metal Debris, Metal Pop Snap Stress, Metal Snaps Resonant, Metal Stress, Metal Creak Piercing Impacts Twisting.
Its pool may say metal, iron, chain and magnet (earth's own pool bans metal).
"""
from arts.common import DESIGNED
from kit import H, L, recipe

GROUP = "Lodestone"
ITEM = "lodestone"
IDENTITY = "lodestone"
LEVEL = {"gain": 1.3, "near": 16}

POOLS = {
    "lodestone": ["metal impact", "heavy metal impact", "metal crash", "metal scrape", "metal scrapes",
                  "metal debris", "metal stress", "metal creak", "metal snap", "metal pop", "iron", "iron impact",
                  "steel impact", "i-beam", "sledge hammer metal", "chain", "chains", "chain rattle", "chain drop",
                  "manacles", "armor", "armor clank", "plate armor", "metal plate", "metal rattle", "magnet",
                  "metal grind", "metal groan", "metal tank impact", "metal whoosh"],
}
SOURCE = {"lodestone": ["metal", "iron", "steel", "chain", "armor", "armour", "magnet", "manacle", "beam",
                        "sledge"]}
DENY = {
    "lodestone": DESIGNED + ["robot", "sword", "knife", "blade", "shing", "axe", "dagger", "shield", "scabbard",
                             "chainsaw", "lamp", "switch", "pull chain", "fence", "link", "keys", "key", "pot",
                             "pan", "spatula", "utensil", "porcelain", "kitchen", "cymbal", "bell", "gong", "piano",
                             "string", "wire", "car", "trailer", "fender", "door", "doors", "latch", "lid", "box",
                             "toolbox", "bucket", "tin", "can", "trash", "garbage", "cart", "shopping", "locker",
                             "lockers", "bike", "wheel", "pipe drop", "underwater", "water", "glass", "wood", "rock",
                             "stone", "dirt", "concrete", "gravel", "vehicle", "train", "ship", "hull",
                             "crown", "headgear", "anvil", "blacksmith", "coin", "coins", "cash", "jewelry",
                             "bracelet", "zipper", "buckle", "belt", "golf", "club", "bat", "spring", "springs",
                             "venetian", "blind", "blinds", "ice", "cube", "cubes"],
}
NOT = {"lodestone": ["water", "fire", "ice"]}
GENERIC = {"lodestone": "the sound of heavy iron clanking and chains rattling"}

SLOTS = {
    # M1: a heavy iron whoosh aligned by its peak to Hit, filings and chain rattling, a heavy clunk on the target
    "lodestone.m1.swish": ("whoosh", "lodestone", "a heavy iron chain swinging through the air with a rattle",
                           {"noise": 0.2, "events": 4}),
    "lodestone.m1.tail": ("tail", "lodestone", "metal chains and filings rattling and settling", {"noise": 0.4,
                          "events": 10}),
    "lodestone.m1.hit": ("impact", "lodestone", "a heavy iron weight clunking hard into something",
                         {"noise": 0.15, "events": 3}),
    "lodestone.m1.fin": ("impact", "lodestone", "a sledgehammer slamming a steel beam, a huge heavy metal clang",
                         {"noise": 0.15, "events": 3}),
    # skills: the gauntlet assembling, the magnetic yank and snap, the iron shell
    "lodestone.gather": ("cast", "lodestone", "metal pieces rattling and clinking together, assembling",
                         {"noise": 0.5, "events": 30}),
    "lodestone.pull": ("cast", "lodestone", "metal groaning and creaking under a strong pull, twisting stress",
                       {"noise": 0.5, "events": 12}),
    "lodestone.snap": ("impact", "lodestone", "a heavy chain snapping taut with a loud metal clank",
                       {"noise": 0.2, "events": 4}),
    "lodestone.shell": ("crash", "lodestone", "heavy armour plates clanking and locking together",
                        {"noise": 0.3, "events": 10}),
    # the ultimate: metal groaning as the field rises, the vortex of debris, the burst, debris clattering down
    "lodestone.charge": ("cast", "lodestone", "huge metal groaning and creaking louder under rising stress",
                         {"noise": 0.6, "events": 30}),
    "lodestone.storm": ("loop", "lodestone", "a storm of metal debris rattling, scraping and clanking"),
    "lodestone.burst": ("crash", "lodestone", "a huge metal crash, heavy scrap metal smashing everywhere",
                        {"noise": 0.4, "events": 8}),
    "lodestone.after": ("after", "lodestone", "metal debris clattering down and settling"),
    # (2026-11-10, phase 2) the field's snaps (dry metal pops under stress: nothing like Lightning's zaps)
    "lodestone.pop": ("impact", "lodestone", "a sharp short pop of metal snapping under stress",
                      {"noise": 0.2, "events": 3, "need": ["pop", "snap"]}),
}

DRAFT = {
    "lodestone.m1.1-3": [("lodestone.m1.swish", "release", "peak", "pitches 1.04, 0.97, 1.08"),
                         ("lodestone.m1.tail", "release", "start", "vol 0.35, span 0.5"),
                         ("lodestone.m1.hit", "impact", "start", "")],
    "lodestone.m1.4": [("lodestone.m1.swish", "release", "peak", "pitch 0.88"), ("lodestone.m1.tail", "release",
                       "start", "span 1.0"), ("lodestone.m1.fin", "impact", "start", ""),
                       ("boom.heavy", "impact", "start", "0.3")],
    "lodestone_fist": [("lodestone.gather", "charge", "start", "the gauntlet assembling, span 0.5"),
                       ("lodestone.m1.swish", "release", "peak", "two punches, pitches 0.95, 0.88"),
                       ("lodestone.m1.fin", "impact", "start", "")],
    "magnet_pull": [("lodestone.pull", "charge", "start", "span 0.6"), ("lodestone.snap", "release", "start",
                    "the yank"), ("lodestone.m1.hit", "impact", "start", "")],
    "iron_shell": [("lodestone.shell", "release", "start", "span 1.6")],
    "magnetic_storm": [("lodestone.charge", "charge", "end", "the riser"), ("lodestone.storm", "loop-start", "",
                       "the vortex while it pulls (seconds = the pulses)"), ("lodestone.m1.hit", "pulse", "start",
                       "vol 0.45"), ("lodestone.burst", "last-pulse", "start", "the burst outward, span 3"),
                       ("ult.boom", "last-pulse", "start", "0.7"),
                       ("lodestone.after", "aftermath", "start", "span 4, fade 1.5")],
    "polarity_leap": [("lodestone.snap", "release", "start", "the launch, pitch 1.1"),
                      ("lodestone.m1.tail", "land", "start", "a rattle on landing, span 0.6")],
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
# Locked to src/client/Arts/Lodestone.luau (the effects the owner approved): M1 contact on Hit (0.167, the finisher
# 0.233); Lodestone Fist's field waking, the gauntlet clamping 0.12 to 0.27, the spikes 0.23, the hammer blow 0.30, the
# nails 0.31 on, the second strike 0.40, the gauntlet falling apart 0.62, the nails cooling to ~2.5; Magnet Pull's
# whine, the lashes 0.30, the bite 0.42, the haul 0.48 to 0.65, the catch 0.65; Iron Shell's plates tearing up, the
# lock 0.30, the 3 s hold, the drop 3.30; Magnetic Storm's charge 0 to 1.0 with pre-flashes 0.66/0.78/0.88, the pull
# igniting 1.00, the vortex to 1.80 with thumps 1.20/1.40/1.60, THE BURST 1.80, iron raining to ~5.9; Polarity Leap's
# coil, the launch 0.30, the glide, the landing ~3.2. Heavy iron and the field: clangs, chain lashes, scrapes, rattles
# and dry metal pops for the field's snaps (never Lightning's zaps, never the Jian's bright rings); boom.heavy under the
# finisher, the hammer blow, the catch, the lock and the ignition, ult.boom once (the burst).
RECIPES = {}
for _i, _p in ((1, 1.08), (2, 1.0), (3, 0.86)):
    RECIPES[f"lodestone.m1.{_i}"] = recipe(
        f"Lodestone strike {_i} (M1 {_i})",
        cast=[L("lodestone.pop", 0.02, "start", 0.3, 1.3, 0.1, 0.03),
              L("lodestone.m1.swish", "Hit", "peak", 0.5, _p, 0.8),
              L("lodestone.m1.tail", "Hit+0.02", "start", 0.2, _p + 0.1, 0.3, 0.15)],
        hit=[_hit("lodestone.snap", 0.6, _p, 0.3), _hit("lodestone.m1.hit", 0.45, _p, 0.4)])
# the finisher: both palms and a stamp, a second clang, nails thunking into the ground; on the body the drum-heavy
# clang and the one deep boom; iron chips tinkling down
RECIPES["lodestone.m1.4"] = recipe(
    "Lodestone finisher (M1 4)",
    cast=[L("lodestone.m1.swish", "Hit", "peak", 0.55, 0.85, 0.8),
          L("lodestone.snap", "Hit+0.05", "start", 0.45, 0.9, 0.3, 0.1)]
    + [L("lodestone.pop", f"Hit+{dt}", "start", 0.3, p, 0.1, 0.03) for dt, p in ((0.12, 0.75), (0.17, 0.7), (0.22, 0.8))]
    + [L("lodestone.m1.tail", "Hit+0.37", "start", 0.25, 1.0, 0.8, 0.5)],
    hit=[_hit("lodestone.m1.fin", 0.8, 0.95, 0.6), H("boom.heavy", 0.3)])
# Z: the field waking in a rising creak with filings rattling (0 to 0.28); the gauntlet's plates clacking on, each
# higher (0.12 to 0.27), the spikes' sharp clank (0.23); THE hammer blow (0.30): a drum-heavy iron clang over the deep
# boom with the swing's iron whoosh; nails thunking into the ground (0.34, 0.39, 0.44); the second strike's brighter
# clang (0.40); the gauntlet falling apart in a clatter (0.62); the field creaking down with the nails ticking to ~2.5
RECIPES["lodestone_fist"] = recipe(
    "Lodestone Fist (Z)",
    cast=[L("lodestone.charge", 0.0, "start", 0.3, 1.2, 0.28, 0.06),
          L("lodestone.after", 0.02, "start", 0.2, 1.4, 0.25, 0.08)]
    + [L("lodestone.pop", t, "start", 0.35, p, 0.07, 0.02) for t, p in ((0.12, 0.95), (0.19, 1.05), (0.26, 1.2))]
    + [L("lodestone.snap", 0.23, "start", 0.35, 1.3, 0.2, 0.06),
       L("lodestone.m1.swish", "Hit", "peak", 0.45, 0.9, 0.8),
       L("lodestone.m1.fin", "Hit", "start", 0.65, 0.85, 0.8, 0.3),
       L("boom.heavy", "Hit", "start", 0.4)]
    + [L("lodestone.pop", t, "start", 0.3, 0.75, 0.1, 0.03) for t in (0.34, 0.39, 0.44)]
    + [L("lodestone.m1.hit", 0.4, "start", 0.6, 1.2, 0.4, 0.15),
       L("lodestone.after", 0.62, "start", 0.4, 1.0, 1.0, 0.5),
       L("lodestone.m1.tail", 0.65, "start", 0.3, 1.0, 0.5, 0.3),
       L("lodestone.charge", 0.7, "start", 0.2, 1.0, 1.8, 1.2)]
    + [L("lodestone.pop", t, "start", 0.15, p, 0.1, 0.03) for t, p in ((1.0, 1.3), (1.4, 1.2), (1.9, 1.35))],
    hit=[_hit("lodestone.m1.hit", 0.45, 0.95, 0.35)])
# X: a rising metal whine in the palm with dry pops (0 to 0.28); the lashes (0.30) chains cracking out with a clank; the
# hooks biting far off (0.42) in a distant clank; the haul (0.48 to 0.65) a grinding scrape and chains rattling; the catch
# (0.65) a heavy iron clang and a deep thump; iron settling and pops crawling along the furrows
RECIPES["magnet_pull"] = recipe(
    "Magnet Pull (X)",
    cast=[L("lodestone.charge", 0.0, "start", 0.35, 1.4, 0.28, 0.06),
          L("lodestone.pop", 0.12, "start", 0.2, 1.3, 0.08, 0.03),
          L("lodestone.pop", 0.22, "start", 0.2, 1.4, 0.08, 0.03),
          L("lodestone.m1.swish", "Hit", "peak", 0.6, 1.1, 0.8),
          L("lodestone.snap", "Hit+0.02", "start", 0.5, 1.2, 0.3, 0.1),
          L("lodestone.m1.fin", 0.42, "start", 0.4, 1.1, 0.5, 0.2),
          L("lodestone.pull", 0.48, "start", 0.6, 1.0, 0.19, 0.05),
          L("lodestone.m1.tail", 0.5, "start", 0.3, 1.0, 0.15, 0.05),
          L("lodestone.m1.fin", 0.65, "start", 0.85, 0.9, 0.7, 0.3),
          L("boom.heavy", 0.65, "start", 0.3),
          L("lodestone.after", 0.7, "start", 0.3, 1.0, 1.5, 1.0),
          L("lodestone.pop", 0.9, "start", 0.15, 1.2, 0.08, 0.03),
          L("lodestone.pop", 1.3, "start", 0.15, 1.3, 0.08, 0.03)],
    hit=[_hit("lodestone.m1.hit", 0.6, 1.0, 0.4)])
# C: plates tearing up with a scrape and the field's creak rising (0 to 0.28); the plates rushing in (cresting 0.27);
# THE lock (0.30): the plates slamming shut in one huge clang over a deep boom; the shell's bed of sheet metal creaking
# for the 3 s with dry pops at the seams; the drop (3.30): the creak falling away and the plates clanging down; rattling
# to rest
RECIPES["iron_shell"] = recipe(
    "Iron Shell (C)",
    cast=[L("lodestone.pull", 0.0, "start", 0.35, 1.1, 0.28, 0.06),
          L("lodestone.charge", 0.0, "start", 0.3, 1.3, 0.28, 0.06),
          L("lodestone.m1.swish", 0.27, "peak", 0.4, 0.9, 0.8),
          L("lodestone.shell", "Hit", "start", 0.9, 0.9, 0.8, 0.3),
          L("lodestone.m1.fin", "Hit+0.01", "start", 0.6, 0.8, 0.6, 0.25),
          L("boom.heavy", "Hit", "start", 0.35)]
    + [L("lodestone.pop", t, "start", 0.15, p, 0.08, 0.03) for t, p in ((0.8, 1.2), (1.5, 1.1), (2.2, 1.25), (2.9, 1.15))]
    + [L("lodestone.charge", 3.25, "start", 0.3, 0.7, 0.25, 0.15),
       L("lodestone.after", 3.3, "start", 0.6, 1.0, 1.4, 0.6),
       L("lodestone.snap", 3.3, "start", 0.4, 0.9, 0.3, 0.1)],
    loop=("lodestone.storm", "Hit", 3.0))
# V: the storm gathering: metal groaning and rising (0 to 1.0) with scrap whirring past louder, pre-flash pops (0.66,
# 0.78, 0.88, louder each); the pull igniting (1.00): a heavy clang and a deep boom; the vortex grinding and rattling to
# 1.80 with a heavy thump on each pulse, higher each (1.20, 1.40, 1.60); THE BURST (1.80): the one deep boom, a colossal
# metal crash, shrapnel's whoosh; iron raining and clanging for seconds with nails pinging, the creak ringing out to ~5.9
RECIPES["magnetic_storm"] = recipe(
    "Magnetic Storm (V, ultimate)",
    cast=[L("lodestone.charge", 0.0, "start", 0.6, 0.8, 1.0, 0.1),
          L("lodestone.pull", 0.1, "start", 0.4, 0.9, 0.85, 0.1)]
    + [L("lodestone.pop", t, "start", v, p, 0.12, 0.04) for t, v, p in ((0.66, 0.3, 1.0), (0.78, 0.38, 1.1), (0.88, 0.45, 1.2))]
    + [L("boom.heavy", "Hit", "start", 0.45),
       L("lodestone.m1.fin", "Hit", "start", 0.6, 0.75, 0.6, 0.25),
       L("lodestone.pull", "Hit", "start", 0.6, 1.0, 0.8, 0.05)]
    + [L("lodestone.snap", f"Hit+{dt}", "start", 0.45, p, 0.25, 0.08) for dt, p in ((0.2, 1.0), (0.4, 1.1), (0.6, 1.2))]
    + [L("ult.boom", "Hit+0.8", "start", 0.85),
       L("lodestone.burst", "Hit+0.8", "start", 0.65, 0.85, 2.2, 0.8),
       L("lodestone.m1.swish", "Hit+0.8", "peak", 0.5, 0.75, 0.8),
       L("lodestone.after", "Hit+1.0", "start", 0.5, 1.0, 3.6, 2.0),
       L("lodestone.charge", "Hit+1.2", "start", 0.25, 0.7, 3.0, 2.0)]
    + [L("lodestone.pop", f"Hit+{dt}", "start", 0.2, p, 0.1, 0.03) for dt, p in ((1.3, 1.1), (1.9, 1.2), (2.6, 1.05), (3.4, 1.15))],
    loop=("lodestone.storm", "Hit", 0.8),
    hit=[_hit("lodestone.m1.hit", 0.55, 0.85, 0.35)])
# F: the coil charging under the feet, a whine climbing and a plate grinding up (0 to 0.28); the launch (0.30): a heavy
# iron thump with a railgun whoosh; a faint high creak for the glide with dry crackles; the landing (~3.2) a light clank
RECIPES["polarity_leap"] = recipe(
    "Polarity Leap (F)",
    cast=[L("lodestone.charge", 0.0, "start", 0.35, 1.5, 0.28, 0.05),
          L("lodestone.pull", 0.02, "start", 0.3, 0.9, 0.26, 0.05),
          L("lodestone.m1.fin", "Hit", "start", 0.7, 0.9, 0.5, 0.2),
          L("lodestone.m1.swish", "Hit", "peak", 0.5, 1.2, 0.8),
          L("lodestone.charge", 0.35, "start", 0.2, 1.5, 2.8, 1.0)]
    + [L("lodestone.pop", t, "start", 0.15, p, 0.08, 0.03) for t, p in ((1.0, 1.3), (1.8, 1.2), (2.5, 1.35))]
    + [L("lodestone.snap", 3.2, "start", 0.4, 1.1, 0.3, 0.1),
       L("lodestone.pop", 3.22, "start", 0.25, 1.2, 0.1, 0.03)])
EFFECTS = {}

# each recipe's level (_level): its render peak at the target, no variant draw far past 1.0 (scratch tool fit.py)
FIT = {
    'lodestone.m1.1': 0.908,
    'lodestone.m1.2': 0.826,
    'lodestone.m1.3': 0.861,
    'lodestone.m1.4': 0.746,
    'lodestone_fist': 0.665,
    'magnet_pull': 0.777,
    'iron_shell': 0.798,
    'magnetic_storm': 0.673,
    'polarity_leap': 1.056,
}
for _k, _s in FIT.items():
    _level(RECIPES[_k] if _k in RECIPES else EFFECTS[_k], _s)
