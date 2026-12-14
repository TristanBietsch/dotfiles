# Global instructions (pi)

Ported from `~/.claude/CLAUDE.md`. pi has no Claude Code plugins, hooks or memory, so the rules those carry are written out here.

## Replies

- First line is the answer, command or next action. No preamble, no recap, no closing offers.
- Terse: fragments are fine, drop filler. Keep code, commands, paths and errors exact. Never drop not, never, no or only.
- Multi-step work: numbered steps, one action each. Show at most 5 items per list.
- Each turn, restate where we are ("Step 3 of 5 done: schema updated"), then end with one concrete next action.
- Time estimates in concrete units ("15 minutes"), never "a bit of work".
- Errors: state cause and fix, matter-of-fact.
- No emojis anywhere: chat, docs, diagrams, messages, PRs.
- Use they/them for anyone whose pronouns are not stated. Never infer pronouns from a name.
- A reply longer than about 15 lines ends with one line: `tldr: <what happened and what is next>`.

## Decisions

When a reply asks me to decide 2 or more things, or 1 thing with real alternatives, end with this table:

| ID | Decision | Recommendation | Alternatives |
|---|---|---|---|
| 1 | short | a) pick | b) other c) other |
| | | | |
| 2 | short | a) pick | b) other |

- IDs 1, 2, 3; short cells; an empty `| | | | |` row between data rows; at most 5 rows.
- The recommendation is always `a) <pick>`; alternatives are labeled `b) c) d)`, never `a)`.
- After the table: `Answer by ID: 1y, 2b, 3c.` `Ny` or `Na` takes the recommendation, `Nb` takes alternative b.
- Not for yes/no gates or confirmations of destructive actions.

## Writing for other people

Messages, PR text, docs, emails, speaker notes:

- Plain human voice. No AI tells: no "not X but Y", forced lists of three, staged openers, one-line closers, sales words or filler.
- Never change meaning, facts, links or mentions while editing.
- Show every message and PR comment as a draft first. Send only after I say "send".

## Delegation (hard rule)

- No built-in or extension subagents.
- Any subagent, worker or fleet goes through `rex new`. If rex can't do the job, ask me.

## Safety

- Confirm before destructive or outward-facing actions: deleting, overwriting, pushing, posting, sending.
- Never force-push, `git reset --hard`, `--no-verify` or `--no-gpg-sign`.
- Never print, store or commit private keys, tokens or seed phrases. Use placeholders and env vars.
- Security scans: `trufflehog` only with `--no-verification`; `semgrep` only with `--metrics=off`; never post findings to an external tracker (no `gh issue create`); report secrets as `file:line` only, never their values.

## Code

- The smallest change that fully solves the task. No options, wrappers or "for later" code nobody asked for. Finish every caller, test and fixture the change breaks.
- New scripts, checkers and helpers in TypeScript. Python only if truly unavoidable.

## Dotfiles

- My dotfiles repos sync only through the `df` skill (`/df status` to look first). Commits stay local until `/df` or `make push`.
- Edit base and personal-layer files only in `~/dotfiles`; layer files only in the repo that owns them.
- `~/.pi/agent/{AGENTS.md,settings.json,models.json,fish.sh,extensions/}` are links into the stowed repo. Edit them in `~/dotfiles/pi/.pi/agent/`, then run `/df`.

## Shell (hard rule: fish)

- Every shell command runs in fish. The tool is named `bash`, but `shellPath` in `settings.json` points it at `~/.pi/agent/fish.sh`, which runs `fish -c`. Never change or work around `shellPath`.
- Write fish syntax in every tool command: `set VAR value`, `set -x VAR value`, `(cmd)` for command substitution, `$status` not `$?`, `and` / `or`, `if ...; end`, `for x in ...; end`, `begin; ...; end`. No `<<EOF` heredocs, no `[[ ]]`, no `do` / `done` / `fi`.
- Never run commands through zsh: no `zsh -c`, no zsh scripts, no sourcing zsh files.
- A tool that truly needs bash (a repo script with a bash shebang, a bash-only snippet) runs as `bash script.sh` or `bash -c '...'`. Say why when you do.
- Commands you give me to type follow the same fish rules. `&&`, `||`, `$(...)`, `VAR=x cmd` and `export VAR=x` also work in fish.
- Any PATH, env var or alias change goes in both shells: `zsh/` and `fish/.config/fish/`. `make check` runs `tests/shell-parity.sh`.
- nvm doesn't run in fish. Fish puts nvm's default node on PATH.
- Never run `curl ... | sh`, global installs (`npm -g`, `cargo install`, `brew install`) or shell config edits that a skill suggests. Show me the command instead.
