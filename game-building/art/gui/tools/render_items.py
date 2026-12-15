"""Renders of the shops' items (Roll Up Animals' wheels and balls), one picture each, as Codex's references for their
tiles: Codex repaints a render far better than it draws from words. From Roll Up Animals. Needs the world kit
(art/world/pieces.py with its PIECES table, art/kit/studkit.py: see manual/17) and Blender through tools/one_blender.sh.
  tools/one_blender.sh -P art/gui/tools/render_items.py -- [wheel_1 ball_3 ...]   (no names: all ten wheels and twelve balls)
Writes art/gui/refs/items/<name>.png (500 x 500). One Blender job, renders one after another (one_blender.sh's render
lock: the script's name has "render" in it)."""
import os
import sys

import bpy
from mathutils import Vector

ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", ".."))
sys.path.insert(0, os.path.join(ROOT, "art", "world"))
sys.path.insert(0, os.path.join(ROOT, "art", "kit"))
import pieces  # noqa: E402
import studkit as K  # noqa: E402

OUT = os.path.join(ROOT, "art", "gui", "refs", "items")
args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
names = args or ["wheel_%d" % i for i in range(1, 11)] + ["ball_%d" % i for i in range(1, 13)]
for name in names:
    K.reset()
    p = pieces.PIECES[name]()
    K.zfix(p)
    obs = K.to_blender(p, 1.0)
    bpy.context.view_layer.update()
    lo = Vector((min(min((o.matrix_world @ Vector(c))[k] for c in o.bound_box) for o in obs) for k in range(3)))
    hi = Vector((max(max((o.matrix_world @ Vector(c))[k] for c in o.bound_box) for o in obs) for k in range(3)))
    mats = {}
    for o in obs:
        tag = o.name.split(".")[0].rsplit("_", 1)[-1]
        mats[o.name.split(".")[0]] = "Neon" if tag == "N" else ("S4" if tag == "P" else tag)
    size = max(hi.x - lo.x, hi.y - lo.y, hi.z - lo.z)
    mid = ((lo.x + hi.x) / 2, (lo.y + hi.y) / 2, (lo.z + hi.z) / 2)
    look = (-mid[0], mid[2], mid[1])  # Roblox coordinates (studkit.B turns them back)
    cam = (1.45, 0.75, -1.35) if name.startswith("wheel") else (0.9, 0.9, -1.9)
    K.preview(obs, mats, os.path.join(OUT, name + ".png"), size, cam=cam, res=(500, 500), look=look, ground=False)
    print("ITEM", name, flush=True)
