resource "proxmox_virtual_environment_vm" "lab" {
  for_each = var.vms

  name      = each.key
  vm_id     = each.value.vm_id
  node_name = var.node
  pool_id   = var.pool
  tags      = sort(concat(local.common_tags, [each.value.group]))

  clone {
    vm_id = data.proxmox_virtual_environment_vms.template[each.value.distro].vms[0].vm_id
    full  = false
  }

  memory {
    dedicated = each.value.memory
  }

  cpu {
    cores = each.value.cores
    type  = "x86-64-v2-AES"
  }

  agent {
    enabled = true
    timeout = "4m"
  }

  initialization {
    datastore_id = var.datastore
    ip_config {
      ipv4 {
        address = "dhcp"
      }
    }
    user_account {
      username = "kasutaja"
      keys     = [local.ssh_key]
    }
  }

  network_device {
    bridge = var.bridge
  }
}