#!/usr/bin/env bash
# Called only from the isolated local bootstrap.
set -euo pipefail
umask 077
[[ $KUBECONFIG == "$PWD/.local/kubeconfig" ]]
kubectl get node homelab-staging >/dev/null
tls=.local/tls
mkdir -p "$tls"
if ! openssl x509 -in "$tls/server.crt" -noout -checkend 604800 >/dev/null 2>&1; then
  tmp=$(mktemp -d "$tls/tmp.XXXXXX")
  trap 'rm -rf "$tmp"' EXIT
  openssl req -new -x509 -newkey ec -pkeyopt ec_paramgen_curve:prime256v1 -nodes \
    -days 365 -subj '/CN=Homelab local staging' \
    -addext 'basicConstraints=critical,CA:TRUE,pathlen:0' \
    -addext 'keyUsage=critical,keyCertSign' \
    -addext 'subjectKeyIdentifier=hash' \
    -addext 'nameConstraints=critical,permitted;DNS:.staging.ronaldlokers.nl' \
    -keyout "$tmp/ca.key" -out "$tmp/ca.crt"
  openssl req -new -newkey ec -pkeyopt ec_paramgen_curve:prime256v1 -nodes \
    -subj '/CN=*.staging.ronaldlokers.nl' -keyout "$tmp/server.key" -out "$tmp/server.csr"
  openssl x509 -req -in "$tmp/server.csr" -CA "$tmp/ca.crt" -CAkey "$tmp/ca.key" \
    -days 364 -out "$tmp/server.crt" -extfile /dev/stdin <<'EXT'
basicConstraints=critical,CA:FALSE
subjectAltName=DNS:*.staging.ronaldlokers.nl
extendedKeyUsage=serverAuth
subjectKeyIdentifier=hash
authorityKeyIdentifier=keyid:always
keyUsage=critical,digitalSignature
EXT
  openssl verify -x509_strict -CAfile "$tmp/ca.crt" "$tmp/server.crt"
  mv "$tmp"/{ca.crt,server.key,server.crt} "$tls/"
fi
kubectl -n kube-system create secret tls wildcard-staging-ronaldlokers-nl-tls \
  --key="$tls/server.key" --cert="$tls/server.crt" --dry-run=client -o yaml |
  kubectl apply --server-side -f -
for ns in linkding tandoor campfire gatus; do
  kubectl create namespace "$ns" --dry-run=client -o yaml | kubectl apply -f -
  cat /etc/ssl/certs/ca-certificates.crt "$tls/ca.crt" |
    kubectl -n "$ns" create configmap staging-ca --from-file=ca.pem=/dev/stdin --dry-run=client -o yaml |
    kubectl apply --server-side -f -
done
