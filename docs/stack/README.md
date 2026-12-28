# Technology Stack

This document inventories the components declared for the homelab clusters. Linked pages describe selected components in more detail.

- [GitOps & Automation](./gitops-and-automation.md)
- Infrastructure
  - [cert-manager](./infrastructure/cert-manager.md)
  - [CloudNative-PG](./infrastructure/cloudnative-pg.md)
  - [Kyverno](./infrastructure/kyverno.md)
  - [Longhorn](./infrastructure/longhorn.md)
  - [MetalLB](./infrastructure/metallb.md)
  - [Traefik](./infrastructure/traefik.md)
- Applications
  - [Campfire](./applications/campfire.md)
  - [Commafeed](./applications/commafeed.md)
  - [Glance](./applications/glance.md)
  - [Immich](./applications/immich.md)
  - [Linkding](./applications/linkding.md)
  - [Nightscout](./applications/nightscout.md)
  - [ntfy](./applications/ntfy.md)
  - [pgAdmin](./applications/pgadmin.md)
  - [SearXNG](./applications/searxng.md)
  - [Speedtest](./applications/speedtest.md)
- Monitoring
  - [kube-prometheus-stack](./monitoring/kube-prometheus-stack.md)
  - [Loki + Alloy](./monitoring/loki-alloy.md)

## Summary

Staging has two runtimes: the hosted Proxmox k3d cluster and an on-demand KVM/K3s guest on the workstation. Both use the `clusters/staging` Flux tree when running; the guest has separate local state and disk. The hosted cluster remains available for scheduled checks that have not moved local. “Staging” below describes the configured workload set, not an always-on host.

| Component | Staging | Production | Purpose |
|-----------|---------|------------|---------|
| Flux CD | ✅ | ✅ | GitOps continuous delivery |
| Renovate | ❌ | ✅ | Automated dependency updates |
| cert-manager | ✅ | ✅ | TLS certificate management |
| Traefik | ✅ | ✅ | Ingress controller |
| MetalLB | ❌ | ✅ | Network load balancer |
| Longhorn | ❌ | ✅ | Distributed storage |
| CloudNative-PG | ✅ | ✅ | PostgreSQL operator |
| Barman Cloud Plugin | ✅ | ✅ | PostgreSQL backup and recovery integration |
| Kyverno | ✅ | ❌ | Admission policy engine |
| Reflector | ✅ | ✅ | Replicate selected Kubernetes resources |
| Reloader | ✅ | ✅ | Restart workloads after configuration changes |
| Authentik | ✅ | ✅ | Identity and single sign-on |
| Campfire chat and alert bridge | ❌ | ✅ | Group chat, bots, and alert delivery |
| Campfire scheduled jobs | ✅ | ✅ | Briefings, digests, and cluster checks; each cluster runs a different set |
| Cloudflare Tunnel | ❌ | ✅ | Publish selected services |
| Tailscale | ❌ | ✅ | Private network access |
| Commafeed | ✅ | ✅ | RSS feed reader |
| Confetti | ❌ | ✅ | Project and task tracking |
| Forgejo | ❌ | ✅ | Git hosting |
| Gatus | ✅ | ✅ | Endpoint monitoring |
| Glance | ✅ | ✅ | Dashboard |
| Glance | ✅ | ✅ | Application dashboard; production protected by Authentik |
| Immich | ❌ | ✅ | Photo and video management; its staging overlay is intentionally excluded |
| Linkding | ✅ | ✅ | Bookmark manager |
| Nightscout | ✅ | ✅ | CGM remote monitoring |
| ntfy | ❌ | ✅ | Notifications |
| pgAdmin | ✅ | ✅ | PostgreSQL administration |
| SearXNG | ✅ | ✅ | Metasearch |
| Speedtest | ❌ | ✅ | Network speed tests |
| Squirrel | ✅ | ✅ | Personal reading and media digest |
| Tandoor | ✅ | ✅ | Recipe manager |
| Restore drill | ❌ | ✅ | Scheduled database recovery verification |
| kube-prometheus-stack | ✅ | ✅ | Monitoring and observability |
| Loki + Alloy | ✅ | ✅ | Log aggregation and querying |

## Resource Usage

### Staging

The hosted target is k3d on the Proxmox VM. The local target is a one-node K3s guest on the workstation, started only for rehearsals. It uses 4 vCPUs, 10 GiB RAM and a sparse 100 GiB disk; shut it down when finished. Local staging has its own databases and does not copy hosted data. See [on-demand staging](../local-staging.md) for setup and limits.

### Production (Raspberry Pi CM5)

Per node:
- **CPU**: ARM64 processor
- **RAM**: 16GB
- **Storage**: 64GB eMMC

**Cluster Total**:
- **CPU**: 3 nodes
- **RAM**: 48GB
- **Storage**: 192GB (before Longhorn replication)

**Effective Storage** (with Longhorn 3-replica):
- ~64GB usable storage (3x replication)

Resource limits configured for low-power ARM processors:
- Conservative CPU/memory requests
- Allows multiple services per node
- Prevents resource exhaustion
