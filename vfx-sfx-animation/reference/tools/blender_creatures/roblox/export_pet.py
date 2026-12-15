"""Export a built animal (rest pose, no clips) for Roblox: art/pets/<id>/roblox/<id>.fbx.
Steal a Ride's art/mounts/export_mount.py, for both kinds of animal here: the Meshy ones (build_meshy_pet.py) and
the brick ones (build_block_pet.py, the ones with a spec in art/pets/specs/).

  tools/one_blender.sh -P art/pets/roblox/export_pet.py -- <id> <PartName>

A Meshy animal's file is 10 studs tall; a brick animal's is its own size in studs (the Penguin 4). The game scales
either to its rarity's height with Model:ScaleTo. Roblox reads an FBX's units as centimetres and one centimetre as a stud, so 1 Blender unit = 100 studs.
<PartName> names the MeshPart: the clips address it by that name."""
import os
import sys

import bpy

HERE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PET, PART = sys.argv[sys.argv.index("--") + 1:][:2]
BRICK = os.path.exists(os.path.join(HERE, "specs", PET + ".json"))
bpy.ops.wm.open_mainfile(filepath=os.path.join(HERE, PET, "out", PET + ".blend"))
arm = next(o for o in bpy.data.objects if o.type == "ARMATURE")
mesh = next(o for o in bpy.data.objects if o.type == "MESH")
for o in list(bpy.data.objects):
    if o not in (arm, mesh):
        bpy.data.objects.remove(o)
arm.name = PART + "Rig"                      # first: a brick animal's rig already has the part's name
arm.data.name = PART + "Rig"
mesh.name = PART
mesh.data.name = PART
assert mesh.name == PART, mesh.name
if arm.animation_data:
    arm.animation_data.action = None
    for t in list(arm.animation_data.nla_tracks):
        arm.animation_data.nla_tracks.remove(t)
for pb in arm.pose.bones:
    pb.location = (0, 0, 0)
    pb.rotation_quaternion = (1, 0, 0, 0)
# a brick animal is built 1 unit to the stud; a Meshy one 100 units tall, and is sent 10 studs tall
arm.scale = ((1.0 if BRICK else 0.1) / 100.0,) * 3
bpy.context.view_layer.update()
bpy.ops.object.select_all(action="DESELECT")
arm.select_set(True)
mesh.select_set(True)
bpy.context.view_layer.objects.active = arm
bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
out = os.path.join(HERE, PET, "roblox", PET + ".fbx")
os.makedirs(os.path.dirname(out), exist_ok=True)
bpy.ops.export_scene.fbx(filepath=out, use_selection=True, object_types={"ARMATURE", "MESH"},
                         add_leaf_bones=False, bake_anim=False, use_armature_deform_only=False,
                         path_mode="COPY", embed_textures=True, mesh_smooth_type="FACE",
                         apply_unit_scale=True, apply_scale_options="FBX_SCALE_NONE")
zs = [(mesh.matrix_world @ v.co).z for v in mesh.data.vertices]
print("EXPORTED", out, os.path.getsize(out), "height in Blender units", round(max(zs) - min(zs), 4))
