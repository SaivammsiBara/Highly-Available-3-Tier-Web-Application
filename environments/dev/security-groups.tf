
# Application Load Balancer Security Group
resource "aws_security_group" "alb" {
  name        = "Baraluxe-SG-ALB"
  description = "Allow HTTP traffic from the internet"
  vpc_id      = aws_vpc.main.id

  tags = {
    Name = "Baraluxe-SG-ALB"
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
  name        = "Baraluxe-SG-App"
  description = "Allow application traffic only from ALB"
  vpc_id      = aws_vpc.main.id

  tags = {
    Name = "Baraluxe-SG-App"
  }
}

resource "aws_vpc_security_group_ingress_rule" "app_from_alb" {
  security_group_id            = aws_security_group.app.id
  referenced_security_group_id = aws_security_group.alb.id
  from_port                    = 3001
  to_port                      = 3001
  ip_protocol                  = "tcp"
}

resource "aws_vpc_security_group_egress_rule" "app_all" {
  security_group_id = aws_security_group.app.id
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "-1"
}

# RDS MySQL Security Group
resource "aws_security_group" "rds" {
  name        = "Baraluxe-SG-RDS"
  description = "Allow MySQL traffic only from application servers"
  vpc_id      = aws_vpc.main.id

  tags = {
    Name = "Baraluxe-SG-RDS"
  }
}

resource "aws_vpc_security_group_ingress_rule" "rds_mysql" {
  security_group_id            = aws_security_group.rds.id
  referenced_security_group_id = aws_security_group.app.id
  from_port                    = 3306
  to_port                      = 3306
  ip_protocol                  = "tcp"
}

resource "aws_vpc_security_group_egress_rule" "rds_all" {
  security_group_id = aws_security_group.rds.id
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "-1"
}
