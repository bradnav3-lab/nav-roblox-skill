"""The 3D water kit (the water lab, 2026-11-05): lit, shaded water shapes instead of flat sheets. Runs inside headless
Blender through tools/one_blender.sh:

  tools/one_blender.sh -P art/vfx/build_water.py      -> art/vfx/out/water_kit.fbx + water_kit.json

Pieces (one FBX, one Model upload; tools/gen_vfx.py lists them in Shared.VFXAssets.water):
- wtube: a smooth tube of water with a bone at every ring (wb01..wbNN, all children of wroot). The client puts each
  bone on a path every frame (PowerFX's water body), so one mesh bends into any stream, whip or tendril. Its rings
  are a fixed profile: thinner at the start (the hand), full through the body, a rounded head.
- wdrop: a smooth drop, round with a slight tail (drops fly head first and stretch with their speed).
- wsplash_NN: a real splash, one mesh per frame, from Blender's fluid solver (art/vfx/water_sim.py writes them to
  out/splash/). Played one frame at a time by the client.

Smooth shading everywhere: the water is lit (Glass in Roblox), and faceted normals read as cut crystal, not water.
Units: 1 Blender unit = 1 stud, Z up, exported like build_vfx.py so Roblox gets (x, y, z) -> (-x, z, y).
"""
import glob
import json
import math
import os
import sys

import bmesh
import bpy
from mathutils import Vector

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "out")
SPLASH = os.path.join(OUT, "splash")

RINGS = 24  # bones along the tube
SIDES = 12
TUBE_LEN = 23.0  # rest length (studs); the client spaces the bones along its own path
RADIUS = 0.5  # the body's radius at rest (a 1-stud-wide stream); the client sizes the part for wider water


def profile(u):
    """The tube's radius factor along it (0 = the start at the hand, 1 = the head)."""
    start = 0.55 + 0.45 * min(1.0, u / 0.25)  # thinner where it leaves the hand
    return start


def tube():
    bm = bmesh.new()
    uv = bm.loops.layers.uv.new("UVMap")
    rings = []
    for i in range(RINGS):
        u = i / (RINGS - 1)
        y = u * TUBE_LEN
        r = RADIUS * profile(u)
        ring = []
        for j in range(SIDES):
            a = 2 * math.pi * j / SIDES
            ring.append(bm.verts.new((r * math.cos(a), y, r * math.sin(a))))
        rings.append(ring)
    for i in range(RINGS - 1):
        for j in range(SIDES):
            k = (j + 1) % SIDES
            f = bm.faces.new((rings[i][j], rings[i][k], rings[i + 1][k], rings[i + 1][j]))
            for loop, (uu, vv) in zip(f.loops, ((j, i), (j + 1, i), (j + 1, i + 1), (j, i + 1))):
                loop[uv].uv = (uu / SIDES, vv / (RINGS - 1))
    # rounded caps: a half dome of three rings past each end, weighted to the end bone
    caps = []
    for end, sign in ((0, -1), (RINGS - 1, 1)):
        y0 = rings[end][0].co.y
        r0 = RADIUS * profile(end / (RINGS - 1))
        prev = rings[end]
        cap_rings = []
        for s in (1, 2, 3):
            ang = s / 4 * math.pi / 2
            rr = r0 * math.cos(ang)
            yy = y0 + sign * r0 * math.sin(ang)
            ring = [bm.verts.new((rr * math.cos(2 * math.pi * j / SIDES), yy, rr * math.sin(2 * math.pi * j / SIDES)))
                    for j in range(SIDES)]
            for j in range(SIDES):
                k = (j + 1) % SIDES
                quad = (prev[j], prev[k], ring[k], ring[j]) if sign > 0 else (ring[j], ring[k], prev[k], prev[j])
                f = bm.faces.new(quad)
                for loop in f.loops:
                    loop[uv].uv = (0.5, 0.0 if sign < 0 else 1.0)
            cap_rings.append(ring)
            prev = ring
        tip = bm.verts.new((0, y0 + sign * r0, 0))
        for j in range(SIDES):
            k = (j + 1) % SIDES
            tri = (prev[j], prev[k], tip) if sign > 0 else (tip, prev[k], prev[j])
            f = bm.faces.new(tri)
            for loop in f.loops:
                loop[uv].uv = (0.5, 0.0 if sign < 0 else 1.0)
        caps.append((end, cap_rings, tip))
    bm.normal_update()
    me = bpy.data.meshes.new("wtube")
    bm.to_mesh(me)
    # vertex index -> bone: rings in order, then each cap's rings and tip
    owner = []
    for i in range(RINGS):
        owner += [i] * SIDES
    for end, cap_rings, _tip in caps:
        owner += [end] * (SIDES * len(cap_rings)) + [end]
    bm.free()
    for p in me.polygons:
        p.use_smooth = True
    ob = bpy.data.objects.new("wtube", me)
    bpy.context.collection.objects.link(ob)

    arm = bpy.data.armatures.new("wtube_rig")
    rig = bpy.data.objects.new("wtube_rig", arm)
    bpy.context.collection.objects.link(rig)
    bpy.context.view_layer.objects.active = rig
    bpy.ops.object.mode_set(mode="EDIT")
    root = arm.edit_bones.new("wroot")
    root.head = (0, -1.0, 0)
    root.tail = (0, -0.5, 0)
    names = []
    for i in range(RINGS):
        b = arm.edit_bones.new(f"wb{i + 1:02d}")
        y = i / (RINGS - 1) * TUBE_LEN
        b.head = (0, y, 0)
        b.tail = (0, y + 0.4, 0)
        b.parent = root
        b.use_connect = False
        names.append(b.name)
    bpy.ops.object.mode_set(mode="OBJECT")
    groups = [ob.vertex_groups.new(name=nm) for nm in names]
    for vi, bi in enumerate(owner):
        groups[bi].add([vi], 1.0, "REPLACE")
    mod = ob.modifiers.new("rig", "ARMATURE")
    mod.object = rig
    ob.parent = rig
    return ob, rig


def lathe(name, prof, n=16):
    """A smooth closed lathe about +Z (Blender), from a (radius, height) profile."""
    bm = bmesh.new()
    rings = []
    for r, h in prof:
        if r <= 1e-6:
            rings.append([bm.verts.new((0, 0, h))])
        else:
            rings.append([bm.verts.new((r * math.cos(2 * math.pi * j / n), r * math.sin(2 * math.pi * j / n), h))
                          for j in range(n)])
    for a, b in zip(rings, rings[1:]):
        if len(a) == 1:
            for j in range(n):
                bm.faces.new((a[0], b[j], b[(j + 1) % n]))
        elif len(b) == 1:
            for j in range(n):
                bm.faces.new((a[j], b[0], a[(j + 1) % n]))
        else:
            for j in range(n):
                k = (j + 1) % n
                bm.faces.new((a[j], a[k], b[k], b[j]))
    bm.normal_update()
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    for p in me.polygons:
        p.use_smooth = True
    ob = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(ob)
    return ob


def drop():
    # a round drop with a short tail up +Z (Roblox +Y): it flies tail last
    prof = [(0.0, -0.5)]
    for k in range(1, 7):
        a = math.pi * k / 8
        prof.append((0.5 * math.sin(a), -0.5 * math.cos(a)))
    prof += [(0.3, 0.42), (0.16, 0.62), (0.0, 0.8)]
    return lathe("wdrop", prof, n=12)


def splash_frames():
    """Import the fluid solver's frames (art/vfx/water_sim.py) as wsplash_NN meshes, centred on the impact point."""
    files = sorted(glob.glob(os.path.join(SPLASH, "*.obj")))
    out = []
    for i, path in enumerate(files):
        before = set(bpy.data.objects)
        bpy.ops.wm.obj_import(filepath=path, forward_axis="Y", up_axis="Z")
        new = [o for o in bpy.data.objects if o not in before]
        if not new:
            continue
        ob = new[0]
        ob.name = ob.data.name = f"wsplash_{i:02d}"
        for p in ob.data.polygons:
            p.use_smooth = True
        out.append(ob)
    return out


def size_of(ob):
    me = ob.data
    lo = Vector([min(v.co[i] for v in me.vertices) for i in range(3)])
    hi = Vector([max(v.co[i] for v in me.vertices) for i in range(3)])
    s = hi - lo
    return {"tris": sum(len(p.vertices) - 2 for p in me.polygons), "size": [round(s.x, 3), round(s.z, 3), round(s.y, 3)],
            "min": [round(-hi.x, 3), round(lo.z, 3), round(lo.y, 3)]}


def main():
    os.makedirs(OUT, exist_ok=True)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    only = os.environ.get("WATER_ONLY", "")
    meta = {}
    tube_ob, rig = tube()
    meta["wtube"] = size_of(tube_ob) | {"bones": RINGS, "length": TUBE_LEN, "radius": RADIUS}
    if only != "tube":
        meta["wdrop"] = size_of(drop())
        for ob in splash_frames():
            meta[ob.name] = size_of(ob)
    total = sum(m["tris"] for m in meta.values())
    for ob in bpy.data.objects:
        ob.select_set(True)
    path = os.path.join(OUT, "water_kit.fbx")
    bpy.ops.export_scene.fbx(filepath=path, use_selection=True, object_types={"MESH", "ARMATURE"},
                             mesh_smooth_type="OFF", apply_unit_scale=True, apply_scale_options="FBX_SCALE_NONE",
                             axis_forward="-Z", axis_up="Y", add_leaf_bones=False, bake_anim=False,
                             use_mesh_modifiers=False, primary_bone_axis="Y", secondary_bone_axis="X",
                             armature_nodetype="NULL", use_armature_deform_only=False)
    json.dump({"pieces": meta, "tris": total}, open(os.path.join(OUT, "water_kit.json"), "w"), indent=1)
    print(f"water kit: {len(meta)} meshes, {total} triangles -> {path}")
    if total > 20000:
        print("FAIL: the water kit is over its 20,000-triangle budget")
        sys.exit(1)


main()
