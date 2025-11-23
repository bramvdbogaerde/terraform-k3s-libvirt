resource "libvirt_cloudinit_disk" "init" {
  name      = "vm-init-${var.name}-${count.index}"
  user_data = templatefile("./single-vm/user-data.yaml", {
    role = var.role,
    token = var.token,
    ssh_key = file("~/.ssh/id_ed25519.pub"),
    server_ip = var.server_ip
  })
  meta_data = yamlencode({
    instance-id    = "vm-${var.name}-${count.index}"
    local-hostname = "${var.name}-${count.index}-ci"
  })
  network_config = yamlencode({
    version = 2,
    ethernets = { enp0s3 = {
      addresses = [ cidrhost(var.vm_ip, count.index+1) ],
      nameservers = {addresses = ["1.1.1.1"]}
      gateway4 = var.gateway
    }},
  })
  count = var.copies
}

resource "libvirt_volume" "cloudinit" {
  name   = "vm-cloudinit-${var.name}-${count.index}"
  pool   = "default"
  # format = "iso"

  create = {
    content = {
      url = libvirt_cloudinit_disk.init[count.index].path
    }
  }

  count = var.copies
}

# Base OS

# Persistent storage

resource "libvirt_volume" "persistent" {
  name     = "persistent-${var.name}-${count.index}.qcow2"
  pool     = "default"
  capacity = 5368709120 # 5 GiB
  format   = "qcow2"
  count = var.copies
  
  backing_store = {
    path   = var.base_os_path
    format = "qcow2"
  }
}

# Virtual machine itself

resource "libvirt_domain" "machines" {
  name = "vm-${var.name}-${count.index}"
  memory = 4194304 # 4 GB in KiB (1024 * 1024)
  vcpu   = 2
  running = true

  # Boot configuration
  os = {
    type    = "hvm"
    type_arch    = "x86_64"
    type_machine = "q35"
  }

  cpu = {
    mode = "host-passthrough"
  }
  devices = {
    disks = [
      # Root partition
      {
        source = {
          pool = libvirt_volume.persistent[count.index].pool,
          volume = libvirt_volume.persistent[count.index].name
        }
        target = {
           bus = "virtio"
           dev = "vda"
        }
      },
      # Cloud-init devices
      {
        device = "cdrom"
        source = {
          pool   = libvirt_volume.cloudinit[count.index].pool
          volume = libvirt_volume.cloudinit[count.index].name
        }
        target = {
          bus = "sata"
          dev = "sda"
        }
      }
    ]
    # consoles = [ {type = "pty", target_type = "virtio", target_port = 0 }] 
    graphics = { vnc = { autoport = "yes" }}
    interfaces = [
      {
        type  = "network"
        model = "virtio"
        source = {
          network = var.network
        }
      }
    ]
  }

  count = var.copies
}
