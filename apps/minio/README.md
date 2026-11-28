# MinIO

Self-hosted S3-compatible object storage (AGPL-3.0). Used for build artifacts, logs and backups.

- **Image:** `alpine/minio:RELEASE.2025-10-15T17-29-55Z` (pinned by digest). The official
  `minio/minio` images were removed from Docker Hub (Sep 2026) and `quay.io/minio/minio`
  requires registry auth for anonymous pulls; `alpine/minio` is a community rebuild of the
  same upstream release ([alpine-docker/minio](https://github.com/alpine-docker/minio)).
  Swap back to an official image if registry credentials become available.
- **API port:** `${MINIO_API_PORT}` (9000) · **Console port:** `${MINIO_CONSOLE_PORT}` (9001, loopback-only — reach via SSH tunnel or the reverse proxy)
- **Data:** `${MINIO_DATA_MOUNT_DIR}` (`/data`)

Set `MINIO_ROOT_USER` / `MINIO_ROOT_PASSWORD` in `.env` (a strong, unique root password).
