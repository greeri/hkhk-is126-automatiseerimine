variable "inventory_path" {
  type    = string
  default = "../k02-ansible/inventory.ini"
}

resource "local_file" "inventory" {
  filename = "${path.module}/${var.inventory_path}"
  content  = templatefile("${path.module}/inventory.tftpl", { groups = local.groups })
}