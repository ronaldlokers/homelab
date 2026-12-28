# authentik on login.lokilabs.net

authentik moved from `authentik.ronaldlokers.nl` to `login.lokilabs.net` in December
2026, and apps call it "lokilabs". The old name is no longer served.

- A passkey only works on the name it was made on. Anyone who had one on the old
  name signs in with TOTP or a static code and adds a new passkey.
- authentik takes the issuer from the address a request came in on, so every app
  has to use `https://login.lokilabs.net`.
- Immich reads its settings at start: restart `immich-server` after changing them.
