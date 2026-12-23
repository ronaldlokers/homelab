#!/usr/bin/env bash
set -euo pipefail
umask 077
cd "$(dirname "$0")/../terraform/staging"
export LIBVIRT_DEFAULT_URI=qemu:///system LC_ALL=C
vm=homelab-staging
export KUBECONFIG="$PWD/.local/kubeconfig"
mkdir -p .local
if virsh dominfo "$vm" >/dev/null 2>&1 && [[ ! -s terraform.tfstate || ! -s .local/id ]]; then
  echo "Use the checkout that owns $vm and its Terraform state." >&2
  exit 1
fi

case "$1" in
  down)
    if [[ $(virsh domstate "$vm") == "shut off" ]]; then exit 0; fi
    virsh shutdown "$vm"
    # shellcheck disable=SC2016
    timeout 180 bash -c 'until [[ $(virsh domstate "$1") == "shut off" ]]; do sleep 2; done' _ "$vm"
    rm -f "$KUBECONFIG"
    exit ;;
  status)
    virsh domstate "$vm"
    [[ $(virsh domstate "$vm") == running ]] || exit 0
    [[ -s $KUBECONFIG ]] || { echo "Bootstrap pending"; exit 1; }
    kubectl get nodes
    flux get kustomizations
    kubectl get pods -A --field-selector=status.phase!=Succeeded |
      awk 'NR==1 || $4!="Running" || (split($3,ready,"/") && ready[1]!=ready[2])'
    exit ;;
  destroy)
    terraform init -input=false
    [[ -s terraform.tfstate ]] || exit 1
    terraform destroy -var "ssh_public_key=$(cat .local/id.pub)"
    rm -f "$KUBECONFIG" .local/known_hosts .local/id .local/id.pub
    exit ;;
  up) ;;
  *) exit 2 ;;
esac

virsh pool-list --name | grep -qx default || virsh pool-start default
if ! virsh dominfo "$vm" >/dev/null 2>&1; then
  terraform init -input=false
  [[ -f .local/id ]] || ssh-keygen -q -t ed25519 -N '' -f .local/id
  if [[ ! -f .local/noble.img ]]; then
    curl -fLSs https://cloud-images.ubuntu.com/noble/20261215/noble-server-cloudimg-amd64.img -o .local/download
    mv .local/download .local/noble.img
  fi
  echo '8b30889c4dd7210ebb9a875fb57ea0a678064afcbeea2c73fc921352dacf8757  .local/noble.img' | sha256sum -c
  terraform plan -var "ssh_public_key=$(cat .local/id.pub)" -out=.local/plan
  terraform show -json .local/plan | jq -e 'all(.resource_changes[].change.actions[]; . != "delete")' >/dev/null
  terraform apply .local/plan
fi
[[ $(virsh domstate "$vm") == running ]] || virsh start "$vm"
guest=(ssh -i .local/id -o IdentitiesOnly=yes -o BatchMode=yes -o ConnectTimeout=5
  -o StrictHostKeyChecking=accept-new -o UserKnownHostsFile=.local/known_hosts -p 12222 ubuntu@127.0.0.1)
timeout 300 bash -c 'until "$@" true; do sleep 3; done' _ "${guest[@]}"
timeout 600 "${guest[@]}" 'sudo cloud-init status --wait || exit 1; until sudo systemctl is-active --quiet k3s; do sleep 2; done'
"${guest[@]}" sudo cat /etc/rancher/k3s/k3s.yaml | sed 's/127.0.0.1:6443/127.0.0.1:16443/' > "$KUBECONFIG"
kubectl wait --for=condition=Ready node/homelab-staging --timeout=180s
../../scripts/staging-flux.sh
