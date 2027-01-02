# Login environment for fish. Mirrors ~/.zprofile then ~/.zshrc (zsh/ package)
# in the same order, so PATH and exported variables come out the same in both
# shells. tests/shell-parity.sh checks that: change PATH or env in both.
# fish_add_path -m moves an entry to the front, like zsh's PATH="x:$PATH";
# it skips directories that do not exist.

# --- ~/.zprofile
fish_add_path -gaP $HOME/.docker/bin
# cached: `brew shellenv` costs ~15ms per start (functions/_cached_init.fish)
test -x /opt/homebrew/bin/brew; and _cached_init brew-shellenv /opt/homebrew/bin/brew shellenv fish
fish_add_path -gPm $HOME/.local/bin

# --- ~/.zshrc
fish_add_path -gPm $HOME/bin
fish_add_path -gaP $HOME/go/bin
fish_add_path -gPm $HOME/.cargo/bin
fish_add_path -gPm $HOME/.opencode/bin
fish_add_path -gaP $HOME/.lmstudio/bin
set -gx FZF_DEFAULT_OPTS_FILE $HOME/.fzfrc
set -gx EDITOR nvim
set -gx VISUAL nvim
set -gx LG_CONFIG_FILE $HOME/.config/lazygit/config.yml
# Prompt symbol: ☦ on personal machines; a work machine (it has ~/dotfiles-work) keeps the
# default ∴ from starship.toml. To go back to ∴ everywhere, delete this line (and zsh's).
test -d $HOME/dotfiles-work; or set -gx STARSHIP_CONFIG $HOME/.config/starship-cross.toml
set -gx EZA_CONFIG_DIR $HOME/.config/eza # macOS default is ~/Library/Application Support/eza

# envman (webi) has no fish loader.
# shortcut: ENV.env and PATH.env are empty here; port their entries if they get any.
test -s $HOME/.config/envman/load.sh; and set -gx ENVMAN_LOAD loaded

# os-specific: os/<darwin|linux|freebsd>.fish
# fish's build target names the OS without forking uname; uname for old fish.
set -l os (status buildinfo 2>/dev/null | string match -rg '^Target.*-(darwin|linux|freebsd)')
set -q os[1]; or set os (uname -s | string lower)
set -l os_file $__fish_config_dir/os/$os.fish
test -f $os_file; and source $os_file

# nvm has no fish support: put nvm's default node on PATH, as .zshrc does.
# Default alias "24" or "v24.1.0" picks the newest match; lts/* or none falls
# back to the newest installed node. functions/nvm.fish runs nvm in bash.
set -gx NVM_DIR $HOME/.nvm
if test -d $NVM_DIR/versions/node
    # read and the single-match case avoid forking cat and sort
    set -l def
    test -r $NVM_DIR/alias/default; and read def <$NVM_DIR/alias/default
    set def (string replace -r '^v' '' -- $def)
    set -l bins $NVM_DIR/versions/node/v$def*/bin
    set -q bins[1]; or set bins $NVM_DIR/versions/node/*/bin
    if set -q bins[2]
        set bins (printf '%s\n' $bins | sort -V | tail -1)
    end
    set -q bins[1]; and fish_add_path -gPm $bins[1]
end

# ~/.fzf.zsh appends fzf's bin dir
test -f $HOME/.fzf.zsh; and fish_add_path -gaP /opt/homebrew/opt/fzf/bin
fish_add_path -gPm $HOME/.antigravity/antigravity/bin

# Machine-only settings, not in git: reuse ~/.zshrc.local's plain
# `export NAME=value` lines so both shells read one file.
# shortcut: expands only $HOME, no other zsh syntax; add a fish file if it needs more.
if test -f $HOME/.zshrc.local
    for kv in (string match -rg '^\s*export\s+([A-Za-z_]\w*=.*)$' < $HOME/.zshrc.local)
        set -l parts (string split -m1 = -- $kv)
        set -gx $parts[1] (string trim -c '"\'' -- $parts[2] | string replace -a -r '\$\{?HOME\}?' $HOME)
    end
end

fish_add_path -gPm $HOME/.local/bin
test -r $HOME/.opam/opam-init/init.fish; and source $HOME/.opam/opam-init/init.fish >/dev/null 2>/dev/null
fish_add_path -gPm $HOME/.grok/bin

# Layer packages (fish-<layer>/) drop conf.d/<layer>.fish files; fish sources
# conf.d alphabetically, so they run after this file.
