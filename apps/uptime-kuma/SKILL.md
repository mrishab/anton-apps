---
name: update-uptime-kuma
description: "Procedure for updating Uptime Kuma Docker container and syncing monitors."
---

# Updating Uptime Kuma

## Steps
1. Check latest stable v2 release tag at `https://github.com/louislam/uptime-kuma/releases` (never use `latest`, which points to legacy v1).
2. Update `image: louislam/uptime-kuma:<version>` in `apps/uptime-kuma/docker-compose.yml`.
3. Back up `${UPTIME_KUMA_DATA_MOUNT_DIR}` before upgrading.
4. Pull and restart on `leon`: `docker compose pull && docker compose up -d`.
5. Re-run monitor sync if `monitors.yml` changed: `docker compose --profile provision run --rm provisioner`.
6. Verify container health and confirm monitors report expected status in the UI.
