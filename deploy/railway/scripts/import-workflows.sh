#!/usr/bin/env bash
set -euo pipefail
# Assumes n8n container already running
WORKDIR="/workflows"
for f in "$WORKDIR"/*.json; do
  echo "Importing $f" >&2
  n8n import:workflow --input="$f"
done
