"""Staff (bo_staff): it doesn't cut, it thumps (docs/blades/staff.md). All wood, no steel ring anywhere: the blunt
low whup of a thick staff through the air (seven a second while it spins), a wooden thump with weight on the body,
the sharp crack of wood on wood for a deflected shot, the low end scuffing grit (the stones' take, short and high), stones jumping and clattering back.
"""
from arts.blade_kit import JUNK, by, fit, hit, tiers
from kit import L

GROUP = "Staff"
ITEM = "blade_staff"
IDENTITY = "st_wood"
LEVEL = {"gain": 1.3, "near": 16}
BLADE_ELEMENTS = {}

POOLS = {
    "st_wood": ["wood hit", "wood impact", "wood knock", "wood thud", "wood crack", "dowel", "stick swish",
                "bat swing", "bamboo", "pole", "wood scrape", "wood drag", "stick", "wood slide", "dowel swish",
                "wood pound", "stick hit", "wood hits", "baseball bat", "log", "broom", "wood block"],
    "st_ground": ["rock debris", "gravel", "dirt impact", "rubble", "debris", "pebble", "rocks dirt", "stones",
                  "gravel scrape", "dirt"],
}
SOURCE = {"st_wood": ["wood", "dowel", "stick", "bamboo", "bat", "log", "lodge", "plank", "board", "gavel", "broom"],
          "st_ground": ["rock", "stone", "gravel", "dirt", "debris", "pebble", "rubble"]}
DENY = {"st_wood": JUNK + ["metal", "iron", "steel", "glass", "water", "splash", "fire", "hut", "vehicle", "fender",
                           "bumper", "suv", "crate", "barrel", "floorboard", "fence", "garage", "shutter", "table",
                           "bench", "marble", "weight", "canoe", "paddle", "snow", "icy", "chopping", "chop",
                           "chops", "axe", "tree", "branch", "branches", "creak", "creaking", "splintering",
                           "splinter", "crackling", "break", "breaking", "breaks", "smash", "crash", "debris",
                           "drops", "dropping", "falls", "fall", "planks", "tent", "sign", "hand", "knuckles",
                           "rubber", "ball", "body", "skateboard", "ruler", "drumstick", "knife", "blade", "thin",
                           "wrestling", "concrete", "wall", "rap", "walking", "cane", "footsteps", "stairs",
                           "hatch", "peephole", "statue", "plywood"],
        "st_ground": JUNK + ["water", "fire", "glass", "metal", "wood", "ice", "splash", "mud", "rain", "raining",
                             "shovel", "dig", "digging", "tumble", "ravine", "avalanche", "slide", "footsteps",
                             "walk", "walking", "run", "running", "wheel", "wheels", "cart", "tires", "ricochets",
                             "ricochet", "boulder", "big", "huge", "giant", "bag", "pour", "pouring", "chiseling",
                             "chisel", "statue"]}
NOT = {"st_wood": ["water", "fire", "ice", "metal"], "st_ground": ["water", "fire", "ice", "metal"]}
# (a sharp clang, clack or knock is a hard transient, which CLAP also hears as a gunshot; the titles rule that out)
DROP_NEG = {"st_wood": ["a gunshot"]}
GENERIC = {"st_wood": "the sound of a wooden staff swinging and thumping, wood knocking"}

SLOTS = {
    "st.whup": ("whoosh", "st_wood", "a thick wooden staff swinging through the air with a blunt low whoosh",
                {"noise": 0.25, "events": 2, "len": (0.12, 1.2), "first": True, "need": ["dowel", "stick", "bat",
                                                                                          "bamboo", "broom"]}),
    "st.thump": ("impact", "st_wood", "a heavy wooden staff thumping into a body with a dull solid knock",
                 {"noise": 0.2, "events": 2, "len": (0.06, 1.0), "need": ["hit", "impact", "thud", "slap", "pound"]}),
    "st.knock": ("impact", "st_wood", "a sharp hard crack of wood striking wood",
                 {"noise": 0.2, "events": 2, "len": (0.04, 0.8), "need": ["hit", "impact", "knock", "slap", "pound"]}),
    "st.stones": ("impact", "st_ground", "small stones and grit jumping and scattering on the ground",
                  {"noise": 0.3, "events": 10, "len": (0.1, 2.0)}),
}


# ------------------------------------------------------------------ the recipes (2026-11-10)
# Locked to src/client/Blades/Staff.luau and docs/blades/staff.md (the sound beats of each move). The class has one
# blade (bo_staff, Uncommon, which plays the plain take): the Rare and Legendary takes are written for the staffs to
# come and take whatever element they carry.
RECIPES = {}


def _gather(cast, t, into):
    if t >= 3:
        cast.append(L("elem.charge", 0.02, "start", by(t, 0, 0, 0.35, 0.35), 1.0, 0.26, 0.05))
    if t >= 4:
        cast.append(L("bl.riser", into, "end", 0.4))


def _wall(t):
    """Z: the staff starts to turn on Swing (0.167) and spins until GuardEnd (1.10): a blunt wooden whup each time an
    end passes, seven a second, climbing in pitch as it spins up and falling away as it lets go, a low end skimming
    the grit now and then. The ring snaps open on GuardStart (0.30) with an air thump (a low whup). Rare: the
    element bursts as the guard goes up and comes down and hangs after. Legendary: a deeper thump over the one
    deep boom. A shot knocked away (`parry`, from the server's deflect): a sharp wooden crack and a second, higher
    knock as it flies off."""
    cast = [L("st.stones", 0.05, "start", 0.2, 1.3, 0.15, 0.05)]
    n = 7
    for i in range(n):
        up = min(1.0, i / 2)  # spin-up over the first three passes, a fall over the last
        p = 0.95 + 0.25 * up - (0.2 if i == n - 1 else 0)
        cast.append(L("st.whup", f"Swing+{0.14 * i + 0.001:.3f}", "start", 0.45 if i else 0.4, round(p, 2), 0.12, 0.04))
    for d in (0.21, 0.49, 0.77):
        cast.append(L("st.stones", f"Swing+{d}", "start", 0.15, 1.4, 0.1, 0.04))
    cast += [L("st.whup", "GuardStart", "peak", by(t, 0.8, 0.8, 0.8, 0.9), by(t, 0.75, 0.75, 0.72, 0.65), 0.3, 0.1),
             L("st.whup", "GuardEnd", "start", 0.5, 0.7, 0.4, 0.2)]
    _gather(cast, t, "GuardStart")
    deflect = [hit("st.knock", 1.0, 1.0, 0.4), hit("st.knock", 0.5, 1.3, 0.2, 0.05)]
    if t >= 3:
        cast += [L("elem.burst", "GuardStart", "start", 0.5, 1.0, 0.6, 0.25),
                 L("elem.burst", "GuardEnd", "start", 0.4, 1.1, 0.5, 0.2),
                 L("elem.tail", "GuardEnd+0.1", "start", 0.3, 1.0, by(t, 0, 0, 2.0, 2.6), 1.0)]
        deflect.append(hit("elem.burst", 0.4, 1.2, 0.3, 0.02))
    if t >= 4:
        cast.append(L("boom.heavy", "GuardStart", "start", 0.35))
    return {"cast": cast, "parry": deflect}


def _launcher(t):
    """X: the low end drags the ground (0.084, grit); the end comes up with a heavy blunt whup peaking on Hit
    (0.233) and knocks up off the ground, stones jumping; the stack of rings climbing is a quick rising run of
    short whups; a small airy pop overhead on SwingEnd (0.30); stones clatter back. On the body: a wooden thump
    with weight, never a slice. Rare: the element on the blow and hanging after. Legendary: a short riser, the one
    deep boom, the column letting go overhead in a second airier blast (0.433)."""
    cast = [L("st.stones", 0.084, "start", 0.3, 1.3, 0.15, 0.05),
            L("st.whup", "Hit", "peak", by(t, 0.9, 0.9, 0.9, 0.95), by(t, 1.0, 1.0, 0.95, 0.9), 0.35, 0.1),
            L("st.knock", "Hit", "start", 0.35, 0.8, 0.25, 0.08),
            L("st.stones", "Hit+0.02", "start", 0.35, 1.0, 0.5, 0.2)]
    for i in range(by(t, 2, 3, 3, 2)):  # (no more: at most four copies of one sound play at once)
        cast.append(L("st.whup", f"Hit+{0.045 * (i + 1):.3f}", "start", 0.25, round(1.1 + 0.1 * i, 2), 0.035, 0.015))
    if t < 3:  # (the taller stacks' last rings are the pop; a fifth whup at once would be dropped)
        cast.append(L("st.whup", "SwingEnd", "start", 0.25, 1.5, 0.1, 0.04))
    cast.append(L("st.stones", "Hit+0.5", "start", 0.3, 1.15, 0.6, 0.3))
    _gather(cast, t, "Hit")
    hits = [hit("st.thump", 1.0, 1.0, 0.6), hit("st.knock", 0.35, 0.85, 0.25, 0.02)]
    if t >= 3:
        cast += [L("elem.burst", "Hit", "start", 0.55, 1.0, 0.6, 0.25),
                 L("elem.tail", "Hit+0.2", "start", 0.3, 1.0, by(t, 0, 0, 2.0, 2.6), 1.0)]
        hits.append(hit("elem.burst", 0.4, 1.1, 0.4, 0.08))
    if t >= 4:
        cast += [L("boom.heavy", "Hit", "start", 0.45),
                 L("st.whup", "Hit+0.2", "peak", 0.5, 0.7, 0.4, 0.15),
                 L("elem.burst", "Hit+0.2", "start", 0.45, 0.9, 0.6, 0.25)]
    return {"cast": cast, "hit": hits}


tiers(RECIPES, "spinning_wall", "Spinning Wall (Z)", _wall)
tiers(RECIPES, "pole_launcher", "Pole Launcher (X)", _launcher)

# each recipe's level, measured on the offline mix (tools/sound_ear.py render: every option, every take, every
# element): its loudest case lands at 0.90
FIT = {
    "spinning_wall": 0.978,
    "spinning_wall.t3": 0.978,
    "spinning_wall.t4": 0.928,
    "pole_launcher": 0.818,
    "pole_launcher.t3": 0.763,
    "pole_launcher.t4": 0.732,
}
fit(RECIPES, FIT)
