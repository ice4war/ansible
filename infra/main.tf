resource "incus_profile" "http_profile" {
  name = "http"
  device {
    name = "eth0"
    type = "nic"
    properties = {
      nictype = "bridged"
      parent  = "incusbr0"
    }
  }
  device {
    name = "root"
    type = "disk"
    properties = {
      pool = "default"
      path = "/"
    }
  }
}
locals {
  cloud-init = file("${path.module}/cloud-config.yml")
  nodes = {
    lb = "10.211.161.20"
    http-1 = "10.211.161.21"
    http-2 = "10.211.161.22"
    http-3 = "10.211.161.23"
  }
}

resource "incus_instance" "http_cluster" {
  for_each = local.nodes

  name     = each.key
  type     = "container"
  image    = "images:debian/trixie/cloud/amd64"
  running  = true
  profiles = [incus_profile.http_profile.name]
  device {
    name = "eth0"
    type = "nic"
    properties = {
      parent         = "incusbr0"
      nictype        = "bridged"
      "ipv4.address" = each.value
    }
  }
  config = {
    "boot.autostart"       = false
    "limits.cpu"           = 1
    "cloud-init.user-data" = local.cloud-init
  }
  wait_for {
    type = "cloud-init"
  }
}
output "server_ips" {
  value = { for k, v in incus_instance.http_cluster : k => v.ipv4_address }
}
