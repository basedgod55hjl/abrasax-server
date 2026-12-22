# Changelog

All notable changes to this project are documented here.
The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/)
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).
While `0.z.0`, breaking changes bump the minor version — pre-1.0, deploy surface not frozen.

## [Unreleased]

## [0.1.0] - 2026-12-22

### Added

- Initial repository layout: reference `compose.yaml`, systemd units for
  `abrasax-backend` and `abrasax-agents`, `config/ports.yaml` port registry,
  `models/manifest.json` digest index, `scripts/{bootstrap,deploy,health,rollback}.sh`.
- Windows launchers and ops tooling carried over from the monorepo
  (`launchers/`, `ops/`).
- Deploy, ports, backups and provenance docs under `docs/`.

[Unreleased]: https://github.com/basedgod55hjl/abrasax-server/compare/v0.1.0...HEAD
[0.1.0]: https://github.com/basedgod55hjl/abrasax-server/releases/tag/v0.1.0
