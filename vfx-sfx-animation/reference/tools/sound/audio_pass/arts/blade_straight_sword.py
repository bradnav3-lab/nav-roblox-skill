"""Straight sword (iron_jian, coral_rapier, frostfang, moonsteel_blade): thin, fast, clean steel
(docs/blades/straight_sword.md section 3). A needle's hiss rather than a saber's whoosh, a bright ring rather than a
clang, and silence used on purpose: the line shows a beat after the blade, so the shing lands late, on the line.

The Iron Jian's approved slots (jian.swing, jian.ring, jian.stab, parry.stance, parry.ring; slots.py) are layers
here where they fit; its regular hits (iron_jian.m1.*) are untouched. The class's own takes: the needle hiss of the
lunge, the small ticks of the rings punched, the late shing, the long draw of the Moonrise Draw and its sheathing.
"""
from arts.blade_kit import JUNK, by, fit, hit, tiers
from kit import L, recipe

GROUP = "Straight Sword"
ITEM = "blade_straight_sword"
IDENTITY = "ss_steel"
LEVEL = {"gain": 1.3, "near": 16}
BLADE_ELEMENTS = {"frostfang": "frost", "moonsteel_blade": "moon"}

POOLS = {
    "ss_steel": ["sword", "sword swing", "sword slash", "sword ring", "blade", "metal shing", "knife", "sword stab",
                 "sword draw", "sword unsheathe", "sword whoosh", "knife swish", "rod swish", "swish", "sword swish",
                 "sword scabbard", "shing", "fencing", "rapier", "foil"],
}
SOURCE = {"ss_steel": ["sword", "blade", "knife", "shing", "swish", "saber", "rapier", "foil", "scabbard", "sheath",
                       "fencing", "epee"]}
DENY = {"ss_steel": JUNK + ["flesh", "body", "anvil", "blacksmith", "scissor", "scissors", "butterfly", "burlap",
                            "cloth", "rope", "foliage", "cactus", "robot", "gasoline", "whittle", "wood", "wooden",
                            "dowel", "bamboo", "rake", "cord", "whip", "buggy", "tube", "aluminum", "circular",
                            "grind", "cutter", "duel", "drop", "drops", "dropping", "dirt", "broken", "wipe",
                            "trousers", "chop", "chops", "slicing", "stabbing", "water", "splash", "throw",
                            "punches", "kicks", "thick", "fat", "big", "heavy", "machete", "axe", "shears",
                            "blueprint", "grab", "bat", "stick", "sticks"]}
NOT = {"ss_steel": ["water", "fire", "earth", "punch"]}
# (a sharp clang, clack or knock is a hard transient, which CLAP also hears as a gunshot; the titles rule that out)
DROP_NEG = {"ss_steel": ["a gunshot"]}
GENERIC = {"ss_steel": "the sound of a thin steel sword cutting the air and ringing"}

SLOTS = {
    "ss.hiss": ("whoosh", "ss_steel", "a thin sharp sword thrust hissing fast through the air",
                {"noise": 0.2, "events": 2, "len": (0.12, 1.2), "first": True, "need": ["swish", "sword", "foil"]}),
    "ss.tick": ("whoosh", "ss_steel", "a very short quick high swish, a flick of a thin blade",
                {"noise": 0.2, "events": 2, "len": (0.08, 0.5)}),
    "ss.shing": ("tail", "ss_steel", "a sword blade ringing out with one clean bright metallic shing",
                 {"noise": 0.2, "events": 3, "len": (0.25, 3.0), "share": True, "need": ["shing", "blade", "sword"]}),
    "ss.draw": ("tail", "ss_steel", "a sword blade ringing out with a long metallic ring that slowly decays",
                {"noise": 0.25, "events": 4, "len": (0.5, 12.5), "need": ["ring decay", "sword draw", "unsheath"]}),
    "ss.sheathe": ("impact", "ss_steel", "a sword sliding back into its scabbard and clicking home",
                   {"noise": 0.25, "events": 4, "len": (0.15, 2.0),
                    "need": ["scabbard", "sword in"]}),
}


# ------------------------------------------------------------------ the recipes (2026-11-10)
# Locked to src/client/Blades/StraightSword.luau and docs/blades/straight_sword.md section 3 (BEATS). Every skill
# hits at 0.30 (the clips' Hit, DashStart and WindowStart); times after it are written from the clip's markers.
RECIPES = {}


def _thrust(t):
    """Z: the point gathers (a quiet steel slide rising; Rare: ice creaking; Legendary: a short riser); the lunge is
    a needle's hiss peaking on DashStart; each ring the point punches is a quick flick, a step higher; the point
    arrives on DashEnd (0.55) with a low flick; the line shows at 0.62 with the class's late shing, longer by tier;
    Legendary: two echo thrusts (0.69, 0.76). Rare: the ice grows along the line at 0.82 and shatters at 1.70,
    shards pattering down. Legendary: the delayed burst at 0.98, the blade's element blooming over the one deep
    boom, then its light hanging to about 3.5."""
    cast = [L("parry.stance", 0.0, "start", 0.35, 1.25, 0.28, 0.05),
            L("ss.hiss", "DashStart", "peak", by(t, 0.8, 0.8, 0.85, 0.9), by(t, 1.0, 1.0, 0.95, 0.9))]
    pops = by(t, (0.42,), (0.39, 0.47), (0.37, 0.43, 0.50), (0.35, 0.40, 0.45, 0.50))
    for i, at in enumerate(pops):
        cast.append(L("ss.tick", round(at, 3), "start", 0.3, 1.0 + 0.1 * i, by(t, 0.1, 0.1, 0.08, 0.06), 0.02))
    cast += [L("ss.hiss", "DashEnd", "start", 0.45, 1.3, 0.14, 0.05),
             L("ss.shing", "DashEnd+0.07", "start", by(t, 0.55, 0.55, 0.6, 0.65), by(t, 1.0, 1.0, 0.97, 0.92),
               by(t, 0.4, 0.55, 0.8, 1.1), by(t, 0.15, 0.2, 0.3, 0.4))]
    hits = [hit("jian.stab", 1.0, 1.0, 0.8), hit("ss.shing", 0.35, 1.3, 0.3, 0.04)]
    if t == 3:
        cast += [L("elem.charge", 0.02, "start", 0.35, 1.0, 0.28, 0.05),
                 L("elem.charge", "DashEnd+0.27", "start", 0.5, 1.2, 0.25, 0.08),
                 L("elem.burst", "DashEnd+1.15", "start", 0.6, 1.0, 0.7, 0.3),
                 L("elem.tail", "DashEnd+1.25", "start", 0.35, 1.0, 0.8, 0.4)]
        hits.append(hit("elem.burst", 0.45, 1.15, 0.5, 0.12))
    if t >= 4:
        cast += [L("bl.riser", "DashStart", "end", 0.5),
                 L("elem.charge", 0.02, "start", 0.3, 1.0, 0.28, 0.05),
                 L("ss.tick", "DashEnd+0.14", "start", 0.4, 1.2, 0.12, 0.04),
                 L("ss.tick", "DashEnd+0.21", "start", 0.4, 1.35, 0.12, 0.04),
                 L("elem.burst", "DashEnd+0.43", "start", 0.65, 1.0, 1.2, 0.5),
                 L("boom.heavy", "DashEnd+0.43", "start", 0.4),
                 L("elem.tail", "DashEnd+0.55", "start", 0.3, 1.0, 2.4, 1.2)]
        hits += [hit("ss.shing", 0.3, 1.15, 0.3, 0.13), hit("elem.burst", 0.4, 1.15, 0.5, 0.12)]
    return {"cast": cast, "hit": hits}


def _parry(t):
    """X: the blade comes to guard (the approved slide, short); the window opens on WindowStart with the ting, one
    small clear high ring (jian.ring, short); Rare and up a faint bed of the element through the window, which lets
    go when it closes on nothing (WindowEnd). The catch (`parry`, from the server's counter): the approved
    steel-on-steel clang with the blow whipping away, the counter cut's late shing at +0.10 (lower and fuller than
    the thrust's), Legendary's three echo cuts rising, then the element off the body (Rare +0.30; Legendary +0.52
    over the one deep boom)."""
    cast = [L("parry.stance", 0.02, "start", 0.6, 1.0, 0.28, 0.05),
            L("jian.ring", "WindowStart", "start", 0.4, 1.3, 0.35, 0.15)]
    catch = [hit("parry.ring", 1.0, 1.0, by(t, 0.9, 0.9, 1.2, 1.4)),
             hit("ss.hiss", 0.4, 1.3, 0.2),
             hit("ss.shing", 0.6, 0.85, by(t, 0.5, 0.6, 0.8, 1.1), 0.10)]
    if t >= 3:
        cast += [L("elem.charge", "WindowStart", "start", 0.3, 1.0, 0.4, 0.1),
                 L("elem.burst", "WindowEnd", "start", 0.35, 1.2, 0.4, 0.15)]
    if t == 3:
        catch.append(hit("elem.burst", 0.6, 1.0, 0.8, 0.30))
    if t >= 4:
        cast.append(L("bl.riser", "WindowStart", "end", 0.35))
        catch += [hit("ss.tick", 0.35, 1.1, 0.1, 0.16), hit("ss.tick", 0.35, 1.2, 0.1, 0.22),
                  hit("ss.tick", 0.35, 1.3, 0.1, 0.28),
                  hit("elem.burst", 0.65, 1.0, 1.2, 0.52), hit("boom.heavy", 0.4, 1.0, None, 0.52)]
    return {"cast": cast, "parry": catch, "hit": [hit("jian.hit", 0.8, 0.9, 0.6)]}


tiers(RECIPES, "piercing_thrust", "Piercing Thrust (Z)", _thrust)
tiers(RECIPES, "flowing_parry", "Flowing Parry (X)", _parry)

# C, the Moonsteel Blade's signature, an Art skill at full strength. The riser: light falls into the hilt (the
# shimmer rising over a low steel slide, a riser ending on the draw), the thumb clicking the guard on Set (0.167).
# The draw on Hit (0.30): one huge clean shing with a long ringing tail (1.5 s) over a fast air transient. The held
# beat to 0.60: nothing but the ring decaying. The three bursts down the line (0.60, 0.74, 0.88): a late shing and a
# bright chime each, a step lower and bigger each time, the third over the one deep boom. From 1.15 the moonlight
# hangs (chimes fading to about 4.2) and the blade is sheathed on HoldEnd.
RECIPES["moonrise_draw"] = recipe(
    "Moonrise Draw (C, signature)",
    cast=[L("bl.riser", "Hit", "end", 0.6),
          L("elem.charge", 0.0, "start", 0.4, 1.0, 0.3, 0.04),
          L("parry.stance", 0.0, "start", 0.35, 0.8, 0.28, 0.04),
          L("ss.tick", "Set", "start", 0.3, 0.8, 0.1, 0.03),
          L("ss.draw", "Hit", "start", 1.0, 1.0, 1.5, 0.6),
          L("ss.hiss", "Hit", "peak", 0.7, 0.85),
          L("ss.shing", "Hit+0.30", "start", 0.5, 1.15, 0.3, 0.1),
          L("elem.burst", "Hit+0.30", "start", 0.5, 1.1, 0.3, 0.1),
          L("ss.shing", "Hit+0.44", "start", 0.55, 1.0, 0.3, 0.1),
          L("elem.burst", "Hit+0.44", "start", 0.55, 1.0, 0.3, 0.1),
          L("ss.shing", "Hit+0.58", "start", 0.65, 0.88, 0.9, 0.4),
          L("elem.burst", "Hit+0.58", "start", 0.7, 0.9, 1.2, 0.5),
          L("boom.heavy", "Hit+0.58", "start", 0.5),
          L("elem.tail", "Hit+0.85", "start", 0.35, 1.0, 3.0, 1.5),
          L("ss.sheathe", "HoldEnd", "start", 0.4, 1.0, 0.8, 0.2)],
    hit=[hit("jian.hit", 0.7, 0.9, 0.5), hit("ss.shing", 0.3, 1.2, 0.2, 0.04)])

# each recipe's level, measured on the offline mix (tools/sound_ear.py render: every option, every take, every
# element): its loudest case lands at 0.90 for the skills and 0.95 for the signature
FIT = {
    "piercing_thrust": 0.947,
    "piercing_thrust.t3": 0.938,
    "piercing_thrust.t4": 0.891,
    "flowing_parry": 0.714,
    "flowing_parry.t3": 0.714,
    "flowing_parry.t4": 0.714,
    "moonrise_draw": 0.688,
}
fit(RECIPES, FIT)
