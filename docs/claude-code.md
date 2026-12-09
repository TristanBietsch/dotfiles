# Claude Code commands

Notes on commands used on 2026-12-09. Checked against code.claude.com/docs (commands, settings reference, code review) on Claude Code 2.1.341.

## /focus

Turns on focus view. It shows your last prompt, a one-line summary of tool calls with edit diffstats, and the final response. Mid-turn text is hidden.

- Turn it off: run `/focus` again.
- In the terminal it needs fullscreen rendering and persists across sessions.
- The `viewMode` setting overrides it.

## /tui

`/tui <classic|fullscreen>` sets the renderer and relaunches into it. With no argument it prints the active renderer. The active one was `fullscreen`. `default` is accepted as a name for the classic renderer.

## /fewer-permission-prompts

Scans recent transcripts for common read-only Bash and MCP calls, then adds a prioritized allowlist to the project `.claude/settings.json`.

Setup here:

- `~/.claude/settings.json` is a stow symlink to `~/dotfiles-work/claude/.claude/settings.json`.
- Allowlist entries belong in the base `~/dotfiles/claude/.claude/settings.json`, not in the symlink target. They go live with `/df`.
- The 2026-12-09 proposal is in `~/Documents/specs/permissions/allowlist-proposal.md`. Nothing from it is applied yet.

## /code-review

`/code-review [low|medium|high|xhigh|max|ultra] [--fix] [--comment] [target]` reviews the current diff for correctness bugs. A target can be a PR number, branch or path. `/review` is an alias.

- In a terminal session the review runs in the background, and findings arrive in the conversation when it finishes.
- With no level given it reuses the last level you typed.
- `--fix` applies findings. `--comment` posts them on the PR.
- `ultra` runs a cloud review, billed. Only run it when you ask for it.

Used on 2026-12-09 on the current branch diff at a chosen effort level.

## Phone notifications when Claude decides

The setting is `agentPushNotifEnabled`. In `/config` it shows as **Push when Claude decides**. When on, Claude may send a notification to your phone, for example when a long task finishes.

- It does nothing on its own. It needs the Claude mobile app and Remote Control connected (see "Mobile push notifications" in the Remote Control docs).
- Default is unset, which means the value saved to your account, or `false`.
- Unverified: whether it is set in this repo's `settings.json`. Not checked.
