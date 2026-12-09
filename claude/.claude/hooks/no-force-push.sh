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
# backslashes are stripped first; abbreviated --for... and --m... count
# (--format and --follow-tags do not). Single-quoted text is left out of the
# fail-closed check only when the parse is certain (no comment, heredoc,
# backtick or open quote) and every command word is on a short list of
# commands that never run their arguments (SAFE), with no git alias or -c.
# A push (seen, or hidden in an expansion) next to $(...), a backtick or a
# variable glued to more text is denied: their output can be a flag.
# Tests: tests/no-force-push.sh.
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
raw = cmd                        # quotes kept: $d\x27f\x27 and "$d"f are glued

def drop_literals(s):
    # Blank out single-quoted spans, which are plain text to the shell. Return
    # None when the parse is not certain: a comment, heredoc or here-string,
    # ANSI-C quoting, a backtick, or a quote left open. The caller then judges the
    # whole command, as before.
    out, i, dq = [], 0, False
    while i < len(s):
        c = s[i]
        if c == "\\":
            out.append(s[i:i + 2]); i += 2; continue
        if c == "`" or (not dq and s.startswith("<<", i)):
            return None
        if c == "\"":
            dq = not dq
        elif not dq and c == "#" and (i == 0 or s[i - 1] in " \t\n;&|()"):
            return None
        elif not dq and c == "\x27":
            if i and s[i - 1] == "$":
                return None
            j = s.find("\x27", i + 1)
            if j == -1:
                return None
            out.append(" "); i = j + 1; continue
        out.append(c); i += 1
    return None if dq else "".join(out)

# Quoted text is dropped only when every command in the line is one that never
# runs its arguments as code. Anything else (a shell, eval, an interpreter
# -c or -e, awk, find -exec, trap, a git alias or -c) keeps it in the check.
SAFE = {
    "git", "grep", "egrep", "fgrep", "rg", "cat", "echo", "printf", "cd", "ls",
    "diff", "cmp", "head", "tail", "wc", "sort", "uniq", "cut", "tr", "jq",
    "mkdir", "touch", "cp", "mv", "rm", "chmod", "ln", "stat", "basename",
    "dirname", "realpath", "true", "false", "test", "trufflehog", "shellcheck",
}
RISKY_GIT = r"\balias\b|--exec|--upload-pack|--receive-pack|\bgit\s+(-c|config|--config-env)\b|\bcore\."

def literals_dropped(raw):
    lit = drop_literals(raw)
    if lit is None or re.search(RISKY_GIT, raw):
        return None
    # Split at ( but not ): text after ) is still arguments. A $( in command
    # position leaves a bare $ word, which is not SAFE, so it fails closed.
    for seg in re.split(r"\|\||&&|[;|&(\n]", lit):
        words = [w for w in seg.split()
                 if not re.match(r"^([A-Za-z_][A-Za-z0-9_]*=|[<>&0-9]+$)", w)]
        if words and words[0].split("/")[-1] not in SAFE:
            return None
    return lit

lit = literals_dropped(cmd)
cmd = re.sub(r"[\"\x27\\\\]", "", cmd)
lit = cmd if lit is None else re.sub(r"[\"\x27\\\\]", "", lit)

# Rewrite forms that look like braces or a + refspec but cannot build a flag:
# git reflog refs (stash@{0}, @{u}: no comma or dot, so never brace expansion),
# and plain ${NAME} / ${NAME[i]} (same as $NAME). No $(date +FMT) exception:
# date can be shadowed (function, ~/.local/bin/date) and -$(date +f) builds -f.
def tame_refs(s):
    return re.sub(r"@\{([^{}\s,.]*)\}", r"@\1", s)

def tame_vars(s):
    # not when glued to more text: ${d}f would read as $df but builds -f
    return re.sub(r"\$\{([A-Za-z_][A-Za-z0-9_]*(\[[0-9@*]+\])?)\}(?![\w\[$\x60+-])", r"$\1", s)

cmd = tame_vars(tame_refs(cmd))
lit = tame_refs(lit)
# lit has single-quoted text blanked, so ${d}\x27f\x27 looks unglued there: only
# rewrite ${NAME} in lit when cmd kept none.
if "${" not in cmd:
    lit = tame_vars(lit)

FORCE = [
    r"--for(c[a-z-]*)?(?![a-z])",           # --force, --force-with-lease, --force-if-includes and abbreviations; not --format or --follow-tags
    r"--m[a-z]*\b",                         # --mirror and any abbreviation; implies force
    r"(^|[\s=,{])-[A-Za-z]*f[A-Za-z]*\b",   # -f, -uf, -fu (also inside {-f,})
    r"(^|[\s=:,{])\++[^\s:+]",              # +refspec, also inside -c remote.x.push=+... or {+main,}; ++ too ($(date ++main) prints +main)
    r"(^|[\s=:,{])(-[A-Za-z-]*|\++)[$\x60]", # flag or refspec built by expansion: -$x, -u$x, --$(...), +$x, -`...`
    r"remote\.[^\s=]*\.(push|mirror)\b",    # refspec or mirror set through git -c / --config-env
    r"\bpush\.default\b",
    r"--no-v[a-z]*",                        # --no-verify (and abbreviations) skips the pre-push guard
    r"(?i)\bcore\.hookspath\b",             # hooks pointed elsewhere skip it too
    # The global guard lives in ~/.config/git: a different HOME or config, or
    # a cleared environment, skips it.
    r"\b(HOME|XDG_CONFIG_HOME|GIT_DIR|GIT_CONFIG[A-Z_]*)=",
    r"\benv\s+(-\S+\s+)*(-[a-zA-Z]*[iu]\b|--ignore-environment|--unset)",
    # Deleting the default branch loses history like a force-push does.
    r"\bpush\b[^;&|\n]*\s\+?:(refs/heads/)?(main|master)\b",
    r"\bpush\b[^;&|\n]*\s(--delete|-[A-Za-z]*d[A-Za-z]*)\b[^;&|\n]*\b(main|master)\b",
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
# git or push as a word, or a fragment of them glued to an expansion
# (g$(echo i)t, pu{s,}h, $(echo pu)sh). Bare "gi"/"pu" substrings matched
# login, plugin, input, output, origin, config: far too broad.
GITLIKE = (r"\bgit\b|\bpush\b|\b(g|gi|p|pu|pus)[$\x60{]"
           r"|[)\x60}](i|it|t|u|us|ush|s|sh|h)\b")
# Code run by an interpreter can build git push from strings ("git pu" + "sh"),
# so there any gi/pu inside a quoted span counts.
INTERP = (r"(^|[\s;&|(/])(ba|z|da|k)?sh(?=\s|$|<)|\beval\b|\btrap\b|\bxargs\b|\bpython[0-9.]*\b|\bnode\b"
          r"|\bdeno\b|\bbun\b|\bperl\b|\bruby\b|\b[gnm]?awk\b|\bosascript\b|-exec\b|\bsource\b")
QUOTED = r"\x27[^\x27]*\x27|\"(?:[^\"\\\\]|\\\\.)*\""
interp_git = bool(re.search(INTERP, raw)) and any(
    re.search(r"gi|pu", q) for q in re.findall(QUOTED, raw))

def gitlike(text):
    return bool(re.search(GITLIKE, text)) or interp_git

# Brace expansion ({a,b}, {1..3}) or a ${...} with an operator (plain ${NAME}
# was rewritten above) builds flags the patterns cannot see (--{force,},
# ${x/a/-f}), so next to anything git- or push-like it is denied outright.
# Plain braces ({}, {print $1}, {name, version}) are not expansion.
BRACE_EXP = r"\{[^{}\s]*(,|\.\.)[^{}\s]*\}|\$\{"
if re.search(BRACE_EXP, lit) and gitlike(lit):
    sys.exit(0)

# A push may be hidden in an expansion: in the command word (g$(echo i)t) or in
# the git subcommand slot after its global options (git -C d pu$(echo s)h).
GIT_OPT_ARG = r"-C|-c|--git-dir|--work-tree|--namespace|--config-env|--exec-path"
WRAPPERS = {"command", "builtin", "exec", "nohup", "nice", "time", "sudo", "doas",
            "env", "caffeinate", "stdbuf", "unbuffer"}

def hidden_push(text):
    # Split outside quotes when the parse allows, so sed "s|$a|b|" is one command.
    parts = split_unquoted(raw)
    if parts is None:
        segs = re.split(r"\|\||&&|[;|&(\n]", text)
    else:
        segs = [s for p in parts for s in re.split(r"\(", re.sub(r"[\"\x27\\\\]", "", p))]
    for seg in segs:
        words = seg.split()
        # Skip VAR=value prefixes and wrappers that run their arguments
        # (command $G push, nohup $G push), with their own -options.
        while words and (re.match(r"^[A-Za-z_][A-Za-z0-9_]*=", words[0])
                         or words[0].split("/")[-1] in WRAPPERS
                         or (words[0].startswith("-") and len(words) > 1)):
            words.pop(0)
        if words and re.search(r"[$\x60{}]", words[0]):
            return True
        for j, w in enumerate(words):
            if w.split("/")[-1] != "git":
                continue
            i = j + 1
            while i < len(words) and words[i].startswith("-"):
                i += 2 if re.fullmatch(GIT_OPT_ARG, words[i]) else 1
            if i < len(words) and re.search(r"[$\x60{}]", words[i]):
                return True
    return False

# Expansions whose output can become a flag the patterns cannot read: command
# substitution ($(...), backticks) or a variable glued to more text ($d"f",
# ${d}\x27f\x27, "$a$b"). A variable that ends its word ("$x", ${A[0]}") is fine.
GLUED = r"\$(\{[^}]*\}|[A-Za-z_][A-Za-z0-9_]*(?![A-Za-z0-9_])|[0-9?#@*!$-])(?![\x22]?(\s|[;&|)<>]|$))"

def opaque(lit, raw):
    return re.search(r"\$\(|\x60", lit) or re.search(GLUED, raw)

def split_unquoted(s):
    # Split at ; & | newline outside quotes. None when a quote is left open.
    segs, cur, q, i = [], [], None, 0
    while i < len(s):
        c = s[i]
        if c == "\\" and q != "\x27":
            cur.append(s[i:i + 2]); i += 2; continue
        if q:
            if c == q:
                q = None
        elif c in "\"\x27":
            q = c
        elif c in ";&|\n":
            segs.append("".join(cur)); cur = []; i += 1; continue
        cur.append(c); i += 1
    segs.append("".join(cur))
    return None if q else segs

def push_scope():
    # The push segments alone, when they can be judged alone: certain parse,
    # nothing that carries data between commands (pipe, xargs, redirect, env,
    # config...) and no expansion inside a push segment. Otherwise None: judge
    # the whole command, as before. Anything that can run code or change state
    # outside its own segment also means None: command substitution or a
    # backtick anywhere (even quoted: "$(git config ...)"), an interpreter,
    # a function definition (git() {...} shadows git) or `. file`.
    if drop_literals(raw) is None or re.search(r"\$\(|\x60", raw) or re.search(INTERP, raw):
        return None
    if re.search(r"[\w.:-]\s*\(\s*\)|\bfunction\s|(^|[;&|\s])\.\s", raw):
        return None
    # Words like xargs, eval, git config, .git/config count even inside quotes;
    # only a | < > inside quotes (sed "s|a|b|") is text, not a pipe or redirect.
    unquoted = re.sub(QUOTED, " ", raw)
    words = INDIRECT.replace(r"\||", "").replace(r"|\$|`|<|>|", "|")
    if re.search(words, raw) or re.search(r"[|<>]", unquoted):
        return None
    segs = split_unquoted(raw)
    if segs is None:
        return None
    ps = [s for s in segs if re.search(r"\bgit\b.*\bpush\b", re.sub(r"[\"\x27\\\\]", "", s))]
    if not ps or any(re.search(r"[$\x60{}]", s) for s in ps):
        return None
    return [re.sub(r"[\"\x27\\\\]", "", s) for s in ps]

if (re.search(r"\bpush\b", lit) and re.search(INDIRECT, lit)) or (
    re.search(EXPANSION, lit) and (gitlike(lit) or hidden_push(cmd))
):
    # push inside a filename (no-force-push.sh) or a field (pushedAt) is not a
    # git push; push as its own word is ($G push), and so is git hidden in an
    # expansion (hidden_push).
    pushing = (re.search(r"(^|[\s;&|(])push($|[\s;&|)])", lit)
               or (re.search(r"\bpush\b", lit) and re.search(r"\bgit\b", lit))
               or hidden_push(cmd) or interp_git)
    if not pushing:
        sys.exit(1)
    scope = push_scope()
    if scope is None:
        sys.exit(0 if forced(cmd) or opaque(lit, raw) else 1)
    # An expansion or -f elsewhere (cd "$HOME", rm -f, $(cat msg)) cannot reach
    # a push segment that has none of its own.
    sys.exit(0 if any(forced(s) for s in scope) else 1)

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
