---
name: willoma-issue-workflow
description: Commit, push, PR, and issue workflow with helper scripts — starting an issue, commit style, pushes and PR draft/ready state, submitting and opening PRs, status triggers, forge issue commands, blocking dependencies, and GitHub-only sub-issues. Use for commits, pushes, pull requests, issues, or starting an issue.
---

# Issue workflow

Run helpers as `scripts/<name>` from this skill's base directory (the
directory containing this `SKILL.md`).

## Status triggers

- A clear statement that I merged a PR in this repository ("the PR is
  merged", "I merged it") triggers `scripts/pr-merged`, whenever; branch
  cleanup loses nothing.
- Hearsay or uncertainty ("maybe it is merged", "a colleague said…") is not a
  trigger; ask for precision. Branch merges are not PR merges.

## Starting an issue

- `start issue N`: read the issue and relevant code, then present a plan. No
  branch before plan approval. On approval, run `scripts/start-issue <branch>`,
  implement, and submit; branch names follow repo conventions.
- When asked to challenge an idea, to say what you think, or to discuss
  first: argue merits, steelman alternatives, recommend, request approval.
  Approving the discussed plan starts implementation; implement only after
  approval.
- Accepting a plan turns both toggles on and clears an active
  `keep it local for now` branch hold.
- On approval the cadence is autonomous: implement, then `scripts/submit` — no
  further asks.

## Helpers

Helpers in `scripts/` package a predefined sequence under one named
operation, so I can approve that operation instead of each step.

- Most `cd` to the repo root; `forge` runs in the invocation directory so
  relative paths work.
- Raw `git` and direct `gh`/`fgj` calls are allowed; use a helper when one
  exists. `forge` passes commands through the selected forge CLI and
  translates supported issue flags.
- Helpers: `clean-branches`, `commit`, `forge`, `merge-main`, `pr-draft`,
  `pr-merged`, `pr-open`, `pr-ready`, `push`, `start-issue`, `submit`,
  `update-issue-body`, `update-pr-body`.
- Put a script first in a command (`scripts/submit …`), never after another
  command (`some-command && scripts/submit …`): prefix-based permission
  matching would hide the approval prompt. The permission layer may still
  prompt once per script.
- Write message/body files outside the repo (e.g. temp dir). Message/body
  paths are relative to the invocation directory (or absolute); `commit`
  paths are repo-relative. `commit` works on any branch.

## Commits, pushes, PRs

- On an issue branch heading to `scripts/submit`, leave the tree dirty;
  `submit` commits.
- Imperative commit subjects; bodies explain why; follow your agent's footer
  convention for commits and PR bodies.
- `scripts/merge-main` merges the default branch into the current branch,
  only on explicit instruction; the commit toggle does not trigger merges.
- Draft state: while a PR is open, any push hold (`no push`, or the branch
  hold `keep it local for now`) drafts it (`scripts/pr-draft`); pushing with no
  push hold marks it ready (`scripts/pr-ready`) — ready for review, not
  merging. Unpushed local changes or an active push hold make the PR a draft:
  open a new PR with `scripts/pr-open --draft …`. "keep draft" is a one-time
  option on a `push` instruction, not a toggle: pass `--keep-draft` to
  `scripts/push`; applies to that push only; no PR yet → do nothing. Explicit
  `--keep-draft` and `scripts/pr-draft` keep a PR draft regardless of pushed
  state.
- If implementation diverges from issue/PR wording, update both the issue and
  PR bodies (`scripts/update-issue-body`, `scripts/update-pr-body`).
- PR bodies link the resolved issue with `Closes #<n>` — the keyword
  auto-closes on merge, a title mention does not. No issue → `Closes: none`.
- One PR per issue; I squash-merge it in the forge UI.

## Issues

- Use `scripts/forge` for issue operations (`gh` on GitHub, `fgj` on Forgejo);
  direct `gh`/`fgj` calls are allowed when no helper exists.
- PRs are not a request channel: requests go in issues, not PRs. Issues and
  PRs share one number space — a bare `#42` may be either: check
  `scripts/forge pr view 42` first, fall back to `scripts/forge issue view 42`.
- When instructions say "publish to the issue tracker" → create an issue;
  "fetch the relevant ticket" → read the issue.

## Commands

Use `scripts/forge` (`gh` on GitHub, `fgj` on Forgejo). On Forgejo,
supported GitHub-style issue flags are translated; unsupported flags fail.

- Create: `scripts/forge issue create --title "..." --body "..."`.
  Multi-line body via `--body-file -` (or `-F -`) and a heredoc:

  ```sh
  scripts/forge issue create --title "..." --body-file - <<'EOF'
  Multi-line body.
  EOF
  ```

- Read: `scripts/forge issue view <n> --json number,title,body,labels,comments`.
- List: `scripts/forge issue list --state open --json number,title,body,labels,comments --jq '[.[] | {number, title, body, labels: [.labels[].name], comments: [.comments[].body]}]'`
  plus `--label`/`--state`.
- Comment/labels/close: `scripts/forge issue comment <n> --body "..."`;
  `scripts/forge issue edit <n> --add-label bug` / `--remove-label bug`;
  comment the reason, then `scripts/forge issue close <n>`.
- Assign: `scripts/forge issue edit <n> --add-assignee @me`.

## Blocking (dependencies)

- Create: `scripts/forge issue create --title "..." --blocked-by 200,201`
  (comma-separated numbers).
- Edit: `scripts/forge issue edit <n> --add-blocked-by 200`.
- Forgejo: `forge` translates to the dependencies API.
- Read: GitHub `scripts/forge issue view <n> --json blockedBy` (includes
  closed; filter `--jq '[.blockedBy.nodes[] | select(.state == "OPEN")] | length'`);
  Forgejo `scripts/forge api repos/<owner>/<repo>/issues/<n>/dependencies`.
- Fallback: `Blocked by: #<n>` at the top of the body; unblocked when every
  blocker is closed.

## Sub-issues (GitHub only)

- `scripts/forge issue create --parent <parent>` or
  `scripts/forge issue edit <parent> --add-sub-issue <child>` (gh 2.94+;
  older: `scripts/forge api --method POST repos/<o>/<r>/issues/<parent>/sub_issues -F sub_issue_id=<child-db-id>`
  — database id, not `#n`).
- Forgejo has no sub-issues; `forge` fails. Fallback: `Part of #<parent>` at
  the top of the child body.
