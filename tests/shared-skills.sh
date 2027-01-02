#!/usr/bin/env bash
# claude-skills check-shared: a shared skill needs a Shared review line, a
# portable frontmatter and a stowed link; anything else fails.
set -uo pipefail
cd "$(dirname "$0")/.." || exit 1
for dep in git jq tar claude stow; do
	command -v "$dep" >/dev/null || { echo "    skip  shared-skills (no $dep)"; exit 0; }
done
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
fail=0
check() { if eval "$2"; then echo "    ok    $1"; else echo "    FAIL  $1"; fail=1; fi; }

repo=$tmp/repo
mkdir -p "$repo/claude/.local/bin" "$repo/agents/.agents/skills" "$tmp/home/.agents/skills"
cp claude/.local/bin/claude-skills "$repo/claude/.local/bin/"
skill() { # name [extra frontmatter line]
	mkdir -p "$repo/claude/.claude/skills/$1"
	printf -- '---\nname: %s\ndescription: test\n%s\n---\n' "$1" "${2:-}" >"$repo/claude/.claude/skills/$1/SKILL.md"
	ln -s "../../../claude/.claude/skills/$1" "$repo/agents/.agents/skills/$1"
	ln -s "$repo/claude/.claude/skills/$1" "$tmp/home/.agents/skills/$1"
}
run() { HOME=$tmp/home "$repo/claude/.local/bin/claude-skills" check-shared >"$tmp/out" 2>&1; }

echo "  shared-skills"
skill good
echo "- Shared: good — test" >"$repo/claude/.claude/skills/INSTALLED.md"
run
check "reviewed, stowed skill passes" "grep -q 'PASS  good' $tmp/out"

skill noreview
run
check "link without a Shared line fails" "! run && grep -q 'FAIL  noreview: no review line' $tmp/out"
rm "$repo/agents/.agents/skills/noreview"

skill manual 'disable-model-invocation: true'
echo "- Shared: manual — test" >>"$repo/claude/.claude/skills/INSTALLED.md"
run
check "manual-only skill fails" "! run && grep -q 'FAIL  manual: disable-model-invocation' $tmp/out"
rm "$repo/agents/.agents/skills/manual"

rm "$tmp/home/.agents/skills/good"
run
check "unstowed link fails" "! run && grep -q 'FAIL  good: not stowed' $tmp/out"
exit "$fail"
