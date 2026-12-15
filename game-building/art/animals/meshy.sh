#!/bin/zsh
# Skill copy: One Meshy animal, start to finish: clean colours, build, check sheet.
# From Roll Up Animals (its animal pipeline began in Unbox An Animal, which took it from Steal a Ride).
# Run: art/animals/meshy.sh <id> [Clip:frame ...]
# One Meshy giant, start to finish:  art/animals/meshy.sh <id> [Clip:frame ...]
#   colours (clean_texture.py: the palette grid and the clean texture; a first palette.json is made if there is none)
#   -> build (build_meshy_pet.py: eyes, soft bones, studs, clips, the stretch and turn measures)
#   -> check sheet (render_block_sheet.py: four views at rest, then the clip frames asked for)
# Copied from Unbox An Animal's art/pets/meshy.sh (2026-12-11, build step 5b). The colour step needs the Python with
# numpy and OpenCV (/usr/bin/python3 here; Homebrew's python3 has neither).
set -e
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"; cd "$ROOT"
id=$1; shift
/usr/bin/python3 art/animals/clean_texture.py $id --auto
PET=$id tools/one_blender.sh -P art/animals/build_meshy_pet.py 2>&1 | grep -E "RESULT|RIG|EYES|GAZE|LID|LEGS|CLIP|STRETCH|FAULT|Error|Traceback|line [0-9]+|rror:" | cut -c1-300 || true
ZOOM=${ZOOM:-1.2} tools/one_blender.sh -P art/animals/render_block_sheet.py -- $id "$@" 2>&1 | grep -E "Error|Traceback" || true
