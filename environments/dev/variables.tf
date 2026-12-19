
variable "aws_region" {
  description = "AWS region for the Baraluxe infrastructure"
  type        = string
  default     = "ap-southeast-1"
}

variable "vpc_cidr" {
  description = "CIDR block for the Baraluxe VPC"
  type        = string
  default     = "10.6.0.0/16"
}

variable "vpc_name" {
  description = "Name of the Baraluxe VPC"
  type        = string
  default     = "Baraluxe-Singapore-VPC"
}

variable "environment" {
  description = "Deployment environment"
  type        = string
  default     = "dev"
}

variable "project_name" {
  description = "Project name used for resource tagging"
  type        = string
  default     = "Baraluxe"
}

variable "availability_zones" {
  description = "Availability zones used by the infrastructure"
  type        = list(string)
  default     = ["ap-southeast-1a", "ap-southeast-1b"]
}
variable "public_subnet_cidrs" {
  description = "CIDR blocks for public subnets"
  type        = list(string)
  default     = ["10.6.0.0/24", "10.6.1.0/24"]
}

variable "app_private_subnet_cidrs" {
  description = "CIDR blocks for application private subnets"
  type        = list(string)
  default     = ["10.6.2.0/24", "10.6.3.0/24"]
}

variable "db_private_subnet_cidrs" {
  description = "CIDR blocks for database private subnets"
  type        = list(string)
  default     = ["10.6.4.0/24", "10.6.5.0/24"]
}

variable "db_password_version" {
  description = "Version number used to control intentional database password rotation"
  type        = number
  default     = 1
}

variable "app_git_ref" {
  description = "Application Git tag or branch to deploy"
  type        = string
  default     = "v1.0.0"
}
