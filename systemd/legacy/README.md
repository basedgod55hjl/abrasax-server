# systemd units moved into the monorepo's CORE/hex/deploy_out (Linux "pxb" node).
# They are kept verbatim as reference for the style the ABRASAX node units follow
# (hardening flags, Restart=always, EnvironmentFile=-/opt/pxb/etc/pxb.env with a
# missing file tolerated). The active reference units for this repo are
# abrasax-backend.service and abrasax-agents.service; the pair below belongs to the
# TON anchor daemon and is NOT installed by scripts/deploy.sh.
#
# Provenance: CORE/hex/deploy_out/{batcher.service,ton-service.service} in the
# ABRASAX-REBUILD monorepo (2026-11-15).
