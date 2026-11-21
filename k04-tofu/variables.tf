variable "proxmox_endpoint" {
  type = string
}

variable "proxmox_api_token" {
  type      = string
  sensitive = true
}

variable "node" {
  type = string
}

variable "pool" {
  type = string
}

variable "datastore" {
  type    = string
  default = "local-zfs"
}

variable "bridge" {
  type    = string
  default = "vmbr0"
}

variable "ssh_public_key_path" {
  type    = string
  default = "~/.ssh/id_ed25519.pub"
}

variable "vms" {
  type = map(object({
    vm_id  = number
    distro = string
    cores  = number
    memory = number
    group  = string
  }))
}