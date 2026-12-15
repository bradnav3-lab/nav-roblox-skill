# Skill copy: Checks that no add-on piece leaves the skin it stands on or goes under the ground.
# From Roll Up Animals (its animal pipeline began in Unbox An Animal, which took it from Steal a Ride).
# Run: tools/one_blender.sh -P art/animals/mutations/drift_check.py -- <id> [Mu ...]
# Comments below cite the reference game's own BIBLE.md, CLAUDE.md, docs and build steps; the rules they stand
# for are in this skill's manual/14-models-block.md, 15-models-meshy.md and 16-studs-color-texture.md.
"""Does any add-on piece leave the skin it stands on, in any clip?   tools/one_blender.sh -P art/animals/mutations/drift_check.py -- <id> [Mu ...]
Every piece's corner nearest the skin it rides on (the skin of the bone that holds it most) is followed, with that spot of skin,
through every 4th frame of every clip. Prints, for each look, in hundredths of the animal's height: how far off its own skin a piece
stands at rest (a halo and its stars hang on purpose), the furthest one moves apart from it in any clip (under 1 cannot be seen), and
how far under the ground a piece goes (a clip puts the plain animal on the ground, not its pieces)."""
import os
import sys

import bpy
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree
from mathutils.interpolate import poly_3d_calc

HERE = os.path.dirname(os.path.abspath(__file__))
PETS = os.path.dirname(HERE)
args = sys.argv[sys.argv.index("--") + 1:]
PET, MUS = args[0], args[1:] or ["Golden", "Frozen", "Lava", "Storm", "Rainbow", "Galaxy"]


def verts(mesh):
    ev = mesh.evaluated_get(bpy.context.evaluated_depsgraph_get())
    a = np.empty(len(ev.data.vertices) * 3)
    ev.data.vertices.foreach_get("co", a)
    return a.reshape(-1, 3)


bpy.ops.wm.open_mainfile(filepath=os.path.join(PETS, PET, "out", PET + ".blend"))
N = len(next(o for o in bpy.data.objects if o.type == "MESH").data.vertices)
for mu in MUS:
    bpy.ops.wm.open_mainfile(filepath=os.path.join(PETS, PET, "mutations", mu, "%s_%s.blend" % (PET, mu.lower())))
    sc = bpy.context.scene
    arm, mesh = [next(o for o in bpy.data.objects if o.type == t) for t in ("ARMATURE", "MESH")]
    arm.data.pose_position = "REST"
    bpy.context.view_layer.update()
    R = verts(mesh)
    H = R[:N, 2].max() - R[:N, 2].min()
    polys = [tuple(p.vertices) for p in mesh.data.polygons]
    body = [p for p in polys if max(p) < N]
    lids = {g.index for g in mesh.vertex_groups if g.name.startswith(("Lid", "Eye"))}
    hard = {v.index for v in mesh.data.vertices if v.index < N and any(g.group in lids and g.weight > 0.3 for g in v.groups)}
    body = [p for p in body if not any(v in hard for v in p)]
    gname = {g.index: g.name for g in mesh.vertex_groups}
    held = [max(v.groups, key=lambda g: g.weight).group if v.groups else -1 for v in mesh.data.vertices]
    trees = {}
    for b_ in set(held[N:]):
        mine = [p for p in body if sum(held[v] == b_ for v in p) * 2 >= len(p)]
        trees[b_] = (BVHTree.FromPolygons([tuple(v) for v in R[:N]], mine), mine) if mine else None
    par = list(range(len(R)))

    def root(i):
        while par[i] != i:
            par[i] = par[par[i]]
            i = par[i]
        return i
    for p in polys:
        if min(p) >= N:
            for v in p[1:]:
                par[root(v)] = root(p[0])
    comps = {}
    for i in range(N, len(R)):
        comps.setdefault(root(i), []).append(i)
    track, off = [], []
    for vs in comps.values():
        t = trees[held[vs[0]]]
        if t is None:
            print("DRIFT %s %s a piece on %s, which has no skin of its own" % (PET, mu, gname[held[vs[0]]]))
            continue
        near = min(((t[0].find_nearest(Vector(R[v])), v) for v in vs), key=lambda q: q[0][3])
        (loc, _, pi, d), v = near
        f = t[1][pi]
        track.append((v, f, poly_3d_calc([Vector(R[k]) for k in f], loc), d, vs))
        off.append((d / H * 100, gname[held[vs[0]]]))
    arm.data.pose_position = "POSE"
    worst, sink, frames = (0.0, "", 0), (0.0, "", 0), 0
    ad = arm.animation_data
    for tr in ad.nla_tracks:
        tr.is_solo = False
    for tr in ad.nla_tracks:
        for o in ad.nla_tracks:
            o.mute = o != tr
        end = int(tr.strips[0].frame_end)
        for fr in range(0, end + 1, 4):
            sc.frame_set(fr)
            P = verts(mesh)
            frames += 1
            floor = P[:N, 2].min()
            for v, f, w, d, vs in track:
                q = sum(P[k] * x for k, x in zip(f, w))
                m = abs(np.linalg.norm(P[v] - q) - d) / H * 100
                if m > worst[0]:
                    worst = (m, tr.name, fr)
            s = (floor - P[N:, 2].min()) / H * 100
            if s > sink[0]:
                sink = (s, tr.name, fr)
    off.sort(reverse=True)
    print("DRIFT %s %-8s %d pieces, %d frames: off their skin at rest %s; moves apart %.2f at most (%s %d); under the ground %.1f at most (%s %d)" % (
        PET, mu, len(track), frames, ["%.1f %s" % o for o in off[:4]], *worst, *sink), flush=True)
