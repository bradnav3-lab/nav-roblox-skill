#!/bin/zsh
# Skill copy: One block animal, start to finish: spec, build, check sheet.
# From Roll Up Animals (its animal pipeline began in Unbox An Animal, which took it from Steal a Ride).
# Run: art/animals/make.sh <id> [Clip:frame ...]   (SPEC_ONLY=1, NO_SHEET=1)
# One block animal, start to finish:  art/animals/make.sh <id> [Clip:frame ...]
#   spec (art/animals/<id>/make_spec.py) -> build (build_block_pet.py: palette, bake, clips) -> check sheet
#   (render_block_sheet.py). Copied from Unbox An Animal's art/pets/make.sh, 2026-12-11.
# SPEC_ONLY=1 stops after the spec and its flat preview; NO_SHEET=1 after the build.
set -e
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
cd "$ROOT"
id=$1; shift
/usr/bin/python3 art/animals/$id/make_spec.py
[[ -n $SPEC_ONLY ]] && exit 0
PET=$id tools/one_blender.sh -P art/animals/build_block_pet.py 2>&1 | grep -E "RESULT|BUDGET|PALETTE|NO LID|Error|Traceback|line [0-9]+|error:" || true
[[ -n $NO_SHEET ]] && exit 0
tools/one_blender.sh -P art/animals/render_block_sheet.py -- $id "$@" 2>&1 | grep -E "SHEET|Error|Traceback" || true
