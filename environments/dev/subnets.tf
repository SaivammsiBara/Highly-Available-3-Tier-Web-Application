
# Public Subnet AZ1
resource "aws_subnet" "public_az1" {
  vpc_id                  = aws_vpc.main.id
  cidr_block              = var.public_subnet_cidrs[0]
  availability_zone       = var.availability_zones[0]
  map_public_ip_on_launch = true

  tags = {
    Name        = "${var.project_name}-Public-AZ1"
    Tier        = "Public"
    Environment = var.environment
  }
}

# Public Subnet AZ2
resource "aws_subnet" "public_az2" {
  vpc_id                  = aws_vpc.main.id
  cidr_block              = var.public_subnet_cidrs[1]
  availability_zone       = var.availability_zones[1]
  map_public_ip_on_launch = true

  tags = {
    Name        = "${var.project_name}-Public-AZ2"
    Tier        = "Public"
    Environment = var.environment
  }
}

# Application Private Subnet AZ1
resource "aws_subnet" "app_private_az1" {
  vpc_id            = aws_vpc.main.id
  cidr_block        = var.app_private_subnet_cidrs[0]
  availability_zone = var.availability_zones[0]

  tags = {
    Name        = "${var.project_name}-App-Private-AZ1"
    Tier        = "Application"
    Environment = var.environment
  }
}

# Application Private Subnet AZ2
resource "aws_subnet" "app_private_az2" {
  vpc_id            = aws_vpc.main.id
  cidr_block        = var.app_private_subnet_cidrs[1]
  availability_zone = var.availability_zones[1]

  tags = {
    Name        = "${var.project_name}-App-Private-AZ2"
    Tier        = "Application"
    Environment = var.environment
  }
}

# Database Private Subnet AZ1
resource "aws_subnet" "db_private_az1" {
  vpc_id            = aws_vpc.main.id
  cidr_block        = var.db_private_subnet_cidrs[0]
  availability_zone = var.availability_zones[0]

  tags = {
    Name        = "${var.project_name}-DB-Private-AZ1"
    Tier        = "Database"
    Environment = var.environment
  }
}

# Database Private Subnet AZ2
resource "aws_subnet" "db_private_az2" {
  vpc_id            = aws_vpc.main.id
  cidr_block        = var.db_private_subnet_cidrs[1]
  availability_zone = var.availability_zones[1]

  tags = {
    Name        = "${var.project_name}-DB-Private-AZ2"
    Tier        = "Database"
    Environment = var.environment
  }
}
