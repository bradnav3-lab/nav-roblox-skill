"""Contact sheets for the Pact form hero models: the built .blend (build_forms.py) posed the way the game moves it (the
serpent in an S-curve with its jaw open, the phoenix mid-beat with its tail fanned), textured with its colour map,
glow bits as emissive balls, rendered small in EEVEE from the front three-quarter, the side, behind and above like
the game camera, and a face close-up, 2 x 2 in art/npc/forms/review/<name>.png.

  tools/one_blender.sh -P art/npc/forms/form_sheet.py -- form_river_serpent [form_phoenix]
"""
import json
import math
import os
import sys

import bpy
import numpy as np
from mathutils import Matrix, Vector

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "out")
REVIEW = os.path.join(HERE, "review")
RES = 512


def blender(p):
    """Roblox (x, y, z) -> Blender (-x, z, y)."""
    return Vector((-p[0], p[2], p[1]))


def frame(pos, y_axis, z_axis):
    y = y_axis.normalized()
    z = (z_axis - y * z_axis.dot(y)).normalized()
    x = y.cross(z)
    m = Matrix.Identity(4)
    for r in range(3):
        m[r][0], m[r][1], m[r][2], m[r][3] = x[r], y[r], z[r], pos[r]
    return m


def rest(meta):
    return {b: blender(p) for b, p in meta["bones"].items()}


def pose_serpent(rig, meta, coil=0.55):
    R = rest(meta)
    n = 400
    ds = 36.0 / n
    pts = [Vector((0, 0, 0))]
    for k in range(n):
        s = k * ds
        th = coil * math.sin(0.20 * s) + 0.15 * math.sin(0.5 * s)
        ph = 0.20 * math.sin(0.16 * s + 0.6)
        d = Vector((math.sin(th) * math.cos(ph), math.cos(th) * math.cos(ph), math.sin(ph)))
        pts.append(pts[-1] + d * ds)

    def at(s):
        f = max(0.0, min(s / ds, n - 1e-6))
        i = int(f)
        return pts[i].lerp(pts[i + 1], f - i), (pts[i + 1] - pts[i]).normalized()

    G = {}
    up = Vector((0, 0, 1))
    for b, p in R.items():
        if b.startswith("sp"):
            pos, t = at(p.y)
            G[b] = frame(pos, t, up)
    sp1 = G["sp01"]
    G["head"] = sp1 @ Matrix.Translation(R["head"] - R["sp01"]) @ Matrix.Rotation(-0.18, 4, "X")
    G["jaw"] = G["head"] @ Matrix.Translation(R["jaw"] - R["head"]) @ Matrix.Rotation(0.42, 4, "X")
    for b in R:
        if b.startswith("wk"):
            G[b] = G["head"] @ Matrix.Translation(R[b] - R["head"])
        if b.startswith("leg"):
            tag = b[:5]
            hip = R[tag + "_1"]
            k = min((x for x in R if x.startswith("sp")), key=lambda x: abs(R[x].y - hip.y))
            G[b] = G[k] @ Matrix.Translation(R[b] - R[k])
    apply_pose(rig, R, G)
    glows = []
    for nm, bone, col, r in (("eyeL", "head", (0.4, 1.0, 1.0), 0.26), ("eyeR", "head", (0.4, 1.0, 1.0), 0.26),
                             ("pearl", "jaw", (0.8, 1.0, 1.0), 0.45), ("whiskerL", "wkL3", (0.5, 1.0, 1.0), 0.14),
                             ("whiskerR", "wkR3", (0.5, 1.0, 1.0), 0.14)):
        a = blender(meta["anchors"][nm])
        glows.append((G[bone] @ (a - R[bone]), col, r))
    return glows, G


def apply_pose(rig, R, G):
    for pb in rig.pose.bones:
        if pb.name in G:
            # every bone rests at its head with the world's axes, so its armature-space matrix is the posed frame
            pb.matrix = G[pb.name]
    bpy.context.view_layer.update()


def material(ob, png):
    mat = bpy.data.materials.new("skin")
    mat.use_nodes = True
    nt = mat.node_tree
    bsdf = nt.nodes.get("Principled BSDF")
    tex = nt.nodes.new("ShaderNodeTexImage")
    tex.image = bpy.data.images.load(png)
    nt.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
    bsdf.inputs["Roughness"].default_value = 0.42
    ob.data.materials.clear()
    ob.data.materials.append(mat)


def glow_ball(pos, col, r):
    bpy.ops.mesh.primitive_uv_sphere_add(radius=r, location=pos, segments=16, ring_count=8)
    o = bpy.context.active_object
    m = bpy.data.materials.new("glow")
    m.use_nodes = True
    nt = m.node_tree
    nt.nodes.clear()
    em = nt.nodes.new("ShaderNodeEmission")
    em.inputs["Color"].default_value = (*col, 1)
    em.inputs["Strength"].default_value = 6.0
    outn = nt.nodes.new("ShaderNodeOutputMaterial")
    nt.links.new(em.outputs[0], outn.inputs[0])
    o.data.materials.append(m)
    return o


def scene(lo, hi):
    sc = bpy.context.scene
    sc.render.engine = "BLENDER_EEVEE"
    try:
        sc.eevee.taa_render_samples = 16
    except Exception:
        pass
    sc.render.resolution_x = RES
    sc.render.resolution_y = RES
    sc.view_settings.view_transform = "Standard"
    w = bpy.data.worlds.new("w")
    w.use_nodes = True
    bg = w.node_tree.nodes.get("Background")
    bg.inputs[0].default_value = (0.42, 0.58, 0.78, 1)
    bg.inputs[1].default_value = 0.9
    sc.world = w
    sun = bpy.data.lights.new("sun", "SUN")
    sun.energy = 3.2
    so = bpy.data.objects.new("sun", sun)
    sc.collection.objects.link(so)
    so.rotation_euler = (math.radians(40), math.radians(-25), math.radians(35))
    fill = bpy.data.lights.new("fill", "SUN")
    fill.energy = 0.8
    fo = bpy.data.objects.new("fill", fill)
    sc.collection.objects.link(fo)
    fo.rotation_euler = (math.radians(120), math.radians(30), math.radians(-140))
    size = max(hi - lo)
    bpy.ops.mesh.primitive_plane_add(size=size * 8, location=((lo.x + hi.x) / 2, (lo.y + hi.y) / 2, lo.z - 5))
    fl = bpy.context.active_object
    m = bpy.data.materials.new("floor")
    m.use_nodes = True
    m.node_tree.nodes.get("Principled BSDF").inputs["Base Color"].default_value = (0.55, 0.48, 0.36, 1)
    fl.data.materials.append(m)


def shoot(path, target, eye, lens=40):
    cd = bpy.data.cameras.new("cam")
    cd.lens = lens
    cam = bpy.data.objects.new("cam", cd)
    bpy.context.scene.collection.objects.link(cam)
    cam.location = eye
    d = (target - eye).normalized()
    cam.rotation_euler = d.to_track_quat("-Z", "Y").to_euler()
    bpy.context.scene.camera = cam
    bpy.context.scene.render.filepath = path
    bpy.ops.render.render(write_still=True)
    bpy.data.objects.remove(cam)


def bbox(ob):
    dg = bpy.context.evaluated_depsgraph_get()
    me = ob.evaluated_get(dg).to_mesh()
    co = np.zeros(len(me.vertices) * 3, np.float32)
    me.vertices.foreach_get("co", co)
    co = co.reshape(-1, 3)
    mw = np.array(ob.matrix_world)
    co = co @ mw[:3, :3].T + mw[:3, 3]
    ob.evaluated_get(dg).to_mesh_clear()
    return Vector(co.min(axis=0)), Vector(co.max(axis=0))


def sheet(name):
    bpy.ops.wm.open_mainfile(filepath=os.path.join(OUT, name + ".blend"))
    meta = json.load(open(os.path.join(OUT, name + ".json")))
    ob = bpy.data.objects[name]
    rig = bpy.data.objects[name + "_rig"]
    material(ob, os.path.join(OUT, meta["texture"]))
    for extra in meta.get("glowMeshes", []):
        go = bpy.data.objects.get(extra)
        if go:
            m = bpy.data.materials.new("edge")
            m.use_nodes = True
            nt = m.node_tree
            nt.nodes.clear()
            em = nt.nodes.new("ShaderNodeEmission")
            em.inputs["Color"].default_value = (1.0, 0.62, 0.18, 1)
            em.inputs["Strength"].default_value = 5.0
            o2 = nt.nodes.new("ShaderNodeOutputMaterial")
            nt.links.new(em.outputs[0], o2.inputs[0])
            go.data.materials.clear()
            go.data.materials.append(m)
    if name == "form_river_serpent":
        glows, G = pose_serpent(rig, meta)
        head = G["head"].to_translation()
        fwd = -(G["head"].to_3x3() @ Vector((0, 1, 0)))
    else:
        import form_pose_phoenix as pp  # noqa: E402
        glows, G = pp.pose(rig, meta, rest(meta), frame, apply_pose, blender)
        head = G["body"].to_translation()
        fwd = -(G["body"].to_3x3() @ Vector((0, 1, 0)))
    for pos, col, r in glows:
        glow_ball(pos, col, r)
    lo, hi = bbox(ob)
    scene(lo, hi)
    c = (lo + hi) / 2
    rad = (hi - lo).length / 2
    os.makedirs(REVIEW, exist_ok=True)
    tmp = os.path.join(REVIEW, "_tmp")
    os.makedirs(tmp, exist_ok=True)
    shots = []
    fov = 2 * math.atan(18 / 40)
    dist = rad / math.tan(fov / 2) * 1.02
    views = [
        (c, c + Vector((0.75, -1.0, 0.5)).normalized() * dist),
        (c, c + Vector((1.0, 0.08, 0.18)).normalized() * dist),
        # the game camera: behind the head, above, looking where it's going
        (head + fwd * 6 + Vector((0, 0, 1.5)), head - fwd * 24 + Vector((0, 0, 8.5))),
        (head + fwd * 2.5 + Vector((0, 0, 0.4)), head + fwd * 2.5 + Vector((0.8, 0, 0)).normalized() * 0
         + (fwd * 1.0 + Vector((0.75, 0, 0)) + Vector((0, 0, 0.35))).normalized() * 9.0),
    ]
    for k, (tgt, eye) in enumerate(views):
        p = os.path.join(tmp, f"{name}_{k}.png")
        shoot(p, tgt, eye)
        shots.append(p)
    imgs = []
    for p in shots:
        im = bpy.data.images.load(p)
        a = np.array(im.pixels[:], dtype=np.float32).reshape(im.size[1], im.size[0], 4)
        imgs.append(a)
        bpy.data.images.remove(im)
    gap_v = np.ones((RES, 6, 4), np.float32) * np.array([0.1, 0.1, 0.12, 1.0], np.float32)
    top = np.concatenate([imgs[2], gap_v, imgs[3]], axis=1)  # image rows run bottom-up
    bot = np.concatenate([imgs[0], gap_v, imgs[1]], axis=1)
    gap_h = np.ones((6, top.shape[1], 4), np.float32) * np.array([0.1, 0.1, 0.12, 1.0], np.float32)
    full = np.concatenate([top, gap_h, bot], axis=0)
    out = bpy.data.images.new(name + "_sheet", full.shape[1], full.shape[0])
    out.pixels = full.ravel()
    out.filepath_raw = os.path.join(REVIEW, name + ".png")
    out.file_format = "PNG"
    out.save()
    for p in shots:
        os.remove(p)
    try:
        os.rmdir(tmp)
    except OSError:
        pass
    print(f"sheet {name}: {meta['tris']} triangles -> art/npc/forms/review/{name}.png")


def main():
    sys.path.insert(0, HERE)
    names = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    for n in names:
        sheet(n)


main()
