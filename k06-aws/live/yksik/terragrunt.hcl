include "root" {
  path = find_in_parent_folders("root.hcl")
}

terraform {
  source = "../../moodulid/yksik"
}

inputs = {
  my_ip = "193.40.178.155/32"
}