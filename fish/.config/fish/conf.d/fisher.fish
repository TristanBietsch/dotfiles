# Fisher plugins (listed in ~/.config/fish/fish_plugins) install into their own
# folder, so plugin files never mix with the stowed links in ~/.config/fish.
# fisher itself is vendored (functions/fisher.fish, 4.4.8): to upgrade, copy a
# newer release over it. /df runs `fisher update` when a listed plugin is missing.
set -g fisher_path $HOME/.local/share/fish/fisher

if not contains -- $fisher_path/functions $fish_function_path
    set fish_function_path $fish_function_path[1] $fisher_path/functions $fish_function_path[2..-1]
    set fish_complete_path $fish_complete_path[1] $fisher_path/completions $fish_complete_path[2..-1]
end

for file in $fisher_path/conf.d/*.fish
    source $file
end
