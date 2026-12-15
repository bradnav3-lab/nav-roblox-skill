"""Greatsword (tidebreaker): weight (docs/blades/greatsword.md). A slow huge whoosh, heavy steel slamming into the
ground, the ground tearing open and running away, rock bursting out, slabs and stones settling, a massive blade
going through a body. Breaker Tide (the Tidebreaker's signature) is a real wave: the sea drawn up, a great surge
thrown, a roar that runs 45 studs, a breaking wave coming down, rain. The Tidebreaker's sea water on its Cleave and
Ground Rend is its element (arts/blades.py).
"""
from arts.blade_kit import JUNK, by, fit, hit, tiers
from kit import L

GROUP = "Greatsword"
ITEM = "blade_greatsword"
IDENTITY = "gs_steel"
LEVEL = {"gain": 1.3, "near": 16}
BLADE_ELEMENTS = {"tidebreaker": "sea"}

POOLS = {
    "gs_steel": ["heavy whoosh", "big swish", "slowed whip", "low whoosh", "heavy metal impact", "sledgehammer",
                 "metal impact", "axe", "metal bang", "crowbar", "metal plate", "axe impact", "huge whoosh",
                 "metal slam", "heavy metal", "sword hit", "sword impact", "metal hits", "flesh slash", "whoosh",
                 "air whoosh"],
    "gs_ground": ["rock crack", "rock impact", "ground impact", "rock crumble", "rubble", "debris", "rock break",
                  "earthquake", "rock slide", "boulder", "rock smash", "rock crash", "rocks dirt", "rock debris",
                  "rock burst", "rock tumble"],
    "gs_water": ["wave crash", "wave", "big splash", "water surge", "splash", "water rushing", "giant splash",
                 "surf", "water explosion", "water whoosh", "ocean wave", "wave impact", "water burst",
                 "waves crash"],
}
SOURCE = {"gs_steel": ["whoosh", "swish", "swishes", "metal", "sledgehammer", "hammer", "axe", "crowbar", "steel",
                       "iron", "sword", "slash"],
          "gs_ground": ["rock", "stone", "boulder", "rubble", "debris", "gravel", "dirt", "earth", "ground",
                        "landslide", "quake", "crumbl", "slab"],
          "gs_water": ["water", "splash", "wave", "surf", "ocean", "sea", "geyser", "surge"]}
DENY = {"gs_steel": JUNK + ["anvil", "blacksmith", "scissor", "robot", "water", "fire", "wood", "vocal", "web",
                            "electric", "spirit", "solar", "reverse", "suck", "sucks", "tube", "thin", "high",
                            "knife", "cord", "buggy", "small", "claw", "tire", "skillet", "latches", "latch",
                            "box", "table", "locker", "cabinet", "drawer", "gate", "fence", "ladder", "can",
                            "manhole", "wind", "cloth", "rising", "ascending", "punches", "rake", "bat", "dowel",
                            "light", "sweeteners", "screeching", "organic", "rattle", "duel", "broken", "drop",
                            "drops", "dropping", "pole", "sign", "bounce", "bouncing", "pipe", "pipes", "wrench",
                            "hatch", "squeak", "chains", "slapped", "gallon", "car", "lockers", "pallet",
                            "manacles", "movement", "hammering", "reversed", "backwards", "ins"],
        "gs_ground": JUNK + ["water", "fire", "glass", "metal", "wood", "ice", "splash", "mud", "rain", "raining",
                             "shovel", "dig", "digging", "footsteps", "walk", "walking", "run", "running",
                             "wheel", "wheels", "cart", "tires", "ricochets", "ricochet", "bag", "pour", "pouring",
                             "chiseling", "chisel", "statue", "snow", "small", "pebble", "pebbles"],
        "gs_water": JUNK + ["pig", "fire", "rock", "rocks", "fish", "bath", "bathtub", "sink", "faucet", "shower",
                            "hose", "pool", "boat", "paddle", "canoe", "kayak", "logs", "boards", "wood", "knife",
                            "gasoline", "oil", "mud", "swamp", "boil", "boiling", "underwater", "lapping", "gentle",
                            "calm", "small", "light", "drip", "drips", "body", "dive", "swim", "swimmer",
                            "swimming", "metal", "bucket", "jug", "glass", "sand", "tones", "time", "warble",
                            "wavering", "puddle", "kids", "seahorse", "footsteps", "stomps", "hum", "voices"]}
NOT = {"gs_steel": ["water", "fire", "ice"], "gs_ground": ["water", "fire", "ice", "metal"],
       "gs_water": ["fire", "earth", "ice", "metal"]}
# (a sharp clang, clack or knock is a hard transient, which CLAP also hears as a gunshot; the titles rule that out)
DROP_NEG = {"gs_steel": ["a gunshot"]}
GENERIC = {"gs_steel": "the sound of a huge heavy sword swinging slowly and slamming down with a metal impact"}

SLOTS = {
    "gs.whoosh": ("whoosh", "gs_steel", "a big fat heavy whoosh of something huge swinging past",
                  {"noise": 0.25, "events": 2, "len": (0.3, 2.0), "first": True, "need": ["whoosh", "swish"]}),
    "gs.slam": ("impact", "gs_steel", "a huge heavy steel blade slamming into the ground with a loud metal impact",
                {"noise": 0.25, "events": 5, "len": (0.1, 2.2), "need": ["metal", "sledgehammer", "hammer", "axe",
                                                                       "crowbar", "steel", "iron", "sword"]}),
    "gs.cleave": ("impact", "gs_steel", "a massive blade cleaving through a body with a heavy chop",
                  {"noise": 0.2, "events": 3, "len": (0.08, 1.4), "need": ["axe", "sword", "slash"], "not": []}),
    "gs.tear": ("crash", "gs_ground", "the ground tearing open, rock cracking and splitting apart with a rumble",
                {"noise": 0.4, "events": 20}),
    "gs.burst": ("impact", "gs_ground", "rock bursting out of the ground and smashing apart",
                 {"noise": 0.25, "events": 5, "need": ["burst", "smash", "crash", "break", "impact", "crack"]}),
    "gs.rubble": ("after", "gs_ground", "slabs of rock and stones clattering down and settling"),
    # Breaker Tide
    "gs.tide.surge": ("impact", "gs_water", "a great heavy surge of water thrown forward with a whoosh",
                      {"noise": 0.3, "events": 4, "share": True}),
    "gs.tide.run": ("crash", "gs_water", "a big wave roaring as it rolls forward, rushing water",
                    {"noise": 0.7, "events": 60, "share": True}),
    "gs.tide.crash": ("crash", "gs_water", "a huge ocean wave breaking and crashing down",
                      {"noise": 0.4, "events": 8, "share": True, "need": ["crash", "impact", "giant splash"]}),
}


# ------------------------------------------------------------------ the recipes (2026-11-10)
# (SoundController plays at most four copies of one sound at once: runs of quick bursts are cut short so none is
# dropped, and the wave's pulses are the surge's take, not the splash the hits and the jets use.)
# Locked to src/client/Blades/Greatsword.luau and docs/blades/greatsword.md sections 3, 4 and 5 (the sound beats).
# The class's only blade is the Tidebreaker (Legendary, sea water): it plays the `.t4` takes and Breaker Tide. The
# plain and Rare takes are written for the greatswords to come.
RECIPES = {}


def _heft(cast, t):
    """The blade is hefted (a short high whoosh, quiet); Rare and up it charges with its element; Legendary a
    short riser into the blow."""
    cast.append(L("gs.whoosh", 0.03, "start", 0.25, 1.3, 0.2, 0.06))
    if t >= 3:
        cast.append(L("elem.charge", 0.03, "start", by(t, 0, 0, 0.4, 0.4), 1.0, 0.26, 0.05))
    if t >= 4:
        cast.append(L("bl.riser", "Hit", "end", 0.5))


def _cleave(t):
    """Z: the heavy arc is a low, slow, wide whoosh peaking on Hit (0.30), where the point hits the ground: heavy
    steel into earth, the move's main transient; the ground tears on ahead for 0.10 to 0.24 s; slabs sink and
    stones clatter. Rare: the element erupts on the impact and falls back. Legendary: the one deep boom, the echo
    cut (SwingEnd + 0.07, a second airier whoosh), the far end of the split going off (0.64), the tail to about
    2.8. On a body: the massive blade going through, rock thrown up under it."""
    cast = []
    _heft(cast, t)
    cast += [L("gs.whoosh", "Hit", "peak", by(t, 0.9, 0.9, 0.9, 0.95), by(t, 1.0, 1.0, 0.95, 0.9)),
             L("gs.slam", "Hit", "start", 1.0, by(t, 1.0, 1.0, 0.95, 0.9), 0.7, 0.25),
             L("gs.tear", "Hit+0.02", "start", 0.5, 1.0, by(t, 0.3, 0.35, 0.5, 0.7), 0.2),
             L("gs.rubble", "Hit+0.6", "start", 0.3, 1.0, by(t, 0.6, 0.7, 1.0, 1.4), 0.5)]
    hits = [hit("gs.cleave", 1.0, 1.0, 0.8), hit("gs.burst", 0.4, 1.2, 0.4, 0.03)]
    if t >= 3:
        cast += [L("elem.burst", "Hit", "start", 0.55, 1.0, 0.7, 0.3),
                 L("elem.tail", "Hit+0.5", "start", 0.35, 1.0, by(t, 0, 0, 1.6, 2.2), 1.0)]
        hits.append(hit("elem.burst", 0.45, 1.1, 0.5, 0.08))
    if t >= 4:
        cast += [L("boom.heavy", "Hit", "start", 0.5),
                 L("gs.whoosh", "SwingEnd+0.07", "peak", 0.4, 1.25, 0.3, 0.1),
                 L("elem.burst", "Hit+0.34", "start", 0.55, 0.9, 0.7, 0.3),
                 L("gs.burst", "Hit+0.34", "start", 0.45, 1.0, 0.6, 0.25)]
    return {"cast": cast, "hit": hits}


def _rend(t):
    """X: the blade is driven down (a short heavy whoosh) and bites the ground on Hit (0.30): steel into rock; the
    cut runs 40 studs in 0.667 s, a travelling tear with rock breaking on its flanks; the far end bursts
    (Hit + 0.667) and slabs and stones settle. Rare: the element at the break-out, with its flank eruptions, and
    falling back. Legendary: the one deep boom on the slam, the split going off again along its length (seven
    bursts 0.095 s apart from Hit + 0.395, rising), the tail to about 3.5. On a body: the ground coming up under
    its feet."""
    cast = []
    _heft(cast, t)
    cast += [L("gs.whoosh", "Hit", "peak", 0.8, by(t, 1.1, 1.1, 1.05, 1.0)),
             L("gs.slam", "Hit", "start", 1.0, by(t, 1.0, 1.0, 0.95, 0.9), 0.6, 0.2),
             L("gs.tear", "Hit+0.03", "start", 0.65, 1.0, 0.7, 0.15),
             L("gs.burst", "Hit+0.25", "start", 0.3, 1.2, 0.25, 0.1),
             L("gs.burst", "Hit+0.45", "start", 0.3, 1.1, 0.25, 0.1),
             L("gs.burst", "Hit+0.667", "start", 0.8, by(t, 1.0, 1.0, 0.95, 0.9), 0.9, 0.4),
             L("gs.rubble", "Hit+0.9", "start", 0.35, 1.0, by(t, 0.8, 0.8, 1.1, 1.5), 0.6)]
    hits = [hit("gs.cleave", 0.8, 0.9, 0.5), hit("gs.tear", 0.6, 1.1, 0.4)]
    if t >= 3:
        cast += [L("elem.burst", "Hit+0.667", "start", 0.6, 1.0, 0.8, 0.3),
                 L("gs.burst", "Hit+0.767", "start", 0.35, 1.15, 0.3, 0.1),
                 L("gs.burst", "Hit+0.907", "start", 0.35, 1.25, 0.3, 0.1),
                 L("elem.tail", "Hit+0.85", "start", 0.35, 1.0, by(t, 0, 0, 1.6, 2.4), 1.0)]
        if t == 3:  # (Legendary: the echo bursts run under the body already)
            hits.append(hit("elem.burst", 0.45, 1.1, 0.5, 0.06))
    if t >= 4:
        cast.append(L("boom.heavy", "Hit", "start", 0.5))
        # (alternating the element's burst and the surge's take: SoundController plays at most four copies of one
        # sound at once, and the break-out's burst is still sounding under them)
        for i in range(7):
            cast.append(L("elem.burst" if i % 2 == 0 else "gs.tide.surge", f"Hit+{0.395 + 0.095 * i:.3f}", "start",
                          0.3, round(0.9 + 0.05 * i, 2), 0.06, 0.02))
    return {"cast": cast, "hit": hits}


tiers(RECIPES, "cleave", "Cleave (Z)", _cleave)
tiers(RECIPES, "ground_rend", "Ground Rend (X)", _rend)

# C, the Tidebreaker's signature, an Art skill at full strength: a real wave thrown and crashing. The sea is drawn
# up into the blade through the 0.3 s charge (water rushing in, a riser ending on the release, three spurts off the
# ground at 0.13, 0.20, 0.27); the flat two-handed swing is the class's heaviest whoosh, peaking on Hit (0.30) over
# the one deep boom as the wave leaves the ground, a great surge of water; the wave runs 45 studs in 0.9 s, a roar
# that travels, surging on each of its four pulses (a watery thump, kept under the roar); at Hit + 0.9 it comes
# down on the far end: the breaking-wave crash, the move's loudest water; a wall of jets hisses up; what it threw
# comes down as rain, and the line is left running and dripping to about 4.7. Its water is written out in full
# (elem.sea.*): this move is the sea whatever blade ever carries it.
RECIPES["breaker_tide"] = {
    "label": "Breaker Tide (C, signature)",
    "cast": [L("elem.sea.charge", 0.0, "start", 0.5, 1.0, 0.3, 0.04),
             L("bl.riser", "Hit", "end", 0.6),
             L("elem.sea.burst", 0.13, "start", 0.25, 1.4, 0.1, 0.04),
             L("elem.sea.burst", 0.2, "start", 0.25, 1.3, 0.1, 0.04),
             L("elem.sea.burst", 0.27, "start", 0.25, 1.2, 0.1, 0.04),
             L("gs.whoosh", "Hit", "peak", 0.9, 0.9),
             L("boom.heavy", "Hit", "start", 0.6),
             L("gs.tide.surge", "Hit", "start", 0.9, 1.0, 1.2, 0.5),
             L("gs.tide.run", "Hit+0.05", "start", 0.55, 1.0, 1.0, 0.25),
             L("gs.tide.surge", "pulses", "start", 0.3, 1.2, 0.25, 0.1),
             L("gs.tide.crash", "Hit+0.9", "start", 1.0, 1.0, 2.2, 1.0),
             L("elem.sea.burst", "Hit+0.95", "start", 0.4, 1.2, 0.4, 0.15),
             L("elem.sea.tail", "Hit+1.0", "start", 0.45, 1.0, 2.2, 1.2),
             L("elem.sea.tail", "Hit+2.6", "start", 0.25, 0.9, 1.8, 1.2)],
    "hit": [hit("elem.sea.burst", 0.8, 1.0, 0.2), hit("gs.cleave", 0.4, 0.9, 0.2)],
}

# each recipe's level, measured on the offline mix (tools/sound_ear.py render: every option, every take, every
# element): its loudest case lands at 0.90 for the skills and 0.95 for the signature
FIT = {
    "cleave": 0.549,
    "cleave.t3": 0.471,
    "cleave.t4": 0.484,
    "ground_rend": 0.638,
    "ground_rend.t3": 0.616,
    "ground_rend.t4": 0.638,
    "breaker_tide": 0.704,
}
fit(RECIPES, FIT)
