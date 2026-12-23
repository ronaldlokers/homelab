# On-demand staging

The local target runs one Ubuntu 24.04 KVM guest with 4 vCPUs, 10 GiB RAM and
a sparse 100 GiB disk. Free enough memory before booting. K3s starts at the
production baseline v1.33.6+k3s1 for upgrade rehearsals. Treat this old release
as isolated test infrastructure. Guest state lives on this machine.

## Host preparation

Install the repository tools with mise. On Arch install libvirt, qemu-system-x86,
qemu-img, cdrtools and libxslt. Start libvirtd and verify
`virsh -c qemu:///system list` works as your user. The system connection
needs a default directory pool. If the pool is missing,
run `virsh -c qemu:///system pool-define-as default dir --target /var/lib/libvirt/images`.
The up task starts the pool as needed. QEMU forwards SSH, Kubernetes and HTTPS
on localhost ports 12222, 16443 and 18443. Leave these ports available.

Use one checkout for the lifetime of the VM. Terraform state, the guest SSH
key and kubeconfig are local and ignored by Git. Keep the staging age key
under its own `# staging` heading as described in [setup](setup.md).

## Automatic workstation routing

On this Arch workstation with systemd-resolved, install the two units once.
They require dnsmasq, socat, an unused staging-dns link name, 192.0.2.53/32
and a free TCP port 443 on loopback. From the repository root run

```sh
sudo install -m 644 terraform/staging/routing/homelab-staging.{path,service} /etc/systemd/system/
sudo systemctl daemon-reload
sudo systemctl enable --now homelab-staging.path
```

The path unit watches the VM's libvirt PID file. While the VM runs, a
temporary interface routes only staging.ronaldlokers.nl and its subdomains
to a local DNS server. HTTPS on 127.0.0.1:443 forwards to port 18443.
Check with `resolvectl query authentik.staging.ronaldlokers.nl`. Browsers
using their own DNS or cached answers may still reach hosted staging.
Use a separate browser profile to avoid sharing cookies across environments.
When the VM stops the normal DNS answer returns. To uninstall, run

```sh
sudo systemctl disable --now homelab-staging.path
sudo systemctl stop homelab-staging.service
sudo rm /etc/systemd/system/homelab-staging.{path,service}
sudo systemctl daemon-reload
```

## Testing

```sh
mise run staging:up
mise run staging:status
STAGING_BRANCH=your-reviewed-branch mise run staging:up
mise run staging:down
```

Each up resolves the requested branch of this repository to a commit.
The default is main. Only run trusted changes since Flux has access to
staging secrets. The task returns while Flux reconciles. Check that the four
Kustomizations become ready and inspect the workload rollouts before promotion.

For a local shell use `export KUBECONFIG="$PWD/terraform/staging/.local/kubeconfig"`.
Check `kubectl get nodes` for homelab-staging. No global kubeconfig is modified.
For an ingress smoke test run
`curl -k --connect-to ::127.0.0.1:18443 https://authentik.staging.ronaldlokers.nl/-/health/live/` without credentials.
Local ingress uses the default Traefik certificate. Browser trust and OIDC
callbacks still need certificate setup. Public DNS stays on Proxmox.

Local databases start empty. Loki uses the guest filesystem because the hosted MinIO image failed a fresh pull. Backups, external certificate issuance, Flux
notifications and application CronJobs are excluded or suspended. No hosted
PVCs are copied. The System Upgrade Controller is installed without an active
plan. Apply a reviewed, version-pinned server Plan to the local context to
test one minor upgrade at a time. Expect downtime on this one-node cluster.

Down preserves the guest disk, including the installed K3s version. To reset
the baseline, use `mise run staging:destroy` and confirm the Terraform plan.
This permanently deletes the guest and local application data. The verified
Ubuntu download remains cached. The hosted staging cluster is independent.
