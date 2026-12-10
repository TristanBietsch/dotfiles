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

# Token gate. When the whole command parses with certainty and every command
# word is one that never runs its arguments as code, quoted text, heredoc bodies
# and $(...) arguments of the non-git commands are data: rex reply "do not
# push -f", cat <<EOF ... --force ... EOF, git commit -m "explain push -f". Only
# a real git push (the command word is git, the subcommand is push) is judged,
# on its own tokens. Anything uncertain (backtick, subshell, comment, here-string,
# ANSI-C quoting, unknown command word, expansion in the git subcommand, config
# or alias tricks) returns None and the older whole-command checks below run
# unchanged. The gate only ever turns a fail-closed deny into an allow when every
# segment is understood.
GATE_SAFE = SAFE | {"rex", "sleep", "pwd"}
GATE_SKIP = {"do", "then", "else", "elif", "if", "while", "until", "!", "{", "}"}
GATE_DATA = {"for", "select", "case", "done", "fi", "esac"}
GATE_RISKY = r"\.git/config|\.gitconfig|\.config/git|\bremote\.|\bcore\.|\balias\b|\bmirror\b|\bGIT_"
# Per-subcommand allowlist: (short option letters, long options). A git
# segment is understood only when every option is listed for its subcommand.
# Long names match exactly, so abbreviations git accepts (--open, --ext,
# --upload) fail closed; --no-* negations only turn things off. Left out on
# purpose because they run a command or point git at other code: grep -O /
# --open-files-in-pager, diff/log/show --ext-diff/--textconv/--output,
# clone/init --template/--separate-git-dir, -c/--config, -u/--upload-pack/
# --exec, merge/pull/cherry-pick -s/-X/--strategy*, --recurse-submodules.
# difftool, rebase, submodule, bisect, filter-branch are not listed at all.
GIT_LOGDIFF = ("pqsSGLwbnMCRzaU0123456789",
    "--stat --shortstat --numstat --name-only --name-status --oneline --format --pretty"
    " --graph --decorate --all --patch --color --cached --staged --abbrev-commit --date"
    " --author --grep --since --until --after --before --follow --reverse --max-count"
    " --merges --first-parent --word-diff --check --exit-code --quiet --summary --source"
    " --relative --diff-filter --unified --dirstat --raw --left-right --cherry-pick"
    " --topo-order --date-order --show-signature --ignore-all-space --minimal")
GIT_INERT = {
    "status": ("sbuvz", "--short --branch --porcelain --untracked-files --ignored --verbose --ahead-behind --show-stash --long"),
    "log": GIT_LOGDIFF, "diff": GIT_LOGDIFF, "show": GIT_LOGDIFF, "reflog": GIT_LOGDIFF,
    "add": ("Auvnf", "--all --update --verbose --dry-run --force --intent-to-add"),
    "commit": ("amqvsnF", "--all --amend --message --quiet --verbose --signoff --allow-empty --file --fixup --squash --only --author --date --dry-run"),
    "fetch": ("qvpPtan", "--all --prune --prune-tags --tags --quiet --verbose --dry-run --depth --unshallow"),
    "pull": ("qvr", "--rebase --ff-only --ff --autostash --prune --tags --all --quiet --verbose"),
    "checkout": ("bBqft", "--track --quiet --force --detach --orphan --ours --theirs --merge"),
    "switch": ("Cdqft", "--create --force-create --detach --quiet --track --guess --discard-changes"),
    "restore": ("sSWpq", "--staged --worktree --source --patch --quiet --ours --theirs"),
    "branch": ("dDmMaArvlu", "--delete --move --all --remotes --verbose --list --show-current --set-upstream-to --unset-upstream --contains --merged --format --sort --track"),
    "tag": ("adlmn", "--annotate --delete --list --message --sort --contains --points-at"),
    "stash": ("mpuqak", "--message --patch --include-untracked --quiet --all --keep-index --index --staged"),
    "merge": ("mqvn", "--ff --ff-only --squash --abort --continue --message --quiet --verbose --autostash"),
    "rev-parse": ("q", "--abbrev-ref --short --show-toplevel --git-dir --verify --symbolic-full-name --is-inside-work-tree --git-common-dir --show-prefix --quiet --absolute-git-dir"),
    "rev-list": ("n0123456789", "--count --all --max-count --left-right --reverse --first-parent --merges --objects"),
    "ls-files": ("omdsiz", "--cached --others --modified --deleted --stage --exclude-standard --ignored --error-unmatch --full-name"),
    "ls-remote": ("qht", "--heads --tags --refs --quiet --get-url --symref"),
    "grep": ("inwlLEFPvefIhHABC0123456789", "--ignore-case --line-number --word-regexp --files-with-matches --count --extended-regexp --fixed-strings --perl-regexp --cached --untracked --heading --break --show-function --max-depth"),
    "rm": ("rfnq", "--cached --force --dry-run --quiet"),
    "mv": ("fkvn", "--force --dry-run --verbose"),
    "init": ("qb", "--quiet --bare --initial-branch"),
    "clone": ("qbn", "--quiet --branch --depth --single-branch --bare --filter"),
    "blame": ("LwMClsen", "--porcelain --line-porcelain --show-email --date"),
    "describe": ("", "--tags --always --abbrev --dirty --long --exact-match --all --contains"),
    "shortlog": ("nse0123456789", "--summary --numbered --email --all"),
    "cherry-pick": ("nexm", "--continue --abort --skip --edit --mainline --allow-empty"),
    "reset": ("q", "--hard --soft --mixed --keep --merge --quiet"),
    "clean": ("fdxXnq", "--force --dry-run --quiet"),
    "apply": ("Rqv", "--check --stat --reverse --index --cached --3way --numstat --summary --verbose"),
    "worktree": ("fBbd", "--force --detach --lock --orphan --porcelain"),
    # push is judged by forced() first; this gates only what is left.
    "push": ("uqvnd", "--set-upstream --quiet --verbose --dry-run --tags --follow-tags --porcelain --atomic --progress --delete"),
}
GIT_ARG_OPTS = {"-C", "--git-dir", "--work-tree"}
# Global options the gate understands. Anything else before the subcommand
# (-c, --config-env, --exec-path, --namespace...) can change what runs: uncertain.
GIT_GLOBAL_OK = GIT_ARG_OPTS | {"--no-pager", "-P", "--no-optional-locks", "--literal-pathspecs"}

def git_opts_ok(sub, toks):
    # Every option before "--" must be on the allowlist of the subcommand.
    shorts, longs = GIT_INERT[sub]
    for t in toks:
        if t == "--":
            return True
        if t == "-" or not t.startswith("-"):
            continue
        if t.startswith("--"):
            name = t.split("=")[0]
            if name not in longs.split() and not name.startswith("--no-"):
                return False
        elif not all(ch in shorts for ch in t[1:]):
            return False
    return True

def gate_body(s, i):
    # s[i:] follows "$(": return (body, index after the closing paren) or None.
    depth, j, q = 1, i, None
    while j < len(s):
        c = s[j]
        if c == "\\" and q != "\x27":
            j += 2; continue
        if q:
            if c == q:
                q = None
        elif c in "\"\x27":
            q = c
        elif c == "(":
            depth += 1
        elif c == ")":
            depth -= 1
            if depth == 0:
                return s[i:j], j + 1
        j += 1
    return None

def gate_parse(s, subs):
    # Split s into command segments (quotes kept). Bodies of $(...) become
    # segments of their own; subs counts them. None when not certain.
    segs, cur, q, i, pend = [], [], None, 0, []
    while i < len(s):
        c = s[i]
        if q == "\x27":
            cur.append(c)
            if c == q:
                q = None
            i += 1; continue
        if c == "\\":
            cur.append(s[i:i + 2]); i += 2; continue
        if c == "`" or s.startswith("$((", i) or s.startswith("$\x27", i):
            return None
        if s.startswith("$(", i):
            r = gate_body(s, i + 2)
            sub = gate_parse(r[0], subs) if r else None
            if sub is None:
                return None
            segs += sub; subs.append(r[0]); cur.append("$S"); i = r[1]; continue
        if q == "\"":
            cur.append(c)
            if c == q:
                q = None
            i += 1; continue
        if c in "\"\x27":
            q = c; cur.append(c); i += 1; continue
        if c in "()" or s.startswith(("<<<", "<(", ">("), i):
            return None
        if c == "#" and (not cur or cur[-1] in " \t"):
            return None
        m = re.match(r"<<(-?)\s*([\x27\"]?)([A-Za-z_][A-Za-z0-9_]*)\2", s[i:]) if c == "<" and s.startswith("<<", i) else None
        if s.startswith("<<", i) and not m:
            return None
        if m:
            pend.append((m.group(1) == "-", bool(m.group(2)), m.group(3)))
            cur.append(m.group(0)); i += m.end(); continue
        if c == "&" and (s[i - 1:i] in ("<", ">") or s[i + 1:i + 2] == ">"):
            cur.append(c); i += 1; continue   # 2>&1, &>file
        if c in ";&|\n":
            if c == "\n" and pend:
                i += 1
                for dash, quoted, delim in pend:
                    body = []
                    while True:
                        j = s.find("\n", i)
                        line = s[i:] if j == -1 else s[i:j]
                        i = len(s) if j == -1 else j + 1
                        if (line.lstrip("\t") if dash else line) == delim:
                            break
                        if j == -1:
                            return None   # delimiter never found
                        body.append(line)
                    if not quoted and re.search(r"\$\(|\x60", "\n".join(body)):
                        return None       # unquoted heredoc runs substitutions
                pend = []
            else:
                i += 1
            segs.append("".join(cur)); cur = []; continue
        cur.append(c); i += 1
    if q or pend:
        return None
    segs.append("".join(cur))
    return segs

def gate_judge(seg):
    # "ok" (understood, nothing forced), "deny", "push" (real non-forced push
    # that must also pass the substitution rule) or None (not certain).
    import shlex
    try:
        toks = shlex.split(seg)
    except ValueError:
        return None
    pre = seg
    while toks and (re.match(r"^[0-9]*[<>]", toks[0]) or toks[0] in GATE_SKIP):
        toks.pop(0)
    # A VAR=value prefix (GIT_SSH_COMMAND, LD_PRELOAD, PATH...) can make any
    # command run code, and a bare assignment feeds later segments: uncertain.
    if toks and re.match(r"^[A-Za-z_][A-Za-z0-9_]*\+?=", toks[0]):
        return None
    if not toks or toks[0] in GATE_DATA:
        return "ok"
    word = toks[0].split("/")[-1]
    if word not in GATE_SAFE:
        return None
    if word != "git":
        return "ok"
    i = 1
    while i < len(toks) and toks[i].startswith("-"):
        opt = toks[i].split("=")[0]
        if opt not in GIT_GLOBAL_OK:
            return None
        i += 2 if toks[i] in GIT_ARG_OPTS else 1
    sub = toks[i] if i < len(toks) else ""
    if re.search(r"[$\x60{}]", sub) or sub in ("config", "remote"):
        return None
    # Only known-inert subcommands with allowlisted options are data (rebase -x,
    # grep -O, fetch --upload-pack and the like run commands): uncertain.
    if sub not in GIT_INERT:
        return None
    if sub != "push":
        return "ok" if git_opts_ok(sub, toks[i + 1:]) else None
    if any(re.search(r"[$\x60{}]", re.sub(r"@\{[^{}\s,.]*\}", "", t)) for t in toks):
        return None
    text = tame_refs(re.sub(r"[\"\x27\\\\]", "", pre))
    if forced(text):
        return "deny"
    return "push" if git_opts_ok(sub, toks[i + 1:]) else None

def gate():
    subs = []
    segs = gate_parse(raw, subs)
    # Config, alias, mirror or GIT_* anywhere (cp x .git/config; git status)
    # can change what any git segment runs, push or not: uncertain.
    if segs is None or re.search(GATE_RISKY, raw):
        return None
    verdicts = [gate_judge(s) for s in segs]
    if None in verdicts:
        return None
    if "deny" in verdicts:
        return True
    # A substitution beside a push may edit config (cp x .git/config, cat msg):
    # only pure output commands are let through.
    if "push" in verdicts and any(
            not re.match(r"\s*(printf|echo|date)\s[^;&|\n<>]*$", b) for b in subs):
        return None
    return False

_g = gate()
if _g is not None:
    sys.exit(0 if _g else 1)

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
