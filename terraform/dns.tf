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

resource "cloudflare_dns_record" "wildcard_staging" {
  zone_id = var.zone_id
  name    = "*.staging.ronaldlokers.nl"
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
  to = cloudflare_dns_record.wildcard_staging
  id = "${var.zone_id}/04cd0c06d2d8424d9823f095ac96e1eb"
}
import {
  to = cloudflare_dns_record.truenas
  id = "${var.zone_id}/54d75de26af81bd349ab5e9a51f63209"
}
