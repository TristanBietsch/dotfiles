#!/usr/bin/env bash
# fish and zsh login shells must agree: same PATH (order kept, duplicates and
# missing dirs dropped) and the same value for every variable zsh exports.
# Catches a PATH/env change made in one shell's config but not the other.
# Reads this repo's zsh/.zshrc, zsh/.zprofile and fish/ + fish-*/ (not the
# live links, which may point at another checkout); zsh os files and layers
# still come from $HOME. Skips where either shell is missing (CI).
# Also syntax-checks every fish file here.
set -uo pipefail
cd "$(dirname "$0")/.." || exit 1
for s in zsh fish; do
	command -v "$s" >/dev/null || { echo "    skip  shell-parity (no $s)"; exit 0; }
done
fail=0

echo "  shell-parity"
while IFS= read -r f; do
	fish --no-execute "$f" || { echo "    FAIL  fish syntax: $f"; fail=1; }
done < <(find fish fish-* theme/templates -name '*.fish' -type f 2>/dev/null)

# zsh reads $ZDOTDIR/.zprofile and .zshrc, and writes .zcompdump there, so
# link the repo files into a temp dir rather than pointing ZDOTDIR at zsh/.
zdot=$(mktemp -d)
ln -s "$PWD/zsh/.zprofile" "$PWD/zsh/.zshrc" "$zdot/"
# fish reads $XDG_CONFIG_HOME/fish: merge fish/ and fish-*/ there, as stow would.
cfg=$(mktemp -d)
trap 'rm -rf "$cfg" "$zdot"' EXIT
for pkg in fish fish-*; do
	[[ -d $pkg/.config/fish ]] || continue
	while IFS= read -r f; do
		mkdir -p "$cfg/$(dirname "$f")" && ln -s "$PWD/$pkg/.config/$f" "$cfg/$f"
	done < <(cd "$pkg/.config" && find fish -type f)
done

# Shell-owned, session-specific (atuin, starship), or set by this test.
IGNORE='^(_|FPATH|ATUIN_SESSION|STARSHIP_SHELL|STARSHIP_SESSION_KEY|SHLVL|OLDPWD|PWD|NVM_CD_FLAGS|INFOPATH|MANPATH|LANG|LOGNAME|TERM|HOME|USER|PATH|ZDOTDIR|XDG_CONFIG_HOME)$'
clean=(env -i HOME="$HOME" USER="$USER" TERM=xterm-256color)
zenv=$("${clean[@]}" ZDOTDIR="$zdot" "$(command -v zsh)" -lic env 2>/dev/null </dev/null)
fenv=$("${clean[@]}" XDG_CONFIG_HOME="$cfg" "$(command -v fish)" -lic env 2>/dev/null </dev/null)

get() { grep -m1 "^$2=" <<<"$1" | cut -d= -f2-; }
paths() {
	local d
	tr : '\n' | while IFS= read -r d; do [[ -d $d ]] && echo "$d"; done | awk '!seen[$0]++'
}

if d=$(diff <(get "$zenv" PATH | paths) <(get "$fenv" PATH | paths)); then
	echo "    ok    PATH"
else
	echo "    FAIL  PATH differs (< zsh, > fish):"
	printf '          %s\n' "${d//$'\n'/$'\n'          }"
	fail=1
fi

while IFS= read -r name; do
	[[ $name =~ ^[A-Za-z_][A-Za-z0-9_]*$ && ! $name =~ $IGNORE ]] || continue
	if [[ $(get "$zenv" "$name") == "$(get "$fenv" "$name")" ]]; then
		echo "    ok    $name"
	else
		# name only: values may be secrets
		echo "    FAIL  $name differs between zsh and fish"
		fail=1
	fi
done < <(cut -d= -f1 <<<"$zenv" | sort -u)
exit "$fail"
