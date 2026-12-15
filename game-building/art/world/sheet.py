# sheet.py: renders a grid of pieces with the studs drawn as the game draws them, to look at before uploading.
# From Roll Up Animals. Run: tools/one_blender.sh -P art/world/sheet.py -- art/world/previews/<name>.png <cols> <piece> ...
# One small EEVEE render; the name takes one_blender.sh's render lock.
# Comments inside cite the reference game's build steps, BIBLE.md sections and CLAUDE.md rule numbers: they are its
# history, kept because they say why, not this game's numbering.
"""A look at world pieces (build step 6): tools/one_blender.sh -P art/world/sheet.py -- <out.png> <cols> <piece> [piece ...]
Lays the pieces out on a grid (each in a cell as big as the biggest), studs drawn as the game draws them, one small render.
Renders take the render lock (the name matches tools/one_blender.sh's RENDER), so only one runs at a time."""
import math, os, sys
import bpy
from mathutils import Vector
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE); sys.path.insert(0, os.path.join(os.path.dirname(HERE), "kit"))
import studkit as K, pieces

args = sys.argv[sys.argv.index("--")+1:]
out, cols, names = os.path.abspath(args[0]), int(args[1]), args[2:]
K.reset()
groups = []
for name in names:
    p = pieces.PIECES[name]()
    if not name.startswith(("pipe_", "hill_")): K.zfix(p)
    obs = K.to_blender(p, 1.0)
    bpy.context.view_layer.update()
    lo = Vector((min(min((o.matrix_world @ Vector(c))[k] for c in o.bound_box) for o in obs) for k in range(3)))
    hi = Vector((max(max((o.matrix_world @ Vector(c))[k] for c in o.bound_box) for o in obs) for k in range(3)))
    groups.append((obs, lo, hi))
cell = max(max(hi.x-lo.x, hi.y-lo.y) for _, lo, hi in groups)*1.15
rows = math.ceil(len(groups)/cols)
for i, (obs, lo, hi) in enumerate(groups):
    cx, cy = (i % cols)*cell, (i//cols)*cell   # Blender x = -Roblox x, Blender y = Roblox z
    d = Vector((cx-(lo.x+hi.x)/2, cy-(lo.y+hi.y)/2, -lo.z))
    for o in obs: o.location += d
mats = {}
allobs = [o for obs, _, _ in groups for o in obs]
for o in allobs:
    tag = o.name.split(".")[0].rsplit("_", 1)[-1]
    mats[o.name.split(".")[0]] = "Neon" if tag == "N" else ("S4" if tag == "P" else tag)
tall = max(hi.z-lo.z for _, lo, hi in groups)
W = max(cols, 1)*cell; D = rows*cell
size = max(W, D)*0.8
# look at the grid's middle, in Roblox coordinates (preview() turns them with studkit.B)
look = (-(cols-1)*cell/2, tall*0.35, (rows-1)*cell/2)
res = (min(1400, 360*cols), min(1000, int(360*rows*0.8)+200))
K.preview(allobs, mats, out, size, cam=(0.0, 0.85, -1.25), res=res, look=look)
print("SHEET", out, flush=True)
