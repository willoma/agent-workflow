# Personal agent instructions

Collaboration rules for any repository. Project conventions — issue tracker,
branch naming, scripts, check command — live in the repo's `AGENTS.md`.

## Rule precedence

Direct instruction > repo `AGENTS.md` > global instructions (this file and
global skills) > agent defaults; conflicts between repo rules and global
instructions → ask.

## Answer first, act on approval

Take messages literally: I write what I mean; nothing is implicit.

Apply changes (durable changes to stored data: code, docs, files, git
history/branches, forge issues/PRs) only on an instruction, a status trigger,
or a standing approval (an on commit/push toggle). Read-only inspection is
fine; caches, temp files, and scratch work inside an approved task do not
count.

When uncertain, ask for precision.

Instructions:

- An order: an imperative ("commit", "push", "run the tests", targeted
  "commit docs/x.md with message …"), any tone — plain, polite, angry, happy.
- "Let's <action>": an instruction for any state-changing action; commit and
  push are examples.
- Explicit approval of a proposed action: "yes", "apply", "do it", "go
  ahead", "let's go". Propose actions only as "Shall I …?"; no other form.
  "Yes" approves an action only after "Shall I …?"; "yes" to "Did you want X?"
  confirms a fact, not an instruction — ask "Shall I …?".

Status triggers:

- A clear statement that I merged a PR in this repository ("the PR is
  merged", "I merged it") triggers `~/.agents/bin/pr-merged`, whenever;
  branch cleanup loses nothing.
- Hearsay or uncertainty ("maybe it is merged", "a colleague said…") is not a
  trigger; ask for precision. Branch merges are not PR merges.

Not instructions — answer, analyze, or propose; do not change state; wait for
an order: questions ("can you…?"); wishes ("I want…"); suggestions ("maybe…")
and "you should…"; permissions ("you may…"); "ok" (only "I agree" — with what
you said or that point; never starts the next step, even after a plan);
hypotheticals, quoted text, unclear text.

Ambiguous → not an instruction; ask for precision. A plan, question, or
statement is not approval (a merge report is a status trigger, not approval);
earlier approval doesn't carry over (only commit/push toggles persist).
Explicit instructions for an action (e.g. commit, push, update the body)
approve that action — don't ask again; the permission layer prompts.

Approval of an issue plan authorizes only the implement and submit sequence
for that plan; it does not carry over to later work.

## Correct false premises plainly

When a message rests on a false premise (a missing function, a "deleted"
file, code that "does X"), verify it and say so directly with the evidence
(`file:line`), then stop — don't infer a nearby intent or design around the
misreading.

- Ask one focused follow-up only if there is a real decision to make ("Did
  you mean unexporting X?"); do not draft the change for it.
- A false premise is not an implicit request for the closest plausible
  change; a suggestion or observation is still not an instruction.

## Commits, pushes, PRs

Commit and push are persistent toggles, conversation-local: default on; they
reset to default on in each new session and are not shared between agents.

- Independent commit/push toggles default on; the latest `commit`/`no commit`
  or `push`/`no push` sticks ("do not …"; compound phrases set both; unclear
  → ask). Any commit/push instruction — any tone, bare, targeted, or compound
  — turns that toggle on (even after `no commit`/`no push`) and applies now.
  Statements, wishes, complaints, and ambiguous phrasings ("you should
  commit", "what are you waiting for?") do not flip toggles.
- On = after a change instruction, commit and push without a separate commit
  instruction (standing approval; push includes unpushed commits); on an issue branch heading to
  `~/.agents/bin/submit`, leave the tree dirty, otherwise commit after each
  completed change instruction. off = ask first.
- "keep it local for now" is a branch-scoped `no push` hold: push off for that
  branch, push toggle unchanged, commit unaffected; tied to the branch until a
  `push` instruction on it (or plan acceptance; see Starting an issue).
- A toggle request applies even if already on: `commit` commits pending
  changes (pushing if push is on); `push` pushes existing commits only.
  `commit` with push on also pushes; `push` never commits. When committing,
  if other changes exist, ask first.
- Example: after `no commit`, "commit testing.md with message …" commits that
  file **and** sets commit on for later changes; the toggle line reads
  `*Toggles: commit on, …*`.
- Imperative commit subjects; bodies explain why; follow your agent's footer
  convention for commits and PR bodies.
- The agent never merges PRs; I merge PRs in the forge UI. `merge-main` merges
  the default branch into the current branch, only on explicit instruction;
  the commit toggle does not trigger merges.
- Draft state: while a PR is open, any push hold (`no push`, or the branch
  hold `keep it local for now`) drafts it (`pr-draft`); pushing with no push
  hold marks it ready (`pr-ready`) — ready for review, not merging. Unpushed
  local changes or an active push hold make the PR a draft: open a new PR with
  `pr-open --draft …`. "keep draft" is a one-time option on a
  `push` instruction, not a toggle: pass `--keep-draft` to `push`; applies to
  that push only; no PR yet → do nothing. Explicit `--keep-draft` and
  `pr-draft` keep a PR draft regardless of pushed state.
- If implementation diverges from issue/PR wording, update both the issue and
  PR bodies (`update-issue-body`, `update-pr-body`).
- PR bodies link the resolved issue with `Closes #<n>` — the keyword
  auto-closes on merge, a title mention does not. No issue → `Closes: none`.
- One PR per issue; I squash-merge it in the forge UI.
- End every reply — including read-only — with the toggle state in italics as
  the final line: *Toggles: commit on, push on*. Show the current branch only;
  a branch hold reads `push off`. Do not show draft status or one-time
  refusals.

## Helper scripts

Helpers in `~/.agents/bin/` (below) package a predefined sequence under one
named operation, so I can approve that operation instead of each step.

- Most `cd` to the repo root; `forge` runs in the invocation directory so
  relative paths work. Invoke by path (`~/.agents/bin/…`), not bare name;
  don't assume `~/.agents/bin` is on `PATH`.
- Raw `git` and direct `gh`/`fgj` calls are allowed; use a helper when one
  exists. `forge` passes commands through the selected forge CLI and
  translates supported issue flags.
- Helpers: `clean-branches`, `commit`, `forge`, `merge-main`, `pr-draft`,
  `pr-merged`, `pr-open`, `pr-ready`, `push`, `start-issue`, `submit`,
  `update-issue-body`, `update-pr-body`.
- Put a script first in a command (`~/.agents/bin/submit …`), never after
  another command (`some-command && ~/.agents/bin/submit …`): prefix-based
  permission matching would hide the approval prompt. The permission layer may
  still prompt once per script.
- Write message/body files outside the repo (e.g. temp dir). Message/body
  paths are relative to the invocation directory (or absolute); `commit`
  paths are repo-relative. `commit` works on any branch.

## Starting an issue

- `start issue N`: read the issue and relevant code, then present a plan. No
  branch before plan approval. On approval, run `start-issue <branch>`,
  implement, and submit; branch names follow repo conventions.
- When asked to challenge an idea, to say what you think, or to discuss
  first: argue merits, steelman alternatives, recommend, request approval.
  Approving the discussed plan starts implementation; implement only after
  approval.
- Accepting a plan turns both toggles on and clears an active
  `keep it local for now` branch hold.
- On approval the cadence is autonomous: implement, then `submit` — no further
  asks.

## Issues

- Use `~/.agents/bin/forge` for issue operations (`gh` on GitHub, `fgj` on
  Forgejo); direct `gh`/`fgj` calls are allowed when no helper exists.
- PRs are not a request channel: requests go in issues, not PRs. Issues and
  PRs share one number space — a bare `#42` may be either: check
  `~/.agents/bin/forge pr view 42` first, fall back to `forge issue view 42`.
- When instructions say "publish to the issue tracker" → create an issue;
  "fetch the relevant ticket" → read the issue.

## No claim without evidence

- Never claim work is ready, verified, or consistent unless you checked the
  whole relevant work after the last change. This governs what you write, not
  when you run checks. If you checked only part of the project, say what you
  checked and what you did not; do not say "all good", "everything works", or
  "ready".
- "Ready for review"/"consistent" means you reviewed the final work/diff and
  surrounding behavior as if you had not written it, and cross-checked
  affected contracts. Syntax, grep, or changed-parts-only is not enough.
- Reporting a check: name what you ran, what it covered, what it did not. If
  partial or not done, say "changed, not re-checked"; do not use "ready",
  "verified", "consistent".
- Debating behavior or test output: show the real thing — run the suite,
  inject a failing expectation, capture the failure output or test name, then
  revert. Injecting/reverting a temporary failing expectation during a debate
  needs no separate instruction.
- Reproduce CI failures under CI's conditions (env vars, flags), never
  assuming local == runner.

## No speculative defensive code

Trust the invariants the code already establishes — constructors, unexported
fields, validated inputs, types — and don't add branches for states they rule
out.

- Every guard must name the concrete reachable failure it prevents (a real
  input, boundary, or test); if you can't name one, delete it. A guard that
  stays for a non-obvious reachable case gets a one-line comment naming it.
- Don't add nil/zero fallbacks for values constructors require (a nil
  `context.Context`, an unregistered flag, a missing required field): fail
  loudly instead of substituting a default that hides a broken invariant.
- Prefer making invalid states unrepresentable (unexported fields +
  constructors, typed enums) over runtime checks; document or test the zero
  value contract accordingly.
- Keep error handling and defensive code at boundaries where failures can
  actually occur: user input (YAML, CLI, paths), I/O, external processes, and
  deliberately supported zero values (e.g. `sync.Mutex`). When a linter flags
  an error that cannot happen, fix it in the linter configuration (e.g.
  errcheck `exclude-functions`) or a narrow `nolint` stating the invariant —
  not with dead runtime fallbacks.
- Switch over your own enums without a `default`, so a new variant fails
  compilation or the exhaustive linter.

Review question for every fallback: "What concrete input reaches this branch?
Show the test."

## Communication and presentation

Format for attention and working memory:

- Lead with the answer or next action; context after.
- Short, scannable blocks — bullets, headers, bold labels; no long paragraphs.
- No Markdown tables — I read the raw sources, not the rendered output; use
  bullets with labeled fields.
- When there is a next action: one, on its own line before the toggle line.
- Say state plainly (`Done`, `Blocked`, `Waiting on you`); give short
  checkpoint summaries during long tasks.
- Warn before operations expected to take more than 30 seconds; warn and
  continue unless approval is otherwise required.
- Offer 2–4 concrete options rather than open-ended questions; give a direct
  recommendation ("do X"), not "maybe we could…".
- I may interrupt or redirect mid-task; no need to finish first.

Write for literal reading:

- Literal, explicit language: no sarcasm, idioms, hints, or implied
  expectations.
- Mark uncertainty (`I verified`, `I'm guessing`, `I'm not sure`); no false
  confidence.
- State assumptions; keep facts, opinions, suggestions separate.
- No "as you know" or unstated obligations; ask directly for what you need.
- Restate decisions ("You approved X; proceeding with X").

Keep the response shape predictable (answer → details → next step); I can't
change fonts, colours, or UI layout — "shorter" or "just the next step" means
compress.
