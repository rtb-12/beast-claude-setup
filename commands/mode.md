---
description: Set this session's working mode - orchestrator (delegate per the model matrix) or solo (do it all yourself).
argument-hint: orchestrator | solo
---

The user wants to set the working mode for the rest of this session to: **$ARGUMENTS**

Apply it:

- `orchestrator` (also `fable`, `delegate`): follow "Model delegation (orchestrator mode)" in `~/.claude-shared/CLAUDE.md` for the rest of this session - score each task, keep the work your tier needs, and delegate the rest to `heavy-executor`, `standard-executor` or `light-executor`. Fan out independent subtasks in parallel and route silently.
  If the session is on neither Fable nor Opus, tell the user in one line to run `/model opus` or `/model fable`.

- `solo` (also `opus`): for the rest of this session do all work yourself with careful, high-quality reasoning; do NOT delegate implementation to the executor subagents. Read-only search fan-out via the Explore agent is still fine.
  If the session is not on Opus or Fable, tell the user in one line to run `/model opus`.

- No argument: say in one line which mode is active (orchestrator is the default on Fable and Opus) and that the options are `orchestrator` and `solo`.
