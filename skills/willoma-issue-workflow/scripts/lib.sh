# Shared helpers for agent-workflow scripts. POSIX sh.
# Expects script_dir to be set by the sourcing script.

cd_repo_root() {
	_aw_root=$(git rev-parse --show-toplevel 2>/dev/null) || {
		echo "$(basename "$0"): not inside a git repository" >&2
		exit 1
	}
	cd "$_aw_root"
}

default_branch() {
	_aw_branch=$(git symbolic-ref --quiet --short refs/remotes/origin/HEAD 2>/dev/null || true)
	_aw_branch=${_aw_branch#origin/}
	if [ -z "$_aw_branch" ]; then
		for _aw_candidate in main master; do
			if git show-ref --verify --quiet "refs/heads/$_aw_candidate" ||
				git show-ref --verify --quiet "refs/remotes/origin/$_aw_candidate"; then
				_aw_branch=$_aw_candidate
				break
			fi
		done
	fi
	[ -n "$_aw_branch" ] || _aw_branch=main
	printf '%s\n' "$_aw_branch"
}

require_clean_tree() {
	if [ -n "$(git status --porcelain)" ]; then
		echo "$1: working tree is not clean" >&2
		exit 1
	fi
}

forge_remote_url() {
	git remote get-url origin 2>/dev/null || {
		echo "$(basename "$0"): no 'origin' remote" >&2
		exit 1
	}
}

_aw_normalize_host() {
	_aw_h=$(printf '%s' "$1" | tr '[:upper:]' '[:lower:]')
	_aw_h=${_aw_h%.}
	case "$_aw_h" in
		www.github.com) _aw_h=github.com ;;
	esac
	printf '%s\n' "$_aw_h"
}

_aw_remote_authority() {
	case "$1" in
		*://*)
			_aw_r=${1#*://}
			_aw_r=${_aw_r%%/*}
			printf '%s\n' "${_aw_r##*@}"
			;;
		*:*)
			_aw_r=${1%%:*}
			printf '%s\n' "${_aw_r##*@}"
			;;
		*)
			_aw_r=${1%%/*}
			printf '%s\n' "${_aw_r##*@}"
			;;
	esac
}

# Host key: hostname without port (IPv6 kept in brackets), normalized.
forge_remote_host() {
	_aw_authority=$(_aw_remote_authority "$1")
	case "$_aw_authority" in
		\[*\]:*) _aw_host=${_aw_authority%%]:*}] ;;
		\[*\]) _aw_host=$_aw_authority ;;
		*:*) _aw_host=${_aw_authority%%:*} ;;
		*) _aw_host=$_aw_authority ;;
	esac
	_aw_normalize_host "$_aw_host"
}

# API base: HTTP(S) keeps scheme and port; SSH and git:// probe over HTTPS
# with the port dropped (documented in README).
forge_api_base() {
	case "$1" in
		http://*|https://*)
			_aw_scheme=${1%%://*}
			_aw_authority=$(_aw_remote_authority "$1")
			case "$_aw_authority" in
				\[*\]:*) _aw_host=${_aw_authority%%]:*}] ; _aw_port=${_aw_authority##*]:} ;;
				\[*\]) _aw_host=$_aw_authority ; _aw_port='' ;;
				*:*) _aw_host=${_aw_authority%%:*} ; _aw_port=${_aw_authority##*:} ;;
				*) _aw_host=$_aw_authority ; _aw_port='' ;;
			esac
			_aw_host=$(_aw_normalize_host "$_aw_host")
			if [ -n "$_aw_port" ]; then
				printf '%s://%s:%s\n' "$_aw_scheme" "$_aw_host" "$_aw_port"
			else
				printf '%s://%s\n' "$_aw_scheme" "$_aw_host"
			fi
			;;
		*)
			printf 'https://%s\n' "$(forge_remote_host "$1")"
			;;
	esac
}

forge_api_probe() {
	_aw_base=${1%/}
	command -v curl >/dev/null 2>&1 || return 1
	for _aw_path in /api/forgejo/v1/version /api/v1/version; do
		if _aw_body=$(curl -fsS -m 3 "$_aw_base$_aw_path" 2>/dev/null) &&
			printf '%s' "$_aw_body" | grep -q '"version"[[:space:]]*:'; then
			return 0
		fi
	done
	return 1
}

forge_cache_file() {
	_aw_gitdir=$(git rev-parse --absolute-git-dir 2>/dev/null) || return 1
	printf '%s/agent-workflow/provider\n' "$_aw_gitdir"
}

forge_cache_read() {
	_aw_file=$(forge_cache_file) || return 1
	[ -r "$_aw_file" ] || return 1
	_aw_cached_host=$(sed -n '1s/ .*//p' "$_aw_file") || return 1
	_aw_cached_provider=$(sed -n '1s/^[^ ]* //p' "$_aw_file") || return 1
	[ "$_aw_cached_host" = "$1" ] || return 1
	case "$_aw_cached_provider" in
		github|forgejo) printf '%s\n' "$_aw_cached_provider" ;;
		*) return 1 ;;
	esac
}

forge_cache_write() {
	_aw_file=$(forge_cache_file) || return 0
	_aw_dir=${_aw_file%/*}
	mkdir -p "$_aw_dir" 2>/dev/null || return 0
	printf '%s %s\n' "$1" "$2" >"$_aw_file" 2>/dev/null || true
}

# Return 0 when fgj auth status lists HOST (without port).
fgj_auth_has_host() {
	fgj auth status 2>/dev/null | awk -v h="$1" '
		{
			cand = ""
			for (i = 1; i < NF; i++) {
				if ($(i + 1) ~ /^\(user:/) cand = $i
			}
			if (cand == "") {
				for (i = 1; i < NF; i++) {
					if ($i == "on") cand = $(i + 1)
				}
			}
			if (cand == "") next
			if (cand ~ /^\[.*\]:[0-9]+$/) sub(/\]:.*/, "]", cand)
			else if (cand ~ /:[0-9]+$/) sub(/:[0-9]+$/, "", cand)
			sub(/\.$/, "", cand)
			if (tolower(cand) == h) found = 1
		}
		END { exit !found }'
}

# Return 0 when gh is authenticated for HOST (without port).
gh_auth_has_host() {
	gh auth status --hostname "$1" >/dev/null 2>&1
}

forge_provider() {
	_aw_override=${AGENT_FORGE:-}
	[ -n "$_aw_override" ] || _aw_override=$(git config --get agent-workflow.forge 2>/dev/null || true)
	case "$_aw_override" in
		github|forgejo)
			printf '%s\n' "$_aw_override"
			return 0
			;;
		'')
			;;
		*)
			echo "$(basename "$0"): invalid forge '$_aw_override' (expected github or forgejo)" >&2
			exit 1
			;;
	esac

	_aw_remote=$(forge_remote_url) || exit 1
	_aw_host=$(forge_remote_host "$_aw_remote")
	if [ -z "$_aw_host" ]; then
		echo "$(basename "$0"): cannot determine host from origin remote '$_aw_remote'" >&2
		exit 1
	fi

	case "$_aw_host" in
		github.com)
			printf 'github\n'
			return 0
			;;
		codeberg.org)
			printf 'forgejo\n'
			return 0
			;;
	esac

	if _aw_cached=$(forge_cache_read "$_aw_host"); then
		printf '%s\n' "$_aw_cached"
		return 0
	fi

	if command -v fgj >/dev/null 2>&1 && fgj_auth_has_host "$_aw_host"; then
		forge_cache_write "$_aw_host" forgejo
		printf 'forgejo\n'
		return 0
	fi

	if command -v gh >/dev/null 2>&1 && gh_auth_has_host "$_aw_host"; then
		forge_cache_write "$_aw_host" github
		printf 'github\n'
		return 0
	fi

	_aw_top=$(git rev-parse --show-toplevel 2>/dev/null || true)
	if [ -n "$_aw_top" ] && { [ -d "$_aw_top/.forgejo" ] || [ -d "$_aw_top/.gitea" ]; }; then
		forge_cache_write "$_aw_host" forgejo
		printf 'forgejo\n'
		return 0
	fi

	_aw_api=${AGENT_API_URL:-}
	[ -n "$_aw_api" ] || _aw_api=$(git config --get agent-workflow.api-url 2>/dev/null || true)
	[ -n "$_aw_api" ] || _aw_api=$(forge_api_base "$_aw_remote")

	if forge_api_probe "$_aw_api"; then
		forge_cache_write "$_aw_host" forgejo
		printf 'forgejo\n'
		return 0
	fi

	echo "$(basename "$0"): cannot tell whether '$_aw_host' is GitHub or Forgejo; set 'git config agent-workflow.forge github|forgejo'" >&2
	exit 1
}

forge_cli() {
	case "$(forge_provider)" in
		github) printf 'gh\n' ;;
		forgejo) printf 'fgj\n' ;;
	esac
}

require_forge() {
	_forge_cli=$(forge_cli) || exit 1
	if ! command -v "$_forge_cli" >/dev/null 2>&1; then
		echo "$(basename "$0"): $_forge_cli not found" >&2
		exit 1
	fi
}

forge() {
	if [ -z "${_forge_cli:-}" ]; then
		_forge_cli=$(forge_cli) || exit 1
	fi
	"$_forge_cli" "$@"
}

forge_nwo() {
	forge repo view --json nameWithOwner --jq .nameWithOwner
}

forge_pr_number() {
	_aw_pr_branch=$(git symbolic-ref --quiet --short HEAD 2>/dev/null) || {
		echo "$(basename "$0"): not on a branch" >&2
		return 1
	}
	case "$(forge_provider)" in
		github)
			_aw_pr_number=$(forge pr view --json number --jq .number 2>/dev/null) || {
				echo "$(basename "$0"): no open pull request for branch '$_aw_pr_branch'" >&2
				return 1
			}
			;;
		forgejo)
			_aw_pr_list=$(forge pr list --state open --limit 0 --json number,headRefName \
				--jq '.[] | "\(.number) \(.headRefName)"') || return 1
			_aw_pr_number=$(printf '%s\n' "$_aw_pr_list" |
				awk -v b="$_aw_pr_branch" '$2 == b { print $1; exit }')
			if [ -z "$_aw_pr_number" ]; then
				echo "$(basename "$0"): no open pull request for branch '$_aw_pr_branch'" >&2
				return 1
			fi
			;;
	esac
	printf '%s\n' "$_aw_pr_number"
}

# Return 0 when the branch has an open PR, 1 when it has none, 2 on lookup error.
forge_pr_exists() {
	_branch=$(git symbolic-ref --quiet --short HEAD 2>/dev/null) || return 2
	forge_branch_has_open_pr "$_branch"
}

# Return 0 when the branch has an open PR, 1 when it has none, 2 on lookup error.
forge_branch_has_open_pr() {
	case "$(forge_provider)" in
		github)
			_count=$(forge pr list --head "$1" --state open --json number --jq 'length' 2>/dev/null) || return 2
			case "$_count" in
				0|'') return 1 ;;
				*[!0-9]*) return 2 ;;
				*) return 0 ;;
			esac
			;;
		forgejo)
			_list=$(forge pr list --state open --limit 0 --json number,headRefName \
				--jq '.[] | "\(.number) \(.headRefName)"' 2>/dev/null) || return 2
			if printf '%s\n' "$_list" | awk -v b="$1" '$2 == b { found = 1 } END { exit !found }'; then
				return 0
			fi
			return 1
			;;
	esac
}

# Print "<number>\t<state>" for the branch's latest PR, where state is
# open, merged, or closed; return 1 when the branch has no PR, 2 on lookup error.
forge_branch_pr_state() {
	_aw_prs_branch=$1
	_aw_prs_line=''
	case "$(forge_provider)" in
		github)
			_aw_prs=$(forge pr list --head "$_aw_prs_branch" --state all --limit 200 \
				--json number,state,mergedAt \
				--jq '.[] | [.number, (.state // ""), (.mergedAt // "")] | @tsv' 2>/dev/null) || return 2
			_aw_prs_line=$(printf '%s\n' "$_aw_prs" | awk -F '\t' '
				$1 + 0 >= max { max = $1 + 0; line = $0 }
				END { if (line != "") print line }')
			_aw_prs_number=$(printf '%s\n' "$_aw_prs_line" | awk -F '\t' '{ print $1 }')
			_aw_prs_state=$(printf '%s\n' "$_aw_prs_line" | awk -F '\t' '{ print tolower($2) }')
			_aw_prs_merged=$(printf '%s\n' "$_aw_prs_line" | awk -F '\t' '{ print $3 }')
			;;
		forgejo)
			_aw_prs=$(forge pr list --state all --limit 0 --json number,headRefName,state,mergedAt \
				--jq '.[] | [.number, .headRefName, (.state // ""), (.mergedAt // "")] | @tsv' 2>/dev/null) || return 2
			_aw_prs_line=$(printf '%s\n' "$_aw_prs" | awk -F '\t' -v b="$_aw_prs_branch" '
				$2 == b && $1 + 0 >= max { max = $1 + 0; line = $0 }
				END { if (line != "") print line }')
			_aw_prs_number=$(printf '%s\n' "$_aw_prs_line" | awk -F '\t' '{ print $1 }')
			_aw_prs_state=$(printf '%s\n' "$_aw_prs_line" | awk -F '\t' '{ print tolower($3) }')
			_aw_prs_merged=$(printf '%s\n' "$_aw_prs_line" | awk -F '\t' '{ print $4 }')
			;;
	esac
	[ -n "$_aw_prs_line" ] || return 1
	if [ -n "$_aw_prs_merged" ] || [ "$_aw_prs_state" = merged ]; then
		_aw_prs_kind=merged
	elif [ "$_aw_prs_state" = open ]; then
		_aw_prs_kind=open
	else
		_aw_prs_kind=closed
	fi
	printf '%s\t%s\n' "$_aw_prs_number" "$_aw_prs_kind"
}

forge_pr_is_draft() {
	case "$(forge_provider)" in
		github)
			if [ "$#" -ge 1 ]; then
				forge pr view "$1" --json isDraft --jq .isDraft
			else
				forge pr view --json isDraft --jq .isDraft
			fi
			;;
		forgejo)
			_aw_pr_n=${1:-}
			if [ -z "$_aw_pr_n" ]; then
				_aw_pr_n=$(forge_pr_number) || return 1
			fi
			forge pr view "$_aw_pr_n" --json isDraft --jq .isDraft
			;;
	esac
}

forge_wip_prefixes() {
	_aw_prefixes=$(git config --get agent-workflow.wip-prefixes 2>/dev/null || true)
	[ -n "$_aw_prefixes" ] || _aw_prefixes='WIP:,[WIP]'
	printf '%s\n' "$_aw_prefixes"
}

forge_wip_draft_prefix() {
	_aw_prefix=$(forge_wip_prefixes | awk -F, '{ print $1 }')
	case "$_aw_prefix" in
		*' ') ;;
		*) _aw_prefix="$_aw_prefix " ;;
	esac
	printf '%s\n' "$_aw_prefix"
}

forge_pr_draft() {
	case "$(forge_provider)" in
		github)
			if [ "$#" -ge 1 ]; then
				forge pr ready "$1" --undo
			else
				forge pr ready --undo
			fi
			;;
		forgejo)
			_aw_pr_n=${1:-}
			if [ -z "$_aw_pr_n" ]; then
				_aw_pr_n=$(forge_pr_number) || exit 1
			fi
			_aw_pr_draft=$(forge pr view "$_aw_pr_n" --json isDraft --jq .isDraft) || exit 1
			if [ "$_aw_pr_draft" = true ]; then
				return 0
			fi
			_aw_pr_title=$(forge pr view "$_aw_pr_n" --json title --jq .title) || exit 1
			_aw_prefix=$(forge_wip_draft_prefix)
			forge pr edit "$_aw_pr_n" --title "$_aw_prefix$_aw_pr_title" || exit 1
			_aw_pr_draft=$(forge pr view "$_aw_pr_n" --json isDraft --jq .isDraft) || exit 1
			if [ "$_aw_pr_draft" != true ]; then
				echo "$(basename "$0"): Forgejo did not treat '$_aw_prefix' as a draft prefix (check agent-workflow.wip-prefixes)" >&2
				exit 1
			fi
			;;
	esac
}

forge_pr_ready() {
	case "$(forge_provider)" in
		github)
			if [ "$#" -ge 1 ]; then
				forge pr ready "$1"
			else
				forge pr ready
			fi
			;;
		forgejo)
			_aw_pr_n=${1:-}
			if [ -z "$_aw_pr_n" ]; then
				_aw_pr_n=$(forge_pr_number) || exit 1
			fi
			_aw_pr_draft=$(forge pr view "$_aw_pr_n" --json isDraft --jq .isDraft) || exit 1
			while [ "$_aw_pr_draft" = true ]; do
				_aw_pr_title=$(forge pr view "$_aw_pr_n" --json title --jq .title) || exit 1
				_aw_lower_title=$(printf '%s' "$_aw_pr_title" | tr '[:upper:]' '[:lower:]')
				_aw_new=''
				_aw_oldifs=$IFS
				IFS=,
				set -f
				for _aw_prefix in $(forge_wip_prefixes); do
					_aw_lower_prefix=$(printf '%s' "$_aw_prefix" | tr '[:upper:]' '[:lower:]')
					case "$_aw_lower_title" in
						"$_aw_lower_prefix"*)
							_aw_len=${#_aw_lower_prefix}
							_aw_new=$(printf '%s' "$_aw_pr_title" | cut -c "$((_aw_len + 1))-")
							break
							;;
					esac
				done
				set +f
				IFS=$_aw_oldifs
				while :; do
					case "$_aw_new" in
						' '*) _aw_new=${_aw_new# } ;;
						*) break ;;
					esac
				done
				if [ -z "$_aw_new" ] || [ "$_aw_new" = "$_aw_pr_title" ]; then
					echo "$(basename "$0"): cannot remove a draft prefix from title: $_aw_pr_title" >&2
					exit 1
				fi
				forge pr edit "$_aw_pr_n" --title "$_aw_new" || exit 1
				_aw_pr_draft=$(forge pr view "$_aw_pr_n" --json isDraft --jq .isDraft) || exit 1
			done
			;;
	esac
}
