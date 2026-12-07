#!/bin/bash
# Build the backend jars (requires Java 21 + Maven) and the container images. Does not start
# anything — run ./start.sh afterward, or ./redeploy.sh to stop+build+start in one step.
#
#   ./build.sh                   build every service + image
#   ./build.sh schedule-service  build just that one service's jar + image
set -euo pipefail
cd "$(dirname "$0")"
source ./env.sh

LOG="build.log"
: > "$LOG"

TARGET="${1:-}"
case "$TARGET" in
  -h|--help) sed -n '2,8p' "$0"; exit 0 ;;
esac

ALL_SERVICES=($($COMPOSE config --services))
if [ -n "$TARGET" ] && ! printf '%s\n' "${ALL_SERVICES[@]}" | grep -qx "$TARGET"; then
  echo "No such service: $TARGET" >&2
  echo "Known services: ${ALL_SERVICES[*]}" >&2
  exit 1
fi

if [ -n "$TARGET" ]; then
  [ -d "services/$TARGET" ] && JAVA_DIRS=("services/$TARGET") || JAVA_DIRS=()
  IMAGE_TARGETS=("$TARGET")
else
  JAVA_DIRS=(services/*/)
  IMAGE_TARGETS=()   # empty = build every image
fi

echo "LearningHub — build${TARGET:+ $TARGET} (using $ENGINE)"
echo "Log: $(pwd)/$LOG"
echo

for dir in "${JAVA_DIRS[@]+"${JAVA_DIRS[@]}"}"; do
  name="$(basename "$dir")"
  printf '  compiling %-28s' "$name"
  if (cd "$dir" && mvn -q clean package -DskipTests) >>"$LOG" 2>&1; then
    echo "done"
  else
    echo "FAILED — see $LOG"
    exit 1
  fi
done

echo
echo "Building image(s)..."
if $COMPOSE build "${IMAGE_TARGETS[@]+"${IMAGE_TARGETS[@]}"}" >>"$LOG" 2>&1; then
  echo "Done. ${TARGET:-all} image(s) built."
else
  echo "Image build FAILED — see $LOG" >&2
  exit 1
fi
echo "Run ./start.sh${TARGET:+ $TARGET} to start, or ./redeploy.sh${TARGET:+ $TARGET} to stop+build+start in one step."
