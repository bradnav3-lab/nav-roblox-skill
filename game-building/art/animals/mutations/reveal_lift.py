# Skill copy: Makes a look's own Reveal where the plain one would put its pieces through the ground.
# From Roll Up Animals (its animal pipeline began in Unbox An Animal, which took it from Steal a Ride).
# Run: tools/one_blender.sh -P art/animals/mutations/reveal_lift.py -- <id>   (batch.sh runs it)
# Comments below cite the reference game's own BIBLE.md, CLAUDE.md, docs and build steps; the rules they stand
# for are in this skill's manual/14-models-block.md, 15-models-meshy.md and 16-studs-color-texture.md.
"""A look's own Reveal, where the plain one would put its pieces through the ground (Roll Up Animals, build step 10).

  tools/one_blender.sh -P art/animals/mutations/reveal_lift.py -- <id>

Why: a block animal's clips put it down so its lowest corner touches the ground on every frame (build_block_pet.py,
Pose.apply). A mutation look adds pieces on its back and head, so a special move that turns the animal over (the
Piglet's happy roll) would push a crown or a cloud into the ground, which check_clips.py forbids. Here each look is
measured frame by frame through the plain Reveal, and where its lowest point goes under the ground the whole animal is
lifted by exactly that much, as the builder would have put it down had the pieces been there. The result is a new clip,
"Reveal<Mu>" (no space: it is also its name in Roblox), added as an NLA track to the plain animal's .blend, and named in
art/animals/<id>/clips.json so art/animals/roblox/to_roblox_pet.py converts it. A look that never goes under gets none and
plays the plain Reveal. Rotations and every other bone are the plain clip's, unchanged.

Reads   art/animals/<id>/mutations/<Mu>/<id>_<mu>.blend (art/animals/mutations/mutate.py), art/animals/<id>/out/<id>.blend
Writes  art/animals/<id>/out/<id>.blend (the new tracks), art/animals/<id>/clips.json, art/animals/<id>/mutations/lift.json
Then build the looks again (mutate.py), so each look's .blend carries the new tracks too, and run check_clips.py."""
import json
import os
import sys

import bpy
from mathutils import Vector

HERE = os.path.dirname(os.path.abspath(__file__))
PETS = os.path.dirname(HERE)
PET = sys.argv[sys.argv.index("--") + 1]
LOOKS = ("Golden", "Frozen", "Lava", "Storm", "Rainbow", "Galaxy")
TOL = 0.02                                   # check_clips.py's own allowance under the ground
bpy.context.preferences.filepaths.save_version = 0


def rig():
    arm = next(o for o in bpy.data.objects if o.type == "ARMATURE")
    mesh = next(o for o in bpy.data.objects if o.type == "MESH")
    return arm, mesh


def solo(arm, name):
    for t in arm.animation_data.nla_tracks:
        t.is_solo = False
        t.mute = t.name != name


def frames_of(arm, name):
    tr = next(t for t in arm.animation_data.nla_tracks if t.name == name)
    st = tr.strips[0]
    return int(st.frame_start), int(st.frame_end)


def lowest(mesh):
    ev = mesh.evaluated_get(bpy.context.evaluated_depsgraph_get())
    m = ev.to_mesh()
    z = min((ev.matrix_world @ v.co).z for v in m.vertices)
    ev.to_mesh_clear()
    return z


lift = {}
for mu in LOOKS:
    path = os.path.join(PETS, PET, "mutations", mu, "%s_%s.blend" % (PET, mu.lower()))
    if not os.path.exists(path):
        continue
    bpy.ops.wm.open_mainfile(filepath=path)
    arm, mesh = rig()
    arm.data.pose_position = "POSE"
    solo(arm, "Reveal")
    f0, f1 = frames_of(arm, "Reveal")
    need = {}
    for f in range(f0, f1 + 1):
        bpy.context.scene.frame_set(f)
        bpy.context.view_layer.update()
        need[f] = max(0.0, -lowest(mesh))
    worst = max(need.values())
    print("LIFT %s %s: deepest %.2f studs under the ground at frame %d" % (PET, mu, worst, max(need, key=need.get)))
    if worst > TOL:
        lift[mu] = need

bpy.ops.wm.open_mainfile(filepath=os.path.join(PETS, PET, "out", PET + ".blend"))
arm, mesh = rig()
anim = arm.animation_data
for t in [t for t in anim.nla_tracks if t.name.startswith("Reveal") and t.name != "Reveal"]:
    anim.nla_tracks.remove(t)                # (an earlier run's)
for a in [a for a in bpy.data.actions if a.name.startswith("Reveal") and a.name != "Reveal"]:
    bpy.data.actions.remove(a)
root = next(b for b in arm.pose.bones if b.parent is None)
RQ = arm.data.bones[root.name].matrix_local.to_quaternion()
arm.data.pose_position = "POSE"
f0, f1 = frames_of(arm, "Reveal")
extra = {}
for mu, need in lift.items():
    name = "Reveal" + mu
    solo(arm, "Reveal")
    poses = []
    for f in range(f0, f1 + 1):
        bpy.context.scene.frame_set(f)
        bpy.context.view_layer.update()
        poses.append({b.name: (Vector(b.location), b.rotation_quaternion.copy()) for b in arm.pose.bones})
    for t in anim.nla_tracks:
        t.mute = True
    act = bpy.data.actions.new(name)
    anim.action = act
    for i, f in enumerate(range(f0, f1 + 1)):
        for b in arm.pose.bones:
            loc, rot = poses[i][b.name]
            if b == root:
                loc = loc + RQ.inverted() @ Vector((0, 0, need.get(f, 0.0)))
            b.location = loc
            b.rotation_quaternion = rot
            b.keyframe_insert("location", frame=f)
            b.keyframe_insert("rotation_quaternion", frame=f)
    act.use_fake_user = True
    anim.action = None
    for b in arm.pose.bones:
        b.location = (0, 0, 0)
        b.rotation_quaternion = (1, 0, 0, 0)
    tr = anim.nla_tracks.new()
    tr.name = name
    st = tr.strips.new(name, f0, act)
    if hasattr(st, "action_slot") and st.action_slot is None and len(act.slots):
        st.action_slot = act.slots[0]
    tr.mute = True
    extra[mu] = round(max(need.values()), 3)
for t in anim.nla_tracks:
    t.mute = False
    t.is_solo = False
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(PETS, PET, "out", PET + ".blend"))

cj = os.path.join(PETS, PET, "clips.json")
clips = json.load(open(cj)) if os.path.exists(cj) else {}
for k in [k for k in clips if k.startswith("Reveal") and k != "Reveal"]:
    del clips[k]
clips["_doc"] = ("Clips beyond Idle, Idle 2, Walk, Stuck and Reveal (art/animals/roblox/to_roblox_pet.py): name -> [loops, "
                 "priority]. Reveal<Mu>: a mutation look's own Reveal, lifted so its pieces never go under the ground "
                 "(art/animals/mutations/reveal_lift.py, step 10).")
for mu in extra:
    clips["Reveal" + mu] = [False, "Action"]
json.dump(clips, open(cj, "w"), indent=1)
os.makedirs(os.path.join(PETS, PET, "mutations"), exist_ok=True)
json.dump({"_doc": "How far each look's Reveal is lifted at its deepest (studs); a look not here plays the plain Reveal.",
           "lift": extra}, open(os.path.join(PETS, PET, "mutations", "lift.json"), "w"), indent=1)
print("WROTE", PET, "lifted Reveals:", extra)
