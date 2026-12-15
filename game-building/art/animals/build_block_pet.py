# Skill copy: The block builder: one spec in, one skinned, studded, clipped animal out (GLB, .blend, textures).
# From Roll Up Animals (its animal pipeline began in Unbox An Animal, which took it from Steal a Ride).
# Run: PET=<id> tools/one_blender.sh -P art/animals/build_block_pet.py   (or art/animals/make.sh <id>)
# Comments below cite the reference game's own BIBLE.md, CLAUDE.md, docs and build steps; the rules they stand
# for are in this skill's manual/14-models-block.md, 15-models-meshy.md and 16-studs-color-texture.md.
"""Roll Up Animals' block builder: the herd animals (Common to Epic) to Unbox An Animal's block standard (its
Penguin), copied from that game's art/pets/build_block_pet.py on 2026-12-11 and changed here. One spec in, one finished
animal out, nothing sculpted by hand:

  art/animals/specs/<id>.json   bricks on a 1/4-stud grid, grouped into rigid parts with a joint each
  art/animals/<id>/anims.py     its clips (Idle, Idle 2, Walk, Stuck, Reveal), written against the Pose below

  PET=chick tools/one_blender.sh -P art/animals/build_block_pet.py
  env: PET (spec id), RES (texture size; default the spec's "res", else 512), RELIEF (stud height in the normal
  map, default 2.0), OUT_DIR (write somewhere other than art/animals/<id>/out)

What changed from Unbox's (BIBLE.md section 9, "colour by palette grid"): colour no longer comes straight from vertex
colours. Every face is laid on one strip of a palette (a small grid picture, one strip a colour, or a gradient where
the spec asks for one), on a second UV map named "Palette", the way the PaletteGrid add-on lays faces on strips. The
palette is written as out/<id>_palette.png and out/<id>_palette.json. Then the palette colour and the stud tile are
baked together into the one final texture on the normal unwrap ("UVMap"), which is all Roblox sees. The .blend keeps
the Palette map, so the add-on can open and adjust it by hand. Also new: a Stuck clip (riding on a ball), the
triangle budget by rarity (BIBLE.md 9: 350, 500, 800, 1,200), and the height checked against the rarity's height.

Every animal blinks (the reference game's designer, 2026-11-30: "Yes, everything blinks"): each eye in the spec has a lid, a flat plate in the
fur's own color with a dark line across it, that rests inside the head and slides down over the eye for a few frames.
Idle and Walk are written out several times over in their clip so it does not blink on every bounce. A giant (the four
Legendary-and-rarer block animals; the reference game's designer: "same feel just bigger with the smaller stud pattern") is the same build
with "studs": 2 in its spec; "glow" in a spec writes out/<id>_glow.png, the emissive mask of the colors that shine.

What it does: fills the spec's boxes into bricks; skins each part with only the faces you can see, merged into as
few rectangles as possible; gives every part one bone at its joint (a part never bends: the solid-toy movement of the
reference video); bakes Steal a Ride's 1/4-stud tile over it, which lands exactly one stud on every brick face
because the bricks sit on the same grid; adds the spec's decals (flat marks smaller than a brick); writes the clips; exports art/animals/<id>/out/<id>.glb and .blend.
Nothing here uploads anything."""
import json
import math
import os
import sys

import bmesh
import bpy
from mathutils import Quaternion, Vector

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from blockops import fill  # noqa: E402
ROOT = os.path.normpath(os.path.join(HERE, "..", ".."))
TEX = os.path.join(ROOT, "art", "kit", "tex")
PET = os.environ.get("PET", "chick")
RELIEF = float(os.environ.get("RELIEF", "2.0"))
SPEC = json.load(open(os.path.join(HERE, "specs", PET + ".json")))
RES = int(os.environ.get("RES", SPEC.get("res", 512)))
OUT = os.environ.get("OUT_DIR") or os.path.join(HERE, PET, "out")
os.makedirs(OUT, exist_ok=True)
B = float(SPEC["brick"])                    # studs a brick; 1 Blender unit = 1 stud
STUDS = int(SPEC.get("studs", 1))           # studs along a brick's edge
FPS = 30

bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene
sc.render.fps = FPS


def rgb(h):
    h = h.lstrip("#")
    c = [int(h[i:i + 2], 16) / 255.0 for i in (0, 2, 4)]
    return tuple(x / 12.92 if x <= 0.04045 else ((x + 0.055) / 1.055) ** 2.4 for x in c)      # sRGB -> linear


COL = {k: rgb(v) for k, v in SPEC["colors"].items()}
PARTS = list(SPEC["parts"])
PARENT = {n: SPEC["parts"][n]["parent"] for n in PARTS}
ROOTP = next(n for n in PARTS if PARENT[n] is None)
J = {n: Vector(SPEC["parts"][n]["joint"]) * B for n in PARTS}
ORDER = []
while len(ORDER) < len(PARTS):              # parents before children
    for n in PARTS:
        if n not in ORDER and (PARENT[n] is None or PARENT[n] in ORDER):
            ORDER.append(n)

# ------------------------------------------------------------------ bricks
vox = fill(SPEC["bricks"])                  # (x, y, z) -> (part, color); art/animals/blockops.py

me = bpy.data.meshes.new(SPEC["name"])
ob = bpy.data.objects.new(SPEC["name"] + "Mesh", me)
sc.collection.objects.link(ob)
for n in PARTS:
    ob.vertex_groups.new(name=n)
bm = bmesh.new()
dl = bm.verts.layers.deform.verify()
cl = bm.loops.layers.float_color.new("col")
DIRS = [(0, 1), (0, -1), (1, 1), (1, -1), (2, 1), (2, -1)]
FACEKEY = []                                 # each face's colour, in the order the faces are made: (name, linear rgb)
BOXC = {n: [None, None] for n in PARTS}      # each part's bounding box, for the ground
for (x, y, z), (p, _) in vox.items():
    lo, hi = BOXC[p]
    BOXC[p] = [Vector((min(x, lo.x), min(y, lo.y), min(z, lo.z))) if lo else Vector((x, y, z)),
               Vector((max(x + 1, hi.x), max(y + 1, hi.y), max(z + 1, hi.z))) if hi else Vector((x + 1, y + 1, z + 1))]
for pi, part in enumerate(PARTS):
    mine = {k: v[1] for k, v in vox.items() if v[0] == part}
    for ax, sg in DIRS:
        ua, va = [a for a in range(3) if a != ax]
        layers = {}
        for k, color in mine.items():
            nb = list(k)
            nb[ax] += sg
            if tuple(nb) in mine:
                continue                     # hidden inside its own part
            layers.setdefault(k[ax], {})[(k[ua], k[va])] = color
        for lay, cells in layers.items():
            left = dict(cells)
            for (u, v) in sorted(cells):     # merge same-colored neighbours into the biggest rectangles
                if (u, v) not in left:
                    continue
                color = left[(u, v)]
                w = 1
                while left.get((u + w, v)) == color:
                    w += 1
                h = 1
                while all(left.get((u + i, v + h)) == color for i in range(w)):
                    h += 1
                for i in range(w):
                    for j in range(h):
                        del left[(u + i, v + j)]
                plane = lay + (1 if sg > 0 else 0)
                quad = []
                for du, dv in ((0, 0), (w, 0), (w, h), (0, h)):
                    co = [0, 0, 0]
                    co[ax], co[ua], co[va] = plane, u + du, v + dv
                    vert = bm.verts.new(Vector(co) * B)
                    vert[dl][pi] = 1.0
                    quad.append(vert)
                f = bm.faces.new(quad)
                f.normal_update()
                want = [0, 0, 0]
                want[ax] = sg
                if f.normal.dot(Vector(want)) < 0:
                    f.normal_flip()
                f.smooth = False
                FACEKEY.append((color, COL[color]))
                for l in f.loops:
                    l[cl] = (*COL[color], 1.0)
for d in SPEC.get("decals", []):              # flat marks smaller than a brick (the shine in an eye), a hair off the face
    ax = "xyz".index(d["plane"])
    ua, va = [a for a in range(3) if a != ax]
    u0, v0, u1, v1 = d["rect"]
    quad = []
    for u, v in ((u0, v0), (u1, v0), (u1, v1), (u0, v1)):
        co = [0.0, 0.0, 0.0]
        co[ax], co[ua], co[va] = d["at"] + 0.04 * d["side"], u, v
        vert = bm.verts.new(Vector(co) * B)
        vert[dl][PARTS.index(d["part"])] = 1.0
        quad.append(vert)
    f = bm.faces.new(quad)
    f.normal_update()
    want = [0, 0, 0]
    want[ax] = d["side"]
    if f.normal.dot(Vector(want)) < 0:
        f.normal_flip()
    f.smooth = False
    FACEKEY.append((d["color"], COL[d["color"]]))
    for l in f.loops:
        l[cl] = (*COL[d["color"]], 1.0)
# ------------------------------------------------------------------ a lid for each eye
LIDS = []                                    # {name, part, joint, out, up}: out / up are shifts in studs
for e in SPEC.get("eyes", []):
    ax = "xyz".index(e["plane"])
    ua = 1 if ax == 0 else 0
    u0, v0, u1, v1 = [int(round(v)) for v in e["rect"]]
    lay = e["at"] if e["side"] < 0 else e["at"] - 1
    cells = [(lay, u, v) if ax == 0 else (u, lay, v) for u in range(u0, u1) for v in range(v0, v1)]
    if any(vox.get(k, (None,))[0] != e["part"] for k in cells):
        print("NO LID: %s eye %s is not whole bricks" % (e["part"], e["rect"]))   # nothing to hide behind (the kangaroo's joey)
        continue
    around = {}
    for u in range(u0 - 1, u1 + 1):
        for v in range(v0 - 1, v1 + 2):
            if u0 <= u < u1 and v0 <= v < v1:
                continue
            k = [0, 0, 0]
            k[ax], k[ua], k[2] = lay, u, v
            got = vox.get(tuple(k))
            if got and got[0] == e["part"] and got[1] not in ("eye", "pink", "shine"):
                around[got[1]] = around.get(got[1], 0) + (4 if v >= v1 else 1)     # what is over the eye counts most
    fur = COL[SPEC["lid"]] if SPEC.get("lid") else COL[max(around, key=around.get)] if around else (0.5, 0.5, 0.5)
    dark = 0.2126 * fur[0] + 0.7152 * fur[1] + 0.0722 * fur[2] < 0.035
    lash = tuple(0.16 + 0.6 * c for c in fur) if dark else tuple(0.10 * c for c in fur)
    name = "Lid%d" % len(LIDS)
    ob.vertex_groups.new(name=name)
    gi = ob.vertex_groups[name].index
    z_lash = v0 + 0.30 * (v1 - v0)
    for a, b, color in ((v0 - 0.03, z_lash, tuple(min(1.0, c * 0.86) for c in fur)), (z_lash, z_lash + max(0.22, 0.13 * (v1 - v0)), lash),
                        (z_lash + max(0.22, 0.13 * (v1 - v0)), v1 + 0.03, tuple(min(1.0, c * 0.93) for c in fur))):
        quad = []
        for u, v in ((u0 - 0.03, a), (u1 + 0.03, a), (u1 + 0.03, b), (u0 - 0.03, b)):
            co = [0.0, 0.0, 0.0]
            co[ax], co[ua], co[2] = e["at"] - 0.45 * e["side"], u, v
            vert = bm.verts.new(Vector(co) * B)
            vert[dl][gi] = 1.0
            quad.append(vert)
        f = bm.faces.new(quad)
        f.normal_update()
        want = [0, 0, 0]
        want[ax] = e["side"]
        if f.normal.dot(Vector(want)) < 0:
            f.normal_flip()
        f.smooth = False
        FACEKEY.append((None, tuple(color)))
        for l in f.loops:
            l[cl] = (*color, 1.0)
    way = [0.0, 0.0, 0.0]
    way[ax] = e["side"]
    mid = [0.0, 0.0, 0.0]
    mid[ax], mid[ua], mid[2] = e["at"], (u0 + u1) / 2.0, (v0 + v1) / 2.0
    room = 0                                 # how far up the face goes over the eye: the lid never stands above the head
    while room < (v1 - v0):
        k = [0, 0, 0]
        k[ax], k[ua], k[2] = lay, u0, v1 + room
        if tuple(k) not in vox or vox[tuple(k)][0] != e["part"]:
            break
        room += 1
    LIDS.append({"name": name, "part": e["part"], "joint": Vector(mid) * B, "way": Vector(way) * 0.56 * B, "up": Vector((0, 0, 1)) * min(v1 - v0, room + 0.4) * B})
bm.to_mesh(me)
bm.free()
me.calc_loop_triangles()
TRIS, VERTS = len(me.loop_triangles), len(me.vertices)

# ------------------------------------------------------------------ one bone a part, all upright
ad = bpy.data.armatures.new(SPEC["name"])
arm = bpy.data.objects.new(SPEC["name"], ad)
sc.collection.objects.link(arm)
bpy.context.view_layer.objects.active = arm
bpy.ops.object.mode_set(mode="EDIT")
for n in PARTS:
    eb = ad.edit_bones.new(n)
    eb.head = J[n]
    eb.tail = J[n] + Vector((0, 0, 0.4))
    eb.roll = 0.0
for n in PARTS:
    if PARENT[n]:
        ad.edit_bones[n].parent = ad.edit_bones[PARENT[n]]
for e in LIDS:
    eb = ad.edit_bones.new(e["name"])
    eb.head = e["joint"]
    eb.tail = e["joint"] + Vector((0, 0, 0.2))
    eb.roll = 0.0
    eb.parent = ad.edit_bones[e["part"]]
bpy.ops.object.mode_set(mode="OBJECT")
ob.parent = arm
ob.modifiers.new("Armature", "ARMATURE").object = arm

# ------------------------------------------------------------------ bake: brick color x 1/4-stud tile, on the grid
bpy.context.view_layer.objects.active = ob
for o in bpy.data.objects:
    o.select_set(o is ob)
ad.pose_position = "REST"
me.uv_layers.new(name="UVMap")
bpy.ops.object.mode_set(mode="EDIT")
bpy.ops.mesh.select_all(action="SELECT")
bpy.ops.uv.smart_project(angle_limit=1.15, island_margin=0.01, area_weight=0.0, scale_to_bounds=True)
bpy.ops.object.mode_set(mode="OBJECT")
assert len(FACEKEY) == len(me.polygons), (len(FACEKEY), len(me.polygons))
exec(compile(open(os.path.join(HERE, "palette.py")).read(), "palette.py", "exec"))
PAL_IMG, PAL_INFO = build_palette(me, FACEKEY, SPEC, COL, OUT, PET)
me.uv_layers.active = me.uv_layers["UVMap"]     # the bake writes onto the normal unwrap
cm = bpy.data.images.load(os.path.join(TEX, "stud_color.png"))
nm_img = bpy.data.images.load(os.path.join(TEX, "stud_normal.png"))
nm_img.colorspace_settings.name = "Non-Color"
mat = bpy.data.materials.new("StudBake")
mat.use_nodes = True
N, L = mat.node_tree.nodes, mat.node_tree.links
bsdf = N["Principled BSDF"]


def node(kind, **props):
    n = N.new(kind)
    for k, v in props.items():
        setattr(n, k, v)
    return n


def fmath(op, a, b=None):
    n = node("ShaderNodeMath", operation=op)
    for i, x in enumerate((a, b)):
        if x is None:
            continue
        if isinstance(x, (int, float)):
            n.inputs[i].default_value = x
        else:
            L.new(x, n.inputs[i])
    return n.outputs[0]


def vscale(a, s):
    n = node("ShaderNodeVectorMath", operation="SCALE")
    L.new(a, n.inputs[0])
    if isinstance(s, (int, float)):
        n.inputs["Scale"].default_value = s
    else:
        L.new(s, n.inputs["Scale"])
    return n.outputs["Vector"]


def vop(op, a, b=None):
    n = node("ShaderNodeVectorMath", operation=op)
    L.new(a, n.inputs[0])
    if b is not None:
        L.new(b, n.inputs[1])
    return n.outputs["Vector"]


def combine(x, y, z):
    n = node("ShaderNodeCombineXYZ")
    for i, s in enumerate((x, y, z)):
        if isinstance(s, (int, float)):
            n.inputs[i].default_value = s
        else:
            L.new(s, n.inputs[i])
    return n.outputs[0]


def tex(img, uvw):
    n = node("ShaderNodeTexImage", image=img, interpolation="Cubic", extension="REPEAT")
    L.new(uvw, n.inputs["Vector"])
    return n.outputs["Color"]


geo = node("ShaderNodeNewGeometry")
Pn = node("ShaderNodeSeparateXYZ")
L.new(geo.outputs["Position"], Pn.inputs[0])
Nn = node("ShaderNodeSeparateXYZ")
L.new(geo.outputs["Normal"], Nn.inputs[0])
p_ = [Pn.outputs[i] for i in range(3)]
n_ = [Nn.outputs[i] for i in range(3)]
weights, colors, offsets = [], [], []
for ax, (a, b) in {0: (1, 2), 1: (0, 2), 2: (0, 1)}.items():
    uvw = combine(fmath("DIVIDE", p_[a], B / STUDS), fmath("DIVIDE", p_[b], B / STUDS), 0.0)
    weights.append(fmath("POWER", fmath("ABSOLUTE", n_[ax]), 6.0))
    colors.append(tex(cm, uvw))
    t = node("ShaderNodeSeparateXYZ")
    ma = node("ShaderNodeVectorMath", operation="MULTIPLY_ADD")
    L.new(tex(nm_img, uvw), ma.inputs[0])
    ma.inputs[1].default_value = (2, 2, 2)
    ma.inputs[2].default_value = (-1, -1, -1)
    L.new(ma.outputs["Vector"], t.inputs[0])
    out = [0.0, 0.0, 0.0]
    out[a], out[b] = t.outputs[0], t.outputs[1]
    offsets.append(combine(*out))
wsum = fmath("ADD", fmath("ADD", weights[0], weights[1]), weights[2])
wn = [fmath("DIVIDE", w, wsum) for w in weights]


def blend(vecs):
    acc = None
    for v, w in zip(vecs, wn):
        s = vscale(v, w)
        acc = s if acc is None else vop("ADD", acc, s)
    return acc


stud_nrm = vop("NORMALIZE", vop("ADD", geo.outputs["Normal"], vscale(blend(offsets), RELIEF)))
mix = node("ShaderNodeMix", data_type="RGBA", blend_type="MULTIPLY")
mix.inputs["Factor"].default_value = 1.0
pal_uv = node("ShaderNodeUVMap", uv_map="Palette")
pal_tex = node("ShaderNodeTexImage", image=PAL_IMG, interpolation="Linear", extension="EXTEND")
L.new(pal_uv.outputs["UV"], pal_tex.inputs["Vector"])
L.new(pal_tex.outputs["Color"], mix.inputs["A"])       # the palette's colour, where the faces were laid
L.new(blend(colors), mix.inputs["B"])
bsdf.inputs["Emission Strength"].default_value = 1.0
me.materials.append(mat)
sc.render.engine = "CYCLES"
sc.cycles.samples = 8
sc.cycles.device = "CPU"
sc.render.bake.margin = max(4, RES // 128)
sc.render.bake.use_selected_to_active = False
target = node("ShaderNodeTexImage")
N.active = target
paths = {}


def bake(kind, source, suffix, noncolor=False):
    img = bpy.data.images.new(PET + "_" + suffix, RES, RES)
    if noncolor:
        img.colorspace_settings.name = "Non-Color"
    target.image = img
    for inp in ("Emission Color", "Normal"):
        for lk in list(bsdf.inputs[inp].links):
            L.remove(lk)
    if kind == "EMIT":
        L.new(source, bsdf.inputs["Emission Color"])
    else:
        L.new(source, bsdf.inputs["Normal"])
        sc.render.bake.normal_space = "TANGENT"
    bpy.ops.object.bake(type=kind)
    img.filepath_raw = os.path.join(OUT, PET + "_" + suffix + ".png")
    img.file_format = "PNG"
    img.save()
    paths[suffix] = img.filepath_raw


bake("EMIT", mix.outputs["Result"], "color")
bake("NORMAL", stud_nrm, "normal", noncolor=True)
if SPEC.get("glow"):                        # what shines: each glowing color's own brightness, black everywhere else
    gl = me.color_attributes.new("glow", "FLOAT_COLOR", "CORNER")
    cols = me.color_attributes["col"].data
    for i in range(len(cols)):
        c = cols[i].color
        v = 0.0
        for name_, k_ in SPEC["glow"].items():
            if max(abs(c[j] - COL[name_][j]) for j in range(3)) < 1e-4:
                v = float(k_)
        gl.data[i].color = (v, v, v, 1.0)
    bake("EMIT", node("ShaderNodeVertexColor", layer_name="glow").outputs["Color"], "glow", noncolor=True)
elif os.path.exists(os.path.join(OUT, PET + "_glow.png")):
    os.remove(os.path.join(OUT, PET + "_glow.png"))
final = bpy.data.materials.new(SPEC["name"])
final.use_nodes = True
fn = final.node_tree
fb = fn.nodes["Principled BSDF"]
fb.inputs["Roughness"].default_value = 0.55
uvn = fn.nodes.new("ShaderNodeUVMap")
uvn.uv_map = "UVMap"
c_ = fn.nodes.new("ShaderNodeTexImage")
c_.image = bpy.data.images.load(paths["color"])
fn.links.new(uvn.outputs["UV"], c_.inputs["Vector"])
ni = fn.nodes.new("ShaderNodeTexImage")
ni.image = bpy.data.images.load(paths["normal"])
fn.links.new(uvn.outputs["UV"], ni.inputs["Vector"])
ni.image.colorspace_settings.name = "Non-Color"
nmap = fn.nodes.new("ShaderNodeNormalMap")
nmap.uv_map = "UVMap"
fn.links.new(c_.outputs["Color"], fb.inputs["Base Color"])
fn.links.new(ni.outputs["Color"], nmap.inputs["Color"])
fn.links.new(nmap.outputs["Normal"], fb.inputs["Normal"])
me.materials.clear()
me.materials.append(final)
ad.pose_position = "POSE"

# ------------------------------------------------------------------ clips
# Rotations only, plus the body's position. Every part is rigid. After a pose is set the animal is put down so its
# lowest corner touches the ground (plus whatever hop the clip asks for), so it can rock, waddle, tip over and
# slide on its belly without ever sinking into the floor or floating.
bpy.context.view_layer.objects.active = arm
PB = arm.pose.bones
for b in PB:
    b.rotation_mode = "QUATERNION"
RQ = ad.bones[ROOTP].matrix_local.to_quaternion()
X, Y, Z = Vector((1, 0, 0)), Vector((0, 1, 0)), Vector((0, 0, 1))
TAU = math.tau
CORNERS = {}
for n in PARTS:
    lo, hi = BOXC[n]
    CORNERS[n] = [Vector((x, y, z)) * B for x in (lo.x, hi.x) for y in (lo.y, hi.y) for z in (lo.z, hi.z)]


def q(axis, deg):
    return Quaternion(axis, math.radians(deg))


def nose_down(deg):
    return q(X, deg)


def roll(deg):          # tip toward its left (+x)
    return q(Y, deg)


def yaw(deg):
    return q(Z, deg)


LIDNAMES = {e["name"] for e in LIDS}
BLINK = (0.5, 1.0, 1.0, 1.0, 0.45)          # frame by frame: a quick, blocky blink


class Pose:
    def __init__(self):
        self.T = Vector((0, 0, 0))          # sideways / fore-aft shift, in studs
        self.Q = Quaternion()               # the whole animal's turn, about the root part's joint
        self.rel = {}
        self.off = {}                       # a part's shift from its joint, in studs, in its parent's frame
        self.hop = 0.0                      # studs its lowest corner is off the ground
        self.free = set()                   # parts allowed under the ground (an ostrich's head in the sand)
        self.shut = 0.0                     # how far every eye is shut
        self.lid = {}                       # ... or one lid by name ("Lid0"), for a wink

    def r(self, name, quat):
        self.rel[name] = quat @ self.rel.get(name, Quaternion())

    def t(self, name, x=0.0, y=0.0, z=0.0):
        self.off[name] = self.off.get(name, Vector((0, 0, 0))) + Vector((x, y, z))

    def apply(self, f):
        rot, pos, low = {}, {}, 1e9
        for n in ORDER:
            par = PARENT[n]
            if par is None:
                rot[n] = self.Q @ self.rel.get(n, Quaternion())
                pos[n] = J[n] + Vector((self.T.x, self.T.y, 0))
            else:
                rot[n] = rot[par] @ self.rel.get(n, Quaternion())
                pos[n] = pos[par] + rot[par] @ (J[n] - J[par] + self.off.get(n, Vector((0, 0, 0))))
            if n not in self.free:
                low = min(low, min((pos[n] + rot[n] @ (c - J[n])).z for c in CORNERS[n]))
        for e in LIDS:                       # 0 = resting inside the head, 1 = down over the eye
            k_ = self.lid.get(e["name"], self.shut)
            b = PB[e["name"]]
            b.location = RQ.inverted() @ (e["way"] + e["up"] * (1.0 - k_) if k_ > 0.01 else Vector((0, 0, 0)))
            b.keyframe_insert("location", frame=f)
        for b in PB:
            if b.name in LIDNAMES:
                continue
            local = rot[b.name] if PARENT[b.name] is None else self.rel.get(b.name, Quaternion())
            b.rotation_quaternion = RQ.inverted() @ local @ RQ
            b.keyframe_insert("rotation_quaternion", frame=f)
            if PARENT[b.name] is not None and b.name in MOVERS:
                b.location = RQ.inverted() @ self.off.get(b.name, Vector((0, 0, 0)))
                b.keyframe_insert("location", frame=f)
        PB[ROOTP].location = RQ.inverted() @ Vector((self.T.x, self.T.y, -low + self.hop))
        PB[ROOTP].keyframe_insert("location", frame=f)


def clamp(x, a=0.0, b=1.0):
    return max(a, min(b, x))


def ease(x):
    x = clamp(x)
    return x * x * (3 - 2 * x)


def seg(f, pts):
    """Piecewise eased curve through (frame, value) points."""
    if f <= pts[0][0]:
        return pts[0][1]
    for (f0, v0), (f1, v1) in zip(pts, pts[1:]):
        if f <= f1:
            return v0 + (v1 - v0) * ease((f - f0) / (f1 - f0))
    return pts[-1][1]


def snap(x, k=2.4):
    return math.tanh(k * x) / math.tanh(k)


MOVERS = set()                              # parts that shift in the clip being written
ns = dict(math=math, TAU=TAU, Vector=Vector, Quaternion=Quaternion, q=q, X=X, Y=Y, Z=Z, nose_down=nose_down, roll=roll,
          yaw=yaw, clamp=clamp, ease=ease, seg=seg, snap=snap, B=B)
exec(compile(open(os.path.join(HERE, "blockanim.py")).read(), "blockanim.py", "exec"), ns)
exec(compile(open(os.path.join(HERE, PET, "anims.py")).read(), "anims.py", "exec"), ns)
anim = arm.animation_data_create()
done = []
TIMES = {"Idle": 132, "Walk": 84, "Stuck": 96}            # how long a loop must be before one or two blinks in it look natural
for name, frames, fn_ in ns["CLIPS"]:
    act = bpy.data.actions.new(name)
    anim.action = act
    poses = []
    again = max(1, int(round(TIMES.get(name, 0) / float(frames)))) if LIDS else 1
    total = frames * again
    for f in range(total + 1):
        p = Pose()
        fn_(p, f % frames if f < total or name == "Reveal" and again > 1 else frames)
        poses.append(p)
    at = {"Idle": (0.18, 0.66, 0.73), "Idle 2": (0.10, 0.58), "Walk": (0.45,), "Stuck": (0.22, 0.70),
          "Reveal": (0.04, 0.80, 0.88)}.get(name, ())
    own = any(p.shut > 0 or p.lid for p in poses)     # a clip that moves the lids itself is left alone
    if not own:
        for a in at:
            start = int(round(a * total))
            for i, k_ in enumerate(BLINK):
                if 0 < start + i < total:
                    poses[start + i].shut = max(poses[start + i].shut, k_)
    MOVERS.clear()
    MOVERS.update(n for p in poses for n in p.off)
    for f, p in enumerate(poses):
        p.apply(f)
    act.use_fake_user = True
    anim.action = None
    for b in PB:
        b.rotation_quaternion = Quaternion()
        b.location = (0, 0, 0)
    tr = anim.nla_tracks.new()
    tr.name = name
    st = tr.strips.new(name, 0, act)
    if hasattr(st, "action_slot") and st.action_slot is None and len(act.slots):
        st.action_slot = act.slots[0]
    done.append(name)
for o in bpy.data.objects:
    o.select_set(o in (arm, ob))
glb = os.path.join(OUT, PET + ".glb")
bpy.ops.export_scene.gltf(filepath=glb, export_format="GLB", use_selection=True, export_animations=True,
                          export_animation_mode="NLA_TRACKS", export_force_sampling=True, export_skins=True,
                          export_yup=True, export_image_format="AUTO", export_anim_slide_to_zero=True)
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(OUT, PET + ".blend"))
zs = [k[2] for k in vox]
BUDGET = {"Common": 350, "Uncommon": 500, "Rare": 800, "Epic": 1200}.get(SPEC["rarity"], 3000)   # BIBLE.md 9
STANDS = {"Common": 2.5, "Uncommon": 3.5, "Rare": 5.0, "Epic": 7.0}.get(SPEC["rarity"])            # BIBLE.md 5.5
TEXMAX = 512
if SPEC.get("giant"):                      # (Roll Up Animals, 11a) a block giant: 3,000 triangles, 1024, its own stands
    BUDGET, STANDS, TEXMAX = 3000, float(SPEC.get("stands", 12)), 1024
    if SPEC["rarity"] in ("Secret", "Divine"):   # (16d) an Ancient and the Sunroller: about 3,800, texture 2048 (bible 9)
        BUDGET, TEXMAX = 3800, 2048
if SPEC.get("rare"):                       # (round four) a rare spawn: the budget of its ball size, its own stands (bible 5.5)
    BUDGET, STANDS, TEXMAX = {1: 600, 2: 800, 3: 1000, 4: 1400}[int(SPEC["rare"])], float(SPEC["stands"]), 512
tall = (max(zs) + 1 - min(zs)) * B
print("BUDGET %s tris %d of %d %s; texture %d of %d %s; height %.2f studs, its rarity stands %s %s; palette %d strips" % (
    PET, TRIS, BUDGET, "ok" if TRIS <= BUDGET else "OVER", RES, TEXMAX, "ok" if RES <= TEXMAX else "OVER", tall, STANDS,
    "ok" if STANDS is None or abs(tall - STANDS) < 0.01 else "DIFFERENT", len(PAL_INFO["strips"])))
print("RESULT %s bricks %d tris %d verts %d parts %d height %.2f studs res %d clips %s glb %.2f MB" % (
    PET, len(vox), TRIS, VERTS, len(PARTS), (max(zs) + 1 - min(zs)) * B, RES, done, os.path.getsize(glb) / 1e6))
