# Interactive fish setup. PATH and env live in conf.d/env.fish.
status is-interactive; or return

set -g fish_greeting

# Starship prompt; the zsh-style ∴ prompt where starship isn't installed.
if command -q starship
    starship init fish | source
else
    function fish_prompt
        printf '%s@%s %s ∴ ' $USER (prompt_hostname) (prompt_pwd -d 0)
    end
end

# aliases (same as ~/.zshrc)
alias ls='eza_ls --tree --level=1'  # eza_ls: functions/eza_ls.fish
alias ll='eza_ls -la --time-style=relative'
alias la='eza_ls -a'
alias lt='eza_ls --tree'
alias c='clear'
alias browse='w3md'
alias files='y'
alias pn='pnpm'
alias ai='ollama run qwen3:30b-a3b'
alias bottom='btm'
alias tvm='ssh -4 -p 2222 -i ~/.ssh/beos_local -o IdentitiesOnly=yes tristan@127.0.0.1'
alias pipes='pipes.sh'
alias p='pi'
alias pl='pi --model ollama/qwen3-32k'  # shadows macOS /usr/bin/pl (plist printer)
alias aqua='aquarium'
# rex manager window: opens Claude Code blue, then type /rex
alias rexm="claude '/color blue'"
alias df-save="$HOME/dotfiles/scripts/df-save"

command -q rex; and rex completion fish 2>/dev/null | source

# same tools as zsh (Oh My Zsh plugins + zsh/.config/zsh/omz/atuin.zsh)
command -q zoxide; and zoxide init --cmd z fish | source  # z, zi; cd unchanged
command -q atuin; and atuin init fish | source  # Ctrl-R; config: atuin/.atuin/config.toml
