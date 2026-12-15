#!/bin/zsh
# Run a command while holding a named lock, waiting its turn: for steps that rewrite one shared file when several
# agents work at once (2026-11-08, the Arts overhaul), e.g.
#   tools/with_lock.sh anim python3 art/anim/build.py Sand_Z_SandWhip     (out/anims.json)
#   tools/with_lock.sh anim python3 art/anim/upload.py Sand_Z_SandWhip Sand_Z_SandWhip_U
#   tools/with_lock.sh anim python3 tools/gen_anims.py                    (src/shared/AnimIds.luau)
# A kernel lock (flock) on .locks/<name>.flock, held by the wrapper and handed to the command: it is released the
# moment every holder exits, however it exits, so it can't go stale and can't be taken from a live holder.
[[ -n $1 && -n $2 ]] || { echo "usage: $0 <lock name> <command...>"; exit 2; }
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
L="$ROOT/.locks/$1.flock"; shift
mkdir -p "${L:h}"
exec python3 -c '
import fcntl, os, subprocess, sys
fd = os.open(sys.argv[1], os.O_CREAT | os.O_RDWR, 0o644)
fcntl.flock(fd, fcntl.LOCK_EX)
sys.exit(subprocess.call(sys.argv[2:], pass_fds=(fd,)))
' "$L" "$@"
