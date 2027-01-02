# eza with the shared flags (same as eza_ls in ~/.zshrc). eza reads paths from
# stdin when stdin is not a terminal (agents, scripts), so with no path it
# prints nothing: add "." then. Flags use --flag=value.
function eza_ls
    set -l common --icons=auto --group-directories-first --classify=auto
    if isatty stdin; or string match -qv -- '-*' $argv
        command eza $common $argv
    else
        command eza $common $argv .
    end
end
