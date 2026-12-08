output "vpc_id" {
  description = "ID of the Baraluxe Singapore VPC"
  value       = aws_vpc.main.id
}

output "vpc_cidr" {
  description = "CIDR block of the VPC"
  value       = aws_vpc.main.cidr_block
}

# Public Subnets
output "public_subnet_ids" {
  description = "IDs of public subnets"
  value = [
    aws_subnet.public_az1.id,
    aws_subnet.public_az2.id
  ]
}

# Application Private Subnets
output "app_private_subnet_ids" {
  description = "IDs of application private subnets"
  value = [
    aws_subnet.app_private_az1.id,
    aws_subnet.app_private_az2.id
  ]
}

# Database Private Subnets
output "db_private_subnet_ids" {
  description = "IDs of database private subnets"
  value = [
    aws_subnet.db_private_az1.id,
    aws_subnet.db_private_az2.id
  ]
}
