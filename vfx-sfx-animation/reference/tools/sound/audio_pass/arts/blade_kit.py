"""What the blade files share (docs/BLADES_OVERHAUL.md section 6; not an Art file itself: no slots, no pools).

A blade skill's recipes, per move:
  "<move id>"      what a Common blade plays: the clean weapon (a cast layer in the wind-up, an air transient peaking
                   on the release, a short tail of the weapon's character, the contact on the target)
  "<move id>.t2"   only where an Uncommon blade's beats differ enough to hear (the saber's nine rings)
  "<move id>.t3"   Rare: + the blade's element and a longer aftermath
  "<move id>.t4"   Legendary: + a short riser in the charge, one deep boom on the release, a longer tail
Shared.StandIns.recipeKey plays the highest tier at or under the blade's that exists.

The element belongs to the blade, not the class, and a recipe key can't know the blade. So a tiered recipe writes
its element layers with a role for a slot, "elem.charge", "elem.burst" or "elem.tail", and each class file says
which element its blades carry (BLADE_ELEMENTS: frostfang = "frost"). The game (Shared.StandIns.layerSlot, called
by SoundController for every layer) plays "elem.<element>.<role>" for the blade that cast the move, and nothing for
a blade with no element. The element slots live in arts/blades.py (ELEMENTS, ROLES).
"""
import json
import os

from arts.common import DESIGNED
from kit import H

ROLES = ("charge", "burst", "tail")

# titles no blade pool takes, on top of slots.DENY_ALL and the designed sounds
JUNK = DESIGNED + ["helicopter", "helicopters", "saw", "chainsaw", "baseball", "golf", "soccer", "racquetball",
                   "tennis", "hockey", "skate", "shark", "maggot", "rocket", "thruster", "jet", "shuttle", "bomb",
                   "fireworks", "firework", "thunder", "explosion", "explosions", "blast", "ufo", "pod", "saturn",
                   "atomic", "cosmic", "nasa", "piano", "guitar", "accordion", "drum", "cymbal", "church", "clock",
                   "elevator", "door", "doors", "window", "mailbox", "toilet", "bathroom", "kitchen", "cooking",
                   "skillet", "spatula", "grill", "pan", "pans", "pot", "pots", "lid", "plate", "cup", "bottle",
                   "utensil", "spoon", "fork", "toolbox", "drill", "wrench", "ratchet", "paper", "book",
                   "scrapbook", "pencil", "office", "desk", "chair", "couch", "bed", "blood", "bone", "bones",
                   "skull", "vomit", "bug", "worm", "snake", "rattlesnake", "monster", "creature", "zombie",
                   "dragon", "primitive", "nightmare", "eerie", "ominous", "evil", "doppler", "static",
                   "pneumatic", "hydraulic", "machine", "mechanism", "lawn", "mower", "blender", "cream",
                   "tape", "dvd", "reel", "trash", "garbage", "junk", "porta", "balloon", "bubble", "bubbles"]


def hit(slot, vol=1.0, pitch=1.0, span=None, delay=0.0):
    """A hit layer (kit.H), cut after `span` seconds."""
    layer = H(slot, vol, pitch, delay)
    layer["span"] = span
    return layer


def level(r, scale):
    """Every layer of a recipe at `scale`: the balance stays as written, the scale (each file's FIT) keeps its
    offline mix (tools/sound_ear.py render: every option, every take, game timing and levels) at a loud peak
    under 1.0."""
    for part in ("cast", "hit", "shot", "parry", "form"):
        for layer in r.get(part) or []:
            layer["vol"] = round(layer["vol"] * scale, 3)
    return r


def by(tier, common, uncommon, rare, legendary):
    """A value per rarity tier (1 to 4), like the modules' BladeKit.by."""
    return (common, uncommon, rare, legendary)[min(tier, 4) - 1]


_CFG = None


def _played(move_id, tier, tiers):
    """Whether a blade in the game plays `move_id`'s recipe written for `tier`, given the tiers the move has."""
    global _CFG
    if _CFG is None:
        root = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
        _CFG = json.load(open(os.path.join(root, "config", "economy.json")))
    order = _CFG["rarities"]["order"]
    for w in _CFG["blades"].values():
        if not isinstance(w, dict):
            continue
        moves = dict(_CFG["weaponClasses"][w["class"]].get("moves", {}))
        if w.get("signature"):
            moves["c"] = w["signature"]
        if not any(isinstance(m, dict) and m.get("id") == move_id for m in moves.values()):
            continue
        mine = order.index(w["rarity"]) + 1
        if max([t for t in tiers if t <= mine and t > 1] or [1]) == tier:
            return True
    return False


RARITY = {2: "Uncommon", 3: "Rare", 4: "Legendary"}


def tiers(recipes, move_id, name, build, which=(1, 3, 4)):
    """A move's recipes: build(tier) -> kit.recipe parts (a dict of cast=, hit=, parry=) for each tier in `which`.
    The plain move id is tier 1's; "<move id>.t<n>" the rest. The label says the rarity, and when no blade in the
    game plays that tier yet (the board's row then has nothing to cast)."""
    for t in which:
        key = move_id if t == 1 else f"{move_id}.t{t}"
        label = name + (f", {RARITY[t]}" if t > 1 else "")
        if not _played(move_id, t, which):
            label += ": no blade yet"
        recipes[key] = {"label": label, **build(t)}


def fit(recipes, table):
    for key, scale in table.items():
        level(recipes[key], scale)
