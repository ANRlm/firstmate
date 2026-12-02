#!/usr/bin/env bash
# Live driver: real agy 1.5.20 (process name `antigravity`) in a private lab tmux
# server, probed by First Mate's HEAD code and by the base commit 865424be.
# Usage: drive-agy-antigravity.sh <lab-home> <head-root> <base-root>
set -u
LAB=$1 HEAD_ROOT=$2 BASE_ROOT=$3
export PATH="$LAB/fakebin:$PATH"
unset NO_MISTAKES_GATE FM_GATE_REFUSE_BYPASS FM_ROOT_OVERRIDE FM_STATE_OVERRIDE FM_DATA_OVERRIDE FM_CONFIG_OVERRIDE FM_PROJECTS_OVERRIDE
unset CLAUDECODE AGENT

echo "== real agy pane (lab:agy) =="
tty=$(tmux display -p -t lab:agy '#{pane_tty}')
AGY_PID=$(ps -t "${tty#/dev/}" -o pid=,comm= | awk '/antigravity/{print $1; exit}')
echo "agy --version: $(agy --version)"
echo "pane_current_command: $(tmux display -p -t lab:agy '#{pane_current_command}')"
echo "pid=$AGY_PID comm=$(ps -p "$AGY_PID" -o comm=)"
echo "args=$(ps -p "$AGY_PID" -o args=)"

state_of() {  # <root> <target>
  ( . "$1/bin/fm-backend.sh" 2>/dev/null; fm_backend_source tmux; fm_backend_tmux_agent_state "$2" )
}

for side in HEAD BASE; do
  root=$HEAD_ROOT; [ "$side" = BASE ] && root=$BASE_ROOT
  echo
  echo "== [$side] tmux liveness (fm_backend_tmux_agent_state) =="
  for w in agy helper pathcomp shell; do
    printf '  lab:%-9s -> %s\n' "$w" "$(state_of "$root" "lab:$w")"
  done
  echo "== [$side] fm-harness.sh ancestry $AGY_PID (real antigravity pid) =="
  out=$("$root/bin/fm-harness.sh" ancestry "$AGY_PID" 2>&1); echo "  -> '${out}'"
  echo "== [$side] session-lock fm_harness_process_matches on real ps comm/args =="
  ( . "$root/bin/fm-session-lock-lib.sh"
    if fm_harness_process_matches "$(ps -p "$AGY_PID" -o comm=)" "$(ps -p "$AGY_PID" -o args=)"; then echo "  -> match"; else echo "  -> no match"; fi )
done
