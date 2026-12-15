"""Stills of a block pet (few and small, never a video).
  tools/one_blender.sh -P art/pets/render_block_pet.py -- <id> [Clip:frame ...]"""
import bpy, os, sys, math
from mathutils import Vector
HERE = os.path.dirname(os.path.abspath(__file__))
args = sys.argv[sys.argv.index("--") + 1:]
PET = args[0]
bpy.ops.wm.open_mainfile(filepath=os.path.join(HERE, PET, "out", PET + ".blend"))
sc = bpy.context.scene
sc.render.engine = "BLENDER_EEVEE"
sc.view_settings.view_transform = "Standard"
w = bpy.data.worlds.new("W"); sc.world = w; w.use_nodes = True
w.node_tree.nodes["Background"].inputs[0].default_value = (0.36, 0.62, 0.9, 1)
w.node_tree.nodes["Background"].inputs[1].default_value = 0.9
sun = bpy.data.objects.new("Sun", bpy.data.lights.new("Sun", "SUN")); sc.collection.objects.link(sun)
sun.data.energy = 3.2; sun.rotation_euler = (math.radians(50), 0, math.radians(-35))
cam = bpy.data.objects.new("Cam", bpy.data.cameras.new("Cam")); sc.collection.objects.link(cam); sc.camera = cam
cam.data.lens = 60
arm = next(o for o in bpy.data.objects if o.type == "ARMATURE")
mesh = next(o for o in bpy.data.objects if o.type == "MESH")
top = max((mesh.matrix_world @ v.co).z for v in mesh.data.vertices)
def shot(name, az, el, track=None, frame=None, dist=3.6, res=(600, 640)):
    for t in arm.animation_data.nla_tracks:
        t.is_solo = False
        t.mute = (t.name != track)
    arm.data.pose_position = "POSE" if track else "REST"
    if frame is not None:
        sc.frame_set(frame)
    a, e = math.radians(az), math.radians(el)
    t = Vector((0, -0.1 * top, top * 0.5))
    cam.location = t + Vector((math.sin(a) * math.cos(e), -math.cos(a) * math.cos(e), math.sin(e))) * dist * top
    cam.rotation_euler = (t - cam.location).to_track_quat("-Z", "Y").to_euler()
    sc.render.resolution_x, sc.render.resolution_y = res
    sc.render.filepath = os.path.join(HERE, PET, "out", "render_%s.png" % name)
    bpy.ops.render.render(write_still=True)
shot("3q", 30, 14)
shot("front", 0, 6)
shot("back", 150, 14)
for a in args[1:]:
    clip, fr = a.rsplit(":", 1)
    shot("%s_%s" % (clip.lower().replace(" ", ""), fr), 35, 12, track=clip, frame=int(fr))
print("RENDERED")
