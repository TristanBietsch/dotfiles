# pi under fish (ENG-143) notes, 2026-12-10

## Blocker
`/opt/zerobrew/bin/fish` (4.9.3, installed 03:24 today) does not start:

    dyld: Library not loaded: /opt/zerobrew/opt/pcre2/lib/libpcre2-8.0.dylib

`/opt/zerobrew/Cellar/pcre2/10.49` exists, but the `/opt/zerobrew/opt/pcre2` link is missing.
Fix (owner, outside worker scope), one of:
- `ln -s ../Cellar/pcre2/10.49 /opt/zerobrew/opt/pcre2`
- reinstall or relink pcre2 through zerobrew

All fish checks below ran with `DYLD_FALLBACK_LIBRARY_PATH=/opt/zerobrew/lib` as a diagnostic stand-in.
Nothing in the dotfiles sets that variable.

## Results with the stand-in
- `fish -lc 'command -v pi node; pi --version'` gives `~/.nvm/versions/node/v22.18.0/bin/{pi,node}` and `1.9.0`
- `pi --list-models ollama` lists llama3.1:latest and qwen3:30b-a3b
- `pi -p ... "Run the shell command: echo fish-ok..."` replies `fish-ok`
- pi's bash tool shell: `ps -p $$` gives `/bin/bash`, `BASH_VERSION=3.2.57(1)-release`. pi uses /bin/bash and ignores $SHELL (docs/shell-aliases.md), so no `shellPath` was set.
- shell-parity (copy in scratchpad with the stand-in): 0 FAIL after the env.fish changes
- tmux guard: broken fish leaves default-shell /bin/zsh; a working fish (wrapper at the zerobrew path) gives default-shell fish and `FISH_VERSION=4.9.3` in a new window

## Parity gaps found and fixed in fish/.config/fish/conf.d/env.fish
- opam: source `~/.opam/opam-init/init.fish` (PATH + OPAM_*, CAML_*, OCAML*)
- fzf: `~/.fzf.zsh` appends /opt/homebrew/opt/fzf/bin
- envman: `ENVMAN_LOAD=loaded` (ENV.env and PATH.env are empty)
- `~/.zshrc.local`: fish reads its `export NAME=value` lines (AGENC_RUNNER_DIR, DOTFILES_PUBLIC_DENY), with $HOME expanded

## LM Studio
Fish already had `fish_add_path -gaP $HOME/.lmstudio/bin`. zsh has it twice: committed line 10 and the installer's uncommitted lines 116-118 (kept as asked).

## Not done
- fzf key bindings in interactive fish (`fzf --fish | source`): not in scope
- OLLAMA_CONTEXT_LENGTH: documented in README only
