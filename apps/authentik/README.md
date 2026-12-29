# Authentik

Self-hosted Identity Provider (IdP) running on `anton`, providing centralized SSO for all applications in `anton-apps`.

Uses **Authentik 2026.11.1** (PostgreSQL-only — Redis was removed in Authentik 2025.10) with the built-in **Embedded Outpost** serving Nginx `auth_request` forward authentication on port `9000`.

## Setup

1. Copy `template.env` to `.env` and fill in secrets:
   ```bash
   cp apps/authentik/template.env apps/authentik/.env
   # Generate secrets:
   openssl rand -base64 50   # AUTHENTIK_SECRET_KEY
   openssl rand -hex 32      # DB password and each OIDC client secret
   ```
2. Add `AUTHENTIK_HTTP_PORT=9000` to `apps/reverse-proxy/.env`.
3. Deploy via Ansible (`make deploy TARGET=anton APPS=authentik,reverse-proxy`) or `docker compose up -d`.
4. Confirm blueprint `anton-apps SSO (OIDC + Embedded Proxy Outpost)` shows **Successful** under **Customization → Blueprints** in `https://auth.cloudville.me`.
5. `auth.cloudville.me` is marked `public = true` in `terraform/access.tf` so Cloudflare Access does not double-gate OIDC discovery, token callbacks, or outpost requests.

## App Authentication Matrix (`anton` enabled apps)

| App | Mode | Notes / Follow-up to disable local login |
| --- | --- | --- |
| `grafana` | Native OIDC | Configured in `apps/grafana/docker-compose.yml` (`GF_AUTH_DISABLE_LOGIN_FORM=true`, `GF_AUTH_BASIC_ENABLED=false`, auto-login optional). Assign users to `Grafana Admins` or `Grafana Editors` group in Authentik. |
| `immich` | Native OIDC | Copy `apps/immich/immich-config.example.json` to `immich-config.json`, fill client secret, and set `IMMICH_CONFIG_FILE=/etc/immich/immich-config.json`. Includes `passwordLogin.enabled=false` and `app.immich:///oauth-callback` for mobile. |
| `nextcloud` | Native OIDC | Install `user_oidc` app in Nextcloud and point to `https://auth.cloudville.me/application/o/nextcloud/.well-known/openid-configuration`. Keep `nextcloud` admin user for OCC/recovery; optionally run `occ config:app:set user_oidc allow_multiple_user_backends --value=0`. |
| `affine` | Native OIDC | Configure OAuth provider in AFFiNE Admin Console using issuer `https://auth.cloudville.me/application/o/affine/` and disable password login once verified. |
| `sonarqube` | Header SSO + Forward-Auth | `SONAR_WEB_SSO_ENABLE=true` in `apps/sonarqube/docker-compose.yml`; Nginx maps Authentik headers to `X-Forwarded-Login`/`Name`/`Email`/`Groups` via `snippets/authentik-sonarqube.conf`. |
| `deluge` | Forward-Auth | Protected by Authentik Embedded Outpost (`snippets/authentik-authrequest.conf`). |
| `dockovpn` | Forward-Auth | `ovpn.cloudville.me` web UI protected; UDP `1194` VPN tunnel unaffected. |
| `duplicati` | Forward-Auth | Protected by Authentik Embedded Outpost. Disable Duplicati Web UI password in Settings → Access after verifying SSO. |
| `ghost` | Forward-Auth | `ghost.cloudville.me/ghost` admin protected; public blog on `blog.rishabmanocha.com` untouched (`/ghost` remains `deny all` there). |
| `hermes` | Forward-Auth | Protected by Authentik Embedded Outpost; `HERMES_DASHBOARD_BASIC_AUTH_*` made optional. |
| `kokoro-tts` | Forward-Auth | Protected by Authentik Embedded Outpost. |
| `sonarr`, `radarr`, `lidarr`, `bazarr` | Forward-Auth | Set **Settings → General → Authentication** to `External` (API keys remain valid for inter-app calls). |
| `prowlarr` | Forward-Auth | Set **Settings → General → Authentication** to `External`. |
| `ombi` | Forward-Auth | Protected by Authentik Embedded Outpost (note: bypass `/api/` if Ombi mobile app needs direct token access). |
| `openreader` | Forward-Auth | Protected by Authentik Embedded Outpost (`AUTH_SECRET` still required by app runtime for session signing). |
| `plex` | Excluded (Plex.tv) | Plex clients (TV/mobile) require native Plex.tv auth; forward-auth breaks playback clients. |
| `cadvisor`, `flaresolverr`, `ddns`, `reverse-proxy` | Excluded | Internal/non-interactive infrastructure services with no browser login UI. |

> **Other repo apps:** Blueprint providers and Nginx forward-auth snippets are also pre-wired for the remaining reverse-proxied apps (`adguardhome`, `airflow`, `bentopdf`, `calibre`, `calibre-web`, `codeserver`, `epg`, `freshrss`, `jenkins`, `jupyter`, `kibana`, `lazylibrarian`, `n8n`, `nexus`, `nzbget`, `ollama`, `postiz`, `registry`, `stirlingpdf`, `tautulli`, `threadfin`, `upsnap`), plus OIDC providers for `jellyfin`, `open-webui`, `wikijs`, `pgadmin`, `homarr`, `sftpgo`, and `vikunja`.
