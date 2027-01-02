#!/usr/bin/env bash
# Tests for pi/.pi/agent/extensions/notify.ts delivery: Notify.app first, osascript fallback.
# Fakes the process runner, so nothing is shown and Notify.app need not exist.
set -euo pipefail
cd "$(dirname "$0")/.."
if ! command -v node >/dev/null || ! node --experimental-strip-types -e 0 2>/dev/null; then
	echo "    skip  node with TypeScript type stripping (22.6+) not found"
	exit 0
fi
node --experimental-strip-types --no-warnings --input-type=module -e '
import assert from "node:assert/strict";
Object.defineProperty(process, "platform", { value: "darwin" });
const { notify } = await import(process.cwd() + "/pi/.pi/agent/extensions/notify.ts");

// fake runner: the app answers with appErr; records every call
const fake = (appErr) => {
	const calls = [];
	const run = (file, args, done) => { calls.push([file, ...args]); if (file === "/app") done?.(appErr); };
	return { calls, run };
};
const t = "pi", b = "ready: \"dir\"";

let f = fake(null);
notify(t, b, f.run, "/app");
assert.deepEqual(f.calls, [["/app", "--title", t, "--body", b]], "app ok: app only");
console.log("    ok    app ok: one call, no osascript");

for (const [label, err] of [["app missing (ENOENT)", Object.assign(new Error("spawn"), { code: "ENOENT" })], ["app exit 2 (not allowed)", Object.assign(new Error("exit"), { code: 2 })]]) {
	f = fake(err);
	notify(t, b, f.run, "/app");
	assert.equal(f.calls.length, 2, label);
	assert.equal(f.calls[1][0], "osascript", label);
	assert.deepEqual(f.calls[1].slice(-2), [t, b], label + ": text passed as argv");
	console.log("    ok    " + label + ": falls back to osascript");
}
'
