#!/bin/bash
# Zip the source tree for pushing to a remote box (e.g. EC2). Includes every git-tracked file plus
# any new files not yet committed, and excludes everything .gitignore excludes (target/*.class,
# node_modules, dist, logs, .env, IDE junk, ...) and the .git directory itself — never archives
# ignored or uncommitted-build output, so the zip is pure source, ready to build fresh over there.
#
#   ./zip.sh              write ../learninghub-src-<timestamp>.zip
#   ./zip.sh out.zip       write to a specific path instead
set -euo pipefail
cd "$(dirname "$0")"

case "${1:-}" in
  -h|--help) sed -n '2,9p' "$0"; exit 0 ;;
esac

OUT="${1:-../learninghub-src-$(date +%Y%m%d-%H%M%S).zip}"
rm -f "$OUT"

echo "Packaging source (git-tracked + untracked, minus everything .gitignore excludes)..."
git ls-files --cached --others --exclude-standard -z | xargs -0 zip -q "$OUT"

BASENAME="$(basename "$OUT" .zip)"
echo "Done: $(cd "$(dirname "$OUT")" && pwd)/$(basename "$OUT") ($(du -h "$OUT" | cut -f1))"
echo "On the remote box: mkdir $BASENAME && unzip $(basename "$OUT") -d $BASENAME && cd $BASENAME && ./build.sh && ./start.sh"
