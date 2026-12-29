# Cloudflare

Tunnel ingress, DNS records and `always_use_https` for `ronaldlokers.nl` (#308).

## Running it

```
mise trust          # once
pass-cli login      # if there is no session
cd terraform
terraform plan
terraform apply
```

`mise.toml` here loads the credentials from the `Dotfiles` vault in Proton Pass, each
in the password field of a login item:

| Item | What it is |
|---|---|
| `homelab terraform cloudflare token` | DNS edit, zone settings edit, tunnel edit. The same token the cluster uses for certificates |
| `homelab terraform b2 key id` | B2 key restricted to the state bucket |
| `homelab terraform b2 application key` | its secret |

## State

Backblaze B2 over its S3 API. The `skip_*` flags in `main.tf` are required —
`skip_s3_checksum` in particular, or every write fails.

**No locking**: B2 has no DynamoDB equivalent. Acceptable with one operator.

## Scope

TXT records are excluded; other services issue them.
