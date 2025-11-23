
# Network specifications, needs:
# - network name
# - network ip
# - prefix length
# - dhcp range start
# - dhcp range end
variable "networks" {
  type = list(object({
    name   = string,
    ip     = string,
    prefix = number,
    start  = string,
    end    = string
  }))
}

# Virtual machines specification, needs:
# - virtual machine name
# - the network the virtual machine belongs to
# - static IP addresses of the virtual machine
# - the role of the virtual machine, one of:
# ** hub: Wireguard HUB
# ** server: K3S server
# ** agent: K3S agent
# - count: the number of copies of this instance, copies will be suffixed by a number
# - ip: the ip of the virtual machine (must be in range of its network)
variable "machines" {
  type = list(object({
    name    = string
    network = string,
    role    = string,
    copies  = number,
    ip = string,
    gateway = string
  }))

  # TODO: add validation for role, requires looping over all objects.
  # validation {}
}

# The IP addresses of the K3S Server
variable "server_ip" {
  type = string
}

# Path to the cloud image to use, may be a "file://" or "http://", "https://" URL
variable "cloud_image" {
  type = string
}
