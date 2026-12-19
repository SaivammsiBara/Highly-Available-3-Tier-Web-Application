variable "project_name" {
  description = "Project name"
  type        = string
}

variable "environment" {
  description = "Deployment environment"
  type        = string
}

variable "aws_region" {
  description = "AWS deployment region"
  type        = string
}

variable "vpc_id" {
  description = "VPC ID for the target group"
  type        = string
}

variable "public_subnet_ids" {
  description = "Public subnet IDs for the ALB"
  type        = list(string)
}

variable "app_private_subnet_ids" {
  description = "Private subnet IDs for application instances"
  type        = list(string)
}

variable "alb_security_group_id" {
  description = "ALB security group ID"
  type        = string
}

variable "app_security_group_id" {
  description = "Application security group ID"
  type        = string
}

variable "db_address" {
  description = "RDS database address"
  type        = string
}

variable "instance_profile_name" {
  description = "EC2 IAM instance profile name"
  type        = string
}

variable "app_git_ref" {
  description = "Git branch or tag used to deploy the application"
  type        = string
}

variable "db_password_parameter_name" {
  description = "SSM parameter name containing the database password"
  type        = string
}
