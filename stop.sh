#!/bin/bash
# Stop and remove all LearningHub containers (the postgres volume/data is kept).
# Full reset: ./stop.sh && docker volume rm learninghub-stub_postgres_data && ./start.sh
set -euo pipefail
cd "$(dirname "$0")"

LOG="stop.log"
: > "$LOG"

PROJECT="$(awk '/^name:/{print $2; exit}' docker-compose.yml)"
RUNNING=$(podman ps --filter "label=io.podman.compose.project=$PROJECT" --format '{{.Names}}' 2>/dev/null | wc -l | tr -d ' ')

echo "LearningHub — stop"
echo "Stopping and removing $RUNNING running container(s)..."
docker compose down >>"$LOG" 2>&1
echo "Done. (data volume kept; log: $(pwd)/$LOG)"
