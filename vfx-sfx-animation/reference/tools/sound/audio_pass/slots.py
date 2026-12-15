"""The attack sound pass, third take (the owner 2026-11-06): element first, drama second, locked to the animation.

Real + punchy sounded too plain and the anime pass didn't sound like its elements, so every layer is now picked
by ear: tools/sound_ear.py downloads a wide pool of the licensed library (ProSoundEffects; analysis only, never
re-uploaded), trims each take on its real waveform and scores it with CLAP (an audio model that knows what
sounds are) against the layer's prompt, rejecting anything it hears as a synth, a machine or another element.

SLOTS[slot] = (kind, element, prompt)
  kind     whoosh (a swing or throw), impact (a hit), crash (a big wave or slide, up to 4 s), cast (a wind-up or
           charge), loop (a travel or ride bed),
           tail (a ring after a cut)
  element  the pool it is picked from and what it must not sound like: water, fire, earth, air, ice, punch,
           whoosh, sword, sling, boom, riser, land
  prompt   what the take must sound like (CLAP text)
Slots with one option (support layers) start with "body.", "boom.", "ult." or "land.".
"""

SLOTS = {
    # ------------------------------------------------------------ support (one take set each)
    "body.light": ("impact", "punch", "a fist punching a body, a short sharp smack"),
    "boom.heavy": ("impact", "boom", "a deep heavy cinematic impact boom"),
    "ult.boom": ("impact", "boom", "a huge deep explosion boom with a long rumbling tail"),
    "ult.riser": ("cast", "riser", "a whoosh rising and building up energy before a big hit"),
    "land.thud": ("impact", "land", "feet landing hard on the ground with a thud"),

    # Brawler: audio/pass/arts/style_brawler.py (the styles overhaul, 2026-11-11), with its slots kept by name

    # ------------------------------------------------------------ Iron Jian
    "jian.swing": ("whoosh", "sword", "a sharp sword swinging fast through the air"),
    "jian.ring": ("tail", "sword", "a sword blade ringing with a bright metallic shing"),
    "jian.hit": ("impact", "sword", "a sword slicing into a body"),
    "jian.spin": ("whoosh", "sword", "a big spinning sword whoosh"),
    "jian.stab": ("impact", "sword", "a sword stabbing, a fast piercing thrust"),
    "parry.stance": ("cast", "sword", "a sword being drawn with a quick metallic slide"),
    "parry.ring": ("impact", "sword", "a sword blocking another sword with a bright metal clang"),

    # Slingshot: audio/pass/arts/ranged_thrown.py (the thrown class, 2026-11-11), with its pool "sling"

    # Tide, Stone, Flame, Gust: audio/pass/arts/<art>.py (rebuilt as Arts', 2026-11-10), with their pools (water,
    # earth, fire, air), title rules and M1 slots
    # Ice: audio/pass/arts/ice.py (rebuilt as an Art's, 2026-11-10), with its pool, title rules and M1 slots
}

# What each pool is searched for (the licensed library's titles are descriptive).
POOLS = {
    "punch": ["punch", "punch impact", "body hit", "kick", "fight punch", "slap", "hit", "thud", "body slam",
              "body fall", "face hit", "boxing", "punch kit", "body impact"],
    "whoosh": ["whoosh", "swish", "swoosh", "punch whoosh", "swing whoosh", "fast whoosh", "air whoosh",
               "cloth whoosh", "heavy whoosh", "whoosh by", "rush whoosh"],
    "sword": ["sword", "sword swing", "sword slash", "sword hit", "sword ring", "blade", "metal shing", "knife",
              "sword stab", "sword clash", "metal clang", "slash", "sword draw", "anvil"],
    "boom": ["boom impact", "deep impact", "cinematic impact", "sub boom", "explosion boom", "big impact",
             "deep boom", "impact boom"],
    "riser": ["rising whoosh", "build up", "power up", "riser", "suck whoosh", "reverse whoosh"],
    "land": ["body fall", "landing", "jump land", "foot stomp", "thud", "stomp"],
}

# What a take may have been recorded from, by its title (the recordist's note of the source). CLAP hears how a
# take sounds; the title says what it really is, so an element layer must name its element's source and nothing
# may be an animal, a vehicle, a voice, electronics or a toy. Stems match at the start of a word.
SOURCE = {
}
DENY_ALL = ["car", "cars", "truck", "vehicle", "jaguar", "bicycle", "bike", "engine", "motor", "train", "plane",
            "airplane", "aircraft", "jet ski", "helicopter", "tire", "robot", "vocal", "voice", "lip", "mouth",
            "scream", "yell", "laugh", "bird", "dog", "cat", "coyote", "horse", "cow", "lion", "monkey", "insect",
            "bee", "crowd", "music", "toy", "cartoon", "camera", "bag", "phone", "computer", "zap", "electric",
            "lightning", "laser", "sci-fi", "scifi", "synth", "tone", "gun", "rifle", "pistol", "bullet", "web",
            "bulb", "beads", "dinosaur", "septic", "plumbing", "toilet", "skateboard", "roller", "magic",
            "plasma", "wolf", "wolves", "gunshot", "presence", "plastic", "sign", "warp", "solar", "spirit",
            "phasey", "phaser", "alien", "ghost", "spooky", "data"]
DENY = {
}

# ------------------------------------------------------------ the 14 Arts (docs/ARTS_OVERHAUL.md section 5)
# Each Art's slots, pools and title rules live in its own file, audio/pass/arts/<art>.py (one owner each); merged
# here. An Art's pool may unban words of DENY_ALL its source needs (Lightning: electric, zap; the Pact forms: an
# animal's roar or screech), never these:
HARD_BANS = ["synth", "sci-fi", "scifi", "laser", "magic", "cartoon", "toy", "music", "vocal", "voice", "lip",
             "mouth", "scream", "yell", "laugh", "crowd", "gun", "rifle", "pistol", "bullet", "gunshot", "car",
             "cars", "truck", "vehicle", "engine", "motor", "robot", "alien", "computer", "phone", "camera"]
UNBAN = {}  # pool -> words of DENY_ALL it may say
NOT_EXTRA = {}  # pool -> GENERIC keys (sound_ear's CLAP negatives) a take must not be heard as
GENERIC_EXTRA = {}  # GENERIC key -> CLAP prompt, for the Arts' own sources
GROUP_OF = {}  # Art slot -> its Art's board group (sound_ear select keeps title families apart between Arts)
DROP_NEG = {}  # pool -> sound_ear BASE_NEG prompts it is not scored against (its titles already rule them out)

from arts import ARTS  # noqa: E402

for _art in ARTS:
    for _into, _add in ((SLOTS, _art.SLOTS), (POOLS, _art.POOLS), (SOURCE, _art.SOURCE), (DENY, _art.DENY),
                        (UNBAN, _art.UNBAN), (NOT_EXTRA, _art.NOT), (GENERIC_EXTRA, _art.GENERIC),
                        (DROP_NEG, getattr(_art, "DROP_NEG", {}))):
        for _k, _v in _add.items():
            assert _k not in _into, f"arts/{_art.ITEM}.py: {_k} is already defined"
            _into[_k] = _v
    for _p in _art.POOLS:
        DENY.setdefault(_p, [])
        assert not set(UNBAN.get(_p, [])) & set(HARD_BANS), f"arts/{_art.ITEM}.py: {_p} unbans a hard ban"
    for _s, _v in _art.SLOTS.items():
        assert _v[1] in POOLS, f"arts/{_art.ITEM}.py: {_s} picks from unknown pool {_v[1]}"
        GROUP_OF[_s] = _art.GROUP
