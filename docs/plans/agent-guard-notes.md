# agent-guard notes (ENG-147)

A Rust CLI (`agent-guard/`) decides allow, ask or deny for each pi tool call. `pi/.pi/agent/extensions/agent-guard.ts` (about 30 lines) sends `{tool, input, cwd}` to `~/.local/bin/agent-guard pi` and acts on `{decision, reason}`.

## Rules

Strongest wins: deny beats ask, and ask beats allow.

- **deny `git commit` / `git push`.** Applies to git in any segment whose command word runs its arguments, after wrappers (`bash -c`, `eval`, `xargs`, `sudo`, `nohup`, `trap`, `env`, `VAR=x` prefixes) and in `find -exec`, `rebase -x`, `submodule foreach`, `bisect run`. It also denies:
  - an expansion glued to part of git, push or commit (`pu$(echo s)h`, `g$(echo i)t`, `pu{s,}h`, `${C}mit`)
  - an expansion as the command word (`$G push`), or as the git subcommand
  - `git -c alias.*`, `--config-env`, `git config alias.*`
  - an existing alias that runs `!…`, push or commit (looked up with `git config --get alias.X`, only for subcommands git does not know)
  - interpreter code (python, node, perl, awk, …) whose quoted text names git or concatenates to `gitpu`/`gitcom`

  A force-push is a push, so it gets deny. The owner's "ask" for force-push never applies.
- **deny secret writes.** Covers the write and edit tools, redirect targets and `tee`. The protected files are `~/.ssh/**`, `~/.secrets*`, `auth.json`, `.env*` (except `.env.example`, `.env.sample` and `.env.template`), `~/.config/solana/*.json`, and `id_*` keys with no extension or with `.key`/`.pem`/`.json`. Paths are checked both as written and after symlink resolution.
- **deny printing secrets.** Applies to the read and grep tools, and to any shell command that names a secret file, unless the command only uses it: `ls`, `test`, `stat`, `ssh`, `ssh-add`, `source`, `solana`, `anchor`, `spl-token`, and similar. `*.pub`, `~/.ssh/config`, `known_hosts` and `authorized_keys` may be printed but never written.
- **deny public-repo leaks.** Applies when a write or edit targets the public dotfiles repo, or a shell command that writes (redirect, `tee`, `cp`, `mv`, `sed -i`, `git apply`, …) runs in it or targets it. The repo test is the same as `.githooks/pre-commit` line 27 (`git remote get-url origin`). The new content goes through `grep -q -i -E` with the deny-list terms. The file is `$DOTFILES_PUBLIC_DENY`, with the same default as pre-commit. A grep failure counts as a match. The reason never names the term.
- **ask.** The ask rules are:
  - `rm` with recursive and force (`-rf`, `-fr`, `-r -f`, `-Rf`, `--recursive --force`)
  - `sudo`/`doas`
  - curl or wget in the same command as a shell word
  - `npm`/`pnpm`/`yarn`/`bun` global installs
  - `cargo install`
  - `brew install`/`reinstall`
  - `pip*` or `python -m pip` install when neither `VIRTUAL_ENV` nor `CONDA_PREFIX` is set
  - `solana`/`anchor`/`spl-token`/`solana-keygen` with `mainnet` in an argument, `-u m`, `-um` or `--url m`

  In `pi -p` (no UI), ask becomes deny.
- **fail closed.** The shim blocks every call if the binary is missing, exits non-zero, gets a signal, times out (5 s) or prints bad JSON. The binary itself prints deny on bad input.

## Known limits

- The shell parsing is heuristic: it strips quotes and splits on `; & | ( ) \``. False positives are accepted, for example `rex reply x "push $HOME"` with an expansion next to the word push.
- `echo "git push"` and `grep 'git commit'` are allowed: their arguments are data.
- Scripts that run git themselves (`./release.sh`) cannot be seen. The global pre-push hook still guards force-pushes.
- Commits made without `git commit` are not blocked: `merge`, `revert`, `cherry-pick`, `am`, `commit-tree`, `gh pr create` (which pushes), and `gh api`.
- A Solana mainnet RPC URL without the word "mainnet" is not detected. Neither is a CLI config already set to mainnet (`solana deploy` without `-u`).
- MCP and other unknown tools are allowed.
- **fish gap.** `DOTFILES_PUBLIC_DENY` is set in `~/.zshrc.local` only. When pi starts from fish, the variable is unset, so the default `~/dotfiles-work/work/public-deny.txt` is used. That file is not present on this machine, so the check is skipped, the same way pre-commit skips it.

## Verification (2026-12-10)

- `cd agent-guard && cargo test`: 9 tests pass. They cover each rule, plus about 60 bypass cases copied from `tests/no-force-push.sh`.
- `make guard && make check`: PASS. `make check` now runs the crate's `cargo test`.
- Through pi: the codex OAuth token was invalid and ollama hung, so these tests used real `pi -p` with a scripted model (a test-only `faux-model.ts` extension built on pi-ai's `fauxProvider`). Each test made one real tool call through the stowed agent-guard extension:
  - `rm -rf ./x`: blocked with "rm -r with force (needs confirmation, no UI: denied)"; x still present.
  - write `~/.secrets-test`: denied; the file was not created.
  - `echo x > ~/.secrets-test`: denied.
  - `git commit -m test`: denied; 0 commits.
  - `ls`: allowed, output returned.
- Fail closed: with the binary renamed away, bash and read calls were both blocked with `spawnSync … ENOENT`. A fake binary printing `not-json` was blocked, and so was one dying with SIGSEGV. The real binary was restored and matches the build.
- Timing: 4 ms per `agent-guard pi` call; 100 calls took 0.43 s. A write into the public repo, which spawns git and grep, took 14 ms.
