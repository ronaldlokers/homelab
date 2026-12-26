# Restore the K3s Datastore from B2

K3s writes compressed etcd snapshots to the B2 bucket
`homelab-postgres-backups`, under `production-k3s-etcd/`. The matching
`ETCDSnapshotFile` objects show both the local and S3 locations while the
cluster API is available.

## Before restoring

1. Choose the newest snapshot whose creation time is before the incident.
   Record its **snapshot filename** from `kubectl get etcdsnapshotfile -o wide`.
2. Make sure the K3s server token from the snapshot era is available. The
   snapshot's embedded cluster bootstrap data is encrypted with this token.
   It is stored in the `Agents` Proton Pass vault as **Production K3s server
   token**.
3. Check out this repo and ensure the production age key is available to SOPS.
   `infrastructure/configs/production/k3s-etcd-s3-config-secret.yaml` holds the
   B2 credentials and bucket settings. The Kubernetes Secret alone is not
   enough: K3s cannot read it during restore because the API server is down.

## Restore

Follow the [K3s multi-server snapshot restore procedure](https://docs.k3s.io/cli/etcd-snapshot#snapshot-restore-steps).
Stop K3s on all three servers, then restore on one server with
`--cluster-reset --cluster-reset-restore-path=<snapshot-filename>`. Because the
snapshot is in S3, pass `--etcd-s3` and the S3 endpoint, bucket, folder, region,
access key, and secret key from the encrypted config above. Do not pass
`--etcd-s3-config-secret` during this step.

After K3s reports that the reset is complete, start it on the restored server.
Remove the old database directory from the other two servers as directed by
the K3s procedure, then start them so they rejoin the restored cluster.

## Verify

Wait for all three nodes to become `Ready`, confirm etcd health, and check that
the expected workloads and Flux reconciliations return. Keep the S3 snapshot
and the matching server token available until recovery has been verified.

Do not run `--cluster-reset` on more than one node. It resets cluster
membership and is highly disruptive.
