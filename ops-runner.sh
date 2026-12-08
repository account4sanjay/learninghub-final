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
PORT="${OPS_RUNNER_PORT:-7070}"

is_running() { [ -f "$PIDFILE" ] && kill -0 "$(cat "$PIDFILE")" 2>/dev/null; }

# Each deploy extracts to a new, separately-timestamped directory (zip.sh), each with its own copy
# of this script and its own pidfile — but ops-runner.py is a host process, tied to neither this
# directory nor docker-compose's lifecycle, and the port it binds is a single machine-wide resource.
# If an older deploy's ops-runner.py is still running (its directory possibly since deleted), this
# directory's own pidfile has no idea it exists, yet it's still holding the port — so the "new"
# ops-runner.py here fails to bind, and the old, orphaned one keeps answering every request with a
# cwd that may no longer exist (surfaces as "No such file or directory" on ops-runner-last.log when
# the stress test runs). Clear whatever's actually on the port, not just our own pidfile.
kill_port_occupant() {
  command -v lsof >/dev/null 2>&1 || return 0
  local pids
  pids="$(lsof -ti tcp:"$PORT" 2>/dev/null)"
  [ -z "$pids" ] && return 0
  echo "Stopping stale ops-runner (pid(s) $pids) left over from a previous deploy, holding port $PORT"
  kill $pids 2>/dev/null
  sleep 0.3
  kill -9 $pids 2>/dev/null || true
}

case "${1:-}" in
  start)
    if is_running; then
      echo "ops-runner already running (pid $(cat "$PIDFILE"))"
      exit 0
    fi
    kill_port_occupant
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
    kill_port_occupant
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
