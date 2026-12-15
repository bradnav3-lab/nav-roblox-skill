"""Abyss (water, legendary): the deep, dark sea. Deep pressure and dark water, heard from under it: muffled
underwater impacts and explosions, implosions, slow heavy underwater rushes, glugging bubbles rising from far
down, hulls groaning and creaking under the pressure, a drain pulling everything down. Never Tide's splashes
above the surface and never Bubble's light pops: dark, heavy, muffled, enormous.

Library (2026-11-08): Underwater Impact(s) (93 new), Underwater Explosion, Underwater Shockwave, Hollow Rumble,
Bubble Whooshes Liquid Pass By, Water Glugs Deep Bubbles Come To Surface, Underwater Sheet Metal Bending Whining
Creak, Underwater Metal Halfway Submerged, Whirlpool Flowing, Drain Gurgle.
"""
from arts.common import DESIGNED
from kit import H, L, effect, recipe

GROUP = "Abyss"
ITEM = "abyss"
IDENTITY = "abyss"
LEVEL = {"gain": 1.3, "near": 16}

POOLS = {
    "abyss": ["underwater impact", "underwater impacts", "underwater explosion", "underwater shockwave",
              "underwater rumble", "underwater whoosh", "underwater boom", "underwater movement", "deep water",
              "water glugs", "deep bubbles", "underwater creak", "underwater metal", "submerged", "implosion",
              "drain gurgle", "drain", "whirlpool", "water pressure", "plunge", "dive underwater", "hollow rumble",
              "underwater ambience", "sink underwater"],
}
SOURCE = {"abyss": ["underwater", "submerg", "glug", "drain", "whirlpool", "implo", "plunge", "dive", "hollow",
                    "deep water", "deep bubble"]}
DENY = {
    "abyss": DESIGNED + ["bathtub", "garbage", "mixer", "synth", "magic", "fish", "whale", "dolphin", "seal", "shark", "creature", "monster",
                         "alien", "helicopter", "presence", "sink", "kitchen", "bath", "tub", "toilet", "septic",
                         "sewer", "faucet", "pipe", "pvc", "storm drain", "washer", "1990", "metal scrape",
                         "dragging", "coffee", "thermos", "plunger", "pool", "jacuzzi", "well", "diving board",
                         "swim", "swimming", "splash", "splashes", "surf", "wave", "waves", "rain", "boat",
                         "kayak", "canoe", "paddle", "fire", "rock", "wood", "glass", "bottle", "vase", "cup",
                         "wood", "door", "footsteps", "voice", "squeeze"],
}
# (2026-11-10) every Art owns its sources: Underwater Bubbles Med is Bubble's (Abyss keeps the Underwater Bubbles
# series and its Deeper Med takes)
DENY["abyss"] = DENY["abyss"] + ["underwater bubbles med"]
# (CLAP hears any whoosh as flames and any thump as rocks: those negatives stay off whooshy or thumpy sources,
# whose titles already prove what they are)
NOT = {"abyss": ["fire", "ice"]}
GENERIC = {"abyss": "the sound of deep dark water rumbling under the sea"}

SLOTS = {
    # M1: a dark heavy underwater rush aligned by its peak to Hit, deep bubbles glugging up, a muffled deep impact
    "abyss.m1.swish": ("whoosh", "abyss", "a heavy muffled rush of water moving deep underwater",
                       {"noise": 0.3, "events": 3}),
    "abyss.m1.tail": ("tail", "abyss", "deep bubbles glugging up to the surface", {"noise": 0.5, "events": 10}),
    "abyss.m1.hit": ("impact", "abyss", "a heavy muffled impact deep underwater", {"noise": 0.015, "events": 3}),
    "abyss.m1.fin": ("impact", "abyss", "a deep underwater explosion, a muffled heavy boom", {"noise": 0.3,
                     "events": 5, "len": (0.08, 4.5),
                     "need": ["underwater explosion", "underwater shockwave", "underwater impact"]}),
    "abyss.creak": ("tail", "abyss", "metal creaking and groaning under deep water pressure",
                    {"noise": 0.5, "events": 8, "not": ["fire", "ice"]}),
    # skills: the dark blade, the pressure orb compressing, flying and imploding, the undertow, the dive
    "abyss.slash": ("whoosh", "abyss", "a dark heavy surge of water sweeping past underwater",
                    {"noise": 0.3, "events": 4}),
    "abyss.orb.travel": ("loop", "abyss", "a deep rumbling underwater current with low gurgles"),
    "abyss.implode": ("impact", "abyss", "an underwater implosion, a deep crushing boom", {"noise": 0.3,
                      "events": 4, "need": ["underwater", "implo", "shockwave", "deep water"]}),
    "abyss.undertow": ("after", "abyss", "a deep whirlpool draining, gurgling and sucking down"),
    "abyss.dive": ("whoosh", "abyss", "plunging deep into water, a muffled rush going under",
                   {"noise": 0.3, "events": 4}),
    # the ultimate: the deep groaning, the leviathan's surge, the torrent while it travels, the deep settling
    "abyss.charge": ("cast", "abyss", "a deep underwater rumble growing, the pressure building and groaning",
                     {"noise": 0.6, "events": 20}),
    "abyss.maw": ("crash", "abyss", "a colossal underwater shockwave, a huge deep surge of water",
                  {"noise": 0.4, "events": 6}),
    "abyss.surge": ("loop", "abyss", "a massive dark torrent of water rumbling deep underwater",
                    {"need": ["underwater", "shockwave", "submerg", "deep water"]}),
    "abyss.after": ("after", "abyss", "deep underwater rumbling slowly fading with bubbles rising"),
}

DRAFT = {
    "abyss.m1.1-3": [("abyss.m1.swish", "release", "peak", "pitches 1.0, 0.92, 1.04 (low)"),
                     ("abyss.m1.tail", "release", "start", "vol 0.35, span 0.6"),
                     ("abyss.m1.hit", "impact", "start", "")],
    "abyss.m1.4": [("abyss.m1.swish", "release", "peak", "pitch 0.85"), ("abyss.creak", "release", "start",
                   "span 1.0"), ("abyss.m1.fin", "impact", "start", ""), ("boom.heavy", "impact", "start", "0.4")],
    "abyssal_slash": [("abyss.slash", "release", "peak", "two blades, pitches 1.0, 0.9"),
                      ("abyss.m1.hit", "impact", "start", "")],
    "pressure_orb": [("abyss.creak", "charge", "start", "compressing, span 0.6"), ("abyss.slash", "release", "peak",
                     "the throw"), ("abyss.orb.travel", "loop-start", "", "travel"),
                     ("abyss.implode", "impact", "start", "shot end")],
    "undertow_lock": [("abyss.undertow", "release", "start", "span 3.5, fade 1.2"),
                      ("abyss.m1.hit", "pulse", "start", "vol 0.6, the grip")],
    "leviathans_maw": [("abyss.charge", "charge", "end", "the riser"), ("abyss.maw", "release", "start",
                       "span 3"), ("ult.boom", "release", "start", "0.8"), ("abyss.surge", "loop-start", "",
                       "while the maw travels"), ("abyss.m1.fin", "pulse", "start", "vol 0.5"),
                       ("abyss.after", "aftermath", "start", "span 5, fade 2")],
    "deep_dive": [("abyss.dive", "release", "start", "going under"), ("abyss.m1.fin", "effect:blink", "start",
                  "the plunge where it left, vol 0.7")],
}
def _hit(slot, vol=1.0, pitch=1.0, span=None, delay=0.0):
    """A hit layer (kit.H), cut after `span` seconds: a move that lands many pulses keeps each impact short so they
    never pile up."""
    layer = H(slot, vol, pitch, delay)
    layer["span"] = span
    return layer


def _level(r, scale):
    """Every layer of a recipe (or an effect) at `scale`: the balance stays as written, the scale (FIT below) keeps
    its offline mix (tools/sound_ear.py render: every option, game timing and levels) at a loud peak under 1.0."""
    for part in ("cast", "hit", "shot", "form", "layers"):
        for layer in r.get(part) or []:
            layer["vol"] = round(layer["vol"] * scale, 3)
    return r


# ------------------------------------------------------------------ phase 2: the recipes (2026-11-09)
# Locked to src/client/Arts/Abyss.luau (the effect the owner approved): M1 bites on Hit (0.167, the finisher 0.233);
# Abyssal Slash's blades on its pulses 0.30/0.40, the X bursting at 0.43, the flying cuts bursting at 0.59/0.69;
# Pressure Orb's rings collapsing 0.08/0.16/0.24 and the launch on Hit, its implosion and detonation where the shot
# ends; Undertow Lock's pre-spurts 0.15 to 0.27, the whirlpool and tentacles on Hit, the slams on 0.50/0.70, the
# geyser at 0.82; Leviathan's Maw's eyes at 0.30, pre-spurts 0.70/0.82/0.92, the eruption on Hit 1.0, a jaw snap on
# every pulse (1.244 to 2.222), the dive at 2.37, the groan running back at 3.62; Deep Dive's plunge at 0.17 and
# surfacing at 0.42. Roles as the sword's: a heavy muffled rush peaking on the release, deep glugging bubbles after,
# the muffled impact on the body; pressure creaks for the build-ups (their groan peaks on the release); boom.heavy
# only under the finisher and the heavy blasts, ult.boom once (the maw's eruption).
RECIPES = {}
for _i, _p in ((1, 1.04), (2, 0.95), (3, 0.99)):
    RECIPES[f"abyss.m1.{_i}"] = recipe(
        f"Abyss bite {_i} (M1 {_i})",
        cast=[L("abyss.m1.swish", "Hit", "peak", 0.8, _p, 1.5),
              L("abyss.m1.tail", "Hit", "start", 0.3, _p, 0.6, 0.3)],
        hit=[H("abyss.m1.hit", 1.0, _p)])
# the finisher: the rush, a pressure groan swelling into the strike (its peak on Hit), the deep underwater blast and
# the one boom on the body
RECIPES["abyss.m1.4"] = recipe(
    "Abyss finisher (M1 4)",
    cast=[L("abyss.m1.swish", "Hit", "peak", 0.85, 0.85, 1.5),
          L("abyss.creak", "Hit", "peak", 0.35, 1.0)],
    hit=[H("abyss.m1.fin", 0.85), H("boom.heavy", 0.35)])
# Z: black water welling round the forearm (0 to 0.3); blade 1 peaks on Hit, blade 2 (lower, longer) on 0.40; the X
# bursts at 0.43 (a deep pressure whump peaking there); the flying cuts slap 14 out at 0.59 and 0.69; drips to 2.6
RECIPES["abyssal_slash"] = recipe(
    "Abyssal Slash (Z)",
    cast=[L("abyss.charge", 0.0, "start", 0.35, 1.0, 0.28, 0.05),
          L("abyss.slash", "Hit", "peak", 0.85, 1.0, 1.2),
          L("abyss.slash", "Hit+0.1", "peak", 0.85, 0.88, 1.4),
          L("abyss.implode", "Hit+0.13", "peak", 0.65, 0.9),
          L("abyss.dive", "Hit+0.29", "start", 0.7, 1.05, 0.6, 0.2),
          L("abyss.dive", "Hit+0.39", "start", 0.65, 0.95, 0.6, 0.2),
          L("abyss.m1.tail", "Hit+0.45", "start", 0.3, 1.0, 1.85, 0.9)],
    hit=[_hit("abyss.m1.hit", 0.85, 1.0, 0.9)])
# X: water sucked in from all round (0 to 0.3); the launch on Hit (a heavy rush forward, peaking on the release); the
# orb's churning roar while it flies; where it ends the shockwave detonates and the black pool bubbles after
RECIPES["pressure_orb"] = recipe(
    "Pressure Orb (X)",
    cast=[L("abyss.charge", 0.0, "start", 0.4, 1.0, 0.3, 0.05),
          L("abyss.slash", "Hit", "peak", 0.85, 0.85, 1.2)],
    travel="abyss.orb.travel",
    shot=[H("abyss.maw", 0.75, 1.05), _hit("abyss.after", 0.4, 1.0, 2.4, 0.25)],
    hit=[_hit("abyss.m1.hit", 0.55, 0.95, 0.8)])
# C: a hull groan from below swelling to the release, small wet bursts through the cracks (0.12); the whirlpool on Hit
# (draining and sucking down) with the tentacles bursting up; the slams on 0.50 and 0.70; the geyser roars up at 0.82
# with the boom; water falls back and bubbles to 3.2
RECIPES["undertow_lock"] = recipe(
    "Undertow Lock (C)",
    cast=[L("abyss.creak", "Hit", "peak", 0.4, 0.8),
          L("abyss.m1.tail", 0.12, "start", 0.35, 1.15, 0.2, 0.05),
          L("abyss.undertow", "Hit", "start", 0.65, 1.0, 1.1, 0.4),
          L("abyss.slash", "Hit", "peak", 0.65, 0.8, 1.2),
          L("abyss.m1.fin", "Hit+0.2", "peak", 0.55, 1.05, 1.4, 0.3),
          L("abyss.m1.fin", "Hit+0.4", "peak", 0.6, 0.92, 1.4, 0.3),
          L("abyss.maw", "Hit+0.52", "peak", 0.8, 1.15, 1.8, 0.8),
          L("boom.heavy", "Hit+0.52", "start", 0.4),
          L("abyss.after", "Hit+0.7", "start", 0.4, 1.0, 2.2, 1.0)],
    hit=[_hit("abyss.m1.hit", 0.5, 0.9, 0.6)])
# V: the lights go out (a burst of deep bubbles), a pressure groan building to the release (its peak on Hit), a low
# gurgle as the eyes open at 0.30, wet spurts out of the rift at 0.70/0.82/0.92; on Hit the massive eruption over the
# one deep boom; the torrent plows along the line while a jaw snap lands on every pulse (a bite and a muffled clamp in
# turn, each its own pitch); it dives
# at 2.37 in a mountain of water with a lesser boom; black rain and bubbles to ~7 s, and the groan running back along
# the trench peaks at 3.62
RECIPES["leviathans_maw"] = recipe(
    "Leviathan's Maw (V, ultimate)",
    cast=[L("abyss.charge", 0.0, "start", 0.4, 0.9, 0.5, 0.1),
          L("abyss.creak", "Hit", "peak", 0.55, 0.75),
          L("abyss.undertow", 0.3, "start", 0.35, 0.75, 0.7, 0.3),
          L("abyss.m1.tail", 0.7, "start", 0.4, 1.1, 0.25, 0.08),
          L("abyss.m1.tail", 0.82, "start", 0.45, 1.0, 0.25, 0.08),
          L("abyss.m1.tail", 0.92, "start", 0.5, 0.9, 0.25, 0.08),
          L("abyss.maw", "Hit", "peak", 0.95, 0.85, 3.0, 1.0),
          L("ult.boom", "Hit", "start", 0.8)]
    + [L("abyss.m1.hit" if n % 2 == 0 else "abyss.dive", f"Hit+{dt}", "peak", 0.6 if n % 2 == 0 else 0.8, p, 0.7,
         0.2) for n, (dt, p) in enumerate(((0.244, 1.0), (0.489, 0.92), (0.733, 1.06), (0.978, 0.95), (1.222, 0.85)))]
    + [L("abyss.m1.fin", "Hit+1.37", "peak", 0.85, 0.8, 2.0, 0.8),
       L("boom.heavy", "Hit+1.37", "start", 0.45),
       L("abyss.undertow", "Hit+1.45", "start", 0.5, 1.0, 4.5, 2.0),
       L("abyss.creak", "Hit+2.62", "peak", 0.4, 0.7)],
    loop=("abyss.surge", "Hit", 1.3),
    hit=[_hit("abyss.m1.fin", 0.3, 1.1, 0.35)])
# F: a dark pool gurgles open (0 to 0.17); the plunge at 0.17 (a deep muffled whoomp); the rush under the ground;
# the surfacing burst peaks at 0.42; both pools bubble to 2.2 (the blink effect plays the one it left)
RECIPES["deep_dive"] = recipe(
    "Deep Dive (F)",
    cast=[L("abyss.m1.tail", 0.0, "start", 0.4, 1.0, 0.2, 0.05),
          L("abyss.dive", "Hit-0.13", "start", 1.0, 0.9, 0.6, 0.15),
          L("abyss.slash", "Hit", "peak", 0.55, 1.2, 1.2),
          L("abyss.m1.fin", "Hit+0.12", "peak", 0.7, 1.15),
          L("abyss.after", "Hit+0.2", "start", 0.35, 1.0, 1.7, 0.8)])
# Deep Dive's blink: where the diver went under, water falls back and the pool bubbles
EFFECTS = {
    "blink": effect("Deep Dive: where it went under", [L("abyss.m1.tail", 0.0, "start", 0.45, 0.95, 1.5, 0.7)]),
}

# each recipe's level (_level), measured on the offline mix (tools/sound_ear.py render's own mix, every option, plus
# random variant draws): its peak lands at 0.86 for M1 strikes, 0.93 for finishers and skills, 0.96 for ultimates
# (0.6 to 0.8 for the small effects), and no draw of variants goes past about 1.07
FIT = {
    'abyss.m1.1': 0.947,
    'abyss.m1.2': 0.947,
    'abyss.m1.3': 0.947,
    'abyss.m1.4': 0.991,
    'abyssal_slash': 0.915,
    'pressure_orb': 0.951,
    'undertow_lock': 0.782,
    'leviathans_maw': 0.73,
    'deep_dive': 0.857,
    'blink': 2.564,
}
for _k, _s in FIT.items():
    _level(RECIPES[_k] if _k in RECIPES else EFFECTS[_k], _s)
