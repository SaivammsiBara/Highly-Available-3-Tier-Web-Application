module "network" {
  source = "../../modules/network"

  vpc_cidr                 = var.vpc_cidr
  vpc_name                 = var.vpc_name
  environment              = var.environment
  project_name             = var.project_name
  availability_zones       = var.availability_zones
  public_subnet_cidrs      = var.public_subnet_cidrs
  app_private_subnet_cidrs = var.app_private_subnet_cidrs
  db_private_subnet_cidrs  = var.db_private_subnet_cidrs
}

module "security" {
  source = "../../modules/security"

  vpc_id       = module.network.vpc_id
  project_name = var.project_name
  environment  = var.environment
}
module "database" {
  source = "../../modules/database"

  project_name          = var.project_name
  environment           = var.environment
  db_subnet_ids         = module.network.db_private_subnet_ids
  rds_security_group_id = module.security.rds_security_group_id
  db_password_version   = var.db_password_version
}
module "compute" {
  source = "../../modules/compute"

  project_name = var.project_name
  environment  = var.environment
  aws_region   = var.aws_region
  app_git_ref  = var.app_git_ref

  vpc_id                 = module.network.vpc_id
  public_subnet_ids      = module.network.public_subnet_ids
  app_private_subnet_ids = module.network.app_private_subnet_ids

  alb_security_group_id = module.security.alb_security_group_id
  app_security_group_id = module.security.app_security_group_id

  db_address                 = module.database.db_address
  db_password_parameter_name = module.database.db_password_parameter_name
  instance_profile_name      = aws_iam_instance_profile.ec2_profile.name

  depends_on = [
    module.database,
    aws_iam_role_policy.db_parameter_access,
    aws_iam_role_policy_attachment.ssm_managed_instance_core
  ]
}
