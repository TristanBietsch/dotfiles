#!/bin/sh
# await.sh: wait until a rex session has finished its turn, then print one line:
#   ready id=<id> reason=review|input|exited|gone|timeout|error [state=<state>]
# review: the turn is done. input: it shows a permission prompt or a question.
# Run it in the background: the harness wakes the manager when it exits.
#
# needs_input flickers during a turn (subagents, Stop hooks, session start),
# so the session must read needs_input with no waiting_on twice, 5 s apart.
# Usage: sh await.sh <id> [timeout: 90s, 30m or 2h; default 30m]
set -u
set -f # the daemon's fields are split into words below; never glob them

id=${1:?usage: await.sh <id> [timeout]}
t=${2:-30m}
case $t in
  *h) secs=$(( ${t%h} * 3600 )) ;;
  *m) secs=$(( ${t%m} * 60 )) ;;
  *s) secs=${t%s} ;;
  *) secs=$t ;;
esac
deadline=$(( $(date +%s) + secs ))
settled=0
errors=0

while :; do
  if [ "$(date +%s)" -ge "$deadline" ]; then
    echo "ready id=$id reason=timeout"
    exit 0
  fi
  if ! json=$(rex ls -o json 2>/dev/null); then
    errors=$((errors + 1))
    if [ "$errors" -ge 3 ]; then
      echo "ready id=$id reason=error"
      exit 0
    fi
    sleep 5
    continue
  fi
  errors=0
  row=$(printf '%s\n' "$json" | jq -r --arg id "$id" '
    [.data[]? | select(.short_id == $id or .id == $id or .slug == $id)][0]
    // empty | [.state, (.wait_reason // "-"), (.waiting_on // "-")] | join(" ")')
  if [ -z "$row" ]; then
    echo "ready id=$id reason=gone"
    exit 0
  fi
  # shellcheck disable=SC2086 # split "state reason waiting_on" into $1 $2 $3
  set -- $row
  state=$1 reason=$2 on=$3
  case $state in
    done | failed | crashed)
      echo "ready id=$id reason=exited state=$state"
      exit 0 ;;
    needs_input)
      if [ "$on" = "-" ]; then settled=$((settled + 1)); else settled=0; fi ;;
    *)
      settled=0 ;;
  esac
  if [ "$settled" -ge 2 ]; then
    if [ "$reason" = input ]; then reason=input; else reason=review; fi
    echo "ready id=$id reason=$reason state=$state"
    exit 0
  fi
  sleep 5
done
