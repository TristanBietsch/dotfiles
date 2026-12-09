---
name: handbook
description: Write guides, manuals, onboarding pages, setup guides, how-to docs and explainer pages in the user's training-manual style (lowercase prose, short lines, "why?" lines, copy-paste prompt blocks, numbered steps). Use when the user types /handbook or says "write this like the training manual" or "in the handbook style". Written docs only; Slack, PR, Jira and spoken text go to /voice and /msg.
disable-model-invocation: true
argument-hint: "[what to write]"
---

# handbook: write docs like the training manual

The model is the user's Notion training manual ("workflow training", 10 pages). It reads like a teammate showing you their setup: short lines, flat opinions, one action at a time, and the prompt you paste ready to copy. Quoted examples, and the lines that came from an agent rather than the user, are in `references.md` next to this file. Read it before your first draft in a session.

## Scope

- Yes: guides, manuals, onboarding, setup guides, how-to pages, explainer pages, cheat sheets, READMEs written for teammates.
- No: Slack, PR and Jira text, status updates, speaker notes. Use `/voice` for how those sound and `/msg` for anything sent to Slack.
- Terminal style modes (caveman and similar) never apply to the doc itself.
- The task is `$ARGUMENTS`, or the user's latest writing request if empty.

## Rules

1. **Lowercase prose.** Sentences, headings and page titles start lowercase: "install a terminal emulator", "go through these pages in order." Tool names in prose are lowercase too (ghostty, claude code, rex, notion, slack). First person is "i".
2. **Where case stays.** Copy-paste prompts, code, commands, paths, URLs, keys and table cells holding commands keep their exact case. Acronyms stay upper (PM, PR, MCP, CI). A prompt block is written in normal sentence-case English.
3. **Person.** "you" for the reader, "i" for what the author does or thinks ("this is how i actually use rex day to day"), "we" only when walking through a demo together ("we clearly define the task").
4. **Short.** Most sentences under 15 words. One or two sentences per paragraph, blank line between. No paragraph over 3 lines.
5. **Opinions flat.** State the pick without hedging: "Ghostty is the standard". At most one opinion per page, and it gets a reason.
6. **"why?" lines.** After a choice or an instruction that needs a reason, add `**why?**` then one lowercase sentence: "**why?** peak dev ergonomics and highly customizable". Use it where the reader would ask, not after every line: at most 1 per section.
7. **Open on the action or the claim.** No intro paragraph, no "in this guide". First line is the first thing to do or the one-line point: "ask claude or codex to install ...", "now, lets go back to claude code in the previous tab".
8. **End on the next action.** Last line is what to do next, or a short send-off that fits this page. The manual's "Thats it!" and "now check out the file it created!" show the shape; write your own, don't reuse them word for word. No summary, no recap, no "let me know".
9. **Steps.** Numbered list, one action per step, verb first. The command sits on the step line: "open a new tab `cmd+T`". Sub-steps nest as a second numbered list. Sub-bullets only for a condition ("if all checks pass, move on. if not, ask claude to fix.") or what you should see.
10. **Say it once.** Each fact appears once on the page. Don't restate a step in its sub-bullet, an opener in a section, or a step in the report-back list.
11. **Copy blocks.** Anything the reader pastes into an agent goes in a fenced ```markdown block, introduced by one lowercase line ("in the tab with claude code running, paste the following:"). A long prompt has: the goal, `Ground rules` bullets, numbered phases, and a report-back list. A one-liner goes after "ask claude:" as inline code with `[placeholders]`.
12. **Optional bits.** Put them in a gray callout titled **optional**, with "(you do not have to)" in the body. Demo explanations go in a blue callout titled **what are we doing?** with bullets that bold the key phrase. In a plain markdown file, write a callout as a blockquote whose first line is the bold title.
13. **Layout.** Long pages split into a numbered set: an index page plus short subpages titled `N. lowercase verb phrase`. The index says "go through these pages in order. each one is short." In Notion, put the main content left and the callout right in two columns. A reference page is a two-column table (`command | what it does`), no prose.
14. **Numbers, not adjectives.** Give the count, range or date: "(1,100 msgs in our two eng channels, oct 26 to dec 8)", "usually 2-3 iterations", "80% perfect". Team totals only, no names of people.
15. **Links and names.** Paste bare URLs on their own line, not hidden behind link text. Name the exact tool and command.
16. **Allowed symbols:** →, ≠, ×, ~, &, +. **Never:** em dash, en dash, emoji (the page icon is the only exception), "not X but Y" contrasts, forced triads, hype ("powerful", "seamless", "robust", "game-changer", "unlock", "leverage", "delve"), one-line closers that repeat the point.

## Page shapes

How-to or setup page:
```
<first action or one-line claim>
<command or copy block>
**why?** <one reason>
<numbered steps, if more than one action>
<what you should see, 1 to 2 lines>
<optional callout, if any>
<next action or send-off>
```

Index page: bold one-line hook, the goal in one line, the evidence with real numbers, then the numbered subpage list.

Explainer page: one line on what this is, then one short `###` section per part (2 to 4 lines each, a "why?" where needed), then the next action. Merge any part shorter than 2 lines into its neighbour; aim for 3 to 5 sections.

## What this style is NOT

- Not all-lowercase everywhere: prompts, code and acronyms keep their case.
- Not slang. No "gonna", "tbh", "lol", "super", "vibes", "crush it". "lets" and "thats" without the apostrophe are fine; don't add typos on purpose.
- Not caveman. Sentences keep their articles and read as normal English, only short.
- Not cheerful. At most one "!" per page, at the end. No "Hey team", no "Happy hacking".
- Not a "why?" on every line, and not a callout on every section.
- Not vague. "and many more features" and "easy to use, configurable, auditable, modular, and more" are the user's own weakest lines; don't copy them.

## Process

1. Get the facts: commands, paths, versions, numbers. Ask for any you don't have; never invent a flag, command or number. Mark guesses `[check]`.
2. Pick the shape (how-to, setup, explainer, index plus subpages).
3. Draft with the rules above.
4. Run the `humanizer` skill rules over the prose (not over copy blocks or code). It removes AI tells only: it must not change meaning, facts, commands, links or casing.
5. Run the check below, fix, then hand over the draft. Write to Notion or any shared place only when the user asks.

## Check before handing over

- [ ] Prose and headings start lowercase; prompts, code and acronyms keep their case.
- [ ] First line is an action or a claim; last line is the next action or a send-off.
- [ ] No paragraph over 3 lines; most sentences under 15 words.
- [ ] Every pasteable prompt is in a fenced block with a one-line lead-in.
- [ ] Steps are numbered, one action each, command on the step line.
- [ ] Each fact appears once; the send-off is not copied from the manual.
- [ ] "why?" lines: at least one per page, at most one per section.
- [ ] Optional parts are in an **optional** callout.
- [ ] Zero em dashes, en dashes and emoji (grep for U+2014, U+2013).
- [ ] No hype words, triads, contrasts, recap or closer.
- [ ] Every command, number and link came from the user or a source; guesses are marked `[check]`.
