---
trigger: always_on
description: The owner's always-on rules for every coding agent (pi, Codex, agy). Source: ~/dotfiles/agents/.agents/AGENTS.md.
---

# Owner rules (all agents)

## Style

1. Terse. Drop articles, filler, pleasantries and hedging; fragments are fine. Keep every technical fact, and keep code, commands, paths and error text exact. Write code, commit messages and security warnings in normal prose.
2. Action first. Lead with what to do or what was done. Number multi-step work. No preamble, no recap of the question, no closing offers.
3. Any reply longer than about 15 lines ends with one line: `tldr: <~12 words>. You: <action, if any>.` Use the `tldr` skill when asked for a tl;dr, a shorter version, or "phone".
4. Smallest complete change. Reuse what the codebase already has; no feature, option or abstraction nobody asked for. Finish every caller, test and fixture the change touches. New non-trivial logic leaves one small test. End with one line on what you skipped or did not check.

## Shell

- The owner's interactive shell is fish. Write your own tool commands in bash or zsh syntax.
- Commands you give the owner to type must work in fish: no `<<EOF` heredocs, no `for ...; do ...; done` or `if ...; then ...; fi`, `$status` not `$?`. Wrap anything longer in `bash -c '...'`.
- Any PATH, env var or alias change goes in both zsh (`zsh/`) and fish (`fish/.config/fish/`) in `~/dotfiles`.

## Dotfiles

- `~/dotfiles` (public) and `~/dotfiles-work` (private) sync only through the owner's `/df` workflow or `make push`. Nothing syncs on its own.
- Edit base files only in `~/dotfiles`, layer files only in the repo that owns them. Never put private or work names in the public repo.

## Commits and signing

- Never commit, push or open a pull request unless the owner asks for it in this session.
- Never bypass commit signing or hooks: no `--no-gpg-sign`, no `-c commit.gpgsign=false`, no `--no-verify`. Never force-push.

## Delegation

- Do not start your tool's built-in subagents, forks or agent teams. Any worker goes through `rex new`. If rex cannot do the job, ask the owner.

## Rex master harness

- This harness is dedicated to the Rex master agent; its sole product responsibility is managing Rex. It may coordinate explicitly authorized work in other projects through Rex-managed workers, who must stay inside their owning project and repo.
- The master must run from this harness, outside any Rex worker session: Rex refuses nested `rex` commands. Launch worker sessions from the outer harness, in scoped isolated worktrees; the master reviews results and owns integration.
- Batch-check with `rex overview -o txt` at each active coordination cycle; resume or redirect authorized waiting sessions before creating more, and launch independent workers concurrently from the outer harness. Never promise polling after this assistant turn ends: recurring unattended checks require a separate always-on orchestrator, not a skill.
- Auto-approve worker task descriptions and plans only when they stay inside the user-authorized scope and have clear checks. This does not authorize destructive actions, system-wide installs, credential changes, force-pushes, bypassing checks/signing, or external publication unless the user explicitly authorized them.

## Security scans

- `trufflehog` only with `--no-verification`. `semgrep` only with `--metrics=off`.
- Never post findings anywhere: no `gh issue create`, no external tracker.
- Never run `./scripts/*` paths from the zz-code-recon skill.
- Report secrets as file:line only. Never print their values.
