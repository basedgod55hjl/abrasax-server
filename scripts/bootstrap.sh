#!/usr/bin/env bash
# Check a node before deploying: OS tools, python, docker compose, directories.
# Usage: scripts/bootstrap.sh [--check]
#   --check   report only, change nothing (default when not root)

# shellcheck source=scripts/lib/common.sh
source "$(dirname "${BASH_SOURCE[0]}")/lib/common.sh"

CHECK_ONLY=0
[ "$(id -u)" -ne 0 ] && CHECK_ONLY=1
while [ $# -gt 0 ]; do
  case "$1" in
    --check) CHECK_ONLY=1; shift ;;
    -h|--help) printf 'Usage: %s [--check]\n' "$0"; exit 0 ;;
    *) die "unknown option: $1" ;;
  esac
done

PREFIX="${ABRASAX_PREFIX:-/opt/abrasax}"
PREFIX="${PREFIX%/}"
ETC_DIR="${ABRASAX_ETC:-/etc/abrasax}"
missing=0

log "host:    $(uname -srm)"
log "prefix:  $PREFIX"
log "mode:    $([ "$CHECK_ONLY" -eq 1 ] && echo 'check only' || echo 'install')"

for cmd in docker curl awk sed; do
  if command -v "$cmd" >/dev/null 2>&1; then
    log "ok:      $cmd"
  else
    warn "missing: $cmd"
    missing=$((missing + 1))
  fi
done

if command -v docker >/dev/null 2>&1; then
  if docker compose version >/dev/null 2>&1; then
    log "ok:      docker compose ($(docker compose version --short 2>/dev/null || echo 'version unknown'))"
  else
    warn "missing: docker compose plugin (v2)"
    missing=$((missing + 1))
  fi
fi

if command -v "$PYTHON_BIN" >/dev/null 2>&1; then
  pyver="$("$PYTHON_BIN" -c 'import sys; print("%d.%d" % sys.version_info[:2])')"
  if "$PYTHON_BIN" -c 'import sys; sys.exit(0 if sys.version_info >= (3, 11) else 1)'; then
    log "ok:      $PYTHON_BIN $pyver (>= 3.11)"
  else
    warn "old:     $PYTHON_BIN $pyver (need >= 3.11)"
    missing=$((missing + 1))
  fi
else
  warn "missing: $PYTHON_BIN"
  missing=$((missing + 1))
fi

[ -f "$ABRASAX_ROOT/compose.yaml" ] || { warn "missing: compose.yaml"; missing=$((missing + 1)); }
[ -f "$ABRASAX_ROOT/config/ports.yaml" ] || { warn "missing: config/ports.yaml"; missing=$((missing + 1)); }
[ -f "$ABRASAX_ROOT/models/manifest.json" ] || { warn "missing: models/manifest.json"; missing=$((missing + 1)); }

if [ ! -f "$ABRASAX_ROOT/.env" ]; then
  log "note:    no .env yet — copy config/env.example to .env and chmod 600"
fi

if [ "$CHECK_ONLY" -eq 0 ]; then
  install -d -m 0755 "$PREFIX"
  install -d -m 0750 "$ETC_DIR"
  if command -v systemctl >/dev/null 2>&1 && id -u abrasax >/dev/null 2>&1; then
    log "ok:      system user abrasax present"
  elif command -v systemctl >/dev/null 2>&1; then
    warn "no system user 'abrasax' — deploy.sh units expect User=abrasax"
    missing=$((missing + 1))
  fi
  log "dirs:    $PREFIX and $ETC_DIR ready"
fi

if [ "$missing" -gt 0 ]; then
  die "bootstrap found $missing problem(s)"
fi
log "bootstrap ok"
