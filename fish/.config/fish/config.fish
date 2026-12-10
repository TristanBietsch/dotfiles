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
alias ls='lsd --tree --depth 1'
alias ll='lsd -la'
alias la='lsd -a'
alias lt='lsd --tree'
alias c='clear'
alias browse='w3md'
alias files='y'
alias pn='pnpm'
alias ai='ollama run qwen3:30b-a3b'
alias bottom='btm'
alias tvm='ssh -4 -p 2222 -i ~/.ssh/beos_local -o IdentitiesOnly=yes tristan@127.0.0.1'
alias pipes='pipes.sh'
alias aqua='aquarium'
# rex manager window: opens Claude Code blue, then type /rex
alias rexm="claude '/color blue'"
alias df-save="$HOME/dotfiles/scripts/df-save"

command -q rex; and rex completion fish 2>/dev/null | source
