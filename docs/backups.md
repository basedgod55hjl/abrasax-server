# Backups

## What must be saved before an upgrade

| Item | Where | Why |
| --- | --- | --- |
| host `.env` | repo root `.env` (`chmod 600`) | secrets; git-ignored, never in a commit |
| systemd env | `/etc/abrasax/abrasax.env` | rendered by `deploy.sh`, not in the repo |
| compose volumes | docker named volumes (`abrasax` network) | brain state, grafana, prometheus data |
| model weights | outside the repo (see `models/manifest.json`) | fetched by sha256, not committed |

The repo never stores a backup of a secret: `.gitignore` blocks `.env`,
`.env.*` (except `.env.example`), `*.pem`, `*.key`, `**/secrets/**`,
`**/*token*.txt`, `*.bak`, `*.pre-*`, `*.broken`, and `_VAULT/`. Confirm with
`git check-ignore -v .env`. Single-file backups whose names end in `.bak-<tag>`
(such as `brain.html.bak-osiris`) are not covered by those globs, so keep them
outside the repository and never stage them.

## Reference-host backup layout

The reference host keeps its pre-change copies under `F:\abrasax-backup\ABRASAX`
(weekly) and beside the file for single-file edits:

- `.env` → `.env.bak-localmodel`, `.env.pre-deepseek-fix.bak`
- `host.py` → `host.py.pre-align.bak`; `orchestrator.py.pre-align.bak`
- `abrasax_singleton.py.broken.bak`
- `*.pre-orchestra`, `*.bak-jevfix`, `brain.html.bak-osiris`
- `abrasax/brain.py.bak-*`, `tools/brain_state.py.bak-*`
- `GGUFF/gguff.mjs.bak-20261031-*`
- `_VAULT\` (secrets vault, never copied into this repository)

All of these are excluded here by the ignore rules above.

## Recovery

1. Restore the previous image tag: `./scripts/rollback.sh v<previous>`.
   Rollback changes images, not volumes — data survives.
2. If the env file is the problem, restore the `.env` from the backup above and
   `chmod 600` it.
3. `./scripts/health.sh --probe` to confirm the loopback ports answer.
4. Record what changed in `CHANGELOG.md` with the next patch tag.
