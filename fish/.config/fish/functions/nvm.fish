# nvm is bash/zsh-only: run it in bash. Installs, `nvm ls` and aliases work;
# `nvm use` cannot change this fish session (PATH comes from conf.d/env.fish).
function nvm
    bash -c 'source "$NVM_DIR/nvm.sh" && nvm "$@"' nvm $argv
end
