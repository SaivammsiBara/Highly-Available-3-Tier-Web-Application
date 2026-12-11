resource "aws_vpc" "main" {
  cidr_block           = var.vpc_cidr
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = {
    Name        = var.vpc_name
    Environment = var.environment
    Project     = var.project_name
  }
}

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
resource "aws_internet_gateway" "main" {
  vpc_id = aws_vpc.main.id

  tags = {
    Name    = "Baraluxe-Singapore-IGW"
    Project = "Baraluxe"
  }
}
# Elastic IP - AZ1
resource "aws_eip" "nat_az1" {
  domain = "vpc"

  tags = {
    Name = "Baraluxe-NAT-EIP-AZ1"
  }
}

# Elastic IP - AZ2
resource "aws_eip" "nat_az2" {
  domain = "vpc"

  tags = {
    Name = "Baraluxe-NAT-EIP-AZ2"
  }
}

# NAT Gateway - AZ1
resource "aws_nat_gateway" "az1" {
  allocation_id = aws_eip.nat_az1.id
  subnet_id     = aws_subnet.public_az1.id

  tags = {
    Name = "Baraluxe-NAT-AZ1"
  }

  depends_on = [aws_internet_gateway.main]
}

# NAT Gateway - AZ2
resource "aws_nat_gateway" "az2" {
  allocation_id = aws_eip.nat_az2.id
  subnet_id     = aws_subnet.public_az2.id

  tags = {
    Name = "Baraluxe-NAT-AZ2"
  }

  depends_on = [aws_internet_gateway.main]
}
# Public Route Table
resource "aws_route_table" "public" {
  vpc_id = aws_vpc.main.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.main.id
  }

  tags = {
    Name = "Baraluxe-Public-RT"
  }
}

# Application Private Route Table AZ1
resource "aws_route_table" "app_private_az1" {
  vpc_id = aws_vpc.main.id

  route {
    cidr_block     = "0.0.0.0/0"
    nat_gateway_id = aws_nat_gateway.az1.id
  }

  tags = {
    Name = "Baraluxe-App-Private-RT-AZ1"
  }
}

# Application Private Route Table AZ2
resource "aws_route_table" "app_private_az2" {
  vpc_id = aws_vpc.main.id

  route {
    cidr_block     = "0.0.0.0/0"
    nat_gateway_id = aws_nat_gateway.az2.id
  }

  tags = {
    Name = "Baraluxe-App-Private-RT-AZ2"
  }
}

# Database Private Route Table
resource "aws_route_table" "db_private" {
  vpc_id = aws_vpc.main.id

  tags = {
    Name = "Baraluxe-DB-Private-RT"
  }
}
# Public Subnet Associations
resource "aws_route_table_association" "public_az1" {
  subnet_id      = aws_subnet.public_az1.id
  route_table_id = aws_route_table.public.id
}

resource "aws_route_table_association" "public_az2" {
  subnet_id      = aws_subnet.public_az2.id
  route_table_id = aws_route_table.public.id
}

# Application Private Subnet Associations
resource "aws_route_table_association" "app_private_az1" {
  subnet_id      = aws_subnet.app_private_az1.id
  route_table_id = aws_route_table.app_private_az1.id
}

resource "aws_route_table_association" "app_private_az2" {
  subnet_id      = aws_subnet.app_private_az2.id
  route_table_id = aws_route_table.app_private_az2.id
}

# Database Private Subnet Associations
resource "aws_route_table_association" "db_private_az1" {
  subnet_id      = aws_subnet.db_private_az1.id
  route_table_id = aws_route_table.db_private.id
}

resource "aws_route_table_association" "db_private_az2" {
  subnet_id      = aws_subnet.db_private_az2.id
  route_table_id = aws_route_table.db_private.id
}
