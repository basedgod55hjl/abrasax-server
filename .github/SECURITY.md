# Security Policy

## Supported versions

| Version | Supported |
| --- | --- |
| `main` (pre-1.0) | yes — fixes land on `main` |
| `0.1.x` | yes |
| anything older | no |

## Reporting a vulnerability

Do **not** open a public issue, discussion or PR for a suspected vulnerability.

Use GitHub's private vulnerability reporting on this repository
(**Security → Report a vulnerability**). If that is unavailable, contact a
CODEOWNERS maintainer directly.

Please include:

- the affected file, unit or compose service and the tag you deployed;
- a minimal reproduction or the exact command sequence;
- impact assessment (for example: port reachable off-loopback, secret written
  to a log, unit runs as root, image tag not pinned);
- any suggested fix.

You can expect an acknowledgement within 3 business days and a status update
within 10. We will coordinate a fix and disclosure date with you; credit is
given unless you ask otherwise.

## Scope

In scope: everything in this repository — `compose.yaml`, `systemd/`,
`scripts/`, `config/`, `launchers/`, `ops/`, and the CI workflows.

Out of scope: vulnerabilities in the released packages themselves (report to
their repository), the host operating system, or a node's own `.env` handling
when it is world-readable on the host.

## Handling expectations

- `.env`, keys and tokens stay out of the repo and out of CI logs; the
  secret-scan job in `.github/workflows/ci.yml` enforces the common shapes.
- Reference units harden with `NoNewPrivileges`, `ProtectSystem=strict`,
  `ProtectHome` and a dedicated `abrasax` user.
- Services bind `127.0.0.1` unless `config/ports.yaml` says otherwise.
- No credential is ever printed in an issue, PR or discussion — redact to the
  path only, as `docs/RUNBOOK.md` §5 does.
