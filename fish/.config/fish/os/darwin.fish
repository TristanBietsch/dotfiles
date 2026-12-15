# macOS-only shell setup. Sourced by conf.d/env.fish. Mirrors zsh/.config/zsh/os/darwin.zsh.

fish_add_path -gPm /Library/TeX/texbin

alias utmctl='/Applications/UTM.app/Contents/MacOS/utmctl'

function vm
    switch "$argv[1]"
        case start
            open -gja UTM
            sleep 1
            utmctl start FreeBSD
            echo "Waiting for SSH..."
            while not nc -z localhost 2222 2>/dev/null
                sleep 1
            end
            echo "Ready."
        case stop
            utmctl stop FreeBSD
        case ssh
            ssh tristan@localhost -p 2222 $argv[2..]
        case '*'
            echo "Usage: vm {start|stop|ssh}"
    end
end

# zerobrew
set -gx ZEROBREW_DIR $HOME/.zerobrew
set -gx ZEROBREW_BIN $HOME/.zerobrew/bin
set -gx ZEROBREW_ROOT /opt/zerobrew
set -gx ZEROBREW_PREFIX /opt/zerobrew
set -gx PKG_CONFIG_PATH $ZEROBREW_PREFIX/lib/pkgconfig "$PKG_CONFIG_PATH"

if not set -q CURL_CA_BUNDLE[1]; or not set -q SSL_CERT_FILE[1]
    for f in $ZEROBREW_PREFIX/{opt/ca-certificates/share/ca-certificates/cacert.pem,etc/ca-certificates/cacert.pem,etc/openssl/cert.pem,share/ca-certificates/cacert.pem}
        if test -f $f
            set -q CURL_CA_BUNDLE[1]; or set -gx CURL_CA_BUNDLE $f
            set -q SSL_CERT_FILE[1]; or set -gx SSL_CERT_FILE $f
            break
        end
    end
end

if not set -q SSL_CERT_DIR[1]
    for d in $ZEROBREW_PREFIX/{etc/ca-certificates,etc/openssl/certs,share/ca-certificates}
        if test -d $d
            set -gx SSL_CERT_DIR $d
            break
        end
    end
end

# prepend only when missing, like _zb_path_prepend
fish_add_path -gP $ZEROBREW_BIN
fish_add_path -gP $ZEROBREW_PREFIX/bin

function brew --wraps brew
    # zb doesn't handle casks; fall back to brew when zb is absent too
    if not command -q zb; or contains -- --cask $argv
        command brew $argv
        return
    end
    # cask named without --cask (e.g. 1password-cli): use brew's API cache; formula wins on clashes
    set -l api (set -q HOMEBREW_CACHE; and echo $HOMEBREW_CACHE; or echo $HOME/Library/Caches/Homebrew)/api
    for a in $argv[2..-1]
        string match -q -- '-*' $a; and continue
        if grep -qxF -- $a $api/cask_names.txt 2>/dev/null
            and not grep -qxF -- $a $api/formula_names.txt 2>/dev/null
            command brew $argv
            return
        end
    end
    switch "$argv[1]"
        case install uninstall list info gc
            zb $argv
        case '*'
            command brew $argv
    end
end

alias dwarf='open /Applications/Dwarf\ Fortress.app'

# rustup (Homebrew, keg-only)
fish_add_path -gPm /opt/homebrew/opt/rustup/bin

set -gx SSH_AUTH_SOCK "$HOME/Library/Group Containers/2BUA8C4S2C.com.1password/t/agent.sock"
