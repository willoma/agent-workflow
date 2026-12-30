#!/bin/sh
# Install the skills and AGENTS.md. With skills-manager-cli reachable, install
# the skills into Skills Manager; otherwise symlink them into ~/.agents/skills.
# Asks before overwriting AGENTS.md; if refused, installs nothing.
set -eu

repo_dir=$(CDPATH= cd -P "$(dirname "$0")" && pwd)
repo_dir_logical=$(CDPATH= cd "$(dirname "$0")" && pwd)
agents_dir=${HOME:?HOME must be set}/.agents
agents_skills=$agents_dir/skills
devin_dir=$HOME/.config/devin
agents_file=$repo_dir/instructions/AGENTS.md

use_skills_manager=0
if command -v skills-manager-cli >/dev/null 2>&1; then
	use_skills_manager=1
fi

existing=0
check_target() {
	if [ -d "$1" ] && [ ! -L "$1" ]; then
		printf 'install: target is a directory: %s\n' "$1" >&2
		exit 1
	fi
	if [ -e "$1" ] || [ -L "$1" ]; then
		existing=1
	fi
}

check_target "$agents_dir/AGENTS.md"
check_target "$devin_dir/AGENTS.md"
if [ "$use_skills_manager" -eq 0 ]; then
	for d in "$repo_dir"/skills/*; do
		[ -d "$d" ] || continue
		check_target "$agents_skills/$(basename "$d")"
	done
fi

if [ "$existing" -ne 0 ]; then
	printf 'install: these targets already exist and will be replaced:\n'
	if [ -e "$agents_dir/AGENTS.md" ] || [ -L "$agents_dir/AGENTS.md" ]; then
		printf '  %s\n' "$agents_dir/AGENTS.md"
	fi
	if [ -e "$devin_dir/AGENTS.md" ] || [ -L "$devin_dir/AGENTS.md" ]; then
		printf '  %s\n' "$devin_dir/AGENTS.md"
	fi
	if [ "$use_skills_manager" -eq 0 ]; then
		for d in "$repo_dir"/skills/*; do
			[ -d "$d" ] || continue
			if [ -e "$agents_skills/$(basename "$d")" ] || [ -L "$agents_skills/$(basename "$d")" ]; then
				printf '  %s\n' "$agents_skills/$(basename "$d")"
			fi
		done
	fi
	printf 'Overwrite? [y/N] '
	answer=''
	read -r answer || answer=''
	case "$answer" in
		y|Y|yes|YES|Yes) ;;
		*)
			printf 'install: aborted; nothing installed\n' >&2
			exit 1
			;;
	esac
fi

failed=0
if [ "$use_skills_manager" -eq 1 ]; then
	github_base=https://github.com/willoma/agent-workflow
	for d in "$repo_dir"/skills/*; do
		[ -d "$d" ] || continue
		name=$(basename "$d")
		url=$github_base/tree/main/skills/$name
		if show=$(skills-manager-cli skills show "$name" 2>/dev/null); then
			if ! out=$(skills-manager-cli skills update "$name" 2>&1); then
				printf 'install: could not refresh skill %s:\n%s\n' "$name" "$out" >&2
				failed=1
				continue
			fi
			if ! printf '%s' "$show" | grep '"source_ref"' | grep -F "$url" >/dev/null 2>&1; then
				if ! out=$(skills-manager-cli skills set-source --git-url "$url" "$name" 2>&1); then
					printf 'install: could not point skill %s at %s:\n%s\n' "$name" "$url" "$out" >&2
					failed=1
					continue
				fi
			fi
			printf 'install: updated skill %s (%s)\n' "$name" "$url"
			continue
		fi
		if ! out=$(skills-manager-cli skills install "$url" 2>&1); then
			printf 'install: could not install skill %s:\n%s\n' "$name" "$out" >&2
			failed=1
			continue
		fi
		printf 'install: installed skill %s\n' "$name"
	done
	mkdir -p "$agents_dir" "$devin_dir"
else
	mkdir -p "$agents_skills" "$devin_dir"
	for d in "$repo_dir"/skills/*; do
		[ -d "$d" ] || continue
		target=$agents_skills/$(basename "$d")
		rm -f "$target"
		ln -s "$d" "$target"
	done

	# Remove stale symlinks from old names when they point here.
	for old in "$agents_dir"/bin/agent-*; do
		[ -L "$old" ] || continue
		case "$(ls -l "$old")" in
			*"$repo_dir/bin/"*|*"$repo_dir_logical/bin/"*) rm -f "$old" ;;
		esac
	done
	for old in PERSONAL.md GO.md USER-DOCS.md ISSUES.md golangci.yml; do
		path=$agents_dir/$old
		[ -L "$path" ] || continue
		case "$(ls -l "$path")" in
			*"$repo_dir/instructions/"*|*"$repo_dir_logical/instructions/"*) rm -f "$path" ;;
		esac
	done
fi

target=$agents_dir/AGENTS.md
rm -f "$target"
ln -s "$agents_file" "$target"
target=$devin_dir/AGENTS.md
rm -f "$target"
ln -s "$agents_dir/AGENTS.md" "$target"

if [ "$failed" -ne 0 ]; then
	printf 'install: one or more skills failed\n' >&2
	exit 1
fi

printf 'install: done\n'
