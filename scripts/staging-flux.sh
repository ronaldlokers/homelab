#!/usr/bin/env bash
# Called from terraform/staging with an isolated kubeconfig.
set -euo pipefail
[[ $KUBECONFIG == "$PWD/.local/kubeconfig" && -s $KUBECONFIG ]]
ip=10.0.2.15
[[ $(kubectl config view --minify -o jsonpath='{.clusters[0].cluster.server}') == "https://127.0.0.1:16443" ]]
kubectl get node homelab-staging >/dev/null
branch=${STAGING_BRANCH:-main}
repo=https://github.com/ronaldlokers/homelab
commit=$(git ls-remote --exit-code "$repo" "refs/heads/$branch" | cut -f1)
[[ $commit =~ ^[0-9a-f]{40}$ ]]
cluster=../../clusters/staging
kubectl apply --server-side -f "$cluster/flux-system/gotk-components.yaml"
kubectl wait --for=condition=Established crd/kustomizations.kustomize.toolkit.fluxcd.io --timeout=90s
# Infrastructure policies target these namespaces before apps can reconcile.
for ns in gatus homepage monitoring nightscout; do
  kubectl create namespace "$ns" --dry-run=client -o yaml | kubectl apply -f -
done
# Barman includes Certificates in the same Flux bundle that installs their CRDs.
if ! kubectl get crd certificates.cert-manager.io >/dev/null 2>&1; then
  kubectl apply -k ../../infrastructure/controllers/staging/cert-manager
fi
keyfile=${SOPS_AGE_KEY_FILE:-$HOME/.config/sops/age/keys.txt}
grep -A1 '^# staging' "$keyfile" | grep '^AGE-SECRET-KEY-' |
  kubectl -n flux-system create secret generic sops-age --from-file=age.agekey=/dev/stdin --dry-run=client -o yaml |
  kubectl apply --server-side -f -
controller=https://github.com/rancher/system-upgrade-controller/releases/download/v0.21.1
kubectl apply -f "$controller/crd.yaml" -f "$controller/system-upgrade-controller.yaml"
../../scripts/staging-tls.sh
# Resolve staging hostnames inside this VM only.
kubectl -n kube-system create configmap coredns-custom \
  --from-literal="staging.override=template IN A staging.ronaldlokers.nl {
    answer \"{{ .Name }} 30 IN A $ip\"
  }
  template IN AAAA staging.ronaldlokers.nl {
    rcode NOERROR
  }" --dry-run=client -o yaml | kubectl apply -f -
# Keep the hosted root sync out of this cluster. Pin a reviewed commit until next up.
flux create source git flux-system --url="$repo" --branch="$branch" --commit="$commit" --export |
  kubectl apply -f -
yq '(. | select(.metadata.name == "infrastructure-configs").spec.patches) = load("config-patches.yaml") |
    (. | select(.metadata.name == "monitoring-controllers").spec.patches) = load("monitoring-patches.yaml") |
    (. | select(.metadata.name == "apps").spec.patches) = load("app-patches.yaml")' \
    "$cluster"/{infrastructure,apps,monitoring}.yaml |
  sed "s/VM_IP/$ip/g" | kubectl apply -f -
kubectl -n database wait --for=create secret/nightscout-cluster-app --timeout=15m
kubectl -n database get secret nightscout-cluster-app -o json |
  jq -e 'select(.data.password) | {
    apiVersion:"v1", kind:"Secret",
    metadata:{name:"ferretdb-url-secret", namespace:"nightscout"},
    data:{FERRETDB_POSTGRESQL_URL:
      ("postgres://app:\(.data.password | @base64d | @uri)@nightscout-cluster-rw.database.svc.cluster.local:5432/postgres" | @base64)}
  }' | kubectl apply --server-side -f -
echo "Staging on 127.0.0.1:18443, $branch @ $commit. Run mise run staging:status to follow reconciliation."
