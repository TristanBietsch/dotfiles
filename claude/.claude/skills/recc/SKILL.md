---
name: recc
description: Take Claude's recommendation (option a) for every open decision in the latest DID table, log each answer with `did`, and carry on. Rows marked [confirm] are never taken. User-invoked only, through /recc.
argument-hint: "[DID ... | all | ?]"
disable-model-invocation: true
---

# /recc: take every recommendation

The user typed `/recc`. Treat it as if they had answered `DID-XXXy` for each decision it selects. Spec: `~/Documents/specs/recc/spec.md`.

## Select

| Input | Decisions |
|---|---|
| `/recc` | Every open row of the latest decision table in this conversation. If there is none, `did ls --open` for the current project. |
| `/recc DID-R6D K3P` | Only those DIDs (`DID-` prefix optional, any case). |
| `/recc all` | Everything from `did ls --open` for the current project. List them first, then act. |
| `/recc ?` | Dry run: print what it would take. Change nothing, log nothing. |

Nothing open: say "No open decisions." and stop.

## Split

- **auto**: every selected row not marked `[confirm]`.
- **held**: rows marked `[confirm]`. Never take these, even if a DID is named in the arguments. They come from standing rules that need an explicit, per-action answer: removing sessions, worktrees, branches or files; any irreversible action; sending or scheduling Slack messages; posting to GitHub or Jira as the user (reviews, comments, merges, transitions); production systems; money movement; keys, Vault, credentials; paid plans.

If a row is clearly one of those but was not marked, treat it as held anyway.

## Act

1. For each auto row, in table order: `~/Documents/dev/decisions/did answer <DID> a -n "via /recc"`. A failed log write stops the run; report it.
2. Then do what each answer means, exactly as if the user had typed it.
3. Reply, terse:
   - one line per auto row: `DID-R6D -> a) <pick>`
   - `Held (answer each): DID-P8V, DID-X1Y` if any
   - what started or changed

## Tests

1. Table of 3 normal rows: all three answered `a`, logged with note "via /recc", acted on.
2. Table with a `[confirm]` Slack send row: that row listed as held, not sent, not logged.
3. `/recc DID-K3P` with K3P open: only K3P answered.
4. `/recc ?`: picks printed, log unchanged.
5. `/recc all` with 2 open in the log and no table in view: both listed, then answered.
6. Nothing open: "No open decisions."
