// One plain footer line, like the tmux status bar: model, context %, cost, git branch.
// Trimmed from pi's examples/extensions/custom-footer.ts.
import type { AssistantMessage } from "@earendil-works/pi-ai";
import type { ExtensionAPI } from "@earendil-works/pi-coding-agent";
import { truncateToWidth } from "@earendil-works/pi-tui";

export default function (pi: ExtensionAPI) {
	pi.on("session_start", async (_event, ctx) => {
		ctx.ui.setFooter((tui, theme, footerData) => ({
			dispose: footerData.onBranchChange(() => tui.requestRender()),
			invalidate() {},
			render(width: number): string[] {
				let cost = 0;
				for (const e of ctx.sessionManager.getBranch()) {
					if (e.type === "message" && e.message.role === "assistant") {
						cost += (e.message as AssistantMessage).usage.cost.total;
					}
				}
				const pct = ctx.getContextUsage()?.percent;
				const parts = [
					theme.fg("text", ctx.model?.id ?? "no model"),
					theme.fg("muted", pct == null ? "–%" : `${Math.round(pct)}%`),
					theme.fg("muted", `$${cost.toFixed(2)}`),
					theme.fg("muted", footerData.getGitBranch() ?? ""),
				];
				return [truncateToWidth(` ${parts.join("  ")}`, width)];
			},
		}));
	});
}
