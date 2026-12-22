# Deploy

Two supported lanes. Both read the same `config/ports.yaml` registry and the same
`config/env.example` contract.

## Lane 1 — Linux node, compose stack (images)

1. `cp config/env.example .env && chmod 600 .env`, then fill in the required
   secrets (`ABRASAX_GATEWAY_TOKEN`, `GRAFANA_ADMIN_PASSWORD`). Nothing else is
   required to boot; provider keys are optional and only enable their backends.
2. `./scripts/bootstrap.sh` — checks docker + compose v2, Python >= 3.11, curl,
   and reports whether the `abrasax` system user exists.
3. `./scripts/deploy.sh --dry-run` — prints the plan and touches nothing.
4. `./scripts/deploy.sh --tag v0.1.0` — pulls released images
   (`ghcr.io/basedgod55hjl/abrasax-{backend,agents}:$ABRASAX_TAG`), renders the
   units, starts the stack.
5. `./scripts/health.sh --probe` — HTTP probe of every port in the registry.

`docker compose -f compose.yaml config -q` validates the file without a daemon;
CI runs it with a placeholder `GRAFANA_ADMIN_PASSWORD` so a missing variable is
caught before a node is touched.

## Lane 2 — Linux node, systemd units (wheels in a venv)

The two units in `systemd/` are the reference for a bare-metal install:

| Unit | ExecStart | Ports |
| --- | --- | --- |
| `abrasax-backend.service` | `/opt/abrasax/venv/bin/python -m abrasax.brain serve --host 127.0.0.1 --port 9626` | 9626, gateway 9001 |
| `abrasax-agents.service` | `/opt/abrasax/venv/bin/abrasax-agents serve --host 127.0.0.1 --port 4200` | 4200 |

Both read `EnvironmentFile=-/etc/abrasax/abrasax.env` (the leading `-` tolerates
a missing file so the unit still starts on defaults), run as `User=abrasax`, and
apply `ProtectSystem=strict`, `NoNewPrivileges=true`, `PrivateTmp=true`.
`abrasax-agents` is ordered `After=` and `Requires=` the backend.

`scripts/deploy.sh` renders both units with `sed` when `--prefix` or
`ABRASAX_ETC` differ from `/opt/abrasax` and `/etc/abrasax`, installs the env
file as `0600`, then `systemctl daemon-reload && systemctl enable --now`.

The files under `systemd/legacy/` are kept verbatim as a style reference from the
reference host; `deploy.sh` does not install them. See `systemd/legacy/README.md`.

## Lane 3 — Windows node, launchers

`launchers/` carries the Windows batch/PowerShell launchers as copied from the
reference host (`abrasax.ps1`, `abrasax_one_stack.cmd`, `boot_abrasax.cmd`,
`start_abrasax_stack.ps1`, `rust-root/`, `source-root/`). They are run directly,
not installed by `deploy.sh`. The batch files use CRLF (see `.gitattributes`).

## Environment contract

`config/env.example` is the complete list of variables the deploy reads:

- Required secrets: `ABRASAX_GATEWAY_TOKEN`, `GRAFANA_ADMIN_PASSWORD`.
  Generate with `openssl rand -hex 32` / `openssl rand -base64 24`.
- Optional: `ABRASAX_TAG` (default `0.1.0`), `ABRASAX_ENV`, `LM_STUDIO_URL`,
  `GRAFANA_ADMIN_USER`, `GRAFANA_ROOT_URL`, provider keys.
- Systemd overrides: `ABRASAX_PREFIX`, `ABRASAX_BACKEND_PORT`,
  `ABRASAX_AGENTS_PORT`, `ABRASAX_USER`.

Secrets never get defaults in `compose.yaml`: a missing variable fails the
interpolation instead of silently starting with a placeholder.

## Rollback

`./scripts/rollback.sh v<previous>` re-pulls the earlier tag and recreates the
containers; volumes are untouched. `--dry-run` prints the plan.
