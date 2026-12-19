# Application Load Balancer
resource "aws_lb" "main" {
  name               = "${lower(var.project_name)}-${var.environment}-alb"
  internal           = false
  load_balancer_type = "application"

  security_groups = [
    var.alb_security_group_id
  ]

  subnets = var.public_subnet_ids

  enable_deletion_protection = false

  tags = {
    Name        = "${var.project_name}-ALB"
    Project     = var.project_name
    Environment = var.environment
  }
}

# Application Target Group
resource "aws_lb_target_group" "app" {
  name        = "${lower(var.project_name)}-${var.environment}-app-tg"
  port        = 3001
  protocol    = "HTTP"
  vpc_id      = var.vpc_id
  target_type = "instance"

  health_check {
    enabled             = true
    path                = "/health"
    protocol            = "HTTP"
    port                = "traffic-port"
    matcher             = "200-399"
    interval            = 30
    timeout             = 5
    healthy_threshold   = 2
    unhealthy_threshold = 3
  }

  tags = {
    Name        = "${var.project_name}-App-TG"
    Project     = var.project_name
    Environment = var.environment
  }
}

# HTTP Listener
resource "aws_lb_listener" "http" {
  load_balancer_arn = aws_lb.main.arn
  port              = 80
  protocol          = "HTTP"

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.app.arn
  }
}

# Latest Amazon Linux 2023 AMI
data "aws_ami" "amazon_linux" {
  most_recent = true
  owners      = ["amazon"]

  filter {
    name   = "name"
    values = ["al2023-ami-2023.*-x86_64"]
  }

  filter {
    name   = "architecture"
    values = ["x86_64"]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }
}

# EC2 Launch Template
resource "aws_launch_template" "app" {
  name_prefix   = "${var.project_name}-${var.environment}-app-"
  image_id      = data.aws_ami.amazon_linux.id
  instance_type = "t3.micro"

  # Enforce IMDSv2
  metadata_options {
    http_endpoint = "enabled"
    http_tokens   = "required"
  }

  vpc_security_group_ids = [
    var.app_security_group_id
  ]

  iam_instance_profile {
    name = var.instance_profile_name
  }

  # Baraluxe application bootstrap
  user_data = base64encode(<<-EOF
    #!/bin/bash
    set -Eeuo pipefail

    exec > >(tee -a /var/log/baraluxe-bootstrap.log) 2>&1

    echo "Starting Baraluxe bootstrap..."

    # 1. Install required packages
    dnf install -y nodejs20 nodejs20-npm git awscli-2

    # 2. Select Node.js 20
    alternatives --set node /usr/bin/node-20

    echo "Checking installed versions..."
    node --version
    npm --version
    git --version
    aws --version

    # 3. Create dedicated application user
    if ! id baraluxe >/dev/null 2>&1; then
      useradd --system --create-home \
        --home-dir /opt/baraluxe \
        --shell /sbin/nologin baraluxe
    fi

    # 4. Start SSM Agent early
    if systemctl list-unit-files | grep -q '^amazon-ssm-agent.service'; then
      systemctl enable --now amazon-ssm-agent
    else
      echo "WARNING: Amazon SSM Agent service not found."
    fi

    # 5. Clone the application repository
    APP_DIR="/opt/baraluxe/app"
    REPO_DIR="/opt/baraluxe/repo"

    echo "Cloning Highly-Available-3-Tier-Web-Application repository..."

    git clone --branch ${var.app_git_ref} --depth 1 \
      https://github.com/SaivammsiBara/Highly-Available-3-Tier-Web-Application.git \
      "$REPO_DIR"

    # 6. Verify application source
    if [ ! -f "$REPO_DIR/application/package.json" ]; then
      echo "ERROR: Application package.json not found."
      exit 1
    fi

    if [ ! -f "$REPO_DIR/application/package-lock.json" ]; then
      echo "ERROR: Application package-lock.json not found."
      exit 1
    fi

    if [ ! -f "$REPO_DIR/application/scripts/migrate.js" ]; then
      echo "ERROR: Database migration script not found."
      exit 1
    fi

    # 7. Copy application files into runtime directory
    mkdir -p "$APP_DIR"

    cp -a "$REPO_DIR/application/." "$APP_DIR/"

    # Remove temporary Git repository
    rm -rf "$REPO_DIR"

    echo "Application source copied successfully."

    # 8. Configure application ownership
    chown -R baraluxe:baraluxe /opt/baraluxe

    # 9. Install production dependencies
    cd "$APP_DIR"

    echo "Installing production dependencies..."

    npm ci --omit=dev

    # 10. Create protected application environment file
    # Database password is intentionally NOT stored in this file.
    # application/db.js retrieves it directly from AWS SSM.
    install -d -o root -g baraluxe -m 0750 /etc/baraluxe

    printf 'DB_HOST=%s\nDB_USER=baraluxe_admin\nDB_NAME=BaraluxeDb\nDB_PORT=3306\nPORT=3001\nAWS_REGION=%s\nDB_PASSWORD_PARAMETER_NAME=%s\n' \
    "${var.db_address}" \
    "${var.aws_region}" \
    "${var.db_password_parameter_name}" \
    > /etc/baraluxe/baraluxe.env

    chmod 640 /etc/baraluxe/baraluxe.env
    chown root:baraluxe /etc/baraluxe/baraluxe.env

    # 11. Run database migrations before application startup
    # db.js retrieves the password from SSM using the EC2 instance role.
    echo "Starting database migrations..."

    runuser -u baraluxe -- /bin/bash -c '
      set -Eeuo pipefail
      set -a
      source /etc/baraluxe/baraluxe.env
      set +a
      cd /opt/baraluxe/app
      node scripts/migrate.js
    '

    echo "Database migrations completed successfully."

    # 12. Create systemd application service
    cat > /etc/systemd/system/baraluxe.service <<'SERVICE'
    [Unit]
    Description=Baraluxe Node.js Application
    After=network-online.target
    Wants=network-online.target

    [Service]
    Type=simple
    User=baraluxe
    Group=baraluxe
    WorkingDirectory=/opt/baraluxe/app
    EnvironmentFile=/etc/baraluxe/baraluxe.env
    ExecStart=/usr/bin/npm start
    Restart=always
    RestartSec=5

    [Install]
    WantedBy=multi-user.target
    SERVICE

    # 13. Enable and start application
    systemctl daemon-reload
    systemctl enable --now baraluxe

    echo "Baraluxe bootstrap completed successfully."
    echo "Application service status:"
    systemctl status baraluxe --no-pager || true

    EOF
  )

  tag_specifications {
    resource_type = "instance"

    tags = {
      Name        = "${var.project_name}-App-Server"
      Project     = var.project_name
      Environment = var.environment
    }
  }

  lifecycle {
    create_before_destroy = true
  }
}

# Application Auto Scaling Group
resource "aws_autoscaling_group" "app" {
  name             = "${var.project_name}-${var.environment}-ASG"
  min_size         = 2
  desired_capacity = 2
  max_size         = 4

  vpc_zone_identifier = var.app_private_subnet_ids

  target_group_arns = [
    aws_lb_target_group.app.arn
  ]

  health_check_type         = "ELB"
  health_check_grace_period = 300

  launch_template {
    id      = aws_launch_template.app.id
    version = aws_launch_template.app.latest_version
  }

  instance_refresh {
    strategy = "Rolling"

    preferences {
      min_healthy_percentage = 50
      instance_warmup        = 300
    }
  }
  tag {
    key                 = "Name"
    value               = "${var.project_name}-App-Server"
    propagate_at_launch = true
  }

  tag {
    key                 = "Environment"
    value               = var.environment
    propagate_at_launch = true
  }

  tag {
    key                 = "Project"
    value               = var.project_name
    propagate_at_launch = true
  }
}

# Auto Scaling Policy - CPU Target Tracking
resource "aws_autoscaling_policy" "cpu_target_tracking" {
  name                   = "${var.project_name}-${var.environment}-CPU-Target-Tracking"
  policy_type            = "TargetTrackingScaling"
  autoscaling_group_name = aws_autoscaling_group.app.name

  estimated_instance_warmup = 300

  target_tracking_configuration {
    predefined_metric_specification {
      predefined_metric_type = "ASGAverageCPUUtilization"
    }

    target_value = 60.0
  }
}

# CloudWatch Alarm - Unhealthy Application Targets
resource "aws_cloudwatch_metric_alarm" "unhealthy_hosts" {
  alarm_name          = "${var.project_name}-${var.environment}-Unhealthy-Hosts"
  alarm_description   = "Triggers when one or more application targets become unhealthy."
  namespace           = "AWS/ApplicationELB"
  metric_name         = "UnHealthyHostCount"
  statistic           = "Maximum"
  period              = 60
  evaluation_periods  = 3
  threshold           = 1
  comparison_operator = "GreaterThanOrEqualToThreshold"
  treat_missing_data  = "notBreaching"

  dimensions = {
    LoadBalancer = aws_lb.main.arn_suffix
    TargetGroup  = aws_lb_target_group.app.arn_suffix
  }
}


# CloudWatch Alarm - ALB 5XX Errors
resource "aws_cloudwatch_metric_alarm" "alb_5xx" {
  alarm_name          = "${var.project_name}-${var.environment}-ALB-5xx"
  alarm_description   = "Triggers when the ALB generates at least 5 HTTP 5XX errors per minute for 5 consecutive minutes."
  namespace           = "AWS/ApplicationELB"
  metric_name         = "HTTPCode_ELB_5XX_Count"
  statistic           = "Sum"
  period              = 60
  evaluation_periods  = 5
  threshold           = 5
  comparison_operator = "GreaterThanOrEqualToThreshold"
  treat_missing_data  = "notBreaching"

  dimensions = {
    LoadBalancer = aws_lb.main.arn_suffix
  }
}
