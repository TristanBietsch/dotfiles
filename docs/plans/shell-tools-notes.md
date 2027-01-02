# Shell tools: Oh My Zsh, Atuin, eza, zoxide, starship (worker notes, uncommitted)

Date: 2026-12-10. Nothing committed.

## What changed

- `oh-my-zsh/`: submodule, pinned at ee24ce51c7b898718ec5a250ce48f5a88ed01568 (2026-12-09).
- `zsh/.zshrc`: OMZ replaces the hand-rolled compinit block. Settings: `ZSH` resolved from the
  `~/.zshrc` link (works in `~/dotfiles-work` and in `tests/shell-parity.sh`), `ZSH_CUSTOM` =
  `zsh/.config/zsh/omz`, cache in `~/.cache/oh-my-zsh` (keeps the submodule clean),
  `ZSH_THEME=""`, `DISABLE_AUTO_UPDATE` + `zstyle ':omz:update' mode disabled`,
  `DISABLE_LS_COLORS`, `DISABLE_AUTO_TITLE`, `ZSH_DISABLE_COMPFIX`,
  `zstyle ':omz:lib:*' aliases no` and `':omz:plugins:*' aliases no`. Plugins: `zoxide starship`
  (only those installed). `PAGER`/`LESS` exported by OMZ's lib/misc.zsh are unset again when they
  were not set before (git keeps its `LESS=FRX`; fish parity).
- `zsh/.config/zsh/omz/atuin.zsh`: atuin init (after `~/.fzf.zsh`, so Ctrl-R is atuin).
- `ls_colors.zsh` is sourced after OMZ (OMZ's completion lib resets `list-colors`).
- eza: aliases `ls ll la lt` in both shells call `eza_ls` (zsh function in `.zshrc`,
  `fish/.config/fish/functions/eza_ls.fish`). `EZA_CONFIG_DIR=$HOME/.config/eza` in both shells.
- fish `config.fish`: `zoxide init --cmd z fish`, `atuin init fish`.
- starship: `starship/.config/starship.toml` (generated). fish already ran `starship init`; zsh
  now does via the OMZ plugin.
- atuin: package `atuin/.atuin/` (`config.toml`, `themes/dotfiles.toml` generated).
- theme: new templates `eza-theme.yml`, `starship.toml`, `atuin-theme.toml`; `build.sh` OUTPUTS.
- lsd removed: `lsd/` package (unstowed first), both lsd templates, Brewfile line,
  `packages/{arch,freebsd}.txt`, `nix/packages.nix` (lsd -> eza, atuin added), `scripts/link.sh`
  BASE (+atuin, eza, starship), df `status.sh` package list, README + theme README tables.
- `tests/shell-parity.sh`: IGNORE gains `ATUIN_SESSION|STARSHIP_SHELL|STARSHIP_SESSION_KEY`
  (per-session / per-shell values).

## Surprises

1. **eza reads paths from stdin when stdin is not a terminal.** With no path argument and stdin
   = /dev/null or a pipe (agent Bash tool, scripts, `zsh -ic 'ls'`) it prints nothing. `eza_ls`
   appends `.` when stdin is not a tty and no non-flag argument is given. Alias flags therefore
   use `--flag=value` (`--level=1`), so a flag value is never mistaken for a path.
2. **Claude Code's shell snapshot drops functions whose names start with `_`.** First helper was
   `_eza`; agents got `command not found: _eza`. Renamed to `eza_ls`.
3. **eza on macOS ignores `~/.config/eza`** despite the man page (uses
   `~/Library/Application Support/eza`). Fixed with `EZA_CONFIG_DIR` in both shells.
4. **atuin 18.27 uses `~/.atuin/` as its home** (config, themes, data), not `~/.config/atuin`.
   Package stows into `~/.atuin/`. My first `atuin` run had written a default
   `~/.atuin/config.toml` (identical to `atuin default-config`); removed and replaced by the link.
5. **zerobrew link conflict:** `brew install atuin eza zoxide` left eza unable to start
   (`libgit2` needs `libllhttp.9.5.dylib`; prefix still linked llhttp 9.3.1). Removed the five
   stale `/opt/zerobrew/{lib,include}` symlinks pointing into `Cellar/llhttp/9.3.1`, then
   `zb install llhttp` linked 9.5.0. Nothing in the Cellar referenced 9.3. (Outside `~/dotfiles`;
   flagged in the RESULT.)
6. zoxide was already installed from `/opt/homebrew`; Brewfile already listed it.

## Agent safety (claude -p, haiku, from the scratchpad)

Before = `~/.zshrc` temporarily swapped for HEAD's copy (link restored by stow after).

| | before | after |
|---|---|---|
| `alias \| wc -l` | 19 | 19 |
| aliases on rm/cp/mv/grep/egrep/fgrep/git/cd | none | none |
| `ls` alias | `lsd --tree --depth 1` | `eza_ls --tree --level=1` |
| setopts | nobareglobqual noequals nohashdirs login (harness) | same + alwaystoend autocd autopushd completeinword extendedhistory noflowcontrol histexpiredupsfirst histignoredups histignorespace histverify interactivecomments longlistjobs promptsubst pushdignoredups pushdminus sharehistory |
| sample script (globs, `**`, word splitting, `$(...)`, arrays, braces, nomatch) | output A | identical to A |

No glob or word-splitting option changed (no extendedglob, nullglob, globdots, shwordsplit,
nonomatch, ksharrays). Remaining behavior changes for agents: `autocd` (a bare directory name
cds), `autopushd` (silent), and `ls` output from eza (quotes names with spaces, groups dirs first,
prints the full path as tree root when given a path).

## zsh startup (`zsh -ic exit`, 10 runs x 3 rounds)

before 119 / 124 / 139 ms per run; after 213 / 206 / 198 ms per run (about +80 ms).
zprof: OMZ lib sourcing ~40 ms, compinit/compaudit ~16 ms (OMZ runs full compinit, the old
`.zshrc` used `compinit -C` with a daily refresh), starship init ~17 ms, atuin init ~16 ms,
zoxide ~5 ms. Pre-existing: `ls_colors.zsh` ~40 ms (one subshell per extension).

## Not done / options

- Atuin history import (`atuin import zsh` / `fish`) not run.
- eza has no global directory-glyph override, so the custom folder icon lsd used is gone; eza's
  default folder icon shows.
- Speed-ups if wanted: cache `starship init`/`atuin init` output to a file, or trim OMZ libs.
