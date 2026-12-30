# agent-workflow

A set of shared agent instructions for working with me across repositories,
plus small POSIX shell helpers for the GitHub or Forgejo issue/PR workflow.

The instructions are the core: the global collaboration contract
(`AGENTS.md`) and three skills (Go conventions, issue workflow, mdBook user
docs). The helpers package the git and forge steps those instructions rely on
into named operations that can be approved as a whole.

## Install

Run the install script from a clone of this repository:

```sh
./install.sh
```

It resolves its own path and creates the symlinks: `~/.agents/bin/*`,
`~/.agents/AGENTS.md`, `~/.agents/skills/willoma-*`, and
`~/.config/devin/AGENTS.md` → `~/.agents/AGENTS.md`. It asks before
overwriting an existing target; if you refuse, it installs nothing. Stale
symlinks from older layouts (`PERSONAL.md`, `GO.md`, `USER-DOCS.md`,
`ISSUES.md`, `golangci.yml`, `agent-*` helpers) are removed when they point
into this repository.

The scripts resolve their own location, so symlinks are fine. Invoke them
by path (`~/.agents/bin/submit …`); do not rely on bare names — `~/.agents/bin`
is not added to `PATH`.

Requires `git`, `curl`, and standard POSIX tools (`awk`, `basename`, `cut`,
`dirname`, `grep`, `sed`, `sort`, `tr`), plus the CLI for the hosting
provider:

- `gh` for GitHub (2.94+ for the advanced issue features).
- `fgj` for Forgejo (v0.7.0 or newer; tested with v0.7.0). Install it with
  AUR `fgj`, or `go install codeberg.org/romaintb/fgj@v0.7.0`. Authenticate
  once per instance with `fgj auth login --hostname HOST`.

## Forge detection

Scripts that use the forge resolve the provider of the `origin` remote in
this order:

1. `AGENT_FORGE` environment variable or `git config agent-workflow.forge`
   (`github` or `forgejo`) — explicit override, no network.
2. Remote hostname: `github.com` → GitHub, `codeberg.org` → Forgejo. Hosts
   are matched lowercase, without a trailing dot; `www.github.com` maps to
   `github.com`.
3. Cached detection for that host in `<git-dir>/agent-workflow/provider`
   (`git rev-parse --absolute-git-dir`).
4. `fgj auth status` listing the host → Forgejo; `gh auth status --hostname HOST`
   succeeding → GitHub. The result is cached.
5. A `.forgejo/` or `.gitea/` directory in the repository → Forgejo.
6. Unauthenticated probe of `https://HOST/api/forgejo/v1/version`, then
   `/api/v1/version`: a 200 JSON response with a `version` key means
   Forgejo/Gitea (GitHub returns 410 on that path). The probe base defaults
   to the remote's scheme and host for HTTP(S) remotes (keeping the port);
   SSH and `git://` remotes probe over `https://HOST` with the port dropped.
   Set `AGENT_API_URL` or `git config agent-workflow.api-url` to override.
7. Otherwise the script fails and asks for the explicit override.

The detection/cache/auth key is the hostname without port (IPv6 hosts keep
their brackets). Self-hosted Forgejo instances therefore need either a
successful probe, a configured `fgj` host, a `.forgejo/` directory, or the
one-time override:

```sh
git config agent-workflow.forge forgejo
```

## Agent instructions

- `instructions/AGENTS.md` — global collaboration contract: answer first and
  act on approval, correcting false premises, commit/push toggle protocol,
  commit style, PR lifecycle, issue/PR conventions, discussing before
  implementing, no claim without evidence, no speculative defensive code,
  communication preferences, and helper invocation. Installed as
  `~/.agents/AGENTS.md` and symlinked to `~/.config/devin/AGENTS.md`, so it is
  always on in every repository.
- `skills/willoma-go-conventions/` — Go conventions: Ginkgo spec naming,
  Gomega assertion policy, golangci-lint workflow and template
  (`assets/golangci.yml`, tested with golangci-lint v2.13.0+). References
  `assertions`, `matchers`, `writing-specs`, `tables-and-dynamic-specs`,
  `golang-lint`, `golang-how-to`; on conflict with those skills, this skill wins.
- `skills/willoma-issue-workflow/` — issue commands (`~/.agents/bin/forge`),
  blocking, GitHub-only sub-issues, starting an issue branch from a plan.
- `skills/willoma-mdbook-user-docs/` — mdBook user-manual layout, `book.toml`,
  writing, local build, GitHub Pages and Forgejo git-pages CI.

Skills are loaded when relevant; they do not need references from a
repository's `AGENTS.md`. Project-specific conventions — issue tracker, branch
naming, check command, PR process — belong in the repository's own `AGENTS.md`.

If the global rules file is not symlinked (for example with another agent),
point the repository's `AGENTS.md` at `~/.agents/AGENTS.md`, or install the
global file in the agent's rules path.

### Skills Manager

The skill directories use the standard `SKILL.md` layout and can be installed
with Skills Manager from a local path:

```sh
skills-manager-cli skills install ./skills/willoma-go-conventions
skills-manager-cli skills deploy --agent devin willoma-go-conventions  # or your configured agent
```

Repeat for `willoma-issue-workflow` and `willoma-mdbook-user-docs`. Or let
`./install.sh` symlink them into `~/.agents/skills/`. Use one path or the
other for a given skill; `install.sh` asks before replacing an existing
symlink, and refuses a real directory target (remove it first).

## Commands

- **`~/.agents/bin/start-issue <branch>`** — clean tree; switch to the
  default branch, pull (`--ff-only`), `~/.agents/bin/clean-branches`, create
  `<branch>`.
- **`~/.agents/bin/clean-branches`** — delete local/remote branches of
  same-repository merged PRs when the branch tip equals the merged PR head
  (skipping the default branch, `main`/`master`, current, open-PR branches,
  and mismatched tips); prune. Searches the latest 200 closed PRs; checks
  open PRs per branch.
- **`~/.agents/bin/pr-merged`** — clean tree (if dirty, report and ask);
  switch to the default branch, pull (`--ff-only`),
  `~/.agents/bin/clean-branches`.
- **`~/.agents/bin/commit <message-file|-> [path...]`** — message file
  relative to the invocation directory or absolute; stage all or
  repo-relative paths; commit from file or stdin; no push; works on any
  branch.
- **`~/.agents/bin/push [--keep-draft]`** — `git push -u origin HEAD`;
  mark an open draft PR ready unless `--keep-draft` (one-time option);
  warns when forge detection, PR lookup, or draft state fails; fails on
  detached HEAD; works on any branch.
- **`~/.agents/bin/merge-main`** — clean tree, not on the default branch;
  fetch and merge `origin/<default>` with `--no-edit`; explicit instruction
  only.
- **`~/.agents/bin/pr-draft [n]` / `~/.agents/bin/pr-ready [n]`** — convert
  an open PR to draft / mark it ready; transparent across GitHub
  (`pr ready [--undo]`) and Forgejo (title prefix).
- **`~/.agents/bin/pr-open [--draft] <issue|none> <title> <body-file>`** —
  checks title/body, clean tree, `Closes #<issue>` (or `Closes: none`),
  branch pushed and matching local HEAD, no existing PR, not the default
  branch; creates the PR (ready or draft).
- **`~/.agents/bin/update-issue-body <number> <body-file>`** and
  **`~/.agents/bin/update-pr-body <number> <body-file>`** — replace a body.
- **`~/.agents/bin/forge <command> [args...]`** — run a command through the
  forge CLI selected for the repository (`gh` or `fgj`). On Forgejo, the
  supported GitHub-style issue flags (blocking) are translated strictly;
  unsupported flags fail.
- **`~/.agents/bin/submit <issue> <pr-title> <commit-msg-file> <pr-body-file> [path...]`**
  — validates issue number, title/body, `Closes #<issue>`, branch not the
  default, no existing PR. Handles a dirty tree, unpushed commits, and an
  already-pushed branch; fails only when there is nothing to commit, nothing
  unpushed, and no commits ahead of the base branch. Runs no check; commits
  (all or given paths), pushes, and opens the PR.

## Per-repository conventions

The scripts assume:

- **GitHub or Forgejo** via the `gh` or `fgj` CLI (authenticated) and a
  remote named `origin`.
- **Branch naming** follows the repository's own conventions. PR bodies
  carry `Closes #<n>`, or `Closes: none` when there is no issue.
- **No check command** for `~/.agents/bin/submit`: run lint and tests before
  submitting, or rely on CI.
- **Default branch** is detected from `origin/HEAD`, falling back to
  `main`/`master` (default `main`).

## Notes

- `commit` and `push` work on any branch; `submit`, `pr-open`, and
  `merge-main` refuse the default branch; `start-issue` switches to the
  default branch and creates a new branch.
- `merge-main` is named historically; it merges the detected default branch.
- Forgejo draft prefixes default to `WIP:`/`[WIP]`. Override with
  `git config agent-workflow.wip-prefixes "WIP:,[WIP]"` when the server uses
  different prefixes. Draft and ready behave the same on both forges. On
  Forgejo, `pr-open --draft` creates the PR and then adds the WIP prefix; if
  the server rejects the prefix, the PR stays ready.
- The agent never merges PRs; the owner merges PRs in the forge UI.
  `merge-main` runs only on an explicit instruction.
- Unpushed local changes or an active push hold make the PR a draft; open a
  new PR with `--draft`. `push --keep-draft` and `pr-draft` keep it draft
  regardless of pushed state.
- Write message and body files outside the repository (e.g. a temp
  directory); untracked files in the repository fail the clean-tree checks.
- `submit` path arguments are literal repo-relative file or directory names;
  `.` covers the whole tree. For renames, pass both paths (or no paths).
  `commit` passes path arguments to `git add` (pathspecs allowed).
- Raw `git` and direct `gh`/`fgj` calls are allowed when no helper covers the
  operation; helpers package multi-step operations under one named approval.
- Scripts keep no auxiliary workflow state; apart from the git/forge changes
  they are invoked to make, the only persistent state they write is the
  forge-detection cache in `<git-dir>/agent-workflow/provider`.
- Assumptions: toggles are agent-enforced; the tool permission layer may
  prompt once per script; `~/.agents` must be readable and executable;
  agents without prefix permission matching should invoke scripts one per
  command.
- Run the tests with `./test.sh`; CI runs them in
  `.github/workflows/test.yml`.
