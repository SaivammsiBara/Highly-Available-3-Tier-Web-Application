data "aws_caller_identity" "current" {}

data "aws_partition" "current" {}

# EC2 IAM Role
resource "aws_iam_role" "ec2_ssm_role" {
  name = "${var.project_name}-${var.environment}-EC2-SSM-Role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Principal = {
          Service = "ec2.amazonaws.com"
        }
        Action = "sts:AssumeRole"
      }
    ]
  })

  tags = {
    Name        = "${var.project_name}-EC2-SSM-Role"
    Project     = var.project_name
    Environment = var.environment
  }
}

# Attach AWS-managed SSM policy
resource "aws_iam_role_policy_attachment" "ssm_managed_instance_core" {
  role       = aws_iam_role.ec2_ssm_role.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

# EC2 Instance Profile
resource "aws_iam_instance_profile" "ec2_profile" {
  name = "${var.project_name}-${var.environment}-EC2-Instance-Profile"
  role = aws_iam_role.ec2_ssm_role.name
}

# Allow EC2 to retrieve the Baraluxe database password
resource "aws_iam_role_policy" "db_parameter_access" {
  name = "${var.project_name}-${var.environment}-DB-Parameter-Access"
  role = aws_iam_role.ec2_ssm_role.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "ssm:GetParameter"
        ]
        Resource = "arn:${data.aws_partition.current.partition}:ssm:${var.aws_region}:${data.aws_caller_identity.current.account_id}:parameter/baraluxe/dev/DB_PASSWORD"
      }
    ]
  })
}
