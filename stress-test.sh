#!/bin/bash
# Run the Phase 3 Gatling stress test against the already-running stack. This is deliberately
# separate from build.sh/start.sh/deploy.sh — gatling is a load generator, not a service to boot
# automatically (it's excluded from env.sh's compose_services precisely so it never starts on its
# own); this is the one script that actually runs it, on demand, with the stack already up.
#
#   ./stress-test.sh                                 50 students + 5 admins for 60s
#   USERS=100 DURATION_SECONDS=120 ./stress-test.sh   override the load shape
#
# Env vars (all optional): USERS (default 50), RAMP_SECONDS (default 20), DURATION_SECONDS (default 60)
set -uo pipefail   # no -e: a failed first attempt is handled below, not fatal
cd "$(dirname "$0")"
source ./env.sh

case "${1:-}" in
  -h|--help) sed -n '2,10p' "$0"; exit 0 ;;
esac

APP_HOST="academy.pluggablecloud.com"
ZIPKIN_PORT="$(host_port zipkin)"; ZIPKIN_PORT="${ZIPKIN_PORT:-9411}"

echo "LearningHub — stress test (using $ENGINE)"
echo "USERS=${USERS:-50} RAMP_SECONDS=${RAMP_SECONDS:-20} DURATION_SECONDS=${DURATION_SECONDS:-60}"
echo

LOG="stress-test.log"

# Targeting a profiled service by name needs --profile on some compose versions (real Docker
# Compose v2; newer podman-compose, which otherwise fails with "missing services [gatling]") but
# is flat out unsupported on others (podman-compose 1.0.6, seen on some EC2 boxes, predates
# profile support entirely and rejects the flag with "invalid choice: 'stress'" — argparse treats
# "stress" as an attempted subcommand, not a --profile value). The error text for "doesn't support
# this flag" varies by version and isn't worth pattern-matching: try with --profile, and on any
# failure just retry without it.
run_with_profile_fallback() {
  local log="$1"; shift
  : > "$log"
  if $COMPOSE --profile stress "$@" 2>&1 | tee -a "$log"; then
    return 0
  fi
  echo
  echo "(retrying without --profile)"
  : > "$log"
  $COMPOSE "$@" 2>&1 | tee -a "$log"
}

# Rebuild first, every time: `run --rm` only builds the image when it doesn't exist yet, so without
# this an older gatling image (and an outdated simulation jar) would silently keep getting reused
# after editing LearningHubSimulation.java.
echo "Building gatling..."
if ! run_with_profile_fallback "$LOG" build gatling; then
  echo "gatling build failed — see $(pwd)/$LOG" >&2
  exit 1
fi

if ! run_with_profile_fallback "$LOG" run --rm gatling; then
  echo "Stress test failed — see $(pwd)/$LOG" >&2
  exit 1
fi

REPORT="$(ls -dt gatling/results/*/ 2>/dev/null | head -1)"
echo
echo "Done."
[ -n "$REPORT" ] && echo "Report: $(pwd)/${REPORT}index.html"
echo "Traces (Zipkin): http://$APP_HOST:$ZIPKIN_PORT  — pick a service (e.g. payment-service), then Run Query"
echo "  (if port $ZIPKIN_PORT isn't open through the proxy/security group, tunnel it instead:"
echo "   ssh -L $ZIPKIN_PORT:localhost:$ZIPKIN_PORT <user>@$APP_HOST, then open http://localhost:$ZIPKIN_PORT)"
