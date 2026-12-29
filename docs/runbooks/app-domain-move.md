# Moving apps to lokilabs.net

Every app moves from `<name>.ronaldlokers.nl` (Forgejo: `git.lokilabs.nl`) to
`<name>.lokilabs.net`. `*.lokilabs.net` already resolves to the cluster.

Campfire and its alert bridge stay where they are: Harbour will replace Campfire.
Staging stays. authentik moved already, see `authentik-domain-move.md`.

## 1. Remove ntfy

- [ ] Merge, then `terraform apply`. The plan should remove only the ntfy record
      and its tunnel rule. Confetti's rule is added to Terraform to match what the
      dashboard has; if the plan changes its service address, stop and compare.

## 2. Add the new names

- [ ] A `*.lokilabs.net` certificate, every app answering on both names, both
      return addresses in authentik.
- [ ] Confetti: a tunnel rule and a record for `confetti.lokilabs.net`.
- [ ] Harbour's authentik client: `harbour.lokilabs.net` only, it is not deployed.

Apps that accept one main address (Forgejo, Grafana, Confetti, Squirrel and
others) switch to the new one here; the old name only keeps loading.

## 3. Check by hand

- [ ] Sign in to each app.
- [ ] Nightscout: point the glucose uploader and everything that reads from it at
      the new address, and see fresh readings arrive.
- [ ] Immich and Home Assistant phone apps: change the server address.
- [ ] Git remotes: `git.lokilabs.net`.
- [ ] Confetti: reconnect Claude and other API clients.
- [ ] Anything with its own passkeys: add one on the new name.

## 4. Remove the old names
