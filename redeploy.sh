#!/bin/bash
# Stop, rebuild, and start the LearningHub stack (or a single service) in one step.
#
#   ./redeploy.sh                   stop + rebuild + start everything
#   ./redeploy.sh schedule-service  stop + rebuild + start just that one service
set -euo pipefail
cd "$(dirname "$0")"

TARGET="${1:-}"
case "$TARGET" in
  -h|--help) sed -n '2,6p' "$0"; exit 0 ;;
esac

echo "LearningHub — redeploy${TARGET:+ $TARGET}"
echo

if [ -n "$TARGET" ]; then
  echo "[1/3] stop"
  PROJECT="$(awk '/^name:/{print $2; exit}' docker-compose.yml)"
  docker compose stop "$TARGET" >/dev/null 2>&1 || true
  podman rm -f "${PROJECT}_${TARGET}_1" >/dev/null 2>&1 || true
  echo
  echo "[2/3] build"
  ./build.sh "$TARGET"
  echo
  echo "[3/3] start"
  ./start.sh "$TARGET"
else
  echo "[1/3] stop"
  ./stop.sh
  echo
  echo "[2/3] build"
  ./build.sh
  echo
  echo "[3/3] start"
  ./start.sh
fi
