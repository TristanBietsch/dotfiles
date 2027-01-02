// Braille spinner in the terminal (or tmux pane) title while pi works.
// Trimmed from pi's examples/extensions/titlebar-spinner.ts.
import path from "node:path";
import type { ExtensionAPI, ExtensionContext } from "@earendil-works/pi-coding-agent";

const FRAMES = ["⠋", "⠙", "⠹", "⠸", "⠼", "⠴", "⠦", "⠧", "⠇", "⠏"];

export default function (pi: ExtensionAPI) {
	let timer: ReturnType<typeof setInterval> | undefined;
	const base = () => `π ${path.basename(process.cwd())}`;

	function stop(ctx: ExtensionContext) {
		clearInterval(timer);
		timer = undefined;
		ctx.ui.setTitle(base());
	}

	pi.on("agent_start", async (_event, ctx) => {
		stop(ctx);
		let i = 0;
		timer = setInterval(() => ctx.ui.setTitle(`${FRAMES[i++ % FRAMES.length]} ${base()}`), 80);
	});
	pi.on("agent_settled", async (_event, ctx) => stop(ctx));
	pi.on("session_shutdown", async (_event, ctx) => stop(ctx));
}
