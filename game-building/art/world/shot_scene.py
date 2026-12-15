# shot_scene.py: renders pieces where they will stand (a spec of pieces, plain boxes for ground, a camera) to judge a
# layout before building it in Studio. From Roll Up Animals.
# Run: tools/one_blender.sh -P art/world/shot_scene.py -- <spec.json>   (the spec's keys are in the docstring below)
# Comments inside cite the reference game's build steps, BIBLE.md sections and CLAUDE.md rule numbers: they are its
# history, kept because they say why, not this game's numbering.
"""A look at world pieces where they stand (build step 22b): tools/one_blender.sh -P art/world/shot_scene.py -- <spec.json>
spec: {"out": png, "res": [w, h], "cam": [x, y, z], "look": [x, y, z], "lens": 24 (mm),
       "put": [[piece, x, y, z, yaw_degrees], ...], "boxes": [[x0, y0, z0, x1, y1, z1, "#rrggbb"], ...]}   (Roblox studs; a world piece is put at 0, 0, 0)
One small EEVEE render with the studs drawn as the game draws them. The name matches tools/one_blender.sh's RENDER, so
only one runs at a time."""
import json, math, os, sys
import bpy
from mathutils import Vector, Matrix
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE); sys.path.insert(0, os.path.join(os.path.dirname(HERE), "kit"))
import studkit as K, pieces

spec = json.load(open(sys.argv[sys.argv.index("--")+1]))
K.reset()
objs, mats, built = [], {}, {}
for name, x, y, z, yaw in spec["put"]:
    p = pieces.PIECES[name]()
    if not name.startswith(("pipe_", "hill_")): K.zfix(p)
    obs = K.to_blender(p, 1.0)
    for o in obs:
        tag = o.name.split(".")[0].rsplit("_", 1)[-1]
        mats[o.name.split(".")[0]] = "Neon" if tag == "N" else ("S4" if tag == "P" else tag)
        # Roblox (x, y, z) -> Blender (-x, z, y); yaw about Roblox y = Blender z
        o.matrix_world = Matrix.Translation(Vector(K.B((x, y, z)))) @ Matrix.Rotation(math.radians(yaw), 4, "Z") @ o.matrix_world
    objs += obs
# plain boxes for the ground round them: [x0, y0, z0, x1, y1, z1, "#rrggbb"] (Roblox studs)
for i, b in enumerate(spec.get("boxes", [])):
    q = K.Piece("Box%d_P" % i)
    lo, hi = b[:3], b[3:6]
    q.box("Box%d_S1" % i, tuple((lo[k]+hi[k])/2 for k in range(3)), tuple(hi[k]-lo[k] for k in range(3)), K.rgb(b[6]))
    for o in K.to_blender(q, 1.0):
        mats[o.name.split(".")[0]] = "S1"; objs.append(o)
sc = bpy.context.scene
res = spec.get("res", [900, 600])
sc.render.engine = "BLENDER_EEVEE"; sc.render.resolution_x, sc.render.resolution_y = res; sc.view_settings.view_transform = "Standard"
w = bpy.data.worlds.new("Sky"); sc.world = w; w.use_nodes = True
w.node_tree.nodes["Background"].inputs[0].default_value = (0.50, 0.68, 0.88, 1); w.node_tree.nodes["Background"].inputs[1].default_value = 0.75
sun = bpy.data.objects.new("Sun", bpy.data.lights.new("Sun", "SUN")); sc.collection.objects.link(sun)
sun.rotation_euler = (0.75, 0.12, 2.5); sun.data.energy = spec.get("sun", 3.2); sun.data.angle = 0.05
cam = bpy.data.objects.new("Cam", bpy.data.cameras.new("Cam")); sc.collection.objects.link(cam); sc.camera = cam
cam.data.lens = spec.get("lens", 24); cam.data.clip_end = 6000
L = Vector(K.B(spec["look"])); P = Vector(K.B(spec["cam"])); cam.location = P; cam.rotation_euler = (L-P).to_track_quat("-Z", "Y").to_euler()
TILE = {"S1": 1.0, "S2": 0.5, "S4": 0.25, "M1": 1.0, "M2": 0.5, "M4": 0.25}
cache = {}
for o in objs:
    t = mats.get(o.name.split(".")[0], "S4")
    if t not in cache: cache[t] = K.preview_material(t, TILE.get(t.replace("G", "S").replace("C", "S"), 0.25))
    o.data.materials.clear(); o.data.materials.append(cache[t])
sc.render.filepath = os.path.abspath(spec["out"]); bpy.ops.render.render(write_still=True)
print("SHOT", spec["out"], flush=True)
