# studkit.py: the mesh kit every world piece is built with in headless Blender: Mesh and Piece (box, bar, lathe, disc,
# torus, ball, extrude, hull, voxels), vertex-colour shading, FBX export, a preview material that draws the stud tile,
# and the z-fight finder and fixer. From Roll Up Animals (which copied it from Unbox An Animal). The preview reads the
# stud tile from art/kit/tex/stud_color.png and stud_normal.png. Imported, never run by itself.
# Comments inside cite the reference game's build steps, BIBLE.md sections and CLAUDE.md rule numbers: they are its
# history, kept because they say why, not this game's numbering.
"""The mesh kit every world piece is built with (headless Blender). Copied from Unbox An Animal's art/kit/studkit.py
(build step 6, 2026-12-11); changed: the preview's stud tile is read from art/kit/tex.

Studs: nothing is modeled. A piece is a vertex-coloured mesh that Roblox draws with one of the shared stud MaterialVariants
(Resurface's public stud tile, the same one the animals' textures are baked from), laid on from three axes in the piece's
own space, one tile per 1, 1/2 or 1/4 stud. So studs stay crisp at any size, cost no triangles and no textures of their own,
and line up with the bricks as long as a piece is built on the stud grid (`Piece.pad` keeps its box centred on the grid).
Shade (contact shadow in the corners, darker toward the foot) is painted into the vertex colours.

Coordinates: Roblox studs (x right, y up, z toward the viewer when the piece faces +z; a piece's FRONT is -z)."""
import math, os, random
import bpy
from mathutils import Vector, Matrix
from mathutils.bvhtree import BVHTree

TAU = math.tau
def rgb(s, k=1.0):
    if isinstance(s, (tuple, list)): return tuple(min(1, c*k) for c in s[:3])
    return tuple(min(1.0, int(s[i:i+2], 16)/255*k) for i in (1, 3, 5))
def mix(a, b, t): return tuple(x+(y-x)*t for x, y in zip(a, b))
def jitter(c, amt, rnd): k = 1+(rnd.random()-0.5)*2*amt; return tuple(max(0, min(1, x*k)) for x in c)

class Mesh:
    """one MeshPart: material tag, verts, faces with a colour per corner"""
    def __init__(s, name, mat="S4"):
        s.name, s.mat, s.v, s.f, s.c, s.uv, s.smooth, s.ao = name, mat, [], [], [], [], [], True
        s.alpha = None
    def face(s, pts, col, smooth=False):
        """pts anticlockwise seen from outside; col one colour or one per corner"""
        n = len(s.v); s.v += [tuple(p) for p in pts]; s.f.append(tuple(range(n, n+len(pts))))
        s.c.append([col]*len(pts) if not isinstance(col[0], (tuple, list)) else list(col)); s.smooth.append(smooth)
    def keep(s, idx):
        """only these faces (by number), and only the points they use"""
        n0 = len(s.f); f = [s.f[i] for i in idx]; s.c = [s.c[i] for i in idx]; s.smooth = [s.smooth[i] for i in idx]
        if len(s.uv) == n0: s.uv = [s.uv[i] for i in idx]
        new, v = {}, []
        for q in f:
            for i in q:
                if i not in new: new[i] = len(v); v.append(s.v[i])
        s.v, s.f = v, [tuple(new[i] for i in q) for q in f]

class Piece:
    def __init__(s, name): s.name, s.m, s.stack = name, {}, [Matrix.Identity(4)]
    def mesh(s, group, mat=None):
        if group not in s.m: s.m[group] = Mesh(group, mat or "S4")
        if mat: s.m[group].mat = mat
        return s.m[group]
    # transforms ---------------------------------------------------------------------------------------------------
    def push(s, t=(0, 0, 0), r=(0, 0, 0), k=1.0):
        M = Matrix.Translation(t) @ Matrix.Rotation(r[1], 4, "Y") @ Matrix.Rotation(r[0], 4, "X") @ Matrix.Rotation(r[2], 4, "Z") @ (Matrix.Diagonal((k, k, k, 1)) if not isinstance(k, (tuple, list)) else Matrix.Diagonal((*k, 1)))
        s.stack.append(s.stack[-1] @ M)
    def pop(s): s.stack.pop()
    def add(s, group, pts, col, smooth=False):
        M = s.stack[-1]; q = [M @ Vector(p) for p in pts]
        if M.determinant() < 0: q.reverse(); col = list(reversed(col)) if isinstance(col[0], (tuple, list)) else col
        s.mesh(group).face(q, col, smooth)
    # shapes -------------------------------------------------------------------------------------------------------
    def box(s, g, c, size, col, ch=0.0, div=1, skip=(), top=None, bot=None):
        """chamfered box; div = pieces per long face (for shade); top/bot = colour at the top / bottom (gradient)"""
        x, y, z = (d/2 for d in size); ch = min(ch, x*0.49, y*0.49, z*0.49); cx, cy, cz = c
        ct, cb = top or col, bot or col
        def C(p): return mix(cb, ct, (p[1]+y)/(2*y)) if (top or bot) else col
        def quad(pts): s.add(g, [(p[0]+cx, p[1]+cy, p[2]+cz) for p in pts], [C(p) for p in pts])
        axes = [("x", 1), ("x", -1), ("y", 1), ("y", -1), ("z", 1), ("z", -1)]
        for a, sg in axes:
            k = a+("+" if sg > 0 else "-")
            if k in skip: continue
            if a == "x": u, v, f = (0, 0, -1), (0, 1, 0), lambda p, q: (sg*x, q*(y-ch), -sg*p*(z-ch))
            elif a == "y": f = lambda p, q: (p*(x-ch), sg*y, -sg*q*(z-ch))
            else: f = lambda p, q: (sg*p*(x-ch), q*(y-ch), sg*z)
            dims = {"x": (z, y), "y": (x, z), "z": (x, y)}[a]
            nu = max(1, round(div*dims[0]/max(x, y, z))) if div > 1 else 1; nv = max(1, round(div*dims[1]/max(x, y, z))) if div > 1 else 1
            for i in range(nu):
                for j in range(nv):
                    p0, p1, q0, q1 = -1+2*i/nu, -1+2*(i+1)/nu, -1+2*j/nv, -1+2*(j+1)/nv
                    quad([f(p0, q0), f(p1, q0), f(p1, q1), f(p0, q1)])
        if ch <= 0: return
        X, Y, Z = x-ch, y-ch, z-ch
        for sy in (1, -1):
            for sz in (1, -1):
                q = [(-X, sy*y, sz*Z), (-X, sy*Y, sz*z), (X, sy*Y, sz*z), (X, sy*y, sz*Z)]; quad(q if sy*sz > 0 else q[::-1])
        for sx in (1, -1):
            for sz in (1, -1):
                q = [(sx*X, -Y, sz*z), (sx*x, -Y, sz*Z), (sx*x, Y, sz*Z), (sx*X, Y, sz*z)]; quad(q if sx*sz > 0 else q[::-1])
        for sx in (1, -1):
            for sy in (1, -1):
                q = [(sx*X, sy*y, -Z), (sx*X, sy*y, Z), (sx*x, sy*Y, Z), (sx*x, sy*Y, -Z)]; quad(q if sx*sy > 0 else q[::-1])
        for sx in (1, -1):
            for sy in (1, -1):
                for sz in (1, -1):
                    q = [(sx*X, sy*y, sz*Z), (sx*X, sy*Y, sz*z), (sx*x, sy*Y, sz*Z)]; quad(q if sx*sy*sz > 0 else q[::-1])
    def bar(s, g, a, b, w, h, col, ch=0.0, up=(0, 1, 0), div=1, skip=()):
        """a chamfered bar from a to b, w wide, h deep"""
        A, B = Vector(a), Vector(b); d = B-A; L = d.length; zc = d.normalized(); u = Vector(up)
        if abs(u.dot(zc)) > 0.98: u = Vector((1, 0, 0))
        xc = u.cross(zc).normalized(); yc = zc.cross(xc)
        M = Matrix((xc, yc, zc)).transposed().to_4x4(); M.translation = (A+B)/2
        s.stack.append(s.stack[-1] @ M); s.box(g, (0, 0, 0), (w, h, L), col, ch, div, skip); s.stack.pop()
    def lathe(s, g, prof, n, col, c=(0, 0, 0), smooth=False, cap0=True, cap1=True, colf=None, sweep=1.0, phase=0.0):
        """turn [(radius, y), ...] (bottom to top, or any order running anticlockwise seen from +z on the +x side) round y"""
        pts = lambda k, r, y: (c[0]+r*math.cos(TAU*sweep*k/n+phase), c[1]+y, c[2]-r*math.sin(TAU*sweep*k/n+phase))
        for i in range(len(prof)-1):
            (r0, y0), (r1, y1) = prof[i], prof[i+1]
            for k in range(n):
                q = [pts(k, r0, y0), pts(k+1, r0, y0), pts(k+1, r1, y1), pts(k, r1, y1)]
                cc = [colf(k, i), colf(k, i), colf(k, i+1), colf(k, i+1)] if colf else col
                if r0 < 1e-6: q = q[1:] if False else [q[0], q[2], q[3]]; cc = cc if not colf else [cc[0], cc[2], cc[3]]
                elif r1 < 1e-6: q = q[:3]; cc = cc if not colf else cc[:3]
                s.add(g, q, cc, smooth)
        if cap0 and prof[0][0] > 1e-6: s.add(g, [pts(k, *prof[0]) for k in range(n)][::-1], (colf(0, 0) if colf else col))
        if cap1 and prof[-1][0] > 1e-6: s.add(g, [pts(k, *prof[-1]) for k in range(n)], (colf(0, len(prof)-1) if colf else col))
    def disc(s, g, c, axis, r, h, n, col, ch=0.0, smooth=False):
        """a chamfered n-gon plate centred on c, standing on axis"""
        ax = {"x": (0, 0, -TAU/4), "y": (0, 0, 0), "z": (TAU/4, 0, 0), "-x": (0, 0, TAU/4), "-z": (-TAU/4, 0, 0), "-y": (TAU/2, 0, 0)}[axis]
        s.push(c, ax); p = [(r-ch, -h/2), (r, -h/2+ch), (r, h/2-ch), (r-ch, h/2)] if ch else [(r, -h/2), (r, h/2)]
        s.lathe(g, p, n, col, smooth=smooth); s.pop()
    def torus(s, g, c, axis, R, r, n, m, col, arc=1.0, phase=0.0, smooth=True, squash=(1, 1)):
        ax = {"x": (0, 0, -TAU/4), "y": (0, 0, 0), "z": (TAU/4, 0, 0), "-z": (-TAU/4, 0, 0)}[axis]; s.push(c, ax)
        def P(i, j):
            a = phase+TAU*arc*i/n; b = TAU*j/m; rr = R+r*math.cos(b); return (rr*math.cos(a)*squash[0], r*math.sin(b), -rr*math.sin(a)*squash[1])
        for i in range(n):
            for j in range(m): s.add(g, [P(i, j), P(i+1, j), P(i+1, j+1), P(i, j+1)], col, smooth)
        if arc < 1:
            s.add(g, [P(0, j) for j in range(m)][::-1] if False else [P(0, j) for j in range(m)], col); s.add(g, [P(n, j) for j in range(m)][::-1], col)
        s.pop()
    def ball(s, g, c, r, n, m, col, squash=(1, 1, 1), smooth=True, cut=-1.0):
        prof = [(r*math.sin(math.pi*k/m), -r*math.cos(math.pi*k/m)) for k in range(m+1) if -math.cos(math.pi*k/m) >= cut-1e-6]
        s.push(c, (0, 0, 0), squash); s.lathe(g, prof, n, col, smooth=smooth, cap0=cut > -0.99, cap1=False); s.pop()
    def extrude(s, g, poly, z0, z1, col, side=None):
        """flat polygon (x, y) anticlockwise seen from +z, between z0 and z1"""
        s.add(g, [(x, y, z1) for x, y in poly], col); s.add(g, [(x, y, z0) for x, y in reversed(poly)], col)
        n = len(poly)
        for i in range(n):
            (xa, ya), (xb, yb) = poly[i], poly[(i+1) % n]; s.add(g, [(xa, ya, z0), (xb, yb, z0), (xb, yb, z1), (xa, ya, z1)], side or col)
    def hull(s, g, pts, colf, smooth=False):
        import bmesh
        bm = bmesh.new(); [bm.verts.new(p) for p in pts]; bmesh.ops.convex_hull(bm, input=bm.verts); bm.normal_update()
        for f in bm.faces:
            q = [tuple(v.co) for v in f.verts]; s.add(g, q, [colf(p, tuple(f.normal)) for p in q], smooth)
        bm.free()
    def pixels(s, g, rows, cell, c, depth, col, gap=0.0):
        """a picture of '#' cells as raised blocks (runs merged), facing -z, centred on c"""
        H, W = len(rows), max(len(r) for r in rows)
        for j, r in enumerate(rows):
            i = 0
            while i < len(r):
                if r[i] == "#":
                    k = i
                    while k < len(r) and r[k] == "#": k += 1
                    w = (k-i)*cell; x = c[0]-((i+k)/2-W/2)*cell; y = c[1]+(H/2-j-0.5)*cell
                    s.box(g, (x, y, c[2]-depth/2), (w-gap, cell-gap, depth), col, skip=("z+",)); i = k
                else: i += 1
    def pad(s, grid):
        """specks at the corners of a grid-aligned cube, so every mesh of the piece has the same box, centred on the grid"""
        mx = 0
        for m in s.m.values():
            for v in m.v: mx = max(mx, abs(v[0]), abs(v[1]), abs(v[2]))
        E = math.ceil(mx/grid+1e-6)*grid
        for m in s.m.values():
            for sg in (1, -1): m.face([(sg*E, sg*E, sg*E), (sg*(E-.002), sg*E, sg*E), (sg*E, sg*E, sg*(E-.002))], (0.5, 0.5, 0.5))
        return E

# shade ------------------------------------------------------------------------------------------------------------------
def shade(piece, reach=None, strength=0.5, foot=0.0, rays=26, groups=None):
    """paint contact shadow into the corner colours; foot darkens toward the bottom"""
    V, F = [], []
    for m in piece.m.values():
        if not m.ao: continue
        n = len(V); V += m.v; F += [tuple(i+n for i in f) for f in m.f]
    tree = BVHTree.FromPolygons([Vector(v) for v in V], F)
    ys = [v[1] for v in V]; y0, y1 = min(ys), max(ys); reach = reach or (y1-y0)*0.28
    rnd = random.Random(5); D = []
    while len(D) < rays:
        d = Vector((rnd.gauss(0, 1), rnd.gauss(0, 1), rnd.gauss(0, 1))).normalized(); D.append(d)
    cache = {}
    for m in piece.m.values():
        if groups and m.name not in groups: continue
        if not m.ao: continue
        for fi, f in enumerate(m.f):
            p = [Vector(m.v[i]) for i in f]; nrm = Vector((0, 0, 0))
            for i in range(len(p)): nrm += (p[i]-p[0]).cross(p[(i+1) % len(p)]-p[0])
            if nrm.length < 1e-9: continue
            nrm.normalize(); mid = sum(p, Vector())/len(p); cols = []
            for i, q in enumerate(p):
                key = (round(q.x, 3), round(q.y, 3), round(q.z, 3), round(nrm.x, 1), round(nrm.y, 1), round(nrm.z, 1))
                if key not in cache:
                    o = q.lerp(mid, 0.04)+nrm*0.004*max(1, reach); hit = 0.0; tot = 0.0
                    for d in D:
                        e = d if d.dot(nrm) > 0 else -d; w = e.dot(nrm); tot += w
                        r = tree.ray_cast(o, e, reach)
                        if r[0] is not None: hit += w*(1-r[3]/reach*0.7)
                    cache[key] = hit/tot
                k = 1-strength*min(1, cache[key]*1.25)
                if foot: k *= 1-foot*(1-min(1, max(0, (q.y-y0)/max(y1-y0, 1e-6)))) 
                cols.append(tuple(c*k for c in m.c[fi][i][:3])+tuple(m.c[fi][i][3:]))
            m.c[fi] = cols

# out --------------------------------------------------------------------------------------------------------------------
B = lambda p: (-p[0], p[2], p[1])        # Roblox -> Blender
def to_blender(piece, scale=1.0, stud_preview=True):
    obs = []
    for m in piece.m.values():
        me = bpy.data.meshes.new(m.name)
        # weld identical corners of smooth faces so they shade round
        key, vv, remap = {}, [], []
        for i, v in enumerate(m.v): remap.append(None)
        for fi, f in enumerate(m.f):
            for i in f:
                k = (round(m.v[i][0], 4), round(m.v[i][1], 4), round(m.v[i][2], 4)) if m.smooth[fi] else ("f", i)
                if k not in key: key[k] = len(vv); vv.append(m.v[i])
                remap[i] = key[k]
        me.from_pydata([tuple(c*scale for c in B(p)) for p in vv], [], [tuple(remap[i] for i in f) for f in m.f])
        ca = me.color_attributes.new("Col", "BYTE_COLOR", "CORNER"); flat = []
        for f in m.c:
            for c in f: flat += list(c[:3])+[c[3] if len(c) > 3 else 1.0]
        ca.data.foreach_set("color_srgb", flat); me.color_attributes.active_color = ca
        me.uv_layers.new(name="UVMap")
        for p, sm in zip(me.polygons, m.smooth): p.use_smooth = sm
        ob = bpy.data.objects.new(m.name, me); bpy.context.scene.collection.objects.link(ob); obs.append(ob)
    return obs
def tris(piece): return {m.name: sum(len(f)-2 for f in m.f) for m in piece.m.values()}
def export_fbx(path, pieces_objs):
    bpy.ops.object.select_all(action="DESELECT")
    for o in pieces_objs: o.select_set(True)
    bpy.context.view_layer.objects.active = pieces_objs[0]
    bpy.ops.export_scene.fbx(filepath=path, use_selection=True, object_types={"MESH"}, bake_anim=False, mesh_smooth_type="OFF", use_tspace=False,
        colors_type="SRGB", apply_unit_scale=True, apply_scale_options="FBX_SCALE_NONE")
def reset(): bpy.ops.wm.read_factory_settings(use_empty=True)

# a quick look -------------------------------------------------------------------------------------------------------------
TEX = os.path.join(os.path.dirname(os.path.abspath(__file__)), "tex")  # (Roll Up Animals: the stud tile copied in step 5a)
def preview_material(tag, tile):
    m = bpy.data.materials.new(tag); m.use_nodes = True; nt = m.node_tree; b = nt.nodes["Principled BSDF"]
    at = nt.nodes.new("ShaderNodeAttribute"); at.attribute_name = "Col"
    if tag.startswith("Neon"):
        nt.links.new(at.outputs["Color"], b.inputs["Emission Color"]); b.inputs["Emission Strength"].default_value = 2.2; nt.links.new(at.outputs["Color"], b.inputs["Base Color"]); return m
    tc = nt.nodes.new("ShaderNodeTexCoord"); mp = nt.nodes.new("ShaderNodeMapping"); mp.inputs["Scale"].default_value = (1/tile,)*3
    nt.links.new(tc.outputs["Object"], mp.inputs["Vector"])
    ti = nt.nodes.new("ShaderNodeTexImage"); ti.image = bpy.data.images.load(os.path.join(TEX, "stud_color.png"), check_existing=True); ti.projection = "BOX"
    tn = nt.nodes.new("ShaderNodeTexImage"); tn.image = bpy.data.images.load(os.path.join(TEX, "stud_normal.png"), check_existing=True); tn.image.colorspace_settings.name = "Non-Color"; tn.projection = "BOX"
    for t in (ti, tn): nt.links.new(mp.outputs["Vector"], t.inputs["Vector"])
    mx = nt.nodes.new("ShaderNodeMix"); mx.data_type = "RGBA"; mx.blend_type = "MULTIPLY"; mx.inputs["Factor"].default_value = 1
    nt.links.new(at.outputs["Color"], mx.inputs["A"]); nt.links.new(ti.outputs["Color"], mx.inputs["B"]); nt.links.new(mx.outputs["Result"], b.inputs["Base Color"])
    bw = nt.nodes.new("ShaderNodeSeparateColor"); nt.links.new(tn.outputs["Color"], bw.inputs["Color"])
    bp = nt.nodes.new("ShaderNodeBump"); bp.inputs["Strength"].default_value = 0.35; bp.inputs["Distance"].default_value = tile*0.25
    ad = nt.nodes.new("ShaderNodeMath"); ad.operation = "ADD"; nt.links.new(bw.outputs["Red"], ad.inputs[0]); nt.links.new(bw.outputs["Green"], ad.inputs[1]); nt.links.new(ad.outputs[0], bp.inputs["Height"])
    nt.links.new(bp.outputs["Normal"], b.inputs["Normal"])
    b.inputs["Roughness"].default_value = 0.28 if "M" in tag else 0.45; b.inputs["Metallic"].default_value = 0.85 if "M" in tag else 0.0
    return m
def preview(objs, mats, out, size, cam=(1.5, 0.9, -2.2), res=(700, 700), look=None, ground=True, sun=3.2):
    sc = bpy.context.scene; sc.render.engine = "BLENDER_EEVEE"; sc.render.resolution_x, sc.render.resolution_y = res; sc.view_settings.view_transform = "Standard"
    w = bpy.data.worlds.new("Sky"); sc.world = w; w.use_nodes = True; w.node_tree.nodes["Background"].inputs[0].default_value = (0.50, 0.68, 0.88, 1); w.node_tree.nodes["Background"].inputs[1].default_value = 0.75
    s = bpy.data.objects.new("Sun", bpy.data.lights.new("Sun", "SUN")); sc.collection.objects.link(s); s.rotation_euler = (0.75, 0.12, 2.5); s.data.energy = sun; s.data.angle = 0.05
    c = bpy.data.objects.new("Cam", bpy.data.cameras.new("Cam")); sc.collection.objects.link(c); sc.camera = c; c.data.lens = 48
    L = Vector(B(look or (0, size*0.48, 0))); P = L+Vector(B(tuple(v*size for v in cam))); c.location = P; c.rotation_euler = (L-P).to_track_quat("-Z", "Y").to_euler()
    TILE = {"S1": 1.0, "S2": 0.5, "S4": 0.25, "M1": 1.0, "M2": 0.5, "M4": 0.25}
    cache = {}
    for o in objs:
        t = mats.get(o.name.split(".")[0], "S4")
        if t not in cache: cache[t] = preview_material(t, TILE.get(t.replace("G", "S").replace("C", "S"), 0.25))
        o.data.materials.clear(); o.data.materials.append(cache[t])
    if ground:
        me = bpy.data.meshes.new("Ground"); g = size*6; me.from_pydata([(-g, -g, -0.01), (g, -g, -0.01), (g, g, -0.01), (-g, g, -0.01)], [], [(0, 1, 2, 3)]); o = bpy.data.objects.new("Ground", me); sc.collection.objects.link(o)
        m = bpy.data.materials.new("G"); m.use_nodes = True; m.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (0.72, 0.56, 0.31, 1); me.materials.append(m)
    sc.render.filepath = out; bpy.ops.render.render(write_still=True)

# bricks: solid shapes made of little cubes, only their skin kept, faces merged -----------------------------------------------
def voxels(piece, g, solid, colf, cell=1.0, origin=(0, 0, 0), ao=0.42, merge=True):
    """solid: set of (i, j, k); colf(x, y, z, normal) -> colour at a corner (gradient). Corners shade by their neighbours."""
    S = solid; ox, oy, oz = origin
    DIRS = [((1, 0, 0), (0, 0, -1), (0, 1, 0)), ((-1, 0, 0), (0, 0, 1), (0, 1, 0)), ((0, 1, 0), (1, 0, 0), (0, 0, -1)), ((0, -1, 0), (1, 0, 0), (0, 0, 1)), ((0, 0, 1), (1, 0, 0), (0, 1, 0)), ((0, 0, -1), (-1, 0, 0), (0, 1, 0))]
    for n, u, v in DIRS:
        faces = {}
        for c in S:
            if (c[0]+n[0], c[1]+n[1], c[2]+n[2]) in S: continue
            a = []
            for su, sv in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
                f = lambda du, dv: (c[0]+n[0]+u[0]*du+v[0]*dv, c[1]+n[1]+u[1]*du+v[1]*dv, c[2]+n[2]+u[2]*du+v[2]*dv) in S
                s1, s2, cc = f(su, 0), f(0, sv), f(su, sv); a.append(3 if (s1 and s2) else int(s1)+int(s2)+int(cc))
            d = c[0]*n[0]+c[1]*n[1]+c[2]*n[2]; pu = c[0]*u[0]+c[1]*u[1]+c[2]*u[2]; pv = c[0]*v[0]+c[1]*v[1]+c[2]*v[2]
            faces[(d, pu, pv)] = tuple(a)
        done = set()
        for key in sorted(faces):
            if key in done: continue
            d, pu, pv = key; a = faces[key]; w = h = 1
            if merge and a == (0, 0, 0, 0):
                while w < 8 and faces.get((d, pu+w, pv)) == a and (d, pu+w, pv) not in done: w += 1
                while h < 4 and all(faces.get((d, pu+i, pv+h)) == a and (d, pu+i, pv+h) not in done for i in range(w)): h += 1
            for i in range(w):
                for j in range(h): done.add((d, pu+i, pv+j))
            def corner(su, sv):
                du, dv = (pu+(w-1 if su > 0 else 0)+0.5*su), (pv+(h-1 if sv > 0 else 0)+0.5*sv)
                return tuple((n[k]*(d+0.5)+u[k]*du+v[k]*dv)*cell+(ox, oy, oz)[k] for k in range(3))
            q = [corner(*s) for s in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
            col = [tuple(x*(1-ao*aa/3) for x in colf(*p, n)) for p, aa in zip(q, a)]
            if a[0]+a[2] > a[1]+a[3]: q, col = q[1:]+q[:1], col[1:]+col[:1]
            piece.add(g, q, col)
def blob(rx, ry, rz, seed, bump=0.18, freq=0.35, flat=None):
    """a lumpy ball of unit cubes"""
    from mathutils import noise
    out = set()
    R = int(max(rx, ry, rz)*(1+bump))+2
    for i in range(-R, R+1):
        for j in range(-R, R+1):
            if flat is not None and j < flat: continue
            for k in range(-R, R+1):
                d = math.sqrt((i/rx)**2+(j/ry)**2+(k/rz)**2)
                if d < 1+bump*noise.noise(Vector((i*freq+seed*7.1, j*freq+seed*3.3, k*freq))): out.add((i, j, k))
    return out

# z-fighting ----------------------------------------------------------------------------------------------------------------
def _clip(poly, a, b):
    out = []; n = len(poly)
    for i in range(n):
        p, q = poly[i], poly[(i+1) % n]; sp = (b[0]-a[0])*(p[1]-a[1])-(b[1]-a[1])*(p[0]-a[0]); sq = (b[0]-a[0])*(q[1]-a[1])-(b[1]-a[1])*(q[0]-a[0])
        if sp >= 0: out.append(p)
        if (sp > 0 > sq) or (sp < 0 < sq): t = sp/(sp-sq); out.append((p[0]+t*(q[0]-p[0]), p[1]+t*(q[1]-p[1])))
    return out
def _area(poly): return 0.5*sum(poly[i][0]*poly[(i+1) % len(poly)][1]-poly[(i+1) % len(poly)][0]*poly[i][1] for i in range(len(poly))) if len(poly) > 2 else 0.0
def overlap(A, B):
    c = A
    for i in range(len(B)):
        c = _clip(c, B[i], B[(i+1) % len(B)])
        if len(c) < 3: return 0.0
    return abs(_area(c))
def faces_of(piece):
    out = []
    for m in piece.m.values():
        for fi, f in enumerate(m.f):
            p = [Vector(m.v[i]) for i in f]; n = Vector((0, 0, 0))
            for i in range(1, len(p)-1): n += (p[i]-p[0]).cross(p[i+1]-p[0])
            if n.length < 1e-5: continue
            out.append((m, fi, n.normalized(), p))
    return out
def zfights(F, eps=0.014, min_area=0.004):
    """pairs of faces that lie in one plane, look the same way and overlap: the ones that would flicker"""
    buckets = {}
    for idx, (m, fi, n, p) in enumerate(F):
        d = n.dot(p[0]); buckets.setdefault((round(n.x*40), round(n.y*40), round(n.z*40), math.floor(d/0.05)), []).append(idx)
    ext = {}
    def planar(idx):
        if idx not in ext:
            m, fi, n, p = F[idx]; u = Vector((0, 1, 0)) if abs(n.y) < 0.9 else Vector((1, 0, 0)); a = u.cross(n).normalized(); b = n.cross(a); q = [(v.dot(a), v.dot(b)) for v in p]
            ext[idx] = (q, min(x for x, _ in q), max(x for x, _ in q), min(y for _, y in q), max(y for _, y in q), n.dot(p[0]))
        return ext[idx]
    out = []
    for key, L in buckets.items():
        near = L+buckets.get((key[0], key[1], key[2], key[3]+1), [])
        for i, a in enumerate(L):
            A = planar(a)
            for b in near[i+1:]:
                B_ = planar(b)
                if abs(A[5]-B_[5]) > eps or A[1] >= B_[2]-1e-4 or B_[1] >= A[2]-1e-4 or A[3] >= B_[4]-1e-4 or B_[3] >= A[4]-1e-4: continue
                if F[a][2].dot(F[b][2]) < 0.9985: continue
                # both in A's own plane axes (the normals agree to a hair)
                if overlap(A[0], B_[0]) > min_area: out.append((a, b))
    return out
def zfix(piece, push=0.03, rounds=14):
    """push one of each pair back by a hair until nothing in the piece shares a plane with something over it; returns (found, left)"""
    found = 0
    for _ in range(rounds):
        F = faces_of(piece); pairs = zfights(F)
        if not pairs: return found, 0
        found += len(pairs); level = {}
        for a, b in pairs: level[b] = max(level.get(b, 0), level.get(a, 0)+1)
        for idx, lv in level.items():
            m, fi, n, p = F[idx]
            for i in m.f[fi]: v = Vector(m.v[i])-n*(push*min(lv, 3)); m.v[i] = tuple(v)
    return found, len(zfights(faces_of(piece)))
