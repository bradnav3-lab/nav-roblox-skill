#!/usr/bin/env bash
# new_game.sh: make a new Roblox game project from this folder.
#
#   ./new_game.sh "<folder>" "<Game Name>" <PREFIX>
#   ./new_game.sh ~/"Bounce Up Bugs" "Bounce Up Bugs" BUB
#
# It copies starter/ (the Rojo project and the kit), tools/, art/ and templates/ into <folder>, then:
#   - renames the Rojo project "MyGame" to the game's name (spaces removed),
#   - renames the instance prefix "GAME_" to "<PREFIX>_" in src/, tools/, art/ and config/ (all but the two
#     environment variables GAME_UNIVERSE_ID and GAME_ECONOMY_JSON, which keep their names),
#   - turns the templates into BIBLE.md, CLAUDE.md, PROGRESS.md and BUILD_STEPS.md with the name filled in.
# It refuses to write into a folder that already has files in it. Nothing is uploaded and no id is set:
# config/roblox.json starts with every id at 0, so every upload refuses until the experience exists
# (manual/01-setup-and-keys.md).
set -euo pipefail

if [ "$#" -ne 3 ]; then
  echo "usage: $0 \"<folder>\" \"<Game Name>\" <PREFIX>" >&2
  exit 2
fi

DEST="$1"
NAME="$2"
PREFIX="$3"
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

if ! [[ "$PREFIX" =~ ^[A-Z][A-Z0-9]{1,5}$ ]]; then
  echo "PREFIX must be 2 to 6 capital letters or digits, starting with a letter (e.g. BUB)." >&2
  exit 2
fi
if [ -e "$DEST" ] && [ -n "$(ls -A "$DEST" 2>/dev/null)" ]; then
  echo "$DEST already has files in it. Pick an empty or new folder." >&2
  exit 1
fi
for need in starter tools art templates; do
  if [ ! -d "$HERE/$need" ]; then
    echo "Missing $HERE/$need: this script must sit in game-building/." >&2
    exit 1
  fi
done

PROJECT="$(printf '%s' "$NAME" | tr -cd '[:alnum:]')"
[ -n "$PROJECT" ] || { echo "The game name needs at least one letter or digit." >&2; exit 2; }

mkdir -p "$DEST/tools" "$DEST/art"
# The shared tools and art scripts first ...
cp -R "$HERE/tools/." "$DEST/tools/"
cp -R "$HERE/art/." "$DEST/art/"
# ... then the starter, the project itself (default.project.json, src/, config/, docs/, and its own small
# tools/lint.sh, gen_config.py and sim_economy.py, which replace the full examples of the same name).
cp -R "$HERE/starter/." "$DEST/"
# Drop the folder's own indexes from the copy; the manual stays in the skill folder.
rm -f "$DEST/tools/README.md" "$DEST/art/README.md"
find "$DEST" -name "__pycache__" -type d -prune -exec rm -rf {} + 2>/dev/null || true

# Templates become the project's own files.
for t in BIBLE CLAUDE PROGRESS BUILD_STEPS; do
  if [ -f "$HERE/templates/$t.template.md" ]; then
    cp "$HERE/templates/$t.template.md" "$DEST/$t.md"
  fi
done
mkdir -p "$DEST/docs/shots"

# Renames. Text files only; sed -i '' is the macOS form.
grep -rIl --exclude-dir=.git "MyGame" "$DEST" 2>/dev/null | while IFS= read -r f; do
  sed -i '' -e "s/MyGame/$PROJECT/g" "$f"
done || true   # grep finding nothing is fine
grep -rIl --exclude-dir=.git "GAME_" "$DEST/src" "$DEST/tools" "$DEST/art" "$DEST/config" "$DEST/default.project.json" 2>/dev/null | while IFS= read -r f; do
  # Every GAME_ name takes the prefix (GAME_WorldKit, GAME_HUD, "GAME_" .. name), except the two environment
  # variables GAME_UNIVERSE_ID and GAME_ECONOMY_JSON, which keep their names so the manual stays true.
  sed -i '' -e 's/GAME_UNIVERSE_ID/@@KEEP_UNIVERSE@@/g' -e 's/GAME_ECONOMY_JSON/@@KEEP_ECONOMY@@/g' \
    -e "s/GAME_/${PREFIX}_/g" \
    -e 's/@@KEEP_UNIVERSE@@/GAME_UNIVERSE_ID/g' -e 's/@@KEEP_ECONOMY@@/GAME_ECONOMY_JSON/g' "$f"
done || true
for f in BIBLE.md CLAUDE.md PROGRESS.md BUILD_STEPS.md; do
  if [ -f "$DEST/$f" ]; then
    sed -i '' -e "s/<Game Name>/$NAME/g" -e "s/<PREFIX>/$PREFIX/g" "$DEST/$f"
  fi
done
chmod +x "$DEST"/tools/*.sh 2>/dev/null || true

# The prefix rename changes line lengths, so let StyLua lay the code out again (rokit's pinned copy first).
if PATH="$HOME/.rokit/bin:/opt/homebrew/bin:$PATH" command -v stylua >/dev/null 2>&1; then
  (cd "$DEST" && PATH="$HOME/.rokit/bin:/opt/homebrew/bin:$PATH" stylua src) || echo "stylua failed: run it in $DEST" >&2
else
  echo "StyLua not found: after installing rokit, run 'stylua src' in $DEST before tools/lint.sh." >&2
fi

cat <<EOF
Made $DEST for "$NAME" (Rojo project $PROJECT, prefix ${PREFIX}_).
Next:
  1. cd "$DEST" && tools/lint.sh                 # must be clean
  2. The user creates the experience in the Creator Dashboard and adds it to their Open Cloud key.
     Put universe_id, place_id and owner_user_id in config/roblox.json, then: python3 tools/opencloud.py check
  3. Fill in BIBLE.md (from the game-ideas brief) and CLAUDE.md, then cut BUILD_STEPS.md.
EOF
