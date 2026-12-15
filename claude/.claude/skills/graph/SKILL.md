---
name: graph
description: Draw ONE clean Mermaid diagram that explains a whole system, flow, spec or codebase area at a glance. Use when the user types /graph <thing>, asks for "a diagram", "a graph", "a chart of how this works", "mermaid", or when another skill (such as /understand) needs its one diagram.
---

# graph

Goal: one Mermaid diagram a newcomer can read in 30 seconds and then explain the system from it. One diagram, not several.

## Input

`/graph <url-or-path-or-topic> [focus]`. Read the source fully first (connector, file or codebase). If the source cannot be read, stop and say so. Do not draw from memory.

## Pick the type

1. Things moving through stages, with branches or failures: `flowchart LR`.
2. Several actors talking in time order (APIs, webhooks, users): `sequenceDiagram`.
3. Lifecycle of one object (order, deposit, ticket): `stateDiagram-v2`.
4. Data model: `erDiagram`.

When unsure, use `flowchart LR`. Never use more than one diagram.

## Shape rules

- 8 to 15 nodes. More than 15: merge steps or drop detail. Fewer than 6: the diagram is probably not needed.
- One `subgraph` per owner (customer, our system, vendor, admin), so it is clear who does what.
- Node labels: 1 to 4 words, nouns for things, verbs for steps. Same word for the same thing everywhere.
- Every edge has a short verb label (`-- "mints NXDL" -->`).
- Happy path runs left to right in a straight line. Failure and exception paths use dotted edges (`-.->`) and branch off below.
- Decisions are diamonds (`{Name matches?}`) with `yes` / `no` edge labels.
- At most 3 `classDef` styles: `ok`, `warn`, `ext`. No other colors, no emojis.

## Syntax safety

- Node IDs are plain `camelCase` with no spaces. Put the label in quotes: `vault["Customer vault"]`.
- Quote any label that contains `( ) [ ] { } : ; , # / < > &` or the words `end`, `graph`, `subgraph`.
- No `<br>` unless needed; never HTML other than `<br>`.
- If `mmdc` is on PATH, validate: `mmdc -i diagram.mmd -o /tmp/diagram.svg`. Do not install it. Without it, re-read the diagram once against these rules.

## Output

1. The diagram in a ```` ```mermaid ```` block.
2. "How to read it": 3 to 5 lines that walk the main path in order.
3. "Left out": one line naming what the diagram skips on purpose.

When the user asks for a file, write it to `~/Documents/understand/<slug>.mmd` or the path they give.
