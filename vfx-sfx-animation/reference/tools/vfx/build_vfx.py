"""The VFX mesh kit (bible Section 15: mesh VFX for rings, shockwaves, slashes, spirals, shards, rocks, pillars,
flame tongues, droplets, wave crests, domes). Runs inside headless Blender through tools/one_blender.sh:

  tools/one_blender.sh -P art/vfx/build_vfx.py      -> art/vfx/out/vfx_kit.fbx + vfx_kit.json

Every mesh is built from code with bmesh, sized to a unit box so the client scales it with MeshPart.Size, and named
after its key (one FBX, one Model upload, one MeshPart per key). Shapes are untextured: the client gives them a
Material (Neon cores, ForceField water and air, Glass ice, the ground's own material for rocks) and a palette
color; the grayscale textures come in the 2D Art Pass (art/vfx/TEXTURES.md). Units: 1 Blender unit = 1 stud, Z
up; exported like the world kit (art/world/build_kit.py) so Roblox gets (x, y, z) -> (-x, z, y).

Each mesh's natural axes in Roblox space: rings, shocks, crescents and domes lie flat (normal +Y); spirals,
pillars, flames and shards point up +Y; the wave crest faces -Z (its curl travels forward)."""
import json
import math
import os
import random
import sys

import bmesh
import bpy
from mathutils import Matrix, Vector

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "out")
random.seed(15)


def new_obj(name, bm):
    me = bpy.data.meshes.new(name)
    bm.normal_update()
    bm.to_mesh(me)
    bm.free()
    ob = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(ob)
    return ob


def ring_loop(bm, r, z, n, phase=0.0):
    return [bm.verts.new((r * math.cos(2 * math.pi * i / n + phase), r * math.sin(2 * math.pi * i / n + phase), z)) for i in range(n)]


def bridge(bm, a, b, closed=True):
    n = len(a)
    for i in range(n if closed else n - 1):
        j = (i + 1) % n
        bm.faces.new((a[i], a[j], b[j], b[i]))


def double(bm):
    """Both sides visible (thin VFX sheets are seen from above and below)."""
    for f in list(bm.faces):
        vs = list(f.verts)
        try:
            bm.faces.new(list(reversed(vs)))
        except ValueError:
            pass


def ring(name, inner=0.78, n=64):
    """A flat annulus, outer radius 1 (2 studs across): shockwave rings, telegraph rims."""
    bm = bmesh.new()
    a, b = ring_loop(bm, 1.0, 0, n), ring_loop(bm, inner, 0, n)
    bridge(bm, a, b)
    double(bm)
    return new_obj(name, bm)


def shock(name, n=56):
    """An open band, radius 1, 1 tall, flaring out at the top: the rising wall of a shockwave."""
    bm = bmesh.new()
    a, b = ring_loop(bm, 1.0, 0, n), ring_loop(bm, 1.18, 1.0, n)
    bridge(bm, a, b)
    double(bm)
    return new_obj(name, bm)


def crescent(name, n=40, sweep=200):
    """A slash arc: a crescent ribbon lying flat, radius 1, thick in the middle and sharp at both tips."""
    bm = bmesh.new()
    outer, inner = [], []
    for i in range(n + 1):
        u = i / n
        a = math.radians(-sweep / 2 + sweep * u)
        w = 0.34 * math.sin(math.pi * u) ** 0.8
        outer.append(bm.verts.new((math.cos(a), math.sin(a), 0)))
        inner.append(bm.verts.new(((1 - w) * math.cos(a), (1 - w) * math.sin(a), 0)))
    bridge(bm, outer, inner, closed=False)
    double(bm)
    return new_obj(name, bm)


def spiral(name, turns=2.5, n=120, width=0.22):
    """A helix ribbon, radius 1 at the base narrowing to 0.55 at the top, 2 tall: tornado and wind spirals."""
    bm = bmesh.new()
    lo, hi = [], []
    for i in range(n + 1):
        u = i / n
        a = 2 * math.pi * turns * u
        r = 1.0 - 0.45 * u
        z = 2.0 * u
        lo.append(bm.verts.new((r * math.cos(a), r * math.sin(a), z)))
        hi.append(bm.verts.new((r * math.cos(a), r * math.sin(a), z + width * (0.4 + 0.6 * math.sin(math.pi * u)))))
    bridge(bm, lo, hi, closed=False)
    double(bm)
    return new_obj(name, bm)


def lathe(name, profile, n=16, cap_top=True, cap_bottom=True):
    """A solid of revolution about Z from (radius, z) points, bottom to top."""
    bm = bmesh.new()
    loops = []
    for r, z in profile:
        loops.append(ring_loop(bm, max(r, 1e-4), z, n))
    for a, b in zip(loops, loops[1:]):
        bridge(bm, a, b)
    if cap_bottom:
        bm.faces.new(list(reversed(loops[0])))
    if cap_top:
        bm.faces.new(loops[-1])
    return new_obj(name, bm)


def shard(name):
    """An ice shard: a long faceted six-sided bipyramid, 2 tall, 0.5 across, its point up."""
    bm = bmesh.new()
    mid = ring_loop(bm, 0.25, 0.45, 6, phase=0.3)
    top = bm.verts.new((0.03, -0.02, 2.0))
    bot = bm.verts.new((0, 0, 0))
    for i in range(6):
        j = (i + 1) % 6
        bm.faces.new((mid[i], mid[j], top))
        bm.faces.new((mid[j], mid[i], bot))
    return new_obj(name, bm)


def rock(name, seed, sub=1, rough=0.22):
    """A low-poly rock chunk, about 1 stud across: debris, crater rocks, the boulder."""
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=sub, radius=0.5)
    rnd = random.Random(seed)
    for v in bm.verts:
        v.co *= 1 + rnd.uniform(-rough, rough)
        v.co.z *= 0.78
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return new_obj(name, bm)


def pillar(name, n=6):
    """A stone column, 2 tall, radius 0.5, its top broken into a jagged crown."""
    bm = bmesh.new()
    base = ring_loop(bm, 0.5, 0, n)
    mid = ring_loop(bm, 0.46, 1.6, n)
    rnd = random.Random(7)
    top = [bm.verts.new((0.4 * math.cos(2 * math.pi * i / n), 0.4 * math.sin(2 * math.pi * i / n), 1.75 + rnd.uniform(0, 0.25))) for i in range(n)]
    bridge(bm, base, mid)
    bridge(bm, mid, top)
    peak = bm.verts.new((0.05, 0.02, 2.0))
    for i in range(n):
        bm.faces.new((top[i], top[(i + 1) % n], peak))
    bm.faces.new(list(reversed(base)))
    return new_obj(name, bm)


def wave(name, n=24, m=10):
    """A wave crest: a sheet 2 wide that rises from the ground and curls forward (-Y in Blender = -Z in Roblox)."""
    bm = bmesh.new()
    rows = []
    for j in range(m + 1):
        v = j / m
        a = math.radians(200 * v)
        # the profile: up the face, over the lip and curling down in front
        y = 0.55 * math.sin(a) - 0.5 * v
        z = 0.55 * (1 - math.cos(a)) * 0.9
        row = []
        for i in range(n + 1):
            u = i / n
            x = -1 + 2 * u
            taper = math.sin(math.pi * u) ** 0.5
            row.append(bm.verts.new((x, y * taper, z * (0.35 + 0.65 * taper))))
        rows.append(row)
    for a, b in zip(rows, rows[1:]):
        bridge(bm, a, b, closed=False)
    double(bm)
    return new_obj(name, bm)


def dome(name, n=28, m=10):
    """A half shell, radius 1, open at the bottom: shields and bursts."""
    prof = [(math.cos(math.pi / 2 * j / m), math.sin(math.pi / 2 * j / m)) for j in range(m + 1)]
    bm = bmesh.new()
    loops = [ring_loop(bm, max(r, 1e-3), z, n) for r, z in prof[:-1]]
    for a, b in zip(loops, loops[1:]):
        bridge(bm, a, b)
    tip = bm.verts.new((0, 0, 1))
    last = loops[-1]
    for i in range(n):
        bm.faces.new((last[i], last[(i + 1) % n], tip))
    double(bm)
    return new_obj(name, bm)


def streak(name):
    """A thin tapered spike, 2 long along +Y in Roblox (Blender Z): wind lines, sparks, ice needles."""
    return lathe(name, [(0.0, 0.0), (0.1, 0.3), (0.06, 1.4), (0.0, 2.0)], n=6)


PIECES = {
    "ring": lambda n: ring(n),
    "ring_thin": lambda n: ring(n, inner=0.92),
    "shock": shock,
    "crescent": crescent,
    "spiral": spiral,
    "shard": shard,
    "rock_a": lambda n: rock(n, 1),
    "rock_b": lambda n: rock(n, 2, rough=0.3),
    "rock_c": lambda n: rock(n, 3, sub=2, rough=0.18),
    "pillar": pillar,
    "flame": lambda n: lathe(n, [(0.0, 0.0), (0.42, 0.18), (0.5, 0.45), (0.38, 0.9), (0.2, 1.4), (0.0, 2.0)], n=12),
    "droplet": lambda n: lathe(n, [(0.0, 0.0), (0.42, 0.2), (0.5, 0.5), (0.4, 0.8), (0.18, 1.05), (0.0, 1.2)], n=10),
    "orb": lambda n: lathe(n, [(math.sin(math.pi * k / 8) * 0.5, 0.5 - 0.5 * math.cos(math.pi * k / 8)) for k in range(9)], n=14),
    "wave": wave,
    "dome": dome,
    "streak": streak,
}


def main():
    os.makedirs(OUT, exist_ok=True)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    meta = {}
    for name, fn in PIECES.items():
        ob = fn(name)
        me = ob.data
        tris = sum(len(p.vertices) - 2 for p in me.polygons)
        lo = Vector([min(v.co[i] for v in me.vertices) for i in range(3)])
        hi = Vector([max(v.co[i] for v in me.vertices) for i in range(3)])
        size = hi - lo
        # Roblox axes: (x, y, z) -> (-x, z, y)
        meta[name] = {"tris": tris, "size": [round(size.x, 3), round(size.z, 3), round(size.y, 3)],
                      "min": [round(-hi.x, 3), round(lo.z, 3), round(lo.y, 3)]}
    total = sum(m["tris"] for m in meta.values())
    for ob in bpy.data.objects:
        ob.select_set(True)
    path = os.path.join(OUT, "vfx_kit.fbx")
    bpy.ops.export_scene.fbx(filepath=path, use_selection=True, object_types={"MESH"}, mesh_smooth_type="FACE",
                             apply_unit_scale=True, apply_scale_options="FBX_SCALE_NONE", axis_forward="-Z",
                             axis_up="Y", add_leaf_bones=False, bake_anim=False, use_mesh_modifiers=False)
    json.dump({"pieces": meta, "tris": total}, open(os.path.join(OUT, "vfx_kit.json"), "w"), indent=1)
    print(f"VFX kit: {len(meta)} meshes, {total} triangles -> {path}")
    if total > 6000:
        print("FAIL: the VFX kit is over its 6,000-triangle budget")
        sys.exit(1)


main()
