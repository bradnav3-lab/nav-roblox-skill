"""Upload the VFX textures (art/vfx/out/tex/*.png, from make_textures.py) and the mesh kit (out/vfx_kit.fbx, from
build_vfx.py) through Open Cloud, then write art/vfx/ids.json for tools/gen_vfx.py.

  python3 art/vfx/upload.py [--kit] [--tex]      (both when neither is given)

Textures go up as Decals and the image id behind each is read in Studio (InsertService:LoadAsset), as
tools/upload_ui_sheets.py does. The caller holds the Studio lock (tools/studio_lock.sh acquire <Owner>).
Unchanged files are skipped by sha1 (ids.json keeps the hashes).
"""
import hashlib
import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "..", "..", "tools"))
import opencloud as oc  # noqa: E402
from upload_ui_sheets import RESOLVE, studio_run, upload_decal  # noqa: E402

IDS = os.path.join(HERE, "ids.json")
TEX = os.path.join(HERE, "out", "tex")


def sha(path):
    return hashlib.sha1(open(path, "rb").read()).hexdigest()


def main():
    args = sys.argv[1:]
    do_kit = "--kit" in args or not args
    do_tex = "--tex" in args or not args
    ids = json.load(open(IDS))
    ids.setdefault("sha", {})
    ids.setdefault("tex", {})
    if do_kit:
        fbx = os.path.join(HERE, "out", "vfx_kit.fbx")
        h = sha(fbx)
        if ids["sha"].get("kit") != h:
            ids["kit"] = oc.upload_asset(fbx, "Model", "EB VFX kit", "Elementborn VFX mesh kit (art/vfx/build_vfx.py)")
            ids["sha"]["kit"] = h
            json.dump(ids, open(IDS, "w"), indent=1)
            print("kit", ids["kit"])
    if do_tex:
        decals = {}
        for fn in sorted(os.listdir(TEX)):
            if not fn.endswith(".png") or fn.startswith("_"):
                continue
            name = fn[:-4]
            h = sha(os.path.join(TEX, fn))
            if ids["sha"].get("tex:" + name) == h and ids["tex"].get(name):
                continue
            decals[name] = upload_decal(os.path.join(TEX, fn), "EB VFX " + name, "Elementborn VFX texture " + name)
            print("decal", name, decals[name])
            ids["sha"]["tex:" + name] = h
            ids["tex"][name] = None
            ids.setdefault("decal", {})[name] = decals[name]
            json.dump(ids, open(IDS, "w"), indent=1)
        need = {n: ids["decal"][n] for n, v in ids["tex"].items() if not v}
        if need:
            got = studio_run(RESOLVE % ", ".join(str(d) for d in need.values()))
            for n, d in need.items():
                img = got.get(str(d), "")
                if img.isdigit():
                    ids["tex"][n] = int(img)
                else:
                    print("  no image id yet for", n, img)
            json.dump(ids, open(IDS, "w"), indent=1)
        missing = [n for n, v in ids["tex"].items() if not v]
        if missing:
            raise SystemExit(f"image ids missing (rerun in a minute): {missing}")
        print("textures:", len(ids["tex"]))


if __name__ == "__main__":
    main()
