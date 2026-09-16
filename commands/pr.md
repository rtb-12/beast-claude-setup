---
description: Move a pull request to its next state - restack after a merge, fix conflicts or failing checks, work through open review threads - then report where the stack stands.
argument-hint: [pr-url | number] [focus]
---

Pull request and focus: **$ARGUMENTS**

With no PR given, use the current branch's (`gh pr view`).
A link to one comment or review narrows the work to that thread; trailing words such as "ci red" or "conflicts" say where to start.
"The gates" below means the repo's own format, lint and test commands from its `CLAUDE.md` or `AGENTS.md`.

## 1. Read the state

```bash
gh pr view <pr> --json number,url,state,headRefName,headRefOid,baseRefName,mergeable,mergeStateStatus,reviewDecision
gh pr checks <pr>
gh pr list --base <headRefName> --json number,url,headRefName
```

Open review threads (page with `after:` while `hasNextPage`):

```bash
gh api graphql -F o=<owner> -F r=<repo> -F n=<number> -f query='
query($o:String!,$r:String!,$n:Int!){repository(owner:$o,name:$r){pullRequest(number:$n){
  reviewThreads(first:100){pageInfo{hasNextPage endCursor} nodes{id isResolved path line
    comments(first:20){nodes{databaseId author{login} body}}}}}}}'
```

Work in the checkout that already has the head branch (`git worktree list`); if none has it, add a worktree rather than switching a checkout with local changes.

## 2. Act on every state that applies, in this order

- **Merged**: the stacked children are the open PRs based on `<headRefName>`, or, if GitHub already retargeted them when the branch was deleted, the open PRs whose head still contains `<headRefOid>` (`git merge-base --is-ancestor`). Move each onto the base without the squashed commits: `git rebase --onto origin/<baseRefName> <headRefOid> <child>`, run the gates, `gh pr edit <child> --base <baseRefName>`, then run this command on the child.
- **Conflicts**: rebase onto `origin/<baseRefName>`, resolve, run the gates.
- **Failing checks**: read the log with `gh run view <run-id> --log-failed`. Check whether the same check fails on the base branch and whether this PR's diff touches the failing code. If the branch only exposed an existing defect, say so and propose where that fix belongs instead of folding it in. Otherwise reproduce it locally, fix it, and keep the reproduction as a test.
- **Open review threads**: check each finding against the code. Fix the real ones everywhere the pattern occurs, not only on the flagged line; test a contestable claim instead of arguing it. Draft a short reply per thread saying what changed, or why nothing did.

Commit each fix once its gates pass. Never merge the PR.

## 3. Confirm, then publish

In one message show the commits to push with their branch, each drafted reply under its thread, and the threads to resolve, then ask once.
After a yes:

```bash
git push --force-with-lease            # plain push if nothing was rebased
gh api repos/<owner>/<repo>/pulls/<number>/comments/<databaseId>/replies -f body='<reply>'
gh api graphql -F id=<thread id> -f query='mutation($id:ID!){resolveReviewThread(input:{threadId:$id}){thread{isResolved}}}'
```

## 4. Report

End with one line per PR in the stack, in merge order: its link, its state (merged, ready, waiting on CI, or blocked on what), and what is left.
