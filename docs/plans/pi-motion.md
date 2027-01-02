# pi motion: minimal UI animations

Status: spec, nothing built. Owner asked for "minor UX/UI animations where tasteful, keep it minimal".

## Rules

1. Motion only tells you state changed. No decoration, no idle animation.
2. At most one moving thing on screen at a time.
3. Only the working indicator loops. Everything else plays once, in 150 ms or less.
4. Max 10 frames per second (100 ms ticks), so tmux redraws stay cheap and nothing flickers.
5. Glyph and color carry the meaning; motion only draws the eye to the change. With motion off, nothing is lost.
6. Off switch: `PI_REDUCED_MOTION=1` (set in both shells if wanted) turns every animation into its end state.

## The animations (all of them)

| # | Where | Trigger | Motion | End state |
|---|---|---|---|---|
| 1 | Footer, left of the model | run starts | braille spinner `⠋⠙⠹⠸⠼⠴⠦⠧⠇⠏` at 100 ms, blue | stays while working |
| 2 | Footer spinner | run settles OK | spinner becomes `✓` green-dim, holds 2 s, then clears | empty |
| 3 | Footer spinner | run fails | spinner becomes `✗` red, holds until the next prompt | `✗` |
| 4 | Collapsed tool line | tool finishes | line steps dim to normal text in 3 frames (~120 ms) | normal text |
| 5 | agent-guard ask | dialog opens | the `⚑` glyph steps dim, bright, normal once (~150 ms) | `⚑` green |
| 6 | Footer context % | crosses 80 % | number switches to amber with one bright frame | amber |
| 7 | tmux window title | working / done | already built: `titlebar-spinner.ts` | `pi` |

Not animated on purpose: streaming text (pi already streams), session name, compaction notice, startup (quiet start stays instant), notifications (macOS owns the motion).

## Build

1. `footer.ts`: add rows 1-3 and 6 (one timer, cleared on `agent_settled` and `session_shutdown`).
2. `minimal-mode.ts`: row 4, using the theme's dim and text colors from `hackfast.json`.
3. `agent-guard.ts`: row 5 before `ctx.ui.confirm`.
4. Read `PI_REDUCED_MOTION` once at load; when set, skip straight to end states.
5. Check: a scripted pi run in a tmux test session; screenshots of each end state; `top` shows pi CPU stays low while the spinner runs.
