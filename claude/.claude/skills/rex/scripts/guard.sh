#!/usr/bin/env bash
# guard.sh: PreToolUse(Bash) hook for the rex manager. It runs next to
# `rex hook pre-tool-use` and denies what that hook lets through:
#   rex new    without -tool claude, a short -name, -slug mgr-<name> and
#              -fleet mgr-*; a brief typed inline; more than REX_MGR_MAX
#              (default 4) live mgr- workers; fewer than 2 free slots; a
#              Layer-defined onboarding prefix missing (rex.*.onboard files).
#   rex reply / rex send to a session showing a prompt or question
#              (wait_reason=input): the user answers those, with `! rex reply`.
#   rex done / retire: only a flag; the session still counts toward the cap.
#   rex wait:  use scripts/await.sh in the background instead.
# Any command over 400 characters that runs rex new or rex reply is denied:
# put the brief in a file and pass it with `< file`.
#
# Onboarding files: ~/.claude/rex.*.onboard, one rule per line,
#   <cwd substring> <prompt prefix>     e.g.  myapp /ob
# A `rex new` whose -cwd contains the substring must start its prompt with
# the prefix (the inline text, or the first line of the `< file`).
#
# Usage: guard.sh < hook-payload.json     (as a hook)
#        guard.sh --self-test             (runs its own checks, exit 0 = pass)
set -euo pipefail

MAX_INLINE=400
GENERIC='^(worker|task|agent|session|job|helper|manager)$'

deny() {
  jq -cn --arg r "rex guard: $1" \
    '{hookSpecificOutput:{hookEventName:"PreToolUse",permissionDecision:"deny",permissionDecisionReason:$r}}'
  exit 0
}

ask() {
  jq -cn --arg r "rex guard: $1" \
    '{hookSpecificOutput:{hookEventName:"PreToolUse",permissionDecision:"ask",permissionDecisionReason:$r}}'
  exit 0
}

ls_json() {
  if [ -z "${LS_CACHE:-}" ]; then
    LS_CACHE=$(rex ls -o json 2>/dev/null) || return 1
  fi
  printf '%s' "$LS_CACHE"
}

check_new() {
  local seg=$1 head text="" tool="" name="" slug="" fleet="" cwd="" file="" i w
  head=${seg%% -- *}
  case $seg in *" -- "*) text=${seg#* -- } ;; esac
  # shellcheck disable=SC2206 # flags are plain words; the prompt is cut off above
  local words=($head)
  for ((i = 0; i < ${#words[@]}; i++)); do
    w=${words[i]}
    case $w in
      -tool) tool=${words[i + 1]:-} ;;
      -name) name=${words[i + 1]:-} ;;
      -slug) slug=${words[i + 1]:-} ;;
      -fleet) fleet=${words[i + 1]:-} ;;
      -cwd) cwd=${words[i + 1]:-} ;;
      '<') file=${words[i + 1]:-} ;;
      '<'*) file=${w#<} ;;
    esac
  done
  [ "$tool" = claude ] || deny "rex new needs -tool claude -model <haiku|sonnet|opus> (the default tool is echo)."
  [ -n "$name" ] || deny "rex new needs -name <1-2 words saying what the worker does> and -slug mgr-<same words> (rule 9)."
  [[ $name =~ ^[a-z0-9]+(-[a-z0-9]+){0,2}$ ]] || deny "-name '$name' must be 1-2 kebab-case words, plus -2 only on a clash (rule 9)."
  local part
  for part in ${name//-/ }; do
    [[ $part =~ $GENERIC ]] && deny "-name '$name' uses a generic word ($part); name what the worker does (rule 9)."
  done
  [ "$slug" = "mgr-$name" ] || deny "-slug must be mgr-$name to match -name (rule 9)."
  [[ $fleet == mgr-* ]] || deny "rex new needs -fleet mgr-<topic> (rule 2)."

  # Onboarding prefixes from layer files.
  local prompt=$text rule sub prefix
  if [ -n "$file" ]; then
    file=${file/#\~/$HOME}
    prompt=$(head -n 1 "$file" 2>/dev/null || true)
  fi
  prompt=${prompt#\"}
  prompt=${prompt#\'}
  for rule in "$HOME"/.claude/rex.*.onboard; do
    [ -f "$rule" ] || continue
    while read -r sub prefix; do
      [ -n "$sub" ] && [ "${sub:0:1}" != "#" ] || continue
      if [[ $cwd == *"$sub"* && $prompt != "$prefix"* ]]; then
        deny "-cwd matches '$sub' ($rule): the prompt must start with '$prefix' (onboard first, then send the brief with rex reply <id> < file)."
      fi
    done < "$rule"
  done

  # Slots.
  local json cap max mine total
  json=$(ls_json) || ask "cannot list sessions to check the worker limit; check it yourself."
  max=${REX_MGR_MAX:-4}
  mine=$(printf '%s' "$json" | jq '[.data[]? | select((.fleet // "") | startswith("mgr-"))
    | select(.state == "queued" or .state == "working" or .state == "needs_input")] | length')
  total=$(printf '%s' "$json" | jq '[.data[]?] | length')
  if [ "$mine" -ge "$max" ]; then
    deny "$mine of your mgr- sessions are live (limit $max, set by the user as REX_MGR_MAX). Idle and done-flagged sessions count. Wait for one, or list finished ones and ask the user to OK rex rm <id> -force."
  fi
  cap=$(rex config get max_concurrent_sessions 2>/dev/null | sed -n 's/.* value=\([0-9][0-9]*\).*/\1/p')
  if [ -n "$cap" ] && [ "$total" -ge $((cap - 2)) ]; then
    deny "$total/$cap sessions used; 2 slots stay free for the user. Ask the user to OK removing finished sessions (rex rm <id> -force)."
  fi
}

check_write() {
  local verb=$1 sel=$2 json reason
  json=$(ls_json) || return 0 # rex hook pre-tool-use already asks when it cannot list
  reason=$(printf '%s' "$json" | jq -r --arg s "$sel" \
    '[.data[]? | select(.short_id == $s or .id == $s or .slug == $s)][0].wait_reason // ""')
  if [ "$reason" = input ]; then
    deny "session $sel shows a permission prompt or question (wait_reason=input). Rule 3: show the user the prompt text word for word and your suggested answer; the user answers it by typing ! rex reply $sel -- <answer> (do not run rex $verb yourself)."
  fi
}

run_hook() {
  local cmd seg verb
  cmd=$(jq -r '.tool_input.command // empty' 2>/dev/null) || exit 0
  [ -n "$cmd" ] || exit 0
  [[ $cmd =~ (^|[^a-zA-Z0-9_./-])rex[[:space:]] ]] || exit 0

  if [[ $cmd =~ rex[[:space:]]+(new|reply)[[:space:]] ]] && [ "${#cmd}" -gt "$MAX_INLINE" ]; then
    deny "command is ${#cmd} characters. Write the brief to a file and pass it on stdin: rex new ... < brief.txt, or rex reply <id> < reply.txt. Inline briefs trip other Bash hooks and land on the process command line."
  fi

  # One rex call per segment; split on newlines and ; && || |
  while IFS= read -r seg; do
    seg=$(printf '%s' "$seg" | sed 's/^[[:space:]]*//')
    [[ $seg == rex[[:space:]]* ]] || continue
    # shellcheck disable=SC2086 # word split on purpose
    set -- $seg
    verb=${2:-}
    case $verb in
      new) check_new "$seg" ;;
      reply | send) [ -n "${3:-}" ] && check_write "$verb" "$3" ;;
      done | retire) deny "rex done only flags a session; it stays live and counts toward the cap until retire_after_hours. To free a slot, ask the user to OK rex rm <id> -force for the exact list (rule 4)." ;;
      wait) deny "do not loop on rex wait. Run ${SKILL_DIR}/scripts/await.sh <id> 30m with run_in_background, one per worker, then ${SKILL_DIR}/scripts/result.sh <id>." ;;
    esac
  done < <(printf '%s\n' "$cmd" | sed -e 's/&&/\n/g' -e 's/||/\n/g' -e 's/[;|]/\n/g')
  exit 0
}

self_test() {
  local tmp fails=0 out
  tmp=$(mktemp -d)
  # shellcheck disable=SC2064 # expand now: tmp is local and gone at exit
  trap "rm -rf '$tmp'" EXIT
  mkdir -p "$tmp/bin" "$tmp/home/.claude"
  # shellcheck disable=SC2016 # the stub's own $1 and $REX_FIXTURE
  printf '%s\n' '#!/bin/sh' \
    'case "$1" in' \
    '  ls) cat "$REX_FIXTURE" ;;' \
    '  config) echo "ok cmd=config id=max_concurrent_sessions value=24 source=file" ;;' \
    'esac' > "$tmp/bin/rex"
  chmod +x "$tmp/bin/rex"
  printf '%s\n' '{"v":1,"data":[' \
    '{"short_id":"aa11","fleet":"mgr-x","state":"working"},' \
    '{"short_id":"bb22","fleet":"mgr-x","state":"needs_input","wait_reason":"input"},' \
    '{"short_id":"cc33","fleet":"mgr-x","state":"needs_input","wait_reason":"review"},' \
    '{"short_id":"dd44","fleet":"","state":"working"}]}' > "$tmp/three.json"
  printf '%s\n' '{"v":1,"data":[' \
    '{"short_id":"aa11","fleet":"mgr-x","state":"working"},' \
    '{"short_id":"bb22","fleet":"mgr-x","state":"working"},' \
    '{"short_id":"cc33","fleet":"mgr-x","state":"needs_input"},' \
    '{"short_id":"ee55","fleet":"mgr-y","state":"needs_input"}]}' > "$tmp/four.json"
  printf 'myapp /ob\n' > "$tmp/home/.claude/rex.work.onboard"
  printf '/ob fix the login bug\n' > "$tmp/ob.txt"
  printf 'You are a worker\n' > "$tmp/plain.txt"

  local good="rex new -tool claude -model sonnet -fleet mgr-t -name ba03-testnet -slug mgr-ba03-testnet -cwd /tmp"
  local long
  long="rex reply aa11 -- $(printf 'x%.0s' $(seq 1 500))"
  # fixture|expect|command
  local cases=(
    "three|allow|$good < $tmp/plain.txt"
    "three|allow|rex ls -o json"
    "three|allow|rex reply cc33 < $tmp/plain.txt"
    "three|deny|rex new -tool claude -model sonnet -fleet mgr-t -cwd /tmp < $tmp/plain.txt"
    "three|deny|rex new -tool claude -model sonnet -fleet mgr-t -name worker-3 -slug mgr-worker-3 -cwd /tmp -- hi"
    "three|deny|rex new -tool claude -model sonnet -fleet mgr-t -name ba03-testnet -slug ba03-testnet -cwd /tmp -- hi"
    "three|deny|rex new -model sonnet -fleet mgr-t -name ba03-testnet -slug mgr-ba03-testnet -- hi"
    "four|deny|$good < $tmp/plain.txt"
    "three|deny|rex reply bb22 -- 1"
    "three|deny|rex send bb22 < $tmp/plain.txt"
    "three|deny|rex done cc33"
    "three|deny|rex wait cc33 -until needs_input -timeout 10m"
    "three|deny|$long"
    "three|deny|cd /tmp && rex new -tool claude -model opus -fleet mgr-t -name fix-login -slug mgr-fix-login -cwd ~/dev/myapp-fix-login < $tmp/plain.txt"
    "three|allow|cd /tmp && rex new -tool claude -model opus -fleet mgr-t -name fix-login -slug mgr-fix-login -cwd ~/dev/myapp-fix-login < $tmp/ob.txt"
    "three|allow|rex new -tool claude -model opus -fleet mgr-t -name fix-login -slug mgr-fix-login -cwd ~/dev/myapp -- /ob fix login"
  )
  local c fx want cmd got
  for c in "${cases[@]}"; do
    fx=${c%%|*}
    want=${c#*|}
    want=${want%%|*}
    cmd=${c#*|*|}
    out=$(jq -cn --arg c "$cmd" '{tool_name:"Bash",tool_input:{command:$c}}' |
      PATH="$tmp/bin:$PATH" HOME="$tmp/home" REX_FIXTURE="$tmp/$fx.json" REX_MGR_MAX=4 "$0")
    case $out in *'"deny"'*) got=deny ;; *'"ask"'*) got=ask ;; *) got=allow ;; esac
    if [ "$got" != "$want" ]; then
      fails=$((fails + 1))
      echo "FAIL want=$want got=$got: ${cmd:0:120}"
    fi
  done
  echo "guard.sh self-test: ${#cases[@]} cases, $fails failed"
  [ "$fails" -eq 0 ]
}

SKILL_DIR=$(cd "$(dirname "$0")/.." && pwd)
if [ "${1:-}" = --self-test ]; then self_test; else run_hook; fi
