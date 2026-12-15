# Skill copy: Uploads each mutation look's FBX as a Model and writes <id>/mutations/ids.json.
# From Roll Up Animals (its animal pipeline began in Unbox An Animal, which took it from Steal a Ride).
# Run: python3 art/animals/mutations/upload_looks.py <id> [--mu Golden]   (needs tools/opencloud.py)
# Comments below cite the reference game's own BIBLE.md, CLAUDE.md, docs and build steps; the rules they stand
# for are in this skill's manual/14-models-block.md, 15-models-meshy.md and 16-studs-color-texture.md.
"""Upload mutation looks as Models through Open Cloud (CLAUDE.md rule 3; Roll Up Animals, build step 10).

  python3 art/animals/mutations/upload_looks.py <id> [<id> ...] [--mu Golden]

Each look's FBX (art/animals/<id>/mutations/<Mu>/<id>_<mu>.fbx, made by mutate.py with its textures embedded) is sent
once as a Model, as this game's owner; Roblox makes the MeshPart, its bones and its SurfaceAppearance from it, as it does
for the plain animals (art/animals/roblox/to_roblox.sh). The id goes in art/animals/<id>/mutations/ids.json beside the
FBX's sha1, so a look that has not changed is never sent again; every upload is a line in
art/animals/<id>/mutations/upload.log. Then `python3 tools/gen_animals.py --collect` puts the ids in config/animals.json
and src/shared/AnimalAssets.luau. Never another game's ids.

Unbox put each look together in a lab place and uploaded it again whole, for its texture packs (docs/MUTATIONS.md 9).
Not here: the plain animals are fetched straight from their FBX uploads too (step 5a), and a look is loaded like them.
A call that fails is reported, and the next run looks at upload.log before sending it again (rule 7)."""
import hashlib
import json
import os
import sys
import time

HERE = os.path.dirname(os.path.abspath(__file__))
PETS = os.path.dirname(HERE)
ROOT = os.path.dirname(os.path.dirname(PETS))
sys.path.insert(0, os.path.join(ROOT, "tools"))
import opencloud  # noqa: E402

LOOKS = ("Golden", "Frozen", "Lava", "Storm", "Rainbow", "Galaxy")
args = sys.argv[1:]
only = None
if "--mu" in args:
    i = args.index("--mu")
    only = args[i + 1]
    del args[i:i + 2]
parts = {a["id"]: a["part"] for a in json.load(open(os.path.join(ROOT, "config", "animals.json")))["animals"].values()}
for pet in args:
    d = os.path.join(PETS, pet, "mutations")
    path = os.path.join(d, "ids.json")
    ids = json.load(open(path)) if os.path.exists(path) else {}
    ids["_doc"] = ("This animal's mutation looks as uploaded (art/animals/mutations/upload_looks.py): look -> model id, "
                   "the FBX's sha1 when it was sent, its triangles. tools/gen_animals.py --collect reads it.")
    for mu in LOOKS:
        if only and mu != only:
            continue
        fbx = os.path.join(d, mu, "%s_%s.fbx" % (pet, mu.lower()))
        info = json.load(open(os.path.join(d, mu, "info.json")))
        h = hashlib.sha1(open(fbx, "rb").read()).hexdigest()
        had = ids.get(mu)
        if had and had.get("sha") == h:
            print("same", pet, mu, had["model"])
            continue
        name = "%s %s" % (mu, parts[pet])
        t0 = time.time()
        try:
            mid = opencloud.upload_asset(fbx, "Model", name, "%s, its %s look" % (parts[pet], mu))
        except Exception as e:
            with open(os.path.join(d, "upload.log"), "a") as f:
                f.write("%s FAILED %s %s: %s\n" % (time.strftime("%Y-%m-%d %H:%M:%S"), pet, mu, str(e)[:300]))
            raise SystemExit("UPLOAD FAILED %s %s (look in the Creator Dashboard's list before sending it again): %s"
                             % (pet, mu, str(e)[:200]))
        ids[mu] = {"model": int(mid), "sha": h, "tris": info["tris"], "bytes": os.path.getsize(fbx)}
        json.dump(ids, open(path, "w"), indent=1)
        with open(os.path.join(d, "upload.log"), "a") as f:
            f.write("%s %s %s model %s (%.1fs, %d KB)\n" % (time.strftime("%Y-%m-%d %H:%M:%S"), pet, mu, mid,
                                                           time.time() - t0, os.path.getsize(fbx) // 1024))
        print("uploaded", pet, mu, mid)
print("DONE")
