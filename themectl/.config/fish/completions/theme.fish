# completions for the theme command (themectl/.local/bin/theme)
function __theme_names
    ls $HOME/dotfiles/theme/themes 2>/dev/null
end

complete -c theme -f
complete -c theme -n __fish_use_subcommand -a light -d 'switch to the light theme'
complete -c theme -n __fish_use_subcommand -a default -d 'switch to the default theme'
complete -c theme -n __fish_use_subcommand -a dark -d 'switch to the dark theme'
complete -c theme -n __fish_use_subcommand -a set -d 'choose the theme a mode uses'
complete -c theme -n __fish_use_subcommand -a list -d 'list themes and their modes'
complete -c theme -n '__fish_seen_subcommand_from set; and not __fish_seen_subcommand_from light default dark' -a 'light default dark'
complete -c theme -n '__fish_seen_subcommand_from set; and __fish_seen_subcommand_from light default dark' -a '(__theme_names)'
