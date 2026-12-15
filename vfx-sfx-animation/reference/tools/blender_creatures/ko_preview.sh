#!/bin/zsh
# A quick look at how bosses and minions lie knocked out, without touching their built files:
#   art/pets/ko_preview.sh [id ...]      (no ids: every boss and minion)
# Builds only Defeated, Dizzy and ShakeOff at a tiny texture into .ko_preview/<id>/, then draws them all on
# .ko_preview/ko_sheet.png (art/pets/render_ko_sheet.py) and prints art/pets/check_clips.py's lines for them.
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"; cd "$ROOT"
D="$ROOT/.ko_preview"; mkdir -p "$D"
ids=("$@")
(( ${#ids} )) || ids=($(ls art/pets | grep -E '_(boss|minion)$'))
for id in $ids; do
  PET=$id RES=64 ONLY=Idle,Defeated,Dizzy,ShakeOff OUT_DIR="$D/$id" tools/one_blender.sh -P art/pets/build_block_pet.py 2>&1 \
    | grep -E "RESULT|Error|Traceback|line [0-9]+|error:|KO " | cut -c1-220
done
BLEND_DIR="$D" SHEET="$D/ko_sheet.png" tools/one_blender.sh -P art/pets/render_ko_sheet.py -- $ids 2>&1 | grep -E "SHEET|Error|Traceback|line [0-9]+"
BLEND_DIR="$D" tools/one_blender.sh -P art/pets/check_clips.py -- $ids 2>&1 | grep -E "CHECK|FAULT|LIES|Error|Traceback|line [0-9]+"
