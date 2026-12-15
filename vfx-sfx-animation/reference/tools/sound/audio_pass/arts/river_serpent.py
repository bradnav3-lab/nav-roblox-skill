"""River Serpent (water, Pact): a river that moves like a snake. Rushing river water and currents (not Tide's
splashes), water serpents lunging, a whirlpool draining; the form is a great serpent of water: it erupts out of a
geyser with a creature's roar, its wet body whooshes through the air, it hisses on its attacks, and collapses back
into a falling river when it ends. An animal or creature roar and hiss is allowed for the form (brief section 5).

Library (2026-11-08): River Water, Stream Small River, Whirlpool Flowing, Water Gush, geysers; creatures: Creature
Roar Constant Deep Throaty Growls, Creature Mix Giant Crab Monster Roar Growl, Lion Roar Short Blast Attack, Hissing
Alligator, Tiger Snake-Like Hisses, Snake Hiss, Snake Rattle Hiss.
"""
from arts.common import DESIGNED
from kit import H, L, effect, recipe

GROUP = "River Serpent"
ITEM = "river_serpent"
IDENTITY = "serpent"
LEVEL = {"gain": 1.3, "near": 16}

POOLS = {
    "serpent": ["river", "river water", "stream", "creek", "rapids", "whirlpool", "water gush", "water rush",
                "water swirl", "water flow", "drain", "geyser", "water surge", "torrent", "water lunge",
                "water whoosh", "water stream", "rushing water", "water jet", "fountain", "water splash",
                "big splash", "water impact", "water burst", "water slap", "splash", "water surge"],
    "serpent_creature": ["creature roar", "monster roar", "creature growl", "snake hiss", "alligator hiss",
                         "hissing alligator", "tiger hiss", "crocodile", "lion roar", "beast roar", "dragon",
                         "sea monster", "creature hiss", "big cat roar", "bear roar", "shark bite", "piranha bite",
                         "creature bite"],
    "serpent_body": ["whoosh heavy", "big whoosh", "whoosh giant", "body whoosh", "heavy swish", "slow whoosh",
                     "whoosh rumble", "wet whoosh", "water whoosh by"],
}
SOURCE = {
    "serpent": ["river", "stream", "creek", "rapids", "whirlpool", "gush", "rush", "swirl", "flow", "drain",
                "geyser", "surge", "torrent", "fountain", "water", "splash"],
    "serpent_creature": ["roar", "hiss", "growl", "snarl", "creature", "monster", "snake", "alligator",
                         "crocodile", "serpent", "dragon", "beast", "lion", "tiger", "bear", "bite", "teeth",
                         "piranha"],
    "serpent_body": ["whoosh", "swoosh", "swish"],
}
DENY = {
    "serpent": DESIGNED + ["bathtub", "winding", "electric", "babbling", "hose", "faucet", "sink", "toilet", "bath", "tub", "kitchen",
                           "pipe", "pvc", "washer", "whirlpool washer", "1990", "fire", "rock", "mud", "rain",
                           "surf", "beach", "drip", "drips", "dripping", "bottle", "glass", "cup", "pour", "pouring",
                           "carafe", "teapot", "fish", "bubble", "bubbles", "underwater", "oars", "rowing", "boat", "kayak", "canoe",
                           "paddle", "puddle", "bathing", "logs", "boards"],
    "serpent_creature": [w for w in DESIGNED if w not in ("breath", "breathing")] + [
        "crab", "insect", "spider", "bug", "frog", "fly", "copter", "helicopter", "elephant", "pig", "cow", "goat",
        "chicken", "duck", "goose", "geese", "seal", "whale", "dolphin", "tired", "cub", "baby", "kitten", "puppy",
        "footsteps", "wailing", "screech", "screechy", "shriek", "shrieks", "ghastly", "squawk", "gate", "creaks",
        "thunder", "searing", "blast", "synth", "robot", "laughing", "snore", "eating", "chewing", "reel",
        "fishing", "sandwich", "bagel", "apple", "cracker", "cube", "food", "chips", "cereal"],
    "serpent_body": DESIGNED + ["fire", "flame", "sword", "blade", "knife", "rope", "whip", "stick", "rod", "dowel",
                                "bamboo", "ruler", "wood", "cloth", "robe", "fabric", "cape", "flag", "fan", "metal",
                                "sci", "fi", "electric", "car", "shark", "fingers", "lung", "punch", "punches"],
}
# (2026-11-10) every Art owns its sources: the Giant Splash and the Splash Deep Thunking Impact are Tempest's (sea
# splashes; River Serpent is rushing river water), the fast rumbling and airy whomping pass-bys are Meteor's
DENY["serpent"] = DENY["serpent"] + ["giant splash", "splash deep thunking"]
DENY["serpent_body"] = DENY["serpent_body"] + ["whoosh fast rumbling", "airy whomping"]
UNBAN = {"serpent_creature": ["lion", "dinosaur"]}  # a beast's roar, for the form only
# (CLAP hears any whoosh as flames and any thump as rocks: those negatives stay off whooshy or thumpy sources,
# whose titles already prove what they are)
NOT = {"serpent": ["fire", "earth", "metal", "ice"], "serpent_creature": ["metal", "ice"],
       "serpent_body": ["metal", "ice"]}
GENERIC = {"serpent": "the sound of a river rushing and swirling",
           "creature": "the sound of a huge monster roaring"}

SLOTS = {
    # M1: a fast rush of river water aligned by its peak to Hit, water streaming off, a slap of river water
    "serpent.m1.swish": ("whoosh", "serpent_body", "a fast heavy whoosh of a big body lunging past",
                         {"noise": 0.2, "events": 3}),
    "serpent.m1.tail": ("cast", "serpent", "a stream of water rushing and trailing away", {"noise": 0.5, "events": 6}),
    "serpent.m1.hit": ("impact", "serpent", "a heavy surge of river water striking a body",
                       {"noise": 0.2, "events": 3}),
    "serpent.m1.fin": ("impact", "serpent", "a huge gush of water slamming down with force",
                       {"noise": 0.4, "events": 5, "len": (0.1, 3.3),
                        "need": ["splash", "burst", "gush", "impact", "slap", "geyser"]}),
    # skills: the serpent lunge, the coil volley's flight and burst, the whirlpool
    "serpent.lunge": ("whoosh", "serpent_body", "a huge powerful whoosh of something lunging forward",
                      {"noise": 0.3, "events": 4}),
    "serpent.coil.travel": ("loop", "serpent", "a fast stream of rushing river water"),
    "serpent.coil.burst": ("impact", "serpent", "a jet of water bursting apart on impact", {"noise": 0.3, "events": 4}),
    "serpent.whirl": ("after", "serpent", "a whirlpool swirling and draining with rushing water"),
    "serpent.swim": ("loop", "serpent", "a river flowing fast, steady rushing water"),
    # the form: the geyser it bursts out of, its roar, its body, its hiss on attacks, its jaws snapping shut at the
    # end of each lunge (2026-11-10: a real bite, pitched down for the size), the collapse back to water
    "serpent.form.charge": ("cast", "serpent", "water rising and swirling faster and faster, a river surging up",
                            {"noise": 0.6}),
    "serpent.form.erupt": ("crash", "serpent", "a geyser erupting, a huge column of water gushing up",
                           {"noise": 0.5, "events": 6}),
    "serpent.form.roar": ("crash", "serpent_creature", "a huge monster roaring, a deep throaty creature roar",
                          {"noise": 0.4, "events": 5}),
    "serpent.form.hiss": ("impact", "serpent_creature", "a giant snake hissing sharply", {"noise": 0.5, "events": 4}),
    "serpent.form.snap": ("impact", "serpent_creature", "a big creature's jaws snapping shut, a sharp bite of teeth",
                          {"need": ["bite", "teeth"]}),
    "serpent.form.body": ("whoosh", "serpent_body", "a huge heavy body whooshing past through the air",
                          {"noise": 0.2, "events": 3}),
    "serpent.form.out": ("crash", "serpent", "a mass of water collapsing and pouring down in a heavy rush",
                         {"noise": 0.5, "events": 6}),
}

DRAFT = {
    "river_serpent.m1.1-3": [("serpent.m1.swish", "release", "peak", "pitches 1.04, 0.97, 1.08"),
                             ("serpent.m1.tail", "release", "start", "vol 0.35, span 0.5"),
                             ("serpent.m1.hit", "impact", "start", "")],
    "river_serpent.m1.4": [("serpent.m1.swish", "release", "peak", "pitch 0.9"), ("serpent.m1.tail", "release",
                           "start", "span 1.0"), ("serpent.m1.fin", "impact", "start", ""),
                           ("boom.heavy", "impact", "start", "0.3")],
    "serpent_dash": [("serpent.lunge", "release", "start", "the lunge (Move marker)"),
                     ("serpent.m1.fin", "impact", "start", "")],
    "coil_volley": [("serpent.m1.swish", "release", "peak", "one per coil, pitches 1.1, 1.0, 1.06, 0.95"),
                    ("serpent.coil.travel", "loop-start", "", "travel"), ("serpent.coil.burst", "impact", "start",
                    "shot end")],
    "whirlpool": [("serpent.form.charge", "charge", "start", "span 0.6"), ("serpent.whirl", "release", "start",
                  "span 4, fade 1.5"), ("serpent.m1.hit", "pulse", "start", "vol 0.5")],
    "serpent_form": [("serpent.form.charge", "charge", "end", "the riser"), ("serpent.form.erupt", "release",
                     "start", "span 2.5"), ("ult.boom", "release", "start", "0.7"),
                     ("serpent.form.roar", "effect:transform", "start", "the serpent bursts out roaring")],
    "serpent form attacks": [("serpent.form.body", "form", "peak", "under every move in form"),
                             ("serpent.form.hiss", "form", "start", "on Z and X in form, vol 0.6"),
                             ("serpent.form.snap", "form", "peak", "the jaws shutting after the lunge, M1s/Z/X/F")],
    "form_end": [("serpent.form.out", "effect:form_end", "start", "the serpent falls back into water, span 2.5")],
    "air_swim": [("serpent.lunge", "release", "start", "the take-off, vol 0.7"),
                 ("serpent.swim", "loop-start", "", "loop seconds 0: the flight's duration")],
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
# Locked to src/client/Arts/RiverSerpent.luau and PactForms (the effects the owner approved): M1 strikes on Hit (0.167,
# the finisher 0.233); Serpent Dash's spurts at 0.12 and 0.20, the lunge on Hit, the wake walls breaking at 0.35 and
# 0.44, the head biting into the ground at 0.62 (the dash's end 0.55 plus 0.07), water falling back to ~3 s; Coil
# Volley's four shots 0.30/0.42/0.54/0.66; Whirlpool's diver thrown at 0.08, the swirl from 0.05 to 2.9, pulses
# 0.30/0.50/0.70, the geyser on 0.90, the diver back under at 1.5; the transformation's charge 0 to 1.0, the burst on
# Hit 1.0, then the transform effect: the roar as it bursts up the geyser cresting toward the roar ring (1.55), the
# corkscrew down into the coil, rain at 1.95, the geyser falling at 2.25; the way out (V in the form, its form layers)
# coiling tighter into the collapse at 1.0 (the form_end effect); Air Swim's geyser on Hit and its 5 s swim. Roles as
# the sword's: a body lunging past peaking on the release, river water streaming after, a slap of river water on the
# body; the creature's roar and hiss only for the form; boom.heavy only under the finisher and the geysers, ult.boom
# once (the transformation). In form every strike and surge (M1s, Z, X, F: PactForms.onCast's "strike"/"surge") adds
# the serpent's lunge (its body whooshing past on Hit) and its jaws snapping shut: the jaw is widest at the lunge's
# reach (Hit+0.135, act length hitAt+0.65) and shuts as the head pulls back, so the bite lands at Hit+0.22 (a real
# teeth snap pitched down to the creature's size, each strike its own pitch). C rears up and roars instead.


def _bite(pitch, at="Hit+0.22", vol=0.6, wet=0.3):
    """The jaws snapping shut, wet: the teeth snap with a small slap of the water the jaws are made of (not on X,
    whose four coil landings already use the slap's sound up to the copy cap)."""
    return [L("serpent.form.snap", at, "peak", vol, pitch, 0.4)] + (
        [L("serpent.coil.burst", at, "start", wet, 1.15, 0.25, 0.08)] if wet else [])


_FORM = [L("serpent.form.body", "Hit", "peak", 0.5, 0.95, 1.3)] + _bite(0.55, vol=0.7)
RECIPES = {}
for _i, _p in ((1, 1.06), (2, 0.97), (3, 1.1)):
    RECIPES[f"river_serpent.m1.{_i}"] = recipe(
        f"Serpent strike {_i} (M1 {_i})",
        cast=[L("serpent.m1.swish", "Hit", "peak", 0.7, _p, 0.8),
              L("serpent.m1.tail", "Hit", "start", 0.3, _p, 0.6, 0.3)],
        hit=[H("serpent.m1.hit", 0.85, _p)],
        form=[L("serpent.form.body", "Hit", "peak", 0.35, 0.95 + 0.05 * _i, 1.3)] + _bite(round(0.6 * _p, 3), vol=0.55))
# two serpents strike together: the swish, the second one's slap just after, water streaming longer; the water burst
# and the one boom on the body
RECIPES["river_serpent.m1.4"] = recipe(
    "Serpent finisher (M1 4)",
    cast=[L("serpent.m1.swish", "Hit", "peak", 0.75, 0.9, 0.8),
          L("serpent.coil.burst", "Hit+0.02", "start", 0.5, 0.9, 0.3, 0.1),
          L("serpent.m1.tail", "Hit+0.05", "start", 0.35, 0.95, 0.9, 0.4)],
    hit=[_hit("serpent.m1.fin", 0.8, 1.0, 1.2), H("boom.heavy", 0.3)],
    form=_FORM)
# Z: the river wells up at the feet (0 to 0.3); the lunge on Hit (the body tearing forward, a gush kicked back off
# the start) with the torrent streaming past to 0.55; the wake walls slap at 0.35 and 0.44; the head bites into the
# ground at 0.62 (a heavy slap and a burst); water falls back to ~3 s
RECIPES["serpent_dash"] = recipe(
    "Serpent Dash (Z)",
    cast=[L("serpent.m1.tail", 0.0, "start", 0.4, 1.0, 0.3, 0.06),
          L("serpent.lunge", "Hit", "peak", 0.85, 1.0, 1.4),
          L("serpent.m1.fin", "Hit", "peak", 0.4, 1.15, 1.4, 0.2),
          L("serpent.swim", "Hit", "start", 0.4, 1.0, 0.3, 0.1),
          L("serpent.m1.hit", "Hit+0.05", "start", 0.35, 0.85, 0.35, 0.1),
          L("serpent.m1.hit", "Hit+0.14", "start", 0.35, 0.8, 0.35, 0.1),
          L("serpent.m1.fin", "Hit+0.32", "peak", 0.8, 0.95, 1.4, 0.5),
          L("serpent.coil.burst", "Hit+0.32", "start", 0.55, 0.85, 0.3, 0.1),
          L("serpent.m1.tail", "Hit+0.42", "start", 0.3, 1.0, 2.0, 1.0)],
    hit=[_hit("serpent.m1.hit", 0.8, 0.95, 0.5)],
    form=[L("serpent.form.body", "Hit", "peak", 0.55, 0.9, 1.3),
          L("serpent.form.hiss", "Hit", "start", 0.35, 1.0, 0.6, 0.2)]
    + _bite(0.52))  # the surge's bite, just ahead of the dash's own head biting the ground (0.62)
# X: four streams rise and coil round the body (0 to 0.3); four shots, each a liquid whoosh peaking on its release
# and pitched up, the last a heavier lunge; the volley's streaming water while they fly (one bed for the four); each
# lands in a slap and drips (short, so four landings never pile up)
RECIPES["coil_volley"] = recipe(
    "Coil Volley (X)",
    cast=[L("serpent.form.charge", 0.0, "start", 0.35, 1.0, 0.3, 0.06),
          L("serpent.m1.swish", "Hit", "peak", 0.6, 1.0, 0.8),
          L("serpent.m1.swish", "Hit+0.12", "peak", 0.6, 1.06, 0.8),
          L("serpent.m1.swish", "Hit+0.24", "peak", 0.6, 1.12, 0.8),
          L("serpent.lunge", "Hit+0.36", "peak", 0.65, 1.0, 1.4),
          L("serpent.coil.travel", "Hit+0.05", "start", 0.5, 1.0, 0.9, 0.3)],
    shot=[_hit("serpent.coil.burst", 0.75, 1.0, 0.3), _hit("serpent.m1.tail", 0.3, 1.0, 0.3, 0.05)],
    hit=[_hit("serpent.m1.hit", 0.65, 1.0, 0.3)],
    form=[L("serpent.form.body", "Hit", "peak", 0.5, 1.0, 1.3),
          L("serpent.form.hiss", "Hit", "start", 0.3, 1.05, 0.5, 0.2)]
    + _bite(0.6, "Hit+0.3", 0.5, wet=0))  # off the third coil's crest (0.54)
# C: the ground turns to river (0 to 0.3) with the swirl draining from 0.05 to 2.9; a serpent thrown high at 0.08; it
# dives head first into the heart on Hit (a deep plunge); slams at 0.5 and 0.7 (a step higher); the geyser on 0.9 (a
# burst and the one deep whoomp); it dives back under at 1.5; the geyser's rain and the pool settle to ~4 s
RECIPES["whirlpool"] = recipe(
    "Whirlpool (C)",
    cast=[L("serpent.form.charge", 0.0, "start", 0.35, 1.0, 0.3, 0.06),
          L("serpent.lunge", 0.08, "start", 0.4, 1.1, 0.4, 0.15),
          L("serpent.m1.fin", "Hit", "peak", 0.75, 0.9, 1.4, 0.4),
          L("serpent.coil.burst", "Hit+0.2", "start", 0.6, 0.95, 0.4, 0.1),
          L("serpent.coil.burst", "Hit+0.4", "start", 0.6, 1.05, 0.4, 0.1),
          L("serpent.m1.fin", "Hit+0.6", "peak", 0.85, 0.85, 1.4, 0.5),
          L("boom.heavy", "Hit+0.6", "start", 0.4),
          L("serpent.coil.burst", "Hit+1.2", "start", 0.55, 0.8, 0.4, 0.1),
          L("serpent.m1.tail", "Hit+0.85", "start", 0.3, 1.0, 3.0, 1.5)],
    loop=("serpent.whirl", 0.05, 2.85),
    hit=[_hit("serpent.m1.hit", 0.6, 0.95, 0.35)],
    form=[L("serpent.form.body", "Hit", "peak", 0.5, 0.85, 1.3), L("serpent.form.roar", "Hit", "peak", 0.4)])
# V (into the form): the water swallowing the caster rises (0 to 1.0) with crowns splashing at 0.25 and 0.55; on Hit
# the geyser bursts (a gush, the big crown splash) over the one deep boom (the transform effect brings the roar). V
# again in the form is the way out: its form layers coil the body tighter and faster into the collapse at 1.0
RECIPES["serpent_form"] = recipe(
    "Serpent Form (V, transform)",
    cast=[L("serpent.form.charge", "Hit", "end", 0.65, 1.0, 0.95),
          L("serpent.coil.burst", 0.25, "start", 0.3, 1.2, 0.3, 0.1),
          L("serpent.coil.burst", 0.55, "start", 0.35, 1.1, 0.3, 0.1),
          L("serpent.form.erupt", "Hit", "start", 0.9, 0.9, 2.5, 1.0),
          L("serpent.m1.fin", "Hit", "peak", 0.6, 0.8, 1.4, 0.4),
          L("ult.boom", "Hit", "start", 0.8)],
    form=[L("serpent.form.body", 0.3, "peak", 0.45, 0.9, 1.3),
          L("serpent.form.charge", "Hit", "end", 0.55, 1.1, 0.85)])
# F: water climbing the legs (0 to 0.3); the geyser bursts under the fighter on Hit (a gush and a rush upward); the
# river streaming alongside for the 5 s swim; at 5.3 it dives and bursts, and its body falls as rain
RECIPES["air_swim"] = recipe(
    "Air Swim (F)",
    cast=[L("serpent.m1.tail", 0.0, "start", 0.35, 1.0, 0.3, 0.06),
          L("serpent.m1.fin", "Hit", "peak", 0.8, 1.05, 1.4, 0.4),
          L("serpent.lunge", "Hit", "peak", 0.55, 1.15, 1.4),
          L("serpent.m1.fin", "Hit+5.0", "peak", 0.6, 1.1, 1.4, 0.4),
          L("serpent.m1.tail", "Hit+5.1", "start", 0.3, 1.0, 2.0, 1.0)],
    loop=("serpent.swim", "Hit", 0),
    form=[L("serpent.form.body", "Hit", "peak", 0.55, 0.9, 1.3)] + _bite(0.56, vol=0.5))
# the server's effects: the serpent bursting up the geyser roaring, the corkscrew down into the coil, rain off the
# geyser at 1.95 and the geyser falling at 2.25; the form ending (the body collapsing into falling streams: a wet crown
# slap, a boom, water pouring down); and the river streaming round it while the form lasts. The roar is placed at the
# effect's start (it fires ~1.02 into the cast): the roar takes crest 2.5-2.7 s into a 4 s region, past half its length,
# so the runtime starts them 2.0 s in, mid-roar at the burst, and the crest lands ~0.58 later, on the roar ring (1.55)
# (at 0.55 it landed at ~2.15).
EFFECTS = {
    "transform": effect("Serpent Form: the serpent bursts out", [
        L("serpent.form.roar", 0.0, "peak", 0.9, 1.0),
        L("serpent.form.body", 0.6, "peak", 0.5, 0.85, 1.3),
        L("serpent.m1.tail", 0.95, "start", 0.4, 1.0, 1.5, 0.8),
        L("serpent.form.out", 1.25, "start", 0.7, 1.0, 1.6, 0.8)]),
    "form_end": effect("Serpent Form: collapsing into water", [
        L("serpent.coil.burst", 0.0, "start", 0.7, 0.8, 0.4, 0.1),
        L("boom.heavy", 0.0, "start", 0.45),
        L("serpent.swim", 0.03, "start", 0.7, 1.0, 1.6, 0.8),
        L("serpent.m1.tail", 0.1, "start", 0.5, 1.0, 1.8, 0.8)]),
    "form_loop": effect("Serpent Form: the river round it while in form",
                        [L("serpent.swim", 0.0, "start", 0.35, 1.0, 4.0, 1.0)]),
}

# each recipe's level (_level): its render peak at the target, no variant draw far past 1.0 (scratch tool fit.py)
FIT = {
    'river_serpent.m1.1': 0.78,
    'river_serpent.m1.2': 0.849,
    'river_serpent.m1.3': 0.778,
    'river_serpent.m1.4': 0.923,
    'serpent_dash': 0.684,
    'coil_volley': 0.887,
    'whirlpool': 0.741,
    'serpent_form': 0.819,
    'air_swim': 0.815,
    'transform': 0.893,
    'form_end': 1.258,
    'form_loop': 2.587,
}
for _k, _s in FIT.items():
    _level(RECIPES[_k] if _k in RECIPES else EFFECTS[_k], _s)
