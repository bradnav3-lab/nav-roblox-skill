#!/bin/zsh
# Run a command while holding a named lock, waiting its turn: for steps that rewrite one shared file when several
# sessions work at once (from Roll Up Animals' tools; first written for Elementborn's effects overhaul), e.g.
#   tools/with_lock.sh sounds python3 art/sound/game/upload.py        (art/sound/game/ids.json, GameSounds.luau)
#   tools/with_lock.sh animals python3 tools/gen_animals.py --collect (config/animals.json, AnimalAssets.luau)
#   tools/with_lock.sh uiart python3 tools/ui_art_pack.py upload      (config/ui_art.json, UIImages.luau)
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
