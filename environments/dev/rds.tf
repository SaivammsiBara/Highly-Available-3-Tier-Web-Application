# RDS Database Subnet Group
resource "aws_db_subnet_group" "main" {
  name = "${lower(var.project_name)}-${var.environment}-db-subnet-group"

  subnet_ids = [
    aws_subnet.db_private_az1.id,
    aws_subnet.db_private_az2.id
  ]

  tags = {
    Name        = "${var.project_name}-DB-Subnet-Group"
    Project     = var.project_name
    Environment = var.environment
  }
}

# RDS MySQL Database
resource "aws_db_instance" "main" {
  identifier = "baraluxe-dev-db"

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
  vpc_security_group_ids = [aws_security_group.rds.id]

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
