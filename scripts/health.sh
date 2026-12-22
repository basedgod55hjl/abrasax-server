#!/usr/bin/env bash
# Health checks for an ABRASAX node.
# Usage: scripts/health.sh [--check-ports [FILE]] [--probe]
#   --check-ports FILE  validate the port registry (default: config/ports.yaml)
#   --probe             HTTP-probe every registry port on 127.0.0.1
# With no arguments both checks run.

# shellcheck source=scripts/lib/common.sh
source "$(dirname "${BASH_SOURCE[0]}")/lib/common.sh"

MODE=""
REG_FILE="$REGISTRY"

while [ $# -gt 0 ]; do
  case "$1" in
    --check-ports)
      MODE="check"
      if [ $# -ge 2 ] && [ "${2#-}" = "$2" ]; then REG_FILE="$2"; shift 2; else shift; fi
      ;;
    --probe) MODE="probe"; shift ;;
    -h|--help) sed -n '2,7p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) die "unknown option: $1 (try --help)" ;;
  esac
done

check_ports() {
  local entries bad rc=0 dup_names dup_ports
  [ -f "$REG_FILE" ] || die "port registry not found: $REG_FILE"
  entries="$(registry_entries "$REG_FILE")"
  [ -n "$entries" ] || die "no ports parsed from $REG_FILE"

  printf '%-20s %5s\n' "SERVICE" "PORT"
  printf '%s\n' "$entries" | awk '{printf "%-20s %5s\n", $1, $2}'

  bad="$(printf '%s\n' "$entries" | awk '$2 < 1 || $2 > 65535 || $2 !~ /^[0-9]+$/ {print $1"="$2}')"
  if [ -n "$bad" ]; then
    warn "out-of-range ports: $bad"
    rc=1
  fi

  dup_names="$(printf '%s\n' "$entries" | awk '{c[$1]++} END {for (n in c) if (c[n] > 1) print n}' | sort)"
  if [ -n "$dup_names" ]; then
    warn "duplicate service names: $(printf '%s' "$dup_names" | tr '\n' ' ')"
    rc=1
  fi

  dup_ports="$(printf '%s\n' "$entries" | awk '{c[$2]++} END {for (p in c) if (c[p] > 1) print p}' | sort -n)"
  if [ -n "$dup_ports" ]; then
    warn "duplicate ports: $(printf '%s' "$dup_ports" | tr '\n' ' ')"
    rc=1
  fi

  if [ "$rc" -eq 0 ]; then
    log "registry ok: $(printf '%s\n' "$entries" | wc -l | tr -d ' ') ports in $REG_FILE"
  fi
  return "$rc"
}

probe() {
  local name port code up=0 down=0
  need_cmd curl
  printf '%-20s %5s  %s\n' "SERVICE" "PORT" "STATE"
  while read -r name port; do
    code="$(curl -s -m 3 -o /dev/null -w '%{http_code}' "http://127.0.0.1:${port}/" 2>/dev/null || true)"
    if [ -n "$code" ] && [ "$code" != "000" ]; then
      printf '%-20s %5s  up (HTTP %s)\n' "$name" "$port" "$code"
      up=$((up + 1))
    else
      printf '%-20s %5s  down\n' "$name" "$port"
      down=$((down + 1))
    fi
  done < <(registry_entries "$REG_FILE")
  log "probe: $up up, $down down (loopback 127.0.0.1)"
  [ "$up" -gt 0 ]
}

case "$MODE" in
  check) check_ports ;;
  probe) probe ;;
  "") check_ports
      log "---"
      probe ;;
  *) die "unknown mode: $MODE" ;;
esac
