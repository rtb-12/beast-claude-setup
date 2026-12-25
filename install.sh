#!/usr/bin/env bash
# Symlink this repo into ~/.claude. Run once after cloning.
set -euo pipefail

repo="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
mkdir -p "$HOME/.claude"

for item in CLAUDE.md settings.json statusline-command.sh link-memory.sh no-blocking-polls.sh agents commands skills; do
  target="$HOME/.claude/$item"
  # back up a real file/dir so an existing config is never silently destroyed
  if [ -e "$target" ] && [ ! -L "$target" ]; then
    mv "$target" "$target.bak.$$"
    echo "backed up existing $item -> $item.bak.$$"
  fi
  ln -sfn "$repo/$item" "$target"
done

command -v jq >/dev/null || echo "WARN: statusline needs jq  (brew install jq)"
command -v bc >/dev/null || echo "WARN: statusline needs bc"

echo
for item in CLAUDE.md settings.json statusline-command.sh link-memory.sh no-blocking-polls.sh agents commands skills; do
  printf '  %-22s -> %s\n' "$item" "$(readlink "$HOME/.claude/$item")"
done
echo
echo "Done. Start claude - plugins install from settings.json on first launch."
