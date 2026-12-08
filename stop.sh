#!/bin/bash
# Stop and remove all LearningHub containers (the postgres volume/data is kept).
# Full reset: ./stop.sh && docker volume rm learninghub-stub_postgres_data && ./start.sh
set -euo pipefail
cd "$(dirname "$0")"
source ./env.sh

LOG="stop.log"
: > "$LOG"

RUNNING=$($ENGINE ps --filter "label=com.docker.compose.project=$PROJECT" --format '{{.Names}}' 2>/dev/null | wc -l | tr -d ' ')

echo "LearningHub — stop (using $ENGINE)"
echo "Stopping and removing $RUNNING running container(s)..."
$COMPOSE down >>"$LOG" 2>&1
./ops-runner.sh stop >>"$LOG" 2>&1 || true
echo "Done. (data volume kept; log: $(pwd)/$LOG)"
