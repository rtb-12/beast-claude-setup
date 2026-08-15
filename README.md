# claude-shared

My Claude Code setup: global instructions, a delegating orchestrator mode, a responsive statusline, and the plugin set that supplies every skill.

The whole thing is six tracked paths.
`~/.claude/` holds only symlinks into this repo, so editing a file here is live immediately - there is no sync step and nothing to drift.

## Install

```bash
git clone <this-repo> ~/.claude-shared
~/.claude-shared/install.sh
```

`install.sh` backs up any real file it would overwrite (`*.bak.<pid>`) and then symlinks.
Start `claude` afterwards; the plugins in `settings.json` are fetched on launch.
If any are missing, add them by hand: `/plugin marketplace add <owner/repo>` then `/plugin install <name>`.

Requires `jq` and `bc` for the statusline (`brew install jq`).

## What's in here

### `settings.json`

Model, effort level, TUI mode, statusline hook, and the declarative plugin list.
Plugins are *named*, not vendored - `~/.claude/plugins/cache/` is a rebuildable artifact, like `node_modules`, so it stays out of git.

Two settings are personal risk choices, not recommendations - read them before you adopt this file:

- `skipDangerousModePermissionPrompt: true` suppresses the confirmation for bypass-permissions mode.
- `effortLevel: xhigh` costs meaningfully more per turn than the default.

### `CLAUDE.md`

Global instructions applied to every project.
Two halves: general engineering rules (comment budgets, no agent attribution in commits, mechanical checks over written instructions), and the model-delegation matrix that powers orchestrator mode.

### `agents/` + `commands/mode.md` - orchestrator mode

Three subagents pinned to different models by frontmatter:

| Agent | Model | For work needing |
|---|---|---|
| `heavy-executor` | Opus | root-cause fixes, multi-file features, tricky refactors |
| `standard-executor` | Sonnet | implementation from a clear plan, tests, docs |
| `light-executor` | Haiku | renames, boilerplate, formatting, lookups |

`/mode fable` turns the session into a coordinator that scores each task on intelligence and taste, keeps only the 9-10 work, and routes the rest down to the cheapest model that clears the bar.
`/mode opus` turns it off and does everything in-session.

There is no framework here - it is three markdown files and a routing table.

### `statusline-command.sh`

Renders `📁 dir 🌿 branch · 🤖 Model 🧠 [████░░░░] 62% · 1M · 💰 $0.42`.
Picks one of four layouts from the terminal width reported in Claude Code's JSON input, and falls back to summing token usage out of the transcript when the harness doesn't report a session cost.

### `skills/`

Empty on purpose.
Every skill available in my sessions comes from a plugin, so the plugin list *is* the skill list.

## Plugins

From `anthropics/claude-plugins-official`:
`superpowers` (brainstorming, TDD, systematic-debugging, plan execution), `code-review`, `code-simplifier`, `commit-commands`, `claude-md-management`, `frontend-design`, `explanatory-output-style`, `rust-analyzer-lsp`, `clangd-lsp`.

Third-party:

- `claude-mem` (`thedotmack/claude-mem`) - cross-session memory. Captures observations from transcripts and injects relevant past work at session start.
- `ponytail` (`DietrichGebert/ponytail`) - an anti-over-engineering persona that forces the smallest solution that actually works.
- `academic-research-skills` (`Imbad0202/academic-research-skills`) - multi-agent research and paper pipelines.

## Not in this repo, and never should be

`claude-mem` keeps its database in `~/.claude-mem/` and Claude Code keeps transcripts, session state, and per-project memory under `~/.claude/`.
Those are personal work history, not configuration.
Installing this repo gives you the memory *system* with an empty database, which is what you want.
