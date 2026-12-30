// Desktop notification when a pi turn settles.
// Trimmed from pi's examples/extensions/notify.ts. macOS: Notify.app (built from notify/ in the
// dotfiles repo by `make notify`), which shows its own logo; osascript (Script Editor's icon) when
// the app is missing or fails. Both work inside tmux (OSC 777 does not pass through tmux).
// Elsewhere: OSC 777.
import { execFile } from "node:child_process";
import os from "node:os";
import path from "node:path";
import type { ExtensionAPI } from "@earendil-works/pi-coding-agent";

const NOTIFY_APP = path.join(os.homedir(), "Applications/Notify.app/Contents/MacOS/notify");

type Run = (file: string, args: string[], done?: (err: Error | null) => void) => unknown;

export function notify(title: string, body: string, run: Run = execFile, app = NOTIFY_APP): void {
	if (process.platform === "darwin") {
		// Pass text as argv so quotes in the body cannot break the AppleScript.
		const osascript = () =>
			run("osascript", [
				"-e",
				"on run argv",
				"-e",
				"display notification (item 2 of argv) with title (item 1 of argv)",
				"-e",
				"end run",
				title,
				body,
			]);
		// Any error (app not installed, notifications not allowed, delivery failed) falls back.
		run(app, ["--title", title, "--body", body], (err) => {
			if (err) osascript();
		});
	} else {
		process.stdout.write(`\x1b]777;notify;${title};${body}\x07`);
	}
}

export default function (pi: ExtensionAPI) {
	// agent_settled, not agent_end: pi may still retry, compact or run queued follow-ups.
	pi.on("agent_settled", async () => notify("pi", `ready: ${path.basename(process.cwd())}`));
}
