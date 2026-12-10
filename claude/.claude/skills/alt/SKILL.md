---
name: alt
description: Use when a reply asks the user to make 2 or more decisions, or 1 decision with real alternatives, to format them as the ID | Decision | Recommendation | Alternatives table (recommendation is option a, alternatives b, c, d); and when the user types /alt, /alt N or /alt N M to expand a row's alternatives with trade-offs, cost, risk and a verdict. Not for plain yes/no gates or destructive-action confirmations.
argument-hint: "[row ID ...]"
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
| ID | Decision | Recommendation | Alternatives |
|----|----------|----------------|--------------|
| DID-K7Q | Queue backend? | a) Postgres + pg-boss | b) Redis + BullMQ c) SQS d) RabbitMQ |
| | | | |
| DID-M2A | Retry policy? | a) 5 tries, exp. backoff | b) 3 tries fixed c) no retry |
| | | | |
| DID-R9X | Deploy target? | a) existing k8s cluster | b) Fly.io c) Lambda |
```

Answer by ID: DID-K7Qy, DID-M2Ab, DID-R9Xc. /alt N expands a row.

Rules:

1. Each row's ID is a Decision ID: `DID-` plus 3 characters from A-Z0-9 (at least one letter and one digit), unique across the log. Create it with `did ask` (`~/Documents/dev/decisions/did`) before showing the table; if `did` is missing, pick a random unused one and log it later. Record answers with `did answer`. Yes/no gates get a DID too. `/alt N` also accepts a DID.
2. The recommendation is always option a: write it as `a) <pick>` in the Recommendation cell.
3. Short cells. Decision max ~8 words. Recommendation max ~5 words. Each alternative 1-4 words. No sentences, no reasons: reasons belong in `/alt N`.
4. An empty spacer row `| | | | |` between data rows. None after the last row.
5. Label alternatives `b)`, `c)`, `d)`, never `a)`. Max 3. Never repeat the recommendation there. No real alternative: `none` (only allowed when the table has 2+ rows).
6. Max 5 rows. Most blocking first. More than 5: show 5, then the line `N more after these.`
7. The table is the last block of the reply. Any warning or state line goes above it, in prose.
8. Always end with `Answer by ID: DID-K7Qy, DID-M2Ab. /alt N expands a row.`, using the table's real DIDs. Every suggested answer is written with the full `DID-` prefix.
9. No bold in cells, no emojis, no em dashes.
10. Start the Decision cell with `[confirm]` when the action removes something, is irreversible, sends Slack, posts to GitHub or Jira as the user, touches production systems, money, keys or Vault, or costs money. `/recc` never takes those rows.
11. When at least one row is not `[confirm]`, end the answer line with ` /recc takes every a.`

### Reading answers

| Input | Meaning |
|-------|---------|
| `DID-K7Qy`, `K7Qy`, `K7Q a`, `K7QA` | take the recommendation (option a) |
| `DID-K7Qb`, `K7Qb`, `K7Q alt b` | take alternative b (same for c, d) |
| `DID-K7Qn` | reject all; ask what instead |
| `DID-K7Q later` | defer; leave it open in the log unless it blocks |
| `DID-K7Q: <text>` | free-form answer (logged as the note) |
| `all y` | take every recommendation |

Letters are case-insensitive. Never assume an unanswered row. Act on the answered rows, then re-ask the rest in a new table that keeps their original DIDs. The `DID-` prefix is optional in the user's answer, never in yours.

## /alt

- `/alt N`: expand row N of the latest table.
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
- End with: `Answer: 1y or 1b.` (`1a` also takes the recommendation.)

## With other modes

- caveman: the table is payload, not decoration. Cells are fragments, but each Decision cell reads one way only.
- i-have-adhd: Recommendation column is the recommendation-first rule. 5-row cap. The answer line is the next action.
- /msg: never put this table inside a Slack draft. Real choices about a draft go in a table below it.
- /rex: as manager, one row per worker question, Decision cell starting with the worker name (`w3: retry policy?`).
- Do not ask the same decisions again through AskUserQuestion.
