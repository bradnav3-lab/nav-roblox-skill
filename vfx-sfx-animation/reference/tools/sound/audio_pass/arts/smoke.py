"""Smoke (fire, phase): thick billowing smoke with embers in it. Real smoke makes almost no sound, so Smoke is
heard through what pushes it: pressurised air and steam (big pneumatic chuffs, hissing releases, a fire
extinguisher's blast), deep billowing rumbles, and the ember crackle inside. Never Flame's roaring whooshes and
never Gust's open wind: muffled, pressurised, hissing.

Library (2026-11-08): Giant Steam Chuff Air Burst (29 + 11 + 3), Air Chuff Hydraulic Pneumatic (10), Compressed Air
Bursts (5), Airy Hiss Burst (6), Medium Pressure Air Release (5), Rumble Deep Whomping Swells Light Crackle (6),
fire extinguisher, steam screech; embers from the fire library's crackles.
"""
from arts.common import DESIGNED
from kit import H, L, effect, recipe

GROUP = "Smoke"
ITEM = "smoke"
IDENTITY = "smoke"
LEVEL = {"gain": 1.3, "near": 16}

POOLS = {
    "smoke": ["steam chuff", "air chuff", "air burst", "steam burst", "steam hiss", "steam release", "steam vent",
              "pneumatic air", "compressed air", "pressure release", "air release", "fire extinguisher",
              "extinguisher", "smoke", "smoke bomb", "airy hiss", "hiss burst", "whomp", "deep whomp", "rumble swell",
              "whomping", "co2", "gas release", "aerosol hiss", "spray can hiss", "air hiss constant"],
    "smoke_ember": ["embers", "ember crackle", "smoldering", "fire crackle", "crackling fire", "burning embers",
                    "campfire", "fireplace crackle", "charcoal"],
}
SOURCE = {
    "smoke": ["steam", "chuff", "air burst", "air release", "air chuff", "pressure", "pneumatic", "compressed",
              "hiss", "smoke", "extinguish", "whomp", "co2", "gas release", "aerosol"],
    "smoke_ember": ["ember", "smolder", "smoulder", "crackl", "campfire", "fireplace", "charcoal", "burn", "fire",
                    "flame"],
}
DENY = {
    "smoke": DESIGNED + ["rattlesnake", "sand", "reversed", "backwards", "balloon", "white light", "flashback", "flashtone", "farts", "fart", "synth", "train", "locomotive", "piston", "pump", "bus", "brake", "brakes", "nail",
                         "grease", "scuba", "mouth", "snake", "spider", "creature", "tiger", "alligator", "cat",
                         "water", "wave", "surf", "splash", "metal", "metallic", "thunder", "lightning", "door",
                         "doors", "hose", "faucet", "paint", "hair", "termite", "acid",
                         "underwater", "bubble", "clunk", "tire", "acoustic", "ice", "glass",
                         "airy whomping"],  # (2026-11-10) Meteor's and River Serpent's whoosh family
    "smoke_ember": DESIGNED + ["water", "hose", "wood", "gear", "leaves", "beanstalk", "toxic", "lava", "splatty",
                               "window", "raincoat", "drizzle", "rock", "rocks", "dirt", "bone", "bones", "corn",
                               "thunder", "electric", "radio", "static", "vinyl", "record", "paper", "foil",
                               "plastic", "cellophane", "bubble", "fry", "bacon", "ice", "snow", "rock", "glass"],
}
# (CLAP hears any whoosh as flames and any thump as rocks: those negatives stay off whooshy or thumpy sources,
# whose titles already prove what they are)
NOT = {"smoke": ["metal", "ice"], "smoke_ember": ["water", "metal", "ice"]}
GENERIC = {"smoke": "the sound of steam hissing and pressurised air bursting"}

# an air chuff is as impulsive as a gunshot: the titles already ban guns, so that negative is dropped
DROP_NEG = {"smoke": ["a gunshot"]}

SLOTS = {
    # M1: a muffled pressurised whomp aligned by its peak to Hit, a soft hiss trailing, a thick puff on the target
    "smoke.m1.swish": ("whoosh", "smoke", "a quick short puff of pressurised air bursting out",
                       {"noise": 0.3, "events": 3, "len": (0.1, 2.0)}),
    "smoke.m1.tail": ("tail", "smoke", "a soft hiss of steam escaping and fading", {"noise": 0.4, "events": 4}),
    "smoke.m1.hit": ("impact", "smoke", "a thick burst of pressurised air thumping into a body",
                     {"noise": 0.15, "events": 3}),
    "smoke.m1.fin": ("impact", "smoke", "a big pneumatic chuff, a heavy blast of pressurised air",
                     {"noise": 0.15, "events": 3}),
    "smoke.ember": ("cast", "smoke_ember", "glowing embers crackling and popping softly", {"events": 12, "noise": 0.5}),
    # skills: the smoke cannon, the rolling dome, the choking fog, the ride
    "smoke.cannon": ("crash", "smoke", "a cannon blast of steam and smoke, a deep pressurised boom with a hiss",
                     {"noise": 0.3, "events": 5}),
    "smoke.dome": ("crash", "smoke", "a huge billowing whoosh of smoke rolling outward with a long hiss",
                   {"noise": 0.4, "events": 6}),
    "smoke.fog": ("after", "smoke", "a thick hissing fog spreading with a low rumble"),
    "smoke.ride": ("loop", "smoke", "a soft steady hiss of steam and smoke rushing past"),
    # the ultimate: the titan rising on a deep billowing rumble, the smash, smoke and embers settling
    "smoke.titan.rise": ("cast", "smoke", "a deep billowing rumble swelling up like a huge cloud of smoke rising",
                         {"noise": 0.5}),
    "smoke.titan.smash": ("crash", "smoke", "a huge deep pressurised whomp, a giant chuff of steam slamming down",
                          {"noise": 0.4, "events": 6, "len": (0.3, 12.0)}),
    "smoke.settle": ("after", "smoke", "smoke settling with a long soft hiss of steam"),
    # (2026-11-10, phase 2) anything drawn back in (the fist's charge, the ride pulling back together, the phase, the
    # titan's inhale before its blow), and the titan's breath (its rising groan and the last one as its eyes go out)
    "smoke.suck": ("whoosh", "smoke", "a quick inward suck of air, a hiss drawn backward",
                   {"noise": 0.4, "events": 4, "len": (0.15, 2.0)}),
    "smoke.breath": ("cast", "smoke", "a giant's deep slow breath, a long low airy groan of steam",
                     {"noise": 0.6, "events": 8}),
}

DRAFT = {
    "smoke.m1.1-3": [("smoke.m1.swish", "release", "peak", "pitches 1.04, 0.97, 1.08"),
                     ("smoke.m1.tail", "release", "start", "vol 0.35, span 0.5"), ("smoke.m1.hit", "impact", "start",
                     "")],
    "smoke.m1.4": [("smoke.m1.swish", "release", "peak", "pitch 0.88"), ("smoke.ember", "release", "start",
                   "span 1.0"), ("smoke.m1.fin", "impact", "start", ""), ("boom.heavy", "impact", "start", "0.35")],
    "smoke_fist": [("smoke.m1.swish", "release", "peak", "two punches, pitches 1.0 and 0.9"),
                   ("smoke.cannon", "release", "start", "the cannon puff, span 1.2"),
                   ("smoke.m1.hit", "impact", "start", "")],
    "smoke_screen": [("smoke.dome", "release", "start", "span 2.5, fade 1.0"),
                     ("smoke.fog", "aftermath", "start", "span 3, fade 1.5")],
    "choking_fog": [("smoke.m1.tail", "charge", "start", "a hiss gathering"), ("smoke.fog", "release", "start",
                    "span 4, fade 1.5"), ("smoke.m1.hit", "pulse", "start", "vol 0.5 per pulse"),
                    ("smoke.ember", "pulse", "start", "vol 0.4")],
    "smog_titan": [("smoke.titan.rise", "charge", "end", "the titan rising, the riser"),
                   ("smoke.titan.smash", "release", "start", "span 3"), ("ult.boom", "release", "start", "0.75"),
                   ("smoke.settle", "aftermath", "start", "span 5, fade 2")],
    "smoke_ride": [("smoke.m1.fin", "release", "start", "the take-off chuff, vol 0.7"),
                   ("smoke.ride", "loop-start", "", "loop seconds 0: the flight's duration")],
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


# ------------------------------------------------------------------ phase 2: the recipes (2026-11-10)
# Locked to src/client/Arts/Smoke.luau (the effects the owner approved): M1 contact on Hit (0.167, the kick 0.233);
# Smoke Fist's charge 0 to 0.30, the haymaker's arc 0.14 to 0.52, blast one 0.30, blast two 0.40, the far end bursting
# 0.50, smoke curling to ~3.4; Smoke Screen's coil 0 to 0.30, the dome 0.30, holding 0.45 to 2.45, thinning to ~5.5;
# Choking Fog's seep 0 to 0.30, the bank 0.30, tendrils from 0.32, coughs on 0.30/0.50/0.70 and the big one on 0.90,
# the carpet to 2.9 and the thinning to ~6.5; Smog Titan's charge 0 to 1.0, the titan rising 0.12, its core 0.42, its
# eyes 0.50, the fist pulled back 0.92, smashes 1.00 and 1.20, the crash 1.40, the smog to ~6.5 (the eyes out ~2.6);
# Smoke Ride's burst on Move (0.30), the 4 s ride, the body back at 4.30; the phase (0.34 s). Roles as the sword's: a
# puff of pressurised air peaking on the release, a hiss of smoke curling after, a thick burst of air on the body;
# embers crackling in it; boom.heavy only under the finisher, the far-end burst, the screen's burst and the titan's
# second smash and crash, ult.boom once (the titan's first smash). Never fire roars, never water.
RECIPES = {}
for _i, _p in ((1, 1.12), (2, 1.02), (3, 0.94)):
    RECIPES[f"smoke.m1.{_i}"] = recipe(
        f"Smoke punch {_i} (M1 {_i})",
        cast=[L("smoke.m1.tail", 0.0, "start", 0.2, _p + 0.1, 0.15, 0.05),
              L("smoke.m1.swish", "Hit", "peak", 0.7, _p, 0.4),
              L("smoke.ember", "Hit+0.01", "start", 0.25, 1.2, 0.3, 0.15),
              L("smoke.m1.tail", "Hit+0.13", "start", 0.25, _p, 0.8, 0.5)],
        hit=[_hit("smoke.m1.hit", 0.8, _p, 0.45)])
# the kick: a deeper puff, the cannon's bigger burst, embers popping; smoke rolling and hissing after; on the body a
# big chuff and the one deep thump
RECIPES["smoke.m1.4"] = recipe(
    "Smoke kick (M1 4)",
    cast=[L("smoke.m1.tail", 0.0, "start", 0.25, 1.1, 0.2, 0.05),
          L("smoke.m1.swish", "Hit", "peak", 0.7, 0.86, 0.4),
          L("smoke.cannon", "Hit+0.01", "start", 0.55, 0.95, 0.7, 0.3),
          L("smoke.ember", "Hit+0.03", "start", 0.3, 1.1, 0.5, 0.3),
          L("smoke.settle", "Hit+0.12", "start", 0.35, 1.0, 2.0, 1.2)],
    hit=[_hit("smoke.m1.fin", 0.8, 1.0, 0.5), H("boom.heavy", 0.3)])
# Z: a breathy suck into the fist with embers crackling (0 to 0.30); the haymaker's billowing whoosh cresting just
# before blast one; blast one (0.30) a cannon whump; blast two (0.40) a deeper whump with a roar of steam sweeping off
# to the right; the far end bursts (0.50) under the deep boom; smoke hissing and embers ticking to ~3.4
RECIPES["smoke_fist"] = recipe(
    "Smoke Fist (Z)",
    cast=[L("smoke.suck", 0.0, "start", 0.4, 1.2, 0.3, 0.08),
          L("smoke.ember", 0.02, "start", 0.25, 1.0, 0.5, 0.2),
          L("smoke.dome", "Hit-0.03", "peak", 0.45, 1.05, 2.4),
          L("smoke.cannon", "Hit", "start", 0.8, 1.0, 0.8, 0.3),
          L("smoke.m1.fin", "Hit+0.1", "start", 0.7, 0.85, 0.6, 0.25),
          L("smoke.breath", "Hit+0.1", "start", 0.45, 1.1, 0.9, 0.45),
          L("boom.heavy", "Hit+0.2", "start", 0.35),
          L("smoke.settle", "Hit+0.3", "start", 0.4, 0.95, 2.8, 1.6),
          L("smoke.ember", "Hit+0.35", "start", 0.3, 0.9, 2.6, 1.6)],
    hit=[_hit("smoke.m1.hit", 0.5, 0.95, 0.45)])
# X: the smoke coiling up, an intake of air, embers (0 to 0.30); the burst (0.30): a huge soft whoomph of air, the
# deep boom, the dome rolling out in a swelling roar; inside the dome a low churning bed of steam to 2.5; the smoke
# thinning in a soft hiss with the odd ember to ~5.5
RECIPES["smoke_screen"] = recipe(
    "Smoke Screen (X)",
    cast=[L("smoke.suck", 0.0, "start", 0.4, 1.0, 0.3, 0.06),
          L("smoke.ember", 0.03, "start", 0.25, 1.0, 0.3, 0.1),
          L("smoke.m1.fin", "Hit", "start", 0.75, 0.75, 0.6, 0.25),
          L("boom.heavy", "Hit", "start", 0.4),
          L("smoke.dome", "Hit+0.02", "start", 0.6, 0.9, 2.2, 1.0),
          L("smoke.settle", 2.45, "start", 0.4, 0.9, 3.0, 2.0),
          L("smoke.ember", 2.5, "start", 0.25, 0.85, 2.8, 2.0)],
    loop=("smoke.fog", "Hit", 2.2),
    hit=[_hit("smoke.m1.hit", 0.55, 0.85, 0.5)])
# C: a low creeping hiss at the aim, embers, a breathy gather in the palm (0 to 0.30); the sweep's long airy whoosh
# cresting on Hit and the bank flooding out in a rolling whump; the choking bed of steam to 3.0; the tendrils rising
# in a breathy swirl from 0.32; a sputtering cough on each light pulse (0.30, 0.50, 0.70) and the big hacking one on
# 0.90 with a heavier whump; faint hiss and embers thinning to ~6.5
RECIPES["choking_fog"] = recipe(
    "Choking Fog (C)",
    cast=[L("smoke.m1.tail", 0.0, "start", 0.3, 0.85, 0.3, 0.08),
          L("smoke.ember", 0.03, "start", 0.2, 1.0, 0.3, 0.1),
          L("smoke.suck", 0.05, "start", 0.3, 1.3, 0.25, 0.06),
          L("smoke.dome", "Hit", "peak", 0.55, 1.0, 2.4),
          L("smoke.titan.smash", "Hit+0.12", "peak", 0.7, 0.9, 1.4, 0.6),
          L("smoke.breath", 0.32, "start", 0.3, 1.2, 1.2, 0.5),
          L("smoke.m1.swish", "Hit", "start", 0.6, 1.05, 0.35, 0.1),
          L("smoke.m1.swish", "Hit+0.2", "start", 0.6, 0.95, 0.35, 0.1),
          L("smoke.m1.swish", "Hit+0.4", "start", 0.65, 1.0, 0.35, 0.1),
          L("smoke.m1.fin", "Hit+0.6", "start", 0.7, 0.85, 0.6, 0.2),
          L("smoke.cannon", "Hit+0.6", "start", 0.45, 0.9, 0.8, 0.3),
          L("smoke.settle", "Hit+2.7", "start", 0.35, 0.85, 3.5, 2.2),
          L("smoke.ember", "Hit+2.75", "start", 0.2, 0.9, 3.0, 2.0)],
    loop=("smoke.fog", "Hit", 2.7),
    hit=[_hit("smoke.m1.hit", 0.4, 1.0, 0.35)])
# V: the smoke roaring up into the raised fist (0 to 0.90, cut there for the split second of near-silence); the titan
# rising on a giant's groan of steam (0.12); its core igniting in a deep thump and a crackle (0.42); its eyes opening
# in a low huff (0.50); the fist pulled back on a deep inhale into 0.95; smash one (1.00) the one deep boom with the
# smoke blasting out in a rolling roar and embers spraying; smash two (1.20) a heavy boom a step higher with a cannon
# of smoke; the crash (1.40) the deepest boom, the body's whump and a massive rolling roar; the smog rumbling and
# hissing with embers to ~6.5 and a last low groan as the eyes go out (~2.6)
RECIPES["smog_titan"] = recipe(
    "Smog Titan (V, ultimate)",
    cast=[L("smoke.titan.rise", 0.0, "start", 0.7, 0.85, 0.9, 0.15),
          L("smoke.breath", 0.12, "start", 0.6, 0.75, 0.85, 0.2),
          L("smoke.m1.hit", 0.42, "peak", 0.55, 0.8, 0.6),
          L("smoke.ember", 0.42, "start", 0.35, 1.0, 0.45, 0.15),
          L("smoke.m1.fin", 0.5, "start", 0.4, 0.65, 0.4, 0.15),
          L("smoke.suck", "Hit-0.05", "end", 0.5, 1.0),
          L("ult.boom", "Hit", "start", 0.8),
          L("smoke.titan.smash", "Hit", "start", 0.7, 0.9, 1.4, 0.6),
          L("smoke.ember", "Hit+0.02", "start", 0.4, 1.1, 0.6, 0.3),
          L("boom.heavy", "Hit+0.2", "start", 0.5, 1.1),
          L("smoke.cannon", "Hit+0.2", "start", 0.55, 0.9, 1.0, 0.4),
          L("boom.heavy", "Hit+0.4", "start", 0.45, 0.8),
          L("smoke.titan.smash", "Hit+0.4", "start", 0.75, 0.75, 2.2, 1.0),
          L("smoke.fog", "Hit+0.8", "start", 0.45, 0.8, 5.0, 2.5),
          L("smoke.ember", "Hit+0.6", "start", 0.3, 0.9, 4.5, 2.0),
          L("smoke.breath", 2.4, "start", 0.35, 0.6, 1.0, 0.6)],
    hit=[_hit("smoke.m1.hit", 0.45, 0.8, 0.5)])
# F: the body hissing into smoke (0 to 0.30); it bursts into smoke on Move (0.30): a soft heavy whump and a swirl of
# air; the rolling cloud's steam rushing for the 4 s ride; at 4.30 the smoke sucked back in and a puff; a little hiss
# and crackle fading
RECIPES["smoke_ride"] = recipe(
    "Smoke Ride (F)",
    cast=[L("smoke.m1.tail", 0.0, "start", 0.3, 1.1, 0.3, 0.06),
          L("smoke.ember", 0.02, "start", 0.2, 1.0, 0.3, 0.1),
          L("smoke.m1.fin", "Move", "start", 0.75, 0.85, 0.5, 0.2),
          L("smoke.dome", "Move+0.02", "start", 0.4, 1.1, 0.8, 0.4),
          L("smoke.suck", "Move+4.0", "end", 0.5, 1.2),
          L("smoke.m1.swish", "Move+4.02", "peak", 0.5, 1.0, 0.4),
          L("smoke.m1.tail", "Move+4.1", "start", 0.25, 1.0, 1.2, 0.8),
          L("smoke.ember", "Move+4.12", "start", 0.2, 1.0, 1.2, 0.8)],
    loop=("smoke.ride", "Move", 4.0))
# the server's phase (a blow passing through the Smoke user, 0.34 s): a hollow puff of air with no thud as the body
# breaks apart, a quick inhale as the smoke is drawn back (0.18), a soft puff as it is solid again (0.34)
EFFECTS = {
    "phase": effect("Smoke: the body dissolving into smoke", [
        L("smoke.m1.fin", 0.0, "start", 0.45, 0.8, 0.35, 0.12),
        L("smoke.m1.tail", 0.02, "start", 0.3, 1.0, 0.3, 0.15),
        L("smoke.suck", 0.18, "start", 0.45, 1.5, 0.16, 0.04),
        L("smoke.m1.swish", 0.34, "start", 0.4, 1.2, 0.25, 0.1)]),
}

# each recipe's level (_level): its render peak at the target, no variant draw far past 1.0 (scratch tool fit.py)
FIT = {
    'smoke.m1.1': 1.046,
    'smoke.m1.2': 1.02,
    'smoke.m1.3': 1.058,
    'smoke.m1.4': 0.887,
    'smoke_fist': 0.894,
    'smoke_screen': 1.017,
    'choking_fog': 0.891,
    'smog_titan': 0.845,
    'smoke_ride': 1.472,
    'phase': 2.072,
}
for _k, _s in FIT.items():
    _level(RECIPES[_k] if _k in RECIPES else EFFECTS[_k], _s)
