#!/usr/bin/env bash
# Check of no-blocking-polls.sh: which Bash calls it refuses.
# shellcheck disable=SC2016  # the commands under test are not expanded
set -euo pipefail

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# decision <command> [extra JSON fields]: "deny", or empty when the call goes through
decision() {
  jq -n --arg c "$1" --argjson more "${2:-{\}}" '{tool_name: "Bash", tool_input: {command: $c}} * $more' |
    "$here/no-blocking-polls.sh" | jq -r '.hookSpecificOutput.permissionDecision'
}
expect() {
  local got
  got="$(decision "$2" "${3:-{\}}")"
  [ "$got" = "$1" ] || { echo "FAIL: got '$got', want '$1' for: $2"; exit 1; }
}

poll='until [ -f done ]; do sleep 10; done; cat log'
expect deny "$poll"
expect deny 'for i in $(seq 60); do gh pr checks 1 && break; sleep 30; done'
expect deny $'while ! grep -q ok log\ndo\n  sleep 5\ndone'
expect '' "$poll" '{"tool_input": {"run_in_background": true}}'
expect '' "$poll" '{"agent_id": "a1"}'
expect '' 'for i in 1 2 3; do curl -s localhost && break; sleep 1; done'
expect '' 'sleep 20; cat log'
expect '' 'for f in *.sh; do echo "$f"; done'
expect '' $'cat > wait.sh <<\'EOF\'\nwhile true; do sleep 60; done\nEOF\nchmod +x wait.sh'
echo "no-blocking-polls: ok"
