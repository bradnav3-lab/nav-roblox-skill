#!/bin/zsh
# Skill copy: One animal's looks, built and drawn.
# From Roll Up Animals (its animal pipeline began in Unbox An Animal, which took it from Steal a Ride).
# Run: art/animals/mutations/look.sh <id> [view ...]
# One animal's looks, built and drawn:  art/animals/mutations/look.sh <id> [view ...]     (NO_BUILD=1: only drawn)
cd "$(dirname "$0")/../../.."
id=$1; shift
[[ -n $NO_BUILD ]] || tools/one_blender.sh -P art/animals/mutations/mutate.py -- $id 2>&1 | grep -E "EXPORTED|CHECK|Error|Traceback|line [0-9]+, |DONE|studs, eyes" | cut -c1-260
for v in ${@:-3q}; do
	RW=${RW:-440} tools/one_blender.sh -P art/animals/mutations/render_mutations.py -- $id --view $v 2>&1 | grep -E "Error|Traceback|line [0-9]+|missing" | cut -c1-200
	/usr/bin/python3 art/animals/mutations/sheet.py $id $v
done
