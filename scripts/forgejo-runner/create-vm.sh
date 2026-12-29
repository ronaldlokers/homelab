#!/usr/bin/env bash
# Creates the Forgejo Actions runner VM. Run as root on the Proxmox host:
#   SSH_KEY="ssh-ed25519 AAAA..." ./create-vm.sh
# See docs/runbooks/forgejo-runner.md.
set -euo pipefail

VMID=${VMID:-110}
SSH_KEY=${SSH_KEY:-}
IMAGE_URL=https://cloud-images.ubuntu.com/noble/current
IMAGE_NAME=noble-server-cloudimg-amd64.img
IMAGE_DIR=${IMAGE_DIR:-/var/lib/vz/template/iso}
FIREWALL_DIR=${FIREWALL_DIR:-/etc/pve/firewall}
HOST_FW=${HOST_FW:-/etc/pve/local/host.fw}

# The datacenter firewall has to be on for the VM's rules to apply. It accepts
# everything, so what reaches the host and the other VMs stays the same (Proxmox
# does start dropping invalid conntrack packets).
CLUSTER_FW='[OPTIONS]
enable: 1
policy_in: ACCEPT
policy_out: ACCEPT'

# git.lokilabs.net is 10.0.40.100, which also serves the other production apps:
# a job can reach those. The router (10.0.40.1) is the DNS server DHCP hands out.
# Nothing else on the home network is reachable.
VM_FW='[OPTIONS]
enable: 1
dhcp: 1
ndp: 1
policy_in: DROP
policy_out: ACCEPT

[RULES]
IN SSH(ACCEPT) -source 10.0.0.0/8
OUT ACCEPT -dest 10.0.40.1/32 -p udp -dport 53
OUT ACCEPT -dest 10.0.40.1/32 -p tcp -dport 53
OUT ACCEPT -dest 10.0.40.100/32 -p tcp -dport 443
OUT DROP -dest 10.0.0.0/8
OUT DROP -dest 172.16.0.0/12
OUT DROP -dest 192.168.0.0/16
OUT DROP -dest 100.64.0.0/10
OUT DROP -dest 169.254.0.0/16
OUT DROP -dest 224.0.0.0/4
OUT DROP -dest fc00::/7
OUT DROP -dest fe80::/10'

die() {
  echo "$*" >&2
  exit 1
}

command -v qm >/dev/null || die "qm not found: run this on the Proxmox host"
[[ -n $SSH_KEY ]] || die "Set SSH_KEY to your public key line"
! qm status "$VMID" >/dev/null 2>&1 || die "VM $VMID already exists, set VMID to a free number"

cluster_fw="$FIREWALL_DIR/cluster.fw"
if [[ -e $cluster_fw && $(<"$cluster_fw") != "$CLUSTER_FW" ]]; then
  cat "$cluster_fw" >&2
  die "$cluster_fw already has other settings, merge them by hand"
fi
# Rules written earlier for the host or other VMs would start applying once the
# datacenter firewall is switched on.
[[ -e $cluster_fw || ! -s $HOST_FW ]] || die "$HOST_FW would become active, check it first"
for fw in "$FIREWALL_DIR"/[0-9]*.fw; do
  [[ -e $fw && $fw != "$FIREWALL_DIR/$VMID.fw" ]] || continue
  ! grep -qE '^enable:[[:space:]]*1' "$fw" || die "$fw would become active, check it first"
done

mkdir -p "$IMAGE_DIR"
wget -q --show-progress -O "$IMAGE_DIR/$IMAGE_NAME" "$IMAGE_URL/$IMAGE_NAME"
wget -q -O "$IMAGE_DIR/$IMAGE_NAME.sha256sums" "$IMAGE_URL/SHA256SUMS"
(cd "$IMAGE_DIR" && grep -E " \*?$IMAGE_NAME\$" "$IMAGE_NAME.sha256sums" | sha256sum -c -)

keyfile=$(mktemp)
trap 'rm -f "$keyfile"' EXIT
printf '%s\n' "$SSH_KEY" >"$keyfile"

# Written first, so a failure below never leaves an unrestricted VM.
mkdir -p "$FIREWALL_DIR"
printf '%s\n' "$CLUSTER_FW" >"$cluster_fw"
printf '%s\n' "$VM_FW" >"$FIREWALL_DIR/$VMID.fw"

qm create "$VMID" --name forgejo-runner --ostype l26 \
  --cores 4 --cpu host --memory 6144 --balloon 0 \
  --net0 virtio,bridge=vmbr0,firewall=1 \
  --scsihw virtio-scsi-single --serial0 socket --agent enabled=1 --onboot 1
qm set "$VMID" --scsi0 "vmdata:0,import-from=$IMAGE_DIR/$IMAGE_NAME,discard=on"
qm disk resize "$VMID" scsi0 60G
qm set "$VMID" --ide2 vmdata:cloudinit --boot order=scsi0 \
  --ciuser runner-admin --sshkeys "$keyfile" \
  --ipconfig0 ip=dhcp

qm start "$VMID"
mac=$(qm config "$VMID" | sed -n 's/^net0: virtio=\([^,]*\),.*/\1/p')
cat <<DONE
VM $VMID is starting. To find its address, watch it boot and look for the
"ci-info" network table (leave with Ctrl-O):
  qm terminal $VMID
If the table has already passed, find MAC $mac in your router's DHCP leases.
Then: ssh runner-admin@<address>
DONE
