data "proxmox_virtual_environment_vms" "template" {
  for_each = toset([for v in var.vms : v.distro])
  tags     = [local.template_tags[each.key]]
  filter {
    name   = "template"
    values = [true]
  }
}