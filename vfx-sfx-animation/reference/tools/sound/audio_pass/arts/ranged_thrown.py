"""Sounds for the thrown class: the Slingshot, the Throwing Knives, the Boomerang and the Chakram (the styles and
ranged overhaul, 2026-11-11; docs/STYLES_RANGED_OVERHAUL.md section 7, docs/ranged/thrown.md). Four weapons, four
sources, never one another's take:

  sling      the Slingshot: rubber creaking as it is drawn, the band's snap, a small stone whizzing, the stone's
             crack on hard ground, a ricochet, a stone's thud on a body
  knife      the Throwing Knives: a blade slid out with a short shing, a thin fast swish off the fingers, the flutter
             of a spinning blade, the thunk of steel sticking into wood, a bright clink off steel, a stab
  boomerang  the Boomerang: a hand taking hold of wood, a low woody whoosh, the whup-whup of a spinning stick, wood
             clattering on hard ground, a hollow knock, a club's thud on a body
  chakram    the Chakram: steel sliding with a bright shing, a thin whistling swish of metal, the ring singing as it
             flies, a ringing clang as it bites, a high ping off steel, a slice

The class's two skills (Rapid Volley, Bouncing Shot) are shared by the four weapons, and a recipe key can't know the
weapon. So their weapon layers are written by role, "elem.draw", "elem.release", "elem.fly", "elem.land",
"elem.bounce" and "elem.hit", and BLADE_ELEMENTS names each weapon's element (the table is by item, whatever its name
says): the game (Shared.StandIns.layerSlot, called by SoundController for every cast layer, landing, bounce and
flight loop) plays "elem.<element>.<role>" for the weapon that threw it. The regular shots are one recipe per weapon
("<item>.m1.1") with the element written out. How the blades do the same thing: arts/blade_kit.py.

The plain role slots ("elem.release" and the rest: a plain thrown thing, no weapon's own sound) are what the offline
render mixes for the two shared skills (tools/sound_ear.py render knows a blade's elements, not yet a ranged
weapon's), so their timing and levels are checked; each weapon's own takes are checked in its regular shot's recipe,
which stacks the same layers. The game never plays the plain slots today (a thrown weapon with no element is silent
on these layers).

The Slingshot was a Phase 1 group: its pool "sling", its four slots (sling.snap, sling.whiz, sling.hit,
sling.bounce) and its three recipes moved here from slots.py and recipes.py and were picked again (the old snap had
landed on ball kicks and body hits: the pool had no title rules). Its tab on the board is this file's.

A flight is short (a regular throw crosses 20 to 40 studs in 0.15 to 0.3 s), so "fly" is a short whirr that starts
at once, looped by the game while the shot is in the air, not a long bed.
"""
from arts.common import DESIGNED
from kit import H, L, recipe

GROUP = "Thrown"
ITEM = "ranged_thrown"
IDENTITY = "th_weapon"
LEVEL = {"gain": 1.3, "near": 16}
BLADE_ELEMENTS = {"slingshot": "sling", "throwing_knives": "knife", "boomerang": "boomerang", "chakram": "chakram"}
ELEMENTS = ("sling", "knife", "boomerang", "chakram")
ROLES = ("draw", "release", "fly", "land", "bounce", "hit")

POOLS = {
    # the Slingshot's Phase 1 pool (rubber and stone), with what the new roles need
    "sling": ["slingshot", "rubber band", "elastic snap", "whiz", "ricochet", "pebble", "small rock impact",
              "stone hit", "rock hit", "slingshot firing", "rubber stretch", "rubber snap", "rubber band snap",
              "bungee", "rock impact", "rock hits dirt", "rock drop", "pebble drop", "rock pass by", "stone throw",
              "fast pass by", "zip by", "small rock", "rock hit metal", "rock hits rock", "rock impact dirt"],
    "th_knife": ["knife", "knife throw", "knife stab", "knife swish", "swishes thin fast", "thin swish",
                 "knife shing", "knife blade", "knife draw", "dagger", "blade whoosh", "knife impact",
                 "knife hit wood", "axe impact", "wood chop", "blade hits metal", "metal clink", "knife slice",
                 "stab", "sword stab", "swish spin", "swish high", "swish"],
    "th_wood": ["boomerang", "wood swish", "wood whoosh", "dowel swish", "dowel swishes", "stick swish",
                "stick whoosh", "bamboo swish", "swish spin", "spinning whoosh", "twirl swish", "cord twirl",
                "wood impact", "wood hit", "wood knock", "wood block", "temple block", "wood hits wood",
                "stick hit", "wood clack", "wood drop", "wood thud", "bat hit", "wood grab", "wood handling",
                "baseball swish", "wood hit giant"],
    "th_ring": ["metal ring", "ring off", "ringing metal", "metal shing", "blade shing", "sword ring",
                "circular saw blade", "saw blade", "metal disc", "triangle", "metal triangle", "gong",
                "metal ping", "metal ting", "metal clang", "metal clink", "armor clink", "metal lid", "cymbal",
                "blade on blade", "sword clash", "metal hit", "metal impact", "anvil", "metal swish",
                "metal tube swishes", "aluminum swishes", "swish brass rod", "sword swishes", "sword slash",
                "blade slash", "metal whoosh"],
    # a plain thrown thing (the role slots the render mixes): no weapon's own source
    "th_plain": ["throw", "throw whoosh", "object whoosh", "whoosh", "swish", "fast whoosh", "thud",
                 "object impact", "drop impact", "ground impact", "grab", "handling", "cloth whoosh", "whoosh by"],
}
SOURCE = {
    "sling": ["slingshot", "rubber", "elastic", "bungee", "rock", "stone", "pebble", "shale", "gravel", "ricochet",
              "whiz", "pass by", "zip by"],
    "th_knife": ["knife", "knives", "dagger", "blade", "stab", "swish", "shing", "chop", "axe", "clink"],
    "th_wood": ["wood", "dowel", "stick", "bamboo", "boomerang", "spin", "twirl", "temple block", "baseball"],
    "th_ring": ["metal", "ring", "shing", "saw blade", "triangle", "gong", "cymbal", "clang", "clink", "blade",
                "aluminum", "brass", "anvil", "steel", "ting", "ping", "sword"],
    "th_plain": ["whoosh", "swish", "swoosh", "thud", "impact", "throw", "grab", "handling"],
}
_JUNK = DESIGNED + ["helicopter", "helicopters", "soccer", "golf", "tennis", "hockey", "skate", "skates",
                    "skateboard", "rocket", "thruster", "jet", "bomb", "fireworks", "thunder", "explosion", "ufo",
                    "piano", "guitar", "drum", "church", "clock", "elevator", "door", "doors", "window", "toilet",
                    "kitchen", "cooking", "pan", "pans", "pot", "pots", "plate", "cup", "bottle", "spoon", "fork",
                    "toolbox", "drill", "wrench", "ratchet", "paper", "book", "pencil", "office", "desk", "chair",
                    "couch", "bed", "bone", "bones", "skull", "vomit", "bug", "worm", "snake", "monster",
                    "creature", "zombie", "dragon", "eerie", "ominous", "evil", "doppler", "static", "pneumatic",
                    "hydraulic", "machine", "mechanism", "lawn", "mower", "blender", "tape", "reel", "trash",
                    "garbage", "junk", "balloon", "bubble", "bubbles", "water", "splash", "wet", "liquid", "mud",
                    "puddle", "rain", "fire", "flame", "ice", "snow", "spaceship", "aircraft", "beetle", "fish",
                    "shark", "crab", "pig", "bull", "reverse", "reversed", "backwards", "suck", "sucking"]
DENY = {
    "sling": _JUNK + ["ball", "glove", "raft", "mallet", "pvc", "pipe", "baseball", "boot", "boots", "shoe",
                      "squeak", "tires", "cobblestones", "bucket", "movement", "handling", "rattling", "pile",
                      "constant", "scrape", "scrapes", "slide", "slides", "footsteps", "walk", "walking", "tumble",
                      "canyon", "avalanche", "boulder", "stun", "arrow", "cloth", "rip", "rips", "dc", "wood",
                      "glass", "branch", "branches", "tree", "finger", "scissors", "shears", "blind", "stress",
                      "pop", "web", "sticky", "scorch", "rumbling", "rumble", "giant", "huge", "big", "deep",
                      "cinder", "block", "comet", "trail", "hissy", "wheelbarrow", "dump", "pour", "shovel", "dig", "crushing", "debris"],
    "th_knife": _JUNK + ["butterfly", "whittle", "carving", "wipe", "trousers", "gasoline", "rope", "sheath",
                         "grab", "spread", "twist", "wound", "sharpening", "scissor", "scissors", "pick",
                         "drumstick", "bar", "cutting", "vegetable", "key", "keys", "armor", "ninja", "robe",
                         "cloth", "whip", "cord", "dowel", "bamboo", "racquet", "baseball", "tube", "aluminum",
                         "brass", "giant", "karate", "cheesy", "ruler", "wood swish", "fan", "propeller",
                         "concrete", "tree", "log", "logs", "firewood", "shoulder", "sword", "swords",
                         "punches", "kicks", "leg", "mrtwister", "beefy", "buggy", "rising", "rope and", "stick",
                         "cable", "patch", "overhead", "distant", "anvil", "blacksmith", "hammer"],
    "th_wood": _JUNK + ["crate", "crash", "break", "breaking", "breaks", "crack", "cracking", "cracks",
                        "splinter", "splintering", "paddle", "canoe", "lattice", "rattle", "box", "pebbles",
                        "chopping", "chop", "scrape", "scraping", "scrub", "brush", "chest", "sliding", "creak",
                        "creaking", "strain", "stress", "drips", "burning", "bow", "tent", "body fall", "glass",
                        "metal", "iron", "weight", "knife", "blade", "pound", "asphalt", "dirt", "fall", "falling",
                        "gavel", "shutter", "fence", "floor", "footsteps", "robot", "palm", "skitter", "poles",
                        "pole", "planks", "plank", "boards", "board", "beam", "bench", "aluminum", "spinning rubbing",
                        "wheel", "footage", "counter", "lid", "stone", "cable", "wires", "tubing", "slow",
                        "billiards", "ball", "cue", "distant", "marble", "table"],
    "th_ring": _JUNK + ["car", "denting", "pops", "popping", "buckling", "gallon", "ticking", "dial", "switch",
                        "key", "keys", "drops", "drop", "dropping", "file", "cabinet", "dumpster", "dumpser",
                        "screech", "wok", "drips", "timer", "truck", "lion", "telephone", "scissor", "scissors",
                        "sharpening", "snips", "rattle", "rattling", "chain", "fence", "ladder", "pole", "locker",
                        "can", "hood", "body", "dig", "dirt", "vocal", "flesh pops", "wind", "air with",
                        "flashing", "howl", "nails", "scratch", "bells", "bell", "chimes", "chime", "rock",
                        "wood", "incense", "burner", "crowbar", "pipe", "pipes", "venetian", "blind", "hinge",
                        "gate", "cage", "spoke", "bicycle", "whip", "cloth", "robe", "leg", "kicks", "punches",
                        "blacksmith", "hammer", "sledge", "anvil", "rod", "distant", "box", "bumps"],
    "th_plain": _JUNK + ["knife", "sword", "blade", "metal", "wood", "rock", "stone", "rubber", "arrow", "whip",
                         "giant", "huge", "rumbling", "rumble", "rumbly", "deep", "boom", "scorch", "phased",
                         "sizzling", "gong", "rising", "ninja", "robe", "cymbal", "body fall", "sweep", "repetitive",
                         "constant", "footsteps", "walk", "dirt", "snow", "sand"],
}
NOT = {"sling": ["water", "fire", "ice"], "th_knife": ["water", "fire", "earth"],
       "th_wood": ["water", "fire", "ice"], "th_ring": ["water", "fire", "earth"],
       "th_plain": ["water", "fire", "ice", "metal"], "th_weapon": ["water", "fire", "ice"]}
# (a snap, a thunk, a knock or a clang is a hard transient, which CLAP also hears as a gunshot; the titles rule
# that out)
DROP_NEG = {"sling": ["a gunshot"], "th_knife": ["a gunshot"], "th_wood": ["a gunshot"], "th_ring": ["a gunshot"],
            "th_plain": ["a gunshot"]}
GENERIC = {"th_weapon": "the sound of something thrown hard, whooshing through the air and hitting"}

_WIND = {"noise": 0.5, "events": 20, "len": (0.15, 3.0)}
_FLY = {"noise": 0.6, "events": 30, "len": (0.2, 3.0)}
SLOTS = {
    # ------------------------------------------------------------ the Slingshot: rubber and stone
    "elem.sling.draw": ("cast", "sling", "a rubber band stretching and creaking as it is pulled back",
                        dict(_WIND, need=["rubber", "elastic", "bungee", "slingshot"])),
    "elem.sling.release": ("impact", "sling", "a slingshot rubber band snapping as it fires",
                           {"noise": 0.3, "events": 5, "len": (0.05, 2.5), "first": True, "takes": 1,
                            # (a snap is heard as a crack of ice; the titles are slingshots)
                            "need": ["slingshot", "snap"], "not": ["water", "fire"]}),
    "elem.sling.fly": ("cast", "sling", "a small stone whizzing fast through the air",
                       dict(_FLY, need=["whiz", "pass by", "zip by"])),
    "elem.sling.land": ("impact", "sling", "a small stone cracking against hard ground",
                        {"noise": 0.3, "events": 3,
                         "need": ["shale", "concrete", "rock impact", "rock hits rock", "pebble", "small rock"]}),
    "elem.sling.bounce": ("impact", "sling", "a stone ricocheting off a hard surface",
                          {"noise": 0.3, "events": 3, "need": ["ricochet", "rock hit metal"]}),
    "elem.sling.hit": ("impact", "sling", "a small rock hitting with a short hard thud",
                       {"noise": 0.3, "events": 3, "need": ["dirt", "thud", "muted"]}),
    # ------------------------------------------------------------ the Throwing Knives: steel
    "elem.knife.draw": ("cast", "th_knife", "a knife blade sliding out with a quick metallic shing",
                        dict(_WIND, need=["draws", "pull out", "knife blade", "knife shing"])),
    "elem.knife.release": ("whoosh", "th_knife", "a thin fast swish of a knife flicked through the air",
                           {"noise": 0.2, "events": 2, "len": (0.1, 1.2), "first": True,
                            "need": ["swish", "swoosh", "whoosh"]}),
    "elem.knife.fly": ("cast", "th_knife", "a thin blade spinning fast through the air with a fluttering whir",
                       dict(_FLY, need=["swish", "spin"])),
    "elem.knife.land": ("impact", "th_knife", "a knife blade thunking deep into wood",
                        {"noise": 0.3, "events": 3, "need": ["stab", "chop", "axe", "thunk", "knife impact", "throw"]}),
    "elem.knife.bounce": ("impact", "th_knife", "a steel blade glancing off metal with a bright clink",
                          {"noise": 0.3, "events": 3, "need": ["blade hits", "knife impacts", "taps", "clink"]}),
    "elem.knife.hit": ("impact", "th_knife", "a knife stabbing into flesh",
                       {"share": True, "noise": 0.3, "events": 4, "need": ["stab", "slicing", "slash"]}),
    # ------------------------------------------------------------ the Boomerang: wood
    "elem.boomerang.draw": ("cast", "th_wood", "a hand grabbing and handling a wooden stick",
                            dict(_WIND, need=["grab", "handling", "pick up"])),
    "elem.boomerang.release": ("whoosh", "th_wood", "a wooden stick swung fast through the air with a low whoosh",
                               {"noise": 0.2, "events": 2, "len": (0.1, 1.5), "first": True,
                                "need": ["swish", "whoosh", "swoosh"]}),
    "elem.boomerang.fly": ("cast", "th_wood", "a stick spinning through the air with a fluttering whup whup whup",
                           dict(_FLY, need=["spin", "twirl", "swish"])),
    "elem.boomerang.land": ("impact", "th_wood", "a wooden stick clattering against hard ground",
                            {"noise": 0.3, "events": 8,
                             "need": ["wood impact", "wood drop", "wood hit", "dowel drop", "wood hits", "stick"]}),
    "elem.boomerang.bounce": ("impact", "th_wood", "a hollow knock of wood glancing off wood",
                              {"noise": 0.3, "events": 3, "need": ["knock", "temple block", "hits wood", "wood hit"]}),
    "elem.boomerang.hit": ("impact", "th_wood", "a wooden club hitting with a hard dull thud",
                           {"noise": 0.3, "events": 3, "need": ["thud", "hit", "impact", "bat"]}),
    # ------------------------------------------------------------ the Chakram: a steel ring that sings
    "elem.chakram.draw": ("cast", "th_ring", "a steel blade sliding with a bright metallic shing",
                          dict(_WIND, need=["shing", "slide", "sword ring", "sword draw"])),
    "elem.chakram.release": ("whoosh", "th_ring", "a thin metal blade whistling through the air with a sharp swish",
                             {"noise": 0.2, "events": 2, "len": (0.1, 1.5), "first": True,
                              "need": ["swish", "whoosh", "swoosh"]}),
    "elem.chakram.fly": ("cast", "th_ring", "a metal ring singing with a sustained high ringing tone",
                         dict(_FLY, need=["ring", "triangle", "gong", "saw blade", "cymbal"])),
    "elem.chakram.land": ("impact", "th_ring", "a metal disc striking hard ground with a ringing clang",
                          {"noise": 0.3, "events": 3,
                           "need": ["clang", "ring off", "ringing", "sword clash", "sword hit", "metal hit"]}),
    "elem.chakram.bounce": ("impact", "th_ring", "a bright high ping of steel glancing off steel",
                            {"noise": 0.3, "events": 3, "need": ["clink", "ping", "ting", "ring", "triangle"]}),
    "elem.chakram.hit": ("impact", "th_ring", "a sharp steel blade slashing into flesh",
                         {"share": True, "noise": 0.3, "events": 4,
                          "need": ["slash", "slice", "flesh", "sword hit", "sword impact", "saw blade"]}),
    # ------------------------------------------------------------ a plain thrown thing (see the header)
    "elem.draw": ("cast", "th_plain", "a hand grabbing and handling an object",
                  dict(_WIND, takes=1, share=True, need=["grab", "handling"])),
    "elem.release": ("whoosh", "th_plain", "a fast whoosh of something thrown through the air",
                     {"noise": 0.2, "events": 2, "len": (0.1, 1.5), "takes": 1, "share": True}),
    "elem.fly": ("cast", "th_plain", "something flying past through the air with a whoosh",
                 dict(_FLY, takes=1, share=True, need=["whoosh", "swish", "swoosh"])),
    "elem.land": ("impact", "th_plain", "a small object hitting the ground with a thud",
                  {"noise": 0.3, "events": 3, "takes": 1, "share": True, "need": ["thud", "impact"]}),
    "elem.bounce": ("impact", "th_plain", "a small object knocking against a hard surface",
                    {"noise": 0.3, "events": 3, "takes": 1, "share": True, "need": ["thud", "impact"]}),
    "elem.hit": ("impact", "th_plain", "a thrown object hitting a body with a thud",
                 {"noise": 0.3, "events": 3, "takes": 1, "share": True, "need": ["thud", "impact"]}),
}


# ------------------------------------------------------------------ the recipes
# Locked to src/client/Ranged/Thrown.luau and the clips' markers (art/anim/c_sling.py, c_ranged_thrown.py): Release
# on a regular shot and the Bouncing Shot, Shot1 to Shot3 on the Rapid Volley. Parts: cast (the thrower), travel (the
# flight's loop, on the shot), shot (the landing, where it stops), bounce (each ricochet), hit (on a body).

def _hit(slot, vol=1.0, pitch=1.0, span=None, delay=0.0):
    """A hit layer (kit.H), cut after `span` seconds."""
    layer = H(slot, vol, pitch, delay)
    layer["span"] = span
    return layer


def _level(r, scale):
    """Every layer of a recipe at `scale`: the balance stays as written, the scale (FIT below) keeps its offline mix
    (tools/sound_ear.py render: every option, game timing and levels) at a loud peak under 1.0."""
    for part in ("cast", "hit", "shot", "bounce"):
        for layer in r.get(part) or []:
            layer["vol"] = round(layer["vol"] * scale, 3)
    return r


def _shot(e, name, snap):
    """A regular shot: the weapon leaves on Release (a hard snap starts there; a swish peaks there), its flight
    whirrs until it lands, the landing where it stops, the weapon's own contact on a body over a short smack."""
    return recipe(
        f"{name} (M1)",
        cast=[L(f"elem.{e}.release", "Release", "start" if snap else "peak", 0.9, 1.0, 0.5)],
        travel=f"elem.{e}.fly",
        shot=[_hit(f"elem.{e}.land", 0.55, 1.0, 0.9)],
        hit=[_hit(f"elem.{e}.hit", 0.7, 1.0, 0.8), H("body.light", 0.3, 1.15)],
    )


RECIPES = {
    "slingshot.m1.1": _shot("sling", "Slingshot shot", True),
    "throwing_knives.m1.1": _shot("knife", "Throwing Knives throw", False),
    "boomerang.m1.1": _shot("boomerang", "Boomerang throw", False),
    "chakram.m1.1": _shot("chakram", "Chakram throw", False),
    # Z: the weapon is readied (a quick draw under the wind-up), then three releases 0.12 s apart, each a step
    # higher; every shot whirrs down its own line and lands; three contacts
    "rapid_volley": recipe(
        "Rapid Volley (Z)",
        cast=[L("elem.draw", 0.03, "start", 0.45, 1.1, 0.24, 0.05),
              L("elem.release", "Shot1", "start", 0.9, 1.0, 0.3, 0.06),
              L("elem.release", "Shot2", "start", 0.85, 1.06, 0.3, 0.06),
              L("elem.release", "Shot3", "start", 0.9, 1.12, 0.45, 0.1)],
        travel="elem.fly",
        shot=[_hit("elem.land", 0.5, 1.08, 0.7)],
        hit=[_hit("elem.hit", 0.65, 1.05, 0.7), H("body.light", 0.3, 1.2)],
    ),
    # X: a long draw through the whole wind-up, one hard release pitched down (the heavy throw), the flight's whirr
    # carried through both ricochets, each bounce the weapon's own glance, the last landing lower and longer
    "bouncing_shot": recipe(
        "Bouncing Shot (X)",
        cast=[L("elem.draw", 0.03, "start", 0.55, 0.9, 0.27, 0.05),
              L("elem.release", "Release", "start", 1.0, 0.88, 0.6, 0.15)],
        travel="elem.fly",
        bounce=[_hit("elem.bounce", 1.0, 1.0, 0.8)],
        shot=[_hit("elem.land", 0.6, 0.92, 1.1)],
        hit=[_hit("elem.hit", 0.75, 0.95, 0.8), H("body.light", 0.35)],
    ),
}

# Each recipe's level. A shot that ends on a body sounds its landing and its hit together: that stack is the loudest
# moment, measured on the offline mix (tools/sound_ear.py render, every option) for the four regular shots and scaled
# to land near 0.90. The two skills render with the plain role slots, so theirs is set from the loudest weapon's
# regular shot (the Chakram's clang and slice) at the skill's own balance.
FIT = {
    "slingshot.m1.1": 0.95,
    "chakram.m1.1": 0.85,
    "rapid_volley": 0.87,
    "bouncing_shot": 0.88,
}
for _k, _s in FIT.items():
    _level(RECIPES[_k], _s)
