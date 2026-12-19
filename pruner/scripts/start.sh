#!/bin/bash
set -euo pipefail

umask 077
{
  printf 'export PRUNE_RETENTION_HOURS=%q\n' "${PRUNE_RETENTION_HOURS:-48}"
  printf 'export PRUNE_EXCLUDES=%q\n' "${PRUNE_EXCLUDES:-visor_child_stderr}"
  printf 'export PRUNE_DRY_RUN=%q\n' "${PRUNE_DRY_RUN:-false}"
} > /etc/default/hl-pruner

crontab /etc/cron.d/prune
exec /usr/sbin/cron -f -L 15
