# A and CNAME records. TXT records are excluded: other services issue them.
# ttl = 1 is Cloudflare's "automatic".
resource "cloudflare_dns_record" "wildcard" {
  zone_id = var.zone_id
  name    = "*.ronaldlokers.nl"
  type    = "A"
  content = "10.0.40.100"
  ttl     = 1
  proxied = false
}

resource "cloudflare_dns_record" "wildcard_staging_lokilabs_net" {
  zone_id = var.lokilabs_net_zone_id
  name    = "*.staging.lokilabs.net"
  type    = "A"
  content = "10.0.40.52"
  ttl     = 1
  proxied = false
}

# Outside the cluster, so not covered by the wildcard.
resource "cloudflare_dns_record" "truenas" {
  zone_id = var.zone_id
  name    = "truenas.ronaldlokers.nl"
  type    = "A"
  content = "10.0.40.10"
  ttl     = 1
  proxied = false
}

import {
  to = cloudflare_dns_record.wildcard
  id = "${var.zone_id}/487060c232d131b2b8f062d105f40f34"
}
import {
  to = cloudflare_dns_record.wildcard_staging_lokilabs_net
  id = "${var.lokilabs_net_zone_id}/b29dc7ac7469b92828e510def1a2c716"
}
import {
  to = cloudflare_dns_record.truenas
  id = "${var.zone_id}/54d75de26af81bd349ab5e9a51f63209"
}
