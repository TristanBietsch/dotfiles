# Worker brief

Fill in every field in angle brackets, write the result to a file, and start the worker with `rex new … < file`. Keep it under 4 KB. Point to files instead of pasting them. No secrets: the brief is visible on the process command line.

```text
You are a worker session started by a manager agent. Do only this task, then stop.

OBJECTIVE: <one sentence: the outcome, not the steps>
CONTEXT: <paths to read first, and facts already known, so you do not re-derive them>
YOU OWN: <files or folders you may change; everything else is read-only. "nothing" for a read-only job>
BOUNDARIES: Do not commit, push, open pull requests, post to Slack or any other service, change settings outside YOU OWN, or force-push<, except: …>. If a step needs any of these, stop and ask in your RESULT block.
DONE WHEN: <testable checks: commands that must pass, or facts that must be shown with file:line>
IF BLOCKED: stop and say what you need in your RESULT block. Do not guess and do not widen the scope.
<only when the brief allows commits:> SIGNING: commits are signed through 1Password. If a commit fails with a signing, agent or 1Password error, do not retry, do not pass --no-gpg-sign or change git config. Stop with status: blocked and open: "unlock 1Password, then reply retry".
LONG OUTPUT: <a file path inside YOU OWN or the cwd>. Anything longer than the RESULT block goes in that file; the manager only sees your last screen.

Finish your final message with a block whose first line is the single word RESULT on its own line, followed by these ten lines:
status: done, blocked, failed or in-progress
summary: at most 200 words on what you did and found, with SHAs, PR URLs and file paths
changed: the files you changed, or none
verify: each check from DONE WHEN, the command you ran, and its result
left: what is not done, or nothing
needs: what you need from Tristan (an exact decision or command), or nothing
uncommitted: paths with uncommitted or unpushed changes you made, or none
output saved: where your long output lives on disk, or only in this transcript
safe to remove: yes or no, and why
open: questions for the manager, or none
```

`scripts/status-update.sh` reads status, summary (as DID), left, needs, uncommitted, output saved and safe to remove. A worker whose RESULT has all seven is never sent the status-update ask, so keep these lines in every brief.

## Signing and logins

A worker that reports a signing, 1Password or login block cannot fix it: only the user can unlock 1Password or sign in. Tell the user in one line ("unlock 1Password so <name> can commit"), add it to the queue if they are away (`autopilot.md`), and after they say it is unlocked run `rex reply <id> -- retry`. Never tell a worker to skip signing.

## Checker brief (verifying another worker)

```text
You check another worker's result. Read-only: change nothing.

CLAIM: <the worker's RESULT block>
DONE WHEN: <the same list the worker had>
WHERE: <worktree path or files>

For each DONE WHEN item, run its check yourself and say pass or fail, with the output. Report only on the listed items; do not look for other problems.

Finish with a block whose first line is the single word RESULT on its own line, then:
status: pass or fail
items: one line per DONE WHEN item: pass or fail, and the evidence
```
