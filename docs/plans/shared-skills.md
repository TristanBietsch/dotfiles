# Shared skills library: spec and plan

Status (2026-12-10): steps 1-7 built. 19 skills shared; agy follows the links through `skills.json` (`~/.agents/skills`), so the open-decision 2 fallback was not needed. Added a shared rules file, `agents/.agents/AGENTS.md`, linked to pi, Codex and agy.

Goal: one set of reviewed skills that Claude Code, pi, Codex and agy load from the same files, without exposing unreviewed skills to a tool that was never reviewed for them.

## 1. What each tool does today

| Tool | Global skills | Project skills | Format | Symlinks |
|---|---|---|---|---|
| Claude Code | `~/.claude/skills/<name>/SKILL.md` (plus plugins, enterprise) | `.claude/skills/`, nested `.claude/skills/`, `--add-dir` | Agent Skills plus extra fields: `hooks`, `allowed-tools`, `disable-model-invocation`, `argument-hint`, `model`, `context`, `agent`, `paths` and more | Yes: a skill entry "can be a symlink to a directory elsewhere on disk" |
| pi 1.9.0 | `~/.pi/agent/skills/`, `~/.agents/skills/`, `skills` array in `~/.pi/agent/settings.json`, `--skill <path>` | `.pi/skills/`, `.agents/skills/` from cwd up to the repo root | Agent Skills spec; honors `disable-model-invocation`, parses and ignores `allowed-tools` | Yes, for both files and directories |
| Codex 0.167.1 | `~/.agents/skills/`, `/etc/codex/skills`, bundled system skills in `~/.codex/skills/.system` | `.agents/skills/` from cwd up to the repo root | `name` and `description` required; optional `agents/openai.yaml` (for example `policy.allow_implicit_invocation`) | Yes, per docs ("supports symlinked skill folders") |
| agy 1.5.25 | `~/.gemini/config/` (global discovery), plus entries listed in a global `skills.json` | `.agents/skills/*/SKILL.md` (also `.agent/`, `_agents/`) from cwd up to the repo root, plus `.agents/skills.json` | `name` and `description` required | Not documented. Must be tested (step 3) |
| rex | `~/.config/rex/skills/<name>/SKILL.md` (daemon flag `-skills-dir`) | none | reads `description` only; name is the folder name, `[a-z0-9-]`, max 64 | **No.** It skips symlinked skill folders and refuses a symlink anywhere inside a skill |

Evidence (read this session):

- Claude Code: https://code.claude.com/docs/en/skills (locations, precedence, symlinks, frontmatter). It does not list `~/.agents/skills`.
- pi: `@earendil-works/pi-coding-agent/docs/skills.md` ("Pi also supports the Agent Skills locations `~/.agents/skills/` and `.agents/skills/`"), `docs/settings.md:160` (`skills` array), `dist/core/skills.js:142-176` (follows symlinks with `statSync`), `dist/core/package-manager.js:2202` (`~/.agents/skills`). I also ran pi's `loadSkills` against a stow-made symlinked skill folder in a scratch dir: it loaded with no diagnostics.
- Codex: https://developers.openai.com/codex/skills (now redirects to learn.chatgpt.com/docs/build-skills) and the config reference: `[[skills.config]]` with `name` or `path` and `enabled`. No setting adds extra skill directories. Duplicate names are not merged. `~/.codex/skills/` holds only `.system/` on this machine.
- agy: bundled skill `~/.gemini/antigravity-cli/builtin/skills/agy-customizations/SKILL.md` (discovery and priority), `docs/skills.md` (format), `docs/json_configs.md` (`skills.json`: `entries[].path` accepts `~/`, scanned one level deep, with `include_only` and `exclude`).
- rex: `internal/features/skills/skills.go` (`List`: "symlinks are not followed"), `stage.go` (`Stage` copies regular files only and writes a Claude `--plugin-dir`), `internal/catalog/settings/registry.go` (`spawn_skills`: "start Claude Code with --plugin-dir"). `REX_AGENT=1 rex skills` prints `count=0 dir=~/.config/rex/skills`.
- Spec: https://agentskills.io/specification. `name` is 1-64 characters, lowercase letters, digits and hyphens, and "Must match the parent directory name". `description` is 1-1024 characters. Optional fields: `license`, `compatibility`, `metadata`, `allowed-tools` (experimental).

## 2. Common format and what breaks it

The common ground is a folder `<name>/SKILL.md` with `name` and `description` frontmatter, and `~/.agents/skills/` as the global location. pi and Codex read that location natively. agy reads it through one `skills.json` entry. Claude Code reads only `~/.claude/skills/`, which is already in place.

Portability problems, from a scan of `~/.claude/skills/*` (following symlinks):

| Problem | Effect elsewhere | Skills affected today |
|---|---|---|
| `disable-model-invocation: true` | Codex and agy do not read it, so a manual-only skill would auto-load there | `rex` |
| `hooks:` in frontmatter | Claude only. Elsewhere the guard hooks silently do not run | `rex` |
| `allowed-tools` | Ignored by pi; Claude-specific meaning | all `openspec-*` (harmless) |
| `name` with a colon, or a name that differs from the folder | Breaks the spec; other tools warn or skip | `software-architecture` (`name: ddd:software-architecture`) |
| Claude-only tool names in the body (`AskUserQuestion`, `TodoWrite`, `subagent_type`, the Artifact tool) | Other agents have no such tool; the step fails or gets improvised | `boilerplate`, `standup`, `tldr`, `prompt-engineering`, `qa`, `sign-batch` |
| `~/.claude` paths, `CLAUDE.md`, `$CLAUDE_SKILL_DIR`, `CLAUDE_*` env vars | Wrong path or empty variable in other tools | `df`, `rex`, `terminal-title`, the on-chain dev skill, the agent-manager skills linked from outside this repo |
| Codex-only `agents/openai.yaml` | Ignored elsewhere; already excluded at vendor time | `grilling`, `qa`, `request-refactor-plan` |

The word "artifact" in `openspec-*` is OpenSpec's own term, not the Claude tool. Those skills need the `openspec` CLI.

Clean candidates (no hits): `grilling`, `write-a-prd`, `request-refactor-plan`, `postgres`, `vulnhunter`, `zz-code-recon`, `openspec-*`. Each still needs its per-tool review (section 5) before it is shared.

## 3. Design

Keep one canonical copy where skills already live. Share them by adding links. Nothing moves, and nothing new is installed.

1. **Canonical files stay put**: `claude/.claude/skills/<name>/` (vendored by `claude-skills sync` or written by hand) and `claude-<layer>/.claude/skills/<name>/` for layers. `claude-skills` and `INSTALLED*.md` stay as they are.
2. **New stow package `agents/`**: `agents/.agents/skills/<name>` is a committed relative symlink to `../../../claude/.claude/skills/<name>`. This folder is the share list. A skill is shared only if its link exists here. `scripts/link.sh` stows it as `~/.agents/skills/<name>`. A scratch test with stow 2.4.1 `--no-folding` linked it correctly and pi loaded it.
3. **pi and Codex**: no config. Both scan `~/.agents/skills/` by default.
4. **agy**: add `agy/.gemini/config/skills.json` with `{"entries":[{"path":"~/.agents/skills"}]}`. Stow it like other agy files. It is not per-machine; `scripts/per-machine.txt` lists only the agy CLI `settings.json`.
5. **Claude Code**: no change. It keeps reading `~/.claude/skills/`, so it does not see each skill twice.
6. **Claude plugin skills: exclude.** They live in versioned cache paths, update with their marketplace, are namespaced `plugin:skill`, and were reviewed only for Claude; many call Claude-only tools. To share one, vendor it into `skills.tsv` at a pinned SHA first, review it, then link it.
7. **rex: leave out.** rex skills feed only Claude sessions (through `--plugin-dir`), and rex refuses symlinks, so linking cannot work. Its library stays a separate opt-in set. If wanted later, copy a skill in with `cp -R` (no links).
8. **Skills linked in from outside this repo** (the agent-manager skills in `~/.claude/skills`) stay Claude-only. They use Claude paths and tools.

Project scope is out of scope. In a repo, `.agents/skills/` already works for pi, Codex and agy.

## 4. Public and private split

- Public `~/dotfiles`: the `agents/` package, the agy `skills.json`, links to personal and public third-party skills only.
- Private `~/dotfiles-work`: layer package `agents-<layer>/.agents/skills/<name>` linking to `../../../claude-<layer>/.claude/skills/<name>`. Add `agents` to `BASE` in `scripts/link.sh`, and layers are found automatically, the same way as `claude-<layer>` and `zsh-<layer>`.
- Work skills never get a link in the public `agents/` folder. The public leak check (`scripts/check.sh`, `.githooks/pre-commit`) already blocks deny-list terms, and nothing here bypasses it.
- `~/dotfiles-work` is not on this machine, so the private-layer steps were not checked here.

## 5. Review gate

- Sharing is opt-in per skill. Adding a link is the review act, and it shows up in `git diff`.
- `INSTALLED.md` (and `INSTALLED.<layer>.md`) gets a `Shared` line per skill: the tools it was checked for, the date, and any Claude-only parts. No line, no link.
- `claude-skills check` gets one new block, "Shared skills". For each link in `agents*/.agents/skills/`, it must:
  - resolve to a skill folder in a `claude*` package;
  - have a `Shared` note in the matching `INSTALLED*.md`;
  - not set `disable-model-invocation` or `hooks`;
  - have a `name` that matches the folder.
- Codex backstop: a skill that must never auto-load in Codex gets `[[skills.config]] name = "<name>" enabled = false` in `codex/.codex/config.toml`.
- Vendoring (`claude-skills sync`) is unchanged. A pinned SHA bump changes shared content too, so the existing "review `git diff` before commit" step now covers all tools.

## 6. Migration (one commit each, owner signs)

| # | Change | Check | Rollback |
|---|---|---|---|
| 1 | Add `agents/.agents/skills/grilling` link (pilot, one clean skill). Add `agents` to `BASE` in `scripts/link.sh`. Add a `Shared` line to `INSTALLED.md`. | `scripts/link.sh && readlink -f ~/.agents/skills/grilling/SKILL.md` prints the repo path | `stow -D -t ~ agents`, then `git revert` |
| 2 | Verify pi and Codex, with no repo change. | `pi -p "List the names in your available skills list"` and `codex exec "List your available skill names"` both include `grilling` | Nothing to undo |
| 3 | Add `agy/.gemini/config/skills.json`. | `scripts/link.sh`, then `agy -p "List your available skill names"` includes `grilling`. If agy does not follow the link, stop and report it (open decision 2). | `git revert`, re-run `scripts/link.sh` (it removes the broken link) |
| 4 | Add the "Shared skills" block to `claude-skills check`, plus a test under `tests/`. | `claude-skills check` passes; a link with no `Shared` note fails | `git revert` |
| 5 | Share the remaining clean candidates, a few per commit, each with a `Shared` note. | `claude-skills check && make check` | Delete the link, `git revert` |
| 6 | In the private repo: add `agents-<layer>/` with links into its `claude-<layer>/` skills. | `/df status`, then `scripts/link.sh`; `ls ~/.agents/skills` shows the layer skills on a work machine only | `git revert` in the private repo |
| 7 | README: one short "shared skills" section under "claude skills". | `make check` | `git revert` |

## 7. Open decisions (recommendation first)

1. **Location of the share list.** Recommend links in a new `agents/` stow package. Alternative: a `shared` column in `skills.tsv`. That only covers vendored skills and needs `claude-skills` to write links.
2. **agy and symlinks (untested).** If step 3 fails, recommend a `skills.json` entry that points straight at a real folder. One real folder cannot hold both base and layer skills without copying, so the fallback is a list of per-skill entries in `skills.json`. Do not copy files.
3. **Claude-only skills that are worth sharing** (`tldr`, `qa`, `sign-batch`). Recommend leaving them Claude-only for now. Make them portable later by wording tool steps generically ("ask the user" instead of naming `AskUserQuestion`), and only for skills we own.
4. **Where the on-chain layer lives.** The brief puts the on-chain skills in the private layer, but that layer's Claude package is public today. Recommend keeping it public (its skills are third-party and public) and sharing it through a public `agents-<layer>/` package. Move it only if it gains private content.
5. **rex.** Recommend keeping rex separate (section 3, point 7). Revisit only if rex starts launching non-Claude tools with skills.

Not done: Codex and agy loading was not run live; Claude plugin skills were not scanned one by one; the private repo was not inspected.
