# Skill copy: The Meshy builder: Meshy's model kept whole, clean colours, studs baked in, modelled eyes, soft bones, clips, the stretch and turn checks.
# From Roll Up Animals (its animal pipeline began in Unbox An Animal, which took it from Steal a Ride).
# Run: PET=<id> tools/one_blender.sh -b -P art/animals/build_meshy_pet.py   (or art/animals/meshy.sh <id>)
# Comments below cite the reference game's own BIBLE.md, CLAUDE.md, docs and build steps; the rules they stand
# for are in this skill's manual/14-models-block.md, 15-models-meshy.md and 16-studs-color-texture.md.
"""The route for Legendary and rarer animals (the reference game's designer, 2026-11-30, after seeing the Skyshepherd walk in Roblox: "get
rid of the multiple part things just use the meshy animal with the baked studs also do smaller studs and make the
animation subtle so that there are no like stretching or anything weird"; then, of a first version that moved only
as one solid piece: "make bones for these now and make the animations subtle ... right now they are rocking like a
solid piece looks bad"; then, the same day: "animated a tiny bit more they look too stiff in the game just barely more
... add eye lids too ... facial and blinking expressions ... none of them are too many triangles").

Meshy's model stays whole: it is not cut into parts and nothing is plugged. What this does to it:
  1. its colors are the cleaned ones (art/animals/<id>/<id>_clean.png from art/animals/clean_texture.py): flat and bright
  2. its triangles are brought down to pet.json's "tris" (3,600 unless it says otherwise); the colors and the facets of
     the full model are baked onto the lighter one, so nothing that is painted on it is lost
  3. its painted eyes are taken off (the paint by clean_texture.py, the bumps here: the spot is made flat) and two
     modeled ones put in their place, with an upper and a lower lid each (art/animals/eyekit.py)
  4. Steal a Ride's 1/4-stud tile is baked over it, smaller the rarer (and so the bigger) the animal is; never over an eye
  5. it gets a few SOFT bones on its one skin: Root, Chest, Head, a leg each (two or four, found by themselves), a Tail,
     and whatever pet.json adds (ears, wings, arms, a trunk). A bone's hold fades in over a wide band (a neck's length,
     a third of a leg), so a turn of a few degrees bends the skin gently instead of creasing or stretching it. A
     small loose piece (a star, a toenail, a ribbon) is never bent: all of it follows the bones by the same amount.
     The eyes and lids have bones of their own, hard, on the Head
  6. the four clips in art/animals/meshy_clips.py, shared by every animal, move those bones a little. Every frame's stretch
     is measured: the build prints the worst and stops if it is too much

  PET=skyshepherd tools/one_blender.sh -P art/animals/build_meshy_pet.py
  reads   art/animals/<id>/<id>_meshy.glb, <id>_clean.png (else Meshy's own texture), <id>_glow.png if there is one, pet.json
  writes  art/animals/<id>/out/<id>.glb, .blend, _color.png, _normal.png, and _glow.png (what shines: an emissive mask)
  env     STUDS_TALL, RES (else pet.json's, else the rarity's below), RELIEF (stud height in the normal map, 2.0), TRIS,
          WEIGHTS=1 (paint each bone's hold on the model instead of its colors, to check the rig)

pet.json: {"name", "rarity", "note", "reveal": "spin" | "bow" | "sway" | "hops",
  "neck": [[x, y, z], [nx, ny, nz]]   the head is everything in front of / above this plane; its bone turns there
  "eyes": [{"side": "L" | "R", "c": point on the skin, "n": the way it faces, "a": half its height, "w": width / height,
     "roll"}, ...], "eye": {"iris", "pupil", "lid", "rim", "lash", "pupil_shape" ... eyekit.paint_eye}, "eye_flat": how
     far round the eye (in half heights) the head is made flat (1.45), "eye_fade": over how much it fades out (0.45);
     "aim": {"far", "most", "share", "up"} how both eyes look at one point (eyekit.aim), false: each looks straight out
  optional: "extra": [{"name": "EarL", "parent": "Head", "p": point, "n": way, "band", "box"}] soft bones: all of the
  parent's skin past the plane (inside the box); with "piece": true, exactly the loose pieces whose middle is in the
  box, rigid (PIECES=1 prints the loose pieces); "bind": [{"bone", "box"}] the same, onto a bone there already is; "island": a point: an extra that
  holds only the loose piece that point is on; "eye_deep": how far in front of or behind an eye (half heights) counts as
  round it (1.8); "chest": false or {"y"|"z", "band"}; "tris"; "max_stretch" (1.35)
  "neck_band" (14: how long the neck's bend is), "head_reach" (nothing further behind the neck than this
  is head: an orca's back fin), "legs": false or [[x, y], ...] (where each leg stands, when
  they are not found right), "tail": false or {"y": where it starts, "half": how far either side of the middle it reaches (16)}, "studs_tall", "res",
  "mirror_pieces": [{"from" box, "replace" box}] (a loose piece Meshy got wrong on the far side, replaced by a mirror
  of its good twin), "drop_pieces": [box, ...] (loose pieces whose middle is in a box are taken off: an old eyeball),
  "move_pieces": [{"box", "by": [x, y, z]}] (loose pieces moved whole: wings Meshy left hanging off the shoulders),
  "yaw": degrees (round four: Meshy stood the animal turned; the model is turned this far about the up axis,
  counter-clockwise seen from above, before anything else, and every point in pet.json is in the turned frame;
  clean_texture.py turns it the same way),
  "rest_turn": [{"p", "n", "band", "deg"}] (round four: a head Meshy stood turned towards the viewer, turned back
  before anything else is made: everything on the n side of the plane through p turns deg degrees about the up axis
  through p, counter-clockwise from above, eased in across band; in the builder's units, after "yaw"; every point in
  pet.json is in the turned frame; clean_texture.py turns it the same way),
  "hip": a height (round four: every leg's hip, when it is not found right: legs Meshy made as their own shells
  that run up inside the body; each leg then turns at hip - 0.2 x hip),
  "bend_pieces": [box, ...] (round four: a small loose piece whose middle is in a box bends with the skin under it,
  each corner as the top of the main skin straight below it, instead of going whole as its middle goes: a mane ridge
  running from the head down the back),
  "double_sided": true (read by art/install/install_pets.py: thin sheets whose backs can be seen, art/animals/back_check.py)}.
  Points and boxes are on the animal 100 tall, feet on z = 0, x its left, -y its front.
Nothing here uploads anything."""
import json
import math
import os
import sys

import bmesh
import bpy
import numpy as np
from mathutils import Quaternion, Vector

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import eyekit  # noqa: E402
ROOT = os.path.normpath(os.path.join(HERE, "..", ".."))
TEX = os.path.join(ROOT, "art", "kit", "tex")
PET = os.environ.get("PET", "skyshepherd")
CFG = json.load(open(os.path.join(HERE, PET, "pet.json")))
OUT = os.path.join(HERE, PET, "out")
os.makedirs(OUT, exist_ok=True)
# How many studs tall the animal is baked as: the more, the smaller each stud. The rarer animals stand far taller
# in the game (docs/ANIMAL_STANDARD.md section 5), so they are given more, and a bigger texture to hold them.
# In the game each stud comes out between 0.3 and 0.4 of a stud across (0.25 x the rarity's height / this number).
# Roblox keeps a 2048 texture (checked in Studio, 2026-11-30).
# (Roll Up Animals, step 5b) a giant stands its rarity's height in the game at scale 1 (pet.json "stands"): the alpha 12,
# a Legendary 12, a Mythic 13, a Secret 15, the Divine 16 (BIBLE.md 5.5). Each stud is 0.25 x stands / studs_tall:
# 9 for the alpha and a Legendary (0.33), 10 for a Mythic (0.33), 11 for a Secret (0.34), 12 for the Divine (0.33).
BY_RARITY = {"Epic": (9, 1024), "Legendary": (9, 1024), "Mythic": (10, 1024), "Secret": (11, 2048), "Divine": (12, 2048)}
STUDS_TALL = float(os.environ.get("STUDS_TALL") or CFG.get("studs_tall") or BY_RARITY[CFG["rarity"]][0])
RES = int(os.environ.get("RES") or CFG.get("res") or BY_RARITY[CFG["rarity"]][1])
RELIEF = float(os.environ.get("RELIEF", "2.0"))
WANT_TRIS = int(os.environ.get("TRIS") or CFG.get("tris") or 3100)
MAX_STRETCH = float(CFG.get("max_stretch", 1.35))
# (Roll Up Animals) BIBLE.md 9: "head 10 at most, a leg 8, the tail 8", each turn measured against the bone's parent
TURN_MAX = {"Head": 10.0, "Leg": 8.0, "Tail": 8.0}
FPS = 30
H = 100.0                                   # the model is worked on 100 units tall, feet on z = 0, facing -Y
WORLD = 0.014                               # and shown 1.4 m tall
NAME = CFG["name"].replace(" ", "")
DEG = math.pi / 180.0

bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene
sc.render.fps = FPS
bpy.ops.import_scene.gltf(filepath=os.path.join(HERE, PET, PET + "_meshy.glb"))
high = next(o for o in bpy.data.objects if o.type == "MESH")
for o in list(bpy.data.objects):
    if o is not high:
        bpy.data.objects.remove(o, do_unlink=True)
bpy.context.view_layer.objects.active = high
high.select_set(True)
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
bpy.ops.mesh.customdata_custom_splitnormals_clear()
high.name = NAME + "High"
hm = high.data
orig = hm.materials[0].node_tree.nodes["Principled BSDF"].inputs["Base Color"].links[0].from_node.image
CLEAN = os.path.join(HERE, PET, PET + "_clean.png")
GLOW = os.path.join(HERE, PET, PET + "_glow.png")
if os.path.exists(CLEAN):
    orig = bpy.data.images.load(CLEAN)
hm.uv_layers[0].name = "MeshyUV"

bm = bmesh.new()
bm.from_mesh(hm)
bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
if CFG.get("yaw"):                           # (round four, the Tiger) Meshy stood it turned: face it down -y first
    bmesh.ops.rotate(bm, verts=bm.verts, cent=(0.0, 0.0, 0.0), matrix=Quaternion((0.0, 0.0, 1.0), math.radians(float(CFG["yaw"]))).to_matrix())
zs = [v.co.z for v in bm.verts]
ys = [v.co.y for v in bm.verts]
xs = [v.co.x for v in bm.verts]
k = H / (max(zs) - min(zs))
off = Vector(((max(xs) + min(xs)) / 2, (max(ys) + min(ys)) / 2, min(zs)))
for v in bm.verts:
    v.co = (v.co - off) * k
for t_ in CFG.get("rest_turn", []):          # (round four, the Snow Leopard) a head Meshy turned to the viewer, turned back
    tp_, tn_ = np.array(t_["p"], float), np.array(t_["n"], float) / np.linalg.norm(t_["n"])
    for v in bm.verts:
        u_ = min(1.0, max(0.0, float((np.array(v.co) - tp_) @ tn_) / float(t_["band"]) + 0.5))
        a_ = math.radians(float(t_["deg"])) * u_ * u_ * (3 - 2 * u_)
        dx_, dy_ = v.co.x - tp_[0], v.co.y - tp_[1]
        v.co.x, v.co.y = tp_[0] + dx_ * math.cos(a_) - dy_ * math.sin(a_), tp_[1] + dx_ * math.sin(a_) + dy_ * math.cos(a_)


def find_islands(b):
    seen, out = set(), []
    for v in b.verts:
        if v in seen:
            continue
        stack, c = [v], [v]
        seen.add(v)
        while stack:
            x = stack.pop()
            for e in x.link_edges:
                o = e.other_vert(x)
                if o not in seen:
                    seen.add(o)
                    stack.append(o)
                    c.append(o)
        out.append(c)
    out.sort(key=len, reverse=True)
    return out


def centre(vs):
    return sum((v.co for v in vs), Vector()) / len(vs)


def in_box(p, box):
    return all(box[0][i] <= p[i] <= box[1][i] for i in range(3))


if CFG.get("mirror_pieces"):
    islands = find_islands(bm)
    for m_ in CFG["mirror_pieces"]:
        good = [c for c in islands[1:] if in_box(centre(c), m_["from"])]
        bad = [c for c in islands[1:] if in_box(centre(c), m_["replace"])]
        assert good, "mirror_pieces: nothing found in the 'from' box"
        for c in bad:
            islands.remove(c)
            bmesh.ops.delete(bm, geom=c, context="VERTS")
        for c in good:
            geom = c + list({e for v in c for e in v.link_edges}) + list({f for v in c for f in v.link_faces})
            new = bmesh.ops.duplicate(bm, geom=geom)["geom"]
            for v in [g for g in new if isinstance(g, bmesh.types.BMVert)]:
                v.co.x = -v.co.x
            bmesh.ops.reverse_faces(bm, faces=[g for g in new if isinstance(g, bmesh.types.BMFace)])
for box in CFG.get("drop_pieces", []):
    for c in find_islands(bm)[1:]:
        if in_box(centre(c), box):
            bmesh.ops.delete(bm, geom=c, context="VERTS")
for m_ in CFG.get("move_pieces", []):
    for c in find_islands(bm)[1:]:
        if in_box(centre(c), m_["box"]):
            for v in c:
                v.co += Vector(m_["by"])

# ------------------------------------------------------------------ the spots the modeled eyes stand on are made flat
EYES = [eyekit.Eye(e["side"], e["c"], e["n"], e["a"], e.get("w", 0.9), e.get("roll", 0.0), e.get("bulge", 1.25), e.get("open_up"), e.get("open_lo"),
                   float(CFG.get("eye", {}).get("lash_size", 9.0)), int(CFG.get("eye", {}).get("flicks", 0)))
        for e in CFG.get("eyes", [])]
if EYES and CFG.get("aim") is not False:     # (Thimblewing's are as the reference game's designer first saw and kept them: "aim": false)
    eyekit.aim(EYES, **(CFG.get("aim") or {}))
    print("GAZE " + ", ".join("%s %.0f, %.0f" % (e.side, *e.gaze) for e in EYES))
elif EYES:
    for e in EYES:
        e.gaze = (2.4 if e.side == "R" else -2.4, -0.9)
EYE = dict({"iris": "#C46A00", "lid": "#D0A070", "rim": "#A06A3A"}, **CFG.get("eye", {}))
FLAT = float(CFG.get("eye_flat", 1.45))
FLAT_OUT = FLAT + float(CFG.get("eye_fade", 0.45))
for e in EYES:                               # more corners round the eye first, so the flat spot is round and not a lump
    near = [ed for ed in bm.edges if all(abs(e.local(np.array(v.co))[2]) < 2.2 * e.a for v in ed.verts)
            and np.hypot(*(e.local(np.array((ed.verts[0].co + ed.verts[1].co) / 2))[:2] / [e.a * e.w, e.a])) < FLAT_OUT and ed.calc_length() > 0.8 * e.a]
    if near:
        bmesh.ops.subdivide_edges(bm, edges=near, cuts=1, use_grid_fill=False)
bmesh.ops.triangulate(bm, faces=[f for f in bm.faces if len(f.verts) > 3])
bm.normal_update()
for e in EYES:
    for v in bm.verts:
        q_ = e.local(np.array(v.co))
        r_ = math.hypot(q_[0] / (e.a * e.w), q_[1] / e.a)
        if r_ < FLAT_OUT and abs(q_[2]) < float(CFG.get("eye_deep", 1.8)) * e.a and v.normal.dot(Vector(e.z)) > -0.1:
            keep = min(1.0, max(0.0, (r_ - FLAT) / (FLAT_OUT - FLAT)))
            keep = keep * keep * (3 - 2 * keep)
            v.co += Vector(e.z) * (-q_[2] * (1 - keep))
for f in bm.faces:
    f.smooth = False                        # flat facets with hard edges
bm.to_mesh(hm)
bm.free()
hm.update()
hm.calc_loop_triangles()
HIGH_TRIS = len(hm.loop_triangles)

# ------------------------------------------------------------------ the lighter model
ob = high.copy()
ob.data = high.data.copy()
ob.name = NAME + "Mesh"
sc.collection.objects.link(ob)
me = ob.data
if HIGH_TRIS > WANT_TRIS:
    g = ob.vertex_groups.new(name="keep")    # the face and everything round the eyes is thinned out last
    nk = CFG.get("neck")
    for v in me.vertices:
        w_ = 0.25
        if nk and (v.co - Vector(nk[0])).dot(Vector(nk[1]).normalized()) > 0:
            w_ = 0.6
        for e in EYES:
            if np.linalg.norm(np.array(v.co) - e.c) < 3.2 * e.a:
                w_ = 1.0
        g.add([v.index], w_, "REPLACE")
    bpy.context.view_layer.objects.active = ob
    m_ = ob.modifiers.new("Lighter", "DECIMATE")
    m_.ratio = WANT_TRIS / float(HIGH_TRIS)
    m_.use_collapse_triangulate = True
    m_.vertex_group = "keep"
    m_.invert_vertex_group = True
    m_.vertex_group_factor = 0.7
    bpy.ops.object.modifier_apply(modifier="Lighter")
    ob.vertex_groups.clear()
    me = ob.data
bm = bmesh.new()
bm.from_mesh(me)
bmesh.ops.dissolve_degenerate(bm, dist=0.02, edges=bm.edges)
bmesh.ops.triangulate(bm, faces=[f for f in bm.faces if len(f.verts) > 3])
bm.verts.index_update()
ISLAND = np.zeros(len(bm.verts), dtype=np.int64)
for i_, c in enumerate(find_islands(bm)):
    for v in c:
        ISLAND[v.index] = i_
for f in bm.faces:
    f.smooth = False
bm.to_mesh(me)
bm.free()
me.update()
VERTS_NP = np.array([v.co[:] for v in me.vertices], dtype=np.float64)

# ------------------------------------------------------------------ soft bones on the one skin
V = VERTS_NP
NV = len(V)


def S(x):
    x = np.clip(x, 0.0, 1.0)
    return x * x * (3 - 2 * x)


def find_legs():
    """Where the animal stands: the separate lumps of it near the ground. Each is followed upward, slice by slice,
    until it runs into the body or another leg: that height is its hip. Returns [{c: (x, y) at the ground, hip,
    zs, cx, cy, r: its middle and width at each height}]."""
    cell = 3.0

    def lumps(pts):
        cells = {}
        for i, (x, y) in enumerate(pts[:, :2]):
            cells.setdefault((int(math.floor(x / cell)), int(math.floor(y / cell))), []).append(i)
        seen, out = set(), []
        for k0 in cells:
            if k0 in seen:
                continue
            stack, mine = [k0], []
            seen.add(k0)
            while stack:
                cx, cy = stack.pop()
                mine += cells[(cx, cy)]
                for dx in (-1, 0, 1):
                    for dy in (-1, 0, 1):
                        nb = (cx + dx, cy + dy)
                        if nb in cells and nb not in seen:
                            seen.add(nb)
                            stack.append(nb)
            out.append(pts[mine])
        return out

    given = CFG.get("legs")
    if given is False:
        return []
    # the model has few, far-apart corners, so its outline is read from points scattered all over its skin
    hm.calc_loop_triangles()
    HV = np.array([v.co[:] for v in hm.vertices], dtype=np.float64)
    tri = np.array([t.vertices[:] for t in hm.loop_triangles])
    A_, B_, C_ = HV[tri[:, 0]], HV[tri[:, 1]], HV[tri[:, 2]]
    area = 0.5 * np.linalg.norm(np.cross(B_ - A_, C_ - A_), axis=1)
    rng = np.random.default_rng(7)
    pick = rng.choice(len(tri), size=60000, p=area / area.sum())
    u, w = rng.random(60000), rng.random(60000)
    flip = u + w > 1
    u[flip], w[flip] = 1 - u[flip], 1 - w[flip]
    SKIN = A_[pick] + (B_[pick] - A_[pick]) * u[:, None] + (C_[pick] - A_[pick]) * w[:, None]
    low = SKIN[SKIN[:, 2] < 9.0]
    feet = [l for l in lumps(low) if len(l) >= max(6, 0.04 * len(low))]
    if given:
        feet = [min(feet, key=lambda l: float(np.hypot(*(l[:, :2].mean(0) - np.array(g))))) for g in given]
    if len(feet) not in (2, 4):
        print("LEGS not found by themselves: %d lumps on the ground at %s" % (
            len(feet), [tuple(np.round(l[:, :2].mean(0)).astype(int)) for l in feet]))
        return []
    legs = []
    for f in feet:
        c = f[:, :2].mean(0)
        legs.append({"c": c.copy(), "at": c.copy(), "zs": [0.0], "cx": [c[0]], "cy": [c[1]],
                     "r": [float(np.hypot(*(f[:, :2] - c).T).max())], "hip": None})
    z = 9.0
    while z < 62.0 and any(l["hip"] is None for l in legs):
        slab = SKIN[(SKIN[:, 2] > z - 2.0) & (SKIN[:, 2] <= z + 2.0)]
        ls = lumps(slab) if len(slab) else []
        owner = {}
        for i, l in enumerate(legs):
            if l["hip"] is not None or not ls:
                continue
            k = min(range(len(ls)), key=lambda j: float(np.hypot(*(ls[j][:, :2] - l["at"]).T).min()))
            owner.setdefault(k, []).append(i)
        for k, mine in owner.items():
            mc = ls[k][:, :2].mean(0)
            mr = float(np.hypot(*(ls[k][:, :2] - mc).T).max())
            for i in mine:
                l = legs[i]
                thick = mr > 2.6 * max(max(l["r"][:3]), 5.0)
                if len(mine) > 1 or thick:   # it has run into another leg, or into the body: this is its hip
                    l["hip"] = z
                else:
                    l["at"] = mc
                    l["zs"].append(z)
                    l["cx"].append(mc[0])
                    l["cy"].append(mc[1])
                    l["r"].append(mr)
        z += 3.0
    for l in legs:
        if l["hip"] is None:
            l["hip"] = 60.0
    return legs


LEGS = find_legs()
if len(LEGS) == 4:                           # front pair = the two nearer the nose (-y); left = +x
    by_y = sorted(LEGS, key=lambda l: l["c"][1])
    for pair, tag in ((by_y[:2], "F"), (by_y[2:], "B")):
        pair.sort(key=lambda l: -l["c"][0])
        pair[0]["name"], pair[1]["name"] = "Leg" + tag + "L", "Leg" + tag + "R"
elif len(LEGS) == 2:
    LEGS.sort(key=lambda l: -l["c"][0])
    LEGS[0]["name"], LEGS[1]["name"] = "LegL", "LegR"
if len(LEGS) == 4:                           # a pair of legs shares one hip height
    for tag in ("F", "B"):
        pair = [l for l in LEGS if l["name"][3] == tag]
        for l in pair:
            l["hip"] = max(x["hip"] for x in pair)
elif len(LEGS) == 2:
    for l in LEGS:
        l["hip"] = max(x["hip"] for x in LEGS)
for l in LEGS:
    if "hip" in CFG:                         # (round four, the Hippo) legs that are their own shells: where they bend
        l["hip"] = float(CFG["hip"])
    l["hip"] = float(np.clip(l["hip"], 14.0, 58.0))
    l["band"] = max(6.0, 0.4 * l["hip"])     # the top of the leg bends over this much of its height
    zj = l["hip"] - 0.5 * l["band"]
    l["joint"] = Vector((float(np.interp(zj, l["zs"], l["cx"])), float(np.interp(zj, l["zs"], l["cy"])), zj))

NECK = CFG.get("neck")
NECK_BAND = float(CFG.get("neck_band", 14.0))
TAIL = None
if len(LEGS) == 4 and CFG.get("tail") is not False:
    hind_y = max(l["c"][1] for l in LEGS)
    ty = float((CFG.get("tail") or {}).get("y", hind_y + 15.0))
    behind = V[(V[:, 1] > ty) & (V[:, 2] > 10.0)]
    if len(behind) >= 0.008 * NV:
        near = V[(np.abs(V[:, 1] - ty) < 5.0) & (V[:, 2] > 10.0)]
        TAIL = {"y": ty, "band": 12.0, "half": float((CFG.get("tail") or {}).get("half", 16.0)), "joint": Vector((0.0, ty, float(np.median(near[:, 2])) if len(near) else 40.0))}

# the chest: the front half of a four-legged body, the top half of a standing one
CHEST = None
if CFG.get("chest") is not False:
    c_ = CFG.get("chest") or {}
    if len(LEGS) == 4 and "z" not in c_:
        fy = np.mean([l["c"][1] for l in LEGS if l["name"][3] == "F"])
        by = np.mean([l["c"][1] for l in LEGS if l["name"][3] == "B"])
        hz = np.mean([l["hip"] for l in LEGS])
        y0 = float(c_.get("y", fy + 0.45 * (by - fy)))
        CHEST = {"p": np.array([0.0, y0, hz + 8.0]), "n": np.array([0.0, -1.0, 0.0]), "band": float(c_.get("band", 0.8 * (by - fy)))}
    else:
        hz = np.mean([l["hip"] for l in LEGS]) if LEGS else 22.0
        nz = NECK[0][2] if NECK else 70.0
        z0 = float(c_.get("z", hz + 0.3 * (nz - hz)))
        yc = float(np.median(V[np.abs(V[:, 2] - z0) < 6.0][:, 1])) if (np.abs(V[:, 2] - z0) < 6.0).any() else 0.0
        CHEST = {"p": np.array([0.0, yc, z0]), "n": np.array([0.0, 0.0, 1.0]), "band": float(c_.get("band", 0.75 * max(nz - hz, 20.0)))}

EXTRA = CFG.get("extra", [])
BONES = ["Root"] + (["Chest"] if CHEST else []) + [l["name"] for l in LEGS] + (["Head"] if NECK else []) + (["Tail"] if TAIL else [])
PARENT = {n: "Root" for n in BONES if n != "Root"}
if NECK and CHEST:
    PARENT["Head"] = "Chest"
JOINT = {"Root": Vector((0, 0, 0))}
if CHEST:
    JOINT["Chest"] = Vector(CHEST["p"])
for l in LEGS:
    JOINT[l["name"]] = l["joint"]
if NECK:
    JOINT["Head"] = Vector(NECK[0])
if TAIL:
    JOINT["Tail"] = TAIL["joint"]
for x in EXTRA:
    BONES.append(x["name"])
    PARENT[x["name"]] = x.get("parent", "Root")
    if PARENT[x["name"]] not in JOINT:
        PARENT[x["name"]] = "Root"
    JOINT[x["name"]] = Vector(x["p"])
assert len(set(BONES)) == len(BONES), "two bones of one name: %s (pet.json 'tail': false?)" % BONES
SOFT = list(BONES)                           # the bones that hold Meshy's skin; the eyes' come after
IDX = {n: i for i, n in enumerate(SOFT)}


def holds(P, skip=()):
    """How much each soft bone holds each point: (n, len(SOFT)), every row adding up to 1. skip: extras left out."""
    W_ = np.zeros((len(P), len(SOFT)))
    for l in LEGS:
        z = P[:, 2]
        ax = np.interp(z, l["zs"], l["cx"])
        ay = np.interp(z, l["zs"], l["cy"])
        rr = np.interp(z, l["zs"], l["r"]) * 1.2 + 2.5
        d = np.hypot(P[:, 0] - ax, P[:, 1] - ay)
        W_[:, IDX[l["name"]]] = S((l["hip"] - z) / l["band"]) * S((rr + 4.0 - d) / 4.0)
    legsum = W_.sum(1)
    over = legsum > 1
    W_[over] /= legsum[over, None]
    legsum = np.minimum(legsum, 1.0)
    head = np.zeros(len(P))
    if NECK:
        pn, nn = np.array(NECK[0], dtype=float), np.array(NECK[1], dtype=float)
        nn /= np.linalg.norm(nn)
        head = S(((P - pn) @ nn + NECK_BAND / 2) / NECK_BAND) * (1 - legsum)
        if "head_reach" in CFG:              # ... but nothing further behind the neck than this (an orca's back fin)
            flat = np.array([nn[0], nn[1], 0.0])
            flat /= max(np.linalg.norm(flat), 1e-9)
            head = head * S((float(CFG["head_reach"]) + (P - pn) @ flat) / 6.0 + 0.5)
        W_[:, IDX["Head"]] = head
    if TAIL:
        W_[:, IDX["Tail"]] = (S((P[:, 1] - TAIL["y"] + TAIL["band"] / 2) / TAIL["band"]) * S((P[:, 2] - 8.0) / 6.0)
                              * S((TAIL["half"] + 3.0 - np.abs(P[:, 0])) / 6.0) * (1 - legsum) * (1 - head))     # not the wings beside it
    left = np.clip(1.0 - W_.sum(1), 0, 1)
    if CHEST:
        W_[:, IDX["Chest"]] = left * S((P - CHEST["p"]) @ CHEST["n"] / CHEST["band"] + 0.5)
        left = left - W_[:, IDX["Chest"]]
    W_[:, 0] = left
    for x in EXTRA:                          # an ear, a wing, an arm: takes its share from whatever held that skin
        if x.get("piece") or x["name"] in skip:
            continue
        n = np.array(x["n"], dtype=float)
        n /= np.linalg.norm(n)
        band = float(x.get("band", 8.0))
        s_ = S(((P - np.array(x["p"], dtype=float)) @ n) / band + 0.5)
        if "box" in x:
            lo_, hi_ = np.array(x["box"][0], float), np.array(x["box"][1], float)
            soft = float(x.get("soft", 4.0))
            for a_ in range(3):
                s_ = s_ * S((P[:, a_] - lo_[a_]) / soft + 0.5) * S((hi_[a_] - P[:, a_]) / soft + 0.5)
        for o_ in x.get("not", []):          # nothing inside these boxes
            inside = np.all((P >= np.array(o_[0])) & (P <= np.array(o_[1])), axis=1)
            s_ = np.where(inside, 0.0, s_)
        i_ = IDX[x["name"]]
        take = s_[:, None] * W_
        for leg in x.get("leave", []):       # bones whose skin it must not take
            if leg in IDX:
                take[:, IDX[leg]] = 0.0
        W_ = W_ - take
        W_[:, i_] = W_[:, i_] + take.sum(1)
    return W_


W = holds(V)
sizes = np.bincount(ISLAND)
ONLY = {x["name"]: int(ISLAND[np.linalg.norm(V - np.array(x["island"], float), axis=1).argmin()]) for x in EXTRA if "island" in x}
if ONLY:                                     # an extra with an "island" point holds nothing but the piece that point is on
    for i_ in range(len(sizes)):
        out_ = [n for n, k_ in ONLY.items() if k_ != i_]
        if out_:
            W[ISLAND == i_] = holds(V[ISLAND == i_], out_)
if os.environ.get("PIECES") == "1":          # the loose pieces, to place "extra" boxes by
    for i_ in np.argsort(-sizes):
        c__ = V[ISLAND == i_]
        print("PIECE %3d corners, middle %s, x %.0f..%.0f y %.0f..%.0f z %.0f..%.0f" % (
            len(c__), np.round(c__.mean(0)).astype(int).tolist(), *[v for a_ in range(3) for v in (c__[:, a_].min(), c__[:, a_].max())]))
BEND = CFG.get("bend_pieces", [])           # (round four, the Hyena) loose pieces that bend like the skin under them
if BEND:
    from mathutils.bvhtree import BVHTree as BVHTree_
    main_ = int(np.argmax(sizes))
    UNDER = BVHTree_.FromPolygons([Vector(v_) for v_ in V], [list(pl.vertices) for pl in me.polygons if ISLAND[pl.vertices[0]] == main_])
for i_ in np.nonzero(sizes < 0.12 * NV)[0]:  # a small loose piece is never bent: all of it goes as its middle goes
    sel = ISLAND == i_
    if any(in_box(V[sel].mean(0), b_) for b_ in BEND):   # each corner goes as the top of the main skin under it goes
        under_ = []
        for v_ in V[sel]:
            hit_ = UNDER.ray_cast(Vector((v_[0], v_[1], 200.0)), Vector((0.0, 0.0, -1.0)), 400.0)[0]
            under_.append(hit_[:] if hit_ is not None else UNDER.find_nearest(Vector(v_))[0][:])
        W[sel] = holds(np.array(under_))
        continue
    W[sel] = holds(V[sel].mean(0, keepdims=True))
for x in CFG.get("bind", []):                # loose pieces that must not bend at all: all of each on one bone
    for i_ in range(len(sizes)):
        sel = ISLAND == i_
        if in_box(V[sel].mean(0), x["box"]):
            W[sel] = 0.0
            W[sel, IDX[x["bone"]]] = 1.0
for x in EXTRA:                              # "piece": true: exactly the loose pieces whose middle is in its box, rigid
    if x.get("piece"):
        for i_ in range(len(sizes)):
            sel = ISLAND == i_
            if sizes[i_] < 0.5 * NV and in_box(V[sel].mean(0), x["box"]):
                W[sel] = 0.0
                W[sel, IDX[x["name"]]] = 1.0
keep4 = np.argsort(-W, axis=1)[:, 4:]        # Roblox keeps four bones a corner
np.put_along_axis(W, keep4, 0.0, axis=1)
W /= W.sum(1, keepdims=True)

# ------------------------------------------------------------------ the eyes, added to the lighter model
EYE_BONES = []
EYE_ON = {}
if EYES:
    for e in EYES:
        EYE_ON[e.side] = SOFT[int(holds(e.c[None, :])[0].argmax())]
        for n in ("Eye", "LidU", "LidD"):
            BONES.append(n + e.side)
            PARENT[n + e.side] = EYE_ON[e.side]
            JOINT[n + e.side] = Vector(e.O)
            EYE_BONES.append(n + e.side)
ALLW = [dict((SOFT[b], float(W[i, b])) for b in np.nonzero(W[i] > 0.003)[0]) for i in range(NV)]
bm = bmesh.new()
bm.from_mesh(me)
bm.verts.ensure_lookup_table()
part_l = bm.faces.layers.int.new("part")
uv_new = bm.loops.layers.uv.new("UVMap")
NEW = []                                     # (face, its uvs): laid on after the body is unwrapped
EYE_TRIS = 0
for e in EYES:
    skin_w = holds(e.c[None, :])[0]
    base = {SOFT[b]: float(skin_w[b]) for b in np.nonzero(skin_w > 0.003)[0]}
    head_share = base.get(EYE_ON[e.side], 0.0)
    for what, bone in (("rim", None), ("ball", "Eye"), ("upper", "LidU"), ("lower", "LidD")):
        if what == "ball":
            P, F, UV, smooth = e.ball()
            UV = [[eyekit.ball_uv(e.side, *uv) for uv in f] for f in UV]
        elif what == "rim":
            P, F, UV, smooth = e.rim(eyekit.where, size=float(EYE.get("rim_size", 1.0)))
        else:
            P, F, UV, smooth = getattr(e, what)(eyekit.where)
        vs = [bm.verts.new(Vector(p)) for p in e.world(P)]
        for _ in vs:
            if bone is None:
                ALLW.append(dict(base))
            else:
                w_ = dict(base)
                if head_share > 0:
                    w_.pop(EYE_ON[e.side], None)
                    w_[bone + e.side] = head_share
                else:
                    w_ = {bone + e.side: 1.0}
                ALLW.append(w_)
        for f, uv in zip(F, UV):
            fc = bm.faces.new([vs[i] for i in f])
            fc.smooth = smooth
            fc[part_l] = 1
            EYE_TRIS += len(f) - 2
            NEW.append((fc, uv))
bm.verts.index_update()
bm.faces.index_update()
NEW_IDX = [(f.index, uv) for f, uv in NEW]
bm.to_mesh(me)
bm.free()
me.update()
EYE_FACES = {i for i, _ in NEW_IDX}
print("EYES %d, %d triangles of their own" % (len(EYES), EYE_TRIS))
if EYES:                                     # nothing of a lid may show through the head while it is folded away
    from mathutils.bvhtree import BVHTree
    CO = [Vector(v.co) for v in me.vertices]
    bvh = BVHTree.FromPolygons(CO, [p.vertices[:] for p in me.polygons if p.index not in EYE_FACES])
    gold = math.pi * (3 - math.sqrt(5))
    WAYS = [Vector((math.cos(gold * i) * math.sqrt(1 - (1 - 2 * (i + 0.5) / 90) ** 2),
                    math.sin(gold * i) * math.sqrt(1 - (1 - 2 * (i + 0.5) / 90) ** 2), 1 - 2 * (i + 0.5) / 90)) for i in range(90)]
    for e in EYES:
        for what in ("upper", "lower"):      # open, and opened as wide as any clip opens it
            P = getattr(e, what)(eyekit.where)[0]
            seen, deep_ = 0, 0.0
            for extra in (0.0, 18.0 if what == "upper" else -6.0):
                t_ = math.radians(extra)
                M = P.copy()
                M[:, 2] += e.d
                y_, z_ = M[:, 1] * math.cos(t_) + M[:, 2] * math.sin(t_), -M[:, 1] * math.sin(t_) + M[:, 2] * math.cos(t_)
                M[:, 1], M[:, 2] = y_, z_ - e.d
                for p in e.world(M[M[:, 2] < -0.10 * e.a]):
                    p = Vector(p)
                    out_ = sum(1 for d_ in WAYS if d_.dot(Vector(e.z)) < 0.6 and bvh.ray_cast(p + d_ * 0.01, d_, 400)[0] is None)
                    if out_ > 0:
                        seen += 1
                        deep_ = max(deep_, out_ / 90.0)
            if seen:
                print("LID %s%s: %d corners can be seen from outside while it is folded away (worst from %.0f%% of directions)" % (what, e.side, seen, deep_ * 100))

# ------------------------------------------------------------------ unwrap and bake: color x triplanar studs, full model -> lighter one
for o in bpy.data.objects:
    o.select_set(o is ob)
bpy.context.view_layer.objects.active = ob
me.uv_layers.active = me.uv_layers["UVMap"]
TOP = (1.0 - eyekit.BAND - 0.004) if EYES else 1.0
bpy.ops.object.mode_set(mode="EDIT")
bpy.ops.mesh.select_all(action="DESELECT")
bpy.ops.object.mode_set(mode="OBJECT")
for p in me.polygons:
    p.select = p.index not in EYE_FACES
bpy.ops.object.mode_set(mode="EDIT")
bpy.ops.uv.smart_project(angle_limit=1.15, island_margin=0.004, area_weight=1.0, scale_to_bounds=True)
bpy.ops.object.mode_set(mode="OBJECT")
uvd = me.uv_layers["UVMap"].data
for p in me.polygons:
    if p.index not in EYE_FACES:
        for li in p.loop_indices:
            uvd[li].uv.y *= TOP
for i, uv in NEW_IDX:
    for li, c_ in zip(me.polygons[i].loop_indices, uv):
        uvd[li].uv = c_
me.calc_loop_triangles()
TRIS, NVERTS = len(me.loop_triangles), len(me.vertices)
SPT = 0.25 * H / STUDS_TALL                 # one stud tile, in the units of an animal 100 tall
cm = bpy.data.images.load(os.path.join(TEX, "stud_color.png"))
nm_img = bpy.data.images.load(os.path.join(TEX, "stud_normal.png"))
nm_img.colorspace_settings.name = "Non-Color"
mat = bpy.data.materials.new("StudBake")
mat.use_nodes = True
N, L = mat.node_tree.nodes, mat.node_tree.links
bsdf = N["Principled BSDF"]


def node(kind_, **props):
    n = N.new(kind_)
    for k_, v in props.items():
        setattr(n, k_, v)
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
    uvw = combine(fmath("DIVIDE", p_[a], SPT), fmath("DIVIDE", p_[b], SPT), 0.0)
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


# no studs round the eyes: the rim and the lids sit on clean skin
fade = None
for e in EYES:
    dn = node("ShaderNodeVectorMath", operation="DISTANCE")
    L.new(geo.outputs["Position"], dn.inputs[0])
    dn.inputs[1].default_value = tuple(e.c)
    f_ = fmath("MINIMUM", fmath("MAXIMUM", fmath("DIVIDE", fmath("SUBTRACT", dn.outputs["Value"], 1.35 * e.a), 0.30 * e.a), 0.0), 1.0)
    fade = f_ if fade is None else fmath("MULTIPLY", fade, f_)
off_v = vscale(blend(offsets), RELIEF)
if fade is not None:
    off_v = vscale(off_v, fade)
stud_nrm = vop("NORMALIZE", vop("ADD", geo.outputs["Normal"], off_v))
uvm = node("ShaderNodeUVMap", uv_map="MeshyUV")
orig_col = tex(orig, uvm.outputs["UV"])
orig_col.node.interpolation = "Linear"
orig_col.node.extension = "EXTEND"
tint_col = blend(colors)
if fade is not None:
    fm = node("ShaderNodeMix", data_type="RGBA", blend_type="MIX")
    L.new(fade, fm.inputs["Factor"])
    fm.inputs["A"].default_value = (0.93, 0.93, 0.93, 1)
    L.new(tint_col, fm.inputs["B"])
    tint_col = fm.outputs["Result"]
mix = node("ShaderNodeMix", data_type="RGBA", blend_type="MULTIPLY")
mix.inputs["Factor"].default_value = 1.0
L.new(orig_col, mix.inputs["A"])
L.new(tint_col, mix.inputs["B"])
glow_col = None
if os.path.exists(GLOW):
    gi = bpy.data.images.load(GLOW)
    gi.colorspace_settings.name = "Non-Color"
    glow_col = tex(gi, uvm.outputs["UV"])
    glow_col.node.interpolation = "Linear"
    glow_col.node.extension = "EXTEND"
bsdf.inputs["Emission Strength"].default_value = 1.0
hm.materials.clear()
hm.materials.append(mat)
low_mat = bpy.data.materials.new("BakeTarget")
low_mat.use_nodes = True
me.materials.clear()
me.materials.append(low_mat)
for p in me.polygons:
    p.material_index = 0
sc.render.engine = "CYCLES"
sc.cycles.samples = 8
sc.cycles.device = "CPU"
bk = sc.render.bake
bk.margin = max(8, RES // 128)
bk.margin_type = "EXTEND"
bk.use_selected_to_active = True
bk.cage_extrusion = float(CFG.get("cage", 0.6))
bk.max_ray_distance = 1.6
bk.use_cage = False
target = low_mat.node_tree.nodes.new("ShaderNodeTexImage")
low_mat.node_tree.nodes.active = target
# the fallback, for the few points whose ray finds nothing: the lighter model's own copy of Meshy's picture
self_mat = mat.copy()
paths = {}


def pixels(img):
    a = np.empty(RES * RES * 4, dtype=np.float32)
    img.pixels.foreach_get(a)
    return a.reshape(RES, RES, 4)


def bake(kind_, source, suffix, noncolor=False):
    img = bpy.data.images.new(PET + "_" + suffix, RES, RES, alpha=True)
    if noncolor:
        img.colorspace_settings.name = "Non-Color"
    img.generated_color = (0, 0, 0, 0)
    target.image = img
    for inp in ("Emission Color", "Normal"):
        for lk in list(bsdf.inputs[inp].links):
            L.remove(lk)
    if kind_ == "EMIT":
        L.new(source, bsdf.inputs["Emission Color"])
    else:
        L.new(source, bsdf.inputs["Normal"])
        bk.normal_space = "TANGENT"
    high.hide_render = False
    for o in bpy.data.objects:
        o.select_set(o in (high, ob))
    bpy.context.view_layer.objects.active = ob
    bk.use_selected_to_active = True
    bpy.ops.object.bake(type=kind_)
    a = pixels(img).copy()
    # where no ray hit: bake the lighter model by itself, with its own copy of the picture, and use that
    me.materials[0] = mat
    t2 = N.get("SelfTarget") or node("ShaderNodeTexImage", name="SelfTarget")
    img2 = bpy.data.images.new(PET + "_self_" + suffix, RES, RES, alpha=True)
    if noncolor:
        img2.colorspace_settings.name = "Non-Color"
    t2.image = img2
    N.active = t2
    ob.select_set(True)
    high.select_set(False)
    high.hide_render = True
    bk.use_selected_to_active = False
    bpy.ops.object.bake(type=kind_)
    b = pixels(img2).copy()
    me.materials[0] = low_mat
    low_mat.node_tree.nodes.active = target
    N.active = orig_col.node
    high.hide_render = False
    miss = a[..., 3] < 0.5
    if kind_ == "EMIT":                      # a ray that slips past the model brings back black: the animal has none that dark
        dark = (a[..., :3].max(-1) < 0.004) & (b[..., :3].max(-1) > 0.05)
        miss |= dark
    else:
        miss |= a[..., 2] < 0.25
    a[miss] = b[miss]
    a[..., 3] = 1.0
    return img, a, float(miss[b[..., 3] > 0.5].mean()) if (b[..., 3] > 0.5).any() else 0.0


def keep_image(img, a, suffix):
    img.pixels.foreach_set(np.ascontiguousarray(a, dtype=np.float32).ravel())
    img.update()
    img.filepath_raw = os.path.join(OUT, PET + "_" + suffix + ".png")
    img.file_format = "PNG"
    img.save()
    paths[suffix] = img.filepath_raw


if os.environ.get("WEIGHTS") == "1":         # each bone's hold as a color, to check the rig
    tint = {"Root": (0.75, 0.75, 0.75), "Head": (1.0, 0.25, 0.25), "Tail": (0.2, 0.8, 0.3), "Chest": (0.95, 0.75, 0.55)}
    lc = [(0.2, 0.4, 1.0), (1.0, 0.8, 0.1), (0.8, 0.3, 0.9), (0.1, 0.8, 0.9), (1.0, 0.5, 0.0), (0.5, 0.2, 0.1), (0.6, 1.0, 0.4)]
    cols_ = np.array([tint.get(n, lc[i % len(lc)]) for i, n in enumerate(SOFT)])
    vc = hm.color_attributes.new("weights", "FLOAT_COLOR", "POINT")
    rgb_ = holds(np.array([v.co[:] for v in hm.vertices])) @ cols_
    for i_ in range(len(hm.vertices)):
        vc.data[i_].color = (*rgb_[i_], 1.0)
    L.new(node("ShaderNodeVertexColor", layer_name="weights").outputs["Color"], mix.inputs["A"])

img_c, A_c, missed = bake("EMIT", mix.outputs["Result"], "color")
img_n, A_n, _ = bake("NORMAL", stud_nrm, "normal", noncolor=True)
if EYES:
    for slot, (x0, y0, pic) in eyekit.paint_strip(RES, EYES, EYE, EYE["lid"], EYE["rim"]).items():
        h_, w_ = pic.shape[:2]
        x1, y1 = min(RES, x0 + w_), min(RES, y0 + h_)
        xa, ya = max(0, x0), max(0, y0)
        A_c[ya:y1, xa:x1, :3] = pic[ya - y0:y1 - y0, xa - x0:x1 - x0]
    cut = int(TOP * RES) + 1
    A_n[cut:, :, :3] = (0.5, 0.5, 1.0)
keep_image(img_c, A_c, "color")
keep_image(img_n, A_n, "normal")
glow_px = 0.0
if glow_col is not None or EYE.get("glow"):
    if glow_col is not None:
        img_g, A_g, _ = bake("EMIT", glow_col, "glow", noncolor=True)
    else:
        img_g = bpy.data.images.new(PET + "_glow", RES, RES, alpha=True)
        img_g.colorspace_settings.name = "Non-Color"
        A_g = np.zeros((RES, RES, 4), dtype=np.float32)
        A_g[..., 3] = 1.0
    if EYES:
        A_g[int(TOP * RES) + 1:, :, :3] = 0.0
        if EYE.get("glow"):                  # eyes that shine: the picture's own brightness, but not its darks
            for e in EYES:
                u0, v0, u1, v1 = eyekit._rect(e.side)
                box_ = A_c[int(v0 * RES):int(v1 * RES), int(u0 * RES):int(u1 * RES), :3]
                A_g[int(v0 * RES):int(v1 * RES), int(u0 * RES):int(u1 * RES), :3] = np.clip(box_.max(-1, keepdims=True) * float(EYE["glow"]), 0, 1)
    glow_px = float((A_g[..., 0] > 0.3).mean())
    keep_image(img_g, A_g, "glow")
elif os.path.exists(os.path.join(OUT, PET + "_glow.png")):
    os.remove(os.path.join(OUT, PET + "_glow.png"))
final = bpy.data.materials.new(NAME)
final.use_nodes = True
fn = final.node_tree
fb = fn.nodes["Principled BSDF"]
fb.inputs["Roughness"].default_value = 0.55
c_ = fn.nodes.new("ShaderNodeTexImage")
c_.image = bpy.data.images.load(paths["color"])
ni = fn.nodes.new("ShaderNodeTexImage")
ni.image = bpy.data.images.load(paths["normal"])
ni.image.colorspace_settings.name = "Non-Color"
nmap = fn.nodes.new("ShaderNodeNormalMap")
nmap.uv_map = "UVMap"
fn.links.new(c_.outputs["Color"], fb.inputs["Base Color"])
fn.links.new(ni.outputs["Color"], nmap.inputs["Color"])
fn.links.new(nmap.outputs["Normal"], fb.inputs["Normal"])
me.materials.clear()
me.materials.append(final)
me.uv_layers.remove(me.uv_layers["MeshyUV"])
bpy.data.objects.remove(high, do_unlink=True)

# ------------------------------------------------------------------ the bones themselves
ad = bpy.data.armatures.new(NAME)
arm = bpy.data.objects.new(NAME, ad)
sc.collection.objects.link(arm)
bpy.context.view_layer.objects.active = arm
bpy.ops.object.mode_set(mode="EDIT")
for n in BONES:
    eb = ad.edit_bones.new(n)
    eb.head = JOINT[n]
    eb.tail = JOINT[n] + Vector((0, 0, 8 if n not in EYE_BONES else 3))
    eb.roll = 0.0
for n in BONES[1:]:
    ad.edit_bones[n].parent = ad.edit_bones[PARENT[n]]
bpy.ops.object.mode_set(mode="OBJECT")
groups = {n: ob.vertex_groups.new(name=n) for n in BONES}
for vi, hold in enumerate(ALLW):
    for n, w_ in hold.items():
        groups[n].add([vi], w_, "REPLACE")
ob.parent = arm
ob.modifiers.new("Armature", "ARMATURE").object = arm
arm.scale = (WORLD, WORLD, WORLD)

# ------------------------------------------------------------------ clips
ORDER = []
while len(ORDER) < len(BONES):
    for n in BONES:
        if n not in ORDER and (n == "Root" or PARENT[n] in ORDER):
            ORDER.append(n)
bpy.context.view_layer.objects.active = arm
PB = arm.pose.bones
for pb_ in PB:
    pb_.rotation_mode = "QUATERNION"
RQ = ad.bones["Root"].matrix_local.to_quaternion()
X, Y, Z = Vector((1, 0, 0)), Vector((0, 1, 0)), Vector((0, 0, 1))
TAU = math.tau


def q(axis, deg):
    return Quaternion(axis, math.radians(deg))


def nose_down(deg):
    return q(X, deg)


def roll(deg):          # tip toward its left (+x)
    return q(Y, deg)


def yaw(deg):           # turn its front toward its left
    return q(Z, deg)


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


def bump(f, a, b, sharp=1.0):
    """0 up to 1 and back to 0 between frames a and b."""
    if f <= a or f >= b:
        return 0.0
    return math.sin(math.pi * (f - a) / float(b - a)) ** sharp


def hop(f, a, b, high_):
    """One jump between frames a and b: how far off the ground (units of an animal 100 tall) at frame f."""
    u = clamp((f - a) / float(b - a)) if a <= f <= b else 0.0
    return high_ * 4 * u * (1 - u)


JNP = {n: np.array(JOINT[n]) for n in BONES}
EDGES = np.array([e.vertices[:] for e in me.edges if max(e.vertices) < NV])
E_LEN = np.linalg.norm(V[EDGES[:, 0]] - V[EDGES[:, 1]], axis=1)
EDGES, E_LEN = EDGES[E_LEN > 0.8], E_LEN[E_LEN > 0.8]
WORST = {"v": 1.0, "clip": "", "f": 0, "at": None, "p999": 1.0}
PER_CLIP = {}                                # clip -> {"p999": worst frame's 99.9% edge, "max": worst edge, "f": its frame, turns}


class Pose:
    """One frame. The whole animal: lean it (Q, keep it to a degree or two), turn it on the spot (spin, degrees),
    lift it (up, in units of an animal 100 tall). Its bones: r(name, turn) turns a soft bone about its joint, on top
    of its parent; a bone the animal does not have is ignored, so one set of clips serves every animal. Its face:
    face(...) below. Afterwards the animal is put down so its lowest point touches the ground, plus `up`: it never
    sinks into the floor."""

    def __init__(self):
        self.Q = Quaternion()
        self.spin = 0.0
        self.up = 0.0
        self.rel = {}
        self.f = {s: {"up": 0.0, "lo": 0.0, "meet": eyekit.MEET, "tilt": 0.0, "lotilt": 0.0, "look": [0.0, 0.0]} for s in "LR"}

    def r(self, name, quat):
        if name in JOINT and name not in EYE_BONES:
            self.rel[name] = quat @ self.rel.get(name, Quaternion())

    def face(self, up=None, lo=None, meet=None, tilt=None, lotilt=None, look=None, side="LR"):
        """The eyes. up, lo: how far the upper and lower lid are closed (0 as they rest, 1 shut, under 0 opened wider).
        meet: where they meet when shut, degrees up from the middle (low is a calm shut eye, high an arched happy one).
        tilt: degrees, + an angry brow, - a worried one. look: (degrees toward its left, degrees up)."""
        for s in side:
            for k_, v_ in (("up", up), ("lo", lo), ("meet", meet), ("tilt", tilt), ("lotilt", lotilt)):
                if v_ is not None:
                    self.f[s][k_] = v_
            if look is not None:
                self.f[s]["look"] = list(look)

    def blink(self, k, side="LR"):
        """k = 1: shut, whatever else the face is doing."""
        for s in side:
            self.f[s]["up"] += (1.0 - self.f[s]["up"]) * k
            self.f[s]["lo"] += (1.0 - self.f[s]["lo"]) * k
            self.f[s]["tilt"] *= 1 - 0.6 * k

    def turns(self):
        rel = dict(self.rel)
        for e in EYES:
            s = self.f[e.side]
            sg = 1.0 if e.side == "L" else -1.0
            th_u = e.open_up + (s["meet"] - e.open_up) * s["up"]
            th_l = e.open_lo + (s["meet"] - 0.8 - e.open_lo) * s["lo"]
            ex, ey, ez = Vector(e.x), Vector(e.y), Vector(e.z)
            rel["LidU" + e.side] = q(ez, sg * s["tilt"]) @ q(ex, e.open_up - th_u)
            rel["LidD" + e.side] = q(ez, sg * s["lotilt"]) @ q(ex, e.open_lo - th_l)
            rel["Eye" + e.side] = q(ey, s["look"][0]) @ q(ex, -s["look"][1])
        return rel

    def solve(self):
        rel = self.turns()
        rot, pos = {"Root": yaw(self.spin) @ self.Q}, {"Root": Vector((0, 0, 0))}
        for n in ORDER[1:]:
            p = PARENT[n]
            rot[n] = rot[p] @ rel.get(n, Quaternion())
            pos[n] = pos[p] + rot[p] @ (JOINT[n] - JOINT[p])
        bent = np.zeros_like(V)
        for b, n in enumerate(SOFT):
            sel = W[:, b] > 0
            if sel.any():
                bent[sel] += W[sel, b:b + 1] * ((V[sel] - JNP[n]) @ np.array(rot[n].to_matrix()).T + np.array(pos[n]))
        return rel, rot, bent

    def apply(self, f, clip=""):
        rel, rot, bent = self.solve()
        low = float(bent[:, 2].min())
        r_ = np.linalg.norm(bent[EDGES[:, 0]] - bent[EDGES[:, 1]], axis=1) / E_LEN
        i_ = int(r_.argmax())
        if r_[i_] > WORST["v"]:
            WORST.update(v=float(r_[i_]), clip=clip, f=f, at=tuple(np.round((V[EDGES[i_, 0]] + V[EDGES[i_, 1]]) / 2).astype(int)))
        p999 = float(np.quantile(r_, 0.999))
        WORST["p999"] = max(WORST["p999"], p999)
        pc = PER_CLIP.setdefault(clip, {"p999": 1.0, "max": 1.0, "f": 0, "turn": {}})
        if p999 > pc["p999"]:
            pc["p999"], pc["f"] = p999, f
        pc["max"] = max(pc["max"], float(r_[i_]))
        for n_, qq in self.rel.items():          # how far each soft bone is turned from its parent on this frame
            kind = "Leg" if n_.startswith("Leg") else n_
            if kind in TURN_MAX or kind in ("Chest",) or n_ in [x["name"] for x in EXTRA]:
                d_ = math.degrees(qq.angle)
                d_ = 360.0 - d_ if d_ > 180.0 else d_
                pc["turn"][kind] = max(pc["turn"].get(kind, 0.0), d_)
        lean = math.degrees(self.Q.angle)
        pc["turn"]["(lean)"] = max(pc["turn"].get("(lean)", 0.0), 360.0 - lean if lean > 180.0 else lean)
        PB["Root"].rotation_quaternion = RQ.inverted() @ rot["Root"] @ RQ
        PB["Root"].location = RQ.inverted() @ Vector((0, 0, -low + self.up))
        PB["Root"].keyframe_insert("location", frame=f)
        for n in BONES:
            if n != "Root":
                PB[n].rotation_quaternion = RQ.inverted() @ rel.get(n, Quaternion()) @ RQ
            PB[n].keyframe_insert("rotation_quaternion", frame=f)


ns = dict(math=math, TAU=TAU, q=q, X=X, Y=Y, Z=Z, nose_down=nose_down, roll=roll, yaw=yaw, clamp=clamp, ease=ease,
          seg=seg, bump=bump, hop=hop, REVEAL=CFG.get("reveal", "spin"), LEGS=[l["name"] for l in LEGS],
          HAS=set(BONES), CFG=CFG)
exec(compile(open(os.path.join(HERE, "meshy_clips.py")).read(), "meshy_clips.py", "exec"), ns)
anim = arm.animation_data_create()
done = []
for name, frames, fn_ in ns["CLIPS"] + [("FaceTest", len(ns["FACES"]) - 1, None)]:
    act = bpy.data.actions.new(name)
    anim.action = act
    for f in range(frames + 1):
        p = Pose()
        if fn_ is None:
            ns["FACES"][f][1](p)
        else:
            fn_(p, f)
        p.apply(f, name)
    act.use_fake_user = True
    anim.action = None
    for pb_ in PB:
        pb_.rotation_quaternion = Quaternion()
        pb_.location = (0, 0, 0)
    if fn_ is None:                          # the test faces are for render_face_sheet.py only: no clip is made of them
        continue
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
arm["eyes"] = json.dumps([{"side": e.side, "c": list(e.c), "n": list(e.z), "a": e.a, "w": e.w} for e in EYES])
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(OUT, PET + ".blend"))
print("RESULT %s tris %d (from %d) verts %d, one skin, bones %d %s, %s colors, studs %g tall, res %d, reveal %s, glow %.1f%%, %.2f%% of the bake filled in, glb %.1f MB" % (
    PET, TRIS, HIGH_TRIS, NVERTS, len(BONES), "+".join(SOFT), "clean" if os.path.exists(CLEAN) else "MESHY'S OWN", STUDS_TALL, RES, ns["REVEAL"],
    glow_px * 100, missed * 100, os.path.getsize(glb) / 1e6))
print("RIG " + "; ".join("%s hip %.0f at (%.0f, %.0f)" % (l["name"], l["hip"], l["joint"].x, l["joint"].y) for l in LEGS)
      + (" | tail from y %.0f" % TAIL["y"] if TAIL else " | no tail") + (" | neck %s" % NECK[0] if NECK else " | no neck")
      + (" | chest at %s band %.0f" % (np.round(CHEST["p"]).astype(int).tolist(), CHEST["band"]) if CHEST else ""))
print("STRETCH worst %.3f in %s frame %d at %s, 99.9%% of edges under %.3f" % (WORST["v"], WORST["clip"], WORST["f"], WORST["at"], WORST["p999"]))
for c_, pc in PER_CLIP.items():
    if c_ == "FaceTest":
        continue
    print("CLIP %-8s stretch: 99.9%% of edges under %.3f (worst frame %d), longest edge %.3f; turns %s" % (
        c_, pc["p999"], pc["f"], pc["max"], ", ".join("%s %.1f" % kv for kv in sorted(pc["turn"].items()))))
    for kind, lim in TURN_MAX.items():
        if pc["turn"].get(kind, 0.0) > lim + 0.05:
            print("FAULT: %s %s turns %s %.1f degrees, more than BIBLE.md 9's %.0f" % (PET, c_, kind, pc["turn"][kind], lim))
if WORST["p999"] > MAX_STRETCH:
    print("FAULT: %s stretches too much" % PET)
