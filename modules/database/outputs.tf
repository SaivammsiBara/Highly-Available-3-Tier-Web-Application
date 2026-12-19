output "db_address" {
  description = "RDS database endpoint address"
  value       = aws_db_instance.main.address
}

output "db_endpoint" {
  description = "RDS database endpoint"
  value       = aws_db_instance.main.endpoint
}

output "db_identifier" {
  description = "RDS database identifier"
  value       = aws_db_instance.main.identifier
}

output "db_password_parameter_name" {
  description = "SSM parameter name containing the database password"
  value       = aws_ssm_parameter.db_password.name
}

output "db_password_parameter_arn" {
  description = "SSM parameter ARN containing the database password"
  value       = aws_ssm_parameter.db_password.arn
}
