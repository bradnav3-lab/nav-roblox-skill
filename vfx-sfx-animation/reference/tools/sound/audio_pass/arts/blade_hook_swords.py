"""Hook swords (hook_swords, frost_sickle): the catch (docs/blades/hook_swords.md). A curved blade whipping round,
chain running out and rattling, the hard clack of a hook locking on, steel dragged scraping over the ground, links
scattering, a hooked edge raking across a body. The Frost Sickle's ice is its element (arts/blades.py).
"""
from arts.blade_kit import JUNK, by, fit, hit, tiers
from kit import L

GROUP = "Hook Swords"
ITEM = "blade_hook_swords"
IDENTITY = "hk_metal"
LEVEL = {"gain": 1.3, "near": 16}
BLADE_ELEMENTS = {"frost_sickle": "frost"}

POOLS = {
    "hk_metal": ["chain", "chain rattle", "hook", "metal hook", "metal scrape", "manacles", "metal latch",
                 "metal clank", "heavy chain", "metal chains", "tow chain", "chain movement", "chain drop",
                 "chain hit", "shackles", "metal drag", "chain pull", "metal impacts and scrapes", "chains"],
    "hk_blade": ["sword whoosh", "whip swish", "metal tube swish", "sword scrape", "sword swing", "sword slash",
                 "flesh slash", "sickle", "scythe", "swish", "aluminum swish", "sword whip", "cloth rip"],
}
SOURCE = {"hk_metal": ["chain", "hook", "manacle", "latch", "shackle", "metal scrape", "metal drag", "metal clank",
                       "metal impact"],
          "hk_blade": ["sword", "whip swish", "tube swish", "aluminum swish", "slash", "sickle", "scythe", "swish"]}
DENY = {"hk_metal": JUNK + ["fence", "link", "chainsaw", "bike", "bicycle", "light", "switch", "pull chain",
                            "water", "fire", "wood", "glass", "glassy", "tank", "car", "hood", "asphalt", "rope",
                            "ratchety", "railroad", "hammer", "crowbar", "anvil", "blacksmith", "box", "table",
                            "leg", "mail", "armor", "rafters", "swing", "swingset", "dog", "leash", "anchor",
                            "winch", "hoist", "gate", "lock", "padlock", "nozzle", "gas", "pump", "button",
                            "necklace", "jewelry", "ball", "screeching", "ladder", "aluminum", "ronks", "creaks", "squeal", "squeak"],
        "hk_blade": JUNK + ["anvil", "blacksmith", "scissor", "scissors", "robot", "water", "fire", "wood", "duel",
                            "drop", "drops", "broken", "thick", "fat", "heavy", "big", "buggy", "wrap", "unwrap",
                            "cracks", "crack", "web", "bat", "dowel", "bamboo", "rake", "cord", "brass", "knife",
                            "cactus", "foliage", "rope", "punches", "kicks", "slowed"]}
# (not "ice": CLAP's ice is glass clinking and shattering, which is also what manacles and chain links clinking sound
# like to it; the titles say which they are)
NOT = {"hk_metal": ["water", "fire", "punch"], "hk_blade": ["water", "fire", "ice"]}
# (a sharp clang, clack or knock is a hard transient, which CLAP also hears as a gunshot; the titles rule that out)
DROP_NEG = {"hk_metal": ["a gunshot"], "hk_blade": ["a gunshot"]}
GENERIC = {"hk_metal": "the sound of metal hooks and chains rattling, clanking and scraping"}

SLOTS = {
    "hk.whoosh": ("whoosh", "hk_blade", "a curved metal blade whipping round through the air with a sharp swish",
                  {"noise": 0.2, "events": 2, "len": (0.12, 1.4), "first": True}),
    "hk.chain": ("cast", "hk_metal", "a metal chain rattling as it runs out fast",
                 {"noise": 0.5, "events": 30, "len": (0.25, 6.0), "need": ["chain"]}),
    "hk.catch": ("impact", "hk_metal", "a metal hook catching and locking shut with a hard clack",
                 {"noise": 0.25, "events": 4, "len": (0.05, 1.2)}),
    "hk.scrape": ("cast", "hk_metal", "heavy metal dragged scraping across the ground",
                  {"noise": 0.5, "events": 12, "len": (0.25, 6.0), "need": ["scrape", "drag", "slide"]}),
    "hk.scatter": ("impact", "hk_metal", "loose chain links dropping and scattering with a metal clatter",
                   {"noise": 0.4, "events": 10, "len": (0.15, 2.2), "need": ["chain"]}),
    "hk.rake": ("impact", "hk_blade", "a hooked blade raking and tearing across a body",
                {"noise": 0.25, "events": 3, "len": (0.08, 1.2), "need": ["slash", "flesh", "sword whip"], "not": []}),
}


# ------------------------------------------------------------------ the recipes (2026-11-10)
# Locked to src/client/Blades/HookSwords.luau and docs/blades/hook_swords.md sections 3 and 4 (the sound beats).
# The plain take is the Hook Swords' (Uncommon); the Rare take is the Frost Sickle's on the dramatic clips (its
# Pull marker is earlier, 0.333, and its Chain Spin lands a jump: both are written from the markers).
RECIPES = {}


def _gather(cast, t):
    if t >= 3:
        cast.append(L("elem.charge", 0.03, "start", by(t, 0, 0, 0.4, 0.35), 1.0, 0.26, 0.05))
    if t >= 4:
        cast.append(L("bl.riser", "Hit", "end", 0.45))


def _pull(t):
    """Z: both claws leave the hooks 0.09 before Hit, a short double whoosh with the chains running out; they lock
    on Hit (0.30), the move's main transient, a hard metal clack; the haul starts on Pull: steel dragged scraping
    over the ground with the chain taut; the claws let go at the caster and the chains burst into a light scatter of
    links. Rare: the element bursts on the catch and goes off along the pulled line, near to far, then tinkles
    down. Legendary: the one deep boom on the catch, the line going off further."""
    drag = by(t, 0.16, 0.18, 0.20, 0.24)
    cast = [L("hk.whoosh", "Hit-0.09", "peak", 0.6, 1.1), L("hk.whoosh", "Hit-0.06", "peak", 0.45, 1.25),
            L("hk.chain", "Hit-0.09", "start", 0.45, 1.2, 0.12, 0.03),
            L("hk.catch", "Hit", "start", 1.0, by(t, 1.0, 1.0, 0.97, 0.92), 0.5, 0.2),
            L("hk.scrape", "Pull", "start", 0.55, 1.0, drag, 0.06),
            L("hk.chain", "Pull", "start", 0.35, 0.9, drag, 0.06),
            L("hk.scatter", f"Pull+{drag}", "start", 0.38, 0.9, 0.5, 0.2)]
    _gather(cast, t)
    hits = [hit("hk.catch", 0.8, 1.15, 0.3), hit("hk.rake", 0.7, 1.0, 0.4, 0.05)]
    if t >= 3:
        cast.append(L("elem.burst", "Hit", "start", 0.55, 1.0, 0.2, 0.08))
        for i, d in enumerate((0.10, 0.145, 0.19, 0.235)[:by(t, 0, 0, 3, 4)]):
            cast.append(L("elem.burst", f"Pull+{drag + d:.3f}", "start", 0.4, round(1.2 - 0.07 * i, 2), 0.08, 0.03))
        cast.append(L("elem.tail", f"Pull+{drag + 0.35:.2f}", "start", 0.3, 1.0, by(t, 0, 0, 1.5, 2.2), 0.8))
    if t >= 4:
        cast.append(L("boom.heavy", "Hit", "start", 0.4))
    return {"cast": cast, "hit": hits}


def _spin(t):
    """X: the chain unwinds off the body on Swing (links running); three passes on Hit, Hit2, Hit3 (0.30, 0.50,
    0.70), each a whipping whoosh with the links rattling, the second a step higher, the third the big one, lower
    and louder; then the chain flies apart, links scattering. Rare: the element comes up all round on the third
    pass, the jump lands (the dramatic take, Hit3 + 0.083), the standing ice shatters (+0.4) and tinkles down.
    Legendary: the third pass over the one deep boom."""
    cast = [L("hk.chain", "Swing", "start", 0.45, 1.1, 0.18, 0.05)]
    for m, p, v in (("Hit", 1.0, 0.75), ("Hit2", 1.1, 0.75), ("Hit3", 0.9, 0.9)):
        cast += [L("hk.whoosh", m, "peak", v, p * by(t, 1.0, 1.0, 1.0, 0.94)),
                 L("hk.chain", m, "start", 0.3, p + 0.2, 0.15, 0.05)]
    cast.append(L("hk.scatter", "Hit3+0.05", "start", 0.5, 1.0, by(t, 0.5, 0.55, 0.65, 0.75), 0.2))
    _gather(cast, t)
    hits = [hit("hk.rake", 0.8, 1.0, 0.4)]
    if t >= 3:
        cast += [L("elem.burst", "Hit3", "start", 0.6, 1.0, 0.5, 0.2),
                 L("land.thud", "Hit3+0.083", "start", 0.5),
                 L("elem.burst", "Hit3+0.4", "start", 0.5, 0.9, 0.6, 0.25),
                 L("elem.tail", "Hit3+0.5", "start", 0.3, 1.0, by(t, 0, 0, 1.5, 2.2), 0.8)]
        hits.append(hit("elem.burst", 0.35, 1.2, 0.3, 0.06))
    if t >= 4:
        cast.append(L("boom.heavy", "Hit3", "start", 0.45))
    return {"cast": cast, "hit": hits}


tiers(RECIPES, "hook_pull", "Hook Pull (Z)", _pull)
tiers(RECIPES, "chain_spin", "Chain Spin (X)", _spin)

# each recipe's level, measured on the offline mix (tools/sound_ear.py render: every option, every take, every
# element): its loudest case lands at 0.90
FIT = {
    "hook_pull": 0.588,
    "hook_pull.t3": 0.625,
    "hook_pull.t4": 0.677,
    "chain_spin": 0.865,
    "chain_spin.t3": 0.744,
    "chain_spin.t4": 0.703,
}
fit(RECIPES, FIT)
