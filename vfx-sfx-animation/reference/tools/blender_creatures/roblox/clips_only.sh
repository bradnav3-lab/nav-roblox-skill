#!/bin/zsh
# An animal whose CLIPS changed and whose model did not (a boss's knockout re-posed):
#   art/pets/roblox/clips_only.sh <id> [<id> ...]
# after `PET=<id> tools/one_blender.sh -P art/pets/build_block_pet.py` and art/pets/check_clips.py. Converts the clips
# (to_roblox_pet.py, pet_kfs.py), uploads the ones whose file changed (upload_clips.py keeps each clip's sha1) and
# puts their ids in roblox/ids.json. The model is NOT uploaded again: its model_id is touched, so to_roblox.sh
# does not take the rebuilt .glb for a new model. Then: python3 tools/gen_boss_data.py, tools/studio_sync.py.
set -e
ROOT="$(cd "$(dirname "$0")/../../.." && pwd)"; cd "$ROOT"
for id in "$@"; do
  d=art/pets/$id/roblox
  [[ -s $d/model_id && -s $d/rest.json && -s $d/ids.json ]] || { echo "$id: not uploaded yet: use to_roblox.sh"; exit 1; }
  part=$(python3 -c "import json; print(json.load(open('$d/ids.json'))['part'])")
  touch $d/model_id
  tools/one_blender.sh -b -P art/pets/roblox/to_roblox_pet.py -- $id $part 2>&1 | grep -E "mismatch|missing in Roblox: \[.+\]|META|Error|Traceback" | cut -c1-200
  rm -rf $d/anims
  python3 art/pets/roblox/pet_kfs.py $d/anims.json $d/anims >/dev/null
  python3 art/pets/roblox/upload_clips.py $id $part 2>&1 | grep -E "^uploaded|^retry|^DONE|failed"
  python3 - $id <<'PY'
import json, sys
d = "art/pets/%s/roblox/" % sys.argv[1]
ids = json.load(open(d + "ids.json"))
a = json.load(open(d + "anim_ids.json"))
ids["anims"] = {k: v for k, v in a.items() if not k.startswith("_")}
json.dump(ids, open(d + "ids.json", "w"), indent=1)
PY
done
