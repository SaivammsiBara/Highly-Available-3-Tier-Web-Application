output "vpc_id" {
  description = "Singapore VPC ID"
  value       = module.network.vpc_id
}

output "vpc_cidr" {
  description = "Singapore VPC CIDR"
  value       = module.network.vpc_cidr
}

output "public_subnet_ids" {
  description = "Public subnet IDs"
  value       = module.network.public_subnet_ids
}

output "app_private_subnet_ids" {
  description = "Application private subnet IDs"
  value       = module.network.app_private_subnet_ids
}

output "db_private_subnet_ids" {
  description = "Database private subnet IDs"
  value       = module.network.db_private_subnet_ids
}
output "alb_dns_name" {
  description = "Application Load Balancer DNS name"
  value       = module.compute.alb_dns_name
}

output "autoscaling_group_name" {
  description = "Application Auto Scaling Group name"
  value       = module.compute.autoscaling_group_name
}

output "target_group_arn" {
  description = "Application target group ARN"
  value       = module.compute.target_group_arn
}
