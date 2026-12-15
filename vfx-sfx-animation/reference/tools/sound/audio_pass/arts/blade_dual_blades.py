"""Dual blades (twin_daggers): two short knives (docs/blades/dual_blades.md). Fast light flurries: very short thin
swishes a fraction apart, small bright ticks and nicks, the two blades scraped across each other, a quick slice on
the body, the rush of the dash. Nothing heavy, nothing long.
"""
from arts.blade_kit import JUNK, by, fit, hit, tiers
from kit import L

GROUP = "Dual Blades"
ITEM = "blade_dual_blades"
IDENTITY = "db_knife"
LEVEL = {"gain": 1.3, "near": 16}
BLADE_ELEMENTS = {}

POOLS = {
    "db_knife": ["knife swish", "knife", "knife blade", "dagger", "butterfly knife", "knife scrape",
                 "blade on blade", "knife slicing", "swish thin", "stick swish", "cord swish", "knife stab",
                 "knife shing", "swishes thin", "knife draw", "blade scrape", "knife slash", "thin swish"],
    "db_rush": ["cloth whoosh", "cloth whooshes", "cloth flap", "cape", "fast whoosh", "whoosh by"],
}
SOURCE = {"db_knife": ["knife", "knives", "blade", "swish", "shing", "dagger", "flesh slash"],
          "db_rush": ["cloth", "cape"]}
DENY = {"db_knife": JUNK + ["anvil", "blacksmith", "scissor", "scissors", "burlap", "robot", "gasoline", "whittle",
                            "circular", "cutter", "duel", "drop", "drops", "dropping", "broken", "wipe", "water",
                            "splash", "fire", "wind", "web", "thick", "fat", "big", "heavy", "sword", "swords",
                            "machete", "axe", "bat", "dowel", "bamboo", "rake", "tube", "aluminum", "brass",
                            "whip", "buggy", "rope", "foliage", "cactus", "vegetable",
                            "vegetables", "carrot", "cutting", "grab", "sharpening", "sharpen", "guitar", "wood",
                            "throw", "shears", "rod", "bar", "concrete", "trousers", "slowed"],
        "db_rush": JUNK + ["water", "fire", "flag", "parachute", "sail", "tent", "rips", "rip", "tears", "tear",
                           "constant", "slow", "bag", "sheet", "sheets", "towel", "wind"]}
NOT = {"db_knife": ["water", "fire", "earth", "punch"], "db_rush": ["water", "fire", "metal", "ice"]}
# (a sharp clang, clack or knock is a hard transient, which CLAP also hears as a gunshot; the titles rule that out)
DROP_NEG = {"db_knife": ["a gunshot"]}
GENERIC = {"db_knife": "the sound of small knives swishing fast and slicing"}

SLOTS = {
    "db.swish": ("whoosh", "db_knife", "a very short fast thin swish of a small knife",
                 {"noise": 0.2, "events": 2, "len": (0.08, 0.6), "first": True, "need": ["swish"]}),
    "db.tick": ("impact", "db_knife", "a small bright metallic tick of a knife blade nicking something",
                {"noise": 0.2, "events": 2, "len": (0.05, 0.6)}),
    "db.scrape": ("impact", "db_knife", "two knife blades scraping quickly across each other",
                  {"noise": 0.3, "events": 4, "len": (0.1, 1.2), "need": ["scrape", "blade on blade", "draw"]}),
    "db.shing": ("tail", "db_knife", "a small knife blade ringing with a short high shing",
                 {"noise": 0.2, "events": 3, "len": (0.15, 2.0)}),
    "db.slice": ("impact", "db_knife", "a knife slicing quickly into flesh",
                 {"noise": 0.25, "events": 4, "len": (0.06, 0.9), "need": ["flesh", "slic", "stab", "slash"], "not": []}),
    "db.rush": ("whoosh", "db_rush", "a fast rush of cloth and air as someone dashes past",
                {"noise": 0.3, "events": 2, "len": (0.15, 1.4)}),
}


# ------------------------------------------------------------------ the recipes (2026-11-10)
# Locked to src/client/Blades/DualBlades.luau and docs/blades/dual_blades.md (the sound beats of each move). The
# class has one blade (twin_daggers, Common): the Rare and Legendary takes are written for the blades to come and
# take whatever element they carry.
RECIPES = {}


def _cross(cast, t):
    """The wind-up both moves share: the blades crossing, a quick double scrape (shk-shk), quiet; Rare and up the
    element beading on both edges; Legendary a short riser into the first cut."""
    cast += [L("db.scrape", 0.03, "start", 0.35, 1.0, 0.1, 0.03), L("db.scrape", 0.09, "start", 0.35, 1.15, 0.1, 0.03)]
    if t >= 3:
        cast.append(L("elem.charge", 0.03, "start", by(t, 0, 0, 0.4, 0.35), 1.0, 0.26, 0.05))
    if t >= 4:
        cast.append(L("bl.riser", "Hit", "end", 0.5))


def _snap(cast, marker, off, t):
    """The hanging cuts burst: a crisp cluster of small bright nicks at once and one short high ring; Rare and up
    the element bursting from them; Legendary over the one deep boom."""
    at = f"{marker}+{off:.2f}"
    for d, p in ((0.0, 1.2), (0.02, 1.0), (0.04, 1.35)):
        cast.append(L("db.tick", f"{marker}+{off + d:.2f}", "start", 0.4, p, 0.12, 0.04))
    cast.append(L("db.shing", f"{marker}+{off + 0.01:.2f}", "start", 0.4, 1.1, by(t, 0.4, 0.4, 0.5, 0.7), 0.2))
    if t >= 3:
        cast.append(L("elem.burst", at, "start", by(t, 0, 0, 0.6, 0.65), 1.0, 0.8, 0.3))
    if t >= 4:
        cast.append(L("boom.heavy", at, "start", 0.45))


def _whirl(t):
    """Z: three pulses on Hit, Hit2, Hit3 (0.30, 0.50, 0.70), each a tight double whoosh (two thin blades a
    fraction apart) and a flurry of small slicing ticks, each pulse a step higher; then the hanging X marks burst
    (0.80; Rare 0.87, Legendary 0.92 after a held silence). Rare: the element thrown off every pulse and its tail
    to about 3. Legendary: bigger whooshes, the burst over the one deep boom, the tail to about 3.5."""
    cast = []
    _cross(cast, t)
    for i, m in enumerate(("Hit", "Hit2", "Hit3")):
        p = (1.0, 1.08, 1.16)[i] * by(t, 1.0, 1.0, 1.0, 0.92)
        v = by(t, 0.7, 0.7, 0.75, 0.85) + 0.05 * i
        # (cut short: SoundController plays at most four copies of one sound at once, and the third pulse's second
        # tick would take the burst's)
        cast += [L("db.swish", m, "peak", v, p, 0.16, 0.05), L("db.swish", f"{m}+0.04", "peak", v * 0.7, p * 1.12, 0.16, 0.05),
                 L("db.tick", f"{m}+0.07", "start", 0.25, p * 1.1, 0.08, 0.03)]
        if i == 0:
            cast.append(L("db.tick", f"{m}+0.12", "start", 0.25, p * 1.25, 0.08, 0.03))
        if t >= 3:
            cast.append(L("elem.burst", m, "start", 0.35, 1.1 + 0.08 * i, 0.2, 0.08))
    _snap(cast, "Hit3", by(t, 0.10, 0.13, 0.17, 0.22), t)
    if t >= 3:
        cast.append(L("elem.tail", f"Hit3+{by(t, 0, 0, 0.25, 0.35)}", "start", 0.35, 1.0, by(t, 0, 0, 2.0, 2.5), 1.0))
    hits = [hit("db.slice", 0.8, 1.05, 0.4)]
    if t >= 3:
        hits.append(hit("elem.burst", 0.35, 1.2, 0.3, 0.05))
    return {"cast": cast, "hit": hits}


def _dash(t):
    """X: the dash on Hit (0.30), a fast rush of cloth and air with a thin double slice riding it; the blades
    uncross on DashEnd (0.55): two clean bright shings, the second higher, then silence while the X hangs; the X
    bursts (0.71; Rare 0.81, Legendary 0.87). Rare: the element streams off both blades and bursts off both strokes.
    Legendary: a harder rush, two fainter echo shings, the burst over the one deep boom."""
    cast = []
    _cross(cast, t)
    cast += [L("db.rush", "Hit", "peak", by(t, 0.7, 0.7, 0.75, 0.85), by(t, 1.0, 1.0, 1.0, 0.9)),
             L("db.swish", "Hit+0.02", "peak", 0.45, 1.1), L("db.swish", "Hit+0.07", "peak", 0.4, 1.25),
             L("db.shing", "DashEnd", "start", 0.55, 1.0, 0.22, 0.08),
             L("db.shing", "DashEnd+0.05", "start", 0.55, 1.2, 0.22, 0.08)]
    if t >= 3:
        cast += [L("elem.burst", "Hit", "start", 0.35, 1.2, 0.25, 0.1),
                 L("elem.burst", "DashEnd", "start", 0.35, 1.15, 0.2, 0.08)]
    if t >= 4:
        cast += [L("db.shing", "DashEnd+0.1", "start", 0.3, 1.25, 0.1, 0.04)]
    burst = by(t, 0.16, 0.20, 0.26, 0.32)
    _snap(cast, "DashEnd", burst, t)
    if t >= 3:
        cast.append(L("elem.tail", f"DashEnd+{burst + 0.1:.2f}", "start", 0.35, 1.0, by(t, 0, 0, 2.0, 2.5), 1.0))
    hits = [hit("db.slice", 0.8, 1.0, 0.35), hit("db.slice", 0.7, 1.15, 0.35, 0.07)]
    if t >= 3:
        hits.append(hit("elem.burst", 0.4, 1.1, 0.4, by(t, 0, 0, 0.26, 0.33)))
    return {"cast": cast, "hit": hits}


tiers(RECIPES, "whirling_pair", "Whirling Pair (Z)", _whirl)
tiers(RECIPES, "crossing_dash", "Crossing Dash (X)", _dash)

# each recipe's level, measured on the offline mix (tools/sound_ear.py render: every option, every take, every
# element): its loudest case lands at 0.90
FIT = {
    "whirling_pair": 0.909,
    "whirling_pair.t3": 0.882,
    "whirling_pair.t4": 0.756,
    "crossing_dash": 1.0,
    "crossing_dash.t3": 0.978,
    "crossing_dash.t4": 0.776,
}
fit(RECIPES, FIT)
