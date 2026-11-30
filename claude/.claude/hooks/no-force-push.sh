#!/usr/bin/env bash
# no-force-push.sh — PreToolUse(Bash) hook: block every force-push.
#
# Hard rule: never force-push. Blocks `git push` with --force, -f (alone or in
# a short-flag group such as -uf), --force-with-lease[=...], --force-if-includes,
# or a "+" refspec (git push origin +main). Handles `git -C <dir> push` and
# commands chained with ; && || |. Only the segments holding git ... push are
# checked, so an unrelated && rm -f or && grep -f does not trigger it. The
# whole command is checked instead (fail closed) when it mentions push and has
# a pipe, xargs, $, backtick, redirect, tee, GIT_* env vars, export, env,
# source, eval, an alias, git -c/config/remote, remote.*, .git/config,
# .gitconfig or mirror. A force refspec set in an earlier, separate command
# cannot be seen by a per-command hook. Quotes and
# backslashes are stripped first; abbreviated --fo... and --m... count.
#
# To update a pushed branch, merge origin/main into it instead of rebasing,
# and ask for review before pushing.
set -u

input=$(cat)
cmd=$(printf '%s' "$input" | jq -r '.tool_input.command // empty' 2>/dev/null) || exit 0
[ -z "$cmd" ] && exit 0

# shellcheck disable=SC2016 # the quoted block is Python source, not shell expansion
if printf '%s' "$cmd" | python3 -I -c '
import re, sys

cmd = sys.stdin.read()
# Join line continuations, then strip quotes and backslashes, so wrappers
# (bash -c "...", eval, xargs, aliases) and quoting tricks cannot hide
# the words git and push.
cmd = re.sub(r"\\\n", "", cmd)   # bash deletes backslash-newline outright
cmd = re.sub(r"[\"\x27\\\\]", "", cmd)

FORCE = [
    r"--fo[a-z-]*",                         # --force, --force-with-lease, --force-if-includes and abbreviations
    r"--m[a-z]*\b",                         # --mirror and any abbreviation; implies force
    r"(^|[\s=,{])-[A-Za-z]*f[A-Za-z]*\b",   # -f, -uf, -fu (also inside {-f,})
    r"(^|[\s=:,{])\+[^\s:+]",               # +refspec, also inside -c remote.x.push=+... or {+main,}
    r"remote\.[^\s=]*\.(push|mirror)\b",    # refspec or mirror set through git -c / --config-env
    r"\bpush\.default\b",
]

def forced(text):
    return any(re.search(f, text) for f in FORCE)

# Anything that can hide git, or carry data or config between parts of the
# command, means the whole command is judged, fail-closed. This runs before
# looking for a git push segment, because an expansion can hide the word git
# itself (g$(echo i)t push). Covers pipes, xargs, $ and backtick expansions,
# redirects, tee, GIT_* env vars, export, env, source, eval, aliases, git -c,
# git config, git remote, remote.* keys, .git/config, .gitconfig and mirror.
INDIRECT = (
    r"\||\bxargs\b|\$|`|<|>|\btee\b|\bGIT_|\bexport\b|\benv\b|\bsource\b|\beval\b"
    r"|\balias\b|\bgit\s+(-c|config|remote)\b|\bremote\.|\.git/config|\.gitconfig|\bmirror\b"
)
# An expansion can also hide the word push (git pu$(echo s)h), so with $,
# backticks or eval any git- or push-like fragment is enough to judge the
# whole command.
EXPANSION = r"\$|`|\beval\b|[{}]"   # incl. brace expansion: pu{s,}h, {-f,}
GITLIKE = r"\bgit\b|\bpush\b|gi|pu"
# Brace expansion builds flags the patterns cannot see (--{force,}, -{u,f}),
# so braces next to anything git- or push-like are denied outright.
if re.search(r"[{}]", cmd) and re.search(GITLIKE, cmd):
    sys.exit(0)
if (re.search(r"\bpush\b", cmd) and re.search(INDIRECT, cmd)) or (
    re.search(EXPANSION, cmd) and re.search(GITLIKE, cmd)
):
    sys.exit(0 if forced(cmd) else 1)

segs = re.split(r"\|\||&&|[;|&\n]", cmd)
push_segs = [seg for seg in segs if re.search(r"\bgit\b.*\bpush\b", seg)]
if not push_segs:
    sys.exit(1)
# Otherwise only the segments that hold git ... push are checked, in full
# (including any VAR=value prefix). An unrelated rm -f or grep -f in another
# segment does not count.
sys.exit(0 if any(forced(seg) for seg in push_segs) else 1)
'; then
	printf '%s\n' '{"hookSpecificOutput":{"hookEventName":"PreToolUse","permissionDecision":"deny","permissionDecisionReason":"Force-push is blocked (hard rule: never force-push). To update a pushed branch, merge origin/main into it instead of rebasing, and ask for review before pushing."}}'
fi
exit 0
