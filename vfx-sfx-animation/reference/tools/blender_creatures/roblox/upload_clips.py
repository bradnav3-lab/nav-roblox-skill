"""Upload an animal's clips (art/pets/<id>/roblox/anims/*.rbxmx, from tools/kfs.py) as Animation assets through
tools/opencloud.py and write art/pets/<id>/roblox/anim_ids.json {Clip: id}. Steal a Ride's art/mounts/upload_clips.py.
A clip whose file has not changed since its last upload is skipped (sha1 kept in anim_ids.json["_sha"]).

  python3 art/pets/roblox/upload_clips.py <id> <Name>"""
import hashlib
import json
import os
import sys
import time

HERE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(HERE, "..", "..", "tools"))
import opencloud  # noqa: E402

pet, name = sys.argv[1], sys.argv[2]
D = os.path.join(HERE, pet, "roblox")
path = os.path.join(D, "anim_ids.json")
ids = json.load(open(path)) if os.path.exists(path) else {}
sha = ids.setdefault("_sha", {})
for f in sorted(os.listdir(os.path.join(D, "anims"))):
    clip = f[len(name) + 1:-6]
    fp = os.path.join(D, "anims", f)
    h = hashlib.sha1(open(fp, "rb").read()).hexdigest()
    if sha.get(clip) == h and clip in ids:
        print("same", clip, ids[clip])
        continue
    for attempt in range(4):
        try:
            aid = opencloud.upload_asset(fp, "Animation", "%s %s" % (name, clip), "Fight Bosses for Eggs: %s, %s" % (name, clip))
            break
        except Exception as e:              # Open Cloud sometimes answers INTERNAL "Unknown Error": try again
            print("retry", clip, str(e)[:160])
            time.sleep(5 * (attempt + 1))
    else:
        raise SystemExit("upload failed: " + clip)
    ids[clip] = int(aid)
    sha[clip] = h
    json.dump(ids, open(path, "w"), indent=1)
    print("uploaded", clip, ids[clip])
print("DONE", len([k for k in ids if not k.startswith("_")]), "clips")
