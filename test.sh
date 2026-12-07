#!/bin/bash
# Smoke-test a running LearningHub stack: every container's status, the gateway's reachability,
# and that every backend service has actually registered itself with Eureka (not just started).
# Exit code is 0 only if every check passes — handy for CI or a post-deploy sanity check.
set -uo pipefail   # no -e: run every check and report all failures, don't stop at the first
cd "$(dirname "$0")"
source ./env.sh

LOG="test.log"
: > "$LOG"

ALL_SERVICES=($($COMPOSE config --services))
# The subset of services that are actual Eureka clients (register themselves with discovery-service);
# everything else (infra containers, discovery-service itself, frontend) never appears in the registry.
EUREKA_SERVICES=(user-service schedule-service enrollment-service learning-service \
                 assessment-service payment-service dashboard-service gateway-service)

FAIL=0
echo "LearningHub — test (using $ENGINE)"
echo "Log: $(pwd)/$LOG"
echo

echo "Containers:"
UP=0
for s in "${ALL_SERVICES[@]}"; do
  st=$($ENGINE ps -a --filter "label=com.docker.compose.project=$PROJECT" \
                     --filter "label=com.docker.compose.service=$s" \
                     --format '{{.Status}}' 2>>"$LOG" | head -1)
  if [[ "$st" == Up* ]]; then
    printf '  OK    %-22s %s\n' "$s" "$st"
    UP=$((UP+1))
  else
    printf '  FAIL  %-22s %s\n' "$s" "${st:-not running}"
    FAIL=1
  fi
done
echo "  $UP/${#ALL_SERVICES[@]} containers up"
echo

APP_PORT="$(host_port gateway-service)"; APP_PORT=${APP_PORT:-8080}
echo "Gateway:"
CODE=$(curl -s -o /dev/null -w "%{http_code}" "http://localhost:${APP_PORT}/" --max-time 10 2>>"$LOG")
if [ "$CODE" = "200" ]; then
  echo "  OK    http://localhost:${APP_PORT}/ -> 200"
else
  echo "  FAIL  http://localhost:${APP_PORT}/ -> ${CODE:-no response}"
  FAIL=1
fi
echo

DISCOVERY_PORT="$(host_port discovery-service)"; DISCOVERY_PORT=${DISCOVERY_PORT:-9761}
echo "Eureka registration:"
REGISTRY=$(curl -s "http://localhost:${DISCOVERY_PORT}/eureka/apps" --max-time 10 2>>"$LOG")
if [ -z "$REGISTRY" ]; then
  echo "  FAIL  could not reach discovery-service on port $DISCOVERY_PORT"
  FAIL=1
else
  for s in "${EUREKA_SERVICES[@]}"; do
    name=$(echo "$s" | tr '[:lower:]' '[:upper:]')
    if echo "$REGISTRY" | grep -qi "<name>$name</name>"; then
      echo "  OK    $name registered"
    else
      echo "  FAIL  $name not found in Eureka registry"
      FAIL=1
    fi
  done
fi
echo

if [ "$FAIL" -eq 0 ]; then
  echo "All checks passed."
else
  echo "Some checks FAILED — see above (details in $(pwd)/$LOG)."
fi
exit $FAIL
