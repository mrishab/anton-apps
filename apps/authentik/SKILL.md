---
name: update-authentik
description: "Procedure for updating Authentik Docker container and SSO blueprints."
---

# Updating Authentik

## Steps
1. Check latest release tag at `https://github.com/goauthentik/authentik/releases` (use bare version tag, e.g., `2026.11.1`, matching `ghcr.io/goauthentik/server`).
2. Update both `server` and `worker` image tags together in `apps/authentik/docker-compose.yml`.
3. Review release notes for breaking changes (database migrations, blueprint schema updates, flow/outpost changes).
4. Back up `${AUTHENTIK_DB_MOUNT_DIR}` before upgrading.
5. Pull and restart: `docker compose pull && docker compose up -d`.
6. Verify `docker compose ps` shows healthy `authentik_server`, `authentik_worker`, and `authentik_postgres`, and confirm blueprints re-apply cleanly under **Customization → Blueprints**.
