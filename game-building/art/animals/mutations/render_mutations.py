# Skill copy: Stills of an animal and its looks from one place at one size (never a video).
# From Roll Up Animals (its animal pipeline began in Unbox An Animal, which took it from Steal a Ride).
# Run: tools/one_blender.sh -P art/animals/mutations/render_mutations.py -- <id> [Mu ...]
# Comments below cite the reference game's own BIBLE.md, CLAUDE.md, docs and build steps; the rules they stand
# for are in this skill's manual/14-models-block.md, 15-models-meshy.md and 16-studs-color-texture.md.
"""Stills of an animal and its mutation versions, one process, one render at a time, never a video.

  tools/one_blender.sh -P art/animals/mutations/render_mutations.py -- <id> [Mu ...] [--view 3q] [--frames]
  tools/one_blender.sh -P art/animals/mutations/render_mutations.py -- <id> Normal Golden ... (Normal: the plain animal)

Every picture of an animal is taken from the same place at the same size, so a look can be held against the plain animal.
Backs are not drawn (Roblox draws only the front of a triangle): a hole here is a hole in the game.
Writes art/animals/<id>/mutations/render_<Mu>_<view>.png (and _f<k> with --frames); sheet.py puts them on one picture.
env RW: the size of a picture (520)."""
import json
import math
import os
import sys

import bpy
from mathutils import Vector

HERE = os.path.dirname(os.path.abspath(__file__))
PETS = os.path.dirname(HERE)
argv = sys.argv[sys.argv.index("--") + 1:]
PET = argv[0]
VIEWS = (argv[argv.index("--view") + 1] if "--view" in argv else "3q").split(",")
view = VIEWS[0]
frames = "--frames" in argv
MUS = [a for a in argv[1:] if not a.startswith("--") and a.split(",") != VIEWS] or ["Normal", "Golden", "Frozen", "Lava", "Storm", "Rainbow", "Galaxy"]
RW = int(os.environ.get("RW", 520))
DIRS = {"front": (0, -1, 0.10), "side": (1, 0, 0.1), "back": (0, 1, 0.12), "3q": (0.72, -1, 0.36), "3ql": (-0.72, -1, 0.36),
        "3qb": (0.8, 1, 0.42), "top": (0.001, -0.30, 1), "low": (0.5, -1, -0.18)}
BOX, PTS = None, []                          # the plain animal's own box and corners: every picture is framed by them


def box(mesh):
    dg = bpy.context.evaluated_depsgraph_get()
    ev = mesh.evaluated_get(dg)
    vs = [ev.matrix_world @ v.co for v in ev.data.vertices]
    return (Vector((min(v.x for v in vs), min(v.y for v in vs), min(v.z for v in vs))),
            Vector((max(v.x for v in vs), max(v.y for v in vs), max(v.z for v in vs))))


def setup():
    sc = bpy.context.scene
    mesh = next(o for o in sc.objects if o.type == "MESH")
    arm = next(o for o in sc.objects if o.type == "ARMATURE")
    arm.data.pose_position = "REST"
    for o in list(sc.objects):
        if o not in (mesh, arm):
            bpy.data.objects.remove(o)
    for m in mesh.data.materials:
        m.use_backface_culling = True
    engines = [e.identifier for e in bpy.types.RenderSettings.bl_rna.properties["engine"].enum_items]
    sc.render.engine = "BLENDER_EEVEE" if "BLENDER_EEVEE" in engines else "BLENDER_EEVEE_NEXT"
    try:
        sc.eevee.taa_render_samples = 32
    except Exception:
        pass
    sc.render.resolution_x, sc.render.resolution_y = RW, RW
    sc.view_settings.view_transform = "Standard"
    w = bpy.data.worlds.new("Sky")
    sc.world = w
    w.use_nodes = True
    nt = w.node_tree
    bg = nt.nodes["Background"]
    tc = nt.nodes.new("ShaderNodeTexCoord")      # a sky with some shape to it, so gold and ice have something to reflect
    sep = nt.nodes.new("ShaderNodeSeparateXYZ")
    rmp = nt.nodes.new("ShaderNodeValToRGB")
    cr = rmp.color_ramp
    cr.elements[0].color = (0.42, 0.40, 0.36, 1)
    cr.elements[1].color = (0.55, 0.75, 1.0, 1)
    e = cr.elements.new(0.5)
    e.color = (0.86, 0.88, 0.86, 1)
    nt.links.new(tc.outputs["Generated"], sep.inputs[0])
    mp = nt.nodes.new("ShaderNodeMapRange")
    mp.inputs[1].default_value, mp.inputs[2].default_value = -1.0, 1.0
    nt.links.new(sep.outputs["Z"], mp.inputs[0])
    nt.links.new(mp.outputs[0], rmp.inputs[0])
    nt.links.new(rmp.outputs[0], bg.inputs[0])
    bg.inputs[1].default_value = 0.72
    for name, rot, energy in (("Key", (50, 14, 35), 2.2), ("Fill", (65, -25, -150), 0.5), ("Rim", (-55, 0, 180), 0.8)):
        L = bpy.data.lights.new(name, "SUN")
        L.energy, L.angle = energy, 0.4
        o = bpy.data.objects.new(name, L)
        sc.collection.objects.link(o)
        o.rotation_euler = [math.radians(a) for a in rot]
    bpy.context.view_layer.update()
    lo, hi = BOX or box(mesh)
    H = hi.z - lo.z
    if view != "low":
        bpy.ops.mesh.primitive_plane_add(size=60 * H, location=(0, 0, -0.0015 * H))
        g = bpy.context.active_object
        gm = bpy.data.materials.new("ground")
        gm.use_nodes = True
        gnt = gm.node_tree
        chk = gnt.nodes.new("ShaderNodeTexChecker")
        chk.inputs["Scale"].default_value = 4.0 / H
        chk.inputs[1].default_value = (0.50, 0.60, 0.42, 1)
        chk.inputs[2].default_value = (0.44, 0.54, 0.37, 1)
        geo = gnt.nodes.new("ShaderNodeNewGeometry")
        gnt.links.new(geo.outputs["Position"], chk.inputs["Vector"])
        gnt.links.new(chk.outputs[0], gnt.nodes["Principled BSDF"].inputs[0])
        gnt.nodes["Principled BSDF"].inputs["Roughness"].default_value = 1.0
        g.data.materials.append(gm)
    cam = bpy.data.objects.new("Cam", bpy.data.cameras.new("Cam"))
    sc.collection.objects.link(cam)
    sc.camera = cam
    cam.data.type = "ORTHO"
    return sc, mesh, cam, lo, hi


def shoot(sc, cam, lo, hi, path):
    d = Vector(DIRS[view]).normalized()
    right = Vector((0, 0, 1)).cross(d).normalized()
    up = d.cross(right)
    xs, ys = [p.dot(right) for p in PTS], [p.dot(up) for p in PTS]
    h = max(ys) - min(ys)
    c = right * ((max(xs) + min(xs)) / 2) + up * ((max(ys) + min(ys)) / 2 + 0.14 * h) + d * ((lo + hi) / 2).dot(d)
    rad = max((max(xs) - min(xs)) * float(os.environ.get("ZX", 1.10)), h * float(os.environ.get("ZY", 1.40)))
    cam.data.ortho_scale = rad
    cam.location = c + d * rad * 6
    cam.rotation_euler = (c - cam.location).to_track_quat("-Z", "Y").to_euler()
    cam.data.clip_start, cam.data.clip_end = rad * 0.1, rad * 40
    sc.render.filepath = path
    bpy.ops.render.render(write_still=True)
    print("RENDERED", path, flush=True)


out = os.path.join(PETS, PET, "mutations")
os.makedirs(out, exist_ok=True)
bpy.ops.wm.open_mainfile(filepath=os.path.join(PETS, PET, "out", PET + ".blend"))
next(o for o in bpy.data.objects if o.type == "ARMATURE").data.pose_position = "REST"
bpy.context.view_layer.update()
m0 = next(o for o in bpy.data.objects if o.type == "MESH")
BOX = box(m0)
PTS = [m0.matrix_world @ v.co for v in m0.data.vertices]
for mu in MUS:
    blend = os.path.join(PETS, PET, "out", PET + ".blend") if mu == "Normal" else os.path.join(out, mu, "%s_%s.blend" % (PET, mu.lower()))
    if not os.path.exists(blend):
        print("missing", blend)
        continue
    bpy.ops.wm.open_mainfile(filepath=blend)
    sc, mesh, cam, lo, hi = setup()
    for im in bpy.data.images:               # TintMask color maps keep their color under alpha 0 (as Roblox reads them)
        if im.filepath.endswith("color.png"):
            im.alpha_mode = "CHANNEL_PACKED"
    glow = os.path.join(PETS, PET, "out", PET + "_glow.png")
    if mu == "Normal" and os.path.exists(glow):          # what glows on it, as the looks' own files show theirs
        nt = mesh.data.materials[0].node_tree
        bsdf = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
        base = next(l.from_socket for l in nt.links if l.to_node == bsdf and l.to_socket.name == "Base Color")
        g, mx = nt.nodes.new("ShaderNodeTexImage"), nt.nodes.new("ShaderNodeMix")
        g.image = bpy.data.images.load(glow)
        g.image.colorspace_settings.name = "Non-Color"
        mx.data_type, mx.blend_type = "RGBA", "MULTIPLY"
        mx.inputs["Factor"].default_value = 1.0
        nt.links.new(base, mx.inputs["A"])
        nt.links.new(g.outputs["Color"], mx.inputs["B"])
        nt.links.new(mx.outputs["Result"], bsdf.inputs["Emission Color"])
        bsdf.inputs["Emission Strength"].default_value = 0.9
    for view in VIEWS:
        shoot(sc, cam, lo, hi, os.path.join(out, "render_%s_%s.png" % (mu, view)))
    info = os.path.join(out, mu, "info.json")
    if frames and mu != "Normal" and json.load(open(info)).get("frames"):
        tex = next(n for n in mesh.data.materials[0].node_tree.nodes if n.type == "TEX_IMAGE" and n.image and "frames" in n.image.filepath)
        for k in (3, 5, 7):
            tex.image = bpy.data.images.load(os.path.join(out, mu, "frames", "f%d.png" % k))
            shoot(sc, cam, lo, hi, os.path.join(out, "render_%s_%s_f%d.png" % (mu, view, k)))
