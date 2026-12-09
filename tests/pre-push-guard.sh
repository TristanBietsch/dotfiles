#!/usr/bin/env bash
# shellcheck disable=SC2016,SC2034 # checks are eval'd strings: $vars expand there
# Tests for git/.config/git/hooks (dispatch + no-force-push), in throwaway repos:
# fast-forward and new-branch pushes pass, every rewrite is refused, and each
# repo's own .git/hooks/<name> still runs through the dispatcher.
set -uo pipefail
cd "$(dirname "$0")/.." || exit 1
HOOKS=$PWD/git/.config/git/hooks
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
fail=0
check() { if eval "$2" >/dev/null 2>&1; then echo "    ok    $1"; else echo "    FAIL  $1"; fail=1; fi; }

# Isolated git: no user config, hooks from this repo, no signing.
export GIT_CONFIG_GLOBAL=$tmp/gitconfig GIT_CONFIG_NOSYSTEM=1
git config --global core.hooksPath "$HOOKS"
git config --global user.name test
git config --global user.email test@example.invalid
git config --global init.defaultBranch main
git config --global commit.gpgsign false

g() { git -C "$tmp/w" "$@"; }
git init -q --bare "$tmp/r.git"
git clone -q "$tmp/r.git" "$tmp/w" 2>/dev/null
g commit -q --allow-empty -m one
remote_head() { git -C "$tmp/r.git" rev-parse main; }

check "new branch push passes" 'g push -q origin main'
g commit -q --allow-empty -m two
check "fast-forward push passes" 'g push -q origin main'
before=$(remote_head)
g commit -q --amend --allow-empty -m two-rewritten
check "forced push refused" '! g push -q --force origin main'
check "lease push refused" '! g push -q --force-with-lease origin main'
check "+refspec push refused" '! g push -q origin +main'
check "remote unchanged after refusals" '[ "$(remote_head)" = "$before" ]'
g reset -q --hard origin/main
g branch -q side && g push -q origin side 2>/dev/null
check "branch deletion passes" 'g push -q origin :side'
check "default branch deletion refused" '! g push -q origin :main'
check "default branch deletion refused (--delete)" '! g push -q origin --delete main'
check "remote still has main" 'git -C "$tmp/r.git" rev-parse -q --verify main'

# The repo's own hooks keep running through the dispatcher.
mkdir -p "$tmp/w/.git/hooks"
printf '#!/bin/sh\ncat >/dev/null\ntouch "%s"\n' "$tmp/ran" >"$tmp/w/.git/hooks/pre-push"
chmod +x "$tmp/w/.git/hooks/pre-push"
g commit -q --allow-empty -m three
check "own pre-push hook runs" 'g push -q origin main && [ -e "$tmp/ran" ]'
printf '#!/bin/sh\nexit 1\n' >"$tmp/w/.git/hooks/pre-commit"
chmod +x "$tmp/w/.git/hooks/pre-commit"
check "own pre-commit hook can block" '! g commit -q --allow-empty -m blocked'
rm -f "$tmp/w/.git/hooks/pre-commit"
check "no own hook: commit passes" 'g commit -q --allow-empty -m four'

exit "$fail"
