---
name: willoma-issue-workflow
description: Commit, push, PR, and issue workflow with helper scripts — preparing issue branches, commit style, pushes and PR draft/ready state, committing/pushing/opening PRs, status triggers, forge issue commands, blocking dependencies, and GitHub-only sub-issues. Use for commits, pushes, pull requests, issues, or starting an issue.
---

# Issue workflow

## Status triggers

- `merged`, "The PR is merged", or "I merged it" in this repository triggers `scripts/pr-merged`, whenever; branch cleanup loses nothing. If the script errors, forward its message to me.
- Hearsay or uncertainty ("maybe it is merged", "a colleague said…") is not a trigger; ask for precision. Branch merges are not PR merges.

## Starting an issue

- `start issue N` / `address issue N`: read the issue and relevant code, present a plan. No branch before approval. On approval, run `scripts/prepare-issue-branch <branch>`, implement, and `scripts/commit-push-open-pr`; branch names follow repo conventions.
- `directly`, `no plan`, or `do it right away`: skip the presented plan; start the branch, implement, and run `scripts/commit-push-open-pr`. These modifiers do not override branch, commit, push, or PR constraints and do not flip toggles.
- File/content instructions (`in the .md files`, `in the issue body`) specify what to edit, not whether to use an issue branch or PR; use the normal workflow unless branch/PR modifiers are explicit.
- Challenging an idea or discussing first: argue merits, steelman alternatives, recommend, request approval; implement only after approval.
- Accepting a plan turns both toggles on.
- After approved issue work was paused by `no commit`, a later bare `commit` resumes the approved submission sequence: commit, then push and open the PR if push is on. If push is off, commit only and ask before the remaining steps; it does not override `no push`. The user never needs to type `commit-push-open-pr` as a first-class instruction.
- On approval the cadence is autonomous: implement, then `scripts/commit-push-open-pr` — no further asks.

## Helpers

Helpers package a predefined sequence under one named operation, so I can approve that operation instead of each step.

Usage rules:

- Run helpers as `scripts/<name>` from this skill's base directory (the directory containing this `SKILL.md`).
- Most `cd` to the repo root; `forge` runs in the invocation directory so relative paths work.
- Raw `git` and direct `gh`/`fgj` calls are allowed; use a helper when one exists.
- Do not read helper scripts to understand routine behavior; use these contracts. If a contract is insufficient, report the gap instead of inspecting the script unless debugging a concrete failure.
- On a forge authentication failure or an explicit "auth" request, run `scripts/auth` and forward its message; never ask for tokens in chat.
- Put a script first in a command (`scripts/commit-push-open-pr …`), never after another command (`some-command && scripts/commit-push-open-pr …`): prefix-based permission matching would hide the approval prompt. The permission layer may still prompt once per script.
- Write message/body files outside the repo (e.g. temp dir). Message/body paths are relative to the invocation directory (or absolute); `commit` paths are repo-relative. `commit` works on any branch.

Helper contracts:

- `auth` — check forge authentication.
- `clean-branches` — delete local/remote branches only when their tips match merged PR heads.
- `commit <message-file|-> [path...]` — stage and commit only.
- `commit-push-open-pr <issue> <pr-title> <commit-msg-file> <pr-body-file> [path...]` — commit if needed, push, and open the PR.
- `forge <command> [args...]` — run the selected forge CLI.
- `merge-main` — merge the default branch into the current branch.
- `pr-draft [number]` — convert an open PR to draft.
- `pr-merged` — verify the current branch PR is merged, switch to the default branch, pull, and run `clean-branches`.
- `pr-open [--draft] <issue|none> <title> <body-file>` — open a PR.
- `pr-ready [number]` — mark an open PR ready.
- `prepare-issue-branch <branch>` — update the default branch, run `clean-branches`, and create the issue branch.
- `push [--keep-draft]` — push; without `--keep-draft`, marks a draft PR ready.
- `update-issue-body <number> <body-file>` — replace an issue body.
- `update-pr-body <number> <body-file>` — replace a PR body.

## Commits, pushes, PRs

- On an issue branch heading to `scripts/commit-push-open-pr`, leave the tree dirty; the helper commits.
- Imperative commit subjects; bodies explain why; follow your agent's footer convention for commits and PR bodies.
- `scripts/merge-main` merges the default branch into the current branch, only on explicit instruction; the commit toggle does not trigger merges.
- Immediately run `scripts/pr-draft` when applying `no commit` or `no push` with an open PR; drafting follows the toggles, not transient uncommitted changes. `push` is allowed with `commit` off (existing commits only); pass `--keep-draft` when `commit` or `push` is off or the tree is dirty. Only a push with both toggles on and a clean tree marks a draft PR ready (`scripts/push` does so unless `--keep-draft`) — ready for review, not merging. Unpushed local changes or an off toggle make a new PR a draft: `scripts/pr-open --draft …`. "keep draft" is a one-time `push` option (`--keep-draft`; no PR → no-op), not a toggle; explicit `--keep-draft` and `scripts/pr-draft` keep a PR draft regardless of pushed state.
- If implementation diverges from issue/PR wording, update both the issue and PR bodies (`scripts/update-issue-body`, `scripts/update-pr-body`).
- PR bodies link the resolved issue with `Closes #<n>` — the keyword auto-closes on merge, a title mention does not. No issue → `Closes: none`.
- One PR per issue in the issue-branch workflow; I squash-merge it in the forge UI. Explicit direct-to-main work bypasses the PR: use `Closes #<n>` in the commit body when it fully resolves an issue, `Refs #<n>` for partial or related work, and ask when unsure.

## Issues

- Use `scripts/forge` for issue operations (`gh` on GitHub, `fgj` on Forgejo); direct `gh`/`fgj` calls are allowed when no helper exists.
- PRs are not a request channel: requests go in issues, not PRs. Issues and PRs share one number space — a bare `#42` may be either: check `scripts/forge pr view 42` first, fall back to `scripts/forge issue view 42`.
- "publish to the issue tracker" → create an issue; "fetch the relevant ticket" → read the issue.
- Forge issue commands, blocking dependencies, and GitHub-only sub-issues: read `references/forge-commands.md`.
