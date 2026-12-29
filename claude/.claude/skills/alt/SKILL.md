---
name: alt
description: Use when a reply asks the user to make 2 or more decisions, or 1 decision with real alternatives, to format them as the ID | Decision | Recommendation | Alternatives table under its own table ID, the ToDID (recommendation is option a, alternatives b, c, d); and when the user types /alt, /alt N or /alt N M to expand a row's alternatives with trade-offs, cost, risk and a verdict. Not for plain yes/no gates or destructive-action confirmations.
argument-hint: "[ToDID] [row ID ...]"
---

# alt: decision tables and /alt

Arguments: `$ARGUMENTS`

Empty arguments and the user did not type `/alt`: you were loaded to format decisions. Follow "Decision table".
The user typed `/alt` (with or without IDs): follow "/alt".

## Decision table

### When

Use it when the reply asks the user for:

- 2 or more decisions, or
- 1 decision with real alternatives: 2+ viable options a reasonable engineer might pick differently.

Skip it for:

- A plain yes/no gate ("Go?", "send?", "run it?").
- A confirmation before a destructive or irreversible action. Write that in full sentences.
- One clarifying question with no options.
- A format another skill mandates for its own output (`/repeat` read-back, ARS a-d clarification). That format wins there.

### Format

```
Table ToDID-K7Q

| ID | Decision | Recommendation | Alternatives |
|----|----------|----------------|--------------|
| 1 | Queue backend? | a) Postgres + pg-boss | b) Redis + BullMQ c) SQS d) RabbitMQ |
| | | | |
| 2 | Retry policy? | a) 5 tries, exp. backoff | b) 3 tries fixed c) no retry |
| | | | |
| 3 | Deploy target? | a) existing k8s cluster | b) Fly.io c) Lambda |

Answer by table and row: ToDID-K7Q 1a 2b 3c. /alt N expands a row.
```

Rules:

1. Every table has a Table of Decisions ID (ToDID) on its own line directly above it: `Table ToDID-K7Q`. No table goes out without one, and an ID is never reused for another table. Rows are numbered 1, 2, 3 within the table.
   - Log each row first with `did ask` (`~/Documents/dev/decisions/did`), which prints a Decision ID (`DID-K7Q`). The ToDID is the code of row 1's DID, so it is unique. Log rows 2 and up with `--tag ToDID-K7Q --tag row-N`.
   - Row DIDs stay in the log, out of the table. `did show K7Q` is row 1; `did search ToDID-K7Q` lists the other rows. Record answers with `did answer <row DID> <letter>`. `/recc` uses the same row DIDs.
   - If `did` is missing, pick 3 random characters from A-Z0-9 (at least one letter and one digit) and log the rows later.
   - Yes/no gates get a DID in the log but no ToDID.
2. The recommendation is always option a: write it as `a) <pick>` in the Recommendation cell.
3. Short cells. Decision max ~8 words. Recommendation max ~5 words. Each alternative 1-4 words. No sentences, no reasons: reasons belong in `/alt N`.
4. An empty spacer row `| | | | |` between data rows. None after the last row.
5. Label alternatives `b)`, `c)`, `d)`, never `a)`. Max 3. Never repeat the recommendation there. No real alternative: `none` (only allowed when the table has 2+ rows).
6. Max 5 rows. Most blocking first. More than 5: show 5, then the line `N more after these.`
7. The table is the last block of the reply. Any warning or state line goes above it, in prose.
8. Always end with `Answer by table and row: ToDID-K7Q 1a 2b. /alt N expands a row.`, using the table's real ToDID.
9. No bold in cells, no emojis, no em dashes.
10. Start the Decision cell with `[confirm]` when the action removes something, is irreversible, sends Slack, posts to GitHub or Jira as the user, touches production systems, money, keys or Vault, or costs money. `/recc` never takes those rows.
11. When at least one row is not `[confirm]`, end the answer line with ` /recc takes every a.`

### Reading answers

| Input | Meaning |
|-------|---------|
| `ToDID-K7Q 1a 2b`, `K7Q 1a 2b` | rows 1 and 2 of that table |
| `1a 2b`, no table named | rows of the latest table; say which ToDID it was applied to |
| `1y`, `1a` | take the recommendation (option a) |
| `1b`, `1 alt b` | take alternative b (same for c, d) |
| `1n` | reject all; ask what instead |
| `1 later` | defer; leave it open in the log unless it blocks |
| `1: <text>`, `1b <text>` | the pick plus a free-form note (logged as the note) |
| `all y` | take every recommendation in that table |
| `DID-M2Ab` | one row, by its log ID |

Letters are case-insensitive. The `ToDID-` prefix is optional in the user's answer, never in yours. If the answer names no table and rows are still open in more than one, ask which table before acting. Never assume an unanswered row. Act on the answered rows, then re-ask the rest in a new table with a new ToDID: those rows keep their DIDs, and each gets the new ToDID and row number with `did note`. If no row in the new table is new, use the code of its first row's DID only when that code was never a ToDID; otherwise pick an unused random one.

## /alt

- `/alt N`: expand row N of the latest table. `/alt K7Q N` (or `ToDID-K7Q N`) picks the table.
- `/alt N M`: expand each, in order.
- `/alt` alone: expand every row (max 5, then `N more after these.`).
- No table in this conversation: reply exactly `No decision table in this conversation.` and stop.
- N not in the table: `Row N not in the last table (rows 1-K).`

For each row:

```
### 1. Queue backend?

| Option | Trade-offs | Cost / time | Risk |
|--------|------------|-------------|------|
| a) Postgres + pg-boss (rec) | no new infra; lower ceiling | 0 infra, ~1 h | low |
| | | | |
| b) Redis + BullMQ | fast, good UI; new Redis | ~$15/mo, ~3 h | medium: persistence |
| | | | |
| c) SQS | managed; AWS lock-in | ~$1/mo, ~4 h | low |

Verdict: Postgres still wins: under 1k jobs/min and Postgres already runs. Switch to c) past 10k/min.
```

- First row is the recommendation: always `a)`, marked `(rec)`. Alternatives keep their table letters (b, c, d).
- Same spacer rows, same short cells.
- Cost / time in concrete units (dollars, hours, days). Unknown: write `unknown` and say why in the verdict.
- Verdict: does the recommendation still win, and what would flip it. If an alternative now looks better, say so and change the recommendation.
- End with: `Answer: ToDID-K7Q 1a or 1b.`, using the table's real ToDID.

## With other modes

- caveman: the table is payload, not decoration. Cells are fragments, but each Decision cell reads one way only.
- i-have-adhd: Recommendation column is the recommendation-first rule. 5-row cap. The answer line is the next action.
- /msg: never put this table inside a Slack draft. Real choices about a draft go in a table below it.
- /rex: as manager, one row per worker question, Decision cell starting with the worker name (`w3: retry policy?`).
- Do not ask the same decisions again through AskUserQuestion.
