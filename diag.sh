#!/bin/bash
# Diagnose a slow cold start — AWS returns 502 first (nothing listening on gateway's host port yet),
# then the frontend shows "Server starting" (gateway is up but a backend isn't registered with Eureka
# yet, or is still crash-looping/OOM'd). One snapshot shows memory/swap pressure, every container's
# status, whether the gateway answers at all, and which services Eureka has actually marked UP —
# --watch polls until the whole stack is genuinely ready, so you can see exactly what was still busy
# and for how long.
#
#   ./diag.sh            one snapshot
#   ./diag.sh --watch    poll every 5s until gateway answers and every service is Eureka-UP
#   ./diag.sh --watch 10 same, every 10s
set -uo pipefail   # no -e: these are diagnostic probes, expected to fail mid-startup
cd "$(dirname "$0")"
source ./env.sh

case "${1:-}" in
  -h|--help) sed -n '2,11p' "$0"; exit 0 ;;
esac

WATCH=false
INTERVAL=5
if [ "${1:-}" = "--watch" ]; then WATCH=true; INTERVAL="${2:-5}"; fi

GATEWAY_PORT="$(host_port gateway-service)"; GATEWAY_PORT="${GATEWAY_PORT:-8080}"
EUREKA_PORT="$(host_port discovery-service)"; EUREKA_PORT="${EUREKA_PORT:-9761}"

ALL_SERVICES=($($COMPOSE config --services))
# everything except infra and discovery-service itself is expected to self-register with Eureka
INFRA=(zipkin artemis mailpit postgres keycloak discovery-service frontend)
EUREKA_CLIENTS=()
for s in "${ALL_SERVICES[@]}"; do
  is_infra=false
  for i in "${INFRA[@]}"; do [ "$s" = "$i" ] && is_infra=true; done
  $is_infra || EUREKA_CLIENTS+=("$s")
done

eureka_registry() { curl -s --max-time 3 "http://localhost:$EUREKA_PORT/eureka/apps" 2>/dev/null; }
gateway_code() { curl -s -o /dev/null -w '%{http_code}' --max-time 3 "http://localhost:$GATEWAY_PORT/" 2>/dev/null; }
is_registered() { echo "$1" | grep -q "<name>$(echo "$2" | tr '[:lower:]' '[:upper:]')</name>"; }

snapshot() {
  echo "=== $(date '+%Y-%m-%d %H:%M:%S') ==="

  echo "-- cpu --"
  uptime
  # on a burstable instance (e.g. t4g.small) all containers booting at once can exhaust CPU credits
  # and get throttled to baseline — that looks exactly like "everything is just slow", not a crash.
  $ENGINE stats --no-stream --format '{{.Name}} {{.CPUPerc}} {{.MemPerc}}' 2>/dev/null | \
    sed "s/${PROJECT}_//;s/_1 / /" | sort -k2 -rn | head -6 | \
    awk 'BEGIN{printf "  %-22s %8s %8s\n","SERVICE","CPU%","MEM%"} {printf "  %-22s %8s %8s\n",$1,$2,$3}'

  echo
  echo "-- memory --"
  if command -v free >/dev/null 2>&1; then
    free -h | head -3
  else
    vm_stat | head -6
  fi
  if command -v dmesg >/dev/null 2>&1; then
    oom="$(dmesg 2>/dev/null | grep -i 'killed process\|out of memory' | tail -3)"
    [ -n "$oom" ] && { echo "!! recent OOM kills:"; echo "$oom"; }
  fi

  echo
  echo "-- containers --"
  printf '%-22s %s\n' "SERVICE" "STATUS"
  not_up=()
  for s in "${ALL_SERVICES[@]}"; do
    st="$($ENGINE ps -a --filter "label=com.docker.compose.project=$PROJECT" \
                       --filter "label=com.docker.compose.service=$s" \
                       --format '{{.Status}}' 2>/dev/null | head -1)"
    [ -z "$st" ] && st="not running"
    printf '%-22s %s\n' "$s" "$st"
    [[ "$st" == Up* ]] || not_up+=("$s")
  done

  echo
  echo "-- gateway (host port $GATEWAY_PORT) --"
  code="$(gateway_code)"
  if [ "$code" = "000" ]; then
    echo "no response — nothing listening yet (this is the window AWS sees as a 502)"
  else
    echo "answering: HTTP $code"
  fi

  echo
  echo "-- eureka registrations (host port $EUREKA_PORT) --"
  reg="$(eureka_registry)"
  if [ -z "$reg" ]; then
    echo "discovery-service/eureka not reachable yet"
  else
    echo "$reg" | grep -oE '<name>[^<]+</name>|<status>[^<]+</status>' | grep -v '<name>MyOwn</name>' | \
      paste - - | sed -E 's#<name>([^<]+)</name>\t<status>([^<]+)</status>#\1 \2#' | \
      awk '{printf "  %-20s %s\n", $1, $2}'
  fi
  missing=()
  for s in "${EUREKA_CLIENTS[@]}"; do is_registered "$reg" "$s" || missing+=("$s"); done
  [ ${#missing[@]} -gt 0 ] && echo "  not yet registered: ${missing[*]}"

  if [ ${#not_up[@]} -gt 0 ]; then
    echo
    echo "-- recent logs for not-yet-up containers --"
    for s in "${not_up[@]}"; do
      echo "  [$s]"
      $ENGINE logs --tail 8 "${PROJECT}_${s}_1" 2>&1 | sed 's/^/    /'
    done
  fi
}

if $WATCH; then
  while true; do
    clear
    snapshot
    gw_code="$(gateway_code)"
    reg="$(eureka_registry)"
    all_ready=true
    for s in "${EUREKA_CLIENTS[@]}"; do is_registered "$reg" "$s" || all_ready=false; done
    if [ "$gw_code" != "000" ] && $all_ready; then
      echo
      echo "All up — gateway answering (HTTP $gw_code) and every service Eureka-UP."
      break
    fi
    sleep "$INTERVAL"
  done
else
  snapshot
fi
