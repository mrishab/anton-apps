# ─────────────────────────────────────────────────────────────────────────────
# Cloudflare Zero Trust Access
#
# Protects all *.cloudville.me subdomains by default using a wildcard Access
# Application, requiring users to authenticate via Cloudflare Access before
# requests are forwarded to the origin server.
#
# Apps marked `public = true` get a more-specific Bypass Access Application
# so they remain directly accessible without Cloudflare Access login.
# ─────────────────────────────────────────────────────────────────────────────

locals {
  # Every app on *.cloudville.me and whether it is exposed to the public.
  # Apps on a separate domain (e.g. Ghost) are not listed here.
  apps = {
    # Publicly exposed apps (excluded from Cloudflare Access)
    immich    = { public = true }
    jellyfin  = { public = true }
    nextcloud = { public = true }
    ombi      = { public = true }
    plex      = { public = true }

    # Protected apps (require Cloudflare Access authentication)
    adguardhome   = { public = false }
    affine        = { public = false }
    airflow       = { public = false }
    bentopdf      = { public = false }
    cadvisor      = { public = false }
    calibre       = { public = false }
    codeserver    = { public = false }
    deluge        = { public = false }
    duplicati     = { public = false }
    elk           = { public = false }
    epg           = { public = false }
    flaresolverr  = { public = false }
    freshrss      = { public = false }
    grafana       = { public = false }
    hermes        = { public = false }
    homarr        = { public = false }
    jenkins       = { public = false }
    jupyter       = { public = false }
    kokoro-tts    = { public = false }
    lazylibrarian = { public = false }
    mediaserver   = { public = false }
    metabase      = { public = false }
    n8n           = { public = false }
    nexus         = { public = false }
    nzbget        = { public = false }
    ollama        = { public = false }
    open-webui    = { public = false }
    openreader    = { public = false }
    pgadmin       = { public = false }
    postiz        = { public = false }
    prometheus    = { public = false }
    prowlarr      = { public = false }
    registry      = { public = false }
    sftpgo        = { public = false }
    sonarqube     = { public = false }
    stirling-pdf  = { public = false }
    tautulli      = { public = false }
    threadfin     = { public = false }
    upsnap        = { public = false }
    uptime        = { public = false }
    vikunja       = { public = false }
    wazuh         = { public = false }
    wikijs        = { public = false }
  }

  public_apps = {
    for name, cfg in local.apps : name => cfg if cfg.public
  }

  protected_apps = {
    for name, cfg in local.apps : name => cfg if !cfg.public
  }
}

# ─────────────────────────────────────────────────────────────────────────────
# Wildcard Access Application — protects all *.cloudville.me by default
# ─────────────────────────────────────────────────────────────────────────────

resource "cloudflare_zero_trust_access_application" "cloudville_wildcard" {
  zone_id          = var.cloudville_zone_id
  name             = "Cloudville Protected Apps (Wildcard)"
  domain           = "*.${var.cloudville_domain}"
  type             = "self_hosted"
  session_duration = "24h"
}

resource "cloudflare_zero_trust_access_policy" "cloudville_wildcard_allow" {
  application_id = cloudflare_zero_trust_access_application.cloudville_wildcard.id
  zone_id        = var.cloudville_zone_id
  name           = "Allow authorized users"
  precedence     = 1
  decision       = "allow"

  include {
    email = var.access_allowed_emails
  }
}

# ─────────────────────────────────────────────────────────────────────────────
# Public Apps — Bypass Cloudflare Access
# ─────────────────────────────────────────────────────────────────────────────

resource "cloudflare_zero_trust_access_application" "public_apps" {
  for_each = local.public_apps

  zone_id          = var.cloudville_zone_id
  name             = "${each.key} (Public)"
  domain           = "${each.key}.${var.cloudville_domain}"
  type             = "self_hosted"
  session_duration = "24h"
}

resource "cloudflare_zero_trust_access_policy" "public_apps_bypass" {
  for_each = local.public_apps

  application_id = cloudflare_zero_trust_access_application.public_apps[each.key].id
  zone_id        = var.cloudville_zone_id
  name           = "Bypass Access for public app"
  precedence     = 1
  decision       = "bypass"

  include {
    everyone = true
  }
}
