# Forgejo Actions runner

## Intent

Harbour lives on our own Forgejo and needs a container image before it can be
deployed. A self-hosted runner tests and builds it without sending the code
elsewhere.

## Goals

- Forgejo Actions works for repositories on git.lokilabs.net.
- Normal workflows run, including jobs with service containers (PostgreSQL).
- Jobs can build arm64 images and push them to the Forgejo registry.

Not goals: more than one job at a time, autoscaling, building for other
people's code.

## Approaches

| Option | Trade-off |
| --- | --- |
| **Separate VM with Docker (chosen)** | Normal workflows, away from the production nodes. One more machine to patch. |
| Rootless BuildKit in the k3s cluster | All in GitOps, but no job or service containers, and relaxed seccomp/AppArmor. |
| Docker-in-Docker in the k3s cluster | Normal workflows, but a privileged container on a production node. |
| Build by hand on a laptop | No infrastructure, but no automation. |

The VM was first planned on TrueNAS, which has too little free memory (7.5 GB
in total). It runs on `hightower` (Proxmox, i3-7100U, 16 GB) instead, after
shutting down the hosted staging VM. Staging is now run on demand on a laptop
(see [local staging](../../local-staging.md)).

## Design

- **VM:** `forgejo-runner`, Ubuntu 24.04 cloud image, 4 vCPUs, 6 GB memory,
  60 GB disk on `vmdata`, starts at boot. Created by a script in this repository
  that is run in the Proxmox shell, configured with cloud-init.
- **Runner:** Docker and a version-pinned `forgejo-runner` as a service,
  capacity 1, no privileged containers, unattended security updates.
- **Image builds:** release jobs get the VM's Docker socket. That is full control
  of the VM, accepted because only our own code runs on it.
- **Network:** the Proxmox firewall on the VM allows the internet, DNS and
  `git.lokilabs.net` (10.0.40.100:443) and blocks the rest of the home network.
  Without this rule the VM could reach production like any other host.
- **Forgejo:** Actions is turned on in the homelab manifests. The registration
  token is copied into the VM by hand and is not stored in Git.

## Consequences

- `hightower` has two real cores shared with Home Assistant, so builds are slow.
- Hosted staging is off. Removing it from the repository (DNS record,
  `10.0.40.52` rules, Gatus checks, documentation) and deleting the VM is
  separate, later work.

## Left to the plan

- Runner and Docker versions, and how Renovate tracks the runner version.
- Exact firewall rules and how they are applied.
- Harbour's test and release workflows belong to the Harbour deployment.
