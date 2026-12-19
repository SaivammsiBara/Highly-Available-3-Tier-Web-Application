
# Application Load Balancer Security Group
resource "aws_security_group" "alb" {
  name        = "${var.project_name}-${var.environment}-SG-ALB"
  description = "Allow HTTP traffic from the internet"
  vpc_id      = var.vpc_id
  egress      = []
  tags = {
    Name = "${var.project_name}-${var.environment}-SG-ALB"
  }
}

resource "aws_vpc_security_group_ingress_rule" "alb_http" {
  security_group_id = aws_security_group.alb.id
  description       = "Allow HTTP"
  cidr_ipv4         = "0.0.0.0/0"
  from_port         = 80
  to_port           = 80
  ip_protocol       = "tcp"
}

resource "aws_vpc_security_group_egress_rule" "alb_to_app" {
  security_group_id            = aws_security_group.alb.id
  referenced_security_group_id = aws_security_group.app.id
  description                  = "Allow ALB to communicate with application instances"
  from_port                    = 3001
  to_port                      = 3001
  ip_protocol                  = "tcp"
}


# Application EC2 Security Group
resource "aws_security_group" "app" {
  name        = "${var.project_name}-${var.environment}-SG-App"
  description = "Allow application traffic only from ALB"
  vpc_id      = var.vpc_id
  egress      = []
  tags = {
    Name = "${var.project_name}-${var.environment}-SG-App"
  }
}

resource "aws_vpc_security_group_ingress_rule" "app_from_alb" {
  security_group_id            = aws_security_group.app.id
  referenced_security_group_id = aws_security_group.alb.id
  from_port                    = 3001
  to_port                      = 3001
  ip_protocol                  = "tcp"
}

resource "aws_vpc_security_group_egress_rule" "app_https" {
  security_group_id = aws_security_group.app.id
  description       = "Allow HTTPS outbound traffic"
  cidr_ipv4         = "0.0.0.0/0"
  from_port         = 443
  to_port           = 443
  ip_protocol       = "tcp"
}

resource "aws_vpc_security_group_egress_rule" "app_to_rds" {
  security_group_id            = aws_security_group.app.id
  referenced_security_group_id = aws_security_group.rds.id
  description                  = "Allow application to connect to RDS"
  from_port                    = 3306
  to_port                      = 3306
  ip_protocol                  = "tcp"
}

# RDS MySQL Security Group
resource "aws_security_group" "rds" {
  name        = "${var.project_name}-${var.environment}-SG-RDS"
  description = "Allow MySQL traffic only from application servers"
  vpc_id      = var.vpc_id
  egress      = []
  tags = {
    Name = "${var.project_name}-${var.environment}-SG-RDS"
  }
}

resource "aws_vpc_security_group_ingress_rule" "rds_mysql" {
  security_group_id            = aws_security_group.rds.id
  referenced_security_group_id = aws_security_group.app.id
  from_port                    = 3306
  to_port                      = 3306
  ip_protocol                  = "tcp"
}
