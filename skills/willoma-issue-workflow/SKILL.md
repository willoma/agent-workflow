---
name: willoma-issue-workflow
description: Commit, push, PR, and issue workflow with helper scripts — starting an issue, commit style, pushes and PR draft/ready state, submitting and opening PRs, status triggers, forge issue commands, blocking dependencies, and GitHub-only sub-issues. Use for commits, pushes, pull requests, issues, or starting an issue.
---

# Issue workflow

Run helpers as `scripts/<name>` from this skill's base directory (the directory containing this `SKILL.md`).

## Status triggers

- "The PR is merged" / "I merged it" in this repository triggers `scripts/pr-merged`, whenever; branch cleanup loses nothing. If the script errors, forward its message to me.
- Hearsay or uncertainty ("maybe it is merged", "a colleague said…") is not a trigger; ask for precision. Branch merges are not PR merges.

## Starting an issue

- `start issue N` / `address issue N`: read the issue and relevant code, present a plan. No branch before approval. On approval, run `scripts/start-issue <branch>`, implement, and `scripts/submit`; branch names follow repo conventions.
- `directly`, `no plan`, or `do it right away`: skip the presented plan; start the branch, implement, and submit. Constraints and toggles unchanged.
- Challenging an idea or discussing first: argue merits, steelman alternatives, recommend, request approval; implement only after approval.
- Accepting a plan turns both toggles on.
- On approval the cadence is autonomous: implement, then `scripts/submit` — no further asks.

## Helpers

Helpers package a predefined sequence under one named operation, so I can approve that operation instead of each step.

- Most `cd` to the repo root; `forge` runs in the invocation directory so relative paths work.
- Raw `git` and direct `gh`/`fgj` calls are allowed; use a helper when one exists.
- Helpers: `auth`, `clean-branches`, `commit`, `forge`, `merge-main`, `pr-draft`, `pr-merged`, `pr-open`, `pr-ready`, `push`, `start-issue`, `submit`, `update-issue-body`, `update-pr-body`.
- On a forge authentication failure or an explicit "auth" request, run `scripts/auth` and forward its message; never ask for tokens in chat.
- Put a script first in a command (`scripts/submit …`), never after another command (`some-command && scripts/submit …`): prefix-based permission matching would hide the approval prompt. The permission layer may still prompt once per script.
- Write message/body files outside the repo (e.g. temp dir). Message/body paths are relative to the invocation directory (or absolute); `commit` paths are repo-relative. `commit` works on any branch.

## Commits, pushes, PRs

- On an issue branch heading to `scripts/submit`, leave the tree dirty; `submit` commits.
- Imperative commit subjects; bodies explain why; follow your agent's footer convention for commits and PR bodies.
- `scripts/merge-main` merges the default branch into the current branch, only on explicit instruction; the commit toggle does not trigger merges.
- Immediately run `scripts/pr-draft` when applying `no commit` or `no push` with an open PR; drafting follows the toggles, not transient uncommitted changes. `push` is allowed with `commit` off (existing commits only); pass `--keep-draft` when `commit` or `push` is off or the tree is dirty. Only a push with both toggles on and a clean tree marks a draft PR ready (`scripts/push` does so unless `--keep-draft`) — ready for review, not merging. Unpushed local changes or an off toggle make a new PR a draft: `scripts/pr-open --draft …`. "keep draft" is a one-time `push` option (`--keep-draft`; no PR → no-op), not a toggle; explicit `--keep-draft` and `scripts/pr-draft` keep a PR draft regardless of pushed state.
- If implementation diverges from issue/PR wording, update both the issue and PR bodies (`scripts/update-issue-body`, `scripts/update-pr-body`).
- PR bodies link the resolved issue with `Closes #<n>` — the keyword auto-closes on merge, a title mention does not. No issue → `Closes: none`.
- One PR per issue; I squash-merge it in the forge UI.

## Issues

- Use `scripts/forge` for issue operations (`gh` on GitHub, `fgj` on Forgejo); direct `gh`/`fgj` calls are allowed when no helper exists.
- PRs are not a request channel: requests go in issues, not PRs. Issues and PRs share one number space — a bare `#42` may be either: check `scripts/forge pr view 42` first, fall back to `scripts/forge issue view 42`.
- "publish to the issue tracker" → create an issue; "fetch the relevant ticket" → read the issue.
- Forge issue commands, blocking dependencies, and GitHub-only sub-issues: read `references/forge-commands.md`.
