# fish speed notes, 2026-12-10

Branch mgr-fish-speed (base e6c608c), uncommitted. Fish 4.9.3 (zerobrew), plain fish, no DYLD workaround.

## How it was measured
- Scratch config: `XDG_CONFIG_HOME=<scratch>/xdg`, where `xdg/fish/` links this worktree's config.fish,
  conf.d/{env,ls_colors}.fish, fish-solana conf.d/solana.fish, functions/, os/ and completions/{grok,rex}.fish
  (the live layout). "Before" is `git show e6c608c:` copies in `xdg-before/`.
- Startup: `fish -i -c exit`, timed with perl Time::HiRes (hyperfine not installed). Profile: `fish --profile-startup=<file> -i -c exit`.
- Prompt: inside `fish -i`, 20 calls of `fish_prompt` + `fish_right_prompt` (if defined), in the worktree (git repo) and in $HOME.

## Startup
Round 1 (quiet machine, alias rewrite still in; 20 runs each after 3 warm-ups):
before 85.1-91.5 ms mean, after 30.8-31.8 ms, empty config 19.7-19.9 ms.

Round 2 (final config, alias block reverted per manager; after reboot, load average 7-9 from an Ollama
llama-server; before/after/empty interleaved, 30 runs each after 3 warm-up rounds):

| config | mean | median | min |
|---|---|---|---|
| before (e6c608c) | 142.5 ms | 132.9 ms | 93.6 ms |
| after | 60.3 ms | 46.8 ms | 35.1 ms |
| empty config | 35.9 ms | 26.1 ms | 19.8 ms |

Round 2 is noisy; mins and ratios match round 1. Reverting the alias rewrite costs ~4 ms (17 alias calls).

## Top 5 startup items by self time (us self / us incl. children)
Before (round 1, quiet):
1. 24665 / 40317 `starship init fish | source` (plus psub: mktemp 7881, cat 3394, rm 2712)
2. 14455 / 15236 `/opt/homebrew/bin/brew shellenv fish | source`
3. 10822 / 10920 `rex completion fish | source`
4. 7881 `mktemp` (psub inside starship init)
5. 3394 `cat >$filename` (psub inside starship init)
Also: `sort -V | tail -1` 3140, `uname -s` 2621, `cat alias/default` 2242.

After (round 1, quiet): no user-config item above 0.3 ms self. Top items are fish built-ins:
`fish_config theme choose default --no-override` 749 / 5444 (also runs with an empty config), `__fish_theme_migrate` 287,
then `source $f` (cached file) 251, conf.d loop 194, `fish_add_path -gaP ~/.docker/bin` 165.
Round 2 (loaded machine) shows the same picture: before is led by rex completion 40.0 ms, starship init 38.6 ms,
brew shellenv 28.7 ms; after has nothing above 3 ms self.

## Prompt render (fish_prompt + fish_right_prompt, mean of 20)
| dir | before | after |
|---|---|---|
| ~/dotfiles-fish-speed (git), quiet | 22.9-46.8 ms | 15.6-17.0 ms |
| $HOME, quiet | 13.8-15.3 ms | 7.4-8.1 ms |
| ~/dotfiles-fish-speed, loaded (round 2) | 37.1 ms | 33.4 ms |
| $HOME, loaded (round 2) | 25.8 ms | 21.5 ms |

The rest of the prompt cost is starship itself; `starship timings` puts git_status at 20-29 ms, all other modules under 1 ms.

## git_status: untrackedCache + fsmonitor test (~/dotfiles, 430 tracked files, git 2.56.1)
No git config written. Settings passed with `git -c core.untrackedCache=true -c core.fsmonitor=true`,
and to starship with `GIT_CONFIG_COUNT/KEY_n/VALUE_n` env (same effect, no file).
fsmonitor needs no extra install: git is built with `feature: fsmonitor--daemon`, and the built-in daemon started
on the first run (`fsmonitor-daemon is watching '/Users/tristan/dotfiles'`). I stopped it afterwards with
`git -C ~/dotfiles fsmonitor--daemon stop`.

| run (10 runs after 2 warm-ups, run in blocks) | mean | median | min |
|---|---|---|---|
| git status plain | 65.2 ms | 65.2 ms | 58.8 ms |
| git status with both settings | 112.6 ms | 108.0 ms | 83.5 ms |
| git status plain, again | 73.2 ms | 70.8 ms | 61.6 ms |
| starship prompt plain | 34.8 ms | 35.1 ms | 33.5 ms |
| starship prompt, settings via env | 123.0 ms | 121.9 ms | 117.0 ms |

First cached run (daemon start) took 4.52 s, the second 0.09 s. Interleaved runs (15 each) agree: plain 156.5 ms
mean vs cached 205.5 ms. Starship's git_status went from 20 ms to 96 ms with the settings.
Machine load average was 6-9 during these runs, so absolute numbers are high, but the direction was the same every time:
both settings make git status and the starship prompt slower in this repo. Trace2 shows the fsmonitor
IPC query alone costs ~12.5 ms per run, more than this small repo's index scan saves.

Recommendation: do not set them. If Tristan wants them anyway (e.g. for a much larger repo), the commands are:

    git -C ~/dotfiles config core.untrackedCache true
    git -C ~/dotfiles config core.fsmonitor true

Undo with `git -C ~/dotfiles config --unset core.untrackedCache` and `git -C ~/dotfiles config --unset core.fsmonitor`,
then `git -C ~/dotfiles fsmonitor--daemon stop`.

## Changes (file:line)
- `fish/.config/fish/functions/_cached_init.fish` (new): runs `<bin> <args>` once, writes the output to
  `$__fish_cache_dir/<name>.fish` (temp file then mv), and sources it on later starts. It regenerates when the
  binary is newer than the cache. This saves the fork/exec of the init command on every start.
- `fish/.config/fish/config.fish:7-16`: starship init goes through `_cached_init starship-init` (~19 ms).
  `fish_right_prompt` is erased when starship.toml (or $STARSHIP_CONFIG) has no `right_format`, so each prompt runs
  one starship process instead of two (~7 ms per prompt). Adding `right_format` brings it back on the next new shell.
- `fish/.config/fish/config.fish:40` + `fish/.config/fish/completions/rex.fish` (new): rex completions autoload on
  the first `rex <Tab>` instead of running `rex completion fish` on every start (~10 ms). The live shell needs stow
  to link the new completions/rex.fish into ~/.config/fish/completions (a real directory there).
- `fish/.config/fish/conf.d/env.fish:9-10`: `brew shellenv fish` through `_cached_init brew-shellenv` (~15 ms).
- `env.fish:27-30`: OS name from `status buildinfo` (builtin) instead of forking `uname`; falls back to uname on a fish
  without buildinfo (~2.6 ms).
- `env.fish:38-47`: nvm default read with builtin `read` instead of `cat`; `sort -V | tail -1` runs only when more
  than one node dir matches (~5 ms).
- `fish/.config/fish/os/darwin.fish:6,72`: `utmctl` and `dwarf` written as the functions `alias` would generate
  (same --wraps and --description, so `alias` still lists them). ~0.5 ms.
- Reverted per manager: config.fish alias block is byte-identical to e6c608c (no `alias` lines in `git diff e6c608c`).

No feature removed. Exported env and PATH are identical before and after (`env -i ... fish -lic env` diff:
only STARSHIP_SESSION_KEY, which is random). The function list and `alias` output are identical except
fish_right_prompt (empty output, removed on purpose). There are no PATH/env changes, so zsh needs no mirror.

## Cache notes
- Cache files: ~/.cache/fish/starship-init.fish, ~/.cache/fish/brew-shellenv.fish. Delete them to force a refresh.
- shortcut: the brew cache keys on the /opt/homebrew/bin/brew mtime. A `brew update` that changes shellenv output
  without touching bin/brew keeps the old output until the file is deleted.

## make check
Before (e6c608c), after round 1, and after round 2 (final): `check: PASS`, shell-parity all ok, no FAIL lines.
No pre-existing failures.

## pi-fish checks (round 1, run with worktree config and no DYLD workaround)
1. `fish -lc 'command -v pi node; pi --version'`: ~/.nvm/versions/node/v22.18.0/bin/{pi,node}, 1.9.0. PASS
2. Scratch tmux server (`tmux -L fishspeed -f tmux/.tmux.conf`): default-shell /opt/zerobrew/bin/fish; new window FISH_VERSION=4.9.3. PASS
3. `pi -p "Run the shell command: echo fish-ok..."`: replied `fish-ok`. PASS
4. `pi --list-models ollama`: lists `ollama qwen3-32k` only (pi-fish-notes.md listed llama3.1:latest and qwen3:30b-a3b). Command runs.
5. `make check`: PASS.
Not re-run after the reboot: Tristan said the pi checks belong to another worker.

## Open
- starship git_status (20-29 ms per prompt in repos) is the biggest remaining prompt cost. The git cache settings
  make it worse (see above). Any further gain would come from the starship template (shell-tools worker), for example
  dropping `untracked` from git_status.
- fish's own `fish_config theme choose default --no-override` costs ~5.5 ms on every start, even with an empty config. Not touched.
- os/darwin.fish still has the 2 alias-to-function rewrites (utmctl, dwarf), because the manager asked to revert
  only config.fish. Revert them too if the goal is plain `alias` lines everywhere.
