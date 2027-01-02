# completions for the theme command (themectl/.local/bin/theme).
# Sourced at the end of .zshrc, after compinit, so compdef is available.
_theme() {
	local -a modes=(light default dark)
	case $CURRENT in
		2) _describe 'command' '(light default dark set:"choose the theme a mode uses" list:"list themes")' ;;
		3) [[ $words[2] == set ]] && compadd -a modes ;;
		4) [[ $words[2] == set ]] && compadd -- $HOME/dotfiles/theme/themes/*(/:t) ;;
	esac
}
(( $+functions[compdef] )) && compdef _theme theme
