#!/bin/bash
# Start the LearningHub stack, or a single service, without building. Anything already running in
# the target scope is stopped and removed first, so every run starts clean. Verbose compose/podman
# output goes to start.log in this directory; the screen only shows a clean summary.
#
#   ./start.sh                    start everything
#   ./start.sh schedule-service   start (or cleanly restart) just that one service
#   ./start.sh -h|--help          show this help
set -euo pipefail
cd "$(dirname "$0")"

LOG="start.log"
: > "$LOG"

TARGET="${1:-}"
case "$TARGET" in
  -h|--help) sed -n '2,9p' "$0"; exit 0 ;;
esac

PROJECT="$(awk '/^name:/{print $2; exit}' docker-compose.yml)"
ALL_SERVICES=($(docker compose config --services))

if [ -n "$TARGET" ] && ! printf '%s\n' "${ALL_SERVICES[@]}" | grep -qx "$TARGET"; then
  echo "No such service: $TARGET" >&2
  echo "Known services: ${ALL_SERVICES[*]}" >&2
  exit 1
fi
TARGETS=(); if [ -n "$TARGET" ]; then TARGETS=("$TARGET"); else TARGETS=("${ALL_SERVICES[@]}"); fi

running() {
  [ -n "$(podman ps --filter "label=io.podman.compose.project=$PROJECT" \
                     --filter "label=com.docker.compose.service=$1" \
                     --format '{{.Names}}' 2>/dev/null)" ]
}
status_of() {
  podman ps -a --filter "label=io.podman.compose.project=$PROJECT" \
              --filter "label=com.docker.compose.service=$1" \
              --format '{{.Status}}' 2>/dev/null | head -1
}

echo "LearningHub — start${TARGET:+ $TARGET}"
echo "Log: $(pwd)/$LOG"
echo

ALREADY_RUNNING=()
for t in "${TARGETS[@]}"; do running "$t" && ALREADY_RUNNING+=("$t"); done

if [ ${#ALREADY_RUNNING[@]} -gt 0 ]; then
  echo "Already running, stopping first: ${ALREADY_RUNNING[*]}"
  docker compose stop "${ALREADY_RUNNING[@]}" >>"$LOG" 2>&1
  # podman-compose has no `rm` subcommand; remove the stopped containers directly by name instead,
  # in dependency order (dependents before what they depend on) — podman refuses to force-remove a
  # container while any dependent container object still exists, even stopped ones. This is the
  # reverse of a valid start order for docker-compose.yml's depends_on graph; keep in sync with it.
  TEARDOWN_ORDER=(gateway-service frontend payment-service dashboard-service assessment-service \
                  learning-service enrollment-service schedule-service user-service keycloak \
                  discovery-service postgres mailpit artemis zipkin)
  for svc in "${TEARDOWN_ORDER[@]}"; do
    for t in "${ALREADY_RUNNING[@]}"; do
      [ "$t" = "$svc" ] && { podman rm -f "${PROJECT}_${svc}_1" >>"$LOG" 2>&1 || true; }
    done
  done
fi

# postgres' databases only need bootstrapping on a fresh/older volume, and only matter for whatever
# is about to start — do it before the main `up` so dependents never race an empty database.
need_db_bootstrap=false
for t in "${TARGETS[@]}"; do [ "$t" = postgres ] && need_db_bootstrap=true; done
if $need_db_bootstrap; then
  echo "Starting postgres first and ensuring its databases exist..."
  docker compose up --no-build --detach postgres >>"$LOG" 2>&1
  for i in $(seq 1 30); do
    docker compose exec -T postgres pg_isready -U pguser >>"$LOG" 2>&1 && break
    sleep 2
  done
  for db in keycloak userdb scheduledb enrollmentdb learningdb assessmentdb paymentdb; do
    exists=$(docker compose exec -T postgres psql -U pguser -d postgres -tAc \
              "select 1 from pg_database where datname='$db'" 2>>"$LOG")
    if [ "$exists" != "1" ]; then
      docker compose exec -T postgres psql -U pguser -d postgres -v ON_ERROR_STOP=1 \
        -c "CREATE DATABASE $db" -c "GRANT ALL PRIVILEGES ON DATABASE $db TO pguser" >>"$LOG" 2>&1
      echo "  created database: $db"
    fi
  done
fi

echo "Starting: ${TARGETS[*]}"
docker compose up --no-build --detach "${TARGETS[@]}" >>"$LOG" 2>&1

sleep 2
echo
printf '%-22s %s\n' "SERVICE" "STATUS"
UP=0
for s in "${ALL_SERVICES[@]}"; do
  st="$(status_of "$s")"
  [ -z "$st" ] && st="not running"
  printf '%-22s %s\n' "$s" "$st"
  [[ "$st" == Up* ]] && UP=$((UP+1))
done

APP_PORT=$(awk '/^  gateway-service:/{f=1} f && /- "[0-9]+:[0-9]+"/{gsub(/[" -]/,""); split($0,p,":"); print p[1]; exit}' docker-compose.yml)
echo
echo "$UP/${#ALL_SERVICES[@]} containers up."
echo "App: http://localhost:${APP_PORT:-8080}  (services take a minute to register with Eureka)"
echo "Full log: $(pwd)/$LOG"
