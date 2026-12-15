"""Phoenix (fire, Pact): a firebird. Big warm roaring fire that swells and erupts (bonfires, fire tornados, huge
flame bursts outside Flame's families), burning feathers whooshing, embers; the form is the bird itself: great
wing beats, a raptor's screech when it bursts out and on its attacks, a rebirth whoomph of flame. A bird's screech
and wings are allowed for the form (brief section 5). Never Ghostfire's hollow eerie flame and never Flame's quick
fist whooshes: huge, warm, soaring.

Library (2026-11-08): Hawk Bird Wings Flap Flutter, Wing Flaps, Wing Flap Up Down Movement, Creature Wings, Wings
Pterodactyl; Hawk Bird Screeching Calls, Prehistoric Bird; the fire library's roars, bursts and tornados.
"""
from arts.common import DESIGNED
from kit import H, L, effect, recipe

GROUP = "Phoenix"
ITEM = "phoenix"
IDENTITY = "phoenix"
LEVEL = {"gain": 1.3, "near": 16}

POOLS = {
    "phoenix": ["fire roar", "flame roar", "fire swell", "big fire burst", "fire burst", "huge fire", "fire tornado",
                "fire whirl", "bonfire", "blaze", "fire whoosh big", "flame burst", "fire ignite", "gas ignite",
                "fire flare up", "flame thrower", "fire jet", "burning", "fire flutter", "flaming arrow",
                "fire arrow", "fire pass by"],
    "phoenix_wing": ["wing flap", "wings", "flapping wings", "wing flaps", "bird wings", "hawk wings",
                     "creature wings", "large wings", "wings flapping", "wing beat", "flying bird wings"],
    "phoenix_cry": ["hawk screech", "eagle screech", "eagle", "hawk", "falcon", "raptor", "bird screech",
                    "prehistoric bird", "pterodactyl", "bird of prey", "vulture"],
}
SOURCE = {
    "phoenix": ["fire", "flame", "burn", "blaze", "torch", "ember", "inferno", "ignit", "bonfire", "blowtorch",
                "combust", "scorch", "flamethrower"],
    "phoenix_wing": ["wing", "flap"],
    "phoenix_cry": ["hawk", "eagle", "falcon", "raptor", "screech", "prehistoric bird", "pterodactyl",
                    "bird of prey", "vulture"],
}
DENY = {
    "phoenix": DESIGNED + ["door", "boat", "stealth", "synth", "magic", "water", "hose", "extinguisher", "rain", "gun", "match", "matches",
                           "candle", "rocket", "thunder", "lava", "camera", "flash", "metal", "pig", "hollow",
                           "eerie", "kitchen", "stove", "pan", "incense", "tires", "car", "computer", "plastic",
                           "boil", "engine", "jet"],
    "phoenix_wing": DESIGNED + ["insect", "bee", "fly", "flies", "mosquito", "pigeon", "bat", "bats", "metal",
                                "aircraft", "plane", "flag", "cloth", "cape", "parachute", "file", "folder",
                                "paper", "mail", "box", "lid", "door", "fan", "baseball", "squawks", "squeak",
                                "squeaks", "squeaky", "chicken", "duck", "goose", "dove", "sparrow", "small"],
    "phoenix_cry": DESIGNED + ["metal", "dumpster", "dumpser", "lid", "robot", "servo", "voice", "voices", "scream", "screams", "yell", "yells",
                               "elephant", "macaw", "parrot", "cockatiel", "jungle", "raven", "crow", "owl",
                               "chirping", "chirp", "tweeting", "song", "train", "steam", "whistle", "snow geese",
                               "geese", "goose", "chicken", "duck", "seagull", "gull", "pigeon", "interior"],
}
UNBAN = {"phoenix_wing": ["bird"], "phoenix_cry": ["bird", "dinosaur"]}  # the firebird's wings and cry: form only
# (CLAP hears any whoosh as flames and any thump as rocks: those negatives stay off whooshy or thumpy sources,
# whose titles already prove what they are)
NOT = {"phoenix": ["water", "ice", "metal"], "phoenix_wing": ["water", "metal", "ice"],
       "phoenix_cry": ["metal", "water", "fire"]}
GENERIC = {"phoenix": "the sound of a huge fire roaring and swelling", "wings": "the sound of big wings flapping"}

SLOTS = {
    # M1: a wing-beat swipe aligned by its peak to Hit (the firebird's talons), embers crackling, a flame burst
    # (the hits may use other takes of Flame's fire series: the library has almost no other impact-grade fire)
    "phoenix.m1.swish": ("whoosh", "phoenix_wing", "a big wing beating down fast with a heavy whoosh",
                         {"noise": 0.3, "events": 3}),
    "phoenix.m1.tail": ("cast", "phoenix", "embers and flames crackling as a fire flutters", {"noise": 0.6,
                        "events": 12, "takes": 2}),
    "phoenix.m1.hit": ("impact", "phoenix", "a burst of flame striking with a crackling roar", {"noise": 0.3,
                       "events": 4, "takes": 2, "first": True, "share": True, "len": (0.08, 2.0)}),
    "phoenix.m1.fin": ("impact", "phoenix", "a big fire burst erupting with a roar", {"noise": 0.3, "events": 5, "takes": 2, "first": True, "share": True}),
    # skills: the burning feathers' flight (also the glide; their bursts are m1.hit), the rebirth flame, the rise
    "phoenix.flame": ("loop", "phoenix", "a large fire burning and roaring steadily in the wind", {"takes": 2}),
    "phoenix.rebirth": ("crash", "phoenix", "a huge warm whoomph of fire rising, flames swelling up",
                        {"noise": 0.4, "events": 6, "takes": 2}),
    "phoenix.rise": ("whoosh", "phoenix_wing", "huge wings flapping hard to lift off, a powerful whoosh",
                     {"noise": 0.3, "events": 4}),
    # the form: fire gathering, the eruption it bursts out of, its screech, its wings, the collapse
    "phoenix.form.charge": ("cast", "phoenix", "a fire roaring louder and louder as it grows into a blaze",
                            {"noise": 0.6, "takes": 2}),
    "phoenix.form.erupt": ("crash", "phoenix", "a massive eruption of fire, a huge roaring flame burst",
                           {"noise": 0.5, "events": 6, "takes": 2}),
    "phoenix.form.cry": ("crash", "phoenix_cry", "a hawk screeching, a loud piercing raptor cry",
                         {"noise": 0.5, "events": 6, "len": (0.3, 12.0)}),
    "phoenix.form.wing": ("whoosh", "phoenix_wing", "big wings flapping hard with a heavy whoosh",
                          {"noise": 0.3, "events": 4}),
}

DRAFT = {
    "phoenix.m1.1-3": [("phoenix.m1.swish", "release", "peak", "pitches 1.06, 0.97, 1.1"),
                       ("phoenix.m1.tail", "release", "start", "vol 0.35, span 0.5"),
                       ("phoenix.m1.hit", "impact", "start", "")],
    "phoenix.m1.4": [("phoenix.m1.swish", "release", "peak", "pitch 0.9"), ("phoenix.m1.tail", "release", "start",
                     "span 1.0"), ("phoenix.m1.fin", "impact", "start", ""), ("boom.heavy", "impact", "start",
                     "0.35")],
    "phoenix_talon": [("phoenix.m1.swish", "release", "peak", "three slashes, pitches 1.08, 0.98, 1.14"),
                      ("phoenix.m1.tail", "release", "start", "span 0.6"), ("phoenix.m1.hit", "impact", "start",
                      "")],
    "flame_feather": [("phoenix.m1.swish", "release", "peak", "one per feather, pitches 1.15, 1.05, 1.1"),
                      ("phoenix.flame", "loop-start", "", "travel, pitch 1.2"),
                      ("phoenix.m1.hit", "impact", "start", "shot end, pitch 1.1")],
    "rebirth_flame": [("phoenix.form.charge", "charge", "start", "span 0.6"),
                      ("phoenix.rebirth", "effect:heal", "start", "the flame swells as it heals, span 2.5")],
    "phoenix_form": [("phoenix.form.charge", "charge", "end", "the riser"), ("phoenix.form.erupt", "release",
                     "start", "span 2.5"), ("ult.boom", "release", "start", "0.7"),
                     ("phoenix.form.cry", "effect:transform", "start", "the bird bursts out screeching")],
    "phoenix form attacks": [("phoenix.form.wing", "form", "peak", "a wing beat under every move in form"),
                             ("phoenix.form.cry", "form", "start", "on X in form, vol 0.5, span 1")],
    "form_end": [("phoenix.rebirth", "effect:form_end", "start", "the flame collapsing: pitch 0.75, span 2.5, fade 1.5")],
    "ash_rise": [("phoenix.rise", "release", "peak", "the leap"), ("phoenix.flame", "loop-start", "",
                 "the glide, glideSeconds"), ("land.thud", "land", "start", "")],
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
# Locked to src/client/Arts/Phoenix.luau and PactForms (the effects the owner approved): M1 talon strikes on Hit (0.167,
# the kick 0.233); Phoenix Talon's rakes on its pulses 0.30/0.35/0.40, the phantom phoenix bursting out on the third
# and exploding into feathers at 0.9, the scars burning to ~3 s; Flame Feather's three throws 0.30/0.42/0.54 (three
# shots); Rebirth Flame's death 0 to 0.3, the rebirth on Hit (the pillar, the wings beating once at ~0.8, the circle
# of flames from 1.4); the transformation's charge 0 to 1.0, the burst on Hit 1.0 (the roar on the wing downbeat),
# then the transform effect: the screech 1.15 to 2.05 and the embers raining to 3.2; Ash Rise's launch on Hit, the
# wings bursting open at the apex (0.98 at this jump's gravity) and the glide to 4.98 with a wing beat every 0.7 s.
# Roles as the sword's: a wing beat peaking on the release, a fire crackle after, the flame burst on the body; the
# bird's screech only for the bird; boom.heavy only under the finisher and the rebirth, ult.boom once (the
# transformation). In form every move adds the bird's wing downbeat on its hit (form layers; PactForms acts it out).
_FORM_WING = [L("phoenix.form.wing", "Hit", "peak", 0.55, 0.9, 0.9)]
RECIPES = {}
for _i, _p in ((1, 1.06), (2, 1.12), (3, 0.97)):
    RECIPES[f"phoenix.m1.{_i}"] = recipe(
        f"Talon strike {_i} (M1 {_i})",
        cast=[L("phoenix.m1.swish", "Hit", "peak", 0.75, _p, 0.9),
              L("phoenix.m1.tail", "Hit", "start", 0.3, _p, 0.45, 0.2)],
        hit=[H("phoenix.m1.hit", 0.8, _p)],
        form=[L("phoenix.form.wing", "Hit", "peak", 0.4, 0.95 + 0.05 * _i, 0.8)])
# the kick: a wide sweeping wing whoosh peaking on Hit, a second, bigger wing beat just after, a longer crackle tail
# to 0.9; the big flame burst and the one boom on the body
RECIPES["phoenix.m1.4"] = recipe(
    "Talon kick (M1 4)",
    cast=[L("phoenix.m1.swish", "Hit", "peak", 0.8, 0.9, 0.9),
          L("phoenix.form.wing", "Hit+0.03", "peak", 0.6, 1.0, 0.8),
          L("phoenix.m1.tail", "Hit+0.05", "start", 0.4, 0.95, 0.9, 0.4)],
    hit=[H("phoenix.m1.fin", 0.8), H("boom.heavy", 0.35)],
    form=[L("phoenix.form.wing", "Hit", "peak", 0.45, 0.85, 0.9)])
# Z: a fire inhale (0 to 0.3); rake 1's wing-snap peaks on Hit, rake 2 (pitched up) on 0.35; rake 3 on 0.40 tears the
# biggest burst of fire as the phantom phoenix bursts out crying; it flies on and explodes into feathers at 0.9; the
# three scars crackle to ~2.9
RECIPES["phoenix_talon"] = recipe(
    "Phoenix Talon (Z)",
    cast=[L("phoenix.form.charge", 0.0, "start", 0.4, 1.0, 0.28, 0.05),
          L("phoenix.m1.swish", "Hit", "peak", 0.65, 1.08, 0.9),
          L("phoenix.m1.swish", "Hit+0.05", "peak", 0.6, 1.2, 0.9),
          L("phoenix.form.erupt", "Hit+0.1", "start", 0.6, 1.15, 1.0, 0.4),
          L("phoenix.form.cry", "Hit+0.1", "start", 0.4, 1.15, 0.8, 0.3),
          L("phoenix.m1.fin", "Hit+0.6", "peak", 0.55, 1.1, 1.2, 0.3),
          L("phoenix.m1.tail", "Hit+0.35", "start", 0.3, 1.0, 2.3, 1.1)],
    hit=[_hit("phoenix.m1.hit", 0.5, 1.05, 0.45)],
    form=_FORM_WING)
# X: the fan of feathers flicks open with a soft whoomph (0 to 0.3); three throws, each a wing-flick whip peaking on
# its release (0.30/0.42/0.54), each pitched up; every feather roars as it flies; where each lands a flame burst and
# a crackle
RECIPES["flame_feather"] = recipe(
    "Flame Feather (X)",
    cast=[L("phoenix.rise", 0.02, "start", 0.4, 1.25, 0.3, 0.1),
          L("phoenix.form.charge", 0.05, "start", 0.35, 1.1, 0.25, 0.05),
          L("phoenix.m1.swish", "Hit", "peak", 0.6, 1.15, 0.9),
          L("phoenix.m1.swish", "Hit+0.12", "peak", 0.6, 1.22, 0.9),
          L("phoenix.m1.swish", "Hit+0.24", "peak", 0.7, 1.3, 0.9)],
    travel="phoenix.flame",
    shot=[H("phoenix.m1.fin", 0.7, 1.1), _hit("phoenix.m1.tail", 0.3, 1.0, 1.4, 0.05)],
    hit=[_hit("phoenix.m1.hit", 0.55, 1.1, 0.6)],
    form=[L("phoenix.form.wing", "Hit", "peak", 0.5, 0.95, 0.9),
          L("phoenix.form.cry", "Hit", "start", 0.3, 1.1, 0.8, 0.3)])
# C: the death: fire drawn inward, deep and soft (0 to 0.22); the rebirth on Hit: a huge fire burst with the one boom
# under it and the long phoenix cry soaring over it; the wings beat once at ~0.8; the circle of flames crackles from
# 1.4 to 3.2 (the heal effect blooms on the body as the server's heal lands)
RECIPES["rebirth_flame"] = recipe(
    "Rebirth Flame (C)",
    cast=[L("phoenix.form.charge", 0.0, "start", 0.45, 0.8, 0.22, 0.06),
          L("phoenix.form.erupt", "Hit", "start", 0.75, 1.05, 1.4, 0.6),
          L("boom.heavy", "Hit", "start", 0.4),
          L("phoenix.form.cry", "Hit+0.05", "start", 0.45, 1.0, 1.2, 0.4),
          L("phoenix.form.wing", "Hit+0.5", "peak", 0.6, 0.9, 0.9),
          L("phoenix.rebirth", "Hit+1.1", "start", 0.5, 0.9, 1.8, 1.0)],
    form=[L("phoenix.form.wing", "Hit", "peak", 0.5, 0.85, 0.9)])
# V (into the form): the riser of fire swallowing the caster (0 to 1.0); on Hit the eruption, the roar on the wing
# downbeat, over the one deep boom (the transform effect brings the screech and the embers). V again in the form is
# the way out: its form layers are the bird folding its wings round itself, glowing (a wing fold at 0.15, fire
# gathering into the burst at 1.0, which the form_end effect sounds)
RECIPES["phoenix_form"] = recipe(
    "Phoenix Form (V, transform)",
    cast=[L("phoenix.form.charge", "Hit", "end", 0.7, 0.9, 0.9),
          L("phoenix.form.erupt", "Hit", "start", 0.95, 0.85, 3.0, 1.0),
          L("ult.boom", "Hit", "start", 0.8)],
    form=[L("phoenix.form.wing", 0.15, "peak", 0.6, 0.8, 1.0),
          L("phoenix.rebirth", "Hit", "end", 0.45, 1.1, 0.75)])
# F: fire gathering under the feet (0 to 0.3); the launch on Hit (a geyser roar of fire and a deep thump); at the apex
# (0.98) the wings burst open (a big wing snap, a fwoomp of fire, a short cry); the glide's fire bed with a heavy wing
# beat every 0.7 s; the wings dissolve into burning feathers at 4.98
RECIPES["ash_rise"] = recipe(
    "Ash Rise (F)",
    cast=[L("phoenix.form.charge", 0.0, "start", 0.4, 1.0, 0.3, 0.05),
          L("phoenix.rebirth", "Hit", "start", 0.75, 1.2, 0.9, 0.3),
          L("land.thud", "Hit", "start", 0.55),
          L("phoenix.rise", "Hit+0.68", "peak", 0.8, 0.85),
          L("phoenix.form.erupt", "Hit+0.68", "start", 0.5, 1.25, 0.8, 0.3),
          L("phoenix.form.cry", "Hit+0.7", "start", 0.3, 1.2, 0.6, 0.25)]
    + [L("phoenix.m1.swish", f"Hit+{dt}", "peak", 0.35, p, 0.9)
       for dt, p in ((1.38, 0.8), (2.08, 0.78), (2.78, 0.82), (3.48, 0.78), (4.18, 0.8))]
    + [L("phoenix.m1.tail", "Hit+4.68", "start", 0.35, 1.0, 1.0, 0.6)],
    loop=("phoenix.flame", "Hit+0.68", 4.0),
    form=[L("phoenix.form.wing", "Hit", "peak", 0.6, 0.85, 0.9)])
# the server's effects: the heal blooming on the body (a bright crackle over flames swelling in), the bird coming out
# (its screech 1.15 to 2.05 after the cast's burst, a wing downbeat, embers raining to 3.2), and the bird bursting into
# embers when the form ends
EFFECTS = {
    "heal": effect("Rebirth Flame: the heal", [L("phoenix.m1.tail", 0.0, "start", 0.45, 1.15, 1.2, 0.6),
                                               L("phoenix.rebirth", 0.0, "start", 0.35, 1.25, 1.2, 0.6)]),
    "transform": effect("Phoenix Form: the bird comes out", [
        L("phoenix.form.wing", 0.05, "peak", 0.5, 0.8, 1.0),
        L("phoenix.form.cry", 0.15, "start", 0.85, 1.0, 1.9, 0.5),
        L("phoenix.m1.tail", 0.4, "start", 0.4, 1.0, 2.0, 1.0)]),
    "form_end": effect("Phoenix Form: bursting into embers", [
        L("phoenix.form.erupt", 0.0, "start", 0.8, 1.15, 1.6, 0.6),
        L("boom.heavy", 0.0, "start", 0.45),
        L("phoenix.m1.tail", 0.2, "start", 0.4, 1.0, 1.6, 0.8)]),
    # the flames streaming off the bird while the form lasts (SoundController loops it from the transform until the
    # form ends; the span is only for the board's one-shot listen)
    "form_loop": effect("Phoenix Form: flames while in form",
                        [L("phoenix.flame", 0.0, "start", 0.35, 1.0, 4.0, 1.0)]),
}

# each recipe's level (_level), measured on the offline mix (tools/sound_ear.py render's own mix, every option, plus
# random variant draws): its peak lands at 0.86 for M1 strikes, 0.93 for finishers and skills, 0.96 for ultimates
# (0.6 to 0.8 for the small effects), and no draw of variants goes past about 1.07
FIT = {
    'phoenix.m1.1': 1.096,
    'phoenix.m1.2': 1.085,
    'phoenix.m1.3': 1.093,
    'phoenix.m1.4': 0.93,
    'phoenix_talon': 0.709,
    'flame_feather': 0.965,
    'rebirth_flame': 0.855,
    'phoenix_form': 0.776,
    'ash_rise': 1.018,
    'heal': 2.265,
    'transform': 0.882,
    'form_end': 0.918,
    'form_loop': 2.561,
}
for _k, _s in FIT.items():
    _level(RECIPES[_k] if _k in RECIPES else EFFECTS[_k], _s)
