# abrasax-server

Deployment for an ABRASAX node: compose file, systemd units, port map, model manifest, deploy/rollback.

[![CI](https://github.com/basedgod55hjl/abrasax-server/actions/workflows/ci.yml/badge.svg)](https://github.com/basedgod55hjl/abrasax-server/actions/workflows/ci.yml) [![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)

This repository is the single place an operator looks when standing up, upgrading or rolling back the stack on a node. It carries reference configuration, not application code: the stack is pulled from released images and wheels pinned by tag, so a deploy never depends on a checkout of another repository.

## Status

Pre-1.0, deploy surface not frozen. Deploys released images/wheels only; it never builds from another repo's checkout. Pinned releases: `abrasax-backend` `>=0.1,<0.2`, `abrasax-agents` `>=0.1,<0.2`, `abrasax-core` `>=0.1,<0.2`.

## Deploy

```bash
cp config/env.example .env && chmod 600 .env   # then fill in the values
./scripts/bootstrap.sh                          # checks host prerequisites
./scripts/deploy.sh --dry-run                   # prints the plan, changes nothing
./scripts/deploy.sh --tag v0.1.0                # renders units, starts services
```

Windows nodes use the launchers under `launchers/` (see `docs/deploy.md`).

## Verify

```bash
./scripts/health.sh --check-ports config/ports.yaml   # registry self-check
./scripts/health.sh --probe                           # HTTP probe of every registered port
python -m unittest discover -s tests -v               # manifest + registry tests
```

A healthy node answers on the loopback ports listed in [`config/ports.yaml`](config/ports.yaml); the reference units and compose file expose nothing outside `127.0.0.1`.

## Rollback

```bash
./scripts/rollback.sh <previous-tag>
```

## Layout

```text
.github/                  CODEOWNERS, SECURITY.md, dependabot.yml, workflows/
compose.yaml              reference compose stack (images pinned by ABRASAX_TAG)
systemd/                  reference units: abrasax-backend.service, abrasax-agents.service
config/ports.yaml         port registry — single source of truth for every port
config/env.example        every environment variable the deploy reads
config/prometheus.yml     scrape config consumed by the compose stack
models/manifest.json      model names + sha256 only — never weights
scripts/                  bootstrap | deploy | health | rollback (+ lib/common.sh)
launchers/                Windows launchers carried over from the monorepo
ops/                      ops monitor and maintenance helpers
docs/                     RUNBOOK.md, deploy.md, ports.md, backups.md, SOURCES.md
tests/                    registry and manifest tests run by CI
```

## Contracts

- **Ports.** `config/ports.yaml` is the source of truth; `compose.yaml`, the systemd units and `scripts/health.sh` read it rather than restating numbers. Loopback only unless a comment says otherwise.
- **Images.** `compose.yaml` references released tags only (`ABRASAX_TAG`, default `0.1.0`). No `build:` contexts.
- **Models.** `models/manifest.json` records name, byte size and full SHA-256. Weights are never tracked here; no file over 50 MB is committed.
- **Secrets.** Environment secrets only. Host `.env` is `chmod 600` and git-ignored; CI secrets are never baked in. `docs/RUNBOOK.md` §5 lists credential *paths* and never values.
- **Tag format.** `vX.Y.Z`; while `0.y.z`, breaking changes bump the minor.

## Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md). Security reports go through [.github/SECURITY.md](.github/SECURITY.md), never a public issue.

## License

MIT — see [LICENSE](LICENSE). "ABRASAX" is a trademark; the license grants no brand rights.
