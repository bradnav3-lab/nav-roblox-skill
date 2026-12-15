# Skill copy: The spec kit: a block animal's make_spec.py lays bricks with it and writes art/animals/specs/<id>.json plus a flat preview.
# From Roll Up Animals (its animal pipeline began in Unbox An Animal, which took it from Steal a Ride).
# Run: imported by art/animals/<id>/make_spec.py; run that with /usr/bin/python3 (needs PIL)
# Comments below cite the reference game's own BIBLE.md, CLAUDE.md, docs and build steps; the rules they stand
# for are in this skill's manual/14-models-block.md, 15-models-meshy.md and 16-studs-color-texture.md.
"""The spec kit for the herd animals (Common to Epic), copied from Unbox An Animal's art/pets/blockkit.py on 2026-12-11:
each animal's art/animals/<id>/make_spec.py uses it to write art/animals/specs/<id>.json for
art/animals/build_block_pet.py, and to draw a quick flat preview without opening Blender.

  /usr/bin/python3 art/animals/<id>/make_spec.py        writes the spec and art/animals/<id>/out/preview.png
  (/usr/bin/python3 is the one on this Mac with PIL, for the preview)

Units are bricks (one brick = 0.25 stud). x: + is the animal's left. y: - is its front. z: up, feet on 0.
The look every spec has to hit is the approved Penguin (docs/ANIMAL_STANDARD.md): small studded bricks, top-heavy,
a block face with big shiny eyes and pink cheeks, two to four colors with a lighter belly, one prop."""
import json
import math
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from blockops import fill  # noqa: E402


def _mirror_name(n):
    if n.endswith("L"):
        return n[:-1] + "R"
    if n.endswith("R"):
        return n[:-1] + "L"
    return n


class Spec:
    def __init__(self, id, name, rarity, note, colors, res=512, studs=1, glow=None, lid=None, grad=None):
        """studs: how many studs along one brick's edge (1; a giant has 2: the same bricks, smaller studs). glow:
        {color name: 0 to 1} colors that shine (an emissive mask, no extra parts: tusks, horns, mushrooms). lid: the color
        its eyelids are painted, when it is not the fur round its eyes (a panda's patches). grad: {color name: [top hex,
        bottom hex]} a colour whose palette strip is a gradient down the animal (art/animals/palette.py)."""
        self.d = {"id": id, "name": name, "rarity": rarity, "note": note, "brick": 0.25, "res": res, "studs": studs,
                  "glow": dict(glow or {}), "lid": lid, "grad": dict(grad or {}), "colors": dict(colors), "parts": {}, "bricks": [], "decals": [], "eyes": []}

    # ---- parts
    def part(self, name, parent, joint):
        self.d["parts"][name] = {"parent": parent, "joint": list(joint)}

    def parts2(self, name, parent, joint):
        """A left part (name ends in L, on +x) and its mirror."""
        self.part(name, parent, joint)
        self.part(_mirror_name(name), _mirror_name(parent) if parent else None, [-joint[0], joint[1], joint[2]])

    # ---- bricks
    def box(self, part, x0, y0, z0, x1, y1, z1, color, **kw):
        b = {"box": [x0, y0, z0, x1, y1, z1], "color": color}
        if part:
            b["part"] = part
        b.update(kw)
        self.d["bricks"].append(b)

    def sym(self, part, x0, y0, z0, x1, y1, z1, color, **kw):
        """The box and its mirror across x. A part named ...L gets ...R on the other side."""
        self.box(part, x0, y0, z0, x1, y1, z1, color, **kw)
        self.box(_mirror_name(part) if part else None, -x1, y0, z0, -x0, y1, z1, color, **kw)

    def paint(self, part, x0, y0, z0, x1, y1, z1, color, **kw):
        self.box(part, x0, y0, z0, x1, y1, z1, color, paint=True, **kw)

    def psym(self, part, x0, y0, z0, x1, y1, z1, color, **kw):
        self.sym(part, x0, y0, z0, x1, y1, z1, color, paint=True, **kw)

    def erase(self, x0, y0, z0, x1, y1, z1):
        self.d["bricks"].append({"box": [x0, y0, z0, x1, y1, z1], "color": None, "erase": True})

    # ---- flat marks
    def decal(self, part, plane, at, side, rect, color):
        self.d["decals"].append({"part": part, "plane": plane, "at": at, "side": side,
                                 "rect": [round(v, 3) for v in rect], "color": color})

    def eye(self, part, x0, z0, w, h, y, color="eye", plane="y", side=-1):
        """One eye painted on a face, with the Penguin's two shine squares. On the front (plane y) x0, z0 is its
        lower corner; on a side (plane x) the first number is y."""
        if plane == "y":
            lay = y if side < 0 else y - 1
            self.paint(part, x0, lay, z0, x0 + w, lay + 1, z0 + h, color)
        else:
            lay = y if side < 0 else y - 1
            self.paint(part, lay, x0, z0, lay + 1, x0 + w, z0 + h, color)
        self.d["eyes"].append({"part": part, "plane": plane, "at": y, "side": side, "rect": [x0, z0, x0 + w, z0 + h]})
        big, small = 0.45 * w, 0.225 * w
        if plane == "y":
            u_big, u_small = x0 + 0.075 * w, x0 + 0.65 * w
        elif side > 0:                           # the animal's left side: its front (-y) is to the viewer's left
            u_big, u_small = x0 + 0.075 * w, x0 + 0.65 * w
        else:
            u_big, u_small = x0 + w - 0.075 * w - big, x0 + w - 0.65 * w - small
        self.decal(part, plane, y, side, [u_big, z0 + h - 0.1 - big, u_big + big, z0 + h - 0.1], "shine")
        self.decal(part, plane, y, side, [u_small, z0 + 0.3, u_small + small, z0 + 0.3 + small], "shine")

    def eyes(self, part, x_in, z0, w, h, y, color="eye"):
        """Two front eyes, each starting x_in bricks from the middle."""
        self.eye(part, x_in, z0, w, h, y, color)
        self.eye(part, -x_in - w, z0, w, h, y, color)

    def cheeks(self, part, x0, z0, y, w=1, h=1, color="pink"):
        self.psym(part, x0, y, z0, x0 + w, y + 1, z0 + h, color)

    # ---- out
    def save(self, preview=True):
        d = self.d
        vox = fill(d["bricks"])
        for k, (p, c) in vox.items():
            assert p in d["parts"], "brick %s has unknown part %s" % (k, p)
            assert c in d["colors"], "brick %s has unknown color %s" % (k, c)
        zs = [k[2] for k in vox]
        assert min(zs) == 0, "%s: lowest brick is at z=%d, feet must stand on 0" % (d["id"], min(zs))
        counts = {}
        for p, _ in vox.values():
            counts[p] = counts.get(p, 0) + 1
        for p in d["parts"]:
            assert counts.get(p), "%s: part %s has no bricks" % (d["id"], p)
        path = os.path.join(HERE, "specs", d["id"] + ".json")
        os.makedirs(os.path.dirname(path), exist_ok=True)   # (skill copy) a new game has no specs/ folder yet
        with open(path, "w") as fh:
            fh.write(_dump(d))
        xs, ys = [k[0] for k in vox], [k[1] for k in vox]
        print("%s: %d bricks, %d parts, %d wide %d deep %d tall (%.2f studs)" % (
            d["id"], len(vox), len(d["parts"]), max(xs) + 1 - min(xs), max(ys) + 1 - min(ys), max(zs) + 1,
            (max(zs) + 1) * d["brick"]))
        if preview:
            out = os.path.join(HERE, d["id"], "out")
            os.makedirs(out, exist_ok=True)
            draw_preview(d, vox, os.path.join(out, "preview.png"))
        return vox


def _dump(d):
    """JSON a person can read: one brick, decal or part a line."""
    lines = ["{"]
    for k in ("id", "name", "rarity", "note", "brick", "res", "studs", "glow", "lid", "grad", "giant", "rare", "stands"):
        if k not in d:
            continue
        lines.append("  %s: %s," % (json.dumps(k), json.dumps(d[k])))
    lines.append('  "_units": "Bricks (one brick = 0.25 stud). x: + is its left. y: - is its front. z: up, feet on 0. '
                 'A box is [x0, y0, z0, x1, y1, z1], half open; later boxes replace earlier ones. See art/animals/blockops.py '
                 'for round, ball, paint and erase. Written by art/animals/%s/make_spec.py: edit that, not this.",' % d["id"])
    lines.append('  "colors": {')
    lines.append(",\n".join("    %s: %s" % (json.dumps(k), json.dumps(v)) for k, v in d["colors"].items()))
    lines.append("  },")
    lines.append('  "parts": {')
    lines.append(",\n".join("    %s: %s" % (json.dumps(k), json.dumps(v)) for k, v in d["parts"].items()))
    lines.append("  },")
    lines.append('  "bricks": [')
    lines.append(",\n".join("    " + json.dumps(b) for b in d["bricks"]))
    lines.append("  ],")
    lines.append('  "decals": [')
    lines.append(",\n".join("    " + json.dumps(b) for b in d["decals"]))
    lines.append("  ],")
    lines.append('  "eyes": [')
    lines.append(",\n".join("    " + json.dumps(b) for b in d["eyes"]))
    lines.append("  ]")
    lines.append("}")
    return "\n".join(lines) + "\n"


# ---------------------------------------------------------------- the flat preview (no Blender)
def _rgb(h):
    h = h.lstrip("#")
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


def draw_preview(d, vox, path, cell=None):
    """Front, left side, back and top elevations, and two three-quarter views, in one picture."""
    from PIL import Image, ImageDraw
    col = {k: _rgb(v) for k, v in d["colors"].items()}
    xs, ys, zs = [k[0] for k in vox], [k[1] for k in vox], [k[2] for k in vox]
    x0, x1, y0, y1, z1 = min(xs), max(xs) + 1, min(ys), max(ys) + 1, max(zs) + 1
    span = max(x1 - x0, y1 - y0, z1) + 4
    cell = cell or max(5, 320 // span)
    W = span * cell
    sky = (142, 197, 238)
    img = Image.new("RGB", (W * 3, W * 2), sky)
    dr = ImageDraw.Draw(img)

    def elev(ox, oy, key, depth, flip, decal_plane=None, decal_side=0):
        best = {}
        for k, (_, c) in vox.items():
            u, v = key(k)
            dd = depth(k)
            if (u, v) not in best or dd < best[(u, v)][0]:
                best[(u, v)] = (dd, c)
        us = [u for u, _ in best]
        u0, u1 = min(us), max(us) + 1
        offx = ox + (W - (u1 - u0) * cell) // 2
        base = oy + W - 2 * cell

        def px(u):
            return offx + ((u1 - u) if flip else (u - u0)) * cell

        for (u, v), (_, c) in best.items():
            a, b = sorted((px(u), px(u + 1)))
            dr.rectangle([a, base - (v + 1) * cell, b - 1, base - v * cell - 1], fill=col[c], outline=tuple(int(t * 0.82) for t in col[c]))
        for dc in d["decals"]:
            if dc["plane"] == decal_plane and dc["side"] == decal_side:
                ua, va, ub, vb = dc["rect"]
                a, b = sorted((px(ua), px(ub)))
                dr.rectangle([a, base - vb * cell, b, base - va * cell], fill=col[dc["color"]])

    # front: looking along +y at the -y face; the animal's left (+x) is on the viewer's right
    elev(0, 0, lambda k: (k[0], k[2]), lambda k: k[1], False, "y", -1)
    # its left side (+x face): looking along -x; front (-y) on the viewer's left
    elev(W, 0, lambda k: (k[1], k[2]), lambda k: -k[0], False, "x", 1)
    # back: looking along -y; +x on the viewer's left
    elev(2 * W, 0, lambda k: (k[0], k[2]), lambda k: -k[1], True, "y", 1)
    # top: looking down; front toward the bottom of the picture
    best = {}
    for k, (_, c) in vox.items():
        if (k[0], k[1]) not in best or k[2] > best[(k[0], k[1])][0]:
            best[(k[0], k[1])] = (k[2], c)
    offx, offy = (W - (x1 - x0) * cell) // 2, W + (W - (y1 - y0) * cell) // 2
    for (x, y), (_, c) in best.items():
        dr.rectangle([offx + (x - x0) * cell, offy + (y1 - 1 - y) * cell, offx + (x - x0 + 1) * cell - 1,
                      offy + (y1 - y) * cell - 1], fill=col[c], outline=tuple(int(t * 0.82) for t in col[c]))

    def iso(ox, oy, az, el):
        a, e = math.radians(az), math.radians(el)
        dv = (math.sin(a) * math.cos(e), -math.cos(a) * math.cos(e), math.sin(e))
        rv = (math.cos(a), math.sin(a), 0.0)
        uv = (-math.sin(a) * math.sin(e), math.cos(a) * math.sin(e), math.cos(e))
        s = W / (span * 1.25)
        cx, cy, cz = (x0 + x1) / 2.0, (y0 + y1) / 2.0, z1 / 2.0
        faces = []
        for (x, y, z), (_, c) in vox.items():
            for ax, sg in ((0, 1), (0, -1), (1, 1), (1, -1), (2, 1), (2, -1)):
                n = [0, 0, 0]
                n[ax] = sg
                if n[0] * dv[0] + n[1] * dv[1] + n[2] * dv[2] <= 0:
                    continue
                if (x + n[0], y + n[1], z + n[2]) in vox:
                    continue
                o = [x, y, z]
                if sg > 0:
                    o[ax] += 1
                ua, va = [i for i in range(3) if i != ax]
                pts = []
                for du, dw in ((0, 0), (1, 0), (1, 1), (0, 1)):
                    p = list(o)
                    p[ua] += du
                    p[va] += dw
                    p = (p[0] - cx, p[1] - cy, p[2] - cz)
                    pts.append((p[0] * rv[0] + p[1] * rv[1], p[0] * uv[0] + p[1] * uv[1] + p[2] * uv[2],
                                p[0] * dv[0] + p[1] * dv[1] + p[2] * dv[2]))
                shade = 1.0 if ax == 2 else (0.86 if ax == 1 else 0.72)
                faces.append((sum(p[2] for p in pts) / 4.0, pts, tuple(int(t * shade) for t in col[c])))
        faces.sort(key=lambda f: f[0])
        for _, pts, c in faces:
            dr.polygon([(ox + W / 2 + p[0] * s, oy + W / 2 - p[1] * s) for p in pts], fill=c,
                       outline=tuple(int(t * 0.8) for t in c))

    iso(W, W, 32, 18)
    iso(2 * W, W, 150, 18)
    img.save(path)
