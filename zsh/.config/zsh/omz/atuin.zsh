# Atuin history search on Ctrl-R (config: atuin/.atuin/config.toml).
# Oh My Zsh sources this after ~/.fzf.zsh, so Atuin's Ctrl-R wins over fzf's.
(( $+commands[atuin] )) && eval "$(atuin init zsh)"
