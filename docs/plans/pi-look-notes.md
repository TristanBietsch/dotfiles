# pi look (ENG-148) notes

## Files

- `theme/templates/pi-theme.json`: hackfast template. `vars` carry palette keys by name (`{{blue}}` etc.), `colors` map every required schema role (plus `scrollbarTrack`, `scrollbarThumb`, `thinkingMax`) to those vars. All `*Bg` roles use `bg` (#000000), so no colored boxes.
- `theme/build.sh`: new output `pi-theme.json:pi/.pi/agent/themes/$NAME.json` (file name follows the theme name, which pi needs for hot-reload).
- `theme/README.md`: pi row in the generated-files table.
- `pi/.pi/agent/settings.json`: `"theme": "hackfast"`, `"quietStartup": true`.
- `pi/.pi/agent/extensions/footer.ts`: one line, ` model  ctx%  $cost  branch`. Model in `text`, rest in `muted`.
- `pi/.pi/agent/extensions/titlebar-spinner.ts`: braille spinner in OSC 0 title while working, `π <cwd>` when idle.
- `pi/.pi/agent/extensions/notify.ts`: on `agent_settled`, macOS `osascript display notification` (text passed as argv); other OS: OSC 777. OSC 777 does not pass through tmux, hence osascript.
- `pi/.pi/agent/extensions/minimal-mode.ts`: read, bash, edit, write, find, grep, ls re-registered with one-line calls, `renderShell: "self"` (no Box padding), output only when expanded (ctrl+o).

## Checks run (2026-12-10)

1. `theme/build.sh` twice: sha of hackfast.json unchanged, `git diff` identical between runs, no other tracked file changed.
2. Schema: `https://pi.dev/schemas/theme.schema.json` byte-identical to the installed `schemas/theme.schema.json`. Validated with pi's own typebox `Compile(schema).Check(json)`: VALID. Negative control (drop `accent`, add bogus key) rejected.
3. `make check`: PASS. `stow --no-folding --target=$HOME pi`: themes/hackfast.json and the 4 extensions linked into ~/.pi/agent.
4. tmux pane, `pi --model ollama/qwen3:30b-a3b`: no header or resource listing (only pi's "custom model id" warning, because that model is not in models.json). Footer:
   `ESC[38;2;240;246;246mqwen3:30b-a3bESC[39m  ESC[38;2;139;148;158m0%ESC[39m  ESC[38;2;139;148;158m$0.00ESC[39m  ESC[38;2;139;148;158mmasterESC[39m` (hackfast fg and fg_dim).
5. Title: `π - dotfiles` before, `⠹ π dotfiles` ... frames cycling with pi's own Working spinner during streaming, `π dotfiles` after.
6. Notify: PATH shim logged `osascript -e on run argv -e display notification (item 2 of argv) with title (item 1 of argv) -e end run pi ready: dotfiles` at turn end (natural finish and after Esc abort).
7. Tool rows collapsed: ` $ ls theme/templates` then ` read theme/active`, one line each; ctrl+o shows output under each.

## Observations

- While Ollama loads the model (prefill), the pane title sampled the same frame for minutes; once tokens stream it cycles every 80 ms. The extension writes title directly via `ctx.ui.setTitle` (OSC 0); tmux itself updates pane_title fine (tested with a printf loop). Cause not chased; likely event-loop stall in pi during the request.
- Editor border color follows thinking level (built-in behavior; magenta at high).
- `INSERT` in the editor border comes from modal-editor.ts (not this task).
- openai-codex OAuth expired: "Encountered invalidated oauth token for user".
