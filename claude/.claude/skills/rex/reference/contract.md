# rex CLI contract for a managing agent

What the rex source actually does, as of rex 2.2. Where `rex --help` (the agent card) says otherwise, this file is right. Paths are in the rex repo.

## Contents

1. Output and exit codes
2. Session states and waiting
3. Starting sessions
4. Typing into sessions
5. Reading sessions
6. Removing sessions
7. Limits
8. Gates that refuse you

## 1. Output and exit codes

- Inside Claude Code, rex switches to agent mode by itself: one `kind key=value` line per record, ending with `ok cmd=<c> …` on stdout. An error is one `error code=N kind=K msg=… hint=…` line on stderr.
- `-o json` gives `{"v":1,"cmd":…,"data":…}`. Errors come as `{"v":1,"error":{code,kind,cmd,msg,hint}}` on stderr (`core/render_json.go`, `core/errors.go`).
- Exit codes: 0 ok, 1 error, 2 not found, 3 ambiguous selector, 4 no daemon, 5 bad arguments, 6 refused, 7 timeout.
- The error kinds printed are `daemon_unreachable` and `invalid_args`, not `no_daemon`/`bad_args` as the card says.
- `rex status` exits 1 whenever any session needs input, even with `-o json`. That is not an error.
- Selectors: a short id (4 or more hex characters), the slug, or the full id. A display name is not a selector.

## 2. Session states and waiting

- States: `queued` (only at creation), `working`, `needs_input`, `done`, `failed`, `crashed` (`wire/protocol/events.go`).
- For claude, state comes from hooks rex injects (`daemon/adapter/claude_hooks.go`):
  - SessionStart, Notification, Stop and StopFailure mean `needs_input`.
  - UserPromptSubmit, PreToolUse and PostToolUse mean `working`.
  - A screen with no hook and no change for 30 s also becomes `needs_input`, reason "stale".
- `wait_reason` tells two kinds of waiting apart, and only `-o json` shows it:
  - `review`: the turn finished.
  - `input`: a permission prompt or a question.
- `waiting_on: "subagent"` means the agent's own subagents are still running.
- `done`/`failed` only happen when the agent process exits (exit 0 or non-zero), or after `rex complete`. An interactive claude never exits by itself.
- `rex wait <sel> -until S -timeout D`:
  - It returns at once if the session is already in state S.
  - `any` means done, failed or crashed, not "any change".
  - A removed session exits 2.
- `needs_input` can flicker during one turn (subagents, Stop hooks, the start of a session). `scripts/await.sh` waits until it holds and `waiting_on` is empty.

## 3. Starting sessions

- `rex new -tool claude -model <opus|sonnet|haiku> [-effort low|medium|high|xhigh|max] [-fleet F] [-name N] [-slug S] [-cwd D] [-skill NAME]… -- <prompt>`
- The prompt can also come from stdin.
- **Defaults:** `-tool echo -model short`. Without `-tool claude` you start a fake echo session. With `-effort` empty, rex passes no `--effort` flag at all.
- **Effort range:** haiku takes only low and medium.
- **Prompt delivery:** claude gets the prompt on argv (`registry/builtin.yaml`), where `ps` and EDR tools can see it. The cap is 96 KiB.
- **Environment:** the child's environment is the daemon's (filtered by `child_env`), not yours.
- **Trust dialogs:** answered automatically only in folders the user trusted, within 60 s of start. Anywhere else the session waits with `wait_reason=input`.
- **`-trust`:** needs a person at a terminal (exit 6 `needs_terminal`).
- **`-skill NAME`:** loads `~/.config/rex/skills/NAME/SKILL.md` into that session only (needs the `spawn_skills` setting). It shows up there as `rex:NAME`.
- **`-fleet`:** a free-text label. `rex fleet ls|show|set|unset` and `rex ls -o json` (`fleet`) show it. `rex ls` has no `-fleet` filter, so filter with jq.

## 4. Typing into sessions

- `rex reply <sel> -- <text>`:
  - Strips escape and control characters (keeps newline and tab), waits 120 ms, then presses Enter.
  - Fire-and-forget: it exits 0 even when the session is not running.
  - Nothing stops it from answering a permission prompt.
- `rex reply <sel> < file`: with no text after the selector, reply reads the text from stdin (`session/reply.go`). Use it for anything longer than a few words.
- `rex send <sel>`:
  - Reads stdin. The rex 2.2 source exits 5 on `rex send <sel> -- text`; the 2.3 `rex send -h` says it takes text. Pipe it either way.
  - Sends the bytes raw: no sanitizing, no Enter.
  - Use it only for keys such as Escape: `printf '\033' | rex send <sel>`.
- Both cancel a pending `rex done` and hold back loop re-sends.

## 5. Reading sessions

- **`rex export <sel> -o txt`:** clean text, rendered through a terminal emulator. It holds only the last screens: the top of a long answer is cut off. It can repeat a frame, so take the last match. That is why briefs keep the RESULT block short and write long output to a file.
- **`rex log <sel> -n N`:** drops every cursor-movement escape, so words run together ("helloworld"). `-n` counts raw lines, not screen lines. It has no JSON form.
- **`rex ls -o json`:** each session's full summary:
  - `id`, `short_id`, `slug`, `name`, `fleet`, `state`, `wait_reason`, `waiting_on`
  - `description` (a local model's summary), `cost_usd`, `tokens`, `last_event_at` (UTC), `cwd`
- **Rollups:** `rex overview -o json`, `rex usage -range today -by model`, `rex digest`, `rex audit`.

## 6. Removing sessions

- `rex rm <sel> -force`: deletes the session. Never undone.
- `rex done <sel> [-after 72h]` (alias `retire`): does not change the state and frees no slot. It sets `retire_at` (shown in `rex ls -o json`, and as "done-flag" by fleet.sh) and the daemon removes the session after `retire_after_hours`. Until then it counts toward the cap. `rex undone` cancels it. The guard denies `rex done`: use `rex rm <id> -force` after the user's OK.
- `rex complete <sel>`: kills the agent now and marks it done.
- `rex prune -yes`: deletes every completed session, including the user's. Never use it.
- `rex archive`, `rex undo`, `rex redo`: `undo`/`redo` rewrite the session's folder.

## 7. Limits

- `max_concurrent_sessions` (`rex config get max_concurrent_sessions`; 16 by default, often lower) counts every live session, idle ones too. There is no queue: over the cap, `rex new` fails with exit 1 `too many concurrent sessions`.
- There are no per-tool slots and no rate limits.

## 8. Gates that refuse you

- **in_session:** any process that descends from rex-daemon, or runs in a session an agent leads, may send only `UsageSample` and gets exit 6 for everything else. So workers cannot run rex, and a manager started inside rex cannot either (`SECURITY.md`).
- **needs_terminal:** `new -trust`, `rex trust`, and `config set skip_permissions|auto_trust_dirs`.
- **`rex hook pre-tool-use -own mgr-`:** the guard this skill installs. Reads pass. Removing asks. Writes to sessions outside `mgr-*`, or to one showing a prompt, ask. `rex new` without `-fleet mgr-…`, admin commands and interactive commands are denied (`docs/howto/agents.md`).
  - Put the selector first: `rex reply <id> -- …`, `rex name <id> -clear`. A flag before the selector asks.
  - Do not wrap rex in `bash -c`, `sh <<EOF`, `source` or a variable. Write each rex call as a plain command so the guard can read it; anything else asks.
  - With `-strict`, `sh <script>` asks and `${VAR}/script` asks (a command name known only at run time). Call the skill's scripts by their absolute path.
- **`scripts/guard.sh`:** the skill's second Bash hook. Denies `rex new` without `-tool claude`, `-name`, `-slug mgr-<name>` or `-fleet mgr-*`; with a layer onboarding prefix missing (`~/.claude/rex.*.onboard`); with `REX_MGR_MAX` (default 12) mgr- sessions live; or with fewer than 2 cap slots free. Denies `rex reply`/`rex send` to a session at `wait_reason=input`, `rex done`/`retire`, `rex wait`, and any `rex new`/`rex reply` command over 400 characters. `guard.sh --self-test` checks it against a stub rex.
- **Other Bash hooks:** the user's no-force-push hook judges the whole command when it has a heredoc, `$(...)` or a pipe next to words like push, so an inline brief that mentions push, rebase or `-force` can be denied. Briefs go in files.
