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
