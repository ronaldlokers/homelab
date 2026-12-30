# Confetti from outside the LAN. Everything else under lokilabs.net is covered by
# the wildcard record, which points at the cluster's private address.
resource "cloudflare_dns_record" "confetti_lokilabs_net" {
  zone_id = var.lokilabs_net_zone_id
  name    = "confetti.lokilabs.net"
  type    = "CNAME"
  content = "${cloudflare_zero_trust_tunnel_cloudflared.homelab_prod.id}.cfargotunnel.com"
  ttl     = 1
  proxied = true
}

# As for ronaldlokers.nl (#304): no plain http to the edge.
resource "cloudflare_zone_setting" "lokilabs_net_always_use_https" {
  zone_id    = var.lokilabs_net_zone_id
  setting_id = "always_use_https"
  value      = "on"
}

# Keep NAS administration reachable when the Kubernetes ingress is down.
resource "cloudflare_dns_record" "nas_lokilabs_net" {
  zone_id = var.lokilabs_net_zone_id
  name    = "nas.lokilabs.net"
  type    = "A"
  content = cloudflare_dns_record.truenas.content
  ttl     = 1
  proxied = false
}
