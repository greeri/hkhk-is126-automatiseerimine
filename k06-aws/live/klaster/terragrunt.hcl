include "root" {
  path = find_in_parent_folders("root.hcl")
}

terraform {
  source = "../../moodulid/klaster"
}

inputs = {
  omanik      = "greeri"
  my_ip       = "193.40.178.155/32"
  image_owner = "hkhk-tk"
  image_tag   = "k6"
}