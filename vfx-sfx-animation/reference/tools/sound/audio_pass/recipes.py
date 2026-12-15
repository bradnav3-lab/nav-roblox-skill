"""Every attack's sound recipe, third take (the owner 2026-11-06): element first, drama second, locked to the
animation. Each layer is timed to a marker in the attack's own clip (Shared.AnimIds: Hit, Hit1, Hit2, Crack2,
DashStart, Stomp, Lift, Take, Land, Move, Ride, Shot1..4, Punch1..6, Release, Swing, Swing2), read live by
SoundController, so the sound stays on the frame even if a clip is retimed. At most three layers sound at once:
the element's (or weapon's) own sound, the hit, and for heavy hits and ultimates one deep boom.

A recipe has, all optional:
  cast   layers timed from the start of the cast (the caster hears them, and everyone near)
  hit    layers on each hit that lands, on the target (at = a delay after the hit)
  shot   layers where a projectile ends; travel: a slot looped on the projectile; bounce: layers on a bounce
  parry  layers on a parry or counter
  loop   (slot, at, seconds): a bed on the caster for rides and storms
Layer: (slot, at, align, volume, pitch, span)
  at     a clip marker ("Hit", "Crack2", "Stomp+0.25", "DashStart"), "pulses" (each of the move's hit pulses, what
         the effects use), or seconds from the cast start
  align  "start": the sound's first transient lands on `at`; "peak": its loudest moment does (swings); "end":
         it finishes on `at` (the riser into an ultimate)
  span   cut it off, with a short fade, after this many seconds
  fade   (optional) how long that cut fades for (aftermath beds); otherwise at most 0.08 s
The 14 Arts' recipes live in their own files (audio/pass/arts/<art>.py) and are merged at the bottom, with their
server-effect sounds (EFFECTS: "<item>.<effect id>", e.g. "phoenix.transform") and their levels (LEVELS: how far
above the old mix each Art's group sits). An Art's group joins the board once it has a recipe or an effect.
"""
from kit import H, L  # noqa: F401 (L and H are this file's own helpers, shared with the Art files)

GROUPS = ["Brawler", "Iron Jian", "Thrown", "Tide", "Stone", "Flame", "Gust", "Ice"]

RECIPES = {}


def R(key, label, group, **parts):
    RECIPES[key] = {"label": label, "group": group, **parts}


# Brawler (the styles overhaul, 2026-11-11): audio/pass/arts/style_brawler.py; its tab keeps its place in GROUPS above

# ------------------------------------------------------------------ Iron Jian
for i, pitch in ((1, 1.05), (2, 0.95), (3, 1.0)):
    R(f"iron_jian.m1.{i}", f"Cut {i} (M1 {i})", "Iron Jian",
      cast=[L("jian.swing", "Hit", "peak", 0.9, pitch), L("jian.ring", "Hit", "start", 0.35, pitch, 0.5)],
      hit=[H("jian.hit", 1.0, pitch)])
R("iron_jian.m1.4", "Spin finisher (M1 4)", "Iron Jian",
  cast=[L("jian.swing", "Hit", "peak", 0.9), L("jian.spin", "Hit2", "peak", 1.0),
        L("jian.ring", "Hit2", "start", 0.5, 1.0, 1.2)],
  hit=[H("jian.hit"), H("boom.heavy", 0.3)])
# (the Piercing Thrust and the Flowing Parry, with every other blade skill: audio/pass/arts/blade_straight_sword.py)

# ------------------------------------------------------------------ Slingshot
# (the Slingshot's shot, the Rapid Volley and the Bouncing Shot, with the other thrown weapons:
# audio/pass/arts/ranged_thrown.py, the styles and ranged overhaul, 2026-11-11; its tab is "Thrown" now)

# Tide, Stone, Flame, Gust (rebuilt as Arts', 2026-11-10): audio/pass/arts/<art>.py; their tabs keep their place in
# GROUPS above
# Ice (rebuilt as an Art's, 2026-11-10): audio/pass/arts/ice.py; its tab keeps its place in GROUPS above


# ------------------------------------------------------------------ the 14 Arts, Ice and the blades' skills
# (audio/pass/arts/<art>.py, arts/blade_<class>.py)
from arts import ARTS  # noqa: E402

EFFECTS = {}  # "<item>.<effect id>" -> {label, group, layers}: transform, form_end, blink, shield_pop, heal, arc
LEVELS = {}  # group -> {gain, near}: how far above the old mix it sits (SoundController, sound_ear render)
BLADE_ELEMENTS = {}  # blade -> element: whose take an "elem.<role>" layer plays (arts/blade_kit.py)
for _art in ARTS:
    if not (_art.RECIPES or _art.EFFECTS):
        continue
    if _art.GROUP not in GROUPS:  # Ice was a Phase 1 group: its tab stays where it was
        GROUPS.append(_art.GROUP)
    LEVELS[_art.GROUP] = dict(_art.LEVEL)
    BLADE_ELEMENTS.update(getattr(_art, "BLADE_ELEMENTS", {}))
    for _key, _r in _art.RECIPES.items():
        assert _key not in RECIPES, f"arts/{_art.ITEM}.py: recipe {_key} is already defined"
        RECIPES[_key] = {"label": _r["label"], "group": _art.GROUP, **{k: v for k, v in _r.items() if k != "label"}}
    for _id, _e in _art.EFFECTS.items():
        EFFECTS[f"{_art.ITEM}.{_id}"] = {"label": _e["label"], "group": _art.GROUP, "layers": _e["layers"]}
