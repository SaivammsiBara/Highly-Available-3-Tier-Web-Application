# Generate a temporary database password
ephemeral "random_password" "db" {
  length           = 32
  special          = false
  upper            = true
  lower            = true
  numeric          = true
  override_special = ""
}
# RDS Master Password - SSM Parameter Store
resource "aws_ssm_parameter" "db_password" {
  name        = "/${lower(var.project_name)}/${var.environment}/DB_PASSWORD"
  description = "${var.project_name} ${var.environment} database master password"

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
# RDS Database Subnet Group
resource "aws_db_subnet_group" "main" {
  name = "${lower(var.project_name)}-${var.environment}-db-subnet-group"

  subnet_ids = var.db_subnet_ids

  tags = {
    Name        = "${var.project_name}-DB-Subnet-Group"
    Project     = var.project_name
    Environment = var.environment
  }
}

# RDS MySQL Database
resource "aws_db_instance" "main" {
  identifier = "${lower(var.project_name)}-${var.environment}-db"

  engine         = "mysql"
  instance_class = "db.t3.micro"

  allocated_storage = 20
  storage_type      = "gp3"
  storage_encrypted = true

  db_name  = "BaraluxeDb"
  username = "baraluxe_admin"

  password_wo            = ephemeral.random_password.db.result
  password_wo_version    = var.db_password_version
  multi_az               = true
  publicly_accessible    = false
  db_subnet_group_name   = aws_db_subnet_group.main.name
  vpc_security_group_ids = [var.rds_security_group_id]

  backup_retention_period = 1

  deletion_protection        = false
  skip_final_snapshot        = true
  auto_minor_version_upgrade = true

  tags = {
    Name        = "${var.project_name}-RDS"
    Project     = var.project_name
    Environment = var.environment
  }
}

# CloudWatch Alarm - RDS CPU Utilization
resource "aws_cloudwatch_metric_alarm" "rds_cpu" {
  alarm_name          = "${var.project_name}-${var.environment}-RDS-High-CPU"
  alarm_description   = "Triggers when RDS CPU utilization reaches 80 percent."
  namespace           = "AWS/RDS"
  metric_name         = "CPUUtilization"
  statistic           = "Average"
  period              = 60
  evaluation_periods  = 3
  threshold           = 80
  comparison_operator = "GreaterThanOrEqualToThreshold"
  treat_missing_data  = "notBreaching"

  dimensions = {
    DBInstanceIdentifier = aws_db_instance.main.identifier
  }
}
