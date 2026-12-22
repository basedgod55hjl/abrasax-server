#!/usr/bin/env bash
# Shared helpers for abrasax-server scripts. Sourced, never executed directly.

set -euo pipefail

# Resolve the repository root from this file's location (scripts/lib/common.sh).
# Override with ABRASAX_SERVER_ROOT (not ABRASAX_ROOT: hosts often export that for the
# monorepo root, and an ambient value must not silently redirect these scripts).
_common_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ABRASAX_ROOT="${ABRASAX_SERVER_ROOT:-$(cd "${_common_dir}/../.." && pwd)}"
export ABRASAX_ROOT

REGISTRY="${REGISTRY:-${ABRASAX_ROOT}/config/ports.yaml}"
MODEL_MANIFEST="${MODEL_MANIFEST:-${ABRASAX_ROOT}/models/manifest.json}"
PYTHON_BIN="${PYTHON:-python3}"

log()  { printf '[abrasax] %s\n' "$*"; }
warn() { printf '[abrasax] WARN: %s\n' "$*" >&2; }
die()  { printf '[abrasax] ERROR: %s\n' "$*" >&2; exit 1; }

need_cmd() {
  command -v "$1" >/dev/null 2>&1 || die "missing required command: $1"
}

# registry_entries [file]: print "<name> <port>" per line, comments stripped.
# config/ports.yaml is a flat "name: port" mapping; this parser is deliberately
# dependency-free so the scripts run on a bare node.
registry_entries() {
  local file="${1:-$REGISTRY}"
  [ -f "$file" ] || die "port registry not found: $file"
  awk '/^[a-z0-9_-]+:[[:space:]]*[0-9]+/ {
         name = $1; sub(/:$/, "", name);
         port = $2; gsub(/[^0-9]/, "", port);
         if (port != "") print name, port;
       }' "$file"
}
