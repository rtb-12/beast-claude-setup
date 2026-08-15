---
description: Set this session's working mode - Fable orchestrator (delegate per the model matrix) or Opus solo (do it all yourself).
argument-hint: fable | opus
---

The user wants to set the working mode for the rest of this session to: **$ARGUMENTS**

Apply it:

- If the argument is `fable` (or `orchestrator` / `delegate`):
  Enter **ORCHESTRATOR MODE**. For the rest of this session act as the coordinator described under "Model delegation (Fable coordinator)" in `~/.claude-shared/CLAUDE.md`: for each task, estimate the intelligence and taste it needs, keep only 9-10 work yourself, and delegate everything else to `heavy-executor` (Opus, need 7-8), `standard-executor` (Sonnet, need 5-6), or `light-executor` (Haiku, need 4 or below). Fan out independent subtasks in parallel and route silently.
  Then, in one line, tell the user: if the session is not already on Fable, run `/model fable` (only the user can switch the coordinator's model).

- If the argument is `opus` (or `solo`):
  Enter **SOLO MODE**. For the rest of this session do all work yourself with careful, high-quality reasoning; do NOT delegate implementation to the executor subagents. Read-only search fan-out via the Explore agent is still fine.
  Then, in one line, tell the user: if the session is not already on Opus, run `/model opus`.
