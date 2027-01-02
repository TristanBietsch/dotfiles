/**
 * On startup, deletes session files under ~/.pi/agent/sessions not modified for 30 days,
 * then removes project folders left empty. The current session is never older than 30 days.
 */

import type { ExtensionAPI } from "@earendil-works/pi-coding-agent";
import { readdir, rm, rmdir, stat } from "node:fs/promises";
import { homedir } from "node:os";
import { join } from "node:path";

const MAX_AGE_MS = 30 * 24 * 60 * 60 * 1000;
const ROOT = join(homedir(), ".pi", "agent", "sessions");

export async function prune(root: string, now: number): Promise<number> {
	let removed = 0;
	for (const dir of await readdir(root, { withFileTypes: true }).catch(() => [])) {
		if (!dir.isDirectory()) continue;
		const path = join(root, dir.name);
		for (const f of await readdir(path)) {
			if (!f.endsWith(".jsonl")) continue;
			const file = join(path, f);
			if (now - (await stat(file)).mtimeMs > MAX_AGE_MS) {
				await rm(file);
				removed++;
			}
		}
		await rmdir(path).catch(() => {}); // only succeeds when empty
	}
	return removed;
}

export default function (pi: ExtensionAPI) {
	pi.on("session_start", async () => {
		await prune(ROOT, Date.now()).catch(() => {}); // never block startup on cleanup
	});
}
