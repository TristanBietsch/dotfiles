# handbook references: quoted examples from the training manual

Source (channel and company names swapped for generic words): Notion "workflow training" (430c7f6117b3805dbc1bf227229b22a5) and its 10 subpages, read 2026-12-08. Quotes are exact, typos included. Tag: [user] = the user wrote it; [agent] = added later by an agent (per manual-plan.md). Weight [user] lines. [agent] lines copy the shape but read flatter: even length, no typos, no "!", no "i".

## Openings

- [user] "Ghostty is the standard" (1. install a terminal emulator). Claim first, then the command.
- [user] "ask claude or codex to install https://github.com/TristanBietsch/rex" (2. install rex). Action first, bare URL.
- [user] "now, lets go back to claude code in the previous tab" (4. set up claude code). Picks up where the last page ended.
- [user] "there are many ways to get context, which is needed for the agent." (6. prompting and context)
- [agent] "this is how i actually use rex day to day. claude code is the PM and the agents do the work. i just read and approve." (7. a real day with rex)

## Endings

- [user] "**Thats it!**" (3. first use)
- [user] "lets try it out !" (4. set up claude code)
- [user] "now check out the file it created!" (5. using rex in claude code)
- [user] "review it for accuracy" (6. prompting and context, last step of the list, no closer after it)
- [agent] "run `rex status`, answer anything that is waiting, and mark finished sessions with `rex done`." (7)

## Casing

- [user] Page titles: "1. install a terminal emulator", "6. prompting and context".
- [user] Headings: "## summary", "## the manual", "## where our time goes now".
- [user] Tool names lowercase in prose: "open ghostty", "type “claude” to open claude code", "connect all MCPs such as notion, slack, grafana, etc..".
- [user] Mixed "i" and "I": "i have spent the last 3 years ...", "I do not care about looks". Always write "i" (decided).
- Case kept: every prompt block is sentence case ("Set up this Mac to match my team dev workflow."), and so are acronyms ("PM", "MCPs", "PR").

## Person and tone

- [user] Flat opinion: "all of the other orchestrators are subpar, and we can fork rex and add [team]-specific features." (2)
- [user] Goal line, bold and underlined: "the goal of my workflow is to have as little friction as possible between thoughts and action." (main)
- [user] "anything that gets in the way of this is removed." (main)
- [user] "we" in a demo callout: "we **clearly define the task** (brain dump as much context as possible → refine it in claude → review & send it)" (5)
- [user] Spelled out "do not": "(you do not have to)", "format does not matter", "I do not care about looks".

## "why?" lines

- [user] "**why?** peak dev ergonomics and highly customizable" (1)
- [user] "**why?** Rex gives you one terminal board to run and track many AI coding agents at once ..." (5; long, the exception)
- [user] "why? most of it is repeatable and automatable" (main, not bold)
- [agent] "**why?** your setup matches the team, so the same prompts work for everyone." (4)
- [agent] "**why?** every extra agent costs more tokens." (5)

## Steps

- [user] (3. first use)
  ```
  1. open ghostty
  2. type “claude” to open claude code
  3. open a new tab `cmd+T`
  4. type “rex doctor”
     - if all checks pass, move on. if not, ask claude to fix.
     - follow and read the prompts!
  ...
  7. lets make a new agent:
     1. press `n`
     2. follow the wizard
     3. launch !
  ```
- [user] (6) "how to make prompts:" then 4 numbered steps, e.g. "refine this prompt / instructions until it is 80% perfect. usually 2-3 iterations."

## Copy blocks and prompts

- [user] Lead-in, then a fenced ```markdown block: "in the tab with claude code (or codex) running, paste the following:" (5)
- Prompt shape (2, 4, 5): a goal paragraph, `Ground rules` bullets ("Never use sudo. Everything installs under $HOME."), numbered steps or `Phase 0..4`, then a report-back list ("Give me a short summary with: ...").
- [user] One-liner: "ask claude:" then `install ghostty [your-favorite-theme] and [your-favorite-font]` (1)
- [user] Inline: "say `refine my prompt into a coherent plan of action` or something similar." (6)

## Callouts and layout

- [user] Optional, gray, right column (1):
  > **optional**
  > themes and fonts for fun, pick one! (you do not have to)
  > https://terminalcolors.com/tags/dark/
- [user] Demo explainer, blue, right column of the prompt (5): "**what are we doing?**" then 4 bullets, each with a bold phrase.
- [user] Index page: bold hook "**How i automated most of my work. you can (and should) too.**", the goal line, a stats image with a notes column, then "## the manual" and the numbered subpage list.
- [agent] "go through these pages in order. each one is short." (main)
- [agent] Cheat sheet (10): table `command | what it does`, e.g. "`rex status` | one line: what is working and what needs you".

## Numbers

- [user] "(1,100 msgs in our two eng channels, oct 26 to dec 8)"
- [user] "**\~55.5% of all messages**", "review asks + verdicts = 23% of everything"
- [user] "team totals only, no names. 93% match on a 30-msg spot check"

## Lines not to copy

- [user] "rex is designed to be easy to use, configurable, auditable, modular, and more." List of adjectives, no facts.
- [user] "rex also has a built-in audit trail, and many more features." Vague tail.
- [user] "Now, lets see how **powerful** rex can be." Hype word. Keep the energy, drop the word.

## Lines that read agent-written

From manual-plan.md (marked "new") and by shape. All are fine as content, but weaker models of the voice.

- 2: "when it is done, claude gives you a short report with the versions, your config file and the output of `rex status` and `rex ls`."
- 2: "inside claude code, rex prints lines like `ok cmd=status needs_input=0 ...` instead of a table. thats normal."
- 2: "if it stops and asks you something, read it and answer it yourself. **why?** you should know what changes on your machine."
- 4: the "**why?** your setup matches the team ..." line and the `/color blue` line.
- 5: "at this point i would spend some time getting used to the board: ..." (the user started it; the agent finished it), and the last 3 paragraphs (rex ls, one agent vs many, model by job).
- 7, 8, 9, 10: whole pages.
- main: "go through these pages in order. each one is short."
