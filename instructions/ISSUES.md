# Issue workflow

Optional reference for issue operations, pointed to from
`~/.agents/PERSONAL.md`; use it when working with issues.

## Starting an issue

- When I ask you to start an issue, read the issue and the relevant code,
  then present a plan. On approval, run `~/.agents/bin/start-issue <branch>`
  — branch names follow the repository's conventions. Implement, then submit.
  No branch is created before plan approval.

## Commands

Issue operations go through `~/.agents/bin/forge` (`gh` on GitHub, `fgj`
on Forgejo). On Forgejo, the supported GitHub-style issue flags are
translated; unsupported flags fail with an error.

- Create: `~/.agents/bin/forge issue create --title "..." --body "..."`.
  For a multi-line body, use `--body-file -` (or `-F -`) with a heredoc:

  ```sh
  ~/.agents/bin/forge issue create --title "..." --body-file - <<'EOF'
  Multi-line body.
  EOF
  ```

- Read: `~/.agents/bin/forge issue view <n> --json number,title,body,labels,comments`.
- List: `~/.agents/bin/forge issue list --state open --json number,title,body,labels,comments --jq '[.[] | {number, title, body, labels: [.labels[].name], comments: [.comments[].body]}]'`
  plus `--label`/`--state` filters.
- Comment / labels / close: `~/.agents/bin/forge issue comment <n> --body "..."`;
  `~/.agents/bin/forge issue edit <n> --add-label bug` / `--remove-label bug`;
  comment the reason, then `~/.agents/bin/forge issue close <n>`.
- Assign: `~/.agents/bin/forge issue edit <n> --add-assignee @me`.

## Blocking (dependencies)

- Add blockers on create: `~/.agents/bin/forge issue create --title "..." --blocked-by 200,201`
  (comma-separated issue numbers).
- Add a blocker on edit: `~/.agents/bin/forge issue edit <n> --add-blocked-by 200`.
- On Forgejo, `forge` translates these to the dependencies API.
- Read blockers: GitHub `~/.agents/bin/forge issue view <n> --json blockedBy`
  (includes closed ones; filter `--jq '[.blockedBy.nodes[] | select(.state == "OPEN")] | length'`).
  Forgejo: `~/.agents/bin/forge api repos/<owner>/<repo>/issues/<n>/dependencies`.
- Fallback: a `Blocked by: #<n>` line at the top of the body. A ticket is
  unblocked when every blocker is closed.

## Sub-issues (GitHub only)

- `~/.agents/bin/forge issue create --parent <parent>` or
  `~/.agents/bin/forge issue edit <parent> --add-sub-issue <child>`
  (gh 2.94+; older: `~/.agents/bin/forge api --method POST repos/<o>/<r>/issues/<parent>/sub_issues -F sub_issue_id=<child-db-id>` —
  the database id, not `#n`).
- Forgejo has no sub-issues; `forge` fails with an error. Fallback:
  `Part of #<parent>` at the top of the child body.
