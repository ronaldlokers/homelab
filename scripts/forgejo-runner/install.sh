#!/usr/bin/env bash
# Installs or updates the Forgejo runner. Run inside the runner VM:
#   sudo ./install.sh
# The first run asks for the UUID and token Forgejo shows for a new runner.
# See docs/runbooks/forgejo-runner.md.
set -euo pipefail

# renovate: datasource=forgejo-releases depName=forgejo/runner registryUrl=https://code.forgejo.org
RUNNER_VERSION=13.3.0
SIGNING_KEY=EB114F5E6C0DC2BCDD183550A4B61A2DC5923710
CONFIG=/home/runner/runner-config.yml

[[ $EUID -eq 0 ]] || { echo "Run with sudo" >&2; exit 1; }

export DEBIAN_FRONTEND=noninteractive
# The first boot upgrades packages and holds the apt lock while it does.
cloud-init status --wait || true
apt-get update
apt-get install -y docker.io docker-buildx qemu-user-static binfmt-support gnupg qemu-guest-agent unattended-upgrades
systemctl start qemu-guest-agent

id runner >/dev/null 2>&1 || useradd --create-home runner
usermod -aG docker runner

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
url=https://code.forgejo.org/forgejo/runner/releases/download/v$RUNNER_VERSION/forgejo-runner-$RUNNER_VERSION-linux-amd64
curl -fsSL -o "$work/forgejo-runner" "$url"
curl -fsSL -o "$work/forgejo-runner.asc" "$url.asc"
export GNUPGHOME=$work
gpg --batch --quiet --keyserver hkps://keys.openpgp.org --recv-keys "$SIGNING_KEY"
gpg --batch --status-fd 1 --verify "$work/forgejo-runner.asc" "$work/forgejo-runner" |
  grep -q "VALIDSIG.*$SIGNING_KEY" || { echo "Bad signature on the runner download" >&2; exit 1; }
install -m 755 "$work/forgejo-runner" /usr/local/bin/forgejo-runner

if [[ ! -s $CONFIG ]]; then
  read -r -p "Runner UUID: " uuid
  read -r -s -p "Runner token: " token
  echo
  [[ -n $uuid && -n $token ]] || { echo "UUID and token are both needed" >&2; exit 1; }
  install -m 600 -o runner -g runner /dev/null "$CONFIG"
  cat >"$CONFIG" <<YAML
server:
  connections:
    forgejo:
      url: https://git.lokilabs.net/
      uuid: $uuid
      token: $token
runner:
  capacity: 1
  labels:
    - "ubuntu-latest:docker://ghcr.io/catthehacker/ubuntu:act-24.04"
container:
  privileged: false
  # Every job gets this VM's Docker socket, which is full control of the VM.
  docker_host: automount
YAML
fi

cat >/etc/systemd/system/forgejo-runner.service <<'UNIT'
[Unit]
Description=Forgejo Runner
Documentation=https://forgejo.org/docs/latest/admin/actions/
Requires=docker.service
After=docker.service

[Service]
ExecStart=/usr/local/bin/forgejo-runner daemon -c /home/runner/runner-config.yml
ExecReload=/bin/kill -s HUP $MAINPID
User=runner
WorkingDirectory=/home/runner
Restart=on-failure
TimeoutStopSec=infinity
RestartSec=10

[Install]
WantedBy=multi-user.target
UNIT

# Images and build cache would otherwise fill the disk.
cat >/etc/systemd/system/forgejo-runner-prune.service <<'UNIT'
[Unit]
Description=Remove unused Docker data older than a week

[Service]
Type=oneshot
ExecStart=/usr/bin/docker system prune --all --force --filter until=168h
UNIT
cat >/etc/systemd/system/forgejo-runner-prune.timer <<'UNIT'
[Unit]
Description=Weekly Docker cleanup

[Timer]
OnCalendar=weekly
Persistent=true

[Install]
WantedBy=timers.target
UNIT

systemctl daemon-reload
systemctl enable --now docker forgejo-runner-prune.timer
systemctl enable forgejo-runner
systemctl restart forgejo-runner
systemctl --no-pager status forgejo-runner
