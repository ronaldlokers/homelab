# On-demand staging

The local target runs one Ubuntu 24.04 KVM guest with 4 vCPUs, 10 GiB RAM and
a sparse 100 GiB disk. Free enough memory before booting. K3s starts at the
production baseline v1.36.8+k3s1 for upgrade rehearsals. Update this pin when
the production K3s baseline changes. Guest state lives on this machine.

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
Use the dedicated browser below to keep login cookies separate.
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
## Local sign-in

Install Chromium, OpenSSL and NSS (including certutil). Once Authentik is
ready, run `mise run staging:browser` in the same checkout. The task starts
Chromium with a separate home and profile. It pins staging hostnames to
loopback and trusts the staging CA in that profile's own NSS database.
The regular browser and system trust store are unchanged. Close this browser
before shutting down the VM. Public DNS stays on Proxmox.

Authentik users and permissions are separate from hosted staging; they are not
copied into this guest. On a fresh local database, set the bootstrap admin's
password from the guest's isolated kubeconfig, then sign in and create or update
the local account you intend to use. The blueprint-created `ronaldlokers`
account is only for Glance and has no password or admin rights. If reusing a
hosted identity, set its password locally from your password manager and grant
only the local permissions it needs. Keep passwords out of Git.

```sh
kubectl --kubeconfig terraform/staging/.local/kubeconfig -n authentik exec -it deploy/authentik-server -- ak changepassword akadmin
```

After setting the bootstrap password, sign in as `akadmin` and create or update
the local user. Local identities have different IDs from hosted staging.
Add the user to `squirrel-users` when testing Squirrel. Linkding offers
**Login with OIDC**. Tandoor requires its own first admin at
`https://tandoor.staging.ronaldlokers.nl/setup/` before OIDC.

The local CA signing key is discarded after issuance. The guest serves a
wildcard certificate for one year, replaced on startup in its last week.
Restart the dedicated browser after rotation. To check TLS from a terminal run

```sh
curl --cacert terraform/staging/.local/tls/ca.crt https://authentik.staging.ronaldlokers.nl/-/health/live/
```

## Data and upgrades

Local databases start empty. Loki uses the guest filesystem because the hosted MinIO image failed a fresh pull. Backups, external certificate issuance, Flux
notifications and application CronJobs are excluded or suspended. No hosted
PVCs are copied. The System Upgrade Controller is installed without an active
plan. Apply a reviewed, version-pinned server Plan to the local context to
test one minor upgrade at a time. Expect downtime on this one-node cluster.

Down preserves the guest disk, including the installed K3s version. To reset
the baseline, use `mise run staging:destroy` and confirm the Terraform plan.
This permanently deletes the guest and local application data. The verified
Ubuntu download remains cached. The hosted staging cluster is independent.
