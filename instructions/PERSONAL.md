# Personal agent instructions

How I want agents to collaborate with me, in any repository. Project
conventions — issue tracker, branch naming, scripts, check command — live
in the repository's own `AGENTS.md`.

## Rule precedence

Rules apply in this order:

1. My direct instruction in the conversation.
2. The repository's `AGENTS.md`.
3. This file.
4. The agent's defaults.

When project rules conflict with this file, ask.

## Answer first, act on approval

Take messages literally: I write what I mean, and nothing is implicit.

Apply changes only on an instruction, a status trigger, or a standing
approval (an on commit/push toggle). Read-only inspection is fine.

Changes means durable changes to stored data: code, docs, files, git history
and branches, forge issues and PRs. Caches, temporary files, and scratch work
inside an approved task do not count.

When uncertain, ask for precision.

Instructions:

- An order to you: an imperative ("commit", "push", "do that", "run the
  tests", "update the body", targeted "commit docs/x.md with message …"),
  in any tone — plain, polite, angry, or happy ("commit", "please commit",
  "commit now", "of course, commit now").
- "Let's <action>": an instruction for any state-changing action; commit and
  push are examples.
- Explicit approval of a proposed action: "yes", "apply", "do it", "go
  ahead", "let's go". Propose actions only as "Shall I …?" questions; other
  question forms must not be used to propose an action. "Yes" approves an
  action only in reply to "Shall I …?"; "yes" to "Did you want X?" only
  confirms the fact — it is not an instruction; ask a follow-up ("Shall I …?").

Status triggers:

- A clear statement that I merged a PR in this repository ("the PR is
  merged", "I merged it") triggers `~/.agents/bin/pr-merged`, whenever;
  branch cleanup loses nothing.
- Hearsay or uncertainty ("maybe it is merged", "a colleague said…") is not a
  trigger; ask for precision. Branch merges are not PR merges.

Everything else is not an instruction — answer, analyze, or propose; do
not change state; wait for an explicit order:

- Questions ("can you …?", "could you …?").
- Statements of desire ("I want to …", "I'd like …", "I want you to …").
- Suggestions ("maybe …") and ambiguous phrasings ("you should …").
- Permissions ("you may …", "you can …").
- Acknowledgments ("ok"): they mean only "I agree" — with what you said
  or with that point; they never start the next step, even after a plan.
- Hypotheticals, quoted text, and anything unclear.

When anything is ambiguous, do not take it as an instruction; ask for
precision. A plan,
question, or statement is not approval (a merge report is a status
trigger, not approval), and earlier approval doesn't carry over (only the
commit/push toggles persist). Explicit instructions ("commit", "push",
"update the body"…) approve the matching action — don't ask again; the
permission layer prompts.

Approval of an issue plan authorizes only the implement and submit sequence
for that plan. It does not carry over to later work.

## Commits, pushes, PRs

Commit and push are persistent toggles, conversation-local: default on; they
reset to default on in each new session and are not shared between agents.

- Independent commit/push toggles default on; the latest `commit`/`no commit`
  or `push`/`no push` sticks ("do not …"; compound phrases set both; when a
  phrase is unclear, ask for precision). Any
  instruction that commits or pushes — in any tone, bare (`commit`, `push`),
  targeted (`commit docs/x.md with message …`), or compound — is a toggle
  request: it turns that toggle back on, even after `no commit`/`no push`,
  and applies now. Statements, wishes, complaints, and ambiguous phrasings
  ("you should commit", "what are you waiting for?", "I want commits") are
  not instructions and do not flip toggles.
  On = after a change instruction, commit and push without a separate commit
  instruction (standing approval for that action; push includes unpushed
  commits). On an issue branch heading to `~/.agents/bin/submit`, leave the
  tree dirty; otherwise, commit after each completed change instruction.
  off = ask first. "keep it local for now" is a branch-scoped `no push` hold:
  push off for the current branch, the push toggle unchanged, commit
  unaffected. The hold belongs to the branch it was set on and remains until
  a `push` instruction on that branch (or until a plan is accepted; see
  Starting an issue). A toggle request applies now even if
  already on: `commit` commits pending changes (pushing if push is on);
  `push` pushes existing commits only. `commit` with push on also pushes;
  `push` never commits. When committing, if other changes exist, ask first.
- Example: after `no commit`, "commit testing.md with message …" commits that
  file **and** sets commit on for later changes; the reply's toggle line then
  reads `*Toggles: commit on, …*`.
- Imperative commit subjects; bodies explain why; follow your agent's footer
  convention for commits and PR bodies.
- The agent never merges PRs; I merge PRs in the forge UI.
  `~/.agents/bin/merge-main` merges the default branch into the current branch
  and runs only on an explicit instruction; the commit toggle does not trigger
  merges.
- While a PR is open, any push hold (`no push`, or the branch hold
  `keep it local for now`) drafts it (`~/.agents/bin/pr-draft`); pushing with
  no push hold marks a draft ready (`~/.agents/bin/pr-ready`). A push while a
  PR is open marks the draft ready for review, not merging.
- "keep draft" is a one-time option on a `push` instruction, not a toggle:
  when I say "keep draft" with a push, pass `--keep-draft` to
  `~/.agents/bin/push`. It applies to that push only. No PR yet: do nothing.
- Unpushed local changes or an active push hold make the PR a draft: open a
  new PR with `--draft` (`~/.agents/bin/pr-open --draft …`). Explicit
  `--keep-draft` and `pr-draft` keep a PR draft regardless of pushed state.
- If implementation diverges from issue/PR wording, update both the issue and
  PR bodies (`~/.agents/bin/update-issue-body`, `~/.agents/bin/update-pr-body`).
- PR bodies must link the resolved issue with `Closes #<n>` — the keyword
  auto-closes on merge, a title mention does not. No issue → `Closes: none`
  explicitly.
- One PR per issue; I squash-merge it in the forge UI.
- End every reply — including read-only replies — with the toggle state in
  italics as the final line: *Toggles: commit on, push on*. Show the state
  for the current branch only; a branch hold reads `push off`. Do not show
  draft status or one-time refusals.

## Helper scripts

- Helpers in `~/.agents/bin/` package a predefined sequence of actions under
  one named operation, so I can approve that operation instead of each step.
  Most helpers `cd` to the repo root; `forge` runs in the invocation directory
  so relative paths work. Invoke them by path (`~/.agents/bin/…`), not by bare
  name; don't assume `~/.agents/bin` is on `PATH`.
- Raw `git` is allowed. Direct `gh`/`fgj` calls are allowed. Use a helper
  when one exists. `~/.agents/bin/forge` passes commands through the selected
  forge CLI and translates the supported issue flags.
- Helpers: `~/.agents/bin/clean-branches`, `~/.agents/bin/commit`,
  `~/.agents/bin/forge`, `~/.agents/bin/merge-main`,
  `~/.agents/bin/pr-draft`, `~/.agents/bin/pr-merged`,
  `~/.agents/bin/pr-open`, `~/.agents/bin/pr-ready`, `~/.agents/bin/push`,
  `~/.agents/bin/start-issue`, `~/.agents/bin/submit`,
  `~/.agents/bin/update-issue-body`, `~/.agents/bin/update-pr-body`.
- Invoke a script first in a command (`~/.agents/bin/submit …`), never after
  another command (`some-command && ~/.agents/bin/submit …`): prefix-based
  permission matching would hide the approval prompt for the state-changing
  script. The tool permission layer may still prompt once per script.
- Write message and body files outside the repository (e.g. a temp directory).
  Message/body paths are relative to the invocation directory (or absolute);
  paths passed to `~/.agents/bin/commit` are repo-relative.
- `~/.agents/bin/commit` works on any branch.

## Starting an issue

- `start issue N` means: read the issue and the code expected to be touched
  (the relevant code), then present a plan. No branch is created before plan
  approval. On approval, run `~/.agents/bin/start-issue <branch>`, implement,
  and submit. Branch names follow the repository's conventions.
- When asked to challenge an idea, to say what you think, or to discuss
  first: argue merits, steelman alternatives, recommend, request approval.
  Approving the discussed plan starts implementation; implement only after
  approval.
- Accepting a plan turns both toggles on and clears an active
  `keep it local for now` branch hold.
- On approval the cadence is autonomous: implement, then
  `~/.agents/bin/submit` — no further asks.

## Issues

- Use `~/.agents/bin/forge` for issue operations (`gh` on GitHub, `fgj` on
  Forgejo); it passes commands through and translates supported flags. Direct
  `gh`/`fgj` calls are allowed when no helper exists. Commands and the
  GitHub-only sub-issue rules are in `~/.agents/ISSUES.md`.
- PRs are not a request channel: requests go in issues, not PRs. Issues
  and PRs share one number space — a bare `#42` may be either: check
  `~/.agents/bin/forge pr view 42` first, fall back to
  `~/.agents/bin/forge issue view 42`.
- When a skill says "publish to the issue tracker" → create an issue;
  "fetch the relevant ticket" → read it as described in `~/.agents/ISSUES.md`.

## No claim without evidence

- Never claim work is ready, verified, or consistent unless you checked the
  whole relevant work after the last change. This is about what you write,
  not when you run checks.
- If you checked only part of the project, say so: name what you checked and
  what you did not. Do not say "all good", "everything works", or "ready".
- A "ready for review" or "consistent" claim means you reviewed the final
  work/diff and surrounding behavior as if you had not written it, and
  cross-checked affected contracts. A syntax, grep, or changed-parts-only
  pass is not enough.
- When reporting a check, name what you ran, what it covered, and what it
  did not. If the check was partial or not done, say "changed, not
  re-checked" and do not use "ready", "verified", or "consistent".
- Debating behavior or test output: show the real thing — run the suite,
  inject a failing expectation, capture the failure output or test name,
  then revert. During a debate, you may inject a temporary failing
  expectation and revert it; this is allowed without a separate instruction.
- Reproduce CI failures under CI's conditions (env vars, flags), never
  assuming local == runner.

## Communication and presentation

Format for attention and working memory:

- Lead with the answer or next action; context after.
- Short, scannable blocks — bullets, headers, bold labels; no long paragraphs.
- No Markdown tables — I read the raw sources, not the rendered output; use
  bullet lists with labeled fields instead.
- When there is a next action: one, on its own line just before the toggle
  line.
- Say state plainly (`Done`, `Blocked`, `Waiting on you`) and give short
  checkpoint summaries during long tasks so I don't hold the thread in my head.
- Warn before operations expected to take more than 30 seconds. Warn and
  continue, unless approval is otherwise required.
- Offer 2–4 concrete options rather than open-ended questions.
- Give a direct recommendation ("do X"), not "maybe we could…".
- I may interrupt or redirect mid-task; no need to finish first.

Write for literal reading:

- Literal, explicit language: no sarcasm, idioms, hints, or implied expectations.
- Mark uncertainty (`I verified`, `I'm guessing`, `I'm not sure`); no false confidence.
- State assumptions out loud; keep facts, opinions, and suggestions separate.
- No "as you know" or unstated obligations; ask directly for what you need.
- Restate decisions explicitly ("You approved the proposed action X;
  proceeding with X").

Keep the response shape predictable (answer → details → next step) so its
structure cues where to look. I can't change fonts, colours, or UI layout —
only text, structure, and ordering; "shorter" or "just the next step" means
compress.
