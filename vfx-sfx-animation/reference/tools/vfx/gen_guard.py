"""A stop for the asset generators (gen_anims, gen_vfx, gen_forms, gen_weapons, gen_npcs): refuse to write a module
that would drop asset ids the game ships today.

Why (2026-12-10): art/ was deleted from disk in November and came back in parts. A generator writes its module from
its input files alone, so with a short input it silently removes every other clip, kit or model from the game. A
real change replaces ids one for one or adds some; losing many at once means the input is incomplete. Rebuild the
input first (tools/rebuild_anim_ids.py, tools/rebuild_vfx_inputs.py), or pass --force when the loss is meant.
"""
import os
import re
import sys


def write(dst, text, allow=2):
    """Write `text` to `dst` unless more than `allow` of the asset ids in the file there would be gone."""
    if os.path.exists(dst) and "--force" not in sys.argv:
        have = set(re.findall(r"\d{10,}", open(dst).read()))
        gone = have - set(re.findall(r"\d{10,}", text))
        new = set(re.findall(r"\d{10,}", text)) - have
        # an id swapped for a new one is a re-upload; only ids that vanish with nothing in their place count
        lost = len(gone) - len(new)
        if lost > allow:
            raise SystemExit(
                f"{os.path.basename(dst)}: this would drop {lost} asset ids the game ships today "
                f"({len(have)} now). The generator's input files are incomplete (art/ was rebuilt in parts: see "
                f"tools/gen_guard.py). Nothing written. Pass --force only if the loss is meant."
            )
    open(dst, "w").write(text)
