"""Sounds for the Vital Strike style (the styles and ranged overhaul, 2026-11-11;
docs/STYLES_RANGED_OVERHAUL.md section 7, docs/styles/vital_strike.md): precise two-finger and spear-hand strikes,
the hidden dojo's style. A body technique first, and a dry one: a thin fast whip of air off a quick hand, the snap of
a sleeve, the sharp dry tick of fingertips on a body. Then the one thing that is the style's own: the point a strike
leaves rings, a short high ring like a small hand bell, each strike of the chain a step higher than the last, the
finisher's answer higher still. Nothing wet, nothing burning, no steel, no thud of a heavy fist.

Legendary: the three skills get a short riser through the charge, and Meridian Lock, the style's biggest move, gets
the one deep boom on its burst (the beat of stillness after the strike is left silent on purpose) and a bowl's long
ring through the stun.
"""
from arts.common import DESIGNED
from kit import H, L, recipe

GROUP = "Vital Strike"
ITEM = "style_vital_strike"
IDENTITY = "vs_body"
LEVEL = {"gain": 1.3, "near": 16}

POOLS = {
    # fingertips and the edge of a hand on a body: dry and sharp
    "vs_body": ["slap", "body slap", "skin slap", "hand slap", "face slap", "slap hit", "finger snap", "finger flick",
                "flick", "sharp punch", "punch crack", "jab", "karate chop", "chop hit", "martial arts hit",
                "body hit", "punch", "smack", "hand smack", "knuckle hit", "poke"],
    # a hand through the air: thin and fast
    "vs_air": ["swish", "fast swish", "thin whoosh", "small fast whoosh", "fast whoosh", "quick whoosh",
               "whoosh fast", "punch whoosh", "swish fast punches", "hand whoosh", "arm swing", "martial arts whoosh",
               "air swish", "short whoosh", "swing whoosh", "whoosh"],
    # a sleeve as the hand is drawn back and thrown
    "vs_cloth": ["cloth snap", "cloth whoosh", "cloth flap", "sleeve", "cloth movement", "clothing movement",
                 "fabric snap", "cloth rustle", "clothing rustle", "robe"],
    # the point ringing: a small hand bell, a bowl
    "vs_ring": ["small bell", "hand bell", "bell ding", "bell ring", "bell hit", "finger cymbal", "tingsha",
                "meditation bell", "temple bell", "prayer bell", "singing bowl", "tibetan bowl", "bowl ring",
                "chime", "triangle", "glass ding", "crystal glass ring", "glass ping", "ting", "ding"],
}
SOURCE = {
    "vs_body": ["slap", "snap", "flick", "punch", "jab", "chop", "hit", "smack", "poke", "knuckle", "body", "skin",
                "fight", "blow"],
    "vs_air": ["whoosh", "swish", "swoosh", "swing"],
    "vs_cloth": ["cloth", "fabric", "sleeve", "shirt", "robe", "garment", "jacket", "coat", "canvas"],
    "vs_ring": ["bell", "bowl", "chime", "cymbal", "tingsha", "triangle", "ding", "ting", "ping", "glass", "gong"],
}
_OTHER = ["water", "splash", "wet", "mud", "fire", "flame", "ice", "snow", "sword", "blade", "knife", "arrow",
          "explosion", "explosions", "blast", "thunder", "rocket", "jet", "helicopter", "saw", "chainsaw", "drill",
          "door", "doors", "window", "piano", "guitar", "drum", "monster", "creature", "zombie", "dragon", "eerie",
          "ominous", "doppler", "static", "machine", "mechanism", "balloon", "bubble", "bubbles", "blood", "gore",
          "bones", "skull", "vomit", "kitchen", "cooking"]
DENY = {
    "vs_body": DESIGNED + _OTHER + ["metal", "wood", "wooden", "glass", "rock", "stone", "dirt", "gravel", "sand",
                                    "bell", "chain", "whip", "whoosh", "swish", "swoosh", "swing", "air", "wind",
                                    "baseball", "golf", "tennis", "soccer", "football", "basketball", "hockey",
                                    "pillow", "mattress", "couch", "table", "desk", "locker", "trash", "garbage",
                                    "box", "cardboard", "paper", "book", "squish", "squishy", "slime", "goo",
                                    "meat", "fish", "footstep", "footsteps", "keyboard", "button", "switch",
                                    "drop", "drops", "fall", "falls", "falling", "heavy", "huge", "giant", "big",
                                    "deep", "boom", "thud", "slam", "stomach", "soft", "muffled", "distant",
                                    "reverb", "echo", "slow", "long", "butt", "thigh", "leg", "knee", "high five",
                                    "clap", "claps", "clapping", "applause", "towel", "belt", "leather", "ruler",
                                    "fly", "swatter", "newspaper", "card", "cards", "drip", "drips", "dripping"],
    "vs_air": DESIGNED + _OTHER + ["metal", "glass", "bell", "chain", "whip", "rope", "stick", "bamboo", "cane",
                                   "bat", "golf", "tennis", "racket", "plane", "wind", "storm", "rumble", "reverse",
                                   "reversed", "backwards", "suck", "sucks", "suction", "rising", "ascending", "rip",
                                   "tube", "pipe", "pipes", "wire", "cord", "fishing", "flag", "towel", "bys", "by",
                                   "pass", "sweeteners", "long", "slow", "low", "deep", "heavy", "giant", "huge",
                                   "wood", "ruler", "paddle", "racquet", "sword", "pole", "rod", "baseball",
                                   "big", "underwater", "transition", "impact", "hit", "thud", "crack", "cloth"],
    "vs_cloth": DESIGNED + _OTHER + ["metal", "glass", "bell", "flag", "tent", "sail", "parachute", "bed", "sheet",
                                     "sheets", "blanket", "towel", "curtain", "tear", "tearing", "rip", "ripping",
                                     "zipper", "velcro", "wash", "washing", "laundry", "dryer", "sewing", "scissors",
                                     "leather", "backpack", "umbrella", "hanger", "footsteps", "walk", "walking",
                                     "run", "running", "wind", "long", "body fall", "drop", "drops"],
    "vs_ring": DESIGNED + _OTHER + ["church", "clock", "tower", "alarm", "doorbell", "bicycle", "school", "cow",
                                    "sleigh", "jingle", "christmas", "santa", "cash", "register", "elevator",
                                    "telephone", "ringtone", "notification", "win", "winner", "bonus", "coin",
                                    "coins", "slot", "casino", "boxing", "ship", "buoy", "train", "crossing",
                                    "service", "desk", "hotel", "reception", "dinner", "cat", "collar", "wind",
                                    "windchime", "windchimes", "chimes", "break", "breaking", "shatter", "smash",
                                    "bottle", "bottles", "clink", "toast", "ice", "pour", "wine", "champagne",
                                    "marimba", "xylophone", "vibraphone", "glockenspiel", "melody", "song",
                                    "phrase", "arpeggio", "chord", "scale", "loop", "rhythm", "riff", "notes",
                                    "sword", "anvil", "hammer", "pipe", "pan", "pot", "lid", "sink", "spoon",
                                    "fork", "cutlery", "large", "huge", "giant", "big", "deep", "low", "gong",
                                    "horror", "dark", "reverse", "reversed", "key", "keys", "clink", "clinks",
                                    "clinking", "jangle", "keychain"],
}
NOT = {
    "vs_body": ["water", "fire", "ice", "metal"],
    "vs_air": ["water", "fire", "ice", "metal"],
    "vs_cloth": ["water", "fire", "ice", "metal"],
    "vs_ring": ["water", "fire", "ice"],
}
# (a fingertip on bone is a hard dry transient, which CLAP also hears as a gunshot; the titles rule that out)
DROP_NEG = {"vs_body": ["a gunshot"]}
GENERIC = {"vs_body": "the sound of sharp dry finger strikes snapping on a body and a small bell ringing"}

SLOTS = {
    # the body technique
    "vs.whip": ("whoosh", "vs_air", "a thin fast swish of a hand whipping through the air",
                {"noise": 0.15, "len": (0.08, 1.0), "first": True}),
    "vs.sweep": ("whoosh", "vs_air", "a quick whoosh of an arm sweeping low through the air",
                 {"noise": 0.15, "len": (0.15, 1.4)}),
    "vs.tick": ("impact", "vs_body", "a dry sharp snap of fingertips striking skin",
                {"noise": 0.15, "events": 3, "len": (0.04, 0.9), "first": True}),
    "vs.snap": ("impact", "vs_body", "a hard sharp slap cracking on a body",
                {"noise": 0.15, "events": 3, "len": (0.05, 1.2)}),
    "vs.sleeve": ("cast", "vs_cloth", "a quick snap of a cloth sleeve as an arm is thrown",
                  {"len": (0.08, 1.5), "events": 6, "noise": 0.3}),
    # the style's own: the point rings
    "vs.ring": ("impact", "vs_ring", "a single short high clear ring of a small bell",
                {"noise": 0.2, "events": 2, "len": (0.15, 4.0), "takes": 2}),
    "vs.bowl": ("tail", "vs_ring", "a metal bowl struck once and ringing on in a long clear note",
                {"noise": 0.3, "events": 2, "len": (1.2, 12.0), "takes": 2, "need": ["bell", "bowl"]}),
}


def _hit(slot, vol=1.0, pitch=1.0, span=None, delay=0.0):
    """A hit layer (kit.H), cut after `span` seconds."""
    layer = H(slot, vol, pitch, delay)
    layer["span"] = span
    return layer


def _level(r, scale):
    """Every layer of a recipe at `scale`: the balance stays as written, the scale (FIT below) keeps its offline mix
    (tools/sound_ear.py render: every option, game timing and levels) at a loud peak under 1.0."""
    for part in ("cast", "hit"):
        for layer in r.get(part) or []:
            layer["vol"] = round(layer["vol"] * scale, 3)
    return r


# ------------------------------------------------------------------ the recipes (2026-11-12)
# Locked to src/client/Styles/VitalStrike.luau and the style's own clips (art/anim/c_style_vital_strike.py). Three
# roles meet on the contact frame: the hand's thin whip of air peaking on Hit, the dry tick of the fingers on the
# body, and the point's ring. The chain's rings climb a step a strike.
RECIPES = {}
# the chain: left two-finger jab, right spear hand, left spear hand (Hit 0.167 each)
for _i, _name, _p, _ring in ((1, "Two-finger jab", 1.1, 1.0), (2, "Right spear hand", 1.0, 1.12),
                             (3, "Left spear hand", 1.05, 1.26)):
    RECIPES[f"vital_strike.m1.{_i}"] = recipe(
        f"{_name} (M1 {_i})",
        cast=[L("vs.whip", "Hit", "peak", 0.7, _p)],
        hit=[_hit("vs.tick", 0.9, _p, 0.5), _hit("vs.ring", 0.4, _ring, 0.7, 0.01)])
# the finisher, the lunging thrust (Hit 0.233): the sleeve snaps in the draw, a longer whip, a harder snap on the
# body; the last point rings a step higher, and 0.18 s later, when the meridians join, every point answers together
RECIPES["vital_strike.m1.4"] = recipe(
    "Lunging thrust finisher (M1 4)",
    cast=[L("vs.sleeve", 0.04, "start", 0.4, 1.0, 0.18, 0.04),
          L("vs.whip", "Hit", "peak", 0.85, 0.85)],
    hit=[_hit("vs.snap", 0.95, 1.0, 0.7), _hit("vs.ring", 0.45, 1.5, 0.8, 0.01),
         _hit("vs.ring", 0.4, 1.5, 1.2, 0.18)])
# Z: the hand is pulled back (the sleeve, 0.03) through a short riser; the jab's whip peaks on Hit (0.30) with a
# second, higher one for the rings thrown open along the lance; the far end of the line bursts 0.2 s later (a ring).
# On a body: the tick, and the seal's ring, low and long (the cooldowns slowed)
RECIPES["point_jab"] = recipe(
    "Point Jab (Z)",
    cast=[L("vs.sleeve", 0.03, "start", 0.4, 1.0, 0.22, 0.05),
          L("ult.riser", "Hit", "end", 0.35),
          L("vs.whip", "Hit", "peak", 0.9, 0.9),
          L("vs.whip", "Hit+0.05", "peak", 0.45, 1.3, 0.15, 0.05),
          L("vs.ring", "Hit+0.2", "start", 0.4, 1.26, 1.0, 0.5)],
    hit=[_hit("vs.snap", 1.0, 1.1, 0.6), _hit("vs.bowl", 0.45, 1.0, 2.6, 0.02)])
# X: the arm winds up across the body (the sleeve) through a short riser; the low sweep's whoosh peaks on Hit
# (0.30) with a snap of the sleeve as the needles stab down along it; every needle answers 0.22 s later (a ring).
# On a body: the snap across the legs and a low ring
RECIPES["nerve_sweep"] = recipe(
    "Nerve Sweep (X)",
    cast=[L("vs.sleeve", 0.03, "start", 0.45, 0.9, 0.24, 0.05),
          L("ult.riser", "Hit", "end", 0.35),
          L("vs.sweep", "Hit", "peak", 0.95, 0.9),
          L("vs.sleeve", "Hit+0.05", "start", 0.4, 1.2, 0.2, 0.08),
          L("vs.ring", "Hit+0.22", "start", 0.3, 1.12, 1.0, 0.5)],
    hit=[_hit("vs.snap", 1.0, 0.95, 0.6), _hit("vs.ring", 0.28, 0.84, 1.2, 0.02)])
# C: both hands before the chest through the riser, the style's longest; the strike's whip peaks on Hit (0.30) with
# the tick on the body, and eight points light down it (a quick falling run of rings is one layer, pitched down).
# Then a quarter of a second with nothing in it. Then the lock: the one deep boom, the hardest snap, and the bowl's
# long ring held through the stun and on to about 2.8
RECIPES["meridian_lock"] = recipe(
    "Meridian Lock (C)",
    cast=[L("vs.sleeve", 0.03, "start", 0.45, 0.85, 0.24, 0.05),
          L("ult.riser", "Hit", "end", 0.5),
          L("vs.whip", "Hit", "peak", 0.9, 0.8),
          L("vs.sweep", "Hit+0.26", "peak", 0.6, 0.75, 0.5, 0.2),
          L("boom.heavy", "Hit+0.26", "start", 0.5),
          L("vs.bowl", "Hit+0.26", "start", 0.5, 0.84, 2.6, 1.4)],
    hit=[_hit("vs.tick", 0.9, 0.9, 0.5), _hit("vs.ring", 0.35, 1.5, 0.3, 0.03),
         _hit("vs.snap", 1.0, 0.85, 0.7, 0.26)])

# each recipe's level, measured on the offline mix (tools/sound_ear.py render: every option, every take): its
# loudest case lands at about 0.90
FIT = {
    "vital_strike.m1.1": 0.95,
    "vital_strike.m1.2": 0.94,
    "vital_strike.m1.3": 0.95,
    "vital_strike.m1.4": 0.97,
    "point_jab": 0.98,
    "nerve_sweep": 0.9,
    "meridian_lock": 0.84,
}
for _k, _s in FIT.items():
    _level(RECIPES[_k], _s)
