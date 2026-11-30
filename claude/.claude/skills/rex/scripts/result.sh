#!/bin/sh
# result.sh: print the last RESULT block a rex session wrote, from its clean
# transcript (rex export -o txt). With no block, print the last lines and
# exit 3, so the manager can ask the worker for one.
# Usage: sh result.sh <id> [lines to show when there is no block; default 60]
set -u

id=${1:?usage: result.sh <id> [lines]}
n=${2:-60}

txt=$(rex export "$id" -o txt) || exit $?

# A block starts at a line holding only RESULT (optionally after the ⏺ bullet)
# and ends at the agent's footer, the prompt box or a frame separator.
block=$(printf '%s\n' "$txt" | awk '
  /^[[:space:]]*(⏺[[:space:]]*)?RESULT[[:space:]]*$/ { buf = "RESULT\n"; grab = 1; next }
  grab && /^(✻|✶|✳|✢|·|─|❯|-----)/ { grab = 0; last = buf; next }
  grab { sub(/^[[:space:]]+/, ""); buf = buf $0 "\n"; next }
  END { if (grab) last = buf; printf "%s", last }
')

if printf '%s' "$block" | grep -q '^status:'; then
  printf '%s' "$block"
  exit 0
fi
printf '%s\n' "$txt" | tail -n "$n"
exit 3
