"""Gust (air, a Common Art whose sounds were rebuilt to the Arts' bar, the owner 2026-11-10: "make the sounds better
for these four just like you did with the other arts"): clean, fast air. A sharp whoosh of wind off the hand, air
sucked in before a blast, the thump of a pressure wave, a ball of wind rushing down its line and bursting, a shell of
wind spinning round the body, a howl building into a tornado's roar, a rush of air straight up, and after every move
the wind it stirred trailing away. Never Tempest's storm rain and thunder, never Cloud's rumble, never Sound's booms
and rings, never Smoke's steam hiss.

The effects are unchanged (PowerFX `gust`): only the sounds were rebuilt, on the effect's own beats.

Gust was a Phase 1 group: its pool "air", its slots and its recipes moved here from slots.py and recipes.py (the old
air_palm.*, gust_shot.*, air_shield.*, tornado.*, updraft.* slots are gone; gust.m1.* were picked again). Its tab
stays where it was on the board (recipes.GROUPS).
"""
from arts.common import DESIGNED
from kit import H, L, recipe

GROUP = "Gust"
ITEM = "gust"
IDENTITY = "air"
LEVEL = {"gain": 1.3, "near": 16}

POOLS = {
    "air": ["wind gust", "wind whoosh", "air burst", "air blast", "whoosh", "wind", "gust", "whirlwind", "tornado",
            "air whoosh", "wind howl", "swoosh", "air pressure", "wind swirl", "storm wind", "air suck",
            # 2026-11-10: the Art-level pass
            "gust of wind", "wind blast", "wind burst", "whoosh airy", "whoosh by", "whoosh fast", "whoosh deep",
            "howling wind", "wind howling", "wind roar", "roaring wind", "wind rush", "rushing wind", "wind swell",
            "twister", "cyclone", "vortex", "wind tunnel", "strong wind", "heavy wind", "blustery wind",
            "mountain wind", "wind gusts", "air rush", "air swoosh", "swish", "whoosh pass by", "airy whoosh",
            "wind pass by", "reverse whoosh", "whoosh suck", "wind rising", "whoosh rising", "wind whip",
            "wind strong gusts", "gale", "high wind", "wind buffeting", "wind blowing", "whoosh big",
            "whoosh heavy", "whoosh low", "whoosh long"],
}
SOURCE = {
    "air": ["wind", "air", "whoosh", "swoosh", "swish", "gust", "blow", "tornado", "storm", "vortex", "suction",
            "swirl", "howl", "breeze", "whirl", "hurricane", "cyclone", "pass by", "gale", "twister", "bluster"],
}
DENY = {
    "air": DESIGNED + ["pig", "cloth", "robe", "wood", "ruler", "rake", "dowel", "water", "fire", "farty", "fart",
                       "knife", "liquid", "pneumatic", "tool", "grinding", "referee", "pealess", "scuba", "bus",
                       "brake", "horn", "metal", "metallic", "mechanical", "bellows", "steam", "steamy", "chuff",
                       "hydraulic", "compressed", "pressure", "release", "rain", "window", "windshield", "wipers",
                       "chimes", "chime", "bell", "saw", "ratchet", "wrench", "gear", "fan", "dentist", "choral",
                       "cosmic", "melodic", "time", "travel", "shark", "fireball", "flame", "fiery", "kerosene",
                       "explosion", "thunder", "clouds", "cloud", "turbo", "shaft", "doors", "door", "tap",
                       "knocks", "sonic", "flag", "sail", "tent", "arrow", "whip", "whips", "sword", "stick",
                       "rope", "punch", "punches", "saber", "bamboo", "vacuum", "hair", "dryer", "blower",
                       "spray", "aerosol", "balloon", "pump", "inflate", "deflate", "lung", "breathy", 
                       "tearing", "screeching", "eerie", "cavernous", "attic",  "sand",
                       "dust", "snow", "blizzard", "ice", "grass", 
                       "chimney", "house", "interior", "room", "tunnel", "subway", "vent", "duct", "conditioner",
                       "wires", "wire", "rattle", "rattling", "creak", "creaking", "ghost", "haunted", "phased",
                       "flanging", "ring", "glassy", "slam", "searing", "scorch",
                       "scorching", "rocket", "flare", "bat", "golf", "racket", "tennis", "towel",
                       "jump", "foot", "kick", "kicks", "cape", "fabric", "paper", "card", "cards",
                       "book", "page", "pages", "bottle", "blow gun", "dart", "bow", "sling", "bullroarer",
                       "microphone", "mic", "wings", "wing", "bird", "wave", "ocean", "sea", "beach", "boat",
                       "city", "traffic", "tugboat", "surf", "tide", "squid", "pod", "atomic", "hang", "glider", "ringy", "racquet", "badminton", "paddle", "basketball", "maggot", "static", "electronic",
                       "peacemaker", "fly", "cord", "cable", "aluminum", "eye", "flash", "sci", "tube", "humming", "distant", "gentle", "soft", "calm", "quiet"],
}

SLOTS = {
    # M1: a sharp whoosh of wind off the hand peaking on Hit, the air it stirred trailing off, a thump of air on the
    # body
    "gust.m1.swish": ("whoosh", "air", "a fast airy whoosh of wind",
                      {"noise": 0.3, "events": 2, "need": ["swoosh", "swish", "whoosh fast", "fast whoosh",
                                                           "airy pass", "fast pass", "whooshes fast", "whoosh by"]}),
    "gust.m1.trail": ("cast", "air", "a rush of wind blowing past and fading away", {"noise": 0.9, "events": 20}),
    "gust.m1.hit": ("impact", "air", "a punchy thump of air hitting hard",
                    {"noise": 0.3, "events": 3, "len": (0.08, 1.5), "first": True}),
    "gust.m1.fin": ("impact", "air", "a big blast of air bursting out", {"noise": 0.3, "events": 4}),
    # the Art's own roles: the air sucked in, the pressure blast, the burst of wind
    "gust.suck": ("cast", "air", "air being sucked in quickly, a whoosh pulling inward",
                  {"noise": 0.5, "need": ["suck", "suction", "reverse", "backwards", "rising"]}),
    "gust.blast": ("impact", "air", "a powerful blast of air, a low pounding burst of wind",
                   {"noise": 0.3, "events": 4, "need": ["air blast", "wind blast", "huge", "airy whoosh blast", "rumbly blast", "bursts"]}),
    "gust.pop": ("impact", "air", "a burst of wind exploding outward with a deep whoosh",
                 {"noise": 0.4, "events": 4, "len": (0.2, 4.0), "need": ["blast", "burst", "explosive", "beefy",
                                                                         "deep", "booming", "heavy"]}),
    # the shot and its flight
    "gust.shot": ("whoosh", "air", "a sharp blast of air whooshing out fast",
                  {"noise": 0.3, "events": 2, "len": (0.2, 3.0), "need": ["fast", "pass by", "bys", "sharp"]}),
    "gust.flight": ("loop", "air", "a steady rushing whoosh of wind"),
    # the shield
    "gust.swirl": ("loop", "air", "wind whooshing around and around in a swirl",
                   {"need": ["spin", "swirl", "swish", "twirl", "whirl"]}),
    # the ultimate: the howl building, the tornado let loose, its roar, the wind dying after
    "gust.howl": ("cast", "air", "a swirling wind building up into a howl",
                  {"noise": 0.9, "events": 40, "need": ["wind", "howl"]}),
    "gust.tornado": ("crash", "air", "a tornado roaring as it is unleashed, a violent roar of wind",
                     {"noise": 0.8, "events": 10, "need": ["wind", "roar", "howl", "tornado", "storm", "gale"]}),
    "gust.storm": ("loop", "air", "a roaring swirling wind", {"need": ["wind", "howl", "storm", "swirl", "roar"]}),
    "gust.fade": ("after", "air", "a strong wind blowing out and dying away",
                  {"need": ["wind", "howl"]}),
    # the updraft
    "gust.lift": ("whoosh", "air", "a big whoosh of wind rushing upward",
                  {"noise": 0.4, "events": 2, "len": (0.3, 3.5), "need": ["rising", "ascending", "rise"]}),
}

DRAFT = {
    "gust.m1.1-3": [("gust.m1.swish", "release", "peak", "pitches 1.04, 0.97, 1.1"),
                    ("gust.m1.trail", "aftermath", "start", "the rings race out, release + 0.05"),
                    ("gust.m1.hit", "impact", "start", "")],
    "gust.m1.4": [("gust.m1.swish", "release", "peak", "pitch 0.88"), ("gust.blast", "release", "start", ""),
                  ("gust.m1.fin", "impact", "start", ""), ("boom.heavy", "impact", "start", "0.3")],
    "air_palm": [("gust.suck", "charge", "start", ""), ("gust.m1.swish", "release", "peak", ""),
                 ("gust.blast", "release", "start", "the cone"),
                 ("gust.pop", "release", "start", "the swirl bursts open 15 studs out, + 0.07"),
                 ("gust.m1.trail", "aftermath", "start", "")],
    "gust_shot": [("gust.suck", "charge", "start", ""), ("gust.shot", "release", "peak", ""),
                  ("gust.flight", "loop-start", "", ""), ("gust.pop", "land", "start", "with boom.heavy"),
                  ("gust.m1.trail", "land", "start", "")],
    "air_shield": [("gust.suck", "charge", "start", ""), ("gust.blast", "release", "start", "the shells pop out"),
                   ("gust.swirl", "loop-start", "", "2 s"), ("gust.fade", "loop-end", "start", "")],
    "tornado": [("gust.howl", "charge", "start", "the riser, cut on the release"),
                ("gust.m1.swish", "charge", "peak", "three gusts"),
                ("gust.tornado", "release", "start", "with ult.boom"), ("gust.storm", "loop-start", "", "1.75 s"),
                ("gust.pop", "loop-end", "start", "the funnel breaks up, with boom.heavy"),
                ("gust.fade", "aftermath", "start", "to 6.3 s")],
    "updraft": [("gust.suck", "charge", "start", ""), ("gust.lift", "release", "peak", ""),
                ("gust.blast", "release", "start", "the ground ring"), ("gust.m1.trail", "aftermath", "start", "")],
}


def _hit(slot, vol=1.0, pitch=1.0, span=None, delay=0.0):
    """A hit layer (kit.H), cut after `span` seconds: a move that lands many pulses keeps each impact short so they
    never pile up."""
    layer = H(slot, vol, pitch, delay)
    layer["span"] = span
    return layer


def _level(r, scale):
    """Every layer of a recipe at `scale`: the balance stays as written, the scale (FIT below) keeps its offline mix
    (tools/sound_ear.py render: every option, game timing and levels) at a loud peak under 1.0."""
    for part in ("cast", "hit", "shot", "form", "layers"):
        for layer in r.get(part) or []:
            layer["vol"] = round(layer["vol"] * scale, 3)
    return r


# ------------------------------------------------------------------ the recipes (2026-11-10)
# Locked to PowerFX's `gust` (what plays in the game). Every move has the same four roles: air sucked in through the
# wind-up, the release on the hit frame (a whoosh of wind peaking there, the pressure blast), the contact (a thump of
# air on the body, the shot bursting where it lands), and the aftermath: the wind the move stirred trailing away.
# Times after the release are written from the clip's marker. boom.heavy sits only under the heavy beats, ult.boom
# once (the funnel touching down).
RECIPES = {}
# the hand's blast bursts 6.5 studs along the arm on Hit (0.167) and three rings race out over the next 0.26 s
for _i, _p in ((1, 1.04), (2, 0.97), (3, 1.1)):
    RECIPES[f"gust.m1.{_i}"] = recipe(
        f"Gust palm {_i} (M1 {_i})",
        cast=[L("gust.m1.swish", "Hit", "peak", 0.8, _p),
              L("gust.m1.trail", "Hit+0.05", "start", 0.3, _p, 0.5, 0.25)],
        hit=[_hit("gust.m1.hit", 0.8, _p, 0.7)])
# the kick (Hit 0.233): a blast, a wide crescent, a ring racing out over the ground to 13 studs and dust lifting
RECIPES["gust.m1.4"] = recipe(
    "Gust finisher (M1 4)",
    cast=[L("gust.m1.swish", "Hit", "peak", 0.85, 0.88),
          L("gust.blast", "Hit", "start", 0.6, 0.95, 0.8, 0.3),
          L("gust.m1.trail", "Hit+0.1", "start", 0.3, 0.9, 0.9, 0.45)],
    hit=[_hit("gust.m1.fin", 0.75, 1.0, 1.0), H("boom.heavy", 0.3)])
# Z: wind is drawn into the palm (0.04 to 0.30); on Hit a cone of air bursts 16 studs out and at +0.07 the swirl at
# its far end bursts open, the biggest piece; the air settles by 0.8
RECIPES["air_palm"] = recipe(
    "Air Palm (Z)",
    cast=[L("gust.suck", 0.04, "start", 0.6, 1.0, 0.26, 0.03),
          L("gust.m1.swish", "Hit", "peak", 0.6, 0.9),
          L("gust.blast", "Hit", "start", 0.9, 1.0, 1.0, 0.4),
          L("gust.pop", "Hit+0.07", "start", 0.5, 0.9, 0.8, 0.3),
          L("gust.m1.trail", "Hit+0.3", "start", 0.3, 1.0, 0.8, 0.4)],
    hit=[_hit("gust.m1.hit", 0.6, 0.9, 0.6), H("boom.heavy", 0.35)])
# X: a short pull of air (the hand winds back); on Hit two crescents sweep out and the ball of wind leaves (the
# whoosh peaks there); it rushes down its line (the travel loop); where it lands a bubble of bent air bursts open,
# throwing grit and stones, over a low boom
RECIPES["gust_shot"] = recipe(
    "Gust Shot (X)",
    cast=[L("gust.suck", 0.08, "start", 0.4, 1.2, 0.2, 0.03),
          L("gust.shot", "Hit", "peak", 0.9, 1.0, 0.9, 0.3)],
    travel="gust.flight",
    shot=[L("gust.pop", 0.0, "start", 0.9, 1.0, 1.2, 0.5),
          L("boom.heavy", 0.0, "start", 0.25),
          L("gust.m1.trail", 0.2, "start", 0.3, 0.9, 1.0, 0.5)],
    hit=[_hit("gust.m1.hit", 0.5, 0.95, 0.6)])
# C: dust lifts at the feet (0.05); on Hit two shells of wind pop out round the body and a ring races over the
# ground; they spin for 2 s (the bed) and fade out quietly from 2.0
RECIPES["air_shield"] = recipe(
    "Air Shield (C)",
    cast=[L("gust.suck", 0.05, "start", 0.5, 1.0, 0.24, 0.03),
          L("gust.blast", "Hit", "start", 0.7, 1.1, 0.7, 0.3),
          L("gust.fade", "Hit+1.75", "start", 0.4, 1.1, 1.3, 0.7)],
    loop=("gust.swirl", "Hit", 2.0))
# V: wind circles the caster and the swirl on the ground grows (the howl, the riser, cut on the release); three gusts
# burst out of it (0.66, 0.78, 0.88, each lower); the feet land (0.867); on Hit (1.0) the funnel touches down over the
# one deep boom and a ring races out to 43 studs; it roars down its line (the bed, to 2.75); at 2.75 it breaks up, a
# big swirl and a ring bursting out and its rocks thrown; the wind dies away to about 6.3
RECIPES["tornado"] = recipe(
    "Tornado (V, ultimate)",
    cast=[L("gust.howl", 0.04, "start", 0.6, 1.0, 0.95, 0.08),
          L("gust.m1.swish", 0.66, "peak", 0.4, 1.2),
          L("gust.m1.swish", 0.78, "peak", 0.45, 1.1),
          L("gust.m1.swish", 0.88, "peak", 0.5, 1.0),
          L("land.thud", "Land", "start", 0.6),
          L("gust.tornado", "Hit", "start", 0.95, 1.0, 2.0, 0.8),
          L("ult.boom", "Hit", "start", 0.7),
          L("gust.pop", "Hit+1.75", "start", 0.75, 0.8, 1.2, 0.5),
          L("boom.heavy", "Hit+1.75", "start", 0.3),
          L("gust.fade", "Hit+1.8", "start", 0.55, 1.0, 3.5, 1.5)],
    loop=("gust.storm", "Hit", 1.75),
    hit=[_hit("gust.m1.hit", 0.45, 0.9, 0.4)])
# F: dust gathers at the feet (0.08); on Move (0.30) a ring slams out over the ground and a column of wind shoots
# up, carrying the caster; the wind off the hands trails through the glide
RECIPES["updraft"] = recipe(
    "Updraft (F)",
    cast=[L("gust.suck", 0.06, "start", 0.45, 1.1, 0.24, 0.03),
          L("gust.lift", "Move", "peak", 0.9, 1.0, 1.4, 0.6),
          L("gust.blast", "Move", "start", 0.55, 1.1, 0.6, 0.25),
          L("gust.m1.trail", "Move+0.4", "start", 0.3, 0.9, 1.2, 0.6)])
EFFECTS = {}

# each recipe's level (_level), measured on the offline mix (tools/sound_ear.py render's own mix, every option): its
# loudest option's peak lands at 0.86 for M1 strikes, 0.93 for the finisher and the skills, 0.96 for the ultimate
FIT = {
    'gust.m1.1': 0.905,
    'gust.m1.2': 0.905,
    'gust.m1.3': 0.896,
    'gust.m1.4': 1.0,
    'air_palm': 0.6,
    'gust_shot': 0.823,
    'air_shield': 1.453,
    'tornado': 0.932,
    'updraft': 1.163,
}
for _k, _s in FIT.items():
    _level(RECIPES[_k] if _k in RECIPES else EFFECTS[_k], _s)

# ------------------------------------------------------------------ 2026-12-04: ElevenLabs takes, the Art's own module
# (the user: "overhaul the four starter ... powers ... and make sure the sounds and everything is perfect for the new 4
# and also do sand") Every slot above is one ElevenLabs take now (audio/eleven/manifest.json: its prompt, made once,
# 17 credits; shaped, uploaded and registered by tools/eleven_sfx.py), and the effects are Gust's own module
# (src/client/Fighting/Arts/Gust.luau). The recipes keep the server's beats they were written on (the hit frame and its
# pulses did not move); what the new effects changed is written here.
from arts.eleven import reprompt  # noqa: E402

SLOTS = reprompt(SLOTS)

# Tornado: it walks its whole line now (1.5 s) and stands 0.9 s more before it unwinds: the bed runs 2.4 s, the burst
# of its unwinding and the wind dying away come after that.
RECIPES["tornado"]["loop"] = ("gust.storm", "Hit", 2.4)
for _layer in RECIPES["tornado"]["cast"]:
    if _layer["at"] in ("Hit+1.75", "Hit+1.8"):
        _layer["at"] = "Hit+2.4" if _layer["at"] == "Hit+1.75" else "Hit+2.45"
