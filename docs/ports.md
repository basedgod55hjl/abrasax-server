# Ports

`config/ports.yaml` is the single source of truth. Every other file in this
repository (compose, units, health script) reads it or matches it; nothing
restates a port number as an independent fact.

Rule from the registry header: **loopback only unless noted. Update here, never
in individual service configs.**

## Registry (2026-12-22)

| Service | Port | Registry comment |
| --- | --- | --- |
| `lmstudio` | 1234 | LM Studio API (localhost, key required) |
| `abrasax-brain` | 9626 | brain facade: /activity /health /do |
| `abrasax-overlay` | 9627 | floating-brain imgui overlay |
| `floating-brain` | 9700 | renderer telemetry /telemetry.json |
| `triune-mind` | 9628 | reflective cycle (supervisor autostart) |
| `abrasax-gateway` | 9001 | — |
| `ts-agent-core` | 4200 | TypeScript agent server |
| `chromadb` | 8000 | collides with nothing currently bound; move on install |
| `open-webui` | 3000 | — |
| `grafana` | 3100 | moved from 3000 |
| `prometheus` | 9090 | — |
| `agent-zero` | 50080 | — |
| `ollama` | 11434 | retired — LM Studio is the inference foundation |
| `clawdbot` | 18789 | — |

## Compose mapping

`compose.yaml` publishes only the ports it needs, always as
`127.0.0.1:<host>:<container>` where `<host>` matches the registry:

- `abrasax-backend` → 9626, 9001
- `abrasax-agents` → 4200
- `prometheus` → 9090
- `grafana` → 3100

Inside the compose network, `config/prometheus.yml` scrapes the container ports
(`abrasax-backend:9626`, `abrasax-agents:4200`, path `/metrics`, 30 s interval).
Container-internal ports are not published to the host.

## Checks

```bash
./scripts/health.sh --check-ports config/ports.yaml   # duplicates, range, names
./scripts/health.sh --probe                           # curl 127.0.0.1:<port>/
```

`tests/test_deploy.py` also asserts that every port published in `compose.yaml`
is registered, that names are unique, and that ports are unique and in range.

## Known drift

`DOC/ABRASAX.ports.json` in the monorepo was generated from
`abrasax.services.SERVICES` (40 probed ports) and is a wider inventory than this
deploy registry (14 ports). Where they disagree, this file wins for anything
`compose.yaml` or the systemd units bind.
