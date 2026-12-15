"""Saber (rusty_dao, driftwood_machete, nine_ring_saber, coral_cutlass): a broad, heavier blade
(docs/blades/saber.md). Wide whooshing cuts, a whoosh that climbs with the Rising Arc, a short thick ring of steel,
the edge scraped along the ground, grit and stones thrown up and pattering back. The Nine-Ring Saber's rings and the
Coral Cutlass's sea water are those blades' elements (arts/blades.py).
"""
from arts.blade_kit import JUNK, by, fit, hit, tiers
from kit import L

GROUP = "Saber"
ITEM = "blade_saber"
IDENTITY = "sb_blade"
LEVEL = {"gain": 1.3, "near": 16}
BLADE_ELEMENTS = {"nine_ring_saber": "rings", "coral_cutlass": "sea"}

POOLS = {
    "sb_blade": ["sword swing", "sword whoosh", "sword slash", "machete", "heavy whoosh", "big swish", "whoosh",
                 "swish", "rising whoosh", "sword hit", "flesh slash", "axe", "metal shing", "sword scrape",
                 "metal scrape", "sword", "slash", "blade", "sword impact", "cleaver", "metal clang",
                 "metal rings", "sword clash", "sword ring"],
    "sb_ground": ["rock debris", "gravel", "dirt impact", "rock crumble", "rubble", "debris", "pebble", "grit",
                  "rocks dirt", "dirt", "stones", "gravel scrape"],
}
SOURCE = {"sb_blade": ["sword", "machete", "blade", "swish", "whoosh", "swoosh", "slash", "shing", "axe", "saber",
                       "cleaver", "zing", "clang", "ringing"],
          "sb_ground": ["rock", "stone", "gravel", "dirt", "debris", "pebble", "rubble", "grit"]}
DENY = {"sb_blade": JUNK + ["anvil", "blacksmith", "scissor", "scissors", "butterfly", "burlap", "robot", "gasoline",
                            "whittle", "circular", "cutter", "duel", "drop", "drops", "dropping", "broken", "wipe",
                            "water", "splash", "fire", "wind", "web", "vocal", "thin", "high", "knife", "cord",
                            "buggy", "whip", "kicks", "electric", "reverse", "reversed", "backwards", "suction",
                            "light", "radio", "kerosene", "plasma", "eye", "ship", "glow", "car", "suck", "sucks",
                            "tube", "solar", "spirit", "organic", "rip", "wrap", "towel", "wood", "concrete",
                            "rope", "impacts", "bys", "by", "sweeteners", "sweep", "screeching", "rake", "dowel",
                            "bamboo", "aluminum", "cloth", "pipe", "pipes", "triangle", "crown", "hubcap",
                            "headgear", "manacles", "rod", "clanking", "box", "bumps"],
        "sb_ground": JUNK + ["water", "fire", "glass", "metal", "wood", "ice", "splash", "mud", "rain", "raining",
                             "shovel", "dig", "digging", "tumble", "ravine", "avalanche", "slide", "footsteps",
                             "walk", "walking", "run", "running", "wheel", "wheels", "cart", "tires", "ricochets",
                             "ricochet", "boulder", "big", "huge", "giant", "bag", "pour", "pouring"]}
NOT = {"sb_blade": ["water", "fire", "ice"], "sb_ground": ["water", "fire", "ice", "metal"]}
# (a sharp clang, clack or knock is a hard transient, which CLAP also hears as a gunshot; the titles rule that out)
DROP_NEG = {"sb_blade": ["a gunshot"]}
GENERIC = {"sb_blade": "the sound of a heavy sword swinging with a wide whoosh and cutting"}

SLOTS = {
    "sb.whoosh": ("whoosh", "sb_blade", "a broad heavy sword sweeping through the air with a wide whoosh",
                  {"noise": 0.2, "events": 2, "len": (0.2, 1.6), "first": True}),
    "sb.rise": ("whoosh", "sb_blade", "a whoosh rising in pitch as a blade swings upward",
                {"noise": 0.25, "events": 2, "len": (0.2, 1.6)}),
    "sb.shing": ("tail", "sb_blade", "a metallic shing of a sword blade ringing",
                 {"noise": 0.3, "events": 4, "len": (0.12, 2.5), "need": ["shing", "zing", "clang", "sword draw", "sword impact", "ringing"], "not": []}),
    "sb.scrape": ("cast", "sb_blade", "a steel blade scraping along the ground",
                  {"noise": 0.4, "events": 8, "len": (0.2, 3.0), "need": ["scrape", "shing"]}),
    "sb.bite": ("impact", "sb_blade", "a heavy blade slashing and chopping into flesh",
                {"noise": 0.25, "events": 3, "len": (0.08, 1.2), "need": ["flesh", "slash", "sword hit", "sword impact", "axe", "cleaver"], "not": []}),
    "sb.grit": ("impact", "sb_ground", "a crunch of grit and small stones kicked up and scattering",
                {"noise": 0.3, "events": 8, "len": (0.1, 2.0)}),
}


# ------------------------------------------------------------------ the recipes (2026-11-10)
# Locked to src/client/Blades/Saber.luau and docs/blades/saber.md (the sound beats of each move). The Uncommon
# take (`.t2`) is the Nine-Ring Saber's: its rings are its element, so any other Uncommon saber plays the plain cut.
RECIPES = {}


def _hits(t):
    """The contact: a heavy blade biting through; Rare and up the element's contact; Legendary an echo cut."""
    hits = [hit("sb.bite", 1.0, 1.0, 0.8)]
    if t >= 3:
        hits.append(hit("elem.burst", 0.45, 1.1, 0.5, 0.1))
    if t >= 4:
        hits.append(hit("sb.bite", 0.5, 0.9, 0.5, 0.07))
    return hits


def _crescent(t):
    """Z: a foot scuffs grit; the dash and the cut together, one wide whoosh peaking on Hit (0.30); the cut lets go
    on DashEnd (0.55) with a short bright shing and a thump of grit, which patters down. Uncommon: the nine rings
    chatter in the wind-up, sing along the dash, are thrown off on DashEnd and land. Rare: the element gathers, is
    torn through the air on Hit, crashes ahead on DashEnd and rains down for 2 s. Legendary: a short riser, a huge
    whoosh doubled by two echoes, the shing over the one deep boom, the cut opening again along the path in five
    quick rising slices (0.70 to 0.88), stones and the element's tail to about 3.3."""
    cast = [L("sb.grit", 0.02, "start", 0.25, 1.2, 0.22, 0.06),
            L("sb.whoosh", "Hit", "peak", by(t, 0.85, 0.85, 0.9, 0.95), by(t, 1.0, 1.0, 0.95, 0.88)),
            L("sb.shing", "DashEnd", "start", by(t, 0.55, 0.55, 0.5, 0.6), 1.0, by(t, 0.5, 0.6, 0.6, 0.9),
              by(t, 0.2, 0.2, 0.25, 0.4)),
            L("sb.grit", "DashEnd+0.03", "start", 0.35, 0.9, by(t, 0.6, 0.6, 0.5, 0.4), 0.3)]
    if t == 2:
        cast += [L("elem.charge", 0.02, "start", 0.35, 1.0, 0.28, 0.05),
                 L("elem.burst", "Hit", "start", 0.35, 1.0, 0.3, 0.1),
                 L("elem.burst", "DashEnd", "start", 0.45, 1.1, 0.5, 0.2),
                 L("elem.tail", "DashEnd+0.2", "start", 0.35, 1.0, 0.8, 0.3)]
    if t >= 3:
        cast += [L("elem.charge", 0.02, "start", by(t, 0, 0, 0.45, 0.4), 1.0, 0.28, 0.05),
                 L("elem.burst", "Hit", "start", 0.5, 1.1, 0.4, 0.15),
                 L("elem.burst", "DashEnd", "start", by(t, 0, 0, 0.7, 0.6), 0.9, 0.9, 0.4)]
    if t == 3:
        cast.append(L("elem.tail", "DashEnd+0.15", "start", 0.4, 1.0, 2.0, 1.0))
    if t >= 4:
        cast += [L("bl.riser", "Hit", "end", 0.5),
                 L("sb.whoosh", "Hit+0.05", "peak", 0.4, 1.0, 0.15, 0.05),
                 L("sb.whoosh", "Hit+0.1", "peak", 0.3, 1.1, 0.15, 0.05),
                 L("boom.heavy", "DashEnd", "start", 0.45)]
        for i in range(5):
            cast.append(L("sb.rise" if i % 2 == 0 else "sb.whoosh", f"DashEnd+{0.15 + 0.045 * i:.3f}", "start", 0.35,
                          round(1.2 + 0.07 * i, 2), 0.08, 0.03))
        cast += [L("sb.grit", "DashEnd+0.15", "start", 0.4, 1.0, 0.4, 0.15),
                 L("sb.grit", "DashEnd+0.4", "start", 0.35, 0.85, 1.0, 0.5),
                 L("elem.tail", "DashEnd+0.4", "start", 0.35, 1.0, 2.3, 1.2)]
    return {"cast": cast, "hit": _hits(t)}


def _rising(t):
    """X: the blade is drawn low (a short scrape of steel near the ground); a whoosh that climbs with the cut,
    peaking on Hit (0.233), and the ground torn (a crunch of grit); the blade's short ring up and away; stones
    landing. Uncommon: the rings chatter, are thrown up in a bright jingle and land. Rare: the element gathers,
    surges up with the cut, sprays off the top, and comes back down (0.85) into rain. Legendary: a short riser, a
    huge rising whoosh over the one deep boom with the ground cracking open, two echo whooshes, the shockwave's air
    thump, rocks crashing back and the element's tail to about 3."""
    cast = [L("sb.scrape", 0.02, "start", 0.4, 1.0, 0.2, 0.04),
            L("sb.rise", "Hit", "peak", by(t, 0.85, 0.85, 0.9, 0.95), by(t, 1.0, 1.0, 0.95, 0.88)),
            L("sb.grit", "Hit+0.03", "start", by(t, 0.5, 0.5, 0.45, 0.55), by(t, 1.0, 1.0, 1.0, 0.85),
              by(t, 0.5, 0.5, 0.5, 0.6), 0.2),
            L("sb.shing", "Hit+0.12", "start", 0.4, 1.1, 0.5, 0.2)]
    if t < 4:
        cast.append(L("sb.grit", "Hit+0.52", "start", 0.25, 1.25, 0.5, 0.3))
    if t == 2:
        cast += [L("elem.charge", 0.02, "start", 0.3, 1.0, 0.2, 0.04),
                 L("elem.burst", "Hit+0.12", "start", 0.45, 1.15, 0.5, 0.2),
                 L("elem.tail", "Hit+0.67", "start", 0.35, 1.0, 0.7, 0.3)]
    if t >= 3:
        cast += [L("elem.charge", 0.02, "start", by(t, 0, 0, 0.45, 0.35), 1.0, 0.21, 0.04),
                 L("elem.burst", "Hit", "start", by(t, 0, 0, 0.6, 0.5), 1.0, 0.6, 0.25)]
    if t == 3:
        cast += [L("elem.burst", "Hit+0.07", "start", 0.35, 1.25, 0.3, 0.1),
                 L("elem.burst", "Hit+0.62", "start", 0.5, 0.85, 0.8, 0.3),
                 L("elem.tail", "Hit+0.75", "start", 0.35, 1.0, 1.8, 1.0)]
    if t >= 4:
        cast += [L("bl.riser", "Hit", "end", 0.5),
                 L("boom.heavy", "Hit", "start", 0.45),
                 L("sb.rise", "Hit+0.05", "peak", 0.4, 1.05, 0.3, 0.1),
                 L("sb.rise", "Hit+0.1", "peak", 0.3, 1.15, 0.3, 0.1),
                 L("sb.whoosh", "Hit+0.17", "peak", 0.35, 0.7, 0.3, 0.1),
                 L("sb.grit", "Hit+0.77", "start", 0.4, 0.8, 1.0, 0.5),
                 L("elem.tail", "Hit+0.8", "start", 0.35, 1.0, 2.2, 1.2)]
    return {"cast": cast, "hit": _hits(t)}


tiers(RECIPES, "crescent_cut", "Crescent Cut (Z)", _crescent, (1, 2, 3, 4))
tiers(RECIPES, "rising_arc", "Rising Arc (X)", _rising, (1, 2, 3, 4))

# each recipe's level, measured on the offline mix (tools/sound_ear.py render: every option, every take, every
# element): its loudest case lands at 0.90
FIT = {
    "crescent_cut": 0.796,
    "crescent_cut.t2": 0.796,
    "crescent_cut.t3": 0.703,
    "crescent_cut.t4": 0.667,
    "rising_arc": 0.818,
    "rising_arc.t2": 0.818,
    "rising_arc.t3": 0.703,
    "rising_arc.t4": 0.682,
}
fit(RECIPES, FIT)
