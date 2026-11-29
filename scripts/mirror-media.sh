#!/usr/bin/env bash
# Mirrors the images of all active (non-deleted) monument media from the live
# media server into src/htdocs/app/media. Files that already exist are skipped,
# so the script is resumable and can be re-run after importing a new dump.
#
# Usage:  ./scripts/mirror-media.sh            (all variants incl. originals)
#         NO_ORIGINALS=1 ./scripts/mirror-media.sh   (only _xs/_sm/_md/_lg)
#         PARALLEL=8 ./scripts/mirror-media.sh
set -euo pipefail

cd "$(dirname "$0")/.."
SOURCE="${SOURCE:-https://media.kulturerbenetz.berlin}"
TARGET="src/htdocs/app/media"
PARALLEL="${PARALLEL:-6}"
DB_CONTAINER="${DB_CONTAINER:-kenbrl-mariadb}"
SUFFIXES=(_xs _sm _md _lg)
[ -z "${NO_ORIGINALS:-}" ] && SUFFIXES=("" "${SUFFIXES[@]}")

mkdir -p "$TARGET"
LIST="$(mktemp)"; FAILED="$TARGET/.mirror-failed.txt"
trap 'rm -f "$LIST"' EXIT
: > "$FAILED"

# path (e.g. /monument/10/files/), id, filename (hash.ext)
docker exec "$DB_CONTAINER" sh -c 'mariadb -N -B -uroot -p"$MYSQL_ROOT_PASSWORD" "$MYSQL_DATABASE" -e "
  SELECT path, id, filename FROM kenbrl_monument_media
  WHERE deleted_at IS NULL AND filename <> \"\""' |
while IFS=$'\t' read -r path id filename; do
  base="${filename%.*}"; ext="${filename##*.}"
  for s in "${SUFFIXES[@]}"; do
    rel="${path#/}${id}/${base}${s}.${ext}"
    rel="${rel//\/\//\/}"
    [ -s "$TARGET/$rel" ] || echo "$rel"
  done
done > "$LIST"

TOTAL=$(wc -l < "$LIST" | tr -d ' ')
echo "Missing files to fetch: $TOTAL (parallel: $PARALLEL)"
[ "$TOTAL" -eq 0 ] && exit 0

export SOURCE TARGET FAILED
xargs -P "$PARALLEL" -I{} sh -c '
  rel="$1"; dest="$TARGET/$rel"
  mkdir -p "$(dirname "$dest")"
  if curl -sfL --retry 2 --max-time 120 -o "$dest.part" "$SOURCE/$rel"; then
    mv "$dest.part" "$dest"
  else
    rm -f "$dest.part"; echo "$rel" >> "$FAILED"
  fi
' _ {} < "$LIST"

FAILS=$(wc -l < "$FAILED" | tr -d ' ')
echo "Done. Fetched: $((TOTAL - FAILS)), failed: $FAILS (see $FAILED)"
du -sh "$TARGET"
