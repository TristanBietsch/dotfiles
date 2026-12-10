import type { ExtensionAPI } from "@earendil-works/pi-coding-agent";

// /clear = alias for built-in /new (Claude Code muscle memory)
export default function (pi: ExtensionAPI) {
  pi.registerCommand("clear", {
    description: "Start a new session (alias for /new)",
    handler: async (_args, ctx) => {
      await ctx.newSession();
    },
  });
}
