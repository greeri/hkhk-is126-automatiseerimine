terraform {
  required_providers {
    proxmox = {
      source  = "bpg/proxmox"
      version = "~> 0.115.0"
    }
  }
}

provider "proxmox" {}

data "proxmox_virtual_environment_vms" "ubuntu" {
  tags = ["tem.ubuntuserver-1026"]
  filter {
    name   = "template"
    values = [true]
  }
}

data "proxmox_virtual_environment_vms" "alma" {
  tags = ["tem.alma98-1026"]
  filter {
    name   = "template"
    values = [true]
  }
}

output "mall" {
  value = data.proxmox_virtual_environment_vms.ubuntu.vms[0]
}

output "ip" {
  value = proxmox_virtual_environment_vm.test01.ipv4_addresses[1][0]
}

resource "proxmox_virtual_environment_vm" "test01" {
  name      = "test01"
  vm_id     = 4320
  node_name = "SR630V3-1"
  pool_id   = "is1-eerikson"
  clone {
    vm_id = data.proxmox_virtual_environment_vms.ubuntu.vms[0].vm_id
    full  = false
  }

  cpu {
    cores        = 1
    type         = "x86-64-v2-AES"  # recommended for modern CPUs
  }

  memory {
    dedicated = 768 
  }

  agent {
    enabled = true
    timeout = "3m"
  } 

  initialization {
    # uncomment and specify the datastore for cloud-init disk if default `local-lvm` is not available
    datastore_id = "local-zfs"

    ip_config {
      ipv4 {
        address = "dhcp"
      }
    }

    user_account {
      username = "kasutaja"
      keys     = [trimspace(file(pathexpand("~/.ssh/id_ed25519.pub")))]
    }
  }

  network_device {
    bridge = "vmbr0"
  }
}