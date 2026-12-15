#!/bin/zsh
# From Roll Up Animals' tools (first written for Steal a Ride). Needs zsh (macOS's own shell).
# Take turns in the one shared Studio place (syncs, LoadAsset checks, playtests, screenshots).
#   tools/studio_lock.sh acquire <Owner>   waits its turn (first come, first served), then holds it
#   tools/studio_lock.sh release <Owner>   gives it back (only the owner can)
#   tools/studio_lock.sh who               prints the holder, how long it has held it, and the queue
# Hold it for one batch of Studio work at a time (a sync + playtest is a few minutes), never while
# working in Blender. A lock older than 20 minutes counts as abandoned and is taken over.
# Fair queue (2026-10-20): every waiter drops a ticket in .locks/studio-queue (named by the time it
# started waiting); only the oldest live ticket may take the lock, so a session that releases and
# acquires again goes to the back of the line.
L="$(cd "$(dirname "$0")/.." && pwd)/.locks/studio"
Q="${L}-queue"
mkdir -p "$(dirname "$L")" "$Q" # (not ${L:h}: run with bash that made the lock itself, with no owner: 2026-12-01)
age() { echo $(( $(date +%s) - $(stat -f %m "$L" 2>/dev/null || date +%s) )); }
first() {  # the oldest ticket whose waiter is still alive (dead waiters' tickets are removed)
	local t p
	for t in $(ls "$Q" 2>/dev/null | sort); do
		p=$(cat "$Q/$t" 2>/dev/null)
		if [[ -n $p ]] && kill -0 "$p" 2>/dev/null; then echo "$t"; return; fi
		rm -f "$Q/$t"
	done
}
case "$1" in
acquire)
	[[ -n $2 ]] || { echo "usage: $0 acquire <Owner>"; exit 2; }
	[[ "$(cat "$L/owner" 2>/dev/null)" == "$2" ]] && { touch "$L"; echo "already held by $2"; exit 0; }
	ticket="$(date +%s)$(printf %06d $((RANDOM * 30 + RANDOM % 30)))-$2"
	echo $$ > "$Q/$ticket"
	trap 'rm -f "$Q/$ticket"' EXIT
	trap 'rm -f "$Q/$ticket"; exit 130' INT TERM # (a waiter that is stopped stops: it used to wait on with no ticket, for ever)
	while true; do
		if [[ "$(first)" == "$ticket" ]]; then
			mkdir "$L" 2>/dev/null && break
			(( $(age) > 1200 )) && { echo "taking over stale lock from $(cat "$L/owner" 2>/dev/null)"; rm -rf "$L"; continue; }
		fi
		sleep 3
	done
	echo "$2" > "$L/owner"; echo "Studio held by $2" ;;
release)
	[[ "$(cat "$L/owner" 2>/dev/null)" == "$2" ]] && rm -rf "$L" && echo "released" || echo "not held by $2" ;;
who)
	[[ -d $L ]] && echo "$(cat "$L/owner" 2>/dev/null) for $(age) s" || echo "free"
	first >/dev/null
	ls "$Q" 2>/dev/null | sort | sed 's/^[0-9]*-/  waiting: /' ;;
*) echo "usage: $0 acquire|release <Owner> | who"; exit 2 ;;
esac
