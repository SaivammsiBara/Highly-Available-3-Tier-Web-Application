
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

    # 5. Clone the existing infrastructure repository
    # Only its application directory will be deployed.
    APP_DIR="/opt/baraluxe/app"
    REPO_DIR="/opt/baraluxe/repo"

    echo "Cloning Highly-Available-3-Tier-Web-Application repository..."

    git clone --branch main --depth 1 \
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

    # 10. Retrieve database password from AWS SSM
    echo "Retrieving database password from Parameter Store..."

    DB_PASSWORD="$(aws ssm get-parameter \
      --name "/baraluxe/dev/DB_PASSWORD" \
      --with-decryption \
      --region "${var.aws_region}" \
      --query "Parameter.Value" \
      --output text)"

    if [ -z "$DB_PASSWORD" ] || [ "$DB_PASSWORD" = "None" ]; then
      echo "ERROR: Database password retrieval failed."
      exit 1
    fi

    echo "Database password retrieved successfully."

    # 11. Create protected application environment file
    install -d -o root -g baraluxe -m 0750 /etc/baraluxe

    printf 'DB_HOST=%s\nDB_USER=baraluxe_admin\nDB_NAME=BaraluxeDb\nDB_PASSWORD=%s\nDB_PORT=3306\nPORT=3001\nAWS_REGION=%s\n' \
      "${aws_db_instance.main.address}" \
      "$DB_PASSWORD" \
      "${var.aws_region}" \
      > /etc/baraluxe/baraluxe.env

    chmod 640 /etc/baraluxe/baraluxe.env
    chown root:baraluxe /etc/baraluxe/baraluxe.env

    unset DB_PASSWORD

    # 12. Run database migrations before application startup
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

    # 13. Create systemd application service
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

    # 14. Enable and start application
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
