# Moving authentik to login.lokilabs.net

authentik moves from `authentik.ronaldlokers.nl` to `login.lokilabs.net`, and apps
call it "lokilabs". Both names serve the same authentik until every app has moved.

authentik takes the issuer from the address a request came in on, so each app can
switch on its own, and switch back by reverting its commit.

## Before anything

A passkey only works on the name it was made on. Every person with an account
needs TOTP or static codes before they use the new name, or keeps signing in on
the old one until they have added a passkey there.

## 1. Add the new name

- [ ] Cloudflare: A record `login.lokilabs.net` to `10.0.40.100`, not proxied.
- [ ] Certificate, issuer zone, ingress host and brand title (this change).
- [ ] Check: `kubectl -n authentik get certificate login-lokilabs-net` is ready, and
      `https://login.lokilabs.net/` shows the sign-in page titled lokilabs.
- [ ] Add a passkey at `https://login.lokilabs.net`.

## 2. Move the apps

One commit per app.

- [ ] Confetti: `CONFETTI_OIDC_ISSUER`, `CONFETTI_OIDC_NAME=lokilabs`.
- [ ] Forgejo: add `/user/oauth2/lokilabs/callback` to the redirect URIs in the
      blueprint first. Then the discovery URL, and rename the existing source in
      place (`update-oauth --id`, matching the old or new name) so linked accounts
      stay.
- [ ] Grafana: the three URLs and `name`.
- [ ] Linkding: the four endpoints.
- [ ] Squirrel: issuer.
- [ ] glance and Traefik outpost: `authentik_host` and `authentik_host_browser`.
- [ ] Gatus: health URL.
- [ ] Immich: by hand, in its OAuth settings.
- [ ] Harbour (HRB-70): deploy with the new issuer and `HARBOUR_OIDC_NAME=lokilabs`.

Each app keeps its own wording around the name ("Sign in with lokilabs").

## 3. Remove the old name

After signing in to every app: drop the old host from the ingress, the old Forgejo
redirect URI, and check `git grep authentik.ronaldlokers.nl` is empty.
