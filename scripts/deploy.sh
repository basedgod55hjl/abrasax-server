#!/usr/bin/env bash
# Deploy an ABRASAX node from released images: units, env file, compose stack.
# Usage: scripts/deploy.sh [--tag vX.Y.Z] [--prefix DIR] [--dry-run]
#
#   --tag TAG    released tag to deploy (default: $ABRASAX_TAG or 0.1.0)
#   --prefix DIR install prefix for the units (default: /opt/abrasax)
#   --dry-run    print the plan and exit without touching the host

# shellcheck source=scripts/lib/common.sh
source "$(dirname "${BASH_SOURCE[0]}")/lib/common.sh"

TAG="${ABRASAX_TAG:-0.1.0}"
DRY_RUN=0
PREFIX="${ABRASAX_PREFIX:-/opt/abrasax}"
PREFIX="${PREFIX%/}"
ETC_DIR="${ABRASAX_ETC:-/etc/abrasax}"
UNITS="abrasax-backend.service abrasax-agents.service"
ENV_FILE="${ABRASAX_ENV_FILE:-${ABRASAX_ROOT}/.env}"

usage() {
  sed -n '2,8p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'
}

while [ $# -gt 0 ]; do
  case "$1" in
    --tag) [ $# -ge 2 ] || die "--tag needs a value"; TAG="$2"; shift 2 ;;
    --tag=*) TAG="${1#*=}"; shift ;;
    --prefix) [ $# -ge 2 ] || die "--prefix needs a value"; PREFIX="$2"; PREFIX="${PREFIX%/}"; shift 2 ;;
    --prefix=*) PREFIX="${1#*=}"; PREFIX="${PREFIX%/}"; shift ;;
    --dry-run) DRY_RUN=1; shift ;;
    -h|--help) usage; exit 0 ;;
    *) die "unknown option: $1 (try --help)" ;;
  esac
done

case "$TAG" in
  v*) TAG_NUM="${TAG#v}" ;;
  *) TAG_NUM="$TAG" ;;
esac

model_count() {
  if [ -f "$MODEL_MANIFEST" ] && command -v "$PYTHON_BIN" >/dev/null 2>&1; then
    local path="$MODEL_MANIFEST"
    # Native Python on Windows cannot open an MSYS /c/... path.
    if command -v cygpath >/dev/null 2>&1; then path="$(cygpath -w "$path")"; fi
    "$PYTHON_BIN" -c 'import json,sys; print(len(json.load(open(sys.argv[1]))["models"]))' "$path" 2>/dev/null || echo "?"
  else
    echo "?"
  fi
}

plan() {
  log "deploy plan (dry run — nothing is changed)"
  log "  repo:     $ABRASAX_ROOT"
  log "  tag:      $TAG_NUM (images ghcr.io/basedgod55hjl/abrasax-{backend,agents}:\$ABRASAX_TAG)"
  log "  prefix:   $PREFIX"
  log "  env file: $ENV_FILE ($([ -f "$ENV_FILE" ] && echo present || echo 'not created yet'))"
  log "  registry: $REGISTRY ($(registry_entries | wc -l | tr -d ' ') ports)"
  registry_entries | awk '{printf "    %-20s %s (127.0.0.1)\n", $1, $2}'
  log "  models:   $(model_count) in models/manifest.json (names + sha256 only)"
  log "  1. install -d $PREFIX"
  log "  2. install -m 0640 units -> /etc/systemd/system/: $(printf '%s' "$UNITS")"
  log "  3. install -m 0600 .env -> $ETC_DIR/abrasax.env"
  log "  4. ABRASAX_TAG=$TAG_NUM docker compose -f compose.yaml pull && up -d --remove-orphans"
  log "  5. systemctl daemon-reload && systemctl enable --now $UNITS (when systemctl exists)"
  log "  6. scripts/health.sh --probe"
}

if [ "$DRY_RUN" -eq 1 ]; then
  plan
  exit 0
fi

[ "$(id -u)" -eq 0 ] || die "deploy needs root (units and /etc); use --dry-run to preview"
need_cmd docker
need_cmd install
[ -f "$ENV_FILE" ] || die "missing $ENV_FILE — cp config/env.example .env && chmod 600 .env"

perms="$(stat -c '%a' "$ENV_FILE" 2>/dev/null || stat -f '%Lp' "$ENV_FILE" 2>/dev/null || echo '???')"
if [ "$perms" != "600" ] && [ "$perms" != "400" ]; then
  warn "$ENV_FILE mode is $perms — chmod 600 recommended"
fi

log "installing units (tag $TAG_NUM, prefix $PREFIX)"
install -d -m 0755 "$PREFIX"
install -d -m 0750 "$ETC_DIR"
install -m 0600 "$ENV_FILE" "$ETC_DIR/abrasax.env"

for unit in $UNITS; do
  src="${ABRASAX_ROOT}/systemd/${unit}"
  dst="/etc/systemd/system/${unit}"
  [ -f "$src" ] || die "unit missing: $src"
  sed "s#/opt/abrasax#${PREFIX}#g; s#/etc/abrasax#${ETC_DIR}#g" "$src" > "$dst"
  chmod 0644 "$dst"
  log "  wrote $dst"
done

log "pulling images for tag $TAG_NUM"
ABRASAX_TAG="$TAG_NUM" docker compose -f "${ABRASAX_ROOT}/compose.yaml" pull
log "starting stack"
ABRASAX_TAG="$TAG_NUM" docker compose -f "${ABRASAX_ROOT}/compose.yaml" up -d --remove-orphans

if command -v systemctl >/dev/null 2>&1; then
  systemctl daemon-reload
  # shellcheck disable=SC2086
  systemctl enable --now $UNITS
else
  warn "systemctl not found — units copied but not started"
fi

log "deploy complete: tag $TAG_NUM — verify with scripts/health.sh --probe"
