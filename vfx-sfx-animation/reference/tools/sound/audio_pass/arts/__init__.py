"""One file per Art (docs/ARTS_OVERHAUL.md section 5, the owner 2026-11-08: "the sounds for ALL of them need to be
better ... use the sword sounds as inspiration ... louder and longer", each Art its own, never another's take).

Each file defines (audio/pass/slots.py, recipes.py, tools/sound_ear.py and tools/sound_pass.py merge them):
  GROUP     the Art's tab on the /eb sounds board
  ITEM      its power id (recipe keys "<item>.m1.<n>", effect keys "<item>.<effect id>")
  IDENTITY  the pool whose GENERIC prompt is what the Art's mixes must sound like (sound_ear render)
  LEVEL     {"gain": g, "near": studs}: how far above the old mix it sits (every layer's volume times g) and how
            far from the listener it stays at full level (RollOffMinDistance; the old mix uses 8). See README below.
  POOLS     {pool: [library queries]}: the Art's own takes (ProSoundEffects, user 7462895450)
  SOURCE    {pool: [title word stems]}: a take's title must name one (what it was recorded from)
  DENY      {pool: [banned words]}: on top of slots.DENY_ALL
  UNBAN     {pool: [words]}: words of DENY_ALL this Art's pool may say (never the hard bans in slots.HARD_BANS)
  NOT       {pool: [GENERIC keys]}: what a take must not be heard as (CLAP negatives, on top of slots BASE_NEG)
  GENERIC   {key: prompt}: this Art's source as a negative other pools can name
  SLOTS     {slot: (kind, pool, prompt[, rules])}: rules optionally widens the kind's limits for this slot
            ({"events": n, "noise": x, "len": (lo, hi), "not": [GENERIC keys]})
  DRAFT     the sound design per move: (slot, beat, align, note) per layer, beats from the owners' list
            (charge, release, impact, pulse, aftermath, loop-start, loop-end, land, effect:<id>, form)
  RECIPES   {key: kit.recipe(...)}: phase 2, from DRAFT plus the owners' beats
  EFFECTS   {effect id: kit.effect(...)}: phase 2

LEVEL: the owner wants the Arts louder. Peaks can't go up much (the render check fails anything over 1.0), so the
loudness comes from (1) gain: each layer's volume times g at runtime, checked by render so nothing clips, and
(2) near: the camera sits about 12 studs behind the caster and a hit lands 19 to 24 studs from it, where the old
RollOffMinDistance of 8 costs 4 to 8 dB (InverseTapered: 8/20 = 0.4); an Art's layers stay at full level out to
`near`. Ultimates keep their 400-stud reach.
"""
import importlib

NAMES = ["sand", "smoke", "cloud", "lightning", "river_serpent", "ghostfire", "meteor",
         "bubble", "lodestone", "sound", "abyss", "lava", "tempest", "phoenix",
         "ice",  # Ice: a Phase 1 power whose sounds were rebuilt as an Art's (2026-11-10)
         # the four Common Arts, rebuilt the same way (2026-11-10): their effects are PowerFX's, unchanged
         "tide", "stone", "flame", "gust",
         # the blades' skills (docs/BLADES_OVERHAUL.md section 6, 2026-11-10): what they share and the elements
         # (blades), then a file and a board tab per class; see arts/blade_kit.py for tiers and element layers
         "blades", "blade_straight_sword", "blade_saber", "blade_dual_blades", "blade_polearm", "blade_staff",
         "blade_hook_swords", "blade_greatsword",
         # the fighting styles and the ranged classes (docs/STYLES_RANGED_OVERHAUL.md section 7, 2026-11-11): a
         # file and a board tab per style and per ranged class
         "style_brawler", "style_iron_palm", "style_crane_wing", "style_ember_fist", "style_river_fist",
         "style_vital_strike", "ranged_thrown", "ranged_bow", "ranged_crossbow", "ranged_launcher"]

DEFAULTS = {"POOLS": {}, "SOURCE": {}, "DENY": {}, "UNBAN": {}, "NOT": {}, "GENERIC": {}, "SLOTS": {},
            "DRAFT": {}, "RECIPES": {}, "EFFECTS": {}, "LEVEL": {"gain": 1.0, "near": 8}}

ARTS = []
for _name in NAMES:
    _m = importlib.import_module(f"arts.{_name}")
    for _k, _v in DEFAULTS.items():
        if not hasattr(_m, _k):
            setattr(_m, _k, _v)
    assert _m.ITEM == _name, f"arts/{_name}.py: ITEM is {_m.ITEM}"
    ARTS.append(_m)
