"""Tempest (water, legendary): a storm at sea. Howling storm wind and squalls, driving rain on water, rough storm
waves crashing, sea spray, thunder rolling over the sea, a waterspout's roaring column. Never Tide's single
splashes, never Cloud's gentle rain, never Lightning's dry electric cracks: wet, violent, roaring weather.

Library (2026-11-08): Rain On Water 17, Heavy Rain 10, Rainstorm Heavy Summer Downpour, Rain Very Hard Splattery;
storm and gale winds; storm surf and wave crashes outside Tide's families; Thunder And Rain, Thunder Constant Huge
Hissing Strikes; water gushes and geysers for the spout.
"""
from arts.common import DESIGNED
from kit import H, L, recipe

GROUP = "Tempest"
ITEM = "tempest"
IDENTITY = "tempest"
LEVEL = {"gain": 1.3, "near": 16}

POOLS = {
    "tempest": ["storm", "storm wind", "hurricane", "hurricane wind", "gale", "gale wind", "squall", "windstorm",
                "wind storm", "typhoon", "tropical storm", "storm gusts", "howling storm", "strong wind",
                "wind", "wind whoosh", "wind gust", "wind howl", "whirlwind", "wind swirl", "storm wind", "gust", "atmosphere", "clouds swirl"],
    "tempest_thunder": ["thunder", "thunder and rain", "thunderstorm", "thunder rumble", "thunder storm",
                        "thunder crack", "thunder light rain", "rolling thunder"],
    "tempest_water": ["water splash", "big splash", "water impact", "water slap", "splash", "storm waves", "ocean storm", "sea storm", "rough sea", "stormy sea", "big waves",
                      "waves crashing", "wave crash big", "sea spray", "ocean spray", "water gush", "geyser",
                      "waterspout", "water column", "water jet", "rain on water", "heavy rain", "rainstorm",
                      "downpour", "driving rain", "torrential rain", "thunder and rain", "thunderstorm rain",
                      "thunder storm"],
}
SOURCE = {
    "tempest": ["storm", "hurricane", "gale", "squall", "typhoon", "wind", "gust", "howl", "tempest", "swirl",
                "whirl", "atmosphere", "tornado", "blustery"],
    "tempest_thunder": ["thunder"],
    "tempest_water": ["storm", "wave", "surf", "sea", "ocean", "spray", "gush", "geyser", "spout", "jet",
                      "rain", "downpour", "torrent", "splash"],
}
DENY = {
    "tempest_thunder": DESIGNED + ["synth", "soccer", "acme", "lion", "spring", "artillery", "gun", "static",
                                   "transform", "zapping", "zaps", "crows", "british", "train", "reverse", "reversed"],
    "tempest": DESIGNED + ["sonic", "cosmic", "melodic", "longing", "winding", "wrench", "ratchet", "gear", "acme", "whistle", "siren", "crows", "british", "train", "drain", "door", "window",
                           "interior", "tunnel", "turbo", "shaft", "basement", "eerie", "spooky", "gods", "choral",
                           "chime", "chimes", "flag", "sail", "rope", "desert", "sand", "dust", "fire", "magic",
                           "lightning", "zaps", "electric", "data", "space", "synth", "swish", "rain", "fingers",
                           "cloth", "wood", "pig"],
    "tempest_water": DESIGNED + ["searing", "sear", "seal", "seat", "season", "search", "acme", "whistle", "siren", "crows", "british", "train", "drain", "window",
                                 "canvas", "raincoat", "umbrella", "roof", "gutter", "vehicle", "porch", "traffic",
                                 "leaves", "grass", "drizzle", "light", "gentle", "distant", "bath", "tub", "hose",
                                 "faucet", "sink", "pool", "kitchen", "spray bottle", "spray can", "aerosol",
                                 "paint", "car", "wash", "lion", "synth", "zapping", "static", "transform",
                                 "fire", "lava", "sand", "pig", "bubble", "bubbles", "underwater", "hockey",
                                 "puddle", "mud", "drip", "drops", "jet ski", "seahorse"],
}
# (CLAP hears any whoosh as flames and any thump as rocks: those negatives stay off whooshy or thumpy sources,
# whose titles already prove what they are)
NOT = {"tempest_thunder": ["water", "metal", "ice"], "tempest": ["metal", "ice"], "tempest_water": ["fire", "metal", "ice"]}
GENERIC = {"tempest": "the sound of a violent storm with roaring wind and heavy rain"}

SLOTS = {
    # M1: a gusting squall aligned by its peak to Hit, spray hissing after, a slap of storm water on the target
    "tempest.m1.swish": ("whoosh", "tempest", "a violent gust of storm wind whooshing past",
                         {"noise": 0.4, "events": 3}),
    "tempest.m1.tail": ("cast", "tempest_water", "sea spray hissing and rain spattering", {"noise": 0.7,
                        "events": 14}),
    "tempest.m1.hit": ("impact", "tempest_water", "a wave of storm water slapping hard against a body",
                       {"noise": 0.6, "events": 3, "len": (0.1, 4.0)}),
    "tempest.m1.fin": ("impact", "tempest_water", "a big storm wave crashing down hard", {"noise": 0.6,
                       "events": 4, "len": (0.1, 4.0)}),
    # skills: the squall blade, the waterspout lance, the eye of the storm, the wave ride
    "tempest.spout": ("crash", "tempest_water", "a waterspout roaring up, a column of rushing water and spray",
                      {"noise": 0.5, "events": 6}),
    "tempest.eye": ("loop", "tempest", "a swirling storm wind howling round and round"),
    "tempest.gust": ("impact", "tempest_water", "a heavy blast of storm water and spray slamming",
                     {"noise": 0.6, "events": 4, "len": (0.1, 4.0)}),
    "tempest.ride": ("loop", "tempest_water", "riding rough storm waves, spray and roaring water"),
    # the ultimate: the storm gathering, thunder over the sea, the hurricane, a giant wave, rain after
    "tempest.charge": ("cast", "tempest", "a storm gathering, the wind rising to a roaring howl", {"noise": 0.6}),
    "tempest.thunder": ("crash", "tempest_thunder", "thunder crashing loudly in a storm with pouring rain",
                        {"noise": 0.6, "events": 6}),
    "tempest.hurricane": ("loop", "tempest", "a hurricane, a roaring violent wind blowing constantly"),
    "tempest.wave": ("crash", "tempest_water", "a giant storm wave crashing down with a roar",
                     {"noise": 0.5, "events": 6}),
    "tempest.after": ("after", "tempest_water", "heavy rain pouring onto the sea as a storm passes"),
    # phase 2 (2026-11-09): a real rain bed (tempest.after came out as surf): the downpour under Typhoon, Eye of the
    # Storm and Squall Blade
    "tempest.rain": ("after", "tempest_water", "heavy rain pouring down hard in a storm",
                     {"need": ["heavy rain", "rain on water", "rainstorm heavy", "rain heavy", "rain very hard",
                               "downpour"]}),
}

DRAFT = {
    "tempest.m1.1-3": [("tempest.m1.swish", "release", "peak", "pitches 1.04, 0.97, 1.08"),
                       ("tempest.m1.tail", "release", "start", "vol 0.35, span 0.5"),
                       ("tempest.m1.hit", "impact", "start", "")],
    "tempest.m1.4": [("tempest.m1.swish", "release", "peak", "pitch 0.88"), ("tempest.m1.tail", "release",
                     "start", "span 1.0"), ("tempest.m1.fin", "impact", "start", ""),
                     ("boom.heavy", "impact", "start", "0.35")],
    "squall_blade": [("tempest.m1.swish", "release", "peak", "three cuts, pitches 1.12, 1.0, 1.18 (sharper)"),
                     ("tempest.m1.tail", "release", "start", "span 0.6"), ("tempest.m1.hit", "impact", "start", "")],
    "waterspout_lance": [("tempest.charge", "charge", "start", "span 0.5"), ("tempest.spout", "release", "start",
                         "span 2"), ("tempest.m1.fin", "impact", "start", "launches")],
    "eye_of_the_storm": [("tempest.eye", "loop-start", "", "while it lasts"), ("tempest.gust", "pulse", "start",
                         "vol 0.6"), ("tempest.m1.tail", "aftermath", "start", "span 1.5")],
    "typhoon": [("tempest.charge", "charge", "end", "the riser"), ("tempest.thunder", "release", "start",
                "span 3"), ("ult.boom", "release", "start", "0.7"), ("tempest.hurricane", "loop-start", "",
                "the funnels, through the pulses"), ("tempest.wave", "last-pulse", "start", "span 3"),
                ("tempest.after", "aftermath", "start", "span 6, fade 2")],
    "wave_ride": [("tempest.m1.fin", "release", "start", "the start, vol 0.7"), ("tempest.ride", "loop-start", "",
                  "loop seconds 0")],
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
# Locked to src/client/Arts/Tempest.luau (the effect the owner approved): M1 contact on Hit (0.167, the finisher 0.233
# with its bolt 0.02 later); Squall Blade's blades on its pulses 0.30/0.35/0.40 and the squall cloud's strikes at
# 0.40/0.47/0.56, the downpour to 2.2; Waterspout Lance on Hit (the hero spout on the pulse 0.33), the water crashing
# back from 0.75; Eye of the Storm's wall on Hit holding 3 s (pulses 0.30 to 0.90), its collapse at 3.3; Typhoon's
# bolt to the hand at 0.5, pre-strikes 0.62/0.76/0.88, the touchdown on Hit 1.0, seven strikes 1.0 to 2.2, the funnel
# letting go at 2.32 and the water slamming down at 2.47, rain 0.4 to 5.5; Wave Ride bursts out on Hit, rides 4 s
# with a bolt into the wake every 0.9 s and crashes forward at 4.3. Roles as the sword's: a wet gust peaking on the
# release, spray after, storm water slapping the body; thunder for the strikes (each its own pitch); boom.heavy only
# under the finisher and the heavy blasts, ult.boom once (the typhoon's touchdown).
RECIPES = {}
for _i, _p in ((1, 1.04), (2, 0.97), (3, 1.1)):
    RECIPES[f"tempest.m1.{_i}"] = recipe(
        f"Squall palm {_i} (M1 {_i})",
        cast=[L("tempest.m1.swish", "Hit", "peak", 1.2, _p, 0.8),
              L("tempest.gust", "Hit", "peak", 0.35, _p + 0.1, 0.7, 0.2)],
        hit=[_hit("tempest.m1.hit", 0.75, _p, 1.2)])
# both palms throw storm water and a bolt drops onto the target 0.02 s after the hit (its crack peaks there): the
# splash crown and the one boom on the body
RECIPES["tempest.m1.4"] = recipe(
    "Squall finisher (M1 4)",
    cast=[L("tempest.m1.swish", "Hit", "peak", 1.3, 0.9, 0.8),
          L("tempest.thunder", "Hit+0.02", "peak", 0.55, 1.1, 1.4, 0.6)],
    hit=[_hit("tempest.m1.hit", 0.75, 0.9, 1.4), H("boom.heavy", 0.3)])
# Z: storm wind whipping up (0 to 0.3); three wet slashes of sea water, each peaking on its blade's hit (the second
# higher); the squall cloud answers the third with a close thunder crack and the boom (0.40) and a last crack trailing
# into rolling thunder (0.56); the downpour hisses to 2.2
RECIPES["squall_blade"] = recipe(
    "Squall Blade (Z)",
    cast=[L("tempest.charge", 0.0, "start", 0.5, 1.1, 0.32, 0.06),
          L("tempest.gust", "Hit", "peak", 0.5, 1.0, 0.7, 0.15),
          L("tempest.gust", "Hit+0.05", "peak", 0.45, 1.12, 0.7, 0.15),
          L("tempest.gust", "Hit+0.1", "peak", 0.5, 0.95, 0.7, 0.2),
          L("tempest.thunder", "Hit+0.1", "peak", 0.65, 1.1, 0.9, 0.4),
          L("boom.heavy", "Hit+0.1", "start", 0.3),
          L("tempest.thunder", "Hit+0.26", "peak", 0.45, 0.95, 2.0, 1.0),
          L("tempest.rain", "Hit+0.3", "start", 0.45, 1.0, 1.6, 0.8)],
    hit=[_hit("tempest.m1.hit", 0.4, 1.0, 0.4)])
# X: wind drawn into the hand, rising to the release; the drilling waterspout roars out on Hit with a lightning snap
# through its core; spouts burst up down the line, each further and quieter; the hero spout's boom on the pulse; tons
# of water crash back down from 0.75 to 2.8
RECIPES["waterspout_lance"] = recipe(
    "Waterspout Lance (X)",
    cast=[L("tempest.charge", "Hit", "end", 0.55, 1.1, 0.3),
          L("tempest.spout", "Hit", "peak", 0.7, 0.95, 1.3, 0.5),
          L("tempest.thunder", "Hit", "peak", 0.55, 1.2, 0.6, 0.3),
          L("tempest.gust", "Hit+0.06", "peak", 0.35, 0.9, 0.6, 0.15),
          L("tempest.gust", "Hit+0.13", "peak", 0.25, 0.85, 0.6, 0.15),
          L("boom.heavy", "Hit+0.03", "start", 0.35),
          L("tempest.after", "Hit+0.45", "start", 0.45, 1.0, 2.1, 1.0)],
    hit=[_hit("tempest.m1.hit", 0.6, 0.95, 0.9)])
# C: the howl rising into the release; the storm wall erupts on Hit (a huge whoosh of water bursting up all round, a
# thunder crack, the boom); the storm roars round the caster for the shield's 3 s with rain driving through it; the sea
# dragged inward on each later pulse (each its own pitch); the wall crashes down at 3.3
RECIPES["eye_of_the_storm"] = recipe(
    "Eye of the Storm (C)",
    cast=[L("tempest.charge", "Hit", "end", 0.55, 1.0, 0.3),
          L("tempest.spout", "Hit", "peak", 0.7, 0.85, 1.2, 0.5),
          L("tempest.thunder", "Hit", "peak", 0.55, 1.0, 1.0, 0.5),
          L("boom.heavy", "Hit", "start", 0.3),
          L("tempest.gust", "Hit+0.2", "peak", 0.4, 0.9, 0.6, 0.15),
          L("tempest.gust", "Hit+0.4", "peak", 0.4, 1.0, 0.6, 0.15),
          L("tempest.gust", "Hit+0.6", "peak", 0.45, 0.85, 0.6, 0.15),
          L("tempest.rain", "Hit+0.1", "start", 0.35, 1.0, 3.0, 1.0),
          L("tempest.spout", "Hit+3.0", "peak", 0.8, 0.9, 1.9, 0.8)],
    loop=("tempest.eye", "Hit", 3.0),
    hit=[_hit("tempest.m1.hit", 0.5, 0.95, 0.5)])
# V: the storm riser (wind building to a howl, 0 to 1.0) and the rain from 0.4; the bolt strikes the caster's hand at
# 0.5 and a pre-strike comes at 0.88 (one, short: the touchdown's crack never needs a fourth copy of the thunder); on
# Hit the loudest crack in the game over the one deep boom and the funnel's water roar; the funnel spins (the bed)
# while strikes hammer the area (cracks and splashes in turn, each its own pitch, the last the biggest); it lets go at
# 2.32 (a groaning whoosh) and the wave's crest slams down on 2.47 with the sea rushing out after; the rain eases to 5.5
RECIPES["typhoon"] = recipe(
    "Typhoon (V, ultimate)",
    cast=[L("tempest.charge", "Hit", "end", 0.6, 0.85, 0.85),
          L("tempest.rain", 0.4, "start", 0.35, 1.0, 5.1, 1.5),
          L("tempest.thunder", 0.5, "peak", 0.6, 1.2, 0.42, 0.12),
          L("tempest.thunder", 0.88, "peak", 0.42, 1.25, 0.45, 0.1),
          L("tempest.thunder", "Hit", "peak", 0.75, 0.9, 3.0, 1.5),
          L("ult.boom", "Hit", "start", 0.7),
          L("tempest.spout", "Hit", "peak", 0.5, 0.8, 1.6, 0.8),
          L("tempest.thunder", "Hit+0.2", "peak", 0.35, 1.15, 0.45, 0.15),
          L("tempest.gust", "Hit+0.4", "peak", 0.35, 1.0, 0.6, 0.15),
          L("tempest.thunder", "Hit+0.6", "peak", 0.35, 1.05, 0.45, 0.15),
          L("tempest.gust", "Hit+0.8", "peak", 0.35, 0.9, 0.6, 0.15),
          L("tempest.gust", "Hit+1.0", "peak", 0.35, 0.95, 0.7, 0.15),
          L("tempest.thunder", "Hit+1.2", "peak", 0.55, 0.95, 1.2, 0.5),
          L("tempest.charge", "Hit+1.32", "start", 0.45, 0.7, 0.6, 0.3),
          L("tempest.wave", "Hit+1.47", "peak", 0.75, 0.95),
          L("tempest.after", "Hit+1.6", "start", 0.45, 1.0, 4.0, 2.0)],
    loop=("tempest.hurricane", "Hit", 1.4),
    hit=[_hit("tempest.m1.hit", 0.3, 0.95, 0.4)])
# F: water swirling up round the feet (0 to 0.3); the eruption under the feet on Hit (a big water burst, a crack from
# above); the surf bed for the ride (4 s); a bolt flicks into the wake every 0.9 s; the wave crashes forward at 4.3
RECIPES["wave_ride"] = recipe(
    "Wave Ride (F)",
    cast=[L("tempest.m1.tail", 0.0, "start", 0.35, 1.0, 0.3, 0.05),
          L("tempest.spout", "Hit", "peak", 0.8, 1.05, 1.0, 0.4),
          L("tempest.thunder", "Hit", "peak", 0.55, 1.15, 0.8, 0.3)]
    + [L("tempest.thunder", f"Hit+{dt}", "peak", 0.35, p, 0.5, 0.15)
       for dt, p in ((0.9, 1.3), (1.8, 1.22), (2.7, 1.35), (3.6, 1.25))]
    + [L("tempest.spout", "Hit+4.0", "peak", 0.75, 0.95, 1.5, 0.6)],
    loop=("tempest.ride", "Hit", 0))
EFFECTS = {}

# each recipe's level (_level), measured on the offline mix (tools/sound_ear.py render's own mix, every option, plus
# random variant draws): its peak lands at 0.86 for M1 strikes, 0.93 for finishers and skills, 0.96 for ultimates
# (0.6 to 0.8 for the small effects), and no draw of variants goes past about 1.07
FIT = {
    'tempest.m1.1': 0.969,
    'tempest.m1.2': 0.995,
    'tempest.m1.3': 0.935,
    'tempest.m1.4': 0.874,
    'squall_blade': 0.753,
    'waterspout_lance': 0.814,
    'eye_of_the_storm': 0.72,
    'typhoon': 0.756,
    'wave_ride': 0.829,
}
for _k, _s in FIT.items():
    _level(RECIPES[_k] if _k in RECIPES else EFFECTS[_k], _s)
