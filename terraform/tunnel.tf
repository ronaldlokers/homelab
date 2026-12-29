# The ingress rules decide what is reachable from the internet.
#
# Two other tunnels were deleted rather than imported: linkdingkube (a live
# route to linkding, no connectors) and "Familie C. Lokers" (no config).
resource "cloudflare_zero_trust_tunnel_cloudflared" "homelab_prod" {
  account_id = var.account_id
  name       = "homelab-prod"
  config_src = "cloudflare"
}

resource "cloudflare_zero_trust_tunnel_cloudflared_config" "homelab_prod" {
  account_id = var.account_id
  tunnel_id  = cloudflare_zero_trust_tunnel_cloudflared.homelab_prod.id

  config = {
    ingress = [
      # Confetti is the only service published to the internet, under both names
      # while the move to lokilabs.net is underway. The old record was made by
      # hand and is not managed here.
      {
        hostname = "confetti.ronaldlokers.nl"
        service  = "http://confetti.confetti.svc:3000"
      },
      {
        hostname = "confetti.lokilabs.net"
        service  = "http://confetti.confetti.svc:3000"
      },
      # Everything else is refused at the edge.
      {
        service = "http_status:404"
      },
    ]
  }
}

import {
  to = cloudflare_zero_trust_tunnel_cloudflared.homelab_prod
  id = "${var.account_id}/54ea9047-19a8-4e85-8d00-8de688b7c873"
}
import {
  to = cloudflare_zero_trust_tunnel_cloudflared_config.homelab_prod
  id = "${var.account_id}/54ea9047-19a8-4e85-8d00-8de688b7c873"
}
