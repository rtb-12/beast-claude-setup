#!/usr/bin/env bash
# Point each project's memory dir in this profile at ~/.claude-memory, so every
# Claude account on the machine shares one memory. Idempotent; runs at session start.
set -euo pipefail
shopt -s nullglob

profile="${CLAUDE_CONFIG_DIR:-$HOME/.claude}"
account="${profile##*/}"
account="${account#.}"
shared="$HOME/.claude-memory"

for dir in "$profile"/projects/*/memory; do
  [ -L "$dir" ] && continue
  slug="$(basename "$(dirname "$dir")")"
  dest="$shared/$slug"
  mkdir -p "$dest"
  for file in "$dir"/*; do
    name="$(basename "$file")"
    if [ "$name" = MEMORY.md ]; then
      touch "$dest/MEMORY.md"
      [ -s "$dest/MEMORY.md" ] && [ -n "$(tail -c1 "$dest/MEMORY.md")" ] && echo >> "$dest/MEMORY.md"
      new="$(grep -vxF -f "$dest/MEMORY.md" "$file" || true)"
      [ -n "$new" ] && printf '%s\n' "$new" >> "$dest/MEMORY.md"
      rm "$file"
    elif [ ! -e "$dest/$name" ]; then
      mv "$file" "$dest/$name"
    elif cmp -s "$file" "$dest/$name"; then
      rm "$file"
    else
      kept="${name%.md}.$account.md"
      mv "$file" "$dest/$kept"
      echo "memory: $slug/$name differs between accounts; the $account copy is kept as $kept"
    fi
  done
  # a file written mid-merge makes rmdir fail; the next session start picks it up
  if rmdir "$dir" 2>/dev/null; then
    ln -s "$dest" "$dir"
  fi
done
