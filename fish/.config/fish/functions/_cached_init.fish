# Source a tool's generated init script from a cache file instead of running
# the tool on every shell start. Regenerates when the binary is newer than the
# cache (tool upgraded). Delete ~/.cache/fish/<name>.fish to force a refresh.
# usage: _cached_init <name> <binary> <args...>
function _cached_init -a name bin
    set -l dir $__fish_cache_dir
    test -n "$dir"; or set dir $HOME/.cache/fish
    set -l f $dir/$name.fish
    if not test -s $f; or test $bin -nt $f
        mkdir -p $dir
        # write to a temp file so a failed run never leaves a half cache
        if not $bin $argv[3..] >$f.$fish_pid 2>/dev/null
            rm -f $f.$fish_pid
            return 1
        end
        mv -f $f.$fish_pid $f
    end
    source $f
end
