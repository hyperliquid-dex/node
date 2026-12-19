#!/bin/bash
set -euo pipefail

cd "$(dirname "$0")/.."

bash -n entrypoint.sh scripts/healthcheck.sh pruner/scripts/prune.sh pruner/scripts/start.sh
git diff --check

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
mkdir -p "$tmp/visor_child_stderr" "$tmp/normal"
touch -d '72 hours ago' "$tmp/normal/old"
touch "$tmp/normal/new"

DATA_PATH="$tmp" \
PRUNE_RETENTION_HOURS=48 \
PRUNE_EXCLUDES=visor_child_stderr \
PRUNE_DRY_RUN=true \
bash pruner/scripts/prune.sh >/dev/null

test -f "$tmp/normal/old"
test -f "$tmp/normal/new"

if HL_HOME="$tmp" CHAIN=Invalid bash entrypoint.sh >/dev/null 2>&1; then
  echo "Invalid CHAIN was accepted" >&2
  exit 1
fi

if HL_HOME="$tmp" CHAIN=Testnet NODE_ROLE=Invalid bash entrypoint.sh >/dev/null 2>&1; then
  echo "Invalid NODE_ROLE was accepted" >&2
  exit 1
fi

set +e
DATA_PATH="$tmp" \
PRUNE_RETENTION_HOURS=0 \
bash pruner/scripts/prune.sh >/dev/null 2>&1
prune_status=$?
set -e
if [[ "$prune_status" -ne 2 ]]; then
  echo "Invalid PRUNE_RETENTION_HOURS was accepted" >&2
  exit 1
fi

echo "Local validation passed"
