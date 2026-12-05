output "cloudville_zone_id" {
  description = "Zone ID for primary (cloudville) domain"
  value       = var.cloudville_zone_id
}

output "cloudville_wildcard_dns" {
  description = "Wildcard DNS record for primary (cloudville) domain"
  value       = cloudflare_record.cloudville_wildcard_a.hostname
}

output "rishabmanocha_zone_id" {
  description = "Zone ID for personal domain"
  value       = var.rishabmanocha_zone_id
}

output "rishabmanocha_wildcard_dns" {
  description = "Wildcard DNS record for personal domain"
  value       = cloudflare_record.rishabmanocha_wildcard_a.hostname
}

output "server_public_ip" {
  description = "Configured public IP for origin A records"
  value       = var.server_public_ip
}

output "ssl_mode" {
  description = "Cloudflare SSL/TLS mode"
  value       = var.ssl_mode
}

output "public_apps" {
  description = "Apps on *.cloudville.me exposed to the public (bypassing Cloudflare Access)"
  value       = keys(local.public_apps)
}

output "protected_apps" {
  description = "Apps on *.cloudville.me protected by Cloudflare Access"
  value       = keys(local.protected_apps)
}
