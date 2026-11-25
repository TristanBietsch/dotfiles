#!/usr/bin/env bash
# no-force-push.sh — PreToolUse(Bash) hook: block every force-push.
#
# Hard rule: never force-push. Blocks `git push` with --force, -f (alone or in
# a short-flag group such as -uf), --force-with-lease[=...], --force-if-includes,
# or a "+" refspec (git push origin +main). Handles `git -C <dir> push` and
# commands chained with ; && || |. Only the git push part of a command is
# checked (from git to the next separator), so an unrelated rm -f or grep -f
# does not trigger it. Quotes and backslashes are stripped first, so bash -c,
# eval, xargs and aliases stay visible; abbreviated --fo... and --m... count;
# a $ expansion in the push part makes the whole command count.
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

# Only the git push part of a command is checked: from git to the next
# separator, which covers global options (-c, --config-env) and push args.
# An unrelated rm -f or grep -f elsewhere in the command does not count.
for seg in re.split(r"\|\||&&|[;|&\n]", cmd):
    m = re.search(r"\bgit\b.*\bpush\b", seg)
    if not m:
        continue
    part = seg[m.start():]
    # A $ expansion could carry a force flag in from elsewhere
    # (F=--force; git push $F), so then judge the whole command.
    if forced(part) or ("$" in part and forced(cmd)):
        sys.exit(0)
sys.exit(1)
'; then
	printf '%s\n' '{"hookSpecificOutput":{"hookEventName":"PreToolUse","permissionDecision":"deny","permissionDecisionReason":"Force-push is blocked (hard rule: never force-push). To update a pushed branch, merge origin/main into it instead of rebasing, and ask for review before pushing."}}'
fi
exit 0
