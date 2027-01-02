// Built-in tool calls collapse to one line; ctrl+o expands to full output.
// Trimmed from pi's examples/extensions/minimal-mode.ts.
import type { ExtensionAPI, Theme } from "@earendil-works/pi-coding-agent";
import {
	createBashToolDefinition,
	createEditToolDefinition,
	createFindToolDefinition,
	createGrepToolDefinition,
	createLsToolDefinition,
	createReadToolDefinition,
	createWriteToolDefinition,
	formatReadLineRange,
} from "@earendil-works/pi-coding-agent";
import { Text } from "@earendil-works/pi-tui";
import { homedir } from "node:os";

const short = (p: string) => (p.startsWith(homedir()) ? `~${p.slice(homedir().length)}` : p);
const line = (theme: Theme, name: string, rest: string) =>
	new Text(` ${theme.fg("toolTitle", theme.bold(name))} ${theme.fg("muted", rest)}`, 0, 0);

// Collapsed: nothing (the call line is the whole entry). Expanded: the tool's text output.
function renderResult(
	result: { content: { type: string; text?: string }[] },
	{ expanded }: { expanded: boolean },
	theme: Theme,
) {
	const text = result.content.find((c) => c.type === "text")?.text?.trim();
	if (!expanded || !text) return new Text("", 0, 0);
	return new Text(`\n${text.split("\n").map((l) => ` ${theme.fg("toolOutput", l)}`).join("\n")}`, 0, 0);
}

// "self": no Box around the call, so a collapsed call is exactly one line.
const minimal = { renderShell: "self" as const, renderResult };

export default function (pi: ExtensionAPI) {
	const cwd = process.cwd();

	pi.registerTool({
		...createReadToolDefinition(cwd),
		renderCall: (a, theme) => line(theme, "read", short(a.path || "") + formatReadLineRange(a.offset, a.limit)),
		...minimal,
	});
	pi.registerTool({
		...createBashToolDefinition(cwd),
		renderCall: (a, theme) => line(theme, "$", (a.command || "...").split("\n")[0]),
		...minimal,
	});
	pi.registerTool({
		...createEditToolDefinition(cwd),
		renderCall: (a, theme) => line(theme, "edit", short(a.path || "")),
		...minimal,
	});
	pi.registerTool({
		...createWriteToolDefinition(cwd),
		renderCall: (a, theme) => line(theme, "write", short(a.path || "")),
		...minimal,
	});
	pi.registerTool({
		...createFindToolDefinition(cwd),
		renderCall: (a, theme) => line(theme, "find", `${a.pattern || ""} in ${short(a.path || ".")}`),
		...minimal,
	});
	pi.registerTool({
		...createGrepToolDefinition(cwd),
		renderCall: (a, theme) => line(theme, "grep", `/${a.pattern || ""}/ in ${short(a.path || ".")}`),
		...minimal,
	});
	pi.registerTool({
		...createLsToolDefinition(cwd),
		renderCall: (a, theme) => line(theme, "ls", short(a.path || ".")),
		...minimal,
	});
}
