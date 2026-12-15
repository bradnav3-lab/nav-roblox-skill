#!/bin/zsh
# The lint routine, run after every change to code (manual 04-project-and-code.md):
#   1. luau-lsp: a strict type check of every script, with Roblox's types and the Rojo sourcemap;
#   2. selene: the linter (std roblox; a global is an error);
#   3. stylua --check: the formatting (run `stylua src` first to format; this only checks).
# Usage: tools/lint.sh [files]    (Roll Up Animals' script, which is Mine A Diamond's, from Steal a Ride)
# Every step must be clean. The pinned versions in rokit.toml are used: rokit's shims come first on PATH, then
# Homebrew's. The type definitions for luau-lsp are downloaded once into .lint/ (keep .lint/ out of git).
set -e
cd "$(dirname "$0")/.."
export PATH="$HOME/.rokit/bin:/opt/homebrew/bin:$PATH"
mkdir -p .lint
LSP_VERSION=1.69.0
if [[ ! -f .lint/globalTypes-$LSP_VERSION.d.luau ]]; then
	curl -fsSL "https://raw.githubusercontent.com/JohnnyMorganz/luau-lsp/$LSP_VERSION/scripts/globalTypes.d.luau" \
		-o .lint/globalTypes-$LSP_VERSION.d.luau
fi
targets=(${@:-src})
rojo sourcemap default.project.json -o .lint/sourcemap.json >/dev/null
echo "== luau-lsp"
luau-lsp analyze --definitions=.lint/globalTypes-$LSP_VERSION.d.luau --sourcemap=.lint/sourcemap.json \
	--no-strict-dm-types $targets
echo "== selene"
selene $targets
echo "== stylua"
if (( ! $# )) && [[ -d tests ]]; then
	targets+=(tests)
fi
stylua --check $targets
echo "== lint clean"
