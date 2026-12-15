#!/bin/zsh
# Skill copy: Runs headless Blender with at most two jobs at once and one render at a time.
# From Roll Up Animals (its animal pipeline began in Unbox An Animal, which took it from Steal a Ride).
# Run: tools/one_blender.sh -b -P <script> [-- args]
# Run headless Blender, at most 2 at once across every session (the reference game's designer, 2026-10-20: the 8 GB Mac
# handles two non-video jobs; six parallel EEVEE renders froze it before). Usage:
#   tools/one_blender.sh -P <script> [-P <script> ...] [-- args]   (same args as `Blender -b`)
# - Slots are lock directories (mkdir is atomic): .locks/blender (also what the old one-at-a-time
#   script used) and .locks/blender.2. A slot whose owner died is cleared.
# - The second slot is only taken while memory_pressure reports at least MIN_FREE % free.
# - A job that renders images (a -P script whose name matches RENDER) also takes .locks/blender-render,
#   so only one job renders at a time. Keep renders few and small; never render videos.
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
L="$ROOT/.locks"
mkdir -p "$L"
MIN_FREE=25
RENDER='(frames|preview|posetest|grid_views|bake_studs|headshot|eyecheck|try_face|face_review|face_sheet|render|shot|sheet|thumb)'

free_pct() { memory_pressure 2>/dev/null | awk -F': ' '/free percentage/ {gsub("%","",$2); print $2+0}'; }
take() {  # take lock dir $1 if free (clearing a dead owner's); 0 on success
	local d=$1 p
	if mkdir "$d" 2>/dev/null; then echo $$ > "$d/pid"; return 0; fi
	p=$(cat "$d/pid" 2>/dev/null)
	[[ -n $p ]] && ! kill -0 "$p" 2>/dev/null && rm -rf "$d"
	return 1
}
render=0
for a in "$@"; do [[ ${a:t} =~ $RENDER ]] && render=1; done

held=()
cleanup() { for d in $held; do [[ "$(cat "$d/pid" 2>/dev/null)" == "$$" ]] && rm -rf "$d"; done; }
trap cleanup EXIT INT TERM
until (( ${#held} )); do
	if take "$L/blender"; then held+=("$L/blender"); break; fi
	f=$(free_pct)
	if [[ -n $f ]] && (( f >= MIN_FREE )) && take "$L/blender.2"; then held+=("$L/blender.2"); break; fi
	sleep 3
done
if (( render )); then
	until take "$L/blender-render"; do sleep 3; done
	held+=("$L/blender-render")
fi
"${BLENDER:-/Applications/Blender.app/Contents/MacOS/Blender}" -b "$@"   # BLENDER: another Blender binary
