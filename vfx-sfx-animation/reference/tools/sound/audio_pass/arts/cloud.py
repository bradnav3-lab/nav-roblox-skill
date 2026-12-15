"""Cloud (air, phase): white cloud, soft and heavy. Soft airy whooshes and pillowy whomps of air, gentle steady
rain from the storm cloud, distant rolling thunder, churning cloud rumbles; the Cumulus Crash is a huge soft deep
whomp. Never Lightning's sharp electric cracks, never Tempest's storm over the sea, never Gust's thin fast wind.

Library (2026-11-08): rain is rich (Rain On Window 20, Rain On Water 17, Splatty Rain 15, Rain Continuous Drizzle
13, Heavy Rain 10, Rain On Canvas, Rain Scattered Individual Drops ...), distant thunder and rumbles (Thunder
Distant Rumble, Thunder Rumbling, Clouds Swirl rumbles), soft airy whooshes.
"""
from arts.common import DESIGNED
from kit import H, L, effect, recipe

GROUP = "Cloud"
ITEM = "cloud"
IDENTITY = "cloud"
LEVEL = {"gain": 1.3, "near": 16}

POOLS = {
    "cloud": ["airy whoosh", "soft whoosh", "air puff", "breathy whoosh", "slow whoosh", "air whoosh soft",
              "airy pass by", "whoosh airy", "cloud rumble", "clouds swirl", "atmosphere rumble", "airy rumble",
              "wind swell", "soft wind", "breeze", "high altitude wind", "light wind", "wind constant"],
    "cloud_rain": ["rain", "light rain", "rain drops", "rain on ground", "rain on water", "rain continuous",
                   "rain drizzle", "rain on canvas", "rain on window", "splatty rain", "downpour", "rain hitting",
                   "distant thunder", "thunder distant rumble", "thunder rumbling", "thunder and rain",
                   "thunder light rain", "rolling thunder"],
}
SOURCE = {
    "cloud": ["air", "airy", "whoosh", "swoosh", "breeze", "wind", "cloud", "atmosphere", "puff", "mist", "vapor",
              "vapour", "fog"],
    "cloud_rain": ["rain", "drizzle", "downpour", "thunder", "drops"],
}
DENY = {
    "cloud": DESIGNED + ["beast", "boulder", "bubble", "liquid", "time", "organic", "flashback", "rake", "synth", "magic", "train", "jet", "shark", "fingers", "lung", "mouth", "data", "tunnel",
                         "turbo", "shaft", "basement", "fire", "water", "rain", "thunder", "lightning", "metal",
                         "sword", "stick", "rod", "rope", "whip", "wood", "cloth", "fabric", "flag", "sail",
                         "paper", "dust", "sand", "debris", "rock", "eerie", "gods", "choral", "howl", "howling",
                         "storm", "hurricane", "tornado", "fan", "hair", "dryer", "vacuum", "pig",
                         # (2026-11-10) whoosh and rumble families Tempest, Gust and River Serpent play: Cloud keeps
                         # its own (nothing like Tempest's storm)
                         "fast pass by airy whooshes", "whoosh suction", "reverse thick airy", "crackly airy",
                         "atmosphere cloud rumble", "swirling steamy", "beefy airy", "swooshing whipping",
                         "airy whomping", "soft suck explosion", "air whoosh heavy", "giant swish",
                         "desert wind whistley", "flanging", "sweeteners"],
    "cloud_rain": DESIGNED + ["synth", "train", "fire", "sand", "traffic", "roof", "vehicle", "gutter", "crows",
                              "british", "lion", "static", "transform", "zapping", "sharp", "crack", "cracks",
                              "strike", "strikes", "striking", "hissing", "storm", "heavy", "hard", "ocean", "sea",
                              "wave", "waves", "surf", "umbrella", "raincoat", "water",  # rain on water: Tempest's
                              "leaves"],  # (2026-11-10) rain on leaves is sparse drips, not a bed
}
# (CLAP hears any whoosh as flames and any thump as rocks: those negatives stay off whooshy or thumpy sources,
# whose titles already prove what they are)
NOT = {"cloud": ["metal", "ice"], "cloud_rain": ["metal", "ice"]}
GENERIC = {"cloud": "the sound of soft wind and gentle rain"}

SLOTS = {
    # M1: a soft dense whoosh aligned by its peak to Hit, an airy swirl trailing, a cushioned puff on the target
    "cloud.m1.swish": ("whoosh", "cloud", "a soft dense whoosh of air, a cloud puffing through", {"noise": 0.15, "takes": 1}),
    "cloud.m1.tail": ("cast", "cloud", "a soft airy swirl of wind trailing off", {"noise": 0.3, "events": 4, "takes": 1}),
    "cloud.m1.hit": ("impact", "cloud", "a soft heavy puff of air thumping into a body", {"noise": 0.15, "events": 3,
                                                                                         "takes": 1}),
    "cloud.m1.fin": ("impact", "cloud", "a big soft whomp of air bursting outward", {"noise": 0.15, "events": 3, "takes": 1}),
    # Cloud Puff: the shot, its flight, its burst
    "cloud.puff.launch": ("whoosh", "cloud", "a dense puff of air shooting out fast", {"noise": 0.2, "takes": 1}),
    "cloud.puff.burst": ("impact", "cloud", "a puff of air bursting into a soft whoosh", {"noise": 0.2, "events": 3, "takes": 1}),
    # Rain Cloud and Cloud Wall
    "cloud.rain": ("after", "cloud_rain", "steady rain falling on the ground, gentle and constant"),
    "cloud.thunder": ("crash", "cloud_rain", "distant rolling thunder rumbling softly",
                      {"noise": 0.4, "events": 6, "need": ["thunder"]}),
    "cloud.wall": ("cast", "cloud", "wind swelling up into a dense wall of air with a soft rumble", {"noise": 0.4, "takes": 1}),
    "cloud.ride": ("loop", "cloud", "soft wind rushing past high in the sky", {"takes": 1, "need": ["swirl"]}),
    # the ultimate: the hammer crashing down, rain after (2026-11-10: the churn slot went; Cloud's own air takes
    # are few once Tempest's, Gust's and River Serpent's families are left out, so the build-up is the distant thunder
    # under the wall's swelling wind)
    "cloud.crash": ("crash", "cloud", "a huge soft deep whomp of air crashing down", {"noise": 0.3, "events": 6, "takes": 1}),
    # (2026-11-10, phase 2) the crash's downdraft blasting out along the ground, the wall's heave, the puff's burst
    "cloud.blast": ("crash", "cloud", "a huge blast of wind rushing out along the ground",
                    {"noise": 0.4, "events": 6, "takes": 1}),
    "cloud.after": ("after", "cloud_rain", "rain falling with thunder rolling away in the distance",
                    {"need": ["rain"]}),  # (2026-11-10) rain only: the grumble is cloud.thunder's
}

DRAFT = {
    "cloud.m1.1-3": [("cloud.m1.swish", "release", "peak", "pitches 1.04, 0.97, 1.08"),
                     ("cloud.m1.tail", "release", "start", "vol 0.35, span 0.5"), ("cloud.m1.hit", "impact", "start",
                     "")],
    "cloud.m1.4": [("cloud.m1.swish", "release", "peak", "pitch 0.9"), ("cloud.m1.tail", "release", "start",
                   "span 1.0"), ("cloud.m1.fin", "impact", "start", ""), ("boom.heavy", "impact", "start", "0.3")],
    "cloud_puff": [("cloud.puff.launch", "release", "peak", ""), ("cloud.ride", "loop-start", "", "travel, pitch 1.2"),
                   ("cloud.puff.burst", "impact", "start", "shot end")],
    "rain_cloud": [("cloud.churn", "charge", "start", "span 0.6"), ("cloud.thunder", "release", "start",
                   "vol 0.6, span 2.5"), ("cloud.rain", "release", "start", "span 4.5, fade 1.5"),
                   ("cloud.m1.hit", "impact", "start", "vol 0.5")],
    "cloud_wall": [("cloud.wall", "release", "start", "span 2.5, fade 1.0")],
    "cumulus_crash": [("cloud.churn", "charge", "end", "the riser"), ("cloud.crash", "release+delay", "start",
                      "lands with the delay, span 3"), ("ult.boom", "release+delay", "start", "0.75"),
                      ("cloud.thunder", "release+delay", "start", "vol 0.7"),
                      ("cloud.after", "aftermath", "start", "span 5, fade 2")],
    "cloud_ride": [("cloud.puff.launch", "release", "start", "the take-off"),
                   ("cloud.ride", "loop-start", "", "loop seconds 0: the flight's duration")],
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
# Locked to src/client/Arts/Cloud.luau (the effects the owner approved; the Cumulus Crash landing is the final, heavier
# one): M1 contact on Hit (0.167, the kick 0.233); Cloud Puff's gather, the throw 0.30, the flight and the explosion;
# Rain Cloud's cloud boiling up 0.1, the downpour 0.30 with gusts on 0.50/0.70/0.90/1.10, easing at 1.85; Cloud Wall's
# heave 0.30, the 4 s wall, letting go 4.2; Cumulus Crash's gather 0 to 1.0, the slam 1.00, the fall 1.07 to 1.40, the
# downdraft 1.33, THE crash 1.40 (the white-out, the ground's dust and clods blasting out, the pressure wave, six gold
# arcs, water hurled out), the rebound 1.60, the settle to ~5.9; Cloud Ride's spring 0.30, the 6 s ride, the puff at
# 6.30; the phase (0.44 s). Soft air and water: airy whooshes and soft whomps, steady rain, distant thunder rolling
# inside the cloud (never a sharp crack, never Tempest's storm); boom.heavy under the kick, the puff's explosion, the
# wall's heave and the rebound, ult.boom once (the crash's landing).
RECIPES = {}
for _i, _p in ((1, 1.08), (2, 1.0), (3, 0.94)):
    RECIPES[f"cloud.m1.{_i}"] = recipe(
        f"Cloud strike {_i} (M1 {_i})",
        cast=[L("cloud.m1.swish", "Hit", "peak", 0.55, _p, 1.0),
              L("cloud.m1.hit", "Hit+0.02", "peak", 0.35, _p, 2.0),
              L("cloud.m1.tail", "Hit+0.03", "start", 0.25, _p, 0.6, 0.4)],
        hit=[_hit("cloud.puff.burst", 0.7, _p, 0.5)])
# the kick: the crescent's whirling whoosh swelling into a big soft whomp on Hit, wind rolling out over the ground; on
# the body a heavier puff and the one deep thump
RECIPES["cloud.m1.4"] = recipe(
    "Cloud kick (M1 4)",
    cast=[L("cloud.m1.fin", "Hit", "peak", 0.6, 0.9, 2.2),
          L("cloud.wall", "Hit+0.05", "start", 0.3, 1.1, 0.8, 0.5)],
    hit=[_hit("cloud.puff.burst", 0.8, 0.85, 0.6), H("boom.heavy", 0.3)])
# Z: air sucked in to the hands (0 to 0.28) and the ball churning (0.12); the throw (0.30) a dense whoosh off the hands
# and a heavy whoomp of air; the cloud's swirling rush while it flies; where it lands a deep soft whumpf, a pressure
# thump, air rushing out and a patter of drops
RECIPES["cloud_puff"] = recipe(
    "Cloud Puff (Z)",
    cast=[L("cloud.m1.tail", 0.0, "start", 0.3, 1.3, 0.28, 0.06),
          L("cloud.ride", 0.12, "start", 0.3, 0.9, 0.2, 0.06),
          L("cloud.puff.launch", "Hit", "peak", 0.7, 0.95, 0.6),
          L("cloud.m1.swish", "Hit+0.02", "peak", 0.4, 0.8, 1.0)],
    travel="cloud.ride",
    shot=[_hit("cloud.crash", 0.8, 1.0, 1.4), H("boom.heavy", 0.35),
          _hit("cloud.blast", 0.4, 1.1, 0.9, 0.05), _hit("cloud.rain", 0.25, 1.0, 1.4, 0.4)],
    hit=[_hit("cloud.puff.burst", 0.5, 1.0, 0.4)])
# X: wind rising off the palm (0 to 0.28); the storm cloud boiling up in a soft distant rumble (0.1); the downpour
# letting go (0.30): a hissing burst of rain and a soft thunder thump inside the cloud, then steady rain to 1.85 with a
# gust slapping down on each pulse and muffled thunder flickering (0.70, 1.10); drips and a last far-off grumble
RECIPES["rain_cloud"] = recipe(
    "Rain Cloud (X)",
    cast=[L("cloud.m1.tail", 0.0, "start", 0.3, 1.2, 0.28, 0.06),
          L("cloud.thunder", 0.1, "start", 0.25, 0.85, 0.8, 0.3),
          L("cloud.after", "Hit", "start", 0.6, 1.0, 0.8, 0.4),
          L("cloud.thunder", "Hit+0.02", "start", 0.3, 0.8, 1.0, 0.5)]
    + [L("cloud.rain", f"Hit+{dt}", "start", 0.35, p, 0.35, 0.15) for dt, p in ((0.2, 1.0), (0.4, 1.05), (0.6, 0.95), (0.8, 1.0))]
    + [L("cloud.thunder", "Hit+0.8", "start", 0.15, 0.85, 0.6, 0.3),
       L("cloud.after", 1.85, "start", 0.35, 1.0, 1.5, 1.0),
       L("cloud.thunder", 2.2, "start", 0.15, 0.8, 1.2, 0.8)],
    loop=("cloud.rain", "Hit", 1.55),
    hit=[_hit("cloud.puff.burst", 0.4, 1.0, 0.35)])
# C: vapour hissing up with a low swell of wind (0 to 0.28); the rampart heaving up (0.30): a huge soft whoomf over the
# deep boom and a rush of air up its face; the wall's low rolling churn for its 4 s; letting go (4.2) in a long soft exhale
RECIPES["cloud_wall"] = recipe(
    "Cloud Wall (C)",
    cast=[L("cloud.m1.tail", 0.0, "start", 0.35, 1.0, 0.28, 0.06),
          L("cloud.crash", "Hit", "start", 0.8, 0.85, 1.2, 0.5),
          L("boom.heavy", "Hit", "start", 0.4),
          L("cloud.wall", "Hit+0.02", "start", 0.5, 1.0, 1.4, 0.6),
          L("cloud.blast", "Hit+3.9", "start", 0.4, 0.8, 0.8, 0.6)],
    loop=("cloud.ride", "Hit+0.5", 3.4))
# V: the sky gathering: the cloud's churning wind (0 to 1.0) over distant thunder swelling (0.1) and rolling closer (0.6),
# the wind drawn in along the ground cresting toward the slam; the slam (1.00) a heavy downward whoosh; the fall's
# rising rush (cresting 1.30); the downdraft blasting in and the colossal soft whumpf cresting on THE crash (1.40): the
# one deep boom, the ground blasting out in a roaring wind, a short warm thunder crackle as the gold arcs strike (1.44),
# water hurled out (1.48); the rebound (1.60) a second deep thump and the cloud heaving back up; rain spattering then
# drizzle, the wind rolling away and a last distant grumble to ~5.8
RECIPES["cumulus_crash"] = recipe(
    "Cumulus Crash (V, ultimate)",
    cast=[L("cloud.ride", 0.0, "start", 0.5, 0.85, 1.0, 0.15),
          L("cloud.thunder", 0.1, "start", 0.35, 0.8, 0.9, 0.15),
          L("cloud.thunder", 0.6, "start", 0.3, 0.9, 0.45, 0.12),
          L("cloud.m1.tail", 0.95, "peak", 0.4, 0.9, 2.0),
          L("cloud.m1.swish", "Hit", "peak", 0.6, 0.75, 1.0),
          L("cloud.blast", "Hit+0.3", "peak", 0.45, 0.85, 1.6),
          L("cloud.crash", "Delay", "peak", 0.65, 0.8, 2.0),
          L("ult.boom", "Delay", "start", 0.9),
          L("cloud.wall", "Delay", "start", 0.45, 0.75, 2.0, 1.0),
          L("cloud.puff.burst", "Delay+0.02", "start", 0.5, 0.7, 0.9, 0.5),
          L("cloud.thunder", "Delay+0.04", "start", 0.45, 1.1, 0.8, 0.4),
          L("cloud.rain", "Delay+0.08", "start", 0.4, 0.9, 0.8, 0.4),
          L("boom.heavy", "Hit+0.6", "start", 0.45),
          L("cloud.m1.fin", "Hit+0.62", "peak", 0.5, 0.85, 2.2),
          L("cloud.after", "Hit+0.75", "start", 0.3, 1.0, 3.0, 1.8),
          L("cloud.ride", "Hit+0.8", "start", 0.4, 0.8, 3.2, 2.0),
          L("cloud.thunder", "Hit+2.6", "start", 0.2, 0.75, 1.4, 0.9)],
    hit=[_hit("cloud.puff.burst", 0.35, 0.85, 0.5)])
# F: a puff boiling up round the feet (0 to 0.28); the spring (0.30) a soft whoomp, a puff; the cloud's swirling rush for
# the 6 s ride; it puffs apart (6.30) in a soft poof
RECIPES["cloud_ride"] = recipe(
    "Cloud Ride (F)",
    cast=[L("cloud.m1.tail", 0.0, "start", 0.3, 1.1, 0.28, 0.06),
          L("cloud.puff.burst", "Hit", "start", 0.6, 1.0, 0.6, 0.3),
          L("cloud.ride", "Hit+0.02", "start", 0.45, 1.0, 1.2, 0.6),
          L("cloud.puff.burst", "Hit+6.0", "start", 0.45, 1.15, 0.5, 0.3)],
    loop=("cloud.ride", "Hit", 6.0))
# the server's phase (a hit passing through the Cloud user, 0.44 s): a soft whiff of air as the body puffs into cloud,
# a short soft inward puff as it gathers back
EFFECTS = {
    "phase": effect("Cloud: the body puffing into cloud", [
        L("cloud.m1.swish", 0.0, "start", 0.5, 1.1, 0.35, 0.1),
        L("cloud.puff.burst", 0.44, "start", 0.4, 1.2, 0.3, 0.1)]),
}

# each recipe's level (_level): its render peak at the target, no variant draw far past 1.0 (scratch tool fit.py)
FIT = {
    'cloud.m1.1': 1.191,
    'cloud.m1.2': 1.219,
    'cloud.m1.3': 1.247,
    'cloud.m1.4': 0.909,
    'cloud_puff': 1.201,
    'rain_cloud': 2.271,
    'cloud_wall': 1.074,
    'cumulus_crash': 0.689,
    'cloud_ride': 1.631,
    'phase': 2.062,
}
for _k, _s in FIT.items():
    _level(RECIPES[_k] if _k in RECIPES else EFFECTS[_k], _s)
