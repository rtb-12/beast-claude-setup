#!/usr/bin/env bash
# End-to-end check of link-memory.sh against two throwaway profiles.
set -euo pipefail

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
HOME="$(mktemp -d)"
export HOME
trap 'rm -rf "$HOME"' EXIT

fail() { echo "FAIL: $*"; exit 1; }
link() { CLAUDE_CONFIG_DIR="$HOME/$1" bash "$here/link-memory.sh"; }

a="$HOME/.claude-a/projects/p/memory"
b="$HOME/.claude-b/projects/p/memory"
m="$HOME/.claude-memory/p"
mkdir -p "$a" "$b"
printf -- '- [one](one.md)\n' > "$a/MEMORY.md"
printf -- '- [same](same.md)\n- [two](two.md)' > "$b/MEMORY.md"
echo one > "$a/one.md"
echo two > "$b/two.md"
echo same > "$a/same.md"
echo same > "$b/same.md"
echo mine > "$a/clash.md"
echo theirs > "$b/clash.md"

link .claude-a
# a session writing the index through the link may leave no trailing newline
printf -- '- [one](one.md)\n- [same](same.md)' > "$m/MEMORY.md"
out="$(link .claude-b)"
link .claude-b

[ "$(readlink "$a")" = "$m" ] && [ "$(readlink "$b")" = "$m" ] || fail "profiles not linked"
[ "$(cat "$m/MEMORY.md")" = "$(printf -- '- [one](one.md)\n- [same](same.md)\n- [two](two.md)')" ] ||
  fail "index not merged: $(cat "$m/MEMORY.md")"
[ "$(cat "$m/one.md" "$m/two.md" "$m/same.md")" = "$(printf 'one\ntwo\nsame')" ] || fail "files not moved"
[ ! -e "$m/same.claude-b.md" ] || fail "identical file duplicated"
[ "$(cat "$m/clash.md")" = mine ] && [ "$(cat "$m/clash.claude-b.md")" = theirs ] || fail "clash lost a copy"
[[ "$out" == *clash.claude-b.md* ]] || fail "clash not reported"
echo "link-memory: ok"
