"""Polearm (bamboo_spear, glaive, lighthouse_halberd, storm_pike): the reach (docs/blades/polearm.md). The long low
whoosh of a pole, its end planted in the ground, the heavy slam of the vault coming down, the head's small bright
ring, a pole-blade chopping in, stones cracking and clattering. The Lighthouse Halberd's lantern fire and the Storm
Pike's arcs are those blades' elements (arts/blades.py).
"""
from arts.blade_kit import JUNK, by, fit, hit, tiers
from kit import L

GROUP = "Polearm"
ITEM = "blade_polearm"
IDENTITY = "pl_pole"
LEVEL = {"gain": 1.3, "near": 16}
BLADE_ELEMENTS = {"lighthouse_halberd": "lantern", "storm_pike": "storm"}

POOLS = {
    "pl_pole": ["pole", "bamboo", "stick swish", "dowel", "rake whoosh", "metal tube swish", "big swish",
                "golf swing", "bat swing", "wood pound", "pole plant", "slowed whip", "dowel swish", "staff swing",
                "stick whoosh", "long whoosh", "pole drop", "wood pole"],
    "pl_metal": ["axe", "metal rings", "metal hits", "sword hit", "metal clang", "axe impact", "sword impact",
                 "flesh slash", "metal shing", "blade", "halberd", "metal ring"],
    "pl_ground": ["rock debris", "gravel", "dirt impact", "rock crumble", "rubble", "debris", "pebble",
                  "rocks dirt", "rock crack", "rock impact", "ground impact", "stones"],
}
SOURCE = {"pl_pole": ["pole", "dowel", "bamboo", "rake", "tube", "stick", "spear", "slowed whip"],
          "pl_metal": ["axe", "metal", "sword", "blade", "shing", "clang", "slash"],
          "pl_ground": ["rock", "stone", "gravel", "dirt", "debris", "pebble", "rubble", "ground"]}
DENY = {"pl_pole": JUNK + ["hut", "sign", "flag", "flagpole", "tent", "vehicle", "bumper", "suv", "grab", "grabs",
                           "wrench", "water", "fire", "ski", "skiing", "vault", "fishing", "thin", "leg", "kicks",
                           "creak", "rattle", "stripper", "light", "lamp", "street", "telephone", "utility",
                           "climb", "slide", "fireman"],
        "pl_metal": JUNK + ["anvil", "blacksmith", "scissor", "scissors", "robot", "water", "fire", "wood",
                            "concrete", "railroad", "hammer", "crowbar", "manacles", "drop", "drops", "dropping",
                            "box", "table", "vehicle", "tank", "duel", "broken", "body", "handle", "stove",
                            "crown", "headgear", "screens", "bumps", "latches", "latch", "locker", "cabinet",
                            "drawer", "gate", "fence", "ladder", "shelf", "shelves", "cart", "barrel", "can"],
        "pl_ground": JUNK + ["water", "fire", "glass", "metal", "wood", "ice", "splash", "mud", "rain", "raining",
                             "shovel", "dig", "digging", "avalanche", "footsteps", "walk", "walking", "run",
                             "running", "wheel", "wheels", "cart", "tires", "ricochets", "ricochet", "bag", "pour",
                             "pouring", "chiseling", "chisel", "statue"]}
# (pl_pole, the class's identity, without "ice": the vault's stones cracking and clattering are what CLAP's ice
# sounds like; the stones' own pool still must not read as ice)
NOT = {"pl_pole": ["water", "fire"], "pl_metal": ["water", "fire", "ice"],
       "pl_ground": ["water", "fire", "ice", "metal"]}
# (a sharp clang, clack or knock is a hard transient, which CLAP also hears as a gunshot; the titles rule that out)
DROP_NEG = {"pl_metal": ["a gunshot"], "pl_pole": ["a gunshot"]}
GENERIC = {"pl_pole": "the sound of a long pole swinging with a low whoosh and slamming down"}

SLOTS = {
    "pl.whoosh": ("whoosh", "pl_pole", "a long pole swinging through the air with a long low whoosh",
                  {"noise": 0.25, "events": 2, "len": (0.25, 1.8), "first": True}),
    "pl.plant": ("impact", "pl_pole", "the end of a wooden pole planted hard into the ground with a knock",
                 {"noise": 0.2, "events": 2, "len": (0.06, 1.0)}),
    "pl.slam": ("impact", "pl_ground", "something heavy slamming down hard into the ground with a deep thud",
                {"noise": 0.25, "events": 3, "len": (0.1, 1.6), "need": ["impact", "ground", "hit", "slam", "drop"]}),
    "pl.ring": ("tail", "pl_metal", "a small bright metallic ring of a steel blade",
                {"noise": 0.2, "events": 3, "len": (0.2, 2.5)}),
    # (dry steel hits, not the wet flesh slashes: under a plain whoosh those read as water)
    "pl.cut": ("impact", "pl_metal", "a heavy axe blade chopping and slashing into a body",
               {"noise": 0.25, "events": 3, "len": (0.08, 1.2), "need": ["axe", "sword hit", "sword impact"], "not": []}),
    "pl.rocks": ("impact", "pl_ground", "the ground cracking and stones clattering down",
                 {"noise": 0.3, "events": 10, "len": (0.15, 2.5)}),
}


# ------------------------------------------------------------------ the recipes (2026-11-10)
# Locked to src/client/Blades/Polearm.luau and docs/blades/polearm.md (the sound beats of each move). The plain
# take is the Bamboo Spear's and the Glaive's: wood and air, no ring. The head's gleam (a small bright ring) and the
# element come in at Rare (the Lighthouse Halberd's lantern fire, the Storm Pike's arcs).
RECIPES = {}


def _hits(t):
    hits = [hit("pl.cut", 0.85, 1.0, 0.8)]
    if t >= 3:
        hits.append(hit("elem.burst", 0.45, 1.1, 0.5, 0.08))
    if t >= 4:
        hits.append(hit("pl.cut", 0.45, 0.88, 0.5, 0.07))
    return hits


def _gather(cast, t, into):
    """Rare and up: the element hums on the head through the wind-up; Legendary: a short riser into the release."""
    if t >= 3:
        cast.append(L("elem.charge", 0.02, "start", by(t, 0, 0, 0.4, 0.35), 1.0, 0.28, 0.05))
    if t >= 4:
        cast.append(L("bl.riser", into, "end", 0.45))


def _sweep(t):
    """Z: the pole is drawn back (a short high whoosh, quiet); the long low whoosh of the sweep peaks on Hit (0.30);
    dust and grit along the arc. Rare: the element bursts on the release and at the arc's two ends (0.35, 0.40),
    the pushed air follows low, a gleam winks on the head (0.46), the element lingers to about 2.2. Legendary: the
    one deep boom, two echo arcs a step higher each (0.38, 0.46), rocks, the element to about 2.8."""
    cast = [L("pl.whoosh", 0.02, "start", 0.22, 1.35, 0.2, 0.06),
            L("pl.whoosh", "Hit", "peak", 1.0, by(t, 1.0, 1.0, 0.95, 0.88)),
            L("pl.rocks", "Hit+0.03", "start", by(t, 0.25, 0.25, 0.3, 0.4), by(t, 1.2, 1.2, 1.1, 0.95),
              by(t, 0.35, 0.35, 0.45, 0.7), 0.2)]
    _gather(cast, t, "Hit")
    if t >= 3:
        cast += [L("elem.burst", "Hit", "start", 0.6, 1.0, 0.6, 0.25),
                 L("elem.burst", "Hit+0.05", "start", 0.4, 1.15, 0.3, 0.1),
                 L("elem.burst", "Hit+0.1", "start", 0.4, 1.25, 0.3, 0.1),
                 L("pl.ring", "Hit+0.16", "start", 0.35, 1.2, 0.4, 0.15),
                 L("elem.tail", "Hit+0.2", "start", 0.35, 1.0, by(t, 0, 0, 1.7, 2.3), 1.0)]
    if t == 3:
        cast.append(L("pl.whoosh", "Hit+0.05", "peak", 0.35, 0.75, 0.4, 0.15))
    if t >= 4:
        cast += [L("boom.heavy", "Hit", "start", 0.45),
                 L("pl.whoosh", "Hit+0.08", "peak", 0.4, 1.15, 0.25, 0.08),
                 L("pl.whoosh", "Hit+0.16", "peak", 0.35, 1.3, 0.25, 0.08)]
    return {"cast": cast, "hit": _hits(t)}


def _vault(t):
    """X: the pole's end bites the ground (0.135, a wooden knock); the take-off on DashStart (0.30), a push of air
    and grit; the pole comes over with a whoosh that peaks on Land (0.62; 0.60 on the dramatic take), where it slams
    the ground; stones crack and clatter on ahead. Rare: the element bursts on the slam, a gleam winks on the head,
    the element lingers. Legendary: the one deep boom, two echo impacts either side (+0.07, +0.14), the ground
    letting go in a second wider blast (+0.20), rocks and the element to about 3.3."""
    cast = [L("pl.plant", 0.135, "start", 0.6, 1.0, 0.3, 0.1),
            L("pl.whoosh", "DashStart", "start", 0.4, 1.2, 0.25, 0.08),
            L("pl.rocks", "DashStart", "start", 0.25, 1.3, 0.25, 0.1),
            L("pl.whoosh", "Land", "peak", by(t, 0.9, 0.9, 0.9, 0.95), by(t, 1.0, 1.0, 0.95, 0.88)),
            L("pl.slam", "Land", "start", 1.0, by(t, 1.0, 1.0, 0.95, 0.9), 0.9, 0.3),
            L("pl.rocks", "Land+0.05", "start", by(t, 0.3, 0.3, 0.4, 0.4), 1.0, by(t, 0.5, 0.5, 0.8, 1.0), 0.3)]
    _gather(cast, t, "DashStart")
    if t >= 3:
        cast += [L("elem.burst", "Land", "start", 0.6, 1.0, 0.7, 0.3),
                 L("pl.ring", "Land+0.12", "start", 0.3, 1.2, 0.4, 0.15),
                 L("elem.tail", "Land+0.3", "start", 0.35, 1.0, by(t, 0, 0, 2.0, 2.6), 1.0)]
    if t >= 4:
        cast += [L("boom.heavy", "Land", "start", 0.5),
                 L("pl.slam", "Land+0.07", "start", 0.4, 1.2, 0.25, 0.08),
                 L("pl.slam", "Land+0.14", "start", 0.4, 1.3, 0.25, 0.08),
                 L("pl.rocks", "Land+0.2", "start", 0.4, 0.8, 1.0, 0.5),
                 L("elem.burst", "Land+0.2", "start", 0.5, 0.9, 0.8, 0.3)]
    return {"cast": cast, "hit": _hits(t)}


tiers(RECIPES, "sweeping_arc", "Sweeping Arc (Z)", _sweep)
tiers(RECIPES, "vault_strike", "Vault Strike (X)", _vault)

# each recipe's level, measured on the offline mix (tools/sound_ear.py render: every option, every take, every
# element): its loudest case lands at 0.90
FIT = {
    "sweeping_arc": 0.783,
    "sweeping_arc.t3": 0.672,
    "sweeping_arc.t4": 0.588,
    "vault_strike": 0.796,
    "vault_strike.t3": 0.698,
    "vault_strike.t4": 0.677,
}
fit(RECIPES, FIT)
