# Skill copy: Exports a built animal's rest pose as an FBX for Roblox (1 cm = 1 stud, one UV map, textures inside).
# From Roll Up Animals (its animal pipeline began in Unbox An Animal, which took it from Steal a Ride).
# Run: tools/one_blender.sh -P art/animals/roblox/export_pet.py -- <id> <PartName>
# Comments below cite the reference game's own BIBLE.md, CLAUDE.md, docs and build steps; the rules they stand
# for are in this skill's manual/14-models-block.md, 15-models-meshy.md and 16-studs-color-texture.md.
"""Export a built animal (rest pose, no clips) for Roblox: art/animals/<id>/roblox/<id>.fbx.
Steal a Ride's art/mounts/export_mount.py, for both kinds of animal here: the Meshy ones (build_meshy_pet.py) and
the brick ones (build_block_pet.py, the ones with a spec in art/animals/specs/).

  tools/one_blender.sh -P art/animals/roblox/export_pet.py -- <id> <PartName>

A Meshy animal's file is 10 studs tall; a brick animal's is its own size in studs (the Penguin 4). The game scales
either to its rarity's height with Model:ScaleTo. Roblox reads an FBX's units as centimetres and one centimetre as a stud, so 1 Blender unit = 100 studs.
<PartName> names the MeshPart: the clips address it by that name."""
import os
import sys

import bpy

HERE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PET, PART = sys.argv[sys.argv.index("--") + 1:][:2]
BRICK = os.path.exists(os.path.join(HERE, "specs", PET + ".json"))
# (Roll Up Animals, step 5b) a Meshy giant is sent at its own height in studs, pet.json "stands" (the alpha's 12), so
# the game draws it at scale 1 like the herd; Unbox sent every Meshy animal 10 studs tall and scaled it in the game
_pj = os.path.join(HERE, PET, "pet.json")
STANDS = float(__import__("json").load(open(_pj)).get("stands", 10.0)) if os.path.exists(_pj) else 10.0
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
# (Roll Up Animals) the palette grid's UV map stays in the .blend for the add-on; Roblox gets the one baked unwrap
if mesh.data.uv_layers.get("Palette"):
    mesh.data.uv_layers.remove(mesh.data.uv_layers["Palette"])
# a brick animal is built 1 unit to the stud; a Meshy one 100 units tall, and is sent STANDS studs tall
arm.scale = ((1.0 if BRICK else STANDS / 100.0) / 100.0,) * 3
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
