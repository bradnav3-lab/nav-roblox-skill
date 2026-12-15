# curves.py: the chute's pipe curves (mouths, collector, plot pipes, the upper zones' mouths) in world studs, the same
# numbers the game's PlotRules module uses, so pipe meshes follow the ball's exact way. From Roll Up Animals.
# Reads config/economy.json `field` and config/world.json `zones`. Imported by pieces.py; `python3 art/world/curves.py`
# (with mathutils installed, or inside Blender) prints each curve's ends.
# Comments inside cite the reference game's build steps, BIBLE.md sections and CLAUDE.md rule numbers: they are its
# history, kept because they say why, not this game's numbering.
"""The chute's curves, as Shared/PlotRules draws them (build step 6, 2026-12-11), so the pipe meshes follow the exact way
the ball travels. The numbers are read from config/economy.json `field`; the plot numbers are PlotRules' (WIDTH, GAP,
FRONT_Z offset). Each pipe piece carries its two ends (attributes End1 and End2), and World.luau compares them with
PlotRules' curves when the server starts and warns if they differ. Runs in plain Python and in Blender.

Build step 22b (2026-12-12, the reference game's designer: "there is a horizontal pip covering the enterance of the pipe"): the collector
used to run along the cliff's foot with its top 19 studs up, across the lower half of every mouth's tunnel. It now
runs level with the mouths, 34 studs out from the field's front edge, and each mouth is a short straight pipe into its
side: from the field a mouth is a dark tunnel ending in the collector's dark inside, and each pipe meets the
collector as a real joint (its skins cut where they meet, a yellow collar on the seam: art/world/pieces.py pipe).
The collector is drawn a little wider than the ball's way (COLLECTOR_RO) and its middle 2.4 studs higher, so its floor
is under the mouths' floor and no joint is a tangent; the ball's way through it stays at the mouths' height."""
import json, math, os
from mathutils import Vector

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
F = json.load(open(os.path.join(ROOT, "config", "economy.json")))["field"]
W, L = F["width"], F["length"]
FRONT_Z = L/2
HOME_Y = -F["cliff"]
MOUTHS = F["chute_mouths"]
R = F["mouth_across"]/2
# PlotRules (src/shared/PlotRules.luau)
P_COUNT, P_WIDTH, P_GAP = 5, 72, 8
P_FRONT_Z = FRONT_Z+120
COLLECTOR_Z = FRONT_Z+34          # the collector's middle, out from the field's front edge (the mouths' necks run to it)
COLLECTOR_Y = R                    # the ball's way along it: level with the mouths
COLLECTOR_DRAW_Y = R+2.4           # the drawn collector's middle (its floor under the mouths' floor)
COLLECTOR_RO, COLLECTOR_RI = R+4.0, R+3.2   # the drawn collector's outside and inside
PIPE_END_Y = HOME_Y+R+24
PIPE_END_Z = P_FRONT_Z+2

def mouth_x(i): return (i-(MOUTHS+1)/2)*(W/MOUTHS)
def center_x(n): return (n-(P_COUNT+1)/2)*(P_WIDTH+P_GAP)
def branch_x(n): return center_x(n)*0.55
COLLECTOR_X0 = min(mouth_x(1), branch_x(1))-R-4
COLLECTOR_X1 = max(mouth_x(MOUTHS), branch_x(P_COUNT))+R+4

def bez(a, b, c, d, t):
    u = 1-t
    return tuple(a[k]*u*u*u+b[k]*3*u*u*t+c[k]*3*u*t*t+d[k]*t*t*t for k in range(3))
def mouth_curve(i):
    """straight and level from the mouth's lip into the collector's middle"""
    x = mouth_x(i); z0 = FRONT_Z+2; cz = COLLECTOR_Z; d = (cz-z0)/3
    return [(x, R, z0), (x, R, z0+d), (x, R, z0+2*d), (x, COLLECTOR_Y, cz)]
def plot_curve(n):
    sx, px = branch_x(n), center_x(n); k = (PIPE_END_Z-COLLECTOR_Z)*0.4
    return [(sx, COLLECTOR_Y, COLLECTOR_Z), (sx, COLLECTOR_Y, COLLECTOR_Z+k), (px, PIPE_END_Y, PIPE_END_Z-k), (px, PIPE_END_Y, PIPE_END_Z)]
def sample(c, steps):
    return [bez(*c, s/steps) for s in range(steps+1)]

# (build step 11a) the fields up the hill (config/world.json "zones", in zone order): each one's mouths go over its own
# cliff and down into the ground of the field below; the ride then jumps to the Farm's mouth (PlotRules.upperMouthCurve)
WZ = json.load(open(os.path.join(ROOT, "config", "world.json")))["zones"]
ZORDER = [z["id"] for z in json.load(open(os.path.join(ROOT, "config", "economy.json")))["zones"] if z["id"] in WZ]
def drop_of(zid):
    i = ZORDER.index(zid)
    return -HOME_Y if i == 0 else WZ[zid]["origin"][1]-WZ[ZORDER[i-1]]["origin"][1]
def upper_mouth_curve(zid, i):
    ox, oy, oz = WZ[zid]["origin"]; x = ox+mouth_x(i); z0 = oz+FRONT_Z+2; cz = oz+FRONT_Z+R+2; g = oy-drop_of(zid)
    return [(x, oy+R, z0), (x, oy+R, cz), (x, oy+R*0.2, cz), (x, g-R-2, cz)]
def upper_curves():
    out = {}
    for zi, zid in enumerate(ZORDER):
        if zi == 0: continue
        for i in range(1, MOUTHS+1): out["z%d_mouth%d" % (zi+1, i)] = sample(upper_mouth_curve(zid, i), 18)
    return out

def all_curves():
    out = {}
    for i in range(1, MOUTHS+1): out["mouth%d" % i] = sample(mouth_curve(i), 8)
    n = 28   # (fine: the joints are cut out of it)
    out["collector"] = [(COLLECTOR_X0+(COLLECTOR_X1-COLLECTOR_X0)*s/n, COLLECTOR_DRAW_Y, COLLECTOR_Z) for s in range(n+1)]
    for p in range(1, P_COUNT+1): out["plot%d" % p] = sample(plot_curve(p), 20)
    out.update(upper_curves())
    return out

def frames(pts):
    """a frame at each point (centre, tangent, u, v), carried along without twisting"""
    P = [Vector(p) for p in pts]; T = []
    for i in range(len(P)):
        a = P[max(0, i-1)]; b = P[min(len(P)-1, i+1)]; T.append((b-a).normalized())
    up = Vector((0, 1, 0)) if abs(T[0].y) < 0.9 else Vector((1, 0, 0))
    u = (up-T[0]*up.dot(T[0])).normalized(); out = []
    for i in range(len(P)):
        if i > 0:
            u = (u-T[i]*u.dot(T[i])).normalized()
        out.append((tuple(P[i]), T[i], u, T[i].cross(u).normalized()))
    return out

if __name__ == "__main__":
    for k, v in all_curves().items(): print(k, len(v), v[0], v[-1])
