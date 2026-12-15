"""Sounds for the launcher class (firework launcher) (the styles and ranged overhaul, 2026-11-11;
docs/STYLES_RANGED_OVERHAUL.md section 7, docs/ranged/launcher.md). Everything is a firework: the fuse fizzing, the
dull thump of a shell leaving its tube, the rocket's fierce hiss away, the burst (a sharp crack for a small one, a
boom that rolls away for the big shell) and the crackle and sizzle of the sparks falling. One weapon in the class,
so the slots are the class's own and no layer is written by role; the Rare layer is the firework itself (the
crackle that stays after every burst), and the Rocket (Z) gets the one deep boom under its shell.

The library's own recordings carry every layer: "Fireworks Hiss" and "Soldering From Sparklers" (a fuse's fizz),
"Mortar Dull Pop" and "Mortar Launches ..." (a shell thumping out of a tube), "Rocket Flare Out", "Rocket Amateur
Model Ignite Quick Burn" and "Rocket Shell" (a rocket's hiss), "Pyro Explosion", "Mortar Explosion" and
"Explosions" (a small burst's crack), "Explosion Soft Crack" and "Explosive Boom" (the shell), "Fireworks Sparks",
"Fireworks Sparse" and "Fireworks Fast" (the crackle). It has no whistling firework rocket: the rise is the flare
rockets' hiss, not a whistle.
"""
from arts.blade_kit import JUNK, fit, hit
from kit import L, recipe

GROUP = "Launcher"
ITEM = "ranged_launcher"
IDENTITY = "ln_weapon"
LEVEL = {"gain": 1.3, "near": 16}

POOLS = {
    "ln_weapon": ["firework", "fireworks", "fireworks sparks", "fireworks hiss", "fireworks fast",
                  "fireworks crackling", "sparkler", "sparklers"],
    "ln_tube": ["mortar", "mortar pop", "mortar launch"],
    "ln_rocket": ["rocket", "rocket flare", "rocket ignite", "rocket shell", "model rocket"],
    "ln_boom": ["pyro explosion", "explosion soft crack", "explosive boom", "explosions", "small explosion",
                "mortar explosion", "firework explosion"],
}
SOURCE = {"ln_weapon": ["firework", "sparkler"],
          "ln_tube": ["mortar"],
          "ln_rocket": ["rocket"],
          "ln_boom": ["explosi", "pyro"]}
# (the other files deny these words: the launcher's whole sound is made of them)
_JUNK = [w for w in JUNK if w not in ("rocket", "firework", "fireworks", "explosion", "explosions", "blast")]
DENY = {
    "ln_weapon": _JUNK,
    # (a mortar being loaded is not a shot; its shells' explosions are the boom pool's)
    "ln_tube": _JUNK + ["load", "explosion", "explosions"],
    # (a space rocket's engine, a rocket prop being handled, a designed fly-by)
    "ln_rocket": _JUNK + ["interior", "aerobraking", "handle", "animal", "constant"],
    # (the library's other explosions: dirt, gas, glass, metal tanks, designed booms, a fireball's roar)
    "ln_boom": _JUNK + ["dirt", "gas", "oxyacetylene", "glass", "tank", "metallic", "metal", "water", "suck",
                        "tubular", "time", "sonic", "footsteps", "ball", "impacts", "screech", "searing",
                        "power", "hits", "shutter", "surreal", "reverberant"],
}
NOT = {"ln_weapon": ["water", "ice", "earth"], "ln_tube": ["water", "ice", "fire"],
       "ln_rocket": ["water", "ice", "earth"], "ln_boom": ["water", "ice"]}
# (a mortar's pop and a firework's crack are hard transients, which CLAP also hears as gunshots; a rocket's burn as
# an engine; the titles say what they are)
DROP_NEG = {"ln_weapon": ["a gunshot"], "ln_tube": ["a gunshot"], "ln_boom": ["a gunshot"],
            "ln_rocket": ["a car or machine engine"]}
GENERIC = {"ln_weapon": "the sound of fireworks launching, bursting with a boom and crackling as the sparks fall"}

SLOTS = {
    # the fuse: a fizzing, sputtering hiss (long files: a layer plays the start of one)
    "ln.fuse": ("cast", "ln_weapon", "a fuse burning with a fizzing sputtering hiss of sparks",
                {"noise": 1.0, "events": 999, "len": (0.3, 999), "need": ["hiss", "sparklers"], "takes": 1}),
    # the shot: a shell thumping out of its tube
    "ln.thump": ("impact", "ln_tube", "a mortar firing with a dull hollow thump out of a tube",
                 {"noise": 0.4, "events": 6, "len": (0.08, 8.0), "need": ["dull pop", "launches"], "first": True}),
    # the rocket leaving: a fierce hiss rushing away
    "ln.rise": ("whoosh", "ln_rocket", "a rocket shooting away with a fierce rushing hiss",
                {"noise": 0.6, "events": 8, "len": (0.2, 4.0), "need": ["flare", "ignite"]}),
    # a small burst: one sharp crack
    "ln.pop": ("impact", "ln_boom", "a small firework bursting with a sharp crack",
               {"noise": 0.4, "events": 6, "len": (0.08, 4.0), "need": ["pyro", "mortar", "explosions", "small"]}),
    # the shell: a boom that rolls away (long in the file: its first 4 s play)
    "ln.burst": ("crash", "ln_boom", "a big firework shell exploding with a loud boom that rolls away",
                 {"noise": 0.5, "events": 8, "len": (0.5, 24.0), "need": ["soft crack", "explosive boom"]}),
    # the sparks falling: crackle and sizzle (the Rare layer; an aftermath bed, its first seconds play)
    "ln.crackle": ("after", "ln_weapon", "fireworks crackling and sizzling as the sparks fall away",
                   {"need": ["sparks", "sparse", "fast"], "takes": 1}),
    # the rocket's own hiss, looped on its flight (a flight is under 0.8 s: the start of one take)
    "ln.fly": ("cast", "ln_rocket", "a rocket hissing fiercely through the air",
               {"noise": 1.0, "events": 999, "len": (0.3, 999), "need": ["shell", "flare"], "share": True,
                "takes": 1}),
}


def tail(slot, vol, pitch, span, delay=0.0, fade=0.6):
    """A landing layer that fades away slowly (the crackle falling off after a burst)."""
    layer = hit(slot, vol, pitch, span, delay)
    layer["fade"] = fade
    return layer


# ------------------------------------------------------------------ the recipes (2026-11-12)
# Locked to src/client/Ranged/Launcher.luau and docs/ranged/launcher.md, on the clips' markers
# (art/anim/c_ranged_launcher.py): Release is the frame a rocket leaves, Shot1 to Shot4 the barrage's four. Parts:
# cast (the shooter), travel (the rocket's hiss, looped on its flight), shot (the burst where it lands: it sounds
# for a body too), hit (on a body, under the burst). At most three layers at once in a part.
RECIPES = {}

# a quick fizz of the fuse as the tube comes up, cut by the thump out of the tube with the rocket's hiss away
# behind it; where it lands a small burst cracks and its sparks crackle out for a second; on a body a light smack
RECIPES["firework_launcher.m1.1"] = recipe(
    "Shot (M1)",
    cast=[L("ln.fuse", 0.0, "start", 0.35, 1.2, 0.17, 0.03),
          L("ln.thump", "Release", "start", 0.9, 1.1, 0.5, 0.15),
          L("ln.rise", "Release+0.03", "start", 0.45, 1.15, 0.45, 0.2)],
    travel="ln.fly",
    shot=[hit("ln.pop", 0.8, 1.15, 0.6), tail("ln.crackle", 0.4, 1.1, 1.0, 0.05, 0.5)],
    hit=[hit("body.light", 0.4, 1.1)])

# Z: the fuse fizzes loud through the whole braced wind-up; the launch is a deep thump pitched down and the big
# rocket's long hiss; the shell: its boom rolling away, one deep boom under it, and the crackle and sizzle of the
# stars falling for two and a half seconds; on a body a heavy smack under the shell
RECIPES["rocket"] = recipe(
    "Rocket (Z)",
    cast=[L("ln.fuse", 0.0, "start", 0.6, 0.9, 0.31, 0.04),
          L("ln.thump", "Release", "start", 1.0, 0.75, 0.8, 0.3),
          L("ln.rise", "Release+0.03", "start", 0.7, 0.85, 0.9, 0.4)],
    travel="ln.fly",
    shot=[hit("ln.burst", 1.0, 0.9, 2.2), hit("boom.heavy", 0.6, 0.8, 1.6),
          tail("ln.crackle", 0.6, 0.9, 2.6, 0.25, 1.2)],
    hit=[hit("body.light", 0.5, 0.9)])

# X: the fuse through the aim; four thumps 0.12 s apart, each a step higher, the last ringing on, a rocket's hiss
# off the first, the third and the last; each landing a burst's crack and a short crackle (four of them overlap
# into one show); on a body a light smack
RECIPES["cluster_barrage"] = recipe(
    "Cluster Barrage (X)",
    cast=[L("ln.fuse", 0.0, "start", 0.5, 1.1, 0.3, 0.04),
          L("ln.thump", "Shot1", "start", 0.85, 1.0, 0.13, 0.04),
          L("ln.rise", "Shot1+0.02", "start", 0.4, 1.2, 0.22, 0.1),
          L("ln.thump", "Shot2", "start", 0.85, 1.07, 0.13, 0.04),
          L("ln.thump", "Shot3", "start", 0.85, 1.14, 0.13, 0.04),
          L("ln.rise", "Shot3+0.02", "start", 0.4, 1.3, 0.22, 0.1),
          L("ln.thump", "Shot4", "start", 0.95, 1.21, 0.5, 0.15),
          L("ln.rise", "Shot4+0.03", "start", 0.5, 1.1, 0.6, 0.3)],
    travel="ln.fly",
    shot=[hit("ln.pop", 0.75, 1.05, 0.7), tail("ln.crackle", 0.4, 1.2, 1.3, 0.05, 0.6)],
    hit=[hit("body.light", 0.4, 1.15)])

# each recipe's level, measured on the offline mix (tools/sound_ear.py render: every option, game timing and
# levels): its loudest case lands near 0.90
FIT = {
    "firework_launcher.m1.1": 1.08,
    "rocket": 0.65,
    "cluster_barrage": 0.95,
}
fit(RECIPES, FIT)
