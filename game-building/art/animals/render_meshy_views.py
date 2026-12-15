# Skill copy: First look at a fresh Meshy model: its loose pieces and four views with a grid.
# From Roll Up Animals (its animal pipeline began in Unbox An Animal, which took it from Steal a Ride).
# Run: tools/one_blender.sh -P art/animals/render_meshy_views.py -- <id>
# Comments below cite the reference game's own BIBLE.md, CLAUDE.md, docs and build steps; the rules they stand
# for are in this skill's manual/14-models-block.md, 15-models-meshy.md and 16-studs-color-texture.md.
"""A first look at a model fresh from Meshy, before any cutting: its loose pieces and four views with a grid.
  tools/one_blender.sh -P art/animals/render_meshy_views.py -- <id>
Reads art/animals/<id>/<id>_meshy.glb. Prints every loose piece (size, middle, box) in the 100-units-tall, feet-on-zero
frame the cutter works in, and writes art/animals/<id>/out/meshy_views.png: front, its left side, three-quarter. env PIECES: how many loose pieces to list (16)."""
import bpy, bmesh, os, sys, math
import numpy as np
from mathutils import Vector
HERE = os.path.dirname(os.path.abspath(__file__))
PET = sys.argv[sys.argv.index("--") + 1]
OUT = os.path.join(HERE, PET, "out")
os.makedirs(OUT, exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene
bpy.ops.import_scene.gltf(filepath=os.path.join(HERE, PET, PET + "_meshy.glb"))
ob = next(o for o in bpy.data.objects if o.type == "MESH")
bpy.context.view_layer.objects.active = ob
ob.select_set(True)
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
me = ob.data
bm = bmesh.new()
bm.from_mesh(me)
bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
xs, ys, zs = ([v.co[i] for v in bm.verts] for i in range(3))
k = 100.0 / (max(zs) - min(zs))
off = Vector(((max(xs) + min(xs)) / 2, (max(ys) + min(ys)) / 2, min(zs)))
for v in bm.verts:
    v.co = (v.co - off) * k
seen, islands = set(), []
for v in bm.verts:
    if v in seen:
        continue
    stack, c = [v], [v]
    seen.add(v)
    while stack:
        x = stack.pop()
        for e in x.link_edges:
            o = e.other_vert(x)
            if o not in seen:
                seen.add(o); stack.append(o); c.append(o)
    islands.append(c)
islands.sort(key=len, reverse=True)
print("MESHY %s: %d triangles, %d verts, %d loose pieces; box x %.0f..%.0f y %.0f..%.0f z 0..100" % (
    PET, sum(len(f.verts) - 2 for f in bm.faces), len(bm.verts), len(islands), min(v.co.x for v in bm.verts),
    max(v.co.x for v in bm.verts), min(v.co.y for v in bm.verts), max(v.co.y for v in bm.verts)))
for i, c in enumerate(islands[:int(os.environ.get('PIECES', '16'))]):
    P = np.array([tuple(v.co) for v in c])
    print("PIECE %2d: %5d verts  middle (%4.0f %4.0f %4.0f)  x %4.0f..%-4.0f y %4.0f..%-4.0f z %3.0f..%-3.0f" % (
        i, len(c), *P.mean(0), P[:, 0].min(), P[:, 0].max(), P[:, 1].min(), P[:, 1].max(), P[:, 2].min(), P[:, 2].max()))
# cross-sections of the biggest piece: how wide it is at each height, to see where the legs join the body
body = np.array([tuple(v.co) for v in islands[0]])
for z in range(5, 100, 10):
    s = body[np.abs(body[:, 2] - z) < 3]
    if len(s):
        print("SLICE z %2d: x %4.0f..%-4.0f y %4.0f..%-4.0f (%d verts)" % (z, s[:, 0].min(), s[:, 0].max(), s[:, 1].min(), s[:, 1].max(), len(s)))
bm.to_mesh(me)
bm.free()
sc.render.engine = "BLENDER_EEVEE"
sc.view_settings.view_transform = "Standard"
w = bpy.data.worlds.new("W"); sc.world = w; w.use_nodes = True
w.node_tree.nodes["Background"].inputs[0].default_value = (0.75, 0.78, 0.82, 1)
sun = bpy.data.objects.new("Sun", bpy.data.lights.new("Sun", "SUN")); sc.collection.objects.link(sun)
sun.data.energy = 3.0; sun.rotation_euler = (math.radians(50), 0, math.radians(-35))
cam = bpy.data.objects.new("Cam", bpy.data.cameras.new("Cam")); sc.collection.objects.link(cam); sc.camera = cam
cam.data.type = "ORTHO"; cam.data.clip_end = 2000
for z in range(0, 101, 20):                 # a ruler: a thin slab every 20 units of height, behind and beside it
    for size, loc in (((0.4, 300, 0.4), (-95, 0, z)), ((300, 0.4, 0.4), (0, 120, z))):
        bpy.ops.mesh.primitive_cube_add(size=1, location=loc); bpy.context.object.scale = size
T, tiles = 420, []
for az, el in ((0, 0), (90, 0), (35, 15)):
    a, e = math.radians(az), math.radians(el)
    t = Vector((0, 0, 50))
    cam.location = t + Vector((math.sin(a) * math.cos(e), -math.cos(a) * math.cos(e), math.sin(e))) * 600
    cam.rotation_euler = (t - cam.location).to_track_quat("-Z", "Y").to_euler()
    cam.data.ortho_scale = 230
    sc.render.resolution_x = sc.render.resolution_y = T
    sc.render.filepath = os.path.join(OUT, "_mv%d.png" % len(tiles))
    bpy.ops.render.render(write_still=True)
    tiles.append(sc.render.filepath)
sheet = np.zeros((T, T * 3, 4), dtype=np.float32)
for i, p in enumerate(tiles):
    im = bpy.data.images.load(p)
    sheet[:, i * T:(i + 1) * T] = np.array(im.pixels[:], dtype=np.float32).reshape(T, T, 4)
    os.remove(p)
out = bpy.data.images.new("views", T * 3, T)
out.pixels = sheet.ravel()
out.filepath_raw = os.path.join(OUT, "meshy_views.png"); out.file_format = "PNG"; out.save()
print("VIEWS", out.filepath_raw)
