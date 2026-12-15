# Skill copy: Builds an animal's mutation looks, each its own model: a whole new texture, add-on pieces, every clip kept.
# From Roll Up Animals (its animal pipeline began in Unbox An Animal, which took it from Steal a Ride).
# Run: tools/one_blender.sh -P art/animals/mutations/mutate.py -- <id> [Mutation ...]   (or mutations/batch.sh <id>)
# Comments below cite the reference game's own BIBLE.md, CLAUDE.md, docs and build steps; the rules they stand
# for are in this skill's manual/14-models-block.md, 15-models-meshy.md and 16-studs-color-texture.md.
"""Build an animal's mutation versions (BIBLE.md 5.4 and 9; copied from Unbox An Animal's art/animals/mutations/mutate.py
for Roll Up Animals, build step 10, and changed: see "Changed for Roll Up Animals" at the end of this text): its own finished, rigged model with a whole new texture and the
mutation's add-on pieces, exported so that every clip of the plain animal plays on it unchanged. Steal a Ride's
art/mounts/mutations/mutate.py (read-only over there) rewritten for the two kinds of animal here.

  tools/one_blender.sh -P art/animals/mutations/mutate.py -- <id> [Mutation ...]
  env  GLB=1 (also <id>_<mu>.glb with the clips)

Reads   art/animals/<id>/out/<id>.blend and its _color / _normal pictures; specs/<id>.json (a brick animal) or <id>/pet.json (a
        Meshy one); art/animals/mutations/fit.json (an animal's own corrections, only where the rules get one wrong).
Writes  art/animals/<id>/mutations/<Mu>/ : <id>_<mu>.fbx, <id>_<mu>.blend (for renders), color.png, rough.png, metal.png,
        normal.png, frames/f<k>.png (the looks that move), info.json. Nothing here uploads anything.

How: the body's UVs are shrunk into the lower-left SUV of the atlas and the new pieces' faces are packed into the freed strips,
so it stays one mesh and one set of pictures. Every texel's color is worked out from where it sits on the animal (mutpat.py).

  a brick animal   each face is one flat color on the 1/4-stud grid, so its studs (the bumps and their shading) are drawn again
                   from the stud tile itself, as sharp as the new texture is; its eyes are the faces inside its spec's eyes
  a Meshy animal   its studs and facets are in its baked normal map, which is kept; how light a color was is read from its
                   picture with the studs' dark lines closed up; its eyeballs and lashes are kept, its eyelids and rims (which
                   share one spot of the atlas) are painted in the look's own colors

Eyes keep their own colors. Nothing glows: a look has no emissive mask, no lights, no Neon.

Changed for Roll Up Animals (step 10, 2026-12-11), each with its reason:
  * paths: art/animals/ (not art/pets/), the stud tile from art/kit/tex, the part name from config/animals.json (this game
    has no ids.json);
  * a Meshy giant is uploaded at pet.json "stands" studs (step 5b), so S is stands / 100 (Unbox: 10 studs, S 0.1);
  * a herd animal's look is 512 (its plain one is 512: bible 9's herd budget), a giant's 1024, roughness and metalness
    half that. Why: 56 animals x 7 models must fit a phone (bible 5.9, measured in step 10);
  * no flipbook frames and no tint mask: every look is one still set of pictures, and its movement is the quiet particle
    effect (bible 9). Why: eight more pictures for each Rainbow and Galaxy look is 896 pictures at 56 animals;
  * the colours come from the look's palette grid (mutpat.PAL, art/animals/mutations/palettes/<Mu>_palette.png and
    .json), the colour layer of bible 9: change a strip and build again to recolour a look;
  * the base model's "Palette" UV map is dropped before the FBX, as export_pet.py does: Roblox gets one UV set."""
import json
import math
import os
import struct
import sys
import time
import zlib

import bmesh
import bpy
import numpy as np
from mathutils import Vector

HERE = os.path.dirname(os.path.abspath(__file__))
PETS = os.path.dirname(HERE)
ROOT = os.path.dirname(os.path.dirname(PETS))
sys.path.insert(0, HERE)
sys.path.insert(0, PETS)
import eyekit  # noqa: E402
import mutkit as MK  # noqa: E402
import mutpat as MP  # noqa: E402

ARGS = sys.argv[sys.argv.index("--") + 1:]
PET = ARGS[0]
MUS = ARGS[1:] or list(MP.LOOKS)
BRICK = os.path.exists(os.path.join(PETS, "specs", PET + ".json"))
SPEC = json.load(open(os.path.join(PETS, "specs", PET + ".json"))) if BRICK else json.load(open(os.path.join(PETS, PET, "pet.json")))
FIT = {}
if os.path.exists(os.path.join(HERE, "fit.json")):
    FIT = json.load(open(os.path.join(HERE, "fit.json"))).get(PET, {})
MP.MOLTEN = bool(FIT.get("molten"))         # (step 15f) a lava animal's Lava look runs molten (mutpat.look_lava)
S = 1.0 if BRICK else float(SPEC.get("stands", 10.0)) / 100.0   # Blender units -> studs of the uploaded model (a Meshy giant
                                                                  # is 100 units tall and uploaded "stands" studs: step 5b)
SUV, PAD = 0.875, 2
# (round four) one of the rare four (config economy rare.animals): its looks are its plain one's size (block 512, Meshy
# 1024, pet.json / spec "res"), whatever its rarity: a Secret or a Divine there is a field animal, not a giant
RARE4 = SPEC.get("name", "") in json.load(open(os.path.join(ROOT, "config", "economy.json"))).get("rare", {}).get("animals", {})   # (skill copy) none is fine
BIG = SPEC["rarity"] in ("Secret", "Divine") and not RARE4
RES = 2048 if BIG else (512 if BRICK and not SPEC.get("giant") else 1024)   # color and normal (a herd animal 512, its plain one's size; a giant 1024, block or Meshy: step 11a)
if RARE4:
    RES = int(SPEC.get("res", 512 if BRICK else 1024))
HRES = RES // 2                              # roughness and metalness
FRES = 1024 if BIG else 512                  # flipbook frames
RELIEF = 2.0
T0 = time.time()


def log(*a):
    print("[mutate %s %.1fs]" % (PET, time.time() - T0), *a, flush=True)


# ------------------------------------------------------------------ files

def write_png(path, arr):
    """arr: uint8 (H, W) / (H, W, 3) / (H, W, 4), row 0 = the BOTTOM (Blender's order); written top-down."""
    arr = np.ascontiguousarray(arr[::-1])
    h, w = arr.shape[:2]
    c = 1 if arr.ndim == 2 else arr.shape[2]
    raw = b"".join(b"\x00" + arr[y].tobytes() for y in range(h))

    def chunk(t, d):
        return struct.pack(">I", len(d)) + t + d + struct.pack(">I", zlib.crc32(t + d) & 0xFFFFFFFF)
    with open(path, "wb") as f:
        f.write(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, {1: 0, 3: 2, 4: 6}[c], 0, 0, 0))
                + chunk(b"IDAT", zlib.compress(raw, 7)) + chunk(b"IEND", b""))


def u8(x):
    return (np.clip(x, 0, 1) * 255 + 0.5).astype(np.uint8)


def image_px(img):
    w, h = img.size
    a = np.empty(w * h * 4, dtype=np.float32)
    img.pixels.foreach_get(a)
    return a.reshape(h, w, 4)


def sample(img, uv, wrap=False):
    """img (H, W, C) bottom-up, uv (n, 2) -> (n, C), bilinear."""
    h, w = img.shape[:2]
    x, y = uv[:, 0] * w - 0.5, uv[:, 1] * h - 0.5
    if not wrap:
        x, y = np.clip(x, 0, w - 1), np.clip(y, 0, h - 1)
    x0, y0 = np.floor(x).astype(int), np.floor(y).astype(int)
    fx, fy = (x - x0)[:, None], (y - y0)[:, None]
    x1, y1 = x0 + 1, y0 + 1
    if wrap:
        x0, x1, y0, y1 = x0 % w, x1 % w, y0 % h, y1 % h
    else:
        x1, y1 = np.minimum(x1, w - 1), np.minimum(y1, h - 1)
    return (img[y0, x0] * (1 - fx) * (1 - fy) + img[y0, x1] * fx * (1 - fy) + img[y1, x0] * (1 - fx) * fy
            + img[y1, x1] * fx * fy)


def shrink(img, n):
    """Box-filter an image down to about n x n (the stud tile, so it does not alias)."""
    f = max(1, img.shape[0] // max(8, n))
    h, w = img.shape[0] // f * f, img.shape[1] // f * f
    return img[:h, :w].reshape(h // f, f, w // f, f, -1).mean((1, 3))


def spread(a, r, fn):
    """A running max or min over a (2r + 1) square."""
    for ax in (0, 1):
        o = a.copy()
        for d in range(1, r + 1):
            o = fn(o, fn(np.roll(a, d, ax), np.roll(a, -d, ax)))
        a = o
    return a


# ------------------------------------------------------------------ rasteriser

def rasterize(tris_uv, res):
    """tris_uv (F, 3, 2) in 0..1 -> face id (res, res) int32 (-1 empty) and barycentrics (res, res, 3)."""
    fid = np.full((res, res), -1, dtype=np.int32)
    bary = np.zeros((res, res, 3), dtype=np.float32)
    px = tris_uv * res
    for f in range(len(px)):
        (x0, y0), (x1, y1), (x2, y2) = px[f]
        den = (y1 - y2) * (x0 - x2) + (x2 - x1) * (y0 - y2)
        if abs(den) < 1e-9:
            continue
        xa, xb = max(int(math.floor(min(x0, x1, x2))), 0), min(int(math.ceil(max(x0, x1, x2))), res - 1)
        ya, yb = max(int(math.floor(min(y0, y1, y2))), 0), min(int(math.ceil(max(y0, y1, y2))), res - 1)
        if xb < xa or yb < ya:
            continue
        X, Y = np.meshgrid(np.arange(xa, xb + 1) + 0.5, np.arange(ya, yb + 1) + 0.5)
        l0 = ((y1 - y2) * (X - x2) + (x2 - x1) * (Y - y2)) / den
        l1 = ((y2 - y0) * (X - x2) + (x0 - x2) * (Y - y2)) / den
        l2 = 1.0 - l0 - l1
        ins = (l0 >= -1e-4) & (l1 >= -1e-4) & (l2 >= -1e-4)
        if not ins.any():
            continue
        yy, xx = np.nonzero(ins)
        fid[ya + yy, xa + xx] = f
        bary[ya + yy, xa + xx, 0] = l0[ins]
        bary[ya + yy, xa + xx, 1] = l1[ins]
        bary[ya + yy, xa + xx, 2] = l2[ins]
    return fid, bary


def dilate(img, mask, n=6):
    """Spread the filled texels (mask) outwards n pixels (keeps mip-maps from bleeding the gutters in)."""
    img = img.astype(np.float32).copy()
    sq = img.ndim == 2
    if sq:
        img = img[:, :, None]
    m = mask.copy()
    h, w = m.shape
    for _ in range(n):
        near = np.zeros_like(m)
        for dy in (-1, 0, 1):
            for dx in (-1, 0, 1):
                near |= np.roll(np.roll(m, dy, 0), dx, 1)
        ys, xs = np.nonzero(near & ~m)
        acc, cnt = np.zeros((len(ys), img.shape[2]), dtype=np.float32), np.zeros(len(ys), dtype=np.float32)
        for dy in (-1, 0, 1):
            for dx in (-1, 0, 1):
                yy, xx = (ys + dy) % h, (xs + dx) % w
                ok = m[yy, xx]
                acc += img[yy, xx] * ok[:, None]
                cnt += ok
        img[ys, xs] = acc / np.maximum(cnt, 1)[:, None]
        m[ys, xs] = True
    return img[:, :, 0] if sq else img


def lin2s(c):
    c = np.clip(np.asarray(c, dtype=np.float64), 0, 1)
    return np.where(c <= 0.0031308, c * 12.92, 1.055 * c ** (1 / 2.4) - 0.055)


LUM = np.array([0.299, 0.587, 0.114])


# ------------------------------------------------------------------ the animal

def load_pet():
    bpy.ops.wm.open_mainfile(filepath=os.path.join(PETS, PET, "out", PET + ".blend"))
    arm = next(o for o in bpy.data.objects if o.type == "ARMATURE")
    mesh = next(o for o in bpy.data.objects if o.type == "MESH")
    for o in list(bpy.data.objects):
        if o not in (arm, mesh):
            bpy.data.objects.remove(o)
    arm.data.pose_position = "REST"
    if arm.animation_data:
        arm.animation_data.action = None
    bpy.context.view_layer.update()
    return arm, mesh


def pictures(mesh):
    nt = mesh.data.materials[0].node_tree
    color = normal = None
    for lk in nt.links:
        if lk.to_node.type == "BSDF_PRINCIPLED" and lk.to_socket.name == "Base Color" and lk.from_node.type == "TEX_IMAGE":
            color = lk.from_node.image
        if lk.to_node.type == "NORMAL_MAP" and lk.from_node.type == "TEX_IMAGE":
            normal = lk.from_node.image
    return color, normal


bpy.context.preferences.filepaths.save_version = 0     # no .blend1 copies: the disk is nearly full
arm, mesh0 = load_pet()
me = mesh0.data
TO_ARM = arm.matrix_world.inverted() @ mesh0.matrix_world
V = np.array([tuple(TO_ARM @ v.co) for v in me.vertices], dtype=np.float64) * S
POLYS = [tuple(p.vertices) for p in me.polygons]
LOOPS = [tuple(p.loop_indices) for p in me.polygons]
LV = np.array([lp.vertex_index for lp in me.loops])
uvl = me.uv_layers["UVMap"].data
UV = np.array([tuple(uvl[i].uv) for i in range(len(me.loops))], dtype=np.float64)
GN = {g.index: g.name for g in mesh0.vertex_groups}
WEIGHTS = [{GN[g.group]: g.weight for g in v.groups if g.weight > 0} for v in me.vertices]
JOINTS = {b.name: Vector(b.head_local) * S for b in arm.data.bones}
cimg, nimg = pictures(mesh0)
C0, N0 = image_px(cimg), image_px(nimg)
NP = len(POLYS)
FN = np.zeros((NP, 3))
AREA = np.zeros(NP)
for i, f in enumerate(POLYS):
    p = V[list(f)]
    n = sum((np.cross(p[k] - p[0], p[k + 1] - p[0]) for k in range(1, len(f) - 1)), np.zeros(3))
    AREA[i] = np.linalg.norm(n) / 2
    FN[i] = n / max(np.linalg.norm(n), 1e-12)
LID = np.array([all(max(WEIGHTS[v], key=WEIGHTS[v].get).startswith("Lid") for v in f) if BRICK else False for f in POLYS])
EYEP = np.zeros(NP, dtype=bool)              # a Meshy animal's modeled eyes: ball, lids, rim
if not BRICK and "part" in me.attributes:
    EYEP = np.array([d.value == 1 for d in me.attributes["part"].data])
EYES = []                                    # (middle, way out, half width, half height)
KEEPP = np.zeros(NP, dtype=bool)
if BRICK:
    B, STUDS = float(SPEC["brick"]), int(SPEC.get("studs") or 1)
    for e in SPEC.get("eyes", []):
        ax = "xyz".index(e["plane"])
        ua = 1 if ax == 0 else 0
        u0, v0, u1, v1 = e["rect"]
        c, n = np.zeros(3), np.zeros(3)
        c[ax], c[ua], c[2], n[ax] = e["at"], (u0 + u1) / 2, (v0 + v1) / 2, e["side"]
        EYES.append((tuple(c * B), tuple(n), (u1 - u0) / 2 * B, (v1 - v0) / 2 * B))
        for i, f in enumerate(POLYS):
            p = V[list(f)] / B
            if not LID[i] and FN[i] @ n > 0.9 and (np.abs(p[:, ax] - e["at"]) < 0.08).all() and (p[:, ua] > u0 - 0.02).all() \
                    and (p[:, ua] < u1 + 0.02).all() and (p[:, 2] > v0 - 0.02).all() and (p[:, 2] < v1 + 0.02).all():
                KEEPP[i] = True
    COLS = np.array([lin2s(me.attributes["col"].data[l[0]].color[:3]) for l in LOOPS])
    NAMES = list(SPEC["colors"])
    HEX = np.array([[int(h.lstrip("#")[i:i + 2], 16) / 255.0 for i in (0, 2, 4)] for h in SPEC["colors"].values()])
    CNAME = [NAMES[int(np.abs(HEX - c).sum(1).argmin())] for c in COLS]
    total = AREA[~LID].sum()
    BLUSHP = np.zeros(NP, dtype=bool)
    for nm in NAMES:
        mine = np.array([c == nm for c in CNAME]) & ~LID & ~KEEPP
        if any(k in nm for k in ("pink", "blush", "cheek")) and AREA[mine].sum() < 0.05 * total:
            BLUSHP |= mine & np.array([MK.klass(max(WEIGHTS[f[0]], key=WEIGHTS[f[0]].get)) in ("head", "face", "torso") and n[2] < 0.5
                                       for f, n in zip(POLYS, FN)])
    TONEP = COLS @ LUM
    by = {}
    for i in range(NP):
        if not LID[i] and not KEEPP[i]:
            by[CNAME[i]] = by.get(CNAME[i], 0.0) + AREA[i]
    MAIN = float(HEX[NAMES.index(max(by, key=by.get))] @ LUM)
else:
    for e in SPEC.get("eyes", []):
        EYES.append((tuple(np.array(e["c"]) * S), tuple(e["n"]), e["a"] * S * e.get("w", 0.9), e["a"] * S))
BODYP = [POLYS[i] for i in range(NP) if not LID[i] and not EYEP[i]]
BODY = MK.Body(V, BODYP, WEIGHTS, JOINTS, EYES, FIT)
log("%d faces, U %.2f, %s, %.1f x %.1f x %.1f studs, eyes %d" % (
    NP, BODY.U, "upright" if BODY.upright else "on all fours", *(BODY.hi - BODY.lo), len(EYES)))

# body triangles (fans) with their loop ids; a Meshy animal's eyes are painted as a strip, not by place
BT, BTF = [], []
for fi, ls in enumerate(LOOPS):
    if EYEP[fi]:
        continue
    for k in range(1, len(ls) - 1):
        BT.append((ls[0], ls[k], ls[k + 1]))
        BTF.append(fi)
BT, BTF = np.array(BT), np.array(BTF)
NBT = len(BT)
tp = V[LV[BT]]
a3 = 0.5 * np.linalg.norm(np.cross(tp[:, 1] - tp[:, 0], tp[:, 2] - tp[:, 0]), axis=1)
tu = UV[BT] * SUV * RES
a2 = 0.5 * np.abs((tu[:, 1, 0] - tu[:, 0, 0]) * (tu[:, 2, 1] - tu[:, 0, 1]) - (tu[:, 2, 0] - tu[:, 0, 0]) * (tu[:, 1, 1] - tu[:, 0, 1]))
D_BODY = math.sqrt(a2.sum() / max(a3.sum(), 1e-6))
log("%.1f px a stud on the body, %.1f px on an animal of its height" % (D_BODY, D_BODY * BODY.H))

# the tangent frame of every body triangle (its stud bumps are drawn in it)
e1, e2 = tp[:, 1] - tp[:, 0], tp[:, 2] - tp[:, 0]
d1, d2 = UV[BT[:, 1]] - UV[BT[:, 0]], UV[BT[:, 2]] - UV[BT[:, 0]]
det = d1[:, 0] * d2[:, 1] - d2[:, 0] * d1[:, 1]
sg = np.where(np.abs(det) > 1e-14, np.sign(det), 1.0)
TT = (e1 * d2[:, 1:2] - e2 * d1[:, 1:2]) * sg[:, None]
TN = FN[BTF]
TT -= TN * np.einsum("ij,ij->i", TT, TN)[:, None]
TT /= np.maximum(np.linalg.norm(TT, axis=1), 1e-12)[:, None]
TB = np.cross(TN, TT) * sg[:, None]

if BRICK:
    TEX = os.path.join(ROOT, "art", "kit", "tex")
    tc = bpy.data.images.load(os.path.join(TEX, "stud_color.png"))
    tn = bpy.data.images.load(os.path.join(TEX, "stud_normal.png"))
    TILE_C, TILE_N = image_px(tc)[..., :3].astype(np.float64), image_px(tn)[..., :3].astype(np.float64)
    if tc.colorspace_settings.name != "Non-Color":
        pass                                 # `pixels` gives the stored values: already sRGB
else:
    lum0 = (C0[..., :3] @ LUM).astype(np.float32)
    r_ = max(2, round(C0.shape[0] / 1024 * 3))
    FLAT0 = spread(spread(lum0, r_, np.maximum), r_, np.minimum)      # the picture without the studs' dark lines
    DET0 = np.clip(lum0 / np.maximum(FLAT0, 0.02), 0.2, 1.0)
    inside = np.zeros(lum0.shape, dtype=bool)
    fid_, _ = rasterize(UV[BT], C0.shape[0])
    inside = fid_ >= 0
    hist, edges_ = np.histogram(FLAT0[inside], bins=24, range=(0, 1))
    hist = np.convolve(hist, [0.25, 0.5, 0.25], "same")
    MAIN = float((edges_[hist.argmax()] + edges_[hist.argmax() + 1]) / 2)
log("main tone %.2f" % MAIN)
GLOW = os.path.join(PETS, PET, "out", PET + "_glow.png")
if os.path.exists(GLOW):                     # what glows on the plain animal glows on its looks (the reference game's designer: "Keep their glow"): the same
    g_ = bpy.data.images.load(GLOW)          # mask, moved to where the body's part of a look's atlas is; one for all six
    g_.colorspace_settings.name = "Non-Color"
    G0 = image_px(g_)[..., :1]
    yy_, xx_ = np.mgrid[0:512, 0:512]
    uv_ = np.stack([(xx_.ravel() + 0.5) / 512, (yy_.ravel() + 0.5) / 512], 1) / SUV
    in_ = (uv_ < 1.0).all(1)
    g512 = np.zeros((512 * 512, 1))
    g512[in_] = sample(G0, uv_[in_])
    g512 = np.repeat(g512.reshape(512, 512, 1), 3, 2)
    os.makedirs(os.path.join(PETS, PET, "mutations"), exist_ok=True)
    GLOW = os.path.join(PETS, PET, "mutations", "glow.png")
    write_png(GLOW, u8(g512))
    log("glows: %.1f%% of its atlas" % (100 * (g512[..., 0] > 0.3).mean()))
else:
    GLOW = None


def retone(t):
    """Its main color is 0.5; what was lighter or darker stays lighter or darker."""
    m = min(max(MAIN, 0.04), 0.96)
    return np.where(t <= m, 0.16 + 0.34 * t / m, 0.5 + 0.5 * (t - m) / (1 - m))


# ------------------------------------------------------------------ packing the add-ons

def pack_faces(faces2d, D, rects):
    """Shelf-pack each face's outline (studs) at D px a stud into rects [(x0, y0, x1, y1)] px -> offsets in px, or None."""
    items = []
    for i, pts in enumerate(faces2d):
        mn = pts.min(0)
        sz = (pts.max(0) - mn) * D
        items.append((i, mn, max(1, int(math.ceil(sz[0]))) + 2 * PAD, max(1, int(math.ceil(sz[1]))) + 2 * PAD))
    out = [None] * len(faces2d)
    ri = 0
    x0, y0, x1, y1 = rects[0]
    cx, cy, shelf = x0, y0, 0
    for i, mn, w, h in sorted(items, key=lambda it: -it[3]):
        while True:
            if cx + w <= x1 and cy + h <= y1:
                out[i] = (cx + PAD - mn[0] * D, cy + PAD - mn[1] * D)
                cx += w
                shelf = max(shelf, h)
                break
            if cx > x0 and cy + shelf + h <= y1:
                cy += shelf
                cx, shelf = x0, 0
                continue
            ri += 1
            if ri >= len(rects):
                return None
            x0, y0, x1, y1 = rects[ri]
            cx, cy, shelf = x0, y0, 0
    return out


def face_plane(pts):
    """A face's outline on its own plane, turned so its longest side lies along x (it packs tighter)."""
    n = sum((np.cross(pts[k] - pts[0], pts[k + 1] - pts[0]) for k in range(1, len(pts) - 1)), np.zeros(3))
    n = n / max(np.linalg.norm(n), 1e-12)
    k = max(range(len(pts)), key=lambda i: np.linalg.norm(pts[(i + 1) % len(pts)] - pts[i]))
    e = pts[(k + 1) % len(pts)] - pts[k]
    e = e - n * e.dot(n)
    e = e / max(np.linalg.norm(e), 1e-12)
    f = np.cross(n, e)
    return np.stack([(pts - pts[0]) @ e, (pts - pts[0]) @ f], axis=1)


# ------------------------------------------------------------------ one look

def hidden(p):
    """Which corners of a piece nobody can ever see: sunk into the very skin that holds it, or inside another puff of its cloud."""
    hold = BODY.skin(p["anchor"])
    mine = max(hold, key=hold.get)
    out = []
    for v in p["verts"]:
        q = Vector(v)
        loc, n, i, dist = BODY.bvh.find_nearest(q)
        deep = (q - loc).dot(n) < 0 and dist > 0.02 * BODY.U and BODY.pb[i] == mine
        for c, r in p.get("within", ()):
            deep = deep or (q - c).length < 0.80 * r
        out.append(deep)
    return out


def build(mu, arm, mesh0):
    out_dir = os.path.join(PETS, PET, "mutations", mu)
    os.makedirs(os.path.join(out_dir, "frames"), exist_ok=True)
    pieces = MK.plan(mu, BODY)
    warns = MK.audit(BODY, pieces)
    for w in warns:
        log(mu, "CHECK", w)

    A_V, A_F, A_T, A_PIECE, A_MAT, A_FP, A_SM, A_EDGE = [], [], [], [], [], [], [], []
    for pi, p in enumerate(pieces):
        base = len(A_V)
        pv = np.array(p["verts"])
        vol = sum(np.dot(pv[f[0]], np.cross(pv[f[k]], pv[f[k + 1]])) for f in p["faces"] for k in range(1, len(f) - 1))
        A_V += p["verts"]
        A_T += p["t"]
        A_PIECE += [pi] * len(p["verts"])
        gone = hidden(p)
        for j_, f in enumerate(p["faces"]):
            if all(gone[i] for i in f):
                continue
            f = tuple(reversed(f)) if vol < 0 else tuple(f)      # every piece faces outward: Roblox draws one side only
            A_EDGE.append(j_ in p.get("edge", ()))
            A_F.append(tuple(base + i for i in f))
            A_MAT.append(p["mat"])
            A_FP.append(pi)
            A_SM.append(bool(p.get("smooth")))
    A_V = np.array(A_V, dtype=np.float64).reshape(-1, 3)
    A_T = np.array(A_T, dtype=np.float64)

    lim = int(SUV * RES) + 2
    rects = [(2, lim, RES - 2, RES - 2), (lim, 2, RES - 2, lim - 2)]
    faces2d = [face_plane(A_V[list(f)]) for f in A_F]
    D = min(D_BODY * 0.9, 120.0)
    offs = None
    while D > 3 and A_F:
        offs = pack_faces(faces2d, D, rects)
        if offs is not None:
            break
        D *= 0.9
    if A_F and offs is None:
        raise SystemExit("the add-ons do not fit the atlas")
    A_UV = [[((x * D + ox) / RES, (y * D + oy) / RES) for x, y in f2] for f2, (ox, oy) in zip(faces2d, offs or [])]

    # ---- the texel tables: the body's triangles, then the add-ons'
    au, ap, at, am, apc = [], [], [], [], []
    for fi, f in enumerate(A_F):
        # fan from a corner is wrong for a concave face (a bolt): cut it the way Blender will
        idxs = [(0, k, k + 1) for k in range(1, len(f) - 1)]
        if len(f) > 4:
            from mathutils.geometry import tessellate_polygon
            idxs = [tuple(t) for t in tessellate_polygon([[Vector(A_V[v]) for v in f]])]
        for idx in idxs:
            au.append([A_UV[fi][j] for j in idx])
            ap.append(A_V[[f[j] for j in idx]])
            at.append(A_T[[f[j] for j in idx]] - (2.0 if A_EDGE[fi] else 0.0))
            am.append(A_MAT[fi])
            apc.append(A_FP[fi])
    n_at = len(au)
    all_uv = np.concatenate([UV[BT] * SUV, np.array(au)]) if n_at else UV[BT] * SUV
    all_pos = np.concatenate([V[LV[BT]], np.array(ap)]) if n_at else V[LV[BT]]
    tri_t = np.concatenate([np.zeros((NBT, 3)), np.array(at)]) if n_at else np.zeros((NBT, 3))
    tri_m = np.concatenate([np.full(NBT, MP.BODY), np.array(am)]) if n_at else np.full(NBT, MP.BODY)
    tri_p = np.concatenate([np.full(NBT, -1), np.array(apc)]) if n_at else np.full(NBT, -1)
    tri_n = np.cross(all_pos[:, 1] - all_pos[:, 0], all_pos[:, 2] - all_pos[:, 0])
    tri_n /= np.maximum(np.linalg.norm(tri_n, axis=1), 1e-12)[:, None]

    def tables(res):
        fid, bary = rasterize(all_uv, res)
        m = fid >= 0
        f = fid[m]
        b = bary[m].astype(np.float64)
        P = np.einsum("ij,ijk->ik", b, all_pos[f])
        tuv = (np.stack(np.nonzero(m)[::-1], axis=1) + 0.5) / res
        isb = f < NBT
        fb = f[isb]
        pf = BTF[fb]
        T = {"P": P / BODY.U, "N": tri_n[f], "mat": tri_m[f].copy(), "t": np.einsum("ij,ij->i", b, tri_t[f]), "piece": tri_p[f]}
        n = len(f)
        base, nrm = np.ones((n, 3)) * 0.8, np.tile(np.array([0.5, 0.5, 1.0]), (n, 1))
        detail, tone, blush = np.ones(n), np.full(n, 0.5), np.zeros(n)
        uv0 = tuv[isb] / SUV
        base[isb] = sample(C0, uv0)[:, :3]
        if BRICK:
            Pb = P[isb]
            N = FN[pf]
            ax = np.abs(N).argmax(1)
            a = np.array([1, 0, 0])[ax]
            c = np.array([2, 2, 1])[ax]
            r = np.arange(len(pf))
            uvt = np.stack([Pb[r, a], Pb[r, c]], 1) / (B / STUDS)
            k = int(1.5 * D_BODY * res / RES * B / STUDS)
            detail[isb] = sample(shrink(TILE_C, k), uvt, wrap=True) @ LUM
            tn_ = sample(shrink(TILE_N, k), uvt, wrap=True) * 2 - 1
            off = np.zeros((len(pf), 3))
            off[r, a], off[r, c] = tn_[:, 0], tn_[:, 1]
            w = N + off * RELIEF
            w /= np.linalg.norm(w, axis=1)[:, None]
            nrm[isb] = np.stack([np.einsum("ij,ij->i", w, TT[fb]), np.einsum("ij,ij->i", w, TB[fb]), np.einsum("ij,ij->i", w, N)], 1) * 0.5 + 0.5
            tone[isb] = retone(TONEP[pf])
            blush[isb] = BLUSHP[pf]
            T["mat"][isb] = np.where(KEEPP[pf], MP.KEEP, MP.BODY)
        else:
            nrm[isb] = sample(N0, uv0)[:, :3]
            tone[isb] = retone(sample(FLAT0[..., None], uv0)[:, 0])
            detail[isb] = sample(DET0[..., None], uv0)[:, 0]
        near = np.zeros(n)
        Pb = P[isb]
        for c_, n_, hw, hh in EYES:          # how close to an eye's edge, on the face it is on
            nv_ = np.array(n_, dtype=float) / np.linalg.norm(n_)
            up_ = np.array([0, 0, 1.0]) - nv_ * nv_[2]
            up_ /= max(np.linalg.norm(up_), 1e-9)
            sd_ = np.cross(up_, nv_)
            d_ = Pb - np.array(c_)
            if BRICK:
                q_ = np.hypot(np.maximum(np.abs(d_ @ sd_) - hw, 0), np.maximum(np.abs(d_ @ up_) - hh, 0))
            else:
                q_ = np.maximum(np.hypot((d_ @ sd_) / hw, (d_ @ up_) / hh) - 1.3, 0) * hh
            q_ = np.where(np.abs(d_ @ nv_) < 0.8 * max(hw, hh), q_, 9e9)
            near[isb] = np.maximum(near[isb], MP.sstep(0.85 * max(hw, hh), 0.1 * max(hw, hh), q_))
        src = np.ones((n, 3)) * 0.5
        src[isb] = COLS[pf] if BRICK else base[isb]
        hi_, lo_ = src.max(1), src.min(1)
        c_ = np.maximum(hi_ - lo_, 1e-6)
        hue = np.where(hi_ == src[:, 0], ((src[:, 1] - src[:, 2]) / c_) % 6, np.where(hi_ == src[:, 1], (src[:, 2] - src[:, 0]) / c_ + 2, (src[:, 0] - src[:, 1]) / c_ + 4)) / 6
        sat = np.where(isb, MP.sstep(0.25, 0.75, c_ / np.maximum(hi_, 0.05)) * MP.sstep(0.06, 0.25, hi_), 0.0)
        T.update(base=base, detail=detail, tone=tone, blush=blush, near=near, hue=hue, sat=sat)
        share = [float(h_[isb].mean()) for h_ in MP._hues(T, raw=True)]        # how much of it is red, green, blue: what most of it is, is plain gold
        T["calm"] = np.broadcast_to(np.array([float(1.0 - MP.sstep(0.24, 0.46, np.array([v_]))[0]) for v_ in share]), (n, 3))
        if res == RES:
            log("%s red %.2f green %.2f blue %.2f" % (mu, *share))
        return m, T, nrm

    def strip(res, rgba, metal, rough, k, K):
        """A Meshy animal's eyes: their pictures are kept, their lids and rims painted in the look's colors."""
        if BRICK or not EYES:
            return
        y0 = int((1 - eyekit.BAND) * SUV * res)
        y1, x1 = int(SUV * res), int(SUV * res)
        yy, xx = np.mgrid[y0:y1, 0:x1]
        uv = np.stack([(xx.ravel() + 0.5) / res, (yy.ravel() + 0.5) / res], 1) / SUV
        rgba[y0:y1, 0:x1, :3] = sample(C0, uv)[:, :3].reshape(y1 - y0, x1, 3)
        rgba[y0:y1, 0:x1, 3] = 0.0
        metal[y0:y1, 0:x1] = 0.0
        rough[y0:y1, 0:x1] = 0.30
        for slot in ("up", "lo", "rim", "rimin"):
            u0, v0, u1, v1 = eyekit._rect(slot)
            pd = eyekit.PAD * 0.8
            a0, b0, a1, b1 = [int(round(q * SUV * res)) for q in (u0 - pd, v0 - pd, u1 + pd, v1 + pd)]
            t = np.linspace(0, 1, b1 - b0)
            c = MP.swatch(mu, slot, t, k, K)
            rgba[b0:b1, a0:a1, :3] = c[:, None, :]
            rgba[b0:b1, a0:a1, 3] = 1.0 if mu == "Lava" and slot == "rim" else 0.0
            metal[b0:b1, a0:a1] = MP.SWATCH_METAL.get(mu, 0.0)
            rough[b0:b1, a0:a1] = MP.SWATCH_ROUGH[mu]

    def maps(res, k, K, T, m):
        n_, step_, got = len(T["mat"]), 250000, []
        for a_ in range(0, n_, step_):       # (a 2048 picture in pieces: the Mac has 8 GB)
            got.append(MP.LOOKS[mu]({k_: v_[a_:a_ + step_] for k_, v_ in T.items()}, k, K))
        rgb, alpha, metal, rough = (np.concatenate([g[i_] for g in got]) for i_ in range(4))
        keep = T["mat"] == MP.KEEP
        rgb[keep] = T["base"][keep]
        alpha = alpha.copy()
        alpha[keep], metal[keep], rough[keep] = 0.0, 0.0, 0.32

        def full(x, ch):
            img = np.zeros((res, res, ch), dtype=np.float32)
            img[m] = x.reshape(len(x), ch)
            return dilate(img, m, 6 * res // 1024 + 2)
        rgba, me_, ro = full(np.column_stack([rgb, alpha]), 4), full(metal, 1)[:, :, 0], full(rough, 1)[:, :, 0]
        strip(res, rgba, me_, ro, k, K)
        return rgba, me_, ro

    m, T, nrm = tables(RES)
    K, tint = MP.FRAMES.get(mu, 0), MP.TINT.get(mu)
    rgba, metal, rough = maps(RES, 0, max(K, 1), T, m)
    nimg = np.zeros((RES, RES, 3), dtype=np.float32)
    nimg[m] = nrm
    nimg = dilate(nimg, m, 6 * RES // 1024 + 2)
    nimg[(nimg.sum(2) == 0)] = (0.5, 0.5, 1.0)
    if not BRICK and EYES:
        nimg[int((1 - eyekit.BAND) * SUV * RES) - 1:int(SUV * RES) + 1, :int(SUV * RES)] = (0.5, 0.5, 1.0)
    write_png(os.path.join(out_dir, "color.png"), u8(rgba) if tint else u8(rgba[:, :, :3]))
    write_png(os.path.join(out_dir, "normal.png"), u8(nimg))

    def half(x):
        return x.reshape(HRES, 2, HRES, 2).mean((1, 3))
    write_png(os.path.join(out_dir, "rough.png"), u8(half(rough)))
    if mu in MP.METAL:
        write_png(os.path.join(out_dir, "metal.png"), u8(half(metal)))
    if K:
        fm, FT, _ = tables(FRES)
        for k in range(K):
            fr, _, _ = maps(FRES, k, K, FT, fm)
            write_png(os.path.join(out_dir, "frames", "f%d.png" % (k + 1)), u8(fr[:, :, :3]))

    # ---- the model: the body (UVs shrunk) and the pieces, each held as the skin under it is held
    bm = bmesh.new()
    bm.from_mesh(mesh0.data)
    lay = bm.loops.layers.uv["UVMap"]
    dl = bm.verts.layers.deform.verify()
    for f in bm.faces:
        for lp in f.loops:
            lp[lay].uv = lp[lay].uv * SUV
    gidx = {g.name: g.index for g in mesh0.vertex_groups}
    back = TO_ARM.inverted()
    hold = [BODY.skin(p["anchor"]) for p in pieces]
    if BRICK:
        hold = [{max(h, key=h.get): 1.0} for h in hold]
    nv = []
    for (x, y, z), pi in zip(A_V, A_PIECE):
        v = bm.verts.new(back @ Vector((x / S, y / S, z / S)))
        for b, w in hold[pi].items():
            v[dl][gidx[b]] = w
        nv.append(v)
    bm.verts.ensure_lookup_table()
    made = []
    for fi, f in enumerate(A_F):
        try:
            face = bm.faces.new([nv[i] for i in f])
        except ValueError:
            continue
        face.smooth = A_SM[fi]
        for lp, uv in zip(face.loops, A_UV[fi]):
            lp[lay].uv = uv
        made.append(face)
    bm.normal_update()                       # a face without a normal is cut wrong when it is not convex (a bolt)
    bmesh.ops.triangulate(bm, faces=[f for f in made if len(f.verts) > 4], ngon_method="EAR_CLIP")
    bmesh.ops.delete(bm, geom=[v for v in nv if not v.link_faces], context="VERTS")
    bm.normal_update()
    bm.to_mesh(mesh0.data)
    bm.free()
    mesh0.data.update()
    mesh0.data.calc_loop_triangles()
    tris = len(mesh0.data.loop_triangles)

    def mat_of(name, color_path):
        mt = bpy.data.materials.new(name)
        mt.use_nodes = True
        nt = mt.node_tree
        bsdf = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
        uvn = nt.nodes.new("ShaderNodeUVMap")
        uvn.uv_map = "UVMap"
        want = [(color_path, "Base Color", False)] + ([("metal.png", "Metallic", True)] if mu in MP.METAL else []) + [("rough.png", "Roughness", True)]
        for path, sock, data in want + [("normal.png", None, True)]:
            t = nt.nodes.new("ShaderNodeTexImage")
            t.image = bpy.data.images.load(os.path.join(out_dir, path))
            if data:
                t.image.colorspace_settings.name = "Non-Color"
            nt.links.new(uvn.outputs[0], t.inputs[0])
            if sock:
                nt.links.new(t.outputs["Color"], bsdf.inputs[sock])
            else:
                nm = nt.nodes.new("ShaderNodeNormalMap")
                nm.uv_map = "UVMap"
                nt.links.new(t.outputs["Color"], nm.inputs["Color"])
                nt.links.new(nm.outputs["Normal"], bsdf.inputs["Normal"])
        if GLOW:                             # for the renders only: in the game the mask comes with the look's pack
            g = nt.nodes.new("ShaderNodeTexImage")
            g.image = bpy.data.images.load(GLOW)
            g.image.colorspace_settings.name = "Non-Color"
            nt.links.new(uvn.outputs[0], g.inputs[0])
            mx = nt.nodes.new("ShaderNodeMix")
            mx.data_type, mx.blend_type = "RGBA", "MULTIPLY"
            mx.inputs["Factor"].default_value = 1.0
            base = next(l.from_socket for l in nt.links if l.to_node == bsdf and l.to_socket.name == "Base Color")
            nt.links.new(base, mx.inputs["A"])
            nt.links.new(g.outputs["Color"], mx.inputs["B"])
            nt.links.new(mx.outputs["Result"], bsdf.inputs["Emission Color"])
            bsdf.inputs["Emission Strength"].default_value = 0.9
        return mt

    mt = mat_of("%s_%s" % (PET, mu), os.path.join("frames", "f1.png") if K else "color.png")
    mesh0.data.materials.clear()
    mesh0.data.materials.append(mt)
    for p in mesh0.data.polygons:
        p.material_index = 0
    for a_ in [a for a in mesh0.data.color_attributes]:
        mesh0.data.color_attributes.remove(a_)
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(out_dir, "%s_%s.blend" % (PET, mu.lower())), copy=True, compress=True)
    if os.environ.get("GLB") == "1":
        arm.data.pose_position = "POSE"
        for o in bpy.data.objects:
            o.select_set(o in (arm, mesh0))
        bpy.ops.export_scene.gltf(filepath=os.path.join(out_dir, "%s_%s.glb" % (PET, mu.lower())), export_format="GLB", use_selection=True,
                                  export_animations=True, export_animation_mode="NLA_TRACKS", export_force_sampling=True, export_skins=True,
                                  export_yup=True, export_image_format="NONE", export_anim_slide_to_zero=True)
        arm.data.pose_position = "REST"

    # ---- export, as art/animals/roblox/export_pet.py does: the same part name, the same scale
    for lk in [l for l in mt.node_tree.links if l.to_socket.name.startswith("Emission")]:
        mt.node_tree.links.remove(lk)
    part = next(a["part"] for a in json.load(open(os.path.join(ROOT, "config", "animals.json")))["animals"].values()
                if a.get("id") == PET)
    if mesh0.data.uv_layers.get("Palette"):  # (the plain model's palette map: Roblox gets the one unwrap)
        mesh0.data.uv_layers.remove(mesh0.data.uv_layers["Palette"])
    if arm.animation_data:
        arm.animation_data.action = None
        for tr in list(arm.animation_data.nla_tracks):
            arm.animation_data.nla_tracks.remove(tr)
    arm.name = arm.data.name = part + "Rig"
    mesh0.name = part
    mesh0.data.name = part
    assert mesh0.name == part, mesh0.name
    arm.data.pose_position = "POSE"
    for pb in arm.pose.bones:
        pb.location, pb.rotation_quaternion = (0, 0, 0), (1, 0, 0, 0)
    arm.scale = (S / 100.0,) * 3
    bpy.context.view_layer.update()
    bpy.ops.object.select_all(action="DESELECT")
    arm.select_set(True)
    mesh0.select_set(True)
    bpy.context.view_layer.objects.active = arm
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    fbx = os.path.join(out_dir, "%s_%s.fbx" % (PET, mu.lower()))
    bpy.ops.export_scene.fbx(filepath=fbx, use_selection=True, object_types={"ARMATURE", "MESH"}, add_leaf_bones=False, bake_anim=False,
                             use_armature_deform_only=False, path_mode="COPY", embed_textures=True, mesh_smooth_type="FACE",
                             apply_unit_scale=True, apply_scale_options="FBX_SCALE_NONE")
    what = {}
    for p in pieces:
        what[p["what"]] = what.get(p["what"], 0) + 1
    info = {"id": PET, "mutation": mu, "part": part, "frames": K, "fps": MP.FPS.get(mu, 0), "tint": tint, "pieces": what, "tris": tris,
            "addon_tris": n_at, "addon_px": round(D, 1), "body_px": round(D_BODY, 1), "checks": warns, "fbx": os.path.basename(fbx),
            "fbx_bytes": os.path.getsize(fbx), "glow": bool(GLOW), "built": time.strftime("%Y-%m-%d %H:%M:%S")}
    json.dump(info, open(os.path.join(out_dir, "info.json"), "w"), indent=1)
    log(mu, "EXPORTED", what, "tris", tris, "(%d added)" % n_at, "%.1f px a stud on pieces" % D, "%d KB" % (info["fbx_bytes"] // 1024))


for i_, mu_ in enumerate(MUS):
    if i_:
        arm, mesh0 = load_pet()
    build(mu_, arm, mesh0)
log("DONE")
