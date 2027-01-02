// Desktop notification when a pi turn settles.
// Trimmed from pi's examples/extensions/notify.ts. macOS: osascript, which works inside tmux
// (OSC 777 does not pass through tmux). Elsewhere: OSC 777.
import { execFile } from "node:child_process";
import path from "node:path";
import type { ExtensionAPI } from "@earendil-works/pi-coding-agent";

function notify(title: string, body: string): void {
	if (process.platform === "darwin") {
		// Pass text as argv so quotes in the body cannot break the AppleScript.
		execFile("osascript", [
			"-e",
			"on run argv",
			"-e",
			"display notification (item 2 of argv) with title (item 1 of argv)",
			"-e",
			"end run",
			title,
			body,
		]);
	} else {
		process.stdout.write(`\x1b]777;notify;${title};${body}\x07`);
	}
}

export default function (pi: ExtensionAPI) {
	// agent_settled, not agent_end: pi may still retry, compact or run queued follow-ups.
	pi.on("agent_settled", async () => notify("pi", `ready: ${path.basename(process.cwd())}`));
}
