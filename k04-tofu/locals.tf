locals {
  template_tags = {
    ubuntu = "tem.ubuntuserver-1026"
    alma   = "tem.alma98-1026"
  }
  common_tags = ["is1", "tofu"]
  ssh_key     = trimspace(file(pathexpand(var.ssh_public_key_path)))
  hosts       = { for name, vm in proxmox_virtual_environment_vm.lab : name => vm.ipv4_addresses[1][0] }
  groups = merge(
    { for g in distinct([for v in var.vms : v.group]) :
    g => { for name, v in var.vms : name => local.hosts[name] if v.group == g } },
    { for d in distinct([for v in var.vms : v.distro]) :
    d => { for name, v in var.vms : name => local.hosts[name] if v.distro == d } },
  )
}