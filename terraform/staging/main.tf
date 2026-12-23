terraform {
  required_providers {
    libvirt = {
      source  = "dmacvicar/libvirt"
      version = "0.8.3"
    }
  }
}

provider "libvirt" {
  uri = "qemu:///system"
}

variable "ssh_public_key" {
  type = string
}

resource "libvirt_volume" "ubuntu" {
  name   = "homelab-staging-noble.img"
  pool   = "default"
  format = "qcow2"
  source = abspath(".local/noble.img")
}

resource "libvirt_volume" "root" {
  name           = "homelab-staging.qcow2"
  pool           = "default"
  base_volume_id = libvirt_volume.ubuntu.id
  size           = 100 * 1024 * 1024 * 1024
}

resource "libvirt_cloudinit_disk" "seed" {
  name      = "homelab-staging-init.iso"
  pool      = "default"
  user_data = <<-YAML
    #cloud-config
    hostname: homelab-staging
    ssh_authorized_keys:
      - ${var.ssh_public_key}
    runcmd:
      - curl -fsSL https://get.k3s.io -o /run/install-k3s
      - INSTALL_K3S_VERSION=v1.33.6+k3s1 sh /run/install-k3s server
  YAML
}

resource "libvirt_domain" "staging" {
  name      = "homelab-staging"
  memory    = 10240
  vcpu      = 4
  autostart = false
  cloudinit = libvirt_cloudinit_disk.seed.id
  cpu {
    mode = "host-passthrough"
  }
  disk {
    volume_id = libvirt_volume.root.id
  }
  # Localhost forwards avoid host firewall changes and expose no LAN services.
  xml {
    xslt = <<-XSL
      <xsl:stylesheet version="1.0" xmlns:qemu="http://libvirt.org/schemas/domain/qemu/1.0" xmlns:xsl="http://www.w3.org/1999/XSL/Transform">
        <xsl:template match="@*|node()">
          <xsl:copy><xsl:apply-templates select="@*|node()"/></xsl:copy>
        </xsl:template>
        <xsl:template match="/domain">
          <domain>
            <xsl:apply-templates select="@*|node()"/>
            <qemu:commandline>
              <qemu:arg value="-netdev"/>
              <qemu:arg value="user,id=staging,hostfwd=tcp:127.0.0.1:12222-:22,hostfwd=tcp:127.0.0.1:16443-:6443,hostfwd=tcp:127.0.0.1:18443-:443"/>
              <qemu:arg value="-device"/>
              <qemu:arg value="virtio-net-pci,netdev=staging,addr=0x10"/>
            </qemu:commandline>
          </domain>
        </xsl:template>
        <xsl:template match="graphics|video|sound|channel[@type='spicevmc']|redirdev"/>
      </xsl:stylesheet>
    XSL
  }
  console {
    type        = "pty"
    target_type = "serial"
    target_port = "0"
  }
}
