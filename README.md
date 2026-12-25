# claude-shared

My Claude Code setup: global instructions, a delegating orchestrator mode, a pull-request command, memory shared across Claude accounts, a responsive statusline, and the plugin set that supplies every skill.

The whole thing is eight symlinked paths.
`~/.claude/` holds only symlinks into this repo, so editing a file here is live immediately - there is no sync step and nothing to drift.

## Install

### Paste this into Claude Code

```
Set up the Claude Code configuration from https://github.com/rtb-12/beast-claude-setup on my machine.

1. Clone it to ~/.claude-shared. If that path already exists, stop and tell me instead of overwriting it.
2. Read its settings.json and README, then show me what will change about my setup - call out `skipDangerousModePermissionPrompt`, `effortLevel`, the session-start hook that moves my per-project memory into ~/.claude-memory, and the fact that my existing ~/.claude/CLAUDE.md will be replaced by theirs. Wait for me to confirm before touching anything.
3. Run ~/.claude-shared/install.sh. It symlinks CLAUDE.md, settings.json, statusline-command.sh, link-memory.sh, no-blocking-polls.sh, agents/, commands/ and skills/ into ~/.claude, backing up anything real it would replace as *.bak.<pid>.
4. Check that `jq` and `bc` are on my PATH; if not, give me the install command for my OS.
5. Print the resulting symlinks and confirm each one resolves to a file that exists.

Then tell me to restart Claude Code, and remind me that on first launch it installs plugins from five marketplaces: anthropics/claude-plugins-official, thedotmack/claude-mem, DietrichGebert/ponytail, Imbad0202/academic-research-skills, and calimero-network/ai-code-reviewer.
```

Step 2 matters.
This replaces your global `CLAUDE.md` and enables two settings that cost money or reduce safety prompts - see the `settings.json` section below before you accept them.

### Or do it by hand

```bash
git clone https://github.com/rtb-12/beast-claude-setup.git ~/.claude-shared
~/.claude-shared/install.sh
```

`install.sh` backs up any real file it would overwrite (`*.bak.<pid>`) and then symlinks.
Start `claude` afterwards; the plugins in `settings.json` are fetched on launch.
If any are missing, add them by hand: `/plugin marketplace add <owner/repo>` then `/plugin install <name>`.

Requires `jq` and `bc` for the statusline (`brew install jq`).

## What's in here

### `settings.json`

Model, effort level, TUI mode, the statusline and session-start hooks, and the declarative plugin list.
Plugins are *named*, not vendored - `~/.claude/plugins/cache/` is a rebuildable artifact, like `node_modules`, so it stays out of git.

Two settings are personal risk choices, not recommendations - read them before you adopt this file:

- `skipDangerousModePermissionPrompt: true` suppresses the confirmation for bypass-permissions mode.
- `effortLevel: xhigh` costs meaningfully more per turn than the default.

### `CLAUDE.md`

Global instructions applied to every project.
Three parts: general engineering rules (comment budgets, no agent attribution in commits, mechanical checks over written instructions), git and pull-request rules (confirm before pushing or replying in the user's name, small stacked PRs, no breaking-change markers), and the model-delegation matrix that powers orchestrator mode.

### `agents/` + `commands/mode.md` - orchestrator mode

Three subagents pinned to different models by frontmatter:

| Agent | Model | For work needing |
|---|---|---|
| `heavy-executor` | Opus | root-cause fixes, multi-file features, tricky refactors |
| `standard-executor` | Sonnet | implementation from a clear plan, tests, docs |
| `light-executor` | Haiku | renames, boilerplate, formatting, lookups |

On Fable or Opus the session is a coordinator by default: it scores each task on intelligence and taste, keeps the work its own tier needs (9-10 on Fable, 7-10 on Opus), and routes the rest down to the cheapest model that clears the bar.
`/mode solo` turns that off and does everything in-session; `/mode orchestrator` turns it back on.

There is no framework here - it is three markdown files and a routing table.

### `commands/pr.md` - pull-request upkeep

`/pr <url>` reads a PR's state with `gh` and takes the next step: restacks the children after a merge, rebases away conflicts, reproduces and fixes failing checks, and works through open review threads.
It commits locally, then asks once before pushing, posting the drafted replies, and resolving threads.
It ends with every PR in the stack, in merge order, and what each is waiting on.

### `link-memory.sh` - one memory across accounts

Claude Code keeps per-project memory inside each config dir, so a second account (`CLAUDE_CONFIG_DIR=~/.claude-work`) starts with none of it.
A session-start hook runs this script, which merges each project's memory dir into `~/.claude-memory/<project>` and replaces it with a symlink.
Index lines are merged, identical files deduplicated, and a same-named file that differs is kept under an `.<account>.md` suffix and reported.
`test-link-memory.sh` checks all of that, and CI runs it with `shellcheck`.

### `no-blocking-polls.sh` - waits go to the background

A hook on every Bash call refuses a foreground loop around a `sleep` of 5 seconds or more, and tells the agent to send it again with `run_in_background: true`.
The session then works on, or ends its turn, and is woken when the loop exits.
Subagents are let through, as nothing wakes one after its turn ends.
`test-no-blocking-polls.sh` checks what it refuses, and CI runs it.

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
- `ai-review` (`calimero-network/ai-code-reviewer`) - multi-agent review of uncommitted work, using the same pipeline as the Calimero PR bot.

## Not in this repo, and never should be

`claude-mem` keeps its database in `~/.claude-mem/` and Claude Code keeps transcripts and session state under `~/.claude/` and per-project memory under `~/.claude-memory/`.
Those are personal work history, not configuration.
Installing this repo gives you the memory *system* with an empty database, which is what you want.
