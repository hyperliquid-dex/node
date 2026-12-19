#!/bin/bash
set -euo pipefail

cd "$(dirname "$0")/.."
image=$(docker build -q ./pruner)
containers=()
cleanup() {
  if ((${#containers[@]})); then
    docker rm -f "${containers[@]}" >/dev/null 2>&1 || true
  fi
}
trap cleanup EXIT

for dry_run in true false; do
  container=$(docker run -d --rm --init \
    -e PRUNE_RETENTION_HOURS=1 \
    -e PRUNE_EXCLUDES=keep,visor_child_stderr \
    -e PRUNE_DRY_RUN="$dry_run" "$image")
  containers+=("$container")
  docker exec "$container" bash -c '
    set -e
    mkdir -p /home/hluser/hl/data/keep /home/hluser/hl/data/normal
    touch -d "3 hours ago" /home/hluser/hl/data/keep/old /home/hluser/hl/data/normal/old
    touch /home/hluser/hl/data/normal/new
    for i in {1..50}; do
      crontab -l >/dev/null 2>&1 && break
      sleep 0.1
    done
    sleep 2
    crontab -l | sed "s/^0 3 /\\* \\* /" | crontab -
  '
done

deadline=$((SECONDS + 80))
for container in "${containers[@]}"; do
  until docker logs "$container" 2>&1 | grep -q 'Pruning completed'; do
    if ((SECONDS >= deadline)); then
      echo "Timed out waiting for scheduled pruning" >&2
      docker logs "$container" >&2
      exit 1
    fi
    sleep 2
  done
done

docker logs "${containers[0]}" 2>&1 | grep -q '1 files are older than 1 hours'
docker exec "${containers[0]}" test -f /home/hluser/hl/data/normal/old
docker exec "${containers[1]}" test ! -f /home/hluser/hl/data/normal/old
for container in "${containers[@]}"; do
  docker exec "$container" test -f /home/hluser/hl/data/keep/old
  docker exec "$container" test -f /home/hluser/hl/data/normal/new
done

echo "Scheduled pruner settings verified"
