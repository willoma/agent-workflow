# Forge issue commands

Use `scripts/forge` (`gh` on GitHub, `fgj` on Forgejo). On Forgejo, supported GitHub-style issue flags are translated; unsupported flags fail.

- Create: `scripts/forge issue create --title "..." --body "..."`. Multi-line body via `--body-file -` (or `-F -`) and a heredoc:

  ```sh
  scripts/forge issue create --title "..." --body-file - <<'EOF'
  Multi-line body.
  EOF
  ```

- Read: `scripts/forge issue view <n> --json number,title,body,labels,comments`.
- List: `scripts/forge issue list --state open --json number,title,body,labels,comments --jq '[.[] | {number, title, body, labels: [.labels[].name], comments: [.comments[].body]}]'` plus `--label`/`--state`.
- Comment/labels/close: `scripts/forge issue comment <n> --body "..."`; `scripts/forge issue edit <n> --add-label bug` / `--remove-label bug`; comment the reason, then `scripts/forge issue close <n>`.
- Assign: `scripts/forge issue edit <n> --add-assignee @me`.

## Blocking (dependencies)

- Create: `scripts/forge issue create --title "..." --blocked-by 200,201` (comma-separated).
- Edit: `scripts/forge issue edit <n> --add-blocked-by 200`.
- Forgejo: `forge` translates to the dependencies API.
- Read: GitHub `scripts/forge issue view <n> --json blockedBy` (includes closed; filter `--jq '[.blockedBy.nodes[] | select(.state == "OPEN")] | length'`); Forgejo `scripts/forge api repos/<owner>/<repo>/issues/<n>/dependencies`.
- Fallback: `Blocked by: #<n>` at the top of the body; unblocked when every blocker is closed.

## Sub-issues (GitHub only)

- `scripts/forge issue create --parent <parent>` or `scripts/forge issue edit <parent> --add-sub-issue <child>` (gh 2.94+; older: `scripts/forge api --method POST repos/<o>/<r>/issues/<parent>/sub_issues -F sub_issue_id=<child-db-id>` — database id, not `#n`).
- Forgejo has no sub-issues; `forge` fails. Fallback: `Part of #<parent>` at the top of the child body.
