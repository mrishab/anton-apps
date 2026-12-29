# Uptime Kuma

Self-hosted uptime monitoring running on the **`leon`** monitoring server (provisioned by [`anton-monitoring`](../anton-monitoring) — OCI Ampere A1 ARM64, Ubuntu, data block volume at `/mnt/data`).

Uses **Uptime Kuma 2.5.13** with declarative, idempotent monitor provisioning (`monitors.yml` + `sync-monitors.py`) covering every enabled app across `anton`, `orion`, `shenron`, and `leon`, plus disabled-by-default entries for every remaining app in `anton-apps`.

## Prerequisites on `leon`

- Host provisioned via `anton-monitoring` (`make infra-apply && make deploy`).
- Open TCP port `3001` in `anton-monitoring/infrastructure/variables.tf` and `ansible/vars/security_config.yml` (recommended: restrict source CIDR to `anton`'s IP or a private VPN/Tailscale interface).
- Add `leon`'s SSH alias to `~/.ssh/config` matching `ansible/inventories/leon.ini`.

## Setup

1. Copy `template.env` to `.env` on `leon` (in `/var/server/leon/apps/uptime-kuma/.env`) and populate host IPs, domains, and admin credentials:
   ```bash
   cp apps/uptime-kuma/template.env apps/uptime-kuma/.env
   ```
2. Deploy via Ansible:
   ```bash
   make deploy TARGET=leon
   ```
3. Complete the initial admin account setup in Uptime Kuma (or use the same credentials in `.env`), then sync all monitors declaratively:
   ```bash
   cd /var/server/leon/apps/uptime-kuma
   docker compose --profile provision run --rm provisioner
   ```
   Dry-run preview without connecting to Uptime Kuma:
   ```bash
   python3 sync-monitors.py --dry-run
   # Include disabled apps:
   python3 sync-monitors.py --dry-run --include-disabled
   ```
4. Reverse proxy (`anton`): set `UPTIME_KUMA_HOST=<leon-ip-or-tailscale-ip>` and `UPTIME_KUMA_PORT=3001` in `apps/reverse-proxy/.env` to expose `https://uptime.cloudville.me`.

## Notes

- **Auth / SSO:** Uptime Kuma is protected by Cloudflare Zero Trust Access (`terraform/access.tf`). Once the Authentik PR is merged, include `snippets/authentik-location.conf` and `snippets/authentik-authrequest.conf` inside the `uptime.${DOMAIN_1}` server block in `apps/reverse-proxy/static/etc/nginx/templates/domain-1-reverse-proxy.conf.template` and add a matching `uptime-proxy` provider in `apps/authentik/blueprints/01-apps-sso.yaml`. You can also disable Uptime Kuma's built-in login screen in **Settings → Security** after confirming forward-auth is active.
- **Protected-app HTTP checks:** Monitors for apps behind Authentik or Cloudflare Access accept `200-399` so `302` login redirects are treated as UP.
- **UDP / non-HTTP services:** `ddns` is a background daemon with no health endpoint; `dockovpn` is monitored via its web UI (`ovpn.${DOMAIN_1}`).
