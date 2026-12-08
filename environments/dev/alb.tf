# Application Load Balancer
resource "aws_lb" "main" {
  name               = "baraluxe-dev-alb"
  internal           = false
  load_balancer_type = "application"

  security_groups = [
    aws_security_group.alb.id
  ]

  subnets = [
    aws_subnet.public_az1.id,
    aws_subnet.public_az2.id
  ]

  enable_deletion_protection = false

  tags = {
    Name        = "${var.project_name}-ALB"
    Project     = var.project_name
    Environment = var.environment
  }
}
