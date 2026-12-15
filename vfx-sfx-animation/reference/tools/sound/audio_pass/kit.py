"""The recipe helpers every recipe file shares (recipes.py and each audio/pass/arts/<art>.py).

  L(slot, at, align, vol, pitch, span, fade)   a cast layer (see recipes.py for the words)
  H(slot, vol, pitch, delay)                   a hit layer, on the target, `delay` after the hit
  recipe(label, cast=, hit=, shot=, bounce=, parry=, form=, travel=, loop=)
                                               an Art's attack recipe (the group comes from its file)
  effect(label, layers)                        an Art's server-effect sound (transform, form_end, blink,
                                               shield_pop, heal, arc): layers timed in seconds from the effect

fade (optional) is how long the cut at `span` fades for; without it the cut fades for at most 0.08 s (the old
behaviour). Aftermath beds want a long one (1 to 2 s).
form (optional, Pact Arts) are layers added on top of `cast` while the caster is in its Pact form (the creature's
roar or screech under the move).
loop seconds 0 means the move's own duration (a flight's `duration`, spec.seconds).
"""


def L(slot, at="Hit", align="start", vol=1.0, pitch=1.0, span=None, fade=None):
    layer = {"slot": slot, "at": at, "align": align, "vol": vol, "pitch": pitch, "span": span}
    if fade is not None:
        layer["fade"] = fade
    return layer


def H(slot, vol=1.0, pitch=1.0, delay=0.0):
    return {"slot": slot, "at": delay, "align": "start", "vol": vol, "pitch": pitch, "span": None}


def recipe(label, **parts):
    return {"label": label, **parts}


def effect(label, layers):
    return {"label": label, "layers": layers}
