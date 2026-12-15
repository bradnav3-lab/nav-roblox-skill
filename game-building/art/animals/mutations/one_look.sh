#!/bin/zsh
# Skill copy: Builds one look again for some animals (no pictures).
# From Roll Up Animals (its animal pipeline began in Unbox An Animal, which took it from Steal a Ride).
# Run: art/animals/mutations/one_look.sh <Look> <id> [<id> ...]
# Build one look of animals again (no pictures):  one_look.sh <Look> <id> [<id> ...]      e.g. after its colors changed
cd "$(dirname "$0")/../../.."
mu=$1; shift
for id in $@; do
	tools/one_blender.sh -P art/animals/mutations/mutate.py -- $id $mu > art/animals/mutations/logs/one_$id.log 2>&1
	grep -q EXPORTED art/animals/mutations/logs/one_$id.log && echo "ok $id" || echo "FAIL $id"
	rm -f art/animals/$id/mutations/$mu/*.blend art/animals/$id/mutations/$mu/{color,normal,rough,metal}.png
done
