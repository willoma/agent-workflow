#!/bin/sh
# Fixture tests for the agent-workflow helpers. POSIX sh.
set -eu

repo_dir=$(CDPATH= cd -P "$(dirname "$0")" && pwd)
bin=$repo_dir/skills/willoma-issue-workflow/scripts
tmp=${TMPDIR:-/tmp}/agent-workflow-test.$$
mkdir -p "$tmp"
trap 'rm -rf "$tmp"' EXIT HUP INT TERM

fail() {
	echo "FAIL: $*" >&2
	exit 1
}
pass() {
	echo "ok: $*"
}

# 1. Syntax checks.
for f in "$bin"/* "$repo_dir/install.sh" "$repo_dir/test.sh"; do
	[ -f "$f" ] || continue
	sh -n "$f" || fail "syntax: $f"
done
pass "syntax"

# 2. URL and host parsing.
check_url() {
	url=$1
	want_host=$2
	want_base=$3
	got_host=$(script_dir=$bin; . "$bin/lib.sh"; forge_remote_host "$url")
	got_base=$(script_dir=$bin; . "$bin/lib.sh"; forge_api_base "$url")
	[ "$got_host" = "$want_host" ] || fail "host for $url: got '$got_host', want '$want_host'"
	[ "$got_base" = "$want_base" ] || fail "base for $url: got '$got_base', want '$want_base'"
}
check_url 'https://github.com/o/r' 'github.com' 'https://github.com'
check_url 'git@github.com:o/r.git' 'github.com' 'https://github.com'
check_url 'https://[::1]:8443/o/r' '[::1]' 'https://[::1]:8443'
check_url 'ssh://git@[::1]:22/o/r' '[::1]' 'https://[::1]'
check_url 'ssh://git@host:2222/o/r' 'host' 'https://host'
check_url 'git://host/o/r' 'host' 'https://host'
check_url 'https://GitHub.COM./o/r' 'github.com' 'https://github.com'
check_url 'https://www.github.com/o/r' 'github.com' 'https://github.com'
pass "url parsing"

# Fake forge CLIs.
mkdir -p "$tmp/fakebin"
cat > "$tmp/fakebin/gh" <<'EOF'
#!/bin/sh
printf 'gh %s\n' "$*" >> "$FAKE_LOG"
case "$*" in
  "repo view --json nameWithOwner --jq .nameWithOwner") cat "$FAKE_DIR/nwo.txt" ;;
  "pr list --state closed "*) cat "$FAKE_DIR/closed.tsv" ;;
  "pr list --state open "*) cat "$FAKE_DIR/open.txt" ;;
  "pr list --head "*)
    case "$*" in
      *"--state open --json number --jq length")
        if [ "${FAKE_PR_ERROR:-0}" = 1 ]; then
          printf 'auth failed\n' >&2
          exit 1
        fi
        case "$*" in
          *"--head open-branch "*) printf '1\n' ;;
          *) printf '%s\n' "${FAKE_PR_COUNT:-0}" ;;
        esac
        ;;
      *"--json number,state,mergedAt --jq "*)
        branch=''
        prev=''
        for a in "$@"; do
          if [ "$prev" = "--head" ]; then
            branch=$a
          fi
          prev=$a
        done
        if [ -f "$FAKE_DIR/pr_states.tsv" ]; then
          awk -F '\t' -v b="$branch" '$1 == b { print $2 "\t" $3 "\t" $4 }' "$FAKE_DIR/pr_states.tsv"
        fi
        ;;
      *) : ;;
    esac
    ;;
  "pr view --json isDraft --jq .isDraft") printf '%s\n' "${FAKE_IS_DRAFT:-false}" ;;
  "auth status --hostname "*)
    if [ "${FAKE_GH_AUTH:-0}" = 1 ]; then
      exit 0
    fi
    printf 'You are not logged into any GitHub hosts.\n' >&2
    exit 1
    ;;
  "auth status"*) exit 1 ;;
  "issue create "*)
    prev=''
    for a in "$@"; do
      if [ "$prev" = "-F" ] || [ "$prev" = "--body-file" ]; then
        if [ "$a" != "-" ] && [ ! -f "$a" ]; then
          printf 'missing body file: %s\n' "$a" >&2
          exit 1
        fi
      fi
      case "$a" in
        --body-file=*)
          v=${a#*=}
          if [ "$v" != "-" ] && [ ! -f "$v" ]; then
            printf 'missing body file: %s\n' "$v" >&2
            exit 1
          fi
          ;;
      esac
      prev=$a
    done
    ;;
  *) : ;;
esac
EOF
cat > "$tmp/fakebin/fgj" <<'EOF'
#!/bin/sh
printf 'fgj %s\n' "$*" >> "$FAKE_LOG"
case "$*" in
  "repo view --json nameWithOwner --jq .nameWithOwner") cat "$FAKE_DIR/nwo.txt" ;;
  "auth status") cat "$FAKE_DIR/auth.txt" ;;
  "issue create "*) printf 'Issue created: #12\n' ;;
  "pr list --state all "*)
    if [ -f "$FAKE_DIR/fgj_pr_states.tsv" ]; then
      cat "$FAKE_DIR/fgj_pr_states.tsv"
    fi
    ;;
  "pr view 1 --json isDraft --jq .isDraft") cat "$FAKE_DIR/pr_draft" ;;
  "pr view 1 --json title --jq .title") cat "$FAKE_DIR/pr_title" ;;
  "pr edit 1 --title "*)
    shift 4
    t=$*
    printf '%s\n' "$t" > "$FAKE_DIR/pr_title"
    lower=$(printf '%s' "$t" | tr '[:upper:]' '[:lower:]')
    draft=false
    oldifs=$IFS
    IFS=,
    for p in ${FAKE_WIP:-WIP:,[WIP]}; do
      lp=$(printf '%s' "$p" | tr '[:upper:]' '[:lower:]')
      case "$lower" in
        "$lp"*) draft=true ;;
      esac
    done
    IFS=$oldifs
    printf '%s\n' "$draft" > "$FAKE_DIR/pr_draft"
    ;;
  *) : ;;
esac
EOF
cat > "$tmp/fakebin/skills-manager-cli" <<'EOF'
#!/bin/sh
printf 'skills-manager-cli %s\n' "$*" >> "$FAKE_LOG"
case "$1 $2" in
  "skills install")
    case "$3" in
      *"${FAKE_SM_CONFLICT:-none}"*)
        printf '{"ok":false,"code":"TARGET_CONFLICT","message":"conflict","details":{"conflicts":[{"path":"%s/SKILL.md","reason":"not ours"}]}}\n' "$3" >&2
        exit 1
        ;;
    esac
    exit 0
    ;;
  "skills update")
    case "$3" in
      *"${FAKE_SM_UPDATE_FAIL:-none}"*)
        printf '{"ok":false,"code":"UPDATE_FAILED","message":"update failed"}\n' >&2
        exit 1
        ;;
    esac
    exit 0
    ;;
  "skills show")
    if [ "${FAKE_SM_EXISTING:-0}" = 1 ] || [ "$3" = "${FAKE_SM_EXISTING:-}" ]; then
      if [ "${FAKE_SM_SAME_SOURCE:-0}" = 1 ]; then
        printf '{"name":"%s","source_ref":"https://github.com/willoma/agent-workflow/tree/main/skills/%s"}\n' "$3" "$3"
      else
        printf '{"name":"%s","source_ref":"https://github.com/willoma/agent-workflow"}\n' "$3"
      fi
      exit 0
    fi
    printf '{"ok":false,"code":"SKILL_NOT_FOUND","message":"not found"}\n' >&2
    exit 1
    ;;
  "skills set-source")
    case "$5" in
      *"${FAKE_SM_SETSOURCE_FAIL:-none}"*)
        printf '{"ok":false,"code":"SET_SOURCE_FAILED","message":"set source failed"}\n' >&2
        exit 1
        ;;
    esac
    exit 0
    ;;
  *) exit 0 ;;
esac
EOF
chmod +x "$tmp/fakebin/gh" "$tmp/fakebin/fgj" "$tmp/fakebin/skills-manager-cli"

# Git fixture with a bare origin.
mkdir -p "$tmp/remote.git"
git init -q --bare "$tmp/remote.git"
git clone -q "$tmp/remote.git" "$tmp/repo"
git -C "$tmp/repo" config user.email test@example.com
git -C "$tmp/repo" config user.name Test
cd "$tmp/repo"
git switch -qc main
printf 'base\n' > base.txt
git add base.txt
git commit -qm init
git push -qu origin main

# 3. clean-branches safety.
git switch -qc merged-ok main
printf 'ok\n' > ok.txt
git add ok.txt
git commit -qm ok
git push -qu origin merged-ok
sha_ok=$(git rev-parse merged-ok)

git switch -qc fork-branch main
printf 'fork\n' > fork.txt
git add fork.txt
git commit -qm fork
git push -qu origin fork-branch
sha_fork=$(git rev-parse fork-branch)

git switch -qc stale-tip main
printf 'stale\n' > stale.txt
git add stale.txt
git commit -qm stale
git push -qu origin stale-tip
sha_stale_old=$(git rev-parse stale-tip)
printf 'more\n' > more.txt
git add more.txt
git commit -qm more

git switch -qc open-branch main
printf 'open\n' > open.txt
git add open.txt
git commit -qm open
git push -qu origin open-branch
sha_open=$(git rev-parse open-branch)

git switch -q main

mkdir -p "$tmp/fakedata"
printf 'owner/repo\n' > "$tmp/fakedata/nwo.txt"
printf 'merged-ok\towner\t%s\nfork-branch\tother\t%s\nstale-tip\towner\t%s\nopen-branch\towner\t%s\n' \
	"$sha_ok" "$sha_fork" "$sha_stale_old" "$sha_open" > "$tmp/fakedata/closed.tsv"
printf 'open-branch\n' > "$tmp/fakedata/open.txt"
printf 'Authenticated instances:\n  • 127.0.0.1:18082 (user: alice, api_protocol: http)\n' > "$tmp/fakedata/auth.txt"
FAKE_DIR="$tmp/fakedata"
FAKE_LOG="$tmp/calls.log"
export FAKE_DIR FAKE_LOG
: > "$FAKE_LOG"

PATH="$tmp/fakebin:$PATH" AGENT_FORGE=github "$bin/clean-branches" >/dev/null
git show-ref --verify --quiet refs/heads/merged-ok && fail "clean-branches kept merged-ok"
git show-ref --verify --quiet refs/heads/fork-branch || fail "clean-branches deleted fork-branch"
git show-ref --verify --quiet refs/heads/stale-tip || fail "clean-branches deleted stale-tip"
git show-ref --verify --quiet refs/heads/open-branch || fail "clean-branches deleted open-branch"
if git ls-remote --exit-code --heads origin merged-ok >/dev/null 2>&1; then
	fail "clean-branches kept remote merged-ok"
fi
pass "clean-branches safety"

# 3b. pr-merged verifies the current branch PR is merged.
git switch -qc pr-merged-open main
printf 'open\n' > pm-open.txt
git add pm-open.txt
git commit -qm pm-open
git push -qu origin pr-merged-open

git switch -qc pr-merged-none main
printf 'none\n' > pm-none.txt
git add pm-none.txt
git commit -qm pm-none
git push -qu origin pr-merged-none

git switch -qc pr-merged-closed main
printf 'closed\n' > pm-closed.txt
git add pm-closed.txt
git commit -qm pm-closed
git push -qu origin pr-merged-closed

git switch -qc pr-merged-ok main
printf 'merged\n' > pm-merged.txt
git add pm-merged.txt
git commit -qm pm-merged
git push -qu origin pr-merged-ok
sha_pm_ok=$(git rev-parse pr-merged-ok)
printf 'pr-merged-ok\towner\t%s\n' "$sha_pm_ok" >> "$tmp/fakedata/closed.tsv"
printf 'pr-merged-open\t105\tOPEN\t\npr-merged-closed\t106\tCLOSED\t\npr-merged-ok\t107\tMERGED\t2026-01-01T00:00:00Z\n' > "$tmp/fakedata/pr_states.tsv"

git switch -q pr-merged-open
if PATH="$tmp/fakebin:$PATH" AGENT_FORGE=github "$bin/pr-merged" >/dev/null 2>"$tmp/pm.err"; then
	fail "pr-merged accepted an open PR"
fi
grep -q "branch 'pr-merged-open' has no merged PR (PR #105 is open)" "$tmp/pm.err" ||
	fail "pr-merged open PR message: $(cat "$tmp/pm.err")"
[ "$(git symbolic-ref --short HEAD)" = pr-merged-open ] || fail "pr-merged switched branches on open PR"
git show-ref --verify --quiet refs/heads/pr-merged-ok || fail "pr-merged cleaned branches on open PR"

git switch -q pr-merged-none
if PATH="$tmp/fakebin:$PATH" AGENT_FORGE=github "$bin/pr-merged" >/dev/null 2>"$tmp/pm.err"; then
	fail "pr-merged accepted a branch without a PR"
fi
grep -q "branch 'pr-merged-none' has no merged PR (no PR)" "$tmp/pm.err" ||
	fail "pr-merged no-PR message: $(cat "$tmp/pm.err")"
[ "$(git symbolic-ref --short HEAD)" = pr-merged-none ] || fail "pr-merged switched branches without a PR"

git switch -q pr-merged-closed
if PATH="$tmp/fakebin:$PATH" AGENT_FORGE=github "$bin/pr-merged" >/dev/null 2>"$tmp/pm.err"; then
	fail "pr-merged accepted a closed unmerged PR"
fi
grep -q "branch 'pr-merged-closed' has no merged PR (PR #106 is closed without merging)" "$tmp/pm.err" ||
	fail "pr-merged closed PR message: $(cat "$tmp/pm.err")"
[ "$(git symbolic-ref --short HEAD)" = pr-merged-closed ] || fail "pr-merged switched branches on closed PR"

git switch -q pr-merged-open
printf '105\tpr-merged-open\topen\t\n106\tpr-merged-closed\tclosed\t\n107\tpr-merged-ok\tclosed\t2026-01-01T00:00:00Z\n' > "$tmp/fakedata/fgj_pr_states.tsv"
if PATH="$tmp/fakebin:$PATH" AGENT_FORGE=forgejo "$bin/pr-merged" >/dev/null 2>"$tmp/pm-fgj.err"; then
	fail "pr-merged (forgejo) accepted an open PR"
fi
grep -q "branch 'pr-merged-open' has no merged PR (PR #105 is open)" "$tmp/pm-fgj.err" ||
	fail "pr-merged (forgejo) open PR message: $(cat "$tmp/pm-fgj.err")"

git switch -q pr-merged-ok
PATH="$tmp/fakebin:$PATH" AGENT_FORGE=github "$bin/pr-merged" >/dev/null
[ "$(git symbolic-ref --short HEAD)" = main ] || fail "pr-merged did not switch to the default branch"
git show-ref --verify --quiet refs/heads/pr-merged-ok && fail "pr-merged did not clean the merged branch"
pass "pr-merged verification"

# 4. submit: dirty tree, clean already-pushed, nothing to submit.
git switch -qc 42-test main
printf 'change\n' > change.txt
printf 'message\n' > "$tmp/msg.txt"
printf 'Closes #42\n' > "$tmp/body42.txt"
: > "$FAKE_LOG"
PATH="$tmp/fakebin:$PATH" AGENT_FORGE=github "$bin/submit" 42 "Fix thing" "$tmp/msg.txt" "$tmp/body42.txt" >/dev/null
[ "$(git log -1 --pretty=%s)" = "message" ] || fail "submit did not commit"
grep -q 'gh pr create -t Fix thing -F' "$FAKE_LOG" || fail "submit did not open PR"
git ls-remote --exit-code --heads origin 42-test >/dev/null 2>&1 || fail "submit did not push"

: > "$FAKE_LOG"
PATH="$tmp/fakebin:$PATH" AGENT_FORGE=github "$bin/submit" 42 "Fix thing" "$tmp/msg.txt" "$tmp/body42.txt" >/dev/null
grep -q 'gh pr create -t Fix thing -F' "$FAKE_LOG" || fail "submit failed on already-pushed branch"
pass "submit cases"

git switch -qc empty-branch main
printf 'Closes #43\n' > "$tmp/body43.txt"
if PATH="$tmp/fakebin:$PATH" AGENT_FORGE=github "$bin/submit" 43 "T" "$tmp/msg.txt" "$tmp/body43.txt" >/dev/null 2>&1; then
	fail "submit accepted an empty branch"
fi
pass "submit refuses nothing to submit"

# 4b. submit with paths refuses partial coverage before committing.
git switch -qc 45-paths main
printf 'a\n' > a.txt
printf 'b\n' > b.txt
printf 'Closes #45\n' > "$tmp/body45.txt"
before=$(git rev-list --count HEAD)
if PATH="$tmp/fakebin:$PATH" AGENT_FORGE=github "$bin/submit" 45 "T" "$tmp/msg.txt" "$tmp/body45.txt" a.txt >/dev/null 2>&1; then
	fail "submit accepted partial path coverage"
fi
[ "$(git rev-list --count HEAD)" = "$before" ] || fail "submit created a commit despite other changes"
: > "$FAKE_LOG"
PATH="$tmp/fakebin:$PATH" AGENT_FORGE=github "$bin/submit" 45 "T" "$tmp/msg.txt" "$tmp/body45.txt" a.txt b.txt >/dev/null
grep -q 'gh pr create -t T -F' "$FAKE_LOG" || fail "submit did not open PR with full path coverage"

git switch -qc 47-forms main
mkdir -p dir
printf 'c\n' > c.txt
printf 'd\n' > dir/file.txt
printf 'Closes #47\n' > "$tmp/body47.txt"
: > "$FAKE_LOG"
PATH="$tmp/fakebin:$PATH" AGENT_FORGE=github "$bin/submit" 47 "T" "$tmp/msg.txt" "$tmp/body47.txt" ./c.txt dir/ >/dev/null
grep -q 'gh pr create -t T -F' "$FAKE_LOG" || fail "submit rejected normalized path forms"

git switch -qc 48-dot main
printf 'e\n' > e.txt
printf 'Closes #48\n' > "$tmp/body48.txt"
: > "$FAKE_LOG"
PATH="$tmp/fakebin:$PATH" AGENT_FORGE=github "$bin/submit" 48 "T" "$tmp/msg.txt" "$tmp/body48.txt" . >/dev/null
grep -q 'gh pr create -t T -F' "$FAKE_LOG" || fail "submit rejected '.' as the whole tree"
pass "submit path preflight"

# 5. pr-open checks.
git switch -qc unpushed main
printf 'x\n' > x.txt
git add x.txt
git commit -qm x
printf 'Closes #44\n' > "$tmp/body44.txt"
if PATH="$tmp/fakebin:$PATH" AGENT_FORGE=github "$bin/pr-open" 44 "T" "$tmp/body44.txt" >/dev/null 2>&1; then
	fail "pr-open accepted an unpushed branch"
fi
git push -qu origin unpushed
printf 'no close keyword\n' > "$tmp/noclose.txt"
if PATH="$tmp/fakebin:$PATH" AGENT_FORGE=github "$bin/pr-open" 44 "T" "$tmp/noclose.txt" >/dev/null 2>&1; then
	fail "pr-open accepted a body without Closes"
fi

git switch -qc 46-stale main
printf 'one\n' > one.txt
git add one.txt
git commit -qm one
git push -qu origin 46-stale
printf 'two\n' > two.txt
git add two.txt
git commit -qm two
printf 'Closes #46\n' > "$tmp/body46.txt"
if PATH="$tmp/fakebin:$PATH" AGENT_FORGE=github "$bin/pr-open" 46 "T" "$tmp/body46.txt" >/dev/null 2>&1; then
	fail "pr-open accepted a stale remote branch"
fi
git remote set-url origin "$tmp/nonexistent.git"
if PATH="$tmp/fakebin:$PATH" AGENT_FORGE=github "$bin/pr-open" 46 "T" "$tmp/body46.txt" >/dev/null 2>"$tmp/pr.err"; then
	fail "pr-open succeeded with unreachable origin"
fi
grep -q 'could not query origin' "$tmp/pr.err" || fail "pr-open masked ls-remote failure"
git remote set-url origin "$tmp/remote.git"
pass "pr-open checks"

# 6. push draft handling.
: > "$FAKE_LOG"
FAKE_PR_COUNT=1 FAKE_IS_DRAFT=true PATH="$tmp/fakebin:$PATH" AGENT_FORGE=github "$bin/push" >/dev/null
grep -q 'gh pr ready' "$FAKE_LOG" || fail "push did not mark the draft ready"
: > "$FAKE_LOG"
FAKE_PR_COUNT=1 FAKE_IS_DRAFT=true PATH="$tmp/fakebin:$PATH" AGENT_FORGE=github "$bin/push" --keep-draft >/dev/null
if grep -q 'gh pr ready' "$FAKE_LOG"; then
	fail "push --keep-draft marked the draft ready"
fi
: > "$FAKE_LOG"
FAKE_PR_ERROR=1 PATH="$tmp/fakebin:$PATH" AGENT_FORGE=github "$bin/push" 2>"$tmp/push.err" >/dev/null
grep -q 'could not check for an open PR' "$tmp/push.err" || fail "push did not warn on PR lookup error"
pass "push draft handling"

# 7. Forgejo flag translation.
: > "$FAKE_LOG"
PATH="$tmp/fakebin:$PATH" AGENT_FORGE=forgejo "$bin/forge" issue edit 5 --add-label bug --add-blocked-by 6 >/dev/null
grep -q 'fgj issue edit 5 --add-label bug' "$FAKE_LOG" || fail "forge edit passthrough"
grep -q 'fgj api repos/owner/repo/issues/5/dependencies -F index=6 -F owner=owner -F repo=repo' "$FAKE_LOG" ||
	fail "forge edit dependency translation"

: > "$FAKE_LOG"
PATH="$tmp/fakebin:$PATH" AGENT_FORGE=forgejo "$bin/forge" issue create --title T --blocked-by 7,8 >/dev/null
grep -q 'fgj issue create -t T' "$FAKE_LOG" || fail "forge create passthrough"
grep -q 'fgj api repos/owner/repo/issues/12/dependencies -F index=7 -F owner=owner -F repo=repo' "$FAKE_LOG" ||
	fail "forge create dependency 7"
grep -q 'fgj api repos/owner/repo/issues/12/dependencies -F index=8 -F owner=owner -F repo=repo' "$FAKE_LOG" ||
	fail "forge create dependency 8"

if PATH="$tmp/fakebin:$PATH" AGENT_FORGE=forgejo "$bin/forge" issue edit 5 --add-sub-issue 9 >/dev/null 2>&1; then
	fail "forge accepted --add-sub-issue on Forgejo"
fi
if PATH="$tmp/fakebin:$PATH" AGENT_FORGE=forgejo "$bin/forge" issue edit 5 --bogus x >/dev/null 2>&1; then
	fail "forge accepted an unsupported flag on Forgejo"
fi

mkdir -p "$tmp/repo/sub"
printf 'body\n' > "$tmp/repo/sub/rel.txt"
: > "$FAKE_LOG"
(cd "$tmp/repo/sub" && PATH="$tmp/fakebin:$PATH" AGENT_FORGE=forgejo "$bin/forge" issue create --title T --body-file rel.txt >/dev/null)
grep -q "fgj issue create -t T -F $tmp/repo/sub/rel.txt" "$FAKE_LOG" ||
	fail "forge resolved --body-file from the wrong directory"
: > "$FAKE_LOG"
(cd "$tmp/repo/sub" && PATH="$tmp/fakebin:$PATH" AGENT_FORGE=github "$bin/forge" issue create --title T --body-file rel.txt >/dev/null)
grep -q 'gh issue create --title T --body-file rel.txt' "$FAKE_LOG" ||
	fail "forge GitHub path did not resolve --body-file from the invocation directory"

if (cd "$tmp" && PATH="$tmp/fakebin:$PATH" "$bin/forge" issue view 1) >/dev/null 2>"$tmp/forge.err"; then
	fail "forge succeeded outside a git repository"
fi
grep -q 'not inside a git repository' "$tmp/forge.err" || fail "forge unclear error outside a git repository"
pass "forge flag translation"

# 7b. Forgejo draft/ready with configurable prefixes.
mkdir -p "$tmp/wip"
printf 'Fix\n' > "$tmp/wip/pr_title"
printf 'false\n' > "$tmp/wip/pr_draft"
FAKE_DIR="$tmp/wip" FAKE_WIP='WIP:,[WIP]' PATH="$tmp/fakebin:$PATH" AGENT_FORGE=forgejo "$bin/pr-draft" 1 >/dev/null
[ "$(cat "$tmp/wip/pr_title")" = "WIP: Fix" ] || fail "forgejo draft title: $(cat "$tmp/wip/pr_title")"
[ "$(cat "$tmp/wip/pr_draft")" = "true" ] || fail "forgejo draft state not set"
FAKE_DIR="$tmp/wip" FAKE_WIP='WIP:,[WIP]' PATH="$tmp/fakebin:$PATH" AGENT_FORGE=forgejo "$bin/pr-ready" 1 >/dev/null
[ "$(cat "$tmp/wip/pr_title")" = "Fix" ] || fail "forgejo ready title: $(cat "$tmp/wip/pr_title")"
[ "$(cat "$tmp/wip/pr_draft")" = "false" ] || fail "forgejo ready state not cleared"

git config agent-workflow.wip-prefixes 'DRAFT:,[DRAFT]'
printf 'Fix\n' > "$tmp/wip/pr_title"
printf 'false\n' > "$tmp/wip/pr_draft"
FAKE_DIR="$tmp/wip" FAKE_WIP='DRAFT:,[DRAFT]' PATH="$tmp/fakebin:$PATH" AGENT_FORGE=forgejo "$bin/pr-draft" 1 >/dev/null
[ "$(cat "$tmp/wip/pr_title")" = "DRAFT: Fix" ] || fail "custom prefix draft title: $(cat "$tmp/wip/pr_title")"
FAKE_DIR="$tmp/wip" FAKE_WIP='DRAFT:,[DRAFT]' PATH="$tmp/fakebin:$PATH" AGENT_FORGE=forgejo "$bin/pr-ready" 1 >/dev/null
[ "$(cat "$tmp/wip/pr_title")" = "Fix" ] || fail "custom prefix ready title: $(cat "$tmp/wip/pr_title")"
git config --unset agent-workflow.wip-prefixes

# A file named W must not glob-expand the default [WIP] prefix.
printf 'W\n' > W
printf '[WIP] Fix\n' > "$tmp/wip/pr_title"
printf 'true\n' > "$tmp/wip/pr_draft"
FAKE_DIR="$tmp/wip" FAKE_WIP='WIP:,[WIP]' PATH="$tmp/fakebin:$PATH" AGENT_FORGE=forgejo "$bin/pr-ready" 1 >/dev/null
[ "$(cat "$tmp/wip/pr_title")" = "Fix" ] || fail "glob expanded [WIP] prefix: $(cat "$tmp/wip/pr_title")"
rm -f W
pass "forgejo draft/ready prefixes"

# 7c. Provider detection fast paths.
for pair in "https://github.com/o/r github" "https://codeberg.org/o/r forgejo" "https://www.github.com/o/r github"; do
	set -- $pair
	git remote set-url origin "$1"
	got=$(script_dir=$bin; . "$bin/lib.sh"; forge_provider)
	[ "$got" = "$2" ] || fail "provider for $1: got '$got', want '$2'"
done

# Real fgj auth status format, with a port.
rm -f "$(git rev-parse --absolute-git-dir)/agent-workflow/provider"
git remote set-url origin 'http://127.0.0.1:18082/o/r'
got=$(PATH="$tmp/fakebin:$PATH" script_dir=$bin; . "$bin/lib.sh"; forge_provider)
[ "$got" = forgejo ] || fail "provider from fgj auth status: got '$got'"
git remote set-url origin "$tmp/remote.git"
rm -f "$(git rev-parse --absolute-git-dir)/agent-workflow/provider"
pass "provider detection"

# 7d. Auth status helper.
git remote set-url origin 'https://github.com/o/r'
PATH="$tmp/fakebin:$PATH" AGENT_FORGE=github FAKE_GH_AUTH=1 "$bin/auth" >"$tmp/auth.out" 2>"$tmp/auth.err" ||
	fail "auth failed for authenticated GitHub: $(cat "$tmp/auth.err")"
grep -q "auth: GitHub host 'github.com' is authenticated" "$tmp/auth.out" ||
	fail "auth GitHub authenticated message: $(cat "$tmp/auth.out")"
if PATH="$tmp/fakebin:$PATH" AGENT_FORGE=github "$bin/auth" >"$tmp/auth.out" 2>"$tmp/auth.err"; then
	fail "auth accepted unauthenticated GitHub"
fi
grep -q "auth: GitHub host 'github.com' is not authenticated; run: gh auth login --hostname 'github.com'" "$tmp/auth.err" ||
	fail "auth GitHub unauthenticated message: $(cat "$tmp/auth.err")"

git remote set-url origin 'https://codeberg.org/o/r'
printf 'Authenticated instances:\n  • codeberg.org (user: alice)\n' > "$tmp/fakedata/auth.txt"
PATH="$tmp/fakebin:$PATH" AGENT_FORGE=forgejo "$bin/auth" >"$tmp/auth.out" 2>"$tmp/auth.err" ||
	fail "auth failed for authenticated Forgejo: $(cat "$tmp/auth.err")"
grep -q "auth: Forgejo host 'codeberg.org' is authenticated" "$tmp/auth.out" ||
	fail "auth Forgejo authenticated message: $(cat "$tmp/auth.out")"

git remote set-url origin 'http://127.0.0.1:18082/o/r'
printf 'Authenticated instances:\n  • 127.0.0.1:18082 (user: alice, api_protocol: http)\n' > "$tmp/fakedata/auth.txt"
PATH="$tmp/fakebin:$PATH" AGENT_FORGE=forgejo "$bin/auth" >"$tmp/auth.out" 2>"$tmp/auth.err" ||
	fail "auth failed for authenticated Forgejo host:port: $(cat "$tmp/auth.err")"
grep -q "auth: Forgejo host '127.0.0.1:18082' is authenticated" "$tmp/auth.out" ||
	fail "auth Forgejo host:port authenticated message: $(cat "$tmp/auth.out")"

printf 'Not authenticated with any Forgejo instances\n' > "$tmp/fakedata/auth.txt"
if PATH="$tmp/fakebin:$PATH" AGENT_FORGE=forgejo "$bin/auth" >"$tmp/auth.out" 2>"$tmp/auth.err"; then
	fail "auth accepted unauthenticated Forgejo"
fi
grep -q "auth: Forgejo host '127.0.0.1:18082' is not authenticated; run: fgj auth login --hostname '127.0.0.1:18082' --api-protocol http" "$tmp/auth.err" ||
	fail "auth Forgejo unauthenticated message: $(cat "$tmp/auth.err")"

origin_url=$(git remote get-url origin)
git remote remove origin
if PATH="$tmp/fakebin:$PATH" AGENT_FORGE=github "$bin/auth" >"$tmp/auth.out" 2>"$tmp/auth.err"; then
	fail "auth accepted a missing origin remote"
fi
grep -q "no 'origin' remote" "$tmp/auth.err" || fail "auth missing origin message: $(cat "$tmp/auth.err")"
git remote add origin "$origin_url"
git remote set-url origin "$tmp/remote.git"
pass "auth status helper"

# 8. install script.
mkdir -p "$tmp/minpath"
for c in basename dirname ls mkdir ln rm; do
	ln -s "$(command -v "$c")" "$tmp/minpath/$c"
done
mkdir -p "$tmp/home/.config/devin"
printf 'old\n' > "$tmp/home/.config/devin/AGENTS.md"
if (printf 'n\n' | HOME="$tmp/home" PATH="$tmp/minpath" "$repo_dir/install.sh") >/dev/null 2>&1; then
	fail "install accepted a refusal"
fi
if [ -e "$tmp/home/.agents" ]; then
	fail "install created files after a refusal"
fi
mkdir -p "$tmp/home/.agents/bin"
ln -s "$repo_dir/bin/commit" "$tmp/home/.agents/bin/agent-old"
ln -s "$repo_dir/instructions/AGENTS.md" "$tmp/home/.agents/PERSONAL.md"
ln -s "$repo_dir/instructions/AGENTS.md" "$tmp/home/.agents/GO.md"
(printf 'y\n' | HOME="$tmp/home" PATH="$tmp/minpath" "$repo_dir/install.sh") >/dev/null
[ -L "$tmp/home/.agents/AGENTS.md" ] || fail "install symlink AGENTS"
for skill in willoma-go-conventions willoma-issue-workflow willoma-mdbook-user-docs; do
	[ -L "$tmp/home/.agents/skills/$skill" ] || fail "install symlink $skill"
	[ -f "$tmp/home/.agents/skills/$skill/SKILL.md" ] || fail "installed $skill missing SKILL.md"
done
[ -f "$tmp/home/.agents/skills/willoma-go-conventions/assets/golangci.yml" ] || fail "installed go skill missing asset"
[ -x "$tmp/home/.agents/skills/willoma-issue-workflow/scripts/forge" ] || fail "installed issue skill missing scripts"
[ -L "$tmp/home/.config/devin/AGENTS.md" ] || fail "install symlink devin AGENTS"
if [ -e "$tmp/home/.agents/bin/commit" ]; then
	fail "install created a bin symlink"
fi
if [ -L "$tmp/home/.agents/bin/agent-old" ]; then
	fail "install kept a stale agent-* symlink"
fi
if [ -L "$tmp/home/.agents/PERSONAL.md" ] || [ -L "$tmp/home/.agents/GO.md" ]; then
	fail "install kept stale old-layout symlinks"
fi

mkdir -p "$tmp/home2/.agents/skills/willoma-issue-workflow"
if HOME="$tmp/home2" PATH="$tmp/minpath" "$repo_dir/install.sh" >/dev/null 2>&1; then
	fail "install accepted a directory target"
fi
if [ -e "$tmp/home2/.config/devin/AGENTS.md" ]; then
	fail "install partially installed after a directory error"
fi

mkdir -p "$tmp/home3"
: > "$FAKE_LOG"
(printf 'y\n' | HOME="$tmp/home3" PATH="$tmp/fakebin:$PATH" "$repo_dir/install.sh") >/dev/null
for skill in willoma-go-conventions willoma-issue-workflow willoma-mdbook-user-docs; do
	url="https://github.com/willoma/agent-workflow/tree/main/skills/$skill"
	grep -q "skills-manager-cli skills install $url" "$FAKE_LOG" || fail "install did not pass $skill GitHub URL to skills-manager-cli"
done
if grep -q 'skills-manager-cli skills update' "$FAKE_LOG"; then
	fail "fresh install called skills update"
fi
if grep -q "$repo_dir/skills/" "$FAKE_LOG"; then
	fail "install passed a local skill path to skills-manager-cli"
fi
if grep -q 'skills-manager-cli skills deploy' "$FAKE_LOG"; then
	fail "install deployed skills"
fi
if [ -e "$tmp/home3/.agents/skills" ]; then
	fail "install symlinked skills with skills-manager-cli"
fi
[ -L "$tmp/home3/.agents/AGENTS.md" ] || fail "skills-manager install missing AGENTS symlink"
[ -L "$tmp/home3/.config/devin/AGENTS.md" ] || fail "skills-manager install missing devin AGENTS symlink"

if out=$( (printf 'y\n' | HOME="$tmp/home4" FAKE_SM_CONFLICT=willoma-issue-workflow PATH="$tmp/fakebin:$PATH" "$repo_dir/install.sh") 2>&1 ); then
	fail "install ignored a skill conflict"
fi
printf '%s' "$out" | grep -q 'willoma-issue-workflow/SKILL.md' || fail "install did not print conflict paths"
[ -L "$tmp/home4/.agents/AGENTS.md" ] || fail "conflict aborted AGENTS install"

mkdir -p "$tmp/home5/.config/devin"
printf 'old\n' > "$tmp/home5/.config/devin/AGENTS.md"
: > "$FAKE_LOG"
if (printf 'n\n' | HOME="$tmp/home5" PATH="$tmp/fakebin:$PATH" "$repo_dir/install.sh") >/dev/null 2>&1; then
	fail "install accepted a refusal with skills-manager-cli"
fi
if [ -s "$FAKE_LOG" ]; then
	fail "install called skills-manager-cli after a refusal"
fi

if out=$( (HOME="$tmp/home6" FAKE_SM_EXISTING=1 FAKE_SM_UPDATE_FAIL=willoma-issue-workflow PATH="$tmp/fakebin:$PATH" "$repo_dir/install.sh") 2>&1 ); then
	fail "install ignored a skill update failure"
fi
printf '%s' "$out" | grep -q 'could not refresh skill willoma-issue-workflow' || fail "install did not report update failure"

: > "$FAKE_LOG"
(printf 'y\n' | HOME="$tmp/home7" FAKE_SM_EXISTING=1 PATH="$tmp/fakebin:$PATH" "$repo_dir/install.sh") >/dev/null
for skill in willoma-go-conventions willoma-issue-workflow willoma-mdbook-user-docs; do
	url="https://github.com/willoma/agent-workflow/tree/main/skills/$skill"
	grep -q "skills-manager-cli skills update $skill" "$FAKE_LOG" || fail "existing install did not refresh $skill"
	grep -q "skills-manager-cli skills set-source --git-url $url $skill" "$FAKE_LOG" || fail "existing install did not re-point $skill"
done
if grep -q 'skills-manager-cli skills install' "$FAKE_LOG"; then
	fail "existing install called skills install"
fi

if out=$( (HOME="$tmp/home8" FAKE_SM_EXISTING=1 FAKE_SM_SETSOURCE_FAIL=willoma-issue-workflow PATH="$tmp/fakebin:$PATH" "$repo_dir/install.sh") 2>&1 ); then
	fail "install ignored a set-source failure"
fi
printf '%s' "$out" | grep -q 'could not point skill willoma-issue-workflow' || fail "install did not report set-source failure"

: > "$FAKE_LOG"
(printf 'y\n' | HOME="$tmp/home9" FAKE_SM_EXISTING=1 FAKE_SM_SAME_SOURCE=1 PATH="$tmp/fakebin:$PATH" "$repo_dir/install.sh") >/dev/null
if grep -q 'skills-manager-cli skills set-source' "$FAKE_LOG"; then
	fail "existing install re-pointed an already matching source"
fi
pass "install script"

echo "all tests passed"
