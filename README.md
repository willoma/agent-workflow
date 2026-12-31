# agent-workflow

A set of shared agent instructions written for my workflow, plus small POSIX shell helpers for the GitHub or Forgejo issue/PR workflow.

## Features

### 🔀 Commit and push toggles

*Commit* and *push* are standing approvals, **on by default**, so after each change the agent commits and pushes without asking.

You switch each one with a single message — `no commit`, `commit`, `no push`, `push`, in compound phrases too — and the latest message wins for the rest of the conversation (toggles reset each session).

Turn them off when you want to review or iterate before anything is pushed. Every reply ends with the current state, so you always know whether the next change will be committed.

### 📦 Multi-step operations under one approval

Git and forge workflows — start an issue branch, commit, push, open or update a PR, clean merged branches, merge the default branch — are grouped into one named operation you approve once instead of step by step. The point is that you say yes to an outcome, not to a sequence of commands.

### 🌐 GitHub and Forgejo through one interface

Multi-step workflows are implemented with helper scripts.

Helpers detect the forge from the `origin` remote and call `gh` or `fgj` accordingly, caching the result per repository; an override is available when detection is ambiguous.

### 🔁 A full issue and PR lifecycle

One PR per issue with `Closes #<n>`, draft and ready state tied to the toggles, status triggers such as "the PR is merged", branch cleanup, and body updates when the implementation diverges from the issue.

The agent never merges PRs; you merge them in the forge UI.

### 🙋 Approval-first collaboration

You stay in control: nothing changes on a question, a wish, or an assumption — "can you do this", "is it possible to do that": you get an honest answer, not a premature result.

The agent takes your messages literally, changes state only on an instruction or explicit approval, and does not act without an explicit request — "address this", "implement that", "write the code"...

A compact vocabulary removes recurring speech-act guesses: analysis verbs (`check`, `review`, `proofread`) do not authorize implementation, design consultations (`maybe`, `could`, `instead of X, you can Y`) ask for evaluation, and control forms such as `go`, `wait`, `forget`, and `drop it` have fixed meanings. Issue-workflow terms such as `address issue N` live in the workflow skill.

And when a message rests on a false premise, it says so with evidence instead of quietly designing around it. It does not assume you meant something else; it asks a focused follow-up only when there is a real decision.

### 🔍 Evidence and code-quality rules

The goal is that you can trust what the agent tells you and the code it writes. Claims of "ready" or "verified" are backed by checks the agent actually ran, and behavior is reproduced before being debated.

Code guards real failure paths rather than imagined ones: every fallback has to name the concrete input that reaches it. Invalid states are made unrepresentable where possible, and a non-obvious guard gets a one-line comment naming the failure it prevents.

### 🧩 Opinionated skills, loaded when relevant

Go conventions (Ginkgo/Gomega, golangci-lint), the issue and PR workflow, and mdBook user docs live in separate skills so they only apply where they matter; project conventions stay in each repository's own `AGENTS.md`.

## Before adopting these instructions

These instructions are written for one person's workflow — mine — so some of it is specific to my setup. If you want to use them with your own agent, here is what to keep and what to adapt.

**The "I" is the owner.** `instructions/AGENTS.md` holds my standing instructions to my agent. When it says "I write what I mean" or "I merge PRs in the forge UI", that "I" means whoever owns the repository. The opinions in there — taking messages literally, the instruction and approval rules, the commit/push toggles, no Markdown tables, no speculative defensive code — are my choices, not universal rules. Edit the file to match your own preferences.

**The agent enforces the rules, not the scripts.** The commit and push toggles, the approval rules, the `*Toggles: commit on, push on*` footer and "the agent never merges PRs" only work because the agent follows the rules file. The helper scripts just perform the operation you invoke them for and keep no toggle state. This needs an agent that reliably follows a long rules file and a permission layer that asks before running helpers. Helpers are meant to be approved as one named operation; with an agent whose permission matching does not handle command prefixes, invoke them one per command.

**One global rules file, project conventions per repository.** `AGENTS.md` is meant to be installed as the agent's global rules file, so it applies in every repository, while each repository's own `AGENTS.md` holds the project specifics — issue tracker, branch naming, check command. `AGENTS.md` installation symlinks `~/.agents/AGENTS.md` and `~/.config/devin/AGENTS.md` (for the Devin CLI); other agents read global rules from different paths, so install or symlink the file where your agent looks, or point the repository's `AGENTS.md` at it.

**Forge and tool assumptions.** The issue workflow skill expects GitHub (`gh` 2.94+) or Forgejo (`fgj` 0.7.0+) behind a remote named `origin`, plus POSIX shell tools and `curl`. It assumes one PR per issue, `Closes #<n>` (or `Closes: none`), that the owner squash-merges in the forge UI, `WIP:`/`[WIP]` draft prefixes on Forgejo, and GitHub-only sub-issues. The install commands point at `https://github.com/willoma/agent-workflow`; if you fork the repository, update that URL.

**The skills are opinionated and not self-contained.** The Go conventions skill is built around Ginkgo/Gomega and golangci-lint v2.13.0+, and it refers to skills that are not shipped here (`assertions`, `matchers`, `writing-specs`, `tables-and-dynamic-specs`, `golang-lint`, `golang-how-to`); when they conflict, this skill wins. The user-docs skill is for mdBook. Install only the skills that match your repositories.

**Replies follow a fixed shape.** The agent is expected to lead with the answer, use bullets and bold labels instead of long paragraphs or tables, and end with a next action and the toggle line. If you prefer a different style, change the "Communication and presentation" section instead of expecting the agent to guess.

## Skills installation

### npx CLI

The skill directories use the standard `SKILL.md` layout. Install them from this repository:

```sh
npx skills add willoma/agent-workflow
```

### Skills Manager

If you are using *Skills Manager*, open its **Install from Git Repository** section and enter the repository URL:

```
https://github.com/willoma/agent-workflow
```

Then deploy the ones you want to your agents from *Skills Manager*.

### Manual installation

To install the skills for agents that read `~/.agents/skills/`, symlink each one:

```sh
mkdir -p ~/.agents/skills
for d in skills/*; do ln -sfn "$PWD/$d" ~/.agents/skills/"$(basename "$d")"; done
```

If a skill directory already exists there, remove it first.

### Requirements

Requires `git`, `curl`, and standard POSIX tools (`awk`, `basename`, `cut`, `dirname`, `grep`, `sed`, `tr`), plus the CLI for the hosting provider:

- `gh` for GitHub (2.94+ for the advanced issue features).
- `fgj` for Forgejo (v0.7.0 or newer; tested with v0.7.0). Install it with AUR `fgj`, or `go install codeberg.org/romaintb/fgj@v0.7.0`. Authenticate once per instance with `fgj auth login --hostname HOST`.

## AGENTS.md installation

`AGENTS.md` is not a skill. From the repository root, symlink it as the agent's global rules file:

```sh
mkdir -p ~/.agents ~/.config/devin
ln -sfn "$PWD/instructions/AGENTS.md" ~/.agents/AGENTS.md
ln -sfn ~/.agents/AGENTS.md ~/.config/devin/AGENTS.md
```

The second link is for the Devin CLI; link to wherever your agent reads its global rules.

## Forge detection

Scripts that use the forge resolve the provider of the `origin` remote in this order:

1. `AGENT_FORGE` environment variable or `git config agent-workflow.forge` (`github` or `forgejo`) — explicit override, no network.
2. Remote hostname: `github.com` → GitHub, `codeberg.org` → Forgejo. Hosts are matched lowercase, without a trailing dot; `www.github.com` maps to `github.com`.
3. Cached detection for that host in `<git-dir>/agent-workflow/provider` (`git rev-parse --absolute-git-dir`).
4. `fgj auth status` listing the host → Forgejo; `gh auth status --hostname HOST` succeeding → GitHub. The result is cached.
5. A `.forgejo/` or `.gitea/` directory in the repository → Forgejo.
6. Unauthenticated probe of `https://HOST/api/forgejo/v1/version`, then `/api/v1/version`: a 200 JSON response with a `version` key means Forgejo/Gitea (GitHub returns 410 on that path). The probe base defaults to the remote's scheme and host for HTTP(S) remotes (keeping the port); SSH and `git://` remotes probe over `https://HOST` with the port dropped. Set `AGENT_API_URL` or `git config agent-workflow.api-url` to override.
7. Otherwise the script fails and asks for the explicit override.

The detection/cache/auth key is the hostname without port (IPv6 hosts keep their brackets). Self-hosted Forgejo instances therefore need either a successful probe, a configured `fgj` host, a `.forgejo/` directory, or the one-time override:

```sh
git config agent-workflow.forge forgejo
```

## Agent instructions

- `instructions/AGENTS.md` — global collaboration contract: answer first and act on approval, correcting false premises, commit/push toggle protocol, discussing before implementing, no claim without evidence, no speculative defensive code, and communication preferences. Installed as the agent's global rules file, so it is always on in every repository.
- `skills/willoma-go-conventions/` — Go conventions: Ginkgo spec naming, Gomega assertion policy, alphabetical declaration order, golangci-lint workflow and template (`assets/golangci.yml`, tested with golangci-lint v2.13.0+). References `assertions`, `matchers`, `writing-specs`, `tables-and-dynamic-specs`, `golang-lint`, `golang-how-to`; on conflict with those skills, this skill wins.
- `skills/willoma-issue-workflow/` — commit/push/PR and issue workflow: helpers under `scripts/`, status triggers, starting an issue branch from a plan, commit style and PR lifecycle, forge issue commands, blocking, GitHub-only sub-issues.
- `skills/willoma-mdbook-user-docs/` — mdBook user-manual layout, `book.toml`, writing, local build, GitHub Pages and Forgejo git-pages CI.

Skills are loaded when relevant; they do not need references from a repository's `AGENTS.md`. Project-specific conventions — issue tracker, branch naming, check command, PR process — belong in the repository's own `AGENTS.md`.

If the global rules file is not in the agent's rules path, point the repository's `AGENTS.md` at it, or install the global file there.

## Commands

Run helpers as `scripts/<name>` from the deployed `willoma-issue-workflow` skill's directory.

- **`scripts/auth`** — resolve provider and host from `origin`; exit 0 if authenticated, otherwise print the login command and exit 1 (read-only).
- **`scripts/prepare-issue-branch <branch>`** — clean tree; switch to the default branch, pull (`--ff-only`), `scripts/clean-branches`, create `<branch>`.
- **`scripts/clean-branches`** — delete local/remote branches of same-repository merged PRs when the branch tip equals the merged PR head (skipping the default branch, `main`/`master`, current, open-PR branches, and mismatched tips); prune. Searches the latest 200 closed PRs; checks open PRs per branch.
- **`scripts/pr-merged`** — clean tree (if dirty, report and ask); verify the current branch's PR is merged (fail with its state otherwise); switch to the default branch, pull (`--ff-only`), `scripts/clean-branches`.
- **`scripts/commit <message-file|-> [path...]`** — message file relative to the invocation directory or absolute; stage all or repo-relative paths; commit from file or stdin; no push; works on any branch.
- **`scripts/push [--keep-draft]`** — `git push -u origin HEAD`; mark an open draft PR ready unless `--keep-draft` (one-time option); warns when forge detection, PR lookup, or draft state fails; fails on detached HEAD; works on any branch.
- **`scripts/merge-main`** — clean tree, not on the default branch; fetch and merge `origin/<default>` with `--no-edit`; explicit instruction only.
- **`scripts/pr-draft [n]` / `scripts/pr-ready [n]`** — convert an open PR to draft / mark it ready; transparent across GitHub (`pr ready [--undo]`) and Forgejo (title prefix).
- **`scripts/pr-open [--draft] <issue|none> <title> <body-file>`** — checks title/body, clean tree, `Closes #<issue>` (or `Closes: none`), branch pushed and matching local HEAD, no existing PR, not the default branch; creates the PR (ready or draft).
- **`scripts/update-issue-body <number> <body-file>`** and **`scripts/update-pr-body <number> <body-file>`** — replace a body.
- **`scripts/forge <command> [args...]`** — run a command through the forge CLI selected for the repository (`gh` or `fgj`). On Forgejo, the supported GitHub-style issue flags (blocking) are translated strictly; unsupported flags fail.
- **`scripts/commit-push-open-pr <issue> <pr-title> <commit-msg-file> <pr-body-file> [path...]`** — validates issue number, title/body, `Closes #<issue>`, branch not the default, no existing PR. Handles a dirty tree, unpushed commits, and an already-pushed branch; fails only when there is nothing to commit, nothing unpushed, and no commits ahead of the base branch. Runs no check; commits (all or given paths), pushes, and opens the PR.

## Per-repository conventions

The scripts assume:

- **GitHub or Forgejo** via the `gh` or `fgj` CLI (authenticated) and a remote named `origin`.
- **Branch naming** follows the repository's own conventions. PR bodies carry `Closes #<n>`, or `Closes: none` when there is no issue.
- **No check command** for `commit-push-open-pr`: run lint and tests before invoking it, or rely on CI.
- **Default branch** is detected from `origin/HEAD`, falling back to `main`/`master` (default `main`).

## Notes

- `commit` and `push` work on any branch; `commit-push-open-pr`, `pr-open`, and `merge-main` refuse the default branch; `prepare-issue-branch` switches to the default branch and creates a new branch.
- `merge-main` is named historically; it merges the detected default branch.
- Forgejo draft prefixes default to `WIP:`/`[WIP]`. Override with `git config agent-workflow.wip-prefixes "WIP:,[WIP]"` when the server uses different prefixes. Draft and ready behave the same on both forges. On Forgejo, `pr-open --draft` creates the PR directly with the WIP prefix in its title; if the server does not treat the prefix as a draft prefix, the PR stays ready.
- The agent never merges PRs; the owner merges PRs in the forge UI. `merge-main` runs only on an explicit instruction.
- Applying `no commit` or `no push` with an open PR drafts it immediately; unpushed local changes or an off toggle make a new PR a draft (open it with `--draft`). `push` works with `commit` off; pass `--keep-draft` when `commit` or `push` is off or the tree is dirty. `push --keep-draft` and `pr-draft` keep a PR draft regardless of pushed state.
- Write message and body files outside the repository (e.g. a temp directory); untracked files in the repository fail the clean-tree checks.
- `commit-push-open-pr` path arguments are literal repo-relative file or directory names; `.` covers the whole tree. For renames, pass both paths (or no paths). `commit` passes path arguments to `git add` (pathspecs allowed).
- Raw `git` and direct `gh`/`fgj` calls are allowed when no helper covers the operation; helpers package multi-step operations under one named approval.
- Scripts keep no auxiliary workflow state; apart from the git/forge changes they are invoked to make, the only persistent state they write is the forge-detection cache in `<git-dir>/agent-workflow/provider`.
- Assumptions: toggles are agent-enforced; the tool permission layer may prompt once per script; the deployed skill directory must be readable and executable; agents without prefix permission matching should invoke scripts one per command.
- Run the tests with `./test.sh`; CI runs them in `.github/workflows/test.yml`.
