#!/bin/bash
# Start/stop the host-level ops-runner.py (see that file for what it's for and why it has to run
# on the host rather than in a container). Called by start.sh/stop.sh; not normally run by hand.
#
#   ./ops-runner.sh start
#   ./ops-runner.sh stop
#   ./ops-runner.sh status
set -uo pipefail
cd "$(dirname "$0")"

PIDFILE="ops-runner.pid"
LOG="ops-runner.log"

is_running() { [ -f "$PIDFILE" ] && kill -0 "$(cat "$PIDFILE")" 2>/dev/null; }

case "${1:-}" in
  start)
    if is_running; then
      echo "ops-runner already running (pid $(cat "$PIDFILE"))"
      exit 0
    fi
    if ! command -v python3 >/dev/null 2>&1; then
      echo "python3 not found — the stress-test admin page needs it on this host" >&2
      exit 1
    fi
    nohup python3 ops-runner.py >>"$LOG" 2>&1 &
    echo $! > "$PIDFILE"
    sleep 0.3
    if is_running; then
      echo "ops-runner started (pid $(cat "$PIDFILE")), log: $(pwd)/$LOG"
    else
      echo "ops-runner failed to start — see $(pwd)/$LOG" >&2
      rm -f "$PIDFILE"
      exit 1
    fi
    ;;
  stop)
    if is_running; then
      kill "$(cat "$PIDFILE")" 2>/dev/null
      rm -f "$PIDFILE"
      echo "ops-runner stopped"
    else
      echo "ops-runner not running"
      rm -f "$PIDFILE"
    fi
    ;;
  status)
    if is_running; then
      echo "ops-runner running (pid $(cat "$PIDFILE"))"
    else
      echo "ops-runner not running"
    fi
    ;;
  *)
    echo "Usage: $0 {start|stop|status}" >&2
    exit 1
    ;;
esac
