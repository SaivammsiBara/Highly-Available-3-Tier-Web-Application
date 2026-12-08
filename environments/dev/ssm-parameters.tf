# RDS Master Password - SSM Parameter Store
resource "aws_ssm_parameter" "db_password" {
  name        = "/baraluxe/dev/DB_PASSWORD"
  description = "Baraluxe development database master password"

  type = "SecureString"
  tier = "Standard"

  value_wo         = ephemeral.random_password.db.result
  value_wo_version = var.db_password_version

  tags = {
    Name        = "${var.project_name}-DB-Password"
    Project     = var.project_name
    Environment = var.environment
  }
}
