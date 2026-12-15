"""The phoenix's contact-sheet pose (form_sheet.py): wings raised mid-beat and spread, primaries fanned, tail plumes
trailing with a little droop, beak open. Same rule as the game: each bone's armature-space matrix is M @ T(rest)."""
import math

from mathutils import Matrix, Vector


def T(v):
    return Matrix.Translation(v)


def pose(rig, meta, R, frame, apply_pose, blender):
    M = {"body": Matrix.Identity(4)}
    G = {"body": M["body"] @ T(R["body"])}
    for tag, side in (("L", 1), ("R", -1)):
        p1, p2, p3, p4 = (R[f"w{tag}{k}"] for k in (1, 2, 3, 4))
        e1, sweep, f2, f3, e3, spread = math.radians(22), math.radians(-6), math.radians(8), math.radians(10), \
            math.radians(-8), math.radians(6)
        m1 = M["body"] @ T(p1) @ Matrix.Rotation(-e1 * side, 4, "Y") @ Matrix.Rotation(sweep * side, 4, "Z") @ T(-p1)
        m2 = m1 @ T(p2) @ Matrix.Rotation(f2 * side, 4, "Z") @ T(-p2)
        m3 = m2 @ T(p3) @ Matrix.Rotation(f3 * side, 4, "Z") @ Matrix.Rotation(-e3 * side, 4, "Y") @ T(-p3)
        m4 = m3 @ T(p4) @ Matrix.Rotation(spread * side, 4, "Z") @ T(-p4)
        for k, m in zip((1, 2, 3, 4), (m1, m2, m3, m4)):
            G[f"w{tag}{k}"] = m @ T(R[f"w{tag}{k}"])
    for b, p in R.items():
        if b.startswith("tp"):
            k, j = b[2:].split("_")
            droop = math.radians(4) * int(j)
            G[b] = T(R[f"tp{k}_1"]) @ Matrix.Rotation(-droop, 4, "X") @ T(-R[f"tp{k}_1"]) @ T(p)
        elif b in ("neck1", "neck2", "neck3", "head", "crest1", "crest2", "tail") or b.startswith("leg"):
            G[b] = T(p)
    G["beak"] = T(R["beak"]) @ Matrix.Rotation(0.3, 4, "X")
    apply_pose(rig, R, G)
    return [], G
