# dotfiles

Personal dotfiles for macOS, Arch Linux, NixOS and FreeBSD, managed with GNU Stow.

## support

| | macOS | Arch Linux | NixOS | FreeBSD |
|---|---|---|---|---|
| Packages | Homebrew, `Brewfile` | pacman + paru, `packages/arch.txt` + `packages/aur.txt` | declarative, `nix/packages.nix` | pkg, `packages/freebsd.txt` |
| Linking | stow | stow | stow (via `nix-shell` if missing) | stow |
| Commit signing | 1Password | 1Password | 1Password | ssh-agent |
| aerospace, karabiner, raycast | yes | no | no | no |
| Tested | linking only; full run with `brew bundle` **untested** | full run (Docker) | linking (container); **untested** on real NixOS | **untested**; package names checked only |
| Details | below | [docs/os/arch.md](docs/os/arch.md) | [docs/os/nixos.md](docs/os/nixos.md) | [docs/os/freebsd.md](docs/os/freebsd.md) |

## install

```sh
git clone <repo> ~/dotfiles
cd ~/dotfiles
./install.sh
```

Before running it:

- **Arch:** run as a normal user with `sudo`; install `git` first.
- **NixOS:** import `nix/packages.nix` into your system config and rebuild first. See [docs/os/nixos.md](docs/os/nixos.md).
- **FreeBSD:** `pkg install bash git sudo` as root first.

The script detects the platform, then:

1. Installs packages: Homebrew and `brew bundle` on macOS, `pacman` then `paru` on Arch, `pkg` on FreeBSD. NixOS is skipped.
2. Symlinks each package into `$HOME` with `stow -R --no-folding`. `aerospace` and `karabiner` are macOS only.
3. Points git at the platform's signing config (see [per-OS config](#per-os-config)).
4. macOS only: imports Raycast preferences and frees Cmd+Space from Spotlight.

Re-run it any time. It is idempotent. `NONINTERACTIVE=1 ./install.sh` answers yes to package-manager prompts.

After `make install`, run `make guard` on any machine with cargo and pi (see [pi guard](#pi-guard)).

## per-OS config

Shared files stay identical everywhere. Platform-specific settings live in small fragments:

| What | Fragments | Picked by |
|---|---|---|
| zsh | `zsh/.config/zsh/os/{darwin,linux,freebsd}.zsh` | `.zshrc`, from `$OSTYPE` |
| fish | `fish/.config/fish/os/{darwin,linux,freebsd}.fish` | `conf.d/env.fish`, from `uname -s` |
| git signing | `git/.config/git/os/{darwin,arch,nixos,freebsd}.gitconfig` | `~/.config/git/os.gitconfig`, written by `install.sh` |

`.gitconfig` includes `~/.config/git/os.gitconfig`. That file is generated, not tracked. To set it by hand:

```sh
git config --file ~/.config/git/os.gitconfig include.path os/<darwin|arch|nixos|freebsd>.gitconfig
```

## pi under fish

`fish/.config/fish/conf.d/env.fish` puts nvm's default node, and with it pi, on PATH. pi's shell tool runs fish: `shellPath` in `pi/.pi/agent/settings.json` points at `~/.pi/agent/fish.sh`, which runs `fish -c` (hard rule, stated in `pi/.pi/agent/AGENTS.md`). tmux switches to fish from `/opt/zerobrew` or `/opt/homebrew` only if that fish actually starts.
Ollama's context size is an app setting: `launchctl setenv OLLAMA_CONTEXT_LENGTH 32768`, then quit and reopen Ollama.
To make fish the login shell, add its path to `/etc/shells`, then run `chsh -s <fish path>`.
Fish plugins: `fish/.config/fish/fish_plugins` lists them, pinned (`fzf.fish`, `z`). fisher itself is vendored in `functions/fisher.fish` and installs plugins into `~/.local/share/fish/fisher` (`conf.d/fisher.fish`). `/df` runs `fisher update` when one is missing.

## pi guard

pi has no permission prompts, so `pi/.pi/agent/extensions/agent-guard.ts` sends every tool call (`{tool, input, cwd}` as JSON) to `~/.local/bin/agent-guard pi` and acts on the `{decision, reason}` it prints. All the rules live in Rust in `agent-guard/` (`make guard` builds and installs it; `cargo test` there covers each rule):

- deny: `git commit`, `push`, `merge`, `revert`, `cherry-pick`, `am`, `pull` and `rebase`, plus `gh api`, `gh pr create` and `gh pr merge` (also through `bash -c`, `eval`, `xargs`, `find -exec`, git aliases, and expansions such as `git pu$(echo s)h`); writing secret files (`~/.ssh`, `~/.secrets*`, `auth.json`, `.env*`, `~/.config/solana/*.json`, `id_*` keys) or printing them; writes into this public repo whose new content matches the private deny list (`DOTFILES_PUBLIC_DENY`, same test as `pre-commit`).
- ask (pi confirm dialog; denied in `pi -p`, which has no UI): `rm -r` with force, `sudo`, `curl|wget ... | sh`, global installs (`npm -g`, `cargo install`, `brew install`, `pip install` outside a venv), solana/anchor commands aimed at mainnet.
- It fails closed: if the binary is missing, crashes or prints bad JSON, pi blocks every tool call.

## packages

Each top-level directory is a Stow package. Its contents mirror paths under `$HOME`:

```
nvim/.config/nvim/init.lua   ->   ~/.config/nvim/init.lua
```

## manual stow

To link, preview, or remove one package by hand:

```sh
stow -R --no-folding -t ~ <pkg>   # link or re-link
stow -n  --no-folding -t ~ <pkg>  # preview (dry run)
stow -D  -t ~ <pkg>               # unlink
```

`--no-folding` is required. It tells Stow to symlink files one at a time instead of folding whole directories, so a config that shares a directory with unmanaged files won't get clobbered.

## claude skills

Claude Code picks a skill on its own by matching the prompt against each skill's `description`. A skill is automatic when it is installed, enabled, and does not set `disable-model-invocation`. `claude-skills` keeps that state reproducible:

| File | Role |
|---|---|
| `claude/.claude/skills.tsv` | Third-party skills, pinned to a commit SHA and vendored into `claude/.claude/skills/` |
| `claude/.claude/settings.json` | Plugins (`enabledPlugins` + `extraKnownMarketplaces`) and hooks |
| `claude/.claude/triggers.tsv` | Prompt and expected skill, for trigger tests |
| `claude/.claude/skills/INSTALLED.md` | Security review notes per source |
| `claude-<layer>/.claude/skills.d/*.tsv` | Layer skills, vendored into `claude-<layer>/.claude/skills/` (see layers) |

```sh
claude-skills sync    # vendor pinned skills, install enabled plugins, re-link settings.json
claude-skills check   # offline lint; exit 1 on any failure
claude-skills test    # headless trigger tests (Skill tool only, no MCP); exit 1 on any failure
```

To add or update a skill, edit its row in `skills.tsv`, run `claude-skills sync`, review `git diff`, then commit. For a plugin, add it to `settings.json`, then sync.

`claude plugin install` and `/plugin` replace the `settings.json` link with a plain file. `claude-skills check` flags that, and `sync` re-links it.

## shared skills and rules (pi, Codex, agy)

The `agents/` package shares reviewed skills and one rules file with the other agent CLIs. Claude Code keeps using `~/.claude/skills` and `CLAUDE.md`. The plan is in [docs/plans/shared-skills.md](docs/plans/shared-skills.md).

| What | Source | Linked to |
|---|---|---|
| Skills | `agents/.agents/skills/<name>`, a relative link to `claude*/.claude/skills/<name>` | `~/.agents/skills/` (pi and Codex read it; agy through `agy/.gemini/config/skills.json`) |
| Rules | `agents/.agents/AGENTS.md` | `~/.pi/agent/AGENTS.md`, `~/.codex/AGENTS.md`, `~/.gemini/config/rules/shared-agents.md` |

To share a skill, review it for the other tools, add a `- Shared: <name> — ...` line to the matching `INSTALLED*.md`, add the link, then run `scripts/link.sh` and `claude-skills check`. `check` fails on a link with no review line, on `disable-model-invocation` or `hooks` (Claude-only), on a `name` that differs from the folder, and on a link that is not stowed. Layers add `agents-<layer>/.agents/skills/` the same way. Claude plugin skills and rex skills are not shared.

## layers

A layer is an optional add-on package named `<base>-<layer>`, e.g. `claude-foo/` or `zsh-foo/`. `scripts/link.sh` finds and stows layers automatically. A downstream repo (a private copy of this one) adds its own layers by adding directories, and pulls this repo with `git merge`.

| Hook point | Base file | A layer adds |
|---|---|---|
| Claude rules | `claude/.claude/CLAUDE.md` imports `~/.claude/CLAUDE.layers.md` (generated) | `claude-<layer>/.claude/CLAUDE.<layer>.md` |
| Claude skills | `claude/.claude/skills.tsv`, `triggers.tsv` | `claude-<layer>/.claude/skills.d/*.tsv`, `triggers.d/*.tsv` |
| Claude hooks | `settings.json` calls `~/.claude/hooks/layer.sh <name> [noop\|deny]` | `claude-<layer>/.claude/hooks.d/<name>.sh` |
| zsh | `.zshrc` sources `~/.zshrc.d/*.zsh` | `zsh-<layer>/.zshrc.d/*.zsh` |
| fish | fish sources `~/.config/fish/conf.d/*.fish` | `fish-<layer>/.config/fish/conf.d/<layer>.fish` |

Without a layer providing a hook, `layer.sh` falls back: `noop` passes, `deny` blocks the tool call.

## checks

```sh
make check   # shellcheck, JSON, tests/, agent-guard cargo test, no Claude state, trufflehog, public leak check
make guard   # build agent-guard and install it to ~/.local/bin
make push    # git push (pre-push runs check), then sync the downstream copy if present
```

`scripts/link.sh` sets `core.hooksPath=.githooks`: `pre-commit` blocks Claude Code state (transcripts, memory, `~/.claude.json`, MCP config) and secrets; `pre-push` refuses non-fast-forward updates, then runs `make check`. CI runs the same check on every push.

Every other repo gets the same push guard from the `git` package: `~/.config/git/config` sets `core.hooksPath = ~/.config/git/hooks`, where `dispatch` runs each repo's own `.git/hooks/<name>` and, for `pre-push`, `no-force-push` first. It refuses any update that is not a fast-forward, however the push was spelled, and deleting the default branch. A repo that sets its own `core.hooksPath` (husky, this repo) skips the global hooks and has to call `~/.config/git/hooks/no-force-push` from its own `pre-push`.

## sync

The `/df` Claude Code skill (`claude/.claude/skills/df/`) syncs every copy on demand. Nothing runs on a timer or after a commit. `/df status` only looks; `/df` shows a plan, asks once, then:

1. Pulls `origin` with `--rebase --autostash`, then pushes local commits (`pre-push` runs `make check`).
2. Adopts live files an app rewrote in place, if listed in `scripts/drift-allow.txt`: shows, scans, asks, commits, pushes, re-links. Other replaced links are only reported.
3. If a downstream copy exists (`~/dotfiles-work`), runs its `work/sync.sh`: merge this repo, check, push, export.
4. Inits missing submodules, re-links (`scripts/link.sh`), installs missing packages and runs `claude-skills check`.

Machine layer files (`~/.claude/df.*.md`, stowed from a layer package) add per-machine rules. `/df route <commit>` moves a downstream base edit to this repo.

Per-machine files (`scripts/per-machine.txt`: agy settings, `~/.gitconfig`): the repo copy seeds a new machine once; after that each machine keeps its own file, never linked or synced.

Merges: `.gitattributes` unions append-only lists (`skills.tsv`, `Brewfile`, `packages/*.txt`) and 3-way merges `settings.json` by key (`scripts/jq-merge3`). Any other conflict aborts cleanly, leaves a `conflict/<repo>/<time>` bookmark branch; `/df status` lists them.

`/df` never commits hand edits (it carries them with `--autostash`) and never force-pushes. `dotsync` is retired and removed; `/df status` still reports an old link or timer on a machine, and `/df` removes it.

## not stowed

- `packages/`, `nix/` — package lists for Arch, FreeBSD and NixOS.
- `agent-guard/` — Rust crate for the [pi guard](#pi-guard); `make guard` installs the binary to `~/.local/bin`.
- `docs/` — per-OS install notes, and [Claude Code command notes](docs/claude-code.md).
- `raycast/` — imported with `defaults import` on macOS, not linked.
- `theme/` — color source and generator; see `theme/README.md`.
- `oh-my-zsh/` — submodule; `.zshrc` sources it from this checkout. Update by moving the pin: `git -C oh-my-zsh fetch && git -C oh-my-zsh checkout <sha>`, then commit.
- `voyager/` — keyboard layout exports. Versioned here, but not linked into `$HOME`.
- `zerobrew/` — separate project, tracked here.
- `ascii-aquarium/` — third-party submodule, pinned to a reviewed commit; launched by `aquarium` (package `aquarium/`).

## stack

- shell: fish (login, interactive); zsh for agents and scripts. Both configs set the same PATH and env; `tests/shell-parity.sh` checks it.
- editor: nvim
- terminal: ghostty, tmux
- git: git, gh
- windowing/input (macOS): aerospace, karabiner, raycast
- prompt, history, navigation: starship (same prompt in both shells), atuin (Ctrl-R, local only: no account, no sync), zoxide (`z`, `zi`; `cd` unchanged)
- zsh framework: Oh My Zsh, pinned submodule `oh-my-zsh/`, no auto-update, no theme, no lib or plugin aliases; custom files in `zsh/.config/zsh/omz/`
- cli: aquarium, bottom, btop, eza (`ls`, `ll`, `la`, `lt`), fzf, w3m, yazi
- apps/state: agy, claude, codex, ncspot, obsidian, opencode, pi, rmpc, weather

`pi/` links `AGENTS.md` (global rules, ported from `~/.claude/CLAUDE.md`), `settings.json`, `models.json`, `fish.sh` and `extensions/` into `~/.pi/agent`. Login tokens (`auth.json`), `models-store.json` and `sessions/` stay local and are never stowed. Pi writes `settings.json` in place, so changes made in `/settings` show up as a diff here.
