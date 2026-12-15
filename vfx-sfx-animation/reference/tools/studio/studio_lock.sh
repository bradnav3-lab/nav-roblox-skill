#!/bin/zsh
# Take turns in the one shared Studio place (syncs, LoadAsset checks, playtests, screenshots).
#   tools/studio_lock.sh acquire <Owner>   waits its turn (first come, first served), then holds it
#   tools/studio_lock.sh release <Owner>   gives it back (only the owner can)
#   tools/studio_lock.sh who               prints the holder, how long it has held it, and the queue
# Hold it for one batch of Studio work at a time (a sync + playtest is a few minutes), never while
# working in Blender. A lock older than 20 minutes counts as abandoned and is taken over.
# Fair queue (2026-10-20): every waiter drops a ticket in .locks/studio-queue (named by the time it
# started waiting); only the oldest live ticket may take the lock, so a session that releases and
# acquires again goes to the back of the line. A waiter that is killed (a command timeout) keeps its
# ticket for 90 s, and the same owner's next acquire reuses it, keeping its place (2026-11-08).
L="$(cd "$(dirname "$0")/.." && pwd)/.locks/studio"
Q="${L}-queue"
mkdir -p "${L:h}" "$Q"
age() { echo $(( $(date +%s) - $(stat -f %m "$L" 2>/dev/null || date +%s) )); }
fresh() {  # was ticket $1 touched in the last 90 s? (waiters touch theirs every 3 s; one whose command timed out
	# keeps its place for 90 s, so its retry comes back to the same spot)
	local m now
	now=$(date +%s)
	m=$(stat -f %m "$Q/$1" 2>/dev/null || echo 0)
	(( now - m < 90 ))
}
first() {  # the oldest live ticket (stale ones are removed)
	local t
	for t in $(ls "$Q" 2>/dev/null | sort); do
		fresh "$t" && { echo "$t"; return; }
		rm -f "$Q/$t"
	done
}
case "$1" in
acquire)
	[[ -n $2 ]] || { echo "usage: $0 acquire <Owner>"; exit 2; }
	[[ "$(cat "$L/owner" 2>/dev/null)" == "$2" ]] && { touch "$L"; echo "already held by $2"; exit 0; }
	# the same owner keeps its ticket (its place in line) across retries (2026-11-08: agents' commands time out)
	ticket=""
	for t in $(ls "$Q" 2>/dev/null | sort); do
		[[ ${t#*-} == "$2" ]] && fresh "$t" && { ticket=$t; break; }
	done
	[[ -n $ticket ]] || ticket="$(date +%s)$(printf %06d $((RANDOM * 30 + RANDOM % 30)))-$2"
	echo $$ > "$Q/$ticket"
	while true; do
		touch "$Q/$ticket"
		# an earlier acquire by this owner may have got it while this one waited
		[[ "$(cat "$L/owner" 2>/dev/null)" == "$2" ]] && { rm -f "$Q/$ticket"; touch "$L"; echo "already held by $2"; exit 0; }
		if [[ "$(first)" == "$ticket" ]]; then
			mkdir "$L" 2>/dev/null && break
			(( $(age) > 1200 )) && { echo "taking over stale lock from $(cat "$L/owner" 2>/dev/null)"; rm -rf "$L"; continue; }
			# a lock left with no owner (its taker was killed between mkdir and writing it) is stale after 10 s
			[[ ! -s "$L/owner" ]] && (( $(age) > 10 )) && { rm -rf "$L"; continue; }
		fi
		sleep 3
	done
	rm -f "$Q/$ticket"
	echo "$2" > "$L/owner"; echo "Studio held by $2" ;;
release)
	[[ "$(cat "$L/owner" 2>/dev/null)" == "$2" ]] && rm -rf "$L" && echo "released" || echo "not held by $2" ;;
who)
	[[ -d $L ]] && echo "$(cat "$L/owner" 2>/dev/null) for $(age) s" || echo "free"
	first >/dev/null
	ls "$Q" 2>/dev/null | sort | sed 's/^[0-9]*-/  waiting: /' ;;
*) echo "usage: $0 acquire|release <Owner> | who"; exit 2 ;;
esac
