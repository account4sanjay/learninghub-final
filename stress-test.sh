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
: > "$LOG"

# Rebuild first, every time: `run --rm` only builds the image when it doesn't exist yet, so without
# this an older gatling image (and an outdated simulation jar) would silently keep getting reused
# after editing LearningHubSimulation.java.
#
# Real Docker Compose v2 requires --profile to target a profiled service by name; podman-compose
# ignores `profiles:` entirely for `up`/`config --services` (see env.sh's compose_services) but its
# `build <service>` oddly does NOT recognize a profiled service without --profile either (fails with
# "missing services [gatling]") — same fix as the run step below, and may not even recognize the
# flag, so fall back to a plain command if that's what's rejected.
echo "Building gatling..."
build_ok=false
if $COMPOSE --profile stress build gatling 2>&1 | tee -a "$LOG"; then
  build_ok=true
elif grep -qiE 'unknown (option|flag)|no such option|unrecognized arguments' "$LOG"; then
  echo
  echo "(compose didn't recognize --profile; retrying without it)"
  : > "$LOG"
  $COMPOSE build gatling 2>&1 | tee -a "$LOG" && build_ok=true
fi
if ! $build_ok; then
  echo "gatling build failed — see $(pwd)/$LOG" >&2
  exit 1
fi

ok=false
if $COMPOSE --profile stress run --rm gatling 2>&1 | tee -a "$LOG"; then
  ok=true
elif grep -qiE 'unknown (option|flag)|no such option|unrecognized arguments' "$LOG"; then
  echo
  echo "(compose didn't recognize --profile; retrying without it)"
  : > "$LOG"
  $COMPOSE run --rm gatling 2>&1 | tee -a "$LOG" && ok=true
fi

if ! $ok; then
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
