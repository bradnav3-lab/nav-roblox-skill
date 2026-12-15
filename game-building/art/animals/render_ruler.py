# Skill copy: Front, side and top of a Meshy animal with rulers, to place pet.json points by.
# From Roll Up Animals (its animal pipeline began in Unbox An Animal, which took it from Steal a Ride).
# Run: tools/one_blender.sh -P art/animals/render_ruler.py -- <id>
# Comments below cite the reference game's own BIBLE.md, CLAUDE.md, docs and build steps; the rules they stand
# for are in this skill's manual/14-models-block.md, 15-models-meshy.md and 16-studs-color-texture.md.
"""Front, side and top of a Meshy animal with rulers (units of an animal 100 tall, lines every 10), to place pet.json's
points and boxes by.  tools/one_blender.sh -P art/animals/render_ruler.py -- <id> ...   writes art/animals/<id>/out/ruler.png"""
import bpy, os, sys, math, tempfile
import numpy as np
from mathutils import Vector
HERE = os.path.dirname(os.path.abspath(__file__))
for PET in sys.argv[sys.argv.index("--") + 1:]:
    src = os.path.join(HERE, PET, "out", PET + ".blend")
    bpy.ops.wm.open_mainfile(filepath=src)
    sc = bpy.context.scene
    arm = next(o for o in bpy.data.objects if o.type == "ARMATURE")
    mesh = next(o for o in bpy.data.objects if o.type == "MESH")
    arm.data.pose_position = "REST"
    arm.scale = (1, 1, 1)
    bpy.context.view_layer.update()
    P = np.array([v.co[:] for v in mesh.data.vertices])
    lo, hi = P.min(0), P.max(0)
    sc.render.engine = "BLENDER_EEVEE"; sc.eevee.taa_render_samples = 6
    sc.view_settings.view_transform = "Standard"
    w = bpy.data.worlds.new("W"); sc.world = w; w.use_nodes = True
    w.node_tree.nodes["Background"].inputs[0].default_value = (0.85, 0.9, 1, 1); w.node_tree.nodes["Background"].inputs[1].default_value = 1.0
    sun = bpy.data.objects.new("Sun", bpy.data.lights.new("Sun", "SUN")); sc.collection.objects.link(sun)
    sun.data.energy = 2.2; sun.rotation_euler = (math.radians(45), 0, math.radians(25))
    cam = bpy.data.objects.new("Cam", bpy.data.cameras.new("Cam")); sc.collection.objects.link(cam); sc.camera = cam
    cam.data.type = "ORTHO"; cam.data.clip_end = 2000
    N = 620
    span = float(max(hi - lo) * 1.08)
    c = Vector((lo + hi) / 2)
    sc.render.resolution_x = sc.render.resolution_y = N
    cam.data.ortho_scale = span
    sheet = np.ones((N, 3 * N, 4), dtype=np.float32)
    for k, d in enumerate((Vector((0, -1, 0)), Vector((1, 0, 0)), Vector((0, 0, 1)))):
        cam.location = c + d * 500
        cam.rotation_euler = (math.radians(90), 0, 0) if k == 0 else ((math.radians(90), 0, math.radians(90)) if k == 1 else (0, 0, 0))
        sc.render.filepath = os.path.join(tempfile.gettempdir(), "ruler_%s.png" % PET)
        bpy.ops.render.render(write_still=True)
        im = bpy.data.images.load(sc.render.filepath, check_existing=False)
        px = np.array(im.pixels[:], dtype=np.float32).reshape(N, N, 4)
        u_mid, v_mid = ((c.x, c.z), (c.y, c.z), (c.x, c.y))[k]
        for t in range(-200, 201, 10):
            a = int((t - u_mid) / span * N + N / 2); b = int((t - v_mid) / span * N + N / 2)
            col = (1, 0, 0, 1) if t == 0 else ((0.1, 0.1, 0.6, 1) if t % 50 == 0 else (0.45, 0.45, 0.6, 1))
            if 0 <= a < N: px[:, a] = px[:, a] * 0.55 + np.array(col) * 0.45
            if 0 <= b < N: px[b, :] = px[b, :] * 0.55 + np.array(col) * 0.45
        sheet[:, k * N:(k + 1) * N] = px
    out = bpy.data.images.new("sheet", 3 * N, N)
    out.pixels = sheet.ravel()
    out.filepath_raw = os.path.join(HERE, PET, "out", "ruler.png"); out.file_format = "PNG"; out.save()
    print("RULER", PET, "x %.0f..%.0f y %.0f..%.0f z %.0f..%.0f" % (lo[0], hi[0], lo[1], hi[1], lo[2], hi[2]))
