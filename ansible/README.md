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

## Upgrading K3s

The production servers use `upgrade-k3s.yml`, one node at a time. The playbook
only accepts the versions rehearsed on local staging and stops if the target
would skip a minor. Take and verify an on-demand B2 etcd snapshot before each
minor step, then run one pinned version per play:

```
cd ansible
ansible-playbook upgrade-k3s.yml --check -e k3s_target_version=v1.34.13+k3s1
ansible-playbook upgrade-k3s.yml -e k3s_target_version=v1.34.13+k3s1
```

Confirm Flux and the workloads are healthy before repeating for `v1.35.12+k3s1`
and `v1.36.8+k3s1`. The playbook preserves each node's server/join arguments,
waits for the upgraded node to return Ready on the target version, and confirms
the API is ready before proceeding.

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
