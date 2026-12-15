# Skill copy: Renders a Meshy animal's face in every expression, to check eyes and lids.
# From Roll Up Animals (its animal pipeline began in Unbox An Animal, which took it from Steal a Ride).
# Run: tools/one_blender.sh -P art/animals/render_face_sheet.py -- <id>
# Comments below cite the reference game's own BIBLE.md, CLAUDE.md, docs and build steps; the rules they stand
# for are in this skill's manual/14-models-block.md, 15-models-meshy.md and 16-studs-color-texture.md.
"""Close-ups of a Meshy animal's face, to check its eyes and lids by: every face in meshy_clips.FACES, and two views.
  tools/one_blender.sh -P art/animals/render_face_sheet.py -- <id> [face numbers ...]
Writes art/animals/<id>/out/faces.png. env SIZE (tile, 300), COLS (4), VIEW ("az,el" in degrees, else straight at the face)."""
import bpy, os, sys, math, json, tempfile
import numpy as np
from mathutils import Vector
HERE = os.path.dirname(os.path.abspath(__file__))
args = sys.argv[sys.argv.index("--") + 1:]
PET = args[0]
T = int(os.environ.get("SIZE", "300"))
bpy.ops.wm.open_mainfile(filepath=os.path.join(HERE, PET, "out", PET + ".blend"))
sc = bpy.context.scene
sc.render.engine = "BLENDER_EEVEE"
sc.eevee.taa_render_samples = 16
sc.view_settings.view_transform = "Standard"
w = bpy.data.worlds.new("W"); sc.world = w; w.use_nodes = True
w.node_tree.nodes["Background"].inputs[0].default_value = (0.62, 0.78, 0.95, 1)
w.node_tree.nodes["Background"].inputs[1].default_value = 0.85
sun = bpy.data.objects.new("Sun", bpy.data.lights.new("Sun", "SUN")); sc.collection.objects.link(sun)
sun.data.energy = 3.0; sun.rotation_euler = (math.radians(46), 0, math.radians(24))
cam = bpy.data.objects.new("Cam", bpy.data.cameras.new("Cam")); sc.collection.objects.link(cam); sc.camera = cam
cam.data.type = "ORTHO"; cam.data.clip_end = 500
arm = next(o for o in bpy.data.objects if o.type == "ARMATURE")
mesh = next(o for o in bpy.data.objects if o.type == "MESH")
eyes = json.loads(arm["eyes"]) if "eyes" in arm else []
W = arm.scale.x
c = sum((Vector(e["c"]) for e in eyes), Vector()) / len(eyes) * W
way = sum((Vector(e["n"]) for e in eyes), Vector()); way.z = 0; way.normalize()
az0 = math.degrees(math.atan2(way.x, -way.y))
gap = max((Vector(a["c"]) - Vector(b["c"])).length for a in eyes for b in eyes) if len(eyes) > 1 else eyes[0]["a"] * 4
span = (gap + 5.2 * max(e["a"] for e in eyes)) * W * float(os.environ.get("WIDE", "1.0"))
for t in arm.animation_data.nla_tracks:
    t.mute = True
act = bpy.data.actions["FaceTest"]
arm.animation_data.action = act
if hasattr(arm.animation_data, "action_slot") and arm.animation_data.action_slot is None:
    arm.animation_data.action_slot = act.slots[0]
n = int(act.frame_range[1]) + 1
pick = [int(a) for a in args[1:]] or list(range(n))
tmp, tiles = tempfile.mkdtemp(), []
def shot(f, az, el, k=1.0):
    sc.frame_set(f)
    a, e = math.radians(az), math.radians(el)
    d = Vector((math.sin(a) * math.cos(e), -math.cos(a) * math.cos(e), math.sin(e)))
    cam.location = c + d * 60
    cam.rotation_euler = (-d).to_track_quat("-Z", "Y").to_euler()
    cam.data.ortho_scale = span * k
    sc.render.resolution_x = sc.render.resolution_y = T
    sc.render.filepath = os.path.join(tmp, "t%02d.png" % len(tiles))
    bpy.ops.render.render(write_still=True)
    tiles.append(sc.render.filepath)
v = os.environ.get("VIEW")
for f in pick:
    if v:
        shot(f, float(v.split(",")[0]), float(v.split(",")[1]))
    else:
        shot(f, az0 + 14, 8)
if not args[1:] and not v:
    shot(0, az0 + 55, 10); shot(2, az0 + 55, 10); shot(0, az0 - 50, 10); shot(0, az0, 35)
cols = int(os.environ.get("COLS", "4"))
rows = (len(tiles) + cols - 1) // cols
sheet = np.ones((rows * T, cols * T, 4), dtype=np.float32)
for i, p in enumerate(tiles):
    im = bpy.data.images.load(p)
    px = np.array(im.pixels[:], dtype=np.float32).reshape(T, T, 4)
    r, cc = i // cols, i % cols
    y0 = (rows - 1 - r) * T
    sheet[y0:y0 + T, cc * T:(cc + 1) * T] = px
out = bpy.data.images.new("sheet", cols * T, rows * T)
out.pixels = sheet.ravel()
out.filepath_raw = os.path.join(HERE, PET, "out", os.environ.get("SHEET", "faces.png"))
out.file_format = "PNG"
out.save()
print("FACESHEET", out.filepath_raw, len(tiles))
