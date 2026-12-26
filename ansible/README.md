# Node configuration

Host state for the three CM5 control plane nodes: packages, inotify limits,
persistent journald, the etcd bind mount from NVMe, and compressed etcd
snapshots uploaded to B2.

## Running it

```
cd ansible
ansible-playbook site.yml --check --diff   # what would change
ansible-playbook site.yml                  # change it
```

Idempotent, one node at a time.

## Not covered

**Installing k3s** — the flags differ per node and a rebuild follows
`docs/setup.md` first.

**Moving etcd data** — bind-mounting over a live etcd database hides it from
k3s. The play stops in that case and points at
`docs/runbooks/etcd-migrate-to-nvme.md`. It creates the mount on a fresh node.

**Restoring etcd** — see `docs/runbooks/etcd-s3-restore.md`. The S3 config
Secret is available while Kubernetes is running; restore from B2 needs the
S3 settings passed directly to K3s.

## Note

`/etc/sysctl.conf` is not read on these nodes: Debian's symlink into
`/etc/sysctl.d/99-sysctl.conf` is missing, so anything placed there never
applied. This role writes to `/etc/sysctl.d/` instead.
