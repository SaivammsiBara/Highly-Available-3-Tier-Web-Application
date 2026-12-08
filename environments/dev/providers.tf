provider "aws" {
  region = var.aws_region

  assume_role {
    role_arn     = "arn:aws:iam::265193793229:role/Baraluxe-Terraform-Role"
    session_name = "BaraluxeTerraformSession"
  }
}
