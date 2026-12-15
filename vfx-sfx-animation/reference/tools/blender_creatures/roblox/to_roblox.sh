#!/bin/zsh
# One animal of either kind into Roblox, start to finish:  art/pets/roblox/to_roblox.sh <id> <PartName>
#   export (export_pet.py) -> upload the model (tools/opencloud.py) -> read its bones in the map lab (rest.py)
#   -> convert the clips (to_roblox_pet.py, tools/kfs.py) -> upload them (upload_clips.py) -> roblox/ids.json
# This game's place must be open in Studio (config/roblox.json; it stands in for a lab while unpublished). A model that is already
# uploaded (roblox/model_id exists and the built .glb is older than it) is not uploaded again.
set -e
[[ -e ${0:A:h}/.maplab_only ]] && MAPLAB_ONLY=1
ROOT="$(cd "$(dirname "$0")/../../.." && pwd)"; cd "$ROOT"
id=$1; part=$2
d=art/pets/$id/roblox
mkdir -p $d
if [[ ! -s $d/model_id || art/pets/$id/out/$id.glb -nt $d/model_id ]]; then
  tools/one_blender.sh -P art/pets/roblox/export_pet.py -- $id $part 2>&1 | grep -E "EXPORTED|Error|Traceback" | cut -c1-120
  name=$(python3 -c "import json,os; p='art/pets/$id/pet.json'; print(json.load(open(p if os.path.exists(p) else 'art/pets/specs/$id.json'))['name'])")
  for try in 1 2 3; do                         # Open Cloud sometimes answers "Unknown Error": the same upload, again
    mid=$(python3 tools/opencloud.py upload $d/$id.fbx Model "$name" "Fight Bosses for Eggs: $name" 2>&1 | tail -1)
    [[ $mid =~ '^[0-9]+$' ]] && break
    sleep 12
  done
  [[ $mid =~ '^[0-9]+$' ]] || { echo "$id: MODEL UPLOAD FAILED: $mid"; exit 1; }
  echo $mid > $d/model_id
  rm -f $d/rest.json
fi
# what shines: its emissive mask, uploaded as a Decal and turned into an image id in the map lab (glow.py)
if [[ -s art/pets/$id/out/${id}_glow.png ]]; then
  python3 art/pets/roblox/glow.py $id 2>&1 | tail -1
else
  rm -f $d/glow.json
fi
if [[ ! -s $d/rest.json ]]; then
  # MAPLAB_ONLY=1: another session holds the Studio lock for the real place and has said the map lab is free: do not queue
  [[ -n $MAPLAB_ONLY ]] || tools/studio_lock.sh acquire Animals-$id >/dev/null
  dm=$(python3 art/pets/roblox/lab_test.py state | grep -q "Mode: Play" && echo Server || echo Edit)
  python3 art/pets/roblox/rest.py $id $dm 2>&1 | tail -1 | cut -c1-140
  [[ -n $MAPLAB_ONLY ]] || tools/studio_lock.sh release Animals-$id >/dev/null
fi
tools/one_blender.sh -b -P art/pets/roblox/to_roblox_pet.py -- $id $part 2>&1 | grep -E "mismatch|missing in Roblox: \[.+\]|META|Error|Traceback" | cut -c1-200
rm -rf $d/anims
python3 art/pets/roblox/pet_kfs.py $d/anims.json $d/anims >/dev/null
python3 art/pets/roblox/upload_clips.py $id $part 2>&1 | tail -1
python3 - $id $part <<'PY'
import json, sys
pid, part = sys.argv[1:3]
d = "art/pets/%s/roblox/" % pid
import os
pet = json.load(open("art/pets/%s/pet.json" % pid if os.path.exists("art/pets/%s/pet.json" % pid) else "art/pets/specs/%s.json" % pid))
meta = json.load(open(d + "meta.json"))
_g = json.load(open("config/economy.json"))["game"]["rarities"]   # (Fight Bosses for Eggs) this game's heights, by rarity
height = pet.get("height") or _g["height"][_g["order"].index(pet["rarity"].lower())]  # a boss carries its own height
a = json.load(open(d + "anim_ids.json"))
rest = json.load(open(d + "rest.json"))
glow = json.load(open(d + "glow.json")) if os.path.exists(d + "glow.json") else None
json.dump({"_doc": "%s in Roblox. Uploaded through tools/opencloud.py, one skinned MeshPart. Model:ScaleTo(height / native_height); walk_speed and foot [x, z] are in studs at native_height. Read by tools/gen_pet_data.py." % pet["name"],
           "model": int(open(d + "model_id").read().strip()), "part": rest["part"], "native_height": meta["native_height"], "height": height, "rarity": pet["rarity"],
           "walk_speed": meta["walk_speed"], "reveal_s": meta["reveal_s"], "foot": meta["foot"],
           "bones": [b["name"] for b in rest["bones"]], **({"glow": glow["image"]} if glow else {}), "anims": {k: v for k, v in a.items() if not k.startswith("_")}},
          open(d + "ids.json", "w"), indent=1)
print("IDS %s model %s clips %s" % (pid, open(d + "model_id").read().strip(), {k: v for k, v in a.items() if not k.startswith("_")}))
PY
