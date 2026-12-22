# Sources and provenance

Everything in this repository was assembled on 2026-12-22 from the ABRASAX
monorepo working tree (`C:\abrasax`) as part of the repository split described in
`DOC/REPO-DESIGN-20261222.md`. This file records what came from where, and what
was deliberately left behind.

## Copied verbatim

| Path here | Source in the monorepo | Notes |
| --- | --- | --- |
| `launchers/` | `SCRIPTS/launchers/` | Windows batch/PowerShell/cmd launchers incl. `rust-root/`, `source-root/`, `application_starters/`; byte-identical |
| `ops/ops_monitor.py` | `SCRIPTS/automation/ops_monitor.py` | 30 s watch loop, `--once/--json/--interval 30 --dry-run` |
| `ops/{digest_tree,digest_multi,dna_encode_neo,dna_verify_from_disk,gguff_diag,patch_walk,run_all_probe,upm_probe_entities}.py`, `ops/worker.ps1` | `_ops/` | the safe subset of the 29 `_ops` entries |
| `config/ports.yaml` | `CONFIG/ports.yaml` | registry unchanged |
| `docs/RUNBOOK.md` | `DOC/RUNBOOK.md` | §5 lists credential **paths only** |
| `systemd/legacy/{batcher.service,ton-service.service}` | `CORE/hex/deploy_out/` | verbatim reference units, not installed by `deploy.sh` |

## Generated

| Path here | Built from |
| --- | --- |
| `models/manifest.json` | `MODELS/gguf/*.gguf` + companion `*.manifest.json`; SHA-256 and byte size computed from the weights themselves. Names and digests only — no weight file is committed. |

## Authored fresh for this repository

`compose.yaml`, `config/env.example`, `config/prometheus.yml`,
`systemd/abrasax-backend.service`, `systemd/abrasax-agents.service`,
`scripts/{bootstrap,deploy,health,rollback}.sh`, `scripts/lib/common.sh`,
`tests/test_deploy.py`, `README.md`, `CONTRIBUTING.md`, `CHANGELOG.md`,
`LICENSE`, `.gitignore`, `.gitattributes`, `.github/*`, and the docs other than
`RUNBOOK.md`.

`compose.yaml` replaces `CONFIG/rust-config/docker-compose.unified.yml` (read as
a reference for service names and ports, not copied): the unified file builds
from local contexts, which this repository's contract forbids — released tags
only, loopback ports matching `config/ports.yaml`.

## Deliberately excluded

| Source | Why |
| --- | --- |
| `_ops/manifest.csv` (213 MB) | over the 50 MB tracked-file limit; a host inventory artefact, not deploy config |
| `_ops/scan/`, `_ops/quarantine/`, `_ops/unity_shot*.png` | host scan state and screenshots |
| `_ops/fix_all.py` | contained hard-coded credential literals — never copied or quoted |
| `MODELS/gguf/*.gguf` | weights are referenced by sha256 only |
| `.env`, `.env.bak-*`, `.secrets/`, `_VAULT/`, `CONFIG/tpm*` | secrets and sealed key material |
| the monorepo `.git` (17 GB) | fresh `git init` per repository; no history carried over |

## Licence

MIT, see `LICENSE`. "ABRASAX" is a trademark; the licence grants no brand rights.
