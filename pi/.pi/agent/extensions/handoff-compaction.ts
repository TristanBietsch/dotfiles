/**
 * Compaction summary in the owner's handoff format (same sections as prompts/handoff.md), v2:
 * - real `git status` / `git diff --stat` go into the prompt, so State and Open work are not from memory
 * - in a git repo, the summary is also saved as docs/handoffs/<project>-<date>.md, after an agent-guard
 *   write check (no private names in public repos)
 * Uses the active model; keeps pi's recent-turn cut point. Any failure falls back to pi's default.
 * Based on pi's examples/extensions/custom-compaction.ts.
 */

import { spawnSync } from "node:child_process";
import { mkdir, writeFile } from "node:fs/promises";
import { basename, join } from "node:path";
import { uuidv7 } from "@earendil-works/pi-ai";
import type { ExtensionAPI } from "@earendil-works/pi-coding-agent";
import { convertToLlm, serializeConversation } from "@earendil-works/pi-coding-agent";

const GUARD = `${process.env.HOME}/.local/bin/agent-guard`;
const MAX_STATE = 4000;

const FORMAT = `Summarize the conversation below as a handoff, so the agent can continue with only this summary plus the most recent turns.
Use exactly these sections, short and factual, file:line and commands over prose:

## 0. Start here: the goal in one line, what to read first, the next command to run.
## 1. Rules that bite: constraints from the owner or the repo that must not be broken.
## 2. State: what is done and verified (with which command), what is not.
## 3. Decisions made: each decision and why, including options rejected.
## 4. Open work: branches, uncommitted paths, running processes.
## 5. Waiting on the owner: decisions, logins, signatures, each as the exact question or command.
## 6. Next, in order: numbered steps.
## 7. Gotchas: things that failed or wasted time.
## 8. Pointers: docs, issues, files.

Write "none" for an empty section. Never include secrets, tokens or key values.
If <repo-state> is given, it is the real current state: use it for sections 2 and 4 over anything the conversation says.`;

function guardAllows(path: string, content: string, cwd: string): boolean {
	const r = spawnSync(GUARD, ["pi"], {
		input: JSON.stringify({ tool: "write", input: { path, content }, cwd }),
		encoding: "utf8",
		timeout: 5000,
	});
	if (r.error || r.status !== 0) return false; // fail closed
	try {
		return JSON.parse(r.stdout).decision === "allow";
	} catch {
		return false;
	}
}

export default function (pi: ExtensionAPI) {
	pi.on("session_before_compact", async (event, ctx) => {
		const { preparation, signal } = event;
		const { messagesToSummarize, turnPrefixMessages, tokensBefore, firstKeptEntryId, previousSummary } = preparation;
		const model = ctx.model;
		if (!model) return;

		const top = await pi.exec("git", ["rev-parse", "--show-toplevel"], { cwd: ctx.cwd, signal, timeout: 5000 });
		const root = top.code === 0 ? top.stdout.trim() : "";
		let repoState = "";
		if (root) {
			const st = await pi.exec("git", ["status", "--short", "--branch"], { cwd: root, signal, timeout: 5000 });
			const diff = await pi.exec("git", ["diff", "--stat", "HEAD"], { cwd: root, signal, timeout: 5000 });
			const state = `$ git status --short --branch\n${st.stdout}\n$ git diff --stat HEAD\n${diff.stdout}`.slice(0, MAX_STATE);
			repoState = `\n\n<repo-state>\n${state}\n</repo-state>`;
		}

		const conversation = serializeConversation(convertToLlm([...messagesToSummarize, ...turnPrefixMessages]));
		const previous = previousSummary ? `\n\n<previous-summary>\n${previousSummary}\n</previous-summary>` : "";

		let summary: string;
		let usage;
		try {
			const response = await ctx.modelRegistry.complete(
				model,
				{
					messages: [
						{
							role: "user" as const,
							content: [
								{
									type: "text" as const,
									text: `${FORMAT}${previous}${repoState}\n\n<conversation>\n${conversation}\n</conversation>`,
								},
							],
							timestamp: Date.now(),
						},
					],
				},
				{ maxTokens: 8192, signal, cacheRetention: "none", sessionId: uuidv7() },
			);
			summary = response.content
				.filter((c): c is { type: "text"; text: string } => c.type === "text")
				.map((c) => c.text)
				.join("\n");
			usage = response.usage;
		} catch (error) {
			ctx.ui.notify(`Handoff compaction failed, using default: ${error instanceof Error ? error.message : error}`, "warning");
			return;
		}
		if (!summary.trim()) return;

		if (root) {
			const project = basename(root);
			const date = new Date().toISOString().slice(0, 10);
			const file = join(root, "docs", "handoffs", `${project}-${date}.md`);
			const body = `# ${project} handoff, ${date}\n\n${summary.trim()}\n`;
			if (guardAllows(file, body, root)) {
				try {
					await mkdir(join(root, "docs", "handoffs"), { recursive: true });
					await writeFile(file, body);
					ctx.ui.notify(`Handoff saved: ${file}`, "info");
				} catch (error) {
					ctx.ui.notify(`Handoff file not saved: ${error instanceof Error ? error.message : error}`, "warning");
				}
			} else {
				ctx.ui.notify("Handoff file not saved: agent-guard denied the write", "warning");
			}
		}

		return { compaction: { summary, firstKeptEntryId, tokensBefore, usage } };
	});
}
