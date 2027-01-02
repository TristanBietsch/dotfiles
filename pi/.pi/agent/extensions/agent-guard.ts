import { spawnSync } from "node:child_process";
import type { ExtensionAPI } from "@earendil-works/pi-coding-agent";

// Safety layer: every tool call goes to the Rust agent-guard binary
// (~/dotfiles/agent-guard, built by `make guard`). Fails closed.
const BIN = `${process.env.HOME}/.local/bin/agent-guard`;

export default function (pi: ExtensionAPI) {
  pi.on("tool_call", async (event, ctx) => {
    let v: { decision?: string; reason?: string };
    try {
      const payload = JSON.stringify({ tool: event.toolName, input: event.input, cwd: ctx.cwd });
      const r = spawnSync(BIN, ["pi"], { input: payload, encoding: "utf8", timeout: 5000 });
      if (r.error) throw r.error;
      if (r.status !== 0) throw new Error(`exit ${r.status} ${r.signal ?? ""} ${r.stderr}`.trim());
      v = JSON.parse(r.stdout);
    } catch (e) {
      return {
        block: true,
        reason: `agent-guard unavailable, every tool call is blocked (fail closed): ${(e as Error).message}. Fix: cd ~/dotfiles && make guard`,
      };
    }
    if (v.decision === "allow") return undefined;
    if (v.decision === "ask") {
      if (ctx.hasUI && (await ctx.ui.confirm("agent-guard: allow?", `${v.reason}\n\n${event.toolName}: ${JSON.stringify(event.input)}`)))
        return undefined;
      return { block: true, reason: `agent-guard: ${v.reason} (${ctx.hasUI ? "declined" : "needs confirmation, no UI: denied"})` };
    }
    return { block: true, reason: `agent-guard: ${v.reason ?? `unknown decision ${v.decision}`}` };
  });
}
