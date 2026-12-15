#!/bin/zsh
# One block pet, start to finish:  art/pets/make.sh <id> [Clip:frame ...]
#   spec (art/pets/<id>/make_spec.py) -> build (build_block_pet.py) -> check sheet (render_block_sheet.py)
# SPEC_ONLY=1 stops after the spec and its flat preview.
set -e
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
cd "$ROOT"
id=$1; shift
python3 art/pets/$id/make_spec.py
[[ -n $SPEC_ONLY ]] && exit 0
PET=$id tools/one_blender.sh -P art/pets/build_block_pet.py 2>&1 | grep -E "RESULT|Error|Traceback|line [0-9]+|error:" || true
[[ -n $NO_SHEET ]] && exit 0
tools/one_blender.sh -P art/pets/render_block_sheet.py -- $id "$@" 2>&1 | grep -E "SHEET|Error|Traceback" || true
