"""The ElevenLabs takes (audio/eleven/manifest.json; the user, 2026-12-02: every sound effect is made with
ElevenLabs). An Art whose slots are ElevenLabs takes shows each slot's own prompt (what the take was made from)
in place of the library search prompt it had."""
import json
import os

_M = json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "eleven", "manifest.json")))
PROMPTS = {s["slot"]: s["prompt"] for s in _M["sounds"]}


def reprompt(slots):
    return {k: (v[0], v[1], PROMPTS.get(k, v[2]), *v[3:]) for k, v in slots.items()}


def leveled(recipes, scale):
    """Every layer of these recipes at `scale` (the balance stays as written)."""
    for r in recipes.values():
        for part in ("cast", "hit", "shot", "form", "layers"):
            for layer in r.get(part) or []:
                layer["vol"] = round(layer["vol"] * scale, 3)
    return recipes
