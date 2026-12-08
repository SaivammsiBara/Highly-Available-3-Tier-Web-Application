output "vpc_id" {
  description = "Singapore VPC ID"
  value       = aws_vpc.main.id
}

output "vpc_cidr" {
  description = "Singapore VPC CIDR"
  value       = aws_vpc.main.cidr_block
}

output "public_subnet_ids" {
  description = "Public subnet IDs"
  value = [
    aws_subnet.public_az1.id,
    aws_subnet.public_az2.id
  ]
}

output "app_private_subnet_ids" {
  description = "Application private subnet IDs"
  value = [
    aws_subnet.app_private_az1.id,
    aws_subnet.app_private_az2.id
  ]
}

output "db_private_subnet_ids" {
  description = "Database private subnet IDs"
  value = [
    aws_subnet.db_private_az1.id,
    aws_subnet.db_private_az2.id
  ]
}
