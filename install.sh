#!/bin/sh
# Install the helpers and instruction files as symlinks in ~/.agents and
# ~/.config/devin. Asks before overwriting; if refused, installs nothing.
set -eu

repo_dir=$(CDPATH= cd -P "$(dirname "$0")" && pwd)
repo_dir_logical=$(CDPATH= cd "$(dirname "$0")" && pwd)
agents_dir=${HOME:?HOME must be set}/.agents
devin_dir=$HOME/.config/devin
agents_bin=$agents_dir/bin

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

for f in "$repo_dir"/bin/*; do
	[ -f "$f" ] || continue
	check_target "$agents_bin/$(basename "$f")"
done
for f in "$repo_dir"/instructions/*; do
	[ -f "$f" ] || continue
	check_target "$agents_dir/$(basename "$f")"
done
check_target "$devin_dir/AGENTS.md"

if [ "$existing" -ne 0 ]; then
	printf 'install: these targets already exist and will be replaced:\n'
	for f in "$repo_dir"/bin/*; do
		[ -f "$f" ] || continue
		if [ -e "$agents_bin/$(basename "$f")" ] || [ -L "$agents_bin/$(basename "$f")" ]; then
			printf '  %s\n' "$agents_bin/$(basename "$f")"
		fi
	done
	for f in "$repo_dir"/instructions/*; do
		[ -f "$f" ] || continue
		if [ -e "$agents_dir/$(basename "$f")" ] || [ -L "$agents_dir/$(basename "$f")" ]; then
			printf '  %s\n' "$agents_dir/$(basename "$f")"
		fi
	done
	if [ -e "$devin_dir/AGENTS.md" ] || [ -L "$devin_dir/AGENTS.md" ]; then
		printf '  %s\n' "$devin_dir/AGENTS.md"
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

mkdir -p "$agents_bin" "$devin_dir"

for f in "$repo_dir"/bin/*; do
	[ -f "$f" ] || continue
	target=$agents_bin/$(basename "$f")
	rm -f "$target"
	ln -s "$f" "$target"
done
for f in "$repo_dir"/instructions/*; do
	[ -f "$f" ] || continue
	target=$agents_dir/$(basename "$f")
	rm -f "$target"
	ln -s "$f" "$target"
done

target=$devin_dir/AGENTS.md
rm -f "$target"
ln -s "$agents_dir/PERSONAL.md" "$target"

# Remove stale symlinks from the old agent-* names when they point here.
for old in "$agents_bin"/agent-*; do
	[ -L "$old" ] || continue
	case "$(ls -l "$old")" in
		*"$repo_dir/bin/"*|*"$repo_dir_logical/bin/"*) rm -f "$old" ;;
	esac
done

printf 'install: done\n'
