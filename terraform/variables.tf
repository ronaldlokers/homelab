variable "account_id" {
  description = "Cloudflare account that owns the tunnel"
  type        = string
  default     = "143df83f62a2529c370203066c03d61b"
}

variable "zone_id" {
  description = "Zone id for ronaldlokers.nl"
  type        = string
  default     = "fe2c1f71db3d91a712fe90eb2b5415a8"
}

variable "lokilabs_net_zone_id" {
  description = "Zone id for lokilabs.net"
  type        = string
  default     = "9fdbd1cf687e5a988043b99380ee53a7"
}
