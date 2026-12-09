#!/bin/sh
# fleet.sh: read-only board for the rex manager.
# One row per session (the manager's mgr-* sessions first), then slot use.
# Usage: fleet.sh (call it by its path: the rex hook asks about `sh <script>`)
set -eu

command -v jq >/dev/null 2>&1 || { echo "fleet.sh: needs jq" >&2; exit 1; }

json=$(rex ls -o json)
cap=$(rex config get max_concurrent_sessions 2>/dev/null | sed -n 's/.* value=\([0-9][0-9]*\).*/\1/p')

printf '%s\n' "$json" | jq -r --arg cap "${cap:-?}" '
  def mine: ((.fleet // "") | startswith("mgr-"));
  def idle: if .last_event_at then (now - (.last_event_at | sub("\\.[0-9]+"; "") | fromdateiso8601)) | floor else 0 end;
  def dur: if . < 60 then "\(.)s" elif . < 3600 then "\(. / 60 | floor)m" else "\(. / 3600 | floor)h" end;
  (.data // []) as $d
  | (["ID", "OWNER", "NAME", "MODEL", "STATE", "WAIT", "IDLE", "COST"] | @tsv),
    ($d | sort_by(if mine then 0 else 1 end, .state) | .[]
      | [ .short_id,
          (if mine then .fleet else "user" end),
          ((if (.name // "") == "" then .slug else .name end) + (if .retire_at then " (done-flag)" else "" end)),
          ((.model_id // "-") + (if .effort then "/" + .effort else "" end)),
          .state,
          ((.wait_reason // "-") + (if .waiting_on then "+" + .waiting_on else "" end)),
          (idle | dur),
          (if .cost_usd then "$" + (.cost_usd * 100 | round / 100 | tostring) else "-" end)
        ] | @tsv)
' | column -t -s "$(printf '\t')"

printf '%s\n' "$json" | jq -r --arg cap "${cap:-?}" '
  (.data // []) as $d
  | "\nslots: \($d | length)/\($cap) used, mine: \([$d[] | select((.fleet // "") | startswith("mgr-"))] | length), needs_input: \([$d[] | select(.state == "needs_input")] | length), done-flagged (still counted): \([$d[] | select(.retire_at)] | length)"'
