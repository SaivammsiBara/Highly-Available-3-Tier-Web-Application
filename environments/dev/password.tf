# Generate a temporary database password
ephemeral "random_password" "db" {
  length           = 32
  special          = false
  upper            = true
  lower            = true
  numeric          = true
  override_special = ""
}
