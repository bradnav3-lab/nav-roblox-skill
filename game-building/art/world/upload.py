# upload.py: uploads each changed pack FBX as a Model through tools/opencloud.py (the key contract is that tool's, see
# manual/01 and 03) and writes its id into config/world.json "packs". Skips a pack whose sha1 is unchanged. From Roll Up
# Animals. Run: python3 art/world/upload.py [pack ...]
# It retries an Open Cloud INTERNAL error (uploads cost no credits) and stops at once on a 401 or 403.
# Comments inside cite the reference game's build steps, BIBLE.md sections and CLAUDE.md rule numbers: they are its
# history, kept because they say why, not this game's numbering.
"""Upload the world's packs (art/world/build/pack_<name>.fbx, from art/world/build.py) as Model assets through
tools/opencloud.py, as this game's owner, and write their ids into config/world.json {"packs": {name: id}}.
A pack whose file has not changed since its last upload is skipped (sha1 kept under "_sha"). Copied in method from
Unbox An Animal's art/map/upload.py and our art/animals/roblox/upload_clips.py. Ids are never typed anywhere:
art/world/install_kit.py reads them from config/world.json.

  python3 art/world/upload.py [pack ...]"""
import hashlib
import json
import os
import sys
import time

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
sys.path.insert(0, os.path.join(ROOT, "tools"))
import opencloud  # noqa: E402

REC = os.path.join(ROOT, "config", "world.json")
rec = json.load(open(REC)) if os.path.exists(REC) else {}
rec.setdefault("_doc", "The world's packs: one Model asset per pack, uploaded by art/world/upload.py. "
               "art/world/install_kit.py reads these ids; nothing else does. Never another game's ids.")
packs = rec.setdefault("packs", {})
sha = rec.setdefault("_sha", {})
only = sys.argv[1:]
for f in sorted(os.listdir(os.path.join(HERE, "build"))):
    if not (f.startswith("pack_") and f.endswith(".fbx")):
        continue
    name = f[5:-4]
    if only and name not in only:
        continue
    fp = os.path.join(HERE, "build", f)
    h = hashlib.sha1(open(fp, "rb").read()).hexdigest()
    if sha.get(name) == h and name in packs:
        print("same", name, packs[name])
        continue
    for attempt in range(4):
        try:
            aid = opencloud.upload_asset(fp, "Model", "GAME_world_" + name, "World pack " + name)
            break
        except Exception as e:              # Open Cloud sometimes answers INTERNAL "Unknown Error": try again (uploads cost nothing)
            msg = str(e)
            if "401" in msg or "403" in msg:
                raise SystemExit("refused: " + msg[:300])
            print("retry", name, msg[:160])
            time.sleep(5 * (attempt + 1))
    else:
        raise SystemExit("upload failed: " + name)
    packs[name] = int(aid)
    sha[name] = h
    json.dump(rec, open(REC, "w"), indent=1)
    print("uploaded", name, packs[name], flush=True)
print("DONE", len(packs), "packs")
