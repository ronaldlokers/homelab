#!/usr/bin/env bash
set -euo pipefail
umask 077
cd "$(dirname "$0")/../terraform/staging/.local"
url=https://authentik.staging.ronaldlokers.nl
curl --noproxy '*' -fsS --max-time 10 --cacert tls/ca.crt --resolve authentik.staging.ronaldlokers.nl:443:127.0.0.1 \
  "$url/-/health/live/" >/dev/null
# Chromium shares NSS between profiles unless its home is isolated too.
export HOME="$PWD/browser"
export XDG_CONFIG_HOME="$HOME/.config" XDG_DATA_HOME="$HOME/.local/share" XDG_CACHE_HOME="$HOME/.cache"
db="$XDG_DATA_HOME/pki/nssdb"
mkdir -p "$db"
if [[ ! -f $db/cert9.db ]]; then
  certutil -N -d "sql:$db" --empty-password
fi
if ! certutil -L -d "sql:$db" -n staging -r 2>/dev/null | cmp -s - <(openssl x509 -in tls/ca.crt -outform DER); then
  if certutil -L -d "sql:$db" -n staging >/dev/null 2>&1; then
    certutil -D -d "sql:$db" -n staging
  fi
  certutil -A -d "sql:$db" -n staging -t 'C,,' -i tls/ca.crt
fi
exec chromium --user-data-dir="$HOME/profile" --no-first-run --no-default-browser-check \
  --host-resolver-rules='MAP *.staging.ronaldlokers.nl 127.0.0.1' "$url"
