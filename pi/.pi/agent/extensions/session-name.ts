/**
 * Names each session from its first prompt; /session-name [name] renames or shows it.
 * Based on pi's examples/extensions/session-name.ts.
 */

import type { ExtensionAPI } from "@earendil-works/pi-coding-agent";

export default function (pi: ExtensionAPI) {
	pi.on("before_agent_start", async (event) => {
		if (event.messageType !== "user" || !event.prompt || pi.getSessionName()) return;
		const name = event.prompt.replace(/\s+/g, " ").trim().slice(0, 60);
		if (name) pi.setSessionName(name);
	});

	pi.registerCommand("session-name", {
		description: "Set or show session name (usage: /session-name [new name])",
		handler: async (args, ctx) => {
			const name = args.trim();
			if (name) {
				pi.setSessionName(name);
				ctx.ui.notify(`Session named: ${name}`, "info");
			} else {
				const current = pi.getSessionName();
				ctx.ui.notify(current ? `Session: ${current}` : "No session name set", "info");
			}
		},
	});
}
