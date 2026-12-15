# Skill copy: Measures where Meshy painted a Meshy animal's eyes, for pet.json "eyes".
# From Roll Up Animals (its animal pipeline began in Unbox An Animal, which took it from Steal a Ride).
# Run: tools/one_blender.sh -b -P art/animals/find_eyes.py -- <id>
# Comments below cite the reference game's own BIBLE.md, CLAUDE.md, docs and build steps; the rules they stand
# for are in this skill's manual/14-models-block.md, 15-models-meshy.md and 16-studs-color-texture.md.
"""Where Meshy painted a Meshy animal's eyes, measured on the model (for pet.json "eyes": the modeled eyes go there).
  tools/one_blender.sh -b -P art/animals/find_eyes.py -- <id> [<id> ...]
Same frame as build_meshy_pet.py (100 tall, feet on z = 0, x its left, -y its front). Reads Meshy's own texture (the painted
eyes are on it), takes the dark faces of the head that look forward (the pupils: never the nose, which is in the middle), splits
them into the animal's left and right, and prints, per eye, its middle on the skin, the way it faces, the pupil's half height
and a suggested "a" (the whole painted eye is about PAD times the pupil), plus the head's middle line. Prints JSON to paste.
env DARK (luminance under which a texel is a pupil, 0.2), PAD (1.7), FRONT (how much a face must look forward, 0.15)."""
import bpy, bmesh, json, math, os, sys
import numpy as np
from mathutils import Vector

HERE = os.path.dirname(os.path.abspath(__file__))
DARK = float(os.environ.get("DARK", "0.2"))
PAD = float(os.environ.get("PAD", "1.7"))
FRONT = float(os.environ.get("FRONT", "0.15"))

for PET in sys.argv[sys.argv.index("--") + 1:]:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=os.path.join(HERE, PET, PET + "_meshy.glb"))
    ob = next(o for o in bpy.data.objects if o.type == "MESH")
    bpy.context.view_layer.objects.active = ob
    ob.select_set(True)
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    img = ob.data.materials[0].node_tree.nodes["Principled BSDF"].inputs["Base Color"].links[0].from_node.image
    W, Hh = img.size
    px = np.array(img.pixels[:], dtype=np.float32).reshape(Hh, W, 4)
    cfg = json.load(open(os.path.join(HERE, PET, "pet.json")))
    bm = bmesh.new()
    bm.from_mesh(ob.data)
    xs, ys, zs = ([v.co[i] for v in bm.verts] for i in range(3))
    k = 100.0 / (max(zs) - min(zs))
    off = Vector(((max(xs) + min(xs)) / 2, (max(ys) + min(ys)) / 2, min(zs)))
    for v in bm.verts:
        v.co = (v.co - off) * k
    bm.normal_update()
    uv = bm.loops.layers.uv.active
    neck_p, neck_n = Vector(cfg["neck"][0]), Vector(cfg["neck"][1]).normalized()
    head = []
    for f in bm.faces:
        c = f.calc_center_median()
        if (c - neck_p).dot(neck_n) <= 0:
            continue
        u = sum((l[uv].uv for l in f.loops), Vector((0, 0))) / len(f.loops)
        x, y = int(min(W - 1, max(0, u.x * W))), int(min(Hh - 1, max(0, u.y * Hh)))
        r, g, b = px[y, x, :3]
        lum = 0.2126 * r + 0.7152 * g + 0.0722 * b
        head.append((f, c, f.normal.copy(), f.calc_area(), lum))
    if not head:
        print("FINDEYES", PET, "no head faces in front of the neck plane")
        continue
    cx = sum(h[1].x * h[3] for h in head) / sum(h[3] for h in head)
    dark = [h for h in head if h[4] < DARK and -h[2].y > FRONT]
    out = []
    for side, sgn in (("L", 1), ("R", -1)):
        g = [h for h in dark if (h[1].x - cx) * sgn > 2.0]
        if not g:
            print("FINDEYES", PET, side, "nothing dark on that side")
            continue
        # the biggest blob: the faces round the darkest heavy middle
        mid = sum((h[1] * h[3] for h in g), Vector()) / sum(h[3] for h in g)
        g = [h for h in g if (h[1] - mid).length < 9]
        A = sum(h[3] for h in g)
        c = sum((h[1] * h[3] for h in g), Vector()) / A
        n = sum((h[2] * h[3] for h in g), Vector()).normalized()
        zlo, zhi = min(h[1].z for h in g), max(h[1].z for h in g)
        half = max(0.6, (zhi - zlo) / 2 + 0.5)
        out.append({"side": side, "c": [round(c.x, 2), round(c.y, 2), round(c.z, 2)], "n": [round(n.x, 3), round(n.y, 3), round(n.z, 3)],
                    "a": round(half * PAD, 2), "w": 0.92, "_pupil_half": round(half, 2), "_faces": len(g)})
    print("FINDEYES", PET, "head middle x %.2f" % cx)
    print("FINDEYES_JSON", PET, json.dumps(out))
