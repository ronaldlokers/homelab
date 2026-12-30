# Moving apps to lokilabs.net

Every app moves from `<name>.ronaldlokers.nl` (Forgejo: `git.lokilabs.nl`) to
`<name>.lokilabs.net`. `*.lokilabs.net` already resolves to the cluster.

Campfire and its alert bridge stay where they are: Harbour will replace Campfire.
Staging stays. authentik moved already, see `authentik-domain-move.md`.

## 1. Remove ntfy

Done.

## 2. Add the new names

Every app answers on both names. The `*.ronaldlokers.nl` certificate gains
`*.lokilabs.net`, authentik accepts both return addresses, and Glance and Traefik
get a second authentik provider each, because forward auth takes one address.

These now treat the new name as their own: Confetti, Forgejo, Grafana, Immich
(share links), Searxng and Squirrel. Signing in to them on the old name may fail.

After merging:

- [ ] `cd terraform && terraform plan && terraform apply`: two additions (the
      `confetti.lokilabs.net` record and plain-http redirect) and one tunnel change.
- [ ] `kubectl --context=production -n immich rollout restart deploy/immich-server`,
      which reads its config file only at start.

## 3. Check by hand

Done.

## 4. Remove the old names

Done. The old hosts, return addresses, authentik providers, Gatus checks and
Forgejo's `git.lokilabs.nl` certificate are gone.

After merging:

- [ ] `cd terraform && terraform apply`: one tunnel change.
- [ ] Delete the `confetti.ronaldlokers.nl` record, which was made by hand.

`*.ronaldlokers.nl` itself stays, for Campfire and staging. TrueNAS keeps `truenas.ronaldlokers.nl` for Immich NFS and direct access. The new `nas.lokilabs.net` record points to the same NAS, outside the cluster.

## Staging

Moved in one step: `*.staging.ronaldlokers.nl` became `*.staging.lokilabs.net`.

After merging:

- [ ] `cd terraform && terraform apply`: the old staging record is removed and the new one imported.
- [ ] For local staging, reinstall the unit: `sudo install -m 644 terraform/staging/routing/homelab-staging.{path,service} /etc/systemd/system/ && sudo systemctl daemon-reload`. Its certificates are made anew on the next start.
