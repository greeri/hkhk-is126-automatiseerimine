output "hosts" {
  value = local.hosts
}

output "vm_ids" {
  value = { for name, vm in proxmox_virtual_environment_vm.lab : name => vm.vm_id }
}
