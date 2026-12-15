#!/bin/zsh
# Skill copy: One animal into Roblox: export, upload, rest bones, clips, ids into config/animals.json.
# From Roll Up Animals (its animal pipeline began in Unbox An Animal, which took it from Steal a Ride).
# Run: art/animals/roblox/to_roblox.sh <id> <PartName>
# One block animal into Roblox, start to finish (docs/ART_PIPELINE.md section 2):  art/animals/roblox/to_roblox.sh <id> <Part>
#   export (export_pet.py) -> upload the model (tools/opencloud.py) -> read its bones (rest.py)
#   -> convert the clips (to_roblox_pet.py, pet_kfs.py) -> upload them (upload_clips.py) -> config/animals.json and
#   src/shared/AnimalAssets.luau (tools/gen_animals.py --collect).
# Adapted from Unbox An Animal's art/pets/roblox/to_roblox.sh for Roll Up Animals: no glow, no ids.json, the height
# is the rarity's stands and the model is built at it. A model already uploaded (roblox/model_id exists and the built
# .glb is older than it) is not uploaded again. Never run while this session or another is in Blender holding the
# Studio lock: rest.py takes the lock itself. The animal lab (art/lab/animal_lab.rbxlx) is used when it is open;
# READ_IN_PLACE=1 reads the bones in the real place instead (the copy is never parented, so it never enters it).
set -e
ROOT="$(cd "$(dirname "$0")/../../.." && pwd)"; cd "$ROOT"
id=$1; part=$2
[[ -n $id && -n $part ]] || { echo "usage: $0 <id> <Part>"; exit 2; }
d=art/animals/$id/roblox
mkdir -p $d
if [[ ! -s $d/model_id || art/animals/$id/out/$id.glb -nt $d/model_id ]]; then
  tools/one_blender.sh -b -P art/animals/roblox/export_pet.py -- $id $part 2>&1 | grep -E "EXPORTED|Error|Traceback" | cut -c1-120
  # (an upload that failed may still have been made: look in the Creator Dashboard's list before sending it again)
  mid=$(python3 tools/opencloud.py upload $d/$id.fbx Model "$part" 2>&1 | tee $d/upload.log | tail -1)
  [[ $mid =~ '^[0-9]+$' ]] || { echo "$id: MODEL UPLOAD FAILED (see $d/upload.log)"; exit 1; }
  echo $mid > $d/model_id
  rm -f $d/rest.json
fi
if [[ ! -s $d/rest.json ]]; then
  tools/studio_lock.sh acquire Animals-$id >/dev/null
  python3 art/animals/roblox/rest.py $id Edit 2>&1 | tail -1 | cut -c1-140
  tools/studio_lock.sh release Animals-$id >/dev/null
fi
tools/one_blender.sh -b -P art/animals/roblox/to_roblox_pet.py -- $id $part 2>&1 | grep -E "mismatch|missing in Roblox: \[.+\]|WROTE|Error|Traceback" | cut -c1-200
rm -rf $d/anims
python3 art/animals/roblox/pet_kfs.py $d/anims.json $d/anims >/dev/null
python3 art/animals/roblox/upload_clips.py $id $part 2>&1 | tail -1
python3 tools/gen_animals.py --collect
