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
source ./env.sh

LOG="start.log"
: > "$LOG"

TARGET="${1:-}"
case "$TARGET" in
  -h|--help) sed -n '2,9p' "$0"; exit 0 ;;
esac

ALL_SERVICES=($(compose_services))

if [ -n "$TARGET" ] && ! printf '%s\n' "${ALL_SERVICES[@]}" | grep -qx "$TARGET"; then
  echo "No such service: $TARGET" >&2
  echo "Known services: ${ALL_SERVICES[*]}" >&2
  exit 1
fi
TARGETS=(); if [ -n "$TARGET" ]; then TARGETS=("$TARGET"); else TARGETS=("${ALL_SERVICES[@]}"); fi

running() {
  [ -n "$($ENGINE ps --filter "label=com.docker.compose.project=$PROJECT" \
                     --filter "label=com.docker.compose.service=$1" \
                     --format '{{.Names}}' 2>/dev/null)" ]
}
status_of() {
  $ENGINE ps -a --filter "label=com.docker.compose.project=$PROJECT" \
              --filter "label=com.docker.compose.service=$1" \
              --format '{{.Status}}' 2>/dev/null | head -1
}

echo "LearningHub — start${TARGET:+ $TARGET} (using $ENGINE)"
echo "Log: $(pwd)/$LOG"
echo

ALREADY_RUNNING=()
for t in "${TARGETS[@]}"; do running "$t" && ALREADY_RUNNING+=("$t"); done

if [ ${#ALREADY_RUNNING[@]} -gt 0 ]; then
  echo "Already running, stopping first: ${ALREADY_RUNNING[*]}"
  $COMPOSE stop "${ALREADY_RUNNING[@]}" >>"$LOG" 2>&1
  # compose's `rm` isn't available everywhere (podman-compose has no such subcommand), so remove
  # the stopped containers directly, in dependency order (dependents before what they depend on) —
  # the engine refuses to force-remove a container while any dependent container object still
  # exists, even stopped ones. This order is the reverse of a valid start order for
  # docker-compose.yml's depends_on graph; keep it in sync if that graph changes.
  TEARDOWN_ORDER=(gateway-service frontend payment-service dashboard-service assessment-service \
                  learning-service enrollment-service schedule-service user-service keycloak \
                  discovery-service postgres mailpit artemis zipkin)
  for svc in "${TEARDOWN_ORDER[@]}"; do
    for t in "${ALREADY_RUNNING[@]}"; do
      [ "$t" = "$svc" ] && { $ENGINE rm -f "${PROJECT}_${svc}_1" >>"$LOG" 2>&1 || true; }
    done
  done
fi

# postgres' databases only need bootstrapping on a fresh/older volume, and only matter for whatever
# is about to start — do it before the main `up` so dependents never race an empty database.
need_db_bootstrap=false
for t in "${TARGETS[@]}"; do [ "$t" = postgres ] && need_db_bootstrap=true; done
if $need_db_bootstrap; then
  echo "Starting postgres first and ensuring its databases exist..."
  $COMPOSE up --no-build --detach postgres >>"$LOG" 2>&1
  for i in $(seq 1 30); do
    $COMPOSE exec -T postgres pg_isready -U pguser >>"$LOG" 2>&1 && break
    sleep 2
  done
  for db in keycloak userdb scheduledb enrollmentdb learningdb assessmentdb paymentdb; do
    exists=$($COMPOSE exec -T postgres psql -U pguser -d postgres -tAc \
              "select 1 from pg_database where datname='$db'" 2>>"$LOG")
    if [ "$exists" != "1" ]; then
      $COMPOSE exec -T postgres psql -U pguser -d postgres -v ON_ERROR_STOP=1 \
        -c "CREATE DATABASE $db" -c "GRANT ALL PRIVILEGES ON DATABASE $db TO pguser" >>"$LOG" 2>&1
      echo "  created database: $db"
    fi
  done
fi

echo "Starting: ${TARGETS[*]}"
$COMPOSE up --no-build --detach "${TARGETS[@]}" >>"$LOG" 2>&1
sleep 1

# Self-heal: compose occasionally binds a recreated container to a stale image digest instead of
# whatever is currently tagged :latest (seen intermittently, root cause unconfirmed) — verify each
# locally-built target actually got the current image, and force a clean redo (it + anything in
# front of it in the dependency order that's in the way) if not. Externally-pulled images
# (zipkin/artemis/mailpit) have no local :latest build to compare against, so skip those.
TEARDOWN_ORDER=(gateway-service frontend payment-service dashboard-service assessment-service \
                learning-service enrollment-service schedule-service user-service keycloak \
                discovery-service postgres mailpit artemis zipkin)
for t in "${TARGETS[@]}"; do
  case "$t" in zipkin|artemis|mailpit) continue ;; esac
  latest_id="$($ENGINE images "localhost/learninghub-stub/$t:latest" --format '{{.ID}}' 2>/dev/null)"
  [ -z "$latest_id" ] && continue
  running_id="$($ENGINE inspect "${PROJECT}_${t}_1" --format '{{.Image}}' 2>/dev/null | cut -c1-12)"
  if [ -n "$running_id" ] && [ "$running_id" != "$latest_id" ]; then
    echo "  $t came up on a stale image — forcing a clean redo..."
    STALE_SET=("$t")
    for svc in "${TEARDOWN_ORDER[@]}"; do
      [ "$svc" = "$t" ] && break
      $ENGINE container exists "${PROJECT}_${svc}_1" 2>/dev/null && STALE_SET=("$svc" "${STALE_SET[@]}")
    done
    for svc in "${STALE_SET[@]}"; do $ENGINE rm -f "${PROJECT}_${svc}_1" >>"$LOG" 2>&1 || true; done
    sleep 1
    $COMPOSE up --no-build --detach "${STALE_SET[@]}" >>"$LOG" 2>&1
    sleep 1
  fi
done

# gateway-service proxies /api/ops/** to it (admin-only "Gatling - Stress Test" page) — keep it
# running whenever gateway-service is part of this start.
for t in "${TARGETS[@]}"; do
  if [ "$t" = gateway-service ]; then ./ops-runner.sh start; break; fi
done

echo
printf '%-22s %s\n' "SERVICE" "STATUS"
UP=0
for s in "${ALL_SERVICES[@]}"; do
  st="$(status_of "$s")"
  [ -z "$st" ] && st="not running"
  printf '%-22s %s\n' "$s" "$st"
  [[ "$st" == Up* ]] && UP=$((UP+1))
done

APP_PORT="$(host_port gateway-service)"
echo
echo "$UP/${#ALL_SERVICES[@]} containers up."
echo "App: http://localhost:${APP_PORT:-8080}  (services take a minute to register with Eureka)"
echo "Full log: $(pwd)/$LOG"
