# Skill copy: The palette grid: lays every face's colour on a 256 palette picture through a second UV map.
# From Roll Up Animals (its animal pipeline began in Unbox An Animal, which took it from Steal a Ride).
# Run: exec'd by build_block_pet.py; clean_texture.py writes a Meshy animal's grid in the same layout
# Comments below cite the reference game's own BIBLE.md, CLAUDE.md, docs and build steps; the rules they stand
# for are in this skill's manual/14-models-block.md, 15-models-meshy.md and 16-studs-color-texture.md.
"""The palette grid (BIBLE.md section 9, "colour by palette grid"; the reference game's designer, 2026-12-11: "I also want a different way
to color and texture the animal models with blender by using the blender add on called palette grid"). The add-on is
not bought, so this is our own script doing what its pages say it does, in the same files:

- One small picture, the palette: a grid of strips, 8 a row, 32 pixels square each, 256 x 256 in all. A strip is one
  flat colour, or a gradient where the spec asks for one ("grad": {colour: [top hex, bottom hex]}: a lighter belly and
  a darker back in one strip).
- Every face of the model has its UVs put inside one strip, on a second UV map named "Palette" (the add-on's UV Snap):
  the face keeps its own shape, shrunk into the strip with a 4-pixel margin so nothing bleeds. On a gradient strip a
  corner's height on the model picks where it sits along the strip.
- The palette is written as out/<id>_palette.png and out/<id>_palette.json (each strip's name, kind, colours, where it
  is and how many faces sit on it). Change a strip and bake again, and every face on it changes.

The builder (build_block_pet.py) runs this inside Blender, then bakes the palette's colour times the stud tile into
the one final texture on the normal unwrap. Roblox draws one UV set, so the palette never goes to the game by itself."""
import json as _json
import os as _os

PAL_SIZE, PAL_CELL, PAL_COLS, PAL_INSET = 256, 32, 8, 4


def _to_srgb(c):
    return tuple(12.92 * x if x <= 0.0031308 else 1.055 * x ** (1 / 2.4) - 0.055 for x in c)


def _hex(c):
    return "#%02X%02X%02X" % tuple(int(round(max(0.0, min(1.0, x)) * 255)) for x in _to_srgb(c))


def _lin(h):
    h = h.lstrip("#")
    c = [int(h[i:i + 2], 16) / 255.0 for i in (0, 2, 4)]
    return tuple(x / 12.92 if x <= 0.04045 else ((x + 0.055) / 1.055) ** 2.4 for x in c)


def build_palette(me, facekey, spec, col, out, pet):
    grads = {k: [_lin(v[0]), _lin(v[1])] for k, v in spec.get("grad", {}).items()}
    names = {}                                          # strip key -> its name
    order = []
    for name, c in facekey:
        key = name if name is not None else _hex(c)
        if key not in names:
            names[key] = name if name is not None else "lid " + _hex(c)
            order.append(key)
    spec_order = [k for k in spec["colors"] if k in names]       # the spec's own colours first, in its order
    order = spec_order + [k for k in order if k not in spec_order]
    assert len(order) <= (PAL_SIZE // PAL_CELL) * PAL_COLS, "too many colours for one palette"
    strips = {}
    for i, key in enumerate(order):
        cx, cy = i % PAL_COLS, i // PAL_COLS            # cy counts rows down from the top of the picture
        x0, y0 = cx * PAL_CELL, cy * PAL_CELL
        if key in grads:
            kind, cols = "gradient", grads[key]
        else:
            c = next(c for n, c in facekey if (n if n is not None else _hex(c)) == key)
            kind, cols = "flat", [tuple(c)]
        strips[key] = {"index": i, "name": names[key], "kind": kind, "colors": [_hex(c) for c in cols],
                       "rect_px": [x0, y0, x0 + PAL_CELL, y0 + PAL_CELL], "faces": 0, "_lin": cols}
    # the picture
    img = bpy.data.images.new(pet + "_palette", PAL_SIZE, PAL_SIZE, alpha=False)
    px = [0.0] * (PAL_SIZE * PAL_SIZE * 4)
    for k in range(0, len(px), 4):
        px[k + 3] = 1.0
    for st in strips.values():
        x0, y0, x1, y1 = st["rect_px"]
        for y in range(y0, y1):
            if st["kind"] == "gradient":
                t = (y - y0 - PAL_INSET) / float(PAL_CELL - 2 * PAL_INSET - 1)
                t = max(0.0, min(1.0, t))
                a, b = st["_lin"]
                c = _to_srgb(tuple(a[j] + (b[j] - a[j]) * t for j in range(3)))
            else:
                c = _to_srgb(st["_lin"][0])
            row = PAL_SIZE - 1 - y                     # Blender's rows count up from the bottom
            for x in range(x0, x1):
                k = (row * PAL_SIZE + x) * 4
                px[k], px[k + 1], px[k + 2] = c
    img.pixels = px
    path = _os.path.join(out, pet + "_palette.png")
    img.filepath_raw = path
    img.file_format = "PNG"
    img.save()
    # each face onto its strip, on the "Palette" UV map
    uv = me.uv_layers.new(name="Palette")
    zr = {}
    for (name, c), poly in zip(facekey, me.polygons):
        key = name if name is not None else _hex(c)
        if key in grads:
            zs = [me.vertices[v].co.z for v in poly.vertices]
            lo, hi = zr.get(key, (1e9, -1e9))
            zr[key] = (min(lo, min(zs)), max(hi, max(zs)))
    for (name, c), poly in zip(facekey, me.polygons):
        key = name if name is not None else _hex(c)
        st = strips[key]
        st["faces"] += 1
        x0, y0, x1, y1 = st["rect_px"]
        u0, u1 = (x0 + PAL_INSET) / PAL_SIZE, (x1 - PAL_INSET) / PAL_SIZE
        v_top, v_bot = 1 - (y0 + PAL_INSET) / PAL_SIZE, 1 - (y1 - PAL_INSET) / PAL_SIZE
        n = poly.normal
        ax = max(range(3), key=lambda a: abs(n[a]))
        a, b = [i for i in range(3) if i != ax]
        cos = [me.vertices[v].co for v in poly.vertices]
        amin, amax = min(p[a] for p in cos), max(p[a] for p in cos)
        bmin, bmax = min(p[b] for p in cos), max(p[b] for p in cos)
        for li, vi in zip(poly.loop_indices, poly.vertices):
            p = me.vertices[vi].co
            fu = (p[a] - amin) / max(1e-6, amax - amin)
            if st["kind"] == "gradient":
                lo, hi = zr[key]
                fv = (hi - p.z) / max(1e-6, hi - lo)    # 0 at the top of the colour, 1 at its bottom
            else:
                fv = (p[b] - bmin) / max(1e-6, bmax - bmin)
            uv.data[li].uv = (u0 + (u1 - u0) * fu, v_top + (v_bot - v_top) * fv)
    info = {"_doc": "The palette of %s (art/animals/palette.py): each strip's colours and where it sits in %s_palette.png "
                    "(pixels, from the top left). Every face of the model sits inside one strip on its \"Palette\" UV map. "
                    "Written by the build: edit the spec, not this." % (spec["name"], pet),
            "id": pet, "name": spec["name"], "size": PAL_SIZE, "cell": PAL_CELL, "cols": PAL_COLS, "inset": PAL_INSET,
            "uv_map": "Palette",
            "strips": [{k: v for k, v in st.items() if not k.startswith("_")} for st in sorted(strips.values(), key=lambda s: s["index"])]}
    with open(_os.path.join(out, pet + "_palette.json"), "w") as fh:
        _json.dump(info, fh, indent=1)
    print("PALETTE %s %d strips, %d faces, %s" % (pet, len(strips), len(me.polygons), path))
    return img, info
