"""Sound (air): visible sound. Its own sources are the loudest acoustic events there are: thunderous hand claps,
whip cracks (a whip's crack is a small sonic boom), sonic booms and shockwaves with a deep low end, and resonant
rings that hang in the air (gongs, big bells, struck metal, cymbals, a tuning fork); the Echo Mine ticks before it
goes off. Never Gust's wind and never Lodestone's iron clunks: struck, resonant, booming.

Library (2026-11-08): Hand Clap Single Hits, Hand Claps, Hand Slap Claps; Gong Hit Resonant Trail, Gong Chinese Style
Single Hits, Gong Humming Metallic Whomping Impacts, Gong Three Variations Non-Musical Crash; Resonating Church
Bells; Tuning Fork; Wind Whoosh Sonic Boom Low End Impact, Sonic Boom; Deep Hits Big Reverberant Booms Rumbling
Tail; Shockwave Impact Huge Whooshing In Build Up; Buggy Whip cracks, Whip Cracks; Cymbal Various Crashing Hits
Ringing; Dial Switch Twisting Sharp Ticking.
"""
from arts.common import DESIGNED
from kit import H, L, recipe

GROUP = "Sound"
ITEM = "sound"
IDENTITY = "sound"
LEVEL = {"gain": 1.3, "near": 16}

POOLS = {
    "sound": ["hand clap", "clap", "claps", "big clap", "whip crack", "whip cracks", "sonic boom", "shockwave",
              "deep boom", "big boom", "low end impact", "reverberant boom", "deep hits"],
    "sound_ring": ["gong", "gong hit", "bell", "church bell", "bell toll", "resonating bells", "singing bowl",
                   "tuning fork", "metal ring", "cymbal", "cymbal crash", "resonance", "ringing metal", "bell hit"],
    "sound_tick": ["ticking", "clock ticking", "tick tock", "dial ticking", "timer ticking", "metronome"],
}
SOURCE = {
    "sound": ["clap", "whip", "sonic boom", "shockwave", "boom", "low end", "reverberant", "deep hit"],
    "sound_ring": ["gong", "bell", "cymbal", "tuning fork", "singing bowl", "ring", "resonat"],
    "sound_tick": ["tick", "clock", "metronome"],
}
DENY = {
    "sound": DESIGNED + ["earthquake", "subterranean", "synth", "group", "crowd", "applause", "baby", "children", "team", "baseball", "bench",
                         "nightclub", "slap couch", "couch", "rhythmic", "constant", "cream", "whipped", "egg",
                         "water", "fire", "metal", "metallic", "tank", "glass", "wood", "door", "vehicle",
                         "explosion", "explosions", "thunder", "lightning", "underwater", "rock", "dirt", "body",
                         "punch", "boxing", "wall", "apartment", "spacecraft", "hull", "buckle", "dinosaur",
                         "footsteps", "balloon"],
    "sound_ring": DESIGNED + ["bull", "bellows", "body", "synth", "music", "door", "chime", "chimes", "bicycle", "desk", "counter", "service",
                              "timer", "cooking", "phone", "evil", "twisted", "bent", "tree", "wind chimes", "light",
                              "cone", "screech", "howl", "nails", "scratch", "drums", "drum", "keys", "pot", "pan",
                              "pipe", "cord", "wire", "sword", "knife", "blade", "anvil", "shing", "glass", "wine",
                              "hand bell", "sleigh", "cow", "school", "boxing", "elevator", "alarm", "tibetan",
                              "instrument"],
    "sound_tick": DESIGNED + ["ratchet", "synth", "magic", "metallic glow", "glow", "car", "ferrari", "engine", "electronic",
                              "component", "water", "drips", "leaf", "bomb", "geiger", "computer", "watch",
                              "insect", "cricket"],
}
# (CLAP hears any whoosh as flames and any thump as rocks: those negatives stay off whooshy or thumpy sources,
# whose titles already prove what they are)
NOT = {"sound": ["water", "ice"], "sound_ring": ["water", "fire", "earth"], "sound_tick": ["water", "fire"]}
GENERIC = {"sound": "the sound of a loud clap and a booming shockwave",
           "bell": "the sound of a bell or gong ringing"}

# claps, cracks and booms are as impulsive as a gunshot: the titles already ban guns, so that negative is dropped
DROP_NEG = {"sound": ["a gunshot"]}

SLOTS = {
    # M1: a whip crack aligned by its peak to Hit, a short resonant ring, a thunderous clap on the target
    "sound.m1.swish": ("whoosh", "sound", "a fast whip cracking through the air with a sharp snap",
                       {"noise": 0.2, "events": 3, "len": (0.15, 1.2)}),
    "sound.m1.tail": ("tail", "sound_ring", "a short bright metallic ring hanging in the air", {"noise": 0.2}),
    "sound.m1.hit": ("impact", "sound", "a loud sharp hand clap", {"noise": 0.15, "events": 3}),
    "sound.m1.fin": ("impact", "sound", "a deep booming impact with a big low end thump", {"noise": 0.2,
                     "events": 3}),
    # skills: the clap, the wave of rings, the ticking mine and its gong, the dash
    "sound.clap": ("impact", "sound", "a huge thunderous clap echoing", {"noise": 0.2, "events": 3}),
    "sound.ring": ("tail", "sound_ring", "a gong ringing out with a long resonant trail", {"noise": 0.2,
                   "len": (0.3, 6.0)}),
    "sound.wave": ("crash", "sound", "a deep booming shockwave rolling outward", {"noise": 0.3, "events": 5}),
    "sound.tick": ("cast", "sound_tick", "a mechanical clock ticking steadily", {"noise": 0.5, "events": 40}),
    "sound.gong": ("crash", "sound_ring", "a large gong struck hard, a loud crash ringing out", {"noise": 0.3,
                   "events": 4}),
    "sound.dash": ("whoosh", "sound", "a sonic boom whoosh, air ripping past with a crack", {"noise": 0.3,
                   "events": 3}),
    # the ultimate: a resonance swelling, the sonic boom, a great bell tolling, the ring decaying
    "sound.charge": ("cast", "sound_ring", "a deep metallic hum swelling as a gong builds up resonance",
                     {"noise": 0.5, "events": 20}),
    "sound.boom": ("crash", "sound", "a sonic boom with a huge low end impact", {"noise": 0.3, "events": 4}),
    "sound.bell": ("crash", "sound_ring", "a huge church bell tolling loudly with a long ring", {"noise": 0.3,
                   "events": 4}),
    "sound.after": ("after", "sound_ring", "a long deep resonant ring slowly decaying"),
}

DRAFT = {
    "sound.m1.1-3": [("sound.m1.swish", "release", "peak", "pitches 1.04, 0.97, 1.08"),
                     ("sound.m1.tail", "release", "start", "vol 0.3, span 0.5, each its own pitch"),
                     ("sound.m1.hit", "impact", "start", "")],
    "sound.m1.4": [("sound.m1.swish", "release", "peak", "pitch 0.9"), ("sound.ring", "release", "start",
                   "span 1.2"), ("sound.m1.fin", "impact", "start", ""), ("boom.heavy", "impact", "start", "0.3")],
    "sonic_clap": [("sound.clap", "release", "start", "the clap itself, on the frame"),
                   ("sound.ring", "release", "start", "vol 0.45, span 1.2"),
                   ("sound.m1.hit", "impact", "start", "vol 0.6")],
    "sound_wave": [("sound.wave", "release", "start", "span 2"), ("sound.m1.fin", "pulse", "start",
                   "vol 0.5, each ring its own pitch")],
    "echo_mine": [("sound.tick", "release", "start", "ticking until it blows: span = the delay (1.2 s)"),
                  ("sound.gong", "release+delay", "start", "the mine going off, span 2.5"),
                  ("sound.m1.fin", "impact", "start", "")],
    "resonance_burst": [("sound.charge", "charge", "end", "the riser"), ("sound.boom", "release", "start",
                        "span 2.5"), ("ult.boom", "release", "start", "0.6"), ("sound.bell", "release", "start",
                        "vol 0.8, span 3"), ("sound.m1.fin", "pulse", "start", "vol 0.5"),
                        ("sound.after", "aftermath", "start", "span 5, fade 2")],
    "sonic_dash": [("sound.dash", "release", "start", "the dash"), ("sound.m1.hit", "impact", "start", "")],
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
# Locked to src/client/Arts/Sound.luau (the effect the owner approved): M1 claps on Hit (0.167, the kick 0.233); Sonic
# Clap's squeeze from 0.135, the clap on Hit 0.30, its echoes at 0.64 and 1.0, the hands ringing to ~2.2; Sound
# Wave's push on Hit, a beat on each of its six pulses (0.411 to 0.967) as the wall rolls away, the far end breaking on
# the last, the echo back at 1.25; Echo Mine's throw on Hit, landing at 0.58, six ticks closing in (0.644 to 1.445), the
# boom on "Delay" (1.5), echoes at 1.8 and 2.12, the ring-down at 2.5, 3.0, 3.6; Resonance Burst's drum roll
# (0.10 to 0.92) and air pops (0.70, 0.82, 0.92) under the rubbed-gong riser, the burst on Hit 1.0, pulses 1.2 and 1.4,
# the final at 1.6, bowl strikes ringing down at 2.1, 2.7, 3.4, 4.2; Sonic Dash breaking the barrier on Hit, the
# arrival boom at 0.55, echoes at 0.85 and 1.15. Roles as the sword's: a whip-snap of air peaking on the release, a
# short ring after, the clap on the body; the deep boom is the Art's own (its booms are its voice), ult.boom once (the
# burst); echoes are the same hit again, quieter and darker.
RECIPES = {}
for _i, _p in ((1, 1.08), (2, 0.97), (3, 1.02)):
    RECIPES[f"sound.m1.{_i}"] = recipe(
        f"Sound clap {_i} (M1 {_i})",
        cast=[L("sound.m1.swish", "Hit", "peak", 0.6, _p, 0.5),
              L("sound.m1.tail", "Hit+0.02", "start", 0.28, _p + 0.08, 0.45, 0.2)],
        hit=[_hit("sound.m1.hit", 0.85, _p, 0.35)])
# the kick: the snap, a longer ring; a bigger clap with a short bass thump on the body
RECIPES["sound.m1.4"] = recipe(
    "Sound kick (M1 4)",
    cast=[L("sound.m1.swish", "Hit", "peak", 0.65, 0.9, 0.5),
          L("sound.ring", "Hit+0.03", "start", 0.35, 1.05, 1.0, 0.5)],
    hit=[_hit("sound.clap", 0.8, 0.95, 0.5), _hit("sound.m1.fin", 0.5, 1.0, 0.8)])
# Z: the tuning forks ringing in the hands (0 to 0.3); THE clap on Hit with the deep chest thump under it and the
# wave rolling across the cone; echoes slap back at 0.64 and 1.0 (quieter, darker); the hands ring on to ~2.2
RECIPES["sonic_clap"] = recipe(
    "Sonic Clap (Z)",
    cast=[L("sound.m1.tail", 0.0, "start", 0.3, 1.3, 0.28, 0.1),
          L("sound.clap", "Hit", "peak", 0.95, 1.0, 0.6),
          L("sound.m1.fin", "Hit", "start", 0.45, 0.9, 1.0, 0.4),
          L("sound.wave", "Hit+0.04", "peak", 0.4, 1.0, 1.4),
          L("sound.clap", "Hit+0.34", "start", 0.35, 0.85, 0.5, 0.2),
          L("sound.clap", "Hit+0.7", "start", 0.22, 0.8, 0.5, 0.2),
          L("sound.after", "Hit+0.75", "start", 0.3, 1.2, 1.2, 0.8)],
    hit=[_hit("sound.m1.hit", 0.5, 1.0, 0.35)])
# X: a low hum swelling in the palms (0 to 0.3); the push on Hit (the bass boom) and the wall of air rolling away; a
# beat on each pulse as it goes, each a step quieter (deep hits and booms in turn); the far end breaks on the last
# pulse (0.967) in a distant boom; the echo comes back at 1.25; a low ring fades
RECIPES["sound_wave"] = recipe(
    "Sound Wave (X)",
    cast=[L("sound.charge", 0.0, "start", 0.35, 1.0, 0.28, 0.05),
          L("sound.boom", "Hit", "start", 0.85, 0.9, 1.2, 0.4),
          L("sound.wave", "Hit+0.05", "start", 0.45, 1.0, 0.9, 0.3),
          L("sound.m1.fin", "Hit+0.111", "start", 0.5, 1.0, 0.35, 0.1),
          L("sound.boom", "Hit+0.222", "start", 0.42, 1.05, 0.35, 0.1),
          L("sound.m1.fin", "Hit+0.333", "start", 0.36, 1.05, 0.35, 0.1),
          L("sound.boom", "Hit+0.444", "start", 0.3, 1.1, 0.35, 0.1),
          L("sound.m1.fin", "Hit+0.556", "start", 0.26, 1.1, 0.35, 0.1),
          L("sound.boom", "Hit+0.667", "start", 0.5, 0.8, 1.2, 0.5),
          L("sound.wave", "Hit+0.95", "start", 0.3, 0.8, 0.8, 0.4),
          L("sound.after", "Hit+1.1", "start", 0.3, 0.8, 1.2, 0.8)],
    hit=[_hit("sound.m1.hit", 0.6, 0.95, 0.22)])
# C: a small humming tone in the hand (0 to 0.3); the throw on Hit (an airy whoosh and a bright ping); it plants at
# 0.58 (a ping); six ticks closing in, each higher (0.644 to 1.445); the boom on "Delay" (1.5) with a sharp clap on
# top; echoes at 1.8 and 2.12; bowl strikes ringing down at 2.5, 3.0, 3.6
RECIPES["echo_mine"] = recipe(
    "Echo Mine (C)",
    cast=[L("sound.charge", 0.0, "start", 0.25, 1.4, 0.28, 0.05),
          L("sound.dash", "Hit", "start", 0.4, 1.3, 0.3, 0.1),
          L("sound.m1.tail", "Hit+0.02", "start", 0.3, 1.4, 0.3, 0.1),
          L("sound.m1.tail", 0.58, "start", 0.3, 1.25, 0.3, 0.1)]
    + [L("sound.tick", t, "start", v, p, s, 0.03) for t, v, p, s in (
        (0.644, 0.5, 1.0, 0.15), (0.92, 0.55, 1.06, 0.15), (1.132, 0.6, 1.12, 0.15), (1.279, 0.65, 1.18, 0.12),
        (1.38, 0.7, 1.25, 0.1), (1.445, 0.75, 1.32, 0.1))]
    + [L("sound.boom", "Delay", "start", 1.0, 0.85, 1.5, 0.5),
       L("sound.clap", "Delay", "start", 0.7, 1.0, 0.5, 0.2),
       L("sound.boom", "Delay+0.3", "start", 0.5, 0.75, 0.8, 0.3),
       L("sound.boom", "Delay+0.62", "start", 0.32, 0.7, 0.8, 0.3),
       L("sound.ring", "Delay+1.0", "start", 0.35, 0.9, 0.8, 0.4),
       L("sound.ring", "Delay+1.5", "start", 0.28, 0.85, 0.7, 0.4),
       L("sound.ring", "Delay+2.1", "start", 0.22, 0.8, 0.8, 0.5)],
    hit=[_hit("sound.m1.hit", 0.7, 0.9, 0.35)])
# V: a giant gong rubbed faster and faster (the riser, to the snap-in at 0.94) under a drum roll of deep hits and booms
# in turn, each louder, and three air pops (0.70, 0.82, 0.92); THE burst on Hit (the bass boom, a thunderclap of air,
# the one deep boom); pulses at 1.2 and 1.4 (a deep hit with a bell's overtone, the second higher); the final at 1.6
# (the biggest boom and a long ringing overtone); the bowl rings down at 2.1, 2.7, 3.4, 4.2 over the decaying drone
_ROLL = ((0.10, "sound.m1.fin", 0.25), (0.30, "sound.boom", 0.25), (0.46, "sound.m1.fin", 0.3),
         (0.59, "sound.boom", 0.32), (0.70, "sound.m1.fin", 0.36), (0.79, "sound.boom", 0.4),
         (0.86, "sound.m1.fin", 0.45), (0.92, "sound.boom", 0.5))
RECIPES["resonance_burst"] = recipe(
    "Resonance Burst (V, ultimate)",
    cast=[L("sound.charge", "Hit-0.06", "end", 0.6, 1.0, 0.88)]
    + [L(s, t, "start", v, 1.0, 0.12, 0.04) for t, s, v in _ROLL]
    + [L("sound.clap", t, "start", 0.3, 1.35, 0.2, 0.05) for t in (0.70, 0.82, 0.92)]
    + [L("sound.boom", "Hit", "start", 1.0, 0.8, 2.0, 0.8),
       L("sound.clap", "Hit", "start", 0.5, 0.85, 0.6, 0.2),
       L("ult.boom", "Hit", "start", 0.55),
       L("sound.m1.fin", "Hit+0.2", "start", 0.6, 0.9, 0.7, 0.3),
       L("sound.bell", "Hit+0.2", "start", 0.35, 1.1, 1.0, 0.4),
       L("sound.m1.fin", "Hit+0.4", "start", 0.6, 0.95, 0.7, 0.3),
       L("sound.bell", "Hit+0.4", "start", 0.35, 1.25, 1.0, 0.4),
       L("sound.boom", "Hit+0.6", "start", 0.9, 0.75, 1.5, 0.6),
       L("sound.bell", "Hit+0.6", "start", 0.6, 0.9, 2.5, 1.0),
       L("sound.ring", "Hit+1.1", "start", 0.45, 0.8, 1.2, 0.6),
       L("sound.ring", "Hit+1.7", "start", 0.35, 0.8, 1.2, 0.6),
       L("sound.ring", "Hit+2.4", "start", 0.28, 0.75, 1.2, 0.6),
       L("sound.ring", "Hit+3.2", "start", 0.22, 0.75, 1.5, 1.0),
       L("sound.after", "Hit+1.1", "start", 0.4, 1.0, 4.5, 2.0)],
    hit=[_hit("sound.m1.hit", 0.55, 0.9, 0.3)])
# F: the air compressing in front of the body (0 to 0.3); the barrier breaks on Hit (a double crack); the arrival
# boom at 0.55 (another double crack with a deep thump); its echoes at 0.85 and 1.15
RECIPES["sonic_dash"] = recipe(
    "Sonic Dash (F)",
    cast=[L("sound.charge", 0.0, "start", 0.3, 1.5, 0.28, 0.05),
          L("sound.dash", "Hit", "start", 0.9, 1.0, 0.6, 0.2),
          L("sound.m1.swish", "Hit+0.03", "start", 0.55, 0.9, 0.3, 0.1),
          L("sound.dash", "Hit+0.25", "start", 0.8, 0.9, 0.6, 0.2),
          L("sound.m1.fin", "Hit+0.25", "start", 0.5, 1.0, 0.8, 0.3),
          L("sound.dash", "Hit+0.55", "start", 0.3, 0.8, 0.5, 0.2),
          L("sound.dash", "Hit+0.85", "start", 0.2, 0.75, 0.5, 0.2)],
    hit=[_hit("sound.m1.hit", 0.75, 1.0, 0.35)])
EFFECTS = {}

# each recipe's level (_level): its render peak at the target, no variant draw far past 1.0 (scratch tool fit.py)
FIT = {
    'sound.m1.1': 0.942,
    'sound.m1.2': 0.98,
    'sound.m1.3': 0.942,
    'sound.m1.4': 0.973,
    'sonic_clap': 0.762,
    'sound_wave': 0.695,
    'echo_mine': 0.66,
    'resonance_burst': 0.598,
    'sonic_dash': 1.041,
}
for _k, _s in FIT.items():
    _level(RECIPES[_k] if _k in RECIPES else EFFECTS[_k], _s)
