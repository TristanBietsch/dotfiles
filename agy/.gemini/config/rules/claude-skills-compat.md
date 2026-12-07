---
trigger: always_on
description: "Compatibility mapping for running Claude-authored Agent Skills in Antigravity (resolves CLAUDE_SKILL_DIR, Claude tool names, and skill cross-references)."
---

# Claude-Authored Skills Compatibility (Antigravity)

Many skills under `~/.agents/skills/` and `~/.claude/skills/` were written for Claude Code conventions. When following any skill:

- **`${CLAUDE_SKILL_DIR}`**: Antigravity does not set this environment variable in `run_command`. Resolve `${CLAUDE_SKILL_DIR}` to the absolute directory containing that skill's `SKILL.md` (for example `~/.agents/skills/<name>` or `~/.claude/skills/<name>`) before running scripts.
- **`Skill` tool / cross-skill loading**: Antigravity has no `Skill` tool. When a skill instructs you to load another skill (for example `load /msg (Skill tool, skill: msg)` or `Call the Skill tool for "<name>"`), read that skill's `SKILL.md` with `read_file` (from its `<skills>` path, `~/.agents/skills/<name>/SKILL.md`, or `~/.claude/skills/<name>/SKILL.md`) and follow it.
- **Tool name mapping**:
  - `Bash` (including `run_in_background`) -> `run_command` + `manage_task`
  - `Read` -> `read_file`, `Edit` / `MultiEdit` -> `edit_file`, `Write` -> `write_file`
  - `Glob` / `Grep` -> `run_command` (`rg`, `find`, `ls`)
  - `AskUserQuestion` -> `ask_question`
  - `Agent` / `Task` / `Workflow` -> `invoke_subagent` / `run_workflow`
  - `WebSearch` / `WebFetch` -> `search_web`
- **YAML `hooks:` in `SKILL.md`**: Antigravity does not execute Claude Code `hooks:` embedded in `SKILL.md` frontmatter. Follow the skill's written guardrails directly.
- **Layer files**: When a skill references `~/.claude/<skill>.*.md` (such as `df` or `rex`), read those files with `read_file` as instructed.
