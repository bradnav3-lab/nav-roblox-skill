# Skill copy: Converts the animal's clips into Roblox bone Transforms against rest.json.
# From Roll Up Animals (its animal pipeline began in Unbox An Animal, which took it from Steal a Ride).
# Run: tools/one_blender.sh -P art/animals/roblox/to_roblox_pet.py -- <id> <Name>
# Comments below cite the reference game's own BIBLE.md, CLAUDE.md, docs and build steps; the rules they stand
# for are in this skill's manual/14-models-block.md, 15-models-meshy.md and 16-studs-color-texture.md.
"""Convert a built animal's clips into Roblox bone Transforms. Steal a Ride's art/mounts/to_roblox_mount.py, for the
animals art/animals/build_meshy_pet.py makes (their clips are the NLA tracks Idle, Idle 2, Walk, Reveal).

  tools/one_blender.sh -P art/animals/roblox/to_roblox_pet.py -- <id> <Name>

Input: art/animals/<id>/roblox/rest.json (art/animals/roblox/rest.py) and art/animals/<id>/out/<id>.blend.
Output: art/animals/<id>/roblox/anims.json for tools/kfs.py, and meta.json (its height as uploaded, the rectangle its
feet stand in, how long its Reveal is, and how fast the ground should pass under its Walk).
Must print "rest position mismatch (studs): 0.0".
Clip names in Roblox: <Name>_<Clip>. The pose tree is HumanoidRootPart > <part> > bones, as Steal a Ride's."""
import json
import os
import sys

import bpy
import numpy as np_
from mathutils import Matrix, Vector

HERE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PET, NAME = sys.argv[sys.argv.index("--") + 1:][:2]
D = os.path.join(HERE, PET, "roblox")
BRICK = os.path.exists(os.path.join(HERE, "specs", PET + ".json"))
_pj = os.path.join(HERE, PET, "pet.json")       # (Roll Up Animals, 5b) a Meshy giant is uploaded at pet.json "stands"
STANDS = float(json.load(open(_pj)).get("stands", 10.0)) if os.path.exists(_pj) else 10.0
SCALE = 1.0 if BRICK else STANDS / 100.0    # studs to a rig unit: a brick animal is built in studs; a Meshy one is
                                            # 100 units tall and uploaded STANDS studs tall
rest = json.load(open(os.path.join(D, "rest.json")))
CLIPS = {"Idle": (True, "Idle"), "Idle 2": (True, "Idle"), "Walk": (True, "Movement"), "Reveal": (False, "Action")}
if os.path.exists(os.path.join(HERE, PET, "anims.py")) and '"Stuck"' in open(os.path.join(HERE, PET, "anims.py")).read():
    CLIPS["Stuck"] = (True, "Idle")         # (Roll Up Animals) riding on a ball
# an animal with clips of its own beyond those four (the Surfer Seal): art/animals/<id>/clips.json, clip -> [loops, priority]
_extra = os.path.join(HERE, PET, "clips.json")
if os.path.exists(_extra):
    CLIPS.update({k: tuple(v) for k, v in json.load(open(_extra)).items() if not k.startswith("_")})
elif not BRICK and os.path.exists(_pj):
    # (skill copy) a Meshy animal with no clips.json: Stuck always, Flee from Legendary up, as the reference game's
    # upload step came to do after three animals went up without them (an alpha's Wake, Warn and Kick still need the file)
    CLIPS["Stuck"] = (True, "Idle")
    if json.load(open(_pj)).get("rarity") in ("Legendary", "Mythic", "Secret", "Divine"):
        CLIPS["Flee"] = (True, "Movement")
    print("note: no %s; uploading %s" % (_extra, ", ".join(sorted(CLIPS))))


def cf_to_m(c):
    x, y, z, r00, r01, r02, r10, r11, r12, r20, r21, r22 = c
    return Matrix(((r00, r01, r02, x), (r10, r11, r12, y), (r20, r21, r22, z), (0, 0, 0, 1)))


def m_to_cf(m):
    return [m[0][3], m[1][3], m[2][3], m[0][0], m[0][1], m[0][2], m[1][0], m[1][1], m[1][2], m[2][0], m[2][1], m[2][2]]


C = Matrix(((-1, 0, 0, 0), (0, 0, 1, 0), (0, 1, 0, 0), (0, 0, 0, 1)))  # Blender -> Roblox axes
partcf = cf_to_m(rest["partcf"])
parent = {b["name"]: b["parent"] for b in rest["bones"]}
localcf = {b["name"]: cf_to_m(b["cf"]) for b in rest["bones"]}
restw = {b["name"]: partcf @ cf_to_m(b["obj"]) for b in rest["bones"]}
order = []


def visit(n):
    order.append(n)
    for b in rest["bones"]:
        if b["parent"] == n:
            visit(b["name"])


for b in rest["bones"]:
    if b["parent"] == rest["part"]:
        visit(b["name"])

bpy.ops.wm.open_mainfile(filepath=os.path.join(HERE, PET, "out", PET + ".blend"))
arm = next(o for o in bpy.data.objects if o.type == "ARMATURE")
sc = bpy.context.scene
for t in list(arm.animation_data.nla_tracks):       # the actions are played one at a time below
    arm.animation_data.nla_tracks.remove(t)


def blender_head(n):
    return (C @ (arm.data.bones[n].head_local * SCALE).to_4d()).to_3d()


off = sum(((blender_head(n) - restw[n].translation) for n in order), Vector()) / len(order)
partcf = Matrix.Translation(off) @ partcf
restw = {b["name"]: partcf @ cf_to_m(b["obj"]) for b in rest["bones"]}
print("part offset (studs):", [round(v, 4) for v in off])
err = max((blender_head(n) - restw[n].translation).length for n in order)
print("rest position mismatch (studs):", round(err, 5))
assert err < 0.01, err
print("blender bones missing in Roblox:", [b.name for b in arm.data.bones if b.name not in parent])



def thin(frames, names):
    """The frames a straight line between their neighbours cannot stand in for (Douglas-Peucker over every bone at
    once): a turn is kept to a quarter of a degree, a shift to 0.15% of the animal's height, an eyelid to 1.5 degrees.
    A clip keeps a third to a half of its frames, and looks the same: less to download, less memory on a phone."""
    import numpy as np
    from mathutils import Quaternion as Q_
    n = len(frames)
    P = np.array([[[fr[b][0], fr[b][1], fr[b][2]] for b in names] for fr in frames])
    R = np.zeros((n, len(names), 4))
    for i, fr in enumerate(frames):
        for j, b in enumerate(names):
            q_ = cf_to_m(fr[b]).to_quaternion()
            R[i, j] = (q_.w, q_.x, q_.y, q_.z)
            if i and R[i, j] @ R[i - 1, j] < 0:
                R[i, j] = -R[i, j]
    lim = np.array([1.5 if (b.startswith("Lid") or b.startswith("Eye")) else 0.25 for b in names])
    pos = 0.0015 * (TALL or 10.0)
    keep = {0, n - 1}
    stack = [(0, n - 1)]
    while stack:
        a, b = stack.pop()
        if b - a < 2:
            continue
        t = (np.arange(a + 1, b) - a)[:, None, None] / float(b - a)
        Rl = R[a] * (1 - t) + R[b] * t
        Rl = Rl / np.maximum(np.linalg.norm(Rl, axis=2, keepdims=True), 1e-9)
        ang = 2 * np.degrees(np.arccos(np.clip(np.abs((Rl * R[a + 1:b]).sum(2)), 0, 1))) / lim
        off_ = np.linalg.norm(P[a] * (1 - t) + P[b] * t - P[a + 1:b], axis=2) / pos
        e = np.maximum(ang, off_).max(1)
        k_ = int(e.argmax())
        if e[k_] > 1.0:
            m_ = a + 1 + k_
            keep.add(m_)
            stack += [(a, m_), (m_, b)]
    return sorted(keep)


TALL = float(np_.ptp([v.co.z for v in next(o for o in bpy.data.objects if o.type == "MESH").data.vertices])) * SCALE
COUNT = {}
out = {}
for clip, (loop, priority) in CLIPS.items():
    act = bpy.data.actions[clip]
    arm.animation_data.action = act
    if hasattr(arm.animation_data, "action_slot") and arm.animation_data.action_slot is None:
        arm.animation_data.action_slot = act.slots[0]
    f0, f1 = map(int, act.frame_range)
    frames = []
    for f in range(f0, f1 + 1):
        sc.frame_set(f)
        posed, fr = {}, {}
        for n in order:
            pb = arm.pose.bones.get(n)
            Dm = Matrix.Identity(4) if pb is None else pb.matrix @ arm.data.bones[n].matrix_local.inverted()
            Dr = C @ Dm @ C.inverted()
            Dr.translation = Dr.translation * SCALE
            posed[n] = Dr @ restw[n]
            pw = posed[parent[n]] if parent[n] in posed else partcf
            T = (pw @ localcf[n]).inverted() @ posed[n]
            fr[n] = [round(v, 5) for v in m_to_cf(T)]
        frames.append(fr)
    name = "%s_%s" % (NAME, clip.replace(" ", ""))
    at = thin(frames, order)
    COUNT[name] = len(frames)
    out[name] = {"fps": sc.render.fps, "loop": loop, "priority": priority, "bones": list(order), "pass": [],
                 "parents": {n: parent[n] for n in order}, "part": rest["part"], "frames": [frames[i] for i in at], "at": at}
    print(name, len(frames), "frames, kept", len(at), ",", len(order), "bones")
json.dump(out, open(os.path.join(D, "anims.json"), "w"))

# ---- what the game needs to know about its size and its walk (all in studs, at the size it was uploaded)
import numpy as np
mesh = next(o for o in bpy.data.objects if o.type == "MESH")
arm.animation_data.action = None
for pb in arm.pose.bones:
    pb.location = (0, 0, 0)
    pb.rotation_quaternion = (1, 0, 0, 0)
sc.frame_set(0)
R = np.array([v.co[:] for v in mesh.data.vertices]) * SCALE
tall = float(R[:, 2].max() - R[:, 2].min())
feet = R[R[:, 2] < R[:, 2].min() + 0.06 * tall]
meta = {"native_height": round(tall, 3),
        "foot": [round(float(np.ptp(feet[:, 0])), 2), round(float(np.ptp(feet[:, 1])), 2)],
        "reveal_s": round((COUNT[NAME + "_Reveal"] - 1) / float(sc.render.fps), 2)}
# the Walk's ground speed: whichever part is lowest is the planted foot; how fast it slides back is how fast the
# ground should pass. An animal that hops instead has no planted foot to read, and gets a quarter of its height.
own = np.zeros(len(mesh.data.vertices), dtype=int)
names = [g.name for g in mesh.vertex_groups]
for v in mesh.data.vertices:
    if v.groups:
        own[v.index] = max(v.groups, key=lambda g: g.weight).group
act = bpy.data.actions["Walk"]
arm.animation_data.action = act
if hasattr(arm.animation_data, "action_slot") and arm.animation_data.action_slot is None:
    arm.animation_data.action_slot = act.slots[0]
f0, f1 = map(int, act.frame_range)
prev, speeds = None, []
for f in range(f0, f1 + 1):
    sc.frame_set(f)
    ev = mesh.evaluated_get(bpy.context.evaluated_depsgraph_get())
    m = ev.to_mesh()
    P = np.array([v.co[:] for v in m.vertices]) * SCALE
    ev.to_mesh_clear()
    lows = {}
    for g in set(own.tolist()):
        sel = P[own == g]
        zmin = sel[:, 2].min()
        lows[g] = (float(zmin), float(sel[sel[:, 2] < zmin + 0.03 * tall][:, 1].mean()))
    planted = min(lows, key=lambda g: lows[g][0])
    if prev is not None and prev[0] == planted and names[planted] not in ("Root", "Body", "Torso"):
        speeds.append((lows[planted][1] - prev[1]) * sc.render.fps)
    prev = (planted, lows[planted][1])
back = [v for v in speeds if v > 0.02 * tall]
read = float(np.median(back)) if len(back) >= 4 else None
if read is not None and read <= 1.1 * tall:
    meta["walk_speed"], meta["walk_speed_from"] = round(read, 2), "its planted foot"
else:                                       # a hopper, a slider, or a reading no animal could walk at
    meta["walk_speed"] = round((0.5 if BRICK else 0.12) * tall, 2)
    meta["walk_speed_from"] = ("%s of its height a second (%s)" % ("half" if BRICK else "an eighth",
                               "it has no stepping foot to read" if read is None else "the reading from its feet was not believable"))
json.dump(meta, open(os.path.join(D, "meta.json"), "w"), indent=1)
print("META", meta)
print("WROTE anims.json", len(out))
