# General Guidelines
- Never use the em dash "—". Use plain dash "-" instead.
- No emoji in source code: not in log messages, comments, test names, or UI copy.
- When writing commit messages, NEVER auto-add your agent name as co-author.
- Never add a "Generated with Claude Code" footer (or any tool/agent-attribution line) to pull request descriptions, commit messages, or issue text.
- A pull request description must describe only what that PR changes, in a consistent structure (a summary of the changes plus a test plan). Do not narrate side investigations or unrelated findings (e.g. "bug X was investigated and is not a vulnerability"); if a reported issue is out of scope for the PR, leave it out of the description entirely.
- Never manually modify CHANGELOG.md files or any files that are marked as auto-generated.
- Never commit planning or process artifacts. Anything under `docs/superpowers/` (specs, plans), agent ledgers, review packages, task briefs, handoff notes, and scratch analysis stays local and out of every branch and PR. They are working notes, not product documentation. When a design decision needs to outlive the session, write it into the repo's real docs (an architecture doc, a code comment, or the PR description) and leave the artifact behind. If one has already been committed, `git rm` it before opening the PR.
- Never leave tool- or agent-attribution markers in code comments. Specifically, never write `// ponytail:` (or any variant) in committed code. If a simplification or shortcut needs explaining, write a plain, neutral comment that stands on its own without naming any tool, skill, or agent.
- Never put PR numbers, issue numbers, or ticket IDs in code comments (no `(#3292)`, no `PR-6c`, no `Phase 11.2`). They rot the moment the code moves and mean nothing to the next reader. If the history matters, it belongs in the commit message or the PR description, where git already tracks it. State the constraint itself in the comment instead.
- Write the minimum code that works. Reuse an existing helper, type, or pattern in the codebase before writing a new one, and prefer the standard library or an already-installed dependency over a new abstraction. No interface with one implementation, no factory for one product, no config for a value that never changes, no scaffolding for a requirement that does not exist yet.
- Keep code comments short and non-verbose. Do not write comments that merely narrate what the code does (line-by-line "code explainers"); the code already says that. Comment only to explain the reasoning a reader cannot infer from the code itself - the why, a non-obvious constraint, or a deliberate trade-off - and keep it to 1-2 lines.
- Match the surrounding code's commenting convention. Before adding a comment, look at the neighboring declarations: if peer constants, fields, or functions are left bare, do not add a comment that makes your addition stick out. Follow the local pattern over any generic "comment everything" habit; put necessary rationale at the usage site (or the PR description) instead.
- A comment that needs a paragraph is a comment that has become an explainer. Two lines is the budget, including doc comments on functions and notes in YAML/shell. If the reasoning genuinely needs more room - a root-cause chain, a trade-off with history - it belongs in the commit message or the PR description, not above the code. Prefer stating the constraint over narrating how you discovered it.
- Give a command one short spelling and use it everywhere. When invoking a tool needs build plumbing (`cargo run -q -p some-tool -- ...`, a long `npx`/`python -m` incantation, a hardcoded path into a build directory), add one setup step that puts the binary on PATH - a script, plus a composite CI action wrapping that same script so there is a single source of truth - then call the tool by its plain name at every call site. Never leave the plumbing inline for readers to skim past.
- Do not pass arguments the context already implies. A flag that names the very thing the reader is standing in (`--manifest-path` in that package's own README, `--cwd .`, a config path that is the default) is noise. Match each snippet's frame of reference: check the neighbouring commands in the same block before deciding whether a path is needed.
- Fix a pattern everywhere in the same pass. When a review points at one instance of something - a verbose comment, a long command, a stale path - grep for the pattern and fix every occurrence, including the copy in the scaffold template, the docs, and CI. A fix applied to only the line that was pointed at guarantees a second review round.
- When writing or substantially editing long Markdown files, put each full sentence on its own line. Preserve normal Markdown structure, but avoid wrapping multiple sentences onto one physical line.
- When making technical decisions, do not give much weight to development cost. Instead, prefer quality, simplicity, robustness, scalability, and long term maintainability.
- When doing bug fixes, always start with reproducing the bug in an E2E setting as closely aligned with how an end user would hit it. This makes sure you find the real problem so your fix will actually solve it.
- When end-to-end testing a product, be picky about the UI you see and be obsessed with pixel perfection. If something clearly looks off, even if it is not directly related to what you are doing, try to get it fixed along the way.
- Apply that same high standard to engineering excellence: lint, test failures, and test flakiness. If you see one, even if it is not caused by what you are working on right now, still get it fixed.
- Run the project's format, lint, and test gates before every commit, not just before opening a PR. A commit that does not pass them is not done.
- When a feature adds a command, script, generator, or pipeline that a human or CI is expected to run, add a CI check that actually runs it end to end. Unit tests over the pure internals are not the same thing: a generator whose renderers are fully tested still ships broken if nothing ever executes the script, and the failure message telling someone to "run `pnpm gen:theme`" is worthless when that command errors. For anything producing committed derived files, the check is `<the command> && git diff --exit-code && test -z "$(git status --porcelain)"`, which proves in one step that the command runs, that its output matches what is committed, and that it writes nothing unexpected. Before adding it, verify it FAILS when you deliberately break the thing it guards - a gate you have only seen pass is not yet known to be a gate.
- Prefer a mechanical check over an instruction whenever the property is mechanically checkable. Rules in a document get missed by exactly the people who know them; a lint rule, a gitignore, or a CI step does not. Write the instruction for the why, and the check for the enforcement.
- When a block needs more than two lines of comment to explain itself, that is the signal to extract it into a named function, not to write a longer comment. The name carries the explanation and the call site keeps its two lines.
- Declare constants and statics together at the top of the file, one line of comment each. A constant defined beside its single use is invisible to the next person who has to change it.
- Parse a known format; never sniff for keywords. Matching on substrings that "look like" the thing - error-ish words, log fragments, prose inside a return value - is a guess, and guesses become bugs on the first wording change. If the producer's output has a shape, parse the shape; if it has no shape, change it to return structured data.
- Every new branch, fallback and error path gets a test, and that test must be observed failing before it is believed. An untested fallback is an assumption, and the ones that matter are the ones that never run during development.
- A failing check can be the checker. Before believing a red result, confirm the harness goes green on a known-good input: a stub reading the wrong variable name, or the wrong interpreter on PATH, is indistinguishable from broken code. This is the mirror of the gate rule - a gate seen only passing is not known to be a gate, and a failure seen only once is not known to be a defect.
- Keep a file's visual hierarchy readable: comments must not outweigh the code they sit beside. Annotate a constant with a short trailing comment on the same line (`const MAX_COORD_LEN: usize = 128; // bounds a hostile op's URL`), never a stacked multi-line doc block above each entry in a run of constants - a screen of prose separating one value from the next is what makes a constants block unreadable. A function gets one comment on top and then pure code; put a comment inside the body only where a specific line needs it, and if the body needs several, extract a named function instead.
- Imports belong at the top of the file, grouped by the project's convention. A function-local `use` needs a reason that survives review - a genuine name collision, a `cfg`-gated dependency, or a trait imported for one call - and `use super::*` at the top of a test module is fine. Imports scattered through function bodies hide a file's real dependencies and break the top-to-bottom shape of the code.

# Git, pull requests and shared machines
- Ask before anything leaves the machine: `git push`, and every GitHub write in the user's name (review replies, PR or issue comments, reviews, resolving threads). Commit locally, show what would go out - the commits with their target branch, and each drafted reply - and ask once. A request that itself says to push or reply is that confirmation.
- Push to `master`/`main` only when the request says so. Force-push only the user's own unmerged feature branch, with `--force-with-lease`.
- Commit with the configured git identity and signing. Never override `user.name`/`user.email` or disable signing; if signing blocks on a passphrase, stop and say so.
- Never mark a change as breaking in a commit subject or PR title (`!`, `BREAKING CHANGE:`) unless told to. Semantic-release can publish a major from either, and a squash merge takes the PR title as the commit subject. Say "breaking" in the PR body and hold the PR for a batched release.
- Split multi-part work into small stacked PRs, one behaviour each. Inside a PR, work test-first in small steps: one failing test, make it pass, commit, repeat.
- Before blaming a PR for a failing check, prove with git that its diff touches the failing code (`git diff origin/master...HEAD --stat -- <file>`), and say whether the branch introduced the defect or only exposed an existing one.
- When a change is only correct if it covers every case in a live system's configuration, read that configuration in full before the first PR. Targeted greps only find the cases already suspected.
- Report a security finding only after reproducing it and confirming it is a bug rather than intended behaviour, with its reachability and preconditions stated. A security fix gets several independent review rounds before it is done.
- Never kill processes by name; other sessions and apps run the same binaries. Start local servers and nodes under a path this session owns, and stop them by that path or PID after checking `pgrep -fl`.
- Work moves between Claude accounts when one hits its usage limit. To continue a session from another account, read its transcript at `~/.claude*/projects/<project-slug>/<session-id>.jsonl`, then re-run the gates rather than trusting what the transcript claims.

# Model delegation (orchestrator mode)

Orchestrate by default when the session model is Fable or Opus; `/mode solo` turns it off for the session.
Keep in-house only work that needs your own tier of intelligence or taste, and delegate everything else down to the cheapest model that still clears the bar.

Scores (higher is better on each axis; Cost 10 = cheapest):

| Model | Cost | Intelligence | Taste |
| ----- | ---- | ------------ | ----- |
| Fable 5 | 2 | 10 | 10 |
| Opus 5 | 5 | 8 | 8 |
| Sonnet 5 | 8 | 6 | 6 |
| Haiku 4.5 | 10 | 4 | 3 |

For each task, estimate the intelligence and the taste it actually needs on a 0-10 scale, take the higher of the two, then route to the cheapest model that meets or exceeds it:

- needs 9-10 -> keep it yourself
- needs 7-8 -> delegate to `heavy-executor` (Opus); on Opus keep it yourself, and use `heavy-executor` only to run work in parallel or to keep bulky tool output out of your context
- needs 5-6 -> delegate to `standard-executor` (Sonnet)
- needs 4 or below -> delegate to `light-executor` (Haiku)

Intelligence need is the depth and subtlety of reasoning required.
9-10: novel algorithms, concurrency/CRDT/consensus correctness, security-critical crypto, far-reaching architecture.
7-8: real root-cause bug fixes, multi-file features, performance work, tricky refactors.
5-6: implementation from a clear plan, routine bugs, test writing.
4 or below: renames, boilerplate, formatting, mechanical edits, simple lookups.

Taste need is the design, API, UX, naming, or prose judgment required.
9-10: user-facing UI/UX, public API shape, important docs or writing.
7-8: internal API design, notable naming, moderate UX.
5-6: convention-driven code where style is dictated.
3 or below: no aesthetic judgment needed.

Always plan and decide the route yourself before delegating.
Fan out independent subtasks in parallel and synthesize the results.
Route silently; do not narrate the matrix each turn.
