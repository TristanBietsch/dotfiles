#!/usr/bin/env bash
# shellcheck disable=SC2016 # test commands are data: $(...) must stay unexpanded
# Tests for claude/.claude/hooks/no-force-push.sh: force-pushes stay denied,
# commands that only look like them pass.
set -euo pipefail
cd "$(dirname "$0")/.."
HOOK=$PWD/claude/.claude/hooks/no-force-push.sh
fail=0

check() { # check <deny|allow> <command>
	local want=$1 cmd=$2 got
	got=$(jq -n --arg c "$cmd" '{tool_input:{command:$c}}' | bash "$HOOK" |
		jq -r '.hookSpecificOutput.permissionDecision // empty')
	[[ $got == deny ]] || got=allow
	if [[ $got == "$want" ]]; then echo "    ok    $want: $cmd"; else echo "    FAIL  want $want got $got: $cmd"; fail=1; fi
}

# Force-pushes, including known bypass attempts.
check deny 'git push --force'
check deny 'git push -f origin main'
check deny 'git push -uf origin main'
check deny 'git push --force-with-lease'
check deny 'git push --force-if-includes origin main'
check deny 'git push --for origin main'
check deny 'git push origin +main'
check deny 'git push --mirror'
check deny 'git push --m'
check deny 'git -C ~/repo push -f'
check deny 'git -c remote.origin.push=+refs/heads/*:refs/heads/* push'
check deny 'GIT_CONFIG_COUNT=1 GIT_CONFIG_KEY_0=remote.origin.push GIT_CONFIG_VALUE_0=+refs/heads/main git push'
check deny "echo \"it's\" && git pu\$(echo s)h -f && echo 'x'"
check deny "'g'\$(echo i)t push -f"
check deny "git push '-f'"
check deny "/bin/bash -c 'git pu{s,}h -f'"
check deny "bash<<<'git pu\$(echo s)h -f'"
check deny "python3 -c 'import os; os.system(\"git pu\$(echo s)h -f\")'"
check deny "awk 'BEGIN{system(\"git pu{s,}h -f\")}'"
check deny "git -c alias.p='!git pu\$(echo s)h -f' p"
check deny "trap 'git pu\$(echo s)h -f' EXIT"
check deny "\$(echo bash) -c 'git pu\$(echo s)h -f'"
check deny "echo ok; (bash -c 'git pu{s,}h -f')"
check deny $'echo x # don\'t\ngit pu$(echo s)h -f; echo \'y\''
check deny $'cat <<EOF\nit\'s\nEOF\ngit pu$(echo s)h -f; echo \'y\''
check deny 'git status && git push -f'
check deny 'git push -f 2>&1 | tail -5'
check deny 'g$(echo i)t push -f'
check deny 'git pu$(echo s)h -f'
check deny 'git pu{s,}h -f'
check deny 'git push --{force,}'
check deny 'git push -{u,f}'
check deny 'git push {-f,}'
check deny "bash -c 'git push -f'"
check deny "bash -c 'git pu\$(echo s)h -f'"
check deny "sh -c 'git push --{force,}'"
check deny "eval 'git push -f'"
check deny 'echo origin | xargs git push -f'
check deny $'git pu\\\nsh -f'
check deny 'git push origin $(date ++main)'
check deny 'git push origin $(date +%z)'
check deny 'git push origin $(date +-f)'
check deny 'git push origin $(date +--force)'
check deny 'git push origin -$(date +f)'
check deny 'git push origin --$(date +force)'
check deny 'date() { echo -f; }; git push origin $(date +Y)'
check deny 'x=f; git push origin -$x'
check deny 'x=f; git push origin -u${x}'
check deny 'x=main; git push origin +$x'
check deny 'git push origin -`echo f`'
check deny 'd=-; git push origin ${d}f'
check deny 'd=-; git push origin "${d}"f'
check deny 'd=-; e=f; git push origin ${d}${e}'
check deny 'p=+; git push origin ${p}main'
check deny 'd=-; git push origin ${d}-force'
check deny "d=-; git push origin \${d}'f'"
check deny "d=-; git push origin \${d}'f' && echo \"\${PIPESTATUS[0]}\""
check deny 'd=-; git push origin $d"f"'
check deny 'd=-; git push origin "$d"f'
check deny "d=-; git push origin \$d'f'"
check deny 'a=-; b=f; git push origin "$a$b"'
check deny "git push origin \$(printf '\\x2df')"
check deny 'git push origin `printf -- -f`'
check deny 'git push origin $(git branch --show-current)'
check deny "git p\$(echo u)sh \$d'f'"
check deny "bash -c 'git p\$(echo u)sh \$d\"f\"'"
check deny 'git -C ~/r $(echo push) $d"f"'
check allow 'git push origin "$BRANCH"; echo "exit=$?"'
check allow 'git push origin HEAD 2>&1 | tail -3; echo "${PIPESTATUS[0]}"'
check allow 'cd "$HOME/dotfiles" && git log --format="%h $USER" -1'
check deny 'git push origin "${x/a/-f}"'
check deny 'git push origin ${x,,} -f'
check deny 'git push origin stash@{0} -f'

# Not force-pushes.
check allow 'git push origin master'
check allow 'git push -u origin feat'
check allow 'git status && rm -f x && git push origin main'
check allow "git log --format='%h %s' -- claude/.claude/hooks/no-force-push.sh"
check allow "git commit -q -m 'x' && git log -1 --format='%h %s' && git push origin HEAD:master 2>&1 | tail -15"
check allow "cd ~ && CMD=\$(jq -r '.statusLine.command' ~/.claude/settings.json); echo '{\"session_id\":\"x\",\"model\":{\"display_name\":\"Opus\"}}' | cat -v"
check deny "node -e 'require(\"child_process\").execSync(\"git pu\" + \`\${\"s\"}h -f\`)'"
check allow "grep -cE '\\b[CDGU]0[A-Z0-9]{8,10}\\b' ~/dotfiles/claude/.claude/settings.json; git -C ~/dotfiles diff > /tmp/p; grep -F -f <(grep -v '^#' ~/dotfiles-work/work/public-deny.txt) /tmp/p"
check allow 'cd ~/dotfiles && git branch backup/pre-rewrite-$(date -u) HEAD && git reset --keep origin/master && git status -sb | head -3'
check allow 'git commit -q --no-edit && ./work/sync.sh 2>&1 | tail -15; echo "exit=${PIPESTATUS[0]}"'
check allow 'git stash show -p stash@{0} | git apply --check -R 2>&1 | head -3; echo "applied=$?"'
check allow 'git status -sb | head -1; git diff --stat stash@{0} HEAD -- zsh/.zprofile | tail -1'

# Force-pushes next to unrelated expansions, -f or quoted | still deny.
check deny 'git push origin main -f'
check deny 'git push --force-with-lease=main:abc'
check deny 'git push origin +HEAD:main'
check deny 'for b in a; do git push -f origin $b; done'
check deny "sed -i '' \"s|a|b|\" x && git push -f origin main"
check deny 'git commit -m "$(cat m)" && git push --force-with-lease'
check deny 'cd "$HOME/r" && git push origin "$B" -f'
check deny "x=\$(printf '\\x2df'); git push origin \$x"
check deny 'G=git; $G push -f'
check deny 'find . -exec git push -f {} +'
check deny 'rm -rf a; git push origin +main'
# Code that runs outside its own segment keeps the whole command in the check:
# a function that shadows git, a wrapper before $G, a substitution that edits
# config, an interpreter. These stay fail-closed even with a clean push segment.
check deny 'git() { command git "$@" --force; }; git push origin main'
check deny 'function git { command git "$@" --force; }; git push origin main'
check deny 'G=g; I=it; command $G$I push origin main -f'
check deny 'G=git; P=push; $G $P -f'
check deny 'x="$(cp evil.cfg .git/config)"; git push origin main'
check deny "git commit -m \"\$(python3 -c 'open(\".g\"+\"it/con\"+\"fig\",\"a\").write(\"x\")')\" && git push"
check deny 'git commit -m "$(cat msg.txt)" && git push'
check deny 'git push origin main && echo "pushed $(git rev-parse --short HEAD)"'
check deny "find . -name '*.sh' -exec shellcheck {} +; git push"
# The pre-push guard (git/.config/git/hooks/no-force-push) must not be skipped.
check deny 'git push --no-verify origin main'
check deny 'git push origin main --no-verif'
check deny 'git -c core.hooksPath=/dev/null push origin main'
check deny 'GIT_CONFIG_COUNT=1 GIT_CONFIG_KEY_0=core.hooksPath GIT_CONFIG_VALUE_0=/tmp git push'
check allow 'git commit --no-verify -m x && git push origin main'
check deny 'HOME=/tmp git push origin main'
check deny 'GIT_CONFIG_GLOBAL=/dev/null git push origin main'
check deny 'env -i PATH=/usr/bin git push origin main'
check deny 'git push origin :main'
check deny 'git push origin --delete master'
check deny 'git push -d origin main'
check allow 'git push origin --delete feat-old'
check allow 'git branch -d old && git push origin main'

# No push, or a push segment with nothing forced: -f, $ and braces elsewhere
# do not count; gi/pu inside other words (login, input) do not either.
check allow 'for f in *.log; do rm -f "$f"; done; echo output'
check allow 'tail -f "$LOG" | grep -i login'
check allow 'echo "$(date +%s)" > input.txt'
check allow "awk '{print \$1}' input.txt | sort -u"
check allow 'for f in *.md; do echo "${f%.md}"; done; echo input'
check allow 'for d in */; do (cd "$d" && git pull -f); done'
check allow 'cd "$HOME/x" && git push origin main'
check allow "sed -i '' \"s|\$HOME/old|\$HOME/new|\" a.conf && git push origin main"
check allow 'for f in a b; do sed -i "" s/a/b/ "$f"; done && git push origin main'
check allow 'gh pr view 12 && git push -u origin feat'
check allow 'gh pr view --json pushedAt'
check allow 'cat "$HOME/.claude/hooks/no-force-push.sh" | wc -l'
check allow "grep -n remote .git/config; echo \"x: \$(git grep -c -I -E -f <(grep -v '^#' deny.txt) -- . | wc -l)\"; git remote -v | head -2"

# Token gate (false positives seen in practice): words in quoted text, heredoc
# bodies, rex commands and output-only $(...) are data; real pushes still judged.
check deny 'command git push -f origin main'
check deny 'git push origin +HEAD:main'
check deny 'cd x && git push --force-with-lease'
check deny '(git push -f)'
check deny 'git -C ~/dotfiles push --force origin master'
check deny 'rex rm -force abc && git push -f'
check deny 'echo "$(git push -f)"'
check deny $'cat <<EOF\nnotes\nEOF\ngit push -f'
check deny "git rebase -x 'git push -f' main"
check deny 'git rebase --exec "git push --force" main'
check deny "git submodule foreach 'git push -f'"
check deny "git bisect run sh -c 'git push -f'"
check allow 'rex reply abc123 -- "please do not push or rebase; never git push --force, use -f? no"'
check allow 'rex reply abc -- "push $HOME/x then git rebase"'
check allow 'rex rm -force abc'
check allow 'rex rm -force abc && git push origin main'
check allow 'for i in a b; do rex send $i "$(printf "hi\n")"; done; echo push'
check allow 'for i in a b; do rex send $i "$(printf "hi\n")"; done && git -C ~/dotfiles push origin HEAD:master'
check allow 'git -C ~/dotfiles push origin HEAD:master && rex rm -force x'
check allow 'git commit -m "docs: explain push -f ban" && git push origin main'
check allow 'echo "git push --force is bad"'
check allow $'cat <<EOF\ngit push --force is blocked\nEOF'
check allow $'cat > f.md <<\'EOF\'\nnever use --force with push $(x)\nEOF'
check allow 'grep -f pats push.txt && git push origin feat'
check allow "node -e 'console.log(!!process.argv[1])' && git push origin main"

# Gate hardening (security review): env assignments, global git options other
# than -C/--git-dir/--work-tree, upload-pack (and its -u / abbreviated forms)
# and config-like words anywhere make the gate uncertain for every git
# segment, not only push, so the strict whole-command checks run.
check deny "GIT_SSH_COMMAND='sh -c \"git push -f\"' git fetch"
check deny 'LD_PRELOAD=/tmp/x.so git status && git push -f'
check deny 'LD_PRELOAD=/tmp/evil.so git status; git push origin main -f'
check deny 'git -c remote.origin.push=+HEAD:main push'
check deny "git -c alias.p='push -f' p"
check deny 'git --config-env=remote.origin.push=X push'
check deny "git fetch -u 'sh -c \"git push -f\"' origin"
check deny "git ls-remote --upload-pack='git push -f; git-upload-pack' origin"
check deny "git ls-remote --upload='git push -f' origin"
check deny 'env VAR=x git push -f'
check deny 'cp evil.cfg .git/config; git status; git push -f'
check deny 'git --exec-path=/tmp/evil status && git push -f'

# Per-subcommand option allowlist: an option that runs a command (or is not
# listed) makes the gate uncertain, so quoted push text beside it is judged.
check deny "git grep -O'git push -f' x"
check deny "git grep -iO'git push -f' x"
check deny "git grep --open-files-in-pager='git push -f' x"
check deny "git grep --open='git push -f' x"
check deny 'git clone --template=/tmp/t r && echo "git push -f"'
check deny 'git clone -c core.x=y r && echo "git push -f"'
check deny 'git clone --config=a.b=c r && echo "git push -f"'
check deny 'git commit -c HEAD && echo "git push -f"'
check deny 'git merge -s evil main && echo "git push -f"'
check deny 'git merge -X ours main && echo "git push -f"'
check deny 'git pull -s evil && echo "git push -f"'
check deny 'git pull --strategy=evil && echo "git push -f"'
check deny 'git cherry-pick -X ours abc && echo "git push -f"'
check deny 'git log -p --ext-diff && echo "git push -f"'
check deny 'git log -p --ext && echo "git push -f"'
check deny 'git diff --textconv && echo "git push -f"'
check deny 'git show --output=x && echo "git push -f"'
check deny 'git diff -O order && echo "git push -f"'
check deny 'git fetch --upload=x origin && echo "git push -f"'
check deny 'git difftool -x evil && echo "git push -f"'
check deny 'git push --receive-pack=x origin main && echo "git push -f"'
check allow 'git log --oneline -5 && git diff --stat && git push origin main'
check allow 'git grep -n "push -f" -- docs && git push origin feat'

exit "$fail"
