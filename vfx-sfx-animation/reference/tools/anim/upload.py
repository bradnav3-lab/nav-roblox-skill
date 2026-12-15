"""Upload every clip (out/anims/*.rbxmx) as an Animation asset through tools/opencloud.py (your own Open Cloud key: env ROBLOX_OPEN_CLOUD_KEY, else ~/.config/roblox/opencloud_key, else Keychain "Roblox Open Cloud"; see game-building/manual/01-setup-and-keys.md)
and write out/ids.json; tools/gen_anims.py turns that into src/shared/AnimIds.luau. Unchanged
files are skipped by sha1 (out/upload_state.json). From Steal a Ride's art/player/upload.py.

  python3 art/anim/upload.py [Clip ...]
"""
import hashlib
import json
import os
import sys
import time

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "..", "..", "tools"))
import opencloud  # noqa: E402

want = set(sys.argv[1:])
state_path = os.path.join(HERE, "out", "upload_state.json")
state = json.load(open(state_path)) if os.path.exists(state_path) else {"ids": {}, "sha": {}}
data = json.load(open(os.path.join(HERE, "out", "anims.json")))
for clip in data:
    if want and clip not in want:
        continue
    fp = os.path.join(HERE, "out", "anims", clip + ".rbxmx")
    h = hashlib.sha1(open(fp, "rb").read()).hexdigest()
    if state["sha"].get(clip) == h and clip in state["ids"]:
        print("same", clip, state["ids"][clip])
        continue
    for attempt in range(4):
        try:
            aid = opencloud.upload_asset(fp, "Animation", f"EB {clip}", f"Elementborn R15 clip: {clip}")
            break
        except opencloud.OpenCloudError as e:
            msg = str(e)
            if " 401" in msg or " 403" in msg:
                raise SystemExit(f"refused (scope/universe): {msg[:300]}")
            print("retry", clip, msg[:160])   # Open Cloud sometimes answers INTERNAL "Unknown Error"
            time.sleep(5 * (attempt + 1))
    else:
        raise SystemExit(f"upload failed: {clip}")
    state["ids"][clip] = int(aid)
    state["sha"][clip] = h
    json.dump(state, open(state_path, "w"), indent=1)
    print("uploaded", clip, state["ids"][clip])

out = {"clips": {c: {"id": state["ids"].get(c), "length": d["length"], "loop": d["loop"], "priority": d["priority"],
                     "markers": {k: round(round(v * d["fps"]) / d["fps"], 3) for k, v in d["markers"].items()},
                     "spec": d.get("spec"), "keyed": d["keyed"]} for c, d in data.items()}}
json.dump(out, open(os.path.join(HERE, "out", "ids.json"), "w"), indent=1)
print("wrote art/anim/out/ids.json", sum(1 for c in data if state["ids"].get(c)), "of", len(data), "ids")
