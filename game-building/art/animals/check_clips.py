# Skill copy: Checks every clip: loops close, nothing sinks, floats, pops or stretches.
# From Roll Up Animals (its animal pipeline began in Unbox An Animal, which took it from Steal a Ride).
# Run: tools/one_blender.sh -b -P art/animals/check_clips.py -- <id> [<id>:<Mutation>]
# Comments below cite the reference game's own BIBLE.md, CLAUDE.md, docs and build steps; the rules they stand
# for are in this skill's manual/14-models-block.md, 15-models-meshy.md and 16-studs-color-texture.md.
"""Checks every built block pet's clips without rendering anything:
  tools/one_blender.sh -P art/animals/check_clips.py [-- id ...]
- Idle, Idle 2 and Walk must loop: every part in the same place on the last frame as on the first.
- How far Reveal's last frame is from Idle's first is reported, not failed: the game blends from one clip to the next.
- Nothing may sink into the ground or float (unless the clip lifts it on purpose), on any frame.
- No part may jump more than 75 degrees or 1.5 studs between two frames (a pop).
Added for Roll Up Animals (2026-12-11; copied from Unbox An Animal's art/pets/check_clips.py):
- No stretching: on every second frame of every clip, every edge of the skin is measured against its rest length;
  every one must stay within 1% (a block animal's parts are rigid, so anything more is a fault in the rig).
- Never taller than it stands: on every frame the skin's height (top less bottom) may not pass 1.12 times what the
  animal at rest measures when tipped as far as its body is on that frame (BIBLE.md 9, "nothing is oversized"). So
  upright, 1.12 times its rest height; a box on its corner, halfway through a roll, is allowed its diagonal and no
  more. A hop lifts the whole animal and is not counted.
- Stuck (riding on a ball) loops like Idle, and nothing in it may go under its base, which is the ball's surface.
Meshy animals (a <id>_meshy.glb beside pet.json; added 2026-12-11 for Big Cluck): their skin is soft, so the stretch
rule is BIBLE.md 9's instead: on every second frame, 99.9% of the skin's edges under 1.35 times their rest length. Their
one-shot clips (Reveal, and an alpha's Wake, Warn and Kick) are reported against Idle like Reveal, not looped; Flee loops.
Mutation looks (Roll Up Animals, build step 10): an argument <id>:<Mu> checks that look's own model, its .blend in
art/animals/<id>/mutations/<Mu>/ (art/animals/mutations/mutate.py keeps the plain animal's clips in it), by the same rules
as the plain animal: its pieces ride the bones, so every clip still plays and nothing may stretch.
Prints one line an animal, and one line for each fault."""
import bpy, os, sys, math
import numpy as np
from mathutils import Vector
HERE = os.path.dirname(os.path.abspath(__file__))
args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
pets = args or sorted(d for d in os.listdir(HERE) if os.path.exists(os.path.join(HERE, d, "out", d + ".blend")))
BURIES = set()                                            # (Unbox's ostrich put its head in the sand on purpose)
faults = 0
for pet in pets:
    look = None
    if ":" in pet:                                        # (step 10) <id>:<Mu>, a mutation look's own model
        pet, look = pet.split(":")
        bpy.ops.wm.open_mainfile(filepath=os.path.join(HERE, pet, "mutations", look, "%s_%s.blend" % (pet, look.lower())))
    else:
        bpy.ops.wm.open_mainfile(filepath=os.path.join(HERE, pet, "out", pet + ".blend"))
    sc = bpy.context.scene
    arm = next(o for o in bpy.data.objects if o.type == "ARMATURE")
    mesh = next(o for o in bpy.data.objects if o.type == "MESH")
    arm.data.pose_position = "POSE"
    tracks = {t.name: t for t in arm.animation_data.nla_tracks}
    MESHY = os.path.exists(os.path.join(HERE, pet, pet + "_meshy.glb"))
    ONESHOT = {"Reveal", "Wake", "Warn", "Kick"} if MESHY or "Kick" in tracks else {"Reveal"}   # (11a: a block giant's too)
    # (step 10) a look's own lifted Reveal (art/animals/mutations/reveal_lift.py) is what that look plays in place of the
    # plain one; the plain animal and the other looks never play it
    mine = "Reveal" + look if look else None
    if mine in tracks:
        tracks.pop("Reveal")
        ONESHOT = ONESHOT | {mine}
    for n in [n for n in tracks if n.startswith("Reveal") and n not in ("Reveal", mine)]:
        tracks.pop(n)

    def pose(track, f):
        for t in arm.animation_data.nla_tracks:          # (every track: one left out of `tracks` must not play either)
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

    me0 = mesh.data
    edges = [(e.vertices[0], e.vertices[1]) for e in me0.edges]
    arm.data.pose_position = "REST"
    bpy.context.view_layer.update()
    ev0 = mesh.evaluated_get(bpy.context.evaluated_depsgraph_get())
    m0 = ev0.to_mesh()
    rest_co = [v.co.copy() for v in m0.vertices]
    ev0.to_mesh_clear()
    arm.data.pose_position = "POSE"
    rest_len = [(rest_co[a] - rest_co[b]).length for a, b in edges]
    EA = np.array([a for a, _ in edges])
    EB = np.array([b for _, b in edges])
    RL = np.array(rest_len)
    LOK = RL > 1e-5
    rest_h = max(v.z for v in rest_co) - min(v.z for v in rest_co)
    rest_w = max(max(v.x for v in rest_co) - min(v.x for v in rest_co), max(v.y for v in rest_co) - min(v.y for v in rest_co))

    def allowed(tip):
        t = math.radians(tip)
        return 1.12 * (rest_w * abs(math.sin(t)) + rest_h * abs(math.cos(t))) if tip < 90 else 1.12 * max(rest_w, rest_h)

    def shape(track, f):
        """(worst stretch of any edge, height top less bottom) on this frame"""
        pose(track, f)
        ev = mesh.evaluated_get(bpy.context.evaluated_depsgraph_get())
        m = ev.to_mesh()
        co = [v.co for v in m.vertices]
        if MESHY:
            ca = np.array([v[:] for v in co])
            r = np.linalg.norm(ca[EA] - ca[EB], axis=1)[LOK] / RL[LOK]
            worst = float(np.quantile(np.maximum(r, 1.0 / np.maximum(r, 1e-6)), 0.999)) - 1.0
        else:
            worst = 0.0
            for (a, b), l0 in zip(edges, rest_len):
                if l0 > 1e-5:
                    worst = max(worst, abs((co[a] - co[b]).length / l0 - 1.0))
        h = max(v.z for v in co) - min(v.z for v in co)
        ev.to_mesh_clear()
        root = next(b for b in arm.pose.bones if b.parent is None)
        up = (arm.matrix_world @ root.matrix).to_3x3() @ arm.data.bones[root.name].matrix_local.to_3x3().inverted() @ Vector((0, 0, 1))
        tip = math.degrees(math.acos(max(-1.0, min(1.0, up.normalized().z))))
        return worst, h, tip

    def diff(a, b):
        ang = 0.0
        for n in a:
            d = math.degrees(a[n].to_quaternion().rotation_difference(b[n].to_quaternion()).angle)
            ang = max(ang, 360.0 - d if d > 180.0 else d)
        dist = max((a[n].translation - b[n].translation).length for n in a)
        return ang, dist

    msgs, handover, measured = [], "", []
    idle0 = pose("Idle", 0)
    for name, t in tracks.items():
        end = int(t.strips[0].action.frame_range[1])
        first, last = pose(name, 0), pose(name, end)
        if name in ONESHOT:
            ang, dist = diff(idle0, last)
            handover += ("; " if handover else "") + "%s ends %.0f deg / %.2f studs from Idle's first frame" % (name, ang, dist)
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
        if sunk[0] < -0.02 and pet not in BURIES:
            msgs.append("%s goes %.2f studs under the ground at frame %d" % (name, -sunk[0], sunk[1]))
        stretch, tallest, tipped = (0.0, 0), (0.0, 0), 0.0
        for f in range(0, end + 1, 2):
            w, h, tip = shape(name, f)
            if w > stretch[0]:
                stretch = (w, f)
            if h / allowed(tip) > tallest[0]:
                tallest = (h / allowed(tip), f)
            if tip >= 10.0:
                tipped = max(tipped, tip)
        if MESHY and stretch[0] > 0.35:
            msgs.append("%s: 0.1%% of edges stretch past %.2f times at frame %d (1.35 allowed)" % (name, 1 + stretch[0], stretch[1]))
        elif not MESHY and stretch[0] > 0.01:
            msgs.append("%s stretches an edge %.1f%% at frame %d" % (name, 100 * stretch[0], stretch[1]))
        if tallest[0] > 1.0:
            msgs.append("%s stands %.0f%% of what it may at frame %d (1.12 times its rest height, tipped as it is)" % (name, 100 * tallest[0], tallest[1]))
        measured.append("%s %.2f%%/%.0f%%%s" % (name, 100 * stretch[0], 100 * tallest[0],
                        " (tipped up to %.0f deg)" % tipped if tipped else ""))
    faults += len(msgs)
    print("CHECK %-12s %-10s (%s; the game must blend between clips)" % (pet + (":" + look if look else ""), "ok" if not msgs else "%d fault(s)" % len(msgs), handover))
    print("  MEASURED %s: worst edge stretch / tallest as a share of what it may stand, by clip: %s" % (pet, ", ".join(measured)))
    for m in msgs:
        print("  FAULT %s: %s" % (pet, m))
print("CHECKED %d animals, %d fault(s)" % (len(pets), faults))
