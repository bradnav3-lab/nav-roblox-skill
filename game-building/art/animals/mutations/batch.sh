#!/bin/zsh
# Skill copy: Builds animals' six looks and their review pictures.
# From Roll Up Animals (its animal pipeline began in Unbox An Animal, which took it from Steal a Ride).
# Run: art/animals/mutations/batch.sh <id> [<id> ...]
# Build animals' six looks and draw their check pictures (art/animals/mutations/review/<id>.png):  batch.sh <id> [<id> ...]
# Logs in art/animals/mutations/logs/. The .blend files and the loose maps go once the picture is drawn (the disk is small):
# what is left of a look is its fbx, its frames and info.json. RW: the size of a tile (236).
cd "$(dirname "$0")/../../.."
mkdir -p art/animals/mutations/logs
for id in $@; do
	log=art/animals/mutations/logs/$id.log
	tools/one_blender.sh -P art/animals/mutations/mutate.py -- $id > $log 2>&1
	n=$(grep -c EXPORTED $log)
	if (( n != 6 )); then echo "FAIL $id ($n of 6): $(grep -E 'Error|rror:' $log | tail -1 | cut -c1-200)"; continue; fi
	ZX=1.04 ZY=1.30 RW=${RW:-236} tools/one_blender.sh -P art/animals/mutations/render_mutations.py -- $id --view 3q,3qb > art/animals/mutations/logs/r_$id.log 2>&1
	/usr/bin/python3 art/animals/mutations/review.py $id
	grep CHECK $log | cut -c1-170
	# (Roll Up Animals: the .blend files are kept until check_clips.py and drift_check.py have run on them)
done
