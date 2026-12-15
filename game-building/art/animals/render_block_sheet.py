# Skill copy: Renders the check picture: four views at rest, then any clip frames asked for.
# From Roll Up Animals (its animal pipeline began in Unbox An Animal, which took it from Steal a Ride).
# Run: tools/one_blender.sh -P art/animals/render_block_sheet.py -- <id> [Clip:frame ...]
# Comments below cite the reference game's own BIBLE.md, CLAUDE.md, docs and build steps; the rules they stand
# for are in this skill's manual/14-models-block.md, 15-models-meshy.md and 16-studs-color-texture.md.
"""One small picture of a block pet to check it by: four views at rest, then any clip frames asked for.
  tools/one_blender.sh -P art/animals/render_block_sheet.py -- <id> [Clip:frame ...]
Writes art/animals/<id>/out/sheet.png (stills only, never a video). env BLEND / SHEET: another .blend of that animal
(a parts-in-colors build) and the picture's name; ZOOM: closer in (a long animal is small in its own frame)."""
import bpy, os, sys, math, tempfile
import numpy as np
from mathutils import Vector
HERE = os.path.dirname(os.path.abspath(__file__))
args = sys.argv[sys.argv.index("--") + 1:]
PET = args[0]
TW, TH = 300, 300
bpy.ops.wm.open_mainfile(filepath=os.environ.get("BLEND") or os.path.join(HERE, PET, "out", PET + ".blend"))
sc = bpy.context.scene
sc.render.engine = "BLENDER_EEVEE"
try:
    sc.eevee.taa_render_samples = 12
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
# a floor so a pose that floats or sinks shows
bpy.ops.mesh.primitive_plane_add(size=60, location=(0, 0, -0.002))
floor = bpy.context.object
fm = bpy.data.materials.new("Floor"); fm.use_nodes = True
fm.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (0.82, 0.66, 0.36, 1)
fm.node_tree.nodes["Principled BSDF"].inputs["Roughness"].default_value = 1.0
floor.data.materials.append(fm)
vs = [mesh.matrix_world @ v.co for v in mesh.data.vertices]
lo = Vector((min(v.x for v in vs), min(v.y for v in vs), min(v.z for v in vs)))
hi = Vector((max(v.x for v in vs), max(v.y for v in vs), max(v.z for v in vs)))
size = max(hi.z - lo.z, hi.x - lo.x, hi.y - lo.y)
tmp = tempfile.mkdtemp()
tiles = []
def shot(az, el, track=None, frame=None, pad=1.25):
    for t in arm.animation_data.nla_tracks:
        t.is_solo = False
        t.mute = (t.name != track)
    arm.data.pose_position = "POSE" if track else "REST"
    sc.frame_set(frame if frame is not None else 0)
    a, e = math.radians(az), math.radians(el)
    t = Vector(((lo.x + hi.x) / 2, (lo.y + hi.y) / 2, (hi.z) * 0.5))
    cam.location = t + Vector((math.sin(a) * math.cos(e), -math.cos(a) * math.cos(e), math.sin(e))) * 40
    cam.rotation_euler = (t - cam.location).to_track_quat("-Z", "Y").to_euler()
    cam.data.ortho_scale = size * pad / float(os.environ.get("ZOOM", "1"))
    sc.render.resolution_x, sc.render.resolution_y = TW, TH
    sc.render.filepath = os.path.join(tmp, "t%02d.png" % len(tiles))
    bpy.ops.render.render(write_still=True)
    tiles.append(sc.render.filepath)
shot(30, 14); shot(0, 4); shot(90, 4); shot(150, 14)
for a in args[1:]:
    clip, fr = a.rsplit(":", 1)
    shot(40, 12, track=clip, frame=int(fr), pad=1.7)
cols = 4
rows = (len(tiles) + cols - 1) // cols
sheet = np.zeros((rows * TH, cols * TW, 4), dtype=np.float32)
sheet[..., 3] = 1.0
for i, p in enumerate(tiles):
    im = bpy.data.images.load(p)
    px = np.array(im.pixels[:], dtype=np.float32).reshape(TH, TW, 4)
    r, c = i // cols, i % cols
    y0 = (rows - 1 - r) * TH
    sheet[y0:y0 + TH, c * TW:(c + 1) * TW] = px
out = bpy.data.images.new("sheet", cols * TW, rows * TH)
out.pixels = sheet.ravel()
out.filepath_raw = os.path.join(HERE, PET, "out", os.environ.get("SHEET", "sheet.png"))
out.file_format = "PNG"
out.save()
print("SHEET", out.filepath_raw, len(tiles), "tiles")
