"""Contact sheet of the Art kit (art/vfx/out/art_kit.fbx, from build_artkit.py): every piece imported from the FBX
(the file that goes to Roblox, with its own normals), rendered small in Workbench with backface culling on, so a
one-sided sheet shows holes, from three views: the front 3/4 above, behind and below, and straight down (flat
pieces) or side-on (everything else). Tiled with labels into art/vfx/out/art_kit_sheet.png (single tiles in
out/artkit_sheet/).

  tools/one_blender.sh -P art/vfx/artkit_sheet.py [-- ak_name ...]
"""
import json
import math
import os
import sys

import bpy
import numpy as np
from mathutils import Vector

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "out")
TILES = os.path.join(OUT, "artkit_sheet")
TILE = 220
PER_ROW = 3  # pieces per row (three tiles each)

COLORS = {  # rough game colours, so each piece reads as what it is
    "flame": (1.0, 0.45, 0.08), "wisp": (0.35, 1.0, 0.75), "torus": (1.0, 0.75, 0.2), "arc": (0.45, 0.6, 1.0),
    "blade": (0.55, 0.85, 1.0), "slash": (1.0, 0.55, 0.3), "spike": (0.7, 0.75, 0.8), "horn": (0.85, 0.8, 0.7),
    "feather": (1.0, 0.7, 0.2), "wing": (1.0, 0.6, 0.15), "helix": (0.4, 0.9, 1.0), "funnel": (0.75, 0.8, 0.9),
    "dome": (0.55, 0.8, 1.0), "meteor": (0.42, 0.38, 0.36), "crust": (0.25, 0.22, 0.2), "plate": (0.55, 0.57, 0.6),
    "fang": (0.95, 0.95, 0.88), "jaw": (0.3, 0.75, 0.8), "head": (0.25, 0.7, 0.75), "eye": (1.0, 0.95, 0.4),
    "ripple": (0.75, 0.55, 1.0), "mound": (0.85, 0.7, 0.42), "bolt": (1.0, 1.0, 0.55), "cloud": (0.92, 0.94, 0.97),
    "crack": (1.0, 0.5, 0.1),
}


def lin(c):
    return c ** 2.2


def colour(name):
    for k, v in COLORS.items():
        if k in name:
            return v
    return (0.8, 0.8, 0.8)


def setup():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.fbx(filepath=os.path.join(OUT, "art_kit.fbx"))
    obs = {o.name: o for o in bpy.data.objects if o.type == "MESH"}
    for o in obs.values():
        o.scale = (1, 1, 1)  # exported at 1/100 (Roblox reads centimetres)
        m = bpy.data.materials.new(o.name)
        r, g, b = colour(o.name)
        m.diffuse_color = (lin(r), lin(g), lin(b), 1.0)
        o.data.materials.clear()
        o.data.materials.append(m)
        o.hide_render = True
    bpy.context.view_layer.update()
    sc = bpy.context.scene
    sc.render.engine = "BLENDER_WORKBENCH"
    sc.render.resolution_x = TILE
    sc.render.resolution_y = TILE
    sc.render.film_transparent = False
    sh = sc.display.shading
    sh.light = "STUDIO"
    sh.color_type = "MATERIAL"
    sh.show_backface_culling = True
    sh.show_specular_highlight = True
    sh.show_cavity = False
    sh.show_shadows = False
    try:
        sh.show_object_outline = True
    except Exception:
        pass
    sc.view_settings.view_transform = "Standard"
    world = bpy.data.worlds.new("w")
    world.color = (0.16, 0.17, 0.2)
    sc.world = world
    lab = bpy.data.materials.new("label")
    lab.diffuse_color = (1, 1, 1, 1)
    return obs, lab


def world_box(o):
    pts = [o.matrix_world @ Vector(c) for c in o.bound_box]
    lo = Vector([min(p[i] for p in pts) for i in range(3)])
    hi = Vector([max(p[i] for p in pts) for i in range(3)])
    return lo, hi


def shoot(path, target, direction, radius, text, lab):
    cd = bpy.data.cameras.new("cam")
    cd.type = "ORTHO"
    cd.ortho_scale = radius * 2.25
    cd.clip_start = 0.01
    cd.clip_end = radius * 40
    cam = bpy.data.objects.new("cam", cd)
    bpy.context.collection.objects.link(cam)
    d = Vector(direction).normalized()
    cam.location = target + d * (radius * 8)
    cam.rotation_euler = (-d).to_track_quat("-Z", "Y").to_euler()
    bpy.context.view_layer.update()
    lbl = None
    if text:
        cu = bpy.data.curves.new("lbl", "FONT")
        cu.body = text
        cu.size = cd.ortho_scale * 0.075
        lbl = bpy.data.objects.new("lbl", cu)
        bpy.context.collection.objects.link(lbl)
        lbl.data.materials.append(lab)
        lbl.parent = cam
        lbl.location = (-cd.ortho_scale * 0.48, cd.ortho_scale * 0.41, -radius * 0.5)
    bpy.context.scene.camera = cam
    bpy.context.scene.render.filepath = path
    bpy.ops.render.render(write_still=True)
    if lbl:
        bpy.data.objects.remove(lbl)
    bpy.data.objects.remove(cam)


def main():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    meta = json.load(open(os.path.join(OUT, "art_kit.json")))["pieces"]
    names = argv or list(meta)
    obs, lab = setup()
    os.makedirs(TILES, exist_ok=True)
    tiles = []
    for name in names:
        o = obs[name]
        o.hide_render = False
        lo, hi = world_box(o)
        c = (lo + hi) / 2
        r = max((hi - lo).length / 2, 0.05)
        flat = meta[name]["orient"].startswith("flat") or name in ("ak_wing", "ak_ripple", "ak_crack", "ak_slash")
        # Blender axes after the import: Z up, -Y is the piece's forward (Roblox -Z), -X is Roblox +X
        views = [("a", (0.6, -1.0, 0.7), name), ("b", (-0.55, 1.0, -0.6), "behind/below"),
                 ("c", (0.0, -0.02, 1.0) if flat else (1.0, 0.0, 0.08), "top" if flat else "side (from -X)")]
        row = []
        for tag, d, text in views:
            p = os.path.join(TILES, f"{name}_{tag}.png")
            shoot(p, c, d, r, text, lab)
            row.append(p)
        tiles.append(row)
        o.hide_render = True
    rows = math.ceil(len(tiles) / PER_ROW)
    W, H = PER_ROW * 3 * TILE + (PER_ROW - 1) * 8, rows * TILE + (rows - 1) * 4
    sheet = np.zeros((H, W, 4), np.float32)
    sheet[..., 3] = 1.0
    for n, row in enumerate(tiles):
        r_, c_ = divmod(n, PER_ROW)
        for t, p in enumerate(row):
            im = bpy.data.images.load(p)
            a = np.array(im.pixels[:], dtype=np.float32).reshape(im.size[1], im.size[0], 4)
            bpy.data.images.remove(im)
            y0 = H - (r_ + 1) * TILE - r_ * 4  # Blender images run bottom-up
            x0 = c_ * (3 * TILE + 8) + t * TILE
            sheet[y0:y0 + TILE, x0:x0 + TILE] = a
    img = bpy.data.images.new("sheet", W, H, alpha=True)
    img.pixels = sheet.ravel()
    out = os.path.join(OUT, "art_kit_sheet.png" if not argv else "art_kit_sheet_part.png")
    img.filepath_raw = out
    img.file_format = "PNG"
    img.save()
    print("sheet:", out)


main()
