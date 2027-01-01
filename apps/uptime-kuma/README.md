# Uptime Kuma

Self-hosted uptime monitoring running on the **`leon`** monitoring server (provisioned by [`anton-monitoring`](../anton-monitoring) — OCI Ampere A1 ARM64, Ubuntu, data block volume at `/mnt/data`).

Uses **Uptime Kuma 2.5.13** with declarative, idempotent monitor provisioning via Ansible (`ansible/uptime_kuma_monitors.yml` + `ansible/vars/uptime_kuma_monitors.yml` using the `mrmeganova.uptime_kuma` collection for Uptime Kuma 2.x), covering every enabled app across `anton`, `orion`, `shenron`, and `leon`, plus disabled-by-default entries for every remaining app in `anton-apps`.

## Prerequisites

- Host `leon` provisioned via `anton-monitoring` (`make infra-apply && make deploy`).
- Open TCP port `3001` in `anton-monitoring/infrastructure/variables.tf` and `ansible/vars/security_config.yml` (recommended: restrict source CIDR to `anton`'s IP or a private VPN/Tailscale interface).
- Add `leon`'s SSH alias to `~/.ssh/config` matching `ansible/inventories/leon.ini`.
- Install Ansible collection and controller Python dependencies:
  ```bash
  ansible-galaxy collection install -r ansible/requirements.yml
  pip install python-socketio websocket-client
  ```

## Setup

1. Copy `template.env` to `.env` on `leon` (in `/var/server/anton/apps/uptime-kuma/.env`):
   ```bash
   cp apps/uptime-kuma/template.env apps/uptime-kuma/.env
   ```
2. Deploy via Ansible:
   ```bash
   make deploy TARGET=leon
   ```
3. Complete the initial admin account setup in Uptime Kuma, then export the required environment variables and sync all monitors via Ansible:
   ```bash
   export KUMA_URL="http://<leon-ip-or-tailscale-ip>:3001" # or https://uptime.<domain_1>
   export KUMA_USER="<admin-user>"
   export KUMA_PASSWORD="<admin-password>"
   export DOMAIN_1="cloudville.me"
   export DOMAIN_2="rishabmanocha.com"
   export ANTON_HOST_IP="<anton-ip>"
   export ORION_HOST_IP="<orion-ip>"
   export SHENRON_HOST_IP="<shenron-ip>"
   # Optional (defaults to 3001):
   # export UPTIME_KUMA_PORT=3001

   make sync-monitors
   # Include disabled apps:
   INCLUDE_DISABLED=1 make sync-monitors
   ```
4. Reverse proxy (`anton`): set `UPTIME_KUMA_HOST=<leon-ip-or-tailscale-ip>` and `UPTIME_KUMA_PORT=3001` in `apps/reverse-proxy/.env` to expose `https://uptime.cloudville.me`.

## Notes

- **Auth / SSO:** Uptime Kuma is protected by Cloudflare Zero Trust Access (`terraform/access.tf`). Once the Authentik PR is merged, include `snippets/authentik-location.conf` and `snippets/authentik-authrequest.conf` inside the `uptime.${DOMAIN_1}` server block in `apps/reverse-proxy/static/etc/nginx/templates/domain-1-reverse-proxy.conf.template` and add a matching `uptime-proxy` provider in `apps/authentik/blueprints/01-apps-sso.yaml`. You can also disable Uptime Kuma's built-in login screen in **Settings → Security** after confirming forward-auth is active.
- **Protected-app HTTP checks:** Monitors for apps behind Authentik or Cloudflare Access accept `200-399` so `302` login redirects are treated as UP.
- **UDP / non-HTTP services:** `ddns` is a background daemon with no health endpoint; `dockovpn` is monitored via its web UI (`ovpn.${DOMAIN_1}`); AdGuard DNS is checked via TCP port `53`.
- **Idempotency & check mode:** `mrmeganova.uptime_kuma.monitor` matches monitors by exact name and supports `--check --diff`.
