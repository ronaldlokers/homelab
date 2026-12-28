# Glance

[Glance](https://github.com/glanceapp/glance) is the homelab dashboard for production and staging. Its pages bring together application links, endpoint status, Kubernetes and node metrics, Proxmox, and operational views.

- **Staging**: https://glance.staging.ronaldlokers.nl
- **Production**: https://glance.ronaldlokers.nl (Authentik sign-in)
- **Traefik dashboard**: https://traefik.ronaldlokers.nl/dashboard/ (LAN/Tailscale and Authentik required)

Production Glance checks the Traefik API through its in-cluster service address while opening the dashboard through the LAN VIP. This keeps checks independent of public DNS routing.
