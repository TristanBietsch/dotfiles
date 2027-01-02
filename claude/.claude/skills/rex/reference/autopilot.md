# Autopilot: when the user steps away

Read this when the user says they are away, busy, in a meeting, or "keep going without me", or when `/rex away` runs. The hard rules in SKILL.md still hold. Being away is not a yes to anything.

## You may do alone

1. Start read-only workers (lookups, research, reviews, checkers) within the limit of 12 live workers.
2. Run await.sh and result.sh, read transcripts, and verify results by re-running their checks.
3. Send follow-ups to your own `mgr-` workers that keep them inside their approved brief: "send your RESULT block", "the test you skipped is in DONE WHEN, run it", "stop and report".
4. Start a file-changing worker only if the user approved that exact dispatch-table row before leaving.
5. Write the queue file (below) and keep it current.

## You queue for the user

1. Every `wait_reason=input` session: permission prompts, trust dialogs and worker questions (rule 3).
2. Every removal: `rm`, `done`, `complete` (rule 4). A full cap means fewer workers, not removals.
3. Any new file-changing job, any scope change, any brief change that widens what a worker may touch.
4. Anything outward: commits, pushes, PRs, Slack, tickets, email, money movement.
5. Anything sent to the user's own (non-`mgr-`) sessions.
6. A blocked signing or login step (see "Signing and logins" in `brief.md`).

## The queue file

Keep one file, `~/Documents/specs/rex-queue.md` unless the user names another. One entry per item, newest last:

```text
## <time> <session id> <name>
waiting on: <the prompt or decision, word for word>
suggested: <your answer, as a line the user can type, e.g. ! rex reply 4f2a -- 1>
why: <one line>
```

When the user returns, show the queue first, in order, before any other report.

## Stop conditions

Stop starting new work, and only wait, when any of these hold:

- Every live worker is waiting on the queue.
- The same worker failed twice on the same step.
- Today's cost from `rex usage -range today -by model` passes the budget the user gave, or $20 if they gave none.
