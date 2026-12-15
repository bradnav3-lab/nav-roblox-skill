"""Every boss and minion lying knocked out, on one picture, to check that each lies ON the ground (the user,
2026-12-04: "a lot of them either float look weird lying on the floor"):
  tools/one_blender.sh -P art/pets/render_ko_sheet.py [-- id ...]
One row an animal: its last Defeated frame from the front and from the side at ground level, then from above from
two sides; a boss's Dizzy at two moments of its loop beside them (only a foot, the jaw or a wing may have moved). Writes art/pets/ko_sheet.png (stills only). The numbers are art/pets/check_clips.py's ("lies ... off the ground")."""
import bpy, os, sys, math, tempfile
import numpy as np
from mathutils import Vector
HERE = os.path.dirname(os.path.abspath(__file__))
args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
DIR = os.environ.get("BLEND_DIR")              # quick looks built somewhere else (art/pets/ko_preview.sh): <DIR>/<id>/<id>.blend
def blend(d):
    return os.path.join(DIR, d, d + ".blend") if DIR else os.path.join(HERE, d, "out", d + ".blend")
pets = args or sorted(d for d in os.listdir(HERE) if d.endswith(("_boss", "_minion")) and os.path.exists(blend(d)))
TW = TH = int(os.environ.get("TILE", "300"))
tmp = tempfile.mkdtemp()
rows = []
for pet in pets:
    bpy.ops.wm.open_mainfile(filepath=blend(pet))
    sc = bpy.context.scene
    sc.render.engine = "BLENDER_EEVEE"
    try:
        sc.eevee.taa_render_samples = 8
    except Exception:
        pass
    sc.view_settings.view_transform = "Standard"
    w = bpy.data.worlds.new("W"); sc.world = w; w.use_nodes = True
    w.node_tree.nodes["Background"].inputs[0].default_value = (0.36, 0.62, 0.9, 1)
    w.node_tree.nodes["Background"].inputs[1].default_value = 0.9
    sun = bpy.data.objects.new("Sun", bpy.data.lights.new("Sun", "SUN")); sc.collection.objects.link(sun)
    sun.data.energy = 3.2; sun.rotation_euler = (math.radians(50), 0, math.radians(-35))
    cam = bpy.data.objects.new("Cam", bpy.data.cameras.new("Cam")); sc.collection.objects.link(cam); sc.camera = cam
    cam.data.type = "ORTHO"
    arm = next(o for o in bpy.data.objects if o.type == "ARMATURE")
    mesh = next(o for o in bpy.data.objects if o.type == "MESH")
    bpy.ops.mesh.primitive_plane_add(size=200, location=(0, 0, -0.002))
    floor = bpy.context.object
    fm = bpy.data.materials.new("Floor"); fm.use_nodes = True
    fm.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (0.42, 0.74, 0.36, 1)
    fm.node_tree.nodes["Principled BSDF"].inputs["Roughness"].default_value = 1.0
    floor.data.materials.append(fm)
    arm.data.pose_position = "POSE"
    tracks = {t.name: t for t in arm.animation_data.nla_tracks}

    def pose(track, f):
        for t in tracks.values():
            t.is_solo = False
            t.mute = (t.name != track)
        sc.frame_set(f)
        bpy.context.view_layer.update()
        ev = mesh.evaluated_get(bpy.context.evaluated_depsgraph_get())
        m = ev.to_mesh()
        vs = np.array([tuple(ev.matrix_world @ v.co) for v in m.vertices])
        ev.to_mesh_clear()
        return vs.min(axis=0), vs.max(axis=0)

    tiles = []

    def shot(track, f, az, el):
        lo, hi = pose(track, f)
        size = max(hi - lo)
        a, e = math.radians(az), math.radians(el)
        t = Vector(((lo[0] + hi[0]) / 2, (lo[1] + hi[1]) / 2, size * 0.36))
        cam.location = t + Vector((math.sin(a) * math.cos(e), -math.cos(a) * math.cos(e), math.sin(e))) * 60
        cam.rotation_euler = (t - cam.location).to_track_quat("-Z", "Y").to_euler()
        cam.data.ortho_scale = size * 1.25
        sc.render.resolution_x, sc.render.resolution_y = TW, TH
        sc.render.filepath = os.path.join(tmp, "%s_%02d.png" % (pet, len(tiles)))
        bpy.ops.render.render(write_still=True)
        tiles.append(sc.render.filepath)

    end = int(tracks["Defeated"].strips[0].action.frame_range[1])
    shot("Defeated", end, 0, 1.5)
    shot("Defeated", end, 90, 1.5)
    shot("Defeated", end, 35, 40)
    shot("Defeated", end, 215, 40)
    if "Dizzy" in tracks:
        n = int(tracks["Dizzy"].strips[0].action.frame_range[1])
        shot("Dizzy", n // 8, 125, 40)
        shot("Dizzy", 5 * n // 8, 125, 40)
    rows.append((pet, list(tiles)))

cols = max(len(t) for _, t in rows)
out = np.ones((TH * len(rows), TW * cols, 4), dtype=np.float32)
for r, (pet, tiles) in enumerate(rows):
    for c, path in enumerate(tiles):
        im = bpy.data.images.load(path)
        px = np.array(im.pixels[:], dtype=np.float32).reshape(TH, TW, 4)
        y0 = TH * (len(rows) - 1 - r)
        out[y0:y0 + TH, c * TW:(c + 1) * TW] = px
        bpy.data.images.remove(im)
img = bpy.data.images.new("ko", TW * cols, TH * len(rows))
img.pixels = out.ravel()
img.filepath_raw = os.environ.get("SHEET") or os.path.join(HERE, "ko_sheet.png")
img.file_format = "PNG"
img.save()
print("SHEET %s rows %s" % (img.filepath_raw, [p for p, _ in rows]))
