#!/usr/bin/env bash
# Roll a node back to a previously released tag.
# Usage: scripts/rollback.sh [--dry-run] TAG
#   TAG        earlier released tag, with or without the leading v (e.g. v0.1.0)
#   --dry-run  print the plan and exit

# shellcheck source=scripts/lib/common.sh
source "$(dirname "${BASH_SOURCE[0]}")/lib/common.sh"

DRY_RUN=0
TAG=""

while [ $# -gt 0 ]; do
  case "$1" in
    --dry-run) DRY_RUN=1; shift ;;
    -h|--help) sed -n '2,6p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'; exit 0 ;;
    -*) die "unknown option: $1 (try --help)" ;;
    *) TAG="$1"; shift ;;
  esac
done

[ -n "$TAG" ] || die "usage: scripts/rollback.sh [--dry-run] TAG"
TAG_NUM="${TAG#v}"
UNITS="abrasax-backend.service abrasax-agents.service"

plan() {
  log "rollback plan (dry run — nothing is changed)"
  log "  target tag:   $TAG_NUM"
  log "  compose file: $ABRASAX_ROOT/compose.yaml"
  log "  step 1: ABRASAX_TAG=$TAG_NUM docker compose pull"
  log "  step 2: ABRASAX_TAG=$TAG_NUM docker compose up -d --remove-orphans"
  log "  step 3: systemctl restart $UNITS (when systemctl exists)"
  log "  step 4: scripts/health.sh --probe"
  log "  note:   volumes are kept — rollback changes images, not data"
}

if [ "$DRY_RUN" -eq 1 ]; then
  plan
  exit 0
fi

[ "$(id -u)" -eq 0 ] || die "rollback needs root; use --dry-run to preview"
need_cmd docker
[ -f "$ABRASAX_ROOT/compose.yaml" ] || die "missing compose.yaml"

log "rolling back to tag $TAG_NUM"
ABRASAX_TAG="$TAG_NUM" docker compose -f "${ABRASAX_ROOT}/compose.yaml" pull
ABRASAX_TAG="$TAG_NUM" docker compose -f "${ABRASAX_ROOT}/compose.yaml" up -d --remove-orphans

if command -v systemctl >/dev/null 2>&1; then
  # shellcheck disable=SC2086
  systemctl restart $UNITS
else
  warn "systemctl not found — containers rolled back, units not restarted"
fi

log "rollback complete: tag $TAG_NUM — verify with scripts/health.sh --probe"
