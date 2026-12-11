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
