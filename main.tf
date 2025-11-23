provider "libvirt" {
  uri = "qemu:///system"
}

# K3S Token

resource "random_string" "k3s_token" {
  length = 22
  special = false
}

# Networks have to be configured once

resource "libvirt_network" "networks" {
  autostart = true
  name      = var.networks[count.index].name
  mode      = "nat"
  ips = [{
    address = var.networks[count.index].ip,
    dhcp = {
      ranges = [{ start = var.networks[count.index].start, end = var.networks[count.index].end }]
    },
    prefix = var.networks[count.index].prefix
  }]
  count = length(var.networks)
}

# Base OS

resource "libvirt_volume" "ubuntu_base" {
  name   = "ubuntu-noble.qcow2"
  pool   = "default"
  format = "qcow2"

  create = {
    content = {
      url = var.cloud_image
    }
  }
}



module "machines" {
  source  = "./single-vm"
  name    = var.machines[count.index].name
  network = var.machines[count.index].network
  role    = var.machines[count.index].role
  copies  = var.machines[count.index].copies
  vm_ip      = var.machines[count.index].ip
  gateway  = var.machines[count.index].gateway
  server_ip = var.server_ip
  count   = length(var.machines)
  token   = random_string.k3s_token.result
  base_os_path = libvirt_volume.ubuntu_base.path
}
