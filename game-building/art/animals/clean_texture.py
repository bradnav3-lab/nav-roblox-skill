# Skill copy: Cleans a Meshy texture into a few flat bright colours and writes its palette grid.
# From Roll Up Animals (its animal pipeline began in Unbox An Animal, which took it from Steal a Ride).
# Run: /usr/bin/python3 art/animals/clean_texture.py <id> [--survey [n] | --auto]   (needs numpy and OpenCV)
# Comments below cite the reference game's own BIBLE.md, CLAUDE.md, docs and build steps; the rules they stand
# for are in this skill's manual/14-models-block.md, 15-models-meshy.md and 16-studs-color-texture.md.
"""Clean a Meshy animal's colors: every part of the skin becomes one flat, bright color with a crisp edge.

Meshy paints its texture like a soft painting: muted colors, shading baked in, and a blurred seam wherever two colors
meet. On a studded toy that reads as faded, and Roblox's lighting fades it further. This sorts every pixel of the
texture into one of a few named colors (the animal's art/animals/<id>/palette.json) and paints it that color, flat.

  python3 art/animals/clean_texture.py <id> --survey [n]   what colors the texture has now: prints n (default 14) groups
                                                        and writes out/texture_survey.png, to write palette.json from
  python3 art/animals/clean_texture.py <id> --auto         writes a first palette.json by itself: groups the texture's
                                                        colors (a color and its shaded versions together), and makes
                                                        each group's clean color a brighter, stronger version of its
                                                        own. Look at the result and correct the file by hand
  python3 art/animals/clean_texture.py <id>                writes art/animals/<id>/<id>_clean.png (the texture, cleaned)

palette.json: {"colors": [{"name", "to": "#hex", "from": ["#hex", ...]}, ...], "smooth": 2, "keep_small": ["eye", ...]}
  from   what Meshy painted that should become this color: its light and its shaded versions, as many as it takes
  to     the clean color
  only   (optional) [[x0, y0, z0], [x1, y1, z1]]: this color exists only inside that box of the animal; elsewhere
         a pixel that looks like it takes its next nearest color. For a color that Meshy's blurred seams imitate
         (a pale lilac is also what cream fading into violet looks like). The box is in the builder's units: the
         animal 100 tall, feet on z = 0, x its left, -y its front (the ruler lines of out/meshy_views.png are 20 apart)
  not    (optional) a box, the other way round: this color never appears inside it
  min_width   (optional) pixels: patches of this color thinner than that are seams, and go to their neighbours
"paint": [{"color", "box"}] forces everything inside a box to one color (a far-side eye Meshy got wrong). With "from":
  [names], only what is one of those colors; with "main": true, only on the biggest piece of the model (not the glasses
  that sit on it).
"glow": [{"color", "k": 0 to 1, "box"}]: that color (inside the box, if there is one) shines: writes <id>_glow.png, a grey
  picture laid out like the texture, which build_meshy_pet.py bakes into the animal's emissive mask.
The animal's pet.json "eyes" (modeled eyes: art/animals/eyekit.py) take Meshy's painted ones off here: near each eye every
color that is not one of "eye": {"skin": [names]} (else whatever is round it) becomes the nearest that is.
  "eye_clean": [inner, outer, down, up] how far that reaches from the eye's middle, in half heights (1.6, 2.4, 1.7, 2.0).
  smooth how far (pixels of the 2048 texture) a stray speck or a ragged edge is tidied; 0 leaves every pixel alone
  keep_small   colors whose smallest marks must survive the tidying (the shine in an eye)
art/animals/build_meshy_pet.py uses <id>_clean.png in place of Meshy's texture when it is there.

Roll Up Animals (2026-12-11, build step 5b; copied from Unbox An Animal's art/pets/clean_texture.py): the colours are a
palette grid (BIBLE.md 9; the reference game's designer, 2026-12-11), in the block animals' layout (art/animals/palette.py): every named
colour is one flat strip, 32 pixels square, 8 a row, of a 256 picture, out/<id>_palette.png and out/<id>_palette.json
(each strip's name, colour, where it is, what Meshy painted that went into it and how much of the skin it covers). The
clean texture is painted from that picture: change a strip and run this again, and everything of that colour changes.
Run it with the Python that has numpy and OpenCV (/usr/bin/python3 on this Mac)."""
import json
import os
import struct
import sys

import cv2
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))


def read_glb(path):
    """Meshy's texture (RGB array) and its triangles in texture space (n, 3, 2), in pixels."""
    b = open(path, "rb").read()
    n = struct.unpack("<I", b[12:16])[0]
    d = json.loads(b[20:20 + n])
    bin0 = 20 + n + 8

    def view(i):
        bv = d["bufferViews"][i]
        o = bin0 + bv.get("byteOffset", 0)
        return b[o:o + bv["byteLength"]]

    def accessor(i):
        a = d["accessors"][i]
        kind = {5126: "<f4", 5125: "<u4", 5123: "<u2", 5121: "u1"}[a["componentType"]]
        width = {"SCALAR": 1, "VEC2": 2, "VEC3": 3}[a["type"]]
        arr = np.frombuffer(view(a["bufferView"]), dtype=kind, offset=a.get("byteOffset", 0), count=a["count"] * width)
        return arr.reshape(a["count"], width) if width > 1 else arr

    img = d["images"][d["textures"][d["materials"][0]["pbrMetallicRoughness"]["baseColorTexture"]["index"]]["source"]]
    tex = cv2.imdecode(np.frombuffer(view(img["bufferView"]), dtype=np.uint8), cv2.IMREAD_COLOR)[:, :, ::-1]
    tris, pos = [], []
    for m in d["meshes"]:
        for pr in m["primitives"]:
            uv = accessor(pr["attributes"]["TEXCOORD_0"]).astype(np.float64)
            xyz = accessor(pr["attributes"]["POSITION"]).astype(np.float64)
            idx = accessor(pr["indices"]).astype(np.int64)
            tris.append(uv[idx].reshape(-1, 3, 2))
            pos.append(np.stack([xyz[:, 0], -xyz[:, 2], xyz[:, 1]], 1)[idx].reshape(-1, 3, 3))     # the file is y up
    tris = np.concatenate(tris) * [tex.shape[1], tex.shape[0]]
    return np.ascontiguousarray(tex), tris, np.concatenate(pos)


def skin_mask(shape, tris):
    """Which pixels of the texture are on the animal at all."""
    m = np.zeros(shape[:2], np.uint8)
    cv2.fillPoly(m, [np.round(t).astype(np.int32) for t in tris], 255)
    cv2.polylines(m, [np.round(t).astype(np.int32) for t in tris], True, 255, 1)
    return m > 0


def biggest_piece(shape, tris, pos):
    """Which pixels of the texture are on the model's biggest connected piece."""
    key = {}
    ids = np.array([[key.setdefault(tuple(np.round(c, 5)), len(key)) for c in t] for t in pos])
    parent = list(range(len(key)))

    def find(a):
        while parent[a] != a:
            parent[a] = parent[parent[a]]
            a = parent[a]
        return a
    for a, b, c in ids:
        parent[find(a)] = find(b)
        parent[find(b)] = find(c)
    root = np.array([find(t[0]) for t in ids])
    big = np.bincount(root).argmax()
    m = np.zeros(shape[:2], np.uint8)
    for t in tris[root == big]:
        cv2.fillPoly(m, [np.round(t).astype(np.int32)], 1)
    return m > 0


def where(shape, tris, pos):
    """Where on the animal each pixel of the texture is, in the builder's units (100 tall, feet on 0, -y its front)."""
    flat = pos.reshape(-1, 3)
    lo, hi = flat.min(0), flat.max(0)
    pos = (pos - [(lo[0] + hi[0]) / 2, (lo[1] + hi[1]) / 2, lo[2]]) * (100.0 / (hi[2] - lo[2]))
    tid = np.full(shape[:2], -1, np.int32)
    for i, t in enumerate(tris):
        cv2.fillPoly(tid, [np.round(t).astype(np.int32)], int(i))
    ys, xs = np.nonzero(tid >= 0)
    t = tid[ys, xs]
    a, b, c = tris[t, 0], tris[t, 1], tris[t, 2]
    v0, v1, v2 = b - a, c - a, np.stack([xs + 0.5, ys + 0.5], 1) - a
    den = v0[:, 0] * v1[:, 1] - v1[:, 0] * v0[:, 1]
    den[np.abs(den) < 1e-9] = 1e-9
    wb = np.clip((v2[:, 0] * v1[:, 1] - v1[:, 0] * v2[:, 1]) / den, 0, 1)
    wc = np.clip((v0[:, 0] * v2[:, 1] - v2[:, 0] * v0[:, 1]) / den, 0, 1)
    out = np.full(shape[:2] + (3,), 1e9, np.float32)
    out[ys, xs] = pos[t, 0] * (1 - wb - wc)[:, None] + pos[t, 1] * wb[:, None] + pos[t, 2] * wc[:, None]
    return out


def inbox(xyz, box):
    lo, hi = np.array(box[0]), np.array(box[1])
    return np.all((xyz >= lo) & (xyz <= hi), axis=-1)


def fill_from_neighbours(label, mask_known):
    """Every pixel not in mask_known takes the label of the nearest pixel that is."""
    idx = cv2.distanceTransformWithLabels((~mask_known).astype(np.uint8), cv2.DIST_L2, 3, labelType=cv2.DIST_LABEL_PIXEL)[1]
    ys, xs = np.nonzero(mask_known)
    lut = np.zeros(idx.max() + 1, np.int32)
    lut[idx[ys, xs]] = label[ys, xs]
    return lut[idx]


def rgb(h):
    h = h.lstrip("#")
    return [int(h[i:i + 2], 16) for i in (0, 2, 4)]


def lab(a):
    """sRGB (..., 3) uint8 -> Lab float, lightness counted for less than hue so a shaded patch stays with its color."""
    out = cv2.cvtColor(np.asarray(a, np.uint8).reshape(-1, 1, 3), cv2.COLOR_RGB2LAB).reshape(-1, 3).astype(np.float32)
    out[:, 0] *= 0.55
    return out


def auto_palette(tex, mask, k=14):
    """A first palette, made without a person: see --auto at the top."""
    import colorsys
    flat = tex[mask]
    rng = np.random.default_rng(1)
    pick = rng.choice(len(flat), min(len(flat), 150000), replace=False)
    real = cv2.cvtColor(flat[pick].reshape(-1, 1, 3), cv2.COLOR_RGB2LAB).reshape(-1, 3).astype(np.float32)
    real[:, 0] *= 100.0 / 255.0
    real[:, 1:] -= 128.0
    feat = real * [0.55, 1, 1]
    _, lab_, cen = cv2.kmeans(feat.astype(np.float32), k, None, (cv2.TERM_CRITERIA_EPS + cv2.TERM_CRITERIA_MAX_ITER, 60, 0.2), 4,
                              cv2.KMEANS_PP_CENTERS)
    lab_ = lab_.ravel()
    groups = []
    for i in range(k):
        sel = lab_ == i
        if sel.sum():
            groups.append({"share": float(sel.mean()), "rgb": [np.median(flat[pick][sel], axis=0)], "lab": [np.median(real[sel], axis=0)],
                           "w": [float(sel.mean())]})

    def dist(a, b):                          # hue and strength count in full, lightness for a third: shade joins its color
        la, lb = np.average(a["lab"], axis=0, weights=a["w"]), np.average(b["lab"], axis=0, weights=b["w"])
        return float(np.sqrt((la[1] - lb[1]) ** 2 + (la[2] - lb[2]) ** 2 + (0.33 * (la[0] - lb[0])) ** 2))

    def merge(a, b):
        return {"share": a["share"] + b["share"], "rgb": a["rgb"] + b["rgb"], "lab": a["lab"] + b["lab"], "w": a["w"] + b["w"]}

    while len(groups) > 2:
        pairs = [(dist(groups[i], groups[j]), i, j) for i in range(len(groups)) for j in range(i + 1, len(groups))]
        d, i, j = min(pairs)
        small = min(groups[i]["share"], groups[j]["share"]) < 0.004
        if d > (30.0 if small else 15.0):
            break
        g = merge(groups[i], groups[j])
        groups = [x for n, x in enumerate(groups) if n not in (i, j)] + [g]
    groups.sort(key=lambda g: -g["share"])
    colors = []
    for n, g in enumerate(groups):
        big = max(g["w"])
        lead = max((r for r, w in zip(g["rgb"], g["w"]) if w >= 0.25 * big), key=lambda r: float(np.sum(r)))   # its lit version
        h, s_, v = colorsys.rgb_to_hsv(*(np.array(lead) / 255.0))
        if s_ > 0.12:
            s_ = min(1.0, s_ * (1.12 if v > 0.75 else 1.3) + 0.03)
        v = min(1.0, v * 1.16 + 0.07) if v > 0.12 else v
        to = "#%02X%02X%02X" % tuple(int(round(c * 255)) for c in colorsys.hsv_to_rgb(h, s_, v))
        c = {"name": "c%d" % (n + 1), "to": to, "from": ["#%02X%02X%02X" % tuple(int(x) for x in r) for r in g["rgb"]]}
        if g["share"] < 0.02:
            c["min_width"] = 9
        colors.append(c)
    return {"_doc": "First made by clean_texture.py --auto; corrected by hand where it says so.", "smooth": 2, "keep_small": [],
            "colors": colors}


def dump_palette(pal, path):
    lines = ["{", '  "_doc": %s,' % json.dumps(pal.get("_doc", "")), '  "smooth": %d,' % pal.get("smooth", 2),
             '  "keep_small": %s,' % json.dumps(pal.get("keep_small", []))]
    if pal.get("paint"):
        lines.append('  "paint": %s,' % json.dumps(pal["paint"]))
    if pal.get("glow"):
        lines.append('  "glow": %s,' % json.dumps(pal["glow"]))
    lines.append('  "colors": [')
    lines.append(",\n".join("    " + json.dumps(c) for c in pal["colors"]))
    lines += ["  ]", "}"]
    open(path, "w").write("\n".join(lines) + "\n")


def take_eyes_off(label, mask, xyz, names, cfg):
    """Meshy's painted eyes, repainted as the skin round them (the modeled eyes stand there instead)."""
    sys.path.insert(0, HERE)
    import eyekit
    skin = cfg.get("eye", {}).get("skin")
    for e_ in cfg.get("eyes", []):
        e = eyekit.Eye(e_["side"], e_["c"], e_["n"], e_["a"], e_.get("w", 0.9), e_.get("roll", 0.0))
        inner, outer, down, up = e_.get("clean") or cfg.get("eye_clean") or (1.6, 2.4, 1.7, 2.0)
        q = e.local(xyz.astype(np.float64)) / e.a
        sg = 1.0 if e.side == "L" else -1.0  # its outer side is the viewer's right on the left eye
        out_ = q[:, 0] * sg
        rx = np.where(out_ > 0, outer, inner)
        ry = np.where(q[:, 1] > 0, up, down)
        r = np.sqrt((out_ / rx) ** 2 + (q[:, 1] / ry) ** 2)
        deep = np.abs(q[:, 2]) < float(cfg.get("eye_deep", 2.2))
        lab_ = label[mask]
        ring = (r > 1.0) & (r < 1.7) & deep
        if skin:
            ok_ids = [names.index(n) for n in skin]
        else:
            cnt = np.bincount(lab_[ring & (lab_ >= 0)], minlength=len(names))
            ok_ids = [i for i in range(len(names)) if cnt[i] > 0.22 * max(1, cnt.sum())]
        good = np.isin(lab_, ok_ids)
        bad = (r <= 1.0) & deep & ~good
        src = np.nonzero(good & deep & (r < 2.0) & (r > 0.75))[0]
        if not bad.any() or not len(src):
            print("eye %s: nothing to take off" % e.side)
            continue
        rng = np.random.default_rng(3)
        if len(src) > 2500:
            src = rng.choice(src, 2500, replace=False)
        P, Q = xyz[src].astype(np.float32), np.nonzero(bad)[0]
        for a in range(0, len(Q), 4000):
            part = xyz[Q[a:a + 4000]].astype(np.float32)
            d = ((part[:, None, :] - P[None]) ** 2).sum(2)
            lab_[Q[a:a + 4000]] = lab_[src[d.argmin(1)]]
        label[mask] = lab_
        print("eye %s: %d texels of painted eye became %s" % (e.side, bad.sum(), "+".join(names[i] for i in ok_ids)))
    return label


def main():
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    pet = args[0]
    folder = os.path.join(HERE, pet)
    out = os.path.join(folder, "out")
    os.makedirs(out, exist_ok=True)
    tex, tris, pos = read_glb(os.path.join(folder, pet + "_meshy.glb"))
    pj_ = os.path.join(folder, "pet.json")
    yaw_ = float(json.load(open(pj_)).get("yaw", 0.0)) if os.path.exists(pj_) else 0.0
    if yaw_:                                 # (round four, the Tiger) pet.json "yaw": turned as build_meshy_pet.py turns it
        c_, s_ = np.cos(np.radians(yaw_)), np.sin(np.radians(yaw_))
        pos = pos @ np.array([[c_, s_, 0.0], [-s_, c_, 0.0], [0.0, 0.0, 1.0]])
    mask = skin_mask(tex.shape, tris)
    H, W = mask.shape
    px = lab(tex[mask])

    if "--survey" in sys.argv:
        k = int(args[1]) if len(args) > 1 else 14
        rng = np.random.default_rng(1)
        sample = px[rng.choice(len(px), min(len(px), 120000), replace=False)]
        _, labels, centers = cv2.kmeans(sample, k, None, (cv2.TERM_CRITERIA_EPS + cv2.TERM_CRITERIA_MAX_ITER, 60, 0.2), 4,
                                        cv2.KMEANS_PP_CENTERS)
        full = np.argmin(((px[:, None, :] - centers[None]) ** 2).sum(2) if len(px) < 2e5 else
                         np.stack([((px - c) ** 2).sum(1) for c in centers], 1), axis=1)
        flat = tex[mask]
        rows = []
        for i in range(k):
            sel = flat[full == i]
            rows.append((len(sel) / len(flat), np.median(sel, axis=0).astype(int), i))
        rows.sort(key=lambda r: -r[0])
        sheet = np.full((40 * k, 520, 3), 255, np.uint8)
        show = np.zeros_like(tex)
        for n, (share, c, i) in enumerate(rows):
            hx = "#%02X%02X%02X" % tuple(c)
            print("%2d  %5.1f%%  %s" % (n, share * 100, hx))
            sheet[n * 40 + 4:n * 40 + 36, 8:120] = c
            cv2.putText(sheet, "%d  %s  %.1f%%" % (n, hx, share * 100), (132, n * 40 + 27), cv2.FONT_HERSHEY_SIMPLEX, 0.6, (0, 0, 0), 1, cv2.LINE_AA)
            lm = np.zeros(mask.shape, bool)
            lm[mask] = full == i
            show[lm] = c
        cv2.imwrite(os.path.join(out, "texture_survey.png"), np.hstack([cv2.resize(show, (40 * k, 40 * k), interpolation=cv2.INTER_AREA), sheet])[:, :, ::-1])
        print("wrote", os.path.join(out, "texture_survey.png"))
        return

    if "--auto" in sys.argv and not os.path.exists(os.path.join(folder, "palette.json")):
        dump_palette(auto_palette(tex, mask), os.path.join(folder, "palette.json"))
    pal = json.load(open(os.path.join(folder, "palette.json")))
    names = [c["name"] for c in pal["colors"]]
    to = np.array([rgb(c["to"]) for c in pal["colors"]], np.uint8)
    xyz = where(tex.shape, tris, pos)[mask]
    for t_ in (json.load(open(pj_)).get("rest_turn", []) if os.path.exists(pj_) else []):   # as build_meshy_pet.py turns it
        tp_, tn_ = np.array(t_["p"], float), np.array(t_["n"], float) / np.linalg.norm(t_["n"])
        u_ = np.clip((xyz - tp_) @ tn_ / float(t_["band"]) + 0.5, 0.0, 1.0)
        a_ = np.radians(float(t_["deg"])) * u_ * u_ * (3 - 2 * u_)
        dx_, dy_ = xyz[:, 0] - tp_[0], xyz[:, 1] - tp_[1]
        xyz = np.stack([tp_[0] + dx_ * np.cos(a_) - dy_ * np.sin(a_), tp_[1] + dx_ * np.sin(a_) + dy_ * np.cos(a_), xyz[:, 2]], 1)
    best = np.full(len(px), 1e18, np.float32)
    mine = np.zeros(len(px), np.int32)
    for i, c in enumerate(pal["colors"]):
        ok = inbox(xyz, c["only"]) if "only" in c else None
        if "not" in c:                          # ... and never inside this one
            ok = ~inbox(xyz, c["not"]) if ok is None else ok & ~inbox(xyz, c["not"])
        for h in c["from"]:
            dist = ((px - lab(np.array([rgb(h)], np.uint8))[0]) ** 2).sum(1)
            if ok is not None:
                dist = np.where(ok, dist, 1e18)
            mine = np.where(dist < best, i, mine)
            best = np.minimum(best, dist)
    for p_ in pal.get("paint", []):
        sel = inbox(xyz, p_["box"])
        if p_.get("main"):
            sel &= biggest_piece(tex.shape, tris, pos)[mask]
        if p_.get("from"):
            sel &= np.isin(mine, [names.index(n) for n in p_["from"]])
        mine = np.where(sel, names.index(p_["color"]), mine)
    label = np.full(mask.shape, -1, np.int32)
    label[mask] = mine

    r = int(pal.get("smooth", 2))
    if r > 0:                                   # tidy: each pixel takes the color most of its neighbourhood has
        keep = {names.index(n) for n in pal.get("keep_small", [])}
        ksize = (2 * r + 1, 2 * r + 1)
        votes = np.stack([cv2.GaussianBlur((label == i).astype(np.float32), ksize, 0) * (1.6 if i in keep else 1.0)
                          for i in range(len(names))], 0)
        label = np.where(mask, np.argmax(votes, 0).astype(np.int32), -1)
    for i, c in enumerate(pal["colors"]):       # a color's thin slivers are seams: hand them to whatever is beside them
        w = int(c.get("min_width", 0))
        if w > 1:
            el = cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (w, w))
            thin = (label == i) & (cv2.morphologyEx((label == i).astype(np.uint8), cv2.MORPH_OPEN, el) == 0)
            if thin.any():
                label = np.where(mask, fill_from_neighbours(label, mask & ~thin), -1)

    cfg_path = os.path.join(folder, "pet.json")
    cfg = json.load(open(cfg_path)) if os.path.exists(cfg_path) else {}
    if cfg.get("eyes"):
        label = take_eyes_off(label, mask, xyz, names, cfg)

    # spread each color out past the edge of its patch, so the seams of the model never show the empty texture
    filled = fill_from_neighbours(label, mask)
    gpath = os.path.join(folder, pet + "_glow.png")
    if pal.get("glow"):
        g = np.zeros(mask.shape, np.float32)
        gm = np.zeros(int(mask.sum()), np.float32)
        lm_ = label[mask]
        for gl in pal["glow"]:
            sel = lm_ == names.index(gl["color"])
            if "box" in gl:
                sel &= inbox(xyz, gl["box"])
            gm[sel] = float(gl.get("k", 1.0))
        g[mask] = gm
        idx = fill_from_neighbours(np.round(g * 255).astype(np.int32), mask)
        cv2.imwrite(gpath, idx.astype(np.uint8))
        print("glow: %.1f%% of the skin" % (100.0 * (gm > 0).mean()))
    elif os.path.exists(gpath):
        os.remove(gpath)
    # the palette grid: one flat strip a colour; the clean texture takes its colours from the strips themselves
    PAL, CELL, COLS, INSET = 256, 32, 8, 4
    assert len(names) <= (PAL // CELL) ** 2, "too many colours for one palette"
    pal_img = np.zeros((PAL, PAL, 3), np.uint8)
    strips = []
    shares_ = np.bincount(label[mask], minlength=len(names)) / mask.sum()
    for i, c in enumerate(pal["colors"]):
        x0, y0 = (i % COLS) * CELL, (i // COLS) * CELL
        pal_img[y0:y0 + CELL, x0:x0 + CELL] = rgb(c["to"])
        strips.append({"index": i, "name": c["name"], "kind": "flat", "colors": [c["to"]], "rect_px": [x0, y0, x0 + CELL, y0 + CELL],
                       "from": c["from"], "skin_share": round(float(shares_[i]), 4)})
    cv2.imwrite(os.path.join(out, pet + "_palette.png"), pal_img[:, :, ::-1])
    with open(os.path.join(out, pet + "_palette.json"), "w") as fh:
        json.dump({"_doc": "The palette of %s (art/animals/clean_texture.py): each strip's colour and where it sits in %s_palette.png (pixels, "
                   "from the top left). Every texel of Meshy's painting was sorted into one strip (palette.json's 'from' colours) and "
                   "painted that strip's colour, flat; the build bakes that with the studs into the one final texture. Edit "
                   "art/animals/%s/palette.json, not this." % (pet, pet, pet), "id": pet, "size": PAL, "cell": CELL, "cols": COLS,
                   "inset": INSET, "strips": strips}, fh, indent=1)
    back = cv2.imread(os.path.join(out, pet + "_palette.png"))[:, :, ::-1]
    to = np.array([back[s_["rect_px"][1] + CELL // 2, s_["rect_px"][0] + CELL // 2] for s_ in strips], np.uint8)
    clean = to[filled]
    cv2.imwrite(os.path.join(folder, pet + "_clean.png"), clean[:, :, ::-1])
    shares = np.bincount(label[mask], minlength=len(names)) / mask.sum()
    print(pet + ": " + ", ".join("%s %s %.1f%%" % (n, c["to"], s_ * 100) for n, c, s_ in sorted(zip(names, pal["colors"], shares), key=lambda t: -t[2])))
    print("wrote", os.path.join(folder, pet + "_clean.png"))


main()
