"""Meteor (earth, mythical): burning rock from a rift in the sky. Incoming roars and whooshes of flaming rock,
huge explosions that throw dirt and debris, earth-shaking impacts, debris raining down, and a gravity well's deep
pulling rumble. Never Stone's rock crashes on their own and never Flame's flames: Meteor is the explosion.

Library (2026-11-08): explosions (Dirt Explosion, Earthquake Explosion, Mortar Explosion, Power Explosions Big
Heavy Searing Boom, Avalanche Crashing, Earthquake Debris), incoming whooshes (Fireball Pass By, Rocket Flare Out,
Doppler Whooshes Crackly Airy Bursts, Whoosh Explosion), deep rumbles (Earthquake Deep Subterranean Booms, Hollow
Rumble).
"""
from arts.common import DESIGNED
from kit import H, L, recipe

GROUP = "Meteor"
ITEM = "meteor"
IDENTITY = "meteor"
LEVEL = {"gain": 1.3, "near": 16}

POOLS = {
    "meteor": ["dirt explosion", "earthquake explosion", "mortar explosion", "rock explosion", "big explosion",
               "explosion debris", "power explosions", "avalanche crash", "earth explosion", "ground explosion",
               "explosion rumble", "explosive boom", "detonation", "earthquake debris", "debris fall", "rubble fall",
               "rocks falling", "earthquake rumble", "subterranean boom", "deep rumble", "low rumble"],
    "meteor_fall": ["fireball pass by", "fireball whoosh", "rocket pass by", "rocket flare", "doppler whoosh",
                    "whoosh explosion", "incoming", "whoosh by heavy", "rumbling whoosh", "fly by fast",
                    "fireball by", "meteor"],
}
SOURCE = {
    "meteor": ["explosion", "explod", "explosive", "detonat", "blast", "debris", "rubble", "earthquake",
               "avalanche", "dirt", "boulder", "crater", "rock", "rumble", "subterranean"],
    "meteor_fall": ["fireball", "rocket", "whoosh", "pass by", "doppler", "fly by", "flyby", "flare", "incoming",
                    "meteor", "comet"],
}
DENY = {
    "meteor": DESIGNED + ["synth", "time", "warp", "camera", "shutter", "vehicle", "car", "truck", "gas", "fire",
                          "water", "splash", "glass", "wood", "metal", "metallic", "tank", "piano", "boxing", "ring",
                          "thunder", "lion", "underwater", "surf", "wave", "ice", "snow", "plastic", "paper",
                          "interior", "muffled", "hollow", "throb", "dinosaur", "footsteps", "door"],
    "meteor_fall": DESIGNED + ["time", "travel", "synth", "missile", "phasey", "rizzy", "buzzy", "shark", "animal", "super", "jet",
                               "spaceship", "space", "sci", "fi", "slam", "water", "cloth", "sword", "rope", "stick",
                               "fingers", "air fingers", "model", "amateur", "handle", "shell", "eject",
                               "aerobraking", "ice", "glass", "metal"],
}
NOT = {"meteor": ["water", "ice", "metal"], "meteor_fall": ["water", "ice", "metal"]}
GENERIC = {"meteor": "the sound of a huge explosion throwing up dirt and debris"}

SLOTS = {
    # M1: a heavy rumbling rock whoosh aligned by its peak to Hit, grit trickling, an explosive crunch on the target
    "meteor.m1.swish": ("whoosh", "meteor_fall", "a heavy burning rock whooshing past with a rumble",
                        {"noise": 0.2, "events": 3}),
    "meteor.m1.tail": ("cast", "meteor", "debris and grit trickling down after an impact", {"noise": 0.5,
                       "events": 8}),
    "meteor.m1.hit": ("impact", "meteor", "a rock slamming into the ground with a small explosive burst",
                      {"noise": 0.2, "events": 3}),
    "meteor.m1.fin": ("impact", "meteor", "an explosion of dirt and rock, a heavy blast", {"noise": 0.2, "events": 4}),
    # skills: the incoming rain of meteors, their impacts, the gravity well
    "meteor.incoming": ("whoosh", "meteor_fall", "a fireball roaring as it falls fast out of the sky",
                        {"noise": 0.3, "events": 3, "len": (0.3, 3.0)}),
    "meteor.impact": ("impact", "meteor", "a meteor crashing into the ground, a dirt explosion with debris",
                      {"noise": 0.3, "events": 4}),
    "meteor.gravity": ("after", "meteor", "a deep low rumble pulling and grinding, the ground shaking"),
    "meteor.crush": ("impact", "meteor", "a heavy crushing boom of the ground caving in", {"noise": 0.3,
                     "events": 4}),
    "meteor.orbit": ("loop", "meteor", "a deep constant rumble of rock grinding and roaring"),
    # the ultimate: a giant meteor roaring down, the mushroom-cloud explosion, debris raining after
    "meteor.charge": ("cast", "meteor_fall", "a huge fireball roaring louder and louder as it plunges down",
                      {"noise": 0.6}),
    "meteor.crash": ("crash", "meteor", "a gigantic explosion with a long rumbling roar and debris",
                     {"noise": 0.4, "events": 6}),
    "meteor.after": ("after", "meteor", "rocks and debris raining down after a huge explosion, rumbling"),
}

DRAFT = {
    "meteor.m1.1-3": [("meteor.m1.swish", "release", "peak", "pitches 1.04, 0.97, 1.08"),
                      ("meteor.m1.tail", "release", "start", "vol 0.35, span 0.5"),
                      ("meteor.m1.hit", "impact", "start", "")],
    "meteor.m1.4": [("meteor.m1.swish", "release", "peak", "pitch 0.88"), ("meteor.m1.tail", "release", "start",
                    "span 1.0"), ("meteor.m1.fin", "impact", "start", ""), ("boom.heavy", "impact", "start", "0.4")],
    "comet_fist": [("meteor.m1.swish", "release", "peak", "pitch 0.9"), ("meteor.impact", "impact", "start", ""),
                   ("boom.heavy", "impact", "start", "0.45")],
    "meteor_rain": [("meteor.incoming", "pulse-delay", "end", "each meteor's whoosh ends on its pulse"),
                    ("meteor.impact", "pulse", "start", "each its own pitch"), ("meteor.m1.tail", "aftermath",
                    "start", "span 1.5")],
    "gravity_well": [("meteor.gravity", "release", "start", "span 3.5, fade 1.2"),
                     ("meteor.crush", "pulse", "start", "vol 0.6, deeper each pulse")],
    "starfall": [("meteor.charge", "charge", "end", "the giant rock roaring down, the riser, ends at the delay"),
                 ("meteor.crash", "release+delay", "start", "span 4"), ("ult.boom", "release+delay", "start", "0.8"),
                 ("meteor.after", "aftermath", "start", "span 6, fade 2")],
    "orbit_rock": [("meteor.m1.fin", "release", "start", "the take-off, vol 0.6"),
                   ("meteor.orbit", "loop-start", "", "loop seconds 0")],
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
# Locked to src/client/Arts/Meteor.luau (the effect the owner approved): M1 contact on Hit (0.167, the finisher 0.233
# and its thrown chunk bursting 12 studs out 0.15 later); Comet Fist erupts at the tip on Hit 0.30; Meteor Rain's six
# meteors leave the rift `delay` (0.5) before each pulse and land on it (0.8 to 1.8, "Delay" is the first); Gravity
# Well holds the hole 0.30 to 1.55 (pulses 0.30/0.50/0.70) and bursts at 1.55; Starfall bursts through the sky on
# Hit 1.0, falls in frame to "Delay" (2.2, the ultimate punch), the mushroom at 2.4, debris for seconds; Orbit Rock
# lifts off on Hit and rides 5 s, cracking apart at 5.3. Roles as the sword's: the rock's incoming whoosh peaks on the
# release, a short grit tail, the explosion where it lands, each strike its own pitch, boom.heavy only under the
# finisher and the heavy blasts, ult.boom once (Starfall's impact).
RECIPES = {}
for _i, _p in ((1, 1.08), (2, 1.0)):
    RECIPES[f"meteor.m1.{_i}"] = recipe(
        f"Meteor fist {_i} (M1 {_i})",
        cast=[L("meteor.m1.swish", "Hit", "peak", 0.75, _p, 1.1),
              L("meteor.m1.tail", "Hit", "start", 0.35, _p, 0.5)],
        hit=[H("meteor.m1.hit", 0.8, _p)])
# the hammer lands low and cracks the ground 0.08 s after the hit (a crater at its point)
RECIPES["meteor.m1.3"] = recipe(
    "Meteor hammer (M1 3)",
    cast=[L("meteor.m1.swish", "Hit", "peak", 0.75, 0.92, 1.1),
          L("meteor.crush", "Hit+0.08", "start", 0.4, 1.05, 0.6)],
    hit=[H("meteor.m1.hit", 0.8, 0.92)])
# double palm and stamp: the stamp cracks the ground on Hit, the thrown chunk bursts 12 out 0.15 s later (the second,
# bigger transient) with a longer gravel tail; the one boom under the hit
RECIPES["meteor.m1.4"] = recipe(
    "Meteor finisher (M1 4)",
    cast=[L("meteor.m1.swish", "Hit", "peak", 0.8, 0.86, 1.1),
          L("meteor.impact", "Hit+0.15", "start", 0.6, 0.95, 1.3, 0.5),
          L("meteor.m1.tail", "Hit+0.2", "start", 0.4, 0.9, 1.3, 0.7)],
    hit=[H("meteor.m1.fin", 0.75), H("boom.heavy", 0.35)])
# Z: gravel grinding in round the fist (0 to 0.3), the air-tearing whoosh peaking on Hit as the meteor is driven
# into the ground 13 out and erupts there (the blast plays with or without a target), fragments pattering to 2.6
RECIPES["comet_fist"] = recipe(
    "Comet Fist (Z)",
    cast=[L("meteor.gravity", 0.0, "start", 0.4, 1.1, 0.32, 0.06),
          L("meteor.m1.swish", "Hit", "peak", 0.75, 0.88, 1.1),
          L("meteor.impact", "Hit", "start", 0.8, 1.0, 1.6, 0.6),
          L("meteor.m1.tail", "Hit+0.15", "start", 0.35, 1.0, 2.2, 1.0)],
    hit=[H("meteor.m1.hit", 0.55, 1.1), H("boom.heavy", 0.4)])
# X: the sky tears open (0 to 0.3), the rift cracks wide on Hit, then six meteors: each one's roar peaks on its
# landing (the roars alternate between the two incoming families, so no sound plays more than three copies at once,
# SoundController's cap is four) and its blast lands with it, each its own pitch; the last is the biggest with the boom under it; gravel
# settles to 4.2
_RAIN = ((0.0, 1.0), (0.2, 1.07), (0.4, 0.93), (0.6, 1.0), (0.8, 1.1))
RECIPES["meteor_rain"] = recipe(
    "Meteor Rain (X)",
    cast=[L("meteor.gravity", 0.0, "start", 0.45, 0.9, 0.35, 0.1),
          L("meteor.crush", "Hit", "start", 0.5, 0.8, 0.9, 0.4)]
    + [L("meteor.incoming" if n % 2 == 0 else "meteor.charge", f"Delay+{dt}" if dt else "Delay", "peak", 0.5, p, 1.5)
       for n, (dt, p) in enumerate(_RAIN)]
    + [L("meteor.impact", f"Delay+{dt}" if dt else "Delay", "start", 0.6, p, 0.5, 0.2) for dt, p in _RAIN]
    + [L("meteor.charge", "Delay+1.0", "peak", 0.55, 0.86, 1.5),
       L("meteor.impact", "Delay+1.0", "start", 0.8, 0.88, 1.6, 0.6),
       L("boom.heavy", "Delay+1.0", "start", 0.4),
       L("meteor.m1.tail", "Delay+1.1", "start", 0.35, 0.95, 2.3, 1.2)],
    hit=[_hit("meteor.m1.hit", 0.4, 1.1, 0.5)])
# C: space warps (0 to 0.3), the hole snaps open on Hit with an inward thoom, rock grinding in a spiral while it holds
# (to 1.45), a gravity thump on each later pulse (the third lower), the collapse at 1.55 (Hit+1.25) spits gravel,
# stones settle to 3.8
RECIPES["gravity_well"] = recipe(
    "Gravity Well (C)",
    cast=[L("meteor.gravity", 0.0, "start", 0.4, 0.8, 0.32, 0.06),
          L("meteor.crush", "Hit", "start", 0.65, 0.75, 0.9, 0.3),
          L("meteor.gravity", "Hit+0.05", "start", 0.5, 0.9, 1.15, 0.3),
          L("meteor.impact", "Hit+0.2", "start", 0.45, 0.85, 0.55, 0.2),
          L("meteor.impact", "Hit+0.4", "start", 0.5, 0.74, 0.55, 0.2),
          L("meteor.m1.fin", "Hit+1.25", "start", 0.8, 1.0, 1.5, 0.6),
          L("boom.heavy", "Hit+1.25", "start", 0.35),
          L("meteor.m1.tail", "Hit+1.35", "start", 0.35, 1.0, 2.2, 1.1)],
    hit=[_hit("meteor.m1.hit", 0.45, 0.9, 0.6)])
# V: night falls, a deep rumble gathering (0 to 1.0) and the meteor's roar peaking into the release; on Hit it
# bursts through the sky (a cracking boom) and roars in frame all the way down, the incoming roar peaking on the
# impact at "Delay" (2.2) where the crash and the one deep boom land with the flash; the mushroom's second whump at
# 2.4; debris raining and rumbling to 8 s
RECIPES["starfall"] = recipe(
    "Starfall (V, ultimate)",
    cast=[L("meteor.gravity", 0.05, "start", 0.45, 0.8, 0.95, 0.25),
          L("meteor.charge", "Hit", "peak", 0.6, 0.85, 1.3),
          L("meteor.crush", "Hit", "start", 0.6, 0.72, 1.2, 0.5),
          L("meteor.charge", "Hit+0.05", "start", 0.5, 0.78, 0.9, 0.4),
          L("meteor.incoming", "Delay", "peak", 0.75, 0.8, 1.5),
          L("meteor.crash", "Delay", "peak", 0.9, 1.0, 4.0, 1.5),
          L("ult.boom", "Delay", "start", 0.8),
          L("meteor.impact", "Delay+0.2", "start", 0.42, 0.78, 1.5, 0.6),
          L("meteor.after", "Delay+0.3", "start", 0.6, 1.0, 5.5, 2.0)],
    hit=[_hit("meteor.m1.hit", 0.35, 0.95, 0.6)])
# F: rocks grind up round the feet (0 to 0.3), lift-off on Hit (a whoosh and the ground bursting), the rock's rumble
# for the ride (5 s), and at 5.3 (Hit+5.0) it cracks apart and its fragments land
RECIPES["orbit_rock"] = recipe(
    "Orbit Rock (F)",
    cast=[L("meteor.gravity", 0.0, "start", 0.4, 1.1, 0.32, 0.06),
          L("meteor.m1.swish", "Hit", "peak", 0.75, 0.82, 1.1),
          L("meteor.impact", "Hit", "start", 0.55, 1.1, 0.9, 0.4),
          L("meteor.crush", "Hit+5.0", "start", 0.55, 1.2, 0.8, 0.3),
          L("meteor.m1.tail", "Hit+5.05", "start", 0.35, 1.0, 1.0, 0.5)],
    loop=("meteor.orbit", "Hit", 0))
EFFECTS = {}

# each recipe's level (_level), measured on the offline mix (tools/sound_ear.py render's own mix, every option, plus
# random variant draws): its peak lands at 0.86 for M1 strikes, 0.93 for finishers and skills, 0.96 for ultimates
# (0.6 to 0.8 for the small effects), and no draw of variants goes past about 1.07
FIT = {
    'meteor.m1.1': 0.934,
    'meteor.m1.2': 0.932,
    'meteor.m1.3': 0.969,
    'meteor.m1.4': 1.001,
    'comet_fist': 0.879,
    'meteor_rain': 0.78,
    'gravity_well': 1.032,
    'starfall': 0.705,
    'orbit_rock': 1.424,
}
for _k, _s in FIT.items():
    _level(RECIPES[_k] if _k in RECIPES else EFFECTS[_k], _s)
