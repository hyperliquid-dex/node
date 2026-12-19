#!/bin/bash
set -euo pipefail

DATA_PATH="${DATA_PATH:-/home/hluser/hl/data}"
RETENTION_HOURS="${PRUNE_RETENTION_HOURS:-48}"
PRUNE_EXCLUDES="${PRUNE_EXCLUDES:-visor_child_stderr}"
DRY_RUN="${PRUNE_DRY_RUN:-false}"

if ! [[ "$RETENTION_HOURS" =~ ^[1-9][0-9]*$ ]]; then
  echo "$(date): Error: PRUNE_RETENTION_HOURS must be a positive integer." >&2
  exit 2
fi

case "$DRY_RUN" in
  true|false) ;;
  *)
    echo "$(date): Error: PRUNE_DRY_RUN must be true or false." >&2
    exit 2
    ;;
esac

IFS=',' read -r -a EXCLUDES <<< "$PRUNE_EXCLUDES"

# Log startup for debugging
echo "$(date): Prune script started"

# Check if data directory exists
if [ ! -d "$DATA_PATH" ]; then
    echo "$(date): Error: Data directory $DATA_PATH does not exist." >&2
    exit 1
fi

echo "$(date): Starting pruning process at $(date)"

# Get directory size before pruning
size_before=$(du -sh "$DATA_PATH" | cut -f1)
files_before=$(find "$DATA_PATH" -type f | wc -l)
echo "$(date): Size before pruning: $size_before with $files_before files"

# Build the -prune arguments for excluding directories
PRUNE_ARGS=()
for dir in "${EXCLUDES[@]}"; do
    PRUNE_ARGS+=(-path "*/$dir" -prune -o)
done

# Delete data older than the configured retention period.
MINUTES=$((60 * RETENTION_HOURS))
if [[ "$DRY_RUN" == "true" ]]; then
  echo "$(date): Dry run enabled; no files will be removed."
  files_pending=$(find "$DATA_PATH" -mindepth 1 "${PRUNE_ARGS[@]}" -type f -mmin +"$MINUTES" -print | wc -l)
  echo "$(date): $files_pending files are older than $RETENTION_HOURS hours."
else
  find "$DATA_PATH" -mindepth 1 "${PRUNE_ARGS[@]}" -type f -mmin +"$MINUTES" -exec rm {} +
fi

# Get directory size after pruning
size_after=$(du -sh "$DATA_PATH" | cut -f1)
files_after=$(find "$DATA_PATH" -type f | wc -l)
echo "$(date): Size after pruning: $size_after with $files_after files"
echo "$(date): Pruning completed. Reduced from $size_before to $size_after ($(($files_before - $files_after)) files removed)."
