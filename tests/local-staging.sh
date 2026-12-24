#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
for item in config:infrastructure/configs app:apps monitoring:monitoring/controllers; do
  kubectl kustomize "${item#*:}/staging" > "$tmp/all.yaml"
  {
    echo 'resources: [all.yaml]'
    yq '{"patches": .}' "terraform/staging/${item%:*}-patches.yaml" | sed 's/VM_IP/192.168.122.5/g'
  } > "$tmp/kustomization.yaml"
  kubectl kustomize "$tmp" | yq -o=json -I=0 > "$tmp/${item%:*}.json"
done
jq -se '
  ([.[] | select(.kind=="Cluster" and .spec.bootstrap.initdb)] | length)==2 and
  any(.[]; .kind=="TLSStore" and .spec.defaultCertificate.secretName=="wildcard-staging-ronaldlokers-nl-tls") and
  ([.[] | select(.kind=="Deployment" and
    any(.spec.template.spec.containers[0].volumeMounts[]?; .name=="staging-ca" and .readOnly))
    | .metadata.name] | sort)==["gatus","linkding","squirrel","tandoor"] and
  any(.[]; .metadata.name=="loki" and .kind=="HelmRelease" and
      .spec.values.minio.enabled==false and .spec.values.loki.storage.type=="filesystem") and
  all(.[];
    (.kind | test("^(ObjectStore|ScheduledBackup|ClusterIssuer|Certificate|Alert|Provider)$") | not) and
    (.metadata.name!="cloudflare-api-token" and .metadata.name!="b2-credentials" and .metadata.name!="ferretdb-url-secret") and
    (.kind!="Cluster" or (.spec.plugins==null and .spec.backup==null and .spec.externalClusters==null)) and
    (.kind!="CronJob" or .spec.suspend==true) and
    (.kind!="NetworkPolicy" or (.spec | tostring | contains("10.0.40.52/32") | not))
  )' "$tmp/config.json" "$tmp/app.json" "$tmp/monitoring.json"
