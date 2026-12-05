# Vaultwarden

Self-hosted Bitwarden-compatible password manager (GPL-3.0).

- **Image:** `vaultwarden/server:1.37.1`
- **Web UI:** port `${VAULTWARDEN_WEB_PORT}`
- **Data:** `${VAULTWARDEN_DATA_MOUNT_DIR}` (mounted at `/data`)

Set `VAULTWARDEN_DOMAIN`, `VAULTWARDEN_ADMIN_TOKEN` (enables the admin panel; an Argon2id
PHC hash is recommended — `docker run --rm -it vaultwarden/server /vaultwarden hash`, and
escape any `$` as `$$` in `.env`) and `VAULTWARDEN_SIGNUPS_ALLOWED=false` in `.env`.
The web UI is bound to loopback only — front it with a TLS reverse proxy (the web vault
requires HTTPS). Reach the admin panel and vault via the reverse proxy URL.
