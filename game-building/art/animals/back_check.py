# Skill copy: Finds one-sided sheets whose backs show (Roblox draws only fronts).
# From Roll Up Animals (its animal pipeline began in Unbox An Animal, which took it from Steal a Ride).
# Run: tools/one_blender.sh -b -P art/animals/back_check.py -- <id>
# Comments below cite the reference game's own BIBLE.md, CLAUDE.md, docs and build steps; the rules they stand
# for are in this skill's manual/14-models-block.md, 15-models-meshy.md and 16-studs-color-texture.md.
"""Roblox draws only the front of a triangle (MeshPart.DoubleSided off), Blender draws both: a thin sheet with one side
(a paper wing, a ribbon, a petal) is whole in every Blender picture and has holes in the game. This finds the backs that
can be seen from outside:
  tools/one_blender.sh -b -P art/animals/back_check.py -- <id> [<id> ...]
From the middle of every triangle, rays go out behind it; where a good part of them meet nothing, its back can be seen. Prints
how much of each animal that is (percent of its skin, and the biggest spots). What to do about it: "double_sided" in pet.json
(art/install/install_pets.py turns MeshPart.DoubleSided on)."""
import bpy, math, os, sys
from mathutils import Vector
from mathutils.bvhtree import BVHTree

HERE = os.path.dirname(os.path.abspath(__file__))
ids = sys.argv[sys.argv.index("--") + 1:]
N = 24
DIRS = []
for i in range(N):  # an even spread over the half sphere round +z
    z = 1 - (i + 0.5) / N
    r, a = math.sqrt(1 - z * z), i * 2.399963
    DIRS.append(Vector((r * math.cos(a), r * math.sin(a), z)))
for pet in ids:
    bpy.ops.wm.open_mainfile(filepath=os.path.join(HERE, pet, "out", pet + ".blend"))
    ob = next(o for o in bpy.data.objects if o.type == "MESH" and len(o.data.polygons) > 100)
    me = ob.data
    me.calc_loop_triangles()
    co = [v.co.copy() for v in me.vertices]
    tris = [tuple(t.vertices) for t in me.loop_triangles]
    H = max(c.z for c in co) - min(c.z for c in co)
    H = H if H > 1e-6 else max(c.y for c in co) - min(c.y for c in co)
    bvh = BVHTree.FromPolygons(co, tris)
    total, bad, spots = 0.0, 0.0, []
    for k, (a, b, c) in enumerate(tris):
        A, B, C = co[a], co[b], co[c]
        cr = (B - A).cross(C - A)
        area = cr.length / 2
        total += area
        if area < (0.002 * H) ** 2:
            continue
        n = cr.normalized()
        m = (A + B + C) / 3
        # a second sheet lying on this one, facing the other way, is its back
        if any(i != k and d < 0.004 * H and ((co[tris[i][1]] - co[tris[i][0]]).cross(co[tris[i][2]] - co[tris[i][0]])).dot(n) < 0 for _, _, i, d in bvh.find_nearest_range(m, 0.004 * H)):
            continue
        rot = Vector((0, 0, 1)).rotation_difference(-n)
        out = sum(1 for d in DIRS if bvh.ray_cast(m - n * 0.0015 * H, rot @ d)[0] is None)
        if out >= N * 0.2:
            bad += area
            spots.append((area, out, m))
    spots.sort(key=lambda s: -s[0])
    print("BACKS %-18s %5d tris, %4d with a back that can be seen, %5.2f%% of its skin  biggest: %s" % (
        pet, len(tris), len(spots), 100 * bad / total, "; ".join("%.2f%% at (%.2f %.2f %.2f)" % (100 * s[0] / total, s[2].x / H, s[2].y / H, s[2].z / H) for s in spots[:4])))
