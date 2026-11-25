#!/usr/bin/env bash
# no-force-push.sh — PreToolUse(Bash) hook: block every force-push.
#
# Hard rule: never force-push. Blocks `git push` with --force, -f (alone or in
# a short-flag group such as -uf), --force-with-lease[=...], --force-if-includes,
# or a "+" refspec (git push origin +main). Handles `git -C <dir> push` and
# commands chained with ; && || |. Only the segments holding git ... push are
# checked, so an unrelated && rm -f or && grep -f does not trigger it. The
# whole command is checked instead (fail closed) when it has a pipe, xargs,
# $, backtick, <, GIT_* env vars, export, env, source or eval. Quotes and
# backslashes are stripped first; abbreviated --fo... and --m... count.
#
# To update a pushed branch, merge origin/main into it instead of rebasing,
# and ask for review before pushing.
set -u

input=$(cat)
cmd=$(printf '%s' "$input" | jq -r '.tool_input.command // empty' 2>/dev/null) || exit 0
[ -z "$cmd" ] && exit 0

if printf '%s' "$cmd" | python3 -I -c '
import re, sys

cmd = sys.stdin.read()
# Join line continuations, then strip quotes and backslashes, so wrappers
# (bash -c "...", eval, xargs, aliases) and quoting tricks cannot hide
# the words git and push.
cmd = re.sub(r"\\\n", " ", cmd)
cmd = re.sub(r"[\"\x27\\\\]", "", cmd)

FORCE = [
    r"--fo[a-z-]*",                         # --force, --force-with-lease, --force-if-includes and abbreviations
    r"--m[a-z]*\b",                         # --mirror and any abbreviation; implies force
    r"(^|[\s=])-[A-Za-z]*f[A-Za-z]*\b",     # -f, -uf, -fu
    r"(^|[\s=:])\+[^\s:+]",                 # +refspec, also inside -c remote.x.push=+...
    r"remote\.[^\s=]*\.(push|mirror)\b",    # refspec or mirror set through git -c / --config-env
    r"\bpush\.default\b",
]

def forced(text):
    return any(re.search(f, text) for f in FORCE)

segs = re.split(r"\|\||&&|[;|&\n]", cmd)
push_segs = [seg for seg in segs if re.search(r"\bgit\b.*\bpush\b", seg)]
if not push_segs:
    sys.exit(1)
# Anything that can carry data or config between parts of the command
# (pipes, xargs, $ expansions, backticks, redirects, GIT_* env vars such as
# GIT_CONFIG_COUNT, export, env, source, eval) means the whole command is
# judged, fail-closed.
if re.search(r"\||\bxargs\b|\$|`|<|\bGIT_|\bexport\b|\benv\b|\bsource\b|\beval\b", cmd):
    sys.exit(0 if forced(cmd) else 1)
# Otherwise only the segments that hold git ... push are checked, in full
# (including any VAR=value prefix). An unrelated rm -f or grep -f in another
# segment does not count.
sys.exit(0 if any(forced(seg) for seg in push_segs) else 1)
'; then
	printf '%s\n' '{"hookSpecificOutput":{"hookEventName":"PreToolUse","permissionDecision":"deny","permissionDecisionReason":"Force-push is blocked (hard rule: never force-push). To update a pushed branch, merge origin/main into it instead of rebasing, and ask for review before pushing."}}'
fi
exit 0
