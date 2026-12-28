---
name: willoma-issue-workflow
description: Issue operations on GitHub and Forgejo via ~/.agents/bin/forge — create, read, list, edit, comment, close, assign; blocking dependencies; GitHub-only sub-issues; starting an issue branch from a plan. Use when working with issues or starting an issue.
---

# Issue workflow

## Starting an issue

When I ask to start an issue, read it and the relevant code, present a plan;
on approval run `~/.agents/bin/start-issue <branch>` (branch names follow repo
conventions), implement, then submit. No branch before plan approval.

## Commands

Use `~/.agents/bin/forge` (`gh` on GitHub, `fgj` on Forgejo). On Forgejo,
supported GitHub-style issue flags are translated; unsupported flags fail.

- Create: `~/.agents/bin/forge issue create --title "..." --body "..."`.
  Multi-line body via `--body-file -` (or `-F -`) and a heredoc:

  ```sh
  ~/.agents/bin/forge issue create --title "..." --body-file - <<'EOF'
  Multi-line body.
  EOF
  ```

- Read: `~/.agents/bin/forge issue view <n> --json number,title,body,labels,comments`.
- List: `~/.agents/bin/forge issue list --state open --json number,title,body,labels,comments --jq '[.[] | {number, title, body, labels: [.labels[].name], comments: [.comments[].body]}]'`
  plus `--label`/`--state`.
- Comment/labels/close: `~/.agents/bin/forge issue comment <n> --body "..."`;
  `~/.agents/bin/forge issue edit <n> --add-label bug` / `--remove-label bug`;
  comment the reason, then `~/.agents/bin/forge issue close <n>`.
- Assign: `~/.agents/bin/forge issue edit <n> --add-assignee @me`.

## Blocking (dependencies)

- Create: `~/.agents/bin/forge issue create --title "..." --blocked-by 200,201`
  (comma-separated numbers).
- Edit: `~/.agents/bin/forge issue edit <n> --add-blocked-by 200`.
- Forgejo: `forge` translates to the dependencies API.
- Read: GitHub `~/.agents/bin/forge issue view <n> --json blockedBy` (includes
  closed; filter `--jq '[.blockedBy.nodes[] | select(.state == "OPEN")] | length'`);
  Forgejo `~/.agents/bin/forge api repos/<owner>/<repo>/issues/<n>/dependencies`.
- Fallback: `Blocked by: #<n>` at the top of the body; unblocked when every
  blocker is closed.

## Sub-issues (GitHub only)

- `~/.agents/bin/forge issue create --parent <parent>` or
  `~/.agents/bin/forge issue edit <parent> --add-sub-issue <child>` (gh 2.94+;
  older: `~/.agents/bin/forge api --method POST repos/<o>/<r>/issues/<parent>/sub_issues -F sub_issue_id=<child-db-id>`
  — database id, not `#n`).
- Forgejo has no sub-issues; `forge` fails. Fallback: `Part of #<parent>` at
  the top of the child body.
