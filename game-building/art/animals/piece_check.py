# Skill copy: Finds loose shells of a Meshy animal that drift off what they sit on in any clip.
# From Roll Up Animals (its animal pipeline began in Unbox An Animal, which took it from Steal a Ride).
# Run: tools/one_blender.sh -b -P art/animals/piece_check.py -- <id>
# Comments below cite the reference game's own BIBLE.md, CLAUDE.md, docs and build steps; the rules they stand
# for are in this skill's manual/14-models-block.md, 15-models-meshy.md and 16-studs-color-texture.md.
"""Every Meshy animal is one skin, but Meshy's mesh is often several separate shells (an eye, a horn, a comet on a tail). A
shell bound to a different bone from what it sits on drifts off it when they move, and no edge is stretched by it, so
build_meshy_pet.py's stretch measure cannot see it. This finds it:
  tools/one_blender.sh -b -P art/animals/piece_check.py -- <id> [<id> ...]
For each shell: the closest spot on another shell at rest, then how far apart those two spots get in any clip. Prints the
worst of each animal; more than 2.0 (the animal is 100 tall) is a fault."""
import bpy, os, sys
import numpy as np
from mathutils import Vector
from mathutils.kdtree import KDTree

HERE = os.path.dirname(os.path.abspath(__file__))
ids = sys.argv[sys.argv.index("--") + 1:]
for pet in ids:
    bpy.ops.wm.open_mainfile(filepath=os.path.join(HERE, pet, "out", pet + ".blend"))
    sc = bpy.context.scene
    arm = next(o for o in bpy.data.objects if o.type == "ARMATURE")
    ob = next(o for o in bpy.data.objects if o.type == "MESH")
    me = ob.data
    # weld by place first: the mesh is cut along its texture seams
    key = {}
    vid = np.zeros(len(me.vertices), dtype=int)
    for v in me.vertices:
        k = (round(v.co.x, 4), round(v.co.y, 4), round(v.co.z, 4))
        vid[v.index] = key.setdefault(k, len(key))
    parent = list(range(len(key)))

    def find(a):
        while parent[a] != a:
            parent[a] = parent[parent[a]]
            a = parent[a]
        return a

    for e in me.edges:
        a, b = find(vid[e.vertices[0]]), find(vid[e.vertices[1]])
        if a != b:
            parent[a] = b
    shell = np.array([find(vid[v.index]) for v in me.vertices])
    names = list(dict.fromkeys(shell.tolist()))
    lidg = {g.index for g in ob.vertex_groups if g.name.startswith(("Eye", "Lid", "Upper", "Lower", "Rim"))}
    boned = {g.index: g.name for g in ob.vertex_groups}

    def pose(clip, f):
        for t in arm.animation_data.nla_tracks:
            t.is_solo = False
            t.mute = t.name != clip
        arm.data.pose_position = "POSE" if clip else "REST"
        sc.frame_set(f)
        dg = bpy.context.evaluated_depsgraph_get()
        ev = ob.evaluated_get(dg)
        m = ev.to_mesh()
        co = np.empty(len(m.vertices) * 3)
        m.vertices.foreach_get("co", co)
        ev.to_mesh_clear()
        return co.reshape(-1, 3)

    rest = pose(None, 0)
    H = rest[:, 2].max() - rest[:, 2].min()
    if H < 1e-6:
        H = np.ptp(rest, axis=0).max()
    def main_bone(idx):
        top = {}
        for i in idx[:400]:
            for g in me.vertices[i].groups:
                if g.weight > 0.5:
                    top[boned[g.group]] = top.get(boned[g.group], 0) + 1
        return max(top, key=top.get) if top else "?"

    EYEISH = ("Eye", "Lid", "Upper", "Lower", "Rim", "Glasses")
    eyeshell = {s for s in names if main_bone(np.nonzero(shell == s)[0]).startswith(EYEISH)}
    # eyekit's rim is bound to the Head, but it sits on an eye: a Head shell whose box holds an eye shell's centre is one
    for s in names:
        if s in eyeshell:
            continue
        c = rest[shell == s]
        lo, hi = c.min(0), c.max(0)
        for e in list(eyeshell):
            m = rest[shell == e].mean(0)
            if len(c) < 200 and np.all(m > lo) and np.all(m < hi):
                eyeshell.add(s)
                break
    eyeish = np.isin(shell, list(eyeshell))
    pairs = []
    for s in names:
        mine = np.nonzero(shell == s)[0]
        top = {}
        for i in mine[:400]:
            for g in me.vertices[i].groups:
                if g.weight > 0.5:
                    top[boned[g.group]] = top.get(boned[g.group], 0) + 1
        bone = max(top, key=top.get) if top else "?"
        if any(bone.startswith(p) for p in ("Eye", "Lid", "Upper", "Lower", "Rim", "Glasses")):
            continue
        # an eye's own parts (ball, lids, rim) move against each other on purpose: never measure a shell against them
        others = np.nonzero((shell != s) & ~eyeish)[0]
        if len(others) == 0 or len(mine) < 4:
            continue
        kd = KDTree(len(others))
        for k, i in enumerate(others):
            kd.insert(Vector(rest[i]), k)
        kd.balance()
        best = None
        for i in mine:
            _, k, d = kd.find(Vector(rest[i]))
            if best is None or d < best[2]:
                best = (i, others[k], d)
        pairs.append((s, len(mine), bone, best[0], best[1], best[2]))
    worst = {}
    for t in arm.animation_data.nla_tracks:
        end = int(t.strips[0].action.frame_range[1])
        for f in range(0, end + 1, 3):
            co = pose(t.name, f)
            for s, n, bone, i, j, d0 in pairs:
                g = (np.linalg.norm(co[i] - co[j]) - d0) / H * 100.0
                if s not in worst or g > worst[s][0]:
                    worst[s] = (g, t.name, f, n, bone, i, j)
    rows = sorted(worst.values(), reverse=True)
    bad = [r for r in rows if r[0] > 2.0]
    print("PIECES %-18s %3d shells, worst %.2f%s" % (pet, len(pairs), rows[0][0] if rows else 0.0, "" if not bad else "  FAULT x%d" % len(bad)))
    for g, clip, f, n, bone, i, j in bad[:8]:
        print("   %.2f in %s %d: shell of %d vertices on %s at (%.0f, %.0f, %.0f)" % (g, clip, f, n, bone, *(rest[i] / H * 100)))
