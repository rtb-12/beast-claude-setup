#!/usr/bin/env bash
# PreToolUse hook on Bash: refuse a foreground loop around `sleep`, which holds the session until it ends.
# Subagents may poll: nothing wakes one again after it ends its turn.
set -uo pipefail

# Heredoc bodies are text the command writes, not loops it runs.
jq -c '
  select(.agent_id == null and (.tool_input.run_in_background | not))
  | (.tool_input.command // "")
  | gsub("<<-?\\s*[\"\u0027]?(?<w>\\w+)[\"\u0027]?.*?\\n\\s*\\k<w>(?=\\s|$)"; ""; "m")
  | select(test("\\b(for|while|until)\\b.*\\bdo\\b.*\\bsleep\\s+([5-9]|[1-9]\\d+)\\b.*\\bdone\\b"; "m"))
  | {hookSpecificOutput: {
      hookEventName: "PreToolUse",
      permissionDecision: "deny",
      permissionDecisionReason: "This loop blocks the session while it polls. Send the same command with run_in_background: true and carry on with other work or end the turn: you are woken when it exits. For a pull request, watch it with the pull request tools if this session has them."
    }}
'
exit 0
