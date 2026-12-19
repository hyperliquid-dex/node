#!/bin/bash
set -euo pipefail

HL_HOME="${HL_HOME:-/home/hluser}"

if [[ ! -d "$HL_HOME/hl/data" ]]; then
  echo "data directory is missing"
  exit 1
fi

visor_running=false
for comm in /proc/[0-9]*/comm; do
  if [[ -r "$comm" ]] && [[ "$(cat "$comm")" == "hl-visor" ]]; then
    visor_running=true
    break
  fi
done

if [[ "$visor_running" != "true" ]]; then
  echo "hl-visor process is not running"
  exit 1
fi
