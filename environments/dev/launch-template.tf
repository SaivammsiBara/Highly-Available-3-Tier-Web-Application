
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
    aws_security_group.app.id
  ]

  iam_instance_profile {
    name = aws_iam_instance_profile.ec2_profile.name
  }

  # Baraluxe application bootstrap
  user_data = base64encode(<<-EOF
    #!/bin/bash
    set -Eeuo pipefail

    exec > >(tee -a /var/log/baraluxe-bootstrap.log) 2>&1

    echo "Starting Baraluxe bootstrap..."

    # 1. Install dependencies
    dnf install -y nodejs20 nodejs20-npm git mariadb105

    # 2. Select Node.js 20
    alternatives --set node /usr/bin/node-20

    node --version
    npm --version
    aws --version

    # 3. Create dedicated application user
    if ! id baraluxe >/dev/null 2>&1; then
      useradd --system --create-home \
        --home-dir /opt/baraluxe \
        --shell /sbin/nologin baraluxe
    fi

    # 4. Clone application
    APP_DIR="/opt/baraluxe/app"

    git clone --branch main --depth 1 \
      https://github.com/SaivammsiBara/High-availability-3-tier-Application.git \
      "$APP_DIR"

    # 5. Install production dependencies
    cd "$APP_DIR"
    npm ci --omit=dev

    # 6. Configure application ownership
    chown -R baraluxe:baraluxe /opt/baraluxe

    # 7. Retrieve database password from SSM
    DB_PASSWORD="$(aws ssm get-parameter \
      --name "/baraluxe/dev/DB_PASSWORD" \
      --with-decryption \
      --region "${var.aws_region}" \
      --query "Parameter.Value" \
      --output text)"

    if [ -z "$DB_PASSWORD" ]; then
      echo "ERROR: Database password retrieval failed"
      exit 1
    fi

    # 8. Create protected environment file
    install -d -o root -g baraluxe -m 0750 /etc/baraluxe

    printf 'DB_HOST=%s\nDB_USER=baraluxe_admin\nDB_NAME=BaraluxeDb\nDB_PASSWORD=%s\nDB_PORT=3306\nPORT=3001\nAWS_REGION=%s\n' \
      "${aws_db_instance.main.address}" \
      "$DB_PASSWORD" \
      "${var.aws_region}" \
      > /etc/baraluxe/baraluxe.env

    chmod 640 /etc/baraluxe/baraluxe.env
    chown root:baraluxe /etc/baraluxe/baraluxe.env

    unset DB_PASSWORD

    # 9. Create systemd service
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

    # 10. Start SSM Agent
    if systemctl list-unit-files | grep -q '^amazon-ssm-agent.service'; then
      systemctl enable --now amazon-ssm-agent
    fi

    # 11. Enable and start application
    systemctl daemon-reload
    systemctl enable --now baraluxe

    echo "Baraluxe bootstrap completed successfully"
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
