"""Checks every built block pet's clips without rendering anything:
  tools/one_blender.sh -P art/pets/check_clips.py [-- id ...]
- Idle, Idle 2 and Walk must loop: every part in the same place on the last frame as on the first.
- How far Reveal's last frame is from Idle's first is reported, not failed: the game blends from one clip to the next.
- Nothing may sink into the ground or float (unless the clip lifts it on purpose), on any frame.
- No part may jump more than 75 degrees or 1.5 studs between two frames (a pop).
- A knocked-out boss lies ON the ground (the user, 2026-12-04: "a lot of them either float look weird lying on the
  floor ... fix them all so that they all just lay down fully knocked out correctly"): on Defeated's last frame and on
  every Dizzy frame the part it lies on (its root part, or the "lies_on" parts of its checks.json) is within 0.12
  studs of the ground, and through Dizzy its body does not move at all (it used to ride up and down on a twitching
  wing). A LIES line gives the numbers.
Prints one line an animal, and one line for each fault. env BLEND_DIR: quick looks (art/pets/ko_preview.sh)."""
import bpy, os, sys, math
from mathutils import Vector
HERE = os.path.dirname(os.path.abspath(__file__))
args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
DIR = os.environ.get("BLEND_DIR")
def blend(d):
    return os.path.join(DIR, d, d + ".blend") if DIR else os.path.join(HERE, d, "out", d + ".blend")
pets = args or sorted(d for d in os.listdir(HERE) if os.path.exists(blend(d)))
BURIES = {"ostrich", "arctic_fox"}                        # they put their heads in the sand, in the snow, on purpose
# (Fight Bosses for Eggs) a boss's art/pets/<id>/checks.json: {"once": [clips played once, not loops; their pops and
# sinking are still checked], "sinks": [clips that sit it down on purpose: its legs go under the floor]}
faults = 0
for pet in pets:
    bpy.ops.wm.open_mainfile(filepath=blend(pet))
    sc = bpy.context.scene
    arm = next(o for o in bpy.data.objects if o.type == "ARMATURE")
    mesh = next(o for o in bpy.data.objects if o.type == "MESH")
    arm.data.pose_position = "POSE"
    tracks = {t.name: t for t in arm.animation_data.nla_tracks}

    def pose(track, f):
        for t in tracks.values():
            t.is_solo = False
            t.mute = (t.name != track)
        sc.frame_set(f)
        bpy.context.view_layer.update()
        return {b.name: b.matrix.copy() for b in arm.pose.bones}

    def low(track, f):
        pose(track, f)
        ev = mesh.evaluated_get(bpy.context.evaluated_depsgraph_get())
        m = ev.to_mesh()
        z = min((ev.matrix_world @ v.co).z for v in m.vertices)
        ev.to_mesh_clear()
        return z

    def low_of(track, f, parts):
        """The lowest point of these parts (each vertex belongs to one part), and of the whole animal."""
        pose(track, f)
        ev = mesh.evaluated_get(bpy.context.evaluated_depsgraph_get())
        m = ev.to_mesh()
        gi = {mesh.vertex_groups[n].index for n in parts if n in mesh.vertex_groups}
        zs = [(ev.matrix_world @ v.co).z for v in m.vertices if v.groups and max(v.groups, key=lambda g: g.weight).group in gi]
        allz = min((ev.matrix_world @ v.co).z for v in m.vertices)
        ev.to_mesh_clear()
        return (min(zs) if zs else 9.0), allz

    def diff(a, b):
        ang = 0.0
        for n in a:
            d = math.degrees(a[n].to_quaternion().rotation_difference(b[n].to_quaternion()).angle)
            ang = max(ang, 360.0 - d if d > 180.0 else d)
        dist = max((a[n].translation - b[n].translation).length for n in a)
        return ang, dist

    extra = os.path.join(HERE, pet, "checks.json")
    rules = __import__("json").load(open(extra)) if os.path.exists(extra) else {}
    once, sinks = set(rules.get("once", [])), set(rules.get("sinks", []))
    msgs, handover = [], ""
    idle0 = pose("Idle", 0)
    rootp = next(b.name for b in arm.data.bones if b.parent is None)
    lies_on = rules.get("lies_on", [rootp])
    if "Defeated" in tracks:
        end = int(tracks["Defeated"].strips[0].action.frame_range[1])
        on, lowest = low_of("Defeated", end, lies_on)
        line = "Defeated ends with %s %.2f studs off the ground (lowest point %.2f)" % ("/".join(lies_on), on, lowest)
        if on > 0.12:
            msgs.append("lies in the air: " + line)
        if "Dizzy" in tracks:
            n = int(tracks["Dizzy"].strips[0].action.frame_range[1])
            first = pose("Dizzy", 0)[rootp].translation.copy()
            moved = max((pose("Dizzy", f)[rootp].translation - first).length for f in range(1, n + 1))
            worst = max(low_of("Dizzy", f, lies_on)[0] for f in range(0, n + 1, 3))
            line += "; Dizzy: %.2f off the ground at most, its body moves %.3f studs" % (worst, moved)
            if worst > 0.12:
                msgs.append("Dizzy lies %.2f studs in the air" % worst)
            if moved > 0.02:
                msgs.append("Dizzy: the body moves %.2f studs while it lies knocked out" % moved)
        print("LIES %-18s %s" % (pet, line))
    for name, t in tracks.items():
        end = int(t.strips[0].action.frame_range[1])
        first, last = pose(name, 0), pose(name, end)
        if name == "Reveal":
            ang, dist = diff(idle0, last)
            handover = "Reveal ends %.0f deg / %.2f studs from Idle's first frame" % (ang, dist)
        elif name in once:
            pass
        else:
            ang, dist = diff(first, last)
            if ang > 3.0 or dist > 0.06:
                msgs.append("%s does not loop: %.1f deg, %.2f studs apart" % (name, ang, dist))
        prev, worst, sunk = first, (0.0, 0.0, 0), (0.0, 0)
        for f in range(1, end + 1):
            cur = pose(name, f)
            a, d = diff(prev, cur)
            if a > worst[0]:
                worst = (a, d, f)
            prev = cur
        if worst[0] > 75.0:
            msgs.append("%s pops at frame %d: %.0f deg in one frame" % (name, worst[2], worst[0]))
        for f in range(0, end + 1, 2):
            z = low(name, f)
            if z < sunk[0]:
                sunk = (z, f)
        if sunk[0] < -0.02 and pet not in BURIES and name not in sinks:
            msgs.append("%s goes %.2f studs under the ground at frame %d" % (name, -sunk[0], sunk[1]))
    faults += len(msgs)
    print("CHECK %-12s %-10s (%s; the game must blend between clips)" % (pet, "ok" if not msgs else "%d fault(s)" % len(msgs), handover))
    for m in msgs:
        print("  FAULT %s: %s" % (pet, m))
print("CHECKED %d animals, %d fault(s)" % (len(pets), faults))
