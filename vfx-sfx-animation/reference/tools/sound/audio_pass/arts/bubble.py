"""Bubble (water): clear iridescent bubbles. Real bubbles: pops (small, big, rubbery chains of them), wobbly
bloops and glugs, fizz, a big bubble swelling and stretching, a wet suction pop when it seals. Never Tide's
splashes and never Abyss's deep pressure: light, round, popping.

Library (2026-11-08): Small Bubbles Water Surface Float Up Pop, Bubble Bath Bubbles Popping, Balloon Pop(s) (incl.
Balloon Pops Snap Rubbery Elasticity Explode), Suction Pop, Underwater Bubbles (many), Bubbles Big Deep Bloop Swells,
Bubble Glugs Large Well Pool Jacuzzi, Water Air Bubbles Large Glugs, Bubble Swells Underwater Pass Bys, Water Boil.
"""
from arts.common import DESIGNED
from kit import H, L, effect, recipe

GROUP = "Bubble"
ITEM = "bubble"
IDENTITY = "bubble"
LEVEL = {"gain": 1.3, "near": 16}

POOLS = {
    "bubble": ["bubble pop", "bubbles popping", "pop", "balloon pop", "balloon pops", "suction pop",
               "bubble bath", "blowing bubbles", "underwater bubbles", "air bubbles", "bubble glugs", "water glugs",
               "bubble swells", "bubbles big", "fizz", "fizzing", "effervescent", "carbonated", "water boil",
               "bubbling water", "bubbles"],
}
SOURCE = {"bubble": ["bubbl", "pop", "balloon", "fizz", "glug", "bloop", "suds", "foam", "boil", "burbl", "gurgl",
                     "suction", "effervesc", "carbonat"]}
DENY = {
    "bubble": DESIGNED + ["fish", "styrofoam", "synth", "magic", "mouth", "lip", "vocal", "gore", "juicy", "flesh", "electronic",
                          "alien", "throat", "gum", "septic", "radar", "corn", "popcorn", "pops mouth", "knuckle",
                          "joint", "finger", "fingers", "cork", "champagne", "bottle", "metal", "glass", "plastic",
                          "cup", "can", "tube", "vacuum", "dentist", "drain", "sewer", "pipe", "fire", "lava", "mud",
                          "rain", "pop music", "popper", "party", "gun", "cap", "wrap", "pot", "pan", "kettle",
                          "stomach", "sink", "toilet", "jupiter", "magma", "swamp",
                          # phase 2 (2026-11-09): "Small Bubbles Water Surface Float Up Pop" recordings peak at 0.003 to
                          # 0.06, near silent even at the most gain build gives (3.0)
                          "float", "switch", "metallic"],
}
# (2026-11-10) every Art owns its sources: the Underwater Bubbles series is Abyss's (its undertow's gurgle); Bubble
# keeps Underwater Bubbles Med
DENY["bubble"] = DENY["bubble"] + [f"underwater bubbles {n}" for n in (1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 101, 102, 201, 202, 301, 302)]
# (CLAP hears any whoosh as flames and any thump as rocks: those negatives stay off whooshy or thumpy sources,
# whose titles already prove what they are)
NOT = {"bubble": ["fire", "metal", "ice"]}
GENERIC = {"bubble": "the sound of bubbles popping and bubbling"}

SLOTS = {
    # M1: a bubbly wet swish aligned by its peak to Hit, a fizz trailing, a pop on the target
    "bubble.m1.swish": ("whoosh", "bubble", "a quick bubbly rush of air bubbles streaming past",
                        {"noise": 0.3, "events": 4}),
    "bubble.m1.tail": ("tail", "bubble", "small bubbles fizzing and popping softly", {"noise": 0.6, "events": 12}),
    "bubble.m1.hit": ("impact", "bubble", "a bubble popping with a sharp wet pop", {"noise": 0.3, "events": 3}),
    "bubble.m1.fin": ("impact", "bubble", "a big balloon popping loudly", {"noise": 0.3, "events": 3}),
    # skills: the volley's flight and pops, the trap bubble swelling and sealing, the shield and its pop
    "bubble.blow": ("whoosh", "bubble", "a burst of bubbles blown out with a bubbly rush", {"noise": 0.4,
                    "events": 6}),
    "bubble.travel": ("loop", "bubble", "bubbles burbling and gurgling constantly"),
    "bubble.pop": ("impact", "bubble", "a soap bubble popping, a light wet pop", {"noise": 0.3, "events": 3}),
    "bubble.swell": ("cast", "bubble", "a big bubble swelling slowly with deep wobbly bloops", {"noise": 0.6,
                     "events": 20}),
    "bubble.seal": ("impact", "bubble", "a wet suction pop sealing shut", {"noise": 0.3, "events": 3}),
    "bubble.burst": ("crash", "bubble", "a big bubble bursting with a loud rubbery pop and a spray",
                     {"noise": 0.4, "events": 5}),
    "bubble.float": ("loop", "bubble", "soft bubbles rising and gurgling gently underwater"),
    # the ultimate: hundreds of bubbles churning, the chain of pops, fizzing after
    "bubble.storm.charge": ("cast", "bubble", "hundreds of bubbles churning and gurgling louder and louder",
                            {"noise": 0.7, "events": 60}),
    "bubble.storm.pops": ("crash", "bubble", "a rapid chain of many balloons popping one after another",
                          {"noise": 0.6, "events": 12}),
    "bubble.storm.after": ("after", "bubble", "bubbles fizzing and popping as they drift down"),
}

DRAFT = {
    "bubble.m1.1-3": [("bubble.m1.swish", "release", "peak", "pitches 1.06, 0.97, 1.12"),
                      ("bubble.m1.tail", "release", "start", "vol 0.35, span 0.5"),
                      ("bubble.m1.hit", "impact", "start", "each its own pitch")],
    "bubble.m1.4": [("bubble.m1.swish", "release", "peak", "pitch 0.9"), ("bubble.m1.tail", "release", "start",
                    "span 1.0"), ("bubble.m1.fin", "impact", "start", ""), ("boom.heavy", "impact", "start", "0.25")],
    "bubble_burst": [("bubble.blow", "release", "start", "the volley"), ("bubble.travel", "loop-start", "",
                     "travel"), ("bubble.pop", "impact", "start", "shot end, each its own pitch")],
    "trap_bubble": [("bubble.swell", "charge", "start", "span 0.6"), ("bubble.travel", "loop-start", "",
                    "travel, pitch 0.7"), ("bubble.seal", "impact", "start", "the trap closes")],
    "bubble_shield": [("bubble.swell", "release", "start", "span 1.5, fade 0.6"),
                      ("bubble.burst", "effect:shield_pop", "start", "the shield breaking")],
    "bubble_storm": [("bubble.storm.charge", "charge", "end", "the riser"), ("bubble.storm.pops", "release+delay",
                     "start", "span 3"), ("ult.boom", "release+delay", "start", "0.6"),
                     ("bubble.pop", "pulse", "start", "each pulse a cluster, pitches spread"),
                     ("bubble.storm.after", "aftermath", "start", "span 4, fade 1.5")],
    "bubble_hop": [("bubble.burst", "release", "start", "the launch, vol 0.7, span 0.8"),
                   ("bubble.float", "loop-start", "", "the glide, glideSeconds")],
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
# Locked to src/client/Arts/Bubble.luau (the effect the owner approved): M1 pops on Hit (0.167, the finisher 0.233; the
# third's run of little pops 0.21 to 0.31); Bubble Burst's five shots 0.30 to 0.78 (0.12 apart); Trap Bubble's heave on
# Hit, its catch where the shot ends and the burst 1.5 s later (the server's hold); Bubble Shield inflating on Hit and
# holding 5 s (shield_pop: the server's break); Bubble Storm's spurts 0.70/0.82/0.92, the throw on Hit 1.0, the
# spiral to 2.4, a band chain-popping on each pulse ("Delay" 1.4 to 2.4, each a step higher), the heart bursting on the
# last, suds to ~7 s; Bubble Hop's spring on Hit and the landing pop at 2.85. Roles as the sword's: a bubbly rush
# peaking on the release, a fizz after, a wet pop on the body; real bubbles only; boom.heavy only under the finisher,
# the trap's burst and the storm's first band, ult.boom once (the storm's throw). The volleys and the trap have no
# travel loop: five loops of one sound would pass the runtime's cap, so one bubbling bed on the caster covers each
# flight.
RECIPES = {}
for _i, _p in ((1, 1.06), (2, 1.12)):
    RECIPES[f"bubble.m1.{_i}"] = recipe(
        f"Bubble pop {_i} (M1 {_i})",
        cast=[L("bubble.m1.swish", "Hit", "peak", 0.6, _p, 1.5),
              L("bubble.m1.tail", "Hit+0.02", "start", 0.3, _p, 0.5, 0.2)],
        hit=[_hit("bubble.m1.hit", 0.85, _p, 0.3)])
# the sweep: the swish and a rippling run of little pops down the line (0.21 to 0.31)
RECIPES["bubble.m1.3"] = recipe(
    "Bubble sweep (M1 3)",
    cast=[L("bubble.m1.swish", "Hit", "peak", 0.6, 0.97, 1.5),
          L("bubble.pop", "Hit+0.05", "start", 0.35, 1.25, 0.12, 0.04),
          L("bubble.pop", "Hit+0.09", "start", 0.35, 1.4, 0.12, 0.04),
          L("bubble.pop", "Hit+0.13", "start", 0.4, 1.15, 0.12, 0.04)],
    hit=[_hit("bubble.m1.hit", 0.85, 0.97, 0.3)])
# the finisher: a bigger bubbly swish, the big bubble's slosh, a crackle of little pops; the big pop and the one deep
# wet thud on the body
RECIPES["bubble.m1.4"] = recipe(
    "Bubble finisher (M1 4)",
    cast=[L("bubble.m1.swish", "Hit", "peak", 0.65, 0.9, 1.5),
          L("bubble.seal", "Hit+0.02", "peak", 0.45, 1.0, 0.6),
          L("bubble.m1.tail", "Hit+0.06", "start", 0.35, 1.0, 1.0, 0.5)],
    hit=[_hit("bubble.m1.fin", 0.8, 1.0, 0.5), H("boom.heavy", 0.3)])
# Z: foam fizzing up off the hands (0 to 0.3); five shots, each a burst of bubbles blown out on its release (a step
# higher each, the last the biggest); one bubbling bed while they fly; each lands in a crisp wet pop; suds fizz from
# the last landing to ~3.5 s
RECIPES["bubble_burst"] = recipe(
    "Bubble Burst (Z)",
    cast=[L("bubble.m1.tail", 0.0, "start", 0.35, 1.0, 0.3, 0.06)]
    + [L("bubble.blow" if n % 2 == 0 else "bubble.seal", f"Hit+{dt}" if dt else "Hit", "peak", v, p, 0.95, 0.2)
       for n, (dt, p, v) in enumerate(((0.0, 1.0, 0.55), (0.12, 1.06, 0.55), (0.24, 1.12, 0.55), (0.36, 1.18, 0.6),
                                       (0.48, 1.0, 0.7)))]
    + [L("bubble.swell", "Hit", "start", 0.35, 1.2, 1.0, 0.3),
       L("bubble.m1.tail", "Hit+1.05", "start", 0.3, 1.0, 2.0, 1.0)],
    shot=[_hit("bubble.pop", 0.7, 1.0, 0.25)],
    hit=[_hit("bubble.m1.hit", 0.55, 1.05, 0.25)])
# X: blowing a big bubble (0 to 0.3); the heave on Hit (a heavy wobbling bwomp) and its deep wobbly bubbling in
# flight; where it ends the catch (a gulp and the film snapping shut; a miss pops straight away); on a fighter it holds
# them in muffled bubbling and bursts 1.5 s later (the big pop, the one deep wet thud, suds after)
RECIPES["trap_bubble"] = recipe(
    "Trap Bubble (X)",
    cast=[L("bubble.swell", 0.0, "start", 0.4, 1.0, 0.3, 0.06),
          L("bubble.seal", "Hit", "peak", 0.65, 0.8, 0.6),
          L("bubble.swell", "Hit+0.05", "start", 0.4, 0.75, 0.65, 0.2)],
    shot=[_hit("bubble.seal", 0.75, 0.9, 0.6), _hit("bubble.pop", 0.55, 0.85, 0.3, 0.05)],
    hit=[_hit("bubble.swell", 0.35, 0.8, 1.4, 0.1), _hit("bubble.m1.fin", 0.8, 0.9, 0.5, 1.5),
         H("boom.heavy", 0.3, 1.0, 1.5), _hit("bubble.m1.tail", 0.3, 1.0, 1.5, 1.6)])
# C: a whirl of bubbling round the body (0 to 0.3); the dome inflates on Hit (a big fwump and the film snapping taut);
# a soft bubbling bed for the shield's 5 s (shield_pop: the break, the server's effect)
RECIPES["bubble_shield"] = recipe(
    "Bubble Shield (C)",
    cast=[L("bubble.swell", 0.0, "start", 0.4, 1.0, 0.3, 0.06),
          L("bubble.seal", "Hit", "peak", 0.75, 0.8, 0.6),
          L("bubble.pop", "Hit+0.12", "start", 0.4, 0.8, 0.25, 0.08)],
    loop=("bubble.float", "Hit", 5.0))
# V: a giant jacuzzi turning on (the riser, 0 to 1.0) with three spurts (0.70/0.82/0.92); the throw on Hit (a huge
# bwomp over the one deep boom) and the spiral's churning bubbling to 2.45; a shimmer of tiny plinks at 1.2; a band
# chain-pops on each pulse from "Delay" (1.4, with a deep wet boom), each a step higher; the heart bursts on the last
# (2.4: the big pop, water crashing, a torrent of pops); suds and soapy rain to ~7 s
RECIPES["bubble_storm"] = recipe(
    "Bubble Storm (V, ultimate)",
    cast=[L("bubble.storm.charge", "Hit", "end", 0.65, 1.0, 0.95),
          L("bubble.blow", 0.7, "start", 0.35, 1.2, 0.3, 0.1),
          L("bubble.blow", 0.82, "start", 0.4, 1.1, 0.3, 0.1),
          L("bubble.blow", 0.92, "start", 0.45, 1.0, 0.3, 0.1),
          L("bubble.seal", "Hit", "peak", 0.9, 0.75, 0.8),
          L("ult.boom", "Hit", "start", 0.75),
          L("bubble.storm.after", "Hit", "start", 1.2, 1.0, 1.45, 0.3),
          L("bubble.pop", "Hit+0.2", "start", 0.25, 1.5, 0.15, 0.05),
          L("bubble.pop", "Hit+0.27", "start", 0.25, 1.45, 0.15, 0.05),
          L("bubble.storm.pops", "Delay", "start", 0.8, 1.0, 0.5, 0.15),
          L("boom.heavy", "Delay", "start", 0.35)]
    + [L("bubble.storm.pops", f"Delay+{dt}", "start", 0.6, p, 0.4, 0.15)
       for dt, p in ((0.2, 1.06), (0.4, 1.12), (0.6, 1.18), (0.8, 1.25))]
    + [L("bubble.m1.fin", "Delay+1.0", "start", 0.9, 0.8, 0.6, 0.2),
       L("bubble.burst", "Delay+1.0", "start", 0.7, 0.85, 1.2, 0.5),
       L("bubble.storm.pops", "Delay+1.0", "start", 0.7, 0.95, 0.8, 0.3),
       L("bubble.storm.after", "Delay+1.05", "start", 1.0, 1.0, 4.5, 2.0)],
    hit=[_hit("bubble.m1.hit", 0.5, 0.95, 0.3)])
# F: a bubble swelling under the feet (0 to 0.3); the spring on Hit (a springy pop and a whoosh of bubbles up); riding
# inside a bubble (a muffled bubbling bed) until the landing pop at 2.85 and the patter after
RECIPES["bubble_hop"] = recipe(
    "Bubble Hop (F)",
    cast=[L("bubble.swell", 0.0, "start", 0.35, 1.0, 0.3, 0.06),
          L("bubble.m1.fin", "Hit", "start", 0.7, 1.2, 0.4, 0.15),
          L("bubble.blow", "Hit", "peak", 0.55, 1.0, 0.95),
          L("bubble.pop", "Hit+2.55", "start", 0.6, 0.9, 0.3, 0.1),
          L("bubble.m1.tail", "Hit+2.58", "start", 0.35, 1.0, 1.2, 0.6)],
    loop=("bubble.float", "Hit", 2.55))
# the shield breaking (the server's shield_pop): a loud wet pop of a huge bubble, a slosh thrown off all round, a
# crackle of little pops
EFFECTS = {
    "shield_pop": effect("Bubble Shield: popped", [
        L("bubble.m1.fin", 0.0, "start", 0.85, 0.85, 0.6, 0.2),
        L("bubble.burst", 0.02, "start", 0.6, 1.0, 1.0, 0.4),
        L("bubble.m1.tail", 0.08, "start", 0.35, 1.2, 1.0, 0.5)]),
}

# each recipe's level (_level): its render peak at the target, no variant draw far past 1.0 (scratch tool fit.py)
FIT = {
    'bubble.m1.1': 0.95,
    'bubble.m1.2': 0.949,
    'bubble.m1.3': 0.952,
    'bubble.m1.4': 0.985,
    'bubble_burst': 0.932,
    'trap_bubble': 1.13,
    'bubble_shield': 1.362,
    'bubble_storm': 0.825,
    'bubble_hop': 1.05,
    'shield_pop': 1.222,
}
for _k, _s in FIT.items():
    _level(RECIPES[_k] if _k in RECIPES else EFFECTS[_k], _s)
