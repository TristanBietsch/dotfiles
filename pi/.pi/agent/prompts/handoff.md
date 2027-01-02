---
description: Write a handoff doc so a fresh session can continue this work
argument-hint: "[folder]"
---
Write a handoff for the work in this session so a new agent with no memory of it can continue.

Save it as `<project>-<YYYY-MM-DD>.md` in `${1:-docs/handoffs}` (create the folder if needed; project = repo folder name, date = today). If that file exists, update it.

Use exactly these sections, short and factual, file:line and commands over prose:

1. `# <project> handoff, <date>`
2. `## 0. Start here`: the goal in one line, the first three things to read, the first command to run.
3. `## 1. Rules that bite`: constraints the next agent must not break.
4. `## 2. State`: branch, last commits, what works, verified with which command.
5. `## 3. Decisions made`: each decision and why, including options rejected.
6. `## 4. Open work`: PRs, branches, uncommitted paths.
7. `## 5. Waiting on the owner`: signatures, logins, decisions, each with the exact command or question.
8. `## 6. Next, in order`: numbered steps.
9. `## 7. Gotchas`: things that wasted time this session.
10. `## 8. Pointers`: docs, issues, files.

Never include secrets, tokens or key values. Reply with the file path only.
