"""The Pact form hero models (the Arts overhaul, 2026-11-08; docs/ARTS_OVERHAUL.md section 4). The owner, after testing
the blocky toys: "make the transformation animals looks a million times better ... something so dramatic and cool
looking". The bar is a huge, smooth, menacing creature with horns, mane and spikes. Built procedurally in headless
Blender:

  tools/one_blender.sh -P art/npc/forms/build_forms.py -- serpent|phoenix|all

Each creature (serpent.py, phoenix.py) is ONE skinned mesh on a flat armature (every bone a child of `root`, rest axes
= the world's, so the client sets each bone's WorldCFrame from the pose it works out every frame:
src/client/PactForms.luau), plus a glow mesh on the same bones (eyes, the pearl, feather edges...: Neon in game), each
in its own FBX (with other meshes in the file Roblox's importer takes it for a character rig and strips the bones),
exported like the wtube (global_scale 0.01, primary bone axis Y). The colour map (1,024 px) is painted in numpy from
each texel's region, params and 3D position (formlib.py) and set at runtime with MeshPart.TextureID.

Writes art/npc/forms/out/<name>.fbx, <name>_glow.fbx, <name>.png, <name>.json (bones and anchors in Roblox space,
triangles) and <name>.blend (for form_sheet.py). Budget (bible): 8,000 triangles a form, glow included.
"""
import os
import sys

import bpy

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import formlib as L  # noqa: E402

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "out")
BUDGET = 8000


def finish(name, g, gg, bones, anchors, painter, extra=None):
    """Mesh, atlas, paint, rig, export (body and glow on the same armature), meta."""
    os.makedirs(OUT, exist_ok=True)
    ob = L.to_mesh(g, name)
    L.unwrap(ob)
    filled, R, P1, P2, POS, NRM = L.raster(ob)
    img = painter(filled, R, P1, P2, POS, NRM)
    png = os.path.join(OUT, name + ".png")
    L.save_png(img, png)
    names = [b for b, _ in bones]
    L.weights_to_groups(ob, g, names)
    rg = L.rig(ob, bones, name)
    L.strip_params(ob)
    L.export_fbx({ob, rg}, os.path.join(OUT, name + ".fbx"))
    glow_name = name + "_glow"
    go = L.to_mesh(gg, glow_name)
    L.strip_params(go)
    L.weights_to_groups(go, gg, names)
    mod = go.modifiers.new("rig", "ARMATURE")
    mod.object = rg
    go.parent = rg
    L.export_fbx({go, rg}, os.path.join(OUT, glow_name + ".fbx"))
    lo, hi = L.bounds(ob)
    meta = {
        "name": name,
        "tris": g.ntris() + gg.ntris(),
        "bodyTris": g.ntris(),
        "glowTris": gg.ntris(),
        "bones": {b: L.roblox(p) for b, p in bones},
        "anchors": {k: L.roblox(p) for k, p in anchors.items()},
        "min": L.roblox((hi[0], lo[1], lo[2])),
        "max": L.roblox((lo[0], hi[1], hi[2])),
        "texture": os.path.basename(png),
        "glowMeshes": [glow_name],
    }
    if extra:
        meta.update(extra)
    L.write_meta(os.path.join(OUT, name + ".json"), meta)
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(OUT, name + ".blend"))
    print(f"{name}: {g.ntris()} + {gg.ntris()} glow = {meta['tris']} triangles, {len(bones)} bones")
    return meta


def main():
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else ["all"]
    which = args[0] if args else "all"
    ok = True
    if which in ("serpent", "all"):
        import serpent  # noqa: E402
        bpy.ops.wm.read_factory_settings(use_empty=True)
        g, gg, bones, anchors = serpent.build()
        ok &= finish("form_river_serpent", g, gg, bones, anchors, serpent.paint)["tris"] <= BUDGET
    if which in ("phoenix", "all"):
        import phoenix  # noqa: E402
        bpy.ops.wm.read_factory_settings(use_empty=True)
        g, gg, bones, anchors = phoenix.build()
        ok &= finish("form_phoenix", g, gg, bones, anchors, phoenix.paint)["tris"] <= BUDGET
    if not ok:
        print("FAIL: a form is over its 8,000-triangle budget")
        sys.exit(1)


main()
