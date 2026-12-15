# cannon_shot.py: renders the walk-in cannon at rest and fully swollen, side by side. An example of checking a piece
# that the game moves (its belly) before upload. From Roll Up Animals; it needs pieces.py's big_cannon,
# big_cannon_belly, CAN_SWELL, CAN_BELLY, can_at and can_tilt. Run: tools/one_blender.sh -P art/world/cannon_shot.py -- <out.png>
# Comments inside cite the reference game's build steps, BIBLE.md sections and CLAUDE.md rule numbers: they are its
# history, kept because they say why, not this game's numbering.
"""(build step 22c) A look at the cannon the player climbs into, put together as the game puts it: big_cannon with
its belly at the Belly point, at rest (left) and swollen as far as it goes (right). One small render (the name takes
tools/one_blender.sh's render lock):  tools/one_blender.sh -P art/world/cannon_shot.py -- <out.png>"""
import math, os, sys
import bpy
from mathutils import Matrix, Vector
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE); sys.path.insert(0, os.path.join(os.path.dirname(HERE), "kit"))
import studkit as K, pieces as P

out = os.path.abspath(sys.argv[sys.argv.index("--")+1])
K.reset(); allobs = []; mats = {}
for k, (dx, swell) in enumerate(((7.0, 1.0), (-7.0, P.CAN_SWELL))):
    base = P.PIECES["big_cannon"](); K.zfix(base)
    belly = P.PIECES["big_cannon_belly"]()
    M = Matrix.Translation(P.can_at((P.CAN_BELLY[0]+P.CAN_BELLY[1])/2)) @ Matrix.Rotation(P.can_tilt(), 4, "X") @ Matrix.Diagonal((swell, 1+(swell-1)*0.15, swell, 1))
    for m in belly.m.values(): m.v = [tuple(M @ Vector(v)) for v in m.v]
    for p in (base, belly):
        for m in p.m.values(): m.v = [(v[0]+dx, v[1], v[2]) for v in m.v]; m.name = f"{p.name}{k}_{m.name}"
        obs = K.to_blender(p, 1.0)
        for o in obs:
            tag = o.name.split(".")[0].rsplit("_", 1)[-1]
            mats[o.name.split(".")[0]] = tag
            if "Accent" in o.name:
                for poly in o.data.polygons: pass
        allobs += obs
K.preview(allobs, mats, out, 44.0, cam=(-0.95, 0.32, -0.62), res=(900, 560), look=(0, 6.0, 0))
print("SHOT", out, flush=True)
