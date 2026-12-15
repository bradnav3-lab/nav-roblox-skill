"""Lightning (air, phase): white-hot electricity. Sharp electric arcs and zaps, crackling static and sparks, the
crack of a lightning strike, thunder booming and rolling. Never Cloud's soft distant thunder, never Tempest's storm
over water: Lightning is close, sharp, electric.

Library (2026-11-08): rich. Lightning Flashes Quick Electrical Bursts 93, Electric Arcing 47, Static Discharges 15,
Lightning Storm Zaps Sharp Hissing Bursts 15, Searing Electrical Burst 15, Electric Zaps 12, Electrical Discharge 8,
Powerline Zaps 7, Tesla Coil 7, Reactor Ignition Large Electrical Zaps 6; Thunder Lightning 26, Thunder Cracks Big
Rumbling Blasts, Thunder Long Booming Strikes, Thunder Sharp Striking Rumbling Crackling. Its pool may say electric,
lightning, zap and spark (UNBAN); synth thunder and the rest of the designed sounds stay banned.
"""
from arts.common import DESIGNED
from kit import H, L, effect, recipe

GROUP = "Lightning"
ITEM = "lightning"
IDENTITY = "lightning"
LEVEL = {"gain": 1.3, "near": 16}

POOLS = {
    "lightning": ["electric arc", "electricity", "electric spark", "sparks", "tesla coil", "zap", "electric zap",
                  "electric zaps", "static discharge", "electrical discharge", "electrical", "high voltage",
                  "arc welder", "powerline", "short circuit", "electric shock", "lightning zaps", "electric burst",
                  "searing electrical", "reactor ignition"],
    "lightning_thunder": ["thunder", "thunder crack", "thunder clap", "lightning strike", "thunder rumble",
                          "lightning", "thunderstorm", "thunder boom", "thunder strike", "crackle thunder"],
}
SOURCE = {
    "lightning": ["electr", "spark", "arc", "zap", "tesla", "static", "discharge", "voltage", "powerline",
                  "lightning", "short circuit", "shock"],
    "lightning_thunder": ["thunder", "lightning"],
}
_designed = [w for w in DESIGNED if w not in ("hum",)]
DENY = {
    "lightning": _designed + ["synth", "soccer", "robot", "motor", "nasa", "scrolling", "timer", "shaver", "amp",
                              "alien", "sparkle", "fireworks", "blaster", "bar", "police", "drill", "neon",
                              "transformer", "flesh", "slash", "stylus", "hose", "fire", "sci", "fi", "squawks",
                              "squawky", "chatter", "wheelchair", "light", "lights", "soldering", "metal",
                              "metallic", "footsteps", "forest", "water", "rain", "thunder", "lion", "throb"],
    "lightning_thunder": DESIGNED + ["synth", "soccer", "acme", "lion", "rain", "spring", "artillery", "gun",
                                     "static", "transform", "zapping", "crows", "british", "water", "train"],
}
UNBAN = {"lightning": ["electric", "lightning", "zap", "plasma"], "lightning_thunder": ["lightning"]}
NOT = {"lightning": ["water", "metal", "ice", "static"], "lightning_thunder": ["water", "metal", "ice", "fire"]}
GENERIC = {"lightning": "the sound of electricity crackling and zapping",
           "static": "the hiss of radio static, white noise"}

SLOTS = {
    # M1: a sharp electric zip aligned by its peak to Hit, a crackle of sparks fading, a zap on the target
    "lightning.m1.swish": ("whoosh", "lightning", "a sharp fast zap of electricity whooshing past",
                           {"noise": 0.3, "events": 3}),
    "lightning.m1.tail": ("tail", "lightning", "a crackle of electric sparks and static fading out",
                          {"noise": 0.6, "events": 12}),
    "lightning.m1.hit": ("impact", "lightning", "a sharp electric zap hitting with a crackling snap",
                         {"noise": 0.3, "events": 4}),
    "lightning.m1.fin": ("impact", "lightning", "a big electrical discharge bursting with a loud crackling blast",
                         {"noise": 0.3, "events": 5}),
    # skills: the jab's snaps, the bolt's strike, the chain's arcs (also the arc hook), the blink's crack
    "lightning.jab": ("impact", "lightning", "a quick sharp snap of electricity, a short spark burst",
                      {"noise": 0.3, "events": 4}),
    "lightning.bolt": ("crash", "lightning_thunder", "a lightning strike, a sharp hissing crack with a rumbling tail",
                       {"noise": 0.4, "events": 6}),
    "lightning.arc": ("impact", "lightning", "electricity arcing between two points, a crackling buzzing zap",
                      {"noise": 0.5, "events": 8}),
    "lightning.step": ("whoosh", "lightning", "a crackling electric burst zipping away", {"noise": 0.4, "events": 5}),
    # the ultimate: a rising crackle, the colossal thunder crack, strikes per pulse, thunder rolling away
    "lightning.charge": ("cast", "lightning", "electricity crackling louder and louder as it builds up",
                         {"noise": 0.6, "events": 40}),
    "lightning.thunder": ("crash", "lightning_thunder", "a colossal thunder crack, a deafening booming clap",
                          {"noise": 0.4, "events": 6}),
    "lightning.strike": ("crash", "lightning_thunder", "lightning striking the ground with a sharp crack",
                         {"noise": 0.5, "events": 6}),
    "lightning.rumble": ("after", "lightning_thunder", "thunder rumbling and rolling away into the distance"),
    "lightning.crackle": ("loop", "lightning", "electricity sparking and arcing constantly, a crackling buzz"),
}

DRAFT = {
    "lightning.m1.1-3": [("lightning.m1.swish", "release", "peak", "pitches 1.06, 0.97, 1.1"),
                         ("lightning.m1.tail", "release", "start", "vol 0.35, span 0.5"),
                         ("lightning.m1.hit", "impact", "start", "")],
    "lightning.m1.4": [("lightning.m1.swish", "release", "peak", "pitch 0.9"), ("lightning.m1.tail", "release",
                       "start", "span 1.0"), ("lightning.m1.fin", "impact", "start", ""),
                       ("boom.heavy", "impact", "start", "0.3")],
    "lightning_jab": [("lightning.m1.swish", "release", "peak", "three jabs, pitches 1.1, 1.0, 1.15"),
                      ("lightning.jab", "impact", "start", ""), ("lightning.m1.tail", "release", "start", "span 0.6")],
    "bolt": [("lightning.crackle", "charge", "start", "a crackle gathering in the hand, span 0.4"),
             ("lightning.bolt", "release", "start", "the instant beam, span 2.0"),
             ("lightning.m1.fin", "impact", "start", "vol 0.7")],
    "chain_lightning": [("lightning.crackle", "charge", "start", "span 0.4"), ("lightning.arc", "effect:arc",
                        "start", "one per jump, louder at the hand, extras quieter"),
                        ("lightning.jab", "impact", "start", "")],
    "thunder_judgment": [("lightning.charge", "charge", "end", "the storm gathering, the riser"),
                         ("lightning.thunder", "release", "start", "span 3"), ("ult.boom", "release", "start", "0.7"),
                         ("lightning.strike", "pulse", "start", "each strike its own pitch"),
                         ("lightning.rumble", "aftermath", "start", "span 5, fade 2")],
    "bolt_step": [("lightning.step", "release", "start", "the zip"), ("lightning.strike", "effect:blink", "start",
                  "the crack where it left, vol 0.8")],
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
# Locked to src/client/Arts/Lightning.luau (the effect the owner approved): M1 contact on Hit (0.167, the kick 0.233);
# Lightning Jab's three forks on its pulses 0.30/0.35/0.40 after the pre-sparks at 0.22, the centre one the big
# thunderclap; Bolt's stepped leader 0.12 to 0.26 and the stroke on Hit 0.30 with the far-end strike on the frame, its
# two re-strikes 0.35/0.40, smoke and crackle after; Chain Lightning's release on Hit, its links on the server's
# chain (the Art's arc effect, SoundController.arc); Thunder Judgment's pre-strikes 0.70/0.82/0.92, the pillar on
# Hit 1.0 and its pulses 1.2 to 1.8 (the last swells), the storm hanging to 4.5; Bolt Step hides at 0.26 (a strike
# where it stood and a bolt along the path), strikes the arrival on Hit 0.30, re-forms by 0.46. Roles as the sword's:
# a dry electric zip peaking on the release, a crackle tail, the zap on the body; thunder only for the big strikes,
# ult.boom once (Thunder Judgment's strike).
RECIPES = {}
for _i, _p in ((1, 1.08), (2, 0.97), (3, 1.13)):
    RECIPES[f"lightning.m1.{_i}"] = recipe(
        f"Lightning strike {_i} (M1 {_i})",
        cast=[L("lightning.m1.swish", "Hit", "peak", 0.7, _p, 1.3),
              L("lightning.m1.tail", "Hit", "start", 0.3, _p, 0.45, 0.2)],
        hit=[H("lightning.m1.hit", 0.8, _p)])
# the kick: the zip, then a crack of thunder from above on the kick (thunder's crack peaks on Hit), the discharge and
# the one boom on the body
RECIPES["lightning.m1.4"] = recipe(
    "Lightning kick (M1 4)",
    cast=[L("lightning.m1.swish", "Hit", "peak", 0.75, 0.9, 1.3),
          L("lightning.thunder", "Hit", "peak", 0.5, 1.2, 1.0, 0.5)],
    hit=[H("lightning.m1.fin", 0.75), H("boom.heavy", 0.3)])
# Z: the fist charges (0 to 0.3) with two stun-gun snaps at 0.22; three forks: a dry crack, a higher crack, then the
# centre one into a short close thunderclap (no long rumble); the struck point fizzes to ~2 s
RECIPES["lightning_jab"] = recipe(
    "Lightning Jab (Z)",
    cast=[L("lightning.charge", 0.0, "start", 0.35, 1.2, 0.26, 0.05),
          L("lightning.jab", "Hit-0.08", "start", 0.35, 1.35, 0.14, 0.04),
          L("lightning.m1.swish", "Hit", "peak", 0.45, 1.05, 1.3),
          L("lightning.jab", "Hit", "start", 0.6, 1.05, 0.3, 0.1),
          L("lightning.jab", "Hit+0.05", "start", 0.6, 1.18, 0.3, 0.1),
          L("lightning.thunder", "Hit+0.1", "peak", 0.6, 1.25, 1.0, 0.5),
          L("lightning.m1.tail", "Hit+0.15", "start", 0.3, 1.0, 1.6, 0.8)],
    hit=[_hit("lightning.m1.hit", 0.5, 1.1, 0.4)])
# X: the capacitor whine climbs and cuts out at 0.26; the strike's own hissing build cracks on Hit (the loudest
# transient in the Art), the far end's deep thunder on the frame, re-strike chatter at 0.45, then thunder rolling
# away through the aftermath (its rumble peaks between 1.7 and 3.6 s)
RECIPES["bolt"] = recipe(
    "Bolt (X)",
    cast=[L("lightning.charge", 0.0, "start", 0.4, 1.25, 0.26, 0.04),
          L("lightning.bolt", "Hit", "peak", 0.75, 1.0),
          L("lightning.thunder", "Hit+0.03", "peak", 0.5, 0.85, 2.0, 1.0),
          L("lightning.arc", "Hit+0.15", "start", 0.35, 1.1, 0.35, 0.1),
          L("lightning.rumble", "Hit+0.55", "peak", 0.55)],
    hit=[H("lightning.m1.hit", 0.75, 0.95)])
# C: the arm coils (0 to 0.3) with three small arcs at 0.22; a sharp crack from the hand on Hit and seeking arcs
# fizzing to 1.6 (the chain itself is the arc effect: one crackling zap on each link as it lands)
RECIPES["chain_lightning"] = recipe(
    "Chain Lightning (C)",
    cast=[L("lightning.charge", 0.0, "start", 0.35, 1.1, 0.28, 0.05),
          L("lightning.jab", "Hit-0.08", "start", 0.35, 1.4, 0.12, 0.04),
          L("lightning.jab", "Hit", "start", 0.65, 1.0, 0.45, 0.15),
          L("lightning.m1.swish", "Hit", "peak", 0.45, 1.1, 1.3),
          L("lightning.m1.tail", "Hit+0.05", "start", 0.3, 1.05, 1.25, 0.6)],
    hit=[H("lightning.m1.hit", 0.7, 1.05)])
# V: the riser (a deep electric drone with crackle, 0 to 1.0), the summoning zip into the sky at 0.08, static
# crackling on the ground under the storm (0.2 to 2.3), three pre-strikes getting closer; on Hit the enormous
# thunderclap over the one deep boom; the pillar re-strikes on 1.2, 1.4, 1.6 (electric roars, each its own pitch);
# the final surge at 1.8 is the biggest crack with a lesser boom; thunder rolls away to ~6 s
RECIPES["thunder_judgment"] = recipe(
    "Thunder Judgment (V, ultimate)",
    cast=[L("lightning.charge", "Hit", "end", 0.55, 0.9, 0.9),
          L("lightning.step", 0.08, "start", 0.45, 0.85, 0.5, 0.15),
          L("lightning.jab", 0.7, "start", 0.35, 1.2, 0.25, 0.08),
          L("lightning.jab", 0.82, "start", 0.42, 1.1, 0.25, 0.08),
          L("lightning.jab", 0.92, "start", 0.5, 1.0, 0.25, 0.08),
          L("lightning.thunder", "Hit", "peak", 0.85, 0.95, 4.0, 1.5),
          L("ult.boom", "Hit", "start", 0.8),
          L("lightning.m1.fin", "Hit+0.2", "peak", 0.5, 1.0),
          L("lightning.m1.fin", "Hit+0.4", "peak", 0.5, 0.9),
          L("lightning.m1.fin", "Hit+0.6", "peak", 0.5, 1.08),
          L("lightning.thunder", "Hit+0.8", "peak", 0.7, 1.05, 3.5, 2.0),
          L("boom.heavy", "Hit+0.8", "start", 0.4),
          L("lightning.rumble", "Hit+1.3", "peak", 0.5)],
    loop=("lightning.crackle", 0.2, 2.1),
    hit=[_hit("lightning.m1.hit", 0.45, 0.95, 0.5)])
# F: a quick rising buzz over the body (0 to 0.26); the body bursts into a bolt (the zip-crack peaks at 0.26); the
# arrival strike on Hit (crack and a short thunderclap, on the caster now at the end of the blink); the re-forming
# fizz from 0.46 (the blink effect crackles where it left)
RECIPES["bolt_step"] = recipe(
    "Bolt Step (F)",
    cast=[L("lightning.charge", 0.0, "start", 0.4, 1.3, 0.25, 0.04),
          L("lightning.step", "Hit-0.04", "peak", 0.8, 1.0),
          L("lightning.thunder", "Hit", "peak", 0.65, 1.2, 1.2, 0.5),
          L("lightning.m1.tail", "Hit+0.16", "start", 0.3, 1.0, 1.8, 0.9)])
# the server's effects: Bolt Step's blink (a short static crackle where it left), a hit passing through the Lightning
# user (a crisp zip-crack as the body becomes lightning, a soft fizz as it re-forms at 0.3), and one crackling zap on
# every point of Chain Lightning's chain as its link lands (SoundController.arc cascades it over the jumps)
EFFECTS = {
    "blink": effect("Bolt Step: where it left", [L("lightning.m1.tail", 0.0, "start", 0.4, 1.1, 0.6, 0.3)]),
    "phase": effect("Hit passing through", [L("lightning.step", 0.0, "start", 0.6, 1.15, 0.45, 0.15),
                                            L("lightning.m1.tail", 0.3, "start", 0.3, 1.2, 0.4, 0.2)]),
    "arc": effect("Chain Lightning link", [L("lightning.arc", 0.0, "start", 0.7, 1.0, 0.5, 0.2)]),
}

# each recipe's level (_level), measured on the offline mix (tools/sound_ear.py render's own mix, every option, plus
# random variant draws): its peak lands at 0.86 for M1 strikes, 0.93 for finishers and skills, 0.96 for ultimates
# (0.6 to 0.8 for the small effects), and no draw of variants goes past about 1.07
FIT = {
    'lightning.m1.1': 1.01,
    'lightning.m1.2': 0.999,
    'lightning.m1.3': 1.004,
    'lightning.m1.4': 1.044,
    'lightning_jab': 0.867,
    'bolt': 0.895,
    'chain_lightning': 1.007,
    'thunder_judgment': 0.703,
    'bolt_step': 1.071,
    'blink': 3.067,
    'phase': 1.675,
    'arc': 1.256,
}
for _k, _s in FIT.items():
    _level(RECIPES[_k] if _k in RECIPES else EFFECTS[_k], _s)
