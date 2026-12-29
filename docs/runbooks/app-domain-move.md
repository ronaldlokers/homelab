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

- [ ] Open and sign in to each app on its lokilabs.net name.
- [ ] Nightscout: point the glucose uploader and everything that reads from it at
      the new address, and see fresh readings arrive.
- [ ] Immich and Home Assistant phone apps: change the server address.
- [ ] Home Assistant: change its external address in Settings, Network.
- [ ] Whatever posts to Squirrel's `/hooks/home`: new address.
- [ ] Squirrel on the phone: reinstall it from the new name and allow
      notifications again.
- [ ] Git remotes: `git.lokilabs.net`.
- [ ] Confetti: reconnect Claude and other API clients.
- [ ] Anything with its own passkeys (Forgejo, for one): add one on the new name.

## 4. Remove the old names

- Old hosts in ingresses and the Traefik dashboard route, old return addresses.
- authentik: mark the `glance-production` and `traefik-production` providers and
  applications `state: absent`.
- Gatus checks, and Forgejo's own certificate for `git.lokilabs.nl` once nothing
  uses that name (the staging Gatus checks it too).
- Terraform: the `confetti.ronaldlokers.nl` tunnel rule, and delete its record.
- Longhorn: move the chart's ingress to the new name and drop the extra one.

`*.ronaldlokers.nl` itself stays, for Campfire and staging.
