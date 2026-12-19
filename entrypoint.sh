#!/bin/bash
set -euo pipefail

HL_HOME="${HL_HOME:-/home/hluser}"
CHAIN="${CHAIN:-Testnet}"
NODE_ROLE="${NODE_ROLE:-non-validator}"
REPLICA_CMDS_STYLE="${REPLICA_CMDS_STYLE:-recent-actions}"

case "$CHAIN" in
  Testnet|Mainnet) ;;
  *)
    echo "CHAIN must be Testnet or Mainnet, got: $CHAIN" >&2
    exit 2
    ;;
esac

case "$NODE_ROLE" in
  non-validator|validator) ;;
  *)
    echo "NODE_ROLE must be non-validator or validator, got: $NODE_ROLE" >&2
    exit 2
    ;;
esac

printf '{"chain": "%s"}\n' "$CHAIN" > "$HL_HOME/visor.json"

args=("run-$NODE_ROLE" "--replica-cmds-style" "$REPLICA_CMDS_STYLE")

if [[ -n "${NODE_EXTRA_ARGS:-}" ]]; then
  read -r -a extra_args <<< "$NODE_EXTRA_ARGS"
  args+=("${extra_args[@]}")
fi

exec "$HL_HOME/hl-visor" "${args[@]}" "$@"
