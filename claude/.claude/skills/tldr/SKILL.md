---
name: tldr
description: Use when the user asks for a tl;dr or a shorter version - "tldr", "tldr the above", "tldr <topic>", "as short as possible", "condense", "ELI5", "short version", "phone" - and at the end of any reply longer than ~15 lines. Gives a strict, numbered, few-word summary of the last reply, a topic or the current state of work.
---

# tldr (v2)

Answer with the shortest summary that keeps every fact the user needs. Nothing else.

## Scope

| Ask | Summarize |
|---|---|
| `tldr` / `tldr the above` | your last reply |
| `tldr <topic>` (tonight, this feature, the plan) | that topic, from this conversation |
| `tldr` about state (what's running, where are we) | live state: check the real sources first (task runner, tracker, git); never from memory |

## Format (strict)

1. Numbered list, default 3 lines, never more than 5. Each line ~10 words or fewer.
2. Order: done, running, stuck, then a last line starting **You:** with the user's actions (omit if none).
3. Facts only. No new claims. Anything not checked this turn ends with "(unverified)".
4. No preamble, no recap of the question, no offers, no closing line, no tables, no bold except **You:**.
5. Keep exact names, IDs, numbers, paths, commands.

## Variants

- **ELI5**: each line says what it does for the user, in plain words, no jargon or acronyms.
- **as short as possible / shortest**: at most 2 lines.
- **tldr <feature>**: line 1 what it is, line 2 how it works, line 3 status.
- **Phone mode**: when the user says "phone", "on my phone", "mobile", or is clearly replying from a phone or remote session (short typed messages, typos, no code): 1-2 lines, no list, end with the one action they can do from the phone, if any.

## Auto tldr

Any reply longer than ~15 lines (excluding code blocks and tables the user asked for) ends with:

```
tldr: <one line, ~12 words>. You: <action, if any>.
```

Skip it for replies that are already a tldr, for code-only replies, and for replies that only ask the user a multiple-choice question.

## Before sending

1. Count lines and words; cut to the limits.
2. Delete any line that repeats another.
3. Check every number and name against the source.

## Examples

See [examples.md](examples.md).
