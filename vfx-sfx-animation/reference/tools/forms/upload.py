"""Upload the Pact form hero models through Open Cloud and write art/npc/forms/ids.json for tools/gen_forms.py: each
form's skinned body (out/<name>.fbx) and glow mesh (out/<name>_glow.fbx) as their own Models (one skinned mesh per
file, the wtube rule), and its 1,024 px colour map (out/<name>.png) as a Decal whose image id is read in Studio
(InsertService:LoadAsset), as art/vfx/upload.py does. Unchanged files are skipped by sha1. The image-id step needs the
Studio lock (tools/studio_lock.sh acquire <Owner>); --no-resolve uploads only.

  python3 art/npc/forms/upload.py [form_river_serpent form_phoenix] [--no-resolve]
"""
import hashlib
import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "..", "..", "..", "tools"))
import opencloud as oc  # noqa: E402
from upload_ui_sheets import RESOLVE, studio_run, upload_decal  # noqa: E402

IDS = os.path.join(HERE, "ids.json")
OUT = os.path.join(HERE, "out")
FORMS = ["form_river_serpent", "form_phoenix"]
LABEL = {"form_river_serpent": "EB River Serpent form", "form_phoenix": "EB Phoenix form"}
DOC = "Pact form hero model ids (art/npc/forms/upload.py); tools/gen_forms.py writes src/shared/FormAssets.luau."


def sha(path):
    return hashlib.sha1(open(path, "rb").read()).hexdigest()


def save(ids):
    ids["_doc"] = DOC
    json.dump(ids, open(IDS, "w"), indent=1, sort_keys=True)


def main():
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    names = args or FORMS
    ids = json.load(open(IDS)) if os.path.exists(IDS) else {}
    ids.setdefault("sha", {})
    for name in names:
        e = ids.setdefault(name, {})
        for key, fn, what in (("model", name + ".fbx", ""), ("glow", name + "_glow.fbx", " glow")):
            path = os.path.join(OUT, fn)
            h = sha(path)
            if ids["sha"].get(f"{name}:{key}") == h and e.get(key):
                print(name, key, "unchanged", e[key])
                continue
            e[key] = int(oc.upload_asset(path, "Model", LABEL[name] + what,
                                         "Elementborn Pact form (art/npc/forms/build_forms.py)"))
            ids["sha"][f"{name}:{key}"] = h
            save(ids)
            print(name, key, e[key])
        png = os.path.join(OUT, name + ".png")
        h = sha(png)
        if ids["sha"].get(f"{name}:tex") != h or not e.get("tex"):
            e["decal"] = upload_decal(png, LABEL[name] + " skin", "Elementborn Pact form colour map " + name)
            e["tex"] = None
            ids["sha"][f"{name}:tex"] = h
            save(ids)
            print(name, "decal", e["decal"])
    if "--no-resolve" in sys.argv:
        return
    need = {n: ids[n]["decal"] for n in names if not ids[n].get("tex")}
    if need:
        got = studio_run(RESOLVE % ", ".join(str(d) for d in need.values()))
        for n, d in need.items():
            img = got.get(str(d), "")
            if img.isdigit():
                ids[n]["tex"] = int(img)
            else:
                print("  no image id yet for", n, img)
        save(ids)
    missing = [n for n in names if not ids[n].get("tex")]
    if missing:
        raise SystemExit(f"image ids missing (rerun in a minute): {missing}")
    print({n: ids[n] for n in names})


if __name__ == "__main__":
    main()
